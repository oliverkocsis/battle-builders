@tool
class_name TrailSlime
extends CharacterBody2D

enum Phase { IDLE, CHASE, WARNING, JUMP, EXIT, GONE }

@export_range(1, 20) var max_hearts := 5
@export var chase_range := 250.0
@export var chase_speed := 75.0
@export var jump_range := 66.0
@export var jump_standoff := 14.0
@export var warning_seconds := 1.55
@export var jump_seconds := 0.28
@export var jump_cooldown := 3.0
@export var landing_radius := 23.0
@export var attack_damage := 1
@export var exit_seconds := 0.78
@export var return_seconds := 60.0
@export var reward_coins := 5

var spawn: Vector2
var hearts: int
var phase: Phase = Phase.IDLE
var hitters: Dictionary[String, bool] = {}
var attack_peer := 0
var landing := Vector2.ZERO
var takeoff := Vector2.ZERO
var remaining := 0.0
var cooldown := 0.0
var route_timer := 0.0
var route: Array[Vector2i] = []
var route_goal := Vector2i.ZERO
var route_revision := -1
var next_position: Vector2
var _hit_flash := 0.0
var _clock := 0.0
var _interpolate := false


func _ready() -> void:
	spawn = global_position
	hearts = max_hearts
	next_position = spawn
	set_process(not Engine.is_editor_hint())


func active() -> bool:
	return phase < Phase.EXIT


func set_phase(value: Phase, seconds: float = 0.0) -> void:
	phase = value
	remaining = seconds
	collision_layer = 4 if active() else 0


func network_state() -> Array:
	return [global_position, phase, hearts, remaining, landing]


func apply_network_state(state: Array, snap: bool = false) -> void:
	if state[2] < hearts:
		_hit_flash = 0.18
	if snap or global_position.distance_to(state[0]) > 120.0 or phase >= Phase.EXIT or state[1] >= Phase.EXIT:
		global_position = state[0]
	next_position = state[0]
	_interpolate = true
	set_phase(state[1], state[3])
	hearts = state[2]
	landing = state[4]


func _process(delta: float) -> void:
	if _interpolate:
		global_position = global_position.lerp(next_position, minf(delta * 22.0, 1.0))
		remaining = maxf(0.0, remaining - delta)
	_clock += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	queue_redraw()


func _draw() -> void:
	if phase == Phase.GONE:
		return
	if phase == Phase.WARNING:
		var mark := to_local(landing)
		draw_circle(mark, landing_radius, Color(1.0, 0.76, 0.24, 0.26))
		draw_arc(mark, landing_radius, 0, TAU, 32, Color("#fff1a7"), 2, true)
		draw_line(mark + Vector2(-6, -6), mark + Vector2(6, 6), Color("#fff1a7"), 2)
		draw_line(mark + Vector2(6, -6), mark + Vector2(-6, 6), Color("#fff1a7"), 2)
		var caption := Vector2(-42, -46)
		ThemeDB.fallback_font.draw_string_outline(get_canvas_item(), caption, "SPRONG!",
			HORIZONTAL_ALIGNMENT_CENTER, 84, 16, 5, Color("#533347"))
		draw_string(ThemeDB.fallback_font, caption, "SPRONG!", HORIZONTAL_ALIGNMENT_CENTER, 84, 16, Color("#fff1a7"))
	var rise := 0.0
	var squash := Vector2.ONE
	if phase == Phase.IDLE:
		rise = maxf(0.0, sin(_clock * 2.8)) * 3.0
	elif phase == Phase.WARNING:
		squash = Vector2(1.17, 0.66 + 0.06 * sin(_clock * 25.0))
	elif phase == Phase.JUMP:
		rise = sin(PI * (1.0 - remaining / jump_seconds)) * 21.0
	elif phase == Phase.EXIT:
		var progress := 1.0 - remaining / exit_seconds
		if progress > 0.54:
			_draw_puff((progress - 0.54) / 0.46)
			return
		squash = Vector2(1.15, 0.7) if progress < 0.20 else Vector2(0.92, 1.08)
		rise = sin(PI * clampf((progress - 0.20) / 0.44, 0, 1)) * 18.0
	draw_set_transform(Vector2(0, -rise - 8), 0.0, squash)
	draw_circle(Vector2.ZERO, 15, Color("#602734"))
	var red := Color("#ffaaa0") if _hit_flash > 0 else Color("#ed5555")
	draw_circle(Vector2(0, -1), 13, red)
	draw_circle(Vector2(-6, -10), 3, Color("#ff8c77"))
	draw_rect(Rect2(-8, 3, 16, 9 if phase == Phase.EXIT else 6), Color("#702a42"))
	draw_rect(Rect2(-5, 3, 4, 5), Color("#fff0d3"))
	draw_rect(Rect2(1, 3, 4, 5), Color("#fff0d3"))
	for eye in [-7, 7]:
		draw_circle(Vector2(eye, -5), 6, Color("#392a42"))
		draw_circle(Vector2(eye, -5), 4, Color("#fff0d3"))
		draw_rect(Rect2(eye, -6, 2, 4), Color("#392a42"))
	draw_rect(Rect2(-2, -6, 4, 2), Color("#392a42"))
	draw_set_transform(Vector2.ZERO)
	if phase in [Phase.CHASE, Phase.WARNING, Phase.JUMP]:
		var bar := Rect2(-16, -33, 32, 5)
		draw_rect(bar, Color("#392a42"))
		bar.size.x *= float(hearts) / max_hearts
		draw_rect(bar.grow(-1), Color("#ff9d8b"))


func _draw_puff(progress: float) -> void:
	var cloud := Color(1.0, 0.96, 0.82, 1.0 - progress)
	for index in 6:
		var offset := Vector2.from_angle(index * TAU / 6.0) * (4.0 + 19.0 * progress)
		draw_circle(Vector2(0, -8) + offset, 7.0 + 3.0 * progress, cloud)
