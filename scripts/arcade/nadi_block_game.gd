class_name NadiBlockGame
extends Control
## Nadi Block (6x12 3D Organ Columns/Tetris Arcade Mode — v3.2.0 Silky Glide & XL Edition):
## Continuous sub-pixel horizontal & vertical glide, animated vertical cycle-rotate,
## speed-streak hard drop, unmistakable two-stage match & toxin shatter shockwaves,
## smooth gravity cascade drops with jelly landing, 3D frosted glass cells, and XL controls.

signal hud_updated(score: int, level: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, level_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const COLS: int = 6
const ROWS: int = 12
const ORGANS: Array[String] = ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]
const TOXIN_SPRITES: Array[String] = ["overload", "overload_soda", "overload_snack", "overload_smoke"]
const MATCH_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(1, 1),
	Vector2i(-1, 1)
]
const ORTHO_DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0)
]

const ORGAN_TINTS := {
	"heart": Color(1.0, 0.36, 0.50),
	"brain": Color(0.78, 0.52, 1.0),
	"lungs": Color(0.32, 0.90, 0.98),
	"kidneys": Color(1.0, 0.70, 0.28),
	"stomach": Color(1.0, 0.58, 0.30),
	"liver": Color(1.0, 0.86, 0.24),
	"muscle": Color(0.96, 0.34, 0.68)
}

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
	"capsule": "res://assets/sprites/tiles/special_golden_capsule.png",
	"overload": "res://assets/sprites/tiles/special_overload.png",
	"overload_soda": "res://assets/sprites/tiles/special_overload_soda.png",
	"overload_snack": "res://assets/sprites/tiles/special_overload_snack.png",
	"overload_smoke": "res://assets/sprites/tiles/special_overload_smoke.png"
}

const HARD_DROP_DURATION: float = 0.09
const SHATTER_DURATION: float = 0.19
const FALL_DURATION: float = 0.16
const CYCLE_DURATION: float = 0.10
const FEVER_DURATION_SEC: float = 8.0

var grid: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var speed_level: int = 1
var level_start_score: int = 0
var level_target_score: int = 1100
var organs_cleared: int = 0
var toxins_cleared: int = 0
var max_cascade: int = 0
var pieces_locked: int = 0
var match_streak: int = 0
var fever_gauge: float = 0.0
var fever_timer: float = 0.0
var fever_triggers: int = 0
var captain_charge: float = 0.0
var bonus_coins_collected: int = 0
var active_piece: bool = false
var is_game_over: bool = false
var is_paused: bool = false
var pause_on_level_complete: bool = false
var awaiting_next_level: bool = false
var _pending_level_clear: bool = false
var second_wind_used: bool = false
var difficulty: String = "medium"
var _perks: Dictionary = {}
var _fever_max_dur: float = FEVER_DURATION_SEC
var force_animate_in_tests: bool = false

# piece_organs = [top_organ, mid_organ, bottom_organ]
# bottom_organ sits at (piece_col, piece_row), mid at piece_row - 1, top at piece_row - 2
var piece_col: int = 2
var piece_row: int = 2
var piece_organs: Array[String] = ["heart", "brain", "lungs"]
var next_organs: Array[String] = ["kidneys", "heart", "lungs"]

# Sub-pixel smooth glide & cascade timeline state
var _vis_col_f: float = 2.0
var _vis_row_f: float = 2.0
var _cycle_anim_t: float = 0.0
var _land_squash_t: float = 0.0
var _anim_queue: Array[Dictionary] = []
var _recording_anim: bool = false
var _shake_offset: Vector2 = Vector2.ZERO
var _shake_tween: Tween = null

var _fall_accum: float = 0.0
var _anim_time: float = 0.0

# Geometry & 3D Frosted Glass Styles
var cell_px: int = 76
var board_origin: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO
var _next_box_rect: Rect2 = Rect2()
var _fever_bar_rect: Rect2 = Rect2()
var _sb_cell_even: StyleBoxFlat
var _sb_cell_odd: StyleBoxFlat

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_left: Button
var _btn_rotate: Button
var _btn_right: Button
var _btn_drop: Button

# Touch & mouse gesture tracking
var _touch_active: bool = false
var _touch_idx: int = -1
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_last_col_x: float = 0.0
var _touch_start_msec: int = 0
var _touch_moved_horiz: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var was_empty := grid.is_empty()
	if was_empty:
		clear_grid()
	_load_assets()
	_init_cell_styles()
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
	return not _anim_queue.is_empty()


func _loc_tr(key: String, params: Dictionary = {}) -> String:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm != null and lm.has_method("tr_key"):
		return str(lm.call("tr_key", key, params))
	var fallback := key
	for k in params.keys():
		fallback = fallback.replace("{%s}" % str(k), str(params[k]))
	return fallback


func _play_combo_scale(step: int) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_combo_scale_sfx"):
		am.call("play_combo_scale_sfx", step, is_fever_active())


func _set_fever_audio(active: bool) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_fever_music_boost"):
		am.call("set_fever_music_boost", active)


func _play_sfx(ev: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", ev, pitch, vol_db)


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


func _init_cell_styles() -> void:
	_sb_cell_even = StyleBoxFlat.new()
	_sb_cell_even.bg_color = Color(0.09, 0.25, 0.28, 0.48)
	_sb_cell_even.border_color = Color(0.84, 0.98, 0.96, 0.34)
	_sb_cell_even.border_width_left = 2
	_sb_cell_even.border_width_top = 2
	_sb_cell_even.border_width_right = 2
	_sb_cell_even.border_width_bottom = 4
	_sb_cell_even.set_corner_radius_all(13)

	_sb_cell_odd = StyleBoxFlat.new()
	_sb_cell_odd.bg_color = Color(0.90, 0.99, 0.97, 0.32)
	_sb_cell_odd.border_color = Color(1.0, 1.0, 1.0, 0.42)
	_sb_cell_odd.border_width_left = 2
	_sb_cell_odd.border_width_top = 2
	_sb_cell_odd.border_width_right = 2
	_sb_cell_odd.border_width_bottom = 4
	_sb_cell_odd.set_corner_radius_all(13)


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


func _style_ctrl_btn(btn: Button, bg: Color, font_px: int = 33) -> void:
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", font_px)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.10, 0.12, 0.82))
	btn.add_theme_constant_override("outline_size", 5)
	var normal := _make_panel_box(bg, 18, bg.darkened(0.34), 2, 10, 10)
	normal.border_width_bottom = 7
	var hover := _make_panel_box(bg.lightened(0.10), 18, bg.darkened(0.28), 2, 10, 10)
	hover.border_width_bottom = 7
	var pressed := _make_panel_box(bg.darkened(0.10), 18, bg.darkened(0.40), 2, 10, 12)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func _build_internal_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	_board_canvas = Control.new()
	_board_canvas.name = "BlockBoardCanvas"
	_board_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.custom_minimum_size = Vector2(0, 440)
	_board_canvas.draw.connect(_draw_board_canvas)
	_board_canvas.gui_input.connect(_on_canvas_gui_input)
	_board_canvas.resized.connect(_on_resized)
	root_vb.add_child(_board_canvas)

	_vfx = VFXController.new()
	_vfx.name = "VFXController"
	_board_canvas.add_child(_vfx)
	_vfx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_controls_bar = PanelContainer.new()
	_controls_bar.add_theme_stylebox_override("panel", _make_panel_box(Color(0.995, 0.99, 0.965, 0.97), 26, Color(0.92, 0.76, 0.38, 0.92), 4, 14, 12))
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

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 10)
	ctrl_vb.add_child(btn_hb)

	_btn_left = Button.new()
	_btn_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_left.custom_minimum_size = Vector2(0, 92)
	_btn_left.clip_text = true
	_btn_left.pressed.connect(func(): move_horizontal(-1))
	btn_hb.add_child(_btn_left)

	_btn_rotate = Button.new()
	_btn_rotate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_rotate.custom_minimum_size = Vector2(0, 92)
	_btn_rotate.clip_text = true
	_btn_rotate.pressed.connect(func(): cycle_piece())
	btn_hb.add_child(_btn_rotate)

	_btn_right = Button.new()
	_btn_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_right.custom_minimum_size = Vector2(0, 92)
	_btn_right.clip_text = true
	_btn_right.pressed.connect(func(): move_horizontal(1))
	btn_hb.add_child(_btn_right)

	_btn_drop = Button.new()
	_btn_drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_drop.custom_minimum_size = Vector2(0, 92)
	_btn_drop.clip_text = true
	_btn_drop.pressed.connect(func(): hard_drop())
	btn_hb.add_child(_btn_drop)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(29))
	var b_fs := _fs(31)
	if is_instance_valid(_btn_left):
		_style_ctrl_btn(_btn_left, Color(0.14, 0.48, 0.68), b_fs)
	if is_instance_valid(_btn_rotate):
		_style_ctrl_btn(_btn_rotate, Color(0.56, 0.24, 0.78), b_fs)
	if is_instance_valid(_btn_right):
		_style_ctrl_btn(_btn_right, Color(0.14, 0.48, 0.68), b_fs)
	if is_instance_valid(_btn_drop):
		_style_ctrl_btn(_btn_drop, Color(0.08, 0.66, 0.46), b_fs)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("BLOCK_TIP")
	if is_instance_valid(_btn_left):
		_btn_left.text = _loc_tr("BLOCK_BTN_LEFT")
	if is_instance_valid(_btn_rotate):
		_btn_rotate.text = _loc_tr("BLOCK_BTN_ROTATE")
	if is_instance_valid(_btn_right):
		_btn_right.text = _loc_tr("BLOCK_BTN_RIGHT")
	if is_instance_valid(_btn_drop):
		_btn_drop.text = _loc_tr("BLOCK_BTN_DROP")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


## v4.2.0: on-board toxin cap rises from 6 to 8 from level 6.
func get_toxin_cap(for_lv: int = -1) -> int:
	var lv := speed_level if for_lv < 0 else for_lv
	return 8 if lv >= 6 else 6


func _compute_level_delta(lv: int) -> int:
	# v4.2.0: +460 per level (was +380).
	var base := 1100 if lv <= 1 else (1150 + (lv - 1) * 460)
	# v4.2.0: effort x player score multiplier (difficulty + organ upgrades) so targets cannot be out-scaled
	var mult := OrganPerks.get_target_scale(_perks) if not _perks.is_empty() else OrganPerks.get_difficulty_effort_multiplier(difficulty)
	return maxi(600, int(round(float(base) * mult)))


func _set_shake_offset(off: Vector2) -> void:
	_shake_offset = off
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func apply_visual_shake(strength: float = 5.5) -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	if DisplayServer.get_name() == "headless":
		_set_shake_offset(Vector2.ZERO)
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("is_screen_shake_enabled") and not bool(gm.call("is_screen_shake_enabled")):
		_set_shake_offset(Vector2.ZERO)
		return
	_set_shake_offset(Vector2.ZERO)
	_shake_tween = create_tween()
	_shake_tween.tween_method(_set_shake_offset, Vector2.ZERO, Vector2(strength, -strength * 0.5), 0.04)
	_shake_tween.tween_method(_set_shake_offset, Vector2(strength, -strength * 0.5), Vector2(-strength * 0.8, strength * 0.6), 0.04)
	_shake_tween.tween_method(_set_shake_offset, Vector2(-strength * 0.8, strength * 0.6), Vector2(strength * 0.4, strength * 0.3), 0.04)
	_shake_tween.tween_method(_set_shake_offset, Vector2(strength * 0.4, strength * 0.3), Vector2.ZERO, 0.04)


func setup_game(seed_val: int = 0, spawn_initial_toxins: bool = true) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var sm := get_node_or_null("/root/SaveManager")
	_perks = OrganPerks.from_save_manager(sm)
	difficulty = str(_perks.get("difficulty", "medium"))
	_fever_max_dur = FEVER_DURATION_SEC + float(_perks.get("lungs_fever_bonus_sec", 0.0))

	score = 0
	speed_level = 1
	level_start_score = 0
	level_target_score = _compute_level_delta(1)
	organs_cleared = 0
	toxins_cleared = 0
	max_cascade = 0
	pieces_locked = 0
	match_streak = 0
	fever_gauge = 0.0
	fever_timer = 0.0
	fever_triggers = 0
	captain_charge = 0.0
	bonus_coins_collected = 0
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	_pending_level_clear = false
	second_wind_used = false
	_fall_accum = 0.0
	_cycle_anim_t = 0.0
	_land_squash_t = 0.0
	_anim_queue.clear()
	_recording_anim = false
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_offset = Vector2.ZERO
	_set_fever_audio(false)

	clear_grid()
	if spawn_initial_toxins:
		_seed_stage_toxins(1)

	next_organs = _roll_triplet()
	_spawn_next_piece()
	_recompute_geometry()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _seed_stage_toxins(lv: int) -> void:
	var tox_count := mini(5, (1 if difficulty == "easy" else (2 if difficulty == "medium" else 3)) + (lv - 1))
	var cols_order := [1, 4, 2, 5, 0, 3]
	for i in range(tox_count):
		var c := int(cols_order[(i + lv - 1) % cols_order.size()])
		var r := ROWS - 1 - (i / COLS)
		set_toxin_cell(Vector2i(c, r), TOXIN_SPRITES[(i + lv) % TOXIN_SPRITES.size()])


func clear_grid() -> void:
	grid.clear()
	for r in range(ROWS):
		var row_arr: Array = []
		for _c in range(COLS):
			row_arr.append(_empty_cell())
		grid.append(row_arr)


func _empty_cell() -> Dictionary:
	return {"kind": "empty", "organ": "", "toxin_type": ""}


func _clone_grid() -> Array:
	var snap: Array = []
	for r in range(ROWS):
		var row_arr: Array = []
		for c in range(COLS):
			row_arr.append((grid[r][c] as Dictionary).duplicate())
		snap.append(row_arr)
	return snap


static func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < COLS and pos.y >= 0 and pos.y < ROWS


func get_cell(pos: Vector2i) -> Dictionary:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return _empty_cell()
	return grid[pos.y][pos.x]


func is_cell_empty(pos: Vector2i) -> bool:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return false
	return str(grid[pos.y][pos.x].get("kind", "empty")) == "empty"


func set_organ_cell(pos: Vector2i, organ_type: String) -> void:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return
	grid[pos.y][pos.x] = {"kind": "organ", "organ": organ_type, "toxin_type": ""}


func set_toxin_cell(pos: Vector2i, toxin_type: String = "overload") -> void:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return
	grid[pos.y][pos.x] = {"kind": "toxin", "organ": "", "toxin_type": toxin_type}


func set_empty_cell(pos: Vector2i) -> void:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return
	grid[pos.y][pos.x] = _empty_cell()


func count_toxins() -> int:
	if grid.size() != ROWS:
		return 0
	var n := 0
	for r in range(ROWS):
		for c in range(COLS):
			if str(grid[r][c].get("kind", "")) == "toxin":
				n += 1
	return n


func _active_organ_pool_count(for_lv: int = -1) -> int:
	var lv := speed_level if for_lv < 0 else for_lv
	if lv >= 4:
		return 7
	if lv >= 2:
		return 6
	return 5


func _roll_triplet() -> Array[String]:
	var pool_n := _active_organ_pool_count()
	var out: Array[String] = []
	for _i in range(3):
		out.append(ORGANS[rng.randi_range(0, pool_n - 1)])
	if out[0] == out[1] and out[1] == out[2]:
		out[1] = ORGANS[(ORGANS.find(out[1]) + 1) % pool_n]
	return out


func _spawn_next_piece() -> bool:
	piece_organs = next_organs.duplicate()
	next_organs = _roll_triplet()
	var spawn_candidates := [2, 3, 1, 4, 0, 5]
	var chosen_col := -1
	for sc in spawn_candidates:
		if is_cell_empty(Vector2i(sc, 0)) and is_cell_empty(Vector2i(sc, 1)) and is_cell_empty(Vector2i(sc, 2)):
			chosen_col = sc
			break
	if chosen_col == -1:
		for sc in spawn_candidates:
			if is_cell_empty(Vector2i(sc, 0)):
				chosen_col = sc
				break
	if chosen_col == -1:
		active_piece = false
		_trigger_game_over("BLOCK_REASON_TOPOUT")
		return false

	piece_col = chosen_col
	if is_cell_empty(Vector2i(piece_col, 2)) and is_cell_empty(Vector2i(piece_col, 1)):
		piece_row = 2
	elif is_cell_empty(Vector2i(piece_col, 1)):
		piece_row = 1
	else:
		piece_row = 0
	_vis_col_f = float(piece_col)
	_vis_row_f = float(piece_row) - 0.65
	active_piece = true
	_fall_accum = 0.0
	return true


func get_ghost_row(col: int = -1) -> int:
	var c := piece_col if col < 0 else col
	if c < 0 or c >= COLS:
		return piece_row
	var r := maxi(0, piece_row)
	if not is_cell_empty(Vector2i(c, r)):
		return r
	while r + 1 < ROWS and is_cell_empty(Vector2i(c, r + 1)):
		r += 1
	return r


func move_horizontal(dx: int) -> bool:
	if is_game_over or is_paused or awaiting_next_level or not active_piece or dx == 0:
		return false
	var step := 1 if dx > 0 else -1
	var nc := piece_col + step
	if nc < 0 or nc >= COLS:
		return false
	for k in range(3):
		var rr := piece_row - k
		if rr >= 0 and not is_cell_empty(Vector2i(nc, rr)):
			return false
	piece_col = nc
	_play_sfx("tile_select", 1.05, -3.0)
	_haptic(8)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func cycle_piece() -> bool:
	if is_game_over or is_paused or awaiting_next_level or not active_piece or piece_organs.size() < 3:
		return false
	var bot := piece_organs[2]
	piece_organs[2] = piece_organs[1]
	piece_organs[1] = piece_organs[0]
	piece_organs[0] = bot
	if DisplayServer.get_name() != "headless" or force_animate_in_tests:
		_cycle_anim_t = CYCLE_DURATION * (0.6 if _is_reduce_motion() else 1.0)
	_play_sfx("chain_extend", 1.12, -2.0)
	_haptic(10)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func step_down() -> Dictionary:
	if is_game_over or is_paused or awaiting_next_level or not active_piece:
		return {"locked": false}
	if piece_row + 1 < ROWS and is_cell_empty(Vector2i(piece_col, piece_row + 1)):
		piece_row += 1
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {"locked": false, "piece_row": piece_row}
	return _lock_and_resolve(0, piece_row)


func hard_drop(instant: bool = false) -> Dictionary:
	if is_game_over or is_paused or awaiting_next_level or not active_piece:
		return {"locked": false, "dropped_rows": 0, "total_cleared": 0, "cascades": 0, "toxins_cleared": 0, "score_gained": 0}
	var start_r := piece_row
	var ghost_r := get_ghost_row(piece_col)
	var dropped := maxi(0, ghost_r - piece_row)
	piece_row = ghost_r
	_play_sfx("jelly_bounce", 1.06)
	_haptic(18)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_pulse_ring(_cell_center(Vector2i(piece_col, piece_row)), Color(0.32, 0.96, 0.72), cell_px, 1.15)
	return _lock_and_resolve(dropped, start_r, instant)


func _dur(base_sec: float) -> float:
	return base_sec * (0.58 if _is_reduce_motion() else 1.0)


func _lock_and_resolve(dropped_rows: int, start_r: int = -1, instant: bool = false) -> Dictionary:
	var animate := (not instant) and (force_animate_in_tests or DisplayServer.get_name() != "headless")
	var pre_lock_grid: Array = _clone_grid() if animate else []
	var locked_organs := piece_organs.duplicate()
	var locked_col := piece_col
	var locked_row := piece_row

	if animate and dropped_rows > 0 and start_r >= 0:
		_anim_queue.append({
			"phase": "hard_drop",
			"elapsed": 0.0,
			"duration": _dur(HARD_DROP_DURATION),
			"grid": pre_lock_grid,
			"col": locked_col,
			"start_row": float(start_r),
			"end_row": float(locked_row),
			"organs": locked_organs
		})

	var overflow_above := false
	for idx_in_piece in range(3):
		var target_r := piece_row - (2 - idx_in_piece)
		if target_r < 0:
			overflow_above = true
		elif target_r < ROWS:
			set_organ_cell(Vector2i(piece_col, target_r), piece_organs[idx_in_piece])

	active_piece = false
	pieces_locked += 1

	var drop_pts := dropped_rows * 4
	score += drop_pts
	_recording_anim = animate
	var cascade_res := resolve_board_cascades()
	_recording_anim = false
	var total_gained := drop_pts + int(cascade_res.get("score_gained", 0))
	var cleared_cnt := int(cascade_res.get("total_cleared", 0))
	if cleared_cnt > 0 and has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("record_arcade_activity", 1, 1 if int(cascade_res.get("cascades", 0)) >= 2 else 0, 0, int(cascade_res.get("toxins_cleared", 0)))

	if score >= level_target_score and not is_game_over:
		if _anim_queue.is_empty():
			_trigger_level_complete()
		else:
			_pending_level_clear = true
	else:
		var tox_cadence := maxi(3, 6 - speed_level / 2)
		if not is_game_over and pieces_locked % tox_cadence == 0 and count_toxins() < get_toxin_cap():
			_spawn_random_toxin()
			apply_gravity()
		if overflow_above and not is_cell_empty(Vector2i(piece_col, 0)):
			_trigger_game_over("BLOCK_REASON_TOPOUT")
		else:
			_spawn_next_piece()

	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()

	return {
		"locked": true,
		"dropped_rows": dropped_rows,
		"total_cleared": cleared_cnt,
		"cascades": int(cascade_res.get("cascades", 0)),
		"toxins_cleared": int(cascade_res.get("toxins_cleared", 0)),
		"score_gained": total_gained,
		"level_cleared": awaiting_next_level or _pending_level_clear,
		"game_over": is_game_over
	}


func _trigger_level_complete() -> void:
	_pending_level_clear = false
	var cleared_lv := speed_level
	var next_lv := cleared_lv + 1
	var next_target := score + _compute_level_delta(next_lv)
	var next_tox := mini(5, (1 if difficulty == "easy" else (2 if difficulty == "medium" else 3)) + (next_lv - 1))
	_play_sfx("victory", 1.06)
	_haptic(34)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(_board_center(), _loc_tr("BLOCK_BANNER_LEVEL", {"level": next_lv}), Color(1.0, 0.88, 0.28))
		_vfx.spawn_confetti_burst(Rect2(board_origin, board_pixel_size))
	cancel_active_gesture()
	if pause_on_level_complete:
		awaiting_next_level = true
		active_piece = false
		level_completed.emit(cleared_lv, score, next_lv, {
			"mode": "block",
			"next_colors": _active_organ_pool_count(next_lv),
			"next_toxins": next_tox,
			"next_target": next_target
		})
	else:
		level_completed.emit(cleared_lv, score, next_lv, {
			"mode": "block",
			"next_colors": _active_organ_pool_count(next_lv),
			"next_toxins": next_tox,
			"next_target": next_target
		})
		advance_to_next_level()


func advance_to_next_level() -> void:
	if is_game_over:
		return
	awaiting_next_level = false
	_pending_level_clear = false
	_anim_queue.clear()
	speed_level += 1
	level_start_score = score
	level_target_score = score + _compute_level_delta(speed_level)
	clear_grid()
	_seed_stage_toxins(speed_level)
	next_organs = _roll_triplet()
	_spawn_next_piece()
	_play_sfx("level_transition")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func find_matches() -> Array[Vector2i]:
	var matched_map: Dictionary = {}
	for r in range(ROWS):
		for c in range(COLS):
			var cell := get_cell(Vector2i(c, r))
			if str(cell.get("kind", "")) != "organ":
				continue
			var org := str(cell.get("organ", ""))
			if org == "":
				continue
			for d in MATCH_DIRS:
				var prev_p := Vector2i(c, r) - d
				if is_in_bounds(prev_p):
					var prev_c := get_cell(prev_p)
					if str(prev_c.get("kind", "")) == "organ" and str(prev_c.get("organ", "")) == org:
						continue
				var run: Array[Vector2i] = [Vector2i(c, r)]
				var cur := Vector2i(c, r) + d
				while is_in_bounds(cur):
					var cc := get_cell(cur)
					if str(cc.get("kind", "")) == "organ" and str(cc.get("organ", "")) == org:
						run.append(cur)
						cur += d
					else:
						break
				if run.size() >= 3:
					for p in run:
						matched_map[p] = true
	var out: Array[Vector2i] = []
	for k in matched_map.keys():
		out.append(k)
	return out


func find_adjacent_toxins(matched_cells: Array[Vector2i]) -> Array[Vector2i]:
	var tox_map: Dictionary = {}
	for mp in matched_cells:
		for d in ORTHO_DIRS:
			var np := mp + d
			if is_in_bounds(np) and str(get_cell(np).get("kind", "")) == "toxin":
				tox_map[np] = true
	var out: Array[Vector2i] = []
	for k in tox_map.keys():
		out.append(k)
	return out


func apply_gravity() -> int:
	var moved_count := 0
	var start_rows: Array = []
	for r in range(ROWS):
		var sr_row: Array = []
		for _c in range(COLS):
			sr_row.append(float(r))
		start_rows.append(sr_row)

	for c in range(COLS):
		var write_r := ROWS - 1
		for read_r in range(ROWS - 1, -1, -1):
			var cell: Dictionary = grid[read_r][c]
			if str(cell.get("kind", "empty")) != "empty":
				if write_r != read_r:
					grid[write_r][c] = cell.duplicate()
					grid[read_r][c] = _empty_cell()
					start_rows[write_r][c] = float(read_r)
					moved_count += 1
				else:
					start_rows[write_r][c] = float(write_r)
				write_r -= 1

	if _recording_anim and moved_count > 0:
		_anim_queue.append({
			"phase": "fall",
			"elapsed": 0.0,
			"duration": _dur(FALL_DURATION),
			"grid": _clone_grid(),
			"start_rows": start_rows
		})
	return moved_count


func resolve_board_cascades() -> Dictionary:
	var cascades := 0
	var total_organs := 0
	var total_toxins := 0
	var score_gained := 0
	var mult_lab := _organ_mult()

	while true:
		var matched := find_matches()
		if matched.is_empty():
			break
		cascades += 1
		match_streak += 1
		max_cascade = maxi(max_cascade, cascades)
		var purified := find_adjacent_toxins(matched)
		var kd_chance := float(_perks.get("kidneys_detox_chance", 0.0))
		if matched.size() >= 4 and kd_chance > 0.0 and rng.randf() < kd_chance:
			for r_kd in range(ROWS - 1, -1, -1):
				var found_kd := false
				for c_kd in range(COLS):
					var kp := Vector2i(c_kd, r_kd)
					if str(get_cell(kp).get("kind", "")) == "toxin" and kp not in purified:
						purified.append(kp)
						found_kd = true
						break
				if found_kd:
					break

		_play_combo_scale(maxi(cascades, match_streak))
		if not is_fever_active():
			var gain := (0.25 + float(maxi(0, cascades - 1)) * 0.14 + float(purified.size()) * 0.12) * float(_perks.get("lungs_fever_gain_mult", 1.0))
			fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
			if fever_gauge >= 1.0 or cascades >= 3 or match_streak >= 4:
				_ignite_fever_mode()

		var fever_mult := 2.0 if is_fever_active() else 1.0
		var step_mult := 1.0 + float(cascades - 1) * 0.55
		var base_pts := matched.size() * 55 + maxi(0, matched.size() - 3) * 35
		var tox_pts := purified.size() * (180 + int(_perks.get("muscle_toxin_score_bonus", 0)))
		var step_score := int(round(float(base_pts + tox_pts) * step_mult * fever_mult * mult_lab))
		score += step_score
		score_gained += step_score
		total_organs += matched.size()
		total_toxins += purified.size()
		organs_cleared += matched.size()
		toxins_cleared += purified.size()

		if _recording_anim:
			var clear_dict: Dictionary = {}
			for mp in matched:
				clear_dict[mp] = "organ"
			for tp in purified:
				clear_dict[tp] = "toxin"
			var banner_str := ""
			var banner_col := Color(0.32, 0.98, 0.72)
			if cascades >= 2:
				banner_str = _loc_tr("BLOCK_BANNER_CASCADE", {"combo": cascades})
			elif not purified.is_empty():
				banner_str = _loc_tr("BLOCK_BANNER_DETOX", {"pts": tox_pts})
				banner_col = Color(0.36, 0.98, 0.56)

			_anim_queue.append({
				"phase": "shatter",
				"elapsed": 0.0,
				"duration": _dur(SHATTER_DURATION),
				"burst_fired": false,
				"grid": _clone_grid(),
				"clear_dict": clear_dict,
				"score_pts": step_score,
				"banner": banner_str,
				"banner_col": banner_col,
				"cascades": cascades,
				"has_toxins": not purified.is_empty()
			})
		else:
			_play_sfx("gem_shatter", minf(1.38, 1.0 + float(cascades - 1) * 0.10))
			if matched.size() >= 4 or cascades >= 2:
				_play_sfx("match_large", minf(1.45, 1.0 + float(cascades - 1) * 0.12))

			if is_instance_valid(_vfx):
				var sum_pos := Vector2.ZERO
				for mp in matched:
					var org_k := str(get_cell(mp).get("organ", "heart"))
					var cp := _cell_center(mp)
					sum_pos += cp
					_vfx.spawn_tile_burst(cp, org_k, cell_px, matched.size() >= 4)
				for tp in purified:
					var tcp := _cell_center(tp)
					_vfx.spawn_explosion_splash(tcp, Color(0.28, 0.96, 0.58), cell_px, 0.9)
				var center_p := sum_pos / float(maxi(1, matched.size()))
				_vfx.spawn_floating_text(center_p, "+%d" % step_score, Color(1.0, 0.94, 0.36), _fs(38))

		var cap_org := str(_perks.get("captain_organ", "heart"))
		var has_cap_b := false
		for mp_c in matched:
			if str(get_cell(mp_c).get("organ", "")) == cap_org:
				has_cap_b = true
				break
		captain_charge = clampf(captain_charge + (0.24 + float(cascades - 1) * 0.12) * (1.5 if has_cap_b else 1.0), 0.0, 1.0)

		for mp in matched:
			set_empty_cell(mp)
		for tp in purified:
			set_empty_cell(tp)

		apply_gravity()

	if cascades == 0:
		match_streak = 0
	else:
		if cascades >= 2 or total_organs >= 4:
			bonus_coins_collected += 14
			bonus_coins_spawned.emit(14, _board_center())
			if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
				_vfx.spawn_hype_callout(_board_center() - Vector2(0, 60), clampi(maxi(cascades, total_organs - 2), 1, 5), "×%d" % maxi(cascades, match_streak))
		if total_organs > 0 and not _recording_anim:
			_haptic(26 if cascades >= 2 else 15)

	return {
		"cascades": cascades,
		"total_cleared": total_organs,
		"toxins_cleared": total_toxins,
		"score_gained": score_gained
	}


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and _anim_queue.is_empty() and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0
	cancel_active_gesture()

	var cleared_tox := 0
	var cleared_cells := 0
	# 1. Vaporize ALL Toxin blocks across the entire 6x12 board!
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if str(get_cell(p).get("kind", "empty")) == "toxin":
				set_empty_cell(p)
				cleared_tox += 1
				cleared_cells += 1
	# 2. Vaporize the bottom-most 2 rows with Golden Detox Cross-Lasers!
	for r in [ROWS - 2, ROWS - 1]:
		for c in range(COLS):
			var p := Vector2i(c, r)
			if str(get_cell(p).get("kind", "empty")) != "empty":
				set_empty_cell(p)
				cleared_cells += 1
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_electric_arc(_cell_center(Vector2i(0, r)), _cell_center(Vector2i(COLS - 1, r)), Color(1.0, 0.92, 0.34))

	apply_gravity()
	toxins_cleared += cleared_tox
	organs_cleared += maxi(0, cleared_cells - cleared_tox)
	var ult_pts := int(round(float(300 + cleared_cells * 38 + cleared_tox * 140) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += ult_pts
	bonus_coins_collected += 16
	bonus_coins_spawned.emit(16, _board_center())

	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_cross_beam(_cell_center(Vector2i(COLS / 2, ROWS - 2)), Rect2(board_origin, board_pixel_size), Color(1.0, 0.90, 0.28))
		_vfx.spawn_hype_callout(_board_center(), 4)

	if score >= level_target_score and not is_game_over:
		_trigger_level_complete()

	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"cast": true,
		"cells_cleared": cleared_cells,
		"toxins_cleared": cleared_tox,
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
			Vector2(_board_center().x, board_origin.y + float(cell_px) * 2.0),
			_loc_tr("FEVER_BANNER_START"),
			Color(1.0, 0.88, 0.24)
		)
		_vfx.spawn_screen_flash(Rect2(board_origin, board_pixel_size), Color(1.0, 0.90, 0.32), 0.26)


func _fire_block_shatter_effects(step: Dictionary) -> void:
	var cdict: Dictionary = step.get("clear_dict", {})
	var snap_g: Array = step.get("grid", [])
	var casc := int(step.get("cascades", 1))
	_play_sfx("gem_shatter", minf(1.38, 1.0 + float(casc - 1) * 0.10))
	if cdict.size() >= 4 or casc >= 2:
		_play_sfx("match_large", minf(1.45, 1.0 + float(casc - 1) * 0.12))
	if bool(step.get("has_toxins", false)):
		_play_sfx("shield_block", 1.08)
	_haptic(26 if casc >= 2 else 16)

	if not is_instance_valid(_vfx):
		return
	var sum_pos := Vector2.ZERO
	var count_n := 0
	for k in cdict.keys():
		var p: Vector2i = k
		var cc := _cell_center(p)
		sum_pos += cc
		count_n += 1
		if str(cdict[p]) == "toxin":
			_vfx.spawn_explosion_splash(cc, Color(0.28, 0.98, 0.58), cell_px, 0.95)
		else:
			var ok := "heart"
			if snap_g.size() == ROWS:
				ok = str((snap_g[p.y][p.x] as Dictionary).get("organ", "heart"))
			_vfx.spawn_tile_burst(cc, ok if ok != "" else "heart", cell_px, cdict.size() >= 4)

	var pts := int(step.get("score_pts", 0))
	if pts > 0 and count_n > 0:
		_vfx.spawn_floating_text(sum_pos / float(count_n), "+%d" % pts, Color(1.0, 0.94, 0.36), _fs(40))
	var bstr := str(step.get("banner", ""))
	if bstr != "":
		_vfx.spawn_combo_banner(_board_center(), bstr, step.get("banner_col", Color(0.32, 0.98, 0.72)))
	if casc >= 2:
		apply_visual_shake(5.5)


func _spawn_random_toxin() -> bool:
	var cols_avail: Array[int] = []
	for c in range(COLS):
		if is_cell_empty(Vector2i(c, 0)) and is_cell_empty(Vector2i(c, 1)) and is_cell_empty(Vector2i(c, 2)) and is_cell_empty(Vector2i(c, 3)):
			cols_avail.append(c)
	if cols_avail.is_empty():
		return false
	var chosen_c: int = cols_avail[rng.randi_range(0, cols_avail.size() - 1)]
	var t_sprite: String = TOXIN_SPRITES[rng.randi_range(0, TOXIN_SPRITES.size() - 1)]
	set_toxin_cell(Vector2i(chosen_c, 0), t_sprite)
	return true


func _get_fall_interval() -> float:
	var base := maxf(0.22, 0.88 - float(speed_level - 1) * 0.075)
	if difficulty == "easy":
		return base * 1.22
	if difficulty == "hard":
		return maxf(0.18, base * 0.85)
	return base


func advance_animations(delta: float) -> void:
	_anim_time += delta
	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
		if fever_timer <= 0.0:
			_set_fever_audio(false)
	if _cycle_anim_t > 0.0:
		_cycle_anim_t = maxf(0.0, _cycle_anim_t - delta)
	if _land_squash_t > 0.0:
		_land_squash_t = maxf(0.0, _land_squash_t - delta)

	if not _anim_queue.is_empty():
		var step: Dictionary = _anim_queue[0]
		step["elapsed"] = float(step.get("elapsed", 0.0)) + delta
		var dur := maxf(0.01, float(step.get("duration", 0.20)))
		var t := clampf(float(step["elapsed"]) / dur, 0.0, 1.0)
		if str(step.get("phase", "")) == "shatter" and not bool(step.get("burst_fired", false)) and t >= 0.35:
			step["burst_fired"] = true
			_fire_block_shatter_effects(step)
		if float(step["elapsed"]) >= dur:
			_anim_queue.pop_front()
			if _anim_queue.is_empty() and _pending_level_clear and not is_game_over:
				_trigger_level_complete()
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return

	# Smooth continuous horizontal & vertical sub-pixel interpolation for active piece!
	_vis_col_f = lerpf(_vis_col_f, float(piece_col), clampf(1.0 - exp(-22.0 * delta), 0.0, 1.0))

	if is_game_over or is_paused or awaiting_next_level or not active_piece:
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return

	_fall_accum += delta
	var interval := _get_fall_interval()
	var can_glide_down := (piece_row + 1 < ROWS and is_cell_empty(Vector2i(piece_col, piece_row + 1)))
	if can_glide_down:
		var target_vis_r := float(piece_row) + clampf(_fall_accum / maxf(0.05, interval), 0.0, 0.98)
		_vis_row_f = lerpf(_vis_row_f, target_vis_r, clampf(1.0 - exp(-26.0 * delta), 0.0, 1.0))
	else:
		_vis_row_f = lerpf(_vis_row_f, float(piece_row), clampf(1.0 - exp(-24.0 * delta), 0.0, 1.0))

	if _fall_accum >= interval:
		_fall_accum -= interval
		step_down()
	elif is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused or (not is_visible_in_tree() and not force_animate_in_tests):
		return
	advance_animations(delta)


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	_pending_level_clear = false
	_anim_queue.clear()
	_fall_accum = 0.0
	# Clear top 4 rows and bottom 4 rows, then compact gravity so player gets spacious breathing room!
	for r in range(ROWS):
		if r < 4 or r >= ROWS - 4:
			for c in range(COLS):
				set_empty_cell(Vector2i(c, r))
	apply_gravity()
	_spawn_next_piece()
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
	_pending_level_clear = false
	active_piece = false
	fever_timer = 0.0
	_set_fever_audio(false)
	_play_sfx("defeat")
	_haptic(45)
	game_over.emit(score, speed_level, reason_key, {
		"organs_cleared": organs_cleared,
		"toxins_cleared": toxins_cleared,
		"max_cascade": max_cascade,
		"fever_triggers": fever_triggers
	})


func _emit_hud() -> void:
	var sub := _loc_tr("BLOCK_LEVEL_STATUS", {
		"level": speed_level,
		"score": score,
		"target": level_target_score,
		"toxins": count_toxins()
	})
	var span := maxi(1, level_target_score - level_start_score)
	var prog := clampf(float(score - level_start_score) / float(span), 0.0, 1.0)
	hud_updated.emit(score, speed_level, sub, prog)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_game_over or is_paused or is_animating():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				move_horizontal(-1)
			KEY_RIGHT, KEY_D:
				move_horizontal(1)
			KEY_UP, KEY_W:
				cycle_piece()
			KEY_DOWN, KEY_S:
				step_down()
			KEY_SPACE, KEY_ENTER:
				hard_drop()


func _begin_touch(pos: Vector2, tid: int) -> void:
	_touch_active = true
	_touch_idx = tid
	_touch_start_pos = pos
	_touch_last_col_x = pos.x
	_touch_start_msec = Time.get_ticks_msec()
	_touch_moved_horiz = false


func _move_touch(pos: Vector2) -> void:
	if not _touch_active:
		return
	var step_px := maxf(34.0, float(cell_px) * 0.78)
	var dx: float = pos.x - _touch_last_col_x
	if absf(dx) >= step_px:
		var steps := int(dx / step_px)
		for _i in range(absi(steps)):
			move_horizontal(1 if steps > 0 else -1)
		_touch_last_col_x += float(steps) * step_px
		_touch_moved_horiz = true


func _end_touch(pos: Vector2) -> void:
	if not _touch_active:
		_touch_idx = -1
		return
	var dt := Time.get_ticks_msec() - _touch_start_msec
	var delta_v: Vector2 = pos - _touch_start_pos
	_touch_active = false
	_touch_idx = -1
	if is_game_over or is_paused or not active_piece or is_animating():
		return
	if delta_v.y > float(cell_px) * 1.15 and absf(delta_v.y) > absf(delta_v.x) * 1.3 and dt < 480:
		hard_drop()
	elif not _touch_moved_horiz and delta_v.length() < 44.0 and dt < 650:
		cycle_piece()


var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _touch_idx >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func cancel_active_gesture() -> void:
	_touch_active = false
	_touch_idx = -1


func reset_touch_guard_for_test() -> void:
	_last_touch_ms = -10000
	cancel_active_gesture()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_active_gesture()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_active_gesture()


func _input(event: InputEvent) -> void:
	if _touch_idx == -1 or not is_visible_in_tree() or not is_instance_valid(_board_canvas):
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _touch_idx:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * st.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_last_touch_ms = Time.get_ticks_msec()
				_end_touch(local_pt)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _touch_idx == -99:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * mb.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_end_touch(local_pt)


func _on_canvas_gui_input(event: InputEvent) -> void:
	# Always process releases first so piece-lock or pop animations never trap _touch_idx!
	if event is InputEventScreenTouch:
		var st_rel := event as InputEventScreenTouch
		if not st_rel.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if st_rel.index == _touch_idx:
				_end_touch(st_rel.position)
			return
	elif event is InputEventMouseButton:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT and not mb_rel.pressed:
			if not _is_recent_touch() and _touch_idx == -99:
				_end_touch(mb_rel.position)
			return

	if is_game_over or is_paused or not active_piece or is_animating():
		return

	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _touch_idx != -1:
				cancel_active_gesture()
			_begin_touch(st.position, st.index)
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if _touch_active and sd.index == _touch_idx:
			_move_touch(sd.position)
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _touch_idx != -1:
				cancel_active_gesture()
			_begin_touch(event.position, -99)
	elif not _is_recent_touch() and event is InputEventMouseMotion and _touch_active and _touch_idx == -99:
		_move_touch(event.position)


func _on_resized() -> void:
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	if not is_instance_valid(_board_canvas):
		return
	var avail := _board_canvas.size
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(1010.0, 1460.0)
	var fever_strip_h := 56.0
	var next_panel_w := 164.0
	var side_panel_reserve := next_panel_w + 14.0
	var usable_w := maxf(180.0, avail.x - side_panel_reserve - 10.0)
	var usable_h := maxf(320.0, avail.y - 14.0 - fever_strip_h)
	cell_px = maxi(28, int(floor(minf(usable_w / float(COLS), usable_h / float(ROWS)))))
	board_pixel_size = Vector2(float(cell_px * COLS), float(cell_px * ROWS))
	var total_w := board_pixel_size.x + 14.0 + next_panel_w
	var total_block_h := fever_strip_h + board_pixel_size.y
	var start_x := maxf(6.0, floor((avail.x - total_w) * 0.5))
	var start_y := maxf(6.0, floor((avail.y - total_block_h) * 0.5))
	board_origin = Vector2(start_x, start_y + fever_strip_h)
	_fever_bar_rect = Rect2(
		Vector2(start_x - 4.0, start_y + 2.0),
		Vector2(total_w + 8.0, 46.0)
	)
	var next_h := float(cell_px * 3) + 90.0
	_next_box_rect = Rect2(
		Vector2(board_origin.x + board_pixel_size.x + 14.0, board_origin.y),
		Vector2(next_panel_w, next_h)
	)


func _cell_top_left(pos: Vector2i) -> Vector2:
	return board_origin + Vector2(float(pos.x * cell_px), float(pos.y * cell_px))


func _cell_center(pos: Vector2i) -> Vector2:
	return _cell_top_left(pos) + Vector2(float(cell_px) * 0.5, float(cell_px) * 0.5)


func _board_center() -> Vector2:
	return board_origin + board_pixel_size * 0.5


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
		_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), left_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, 5, Color(0.02, 0.10, 0.12, 0.92))
		_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), left_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, Color(0.92, 1.0, 0.96))


func _draw_shatter_shockwave(center: Vector2, tint: Color, p: float) -> void:
	var prog := clampf(p, 0.0, 1.0)
	var fade := 1.0 - prog
	var r1 := float(cell_px) * lerpf(0.24, 0.74, sqrt(prog))
	var r2 := float(cell_px) * lerpf(0.12, 0.50, prog)
	_board_canvas.draw_circle(center, r2, Color(1.0, 0.98, 0.84, 0.36 * fade * fade))
	_board_canvas.draw_arc(center, r1, 0.0, TAU, 26, Color(tint.r, tint.g, tint.b, 0.95 * fade), 5.5 * fade + 1.5)
	_board_canvas.draw_arc(center, r2, 0.0, TAU, 22, Color(1.0, 1.0, 0.88, 0.88 * fade), 3.8 * fade + 1.0)
	for i in range(8):
		var ang := float(i) * (TAU / 8.0) + prog * 0.7
		var dp := center + Vector2(cos(ang), sin(ang)) * float(cell_px) * lerpf(0.16, 0.66, sin(prog * PI * 0.5))
		_board_canvas.draw_circle(dp, maxf(2.5, float(cell_px) * 0.072 * fade), Color(tint.r, tint.g, tint.b, 0.94 * fade))


func _draw_sprite_at_center(center: Vector2, sprite_key: String, scale_v: Vector2, alpha: float, use_happy: bool, flash: float = 0.0) -> void:
	var lookup := (sprite_key + "_happy") if (use_happy and _textures.has(sprite_key + "_happy")) else sprite_key
	var tex: Texture2D = _textures.get(lookup, _textures.get(sprite_key, null))
	if tex == null:
		return
	var sz := Vector2(float(cell_px) * 0.92 * scale_v.x, float(cell_px) * 0.92 * scale_v.y)
	var rect := Rect2(center - sz * 0.5, sz)
	var mod := Color(1.0 + flash * 0.60, 1.0 + flash * 0.56, 1.0 + flash * 0.42, alpha)
	_board_canvas.draw_texture_rect(tex, rect, false, mod)


func _draw_grid_snapshot_cell(center: Vector2, cell: Dictionary, scale_v: Vector2, alpha: float, happy: bool = false, flash: float = 0.0) -> void:
	var kind := str(cell.get("kind", "empty"))
	if kind == "organ":
		_draw_sprite_at_center(center, str(cell.get("organ", "heart")), scale_v, alpha, happy, flash)
	elif kind == "toxin":
		var t_sz := Vector2(float(cell_px - 6) * scale_v.x, float(cell_px - 6) * scale_v.y)
		var warn_pulse := 0.28 + 0.12 * sin(_anim_time * 5.5)
		_board_canvas.draw_rect(Rect2(center - t_sz * 0.5, t_sz), Color(0.90, 0.18, 0.16, warn_pulse * alpha), true)
		_board_canvas.draw_rect(Rect2(center - t_sz * 0.5, t_sz), Color(1.0, 0.46, 0.34, 0.72 * alpha), false, 3.0)
		_draw_sprite_at_center(center, str(cell.get("toxin_type", "overload")), scale_v, alpha, false, flash)


func _draw_board_canvas() -> void:
	if board_pixel_size.x <= 0.0:
		_recompute_geometry()
	_board_canvas.draw_set_transform(_shake_offset, 0.0, Vector2.ONE)

	_draw_fever_strip()

	var tray_rect := Rect2(board_origin - Vector2(12, 12), board_pixel_size + Vector2(24, 24))
	if is_fever_active():
		var pulse_a := 0.38 + 0.22 * sin(_anim_time * 7.5)
		var aura_sb := _make_panel_box(Color(1.0, 0.82, 0.20, 0.14), 34, Color(1.0, 0.90, 0.30, pulse_a), 7, 0, 0)
		_board_canvas.draw_style_box(aura_sb, tray_rect.grow(6.0))

	var border_col := Color(1.0, 0.92, 0.34, 0.98) if is_fever_active() else Color(0.98, 0.86, 0.48, 0.95)
	var tray_sb := _make_panel_box(Color(0.05, 0.22, 0.25, 0.78), 28, border_col, 4, 0, 0)
	tray_sb.border_width_bottom = 10
	tray_sb.shadow_size = 18
	tray_sb.shadow_color = Color(0.01, 0.06, 0.08, 0.40)
	tray_sb.shadow_offset = Vector2(0, 7)
	_board_canvas.draw_style_box(tray_sb, tray_rect)

	# 3D Frosted Glass Cell Background
	for r in range(ROWS):
		for c in range(COLS):
			var crect := Rect2(_cell_top_left(Vector2i(c, r)) + Vector2(2.5, 2.5), Vector2(cell_px - 5.0, cell_px - 5.0))
			var is_even := ((c + r) % 2) == 0
			var sb_cell := _sb_cell_even if is_even else _sb_cell_odd
			if sb_cell != null:
				_board_canvas.draw_style_box(sb_cell, crect)
			var sheen := Rect2(crect.position + Vector2(3.0, 2.5), Vector2(crect.size.x - 6.0, crect.size.y * 0.32))
			_board_canvas.draw_rect(sheen, Color(1.0, 1.0, 1.0, 0.10 if is_even else 0.15), true)

	# NEXT Triplet Preview Capsule on the right (XL Presbyopia-Friendly Header!)
	var next_sb := _make_panel_box(Color(0.05, 0.23, 0.26, 0.88), 24, Color(0.98, 0.84, 0.44, 0.94), 4, 0, 0)
	next_sb.border_width_bottom = 8
	_board_canvas.draw_style_box(next_sb, _next_box_rect)
	var next_font_px := _fs(26)
	_board_canvas.draw_string_outline(
		_font_bold,
		Vector2(_next_box_rect.position.x, _next_box_rect.position.y + 42.0),
		_loc_tr("BLOCK_NEXT"),
		HORIZONTAL_ALIGNMENT_CENTER,
		_next_box_rect.size.x,
		next_font_px,
		5,
		Color(0.02, 0.10, 0.12, 0.85)
	)
	_board_canvas.draw_string(
		_font_bold,
		Vector2(_next_box_rect.position.x, _next_box_rect.position.y + 42.0),
		_loc_tr("BLOCK_NEXT"),
		HORIZONTAL_ALIGNMENT_CENTER,
		_next_box_rect.size.x,
		next_font_px,
		Color(1.0, 0.95, 0.68)
	)
	var preview_sz := minf(122.0, float(cell_px) * 0.94)
	var rm_blk := _is_reduce_motion()
	for ni in range(mini(3, next_organs.size())):
		var tex: Texture2D = _textures.get(next_organs[ni] + "_happy", _textures.get(next_organs[ni], null))
		if tex != null:
			var nx := _next_box_rect.position.x + (_next_box_rect.size.x - preview_sz) * 0.5
			var nbob := (sin(_anim_time * 4.8 + float(ni) * 0.85) * 2.5) if not rm_blk else 0.0
			var ny := _next_box_rect.position.y + 56.0 + float(ni) * (preview_sz + 8.0) + nbob
			_board_canvas.draw_texture_rect(tex, Rect2(Vector2(nx, ny), Vector2(preview_sz, preview_sz)), false)

	# Active Choreography Keyframe Rendering (HARD_DROP -> SHATTER -> FALL)
	if not _anim_queue.is_empty():
		var step: Dictionary = _anim_queue[0]
		var dur := maxf(0.01, float(step.get("duration", 0.20)))
		var t := clampf(float(step.get("elapsed", 0.0)) / dur, 0.0, 1.0)
		var phase := str(step.get("phase", ""))

		if phase == "hard_drop":
			var snap_hd: Array = step["grid"]
			for r in range(ROWS):
				for c in range(COLS):
					_draw_grid_snapshot_cell(_cell_center(Vector2i(c, r)), snap_hd[r][c], Vector2.ONE, 1.0)

			var hcol := int(step["col"])
			var sr := float(step["start_row"])
			var er := float(step["end_row"])
			var cur_r := lerpf(sr, er, minf(1.0, t / 0.72))
			var sq := Vector2(0.92, 1.10) if t < 0.72 else Vector2(1.0 + 0.14 * sin(((t - 0.72) / 0.28) * PI), 1.0 - 0.14 * sin(((t - 0.72) / 0.28) * PI))

			# Glowing vertical speed-streak ribbon!
			var x_center := board_origin.x + (float(hcol) + 0.5) * float(cell_px)
			var y_top := board_origin.y + maxf(0.0, sr - 2.0) * float(cell_px)
			var y_bot := board_origin.y + (cur_r + 1.0) * float(cell_px)
			if y_bot > y_top:
				var ribbon_rect := Rect2(Vector2(x_center - float(cell_px) * 0.36, y_top), Vector2(float(cell_px) * 0.72, y_bot - y_top))
				_board_canvas.draw_rect(ribbon_rect, Color(0.42, 1.0, 0.84, 0.34 * (1.0 - t)), true)

			var h_orgs: Array = step["organs"]
			for idx_h in range(mini(3, h_orgs.size())):
				var rr := cur_r - float(2 - idx_h)
				if rr >= -0.4 and rr < float(ROWS):
					var hc := board_origin + Vector2((float(hcol) + 0.5) * float(cell_px), (rr + 0.5) * float(cell_px))
					_draw_sprite_at_center(hc, str(h_orgs[idx_h]), sq, 1.0, true, 0.25)
			return

		elif phase == "shatter":
			var snap_s: Array = step["grid"]
			var cdict: Dictionary = step["clear_dict"]
			for r in range(ROWS):
				for c in range(COLS):
					var p := Vector2i(c, r)
					if cdict.has(p):
						continue
					_draw_grid_snapshot_cell(_cell_center(p), snap_s[r][c], Vector2.ONE, 1.0)

			for k in cdict.keys():
				var cp: Vector2i = k
				var cc := _cell_center(cp)
				var scell: Dictionary = snap_s[cp.y][cp.x]
				var is_tox := str(cdict[cp]) == "toxin"
				var tint: Color = Color(0.32, 1.0, 0.64) if is_tox else ORGAN_TINTS.get(str(scell.get("organ", "heart")), Color(1.0, 0.90, 0.40))
				if t < 0.36:
					var st := t / 0.36
					var sc := lerpf(1.0, 1.30, st * (2.0 - st))
					_draw_grid_snapshot_cell(cc, scell, Vector2(sc, sc), 1.0, true, st)
				else:
					var bt := (t - 0.36) / 0.64
					var shrink := lerpf(1.30, 0.0, bt * bt)
					var fa := clampf(1.0 - bt * 1.15, 0.0, 1.0)
					if fa > 0.02:
						_draw_grid_snapshot_cell(cc, scell, Vector2(shrink, shrink), fa, true, 1.0 - bt)
					_draw_shatter_shockwave(cc, tint, bt)
			return

		elif phase == "fall":
			var snap_f: Array = step["grid"]
			var srows: Array = step["start_rows"]
			for r in range(ROWS):
				for c in range(COLS):
					var fcell: Dictionary = snap_f[r][c]
					if str(fcell.get("kind", "empty")) == "empty":
						continue
					var sr_f := float(srows[r][c])
					var fell := absf(float(r) - sr_f) > 0.01
					var cur_rf := float(r)
					var sc_f := Vector2.ONE
					if fell:
						if t < 0.76:
							var ft := t / 0.76
							cur_rf = lerpf(sr_f, float(r), 1.0 - pow(1.0 - ft, 2.2))
							sc_f = Vector2(0.95, 1.06)
						else:
							var lt := (t - 0.76) / 0.24
							var sq_l := sin(lt * PI) * 0.12
							sc_f = Vector2(1.0 + sq_l, 1.0 - sq_l)
					var fc := board_origin + Vector2((float(c) + 0.5) * float(cell_px), (cur_rf + 0.5) * float(cell_px))
					_draw_grid_snapshot_cell(fc, fcell, sc_f, 1.0)
			return

	# Normal Settled Blocks (Energetic 60 FPS staggered bounce & squash-stretch!)
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var cell := get_cell(p)
			if str(cell.get("kind", "empty")) == "empty":
				continue
			var cc := _cell_center(p)
			var sc_idle := Vector2.ONE
			if not rm_blk:
				if str(cell.get("kind", "")) == "organ":
					var ph := _anim_time * 4.5 + float(c) * 0.65 + float(r) * 0.45
					cc.y += sin(ph) * 2.4
					var sq_i := sin(ph) * 0.025
					sc_idle = Vector2(1.0 - sq_i, 1.0 + sq_i)
				else:
					cc.x += sin(_anim_time * 9.5 + float(c + r)) * 1.4
			_draw_grid_snapshot_cell(cc, cell, sc_idle, 1.0)

	# Ghost Piece & Smooth Sub-Pixel Active Falling 3-Organ Stack!
	if active_piece and not is_game_over:
		var ghost_r := get_ghost_row(piece_col)
		if ghost_r > piece_row:
			for idx_g in range(3):
				var gr := ghost_r - (2 - idx_g)
				if gr >= 0 and gr < ROWS:
					var gcenter := board_origin + Vector2((_vis_col_f + 0.5) * float(cell_px), (float(gr) + 0.5) * float(cell_px))
					var grect := Rect2(gcenter - Vector2(cell_px * 0.44, cell_px * 0.44), Vector2(cell_px * 0.88, cell_px * 0.88))
					_board_canvas.draw_rect(grect, Color(0.45, 1.0, 0.84, 0.16), true)
					_board_canvas.draw_rect(grect, Color(0.66, 1.0, 0.90, 0.68), false, 3.5)
					_draw_sprite_at_center(gcenter, piece_organs[idx_g], Vector2.ONE * 0.92, 0.34, false)

		var pulse_glow := 0.58 + 0.25 * sin(_anim_time * 6.8)
		var cycle_frac := 0.0
		if _cycle_anim_t > 0.0:
			var cdur := CYCLE_DURATION * (0.6 if rm_blk else 1.0)
			cycle_frac = clampf(_cycle_anim_t / maxf(0.01, cdur), 0.0, 1.0)

		for idx_p in range(3):
			# Smooth vertical slot-carousel offset during Putar (cycle_piece)!
			var slot_offset := 0.0
			if cycle_frac > 0.0:
				slot_offset = (-1.0 if idx_p > 0 else 2.0) * cycle_frac * 0.42
			var pr_f := _vis_row_f - float(2 - idx_p) + slot_offset
			if pr_f >= -0.55 and pr_f < float(ROWS):
				var pcenter := board_origin + Vector2((_vis_col_f + 0.5) * float(cell_px), (pr_f + 0.5) * float(cell_px))
				var prect := Rect2(pcenter - Vector2(cell_px * 0.46, cell_px * 0.46), Vector2(cell_px * 0.92, cell_px * 0.92))
				var vis_a := clampf((pcenter.y - (board_origin.y - float(cell_px) * 0.35)) / (float(cell_px) * 0.45), 0.0, 1.0)
				_board_canvas.draw_rect(prect, Color(1.0, 0.94, 0.56, pulse_glow * vis_a), false, 4.0)
				var cycle_sc := 1.0 + 0.10 * sin((1.0 - cycle_frac) * PI) if cycle_frac > 0.0 else (1.0 + 0.025 * sin(_anim_time * 6.5 + float(idx_p)) if not rm_blk else 1.0)
				_draw_sprite_at_center(pcenter, piece_organs[idx_p], Vector2(cycle_sc, cycle_sc), vis_a, true)
