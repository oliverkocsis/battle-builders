extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const BackpackSave = preload("res://systems/network/backpack_save.gd")
const DuelClient = preload("res://scenes/duel/duel_client.gd")
const COIN_SCENE := preload("res://scenes/adventure/trail_coin.tscn")
const MOTION_INTERVAL := 0.05
const BACKPACK_SAVE_FAILED := "Je rugzak kon niet worden opgeslagen."

@onready var players: Node2D = $Players
@onready var village: Node2D = $VillageMap
@onready var spawn_point: Marker2D = $VillageMap/PlayerSpawn
@onready var construction: ConstructionController = $ConstructionController
@onready var resource_hud: ResourceHUD = $ResourceHUD

@onready var feedback = $TrailFeedback
@onready var slimes: Node2D = $VillageMap/Slimes
@onready var shops: Node2D = $VillageMap/Shops
@onready var hammer_shop = $HammerShop
@onready var touch_controls: TouchControls = $TouchControls

var local_player: Player
var room_snapshot: Dictionary = {}
var backpack: BackpackSave
var _collectables: Dictionary[String, Collectable] = {}
var _epoch := 0
var _coins: Dictionary[String, TrailCoin] = {}
var _motion_elapsed := 0.0
var _crypto := Crypto.new()
var _duel: DuelClient


func _ready() -> void:
	for node in village.get_node("Objects").get_children():
		if node is Collectable:
			_collectables[str(village.get_path_to(node))] = node
	if room_snapshot.is_empty():
		_spawn_player(multiplayer.get_unique_id())
		set_physics_process(false)
		return

	construction.session_game = self
	for cell: Vector2i in room_snapshot.buildings:
		_apply_change({"kind": "build", "key": room_snapshot.buildings[cell], "cell": cell})
	for key: String in room_snapshot.resources:
		_apply_change({"kind": "collect", "key": key, "remaining": room_snapshot.resources[key]})
	for id: int in room_snapshot.players:
		_spawn_at_state(id, room_snapshot.players[id])

	_duel = DuelClient.new()
	add_child(_duel)
	MultiplayerRelay.player_joined.connect(_spawn_at_state)
	MultiplayerRelay.player_left.connect(_remove_player)
	MultiplayerRelay.player_moved.connect(_update_remote_motion)
	MultiplayerRelay.world_changed.connect(_apply_change)
	MultiplayerRelay.action_finished.connect(_finish_action)
	MultiplayerRelay.slimes_changed.connect(_update_slimes)
	MultiplayerRelay.adventure_changed.connect(_update_adventure)
	hammer_shop.requested.connect(_shop_request)
	_update_slimes(room_snapshot.get("slimes", {}), true)
	resource_hud.set_hearts(room_snapshot.get("health", local_player.max_hearts), local_player.max_hearts)
	_update_progress(room_snapshot.get("progress", {}))
	if not backpack.pending.is_empty():
		var receipt: Dictionary = room_snapshot.receipt
		if receipt.get("id") == backpack.pending.id:
			_finish_action(receipt)
		else:
			var saved := backpack.settle({})
			construction.action_refused.emit("De laatste actie is niet voltooid." if saved else BACKPACK_SAVE_FAILED)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(local_player):
		return
	_motion_elapsed += delta
	if _duel.id != 0:
		_duel.control()
		if _motion_elapsed >= 0.032:
			_motion_elapsed = 0.0
			_duel.send_input()
		return
	_duel.nearby()
	if _motion_elapsed < MOTION_INTERVAL or local_player.in_shop:
		return
	_motion_elapsed = 0.0
	MultiplayerRelay.submit_motion.rpc_id(1, local_player.global_position, local_player.velocity, local_player.facing, _epoch)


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
		player.game = self
		player.construction = construction
		construction.player = player
	players.add_child(player)
	if player == local_player:
		resource_hud.set_player(player)
	return player


func _spawn_at_state(id: int, state: Array) -> void:
	var player := _spawn_player(id)
	if state.size() > 3:
		player.apply_appearance(state[3])
	_update_remote_motion(id, state)


func _update_remote_motion(id: int, state: Array) -> void:
	var player := players.get_node_or_null(str(id)) as Player
	if player != null and not (player.in_duel and player == local_player):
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


func update_aim() -> void:
	var player := local_player
	var candidates: Array[ActionTarget] = []
	for body in player.interaction_area.get_overlapping_bodies():
		var resource := body as Collectable
		if resource != null and resource.quantity > 0 and not resource.is_queued_for_deletion():
			candidates.append(ActionTarget.collectable(resource, str(village.get_path_to(resource)),
				player.interaction_range))
	var cell := construction.get_cell_in_front_of_player()
	if construction.player_built.has(cell):
		candidates.append(ActionTarget.block(construction, cell, player.construction_range))
	if not room_snapshot.is_empty():
		# On an exact tie (for example a slime returning on an uncollected
		# reward), pick up the coin rather than starting another encounter.
		for key in _coins:
			var coin := _coins[key]
			if coin.visible:
				candidates.append(ActionTarget.new("coin", key, coin.global_position,
					player.interaction_range, "Pak %d munten" % coin.amount))
		for slime: TrailSlime in slimes.get_children():
			if slime.active():
				candidates.append(ActionTarget.new("slime", str(slime.name), slime.global_position,
					player.hammer_reach, "Jaag slime weg"))
		for shop: TrailShop in shops.get_children():
			var door := shop.doorway(player.global_position)
			if door != null:
				candidates.append(door)
		for friend: Player in players.get_children():
			if friend != player:
				candidates.append(ActionTarget.new("friend", str(friend.name), friend.global_position,
					player.hammer_reach, "Bonk vriend"))
	var target: ActionTarget
	if not construction.is_choosing:
		target = ActionTarget.closest(candidates, get_world_2d(), player.global_position,
			player.facing, construction.construction_layer)
	player.aimed_action = target
	feedback.target = target
	resource_hud.set_aim(target.label if target != null else "")
	player.highlight_collectable(_collectables.get(target.key) if target != null and target.kind == "collect" else null)


func use_action(target: ActionTarget) -> void:
	if target == null or not target.can_reach(get_world_2d(), local_player.global_position,
			local_player.facing, construction.construction_layer):
		return
	match target.kind:
		"dismantle":
			construction.try_dismantle(target.wall_cell)
		"collect":
			var resource := _collectables.get(target.key) as Collectable
			if is_instance_valid(resource) and resource.quantity > 0:
				local_player.collect(resource)
		_:
			MultiplayerRelay.submit_aimed.rpc_id(1, target.kind, Vector2i.ZERO, target.key, "", _action_pose())


func _action_pose() -> Array:
	return [local_player.global_position, local_player.velocity, local_player.facing, _epoch]


func _update_slimes(states: Dictionary, snap: bool = false) -> void:
	for key: String in states:
		var slime := slimes.get_node_or_null(key) as TrailSlime
		if slime != null:
			slime.apply_network_state(states[key], snap)


func _update_adventure(update: Dictionary) -> void:
	if String(update.kind).begins_with("duel_"):
		_duel.update(update)
		return
	match update.kind:
		"health":
			resource_hud.set_hearts(update.hearts, local_player.max_hearts)
			resource_hud.show_message("Terug in het dorp!" if update.has("respawn") else "Au! −%d hartje" % update.damage)
			if update.has("respawn"):
				_epoch = update.epoch
				_update_remote_motion(multiplayer.get_unique_id(), update.respawn)
				local_player.camera.reset_smoothing()
		"effect":
			if not local_player.in_shop and not local_player.in_duel:
				feedback.play(update.effect, update.point, update.direction, update.tint)
		"shop_enter":
			_epoch = update.epoch
			_set_shopping(true)
			hammer_shop.show_shop(update.name, update.progress)
		"shop_exit":
			_epoch = update.epoch
			_update_remote_motion(multiplayer.get_unique_id(), update.state)
			local_player.camera.reset_smoothing()
			_set_shopping(false)
			hammer_shop.hide()
		"progress":
			_update_progress(update.progress)
			if local_player.in_shop:
				hammer_shop.refresh(update.progress, update.message)
			elif not update.message.is_empty():
				resource_hud.show_message(update.message)
			if not update.sound.is_empty():
				feedback.play_sound(update.sound, local_player.global_position)


func _update_progress(progress: Dictionary) -> void:
	resource_hud.set_coins(progress.get("coins", 0))
	resource_hud.set_hammer(progress.get("equipped", "wood"))
	var pickups: Dictionary = progress.get("pickups", {})
	for key in _coins.keys():
		if not pickups.has(key):
			_coins[key].queue_free()
			_coins.erase(key)
	for key: String in pickups:
		if _coins.has(key):
			continue
		var reward: Dictionary = pickups[key]
		var coin := COIN_SCENE.instantiate() as TrailCoin
		coin.configure(reward.point, reward.amount, reward.delay)
		add_child(coin)
		_coins[key] = coin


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
	if kind == "build":
		MultiplayerRelay.submit_action.rpc_id(1, kind, cell, key, receipt_id)
	else:
		MultiplayerRelay.submit_aimed.rpc_id(1, kind, cell, key, receipt_id, _action_pose())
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


func _set_shopping(inside: bool) -> void:
	local_player.in_shop = inside
	local_player.visible = not inside
	local_player.velocity = Vector2.ZERO
	local_player.collision_layer = 0 if inside else 1
	local_player.aimed_action = null
	local_player.highlight_collectable(null)
	feedback.target = null
	resource_hud.set_aim("")
	construction.close_chooser()
	touch_controls.suppress(inside)
	$KeyHelp.visible = not inside and not touch_controls.is_showing()


func _shop_request(kind: String, key: String) -> void:
	MultiplayerRelay.submit_shop.rpc_id(1, kind, key, _epoch)
