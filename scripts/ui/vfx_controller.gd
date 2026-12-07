class_name VFXController
extends Control
## Lightweight, Android-friendly particle bursts, pulse rings, combo banners, floating popups, and optional shake.

var _tex_star: Texture2D
var _tex_heart: Texture2D
var _tex_leaf: Texture2D
var _tex_pulse_ring: Texture2D
var _tex_shield_aura: Texture2D
var _tex_coin_gold: Texture2D
var _tex_lightning: Texture2D
var _tex_cutin_bg: Texture2D
var _font_bold: Font
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 9001
	_tex_star = _safe_load("res://assets/sprites/tiles/particle_star.png")
	_tex_heart = _safe_load("res://assets/sprites/tiles/particle_heart.png")
	_tex_leaf = _safe_load("res://assets/sprites/tiles/particle_leaf.png")
	_tex_pulse_ring = _safe_load("res://assets/sprites/tiles/pulse_ring.png")
	_tex_shield_aura = _safe_load("res://assets/sprites/tiles/overlay_shield_aura.png")
	_tex_coin_gold = _safe_load("res://assets/sprites/tiles/particle_coin_gold.png")
	_tex_lightning = _safe_load("res://assets/sprites/tiles/particle_lightning.png")
	_tex_cutin_bg = _safe_load("res://assets/ui/banner_captain_cutin_bg.png")
	_font_bold = _safe_load_font("res://assets/fonts/Inter-SemiBold.ttf")


func _safe_load(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


func _safe_load_font(path: String) -> Font:
	return load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font


func clear_all() -> void:
	for child in get_children():
		child.queue_free()


func spawn_tile_burst(local_pos: Vector2, kind: String, cell_px: int, is_large: bool = false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var reduce := GameManager.is_reduce_motion()
	var count := 4 if reduce else (12 if is_large else 7)
	var tex := _tex_star
	var tint := Color(1, 0.9, 0.5)
	match kind:
		"heart":
			tex = _tex_heart
			tint = Color(1.0, 0.45, 0.58)
		"brain":
			tex = _tex_star
			tint = Color(0.76, 0.56, 1.0)
		"lungs":
			tex = _tex_star
			tint = Color(0.38, 0.92, 0.90)
		"kidneys":
			tex = _tex_star
			tint = Color(1.0, 0.72, 0.28)
		"stomach":
			tex = _tex_star
			tint = Color(1.0, 0.62, 0.36)
		"liver":
			tex = _tex_star
			tint = Color(1.0, 0.84, 0.22)
		"muscle":
			tex = _tex_heart
			tint = Color(0.96, 0.26, 0.64)
		"care":
			tex = _tex_leaf
			tint = Color(0.32, 0.96, 0.56)
		"bloom":
			tex = _tex_star
			tint = Color(1.0, 0.90, 0.32)
		"overload":
			tex = _tex_star
			tint = Color(1.0, 0.42, 0.25)

	if not reduce:
		spawn_pulse_ring(local_pos, Color(tint.r, tint.g, tint.b, 0.72), cell_px, 0.92 if is_large else 0.72)

	if tex == null:
		return

	var base_scale := clampf(float(cell_px) / 310.0, 0.17, 0.46)
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.modulate = tint
		sp.position = local_pos
		sp.scale = Vector2.ONE * base_scale * _rng.randf_range(0.85, 1.42)
		add_child(sp)

		var ang := (TAU / float(count)) * float(i) + _rng.randf_range(-0.30, 0.30)
		var dist := float(cell_px) * _rng.randf_range(0.52, 1.28 if is_large else 0.88)
		var target := local_pos + Vector2(cos(ang), sin(ang)) * dist
		var dur := 0.20 if reduce else _rng.randf_range(0.32, 0.52)

		var tw := sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", _rng.randf_range(-2.4, 2.4), dur)
		tw.tween_property(sp, "scale", Vector2.ZERO, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sp, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(sp.queue_free)


func spawn_pulse_ring(local_pos: Vector2, color: Color, cell_px: int, radius_cells: float = 1.65) -> void:
	if DisplayServer.get_name() == "headless" or _tex_pulse_ring == null:
		return
	var sp := Sprite2D.new()
	sp.texture = _tex_pulse_ring
	sp.modulate = color
	sp.position = local_pos
	var start_scale := float(cell_px) * 0.45 / 256.0
	var end_scale := float(cell_px) * radius_cells * 2.0 / 256.0
	sp.scale = Vector2.ONE * start_scale
	add_child(sp)

	var dur := 0.18 if GameManager.is_reduce_motion() else 0.42
	var tw := sp.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2.ONE * end_scale, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(sp.queue_free)


func _is_xl_text() -> bool:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "large_text", true))
	return true


func spawn_floating_text(local_pos: Vector2, text_str: String, color: Color, font_px: int = 34) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var final_px := maxi(34, font_px + 6) if _is_xl_text() else maxi(28, font_px)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", final_px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.10, 0.12, 0.98))
	lbl.add_theme_constant_override("outline_size", 9)
	lbl.size = Vector2(480, 68)
	lbl.pivot_offset = Vector2(240, 34)
	lbl.position = local_pos - Vector2(240, 34)
	add_child(lbl)

	var reduce := GameManager.is_reduce_motion()
	var rise := 22.0 if reduce else 78.0
	var dur := 0.40 if reduce else 0.94
	if not reduce:
		lbl.scale = Vector2.ONE * 0.65
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	if not reduce:
		tw.tween_property(lbl, "scale", Vector2.ONE * 1.16, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "scale", Vector2.ONE, 0.13).set_delay(0.15)
	tw.tween_property(lbl, "position:y", lbl.position.y - rise, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur * 0.42).set_delay(dur * 0.58)
	tw.chain().tween_callback(lbl.queue_free)


func spawn_combo_banner(center_pos: Vector2, text_str: String, color: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.18, 0.18, 0.94)
	sb.border_color = color
	sb.set_border_width_all(4)
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(28)
	sb.shadow_size = 16
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	pill.add_theme_stylebox_override("panel", sb)

	var banner_px := 46 if _is_xl_text() else 42
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", banner_px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.09, 0.11, 0.98))
	lbl.add_theme_constant_override("outline_size", 9)
	pill.add_child(lbl)

	pill.custom_minimum_size = Vector2(640, 86)
	pill.size = Vector2(640, 86)
	pill.pivot_offset = Vector2(320, 43)
	pill.position = center_pos - Vector2(320, 43)
	pill.scale = Vector2.ONE * (1.0 if GameManager.is_reduce_motion() else 0.52)
	add_child(pill)

	var dur := 0.48 if GameManager.is_reduce_motion() else 1.12
	var tw := pill.create_tween()
	if not GameManager.is_reduce_motion():
		tw.tween_property(pill, "scale", Vector2.ONE * 1.12, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(pill, "scale", Vector2.ONE, 0.12)
	tw.tween_property(pill, "position:y", pill.position.y - (18.0 if GameManager.is_reduce_motion() else 52.0), dur * 0.65)
	tw.parallel().tween_property(pill, "modulate:a", 0.0, dur * 0.4).set_delay(dur * 0.6)
	tw.chain().tween_callback(pill.queue_free)


func spawn_confetti_burst(area: Rect2) -> void:
	if DisplayServer.get_name() == "headless" or GameManager.is_reduce_motion():
		return
	var palette := [
		Color(1.0, 0.84, 0.22),
		Color(0.20, 0.90, 0.58),
		Color(1.0, 0.42, 0.54),
		Color(0.32, 0.82, 1.0),
		Color(0.82, 0.50, 1.0)
	]
	var tex := _tex_star if _tex_star != null else _tex_leaf
	if tex == null:
		return
	for i in range(22):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.modulate = palette[i % palette.size()]
		var start_x := area.position.x + _rng.randf_range(0.05, 0.95) * area.size.x
		var start_y := area.position.y - _rng.randf_range(10.0, 80.0)
		sp.position = Vector2(start_x, start_y)
		sp.scale = Vector2.ONE * _rng.randf_range(0.14, 0.28)
		sp.rotation = _rng.randf_range(0.0, TAU)
		add_child(sp)
		var end_pos := Vector2(start_x + _rng.randf_range(-90.0, 90.0), area.position.y + area.size.y * _rng.randf_range(0.55, 0.95))
		var dur := _rng.randf_range(0.95, 1.55)
		var tw := sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", end_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", sp.rotation + _rng.randf_range(-4.0, 4.0), dur)
		tw.tween_property(sp, "modulate:a", 0.0, 0.45).set_delay(dur - 0.45)
		tw.chain().tween_callback(sp.queue_free)


func spawn_explosion_splash(local_pos: Vector2, color: Color, cell_px: int, intensity: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var reduce := GameManager.is_reduce_motion()
	# Double concentric shockwave rings
	spawn_pulse_ring(local_pos, color, cell_px, 1.85 * intensity)
	if not reduce:
		spawn_pulse_ring(local_pos, Color(1.0, 0.96, 0.72, 0.95), cell_px, 2.75 * intensity)
	var tex := _tex_star if _tex_star != null else _tex_leaf
	if tex == null:
		return
	var count := 6 if reduce else clampi(int(round(16.0 * intensity)), 12, 28)
	var base_scale := clampf(float(cell_px) / 290.0, 0.18, 0.48)
	var palette := [color, Color(1.0, 0.92, 0.36), Color(1.0, 0.48, 0.22), Color(1.0, 1.0, 1.0)]
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.modulate = palette[i % palette.size()]
		sp.position = local_pos
		sp.scale = Vector2.ONE * base_scale * _rng.randf_range(0.85, 1.45)
		sp.rotation = _rng.randf_range(0.0, TAU)
		add_child(sp)
		var ang := (TAU / float(count)) * float(i) + _rng.randf_range(-0.22, 0.22)
		var dist := float(cell_px) * _rng.randf_range(0.85, 2.15 * intensity)
		var target := local_pos + Vector2(cos(ang), sin(ang)) * dist
		var dur := 0.22 if reduce else _rng.randf_range(0.38, 0.62)
		var tw := sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", target, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", sp.rotation + _rng.randf_range(-5.0, 5.0), dur)
		tw.tween_property(sp, "scale", Vector2.ZERO, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sp, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(sp.queue_free)


func spawn_cross_beam(center_pos: Vector2, board_rect: Rect2, color: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var reduce := GameManager.is_reduce_motion()
	var dur := 0.20 if reduce else 0.44
	var beam_thickness := clampf(board_rect.size.x * 0.085, 42.0, 74.0)

	# Horizontal beam across board
	var h_beam := ColorRect.new()
	h_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_beam.color = Color(color.r, color.g, color.b, 0.88)
	h_beam.position = Vector2(board_rect.position.x, center_pos.y - beam_thickness * 0.5)
	h_beam.size = Vector2(board_rect.size.x, beam_thickness)
	h_beam.pivot_offset = Vector2(board_rect.size.x * 0.5, beam_thickness * 0.5)
	add_child(h_beam)

	# Vertical beam across board
	var v_beam := ColorRect.new()
	v_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_beam.color = Color(color.r, color.g, color.b, 0.88)
	v_beam.position = Vector2(center_pos.x - beam_thickness * 0.5, board_rect.position.y)
	v_beam.size = Vector2(beam_thickness, board_rect.size.y)
	v_beam.pivot_offset = Vector2(beam_thickness * 0.5, board_rect.size.y * 0.5)
	add_child(v_beam)

	var beams: Array[ColorRect] = [h_beam, v_beam]
	for beam in beams:
		var tw: Tween = beam.create_tween()
		tw.set_parallel(true)
		if beam == h_beam:
			tw.tween_property(beam, "scale", Vector2(1.0, 0.08), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(beam, "scale", Vector2(0.08, 1.0), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(beam, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(beam.queue_free)


func spawn_screen_flash(area: Rect2, color: Color, duration: float = 0.42) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(color.r, color.g, color.b, 0.34 if GameManager.is_reduce_motion() else 0.52)
	flash.position = area.position
	flash.size = area.size
	add_child(flash)
	var dur := minf(duration, 0.22) if GameManager.is_reduce_motion() else duration
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(flash.queue_free)


func spawn_event_atmosphere(board_rect: Rect2, event_id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var reduce := GameManager.is_reduce_motion()
	var tint := Color(0.92, 0.34, 0.14)
	var particle_col := Color(0.98, 0.54, 0.22)
	var count := 8 if reduce else 20
	match event_id:
		"wildfire_haze":
			tint = Color(0.88, 0.32, 0.10)
			particle_col = Color(1.0, 0.56, 0.18)
		"smoke_wave":
			tint = Color(0.42, 0.44, 0.48)
			particle_col = Color(0.76, 0.78, 0.82)
		"binge_drinking":
			tint = Color(0.68, 0.18, 0.82)
			particle_col = Color(0.94, 0.52, 1.0)
		"all_nighter":
			tint = Color(0.14, 0.16, 0.46)
			particle_col = Color(0.56, 0.68, 1.0)
		"screen_marathon":
			tint = Color(0.10, 0.58, 0.88)
			particle_col = Color(0.46, 0.92, 1.0)
		"junk_feast":
			tint = Color(0.92, 0.22, 0.18)
			particle_col = Color(1.0, 0.72, 0.20)
	spawn_screen_flash(board_rect, tint, 0.65)
	var tex: Texture2D = _tex_star if _tex_star != null else _tex_leaf
	if tex == null:
		return
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.modulate = Color(particle_col.r, particle_col.g, particle_col.b, 0.86)
		var sx := board_rect.position.x + _rng.randf_range(0.04, 0.96) * board_rect.size.x
		var sy := board_rect.position.y + _rng.randf_range(0.08, 0.92) * board_rect.size.y
		sp.position = Vector2(sx, sy)
		sp.scale = Vector2.ONE * _rng.randf_range(0.18, 0.44)
		sp.rotation = _rng.randf_range(0.0, TAU)
		add_child(sp)
		var drift := Vector2(_rng.randf_range(-110.0, 110.0), _rng.randf_range(-140.0, -40.0))
		if event_id == "all_nighter" or event_id == "screen_marathon":
			drift.y = _rng.randf_range(40.0, 130.0)
		var dur := 0.35 if reduce else _rng.randf_range(0.75, 1.35)
		var tw: Tween = sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", sp.position + drift, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", sp.rotation + _rng.randf_range(-3.0, 3.0), dur)
		tw.tween_property(sp, "modulate:a", 0.0, dur * 0.55).set_delay(dur * 0.45)
		tw.chain().tween_callback(sp.queue_free)


func trigger_shake(target: Control, strength: float = 8.0) -> void:
	if DisplayServer.get_name() == "headless" or target == null or not is_instance_valid(target):
		return
	if not GameManager.is_screen_shake_enabled():
		return
	if target.has_method("apply_visual_shake"):
		target.call("apply_visual_shake", strength)
		return
	if target.get_parent() is Container:
		# Never mutate Control.position of a direct Container child; delegate to parent game if supported
		var par_game := target.get_parent().get_parent()
		if par_game != null and par_game.has_method("apply_visual_shake"):
			par_game.call("apply_visual_shake", strength)
		return
	var base_pos: Vector2 = target.position
	if target.has_meta("_nadiloopa_shake_tween"):
		var prev_tw: Variant = target.get_meta("_nadiloopa_shake_tween")
		if prev_tw is Tween and (prev_tw as Tween).is_valid():
			(prev_tw as Tween).kill()
		if target.has_meta("_nadiloopa_base_pos"):
			base_pos = target.get_meta("_nadiloopa_base_pos") as Vector2
			target.position = base_pos
	target.set_meta("_nadiloopa_base_pos", base_pos)
	var tw := target.create_tween()
	target.set_meta("_nadiloopa_shake_tween", tw)
	tw.tween_property(target, "position", base_pos + Vector2(strength, -strength * 0.5), 0.04)
	tw.tween_property(target, "position", base_pos + Vector2(-strength * 0.8, strength * 0.6), 0.04)
	tw.tween_property(target, "position", base_pos + Vector2(strength * 0.4, strength * 0.3), 0.04)
	tw.tween_property(target, "position", base_pos, 0.04)


func spawn_hype_callout(center_pos: Vector2, combo_tier: int, custom_sub: String = "") -> void:
	var tier := clampi(combo_tier, 1, 5)
	var loc := get_node_or_null("/root/LocalizationManager")
	var key := "HYPE_TIER_%d" % tier
	var headline := str(loc.call("tr_key", key)) if (loc != null and loc.has_method("tr_key")) else key
	if custom_sub != "":
		headline = headline + "  " + custom_sub

	var tier_colors := [
		Color(0.32, 0.98, 0.72),
		Color(1.0, 0.78, 0.24),
		Color(0.38, 0.94, 1.0),
		Color(1.0, 0.48, 0.88),
		Color(1.0, 0.90, 0.22)
	]
	var accent: Color = tier_colors[tier - 1]
	var aud := get_node_or_null("/root/AudioManager")
	if aud != null and tier >= 4 and aud.has_method("play_sfx"):
		aud.call("play_sfx", "hype_ultra", 0.96 + float(tier - 4) * 0.08, -1.5)

	if DisplayServer.get_name() == "headless":
		return

	var reduce := GameManager.is_reduce_motion()
	spawn_pulse_ring(center_pos, accent, 118, 1.35 + float(tier) * 0.28)
	if not reduce and tier >= 3:
		var spark_tex := _tex_lightning if _tex_lightning != null else _tex_star
		if spark_tex != null:
			var burst_n := 6 + tier * 2
			for i in range(burst_n):
				var sp := Sprite2D.new()
				sp.texture = spark_tex
				sp.modulate = accent if (i % 2 == 0) else Color(1.0, 0.96, 0.68)
				sp.position = center_pos
				sp.scale = Vector2.ONE * _rng.randf_range(0.20, 0.36 + float(tier) * 0.04)
				sp.rotation = _rng.randf_range(0.0, TAU)
				add_child(sp)
				var ang := (TAU / float(burst_n)) * float(i)
				var dist := _rng.randf_range(120.0, 220.0 + float(tier) * 28.0)
				var tw_s := sp.create_tween()
				tw_s.set_parallel(true)
				tw_s.tween_property(sp, "position", center_pos + Vector2(cos(ang), sin(ang)) * dist, 0.44).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				tw_s.tween_property(sp, "scale", Vector2.ZERO, 0.44)
				tw_s.tween_property(sp, "modulate:a", 0.0, 0.44)
				tw_s.chain().tween_callback(sp.queue_free)
		if tier >= 4:
			spawn_confetti_burst(Rect2(center_pos - Vector2(380, 260), Vector2(760, 520)))

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.12, 0.20, 0.95) if tier < 5 else Color(0.18, 0.06, 0.24, 0.97)
	sb.border_color = accent
	sb.set_border_width_all(4 + mini(2, tier / 2))
	sb.border_width_bottom = 9 + mini(3, tier)
	sb.set_corner_radius_all(30)
	sb.shadow_size = 20
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.42)
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	pill.add_theme_stylebox_override("panel", sb)

	var fpx := (42 + tier * 3) if _is_xl_text() else (38 + tier * 3)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = headline
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", fpx)
	lbl.add_theme_color_override("font_color", accent.lightened(0.22))
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.10, 0.98))
	lbl.add_theme_constant_override("outline_size", 10)
	pill.add_child(lbl)

	var pw := clampf(620.0 + float(tier) * 44.0, 620.0, 880.0)
	pill.custom_minimum_size = Vector2(pw, 92)
	pill.size = Vector2(pw, 92)
	pill.pivot_offset = Vector2(pw * 0.5, 46)
	var clamped_x := clampf(center_pos.x, pw * 0.5 + 16.0, maxf(pw * 0.5 + 16.0, size.x - pw * 0.5 - 16.0)) if size.x > 100.0 else center_pos.x
	pill.position = Vector2(clamped_x - pw * 0.5, center_pos.y - 46.0)
	pill.scale = Vector2.ONE * (1.0 if reduce else 0.38)
	pill.rotation = 0.0 if reduce else _rng.randf_range(-0.05, 0.05)
	add_child(pill)

	var dur := 0.55 if reduce else (1.25 + float(tier) * 0.10)
	var tw := pill.create_tween()
	if not reduce:
		tw.tween_property(pill, "scale", Vector2.ONE * (1.14 + float(tier) * 0.03), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(pill, "rotation", 0.0, 0.16)
		tw.tween_property(pill, "scale", Vector2.ONE, 0.11)
	tw.tween_property(pill, "position:y", pill.position.y - (20.0 if reduce else 58.0), dur * 0.62)
	tw.parallel().tween_property(pill, "modulate:a", 0.0, dur * 0.38).set_delay(dur * 0.62)
	tw.chain().tween_callback(pill.queue_free)


func spawn_captain_cutin(viewport_size: Vector2, _organ_key: String, title_text: String, desc_text: String, organ_tex: Texture2D, accent: Color = Color(1.0, 0.86, 0.24)) -> void:
	var aud := get_node_or_null("/root/AudioManager")
	if aud != null and aud.has_method("play_sfx"):
		aud.call("play_sfx", "captain_ultimate", 1.0, 0.0)
	if DisplayServer.get_name() == "headless":
		return

	var reduce := GameManager.is_reduce_motion()
	var vsz := viewport_size if viewport_size.x > 100.0 else Vector2(1080, 2400)
	spawn_screen_flash(Rect2(Vector2.ZERO, vsz), accent, 0.34)

	var card_w := minf(vsz.x - 32.0, 980.0)
	var card_h := 228.0
	var target_x := (vsz.x - card_w) * 0.5
	var target_y := clampf(vsz.y * 0.27, 250.0, 680.0)

	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 90
	holder.size = Vector2(card_w, card_h)
	holder.pivot_offset = Vector2(card_w * 0.5, card_h * 0.5)
	holder.position = Vector2(target_x if reduce else -card_w - 60.0, target_y)
	add_child(holder)

	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.11, 0.18, 0.96)
	sb.border_color = Color(1.0, 0.90, 0.36, 0.99)
	sb.set_border_width_all(5)
	sb.border_width_bottom = 11
	sb.set_corner_radius_all(28)
	sb.shadow_size = 26
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
	sb.shadow_offset = Vector2(0, 8)
	frame.add_theme_stylebox_override("panel", sb)
	holder.add_child(frame)

	if _tex_cutin_bg != null:
		var bg_tex := TextureRect.new()
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.texture = _tex_cutin_bg
		bg_tex.modulate = Color(1.0, 1.0, 1.0, 0.82)
		holder.add_child(bg_tex)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 22
	hb.offset_right = -22
	hb.offset_top = 14
	hb.offset_bottom = -18
	hb.add_theme_constant_override("separation", 18)
	holder.add_child(hb)

	if organ_tex != null:
		var mascot_tr := TextureRect.new()
		mascot_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mascot_tr.custom_minimum_size = Vector2(184, 184)
		mascot_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mascot_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mascot_tr.texture = organ_tex
		mascot_tr.pivot_offset = Vector2(92, 92)
		hb.add_child(mascot_tr)
		if not reduce:
			mascot_tr.scale = Vector2.ONE * 0.55
			var mtw := mascot_tr.create_tween()
			mtw.tween_property(mascot_tr, "scale", Vector2.ONE * 1.16, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			mtw.tween_property(mascot_tr, "scale", Vector2.ONE, 0.12)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.add_theme_constant_override("separation", 6)
	hb.add_child(vb)

	var lbl_t := Label.new()
	lbl_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_t.text = title_text
	lbl_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_t.add_theme_font_override("font", _font_bold)
	lbl_t.add_theme_font_size_override("font_size", 40 if _is_xl_text() else 36)
	lbl_t.add_theme_color_override("font_color", Color(1.0, 0.94, 0.38))
	lbl_t.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.10, 0.99))
	lbl_t.add_theme_constant_override("outline_size", 10)
	vb.add_child(lbl_t)

	var lbl_d := Label.new()
	lbl_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_d.text = desc_text
	lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_d.add_theme_font_override("font", _font_bold)
	lbl_d.add_theme_font_size_override("font_size", 27 if _is_xl_text() else 25)
	lbl_d.add_theme_color_override("font_color", Color.WHITE)
	lbl_d.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.10, 0.98))
	lbl_d.add_theme_constant_override("outline_size", 7)
	vb.add_child(lbl_d)

	var tw := holder.create_tween()
	if reduce:
		holder.modulate.a = 0.0
		tw.tween_property(holder, "modulate:a", 1.0, 0.14)
		tw.tween_property(holder, "modulate:a", 0.0, 0.24).set_delay(0.82)
	else:
		tw.tween_property(holder, "position:x", target_x, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2(1.03, 1.03), 0.72)
		tw.tween_property(holder, "position:x", vsz.x + 80.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(holder, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(holder.queue_free)


func spawn_coin_fountain(origin_pos: Vector2, target_pos: Vector2, coin_count: int = 8, on_arrive: Callable = Callable()) -> void:
	var aud := get_node_or_null("/root/AudioManager")
	if DisplayServer.get_name() == "headless":
		if aud != null and aud.has_method("play_sfx"):
			aud.call("play_sfx", "coin_magnet", 1.0, -2.0)
		if on_arrive.is_valid():
			on_arrive.call()
		return

	var tex := _tex_coin_gold if _tex_coin_gold != null else _tex_star
	if tex == null:
		return
	var reduce := GameManager.is_reduce_motion()
	var n := clampi(3 if reduce else coin_count, 2, 16)
	for i in range(n):
		var sp := Sprite2D.new()
		sp.z_index = 85
		sp.texture = tex
		sp.position = origin_pos
		sp.scale = Vector2.ONE * (0.30 if _tex_coin_gold != null else 0.24)
		add_child(sp)

		var scatter := origin_pos + Vector2(_rng.randf_range(-130.0, 130.0), _rng.randf_range(-110.0, 55.0))
		var delay_s := float(i) * 0.038
		var fly_dur := 0.24 if reduce else _rng.randf_range(0.36, 0.48)
		var is_last := (i == n - 1)
		var tw := sp.create_tween()
		if not reduce:
			tw.tween_property(sp, "position", scatter, 0.14).set_delay(delay_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(sp, "scale", sp.scale * 1.24, 0.14).set_delay(delay_s)
		tw.tween_property(sp, "position", target_pos, fly_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(sp, "scale", sp.scale * 0.72, fly_dur)
		tw.tween_callback(func():
			if aud != null and aud.has_method("play_sfx") and (i % 2 == 0 or is_last):
				aud.call("play_sfx", "coin_magnet", 0.96 + float(i) * 0.035, -3.0)
			if on_arrive.is_valid():
				on_arrive.call()
			sp.queue_free()
		)


func spawn_firework_finale(area: Rect2, bursts: int = 5) -> void:
	var aud := get_node_or_null("/root/AudioManager")
	if DisplayServer.get_name() == "headless":
		if aud != null and aud.has_method("play_sfx"):
			aud.call("play_sfx", "firework_burst", 1.0, -1.5)
		return
	if GameManager.is_reduce_motion():
		spawn_pulse_ring(area.get_center(), Color(1.0, 0.88, 0.28), 140, 1.8)
		return

	spawn_confetti_burst(area)
	var colors := [
		Color(1.0, 0.88, 0.24),
		Color(0.28, 0.98, 0.72),
		Color(1.0, 0.38, 0.66),
		Color(0.36, 0.88, 1.0),
		Color(0.84, 0.52, 1.0)
	]
	var total := clampi(bursts, 2, 7)
	for b in range(total):
		var bpos := Vector2(
			area.position.x + _rng.randf_range(0.16, 0.84) * area.size.x,
			area.position.y + _rng.randf_range(0.14, 0.56) * area.size.y
		)
		var bcol: Color = colors[b % colors.size()]
		var delay_b := float(b) * 0.14
		var marker := Node.new()
		add_child(marker)
		var tw := marker.create_tween()
		tw.tween_interval(delay_b)
		tw.tween_callback(func():
			if aud != null and aud.has_method("play_sfx"):
				aud.call("play_sfx", "firework_burst", 0.92 + float(b) * 0.06, -2.0)
			spawn_explosion_splash(bpos, bcol, 130, 1.25)
			if _tex_lightning != null:
				var sp := Sprite2D.new()
				sp.z_index = 80
				sp.texture = _tex_lightning
				sp.modulate = bcol.lightened(0.25)
				sp.position = bpos
				sp.scale = Vector2.ONE * 0.18
				add_child(sp)
				var stw := sp.create_tween()
				stw.set_parallel(true)
				stw.tween_property(sp, "scale", Vector2.ONE * 1.15, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				stw.tween_property(sp, "modulate:a", 0.0, 0.34)
				stw.chain().tween_callback(sp.queue_free)
			marker.queue_free()
		)


func spawn_electric_arc(from_pos: Vector2, to_pos: Vector2, color: Color = Color(1.0, 0.94, 0.42)) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var line := Line2D.new()
	line.z_index = 78
	line.width = 5.0 if GameManager.is_reduce_motion() else 7.5
	line.default_color = color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var segs := 2 if GameManager.is_reduce_motion() else 6
	var dir := to_pos - from_pos
	var perp := Vector2(-dir.y, dir.x).normalized()
	line.add_point(from_pos)
	for i in range(1, segs):
		var f := float(i) / float(segs)
		var jitter := 0.0 if GameManager.is_reduce_motion() else _rng.randf_range(-18.0, 18.0)
		line.add_point(from_pos.lerp(to_pos, f) + perp * jitter)
	line.add_point(to_pos)
	add_child(line)
	var tw := line.create_tween()
	tw.set_parallel(true)
	tw.tween_property(line, "width", 0.5, 0.24)
	tw.tween_property(line, "modulate:a", 0.0, 0.24)
	tw.chain().tween_callback(line.queue_free)


