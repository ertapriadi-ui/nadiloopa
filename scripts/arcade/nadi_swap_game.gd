class_name NadiSwapGame
extends Control
## Nadi Swap (7x9 3D Organ Match-3 Swap Arcade Mode — v3.2.0 Silky Choreography & XL Edition):
## Live finger-follow drag, smooth curved tile-swap animation, unmistakable two-stage shatter bursts,
## smooth gravity cascade drops with jelly landing, Match-4 Line Blaster, Match-5 Harmony Rainbow,
## 3D frosted glass cells, and presbyopia-friendly XL controls.

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)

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
	"care": "res://assets/sprites/tiles/special_care.png"
}

const SWAP_DURATION: float = 0.24
const BOUNCE_DURATION: float = 0.32
const SHATTER_DURATION: float = 0.30
const FALL_DURATION: float = 0.26

var grid: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var moves_left: int = 20
var wave_start_score: int = 0
var wave_target_score: int = 1600
var total_swaps: int = 0
var specials_triggered: int = 0
var reshuffle_count: int = 0
var is_game_over: bool = false
var is_paused: bool = false
var force_animate_in_tests: bool = false

# Selection, hint, live drag & staged animation choreography
var selected_cell: Vector2i = Vector2i(-1, -1)
var hint_pair: Array[Vector2i] = []
var _idle_timer: float = 0.0
var _anim_time: float = 0.0

var _bounce_a: Vector2i = Vector2i(-1, -1)
var _bounce_b: Vector2i = Vector2i(-1, -1)
var _bounce_timer: float = 0.0

var _anim_queue: Array[Dictionary] = []
var _recording_anim: bool = false
var _pending_game_over_reason: String = ""

# Geometry & 3D Glass Styles
var cell_px: int = 96
var board_origin: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO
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


func is_animating() -> bool:
	return not _anim_queue.is_empty()


func get_active_anim_phase() -> String:
	if not _anim_queue.is_empty():
		return str(_anim_queue[0].get("phase", ""))
	if _bounce_timer > 0.0:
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


func setup_game(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	score = 0
	wave = 1
	moves_left = 20
	wave_start_score = 0
	wave_target_score = 1600
	total_swaps = 0
	specials_triggered = 0
	reshuffle_count = 0
	is_game_over = false
	is_paused = false
	selected_cell = Vector2i(-1, -1)
	hint_pair.clear()
	_bounce_timer = 0.0
	_anim_queue.clear()
	_recording_anim = false
	_pending_game_over_reason = ""
	_reset_drag_state()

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
			row_arr.append(_empty_cell())
		grid.append(row_arr)


func _empty_cell() -> Dictionary:
	return {"organ": "", "special": ""}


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


func set_cell(pos: Vector2i, organ: String, special: String = "") -> void:
	if not is_in_bounds(pos):
		return
	grid[pos.y][pos.x] = {"organ": organ, "special": special}


func _active_organ_count() -> int:
	if wave >= 4:
		return 7
	if wave >= 2:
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
	if is_animating():
		return hint_pair
	hint_pair = find_any_valid_swap()
	if not hint_pair.is_empty():
		_play_sfx("tile_select", 1.15, -2.0)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return hint_pair


func manual_shuffle() -> bool:
	if is_game_over or is_paused or moves_left <= 0 or is_animating():
		return false
	moves_left -= 1
	_force_reshuffle()
	if moves_left <= 0:
		_trigger_game_over("SWAP_REASON_MOVES")
	_emit_hud()
	return true


func find_match_runs() -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	for r in range(ROWS):
		var c := 0
		while c < COLS:
			var cell := get_cell(Vector2i(c, r))
			var org := str(cell.get("organ", ""))
			var sp := str(cell.get("special", ""))
			if org == "" or sp == "rainbow":
				c += 1
				continue
			var end_c := c + 1
			while end_c < COLS:
				var nc := get_cell(Vector2i(end_c, r))
				if str(nc.get("organ", "")) == org and str(nc.get("special", "")) != "rainbow":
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
			if org == "" or sp == "rainbow":
				r += 1
				continue
			var end_r := r + 1
			while end_r < ROWS:
				var nc := get_cell(Vector2i(c, end_r))
				if str(nc.get("organ", "")) == org and str(nc.get("special", "")) != "rainbow":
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


func find_any_valid_swap() -> Array[Vector2i]:
	var check_dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var sp := str(get_cell(p).get("special", ""))
			for d in check_dirs:
				var np: Vector2i = p + d
				if not is_in_bounds(np):
					continue
				var nsp := str(get_cell(np).get("special", ""))
				if sp == "rainbow" or nsp == "rainbow":
					return [p, np]
				if (sp == "line_h" or sp == "line_v") and (nsp == "line_h" or nsp == "line_v"):
					return [p, np]
				_swap_raw(p, np)
				var has_m := not find_match_runs().is_empty()
				_swap_raw(p, np)
				if has_m:
					return [p, np]
	return []


func has_valid_swap() -> bool:
	return not find_any_valid_swap().is_empty()


func ensure_playable_or_reshuffle() -> bool:
	if has_valid_swap():
		return false
	_force_reshuffle()
	return true


func _force_reshuffle() -> void:
	reshuffle_count += 1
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
	if is_instance_valid(_vfx) and not _recording_anim:
		_vfx.spawn_combo_banner(_board_center(), _loc_tr("EVENT_RESHUFFLE"), Color(0.42, 0.96, 0.88))
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _swap_raw(a: Vector2i, b: Vector2i) -> void:
	var tmp: Dictionary = grid[a.y][a.x]
	grid[a.y][a.x] = grid[b.y][b.x]
	grid[b.y][b.x] = tmp


func _dur(base_sec: float) -> float:
	return base_sec * (0.55 if _is_reduce_motion() else 1.0)


func try_swap(pos_a: Vector2i, pos_b: Vector2i, instant: bool = false) -> Dictionary:
	if is_game_over or is_paused or moves_left <= 0:
		return {"valid": false, "bounced_back": false, "total_cleared": 0}
	if not instant and is_animating():
		return {"valid": false, "bounced_back": false, "total_cleared": 0, "busy": true}
	if not is_in_bounds(pos_a) or not is_in_bounds(pos_b):
		return {"valid": false, "bounced_back": false, "total_cleared": 0}
	var manhattan := absi(pos_a.x - pos_b.x) + absi(pos_a.y - pos_b.y)
	if manhattan != 1:
		return {"valid": false, "bounced_back": false, "total_cleared": 0}

	var start_drag_offset := _drag_live_offset if (_drag_start_cell == pos_a) else Vector2.ZERO
	_reset_drag_state()
	hint_pair.clear()
	selected_cell = Vector2i(-1, -1)
	_idle_timer = 0.0

	var cell_a := get_cell(pos_a).duplicate()
	var cell_b := get_cell(pos_b).duplicate()
	var sp_a := str(cell_a.get("special", ""))
	var sp_b := str(cell_b.get("special", ""))
	var animate := _should_animate(instant)
	var pre_swap_snap: Array = _clone_grid() if animate else []

	# Case 1: Harmony Rainbow (Match-5 wildcard) swap!
	if sp_a == "rainbow" or sp_b == "rainbow":
		moves_left -= 1
		total_swaps += 1
		_recording_anim = animate
		if animate:
			_anim_queue.append({
				"phase": "swap",
				"elapsed": 0.0,
				"duration": _dur(SWAP_DURATION),
				"grid": pre_swap_snap,
				"pos_a": pos_a,
				"pos_b": pos_b,
				"start_offset_a": start_drag_offset
			})
			_play_sfx("valid_release", 1.06)
		var rb_res := _resolve_rainbow_swap(pos_a, pos_b, cell_a, cell_b)
		_recording_anim = false
		_post_move_checks(rb_res, animate)
		return rb_res

	# Case 2: Double Line Blaster Cross-Blast swap!
	if (sp_a == "line_h" or sp_a == "line_v") and (sp_b == "line_h" or sp_b == "line_v"):
		moves_left -= 1
		total_swaps += 1
		_recording_anim = animate
		if animate:
			_anim_queue.append({
				"phase": "swap",
				"elapsed": 0.0,
				"duration": _dur(SWAP_DURATION),
				"grid": pre_swap_snap,
				"pos_a": pos_a,
				"pos_b": pos_b,
				"start_offset_a": start_drag_offset
			})
			_play_sfx("valid_release", 1.06)
		_swap_raw(pos_a, pos_b)
		var cross_res := _resolve_double_line_swap(pos_b)
		_recording_anim = false
		_post_move_checks(cross_res, animate)
		return cross_res

	# Case 3: Standard swap -> validate match or smooth bounce-back!
	_swap_raw(pos_a, pos_b)
	var runs := find_match_runs()
	if runs.is_empty():
		_swap_raw(pos_a, pos_b)
		_bounce_a = pos_a
		_bounce_b = pos_b
		_bounce_timer = _dur(BOUNCE_DURATION)
		_play_sfx("invalid_path", 1.0, -2.0)
		_haptic(12)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {
			"valid": false,
			"bounced_back": true,
			"total_cleared": 0,
			"specials_created": [],
			"line_blasts": 0,
			"rainbow_blasts": 0,
			"waves_gained": 0,
			"reshuffled": false,
			"score_gained": 0
		}

	moves_left -= 1
	total_swaps += 1
	_recording_anim = animate
	if animate:
		_anim_queue.append({
			"phase": "swap",
			"elapsed": 0.0,
			"duration": _dur(SWAP_DURATION),
			"grid": pre_swap_snap,
			"pos_a": pos_a,
			"pos_b": pos_b,
			"start_offset_a": start_drag_offset
		})
		_play_sfx("valid_release", 1.05, -1.5)
	var res := _resolve_matches_and_cascades(pos_a, pos_b)
	_recording_anim = false
	res["valid"] = true
	res["bounced_back"] = false
	_post_move_checks(res, animate)
	return res


func _resolve_rainbow_swap(pos_a: Vector2i, pos_b: Vector2i, cell_a: Dictionary, cell_b: Dictionary) -> Dictionary:
	_swap_raw(pos_a, pos_b)
	var rainbow_pos := pos_b if str(cell_a.get("special", "")) == "rainbow" else pos_a
	specials_triggered += 1
	var both_rainbow := str(cell_a.get("special", "")) == "rainbow" and str(cell_b.get("special", "")) == "rainbow"
	var target_organ := ""
	if not both_rainbow:
		target_organ = str(cell_b.get("organ", "")) if str(cell_a.get("special", "")) == "rainbow" else str(cell_a.get("organ", ""))
		if target_organ == "":
			target_organ = "heart"

	var clear_map: Dictionary = {pos_a: true, pos_b: true}
	var rainbow_targets: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if both_rainbow or str(get_cell(p).get("organ", "")) == target_organ:
				clear_map[p] = true
				if p != rainbow_pos:
					rainbow_targets.append(p)

	var blast_info := _expand_special_blasts(clear_map)
	var cleared_count := clear_map.size()
	var pts := int(round(float(cleared_count * 85 + 350) * _organ_mult()))
	score += pts

	if _recording_anim:
		_anim_queue.append({
			"phase": "shatter",
			"elapsed": 0.0,
			"duration": _dur(SHATTER_DURATION + 0.08),
			"burst_fired": false,
			"grid": _clone_grid(),
			"clear_map": clear_map.duplicate(),
			"spawn_specials": {},
			"line_beams": blast_info.get("line_beams", []),
			"rainbow_origin": rainbow_pos,
			"rainbow_targets": rainbow_targets,
			"score_pts": pts,
			"banner": _loc_tr("SWAP_BANNER_RAINBOW"),
			"banner_col": Color(1.0, 0.88, 0.28),
			"sfx": "loop_form",
			"flash": true
		})
	else:
		_play_sfx("loop_form", 1.08)
		_play_sfx("match_large", 1.15)
		_haptic(45)
		if is_instance_valid(_vfx):
			_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_RAINBOW"), Color(1.0, 0.88, 0.28))
			_vfx.spawn_screen_flash(Rect2(board_origin, board_pixel_size), Color(1.0, 0.92, 0.42), 0.38)
			for k in clear_map.keys():
				var cp: Vector2i = k
				_vfx.spawn_tile_burst(_cell_center(cp), target_organ if target_organ != "" else "bloom", cell_px, true)

	for k in clear_map.keys():
		var cp: Vector2i = k
		set_cell(cp, "", "")

	apply_gravity_and_refill()
	var tail_res := _resolve_matches_and_cascades(Vector2i(-1, -1), Vector2i(-1, -1))
	return {
		"valid": true,
		"bounced_back": false,
		"total_cleared": cleared_count + int(tail_res.get("total_cleared", 0)),
		"specials_created": tail_res.get("specials_created", []),
		"line_blasts": int(blast_info.get("line_blasts", 0)) + int(tail_res.get("line_blasts", 0)),
		"rainbow_blasts": 1 + int(tail_res.get("rainbow_blasts", 0)),
		"score_gained": pts + int(tail_res.get("score_gained", 0))
	}


func _resolve_double_line_swap(center_p: Vector2i) -> Dictionary:
	specials_triggered += 2
	var clear_map: Dictionary = {}
	for c in range(COLS):
		clear_map[Vector2i(c, center_p.y)] = true
	for r in range(ROWS):
		clear_map[Vector2i(center_p.x, r)] = true
	var blast_info := _expand_special_blasts(clear_map)
	var beams: Array = [{"pos": center_p, "axis": "h"}, {"pos": center_p, "axis": "v"}]
	beams.append_array(blast_info.get("line_beams", []))
	var cleared_count := clear_map.size()
	var pts := int(round(float(cleared_count * 75 + 240) * _organ_mult()))
	score += pts

	if _recording_anim:
		_anim_queue.append({
			"phase": "shatter",
			"elapsed": 0.0,
			"duration": _dur(SHATTER_DURATION + 0.05),
			"burst_fired": false,
			"grid": _clone_grid(),
			"clear_map": clear_map.duplicate(),
			"spawn_specials": {},
			"line_beams": beams,
			"rainbow_origin": Vector2i(-1, -1),
			"rainbow_targets": [],
			"score_pts": pts,
			"banner": _loc_tr("SWAP_BANNER_LINE"),
			"banner_col": Color(0.42, 0.98, 0.92),
			"sfx": "endpoint_pulse",
			"flash": false
		})
	else:
		_play_sfx("endpoint_pulse", 1.12)
		_play_sfx("match_large", 1.08)
		if is_instance_valid(_vfx):
			_vfx.spawn_cross_beam(_cell_center(center_p), Rect2(board_origin, board_pixel_size), Color(0.42, 0.98, 0.92))
			_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_LINE"), Color(0.42, 0.98, 0.92))

	for k in clear_map.keys():
		set_cell(k, "", "")
	apply_gravity_and_refill()
	var tail_res := _resolve_matches_and_cascades(Vector2i(-1, -1), Vector2i(-1, -1))
	return {
		"valid": true,
		"bounced_back": false,
		"total_cleared": cleared_count + int(tail_res.get("total_cleared", 0)),
		"specials_created": tail_res.get("specials_created", []),
		"line_blasts": 2 + int(blast_info.get("line_blasts", 0)) + int(tail_res.get("line_blasts", 0)),
		"rainbow_blasts": int(tail_res.get("rainbow_blasts", 0)),
		"score_gained": pts + int(tail_res.get("score_gained", 0))
	}


func _resolve_matches_and_cascades(swap_a: Vector2i, swap_b: Vector2i) -> Dictionary:
	var cascade := 0
	var total_cleared := 0
	var score_gained := 0
	var specials_created: Array[Dictionary] = []
	var total_line_blasts := 0
	var total_rainbow_blasts := 0
	var mult_lab := _organ_mult()

	while true:
		var runs := find_match_runs()
		if runs.is_empty():
			break
		cascade += 1

		var clear_map: Dictionary = {}
		var spawn_specials: Dictionary = {}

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
					specials_created.append({"pos": p, "special": "rainbow"})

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
				specials_created.append({"pos": anchor, "special": "rainbow"})
			elif rlen == 4:
				var anchor4 := _pick_special_anchor(rcells, swap_a, swap_b, spawn_specials)
				var sp_kind := "line_h" if raxis == "h" else "line_v"
				spawn_specials[anchor4] = {"organ": rorg, "special": sp_kind}
				specials_created.append({"pos": anchor4, "special": sp_kind})

		var blast_info := _expand_special_blasts(clear_map, spawn_specials)
		total_line_blasts += int(blast_info.get("line_blasts", 0))
		total_rainbow_blasts += int(blast_info.get("rainbow_blasts", 0))

		var step_cleared := clear_map.size()
		var combo_mult := 1.0 + float(cascade - 1) * 0.45
		var step_pts := int(round(float(step_cleared * 48 + spawn_specials.size() * 90 + int(blast_info.get("line_blasts", 0)) * 140) * combo_mult * mult_lab))
		score += step_pts
		score_gained += step_pts
		total_cleared += step_cleared

		var banner_str := ""
		var banner_c := Color(1.0, 0.86, 0.28)
		if int(blast_info.get("line_blasts", 0)) > 0:
			banner_str = _loc_tr("SWAP_BANNER_LINE")
			banner_c = Color(0.38, 0.98, 0.88)
		elif cascade >= 2:
			banner_str = _loc_tr("SWAP_BANNER_CASCADE", {"combo": cascade})

		if _recording_anim:
			_anim_queue.append({
				"phase": "shatter",
				"elapsed": 0.0,
				"duration": _dur(SHATTER_DURATION),
				"burst_fired": false,
				"grid": _clone_grid(),
				"clear_map": clear_map.duplicate(),
				"spawn_specials": spawn_specials.duplicate(true),
				"line_beams": blast_info.get("line_beams", []),
				"rainbow_origin": Vector2i(-1, -1),
				"rainbow_targets": [],
				"score_pts": step_pts,
				"banner": banner_str,
				"banner_col": banner_c,
				"sfx": "match_large" if (step_cleared >= 5 or cascade >= 2) else "match_small",
				"pitch": minf(1.42, 1.0 + float(cascade - 1) * 0.10),
				"flash": false
			})
		else:
			if int(blast_info.get("line_blasts", 0)) > 0:
				_play_sfx("endpoint_pulse", 1.1)
			if step_cleared >= 5 or cascade >= 2:
				_play_sfx("match_large", minf(1.45, 1.0 + float(cascade - 1) * 0.10))
			else:
				_play_sfx("match_small", minf(1.35, 1.0 + float(cascade - 1) * 0.08))

			if is_instance_valid(_vfx):
				var sum_px := Vector2.ZERO
				for k in clear_map.keys():
					var cp: Vector2i = k
					var ok := str(get_cell(cp).get("organ", "heart"))
					sum_px += _cell_center(cp)
					_vfx.spawn_tile_burst(_cell_center(cp), ok if ok != "" else "heart", cell_px, step_cleared >= 5)
				var mid_px := sum_px / float(maxi(1, clear_map.size()))
				_vfx.spawn_floating_text(mid_px, "+%d" % step_pts, Color(1.0, 0.92, 0.34), _fs(38))
				if banner_str != "":
					_vfx.spawn_combo_banner(_board_center(), banner_str, banner_c)

		for k in clear_map.keys():
			var cp: Vector2i = k
			set_cell(cp, "", "")

		for sk in spawn_specials.keys():
			var sp_pos: Vector2i = sk
			var sdata: Dictionary = spawn_specials[sp_pos]
			set_cell(sp_pos, str(sdata["organ"]), str(sdata["special"]))

		apply_gravity_and_refill()

	if total_cleared > 0 and not _recording_anim:
		_haptic(24 if cascade >= 2 else 14)

	return {
		"cascades": cascade,
		"total_cleared": total_cleared,
		"specials_created": specials_created,
		"line_blasts": total_line_blasts,
		"rainbow_blasts": total_rainbow_blasts,
		"score_gained": score_gained
	}


func _pick_special_anchor(rcells: Array, swap_a: Vector2i, swap_b: Vector2i, existing: Dictionary) -> Vector2i:
	if swap_b in rcells and not existing.has(swap_b):
		return swap_b
	if swap_a in rcells and not existing.has(swap_a):
		return swap_a
	for p in rcells:
		if not existing.has(p):
			return p
	return rcells[0]


func _expand_special_blasts(clear_map: Dictionary, newly_spawned: Dictionary = {}) -> Dictionary:
	var processed: Dictionary = {}
	var line_blasts := 0
	var rainbow_blasts := 0
	var blast_origins: Array[Vector2i] = []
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
				blast_origins.append(p)
				line_beams.append({"pos": p, "axis": "h"})
				for c in range(COLS):
					var rp := Vector2i(c, p.y)
					if not clear_map.has(rp):
						clear_map[rp] = true
						changed = true
			elif sp == "line_v":
				line_blasts += 1
				specials_triggered += 1
				blast_origins.append(p)
				line_beams.append({"pos": p, "axis": "v"})
				for r in range(ROWS):
					var cp := Vector2i(p.x, r)
					if not clear_map.has(cp):
						clear_map[cp] = true
						changed = true
			elif sp == "rainbow":
				rainbow_blasts += 1
				specials_triggered += 1
				var target_org := str(get_cell(p).get("organ", "heart"))
				for r in range(ROWS):
					for c in range(COLS):
						var ap := Vector2i(c, r)
						if str(get_cell(ap).get("organ", "")) == target_org and not clear_map.has(ap):
							clear_map[ap] = true
							changed = true

	return {
		"line_blasts": line_blasts,
		"rainbow_blasts": rainbow_blasts,
		"blast_origins": blast_origins,
		"line_beams": line_beams
	}


func apply_gravity_and_refill() -> void:
	var start_rows: Array = []
	for r in range(ROWS):
		var sr_row: Array = []
		for _c in range(COLS):
			sr_row.append(float(r))
		start_rows.append(sr_row)

	var any_fell := false
	for c in range(COLS):
		var write_r := ROWS - 1
		for read_r in range(ROWS - 1, -1, -1):
			var cell: Dictionary = grid[read_r][c]
			if str(cell.get("organ", "")) != "" or str(cell.get("special", "")) == "rainbow":
				if write_r != read_r:
					grid[write_r][c] = cell.duplicate()
					grid[read_r][c] = _empty_cell()
					start_rows[write_r][c] = float(read_r)
					any_fell = true
				else:
					start_rows[write_r][c] = float(write_r)
				write_r -= 1
		var spawn_count := write_r + 1
		for fill_r in range(write_r, -1, -1):
			set_cell(Vector2i(c, fill_r), _roll_organ(), "")
			# Spawn neatly above the top edge so new organs visibly drop in column order!
			start_rows[fill_r][c] = float(fill_r - spawn_count) - 0.35
			any_fell = true

	if _recording_anim and any_fell:
		_anim_queue.append({
			"phase": "fall",
			"elapsed": 0.0,
			"duration": _dur(FALL_DURATION),
			"grid": _clone_grid(),
			"start_rows": start_rows,
			"land_sfx_played": false
		})


func _post_move_checks(res: Dictionary, defer_game_over_if_anim: bool = false) -> void:
	var waves_gained := 0
	while score >= wave_target_score:
		wave += 1
		waves_gained += 1
		moves_left += 10
		wave_start_score = wave_target_score
		wave_target_score += 1600 + (wave - 1) * 450

	if waves_gained > 0:
		_play_sfx("victory")
		_play_sfx("star_pop", 1.15)
		if is_instance_valid(_vfx):
			_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_WAVE", {"wave": wave}), Color(0.32, 0.98, 0.62))
			_vfx.spawn_confetti_burst(Rect2(board_origin, board_pixel_size))

	res["waves_gained"] = waves_gained
	var reshuffled := ensure_playable_or_reshuffle()
	res["reshuffled"] = reshuffled

	if moves_left <= 0 and not is_game_over:
		if defer_game_over_if_anim and not _anim_queue.is_empty():
			_pending_game_over_reason = "SWAP_REASON_MOVES"
		else:
			_trigger_game_over("SWAP_REASON_MOVES")

	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _trigger_game_over(reason_key: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	_play_sfx("defeat")
	_haptic(40)
	game_over.emit(score, wave, reason_key, {
		"total_swaps": total_swaps,
		"specials_triggered": specials_triggered,
		"reshuffle_count": reshuffle_count
	})


func _emit_hud() -> void:
	var sub := _loc_tr("SWAP_SUB_STATUS", {
		"wave": wave,
		"moves": moves_left,
		"target": wave_target_score
	})
	var span := maxi(1, wave_target_score - wave_start_score)
	var prog := clampf(float(score - wave_start_score) / float(span), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, prog)


func advance_animations(delta: float) -> void:
	_anim_time += delta
	var needs_draw := false

	if _bounce_timer > 0.0:
		_bounce_timer = maxf(0.0, _bounce_timer - delta)
		needs_draw = true

	if not _anim_queue.is_empty():
		needs_draw = true
		var step: Dictionary = _anim_queue[0]
		step["elapsed"] = float(step.get("elapsed", 0.0)) + delta
		var dur := maxf(0.01, float(step.get("duration", 0.24)))
		var t := clampf(float(step["elapsed"]) / dur, 0.0, 1.0)
		var phase := str(step.get("phase", ""))

		if phase == "shatter" and not bool(step.get("burst_fired", false)) and t >= 0.34:
			step["burst_fired"] = true
			_fire_shatter_burst_effects(step)
		elif phase == "fall" and not bool(step.get("land_sfx_played", false)) and t >= 0.78:
			step["land_sfx_played"] = true
			_play_sfx("tile_refill", 1.06, -4.0)

		if float(step["elapsed"]) >= dur:
			_anim_queue.pop_front()
			if _anim_queue.is_empty() and _pending_game_over_reason != "":
				var reason := _pending_game_over_reason
				_pending_game_over_reason = ""
				_trigger_game_over(reason)

	if not is_paused and not is_game_over and _anim_queue.is_empty() and is_visible_in_tree():
		_idle_timer += delta
		if _idle_timer >= 4.8 and hint_pair.is_empty():
			hint_pair = find_any_valid_swap()
			needs_draw = true
		if not _is_reduce_motion():
			needs_draw = true

	if needs_draw or _drag_active or not hint_pair.is_empty() or selected_cell.x >= 0:
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()


func _fire_shatter_burst_effects(step: Dictionary) -> void:
	var sfx_name := str(step.get("sfx", "match_small"))
	var pitch := float(step.get("pitch", 1.05))
	_play_sfx(sfx_name, pitch)
	var line_beams: Array = step.get("line_beams", [])
	if not line_beams.is_empty():
		_play_sfx("endpoint_pulse", 1.10)
	_haptic(24 if sfx_name == "match_large" or sfx_name == "loop_form" else 15)

	if not is_instance_valid(_vfx):
		return
	if bool(step.get("flash", false)):
		_vfx.spawn_screen_flash(Rect2(board_origin, board_pixel_size), Color(1.0, 0.92, 0.42), 0.34)

	var clear_map: Dictionary = step.get("clear_map", {})
	var snap_grid: Array = step.get("grid", [])
	var sum_px := Vector2.ZERO
	var big := clear_map.size() >= 5 or not line_beams.is_empty()
	for k in clear_map.keys():
		var cp: Vector2i = k
		var ccenter := _cell_center(cp)
		sum_px += ccenter
		var ok := "heart"
		if snap_grid.size() == ROWS:
			ok = str((snap_grid[cp.y][cp.x] as Dictionary).get("organ", "heart"))
		_vfx.spawn_tile_burst(ccenter, ok if ok != "" else "heart", cell_px, big)
		if big or clear_map.size() <= 6:
			var ring_col: Color = ORGAN_TINTS.get(ok, Color(1.0, 0.92, 0.45))
			ring_col.a = 0.88
			_vfx.spawn_pulse_ring(ccenter, ring_col, cell_px, 0.95)

	for bm in line_beams:
		var bp: Vector2i = bm["pos"]
		_vfx.spawn_cross_beam(_cell_center(bp), Rect2(board_origin, board_pixel_size), Color(0.38, 0.98, 0.90))

	var banner_str := str(step.get("banner", ""))
	var pts := int(step.get("score_pts", 0))
	if pts > 0 and not clear_map.is_empty():
		var mid_px := sum_px / float(clear_map.size())
		if banner_str != "" and absf(mid_px.y - _board_center().y) < 78.0:
			mid_px.y = _board_center().y - 78.0
		_vfx.spawn_floating_text(mid_px, "+%d" % pts, Color(1.0, 0.94, 0.36), _fs(40))

	if banner_str != "":
		_vfx.spawn_combo_banner(_board_center(), banner_str, step.get("banner_col", Color(1.0, 0.88, 0.30)))


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused:
		return
	advance_animations(delta)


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
	if is_game_over or is_paused or moves_left <= 0 or is_animating():
		return
	var hit := _pixel_to_cell(pos)
	if hit.x < 0:
		return
	_idle_timer = 0.0
	if selected_cell.x >= 0 and selected_cell != hit:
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
	if not _drag_active or _drag_start_cell.x < 0 or is_animating():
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
	if dir != Vector2i.ZERO and is_in_bounds(candidate):
		_drag_neighbor_cell = candidate
		_drag_live_offset = axis_offset
	else:
		_drag_neighbor_cell = Vector2i(-1, -1)
		_drag_live_offset = axis_offset * 0.32

	var commit_threshold := maxf(34.0, float(cell_px) * 0.44)
	if diff.length() >= commit_threshold and dir != Vector2i.ZERO and is_in_bounds(candidate):
		var start_c := _drag_start_cell
		try_swap(start_c, candidate)
		return

	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _end_pointer_up(pos: Vector2) -> void:
	if not _drag_active:
		return
	var diff: Vector2 = pos - _drag_start_px
	var soft_threshold := maxf(22.0, float(cell_px) * 0.24)
	var start_c := _drag_start_cell
	var neighbor_c := _drag_neighbor_cell
	if diff.length() >= soft_threshold and is_in_bounds(neighbor_c):
		try_swap(start_c, neighbor_c)
		return
	_reset_drag_state()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _on_canvas_gui_input(event: InputEvent) -> void:
	if is_game_over or is_paused or moves_left <= 0:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _drag_touch_idx == -1:
			_begin_pointer_down(st.position, st.index)
		elif not st.pressed and st.index == _drag_touch_idx:
			_end_pointer_up(st.position)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _drag_active and sd.index == _drag_touch_idx:
			_update_pointer_drag(sd.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _drag_touch_idx == -1:
			_begin_pointer_down(event.position, -99)
		elif not event.pressed and _drag_touch_idx == -99:
			_end_pointer_up(event.position)
	elif event is InputEventMouseMotion and _drag_active and _drag_touch_idx == -99:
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
	var usable_w := maxf(210.0, avail.x - 28.0)
	var usable_h := maxf(270.0, avail.y - 28.0)
	cell_px = maxi(30, int(floor(minf(usable_w / float(COLS), usable_h / float(ROWS)))))
	board_pixel_size = Vector2(float(cell_px * COLS), float(cell_px * ROWS))
	board_origin = Vector2(
		floor((avail.x - board_pixel_size.x) * 0.5),
		maxf(12.0, floor((avail.y - board_pixel_size.y) * 0.5))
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
	# Unmistakable expanding double shockwave + 8 star shards when a tile shatters!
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


func _draw_board_canvas() -> void:
	if board_pixel_size.x <= 0.0:
		_recompute_geometry()

	# Outer 3D Tray + Inner Bevel Frame
	var tray_rect := Rect2(board_origin - Vector2(12, 12), board_pixel_size + Vector2(24, 24))
	var tray_sb := _make_panel_box(Color(0.05, 0.22, 0.25, 0.78), 28, Color(0.98, 0.86, 0.48, 0.95), 4, 0, 0)
	tray_sb.border_width_bottom = 10
	tray_sb.shadow_size = 18
	tray_sb.shadow_color = Color(0.01, 0.06, 0.08, 0.40)
	tray_sb.shadow_offset = Vector2(0, 7)
	_board_canvas.draw_style_box(tray_sb, tray_rect)

	# 3D Frosted Glass Cells with Specular Sheen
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

			if _anim_queue.is_empty():
				if p in hint_pair:
					var h_alpha := 0.48 + 0.34 * sin(_anim_time * 6.5)
					_board_canvas.draw_rect(crect.grow(1.5), Color(1.0, 0.92, 0.30, h_alpha), false, 5.0)
				if p == selected_cell:
					_board_canvas.draw_rect(crect.grow(1.5), Color(0.36, 1.0, 0.82, 0.95), false, 5.5)

	# Active Choreography Keyframe Rendering (SWAP -> SHATTER -> FALL)
	if not _anim_queue.is_empty():
		var step: Dictionary = _anim_queue[0]
		var dur := maxf(0.01, float(step.get("duration", 0.24)))
		var t := clampf(float(step.get("elapsed", 0.0)) / dur, 0.0, 1.0)
		var phase := str(step.get("phase", ""))

		if phase == "swap":
			var snap_s: Array = step["grid"]
			var pa: Vector2i = step["pos_a"]
			var pb: Vector2i = step["pos_b"]
			var start_off_a: Vector2 = step.get("start_offset_a", Vector2.ZERO)
			var ease_t := _smoothstep01(t)

			for r in range(ROWS):
				for c in range(COLS):
					var p := Vector2i(c, r)
					if p == pa or p == pb:
						continue
					_draw_single_tile(_cell_center(p), snap_s[r][c], Vector2.ONE, 1.0, false)

			var ca_start := _cell_center(pa) + start_off_a
			var cb_start := _cell_center(pb)
			var ca_end := _cell_center(pb)
			var cb_end := _cell_center(pa)
			var perp := Vector2(-(cb_end - ca_end).y, (cb_end - ca_end).x).normalized() * float(cell_px) * 0.15 * sin(t * PI)

			# Background partner tile glides smoothly along lower arc
			var pos_b_now := cb_start.lerp(cb_end, ease_t) - perp * 0.65
			var sc_b := 1.0 - 0.06 * sin(t * PI)
			_draw_single_tile(pos_b_now, snap_s[pb.y][pb.x], Vector2(sc_b, sc_b), 1.0, true, false)

			# Foreground swiped tile glides smoothly on top with 3D lift & shadow
			var pos_a_now := ca_start.lerp(ca_end, ease_t) + perp
			var sc_a := 1.0 + 0.18 * sin(t * PI)
			_draw_single_tile(pos_a_now, snap_s[pa.y][pa.x], Vector2(sc_a, sc_a), 1.0, true, true, 0.28 * sin(t * PI))
			return

		elif phase == "shatter":
			var snap_h: Array = step["grid"]
			var cmap: Dictionary = step["clear_map"]
			var sp_new: Dictionary = step["spawn_specials"]

			# Non-matched tiles remain steady
			for r in range(ROWS):
				for c in range(COLS):
					var p := Vector2i(c, r)
					if cmap.has(p):
						continue
					_draw_single_tile(_cell_center(p), snap_h[r][c], Vector2.ONE, 1.0, false)

			# Sweeping laser beams for Line Blasters
			for bm in step.get("line_beams", []):
				var bp: Vector2i = bm["pos"]
				var baxis := str(bm["axis"])
				var beam_alpha := sin(t * PI)
				var bc := _cell_center(bp)
				if baxis == "h":
					var h_thick := float(cell_px) * (0.28 + 0.30 * sin(t * PI))
					var h_rect := Rect2(Vector2(board_origin.x, bc.y - h_thick * 0.5), Vector2(board_pixel_size.x, h_thick))
					_board_canvas.draw_rect(h_rect, Color(0.28, 1.0, 0.94, 0.48 * beam_alpha), true)
					_board_canvas.draw_line(Vector2(board_origin.x, bc.y), Vector2(board_origin.x + board_pixel_size.x, bc.y), Color(1.0, 1.0, 1.0, 0.92 * beam_alpha), 8.0)
				else:
					var v_thick := float(cell_px) * (0.28 + 0.30 * sin(t * PI))
					var v_rect := Rect2(Vector2(bc.x - v_thick * 0.5, board_origin.y), Vector2(v_thick, board_pixel_size.y))
					_board_canvas.draw_rect(v_rect, Color(1.0, 0.90, 0.30, 0.48 * beam_alpha), true)
					_board_canvas.draw_line(Vector2(bc.x, board_origin.y), Vector2(bc.x, board_origin.y + board_pixel_size.y), Color(1.0, 1.0, 1.0, 0.92 * beam_alpha), 8.0)

			# Rainbow lightning arcs connecting wildcard to targeted organs
			var rb_orig: Vector2i = step.get("rainbow_origin", Vector2i(-1, -1))
			if is_in_bounds(rb_orig):
				var ro_px := _cell_center(rb_orig)
				var ray_alpha := sin(t * PI)
				for rt in step.get("rainbow_targets", []):
					var rt_px := _cell_center(rt)
					_board_canvas.draw_line(ro_px, rt_px, Color(1.0, 0.92, 0.34, 0.65 * ray_alpha), 9.0)
					_board_canvas.draw_line(ro_px, rt_px, Color(1.0, 1.0, 1.0, 0.95 * ray_alpha), 4.0)

			# Matched tiles: Stage 1 (0..0.36) bright swell -> Stage 2 (0.36..1.0) shatter burst + shockwave
			for k in cmap.keys():
				var cp: Vector2i = k
				var cc := _cell_center(cp)
				var mcell: Dictionary = snap_h[cp.y][cp.x]
				var morg := str(mcell.get("organ", "heart"))
				if t < 0.36:
					var st := _smoothstep01(t / 0.36)
					var sc := lerpf(1.0, 1.30, st)
					_draw_single_tile(cc, mcell, Vector2(sc, sc), 1.0, true, true, st)
				else:
					var bt := clampf((t - 0.36) / 0.64, 0.0, 1.0)
					var shrink := lerpf(1.30, 0.0, bt * bt)
					var fade_a := clampf(1.0 - bt * 1.15, 0.0, 1.0)
					if fade_a > 0.02:
						_draw_single_tile(cc, mcell, Vector2(shrink, shrink), fade_a, true, false, 1.0 - bt)
					_draw_shatter_shockwave(cc, morg, bt)

			# Newly forged Match-4 / Match-5 specials bloom into existence!
			if t >= 0.32:
				var bt_sp := _smoothstep01((t - 0.32) / 0.68)
				var sp_scale := lerpf(0.35, 1.16, minf(1.0, bt_sp * 1.35))
				if bt_sp > 0.74:
					sp_scale = lerpf(1.16, 1.0, (bt_sp - 0.74) / 0.26)
				for sk in sp_new.keys():
					var sp_p: Vector2i = sk
					_draw_single_tile(_cell_center(sp_p), sp_new[sp_p], Vector2(sp_scale, sp_scale), bt_sp, true, true, 1.0 - bt_sp)
			return

		elif phase == "fall":
			var snap_f: Array = step["grid"]
			var srows: Array = step["start_rows"]
			for r in range(ROWS):
				for c in range(COLS):
					var fcell: Dictionary = snap_f[r][c]
					var sr := float(srows[r][c])
					var fell := absf(float(r) - sr) > 0.01
					var cur_r := float(r)
					var sc_vec := Vector2.ONE
					if fell:
						if t < 0.76:
							var ft := clampf(t / 0.76, 0.0, 1.0)
							# Smooth gravity acceleration with gentle ease into landing
							var g_ease := 1.0 - pow(1.0 - ft, 2.2)
							cur_r = lerpf(sr, float(r), g_ease)
							sc_vec = Vector2(0.95, 1.06)
						else:
							var lt := (t - 0.76) / 0.24
							var squash := sin(lt * PI) * 0.12
							sc_vec = Vector2(1.0 + squash, 1.0 - squash)
					var draw_c := board_origin + Vector2((float(c) + 0.5) * float(cell_px), (cur_r + 0.5) * float(cell_px))
					# Softly fade in tiles entering above top border of board
					var vis_alpha := clampf((draw_c.y - (board_origin.y - float(cell_px) * 0.35)) / (float(cell_px) * 0.55), 0.0, 1.0)
					if vis_alpha > 0.02:
						_draw_single_tile(draw_c, fcell, sc_vec, vis_alpha, false)
			return

	# Idle / Drag / Invalid Bounce-Back Rendering
	var dragged_cell := _drag_start_cell if _drag_active else Vector2i(-1, -1)
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if p == dragged_cell:
				continue
			var cell := get_cell(p)
			var offset := Vector2.ZERO
			var sc_idle := Vector2.ONE

			if _bounce_timer > 0.0 and (p == _bounce_a or p == _bounce_b):
				var bt := 1.0 - (_bounce_timer / maxf(0.01, _dur(BOUNCE_DURATION)))
				var wave_amp := sin(bt * PI)
				var other := _bounce_b if p == _bounce_a else _bounce_a
				offset = Vector2(other - p) * float(cell_px) * 0.48 * wave_amp
				var sq := 1.0 + 0.08 * sin(bt * TAU)
				sc_idle = Vector2(sq, 2.0 - sq)
			elif _drag_active and p == _drag_neighbor_cell:
				# Neighbor leans warmly toward the dragged tile to preview the swap!
				offset = -_drag_live_offset * 0.34
				sc_idle = Vector2.ONE * 0.96
			elif not _is_reduce_motion():
				var ph := _anim_time * 2.4 + float(c) * 0.55 + float(r) * 0.38
				offset.y = sin(ph) * 1.6
				var br := 1.0 + 0.016 * sin(ph * 1.15)
				sc_idle = Vector2(br, 2.0 - br)

			var happy := (p == selected_cell) or (str(cell.get("special", "")) != "") or (p in hint_pair) or (p == _drag_neighbor_cell)
			if p == selected_cell:
				sc_idle *= 1.08
			_draw_single_tile(_cell_center(p) + offset, cell, sc_idle, 1.0, happy, p == selected_cell)

	# Draw foreground dragged tile last so it floats smoothly above neighbors!
	if is_in_bounds(dragged_cell):
		var d_cell := get_cell(dragged_cell)
		var pull_ratio := clampf(_drag_live_offset.length() / maxf(1.0, float(cell_px) * 0.45), 0.0, 1.0)
		var lift_sc := 1.12 + 0.06 * pull_ratio
		_draw_single_tile(_cell_center(dragged_cell) + _drag_live_offset, d_cell, Vector2(lift_sc, lift_sc), 1.0, true, true, 0.22 * pull_ratio)
