extends SceneTree

## Headless smoke test for the V0.1 foundation.
##
## Loads the real game scene and checks the things the build brief's
## acceptance criteria ask for: the player exists, moves, is stopped by
## solid tiles, and is followed by a camera.
##
## Run it with:
##   godot --headless --path . --script tests/smoke_test.gd

var failures: int = 0


func check(label: String, condition: bool) -> void:
	if condition:
		print("  PASS  ", label)
	else:
		print("  FAIL  ", label)
		failures += 1


func _initialize() -> void:
	var game: Node = load("res://scenes/main/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var player: CharacterBody2D = game.get_node("Player")
	var map: Node2D = game.get_node("VillageMap")
	var ground: TileMapLayer = map.get_node("GroundLayer")

	print("\n--- scene structure ---")
	check("player is a CharacterBody2D", player is CharacterBody2D)
	check("player has a Camera2D", player.has_node("Camera2D"))
	check("player has an AnimatedSprite2D", player.has_node("AnimatedSprite2D"))
	check("ground layer has a tile set", ground.tile_set != null)

	print("\n--- map ---")
	var used: Rect2i = ground.get_used_rect()
	check("map is at least 64x64 tiles (is %dx%d)" % [used.size.x, used.size.y],
		used.size.x >= 64 and used.size.y >= 64)
	var trees := 0
	var rocks := 0
	for child in map.get_node("Objects").get_children():
		if child.name.begins_with("Tree"):
			trees += 1
		elif child.name.begins_with("Rock"):
			rocks += 1
	check("map contains trees (%d)" % trees, trees > 0)
	check("map contains rocks (%d)" % rocks, rocks > 0)
	check("map has a spawn marker", map.has_node("PlayerSpawn"))

	print("\n--- spawn ---")
	var spawn: Marker2D = map.get_node("PlayerSpawn")
	check("player starts at the spawn marker",
		player.global_position.distance_to(spawn.global_position) < 1.0)
	var spawn_tile: Vector2i = ground.local_to_map(ground.to_local(spawn.global_position))
	var spawn_data: TileData = ground.get_cell_tile_data(spawn_tile)
	check("spawn is not inside a solid tile",
		spawn_data != null and spawn_data.get_collision_polygons_count(0) == 0)

	print("\n--- movement ---")
	var start: Vector2 = player.global_position
	await _drive(player, Vector2.RIGHT, 30)
	var moved_right: float = player.global_position.x - start.x
	check("player moves right when driven right (%.1f px)" % moved_right, moved_right > 20.0)

	player.global_position = start
	player.velocity = Vector2.ZERO
	await _drive(player, Vector2.DOWN, 30)
	var moved_down: float = player.global_position.y - start.y
	check("player moves down when driven down (%.1f px)" % moved_down, moved_down > 20.0)

	print("\n--- diagonal speed ---")
	# Diagonal movement must not be faster than straight movement.
	# Compare the top speed reached, not distance travelled, because the two
	# runs spend different amounts of time accelerating.
	player.global_position = start
	player.velocity = Vector2.ZERO
	await _drive(player, Vector2.RIGHT, 60)
	var straight_speed: float = player.velocity.length()

	player.global_position = start
	player.velocity = Vector2.ZERO
	await _drive(player, Vector2(1, 1).normalized(), 60)
	var diagonal_speed: float = player.velocity.length()
	check("diagonal speed matches straight speed (%.1f vs %.1f px/s)"
			% [diagonal_speed, straight_speed],
		absf(diagonal_speed - straight_speed) < 1.0)
	check("top speed is the exported movement_speed (%.1f px/s)" % straight_speed,
		absf(straight_speed - player.movement_speed) < 1.0)

	print("\n--- collisions ---")
	# Walk hard into the stone border at the top of the map for a long time.
	# Stone must stop the player before they leave the map.
	player.global_position = Vector2(36 * 32 + 16, 5 * 32)
	player.velocity = Vector2.ZERO
	await _drive(player, Vector2.UP, 180)
	check("stone tiles block the player (stopped at y=%.0f)" % player.global_position.y,
		player.global_position.y > 2 * 32)

	# Walk into a tree trunk.
	var tree: Node2D = null
	for child in map.get_node("Objects").get_children():
		if child.name.begins_with("Tree"):
			tree = child
			break
	player.global_position = tree.global_position + Vector2(0, 80)
	player.velocity = Vector2.ZERO
	await _drive(player, Vector2.UP, 90)
	check("trees block the player (%.0f px away)" % player.global_position.distance_to(tree.global_position),
		player.global_position.y > tree.global_position.y)

	print("\n--- camera ---")
	var camera: Camera2D = player.get_node("Camera2D")
	check("camera moves with the player",
		camera.global_position.distance_to(player.global_position) < 1.0)

	print("\n--- inspector values ---")
	check("movement_speed is exported and 150", player.movement_speed == 150.0)
	check("sprint_speed is exported and 225", player.sprint_speed == 225.0)

	print("\n--- input actions ---")
	for action in ["move_up", "move_down", "move_left", "move_right", "sprint",
			"dodge", "interact", "primary_action", "secondary_action",
			"open_inventory", "open_building_menu", "pause", "quickslot_1"]:
		check("action '%s' exists" % action, InputMap.has_action(action))

	print("")
	if failures == 0:
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures)
	quit(1 if failures > 0 else 0)


## Pushes the player in a direction for a number of physics frames by
## simulating the input actions, exactly as a real player's keys would.
func _drive(player: CharacterBody2D, direction: Vector2, frames: int) -> void:
	_set_action("move_right", direction.x > 0.01, direction.x)
	_set_action("move_left", direction.x < -0.01, -direction.x)
	_set_action("move_down", direction.y > 0.01, direction.y)
	_set_action("move_up", direction.y < -0.01, -direction.y)
	for i in frames:
		await physics_frame
	for action in ["move_right", "move_left", "move_down", "move_up"]:
		Input.action_release(action)


func _set_action(action: String, pressed: bool, strength: float) -> void:
	if pressed:
		Input.action_press(action, clampf(absf(strength), 0.0, 1.0))
	else:
		Input.action_release(action)
