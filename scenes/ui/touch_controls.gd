class_name TouchControls
extends CanvasLayer

## The on-screen controls for playing on a tablet.
##
## The joystick and the buttons are Godot's own VirtualJoystick and
## TouchScreenButton nodes. They do not talk to the player directly — they
## press the same named InputMap actions a keyboard would, so the player
## script works with touch and keyboard without knowing the difference.
##
## Showing them only on touch devices is less obvious than it sounds. A
## tablet reports a touch screen and no keyboard, but many laptops have
## both. So instead of deciding once at startup, the controls follow what
## the player is actually doing: touch the screen and they appear, press a
## key and they go away again.

## What to do when the game starts, before the player has touched anything.
enum StartMode {
	AUTOMATIC,   ## Show them if the device reports a touch screen.
	ALWAYS_SHOW, ## Always show them — handy for testing on a computer.
	ALWAYS_HIDE, ## Never show them.
}

@export var start_mode: StartMode = StartMode.AUTOMATIC

## Let the controls appear and disappear as the player switches between
## touching the screen and using a keyboard. Turn this off to keep whatever
## start_mode chose.
@export var follow_input_method: bool = true

## Emitted when the controls appear or disappear, so anything else on screen
## can move out of their way.
signal visibility_switched(shown: bool)

var _shown: bool = false

@onready var joystick: Control = $Joystick
@onready var buttons: Control = $Buttons


func _ready() -> void:
	# The controls must keep working while the game is paused, otherwise a
	# pause menu could not be dismissed by touch.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Apply the starting visibility directly rather than through
	# _set_shown(), which ignores a value that already matches _shown and
	# would therefore skip hiding the layer on a device without touch.
	_shown = _decide_initial_visibility()
	visible = _shown


func _decide_initial_visibility() -> bool:
	match start_mode:
		StartMode.ALWAYS_SHOW:
			return true
		StartMode.ALWAYS_HIDE:
			return false
		_:
			return DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if not follow_input_method:
		return

	# A real finger on the glass shows the controls. The project does not
	# turn mouse clicks into fake touches, so a mouse cannot trigger this.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_shown(true)
	# Someone reaching for the keyboard hides them again.
	elif event is InputEventKey and event.pressed and not event.echo:
		_set_shown(false)


func _set_shown(value: bool) -> void:
	if value == _shown:
		return
	_shown = value
	visible = value
	visibility_switched.emit(value)


## True while the on-screen controls are showing.
func is_showing() -> bool:
	return _shown


## True if a point on the screen is on the joystick or one of the buttons.
##
## These controls do not stop a touch from also reaching the game world
## underneath them, so anything that reacts to taps on the world (like
## building) asks this first. Otherwise pressing "Pak" could also build a
## wall under your thumb.
func is_screen_point_on_controls(screen_point: Vector2) -> bool:
	if not _shown:
		return false
	if joystick.get_global_rect().has_point(screen_point):
		return true
	for child in buttons.get_children():
		var button := child as TouchScreenButton
		if button == null or button.texture_normal == null:
			continue
		# The square around the round button: a little generous at the
		# corners, which is better than a near miss building something.
		var area := Rect2(button.global_position, button.texture_normal.get_size())
		if area.has_point(screen_point):
			return true
	return false
