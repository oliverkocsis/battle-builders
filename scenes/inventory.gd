class_name Inventory
extends Resource

## The player's backpack: materials in slots, plus coins.
##
## There are 24 slots. One slot holds one kind of material, up to that
## material's stack_limit (99 for wood, stone and soil). When a slot is
## full, the next one is used. Coins do not take up a slot.

## How many slots the backpack has. The build brief asks for 24.
const SLOT_COUNT: int = 24

## Emitted whenever something is added or taken out, so the HUD can update.
signal inventory_changed


## One slot in the backpack: which material is in it, and how many.
class InventorySlot:
	var resource_type: ResourceType = null
	var quantity: int = 0

	func is_empty() -> bool:
		return resource_type == null or quantity <= 0

	## Puts as many as fit into this slot. Returns how many did NOT fit.
	func add(material: ResourceType, amount: int) -> int:
		if is_empty():
			resource_type = material
			quantity = 0
		if resource_type != material:
			return amount
		var space: int = resource_type.stack_limit - quantity
		var added: int = mini(amount, space)
		quantity += added
		return amount - added

	## Empties the slot completely.
	func clear() -> void:
		resource_type = null
		quantity = 0


## All the slots, in order.
var slots: Array[InventorySlot] = []

## Coins are counted here, separately from the slots.
var coins: int = 0


func _init() -> void:
	for i in SLOT_COUNT:
		slots.append(InventorySlot.new())


## Tries to add some of a material. Returns how many did NOT fit, so the
## caller can leave those where they were. 0 means everything fitted.
func add_items(material: ResourceType, amount: int) -> int:
	if material == null or amount <= 0:
		return amount if amount > 0 else 0

	var remaining: int = amount

	# Top up slots that already hold this material first, so a few pieces
	# of wood do not each take their own slot.
	for slot in slots:
		if remaining <= 0:
			break
		if not slot.is_empty() and slot.resource_type == material:
			remaining = slot.add(material, remaining)

	# Whatever is left goes into empty slots.
	for slot in slots:
		if remaining <= 0:
			break
		if slot.is_empty():
			remaining = slot.add(material, remaining)

	if remaining < amount:
		inventory_changed.emit()
	return remaining


## True if at least one more of this material would fit.
func has_room_for(material: ResourceType) -> bool:
	for slot in slots:
		if slot.is_empty():
			return true
		if slot.resource_type == material and slot.quantity < material.stack_limit:
			return true
	return false


## True if this many of a material would all fit, for example when taking
## a wall down gives its materials back.
func can_fit(material: ResourceType, amount: int) -> bool:
	var space: int = 0
	for slot in slots:
		if slot.is_empty():
			space += material.stack_limit
		elif slot.resource_type == material:
			space += material.stack_limit - slot.quantity
		if space >= amount:
			return true
	return space >= amount


## Adds coins. Coins never run out of room.
func add_coins(amount: int) -> void:
	if amount > 0:
		coins += amount
		inventory_changed.emit()


## How many of a material the player has, across all slots.
func get_quantity(material: ResourceType) -> int:
	var total: int = 0
	for slot in slots:
		if not slot.is_empty() and slot.resource_type == material:
			total += slot.quantity
	return total


## True if the player has at least this many of a material.
func has_enough(material: ResourceType, amount: int) -> bool:
	return get_quantity(material) >= amount


## Takes some of a material out, for example to pay for a wall.
## Returns false and takes nothing if there is not enough.
func consume(material: ResourceType, amount: int) -> bool:
	if not has_enough(material, amount):
		return false

	var remaining: int = amount
	for slot in slots:
		if remaining <= 0:
			break
		if not slot.is_empty() and slot.resource_type == material:
			var taken: int = mini(slot.quantity, remaining)
			slot.quantity -= taken
			remaining -= taken
			if slot.quantity == 0:
				slot.clear()

	inventory_changed.emit()
	return true


## How many slots have something in them.
func get_occupied_slot_count() -> int:
	var count: int = 0
	for slot in slots:
		if not slot.is_empty():
			count += 1
	return count


## True when every slot is used. A used slot may still have room for more
## of the same material — use has_room_for() to ask about one material.
func is_full() -> bool:
	return get_occupied_slot_count() >= SLOT_COUNT


## Empties the backpack and the coins.
func clear() -> void:
	for slot in slots:
		slot.clear()
	coins = 0
	inventory_changed.emit()
