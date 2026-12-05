class_name TerrainSync
extends Node

## Synchronizes wall/floor placement and removal across every connected
## client (BB-034), and catches a newly joined client up to the terrain
## already built by others.
##
## There is no authoritative game-logic server — scenes/server/relay_server.gd
## is a real server peer but loads no game scene, so it cannot run logic of
## its own (see docs/changelog for BB-032/BB-033). A newly joined client
## asks one specific other connected peer for the terrain it already
## missed, picked with _pick_someone_to_ask() below — any connected peer's
## answer is equally correct, since broadcast_build/broadcast_dismantle
## already keep every connected peer's player_built identical; this is just
## a deterministic way to address the request at exactly one of them,
## answered unconditionally by whoever receives it.

@onready var controller: ConstructionController = get_parent()


## Some other currently-connected peer to ask for a terrain snapshot,
## excluding both ourselves and the relay (peer id 1, which has no game
## scene loaded and would simply never answer). Returns -1 if there is no
## one else to ask (playing alone). Which other peer gets picked doesn't
## matter for correctness — every connected peer's player_built is already
## identical — so the lowest id among them is just a simple, deterministic
## choice, not an "authority" in any stronger sense.
func _pick_someone_to_ask() -> int:
	var others: Array = Array(multiplayer.get_peers()).filter(
		func(id: int) -> bool: return id != 1 and id != multiplayer.get_unique_id())
	return others.min() if not others.is_empty() else -1


## Called once this client knows its own peer id and every peer already in
## the session (see game.gd's _spawn_self_and_known_peers). Asks someone
## already in the session for the terrain already built, so this client's
## map matches everyone else's instead of starting blank. Does nothing when
## playing alone: a lone peer has nothing to catch up on.
func request_snapshot_if_needed() -> void:
	var someone := _pick_someone_to_ask()
	if someone != -1:
		request_terrain_snapshot.rpc_id(someone)


## Answered unconditionally: whoever is asked just replies with what it
## already has. There is no single designated authority to double-check
## against — see the class comment above.
@rpc("any_peer", "reliable")
func request_terrain_snapshot() -> void:
	var sender := multiplayer.get_remote_sender_id()
	var cells: Array[Dictionary] = []
	for cell in controller.player_built:
		cells.append({"cell": cell, "building_id": controller.player_built[cell].id})
	receive_terrain_snapshot.rpc_id(sender, cells)


@rpc("any_peer", "reliable")
func receive_terrain_snapshot(cells: Array[Dictionary]) -> void:
	for entry in cells:
		var building := controller.find_building_by_id(entry["building_id"])
		if building != null:
			controller.apply_build(building, entry["cell"])


## Tells every client, including this one (call_local), to put a building
## down. Called by ConstructionController.try_build only after it has
## already taken the cost out of the local player's own backpack — only the
## builder's own materials are ever spent; everyone else just mirrors the
## resulting tile.
@rpc("any_peer", "call_local", "reliable")
func broadcast_build(building_id: String, cell: Vector2i) -> void:
	var building := controller.find_building_by_id(building_id)
	if building != null:
		controller.apply_build(building, cell)


## Mirror of broadcast_build, for taking something down.
@rpc("any_peer", "call_local", "reliable")
func broadcast_dismantle(cell: Vector2i) -> void:
	controller.apply_dismantle(cell)
