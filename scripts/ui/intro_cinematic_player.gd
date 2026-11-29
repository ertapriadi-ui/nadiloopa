class_name IntroCinematicPlayer
extends Control
## 4-Act 60 FPS 1080x2400 Short Animated Intro Movie with synchronized procedural sound effects,
## Ken Burns 2.5D camera motion, live Nadi Loop / lightning VFX, bilingual XL captions,
## optional .ogv VideoStreamPlayer hook, and Android-safe instant Skip button.

signal intro_finished(was_skipped: bool)

const TOTAL_DURATION := 8.60
const ACT_STARTS: Array[float] = [0.0, 2.15, 4.40, 6.70]
const OPTIONAL_OGV_PATH := "res://assets/video/intro_trailer.ogv"

var is_playing: bool = false
var elapsed: float = 0.0
var current_act: int = 0

var _font_reg: Font
var _font_bold: Font
var _tex_act1: Texture2D
var _tex_act2: Texture2D
var _tex_act3: Texture2D
var _tex_act4: Texture2D
var _tex_logo: Texture2D
var _tex_care: Texture2D
var _tex_bloom: Texture2D
var _organ_tex_list: Array[Texture2D] = []

var _triggered_acts: Dictionary = {}
var _flash_alpha: float = 0.0
var _flash_color: Color = Color.WHITE
var _shake_amp: float = 0.0
var _seen_touch_input: bool = false

var _video_player: VideoStreamPlayer = null
var _using_ogv_video: bool = false

var _btn_skip: Button
var _sub_panel: PanelContainer
var _lbl_act_title: Label
var _lbl_act_sub: Label
var _act_dots: Array[PanelContainer] = []
var _timeline_bar: ProgressBar
var _sparkles: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_assets()
	_init_sparkles()
	_build_overlay_ui()
	if LocalizationManager != null and not LocalizationManager.language_changed.is_connected(_on_lang_changed):
		LocalizationManager.language_changed.connect(_on_lang_changed)


func _load_assets() -> void:
	_font_reg = load("res://assets/fonts/Inter-Regular.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-Regular.ttf") else ThemeDB.fallback_font
	_font_bold = load("res://assets/fonts/Inter-SemiBold.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-SemiBold.ttf") else ThemeDB.fallback_font
	_tex_act1 = _safe_load_tex("res://assets/backgrounds/intro_act1_sanctuary.jpg")
	_tex_act2 = _safe_load_tex("res://assets/backgrounds/intro_act2_villains.jpg")
	_tex_act3 = _safe_load_tex("res://assets/backgrounds/intro_act3_clash.jpg")
	_tex_act4 = _safe_load_tex("res://assets/backgrounds/bg_hero_avengers.png")
	_tex_logo = _safe_load_tex("res://assets/ui/logo_nadiloopa_3d.png")
	_tex_care = _safe_load_tex("res://assets/sprites/tiles/special_care.png")
	_tex_bloom = _safe_load_tex("res://assets/sprites/tiles/special_bloom.png")

	_organ_tex_list.clear()
	var organ_paths: Array[String] = [
		"res://assets/sprites/tiles/organ_brain_happy.png",
		"res://assets/sprites/tiles/organ_lungs_happy.png",
		"res://assets/sprites/tiles/organ_kidneys_happy.png",
		"res://assets/sprites/tiles/organ_heart_happy.png",
		"res://assets/sprites/tiles/organ_stomach_happy.png",
		"res://assets/sprites/tiles/organ_liver_happy.png",
		"res://assets/sprites/tiles/organ_muscle_happy.png"
	]
	for p in organ_paths:
		var t := _safe_load_tex(p)
		if t != null:
			_organ_tex_list.append(t)


func _safe_load_tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


func _init_sparkles() -> void:
	_sparkles.clear()
	for i in range(28):
		_sparkles.append({
			"x": fmod(float(i) * 0.137 + 0.09, 1.0),
			"y": fmod(float(i) * 0.293 + 0.17, 1.0),
			"spd": 0.05 + float(i % 5) * 0.018,
			"sz": 5.0 + float(i % 4) * 3.2,
			"ph": float(i) * 0.85
		})


func _build_overlay_ui() -> void:
	if ResourceLoader.exists(OPTIONAL_OGV_PATH):
		var vstream := load(OPTIONAL_OGV_PATH)
		if vstream is VideoStream:
			_video_player = VideoStreamPlayer.new()
			_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
			_video_player.expand = true
			_video_player.stream = vstream
			_video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_video_player.finished.connect(func():
				if is_playing:
					is_playing = false
					intro_finished.emit(false)
			)
			add_child(_video_player)
			_using_ogv_video = true

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	var safe_top := 68 if OS.get_name() == "Android" else 36
	margin.add_theme_constant_override("margin_top", safe_top)
	margin.add_theme_constant_override("margin_bottom", 38)
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_child(root_vb)

	# Top Row: Sleek XL Skip Button on Top-Right
	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_END
	top_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	root_vb.add_child(top_hb)

	_btn_skip = Button.new()
	_btn_skip.name = "BtnSkipIntro"
	_btn_skip.custom_minimum_size = Vector2(246, 84)
	_btn_skip.add_theme_font_override("font", _font_bold)
	_btn_skip.add_theme_font_size_override("font_size", 34)
	_btn_skip.add_theme_color_override("font_color", Color(1.0, 0.97, 0.82))
	_btn_skip.add_theme_color_override("font_hover_color", Color.WHITE)
	_btn_skip.add_theme_color_override("font_pressed_color", Color.WHITE)
	_btn_skip.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.12, 0.90))
	_btn_skip.add_theme_constant_override("outline_size", 6)

	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.05, 0.16, 0.22, 0.88)
	sb_norm.border_color = Color(1.0, 0.86, 0.38, 0.95)
	sb_norm.set_border_width_all(3)
	sb_norm.border_width_bottom = 6
	sb_norm.set_corner_radius_all(26)
	sb_norm.shadow_size = 12
	sb_norm.shadow_color = Color(0, 0, 0, 0.42)
	sb_norm.content_margin_left = 22
	sb_norm.content_margin_right = 22
	sb_norm.content_margin_top = 10
	sb_norm.content_margin_bottom = 10

	var sb_hov := sb_norm.duplicate() as StyleBoxFlat
	sb_hov.bg_color = Color(0.09, 0.28, 0.34, 0.94)
	var sb_prs := sb_norm.duplicate() as StyleBoxFlat
	sb_prs.bg_color = Color(0.04, 0.12, 0.18, 0.96)
	sb_prs.border_width_bottom = 3

	_btn_skip.add_theme_stylebox_override("normal", sb_norm)
	_btn_skip.add_theme_stylebox_override("hover", sb_hov)
	_btn_skip.add_theme_stylebox_override("pressed", sb_prs)
	_btn_skip.gui_input.connect(_on_skip_gui_input)
	_btn_skip.pressed.connect(func():
		if (Time.get_ticks_msec() - _last_touch_ms) >= 250:
			skip_intro()
	)
	top_hb.add_child(_btn_skip)

	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_PASS
	root_vb.add_child(mid_spacer)

	# Bottom Cinematic Story Card (Super-XL Presbyopia Readability!)
	_sub_panel = PanelContainer.new()
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var sub_sb := StyleBoxFlat.new()
	sub_sb.bg_color = Color(0.03, 0.11, 0.16, 0.90)
	sub_sb.border_color = Color(0.98, 0.84, 0.38, 0.94)
	sub_sb.set_border_width_all(3)
	sub_sb.border_width_bottom = 6
	sub_sb.set_corner_radius_all(28)
	sub_sb.shadow_size = 18
	sub_sb.shadow_color = Color(0, 0, 0, 0.50)
	sub_sb.content_margin_left = 28
	sub_sb.content_margin_right = 28
	sub_sb.content_margin_top = 18
	sub_sb.content_margin_bottom = 20
	_sub_panel.add_theme_stylebox_override("panel", sub_sb)
	root_vb.add_child(_sub_panel)

	var sub_vb := VBoxContainer.new()
	sub_vb.add_theme_constant_override("separation", 10)
	sub_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_panel.add_child(sub_vb)

	var header_hb := HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 12)
	header_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_vb.add_child(header_hb)

	_lbl_act_title = Label.new()
	_lbl_act_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_act_title.add_theme_font_override("font", _font_bold)
	_lbl_act_title.add_theme_font_size_override("font_size", 33)
	_lbl_act_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_lbl_act_title.add_theme_color_override("font_outline_color", Color(0.01, 0.06, 0.08, 0.94))
	_lbl_act_title.add_theme_constant_override("outline_size", 6)
	header_hb.add_child(_lbl_act_title)

	var dots_hb := HBoxContainer.new()
	dots_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_hb.add_theme_constant_override("separation", 8)
	dots_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header_hb.add_child(dots_hb)

	_act_dots.clear()
	for i in range(4):
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(22, 14)
		dots_hb.add_child(dot)
		_act_dots.append(dot)

	_lbl_act_sub = Label.new()
	_lbl_act_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_act_sub.add_theme_font_override("font", _font_bold)
	_lbl_act_sub.add_theme_font_size_override("font_size", 32)
	_lbl_act_sub.add_theme_color_override("font_color", Color(0.98, 1.0, 0.99))
	_lbl_act_sub.add_theme_color_override("font_outline_color", Color(0.01, 0.06, 0.08, 0.92))
	_lbl_act_sub.add_theme_constant_override("outline_size", 6)
	sub_vb.add_child(_lbl_act_sub)

	_timeline_bar = ProgressBar.new()
	_timeline_bar.custom_minimum_size = Vector2(0, 12)
	_timeline_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timeline_bar.show_percentage = false
	_timeline_bar.min_value = 0.0
	_timeline_bar.max_value = TOTAL_DURATION
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.10, 0.24, 0.28, 0.85)
	bar_bg.set_corner_radius_all(6)
	var bar_fg := StyleBoxFlat.new()
	bar_fg.bg_color = Color(0.24, 0.94, 0.68, 0.98)
	bar_fg.set_corner_radius_all(6)
	_timeline_bar.add_theme_stylebox_override("background", bar_bg)
	_timeline_bar.add_theme_stylebox_override("fill", bar_fg)
	sub_vb.add_child(_timeline_bar)

	_refresh_localized_labels()
	_style_act_dots(1)


var _last_touch_ms: int = -10000


func _gui_input(ev: InputEvent) -> void:
	if not is_playing or elapsed < 0.45:
		return
	if ev is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		if (ev as InputEventScreenTouch).pressed:
			accept_event()
			skip_intro()
	elif ev is InputEventMouseButton and (Time.get_ticks_msec() - _last_touch_ms) >= 250:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			skip_intro()


func _on_skip_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := ev as InputEventScreenTouch
		if st.pressed:
			accept_event()
			skip_intro()
	elif ev is InputEventMouseButton and (Time.get_ticks_msec() - _last_touch_ms) >= 250:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			skip_intro()


func reset_touch_guard_for_test() -> void:
	_seen_touch_input = false
	_last_touch_ms = -10000


func _on_lang_changed(_lang: String) -> void:
	_refresh_localized_labels()


func _refresh_localized_labels() -> void:
	if is_instance_valid(_btn_skip):
		_btn_skip.text = LocalizationManager.tr_key("INTRO_SKIP")
	var act_idx := clampi(current_act if current_act > 0 else 1, 1, 4)
	if is_instance_valid(_lbl_act_title):
		_lbl_act_title.text = LocalizationManager.tr_key("INTRO_ACT%d_TITLE" % act_idx)
	if is_instance_valid(_lbl_act_sub):
		_lbl_act_sub.text = LocalizationManager.tr_key("INTRO_ACT%d_SUB" % act_idx)


func _style_act_dots(active_act: int) -> void:
	for i in range(_act_dots.size()):
		var dot := _act_dots[i]
		if not is_instance_valid(dot):
			continue
		var is_cur := (i + 1) == active_act
		var is_done := (i + 1) < active_act
		dot.custom_minimum_size = Vector2(38 if is_cur else 18, 14)
		var dsb := StyleBoxFlat.new()
		if is_cur:
			dsb.bg_color = Color(1.0, 0.88, 0.34, 1.0)
		elif is_done:
			dsb.bg_color = Color(0.24, 0.90, 0.64, 0.92)
		else:
			dsb.bg_color = Color(0.45, 0.60, 0.64, 0.45)
		dsb.set_corner_radius_all(7)
		dot.add_theme_stylebox_override("panel", dsb)


func play_intro() -> void:
	AudioManager.stop_music()
	AudioManager.stop_all_sfx()
	elapsed = 0.0
	current_act = 0
	_triggered_acts.clear()
	_flash_alpha = 0.0
	_shake_amp = 0.0
	is_playing = true
	if _using_ogv_video and is_instance_valid(_video_player):
		_video_player.play()
	_enter_act(1)
	if is_instance_valid(_timeline_bar):
		_timeline_bar.value = 0.0
	queue_redraw()


func skip_intro() -> void:
	if not is_playing:
		return
	is_playing = false
	if _using_ogv_video and is_instance_valid(_video_player):
		_video_player.stop()
	AudioManager.stop_all_sfx()
	AudioManager.play_sfx("menu_button")
	GameManager.trigger_haptic(14)
	intro_finished.emit(true)


func _process(delta: float) -> void:
	if not is_playing or not visible:
		return
	step_cinematic(delta)


func step_cinematic(dt: float) -> void:
	if not is_playing:
		return
	elapsed += maxf(0.0, dt)
	if is_instance_valid(_timeline_bar):
		_timeline_bar.value = minf(elapsed, TOTAL_DURATION)

	var target_act := 1
	if elapsed >= ACT_STARTS[3]:
		target_act = 4
	elif elapsed >= ACT_STARTS[2]:
		target_act = 3
	elif elapsed >= ACT_STARTS[1]:
		target_act = 2

	if target_act != current_act:
		_enter_act(target_act)

	_flash_alpha = maxf(0.0, _flash_alpha - dt * 2.6)
	_shake_amp = maxf(0.0, _shake_amp - dt * 42.0)

	if elapsed >= TOTAL_DURATION:
		is_playing = false
		if _using_ogv_video and is_instance_valid(_video_player):
			_video_player.stop()
		intro_finished.emit(false)
		return

	queue_redraw()


func _enter_act(act_num: int) -> void:
	current_act = act_num
	_refresh_localized_labels()
	_style_act_dots(act_num)
	if _triggered_acts.has(act_num):
		return
	_triggered_acts[act_num] = true

	var reduce := GameManager.is_reduce_motion()
	match act_num:
		1:
			AudioManager.play_sfx("intro_heartbeat", 1.0, 0.0)
			GameManager.trigger_haptic(16)
			if not reduce:
				_flash_color = Color(1.0, 0.96, 0.76)
				_flash_alpha = 0.28
		2:
			AudioManager.play_sfx("intro_villain_storm", 1.0, 0.5)
			GameManager.trigger_haptic(28)
			if not reduce:
				_flash_color = Color(1.0, 0.28, 0.32)
				_flash_alpha = 0.55
				_shake_amp = 18.0
		3:
			AudioManager.play_sfx("intro_nadi_blast", 1.0, 0.5)
			GameManager.trigger_haptic(24)
			if not reduce:
				_flash_color = Color(0.32, 1.0, 0.76)
				_flash_alpha = 0.52
				_shake_amp = 15.0
		4:
			AudioManager.play_sfx("intro_logo_fanfare", 1.0, 0.5)
			GameManager.trigger_haptic(20)
			if not reduce:
				_flash_color = Color(1.0, 0.94, 0.58)
				_flash_alpha = 0.48


func _get_act_tex(act_idx: int) -> Texture2D:
	match act_idx:
		1:
			return _tex_act1
		2:
			return _tex_act2
		3:
			return _tex_act3
		_:
			return _tex_act4 if _tex_act4 != null else _tex_act1


func _draw_cover_tex(tex: Texture2D, vp_size: Vector2, zoom: float, offset_px: Vector2, alpha: float) -> void:
	if tex == null or alpha <= 0.005:
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	if tw <= 1.0 or th <= 1.0:
		return
	var scale_f := maxf(vp_size.x / tw, vp_size.y / th) * zoom
	var dw := tw * scale_f
	var dh := th * scale_f
	var pos := (vp_size - Vector2(dw, dh)) * 0.5 + offset_px
	draw_texture_rect(tex, Rect2(pos, Vector2(dw, dh)), false, Color(1, 1, 1, clampf(alpha, 0.0, 1.0)))


func _draw() -> void:
	if _using_ogv_video:
		return
	var vp := size
	if vp.x <= 10.0 or vp.y <= 10.0:
		vp = Vector2(1080, 2400)

	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.10, 0.14, 1.0), true)

	var reduce := GameManager.is_reduce_motion()
	var act_idx := clampi(current_act if current_act > 0 else 1, 1, 4)
	var act_t0: float = ACT_STARTS[act_idx - 1]
	var act_end: float = ACT_STARTS[act_idx] if act_idx < 4 else TOTAL_DURATION
	var act_dur := maxf(0.1, act_end - act_t0)
	var local_t := clampf(elapsed - act_t0, 0.0, act_dur)
	var act_prog := local_t / act_dur

	var shake_ofs := Vector2.ZERO
	if not reduce and _shake_amp > 0.2:
		shake_ofs = Vector2(sin(elapsed * 58.0) * _shake_amp, cos(elapsed * 49.0) * _shake_amp * 0.75)

	# Previous act smooth cross-dissolve during first 0.38s of Acts 2..4
	if act_idx > 1 and local_t < 0.38:
		var prev_tex := _get_act_tex(act_idx - 1)
		_draw_cover_tex(prev_tex, vp, 1.08, Vector2.ZERO, 1.0)

	var cur_alpha := 1.0
	if act_idx > 1 and local_t < 0.38:
		cur_alpha = clampf(local_t / 0.38, 0.0, 1.0)

	var zoom := 1.04 if reduce else (1.05 + 0.08 * act_prog)
	var pan_y := 0.0
	if not reduce:
		if act_idx == 2:
			pan_y = -22.0 + 44.0 * act_prog # Villains swooping downward!
		elif act_idx == 3:
			pan_y = 24.0 - 46.0 * act_prog # Nadi beam surging upward!
		else:
			pan_y = 14.0 - 28.0 * act_prog

	_draw_cover_tex(_get_act_tex(act_idx), vp, zoom, Vector2(0.0, pan_y) + shake_ofs, cur_alpha)

	# Act-specific 60 FPS Live Foreground VFX!
	if act_idx == 1:
		_draw_act1_vitality_pulse(vp, local_t, reduce)
	elif act_idx == 2:
		_draw_act2_storm_lightning(vp, local_t, reduce)
	elif act_idx == 3:
		_draw_act3_nadi_shockwave(vp, local_t, reduce)
	elif act_idx == 4:
		_draw_act4_finale_showcase(vp, local_t, reduce)

	# Cinematic flash overlay on dramatic transitions
	if _flash_alpha > 0.01 and not reduce:
		var fc := _flash_color
		fc.a = clampf(_flash_alpha, 0.0, 0.72)
		draw_rect(Rect2(Vector2.ZERO, vp), fc, true)


func _draw_act1_vitality_pulse(vp: Vector2, local_t: float, reduce: bool) -> void:
	# Floating golden-emerald sanctuary sparkles
	for sp in _sparkles:
		var sx := float(sp["x"]) * vp.x + (0.0 if reduce else sin(elapsed * 2.1 + float(sp["ph"])) * 24.0)
		var sy_raw := float(sp["y"]) - (0.0 if reduce else elapsed * float(sp["spd"]))
		var sy := fposmod(sy_raw, 1.0) * vp.y * 0.85
		var r := float(sp["sz"]) * (0.75 + 0.25 * sin(elapsed * 4.5 + float(sp["ph"])))
		draw_circle(Vector2(sx, sy), r * 1.9, Color(0.25, 0.98, 0.72, 0.20))
		draw_circle(Vector2(sx, sy), r, Color(1.0, 0.95, 0.62, 0.85))

	# Sweeping Golden ECG Heartbeat Wave across lower-mid sanctuary
	var base_y := vp.y * 0.76
	var head_x := vp.x * (0.65 if reduce else clampf(local_t / 1.85, 0.08, 1.0))
	var pts := PackedVector2Array()
	var step_px := 14.0
	var x := 40.0
	while x <= minf(vp.x - 40.0, head_x):
		var norm_x := x / vp.x
		var beat_offset := 0.0
		for center_n in [0.30, 0.68]:
			var d := (norm_x - float(center_n)) * 28.0
			if absf(d) < 3.2:
				beat_offset += sin(d * 3.1) * exp(-d * d * 0.45) * 68.0
		pts.append(Vector2(x, base_y - beat_offset))
		x += step_px
	if pts.size() >= 2:
		draw_polyline(pts, Color(0.18, 0.96, 0.68, 0.38), 14.0, true)
		draw_polyline(pts, Color(1.0, 0.94, 0.46, 0.96), 6.0, true)
		var tip := pts[pts.size() - 1]
		draw_circle(tip, 16.0, Color(1.0, 0.96, 0.65, 0.95))


func _draw_act2_storm_lightning(vp: Vector2, local_t: float, reduce: bool) -> void:
	# Pulsing crimson danger border glow
	var pulse_a := 0.22 if reduce else (0.18 + 0.16 * absf(sin(local_t * 7.5)))
	draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, 190.0)), Color(0.85, 0.08, 0.16, pulse_a), true)

	if reduce:
		return
	# Animated twin crimson-violet lightning bolts striking at 0.05..0.55s and 1.05..1.55s
	for strike_t0 in [0.04, 1.02]:
		var st := local_t - float(strike_t0)
		if st >= 0.0 and st < 0.48:
			var la := clampf(1.0 - st / 0.48, 0.0, 1.0)
			var start_x := vp.x * (0.24 if float(strike_t0) < 0.5 else 0.76)
			var bolt := PackedVector2Array([
				Vector2(start_x, 0.0),
				Vector2(start_x - 46.0, vp.y * 0.12),
				Vector2(start_x + 34.0, vp.y * 0.22),
				Vector2(start_x - 52.0, vp.y * 0.35),
				Vector2(start_x + 18.0, vp.y * 0.48)
			])
			draw_polyline(bolt, Color(1.0, 0.22, 0.36, la * 0.55), 18.0, true)
			draw_polyline(bolt, Color(1.0, 0.92, 0.94, la * 0.96), 6.0, true)


func _draw_act3_nadi_shockwave(vp: Vector2, local_t: float, reduce: bool) -> void:
	var origin := Vector2(vp.x * 0.5, vp.y * 0.60)
	var ring_count := 3
	for i in range(ring_count):
		var rt := fposmod((0.35 if reduce else local_t * 0.85) - float(i) * 0.32, 1.0)
		var rad := 90.0 + rt * vp.x * 0.78
		var ra := (1.0 - rt) * 0.72
		draw_arc(origin, rad, 0.0, TAU, 64, Color(0.22, 0.98, 0.70, ra * 0.55), 16.0, true)
		draw_arc(origin, rad * 0.97, 0.0, TAU, 64, Color(1.0, 0.92, 0.42, ra * 0.90), 6.0, true)

	# Orbiting Salad & Antioxidant Fruit detox projectiles spiraling upward!
	var bonus_texs: Array[Texture2D] = [_tex_care, _tex_bloom]
	for b_i in range(6):
		var btex: Texture2D = bonus_texs[b_i % 2]
		if btex == null:
			continue
		var ang := float(b_i) * (TAU / 6.0) + (0.4 if reduce else local_t * 3.2)
		var lift := 180.0 if reduce else (90.0 + local_t * 210.0)
		var orbit_r := 140.0 + float(b_i % 3) * 65.0
		var bpos := Vector2(origin.x + cos(ang) * orbit_r, origin.y - lift + sin(ang) * 48.0)
		draw_circle(bpos, 46.0, Color(1.0, 0.95, 0.52, 0.32))
		draw_texture_rect(btex, Rect2(bpos - Vector2(40, 40), Vector2(80, 80)), false)


func _draw_act4_finale_showcase(vp: Vector2, local_t: float, reduce: bool) -> void:
	# Dark royal vignette so giant 3D NADILOOPA logo & 7 Hero Parade gleam
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.10, 0.15, 0.42), true)

	var logo_center := Vector2(vp.x * 0.5, vp.y * 0.25)
	# Rotating golden-emerald sunburst rays behind 3D logo
	var ray_rot := 0.0 if reduce else local_t * 0.55
	for r_i in range(12):
		var a0 := ray_rot + float(r_i) * (TAU / 12.0)
		var a1 := a0 + 0.14
		var ray_pts := PackedVector2Array([
			logo_center,
			logo_center + Vector2(cos(a0), sin(a0)) * 620.0,
			logo_center + Vector2(cos(a1), sin(a1)) * 620.0
		])
		draw_colored_polygon(ray_pts, Color(1.0, 0.90, 0.38, 0.14))

	if _tex_logo != null:
		var pop_t := 1.0 if reduce else clampf(local_t / 0.32, 0.0, 1.0)
		var bounce := 1.0 if reduce else (1.0 + sin(pop_t * PI) * 0.10 + sin(local_t * 4.2) * 0.02)
		var lw := minf(vp.x * 0.92, 990.0) * bounce
		var lh := lw * (float(_tex_logo.get_height()) / maxf(1.0, float(_tex_logo.get_width())))
		draw_texture_rect(_tex_logo, Rect2(logo_center - Vector2(lw * 0.5, lh * 0.5), Vector2(lw, lh)), false)

	# Joyful 7-Organ Hero Parade dancing above the bottom story card!
	if not _organ_tex_list.is_empty():
		var count := _organ_tex_list.size()
		var span_w := minf(vp.x * 0.90, 960.0)
		var start_x := (vp.x - span_w) * 0.5
		var step_x := span_w / float(maxi(1, count - 1))
		var base_y := vp.y * 0.785
		for idx in range(count):
			var otex: Texture2D = _organ_tex_list[idx]
			var is_heart := (idx == 3)
			var sz := 152.0 if is_heart else 122.0
			var hop := 0.0 if reduce else absf(sin(local_t * 7.2 + float(idx) * 0.65)) * 28.0
			var cx := start_x + step_x * float(idx)
			var cy := base_y - hop - (16.0 if is_heart else 0.0)
			draw_circle(Vector2(cx, cy), sz * 0.54, Color(1.0, 0.92, 0.44, 0.26))
			draw_texture_rect(otex, Rect2(Vector2(cx - sz * 0.5, cy - sz * 0.5), Vector2(sz, sz)), false)
