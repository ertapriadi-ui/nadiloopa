class_name NadiSortGame
extends Control
## Nadi Sort (3D Crystal Kidney Detox Tube Sort — v3.4.0 Guaranteed-Solvable XL Edition):
## Pour matching 3D organs between large crystal tubes until every tube holds 4 pure identical organs.
## Features solver-verified 100% solvable waves, smooth parabolic pour arcs, Villain Toxin tube seals
## (unlocked automatically upon purifying your first tube!), +1 Extra Tube per wave,
## and 8-second Zona Harmoni (Fever x2 Score + Do-Re-Mi scale).
## v4.2.0: per-wave move budget (goal*4 + max(2, 10-wave)) — running out = game over; Undo limited
## (Easy 5 / Medium 3 / Hard 1, +1 move each), 1 free Hint per wave then 2 moves each, deadlock reshuffle
## costs 4 moves and the +1 Tube costs 5 moves from Wave 3.

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const TUBE_CAP: int = 4
const POUR_DURATION: float = 0.15
const FEVER_DURATION_SEC: float = 8.0
const ORGANS: Array[String] = ["kidneys", "liver", "heart", "lungs", "brain", "stomach", "muscle"]
const TOXIN_SPRITES: Array[String] = ["overload", "overload_soda", "overload_snack", "overload_smoke"]
# v4.2.0 difficulty rebalance: per-wave move budget + limited helpers
const DFS_STEP_LIMIT: int = 5000
const HINT_DFS_STEP_LIMIT: int = 1200
const UNDO_MOVE_COST: int = 1
const HINT_MOVE_COST: int = 2
const FREE_HINTS_PER_WAVE: int = 1
const RESHUFFLE_MOVE_COST: int = 4
const EXTRA_TUBE_MOVE_COST: int = 5
const EXTRA_TUBE_COST_FROM_WAVE: int = 3
const SECOND_WIND_BONUS_MOVES: int = 8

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

var tubes: Array = [] # Array of Array[String] (bottom = index 0, top = back())
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var goal_pure_tubes: int = 4
var moves_count: int = 0 # moves spent in the CURRENT wave (pours + helper costs); reset every wave
var moves_limit: int = 20 # per-wave move budget: goal_pure_tubes * 4 + maxi(2, 10 - wave)
var total_moves: int = 0
var undos_used: int = 0
var hints_used: int = 0
var second_wind_used: bool = false
var tubes_purified_total: int = 0
var toxins_cleared: int = 0
var extra_tube_used: bool = false
var sealed_tube_idx: int = -1
var sealed_toxin_sprite: String = "overload"
var selected_tube: int = -1
var pure_streak: int = 0
var fever_gauge: float = 0.0
var fever_timer: float = 0.0
var fever_triggers: int = 0
var captain_charge: float = 0.0
var bonus_coins_collected: int = 0
var is_game_over: bool = false
var is_paused: bool = false
var pause_on_level_complete: bool = false
var awaiting_next_level: bool = false
var difficulty: String = "medium"
var _perks: Dictionary = {}
var _fever_max_dur: float = FEVER_DURATION_SEC
var force_animate_in_tests: bool = false

var _undo_stack: Array[Dictionary] = []
var _flying_pours: Array[Dictionary] = []
var _tube_rects: Array[Rect2] = []
var _fever_bar_rect: Rect2 = Rect2()
var _icon_px: float = 88.0
var _anim_time: float = 0.0
var _seen_touch_input: bool = false
var _drag_touch_id: int = -1
var _press_tube: int = -1
var _press_pos: Vector2 = Vector2.ZERO
var _drag_pos: Vector2 = Vector2.ZERO
var _drag_moved: bool = false
var hint_pair: Array[int] = []
var _hint_timer: float = 0.0

var _textures: Dictionary = {}
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label
var _btn_hint: Button
var _btn_undo: Button
var _btn_extra_tube: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_assets()
	_build_internal_ui()
	resized.connect(_on_resized)
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_signal("settings_changed"):
		sm.connect("settings_changed", _apply_font_sizes)
	if tubes.is_empty():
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
	btn.add_theme_stylebox_override("disabled", _make_panel_box(Color(0.32, 0.38, 0.40, 0.85), 20, Color(0.22, 0.28, 0.30), 2, 18, 12))


func _build_internal_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	_board_canvas = Control.new()
	_board_canvas.name = "SortTubesCanvas"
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

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 12)
	ctrl_vb.add_child(btn_hb)

	_btn_hint = Button.new()
	_btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_hint.custom_minimum_size = Vector2(0, 88)
	_btn_hint.pressed.connect(func(): trigger_hint())
	btn_hb.add_child(_btn_hint)

	_btn_undo = Button.new()
	_btn_undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_undo.custom_minimum_size = Vector2(0, 88)
	_btn_undo.pressed.connect(func(): undo_last_move())
	btn_hb.add_child(_btn_undo)

	_btn_extra_tube = Button.new()
	_btn_extra_tube.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_extra_tube.custom_minimum_size = Vector2(0, 88)
	_btn_extra_tube.pressed.connect(func(): add_extra_tube())
	btn_hb.add_child(_btn_extra_tube)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(28))
	if is_instance_valid(_btn_hint):
		_style_ctrl_btn(_btn_hint, Color(0.88, 0.54, 0.10), _fs(31))
	if is_instance_valid(_btn_undo):
		_style_ctrl_btn(_btn_undo, Color(0.14, 0.50, 0.68), _fs(31))
	if is_instance_valid(_btn_extra_tube):
		_style_ctrl_btn(_btn_extra_tube, Color(0.56, 0.26, 0.78), _fs(31))


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("SORT_TIP")
	_sync_helper_buttons()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _sync_helper_buttons() -> void:
	if is_instance_valid(_btn_hint):
		_btn_hint.text = _loc_tr("SORT_BTN_HINT", {"cost": get_hint_cost(), "free": get_free_hints_left()})
	if is_instance_valid(_btn_undo):
		_btn_undo.text = _loc_tr("SORT_BTN_UNDO", {"left": get_undos_left(), "cost": UNDO_MOVE_COST})
		_btn_undo.disabled = not can_undo()
	if is_instance_valid(_btn_extra_tube):
		_btn_extra_tube.text = _loc_tr("SORT_BTN_TUBE_USED" if extra_tube_used else "SORT_BTN_TUBE", {"cost": get_extra_tube_cost()})
		_btn_extra_tube.disabled = not can_add_extra_tube()
	if is_instance_valid(_lbl_tip):
		if not tubes.is_empty() and not is_wave_solved() and not has_any_valid_move():
			_lbl_tip.text = _loc_tr("SORT_NO_MOVES_TIP")
			_lbl_tip.add_theme_color_override("font_color", Color(0.80, 0.22, 0.08))
		else:
			_lbl_tip.text = _loc_tr("SORT_TIP")
			_lbl_tip.add_theme_color_override("font_color", Color(0.05, 0.25, 0.24))


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


func _goal_tubes_for_wave(w: int) -> int:
	if difficulty == "easy":
		return clampi(3 + w / 2, 3, 6)
	if difficulty == "hard":
		return clampi(4 + (w + 1) / 2, 5, 7)
	return clampi(3 + (w + 1) / 2, 4, 7)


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
	moves_count = 0
	total_moves = 0
	second_wind_used = false
	tubes_purified_total = 0
	toxins_cleared = 0
	pure_streak = 0
	fever_gauge = 0.0
	fever_timer = 0.0
	fever_triggers = 0
	captain_charge = 0.0
	bonus_coins_collected = 0
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	_flying_pours.clear()
	_set_fever_audio(false)

	generate_wave(1)
	_recompute_geometry()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


static func is_tube_pure_complete(t: Array) -> bool:
	if t.size() != TUBE_CAP:
		return false
	var first := str(t[0])
	if first == "":
		return false
	for i in range(1, TUBE_CAP):
		if str(t[i]) != first:
			return false
	return true


func count_pure_tubes() -> int:
	var n := 0
	for t in tubes:
		if is_tube_pure_complete(t):
			n += 1
	return n


func is_wave_solved() -> bool:
	return count_pure_tubes() >= goal_pure_tubes


func _clone_tubes(src: Array) -> Array:
	var out: Array = []
	for t in src:
		out.append((t as Array).duplicate())
	return out


func generate_wave(wave_num: int) -> void:
	wave = maxi(1, wave_num)
	awaiting_next_level = false
	selected_tube = -1
	extra_tube_used = false
	_undo_stack.clear()
	_flying_pours.clear()
	hint_pair.clear()
	_hint_timer = 0.0
	moves_count = 0
	undos_used = 0
	hints_used = 0

	goal_pure_tubes = _goal_tubes_for_wave(wave)
	moves_limit = compute_moves_limit(goal_pure_tubes, wave)
	var use_seal := (wave >= 4) if difficulty == "easy" else ((wave >= 2) if difficulty == "hard" else (wave >= 3))
	sealed_toxin_sprite = TOXIN_SPRITES[(wave - 1) % TOXIN_SPRITES.size()]

	# Build pool of goal_pure_tubes * 4 organs and verify 100% forward solvability via bounded DFS!
	var chosen_organs: Array[String] = []
	for i in range(goal_pure_tubes):
		chosen_organs.append(ORGANS[i % ORGANS.size()])

	var found_valid := false
	for _attempt in range(25):
		var bag: Array[String] = []
		for org in chosen_organs:
			for _k in range(TUBE_CAP):
				bag.append(org)
		# Fisher-Yates shuffle
		for idx in range(bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, idx)
			var tmp := bag[idx]
			bag[idx] = bag[j]
			bag[j] = tmp

		var candidate: Array = []
		for t_i in range(goal_pure_tubes):
			var arr: Array[String] = []
			for s_i in range(TUBE_CAP):
				arr.append(bag[t_i * TUBE_CAP + s_i])
			candidate.append(arr)
		# 2 open empty buffer tubes (3 on Easy Waves 1-2); on sealed waves, add a bonus empty tube sealed by a Toxin!
		var cand_seal := _append_buffer_tubes(candidate, use_seal)

		# Reject if any tube was accidentally pre-solved
		var any_pre_pure := false
		for ct in candidate:
			if is_tube_pure_complete(ct):
				any_pre_pure = true
				break
		if any_pre_pure:
			continue

		# v4.2.0: must be solvable AND the solver's line must fit inside the wave's move budget
		var sol_depth := _solve_depth_dfs(candidate, cand_seal, goal_pure_tubes)
		if sol_depth >= 0 and sol_depth <= moves_limit:
			tubes = candidate
			sealed_tube_idx = cand_seal
			found_valid = true
			break

	if not found_valid:
		# Randomized cyclic-rotation fallback: organ relabeling + tube order shuffle keeps the
		# structurally-solvable [a, b, c, b] pattern while varying the layout every wave.
		var last_resort: Array = []
		var last_seal := -1
		for _fb_attempt in range(8):
			var perm: Array[String] = chosen_organs.duplicate()
			for pi in range(perm.size() - 1, 0, -1):
				var pj := rng.randi_range(0, pi)
				var ptmp: String = perm[pi]
				perm[pi] = perm[pj]
				perm[pj] = ptmp
			var filled: Array = []
			for t_i in range(goal_pure_tubes):
				var arr2: Array[String] = [
					perm[t_i],
					perm[(t_i + 1) % goal_pure_tubes],
					perm[(t_i + 2) % goal_pure_tubes],
					perm[(t_i + 1) % goal_pure_tubes]
				]
				filled.append(arr2)
			for fi in range(filled.size() - 1, 0, -1):
				var fj := rng.randi_range(0, fi)
				var ftmp: Array = filled[fi]
				filled[fi] = filled[fj]
				filled[fj] = ftmp
			var fb_seal := _append_buffer_tubes(filled, use_seal)
			last_resort = filled
			last_seal = fb_seal
			var fb_depth := _solve_depth_dfs(filled, fb_seal, goal_pure_tubes)
			if fb_depth >= 0 and fb_depth <= moves_limit:
				break
		tubes = last_resort
		sealed_tube_idx = last_seal

	_recompute_geometry()
	_sync_helper_buttons()
	_emit_hud()


## v4.2.0 move budget for a wave: goal tubes * 4 + a shrinking buffer (min 2).
static func compute_moves_limit(goal_n: int, wave_num: int) -> int:
	return goal_n * 4 + maxi(2, 10 - wave_num)


func get_moves_left() -> int:
	return maxi(0, moves_limit - moves_count)


func _undo_limit_per_wave() -> int:
	if difficulty == "easy":
		return 5
	if difficulty == "hard":
		return 1
	return 3


func get_undos_left() -> int:
	return maxi(0, _undo_limit_per_wave() - undos_used)


func get_free_hints_left() -> int:
	return maxi(0, FREE_HINTS_PER_WAVE - hints_used)


func get_hint_cost() -> int:
	return 0 if get_free_hints_left() > 0 else HINT_MOVE_COST


func get_extra_tube_cost() -> int:
	return EXTRA_TUBE_MOVE_COST if wave >= EXTRA_TUBE_COST_FROM_WAVE else 0


## Appends the empty buffer tubes (and optional Toxin-sealed tube) to a layout. Returns sealed index or -1.
func _append_buffer_tubes(layout: Array, use_seal: bool) -> int:
	layout.append([])
	layout.append([])
	if difficulty == "easy" and not use_seal and wave <= 2:
		layout.append([])
	if use_seal:
		layout.append([])
		return layout.size() - 1
	return -1


## Spends helper/penalty moves from the wave budget. Returns true if the budget is now exhausted (game over).
func _spend_moves(cost: int) -> bool:
	if cost <= 0:
		return false
	moves_count += cost
	total_moves += cost
	return _check_moves_exhausted()


func _check_moves_exhausted() -> bool:
	if is_game_over or awaiting_next_level or is_wave_solved():
		return false
	if moves_count >= moves_limit:
		_trigger_game_over("SORT_REASON_MOVES")
		return true
	return false


func _trigger_game_over(reason_key: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	awaiting_next_level = false
	selected_tube = -1
	hint_pair.clear()
	fever_timer = 0.0
	cancel_active_gesture()
	_set_fever_audio(false)
	_play_sfx("defeat")
	_haptic(40)
	_sync_helper_buttons()
	_emit_hud()
	game_over.emit(score, wave, reason_key, {
		"total_moves": total_moves,
		"tubes_purified": tubes_purified_total,
		"organs_cleared": tubes_purified_total * TUBE_CAP,
		"toxins_cleared": toxins_cleared,
		"fever_triggers": fever_triggers
	})


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	moves_limit = maxi(moves_limit, moves_count) + SECOND_WIND_BONUS_MOVES
	if not has_any_valid_move() and not is_wave_solved():
		reshuffle_unpurified_tubes()
	_play_sfx("victory", 1.06)
	_haptic(30)
	_sync_helper_buttons()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func _verify_solvable_dfs(start_tubes: Array, start_seal: int, goal_n: int, max_steps: int = DFS_STEP_LIMIT) -> bool:
	return _solve_depth_dfs(start_tubes, start_seal, goal_n, max_steps) >= 0


## Bounded DFS solver. Returns the number of pours in the first solution found, or -1 if none within max_steps.
func _solve_depth_dfs(start_tubes: Array, start_seal: int, goal_n: int, max_steps: int = DFS_STEP_LIMIT) -> int:
	var visited: Dictionary = {}
	var stack: Array[Dictionary] = [{"tubes": _clone_tubes(start_tubes), "seal": start_seal, "depth": 0}]
	var steps := 0
	while not stack.is_empty() and steps < max_steps:
		steps += 1
		var cur: Dictionary = stack.pop_back()
		var ctubes: Array = cur["tubes"]
		var cseal: int = int(cur["seal"])
		var cdepth: int = int(cur["depth"])

		var pure_n := 0
		var sig_parts := PackedStringArray()
		for idx in range(ctubes.size()):
			var t: Array = ctubes[idx]
			if is_tube_pure_complete(t):
				pure_n += 1
			sig_parts.append(",".join(PackedStringArray(t)) + ("*" if idx == cseal else ""))
		if pure_n >= goal_n:
			return cdepth
		if pure_n >= 1 and cseal >= 0:
			cseal = -1
		var sig := "|".join(sig_parts)
		if visited.has(sig):
			continue
		visited[sig] = true

		# Push pours onto empty tubes first so matching-top pours are explored first (shorter solutions).
		var to_empty: Array[Dictionary] = []
		var to_match: Array[Dictionary] = []
		for i in range(ctubes.size()):
			if i == cseal:
				continue
			var src: Array = ctubes[i]
			if src.is_empty() or is_tube_pure_complete(src):
				continue
			var top_org := str(src[src.size() - 1])
			var run_len := 1
			for k in range(src.size() - 2, -1, -1):
				if str(src[k]) == top_org:
					run_len += 1
				else:
					break
			var src_uniform := (run_len == src.size())

			for j in range(ctubes.size()):
				if i == j or j == cseal:
					continue
				var dst: Array = ctubes[j]
				if dst.size() >= TUBE_CAP:
					continue
				# Prune pointless pouring an entire uniform partial tube into another empty tube
				if src_uniform and dst.is_empty():
					continue
				if dst.is_empty() or str(dst[dst.size() - 1]) == top_org:
					var next_t := _clone_tubes(ctubes)
					var move_cnt := mini(run_len, TUBE_CAP - dst.size())
					for _m in range(move_cnt):
						var val: String = (next_t[i] as Array).pop_back()
						(next_t[j] as Array).append(val)
					var entry: Dictionary = {"tubes": next_t, "seal": cseal, "depth": cdepth + 1}
					if dst.is_empty():
						to_empty.append(entry)
					else:
						to_match.append(entry)
		stack.append_array(to_empty)
		stack.append_array(to_match)
	return -1


func can_pour(from_idx: int, to_idx: int) -> bool:
	if from_idx < 0 or from_idx >= tubes.size() or to_idx < 0 or to_idx >= tubes.size():
		return false
	if from_idx == to_idx or from_idx == sealed_tube_idx or to_idx == sealed_tube_idx:
		return false
	var src: Array = tubes[from_idx]
	var dst: Array = tubes[to_idx]
	if src.is_empty() or is_tube_pure_complete(src) or dst.size() >= TUBE_CAP:
		return false
	if dst.is_empty():
		return true
	return str(dst[dst.size() - 1]) == str(src[src.size() - 1])


func pour_tube(from_idx: int, to_idx: int) -> Dictionary:
	if is_game_over or is_paused or not can_pour(from_idx, to_idx):
		return {"poured": false, "count": 0}

	_undo_stack.append({
		"tubes": _clone_tubes(tubes),
		"sealed_tube_idx": sealed_tube_idx
	})

	var src: Array = tubes[from_idx]
	var dst: Array = tubes[to_idx]
	var top_org := str(src[src.size() - 1])
	var run_len := 0
	for k in range(src.size() - 1, -1, -1):
		if str(src[k]) == top_org:
			run_len += 1
		else:
			break

	var count := mini(run_len, TUBE_CAP - dst.size())
	var animate_fx := force_animate_in_tests or DisplayServer.get_name() != "headless"
	for m in range(count):
		var src_slot := src.size() - 1
		var dst_slot := dst.size()
		src.pop_back()
		dst.append(top_org)
		if animate_fx and from_idx < _tube_rects.size() and to_idx < _tube_rects.size():
			_flying_pours.append({
				"organ": top_org,
				"from_pos": _slot_center(from_idx, src_slot),
				"to_pos": _slot_center(to_idx, dst_slot),
				"to_tube": to_idx,
				"to_slot": dst_slot,
				"elapsed": -float(m) * 0.04,
				"duration": POUR_DURATION
			})

	selected_tube = -1
	moves_count += 1
	total_moves += 1
	_play_sfx("glass_pour", 1.04, -1.2)
	_haptic(12)

	var became_pure := is_tube_pure_complete(dst)
	var unlocked_seal := false
	var pts_gained := 0
	var cap_org := str(_perks.get("captain_organ", "heart"))
	var cap_mult := 1.5 if top_org == cap_org else 1.0
	captain_charge = clampf(captain_charge + (0.42 if became_pure else 0.14) * cap_mult, 0.0, 1.0)

	if became_pure:
		tubes_purified_total += 1
		pure_streak += 1
		_play_combo_scale(pure_streak)

		if sealed_tube_idx >= 0:
			sealed_tube_idx = -1
			unlocked_seal = true
			toxins_cleared += 1
			_play_sfx("shield_block", 1.10)

		if not is_fever_active():
			var gain := (0.36 + (0.14 if unlocked_seal else 0.0)) * float(_perks.get("lungs_fever_gain_mult", 1.0))
			fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
			if fever_gauge >= 1.0 or pure_streak >= 3:
				_ignite_fever_mode()

		var f_mult := 2.0 if is_fever_active() else 1.0
		var seal_pts := (150 + int(_perks.get("muscle_toxin_score_bonus", 0))) if unlocked_seal else 0
		pts_gained = int(round(float(220 + seal_pts) * f_mult * _organ_mult()))
		score += pts_gained
		_play_sfx("tube_purify", 1.04)
		_haptic(28)

		var tc := _tube_rects[to_idx].get_center() if to_idx < _tube_rects.size() else Vector2(480, 600)
		bonus_coins_collected += 15
		bonus_coins_spawned.emit(15, tc)

		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_tile_burst(tc, top_org, int(_icon_px), true)
			_vfx.spawn_floating_text(tc, "+%d" % pts_gained, Color(1.0, 0.94, 0.36), _fs(40))
			if pure_streak >= 2:
				_vfx.spawn_hype_callout(Vector2(_board_canvas.size.x * 0.5, maxf(260.0, tc.y - 90.0)), mini(5, pure_streak), "×%d" % pure_streak)
			if unlocked_seal:
				_vfx.spawn_combo_banner(_board_canvas.size * 0.5, _loc_tr("SORT_BANNER_PURE"), Color(0.36, 0.98, 0.76))

	var wave_cleared := _check_and_handle_wave_clear()
	var out_of_moves := false
	if not wave_cleared:
		out_of_moves = _check_moves_exhausted()
	_sync_helper_buttons()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()

	return {
		"out_of_moves": out_of_moves,
		"poured": true,
		"count": count,
		"became_pure": became_pure,
		"unlocked_seal": unlocked_seal,
		"wave_cleared": wave_cleared,
		"score_gained": pts_gained
	}


func _check_and_handle_wave_clear() -> bool:
	if not is_wave_solved():
		return false
	var cleared_w := wave
	var next_w := cleared_w + 1
	var wave_pts := int(round(float(450 + cleared_w * 80) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += wave_pts
	_play_sfx("victory", 1.05)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(_board_canvas.size * 0.5, _loc_tr("SORT_BANNER_WAVE", {"wave": cleared_w}), Color(1.0, 0.88, 0.28))
		_vfx.spawn_firework_finale(Rect2(Vector2.ZERO, _board_canvas.size), 5)
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("record_arcade_activity", 4, 1, 1 if is_fever_active() else 0, 1 if cleared_w >= 3 else 0)
	cancel_active_gesture()
	var info := {
		"mode": "sort",
		"next_tubes": _goal_tubes_for_wave(next_w)
	}
	if pause_on_level_complete:
		awaiting_next_level = true
		level_completed.emit(cleared_w, score, next_w, info)
	else:
		level_completed.emit(cleared_w, score, next_w, info)
		advance_to_next_level()
	return true


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0
	selected_tube = -1
	cancel_active_gesture()

	var unsealed := false
	if sealed_tube_idx >= 0:
		sealed_tube_idx = -1
		unsealed = true
		toxins_cleared += 1

	# Collect all organs from incomplete tubes, pick 1 organ family with >= TUBE_CAP items (preferring Captain!),
	# assemble it into 1 pure crystal tube, and redistribute remaining organs cleanly so 0 items are lost/duplicated!
	var incomplete_indices: Array[int] = []
	var pool: Array[String] = []
	var counts: Dictionary = {}
	for i in range(tubes.size()):
		var t: Array = tubes[i]
		if is_tube_pure_complete(t):
			continue
		incomplete_indices.append(i)
		for item in t:
			var s := str(item)
			pool.append(s)
			counts[s] = int(counts.get(s, 0)) + 1

	var cap_org := str(_perks.get("captain_organ", "heart"))
	var target_org := ""
	if int(counts.get(cap_org, 0)) >= TUBE_CAP:
		target_org = cap_org
	else:
		for k in counts.keys():
			if int(counts[k]) >= TUBE_CAP:
				target_org = str(k)
				break

	var purified_idx := -1
	if target_org != "" and not incomplete_indices.is_empty():
		purified_idx = incomplete_indices[0]
		var remaining: Array[String] = []
		var taken := 0
		for s in pool:
			if s == target_org and taken < TUBE_CAP:
				taken += 1
			else:
				remaining.append(s)
		for idx_inc in incomplete_indices:
			(tubes[idx_inc] as Array).clear()
		for _c in range(taken):
			(tubes[purified_idx] as Array).append(target_org)
		var cursor_t := 1
		for rem_s in remaining:
			while cursor_t < incomplete_indices.size() and (tubes[incomplete_indices[cursor_t]] as Array).size() >= TUBE_CAP:
				cursor_t += 1
			if cursor_t < incomplete_indices.size():
				(tubes[incomplete_indices[cursor_t]] as Array).append(rem_s)
		tubes_purified_total += 1
		pure_streak += 1
		var ult_pts := int(round(340.0 * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
		score += ult_pts
		bonus_coins_collected += 15
		var tc_u := _tube_rects[purified_idx].get_center() if purified_idx < _tube_rects.size() else Vector2(480, 600)
		bonus_coins_spawned.emit(15, tc_u)
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_explosion_splash(tc_u, Color(1.0, 0.90, 0.28), int(_icon_px), 1.3)
			_vfx.spawn_hype_callout(Vector2(_board_canvas.size.x * 0.5, maxf(260.0, tc_u.y - 80.0)), 4)

	_undo_stack.clear()
	var wave_cleared := _check_and_handle_wave_clear()
	_sync_helper_buttons()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"cast": true,
		"unsealed": unsealed,
		"purified_organ": target_org,
		"purified_tube": purified_idx,
		"wave_cleared": wave_cleared
	}


func advance_to_next_level() -> void:
	if is_game_over:
		return
	awaiting_next_level = false
	_play_sfx("level_transition")
	generate_wave(wave + 1)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func tap_tube(idx: int) -> Dictionary:
	if is_game_over or is_paused or awaiting_next_level or idx < 0 or idx >= tubes.size():
		return {"action": "none"}
	if idx == sealed_tube_idx:
		_play_sfx("invalid_path", 1.0, -2.5)
		_haptic(14)
		return {"action": "sealed"}

	if selected_tube < 0:
		var t: Array = tubes[idx]
		if t.is_empty() or is_tube_pure_complete(t):
			return {"action": "none"}
		selected_tube = idx
		_play_sfx("tile_select", 1.12, -2.5)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {"action": "selected", "tube": idx}

	if selected_tube == idx:
		selected_tube = -1
		_play_sfx("tile_select", 0.92, -3.5)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {"action": "deselected"}

	if can_pour(selected_tube, idx):
		var res := pour_tube(selected_tube, idx)
		res["action"] = "poured"
		return res

	# Switch selection smoothly if tapped another non-empty unfinished tube!
	var other: Array = tubes[idx]
	if not other.is_empty() and not is_tube_pure_complete(other):
		selected_tube = idx
		_play_sfx("tile_select", 1.12, -2.5)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {"action": "switched", "tube": idx}

	selected_tube = -1
	_play_sfx("invalid_path", 1.0, -3.0)
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {"action": "invalid"}


func can_undo() -> bool:
	if is_game_over or is_paused or awaiting_next_level or _undo_stack.is_empty():
		return false
	# v4.2.0: limited undos per wave, each costs 1 move (never allowed to burn the last move)
	return get_undos_left() > 0 and get_moves_left() > UNDO_MOVE_COST


func undo_last_move() -> bool:
	if not can_undo():
		if not is_game_over and not _undo_stack.is_empty():
			_play_sfx("invalid_path", 1.0, -3.0)
		return false
	undos_used += 1
	moves_count += UNDO_MOVE_COST
	total_moves += UNDO_MOVE_COST
	var snap: Dictionary = _undo_stack.pop_back()
	tubes = _clone_tubes(snap["tubes"])
	sealed_tube_idx = int(snap["sealed_tube_idx"])
	selected_tube = -1
	_flying_pours.clear()
	_play_sfx("tile_select", 0.95, -2.0)
	_haptic(10)
	_recompute_geometry()
	_sync_helper_buttons()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func can_add_extra_tube() -> bool:
	if is_game_over or is_paused or awaiting_next_level or extra_tube_used:
		return false
	var cost := get_extra_tube_cost()
	return cost <= 0 or get_moves_left() > cost


func add_extra_tube() -> bool:
	if not can_add_extra_tube():
		return false
	var cost := get_extra_tube_cost()
	extra_tube_used = true
	moves_count += cost
	total_moves += cost
	tubes.append([])
	selected_tube = -1
	_play_sfx("ability_cast", 1.10, -1.0)
	_haptic(18)
	_recompute_geometry()
	_sync_helper_buttons()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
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
		_vfx.spawn_combo_banner(Vector2(_board_canvas.size.x * 0.5, 130.0), _loc_tr("FEVER_BANNER_START"), Color(1.0, 0.88, 0.24))


func _emit_hud() -> void:
	var done := count_pure_tubes()
	var sub := _loc_tr("SORT_LEVEL_STATUS", {
		"wave": wave,
		"done": done,
		"goal": goal_pure_tubes,
		"moves": moves_count,
		"moves_left": get_moves_left(),
		"moves_limit": moves_limit,
		"undos": get_undos_left(),
		"hints": get_free_hints_left()
	})
	var prog := clampf(float(done) / float(maxi(1, goal_pure_tubes)), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, prog)


func advance_animations(delta: float) -> void:
	_anim_time += delta
	var needs_draw := not _is_reduce_motion()

	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
		needs_draw = true
		if fever_timer <= 0.0:
			_set_fever_audio(false)

	for i in range(_flying_pours.size() - 1, -1, -1):
		_flying_pours[i]["elapsed"] = float(_flying_pours[i]["elapsed"]) + delta
		needs_draw = true
		if float(_flying_pours[i]["elapsed"]) >= float(_flying_pours[i]["duration"]):
			_flying_pours.remove_at(i)

	if _hint_timer > 0.0:
		_hint_timer = maxf(0.0, _hint_timer - delta)
		needs_draw = true
		if _hint_timer <= 0.0:
			hint_pair.clear()

	if needs_draw and is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused:
		return
	advance_animations(minf(delta, 0.25))


var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _drag_touch_id >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func cancel_active_gesture() -> void:
	_drag_touch_id = -1
	_press_tube = -1
	_drag_moved = false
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


func has_any_valid_move() -> bool:
	for i in range(tubes.size()):
		if i == sealed_tube_idx:
			continue
		var src: Array = tubes[i]
		if src.is_empty() or is_tube_pure_complete(src):
			continue
		var top_org := str(src[src.size() - 1])
		var run_len := 1
		for k in range(src.size() - 2, -1, -1):
			if str(src[k]) == top_org:
				run_len += 1
			else:
				break
		var src_uniform := (run_len == src.size())
		for j in range(tubes.size()):
			if not can_pour(i, j):
				continue
			var dst: Array = tubes[j]
			if src_uniform and dst.is_empty():
				continue
			return true
	return false


func reshuffle_unpurified_tubes() -> bool:
	if is_game_over or is_paused or is_wave_solved():
		return false
	var editable_indices: Array[int] = []
	var pool: Array[String] = []
	var distinct_orgs: Dictionary = {}
	for i in range(tubes.size()):
		if i == sealed_tube_idx:
			continue
		var t: Array = tubes[i]
		if is_tube_pure_complete(t):
			continue
		editable_indices.append(i)
		for item in t:
			var s := str(item)
			pool.append(s)
			distinct_orgs[s] = true

	if editable_indices.size() < 2 or pool.is_empty():
		return false

	_undo_stack.append({
		"tubes": _clone_tubes(tubes),
		"sealed_tube_idx": sealed_tube_idx
	})

	var org_keys := distinct_orgs.keys()
	var rem_k := org_keys.size()
	var fill_tubes := mini(editable_indices.size(), maxi(1, pool.size() / TUBE_CAP))
	var solved_layout := false

	for _attempt in range(36):
		var shuffled := pool.duplicate()
		for idx_s in range(shuffled.size() - 1, 0, -1):
			var sw := rng.randi_range(0, idx_s)
			var tmp: String = shuffled[idx_s]
			shuffled[idx_s] = shuffled[sw]
			shuffled[sw] = tmp

		var cand := _clone_tubes(tubes)
		for ei in editable_indices:
			cand[ei] = []
		var cursor := 0
		for ft in range(fill_tubes):
			var target_ei := editable_indices[ft]
			for _slot in range(TUBE_CAP):
				if cursor < shuffled.size():
					(cand[target_ei] as Array).append(shuffled[cursor])
					cursor += 1
		var any_accidental_pure := false
		for ft in range(fill_tubes):
			if is_tube_pure_complete(cand[editable_indices[ft]]):
				any_accidental_pure = true
				break
		if not any_accidental_pure and _verify_solvable_dfs(cand, sealed_tube_idx, goal_pure_tubes):
			tubes = cand
			solved_layout = true
			break

	if not solved_layout and rem_k >= 2 and editable_indices.size() >= rem_k:
		for ei in editable_indices:
			tubes[ei] = []
		for c_idx in range(rem_k):
			var c_now := str(org_keys[c_idx])
			var c_next := str(org_keys[(c_idx + 1) % rem_k])
			tubes[editable_indices[c_idx]] = [c_now, c_now, c_now, c_next]
		if editable_indices.size() == rem_k:
			# Ensure at least 1 extra free tube if player filled all tubes without +1 Tube
			tubes.append([])
			extra_tube_used = true

	selected_tube = -1
	hint_pair.clear()
	_flying_pours.clear()
	_recompute_geometry()
	_sync_helper_buttons()
	_emit_hud()
	_play_sfx("ability_cast", 1.08)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(_board_canvas.size * 0.5, _loc_tr("EVENT_RESHUFFLE"), Color(0.38, 0.96, 0.84))
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return true


func find_hint_move() -> Array[int]:
	# Prefer moves that increase uniform run length or complete a pure tube without pointless uniform->empty pours
	var best_pair: Array[int] = []
	var best_score := -999
	for i in range(tubes.size()):
		if i == sealed_tube_idx:
			continue
		var src: Array = tubes[i]
		if src.is_empty() or is_tube_pure_complete(src):
			continue
		var top_org := str(src[src.size() - 1])
		var run_len := 1
		for k in range(src.size() - 2, -1, -1):
			if str(src[k]) == top_org:
				run_len += 1
			else:
				break
		var src_uniform := (run_len == src.size())

		for j in range(tubes.size()):
			if not can_pour(i, j):
				continue
			var dst: Array = tubes[j]
			if src_uniform and dst.is_empty():
				continue
			var sc := 10
			if not dst.is_empty():
				sc += 40 + dst.size() * 15
				if dst.size() + run_len >= TUBE_CAP:
					var dst_uniform := true
					for item in dst:
						if str(item) != top_org:
							dst_uniform = false
							break
					if dst_uniform:
						sc += 120
			else:
				sc += 15
			# Bonus if pouring leads to a DFS-solvable state!
			var sim_t := _clone_tubes(tubes)
			var mv := mini(run_len, TUBE_CAP - dst.size())
			for _m in range(mv):
				var val := str((sim_t[i] as Array).pop_back())
				(sim_t[j] as Array).append(val)
			if _verify_solvable_dfs(sim_t, sealed_tube_idx, goal_pure_tubes, HINT_DFS_STEP_LIMIT):
				sc += 200
			if sc > best_score:
				best_score = sc
				best_pair = [i, j]
	return best_pair


func trigger_hint() -> Array[int]:
	if is_game_over or is_paused or awaiting_next_level:
		return []
	var pair := find_hint_move()
	if pair.is_empty() and not is_wave_solved():
		# Auto-rescue player from a no-move deadlock with an unpurified reshuffle (v4.2.0: costs 4 moves)
		if reshuffle_unpurified_tubes():
			if _spend_moves(RESHUFFLE_MOVE_COST):
				return []
			pair = find_hint_move()
	if pair.size() == 2:
		# v4.2.0: 1 free hint per wave, afterwards each hint costs 2 moves (never burns the last move)
		var cost := get_hint_cost()
		if cost > 0 and get_moves_left() <= cost:
			_play_sfx("invalid_path", 1.0, -3.0)
			_sync_helper_buttons()
			_emit_hud()
			return []
		hints_used += 1
		moves_count += cost
		total_moves += cost
		_sync_helper_buttons()
		_emit_hud()
		hint_pair = pair
		_hint_timer = 3.6
		selected_tube = pair[0]
		_play_sfx("tile_select", 1.18, -2.0)
		_haptic(12)
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
	else:
		_play_sfx("invalid_path", 1.0, -3.0)
	return pair


func _hit_tube_at(pt: Vector2, pad: float = 14.0) -> int:
	for i in range(_tube_rects.size()):
		if _tube_rects[i].grow(pad).has_point(pt):
			return i
	return -1


func _on_pointer_down(pos: Vector2, tid: int) -> void:
	if is_game_over or is_paused:
		return
	if _drag_touch_id != -1:
		cancel_active_gesture()
	_drag_touch_id = tid
	_press_pos = pos
	_drag_pos = pos
	_drag_moved = false
	_press_tube = _hit_tube_at(pos, 14.0)


func _on_pointer_move(pos: Vector2) -> void:
	if _drag_touch_id == -1:
		return
	_drag_pos = pos
	if not _drag_moved and pos.distance_to(_press_pos) > 22.0:
		if _press_tube >= 0 and _press_tube != sealed_tube_idx:
			var src: Array = tubes[_press_tube]
			if not src.is_empty() and not is_tube_pure_complete(src):
				_drag_moved = true
				selected_tube = _press_tube
				_play_sfx("tile_select", 1.12, -3.0)
	if _drag_moved and is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _on_pointer_up(pos: Vector2) -> void:
	if _drag_touch_id == -1:
		return
	var p_tube := _press_tube
	var was_drag := _drag_moved
	_drag_touch_id = -1
	_press_tube = -1
	_drag_moved = false

	if is_game_over or is_paused:
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return

	var rel_tube := _hit_tube_at(pos, 18.0)
	if was_drag:
		if p_tube >= 0 and rel_tube >= 0 and rel_tube != p_tube and can_pour(p_tube, rel_tube):
			hint_pair.clear()
			pour_tube(p_tube, rel_tube)
		else:
			if is_instance_valid(_board_canvas):
				_board_canvas.queue_redraw()
	else:
		var tap_idx := rel_tube if rel_tube >= 0 else p_tube
		if tap_idx >= 0:
			hint_pair.clear()
			tap_tube(tap_idx)


func _input(event: InputEvent) -> void:
	if _drag_touch_id == -1 or not is_visible_in_tree() or not is_instance_valid(_board_canvas):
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
			if _drag_touch_id != -1:
				cancel_active_gesture()
			_on_pointer_down(st.position, st.index)
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if sd.index == _drag_touch_id:
			_on_pointer_move(sd.position)
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _drag_touch_id != -1:
				cancel_active_gesture()
			_on_pointer_down(event.position, -99)
	elif not _is_recent_touch() and event is InputEventMouseMotion and _drag_touch_id == -99:
		_on_pointer_move(event.position)


func _on_resized() -> void:
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	_tube_rects.clear()
	var avail := _board_canvas.size if is_instance_valid(_board_canvas) else Vector2(980.0, 1460.0)
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(980.0, 1460.0)

	var fever_h := 56.0
	_fever_bar_rect = Rect2(Vector2(22.0, 10.0), Vector2(avail.x - 44.0, 46.0))

	var n := maxi(1, tubes.size())
	var rows_n := 1 if n <= 4 else 2
	var row1_cnt := n if rows_n == 1 else int(ceil(float(n) * 0.5))
	var row2_cnt := n - row1_cnt

	var max_cols := maxi(row1_cnt, row2_cnt)
	var usable_w := avail.x - 28.0
	var usable_h := avail.y - fever_h - 48.0
	var row_gap := 58.0 if rows_n == 2 else 0.0
	var tube_w := clampf((usable_w - float(maxi(0, max_cols - 1)) * 22.0) / float(max_cols), 96.0, 236.0)
	var max_tube_h := (usable_h - row_gap) / float(rows_n)
	_icon_px = minf(tube_w - 18.0, (max_tube_h - 32.0) / float(TUBE_CAP))
	var tube_h := _icon_px * float(TUBE_CAP) + 30.0
	tube_w = _icon_px + 22.0

	var block_h := float(rows_n) * tube_h + row_gap
	var base_y := fever_h + 26.0 + maxf(12.0, (usable_h - block_h) * 0.5)

	for r_idx in range(rows_n):
		var cnt := row1_cnt if r_idx == 0 else row2_cnt
		var offset_idx := 0 if r_idx == 0 else row1_cnt
		var row_w := float(cnt) * tube_w + float(maxi(0, cnt - 1)) * 24.0
		var sx := floorf((avail.x - row_w) * 0.5)
		var sy := base_y + float(r_idx) * (tube_h + row_gap)
		for c_i in range(cnt):
			var _t_id := offset_idx + c_i
			_tube_rects.append(Rect2(Vector2(sx + float(c_i) * (tube_w + 24.0), sy), Vector2(tube_w, tube_h)))


func _slot_center(tube_idx: int, slot_idx: int) -> Vector2:
	if tube_idx < 0 or tube_idx >= _tube_rects.size():
		return Vector2.ZERO
	var tr := _tube_rects[tube_idx]
	var cx := tr.position.x + tr.size.x * 0.5
	var bottom_y := tr.end.y - 14.0 - _icon_px * 0.5
	return Vector2(cx, bottom_y - float(slot_idx) * _icon_px)


func _is_slot_in_flight(tube_idx: int, slot_idx: int) -> bool:
	for fp in _flying_pours:
		if int(fp["to_tube"]) == tube_idx and int(fp["to_slot"]) == slot_idx:
			return true
	return false


func _draw_organ_icon(center: Vector2, key: String, px: float, happy: bool = false, scale_mult: float = 1.0) -> void:
	var lookup := (key + "_happy") if (happy and _textures.has(key + "_happy")) else key
	var tex: Texture2D = _textures.get(lookup, _textures.get(key, null))
	if tex != null:
		var sz := Vector2(px * 0.96 * scale_mult, px * 0.96 * scale_mult)
		_board_canvas.draw_texture_rect(tex, Rect2(center - sz * 0.5, sz), false)


func _draw_canvas() -> void:
	if _tube_rects.size() != tubes.size():
		_recompute_geometry()
	var reduce := _is_reduce_motion()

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

	# 2. 3D Crystal Detox Tubes + Valid Target Arrows
	var bounce_y := 9.0 * absf(sin(_anim_time * 8.4)) if not reduce else 0.0
	for i in range(tubes.size()):
		var tr := _tube_rects[i]
		var t_arr: Array = tubes[i]
		var is_sel := (i == selected_tube)
		var is_pure := is_tube_pure_complete(t_arr)
		var is_sealed := (i == sealed_tube_idx)
		var is_valid_dest := (selected_tube >= 0 and selected_tube != i and can_pour(selected_tube, i))
		var is_hint_dest := (hint_pair.size() == 2 and _hint_timer > 0.0 and hint_pair[1] == i)

		var bg_c := Color(0.08, 0.36, 0.30, 0.84) if is_pure else Color(0.05, 0.20, 0.26, 0.74)
		var bd_c := Color(1.0, 0.88, 0.28, 0.98) if is_pure else (Color(1.0, 0.92, 0.34, 0.98) if is_sel else Color(0.84, 0.98, 0.96, 0.76))
		if is_valid_dest:
			bg_c = Color(0.07, 0.34, 0.24, 0.82)
			bd_c = Color(0.32, 1.0, 0.62, 0.98)
		if is_hint_dest:
			bd_c = Color(1.0, 0.92, 0.24, 1.0)
		if is_sealed:
			bg_c = Color(0.26, 0.08, 0.10, 0.78)
			bd_c = Color(1.0, 0.42, 0.36, 0.92)

		var t_sb := StyleBoxFlat.new()
		t_sb.bg_color = bg_c
		t_sb.border_color = bd_c
		var bw := 6 if (is_sel or is_valid_dest or is_pure) else 4
		t_sb.border_width_left = bw
		t_sb.border_width_right = bw
		t_sb.border_width_bottom = 11
		t_sb.border_width_top = 2
		t_sb.corner_radius_bottom_left = 34
		t_sb.corner_radius_bottom_right = 34
		t_sb.corner_radius_top_left = 12
		t_sb.corner_radius_top_right = 12
		t_sb.shadow_size = 12
		t_sb.shadow_color = Color(0.01, 0.06, 0.08, 0.35)
		t_sb.shadow_offset = Vector2(0, 5)
		_board_canvas.draw_style_box(t_sb, tr)

		# Top Glass Rim Lip
		var lip_rect := Rect2(Vector2(tr.position.x - 6.0, tr.position.y - 6.0), Vector2(tr.size.x + 12.0, 13.0))
		_board_canvas.draw_style_box(_make_panel_box(bd_c.lightened(0.20), 6, bd_c, 2, 0, 0), lip_rect)

		# Specular vertical glass reflection strip
		_board_canvas.draw_rect(Rect2(tr.position.x + 9.0, tr.position.y + 12.0, 10.0, tr.size.y - 34.0), Color(1.0, 1.0, 1.0, 0.15), true)

		# Determine lifted top-run when tube is selected
		var top_run_start := t_arr.size()
		if is_sel and not t_arr.is_empty():
			var top_o := str(t_arr[t_arr.size() - 1])
			top_run_start = t_arr.size() - 1
			while top_run_start > 0 and str(t_arr[top_run_start - 1]) == top_o:
				top_run_start -= 1

		for s_i in range(t_arr.size()):
			if _is_slot_in_flight(i, s_i):
				continue
			if _drag_moved and is_sel and s_i == t_arr.size() - 1:
				continue
			var sc := _slot_center(i, s_i)
			var sc_mult := 1.0
			if is_sel and s_i >= top_run_start:
				sc.y -= 36.0 + bounce_y
				sc_mult = 1.09 if reduce else (1.07 + 0.04 * sin(_anim_time * 10.0))
			elif not reduce:
				var bob_ph := _anim_time * 4.8 + float(i) * 0.85 + float(s_i) * 0.65
				sc.y += sin(bob_ph) * (4.2 if is_pure else 2.8)
				sc.x += cos(bob_ph * 0.7) * 1.4
				sc_mult = 1.0 + 0.035 * sin(bob_ph * 1.2)
			_draw_organ_icon(sc, str(t_arr[s_i]), _icon_px, is_pure or is_sel or fever_on, sc_mult)

		# Valid Target Emerald Downward Arrow Badge above Destination Tube!
		if is_valid_dest and _font_bold != null:
			var arr_c := Vector2(tr.get_center().x, tr.position.y - 26.0 + bounce_y)
			var arr_col := Color(1.0, 0.88, 0.24, 0.98) if is_hint_dest else Color(0.16, 0.88, 0.52, 0.96)
			_board_canvas.draw_circle(arr_c, 21.0, arr_col)
			_board_canvas.draw_arc(arr_c, 21.0, 0.0, TAU, 20, Color.WHITE, 3.0)
			var afs := 26
			_board_canvas.draw_string_outline(_font_bold, Vector2(tr.position.x, arr_c.y + 9.0), "⬇", HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, afs, 4, Color(0.02, 0.16, 0.10))
			_board_canvas.draw_string(_font_bold, Vector2(tr.position.x, arr_c.y + 9.0), "⬇", HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, afs, Color.WHITE)

		# Completed Pure 4/4 Golden Star Cap!
		if is_pure and _font_bold != null:
			var star_c := Vector2(tr.get_center().x, tr.position.y - 22.0)
			_board_canvas.draw_circle(star_c, 20.0, Color(0.98, 0.74, 0.12, 0.98))
			_board_canvas.draw_arc(star_c, 20.0, 0.0, TAU, 20, Color(1.0, 0.96, 0.72), 3.0)
			_board_canvas.draw_string_outline(_font_bold, Vector2(tr.position.x, star_c.y + 9.0), "★", HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 26, 4, Color(0.32, 0.16, 0.02))
			_board_canvas.draw_string(_font_bold, Vector2(tr.position.x, star_c.y + 9.0), "★", HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 26, Color.WHITE)

		# Villain Toxin Seal Cap on Sealed Tube!
		if is_sealed:
			var cap_c := Vector2(tr.get_center().x, tr.position.y + 28.0)
			_board_canvas.draw_circle(cap_c, _icon_px * 0.52, Color(0.90, 0.18, 0.16, 0.90))
			_draw_organ_icon(cap_c, sealed_toxin_sprite, _icon_px * 0.90, false)

	# 3. Parabolic Arc Pouring Organs!
	for fp in _flying_pours:
		var el := float(fp["elapsed"])
		if el < 0.0:
			_draw_organ_icon(fp["from_pos"], str(fp["organ"]), _icon_px, true)
			continue
		var t := clampf(el / maxf(0.01, float(fp["duration"])), 0.0, 1.0)
		var p0: Vector2 = fp["from_pos"]
		var p1: Vector2 = fp["to_pos"]
		var mid := p0.lerp(p1, t)
		mid.y -= sin(t * PI) * (_icon_px * 1.65)
		_draw_organ_icon(mid, str(fp["organ"]), _icon_px * 1.06, true)

	# 4. Floating Organ Preview Under Finger During Drag-to-Pour!
	if _drag_moved and selected_tube >= 0 and selected_tube < tubes.size():
		var d_arr: Array = tubes[selected_tube]
		if not d_arr.is_empty():
			var d_org := str(d_arr[d_arr.size() - 1])
			var lift_pt := _drag_pos - Vector2(0.0, _icon_px * 0.85)
			_board_canvas.draw_circle(lift_pt, _icon_px * 0.58, Color(1.0, 0.94, 0.42, 0.34))
			_draw_organ_icon(lift_pt, d_org, _icon_px * 1.12, true)
