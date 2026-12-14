extends RefCounted

const RULES = preload("res://data/trap_your_friend.tres")

var id: int
var ends_at: int
var gate: Vector2
var entries: Dictionary
var fighters: Dictionary = {}
var walls: Dictionary = {}


func _init(sequence: int, from: int, to: int, entries_by_peer: Dictionary, now: int) -> void:
	id = sequence
	ends_at = now + int(RULES.round_seconds * 1000)
	entries = entries_by_peer
	gate = Vector2(entries[from][0]).lerp(entries[to][0], 0.5)
	var peers := [from, to]
	for index in peers.size():
		var facing := Vector2.RIGHT if index == 0 else Vector2.LEFT
		fighters[peers[index]] = {
			"point": RULES.center(RULES.starts[index]), "facing": facing,
			"input": Vector2.ZERO, "input_until": now, "velocity": Vector2.ZERO,
			"dazed_until": now, "immune_until": now, "next_wall": now, "next_swing": now,
		}


func opponent(peer: int) -> int:
	for other: int in fighters:
		if other != peer:
			return other
	return 0


func set_input(peer: int, direction: Vector2, now: int) -> void:
	var fighter: Dictionary = fighters[peer]
	if direction.is_finite() and now >= fighter.dazed_until:
		fighter.input = direction.limit_length()
		fighter.input_until = now + 250


func advance(delta: float, now: int) -> void:
	for fighter: Dictionary in fighters.values():
		var direction: Vector2 = fighter.input if now < fighter.input_until else Vector2.ZERO
		if direction != Vector2.ZERO:
			fighter.facing = direction
		var point: Vector2 = fighter.point
		fighter.point = RULES.move(point, direction * RULES.speed * delta, walls)
		fighter.velocity = (fighter.point - point) / delta


func pose(peer: int, now: int) -> Array:
	var fighter: Dictionary = fighters[peer]
	return [fighter.point, fighter.velocity, fighter.facing,
		maxi(0, fighter.dazed_until - now), maxi(0, fighter.next_wall - now)]


func swing(peer: int, now: int, cooldown: float) -> Dictionary:
	var fighter: Dictionary = fighters[peer]
	if now < fighter.dazed_until or now < fighter.next_swing:
		return {}
	fighter.next_swing = now + int(cooldown * 1000)
	var other := opponent(peer)
	var target: Dictionary = fighters[other]
	var offset: Vector2 = target.point - fighter.point
	var dazed: int = 0
	if now >= target.immune_until and offset.length() <= RULES.hammer_reach \
			and (offset.is_zero_approx() or offset.normalized().dot(Vector2(fighter.facing).normalized()) >= 0.45) \
			and RULES.clear_swing(fighter.point, target.point, walls):
		target.dazed_until = now + int(RULES.daze_seconds * 1000)
		target.immune_until = target.dazed_until + int(RULES.recovery_seconds * 1000)
		target.input = Vector2.ZERO
		target.velocity = Vector2.ZERO
		dazed = other
	return {"point": fighter.point, "facing": fighter.facing, "dazed": dazed}


func build(peer: int, cell: Vector2i, now: int) -> bool:
	var fighter: Dictionary = fighters[peer]
	if now < fighter.dazed_until or now < fighter.next_wall \
			or cell != RULES.facing_cell(fighter.point, fighter.facing) \
			or not RULES.can_place(cell, walls, [fighter.point, fighters[opponent(peer)].point]):
		return false
	walls[cell] = true
	fighter.next_wall = now + int(RULES.placement_seconds * 1000)
	return true


func trapped_players() -> Array[int]:
	var trapped: Array[int] = []
	for peer: int in fighters:
		if RULES.trapped(fighters[peer].point, walls):
			trapped.append(peer)
	return trapped
