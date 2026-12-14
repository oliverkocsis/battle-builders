extends CanvasLayer

signal challenge_requested
signal answered(accepted: bool)

@onready var card: PanelContainer = $Center/Card
@onready var caption: Label = $Center/Card/Stack/Caption
@onready var detail: Label = $Center/Card/Stack/Detail
@onready var challenge_button: Button = $Center/Card/Stack/Buttons/Challenge
@onready var accept_button: Button = $Center/Card/Stack/Buttons/Accept
@onready var decline_button: Button = $Center/Card/Stack/Buttons/Decline
@onready var close_button: Button = $Center/Card/Stack/Buttons/Close

var mode := ""
var touch := false
var _issue_until := 0


func _ready() -> void:
	challenge_button.pressed.connect(challenge_requested.emit)
	accept_button.pressed.connect(answered.emit.bind(true))
	decline_button.pressed.connect(answered.emit.bind(false))
	close_button.pressed.connect(set_mode.bind(""))
	set_mode("")


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if mode == "nearby" and event.is_action_pressed("challenge_friend"):
		challenge_requested.emit()
	elif mode == "invite" and event.is_action_pressed("ui_accept"):
		answered.emit(true)
	elif mode == "invite" and event.is_action_pressed("ui_cancel"):
		answered.emit(false)
	elif mode == "result" and event.is_action_pressed("ui_accept"):
		set_mode("")
	else:
		return
	get_viewport().set_input_as_handled()


func set_mode(value: String, title: String = "") -> void:
	mode = value
	_issue_until = 0
	card.visible = not value.is_empty()
	caption.text = title
	caption.visible = value == "arena" or not title.is_empty()
	detail.visible = value == "arena"
	challenge_button.visible = value == "nearby"
	accept_button.visible = value == "invite"
	decline_button.visible = value == "invite"
	close_button.visible = value == "result"
	update_labels()


func update_labels() -> void:
	if _issue_until == 0:
		detail.text = "Houten hamer · Actie: bonk · Zet: muur" if touch else "Houten hamer · %s: bonk · %s: zet muur" % [
			KeyHelp.key_name("interact"), KeyHelp.key_name("place_building"),
		]
	challenge_button.text = "Daag uit" if touch else "Daag uit [%s]" % KeyHelp.key_name("challenge_friend")
	accept_button.text = "Accepteren" if touch else "Accepteren [Enter]"
	decline_button.text = "Weigeren" if touch else "Weigeren [Esc]"


func set_clock(remaining: int, dazed: bool) -> void:
	if _issue_until > 0 and Time.get_ticks_msec() >= _issue_until:
		_issue_until = 0
		update_labels()
	var seconds := ceili(remaining / 1000.0)
	caption.text = "%d:%02d  ·  %s" % [seconds / 60, seconds % 60,
		"Versuft!" if dazed else "Trap Your Friend"]


func show_issue(message: String) -> void:
	_issue_until = Time.get_ticks_msec() + 2600
	detail.text = message
