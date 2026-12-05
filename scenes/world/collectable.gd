class_name Collectable
extends StaticBody2D

## Something in the world the player can collect materials from, such as a
## tree or a rock.
##
## Collecting is always on purpose: the player walks up to it and presses
## Interact (E on a keyboard, the "Pak" button on a tablet). Every press
## gives some material and makes the object shake. When nothing is left,
## the object disappears.
##
## It is a StaticBody2D, so it is solid: the player walks around it, not
## through it. Any scene can become collectable by using this script and
## choosing a material in the Inspector.
##
## Every tree and rock is placed once in the map and has the same name on
## every connected client, so two players reaching for the same one are
## always talking about the same node. request_collect() (BB-035) uses
## that: one connected peer decides whether anything is left, so two
## presses at once cannot both succeed. Which peer that is comes from
## arbiter (BB-041) — set once by game.gd, shared by every collectable in
## the session, not recomputed per object or per request.

## Which material this gives: drag a .tres file from the data folder here.
@export var resource_type: ResourceType

## How many it holds in total. When this reaches 0, the object disappears.
@export_range(1, 99) var quantity: int = 3

## How many the player gets per press of Interact.
@export_range(1, 99) var amount_per_collect: int = 1

## How far the object wobbles when collected from, in pixels.
@export var shake_strength: float = 2.0

## The picture that shakes and lights up. Leave empty to use the first
## Sprite2D child.
@export var sprite: Sprite2D

## Emitted every time the player collects from this object.
signal collected(material: ResourceType, amount: int)

## Emitted when the player tried to collect but had no room.
signal collect_blocked(material: ResourceType)

var _sprite_start_position: Vector2

## The session's one shared decision-maker (BB-041). Set at runtime by
## game.gd once this client has joined — there is one ResourceArbiter per
## client, shared by every tree and rock, not one per object.
var arbiter: ResourceArbiter = null


func _ready() -> void:
	add_to_group("collectables")
	if sprite == null:
		sprite = _find_first_sprite()
	if sprite:
		_sprite_start_position = sprite.position


## Called by the player when they press Interact next to this object. Asks
## the session's decision-maker (see arbiter, BB-041) whether any is left,
## instead of taking it out of quantity directly — two players pressing
## Interact on the same tree at once must not both succeed (BB-035), so
## only one connected client's decision can be the one that counts. Listen
## for collected or collect_blocked to learn the outcome.
##
## Passes this client's own id along explicitly rather than reading it back
## off the RPC envelope on the other end — the common case is the session's
## own decision-maker collecting for themselves (call_local, see
## _handle_collect_request), and there is no "envelope" to read a sender
## from when a call never actually touches the network.
func request_collect() -> void:
	# The arbiter briefly has no decision-maker yet right after joining an
	# online session (see game.gd) — treat a press in that narrow window as
	# simply not registering, same as it would with nothing highlighted,
	# rather than sending an RPC to an invalid peer id.
	if arbiter == null or not arbiter.has_decision_maker():
		return
	_handle_collect_request.rpc_id(arbiter.get_decision_maker_id(), multiplayer.get_unique_id())


@rpc("any_peer", "call_local", "reliable")
func _handle_collect_request(requesting_peer: int) -> void:
	if arbiter.get_decision_maker_id() != multiplayer.get_unique_id():
		return
	if resource_type == null:
		push_warning("%s has no resource_type chosen in the Inspector" % name)
		_deny_collect.rpc_id(requesting_peer)
		return

	var wanted: int = mini(amount_per_collect, quantity)
	if wanted <= 0:
		_deny_collect.rpc_id(requesting_peer)
		return

	quantity -= wanted
	_confirm_collect.rpc_id(requesting_peer, wanted)
	_broadcast_depleted.rpc(quantity)


## Tells the requesting player how much it was granted. The requester is
## the only one that puts it into a backpack — a collectable never touches
## anyone's inventory directly, since the authority deciding this has no
## access to a remote player's own.
@rpc("any_peer", "call_local", "reliable")
func _confirm_collect(amount: int) -> void:
	collected.emit(resource_type, amount)


## Tells the requesting player nothing was granted: someone else already
## emptied it, or this object had no material chosen in the Inspector.
@rpc("any_peer", "call_local", "reliable")
func _deny_collect() -> void:
	collect_blocked.emit(resource_type)


## Tells every client, including this one (call_local), the real quantity
## left, so the shake/disappear visuals and the amount shown in the
## Inspector stay the same everywhere, regardless of who collected.
@rpc("any_peer", "call_local", "reliable")
func _broadcast_depleted(new_quantity: int) -> void:
	quantity = new_quantity
	if quantity <= 0:
		queue_free()
	else:
		_shake()


## Makes the object look brighter while it is the one Interact would use,
## so the player can see what they are about to collect.
func set_highlighted(highlighted: bool) -> void:
	if sprite:
		sprite.modulate = Color(1.35, 1.35, 1.35) if highlighted else Color.WHITE


func _shake() -> void:
	if sprite == null:
		return
	var tween := create_tween()
	var start := _sprite_start_position
	tween.tween_property(sprite, "position", start + Vector2(shake_strength, 0), 0.04)
	tween.tween_property(sprite, "position", start - Vector2(shake_strength, 0), 0.08)
	tween.tween_property(sprite, "position", start, 0.04)


func _find_first_sprite() -> Sprite2D:
	for child in get_children():
		if child is Sprite2D:
			return child
	return null
