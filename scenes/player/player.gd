class_name Player
extends CharacterBody2D

## The player character.
##
## Reads movement and contextual action from the InputMap.

const Appearance := preload("res://systems/network/player_appearance.gd")

## How fast the player walks, in pixels per second.
@export var movement_speed: float = 150.0

## How fast the player runs while the sprint action is held.
@export var sprint_speed: float = 225.0

## How quickly the player reaches full speed. Higher feels snappier.
@export var acceleration: float = 1200.0

## How quickly the player stops. Higher stops sooner.
@export var friction: float = 1400.0

## How close the player must be to collect from something, in pixels.
@export var interaction_range: float = 64.0

## How far away the player can build or take something down, in pixels.
## Measured from the player to the middle of the tile.
@export var construction_range: float = 96.0

@export_range(1, 20) var max_hearts := 6
@export var hammer_reach := 66.0
@export var swing_cooldown := 0.46

var game: Node
var in_shop := false
var in_duel := false
var is_duel_dazed := false
var _daze_phase := 0.0
var aimed_action: ActionTarget
var construction: ConstructionController

@onready var interaction_area: Area2D = $InteractionArea
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D

## Emitted when the player collects some material.
signal collected(material: ResourceType, amount: int)

## Emitted when the player tries to collect but the backpack has no room.
signal inventory_full(material: ResourceType)

## The player's backpack. It is made straight away, so other nodes can use
## it in their own _ready().
var inventory: Inventory = Inventory.new()

## The collectable that pressing Interact would use right now, or null.
## It is shown brighter so the player can see it.
var interaction_target: Collectable = null

## The direction the player is facing, used to pick the idle animation.
## Starts facing down, towards the camera.
var facing: Vector2 = Vector2.DOWN


func apply_appearance(appearance: Dictionary) -> void:
	$Nickname.text = appearance.get("label", "Speler")
	var shirt := Appearance.usable_shirt(appearance.get("shirt"))
	var palette := sprite.material as ShaderMaterial
	palette.set_shader_parameter("shirt_color", Appearance.SHIRTS[shirt][1])


func _ready() -> void:
	var shape: CircleShape2D = $InteractionArea/CollisionShape2D.shape
	shape.radius = interaction_range
	# In a shared session there is one avatar per connected player, but only
	# this client's own avatar (its multiplayer authority) should claim the
	# camera — otherwise whichever avatar's camera entered the tree first
	# would decide what everyone sees. Only claiming it (never explicitly
	# releasing it) is enough: Camera2D has no "clear_current" to release
	# it with, and make_current() always overrides whichever camera came
	# first, regardless of spawn order.
	if is_multiplayer_authority():
		camera.make_current()


func _physics_process(delta: float) -> void:
	if is_duel_dazed:
		_daze_phase += delta * 6.0
		sprite.rotation = sin(_daze_phase * 1.8) * 0.20
		queue_redraw()
	# Every connected client sees every avatar, but only the one matching
	# its own peer id reads input and moves itself — everyone else's
	# position and facing arrive through the room relay, and are animated here.
	if is_multiplayer_authority() and not in_shop and not in_duel:
		# Use what was shown before this press, never silently switch targets.
		if Input.is_action_just_pressed("interact") and not construction.is_choosing:
			game.use_action(aimed_action)
		_move(delta)
		game.update_aim()
	else:
		_update_animation(velocity)


func _move(delta: float) -> void:
	var direction := read_movement_input()
	# While the Bouw list is open, left and right choose what to build, so
	# the player stands still.
	if construction and construction.is_choosing:
		direction = Vector2.ZERO
	var speed := sprint_speed if Input.is_action_pressed("sprint") else movement_speed

	if direction != Vector2.ZERO:
		# Remember which way we were last heading, so the idle pose faces there.
		facing = direction
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_animation(direction)


func collect(target: Collectable) -> void:
	if not inventory.can_fit(target.resource_type, mini(target.quantity, target.amount_per_collect)):
		inventory_full.emit(target.resource_type)
		return

	if construction.session_game != null:
		game.request_collection(target)
		return
	target.collected.connect(_on_target_collected.bind(target), CONNECT_ONE_SHOT)
	target.collect_blocked.connect(_on_target_collect_blocked.bind(target), CONNECT_ONE_SHOT)
	target.request_collect()


func _on_target_collected(material: ResourceType, amount: int, target: Collectable) -> void:
	# The sibling connection below never got its turn (only one of the two
	# signals ever fires per request) and CONNECT_ONE_SHOT only clears the
	# one that fires, so it must be disconnected here too, or it is still
	# listening next time this same tree or rock answers collect_blocked.
	var sibling := _on_target_collect_blocked.bind(target)
	if is_instance_valid(target) and target.collect_blocked.is_connected(sibling):
		target.collect_blocked.disconnect(sibling)
	inventory.add_items(material, amount)
	collected.emit(material, amount)


func _on_target_collect_blocked(material: ResourceType, target: Collectable) -> void:
	var sibling := _on_target_collected.bind(target)
	if is_instance_valid(target) and target.collected.is_connected(sibling):
		target.collected.disconnect(sibling)
	inventory_full.emit(material)


func highlight_collectable(target: Collectable) -> void:
	if target == interaction_target:
		return
	if is_instance_valid(interaction_target):
		interaction_target.set_highlighted(false)
	interaction_target = target
	if target != null:
		target.set_highlighted(true)


## Which of the four directions the player is facing: left, right, up or
## down. Facing diagonally counts as the direction the sprite shows.
func get_facing_direction() -> Vector2i:
	if absf(facing.x) > absf(facing.y):
		return Vector2i.LEFT if facing.x < 0.0 else Vector2i.RIGHT
	return Vector2i.UP if facing.y < 0.0 else Vector2i.DOWN


## Turns the four movement actions into a single direction vector.
## Holding two keys at once gives a diagonal, and normalizing keeps diagonal
## movement the same speed as straight movement.
##
## The last argument is the dead zone, and it is deliberately 0. The
## on-screen joystick already applies its own dead zone before it presses
## these actions, so applying another one here would squash the result a
## second time: pushing the stick halfway would move the player at about a
## third of full speed instead of half. A keyboard key is always full
## strength, so this changes nothing for keyboard play.
func read_movement_input() -> Vector2:
	var direction := Input.get_vector(
		"move_left", "move_right", "move_up", "move_down", 0.0)
	if direction.length() > 1.0:
		direction = direction.normalized()
	return direction


## Chooses the animation and which way the sprite looks.
func _update_animation(direction: Vector2) -> void:
	var moving := direction != Vector2.ZERO
	# facing is updated while moving, so it is always the way we look.
	var look := get_facing_direction()

	# Left and right share one set of frames; the sprite is mirrored for left.
	if look.x != 0:
		sprite.animation = "walk_side" if moving else "idle_side"
		sprite.flip_h = look.x < 0
	elif look.y < 0:
		sprite.animation = "walk_up" if moving else "idle_up"
		sprite.flip_h = false
	else:
		sprite.animation = "walk_down" if moving else "idle_down"
		sprite.flip_h = false

	sprite.play()


func set_duel_dazed(value: bool) -> void:
	if is_duel_dazed == value:
		return
	is_duel_dazed = value
	_daze_phase = 0.0
	var nickname: Label = $Nickname
	nickname.position.y += -15.0 if value else 15.0
	sprite.rotation = 0.0
	queue_redraw()


func _draw() -> void:
	if not is_duel_dazed:
		return
	for index in 3:
		var heading := _daze_phase + TAU / 3.0 * index
		var point := Vector2(cos(heading) * 19, -26 + sin(heading) * 5)
		var star := PackedVector2Array()
		for tip in 10:
			var radius := 6.0 if tip % 2 == 0 else 2.5
			star.append(point + Vector2.from_angle(PI / 5.0 * tip - PI / 2.0) * radius)
		draw_colored_polygon(star, Color("#ffe476"))
		star.append(star[0])
		draw_polyline(star, Color("#91612f"), 1.5, true)
