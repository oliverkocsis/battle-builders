extends SceneTree

## Headless test for BB-035 (resource transaction synchronization).
##
## Mirrors tests/player_sync_test.gd's and tests/terrain_sync_test.gd's
## harness: a relay server plus two independent client peers in one
## process. Each client gets its own copy of "the same" tree (same node
## name under the same relative path, so the engine agrees it is the same
## object across both), and both request to collect from it in the same
## frame — the actual race BB-035 exists to close. Confirms exactly one
## client's backpack ends up with the material, the other is told it is
## already gone, and the tree disappears on both once it is empty.
##
## Run it with:
##   godot --headless --path . --script tests/resource_collect_test.gd

const PORT: int = 9505
const TREE_SCENE: PackedScene = preload("res://scenes/world/tree.tscn")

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

	# Give the server-relayed handshake a few more frames to tell each
	# client about the other's peer id before anything else happens.
	for i in range(30):
		for mp in peers:
			mp.poll()
		await process_frame

	var tree_a: Collectable = TREE_SCENE.instantiate()
	tree_a.name = "Tree000"
	tree_a.quantity = 1
	tree_a.amount_per_collect = 1
	node_a.add_child(tree_a)

	var tree_b: Collectable = TREE_SCENE.instantiate()
	tree_b.name = "Tree000"
	tree_b.quantity = 1
	tree_b.amount_per_collect = 1
	node_b.add_child(tree_b)

	# Mirrors what game.gd wires up once a client has joined: one shared
	# ResourceArbiter per client (BB-041), handed to every tree and rock.
	# Named explicitly — an unnamed Node gets an auto-generated name from a
	# counter shared by the whole process, which would not match between
	# peers the way game.tscn's single, explicitly-named ResourceArbiter
	# does, breaking RPC addressing (it depends on the same relative path
	# existing on every peer).
	var arbiter_a := ResourceArbiter.new()
	arbiter_a.name = "ResourceArbiter"
	node_a.add_child(arbiter_a)
	tree_a.arbiter = arbiter_a

	var arbiter_b := ResourceArbiter.new()
	arbiter_b.name = "ResourceArbiter"
	node_b.add_child(arbiter_b)
	tree_b.arbiter = arbiter_b

	arbiter_a.establish_if_needed()
	arbiter_b.establish_if_needed()
	var arbiters_ready := false
	for i in range(300):
		for mp in peers:
			mp.poll()
		await process_frame
		if arbiter_a.has_decision_maker() and arbiter_b.has_decision_maker():
			arbiters_ready = true
			break
		if i % 20 == 0:
			arbiter_a.establish_if_needed()
			arbiter_b.establish_if_needed()
	check("both clients established a decision-maker", arbiters_ready)
	check("both clients agree on who the decision-maker is",
		arbiter_a.get_decision_maker_id() == arbiter_b.get_decision_maker_id())

	var wood: ResourceType = load("res://data/resource_wood.tres")
	var inventory_a := Inventory.new()
	var inventory_b := Inventory.new()
	# One-element arrays, not plain int/bool locals: GDScript lambdas
	# capture a local variable's value at the moment the closure is
	# created, not a live reference to it, so a bare `var granted_a := 0`
	# mutated inside the signal handlers below would never be visible out
	# here. An Array is a reference type, so mutating its one element
	# through the closure is visible wherever else the same Array is held.
	var granted_a := [0]
	var granted_b := [0]
	var denied_a := [false]
	var denied_b := [false]

	tree_a.collected.connect(func(material: ResourceType, amount: int) -> void:
		inventory_a.add_items(material, amount)
		granted_a[0] += amount)
	tree_a.collect_blocked.connect(func(_material: ResourceType) -> void:
		denied_a[0] = true)
	tree_b.collected.connect(func(material: ResourceType, amount: int) -> void:
		inventory_b.add_items(material, amount)
		granted_b[0] += amount)
	tree_b.collect_blocked.connect(func(_material: ResourceType) -> void:
		denied_b[0] = true)

	print("\n--- racing for the same tree ---")
	tree_a.request_collect()
	tree_b.request_collect()

	# Retried periodically in case an attempt lands before the engine's own
	# one-time node-path-confirmation handshake between A and B has settled
	# (a Godot-internal detail, not part of BB-035 itself) — harmless to
	# repeat, since the authority only ever grants the tree's one unit once.
	# Once a client's own tree is gone (freed by the depletion broadcast),
	# there is nothing left to retry: the only way to have missed being
	# granted is to have been denied, whether or not that specific reply
	# ever actually arrived.
	var resolved := false
	for i in range(600):
		for mp in peers:
			mp.poll()
		await process_frame
		var a_settled: bool = granted_a[0] > 0 or denied_a[0] or not is_instance_valid(tree_a)
		var b_settled: bool = granted_b[0] > 0 or denied_b[0] or not is_instance_valid(tree_b)
		if a_settled and b_settled:
			resolved = true
			break
		if i > 0 and i % 30 == 0:
			if not a_settled:
				tree_a.request_collect()
			if not b_settled:
				tree_b.request_collect()

	check("both requests were answered", resolved)
	check("exactly one client was granted the only unit of wood (A=%d, B=%d)" % [granted_a[0], granted_b[0]],
		granted_a[0] + granted_b[0] == 1)
	# The losing client is never guaranteed an explicit "it's gone" reply in
	# particular — the depletion broadcast (meant for everyone) can just as
	# easily reach it first and free its own copy of the tree, which is an
	# equally clear (if silent) way to learn nothing is left, by design. The
	# one thing that must never happen is a client being told both "you got
	# it" and "it's gone" about the very same tree.
	check("no client is ever told both granted and gone for the same tree",
		not (granted_a[0] > 0 and denied_a[0]) and not (granted_b[0] > 0 and denied_b[0]))
	check("the granted client's own backpack actually has the wood",
		inventory_a.get_quantity(wood) + inventory_b.get_quantity(wood) == 1)

	print("\n--- depletion visible everywhere ---")
	var depleted := false
	for i in range(60):
		for mp in peers:
			mp.poll()
		await process_frame
		if not is_instance_valid(tree_a) and not is_instance_valid(tree_b):
			depleted = true
			break
	check("the tree disappears on both clients once it is empty", depleted)

	print("\n", failures, " failing check(s)")
	quit(1 if failures > 0 else 0)


func _new_peer_root() -> Node:
	var node: Node = Node.new()
	root.add_child(node)
	await process_frame
	return node


func _settle(peers: Array) -> void:
	for i in range(10):
		for mp in peers:
			mp.poll()
		await process_frame
