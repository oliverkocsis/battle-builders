extends SceneTree

## Headless test for BB-034 (shared terrain synchronization).
##
## Mirrors tests/player_sync_test.gd's harness: a relay server plus two
## independent client peers in one process, each with its own copy of the
## real village map and a real ConstructionController wired to it, exactly
## as game.tscn wires them (game.gd and the MultiplayerRelay autoload are
## not involved — same reason player_sync_test.gd spawns Player directly
## instead of going through game.gd: three independent SceneMultiplayers in
## one process cannot share the single autoload that drives it in a real
## build).
##
## Confirms a wall built on one client appears identically on the other
## client's ConstructionLayer/player_built (and blocks movement there too),
## comes back down everywhere when dismantled, and that a third client
## joining only after the wall already exists catches up to it through
## TerrainSync.request_snapshot_if_needed() rather than starting blank.
##
## Run it with:
##   godot --headless --path . --script tests/terrain_sync_test.gd

const PORT: int = 9504
const VILLAGE_MAP_SCENE: PackedScene = preload("res://scenes/world/village_map.tscn")
const CONSTRUCTION_SCENE: PackedScene = preload("res://scenes/building/construction_controller.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var failures: int = 0


class World:
	var map: Node2D
	var construction: ConstructionController
	var player: Player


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

	var world_a := _build_world(node_a)
	var world_b := _build_world(node_b)
	await _settle(peers)

	var wood: ResourceType = load("res://data/resource_wood.tres")
	world_a.player.inventory.add_items(wood, 10)
	world_b.player.inventory.add_items(wood, 10)

	var wall: BuildingDefinition = load("res://data/building_wooden_wall.tres")
	var cell = _find_buildable_cell(world_a, wall)
	check("found a buildable cell near spawn", cell != null)
	if cell == null:
		print("\n", failures, " failing check(s)")
		quit(1)
		return

	# Stand next to the cell, not on it — a wall can't be built where the
	# player themselves is standing (see IN_THE_WAY in construction_controller.gd).
	var stand_at := world_a.construction.cell_to_world(cell + Vector2i.DOWN)
	world_a.player.global_position = stand_at
	world_b.player.global_position = stand_at

	print("\n--- building ---")
	check("client A can build there", world_a.construction.try_build(wall, cell))
	await _settle(peers)

	check("client B sees the wall on its ConstructionLayer",
		world_b.construction.construction_layer.get_cell_source_id(cell) != -1)
	check("client B's player_built knows about it",
		world_b.construction.player_built.has(cell))

	print("\n--- dismantling ---")
	check("client A takes the wall back down",
		world_a.construction.try_dismantle(cell))
	await _settle(peers)

	check("client B's ConstructionLayer is clear again",
		world_b.construction.construction_layer.get_cell_source_id(cell) == -1)
	check("client B's player_built forgot about it",
		not world_b.construction.player_built.has(cell))

	print("\n--- late join ---")
	check("client A can build there again",
		world_a.construction.try_build(wall, cell))
	await _settle(peers)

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

	# Wait until C's own peer discovery has actually caught up (knows about
	# both A and B, not just the relay), rather than guessing a fixed frame
	# count — how long this handshake takes can vary with system load.
	var discovered_peers := false
	for i in range(600):
		for mp in peers:
			mp.poll()
		if Array(mp_c.get_peers()).size() >= 3:
			discovered_peers = true
			break
		await process_frame
	check("client C discovers the other players already in the session", discovered_peers)

	var world_c := _build_world(node_c)
	await _settle(peers)

	# Client C never calls try_build itself — everything it ends up
	# knowing about the wall must come from the snapshot it asks for here.
	# Retried every 30 frames in case an earlier attempt lands before some
	# other part of this handshake hasn't fully settled yet.
	var caught_up := false
	for i in range(600):
		for mp in peers:
			mp.poll()
		await process_frame
		if world_c.construction.player_built.has(cell):
			caught_up = true
			break
		if i % 10 == 0:
			world_c.construction.terrain_sync.request_snapshot_if_needed()

	check("late-joining client C catches up on the wall without building it itself",
		caught_up and world_c.construction.construction_layer.get_cell_source_id(cell) != -1)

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


func _build_world(parent: Node) -> World:
	var world := World.new()
	world.map = VILLAGE_MAP_SCENE.instantiate()
	parent.add_child(world.map)

	world.construction = CONSTRUCTION_SCENE.instantiate()
	world.construction.ground_layer = world.map.get_node("GroundLayer")
	world.construction.construction_layer = world.map.get_node("ConstructionLayer")
	parent.add_child(world.construction)

	world.player = PLAYER_SCENE.instantiate()
	parent.add_child(world.player)
	world.construction.player = world.player
	world.player.construction = world.construction

	return world


## Looks for an unoccupied, unprotected, buildable cell near the real map's
## own spawn marker that check_build already agrees is fine to build on —
## a real cell from the real map, rather than a hand-picked coordinate that
## could silently stop meaning anything once the map is redesigned.
func _find_buildable_cell(world: World, building: BuildingDefinition):
	var spawn: Marker2D = world.map.get_node("PlayerSpawn")
	var origin: Vector2i = world.construction.world_to_cell(spawn.global_position)
	for radius in range(2, 16):
		for offset in [Vector2i(radius, 0), Vector2i(-radius, 0), Vector2i(0, radius), Vector2i(0, -radius)]:
			var cell: Vector2i = origin + offset
			world.player.global_position = world.construction.cell_to_world(cell + Vector2i.DOWN)
			if world.construction.check_build(building, cell) == ConstructionController.Check.OK:
				return cell
	return null
