class_name Collectable
extends StaticBody2D

## Something in the world the player can collect materials from, such as a
## tree or a rock.
##
## Collecting is always on purpose: the player walks up to it and presses
## Interact (E on a keyboard, the "Pak" button on a tablet). Every press
## gives some material and makes the object shake. When nothing is left,
## the object disappears.
##
## It is a StaticBody2D, so it is solid: the player walks around it, not
## through it. Any scene can become collectable by using this script and
## choosing a material in the Inspector.

## Which material this gives: drag a .tres file from the data folder here.
@export var resource_type: ResourceType

## How many it holds in total. When this reaches 0, the object disappears.
@export_range(1, 99) var quantity: int = 3

## How many the player gets per press of Interact.
@export_range(1, 99) var amount_per_collect: int = 1

## How far the object wobbles when collected from, in pixels.
@export var shake_strength: float = 2.0

## The picture that shakes and lights up. Leave empty to use the first
## Sprite2D child.
@export var sprite: Sprite2D

## Emitted every time the player collects from this object.
signal collected(material: ResourceType, amount: int)

## Emitted when the player tried to collect but had no room.
signal collect_blocked(material: ResourceType)

var _sprite_start_position: Vector2


func _ready() -> void:
	add_to_group("collectables")
	if sprite == null:
		sprite = _find_first_sprite()
	if sprite:
		_sprite_start_position = sprite.position


## Called by the player when they press Interact next to this object.
## Puts material into the inventory and returns how many were added.
## Returns 0 if the inventory had no room, and the object stays as it was.
func collect_into(inventory: Inventory) -> int:
	if resource_type == null:
		push_warning("%s has no resource_type chosen in the Inspector" % name)
		return 0

	var wanted: int = mini(amount_per_collect, quantity)
	var did_not_fit: int = inventory.add_items(resource_type, wanted)
	var added: int = wanted - did_not_fit
	if added == 0:
		collect_blocked.emit(resource_type)
		return 0

	quantity -= added
	collected.emit(resource_type, added)
	if quantity <= 0:
		queue_free()
	else:
		_shake()
	return added


## Makes the object look brighter while it is the one Interact would use,
## so the player can see what they are about to collect.
func set_highlighted(highlighted: bool) -> void:
	if sprite:
		sprite.modulate = Color(1.35, 1.35, 1.35) if highlighted else Color.WHITE


func _shake() -> void:
	if sprite == null:
		return
	var tween := create_tween()
	var start := _sprite_start_position
	tween.tween_property(sprite, "position", start + Vector2(shake_strength, 0), 0.04)
	tween.tween_property(sprite, "position", start - Vector2(shake_strength, 0), 0.08)
	tween.tween_property(sprite, "position", start, 0.04)


func _find_first_sprite() -> Sprite2D:
	for child in get_children():
		if child is Sprite2D:
			return child
	return null
