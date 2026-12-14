extends Resource

## Shared geometry for the arena view and the relay simulation.
const TILE := 48
const BODY_RADIUS := 7.0

@export var size := Vector2i(16, 11)
@export var starts: Array[Vector2i] = [Vector2i(3, 5), Vector2i(12, 5)]
@export var obstacles: Array[Vector2i] = [
	Vector2i(0, 2), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2),
	Vector2i(15, 8), Vector2i(13, 10), Vector2i(13, 9), Vector2i(13, 8),
	Vector2i(7, 3), Vector2i(8, 7),
]
@export var challenge_range := 90.0
@export var challenge_seconds := 12.0
@export var round_seconds := 60.0
@export var hammer_reach := 78.0
@export var daze_seconds := 3.0
@export var recovery_seconds := 1.0
@export var placement_seconds := 1.1
@export var speed := 165.0
@export var pocket_limit := 4
@export var win_coins := 5


func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE).floor())


func center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func blocked(cell: Vector2i, walls: Dictionary) -> bool:
	return not Rect2i(Vector2i.ZERO, size).has_point(cell) or cell in obstacles or walls.has(cell)


func overlap(point: Vector2, cell: Vector2i) -> bool:
	var distance := (point - center(cell)).abs() - Vector2.ONE * (TILE / 2.0)
	return distance.max(Vector2.ZERO).length_squared() < BODY_RADIUS * BODY_RADIUS


func can_place(cell: Vector2i, walls: Dictionary, points: Array) -> bool:
	if blocked(cell, walls):
		return false
	for point: Vector2 in points:
		if overlap(point, cell):
			return false
	return true


func facing_cell(point: Vector2, facing: Vector2) -> Vector2i:
	var right := absf(facing.x) > absf(facing.y)
	var direction := Vector2i(int(signf(facing.x)), 0) if right else Vector2i(0, int(signf(facing.y)))
	return cell_at(point) + direction


func can_stand(point: Vector2, walls: Dictionary) -> bool:
	var first := cell_at(point - Vector2.ONE * BODY_RADIUS)
	var last := cell_at(point + Vector2.ONE * BODY_RADIUS)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if blocked(cell, walls) and overlap(point, cell):
				return false
	return true


func move(point: Vector2, change: Vector2, walls: Dictionary) -> Vector2:
	# At the simulation's physics rate a step is smaller than the body radius.
	# Slide along solid tiles but never slip diagonally between touching corners.
	var x := Vector2(change.x, 0)
	var y := Vector2(0, change.y)
	if can_stand(point + x, walls):
		point += x
	if can_stand(point + y, walls):
		point += y
	return point


func clear_swing(from: Vector2, to: Vector2, walls: Dictionary) -> bool:
	var first := cell_at(from.min(to) - Vector2.ONE * 0.001)
	var last := cell_at(from.max(to))
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if blocked(cell, walls):
				if _crosses_tile(from, to, cell):
					return false
	return true


func _crosses_tile(from: Vector2, to: Vector2, cell: Vector2i) -> bool:
	# Clip the swing segment against the tile on each axis, including its edges.
	var corner := Vector2(cell * TILE)
	var direction := to - from
	var entry := 0.0
	var exit := 1.0
	for axis in 2:
		if is_zero_approx(direction[axis]):
			if from[axis] < corner[axis] or from[axis] > corner[axis] + TILE:
				return false
			continue
		var first := (corner[axis] - from[axis]) / direction[axis]
		var last := (corner[axis] + TILE - from[axis]) / direction[axis]
		entry = maxf(entry, minf(first, last))
		exit = minf(exit, maxf(first, last))
	return entry <= exit


func trapped(point: Vector2, walls: Dictionary) -> bool:
	# A diagonal never bypasses a corner: every diagonal route has a
	# cardinal route through the same tiles, so only visit cardinal neighbors.
	var cell := cell_at(point)
	var seen := {cell: true}
	var pending: Array[Vector2i] = [cell]
	while not pending.is_empty():
		var current: Vector2i = pending.pop_back()
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor := current + direction
			if not seen.has(neighbor) and not blocked(neighbor, walls):
				seen[neighbor] = true
				if seen.size() > pocket_limit:
					return false
				pending.append(neighbor)
	return true
