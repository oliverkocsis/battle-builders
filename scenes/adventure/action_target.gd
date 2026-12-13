class_name ActionTarget
extends RefCounted

const OBSTACLES := 2 | 16
const FACING_THRESHOLD := 0.60

var kind: String
var key: String
var point: Vector2
var reach: float
var label: String
var body: RID
var wall_cell: Variant


func _init(type: String, id: String, target: Vector2, distance: float, description: String = "") -> void:
	kind = type
	key = id
	point = target
	reach = distance
	label = description


func can_reach(world: World2D, origin: Vector2, facing: Vector2, layer: TileMapLayer) -> bool:
	var offset := point - origin
	if offset.length_squared() > reach * reach:
		return false
	if not offset.is_zero_approx() and offset.normalized().dot(facing.normalized()) < FACING_THRESHOLD:
		return false
	var hit := obstacle(world, origin, point)
	if hit.is_empty() or hit.rid == body:
		return true
	if wall_cell == null or hit.collider != layer:
		return false
	# Physics bodies can represent a TileMapLayer quadrant, not a single cell.
	var inside: Vector2 = hit.position + offset.normalized() * 0.1
	return layer.local_to_map(layer.to_local(inside)) == wall_cell


static func obstacle(world: World2D, origin: Vector2, destination: Vector2) -> Dictionary:
	if origin.is_equal_approx(destination):
		return {}
	return world.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(origin, destination, OBSTACLES))


static func closest(candidates: Array[ActionTarget], world: World2D, origin: Vector2,
		facing: Vector2, layer: TileMapLayer) -> ActionTarget:
	var winner: ActionTarget
	var distance := INF
	for candidate in candidates:
		var candidate_distance := origin.distance_squared_to(candidate.point)
		if candidate_distance < distance and candidate.can_reach(world, origin, facing, layer):
			winner = candidate
			distance = candidate_distance
	return winner


static func collectable(target: Collectable, key: String, interaction_range: float) -> ActionTarget:
	var shape := target.get_node("CollisionShape2D") as CollisionShape2D
	var reach := interaction_range + (shape.shape as CircleShape2D).radius
	var label := "Hak hout" if target.resource_type.id == "wood" else "Hak steen"
	var candidate := ActionTarget.new("collect", key, shape.global_position, reach, label)
	candidate.body = target.get_rid()
	return candidate


static func block(construction: ConstructionController, cell: Vector2i, reach: float) -> ActionTarget:
	var candidate := ActionTarget.new("dismantle", "", construction.cell_to_world(cell), reach, "Haal weg")
	candidate.wall_cell = cell
	return candidate
