@tool
class_name TrailSlime
extends CharacterBody2D

enum Phase { IDLE, CHASE, WARNING, JUMP, EXIT, GONE }
# Frame order in the Art sprite sheet.
enum Pose { BLOB, BRACE, PUDDLE, SPRING, STARTLED, PUFF, BLOOM, WISPS }

const PUFF_START := 0.54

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

@onready var _art: Sprite2D = $Art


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
	if snap or state[1] >= Phase.EXIT:
		_hit_flash = 0.0
	elif state[2] < hearts:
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
	_update_art()
	queue_redraw()


func _update_art() -> void:
	_art.visible = phase != Phase.GONE
	var pose := Pose.BLOB
	var rise := 0.0
	var tint := Color.WHITE
	match phase:
		Phase.CHASE:
			if fmod(_clock, 0.42) < 0.10:
				pose = Pose.BRACE
		Phase.WARNING:
			pose = Pose.BRACE if remaining > warning_seconds * 0.80 else Pose.PUDDLE
		Phase.JUMP:
			pose = Pose.SPRING
			rise = sin(PI * (1.0 - remaining / jump_seconds)) * 21.0
		Phase.EXIT:
			var progress := 1.0 - remaining / exit_seconds
			if progress < PUFF_START:
				pose = Pose.STARTLED
				rise = sin(PI * clampf((progress - 0.12) / (PUFF_START - 0.12), 0.0, 1.0)) * 11.0
			else:
				var spread := (progress - PUFF_START) / (1.0 - PUFF_START)
				if spread < 0.24:
					pose = Pose.PUFF
				elif spread < 0.62:
					pose = Pose.BLOOM
				else:
					pose = Pose.WISPS
					tint.a = 1.0 - smoothstep(0.62, 1.0, spread)
	if _hit_flash > 0.0 and phase < Phase.EXIT:
		tint = Color(1.45, 1.45, 1.45)
	_art.frame = pose
	_art.position.y = -roundf(rise)
	_art.self_modulate = tint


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
	if phase < Phase.EXIT or _art.frame == Pose.STARTLED:
		var half_width := 6.0 if phase == Phase.JUMP else 13.0
		var shadow := Color(0.12, 0.14, 0.20, 0.30)
		draw_rect(Rect2(-half_width, -1, half_width * 2, 3), shadow)
		draw_rect(Rect2(2 - half_width, 2, half_width * 2 - 4, 2), shadow)
	if phase in [Phase.CHASE, Phase.WARNING, Phase.JUMP]:
		var bar := Rect2(-16, _art.position.y - 33, 32, 5)
		draw_rect(bar, Color("#392a42"))
		bar.size.x *= float(hearts) / max_hearts
		draw_rect(bar.grow(-1), Color("#ff9d8b"))
