class_name NadiFitGame
extends Control
## Nadi Fit (8x8 Spatial Block-Fit Organ Sanctuary Mode — v3.4.0 XL Edition):
## Tap any block in the bottom tray to rotate 90°, drag with lifted thumb-offset onto the 8x8 3D glass grid,
## clear full rows & columns simultaneously (Cross-Pulse!), purify Villain toxins, trigger 3x3 Salad/Fruit blooms,
## and ignite 8-second Zona Harmoni (Fever x2 Score + Do-Re-Mi scale).

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const COLS: int = 8
const ROWS: int = 8
const SHATTER_DURATION: float = 0.24
const FEVER_DURATION_SEC: float = 8.0
const ORGANS: Array[String] = ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]
const TOXIN_SPRITES: Array[String] = ["overload", "overload_soda", "overload_snack", "overload_smoke"]

const SHAPES: Array = [
	[Vector2i(0, 0)],
	[Vector2i(0, 0), Vector2i(1, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)],
	[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]
]

const ORGAN_TINTS := {
	"heart": Color(1.0, 0.36, 0.50),
	"brain": Color(0.78, 0.52, 1.0),
	"lungs": Color(0.32, 0.90, 0.98),
	"kidneys": Color(1.0, 0.70, 0.28),
	"stomach": Color(1.0, 0.58, 0.30),
	"liver": Color(1.0, 0.86, 0.24),
	"muscle": Color(0.96, 0.34, 0.68),
	"care": Color(0.30, 0.96, 0.54),
	"bloom": Color(0.98, 0.84, 0.28),
	"capsule": Color(1.0, 0.90, 0.22)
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
	"care": "res://assets/sprites/tiles/special_care.png",
	"bloom": "res://assets/sprites/tiles/special_bloom.png",
	"capsule": "res://assets/sprites/tiles/special_golden_capsule.png",
	"overload": "res://assets/sprites/tiles/special_overload.png",
	"overload_soda": "res://assets/sprites/tiles/special_overload_soda.png",
	"overload_snack": "res://assets/sprites/tiles/special_overload_snack.png",
	"overload_smoke": "res://assets/sprites/tiles/special_overload_smoke.png"
}

# v4.2.0 difficulty curve
const LINES_GOAL_MAX: int = 12
const TOXIN_CAP: int = 10
const ULT_CHARGE_PER_LINE: float = 0.16
const ULT_BONUS_LINES: int = 1
const KEEP_BOARD_FROM_WAVE: int = 3
const TOXIN_DRIP_FROM_WAVE: int = 3
const TOXIN_DRIP_EVERY_PLACEMENTS: int = 4

var grid: Array = []
var tray_pieces: Array = [{}, {}, {}]
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var lines_cleared: int = 0
var stage_lines_cleared: int = 0
var stage_target_lines: int = 4
var level_start_score: int = 0
var level_target_score: int = 1150
var pieces_placed: int = 0
var toxins_cleared: int = 0
var _placements_since_toxin: int = 0
var healthy_triggered: int = 0
var combo_streak: int = 0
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

var _shattering_cells: Array[Dictionary] = []
var _anim_time: float = 0.0

# Geometry
var cell_px: int = 112
var board_origin: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO
var _fever_bar_rect: Rect2 = Rect2()
var _tray_rect: Rect2 = Rect2()
var _slot_rects: Array[Rect2] = [Rect2(), Rect2(), Rect2()]
var _sb_cell_even: StyleBoxFlat
var _sb_cell_odd: StyleBoxFlat

# Drag & tap-to-rotate state
var _drag_slot: int = -1
var _drag_touch_id: int = -1
var _drag_start_px: Vector2 = Vector2.ZERO
var _drag_cur_px: Vector2 = Vector2.ZERO
var _drag_moved: bool = false
var _hover_anchor: Vector2i = Vector2i(-1, -1)
var _hover_valid: bool = false
var _seen_touch_input: bool = false

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_rotate_all: Button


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


func _init_cell_styles() -> void:
	_sb_cell_even = StyleBoxFlat.new()
	_sb_cell_even.bg_color = Color(0.08, 0.23, 0.27, 0.50)
	_sb_cell_even.border_color = Color(0.84, 0.98, 0.96, 0.36)
	_sb_cell_even.border_width_left = 2
	_sb_cell_even.border_width_top = 2
	_sb_cell_even.border_width_right = 2
	_sb_cell_even.border_width_bottom = 4
	_sb_cell_even.set_corner_radius_all(12)

	_sb_cell_odd = StyleBoxFlat.new()
	_sb_cell_odd.bg_color = Color(0.92, 0.99, 0.97, 0.32)
	_sb_cell_odd.border_color = Color(1.0, 1.0, 1.0, 0.42)
	_sb_cell_odd.border_width_left = 2
	_sb_cell_odd.border_width_top = 2
	_sb_cell_odd.border_width_right = 2
	_sb_cell_odd.border_width_bottom = 4
	_sb_cell_odd.set_corner_radius_all(12)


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
	_board_canvas.name = "FitBoardCanvas"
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

	_btn_rotate_all = Button.new()
	_btn_rotate_all.custom_minimum_size = Vector2(0, 88)
	_btn_rotate_all.pressed.connect(func(): rotate_all_tray_pieces())
	ctrl_vb.add_child(_btn_rotate_all)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(28))
	if is_instance_valid(_btn_rotate_all):
		_style_ctrl_btn(_btn_rotate_all, Color(0.10, 0.56, 0.52), _fs(34))


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("FIT_TIP")
	if is_instance_valid(_btn_rotate_all):
		_btn_rotate_all.text = _loc_tr("FIT_BTN_ROTATE")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


func _stage_lines_goal(w: int) -> int:
	var base_l := 3 if difficulty == "easy" else 4
	return clampi(base_l + (w - 1), 3, LINES_GOAL_MAX)


func _stage_score_delta(w: int) -> int:
	var base := 1100 if w <= 1 else (1200 + (w - 1) * 400)
	# v4.2.0: effort x player score multiplier (difficulty + organ upgrades) so targets cannot be out-scaled
	var mult := OrganPerks.get_target_scale(_perks) if not _perks.is_empty() else OrganPerks.get_difficulty_effort_multiplier(difficulty)
	return maxi(750, int(round(float(base) * mult)))


func _stage_toxin_count(w: int) -> int:
	var init_t := 1 if difficulty == "easy" else (2 if difficulty == "medium" else 3)
	return clampi(init_t + (w - 1), 1, TOXIN_CAP)


## True when filling `p` would complete its row or column (a free line for the player).
func _would_complete_line(p: Vector2i) -> bool:
	var row_full := true
	for c in range(COLS):
		if c != p.x and str(grid[p.y][c].get("kind", "empty")) == "empty":
			row_full = false
			break
	if row_full:
		return true
	for r in range(ROWS):
		if r != p.y and str(grid[r][p.x].get("kind", "empty")) == "empty":
			return false
	return true


func _is_safe_toxin_spot(p: Vector2i) -> bool:
	return is_in_bounds(p) and str(grid[p.y][p.x].get("kind", "empty")) == "empty" and not _would_complete_line(p)


func _seed_stage_obstacles(w: int) -> void:
	# v4.2.0: seeds only onto empty cells (board may be kept between waves), never completes a line,
	# and never pushes the board above TOXIN_CAP toxins.
	var tox_n := mini(_stage_toxin_count(w), maxi(0, TOXIN_CAP - count_toxins()))
	var anchors: Array[Vector2i] = [
		Vector2i(2, 5), Vector2i(5, 2), Vector2i(1, 2),
		Vector2i(6, 5), Vector2i(3, 1), Vector2i(4, 6),
		Vector2i(0, 4), Vector2i(7, 3), Vector2i(2, 7), Vector2i(5, 0)
	]
	var placed := 0
	var i := 0
	while placed < tox_n and i < anchors.size():
		var p: Vector2i = anchors[(i + w - 1) % anchors.size()]
		if _is_safe_toxin_spot(p):
			set_toxin_cell(p, TOXIN_SPRITES[(placed + w) % TOXIN_SPRITES.size()])
			placed += 1
		i += 1
	if placed < tox_n:
		var empties: Array[Vector2i] = []
		for r in range(ROWS):
			for c in range(COLS):
				if _is_safe_toxin_spot(Vector2i(c, r)):
					empties.append(Vector2i(c, r))
		while placed < tox_n and not empties.is_empty():
			var pick_i := rng.randi_range(0, empties.size() - 1)
			var pk: Vector2i = empties[pick_i]
			empties.remove_at(pick_i)
			if not _is_safe_toxin_spot(pk):
				continue
			set_toxin_cell(pk, TOXIN_SPRITES[(placed + w) % TOXIN_SPRITES.size()])
			placed += 1
	if w >= 2:
		var heal_p := Vector2i((w * 3) % COLS, (w * 5 + 1) % ROWS)
		if str(get_cell(heal_p).get("kind", "empty")) == "empty":
			set_bonus_cell(heal_p, "care" if (w % 2 == 0) else "bloom")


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
	wave = 1
	lines_cleared = 0
	stage_lines_cleared = 0
	stage_target_lines = _stage_lines_goal(1)
	level_start_score = 0
	level_target_score = _stage_score_delta(1)
	pieces_placed = 0
	toxins_cleared = 0
	_placements_since_toxin = 0
	healthy_triggered = 0
	combo_streak = 0
	fever_gauge = 0.0
	fever_timer = 0.0
	fever_triggers = 0
	captain_charge = 0.0
	bonus_coins_collected = 0
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	second_wind_used = false
	_shattering_cells.clear()
	_cancel_drag()
	_set_fever_audio(false)

	clear_grid()
	if spawn_initial_toxins:
		_seed_stage_obstacles(1)

	_refill_tray()
	_recompute_geometry()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func clear_grid() -> void:
	grid.clear()
	for r in range(ROWS):
		var row_arr: Array = []
		for _c in range(COLS):
			row_arr.append(_empty_cell())
		grid.append(row_arr)


func _empty_cell() -> Dictionary:
	return {"kind": "empty", "sprite": ""}


static func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < COLS and pos.y >= 0 and pos.y < ROWS


func get_cell(pos: Vector2i) -> Dictionary:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return _empty_cell()
	return grid[pos.y][pos.x]


func set_organ_cell(pos: Vector2i, organ: String) -> void:
	if not is_in_bounds(pos):
		return
	grid[pos.y][pos.x] = {"kind": "organ", "sprite": organ}


func set_bonus_cell(pos: Vector2i, bonus_kind: String) -> void:
	if not is_in_bounds(pos):
		return
	grid[pos.y][pos.x] = {"kind": "bonus", "sprite": bonus_kind}


func set_toxin_cell(pos: Vector2i, toxin_sprite: String = "overload") -> void:
	if not is_in_bounds(pos):
		return
	grid[pos.y][pos.x] = {"kind": "toxin", "sprite": toxin_sprite}


func count_toxins() -> int:
	var n := 0
	for r in range(ROWS):
		for c in range(COLS):
			if str(grid[r][c].get("kind", "")) == "toxin":
				n += 1
	return n


static func normalize_shape(cells: Array) -> Array[Vector2i]:
	if cells.is_empty():
		return []
	var min_x := 999
	var min_y := 999
	for p_var in cells:
		var p: Vector2i = p_var
		min_x = mini(min_x, p.x)
		min_y = mini(min_y, p.y)
	var out: Array[Vector2i] = []
	for p_var in cells:
		var p: Vector2i = p_var
		out.append(Vector2i(p.x - min_x, p.y - min_y))
	# Sort deterministically by (y, x) so equality assertions are canonical!
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a.y < b.y) if a.y != b.y else (a.x < b.x)
	)
	return out


static func rotate_cells_90_cw(cells: Array) -> Array[Vector2i]:
	if cells.is_empty():
		return []
	var max_y := 0
	for p_var in cells:
		var p: Vector2i = p_var
		max_y = maxi(max_y, p.y)
	var raw: Array[Vector2i] = []
	for p_var in cells:
		var p: Vector2i = p_var
		raw.append(Vector2i(max_y - p.y, p.x))
	return normalize_shape(raw)


func rotate_tray_piece(slot_idx: int) -> bool:
	if is_game_over or is_paused or slot_idx < 0 or slot_idx >= 3:
		return false
	var piece: Dictionary = tray_pieces[slot_idx]
	if piece.is_empty():
		return false
	var old_cells: Array = piece.get("cells", [])
	piece["cells"] = rotate_cells_90_cw(old_cells)
	piece["rot_anim_t"] = 0.16
	_play_sfx("tile_select", 1.18, -2.5)
	_haptic(10)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func rotate_all_tray_pieces() -> int:
	if is_game_over or is_paused:
		return 0
	var count := 0
	for i in range(3):
		if not (tray_pieces[i] as Dictionary).is_empty():
			var piece: Dictionary = tray_pieces[i]
			piece["cells"] = rotate_cells_90_cw(piece.get("cells", []))
			piece["rot_anim_t"] = 0.16
			count += 1
	if count > 0:
		_play_sfx("tile_select", 1.15, -2.0)
		_haptic(12)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
	return count


func set_custom_tray_piece(slot_idx: int, cells: Array, organ: String = "heart", bonus_kind: String = "") -> void:
	if slot_idx < 0 or slot_idx >= 3:
		return
	var norm := normalize_shape(cells)
	tray_pieces[slot_idx] = {
		"cells": norm,
		"organ": organ,
		"bonus_idx": 0 if bonus_kind != "" else -1,
		"bonus_kind": bonus_kind,
		"rot_anim_t": 0.0
	}


func _refill_tray() -> void:
	var max_shape_idx := 6 if wave == 1 else (8 if wave == 2 else (SHAPES.size() - 1))
	for i in range(3):
		if is_fever_active() and i == 0:
			tray_pieces[i] = {
				"cells": [Vector2i(0, 0)],
				"organ": ORGANS[rng.randi_range(0, ORGANS.size() - 1)],
				"bonus_idx": 0,
				"bonus_kind": "bloom",
				"rot_anim_t": 0.0
			}
			continue
		var tmpl: Array = SHAPES[rng.randi_range(0, max_shape_idx)]
		if difficulty == "easy" and i == 0 and tmpl.size() > 3:
			tmpl = [Vector2i(0, 0), Vector2i(1, 0)]
		var cells := normalize_shape(tmpl)
		var rots := rng.randi_range(0, 3)
		for _r in range(rots):
			cells = rotate_cells_90_cw(cells)
		var org := ORGANS[rng.randi_range(0, ORGANS.size() - 1)]
		var b_idx := -1
		var b_kind := ""
		var healthy_chance := 0.34 if difficulty == "easy" else (0.26 if difficulty == "medium" else 0.20)
		if rng.randf() < healthy_chance and not cells.is_empty():
			b_idx = rng.randi_range(0, cells.size() - 1)
			b_kind = "care" if rng.randf() < 0.55 else "bloom"
		tray_pieces[i] = {
			"cells": cells,
			"organ": org,
			"bonus_idx": b_idx,
			"bonus_kind": b_kind,
			"rot_anim_t": 0.0
		}


func can_place_cells(cells: Array, anchor: Vector2i) -> bool:
	if cells.is_empty():
		return false
	for p_var in cells:
		var p: Vector2i = anchor + (p_var as Vector2i)
		if not is_in_bounds(p):
			return false
		if str(grid[p.y][p.x].get("kind", "empty")) != "empty":
			return false
	return true


func can_place_any_remaining_piece() -> bool:
	# Anti-Bug Invariant: Test all 4 rotations (0°, 90°, 180°, 270°) for every remaining piece!
	var any_piece_left := false
	for i in range(3):
		var piece: Dictionary = tray_pieces[i]
		if piece.is_empty():
			continue
		any_piece_left = true
		var cur_cells: Array = piece.get("cells", [])
		for _rot in range(4):
			for r in range(ROWS):
				for c in range(COLS):
					if can_place_cells(cur_cells, Vector2i(c, r)):
						return true
			cur_cells = rotate_cells_90_cw(cur_cells)
	return not any_piece_left


func place_tray_piece(slot_idx: int, anchor: Vector2i) -> Dictionary:
	if is_game_over or is_paused or awaiting_next_level or slot_idx < 0 or slot_idx >= 3:
		return {"placed": false}
	var piece: Dictionary = tray_pieces[slot_idx]
	if piece.is_empty():
		return {"placed": false}
	var cells: Array = piece.get("cells", [])
	if not can_place_cells(cells, anchor):
		return {"placed": false}

	var org := str(piece.get("organ", "heart"))
	var b_idx := int(piece.get("bonus_idx", -1))
	var b_kind := str(piece.get("bonus_kind", ""))

	for idx in range(cells.size()):
		var gp: Vector2i = anchor + (cells[idx] as Vector2i)
		if idx == b_idx and b_kind != "":
			set_bonus_cell(gp, b_kind)
		else:
			set_organ_cell(gp, org)

	tray_pieces[slot_idx] = {}
	pieces_placed += 1
	_play_sfx("gem_swap", 1.04, -1.2)
	_haptic(14)

	var place_pts := int(round(float(cells.size() * 18) * _organ_mult()))
	score += place_pts

	var clear_res := _resolve_completed_lines()
	var total_pts := place_pts + int(clear_res.get("score_gained", 0))

	# v4.2.0: the level completes ONLY on the line goal (score keeps counting for bonus & records).
	if is_stage_goal_met() and not is_game_over:
		_trigger_level_complete()
	else:
		# Refill tray when all 3 slots are consumed
		var all_used := true
		for i in range(3):
			if not (tray_pieces[i] as Dictionary).is_empty():
				all_used = false
				break
		if all_used:
			_refill_tray()

		# v4.2.0: from wave 3 a new toxin drips onto the board every few placements.
		if wave >= TOXIN_DRIP_FROM_WAVE:
			_placements_since_toxin += 1
			if _placements_since_toxin >= TOXIN_DRIP_EVERY_PLACEMENTS:
				_placements_since_toxin = 0
				_spawn_safe_wave_toxin()

		if not can_place_any_remaining_piece():
			_trigger_game_over("FIT_REASON_FULL")

	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()

	return {
		"placed": true,
		"lines_cleared": int(clear_res.get("lines_cleared", 0)),
		"toxins_cleared": int(clear_res.get("toxins_cleared", 0)),
		"score_gained": total_pts,
		"level_cleared": awaiting_next_level,
		"game_over": is_game_over
	}


func _resolve_completed_lines() -> Dictionary:
	var full_rows: Array[int] = []
	var full_cols: Array[int] = []

	for r in range(ROWS):
		var full := true
		for c in range(COLS):
			if str(grid[r][c].get("kind", "empty")) == "empty":
				full = false
				break
		if full:
			full_rows.append(r)

	for c in range(COLS):
		var full := true
		for r in range(ROWS):
			if str(grid[r][c].get("kind", "empty")) == "empty":
				full = false
				break
		if full:
			full_cols.append(c)

	var num_lines := full_rows.size() + full_cols.size()
	if num_lines == 0:
		combo_streak = 0
		return {"lines_cleared": 0, "toxins_cleared": 0, "score_gained": 0}

	var clear_map: Dictionary = {}
	for r in full_rows:
		for c in range(COLS):
			clear_map[Vector2i(c, r)] = true
	for c in full_cols:
		for r in range(ROWS):
			clear_map[Vector2i(c, r)] = true

	# Salad / Fruit bonus tiles detonate a 3x3 wellness area!
	var initial_keys := clear_map.keys()
	var step_healthy := 0
	for k in initial_keys:
		var p: Vector2i = k
		if str(grid[p.y][p.x].get("kind", "")) == "bonus":
			step_healthy += 1
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var np := Vector2i(p.x + dx, p.y + dy)
					if is_in_bounds(np) and str(grid[np.y][np.x].get("kind", "empty")) != "empty":
						clear_map[np] = true

	var step_toxins := 0
	var step_capsules := 0
	var cap_org := str(_perks.get("captain_organ", "heart"))
	var has_cap_org := false
	var animate_fx := force_animate_in_tests or DisplayServer.get_name() != "headless"
	var dur := SHATTER_DURATION * (0.65 if _is_reduce_motion() else 1.0)
	for k in clear_map.keys():
		var cp: Vector2i = k
		var cdata: Dictionary = grid[cp.y][cp.x]
		var sp_name := str(cdata.get("sprite", "heart"))
		if sp_name == cap_org:
			has_cap_org = true
		if sp_name == "capsule":
			step_capsules += 1
		if str(cdata.get("kind", "")) == "toxin":
			step_toxins += 1
		if animate_fx:
			_shattering_cells.append({
				"pos": cp,
				"sprite": sp_name,
				"kind": str(cdata.get("kind", "organ")),
				"elapsed": 0.0,
				"duration": dur
			})
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_tile_burst(_cell_center(cp), sp_name if sp_name != "capsule" else "bloom", cell_px, num_lines >= 2)
		grid[cp.y][cp.x] = _empty_cell()

	lines_cleared += num_lines
	stage_lines_cleared += num_lines
	toxins_cleared += step_toxins
	healthy_triggered += step_healthy
	combo_streak += 1
	_play_combo_scale(combo_streak + num_lines - 1)
	var ult_add := (ULT_CHARGE_PER_LINE * float(num_lines) + (0.14 if has_cap_org else 0.0) + float(step_capsules) * 0.22)
	captain_charge = clampf(captain_charge + ult_add, 0.0, 1.0)

	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("record_arcade_activity", num_lines, 1 if num_lines >= 2 else 0, step_healthy, step_toxins)

	if not is_fever_active():
		var gain := (0.24 * float(num_lines) + float(step_toxins) * 0.10 + float(step_healthy) * 0.12) * float(_perks.get("lungs_fever_gain_mult", 1.0))
		if step_healthy > 0:
			gain += float(_perks.get("liver_bloom_fever_bonus", 0.0))
		fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
		if fever_gauge >= 1.0 or combo_streak >= 4 or num_lines >= 3:
			_ignite_fever_mode()

	var fever_mult := 2.0 if is_fever_active() else 1.0
	var line_mult := 1.0 + float(num_lines - 1) * 0.55 + float(maxi(0, combo_streak - 1)) * 0.25
	var tox_unit := 150 + int(_perks.get("muscle_toxin_score_bonus", 0))
	var heal_unit := 140 + int(_perks.get("stomach_care_score_bonus", 0)) + int(_perks.get("liver_bloom_score_bonus", 0))
	var raw_pts := num_lines * 160 + clear_map.size() * 15 + step_toxins * tox_unit + step_healthy * heal_unit + step_capsules * 220
	var pts := int(round(float(raw_pts) * line_mult * fever_mult * _organ_mult()))
	score += pts

	var coins_now := step_capsules * 18 + (14 if num_lines >= 2 else 0)
	if coins_now > 0:
		bonus_coins_collected += coins_now
		bonus_coins_spawned.emit(coins_now, _board_center())

	# Spawn a shimmering Golden Vitality Capsule on multi-line clear!
	if num_lines >= 2:
		var empty_spots: Array[Vector2i] = []
		for rr in range(ROWS):
			for cc in range(COLS):
				if str(grid[rr][cc].get("kind", "empty")) == "empty":
					empty_spots.append(Vector2i(cc, rr))
		if not empty_spots.is_empty():
			var pick_p: Vector2i = empty_spots[rng.randi_range(0, empty_spots.size() - 1)]
			set_bonus_cell(pick_p, "capsule")

	_play_sfx("gem_shatter", 1.08 if num_lines >= 2 else 1.02)
	if num_lines >= 2:
		_play_sfx("match_large", 1.12)
		_haptic(30)
	else:
		_haptic(18)

	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		for r_arc in full_rows:
			_vfx.spawn_electric_arc(_cell_center(Vector2i(0, r_arc)), _cell_center(Vector2i(COLS - 1, r_arc)), Color(1.0, 0.92, 0.36))
		for c_arc in full_cols:
			_vfx.spawn_electric_arc(_cell_center(Vector2i(c_arc, 0)), _cell_center(Vector2i(c_arc, ROWS - 1)), Color(0.42, 0.98, 0.86))
		_vfx.spawn_floating_text(_board_center(), "+%d" % pts, Color(1.0, 0.94, 0.36), _fs(42))
		if num_lines >= 2 or combo_streak >= 2:
			_vfx.spawn_hype_callout(_board_center() - Vector2(0, 70), clampi(num_lines + combo_streak - 1, 1, 5), "×%d" % maxi(num_lines, combo_streak))

	return {
		"lines_cleared": num_lines,
		"toxins_cleared": step_toxins,
		"score_gained": pts
	}


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0
	cancel_active_gesture()

	# Find the 2 fullest rows + 2 fullest columns and vaporize them in a Golden Harmony Cross-Sweep!
	var row_scores: Array[Vector2i] = []
	for r in range(ROWS):
		var cnt := 0
		for c in range(COLS):
			if str(grid[r][c].get("kind", "empty")) != "empty":
				cnt += 1
		row_scores.append(Vector2i(r, cnt))
	row_scores.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)

	var col_scores: Array[Vector2i] = []
	for c in range(COLS):
		var cnt := 0
		for r in range(ROWS):
			if str(grid[r][c].get("kind", "empty")) != "empty":
				cnt += 1
		col_scores.append(Vector2i(c, cnt))
	col_scores.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)

	var clear_map: Dictionary = {}
	for i in range(mini(2, row_scores.size())):
		var rr := row_scores[i].x
		for c in range(COLS):
			if str(grid[rr][c].get("kind", "empty")) != "empty":
				clear_map[Vector2i(c, rr)] = true
	for i in range(mini(2, col_scores.size())):
		var cc := col_scores[i].x
		for r in range(ROWS):
			if str(grid[r][cc].get("kind", "empty")) != "empty":
				clear_map[Vector2i(cc, r)] = true

	var cleared_cells := 0
	var cleared_tox := 0
	for k in clear_map.keys():
		var p: Vector2i = k
		if str(grid[p.y][p.x].get("kind", "")) == "toxin":
			cleared_tox += 1
		grid[p.y][p.x] = _empty_cell()
		cleared_cells += 1

	lines_cleared += ULT_BONUS_LINES
	stage_lines_cleared += ULT_BONUS_LINES
	toxins_cleared += cleared_tox
	var ult_pts := int(round(float(320 + cleared_cells * 24 + cleared_tox * 140) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += ult_pts
	bonus_coins_collected += 16
	bonus_coins_spawned.emit(16, _board_center())

	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_cross_beam(_board_center(), Rect2(board_origin, board_pixel_size), Color(1.0, 0.90, 0.28))
		_vfx.spawn_hype_callout(_board_center(), 4)

	var any_piece := false
	for i in range(3):
		if not (tray_pieces[i] as Dictionary).is_empty():
			any_piece = true
			break
	if not any_piece or not can_place_any_remaining_piece():
		_refill_tray()

	if is_stage_goal_met() and not is_game_over:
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


func _trigger_level_complete() -> void:
	var cleared_w := wave
	var next_w := cleared_w + 1
	var clear_bonus := int(round(float(320 + cleared_w * 70) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += clear_bonus
	_play_sfx("victory", 1.06)
	_haptic(34)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(Vector2(_board_center().x, board_origin.y + float(cell_px) * 1.4), _loc_tr("FIT_BANNER_WAVE", {"wave": next_w}), Color(1.0, 0.88, 0.28))
		_vfx.spawn_confetti_burst(Rect2(board_origin, board_pixel_size))
	cancel_active_gesture()
	var next_lines := _stage_lines_goal(next_w)
	var next_target := score + _stage_score_delta(next_w)
	var next_tox := _stage_toxin_count(next_w)
	var info := {
		"mode": "fit",
		"next_lines": next_lines,
		"next_target": next_target,
		"next_toxins": next_tox
	}
	if pause_on_level_complete:
		awaiting_next_level = true
		level_completed.emit(cleared_w, score, next_w, info)
	else:
		level_completed.emit(cleared_w, score, next_w, info)
		advance_to_next_level()


func advance_to_next_level() -> void:
	if is_game_over:
		return
	awaiting_next_level = false
	wave += 1
	stage_lines_cleared = 0
	stage_target_lines = _stage_lines_goal(wave)
	level_start_score = score
	level_target_score = score + _stage_score_delta(wave)
	_placements_since_toxin = 0
	_cancel_drag()
	# v4.2.0: from wave 3 the board is NOT wiped — new toxins land only on empty cells.
	if wave < KEEP_BOARD_FROM_WAVE:
		clear_grid()
	_seed_stage_obstacles(wave)
	_refill_tray()
	if not can_place_any_remaining_piece():
		# Guarantee playability: open up the top 4 rows, then fall back to a 1-cell piece.
		for r in range(mini(4, ROWS)):
			for c in range(COLS):
				grid[r][c] = _empty_cell()
		if not can_place_any_remaining_piece():
			set_custom_tray_piece(0, [Vector2i(0, 0)], "heart", "bloom")
	_play_sfx("level_transition")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func is_stage_goal_met() -> bool:
	return stage_lines_cleared >= stage_target_lines


func get_placements_until_toxin() -> int:
	if wave < TOXIN_DRIP_FROM_WAVE:
		return -1
	return maxi(0, TOXIN_DRIP_EVERY_PLACEMENTS - _placements_since_toxin)


func _spawn_safe_wave_toxin() -> bool:
	var max_tox := 7 if difficulty == "easy" else TOXIN_CAP
	if count_toxins() >= max_tox:
		return false
	var empties: Array[Vector2i] = []
	var safe: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if str(grid[r][c].get("kind", "empty")) == "empty":
				empties.append(p)
				if not _would_complete_line(p):
					safe.append(p)
	if empties.size() < 12 or safe.is_empty():
		return false
	var pick: Vector2i = safe[rng.randi_range(0, safe.size() - 1)]
	set_toxin_cell(pick, TOXIN_SPRITES[rng.randi_range(0, TOXIN_SPRITES.size() - 1)])
	if not can_place_any_remaining_piece():
		grid[pick.y][pick.x] = _empty_cell()
		return false
	return true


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
			Vector2(_board_center().x, board_origin.y + float(cell_px) * 1.5),
			_loc_tr("FEVER_BANNER_START"),
			Color(1.0, 0.88, 0.24)
		)


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	for r in range(ROWS):
		for c in range(COLS):
			if (r >= 2 and r <= 5) or (c >= 2 and c <= 5):
				grid[r][c] = _empty_cell()
	set_custom_tray_piece(0, [Vector2i(0, 0)], "heart", "bloom")
	set_custom_tray_piece(1, [Vector2i(0, 0), Vector2i(1, 0)], "lungs", "care")
	set_custom_tray_piece(2, [Vector2i(0, 0), Vector2i(0, 1)], "brain", "")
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
	_haptic(42)
	game_over.emit(score, wave, reason_key, {
		"lines_cleared": lines_cleared,
		"pieces_placed": pieces_placed,
		"toxins_cleared": toxins_cleared,
		"healthy_triggered": healthy_triggered,
		"fever_triggers": fever_triggers
	})


func _emit_hud() -> void:
	var sub := _loc_tr("FIT_LEVEL_STATUS", {
		"wave": wave,
		"lines": mini(stage_lines_cleared, stage_target_lines),
		"goal": stage_target_lines,
		"score": score,
		"target": level_target_score
	})
	# v4.2.0: progress tracks the line goal only (score no longer completes the level).
	var line_prog := clampf(float(stage_lines_cleared) / float(maxi(1, stage_target_lines)), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, line_prog)


func advance_animations(delta: float) -> void:
	_anim_time += delta
	var needs_draw := not _is_reduce_motion()

	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
		needs_draw = true
		if fever_timer <= 0.0:
			_set_fever_audio(false)

	for i in range(3):
		var piece: Dictionary = tray_pieces[i]
		if not piece.is_empty() and float(piece.get("rot_anim_t", 0.0)) > 0.0:
			piece["rot_anim_t"] = maxf(0.0, float(piece["rot_anim_t"]) - delta)
			needs_draw = true

	for i in range(_shattering_cells.size() - 1, -1, -1):
		_shattering_cells[i]["elapsed"] = float(_shattering_cells[i]["elapsed"]) + delta
		needs_draw = true
		if float(_shattering_cells[i]["elapsed"]) >= float(_shattering_cells[i]["duration"]):
			_shattering_cells.remove_at(i)

	if (needs_draw or _drag_slot >= 0) and is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused:
		return
	advance_animations(minf(delta, 0.25))


var _max_drag_dist: float = 0.0
var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _drag_touch_id >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func _cancel_drag() -> void:
	_drag_slot = -1
	_drag_touch_id = -1
	_drag_moved = false
	_max_drag_dist = 0.0
	_hover_anchor = Vector2i(-1, -1)
	_hover_valid = false


func cancel_active_gesture() -> void:
	_cancel_drag()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _shape_bounds_size(cells: Array) -> Vector2i:
	var max_x := 0
	var max_y := 0
	for p_var in cells:
		var p: Vector2i = p_var
		max_x = maxi(max_x, p.x)
		max_y = maxi(max_y, p.y)
	return Vector2i(max_x + 1, max_y + 1)


func _update_drag_hover(pos: Vector2) -> void:
	_drag_cur_px = pos
	if _drag_slot < 0 or _drag_slot >= 3:
		return
	var piece: Dictionary = tray_pieces[_drag_slot]
	if piece.is_empty():
		return
	var cells: Array = piece.get("cells", [])
	var bsize := _shape_bounds_size(cells)
	# Lift piece above finger (-110px) so player sees exact placement clearly!
	var lifted_center := pos + Vector2(0.0, -110.0)
	var shape_px := Vector2(float(bsize.x * cell_px), float(bsize.y * cell_px))
	var top_left_px := lifted_center - shape_px * 0.5
	var col := int(round((top_left_px.x - board_origin.x) / float(cell_px)))
	var row := int(round((top_left_px.y - board_origin.y) / float(cell_px)))
	_hover_anchor = Vector2i(col, row)
	_hover_valid = can_place_cells(cells, _hover_anchor)


func _on_pointer_down(pos: Vector2, tid: int) -> void:
	if is_game_over or is_paused or awaiting_next_level:
		return
	if _drag_slot != -1 or _drag_touch_id != -1:
		_cancel_drag()
	for i in range(3):
		if _slot_rects[i].has_point(pos) and not (tray_pieces[i] as Dictionary).is_empty():
			_drag_slot = i
			_drag_touch_id = tid
			_drag_start_px = pos
			_drag_cur_px = pos
			_drag_moved = false
			_max_drag_dist = 0.0
			_hover_anchor = Vector2i(-1, -1)
			_hover_valid = false
			if is_instance_valid(_board_canvas):
				_board_canvas.queue_redraw()
			return


func _on_pointer_move(pos: Vector2) -> void:
	if _drag_slot < 0:
		return
	var d := pos.distance_to(_drag_start_px)
	if d > _max_drag_dist:
		_max_drag_dist = d
	if d > 16.0:
		_drag_moved = true
	if _drag_moved:
		_update_drag_hover(pos)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _on_pointer_up(pos: Vector2) -> void:
	if _drag_slot < 0:
		_cancel_drag()
		return
	if is_game_over or is_paused or awaiting_next_level:
		_cancel_drag()
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return
	var slot := _drag_slot
	var d_final := pos.distance_to(_drag_start_px)
	if d_final > _max_drag_dist:
		_max_drag_dist = d_final
	var was_dragged := _drag_moved and _max_drag_dist > 24.0
	if was_dragged:
		_update_drag_hover(pos)
		var anch := _hover_anchor
		var ok := _hover_valid
		_cancel_drag()
		if ok:
			place_tray_piece(slot, anch)
		else:
			_play_sfx("invalid_path", 1.0, -3.0)
			if is_instance_valid(_board_canvas):
				_board_canvas.queue_redraw()
	else:
		_cancel_drag()
		rotate_tray_piece(slot)


func get_hover_completable_lines() -> Dictionary:
	var full_r: Array[int] = []
	var full_c: Array[int] = []
	if _drag_slot < 0 or not _hover_valid:
		return {"rows": full_r, "cols": full_c}
	var piece: Dictionary = tray_pieces[_drag_slot]
	if piece.is_empty():
		return {"rows": full_r, "cols": full_c}
	var placed_set: Dictionary = {}
	for p_var in (piece.get("cells", []) as Array):
		var gp: Vector2i = _hover_anchor + (p_var as Vector2i)
		if is_in_bounds(gp):
			placed_set[gp] = true
	for r in range(ROWS):
		var ok_r := true
		for c in range(COLS):
			var p := Vector2i(c, r)
			if not placed_set.has(p) and str(grid[r][c].get("kind", "empty")) == "empty":
				ok_r = false
				break
		if ok_r:
			full_r.append(r)
	for c in range(COLS):
		var ok_c := true
		for r in range(ROWS):
			var p := Vector2i(c, r)
			if not placed_set.has(p) and str(grid[r][c].get("kind", "empty")) == "empty":
				ok_c = false
				break
		if ok_c:
			full_c.append(c)
	return {"rows": full_r, "cols": full_c}


func reset_touch_guard_for_test() -> void:
	_seen_touch_input = false
	_last_touch_ms = -10000
	_cancel_drag()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_active_gesture()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_active_gesture()


func _input(event: InputEvent) -> void:
	if (_drag_touch_id == -1 and _drag_slot < 0) or not is_visible_in_tree() or not is_instance_valid(_board_canvas):
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _drag_touch_id:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * st.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_last_touch_ms = Time.get_ticks_msec()
				_on_pointer_up(local_pt)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _drag_touch_id == -99:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * mb.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_on_pointer_up(local_pt)


func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st_rel := event as InputEventScreenTouch
		if not st_rel.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if st_rel.index == _drag_touch_id:
				_on_pointer_up(st_rel.position)
			return
	elif event is InputEventMouseButton:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT and not mb_rel.pressed:
			if not _is_recent_touch() and _drag_touch_id == -99:
				_on_pointer_up(mb_rel.position)
			return

	if is_game_over or is_paused or awaiting_next_level:
		return

	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _drag_touch_id != -1 or _drag_slot != -1:
				_cancel_drag()
			_on_pointer_down(st.position, st.index)
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if _drag_slot >= 0 and sd.index == _drag_touch_id:
			_on_pointer_move(sd.position)
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _drag_touch_id != -1 or _drag_slot != -1:
				_cancel_drag()
			_on_pointer_down(event.position, -99)
	elif not _is_recent_touch() and event is InputEventMouseMotion and _drag_slot >= 0 and _drag_touch_id == -99:
		_on_pointer_move(event.position)


func _on_resized() -> void:
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	if not is_instance_valid(_board_canvas):
		return
	var avail := _board_canvas.size
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(980.0, 1460.0)
	var fever_h := 56.0
	var tray_h := clampf(avail.y * 0.28, 268.0, 405.0)
	var usable_w := maxf(240.0, avail.x - 14.0)
	var usable_h := maxf(240.0, avail.y - fever_h - tray_h - 32.0)
	cell_px = maxi(32, int(floor(minf(usable_w / float(COLS), usable_h / float(ROWS)))))
	board_pixel_size = Vector2(float(cell_px * COLS), float(cell_px * ROWS))
	var total_h := fever_h + board_pixel_size.y + 18.0 + tray_h
	var start_y := maxf(8.0, floor((avail.y - total_h) * 0.5))
	board_origin = Vector2(
		floor((avail.x - board_pixel_size.x) * 0.5),
		start_y + fever_h
	)
	_fever_bar_rect = Rect2(
		Vector2(board_origin.x - 8.0, start_y + 2.0),
		Vector2(board_pixel_size.x + 16.0, 46.0)
	)
	_tray_rect = Rect2(
		Vector2(board_origin.x - 10.0, board_origin.y + board_pixel_size.y + 22.0),
		Vector2(board_pixel_size.x + 20.0, tray_h)
	)
	var slot_w := (_tray_rect.size.x - 32.0) / 3.0
	for i in range(3):
		_slot_rects[i] = Rect2(
			Vector2(_tray_rect.position.x + 8.0 + float(i) * (slot_w + 8.0), _tray_rect.position.y + 8.0),
			Vector2(slot_w, _tray_rect.size.y - 16.0)
		)


func _cell_top_left(pos: Vector2i) -> Vector2:
	return board_origin + Vector2(float(pos.x * cell_px), float(pos.y * cell_px))


func _cell_center(pos: Vector2i) -> Vector2:
	return _cell_top_left(pos) + Vector2(float(cell_px) * 0.5, float(cell_px) * 0.5)


func _board_center() -> Vector2:
	return board_origin + board_pixel_size * 0.5


func _draw_tile_sprite(center: Vector2, sprite_key: String, kind: String, px_size: float, alpha: float = 1.0, happy: bool = false) -> void:
	if kind == "toxin":
		var t_rect := Rect2(center - Vector2(px_size * 0.46, px_size * 0.46), Vector2(px_size * 0.92, px_size * 0.92))
		_board_canvas.draw_rect(t_rect, Color(0.90, 0.18, 0.16, 0.34 * alpha), true)
		_board_canvas.draw_rect(t_rect, Color(1.0, 0.46, 0.34, 0.85 * alpha), false, 3.0)
	elif kind == "bonus":
		_board_canvas.draw_circle(center, px_size * 0.46, Color(0.32, 0.98, 0.62, 0.32 * alpha))

	var lookup := (sprite_key + "_happy") if (happy and _textures.has(sprite_key + "_happy")) else sprite_key
	var tex: Texture2D = _textures.get(lookup, _textures.get(sprite_key, null))
	if tex != null:
		var sz := Vector2(px_size * 0.92, px_size * 0.92)
		_board_canvas.draw_texture_rect(tex, Rect2(center - sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, alpha))


func _draw_fever_strip() -> void:
	if _fever_bar_rect.size.x <= 40.0 or _font_bold == null:
		return
	var fever_on := is_fever_active()
	var bg_col := Color(0.24, 0.12, 0.02, 0.90) if fever_on else Color(0.04, 0.18, 0.22, 0.86)
	var bd_col := Color(1.0, 0.86, 0.26, 0.98) if fever_on else Color(0.56, 0.88, 0.80, 0.72)
	_board_canvas.draw_style_box(_make_panel_box(bg_col, 18, bd_col, 3, 0, 0), _fever_bar_rect)

	var fill_ratio := clampf(fever_timer / maxf(1.0, _fever_max_dur), 0.0, 1.0) if fever_on else clampf(fever_gauge, 0.0, 1.0)
	if fill_ratio > 0.01:
		var inner_w := (_fever_bar_rect.size.x - 8.0) * fill_ratio
		var fill_col := Color(0.96, 0.58, 0.08, 0.88) if fever_on else Color(0.10, 0.58, 0.48, 0.78)
		_board_canvas.draw_style_box(_make_panel_box(fill_col, 14, Color.TRANSPARENT, 0, 0, 0), Rect2(_fever_bar_rect.position + Vector2(4.0, 4.0), Vector2(maxf(14.0, inner_w), _fever_bar_rect.size.y - 8.0)))

	var fs_strip := _fs(24)
	var text_y := _fever_bar_rect.position.y + _fever_bar_rect.size.y * 0.5 + float(fs_strip) * 0.34
	var label_txt := _loc_tr("FEVER_CHIP_ACTIVE", {"sec": "%.1f" % fever_timer}) if fever_on else _loc_tr("FEVER_CHIP_GAUGE", {"pct": int(round(fever_gauge * 100.0))})
	_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), label_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, 5, Color(0.02, 0.10, 0.12, 0.92))
	_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), label_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, Color(1.0, 0.98, 0.76) if fever_on else Color(0.92, 1.0, 0.96))


func _draw_canvas() -> void:
	if board_pixel_size.x <= 0.0:
		_recompute_geometry()

	_draw_fever_strip()

	var tray_board_rect := Rect2(board_origin - Vector2(12, 12), board_pixel_size + Vector2(24, 24))
	if is_fever_active():
		var pulse_a := 0.38 + 0.22 * sin(_anim_time * 7.5)
		_board_canvas.draw_style_box(_make_panel_box(Color(1.0, 0.82, 0.20, 0.14), 34, Color(1.0, 0.90, 0.30, pulse_a), 7, 0, 0), tray_board_rect.grow(6.0))

	var border_col := Color(1.0, 0.92, 0.34, 0.98) if is_fever_active() else Color(0.98, 0.86, 0.48, 0.95)
	var tray_sb := _make_panel_box(Color(0.05, 0.22, 0.25, 0.80), 26, border_col, 4, 0, 0)
	tray_sb.border_width_bottom = 9
	_board_canvas.draw_style_box(tray_sb, tray_board_rect)

	# 1. 8x8 3D Frosted Glass Cells + Placed Tiles
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var crect := Rect2(_cell_top_left(p) + Vector2(2.0, 2.0), Vector2(cell_px - 4.0, cell_px - 4.0))
			var is_even := ((c + r) % 2) == 0
			_board_canvas.draw_style_box(_sb_cell_even if is_even else _sb_cell_odd, crect)
			var sheen := Rect2(crect.position + Vector2(3.0, 2.0), Vector2(crect.size.x - 6.0, crect.size.y * 0.30))
			_board_canvas.draw_rect(sheen, Color(1.0, 1.0, 1.0, 0.10 if is_even else 0.15), true)

			var cdata: Dictionary = grid[r][c]
			var kind := str(cdata.get("kind", "empty"))
			if kind != "empty":
				_draw_tile_sprite(_cell_center(p), str(cdata.get("sprite", "heart")), kind, float(cell_px), 1.0, is_fever_active() or kind == "bonus")

	# 2. Shatter Shockwaves
	for sc in _shattering_cells:
		var p_sh: Vector2i = sc["pos"]
		var cc := _cell_center(p_sh)
		var t := clampf(float(sc["elapsed"]) / maxf(0.01, float(sc["duration"])), 0.0, 1.0)
		var sp_key := str(sc["sprite"])
		var tint: Color = ORGAN_TINTS.get(sp_key, Color(1.0, 0.90, 0.40))
		if t < 0.35:
			var st := t / 0.35
			_draw_tile_sprite(cc, sp_key, str(sc["kind"]), float(cell_px) * lerpf(1.0, 1.26, st), 1.0, true)
		else:
			var bt := (t - 0.35) / 0.65
			var fade := 1.0 - bt
			_board_canvas.draw_arc(cc, float(cell_px) * lerpf(0.24, 0.72, sqrt(bt)), 0.0, TAU, 24, Color(tint.r, tint.g, tint.b, 0.94 * fade), 5.5 * fade + 1.5)
			_board_canvas.draw_arc(cc, float(cell_px) * lerpf(0.12, 0.48, bt), 0.0, TAU, 20, Color(1.0, 0.98, 0.84, 0.88 * fade), 3.5 * fade + 1.0)

	# 3. Hover Ghost Preview & Golden Full-Line Completion Glow on Grid!
	if _drag_slot >= 0 and _drag_moved:
		var dpiece: Dictionary = tray_pieces[_drag_slot]
		if not dpiece.is_empty():
			var dcells: Array = dpiece.get("cells", [])
			if _hover_valid:
				var comp := get_hover_completable_lines()
				var glow_a := 0.34 + 0.14 * sin(_anim_time * 8.0)
				for r_full in (comp["rows"] as Array):
					var r_idx := int(r_full)
					var row_rect := Rect2(_cell_top_left(Vector2i(0, r_idx)), Vector2(float(COLS * cell_px), float(cell_px)))
					_board_canvas.draw_rect(row_rect, Color(1.0, 0.88, 0.24, glow_a), true)
					_board_canvas.draw_rect(row_rect, Color(1.0, 0.96, 0.56, 0.92), false, 4.0)
				for c_full in (comp["cols"] as Array):
					var c_idx := int(c_full)
					var col_rect := Rect2(_cell_top_left(Vector2i(c_idx, 0)), Vector2(float(cell_px), float(ROWS * cell_px)))
					_board_canvas.draw_rect(col_rect, Color(1.0, 0.88, 0.24, glow_a), true)
					_board_canvas.draw_rect(col_rect, Color(1.0, 0.96, 0.56, 0.92), false, 4.0)

			var g_col := Color(0.28, 1.0, 0.68, 0.58) if _hover_valid else Color(1.0, 0.36, 0.34, 0.45)
			for p_var in dcells:
				var gp: Vector2i = _hover_anchor + (p_var as Vector2i)
				if is_in_bounds(gp):
					var grect := Rect2(_cell_top_left(gp) + Vector2(3.0, 3.0), Vector2(cell_px - 6.0, cell_px - 6.0))
					_board_canvas.draw_rect(grect, g_col, true)
					_board_canvas.draw_rect(grect, Color(1.0, 1.0, 1.0, 0.88), false, 3.5)

	# 4. Bottom 3-Piece Rotatable Tray Dock
	var dock_sb := _make_panel_box(Color(0.04, 0.19, 0.23, 0.88), 24, Color(0.94, 0.82, 0.44, 0.90), 3, 0, 0)
	_board_canvas.draw_style_box(dock_sb, _tray_rect)

	for i in range(3):
		var srect := _slot_rects[i]
		var slot_sb := _make_panel_box(Color(0.08, 0.28, 0.32, 0.65), 18, Color(0.76, 0.96, 0.90, 0.35), 2, 0, 0)
		_board_canvas.draw_style_box(slot_sb, srect)

		if i == _drag_slot and _drag_moved:
			continue
		var piece: Dictionary = tray_pieces[i]
		if piece.is_empty():
			continue
		var pcells: Array = piece.get("cells", [])
		var bsize := _shape_bounds_size(pcells)
		var preview_px := minf(
			(srect.size.x - 16.0) / float(maxi(1, bsize.x)),
			(srect.size.y - 20.0) / float(maxi(1, bsize.y))
		)
		preview_px = minf(preview_px, float(cell_px) * 0.92)
		var pop_sc := 1.0 + 0.16 * sin((float(piece.get("rot_anim_t", 0.0)) / 0.16) * PI)
		if not _is_reduce_motion():
			pop_sc *= 1.0 + 0.035 * sin(_anim_time * 4.8 + float(i) * 1.1)
		var eff_px := preview_px * pop_sc
		var total_sz := Vector2(float(bsize.x) * eff_px, float(bsize.y) * eff_px)
		var float_y := 0.0 if _is_reduce_motion() else sin(_anim_time * 4.6 + float(i) * 1.2) * 5.0
		var start_tl := srect.position + (srect.size - total_sz) * 0.5 + Vector2(0.0, float_y)
		var org_k := str(piece.get("organ", "heart"))
		var b_idx := int(piece.get("bonus_idx", -1))
		var b_kind := str(piece.get("bonus_kind", ""))
		for c_i in range(pcells.size()):
			var off: Vector2i = pcells[c_i]
			var cc := start_tl + Vector2((float(off.x) + 0.5) * eff_px, (float(off.y) + 0.5) * eff_px)
			if c_i == b_idx and b_kind != "":
				_draw_tile_sprite(cc, b_kind, "bonus", eff_px, 1.0, true)
			else:
				_draw_tile_sprite(cc, org_k, "organ", eff_px, 1.0, true)

	# 5. Lifted Floating Piece Following Finger!
	if _drag_slot >= 0 and _drag_moved:
		var fpiece: Dictionary = tray_pieces[_drag_slot]
		if not fpiece.is_empty():
			var fcells: Array = fpiece.get("cells", [])
			var fbsize := _shape_bounds_size(fcells)
			var lifted_center := _drag_cur_px + Vector2(0.0, -110.0)
			var ftotal := Vector2(float(fbsize.x * cell_px), float(fbsize.y * cell_px))
			var ftl := lifted_center - ftotal * 0.5
			var forg := str(fpiece.get("organ", "heart"))
			var fb_idx := int(fpiece.get("bonus_idx", -1))
			var fb_kind := str(fpiece.get("bonus_kind", ""))
			for c_i in range(fcells.size()):
				var off2: Vector2i = fcells[c_i]
				var cc2 := ftl + Vector2((float(off2.x) + 0.5) * float(cell_px), (float(off2.y) + 0.5) * float(cell_px))
				_board_canvas.draw_circle(cc2 + Vector2(0, 10), float(cell_px) * 0.42, Color(0.01, 0.06, 0.08, 0.34))
				if c_i == fb_idx and fb_kind != "":
					_draw_tile_sprite(cc2, fb_kind, "bonus", float(cell_px) * 1.04, 1.0, true)
				else:
					_draw_tile_sprite(cc2, forg, "organ", float(cell_px) * 1.04, 1.0, true)
