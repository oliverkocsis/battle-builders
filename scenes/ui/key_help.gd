class_name KeyHelp
extends CanvasLayer

## A small card at the bottom right that shows which key does what:
## "W A S D  Lopen", "E  Actie", and so on.
##
## It is only shown when the touch controls are hidden, so on a tablet it
## never gets in the way of the buttons.
##
## The keys are read from the Input Map, not typed in here. Give an action
## a different key in Project > Project Settings > Input Map and this card
## shows the new key by itself.

## What to show, top to bottom. On the left the word shown on screen, on the
## right the Input Map actions, separated by commas. Each action shows its
## first key.
@export var rows: Dictionary[String, String] = {
	"Lopen": "move_up,move_left,move_down,move_right",
	"Rennen": "sprint",
	"Actie": "interact",
	"Bouw": "choose_building",
	"Zet": "place_building",
}

## The touch controls. While they are showing, this card hides. Set in
## game.tscn. Without it the card is always shown.
@export var touch_controls: TouchControls

## How a key looks: a little light box with the letter in it.
@export var key_style: StyleBox

@onready var list: VBoxContainer = $Panel/List


var _suppressed := false


func _ready() -> void:
	for words in rows:
		_add_row(words, rows[words].split(",", false))
	if touch_controls:
		touch_controls.visibility_switched.connect(_on_touch_controls_switched)
		_on_touch_controls_switched(touch_controls.is_showing())


func _add_row(words: String, actions: PackedStringArray) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	for action in actions:
		var key := Label.new()
		key.text = key_name(action.strip_edges())
		key.custom_minimum_size = Vector2(30, 0)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_stylebox_override("normal", key_style)
		key.add_theme_color_override("font_color", Color(0.12, 0.12, 0.12))
		row.add_child(key)
	var label := Label.new()
	label.text = words
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	row.add_child(label)
	list.add_child(row)


func _on_touch_controls_switched(touch_shown: bool) -> void:
	visible = not touch_shown and not _suppressed


func suppress(value: bool) -> void:
	_suppressed = value
	_on_touch_controls_switched(touch_controls != null and touch_controls.is_showing())


## The name of the first key on an action, such as "E" or "Shift".
## Other parts of the screen use this too, so their hints always match the
## Input Map.
static func key_name(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key == null:
			continue
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return OS.get_keycode_string(code)
	return "?"
