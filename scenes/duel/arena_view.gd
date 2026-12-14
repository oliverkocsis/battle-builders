extends Node2D

const Rules = preload("res://data/trap_your_friend.tres")
const Wall = preload("res://data/building_wooden_wall.tres")
const ORIGIN := Vector2(10000, 10000)

var walls: Dictionary = {}
var aim := Vector2i.ZERO
var aim_valid := false


func _ready() -> void:
	position = ORIGIN
	var camera := Camera2D.new()
	camera.position = Vector2(Rules.size * Rules.TILE) / 2.0
	add_child(camera)
	camera.make_current()


func _draw() -> void:
	var size := Vector2(Rules.size * Rules.TILE)
	draw_rect(Rect2(-Vector2(1280, 720), size + Vector2(2560, 1440)), Color("#263343"))
	draw_rect(Rect2(-Vector2(8, 8), size + Vector2(16, 16)), Color("#bd9064"))
	for y in Rules.size.y:
		for x in Rules.size.x:
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(cell * Rules.TILE), Vector2.ONE * Rules.TILE)
			if walls.has(cell):
				draw_rect(rect, Color("#6a422d"))
				draw_texture_rect(Wall.icon, rect.grow(-1), false)
			elif cell in Rules.obstacles:
				draw_rect(rect, Color("#485462"))
				draw_rect(rect.grow(-4), Color("#667380"))
			else:
				var ground := Color("#d2b686") if (x + y) % 2 == 0 else Color("#dcbe8d")
				draw_rect(rect, ground)
				draw_rect(rect, Color("#bf9d72"), false, 1.0)
	if Rect2i(Vector2i.ZERO, Rules.size).has_point(aim):
		var rect := Rect2(Vector2(aim * Rules.TILE), Vector2.ONE * Rules.TILE).grow(-3)
		var ink := Color("#27634f") if aim_valid else Color("#8d3936")
		draw_rect(rect, ink, false, 3)
		if not aim_valid:
			draw_line(rect.position, rect.end, ink, 2)
			draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), ink, 2)
