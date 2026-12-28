class_name NadiShooterGame
extends Control
## Nadi Shooter (8x11 Hex Grid 3D Organ Bubble Shooter Arcade Mode — v3.2.0 Silky Motion & XL Edition):
## Constant-pixel-velocity projectile with comet ribbon trail, elastic wall-bounce squash,
## 180° orbital bubble swap, unmistakable two-stage bubble pop shockwaves, neighbor jiggle ripples,
## gravity-tumbling avalanche drops, 3D glossy glass spheres, and presbyopia-friendly XL controls.

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const COLS: int = 8
const ROWS: int = 11 # Rows 0..9 active hex arena, Row 10 = lower danger line
const ROW_SIN60: float = 0.8660254
const SHOTS_PER_PUSH: int = 7
const PROJECTILE_SPEED_PX: float = 2480.0
const POP_SHATTER_DURATION: float = 0.19
const SWAP_ORBIT_DURATION: float = 0.14
const FEVER_DURATION_SEC: float = 8.0
const AIM_PREVIEW_HEIGHT_RATIO: float = 0.42
const MAX_START_ROWS: int = 8
const WILD_COLOR_FROM_WAVE: int = 4
const WILD_COLOR_CHANCE: float = 0.25
const CAPTAIN_CHARGE_PER_POP: float = 0.14
const ORGANS: Array[String] = ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]

const TILE_TEXTURE_PATHS := {
	"heart": "res://assets/sprites/tiles/organ_heart.png",
	"heart_happy": "res://assets/sprites/tiles/organ_heart_happy.png",
	"brain": "res://assets/sprites/tiles/organ_brain.png",
	"brain_happy": "res://assets/sprites/tiles/organ_brain_happy.png",
	"lungs": "res://assets/sprites/tiles/organ_lungs.png",
	"lungs_happy": "res://assets/sprites/tiles/organ_lungs_happy.png",
	"kidneys": "res://assets/sprites/tiles/organ_kidneys.png",
	"kidneys_happy": "res://assets/sprites/tiles/organ_kidneys_happy.png",
	"stomach": "res://assets/sprites/tiles/organ_stomach.png",
	"stomach_happy": "res://assets/sprites/tiles/organ_stomach_happy.png",
	"liver": "res://assets/sprites/tiles/organ_liver.png",
	"liver_happy": "res://assets/sprites/tiles/organ_liver_happy.png",
	"muscle": "res://assets/sprites/tiles/organ_muscle.png",
	"muscle_happy": "res://assets/sprites/tiles/organ_muscle_happy.png",
	"capsule": "res://assets/sprites/tiles/special_golden_capsule.png"
}

const ORGAN_AIM_COLORS := {
	"heart": Color(1.0, 0.42, 0.56, 0.96),
	"brain": Color(0.80, 0.56, 1.0, 0.96),
	"lungs": Color(0.36, 0.94, 0.98, 0.96),
	"kidneys": Color(1.0, 0.72, 0.34, 0.96),
	"stomach": Color(1.0, 0.60, 0.32, 0.96),
	"liver": Color(1.0, 0.88, 0.28, 0.96),
	"muscle": Color(0.98, 0.38, 0.70, 0.96)
}

var grid: Array = [] # ROWS x COLS strings ("" or organ key)
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var row_parity: int = 0
var current_organ: String = "heart"
var next_organ: String = "brain"
var aim_angle: float = -PI * 0.5
var _vis_aim_angle: float = -PI * 0.5
var shots_fired: int = 0
var shots_until_push: int = SHOTS_PER_PUSH
var ceiling_pushes_left: int = 1 # v4.2.0: rows of headroom before a push reaches the danger row (pushes are unlimited)
var push_warning_active: bool = false # true when the next shot triggers a ceiling push (VFX/HUD hint)
var _last_pick_wild: bool = false
var _current_wild: bool = false
var _next_wild: bool = false
var total_popped: int = 0
var total_avalanche: int = 0
var pop_streak: int = 0
var fever_gauge: float = 0.0
var fever_timer: float = 0.0
var fever_triggers: int = 0
var captain_charge: float = 0.0
var bonus_coins_collected: int = 0
var supernova_shot_armed: bool = false
var wave_initial_bubbles: int = 32
var is_game_over: bool = false
var is_paused: bool = false
var pause_on_level_complete: bool = false
var awaiting_next_level: bool = false
var second_wind_used: bool = false
var difficulty: String = "medium"
var _shots_per_push: int = SHOTS_PER_PUSH
var _perks: Dictionary = {}
var _fever_max_dur: float = FEVER_DURATION_SEC
var force_animate_in_tests: bool = false

# Geometry
var bubble_d: float = 84.0
var arena_origin: Vector2 = Vector2.ZERO
var arena_size: Vector2 = Vector2.ZERO
var launcher_pos: Vector2 = Vector2.ZERO
var _fever_bar_rect: Rect2 = Rect2()

# Aiming, Constant-Velocity Projectile, Orbital Swap, Shatter & Avalanche Physics
var _aiming: bool = false
var _aim_touch_idx: int = -1
var _cached_traj: Dictionary = {}

var _flying_active: bool = false
var _flying_organ: String = ""
var _flying_points: Array[Vector2] = []
var _flying_cum_dist: Array[float] = []
var _flying_total_dist: float = 0.0
var _flying_dist_px: float = 0.0
var _flying_bounce_points: Array[Dictionary] = []
var _flying_landing: Vector2i = Vector2i(-1, -1)
var _flying_bounces: int = 0
var _wall_squash_t: float = 0.0

var _swap_anim_t: float = 0.0
var _ceiling_push_offset_y: float = 0.0
var _popping_bubbles: Array[Dictionary] = [] # {"pos": Vector2, "organ": String, "elapsed": float, "duration": float}
var _falling_bubbles: Array[Dictionary] = [] # {"pos": Vector2, "vel": Vector2, "organ": String, "rot": float, "vrot": float, "alpha": float}
var _jiggle_map: Dictionary = {} # Vector2i -> {"dir": Vector2, "timer": float}
var _wall_ripples: Array[Dictionary] = [] # {"pos": Vector2, "col": Color, "t": float}
var _anim_time: float = 0.0

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_swap: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var was_empty := grid.is_empty()
	if was_empty:
		clear_grid()
	_load_assets()
	_build_internal_ui()
	resized.connect(_on_resized)
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_signal("settings_changed"):
		sm.connect("settings_changed", _apply_font_sizes)
	if was_empty:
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


func is_animating() -> bool:
	return _flying_active or _swap_anim_t > 0.0 or not _popping_bubbles.is_empty() or not _falling_bubbles.is_empty()


func _loc_tr(key: String, params: Dictionary = {}) -> String:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm != null and lm.has_method("tr_key"):
		return str(lm.call("tr_key", key, params))
	var fallback := key
	for k in params.keys():
		fallback = fallback.replace("{%s}" % str(k), str(params[k]))
	return fallback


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
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.10, 0.12, 0.82))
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
	_board_canvas.name = "ShooterArenaCanvas"
	_board_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.custom_minimum_size = Vector2(0, 460)
	_board_canvas.draw.connect(_draw_arena)
	_board_canvas.gui_input.connect(_on_canvas_gui_input)
	_board_canvas.resized.connect(_on_resized)
	root_vb.add_child(_board_canvas)

	_vfx = VFXController.new()
	_vfx.name = "VFXController"
	_board_canvas.add_child(_vfx)
	_vfx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_controls_bar = PanelContainer.new()
	_controls_bar.add_theme_stylebox_override("panel", _make_panel_box(Color(0.995, 0.99, 0.965, 0.97), 26, Color(0.92, 0.76, 0.38, 0.92), 4, 18, 12))
	root_vb.add_child(_controls_bar)

	var ctrl_vb := VBoxContainer.new()
	ctrl_vb.add_theme_constant_override("separation", 10)
	_controls_bar.add_child(ctrl_vb)

	_lbl_tip = Label.new()
	_lbl_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_tip.add_theme_font_override("font", _font_bold)
	_lbl_tip.add_theme_color_override("font_color", Color(0.05, 0.25, 0.24))
	ctrl_vb.add_child(_lbl_tip)

	_btn_swap = Button.new()
	_btn_swap.custom_minimum_size = Vector2(0, 92)
	_btn_swap.pressed.connect(func(): swap_bubbles())
	ctrl_vb.add_child(_btn_swap)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(29))
	if is_instance_valid(_btn_swap):
		_style_ctrl_btn(_btn_swap, Color(0.84, 0.46, 0.12), _fs(35))


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("SHOOTER_TIP")
	_update_swap_button_label()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _update_swap_button_label() -> void:
	if is_instance_valid(_btn_swap):
		var next_name := _loc_tr("ORGAN_" + next_organ.to_upper())
		_btn_swap.text = _loc_tr("SHOOTER_BTN_SWAP", {"next": next_name})


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


func _stage_init_rows(w: int) -> int:
	# v4.2.0: 3 + (w-1)/2 rows, capped at 8 (= ROWS - 3, so rows 8..9 stay free above the danger row 10).
	var base_r := 3 if difficulty == "easy" else (3 if difficulty == "medium" else 4)
	return clampi(base_r + (w - 1) / 2, 3, mini(MAX_START_ROWS, ROWS - 3))


## v4.2.0: the ceiling push is no longer capped — it repeats every `_shots_per_push`
## shots for the whole wave until the board is cleared. This now returns the number
## of rows of headroom left before a push would bring bubbles into the danger row
## (kept for HUD/test compatibility; `ceiling_pushes_left` mirrors it).
func _stage_ceiling_pushes(_w: int) -> int:
	return _rows_until_danger()


func _stage_shots_per_push(w: int) -> int:
	# v4.2.0: maxi(4, 8 - w/2) on Medium; Easy +2 shots, Hard -1 shot.
	var base_s := 10 if difficulty == "easy" else (8 if difficulty == "medium" else 7)
	return maxi(4, base_s - w / 2)


## Number of ceiling pushes that can still happen before a bubble reaches the danger row.
func _rows_until_danger() -> int:
	if grid.size() != ROWS:
		return ROWS - 1
	var lowest := -1
	for r in range(ROWS):
		for c in range(COLS):
			if str(grid[r][c]) != "":
				lowest = r
				break
	return maxi(0, (ROWS - 1) - lowest - 1) if lowest >= 0 else ROWS - 1


func get_shots_until_push() -> int:
	return shots_until_push


func _refresh_push_state() -> void:
	ceiling_pushes_left = _rows_until_danger()
	push_warning_active = not is_game_over and shots_until_push <= 1 and count_occupied() > 0


func setup_game(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var sm := get_node_or_null("/root/SaveManager")
	_perks = OrganPerks.from_save_manager(sm)
	difficulty = str(_perks.get("difficulty", "medium"))
	_shots_per_push = _stage_shots_per_push(1)
	_fever_max_dur = FEVER_DURATION_SEC + float(_perks.get("lungs_fever_bonus_sec", 0.0))

	score = 0
	wave = 1
	row_parity = 0
	shots_fired = 0
	shots_until_push = _shots_per_push
	ceiling_pushes_left = _stage_ceiling_pushes(1)
	total_popped = 0
	total_avalanche = 0
	pop_streak = 0
	fever_gauge = 0.0
	fever_timer = 0.0
	fever_triggers = 0
	captain_charge = 0.0
	bonus_coins_collected = 0
	supernova_shot_armed = false
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	second_wind_used = false
	_flying_active = false
	_aiming = false
	_aim_touch_idx = -1
	aim_angle = -PI * 0.5
	_vis_aim_angle = -PI * 0.5
	_swap_anim_t = 0.0
	_ceiling_push_offset_y = 0.0
	_popping_bubbles.clear()
	_falling_bubbles.clear()
	_jiggle_map.clear()
	_wall_ripples.clear()
	_set_fever_audio(false)

	clear_grid()
	_populate_wave_rows(_stage_init_rows(1))
	current_organ = _pick_shooter_organ()
	_current_wild = _last_pick_wild
	next_organ = _pick_shooter_organ(current_organ)
	_next_wild = _last_pick_wild
	_recompute_geometry()
	_cached_traj = compute_aim_trajectory(aim_angle)
	_update_swap_button_label()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func clear_grid() -> void:
	grid.clear()
	for r in range(ROWS):
		var row_arr: Array[String] = []
		for _c in range(COLS):
			row_arr.append("")
		grid.append(row_arr)


static func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < COLS and pos.y >= 0 and pos.y < ROWS


func get_bubble(pos: Vector2i) -> String:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return ""
	return str(grid[pos.y][pos.x])


func set_bubble(pos: Vector2i, organ: String) -> void:
	if not is_in_bounds(pos):
		return
	grid[pos.y][pos.x] = organ


func count_occupied() -> int:
	if grid.size() != ROWS:
		return 0
	var n := 0
	for r in range(ROWS):
		for c in range(COLS):
			if str(grid[r][c]) != "":
				n += 1
	return n


func _active_organ_count(for_wave: int = -1) -> int:
	var w := wave if for_wave < 0 else for_wave
	if w >= 5:
		return 7
	if w >= 3:
		return 6
	return 4 if w == 1 else 5


func _populate_wave_rows(num_rows: int) -> void:
	clear_grid()
	row_parity = 0
	var pool_n := _active_organ_count()
	for r in range(mini(num_rows, ROWS - 3)):
		for c in range(COLS):
			if c > 0 and rng.randf() < 0.36 and str(grid[r][c - 1]) != "":
				grid[r][c] = grid[r][c - 1]
			else:
				grid[r][c] = ORGANS[rng.randi_range(0, pool_n - 1)]
	wave_initial_bubbles = maxi(1, count_occupied())
	ceiling_pushes_left = _rows_until_danger()


func _get_present_organs() -> Array[String]:
	var present_map: Dictionary = {}
	for r in range(ROWS):
		for c in range(COLS):
			var o := str(grid[r][c])
			if o != "":
				present_map[o] = true
	var out: Array[String] = []
	for k in present_map.keys():
		out.append(str(k))
	return out


func _pick_shooter_organ(prefer_diff_from: String = "") -> String:
	_last_pick_wild = false
	var present := _get_present_organs()
	if present.is_empty():
		var pool_n := _active_organ_count()
		return ORGANS[rng.randi_range(0, pool_n - 1)]
	# v4.2.0: from wave 4, 25% of shots are drawn from the whole active colour pool
	# (not just colours still on the board) — deterministic via the seeded rng.
	if wave >= WILD_COLOR_FROM_WAVE and rng.randf() < WILD_COLOR_CHANCE:
		_last_pick_wild = true
		return ORGANS[rng.randi_range(0, _active_organ_count() - 1)]
	if present.size() > 1 and prefer_diff_from != "":
		var filtered: Array[String] = []
		for o in present:
			if o != prefer_diff_from:
				filtered.append(o)
		if not filtered.is_empty():
			return filtered[rng.randi_range(0, filtered.size() - 1)]
	return present[rng.randi_range(0, present.size() - 1)]


func swap_bubbles() -> bool:
	if is_game_over or is_paused or awaiting_next_level or _flying_active:
		return false
	var tmp := current_organ
	current_organ = next_organ
	next_organ = tmp
	var tmp_wild := _current_wild
	_current_wild = _next_wild
	_next_wild = tmp_wild
	if DisplayServer.get_name() != "headless" or force_animate_in_tests:
		_swap_anim_t = SWAP_ORBIT_DURATION * (0.6 if _is_reduce_motion() else 1.0)
	_play_sfx("tile_select", 1.15, -2.0)
	_haptic(10)
	_cached_traj = compute_aim_trajectory(aim_angle)
	_update_swap_button_label()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func is_odd_offset_row(row: int) -> bool:
	return ((row + row_parity) % 2) == 1


func get_hex_neighbors(pos: Vector2i) -> Array[Vector2i]:
	var c := pos.x
	var r := pos.y
	var odd := is_odd_offset_row(r)
	var raw: Array[Vector2i] = []
	if odd:
		raw = [
			Vector2i(c - 1, r),
			Vector2i(c + 1, r),
			Vector2i(c, r - 1),
			Vector2i(c + 1, r - 1),
			Vector2i(c, r + 1),
			Vector2i(c + 1, r + 1)
		]
	else:
		raw = [
			Vector2i(c - 1, r),
			Vector2i(c + 1, r),
			Vector2i(c - 1, r - 1),
			Vector2i(c, r - 1),
			Vector2i(c - 1, r + 1),
			Vector2i(c, r + 1)
		]
	var out: Array[Vector2i] = []
	for np in raw:
		if is_in_bounds(np):
			out.append(np)
	return out


func cell_center(pos: Vector2i) -> Vector2:
	var x_shift := 1.0 if is_odd_offset_row(pos.y) else 0.5
	var cx := arena_origin.x + (float(pos.x) + x_shift) * bubble_d
	var cy := arena_origin.y + (0.5 + float(pos.y) * ROW_SIN60) * bubble_d
	return Vector2(cx, cy)


func compute_aim_trajectory(angle_rad: float, max_bounces: int = 3) -> Dictionary:
	if arena_size.x <= 0.0:
		_recompute_geometry()
	var clamped_ang := clampf(angle_rad, -PI + 0.22, -0.22)
	var dir := Vector2(cos(clamped_ang), sin(clamped_ang)).normalized()
	if dir.y > -0.15:
		dir = Vector2(dir.x, -0.25).normalized()

	var radius := bubble_d * 0.5
	var left_wall := arena_origin.x + radius
	var right_wall := arena_origin.x + arena_size.x - radius
	var top_ceiling := arena_origin.y + radius

	var cur := launcher_pos
	var step_len := maxf(4.0, bubble_d * 0.14)
	var points: Array[Vector2] = [cur]
	var bounce_events: Array[Dictionary] = []
	var bounces := 0
	var hit_occupied := Vector2i(-1, -1)
	var collide_dist_sq := pow(bubble_d * 0.86, 2.0)

	for _step in range(460):
		var nxt := cur + dir * step_len
		if nxt.x < left_wall:
			var hit_y := cur.y
			if absf(dir.x) > 0.001:
				var frac_w := clampf((left_wall - cur.x) / dir.x, 0.0, step_len)
				hit_y = cur.y + dir.y * frac_w
			var wall_pt := Vector2(left_wall, hit_y)
			points.append(wall_pt)
			bounce_events.append({"pos": wall_pt, "pt_idx": points.size() - 1})
			nxt.x = left_wall + (left_wall - nxt.x)
			dir.x = absf(dir.x)
			bounces += 1
			if bounces > max_bounces:
				cur = wall_pt
				break
		elif nxt.x > right_wall:
			var hit_yr := cur.y
			if absf(dir.x) > 0.001:
				var frac_wr := clampf((right_wall - cur.x) / dir.x, 0.0, step_len)
				hit_yr = cur.y + dir.y * frac_wr
			var wall_ptr := Vector2(right_wall, hit_yr)
			points.append(wall_ptr)
			bounce_events.append({"pos": wall_ptr, "pt_idx": points.size() - 1})
			nxt.x = right_wall - (nxt.x - right_wall)
			dir.x = -absf(dir.x)
			bounces += 1
			if bounces > max_bounces:
				cur = wall_ptr
				break

		cur = nxt
		points.append(cur)

		if cur.y <= top_ceiling:
			cur.y = top_ceiling
			points[points.size() - 1] = cur
			break

		var collided := false
		for r in range(ROWS):
			for c in range(COLS):
				if str(grid[r][c]) == "":
					continue
				var cc := cell_center(Vector2i(c, r))
				if cur.distance_squared_to(cc) <= collide_dist_sq:
					hit_occupied = Vector2i(c, r)
					collided = true
					break
			if collided:
				break
		if collided:
			break

	var landing := _snap_impact_to_hex(cur, hit_occupied)
	if is_in_bounds(landing):
		var target_center := cell_center(landing)
		if points[points.size() - 1].distance_to(target_center) > 1.0:
			points.append(target_center)

	return {
		"angle": clamped_ang,
		"points": points,
		"bounces": bounces,
		"bounce_events": bounce_events,
		"landing_cell": landing
	}


func get_aim_preview_points(angle_rad: float) -> Dictionary:
	# Skillful short fading aim preview (~42% arena height, max 1 wall bounce, NEVER reveals landing slot!)
	var full_traj := compute_aim_trajectory(angle_rad)
	var raw_pts: Array = full_traj.get("points", [])
	if raw_pts.size() < 2:
		return {"points": raw_pts, "max_len": 100.0, "actual_len": 0.0}

	# Exclude the final snap-to-hex segment and cap at 42% arena height (or 68% of impact distance)
	var impact_count := raw_pts.size() - 1
	var raw_impact_len := 0.0
	for i in range(1, impact_count):
		raw_impact_len += (raw_pts[i - 1] as Vector2).distance_to(raw_pts[i] as Vector2)

	var cap_px := minf(maxf(96.0, arena_size.y * AIM_PREVIEW_HEIGHT_RATIO), maxf(72.0, raw_impact_len * 0.68))
	var bev_list: Array = full_traj.get("bounce_events", [])
	if bev_list.size() >= 2:
		# Stop before a second wall bounce so multi-bank angles stay a true skill shot!
		var second_idx := int(bev_list[1].get("pt_idx", impact_count))
		var dist_to_second := 0.0
		for j in range(1, mini(second_idx + 1, raw_pts.size())):
			dist_to_second += (raw_pts[j - 1] as Vector2).distance_to(raw_pts[j] as Vector2)
		cap_px = minf(cap_px, dist_to_second)

	var out_pts: Array[Vector2] = [raw_pts[0]]
	var accum := 0.0
	for i in range(1, impact_count):
		var p0: Vector2 = raw_pts[i - 1]
		var p1: Vector2 = raw_pts[i]
		var seg := p0.distance_to(p1)
		if seg <= 0.001:
			continue
		if accum + seg >= cap_px:
			var remain := cap_px - accum
			out_pts.append(p0.lerp(p1, clampf(remain / seg, 0.0, 1.0)))
			accum = cap_px
			break
		out_pts.append(p1)
		accum += seg

	return {
		"points": out_pts,
		"max_len": maxf(1.0, cap_px),
		"actual_len": accum
	}


func _snap_impact_to_hex(impact_pos: Vector2, hit_occupied: Vector2i) -> Vector2i:
	var best_cell := Vector2i(-1, -1)
	var best_d2 := 1e18

	if is_in_bounds(hit_occupied):
		for nb in get_hex_neighbors(hit_occupied):
			if get_bubble(nb) == "":
				var d2 := impact_pos.distance_squared_to(cell_center(nb))
				if d2 < best_d2:
					best_d2 = d2
					best_cell = nb
		if best_cell.x >= 0:
			return best_cell

	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if get_bubble(p) != "":
				continue
			var valid_anchor := (r == 0)
			if not valid_anchor:
				for nb in get_hex_neighbors(p):
					if get_bubble(nb) != "":
						valid_anchor = true
						break
			if not valid_anchor:
				continue
			var d2 := impact_pos.distance_squared_to(cell_center(p))
			if d2 < best_d2:
				best_d2 = d2
				best_cell = p

	if best_cell.x < 0:
		for c in range(COLS):
			if get_bubble(Vector2i(c, 0)) == "":
				return Vector2i(c, 0)
	return best_cell


func shoot_at_angle(angle_rad: float, instant: bool = false) -> Dictionary:
	if is_game_over or is_paused or awaiting_next_level or _flying_active:
		return {"shot": false}
	var traj := compute_aim_trajectory(angle_rad)
	var landing: Vector2i = traj.get("landing_cell", Vector2i(-1, -1))
	if not is_in_bounds(landing):
		return {"shot": false}

	var fired_organ := current_organ
	current_organ = next_organ
	_current_wild = _next_wild
	next_organ = _pick_shooter_organ(current_organ)
	_next_wild = _last_pick_wild
	shots_fired += 1
	_play_sfx("bubble_shoot", 1.04)
	_haptic(14)
	_update_swap_button_label()

	var animate := (not instant) and (force_animate_in_tests or DisplayServer.get_name() != "headless")
	if not animate:
		var res := resolve_shot_at_cell(landing, fired_organ, int(traj.get("bounces", 0)))
		res["shot"] = true
		return res

	_flying_active = true
	_flying_organ = fired_organ
	_flying_points = traj.get("points", [])
	_flying_cum_dist.clear()
	var acc := 0.0
	_flying_cum_dist.append(0.0)
	for i in range(1, _flying_points.size()):
		acc += _flying_points[i - 1].distance_to(_flying_points[i])
		_flying_cum_dist.append(acc)
	_flying_total_dist = maxf(1.0, acc)
	_flying_dist_px = 0.0

	_flying_bounce_points.clear()
	for bev in traj.get("bounce_events", []):
		var pidx := clampi(int(bev.get("pt_idx", 0)), 0, _flying_cum_dist.size() - 1)
		_flying_bounce_points.append({
			"pos": bev["pos"],
			"dist": _flying_cum_dist[pidx],
			"fired": false
		})

	_flying_landing = landing
	_flying_bounces = int(traj.get("bounces", 0))
	_wall_squash_t = 0.0
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {"shot": true, "animating": true, "landing_cell": landing, "bounces": _flying_bounces}


func _sample_flying_pos(dist_px: float) -> Vector2:
	if _flying_points.is_empty():
		return launcher_pos
	var d := clampf(dist_px, 0.0, _flying_total_dist)
	for i in range(1, _flying_cum_dist.size()):
		var d1 := _flying_cum_dist[i]
		if d <= d1:
			var d0 := _flying_cum_dist[i - 1]
			var span := maxf(0.001, d1 - d0)
			return _flying_points[i - 1].lerp(_flying_points[i], (d - d0) / span)
	return _flying_points[_flying_points.size() - 1]


func find_connected_same_organ(start_pos: Vector2i) -> Array[Vector2i]:
	var target := get_bubble(start_pos)
	if target == "":
		return []
	var visited: Dictionary = {start_pos: true}
	var queue: Array[Vector2i] = [start_pos]
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for nb in get_hex_neighbors(cur):
			if not visited.has(nb) and get_bubble(nb) == target:
				visited[nb] = true
				queue.append(nb)
	return queue


func find_floating_avalanche() -> Array[Vector2i]:
	var anchored: Dictionary = {}
	var queue: Array[Vector2i] = []
	for c in range(COLS):
		var top_p := Vector2i(c, 0)
		if get_bubble(top_p) != "":
			anchored[top_p] = true
			queue.append(top_p)

	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for nb in get_hex_neighbors(cur):
			if not anchored.has(nb) and get_bubble(nb) != "":
				anchored[nb] = true
				queue.append(nb)

	var floating: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if get_bubble(p) != "" and not anchored.has(p):
				floating.append(p)
	return floating


func resolve_shot_at_cell(landing_cell: Vector2i, shot_organ: String, wall_bounces: int = 0) -> Dictionary:
	if not is_in_bounds(landing_cell):
		return {"popped_count": 0, "avalanche_count": 0, "score_gained": 0}

	set_bubble(landing_cell, shot_organ)
	var animate_fx := force_animate_in_tests or DisplayServer.get_name() != "headless"

	# Neighbor impact ripple jiggle on adjacent hex bubbles!
	if animate_fx:
		var land_c := cell_center(landing_cell)
		_jiggle_map[landing_cell] = {"dir": Vector2(0.0, -1.0), "timer": 0.20}
		for nb in get_hex_neighbors(landing_cell):
			if get_bubble(nb) != "":
				var push_dir := (cell_center(nb) - land_c).normalized()
				_jiggle_map[nb] = {"dir": push_dir, "timer": 0.24}

	var cluster := find_connected_same_organ(landing_cell)
	if supernova_shot_armed:
		supernova_shot_armed = false
		var lc_pos := cell_center(landing_cell)
		var blast_px := bubble_d * 2.45
		var blast_set: Dictionary = {}
		for r_b in range(ROWS):
			for c_b in range(COLS):
				var bp := Vector2i(c_b, r_b)
				if get_bubble(bp) != "" and cell_center(bp).distance_to(lc_pos) <= blast_px:
					blast_set[bp] = true
		cluster.clear()
		for bk in blast_set.keys():
			cluster.append(bk)
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_explosion_splash(lc_pos, Color(1.0, 0.90, 0.24), int(bubble_d), 1.55)

	var popped_count := 0
	var avalanche_count := 0
	var score_gained := 0
	var wave_cleared := false
	var mult_lab := _organ_mult()

	if cluster.size() >= 3:
		popped_count = cluster.size()
		var pop_dur := POP_SHATTER_DURATION * (0.65 if _is_reduce_motion() else 1.0)
		for p in cluster:
			var p_center := cell_center(p)
			if animate_fx:
				_popping_bubbles.append({
					"pos": p_center,
					"organ": shot_organ,
					"elapsed": 0.0,
					"duration": pop_dur
				})
			if is_instance_valid(_vfx):
				_vfx.spawn_tile_burst(p_center, shot_organ, int(bubble_d), cluster.size() >= 4)
			set_bubble(p, "")

		var floating := find_floating_avalanche()
		avalanche_count = floating.size()
		for fp in floating:
			var f_org := get_bubble(fp)
			var f_center := cell_center(fp)
			if animate_fx:
				var spread_x := (f_center.x - _arena_center().x) * 0.45 + rng.randf_range(-90.0, 90.0)
				_falling_bubbles.append({
					"pos": f_center,
					"vel": Vector2(spread_x, rng.randf_range(-240.0, -140.0)),
					"organ": f_org if f_org != "" else "heart",
					"rot": 0.0,
					"vrot": rng.randf_range(-4.5, 4.5),
					"alpha": 1.0
				})
			elif is_instance_valid(_vfx):
				_vfx.spawn_tile_burst(f_center, f_org if f_org != "" else "heart", int(bubble_d), true)
			set_bubble(fp, "")

		total_popped += popped_count
		total_avalanche += avalanche_count
		pop_streak += 1
		_play_combo_scale(pop_streak)

		var cap_org := str(_perks.get("captain_organ", "heart"))
		var cap_mult := 1.5 if shot_organ == cap_org else 1.0
		captain_charge = clampf(captain_charge + (CAPTAIN_CHARGE_PER_POP + float(avalanche_count) * 0.05) * cap_mult, 0.0, 1.0)

		if avalanche_count >= 2 or pop_streak >= 3:
			bonus_coins_collected += 14
			bonus_coins_spawned.emit(14, cell_center(landing_cell))

		if not is_fever_active():
			var gain := (0.25 + float(avalanche_count) * 0.06 + (0.08 if wall_bounces > 0 else 0.0)) * float(_perks.get("lungs_fever_gain_mult", 1.0))
			fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
			if fever_gauge >= 1.0 or pop_streak >= 4:
				_ignite_fever_mode()

		var fever_mult := 2.0 if is_fever_active() else 1.0
		var streak_mult := 1.0 + float(maxi(0, pop_streak - 1)) * 0.20
		var bounce_bonus := wall_bounces * 45
		var raw_pts := popped_count * 65 + avalanche_count * 130 + bounce_bonus
		score_gained = int(round(float(raw_pts) * streak_mult * fever_mult * mult_lab))
		score += score_gained

		_play_sfx("bubble_pop", 1.06)
		if avalanche_count > 0 or popped_count >= 5:
			_play_sfx("match_large", 1.12)
			_play_sfx("star_pop", 1.15)
			_haptic(34)
		else:
			_haptic(16)

		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_floating_text(cell_center(landing_cell), "+%d" % score_gained, Color(1.0, 0.94, 0.36), _fs(40))
			if avalanche_count > 0 or pop_streak >= 2:
				_vfx.spawn_hype_callout(_arena_center() - Vector2(0, 60), clampi(pop_streak + (1 if avalanche_count >= 2 else 0), 1, 5), "×%d" % pop_streak)
	else:
		pop_streak = 0
		_play_sfx("tile_refill", 1.05, -2.0)

	if count_occupied() == 0:
		wave_cleared = true
		var cleared_w := wave
		var next_w := cleared_w + 1
		var wave_bonus := int(round(float(500 + cleared_w * 90) * (2.0 if is_fever_active() else 1.0) * mult_lab))
		score += wave_bonus
		score_gained += wave_bonus
		_play_sfx("victory")
		if has_node("/root/SaveManager"):
			get_node("/root/SaveManager").call("record_arcade_activity", 3, 1 if avalanche_count > 0 else 0, 0, 0)
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_combo_banner(_arena_center(), _loc_tr("SHOOTER_BANNER_WAVE", {"wave": cleared_w}), Color(1.0, 0.88, 0.28))
			_vfx.spawn_firework_finale(Rect2(arena_origin, arena_size), 5)
		cancel_active_gesture()
		var info := {
			"mode": "shooter",
			"next_rows": _stage_init_rows(next_w),
			"next_colors": _active_organ_count(next_w)
		}
		if pause_on_level_complete:
			awaiting_next_level = true
			level_completed.emit(cleared_w, score, next_w, info)
		else:
			level_completed.emit(cleared_w, score, next_w, info)
			advance_to_next_level()
	else:
		# v4.2.0: unlimited ceiling pushes — every `_shots_per_push` shots until the board is clear.
		# A push that brings bubbles into the danger row ends the run (checked below).
		shots_until_push -= 1
		if shots_until_push <= 0:
			shots_until_push = _shots_per_push
			push_ceiling_row()

	var present := _get_present_organs()
	if not present.is_empty():
		# v4.2.0: wild picks (wave 4+) intentionally may not exist on the board — keep them.
		if current_organ not in present and not _current_wild:
			current_organ = _pick_shooter_organ()
			_current_wild = _last_pick_wild
		if next_organ not in present and not _next_wild:
			next_organ = _pick_shooter_organ(current_organ)
			_next_wild = _last_pick_wild
		_update_swap_button_label()

	if not awaiting_next_level and _has_bubble_in_danger_row():
		_trigger_game_over("SHOOTER_REASON_DANGER")

	_cached_traj = compute_aim_trajectory(aim_angle)
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()

	return {
		"landed_cell": landing_cell,
		"popped_count": popped_count,
		"avalanche_count": avalanche_count,
		"bounces": wall_bounces,
		"wave_cleared": wave_cleared,
		"score_gained": score_gained,
		"game_over": is_game_over
	}


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and not _flying_active and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0
	cancel_active_gesture()
	supernova_shot_armed = true

	# Vaporize the lowest 2 occupied rows of hanging bubbles + drop any disconnected avalanche!
	var occupied_rows: Array[int] = []
	for r in range(ROWS - 1, -1, -1):
		var row_has := false
		for c in range(COLS):
			if get_bubble(Vector2i(c, r)) != "":
				row_has = true
				break
		if row_has:
			occupied_rows.append(r)
			if occupied_rows.size() >= 2:
				break

	var cleared_cnt := 0
	for r_hit in occupied_rows:
		for c in range(COLS):
			var p := Vector2i(c, r_hit)
			var b_org := get_bubble(p)
			if b_org != "":
				set_bubble(p, "")
				cleared_cnt += 1
				if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
					_vfx.spawn_tile_burst(cell_center(p), b_org, int(bubble_d), true)
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_electric_arc(cell_center(Vector2i(0, r_hit)), cell_center(Vector2i(COLS - 1, r_hit)), Color(1.0, 0.92, 0.32))

	var floating := find_floating_avalanche()
	for fp in floating:
		set_bubble(fp, "")
		cleared_cnt += 1

	total_popped += cleared_cnt
	var ult_pts := int(round(float(300 + cleared_cnt * 52) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += ult_pts
	bonus_coins_collected += 16
	bonus_coins_spawned.emit(16, _arena_center())

	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_hype_callout(_arena_center(), 4)

	var wave_cleared := false
	if count_occupied() == 0:
		wave_cleared = true
		var cleared_w := wave
		var next_w := cleared_w + 1
		var info := {
			"mode": "shooter",
			"next_rows": _stage_init_rows(next_w),
			"next_colors": _active_organ_count(next_w)
		}
		if pause_on_level_complete:
			awaiting_next_level = true
			level_completed.emit(cleared_w, score, next_w, info)
		else:
			level_completed.emit(cleared_w, score, next_w, info)
			advance_to_next_level()

	_cached_traj = compute_aim_trajectory(aim_angle)
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"cast": true,
		"bubbles_cleared": cleared_cnt,
		"supernova_armed": supernova_shot_armed,
		"wave_cleared": wave_cleared,
		"score_gained": ult_pts
	}


func advance_to_next_level() -> void:
	if is_game_over:
		return
	awaiting_next_level = false
	wave += 1
	_shots_per_push = _stage_shots_per_push(wave)
	shots_until_push = _shots_per_push
	ceiling_pushes_left = _stage_ceiling_pushes(wave)
	_populate_wave_rows(_stage_init_rows(wave))
	current_organ = _pick_shooter_organ()
	_current_wild = _last_pick_wild
	next_organ = _pick_shooter_organ(current_organ)
	_next_wild = _last_pick_wild
	_cached_traj = compute_aim_trajectory(aim_angle)
	_update_swap_button_label()
	_play_sfx("level_transition")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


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
			Vector2(_arena_center().x, arena_origin.y + bubble_d * 2.2),
			_loc_tr("FEVER_BANNER_START"),
			Color(1.0, 0.88, 0.24)
		)
		_vfx.spawn_screen_flash(Rect2(arena_origin, arena_size), Color(1.0, 0.90, 0.32), 0.26)


func push_ceiling_row() -> void:
	for r in range(ROWS - 1, 0, -1):
		for c in range(COLS):
			grid[r][c] = grid[r - 1][c]
	row_parity = 1 - row_parity
	var pool_n := _active_organ_count()
	for c in range(COLS):
		grid[0][c] = ORGANS[rng.randi_range(0, pool_n - 1)]
	if DisplayServer.get_name() != "headless" or force_animate_in_tests:
		_ceiling_push_offset_y = -bubble_d * ROW_SIN60
	_play_sfx("hazard_warning", 1.0, -3.0)


func _has_bubble_in_danger_row() -> bool:
	for c in range(COLS):
		if get_bubble(Vector2i(c, ROWS - 1)) != "":
			return true
	return false


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	_flying_active = false
	for r in range(maxi(1, ROWS - 5), ROWS):
		for c in range(COLS):
			set_bubble(Vector2i(c, r), "")
	for fp in find_floating_avalanche():
		set_bubble(fp, "")
	if count_occupied() == 0:
		_populate_wave_rows(3)
	shots_until_push = _shots_per_push
	_cached_traj = compute_aim_trajectory(aim_angle)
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
	_flying_active = false
	fever_timer = 0.0
	_set_fever_audio(false)
	_play_sfx("defeat")
	_haptic(45)
	game_over.emit(score, wave, reason_key, {
		"total_popped": total_popped,
		"total_avalanche": total_avalanche,
		"shots_fired": shots_fired,
		"fever_triggers": fever_triggers
	})


func _emit_hud() -> void:
	_refresh_push_state()
	var rem := count_occupied()
	# v4.2.0: HUD shows the countdown of shots until the next ceiling push.
	var push_params := {"wave": wave, "left": rem, "shots": shots_until_push}
	var sub := _loc_tr("SHOOTER_LEVEL_STATUS_PUSH", push_params)
	if sub.begins_with("SHOOTER_LEVEL_STATUS_PUSH"):
		sub = "%s • ⬇%d" % [_loc_tr("SHOOTER_LEVEL_STATUS_FINAL", push_params), shots_until_push]
	var prog := clampf(1.0 - (float(rem) / float(maxi(1, maxi(rem, wave_initial_bubbles)))), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, prog)


func advance_animations(delta: float) -> void:
	_anim_time += delta
	var needs_draw := not _is_reduce_motion()

	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
		needs_draw = true
		if fever_timer <= 0.0:
			_set_fever_audio(false)

	# Smooth cannon barrel angular damping
	if absf(_vis_aim_angle - aim_angle) > 0.001:
		_vis_aim_angle = lerpf(_vis_aim_angle, aim_angle, clampf(1.0 - exp(-24.0 * delta), 0.0, 1.0))
		needs_draw = true
	else:
		_vis_aim_angle = aim_angle

	# Smooth 180° orbital swap timer
	if _swap_anim_t > 0.0:
		_swap_anim_t = maxf(0.0, _swap_anim_t - delta)
		needs_draw = true

	# Smooth ceiling push downward glide
	if absf(_ceiling_push_offset_y) > 0.4:
		_ceiling_push_offset_y = lerpf(_ceiling_push_offset_y, 0.0, clampf(1.0 - exp(-16.0 * delta), 0.0, 1.0))
		needs_draw = true
	else:
		_ceiling_push_offset_y = 0.0

	if _wall_squash_t > 0.0:
		_wall_squash_t = maxf(0.0, _wall_squash_t - delta)
		needs_draw = true

	# Constant-pixel-velocity projectile travel
	if _flying_active:
		needs_draw = true
		var speed := PROJECTILE_SPEED_PX * (1.28 if _is_reduce_motion() else 1.0)
		_flying_dist_px += speed * delta
		for bev in _flying_bounce_points:
			if not bool(bev["fired"]) and _flying_dist_px >= float(bev["dist"]):
				bev["fired"] = true
				_wall_squash_t = 0.12
				_wall_ripples.append({
					"pos": bev["pos"],
					"col": ORGAN_AIM_COLORS.get(_flying_organ, Color(1.0, 0.92, 0.48)),
					"t": 0.24
				})
				_play_sfx("tile_select", 1.24, -3.5)
		if _flying_dist_px >= _flying_total_dist:
			_flying_active = false
			resolve_shot_at_cell(_flying_landing, _flying_organ, _flying_bounces)

	# Neighbor impact jiggle decay
	if not _jiggle_map.is_empty():
		needs_draw = true
		var done_keys: Array[Vector2i] = []
		for k in _jiggle_map.keys():
			var jp: Vector2i = k
			var jinfo: Dictionary = _jiggle_map[jp]
			jinfo["timer"] = float(jinfo["timer"]) - delta
			if float(jinfo["timer"]) <= 0.0:
				done_keys.append(jp)
		for dk in done_keys:
			_jiggle_map.erase(dk)

	# Wall bounce light ripples
	if not _wall_ripples.is_empty():
		needs_draw = true
		for i in range(_wall_ripples.size() - 1, -1, -1):
			_wall_ripples[i]["t"] = float(_wall_ripples[i]["t"]) - delta
			if float(_wall_ripples[i]["t"]) <= 0.0:
				_wall_ripples.remove_at(i)

	# Two-stage bubble pop shatter shockwaves
	if not _popping_bubbles.is_empty():
		needs_draw = true
		for i in range(_popping_bubbles.size() - 1, -1, -1):
			_popping_bubbles[i]["elapsed"] = float(_popping_bubbles[i]["elapsed"]) + delta
			if float(_popping_bubbles[i]["elapsed"]) >= float(_popping_bubbles[i]["duration"]):
				_popping_bubbles.remove_at(i)

	# Falling gravity avalanche bubbles
	if not _falling_bubbles.is_empty():
		needs_draw = true
		var bottom_y := arena_origin.y + arena_size.y - bubble_d * 0.65
		for i in range(_falling_bubbles.size() - 1, -1, -1):
			var fb: Dictionary = _falling_bubbles[i]
			var vel: Vector2 = fb["vel"]
			vel.y += 1720.0 * delta
			var pos: Vector2 = fb["pos"] + vel * delta
			fb["vel"] = vel
			fb["pos"] = pos
			fb["rot"] = float(fb["rot"]) + float(fb["vrot"]) * delta
			if pos.y >= bottom_y:
				if is_instance_valid(_vfx):
					_vfx.spawn_tile_burst(pos, str(fb["organ"]), int(bubble_d), true)
				_falling_bubbles.remove_at(i)

	if needs_draw and is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused:
		return
	advance_animations(delta)


func _update_aim_from_point(pt: Vector2) -> void:
	var dv := pt - launcher_pos
	if dv.y > -24.0:
		dv.y = -24.0
	aim_angle = clampf(atan2(dv.y, dv.x), -PI + 0.22, -0.22)
	_cached_traj = compute_aim_trajectory(aim_angle)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _aim_touch_idx >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func cancel_active_gesture() -> void:
	_aiming = false
	_aim_touch_idx = -1
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func reset_touch_guard_for_test() -> void:
	_last_touch_ms = -10000
	cancel_active_gesture()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_active_gesture()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_active_gesture()


func _finish_aim_release(local_pt: Vector2, allow_fire: bool) -> void:
	var was_aiming := _aiming
	_aiming = false
	_aim_touch_idx = -1
	if was_aiming and allow_fire and not is_game_over and not is_paused and not _flying_active:
		_update_aim_from_point(local_pt)
		shoot_at_angle(aim_angle, false)
	elif is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if _aim_touch_idx == -1 or not is_visible_in_tree() or not is_instance_valid(_board_canvas):
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _aim_touch_idx:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * st.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_last_touch_ms = Time.get_ticks_msec()
				var should_fire := local_pt.y < (_board_canvas.size.y + 18.0) and local_pt.y >= -40.0
				_finish_aim_release(local_pt, should_fire)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _aim_touch_idx == -99:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * mb.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				var should_fire := local_pt.y < (_board_canvas.size.y + 18.0) and local_pt.y >= -40.0
				_finish_aim_release(local_pt, should_fire)


func _on_canvas_gui_input(event: InputEvent) -> void:
	# Always process releases first so _flying_active / pause never traps _aim_touch_idx!
	if event is InputEventScreenTouch:
		var st_rel := event as InputEventScreenTouch
		if not st_rel.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if st_rel.index == _aim_touch_idx:
				_finish_aim_release(st_rel.position, true)
			return
	elif event is InputEventMouseButton:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT and not mb_rel.pressed:
			if not _is_recent_touch() and _aim_touch_idx == -99:
				_finish_aim_release(mb_rel.position, true)
			return

	if is_game_over or is_paused or awaiting_next_level or _flying_active:
		return

	var next_pos := launcher_pos + Vector2(bubble_d * 1.34, bubble_d * 0.12)
	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _aim_touch_idx != -1:
				cancel_active_gesture()
			if st.position.distance_to(launcher_pos) <= bubble_d * 0.95 or st.position.distance_to(next_pos) <= bubble_d * 0.78:
				swap_bubbles()
				return
			_aim_touch_idx = st.index
			_aiming = true
			_update_aim_from_point(st.position)
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if _aiming and sd.index == _aim_touch_idx:
			_update_aim_from_point(sd.position)
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _aim_touch_idx != -1:
				cancel_active_gesture()
			if event.position.distance_to(launcher_pos) <= bubble_d * 0.95 or event.position.distance_to(next_pos) <= bubble_d * 0.78:
				swap_bubbles()
				return
			_aim_touch_idx = -99
			_aiming = true
			_update_aim_from_point(event.position)
	elif not _is_recent_touch() and event is InputEventMouseMotion and _aiming and _aim_touch_idx == -99:
		_update_aim_from_point(event.position)


func _on_resized() -> void:
	_recompute_geometry()
	_cached_traj = compute_aim_trajectory(aim_angle)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	if not is_instance_valid(_board_canvas):
		return
	var avail := _board_canvas.size
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(980.0, 1320.0)
	var fever_strip_h := 62.0
	var usable_w := maxf(240.0, avail.x - 12.0)
	var usable_h := maxf(360.0, avail.y - 18.0 - fever_strip_h)
	var total_h_units := 1.0 + float(ROWS - 1) * ROW_SIN60 + 1.95
	bubble_d = maxf(28.0, floor(minf(usable_w / (float(COLS) + 0.5), usable_h / total_h_units)))
	arena_size = Vector2((float(COLS) + 0.5) * bubble_d, total_h_units * bubble_d)
	var total_block_h := fever_strip_h + arena_size.y
	var start_y := maxf(10.0, floor((avail.y - total_block_h) * 0.5))
	arena_origin = Vector2(
		floor((avail.x - arena_size.x) * 0.5),
		start_y + fever_strip_h
	)
	_fever_bar_rect = Rect2(
		Vector2(arena_origin.x - 8.0, start_y + 2.0),
		Vector2(arena_size.x + 16.0, 50.0)
	)
	launcher_pos = Vector2(
		arena_origin.x + arena_size.x * 0.5,
		arena_origin.y + arena_size.y - bubble_d * 0.78
	)
	_cached_traj.clear()


func _arena_center() -> Vector2:
	return arena_origin + arena_size * 0.5


func _draw_fever_strip() -> void:
	if _fever_bar_rect.size.x <= 40.0 or _font_bold == null:
		return
	var fever_on := is_fever_active()
	var bg_col := Color(0.24, 0.12, 0.02, 0.90) if fever_on else Color(0.04, 0.18, 0.22, 0.86)
	var bd_col := Color(1.0, 0.86, 0.26, 0.98) if fever_on else Color(0.56, 0.88, 0.80, 0.72)
	var strip_sb := _make_panel_box(bg_col, 18, bd_col, 3, 0, 0)
	_board_canvas.draw_style_box(strip_sb, _fever_bar_rect)

	var fill_ratio := clampf(fever_timer / maxf(1.0, _fever_max_dur), 0.0, 1.0) if fever_on else clampf(fever_gauge, 0.0, 1.0)
	if fill_ratio > 0.01:
		var inner_w := (_fever_bar_rect.size.x - 8.0) * fill_ratio
		var fill_col := Color(0.96, 0.58, 0.08, 0.88) if fever_on else Color(0.10, 0.58, 0.48, 0.78)
		var fill_sb := _make_panel_box(fill_col, 14, Color.TRANSPARENT, 0, 0, 0)
		_board_canvas.draw_style_box(fill_sb, Rect2(_fever_bar_rect.position + Vector2(4.0, 4.0), Vector2(maxf(14.0, inner_w), _fever_bar_rect.size.y - 8.0)))

	var fs_strip := _fs(24)
	var text_y := _fever_bar_rect.position.y + _fever_bar_rect.size.y * 0.5 + float(fs_strip) * 0.34
	if fever_on:
		var f_txt := _loc_tr("FEVER_CHIP_ACTIVE", {"sec": "%.1f" % fever_timer})
		_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), f_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, 6, Color(0.10, 0.04, 0.01, 0.95))
		_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), f_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, Color(1.0, 0.98, 0.76))
	else:
		var pct := int(round(fever_gauge * 100.0))
		var left_txt := _loc_tr("FEVER_CHIP_GAUGE", {"pct": pct})
		if pop_streak >= 2:
			var right_txt := _loc_tr("SPEED_COMBO_TAG", {"combo": pop_streak})
			_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x + 18.0, text_y), left_txt, HORIZONTAL_ALIGNMENT_LEFT, _fever_bar_rect.size.x * 0.58, fs_strip, 5, Color(0.02, 0.10, 0.12, 0.92))
			_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x + 18.0, text_y), left_txt, HORIZONTAL_ALIGNMENT_LEFT, _fever_bar_rect.size.x * 0.58, fs_strip, Color(0.92, 1.0, 0.96))
			_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), right_txt, HORIZONTAL_ALIGNMENT_RIGHT, _fever_bar_rect.size.x - 18.0, fs_strip, 6, Color(0.08, 0.04, 0.01, 0.95))
			_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), right_txt, HORIZONTAL_ALIGNMENT_RIGHT, _fever_bar_rect.size.x - 18.0, fs_strip, Color(1.0, 0.90, 0.32))
		else:
			_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), left_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, 5, Color(0.02, 0.10, 0.12, 0.92))
			_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), left_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, Color(0.92, 1.0, 0.96))


func _draw_pop_shockwave(center: Vector2, organ: String, progress: float) -> void:
	var p := clampf(progress, 0.0, 1.0)
	var fade := 1.0 - p
	var col: Color = ORGAN_AIM_COLORS.get(organ, Color(1.0, 0.90, 0.45))
	var r1 := bubble_d * lerpf(0.28, 0.76, sqrt(p))
	var r2 := bubble_d * lerpf(0.14, 0.52, p)
	_board_canvas.draw_circle(center, r2, Color(1.0, 0.98, 0.84, 0.34 * fade * fade))
	_board_canvas.draw_arc(center, r1, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.95 * fade), 5.5 * fade + 1.5)
	_board_canvas.draw_arc(center, r2, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.88 * fade), 3.5 * fade + 1.0)
	for i in range(7):
		var ang := float(i) * (TAU / 7.0) + p * 0.8
		var dp := center + Vector2(cos(ang), sin(ang)) * bubble_d * lerpf(0.18, 0.68, sin(p * PI * 0.5))
		_board_canvas.draw_circle(dp, maxf(2.5, bubble_d * 0.07 * fade), Color(1.0, 0.98, 0.85, 0.90 * fade))


func _draw_arena() -> void:
	if arena_size.x <= 0.0:
		_recompute_geometry()

	_draw_fever_strip()

	var tray_rect := Rect2(arena_origin - Vector2(12, 12), arena_size + Vector2(24, 24))
	if is_fever_active():
		var pulse_a := 0.38 + 0.22 * sin(_anim_time * 7.5)
		var aura_sb := _make_panel_box(Color(1.0, 0.82, 0.20, 0.14), 34, Color(1.0, 0.90, 0.30, pulse_a), 7, 0, 0)
		_board_canvas.draw_style_box(aura_sb, tray_rect.grow(6.0))

	var border_col := Color(1.0, 0.92, 0.34, 0.98) if is_fever_active() else Color(0.98, 0.86, 0.48, 0.95)
	var tray_sb := _make_panel_box(Color(0.05, 0.20, 0.26, 0.78), 28, border_col, 4, 0, 0)
	tray_sb.border_width_bottom = 10
	tray_sb.shadow_size = 18
	tray_sb.shadow_color = Color(0.01, 0.06, 0.08, 0.40)
	tray_sb.shadow_offset = Vector2(0, 7)
	_board_canvas.draw_style_box(tray_sb, tray_rect)

	# v4.2.0: ceiling flashes red when the next shot triggers a ceiling push.
	if push_warning_active and not is_game_over:
		var warn_a := 0.45 + 0.35 * absf(sin(_anim_time * 9.0))
		var ceil_y := arena_origin.y + 4.0
		_board_canvas.draw_line(Vector2(arena_origin.x + 8.0, ceil_y), Vector2(arena_origin.x + arena_size.x - 8.0, ceil_y), Color(1.0, 0.30, 0.26, warn_a), 9.0)

	# Clean open arena (no empty slot grid circles & no landing prediction ring!)
	# Danger line at top of Row ROWS - 1
	var danger_y := cell_center(Vector2i(0, ROWS - 1)).y - bubble_d * 0.48
	var seg_w := 24.0
	var gx := arena_origin.x + 10.0
	while gx < arena_origin.x + arena_size.x - 10.0:
		var end_x := minf(gx + seg_w, arena_origin.x + arena_size.x - 10.0)
		_board_canvas.draw_line(Vector2(gx, danger_y), Vector2(end_x, danger_y), Color(1.0, 0.38, 0.34, 0.86), 4.5)
		gx += seg_w * 1.75

	# Short Fading Marching Dotted Aim Line (~42% height, tapers smoothly to 0 alpha, no landing slot!)
	if not is_game_over and not _flying_active:
		var preview := get_aim_preview_points(aim_angle)
		var pts: Array = preview.get("points", [])
		var max_len := maxf(1.0, float(preview.get("max_len", 160.0)))
		var aim_col: Color = ORGAN_AIM_COLORS.get(current_organ, Color(1.0, 0.94, 0.52, 0.95))
		var dot_spacing := maxf(18.0, bubble_d * 0.28)
		var march_phase := 0.0 if _is_reduce_motion() else fmod(_anim_time * 78.0, dot_spacing)
		var dist_acc := march_phase
		var total_walked := 0.0
		for i in range(1, pts.size()):
			var p0: Vector2 = pts[i - 1]
			var p1: Vector2 = pts[i]
			var seg := p1 - p0
			var slen := seg.length()
			if slen <= 0.001:
				continue
			var dir_n := seg / slen
			var d := dot_spacing - dist_acc
			while d <= slen:
				var cum_d := total_walked + d
				var fade := pow(clampf(1.0 - cum_d / max_len, 0.0, 1.0), 1.35)
				if fade > 0.05:
					var dp := p0 + dir_n * d
					var r_core := lerpf(2.2, 5.2, fade)
					_board_canvas.draw_circle(dp, r_core + 1.8, Color(0.02, 0.10, 0.12, 0.74 * fade))
					_board_canvas.draw_circle(dp, r_core, Color(aim_col.r, aim_col.g, aim_col.b, aim_col.a * fade))
				d += dot_spacing
			dist_acc = slen - (d - dot_spacing)
			total_walked += slen

	# Settled hex bubbles (with neighbor impact jiggle & smooth ceiling push)
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var org := get_bubble(p)
			if org == "":
				continue
			var draw_p := cell_center(p) + Vector2(0.0, _ceiling_push_offset_y)
			var sc_v := Vector2.ONE
			if _jiggle_map.has(p):
				var jinfo: Dictionary = _jiggle_map[p]
				var jt := clampf(float(jinfo["timer"]) / 0.24, 0.0, 1.0)
				var jamp := sin((1.0 - jt) * PI * 2.0) * jt * bubble_d * 0.10
				draw_p += (jinfo["dir"] as Vector2) * jamp
				var jsq := 1.0 + 0.06 * sin((1.0 - jt) * PI * 2.0) * jt
				sc_v = Vector2(jsq, 2.0 - jsq)
			elif not _is_reduce_motion():
				var ph := _anim_time * 4.6 + float(c) * 0.58 + float(r) * 0.44
				draw_p.y += sin(ph) * 3.4
				var bsq := 1.0 + 0.038 * sin(ph * 1.25)
				sc_v = Vector2(bsq, 2.0 - bsq)
			_draw_bubble_at(draw_p, org, bubble_d * 0.98, false, sc_v, 1.0)

	# Active Popping Bubbles (Stage 1 swell -> Stage 2 shockwave burst!)
	for pb in _popping_bubbles:
		var pt := clampf(float(pb["elapsed"]) / maxf(0.01, float(pb["duration"])), 0.0, 1.0)
		var ppos: Vector2 = pb["pos"]
		var porg := str(pb["organ"])
		if pt < 0.36:
			var st := pt / 0.36
			var sc := lerpf(1.0, 1.32, st * (2.0 - st))
			_draw_bubble_at(ppos, porg, bubble_d * 0.96, true, Vector2(sc, sc), 1.0, st)
		else:
			var bt := (pt - 0.36) / 0.64
			var shrink := lerpf(1.32, 0.0, bt * bt)
			var fa := clampf(1.0 - bt * 1.15, 0.0, 1.0)
			if fa > 0.02:
				_draw_bubble_at(ppos, porg, bubble_d * 0.96, true, Vector2(shrink, shrink), fa, 1.0 - bt)
			_draw_pop_shockwave(ppos, porg, bt)

	# Gravity-Tumbling Avalanche Bubbles!
	for fb in _falling_bubbles:
		var fpos: Vector2 = fb["pos"]
		var forg := str(fb["organ"])
		_draw_bubble_at(fpos, forg, bubble_d * 0.94, true, Vector2.ONE, float(fb["alpha"]), 0.25)

	# Wall Bounce Light Ripples
	for wr in _wall_ripples:
		var wt := 1.0 - clampf(float(wr["t"]) / 0.24, 0.0, 1.0)
		var wcol: Color = wr["col"]
		_board_canvas.draw_arc(wr["pos"], bubble_d * lerpf(0.18, 0.62, wt), 0.0, TAU, 22, Color(wcol.r, wcol.g, wcol.b, 0.85 * (1.0 - wt)), 4.0)

	# Launcher Turret Ring + Pointer + Smooth 180° Orbital Swap
	var aim_dir := Vector2(cos(_vis_aim_angle), sin(_vis_aim_angle))
	_board_canvas.draw_line(launcher_pos, launcher_pos + aim_dir * (bubble_d * 0.86), Color(1.0, 0.92, 0.52, 0.88), 9.0)
	_board_canvas.draw_circle(launcher_pos, bubble_d * 0.62, Color(0.07, 0.28, 0.32, 0.90))
	_board_canvas.draw_arc(launcher_pos, bubble_d * 0.62, 0.0, TAU, 32, Color(1.0, 0.88, 0.42, 0.96), 4.5)

	var next_pos := launcher_pos + Vector2(bubble_d * 1.34, bubble_d * 0.12)
	_board_canvas.draw_circle(next_pos, bubble_d * 0.42, Color(0.07, 0.24, 0.28, 0.86))
	_board_canvas.draw_arc(next_pos, bubble_d * 0.42, 0.0, TAU, 24, Color(0.76, 0.96, 0.90, 0.84), 3.0)

	if _swap_anim_t > 0.0:
		var total_sw := SWAP_ORBIT_DURATION * (0.6 if _is_reduce_motion() else 1.0)
		var st_orb := 1.0 - clampf(_swap_anim_t / maxf(0.01, total_sw), 0.0, 1.0)
		var ease_orb := st_orb * st_orb * (3.0 - 2.0 * st_orb)
		var mid := (launcher_pos + next_pos) * 0.5
		var half_v := next_pos - mid
		var ang_orb := (1.0 - ease_orb) * PI
		var cos_a := cos(ang_orb)
		var sin_a := sin(ang_orb)
		var rot_v := Vector2(half_v.x * cos_a - half_v.y * sin_a * 0.55, half_v.x * sin_a * 0.55 + half_v.y * cos_a)
		var cur_draw_pos := mid - rot_v
		var nxt_draw_pos := mid + rot_v
		_draw_bubble_at(nxt_draw_pos, next_organ, bubble_d * lerpf(0.96, 0.68, ease_orb), false)
		if not _flying_active and not is_game_over:
			_draw_bubble_at(cur_draw_pos, current_organ, bubble_d * lerpf(0.68, 0.96, ease_orb), true)
	else:
		_draw_bubble_at(next_pos, next_organ, bubble_d * 0.68, false)
		if not _flying_active and not is_game_over:
			if supernova_shot_armed:
				var sn_r := bubble_d * (0.62 + 0.08 * sin(_anim_time * 9.0))
				_board_canvas.draw_circle(launcher_pos, sn_r * 1.15, Color(1.0, 0.88, 0.20, 0.30))
				_board_canvas.draw_arc(launcher_pos, sn_r, 0.0, TAU, 28, Color(1.0, 0.94, 0.36, 0.96), 4.5)
			_draw_bubble_at(launcher_pos, current_organ, bubble_d * 0.96, true)

	# Active Flying Projectile + Glowing 7-Orb Comet Ribbon Trail!
	if _flying_active and not _flying_points.is_empty():
		var fpos := _sample_flying_pos(_flying_dist_px)
		var trail_col: Color = ORGAN_AIM_COLORS.get(_flying_organ, Color(1.0, 0.92, 0.48))
		for ti in range(6, 0, -1):
			var back_d := _flying_dist_px - float(ti) * (bubble_d * 0.24)
			if back_d > 0.0:
				var tpos := _sample_flying_pos(back_d)
				var ratio := 1.0 - float(ti) / 7.0
				_board_canvas.draw_circle(tpos, bubble_d * 0.34 * ratio, Color(trail_col.r, trail_col.g, trail_col.b, 0.34 * ratio))
				_board_canvas.draw_circle(tpos, bubble_d * 0.18 * ratio, Color(1.0, 1.0, 0.92, 0.42 * ratio))

		var fly_scale := Vector2.ONE
		if _wall_squash_t > 0.0:
			var wq := sin((_wall_squash_t / 0.12) * PI) * 0.20
			fly_scale = Vector2(1.0 - wq, 1.0 + wq)
		_draw_bubble_at(fpos, _flying_organ, bubble_d * 0.98, true, fly_scale, 1.0, 0.22)


func _draw_bubble_at(center: Vector2, organ: String, sz: float, happy: bool, scale_v: Vector2 = Vector2.ONE, alpha: float = 1.0, flash: float = 0.0) -> void:
	var glow_col: Color = ORGAN_AIM_COLORS.get(organ, Color(1, 1, 1, 0.85))
	var r_x := sz * 0.49 * scale_v.x
	var r_y := sz * 0.49 * scale_v.y
	var r_avg := (r_x + r_y) * 0.5

	# Soft 3D drop shadow
	_board_canvas.draw_circle(center + Vector2(0.0, sz * 0.07), r_avg * 0.95, Color(0.01, 0.07, 0.09, 0.28 * alpha))
	# Tinted 3D glass sphere body
	_board_canvas.draw_circle(center, r_avg, Color(glow_col.r, glow_col.g, glow_col.b, 0.28 * alpha))

	var key := (organ + "_happy") if (happy and _textures.has(organ + "_happy")) else organ
	var tex: Texture2D = _textures.get(key, _textures.get(organ, null))
	if tex != null:
		var d_sz := Vector2(sz * 0.94 * scale_v.x, sz * 0.94 * scale_v.y)
		var rect := Rect2(center - d_sz * 0.5, d_sz)
		var mod := Color(1.0 + flash * 0.55, 1.0 + flash * 0.52, 1.0 + flash * 0.40, alpha)
		_board_canvas.draw_texture_rect(tex, rect, false, mod)

	# Crisp 3D Glass Rim + Top-Left Specular Crescent Highlight!
	_board_canvas.draw_arc(center, r_avg, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, (0.50 + flash * 0.35) * alpha), 2.4)
	_board_canvas.draw_arc(center, r_avg * 0.82, PI * 1.12, PI * 1.62, 12, Color(1.0, 1.0, 1.0, 0.62 * alpha), maxf(2.5, sz * 0.045))
	_board_canvas.draw_circle(center + Vector2(-r_avg * 0.44, -r_avg * 0.44), maxf(2.2, sz * 0.048), Color(1.0, 1.0, 1.0, 0.72 * alpha))
