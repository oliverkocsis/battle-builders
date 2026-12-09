extends Node

const GAME := preload("res://scenes/main/game.tscn")
const LAST_GAME_KEY := "battle-builders-last-game"

var _menu: CanvasLayer
var _hud: CanvasLayer
var _status: Label
var _start: Button
var _join: Button
var _continue: Button
var _confirmation: Button
var _copy_button: Button
var _clipboard_success: JavaScriptObject
var _clipboard_failure: JavaScriptObject
var _browser_paste: JavaScriptObject
var _code_form: VBoxContainer
var _code_left: LineEdit
var _code_right: LineEdit
var _active_game: Node
var _last_invite := ""
var _page_invite := ""
var _room_inventory: Inventory
var _inventory_invite := ""
var _interrupted_action: Dictionary = {}
var _busy := false
var _join_kind := ""
var _requested_invite := ""
var _editing_code := false


func _ready() -> void:
	MultiplayerRelay.joined.connect(_enter_game)
	MultiplayerRelay.refused.connect(_refused)
	MultiplayerRelay.disconnected.connect(_disconnected)
	MultiplayerRelay.invite_checked.connect(_update_continue)
	_last_invite = _read_last_invite()
	_page_invite = _read_page_invite()
	_build_menu()
	if OS.has_feature("web"):
		_browser_paste = JavaScriptBridge.create_callback(_on_browser_paste)
		JavaScriptBridge.get_interface("window").addEventListener("paste", _browser_paste, true)
	if not _page_invite.is_empty():
		_show_invite_confirmation()
	if not _last_invite.is_empty():
		MultiplayerRelay.open_game("check", _last_invite)


func _build_menu() -> void:
	_menu = CanvasLayer.new()
	_menu.layer = 20
	add_child(_menu)
	var background := ColorRect.new()
	background.color = Color("#192d26")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	var panel := PanelContainer.new()
	var background_style := StyleBoxFlat.new()
	background_style.bg_color = Color("#283c31")
	background_style.border_color = Color("#51715c")
	background_style.set_border_width_all(2)
	background_style.set_corner_radius_all(18)
	background_style.content_margin_left = 28
	background_style.content_margin_right = 28
	background_style.content_margin_top = 26
	background_style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", background_style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 350
	box.add_theme_constant_override("separation", 13)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Battle Builders"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	box.add_child(title)

	_start = _add_button(box, "Nieuw spel starten", func(): _request("create"))
	_join = _add_button(box, "Meedoen met een spel", _toggle_code_form)
	_continue = _add_button(box, "Laatste spel hervatten", func(): _request("invite", _last_invite))
	_continue.hide()
	_confirmation = _add_button(box, "Meedoen via uitnodiging", func(): _request("invite", _page_invite))
	_confirmation.hide()

	_code_form = VBoxContainer.new()
	_code_form.add_theme_constant_override("separation", 7)
	box.add_child(_code_form)
	var label := Label.new()
	label.text = "Vul de spelcode in"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_form.add_child(label)
	var fields := HBoxContainer.new()
	fields.alignment = BoxContainer.ALIGNMENT_CENTER
	fields.add_theme_constant_override("separation", 12)
	_code_form.add_child(fields)
	_code_left = _add_code_field(fields, "K7M", "Eerste drie tekens")
	var separator := Label.new()
	separator.text = "–"
	fields.add_child(separator)
	_code_right = _add_code_field(fields, "4TX", "Laatste drie tekens")
	_code_left.text_changed.connect(_code_changed.bind(_code_left))
	_code_right.text_changed.connect(_code_changed.bind(_code_right))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_code_form.add_child(actions)
	_add_button(actions, "Code plakken", _paste_code).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_button(actions, "Meedoen", _submit_code).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_form.hide()

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", Color("#ffe4ac"))
	box.add_child(_status)
	_status.hide()


func _add_button(parent: Control, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 49
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_code_field(parent: Control, example: String, description: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = example
	field.tooltip_text = description
	field.accessibility_name = description
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size = Vector2(114, 55)
	field.add_theme_font_size_override("font_size", 30)
	field.text_submitted.connect(func(_value: String): _submit_code())
	parent.add_child(field)
	return field


func _code_changed(value: String, field: LineEdit) -> void:
	if _editing_code:
		return
	_editing_code = true
	var normalized := MultiplayerRelay.normalize_code(value)
	if normalized.length() >= 6:
		_fill_code(normalized)
	elif field == _code_left and normalized.length() >= 3:
		if normalized.length() > 3:
			_code_left.text = normalized.left(3)
			_code_right.text = (normalized.substr(3) + _code_right.text).left(3)
		_focus_end(_code_right)
	elif field == _code_right and normalized.length() > 3:
		field.text = normalized.left(3)
		field.caret_column = field.text.length()
	_editing_code = false


func _fill_code(code: String) -> void:
	_code_left.text = code.left(3)
	_code_right.text = code.substr(3, 3)
	_focus_end(_code_right)


func _paste_code() -> void:
	if not OS.has_feature("web"):
		_pasted([DisplayServer.clipboard_get()])
		return
	var clipboard: JavaScriptObject = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		_paste_refused([])
		return
	_clipboard_success = JavaScriptBridge.create_callback(_pasted)
	_clipboard_failure = JavaScriptBridge.create_callback(_paste_refused)
	var promise: JavaScriptObject = clipboard.readText()
	promise.then(_clipboard_success, _clipboard_failure)


func _on_browser_paste(arguments: Array) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if not _code_form.is_visible_in_tree() or (focus != _code_left and focus != _code_right):
		return
	var event: JavaScriptObject = arguments[0]
	var code: String = event.clipboardData.getData("text/plain")
	event.preventDefault()
	event.stopImmediatePropagation()
	_pasted([code])


func _pasted(arguments: Array) -> void:
	var code := MultiplayerRelay.normalize_code(str(arguments[0]))
	if MultiplayerRelay.valid_code(code):
		_fill_code(code)
		_show_status("")
	else:
		_show_status("Kopieer eerst een geldige spelcode.")


func _paste_refused(_arguments: Array) -> void:
	_show_status("Plakken is niet beschikbaar. Typ de spelcode.")


func _focus_end(field: LineEdit) -> void:
	field.grab_focus()
	field.caret_column = field.text.length()


func _toggle_code_form() -> void:
	_code_form.visible = not _code_form.visible
	if _code_form.visible:
		_code_left.grab_focus()


func _submit_code() -> void:
	var code := MultiplayerRelay.normalize_code(_code_left.text + _code_right.text)
	if not MultiplayerRelay.valid_code(code):
		_show_status("Vul beide delen van de spelcode in.")
		return
	_request("code", code)


func _request(kind: String, invitation: String = "") -> void:
	if _busy:
		return
	_busy = true
	_join_kind = kind
	_requested_invite = invitation
	_show_status("Verbinding maken…")
	MultiplayerRelay.open_game(kind, invitation)


func _show_invite_confirmation() -> void:
	_confirmation.show()
	_confirmation.grab_focus()


func _update_continue(available: bool) -> void:
	_continue.visible = available


func _refused(message: String) -> void:
	if not _busy:
		_continue.visible = not _last_invite.is_empty()
		return
	_busy = false
	_show_status(message)
	if _join_kind == "invite" and message == "Deze uitnodiging is ongeldig of verlopen.":
		if _requested_invite == _last_invite:
			_last_invite = ""
			_remember_last("")
			_continue.hide()
		if _requested_invite == _page_invite:
			_page_invite = ""
			_confirmation.hide()


func _show_status(message: String) -> void:
	_status.text = message
	_status.visible = not message.is_empty()


func _enter_game(snapshot: Dictionary) -> void:
	_busy = false
	_last_invite = snapshot.invite
	_remember_last(_last_invite)
	_continue.show()
	_menu.hide()

	if _inventory_invite != _last_invite:
		_room_inventory = Inventory.new()
		_inventory_invite = _last_invite
		_interrupted_action = {}
	_active_game = GAME.instantiate()
	_active_game.room_snapshot = snapshot
	_active_game.room_inventory = _room_inventory
	_active_game.interrupted_action = _interrupted_action
	_interrupted_action = {}
	add_child(_active_game)
	_build_game_hud(snapshot.code, snapshot.invite)


func _build_game_hud(code: String, invite: String) -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 18
	add_child(_hud)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	inset.grow_horizontal = Control.GROW_DIRECTION_BOTH
	inset.add_theme_constant_override("margin_top", 10)
	_hud.add_child(inset)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	inset.add_child(controls)
	var formatted := MultiplayerRelay.format_code(code)
	var caption := "Kopieer link" if OS.has_feature("web") else "Kopieer code"
	_copy_button = _add_button(controls, "%s · %s" % [formatted, caption], func(): _copy_invite(invite))
	_add_button(controls, "Naar menu", _leave_game)


func _copy_invite(invite: String) -> void:
	var code := MultiplayerRelay.format_code(_active_game.room_snapshot.code)
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(code)
		_copy_button.text = "%s · Code gekopieerd" % code
		return
	var clipboard: JavaScriptObject = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		_copy_button.text = "%s · Delen via code" % code
		return
	var window := JavaScriptBridge.get_interface("window")
	var url := str(window.location.origin) + str(window.location.pathname) + "?game=" + invite
	_clipboard_success = JavaScriptBridge.create_callback(_copied.bind(code, true))
	_clipboard_failure = JavaScriptBridge.create_callback(_copied.bind(code, false))
	var promise: JavaScriptObject = clipboard.writeText(url)
	promise.then(_clipboard_success, _clipboard_failure)


func _copied(_arguments: Array, code: String, success: bool) -> void:
	if is_instance_valid(_copy_button):
		var message := "Link gekopieerd" if success else "Delen via code"
		_copy_button.text = "%s · %s" % [code, message]


func _leave_game() -> void:
	_close_game()
	MultiplayerRelay.close_connection()
	_show_status("")


func _disconnected() -> void:
	_close_game()
	_show_status("Verbinding verbroken. Kies ‘Laatste spel hervatten’ om opnieuw te verbinden.")


func _close_game() -> void:
	if is_instance_valid(_active_game):
		_interrupted_action = _active_game.take_pending_action()
		remove_child(_active_game)
		_active_game.queue_free()
		_active_game = null
	if is_instance_valid(_hud):
		_hud.hide()
		_hud.queue_free()
		_hud = null
	_menu.show()
	_code_form.hide()
	_confirmation.hide()


func _read_page_invite() -> String:
	if not OS.has_feature("web"):
		return ""
	var invite: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('game')")
	return invite if invite is String and invite.length() == 32 else ""


func _read_last_invite() -> String:
	if OS.has_feature("web"):
		var value: Variant = JavaScriptBridge.eval("try { localStorage.getItem('battle-builders-last-game') } catch (_) { null }")
		return value if value is String else ""
	var file := FileAccess.open("user://last-game.txt", FileAccess.READ)
	return file.get_as_text().strip_edges() if file != null else ""


func _remember_last(invite: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('%s', %s) } catch (_) {}" % [LAST_GAME_KEY, JSON.stringify(invite)])
		return
	var file := FileAccess.open("user://last-game.txt", FileAccess.WRITE)
	if file != null:
		file.store_string(invite)
