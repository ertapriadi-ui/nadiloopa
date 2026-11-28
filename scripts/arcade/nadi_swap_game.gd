class_name NadiSwapGame
extends Control
## Nadi Swap (7x9 3D Organ Match-3 Swap Arcade Mode):
## Adjacent touch/drag swapping, bounce-back on invalid swap, Match-4 Row/Column Blaster,
## Match-5 Harmony Rainbow wildcard, score waves granting +10 moves, and automatic deadboard reshuffle.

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

# Selection, hint, & visual bounce-back animation
var selected_cell: Vector2i = Vector2i(-1, -1)
var hint_pair: Array[Vector2i] = []
var _idle_timer: float = 0.0
var _anim_time: float = 0.0
var _bounce_a: Vector2i = Vector2i(-1, -1)
var _bounce_b: Vector2i = Vector2i(-1, -1)
var _bounce_timer: float = 0.0
const BOUNCE_DURATION: float = 0.28

# Geometry & UI
var cell_px: int = 96
var board_origin: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_hint: Button
var _btn_shuffle: Button

var _drag_active: bool = false
var _drag_start_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_px: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var was_empty := grid.is_empty()
	if was_empty:
		_init_empty_grid()
	_load_assets()
	_build_internal_ui()
	resized.connect(_on_resized)
	if was_empty:
		setup_game()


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


func _style_ctrl_btn(btn: Button, bg: Color, font_px: int = 30) -> void:
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", font_px)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.10, 0.12, 0.65))
	btn.add_theme_constant_override("outline_size", 3)
	var normal := _make_panel_box(bg, 18, bg.darkened(0.32), 2, 16, 10)
	normal.border_width_bottom = 6
	var hover := _make_panel_box(bg.lightened(0.10), 18, bg.darkened(0.28), 2, 16, 10)
	hover.border_width_bottom = 6
	var pressed := _make_panel_box(bg.darkened(0.10), 18, bg.darkened(0.38), 2, 16, 12)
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
	_controls_bar.add_theme_stylebox_override("panel", _make_panel_box(Color(0.99, 0.985, 0.955, 0.95), 24, Color(0.92, 0.78, 0.44, 0.85), 3, 16, 10))
	root_vb.add_child(_controls_bar)

	var ctrl_vb := VBoxContainer.new()
	ctrl_vb.add_theme_constant_override("separation", 8)
	_controls_bar.add_child(ctrl_vb)

	_lbl_tip = Label.new()
	_lbl_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_tip.add_theme_font_override("font", _font_bold)
	_lbl_tip.add_theme_font_size_override("font_size", 24)
	_lbl_tip.add_theme_color_override("font_color", Color(0.08, 0.30, 0.28))
	ctrl_vb.add_child(_lbl_tip)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 12)
	ctrl_vb.add_child(btn_hb)

	_btn_hint = Button.new()
	_btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_hint.custom_minimum_size = Vector2(0, 82)
	_style_ctrl_btn(_btn_hint, Color(0.14, 0.54, 0.68), 30)
	_btn_hint.pressed.connect(func(): show_hint())
	btn_hb.add_child(_btn_hint)

	_btn_shuffle = Button.new()
	_btn_shuffle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_shuffle.custom_minimum_size = Vector2(0, 82)
	_style_ctrl_btn(_btn_shuffle, Color(0.82, 0.44, 0.14), 30)
	_btn_shuffle.pressed.connect(func(): manual_shuffle())
	btn_hb.add_child(_btn_shuffle)

	refresh_localized_texts()


func refresh_localized_texts() -> void:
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
	hint_pair = find_any_valid_swap()
	if not hint_pair.is_empty():
		_play_sfx("tile_select", 1.15, -2.0)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return hint_pair


func manual_shuffle() -> bool:
	if is_game_over or is_paused or moves_left <= 0:
		return false
	moves_left -= 1
	_force_reshuffle()
	if moves_left <= 0:
		_trigger_game_over("SWAP_REASON_MOVES")
	_emit_hud()
	return true


func find_match_runs() -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	# Horizontal runs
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

	# Vertical runs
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
		# Deterministic guaranteed playable pattern injection at top-left (swapping (2,0) & (2,1) forms 3 hearts)
		var o_main := "heart"
		var o_alt := "brain"
		set_cell(Vector2i(0, 0), o_main, "")
		set_cell(Vector2i(1, 0), o_main, "")
		set_cell(Vector2i(2, 0), o_alt, "")
		set_cell(Vector2i(2, 1), o_main, "")
		if get_cell(Vector2i(0, 1)).get("organ", "") == o_main and get_cell(Vector2i(1, 1)).get("organ", "") == o_main:
			set_cell(Vector2i(1, 1), "lungs", "")
	_play_sfx("ability_cast", 1.08)
	if is_instance_valid(_vfx):
		_vfx.spawn_combo_banner(_board_center(), _loc_tr("EVENT_RESHUFFLE"), Color(0.42, 0.96, 0.88))
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _swap_raw(a: Vector2i, b: Vector2i) -> void:
	var tmp: Dictionary = grid[a.y][a.x]
	grid[a.y][a.x] = grid[b.y][b.x]
	grid[b.y][b.x] = tmp


func try_swap(pos_a: Vector2i, pos_b: Vector2i) -> Dictionary:
	if is_game_over or is_paused or moves_left <= 0:
		return {"valid": false, "bounced_back": false, "total_cleared": 0}
	if not is_in_bounds(pos_a) or not is_in_bounds(pos_b):
		return {"valid": false, "bounced_back": false, "total_cleared": 0}
	var manhattan := absi(pos_a.x - pos_b.x) + absi(pos_a.y - pos_b.y)
	if manhattan != 1:
		return {"valid": false, "bounced_back": false, "total_cleared": 0}

	hint_pair.clear()
	selected_cell = Vector2i(-1, -1)
	_idle_timer = 0.0

	var cell_a := get_cell(pos_a).duplicate()
	var cell_b := get_cell(pos_b).duplicate()
	var sp_a := str(cell_a.get("special", ""))
	var sp_b := str(cell_b.get("special", ""))

	# Case 1: Harmony Rainbow (Match-5 wildcard) swap!
	if sp_a == "rainbow" or sp_b == "rainbow":
		moves_left -= 1
		total_swaps += 1
		var rb_res := _resolve_rainbow_swap(pos_a, pos_b, cell_a, cell_b)
		_post_move_checks(rb_res)
		return rb_res

	# Case 2: Double Line Blaster Cross-Blast swap!
	if (sp_a == "line_h" or sp_a == "line_v") and (sp_b == "line_h" or sp_b == "line_v"):
		moves_left -= 1
		total_swaps += 1
		_swap_raw(pos_a, pos_b)
		var cross_res := _resolve_double_line_swap(pos_b)
		_post_move_checks(cross_res)
		return cross_res

	# Case 3: Standard swap -> validate match or bounce back!
	_swap_raw(pos_a, pos_b)
	var runs := find_match_runs()
	if runs.is_empty():
		# Invalid swap -> immediate logical revert + visual bounce-back!
		_swap_raw(pos_a, pos_b)
		_bounce_a = pos_a
		_bounce_b = pos_b
		_bounce_timer = BOUNCE_DURATION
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
	var res := _resolve_matches_and_cascades(pos_a, pos_b)
	res["valid"] = true
	res["bounced_back"] = false
	_post_move_checks(res)
	return res


func _resolve_rainbow_swap(pos_a: Vector2i, pos_b: Vector2i, cell_a: Dictionary, cell_b: Dictionary) -> Dictionary:
	specials_triggered += 1
	var both_rainbow := str(cell_a.get("special", "")) == "rainbow" and str(cell_b.get("special", "")) == "rainbow"
	var target_organ := ""
	if not both_rainbow:
		target_organ = str(cell_b.get("organ", "")) if str(cell_a.get("special", "")) == "rainbow" else str(cell_a.get("organ", ""))
		if target_organ == "":
			target_organ = "heart"

	var clear_map: Dictionary = {pos_a: true, pos_b: true}
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if both_rainbow or str(get_cell(p).get("organ", "")) == target_organ:
				clear_map[p] = true

	var blast_info := _expand_special_blasts(clear_map)
	var cleared_count := clear_map.size()
	var pts := int(round(float(cleared_count * 85 + 350) * _organ_mult()))
	score += pts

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
	var cleared_count := clear_map.size()
	var pts := int(round(float(cleared_count * 75 + 240) * _organ_mult()))
	score += pts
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
		var spawn_specials: Dictionary = {} # Vector2i -> {"organ": String, "special": String}

		# Detect overlapping L/T runs of same organ as >=5 Rainbow if combined unique cells >= 5
		var cell_run_indices: Dictionary = {}
		for ri in range(runs.size()):
			var run_cells: Array = runs[ri]["cells"]
			for p in run_cells:
				clear_map[p] = true
				if not cell_run_indices.has(p):
					cell_run_indices[p] = []
				(cell_run_indices[p] as Array).append(ri)

		var used_runs: Dictionary = {}
		# Intersection L/T >= 5 -> Harmony Rainbow!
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

		# Trigger existing specials caught inside clear_map!
		var blast_info := _expand_special_blasts(clear_map, spawn_specials)
		total_line_blasts += int(blast_info.get("line_blasts", 0))
		total_rainbow_blasts += int(blast_info.get("rainbow_blasts", 0))

		var step_cleared := clear_map.size()
		var combo_mult := 1.0 + float(cascade - 1) * 0.45
		var step_pts := int(round(float(step_cleared * 48 + specials_created.size() * 90 + int(blast_info.get("line_blasts", 0)) * 140) * combo_mult * mult_lab))
		score += step_pts
		score_gained += step_pts
		total_cleared += step_cleared

		# SFX & VFX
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
			_vfx.spawn_floating_text(mid_px, "+%d" % step_pts, Color(1.0, 0.92, 0.34), 30)
			if int(blast_info.get("line_blasts", 0)) > 0:
				for bp in blast_info.get("blast_origins", []):
					_vfx.spawn_cross_beam(_cell_center(bp), Rect2(board_origin, board_pixel_size), Color(0.38, 0.98, 0.88))
				_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_LINE"), Color(0.38, 0.98, 0.88))
			elif cascade >= 2:
				_vfx.spawn_combo_banner(_board_center(), _loc_tr("SWAP_BANNER_CASCADE", {"combo": cascade}), Color(1.0, 0.86, 0.28))

		for k in clear_map.keys():
			var cp: Vector2i = k
			set_cell(cp, "", "")

		# Materialize newly forged Match-4 / Match-5 specials at their anchor positions
		for sk in spawn_specials.keys():
			var sp_pos: Vector2i = sk
			var sdata: Dictionary = spawn_specials[sp_pos]
			set_cell(sp_pos, str(sdata["organ"]), str(sdata["special"]))

		apply_gravity_and_refill()

	if total_cleared > 0:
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
				for c in range(COLS):
					var rp := Vector2i(c, p.y)
					if not clear_map.has(rp):
						clear_map[rp] = true
						changed = true
			elif sp == "line_v":
				line_blasts += 1
				specials_triggered += 1
				blast_origins.append(p)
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
		"blast_origins": blast_origins
	}


func apply_gravity_and_refill() -> void:
	for c in range(COLS):
		var write_r := ROWS - 1
		for read_r in range(ROWS - 1, -1, -1):
			var cell: Dictionary = grid[read_r][c]
			if str(cell.get("organ", "")) != "" or str(cell.get("special", "")) == "rainbow":
				if write_r != read_r:
					grid[write_r][c] = cell.duplicate()
					grid[read_r][c] = _empty_cell()
				write_r -= 1
		for fill_r in range(write_r, -1, -1):
			set_cell(Vector2i(c, fill_r), _roll_organ(), "")


func _post_move_checks(res: Dictionary) -> void:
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


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_anim_time += delta
	var needs_draw := false
	if _bounce_timer > 0.0:
		_bounce_timer = maxf(0.0, _bounce_timer - delta)
		needs_draw = true
	if not is_paused and not is_game_over and is_visible_in_tree():
		_idle_timer += delta
		if _idle_timer >= 5.0 and hint_pair.is_empty():
			hint_pair = find_any_valid_swap()
			needs_draw = true
	if needs_draw or not hint_pair.is_empty() or selected_cell.x >= 0:
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()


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


func _on_canvas_gui_input(event: InputEvent) -> void:
	if is_game_over or is_paused or moves_left <= 0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var hit := _pixel_to_cell(event.position)
			if hit.x >= 0:
				_drag_active = true
				_drag_start_cell = hit
				_drag_start_px = event.position
				if selected_cell.x >= 0 and selected_cell != hit:
					if absi(selected_cell.x - hit.x) + absi(selected_cell.y - hit.y) == 1:
						_drag_active = false
						try_swap(selected_cell, hit)
						return
				selected_cell = hit
				_play_sfx("tile_select", 1.0, -3.0)
				if is_instance_valid(_board_canvas):
					_board_canvas.queue_redraw()
		else:
			_drag_active = false
	elif event is InputEventMouseMotion and _drag_active and _drag_start_cell.x >= 0:
		var diff: Vector2 = event.position - _drag_start_px
		var threshold := maxf(26.0, float(cell_px) * 0.34)
		if diff.length() >= threshold:
			var dir := Vector2i.ZERO
			if absf(diff.x) >= absf(diff.y):
				dir = Vector2i(1 if diff.x > 0.0 else -1, 0)
			else:
				dir = Vector2i(0, 1 if diff.y > 0.0 else -1)
			var target := _drag_start_cell + dir
			_drag_active = false
			if is_in_bounds(target):
				try_swap(_drag_start_cell, target)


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


func _draw_board_canvas() -> void:
	if board_pixel_size.x <= 0.0:
		_recompute_geometry()
	var tray_rect := Rect2(board_origin - Vector2(10, 10), board_pixel_size + Vector2(20, 20))
	var tray_sb := _make_panel_box(Color(0.06, 0.22, 0.26, 0.72), 26, Color(0.98, 0.86, 0.48, 0.92), 4, 0, 0)
	tray_sb.border_width_bottom = 9
	_board_canvas.draw_style_box(tray_sb, tray_rect)

	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var crect := Rect2(_cell_top_left(p) + Vector2(2, 2), Vector2(cell_px - 4, cell_px - 4))
			var c_bg := Color(0.10, 0.24, 0.28, 0.44) if (c + r) % 2 == 0 else Color(0.90, 0.99, 0.96, 0.28)
			_board_canvas.draw_rect(crect, c_bg, true)

			if p in hint_pair:
				var h_alpha := 0.35 + 0.25 * sin(_anim_time * 6.5)
				_board_canvas.draw_rect(crect, Color(1.0, 0.92, 0.32, h_alpha), false, 4.0)
			if p == selected_cell:
				_board_canvas.draw_rect(crect, Color(0.36, 1.0, 0.82, 0.88), false, 5.0)

	# Draw organ & special sprites (with bounce-back offset if active)
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			var cell := get_cell(p)
			var org := str(cell.get("organ", ""))
			var sp := str(cell.get("special", ""))
			if org == "" and sp == "":
				continue

			var offset := Vector2.ZERO
			if _bounce_timer > 0.0 and (p == _bounce_a or p == _bounce_b):
				var t := 1.0 - (_bounce_timer / BOUNCE_DURATION)
				var wave_amp := sin(t * PI)
				var other := _bounce_b if p == _bounce_a else _bounce_a
				var dir_vec := Vector2(other - p) * float(cell_px) * 0.52
				offset = dir_vec * wave_amp

			var draw_tl := _cell_top_left(p) + offset
			var center := draw_tl + Vector2(float(cell_px) * 0.5, float(cell_px) * 0.5)

			if sp == "rainbow":
				_board_canvas.draw_circle(center, float(cell_px) * 0.44, Color(1.0, 0.88, 0.28, 0.42))
				_board_canvas.draw_arc(center, float(cell_px) * 0.44, 0.0, TAU, 28, Color(0.42, 1.0, 0.86, 0.95), 4.5)
				var rb_tex: Texture2D = _textures.get("bloom", _textures.get(org + "_happy", null))
				if rb_tex != null:
					var pad_r := maxf(4.0, float(cell_px) * 0.06)
					_board_canvas.draw_texture_rect(rb_tex, Rect2(draw_tl + Vector2(pad_r, pad_r), Vector2(cell_px - pad_r * 2.0, cell_px - pad_r * 2.0)), false)
				continue

			if sp == "line_h":
				var band_h := Rect2(Vector2(draw_tl.x + 3.0, center.y - 8.0), Vector2(cell_px - 6.0, 16.0))
				_board_canvas.draw_rect(band_h, Color(0.32, 0.98, 0.94, 0.65), true)
				_board_canvas.draw_rect(Rect2(draw_tl + Vector2(4, 4), Vector2(cell_px - 8, cell_px - 8)), Color(0.38, 1.0, 0.94, 0.92), false, 3.5)
			elif sp == "line_v":
				var band_v := Rect2(Vector2(center.x - 8.0, draw_tl.y + 3.0), Vector2(16.0, cell_px - 6.0))
				_board_canvas.draw_rect(band_v, Color(1.0, 0.84, 0.28, 0.65), true)
				_board_canvas.draw_rect(Rect2(draw_tl + Vector2(4, 4), Vector2(cell_px - 8, cell_px - 8)), Color(1.0, 0.88, 0.34, 0.92), false, 3.5)

			var use_happy := (p == selected_cell) or (sp != "") or (p in hint_pair)
			var key := (org + "_happy") if (use_happy and _textures.has(org + "_happy")) else org
			var tex: Texture2D = _textures.get(key, _textures.get(org, null))
			if tex != null:
				var pad := maxf(3.0, float(cell_px) * 0.04)
				_board_canvas.draw_texture_rect(tex, Rect2(draw_tl + Vector2(pad, pad), Vector2(cell_px - pad * 2.0, cell_px - pad * 2.0)), false)
