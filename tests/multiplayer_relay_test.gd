extends SceneTree

## Headless smoke test for BB-032 (relay session management).
##
## Starts an in-process relay server and two clients on localhost and
## checks they can all see each other join. Does not touch the real
## Compute Engine relay described in systems/network/multiplayer_relay.gd.
##
## Run it with:
##   godot --headless --path . --script tests/multiplayer_relay_test.gd

const PORT: int = 9500

var failures: int = 0


func check(label: String, condition: bool) -> void:
	if condition:
		print("  PASS  ", label)
	else:
		print("  FAIL  ", label)
		failures += 1


func _initialize() -> void:
	var server_peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	check("server starts", server_peer.create_server(PORT) == OK)

	var server_joins: Array[int] = []
	server_peer.peer_connected.connect(func(id: int) -> void: server_joins.append(id))

	var client_a: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	var client_b: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	check("client A starts", client_a.create_client("ws://127.0.0.1:%d" % PORT) == OK)
	check("client B starts", client_b.create_client("ws://127.0.0.1:%d" % PORT) == OK)

	var connected_a: bool = false
	var connected_b: bool = false

	for i in range(300):
		server_peer.poll()
		client_a.poll()
		client_b.poll()
		if client_a.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_a = true
		if client_b.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_b = true
		if connected_a and connected_b and server_joins.size() >= 2:
			break
		await process_frame

	check("client A connected to relay", connected_a)
	check("client B connected to relay", connected_b)
	check("server saw both clients join", server_joins.size() >= 2)

	print("\n", failures, " failing check(s)")
	quit(1 if failures > 0 else 0)
