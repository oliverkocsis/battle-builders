class_name ResourceHUD
extends CanvasLayer

## Shows the player's materials and coins in the top-left corner, and a
## short message in the middle of the screen when something happens —
## "+1 Hout" after collecting, a warning when the backpack is full, or why
## something cannot be built.

## The player whose backpack is shown. Set at runtime via set_player() by
## game.gd once the local player's avatar is spawned — there is no single
## "the" player to wire up in the Inspector anymore now that avatars are
## spawned per connected peer (BB-033).
var player: Player

## When building is not allowed, its message is shown here. Optional.
@export var construction: ConstructionController

@export var wood_resource: ResourceType
@export var stone_resource: ResourceType
@export var soil_resource: ResourceType

## Shown when the player tries to collect with a full backpack.
@export var inventory_full_text: String = "Je rugzak is vol!"

## How long a message stays on screen, in seconds.
@export var message_duration: float = 1.5

@onready var wood_label: Label = $MarginContainer/VBoxContainer/WoodRow/Label
@onready var stone_label: Label = $MarginContainer/VBoxContainer/StoneRow/Label
@onready var soil_label: Label = $MarginContainer/VBoxContainer/SoilRow/Label
@onready var coins_label: Label = $MarginContainer/VBoxContainer/CoinsRow/Label
@onready var message_label: Label = $MessageLabel
@onready var message_timer: Timer = $MessageTimer


func _ready() -> void:
	message_label.hide()
	message_timer.timeout.connect(message_label.hide)


## Call once the local player's avatar is known. Spawning now happens at
## runtime (BB-033), after this node's own _ready() already ran, so the
## player-dependent wiring that used to live in _ready() happens here instead.
func set_player(p: Player) -> void:
	player = p
	if player == null:
		push_warning("ResourceHUD has no player set")
		return
	player.inventory.inventory_changed.connect(_update_display)
	player.collected.connect(_on_player_collected)
	player.inventory_full.connect(_on_inventory_full)
	if construction:
		construction.action_refused.connect(show_message)
		construction.dismantled.connect(_on_dismantled)
	_update_display()
	set_hearts(player.max_hearts, player.max_hearts)
	set_hammer("wood")


## Shows a message for a moment, replacing any message already showing.
func show_message(text: String) -> void:
	message_label.text = text
	message_label.show()
	message_timer.start(message_duration)


func _update_display() -> void:
	var inventory := player.inventory
	if wood_resource:
		wood_label.text = str(inventory.get_quantity(wood_resource))
	if stone_resource:
		stone_label.text = str(inventory.get_quantity(stone_resource))
	if soil_resource:
		soil_label.text = str(inventory.get_quantity(soil_resource))
	coins_label.text = str(inventory.coins)


func _on_player_collected(material: ResourceType, amount: int) -> void:
	show_message("+%d %s" % [amount, material.display_name])


## Taking a block down shows what came back, like collecting does.
func _on_dismantled(building: BuildingDefinition, _cell: Vector2i) -> void:
	show_message("+%d %s" % [building.cost_amount, building.cost_material.display_name])


func _on_inventory_full(_material: ResourceType) -> void:
	show_message(inventory_full_text)


func set_hearts(hearts: int, maximum: int) -> void:
	$MarginContainer/VBoxContainer/Hearts.set_health(hearts, maximum)


func set_aim(label: String) -> void:
	$Aim.text = label
	$Aim.visible = not label.is_empty()


func set_coins(amount: int) -> void:
	player.inventory.coins = amount
	_update_display()


func set_hammer(key: String) -> void:
	for hammer in TrailShop.CATALOG:
		if hammer.id == key:
			$MarginContainer/VBoxContainer/Equipped.text = hammer.display_name
			break
