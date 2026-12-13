extends SceneTree

## Headless smoke test for the V0.1 foundation.
##
## Loads the real game scene and checks the things the build brief's
## acceptance criteria ask for: the player exists, moves, is stopped by
## solid tiles, and is followed by a camera.
##
## Run it with:
##   godot --headless --path . --script tests/smoke_test.gd

const BackpackSave = preload("res://systems/network/backpack_save.gd")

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

	var player: CharacterBody2D = game.local_player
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
	_check_backpack_recovery(wood, stone)

	print("\n--- collecting is deliberate ---")
	var inventory: Inventory = player.inventory
	var collect_tree: Collectable = _find_object(map, "Tree")
	var tree_wood: int = collect_tree.quantity
	# Stand right next to the tree for a while without pressing anything.
	player.global_position = collect_tree.global_position + Vector2(0, 30)
	player.facing = Vector2.UP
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

	await _check_building(game, map, player, hud)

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
			# Without this, Godot centres the touch circle on the picture's
			# top-left corner and most of the drawn button ignores taps.
			check("button '%s' has its touch circle in the middle" % child.name,
				child.shape_centered)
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
			"open_inventory", "choose_building", "place_building", "pause", "quickslot_1"]:
		check("action '%s' exists" % action, InputMap.has_action(action))

	print("")
	if failures == 0:
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _check_backpack_recovery(wood: ResourceType, stone: ResourceType) -> void:
	print("\n--- backpack recovery ---")
	var original := BackpackSave.new()
	original.inventory.add_items(wood, 3)
	original.inventory.add_items(stone, 110)
	original.inventory.add_coins(8)
	var collect_id := "1".repeat(32)
	original.begin_action("collect", wood, 0, collect_id)
	var restored := BackpackSave.new()
	restored._decode(original._encode())
	check("recovery restores multiple materials and stacks, but not coins",
		restored.inventory.get_quantity(wood) == 3 and restored.inventory.get_quantity(stone) == 110
		and restored.inventory.coins == 0)
	check("an interrupted pickup has a receipt ID but no materials yet", restored.pending.get("id") == collect_id)
	var pickup := {"id": collect_id, "ok": true, "amount": 1}
	restored.settle(pickup)
	var next_open := BackpackSave.new()
	next_open._decode(restored._encode())
	next_open.settle(pickup)
	check("replaying a pickup receipt does not grant another material",
		next_open.inventory.get_quantity(wood) == 4 and next_open.pending.is_empty())

	var build_id := "2".repeat(32)
	next_open.begin_action("build", wood, -2, build_id)
	var after_build := BackpackSave.new()
	after_build._decode(next_open._encode())
	after_build.settle({"id": build_id, "ok": true})
	var after_reload := BackpackSave.new()
	after_reload._decode(after_build._encode())
	check("reopening after a committed build retains its cost",
		after_reload.inventory.get_quantity(wood) == 2 and after_reload.pending.is_empty())
	after_reload.begin_action("dismantle", wood, 2, "3".repeat(32))
	after_reload.settle({})
	check("an interrupted action with no matching receipt does not grant a refund",
		after_reload.inventory.get_quantity(wood) == 2 and after_reload.pending.is_empty())


## BB-012 to BB-015: Bouw chooses, the square in front, Zet builds, Actie takes down.
func _check_building(game: Node, map: Node, player: Player, hud: ResourceHUD) -> void:
	var construction: ConstructionController = game.get_node("ConstructionController")
	var panel: BuildingPanel = game.get_node("BuildingPanel")
	var layer: TileMapLayer = map.get_node("ConstructionLayer")
	var inventory: Inventory = player.inventory
	var wood: ResourceType = load("res://data/resource_wood.tres")
	var stone: ResourceType = load("res://data/resource_stone.tres")
	var wooden_wall: BuildingDefinition = load("res://data/building_wooden_wall.tres")
	var stone_wall: BuildingDefinition = load("res://data/building_stone_wall.tres")
	var wooden_floor: BuildingDefinition = load("res://data/building_wooden_floor.tres")
	var stone_path: BuildingDefinition = load("res://data/building_stone_path.tres")
	var Check := ConstructionController.Check

	print("\n--- building: definitions ---")
	check("a wooden floor costs 1 wood",
		wooden_floor.cost_material == wood and wooden_floor.cost_amount == 1)
	check("a wooden wall costs 2 wood",
		wooden_wall.cost_material == wood and wooden_wall.cost_amount == 2)
	check("a stone wall costs 3 stone",
		stone_wall.cost_material == stone and stone_wall.cost_amount == 3)
	check("a stone path costs 2 stone",
		stone_path.cost_material == stone and stone_path.cost_amount == 2)
	check("names are in Dutch",
		wooden_wall.display_name == "Houten muur" and wood.display_name == "Hout"
			and stone_path.display_name == "Stenen pad")
	check("the stone path is not solid, like the wooden floor",
		not construction.is_solid(stone_path))
	check("walls are solid and the floor is not",
		construction.is_solid(wooden_wall) and construction.is_solid(stone_wall)
			and not construction.is_solid(wooden_floor))
	check("construction_range is exported and 96", player.construction_range == 96.0)
	check("the map has a construction layer", layer.tile_set != null)
	var zones := game.get_tree().get_nodes_in_group("protected_zones")
	check("the map has protected zones (%d)" % zones.size(), zones.size() >= 2)

	print("\n--- building: Bouw opens the list ---")
	check("Bouw is Q, Zet is F, Actie is E",
		KeyHelp.key_name("choose_building") == "Q" and KeyHelp.key_name("place_building") == "F"
			and KeyHelp.key_name("interact") == "E")
	check("nothing is chosen at the start", construction.selected_building == null)
	check("the panel is hidden while nothing is chosen", not panel.panel.visible)
	check("the list is closed at the start", not construction.is_choosing and not panel.chooser.visible)
	await _send_action("choose_building")
	check("Bouw opens the list", construction.is_choosing and panel.chooser.visible)
	check("the list has a card for each building and one for nothing (%d)" % panel.cards.get_child_count(),
		panel.cards.get_child_count() == 5)
	check("opening the list chooses the wooden wall", construction.selected_building == wooden_wall)
	check("the hint explains the keys ('%s')" % panel.hint.text,
		panel.hint.text == "Kies met A en D · klaar met Q")
	check("protected zones show while something is chosen", zones[0].visible)
	await _send_action("move_right")
	check("right chooses the stone wall", construction.selected_building == stone_wall)
	await _send_action("move_right")
	check("right again the wooden floor", construction.selected_building == wooden_floor)
	await _send_action("move_right")
	check("right again the stone path", construction.selected_building == stone_path)
	await _send_action("move_right")
	check("right again nothing", construction.selected_building == null)
	check("protected zones hide again", not zones[0].visible)
	await _send_action("move_right")
	check("right again goes round to the wooden wall", construction.selected_building == wooden_wall)
	await _send_action("move_left")
	check("left goes back round to nothing", construction.selected_building == null)
	await _send_action("move_left")
	check("left again the stone path", construction.selected_building == stone_path)
	await _send_action("move_left")
	check("left again the wooden floor", construction.selected_building == wooden_floor)
	var standing := player.global_position
	await _drive(player, Vector2.RIGHT, 20)
	check("the player stands still while the list is open",
		player.global_position.distance_to(standing) < 1.0)
	await _send_action("choose_building")
	check("Bouw again closes the list and keeps the choice",
		not construction.is_choosing and not panel.chooser.visible
			and construction.selected_building == wooden_floor)
	check("the panel shows it ('%s')" % panel.label.text,
		panel.panel.visible and panel.label.text == "Houten vloer · 1 hout")

	await _send_action("choose_building")
	panel._cards[1].pressed.emit()
	await _next_frame()
	check("tapping a card chooses it and closes the list",
		construction.selected_building == stone_wall and not construction.is_choosing)
	await _send_action("choose_building")
	await _drive(player, Vector2.UP, 3)
	await _next_frame()
	check("walking up closes the list", not construction.is_choosing)
	await _send_action("choose_building")
	await _send_action("place_building")
	check("Zet closes the list too", not construction.is_choosing)
	construction.select_building(null)

	print("\n--- building: aiming ---")
	inventory.clear()
	var home := Vector2i(40, 32)
	await _place_player(player, construction.cell_to_world(home), Vector2.RIGHT)
	check("with nothing chosen there is no square", not construction.highlight.visible)
	var cell := home + Vector2i.RIGHT
	check("aims at the tile in front of the player",
		construction.get_cell_in_front_of_player() == cell and construction.target_cell == cell)
	player.facing = Vector2.LEFT
	check("facing left aims left", construction.get_cell_in_front_of_player() == home + Vector2i.LEFT)
	player.facing = Vector2.UP
	check("facing up aims up", construction.get_cell_in_front_of_player() == home + Vector2i.UP)
	player.facing = Vector2(0.8, 0.6)
	check("mostly-right counts as right, never diagonal",
		construction.get_cell_in_front_of_player() == home + Vector2i.RIGHT)
	player.facing = Vector2(0.6, 0.8)
	check("mostly-down counts as down",
		construction.get_cell_in_front_of_player() == home + Vector2i.DOWN)
	var right_edge := construction.cell_to_world(home) + Vector2(13, 0)
	await _place_player(player, right_edge, Vector2.RIGHT)
	check("standing at a tile's edge skips the tile under your toes",
		construction.get_cell_in_front_of_player() == home + Vector2i(2, 0))
	construction.select_building(wooden_wall)
	await _place_player(player, construction.cell_to_world(home), Vector2.RIGHT)
	check("with something chosen the square sits on the tile in front",
		construction.highlight.visible
			and construction.highlight.global_position == construction.cell_to_world(cell))

	print("\n--- building: Zet puts it down ---")
	check("with no wood the square says no", not construction.highlight.is_valid)
	await _send_action("place_building")
	check("with no wood Zet builds nothing", layer.get_cell_source_id(cell) == -1)
	check("and the screen says why ('%s')" % hud.message_label.text,
		hud.message_label.visible and hud.message_label.text == "Je hebt 2 hout nodig.")
	inventory.add_items(wood, 5)
	await _next_frame()
	check("with wood the square says yes", construction.highlight.is_valid)
	var changed: Array[Vector2i] = []
	construction.construction_changed.connect(func(c: Vector2i) -> void: changed.append(c))
	await _send_action("place_building")
	check("Zet builds a wooden wall in front of the player",
		layer.get_cell_atlas_coords(cell) == wooden_wall.tile_atlas_coords)
	check("the wall cost exactly 2 wood (3 left)", inventory.get_quantity(wood) == 3)
	check("building announces the changed tile", changed == [cell])
	await _send_action("place_building")
	check("Zet again on the same wall builds nothing and costs nothing",
		inventory.get_quantity(wood) == 3 and hud.message_label.text == "Hier staat al iets.")

	construction.select_building(null)
	await _send_action("place_building")
	check("Zet with nothing chosen says to choose first",
		hud.message_label.text == "Kies eerst iets met Bouw.")

	print("\n--- building: rules ---")
	check("too far away is refused",
		construction.check_build(wooden_wall, home + Vector2i(4, 0)) == Check.TOO_FAR)
	check("a wall can't go where the player stands",
		construction.check_build(wooden_wall, home) == Check.IN_THE_WAY)
	check("a floor can go where the player stands",
		construction.check_build(wooden_floor, home) == Check.OK)

	var spawn_cell := construction.world_to_cell(map.get_node("PlayerSpawn").global_position)
	await _place_player(player, construction.cell_to_world(spawn_cell + Vector2i(2, 0)), Vector2.LEFT)
	check("the player spawn is protected",
		construction.check_build(wooden_floor, spawn_cell) == Check.PROTECTED)

	await _place_player(player, construction.cell_to_world(Vector2i(10, 2)), Vector2.UP)
	check("you can't build on the stone border",
		construction.check_build(wooden_floor, Vector2i(10, 1)) == Check.BAD_GROUND)

	var tree: Collectable = _find_object(map, "Tree")
	var tree_cell := construction.world_to_cell(tree.global_position)
	await _place_player(player, construction.cell_to_world(tree_cell + Vector2i(0, 2)), Vector2.UP)
	check("you can't build on a tree",
		construction.check_build(wooden_wall, tree_cell) == Check.IN_THE_WAY)

	print("\n--- building: walls block, Actie takes down ---")
	await _place_player(player, construction.cell_to_world(home), Vector2.RIGHT)
	await _drive(player, Vector2.RIGHT, 60)
	var wall_left_edge := construction.cell_to_world(cell).x - 16.0
	check("the wall stops the player (x=%.0f, wall at %.0f)" % [player.global_position.x, wall_left_edge],
		player.global_position.x < wall_left_edge)
	await _next_frame()
	check("pressed against the wall, the player aims at the wall",
		construction.get_cell_in_front_of_player() == cell)
	check("facing your own wall shows the take-down square",
		construction.highlight.visible and construction.highlight.is_dismantling
			and construction.highlight.is_valid)
	await _press("interact")
	check("Actie takes the wall down", layer.get_cell_source_id(cell) == -1)
	check("all 2 wood came back (5)", inventory.get_quantity(wood) == 5)
	check("and the screen says so ('%s')" % hud.message_label.text, hud.message_label.text == "+2 Hout")
	await _drive(player, Vector2.RIGHT, 40)
	check("the player can walk through where the wall was",
		player.global_position.x > wall_left_edge + 16.0)

	await _place_player(player, construction.cell_to_world(home), Vector2.RIGHT)
	construction.try_build(wooden_wall, cell)
	inventory.clear()
	inventory.add_items(stone, 99 * 24)
	# The contextual target is published in physics, not on render frames.
	await physics_frame
	await physics_frame
	check("Actie previews the new wall before pressing",
		player.aimed_action != null and player.aimed_action.kind == "dismantle")
	await _press("interact")
	check("with a full backpack Actie can't take a wall down",
		layer.get_cell_source_id(cell) != -1 and hud.message_label.text == "Je rugzak is vol!")
	inventory.clear()
	await _press("interact")
	check("with room it can", layer.get_cell_source_id(cell) == -1)

	var editor_wall := home + Vector2i(0, -1)
	layer.set_cell(editor_wall, 0, wooden_wall.tile_atlas_coords)
	check("walls drawn in the editor can't be taken down",
		construction.check_dismantle(editor_wall) == Check.NOT_YOURS)
	layer.erase_cell(editor_wall)

	print("\n--- building: Actie still collects ---")
	var near_tree: Collectable = _find_object(map, "Tree")
	var tree_left := near_tree.quantity
	await _place_player(player, near_tree.global_position + Vector2(0, 30), Vector2.UP)
	construction.select_building(wooden_wall)
	await _press("interact")
	check("with a block chosen, Actie still collects from a tree",
		near_tree.quantity == tree_left - 1)

	print("\n--- building: you can never trap yourself ---")
	await _place_player(player, construction.cell_to_world(home), Vector2.RIGHT)
	inventory.clear()
	inventory.add_items(wood, 16)
	var ring: Array[Vector2i] = []
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var around: Vector2i = home + Vector2i(dx, dy)
			if construction.try_build(wooden_wall, around):
				ring.append(around)
	check("eight walls built all around the player (%d)" % ring.size(), ring.size() == 8)
	var inside := player.global_position
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		await _drive(player, direction, 30)
	check("the player is shut in", player.global_position.distance_to(inside) < 16.0)
	# Face each side in turn and press Actie, like a player would.
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		player.facing = direction
		await _next_frame()
		await _press("interact")
	check("facing a side and pressing Actie opens a way out (%d walls left)" % construction.player_built.size(),
		construction.player_built.size() == 4)
	for around in ring:
		construction.try_dismantle(around)
	check("and all 16 wood came back", inventory.get_quantity(wood) == 16)

	print("\n--- building: bridges over water ---")
	var water_cell := Vector2i(-1, -1)
	var ground: TileMapLayer = map.get_node("GroundLayer")
	var used: Rect2i = ground.get_used_rect()
	for y in range(used.position.y, used.position.y + used.size.y):
		for x in range(used.position.x, used.position.x + used.size.x):
			var candidate := Vector2i(x, y)
			var data := ground.get_cell_tile_data(candidate)
			if data != null and String(data.get_custom_data("terrain_type")) == "water":
				water_cell = candidate
				break
		if water_cell != Vector2i(-1, -1):
			break
	check("the map has a water tile to test bridges on", water_cell != Vector2i(-1, -1))

	inventory.clear()
	inventory.add_items(wood, 5)
	inventory.add_items(stone, 5)
	await _place_player(player, construction.cell_to_world(water_cell) + Vector2(0, 60), Vector2.UP)
	check("a wall can't be built on water",
		construction.check_build(wooden_wall, water_cell) == Check.BAD_GROUND)
	check("a wooden floor can be built on water",
		construction.check_build(wooden_floor, water_cell) == Check.OK)
	check("a stone path can be built on water",
		construction.check_build(stone_path, water_cell) == Check.OK)

	# Approaching from the south, the far (north) edge of the water cell is
	# the last y a blocked player could possibly reach; past it means they
	# crossed clean through, which is only possible once it is bridged.
	var far_edge: float = construction.cell_to_world(water_cell).y - 16.0

	await _place_player(player, construction.cell_to_world(water_cell) + Vector2(0, 30), Vector2.UP)
	await _drive(player, Vector2.UP, 30)
	check("water blocks the player before a bridge is built (y=%.0f, edge at %.0f)"
			% [player.global_position.y, far_edge],
		player.global_position.y > far_edge)

	inventory.clear()
	inventory.add_items(stone, 2)
	check("building a stone path on water succeeds", construction.try_build(stone_path, water_cell))
	check("the water tile cell is now walkable",
		ground.get_cell_alternative_tile(water_cell) == ConstructionController.BRIDGED_ALTERNATIVE_ID)

	await _place_player(player, construction.cell_to_world(water_cell) + Vector2(0, 30), Vector2.UP)
	await _drive(player, Vector2.UP, 30)
	check("the player can walk across the bridge (y=%.0f, past edge at %.0f)"
			% [player.global_position.y, far_edge],
		player.global_position.y < far_edge)

	construction.try_dismantle(water_cell)
	check("taking the bridge back down refunds the stone", inventory.get_quantity(stone) == 2)
	check("the water tile is solid again",
		ground.get_cell_alternative_tile(water_cell) == 0)

	await _place_player(player, construction.cell_to_world(water_cell) + Vector2(0, 30), Vector2.UP)
	await _drive(player, Vector2.UP, 30)
	check("water blocks the player again after the bridge is removed",
		player.global_position.y > far_edge)
	inventory.clear()

	print("\n--- building: the tablet buttons ---")
	var touch: TouchControls = game.get_node("TouchControls")
	var expected := {"CollectButton": ["interact", "Actie"], "ChooseButton": ["choose_building", "Bouw"],
		"PlaceButton": ["place_building", "Zet"]}
	for button_name in expected:
		var button: TouchScreenButton = touch.get_node("Buttons/" + button_name)
		var label: Label = button.get_node("Label")
		check("the %s button presses '%s' and says '%s'" % [button_name, expected[button_name][0], expected[button_name][1]],
			button.action == expected[button_name][0] and label.text == expected[button_name][1])
	var buttons_area: Control = touch.get_node("Buttons")
	check("the buttons sit at the bottom right",
		buttons_area.anchor_left == 1.0 and buttons_area.anchor_top == 1.0)
	# The three buttons stand on a quarter circle around the corner spot
	# kept for the big Sla button.
	var corner_spot := Vector2(228, 212)
	var on_arc := true
	for button_name in expected:
		var button: TouchScreenButton = touch.get_node("Buttons/" + button_name)
		var middle := button.position + button.texture_normal.get_size() / 2.0
		var distance := middle.distance_to(corner_spot)
		on_arc = on_arc and distance > 135.0 and distance < 155.0 \
			and middle.x <= corner_spot.x + 40.0 and middle.y <= corner_spot.y + 30.0
	check("in a quarter circle", on_arc)

	print("\n--- building: key help ---")
	var key_help: KeyHelp = game.get_node("KeyHelp")
	check("the key help lists five rows (%d)" % key_help.list.get_child_count(),
		key_help.list.get_child_count() == 5)
	check("without touch the key help shows", key_help.visible == not touch.is_showing())
	touch._set_shown(true)
	check("with the touch controls showing the key help hides", not key_help.visible)
	check("and the list says to tap ('%s')" % panel.hint.text,
		panel.hint.text == "Tik op wat je wilt bouwen")
	touch._set_shown(false)
	check("a key press brings it back", key_help.visible)

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = root.get_canvas_transform() * construction.cell_to_world(cell)
	root.push_input(click, true)
	await process_frame
	check("clicking on the world builds nothing", layer.get_cell_source_id(cell) == -1)

	# Leave the world as we found it for the checks that follow.
	construction.select_building(null)
	check("no player-built tiles are left over", construction.player_built.is_empty())
	inventory.clear()


## Puts the player on a spot, standing still and facing a direction.
## The camera jumps along at once instead of gliding, so screen positions
## worked out straight afterwards are still right a frame later.
func _place_player(player: Player, at: Vector2, facing: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.facing = facing
	await physics_frame
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _next_frame()


## Waits until every node's _process() has run once more. Awaiting
## process_frame alone resumes just *before* _process() runs.
func _next_frame() -> void:
	await process_frame
	await process_frame


## Sends an action as a real input event, so _unhandled_input() sees it.
## (Input.action_press() only changes what is_action_pressed() returns.)
func _send_action(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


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
