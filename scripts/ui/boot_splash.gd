class_name BootSplash
extends Control
## Official dr. Erta STORYWORKS Boot & Cover Intro Player (6.00s @ 60 FPS, #000000 canvas,
## 9:16 centered aspect preservation, tap/key/back skip after 0.80s, and reusable Main Menu showcase mode).

signal finished_playback

const NEXT_SCENE := "res://scenes/main.tscn"
const INTRO_VIDEO_PATH := "res://assets/intro/storyworks_intro.ogv"
const COVER_IMAGE_PATH := "res://assets/intro/storyworks_cover_9x16.jpg"
const SKIP_LOCK_SEC := 0.80
const MAX_DURATION_SEC := 6.35

static var has_played_boot_video: bool = false

var is_overlay_mode: bool = false
var _player: VideoStreamPlayer = null
var _cover_rect: TextureRect = null
var _fade_layer: Control = null
var _lbl_skip_hint: Label = null
var _exiting: bool = false
var _elapsed: float = 0.0
var _font_bold: Font = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_fade_layer = Control.new()
	_fade_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_layer)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = 9.0 / 16.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.alignment_horizontal = AspectRatioContainer.ALIGNMENT_CENTER
	aspect.alignment_vertical = AspectRatioContainer.ALIGNMENT_CENTER
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(aspect)

	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aspect.add_child(stage)

	_cover_rect = TextureRect.new()
	_cover_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cover_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(COVER_IMAGE_PATH):
		_cover_rect.texture = load(COVER_IMAGE_PATH)
	stage.add_child(_cover_rect)

	if ResourceLoader.exists(INTRO_VIDEO_PATH):
		var vstream := load(INTRO_VIDEO_PATH)
		if vstream is VideoStream:
			_player = VideoStreamPlayer.new()
			_player.stream = vstream
			_player.expand = true
			_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_player.finished.connect(_finish_intro)
			stage.add_child(_player)

	_font_bold = load("res://assets/fonts/Inter-SemiBold.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-SemiBold.ttf") else ThemeDB.fallback_font
	_lbl_skip_hint = Label.new()
	_lbl_skip_hint.anchor_left = 0.0
	_lbl_skip_hint.anchor_right = 1.0
	_lbl_skip_hint.anchor_top = 1.0
	_lbl_skip_hint.anchor_bottom = 1.0
	_lbl_skip_hint.offset_top = -86.0
	_lbl_skip_hint.offset_bottom = -30.0
	_lbl_skip_hint.offset_right = -36.0
	_lbl_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_skip_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_skip_hint.add_theme_font_override("font", _font_bold)
	_lbl_skip_hint.add_theme_font_size_override("font_size", 26)
	_lbl_skip_hint.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, 0.0))
	_lbl_skip_hint.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_lbl_skip_hint.add_theme_constant_override("outline_size", 5)
	_update_skip_label_text()
	_fade_layer.add_child(_lbl_skip_hint)

	if not is_overlay_mode:
		start_playback()


func _update_skip_label_text() -> void:
	if not is_instance_valid(_lbl_skip_hint):
		return
	var loc_node := get_node_or_null("/root/LocalizationManager")
	var is_id := (loc_node != null and str(loc_node.get("current_locale")) == "id")
	_lbl_skip_hint.text = "Ketuk untuk Lewati ⏭" if is_id else "Tap to Skip ⏭"


func start_playback() -> void:
	_exiting = false
	_elapsed = 0.0
	visible = true
	if is_instance_valid(_fade_layer):
		_fade_layer.modulate = Color.WHITE
	if is_instance_valid(_lbl_skip_hint):
		_update_skip_label_text()
		_lbl_skip_hint.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, 0.0))
	if not is_overlay_mode:
		has_played_boot_video = true
		var audio_node := get_node_or_null("/root/AudioManager")
		if audio_node != null and audio_node.has_method("stop_music"):
			audio_node.call("stop_music")
	if is_instance_valid(_player) and DisplayServer.get_name() != "headless":
		_player.stop()
		_player.play()
		# Hide static cover once video begins decoding frames cleanly
		if is_instance_valid(_cover_rect):
			_cover_rect.visible = true


func _process(delta: float) -> void:
	if not visible or _exiting:
		return
	_elapsed += delta
	if _elapsed >= 0.12 and is_instance_valid(_player) and _player.is_playing() and is_instance_valid(_cover_rect):
		_cover_rect.visible = false
	if _elapsed >= SKIP_LOCK_SEC and is_instance_valid(_lbl_skip_hint):
		var a := clampf((_elapsed - SKIP_LOCK_SEC) / 0.35, 0.0, 0.76)
		_lbl_skip_hint.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, a))
	if DisplayServer.get_name() == "headless" and _elapsed >= 0.15:
		_finish_intro()
	elif _elapsed >= MAX_DURATION_SEC:
		_finish_intro()


func _input(event: InputEvent) -> void:
	if not visible or _exiting or _elapsed < SKIP_LOCK_SEC:
		return
	if (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) \
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
		or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo):
		get_viewport().set_input_as_handled()
		_finish_intro()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and not _exiting and _elapsed >= SKIP_LOCK_SEC:
		_finish_intro()


func force_skip_now() -> void:
	_finish_intro()


func _finish_intro() -> void:
	if _exiting:
		return
	_exiting = true
	if DisplayServer.get_name() == "headless":
		_complete_transition()
		return
	var target: Control = _fade_layer if is_instance_valid(_fade_layer) else self
	var tw := create_tween()
	tw.tween_property(target, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_complete_transition)


func _complete_transition() -> void:
	if is_instance_valid(_player):
		_player.stop()
	if is_instance_valid(_cover_rect):
		_cover_rect.visible = true
	if is_overlay_mode:
		visible = false
		finished_playback.emit()
	else:
		finished_playback.emit()
		if is_inside_tree():
			get_tree().change_scene_to_file(NEXT_SCENE)
