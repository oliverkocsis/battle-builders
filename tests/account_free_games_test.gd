extends SceneTree

const RELAY := preload("res://systems/network/multiplayer_relay.gd")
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
	var leaves: Array = []
	var actions: Array = []
	var changes: Array = []
	var ticket := Crypto.new().generate_random_bytes(16).hex_encode()


var _port: int
var _server := -1
var _directory: String
var _clients: Array[Client] = []
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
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

	await _admit(first, "create")
	await _admit(second, "create")
	if not _check(not first.snapshot.is_empty() and not second.snapshot.is_empty(), "two worlds can be created"):
		_finish()
		return
	var code: String = first.snapshot.code
	var invite: String = first.snapshot.invite
	_check(RELAY.valid_code(code) and code != second.snapshot.code, "worlds have distinct six-character codes")
	_check(first.snapshot.players.size() == 1 and second.snapshot.players.size() == 1, "new worlds start with only the creator")

	var map := WORLD.new()
	root.add_child(map)
	await physics_frame
	var cell := _open_cell(map)
	var position: Vector2 = map.construction.cell_to_world(cell + Vector2i.RIGHT)
	var wood_floor := map.construction.find_building_by_id("wooden_floor")
	var resource: Collectable = map.resources.values()[0]
	var resource_key := str(map.map.get_path_to(resource))
	var collect_position := resource.global_position
	var initial_quantity := resource.quantity
	var spawn_cell: Vector2i = map.construction.world_to_cell(map.spawn)
	await _action(first, "build", spawn_cell, wood_floor.id)
	_check(not first.actions.back().ok, "server rejects construction in the protected spawn")
	await _move(first, position)
	await _action(first, "build", cell, wood_floor.id)
	_check(first.actions.back().ok, "server accepts a valid construction")
	await _move(first, collect_position)
	await _action(first, "collect", Vector2i.ZERO, resource_key)
	_check(first.actions.back().ok, "server grants a nearby resource")
	_check(second.changes.is_empty() and second.motions.is_empty(), "other worlds receive no changes or movement")

	await _admit(third, "code", RELAY.format_code(code).to_lower())
	if not _check(not third.snapshot.is_empty(), "separate client joins using a formatted lowercase code"):
		_finish()
		return
	_check(third.snapshot.players.size() == 2, "late join gets the roster")
	_check(third.snapshot.buildings.get(cell) == wood_floor.id, "late join catches up on constructions")
	_check(third.snapshot.resources.get(resource_key) == initial_quantity - 1, "late join catches up on resource quantity")

	await _move(third, collect_position)
	_check(third.api.get_unique_id() in first.motions, "movement reaches players in the same world")
	var first_changes_before := first.changes.size()
	var third_changes_before := third.changes.size()
	for _step in range(initial_quantity - 2):
		await _action(third, "collect", Vector2i.ZERO, resource_key)
	var first_actions_before := first.actions.size()
	var third_actions_before := third.actions.size()
	first.relay.submit_action.rpc_id(1, "collect", Vector2i.ZERO, resource_key, _receipt_id())
	third.relay.submit_action.rpc_id(1, "collect", Vector2i.ZERO, resource_key, _receipt_id())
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
	await _admit(fourth, "invite", invite)
	await _admit(fifth, "invite", invite)
	await _admit(sixth, "invite", invite)
	_check(not fourth.snapshot.is_empty() and not fifth.snapshot.is_empty(), "invite link token joins the same room")
	_check(sixth.refusal == "Dit spel is vol.", "fifth simultaneous player is refused")
	var first_id := first.api.get_unique_id()
	_close(first)
	await _until(func(): return first_id in third.leaves)
	_check(first_id in third.leaves and second.leaves.is_empty(), "creator departure only updates their room")
	await _move(third, position)
	await _action(third, "dismantle", cell, wood_floor.id)
	_check(third.actions.back().ok, "remaining player can still dismantle")
	var build_receipt := await _action(third, "build", cell, wood_floor.id)
	var reconnect_ticket := third.ticket
	_check(third.actions.back().ok, "remaining player can still build")
	var reconnecting := await _connect(reconnect_ticket)
	if reconnecting == null:
		_finish()
		return
	await _admit(reconnecting, "invite", invite)
	_check(reconnecting.snapshot.get("receipt", {}).get("id") == build_receipt, "matching tab reconnects and can recover a committed transaction")
	await _admit(sixth, "invite", invite)
	_check(not sixth.snapshot.is_empty(), "a freed slot can be joined without restarting the game")

	for client in _clients.duplicate():
		_close(client)
	await create_timer(0.25).timeout
	_stop_server()

	var path := _directory.path_join(code + ".world")
	var saved: Dictionary = _load(path)
	_check(saved.expires >= int(Time.get_unix_time_from_system()) + RETENTION_SECONDS - 5, "last departure starts a 30-day window")
	await _start_server()
	var returning := await _connect(reconnect_ticket)
	if returning == null:
		_finish()
		return
	await _admit(returning, "invite", invite)
	_check(returning.snapshot.get("buildings", {}).get(cell) == wood_floor.id, "relay restart restores construction")
	_check(returning.snapshot.get("resources", {}).get(resource_key) == 0, "relay restart restores depletion")
	_check(returning.snapshot.get("receipt", {}).get("id") == build_receipt, "relay restart retains the transaction receipt")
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
	client.relay.joined.connect(func(result: Dictionary): client.snapshot = result)
	client.relay.refused.connect(func(message: String): client.refusal = message)
	client.relay.player_joined.connect(func(id: int, _state: Array): client.joins.append(id))
	client.relay.player_left.connect(func(id: int): client.leaves.append(id))
	client.relay.player_moved.connect(func(id: int, _state: Array): client.motions.append(id))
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


func _admit(client: Client, kind: String, invitation: String = "") -> void:
	client.refusal = ""
	client.relay.admit.rpc_id(1, kind, invitation, client.ticket)
	await _until(func(): return not client.snapshot.is_empty() or not client.refusal.is_empty())


func _move(client: Client, position: Vector2) -> void:
	client.relay.submit_motion.rpc_id(1, position, Vector2.ZERO, Vector2.DOWN)
	await create_timer(0.1).timeout


func _action(client: Client, kind: String, cell: Vector2i, key: String) -> String:
	var before := client.actions.size()
	var receipt := _receipt_id()
	client.relay.submit_action.rpc_id(1, kind, cell, key, receipt)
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
