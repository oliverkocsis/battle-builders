extends Node2D

const DARK := Color("#513326")
const WOOD := Color("#a97048")
const INK := Color("#fff1c8")


func fold() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale:y", 0.03, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.28)
	tween.finished.connect(queue_free)


func _draw() -> void:
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.23))
	draw_circle(Vector2.ZERO, 37, Color(0.13, 0.08, 0.07, 0.28))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-34, -22, 68, 17), DARK)
	draw_rect(Rect2(-31, -19, 62, 11), WOOD)
	for x in [-35, 29]:
		draw_rect(Rect2(x, -26, 7, 29), DARK)
		draw_rect(Rect2(x + 2, -24, 3, 25), WOOD)
	draw_rect(Rect2(-40, -44, 80, 23), DARK)
	draw_rect(Rect2(-37, -41, 74, 17), Color("#855132"))
	draw_string(ThemeDB.fallback_font, Vector2(-40, -28), "Duel bezig",
		HORIZONTAL_ALIGNMENT_CENTER, 80, 13, INK)
