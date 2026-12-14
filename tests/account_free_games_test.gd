extends SceneTree

const RELAY := preload("res://systems/network/multiplayer_relay.gd")
const Appearance := preload("res://systems/network/player_appearance.gd")
const BRAM := {"nickname": "Brám", "shirt": "green"}
const SECOND_BRAM := {"nickname": "brám", "shirt": "green"}
const WORLD := preload("res://scenes/server/game_world.gd")
const RETENTION_SECONDS := 30 * 24 * 60 * 60

class Client:
	var branch: Node
	var relay: Node
	var api: SceneMultiplayer
	var snapshot: Dictionary = {}
	var refusal := ""
	var motions: Array = []
	var joins: Array = []
	var joined_states: Dictionary[int, Array] = {}
	var motion_states: Dictionary[int, Array] = {}
	var leaves: Array = []
	var actions: Array = []
	var changes: Array = []
	var progress: Dictionary = {}
	var slimes: Dictionary = {}
	var adventure: Array[Dictionary] = []
	var position := Vector2.ZERO
	var facing := Vector2.DOWN
	var epoch := 0
	var ticket := Crypto.new().generate_random_bytes(16).hex_encode()


var _port: int
var _server := -1
var _directory: String
var _clients: Array[Client] = []
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_verify_starter_names()
	var socket := TCPServer.new()
	if socket.listen(0, "127.0.0.1") != OK:
		printerr("Cannot open a local test socket.")
		quit(1)
		return
	_port = socket.get_local_port()
	socket.stop()
	_directory = OS.get_temp_dir().path_join("bb-sessions-%s" % OS.get_process_id())
	await _start_server()

	var first := await _connect()
	var second := await _connect()
	var third := await _connect()
	if first == null or second == null or third == null:
		_finish()
		return

	await _admit(first, "create", "", BRAM)
	await _admit(second, "create")
	if not _check(not first.snapshot.is_empty() and not second.snapshot.is_empty(), "two worlds can be created"):
		_finish()
		return
	var code: String = first.snapshot.code
	var invite: String = first.snapshot.invite
	_check(RELAY.valid_code(code) and code != second.snapshot.code, "worlds have distinct six-character codes")
	_check(first.snapshot.players.size() == 1 and second.snapshot.players.size() == 1, "new worlds start with only the creator")

	var first_id := first.api.get_unique_id()
	_check(_roster_appearance(first, first_id) == {"label": "Brám", "shirt": "green"},
		"creator receives their selected appearance")
	_check(_roster_appearance(second, second.api.get_unique_id()) == {"label": "Speler #1", "shirt": "blue"},
		"omitted appearance defaults to the room slot and original blue")

	var map := WORLD.new()
	root.add_child(map)
	await physics_frame
	var cell := _open_cell(map)
	var position: Vector2 = map.construction.cell_to_world(cell + Vector2i.RIGHT)
	var wood_floor := map.construction.find_building_by_id("wooden_floor")
	var resource: Collectable = map.resources.values()[0]
	var resource_key := str(map.map.get_path_to(resource))
	var collect_position := resource.global_position + Vector2(0, 30)
	var initial_quantity := resource.quantity
	var spawn_cell: Vector2i = map.construction.world_to_cell(map.spawn)
	await _action(first, "build", spawn_cell, wood_floor.id)
	_check(not first.actions.back().ok, "server rejects construction in the protected spawn")
	await _move(first, position)
	await _action(first, "build", cell, wood_floor.id)
	_check(first.actions.back().ok, "server accepts a valid construction")
	await _move(first, collect_position, Vector2.UP)
	await _action(first, "collect", Vector2i.ZERO, resource_key)
	_check(first.actions.back().ok, "server grants a nearby resource")
	_check(second.changes.is_empty() and second.motions.is_empty(), "other worlds receive no changes or movement")

	await _admit(third, "code", RELAY.format_code(code).to_lower(), SECOND_BRAM)
	if not _check(not third.snapshot.is_empty(), "separate client joins using a formatted lowercase code"):
		_finish()
		return
	_check(third.snapshot.players.size() == 2, "late join gets the roster")
	_check(third.snapshot.buildings.get(cell) == wood_floor.id, "late join catches up on constructions")
	_check(third.snapshot.resources.get(resource_key) == initial_quantity - 1, "late join catches up on resource quantity")

	var third_id := third.api.get_unique_id()
	var duplicate := {"label": "brám · 2", "shirt": "green"}
	_check(_roster_appearance(third, first_id) == {"label": "Brám", "shirt": "green"},
		"late joiner sees the existing player unchanged")
	_check(_roster_appearance(third, third_id) == duplicate
		and first.joined_states.get(third_id, []).slice(3) == [duplicate],
		"both players see the same case-insensitive duplicate suffix and same-color choice")
	_check(second.joins.is_empty() and not second.snapshot.players.has(third_id),
		"another world gets no appearance update")

	await _move(third, collect_position, Vector2.UP)
	_check(third_id in first.motions and first.motion_states.get(third_id, []).size() == 3,
		"movement reaches players in the same world without appearance data")
	var first_changes_before := first.changes.size()
	var third_changes_before := third.changes.size()
	for _step in range(initial_quantity - 2):
		await _action(third, "collect", Vector2i.ZERO, resource_key)
	var first_actions_before := first.actions.size()
	var third_actions_before := third.actions.size()
	_submit_material(first, "collect", Vector2i.ZERO, resource_key, _receipt_id())
	_submit_material(third, "collect", Vector2i.ZERO, resource_key, _receipt_id())
	await _until(func(): return first.actions.size() > first_actions_before and third.actions.size() > third_actions_before)
	_check(first.actions.back().ok != third.actions.back().ok, "one player gets the final resource when two collect at once")
	_check(third.changes.size() - third_changes_before == initial_quantity - 1, "collection stops after the server reaches zero")
	_check(first.changes.size() - first_changes_before == initial_quantity - 1, "members see the same depletion")


	var fourth := await _connect()
	var fifth := await _connect()
	var sixth := await _connect()
	if fourth == null or fifth == null or sixth == null:
		_finish()
		return
	await _admit(fourth, "invite", invite, {"nickname": 42, "shirt": "orange"})
	await _admit(fifth, "invite", invite, {"nickname": "  Knut-6  ", "shirt": ["purple"]})
	await _admit(sixth, "invite", invite)
	_check(not fourth.snapshot.is_empty() and not fifth.snapshot.is_empty(), "invite link token joins the same room")
	_check(sixth.refusal == "Dit spel is vol.", "fifth simultaneous player is refused")
	_check(_roster_appearance(fourth, fourth.api.get_unique_id()) == {"label": "Speler #3", "shirt": "orange"},
		"malformed nickname does not discard a valid shirt")
	_check(_roster_appearance(fifth, fifth.api.get_unique_id()) == {"label": "Knut-6", "shirt": "blue"},
		"malformed shirt defaults independently of a trimmed valid nickname")
	_close(first)
	await _until(func(): return first_id in third.leaves)
	_check(first_id in third.leaves and second.leaves.is_empty(), "creator departure only updates their room")
	await _move(third, position, Vector2.LEFT)
	await _action(third, "dismantle", cell, wood_floor.id)
	_check(third.actions.back().ok, "remaining player can still dismantle")
	var build_receipt := await _action(third, "build", cell, wood_floor.id)
	var reconnect_ticket := third.ticket
	_check(third.actions.back().ok, "remaining player can still build")
	var reconnecting := await _connect(reconnect_ticket)
	if reconnecting == null:
		_finish()
		return
	await _admit(reconnecting, "invite", invite, SECOND_BRAM)
	_check(_roster_appearance(reconnecting, reconnecting.api.get_unique_id()) == {"label": "brám", "shirt": "green"},
		"replacement reconnect resolves a fresh label without a departed duplicate")
	_check(reconnecting.snapshot.get("receipt", {}).get("id") == build_receipt, "matching tab reconnects and can recover a committed transaction")
	await _admit(sixth, "invite", invite, {"nickname": "BRÁM", "shirt": "yellow"})
	_check(_roster_appearance(sixth, sixth.api.get_unique_id()) == {"label": "BRÁM · 2", "shirt": "yellow"},
		"a duplicate uses the lowest freed slot even after a replacement")
	_check(not sixth.snapshot.is_empty(), "a freed slot can be joined without restarting the game")

	_close(fifth)
	await _verify_encounters(map)
	await _verify_trail(map, reconnecting, sixth)
	for client in _clients.duplicate():
		_close(client)
	await create_timer(0.25).timeout
	_stop_server()

	var path := _directory.path_join(code + ".world")
	var saved: Dictionary = _load(path)
	_check(not saved.has("players") and not str(saved).contains("brám") and not str(saved).contains("shirt"),
		"appearance and roster are not serialized into the world save")
	_check(saved.expires >= int(Time.get_unix_time_from_system()) + RETENTION_SECONDS - 5, "last departure starts a 30-day window")
	await _start_server()
	var returning := await _connect(reconnect_ticket)
	if returning == null:
		_finish()
		return
	await _admit(returning, "invite", invite, SECOND_BRAM)
	_check(_roster_appearance(returning, returning.api.get_unique_id()) == {"label": "brám", "shirt": "green"},
		"client can submit the same appearance after a relay restart")
	_check(returning.snapshot.get("buildings", {}).get(cell) == wood_floor.id, "relay restart restores construction")
	_check(returning.snapshot.get("resources", {}).get(resource_key) == 0, "relay restart restores depletion")
	_check(returning.snapshot.get("receipt", {}).get("id") == build_receipt, "relay restart retains the transaction receipt")
	_check(returning.progress.equipped == "stone" and returning.progress.coins == 5,
		"relay restart restores stone equipment and balance")
	var world_switch := await _connect(reconnect_ticket)
	if world_switch != null:
		await _admit(world_switch, "invite", second.snapshot.invite, SECOND_BRAM)
		_check(_roster_appearance(world_switch, world_switch.api.get_unique_id()) == {"label": "brám", "shirt": "green"},
			"appearance sent by the profile is independent of the world")
		_check(world_switch.progress.coins == 0 and world_switch.progress.owned == ["wood"],
			"the same profile starts fresh in a different world")
		_close(world_switch)
	_close(returning)
	await create_timer(0.25).timeout
	_stop_server()

	saved = _load(path)
	saved.expires = int(Time.get_unix_time_from_system()) - 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(saved)
	file.close()
	await _start_server()
	var expired := await _connect()
	if expired != null:
		await _admit(expired, "invite", invite)
		_check(not expired.refusal.is_empty() and not FileAccess.file_exists(path), "expired invitation fails and saved world is removed on startup")
		for _attempt in 8:
			await _admit(expired, "code", "------")
		_check(expired.refusal.begins_with("Te veel pogingen"), "repeated failed codes are throttled")

	map.queue_free()
	_finish()


func _start_server() -> void:
	_server = OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", _directory + ".log", "--script", "res://scenes/server/relay_server.gd",
		"--", "--port=%d" % _port, "--world-directory=" + _directory,
	])
	await create_timer(0.5).timeout


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = -1


func _connect(ticket: String = "") -> Client:
	var client := Client.new()
	if not ticket.is_empty():
		client.ticket = ticket
	client.branch = Node.new()
	root.add_child(client.branch)
	client.api = SceneMultiplayer.new()
	set_multiplayer(client.api, client.branch.get_path())
	client.relay = RELAY.new()
	client.relay.name = "MultiplayerRelay"
	client.branch.add_child(client.relay)
	client.relay.joined.connect(func(result: Dictionary):
		client.snapshot = result
		client.progress = result.progress
		client.slimes = result.slimes
	)
	client.relay.slimes_changed.connect(func(states: Dictionary): client.slimes = states)
	client.relay.adventure_changed.connect(func(update: Dictionary):
		client.adventure.append(update)
		if update.has("epoch"):
			client.epoch = update.epoch
		if update.has("progress"):
			client.progress = update.progress
	)
	client.relay.refused.connect(func(message: String): client.refusal = message)
	client.relay.player_joined.connect(func(id: int, state: Array):
		client.joins.append(id)
		client.joined_states[id] = state
	)
	client.relay.player_left.connect(func(id: int): client.leaves.append(id))
	client.relay.player_moved.connect(func(id: int, state: Array):
		client.motions.append(id)
		client.motion_states[id] = state
	)
	client.relay.action_finished.connect(func(result: Dictionary): client.actions.append(result))
	client.relay.world_changed.connect(func(change: Dictionary): client.changes.append(change))
	_clients.append(client)
	var connected := await _connect_socket(client)
	if not _check(connected, "client connects to the actual relay"):
		return null
	return client


func _connect_socket(client: Client) -> bool:
	var deadline := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < deadline:
		var peer := WebSocketMultiplayerPeer.new()
		if peer.create_client("ws://127.0.0.1:%d" % _port) == OK:
			client.api.multiplayer_peer = peer
			while peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < deadline:
				await process_frame
			if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				return true
		client.relay.close_connection()
		await create_timer(0.1).timeout
	return false


func _admit(client: Client, kind: String, invitation: String = "", appearance: Dictionary = {}) -> void:
	client.refusal = ""
	if appearance.is_empty():
		client.relay.admit.rpc_id(1, kind, invitation, client.ticket)
	else:
		client.relay.admit.rpc_id(1, kind, invitation, client.ticket, appearance)
	await _until(func(): return not client.snapshot.is_empty() or not client.refusal.is_empty())


func _roster_appearance(client: Client, peer: int) -> Dictionary:
	var state: Array = client.snapshot.get("players", {}).get(peer, [])
	return state[3] if state.size() > 3 else {}


func _verify_starter_names() -> void:
	var names := {}
	var valid := true
	for color: String in Appearance.NICKNAME_COLORS:
		for animal: String in Appearance.NICKNAME_ANIMALS:
			var nickname := "%s %s" % [color, animal]
			names[nickname] = true
			valid = valid and Appearance.usable_nickname(nickname) == nickname
	_check(valid and names.size() == 256, "all 256 distinct generated nicknames fit without truncation")
	_check(Appearance.usable_nickname("  Noël-3  ") == "Noël-3"
		and Appearance.usable_nickname("1234567890123456") == "1234567890123456"
		and Appearance.usable_nickname("12345678901234567").is_empty()
		and Appearance.usable_nickname(" -- ").is_empty()
		and Appearance.usable_nickname("Bram#2").is_empty(),
		"nickname validation trims and preserves valid accents, respects length and rejects disallowed text")


func _move(client: Client, position: Vector2, facing: Vector2 = Vector2.DOWN) -> void:
	client.position = position
	client.facing = facing
	client.relay.submit_motion.rpc_id(1, position, Vector2.ZERO, facing, client.epoch)
	await create_timer(0.1).timeout


func _action(client: Client, kind: String, cell: Vector2i, key: String) -> String:
	var before := client.actions.size()
	var receipt := _receipt_id()
	_submit_material(client, kind, cell, key, receipt)
	if not await _until(func(): return client.actions.size() > before):
		_check(false, "server answered action %s" % kind)
		client.actions.append({"ok": false})
	await create_timer(0.09).timeout
	return receipt


func _receipt_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


func _until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 3000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return condition.call()


func _close(client: Client) -> void:
	client.relay.close_connection()
	set_multiplayer(null, client.branch.get_path())
	client.branch.queue_free()
	_clients.erase(client)


func _open_cell(map: SubViewport) -> Vector2i:
	var building: BuildingDefinition = map.construction.buildings[0]
	for cell: Vector2i in map.construction.ground_layer.get_used_cells():
		if map.can_build(building, cell, {}) and map.bounds.has_point(map.construction.cell_to_world(cell + Vector2i.RIGHT)):
			return cell
	return Vector2i.ZERO


func _load(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_var() if file != null else {}


func _check(passed: bool, message: String) -> bool:
	print("PASS " if passed else "FAIL ", message)
	if not passed:
		_failures += 1
	return passed


func _finish() -> void:
	for client in _clients.duplicate():
		_close(client)
	_stop_server()
	if _failures == 0:
		for filename in DirAccess.get_files_at(_directory):
			DirAccess.remove_absolute(_directory.path_join(filename))
		DirAccess.remove_absolute(_directory)
		DirAccess.remove_absolute(_directory + ".log")
	else:
		print("Relay log: ", _directory + ".log")
	quit(0 if _failures == 0 else 1)


func _submit_material(client: Client, kind: String, cell: Vector2i, key: String, receipt: String) -> void:
	if kind == "build":
		client.relay.submit_action.rpc_id(1, kind, cell, key, receipt)
	else:
		client.relay.submit_aimed.rpc_id(1, kind, cell, key, receipt,
			[client.position, Vector2.ZERO, client.facing, client.epoch])


func _aim(client: Client, kind: String, key: String, origin: Vector2, direction: Vector2) -> void:
	client.relay.submit_aimed.rpc_id(1, kind, Vector2i.ZERO, key, "",
		[origin, Vector2.ZERO, direction, client.epoch])


func _hit(client: Client, key: String, from_left: bool = true) -> void:
	var point: Vector2 = client.slimes[key][0]
	var offset := Vector2(-39, 0) if from_left else Vector2(39, 0)
	_aim(client, "slime", key, point + offset, -offset.normalized())


func _fight(client: Client, key: String, blows: int, damage: int, start_hearts: int = 5) -> void:
	for step in range(1, blows + 1):
		_hit(client, key)
		var hp := maxi(0, start_hearts - step * damage)
		if not await _until(func(): return client.slimes[key][2] == hp or (hp == 0 and client.slimes[key][1] == TrailSlime.Phase.GONE)):
			_check(false, "%s hit %d should leave %d hearts" % [key, step, hp])
			return
		await create_timer(0.47).timeout
	_check(true, "%s: hammer deals %d damage and chases it off in %d hits" % [key, damage, blows])


func _take_coin(client: Client) -> String:
	if not await _until(func(): return not client.progress.pickups.is_empty()):
		_check(false, "coin pickup appeared")
		return ""
	var pickup_id: String = client.progress.pickups.keys()[0]
	var point: Vector2 = client.progress.pickups[pickup_id].point
	var coins: int = client.progress.coins
	_aim(client, "coin", pickup_id, point + Vector2(0, 20), Vector2.UP)
	_check(await _until(func(): return client.progress.coins == coins + 5), "Actie collects exactly five personal coins")
	return pickup_id


func _door(client: Client, shop: TrailShop) -> void:
	_aim(client, "shop", str(shop.name), shop.global_position + Vector2(0, 28), Vector2.UP)
	_check(await _until(func(): return not client.adventure.is_empty() and client.adventure.back().kind == "shop_enter"),
		"%s opens at its doorway" % shop.shop_name)


func _shop(client: Client, kind: String, key: String = "") -> void:
	var before := client.adventure.size()
	client.relay.submit_shop.rpc_id(1, kind, key, client.epoch)
	_check(await _until(func():
		for index in range(before, client.adventure.size()):
			if client.adventure[index].kind in ["progress", "shop_exit"]:
				return true
		return false
	), "shop responds to %s %s" % [kind, key])


func _verify_trail(map: SubViewport, first: Client, friend: Client) -> void:
	var village: TrailShop = map.shops.VillageShop
	var forest: TrailShop = map.shops.ForestShop
	var rocks: TrailShop = map.shops.RockShop
	var friend_id := friend.api.get_unique_id()
	_check(first.progress.coins == 0 and first.progress.equipped == "wood" and first.snapshot.health == 6,
		"the trail starts with six hearts, zero coins and a wooden hammer")
	_aim(first, "shop", "VillageShop", village.global_position + Vector2(0, 90), Vector2.UP)
	await create_timer(0.2).timeout
	_check(first.epoch == 0, "shop cannot be opened remotely")
	await _move(friend, map.spawn + Vector2(22, 0), Vector2.RIGHT)
	_aim(first, "friend", str(friend_id), map.spawn, Vector2.RIGHT)
	_check(await _until(func(): return first.adventure.any(func(e): return e.get("effect") == "bonk")),
		"bonking a friend gives shared feedback")
	_check(not friend.adventure.any(func(e): return e.kind == "health"),
		"bonking does not hurt the friend")
	await create_timer(0.52).timeout

	var spent_pickup := ""
	for key in ["Slime1", "Slime2", "Slime3"]:
		_hit(first, key)
		_hit(friend, key, false)
		_check(await _until(func(): return first.slimes[key][2] == 3), "simultaneous hits both count exactly once")
		await create_timer(0.48).timeout
		await _fight(first, key, 3, 1, 3)
		if first.progress.pickups.is_empty() or friend.progress.pickups.is_empty():
			_check(false, "both contributors get a personal coin")
			return
		var foreign_id: String = first.progress.pickups.keys()[0]
		var point: Vector2 = first.progress.pickups[foreign_id].point
		# Encounter ids are shared internally, but records are private.
		spent_pickup = await _take_coin(first)
		var balance: int = first.progress.coins
		_aim(first, "coin", foreign_id, point + Vector2(0, 20), Vector2.UP)
		await _take_coin(friend)
		_check(first.progress.coins == balance, "second Actie cannot collect a friend's remaining reward")

	await _door(first, village)
	_check(await _until(func(): return first.api.get_unique_id() in friend.leaves),
		"shopper disappears from the other client's roster")
	var late := await _connect()
	if late != null:
		await _admit(late, "invite", first.snapshot.invite, {"nickname": "BRÁM", "shirt": "purple"})
		_check(not late.snapshot.get("players", {}).has(first.api.get_unique_id())
			and _roster_appearance(late, late.api.get_unique_id()) == {"label": "BRÁM · 4", "shirt": "purple"},
			"late join excludes private shoppers but still reserves their names and slots")
		_close(late)
	await _shop(first, "buy", "iron")
	_check(first.progress.coins == 15 and first.progress.equipped == "wood",
		"unaffordable iron purchase leaves balance and equipment unchanged")
	await _shop(first, "buy", "stone")
	_check(first.progress.coins == 0 and first.progress.equipped == "stone",
		"three wooden encounters buy and equip stone")
	await _shop(first, "buy", "stone")
	_check(first.progress.owned.count("stone") == 1 and first.progress.coins == 0,
		"retrying a purchase does not charge or grant twice")

	# The relay keeps simulating while the other player is privately shopping.
	await _fight(friend, "Slime5", 5, 1)
	await _take_coin(friend)
	_check(first.progress.coins == 0 and first.progress.pickups.is_empty(),
		"an absent shopper gets no reward for another player's encounter")
	var appearances := friend.joins.count(first.api.get_unique_id())
	await _shop(first, "leave")
	_check(await _until(func(): return friend.joins.count(first.api.get_unique_id()) > appearances),
		"leaving reintroduces the avatar to the shared world")
	_check(friend.joined_states.get(first.api.get_unique_id(), []).slice(3)
		== [_roster_appearance(first, first.api.get_unique_id())],
		"shop exit reintroduces the unchanged label and shirt")
	await _fight(first, "Slime4", 3, 2)
	await _take_coin(first)
	await _fight(friend, "Slime6", 5, 1)
	await _take_coin(friend)
	await _door(friend, rocks)
	await _shop(friend, "buy", "iron")
	_check(friend.progress.coins == 0 and friend.progress.owned == ["wood", "iron"],
		"five encounters pay for iron without needing stone first")
	await _shop(friend, "leave")
	await _fight(friend, "Slime7", 2, 3)
	await _take_coin(friend)
	await _door(first, forest)
	await _shop(first, "equip", "wood")
	await _shop(first, "equip", "stone")
	await _shop(first, "leave")

	var same_profile := await _connect(first.ticket)
	if same_profile == null:
		return
	await _admit(same_profile, "invite", first.snapshot.invite)
	if same_profile.snapshot.is_empty():
		_check(false, "same profile readmitted")
		return
	var initial_coins: int = same_profile.progress.coins
	_aim(same_profile, "coin", spent_pickup, map.spawn, Vector2.DOWN)
	await create_timer(0.25).timeout
	_check(same_profile.progress.coins == initial_coins and initial_coins == 5
		and same_profile.progress.pickups.is_empty() and same_profile.progress.equipped == "stone",
		"reconnect retains the purchase and cannot reclaim a collected pickup")


func _verify_encounters(map: SubViewport) -> void:
	var encounters = map.encounters
	var construction: ConstructionController = map.construction
	var slime: TrailSlime = encounters.slimes.Slime1
	var second: TrailSlime = encounters.slimes.Slime2
	var wall := construction.find_building_by_id("wooden_wall")
	var center := Vector2i(44, 38)
	var home := construction.cell_to_world(center)
	slime.global_position = home
	slime.spawn = home
	second.global_position = home + Vector2(32, -40)
	var players := {1: [home + Vector2(128, 0), Vector2.ZERO, Vector2.LEFT]}
	var tickets := {1: "first"}
	encounters.tick(0.1, players, tickets)
	_check(slime.phase == TrailSlime.Phase.IDLE and slime.hearts == 5,
		"idle slimes stay harmless when approached")

	for side in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
		construction.apply_build(wall, center + side)
	await physics_frame
	await physics_frame
	encounters.hit(slime, "first", 1)
	for step in 90:
		encounters.tick(1.0 / 60.0, players, tickets)
	_check(slime.global_position.is_equal_approx(home) and slime.phase == TrailSlime.Phase.CHASE
		and slime.hearts == 4, "a boxed slime waits without jumping or resetting the encounter")

	# Open the side opposite the player, so resuming requires following a route
	# around the box instead of a straight-line jump.
	construction.apply_dismantle(center + Vector2i.LEFT)
	await physics_frame
	await physics_frame
	var forced_detour := false
	for step in 235:
		encounters.tick(1.0 / 60.0, players, tickets)
		forced_detour = forced_detour or slime.global_position.x < home.x - 19
		if slime.phase == TrailSlime.Phase.WARNING:
			break
	_check(forced_detour and slime.global_position.distance_to(players[1][0]) < 90,
		"removing a wall opens a route and the slime goes around the remaining walls")

	players[1][0] = home + Vector2(600, 0)
	encounters.tick(0.05, players, tickets)
	_check(slime.phase == TrailSlime.Phase.IDLE and slime.hitters.is_empty() and slime.hearts == 5,
		"leaving chase range resets health and reward eligibility")
	for side in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
		construction.apply_dismantle(center + side)
	await physics_frame
	await physics_frame

	slime.global_position = home
	second.global_position = home + Vector2(0, -26)
	players[1][0] = home + Vector2(45, 0)
	encounters.hit(slime, "first", 1)
	encounters.hit(second, "first", 1)
	encounters.tick(0.016, players, tickets)
	_check(slime.phase == TrailSlime.Phase.WARNING and second.phase != TrailSlime.Phase.WARNING,
		"two slimes stagger warnings against a shared target")
	var hurt: Array[int] = []
	encounters.player_hurt.connect(func(_peer: int, damage: int): hurt.append(damage))
	players[1][0] = home + Vector2(45, 70)
	# Exercise the announced landing without letting the other slime attack.
	second.set_phase(TrailSlime.Phase.IDLE)
	encounters.tick(slime.warning_seconds, players, tickets)
	encounters.tick(slime.jump_seconds, players, tickets)
	_check(hurt.is_empty() and is_equal_approx(slime.cooldown, 3.0),
		"walking out of the landing marker dodges the jump and starts the three-second cooldown")

	encounters.hit(slime, "first", 10)
	var puff_at := slime.global_position
	encounters.tick(slime.exit_seconds + 0.01, players, tickets)
	_check(slime.phase == TrailSlime.Phase.GONE and slime.global_position == puff_at,
		"the slime leaves in place, without a path out")
	encounters.tick(slime.return_seconds - 0.1, players, tickets)
	_check(slime.phase == TrailSlime.Phase.GONE, "slime stays away for the return delay")
	construction.apply_build(wall, center)
	encounters.tick(0.2, players, tickets)
	_check(slime.phase == TrailSlime.Phase.GONE, "a blocked spawn delays return")
	construction.apply_dismantle(center)
	players[1][0] = home
	encounters.tick(0.2, players, tickets)
	_check(slime.phase == TrailSlime.Phase.GONE, "a player standing on the spawn delays return")
	players[1][0] = home + Vector2(80, 0)
	encounters.tick(0.2, players, tickets)
	_check(slime.phase == TrailSlime.Phase.IDLE and slime.global_position == home
		and slime.hearts == 5, "slime returns healthy when its spawn is free")
