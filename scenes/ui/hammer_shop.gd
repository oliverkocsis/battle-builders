extends CanvasLayer

signal requested(kind: String, key: String)

class HammerIcon extends Control:
	var tint: Color

	func _draw() -> void:
		HammerDefinition.draw_icon(self, size * 0.5, tint, 1.45)

@onready var content: VBoxContainer = $Screen/Center/Panel/Content
@onready var status: Label = content.get_node("Status")
@onready var exit: Button = content.get_node("Exit")

var _rows: Dictionary[String, Dictionary] = {}
var _waiting := false


func _ready() -> void:
	for hammer in TrailShop.CATALOG:
		_add_row(hammer)
	exit.pressed.connect(_send.bind("leave", ""))


func _add_row(hammer: HammerDefinition) -> void:
	var panel := PanelContainer.new()
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#283c2b")
	background.content_margin_left = 12
	background.content_margin_right = 12
	panel.add_theme_stylebox_override("panel", background)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 90
	row.add_theme_constant_override("separation", 13)
	panel.add_child(row)
	content.get_node("Rows").add_child(panel)
	var icon := HammerIcon.new()
	icon.custom_minimum_size.x = 48
	icon.tint = hammer.head_color
	row.add_child(icon)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_theme_constant_override("separation", 2)
	row.add_child(details)
	var title := Label.new()
	title.text = hammer.display_name
	title.add_theme_font_size_override("font_size", 22)
	details.add_child(title)
	var description := Label.new()
	description.add_theme_font_size_override("font_size", 17)
	details.add_child(description)
	var button := Button.new()
	button.custom_minimum_size = Vector2(155, 54)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_disabled_color", Color("#e3d8b8"))
	row.add_child(button)
	button.pressed.connect(_choose.bind(hammer.id))
	_rows[hammer.id] = {"description": description, "button": button, "action": ""}


func show_shop(shop_name: String, progress: Dictionary) -> void:
	content.get_node("Header/Title").text = shop_name
	refresh(progress)
	show()
	exit.grab_focus()


func refresh(progress: Dictionary, message: String = "") -> void:
	_waiting = false
	status.text = message
	content.get_node("Header/Balance").text = "%d munten" % progress.coins
	for hammer in TrailShop.CATALOG:
		var row := _rows[hammer.id]
		var owned: bool = hammer.id in progress.owned
		var equipped: bool = hammer.id == progress.equipped
		var price := "gratis" if hammer.price == 0 else "%d munten" % hammer.price
		var damage := "%d %s schade" % [hammer.damage, "hartje" if hammer.damage == 1 else "hartjes"]
		row.description.text = "%s · %s%s" % [damage, price, "\nIn bezit" if owned else ""]
		var missing := hammer.price - int(progress.coins)
		if equipped:
			row.button.text = "In gebruik"
		elif owned:
			row.button.text = "Gebruik"
		else:
			row.button.text = "Koop" if missing <= 0 else "Nog %d nodig" % missing
		row.button.disabled = equipped
		row.action = "equip" if owned else "buy"


func _choose(key: String) -> void:
	_send(_rows[key].action, key)


func _send(kind: String, key: String) -> void:
	if _waiting:
		return
	_waiting = true
	status.text = ""
	requested.emit(kind, key)
