extends Node

const Arena = preload("res://scenes/duel/arena_view.gd")
const Gate = preload("res://scenes/duel/duel_gate.gd")
const HUD := preload("res://scenes/duel/duel_hud.tscn")
const Feedback = preload("res://scenes/adventure/trail_feedback.gd")
const WoodenHammer := preload("res://data/hammer_wood.tres")

@onready var game = get_parent()

var id := 0
var invite := 0
var _target := 0
var _fighters: Dictionary[int, Player] = {}
var _gates: Dictionary[int, Node2D] = {}
var _arena: Arena
var _effects: Feedback
var _hud
var _wall_ready := false


func _ready() -> void:
	_hud = HUD.instantiate()
	add_child(_hud)
	_hud.challenge_requested.connect(_challenge)
	_hud.answered.connect(_answer)
	MultiplayerRelay.duel_frame.connect(_frame)
	game.touch_controls.visibility_switched.connect(_touch_changed)
	_touch_changed(game.touch_controls.is_showing())
	for gate_id: int in game.room_snapshot.get("duel_gates", {}):
		_add_gate(gate_id, game.room_snapshot.duel_gates[gate_id])


func nearby() -> void:
	var player: Player = game.local_player
	if player.in_shop:
		if _hud.mode == "nearby":
			_hud.set_mode("")
		return
	if _hud.mode not in ["", "nearby"]:
		return
	_target = 0
	var distance: float = Arena.Rules.challenge_range
	for friend: Player in game.players.get_children():
		var reach := player.global_position.distance_to(friend.global_position)
		if friend != player and reach <= distance and ActionTarget.obstacle(
				player.get_world_2d(), player.global_position, friend.global_position).is_empty():
			_target = str(friend.name).to_int()
			distance = reach
	if _target != 0:
		var friend: Player = game.players.get_node(str(_target))
		_hud.set_mode("nearby", friend.get_node("Nickname").text)
	elif _hud.mode == "nearby":
		_hud.set_mode("")


func _touch_changed(shown: bool) -> void:
	_hud.touch = shown
	_hud.update_labels()


func _challenge() -> void:
	if _target != 0:
		_send("challenge", _target)


func _answer(accepted: bool) -> void:
	if invite == 0:
		return
	_send("accept" if accepted else "decline", invite)
	invite = 0
	_hud.set_mode("")


func _send(kind: String, reference: int, cell: Vector2i = Vector2i.ZERO) -> void:
	MultiplayerRelay.submit_duel.rpc_id(1, kind, reference, cell, game._epoch)


func send_input() -> void:
	MultiplayerRelay.submit_duel_input.rpc_id(1, id, game.local_player.read_movement_input())


func control() -> void:
	var player: Player = game.local_player
	if player.is_duel_dazed:
		return
	if Input.is_action_just_pressed("interact"):
		_send("swing", id)
	if Input.is_action_just_pressed("place_building") and _arena.aim_valid and _wall_ready:
		_send("wall", id, _arena.aim)


func _frame(duel_id: int, poses: Dictionary, remaining: int) -> void:
	if id != duel_id:
		return
	var me := multiplayer.get_unique_id()
	var points: Array = []
	for peer: int in poses:
		var pose: Array = poses[peer]
		var player := _fighters[peer]
		player.global_position = Arena.ORIGIN + Vector2(pose[0])
		player.velocity = pose[1]
		player.facing = pose[2]
		player.set_duel_dazed(pose[3] > 0)
		points.append(pose[0])
	var own: Array = poses[me]
	_wall_ready = own[4] == 0
	_arena.aim = Arena.Rules.facing_cell(own[0], own[2])
	_arena.aim_valid = _wall_ready and own[3] == 0 and Arena.Rules.can_place(_arena.aim, _arena.walls, points)
	_arena.queue_redraw()
	_hud.set_clock(remaining, own[3] > 0)


func update(update_data: Dictionary) -> void:
	match update_data.kind:
		"duel_notice":
			if id == 0:
				game.resource_hud.show_message(update_data.message)
			else:
				_hud.show_issue(update_data.message)
		"duel_invite":
			invite = update_data.id
			_hud.set_mode("invite", "%s daagt je uit!" % update_data.label)
		"duel_invite_closed":
			if invite == update_data.id:
				invite = 0
				_hud.set_mode("")
			game.resource_hud.show_message(update_data.message)
		"duel_gate":
			_add_gate(update_data.id, update_data.point)
			for peer: int in update_data.departures:
				if peer != multiplayer.get_unique_id():
					_depart(peer, update_data.departures[peer][0])
		"duel_gate_done":
			var gate: Node2D = _gates.get(update_data.id)
			if gate != null:
				gate.fold()
				_gates.erase(update_data.id)
		"duel_enter":
			_enter(update_data)
		"duel_swing":
			if id == update_data.id:
				_effects.play("swing", Arena.ORIGIN + Vector2(update_data.point), update_data.facing,
					WoodenHammer.head_color)
				if update_data.dazed != 0:
					var target := _fighters[update_data.dazed]
					target.set_duel_dazed(true)
					_effects.play("bonk", target.global_position, Vector2.ZERO, Color.WHITE)
		"duel_wall":
			if id == update_data.id:
				_arena.walls[update_data.cell] = true
				_arena.queue_redraw()
		"duel_exit":
			if id == update_data.id:
				_exit(update_data)


func _add_gate(gate_id: int, point: Vector2) -> void:
	var gate := Gate.new()
	game.add_child(gate)
	gate.global_position = point
	gate.z_index = 2
	_gates[gate_id] = gate


func _depart(peer: int, point: Vector2) -> void:
	var player := game.players.get_node_or_null(str(peer)) as Player
	if player != null and id == 0 and not game.local_player.in_shop:
		# The hop is a visual copy only. Remove the real adventure avatar now.
		var hop := player.sprite.duplicate() as AnimatedSprite2D
		game.add_child(hop)
		hop.global_position = point + player.sprite.position
		hop.z_index = 3
		var tween := hop.create_tween()
		tween.tween_property(hop, "position:y", hop.position.y - 20, 0.18).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func() -> void:
			game.feedback.play("duel_puff", point - Vector2(0, 17), Vector2.ZERO, Color.WHITE)
			hop.queue_free()
		)
	game._remove_player(peer)


func _enter(data: Dictionary) -> void:
	id = data.id
	invite = 0
	game._epoch = data.epoch
	var local: Player = game.local_player
	local.in_duel = true
	local.aimed_action = null
	local.highlight_collectable(null)
	game.feedback.target = null
	game.construction.close_chooser()
	game.resource_hud.hide()
	game.get_node("KeyHelp").suppress(true)
	game.touch_controls.get_node("Buttons/ChooseButton").hide()
	_hud.set_mode("arena")
	_hud.set_clock(data.remaining, false)
	_arena = Arena.new()
	_arena.z_index = -1
	game.add_child(_arena)
	_effects = Feedback.new()
	_effects.z_index = 4
	_arena.add_child(_effects)

	for peer: int in data.players:
		var state: Array = data.players[peer]
		var fighter := local
		if peer != multiplayer.get_unique_id():
			fighter = game.PLAYER_SCENE.instantiate() as Player
			fighter.set_multiplayer_authority(peer)
			fighter.set_name("Opponent")
			_arena.add_child(fighter)
			fighter.apply_appearance(state[3])
		fighter.global_position = Arena.ORIGIN + Vector2(state[0])
		fighter.velocity = state[1]
		fighter.facing = state[2]
		_fighters[peer] = fighter


func _exit(data: Dictionary) -> void:
	id = 0
	_fighters.clear()
	_arena.queue_free()
	_arena = null
	var local: Player = game.local_player
	game._epoch = data.epoch
	local.in_duel = false
	game._update_remote_motion(multiplayer.get_unique_id(), data.state)
	local.set_duel_dazed(false)
	local.camera.make_current()
	local.camera.reset_smoothing()
	game.resource_hud.show()
	game.get_node("KeyHelp").suppress(false)
	game.touch_controls.get_node("Buttons/ChooseButton").show()
	var result: String
	match data.reason:
		"trap":
			if data.winner == multiplayer.get_unique_id():
				result = "Gevangen! Jij wint. +%d munten" % data.award
			elif data.winner == 0:
				result = "Allebei gevangen! Gelijkspel."
			else:
				result = "Gevangen! Je vriend wint."
		"timeout":
			result = "Tijd om! Gelijkspel."
		_:
			result = "Duel gestopt: je vriend is weg."
	_hud.set_mode("result", result)
