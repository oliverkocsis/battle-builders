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

## Retried for a few seconds right after joining — see _retry_terrain_catch_up().
var _terrain_catch_up_attempts_left: int = 0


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

	for collectable in get_tree().get_nodes_in_group("collectables"):
		collectable.arbiter = resource_arbiter

	# A fresh connection's own view of multiplayer.get_peers() can briefly
	# lag behind reality over a real network — unlike the instant local
	# connections every automated test uses, confirmed live on
	# battlebuilders.nl (see docs/changelog for BB-034/BB-035/BB-041): a
	# client's very first terrain-snapshot request can arrive before the
	# peer it asks has built anything yet, or before this client even
	# recognizes anyone else to ask at all, and a request that lands too
	# early gets a validly-empty-at-that-moment answer with no second
	# chance. request_snapshot_if_needed() is safe to repeat (whatever
	# comes back just gets re-applied), so retry it a few times.
	_terrain_catch_up_attempts_left = 5
	_retry_terrain_catch_up()

	if _is_offline():
		resource_arbiter.establish_if_needed()
	else:
		# The decision-maker election cannot retry its way out of the same
		# race the way the terrain snapshot above can: once establish_if_needed()
		# concludes "nobody else is here yet" and elects this client itself,
		# has_decision_maker() being true makes every later call a no-op —
		# there is no going back to re-elect. Giving peer discovery a moment
		# before the one attempt that matters closes that window in
		# practice; solo play (checked above) has no such race to wait out,
		# so it still elects itself immediately.
		get_tree().create_timer(1.5).timeout.connect(resource_arbiter.establish_if_needed)


func _retry_terrain_catch_up() -> void:
	construction.terrain_sync.request_snapshot_if_needed()
	_terrain_catch_up_attempts_left -= 1
	if _terrain_catch_up_attempts_left > 0:
		get_tree().create_timer(1.0).timeout.connect(_retry_terrain_catch_up)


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
