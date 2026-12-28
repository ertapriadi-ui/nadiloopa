class_name NadiSwapGame
extends Control
## Nadi Swap (7x9 3D Organ Match-3 Swap Arcade Mode — v3.3.0 Concurrent Active Cascade & Fever Edition):
## Per-cell state machine allowing fluid non-blocking swaps while cascades are still exploding/falling,
## segmented column barrier gravity, stolen-match move refund, Speed-Combo window (3.2s),
## 8-second Zona Harmoni (Fever x2 Score + bonus Line Blaster + Do-Re-Mi harmonic scale),
## 3D frosted glass cells, and presbyopia-friendly XL controls.

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const COLS: int = 7
const ROWS: int = 9
const ORGANS: Array[String] = ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]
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
	"bloom": "res://assets/sprites/tiles/special_bloom.png",
	"care": "res://assets/sprites/tiles/special_care.png",
	"capsule": "res://assets/sprites/tiles/special_golden_capsule.png"
}

const SWAP_DURATION: float = 0.16
const BOUNCE_DURATION: float = 0.18
const SHATTER_DURATION: float = 0.20
const FALL_DURATION: float = 0.17
const COMBO_WINDOW_SEC: float = 3.2
const FEVER_DURATION_SEC: float = 8.0
const MAX_SIM_STEP: float = 0.02
# v4.2.0 difficulty curve
const COMBO_MULT_STEP: float = 0.35
const COMBO_MULT_MAX_STEPS: int = 4 # chain_mult caps at 1 + 0.35*4 = 2.4x
const FEVER_GAUGE_BASE_GAIN: float = 0.12
const AUTO_HINT_IDLE_SEC: float = 8.0
const AUTO_HINT_MAX_WAVE: int = 3 # auto-hint disabled from wave 4 (manual Hint button still works)
const INVALID_SWAP_COST_FROM_WAVE: int = 3
const FREE_INVALID_SWAPS_PER_WAVE: int = 2

var grid: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var moves_left: int = 20
var wave_start_score: int = 0
var wave_target_score: int = 1400
var total_swaps: int = 0
var specials_triggered: int = 0
var reshuffle_count: int = 0
var fever_triggers: int = 0
var max_combo_chain: int = 0
var invalid_swaps_this_wave: int = 0
var is_game_over: bool = false
var is_paused: bool = false
var pause_on_level_complete: bool = false
var awaiting_next_level: bool = false
var second_wind_used: bool = false
var difficulty: String = "medium"
var _perks: Dictionary = {}
var _fever_max_dur: float = FEVER_DURATION_SEC
var force_animate_in_tests: bool = false

# Speed-Combo & Zona Harmoni (Fever Mode) state
var combo_chain: int = 0
var combo_window_timer: float = 0.0
var fever_gauge: float = 0.0
var fever_timer: float = 0.0
var captain_charge: float = 0.0
var bonus_coins_collected: int = 0

# Selection, hint, live drag & concurrent per-cell choreography
var selected_cell: Vector2i = Vector2i(-1, -1)
var hint_pair: Array[Vector2i] = []
var _idle_timer: float = 0.0
var _anim_time: float = 0.0

# Concurrent active swap/bounce pairs & visual beam/lightning overlays
var _active_swaps: Array[Dictionary] = []
var _active_beams: Array[Dictionary] = []
var _shatter_groups: Array[Dictionary] = []
var _suppress_live_fx: bool = false
var _sync_turn_acc: Dictionary = {}

# Geometry & 3D Glass Styles
var cell_px: int = 96
var board_origin: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO
var _fever_bar_rect: Rect2 = Rect2()
var _sb_cell_even: StyleBoxFlat
var _sb_cell_odd: StyleBoxFlat

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_hint: Button
var _btn_shuffle: Button

# Live finger-follow drag state
var _drag_active: bool = false
var _drag_touch_idx: int = -1
var _drag_start_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_px: Vector2 = Vector2.ZERO
var _drag_live_offset: Vector2 = Vector2.ZERO
var _drag_neighbor_cell: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var was_empty := grid.is_empty()
	if was_empty:
		_init_empty_grid()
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


func _should_animate(instant: bool) -> bool:
	if instant:
		return false
	if force_animate_in_tests:
		return true
	return DisplayServer.get_name() != "headless"


func is_fever_active() -> bool:
	return fever_timer > 0.0


## v4.2.0: free invalid swaps left this wave before misses start costing a move.
## Returns -1 when invalid swaps are always free (waves below INVALID_SWAP_COST_FROM_WAVE).
func get_free_invalid_swaps_left() -> int:
	if wave < INVALID_SWAP_COST_FROM_WAVE:
		return -1
	return maxi(0, FREE_INVALID_SWAPS_PER_WAVE - invalid_swaps_this_wave)


func is_auto_hint_enabled() -> bool:
	return wave <= AUTO_HINT_MAX_WAVE


func is_cell_swappable(pos: Vector2i) -> bool:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return false
	var cdata: Dictionary = grid[pos.y][pos.x]
	if str(cdata.get("state", "idle")) != "idle":
		return false
	var org := str(cdata.get("organ", ""))
	var sp := str(cdata.get("special", ""))
	return org != "" or sp == "rainbow"


func is_board_completely_idle() -> bool:
	if not _active_swaps.is_empty():
		return false
	if grid.size() != ROWS:
		return true
	for r in range(ROWS):
		for c in range(COLS):
			var cdata: Dictionary = grid[r][c]
			if str(cdata.get("state", "idle")) != "idle":
				return false
			if str(cdata.get("organ", "")) == "" and str(cdata.get("special", "")) == "":
				return false
	return true


func is_animating() -> bool:
	return not is_board_completely_idle()


func get_active_anim_phase() -> String:
	for sw in _active_swaps:
		if str(sw.get("phase", "")) == "swap":
			return "swap"
	if grid.size() == ROWS:
		for r in range(ROWS):
			for c in range(COLS):
				if str(grid[r][c].get("state", "idle")) == "shattering":
					return "shatter"
		for r in range(ROWS):
			for c in range(COLS):
				if str(grid[r][c].get("state", "idle")) == "falling":
					return "fall"
	for sw in _active_swaps:
		if str(sw.get("phase", "")) == "bounce":
			return "bounce"
	return "idle"


func _loc_tr(key: String, params: Dictionary = {}) -> String:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm != null and lm.has_method("tr_key"):
		return str(lm.call("tr_key", key, params))
	var fallback := key
	for k in params.keys():
		fallback = fallback.replace("{%s}" % str(k), str(params[k]))
	return fallback


func _play_sfx(ev: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	if _suppress_live_fx:
		return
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
	if _suppress_live_fx:
		return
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
	_sb_cell_even.bg_color = Color(0.09, 0.24, 0.28, 0.48)
	_sb_cell_even.border_color = Color(0.84, 0.98, 0.96, 0.36)
	_sb_cell_even.border_width_left = 2
	_sb_cell_even.border_width_top = 2
	_sb_cell_even.border_width_right = 2
	_sb_cell_even.border_width_bottom = 4
	_sb_cell_even.set_corner_radius_all(14)

	_sb_cell_odd = StyleBoxFlat.new()
	_sb_cell_odd.bg_color = Color(0.92, 0.99, 0.97, 0.34)
	_sb_cell_odd.border_color = Color(1.0, 1.0, 1.0, 0.44)
	_sb_cell_odd.border_width_left = 2
	_sb_cell_odd.border_width_top = 2
	_sb_cell_odd.border_width_right = 2
	_sb_cell_odd.border_width_bottom = 4
	_sb_cell_odd.set_corner_radius_all(14)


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
	_board_canvas.name = "SwapBoardCanvas"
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

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 14)
	ctrl_vb.add_child(btn_hb)

	_btn_hint = Button.new()
	_btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_hint.custom_minimum_size = Vector2(0, 92)
	_btn_hint.pressed.connect(func(): show_hint())
	btn_hb.add_child(_btn_hint)

	_btn_shuffle = Button.new()
	_btn_shuffle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_shuffle.custom_minimum_size = Vector2(0, 92)
	_btn_shuffle.pressed.connect(func(): manual_shuffle())
	btn_hb.add_child(_btn_shuffle)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(29))
	if is_instance_valid(_btn_hint):
		_style_ctrl_btn(_btn_hint, Color(0.12, 0.52, 0.68), _fs(34))
	if is_instance_valid(_btn_shuffle):
		_style_ctrl_btn(_btn_shuffle, Color(0.84, 0.44, 0.12), _fs(34))


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("SWAP_TIP")
	if is_instance_valid(_btn_hint):
		_btn_hint.text = _loc_tr("SWAP_BTN_HINT")
	if is_instance_valid(_btn_shuffle):
		_btn_shuffle.text = _loc_tr("SWAP_BTN_SHUFFLE")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


func _stage_moves_for_wave(w: int) -> int:
	var drop := ((w - 1) * 2) / 3
	if difficulty == "easy":
		return maxi(16, 25 - drop)
	if difficulty == "hard":
		return maxi(11, 18 - drop)
	return maxi(13, 21 - drop)


func _stage_delta_for_wave(w: int) -> int:
	var base := 1350 if w <= 1 else (1450 + (w - 1) * 520)
	# v4.2.0: effort x player score multiplier (difficulty + organ upgrades) so targets cannot be out-scaled
	var mult := OrganPerks.get_target_scale(_perks) if not _perks.is_empty() else OrganPerks.get_difficulty_effort_multiplier(difficulty)
	return maxi(900, int(round(float(base) * mult)))


func setup_game(seed_val: int = 0) -> void:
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
	moves_left = _stage_moves_for_wave(1)
	wave_start_score = 0
	wave_target_score = _stage_delta_for_wave(1)
	total_swaps = 0
	specials_triggered = 0
	reshuffle_count = 0
	fever_triggers = 0
	max_combo_chain = 0
	invalid_swaps_this_wave = 0
	combo_chain = 0
	combo_window_timer = 0.0
	fever_gauge = 0.0
	fever_timer = 0.0
	captain_charge = 0.0
	bonus_coins_collected = 0
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	second_wind_used = false
	selected_cell = Vector2i(-1, -1)
	hint_pair.clear()
	_active_swaps.clear()
	_active_beams.clear()
	_shatter_groups.clear()
	_reset_drag_state()
	_set_fever_audio(false)

	_init_empty_grid()
	populate_board_no_initial_matches()
	ensure_playable_or_reshuffle()
	_recompute_geometry()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _init_empty_grid() -> void:
	grid.clear()
	for r in range(ROWS):
		var row_arr: Array = []
		for c in range(COLS):
			row_arr.append(_make_cell("", "", r))
		grid.append(row_arr)


func _make_cell(organ: String, special: String = "", row_idx: int = 0) -> Dictionary:
	return {
		"organ": organ,
		"special": special,
		"state": "idle",
		"elapsed": 0.0,
		"duration": 0.0,
		"fall_from_row": float(row_idx),
		"forge_special": {},
		"land_sfx_ok": true
	}


func _reset_sync_acc() -> void:
	_sync_turn_acc = {
		"total_cleared": 0,
		"specials_created": [],
		"line_blasts": 0,
		"rainbow_blasts": 0,
		"waves_gained": 0,
		"reshuffled": false,
		"score_gained": 0,
		"cascades": 0
	}


static func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < COLS and pos.y >= 0 and pos.y < ROWS


func get_cell(pos: Vector2i) -> Dictionary:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return _make_cell("", "", 0)
	return grid[pos.y][pos.x]


func set_cell(pos: Vector2i, organ: String, special: String = "") -> void:
	if not is_in_bounds(pos) or grid.size() != ROWS:
		return
	grid[pos.y][pos.x] = _make_cell(organ, special, pos.y)


func _active_organ_count(for_wave: int = -1) -> int:
	var w := wave if for_wave < 0 else for_wave
	if w >= 4:
		return 7
	if w >= 2:
		return 6
	return 5


func _roll_organ(exclude_a: String = "", exclude_b: String = "") -> String:
	var pool_n := _active_organ_count()
	var candidates: Array[String] = []
	for i in range(pool_n):
		var o := ORGANS[i]
		if o != exclude_a and o != exclude_b:
			candidates.append(o)
	if candidates.is_empty():
		return ORGANS[0]
	return candidates[rng.randi_range(0, candidates.size() - 1)]


func populate_board_no_initial_matches() -> void:
	for r in range(ROWS):
		for c in range(COLS):
			var ex_h := ""
			if c >= 2:
				var h1 := str(grid[r][c - 1].get("organ", ""))
				var h2 := str(grid[r][c - 2].get("organ", ""))
				if h1 != "" and h1 == h2:
					ex_h = h1
			var ex_v := ""
			if r >= 2:
				var v1 := str(grid[r - 1][c].get("organ", ""))
				var v2 := str(grid[r - 2][c].get("organ", ""))
				if v1 != "" and v1 == v2:
					ex_v = v1
			set_cell(Vector2i(c, r), _roll_organ(ex_h, ex_v), "")


func show_hint() -> Array[Vector2i]:
	hint_pair = find_any_valid_swap()
	if not hint_pair.is_empty():
		_play_sfx("tile_select", 1.15, -2.0)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return hint_pair


func manual_shuffle() -> bool:
	if is_game_over or is_paused or moves_left <= 0 or not is_board_completely_idle():
		return false
	moves_left -= 1
	_force_reshuffle()
	if moves_left <= 0:
		_trigger_game_over("SWAP_REASON_MOVES")
	_emit_hud()
	return true


func find_match_runs() -> Array[Dictionary]:
	# Only settled ("idle") non-empty, non-rainbow tiles form match runs!
	var runs: Array[Dictionary] = []
	for r in range(ROWS):
		var c := 0
		while c < COLS:
			var cell := get_cell(Vector2i(c, r))
			var org := str(cell.get("organ", ""))
			var sp := str(cell.get("special", ""))
			var st := str(cell.get("state", "idle"))
			if st != "idle" or org == "" or sp == "rainbow":
				c += 1
				continue
			var end_c := c + 1
			while end_c < COLS:
				var nc := get_cell(Vector2i(end_c, r))
				if str(nc.get("state", "idle")) == "idle" and str(nc.get("organ", "")) == org and str(nc.get("special", "")) != "rainbow":
					end_c += 1
				else:
					break
			var run_len := end_c - c
			if run_len >= 3:
				var cells_arr: Array[Vector2i] = []
				for x in range(c, end_c):
					cells_arr.append(Vector2i(x, r))
				runs.append({"cells": cells_arr, "organ": org, "axis": "h", "len": run_len})
			c = end_c

	for c in range(COLS):
		var r := 0
		while r < ROWS:
			var cell := get_cell(Vector2i(c, r))
			var org := str(cell.get("organ", ""))
			var sp := str(cell.get("special", ""))
			var st := str(cell.get("state", "idle"))
			if st != "idle" or org == "" or sp == "rainbow":
				r += 1
				continue
			var end_r := r + 1
			while end_r < ROWS:
				var nc := get_cell(Vector2i(c, end_r))
				if str(nc.get("state", "idle")) == "idle" and str(nc.get("organ", "")) == org and str(nc.get("special", "")) != "rainbow":
					end_r += 1
				else:
					break
			var run_len := end_r - r
			if run_len >= 3:
				var cells_arr: Array[Vector2i] = []
				for y in range(r, end_r):
					cells_arr.append(Vector2i(c, y))
				runs.append({"cells": cells_arr, "organ": org, "axis": "v", "len": run_len})
			r = end_r

	return runs


func _does_swap_create_local_match(pos_a: Vector2i, pos_b: Vector2i) -> bool:
	_swap_cell_payload(pos_a, pos_b)
	var runs := find_match_runs()
	_swap_cell_payload(pos_a, pos_b)
	for run in runs:
		var rcells: Array = run["cells"]
		if pos_a in rcells or pos_b in rcells:
			return true
	return false


func find_any_valid_swap() -> Array[Vector2i]:
	var check_dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if not is_cell_swappable(p):
				continue
			var sp := str(get_cell(p).get("special", ""))
			for d in check_dirs:
				var np: Vector2i = p + d
				if not is_cell_swappable(np):
					continue
				var nsp := str(get_cell(np).get("special", ""))
				if sp == "rainbow" or nsp == "rainbow":
					return [p, np]
				if (sp == "line_h" or sp == "line_v") and (nsp == "line_h" or nsp == "line_v"):
					return [p, np]
				if _does_swap_create_local_match(p, np):
					return [p, np]
	return []


func has_valid_swap() -> bool:
	return not find_any_valid_swap().is_empty()


func ensure_playable_or_reshuffle() -> bool:
	if not is_board_completely_idle():
		return false
	if has_valid_swap():
		return false
	_force_reshuffle()
	return true


func _force_reshuffle() -> void:
	reshuffle_count += 1
	_active_swaps.clear()
	for _attempt in range(30):
		populate_board_no_initial_matches()
		if has_valid_swap():
			break
	if not has_valid_swap():
		var o_main := "heart"
		var o_alt := "brain"
		set_cell(Vector2i(0, 0), o_main, "")
		set_cell(Vector2i(1, 0), o_main, "")
		set_cell(Vector2i(2, 0), o_alt, "")
		set_cell(Vector2i(2, 1), o_main, "")
		if get_cell(Vector2i(0, 1)).get("organ", "") == o_main and get_cell(Vector2i(1, 1)).get("organ", "") == o_main:
			set_cell(Vector2i(1, 1), "lungs", "")
	_play_sfx("ability_cast", 1.08)
	if is_instance_valid(_vfx) and not _suppress_live_fx:
		_vfx.spawn_combo_banner(_board_center(), _loc_tr("EVENT_RESHUFFLE"), Color(0.42, 0.96, 0.88))
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _swap_cell_payload(a: Vector2i, b: Vector2i) -> void:
	var ca: Dictionary = grid[a.y][a.x]
	var cb: Dictionary = grid[b.y][b.x]
	var tmp_org := str(ca.get("organ", ""))
	var tmp_sp := str(ca.get("special", ""))
	ca["organ"] = str(cb.get("organ", ""))
	ca["special"] = str(cb.get("special", ""))
	cb["organ"] = tmp_org
	cb["special"] = tmp_sp


func _dur(base_sec: float) -> float:
	return base_sec * (0.55 if _is_reduce_motion() else 1.0)


func try_swap(pos_a: Vector2i, pos_b: Vector2i, instant: bool = false) -> Dictionary:
	if is_game_over or is_paused or awaiting_next_level or moves_left <= 0:
		return {"valid": false, "bounced_back": false, "total_cleared": 0}
	if not is_in_bounds(pos_a) or not is_in_bounds(pos_b):
		return {"valid": false, "bounced_back": false, "total_cleared": 0}
	var manhattan := absi(pos_a.x - pos_b.x) + absi(pos_a.y - pos_b.y)
	if manhattan != 1:
		return {"valid": false, "bounced_back": false, "total_cleared": 0}

	# Invariant #1: Concurrent swap only requires the 2 touched cells to be "idle" & non-empty!
	if not is_cell_swappable(pos_a) or not is_cell_swappable(pos_b):
		return {"valid": false, "bounced_back": false, "total_cleared": 0, "busy_cell": true}

	var start_drag_offset := _drag_live_offset if (_drag_start_cell == pos_a) else Vector2.ZERO
	_reset_drag_state()
	hint_pair.clear()
	selected_cell = Vector2i(-1, -1)
	_idle_timer = 0.0

	var cell_a_snap := {
		"organ": str(get_cell(pos_a).get("organ", "")),
		"special": str(get_cell(pos_a).get("special", ""))
	}
	var cell_b_snap := {
		"organ": str(get_cell(pos_b).get("organ", "")),
		"special": str(get_cell(pos_b).get("special", ""))
	}
	var sp_a := str(cell_a_snap["special"])
	var sp_b := str(cell_b_snap["special"])
	var animate := _should_animate(instant)

	var swap_mode := ""
	if sp_a == "rainbow" or sp_b == "rainbow":
		swap_mode = "rainbow"
	elif (sp_a == "line_h" or sp_a == "line_v") and (sp_b == "line_h" or sp_b == "line_v"):
		swap_mode = "double_line"
	elif _does_swap_create_local_match(pos_a, pos_b):
		swap_mode = "normal"

	# Invalid swap -> local 2-cell elastic bounce-back. v4.2.0: free on waves 1-2; from wave 3 the
	# first FREE_INVALID_SWAPS_PER_WAVE misses per wave are free, every further miss costs 1 move.
	if swap_mode == "":
		var move_cost := 0
		if wave >= INVALID_SWAP_COST_FROM_WAVE:
			invalid_swaps_this_wave += 1
			if invalid_swaps_this_wave > FREE_INVALID_SWAPS_PER_WAVE:
				move_cost = 1
				moves_left = maxi(0, moves_left - 1)
		if animate:
			grid[pos_a.y][pos_a.x]["state"] = "bouncing"
			grid[pos_b.y][pos_b.x]["state"] = "bouncing"
			_active_swaps.append({
				"phase": "bounce",
				"pos_a": pos_a,
				"pos_b": pos_b,
				"tile_from_a": cell_a_snap,
				"tile_from_b": cell_b_snap,
				"elapsed": 0.0,
				"duration": _dur(BOUNCE_DURATION)
			})
		_play_sfx("invalid_path", 1.0, -2.0)
		_haptic(12)
		if move_cost > 0:
			if not animate and moves_left <= 0 and is_board_completely_idle():
				_on_board_settled_checks()
			else:
				_emit_hud()
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {
			"valid": false,
			"bounced_back": true,
			"move_cost": move_cost,
			"total_cleared": 0,
			"specials_created": [],
			"line_blasts": 0,
			"rainbow_blasts": 0,
			"waves_gained": 0,
			"reshuffled": false,
			"score_gained": 0
		}

	# Valid swap -> spend move immediately, swap payload, lock ONLY pos_a & pos_b in "swapping" state!
	# v4.2.0: every new player swap starts a fresh combo; only cascades within this move raise it.
	combo_chain = 0
	combo_window_timer = 0.0
	moves_left -= 1
	total_swaps += 1
	_swap_cell_payload(pos_a, pos_b)
	grid[pos_a.y][pos_a.x]["state"] = "swapping"
	grid[pos_b.y][pos_b.x]["state"] = "swapping"
	_active_swaps.append({
		"phase": "swap",
		"mode": swap_mode,
		"pos_a": pos_a,
		"pos_b": pos_b,
		"tile_from_a": cell_a_snap,
		"tile_from_b": cell_b_snap,
		"start_offset_a": start_drag_offset,
		"elapsed": 0.0,
		"duration": _dur(SWAP_DURATION)
	})

	_play_sfx("gem_swap", 1.04, -1.2)
	if not animate:
		return _fast_forward_until_idle()

	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"valid": true,
		"bounced_back": false,
		"concurrent": true
	}


func _fast_forward_until_idle() -> Dictionary:
	_reset_sync_acc()
	var prev_suppress := _suppress_live_fx
	_suppress_live_fx = (DisplayServer.get_name() == "headless")
	var guard := 0
	while not is_board_completely_idle() and guard < 4000:
		_step_simulation(MAX_SIM_STEP)
		guard += 1
	_on_board_settled_checks()
	_suppress_live_fx = prev_suppress
	var out := _sync_turn_acc.duplicate(true)
	if int(out.get("cascades", 0)) > 0 or int(out.get("total_cleared", 0)) > 0:
		_play_sfx("gem_shatter", 1.05)
	out["valid"] = true
	out["bounced_back"] = false
	return out


func _cancel_bounce_involving(p: Vector2i) -> void:
	for i in range(_active_swaps.size() - 1, -1, -1):
		var sw: Dictionary = _active_swaps[i]
		if str(sw.get("phase", "")) != "bounce":
			continue
		var pa: Vector2i = sw["pos_a"]
		var pb: Vector2i = sw["pos_b"]
		if pa == p or pb == p:
			if is_in_bounds(pa) and str(grid[pa.y][pa.x].get("state", "")) == "bouncing":
				grid[pa.y][pa.x]["state"] = "idle"
			if is_in_bounds(pb) and str(grid[pb.y][pb.x].get("state", "")) == "bouncing":
				grid[pb.y][pb.x]["state"] = "idle"
			_active_swaps.remove_at(i)


func _is_blastable_cell(p: Vector2i) -> bool:
	if not is_in_bounds(p):
		return false
	var cell: Dictionary = grid[p.y][p.x]
	var st := str(cell.get("state", "idle"))
	# Invariant #3: Protect mid-swap pairs & already-shattering cells (with their forged specials!)
	if st == "swapping" or st == "shattering":
		return false
	if str(cell.get("organ", "")) == "" and str(cell.get("special", "")) == "":
		return false
	return true


func _expand_special_blasts_safe(clear_map: Dictionary, newly_spawned: Dictionary = {}) -> Dictionary:
	var processed: Dictionary = {}
	var line_blasts := 0
	var rainbow_blasts := 0
	var line_beams: Array = []
	var changed := true

	while changed:
		changed = false
		var snapshot := clear_map.keys()
		for k in snapshot:
			var p: Vector2i = k
			if processed.has(p) or newly_spawned.has(p):
				continue
			processed[p] = true
			var sp := str(get_cell(p).get("special", ""))
			if sp == "line_h":
				line_blasts += 1
				specials_triggered += 1
				line_beams.append({"pos": p, "axis": "h"})
				for c in range(COLS):
					var rp := Vector2i(c, p.y)
					if not clear_map.has(rp) and _is_blastable_cell(rp):
						_cancel_bounce_involving(rp)
						clear_map[rp] = true
						changed = true
			elif sp == "line_v":
				line_blasts += 1
				specials_triggered += 1
				line_beams.append({"pos": p, "axis": "v"})
				for r in range(ROWS):
					var cp := Vector2i(p.x, r)
					if not clear_map.has(cp) and _is_blastable_cell(cp):
						_cancel_bounce_involving(cp)
						clear_map[cp] = true
						changed = true
			elif sp == "rainbow":
				rainbow_blasts += 1
				specials_triggered += 1
				var target_org := str(get_cell(p).get("organ", "heart"))
				for r in range(ROWS):
					for c in range(COLS):
						var ap := Vector2i(c, r)
						if not clear_map.has(ap) and _is_blastable_cell(ap) and str(get_cell(ap).get("organ", "")) == target_org:
							_cancel_bounce_involving(ap)
							clear_map[ap] = true
							changed = true

	return {
		"line_blasts": line_blasts,
		"rainbow_blasts": rainbow_blasts,
		"line_beams": line_beams
	}


func _register_combo_and_fever(cleared_count: int, specials_forged: int, special_blasts: int) -> float:
	combo_chain += 1
	if combo_chain > max_combo_chain:
		max_combo_chain = combo_chain
	combo_window_timer = COMBO_WINDOW_SEC

	_play_combo_scale(combo_chain)
	captain_charge = clampf(captain_charge + 0.22 + float(specials_forged + special_blasts) * 0.14 + float(maxi(0, combo_chain - 1)) * 0.06, 0.0, 1.0)

	if combo_chain >= 3 or special_blasts > 0:
		bonus_coins_collected += 14
		bonus_coins_spawned.emit(14, _board_center())
	if is_instance_valid(_vfx) and not _suppress_live_fx and DisplayServer.get_name() != "headless" and (combo_chain >= 2 or special_blasts > 0):
		_vfx.spawn_hype_callout(_board_center() - Vector2(0, 70), clampi(combo_chain + special_blasts, 1, 5), "×%d" % combo_chain)

	if not is_fever_active():
		var gain := (FEVER_GAUGE_BASE_GAIN + float(maxi(0, cleared_count - 3)) * 0.04 + float(specials_forged + special_blasts) * 0.12) * float(_perks.get("lungs_fever_gain_mult", 1.0))
		if specials_forged + special_blasts > 0:
			gain += float(_perks.get("liver_bloom_fever_bonus", 0.0))
		if combo_chain >= 3:
			gain += 0.08
		fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
		if fever_gauge >= 1.0:
			_ignite_fever_mode()

	var chain_mult := 1.0 + float(clampi(combo_chain - 1, 0, COMBO_MULT_MAX_STEPS)) * COMBO_MULT_STEP
	var fever_mult := 2.0 if is_fever_active() else 1.0
	return chain_mult * fever_mult * _organ_mult()


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and is_board_completely_idle() and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0
	selected_cell = Vector2i(-1, -1)
	hint_pair.clear()
	_reset_drag_state()

	# Rainbow Storm: detonate central cross + all tiles matching Captain Organ, then gift 2 Rainbow Blooms!
	var cap_org := str(_perks.get("captain_organ", "heart"))
	var mid_r := ROWS / 2
	var mid_c := COLS / 2
	var cleared := 0
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var org := str(grid[r][c].get("organ", ""))
			if r == mid_r or c == mid_c or org == cap_org:
				grid[r][c] = _make_cell("", "", r)
				cleared += 1

	# Settle and refill cleanly, then eliminate any accidental 3-matches and place 2 Rainbow Blooms!
	_step_column_gravity(true)
	var guard := 0
	while not find_match_runs().is_empty() and guard < 12:
		populate_board_no_initial_matches()
		guard += 1

	var bloom_spots := [Vector2i(1, 2), Vector2i(COLS - 2, ROWS - 3)]
	for bp in bloom_spots:
		if is_in_bounds(bp):
			grid[bp.y][bp.x]["special"] = "rainbow"
			if str(grid[bp.y][bp.x].get("organ", "")) == "":
				grid[bp.y][bp.x]["organ"] = cap_org

	ensure_playable_or_reshuffle()
	specials_triggered += 2
	var ult_pts := int(round(float(360 + cleared * 36) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += ult_pts
	bonus_coins_collected += 16
	bonus_coins_spawned.emit(16, _board_center())

	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_cross_beam(_board_center(), Rect2(board_origin, board_pixel_size), Color(1.0, 0.90, 0.28))
		_vfx.spawn_hype_callout(_board_center(), 5)

	_check_wave_advance()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"cast": true,
		"cells_cleared": cleared,
		"rainbows_spawned": 2,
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

	# Gift 1 bonus Line Blaster on a random settled plain tile to supercharge Fever!
	var plain_idle: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var cd := get_cell(p)
			if str(cd.get("state", "")) == "idle" and str(cd.get("organ", "")) != "" and str(cd.get("special", "")) == "":
				plain_idle.append(p)
	if not plain_idle.is_empty():
		var lucky: Vector2i = plain_idle[rng.randi_range(0, plain_idle.size() - 1)]
		var lk_kind := "line_h" if rng.randf() < 0.5 else "line_v"
		grid[lucky.y][lucky.x]["special"] = lk_kind
		if is_instance_valid(_vfx) and not _suppress_live_fx:
			_vfx.spawn_pulse_ring(_cell_center(lucky), Color(1.0, 0.92, 0.32, 0.95), cell_px, 1.15)

	if is_instance_valid(_vfx) and not _suppress_live_fx:
		_vfx.spawn_combo_banner(
			Vector2(_board_center().x, board_origin.y + float(cell_px) * 1.4),
			_loc_tr("FEVER_BANNER_START"),
			Color(1.0, 0.88, 0.24)
		)
		_vfx.spawn_screen_flash(Rect2(board_origin, board_pixel_size), Color(1.0, 0.90, 0.32), 0.28)


func force_ignite_fever_for_test() -> void:
	_ignite_fever_mode()


func _begin_shatter_batch(
	clear_map: Dictionary,
	spawn_specials: Dictionary,
	line_beams: Array,
	rainbow_origin: Vector2i,
	rainbow_targets: Array[Vector2i],
	pts: int,
	banner_str: String,
	banner_col: Color,
	sfx_name: String,
	pitch: float,
	screen_flash: bool,
	extra_dur: float = 0.0
) -> void:
	var dur := _dur(SHATTER_DURATION + extra_dur)
	var snap_organs: Dictionary = {}
	for k in clear_map.keys():
		var cp: Vector2i = k
		_cancel_bounce_involving(cp)
		var cell: Dictionary = grid[cp.y][cp.x]
		snap_organs[cp] = str(cell.get("organ", "heart"))
		cell["state"] = "shattering"
		cell["elapsed"] = 0.0
		cell["duration"] = dur
		cell["forge_special"] = spawn_specials.get(cp, {}).duplicate()

	if not line_beams.is_empty() or is_in_bounds(rainbow_origin):
		_active_beams.append({
			"elapsed": 0.0,
			"duration": dur,
			"line_beams": line_beams,
			"rainbow_origin": rainbow_origin,
			"rainbow_targets": rainbow_targets
		})

	_shatter_groups.append({
		"elapsed": 0.0,
		"duration": dur,
		"fired": false,
		"cells": snap_organs,
		"line_beams": line_beams,
		"pts": pts,
		"banner": banner_str,
		"banner_col": banner_col,
		"sfx": sfx_name,
		"pitch": pitch,
		"flash": screen_flash
	})


func _start_rainbow_shatter(pos_a: Vector2i, pos_b: Vector2i, orig_a: Dictionary, orig_b: Dictionary) -> void:
	# Note: payload was already swapped when swap started, so orig_a is now at pos_b and orig_b is at pos_a!
	var rainbow_pos := pos_b if str(orig_a.get("special", "")) == "rainbow" else pos_a
	specials_triggered += 1
	var both_rainbow := str(orig_a.get("special", "")) == "rainbow" and str(orig_b.get("special", "")) == "rainbow"
	var target_organ := ""
	if not both_rainbow:
		target_organ = str(orig_b.get("organ", "")) if str(orig_a.get("special", "")) == "rainbow" else str(orig_a.get("organ", ""))
		if target_organ == "":
			target_organ = "heart"

	var clear_map: Dictionary = {pos_a: true, pos_b: true}
	var rainbow_targets: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if not _is_blastable_cell(p):
				continue
			if both_rainbow or str(get_cell(p).get("organ", "")) == target_organ:
				clear_map[p] = true
				if p != rainbow_pos:
					rainbow_targets.append(p)

	var blast_info := _expand_special_blasts_safe(clear_map)
	var lb := int(blast_info.get("line_blasts", 0))
	var rb := 1 + int(blast_info.get("rainbow_blasts", 0))
	var cleared_count := clear_map.size()
	var total_mult := _register_combo_and_fever(cleared_count, 0, lb + rb)
	var pts := int(round(float(cleared_count * 85 + 350) * total_mult))
	score += pts

	if not _sync_turn_acc.is_empty():
		_sync_turn_acc["total_cleared"] = int(_sync_turn_acc.get("total_cleared", 0)) + cleared_count
		_sync_turn_acc["line_blasts"] = int(_sync_turn_acc.get("line_blasts", 0)) + lb
		_sync_turn_acc["rainbow_blasts"] = int(_sync_turn_acc.get("rainbow_blasts", 0)) + rb
		_sync_turn_acc["score_gained"] = int(_sync_turn_acc.get("score_gained", 0)) + pts
		_sync_turn_acc["cascades"] = int(_sync_turn_acc.get("cascades", 0)) + 1

	_check_wave_advance()
	_emit_hud()

	_begin_shatter_batch(
		clear_map,
		{},
		blast_info.get("line_beams", []),
		rainbow_pos,
		rainbow_targets,
		pts,
		_loc_tr("SWAP_BANNER_RAINBOW"),
		Color(1.0, 0.88, 0.28),
		"loop_form",
		1.08,
		true,
		0.06
	)


func _start_double_line_shatter(center_p: Vector2i) -> void:
	specials_triggered += 2
	var clear_map: Dictionary = {}
	for c in range(COLS):
		var rp := Vector2i(c, center_p.y)
		if _is_blastable_cell(rp):
			_cancel_bounce_involving(rp)
			clear_map[rp] = true
	for r in range(ROWS):
		var cp := Vector2i(center_p.x, r)
		if _is_blastable_cell(cp):
			_cancel_bounce_involving(cp)
			clear_map[cp] = true

	var blast_info := _expand_special_blasts_safe(clear_map)
	var beams: Array = [{"pos": center_p, "axis": "h"}, {"pos": center_p, "axis": "v"}]
	beams.append_array(blast_info.get("line_beams", []))
	var lb := 2 + int(blast_info.get("line_blasts", 0))
	var rb := int(blast_info.get("rainbow_blasts", 0))
	var cleared_count := clear_map.size()
	var total_mult := _register_combo_and_fever(cleared_count, 0, lb + rb)
	var pts := int(round(float(cleared_count * 75 + 240) * total_mult))
	score += pts

	if not _sync_turn_acc.is_empty():
		_sync_turn_acc["total_cleared"] = int(_sync_turn_acc.get("total_cleared", 0)) + cleared_count
		_sync_turn_acc["line_blasts"] = int(_sync_turn_acc.get("line_blasts", 0)) + lb
		_sync_turn_acc["rainbow_blasts"] = int(_sync_turn_acc.get("rainbow_blasts", 0)) + rb
		_sync_turn_acc["score_gained"] = int(_sync_turn_acc.get("score_gained", 0)) + pts
		_sync_turn_acc["cascades"] = int(_sync_turn_acc.get("cascades", 0)) + 1

	_check_wave_advance()
	_emit_hud()

	_begin_shatter_batch(
		clear_map,
		{},
		beams,
		Vector2i(-1, -1),
		[],
		pts,
		_loc_tr("SWAP_BANNER_LINE"),
		Color(0.42, 0.98, 0.92),
		"endpoint_pulse",
		1.12,
		false,
		0.04
	)


func _detect_and_start_idle_matches(swap_a: Vector2i = Vector2i(-1, -1), swap_b: Vector2i = Vector2i(-1, -1)) -> bool:
	var runs := find_match_runs()
	if runs.is_empty():
		return false

	var clear_map: Dictionary = {}
	var spawn_specials: Dictionary = {}
	var specials_created_now: Array[Dictionary] = []

	var cell_run_indices: Dictionary = {}
	for ri in range(runs.size()):
		var run_cells: Array = runs[ri]["cells"]
		for p in run_cells:
			clear_map[p] = true
			if not cell_run_indices.has(p):
				cell_run_indices[p] = []
			(cell_run_indices[p] as Array).append(ri)

	var used_runs: Dictionary = {}
	for p in cell_run_indices.keys():
		var rlist: Array = cell_run_indices[p]
		if rlist.size() >= 2:
			var r0: int = rlist[0]
			var r1: int = rlist[1]
			if not used_runs.has(r0) and not used_runs.has(r1):
				used_runs[r0] = true
				used_runs[r1] = true
				var org_lt := str(runs[r0]["organ"])
				spawn_specials[p] = {"organ": org_lt, "special": "rainbow"}
				specials_created_now.append({"pos": p, "special": "rainbow"})

	for ri in range(runs.size()):
		if used_runs.has(ri):
			continue
		var run: Dictionary = runs[ri]
		var rlen := int(run["len"])
		var rcells: Array = run["cells"]
		var rorg := str(run["organ"])
		var raxis := str(run["axis"])
		if rlen >= 5:
			var anchor := _pick_special_anchor(rcells, swap_a, swap_b, spawn_specials)
			spawn_specials[anchor] = {"organ": rorg, "special": "rainbow"}
			specials_created_now.append({"pos": anchor, "special": "rainbow"})
		elif rlen == 4:
			var anchor4 := _pick_special_anchor(rcells, swap_a, swap_b, spawn_specials)
			var sp_kind := "line_h" if raxis == "h" else "line_v"
			spawn_specials[anchor4] = {"organ": rorg, "special": sp_kind}
			specials_created_now.append({"pos": anchor4, "special": sp_kind})

	var blast_info := _expand_special_blasts_safe(clear_map, spawn_specials)
	var lb := int(blast_info.get("line_blasts", 0))
	var rb := int(blast_info.get("rainbow_blasts", 0))
	var step_cleared := clear_map.size()

	var total_mult := _register_combo_and_fever(step_cleared, spawn_specials.size(), lb + rb)
	var step_pts := int(round(float(step_cleared * 48 + spawn_specials.size() * 90 + lb * 140) * total_mult))
	score += step_pts

	if not _sync_turn_acc.is_empty():
		_sync_turn_acc["total_cleared"] = int(_sync_turn_acc.get("total_cleared", 0)) + step_cleared
		(_sync_turn_acc["specials_created"] as Array).append_array(specials_created_now)
		_sync_turn_acc["line_blasts"] = int(_sync_turn_acc.get("line_blasts", 0)) + lb
		_sync_turn_acc["rainbow_blasts"] = int(_sync_turn_acc.get("rainbow_blasts", 0)) + rb
		_sync_turn_acc["score_gained"] = int(_sync_turn_acc.get("score_gained", 0)) + step_pts
		_sync_turn_acc["cascades"] = int(_sync_turn_acc.get("cascades", 0)) + 1

	var banner_str := ""
	var banner_c := Color(1.0, 0.86, 0.28)
	if lb > 0:
		banner_str = _loc_tr("SWAP_BANNER_LINE")
		banner_c = Color(0.38, 0.98, 0.88)
	elif combo_chain >= 2:
		banner_str = _loc_tr("SWAP_BANNER_CASCADE", {"combo": combo_chain})

	_check_wave_advance()
	_emit_hud()

	var sfx_ev := "match_large" if (step_cleared >= 5 or combo_chain >= 2) else "match_small"
	var pitch := minf(1.42, 1.0 + float(maxi(0, combo_chain - 1)) * 0.08)

	_begin_shatter_batch(
		clear_map,
		spawn_specials,
		blast_info.get("line_beams", []),
		Vector2i(-1, -1),
		[],
		step_pts,
		banner_str,
		banner_c,
		sfx_ev,
		pitch,
		false
	)
	return true


func _pick_special_anchor(rcells: Array, swap_a: Vector2i, swap_b: Vector2i, existing: Dictionary) -> Vector2i:
	if swap_b in rcells and not existing.has(swap_b):
		return swap_b
	if swap_a in rcells and not existing.has(swap_a):
		return swap_a
	for p in rcells:
		if not existing.has(p):
			return p
	return rcells[0]


static func _is_gravity_barrier(cell: Dictionary) -> bool:
	var st := str(cell.get("state", "idle"))
	return st == "swapping" or st == "bouncing" or st == "shattering"


static func _compute_visual_fall_row(cell: Dictionary, target_r: int) -> float:
	if str(cell.get("state", "idle")) != "falling":
		return float(target_r)
	var dur := maxf(0.01, float(cell.get("duration", FALL_DURATION)))
	var t := clampf(float(cell.get("elapsed", 0.0)) / dur, 0.0, 1.0)
	var sr := float(cell.get("fall_from_row", float(target_r)))
	if t >= 0.76:
		return float(target_r)
	var ft := clampf(t / 0.76, 0.0, 1.0)
	var g_ease := 1.0 - pow(1.0 - ft, 2.2)
	return lerpf(sr, float(target_r), g_ease)


func apply_gravity_and_refill() -> void:
	_step_column_gravity(true)


func _step_column_gravity(force_instant_idle: bool = false) -> bool:
	# Invariant #2: Segmented column barrier gravity!
	# Cells in "swapping"/"bouncing"/"shattering" act as temporary pinned barriers.
	# Within each unpinned vertical segment, tiles slide smoothly down and top-connected empty slots refill!
	var any_started := false
	for c in range(COLS):
		var seg_bottom := ROWS - 1
		while seg_bottom >= 0:
			if _is_gravity_barrier(grid[seg_bottom][c]):
				seg_bottom -= 1
				continue
			var seg_top := seg_bottom
			while seg_top > 0 and not _is_gravity_barrier(grid[seg_top - 1][c]):
				seg_top -= 1

			# Check if this segment actually has any empty slot before re-packing
			var has_hole := false
			for check_r in range(seg_top, seg_bottom + 1):
				var cc: Dictionary = grid[check_r][c]
				if str(cc.get("organ", "")) == "" and str(cc.get("special", "")) == "":
					has_hole = true
					break

			if has_hole:
				var write_r := seg_bottom
				for read_r in range(seg_bottom, seg_top - 1, -1):
					var cell: Dictionary = grid[read_r][c]
					var has_tile := str(cell.get("organ", "")) != "" or str(cell.get("special", "")) == "rainbow"
					if not has_tile:
						continue
					if write_r != read_r:
						var vis_start := _compute_visual_fall_row(cell, read_r)
						var moved := cell.duplicate(true)
						if force_instant_idle:
							moved["state"] = "idle"
							moved["elapsed"] = 0.0
							moved["duration"] = 0.0
							moved["fall_from_row"] = float(write_r)
						else:
							var dist := maxf(0.5, float(write_r) - vis_start)
							moved["state"] = "falling"
							moved["elapsed"] = 0.0
							moved["duration"] = _dur(FALL_DURATION * clampf(sqrt(dist) * 0.62, 0.72, 1.32))
							moved["fall_from_row"] = vis_start
							moved["land_sfx_ok"] = (write_r == seg_bottom)
							any_started = true
						grid[write_r][c] = moved
						grid[read_r][c] = _make_cell("", "", read_r)
					write_r -= 1

				# Refill from above row 0 ONLY if this segment reaches the top of the board!
				if seg_top == 0 and write_r >= 0:
					var spawn_count := write_r + 1
					for fill_r in range(write_r, -1, -1):
						var spawned_org := _roll_organ()
						var start_vis := float(fill_r - spawn_count) - 0.35
						var new_c := _make_cell(spawned_org, "", fill_r)
						if not force_instant_idle:
							var dist_s := maxf(0.8, float(fill_r) - start_vis)
							new_c["state"] = "falling"
							new_c["elapsed"] = 0.0
							new_c["duration"] = _dur(FALL_DURATION * clampf(sqrt(dist_s) * 0.58, 0.80, 1.35))
							new_c["fall_from_row"] = start_vis
							new_c["land_sfx_ok"] = (fill_r == write_r)
							any_started = true
						grid[fill_r][c] = new_c

			seg_bottom = seg_top - 1

	return any_started


func _check_wave_advance() -> int:
	if score < wave_target_score or awaiting_next_level:
		return 0

	if pause_on_level_complete:
		var cleared_w := wave
		var next_w := cleared_w + 1
		var rem_bonus := maxi(0, moves_left) * 20
		score += rem_bonus
		awaiting_next_level = true
		selected_cell = Vector2i(-1, -1)
		hint_pair.clear()
		_reset_drag_state()
		if not _sync_turn_acc.is_empty():
			_sync_turn_acc["waves_gained"] = int(_sync_turn_acc.get("waves_gained", 0)) + 1
		_play_sfx("victory")
		_play_sfx("star_pop", 1.15)
		if is_instance_valid(_vfx) and not _suppress_live_fx:
			_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_WAVE", {"wave": next_w}), Color(0.32, 0.98, 0.62))
			_vfx.spawn_confetti_burst(Rect2(board_origin, board_pixel_size))
		var next_moves := _stage_moves_for_wave(next_w)
		var next_target := score + _stage_delta_for_wave(next_w)
		level_completed.emit(cleared_w, score, next_w, {
			"mode": "swap",
			"next_moves": next_moves,
			"next_colors": _active_organ_count(next_w),
			"next_target": next_target
		})
		return 1

	# v4.2.0: single-level advance (no multi-level skipping, no +10 move stacking).
	var waves_gained := 1
	var first_cleared := wave
	wave += 1
	moves_left = _stage_moves_for_wave(wave)
	wave_start_score = score
	wave_target_score = score + _stage_delta_for_wave(wave)
	invalid_swaps_this_wave = 0

	if waves_gained > 0:
		if not _sync_turn_acc.is_empty():
			_sync_turn_acc["waves_gained"] = int(_sync_turn_acc.get("waves_gained", 0)) + waves_gained
		_play_sfx("victory")
		_play_sfx("star_pop", 1.15)
		if is_instance_valid(_vfx) and not _suppress_live_fx:
			_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_WAVE", {"wave": wave}), Color(0.32, 0.98, 0.62))
			_vfx.spawn_confetti_burst(Rect2(board_origin, board_pixel_size))
		level_completed.emit(first_cleared, score, wave, {
			"mode": "swap",
			"next_moves": moves_left,
			"next_colors": _active_organ_count(wave),
			"next_target": wave_target_score
		})
	return waves_gained


func advance_to_next_level() -> void:
	if is_game_over:
		return
	awaiting_next_level = false
	wave += 1
	moves_left = _stage_moves_for_wave(wave)
	wave_start_score = score
	wave_target_score = score + _stage_delta_for_wave(wave)
	invalid_swaps_this_wave = 0
	selected_cell = Vector2i(-1, -1)
	hint_pair.clear()
	_active_swaps.clear()
	_active_beams.clear()
	_shatter_groups.clear()
	_reset_drag_state()
	_init_empty_grid()
	populate_board_no_initial_matches()
	ensure_playable_or_reshuffle()
	_play_sfx("level_transition")
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _on_board_settled_checks() -> void:
	# Invariant #5: Never reshuffle or end game until ALL concurrent swaps, shatters & falls settle!
	if not is_board_completely_idle():
		return
	if _detect_and_start_idle_matches():
		return

	_check_wave_advance()
	if awaiting_next_level:
		_emit_hud()
		return

	var did_reshuf := ensure_playable_or_reshuffle()
	if did_reshuf and not _sync_turn_acc.is_empty():
		_sync_turn_acc["reshuffled"] = true

	if moves_left <= 0 and not is_game_over:
		_trigger_game_over("SWAP_REASON_MOVES")

	_emit_hud()


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	moves_left = maxi(moves_left, 0) + 6
	var plain_idle: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var cd := get_cell(p)
			if str(cd.get("organ", "")) != "" and str(cd.get("special", "")) == "":
				plain_idle.append(p)
	if not plain_idle.is_empty():
		var lucky: Vector2i = plain_idle[rng.randi_range(0, plain_idle.size() - 1)]
		grid[lucky.y][lucky.x]["special"] = "rainbow"
	ensure_playable_or_reshuffle()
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
	_haptic(40)
	game_over.emit(score, wave, reason_key, {
		"total_swaps": total_swaps,
		"specials_triggered": specials_triggered,
		"reshuffle_count": reshuffle_count,
		"fever_triggers": fever_triggers,
		"max_combo_chain": max_combo_chain
	})


func _emit_hud() -> void:
	var sub := _loc_tr("SWAP_LEVEL_STATUS", {
		"wave": wave,
		"moves": moves_left,
		"score": score,
		"target": wave_target_score
	})
	var span := maxi(1, wave_target_score - wave_start_score)
	var prog := clampf(float(score - wave_start_score) / float(span), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, prog)


func advance_animations(delta: float) -> void:
	if delta <= 0.0:
		return
	# Invariant #6: Sub-step deltas into <= MAX_SIM_STEP slices so large steps never skip states!
	var rem := delta
	while rem > 0.00001:
		var dt := minf(rem, MAX_SIM_STEP)
		_step_simulation(dt)
		rem -= dt

	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _step_simulation(dt: float) -> void:
	_anim_time += dt
	var any_state_finished := false

	# 1. Speed-Combo Window & Fever Mode Timers
	if combo_window_timer > 0.0:
		combo_window_timer = maxf(0.0, combo_window_timer - dt)
		if combo_window_timer <= 0.0:
			combo_chain = 0

	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - dt)
		if fever_timer <= 0.0:
			_set_fever_audio(false)

	# 2. Visual Beam Overlays & Shatter Group Bursts
	for i in range(_active_beams.size() - 1, -1, -1):
		_active_beams[i]["elapsed"] = float(_active_beams[i]["elapsed"]) + dt
		if float(_active_beams[i]["elapsed"]) >= float(_active_beams[i]["duration"]):
			_active_beams.remove_at(i)

	for i in range(_shatter_groups.size() - 1, -1, -1):
		var sg: Dictionary = _shatter_groups[i]
		sg["elapsed"] = float(sg["elapsed"]) + dt
		var gd := maxf(0.01, float(sg["duration"]))
		if not bool(sg["fired"]) and (float(sg["elapsed"]) / gd) >= 0.34:
			sg["fired"] = true
			_fire_shatter_group_vfx(sg)
		if float(sg["elapsed"]) >= gd:
			_shatter_groups.remove_at(i)

	# 3. Active Concurrent Swaps & Invalid Bounces
	var finished_swaps: Array[Dictionary] = []
	for i in range(_active_swaps.size() - 1, -1, -1):
		var sw: Dictionary = _active_swaps[i]
		sw["elapsed"] = float(sw["elapsed"]) + dt
		if float(sw["elapsed"]) >= float(sw["duration"]):
			finished_swaps.append(sw)
			_active_swaps.remove_at(i)

	for sw in finished_swaps:
		any_state_finished = true
		var pa: Vector2i = sw["pos_a"]
		var pb: Vector2i = sw["pos_b"]
		var ph := str(sw.get("phase", ""))
		if ph == "bounce":
			if is_in_bounds(pa) and str(grid[pa.y][pa.x].get("state", "")) == "bouncing":
				grid[pa.y][pa.x]["state"] = "idle"
			if is_in_bounds(pb) and str(grid[pb.y][pb.x].get("state", "")) == "bouncing":
				grid[pb.y][pb.x]["state"] = "idle"
		elif ph == "swap":
			if is_in_bounds(pa) and str(grid[pa.y][pa.x].get("state", "")) == "swapping":
				grid[pa.y][pa.x]["state"] = "idle"
			if is_in_bounds(pb) and str(grid[pb.y][pb.x].get("state", "")) == "swapping":
				grid[pb.y][pb.x]["state"] = "idle"

			var mode := str(sw.get("mode", "normal"))
			if mode == "rainbow":
				_start_rainbow_shatter(pa, pb, sw["tile_from_a"], sw["tile_from_b"])
			elif mode == "double_line":
				_start_double_line_shatter(pb)
			else:
				var did_match := _detect_and_start_idle_matches(pa, pb)
				if not did_match:
					# Invariant #4: Fair move refund if another concurrent blast cleared the 3rd partner mid-glide!
					moves_left += 1
					_emit_hud()

	# 4. Per-Cell Shattering & Falling Progression
	var any_landed := false
	var any_shatter_ended := false
	var played_land_sfx_this_step := false
	if grid.size() == ROWS:
		for r in range(ROWS):
			for c in range(COLS):
				var cell: Dictionary = grid[r][c]
				var st := str(cell.get("state", "idle"))
				if st == "shattering":
					cell["elapsed"] = float(cell["elapsed"]) + dt
					if float(cell["elapsed"]) >= float(cell["duration"]):
						var forge: Dictionary = cell.get("forge_special", {})
						if not forge.is_empty():
							grid[r][c] = _make_cell(str(forge.get("organ", "heart")), str(forge.get("special", "")), r)
						else:
							grid[r][c] = _make_cell("", "", r)
						any_shatter_ended = true
						any_state_finished = true
				elif st == "falling":
					cell["elapsed"] = float(cell["elapsed"]) + dt
					var fdur := maxf(0.01, float(cell["duration"]))
					if bool(cell.get("land_sfx_ok", false)) and (float(cell["elapsed"]) / fdur) >= 0.78:
						cell["land_sfx_ok"] = false
						if not played_land_sfx_this_step:
							played_land_sfx_this_step = true
							_play_sfx("tile_refill", 1.06, -5.0)
					if float(cell["elapsed"]) >= fdur:
						cell["state"] = "idle"
						cell["elapsed"] = 0.0
						cell["duration"] = 0.0
						cell["fall_from_row"] = float(r)
						any_landed = true
						any_state_finished = true

	# 5. Segmented Column Gravity & Cascade Match Detection
	if any_shatter_ended or any_state_finished:
		_step_column_gravity(false)

	if any_landed:
		if _detect_and_start_idle_matches():
			pass
		else:
			_step_column_gravity(false)

	if any_state_finished and is_board_completely_idle():
		_on_board_settled_checks()

	# 6. Idle Auto-Hint Timer
	if not is_paused and not is_game_over and wave <= AUTO_HINT_MAX_WAVE and is_board_completely_idle() and is_visible_in_tree():
		_idle_timer += dt
		if _idle_timer >= AUTO_HINT_IDLE_SEC and hint_pair.is_empty():
			hint_pair = find_any_valid_swap()


func _fire_shatter_group_vfx(sg: Dictionary) -> void:
	if _suppress_live_fx:
		return
	var sfx_name := str(sg.get("sfx", "match_small"))
	var pitch := float(sg.get("pitch", 1.05))
	_play_sfx("gem_shatter", pitch)
	if sfx_name != "match_small":
		_play_sfx(sfx_name, pitch)
	var line_beams: Array = sg.get("line_beams", [])
	if not line_beams.is_empty():
		_play_sfx("endpoint_pulse", 1.10)
	_haptic(24 if sfx_name == "match_large" or sfx_name == "loop_form" else 14)

	if not is_instance_valid(_vfx):
		return
	if bool(sg.get("flash", false)):
		_vfx.spawn_screen_flash(Rect2(board_origin, board_pixel_size), Color(1.0, 0.92, 0.42), 0.30)

	var cell_map: Dictionary = sg.get("cells", {})
	var sum_px := Vector2.ZERO
	var big := cell_map.size() >= 5 or not line_beams.is_empty()
	for k in cell_map.keys():
		var cp: Vector2i = k
		var ccenter := _cell_center(cp)
		sum_px += ccenter
		var ok := str(cell_map[cp])
		_vfx.spawn_tile_burst(ccenter, ok if ok != "" else "heart", cell_px, big)
		if big or cell_map.size() <= 6:
			var ring_col: Color = ORGAN_TINTS.get(ok, Color(1.0, 0.92, 0.45))
			ring_col.a = 0.88
			_vfx.spawn_pulse_ring(ccenter, ring_col, cell_px, 0.95)

	for bm in line_beams:
		var bp: Vector2i = bm["pos"]
		_vfx.spawn_cross_beam(_cell_center(bp), Rect2(board_origin, board_pixel_size), Color(0.38, 0.98, 0.90))

	var banner_str := str(sg.get("banner", ""))
	var pts := int(sg.get("pts", 0))
	if pts > 0 and not cell_map.is_empty():
		var mid_px := sum_px / float(cell_map.size())
		if banner_str != "" and absf(mid_px.y - _board_center().y) < 78.0:
			mid_px.y = _board_center().y - 78.0
		_vfx.spawn_floating_text(mid_px, "+%d" % pts, Color(1.0, 0.94, 0.36), _fs(40))

	if banner_str != "":
		_vfx.spawn_combo_banner(_board_center(), banner_str, sg.get("banner_col", Color(1.0, 0.88, 0.30)))


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused:
		return
	advance_animations(minf(delta, 0.25))


func _reset_drag_state() -> void:
	_drag_active = false
	_drag_touch_idx = -1
	_drag_start_cell = Vector2i(-1, -1)
	_drag_live_offset = Vector2.ZERO
	_drag_neighbor_cell = Vector2i(-1, -1)


func _pixel_to_cell(px: Vector2) -> Vector2i:
	if cell_px <= 0:
		return Vector2i(-1, -1)
	var rel := px - board_origin
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	var c := int(floor(rel.x / float(cell_px)))
	var r := int(floor(rel.y / float(cell_px)))
	var p := Vector2i(c, r)
	return p if is_in_bounds(p) else Vector2i(-1, -1)


func _begin_pointer_down(pos: Vector2, touch_id: int) -> void:
	# Non-blocking concurrent touch! Player can grab ANY settled ("idle") tile immediately!
	if is_game_over or is_paused or moves_left <= 0:
		return
	var hit := _pixel_to_cell(pos)
	if not is_cell_swappable(hit):
		return
	_idle_timer = 0.0
	if selected_cell.x >= 0 and selected_cell != hit and is_cell_swappable(selected_cell):
		if absi(selected_cell.x - hit.x) + absi(selected_cell.y - hit.y) == 1:
			_reset_drag_state()
			try_swap(selected_cell, hit)
			return
	_drag_active = true
	_drag_touch_idx = touch_id
	_drag_start_cell = hit
	_drag_start_px = pos
	_drag_live_offset = Vector2.ZERO
	_drag_neighbor_cell = Vector2i(-1, -1)
	selected_cell = hit
	_play_sfx("tile_select", 1.0, -3.0)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _update_pointer_drag(pos: Vector2) -> void:
	if not _drag_active or _drag_start_cell.x < 0:
		return
	if not is_cell_swappable(_drag_start_cell):
		_reset_drag_state()
		return

	var diff: Vector2 = pos - _drag_start_px
	var dir := Vector2i.ZERO
	var axis_offset := Vector2.ZERO
	var max_pull := float(cell_px) * 0.56
	if absf(diff.x) >= absf(diff.y):
		var clamped_x := clampf(diff.x, -max_pull, max_pull)
		axis_offset = Vector2(clamped_x, diff.y * 0.14)
		if absf(diff.x) > 8.0:
			dir = Vector2i(1 if diff.x > 0.0 else -1, 0)
	else:
		var clamped_y := clampf(diff.y, -max_pull, max_pull)
		axis_offset = Vector2(diff.x * 0.14, clamped_y)
		if absf(diff.y) > 8.0:
			dir = Vector2i(0, 1 if diff.y > 0.0 else -1)

	var candidate := _drag_start_cell + dir
	if dir != Vector2i.ZERO and is_cell_swappable(candidate):
		_drag_neighbor_cell = candidate
		_drag_live_offset = axis_offset
	else:
		_drag_neighbor_cell = Vector2i(-1, -1)
		_drag_live_offset = axis_offset * 0.30

	var commit_threshold := maxf(34.0, float(cell_px) * 0.42)
	if diff.length() >= commit_threshold and dir != Vector2i.ZERO and is_cell_swappable(candidate):
		var start_c := _drag_start_cell
		try_swap(start_c, candidate)
		return

	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _end_pointer_up(pos: Vector2) -> void:
	if not _drag_active:
		_reset_drag_state()
		return
	if is_game_over or is_paused or moves_left <= 0:
		_reset_drag_state()
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return
	var diff: Vector2 = pos - _drag_start_px
	var soft_threshold := maxf(22.0, float(cell_px) * 0.24)
	var start_c := _drag_start_cell
	var neighbor_c := _drag_neighbor_cell
	if diff.length() >= soft_threshold and is_cell_swappable(start_c) and is_cell_swappable(neighbor_c):
		try_swap(start_c, neighbor_c)
		return
	_reset_drag_state()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _drag_touch_idx >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func cancel_active_gesture() -> void:
	_reset_drag_state()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func reset_touch_guard_for_test() -> void:
	_last_touch_ms = -10000
	_reset_drag_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_active_gesture()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_active_gesture()


func _input(event: InputEvent) -> void:
	if _drag_touch_idx == -1 or not is_visible_in_tree() or not is_instance_valid(_board_canvas):
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _drag_touch_idx:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * st.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_last_touch_ms = Time.get_ticks_msec()
				_end_pointer_up(local_pt)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _drag_touch_idx == -99:
			var local_pt: Vector2 = _board_canvas.get_global_transform_with_canvas().affine_inverse() * mb.position
			if not Rect2(Vector2.ZERO, _board_canvas.size).has_point(local_pt):
				_end_pointer_up(local_pt)


func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st_rel := event as InputEventScreenTouch
		if not st_rel.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if st_rel.index == _drag_touch_idx:
				_end_pointer_up(st_rel.position)
			return
	elif event is InputEventMouseButton:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT and not mb_rel.pressed:
			if not _is_recent_touch() and _drag_touch_idx == -99:
				_end_pointer_up(mb_rel.position)
			return

	if is_game_over or is_paused or awaiting_next_level or moves_left <= 0:
		return

	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _drag_touch_idx != -1:
				_reset_drag_state()
			_begin_pointer_down(st.position, st.index)
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if _drag_active and sd.index == _drag_touch_idx:
			_update_pointer_drag(sd.position)
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _drag_touch_idx != -1:
				_reset_drag_state()
			_begin_pointer_down(event.position, -99)
	elif not _is_recent_touch() and event is InputEventMouseMotion and _drag_active and _drag_touch_idx == -99:
		_update_pointer_drag(event.position)


func _on_resized() -> void:
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	if not is_instance_valid(_board_canvas):
		return
	var avail := _board_canvas.size
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(980.0, 1280.0)
	var fever_strip_h := 64.0
	var usable_w := maxf(210.0, avail.x - 12.0)
	var usable_h := maxf(270.0, avail.y - 20.0 - fever_strip_h)
	cell_px = maxi(30, int(floor(minf(usable_w / float(COLS), usable_h / float(ROWS)))))
	board_pixel_size = Vector2(float(cell_px * COLS), float(cell_px * ROWS))
	var total_block_h := fever_strip_h + board_pixel_size.y
	var start_y := maxf(10.0, floor((avail.y - total_block_h) * 0.5))
	board_origin = Vector2(
		floor((avail.x - board_pixel_size.x) * 0.5),
		start_y + fever_strip_h
	)
	_fever_bar_rect = Rect2(
		Vector2(board_origin.x - 8.0, start_y + 2.0),
		Vector2(board_pixel_size.x + 16.0, 50.0)
	)


func _cell_top_left(pos: Vector2i) -> Vector2:
	return board_origin + Vector2(float(pos.x * cell_px), float(pos.y * cell_px))


func _cell_center(pos: Vector2i) -> Vector2:
	return _cell_top_left(pos) + Vector2(float(cell_px) * 0.5, float(cell_px) * 0.5)


func _board_center() -> Vector2:
	return board_origin + board_pixel_size * 0.5


static func _smoothstep01(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _draw_single_tile(center: Vector2, cell: Dictionary, scale_v: Vector2, alpha: float, happy: bool, elevated_shadow: bool = false, glow_flash: float = 0.0) -> void:
	var org := str(cell.get("organ", ""))
	var sp := str(cell.get("special", ""))
	if org == "" and sp == "":
		return

	if elevated_shadow:
		_board_canvas.draw_circle(center + Vector2(0.0, float(cell_px) * 0.10), float(cell_px) * 0.42 * scale_v.x, Color(0.01, 0.06, 0.08, 0.36 * alpha))

	var base_sz := float(cell_px) * 0.92
	var draw_sz := Vector2(base_sz * scale_v.x, base_sz * scale_v.y)
	var draw_tl := center - draw_sz * 0.5

	if sp == "rainbow":
		var r_rad := float(cell_px) * 0.45 * maxf(scale_v.x, scale_v.y)
		_board_canvas.draw_circle(center, r_rad, Color(1.0, 0.90, 0.30, 0.44 * alpha))
		for i in range(6):
			var a0 := _anim_time * 2.6 + float(i) * (TAU / 6.0)
			var orb_col := Color.from_hsv(fmod(float(i) / 6.0 + _anim_time * 0.25, 1.0), 0.78, 1.0, 0.94 * alpha)
			_board_canvas.draw_arc(center, r_rad, a0, a0 + 0.78, 10, orb_col, 5.5)
		var rb_tex: Texture2D = _textures.get("bloom", _textures.get(org + "_happy", null))
		if rb_tex != null:
			_board_canvas.draw_texture_rect(rb_tex, Rect2(draw_tl, draw_sz), false, Color(1.0, 1.0, 1.0, alpha))
		return

	if sp == "line_h":
		var pulse_w := 14.0 + 4.0 * sin(_anim_time * 8.0)
		var band_h := Rect2(Vector2(center.x - float(cell_px) * 0.46, center.y - pulse_w * 0.5), Vector2(float(cell_px) * 0.92, pulse_w))
		_board_canvas.draw_rect(band_h, Color(0.28, 0.98, 0.96, 0.76 * alpha), true)
		_board_canvas.draw_rect(Rect2(draw_tl, draw_sz), Color(0.42, 1.0, 0.96, 0.95 * alpha), false, 4.0)
	elif sp == "line_v":
		var pulse_wv := 14.0 + 4.0 * sin(_anim_time * 8.0)
		var band_v := Rect2(Vector2(center.x - pulse_wv * 0.5, center.y - float(cell_px) * 0.46), Vector2(pulse_wv, float(cell_px) * 0.92))
		_board_canvas.draw_rect(band_v, Color(1.0, 0.86, 0.26, 0.76 * alpha), true)
		_board_canvas.draw_rect(Rect2(draw_tl, draw_sz), Color(1.0, 0.90, 0.36, 0.95 * alpha), false, 4.0)

	var key := (org + "_happy") if (happy and _textures.has(org + "_happy")) else org
	var tex: Texture2D = _textures.get(key, _textures.get(org, null))
	if tex != null:
		var mod := Color(1.0 + glow_flash * 0.65, 1.0 + glow_flash * 0.60, 1.0 + glow_flash * 0.45, alpha)
		_board_canvas.draw_texture_rect(tex, Rect2(draw_tl, draw_sz), false, mod)

	if glow_flash > 0.02:
		_board_canvas.draw_circle(center, float(cell_px) * 0.46 * scale_v.x, Color(1.0, 0.96, 0.68, 0.42 * glow_flash * alpha))
		_board_canvas.draw_arc(center, float(cell_px) * 0.47 * scale_v.x, 0.0, TAU, 24, Color(1.0, 1.0, 0.88, 0.92 * glow_flash * alpha), 4.5)


func _draw_shatter_shockwave(center: Vector2, organ: String, shatter_progress: float) -> void:
	var p := clampf(shatter_progress, 0.0, 1.0)
	var fade := 1.0 - p
	var tint: Color = ORGAN_TINTS.get(organ, Color(1.0, 0.90, 0.40))
	var r_outer := float(cell_px) * lerpf(0.24, 0.72, sqrt(p))
	var r_inner := float(cell_px) * lerpf(0.12, 0.50, p)
	_board_canvas.draw_circle(center, r_inner, Color(1.0, 0.98, 0.80, 0.36 * fade * fade))
	_board_canvas.draw_arc(center, r_outer, 0.0, TAU, 28, Color(tint.r, tint.g, tint.b, 0.95 * fade), 6.0 * fade + 1.5)
	_board_canvas.draw_arc(center, r_inner, 0.0, TAU, 24, Color(1.0, 0.98, 0.86, 0.88 * fade), 4.0 * fade + 1.0)

	for i in range(8):
		var ang := float(i) * (TAU / 8.0) + p * 0.65
		var dist := float(cell_px) * lerpf(0.14, 0.66, sin(p * PI * 0.5))
		var shard_pos := center + Vector2(cos(ang), sin(ang)) * dist
		var shard_r := maxf(2.5, float(cell_px) * 0.075 * fade)
		_board_canvas.draw_circle(shard_pos, shard_r + 1.5, Color(1.0, 1.0, 1.0, 0.85 * fade))
		_board_canvas.draw_circle(shard_pos, shard_r, Color(tint.r, tint.g, tint.b, 0.95 * fade))


func _draw_fever_and_combo_strip() -> void:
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
		if combo_chain >= 2 and combo_window_timer > 0.0:
			var right_txt := _loc_tr("SPEED_COMBO_TAG", {"combo": combo_chain})
			_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x + 18.0, text_y), left_txt, HORIZONTAL_ALIGNMENT_LEFT, _fever_bar_rect.size.x * 0.58, fs_strip, 5, Color(0.02, 0.10, 0.12, 0.92))
			_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x + 18.0, text_y), left_txt, HORIZONTAL_ALIGNMENT_LEFT, _fever_bar_rect.size.x * 0.58, fs_strip, Color(0.92, 1.0, 0.96))
			_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), right_txt, HORIZONTAL_ALIGNMENT_RIGHT, _fever_bar_rect.size.x - 18.0, fs_strip, 6, Color(0.08, 0.04, 0.01, 0.95))
			_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), right_txt, HORIZONTAL_ALIGNMENT_RIGHT, _fever_bar_rect.size.x - 18.0, fs_strip, Color(1.0, 0.90, 0.32))
		else:
			_board_canvas.draw_string_outline(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), left_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, 5, Color(0.02, 0.10, 0.12, 0.92))
			_board_canvas.draw_string(_font_bold, Vector2(_fever_bar_rect.position.x, text_y), left_txt, HORIZONTAL_ALIGNMENT_CENTER, _fever_bar_rect.size.x, fs_strip, Color(0.92, 1.0, 0.96))


func _draw_board_canvas() -> void:
	if board_pixel_size.x <= 0.0:
		_recompute_geometry()

	_draw_fever_and_combo_strip()

	# Outer 3D Tray + Fever Golden Pulse Aura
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

	# 1. 3D Frosted Glass Cells with Specular Sheen
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var crect := Rect2(_cell_top_left(p) + Vector2(2.5, 2.5), Vector2(cell_px - 5.0, cell_px - 5.0))
			var is_even := ((c + r) % 2) == 0
			var sb_cell := _sb_cell_even if is_even else _sb_cell_odd
			if sb_cell != null:
				_board_canvas.draw_style_box(sb_cell, crect)
			var sheen := Rect2(crect.position + Vector2(3.0, 2.5), Vector2(crect.size.x - 6.0, crect.size.y * 0.32))
			_board_canvas.draw_rect(sheen, Color(1.0, 1.0, 1.0, 0.10 if is_even else 0.16), true)

			if p in hint_pair and is_cell_swappable(p):
				var h_alpha := 0.48 + 0.34 * sin(_anim_time * 6.5)
				_board_canvas.draw_rect(crect.grow(1.5), Color(1.0, 0.92, 0.30, h_alpha), false, 5.0)
			if p == selected_cell and is_cell_swappable(p):
				_board_canvas.draw_rect(crect.grow(1.5), Color(0.36, 1.0, 0.82, 0.95), false, 5.5)

	# 2. Render Idle & Falling Tiles (per-cell independent!)
	var dragged_cell := _drag_start_cell if _drag_active else Vector2i(-1, -1)
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if p == dragged_cell:
				continue
			var cell: Dictionary = grid[r][c]
			var st := str(cell.get("state", "idle"))
			if st == "swapping" or st == "bouncing" or st == "shattering":
				continue

			if st == "falling":
				var fdur := maxf(0.01, float(cell.get("duration", FALL_DURATION)))
				var ft_all := clampf(float(cell.get("elapsed", 0.0)) / fdur, 0.0, 1.0)
				var cur_r := _compute_visual_fall_row(cell, r)
				var sc_fall := Vector2.ONE
				if ft_all < 0.76:
					sc_fall = Vector2(0.95, 1.06)
				else:
					var lt := (ft_all - 0.76) / 0.24
					var squash := sin(lt * PI) * 0.12
					sc_fall = Vector2(1.0 + squash, 1.0 - squash)
				var draw_c := board_origin + Vector2((float(c) + 0.5) * float(cell_px), (cur_r + 0.5) * float(cell_px))
				var vis_alpha := clampf((draw_c.y - (board_origin.y - float(cell_px) * 0.35)) / (float(cell_px) * 0.55), 0.0, 1.0)
				if vis_alpha > 0.02:
					_draw_single_tile(draw_c, cell, sc_fall, vis_alpha, is_fever_active())
				continue

			# st == "idle"
			var offset := Vector2.ZERO
			var sc_idle := Vector2.ONE
			if _drag_active and p == _drag_neighbor_cell:
				offset = -_drag_live_offset * 0.34
				sc_idle = Vector2.ONE * 0.96
			elif not _is_reduce_motion():
				var ph := _anim_time * (5.6 if is_fever_active() else 4.6) + float(c) * 0.62 + float(r) * 0.44
				offset.y = -absf(sin(ph)) * (5.0 if is_fever_active() else 3.8)
				var br := 1.0 + 0.042 * sin(ph * 1.28)
				sc_idle = Vector2(br, 2.0 - br)

			var happy := is_fever_active() or (p == selected_cell) or (str(cell.get("special", "")) != "") or (p in hint_pair) or (p == _drag_neighbor_cell)
			if p == selected_cell:
				sc_idle *= 1.08
			_draw_single_tile(_cell_center(p) + offset, cell, sc_idle, 1.0, happy, p == selected_cell)

	# 3. Render Active Laser Beams & Rainbow Lightning Arcs
	for bm_grp in _active_beams:
		var bdur := maxf(0.01, float(bm_grp["duration"]))
		var bt_beam := clampf(float(bm_grp["elapsed"]) / bdur, 0.0, 1.0)
		var beam_alpha := sin(bt_beam * PI)
		for bm in bm_grp.get("line_beams", []):
			var bp: Vector2i = bm["pos"]
			var baxis := str(bm["axis"])
			var bc := _cell_center(bp)
			if baxis == "h":
				var h_thick := float(cell_px) * (0.28 + 0.30 * beam_alpha)
				var h_rect := Rect2(Vector2(board_origin.x, bc.y - h_thick * 0.5), Vector2(board_pixel_size.x, h_thick))
				_board_canvas.draw_rect(h_rect, Color(0.28, 1.0, 0.94, 0.48 * beam_alpha), true)
				_board_canvas.draw_line(Vector2(board_origin.x, bc.y), Vector2(board_origin.x + board_pixel_size.x, bc.y), Color(1.0, 1.0, 1.0, 0.92 * beam_alpha), 8.0)
			else:
				var v_thick := float(cell_px) * (0.28 + 0.30 * beam_alpha)
				var v_rect := Rect2(Vector2(bc.x - v_thick * 0.5, board_origin.y), Vector2(v_thick, board_pixel_size.y))
				_board_canvas.draw_rect(v_rect, Color(1.0, 0.90, 0.30, 0.48 * beam_alpha), true)
				_board_canvas.draw_line(Vector2(bc.x, board_origin.y), Vector2(bc.x, board_origin.y + board_pixel_size.y), Color(1.0, 1.0, 1.0, 0.92 * beam_alpha), 8.0)

		var rb_orig: Vector2i = bm_grp.get("rainbow_origin", Vector2i(-1, -1))
		if is_in_bounds(rb_orig):
			var ro_px := _cell_center(rb_orig)
			for rt in bm_grp.get("rainbow_targets", []):
				var rt_px := _cell_center(rt)
				_board_canvas.draw_line(ro_px, rt_px, Color(1.0, 0.92, 0.34, 0.65 * beam_alpha), 9.0)
				_board_canvas.draw_line(ro_px, rt_px, Color(1.0, 1.0, 1.0, 0.95 * beam_alpha), 4.0)

	# 4. Render Shattering Tiles (Stage 1 golden swell -> Stage 2 double shockwave + special bloom!)
	for r in range(ROWS):
		for c in range(COLS):
			var cell: Dictionary = grid[r][c]
			if str(cell.get("state", "idle")) != "shattering":
				continue
			var cp := Vector2i(c, r)
			var cc := _cell_center(cp)
			var sdur := maxf(0.01, float(cell.get("duration", SHATTER_DURATION)))
			var t := clampf(float(cell.get("elapsed", 0.0)) / sdur, 0.0, 1.0)
			var morg := str(cell.get("organ", "heart"))
			if t < 0.36:
				var st := _smoothstep01(t / 0.36)
				var sc := lerpf(1.0, 1.30, st)
				_draw_single_tile(cc, cell, Vector2(sc, sc), 1.0, true, true, st)
			else:
				var bt := clampf((t - 0.36) / 0.64, 0.0, 1.0)
				var shrink := lerpf(1.30, 0.0, bt * bt)
				var fade_a := clampf(1.0 - bt * 1.15, 0.0, 1.0)
				if fade_a > 0.02:
					_draw_single_tile(cc, cell, Vector2(shrink, shrink), fade_a, true, false, 1.0 - bt)
				_draw_shatter_shockwave(cc, morg, bt)

			var forge: Dictionary = cell.get("forge_special", {})
			if not forge.is_empty() and t >= 0.32:
				var bt_sp := _smoothstep01((t - 0.32) / 0.68)
				var sp_scale := lerpf(0.35, 1.16, minf(1.0, bt_sp * 1.35))
				if bt_sp > 0.74:
					sp_scale = lerpf(1.16, 1.0, (bt_sp - 0.74) / 0.26)
				_draw_single_tile(cc, forge, Vector2(sp_scale, sp_scale), bt_sp, true, true, 1.0 - bt_sp)

	# 5. Render Concurrent Swapping & Bouncing Pairs (multiple pairs can glide simultaneously!)
	for sw in _active_swaps:
		var pa: Vector2i = sw["pos_a"]
		var pb: Vector2i = sw["pos_b"]
		var sw_dur := maxf(0.01, float(sw["duration"]))
		var t_sw := clampf(float(sw["elapsed"]) / sw_dur, 0.0, 1.0)
		var tile_a: Dictionary = sw["tile_from_a"]
		var tile_b: Dictionary = sw["tile_from_b"]
		var ph_sw := str(sw.get("phase", "swap"))

		if ph_sw == "bounce":
			var wave_amp := sin(t_sw * PI)
			var sq := 1.0 + 0.08 * sin(t_sw * TAU)
			var off_a := Vector2(pb - pa) * float(cell_px) * 0.46 * wave_amp
			var off_b := Vector2(pa - pb) * float(cell_px) * 0.46 * wave_amp
			_draw_single_tile(_cell_center(pa) + off_a, tile_a, Vector2(sq, 2.0 - sq), 1.0, false)
			_draw_single_tile(_cell_center(pb) + off_b, tile_b, Vector2(sq, 2.0 - sq), 1.0, false)
		else:
			var start_off_a: Vector2 = sw.get("start_offset_a", Vector2.ZERO)
			var ease_t := _smoothstep01(t_sw)
			var ca_start := _cell_center(pa) + start_off_a
			var cb_start := _cell_center(pb)
			var ca_end := _cell_center(pb)
			var cb_end := _cell_center(pa)
			var perp := Vector2(-(cb_end - ca_end).y, (cb_end - ca_end).x).normalized() * float(cell_px) * 0.15 * sin(t_sw * PI)

			var pos_b_now := cb_start.lerp(cb_end, ease_t) - perp * 0.65
			var sc_b := 1.0 - 0.06 * sin(t_sw * PI)
			_draw_single_tile(pos_b_now, tile_b, Vector2(sc_b, sc_b), 1.0, true, false)

			var pos_a_now := ca_start.lerp(ca_end, ease_t) + perp
			var sc_a := 1.0 + 0.18 * sin(t_sw * PI)
			_draw_single_tile(pos_a_now, tile_a, Vector2(sc_a, sc_a), 1.0, true, true, 0.28 * sin(t_sw * PI))

	# 6. Draw Foreground Live Finger-Follow Tile on Top!
	if is_in_bounds(dragged_cell) and is_cell_swappable(dragged_cell):
		var d_cell := get_cell(dragged_cell)
		var pull_ratio := clampf(_drag_live_offset.length() / maxf(1.0, float(cell_px) * 0.45), 0.0, 1.0)
		var lift_sc := 1.12 + 0.06 * pull_ratio
		_draw_single_tile(_cell_center(dragged_cell) + _drag_live_offset, d_cell, Vector2(lift_sc, lift_sc), 1.0, true, true, 0.22 * pull_ratio)
