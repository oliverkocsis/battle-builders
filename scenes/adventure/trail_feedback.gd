extends Node2D

var target: ActionTarget
var _effects: Array[Dictionary] = []
var _sounds: Dictionary[String, AudioStreamWAV] = {}


func _ready() -> void:
	_sounds = {"pop": _make_sound(false), "coin": _make_sound(true)}


func play(kind: String, point: Vector2, direction: Vector2, tint: Color) -> void:
	play_sound("pop" if kind in ["duel_puff", "duel_return"] else kind, point)
	_effects.append({"kind": kind, "point": point, "direction": direction, "tint": tint, "time": 0.0})


func _process(delta: float) -> void:
	for effect in _effects:
		effect.time += delta
	while not _effects.is_empty() and _effects.front().time >= 0.55:
		_effects.pop_front()
	queue_redraw()


func _draw() -> void:
	if target != null and target.kind != "dismantle":
		var point := to_local(target.point)
		draw_arc(point, 11, 0, TAU, 30, Color("#403245"), 4, true)
		draw_arc(point, 11, 0, TAU, 30, Color("#e0fff3"), 2, true)
		draw_colored_polygon(PackedVector2Array([
			point + Vector2(-4, 13), point + Vector2(4, 13), point + Vector2(0, 7)
		]), Color("#e0fff3"))
	for effect in _effects:
		var point := to_local(effect.point)
		var fade: float = 1.0 - effect.time / 0.55
		var ink := Color(1.0, 0.91, 0.63, fade)
		match effect.kind:
			"swing":
				if effect.time < 0.22:
					var angle: float = effect.direction.angle()
					var tip := point + Vector2.from_angle(angle - 1.2 + effect.time * 10) * 28
					draw_arc(point, 26, angle - 1.2, angle + 1.2, 14, ink, 2, true)
					draw_line(point + effect.direction * 9, tip, Color("#a56d46"), 3)
					draw_line(tip - effect.direction.orthogonal() * 6, tip + effect.direction.orthogonal() * 6, effect.tint, 7)
			"bonk":
				draw_string(ThemeDB.fallback_font, point + Vector2(-24, -23 - 13 * (1 - fade)),
					"BONK!", HORIZONTAL_ALIGNMENT_CENTER, 48, 14, ink)
			"pop":
				var caption := point + Vector2(-32, -40 - 10 * (1 - fade))
				ThemeDB.fallback_font.draw_string_outline(get_canvas_item(), caption, "Weg!",
					HORIZONTAL_ALIGNMENT_CENTER, 64, 15, 5, Color(0.25, 0.17, 0.25, fade))
				draw_string(ThemeDB.fallback_font, caption, "Weg!", HORIZONTAL_ALIGNMENT_CENTER, 64, 15, ink)
			"duel_puff", "duel_return":
				for index in 6:
					var direction := Vector2.from_angle(index * TAU / 6.0)
					var cloud := point - Vector2(0, 5) + direction * (5.0 + (1.0 - fade) * 24)
					draw_circle(cloud, 4.0 + fade * 4.0, Color(1.0, 0.95, 0.82, fade), true, -1.0, true)
			"return":
				draw_arc(point - Vector2(0, 7), 5 + 15 * (1 - fade), 0, TAU, 20, ink, 2, true)


func play_sound(kind: String, point: Vector2) -> void:
	if not _sounds.has(kind):
		return
	var audio := AudioStreamPlayer2D.new()
	audio.position = to_local(point)
	audio.max_distance = 520
	audio.volume_db = -12
	audio.stream = _sounds[kind]
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()


# Two short original, synthesized cues; no dependency on external audio assets.
func _make_sound(is_coin: bool) -> AudioStreamWAV:
	const RATE := 22050
	var frames := int(RATE * (0.18 if is_coin else 0.12))
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var angle := 0.0
	for frame in frames:
		var time := float(frame) / RATE
		var progress := float(frame) / frames
		var frequency := (660.0 if progress < 0.45 else 990.0) if is_coin else lerpf(540.0, 150.0, progress)
		angle += TAU * frequency / RATE
		var envelope := minf(1.0, time * 220.0) * pow(1.0 - progress, 1.8)
		pcm.encode_s16(frame * 2, int(sin(angle) * envelope * 23000.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = pcm
	return sound
