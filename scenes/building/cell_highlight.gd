class_name CellHighlight
extends Node2D

## Draws a square around one tile of the world: the tile the player is
## aiming at.
##
## It can also show a see-through "ghost" of the block that would be built
## there. Green means "you can build here"; red with a cross means "you
## can't". The cross matters: someone who cannot tell red from green can
## still see the difference.

## Size of one tile in pixels. Must match the map.
@export var tile_size: int = 32

@export var valid_color: Color = Color(0.35, 1.0, 0.45)
@export var invalid_color: Color = Color(1.0, 0.3, 0.25)

## Colour used when taking a building down.
@export var dismantle_color: Color = Color(1.0, 0.75, 0.2)

## How thick the outline is, in pixels.
@export var outline_width: float = 2.0

## How see-through the ghost block is. 0 is invisible, 1 is solid.
@export_range(0.0, 1.0) var ghost_opacity: float = 0.55

## Whether the aimed-at tile can be used right now.
var is_valid: bool = true:
	set(value):
		is_valid = value
		queue_redraw()

## True when the player is taking buildings down instead of building.
var is_dismantling: bool = false:
	set(value):
		is_dismantling = value
		queue_redraw()

## The picture of the block to build, and which part of it to draw.
## Leave the texture empty to draw only the outline.
var ghost_texture: Texture2D = null
var ghost_region: Rect2 = Rect2()


## Shows the picture of the block that would be built.
func set_ghost(texture: Texture2D, region: Rect2) -> void:
	ghost_texture = texture
	ghost_region = region
	queue_redraw()


func _draw() -> void:
	var half := tile_size / 2.0
	var rect := Rect2(-half, -half, tile_size, tile_size)
	var color := invalid_color
	if is_valid:
		color = dismantle_color if is_dismantling else valid_color

	if ghost_texture and not is_dismantling:
		var tint := Color(color, ghost_opacity)
		draw_texture_rect_region(ghost_texture, rect, ghost_region, tint)
	else:
		draw_rect(rect, Color(color, 0.2), true)

	draw_rect(rect, color, false, outline_width)

	if not is_valid:
		# A cross, so "not allowed" does not depend on colour alone.
		var inset := half - 6.0
		draw_line(Vector2(-inset, -inset), Vector2(inset, inset), color, outline_width + 1.0)
		draw_line(Vector2(-inset, inset), Vector2(inset, -inset), color, outline_width + 1.0)
