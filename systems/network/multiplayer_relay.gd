extends Node

signal joined(world: Dictionary)
signal refused(message: String)
signal invite_checked(available: bool)
signal disconnected
signal player_joined(id: int, state: Array)
signal player_left(id: int)
signal player_moved(id: int, state: Array)
signal world_changed(change: Dictionary)
signal action_finished(result: Dictionary)
signal slimes_changed(states: Dictionary)
signal adventure_changed(update: Dictionary)
signal duel_frame(id: int, poses: Dictionary, remaining: int)

const RELAY_URL := "wss://relay.battlebuilders.nl"
const CODE_ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
const CONNECT_TIMEOUT := 8.0
const BackpackSave = preload("res://systems/network/backpack_save.gd")

# Only the headless relay installs a host. The same RPC node is available
# before the lobby or any game scene is loaded, on both ends.
var host: Node
var _pending_join: Array = []
var _attempt := 0
var _browser_ticket := Crypto.new().generate_random_bytes(16).hex_encode()
var _ticket_loaded: JavaScriptObject


func _ready() -> void:
	multiplayer.connected_to_server.connect(_send_join)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	if OS.has_feature("web"):
		_ticket_loaded = JavaScriptBridge.create_callback(_set_browser_ticket)
		BackpackSave.install_browser_bridge().loadTicket(_ticket_loaded, _browser_ticket)


func _set_browser_ticket(arguments: Array) -> void:
	_browser_ticket = arguments[0]
	_ticket_loaded = null
	var peer := multiplayer.multiplayer_peer
	if peer is WebSocketMultiplayerPeer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_send_join()


func open_game(kind: String, invitation: String = "", appearance: Dictionary = {}) -> void:
	var current := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if current != null and current.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_pending_join = [kind, invitation, appearance]
		_send_join()
		_watch_join()
		return
	close_connection()
	_pending_join = [kind, invitation, appearance]
	var peer := WebSocketMultiplayerPeer.new()
	peer.inbound_buffer_size = 4 * 1024 * 1024
	if peer.create_client(_relay_url()) != OK:
		_connection_failed()
		return
	multiplayer.multiplayer_peer = peer
	_watch_join()


func _watch_join() -> void:
	_attempt += 1
	var attempt := _attempt
	get_tree().create_timer(CONNECT_TIMEOUT).timeout.connect(func() -> void:
		if attempt == _attempt and not _pending_join.is_empty():
			_connection_failed()
	)


func close_connection() -> void:
	_attempt += 1
	_pending_join.clear()
	var peer := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if peer != null:
		peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _relay_url() -> String:
	var window: JavaScriptObject
	if OS.has_feature("web"):
		window = JavaScriptBridge.get_interface("window")
		# Allow a local web export to test against the local relay.
		if str(window.location.hostname) in ["localhost", "127.0.0.1"]:
			return "ws://%s:9000" % str(window.location.hostname)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--relay-url="):
			return arg.trim_prefix("--relay-url=")
	return RELAY_URL


func _send_join() -> void:
	if _ticket_loaded == null and not _pending_join.is_empty():
		if _pending_join[0] == "check":
			admit.rpc_id(1, "check", _pending_join[1], _browser_ticket)
		else:
			admit.rpc_id(1, _pending_join[0], _pending_join[1], _browser_ticket, _pending_join[2])


func _connection_failed() -> void:
	close_connection()
	refused.emit("Verbinding met de server mislukt. Probeer opnieuw.")


func _server_disconnected() -> void:
	var joining := not _pending_join.is_empty()
	close_connection()
	if joining:
		refused.emit("Verbinding met de server verbroken. Probeer opnieuw.")
	else:
		disconnected.emit()


static func normalize_code(value: String) -> String:
	return value.strip_edges().to_upper().replace("-", "")


static func valid_code(code: String) -> bool:
	if code.length() != 6:
		return false
	for character in code:
		if not character in CODE_ALPHABET:
			return false
	return true


static func format_code(code: String) -> String:
	return "%s-%s" % [code.left(3), code.right(3)]


@rpc("any_peer", "reliable")
func admit(kind: String, invitation: String, ticket: String = "", appearance: Dictionary = {}) -> void:
	if host != null:
		host.admit(multiplayer.get_remote_sender_id(), kind, invitation, ticket, appearance)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_motion(position: Vector2, velocity: Vector2, facing: Vector2, epoch: int = 0) -> void:
	if host != null:
		host.move_player(multiplayer.get_remote_sender_id(), position, velocity, facing, epoch)


@rpc("any_peer", "reliable")
func submit_action(kind: String, cell: Vector2i, key: String, receipt_id: String) -> void:
	if host != null:
		host.apply_action(multiplayer.get_remote_sender_id(), kind, cell, key, receipt_id)


@rpc("authority", "reliable")
func receive_world(world: Dictionary) -> void:
	_pending_join.clear()
	joined.emit(world)


@rpc("authority", "reliable")
func receive_availability(available: bool) -> void:
	if not _pending_join.is_empty() and _pending_join[0] == "check":
		_pending_join.clear()
		invite_checked.emit(available)


@rpc("authority", "reliable")
func receive_refusal(message: String) -> void:
	# Keep the connected peer for retries so the relay can throttle attempts.
	_pending_join.clear()
	refused.emit(message)


@rpc("authority", "reliable")
func receive_join(id: int, state: Array) -> void:
	player_joined.emit(id, state)


@rpc("authority", "reliable")
func receive_leave(id: int) -> void:
	player_left.emit(id)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func receive_motion(id: int, state: Array) -> void:
	player_moved.emit(id, state)


@rpc("authority", "reliable")
func receive_change(change: Dictionary) -> void:
	world_changed.emit(change)


@rpc("authority", "reliable")
func receive_action(result: Dictionary) -> void:
	action_finished.emit(result)


@rpc("any_peer", "reliable")
func submit_aimed(kind: String, cell: Vector2i, key: String, receipt: String, pose: Array) -> void:
	if host != null:
		host.aimed_action(multiplayer.get_remote_sender_id(), kind, cell, key, receipt, pose)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func receive_slimes(states: Dictionary) -> void:
	slimes_changed.emit(states)


@rpc("authority", "reliable")
func receive_adventure(update: Dictionary) -> void:
	adventure_changed.emit(update)


@rpc("any_peer", "reliable")
func submit_shop(kind: String, key: String, epoch: int) -> void:
	if host != null:
		host.shop_action(multiplayer.get_remote_sender_id(), kind, key, epoch)


@rpc("any_peer", "reliable")
func submit_duel(kind: String, reference: int, cell: Vector2i, epoch: int) -> void:
	if host != null:
		host.duel_action(multiplayer.get_remote_sender_id(), kind, reference, cell, epoch)


@rpc("any_peer", "call_remote", "unreliable_ordered", 3)
func submit_duel_input(id: int, direction: Vector2) -> void:
	if host != null:
		host.duel_input(multiplayer.get_remote_sender_id(), id, direction)


@rpc("authority", "call_remote", "unreliable_ordered", 3)
func receive_duel_frame(id: int, poses: Dictionary, remaining: int) -> void:
	duel_frame.emit(id, poses, remaining)
