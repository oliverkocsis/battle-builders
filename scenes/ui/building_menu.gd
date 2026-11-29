class_name BuildingMenu
extends CanvasLayer

## The Build button in the top-right corner, and the row of choices at the
## bottom of the screen while building.
##
## There is one button for every building in the ConstructionController's
## Buildings list, made when the game starts. Each one is a copy of the
## "Take down" button, so changing how that button looks in the editor
## changes all of them. Add a building to the list and it gets a button
## automatically.

## The construction controller this menu controls. Set in game.tscn.
@export var construction: ConstructionController

## Text on the top-right button while not building, and while building.
@export var build_text: String = "Build"
@export var done_text: String = "Done"

@onready var build_button: Button = $BuildButton
@onready var bar: PanelContainer = $Bar
@onready var choices: HBoxContainer = $Bar/Choices
@onready var dismantle_button: Button = $Bar/Choices/DismantleButton

## Makes the choices behave like radio buttons: pressing one releases the
## others, so you can always see which one is chosen.
var _group: ButtonGroup = ButtonGroup.new()

## Which button belongs to which building.
var _buttons: Dictionary[BuildingDefinition, Button] = {}


func _ready() -> void:
	bar.visible = false
	if construction == null:
		push_warning("BuildingMenu has no construction controller set in the Inspector")
		return

	for building in construction.buildings:
		_add_building_button(building)
	dismantle_button.button_group = _group
	dismantle_button.pressed.connect(construction.select_dismantle)

	build_button.pressed.connect(construction.toggle)
	construction.building_changed.connect(_on_building_changed)
	construction.selection_changed.connect(_show_selection)
	_on_building_changed(construction.is_active)
	_show_selection()


func _add_building_button(building: BuildingDefinition) -> void:
	var button := dismantle_button.duplicate(0) as Button
	button.name = building.id
	button.icon = building.icon
	button.text = "%d %s" % [building.cost_amount, building.cost_material.display_name]
	button.tooltip_text = building.display_name
	button.button_group = _group
	button.pressed.connect(construction.select_building.bind(building))
	choices.add_child(button)
	# Keep "Take down" as the last button.
	choices.move_child(button, dismantle_button.get_index())
	_buttons[building] = button


func _on_building_changed(active: bool) -> void:
	bar.visible = active
	build_button.text = done_text if active else build_text


## Shows the chosen building as pressed. set_pressed() also releases the
## other buttons in the group, and sends "toggled" but not "pressed", so it
## does not choose the building a second time.
func _show_selection() -> void:
	if construction.mode == ConstructionController.Mode.DISMANTLE:
		dismantle_button.set_pressed(true)
	elif _buttons.has(construction.selected_building):
		_buttons[construction.selected_building].set_pressed(true)
