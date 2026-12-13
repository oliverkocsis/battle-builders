@tool
class_name TrailShop
extends StaticBody2D

const CATALOG: Array[HammerDefinition] = [
	preload("res://data/hammer_wood.tres"),
	preload("res://data/hammer_stone.tres"),
	preload("res://data/hammer_iron.tres"),
]

@export var shop_name := "Dorpswinkel"
@export var door_reach := 50.0


func doorway(origin: Vector2) -> ActionTarget:
	var offset := origin - global_position
	if offset.y < 3.0 or absf(offset.x) > 40.0:
		return null
	return ActionTarget.new("shop", str(name), global_position, door_reach, "Naar binnen")


func exit_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for marker: Marker2D in $Exits.get_children():
		points.append(marker.global_position)
	return points


func footprint() -> Rect2:
	var body: CollisionShape2D = $CollisionShape2D
	return Rect2(body.global_position - body.shape.size / 2.0, body.shape.size)


func _draw() -> void:
	draw_rect(Rect2(-32, -40, 68, 46), Color(0.18, 0.19, 0.14, 0.24))
	draw_rect(Rect2(-30, -42, 60, 42), Color("#483533"))
	draw_rect(Rect2(-27, -39, 54, 37), Color("#c19060"))
	for y in [-35, -27, -18, -9]:
		draw_rect(Rect2(-26, y, 52, 1), Color("#a77452"))
	for x in [-27, 24]:
		draw_rect(Rect2(x, -43, 3, 41), Color("#704837"))
	var roof := PackedVector2Array([Vector2(-36, -39), Vector2(-27, -59), Vector2(27, -59),
		Vector2(36, -39), Vector2(36, -35), Vector2(-36, -35)])
	draw_colored_polygon(roof, Color("#673e42"))
	draw_rect(Rect2(-27, -56, 54, 5), Color("#b76d57"))
	draw_rect(Rect2(-31, -49, 62, 4), Color("#a95f51"))
	draw_rect(Rect2(-35, -42, 70, 4), Color("#e29661"))
	draw_rect(Rect2(-10, -26, 20, 26), Color("#483533"))
	draw_rect(Rect2(-7, -23, 14, 22), Color("#855439"))
	draw_rect(Rect2(-5, -21, 10, 4), Color("#e5b481"))
	draw_rect(Rect2(3, -11, 3, 3), Color("#ffde87"))
	draw_rect(Rect2(-13, 0, 26, 4), Color("#d8bf8d"))
	for x in [-23, 13]:
		draw_rect(Rect2(x, -25, 10, 12), Color("#523b3a"))
		draw_rect(Rect2(x + 2, -23, 6, 8), Color("#ffdc8d"))
	draw_rect(Rect2(-18, -53, 36, 20), Color("#513b3d"))
	draw_rect(Rect2(-16, -51, 32, 16), Color("#e6bc76"))
	HammerDefinition.draw_icon(self, Vector2(0, -42), Color("#969b9a"), 0.63)
