class_name BuildingPanel
extends CanvasLayer

## The building part of the screen, at the top in the middle.
##
## - While the Bouw list is open, it shows a card for everything you can
##   build, plus "Niets" to stop building. The chosen card has a yellow
##   edge. On a keyboard you move along with left and right; on a tablet
##   you tap a card.
## - When the list is closed, it shows what you chose and what it costs:
##   for example "Houten muur · 2 hout". Nothing chosen, nothing shown.
##
## The cards are made from the ConstructionController's Buildings list, so a
## new building added there gets a card by itself.

## The construction controller whose list is shown. Set in game.tscn.
@export var construction: ConstructionController

## The touch controls. Used to show the right hint: tapping on a tablet,
## keys on a computer. Set in game.tscn.
@export var touch_controls: TouchControls

## What the card for "nothing" says.
@export var nothing_text: String = "Niets"

## How a card looks, and how the chosen card looks.
@export var card_style: StyleBox
@export var chosen_card_style: StyleBox

@onready var panel: PanelContainer = $Panel
@onready var icon: TextureRect = $Panel/Row/Icon
@onready var label: Label = $Panel/Row/Label
@onready var chooser: PanelContainer = $Chooser
@onready var cards: HBoxContainer = $Chooser/Column/Cards
@onready var hint: Label = $Chooser/Column/Hint

## One card per choice, in the same order as construction.get_choices().
var _cards: Array[Button] = []


func _ready() -> void:
	chooser.visible = false
	if construction == null:
		push_warning("BuildingPanel has no construction controller set in the Inspector")
		panel.visible = false
		return
	for building in construction.get_choices():
		_add_card(building)
	construction.selection_changed.connect(_refresh)
	construction.choosing_changed.connect(_refresh)
	if touch_controls:
		touch_controls.visibility_switched.connect(func(_shown: bool) -> void: _refresh())
	_refresh()


func _add_card(building: BuildingDefinition) -> void:
	var card := Button.new()
	card.custom_minimum_size = Vector2(124, 118)
	card.focus_mode = Control.FOCUS_NONE  # keys must not "click" a card
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)

	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(48, 48)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)

	var words := Label.new()
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 17)
	words.add_theme_color_override("font_color", Color.WHITE)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(words)

	if building == null:
		words.text = nothing_text
	else:
		picture.texture = building.icon
		words.text = "%s\n%d %s" % [building.display_name, building.cost_amount,
			building.cost_material.display_name.to_lower()]

	# Tapping a card chooses it and closes the list.
	card.pressed.connect(_on_card_pressed.bind(building))
	cards.add_child(card)
	_cards.append(card)


func _on_card_pressed(building: BuildingDefinition) -> void:
	construction.select_building(building)
	construction.close_chooser()


func _refresh() -> void:
	var building := construction.selected_building
	chooser.visible = construction.is_choosing
	panel.visible = building != null and not construction.is_choosing

	var choices := construction.get_choices()
	for i in _cards.size():
		var style := chosen_card_style if choices[i] == building else card_style
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			_cards[i].add_theme_stylebox_override(state, style)

	hint.text = _hint_text()

	if building != null:
		icon.texture = building.icon
		label.text = "%s · %d %s" % [
			building.display_name, building.cost_amount,
			building.cost_material.display_name.to_lower()]


## The line under the cards that says how to choose.
func _hint_text() -> String:
	if touch_controls and touch_controls.is_showing():
		return "Tik op wat je wilt bouwen"
	return "Kies met %s en %s · klaar met %s" % [
		KeyHelp.key_name("move_left"), KeyHelp.key_name("move_right"),
		KeyHelp.key_name("choose_building")]
