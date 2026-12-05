class_name ResourceArbiter
extends Node

## Decides, once per session, which connected player arbitrates every
## resource collect request (BB-041).
##
## BB-035 originally recomputed "whichever connected player currently has
## the lowest id" fresh on every single collect request. That let a player
## who had just joined immediately become the decision-maker for a tree or
## rock someone else had already partly collected before they arrived,
## since Godot hands out peer ids essentially at random, not in join
## order. Electing once and sticking with the answer until that player
## disconnects shrinks the window for that from "every request" down to
## "only right after the current decision-maker leaves".

## -1 until established.
var _decision_maker_id: int = -1


func has_decision_maker() -> bool:
	return _decision_maker_id != -1


func get_decision_maker_id() -> int:
	return _decision_maker_id


## Called once this client knows its own peer id and every peer already in
## the session (see game.gd's _spawn_self_and_known_peers). If nobody else
## is connected, this client is first and becomes the decision-maker
## outright; otherwise it asks someone already there who it is. Safe to
## call again later — it only does anything the first time.
func establish_if_needed() -> void:
	if has_decision_maker():
		return
	var others: Array = Array(multiplayer.get_peers()).filter(
		func(id: int) -> bool: return id != 1 and id != multiplayer.get_unique_id())
	if others.is_empty():
		_decision_maker_id = multiplayer.get_unique_id()
		return
	request_decision_maker.rpc_id(others.min())


## Answered by whoever is asked: if nobody has elected one yet either,
## elect one right now using the same rule every client already computes
## the same way, then tell the asker. Never recomputed once set — that is
## the whole point of this being "sticky".
@rpc("any_peer", "reliable")
func request_decision_maker() -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not has_decision_maker():
		_decision_maker_id = _elect_among_current_peers()
	tell_decision_maker.rpc_id(sender, _decision_maker_id)


@rpc("any_peer", "call_local", "reliable")
func tell_decision_maker(id: int) -> void:
	_decision_maker_id = id


## Run by every remaining client when any peer disconnects (see game.gd's
## _remove_player) — a no-op unless the one that just left was actually the
## decision-maker. Every remaining client runs the exact same rule on its
## own, so there is no need to ask each other who the replacement is.
func reelect_if_current_disconnected(disconnected_id: int) -> void:
	if _decision_maker_id == disconnected_id:
		_decision_maker_id = _elect_among_current_peers()


func _elect_among_current_peers() -> int:
	var ids: Array = Array(multiplayer.get_peers()).filter(func(id: int) -> bool: return id != 1)
	ids.append(multiplayer.get_unique_id())
	return ids.min()
