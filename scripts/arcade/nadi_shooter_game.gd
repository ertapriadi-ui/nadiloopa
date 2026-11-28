class_name NadiShooterGame
extends Control
## Nadi Shooter (8x11 Hex Grid 3D Organ Bubble Shooter Arcade Mode):
## Dotted aim line with wall bounce reflection, shooter bubble swap,
## 3+ connected organ pop, and top-ceiling BFS floating avalanche bonus.

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)

const COLS: int = 8
const ROWS: int = 11 # Rows 0..9 active hex arena, Row 10 = lower danger line
const ROW_SIN60: float = 0.8660254
const SHOTS_PER_PUSH: int = 7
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
	"muscle_happy": "res://assets/sprites/tiles/organ_muscle_happy.png"
}

const ORGAN_AIM_COLORS := {
	"heart": Color(1.0, 0.42, 0.56, 0.94),
	"brain": Color(0.78, 0.56, 1.0, 0.94),
	"lungs": Color(0.38, 0.94, 0.98, 0.94),
	"kidneys": Color(1.0, 0.72, 0.34, 0.94),
	"stomach": Color(1.0, 0.60, 0.32, 0.94),
	"liver": Color(1.0, 0.88, 0.28, 0.94),
	"muscle": Color(0.98, 0.38, 0.70, 0.94)
}

var grid: Array = [] # ROWS x COLS strings ("" or organ key)
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var row_parity: int = 0
var current_organ: String = "heart"
var next_organ: String = "brain"
var aim_angle: float = -PI * 0.5
var shots_fired: int = 0
var shots_until_push: int = SHOTS_PER_PUSH
var total_popped: int = 0
var total_avalanche: int = 0
var wave_initial_bubbles: int = 32
var is_game_over: bool = false
var is_paused: bool = false

# Geometry
var bubble_d: float = 84.0
var arena_origin: Vector2 = Vector2.ZERO
var arena_size: Vector2 = Vector2.ZERO
var launcher_pos: Vector2 = Vector2.ZERO

# Aiming & Projectile state
var _aiming: bool = false
var _cached_traj: Dictionary = {}
var _flying_active: bool = false
var _flying_organ: String = ""
var _flying_points: Array[Vector2] = []
var _flying_landing: Vector2i = Vector2i(-1, -1)
var _flying_bounces: int = 0
var _flying_idx_f: float = 0.0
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
	var normal := _make_panel_box(bg, 18, bg.darkened(0.32), 2, 18, 10)
	normal.border_width_bottom = 6
	var hover := _make_panel_box(bg.lightened(0.10), 18, bg.darkened(0.28), 2, 18, 10)
	hover.border_width_bottom = 6
	var pressed := _make_panel_box(bg.darkened(0.10), 18, bg.darkened(0.38), 2, 18, 12)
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

	_btn_swap = Button.new()
	_btn_swap.custom_minimum_size = Vector2(0, 84)
	_style_ctrl_btn(_btn_swap, Color(0.84, 0.46, 0.12), 30)
	_btn_swap.pressed.connect(func(): swap_bubbles())
	ctrl_vb.add_child(_btn_swap)

	refresh_localized_texts()


func refresh_localized_texts() -> void:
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


func setup_game(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	score = 0
	wave = 1
	row_parity = 0
	shots_fired = 0
	shots_until_push = SHOTS_PER_PUSH
	total_popped = 0
	total_avalanche = 0
	is_game_over = false
	is_paused = false
	_flying_active = false
	_aiming = false
	aim_angle = -PI * 0.5

	clear_grid()
	_populate_wave_rows(4)
	current_organ = _pick_shooter_organ()
	next_organ = _pick_shooter_organ(current_organ)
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
		for c in range(COLS):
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


func _active_organ_count() -> int:
	if wave >= 5:
		return 7
	if wave >= 3:
		return 6
	return 4 if wave == 1 else 5


func _populate_wave_rows(num_rows: int) -> void:
	clear_grid()
	row_parity = 0
	var pool_n := _active_organ_count()
	for r in range(mini(num_rows, ROWS - 3)):
		for c in range(COLS):
			# Spawn clustered pairs occasionally so juicy 3+ & avalanche setups appear naturally!
			if c > 0 and rng.randf() < 0.36 and str(grid[r][c - 1]) != "":
				grid[r][c] = grid[r][c - 1]
			else:
				grid[r][c] = ORGANS[rng.randi_range(0, pool_n - 1)]
	wave_initial_bubbles = maxi(1, count_occupied())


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
	var present := _get_present_organs()
	if present.is_empty():
		var pool_n := _active_organ_count()
		return ORGANS[rng.randi_range(0, pool_n - 1)]
	if present.size() > 1 and prefer_diff_from != "":
		var filtered: Array[String] = []
		for o in present:
			if o != prefer_diff_from:
				filtered.append(o)
		if not filtered.is_empty():
			return filtered[rng.randi_range(0, filtered.size() - 1)]
	return present[rng.randi_range(0, present.size() - 1)]


func swap_bubbles() -> bool:
	if is_game_over or is_paused or _flying_active:
		return false
	var tmp := current_organ
	current_organ = next_organ
	next_organ = tmp
	_play_sfx("tile_select", 1.15, -2.0)
	_haptic(10)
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
	var step_len := maxf(4.0, bubble_d * 0.16)
	var points: Array[Vector2] = [cur]
	var bounces := 0
	var hit_occupied := Vector2i(-1, -1)
	var collide_dist_sq := pow(bubble_d * 0.86, 2.0)

	for _step in range(420):
		var nxt := cur + dir * step_len
		if nxt.x < left_wall:
			nxt.x = left_wall + (left_wall - nxt.x)
			dir.x = absf(dir.x)
			bounces += 1
			points.append(Vector2(left_wall, cur.y))
			if bounces > max_bounces:
				cur = Vector2(left_wall, cur.y)
				break
		elif nxt.x > right_wall:
			nxt.x = right_wall - (nxt.x - right_wall)
			dir.x = -absf(dir.x)
			bounces += 1
			points.append(Vector2(right_wall, cur.y))
			if bounces > max_bounces:
				cur = Vector2(right_wall, cur.y)
				break

		cur = nxt
		points.append(cur)

		if cur.y <= top_ceiling:
			cur.y = top_ceiling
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
		points.append(cell_center(landing))

	return {
		"angle": clamped_ang,
		"points": points,
		"bounces": bounces,
		"landing_cell": landing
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

	# Fallback: nearest empty cell anchored to row 0 or adjacent to an occupied bubble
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
	if is_game_over or is_paused or _flying_active:
		return {"shot": false}
	var traj := compute_aim_trajectory(angle_rad)
	var landing: Vector2i = traj.get("landing_cell", Vector2i(-1, -1))
	if not is_in_bounds(landing):
		return {"shot": false}

	var fired_organ := current_organ
	current_organ = next_organ
	next_organ = _pick_shooter_organ(current_organ)
	shots_fired += 1
	_play_sfx("valid_release", 1.12)
	_haptic(14)
	_update_swap_button_label()

	if instant or DisplayServer.get_name() == "headless":
		var res := resolve_shot_at_cell(landing, fired_organ, int(traj.get("bounces", 0)))
		res["shot"] = true
		return res

	_flying_active = true
	_flying_organ = fired_organ
	_flying_points = traj.get("points", [])
	_flying_landing = landing
	_flying_bounces = int(traj.get("bounces", 0))
	_flying_idx_f = 0.0
	return {"shot": true, "animating": true, "landing_cell": landing, "bounces": _flying_bounces}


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
	var cluster := find_connected_same_organ(landing_cell)
	var popped_count := 0
	var avalanche_count := 0
	var score_gained := 0
	var wave_cleared := false
	var mult_lab := _organ_mult()

	if cluster.size() >= 3:
		popped_count = cluster.size()
		for p in cluster:
			if is_instance_valid(_vfx):
				_vfx.spawn_tile_burst(cell_center(p), shot_organ, int(bubble_d), cluster.size() >= 4)
			set_bubble(p, "")

		var floating := find_floating_avalanche()
		avalanche_count = floating.size()
		for fp in floating:
			var f_org := get_bubble(fp)
			if is_instance_valid(_vfx):
				_vfx.spawn_tile_burst(cell_center(fp), f_org if f_org != "" else "heart", int(bubble_d), true)
			set_bubble(fp, "")

		total_popped += popped_count
		total_avalanche += avalanche_count

		var bounce_bonus := wall_bounces * 45
		var raw_pts := popped_count * 65 + avalanche_count * 130 + bounce_bonus
		score_gained = int(round(float(raw_pts) * mult_lab))
		score += score_gained

		if avalanche_count > 0 or popped_count >= 5:
			_play_sfx("match_large", 1.12)
			_play_sfx("star_pop", 1.15)
			_haptic(34)
		else:
			_play_sfx("match_small", 1.05)
			_haptic(16)

		if is_instance_valid(_vfx):
			_vfx.spawn_floating_text(cell_center(landing_cell), "+%d" % score_gained, Color(1.0, 0.92, 0.34), 30)
			if avalanche_count > 0:
				_vfx.spawn_combo_banner(_arena_center(), _loc_tr("SHOOTER_BANNER_AVALANCHE", {"count": avalanche_count}), Color(0.36, 0.98, 0.72))
	else:
		_play_sfx("tile_refill", 1.05, -2.0)

	# Check if entire board is cleared -> Wave Clear!
	if count_occupied() == 0:
		wave_cleared = true
		var cleared_w := wave
		wave += 1
		var wave_bonus := int(round(500.0 * mult_lab))
		score += wave_bonus
		score_gained += wave_bonus
		shots_until_push = SHOTS_PER_PUSH
		_populate_wave_rows(mini(6, 3 + wave / 2))
		_play_sfx("victory")
		if is_instance_valid(_vfx):
			_vfx.spawn_combo_banner(_arena_center(), _loc_tr("SHOOTER_BANNER_WAVE", {"wave": cleared_w}), Color(1.0, 0.88, 0.28))
			_vfx.spawn_confetti_burst(Rect2(arena_origin, arena_size))
	else:
		shots_until_push -= 1
		if shots_until_push <= 0:
			shots_until_push = SHOTS_PER_PUSH
			push_ceiling_row()

	# Refresh shooter colors if current_organ vanished from board
	var present := _get_present_organs()
	if not present.is_empty():
		if current_organ not in present:
			current_organ = _pick_shooter_organ()
		if next_organ not in present:
			next_organ = _pick_shooter_organ(current_organ)
		_update_swap_button_label()

	# Danger line check (row == ROWS - 1)
	if _has_bubble_in_danger_row():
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


func push_ceiling_row() -> void:
	for r in range(ROWS - 1, 0, -1):
		for c in range(COLS):
			grid[r][c] = grid[r - 1][c]
	row_parity = 1 - row_parity
	var pool_n := _active_organ_count()
	for c in range(COLS):
		grid[0][c] = ORGANS[rng.randi_range(0, pool_n - 1)]
	_play_sfx("hazard_warning", 1.0, -3.0)


func _has_bubble_in_danger_row() -> bool:
	for c in range(COLS):
		if get_bubble(Vector2i(c, ROWS - 1)) != "":
			return true
	return false


func _trigger_game_over(reason_key: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	_flying_active = false
	_play_sfx("defeat")
	_haptic(45)
	game_over.emit(score, wave, reason_key, {
		"total_popped": total_popped,
		"total_avalanche": total_avalanche,
		"shots_fired": shots_fired
	})


func _emit_hud() -> void:
	var rem := count_occupied()
	var sub := _loc_tr("SHOOTER_SUB_STATUS", {
		"wave": wave,
		"left": rem,
		"push": shots_until_push
	})
	var prog := clampf(1.0 - (float(rem) / float(maxi(1, wave_initial_bubbles))), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, prog)


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_anim_time += delta
	if _flying_active and not is_paused:
		var pts_count := _flying_points.size()
		if pts_count <= 1:
			_flying_active = false
			resolve_shot_at_cell(_flying_landing, _flying_organ, _flying_bounces)
		else:
			var speed_pts_per_sec := maxf(45.0, float(pts_count) * 4.8)
			_flying_idx_f += delta * speed_pts_per_sec
			if _flying_idx_f >= float(pts_count - 1):
				_flying_active = false
				resolve_shot_at_cell(_flying_landing, _flying_organ, _flying_bounces)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()


func _update_aim_from_point(pt: Vector2) -> void:
	var dv := pt - launcher_pos
	if dv.y > -24.0:
		dv.y = -24.0
	aim_angle = clampf(atan2(dv.y, dv.x), -PI + 0.22, -0.22)
	_cached_traj = compute_aim_trajectory(aim_angle)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _on_canvas_gui_input(event: InputEvent) -> void:
	if is_game_over or is_paused or _flying_active:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# Tapping directly on launcher swaps bubbles!
			if event.position.distance_to(launcher_pos) <= bubble_d * 0.95:
				swap_bubbles()
				return
			_aiming = true
			_update_aim_from_point(event.position)
		else:
			if _aiming:
				_aiming = false
				_update_aim_from_point(event.position)
				shoot_at_angle(aim_angle, false)
	elif event is InputEventMouseMotion and _aiming:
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
	var usable_w := maxf(240.0, avail.x - 28.0)
	var usable_h := maxf(360.0, avail.y - 24.0)
	# Width = (COLS + 0.5) * bubble_d; Height = (1.0 + (ROWS - 1) * sin60 + 2.1 launcher zone) * bubble_d
	var total_h_units := 1.0 + float(ROWS - 1) * ROW_SIN60 + 1.95
	bubble_d = maxf(28.0, floor(minf(usable_w / (float(COLS) + 0.5), usable_h / total_h_units)))
	arena_size = Vector2((float(COLS) + 0.5) * bubble_d, total_h_units * bubble_d)
	arena_origin = Vector2(
		floor((avail.x - arena_size.x) * 0.5),
		maxf(10.0, floor((avail.y - arena_size.y) * 0.5))
	)
	launcher_pos = Vector2(
		arena_origin.x + arena_size.x * 0.5,
		arena_origin.y + arena_size.y - bubble_d * 0.78
	)
	_cached_traj.clear()


func _arena_center() -> Vector2:
	return arena_origin + arena_size * 0.5


func _draw_arena() -> void:
	if arena_size.x <= 0.0:
		_recompute_geometry()
	var tray_rect := Rect2(arena_origin - Vector2(10, 10), arena_size + Vector2(20, 20))
	var tray_sb := _make_panel_box(Color(0.05, 0.20, 0.26, 0.74), 26, Color(0.98, 0.86, 0.48, 0.92), 4, 0, 0)
	tray_sb.border_width_bottom = 9
	_board_canvas.draw_style_box(tray_sb, tray_rect)

	# Subtle hex slot guides on rows 0..ROWS-2
	for r in range(ROWS - 1):
		for c in range(COLS):
			var cc := cell_center(Vector2i(c, r))
			_board_canvas.draw_circle(cc, bubble_d * 0.42, Color(0.84, 0.98, 0.96, 0.06))

	# Danger line at top of Row ROWS - 1
	var danger_y := cell_center(Vector2i(0, ROWS - 1)).y - bubble_d * 0.48
	var seg_w := 22.0
	var gx := arena_origin.x + 8.0
	while gx < arena_origin.x + arena_size.x - 8.0:
		var end_x := minf(gx + seg_w, arena_origin.x + arena_size.x - 8.0)
		_board_canvas.draw_line(Vector2(gx, danger_y), Vector2(end_x, danger_y), Color(1.0, 0.36, 0.34, 0.82), 4.0)
		gx += seg_w * 1.8

	# Dotted Aim Line + Wall Bounce Preview + Target Landing Ring
	if not is_game_over and not _flying_active:
		if _cached_traj.is_empty():
			_cached_traj = compute_aim_trajectory(aim_angle)
		var pts: Array = _cached_traj.get("points", [])
		var aim_col: Color = ORGAN_AIM_COLORS.get(current_organ, Color(1.0, 0.94, 0.52, 0.92))
		var dot_spacing := maxf(16.0, bubble_d * 0.30)
		var dist_acc := 0.0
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
				var dp := p0 + dir_n * d
				_board_canvas.draw_circle(dp, 5.5, Color(0.02, 0.10, 0.12, 0.65))
				_board_canvas.draw_circle(dp, 4.0, aim_col)
				d += dot_spacing
			dist_acc = slen - (d - dot_spacing)

		var landing: Vector2i = _cached_traj.get("landing_cell", Vector2i(-1, -1))
		if is_in_bounds(landing):
			var lc := cell_center(landing)
			_board_canvas.draw_arc(lc, bubble_d * 0.44, 0.0, TAU, 24, aim_col, 3.5)

	# Settled hex bubbles
	for r in range(ROWS):
		for c in range(COLS):
			var org := get_bubble(Vector2i(c, r))
			if org != "":
				_draw_bubble_at(cell_center(Vector2i(c, r)), org, bubble_d * 0.95, false)

	# Launcher base ring + Current Organ + Next Organ preview
	_board_canvas.draw_circle(launcher_pos, bubble_d * 0.60, Color(0.08, 0.32, 0.34, 0.85))
	_board_canvas.draw_arc(launcher_pos, bubble_d * 0.60, 0.0, TAU, 32, Color(1.0, 0.88, 0.42, 0.95), 4.0)
	if not _flying_active and not is_game_over:
		_draw_bubble_at(launcher_pos, current_organ, bubble_d * 0.96, true)

	var next_pos := launcher_pos + Vector2(bubble_d * 1.32, bubble_d * 0.14)
	_board_canvas.draw_circle(next_pos, bubble_d * 0.40, Color(0.08, 0.26, 0.30, 0.82))
	_board_canvas.draw_arc(next_pos, bubble_d * 0.40, 0.0, TAU, 24, Color(0.76, 0.96, 0.90, 0.78), 2.5)
	_draw_bubble_at(next_pos, next_organ, bubble_d * 0.66, false)

	# Active flying shot bubble
	if _flying_active and not _flying_points.is_empty():
		var idx0 := clampi(int(floor(_flying_idx_f)), 0, _flying_points.size() - 1)
		var idx1 := mini(idx0 + 1, _flying_points.size() - 1)
		var frac := _flying_idx_f - float(idx0)
		var fpos: Vector2 = _flying_points[idx0].lerp(_flying_points[idx1], frac)
		_draw_bubble_at(fpos, _flying_organ, bubble_d * 0.96, true)


func _draw_bubble_at(center: Vector2, organ: String, sz: float, happy: bool) -> void:
	var glow_col: Color = ORGAN_AIM_COLORS.get(organ, Color(1, 1, 1, 0.8))
	_board_canvas.draw_circle(center, sz * 0.48, Color(glow_col.r, glow_col.g, glow_col.b, 0.24))
	_board_canvas.draw_arc(center, sz * 0.48, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.42), 2.0)
	var key := (organ + "_happy") if (happy and _textures.has(organ + "_happy")) else organ
	var tex: Texture2D = _textures.get(key, _textures.get(organ, null))
	if tex != null:
		var rect := Rect2(center - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz))
		_board_canvas.draw_texture_rect(tex, rect, false)
