class_name AmbientBiomeCanvas
extends Control
## Living 60 FPS ambient atmosphere behind gameplay boards:
## Chapter-colored floating fireflies, rising crystal healing bubbles,
## electric Golden-Rainbow Fever Aurora border, and clutch low-move/HP heartbeat vignette.

const BIOME_PALETTES := [
	[Color(1.0, 0.90, 0.42), Color(0.38, 0.98, 0.72)], # Ch 1 Dawn Tropics
	[Color(0.40, 0.96, 1.00), Color(0.68, 1.00, 0.84)], # Ch 2 Crystal Lagoon
	[Color(0.56, 1.00, 0.52), Color(1.00, 0.92, 0.44)], # Ch 3 Emerald Canopy
	[Color(1.0, 0.68, 0.36), Color(1.0, 0.92, 0.50)], # Ch 4 Sunset Canyon
	[Color(0.76, 0.62, 1.00), Color(0.46, 0.92, 1.00)], # Ch 5 Starlight Caverns
	[Color(1.0, 0.56, 0.74), Color(1.0, 0.92, 0.56)], # Ch 6 Blossom Valley
	[Color(0.42, 0.98, 0.88), Color(0.92, 0.98, 0.52)], # Ch 7 Breeze Highlands
	[Color(1.0, 0.82, 0.34), Color(0.48, 0.96, 0.76)], # Ch 8 Golden Oasis
	[Color(0.62, 0.86, 1.00), Color(0.88, 0.66, 1.00)], # Ch 9 Aurora Peaks
	[Color(1.0, 0.92, 0.44), Color(1.0, 0.52, 0.68)]  # Ch 10 Royal Sanctuary
]

var biome_chapter: int = 1
var fever_active: bool = false
var danger_active: bool = false
var hype_flash_timer: float = 0.0
var _time: float = 0.0
var _motes: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 40040
	_init_motes()


func _init_motes() -> void:
	_motes.clear()
	for i in range(26):
		_motes.append({
			"nx": _rng.randf_range(0.03, 0.97),
			"ny": _rng.randf_range(0.04, 0.96),
			"vy": _rng.randf_range(0.016, 0.042),
			"amp": _rng.randf_range(0.012, 0.035),
			"freq": _rng.randf_range(1.4, 3.2),
			"phase": _rng.randf_range(0.0, TAU),
			"rad": _rng.randf_range(3.5, 9.5),
			"is_bubble": (i % 3) == 0
		})


func trigger_hype_aura(duration_sec: float = 1.4) -> void:
	hype_flash_timer = maxf(hype_flash_timer, duration_sec)
	if DisplayServer.get_name() != "headless":
		queue_redraw()


func set_biome_chapter(ch: int) -> void:
	biome_chapter = clampi(ch, 1, 10)
	if DisplayServer.get_name() != "headless":
		queue_redraw()


func _process(delta: float) -> void:
	if not visible or DisplayServer.get_name() == "headless":
		return
	if GameManager.is_reduce_motion():
		if hype_flash_timer > 0.0:
			hype_flash_timer = maxf(0.0, hype_flash_timer - delta)
			queue_redraw()
		return
	_time += delta
	if hype_flash_timer > 0.0:
		hype_flash_timer = maxf(0.0, hype_flash_timer - delta)
	for m in _motes:
		var ny := float(m["ny"]) - float(m["vy"]) * delta * (2.1 if fever_active else 1.0)
		if ny < -0.04:
			ny = 1.04
		m["ny"] = ny
	queue_redraw()


func _draw() -> void:
	var sz := size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var pal: Array = BIOME_PALETTES[(clampi(biome_chapter, 1, 10) - 1) % BIOME_PALETTES.size()]
	var c0: Color = pal[0]
	var c1: Color = pal[1]
	var reduce := GameManager.is_reduce_motion()

	if not reduce:
		for i in range(_motes.size()):
			var m: Dictionary = _motes[i]
			var ph := _time * float(m["freq"]) + float(m["phase"])
			var px := (float(m["nx"]) + sin(ph) * float(m["amp"])) * sz.x
			var py := float(m["ny"]) * sz.y
			var pulse := 0.45 + 0.45 * sin(ph * 1.35)
			var base_c: Color = Color.from_hsv(fmod(_time * 0.35 + float(i) * 0.08, 1.0), 0.72, 1.0) if fever_active else (c0 if (i % 2 == 0) else c1)
			var r := float(m["rad"]) * (1.28 if fever_active else 1.0)
			if bool(m["is_bubble"]):
				draw_arc(Vector2(px, py), r * 1.15, 0.0, TAU, 16, Color(base_c.r, base_c.g, base_c.b, 0.32 * pulse), 2.0)
				draw_circle(Vector2(px - r * 0.32, py - r * 0.32), r * 0.28, Color(1.0, 1.0, 1.0, 0.38 * pulse))
			else:
				draw_circle(Vector2(px, py), r * 1.6, Color(base_c.r, base_c.g, base_c.b, 0.14 * pulse))
				draw_circle(Vector2(px, py), r * 0.68, Color(1.0, 0.98, 0.86, 0.56 * pulse))

	# Fever / Ultra-Hype Golden-Rainbow Perimeter Aurora Frame!
	if fever_active or hype_flash_timer > 0.0:
		var strength := 1.0 if fever_active else clampf(hype_flash_timer / 0.9, 0.0, 1.0)
		var beat := (0.62 + 0.38 * sin(_time * 8.5)) if not reduce else 0.75
		var hue := fmod(_time * 0.28, 1.0)
		var aura_col := Color.from_hsv(hue, 0.68, 1.0, 0.34 * strength * beat)
		var gold_col := Color(1.0, 0.88, 0.28, 0.52 * strength * beat)
		draw_rect(Rect2(Vector2(3, 3), sz - Vector2(6, 6)), gold_col, false, 10.0)
		draw_rect(Rect2(Vector2(10, 10), sz - Vector2(20, 20)), aura_col, false, 7.0)
	elif danger_active:
		# Clutch low-moves / critical HP heartbeat border pulse!
		var hb := (0.35 + 0.45 * absf(sin(_time * 5.2))) if not reduce else 0.42
		var dcol := Color(1.0, 0.20, 0.24, 0.36 * hb)
		draw_rect(Rect2(Vector2(4, 4), sz - Vector2(8, 8)), dcol, false, 9.0)
