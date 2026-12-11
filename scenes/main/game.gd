extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const BackpackSave = preload("res://systems/network/backpack_save.gd")
const MOTION_INTERVAL := 0.05
const BACKPACK_SAVE_FAILED := "Je rugzak kon niet worden opgeslagen."

@onready var players: Node2D = $Players
@onready var village: Node2D = $VillageMap
@onready var spawn_point: Marker2D = $VillageMap/PlayerSpawn
@onready var construction: ConstructionController = $ConstructionController
@onready var resource_hud: ResourceHUD = $ResourceHUD

var local_player: Player
var room_snapshot: Dictionary = {}
var backpack: BackpackSave
var _collectables: Dictionary[String, Collectable] = {}
var _motion_elapsed := 0.0
var _crypto := Crypto.new()


func _ready() -> void:
	if room_snapshot.is_empty():
		_spawn_player(multiplayer.get_unique_id())
		set_physics_process(false)
		return

	construction.session_game = self
	for node in get_tree().get_nodes_in_group("collectables"):
		if village.is_ancestor_of(node):
			_collectables[str(village.get_path_to(node))] = node
	for cell: Vector2i in room_snapshot.buildings:
		_apply_change({"kind": "build", "key": room_snapshot.buildings[cell], "cell": cell})
	for key: String in room_snapshot.resources:
		_apply_change({"kind": "collect", "key": key, "remaining": room_snapshot.resources[key]})
	for id: int in room_snapshot.players:
		_spawn_at_state(id, room_snapshot.players[id])

	MultiplayerRelay.player_joined.connect(_spawn_at_state)
	MultiplayerRelay.player_left.connect(_remove_player)
	MultiplayerRelay.player_moved.connect(_update_remote_motion)
	MultiplayerRelay.world_changed.connect(_apply_change)
	MultiplayerRelay.action_finished.connect(_finish_action)
	if not backpack.pending.is_empty():
		var receipt: Dictionary = room_snapshot.receipt
		if receipt.get("id") == backpack.pending.id:
			_finish_action(receipt)
		else:
			var saved := backpack.settle({})
			construction.action_refused.emit("De laatste actie is niet voltooid." if saved else BACKPACK_SAVE_FAILED)


func _physics_process(delta: float) -> void:
	_motion_elapsed += delta
	if _motion_elapsed < MOTION_INTERVAL or not is_instance_valid(local_player):
		return
	_motion_elapsed = 0.0
	MultiplayerRelay.submit_motion.rpc_id(1, local_player.global_position, local_player.velocity, local_player.facing)


func _spawn_player(id: int) -> Player:
	var existing := players.get_node_or_null(str(id)) as Player
	if existing != null:
		return existing
	var player := PLAYER_SCENE.instantiate() as Player
	player.name = str(id)
	player.set_multiplayer_authority(id)
	player.position = players.to_local(spawn_point.global_position)
	if id == multiplayer.get_unique_id():
		local_player = player
		if backpack != null:
			player.inventory = backpack.inventory
		player.construction = construction
		construction.player = player
	players.add_child(player)
	if player == local_player:
		resource_hud.set_player(player)
	return player


func _spawn_at_state(id: int, state: Array) -> void:
	_spawn_player(id)
	_update_remote_motion(id, state)


func _update_remote_motion(id: int, state: Array) -> void:
	var player := players.get_node_or_null(str(id)) as Player
	if player != null:
		player.global_position = state[0]
		player.velocity = state[1]
		player.facing = state[2]


func _remove_player(id: int) -> void:
	var player := players.get_node_or_null(str(id))
	if player != null:
		players.remove_child(player)
		player.queue_free()


func request_construction(kind: String, building: BuildingDefinition, cell: Vector2i) -> bool:
	var amount := -building.cost_amount if kind == "build" else building.cost_amount
	return _request_action(kind, cell, building.id, building.cost_material, amount)


func request_collection(target: Collectable) -> void:
	if not local_player.inventory.can_fit(target.resource_type, mini(target.quantity, target.amount_per_collect)):
		local_player.inventory_full.emit(target.resource_type)
		return
	_request_action("collect", Vector2i.ZERO, str(village.get_path_to(target)), target.resource_type, 0)


func _request_action(kind: String, cell: Vector2i, key: String, material: ResourceType, amount: int) -> bool:
	if not backpack.pending.is_empty():
		return false
	var receipt_id := _crypto.generate_random_bytes(16).hex_encode()
	if not backpack.begin_action(kind, material, amount, receipt_id):
		construction.action_refused.emit(BACKPACK_SAVE_FAILED)
		return false
	MultiplayerRelay.submit_action.rpc_id(1, kind, cell, key, receipt_id)
	return true


func _finish_action(result: Dictionary) -> void:
	var action := backpack.pending
	if action.is_empty() or action.id != result.get("id"):
		return
	var saved := backpack.settle(result)
	if not saved:
		construction.action_refused.emit(BACKPACK_SAVE_FAILED)
	elif not result.ok:
		construction.action_refused.emit("Dit kon niet. Probeer opnieuw.")
	elif action.kind == "collect":
		local_player.collected.emit(BackpackSave.MATERIALS[action.material], result.amount)


func _apply_change(change: Dictionary) -> void:
	match change.kind:
		"build":
			var building := construction.find_building_by_id(change.key)
			if building != null:
				construction.apply_build(building, change.cell)
		"dismantle":
			if construction.player_built.has(change.cell):
				construction.apply_dismantle(change.cell)
		"collect":
			var target := _collectables.get(change.key) as Collectable
			if target != null:
				target.apply_quantity(change.remaining)
				if change.remaining <= 0:
					_collectables.erase(change.key)
