extends RefCounted

signal player_hurt(peer_id: int, damage: int)
signal effect(kind: String, position: Vector2, direction: Vector2)

const ROUTE_INTERVAL := 0.22
const PERSONAL_SPACE := 32.0
const ACTOR_RADIUS := 16.0

var slimes: Dictionary[String, TrailSlime] = {}
var construction: ConstructionController
var navigation := AStarGrid2D.new()
var _route_revision := 0
var _shop_footprints: Array[Rect2] = []


func setup(map: Node2D, controller: ConstructionController, resources: Dictionary) -> void:
	construction = controller
	for slime: TrailSlime in map.get_node("Slimes").get_children():
		slimes[str(slime.name)] = slime
		slime.set_process(false)
	for shop: TrailShop in map.get_node("Shops").get_children():
		_shop_footprints.append(shop.footprint())
	navigation.region = construction.ground_layer.get_used_rect()
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	navigation.update()
	for y in range(navigation.region.position.y, navigation.region.end.y):
		for x in range(navigation.region.position.x, navigation.region.end.x):
			refresh_cell(Vector2i(x, y))
	for resource: Collectable in resources.values():
		var cell := construction.world_to_cell(resource.global_position)
		navigation.set_point_solid(cell)
	construction.construction_changed.connect(refresh_cell)


func refresh_cell(cell: Vector2i) -> void:
	if not navigation.region.has_point(cell):
		return
	var ground := construction.ground_layer.get_cell_tile_data(cell)
	var built := construction.construction_layer.get_cell_tile_data(cell)
	var blocked := ground == null or ground.get_collision_polygons_count(0) > 0
	blocked = blocked or (built != null and built.get_collision_polygons_count(0) > 0)
	if not blocked:
		var point := construction.cell_to_world(cell)
		for footprint in _shop_footprints:
			if footprint.has_point(point):
				blocked = true
				break
	navigation.set_point_solid(cell, blocked)
	_route_revision += 1


func hit(slime: TrailSlime, ticket: String, damage: int) -> void:
	slime.hitters[ticket] = true
	slime.hearts = maxi(0, slime.hearts - damage)
	if slime.hearts == 0:
		slime.attack_peer = 0
		slime.set_phase(TrailSlime.Phase.EXIT, slime.exit_seconds)
	elif slime.phase == TrailSlime.Phase.IDLE:
		slime.set_phase(TrailSlime.Phase.CHASE)


func snapshot() -> Dictionary:
	var states := {}
	for key in slimes:
		states[key] = slimes[key].network_state()
	return states


func tick(delta: float, players: Dictionary, tickets: Dictionary) -> void:
	var committed := {}
	for slime: TrailSlime in slimes.values():
		if slime.attack_peer != 0:
			committed[slime.attack_peer] = true
	for slime: TrailSlime in slimes.values():
		_tick_slime(slime, delta, players, tickets, committed)


func _tick_slime(slime: TrailSlime, delta: float, players: Dictionary, tickets: Dictionary,
		committed: Dictionary) -> void:
	slime.remaining -= delta
	slime.cooldown = maxf(0.0, slime.cooldown - delta)
	match slime.phase:
		TrailSlime.Phase.EXIT:
			if slime.remaining <= slime.exit_seconds * 0.46 and not slime.hitters.is_empty():
				effect.emit("pop", slime.global_position, Vector2.ZERO)
				slime.hitters.clear()
			if slime.remaining <= 0.0:
				slime.set_phase(TrailSlime.Phase.GONE, slime.return_seconds)
			return
		TrailSlime.Phase.GONE:
			if slime.remaining <= 0.0 and is_free(slime.spawn, players):
				slime.global_position = slime.spawn
				_reset(slime)
				effect.emit("return", slime.spawn, Vector2.ZERO)
			return
		TrailSlime.Phase.IDLE:
			return

	var target := _closest_hitter(slime, players, tickets)
	if target == 0:
		_reset(slime)
		return

	if slime.phase == TrailSlime.Phase.WARNING:
		if not players.has(slime.attack_peer) or _blocked(slime, slime.landing):
			_end_attack(slime)
		elif slime.remaining <= 0.0:
			slime.takeoff = slime.global_position
			slime.set_phase(TrailSlime.Phase.JUMP, slime.jump_seconds)
		return
	if slime.phase == TrailSlime.Phase.JUMP:
		var progress := 1.0 - clampf(slime.remaining / slime.jump_seconds, 0.0, 1.0)
		var destination := slime.takeoff.lerp(slime.landing, progress)
		if slime.move_and_collide(destination - slime.global_position) != null:
			_end_attack(slime)
		elif slime.remaining <= 0.0:
			var peer := slime.attack_peer
			_end_attack(slime)
			if players.has(peer) and slime.global_position.distance_to(players[peer][0]) <= slime.landing_radius \
					and not _blocked(slime, players[peer][0]):
				player_hurt.emit(peer, slime.attack_damage)
		return

	var point: Vector2 = players[target][0]
	var distance := slime.global_position.distance_to(point)
	var direct := not _blocked(slime, point)
	var landing_point := point.move_toward(slime.global_position, slime.jump_standoff)
	if direct and distance <= slime.jump_range and slime.cooldown <= 0.0 and not committed.has(target) \
			and not slime.test_move(slime.global_transform, landing_point - slime.global_position):
		slime.route.clear()
		slime.attack_peer = target
		committed[target] = true
		slime.landing = landing_point
		slime.set_phase(TrailSlime.Phase.WARNING, slime.warning_seconds)
	elif direct and distance <= PERSONAL_SPACE:
		slime.route.clear()
	elif direct and not slime.test_move(slime.global_transform,
			slime.global_position.direction_to(point) * (distance - PERSONAL_SPACE)):
		# A ray alone misses corners that the slime's wider body would clip.
		slime.route.clear()
		slime.move_and_collide(slime.global_position.direction_to(point) * slime.chase_speed * delta)
	else:
		_follow_route(slime, point, delta)


func _follow_route(slime: TrailSlime, target: Vector2, delta: float) -> void:
	var goal := construction.world_to_cell(target)
	slime.route_timer -= delta
	if slime.route_revision != _route_revision or slime.route_goal != goal or (slime.route.is_empty() and slime.route_timer <= 0.0):
		slime.route_timer = ROUTE_INTERVAL
		slime.route_goal = goal
		slime.route_revision = _route_revision
		var cell := construction.world_to_cell(slime.global_position)
		slime.route.clear()
		if navigation.region.has_point(cell) and navigation.region.has_point(goal) \
				and not navigation.is_point_solid(cell) and not navigation.is_point_solid(goal):
			slime.route = navigation.get_id_path(cell, goal)
			if slime.route.size() > 1:
				# Center on the current cell before turning into a narrow passage.
				if slime.global_position.distance_to(construction.cell_to_world(cell)) <= 2.0:
					slime.route.pop_front()
	if slime.route.is_empty():
		return
	var next := construction.cell_to_world(slime.route.front())
	var step := slime.global_position.move_toward(next, delta * slime.chase_speed)
	slime.move_and_collide(step - slime.global_position)
	if slime.global_position.distance_to(next) <= 2.0:
		slime.route.pop_front()


func _closest_hitter(slime: TrailSlime, players: Dictionary, tickets: Dictionary) -> int:
	var closest := 0
	var distance := slime.chase_range
	for peer: int in players:
		var gap := slime.global_position.distance_to(players[peer][0])
		if gap <= distance and slime.hitters.has(tickets.get(peer, "")):
			closest = peer
			distance = gap
	return closest


func _blocked(slime: TrailSlime, point: Vector2) -> bool:
	return not ActionTarget.obstacle(slime.get_world_2d(), slime.global_position, point).is_empty()


func _end_attack(slime: TrailSlime) -> void:
	slime.set_phase(TrailSlime.Phase.CHASE)
	slime.attack_peer = 0
	slime.cooldown = slime.jump_cooldown


func _reset(slime: TrailSlime) -> void:
	slime.hearts = slime.max_hearts
	slime.hitters.clear()
	slime.attack_peer = 0
	slime.cooldown = 0.0
	slime.route.clear()
	slime.set_phase(TrailSlime.Phase.IDLE)


func is_free(point: Vector2, players: Dictionary) -> bool:
	var cell := construction.world_to_cell(point)
	if not navigation.region.has_point(cell) or navigation.is_point_solid(cell):
		return false
	for state: Array in players.values():
		if point.distance_to(state[0]) < ACTOR_RADIUS:
			return false
	for slime: TrailSlime in slimes.values():
		if slime.active() and point.distance_to(slime.global_position) < ACTOR_RADIUS:
			return false
	return true
