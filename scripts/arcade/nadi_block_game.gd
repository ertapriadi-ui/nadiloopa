class_name NadiBlockGame
extends Control
## Nadi Block (6x12 3D Organ Columns/Tetris Arcade Mode):
## Falling 3-organ vertical stack, horizontal slide, cycle/rotate, ghost piece, hard drop,
## 3+ horizontal/vertical/diagonal matching, gravity cascade combos, and adjacent toxin block purification.

signal hud_updated(score: int, level: int, sub_label: String, progress_ratio: float)
signal game_over(final_score: int, level_reached: int, reason_key: String, stats: Dictionary)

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
	"overload": "res://assets/sprites/tiles/special_overload.png",
	"overload_soda": "res://assets/sprites/tiles/special_overload_soda.png",
	"overload_snack": "res://assets/sprites/tiles/special_overload_snack.png",
	"overload_smoke": "res://assets/sprites/tiles/special_overload_smoke.png"
}

var grid: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var speed_level: int = 1
var organs_cleared: int = 0
var toxins_cleared: int = 0
var max_cascade: int = 0
var pieces_locked: int = 0
var active_piece: bool = false
var is_game_over: bool = false
var is_paused: bool = false

# piece_organs = [top_organ, mid_organ, bottom_organ]
# bottom_organ sits at (piece_col, piece_row), mid at piece_row - 1, top at piece_row - 2
var piece_col: int = 2
var piece_row: int = 2
var piece_organs: Array[String] = ["heart", "brain", "lungs"]
var next_organs: Array[String] = ["kidneys", "heart", "lungs"]

var _fall_accum: float = 0.0
var _anim_time: float = 0.0

# Geometry & Rendering
var cell_px: int = 76
var board_origin: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO
var _next_box_rect: Rect2 = Rect2()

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

# Touch gesture tracking
var _touch_active: bool = false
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
	var normal := _make_panel_box(bg, 18, bg.darkened(0.32), 2, 12, 10)
	normal.border_width_bottom = 6
	var hover := _make_panel_box(bg.lightened(0.10), 18, bg.darkened(0.28), 2, 12, 10)
	hover.border_width_bottom = 6
	var pressed := _make_panel_box(bg.darkened(0.10), 18, bg.darkened(0.38), 2, 12, 12)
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
	btn_hb.add_theme_constant_override("separation", 10)
	ctrl_vb.add_child(btn_hb)

	_btn_left = Button.new()
	_btn_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_left.custom_minimum_size = Vector2(0, 88)
	_style_ctrl_btn(_btn_left, Color(0.16, 0.48, 0.68), 30)
	_btn_left.pressed.connect(func(): move_horizontal(-1))
	btn_hb.add_child(_btn_left)

	_btn_rotate = Button.new()
	_btn_rotate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_rotate.custom_minimum_size = Vector2(0, 88)
	_style_ctrl_btn(_btn_rotate, Color(0.56, 0.26, 0.78), 30)
	_btn_rotate.pressed.connect(func(): cycle_piece())
	btn_hb.add_child(_btn_rotate)

	_btn_right = Button.new()
	_btn_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_right.custom_minimum_size = Vector2(0, 88)
	_style_ctrl_btn(_btn_right, Color(0.16, 0.48, 0.68), 30)
	_btn_right.pressed.connect(func(): move_horizontal(1))
	btn_hb.add_child(_btn_right)

	_btn_drop = Button.new()
	_btn_drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_drop.custom_minimum_size = Vector2(0, 88)
	_style_ctrl_btn(_btn_drop, Color(0.08, 0.66, 0.46), 30)
	_btn_drop.pressed.connect(func(): hard_drop())
	btn_hb.add_child(_btn_drop)

	refresh_localized_texts()


func refresh_localized_texts() -> void:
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


func setup_game(seed_val: int = 0, spawn_initial_toxins: bool = true) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	score = 0
	speed_level = 1
	organs_cleared = 0
	toxins_cleared = 0
	max_cascade = 0
	pieces_locked = 0
	is_game_over = false
	is_paused = false
	_fall_accum = 0.0

	clear_grid()
	if spawn_initial_toxins:
		set_toxin_cell(Vector2i(1, ROWS - 1), "overload")
		set_toxin_cell(Vector2i(4, ROWS - 1), "overload_soda")

	next_organs = _roll_triplet()
	_spawn_next_piece()
	_recompute_geometry()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func clear_grid() -> void:
	grid.clear()
	for r in range(ROWS):
		var row_arr: Array = []
		for c in range(COLS):
			row_arr.append(_empty_cell())
		grid.append(row_arr)


func _empty_cell() -> Dictionary:
	return {"kind": "empty", "organ": "", "toxin_type": ""}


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


func _active_organ_pool_count() -> int:
	if speed_level >= 5:
		return 7
	if speed_level >= 3:
		return 6
	return 5


func _roll_triplet() -> Array[String]:
	var pool_n := _active_organ_pool_count()
	var out: Array[String] = []
	for _i in range(3):
		out.append(ORGANS[rng.randi_range(0, pool_n - 1)])
	# Avoid 3 identical organs in a single spawned triplet so player has strategic rotation choices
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
	if is_game_over or is_paused or not active_piece or dx == 0:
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
	if is_game_over or is_paused or not active_piece or piece_organs.size() < 3:
		return false
	# [top, mid, bot] -> [bot, top, mid]
	var bot := piece_organs[2]
	piece_organs[2] = piece_organs[1]
	piece_organs[1] = piece_organs[0]
	piece_organs[0] = bot
	_play_sfx("chain_extend", 1.12, -2.0)
	_haptic(10)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func step_down() -> Dictionary:
	if is_game_over or is_paused or not active_piece:
		return {"locked": false}
	if piece_row + 1 < ROWS and is_cell_empty(Vector2i(piece_col, piece_row + 1)):
		piece_row += 1
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {"locked": false, "piece_row": piece_row}
	return _lock_and_resolve(0)


func hard_drop() -> Dictionary:
	if is_game_over or is_paused or not active_piece:
		return {"locked": false, "dropped_rows": 0, "total_cleared": 0, "cascades": 0, "toxins_cleared": 0, "score_gained": 0}
	var ghost_r := get_ghost_row(piece_col)
	var dropped := maxi(0, ghost_r - piece_row)
	piece_row = ghost_r
	_play_sfx("valid_release", 1.08)
	_haptic(18)
	if is_instance_valid(_vfx):
		_vfx.spawn_pulse_ring(_cell_center(Vector2i(piece_col, piece_row)), Color(0.32, 0.96, 0.72), cell_px, 1.15)
	return _lock_and_resolve(dropped)


func _lock_and_resolve(dropped_rows: int) -> Dictionary:
	var overflow_above := false
	# piece_organs = [top, mid, bot] -> offsets [-2, -1, 0] from piece_row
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
	var cascade_res := resolve_board_cascades()
	var total_gained := drop_pts + int(cascade_res.get("score_gained", 0))

	# Spawn periodic toxin block every 5 locked pieces if room remains
	if not is_game_over and pieces_locked % 5 == 0 and count_toxins() < 6:
		_spawn_random_toxin()
		apply_gravity()

	# Check Speed Level progression (every 12 cleared organs)
	var new_lv := 1 + organs_cleared / 12
	if new_lv > speed_level:
		speed_level = new_lv
		_play_sfx("star_pop", 1.12)
		if is_instance_valid(_vfx):
			_vfx.spawn_combo_banner(_board_center(), _loc_tr("BLOCK_BANNER_LEVEL", {"level": speed_level}), Color(1.0, 0.88, 0.28))

	# Top-out check: if piece overflowed above row 0 and wasn't saved by a match clear, or next piece cannot spawn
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
		"total_cleared": int(cascade_res.get("total_cleared", 0)),
		"cascades": int(cascade_res.get("cascades", 0)),
		"toxins_cleared": int(cascade_res.get("toxins_cleared", 0)),
		"score_gained": total_gained,
		"game_over": is_game_over
	}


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
	for c in range(COLS):
		var write_r := ROWS - 1
		for read_r in range(ROWS - 1, -1, -1):
			var cell: Dictionary = grid[read_r][c]
			if str(cell.get("kind", "empty")) != "empty":
				if write_r != read_r:
					grid[write_r][c] = cell.duplicate()
					grid[read_r][c] = _empty_cell()
					moved_count += 1
				write_r -= 1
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
		max_cascade = maxi(max_cascade, cascades)
		var purified := find_adjacent_toxins(matched)

		var step_mult := 1.0 + float(cascades - 1) * 0.55
		var base_pts := matched.size() * 55 + maxi(0, matched.size() - 3) * 35
		var tox_pts := purified.size() * 180
		var step_score := int(round(float(base_pts + tox_pts) * step_mult * mult_lab))
		score += step_score
		score_gained += step_score
		total_organs += matched.size()
		total_toxins += purified.size()
		organs_cleared += matched.size()
		toxins_cleared += purified.size()

		# VFX & SFX
		if matched.size() >= 4 or cascades >= 2:
			_play_sfx("match_large", minf(1.45, 1.0 + float(cascades - 1) * 0.12))
		else:
			_play_sfx("match_small", minf(1.35, 1.0 + float(cascades - 1) * 0.10))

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
			_vfx.spawn_floating_text(center_p, "+%d" % step_score, Color(1.0, 0.92, 0.36), 30)
			if cascades >= 2:
				_vfx.spawn_combo_banner(_board_center(), _loc_tr("BLOCK_BANNER_CASCADE", {"combo": cascades}), Color(0.32, 0.98, 0.72))
				_vfx.trigger_shake(_board_canvas, 6.0)
			elif not purified.is_empty():
				_vfx.spawn_combo_banner(_board_center(), _loc_tr("BLOCK_BANNER_DETOX", {"pts": tox_pts}), Color(0.36, 0.98, 0.56))
				_play_sfx("shield_block", 1.08)

		for mp in matched:
			set_empty_cell(mp)
		for tp in purified:
			set_empty_cell(tp)

		apply_gravity()

	if total_organs > 0:
		_haptic(26 if cascades >= 2 else 15)

	return {
		"cascades": cascades,
		"total_cleared": total_organs,
		"toxins_cleared": total_toxins,
		"score_gained": score_gained
	}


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
	return maxf(0.24, 0.88 - float(speed_level - 1) * 0.065)


func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless":
		_anim_time += delta
	if is_game_over or is_paused or not active_piece or not is_visible_in_tree():
		return
	_fall_accum += delta
	var interval := _get_fall_interval()
	if _fall_accum >= interval:
		_fall_accum -= interval
		step_down()
	elif DisplayServer.get_name() != "headless" and is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _trigger_game_over(reason_key: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	active_piece = false
	_play_sfx("defeat")
	_haptic(45)
	game_over.emit(score, speed_level, reason_key, {
		"organs_cleared": organs_cleared,
		"toxins_cleared": toxins_cleared,
		"max_cascade": max_cascade
	})


func _emit_hud() -> void:
	var sub := _loc_tr("BLOCK_SUB_STATUS", {
		"level": speed_level,
		"cleared": organs_cleared,
		"toxins": count_toxins()
	})
	var prog := float(organs_cleared % 12) / 12.0
	hud_updated.emit(score, speed_level, sub, prog)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_game_over or is_paused:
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


func _on_canvas_gui_input(event: InputEvent) -> void:
	if is_game_over or is_paused or not active_piece:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touch_active = true
			_touch_start_pos = event.position
			_touch_last_col_x = event.position.x
			_touch_start_msec = Time.get_ticks_msec()
			_touch_moved_horiz = false
		else:
			if _touch_active:
				var dt := Time.get_ticks_msec() - _touch_start_msec
				var delta_v: Vector2 = event.position - _touch_start_pos
				_touch_active = false
				if delta_v.y > float(cell_px) * 1.15 and absf(delta_v.y) > absf(delta_v.x) * 1.3 and dt < 420:
					hard_drop()
				elif not _touch_moved_horiz and delta_v.length() < 26.0 and dt < 280:
					cycle_piece()
	elif event is InputEventMouseMotion and _touch_active:
		var step_px := maxf(36.0, float(cell_px) * 0.82)
		var dx: float = event.position.x - _touch_last_col_x
		if absf(dx) >= step_px:
			var steps := int(dx / step_px)
			for _i in range(absi(steps)):
				move_horizontal(1 if steps > 0 else -1)
			_touch_last_col_x += float(steps) * step_px
			_touch_moved_horiz = true


func _on_resized() -> void:
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	if not is_instance_valid(_board_canvas):
		return
	var avail := _board_canvas.size
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(980.0, 1240.0)
	var side_panel_reserve := 152.0
	var usable_w := maxf(180.0, avail.x - side_panel_reserve - 28.0)
	var usable_h := maxf(320.0, avail.y - 24.0)
	cell_px = maxi(28, int(floor(minf(usable_w / float(COLS), usable_h / float(ROWS)))))
	board_pixel_size = Vector2(float(cell_px * COLS), float(cell_px * ROWS))
	var total_w := board_pixel_size.x + 16.0 + 132.0
	var start_x := maxf(10.0, floor((avail.x - total_w) * 0.5))
	board_origin = Vector2(start_x, maxf(10.0, floor((avail.y - board_pixel_size.y) * 0.5)))
	var next_h := float(cell_px * 3) + 68.0
	_next_box_rect = Rect2(
		Vector2(board_origin.x + board_pixel_size.x + 16.0, board_origin.y),
		Vector2(132.0, next_h)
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
	var tray_sb := _make_panel_box(Color(0.05, 0.22, 0.24, 0.72), 26, Color(0.98, 0.86, 0.48, 0.92), 4, 0, 0)
	tray_sb.border_width_bottom = 9
	_board_canvas.draw_style_box(tray_sb, tray_rect)

	# Grid cells & settled blocks
	for r in range(ROWS):
		for c in range(COLS):
			var crect := Rect2(_cell_top_left(Vector2i(c, r)) + Vector2(2, 2), Vector2(cell_px - 4, cell_px - 4))
			var c_bg := Color(0.10, 0.26, 0.28, 0.44) if (c + r) % 2 == 0 else Color(0.88, 0.98, 0.96, 0.26)
			_board_canvas.draw_rect(crect, c_bg, true)
			var cell := get_cell(Vector2i(c, r))
			var kind := str(cell.get("kind", "empty"))
			if kind == "organ":
				_draw_tile_sprite(Vector2i(c, r), str(cell.get("organ", "heart")), 1.0, false)
			elif kind == "toxin":
				var tkey := str(cell.get("toxin_type", "overload"))
				_board_canvas.draw_rect(crect, Color(0.86, 0.20, 0.18, 0.34), true)
				_draw_tile_sprite(Vector2i(c, r), tkey, 1.0, false)

	# Ghost piece & active falling 3-organ stack
	if active_piece and not is_game_over:
		var ghost_r := get_ghost_row(piece_col)
		if ghost_r > piece_row:
			for idx_g in range(3):
				var gr := ghost_r - (2 - idx_g)
				if gr >= 0 and gr < ROWS:
					var grect := Rect2(_cell_top_left(Vector2i(piece_col, gr)) + Vector2(5, 5), Vector2(cell_px - 10, cell_px - 10))
					_board_canvas.draw_rect(grect, Color(0.45, 1.0, 0.84, 0.16), true)
					_board_canvas.draw_rect(grect, Color(0.62, 1.0, 0.88, 0.62), false, 3.0)
					_draw_tile_sprite(Vector2i(piece_col, gr), piece_organs[idx_g], 0.30, false)

		var pulse_glow := 0.55 + 0.25 * sin(_anim_time * 6.0)
		for idx_p in range(3):
			var pr := piece_row - (2 - idx_p)
			if pr >= 0 and pr < ROWS:
				var prect := Rect2(_cell_top_left(Vector2i(piece_col, pr)) + Vector2(3, 3), Vector2(cell_px - 6, cell_px - 6))
				_board_canvas.draw_rect(prect, Color(1.0, 0.94, 0.56, pulse_glow), false, 3.5)
				_draw_tile_sprite(Vector2i(piece_col, pr), piece_organs[idx_p], 1.0, true)

	# NEXT Triplet Preview Capsule on the right
	var next_sb := _make_panel_box(Color(0.06, 0.24, 0.26, 0.82), 22, Color(0.96, 0.84, 0.44, 0.88), 3, 0, 0)
	_board_canvas.draw_style_box(next_sb, _next_box_rect)
	_board_canvas.draw_string(
		_font_bold,
		Vector2(_next_box_rect.position.x, _next_box_rect.position.y + 34.0),
		_loc_tr("BLOCK_NEXT"),
		HORIZONTAL_ALIGNMENT_CENTER,
		_next_box_rect.size.x,
		22,
		Color(1.0, 0.94, 0.68)
	)
	var preview_sz := minf(88.0, float(cell_px) * 0.86)
	for ni in range(mini(3, next_organs.size())):
		var tex: Texture2D = _textures.get(next_organs[ni] + "_happy", _textures.get(next_organs[ni], null))
		if tex != null:
			var nx := _next_box_rect.position.x + (_next_box_rect.size.x - preview_sz) * 0.5
			var ny := _next_box_rect.position.y + 48.0 + float(ni) * (preview_sz + 6.0)
			_board_canvas.draw_texture_rect(tex, Rect2(Vector2(nx, ny), Vector2(preview_sz, preview_sz)), false)


func _draw_tile_sprite(pos: Vector2i, sprite_key: String, alpha: float, use_happy: bool) -> void:
	var lookup := (sprite_key + "_happy") if (use_happy and _textures.has(sprite_key + "_happy")) else sprite_key
	var tex: Texture2D = _textures.get(lookup, _textures.get(sprite_key, null))
	if tex == null:
		return
	var pad := maxf(3.0, float(cell_px) * 0.04)
	var rect := Rect2(_cell_top_left(pos) + Vector2(pad, pad), Vector2(float(cell_px) - pad * 2.0, float(cell_px) - pad * 2.0))
	_board_canvas.draw_texture_rect(tex, rect, false, Color(1.0, 1.0, 1.0, alpha))
