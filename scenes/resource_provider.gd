class_name ResourceProvider
extends Area2D

## Marks an object that provides resources when a player walks near it.
##
## When the player enters this area, they automatically collect the resource.
## The object is removed after collection (non-respawning for now).

## The resource type this object provides: Wood, Stone, Soil.
@export var resource_type: Resource

## How many items to give when collected.
@export var quantity: int = 1

## Distance at which the player can collect this resource.
@export var collection_range: float = 50.0

## Emitted when this resource is collected.
signal collected(resource: Resource, amount: int)


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	var player := area.get_parent() as Player
	if player:
		_collect_by_player(player)


## Player walked into the collection range. Add items to their inventory.
func _collect_by_player(player: Player) -> void:
	if resource_type == null:
		push_error("ResourceProvider has no resource_type configured")
		return

	var remaining: int = player.inventory.add_items(resource_type, quantity)
	collected.emit(resource_type, quantity - remaining)

	# Remove this resource from the scene once it has been collected.
	queue_free()
