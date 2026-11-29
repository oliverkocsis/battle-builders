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

	print("\n--- inventory ---")
	var wood: ResourceType = load("res://data/resource_wood.tres")
	var stone: ResourceType = load("res://data/resource_stone.tres")
	var bag := Inventory.new()
	check("a new backpack has 24 slots", bag.slots.size() == 24)
	check("150 wood fits and leaves nothing over", bag.add_items(wood, 150) == 0)
	check("150 wood fills two slots (99 + 51)", bag.get_occupied_slot_count() == 2)
	check("the backpack counts all 150 wood", bag.get_quantity(wood) == 150)
	check("paying 120 wood works", bag.consume(wood, 120))
	check("30 wood are left in one slot",
		bag.get_quantity(wood) == 30 and bag.get_occupied_slot_count() == 1)
	check("paying more than you have fails and takes nothing",
		not bag.consume(wood, 31) and bag.get_quantity(wood) == 30)
	bag.add_coins(150)
	check("coins do not use a slot", bag.coins == 150 and bag.get_occupied_slot_count() == 1)
	bag.clear()
	var leftover := bag.add_items(wood, 99 * 24 + 5)
	check("a full backpack hands back what did not fit (%d)" % leftover, leftover == 5)
	check("a full backpack has no room for stone", not bag.has_room_for(stone))

	print("\n--- collecting is deliberate ---")
	var inventory: Inventory = player.inventory
	var collect_tree: Collectable = _find_object(map, "Tree")
	var tree_wood: int = collect_tree.quantity
	# Stand right next to the tree for a while without pressing anything.
	player.global_position = collect_tree.global_position + Vector2(0, 30)
	player.velocity = Vector2.ZERO
	for i in 30:
		await physics_frame
	check("standing next to a tree collects nothing", inventory.get_quantity(wood) == 0)
	check("the nearby tree is highlighted", player.interaction_target == collect_tree)

	for i in tree_wood:
		await _press("interact")
	await physics_frame
	check("pressing interact %d times gives %d wood (got %d)"
			% [tree_wood, tree_wood, inventory.get_quantity(wood)],
		inventory.get_quantity(wood) == tree_wood)
	check("an empty tree disappears", not is_instance_valid(collect_tree))

	var collect_rock: Collectable = _find_object(map, "Rock")
	var rock_stone: int = collect_rock.quantity
	player.global_position = collect_rock.global_position + Vector2(0, 30)
	for i in 5:
		await physics_frame
	await _press("interact")
	check("one press on a rock gives 1 stone", inventory.get_quantity(stone) == 1)
	check("the rock is still there after one press",
		is_instance_valid(collect_rock) and collect_rock.quantity == rock_stone - 1)

	print("\n--- full backpack ---")
	var hud: ResourceHUD = game.get_node("ResourceHUD")
	inventory.clear()
	inventory.add_items(wood, 99 * 24)
	var full_tree: Collectable = _find_object(map, "Tree")
	var full_tree_wood: int = full_tree.quantity
	player.global_position = full_tree.global_position + Vector2(0, 30)
	for i in 5:
		await physics_frame
	await _press("interact")
	check("a full backpack takes nothing from the tree", full_tree.quantity == full_tree_wood)
	check("a full backpack shows a message",
		hud.message_label.visible and hud.message_label.text == hud.inventory_full_text)
	inventory.clear()
	check("the HUD shows 0 wood after emptying",
		hud.wood_label.text == "0")

	print("\n--- camera ---")
	var camera: Camera2D = player.get_node("Camera2D")
	check("camera moves with the player",
		camera.global_position.distance_to(player.global_position) < 1.0)

	print("\n--- inspector values ---")
	check("movement_speed is exported and 150", player.movement_speed == 150.0)
	check("sprint_speed is exported and 225", player.sprint_speed == 225.0)

	print("\n--- touch controls ---")
	var touch: CanvasLayer = game.get_node("TouchControls")
	var joystick: VirtualJoystick = touch.get_node("Joystick")
	var buttons: Control = touch.get_node("Buttons")

	check("the joystick drives the movement actions",
		joystick.action_left == &"move_left"
			and joystick.action_right == &"move_right"
			and joystick.action_up == &"move_up"
			and joystick.action_down == &"move_down")
	check("the joystick has a dead zone", joystick.deadzone_ratio > 0.0)

	# Every button must press a real action, or a tap would do nothing.
	var button_count := 0
	for child in buttons.get_children():
		if child is TouchScreenButton:
			button_count += 1
			check("button '%s' uses a real action ('%s')" % [child.name, child.action],
				child.action != "" and InputMap.has_action(child.action))
			# The buttons stay on "always" and the CanvasLayer hides the
			# whole overlay instead. Their own touchscreen-only mode hides
			# the texture but not child labels, which left words floating
			# over the game on a desktop.
			check("button '%s' leaves visibility to the overlay" % child.name,
				child.visibility_mode == TouchScreenButton.VISIBILITY_ALWAYS)
			# The build brief asks for targets big enough for a child.
			var shape: CircleShape2D = child.shape
			check("button '%s' is big enough to tap (%d px across)"
					% [child.name, int(shape.radius * 2.0)],
				shape.radius * 2.0 >= 100.0)
	check("there are action buttons (%d)" % button_count, button_count >= 3)

	print("\n--- the joystick actually moves the player ---")
	# Press the actions the joystick presses, at half strength, and check
	# the player moves at about half speed. This is what makes the stick
	# analogue rather than on/off.
	player.global_position = start
	player.velocity = Vector2.ZERO
	Input.action_press("move_right", 0.5)
	for i in 60:
		await physics_frame
	var half_speed: float = player.velocity.length()
	Input.action_release("move_right")
	check("a half-pushed stick gives about half speed (%.1f px/s)" % half_speed,
		absf(half_speed - player.movement_speed * 0.5) < 2.0)

	print("\n--- showing and hiding ---")
	# A device with no touch screen must get no overlay at all. This was a
	# real bug: _set_shown() ignored a value matching its default, so the
	# layer stayed visible on desktop.
	var fresh: TouchControls = load("res://scenes/ui/touch_controls.tscn").instantiate()
	fresh.start_mode = TouchControls.StartMode.ALWAYS_HIDE
	root.add_child(fresh)
	await process_frame
	check("a hidden overlay really is hidden on startup", not fresh.visible)
	var stray_labels := 0
	for b in fresh.get_node("Buttons").get_children():
		for sub in b.get_children():
			if sub is Label and sub.is_visible_in_tree():
				stray_labels += 1
	check("no button labels are left showing (%d)" % stray_labels, stray_labels == 0)
	fresh.queue_free()

	check("controls can be forced visible for testing",
		touch.start_mode == TouchControls.StartMode.AUTOMATIC
			or touch.start_mode == TouchControls.StartMode.ALWAYS_SHOW)
	touch._set_shown(true)
	check("controls become visible when touched", touch.visible)
	# A key press means a keyboard is in use, so they should disappear.
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	touch._input(key)
	check("controls hide again when a key is pressed", not touch.visible)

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


## Taps an action for one frame, like a quick press of a key or button.
func _press(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


## The first object in the map whose name starts with the given word.
func _find_object(map: Node, prefix: String) -> Node:
	for child in map.get_node("Objects").get_children():
		if child.name.begins_with(prefix) and not child.is_queued_for_deletion():
			return child
	return null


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
