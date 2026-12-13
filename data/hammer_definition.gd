class_name HammerDefinition
extends Resource

@export var id := "wood"
@export var display_name := "Houten hamer"
@export_range(0, 999) var price := 0
@export_range(1, 20) var damage := 1
@export var head_color := Color("#bf8560")


static func draw_icon(canvas: CanvasItem, at: Vector2, head: Color, size: float = 1.0) -> void:
	var handle := Vector2(-7, 9) * size
	var top := Vector2(5, -7) * size
	var edge := Vector2(8, 6) * size
	canvas.draw_line(at + handle, at + top, Color("#463044"), 6 * size)
	canvas.draw_line(at + handle, at + top, Color("#c58c5a"), 3 * size)
	canvas.draw_line(at + top - edge, at + top + edge, Color("#463044"), 10 * size)
	canvas.draw_line(at + top - edge, at + top + edge, head, 6 * size)
