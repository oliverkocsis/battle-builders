extends Node2D

## The main game scene.
##
## Spawns a player avatar under Players for the local client and for every
## other peer connected to the shared multiplayer session (BB-032/BB-033),
## keyed by peer id so every client agrees on which avatar is whose. Solo
## play works the same way: with no multiplayer peer connected, Godot treats
## the game as a single peer with id 1, so exactly one avatar is spawned,
## same as before player synchronization existed.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

@onready var players: Node2D = $Players
@onready var spawn_point: Marker2D = $VillageMap/PlayerSpawn
@onready var construction: ConstructionController = $ConstructionController
@onready var resource_hud: ResourceHUD = $ResourceHUD
@onready var resource_arbiter: ResourceArbiter = $ResourceArbiter

## This client's own avatar, once spawned. Null until then.
var local_player: Player = null


func _ready() -> void:
	MultiplayerRelay.player_joined.connect(_spawn_player)
	MultiplayerRelay.player_left.connect(_remove_player)

	if _is_offline():
		# No relay connection was even attempted (solo play, or any headless
		# test). Our peer id (1) is final already, so spawn straight away.
		_spawn_self_and_known_peers()
	else:
		# A connection attempt is in progress. multiplayer.get_unique_id()
		# only becomes our real assigned id once it succeeds, so wait for
		# that — spawning early would use a stale placeholder id that never
		# gets corrected. If the relay turns out to be unreachable, spawn
		# locally anyway so the game stays playable solo.
		MultiplayerRelay.connected.connect(_spawn_self_and_known_peers)
		MultiplayerRelay.connection_failed.connect(_spawn_self_and_known_peers)


## True when no relay connection was ever attempted. With nothing assigned,
## multiplayer.multiplayer_peer is never actually null — Godot substitutes a
## stub "OfflineMultiplayerPeer" that reports itself as already connected —
## so checking its class is the real way to tell solo play apart from an
## in-progress or completed relay connection.
func _is_offline() -> bool:
	return multiplayer.multiplayer_peer.get_class() == "OfflineMultiplayerPeer"


func _spawn_self_and_known_peers() -> void:
	_spawn_player(multiplayer.get_unique_id())
	for id in multiplayer.get_peers():
		_spawn_player(id)
	construction.terrain_sync.request_snapshot_if_needed()

	resource_arbiter.establish_if_needed()
	for collectable in get_tree().get_nodes_in_group("collectables"):
		collectable.arbiter = resource_arbiter


## Creates the avatar for one peer — ourselves or someone else — and gives
## it authority over its own movement. Every client runs this for every peer
## id it learns about (itself included), so no spawn message needs to cross
## the network: the id alone is enough for everyone to agree on the result.
func _spawn_player(id: int) -> void:
	if players.has_node(str(id)):
		return

	var player: Player = PLAYER_SCENE.instantiate()
	player.name = str(id)
	player.set_multiplayer_authority(id)
	player.global_position = spawn_point.global_position
	players.add_child(player)

	if id == multiplayer.get_unique_id():
		local_player = player
		player.construction = construction
		construction.player = player
		resource_hud.set_player(player)


func _remove_player(id: int) -> void:
	var player: Node = players.get_node_or_null(str(id))
	if player:
		player.queue_free()
	resource_arbiter.reelect_if_current_disconnected(id)
