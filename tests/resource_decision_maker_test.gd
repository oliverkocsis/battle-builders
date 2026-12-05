extends SceneTree

## Headless test for BB-041 (sticky resource decision-maker).
##
## Mirrors the harness in tests/resource_collect_test.gd: a relay server
## plus independent client peers in one process, each with its own
## ResourceArbiter (BB-041).
##
## Confirms the core fix: a client joining late keeps deferring to whoever
## was already established as the decision-maker, even if the late joiner's
## own (essentially random) peer id would otherwise look "lower" — the
## decision-maker is asked for and told, never independently recomputed by
## a newcomer. Also confirms that when the current decision-maker
## disconnects, every remaining client elects the same replacement.
##
## Run it with:
##   godot --headless --path . --script tests/resource_decision_maker_test.gd

const PORT: int = 9506

var failures: int = 0


func check(label: String, condition: bool) -> void:
	if condition:
		print("  PASS  ", label)
	else:
		print("  FAIL  ", label)
		failures += 1


func _initialize() -> void:
	var node_server := await _new_peer_root()
	var mp_server := SceneMultiplayer.new()
	set_multiplayer(mp_server, node_server.get_path())
	var peer_server := WebSocketMultiplayerPeer.new()
	check("server starts", peer_server.create_server(PORT) == OK)
	mp_server.multiplayer_peer = peer_server

	var node_a := await _new_peer_root()
	var mp_a := SceneMultiplayer.new()
	set_multiplayer(mp_a, node_a.get_path())
	var peer_a := WebSocketMultiplayerPeer.new()
	check("client A starts", peer_a.create_client("ws://127.0.0.1:%d" % PORT) == OK)
	mp_a.multiplayer_peer = peer_a

	var node_b := await _new_peer_root()
	var mp_b := SceneMultiplayer.new()
	set_multiplayer(mp_b, node_b.get_path())
	var peer_b := WebSocketMultiplayerPeer.new()
	check("client B starts", peer_b.create_client("ws://127.0.0.1:%d" % PORT) == OK)
	mp_b.multiplayer_peer = peer_b

	var peers := [mp_server, mp_a, mp_b]

	var connected_a := false
	var connected_b := false
	for i in range(300):
		for mp in peers:
			mp.poll()
		if peer_a.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_a = true
		if peer_b.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_b = true
		if connected_a and connected_b:
			break
		await process_frame

	check("client A connected to relay", connected_a)
	check("client B connected to relay", connected_b)

	for i in range(30):
		for mp in peers:
			mp.poll()
		await process_frame

	# Named explicitly — an unnamed Node gets an auto-generated name from a
	# counter shared by the whole process, which would not match between
	# peers the way game.tscn's single, explicitly-named ResourceArbiter
	# does, breaking RPC addressing (it depends on the same relative path
	# existing on every peer).
	var arbiter_a := ResourceArbiter.new()
	arbiter_a.name = "ResourceArbiter"
	node_a.add_child(arbiter_a)
	var arbiter_b := ResourceArbiter.new()
	arbiter_b.name = "ResourceArbiter"
	node_b.add_child(arbiter_b)

	arbiter_a.establish_if_needed()
	arbiter_b.establish_if_needed()
	await _settle(peers)

	check("A and B established a decision-maker", arbiter_a.has_decision_maker())
	check("A and B agree on who it is",
		arbiter_a.get_decision_maker_id() == arbiter_b.get_decision_maker_id())

	var original_decision_maker: int = arbiter_a.get_decision_maker_id()

	print("\n--- late join must not steal decision-maker status ---")
	var node_c := await _new_peer_root()
	var mp_c := SceneMultiplayer.new()
	set_multiplayer(mp_c, node_c.get_path())
	var peer_c := WebSocketMultiplayerPeer.new()
	check("client C starts", peer_c.create_client("ws://127.0.0.1:%d" % PORT) == OK)
	mp_c.multiplayer_peer = peer_c
	peers.append(mp_c)

	var connected_c := false
	for i in range(300):
		for mp in peers:
			mp.poll()
		if peer_c.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			connected_c = true
		if connected_c:
			break
		await process_frame
	check("client C connected to relay", connected_c)

	var discovered_peers := false
	for i in range(600):
		for mp in peers:
			mp.poll()
		if Array(mp_c.get_peers()).size() >= 3:
			discovered_peers = true
			break
		await process_frame
	check("client C discovers the other players already in the session", discovered_peers)

	var arbiter_c := ResourceArbiter.new()
	arbiter_c.name = "ResourceArbiter"
	node_c.add_child(arbiter_c)
	await _settle(peers)

	var c_ready := false
	for i in range(600):
		for mp in peers:
			mp.poll()
		await process_frame
		if arbiter_c.has_decision_maker():
			c_ready = true
			break
		if i % 10 == 0:
			arbiter_c.establish_if_needed()

	check("client C establishes a decision-maker instead of staying unset", c_ready)
	check("client C was told the SAME decision-maker A and B already agreed on " +
			"(%d), not its own id (%d), regardless of which is numerically lower"
			% [original_decision_maker, mp_c.get_unique_id()],
		arbiter_c.get_decision_maker_id() == original_decision_maker)

	print("\n--- the decision-maker disconnecting triggers a shared re-election ---")
	# Whichever of A/B/C is the actual decision-maker, every remaining
	# client must land on the same replacement — exactly what game.gd's
	# _remove_player would trigger for real, on every client, when
	# MultiplayerRelay reports that peer gone. Actually closes that peer's
	# connection first (rather than just calling reelect_if_current_disconnected
	# with a made-up id) — reelection reads live multiplayer.get_peers(),
	# so it only means anything once that peer is genuinely no longer in it.
	var by_id := {
		mp_a.get_unique_id(): {"peer": peer_a, "mp": mp_a, "arbiter": arbiter_a},
		mp_b.get_unique_id(): {"peer": peer_b, "mp": mp_b, "arbiter": arbiter_b},
		mp_c.get_unique_id(): {"peer": peer_c, "mp": mp_c, "arbiter": arbiter_c},
	}
	var remaining_ids: Array = by_id.keys().filter(
		func(id: int) -> bool: return id != original_decision_maker)
	var arbiters: Dictionary = {}
	for id in remaining_ids:
		arbiters[id] = by_id[id]["arbiter"]

	by_id[original_decision_maker]["peer"].close()
	peers.erase(by_id[original_decision_maker]["mp"])

	var peer_gone := false
	for i in range(300):
		for mp in peers:
			mp.poll()
		await process_frame
		var still_seen := false
		for id in remaining_ids:
			if original_decision_maker in Array(by_id[id]["mp"].get_peers()):
				still_seen = true
		if not still_seen:
			peer_gone = true
			break
	check("the departed decision-maker actually disappears from everyone's peer list",
		peer_gone)

	for id in remaining_ids:
		arbiters[id].reelect_if_current_disconnected(original_decision_maker)

	var new_decision_maker: int = arbiters[remaining_ids[0]].get_decision_maker_id()
	check("the replacement is not the departed decision-maker",
		new_decision_maker != original_decision_maker)

	var all_agree := true
	for id in remaining_ids:
		if arbiters[id].get_decision_maker_id() != new_decision_maker:
			all_agree = false
	check("every remaining client agrees on the same replacement (%d)" % new_decision_maker,
		all_agree)

	print("\n", failures, " failing check(s)")
	quit(1 if failures > 0 else 0)


func _new_peer_root() -> Node:
	var node: Node = Node.new()
	root.add_child(node)
	await process_frame
	return node


func _settle(peers: Array) -> void:
	for i in range(30):
		for mp in peers:
			mp.poll()
		await process_frame
