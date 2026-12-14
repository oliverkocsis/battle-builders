extends Node

const GAME := preload("res://scenes/main/game.tscn")
const BackpackSave = preload("res://systems/network/backpack_save.gd")
const Appearance := preload("res://systems/network/player_appearance.gd")
const LAST_GAME_KEY := "battle-builders-last-game"
const NICKNAME_INVALID := "Gebruik 1–16 tekens: letters, cijfers, spaties of streepjes."

@onready var _menu: CanvasLayer = $Menu
@onready var _hud: CanvasLayer = $SessionHUD
@onready var _status: Label = %Status
@onready var _continue: Button = %Continue
@onready var _confirmation: Button = %InviteConfirmation
@onready var _copy_button: Button = %CopyCode
@onready var _copy_feedback: PanelContainer = %CopyFeedback
@onready var _copy_message: Label = %CopyMessage
@onready var _copy_timer: Timer = %CopyTimer
@onready var _nickname: LineEdit = %Nickname
@onready var _shirts: HBoxContainer = %Shirts
@onready var _scroll: ScrollContainer = %Scroll
@onready var _code_form: VBoxContainer = %CodeForm
@onready var _code_left: LineEdit = %CodeLeft
@onready var _code_right: LineEdit = %CodeRight

var _clipboard_success: JavaScriptObject
var _clipboard_failure: JavaScriptObject
var _copy_success: JavaScriptObject
var _copy_failure: JavaScriptObject
var _copy_session := 0
var _appearance := Appearance.new()
var _appearance_accessibility: JavaScriptObject
var _accessible_edit: JavaScriptObject
var _viewport_resized: JavaScriptObject
var _nickname_paste: JavaScriptObject
var _nickname_paste_success: JavaScriptObject
var _nickname_paste_failure: JavaScriptObject
var _browser_paste: JavaScriptObject
var _active_game: Node
var _last_invite := ""
var _page_invite := ""
var _backpacks: Dictionary[String, BackpackSave] = {}
var _backpack_claim: JavaScriptObject
var _backpack_claimed: JavaScriptObject
var _world_updates: Array[Callable] = []
var _busy := false
var _join_kind := ""
var _requested_invite := ""
var _editing_code := false


func _ready() -> void:
	MultiplayerRelay.joined.connect(_enter_game)
	MultiplayerRelay.refused.connect(_refused)
	MultiplayerRelay.disconnected.connect(_disconnected)
	MultiplayerRelay.invite_checked.connect(_update_continue)
	MultiplayerRelay.player_joined.connect(func(id: int, state: Array) -> void:
		_queue_world_update(MultiplayerRelay.player_joined.emit.bind(id, state)))
	MultiplayerRelay.player_left.connect(func(id: int) -> void:
		_queue_world_update(MultiplayerRelay.player_left.emit.bind(id)))
	MultiplayerRelay.world_changed.connect(func(change: Dictionary) -> void:
		_queue_world_update(MultiplayerRelay.world_changed.emit.bind(change)))
	MultiplayerRelay.adventure_changed.connect(func(update: Dictionary) -> void:
		_queue_world_update(MultiplayerRelay.adventure_changed.emit.bind(update)))
	_setup_appearance()
	_last_invite = _read_last_invite()
	_page_invite = _read_page_invite()
	_code_left.text_changed.connect(_code_changed.bind(_code_left))
	_code_right.text_changed.connect(_code_changed.bind(_code_right))
	_copy_button.accessibility_description = "Kopieer uitnodigingslink" if OS.has_feature("web") else "Kopieer spelcode"
	if OS.has_feature("web"):
		_setup_web_accessibility()
		_browser_paste = JavaScriptBridge.create_callback(_on_browser_paste)
		_nickname_paste = JavaScriptBridge.create_callback(_on_nickname_paste)
		var window := JavaScriptBridge.get_interface("window")
		window.addEventListener("paste", _browser_paste, true)
		window.addEventListener("paste", _nickname_paste, true)
		if window.visualViewport != null:
			_viewport_resized = JavaScriptBridge.create_callback(_fit_visible_menu)
			window.visualViewport.addEventListener("resize", _viewport_resized)
			window.visualViewport.addEventListener("scroll", _viewport_resized)
	if not _page_invite.is_empty():
		_show_invite_confirmation()
	if not _last_invite.is_empty():
		MultiplayerRelay.open_game("check", _last_invite)


func _input(event: InputEvent) -> void:
	if not OS.has_feature("web") or not _nickname.has_focus() or not event.is_action_pressed("ui_paste"):
		return
	var clipboard: JavaScriptObject = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		return
	get_viewport().set_input_as_handled()
	if _nickname_paste_success == null:
		# Web clipboard reads are asynchronous. Don't let LineEdit paste a stale
		# clipboard value on the key press while the browser is still reading it.
		_nickname_paste_success = JavaScriptBridge.create_callback(_nickname_clipboard_read)
		_nickname_paste_failure = JavaScriptBridge.create_callback(_nickname_clipboard_failed)
		var promise: JavaScriptObject = clipboard.readText()
		promise.then(_nickname_paste_success, _nickname_paste_failure)


func _unhandled_input(event: InputEvent) -> void:
	# Leave the field unfocused on arrival, but let Tab enter the menu.
	if not _menu.visible or get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed("ui_focus_prev"):
		var last := _nickname.find_prev_valid_focus()
		if last != null:
			last.grab_focus()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_focus_next"):
		_nickname.grab_focus()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _appearance_accessibility != null:
		_appearance_accessibility.remove()
	if OS.has_feature("web") and _browser_paste != null:
		var window := JavaScriptBridge.get_interface("window")
		window.removeEventListener("paste", _browser_paste, true)
		window.removeEventListener("paste", _nickname_paste, true)
		if _viewport_resized != null:
			window.visualViewport.removeEventListener("resize", _viewport_resized)
			window.visualViewport.removeEventListener("scroll", _viewport_resized)


func _setup_appearance() -> void:
	_appearance.restore()
	_nickname.text = _appearance.nickname
	_nickname.text_changed.connect(_save_nickname_edit)
	_nickname.text_submitted.connect(_finalize_nickname.unbind(1))
	_nickname.focus_exited.connect(_finalize_nickname)

	var group := ButtonGroup.new()
	for id: String in Appearance.SHIRTS:
		var swatch := Button.new()
		swatch.accessibility_name = Appearance.SHIRTS[id][0]
		swatch.custom_minimum_size.y = 58
		swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swatch.toggle_mode = true
		swatch.button_group = group
		var normal := _shirts.get_theme_stylebox("normal", "Button").duplicate() as StyleBoxFlat
		normal.bg_color = Appearance.SHIRTS[id][1]
		normal.border_color = Color("#192e20")
		var selected := normal.duplicate() as StyleBoxFlat
		selected.border_color = Color("#fff3d4")
		var focus := _shirts.get_theme_stylebox("focus", "Button").duplicate() as StyleBoxFlat
		focus.set_expand_margin_all(3)
		swatch.add_theme_stylebox_override("normal", normal)
		swatch.add_theme_stylebox_override("hover", normal)
		swatch.add_theme_stylebox_override("pressed", selected)
		swatch.add_theme_stylebox_override("hover_pressed", selected)
		swatch.add_theme_stylebox_override("focus", focus)
		swatch.set_pressed_no_signal(id == _appearance.shirt)
		swatch.pressed.connect(_select_shirt.bind(id))
		_shirts.add_child(swatch)


func _setup_web_accessibility() -> void:
	# The Web canvas does not export Godot's accessible controls to the browser.
	# Expose the appearance controls without adding a second visible menu or tab order.
	JavaScriptBridge.eval("""window.battleBuildersAppearanceControls = {create(edit, names) {
		const controls = document.createElement('div');
		controls.setAttribute('role', 'group');
		controls.setAttribute('aria-label', 'Uiterlijk');
		controls.style.cssText = 'position:fixed;left:0;top:0;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)';
		const nickname = document.createElement('input');
		nickname.setAttribute('aria-label', 'Bijnaam');
		nickname.autocomplete = 'off';
		nickname.tabIndex = -1;
		nickname.addEventListener('input', () => edit('input', nickname.value));
		nickname.addEventListener('blur', () => edit('finish', nickname.value));
		nickname.addEventListener('keydown', event => {
			if (event.key === 'Enter' && !event.isComposing) {
				event.preventDefault();
				edit('finish', nickname.value);
			}
		});
		controls.append(nickname);
		const shirts = new Map(JSON.parse(names).map(([id, name]) => {
			const swatch = document.createElement('button');
			swatch.textContent = name;
			swatch.tabIndex = -1;
			swatch.addEventListener('click', () => edit('shirt', id));
			controls.append(swatch);
			return [id, swatch];
		}));
		const status = document.createElement('span');
		status.setAttribute('role', 'status');
		controls.append(status);
		document.body.append(controls);
		return {
			setNickname: value => { nickname.value = value; },
			setShirt: selected => {
				for (const [id, swatch] of shirts) swatch.setAttribute('aria-pressed', id === selected);
			},
			setInvalid: message => { status.textContent = message; },
			show: visible => { controls.hidden = !visible; },
			contains: element => controls.contains(element),
			remove: () => controls.remove()
		};
	}}""")
	var bridge := JavaScriptBridge.get_interface("battleBuildersAppearanceControls")
	var names := []
	for id: String in Appearance.SHIRTS:
		names.append([id, Appearance.SHIRTS[id][0]])
	_accessible_edit = JavaScriptBridge.create_callback(_on_accessible_edit)
	_appearance_accessibility = bridge.create(_accessible_edit, JSON.stringify(names))
	_appearance_accessibility.setNickname(_nickname.text)
	_appearance_accessibility.setShirt(_appearance.shirt)


func _on_accessible_edit(arguments: Array) -> void:
	var value: String = arguments[1]
	match arguments[0]:
		"shirt":
			var swatch := _shirts.get_child(Appearance.SHIRTS.keys().find(value)) as Button
			swatch.button_pressed = true
			_select_shirt(value)
		"input", "finish":
			_nickname.text = value
			if arguments[0] == "finish":
				_finalize_nickname()
			else:
				_save_nickname_edit(value)


func _save_nickname_edit(text: String) -> void:
	if _appearance_accessibility != null:
		_appearance_accessibility.setNickname(text)
	var valid := Appearance.usable_nickname(text)
	if not valid.is_empty():
		_appearance.nickname = valid
		_appearance.save()
		if _status.text == NICKNAME_INVALID:
			_show_status("")
			if _appearance_accessibility != null:
				_appearance_accessibility.setInvalid("")


func _on_nickname_paste(arguments: Array) -> void:
	if not _nickname.has_focus():
		return
	var event: JavaScriptObject = arguments[0]
	if _appearance_accessibility.contains(event.target):
		return
	event.preventDefault()
	event.stopImmediatePropagation()
	if _nickname_paste_success == null:
		_insert_nickname_clipboard_text(event.clipboardData.getData("text/plain"))


func _nickname_clipboard_read(arguments: Array) -> void:
	_nickname_paste_success = null
	_nickname_paste_failure = null
	if _nickname.has_focus():
		_insert_nickname_clipboard_text(str(arguments[0]))


func _nickname_clipboard_failed(_arguments: Array) -> void:
	_nickname_paste_success = null
	_nickname_paste_failure = null


func _insert_nickname_clipboard_text(text: String) -> void:
	if _nickname.has_selection():
		var selection_start := _nickname.get_selection_from_column()
		_nickname.delete_text(selection_start, _nickname.get_selection_to_column())
		_nickname.caret_column = selection_start
	_nickname.insert_text_at_caret(text)
	_save_nickname_edit(_nickname.text)


func _finalize_nickname() -> void:
	var text := _nickname.text
	var valid := Appearance.usable_nickname(text)
	if text.strip_edges().is_empty():
		valid = _appearance.suggestion
	if not valid.is_empty():
		_save_nickname_edit(valid)
	else:
		_show_status(NICKNAME_INVALID)
	_nickname.text = _appearance.nickname
	if _appearance_accessibility != null:
		_appearance_accessibility.setNickname(_nickname.text)
		_appearance_accessibility.setInvalid(NICKNAME_INVALID if valid.is_empty() else "")


func _select_shirt(id: String) -> void:
	_appearance.shirt = id
	_appearance.save()
	if _appearance_accessibility != null:
		_appearance_accessibility.setShirt(id)


func _fit_visible_menu(_arguments: Array) -> void:
	# Mobile browsers can shrink only the visual viewport for their keyboard.
	# Convert the clipped part of the canvas to design pixels, not tap targets.
	var clipped: float = JavaScriptBridge.eval("""(() => {
		const canvas = document.getElementById('canvas').getBoundingClientRect();
		const visibleBottom = visualViewport.offsetTop + visualViewport.height;
		return canvas.height > 0 ? Math.max(0, canvas.bottom - visibleBottom) / canvas.height : 0;
	})()""")
	_scroll.offset_bottom = -12.0 - clipped * get_viewport().get_visible_rect().size.y
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit and _scroll.is_ancestor_of(focused):
		_scroll.ensure_control_visible.call_deferred(focused)


func _start_game() -> void:
	_request("create")


func _continue_game() -> void:
	_request("invite", _last_invite)


func _join_page_invite() -> void:
	_request("invite", _page_invite)


func _code_changed(value: String, field: LineEdit) -> void:
	if _editing_code:
		return
	_editing_code = true
	var uppercase := value.to_upper()
	if uppercase != value:
		var caret := value.left(field.caret_column).to_upper().length()
		field.text = uppercase
		field.caret_column = caret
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
	if _appearance_accessibility.contains(event.target):
		return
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
	_finalize_nickname()
	_busy = true
	_join_kind = kind
	_requested_invite = invitation
	if _status.text != NICKNAME_INVALID:
		_show_status("Verbinding maken…")
	MultiplayerRelay.open_game(kind, invitation, {
		"nickname": _appearance.nickname, "shirt": _appearance.shirt,
	})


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
	if not OS.has_feature("web"):
		_open_world(snapshot)
		return
	# Admission replaces a prior connection using this browser ticket. Wait
	# for that tab to stop writing before reading or settling the saved action.
	_backpack_claimed = JavaScriptBridge.create_callback(_open_world_after_claim.bind(snapshot))
	var bridge := JavaScriptBridge.get_interface("battleBuildersBackpack")
	_backpack_claim = bridge.claim(BackpackSave.STORAGE_PREFIX + snapshot.invite, _backpack_claimed)


func _open_world_after_claim(_arguments: Array, snapshot: Dictionary) -> void:
	_open_claimed_world.call_deferred(snapshot)


func _open_claimed_world(snapshot: Dictionary) -> void:
	if _backpack_claim != null:
		_backpack_claimed = null
		_open_world(snapshot)


func _queue_world_update(update: Callable) -> void:
	# Keep reliable changes that arrive after admission while another tab
	# is releasing the backpack. Movement continues to arrive periodically.
	if _backpack_claim != null and not is_instance_valid(_active_game):
		_world_updates.append(update)


func _open_world(snapshot: Dictionary) -> void:
	_busy = false
	_last_invite = snapshot.invite
	_remember_last(_last_invite)
	_continue.show()
	_menu.hide()
	if _appearance_accessibility != null:
		_appearance_accessibility.show(false)

	var backpack := BackpackSave.new()
	var persistent := backpack.restore(_last_invite)
	if persistent:
		_backpacks.erase(_last_invite)
	else:
		backpack = _backpacks.get(_last_invite, backpack)
		_backpacks[_last_invite] = backpack
	_active_game = GAME.instantiate()
	_active_game.room_snapshot = snapshot
	_active_game.backpack = backpack
	add_child(_active_game)
	for update in _world_updates:
		update.call()
	_world_updates.clear()
	if OS.has_feature("web") and not persistent:
		_active_game.resource_hud.show_message("Je rugzak wordt niet bewaard als je dit tabblad sluit.")
	_copy_button.text = MultiplayerRelay.format_code(snapshot.code)
	_hud.show()


func _copy_invite() -> void:
	if not OS.has_feature("web"):
		var copied := false
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			DisplayServer.clipboard_set(_copy_button.text)
			copied = DisplayServer.clipboard_get() == _copy_button.text
		_show_copy_feedback("Code gekopieerd" if copied else "Kopiëren mislukt")
		return
	if _copy_success != null:
		return
	var clipboard: JavaScriptObject = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		_show_copy_feedback("Link kopiëren mislukt")
		return
	var window := JavaScriptBridge.get_interface("window")
	var url := str(window.location.origin) + str(window.location.pathname) + "?game=" + _last_invite
	_copy_success = JavaScriptBridge.create_callback(_copied.bind(_copy_session, true))
	_copy_failure = JavaScriptBridge.create_callback(_copied.bind(_copy_session, false))
	var promise: JavaScriptObject = clipboard.writeText(url)
	promise.then(_copy_success, _copy_failure)


func _copied(_arguments: Array, session: int, success: bool) -> void:
	if session != _copy_session:
		return
	_copy_success = null
	_copy_failure = null
	_show_copy_feedback("Link gekopieerd" if success else "Link kopiëren mislukt")


func _show_copy_feedback(message: String) -> void:
	_copy_message.text = message
	_copy_feedback.show()
	_copy_timer.start()


func _leave_game() -> void:
	_close_game()
	MultiplayerRelay.close_connection()
	_show_status("")


func _disconnected() -> void:
	_close_game()
	_busy = false
	_show_status("Verbinding verbroken. Kies ‘Laatste spel hervatten’ om opnieuw te verbinden.")


func _close_game() -> void:
	_world_updates.clear()
	if is_instance_valid(_active_game):
		remove_child(_active_game)
		_active_game.queue_free()
		_active_game = null
	if _backpack_claim != null:
		_backpack_claim.release()
		_backpack_claim = null
		_backpack_claimed = null
	_copy_session += 1
	_copy_success = null
	_copy_failure = null
	_copy_timer.stop()
	_copy_feedback.hide()
	_hud.hide()
	_menu.show()
	if _appearance_accessibility != null:
		_appearance_accessibility.show(true)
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
