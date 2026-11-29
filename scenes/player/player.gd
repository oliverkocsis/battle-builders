class_name Player
extends CharacterBody2D

## The player character.
##
## Reads movement from the InputMap actions (move_up, move_down, move_left,
## move_right and sprint), moves the body, and picks the matching animation.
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

## Distance at which the player can collect resources, in pixels.
@export var collection_range: float = 50.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collection_area: Area2D = $CollectionArea

## The player's inventory.
var inventory: Inventory

## The direction the player is facing, used to pick the idle animation.
## Starts facing down, towards the camera.
var facing: Vector2 = Vector2.DOWN


func _ready() -> void:
	inventory = Inventory.new()


func _physics_process(delta: float) -> void:
	var direction := _read_movement_input()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else movement_speed

	if direction != Vector2.ZERO:
		# Remember which way we were last heading, so the idle pose faces there.
		facing = direction
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_animation(direction)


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
	var look := direction if moving else facing

	# Left and right share one set of frames; the sprite is mirrored for left.
	if absf(look.x) > absf(look.y):
		sprite.animation = "walk_side" if moving else "idle_side"
		sprite.flip_h = look.x < 0.0
	elif look.y < 0.0:
		sprite.animation = "walk_up" if moving else "idle_up"
		sprite.flip_h = false
	else:
		sprite.animation = "walk_down" if moving else "idle_down"
		sprite.flip_h = false

	sprite.play()
