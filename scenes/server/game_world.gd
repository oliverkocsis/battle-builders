extends SubViewport

const MAP := preload("res://scenes/world/village_map.tscn")
const CONSTRUCTION := preload("res://scenes/building/construction_controller.tscn")
const Encounters := preload("res://scenes/server/slime_encounters.gd")
const AVATAR := preload("res://scenes/player/player.tscn")

var map: Node2D
var construction: ConstructionController
var spawn: Vector2
var construction_range: float
var interaction_range: float
var avatar_radius: float
var resources: Dictionary[String, Collectable] = {}
var bounds: Rect2
var encounters := Encounters.new()
var shops: Dictionary[String, TrailShop] = {}
var shoppers: Dictionary[int, TrailShop] = {}
var epochs: Dictionary[int, int] = {}
var health: Dictionary[int, int] = {}
var next_swing: Dictionary[int, int] = {}
var max_hearts: int
var hammer_reach: float
var swing_cooldown: float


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
	max_hearts = avatar.max_hearts
	hammer_reach = avatar.hammer_reach
	swing_cooldown = avatar.swing_cooldown
	var body_shape := avatar.get_node("CollisionShape2D") as CollisionShape2D
	avatar_radius = (body_shape.shape as CircleShape2D).radius
	avatar.free()
	var area := construction.ground_layer.get_used_rect()
	var size := Vector2(construction.ground_layer.tile_set.tile_size)
	bounds = Rect2(Vector2(area.position) * size, Vector2(area.size) * size)
	for shop: TrailShop in map.get_node("Shops").get_children():
		shops[str(shop.name)] = shop
	encounters.setup(map, construction, resources)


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
		encounters.refresh_cell(construction.world_to_cell(resource.global_position))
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

func target_for(kind: String, cell: Vector2i, key: String, players: Dictionary, origin: Vector2) -> ActionTarget:
	match kind:
		"collect":
			var resource := resources.get(key) as Collectable
			if resource != null and resource.quantity > 0:
				return ActionTarget.collectable(resource, key, interaction_range)
		"dismantle":
			if construction.player_built.has(cell):
				return ActionTarget.block(construction, cell, construction_range)
		"slime":
			var slime := encounters.slimes.get(key) as TrailSlime
			if slime != null and slime.active():
				return ActionTarget.new(kind, key, slime.global_position, hammer_reach)
		"shop":
			var shop := shops.get(key) as TrailShop
			if shop != null:
				return shop.doorway(origin)
		"friend":
			if key.is_valid_int() and players.has(key.to_int()):
				return ActionTarget.new(kind, key, players[key.to_int()][0], hammer_reach)
	return null


func visible_players(players: Dictionary) -> Dictionary:
	if shoppers.is_empty():
		return players
	var active := players.duplicate()
	for peer: int in shoppers:
		active.erase(peer)
	return active


func free_exit(shop: TrailShop, active: Dictionary) -> Variant:
	for point in shop.exit_points():
		if encounters.is_free(point, active):
			return point
	# Older worlds may already have construction on the marked exit tiles.
	var center := construction.world_to_cell(shop.global_position)
	for row in range(1, 5):
		for column in [0, -1, 1, -2, 2, -3, 3]:
			var point := construction.cell_to_world(center + Vector2i(column, row))
			if encounters.is_free(point, active):
				return point
	return null
