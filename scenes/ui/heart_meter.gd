extends Control

var hearts := 6
var maximum := 6

var _heart := PackedVector2Array([
	Vector2(0, 3), Vector2(3, 0), Vector2(8, 0), Vector2(11, 3), Vector2(14, 0),
	Vector2(19, 0), Vector2(22, 3), Vector2(22, 9), Vector2(11, 20), Vector2(0, 9),
])


func set_health(current: int, total: int) -> void:
	hearts = current
	maximum = total
	queue_redraw()


func _draw() -> void:
	var border := _heart.duplicate()
	border.append(_heart[0])
	for index in maximum:
		draw_set_transform(Vector2(3 + 28 * index, 4))
		draw_colored_polygon(_heart, Color("#f27c75") if index < hearts else Color("#654752"))
		draw_polyline(border, Color("#301f31"), 3)
		if index < hearts:
			draw_rect(Rect2(4, 3, 4, 3), Color("#ffd5bb"))
