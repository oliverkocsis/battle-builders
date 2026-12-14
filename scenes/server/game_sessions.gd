extends Node

const Progress := preload("res://scenes/server/trail_progress.gd")
const Duel := preload("res://scenes/server/trap_duel.gd")
const WORLD := preload("res://scenes/server/game_world.gd")
const Appearance := preload("res://systems/network/player_appearance.gd")
const CAPACITY := 4
const RETENTION_SECONDS := 30 * 24 * 60 * 60
const SAVE_INTERVAL := 60.0
const FAILED_ATTEMPTS := 8
const GLOBAL_FAILED_ATTEMPTS := 180
const FAILURE_WINDOW := 60_000
const SAVE_VERSION := 1
const MAX_RECENT_RECEIPTS := 128

var relay: Node
var save_directory := "user://worlds"
var _worlds: Dictionary[String, Dictionary] = {}
var _invites: Dictionary[String, String] = {}
var _membership: Dictionary[int, String] = {}
var _appearances: Dictionary[int, Dictionary] = {}
var _tickets: Dictionary[int, String] = {}
var _failed_joins: Dictionary[int, Array] = {}
var _global_failures: Array[int] = []
var _last_action: Dictionary[int, int] = {}
var _slime_frame := 0.0
var _duel_frame := 0.0
var _duel_sequence := 0
var _crypto := Crypto.new()


func start() -> Error:
	var error := DirAccess.make_dir_recursive_absolute(save_directory)
	if error != OK:
		return error
	for filename in DirAccess.get_files_at(save_directory):
		if not filename.ends_with(".world"):
			continue
		var file := FileAccess.open(save_directory.path_join(filename), FileAccess.READ)
		if file == null:
			return FileAccess.get_open_error()
		var saved: Variant = file.get_var()
		if not saved is Dictionary or saved.get("version") != SAVE_VERSION:
			push_warning("Ignoring unreadable world save: %s" % filename)
			continue
		var code := filename.get_basename()
		if not relay.valid_code(code) or not saved.get("invite") is String or not saved.get("expires") is int or not saved.get("buildings") is Dictionary or not saved.get("resources") is Dictionary:
			push_warning("Ignoring invalid world save: %s" % filename)
			continue
		saved.players = {}
		saved.receipts = saved.get("receipts", {})
		saved.progress = saved.get("progress", {})
		_worlds[code] = saved
		_invites[saved.invite] = code

	_maintain_worlds()
	var timer := Timer.new()
	timer.wait_time = SAVE_INTERVAL
	timer.timeout.connect(_maintain_worlds)
	add_child(timer)
	timer.start()
	multiplayer.peer_disconnected.connect(_disconnect_player)
	return OK


func admit(peer_id: int, kind: String, invitation: String, ticket: String,
		appearance: Dictionary) -> void:
	if _membership.has(peer_id):
		return
	var code := ""
	if kind == "check":
		if not _join_throttled(peer_id) and invitation.length() == 32:
			code = _invites.get(invitation, "")
			_expire_if_idle(code)
		var available := _worlds.has(code) and _invites.has(invitation)
		if not available and not _join_throttled(peer_id):
			_record_failure(peer_id)
		relay.receive_availability.rpc_id(peer_id, available)
		return
	if kind == "create":
		code = _new_code()
		var invite := _crypto.generate_random_bytes(16).hex_encode()
		var world := {
			"version": SAVE_VERSION,
			"invite": invite,
			"expires": _expires_at(),
			"buildings": {},
			"resources": {},
			"receipts": {},
			"progress": {},
			"players": {},
		}
		if not _save(code, world):
			relay.receive_refusal.rpc_id(peer_id, "De wereld kon niet worden opgeslagen. Probeer opnieuw.")
			return
		_worlds[code] = world
		_invites[invite] = code
	else:
		if _join_throttled(peer_id):
			relay.receive_refusal.rpc_id(peer_id, "Te veel pogingen. Wacht even en probeer opnieuw.")
			return
		if kind == "code" and invitation.length() <= 16:
			code = relay.normalize_code(invitation)
		elif kind == "invite" and invitation.length() == 32:
			code = _invites.get(invitation, "")
		_expire_if_idle(code)
		if not _worlds.has(code) or (_worlds[code].players.is_empty() and _worlds[code].expires <= int(Time.get_unix_time_from_system())):
			_record_failure(peer_id)
			relay.receive_refusal.rpc_id(peer_id, "Deze uitnodiging is ongeldig of verlopen.")
			return

	var world := _worlds[code]
	if ticket.length() != 32:
		ticket = _crypto.generate_random_bytes(16).hex_encode()
	_replace_previous_connection(world, ticket)
	if world.players.size() >= CAPACITY:
		relay.receive_refusal.rpc_id(peer_id, "Dit spel is vol.")
		return
	if not world.has("scene"):
		var scene := WORLD.new()
		scene.world_2d = World2D.new()
		scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(scene)
		scene.restore(world)
		world.scene = scene
		scene.encounters.player_hurt.connect(_hurt_player.bind(code))
		scene.encounters.effect.connect(_broadcast_effect.bind(code))

	_membership[peer_id] = code
	_tickets[peer_id] = ticket
	_appearances[peer_id] = _resolve_appearance(world.players, appearance)
	var state := [world.scene.spawn, Vector2.ZERO, Vector2.DOWN]
	var join_state := _with_appearance(peer_id, state)
	for other: int in _connected_members(world):
		relay.receive_join.rpc_id(other, peer_id, join_state)
	world.players[peer_id] = state
	world.scene.health[peer_id] = world.scene.max_hearts
	world.scene.epochs[peer_id] = 0
	world.expires = _expires_at()

	var roster := {}
	var visible: Dictionary = world.scene.visible_players(world.players)
	for member: int in visible:
		roster[member] = _with_appearance(member, visible[member])
	relay.receive_world.rpc_id(peer_id, {
		"code": code,
		"invite": world.invite,
		"buildings": world.buildings,
		"resources": world.resources,
		"players": roster,
		"slimes": world.scene.encounters.snapshot(),
		"duel_gates": world.scene.duel_gates(),
		"health": world.scene.max_hearts,
		"progress": Progress.view(world.progress, ticket),
		"receipt": world.receipts.get(ticket, {}),
	})


func _resolve_appearance(players: Dictionary, requested: Dictionary) -> Dictionary:
	var nickname := Appearance.usable_nickname(requested.get("nickname"))
	var folded := nickname.to_lower()
	var occupied: Array[int] = []
	var duplicate := false
	for member: int in players:
		var appearance := _appearances[member]
		occupied.append(appearance.slot)
		duplicate = duplicate or appearance.folded == folded
	var slot := 1
	while slot in occupied:
		slot += 1
	var label := nickname
	if nickname.is_empty():
		label = "Speler #%d" % slot
	elif duplicate:
		label = "%s · %d" % [nickname, slot]
	return {
		"slot": slot,
		"folded": folded,
		"label": label,
		"shirt": Appearance.usable_shirt(requested.get("shirt")),
	}


func _with_appearance(peer_id: int, state: Array) -> Array:
	var appearance := _appearances[peer_id]
	return state + [{"label": appearance.label, "shirt": appearance.shirt}]


func move_player(peer_id: int, position: Vector2, velocity: Vector2, facing: Vector2, epoch: int) -> void:
	if not _membership.has(peer_id) or not position.is_finite() or not velocity.is_finite() or not facing.is_finite():
		return
	var world := _worlds[_membership[peer_id]]
	if not world.scene.in_adventure(peer_id) or not world.scene.bounds.has_point(position) \
			or world.scene.epochs[peer_id] != epoch:
		return
	var state := [position, velocity.limit_length(300.0), facing.limit_length()]
	world.players[peer_id] = state
	for other: int in _connected_members(world):
		if other != peer_id:
			relay.receive_motion.rpc_id(other, peer_id, state)


func apply_action(peer_id: int, kind: String, cell: Vector2i, key: String, receipt_id: String,
		aimed: bool = false) -> void:
	if not _membership.has(peer_id):
		return
	var code := _membership[peer_id]
	var world := _worlds[code]
	if not world.scene.in_adventure(peer_id) or (not aimed and kind != "build"):
		relay.receive_action.rpc_id(peer_id, {"id": receipt_id, "ok": false})
		return
	var ticket := _tickets[peer_id]
	var prior: Dictionary = world.receipts.get(ticket, {})
	if prior.get("id") == receipt_id:
		relay.receive_action.rpc_id(peer_id, prior)
		return

	var now := Time.get_ticks_msec()
	if now - _last_action.get(peer_id, -1000) < 70 or key.length() > 160 or receipt_id.length() != 32:
		relay.receive_action.rpc_id(peer_id, {"id": receipt_id, "ok": false})
		return
	_last_action[peer_id] = now
	var transaction := {"ticket": ticket, "id": receipt_id}
	var change := _commit_action(code, world, world.players[peer_id][0], kind, cell, key, transaction)
	var result := {"id": receipt_id, "ok": not change.is_empty(), "amount": change.get("amount", 0)}
	if result.ok:
		change.erase("amount")
		for member: int in _connected_members(world):
			relay.receive_change.rpc_id(member, change)
	relay.receive_action.rpc_id(peer_id, result)


func _commit_action(code: String, world: Dictionary, position: Vector2, kind: String, cell: Vector2i, key: String, transaction: Dictionary) -> Dictionary:
	var scene = world.scene
	var construction: ConstructionController = scene.construction
	var change := {}
	var saved := _save_data(world)
	if kind == "collect":
		var resource := scene.resources.get(key) as Collectable
		if not scene.can_collect(resource, position):
			return {}
		var amount := mini(resource.quantity, resource.amount_per_collect)
		saved.resources = world.resources.duplicate()
		saved.resources[key] = resource.quantity - amount
		change = {"kind": kind, "key": key, "remaining": saved.resources[key], "amount": amount}
	elif kind in ["build", "dismantle"]:
		if position.distance_to(construction.cell_to_world(cell)) > scene.construction_range:
			return {}
		saved.buildings = world.buildings.duplicate()
		if kind == "build":
			var building := construction.find_building_by_id(key)
			if not scene.can_build(building, cell, scene.visible_players(world.players)):
				return {}
			saved.buildings[cell] = key
		elif not saved.buildings.erase(cell):
			return {}
		change = {"kind": kind, "cell": cell, "key": key}
	else:
		return {}

	saved.expires = _expires_at()
	saved.receipts = world.receipts.duplicate()
	saved.receipts.erase(transaction.ticket)
	saved.receipts[transaction.ticket] = {
		"id": transaction.id,
		"ok": true,
		"amount": change.get("amount", 0),
	}
	if saved.receipts.size() > MAX_RECENT_RECEIPTS:
		saved.receipts.erase(saved.receipts.keys()[0])
	if not _save(code, saved):
		return {}
	world.merge(saved, true)
	match kind:
		"build": construction.apply_build(construction.find_building_by_id(key), cell)
		"dismantle": construction.apply_dismantle(cell)
		"collect": scene.apply_resource(key, change.remaining)
	return change


func _disconnect_player(peer_id: int) -> void:
	_failed_joins.erase(peer_id)
	_last_action.erase(peer_id)
	_tickets.erase(peer_id)
	_appearances.erase(peer_id)
	if not _membership.has(peer_id):
		return
	var code := _membership[peer_id]
	_membership.erase(peer_id)
	var world := _worlds[code]
	world.players.erase(peer_id)
	var was_visible: bool = world.scene.in_adventure(peer_id)
	_clear_challenges(world, peer_id)
	var duel: Duel = world.scene.duelists.get(peer_id)
	if duel != null:
		_end_duel(code, duel, "cancelled", 0)
	world.scene.shoppers.erase(peer_id)
	world.scene.health.erase(peer_id)
	world.scene.epochs.erase(peer_id)
	world.scene.next_swing.erase(peer_id)
	if was_visible:
		for member: int in _connected_members(world):
			relay.receive_leave.rpc_id(member, peer_id)
	if world.players.is_empty():
		world.expires = _expires_at()
		_save(code, world)
		world.scene.queue_free()
		world.erase("scene")


func _replace_previous_connection(world: Dictionary, ticket: String) -> void:
	for peer_id: int in world.players.keys():
		if _tickets.get(peer_id) == ticket:
			multiplayer.multiplayer_peer.disconnect_peer(peer_id, true)
			_disconnect_player(peer_id)
			return


func _connected_members(world: Dictionary) -> Array[int]:
	var members: Array[int] = []
	var transport := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	for member: int in world.players:
		var socket := transport.get_peer(member)
		if socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			members.append(member)
	return members


func _new_code() -> String:
	var alphabet: String = relay.CODE_ALPHABET
	var threshold := 256 - 256 % alphabet.length()
	while true:
		var code := ""
		while code.length() < 6:
			for value in _crypto.generate_random_bytes(8):
				if value < threshold:
					code += alphabet.substr(value % alphabet.length(), 1)
					if code.length() == 6:
						break
		if not _worlds.has(code):
			return code
	return ""


func _join_throttled(peer_id: int) -> bool:
	var cutoff := Time.get_ticks_msec() - FAILURE_WINDOW
	while not _global_failures.is_empty() and _global_failures.front() <= cutoff:
		_global_failures.pop_front()
	var failures: Array = _failed_joins.get(peer_id, [])
	while not failures.is_empty() and failures.front() <= cutoff:
		failures.pop_front()
	return failures.size() >= FAILED_ATTEMPTS or _global_failures.size() >= GLOBAL_FAILED_ATTEMPTS


func _record_failure(peer_id: int) -> void:
	var failures: Array = _failed_joins.get_or_add(peer_id, [])
	var now := Time.get_ticks_msec()
	failures.append(now)
	_global_failures.append(now)


func _expires_at() -> int:
	return int(Time.get_unix_time_from_system()) + RETENTION_SECONDS


func _maintain_worlds() -> void:
	for code: String in _worlds.keys():
		var world := _worlds[code]
		if world.players.is_empty():
			_expire_if_idle(code)
		else:
			# Preserve the inactivity window after a server crash with active players.
			world.expires = _expires_at()
			_save(code, world)


func _expire_if_idle(code: String) -> void:
	if not _worlds.has(code):
		return
	var world := _worlds[code]
	if not world.players.is_empty() or world.expires > int(Time.get_unix_time_from_system()):
		return
	var path := save_directory.path_join(code + ".world")
	if DirAccess.remove_absolute(path) != OK and FileAccess.file_exists(path):
		push_error("Could not remove expired world: %s" % path)
		# Keep the world unavailable and retry cleanup on the next maintenance pass.
		_invites.erase(world.invite)
		return
	_invites.erase(world.invite)
	_worlds.erase(code)


func _save_data(world: Dictionary) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"invite": world.invite,
		"expires": world.expires,
		"buildings": world.buildings,
		"resources": world.resources,
		"receipts": world.receipts,
		"progress": world.progress,
	}


func _save(code: String, world: Dictionary) -> bool:
	var path := save_directory.path_join(code + ".world")
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file != null:
		file.store_var(_save_data(world))
		file.flush()
		var error := file.get_error()
		file.close()
		if error == OK and DirAccess.rename_absolute(temporary, path) == OK:
			return true
	push_error("Could not save world: %s" % path)
	return false


func _physics_process(delta: float) -> void:
	_slime_frame += delta
	_duel_frame += delta
	var broadcast_duels := _duel_frame >= 0.032
	if broadcast_duels:
		_duel_frame = 0.0
	var broadcast := _slime_frame >= 0.075
	if broadcast:
		_slime_frame = 0.0
	for code: String in _worlds:
		var world := _worlds[code]
		if not world.has("scene"):
			continue
		_tick_duels(code, world, delta, broadcast_duels)
		world.scene.encounters.tick(delta, world.scene.visible_players(world.players), _tickets)
		if broadcast:
			var states: Dictionary = world.scene.encounters.snapshot()
			for member in _connected_members(world):
				relay.receive_slimes.rpc_id(member, states)


func aimed_action(peer: int, kind: String, cell: Vector2i, key: String, receipt: String, pose: Array) -> void:
	if not _membership.has(peer):
		return
	var code := _membership[peer]
	var world := _worlds[code]
	var scene = world.scene
	if kind in ["collect", "dismantle"]:
		var prior: Dictionary = world.receipts.get(_tickets[peer], {})
		if prior.get("id") == receipt:
			relay.receive_action.rpc_id(peer, prior)
			return
	if not scene.in_adventure(peer) or key.length() > 160 or pose.size() != 4 \
			or not pose[0] is Vector2 or not pose[1] is Vector2 or not pose[2] is Vector2 \
			or not pose[3] is int or scene.epochs[peer] != pose[3] \
			or not pose[0].is_finite() or not pose[1].is_finite() or not pose[2].is_finite() \
			or not scene.bounds.has_point(pose[0]):
		if not receipt.is_empty():
			relay.receive_action.rpc_id(peer, {"id": receipt, "ok": false})
		return
	move_player(peer, pose[0], pose[1], pose[2], pose[3])
	var state: Array = world.players[peer]
	var candidate: ActionTarget
	if kind == "coin":
		var pickup: Dictionary = Progress.copy_for(world.progress, _tickets[peer]).pickups.get(key, {})
		if not pickup.is_empty() and pickup.ready_at <= Progress.now_ms():
			candidate = ActionTarget.new(kind, key, pickup.point, scene.interaction_range)
	else:
		candidate = scene.target_for(kind, cell, key, scene.visible_players(world.players), state[0])
	if candidate == null or not candidate.can_reach(scene.world_2d, state[0], state[2],
			scene.construction.construction_layer):
		if not receipt.is_empty():
			relay.receive_action.rpc_id(peer, {"id": receipt, "ok": false})
		return
	match kind:
		"collect", "dismantle":
			apply_action(peer, kind, cell, key, receipt, true)
		"slime", "friend":
			_swing(peer, code, candidate, state)
		"coin":
			_collect_coin(peer, code, key)
		"shop":
			_enter_shop(peer, world, scene.shops[key])


func _swing(peer: int, code: String, target: ActionTarget, state: Array) -> void:
	var scene = _worlds[code].scene
	var now := Time.get_ticks_msec()
	if (target.kind == "friend" and target.key.to_int() == peer) or now < scene.next_swing.get(peer, 0):
		return
	scene.next_swing[peer] = now + int(scene.swing_cooldown * 1000)
	var equipped: String = _worlds[code].progress.get(_tickets[peer], {}).get("equipped", "wood")
	var hammer := _find_hammer(equipped)
	if target.kind == "slime":
		var slime: TrailSlime = scene.encounters.slimes[target.key]
		if slime.hearts <= hammer.damage and not _prepare_reward(code, slime, _tickets[peer]):
			_private_progress(peer, "Opslaan lukt niet. Probeer opnieuw.")
			return
		scene.encounters.hit(slime, _tickets[peer], hammer.damage)
	else:
		_broadcast_effect("bonk", target.point, Vector2.ZERO, code)
	_broadcast_effect("swing", state[0], Vector2(state[2]).normalized(), code, hammer.head_color)


func _prepare_reward(code: String, slime: TrailSlime, final_hitter: String) -> bool:
	var world := _worlds[code]
	var encounter := _crypto.generate_random_bytes(16).hex_encode()
	var winners := slime.hitters.duplicate()
	winners[final_hitter] = true
	var saved := _save_data(world)
	saved.progress = world.progress.duplicate()
	var ready := Progress.now_ms() + int(slime.exit_seconds * 540.0)
	for ticket: String in winners:
		var record := Progress.copy_for(world.progress, ticket)
		record.pickups[encounter] = {"point": slime.global_position, "amount": slime.reward_coins, "ready_at": ready}
		saved.progress[ticket] = record
	if not _save(code, saved):
		return false
	world.progress = saved.progress
	for peer in _connected_members(world):
		if winners.has(_tickets[peer]):
			_private_progress(peer)
	return true


func _collect_coin(peer: int, code: String, key: String) -> void:
	var world := _worlds[code]
	var ticket := _tickets[peer]
	var record := Progress.copy_for(world.progress, ticket)
	var pickup: Dictionary = record.pickups[key]
	record.pickups.erase(key)
	record.coins += pickup.amount
	if _save_progress(code, ticket, record):
		_private_progress(peer, "+%d munten" % pickup.amount, "coin")
	else:
		_private_progress(peer, "Opslaan lukt niet. Probeer opnieuw.")


func _save_progress(code: String, ticket: String, record: Dictionary) -> bool:
	var world := _worlds[code]
	var saved := _save_data(world)
	saved.progress = world.progress.duplicate()
	saved.progress[ticket] = record
	if not _save(code, saved):
		return false
	world.progress = saved.progress
	return true


func _private_progress(peer: int, message: String = "", sound: String = "") -> void:
	var world := _worlds[_membership[peer]]
	relay.receive_adventure.rpc_id(peer, {
		"kind": "progress", "progress": Progress.view(world.progress, _tickets[peer]),
		"message": message, "sound": sound,
	})


func _broadcast_effect(kind: String, point: Vector2, direction: Vector2, code: String,
		tint: Color = Color.WHITE) -> void:
	for member in _connected_members(_worlds[code]):
		relay.receive_adventure.rpc_id(member, {
			"kind": "effect", "effect": kind, "point": point, "direction": direction, "tint": tint,
		})


func _hurt_player(peer: int, damage: int, code: String) -> void:
	var world := _worlds[code]
	var scene = world.scene
	scene.health[peer] -= damage
	var update := {"kind": "health", "hearts": scene.health[peer], "damage": damage}
	if scene.health[peer] <= 0:
		scene.health[peer] = scene.max_hearts
		scene.epochs[peer] += 1
		var state := [scene.spawn, Vector2.ZERO, Vector2.DOWN]
		world.players[peer] = state
		update.merge({"hearts": scene.max_hearts, "respawn": state, "epoch": scene.epochs[peer]}, true)
	relay.receive_adventure.rpc_id(peer, update)


func _enter_shop(peer: int, world: Dictionary, shop: TrailShop) -> void:
	_clear_challenges(world, peer)
	var scene = world.scene
	scene.shoppers[peer] = shop
	scene.epochs[peer] += 1
	for member in _connected_members(world):
		if member != peer:
			relay.receive_leave.rpc_id(member, peer)
	relay.receive_adventure.rpc_id(peer, {
		"kind": "shop_enter", "name": shop.shop_name, "epoch": scene.epochs[peer],
		"progress": Progress.view(world.progress, _tickets[peer]),
	})


func shop_action(peer: int, kind: String, key: String, epoch: int) -> void:
	if not _membership.has(peer):
		return
	var code := _membership[peer]
	var world := _worlds[code]
	var scene = world.scene
	var shop := scene.shoppers.get(peer) as TrailShop
	if shop == null or scene.epochs[peer] != epoch:
		return
	if kind == "leave":
		_leave_shop(peer, world, shop)
		return

	var ticket := _tickets[peer]
	var record := Progress.copy_for(world.progress, ticket)
	var hammer := _find_hammer(key)
	var message := _update_hammer(record, hammer, kind)
	if not message.is_empty():
		_private_progress(peer, message)
	elif _save_progress(code, ticket, record):
		_private_progress(peer, "%s in gebruik." % hammer.display_name, "coin" if kind == "buy" else "")
	else:
		_private_progress(peer, "Opslaan lukt niet. Probeer opnieuw.")


func _leave_shop(peer: int, world: Dictionary, shop: TrailShop) -> void:
	var scene = world.scene
	var point: Variant = scene.free_exit(shop, scene.visible_players(world.players))
	if point == null:
		_private_progress(peer, "De uitgang is bezet. Probeer zo nog eens.")
		return
	var state := [point, Vector2.ZERO, Vector2.DOWN]
	scene.shoppers.erase(peer)
	scene.epochs[peer] += 1
	world.players[peer] = state
	for member in _connected_members(world):
		if member != peer:
			relay.receive_join.rpc_id(member, peer, _with_appearance(peer, state))
	relay.receive_adventure.rpc_id(peer, {"kind": "shop_exit", "state": state, "epoch": scene.epochs[peer]})


func _find_hammer(key: String) -> HammerDefinition:
	for hammer in TrailShop.CATALOG:
		if hammer.id == key:
			return hammer
	return null


func _update_hammer(record: Dictionary, hammer: HammerDefinition, kind: String) -> String:
	if hammer == null:
		return "Deze hamer is er niet."
	if kind == "buy":
		if hammer.id in record.owned:
			return "Die hamer heb je al."
		if hammer.price > record.coins:
			return "Je hebt nog %d munten nodig." % (hammer.price - record.coins)
		record.coins -= hammer.price
		record.owned.append(hammer.id)
	elif kind != "equip" or not hammer.id in record.owned:
		return "Deze hamer is nog niet van jou."
	record.equipped = hammer.id
	return ""


func duel_input(peer: int, id: int, direction: Vector2) -> void:
	if not _membership.has(peer):
		return
	var duel: Duel = _worlds[_membership[peer]].scene.duelists.get(peer)
	if duel != null and duel.id == id:
		duel.set_input(peer, direction, Time.get_ticks_msec())


func duel_action(peer: int, kind: String, reference: int, cell: Vector2i, epoch: int) -> void:
	if not _membership.has(peer):
		return
	var code := _membership[peer]
	var world := _worlds[code]
	var scene = world.scene
	if scene.epochs[peer] != epoch:
		return
	var now := Time.get_ticks_msec()
	var duel: Duel = scene.duelists.get(peer)
	if duel != null:
		if duel.id != reference:
			return
		if now >= duel.ends_at:
			_end_duel(code, duel, "timeout", 0)
		elif kind == "swing":
			var swing := duel.swing(peer, now, scene.swing_cooldown)
			if not swing.is_empty():
				swing.merge({"kind": "duel_swing", "id": duel.id})
				_send_to_fighters(duel, swing)
		elif kind == "wall" and duel.build(peer, cell, now):
			var trapped := duel.trapped_players()
			var winner := duel.opponent(trapped[0]) if trapped.size() == 1 else 0
			if winner != 0 and not _award_duel_win(code, winner):
				# Like an adventure transaction, don't commit the action or
				# announce success unless its private award has been saved.
				duel.walls.erase(cell)
				duel.fighters[peer].next_wall = now
				_duel_notice(peer, "Munten opslaan lukt niet. Probeer opnieuw.")
				return
			_send_to_fighters(duel, {"kind": "duel_wall", "id": duel.id, "cell": cell})
			if not trapped.is_empty():
				_end_duel(code, duel, "trap", winner)
		return

	match kind:
		"challenge":
			if not _can_challenge(world, peer, reference) or _has_challenge(scene.challenges, peer) \
					or _has_challenge(scene.challenges, reference):
				_duel_notice(peer, "Deze speler is nu niet beschikbaar.")
				return
			_duel_sequence += 1
			var seconds: float = Duel.RULES.challenge_seconds
			scene.challenges[reference] = {"from": peer, "id": _duel_sequence,
				"until": now + int(seconds * 1000)}
			relay.receive_adventure.rpc_id(reference, {"kind": "duel_invite", "id": _duel_sequence,
				"label": _appearances[peer].label})
			_duel_notice(peer, "Uitdaging verstuurd.")
		"accept", "decline":
			var offer: Dictionary = scene.challenges.get(peer, {})
			if offer.get("id", -1) != reference:
				return
			scene.challenges.erase(peer)
			var challenger: int = offer.from
			if kind == "accept" and now < offer.until and _can_challenge(world, challenger, peer):
				_start_duel(world, challenger, peer, reference, now)
			else:
				var message := "Uitdaging geweigerd." if kind == "decline" else "Uitdaging niet meer beschikbaar."
				_close_challenge(peer, offer, message)


func _can_challenge(world: Dictionary, from: int, to: int) -> bool:
	if from == to or not world.players.has(to) or not world.scene.in_adventure(from) \
			or not world.scene.in_adventure(to) or not to in _connected_members(world):
		return false
	var start: Vector2 = world.players[from][0]
	var end: Vector2 = world.players[to][0]
	return start.distance_to(end) <= Duel.RULES.challenge_range \
		and ActionTarget.obstacle(world.scene.world_2d, start, end).is_empty()


func _has_challenge(challenges: Dictionary, peer: int) -> bool:
	if challenges.has(peer):
		return true
	for offer: Dictionary in challenges.values():
		if offer.from == peer:
			return true
	return false


func _close_challenge(to: int, offer: Dictionary, message: String) -> void:
	if _membership.has(to):
		relay.receive_adventure.rpc_id(to, {"kind": "duel_invite_closed", "id": offer.id, "message": message})
	if _membership.has(offer.from):
		_duel_notice(offer.from, message)


func _clear_challenges(world: Dictionary, peer: int) -> void:
	var challenges: Dictionary = world.scene.challenges
	for to: int in challenges.keys():
		var offer: Dictionary = challenges[to]
		if to == peer or offer.from == peer:
			challenges.erase(to)
			_close_challenge(to, offer, "Uitdaging niet meer beschikbaar.")


func _duel_notice(peer: int, message: String) -> void:
	relay.receive_adventure.rpc_id(peer, {"kind": "duel_notice", "message": message})


func _award_duel_win(code: String, winner: int) -> bool:
	var ticket := _tickets[winner]
	var progress := Progress.copy_for(_worlds[code].progress, ticket)
	progress.coins += Duel.RULES.win_coins
	return _save_progress(code, ticket, progress)


func _start_duel(world: Dictionary, first: int, second: int, id: int, now: int) -> void:
	var scene = world.scene
	var duel := Duel.new(id, first, second, {
		first: world.players[first].duplicate(), second: world.players[second].duplicate(),
	}, now)
	scene.duels[id] = duel
	for peer: int in duel.fighters:
		scene.duelists[peer] = duel
		scene.epochs[peer] += 1
	var roster := {}
	for peer: int in duel.fighters:
		roster[peer] = _with_appearance(peer, duel.pose(peer, now).slice(0, 3))
	for member in _connected_members(world):
		if duel.fighters.has(member):
			relay.receive_adventure.rpc_id(member, {"kind": "duel_enter", "id": id, "players": roster,
				"epoch": scene.epochs[member], "remaining": duel.ends_at - now})
		# Keep the underlying adventure roster in sync even for another duel or shop.
		relay.receive_adventure.rpc_id(member, {"kind": "duel_gate", "id": id,
			"point": duel.gate, "departures": duel.entries})


func _send_to_fighters(duel: Duel, update: Dictionary) -> void:
	for peer: int in duel.fighters:
		relay.receive_adventure.rpc_id(peer, update)


func _tick_duels(code: String, world: Dictionary, delta: float, broadcast: bool) -> void:
	var now := Time.get_ticks_msec()
	var scene = world.scene
	for to: int in scene.challenges.keys():
		var offer: Dictionary = scene.challenges[to]
		if now >= offer.until:
			scene.challenges.erase(to)
			_close_challenge(to, offer, "Uitdaging verlopen.")
	for duel: Duel in scene.duels.values():
		if now >= duel.ends_at:
			_end_duel(code, duel, "timeout", 0)
			continue
		duel.advance(delta, now)
		if broadcast:
			var poses := {}
			for peer: int in duel.fighters:
				poses[peer] = duel.pose(peer, now)
			for peer: int in duel.fighters:
				relay.receive_duel_frame.rpc_id(peer, duel.id, poses, duel.ends_at - now)


func _end_duel(code: String, duel: Duel, reason: String, winner: int) -> void:
	var world := _worlds[code]
	var scene = world.scene
	# A terminal event consumes the live match. No replay or reconnect can
	# re-enter settlement; only the private, atomically saved balance persists.
	scene.duels.erase(duel.id)
	var members := _connected_members(world)
	for member in members:
		relay.receive_adventure.rpc_id(member, {"kind": "duel_gate_done", "id": duel.id})
	for peer: int in duel.fighters:
		if peer not in members:
			scene.duelists.erase(peer)
			continue
		var point: Vector2 = scene.duel_return_point(duel.entries[peer][0], scene.visible_players(world.players))
		scene.duelists.erase(peer)
		scene.epochs[peer] += 1
		var state := [point, Vector2.ZERO, duel.entries[peer][2]]
		world.players[peer] = state
		relay.receive_adventure.rpc_id(peer, {"kind": "duel_exit", "id": duel.id, "reason": reason,
			"winner": winner, "award": Duel.RULES.win_coins if winner == peer else 0,
			"state": state, "epoch": scene.epochs[peer]})
		for other in members:
			if other != peer:
				relay.receive_join.rpc_id(other, peer, _with_appearance(peer, state))
		_broadcast_effect("duel_return", point, Vector2.ZERO, code)
		if winner == peer:
			_private_progress(peer, "", "coin")
