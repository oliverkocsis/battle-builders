extends SceneTree

## Headless test for BB-033 (player synchronization).
##
## Runs three independent peers in this one process — a relay server plus
## two clients — each bound to its own SceneMultiplayer via
## SceneTree.set_multiplayer() so their connections don't collide. This
## mirrors scenes/server/relay_server.gd (a real SceneMultiplayer as the
## server peer) rather than the bare, server-less transport test in
## tests/multiplayer_relay_test.gd — BB-033's replication only flows
## through an actual server-relayed SceneMultiplayer session, which a bare
## WebSocketMultiplayerPeer with no owning SceneMultiplayer does not provide.
##
## Spawns a player avatar for each peer id under both clients and confirms
## that moving the authority copy on one client is reflected in the other
## client's non-authority copy of the same avatar, over real WebSocket
## traffic on localhost.
##
## Run it with:
##   godot --headless --path . --script tests/player_sync_test.gd

const PORT: int = 9503
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var failures: int = 0


func check(label: String, condition: bool) -> void:
	if condition:
		print("  PASS  ", label)
	else:
		print("  FAIL  ", label)
		failures += 1


func _initialize() -> void:
	var node_server: Node = await _new_peer_root()
	var mp_server: SceneMultiplayer = SceneMultiplayer.new()
	set_multiplayer(mp_server, node_server.get_path())
	var peer_server: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	check("server starts", peer_server.create_server(PORT) == OK)
	mp_server.multiplayer_peer = peer_server

	var node_a: Node = await _new_peer_root()
	var mp_a: SceneMultiplayer = SceneMultiplayer.new()
	set_multiplayer(mp_a, node_a.get_path())
	var peer_a: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	check("client A starts", peer_a.create_client("ws://127.0.0.1:%d" % PORT) == OK)
	mp_a.multiplayer_peer = peer_a

	var node_b: Node = await _new_peer_root()
	var mp_b: SceneMultiplayer = SceneMultiplayer.new()
	set_multiplayer(mp_b, node_b.get_path())
	var peer_b: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	check("client B starts", peer_b.create_client("ws://127.0.0.1:%d" % PORT) == OK)
	mp_b.multiplayer_peer = peer_b

	var connected_a: bool = false
	var connected_b: bool = false
	for i in range(300):
		mp_server.poll()
		mp_a.poll()
		mp_b.poll()
		if peer_a.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_a = true
		if peer_b.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_b = true
		if connected_a and connected_b:
			break
		await process_frame

	check("client A connected to relay", connected_a)
	check("client B connected to relay", connected_b)

	var id_a: int = mp_a.get_unique_id()
	var id_b: int = mp_b.get_unique_id()
	check("clients got distinct peer ids", id_a != id_b and id_a > 0 and id_b > 0)

	# Give the server-relayed handshake a few more frames to tell each
	# client about the other's peer id before spawning avatars.
	for i in range(30):
		mp_server.poll()
		mp_a.poll()
		mp_b.poll()
		await process_frame

	# Each client spawns an avatar for both peer ids, named by id, exactly
	# as game.gd's _spawn_player does. A's own avatar has authority on A's
	# side; B's view of the same peer id is a plain replica with no
	# authority, same as a real remote player would be. Both copies of the
	# same id are created back to back, before any settling, so the
	# authority copy's MultiplayerSynchronizer never starts sending before
	# its counterpart exists to receive it; a settle frame then separates
	# id_a's pair from id_b's for the same reason.
	var player_a_own: Player = _spawn(node_a, id_a, id_a)
	var player_a_seen_by_b: Player = _spawn(node_b, id_a, id_a)
	await _settle(mp_server, mp_a, mp_b)
	var player_b_own: Player = _spawn(node_b, id_b, id_b)
	var player_b_seen_by_a: Player = _spawn(node_a, id_b, id_b)
	await _settle(mp_server, mp_a, mp_b)

	# Move each authority copy away from the shared origin both avatars
	# start at, so convergence has to be real rather than coincidental.
	player_a_own.global_position = Vector2(100, 40)
	player_b_own.global_position = Vector2(-60, 120)

	var synced: bool = false
	for i in range(180):
		mp_server.poll()
		mp_a.poll()
		mp_b.poll()
		await process_frame
		if player_a_seen_by_b.global_position.distance_to(player_a_own.global_position) < 1.0 \
				and player_b_seen_by_a.global_position.distance_to(player_b_own.global_position) < 1.0:
			synced = true
			break

	check("client B sees client A's avatar at A's position (%s)" % player_a_seen_by_b.global_position,
		player_a_seen_by_b.global_position.distance_to(player_a_own.global_position) < 1.0)
	check("client A sees client B's avatar at B's position (%s)" % player_b_seen_by_a.global_position,
		player_b_seen_by_a.global_position.distance_to(player_b_own.global_position) < 1.0)
	check("both avatars converged within 180 frames", synced)

	print("\n", failures, " failing check(s)")
	quit(1 if failures > 0 else 0)


## A fresh Node, added to the tree and settled for a frame, ready to anchor
## its own independent SceneMultiplayer via set_multiplayer().
func _new_peer_root() -> Node:
	var node: Node = Node.new()
	root.add_child(node)
	await process_frame
	return node


func _settle(mp_server: SceneMultiplayer, mp_a: SceneMultiplayer, mp_b: SceneMultiplayer) -> void:
	mp_server.poll()
	mp_a.poll()
	mp_b.poll()
	await process_frame


func _spawn(parent: Node, name_id: int, authority_id: int) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.name = str(name_id)
	player.set_multiplayer_authority(authority_id)
	parent.add_child(player)
	return player
