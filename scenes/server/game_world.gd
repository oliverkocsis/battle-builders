extends SubViewport

const MAP := preload("res://scenes/world/village_map.tscn")
const CONSTRUCTION := preload("res://scenes/building/construction_controller.tscn")
const AVATAR := preload("res://scenes/player/player.tscn")

var map: Node2D
var construction: ConstructionController
var spawn: Vector2
var construction_range: float
var interaction_range: float
var avatar_radius: float
var resources: Dictionary[String, Collectable] = {}
var bounds: Rect2


func _ready() -> void:
	map = MAP.instantiate()
	add_child(map)
	spawn = map.get_node("PlayerSpawn").global_position
	construction = CONSTRUCTION.instantiate()
	construction.ground_layer = map.get_node("GroundLayer")
	construction.construction_layer = map.get_node("ConstructionLayer")
	add_child(construction)
	construction.set_process(false)
	construction.set_process_unhandled_input(false)
	for node in get_tree().get_nodes_in_group("collectables"):
		if map.is_ancestor_of(node):
			resources[str(map.get_path_to(node))] = node
	var avatar := AVATAR.instantiate() as Player
	construction_range = avatar.construction_range
	interaction_range = avatar.interaction_range
	var body_shape := avatar.get_node("CollisionShape2D") as CollisionShape2D
	avatar_radius = (body_shape.shape as CircleShape2D).radius
	avatar.free()
	var area := construction.ground_layer.get_used_rect()
	var size := Vector2(construction.ground_layer.tile_set.tile_size)
	bounds = Rect2(Vector2(area.position) * size, Vector2(area.size) * size)


func restore(data: Dictionary) -> void:
	for cell: Vector2i in data.buildings:
		var building := construction.find_building_by_id(data.buildings[cell])
		if building != null:
			construction.apply_build(building, cell)
	for key: String in data.resources:
		apply_resource(key, data.resources[key])


func apply_resource(key: String, remaining: int) -> void:
	var resource := resources.get(key) as Collectable
	if resource == null:
		return
	resource.quantity = remaining
	if remaining <= 0:
		resources.erase(key)
		resource.collision_layer = 0
		resource.queue_free()


func can_build(building: BuildingDefinition, cell: Vector2i, players: Dictionary) -> bool:
	if building == null or construction.is_protected(cell):
		return false
	if not construction.is_buildable_ground(building, cell):
		return false
	if construction.construction_layer.get_cell_source_id(cell) != -1:
		return false
	if construction.is_solid(building):
		var tile_size := Vector2(construction.construction_layer.tile_set.tile_size) - Vector2(2, 2)
		var center := construction.cell_to_world(cell)
		for state: Array in players.values():
			var distance := (Vector2(state[0]) - center).abs() - tile_size / 2.0
			if distance.max(Vector2.ZERO).length() < avatar_radius:
				return false
	return not construction.is_something_in_the_way(building, cell)


func can_collect(resource: Collectable, position: Vector2) -> bool:
	if resource == null or resource.resource_type == null or resource.quantity <= 0:
		return false
	var shape := resource.get_node("CollisionShape2D") as CollisionShape2D
	var circle := shape.shape as CircleShape2D
	return position.distance_to(shape.global_position) <= interaction_range + circle.radius
