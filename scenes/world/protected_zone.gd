@tool
class_name ProtectedZone
extends Node2D

## A patch of ground where nobody may build.
##
## The build brief protects the player spawn and the entrance to the boss
## clearing, so a wall can never block the way back in or the way to the
## Slime King. Drag a zone around in the editor to move it, and change its
## size in the Inspector. In the editor it shows as a red square; in the
## game it only shows while building, so the player can see why a spot is
## not allowed.
##
## "@tool" at the top makes this script run inside the editor too. That is
## what draws the red square while you are editing the map.

## How many tiles wide and tall the zone is.
@export var size_in_tiles: Vector2i = Vector2i(3, 3):
	set(value):
		size_in_tiles = value
		queue_redraw()

## How big one tile is, in pixels. Must match the map's tile size.
@export var tile_size: int = 32:
	set(value):
		tile_size = value
		queue_redraw()

## Broad world protection can be shown when building; shop doors just use the tile preview.
@export var show_build_overlay := true

## The colour of the square.
@export var zone_color: Color = Color(0.9, 0.2, 0.2, 0.25):
	set(value):
		zone_color = value
		queue_redraw()


func _ready() -> void:
	add_to_group("protected_zones")
	# In the game the zone starts hidden. The construction controller shows
	# it while the player is building.
	if not Engine.is_editor_hint():
		visible = false


## The zone as a rectangle in world pixels.
func get_world_rect() -> Rect2:
	var size := Vector2(size_in_tiles * tile_size)
	return Rect2(global_position - size / 2.0, size)


## True if this world position is inside the zone.
func contains_point(world_position: Vector2) -> bool:
	return get_world_rect().has_point(world_position)


func _draw() -> void:
	if not Engine.is_editor_hint() and not show_build_overlay:
		return
	var size := Vector2(size_in_tiles * tile_size)
	var rect := Rect2(-size / 2.0, size)
	draw_rect(rect, zone_color, true)
	draw_rect(rect, Color(zone_color, 0.9), false, 2.0)
