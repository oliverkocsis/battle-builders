class_name Player
extends CharacterBody2D

## The player character.
##
## Reads movement from the InputMap actions (move_up, move_down, move_left,
## move_right and sprint), moves the body, and picks the matching animation.
## Pressing the interact action ("Pak") collects from the nearest tree or
## rock, or takes down a block the player built if one is right in front.
## Every value a designer might want to tune is exported, so it can be changed
## in the Inspector while the game is running.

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

## Lets Pak take down blocks the player built. Set in game.tscn. Optional:
## without it the player only collects.
@export var construction: ConstructionController

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var interaction_shape: CollisionShape2D = $InteractionArea/CollisionShape2D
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


func _ready() -> void:
	# The Inspector value decides the size of the circle that finds trees
	# and rocks, so changing interaction_range really changes the reach.
	var circle := interaction_shape.shape as CircleShape2D
	if circle:
		circle.radius = interaction_range
	# Keep this on. Trees and rocks never move, and Godot only checks a
	# non-moving object against an area if that area is "monitorable".
	# Turning it off makes the player unable to find anything to collect.
	interaction_area.monitorable = true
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
	# Every connected client sees every avatar, but only the one matching
	# its own peer id reads input and moves itself — everyone else's
	# position/facing arrives already replicated (see the
	# MultiplayerSynchronizer in player.tscn) and is just animated here.
	if is_multiplayer_authority():
		_move(delta)
		_update_interaction_target()
		if Input.is_action_just_pressed("interact"):
			interact()
	else:
		_update_animation(velocity)


func _move(delta: float) -> void:
	var direction := _read_movement_input()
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


## Pak: takes down a block you built if one is right in front, otherwise
## collects from whatever tree or rock is highlighted. Collecting is shared
## (BB-035): whether anything is actually left is decided over the network,
## so the result arrives through interaction_target's collected or
## collect_blocked signal rather than straight away.
func interact() -> void:
	if construction and construction.take_down_in_front():
		return
	if interaction_target == null:
		return
	if not inventory.has_room_for(interaction_target.resource_type):
		inventory_full.emit(interaction_target.resource_type)
		return

	var target := interaction_target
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


## Finds the closest collectable within reach and highlights it. A block
## you built right in front comes first, so then no tree lights up.
func _update_interaction_target() -> void:
	if construction and construction.has_own_block_in_front():
		_clear_interaction_target()
		return
	var closest: Collectable = null
	var closest_distance := INF
	for body in interaction_area.get_overlapping_bodies():
		var collectable := body as Collectable
		if collectable == null or collectable.is_queued_for_deletion():
			continue
		var distance := global_position.distance_to(collectable.global_position)
		if distance < closest_distance:
			closest = collectable
			closest_distance = distance

	if closest == interaction_target:
		return
	if is_instance_valid(interaction_target):
		interaction_target.set_highlighted(false)
	interaction_target = closest
	if interaction_target:
		interaction_target.set_highlighted(true)


## Stops highlighting a tree or rock.
func _clear_interaction_target() -> void:
	if is_instance_valid(interaction_target):
		interaction_target.set_highlighted(false)
	interaction_target = null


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
func _read_movement_input() -> Vector2:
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
