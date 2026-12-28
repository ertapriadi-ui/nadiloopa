class_name NadiMergeGame
extends Control
## Nadi Merge (2D Suika-Style Organ Evolution Jar — v3.4.0 XL Edition):
## Sub-stepped 2D circle physics inside a glossy Sanctuary Jar, 7-tier organ evolution
## (Muscle -> Stomach -> Kidneys -> Lungs -> Pancreas -> Brain -> Golden Heart!),
## Antioxidant Fruit evolution catalyst, adjacent Toxin purification, and 8s Zona Harmoni.

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const TIERS: Array[String] = ["muscle", "stomach", "kidneys", "lungs", "liver", "brain", "heart"]
const TIER_BASE_RATIOS: Array[float] = [0.092, 0.115, 0.140, 0.168, 0.200, 0.236, 0.278]
const GRAVITY_PX: float = 2180.0
const DROP_COOLDOWN_SEC: float = 0.30
const OVERFLOW_GRACE_SEC: float = 2.2
const OVERFLOW_GRACE_SEC_LATE: float = 1.6 # v4.2.0: tighter overflow grace from level 5
const OVERFLOW_GRACE_LATE_FROM_LEVEL: int = 5
const LEVEL_UP_CLEAR_MAX_TIER: int = 3 # v4.2.0: level-up clears organ balls of tier <= 3 (was <= 1)
const COMBO_MULT_MAX_STEPS: int = 4 # v4.2.0: combo multiplier caps at 1 + 0.25 * 4 = 2.0x
const FEVER_DURATION_SEC: float = 8.0
const TOXIN_SPRITES: Array[String] = ["overload", "overload_soda", "overload_snack", "overload_smoke"]

const TIER_COLORS := [
	Color(0.96, 0.36, 0.68),
	Color(1.0, 0.58, 0.30),
	Color(1.0, 0.72, 0.28),
	Color(0.32, 0.90, 0.98),
	Color(1.0, 0.88, 0.26),
	Color(0.78, 0.52, 1.0),
	Color(1.0, 0.34, 0.48)
]

const TILE_TEXTURE_PATHS := {
	"muscle": "res://assets/sprites/tiles/organ_muscle.png",
	"muscle_happy": "res://assets/sprites/tiles/organ_muscle_happy.png",
	"stomach": "res://assets/sprites/tiles/organ_stomach.png",
	"stomach_happy": "res://assets/sprites/tiles/organ_stomach_happy.png",
	"kidneys": "res://assets/sprites/tiles/organ_kidneys.png",
	"kidneys_happy": "res://assets/sprites/tiles/organ_kidneys_happy.png",
	"lungs": "res://assets/sprites/tiles/organ_lungs.png",
	"lungs_happy": "res://assets/sprites/tiles/organ_lungs_happy.png",
	"liver": "res://assets/sprites/tiles/organ_liver.png",
	"liver_happy": "res://assets/sprites/tiles/organ_liver_happy.png",
	"brain": "res://assets/sprites/tiles/organ_brain.png",
	"brain_happy": "res://assets/sprites/tiles/organ_brain_happy.png",
	"heart": "res://assets/sprites/tiles/organ_heart.png",
	"heart_happy": "res://assets/sprites/tiles/organ_heart_happy.png",
	"bloom": "res://assets/sprites/tiles/special_bloom.png",
	"capsule": "res://assets/sprites/tiles/special_golden_capsule.png",
	"overload": "res://assets/sprites/tiles/special_overload.png",
	"overload_soda": "res://assets/sprites/tiles/special_overload_soda.png",
	"overload_snack": "res://assets/sprites/tiles/special_overload_snack.png",
	"overload_smoke": "res://assets/sprites/tiles/special_overload_smoke.png"
}

var balls: Array[Dictionary] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_ball_id: int = 1

var score: int = 0
var level: int = 1
var level_start_score: int = 0
var level_target_score: int = 1150
var highest_tier_reached: int = 1
var total_merges: int = 0
var toxins_cleared: int = 0
var catalysts_used: int = 0
var drops_count: int = 0
var merge_combo: int = 0
var merge_combo_timer: float = 0.0
var fever_gauge: float = 0.0
var fever_timer: float = 0.0
var fever_triggers: int = 0
var captain_charge: float = 0.0
var bonus_coins_collected: int = 0
var is_game_over: bool = false
var is_paused: bool = false
var pause_on_level_complete: bool = false
var awaiting_next_level: bool = false
var second_wind_used: bool = false
var difficulty: String = "medium"
var _perks: Dictionary = {}
var _fever_max_dur: float = FEVER_DURATION_SEC
var force_animate_in_tests: bool = false

var current_drop: Dictionary = {"kind": "organ", "tier": 0}
var next_drop: Dictionary = {"kind": "organ", "tier": 1}
var drop_x_ratio: float = 0.5
var _drop_cooldown: float = 0.0
var _overflow_warn_ratio: float = 0.0
var _shockwaves: Array[Dictionary] = []
var _anim_time: float = 0.0

# Jar Geometry
var jar_rect: Rect2 = Rect2()
var rim_danger_y: float = 0.0
var drop_spawn_y: float = 0.0
var _fever_bar_rect: Rect2 = Rect2()
var _evo_strip_rect: Rect2 = Rect2()

var _aim_active: bool = false
var _aim_touch_id: int = -1
var _seen_touch_input: bool = false

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_swap: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_assets()
	_build_internal_ui()
	resized.connect(_on_resized)
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_signal("settings_changed"):
		sm.connect("settings_changed", _apply_font_sizes)
	setup_game()


func _exit_tree() -> void:
	_set_fever_audio(false)


func is_fever_active() -> bool:
	return fever_timer > 0.0


func _is_xl_text() -> bool:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "large_text", true))
	return true


func _fs(base_px: int) -> int:
	return base_px + (3 if _is_xl_text() else 0)


func _is_reduce_motion() -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("is_reduce_motion"):
		return bool(gm.call("is_reduce_motion"))
	return false


func _loc_tr(key: String, params: Dictionary = {}) -> String:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm != null and lm.has_method("tr_key"):
		return str(lm.call("tr_key", key, params))
	var fb := key
	for k in params.keys():
		fb = fb.replace("{%s}" % str(k), str(params[k]))
	return fb


func _play_sfx(ev: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", ev, pitch, vol_db)


func _play_combo_scale(step: int) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_combo_scale_sfx"):
		am.call("play_combo_scale_sfx", step, is_fever_active())


func _set_fever_audio(active: bool) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_fever_music_boost"):
		am.call("set_fever_music_boost", active)


func _haptic(ms: int = 14) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("trigger_haptic"):
		gm.call("trigger_haptic", ms)


func _organ_mult() -> float:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_organ_score_multiplier"):
		return float(sm.call("get_organ_score_multiplier"))
	return 1.0


func _load_assets() -> void:
	for k in TILE_TEXTURE_PATHS.keys():
		var p: String = TILE_TEXTURE_PATHS[k]
		if ResourceLoader.exists(p):
			_textures[k] = load(p)
	_font_bold = load("res://assets/fonts/Inter-SemiBold.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-SemiBold.ttf") else ThemeDB.fallback_font


func _make_panel_box(bg: Color, radius: int, border: Color, bw: int, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_ctrl_btn(btn: Button, bg: Color, font_px: int = 34) -> void:
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", font_px)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.10, 0.12, 0.85))
	btn.add_theme_constant_override("outline_size", 5)
	var normal := _make_panel_box(bg, 20, bg.darkened(0.34), 2, 18, 12)
	normal.border_width_bottom = 7
	var hover := _make_panel_box(bg.lightened(0.10), 20, bg.darkened(0.28), 2, 18, 12)
	hover.border_width_bottom = 7
	var pressed := _make_panel_box(bg.darkened(0.10), 20, bg.darkened(0.40), 2, 18, 14)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func _build_internal_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	_board_canvas = Control.new()
	_board_canvas.name = "MergeJarCanvas"
	_board_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.custom_minimum_size = Vector2(0, 460)
	_board_canvas.draw.connect(_draw_canvas)
	_board_canvas.gui_input.connect(_on_canvas_gui_input)
	_board_canvas.resized.connect(_on_resized)
	root_vb.add_child(_board_canvas)

	_vfx = VFXController.new()
	_vfx.name = "VFXController"
	_board_canvas.add_child(_vfx)
	_vfx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_controls_bar = PanelContainer.new()
	_controls_bar.add_theme_stylebox_override("panel", _make_panel_box(Color(0.995, 0.99, 0.965, 0.97), 26, Color(0.92, 0.76, 0.38, 0.92), 4, 18, 10))
	root_vb.add_child(_controls_bar)

	var ctrl_vb := VBoxContainer.new()
	ctrl_vb.add_theme_constant_override("separation", 8)
	_controls_bar.add_child(ctrl_vb)

	_lbl_tip = Label.new()
	_lbl_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_tip.add_theme_font_override("font", _font_bold)
	_lbl_tip.add_theme_color_override("font_color", Color(0.05, 0.25, 0.24))
	ctrl_vb.add_child(_lbl_tip)

	_btn_swap = Button.new()
	_btn_swap.custom_minimum_size = Vector2(0, 88)
	_btn_swap.pressed.connect(func(): swap_drop_items())
	ctrl_vb.add_child(_btn_swap)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(28))
	if is_instance_valid(_btn_swap):
		_style_ctrl_btn(_btn_swap, Color(0.84, 0.46, 0.12), _fs(34))


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("MERGE_TIP")
	_update_swap_label()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _drop_item_name(item: Dictionary) -> String:
	var k := str(item.get("kind", "organ"))
	if k == "catalyst":
		return _loc_tr("TILE_BLOOM")
	var t := clampi(int(item.get("tier", 0)), 0, TIERS.size() - 1)
	return _loc_tr("ORGAN_" + TIERS[t].to_upper())


func _update_swap_label() -> void:
	if is_instance_valid(_btn_swap):
		_btn_swap.text = _loc_tr("MERGE_BTN_SWAP", {"next": _drop_item_name(next_drop)})


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


func _compute_level_delta(lv: int) -> int:
	# v4.2.0: steeper curve (+700 per level instead of +450).
	var base := 1150 if lv <= 1 else (1300 + (lv - 1) * 700)
	# v4.2.0: effort x player score multiplier (difficulty + organ upgrades) so targets cannot be out-scaled
	var mult := OrganPerks.get_target_scale(_perks) if not _perks.is_empty() else OrganPerks.get_difficulty_effort_multiplier(difficulty)
	return maxi(750, int(round(float(base) * mult)))


## v4.2.0: overflow grace shrinks from 2.2s to 1.6s from level 5.
func get_overflow_grace_sec() -> float:
	return OVERFLOW_GRACE_SEC_LATE if level >= OVERFLOW_GRACE_LATE_FROM_LEVEL else OVERFLOW_GRACE_SEC


func setup_game(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var sm := get_node_or_null("/root/SaveManager")
	_perks = OrganPerks.from_save_manager(sm)
	difficulty = str(_perks.get("difficulty", "medium"))
	_fever_max_dur = FEVER_DURATION_SEC + float(_perks.get("lungs_fever_bonus_sec", 0.0))

	balls.clear()
	_shockwaves.clear()
	_next_ball_id = 1
	score = 0
	level = 1
	level_start_score = 0
	level_target_score = _compute_level_delta(1)
	highest_tier_reached = 1
	total_merges = 0
	toxins_cleared = 0
	catalysts_used = 0
	drops_count = 0
	merge_combo = 0
	merge_combo_timer = 0.0
	fever_gauge = 0.0
	fever_timer = 0.0
	fever_triggers = 0
	captain_charge = 0.0
	bonus_coins_collected = 0
	drop_x_ratio = 0.5
	_drop_cooldown = 0.0
	_overflow_warn_ratio = 0.0
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	second_wind_used = false
	_aim_active = false
	_aim_touch_id = -1
	_set_fever_audio(false)

	_recompute_geometry()
	current_drop = {"kind": "organ", "tier": 0}
	next_drop = {"kind": "organ", "tier": 1}
	_update_swap_label()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func clear_balls() -> void:
	balls.clear()


func get_tier_radius(tier: int) -> float:
	var w := maxf(320.0, jar_rect.size.x)
	var idx := clampi(tier, 0, TIER_BASE_RATIOS.size() - 1)
	return w * TIER_BASE_RATIOS[idx] * 0.5


func spawn_ball_direct(kind: String, tier: int, pos: Vector2, toxin_sprite: String = "overload") -> int:
	if jar_rect.size.x <= 10.0:
		_recompute_geometry()
	var bid := _next_ball_id
	_next_ball_id += 1
	var rad := get_tier_radius(tier)
	if kind == "catalyst":
		rad = get_tier_radius(1) * 0.92
	elif kind == "toxin":
		rad = get_tier_radius(1) * 1.02
	balls.append({
		"id": bid,
		"kind": kind,
		"tier": clampi(tier, 0, 6),
		"toxin_sprite": toxin_sprite,
		"pos": pos,
		"vel": Vector2.ZERO,
		"radius": rad,
		"rot": 0.0,
		"age": 0.0,
		"spawn_pop": 0.16,
		"above_rim_sec": 0.0
	})
	return bid


func count_toxins() -> int:
	var n := 0
	for b in balls:
		if str(b.get("kind", "")) == "toxin":
			n += 1
	return n


func _roll_next_drop() -> Dictionary:
	# v4.2.0: catalyst every 12 drops on Medium/Hard (Easy unchanged).
	var cat_every := 7 if difficulty == "easy" else 12
	if drops_count > 0 and drops_count % cat_every == 0:
		return {"kind": "catalyst", "tier": 1}
	var max_spawn_t := mini(3, maxi(1, highest_tier_reached - 1))
	return {"kind": "organ", "tier": rng.randi_range(0, max_spawn_t)}


func swap_drop_items() -> bool:
	if is_game_over or is_paused or awaiting_next_level:
		return false
	var tmp := current_drop.duplicate()
	current_drop = next_drop.duplicate()
	next_drop = tmp
	_play_sfx("tile_select", 1.15, -2.0)
	_haptic(10)
	_update_swap_label()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func drop_current_at_ratio(x_ratio: float = -1.0) -> int:
	if is_game_over or is_paused or awaiting_next_level or _drop_cooldown > 0.0:
		return -1
	if jar_rect.size.x <= 10.0:
		_recompute_geometry()
	if x_ratio >= 0.0:
		drop_x_ratio = clampf(x_ratio, 0.08, 0.92)
	var kind := str(current_drop.get("kind", "organ"))
	var tier := int(current_drop.get("tier", 0))
	var r := get_tier_radius(tier) if kind == "organ" else get_tier_radius(1)
	var px_x := clampf(jar_rect.position.x + jar_rect.size.x * drop_x_ratio, jar_rect.position.x + r + 6.0, jar_rect.end.x - r - 6.0)
	var bid := spawn_ball_direct(kind, tier, Vector2(px_x, drop_spawn_y))
	balls[balls.size() - 1]["vel"] = Vector2(rng.randf_range(-12.0, 12.0), 160.0)

	drops_count += 1
	_drop_cooldown = DROP_COOLDOWN_SEC

	var base_tox_every := 11 if difficulty == "easy" else (8 if difficulty == "medium" else 6)
	var tox_every := maxi(4, base_tox_every - (level - 1))
	var base_max_tox := 2 if difficulty == "easy" else (3 if difficulty == "medium" else 4)
	var max_tox := mini(6, base_max_tox + (level - 1) / 2)
	if drops_count % tox_every == 0 and count_toxins() < max_tox:
		var tox_x := jar_rect.position.x + jar_rect.size.x * (0.24 if drop_x_ratio > 0.5 else 0.76)
		var ts := str(TOXIN_SPRITES[rng.randi_range(0, TOXIN_SPRITES.size() - 1)])
		spawn_ball_direct("toxin", 1, Vector2(tox_x, drop_spawn_y - 24.0), ts)

	current_drop = next_drop.duplicate()
	next_drop = _roll_next_drop()
	_play_sfx("jelly_bounce", 1.04, -1.5)
	_haptic(12)
	_update_swap_label()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return bid


func step_physics(delta: float) -> void:
	if delta <= 0.0 or is_game_over or awaiting_next_level:
		return
	if jar_rect.size.x <= 10.0:
		_recompute_geometry()

	_anim_time += delta
	if _drop_cooldown > 0.0:
		_drop_cooldown = maxf(0.0, _drop_cooldown - delta)
	if merge_combo_timer > 0.0:
		merge_combo_timer = maxf(0.0, merge_combo_timer - delta)
		if merge_combo_timer <= 0.0:
			merge_combo = 0
	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
		if fever_timer <= 0.0:
			_set_fever_audio(false)

	for i in range(_shockwaves.size() - 1, -1, -1):
		_shockwaves[i]["elapsed"] = float(_shockwaves[i]["elapsed"]) + delta
		if float(_shockwaves[i]["elapsed"]) >= float(_shockwaves[i]["duration"]):
			_shockwaves.remove_at(i)

	var sub_steps := 4
	var sub_dt := minf(delta, 0.08) / float(sub_steps)
	for _s in range(sub_steps):
		_physics_substep(sub_dt)

	if score >= level_target_score and not is_game_over and not awaiting_next_level:
		_trigger_level_complete()
		return

	# Fair Overflow Check (2.2s grace, 1.6s from level 5 — only on settled balls age > 0.85s)
	var max_warn := 0.0
	var grace_sec := get_overflow_grace_sec()
	for b in balls:
		b["age"] = float(b["age"]) + delta
		if float(b["spawn_pop"]) > 0.0:
			b["spawn_pop"] = maxf(0.0, float(b["spawn_pop"]) - delta)
		var top_y := (b["pos"] as Vector2).y - float(b["radius"])
		if float(b["age"]) > 0.85 and top_y < rim_danger_y:
			b["above_rim_sec"] = float(b["above_rim_sec"]) + delta
			max_warn = maxf(max_warn, float(b["above_rim_sec"]) / grace_sec)
			if float(b["above_rim_sec"]) >= grace_sec:
				_trigger_game_over("MERGE_REASON_OVERFLOW")
				return
		else:
			b["above_rim_sec"] = maxf(0.0, float(b["above_rim_sec"]) - delta * 2.0)
	_overflow_warn_ratio = clampf(max_warn, 0.0, 1.0)


func _physics_substep(dt: float) -> void:
	var left_x := jar_rect.position.x + 6.0
	var right_x := jar_rect.end.x - 6.0
	var floor_y := jar_rect.end.y - 6.0

	for b in balls:
		var v: Vector2 = b["vel"]
		v.y += GRAVITY_PX * dt
		v *= pow(0.992, dt * 60.0)
		var p: Vector2 = (b["pos"] as Vector2) + v * dt
		var r: float = float(b["radius"])
		b["rot"] = float(b["rot"]) + (v.x / maxf(24.0, r)) * dt * 0.45

		if p.x - r < left_x:
			p.x = left_x + r
			v.x = absf(v.x) * 0.35
		elif p.x + r > right_x:
			p.x = right_x - r
			v.x = -absf(v.x) * 0.35
		if p.y + r > floor_y:
			p.y = floor_y - r
			v.y = -absf(v.y) * 0.22
			v.x *= 0.94

		b["pos"] = p
		b["vel"] = v

	# Pairwise collisions + Anti-Duplication Merge Lock!
	var merged_ids: Dictionary = {}
	var merges_to_apply: Array[Dictionary] = []
	var n := balls.size()
	for i in range(n):
		var a: Dictionary = balls[i]
		var id_a := int(a["id"])
		if merged_ids.has(id_a):
			continue
		for j in range(i + 1, n):
			var b: Dictionary = balls[j]
			var id_b := int(b["id"])
			if merged_ids.has(id_b):
				continue

			var pa: Vector2 = a["pos"]
			var pb: Vector2 = b["pos"]
			var ra := float(a["radius"])
			var rb := float(b["radius"])
			var min_d := ra + rb
			var diff := pb - pa
			var dist_sq := diff.length_squared()
			if dist_sq > min_d * min_d:
				continue

			var ka := str(a["kind"])
			var kb := str(b["kind"])

			# Case 1: Antioxidant Fruit Catalyst upgrades touched Organ!
			if (ka == "catalyst" and kb == "organ") or (kb == "catalyst" and ka == "organ"):
				merged_ids[id_a] = true
				merged_ids[id_b] = true
				var org_ball := b if ka == "catalyst" else a
				merges_to_apply.append({
					"type": "catalyst",
					"pos": org_ball["pos"],
					"new_tier": mini(6, int(org_ball["tier"]) + 1)
				})
				break

			# Case 2: Two identical Organ spheres fuse into next biological tier!
			if ka == "organ" and kb == "organ" and int(a["tier"]) == int(b["tier"]):
				merged_ids[id_a] = true
				merged_ids[id_b] = true
				merges_to_apply.append({
					"type": "merge",
					"pos": (pa + pb) * 0.5,
					"from_tier": int(a["tier"])
				})
				break

			# Case 3: Elastic physical separation & velocity impulse
			var dist := sqrt(maxf(0.0001, dist_sq))
			var norm := (diff / dist) if dist > 0.01 else Vector2(1.0, 0.0)
			var overlap := min_d - dist
			var ma := ra * ra
			var mb := rb * rb
			var m_sum := ma + mb
			pa -= norm * (overlap * (mb / m_sum))
			pb += norm * (overlap * (ma / m_sum))
			a["pos"] = pa
			b["pos"] = pb

			var rel_v: Vector2 = (b["vel"] as Vector2) - (a["vel"] as Vector2)
			var sep_vel := rel_v.dot(norm)
			if sep_vel < 0.0:
				var restitution := 0.24
				var imp := -(1.0 + restitution) * sep_vel / (1.0 / ma + 1.0 / mb)
				var imp_v := norm * imp
				a["vel"] = (a["vel"] as Vector2) - imp_v / ma
				b["vel"] = (b["vel"] as Vector2) + imp_v / mb

	if merged_ids.is_empty():
		return

	for idx in range(balls.size() - 1, -1, -1):
		if merged_ids.has(int(balls[idx]["id"])):
			balls.remove_at(idx)

	for ev in merges_to_apply:
		_execute_merge_event(ev)


func _execute_merge_event(ev: Dictionary) -> void:
	var mpos: Vector2 = ev["pos"]
	var mtype := str(ev["type"])
	total_merges += 1
	merge_combo += 1
	merge_combo_timer = 2.8
	_play_combo_scale(merge_combo)

	var new_tier := 0
	var base_pts := 0
	if mtype == "catalyst":
		catalysts_used += 1
		new_tier = int(ev["new_tier"])
		base_pts = 180 + new_tier * 90
	else:
		var ft := int(ev["from_tier"])
		if ft >= 6:
			# Two Golden Hearts -> Sanctuary Supernova!
			new_tier = -1
			base_pts = 1500
		else:
			new_tier = ft + 1
			base_pts = (ft + 1) * (ft + 2) * 32

	# Purify nearby Villain Toxin spheres within blast radius!
	var blast_r := get_tier_radius(maxi(2, new_tier)) * 1.75 if new_tier >= 0 else jar_rect.size.x
	var purified_now := 0
	for i in range(balls.size() - 1, -1, -1):
		if str(balls[i].get("kind", "")) == "toxin":
			var d := (balls[i]["pos"] as Vector2).distance_to(mpos)
			if d <= blast_r + float(balls[i]["radius"]):
				purified_now += 1
				balls.remove_at(i)
	toxins_cleared += purified_now

	if new_tier >= 0:
		var spawned_id := spawn_ball_direct("organ", new_tier, mpos)
		balls[balls.size() - 1]["vel"] = Vector2(0.0, -90.0)
		var tier_display := new_tier + 1
		if tier_display >= 7 and has_node("/root/SaveManager"):
			get_node("/root/SaveManager").call("unlock_achievement", "ACH_MERGE_GOLD")
		if tier_display > highest_tier_reached:
			highest_tier_reached = tier_display
			if DisplayServer.get_name() != "headless" and is_instance_valid(_vfx) and new_tier >= 3:
				var org_label := _loc_tr("ORGAN_" + TIERS[new_tier].to_upper())
				_vfx.spawn_combo_banner(Vector2(jar_rect.get_center().x, jar_rect.position.y + 110.0), _loc_tr("MERGE_BANNER_EVOLVE", {"organ": org_label}), TIER_COLORS[new_tier])
		var _unused := spawned_id

	if not is_fever_active():
		var gain := (0.22 + (0.28 if new_tier >= 5 or new_tier < 0 else 0.0) + float(purified_now) * 0.12) * float(_perks.get("lungs_fever_gain_mult", 1.0))
		if mtype == "catalyst":
			gain += float(_perks.get("liver_bloom_fever_bonus", 0.0))
		fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
		if fever_gauge >= 1.0 or merge_combo >= 4 or new_tier == 6 or new_tier < 0:
			_ignite_fever_mode()

	var fever_mult := 2.0 if is_fever_active() else 1.0
	var combo_m := 1.0 + float(clampi(merge_combo - 1, 0, COMBO_MULT_MAX_STEPS)) * 0.25
	var tox_unit := 160 + int(_perks.get("muscle_toxin_score_bonus", 0))
	var cat_bonus := int(_perks.get("liver_bloom_score_bonus", 0)) if mtype == "catalyst" else 0
	var pts := int(round(float(base_pts + cat_bonus + purified_now * tox_unit) * combo_m * fever_mult * _organ_mult()))
	score += pts

	var sw_col: Color = TIER_COLORS[clampi(new_tier if new_tier >= 0 else 6, 0, 6)]
	_shockwaves.append({
		"pos": mpos,
		"radius": get_tier_radius(maxi(1, new_tier)) * 1.65,
		"col": sw_col,
		"elapsed": 0.0,
		"duration": 0.28
	})

	var cap_org := str(_perks.get("captain_organ", "heart"))
	var merged_org := TIERS[clampi(new_tier, 0, 6)] if new_tier >= 0 else "heart"
	var ult_gain := (0.34 if new_tier >= 4 or new_tier < 0 else 0.22) * (1.5 if merged_org == cap_org else 1.0)
	captain_charge = clampf(captain_charge + ult_gain, 0.0, 1.0)

	if new_tier < 0 or new_tier >= 4 or merge_combo >= 3:
		var c_earn := 25 if new_tier < 0 else (16 if new_tier >= 4 else 12)
		bonus_coins_collected += c_earn
		bonus_coins_spawned.emit(c_earn, mpos)

	_play_sfx("merge_evolve", minf(1.28, 1.0 + float(maxi(0, new_tier)) * 0.04))
	if new_tier < 0:
		_play_sfx("victory", 1.08)
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_combo_banner(jar_rect.get_center(), _loc_tr("MERGE_BANNER_SUPERNOVA"), Color(1.0, 0.90, 0.28))
			_vfx.spawn_firework_finale(jar_rect, 4)
	elif new_tier >= 4:
		_play_sfx("match_large", 1.10)
	_haptic(24 if new_tier >= 4 else 14)

	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_floating_text(mpos, "+%d" % pts, Color(1.0, 0.94, 0.36), _fs(40))
		if merge_combo >= 2 or new_tier >= 4:
			var h_tier := 5 if (new_tier < 0 or new_tier == 6) else clampi(maxi(merge_combo, new_tier - 1), 1, 5)
			_vfx.spawn_hype_callout(Vector2(jar_rect.get_center().x, maxf(jar_rect.position.y + 140.0, mpos.y - 75.0)), h_tier, "×%d" % merge_combo if merge_combo >= 2 else "")

	_emit_hud()


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0

	# 1. Vaporize all Toxin spheres inside the jar!
	var purified_cnt := 0
	for i in range(balls.size() - 1, -1, -1):
		if str(balls[i].get("kind", "")) == "toxin":
			var tpos: Vector2 = balls[i]["pos"]
			_shockwaves.append({
				"pos": tpos,
				"radius": float(balls[i]["radius"]) * 1.9,
				"col": Color(0.36, 0.98, 0.72),
				"elapsed": 0.0,
				"duration": 0.28
			})
			balls.remove_at(i)
			purified_cnt += 1
	toxins_cleared += purified_cnt

	# 2. Auto-evolve up to 2 lowest-tier Organ balls (+1 Tier!)
	var organ_indices: Array[int] = []
	for i in range(balls.size()):
		if str(balls[i].get("kind", "")) == "organ" and int(balls[i].get("tier", 0)) < 6:
			organ_indices.append(i)
	organ_indices.sort_custom(func(a: int, b: int) -> bool:
		return int(balls[a]["tier"]) < int(balls[b]["tier"])
	)
	var upgraded := 0
	for k in range(mini(2, organ_indices.size())):
		var bi := organ_indices[k]
		var nt := mini(6, int(balls[bi]["tier"]) + 1)
		balls[bi]["tier"] = nt
		balls[bi]["radius"] = get_tier_radius(nt)
		balls[bi]["spawn_pop"] = 0.14
		var bpos: Vector2 = balls[bi]["pos"]
		bpos.x = clampf(bpos.x, jar_rect.position.x + float(balls[bi]["radius"]) + 6.0, jar_rect.end.x - float(balls[bi]["radius"]) - 6.0)
		bpos.y = minf(bpos.y, jar_rect.end.y - float(balls[bi]["radius"]) - 6.0)
		balls[bi]["pos"] = bpos
		highest_tier_reached = maxi(highest_tier_reached, nt + 1)
		_shockwaves.append({
			"pos": bpos,
			"radius": float(balls[bi]["radius"]) * 1.8,
			"col": TIER_COLORS[nt],
			"elapsed": 0.0,
			"duration": 0.30
		})
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_explosion_splash(bpos, TIER_COLORS[nt], int(float(balls[bi]["radius"]) * 1.8), 1.1)
		upgraded += 1

	var ult_pts := int(round(float(280 + purified_cnt * 150 + upgraded * 140) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += ult_pts
	bonus_coins_collected += 16
	bonus_coins_spawned.emit(16, jar_rect.get_center())
	if not awaiting_next_level and score >= level_target_score:
		_trigger_level_complete()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"cast": true,
		"toxins_purified": purified_cnt,
		"organs_upgraded": upgraded,
		"score_gained": ult_pts
	}


func _ignite_fever_mode() -> void:
	fever_gauge = 0.0
	_fever_max_dur = FEVER_DURATION_SEC + float(_perks.get("lungs_fever_bonus_sec", 0.0))
	fever_timer = _fever_max_dur
	fever_triggers += 1
	_set_fever_audio(true)
	_play_sfx("fever_fanfare", 1.0, 0.0)
	_haptic(36)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(
			Vector2(jar_rect.get_center().x, jar_rect.position.y + 120.0),
			_loc_tr("FEVER_BANNER_START"),
			Color(1.0, 0.88, 0.24)
		)


func _trigger_level_complete() -> void:
	var cleared_lv := level
	var next_lv := cleared_lv + 1
	var next_target := score + _compute_level_delta(next_lv)
	_play_sfx("victory", 1.06)
	_haptic(34)
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("record_arcade_activity", 3, 1 if highest_tier_reached >= 4 else 0, catalysts_used, toxins_cleared)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_confetti_burst(jar_rect)
	cancel_active_gesture()
	var info := {
		"mode": "merge",
		"next_target": next_target
	}
	if pause_on_level_complete:
		awaiting_next_level = true
		_emit_hud()
		level_completed.emit(cleared_lv, score, next_lv, info)
	else:
		level_completed.emit(cleared_lv, score, next_lv, info)
		advance_to_next_level()


func advance_to_next_level() -> void:
	if is_game_over:
		return
	awaiting_next_level = false
	level += 1
	level_start_score = score
	level_target_score = score + _compute_level_delta(level)
	_overflow_warn_ratio = 0.0
	# Refresh jar clutter (v4.2.0: remove tier 0-3 balls & toxins) while keeping evolved organs!
	for i in range(balls.size() - 1, -1, -1):
		var b: Dictionary = balls[i]
		if str(b.get("kind", "")) == "toxin" or int(b.get("tier", 0)) <= LEVEL_UP_CLEAR_MAX_TIER:
			balls.remove_at(i)
		else:
			b["above_rim_sec"] = 0.0
	_play_sfx("level_transition")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	_overflow_warn_ratio = 0.0
	var mid_y := jar_rect.position.y + jar_rect.size.y * 0.52
	for i in range(balls.size() - 1, -1, -1):
		var b: Dictionary = balls[i]
		var bpos: Vector2 = b.get("pos", Vector2.ZERO)
		if str(b.get("kind", "")) == "toxin" or bpos.y < mid_y or int(b.get("tier", 0)) <= 2:
			balls.remove_at(i)
		else:
			b["above_rim_sec"] = 0.0
	current_drop = {"kind": "catalyst", "tier": 1}
	_update_swap_label()
	_play_sfx("victory", 1.06)
	_haptic(30)
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func _trigger_game_over(reason_key: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	awaiting_next_level = false
	fever_timer = 0.0
	_set_fever_audio(false)
	_play_sfx("defeat")
	_haptic(45)
	game_over.emit(score, level, reason_key, {
		"total_merges": total_merges,
		"highest_tier": highest_tier_reached,
		"toxins_cleared": toxins_cleared,
		"catalysts_used": catalysts_used,
		"fever_triggers": fever_triggers
	})


func _emit_hud() -> void:
	var sub := _loc_tr("MERGE_LEVEL_STATUS", {
		"level": level,
		"score": score,
		"target": level_target_score,
		"tier": highest_tier_reached
	})
	var span := maxi(1, level_target_score - level_start_score)
	var prog := clampf(float(score - level_start_score) / float(span), 0.0, 1.0)
	hud_updated.emit(score, level, sub, prog)


func advance_animations(delta: float) -> void:
	step_physics(delta)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused or awaiting_next_level:
		return
	advance_animations(minf(delta, 0.05))


func _set_aim_x(px_x: float) -> void:
	if jar_rect.size.x <= 10.0:
		return
	drop_x_ratio = clampf((px_x - jar_rect.position.x) / jar_rect.size.x, 0.08, 0.92)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _aim_touch_id >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func cancel_active_gesture() -> void:
	_aim_active = false
	_aim_touch_id = -1
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func reset_touch_guard_for_test() -> void:
	_seen_touch_input = false
	_last_touch_ms = -10000
	cancel_active_gesture()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_active_gesture()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_active_gesture()


func _finish_drop_release(local_pt: Vector2, allow_drop: bool) -> void:
	var was_aiming := _aim_active
	_aim_active = false
	_aim_touch_id = -1
	if was_aiming and allow_drop and not is_game_over and not is_paused and not awaiting_next_level:
		_set_aim_x(local_pt.x)
		drop_current_at_ratio(drop_x_ratio)
	elif is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if _aim_touch_id == -1 or not is_visible_in_tree() or not is_instance_valid(_board_canvas):
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _aim_touch_id:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * st.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_last_touch_ms = Time.get_ticks_msec()
				var should_drop := local_pt.y < (_board_canvas.size.y + 18.0) and local_pt.y >= -40.0
				_finish_drop_release(local_pt, should_drop)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _aim_touch_id == -99:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * mb.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				var should_drop := local_pt.y < (_board_canvas.size.y + 18.0) and local_pt.y >= -40.0
				_finish_drop_release(local_pt, should_drop)


func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st_rel := event as InputEventScreenTouch
		if not st_rel.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if st_rel.index == _aim_touch_id:
				_finish_drop_release(st_rel.position, true)
			return
	elif event is InputEventMouseButton:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT and not mb_rel.pressed:
			if not _is_recent_touch() and _aim_touch_id == -99:
				_finish_drop_release(mb_rel.position, true)
			return

	if is_game_over or is_paused or awaiting_next_level:
		return

	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _aim_touch_id != -1:
				cancel_active_gesture()
			_aim_touch_id = st.index
			_aim_active = true
			_set_aim_x(st.position.x)
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if _aim_active and sd.index == _aim_touch_id:
			_set_aim_x(sd.position.x)
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _aim_touch_id != -1:
				cancel_active_gesture()
			_aim_touch_id = -99
			_aim_active = true
			_set_aim_x(event.position.x)
	elif not _is_recent_touch() and event is InputEventMouseMotion and _aim_active and _aim_touch_id == -99:
		_set_aim_x(event.position.x)


func _on_resized() -> void:
	_recompute_geometry()
	for b in balls:
		var k := str(b.get("kind", "organ"))
		var t := int(b.get("tier", 0))
		if k == "organ":
			b["radius"] = get_tier_radius(t)
		else:
			b["radius"] = get_tier_radius(1)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	if not is_instance_valid(_board_canvas):
		jar_rect = Rect2(Vector2(60, 150), Vector2(860, 1080))
		rim_danger_y = jar_rect.position.y + 115.0
		drop_spawn_y = jar_rect.position.y + 52.0
		return
	var avail := _board_canvas.size
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(1010.0, 1680.0)
	var fever_h := 52.0
	var evo_h := 88.0
	var jar_w := minf(avail.x - 16.0, 1004.0)
	var jar_h := clampf(avail.y - fever_h - evo_h - 24.0, 420.0, 1580.0)
	var start_x := floorf((avail.x - jar_w) * 0.5)
	var start_y := maxf(6.0, floorf((avail.y - (fever_h + jar_h + 10.0 + evo_h)) * 0.5))
	_fever_bar_rect = Rect2(Vector2(start_x, start_y), Vector2(jar_w, 46.0))
	jar_rect = Rect2(Vector2(start_x, start_y + fever_h), Vector2(jar_w, jar_h))
	rim_danger_y = jar_rect.position.y + 124.0
	drop_spawn_y = jar_rect.position.y + 56.0
	_evo_strip_rect = Rect2(Vector2(start_x, jar_rect.end.y + 10.0), Vector2(jar_w, evo_h))


func _draw_sphere_ball(pos: Vector2, rad: float, kind: String, tier: int, tox_sprite: String = "overload", alpha: float = 1.0, happy: bool = false) -> void:
	_board_canvas.draw_circle(pos + Vector2(0, rad * 0.12), rad * 0.96, Color(0.01, 0.05, 0.07, 0.30 * alpha))
	var col: Color = TIER_COLORS[clampi(tier, 0, 6)]
	var sp_key := str(TIERS[clampi(tier, 0, 6)])
	if kind == "catalyst":
		col = Color(0.36, 0.98, 0.64)
		sp_key = "bloom"
	elif kind == "toxin":
		col = Color(0.94, 0.24, 0.20)
		sp_key = tox_sprite

	_board_canvas.draw_circle(pos, rad, Color(col.r * 0.36, col.g * 0.36, col.b * 0.40, 0.85 * alpha))
	_board_canvas.draw_circle(pos - Vector2(rad * 0.14, rad * 0.16), rad * 0.78, Color(col.r, col.g, col.b, 0.32 * alpha))

	var lookup := (sp_key + "_happy") if (happy and _textures.has(sp_key + "_happy")) else sp_key
	var tex: Texture2D = _textures.get(lookup, _textures.get(sp_key, null))
	if tex != null:
		var dsz := Vector2(rad * 1.64, rad * 1.64)
		_board_canvas.draw_texture_rect(tex, Rect2(pos - dsz * 0.5, dsz), false, Color(1.0, 1.0, 1.0, alpha))

	# 3D Glass Rim & Specular Crescent
	var rim_w := clampf(rad * 0.09, 2.5, 6.0)
	_board_canvas.draw_arc(pos, rad - rim_w * 0.5, 0.0, TAU, 32, Color(col.lightened(0.38).r, col.lightened(0.38).g, col.lightened(0.38).b, 0.92 * alpha), rim_w)
	_board_canvas.draw_arc(pos, rad * 0.80, PI * 1.12, PI * 1.72, 16, Color(1.0, 1.0, 1.0, 0.62 * alpha), rim_w * 0.85)


func _draw_canvas() -> void:
	if jar_rect.size.x <= 10.0:
		_recompute_geometry()

	# 1. Fever Strip
	var fever_on := is_fever_active()
	var f_bg := Color(0.24, 0.12, 0.02, 0.90) if fever_on else Color(0.04, 0.18, 0.22, 0.86)
	var f_bd := Color(1.0, 0.86, 0.26, 0.98) if fever_on else Color(0.56, 0.88, 0.80, 0.72)
	_board_canvas.draw_style_box(_make_panel_box(f_bg, 18, f_bd, 3, 0, 0), _fever_bar_rect)
	var f_ratio := clampf(fever_timer / maxf(1.0, _fever_max_dur), 0.0, 1.0) if fever_on else clampf(fever_gauge, 0.0, 1.0)
	if f_ratio > 0.01:
		var iw := (_fever_bar_rect.size.x - 8.0) * f_ratio
		_board_canvas.draw_style_box(_make_panel_box(Color(0.96, 0.58, 0.08, 0.88) if fever_on else Color(0.10, 0.58, 0.48, 0.78), 14, Color.TRANSPARENT, 0, 0, 0), Rect2(_fever_bar_rect.position + Vector2(4, 4), Vector2(maxf(14.0, iw), _fever_bar_rect.size.y - 8.0)))
	if _font_bold != null:
		var fs_s := _fs(24)
		var ty := _fever_bar_rect.position.y + _fever_bar_rect.size.y * 0.5 + float(fs_s) * 0.34
		var ltxt := _loc_tr("FEVER_CHIP_ACTIVE", {"sec": "%.1f" % fever_timer}) if fever_on else _loc_tr("FEVER_CHIP_GAUGE", {"pct": int(round(fever_gauge * 100.0))})
		_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, ty), ltxt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_s, 5, Color(0.02, 0.10, 0.12, 0.92))
		_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, ty), ltxt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_s, Color(1.0, 0.98, 0.76) if fever_on else Color(0.92, 1.0, 0.96))

	# 2. 3D Sanctuary Glass Jar
	if fever_on:
		var pa := 0.38 + 0.22 * sin(_anim_time * 7.5)
		_board_canvas.draw_style_box(_make_panel_box(Color(1.0, 0.82, 0.20, 0.14), 32, Color(1.0, 0.90, 0.30, pa), 7, 0, 0), jar_rect.grow(6.0))
	var jar_sb := _make_panel_box(Color(0.04, 0.19, 0.24, 0.76), 26, Color(1.0, 0.92, 0.38, 0.96) if fever_on else Color(0.84, 0.96, 0.94, 0.88), 5, 0, 0)
	jar_sb.border_width_bottom = 12
	_board_canvas.draw_style_box(jar_sb, jar_rect)

	# Dashed Rim Danger Line
	var warn_col := Color(1.0, 0.30, 0.26, 0.65 + 0.35 * _overflow_warn_ratio)
	var gx := jar_rect.position.x + 14.0
	while gx < jar_rect.end.x - 14.0:
		_board_canvas.draw_line(Vector2(gx, rim_danger_y), Vector2(minf(gx + 22.0, jar_rect.end.x - 14.0), rim_danger_y), warn_col, 4.0)
		gx += 38.0

	# Dropper Guide Line, Drop Size Silhouette Ring & Preview Sphere
	var rm_on := _is_reduce_motion()
	if not is_game_over and _drop_cooldown <= 0.0:
		var ck := str(current_drop.get("kind", "organ"))
		var ct := int(current_drop.get("tier", 0))
		var cr := get_tier_radius(ct) if ck == "organ" else get_tier_radius(1)
		var dx := clampf(jar_rect.position.x + jar_rect.size.x * drop_x_ratio, jar_rect.position.x + cr + 6.0, jar_rect.end.x - cr - 6.0)
		var impact_y := jar_rect.end.y - cr - 6.0
		for b_hit in balls:
			var bp: Vector2 = b_hit["pos"]
			var br := float(b_hit["radius"])
			var h_dist := absf(dx - bp.x)
			if h_dist < cr + br:
				var v_off := sqrt(maxf(0.0, (cr + br) * (cr + br) - h_dist * h_dist))
				var cand_y := bp.y - v_off
				if cand_y >= drop_spawn_y + cr and cand_y < impact_y:
					impact_y = cand_y
		var drop_bob := (sin(_anim_time * 6.2) * 3.2) if not rm_on else 0.0
		_board_canvas.draw_line(Vector2(dx, drop_spawn_y + cr), Vector2(dx, impact_y), Color(1.0, 0.96, 0.78, 0.36), 3.5)
		_board_canvas.draw_circle(Vector2(dx, impact_y), cr, Color(1.0, 0.96, 0.74, 0.14))
		_board_canvas.draw_arc(Vector2(dx, impact_y), cr, 0.0, TAU, 28, Color(1.0, 0.96, 0.74, 0.56), 3.2)
		_draw_sphere_ball(Vector2(dx, drop_spawn_y + drop_bob), cr * (1.0 + (0.035 * sin(_anim_time * 6.2) if not rm_on else 0.0)), ck, ct, "overload", 0.96, true)

	# 3. Physics Organ Spheres (with lively 60 FPS heartbeat pulse!)
	for bi in range(balls.size()):
		var b: Dictionary = balls[bi]
		var sp_pop := float(b["spawn_pop"])
		var pop_sc := 1.0 + 0.25 * sin((sp_pop / 0.14) * PI) if sp_pop > 0.0 else 1.0
		var idle_pulse := (1.0 + 0.026 * sin(_anim_time * 4.8 + float(bi) * 0.85)) if not rm_on else 1.0
		_draw_sphere_ball(
			b["pos"],
			float(b["radius"]) * pop_sc * idle_pulse,
			str(b["kind"]),
			int(b["tier"]),
			str(b.get("toxin_sprite", "overload")),
			1.0,
			fever_on or int(b["tier"]) >= 4 or sp_pop > 0.0
		)

	# 4. Merge Shockwaves
	for sw in _shockwaves:
		var p := clampf(float(sw["elapsed"]) / maxf(0.01, float(sw["duration"])), 0.0, 1.0)
		var fade := 1.0 - p
		var c: Color = sw["col"]
		var r_max := float(sw["radius"])
		_board_canvas.draw_arc(sw["pos"], lerpf(r_max * 0.3, r_max, sqrt(p)), 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.95 * fade), 6.0 * fade + 1.5)
		_board_canvas.draw_arc(sw["pos"], lerpf(r_max * 0.15, r_max * 0.72, p), 0.0, TAU, 24, Color(1.0, 0.98, 0.85, 0.88 * fade), 4.0 * fade + 1.0)

	# 5. Bottom 7-Tier Evolution Legend Strip (XL Clear Visual Order!)
	_board_canvas.draw_style_box(_make_panel_box(Color(0.04, 0.18, 0.22, 0.88), 20, Color(0.94, 0.82, 0.44, 0.85), 3, 0, 0), _evo_strip_rect)
	var step_w := (_evo_strip_rect.size.x - 24.0) / float(TIERS.size())
	var cy_evo := _evo_strip_rect.position.y + _evo_strip_rect.size.y * 0.5
	for ti in range(TIERS.size()):
		var cx_evo := _evo_strip_rect.position.x + 12.0 + (float(ti) + 0.5) * step_w
		var unlocked := (ti + 1) <= highest_tier_reached
		var icon_r := minf(step_w * 0.42, 33.0)
		var evo_bob := (sin(_anim_time * 4.5 + float(ti) * 0.65) * 2.0) if (unlocked and not rm_on) else 0.0
		_draw_sphere_ball(Vector2(cx_evo, cy_evo + evo_bob), icon_r, "organ", ti, "overload", 1.0 if unlocked else 0.42, unlocked)
		if ti < TIERS.size() - 1 and _font_bold != null:
			_board_canvas.draw_string(_font_bold, Vector2(cx_evo + step_w * 0.36, cy_evo + 8.0), "›", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 28, Color(1.0, 0.92, 0.56, 0.88))
