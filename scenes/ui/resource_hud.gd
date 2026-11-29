class_name ResourceHUD
extends CanvasLayer

## Displays the player's collected resources and coins on screen.
##
## Shows a small HUD in the top-left corner with icons and quantities for
## the player's resources (wood, stone, soil) and coins.

@export var wood_resource: Resource
@export var stone_resource: Resource
@export var soil_resource: Resource

@onready var wood_label: Label = $MarginContainer/VBoxContainer/WoodRow/Label
@onready var stone_label: Label = $MarginContainer/VBoxContainer/StoneRow/Label
@onready var soil_label: Label = $MarginContainer/VBoxContainer/SoilRow/Label
@onready var coins_label: Label = $MarginContainer/VBoxContainer/CoinsRow/Label

var player: Player


func _ready() -> void:
	player = get_tree().root.get_child(0).find_child("Player", true, false)
	if player and player.inventory:
		player.inventory.inventory_changed.connect(_on_inventory_changed)
		_update_display()


func _on_inventory_changed() -> void:
	_update_display()


func _update_display() -> void:
	if not player or not player.inventory:
		return

	if wood_resource:
		wood_label.text = "%dx" % player.inventory.get_quantity(wood_resource)
	if stone_resource:
		stone_label.text = "%dx" % player.inventory.get_quantity(stone_resource)
	if soil_resource:
		soil_label.text = "%dx" % player.inventory.get_quantity(soil_resource)

	coins_label.text = "%d coins" % player.inventory.coins
