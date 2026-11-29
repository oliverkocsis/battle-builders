class_name BuildingPanel
extends CanvasLayer

## Shows at the top of the screen what Bouw has chosen, and what it costs:
## for example "Houten muur · 2 hout". Hidden when nothing is chosen.

## The construction controller whose choice is shown. Set in game.tscn.
@export var construction: ConstructionController

@onready var panel: PanelContainer = $Panel
@onready var icon: TextureRect = $Panel/Row/Icon
@onready var label: Label = $Panel/Row/Label


func _ready() -> void:
	if construction == null:
		push_warning("BuildingPanel has no construction controller set in the Inspector")
		panel.visible = false
		return
	construction.selection_changed.connect(_show_selection)
	_show_selection()


func _show_selection() -> void:
	var building := construction.selected_building
	panel.visible = building != null
	if building == null:
		return
	icon.texture = building.icon
	label.text = "%s · %d %s" % [
		building.display_name, building.cost_amount,
		building.cost_material.display_name.to_lower()]
