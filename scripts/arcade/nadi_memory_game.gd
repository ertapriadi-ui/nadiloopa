class_name NadiMemoryGame
extends Control
## Nadi Memori (Brain Synapse XL Card RPG vs Villain Bosses — v3.4.0 Edition):
## Comfortable 2.0s opening card peek, XL 3D card flip animations, 100 Pulse Energy HP,
## matching Organ pairs fire Lab-scaled strikes at Villain Bosses, Salad/Fruit pairs heal +20 HP,
## 8s Zona Harmoni (x2 Damage & Score), and dr. Erta XL Health Insight card rewards after each Boss!

signal hud_updated(score: int, wave: int, sub_label: String, progress_ratio: float)
signal level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary)
signal game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary)
signal bonus_coins_spawned(coins: int, board_pos: Vector2)

const PEEK_DURATION_SEC: float = 2.0
const MISMATCH_HOLD_SEC: float = 0.52
const MISMATCH_HP_COST: int = 8
const HEAL_BONUS_HP: int = 20
# v4.2.0 difficulty rebalance tuning
const ULT_CHARGE_PER_MATCH: float = 0.14
const ULT_CHARGE_PER_MATCH_CAPTAIN: float = 0.22
const ULT_XRAY_REVEAL_SEC: float = 0.8
const ULT_HEAL_HP: int = 10
const BOSS_DEFEAT_HEAL_HP: int = 10
const CAPSULE_HEAL_HP: int = 10
const PEEK_MIN_SEC: float = 1.0
const PEEK_DECAY_PER_WAVE: float = 0.12
const FEVER_DURATION_SEC: float = 8.0
const ORGANS: Array[String] = ["brain", "heart", "lungs", "kidneys", "stomach", "liver", "muscle"]

const BOSS_ROSTER := [
	{"name_key": "BOSS_NAME_1", "tex": "res://assets/sprites/events/event_junk_feast.png", "tint": Color(1.0, 0.56, 0.24)},
	{"name_key": "BOSS_NAME_2", "tex": "res://assets/sprites/events/event_smoke_wave.png", "tint": Color(0.68, 0.76, 0.84)},
	{"name_key": "BOSS_NAME_3", "tex": "res://assets/sprites/events/event_binge_drinking.png", "tint": Color(0.58, 0.96, 0.36)},
	{"name_key": "BOSS_NAME_4", "tex": "res://assets/sprites/events/event_all_nighter.png", "tint": Color(0.66, 0.50, 1.0)},
	{"name_key": "BOSS_NAME_5", "tex": "res://assets/sprites/events/event_wildfire_haze.png", "tint": Color(1.0, 0.38, 0.28)},
	{"name_key": "BOSS_NAME_6", "tex": "res://assets/sprites/events/event_screen_marathon.png", "tint": Color(0.36, 0.86, 1.0)}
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
	"care": "res://assets/sprites/tiles/special_care.png",
	"bloom": "res://assets/sprites/tiles/special_bloom.png",
	"capsule": "res://assets/sprites/tiles/special_golden_capsule.png",
	"card_back": "res://assets/sprites/tiles/card_back_sanctuary.png",
	"icon_back": "res://assets/icons/launcher_192.png"
}

var cards: Array[Dictionary] = []
var cols: int = 4
var rows: int = 3
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var score: int = 0
var wave: int = 1
var pulse_hp: int = 100
var boss_hp: int = 600
var boss_max_hp: int = 600
var _hp_per_pair: int = 100
var pairs_matched_total: int = 0
var bosses_defeated: int = 0
var healthy_heals: int = 0
var match_streak: int = 0
var fever_gauge: float = 0.0
var fever_timer: float = 0.0
var fever_triggers: int = 0
var captain_charge: float = 0.0
var bonus_coins_collected: int = 0

# State machine: "peek" | "ready" | "resolving_mismatch" | "fact_reward"
var phase: String = "peek"
var phase_timer: float = PEEK_DURATION_SEC
var _xray_peek_timer: float = 0.0
var flipped_indices: Array[int] = []
var last_drawn_fact: Dictionary = {}
var is_game_over: bool = false
var is_paused: bool = false
var pause_on_level_complete: bool = false
var awaiting_next_level: bool = false
var second_wind_used: bool = false
var difficulty: String = "medium"
var _perks: Dictionary = {}
var _fever_max_dur: float = FEVER_DURATION_SEC
var force_animate_in_tests: bool = false

var _boss_hit_flash: float = 0.0
var _projectiles: Array[Dictionary] = []
var _anim_time: float = 0.0

# Geometry
var _fever_bar_rect: Rect2 = Rect2()
var _boss_box_rect: Rect2 = Rect2()
var _boss_portrait_rect: Rect2 = Rect2()
var _card_rects: Array[Rect2] = []

var _textures: Dictionary = {}
var _boss_textures: Array[Texture2D] = []
var _font_bold: Font
var _board_canvas: Control
var _vfx: VFXController
var _controls_bar: PanelContainer
var _lbl_tip: Label

# XL dr. Erta Health Insight Overlay on Boss Victory
var _fact_overlay: PanelContainer
var _lbl_fact_header: Label
var _lbl_fact_cat: Label
var _lbl_fact_body: Label
var _btn_next_boss: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_assets()
	_build_internal_ui()
	resized.connect(_on_resized)
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_signal("settings_changed"):
		sm.connect("settings_changed", _apply_font_sizes)
	if cards.is_empty():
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


func _is_indonesian() -> bool:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm != null:
		return str(lm.get("current_locale")) == "id"
	return false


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


func _organ_level(organ_key: String) -> int:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_organ_level"):
		return int(sm.call("get_organ_level", organ_key))
	return 1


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
	_boss_textures.clear()
	for binfo in BOSS_ROSTER:
		var bp := str(binfo["tex"])
		_boss_textures.append(load(bp) if ResourceLoader.exists(bp) else null)
	_font_bold = load("res://assets/fonts/Inter-SemiBold.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-SemiBold.ttf") else ThemeDB.fallback_font


func _make_panel_box(bg: Color, radius: int, border: Color, bw: int, pad_h: int = 16, pad_v: int = 12) -> StyleBoxFlat:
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
	var normal := _make_panel_box(bg, 22, bg.darkened(0.34), 2, 22, 14)
	normal.border_width_bottom = 8
	var hover := _make_panel_box(bg.lightened(0.10), 22, bg.darkened(0.28), 2, 22, 14)
	hover.border_width_bottom = 8
	var pressed := _make_panel_box(bg.darkened(0.10), 22, bg.darkened(0.40), 2, 22, 16)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func _build_internal_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	_board_canvas = Control.new()
	_board_canvas.name = "MemoryArenaCanvas"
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

	# XL dr. Erta Health Fact Reward Card Overlay (always 100% centered via CenterContainer)
	var fact_center := CenterContainer.new()
	fact_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fact_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_canvas.add_child(fact_center)

	_fact_overlay = PanelContainer.new()
	_fact_overlay.visible = false
	_fact_overlay.custom_minimum_size = Vector2(820, 380)
	_fact_overlay.add_theme_stylebox_override("panel", _make_panel_box(Color(0.995, 0.99, 0.96, 0.98), 30, Color(0.96, 0.78, 0.30, 0.96), 5, 28, 24))
	fact_center.add_child(_fact_overlay)

	var f_vb := VBoxContainer.new()
	f_vb.add_theme_constant_override("separation", 16)
	_fact_overlay.add_child(f_vb)

	_lbl_fact_header = Label.new()
	_lbl_fact_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_fact_header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_fact_header.add_theme_font_override("font", _font_bold)
	_lbl_fact_header.add_theme_color_override("font_color", Color(0.06, 0.44, 0.36))
	f_vb.add_child(_lbl_fact_header)

	_lbl_fact_cat = Label.new()
	_lbl_fact_cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_fact_cat.add_theme_font_override("font", _font_bold)
	_lbl_fact_cat.add_theme_color_override("font_color", Color(0.68, 0.38, 0.06))
	f_vb.add_child(_lbl_fact_cat)

	_lbl_fact_body = Label.new()
	_lbl_fact_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_fact_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_fact_body.custom_minimum_size = Vector2(800, 140)
	_lbl_fact_body.add_theme_font_override("font", _font_bold)
	_lbl_fact_body.add_theme_color_override("font_color", Color(0.06, 0.20, 0.22))
	f_vb.add_child(_lbl_fact_body)

	_btn_next_boss = Button.new()
	_btn_next_boss.custom_minimum_size = Vector2(0, 94)
	_btn_next_boss.pressed.connect(func(): advance_to_next_boss())
	f_vb.add_child(_btn_next_boss)

	_controls_bar = PanelContainer.new()
	_controls_bar.add_theme_stylebox_override("panel", _make_panel_box(Color(0.995, 0.99, 0.965, 0.97), 26, Color(0.92, 0.76, 0.38, 0.92), 4, 18, 12))
	root_vb.add_child(_controls_bar)

	_lbl_tip = Label.new()
	_lbl_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_tip.add_theme_font_override("font", _font_bold)
	_lbl_tip.add_theme_color_override("font_color", Color(0.05, 0.25, 0.24))
	_controls_bar.add_child(_lbl_tip)

	_apply_font_sizes()
	refresh_localized_texts()


func _apply_font_sizes() -> void:
	if is_instance_valid(_lbl_tip):
		_lbl_tip.add_theme_font_size_override("font_size", _fs(29))
	if is_instance_valid(_lbl_fact_header):
		_lbl_fact_header.add_theme_font_size_override("font_size", _fs(34))
	if is_instance_valid(_lbl_fact_cat):
		_lbl_fact_cat.add_theme_font_size_override("font_size", _fs(29))
	if is_instance_valid(_lbl_fact_body):
		_lbl_fact_body.add_theme_font_size_override("font_size", _fs(31))
	if is_instance_valid(_btn_next_boss):
		_style_ctrl_btn(_btn_next_boss, Color(0.08, 0.64, 0.46), _fs(35))


func refresh_localized_texts() -> void:
	_apply_font_sizes()
	if is_instance_valid(_lbl_tip):
		_lbl_tip.text = _loc_tr("MEMORY_TIP")
	if is_instance_valid(_lbl_fact_header):
		_lbl_fact_header.text = _loc_tr("MEMORY_FACT_TITLE")
	if is_instance_valid(_btn_next_boss):
		_btn_next_boss.text = _loc_tr("MEMORY_BTN_NEXT_BOSS")
	_refresh_fact_card_texts()
	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _refresh_fact_card_texts() -> void:
	if last_drawn_fact.is_empty():
		return
	var is_id := _is_indonesian()
	if is_instance_valid(_lbl_fact_cat):
		_lbl_fact_cat.text = "• %s •" % str(last_drawn_fact.get("cat_id" if is_id else "cat_en", "Sanctuary"))
	if is_instance_valid(_lbl_fact_body):
		_lbl_fact_body.text = str(last_drawn_fact.get("text_id" if is_id else "text_en", ""))


func set_paused(paused: bool) -> void:
	is_paused = paused
	if paused:
		_set_fever_audio(false)
	elif is_fever_active():
		_set_fever_audio(true)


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
	pulse_hp = 100
	pairs_matched_total = 0
	bosses_defeated = 0
	healthy_heals = 0
	match_streak = 0
	fever_gauge = 0.0
	fever_timer = 0.0
	fever_triggers = 0
	captain_charge = 0.0
	bonus_coins_collected = 0
	_xray_peek_timer = 0.0
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	second_wind_used = false
	_projectiles.clear()
	_set_fever_audio(false)
	if is_instance_valid(_fact_overlay):
		_fact_overlay.visible = false

	_start_boss_wave(1)
	_emit_hud()


func _get_wave_dimensions(wave_num: int) -> Vector2i:
	var w := maxi(1, wave_num)
	if w <= 2:
		return Vector2i(3, 4) # 12 cards = 6 pairs (portrait-filling XL cards!)
	if w <= 4:
		return Vector2i(4, 4) # 16 cards = 8 pairs
	if w <= 6:
		return Vector2i(4, 5) # 20 cards = 10 pairs
	if w <= 9:
		return Vector2i(4, 6) # 24 cards = 12 pairs
	return Vector2i(5, 6)     # 30 cards = 15 pairs (v4.2.0 late-game grid)


func _start_boss_wave(wave_num: int) -> void:
	wave = maxi(1, wave_num)
	awaiting_next_level = false
	var dims := _get_wave_dimensions(wave)
	cols = dims.x
	rows = dims.y
	var total_pairs := maxi(1, (cols * rows) / 2)
	_hp_per_pair = 85 if difficulty == "easy" else (120 if difficulty == "hard" else 100)
	boss_max_hp = total_pairs * _hp_per_pair
	boss_hp = boss_max_hp
	var base_peek := get_opening_peek_sec(wave)
	_deal_new_card_deck(base_peek + float(_perks.get("brain_peek_bonus_sec", 0.0)))


## v4.2.0: opening peek shrinks 0.12s per wave down to a 1.0s floor (brain perk added on top by caller).
func get_opening_peek_sec(wave_num: int) -> float:
	var w := maxi(1, wave_num)
	var base_peek := maxf(PEEK_MIN_SEC, PEEK_DURATION_SEC - PEEK_DECAY_PER_WAVE * float(w - 1))
	if difficulty == "easy":
		base_peek += 0.25
	elif difficulty == "hard":
		base_peek = maxf(PEEK_MIN_SEC, base_peek - 0.15)
	return base_peek


## v4.2.0: Pulse HP lost per mismatch, scaling with wave and difficulty.
func get_mismatch_hp_cost(wave_num: int = -1) -> int:
	var w := maxi(1, wave if wave_num < 1 else wave_num)
	if difficulty == "easy":
		return 6 + mini(4, (w - 1) / 2)
	if difficulty == "hard":
		return 10 + mini(6, w - 1)
	return MISMATCH_HP_COST + mini(6, w - 1)


func _deal_new_card_deck(peek_sec: float) -> void:
	cards.clear()
	flipped_indices.clear()
	_xray_peek_timer = 0.0
	var total_cards := cols * rows
	var num_pairs := total_cards / 2
	var pair_defs: Array[Dictionary] = []

	# v4.2.0: healing Salad/Fruit pair only appears on odd waves (even waves are heal-free pressure waves).
	var odd_wave := (wave % 2 == 1)
	if odd_wave:
		pair_defs.append({"kind": "heal", "sprite": "care" if ((wave / 2) % 2 == 0) else "bloom"})
	if wave >= 2 and num_pairs >= 6:
		pair_defs.append({"kind": "capsule", "sprite": "capsule"})
	elif odd_wave and num_pairs >= 8:
		pair_defs.append({"kind": "heal", "sprite": "bloom"})

	var org_idx := 0
	while pair_defs.size() < num_pairs:
		var ok := str(ORGANS[(org_idx + wave - 1) % ORGANS.size()])
		pair_defs.append({"kind": "organ", "sprite": ok})
		org_idx += 1

	var deck: Array[Dictionary] = []
	for pd in pair_defs:
		for _copy in range(2):
			deck.append({
				"kind": str(pd["kind"]),
				"sprite": str(pd["sprite"]),
				"matched": false,
				"face_up": true,
				"flip_vis": 1.0 # 1.0 = face up, 0.0 = face down
			})

	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp

	cards = deck
	phase = "peek"
	phase_timer = peek_sec * (0.75 if _is_reduce_motion() else 1.0)
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func finish_opening_peek() -> void:
	if phase != "peek":
		return
	for c in cards:
		if not bool(c["matched"]):
			c["face_up"] = false
			c["flip_vis"] = 0.0
	phase = "ready"
	phase_timer = 0.0
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func count_unmatched_pairs() -> int:
	var rem := 0
	for c in cards:
		if not bool(c.get("matched", false)):
			rem += 1
	return rem / 2


func set_card_for_test(idx: int, kind: String, sprite: String) -> void:
	if idx < 0 or idx >= cards.size():
		return
	cards[idx]["kind"] = kind
	cards[idx]["sprite"] = sprite
	cards[idx]["matched"] = false
	cards[idx]["face_up"] = false
	cards[idx]["flip_vis"] = 0.0


func can_cast_captain_ultimate() -> bool:
	return not is_game_over and not is_paused and not awaiting_next_level and phase == "ready" and captain_charge >= 0.999


func cast_captain_ultimate() -> Dictionary:
	if not can_cast_captain_ultimate():
		return {"cast": false}
	captain_charge = 0.0
	# Clear any single half-flipped card so auto-match is 100% clean
	for idx_f in flipped_indices:
		if idx_f >= 0 and idx_f < cards.size() and not bool(cards[idx_f]["matched"]):
			cards[idx_f]["face_up"] = false
	flipped_indices.clear()

	var before_hp := pulse_hp
	pulse_hp = mini(100, pulse_hp + ULT_HEAL_HP)
	var healed := pulse_hp - before_hp
	_xray_peek_timer = ULT_XRAY_REVEAL_SEC

	# Find an unmatched pair and auto-match it with a 2.5x Critical Synapse Beam!
	var by_sprite: Dictionary = {}
	var pair_a := -1
	var pair_b := -1
	for i in range(cards.size()):
		if bool(cards[i]["matched"]):
			continue
		var sp := str(cards[i]["sprite"])
		if by_sprite.has(sp):
			pair_a = int(by_sprite[sp])
			pair_b = i
			break
		by_sprite[sp] = i

	var res_match := {}
	if pair_a >= 0 and pair_b >= 0:
		cards[pair_a]["face_up"] = true
		cards[pair_b]["face_up"] = true
		cards[pair_a]["matched"] = true
		cards[pair_b]["matched"] = true
		cards[pair_a]["flip_vis"] = 1.0
		cards[pair_b]["flip_vis"] = 1.0
		res_match = _resolve_matched_pair(pair_a, pair_b, str(cards[pair_a]["kind"]), str(cards[pair_a]["sprite"]), 2.5)
	else:
		_emit_hud()
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
	return {
		"cast": true,
		"healed_hp": healed + int(res_match.get("healed_hp", 0)),
		"auto_matched": (pair_a >= 0 and pair_b >= 0),
		"boss_defeated": bool(res_match.get("boss_defeated", false))
	}


func flip_card(idx: int) -> Dictionary:
	# Anti-Bug Invariant #5: Strictly ignore taps during "peek", "resolving_mismatch", or "fact_reward"!
	if is_game_over or is_paused or awaiting_next_level or phase != "ready":
		return {"flipped": false, "busy": true}
	if idx < 0 or idx >= cards.size():
		return {"flipped": false}
	var card: Dictionary = cards[idx]
	if bool(card["matched"]) or bool(card["face_up"]) or idx in flipped_indices:
		return {"flipped": false}
	if flipped_indices.size() >= 2:
		return {"flipped": false, "busy": true}

	card["face_up"] = true
	flipped_indices.append(idx)
	_play_sfx("card_flip", 1.04, -1.0)
	_haptic(10)

	if flipped_indices.size() < 2:
		if is_instance_valid(_board_canvas):
			_board_canvas.queue_redraw()
		return {"flipped": true, "resolved": false}

	# Two cards are now face-up -> evaluate match vs mismatch!
	var i0 := flipped_indices[0]
	var i1 := flipped_indices[1]
	var c0: Dictionary = cards[i0]
	var c1: Dictionary = cards[i1]

	if str(c0["sprite"]) == str(c1["sprite"]):
		c0["matched"] = true
		c1["matched"] = true
		flipped_indices.clear()
		var res := _resolve_matched_pair(i0, i1, str(c0["kind"]), str(c0["sprite"]))
		res["flipped"] = true
		res["resolved"] = true
		res["matched"] = true
		return res

	# Mismatch: hold both cards face-up for 0.52s so player can comfortably memorize them!
	phase = "resolving_mismatch"
	phase_timer = MISMATCH_HOLD_SEC
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()
	return {
		"flipped": true,
		"resolved": false,
		"matched": false
	}


func _resolve_matched_pair(i0: int, i1: int, kind: String, sprite: String, crit_mult: float = 1.0) -> Dictionary:
	pairs_matched_total += 1
	match_streak += 1
	_play_sfx("card_match", minf(1.24, 1.0 + float(match_streak - 1) * 0.04))
	_play_combo_scale(match_streak)

	var cap_org := str(_perks.get("captain_organ", "heart"))
	var ult_gain := ULT_CHARGE_PER_MATCH_CAPTAIN if (sprite == cap_org or kind == "capsule") else ULT_CHARGE_PER_MATCH
	if crit_mult <= 1.05:
		captain_charge = clampf(captain_charge + ult_gain, 0.0, 1.0)

	if not is_fever_active():
		var gain := 0.34 * float(_perks.get("lungs_fever_gain_mult", 1.0))
		if kind == "heal" or kind == "capsule":
			gain += 0.14 + float(_perks.get("liver_bloom_fever_bonus", 0.0))
		fever_gauge = clampf(fever_gauge + gain, 0.0, 1.0)
		if fever_gauge >= 1.0 or match_streak >= 3:
			_ignite_fever_mode()

	var fever_mult := 2.0 if is_fever_active() else 1.0
	var healed := 0
	var bonus_power := 28
	var capsule_coins := 0

	if kind == "capsule":
		capsule_coins = 18
		bonus_coins_collected += capsule_coins
		var prev_hp_c := pulse_hp
		pulse_hp = mini(100, pulse_hp + CAPSULE_HEAL_HP)
		healed = pulse_hp - prev_hp_c
		bonus_power = int(round(65.0 * fever_mult))
		_play_sfx("star_pop", 1.16)
	elif kind == "heal":
		healthy_heals += 1
		var before_hp := pulse_hp
		var bonus_hp := HEAL_BONUS_HP + int(_perks.get("stomach_care_energy_bonus", 0))
		pulse_hp = mini(100, pulse_hp + bonus_hp)
		healed = pulse_hp - before_hp
		bonus_power = int(round(28.0 * fever_mult))
		_play_sfx("shield_activate", 1.12)
	else:
		var olv := _organ_level(sprite)
		bonus_power = int(round(float(35 + olv * 7) * float(_perks.get("muscle_boss_dmg_mult", 1.0)) * fever_mult))
		if bonus_power >= 60:
			_play_sfx("match_large", 1.10)

	# Boss HP is strictly synchronized 1-to-1 with remaining unmatched pairs so ALL cards MUST be cleared!
	var rem_pairs := count_unmatched_pairs()
	var next_boss_hp := rem_pairs * _hp_per_pair
	var dmg := maxi(_hp_per_pair, boss_hp - next_boss_hp)
	boss_hp = next_boss_hp

	if kind == "organ" and rem_pairs > 0:
		var heart_heal := int(_perks.get("heart_memory_hp_heal", 0))
		if heart_heal > 0:
			var prev_hp := pulse_hp
			pulse_hp = mini(100, pulse_hp + heart_heal)
			healed += pulse_hp - prev_hp
	_boss_hit_flash = 0.30
	_haptic(28 if crit_mult > 1.2 else 24)

	var pts := int(round(float(140 + bonus_power * 2 + match_streak * 25) * fever_mult * crit_mult * _organ_mult()))
	score += pts

	var p_mid := _boss_box_rect.get_center()
	if i0 < _card_rects.size() and i1 < _card_rects.size():
		p_mid = (_card_rects[i0].get_center() + _card_rects[i1].get_center()) * 0.5
		_projectiles.append({
			"from": p_mid,
			"to": _boss_portrait_rect.get_center(),
			"elapsed": 0.0,
			"duration": 0.16,
			"sprite": sprite
		})
		if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
			_vfx.spawn_tile_burst(_card_rects[i0].get_center(), sprite if kind != "capsule" else "bloom", 96, true)
			_vfx.spawn_tile_burst(_card_rects[i1].get_center(), sprite if kind != "capsule" else "bloom", 96, true)
			_vfx.spawn_electric_arc(p_mid, _boss_portrait_rect.get_center(), Color(1.0, 0.92, 0.34) if crit_mult > 1.2 else Color(0.42, 0.98, 0.86))
			_vfx.spawn_floating_text(p_mid, "+%d" % pts, Color(1.0, 0.94, 0.36), _fs(40))
			if match_streak >= 2:
				_vfx.spawn_hype_callout(Vector2(_board_canvas.size.x * 0.5, maxf(330.0, p_mid.y - 70.0)), mini(5, match_streak), "×%d" % match_streak)
			if capsule_coins > 0:
				_vfx.spawn_combo_banner(p_mid, _loc_tr("GOLDEN_CAPSULE_BURST", {"coins": capsule_coins}), Color(1.0, 0.90, 0.28))

	if capsule_coins > 0:
		bonus_coins_spawned.emit(capsule_coins, p_mid)
	elif match_streak >= 3 and (match_streak % 2 == 1):
		bonus_coins_collected += 12
		bonus_coins_spawned.emit(12, p_mid)

	var boss_defeated_now := false
	if rem_pairs == 0:
		boss_defeated_now = true
		_on_boss_defeated()

	_emit_hud()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()

	return {
		"damage_dealt": dmg,
		"healed_hp": healed,
		"score_gained": pts,
		"coins_gained": capsule_coins,
		"boss_defeated": boss_defeated_now
	}


func _complete_mismatch_step() -> void:
	for idx in flipped_indices:
		if idx >= 0 and idx < cards.size() and not bool(cards[idx]["matched"]):
			cards[idx]["face_up"] = false
	flipped_indices.clear()
	match_streak = 0
	var hp_cost := get_mismatch_hp_cost(wave)
	pulse_hp = maxi(0, pulse_hp - hp_cost)
	_play_sfx("invalid_path", 1.0, -2.5)
	_haptic(16)
	phase = "ready"
	phase_timer = 0.0
	_emit_hud()
	if pulse_hp <= 0:
		_trigger_game_over("MEMORY_REASON_HP")
	elif is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _on_boss_defeated() -> void:
	boss_hp = 0
	bosses_defeated += 1
	var kill_bonus := int(round(float(400 + wave * 90) * (2.0 if is_fever_active() else 1.0) * _organ_mult()))
	score += kill_bonus
	pulse_hp = mini(100, pulse_hp + BOSS_DEFEAT_HEAL_HP)
	_play_sfx("victory", 1.06)
	_haptic(38)

	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		if bosses_defeated >= 3 and sm.has_method("unlock_achievement"):
			sm.call("unlock_achievement", "ACH_BOSS_MEM_3")
		if sm.has_method("record_arcade_activity"):
			sm.call("record_arcade_activity", 3, 1, 1, 1)
	last_drawn_fact = MedicalFactDeck.draw_next_fact(sm, rng)
	if last_drawn_fact.is_empty():
		last_drawn_fact = {
			"cat_id": "Otak",
			"cat_en": "Brain",
			"text_id": "Melatih daya ingat visual secara rutin memperkuat sambungan sinapsis otak Anda!",
			"text_en": "Practicing visual memory regularly strengthens synaptic connections in your brain!"
		}
	_refresh_fact_card_texts()

	phase = "fact_reward"
	awaiting_next_level = true
	if is_instance_valid(_fact_overlay):
		_fact_overlay.visible = not pause_on_level_complete
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(Vector2(_board_canvas.size.x * 0.5, _boss_box_rect.end.y + 36.0), _loc_tr("MEMORY_BANNER_BOSS_DOWN", {"pts": kill_bonus}), Color(1.0, 0.90, 0.28))
		_vfx.spawn_confetti_burst(Rect2(Vector2.ZERO, _board_canvas.size))

	var next_dims := _get_wave_dimensions(wave + 1)
	var next_pairs := (next_dims.x * next_dims.y) / 2
	level_completed.emit(wave, score, wave + 1, {
		"mode": "memory",
		"fact": last_drawn_fact,
		"next_pairs": next_pairs,
		"next_grid": "%d×%d" % [next_dims.x, next_dims.y]
	})


func advance_to_next_level() -> void:
	advance_to_next_boss()


func advance_to_next_boss() -> void:
	if is_game_over or (phase != "fact_reward" and not awaiting_next_level):
		return
	awaiting_next_level = false
	if is_instance_valid(_fact_overlay):
		_fact_overlay.visible = false
	_play_sfx("level_transition")
	_start_boss_wave(wave + 1)
	_emit_hud()


func _ignite_fever_mode() -> void:
	fever_gauge = 0.0
	_fever_max_dur = FEVER_DURATION_SEC + float(_perks.get("lungs_fever_bonus_sec", 0.0))
	fever_timer = _fever_max_dur
	fever_triggers += 1
	_set_fever_audio(true)
	_play_sfx("fever_fanfare", 1.0, 0.0)
	_haptic(36)
	if is_instance_valid(_vfx) and DisplayServer.get_name() != "headless":
		_vfx.spawn_combo_banner(Vector2(_board_canvas.size.x * 0.5, _boss_box_rect.end.y + 40.0), _loc_tr("FEVER_BANNER_START"), Color(1.0, 0.88, 0.24))


func apply_second_wind() -> bool:
	if not is_game_over or second_wind_used:
		return false
	second_wind_used = true
	is_game_over = false
	is_paused = false
	awaiting_next_level = false
	pulse_hp = mini(100, maxi(60, pulse_hp + 60))
	flipped_indices.clear()
	for c in cards:
		if not bool(c.get("matched", false)):
			c["face_up"] = true
			c["flip_vis"] = 1.0
	phase = "peek"
	phase_timer = 1.4 + float(_perks.get("brain_peek_bonus_sec", 0.0))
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
	if is_instance_valid(_fact_overlay):
		_fact_overlay.visible = false
	_play_sfx("defeat")
	_haptic(45)
	game_over.emit(score, wave, reason_key, {
		"pairs_matched": pairs_matched_total,
		"bosses_defeated": bosses_defeated,
		"healthy_heals": healthy_heals,
		"fever_triggers": fever_triggers
	})


func _emit_hud() -> void:
	var total_pairs := maxi(1, cards.size() / 2)
	var done_pairs := clampi(total_pairs - count_unmatched_pairs(), 0, total_pairs)
	var sub := _loc_tr("MEMORY_LEVEL_STATUS", {
		"wave": wave,
		"done": done_pairs,
		"total": total_pairs,
		"hp": pulse_hp,
		"hp_cost": get_mismatch_hp_cost(wave)
	})
	var prog := clampf(float(done_pairs) / float(total_pairs), 0.0, 1.0)
	hud_updated.emit(score, wave, sub, prog)


func advance_animations(delta: float) -> void:
	_anim_time += delta
	var needs_draw := not _is_reduce_motion()

	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
		needs_draw = true
		if fever_timer <= 0.0:
			_set_fever_audio(false)

	if _boss_hit_flash > 0.0:
		_boss_hit_flash = maxf(0.0, _boss_hit_flash - delta)
		needs_draw = true

	if _xray_peek_timer > 0.0:
		_xray_peek_timer = maxf(0.0, _xray_peek_timer - delta)
		needs_draw = true

	if phase == "peek":
		phase_timer -= delta
		needs_draw = true
		if phase_timer <= 0.0:
			finish_opening_peek()
	elif phase == "resolving_mismatch":
		phase_timer -= delta
		needs_draw = true
		if phase_timer <= 0.0:
			_complete_mismatch_step()

	# Snappy 3D horizontal flip interpolation (0 = face down, 1 = face up, ~80ms!)
	for c in cards:
		var target_f := 1.0 if (bool(c["face_up"]) or bool(c["matched"]) or _xray_peek_timer > 0.0) else 0.0
		var cur_f := float(c["flip_vis"])
		if absf(cur_f - target_f) > 0.005:
			c["flip_vis"] = move_toward(cur_f, target_f, delta * 12.5)
			needs_draw = true

	for i in range(_projectiles.size() - 1, -1, -1):
		_projectiles[i]["elapsed"] = float(_projectiles[i]["elapsed"]) + delta
		needs_draw = true
		if float(_projectiles[i]["elapsed"]) >= float(_projectiles[i]["duration"]):
			_projectiles.remove_at(i)

	if needs_draw and is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" and not force_animate_in_tests:
		return
	if is_paused:
		return
	advance_animations(minf(delta, 0.25))


var _seen_touch_input: bool = false
var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return (Time.get_ticks_msec() - _last_touch_ms) < 250


func cancel_active_gesture() -> void:
	pass


func reset_touch_guard_for_test() -> void:
	_seen_touch_input = false
	_last_touch_ms = -10000


func _on_canvas_gui_input(event: InputEvent) -> void:
	if is_game_over or is_paused:
		return
	var pt := Vector2(-1, -1)
	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		if (event as InputEventScreenTouch).pressed:
			pt = (event as InputEventScreenTouch).position
	elif not _is_recent_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pt = event.position
	if pt.x < 0.0:
		return
	if phase == "peek" and phase_timer < (PEEK_DURATION_SEC - 0.35):
		finish_opening_peek()
	if phase != "ready":
		return
	for i in range(_card_rects.size()):
		if _card_rects[i].has_point(pt):
			flip_card(i)
			return


func _on_resized() -> void:
	_recompute_geometry()
	if is_instance_valid(_board_canvas):
		_board_canvas.queue_redraw()


func _recompute_geometry() -> void:
	_card_rects.clear()
	var avail := _board_canvas.size if is_instance_valid(_board_canvas) else Vector2(980.0, 1480.0)
	if avail.x < 60.0 or avail.y < 60.0:
		avail = Vector2(980.0, 1480.0)

	var pad_x := 16.0
	_fever_bar_rect = Rect2(Vector2(pad_x, 6.0), Vector2(avail.x - pad_x * 2.0, 46.0))
	_boss_box_rect = Rect2(Vector2(pad_x, 58.0), Vector2(avail.x - pad_x * 2.0, 242.0))
	_boss_portrait_rect = Rect2(Vector2(_boss_box_rect.position.x + 16.0, _boss_box_rect.position.y + 18.0), Vector2(206.0, 206.0))

	var grid_top := _boss_box_rect.end.y + 16.0
	var grid_avail_h := maxf(260.0, avail.y - grid_top - 12.0)
	var grid_avail_w := maxf(260.0, avail.x - pad_x * 2.0)
	var gap := 14.0
	var cw := floorf((grid_avail_w - float(cols - 1) * gap) / float(cols))
	var ch := floorf((grid_avail_h - float(rows - 1) * gap) / float(rows))
	var card_w := minf(cw, ch * 1.12)
	var card_h := clampf(ch, card_w * 0.90, card_w * 1.40)
	if float(rows) * card_h + float(rows - 1) * gap > grid_avail_h:
		card_h = ch
		card_w = minf(cw, card_h * 1.12)
	var card_sz := Vector2(card_w, card_h)

	var total_w := float(cols) * card_sz.x + float(cols - 1) * gap
	var total_h := float(rows) * card_sz.y + float(rows - 1) * gap
	var sx := floorf((avail.x - total_w) * 0.5)
	var sy := grid_top + floorf((grid_avail_h - total_h) * 0.5)

	for r in range(rows):
		for c in range(cols):
			_card_rects.append(Rect2(Vector2(sx + float(c) * (card_sz.x + gap), sy + float(r) * (card_sz.y + gap)), card_sz))


func _draw_bar(rect: Rect2, ratio: float, fill_col: Color, label_txt: String) -> void:
	_board_canvas.draw_style_box(_make_panel_box(Color(0.03, 0.12, 0.15, 0.92), 14, Color(0.84, 0.94, 0.92, 0.55), 2, 0, 0), rect)
	if ratio > 0.01:
		var fw := (rect.size.x - 6.0) * clampf(ratio, 0.0, 1.0)
		_board_canvas.draw_style_box(_make_panel_box(fill_col, 11, Color.TRANSPARENT, 0, 0, 0), Rect2(rect.position + Vector2(3, 3), Vector2(maxf(12.0, fw), rect.size.y - 6.0)))
	if _font_bold != null:
		var fs_b := _fs(24)
		var ty := rect.position.y + rect.size.y * 0.5 + float(fs_b) * 0.34
		_board_canvas.draw_string_outline(_font_bold, Vector2(rect.position.x, ty), label_txt, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs_b, 5, Color(0.02, 0.08, 0.10, 0.95))
		_board_canvas.draw_string(_font_bold, Vector2(rect.position.x, ty), label_txt, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs_b, Color.WHITE)


func _draw_canvas() -> void:
	if _card_rects.size() != cards.size():
		_recompute_geometry()
	var reduce := _is_reduce_motion()

	# 1. Fever Strip
	var fever_on := is_fever_active()
	var f_ratio := clampf(fever_timer / maxf(1.0, _fever_max_dur), 0.0, 1.0) if fever_on else clampf(fever_gauge, 0.0, 1.0)
	var f_txt := _loc_tr("FEVER_CHIP_ACTIVE", {"sec": "%.1f" % fever_timer}) if fever_on else _loc_tr("FEVER_CHIP_GAUGE", {"pct": int(round(fever_gauge * 100.0))})
	_draw_bar(_fever_bar_rect, f_ratio, Color(0.96, 0.58, 0.08, 0.90) if fever_on else Color(0.10, 0.58, 0.48, 0.82), f_txt)

	# 2. Villain Boss Arena Header + Pulse Energy Bar
	var b_idx := (wave - 1) % BOSS_ROSTER.size()
	var b_info: Dictionary = BOSS_ROSTER[b_idx]
	var b_tint: Color = b_info["tint"]
	var boss_sb := _make_panel_box(Color(0.10, 0.14, 0.24, 0.92), 26, Color(1.0, 0.90, 0.32, 0.98) if fever_on else b_tint, 4, 0, 0)
	_board_canvas.draw_style_box(boss_sb, _boss_box_rect)

	var boss_low := (boss_hp > 0 and float(boss_hp) <= float(maxi(1, boss_max_hp)) * 0.34)
	var boss_bob_y := 0.0 if reduce else sin(_anim_time * (7.8 if boss_low else 4.6)) * (7.0 if boss_low else 5.0)
	var shake_x := sin(_anim_time * 54.0) * 12.0 * (_boss_hit_flash / 0.30) if _boss_hit_flash > 0.0 else (0.0 if reduce else cos(_anim_time * (11.0 if boss_low else 2.8)) * (4.5 if boss_low else 2.5))
	var port_r := Rect2(_boss_portrait_rect.position + Vector2(shake_x, boss_bob_y), _boss_portrait_rect.size)
	var port_bd := Color(1.0, 0.24, 0.24, 0.98) if boss_low else b_tint
	_board_canvas.draw_style_box(_make_panel_box(Color(0.18, 0.08, 0.14, 0.94), 22, port_bd, 4 if boss_low else 3, 0, 0), port_r)
	if b_idx < _boss_textures.size() and _boss_textures[b_idx] != null:
		var mod_b := Color(1.75, 1.25, 1.25, 1.0) if _boss_hit_flash > 0.0 else (Color(1.22, 0.86, 0.86, 1.0) if boss_low else Color.WHITE)
		_board_canvas.draw_texture_rect(_boss_textures[b_idx], port_r.grow(-5.0), false, mod_b)

	var bars_x := _boss_portrait_rect.end.x + 18.0
	var bars_w := _boss_box_rect.end.x - bars_x - 18.0
	var boss_name := _loc_tr(str(b_info["name_key"]))
	var boss_bar_r := Rect2(Vector2(bars_x, _boss_box_rect.position.y + 26.0), Vector2(bars_w, 58.0))
	var hp_bar_r := Rect2(Vector2(bars_x, _boss_box_rect.position.y + 100.0), Vector2(bars_w, 56.0))
	_draw_bar(boss_bar_r, float(boss_hp) / float(maxi(1, boss_max_hp)), Color(0.88, 0.24, 0.28), _loc_tr("MEMORY_BOSS_LABEL", {"wave": wave, "name": boss_name, "hp": boss_hp, "max": boss_max_hp}))
	_draw_bar(hp_bar_r, float(pulse_hp) / 100.0, Color(0.12, 0.72, 0.46), _loc_tr("MEMORY_PULSE_LABEL", {"hp": pulse_hp}))

	if phase == "peek" and _font_bold != null:
		var peek_txt := _loc_tr("MEMORY_PEEK_BANNER", {"sec": "%.1f" % maxf(0.0, phase_timer)})
		_board_canvas.draw_string_outline(_font_bold, Vector2(bars_x, _boss_box_rect.end.y - 22.0), peek_txt, HORIZONTAL_ALIGNMENT_CENTER, bars_w, _fs(25), 5, Color(0.02, 0.08, 0.10, 0.95))
		_board_canvas.draw_string(_font_bold, Vector2(bars_x, _boss_box_rect.end.y - 22.0), peek_txt, HORIZONTAL_ALIGNMENT_CENTER, bars_w, _fs(25), Color(1.0, 0.94, 0.44))

	# 3. XL 3D Royal Sanctuary Cards (3D Medallion Art + Gold Foil Shimmer + Snappy Pop-Flip!)
	var back_tex: Texture2D = _textures.get("card_back", null)
	for i in range(cards.size()):
		if i >= _card_rects.size():
			break
		var cr := _card_rects[i]
		var cd: Dictionary = cards[i]
		var fv := float(cd["flip_vis"])
		var is_matched := bool(cd["matched"])
		var is_capsule := (str(cd["kind"]) == "capsule")
		var flip_pop := 1.0 + (0.13 * sin(fv * PI) if not reduce else 0.0)
		var idle_y := 0.0 if reduce else (sin(_anim_time * 5.2 + float(i) * 0.65) * (4.2 if is_matched else 2.4))
		# Horizontal 3D flip width compression around card center
		var fold_w := maxf(0.06, absf(fv * 2.0 - 1.0))
		var draw_w := cr.size.x * fold_w * flip_pop
		var draw_h := cr.size.y * flip_pop
		var cc_base := cr.get_center() + Vector2(0.0, idle_y)
		var draw_r := Rect2(cc_base - Vector2(draw_w * 0.5, draw_h * 0.5), Vector2(draw_w, draw_h))

		if fv < 0.5:
			var back_sb := _make_panel_box(Color(0.04, 0.22, 0.28, 0.98), 24, Color(1.0, 0.88, 0.38, 0.98), 4, 0, 0)
			back_sb.border_width_bottom = 10
			back_sb.shadow_size = 12
			back_sb.shadow_color = Color(0.01, 0.06, 0.09, 0.42)
			back_sb.shadow_offset = Vector2(0, 5)
			_board_canvas.draw_style_box(back_sb, draw_r)
			if back_tex != null and fold_w > 0.14:
				_board_canvas.draw_texture_rect(back_tex, draw_r.grow(-5.0), false)
			elif fold_w > 0.32:
				var med_r := minf(draw_w, draw_h) * 0.27
				var cc := draw_r.get_center()
				_board_canvas.draw_circle(cc, med_r, Color(0.10, 0.42, 0.50, 0.95))
				_board_canvas.draw_arc(cc, med_r, 0.0, TAU, 28, Color(0.98, 0.86, 0.42, 0.92), 3.8)
			# Animated 3D diagonal gold foil shimmer sweeping across Sanctuary medallion!
			if not reduce and fold_w > 0.45:
				var sw_prog := fmod(_anim_time * 0.55 + float(i) * 0.13, 1.8)
				if sw_prog < 1.0:
					var sy_sh := lerpf(draw_r.position.y + 14.0, draw_r.end.y - 26.0, sw_prog)
					var sheen_r := Rect2(Vector2(draw_r.position.x + 10.0, sy_sh), Vector2(draw_r.size.x - 20.0, 16.0))
					_board_canvas.draw_rect(sheen_r, Color(1.0, 0.98, 0.78, 0.22 * sin(sw_prog * PI)), true)
		else:
			var face_bg := Color(1.0, 0.97, 0.82, 0.98) if is_capsule else (Color(0.88, 1.0, 0.92, 0.96) if is_matched else Color(0.995, 0.99, 0.96, 0.98))
			var face_bd := Color(1.0, 0.82, 0.16, 0.99) if is_capsule else (Color(0.18, 0.84, 0.54, 0.98) if is_matched else Color(0.96, 0.78, 0.32, 0.96))
			var face_sb := _make_panel_box(face_bg, 24, face_bd, 5 if is_capsule else 4, 0, 0)
			face_sb.border_width_bottom = 10
			_board_canvas.draw_style_box(face_sb, draw_r)

			var sp_k := str(cd["sprite"])
			var lookup := (sp_k + "_happy") if _textures.has(sp_k + "_happy") else sp_k
			var f_tex: Texture2D = _textures.get(lookup, _textures.get(sp_k, null))
			if f_tex != null:
				var icon_pulse := 1.0 if reduce else (1.0 + 0.055 * sin(_anim_time * 6.2 + float(i) * 0.8))
				var icon_h := minf(cr.size.x, cr.size.y) * 0.88 * flip_pop * icon_pulse
				var isz := Vector2(icon_h * fold_w, icon_h)
				_board_canvas.draw_texture_rect(f_tex, Rect2(draw_r.get_center() - isz * 0.5, isz), false)

	# 4. Strike Projectiles Flying into Boss!
	for pr in _projectiles:
		var t_p := clampf(float(pr["elapsed"]) / maxf(0.01, float(pr["duration"])), 0.0, 1.0)
		var pos_p := (pr["from"] as Vector2).lerp(pr["to"] as Vector2, t_p * t_p)
		_board_canvas.draw_circle(pos_p, 34.0, Color(1.0, 0.92, 0.32, 0.90))
		_board_canvas.draw_circle(pos_p, 19.0, Color.WHITE)
