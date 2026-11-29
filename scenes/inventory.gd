class_name Inventory
extends Resource

## Manages the player's inventory: materials and coins.
##
## The inventory holds up to 24 slots. Each slot can store one resource type,
## stacking up to the resource's limit (usually 99). Coins are tracked separately.

## Number of inventory slots available to the player.
const SLOT_COUNT: int = 24

## InventorySlot holds a resource type and a quantity.
class InventorySlot:
	var resource_type: Resource
	var quantity: int

	func _init(res_type: Resource = null, qty: int = 0) -> void:
		resource_type = res_type
		quantity = qty

	func is_empty() -> bool:
		return resource_type == null or quantity <= 0

	func can_add(res_type: Resource, qty: int) -> bool:
		if is_empty():
			return true
		if resource_type != res_type:
			return false
		return quantity + qty <= resource_type.stack_limit

	func add(res_type: Resource, qty: int) -> int:
		if is_empty():
			resource_type = res_type
			quantity = 0

		if resource_type != res_type:
			return qty

		var space := resource_type.stack_limit - quantity
		var added := min(qty, space)
		quantity += added
		return qty - added


## The player's inventory slots.
var slots: Array[InventorySlot] = []

## Coins earned and collected.
var coins: int = 0

## Emitted when the inventory changes.
signal inventory_changed


func _init() -> void:
	for i in range(SLOT_COUNT):
		slots.append(InventorySlot.new())


## Try to add items to the inventory. Returns the quantity that could not be added.
func add_items(resource_type: Resource, quantity: int) -> int:
	if quantity <= 0:
		return 0

	var remaining := quantity

	# Try to add to existing stacks first
	for slot in slots:
		if remaining <= 0:
			break
		if not slot.is_empty() and slot.resource_type == resource_type:
			remaining = slot.add(resource_type, remaining)

	# Then try to fill empty slots
	for slot in slots:
		if remaining <= 0:
			break
		if slot.is_empty():
			remaining = slot.add(resource_type, remaining)

	if remaining < quantity:
		inventory_changed.emit()

	return remaining


## Add coins to the inventory.
func add_coins(amount: int) -> void:
	if amount > 0:
		coins += amount
		inventory_changed.emit()


## Get the quantity of a specific resource type.
func get_quantity(resource_type: Resource) -> int:
	var total := 0
	for slot in slots:
		if slot.resource_type == resource_type:
			total += slot.quantity
	return total


## Check if there's enough of a resource to consume it.
func has_enough(resource_type: Resource, quantity: int) -> bool:
	return get_quantity(resource_type) >= quantity


## Try to consume a resource. Returns true if successful.
func consume(resource_type: Resource, quantity: int) -> bool:
	if not has_enough(resource_type, quantity):
		return false

	var remaining := quantity
	for slot in slots:
		if remaining <= 0:
			break
		if slot.resource_type == resource_type:
			var taken := min(slot.quantity, remaining)
			slot.quantity -= taken
			remaining -= taken

	inventory_changed.emit()
	return true


## Get the number of occupied slots.
func get_occupied_slot_count() -> int:
	var count := 0
	for slot in slots:
		if not slot.is_empty():
			count += 1
	return count


## Check if the inventory is full.
func is_full() -> bool:
	return get_occupied_slot_count() >= SLOT_COUNT


## Clear all items from the inventory.
func clear() -> void:
	for slot in slots:
		slot.resource_type = null
		slot.quantity = 0
	coins = 0
	inventory_changed.emit()
