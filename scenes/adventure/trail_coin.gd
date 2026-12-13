class_name TrailCoin
extends Node2D

const ICON := preload("res://assets/ui/icon_coin.png")
var amount := 5
var available_after := 0
var _time := 0.0


func configure(point: Vector2, value: int, wait_seconds: float) -> void:
	position = point
	amount = value
	available_after = Time.get_ticks_msec() + int(wait_seconds * 1000)
	visible = wait_seconds <= 0.0


func _process(delta: float) -> void:
	if not visible and Time.get_ticks_msec() >= available_after:
		show()
	_time += delta
	queue_redraw()


func _draw() -> void:
	var lift := sin(_time * 5.0) * 2.0
	draw_circle(Vector2.ZERO, 9, Color(0.20, 0.14, 0.22, 0.35))
	draw_texture_rect(ICON, Rect2(-12, -30 + lift, 24, 24), false)
	var label := "+%d" % amount
	var point := Vector2(-24, -31 + lift)
	ThemeDB.fallback_font.draw_string_outline(get_canvas_item(), point, label,
		HORIZONTAL_ALIGNMENT_CENTER, 48, 15, 5, Color("#493248"))
	draw_string(ThemeDB.fallback_font, point, label, HORIZONTAL_ALIGNMENT_CENTER, 48, 15, Color("#fff0a1"))
