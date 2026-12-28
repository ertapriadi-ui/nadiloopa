class_name MainController
extends Control
## Coordinates screens, 100-level chapters, Endless Zen, Daily Sanctuary, Tactical Care Dock,
## Sanctuary Almanac & Achievements, bilingual localization, and safe areas.

const BG_SPLASH_PATH := "res://assets/backgrounds/bg_splash.png"
const BG_MENU_PATH := "res://assets/backgrounds/bg_menu.png"
const BG_HERO_AVENGERS_PATH := "res://assets/backgrounds/bg_hero_avengers.png"
const BG_GAME_PATH := "res://assets/backgrounds/bg_gameplay.png"

const CHAPTER_NAMES := [
	[1, "Tropical Dawn", "Fajar Tropis"],
	[2, "Bamboo Stream", "Arus Bambu"],
	[3, "Herbal Terrace", "Teras Herbal"],
	[4, "Coral Reef", "Terumbu Karang"],
	[5, "Emerald Canopy", "Kanopi Zamrud"],
	[6, "Lotus Lagoon", "Danau Teratai"],
	[7, "Monsoon Rhythm", "Irama Muson"],
	[8, "Sanctuary Peak", "Puncak Suaka"],
	[9, "Golden Archipelago", "Nusantara Emas"],
	[10, "Grand Harmony", "Harmoni Agung"]
]

const ALMANAC_CARDS := [
	["heart", "ALMANAC_CARD_HEART"],
	["brain", "ALMANAC_CARD_BRAIN"],
	["lungs", "ALMANAC_CARD_LUNGS"],
	["kidneys", "ALMANAC_CARD_KIDNEYS"],
	["stomach", "ALMANAC_CARD_STOMACH"],
	["muscle", "ALMANAC_CARD_MUSCLE"],
	["liver", "ALMANAC_CARD_LIVER"],
	["care", "ALMANAC_CARD_CARE"],
	["bloom", "ALMANAC_CARD_BLOOM"]
]

const ALMANAC_VILLAIN_CARDS := [
	["tile", "overload", "ALMANAC_CARD_OVERLOAD"],
	["tile", "overload_soda", "ALMANAC_VILLAIN_SODA"],
	["tile", "overload_snack", "ALMANAC_VILLAIN_SNACK"],
	["tile", "overload_smoke", "ALMANAC_VILLAIN_SMOKE"],
	["tile", "overload_armor", "ALMANAC_CARD_ARMOR"],
	["event", "junk_feast", "ALMANAC_BOSS_JUNK"],
	["event", "all_nighter", "ALMANAC_BOSS_SLEEP"],
	["event", "screen_marathon", "ALMANAC_BOSS_SCREEN"],
	["event", "wildfire_haze", "ALMANAC_BOSS_HAZE"],
	["event", "binge_drinking", "ALMANAC_BOSS_DRINK"]
]

const ACHIEVEMENT_KEYS := [
	"ACH_FIRST_WIN", "ACH_CH1", "ACH_LOOP_1", "ACH_LOOP_10", "ACH_ABILITY_1",
	"ACH_OVERLOAD_20", "ACH_HALFWAY", "ACH_ENDLESS_5", "ACH_DAILY_1", "ACH_MASTER_100",
	"ACH_FEVER_1", "ACH_ARCADE_MEDAL_1", "ACH_ARCADE_GOLD_1", "ACH_ALL_8_MODES", "ACH_CIRCUIT_1",
	"ACH_CAPTAIN_MAX", "ACH_SCHOLAR_25", "ACH_SCHOLAR_100", "ACH_BOSS_MEM_3", "ACH_MERGE_GOLD"
]

var _font_reg: Font
var _font_bold: Font
var _tex_bg_splash: Texture2D
var _tex_bg_menu: Texture2D
var _tex_bg_hero_avengers: Texture2D
var _tex_logo_3d: Texture2D
var _tex_bg_game: Texture2D
var _chapter_bgs: Dictionary = {}
var _tex_icon: Texture2D
var _tile_icons: Dictionary = {}
var _event_textures: Dictionary = {}
var _tex_spark: Texture2D
var _tex_flow: Texture2D
var _tex_rest: Texture2D
var _event_banner: PanelContainer
var _event_banner_art: TextureRect
var _event_banner_title: Label
var _event_banner_desc: Label
var _event_banner_penalty: Label
var _event_banner_hint: Label
var _event_banner_token: int = 0

var level_manager: LevelManager = LevelManager.new()
var board_state: BoardState
var level_def: Dictionary = {}
var progress: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _current_screen: String = "splash"
var _current_mode: String = "campaign" # campaign | endless | daily
var _selected_chapter: int = 1
var _endless_wave: int = 1
var _last_warning_active: bool = false
var _skip_splash: bool = false

# Root layout
var _bg_rect: TextureRect
var _safe_margin: MarginContainer
var _screen_splash: Control
var _screen_welcome: Control
var _screen_menu: Control
var _screen_levels: Control
var _screen_game: Control
var _screen_arcade: Control

# Welcome onboarding widgets
var _btn_welcome_en: Button
var _btn_welcome_id: Button
var _lbl_welcome_title: Label
var _lbl_welcome_sub: Label
var _lbl_w_c1_t: Label
var _lbl_w_c1_b: Label
var _lbl_w_c2_t: Label
var _lbl_w_c2_b: Label
var _lbl_w_c3_t: Label
var _lbl_w_c3_b: Label
var _btn_welcome_start: Button

# Modal layer
var _modal_dim: ColorRect
var _modal_pause: PanelContainer
var _modal_win: PanelContainer
var _modal_lose: PanelContainer
var _modal_settings: PanelContainer
var _modal_howto: PanelContainer
var _modal_credits: PanelContainer
var _modal_almanac: PanelContainer
var _modal_quests: PanelContainer
var _modal_reset_confirm: PanelContainer
var _modal_fact: PanelContainer
var _lbl_fact_title: Label
var _fact_art: TextureRect
var _fact_cat: Label
var _fact_counter: Label
var _fact_body: Label
var _btn_fact_shuffle: Button
var _btn_fact_start: Button
var _current_fact: Dictionary = {}
var _tex_welcome_banner: Texture2D
var _modal_lab: PanelContainer
var _lbl_lab_title: Label
var _lbl_lab_coins: Label
var _lab_rows_vb: VBoxContainer
var _btn_lab_close: Button
var _btn_lab: Button
var _lbl_cycle_badge: Label
var _btn_menu_pass_pill: Button
var _hud_timer_pill: PanelContainer
var _lbl_hud_free_timer: Label
var _btn_set_pass: Button

# dr. Erta Pass & Cross-App Account modals
var _modal_pass: PanelContainer
var _lbl_pass_title: Label
var _lbl_pass_sub: Label
var _lbl_pass_status: Label
var _lbl_pass_perks: Label
var _btn_plan_monthly: Button
var _btn_plan_yearly: Button
var _btn_pass_subscribe: Button
var _btn_pass_restore: Button
var _btn_pass_account: Button
var _btn_pass_close: Button
var _lbl_pass_legal: Label
var _lbl_pass_msg: Label
var _selected_pass_plan: String = "yearly"

var _modal_account: PanelContainer
var _lbl_acc_title: Label
var _lbl_acc_sub: Label
var _lbl_acc_status: Label
var _inp_acc_email: LineEdit
var _inp_acc_pass: LineEdit
var _btn_acc_signin: Button
var _btn_acc_signup: Button
var _btn_acc_reset: Button
var _btn_acc_sync: Button
var _btn_acc_signout: Button
var _btn_acc_delete: Button
var _btn_acc_close: Button
var _lbl_acc_msg: Label

# Unified Arcade Host & Run Summary Modal widgets
var _active_arcade_mode: String = ""
var _active_arcade_node: Control = null
var _arcade_biome_idx: int = 1
var _arcade_manual_biome: bool = false
var _arcade_hud_panel: PanelContainer
var _lbl_arc_title: Label
var _btn_arc_biome: Button
var _arc_timer_pill: PanelContainer
var _lbl_arc_free_timer: Label
var _btn_arc_guide: Button
var _btn_arc_pause: Button
var _lbl_arc_score_title: Label
var _lbl_arc_score_val: Label
var _lbl_arc_best_val: Label
var _btn_arc_coins_lab: Button
var _lbl_arc_sub_status: Label
var _arc_progress_bar: ProgressBar
var _arcade_host: Control

var _modal_arcade_over: PanelContainer
var _lbl_arc_over_title: Label
var _lbl_arc_over_badge: Label
var _lbl_arc_over_score: Label
var _lbl_arc_over_best: Label
var _lbl_arc_over_wave: Label
var _lbl_arc_over_medal: Label
var _lbl_arc_over_reason: Label
var _lbl_arc_over_coins: Label
var _btn_arc_over_revive: Button
var _btn_arc_over_lab: Button
var _btn_arc_over_again: Button
var _btn_arc_over_menu: Button
var _lab_return_to_arcade_over: bool = false

var _modal_arcade_level_up: PanelContainer
var _lbl_arc_lvup_title: Label
var _lbl_arc_lvup_sub: Label
var _lbl_arc_lvup_score: Label
var _lbl_arc_lvup_coins: Label
var _lbl_arc_lvup_next_desc: Label
var _arc_lvup_fact_card: PanelContainer
var _lbl_arc_lvup_fact_title: Label
var _lbl_arc_lvup_fact_body: Label
var _btn_arc_lvup_next: Button
var _btn_arc_lvup_menu: Button
var _lvup_is_endless_chain: bool = false
var _lvup_dance_sprites: Array[TextureRect] = []
var _lvup_dance_time: float = 0.0

var _tex_storyworks_cover: Texture2D
var _btn_menu_storyworks_cover: Button
var _lbl_storyworks_title: Label
var _lbl_storyworks_sub: Label
var _lbl_storyworks_play: Label
var _storyworks_overlay: Control
var _ambient_biome: AmbientBiomeCanvas
var _global_vfx: VFXController
var _chain_captain_icon: TextureRect
var _btn_chain_captain_ult: Button
var _arc_captain_icon: TextureRect
var _btn_arc_captain_ult: Button
var _captain_cheer_timer: float = 0.0
var _chain_disp_score: float = 0.0
var _chain_target_score: int = 0
var _arc_disp_score: float = 0.0
var _arc_target_score: int = 0

# 1-Page Illustrated Pre-Game Tutorial Modal widgets
var _modal_mode_guide: PanelContainer
var _guide_ribbon: PanelContainer
var _lbl_guide_title: Label
var _guide_hero_icon: TextureRect
var _lbl_guide_goal: Label
var _lbl_guide_step1: Label
var _lbl_guide_step2: Label
var _lbl_guide_step3: Label
var _lbl_guide_tip: Label
var _lbl_guide_medals: Label
var _chk_guide_skip: CheckBox
var _btn_guide_start: Button
var _btn_guide_close: Button
var _guide_mode_key: String = ""
var _guide_launch_on_confirm: bool = false
var _btn_game_guide: Button
var _btn_game_jukebox: Button
var _btn_arc_jukebox: Button
var _lbl_set_jukebox_title: Label
var _lbl_set_jukebox_now: Label
var _btn_jb_prev: Button
var _btn_jb_mode: Button
var _btn_jb_next: Button
var _jukebox_toast_panel: PanelContainer
var _jukebox_toast_lbl: Label
var _jukebox_toast_tween: Tween = null

# Menu & Cinematic Intro widgets
var _intro_player: IntroCinematicPlayer
var _lbl_menu_rank: Label
var _lbl_menu_stars_chip: Label
var _lbl_menu_charms_chip: Label
var _btn_menu_intro: Button
var _btn_menu_welcome: Button
var _menu_logo_rect: TextureRect
var _menu_fx_canvas: Control
var _menu_hero_icon: TextureRect
var _menu_flank_left: TextureRect
var _menu_flank_right: TextureRect
var _menu_anim_time: float = 0.0
var _lbl_menu_title: Label
var _lbl_menu_sub: Label
var _lbl_menu_tagline: Label
var _lbl_menu_progress: Label
var _lbl_menu_worktag: Label
var _lbl_diff_title: Label
var _btn_diff_easy: Button
var _btn_diff_medium: Button
var _btn_diff_hard: Button
var _mode_grid_all: GridContainer
var _mode_card_labels: Dictionary = {}
var _mode_card_icons: Dictionary = {}
var _btn_play: Button
var _btn_mode_block: Button
var _btn_mode_swap: Button
var _btn_mode_shooter: Button
var _btn_mode_fit: Button
var _btn_mode_merge: Button
var _btn_mode_sort: Button
var _btn_mode_memory: Button
var _btn_levels: Button
var _btn_endless: Button
var _btn_daily: Button
var _btn_almanac: Button
var _btn_quests: Button
var _btn_howto: Button
var _btn_settings: Button
var _btn_credits: Button

# Level select widgets
var _lbl_levels_title: Label
var _lbl_levels_stars: Label
var _btn_levels_back: Button
var _chapter_buttons: Array[Button] = []
var _lbl_chapter_banner: Label
var _level_grid: GridContainer
var _level_buttons: Array[Button] = []

# Gameplay HUD & board widgets
var _hud_panel: PanelContainer
var _lbl_stage: Label
var _streak_pill: PanelContainer
var _lbl_streak: Label
var _fever_pill: PanelContainer
var _lbl_fever: Label
var _lbl_score_title: Label
var _lbl_score_val: Label
var _moves_pill: PanelContainer
var _lbl_moves_title: Label
var _lbl_moves_val: Label
var _btn_pause: Button
var _star_progress_bar: ProgressBar
var _lbl_star_icons: Label
var _last_live_stars: int = 0
var _lbl_pulse_label: Label
var _pulse_bar: ProgressBar
var _lbl_pulse_val: Label
var _shield_pill: PanelContainer
var _lbl_shield: Label
# _objectives_box uses FlowContainer so large-font chips wrap cleanly without clipping
var _objectives_box: HFlowContainer
var _boss_bar_panel: PanelContainer
var _lbl_boss_name: Label
var _boss_hp_bar: ProgressBar
var _tutorial_bar: PanelContainer
var _lbl_tutorial: Label
var _board_host: Control
var _board_renderer: BoardRenderer
var _touch_ctrl: TouchInputController
var _bottom_panel: PanelContainer
var _lbl_preview: Label
var _btn_game_retry: Button
var _btn_game_help: Button
var _lbl_energy_val: Label
var _energy_bar: ProgressBar
var _btn_abl_bomb: Button
var _btn_abl_spark: Button
var _btn_abl_flow: Button
var _btn_abl_rest: Button

# Modal widgets
var _lbl_pause_title: Label
var _btn_pause_resume: Button
var _btn_pause_retry: Button
var _btn_pause_settings: Button
var _btn_pause_menu: Button

var _lbl_win_title: Label
var _lbl_win_stars: Label
var _win_dance_box: HBoxContainer
var _win_dance_sprites: Array[TextureRect] = []
var _win_dance_time: float = 0.0
var _lbl_win_sub: Label
var _lbl_win_score: Label
var _lbl_win_bonus: Label
var _lbl_win_stats: Label
var _btn_win_next: Button
var _btn_win_retry: Button
var _btn_win_menu: Button

var _lbl_lose_title: Label
var _lbl_lose_reason: Label
var _btn_lose_second_wind: Button
var _btn_lose_retry: Button
var _btn_lose_levels: Button
var _btn_lose_menu: Button

var _lbl_set_title: Label
var _lbl_set_lang: Label
var _btn_lang_en: Button
var _btn_lang_id: Button
var _lbl_set_music: Label
var _slider_music: HSlider
var _chk_music_mute: CheckButton
var _lbl_set_sfx: Label
var _slider_sfx: HSlider
var _chk_sfx_mute: CheckButton
var _chk_reduce_motion: CheckButton
var _chk_screen_shake: CheckButton
var _chk_haptics: CheckButton
var _chk_large_text: CheckButton
var _chk_stage_facts: CheckButton
var _lbl_set_theme: Label
var _btn_theme_garden: Button
var _btn_theme_sunset: Button
var _btn_theme_starlight: Button
var _btn_set_reset: Button
var _btn_set_close: Button

var _lbl_howto_title: Label
var _lbl_howto_body: Label
var _btn_howto_close: Button

var _lbl_credits_title: Label
var _lbl_credits_body: Label
var _btn_credits_close: Button

var _lbl_almanac_title: Label
var _btn_alm_cards: Button
var _btn_alm_villains: Button
var _btn_alm_facts: Button
var _btn_alm_badges: Button
var _alm_list_box: VBoxContainer
var _btn_alm_close: Button
var _almanac_tab: String = "cards"
var _almanac_fact_filter: String = "all"

var _lbl_quests_title: Label
var _lbl_quests_charms: Label
var _quests_list_box: VBoxContainer
var _btn_quests_close: Button

var _lbl_reset_msg: Label
var _btn_reset_confirm: Button
var _btn_reset_cancel: Button
var _settings_return_to_pause: bool = false
var _skip_next_fact_popup: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	BoardState.set_difficulty_grid(str(SaveManager.get_setting("difficulty", "medium")))
	_load_resources()
	_build_ui()
	LocalizationManager.language_changed.connect(_on_language_changed)
	AudioManager.jukebox_changed.connect(_on_audio_jukebox_changed)
	if has_node("/root/SubscriptionManager"):
		var sm := get_node("/root/SubscriptionManager")
		sm.entitlement_changed.connect(func(_active: bool): _refresh_pass_ui())
		sm.free_time_updated.connect(func(_rem: int): _refresh_pass_ui())
		sm.auth_state_changed.connect(func(_signed: bool, _em: String): _refresh_pass_ui())
		sm.prices_updated.connect(func(): _refresh_pass_ui())
		sm.billing_message.connect(_on_billing_message)
	get_viewport().size_changed.connect(_update_safe_area)
	_selected_chapter = clampi(1 + (SaveManager.get_unlocked_level() - 1) / 10, 1, 10)
	_update_safe_area()
	_refresh_texts()

	if _skip_splash or DisplayServer.get_name() == "headless":
		show_screen("menu")
	elif BootSplash.has_played_boot_video:
		if not bool(SaveManager.get_setting("welcome_seen", false)):
			show_screen("welcome")
		else:
			show_screen("menu")
	else:
		play_intro_cinematic()


func play_intro_cinematic() -> void:
	show_screen("splash")
	if is_instance_valid(_intro_player):
		_intro_player.play_intro()


func play_storyworks_cover_video() -> void:
	if not is_instance_valid(_storyworks_overlay):
		return
	AudioManager.stop_music()
	_storyworks_overlay.call("start_playback")


func _load_resources() -> void:
	_font_reg = load("res://assets/fonts/Inter-Regular.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-Regular.ttf") else ThemeDB.fallback_font
	_font_bold = load("res://assets/fonts/Inter-SemiBold.ttf") if ResourceLoader.exists("res://assets/fonts/Inter-SemiBold.ttf") else ThemeDB.fallback_font
	_tex_bg_splash = _safe_tex(BG_SPLASH_PATH)
	_tex_bg_menu = _safe_tex(BG_MENU_PATH)
	_tex_bg_hero_avengers = _safe_tex(BG_HERO_AVENGERS_PATH)
	_tex_logo_3d = _safe_tex("res://assets/ui/logo_nadiloopa_3d.png")
	_tex_welcome_banner = _safe_tex("res://assets/ui/banner_welcome_heroes.png")
	_tex_storyworks_cover = _safe_tex("res://assets/intro/storyworks_cover_9x16.jpg")
	_tex_bg_game = _safe_tex(BG_GAME_PATH)
	for ch_i in range(1, 11):
		var ch_path := "res://assets/backgrounds/chapters/bg_ch%02d.jpg" % ch_i
		var ch_tex := _safe_tex(ch_path)
		if ch_tex != null:
			_chapter_bgs[ch_i] = ch_tex
	_tex_icon = _safe_tex("res://assets/icons/icon_1024.png")
	_tex_spark = _safe_tex("res://assets/sprites/tiles/icon_ability_spark.png")
	_tex_flow = _safe_tex("res://assets/sprites/tiles/icon_ability_flow.png")
	_tex_rest = _safe_tex("res://assets/sprites/tiles/icon_ability_rest.png")
	for k in BoardRenderer.TILE_TEXTURE_PATHS.keys():
		_tile_icons[k] = _safe_tex(BoardRenderer.TILE_TEXTURE_PATHS[k])
	for eid in EventSystem.EVENT_CATALOG.keys():
		var spath := str(EventSystem.EVENT_CATALOG[eid].get("sprite", ""))
		if spath != "":
			_event_textures[eid] = _safe_tex(spath)


func _get_chapter_bg(ch_num: int) -> Texture2D:
	var c := clampi(ch_num, 1, 10)
	if _chapter_bgs.has(c) and _chapter_bgs[c] != null:
		return _chapter_bgs[c]
	return _tex_bg_game


func _safe_tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


func _make_box(bg: Color, radius: int = 20, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_h: int = 16, pad_v: int = 12, shadow_px: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border_col
		sb.set_border_width_all(border_w)
	if shadow_px > 0:
		sb.shadow_size = shadow_px
		sb.shadow_color = Color(0.02, 0.12, 0.11, 0.24)
		sb.shadow_offset = Vector2(0, maxf(3.0, float(shadow_px) * 0.42))
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_3d_btn_box(bg: Color, radius: int, lip_px: int, pad_h: int, pad_v: int, pressed: bool = false, shadow_px: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = bg.darkened(0.32)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2 if pressed else lip_px
	if shadow_px > 0 and not pressed:
		sb.shadow_size = shadow_px
		sb.shadow_color = Color(0.02, 0.12, 0.10, 0.28)
		sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v + (lip_px - 2 if pressed else 0)
	sb.content_margin_bottom = maxi(4, pad_v - (2 if pressed else 0))
	return sb


func _attach_button_juice(btn: Button) -> void:
	if btn.has_meta("juice_wired"):
		return
	btn.set_meta("juice_wired", true)
	btn.button_down.connect(func():
		if DisplayServer.get_name() == "headless" or GameManager.is_reduce_motion():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.96, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func():
		if DisplayServer.get_name() == "headless" or GameManager.is_reduce_motion():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


func _is_large_text_enabled() -> bool:
	return bool(SaveManager.get_setting("large_text", true))


func _scale_font_px(base_px: int) -> int:
	if not _is_large_text_enabled():
		return base_px
	if base_px >= 50:
		return base_px + 2
	return base_px + 3


func _apply_text_scale_recursive(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if ctrl.has_meta("base_font_px"):
			var bpx := int(ctrl.get_meta("base_font_px"))
			ctrl.add_theme_font_size_override("font_size", _scale_font_px(bpx))
	for ch in node.get_children():
		_apply_text_scale_recursive(ch)


func _style_button(btn: Button, bg: Color, hover_bg: Color, text_col: Color = Color.WHITE, font_px: int = 30, radius: int = 20, pad_h: int = 16, pad_v: int = 12) -> void:
	btn.set_meta("base_font_px", font_px)
	var eff_px := _scale_font_px(font_px)
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", eff_px)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.14, 0.24, 0.24))
	var light_fg := text_col.get_luminance() > 0.55
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.11, 0.10, 0.78) if light_fg else Color(1, 1, 1, 0.0))
	btn.add_theme_constant_override("outline_size", 5 if light_fg else 0)
	var lip := 7 if eff_px >= 28 else 5
	btn.add_theme_stylebox_override("normal", _make_3d_btn_box(bg, radius, lip, pad_h, pad_v, false, 9))
	btn.add_theme_stylebox_override("hover", _make_3d_btn_box(hover_bg, radius, lip, pad_h, pad_v, false, 11))
	btn.add_theme_stylebox_override("pressed", _make_3d_btn_box(bg.darkened(0.10), radius, lip, pad_h, pad_v, true, 0))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.80, 0.85, 0.83, 0.84), radius, Color(0.55, 0.64, 0.62, 0.40), 2, pad_h, pad_v, 0))
	_attach_button_juice(btn)


func _make_ribbon_header(title_lbl: Label, bg_col: Color, border_col: Color) -> PanelContainer:
	var rib := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(22)
	sb.shadow_size = 10
	sb.shadow_color = Color(0.02, 0.10, 0.10, 0.28)
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	rib.add_theme_stylebox_override("panel", sb)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.12, 0.11, 0.82))
	title_lbl.add_theme_constant_override("outline_size", 6)
	rib.add_child(title_lbl)
	return rib


func _style_check_button(chk: CheckButton, font_px: int = 28) -> void:
	chk.set_meta("base_font_px", font_px)
	var dark_teal := Color(0.06, 0.24, 0.23)
	chk.add_theme_font_override("font", _font_bold)
	chk.add_theme_font_size_override("font_size", _scale_font_px(font_px))
	chk.add_theme_color_override("font_color", dark_teal)
	chk.add_theme_color_override("font_pressed_color", dark_teal)
	chk.add_theme_color_override("font_hover_color", dark_teal)
	chk.add_theme_color_override("font_hover_pressed_color", dark_teal)
	chk.add_theme_color_override("font_focus_color", dark_teal)


func _make_label(text: String, font_px: int, col: Color, bold: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.set_meta("base_font_px", font_px)
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font_bold if bold else _font_reg)
	lbl.add_theme_font_size_override("font_size", _scale_font_px(font_px))
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _build_ui() -> void:
	_bg_rect = TextureRect.new()
	_bg_rect.name = "Background"
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	_ambient_biome = AmbientBiomeCanvas.new()
	_ambient_biome.name = "AmbientBiomeCanvas"
	_ambient_biome.visible = false
	add_child(_ambient_biome)

	_safe_margin = MarginContainer.new()
	_safe_margin.name = "SafeArea"
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)

	var screen_holder := Control.new()
	screen_holder.name = "ScreenHolder"
	screen_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.add_child(screen_holder)

	_build_welcome_screen(screen_holder)
	_build_menu_screen(screen_holder)
	_build_levels_screen(screen_holder)
	_build_game_screen(screen_holder)
	_build_arcade_screen(screen_holder)
	_build_splash_screen(self)
	_build_modals()

	var sw_script: GDScript = load("res://scripts/ui/boot_splash.gd")
	if sw_script != null:
		_storyworks_overlay = sw_script.new()
		_storyworks_overlay.name = "StoryworksCoverVideoOverlay"
		_storyworks_overlay.set("is_overlay_mode", true)
		_storyworks_overlay.visible = false
		_storyworks_overlay.z_index = 90
		_storyworks_overlay.connect("finished_playback", func():
			if _current_screen == "menu":
				AudioManager.play_context_music("menu")
		)
		add_child(_storyworks_overlay)

	_global_vfx = VFXController.new()
	_global_vfx.name = "GlobalVFXOverlay"
	_global_vfx.z_index = 105
	_global_vfx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_global_vfx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_global_vfx)

	_jukebox_toast_panel = PanelContainer.new()
	_jukebox_toast_panel.name = "JukeboxToastPill"
	_jukebox_toast_panel.visible = false
	_jukebox_toast_panel.z_index = 108
	_jukebox_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jukebox_toast_panel.anchor_left = 0.08
	_jukebox_toast_panel.anchor_right = 0.92
	_jukebox_toast_panel.anchor_top = 0.0
	_jukebox_toast_panel.anchor_bottom = 0.0
	_jukebox_toast_panel.offset_top = 152
	_jukebox_toast_panel.offset_bottom = 224
	_jukebox_toast_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.24, 0.95), 24, Color(0.98, 0.82, 0.34, 0.92), 3, 20, 12, 12))
	add_child(_jukebox_toast_panel)
	_jukebox_toast_lbl = _make_label("", 27, Color(1.0, 0.96, 0.78), true, HORIZONTAL_ALIGNMENT_CENTER)
	_jukebox_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jukebox_toast_lbl.clip_text = true
	_jukebox_toast_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_jukebox_toast_panel.add_child(_jukebox_toast_lbl)


func _build_splash_screen(parent: Control) -> void:
	_screen_splash = Control.new()
	_screen_splash.name = "SplashScreen"
	_screen_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_screen_splash)

	_intro_player = IntroCinematicPlayer.new()
	_intro_player.name = "IntroCinematicPlayer"
	_intro_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_player.intro_finished.connect(func(_skipped: bool):
		if _current_screen == "splash":
			if not bool(SaveManager.get_setting("welcome_seen", false)):
				show_screen("welcome")
			else:
				show_screen("menu")
	)
	_screen_splash.add_child(_intro_player)


func _make_welcome_story_card(icon_key: String, border_col: Color, bg_col: Color) -> Array:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(bg_col, 26, border_col, 3, 22, 18, 10))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	card.add_child(hb)

	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(104, 104)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = _tile_icons.get(icon_key, _tex_icon)
	hb.add_child(ic)

	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.add_theme_constant_override("separation", 6)
	hb.add_child(tvb)

	var t_lbl := _make_label("", 36, Color(0.05, 0.28, 0.26), true)
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(t_lbl)

	var b_lbl := _make_label("", 31, Color(0.14, 0.28, 0.28), false)
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(b_lbl)

	return [card, t_lbl, b_lbl]


func _build_welcome_screen(parent: Control) -> void:
	_screen_welcome = Control.new()
	_screen_welcome.name = "WelcomeScreen"
	_screen_welcome.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_welcome.visible = false
	parent.add_child(_screen_welcome)

	var outer_vb := VBoxContainer.new()
	outer_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_vb.add_theme_constant_override("separation", 18)
	_screen_welcome.add_child(outer_vb)

	# Quick EN / ID toggle right at top of Welcome Screen
	var lang_hb := HBoxContainer.new()
	lang_hb.alignment = BoxContainer.ALIGNMENT_END
	lang_hb.add_theme_constant_override("separation", 12)
	outer_vb.add_child(lang_hb)

	_btn_welcome_en = Button.new()
	_btn_welcome_en.custom_minimum_size = Vector2(180, 74)
	_btn_welcome_en.text = "English"
	_btn_welcome_en.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		LocalizationManager.set_language("en")
	)
	lang_hb.add_child(_btn_welcome_en)

	_btn_welcome_id = Button.new()
	_btn_welcome_id.custom_minimum_size = Vector2(200, 74)
	_btn_welcome_id.text = "Indonesia"
	_btn_welcome_id.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		LocalizationManager.set_language("id")
	)
	lang_hb.add_child(_btn_welcome_id)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vb.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(990, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.985, 0.955, 0.96), 36, Color(0.94, 0.78, 0.42, 0.88), 5, 32, 28, 22))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	card.add_child(vb)

	if _tex_logo_3d != null:
		var w_logo := TextureRect.new()
		w_logo.custom_minimum_size = Vector2(0, 155)
		w_logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		w_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		w_logo.texture = _tex_logo_3d
		vb.add_child(w_logo)

	# Wide 7-Organ Superhero Lineup Banner (all 7 consistent 3D organs side-by-side, zero cropping)
	var poster_frame := PanelContainer.new()
	poster_frame.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.14, 0.18, 0.96), 24, Color(0.98, 0.82, 0.34, 0.96), 4, 6, 6, 12))
	vb.add_child(poster_frame)

	var poster_rect := TextureRect.new()
	poster_rect.custom_minimum_size = Vector2(0, 420)
	poster_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poster_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster_rect.texture = _tex_welcome_banner if _tex_welcome_banner != null else (_tex_bg_hero_avengers if _tex_bg_hero_avengers != null else _tex_bg_menu)
	poster_frame.add_child(poster_rect)

	_lbl_welcome_title = _make_label("WELCOME TO NADILOOPA!", 44, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_welcome_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_make_ribbon_header(_lbl_welcome_title, Color(0.08, 0.56, 0.46), Color(0.05, 0.36, 0.30)))

	_lbl_welcome_sub = _make_label("", 33, Color(0.08, 0.38, 0.34), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_welcome_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_welcome_sub)

	# 3 Visual Story Cards explaining What the Game Is, Goal, and Winning Secrets
	var c1 := _make_welcome_story_card("heart_happy", Color(0.14, 0.64, 0.48, 0.65), Color(0.91, 0.98, 0.94))
	vb.add_child(c1[0])
	_lbl_w_c1_t = c1[1]
	_lbl_w_c1_b = c1[2]

	var c2 := _make_welcome_story_card("care", Color(0.90, 0.64, 0.16, 0.65), Color(0.99, 0.96, 0.88))
	vb.add_child(c2[0])
	_lbl_w_c2_t = c2[1]
	_lbl_w_c2_b = c2[2]

	var c3 := _make_welcome_story_card("overload", Color(0.84, 0.34, 0.24, 0.65), Color(0.99, 0.92, 0.90))
	vb.add_child(c3[0])
	_lbl_w_c3_t = c3[1]
	_lbl_w_c3_b = c3[2]

	_btn_welcome_start = Button.new()
	_btn_welcome_start.custom_minimum_size = Vector2(0, 120)
	_style_button(_btn_welcome_start, Color(0.08, 0.68, 0.48), Color(0.12, 0.78, 0.56), Color.WHITE, 42, 26)
	_btn_welcome_start.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		GameManager.trigger_haptic(18)
		SaveManager.set_setting("welcome_seen", true)
		show_screen("menu")
	)
	vb.add_child(_btn_welcome_start)


func _make_numbered_mode_btn(mode_key: String, num_idx: int, icon_tex: Texture2D, bg: Color, hover_bg: Color) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 114)
	_style_button(b, bg, hover_bg, Color.WHITE, 33, 22, 10, 6)

	# Top specular 3D candy-glass highlight strip
	var gloss := Panel.new()
	gloss.anchor_left = 0.0
	gloss.anchor_right = 1.0
	gloss.offset_left = 8
	gloss.offset_right = -8
	gloss.offset_top = 4
	gloss.offset_bottom = 28
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(1.0, 1.0, 1.0, 0.18)
	gsb.set_corner_radius_all(14)
	gloss.add_theme_stylebox_override("panel", gsb)
	b.add_child(gloss)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 12
	hb.offset_right = -10
	hb.offset_top = 6
	hb.offset_bottom = -10
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)

	var left_holder := Control.new()
	left_holder.custom_minimum_size = Vector2(88, 90)
	left_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(left_holder)

	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(84, 84)
	ic.size = Vector2(84, 84)
	ic.position = Vector2(5, 5)
	ic.pivot_offset = Vector2(42, 42)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = icon_tex
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_holder.add_child(ic)

	var num_pill := PanelContainer.new()
	num_pill.position = Vector2(-3, -3)
	num_pill.custom_minimum_size = Vector2(36, 36)
	num_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_pill.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.13, 0.20, 0.98), 18, Color(1.0, 0.88, 0.34, 1.0), 3, 6, 1))
	left_holder.add_child(num_pill)
	var num_lbl := _make_label(str(num_idx), 25, Color(1.0, 0.95, 0.56), true, HORIZONTAL_ALIGNMENT_CENTER)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_pill.add_child(num_lbl)

	var txt_vb := VBoxContainer.new()
	txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	txt_vb.add_theme_constant_override("separation", 1)
	txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(txt_vb)

	var lbl_t := _make_label("", 34, Color.WHITE, true, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_t.clip_text = true
	lbl_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_t.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.12, 0.90))
	lbl_t.add_theme_constant_override("outline_size", 6)
	txt_vb.add_child(lbl_t)

	var lbl_s := _make_label("", 26, Color(1.0, 0.96, 0.78), true, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_s.clip_text = true
	lbl_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_s.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.12, 0.84))
	lbl_s.add_theme_constant_override("outline_size", 4)
	txt_vb.add_child(lbl_s)

	var feat_pill := PanelContainer.new()
	feat_pill.visible = false
	feat_pill.anchor_left = 1.0
	feat_pill.anchor_right = 1.0
	feat_pill.offset_left = -124
	feat_pill.offset_right = -6
	feat_pill.offset_top = 4
	feat_pill.offset_bottom = 34
	feat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feat_pill.add_theme_stylebox_override("panel", _make_box(Color(0.96, 0.36, 0.08, 0.98), 14, Color(1.0, 0.92, 0.44, 1.0), 2, 8, 2))
	var feat_lbl := _make_label("🔥 1.5×", 20, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	feat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feat_pill.add_child(feat_lbl)
	b.add_child(feat_pill)

	_mode_card_labels[mode_key] = {"title": lbl_t, "sub": lbl_s, "feat_pill": feat_pill, "feat_lbl": feat_lbl}
	_mode_card_icons[mode_key] = ic
	return b


func _draw_menu_living_sparkles() -> void:
	if not is_instance_valid(_menu_fx_canvas):
		return
	var vp := _menu_fx_canvas.size
	if vp.x <= 10.0 or vp.y <= 10.0:
		return
	var t := _menu_anim_time
	var reduce := GameManager.is_reduce_motion()
	for i in range(22):
		var fi := float(i)
		var nx := fmod(fi * 0.173 + 0.06, 0.92) + 0.04
		var base_ny := fmod(fi * 0.241 + 0.12, 0.56) + 0.10
		var drift_x := 0.0 if reduce else sin(t * 1.6 + fi * 0.9) * 18.0
		var drift_y := 0.0 if reduce else fposmod(base_ny - t * (0.022 + float(i % 4) * 0.008), 0.54) + 0.10
		var py := (base_ny if reduce else drift_y) * vp.y
		var px := nx * vp.x + drift_x
		var pulse := 0.75 if reduce else (0.55 + 0.45 * absf(sin(t * 3.1 + fi * 1.1)))
		var rad := (4.0 + float(i % 3) * 2.4) * pulse
		_menu_fx_canvas.draw_circle(Vector2(px, py), rad * 2.2, Color(0.20, 0.98, 0.72, 0.18 * pulse))
		_menu_fx_canvas.draw_circle(Vector2(px, py), rad, Color(1.0, 0.95, 0.58, 0.82 * pulse))


func _build_menu_screen(parent: Control) -> void:
	_screen_menu = Control.new()
	_screen_menu.name = "MenuScreen"
	_screen_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_screen_menu)

	# Living 60 FPS Firefly Sparkle Layer across the 7 Hero Organs Showcase
	_menu_fx_canvas = Control.new()
	_menu_fx_canvas.name = "MenuSparkleCanvas"
	_menu_fx_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_fx_canvas.draw.connect(_draw_menu_living_sparkles)
	_screen_menu.add_child(_menu_fx_canvas)

	var outer_vb := VBoxContainer.new()
	outer_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_vb.add_theme_constant_override("separation", 6)
	_screen_menu.add_child(outer_vb)

	# Sleek 1-Row Royal Glass Top Status Bar (Rank • Stars • Charms • 🎬 Intro • ? Info)
	var top_bar := HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 8)
	outer_vb.add_child(top_bar)

	var rank_pill := PanelContainer.new()
	rank_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_pill.add_theme_stylebox_override("panel", _make_box(Color(0.04, 0.24, 0.26, 0.94), 20, Color(0.98, 0.84, 0.42, 0.92), 3, 12, 8, 6))
	top_bar.add_child(rank_pill)
	_lbl_menu_rank = _make_label("Rank 1 • Seedling", 28, Color(1.0, 0.97, 0.82), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_menu_rank.clip_text = true
	rank_pill.add_child(_lbl_menu_rank)

	var star_pill := PanelContainer.new()
	star_pill.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.96, 0.86, 0.96), 20, Color(0.92, 0.66, 0.12, 0.92), 3, 12, 8, 6))
	top_bar.add_child(star_pill)
	_lbl_menu_stars_chip = _make_label("★ 0/300", 28, Color(0.60, 0.34, 0.02), true, HORIZONTAL_ALIGNMENT_CENTER)
	star_pill.add_child(_lbl_menu_stars_chip)

	var charm_pill := PanelContainer.new()
	charm_pill.add_theme_stylebox_override("panel", _make_box(Color(0.95, 0.91, 1.0, 0.96), 20, Color(0.56, 0.34, 0.88, 0.90), 3, 12, 8, 6))
	top_bar.add_child(charm_pill)
	_lbl_menu_charms_chip = _make_label("✦ 2", 28, Color(0.32, 0.12, 0.64), true, HORIZONTAL_ALIGNMENT_CENTER)
	charm_pill.add_child(_lbl_menu_charms_chip)

	_btn_menu_intro = Button.new()
	_btn_menu_intro.custom_minimum_size = Vector2(150, 60)
	_style_button(_btn_menu_intro, Color(0.76, 0.18, 0.36), Color(0.88, 0.24, 0.44), Color.WHITE, 28, 18, 10, 5)
	_btn_menu_intro.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		play_intro_cinematic()
	)
	top_bar.add_child(_btn_menu_intro)

	_btn_menu_welcome = Button.new()
	_btn_menu_welcome.custom_minimum_size = Vector2(126, 60)
	_style_button(_btn_menu_welcome, Color(0.12, 0.50, 0.70), Color(0.18, 0.60, 0.80), Color.WHITE, 28, 18, 10, 5)
	_btn_menu_welcome.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		show_screen("welcome")
	)
	top_bar.add_child(_btn_menu_welcome)

	# Monumental Breathing 980px-Wide 3D NADILOOPA Title Emblem (Unobstructed Sky!)
	var hero_vb := VBoxContainer.new()
	hero_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_vb.add_theme_constant_override("separation", 4)
	outer_vb.add_child(hero_vb)

	if _tex_logo_3d != null:
		_menu_logo_rect = TextureRect.new()
		_menu_logo_rect.custom_minimum_size = Vector2(980, 264)
		_menu_logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_menu_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_menu_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_menu_logo_rect.texture = _tex_logo_3d
		hero_vb.add_child(_menu_logo_rect)

	_lbl_menu_title = _make_label("NADILOOPA", 94, Color(0.04, 0.26, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_menu_title.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.80, 0.98))
	_lbl_menu_title.add_theme_constant_override("outline_size", 14)
	_lbl_menu_title.visible = (_tex_logo_3d == null)
	hero_vb.add_child(_lbl_menu_title)

	# Keep legacy subtitle/progress labels instantiated (hidden) for test/refresh compatibility
	_lbl_menu_sub = _make_label("Pulse Puzzle Sanctuary", 28, Color(1.0, 0.94, 0.64), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_menu_sub.visible = false
	hero_vb.add_child(_lbl_menu_sub)
	_lbl_menu_progress = _make_label("", 26, Color(0.96, 1.0, 0.98), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_menu_progress.visible = false
	hero_vb.add_child(_lbl_menu_progress)
	_lbl_menu_tagline = _make_label("", 24, Color(0.9, 0.98, 0.95), false, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_menu_tagline.visible = false
	hero_vb.add_child(_lbl_menu_tagline)

	var pass_center := CenterContainer.new()
	hero_vb.add_child(pass_center)
	_btn_menu_pass_pill = Button.new()
	_btn_menu_pass_pill.custom_minimum_size = Vector2(680, 52)
	_style_button(_btn_menu_pass_pill, Color(0.12, 0.10, 0.32, 0.92), Color(0.20, 0.16, 0.46, 0.96), Color(1.0, 0.94, 0.58), 26, 22, 18, 4)
	_btn_menu_pass_pill.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_pass_modal()
	)
	pass_center.add_child(_btn_menu_pass_pill)

	# Official dr. Erta STORYWORKS Front Cover & Opening Video Showcase Card!
	var sw_center := CenterContainer.new()
	hero_vb.add_child(sw_center)
	_btn_menu_storyworks_cover = Button.new()
	_btn_menu_storyworks_cover.name = "BtnStoryworksCover"
	_btn_menu_storyworks_cover.custom_minimum_size = Vector2(820, 108)
	_style_button(_btn_menu_storyworks_cover, Color(0.03, 0.08, 0.18, 0.94), Color(0.06, 0.14, 0.28, 0.98), Color.WHITE, 26, 24, 14, 6)
	_btn_menu_storyworks_cover.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		play_storyworks_cover_video()
	)
	sw_center.add_child(_btn_menu_storyworks_cover)

	var sw_hb := HBoxContainer.new()
	sw_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sw_hb.offset_left = 14
	sw_hb.offset_right = -14
	sw_hb.offset_top = 6
	sw_hb.offset_bottom = -8
	sw_hb.add_theme_constant_override("separation", 14)
	sw_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_menu_storyworks_cover.add_child(sw_hb)

	var sw_cover_frame := PanelContainer.new()
	sw_cover_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw_cover_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_cover_frame.add_theme_stylebox_override("panel", _make_box(Color(0.01, 0.03, 0.08, 1.0), 12, Color(1.0, 0.86, 0.36, 0.98), 2, 2, 2))
	sw_hb.add_child(sw_cover_frame)

	var sw_thumb := TextureRect.new()
	sw_thumb.custom_minimum_size = Vector2(62, 88)
	sw_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sw_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sw_thumb.texture = _tex_storyworks_cover if _tex_storyworks_cover != null else _tex_icon
	sw_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_cover_frame.add_child(sw_thumb)

	var sw_txt_vb := VBoxContainer.new()
	sw_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sw_txt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw_txt_vb.add_theme_constant_override("separation", 2)
	sw_txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_hb.add_child(sw_txt_vb)

	_lbl_storyworks_title = _make_label("✨ dr. Erta STORYWORKS", 29, Color(1.0, 0.90, 0.44), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_storyworks_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_txt_vb.add_child(_lbl_storyworks_title)

	_lbl_storyworks_sub = _make_label("Stories to Read. Worlds to Play.", 22, Color(0.88, 0.95, 1.0), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_storyworks_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_txt_vb.add_child(_lbl_storyworks_sub)

	var sw_play_pill := PanelContainer.new()
	sw_play_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw_play_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_play_pill.add_theme_stylebox_override("panel", _make_box(Color(0.86, 0.56, 0.08, 0.98), 16, Color(1.0, 0.92, 0.48, 0.98), 2, 14, 8))
	sw_hb.add_child(sw_play_pill)

	_lbl_storyworks_play = _make_label("▶ Cover & Video", 24, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_storyworks_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw_play_pill.add_child(_lbl_storyworks_play)

	# Wide-Open Hero Organ vs. Villains Showcase Window!
	var hero_spacer_bot := Control.new()
	hero_spacer_bot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_spacer_bot.size_flags_stretch_ratio = 1.0
	hero_spacer_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vb.add_child(hero_spacer_bot)

	# Single Unified Royal Emerald-Gold Sanctuary Console (8 Games + Iconic Navigation Bar!)
	var console_card := PanelContainer.new()
	console_card.add_theme_stylebox_override("panel", _make_box(Color(0.04, 0.17, 0.21, 0.95), 30, Color(0.98, 0.84, 0.38, 0.96), 4, 18, 14, 18))
	outer_vb.add_child(console_card)

	var act_vb := VBoxContainer.new()
	act_vb.add_theme_constant_override("separation", 9)
	console_card.add_child(act_vb)

	var diff_hb := HBoxContainer.new()
	diff_hb.add_theme_constant_override("separation", 8)
	act_vb.add_child(diff_hb)

	_lbl_diff_title = _make_label("🎮 Pilih Gim Anda (1–8):", 33, Color(1.0, 0.94, 0.54), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_diff_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_diff_title.add_theme_color_override("font_outline_color", Color(0.01, 0.07, 0.09, 0.92))
	_lbl_diff_title.add_theme_constant_override("outline_size", 6)
	diff_hb.add_child(_lbl_diff_title)

	_btn_diff_easy = Button.new()
	_btn_diff_easy.custom_minimum_size = Vector2(104, 52)
	_btn_diff_easy.pressed.connect(func(): _set_difficulty("easy"))
	diff_hb.add_child(_btn_diff_easy)

	_btn_diff_medium = Button.new()
	_btn_diff_medium.custom_minimum_size = Vector2(104, 52)
	_btn_diff_medium.pressed.connect(func(): _set_difficulty("medium"))
	diff_hb.add_child(_btn_diff_medium)

	_btn_diff_hard = Button.new()
	_btn_diff_hard.custom_minimum_size = Vector2(108, 52)
	_btn_diff_hard.pressed.connect(func(): _set_difficulty("hard"))
	diff_hb.add_child(_btn_diff_hard)

	# 2x4 Grid Displaying ALL 8 Numbered Games Together (8 Unique Icons & 8 Distinct Jewel Colors!)
	_mode_grid_all = GridContainer.new()
	_mode_grid_all.columns = 2
	_mode_grid_all.add_theme_constant_override("h_separation", 12)
	_mode_grid_all.add_theme_constant_override("v_separation", 9)
	act_vb.add_child(_mode_grid_all)

	_mode_card_labels.clear()
	_mode_card_icons.clear()

	_btn_play = _make_numbered_mode_btn("chain", 1, _tile_icons.get("heart_happy", _tex_icon), Color(0.07, 0.66, 0.44), Color(0.11, 0.76, 0.52))
	_btn_play.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("chain")
	)
	_mode_grid_all.add_child(_btn_play)

	_btn_mode_block = _make_numbered_mode_btn("block", 2, _tile_icons.get("care", _tex_icon), Color(0.14, 0.48, 0.82), Color(0.20, 0.58, 0.90))
	_btn_mode_block.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("block")
	)
	_mode_grid_all.add_child(_btn_mode_block)

	_btn_mode_swap = _make_numbered_mode_btn("swap", 3, _tile_icons.get("stomach_happy", _tex_icon), Color(0.80, 0.22, 0.50), Color(0.90, 0.30, 0.58))
	_btn_mode_swap.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("swap")
	)
	_mode_grid_all.add_child(_btn_mode_swap)

	_btn_mode_shooter = _make_numbered_mode_btn("shooter", 4, _tile_icons.get("lungs_happy", _tex_icon), Color(0.88, 0.42, 0.12), Color(0.96, 0.50, 0.18))
	_btn_mode_shooter.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("shooter")
	)
	_mode_grid_all.add_child(_btn_mode_shooter)

	_btn_mode_fit = _make_numbered_mode_btn("fit", 5, _tile_icons.get("muscle_happy", _tex_icon), Color(0.08, 0.58, 0.62), Color(0.14, 0.68, 0.72))
	_btn_mode_fit.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("fit")
	)
	_mode_grid_all.add_child(_btn_mode_fit)

	_btn_mode_merge = _make_numbered_mode_btn("merge", 6, _tile_icons.get("liver_happy", _tex_icon), Color(0.76, 0.56, 0.08), Color(0.86, 0.64, 0.14))
	_btn_mode_merge.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("merge")
	)
	_mode_grid_all.add_child(_btn_mode_merge)

	_btn_mode_sort = _make_numbered_mode_btn("sort", 7, _tile_icons.get("kidneys_happy", _tex_icon), Color(0.24, 0.34, 0.78), Color(0.32, 0.44, 0.88))
	_btn_mode_sort.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("sort")
	)
	_mode_grid_all.add_child(_btn_mode_sort)

	_btn_mode_memory = _make_numbered_mode_btn("memory", 8, _tile_icons.get("brain_happy", _tex_icon), Color(0.58, 0.24, 0.78), Color(0.68, 0.34, 0.88))
	_btn_mode_memory.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		request_start_game_mode("memory")
	)
	_mode_grid_all.add_child(_btn_mode_memory)

	# Subtle Golden Divider Inside Unified Console
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color(1.0, 0.86, 0.38, 0.34)
	act_vb.add_child(div)

	# Iconic Super-XL Navigation Rows
	var row_mid := HBoxContainer.new()
	row_mid.add_theme_constant_override("separation", 10)
	act_vb.add_child(row_mid)

	_btn_levels = Button.new()
	_btn_levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_levels.custom_minimum_size = Vector2(0, 70)
	_btn_levels.clip_text = true
	_style_button(_btn_levels, Color(0.12, 0.52, 0.72), Color(0.18, 0.62, 0.82), Color.WHITE, 30, 18, 10, 5)
	_btn_levels.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		show_screen("levels")
	)
	row_mid.add_child(_btn_levels)

	_btn_lab = Button.new()
	_btn_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lab.custom_minimum_size = Vector2(0, 70)
	_btn_lab.clip_text = true
	_style_button(_btn_lab, Color(0.56, 0.24, 0.78), Color(0.66, 0.34, 0.88), Color.WHITE, 30, 18, 10, 5)
	_btn_lab.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_lab_return_to_arcade_over = false
		_refresh_organ_lab_ui()
		_open_modal(_modal_lab)
	)
	row_mid.add_child(_btn_lab)

	_btn_quests = Button.new()
	_btn_quests.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_quests.custom_minimum_size = Vector2(0, 70)
	_btn_quests.clip_text = true
	_style_button(_btn_quests, Color(0.90, 0.56, 0.12), Color(0.98, 0.66, 0.20), Color.WHITE, 30, 18, 10, 5)
	_btn_quests.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_refresh_quests_ui()
		_open_modal(_modal_quests)
	)
	row_mid.add_child(_btn_quests)

	var row_bot := HBoxContainer.new()
	row_bot.add_theme_constant_override("separation", 10)
	act_vb.add_child(row_bot)

	_btn_almanac = Button.new()
	_btn_almanac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_almanac.custom_minimum_size = Vector2(0, 68)
	_btn_almanac.clip_text = true
	_style_button(_btn_almanac, Color(0.14, 0.56, 0.46), Color(0.20, 0.66, 0.56), Color.WHITE, 30, 18, 10, 5)
	_btn_almanac.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_refresh_almanac_ui()
		_open_modal(_modal_almanac)
	)
	row_bot.add_child(_btn_almanac)

	_btn_settings = Button.new()
	_btn_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_settings.custom_minimum_size = Vector2(0, 68)
	_btn_settings.clip_text = true
	_style_button(_btn_settings, Color(0.24, 0.38, 0.46), Color(0.32, 0.48, 0.56), Color.WHITE, 30, 18, 10, 5)
	_btn_settings.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_settings_return_to_pause = false
		_sync_settings_ui()
		_open_modal(_modal_settings)
	)
	row_bot.add_child(_btn_settings)

	_lbl_menu_worktag = _make_label("", 23, Color(0.86, 0.95, 0.90, 0.90), true, HORIZONTAL_ALIGNMENT_CENTER)
	act_vb.add_child(_lbl_menu_worktag)


func _build_levels_screen(parent: Control) -> void:
	_screen_levels = Control.new()
	_screen_levels.name = "LevelSelectScreen"
	_screen_levels.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_screen_levels)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 14)
	_screen_levels.add_child(vb)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _make_box(Color(0.97, 0.99, 0.96, 0.94), 24, Color(0.12, 0.48, 0.44, 0.4), 3, 20, 14))
	vb.add_child(hdr)

	var hb := HBoxContainer.new()
	hdr.add_child(hb)
	_btn_levels_back = Button.new()
	_btn_levels_back.custom_minimum_size = Vector2(180, 74)
	_style_button(_btn_levels_back, Color(0.22, 0.36, 0.40), Color(0.30, 0.46, 0.50), Color.WHITE, 32, 16)
	_btn_levels_back.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		show_screen("menu")
	)
	hb.add_child(_btn_levels_back)

	_lbl_levels_title = _make_label("100-Stage Sanctuary", 38, Color(0.06, 0.27, 0.26), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_levels_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_lbl_levels_title)

	_lbl_levels_stars = _make_label("★ 0/300", 32, Color(0.84, 0.54, 0.08), true, HORIZONTAL_ALIGNMENT_RIGHT)
	_lbl_levels_stars.custom_minimum_size = Vector2(185, 0)
	hb.add_child(_lbl_levels_stars)

	# Bonus Modes Row (Endless & Daily moved cleanly off Main Menu into Level Select)
	var extra_modes_hb := HBoxContainer.new()
	extra_modes_hb.add_theme_constant_override("separation", 14)
	vb.add_child(extra_modes_hb)

	_btn_endless = Button.new()
	_btn_endless.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_endless.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_endless, Color(0.42, 0.32, 0.76), Color(0.52, 0.42, 0.86), Color.WHITE, 32, 18, 12, 10)
	_btn_endless.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		start_endless_mode()
	)
	extra_modes_hb.add_child(_btn_endless)

	_btn_daily = Button.new()
	_btn_daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_daily.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_daily, Color(0.88, 0.50, 0.16), Color(0.96, 0.58, 0.24), Color.WHITE, 32, 18, 12, 10)
	_btn_daily.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		start_daily_challenge()
	)
	extra_modes_hb.add_child(_btn_daily)

	# 10 Chapter Selector Grid (5x2)
	var ch_panel := PanelContainer.new()
	ch_panel.add_theme_stylebox_override("panel", _make_box(Color(0.96, 0.99, 0.96, 0.90), 20, Color(0.12, 0.48, 0.44, 0.3), 2, 14, 12))
	vb.add_child(ch_panel)
	var ch_grid := GridContainer.new()
	ch_grid.columns = 5
	ch_grid.add_theme_constant_override("h_separation", 10)
	ch_grid.add_theme_constant_override("v_separation", 10)
	ch_panel.add_child(ch_grid)

	_chapter_buttons.clear()
	for ch in range(1, 11):
		var cbtn := Button.new()
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 68)
		var ch_id := ch
		cbtn.pressed.connect(func():
			AudioManager.play_sfx("menu_button")
			_selected_chapter = ch_id
			_refresh_level_cards()
		)
		ch_grid.add_child(cbtn)
		_chapter_buttons.append(cbtn)

	var banner_pill := PanelContainer.new()
	banner_pill.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.52, 0.44, 0.92), 16, Color(1, 1, 1, 0.4), 2, 18, 10))
	vb.add_child(banner_pill)
	_lbl_chapter_banner = _make_label("", 32, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	banner_pill.add_child(_lbl_chapter_banner)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var center_grid := CenterContainer.new()
	center_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center_grid)

	_level_grid = GridContainer.new()
	_level_grid.columns = 2
	_level_grid.add_theme_constant_override("h_separation", 18)
	_level_grid.add_theme_constant_override("v_separation", 18)
	center_grid.add_child(_level_grid)

	_level_buttons.clear()
	for slot in range(10):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(465, 175)
		btn.clip_text = true
		var s_idx := slot
		btn.pressed.connect(func():
			AudioManager.play_sfx("menu_button")
			var lid := (_selected_chapter - 1) * 10 + s_idx + 1
			start_level(lid)
		)
		_level_grid.add_child(btn)
		_level_buttons.append(btn)


func _build_game_screen(parent: Control) -> void:
	_screen_game = Control.new()
	_screen_game.name = "GameplayScreen"
	_screen_game.clip_contents = true
	parent.add_child(_screen_game)
	_screen_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	_screen_game.add_child(root_vb)
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- Compact Anti-Overflow Top HUD (Guaranteed <= 700px min width across ID/EN & XL Fonts!) ---
	_hud_panel = PanelContainer.new()
	_hud_panel.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.985, 0.955, 0.96), 26, Color(0.92, 0.78, 0.44, 0.80), 3, 14, 8, 10))
	root_vb.add_child(_hud_panel)

	var hud_vb := VBoxContainer.new()
	hud_vb.add_theme_constant_override("separation", 6)
	_hud_panel.add_child(hud_vb)

	# Row 1: Moves Hero Pill | Stage Title (Expand+Clip) | Timer Pill | Guide | Pause
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	hud_vb.add_child(row1)

	_moves_pill = PanelContainer.new()
	_moves_pill.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.93, 0.84), 16, Color(0.88, 0.50, 0.16, 0.65), 3, 12, 4))
	row1.add_child(_moves_pill)
	var moves_hb := HBoxContainer.new()
	moves_hb.add_theme_constant_override("separation", 6)
	_moves_pill.add_child(moves_hb)
	_lbl_moves_title = _make_label("Moves", 28, Color(0.55, 0.28, 0.08), true)
	_lbl_moves_val = _make_label("14", 44, Color(0.75, 0.30, 0.06), true)
	moves_hb.add_child(_lbl_moves_title)
	moves_hb.add_child(_lbl_moves_val)

	_lbl_stage = _make_label("Stage 1", 32, Color(0.06, 0.28, 0.26), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_stage.clip_text = true
	_lbl_stage.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row1.add_child(_lbl_stage)

	_hud_timer_pill = PanelContainer.new()
	_hud_timer_pill.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.18, 0.34, 0.92), 14, Color(0.96, 0.78, 0.32, 0.72), 2, 8, 3))
	row1.add_child(_hud_timer_pill)
	_lbl_hud_free_timer = _make_label("⏱ 15:00", 22, Color(1.0, 0.94, 0.68), true)
	_hud_timer_pill.add_child(_lbl_hud_free_timer)

	_btn_game_jukebox = Button.new()
	_btn_game_jukebox.text = "🎵"
	_btn_game_jukebox.custom_minimum_size = Vector2(62, 66)
	_style_button(_btn_game_jukebox, Color(0.38, 0.22, 0.78), Color(0.48, 0.30, 0.88), Color.WHITE, 26, 16, 6, 4)
	_btn_game_jukebox.pressed.connect(_on_hud_jukebox_pressed)
	row1.add_child(_btn_game_jukebox)

	_btn_game_guide = Button.new()
	_btn_game_guide.custom_minimum_size = Vector2(106, 66)
	_style_button(_btn_game_guide, Color(0.86, 0.52, 0.10), Color(0.96, 0.62, 0.18), Color.WHITE, 24, 16, 8, 5)
	_btn_game_guide.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		open_mode_guide("chain", false)
	)
	row1.add_child(_btn_game_guide)

	_btn_pause = Button.new()
	_btn_pause.custom_minimum_size = Vector2(104, 66)
	_style_button(_btn_pause, Color(0.18, 0.44, 0.48), Color(0.24, 0.54, 0.58), Color.WHITE, 26, 16, 8, 5)
	_btn_pause.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		pause_game()
	)
	row1.add_child(_btn_pause)

	# Row 1B: Cycle Badge | Score Pill | 3-Star Icons & Progress Bar (Full width so score digits never shift layout!)
	var row_stars := HBoxContainer.new()
	row_stars.add_theme_constant_override("separation", 8)
	hud_vb.add_child(row_stars)

	var cycle_pill := PanelContainer.new()
	cycle_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.96, 0.84), 13, Color(0.90, 0.62, 0.14, 0.55), 2, 8, 2))
	row_stars.add_child(cycle_pill)
	_lbl_cycle_badge = _make_label("🌅 Morning", 24, Color(0.58, 0.30, 0.04), true)
	cycle_pill.add_child(_lbl_cycle_badge)

	var score_pill := PanelContainer.new()
	score_pill.add_theme_stylebox_override("panel", _make_box(Color(0.90, 0.96, 0.93), 13, Color(0.15, 0.55, 0.45, 0.40), 2, 10, 2))
	row_stars.add_child(score_pill)
	var score_hb := HBoxContainer.new()
	score_hb.add_theme_constant_override("separation", 6)
	score_pill.add_child(score_hb)
	_lbl_score_title = _make_label("Score", 26, Color(0.18, 0.40, 0.36), true)
	_lbl_score_val = _make_label("0", 34, Color(0.05, 0.26, 0.24), true)
	score_hb.add_child(_lbl_score_title)
	score_hb.add_child(_lbl_score_val)

	_lbl_star_icons = _make_label("☆☆☆", 32, Color(0.88, 0.58, 0.08), true)
	_lbl_star_icons.custom_minimum_size = Vector2(104, 0)
	row_stars.add_child(_lbl_star_icons)

	_star_progress_bar = ProgressBar.new()
	_star_progress_bar.min_value = 0
	_star_progress_bar.max_value = 3000
	_star_progress_bar.value = 0
	_star_progress_bar.show_percentage = false
	_star_progress_bar.custom_minimum_size = Vector2(60, 20)
	_star_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_star_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_star_progress_bar.add_theme_stylebox_override("background", _make_box(Color(0.88, 0.90, 0.86), 8, Color(0.78, 0.62, 0.20, 0.35), 1, 0, 0))
	_star_progress_bar.add_theme_stylebox_override("fill", _make_box(Color(0.96, 0.72, 0.14), 7, Color(0, 0, 0, 0), 0, 0, 0))
	row_stars.add_child(_star_progress_bar)

	# Row 2: Pulse Bar + Shield + Fever + Streak (Compact pills so active Fever/Streak never overflows!)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	hud_vb.add_child(row2)

	_lbl_pulse_label = _make_label("Pulse", 27, Color(0.10, 0.34, 0.32), true)
	row2.add_child(_lbl_pulse_label)

	_pulse_bar = ProgressBar.new()
	_pulse_bar.min_value = 0
	_pulse_bar.max_value = 100
	_pulse_bar.value = 100
	_pulse_bar.show_percentage = false
	_pulse_bar.custom_minimum_size = Vector2(60, 26)
	_pulse_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pulse_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pulse_bar.add_theme_stylebox_override("background", _make_box(Color(0.84, 0.90, 0.88), 12, Color(0.12, 0.38, 0.36, 0.25), 2, 0, 0))
	_pulse_bar.add_theme_stylebox_override("fill", _make_box(Color(0.12, 0.76, 0.48), 10, Color(0, 0, 0, 0), 0, 0, 0))
	row2.add_child(_pulse_bar)

	_lbl_pulse_val = _make_label("100/100", 27, Color(0.06, 0.32, 0.24), true)
	row2.add_child(_lbl_pulse_val)

	_shield_pill = PanelContainer.new()
	_shield_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.94, 0.92), 12, Color(0.2, 0.5, 0.4, 0.3), 2, 8, 3))
	row2.add_child(_shield_pill)
	_lbl_shield = _make_label("Shield 0", 25, Color(0.20, 0.36, 0.34), true)
	_shield_pill.add_child(_lbl_shield)

	_fever_pill = PanelContainer.new()
	_fever_pill.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.95, 0.94), 12, Color(0.24, 0.56, 0.50, 0.45), 2, 8, 3))
	row2.add_child(_fever_pill)
	_lbl_fever = _make_label("Fever 0/3", 25, Color(0.14, 0.40, 0.36), true)
	_fever_pill.add_child(_lbl_fever)

	_streak_pill = PanelContainer.new()
	_streak_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.88, 0.42), 12, Color(0.84, 0.48, 0.08), 2, 8, 3))
	_streak_pill.visible = false
	row2.add_child(_streak_pill)
	_lbl_streak = _make_label("x1.2", 25, Color(0.48, 0.20, 0.04), true)
	_streak_pill.add_child(_lbl_streak)

	_boss_bar_panel = PanelContainer.new()
	_boss_bar_panel.visible = false
	_boss_bar_panel.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.90, 0.88), 16, Color(0.84, 0.24, 0.18, 0.78), 2, 14, 6))
	hud_vb.add_child(_boss_bar_panel)
	var boss_hb := HBoxContainer.new()
	boss_hb.add_theme_constant_override("separation", 12)
	_boss_bar_panel.add_child(boss_hb)
	var boss_ic := TextureRect.new()
	boss_ic.custom_minimum_size = Vector2(48, 48)
	boss_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	boss_ic.texture = _tile_icons.get("overload", null)
	boss_hb.add_child(boss_ic)
	var boss_vb := VBoxContainer.new()
	boss_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_vb.add_theme_constant_override("separation", 4)
	boss_hb.add_child(boss_vb)
	_lbl_boss_name = _make_label("Boss", 28, Color(0.70, 0.14, 0.12), true)
	_lbl_boss_name.clip_text = true
	_lbl_boss_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	boss_vb.add_child(_lbl_boss_name)
	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.min_value = 0
	_boss_hp_bar.max_value = 100
	_boss_hp_bar.value = 100
	_boss_hp_bar.show_percentage = false
	_boss_hp_bar.custom_minimum_size = Vector2(0, 20)
	_boss_hp_bar.add_theme_stylebox_override("background", _make_box(Color(0.88, 0.78, 0.76), 8, Color(0, 0, 0, 0), 0, 0, 0))
	_boss_hp_bar.add_theme_stylebox_override("fill", _make_box(Color(0.88, 0.22, 0.18), 8, Color(0, 0, 0, 0), 0, 0, 0))
	boss_vb.add_child(_boss_hp_bar)

	_objectives_box = HFlowContainer.new()
	_objectives_box.alignment = FlowContainer.ALIGNMENT_CENTER
	_objectives_box.add_theme_constant_override("h_separation", 10)
	_objectives_box.add_theme_constant_override("v_separation", 6)
	hud_vb.add_child(_objectives_box)

	_tutorial_bar = PanelContainer.new()
	_tutorial_bar.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.56, 0.46, 0.95), 16, Color(1, 1, 1, 0.50), 2, 16, 8))
	hud_vb.add_child(_tutorial_bar)
	_lbl_tutorial = _make_label("", 34, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_bar.add_child(_lbl_tutorial)

	# --- Center Adaptive Board Container ---
	_board_host = Control.new()
	_board_host.name = "BoardHost"
	_board_host.clip_contents = true
	_board_host.custom_minimum_size = Vector2(0, 480)
	_board_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(_board_host)

	_board_renderer = BoardRenderer.new()
	_board_renderer.name = "BoardRenderer"
	_board_host.add_child(_board_renderer)
	_board_renderer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_host.resized.connect(_board_renderer.refresh_layout_after_show)

	_touch_ctrl = TouchInputController.new()
	_touch_ctrl.name = "TouchInputController"
	_board_host.add_child(_touch_ctrl)
	_touch_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_ctrl.bind(_board_renderer)
	_touch_ctrl.chain_updated.connect(_on_chain_updated)
	_touch_ctrl.chain_committed.connect(_on_chain_committed)
	_touch_ctrl.chain_cancelled.connect(_on_chain_cancelled)

	# --- Extra-Large, Phone-Readable Bottom Preview + 2x2 Tactical Weapon/Care Dock ---
	_bottom_panel = PanelContainer.new()
	_bottom_panel.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.985, 0.955, 0.97), 26, Color(0.92, 0.78, 0.44, 0.85), 3, 18, 12, 14))
	root_vb.add_child(_bottom_panel)

	var bot_vb := VBoxContainer.new()
	bot_vb.add_theme_constant_override("separation", 10)
	_bottom_panel.add_child(bot_vb)

	var bot_top := HBoxContainer.new()
	bot_top.add_theme_constant_override("separation", 10)
	bot_vb.add_child(bot_top)

	_lbl_preview = _make_label("", 40, Color(0.06, 0.28, 0.26), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bot_top.add_child(_lbl_preview)

	# Keep secondary buttons hidden on gameplay screen to avoid button clutter (available via Pause)
	_btn_game_retry = Button.new()
	_btn_game_retry.visible = false
	_btn_game_retry.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_skip_next_fact_popup = true
		if _current_mode == "endless":
			start_endless_mode()
		elif _current_mode == "daily":
			start_daily_challenge()
		else:
			start_level(GameManager.current_level_id)
	)
	bot_top.add_child(_btn_game_retry)

	_btn_game_help = Button.new()
	_btn_game_help.visible = false
	_btn_game_help.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_modal(_modal_howto)
	)
	bot_top.add_child(_btn_game_help)

	# Full-Width Energy Row (bold label + thick golden energy bar + Captain Mascot & Ultimate button)
	var en_hb := HBoxContainer.new()
	en_hb.add_theme_constant_override("separation", 10)
	bot_vb.add_child(en_hb)

	_lbl_energy_val = _make_label("Energy 0/100", 34, Color(0.06, 0.36, 0.26), true)
	en_hb.add_child(_lbl_energy_val)

	_energy_bar = ProgressBar.new()
	_energy_bar.min_value = 0
	_energy_bar.max_value = 100
	_energy_bar.value = 0
	_energy_bar.show_percentage = false
	_energy_bar.custom_minimum_size = Vector2(0, 30)
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_energy_bar.add_theme_stylebox_override("background", _make_box(Color(0.84, 0.90, 0.88), 11, Color(0.12, 0.38, 0.36, 0.30), 2, 0, 0))
	_energy_bar.add_theme_stylebox_override("fill", _make_box(Color(0.95, 0.72, 0.14), 9, Color(0, 0, 0, 0), 0, 0, 0))
	en_hb.add_child(_energy_bar)

	_chain_captain_icon = TextureRect.new()
	_chain_captain_icon.custom_minimum_size = Vector2(46, 46)
	_chain_captain_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chain_captain_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chain_captain_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chain_captain_icon.pivot_offset = Vector2(23, 23)
	_chain_captain_icon.texture = _tile_icons.get(SaveManager.get_captain_organ() + "_happy", _tex_icon)
	en_hb.add_child(_chain_captain_icon)

	_btn_chain_captain_ult = Button.new()
	_btn_chain_captain_ult.custom_minimum_size = Vector2(160, 54)
	_btn_chain_captain_ult.clip_text = true
	_btn_chain_captain_ult.disabled = true
	_style_button(_btn_chain_captain_ult, Color(0.94, 0.56, 0.06), Color(1.0, 0.68, 0.14), Color.WHITE, 23, 16, 10, 4)
	_btn_chain_captain_ult.pressed.connect(func():
		cast_active_captain_ultimate()
	)
	en_hb.add_child(_btn_chain_captain_ult)

	# 2x2 Tactical Weapon & Care Dock (92px tall buttons, 38px bold text for effortless phone reading!)
	var dock_grid := GridContainer.new()
	dock_grid.columns = 2
	dock_grid.add_theme_constant_override("h_separation", 12)
	dock_grid.add_theme_constant_override("v_separation", 10)
	bot_vb.add_child(dock_grid)

	_btn_abl_bomb = _make_ability_btn(_tile_icons.get("overload", _tex_spark), Color(0.88, 0.26, 0.14))
	_btn_abl_bomb.pressed.connect(func(): _use_tactical_ability("bomb"))
	dock_grid.add_child(_btn_abl_bomb)

	_btn_abl_spark = _make_ability_btn(_tex_spark, Color(0.90, 0.52, 0.12))
	_btn_abl_spark.pressed.connect(func(): _use_tactical_ability("spark"))
	dock_grid.add_child(_btn_abl_spark)

	_btn_abl_flow = _make_ability_btn(_tex_flow, Color(0.12, 0.56, 0.68))
	_btn_abl_flow.pressed.connect(func(): _use_tactical_ability("flow"))
	dock_grid.add_child(_btn_abl_flow)

	_btn_abl_rest = _make_ability_btn(_tex_rest, Color(0.10, 0.58, 0.36))
	_btn_abl_rest.pressed.connect(func(): _use_tactical_ability("rest"))
	dock_grid.add_child(_btn_abl_rest)

	_build_event_banner(_screen_game)


func _build_event_banner(parent: Control) -> void:
	_event_banner = PanelContainer.new()
	_event_banner.name = "HealthEventStoryBanner"
	_event_banner.z_index = 45
	_event_banner.visible = false
	_event_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	_event_banner.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.06, 0.12, 0.96), 28, Color(0.98, 0.42, 0.18, 0.98), 5, 18, 16, 20))
	parent.add_child(_event_banner)
	_event_banner.anchor_left = 0.02
	_event_banner.anchor_right = 0.98
	_event_banner.anchor_top = 0.0
	_event_banner.anchor_bottom = 0.0
	_event_banner.offset_left = 0.0
	_event_banner.offset_right = 0.0
	_event_banner.offset_top = 12.0
	_event_banner.offset_bottom = 350.0
	_event_banner.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_hide_health_event_banner()
	)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	_event_banner.add_child(hb)

	var art_frame := PanelContainer.new()
	art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art_frame.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.04, 0.08, 1.0), 18, Color(1.0, 0.84, 0.32, 0.95), 3, 4, 4))
	hb.add_child(art_frame)

	_event_banner_art = TextureRect.new()
	_event_banner_art.custom_minimum_size = Vector2(360, 210)
	_event_banner_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_event_banner_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_frame.add_child(_event_banner_art)

	var txt_vb := VBoxContainer.new()
	txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	txt_vb.add_theme_constant_override("separation", 8)
	hb.add_child(txt_vb)

	_event_banner_title = _make_label("", 36, Color(1.0, 0.88, 0.30), true, HORIZONTAL_ALIGNMENT_LEFT)
	_event_banner_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_vb.add_child(_event_banner_title)

	_event_banner_desc = _make_label("", 28, Color(0.96, 0.96, 0.98), false, HORIZONTAL_ALIGNMENT_LEFT)
	_event_banner_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_vb.add_child(_event_banner_desc)

	_event_banner_penalty = _make_label("", 30, Color(1.0, 0.42, 0.44), true, HORIZONTAL_ALIGNMENT_LEFT)
	_event_banner_penalty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_vb.add_child(_event_banner_penalty)

	_event_banner_hint = _make_label("", 22, Color(0.76, 0.86, 0.88), false, HORIZONTAL_ALIGNMENT_LEFT)
	txt_vb.add_child(_event_banner_hint)


func _show_health_event_banner(ev: Dictionary) -> void:
	if not is_instance_valid(_event_banner) or not bool(ev.get("triggered", false)):
		return
	var eid := str(ev.get("id", "wildfire_haze"))
	var accent: Color = ev.get("accent", Color(0.98, 0.42, 0.18))
	_event_banner.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.05, 0.12, 0.96), 28, accent, 5, 18, 16, 20))
	if _event_textures.has(eid) and _event_textures[eid] != null:
		_event_banner_art.texture = _event_textures[eid]
	_event_banner_title.text = LocalizationManager.tr_key(str(ev.get("title_key", "")))
	_event_banner_desc.text = LocalizationManager.tr_key(str(ev.get("desc_key", "")))
	var parts: Array[String] = []
	var sc_lost := int(ev.get("score_lost", 0))
	var pl_lost := int(ev.get("pulse_lost", 0))
	var en_lost := int(ev.get("energy_lost", 0))
	var lk_cnt := (ev.get("locked_cells", []) as Array).size()
	if sc_lost > 0:
		parts.append("-%d %s" % [sc_lost, LocalizationManager.tr_key("HUD_SCORE").to_upper()])
	if pl_lost > 0:
		parts.append("-%d %s" % [pl_lost, LocalizationManager.tr_key("HUD_PULSE").to_upper()])
	if en_lost > 0:
		parts.append("-%d EN" % en_lost)
	if lk_cnt > 0:
		parts.append("🔒 ×%d" % lk_cnt)
	_event_banner_penalty.text = "  •  ".join(parts)
	_event_banner_hint.text = LocalizationManager.tr_key("EVENT_TAP_DISMISS")

	_event_banner_token += 1
	var token := _event_banner_token
	_event_banner.visible = true
	if DisplayServer.get_name() == "headless":
		return
	_event_banner.modulate.a = 0.0
	_event_banner.offset_top = -320.0
	_event_banner.offset_bottom = 20.0
	var tw: Tween = _event_banner.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_event_banner, "offset_top", 12.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_event_banner, "offset_bottom", 352.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_event_banner, "modulate:a", 1.0, 0.22)
	get_tree().create_timer(3.4).timeout.connect(func():
		if _event_banner_token == token:
			_hide_health_event_banner()
	)


func _hide_health_event_banner() -> void:
	if not is_instance_valid(_event_banner) or not _event_banner.visible:
		return
	_event_banner_token += 1
	if DisplayServer.get_name() == "headless":
		_event_banner.visible = false
		return
	var tw: Tween = _event_banner.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_event_banner, "offset_top", -320.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_event_banner, "offset_bottom", 20.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_event_banner, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(func():
		if is_instance_valid(_event_banner):
			_event_banner.visible = false
	)


func _make_ability_btn(icon_tex: Texture2D, bg: Color) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 92)
	b.icon = icon_tex
	b.expand_icon = true
	b.clip_text = true
	_style_button(b, bg, bg.lightened(0.12), Color.WHITE, 38, 20, 14, 8)
	return b


func _build_arcade_screen(parent: Control) -> void:
	_screen_arcade = Control.new()
	_screen_arcade.name = "ArcadeHostScreen"
	_screen_arcade.clip_contents = true
	_screen_arcade.visible = false
	parent.add_child(_screen_arcade)
	_screen_arcade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	_screen_arcade.add_child(root_vb)
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_arcade_hud_panel = PanelContainer.new()
	_arcade_hud_panel.add_theme_stylebox_override("panel", _make_box(Color(0.995, 0.99, 0.965, 0.97), 26, Color(0.92, 0.76, 0.40, 0.92), 4, 14, 10, 10))
	root_vb.add_child(_arcade_hud_panel)

	var hud_vb := VBoxContainer.new()
	hud_vb.add_theme_constant_override("separation", 8)
	_arcade_hud_panel.add_child(hud_vb)

	# Row 1: Mode Title | Biome Switcher Pill | dr. Erta Pass Timer Pill | Guide | Pause
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	hud_vb.add_child(row1)

	_lbl_arc_title = _make_label("Nadi Block", 34, Color(0.04, 0.25, 0.24), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_arc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_arc_title.clip_text = true
	_lbl_arc_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row1.add_child(_lbl_arc_title)

	_btn_arc_biome = Button.new()
	_btn_arc_biome.custom_minimum_size = Vector2(156, 56)
	_btn_arc_biome.clip_text = true
	_btn_arc_biome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_button(_btn_arc_biome, Color(0.09, 0.48, 0.40), Color(0.14, 0.58, 0.48), Color.WHITE, 22, 16, 8, 4)
	_btn_arc_biome.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_cycle_arcade_biome()
	)
	row1.add_child(_btn_arc_biome)

	_arc_timer_pill = PanelContainer.new()
	_arc_timer_pill.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.16, 0.34, 0.95), 14, Color(0.96, 0.78, 0.32, 0.80), 2, 10, 4))
	row1.add_child(_arc_timer_pill)
	_lbl_arc_free_timer = _make_label("⏱ 15:00", 24, Color(1.0, 0.95, 0.70), true)
	_arc_timer_pill.add_child(_lbl_arc_free_timer)

	_btn_arc_jukebox = Button.new()
	_btn_arc_jukebox.text = "🎵"
	_btn_arc_jukebox.custom_minimum_size = Vector2(58, 60)
	_style_button(_btn_arc_jukebox, Color(0.38, 0.22, 0.78), Color(0.48, 0.30, 0.88), Color.WHITE, 25, 16, 6, 4)
	_btn_arc_jukebox.pressed.connect(_on_hud_jukebox_pressed)
	row1.add_child(_btn_arc_jukebox)

	_btn_arc_guide = Button.new()
	_btn_arc_guide.custom_minimum_size = Vector2(108, 60)
	_style_button(_btn_arc_guide, Color(0.86, 0.52, 0.10), Color(0.96, 0.62, 0.18), Color.WHITE, 24, 16, 8, 5)
	_btn_arc_guide.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		if _active_arcade_mode != "":
			open_mode_guide(_active_arcade_mode, false)
	)
	row1.add_child(_btn_arc_guide)

	_btn_arc_pause = Button.new()
	_btn_arc_pause.custom_minimum_size = Vector2(104, 60)
	_style_button(_btn_arc_pause, Color(0.16, 0.42, 0.46), Color(0.22, 0.52, 0.56), Color.WHITE, 25, 16, 8, 5)
	_btn_arc_pause.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		pause_game()
	)
	row1.add_child(_btn_arc_pause)

	# Row 2: Live Score | Best Record (arcade_best_scores) | Wellness Coins -> Organ Lab Button
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	hud_vb.add_child(row2)

	var sc_pill := PanelContainer.new()
	sc_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_pill.add_theme_stylebox_override("panel", _make_box(Color(0.89, 0.96, 0.93), 16, Color(0.12, 0.52, 0.42, 0.48), 2, 12, 4))
	row2.add_child(sc_pill)
	var sc_hb := HBoxContainer.new()
	sc_hb.add_theme_constant_override("separation", 8)
	sc_pill.add_child(sc_hb)
	_lbl_arc_score_title = _make_label("Score", 27, Color(0.12, 0.36, 0.32), true)
	_lbl_arc_score_val = _make_label("0", 38, Color(0.03, 0.23, 0.21), true)
	sc_hb.add_child(_lbl_arc_score_title)
	sc_hb.add_child(_lbl_arc_score_val)

	var best_pill := PanelContainer.new()
	best_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	best_pill.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.95, 0.82), 16, Color(0.90, 0.64, 0.12, 0.66), 2, 10, 4))
	row2.add_child(best_pill)
	_lbl_arc_best_val = _make_label("🏆 Best: 0", 27, Color(0.50, 0.28, 0.02), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_best_val.clip_text = true
	_lbl_arc_best_val.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	best_pill.add_child(_lbl_arc_best_val)

	_btn_arc_coins_lab = Button.new()
	_btn_arc_coins_lab.custom_minimum_size = Vector2(170, 56)
	_btn_arc_coins_lab.clip_text = true
	_style_button(_btn_arc_coins_lab, Color(0.54, 0.24, 0.76), Color(0.64, 0.34, 0.86), Color.WHITE, 26, 16, 10, 5)
	_btn_arc_coins_lab.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_lab_return_to_arcade_over = false
		_set_arcade_paused(true)
		_refresh_organ_lab_ui()
		_open_modal(_modal_lab)
	)
	row2.add_child(_btn_arc_coins_lab)

	# Row 3: Mode Sub-Status + Wave/Level Progress Bar + Captain Mascot & Ultimate Button
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	hud_vb.add_child(row3)

	_lbl_arc_sub_status = _make_label("", 26, Color(0.05, 0.26, 0.25), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_arc_sub_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_arc_sub_status.clip_text = true
	_lbl_arc_sub_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row3.add_child(_lbl_arc_sub_status)

	_arc_progress_bar = ProgressBar.new()
	_arc_progress_bar.min_value = 0.0
	_arc_progress_bar.max_value = 1.0
	_arc_progress_bar.value = 0.0
	_arc_progress_bar.show_percentage = false
	_arc_progress_bar.custom_minimum_size = Vector2(124, 22)
	_arc_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arc_progress_bar.add_theme_stylebox_override("background", _make_box(Color(0.84, 0.89, 0.87), 10, Color(0.16, 0.42, 0.38, 0.36), 2, 0, 0))
	_arc_progress_bar.add_theme_stylebox_override("fill", _make_box(Color(0.95, 0.70, 0.14), 8, Color(0, 0, 0, 0), 0, 0, 0))
	row3.add_child(_arc_progress_bar)

	_arc_captain_icon = TextureRect.new()
	_arc_captain_icon.custom_minimum_size = Vector2(44, 44)
	_arc_captain_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arc_captain_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arc_captain_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arc_captain_icon.pivot_offset = Vector2(22, 22)
	_arc_captain_icon.texture = _tile_icons.get(SaveManager.get_captain_organ() + "_happy", _tex_icon)
	row3.add_child(_arc_captain_icon)

	_btn_arc_captain_ult = Button.new()
	_btn_arc_captain_ult.custom_minimum_size = Vector2(158, 50)
	_btn_arc_captain_ult.clip_text = true
	_btn_arc_captain_ult.disabled = true
	_style_button(_btn_arc_captain_ult, Color(0.94, 0.56, 0.06), Color(1.0, 0.68, 0.14), Color.WHITE, 22, 15, 8, 4)
	_btn_arc_captain_ult.pressed.connect(func():
		cast_active_captain_ultimate()
	)
	row3.add_child(_btn_arc_captain_ult)

	# Adaptive Center Host for Active Arcade Mini-Game
	_arcade_host = Control.new()
	_arcade_host.name = "ArcadeGameHost"
	_arcade_host.clip_contents = true
	_arcade_host.custom_minimum_size = Vector2(0, 480)
	_arcade_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arcade_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(_arcade_host)


func _build_modals() -> void:
	_modal_dim = ColorRect.new()
	_modal_dim.name = "ModalDim"
	_modal_dim.z_index = 100
	_modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.color = Color(0.03, 0.12, 0.12, 0.70)
	_modal_dim.visible = false
	add_child(_modal_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.add_child(center)

	# Pause
	_modal_pause = _create_modal_card(center, 820)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 18)
	_modal_pause.add_child(p_vb)
	_lbl_pause_title = _make_label("Paused", 42, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	p_vb.add_child(_make_ribbon_header(_lbl_pause_title, Color(0.10, 0.50, 0.46), Color(0.06, 0.34, 0.32)))
	_btn_pause_resume = Button.new()
	_btn_pause_resume.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_pause_resume, Color(0.08, 0.66, 0.48), Color(0.12, 0.76, 0.56), Color.WHITE, 30)
	_btn_pause_resume.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		resume_game()
	)
	p_vb.add_child(_btn_pause_resume)
	_btn_pause_retry = Button.new()
	_btn_pause_retry.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_pause_retry, Color(0.90, 0.52, 0.14), Color(0.96, 0.60, 0.22), Color.WHITE, 28)
	_btn_pause_retry.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_save_live_arcade_progress_on_exit()
		_close_modals()
		if _current_screen == "arcade" and _active_arcade_mode != "":
			start_arcade_mode(_active_arcade_mode)
		elif _current_mode == "endless":
			_skip_next_fact_popup = true
			start_endless_mode()
		elif _current_mode == "daily":
			_skip_next_fact_popup = true
			start_daily_challenge()
		else:
			_skip_next_fact_popup = true
			start_level(GameManager.current_level_id)
	)
	p_vb.add_child(_btn_pause_retry)
	_btn_pause_settings = Button.new()
	_btn_pause_settings.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_pause_settings, Color(0.14, 0.50, 0.66), Color(0.20, 0.60, 0.76), Color.WHITE, 28)
	_btn_pause_settings.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_settings_return_to_pause = true
		_sync_settings_ui()
		_open_modal(_modal_settings)
	)
	p_vb.add_child(_btn_pause_settings)
	_btn_pause_menu = Button.new()
	_btn_pause_menu.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_pause_menu, Color(0.28, 0.38, 0.42), Color(0.36, 0.48, 0.52), Color.WHITE, 28)
	_btn_pause_menu.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_save_live_arcade_progress_on_exit()
		_close_modals()
		show_screen("menu")
	)
	p_vb.add_child(_btn_pause_menu)

	# Win Modal with Golden Ribbon, Smiling & Dancing Organ Mascots Parade & Match Summary
	_modal_win = _create_modal_card(center, 920)
	var w_vb := VBoxContainer.new()
	w_vb.add_theme_constant_override("separation", 14)
	_modal_win.add_child(w_vb)
	_lbl_win_title = _make_label("Stage Complete!", 48, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	w_vb.add_child(_make_ribbon_header(_lbl_win_title, Color(0.92, 0.64, 0.10), Color(0.70, 0.42, 0.04)))
	_lbl_win_stars = _make_label("★★★", 74, Color(0.96, 0.68, 0.08), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_win_stars.add_theme_color_override("font_outline_color", Color(0.45, 0.24, 0.02, 0.85))
	_lbl_win_stars.add_theme_constant_override("outline_size", 5)
	w_vb.add_child(_lbl_win_stars)

	_win_dance_box = HBoxContainer.new()
	_win_dance_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_win_dance_box.add_theme_constant_override("separation", 10)
	_win_dance_box.custom_minimum_size = Vector2(0, 126)
	w_vb.add_child(_win_dance_box)
	_win_dance_sprites.clear()
	for org in BoardState.ORGANS:
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(96, 112)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_win_dance_box.add_child(holder)
		var dtr := TextureRect.new()
		dtr.custom_minimum_size = Vector2(96, 96)
		dtr.size = Vector2(96, 96)
		dtr.position = Vector2(0, 8)
		dtr.pivot_offset = Vector2(48, 48)
		dtr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dtr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dtr.texture = _tile_icons.get(org + "_happy", _tile_icons.get(org, null))
		holder.add_child(dtr)
		_win_dance_sprites.append(dtr)

	_lbl_win_sub = _make_label("", 28, Color(0.18, 0.36, 0.34), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_win_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_vb.add_child(_lbl_win_sub)

	var win_score_card := PanelContainer.new()
	win_score_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.94), 20, Color(0.14, 0.58, 0.44, 0.42), 2, 18, 12))
	w_vb.add_child(win_score_card)
	var ws_vb := VBoxContainer.new()
	ws_vb.add_theme_constant_override("separation", 6)
	win_score_card.add_child(ws_vb)
	_lbl_win_score = _make_label("", 38, Color(0.05, 0.28, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	ws_vb.add_child(_lbl_win_score)
	_lbl_win_bonus = _make_label("", 26, Color(0.10, 0.54, 0.38), true, HORIZONTAL_ALIGNMENT_CENTER)
	ws_vb.add_child(_lbl_win_bonus)
	_lbl_win_stats = _make_label("", 24, Color(0.24, 0.40, 0.38), true, HORIZONTAL_ALIGNMENT_CENTER)
	ws_vb.add_child(_lbl_win_stats)

	_btn_win_next = Button.new()
	_btn_win_next.custom_minimum_size = Vector2(0, 90)
	_style_button(_btn_win_next, Color(0.08, 0.66, 0.48), Color(0.12, 0.76, 0.56), Color.WHITE, 34, 22)
	_btn_win_next.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		if _current_mode == "daily":
			show_screen("menu")
		else:
			var next_id := GameManager.current_level_id + 1
			if next_id <= 100:
				start_level(next_id)
			else:
				show_screen("levels")
	)
	w_vb.add_child(_btn_win_next)

	var win_bot_hb := HBoxContainer.new()
	win_bot_hb.add_theme_constant_override("separation", 14)
	w_vb.add_child(win_bot_hb)
	_btn_win_retry = Button.new()
	_btn_win_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_win_retry.custom_minimum_size = Vector2(0, 74)
	_style_button(_btn_win_retry, Color(0.14, 0.52, 0.68), Color(0.20, 0.62, 0.78), Color.WHITE, 26)
	_btn_win_retry.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		_skip_next_fact_popup = true
		if _current_mode == "daily":
			start_daily_challenge()
		else:
			start_level(GameManager.current_level_id)
	)
	win_bot_hb.add_child(_btn_win_retry)
	_btn_win_menu = Button.new()
	_btn_win_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_win_menu.custom_minimum_size = Vector2(0, 74)
	_style_button(_btn_win_menu, Color(0.28, 0.38, 0.42), Color(0.36, 0.48, 0.52), Color.WHITE, 26)
	_btn_win_menu.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		show_screen("menu")
	)
	win_bot_hb.add_child(_btn_win_menu)

	# Lose Modal with Second Wind Revival Option
	_modal_lose = _create_modal_card(center, 840)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override("separation", 16)
	_modal_lose.add_child(l_vb)
	_lbl_lose_title = _make_label("Out of Rhythm", 44, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	l_vb.add_child(_make_ribbon_header(_lbl_lose_title, Color(0.82, 0.24, 0.20), Color(0.58, 0.14, 0.12)))
	_lbl_lose_reason = _make_label("", 26, Color(0.24, 0.30, 0.32), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_lose_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_vb.add_child(_lbl_lose_reason)

	_btn_lose_second_wind = Button.new()
	_btn_lose_second_wind.custom_minimum_size = Vector2(0, 88)
	_style_button(_btn_lose_second_wind, Color(0.92, 0.60, 0.10), Color(0.98, 0.70, 0.18), Color.WHITE, 28, 22)
	_btn_lose_second_wind.pressed.connect(_use_second_wind)
	l_vb.add_child(_btn_lose_second_wind)

	_btn_lose_retry = Button.new()
	_btn_lose_retry.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_lose_retry, Color(0.08, 0.64, 0.48), Color(0.12, 0.74, 0.56), Color.WHITE, 30)
	_btn_lose_retry.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		_skip_next_fact_popup = true
		if _current_mode == "endless":
			start_endless_mode()
		elif _current_mode == "daily":
			start_daily_challenge()
		else:
			start_level(GameManager.current_level_id)
	)
	l_vb.add_child(_btn_lose_retry)
	var lose_bot_hb := HBoxContainer.new()
	lose_bot_hb.add_theme_constant_override("separation", 14)
	l_vb.add_child(lose_bot_hb)
	_btn_lose_levels = Button.new()
	_btn_lose_levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lose_levels.custom_minimum_size = Vector2(0, 74)
	_style_button(_btn_lose_levels, Color(0.14, 0.52, 0.68), Color(0.20, 0.62, 0.78), Color.WHITE, 26)
	_btn_lose_levels.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		show_screen("levels")
	)
	lose_bot_hb.add_child(_btn_lose_levels)
	_btn_lose_menu = Button.new()
	_btn_lose_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lose_menu.custom_minimum_size = Vector2(0, 74)
	_style_button(_btn_lose_menu, Color(0.28, 0.38, 0.42), Color(0.36, 0.48, 0.52), Color.WHITE, 26)
	_btn_lose_menu.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		show_screen("menu")
	)
	lose_bot_hb.add_child(_btn_lose_menu)

	# Settings Modal (Pinned Title + Scrollable Controls + Pinned Close Button so 16:9 phones never clip!)
	_modal_settings = _create_modal_card(center, 920)
	var s_outer_vb := VBoxContainer.new()
	s_outer_vb.add_theme_constant_override("separation", 12)
	_modal_settings.add_child(s_outer_vb)
	_lbl_set_title = _make_label("Settings", 44, Color(0.05, 0.25, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	s_outer_vb.add_child(_lbl_set_title)

	var s_scroll := ScrollContainer.new()
	s_scroll.name = "SettingsScroll"
	s_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_scroll.custom_minimum_size = Vector2(0, 960)
	_modal_settings.set_meta("body_scroll", s_scroll)
	s_outer_vb.add_child(s_scroll)

	var s_vb := VBoxContainer.new()
	s_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_vb.add_theme_constant_override("separation", 14)
	s_scroll.add_child(s_vb)

	# Eye-Friendly XL Text Toggle (Presbyopia Comfort — Active by Default!)
	var xl_card := PanelContainer.new()
	xl_card.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.95, 0.84), 16, Color(0.90, 0.64, 0.14, 0.72), 2, 16, 10))
	s_vb.add_child(xl_card)
	_chk_large_text = CheckButton.new()
	_style_check_button(_chk_large_text, 28)
	_chk_large_text.toggled.connect(func(b: bool):
		SaveManager.set_setting("large_text", b)
		_apply_text_scale_recursive(self)
		_refresh_texts()
	)
	xl_card.add_child(_chk_large_text)

	_lbl_set_lang = _make_label("Language", 28, Color(0.08, 0.28, 0.26), true)
	s_vb.add_child(_lbl_set_lang)
	var lang_hb := HBoxContainer.new()
	lang_hb.add_theme_constant_override("separation", 16)
	s_vb.add_child(lang_hb)
	_btn_lang_en = Button.new()
	_btn_lang_en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lang_en.custom_minimum_size = Vector2(0, 72)
	_btn_lang_en.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		LocalizationManager.set_language("en")
		_sync_settings_ui()
	)
	lang_hb.add_child(_btn_lang_en)
	_btn_lang_id = Button.new()
	_btn_lang_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lang_id.custom_minimum_size = Vector2(0, 72)
	_btn_lang_id.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		LocalizationManager.set_language("id")
		_sync_settings_ui()
	)
	lang_hb.add_child(_btn_lang_id)

	var mus_card := PanelContainer.new()
	mus_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 14, Color(0.14, 0.48, 0.44, 0.28), 2, 14, 10))
	s_vb.add_child(mus_card)
	var mus_hb := HBoxContainer.new()
	mus_hb.add_theme_constant_override("separation", 14)
	mus_card.add_child(mus_hb)
	_lbl_set_music = _make_label("Music Volume", 27, Color(0.08, 0.28, 0.26), true)
	_lbl_set_music.custom_minimum_size = Vector2(236, 0)
	mus_hb.add_child(_lbl_set_music)
	_slider_music = HSlider.new()
	_slider_music.min_value = 0.0
	_slider_music.max_value = 1.0
	_slider_music.step = 0.05
	_slider_music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider_music.custom_minimum_size = Vector2(0, 44)
	_slider_music.value_changed.connect(func(v): AudioManager.set_music_volume(v))
	mus_hb.add_child(_slider_music)
	_chk_music_mute = CheckButton.new()
	_chk_music_mute.text = "Mute"
	_style_check_button(_chk_music_mute, 26)
	_chk_music_mute.toggled.connect(func(b):
		AudioManager.set_music_muted(b)
		_refresh_jukebox_widgets()
	)
	mus_hb.add_child(_chk_music_mute)

	var jb_card := PanelContainer.new()
	jb_card.add_theme_stylebox_override("panel", _make_box(Color(0.93, 0.91, 0.995), 16, Color(0.42, 0.24, 0.80, 0.38), 2, 16, 12))
	s_vb.add_child(jb_card)
	var jb_vb := VBoxContainer.new()
	jb_vb.add_theme_constant_override("separation", 8)
	jb_card.add_child(jb_vb)
	_lbl_set_jukebox_title = _make_label("🎵 Studio Music Radio & Jukebox", 27, Color(0.24, 0.12, 0.52), true, HORIZONTAL_ALIGNMENT_CENTER)
	jb_vb.add_child(_lbl_set_jukebox_title)
	_lbl_set_jukebox_now = _make_label("Now Playing: 🎶 Kalimba Pop", 25, Color(0.12, 0.34, 0.32), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_set_jukebox_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	jb_vb.add_child(_lbl_set_jukebox_now)
	var jb_btn_hb := HBoxContainer.new()
	jb_btn_hb.add_theme_constant_override("separation", 10)
	jb_vb.add_child(jb_btn_hb)
	_btn_jb_prev = Button.new()
	_btn_jb_prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_jb_prev.custom_minimum_size = Vector2(0, 62)
	_style_button(_btn_jb_prev, Color(0.34, 0.24, 0.68), Color(0.44, 0.32, 0.78), Color.WHITE, 24, 14, 10, 6)
	_btn_jb_prev.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		AudioManager.step_jukebox_track(-1)
		_refresh_jukebox_widgets()
		show_jukebox_toast()
	)
	jb_btn_hb.add_child(_btn_jb_prev)

	_btn_jb_mode = Button.new()
	_btn_jb_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_jb_mode.custom_minimum_size = Vector2(0, 62)
	_btn_jb_mode.clip_text = true
	_btn_jb_mode.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_button(_btn_jb_mode, Color(0.09, 0.58, 0.44), Color(0.14, 0.68, 0.52), Color.WHITE, 24, 14, 10, 6)
	_btn_jb_mode.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		AudioManager.cycle_jukebox_mode_only()
		_refresh_jukebox_widgets()
		show_jukebox_toast()
	)
	jb_btn_hb.add_child(_btn_jb_mode)

	_btn_jb_next = Button.new()
	_btn_jb_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_jb_next.custom_minimum_size = Vector2(0, 62)
	_style_button(_btn_jb_next, Color(0.34, 0.24, 0.68), Color(0.44, 0.32, 0.78), Color.WHITE, 24, 14, 10, 6)
	_btn_jb_next.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		AudioManager.step_jukebox_track(1)
		_refresh_jukebox_widgets()
		show_jukebox_toast()
	)
	jb_btn_hb.add_child(_btn_jb_next)

	var sfx_card := PanelContainer.new()
	sfx_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 14, Color(0.14, 0.48, 0.44, 0.28), 2, 14, 10))
	s_vb.add_child(sfx_card)
	var sfx_hb := HBoxContainer.new()
	sfx_hb.add_theme_constant_override("separation", 14)
	sfx_card.add_child(sfx_hb)
	_lbl_set_sfx = _make_label("SFX Volume", 27, Color(0.08, 0.28, 0.26), true)
	_lbl_set_sfx.custom_minimum_size = Vector2(236, 0)
	sfx_hb.add_child(_lbl_set_sfx)
	_slider_sfx = HSlider.new()
	_slider_sfx.min_value = 0.0
	_slider_sfx.max_value = 1.0
	_slider_sfx.step = 0.05
	_slider_sfx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider_sfx.custom_minimum_size = Vector2(0, 44)
	_slider_sfx.value_changed.connect(func(v): AudioManager.set_sfx_volume(v))
	sfx_hb.add_child(_slider_sfx)
	_chk_sfx_mute = CheckButton.new()
	_chk_sfx_mute.text = "Mute"
	_style_check_button(_chk_sfx_mute, 26)
	_chk_sfx_mute.toggled.connect(func(b): AudioManager.set_sfx_muted(b))
	sfx_hb.add_child(_chk_sfx_mute)

	var rm_card := PanelContainer.new()
	rm_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 14, Color(0.14, 0.48, 0.44, 0.28), 2, 14, 8))
	s_vb.add_child(rm_card)
	_chk_reduce_motion = CheckButton.new()
	_style_check_button(_chk_reduce_motion, 27)
	_chk_reduce_motion.toggled.connect(func(b):
		SaveManager.set_setting("reduce_motion", b)
		if b and _chk_screen_shake.button_pressed:
			_chk_screen_shake.button_pressed = false
	)
	rm_card.add_child(_chk_reduce_motion)

	var ss_card := PanelContainer.new()
	ss_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 14, Color(0.14, 0.48, 0.44, 0.28), 2, 14, 8))
	s_vb.add_child(ss_card)
	_chk_screen_shake = CheckButton.new()
	_style_check_button(_chk_screen_shake, 27)
	_chk_screen_shake.toggled.connect(func(b): SaveManager.set_setting("screen_shake", b))
	ss_card.add_child(_chk_screen_shake)

	var hap_card := PanelContainer.new()
	hap_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 14, Color(0.14, 0.48, 0.44, 0.28), 2, 14, 8))
	s_vb.add_child(hap_card)
	_chk_haptics = CheckButton.new()
	_style_check_button(_chk_haptics, 27)
	_chk_haptics.toggled.connect(func(b):
		SaveManager.set_setting("haptics", b)
		if b:
			GameManager.trigger_haptic(18)
	)
	hap_card.add_child(_chk_haptics)

	var fact_opt_card := PanelContainer.new()
	fact_opt_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 14, Color(0.14, 0.48, 0.44, 0.28), 2, 14, 8))
	s_vb.add_child(fact_opt_card)
	_chk_stage_facts = CheckButton.new()
	_style_check_button(_chk_stage_facts, 27)
	_chk_stage_facts.toggled.connect(func(b): SaveManager.set_setting("show_stage_facts", b))
	fact_opt_card.add_child(_chk_stage_facts)

	_lbl_set_theme = _make_label("Board Theme", 27, Color(0.08, 0.28, 0.26), true)
	s_vb.add_child(_lbl_set_theme)
	var thm_hb := HBoxContainer.new()
	thm_hb.add_theme_constant_override("separation", 10)
	s_vb.add_child(thm_hb)
	_btn_theme_garden = Button.new()
	_btn_theme_garden.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_theme_garden.custom_minimum_size = Vector2(0, 66)
	_btn_theme_garden.pressed.connect(func(): _select_board_theme("garden"))
	thm_hb.add_child(_btn_theme_garden)
	_btn_theme_sunset = Button.new()
	_btn_theme_sunset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_theme_sunset.custom_minimum_size = Vector2(0, 66)
	_btn_theme_sunset.pressed.connect(func(): _select_board_theme("sunset"))
	thm_hb.add_child(_btn_theme_sunset)
	_btn_theme_starlight = Button.new()
	_btn_theme_starlight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_theme_starlight.custom_minimum_size = Vector2(0, 66)
	_btn_theme_starlight.pressed.connect(func(): _select_board_theme("starlight"))
	thm_hb.add_child(_btn_theme_starlight)

	_btn_set_pass = Button.new()
	_btn_set_pass.custom_minimum_size = Vector2(0, 80)
	_style_button(_btn_set_pass, Color(0.22, 0.16, 0.48), Color(0.30, 0.22, 0.62), Color(1.0, 0.92, 0.56), 30, 18)
	_btn_set_pass.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_pass_modal()
	)
	s_vb.add_child(_btn_set_pass)

	var help_hb := HBoxContainer.new()
	help_hb.add_theme_constant_override("separation", 14)
	s_vb.add_child(help_hb)

	_btn_howto = Button.new()
	_btn_howto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_howto.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_howto, Color(0.18, 0.50, 0.62), Color(0.24, 0.60, 0.72), Color.WHITE, 29, 16)
	_btn_howto.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_modal(_modal_howto)
	)
	help_hb.add_child(_btn_howto)

	_btn_credits = Button.new()
	_btn_credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_credits.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_credits, Color(0.28, 0.38, 0.38), Color(0.36, 0.48, 0.48), Color.WHITE, 29, 16)
	_btn_credits.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_modal(_modal_credits)
	)
	help_hb.add_child(_btn_credits)

	_btn_set_reset = Button.new()
	_btn_set_reset.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_set_reset, Color(0.78, 0.24, 0.22), Color(0.88, 0.30, 0.28), Color.WHITE, 29)
	_btn_set_reset.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_modal(_modal_reset_confirm)
	)
	s_vb.add_child(_btn_set_reset)

	_btn_set_close = Button.new()
	_btn_set_close.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_set_close, Color(0.12, 0.56, 0.44), Color(0.16, 0.66, 0.52), Color.WHITE, 32)
	_btn_set_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		if _settings_return_to_pause:
			_open_modal(_modal_pause)
		else:
			_close_modals()
	)
	s_outer_vb.add_child(_btn_set_close)

	# How to Play Modal
	_modal_howto = _create_modal_card(center, 940)
	var h_vb := VBoxContainer.new()
	h_vb.add_theme_constant_override("separation", 18)
	_modal_howto.add_child(h_vb)
	_lbl_howto_title = _make_label("How to Play", 44, Color(0.05, 0.25, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	h_vb.add_child(_lbl_howto_title)
	var h_scroll := ScrollContainer.new()
	h_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_scroll.custom_minimum_size = Vector2(0, 620)
	_modal_howto.set_meta("body_scroll", h_scroll)
	h_vb.add_child(h_scroll)
	_lbl_howto_body = _make_label("", 30, Color(0.08, 0.24, 0.24), true)
	_lbl_howto_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_howto_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_scroll.add_child(_lbl_howto_body)
	_btn_howto_close = Button.new()
	_btn_howto_close.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_howto_close, Color(0.12, 0.56, 0.44), Color(0.16, 0.66, 0.52), Color.WHITE, 32)
	_btn_howto_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		if _settings_return_to_pause:
			_open_modal(_modal_settings)
		else:
			_close_modals()
	)
	h_vb.add_child(_btn_howto_close)

	# Credits Modal
	_modal_credits = _create_modal_card(center, 940)
	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override("separation", 18)
	_modal_credits.add_child(c_vb)
	_lbl_credits_title = _make_label("Credits", 42, Color(0.05, 0.25, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	c_vb.add_child(_lbl_credits_title)
	var c_scroll := ScrollContainer.new()
	c_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_scroll.custom_minimum_size = Vector2(0, 560)
	_modal_credits.set_meta("body_scroll", c_scroll)
	c_vb.add_child(c_scroll)
	_lbl_credits_body = _make_label("", 28, Color(0.08, 0.24, 0.24), true)
	_lbl_credits_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_credits_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_scroll.add_child(_lbl_credits_body)
	_btn_credits_close = Button.new()
	_btn_credits_close.custom_minimum_size = Vector2(0, 82)
	_style_button(_btn_credits_close, Color(0.12, 0.56, 0.44), Color(0.16, 0.66, 0.52), Color.WHITE, 32)
	_btn_credits_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		if _settings_return_to_pause:
			_open_modal(_modal_settings)
		else:
			_close_modals()
	)
	c_vb.add_child(_btn_credits_close)

	# Sanctuary Almanac & Badges Full-Screen Page
	_modal_almanac = _create_fullscreen_modal_card(center)
	var a_vb := VBoxContainer.new()
	a_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a_vb.add_theme_constant_override("separation", 18)
	_modal_almanac.add_child(a_vb)
	_lbl_almanac_title = _make_label("Sanctuary Almanac & Badges", 46, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	a_vb.add_child(_make_ribbon_header(_lbl_almanac_title, Color(0.10, 0.56, 0.46), Color(0.06, 0.36, 0.30)))

	var tab_grid := GridContainer.new()
	tab_grid.columns = 2
	tab_grid.add_theme_constant_override("h_separation", 12)
	tab_grid.add_theme_constant_override("v_separation", 10)
	a_vb.add_child(tab_grid)
	_btn_alm_cards = Button.new()
	_btn_alm_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_alm_cards.custom_minimum_size = Vector2(0, 74)
	_btn_alm_cards.clip_text = true
	_btn_alm_cards.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_almanac_tab = "cards"
		_refresh_almanac_ui()
	)
	tab_grid.add_child(_btn_alm_cards)

	_btn_alm_villains = Button.new()
	_btn_alm_villains.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_alm_villains.custom_minimum_size = Vector2(0, 74)
	_btn_alm_villains.clip_text = true
	_btn_alm_villains.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_almanac_tab = "villains"
		_refresh_almanac_ui()
	)
	tab_grid.add_child(_btn_alm_villains)

	_btn_alm_facts = Button.new()
	_btn_alm_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_alm_facts.custom_minimum_size = Vector2(0, 74)
	_btn_alm_facts.clip_text = true
	_btn_alm_facts.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_almanac_tab = "facts"
		_refresh_almanac_ui()
	)
	tab_grid.add_child(_btn_alm_facts)

	_btn_alm_badges = Button.new()
	_btn_alm_badges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_alm_badges.custom_minimum_size = Vector2(0, 74)
	_btn_alm_badges.clip_text = true
	_btn_alm_badges.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_almanac_tab = "badges"
		_refresh_almanac_ui()
	)
	tab_grid.add_child(_btn_alm_badges)

	var alm_scroll := ScrollContainer.new()
	alm_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	alm_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alm_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	a_vb.add_child(alm_scroll)
	_alm_list_box = VBoxContainer.new()
	_alm_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alm_list_box.add_theme_constant_override("separation", 16)
	alm_scroll.add_child(_alm_list_box)

	_btn_alm_close = Button.new()
	_btn_alm_close.custom_minimum_size = Vector2(0, 92)
	_style_button(_btn_alm_close, Color(0.12, 0.56, 0.44), Color(0.16, 0.66, 0.52), Color.WHITE, 34, 22)
	_btn_alm_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
	)
	a_vb.add_child(_btn_alm_close)

	# Daily Quests & Star Milestone Chest Full-Screen Page
	_modal_quests = _create_fullscreen_modal_card(center)
	var q_vb := VBoxContainer.new()
	q_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_vb.add_theme_constant_override("separation", 18)
	_modal_quests.add_child(q_vb)
	_lbl_quests_title = _make_label("Daily Quests & Star Chest", 46, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	q_vb.add_child(_make_ribbon_header(_lbl_quests_title, Color(0.90, 0.56, 0.12), Color(0.68, 0.38, 0.04)))

	var charms_pill := PanelContainer.new()
	charms_pill.add_theme_stylebox_override("panel", _make_box(Color(0.94, 0.90, 1.0), 20, Color(0.56, 0.34, 0.88, 0.55), 3, 20, 14))
	q_vb.add_child(charms_pill)
	_lbl_quests_charms = _make_label("", 32, Color(0.32, 0.14, 0.62), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_quests_charms.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	charms_pill.add_child(_lbl_quests_charms)

	var q_scroll := ScrollContainer.new()
	q_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	q_vb.add_child(q_scroll)
	_quests_list_box = VBoxContainer.new()
	_quests_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_list_box.add_theme_constant_override("separation", 18)
	q_scroll.add_child(_quests_list_box)

	_btn_quests_close = Button.new()
	_btn_quests_close.custom_minimum_size = Vector2(0, 92)
	_style_button(_btn_quests_close, Color(0.10, 0.60, 0.46), Color(0.14, 0.70, 0.54), Color.WHITE, 34, 22)
	_btn_quests_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		_refresh_texts()
	)
	q_vb.add_child(_btn_quests_close)

	# Reset Confirmation
	_modal_reset_confirm = _create_modal_card(center, 780)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 20)
	_modal_reset_confirm.add_child(r_vb)
	_lbl_reset_msg = _make_label("", 26, Color(0.16, 0.24, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_reset_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_vb.add_child(_lbl_reset_msg)
	var r_hb := HBoxContainer.new()
	r_hb.add_theme_constant_override("separation", 18)
	r_vb.add_child(r_hb)
	_btn_reset_cancel = Button.new()
	_btn_reset_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_reset_cancel.custom_minimum_size = Vector2(0, 72)
	_style_button(_btn_reset_cancel, Color(0.28, 0.38, 0.38), Color(0.36, 0.48, 0.48), Color.WHITE, 26)
	_btn_reset_cancel.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_modal(_modal_settings)
	)
	r_hb.add_child(_btn_reset_cancel)
	_btn_reset_confirm = Button.new()
	_btn_reset_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_reset_confirm.custom_minimum_size = Vector2(0, 72)
	_style_button(_btn_reset_confirm, Color(0.78, 0.22, 0.20), Color(0.90, 0.28, 0.26), Color.WHITE, 26)
	_btn_reset_confirm.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SaveManager.reset_progress_keep_settings()
		_selected_chapter = 1
		_refresh_texts()
		_open_modal(_modal_settings)
	)
	r_hb.add_child(_btn_reset_confirm)

	# Medical Fact Flashcard Modal (330+ Shuffled Bilingual Organ Health Facts)
	_modal_fact = _create_modal_card(center, 940)
	var f_vb := VBoxContainer.new()
	f_vb.add_theme_constant_override("separation", 18)
	_modal_fact.add_child(f_vb)

	_lbl_fact_title = _make_label("💡 Did You Know?", 40, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	f_vb.add_child(_make_ribbon_header(_lbl_fact_title, Color(0.10, 0.56, 0.74), Color(0.06, 0.36, 0.52)))

	var f_card := PanelContainer.new()
	f_card.add_theme_stylebox_override("panel", _make_box(Color(0.93, 0.98, 0.97), 24, Color(0.14, 0.62, 0.54, 0.55), 3, 22, 22))
	f_vb.add_child(f_card)

	var f_hb := HBoxContainer.new()
	f_hb.add_theme_constant_override("separation", 22)
	f_card.add_child(f_hb)

	var f_art_wrap := PanelContainer.new()
	f_art_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f_art_wrap.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.98, 0.92), 22, Color(0.92, 0.72, 0.24, 0.75), 3, 12, 12))
	f_hb.add_child(f_art_wrap)

	_fact_art = TextureRect.new()
	_fact_art.custom_minimum_size = Vector2(200, 200)
	_fact_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fact_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fact_art.texture = _tile_icons.get("heart_happy", _tex_icon)
	f_art_wrap.add_child(_fact_art)

	var f_txt_vb := VBoxContainer.new()
	f_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f_txt_vb.add_theme_constant_override("separation", 10)
	f_hb.add_child(f_txt_vb)

	var f_meta_hb := HBoxContainer.new()
	f_meta_hb.add_theme_constant_override("separation", 12)
	f_txt_vb.add_child(f_meta_hb)

	_fact_cat = _make_label("Heart", 30, Color(0.08, 0.44, 0.56), true, HORIZONTAL_ALIGNMENT_LEFT)
	_fact_cat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f_meta_hb.add_child(_fact_cat)

	_fact_counter = _make_label("#1 / 330", 26, Color(0.32, 0.48, 0.46), true, HORIZONTAL_ALIGNMENT_RIGHT)
	f_meta_hb.add_child(_fact_counter)

	_fact_body = _make_label("", 34, Color(0.06, 0.22, 0.22), true, HORIZONTAL_ALIGNMENT_LEFT)
	_fact_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_txt_vb.add_child(_fact_body)

	var f_btn_hb := HBoxContainer.new()
	f_btn_hb.add_theme_constant_override("separation", 16)
	f_vb.add_child(f_btn_hb)

	_btn_fact_shuffle = Button.new()
	_btn_fact_shuffle.custom_minimum_size = Vector2(310, 96)
	_style_button(_btn_fact_shuffle, Color(0.16, 0.52, 0.72), Color(0.22, 0.62, 0.82), Color.WHITE, 30, 22, 14, 10)
	_btn_fact_shuffle.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_draw_and_display_fact()
	)
	f_btn_hb.add_child(_btn_fact_shuffle)

	_btn_fact_start = Button.new()
	_btn_fact_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fact_start.custom_minimum_size = Vector2(0, 96)
	_style_button(_btn_fact_start, Color(0.08, 0.68, 0.48), Color(0.12, 0.78, 0.56), Color.WHITE, 34, 22, 16, 10)
	_btn_fact_start.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
	)
	f_btn_hb.add_child(_btn_fact_start)

	# Organ Lab Permanent Upgrades Full-Screen Page
	_modal_lab = _create_fullscreen_modal_card(center)
	var lab_vb := VBoxContainer.new()
	lab_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lab_vb.add_theme_constant_override("separation", 18)
	_modal_lab.add_child(lab_vb)

	_lbl_lab_title = _make_label("Organ Lab", 48, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	lab_vb.add_child(_make_ribbon_header(_lbl_lab_title, Color(0.54, 0.24, 0.76), Color(0.36, 0.14, 0.54)))

	var coins_pill := PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.96, 0.84), 20, Color(0.92, 0.66, 0.12, 0.75), 3, 22, 14))
	lab_vb.add_child(coins_pill)
	_lbl_lab_coins = _make_label("🪙 150", 38, Color(0.56, 0.32, 0.04), true, HORIZONTAL_ALIGNMENT_CENTER)
	coins_pill.add_child(_lbl_lab_coins)

	var lab_scroll := ScrollContainer.new()
	lab_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lab_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lab_vb.add_child(lab_scroll)

	_lab_rows_vb = VBoxContainer.new()
	_lab_rows_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lab_rows_vb.add_theme_constant_override("separation", 16)
	lab_scroll.add_child(_lab_rows_vb)

	_btn_lab_close = Button.new()
	_btn_lab_close.custom_minimum_size = Vector2(0, 92)
	_style_button(_btn_lab_close, Color(0.12, 0.56, 0.44), Color(0.16, 0.66, 0.52), Color.WHITE, 34, 22)
	_btn_lab_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		if _lab_return_to_arcade_over and is_instance_valid(_modal_arcade_over):
			_lab_return_to_arcade_over = false
			_refresh_texts()
			_refresh_arcade_revive_button()
			_open_modal(_modal_arcade_over)
		else:
			_close_modals()
			_refresh_texts()
	)
	lab_vb.add_child(_btn_lab_close)

	# --- Full-Screen dr. Erta Pass Paywall Modal ---
	_modal_pass = _create_fullscreen_modal_card(center)
	var pass_vb := VBoxContainer.new()
	pass_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pass_vb.add_theme_constant_override("separation", 18)
	_modal_pass.add_child(pass_vb)

	_lbl_pass_title = _make_label("👑 dr. Erta Pass", 52, Color(0.18, 0.12, 0.42), true, HORIZONTAL_ALIGNMENT_CENTER)
	pass_vb.add_child(_lbl_pass_title)
	_lbl_pass_sub = _make_label("", 30, Color(0.24, 0.34, 0.42), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_pass_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pass_vb.add_child(_lbl_pass_sub)

	var pass_status_card := PanelContainer.new()
	pass_status_card.add_theme_stylebox_override("panel", _make_box(Color(0.98, 0.94, 0.82), 20, Color(0.90, 0.64, 0.14, 0.80), 3, 20, 16))
	pass_vb.add_child(pass_status_card)
	_lbl_pass_status = _make_label("", 28, Color(0.46, 0.24, 0.04), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_pass_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pass_status_card.add_child(_lbl_pass_status)

	var perks_card := PanelContainer.new()
	perks_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 22, Color(0.12, 0.58, 0.48, 0.45), 3, 24, 18))
	pass_vb.add_child(perks_card)
	_lbl_pass_perks = _make_label("", 28, Color(0.08, 0.30, 0.28), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_pass_perks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perks_card.add_child(_lbl_pass_perks)

	var plans_vb := VBoxContainer.new()
	plans_vb.add_theme_constant_override("separation", 16)
	pass_vb.add_child(plans_vb)

	_btn_plan_yearly = Button.new()
	_btn_plan_yearly.custom_minimum_size = Vector2(0, 132)
	_btn_plan_yearly.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_selected_pass_plan = "yearly"
		_refresh_pass_ui()
	)
	plans_vb.add_child(_btn_plan_yearly)

	_btn_plan_monthly = Button.new()
	_btn_plan_monthly.custom_minimum_size = Vector2(0, 122)
	_btn_plan_monthly.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_selected_pass_plan = "monthly"
		_refresh_pass_ui()
	)
	plans_vb.add_child(_btn_plan_monthly)

	_lbl_pass_msg = _make_label("", 26, Color(0.10, 0.44, 0.36), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_pass_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_pass_msg.visible = false
	pass_vb.add_child(_lbl_pass_msg)

	var pass_spacer := Control.new()
	pass_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pass_vb.add_child(pass_spacer)

	_btn_pass_subscribe = Button.new()
	_btn_pass_subscribe.custom_minimum_size = Vector2(0, 108)
	_style_button(_btn_pass_subscribe, Color(0.08, 0.66, 0.46), Color(0.12, 0.76, 0.54), Color.WHITE, 38, 24)
	_btn_pass_subscribe.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.purchase_plan(_selected_pass_plan)
	)
	pass_vb.add_child(_btn_pass_subscribe)

	var pass_sec_hb := HBoxContainer.new()
	pass_sec_hb.add_theme_constant_override("separation", 14)
	pass_vb.add_child(pass_sec_hb)

	_btn_pass_account = Button.new()
	_btn_pass_account.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pass_account.custom_minimum_size = Vector2(0, 86)
	_style_button(_btn_pass_account, Color(0.22, 0.18, 0.50), Color(0.30, 0.24, 0.64), Color(1.0, 0.94, 0.64), 28, 20)
	_btn_pass_account.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_account_modal()
	)
	pass_sec_hb.add_child(_btn_pass_account)

	_btn_pass_restore = Button.new()
	_btn_pass_restore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pass_restore.custom_minimum_size = Vector2(0, 86)
	_style_button(_btn_pass_restore, Color(0.16, 0.48, 0.66), Color(0.22, 0.58, 0.76), Color.WHITE, 28, 20)
	_btn_pass_restore.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.restore_purchases()
	)
	pass_sec_hb.add_child(_btn_pass_restore)

	_btn_pass_close = Button.new()
	_btn_pass_close.custom_minimum_size = Vector2(0, 84)
	_style_button(_btn_pass_close, Color(0.34, 0.42, 0.44), Color(0.42, 0.50, 0.52), Color.WHITE, 28, 20)
	_btn_pass_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		if _settings_return_to_pause:
			_open_modal(_modal_settings)
		else:
			_close_modals()
		_refresh_pass_ui()
	)
	pass_vb.add_child(_btn_pass_close)

	_lbl_pass_legal = _make_label("", 22, Color(0.38, 0.44, 0.46), false, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_pass_legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pass_vb.add_child(_lbl_pass_legal)

	# --- Full-Screen dr. Erta Account Modal (Cross-App Sync + Account Deletion) ---
	_modal_account = _create_fullscreen_modal_card(center)
	var acc_vb := VBoxContainer.new()
	acc_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	acc_vb.add_theme_constant_override("separation", 18)
	_modal_account.add_child(acc_vb)

	_lbl_acc_title = _make_label("dr. Erta Account", 48, Color(0.18, 0.12, 0.42), true, HORIZONTAL_ALIGNMENT_CENTER)
	acc_vb.add_child(_lbl_acc_title)
	_lbl_acc_sub = _make_label("", 28, Color(0.24, 0.34, 0.42), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_acc_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acc_vb.add_child(_lbl_acc_sub)

	var acc_st_card := PanelContainer.new()
	acc_st_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.96, 0.98), 18, Color(0.20, 0.46, 0.68, 0.50), 2, 18, 14))
	acc_vb.add_child(acc_st_card)
	_lbl_acc_status = _make_label("", 28, Color(0.12, 0.28, 0.42), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_acc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acc_st_card.add_child(_lbl_acc_status)

	_inp_acc_email = LineEdit.new()
	_inp_acc_email.custom_minimum_size = Vector2(0, 86)
	_inp_acc_email.add_theme_font_override("font", _font_reg)
	_inp_acc_email.add_theme_font_size_override("font_size", 30)
	_inp_acc_email.add_theme_stylebox_override("normal", _make_box(Color.WHITE, 16, Color(0.18, 0.48, 0.54, 0.65), 3, 18, 12))
	_inp_acc_email.add_theme_color_override("font_color", Color(0.08, 0.20, 0.22))
	acc_vb.add_child(_inp_acc_email)

	_inp_acc_pass = LineEdit.new()
	_inp_acc_pass.secret = true
	_inp_acc_pass.custom_minimum_size = Vector2(0, 86)
	_inp_acc_pass.add_theme_font_override("font", _font_reg)
	_inp_acc_pass.add_theme_font_size_override("font_size", 30)
	_inp_acc_pass.add_theme_stylebox_override("normal", _make_box(Color.WHITE, 16, Color(0.18, 0.48, 0.54, 0.65), 3, 18, 12))
	_inp_acc_pass.add_theme_color_override("font_color", Color(0.08, 0.20, 0.22))
	acc_vb.add_child(_inp_acc_pass)

	var acc_auth_hb := HBoxContainer.new()
	acc_auth_hb.add_theme_constant_override("separation", 14)
	acc_vb.add_child(acc_auth_hb)

	_btn_acc_signin = Button.new()
	_btn_acc_signin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_acc_signin.custom_minimum_size = Vector2(0, 92)
	_style_button(_btn_acc_signin, Color(0.08, 0.64, 0.46), Color(0.12, 0.74, 0.54), Color.WHITE, 32, 20)
	_btn_acc_signin.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.sign_in(_inp_acc_email.text, _inp_acc_pass.text)
	)
	acc_auth_hb.add_child(_btn_acc_signin)

	_btn_acc_signup = Button.new()
	_btn_acc_signup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_acc_signup.custom_minimum_size = Vector2(0, 92)
	_style_button(_btn_acc_signup, Color(0.16, 0.46, 0.72), Color(0.22, 0.56, 0.82), Color.WHITE, 32, 20)
	_btn_acc_signup.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.sign_up(_inp_acc_email.text, _inp_acc_pass.text)
	)
	acc_auth_hb.add_child(_btn_acc_signup)

	_btn_acc_reset = Button.new()
	_btn_acc_reset.custom_minimum_size = Vector2(0, 74)
	_style_button(_btn_acc_reset, Color(0.36, 0.44, 0.50), Color(0.44, 0.52, 0.58), Color.WHITE, 26, 18)
	_btn_acc_reset.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.send_password_reset(_inp_acc_email.text)
	)
	acc_vb.add_child(_btn_acc_reset)

	_btn_acc_sync = Button.new()
	_btn_acc_sync.custom_minimum_size = Vector2(0, 88)
	_style_button(_btn_acc_sync, Color(0.12, 0.58, 0.52), Color(0.18, 0.68, 0.60), Color.WHITE, 30, 20)
	_btn_acc_sync.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.restore_purchases()
	)
	acc_vb.add_child(_btn_acc_sync)

	var acc_signed_hb := HBoxContainer.new()
	acc_signed_hb.add_theme_constant_override("separation", 14)
	acc_vb.add_child(acc_signed_hb)

	_btn_acc_signout = Button.new()
	_btn_acc_signout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_acc_signout.custom_minimum_size = Vector2(0, 84)
	_style_button(_btn_acc_signout, Color(0.34, 0.42, 0.46), Color(0.42, 0.50, 0.54), Color.WHITE, 28, 18)
	_btn_acc_signout.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.sign_out()
	)
	acc_signed_hb.add_child(_btn_acc_signout)

	_btn_acc_delete = Button.new()
	_btn_acc_delete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_acc_delete.custom_minimum_size = Vector2(0, 84)
	_style_button(_btn_acc_delete, Color(0.76, 0.22, 0.22), Color(0.86, 0.28, 0.28), Color.WHITE, 28, 18)
	_btn_acc_delete.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		SubscriptionManager.delete_account()
	)
	acc_signed_hb.add_child(_btn_acc_delete)

	_lbl_acc_msg = _make_label("", 26, Color(0.10, 0.44, 0.36), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_acc_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_acc_msg.visible = false
	acc_vb.add_child(_lbl_acc_msg)

	var acc_spacer := Control.new()
	acc_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	acc_vb.add_child(acc_spacer)

	_btn_acc_close = Button.new()
	_btn_acc_close.custom_minimum_size = Vector2(0, 92)
	_style_button(_btn_acc_close, Color(0.12, 0.56, 0.44), Color(0.16, 0.66, 0.52), Color.WHITE, 34, 22)
	_btn_acc_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_open_pass_modal()
	)
	acc_vb.add_child(_btn_acc_close)

	# --- Arcade Run Complete Modal (Best Score + Wellness Coins for Organ Lab + Grace Finish) ---
	_modal_arcade_over = _create_modal_card(center, 900)
	var ao_vb := VBoxContainer.new()
	ao_vb.add_theme_constant_override("separation", 14)
	_modal_arcade_over.add_child(ao_vb)

	_lbl_arc_over_title = _make_label("Run Complete", 42, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	ao_vb.add_child(_make_ribbon_header(_lbl_arc_over_title, Color(0.14, 0.52, 0.72), Color(0.08, 0.34, 0.50)))

	_lbl_arc_over_badge = _make_label("★ NEW RECORD!", 34, Color(0.90, 0.56, 0.04), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_over_badge.visible = false
	ao_vb.add_child(_lbl_arc_over_badge)

	var ao_card := PanelContainer.new()
	ao_card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.98, 0.95), 22, Color(0.14, 0.58, 0.46, 0.48), 3, 20, 16))
	ao_vb.add_child(ao_card)
	var ao_sc_vb := VBoxContainer.new()
	ao_sc_vb.add_theme_constant_override("separation", 8)
	ao_card.add_child(ao_sc_vb)

	_lbl_arc_over_score = _make_label("", 40, Color(0.05, 0.28, 0.24), true, HORIZONTAL_ALIGNMENT_CENTER)
	ao_sc_vb.add_child(_lbl_arc_over_score)
	_lbl_arc_over_best = _make_label("", 30, Color(0.58, 0.36, 0.04), true, HORIZONTAL_ALIGNMENT_CENTER)
	ao_sc_vb.add_child(_lbl_arc_over_best)
	_lbl_arc_over_wave = _make_label("", 26, Color(0.16, 0.40, 0.38), true, HORIZONTAL_ALIGNMENT_CENTER)
	ao_sc_vb.add_child(_lbl_arc_over_wave)
	_lbl_arc_over_medal = _make_label("", 30, Color(0.76, 0.44, 0.02), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_over_medal.visible = false
	ao_sc_vb.add_child(_lbl_arc_over_medal)
	_lbl_arc_over_coins = _make_label("", 30, Color(0.48, 0.20, 0.70), true, HORIZONTAL_ALIGNMENT_CENTER)
	ao_sc_vb.add_child(_lbl_arc_over_coins)

	_lbl_arc_over_reason = _make_label("", 25, Color(0.26, 0.36, 0.36), false, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_over_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ao_vb.add_child(_lbl_arc_over_reason)

	_btn_arc_over_revive = Button.new()
	_btn_arc_over_revive.visible = false
	_btn_arc_over_revive.custom_minimum_size = Vector2(0, 88)
	_style_button(_btn_arc_over_revive, Color(0.92, 0.58, 0.08), Color(0.98, 0.68, 0.16), Color.WHITE, 30, 22)
	_btn_arc_over_revive.pressed.connect(_use_arcade_second_wind)
	ao_vb.add_child(_btn_arc_over_revive)

	_btn_arc_over_again = Button.new()
	_btn_arc_over_again.custom_minimum_size = Vector2(0, 88)
	_style_button(_btn_arc_over_again, Color(0.08, 0.66, 0.48), Color(0.12, 0.76, 0.56), Color.WHITE, 34, 22)
	_btn_arc_over_again.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		if _active_arcade_mode != "":
			start_arcade_mode(_active_arcade_mode)
	)
	ao_vb.add_child(_btn_arc_over_again)

	_btn_arc_over_lab = Button.new()
	_btn_arc_over_lab.custom_minimum_size = Vector2(0, 80)
	_style_button(_btn_arc_over_lab, Color(0.56, 0.24, 0.78), Color(0.66, 0.34, 0.88), Color.WHITE, 30, 20)
	_btn_arc_over_lab.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_lab_return_to_arcade_over = true
		_refresh_organ_lab_ui()
		_open_modal(_modal_lab)
	)
	ao_vb.add_child(_btn_arc_over_lab)

	_btn_arc_over_menu = Button.new()
	_btn_arc_over_menu.custom_minimum_size = Vector2(0, 78)
	_style_button(_btn_arc_over_menu, Color(0.28, 0.38, 0.42), Color(0.36, 0.48, 0.52), Color.WHITE, 28, 20)
	_btn_arc_over_menu.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
		show_screen("menu")
	)
	ao_vb.add_child(_btn_arc_over_menu)

	# --- 1-Page XL Illustrated Pre-Game Tutorial Modal (_modal_mode_guide) ---
	_modal_mode_guide = _create_modal_card(center, 980)
	var gd_outer_vb := VBoxContainer.new()
	gd_outer_vb.add_theme_constant_override("separation", 12)
	_modal_mode_guide.add_child(gd_outer_vb)

	_lbl_guide_title = _make_label("How to Play", 38, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_guide_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_ribbon = _make_ribbon_header(_lbl_guide_title, Color(0.12, 0.54, 0.68), Color(0.06, 0.34, 0.44))
	gd_outer_vb.add_child(_guide_ribbon)

	var gd_scroll := ScrollContainer.new()
	gd_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gd_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gd_scroll.custom_minimum_size = Vector2(0, 720)
	_modal_mode_guide.set_meta("body_scroll", gd_scroll)
	gd_outer_vb.add_child(gd_scroll)

	var gd_vb := VBoxContainer.new()
	gd_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gd_vb.add_theme_constant_override("separation", 14)
	gd_scroll.add_child(gd_vb)

	var gd_hero_card := PanelContainer.new()
	gd_hero_card.add_theme_stylebox_override("panel", _make_box(Color(0.91, 0.98, 0.95), 22, Color(0.14, 0.58, 0.46, 0.48), 3, 18, 14))
	gd_vb.add_child(gd_hero_card)
	var gd_hero_hb := HBoxContainer.new()
	gd_hero_hb.add_theme_constant_override("separation", 18)
	gd_hero_card.add_child(gd_hero_hb)
	_guide_hero_icon = TextureRect.new()
	_guide_hero_icon.custom_minimum_size = Vector2(118, 118)
	_guide_hero_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_guide_hero_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_guide_hero_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_guide_hero_icon.texture = _tex_icon
	gd_hero_hb.add_child(_guide_hero_icon)
	_lbl_guide_goal = _make_label("", 32, Color(0.05, 0.28, 0.25), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_guide_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_guide_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gd_hero_hb.add_child(_lbl_guide_goal)

	var step_colors := [
		[Color(0.95, 0.98, 1.0), Color(0.16, 0.48, 0.78, 0.52)],
		[Color(0.96, 0.95, 1.0), Color(0.50, 0.28, 0.78, 0.48)],
		[Color(0.93, 0.99, 0.95), Color(0.12, 0.64, 0.44, 0.52)]
	]
	var step_labels: Array[Label] = []
	for s_i in range(3):
		var scard := PanelContainer.new()
		scard.add_theme_stylebox_override("panel", _make_box(step_colors[s_i][0], 20, step_colors[s_i][1], 3, 20, 14))
		gd_vb.add_child(scard)
		var slbl := _make_label("", 31, Color(0.06, 0.22, 0.24), true, HORIZONTAL_ALIGNMENT_LEFT)
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		scard.add_child(slbl)
		step_labels.append(slbl)
	_lbl_guide_step1 = step_labels[0]
	_lbl_guide_step2 = step_labels[1]
	_lbl_guide_step3 = step_labels[2]

	var gd_tip_card := PanelContainer.new()
	gd_tip_card.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.96, 0.86), 20, Color(0.90, 0.64, 0.14, 0.68), 3, 20, 14))
	gd_vb.add_child(gd_tip_card)
	var gd_tip_vb := VBoxContainer.new()
	gd_tip_vb.add_theme_constant_override("separation", 6)
	gd_tip_card.add_child(gd_tip_vb)
	_lbl_guide_tip = _make_label("", 29, Color(0.42, 0.22, 0.02), true, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_guide_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gd_tip_vb.add_child(_lbl_guide_tip)
	_lbl_guide_medals = _make_label("", 28, Color(0.10, 0.44, 0.34), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_guide_medals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gd_tip_vb.add_child(_lbl_guide_medals)

	_chk_guide_skip = CheckBox.new()
	_chk_guide_skip.custom_minimum_size = Vector2(0, 56)
	_chk_guide_skip.add_theme_font_override("font", _font_bold)
	_chk_guide_skip.add_theme_font_size_override("font_size", _scale_font_px(28))
	_chk_guide_skip.set_meta("base_font_px", 28)
	_chk_guide_skip.add_theme_color_override("font_color", Color(0.10, 0.28, 0.28))
	_chk_guide_skip.add_theme_color_override("font_pressed_color", Color(0.06, 0.42, 0.32))
	gd_outer_vb.add_child(_chk_guide_skip)

	_btn_guide_start = Button.new()
	_btn_guide_start.custom_minimum_size = Vector2(0, 110)
	_style_button(_btn_guide_start, Color(0.08, 0.68, 0.46), Color(0.12, 0.78, 0.54), Color.WHITE, 38, 24)
	_btn_guide_start.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		GameManager.trigger_haptic(16)
		confirm_mode_guide()
	)
	gd_outer_vb.add_child(_btn_guide_start)

	_btn_guide_close = Button.new()
	_btn_guide_close.custom_minimum_size = Vector2(0, 74)
	_style_button(_btn_guide_close, Color(0.32, 0.42, 0.46), Color(0.40, 0.50, 0.54), Color.WHITE, 28, 18)
	_btn_guide_close.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_close_modals()
	)
	gd_outer_vb.add_child(_btn_guide_close)

	# --- Stage-by-Stage Level-Up Celebration Modal (_modal_arcade_level_up) ---
	_modal_arcade_level_up = _create_modal_card(center, 940)
	var lvup_vb := VBoxContainer.new()
	lvup_vb.add_theme_constant_override("separation", 16)
	_modal_arcade_level_up.add_child(lvup_vb)

	_lbl_arc_lvup_title = _make_label("🎉 SELAMAT! LEVEL 1 BERHASIL!", 40, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_lvup_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvup_vb.add_child(_make_ribbon_header(_lbl_arc_lvup_title, Color(0.08, 0.72, 0.46), Color(0.05, 0.48, 0.32)))

	var lvup_mascots_hb := HBoxContainer.new()
	lvup_mascots_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	lvup_mascots_hb.add_theme_constant_override("separation", 16)
	lvup_vb.add_child(lvup_mascots_hb)
	_lvup_dance_sprites.clear()
	for m_org in ["heart_happy", "brain_happy", "lungs_happy", "liver_happy", "kidneys_happy"]:
		var m_holder := Control.new()
		m_holder.custom_minimum_size = Vector2(104, 114)
		lvup_mascots_hb.add_child(m_holder)
		var m_ic := TextureRect.new()
		m_ic.custom_minimum_size = Vector2(100, 100)
		m_ic.size = Vector2(100, 100)
		m_ic.position = Vector2(2, 12)
		m_ic.pivot_offset = Vector2(50, 50)
		m_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		m_ic.texture = _tile_icons.get(m_org, _tex_icon)
		m_holder.add_child(m_ic)
		_lvup_dance_sprites.append(m_ic)

	_lbl_arc_lvup_sub = _make_label("", 28, Color(0.06, 0.36, 0.28), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_lvup_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvup_vb.add_child(_lbl_arc_lvup_sub)

	var lvup_stats_card := PanelContainer.new()
	lvup_stats_card.add_theme_stylebox_override("panel", _make_box(Color(0.95, 0.99, 0.96), 22, Color(0.16, 0.68, 0.46, 0.55), 3, 22, 16))
	lvup_vb.add_child(lvup_stats_card)
	var lvup_stats_vb := VBoxContainer.new()
	lvup_stats_vb.add_theme_constant_override("separation", 8)
	lvup_stats_card.add_child(lvup_stats_vb)

	_lbl_arc_lvup_score = _make_label("", 34, Color(0.05, 0.26, 0.22), true, HORIZONTAL_ALIGNMENT_CENTER)
	lvup_stats_vb.add_child(_lbl_arc_lvup_score)

	_lbl_arc_lvup_coins = _make_label("", 28, Color(0.74, 0.44, 0.04), true, HORIZONTAL_ALIGNMENT_CENTER)
	lvup_stats_vb.add_child(_lbl_arc_lvup_coins)

	_lbl_arc_lvup_next_desc = _make_label("", 24, Color(0.14, 0.34, 0.44), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_arc_lvup_next_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvup_stats_vb.add_child(_lbl_arc_lvup_next_desc)

	_arc_lvup_fact_card = PanelContainer.new()
	_arc_lvup_fact_card.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.97, 0.88), 20, Color(0.90, 0.68, 0.20, 0.72), 3, 20, 14))
	lvup_vb.add_child(_arc_lvup_fact_card)
	var lvup_fact_vb := VBoxContainer.new()
	lvup_fact_vb.add_theme_constant_override("separation", 6)
	_arc_lvup_fact_card.add_child(lvup_fact_vb)

	_lbl_arc_lvup_fact_title = _make_label("", 24, Color(0.56, 0.34, 0.04), true, HORIZONTAL_ALIGNMENT_LEFT)
	lvup_fact_vb.add_child(_lbl_arc_lvup_fact_title)

	_lbl_arc_lvup_fact_body = _make_label("", 24, Color(0.10, 0.22, 0.24), false, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_arc_lvup_fact_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvup_fact_vb.add_child(_lbl_arc_lvup_fact_body)

	_btn_arc_lvup_next = Button.new()
	_btn_arc_lvup_next.custom_minimum_size = Vector2(0, 96)
	_style_button(_btn_arc_lvup_next, Color(0.08, 0.68, 0.46), Color(0.12, 0.78, 0.54), Color.WHITE, 32, 24)
	_btn_arc_lvup_next.pressed.connect(_confirm_arcade_next_level)
	lvup_vb.add_child(_btn_arc_lvup_next)

	_btn_arc_lvup_menu = Button.new()
	_btn_arc_lvup_menu.custom_minimum_size = Vector2(0, 76)
	_style_button(_btn_arc_lvup_menu, Color(0.30, 0.40, 0.44), Color(0.38, 0.50, 0.54), Color.WHITE, 26, 20)
	_btn_arc_lvup_menu.pressed.connect(func():
		AudioManager.play_sfx("menu_button")
		_lvup_is_endless_chain = false
		_close_modals()
		show_screen("menu")
	)
	lvup_vb.add_child(_btn_arc_lvup_menu)


func _create_modal_card(parent: Control, width_px: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("base_modal_width", width_px)
	card.custom_minimum_size = Vector2(width_px, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.985, 0.955, 0.98), 32, Color(0.94, 0.78, 0.42, 0.85), 5, 34, 28, 22))
	card.visible = false
	parent.add_child(card)
	return card


func _create_fullscreen_modal_card(parent: Control) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("is_fullscreen_modal", true)
	card.custom_minimum_size = Vector2(1024, 1780)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.985, 0.955, 0.98), 28, Color(0.94, 0.78, 0.42, 0.88), 5, 26, 24, 18))
	card.visible = false
	parent.add_child(card)
	return card


func _all_modals() -> Array[PanelContainer]:
	return [
		_modal_pause, _modal_win, _modal_lose, _modal_settings, _modal_howto,
		_modal_credits, _modal_almanac, _modal_quests, _modal_reset_confirm,
		_modal_fact, _modal_lab, _modal_pass, _modal_account, _modal_arcade_over,
		_modal_mode_guide, _modal_arcade_level_up
	]


func _open_modal(modal: PanelContainer) -> void:
	if is_instance_valid(_board_renderer):
		var empty_chain: Array[Vector2i] = []
		_board_renderer.set_chain_preview(empty_chain, {})
	if is_instance_valid(_touch_ctrl) and _touch_ctrl.has_method("cancel_active_gesture"):
		_touch_ctrl.call("cancel_active_gesture")
	if (_current_screen == "game" or _current_screen == "arcade") and GameManager.play_state == GameManager.PlayState.SELECTING:
		GameManager.play_state = GameManager.PlayState.READY
	for m in _all_modals():
		if m != null:
			m.visible = (m == modal)
	_modal_dim.visible = true
	if _current_screen == "game":
		_touch_ctrl.set_input_enabled(false)
	elif _current_screen == "arcade":
		_set_arcade_paused(true)
	if DisplayServer.get_name() != "headless" and not GameManager.is_reduce_motion():
		modal.pivot_offset = modal.size * 0.5
		modal.scale = Vector2.ONE * 0.88
		var tw := modal.create_tween()
		tw.tween_property(modal, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_modals() -> void:
	_modal_dim.visible = false
	_settings_return_to_pause = false
	_lab_return_to_arcade_over = false
	for m in _all_modals():
		if m != null:
			m.visible = false
	if _current_screen == "game":
		if GameManager.play_state in [GameManager.PlayState.READY, GameManager.PlayState.PAUSED, GameManager.PlayState.SELECTING]:
			GameManager.play_state = GameManager.PlayState.READY
			_touch_ctrl.set_input_enabled(true)
	elif _current_screen == "arcade":
		var arc_over := bool(_active_arcade_node.get("is_game_over")) if (is_instance_valid(_active_arcade_node) and "is_game_over" in _active_arcade_node) else false
		var arc_waiting := bool(_active_arcade_node.get("awaiting_next_level")) if (is_instance_valid(_active_arcade_node) and "awaiting_next_level" in _active_arcade_node) else false
		if not arc_over and not arc_waiting and GameManager.play_state in [GameManager.PlayState.READY, GameManager.PlayState.PAUSED, GameManager.PlayState.SELECTING]:
			GameManager.play_state = GameManager.PlayState.READY
			_set_arcade_paused(false)


func show_screen(screen_name: String) -> void:
	if _current_screen == "splash" and screen_name != "splash" and is_instance_valid(_intro_player) and _intro_player.is_playing:
		_intro_player.is_playing = false
		AudioManager.stop_all_sfx()
	if _current_screen == "arcade" and screen_name != "arcade":
		_clear_active_arcade_node()
	_current_screen = screen_name
	_close_modals()
	_screen_splash.visible = (screen_name == "splash")
	if is_instance_valid(_screen_welcome):
		_screen_welcome.visible = (screen_name == "welcome")
	_screen_menu.visible = (screen_name == "menu")
	_screen_levels.visible = (screen_name == "levels")
	_screen_game.visible = (screen_name == "game")
	if is_instance_valid(_screen_arcade):
		_screen_arcade.visible = (screen_name == "arcade")
	if is_instance_valid(_ambient_biome):
		_ambient_biome.visible = (screen_name == "game" or screen_name == "arcade")
		if not _ambient_biome.visible:
			_ambient_biome.fever_active = false
			_ambient_biome.danger_active = false

	if is_instance_valid(_event_banner):
		_event_banner.visible = false

	var active_node: Control = null
	match screen_name:
		"splash":
			active_node = _screen_splash
			_bg_rect.texture = _tex_bg_splash
			GameManager.play_state = GameManager.PlayState.MENU
		"welcome":
			active_node = _screen_welcome
			_bg_rect.texture = _tex_bg_hero_avengers if _tex_bg_hero_avengers != null else _tex_bg_menu
			GameManager.play_state = GameManager.PlayState.MENU
			AudioManager.play_context_music("welcome")
			_refresh_texts()
		"menu":
			active_node = _screen_menu
			_bg_rect.texture = _tex_bg_hero_avengers if _tex_bg_hero_avengers != null else _tex_bg_menu
			GameManager.play_state = GameManager.PlayState.MENU
			AudioManager.play_context_music("menu")
			_refresh_texts()
		"levels":
			active_node = _screen_levels
			_bg_rect.texture = _get_chapter_bg(_selected_chapter)
			GameManager.play_state = GameManager.PlayState.MENU
			AudioManager.play_context_music("levels")
			_refresh_level_cards()
		"game":
			active_node = _screen_game
			var mode := str(level_def.get("mode", "campaign"))
			var bg_ch := int(level_def.get("chapter", 0))
			if bg_ch <= 0:
				if mode == "endless":
					bg_ch = ((maxi(1, int(level_def.get("wave", 1))) - 1) % 10) + 1
				else:
					bg_ch = (int(level_def.get("seed", 1)) % 10) + 1
			_bg_rect.texture = _get_chapter_bg(bg_ch)
			if is_instance_valid(_ambient_biome):
				_ambient_biome.set_biome_chapter(bg_ch)
			var is_boss := bool(level_def.get("is_boss", false))
			var ctx_mode := mode if mode in ["endless", "daily"] else "campaign"
			AudioManager.play_context_music(ctx_mode, bg_ch, is_boss)
		"arcade":
			active_node = _screen_arcade
			_bg_rect.texture = _get_chapter_bg(_arcade_biome_idx)
			if is_instance_valid(_ambient_biome):
				_ambient_biome.set_biome_chapter(_arcade_biome_idx)
			AudioManager.play_context_music(_active_arcade_mode if _active_arcade_mode != "" else "gameplay", 1, false)
			_refresh_arcade_host_static_ui()

	if is_instance_valid(active_node) and DisplayServer.get_name() != "headless" and not GameManager.is_reduce_motion():
		active_node.modulate.a = 0.0
		var tw := active_node.create_tween()
		tw.tween_property(active_node, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _clear_active_arcade_node() -> void:
	AudioManager.set_fever_music_boost(false)
	if is_instance_valid(_active_arcade_node):
		_active_arcade_node.queue_free()
	_active_arcade_node = null


func _set_arcade_paused(paused: bool) -> void:
	if paused:
		AudioManager.set_fever_music_boost(false)
		if is_instance_valid(_active_arcade_node) and _active_arcade_node.has_method("cancel_active_gesture"):
			_active_arcade_node.call("cancel_active_gesture")
	if is_instance_valid(_active_arcade_node) and _active_arcade_node.has_method("set_paused"):
		_active_arcade_node.call("set_paused", paused)


func _get_arcade_mode_title(mode_key: String) -> String:
	match mode_key:
		"block":
			return LocalizationManager.tr_key("MODE_BLOCK_TITLE")
		"swap":
			return LocalizationManager.tr_key("MODE_SWAP_TITLE")
		"shooter":
			return LocalizationManager.tr_key("MODE_SHOOTER_TITLE")
		"fit":
			return LocalizationManager.tr_key("MODE_FIT_TITLE")
		"merge":
			return LocalizationManager.tr_key("MODE_MERGE_TITLE")
		"sort":
			return LocalizationManager.tr_key("MODE_SORT_TITLE")
		"memory":
			return LocalizationManager.tr_key("MODE_MEMORY_TITLE")
	return LocalizationManager.tr_key("MODE_CHAIN_TITLE")


func _save_live_arcade_progress_on_exit() -> void:
	if _current_screen != "arcade" or _active_arcade_mode == "" or not is_instance_valid(_active_arcade_node):
		return
	var already_over := bool(_active_arcade_node.get("is_game_over")) if ("is_game_over" in _active_arcade_node) else false
	if already_over:
		return
	var live_sc := int(_active_arcade_node.get("score")) if ("score" in _active_arcade_node) else 0
	if live_sc > 0:
		SaveManager.record_arcade_score(_active_arcade_mode, live_sc)


func _cycle_arcade_biome() -> void:
	_arcade_biome_idx = (_arcade_biome_idx % 10) + 1
	_arcade_manual_biome = true
	if _current_screen == "arcade" and is_instance_valid(_bg_rect):
		_bg_rect.texture = _get_chapter_bg(_arcade_biome_idx)
	if is_instance_valid(_ambient_biome):
		_ambient_biome.set_biome_chapter(_arcade_biome_idx)
	_refresh_arcade_biome_pill()


func _refresh_arcade_biome_pill() -> void:
	if not is_instance_valid(_btn_arc_biome):
		return
	var b_idx := clampi(_arcade_biome_idx, 1, 10)
	var ch_info: Array = CHAPTER_NAMES[b_idx - 1]
	var ch_name := str(ch_info[2] if LocalizationManager.current_locale == "id" else ch_info[1])
	_btn_arc_biome.text = LocalizationManager.tr_key("ARCADE_BIOME_PILL", {"num": b_idx, "name": ch_name})


func _refresh_arcade_host_static_ui() -> void:
	if not is_instance_valid(_screen_arcade):
		return
	var cap_org := SaveManager.get_captain_organ()
	var cap_name := LocalizationManager.tr_key("ORGAN_" + cap_org.to_upper())
	_lbl_arc_title.text = "%s  •  👑 %s" % [_get_arcade_mode_title(_active_arcade_mode), cap_name]
	_lbl_arc_score_title.text = LocalizationManager.tr_key("HUD_SCORE")
	if is_instance_valid(_btn_arc_guide):
		_btn_arc_guide.text = LocalizationManager.tr_key("HUD_BTN_GUIDE")
	_btn_arc_pause.text = LocalizationManager.tr_key("BTN_PAUSE")
	_btn_arc_coins_lab.text = LocalizationManager.tr_key("ARCADE_COINS_CHIP", {"coins": SaveManager.get_wellness_coins()})
	var cur_best := SaveManager.get_arcade_best_score(_active_arcade_mode)
	var med_ic := SaveManager.get_arcade_medal_icon(SaveManager.get_arcade_medal_tier(_active_arcade_mode))
	_lbl_arc_best_val.text = ((med_ic + " ") if med_ic != "" else "") + LocalizationManager.tr_key("ARCADE_BEST", {"best": cur_best})
	_refresh_arcade_biome_pill()
	_refresh_pass_ui()
	_refresh_captain_ult_widgets()
	if is_instance_valid(_active_arcade_node) and _active_arcade_node.has_method("refresh_localized_texts"):
		_active_arcade_node.call("refresh_localized_texts")


func _trigger_captain_cheer(dur_sec: float = 0.9) -> void:
	_captain_cheer_timer = maxf(_captain_cheer_timer, dur_sec)


func _trigger_coin_fountain_to_hud(coins: int, origin_local: Vector2, target_local: Vector2, pulse_btn: Control = null) -> void:
	if not is_instance_valid(_global_vfx):
		return
	var n_coins := clampi(4 + coins / 3, 5, 14)
	_global_vfx.spawn_coin_fountain(origin_local, target_local, n_coins, func():
		if is_instance_valid(pulse_btn) and DisplayServer.get_name() != "headless" and not GameManager.is_reduce_motion():
			pulse_btn.modulate = Color(1.26, 1.18, 0.72)
			var tw_c := pulse_btn.create_tween()
			tw_c.tween_property(pulse_btn, "modulate", Color.WHITE, 0.16)
	)


func _style_captain_ult_button(btn: Button, charge: float, is_ready: bool, font_px: int) -> void:
	if not is_instance_valid(btn):
		return
	btn.disabled = not is_ready
	if is_ready:
		btn.text = LocalizationManager.tr_key("CAPTAIN_ULT_READY")
	else:
		var pct := clampi(int(round(charge * 100.0)), 0, 99)
		btn.text = LocalizationManager.tr_key("CAPTAIN_ULT_CHARGE", {"pct": pct})
	if not btn.has_meta("ult_ready_styled") or bool(btn.get_meta("ult_ready_styled")) != is_ready:
		btn.set_meta("ult_ready_styled", is_ready)
		if is_ready:
			_style_button(btn, Color(0.94, 0.56, 0.06), Color(1.0, 0.68, 0.14), Color.WHITE, font_px, 16, 10, 4)
		else:
			_style_button(btn, Color(0.18, 0.44, 0.48), Color(0.24, 0.52, 0.56), Color.WHITE, font_px, 16, 10, 4)
			btn.add_theme_stylebox_override("disabled", _make_box(Color(0.86, 0.94, 0.92, 0.96), 16, Color(0.14, 0.52, 0.46, 0.52), 2, 10, 4, 0))
			btn.add_theme_color_override("font_disabled_color", Color(0.06, 0.28, 0.26))


func _refresh_captain_ult_widgets() -> void:
	var cap_org := SaveManager.get_captain_organ()
	var cap_tex: Texture2D = _tile_icons.get(cap_org + "_happy", _tile_icons.get(cap_org, _tex_icon))
	if is_instance_valid(_chain_captain_icon):
		_chain_captain_icon.texture = cap_tex
	if is_instance_valid(_arc_captain_icon):
		_arc_captain_icon.texture = cap_tex

	if is_instance_valid(_btn_chain_captain_ult):
		var chg_c := clampf(float(progress.get("captain_charge", 0.0)), 0.0, 1.0)
		var ready_c := can_cast_chain_captain_ultimate()
		_style_captain_ult_button(_btn_chain_captain_ult, chg_c, ready_c, 23)

	if is_instance_valid(_btn_arc_captain_ult):
		var chg_a := 0.0
		var ready_a := false
		if is_instance_valid(_active_arcade_node):
			if "captain_charge" in _active_arcade_node:
				chg_a = clampf(float(_active_arcade_node.get("captain_charge")), 0.0, 1.0)
			if _active_arcade_node.has_method("can_cast_captain_ultimate"):
				ready_a = bool(_active_arcade_node.call("can_cast_captain_ultimate"))
		_style_captain_ult_button(_btn_arc_captain_ult, chg_a, ready_a, 22)


func can_cast_chain_captain_ultimate() -> bool:
	return (
		_current_screen == "game"
		and board_state != null
		and GameManager.play_state == GameManager.PlayState.READY
		and not _modal_dim.visible
		and float(progress.get("captain_charge", 0.0)) >= 0.999
	)


func cast_chain_captain_ultimate() -> Dictionary:
	if not can_cast_chain_captain_ultimate():
		return {"cast": false}
	progress["captain_charge"] = 0.0
	var cap_org := SaveManager.get_captain_organ()
	var weights: Dictionary = level_def.get("weights", {})
	var spawn_org := cap_org if int(weights.get(cap_org, 0)) > 0 else BoosterSystem._pick_target_organ(board_state, level_def, progress)

	var overloads_cleared := 0
	var plain_candidates: Array[Vector2i] = []
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			var p := Vector2i(c, r)
			var cell := board_state.get_cell(p)
			if int(cell.get("restricted_turns", 0)) > 0:
				cell["restricted_turns"] = 0
				cell["newly_restricted"] = false
			var k := str(cell.get("kind", ""))
			if k == "overload" and overloads_cleared < 4:
				board_state.set_organ(p, spawn_org, 0)
				overloads_cleared += 1
			elif k == "organ" and str(cell.get("organ", "")) != spawn_org:
				plain_candidates.append(p)

	var converted_cnt := 0
	for _i in range(mini(4, plain_candidates.size())):
		var idx := rng.randi_range(0, plain_candidates.size() - 1)
		var cp: Vector2i = plain_candidates[idx]
		plain_candidates.remove_at(idx)
		board_state.set_organ(cp, spawn_org, 0)
		converted_cnt += 1

	if not plain_candidates.is_empty():
		var b_idx := rng.randi_range(0, plain_candidates.size() - 1)
		board_state.set_special(plain_candidates[b_idx], "bloom", 1)

	board_state.ensure_playable_board(rng, 3, weights)
	if overloads_cleared > 0:
		progress["overloads_neutralized"] = int(progress.get("overloads_neutralized", 0)) + overloads_cleared
		SaveManager.increment_stat("total_overloads_cleared", overloads_cleared)

	var score_gain := 350 + overloads_cleared * 95
	progress["score"] = int(progress.get("score", 0)) + score_gain
	progress["pulse_meter"] = mini(100, int(progress.get("pulse_meter", 100)) + 15)
	progress["care_energy"] = mini(100, int(progress.get("care_energy", 0)) + 20)
	SaveManager.add_wellness_coins(16)
	progress["bonus_coins_collected"] = int(progress.get("bonus_coins_collected", 0)) + 16
	SaveManager.save_to_disk()

	var b_center := (_board_host.global_position - global_position) + _board_host.size * 0.5 if is_instance_valid(_board_host) else size * 0.5
	var hud_tgt := (_hud_panel.global_position - global_position) + Vector2(_hud_panel.size.x - 90.0, 44.0) if is_instance_valid(_hud_panel) else Vector2(size.x - 100.0, 80.0)
	_trigger_coin_fountain_to_hud(16, b_center, hud_tgt, null)

	if is_instance_valid(_board_renderer):
		_board_renderer.set_board_state(board_state, false)
	_refresh_hud()

	if LevelManager.are_objectives_complete(level_def, progress):
		var balance: Dictionary = GameManager.config.get("balance", {})
		progress["star_score"] = int(progress.get("score", 0))
		var stars := ScoreManager.calculate_stars(int(progress["star_score"]), level_def.get("star_thresholds", [1000, 2000, 3000]))
		var move_bonus := ScoreManager.calculate_move_bonus(int(progress.get("moves_left", 0)), int(balance.get("remaining_move_bonus", 50)))
		progress["score"] = int(progress.get("score", 0)) + move_bonus
		_refresh_hud()
		_finish_turn_animations({"status": "win", "stars": stars, "move_bonus": move_bonus})

	return {
		"cast": true,
		"mode": "chain",
		"organ": cap_org,
		"overloads_cleared": overloads_cleared,
		"converted": converted_cnt,
		"score_gained": score_gain
	}


func _play_captain_cutin_and_aura(mode_key: String) -> void:
	var cap_org := SaveManager.get_captain_organ()
	var spec := OrganPerks.get_captain_ultimate_spec(cap_org, mode_key)
	var org_name := LocalizationManager.tr_key("ORGAN_" + cap_org.to_upper()).to_upper()
	var title_txt := LocalizationManager.tr_key(str(spec.get("title_key", "CAPTAIN_CUTIN_TITLE")), {"organ": org_name})
	var desc_txt := LocalizationManager.tr_key(str(spec.get("desc_key", "CAPTAIN_ULT_DESC_CHAIN")))
	var accent: Color = spec.get("accent", Color(1.0, 0.86, 0.24))
	var mascot_tex: Texture2D = _tile_icons.get(cap_org + "_happy", _tile_icons.get(cap_org, _tex_icon))
	_trigger_captain_cheer(1.45)
	if is_instance_valid(_ambient_biome):
		_ambient_biome.trigger_hype_aura(1.65)
	if is_instance_valid(_global_vfx):
		var vsz := size if size.x > 100.0 else get_viewport_rect().size
		_global_vfx.spawn_captain_cutin(vsz, cap_org, title_txt, desc_txt, mascot_tex, accent)
	GameManager.trigger_haptic(45)


func cast_active_captain_ultimate() -> Dictionary:
	if _current_screen == "game":
		var res_c := cast_chain_captain_ultimate()
		if bool(res_c.get("cast", false)):
			_play_captain_cutin_and_aura("chain")
		return res_c
	elif _current_screen == "arcade" and is_instance_valid(_active_arcade_node) and _active_arcade_node.has_method("cast_captain_ultimate"):
		var res_v: Variant = _active_arcade_node.call("cast_captain_ultimate")
		var res_a: Dictionary = res_v if typeof(res_v) == TYPE_DICTIONARY else {}
		if bool(res_a.get("cast", false)):
			_play_captain_cutin_and_aura(_active_arcade_mode)
			_refresh_captain_ult_widgets()
		return res_a
	return {"cast": false}


func _on_arcade_bonus_coins_spawned(coins: int, board_pos: Vector2) -> void:
	if coins <= 0:
		return
	SaveManager.add_wellness_coins(coins)
	_trigger_captain_cheer(0.95)
	if is_instance_valid(_ambient_biome):
		_ambient_biome.trigger_hype_aura(0.95)
	if is_instance_valid(_btn_arc_coins_lab):
		_btn_arc_coins_lab.text = LocalizationManager.tr_key("ARCADE_COINS_CHIP", {"coins": SaveManager.get_wellness_coins()})
	var origin := board_pos
	if is_instance_valid(_active_arcade_node):
		origin = (_active_arcade_node.global_position - global_position) + board_pos
	var target := (_btn_arc_coins_lab.global_position - global_position) + _btn_arc_coins_lab.size * 0.5 if is_instance_valid(_btn_arc_coins_lab) else Vector2(size.x - 100.0, 130.0)
	_trigger_coin_fountain_to_hud(coins, origin, target, _btn_arc_coins_lab)


func _check_all_modes_achievement() -> void:
	if SaveManager.get_unlocked_level() < 2 and SaveManager.get_total_stars() <= 0:
		return
	for mk in SaveManager.ARCADE_MODES:
		if SaveManager.get_arcade_best_score(mk) <= 0:
			return
	SaveManager.unlock_achievement("ACH_ALL_8_MODES")


func start_arcade_mode(mode_key: String, seed_override: int = 0) -> Control:
	if has_node("/root/SubscriptionManager") and not SubscriptionManager.can_start_new_game():
		_open_pass_modal()
		return null
	if mode_key not in SaveManager.ARCADE_MODES:
		return null

	_clear_active_arcade_node()
	_active_arcade_mode = mode_key
	_current_mode = "arcade_" + mode_key
	_arcade_biome_idx = 1
	_arcade_manual_biome = false
	_arc_target_score = 0
	_arc_disp_score = 0.0

	var script_path := "res://scripts/arcade/nadi_%s_game.gd" % mode_key
	var game_script: GDScript = load(script_path)
	if game_script == null:
		return null
	var game_node: Control = game_script.new()
	game_node.name = "ActiveArcade_" + mode_key
	_arcade_host.add_child(game_node)
	game_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_active_arcade_node = game_node

	if "pause_on_level_complete" in game_node:
		game_node.set("pause_on_level_complete", true)
	if game_node.has_signal("hud_updated"):
		game_node.connect("hud_updated", _on_arcade_hud_updated)
	if game_node.has_signal("level_completed"):
		game_node.connect("level_completed", _on_arcade_level_completed)
	if game_node.has_signal("game_over"):
		game_node.connect("game_over", _on_arcade_game_over)
	if game_node.has_signal("bonus_coins_spawned"):
		game_node.connect("bonus_coins_spawned", _on_arcade_bonus_coins_spawned)

	SaveManager.record_daily_mode_played(mode_key)
	GameManager.play_state = GameManager.PlayState.READY
	show_screen("arcade")
	game_node.call("setup_game", seed_override)
	_refresh_arcade_host_static_ui()
	AudioManager.play_sfx("level_transition")
	return game_node


func _format_arcade_next_challenge_desc(mode_key: String, next_level: int, info: Dictionary) -> String:
	match mode_key:
		"block":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_BLOCK", {
				"next": next_level,
				"colors": int(info.get("next_colors", 6)),
				"toxins": int(info.get("next_toxins", 1)),
				"target": int(info.get("next_target", 1200))
			})
		"swap":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_SWAP", {
				"next": next_level,
				"moves": int(info.get("next_moves", 18)),
				"colors": int(info.get("next_colors", 6)),
				"target": int(info.get("next_target", 1600))
			})
		"shooter":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_SHOOTER", {
				"next": next_level,
				"rows": int(info.get("next_rows", 4)),
				"colors": int(info.get("next_colors", 5))
			})
		"fit":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_FIT", {
				"next": next_level,
				"lines": int(info.get("next_lines", 4)),
				"target": int(info.get("next_target", 1400)),
				"toxins": int(info.get("next_toxins", 3))
			})
		"merge":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_MERGE", {
				"next": next_level,
				"target": int(info.get("next_target", 1500))
			})
		"sort":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_SORT", {
				"next": next_level,
				"tubes": int(info.get("next_tubes", 4))
			})
		"memory":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_MEMORY", {
				"next": next_level,
				"pairs": int(info.get("next_pairs", 8)),
				"grid": str(info.get("next_grid", "4×4"))
			})
		"endless":
			return LocalizationManager.tr_key("ARCADE_NEXT_DESC_ENDLESS", {
				"next": next_level,
				"moves": int(info.get("move_reward", 7))
			})
	return ""


func _populate_level_up_fact_card(fact: Dictionary) -> void:
	if not is_instance_valid(_arc_lvup_fact_card):
		return
	if fact.is_empty():
		_arc_lvup_fact_card.visible = false
		return
	var is_id := (LocalizationManager.current_locale == "id")
	var fallback_cat := "Kesehatan" if is_id else "Health"
	var cat_str := str(fact.get("cat_id" if is_id else "cat_en", fallback_cat))
	var body_str := str(fact.get("text_id" if is_id else "text_en", ""))
	if body_str == "":
		_arc_lvup_fact_card.visible = false
		return
	_arc_lvup_fact_card.visible = true
	if is_instance_valid(_lbl_arc_lvup_fact_title):
		_lbl_arc_lvup_fact_title.text = "%s — %s" % [LocalizationManager.tr_key("FACT_TITLE"), cat_str]
	if is_instance_valid(_lbl_arc_lvup_fact_body):
		_lbl_arc_lvup_fact_body.text = body_str


func _on_arcade_level_completed(cleared_level: int, current_score: int, next_level: int, info: Dictionary) -> void:
	if not is_instance_valid(_modal_arcade_level_up):
		return
	_lvup_is_endless_chain = false
	var mode_key := str(info.get("mode", _active_arcade_mode))
	if mode_key == "":
		mode_key = _active_arcade_mode

	var rec := SaveManager.record_arcade_level_clear(mode_key, cleared_level, current_score)
	var coins_won := int(rec.get("coins_earned", 18))
	var med_tier_now := SaveManager.get_arcade_medal_tier(mode_key)
	if med_tier_now >= 1:
		SaveManager.unlock_achievement("ACH_ARCADE_MEDAL_1")
	if med_tier_now >= 3:
		SaveManager.unlock_achievement("ACH_ARCADE_GOLD_1")
	_check_all_modes_achievement()

	if has_node("/root/SubscriptionManager"):
		SubscriptionManager.on_stage_ended()

	_lbl_arc_lvup_title.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_TITLE", {"level": cleared_level})
	_lbl_arc_lvup_sub.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_SUB")
	_lbl_arc_lvup_score.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_SCORE", {"score": current_score})
	_lbl_arc_lvup_coins.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_COINS", {"coins": coins_won})
	_lbl_arc_lvup_coins.visible = (coins_won > 0)
	_lbl_arc_lvup_next_desc.text = _format_arcade_next_challenge_desc(mode_key, next_level, info)
	_btn_arc_lvup_next.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_NEXT_BTN", {"next": next_level})
	_btn_arc_lvup_menu.text = LocalizationManager.tr_key("BTN_MENU")

	var fact_to_show: Dictionary = {}
	if typeof(info.get("fact", null)) == TYPE_DICTIONARY and not (info["fact"] as Dictionary).is_empty():
		fact_to_show = info["fact"]
	elif bool(SaveManager.get_setting("show_stage_facts", true)):
		fact_to_show = MedicalFactDeck.draw_next_fact(SaveManager, rng)
	_populate_level_up_fact_card(fact_to_show)

	_refresh_arcade_host_static_ui()
	_refresh_mode_hub_cards()
	AudioManager.play_sfx("victory")
	AudioManager.play_music("victory")
	GameManager.trigger_haptic(35)
	_open_modal(_modal_arcade_level_up)
	if is_instance_valid(_global_vfx):
		var vsz := size if size.x > 100.0 else Vector2(1080, 2400)
		_global_vfx.spawn_firework_finale(Rect2(Vector2.ZERO, vsz), 5)


func _confirm_arcade_next_level() -> void:
	AudioManager.play_sfx("level_transition")
	if has_node("/root/SubscriptionManager") and not SubscriptionManager.can_start_new_game():
		_lvup_is_endless_chain = false
		_open_pass_modal()
		return

	if _lvup_is_endless_chain:
		_lvup_is_endless_chain = false
		_close_modals()
		AudioManager.play_context_music("endless", _endless_wave, bool(level_def.get("is_boss", false)))
		if is_instance_valid(_board_renderer):
			_board_renderer.show_banner(LocalizationManager.tr_key("BANNER_WAVE_CLEAR", {"wave": maxi(1, _endless_wave - 1)}), Color(0.24, 0.96, 0.62))
		GameManager.play_state = GameManager.PlayState.READY
		if is_instance_valid(_touch_ctrl):
			_touch_ctrl.set_input_enabled(true)
		_refresh_hud()
		return

	if is_instance_valid(_active_arcade_node) and "awaiting_next_level" in _active_arcade_node:
		_active_arcade_node.set("awaiting_next_level", false)
	_close_modals()
	AudioManager.play_context_music(_active_arcade_mode if _active_arcade_mode != "" else "gameplay", 1, false)
	if is_instance_valid(_active_arcade_node) and _active_arcade_node.has_method("advance_to_next_level"):
		_active_arcade_node.call("advance_to_next_level")
	_refresh_arcade_host_static_ui()
	_refresh_mode_hub_cards()


func _on_arcade_hud_updated(sc: int, wave_or_level: int, sub_label: String, prog_ratio: float) -> void:
	_arc_target_score = sc
	if is_instance_valid(_lbl_arc_score_val):
		if DisplayServer.get_name() == "headless" or GameManager.is_reduce_motion() or sc <= 0:
			_arc_disp_score = float(sc)
			_lbl_arc_score_val.text = str(sc)
			_lbl_arc_score_val.modulate = Color.WHITE
		elif float(sc) - _arc_disp_score >= 140.0:
			_lbl_arc_score_val.modulate = Color(1.18, 0.96, 0.28)
	if is_instance_valid(_lbl_arc_best_val):
		var saved_best := SaveManager.get_arcade_best_score(_active_arcade_mode)
		var live_best := maxi(saved_best, sc)
		var live_med := SaveManager.get_arcade_medal_icon(SaveManager.compute_medal_tier_for_score(_active_arcade_mode, live_best))
		_lbl_arc_best_val.text = ((live_med + " ") if live_med != "" else "") + LocalizationManager.tr_key("ARCADE_BEST", {"best": live_best})
	if is_instance_valid(_lbl_arc_sub_status):
		_lbl_arc_sub_status.text = sub_label
	if is_instance_valid(_arc_progress_bar):
		_arc_progress_bar.value = clampf(prog_ratio, 0.0, 1.0)
	if is_instance_valid(_btn_arc_coins_lab):
		_btn_arc_coins_lab.text = LocalizationManager.tr_key("ARCADE_COINS_CHIP", {"coins": SaveManager.get_wellness_coins()})
	_refresh_captain_ult_widgets()

	if not _arcade_manual_biome:
		var target_biome := ((maxi(1, wave_or_level) - 1) % 10) + 1
		if target_biome != _arcade_biome_idx:
			_arcade_biome_idx = target_biome
			if _current_screen == "arcade" and is_instance_valid(_bg_rect):
				_bg_rect.texture = _get_chapter_bg(_arcade_biome_idx)
			if is_instance_valid(_ambient_biome):
				_ambient_biome.set_biome_chapter(_arcade_biome_idx)
			_refresh_arcade_biome_pill()
	if _current_screen == "arcade":
		var is_boss_wave := (wave_or_level > 0 and wave_or_level % 5 == 0)
		AudioManager.play_context_music(_active_arcade_mode if _active_arcade_mode != "" else "gameplay", maxi(1, wave_or_level), is_boss_wave)


func _refresh_arcade_revive_button() -> void:
	if not is_instance_valid(_btn_arc_over_revive):
		return
	var can_revive := (
		is_instance_valid(_active_arcade_node)
		and _active_arcade_node.has_method("apply_second_wind")
		and not bool(_active_arcade_node.get("second_wind_used"))
	)
	_btn_arc_over_revive.visible = can_revive
	if not can_revive:
		return
	var charms := SaveManager.get_sanctuary_charms()
	var coins := SaveManager.get_wellness_coins()
	if charms > 0:
		_btn_arc_over_revive.disabled = false
		_btn_arc_over_revive.text = LocalizationManager.tr_key("ARCADE_BTN_REVIVE_CHARM", {"charms": charms})
		_style_button(_btn_arc_over_revive, Color(0.92, 0.58, 0.08), Color(0.98, 0.68, 0.16), Color.WHITE, 30, 22)
	elif coins >= 100:
		_btn_arc_over_revive.disabled = false
		_btn_arc_over_revive.text = LocalizationManager.tr_key("ARCADE_BTN_REVIVE_COINS", {"cost": 100})
		_style_button(_btn_arc_over_revive, Color(0.86, 0.50, 0.10), Color(0.94, 0.60, 0.18), Color.WHITE, 30, 22)
	else:
		_btn_arc_over_revive.disabled = true
		_btn_arc_over_revive.text = LocalizationManager.tr_key("ARCADE_BTN_REVIVE_LOCKED")
		_style_button(_btn_arc_over_revive, Color(0.66, 0.72, 0.72), Color(0.66, 0.72, 0.72), Color(0.28, 0.34, 0.34), 28, 22)


func _use_arcade_second_wind() -> void:
	if not is_instance_valid(_active_arcade_node) or not _active_arcade_node.has_method("apply_second_wind"):
		return
	if bool(_active_arcade_node.get("second_wind_used")):
		return
	var paid := SaveManager.spend_second_wind_cost(100)
	if paid == "":
		AudioManager.play_sfx("invalid_path", 1.0, -3.0)
		return
	if bool(_active_arcade_node.call("apply_second_wind")):
		_close_modals()
		GameManager.play_state = GameManager.PlayState.READY
		if _active_arcade_node.has_method("set_paused"):
			_active_arcade_node.call("set_paused", false)
		_refresh_arcade_host_static_ui()
		_refresh_texts()


func _on_arcade_game_over(final_score: int, wave_reached: int, reason_key: String, stats: Dictionary) -> void:
	AudioManager.set_fever_music_boost(false)
	GameManager.play_state = GameManager.PlayState.LOSE
	var rec := SaveManager.record_arcade_score(_active_arcade_mode, final_score)
	var fever_cnt := maxi(0, int(stats.get("fever_triggers", 0)))
	var fever_bonus_coins := mini(30, fever_cnt * 6)
	if fever_bonus_coins > 0:
		SaveManager.add_wellness_coins(fever_bonus_coins)

	if fever_cnt > 0:
		SaveManager.unlock_achievement("ACH_FEVER_1")
	var med_tier_now := int(rec.get("medal_tier", 0))
	if med_tier_now >= 1:
		SaveManager.unlock_achievement("ACH_ARCADE_MEDAL_1")
	if med_tier_now >= 3:
		SaveManager.unlock_achievement("ACH_ARCADE_GOLD_1")
	if int(stats.get("bosses_defeated", 0)) >= 3:
		SaveManager.unlock_achievement("ACH_BOSS_MEM_3")
	if int(stats.get("highest_tier", 0)) >= 7:
		SaveManager.unlock_achievement("ACH_MERGE_GOLD")
	_check_all_modes_achievement()

	var chains_add := maxi(
		1 if final_score > 0 else 0,
		int(stats.get("total_swaps", 0))
		+ int(stats.get("shots_fired", 0))
		+ int(stats.get("pieces_placed", 0))
		+ int(stats.get("total_merges", 0))
		+ int(stats.get("pairs_matched", 0))
		+ int(stats.get("organs_cleared", 0)) / 3
		+ maxi(0, wave_reached - 1) * 2
	)
	var loops_add := (
		fever_cnt
		+ int(stats.get("specials_triggered", 0))
		+ int(stats.get("lines_cleared", 0)) / 2
		+ (1 if int(stats.get("highest_tier", 0)) >= 5 else 0)
		+ maxi(0, wave_reached - 1)
	)
	var healthy_add := (
		int(stats.get("healthy_triggered", 0))
		+ int(stats.get("catalysts_used", 0))
		+ int(stats.get("healthy_heals", 0))
		+ fever_cnt
	)
	var overloads_add := (
		int(stats.get("toxins_cleared", 0))
		+ int(stats.get("bosses_defeated", 0))
	)
	SaveManager.record_arcade_activity(chains_add, loops_add, healthy_add, overloads_add)

	if has_node("/root/SubscriptionManager"):
		SubscriptionManager.on_stage_ended()

	var mode_title := _get_arcade_mode_title(_active_arcade_mode)
	_lbl_arc_over_title.text = LocalizationManager.tr_key("ARCADE_OVER_TITLE", {"mode": mode_title})
	var is_new_best := bool(rec.get("is_new_best", false))
	_lbl_arc_over_badge.visible = is_new_best
	_lbl_arc_over_badge.text = LocalizationManager.tr_key("ARCADE_NEW_BEST")
	var best_med_ic := SaveManager.get_arcade_medal_icon(int(rec.get("medal_tier", 0)))
	_lbl_arc_over_score.text = LocalizationManager.tr_key("WIN_SCORE", {"score": final_score})
	_lbl_arc_over_best.text = ((best_med_ic + " ") if best_med_ic != "" else "") + LocalizationManager.tr_key("ARCADE_BEST", {"best": int(rec.get("best_score", final_score))})
	_lbl_arc_over_wave.text = LocalizationManager.tr_key("ARCADE_OVER_WAVE", {"wave": wave_reached})
	var new_med := int(rec.get("new_medal_tier", 0))
	if is_instance_valid(_lbl_arc_over_medal):
		_lbl_arc_over_medal.visible = (new_med > 0)
		if new_med > 0:
			_lbl_arc_over_medal.text = LocalizationManager.tr_key("ARCADE_MEDAL_UNLOCKED", {
				"medal": SaveManager.get_arcade_medal_icon(new_med),
				"coins": int(rec.get("medal_coins", 0)),
				"charms": int(rec.get("medal_charms", 1))
			})
	var coins_won := int(rec.get("coins_earned", 0)) + fever_bonus_coins
	var feat_tag := ("  🔥 1.5×") if bool(rec.get("featured_bonus", false)) else ""
	_lbl_arc_over_coins.text = LocalizationManager.tr_key("ARCADE_COINS_EARNED", {"coins": coins_won}) + feat_tag
	_lbl_arc_over_coins.visible = (coins_won > 0)
	_lbl_arc_over_reason.text = LocalizationManager.tr_key(reason_key) if reason_key != "" else ""
	_btn_arc_over_again.text = LocalizationManager.tr_key("ARCADE_BTN_PLAY_AGAIN")
	_btn_arc_over_lab.text = LocalizationManager.tr_key("ARCADE_BTN_OPEN_LAB")
	_btn_arc_over_menu.text = LocalizationManager.tr_key("BTN_MENU")
	_refresh_arcade_revive_button()

	_refresh_texts()
	_open_modal(_modal_arcade_over)


func start_level(level_id: int) -> void:
	if has_node("/root/SubscriptionManager") and not SubscriptionManager.can_start_new_game():
		_open_pass_modal()
		return
	var lv := level_manager.get_level(level_id)
	if lv.is_empty():
		return
	_current_mode = "campaign"
	GameManager.current_level_id = level_id
	_selected_chapter = clampi(1 + (level_id - 1) / 10, 1, 10)
	_begin_loaded_level(lv)


func start_endless_mode() -> void:
	if has_node("/root/SubscriptionManager") and not SubscriptionManager.can_start_new_game():
		_open_pass_modal()
		return
	_current_mode = "endless"
	_endless_wave = 1
	var lv := LevelManager.build_endless_wave_def(_endless_wave, 80000)
	_begin_loaded_level(lv)


func start_daily_challenge() -> void:
	if has_node("/root/SubscriptionManager") and not SubscriptionManager.can_start_new_game():
		_open_pass_modal()
		return
	_current_mode = "daily"
	var dt := Time.get_date_dict_from_system()
	var lv := LevelManager.build_daily_level(dt)
	_begin_loaded_level(lv)


func _set_difficulty(diff: String) -> void:
	AudioManager.play_sfx("menu_button")
	BoardState.set_difficulty_grid(diff)
	SaveManager.set_setting("difficulty", BoardState.current_difficulty)
	_refresh_difficulty_buttons()


func _refresh_difficulty_buttons() -> void:
	var cur := BoardState.current_difficulty
	var specs := [
		[_btn_diff_easy, "easy", Color(0.09, 0.64, 0.46)],
		[_btn_diff_medium, "medium", Color(0.14, 0.52, 0.74)],
		[_btn_diff_hard, "hard", Color(0.88, 0.44, 0.14)]
	]
	for item in specs:
		var btn: Button = item[0]
		if btn == null:
			continue
		var code: String = item[1]
		var active_col: Color = item[2]
		var is_sel := (cur == code)
		var bg := active_col if is_sel else Color(0.14, 0.28, 0.34)
		var fg := Color.WHITE if is_sel else Color(0.82, 0.92, 0.90)
		_style_button(btn, bg, bg.lightened(0.10), fg, 27, 14, 8, 4)


func _get_mode_meta(mode_key: String) -> Dictionary:
	match mode_key:
		"chain":
			return {"num": 1, "icon": "heart_happy", "prefix": "CHAIN", "title_key": "MODE_CHAIN_TITLE", "sub_key": "MODE_CHAIN_SUB", "col": Color(0.07, 0.66, 0.44)}
		"block":
			return {"num": 2, "icon": "care", "prefix": "BLOCK", "title_key": "MODE_BLOCK_TITLE", "sub_key": "MODE_BLOCK_SUB", "col": Color(0.14, 0.48, 0.82)}
		"swap":
			return {"num": 3, "icon": "stomach_happy", "prefix": "SWAP", "title_key": "MODE_SWAP_TITLE", "sub_key": "MODE_SWAP_SUB", "col": Color(0.80, 0.22, 0.50)}
		"shooter":
			return {"num": 4, "icon": "lungs_happy", "prefix": "SHOOTER", "title_key": "MODE_SHOOTER_TITLE", "sub_key": "MODE_SHOOTER_SUB", "col": Color(0.88, 0.42, 0.12)}
		"fit":
			return {"num": 5, "icon": "muscle_happy", "prefix": "FIT", "title_key": "MODE_FIT_TITLE", "sub_key": "MODE_FIT_SUB", "col": Color(0.08, 0.58, 0.62)}
		"merge":
			return {"num": 6, "icon": "liver_happy", "prefix": "MERGE", "title_key": "MODE_MERGE_TITLE", "sub_key": "MODE_MERGE_SUB", "col": Color(0.76, 0.56, 0.08)}
		"sort":
			return {"num": 7, "icon": "kidneys_happy", "prefix": "SORT", "title_key": "MODE_SORT_TITLE", "sub_key": "MODE_SORT_SUB", "col": Color(0.24, 0.34, 0.78)}
		"memory":
			return {"num": 8, "icon": "brain_happy", "prefix": "MEMORY", "title_key": "MODE_MEMORY_TITLE", "sub_key": "MODE_MEMORY_SUB", "col": Color(0.58, 0.24, 0.78)}
	return {"num": 1, "icon": "heart_happy", "prefix": "CHAIN", "title_key": "MODE_CHAIN_TITLE", "sub_key": "MODE_CHAIN_SUB", "col": Color(0.07, 0.66, 0.44)}


func _refresh_mode_hub_cards() -> void:
	var unlocked := SaveManager.get_unlocked_level()
	var featured := SaveManager.get_featured_mode_for_date()
	for mkey_raw in SaveManager.ALL_GAME_MODES:
		var mkey := str(mkey_raw)
		if not _mode_card_labels.has(mkey):
			continue
		var entry: Dictionary = _mode_card_labels[mkey]
		var meta := _get_mode_meta(mkey)
		var lbl_t: Label = entry["title"]
		var lbl_s: Label = entry["sub"]
		var feat_pill: Control = entry.get("feat_pill", null)
		var feat_lbl: Label = entry.get("feat_lbl", null)
		if is_instance_valid(feat_pill):
			feat_pill.visible = (mkey == featured)
		if is_instance_valid(feat_lbl):
			feat_lbl.text = LocalizationManager.tr_key("MENU_FEATURED_TAG")
		if is_instance_valid(lbl_t):
			lbl_t.text = LocalizationManager.tr_key(str(meta["title_key"]))
		if is_instance_valid(lbl_s):
			if mkey == "chain":
				lbl_s.text = LocalizationManager.tr_key("MODE_CHAIN_SUB", {"level": unlocked})
			else:
				var best_sc := SaveManager.get_arcade_best_score(mkey)
				var best_lv := SaveManager.get_arcade_best_level(mkey)
				var med_tier := SaveManager.get_arcade_medal_tier(mkey)
				var med_ic := SaveManager.get_arcade_medal_icon(med_tier)
				var prefix_ic := (med_ic + " ") if med_ic != "" else ""
				if best_lv >= 2:
					lbl_s.text = prefix_ic + LocalizationManager.tr_key("MODE_ARCADE_SUB_LVL", {"level": best_lv, "best": best_sc})
				else:
					lbl_s.text = prefix_ic + LocalizationManager.tr_key(str(meta["sub_key"]), {"best": best_sc})


func request_start_game_mode(mode_key: String) -> void:
	if has_node("/root/SubscriptionManager") and not SubscriptionManager.can_start_new_game():
		_open_pass_modal()
		return
	var skip_guide := bool(SaveManager.get_setting("skip_guide_" + mode_key, false))
	if not skip_guide and is_instance_valid(_modal_mode_guide):
		open_mode_guide(mode_key, true)
		return
	_launch_game_mode_now(mode_key)


func _launch_game_mode_now(mode_key: String) -> void:
	if mode_key == "chain":
		start_level(SaveManager.get_unlocked_level())
	else:
		start_arcade_mode(mode_key)


func open_mode_guide(mode_key: String, launch_on_confirm: bool = false) -> void:
	if not is_instance_valid(_modal_mode_guide):
		if launch_on_confirm:
			_launch_game_mode_now(mode_key)
		return
	_populate_mode_guide(mode_key, launch_on_confirm)
	_open_modal(_modal_mode_guide)


func _populate_mode_guide(mode_key: String, launch_on_confirm: bool) -> void:
	_guide_mode_key = mode_key
	_guide_launch_on_confirm = launch_on_confirm
	var meta := _get_mode_meta(mode_key)
	var pfx := str(meta["prefix"])
	var mode_title := LocalizationManager.tr_key(str(meta["title_key"]))
	var col: Color = meta["col"]

	if is_instance_valid(_guide_ribbon):
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = col.darkened(0.28)
		sb.set_border_width_all(3)
		sb.border_width_bottom = 6
		sb.set_corner_radius_all(22)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 12
		sb.content_margin_bottom = 12
		_guide_ribbon.add_theme_stylebox_override("panel", sb)

	_lbl_guide_title.text = LocalizationManager.tr_key("GUIDE_MODAL_TITLE", {"num": int(meta["num"]), "mode": mode_title})
	_guide_hero_icon.texture = _tile_icons.get(str(meta["icon"]), _tex_icon)
	_lbl_guide_goal.text = LocalizationManager.tr_key("GUIDE_%s_GOAL" % pfx)
	_lbl_guide_step1.text = LocalizationManager.tr_key("GUIDE_%s_STEP1" % pfx)
	_lbl_guide_step2.text = LocalizationManager.tr_key("GUIDE_%s_STEP2" % pfx)
	_lbl_guide_step3.text = LocalizationManager.tr_key("GUIDE_%s_STEP3" % pfx)
	_lbl_guide_tip.text = LocalizationManager.tr_key("GUIDE_%s_TIP" % pfx)

	if mode_key == "chain":
		_lbl_guide_medals.text = LocalizationManager.tr_key("GUIDE_CHAIN_TARGETS")
	else:
		var tgts := SaveManager.get_arcade_medal_targets(mode_key)
		_lbl_guide_medals.text = LocalizationManager.tr_key("GUIDE_MEDAL_TARGETS", {
			"b": int(tgts[0]),
			"s": int(tgts[1]),
			"g": int(tgts[2])
		})

	_chk_guide_skip.visible = launch_on_confirm
	_chk_guide_skip.text = LocalizationManager.tr_key("GUIDE_SKIP_NEXT")
	_chk_guide_skip.set_pressed_no_signal(bool(SaveManager.get_setting("skip_guide_" + mode_key, false)))
	_btn_guide_start.text = LocalizationManager.tr_key("GUIDE_BTN_START" if launch_on_confirm else "GUIDE_BTN_RESUME")
	_btn_guide_close.visible = launch_on_confirm
	_btn_guide_close.text = LocalizationManager.tr_key("BTN_BACK")


func confirm_mode_guide() -> void:
	var mkey := _guide_mode_key
	var do_launch := _guide_launch_on_confirm
	if do_launch and is_instance_valid(_chk_guide_skip):
		SaveManager.set_setting("skip_guide_" + mkey, _chk_guide_skip.button_pressed)
	_close_modals()
	if do_launch and mkey != "":
		if mkey == "chain":
			_skip_next_fact_popup = true
		_launch_game_mode_now(mkey)


func _scale_level_for_difficulty(raw_lv: Dictionary) -> Dictionary:
	var lv := raw_lv.duplicate(true)
	var diff := BoardState.current_difficulty
	if diff == "hard":
		# v4.2.0: Hard plays on the larger 7x12 board, so collect targets grow x1.25 to stay harder than Medium
		var h_objs: Dictionary = lv.get("objectives", {})
		if h_objs.has("collect"):
			var h_col: Dictionary = h_objs["collect"]
			for ho in h_col.keys():
				h_col[ho] = int(round(float(h_col[ho]) * 1.25))
		return lv
	var move_bonus := 4 if diff == "easy" else 2
	lv["moves"] = int(lv.get("moves", 16)) + move_bonus
	var mult := 0.75 if diff == "easy" else 0.90
	# v4.2.0: star thresholds follow the same difficulty scaling as the objectives
	var st_src: Array = lv.get("star_thresholds", [])
	if st_src.size() >= 3:
		var st_scaled: Array = []
		for sv in st_src:
			st_scaled.append(maxi(100, int(round(float(sv) * mult / 50.0)) * 50))
		lv["star_thresholds"] = st_scaled
	var objs: Dictionary = lv.get("objectives", {})
	if objs.has("collect"):
		var col_req: Dictionary = objs["collect"]
		for o in col_req.keys():
			col_req[o] = maxi(3, int(round(float(col_req[o]) * mult)))
	if objs.has("score"):
		objs["score"] = maxi(300, int(round(float(objs["score"]) * mult / 50.0)) * 50)
	if objs.has("activate_care"):
		objs["activate_care"] = maxi(1, int(round(float(objs["activate_care"]) * mult)))
	if objs.has("neutralize_overload"):
		objs["neutralize_overload"] = maxi(1, int(round(float(objs["neutralize_overload"]) * mult)))
	if objs.has("long_chains"):
		objs["long_chains"] = maxi(1, int(round(float(objs["long_chains"]) * mult)))
	return lv


func _begin_loaded_level(raw_lv: Dictionary) -> void:
	var was_skip_fact := _skip_next_fact_popup
	_skip_next_fact_popup = false
	BoardState.set_difficulty_grid(str(SaveManager.get_setting("difficulty", BoardState.current_difficulty)))
	var lv := _scale_level_for_difficulty(raw_lv)
	level_def = lv
	rng.seed = int(lv.get("seed", 1001))
	board_state = LevelManager.build_board_for_level(lv, rng)
	progress = LevelManager.create_initial_progress(lv)
	progress["organ_upgrades"] = SaveManager.data.get("organ_upgrades", {}).duplicate(true)
	progress["captain_organ"] = SaveManager.get_captain_organ()
	progress["captain_charge"] = 0.0
	progress["bonus_coins_collected"] = 0
	_chain_target_score = 0
	_chain_disp_score = 0.0
	SaveManager.record_daily_mode_played("chain")

	show_screen("game")
	var is_tut := str(lv.get("tutorial_key", "")) != ""
	_board_renderer.set_board_state(board_state, is_tut)
	_touch_ctrl.set_board_state(board_state)
	GameManager.play_state = GameManager.PlayState.READY
	_touch_ctrl.set_input_enabled(true)
	_last_warning_active = false
	_last_live_stars = 0
	if is_instance_valid(_board_renderer):
		_board_renderer.set_fever_active(false)
	_refresh_hud()
	_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_IDLE")
	_lbl_preview.add_theme_color_override("font_color", Color(0.08, 0.30, 0.28))
	AudioManager.play_sfx("level_transition")
	var want_facts := bool(SaveManager.get_setting("show_stage_facts", true))
	var already_starred := (_current_mode == "campaign" and SaveManager.get_level_stars(GameManager.current_level_id) > 0)
	if DisplayServer.get_name() != "headless" and want_facts and not was_skip_fact and not already_starred:
		_show_medical_fact_modal()


func _show_medical_fact_modal() -> void:
	if not is_instance_valid(_modal_fact):
		return
	_draw_and_display_fact()
	_open_modal(_modal_fact)


func _draw_and_display_fact() -> void:
	var fact := MedicalFactDeck.draw_next_fact(SaveManager)
	if fact.is_empty():
		return
	_current_fact = fact
	_display_fact(fact)


func _display_fact(fact: Dictionary) -> void:
	if fact.is_empty():
		return
	var org := str(fact.get("organ", "heart"))
	var is_id := (LocalizationManager.current_locale == "id")
	var tex: Texture2D = _tile_icons.get(org + "_happy", _tile_icons.get(org, _tex_icon))
	if is_instance_valid(_lbl_fact_title):
		_lbl_fact_title.text = LocalizationManager.tr_key("FACT_TITLE")
	if is_instance_valid(_fact_art):
		_fact_art.texture = tex
	if is_instance_valid(_fact_cat):
		var fallback_cat := "Kesehatan" if is_id else "Health"
		_fact_cat.text = str(fact.get("cat_id" if is_id else "cat_en", fallback_cat))
	if is_instance_valid(_fact_counter):
		var total := MedicalFactDeck.get_fact_count()
		var fid := int(fact.get("id", 1))
		_fact_counter.text = "#%d / %d" % [fid, total]
	if is_instance_valid(_fact_body):
		_fact_body.text = str(fact.get("text_id" if is_id else "text_en", ""))
	if is_instance_valid(_btn_fact_shuffle):
		_btn_fact_shuffle.text = LocalizationManager.tr_key("FACT_SHUFFLE")
	if is_instance_valid(_btn_fact_start):
		_btn_fact_start.text = LocalizationManager.tr_key("FACT_START")


func _refresh_organ_lab_ui() -> void:
	if not is_instance_valid(_lab_rows_vb):
		return
	_lbl_lab_title.text = LocalizationManager.tr_key("LAB_TITLE")
	var coins := SaveManager.get_wellness_coins()
	_lbl_lab_coins.text = LocalizationManager.tr_key("LAB_COINS", {"coins": coins})
	_btn_lab_close.text = LocalizationManager.tr_key("BTN_CLOSE")

	for ch in _lab_rows_vb.get_children():
		ch.queue_free()

	var cur_captain := SaveManager.get_captain_organ()
	var cap_banner := PanelContainer.new()
	cap_banner.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.96, 0.84), 22, Color(0.92, 0.66, 0.14, 0.85), 3, 20, 14))
	var cap_lbl := _make_label(LocalizationManager.tr_key("LAB_CAPTAIN_BANNER", {
		"organ": LocalizationManager.tr_key("ORGAN_" + cur_captain.to_upper())
	}), 28, Color(0.48, 0.28, 0.04), true, HORIZONTAL_ALIGNMENT_CENTER)
	cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_banner.add_child(cap_lbl)
	_lab_rows_vb.add_child(cap_banner)

	for org in BoardState.ORGANS:
		var lv := SaveManager.get_organ_level(org)
		var cost := SaveManager.get_organ_upgrade_cost(org)
		var is_captain := (org == cur_captain)
		var eff_tier := OrganPerks.get_effective_tier(org, SaveManager.data.get("organ_upgrades", {}), cur_captain)
		var bonus_pct := int(round(eff_tier * 8.0))
		var is_max := (cost <= 0)
		var can_buy := (not is_max) and (coins >= cost)

		var row_card := PanelContainer.new()
		var bg_c := Color(1.0, 0.97, 0.88) if is_captain else (Color(0.92, 0.98, 0.95) if lv >= 5 else Color(0.95, 0.98, 0.97))
		var bd_c := Color(0.94, 0.66, 0.12, 0.92) if is_captain else (Color(0.12, 0.66, 0.48, 0.65) if lv >= 5 else Color(0.16, 0.50, 0.48, 0.38))
		row_card.add_theme_stylebox_override("panel", _make_box(bg_c, 22, bd_c, 3, 18, 14))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		row_card.add_child(hb)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(124, 124)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tile_icons.get(org + "_happy", _tile_icons.get(org, _tex_icon))
		hb.add_child(ic)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_vb.add_theme_constant_override("separation", 6)
		hb.add_child(info_vb)

		var o_name := LocalizationManager.tr_key("ORGAN_" + org.to_upper())
		var crown_pfx := "👑 " if is_captain else ""
		info_vb.add_child(_make_label("%s%s  •  Lv.%d/5" % [crown_pfx, o_name, lv], 34, Color(0.06, 0.28, 0.26), true))
		var perk_txt := LocalizationManager.tr_key(OrganPerks.get_perk_summary_key(org))
		var perk_lbl := _make_label(perk_txt, 25, Color(0.38, 0.20, 0.56) if is_captain else Color(0.16, 0.38, 0.42), true)
		perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(perk_lbl)
		info_vb.add_child(_make_label(LocalizationManager.tr_key("LAB_BONUS", {"pct": bonus_pct}), 26, Color(0.12, 0.50, 0.36), true))

		var act_vb := VBoxContainer.new()
		act_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_vb.add_theme_constant_override("separation", 8)
		hb.add_child(act_vb)

		var cap_btn := Button.new()
		cap_btn.custom_minimum_size = Vector2(246, 62)
		cap_btn.disabled = is_captain
		if is_captain:
			cap_btn.text = LocalizationManager.tr_key("LAB_BTN_CAPTAIN_ACTIVE")
			_style_button(cap_btn, Color(0.88, 0.58, 0.08), Color(0.88, 0.58, 0.08), Color.WHITE, 25, 16)
		else:
			cap_btn.text = LocalizationManager.tr_key("LAB_BTN_SET_CAPTAIN")
			_style_button(cap_btn, Color(0.14, 0.50, 0.68), Color(0.20, 0.60, 0.78), Color.WHITE, 25, 16)

		var up_btn := Button.new()
		up_btn.custom_minimum_size = Vector2(246, 76)
		up_btn.disabled = not can_buy
		if is_max:
			up_btn.text = LocalizationManager.tr_key("LAB_MAX")
			_style_button(up_btn, Color(0.12, 0.64, 0.42), Color(0.12, 0.64, 0.42), Color.WHITE, 27, 16)
		elif can_buy:
			up_btn.text = LocalizationManager.tr_key("LAB_UPGRADE", {"cost": cost})
			_style_button(up_btn, Color(0.56, 0.24, 0.78), Color(0.66, 0.34, 0.88), Color.WHITE, 27, 16)
		else:
			up_btn.text = LocalizationManager.tr_key("LAB_UPGRADE", {"cost": cost})
			_style_button(up_btn, Color(0.76, 0.80, 0.80), Color(0.76, 0.80, 0.80), Color(0.32, 0.38, 0.38), 26, 16)

		var org_id := org
		cap_btn.pressed.connect(func():
			if SaveManager.set_captain_organ(org_id):
				AudioManager.play_sfx("ability_cast", 1.08)
				GameManager.trigger_haptic(16)
				if not progress.is_empty():
					progress["captain_organ"] = org_id
				_refresh_organ_lab_ui()
				_refresh_hud()
				_refresh_arcade_host_static_ui()
		)
		up_btn.pressed.connect(func():
			if SaveManager.upgrade_organ(org_id):
				AudioManager.play_sfx("star_pop", 1.12)
				GameManager.trigger_haptic(20)
				if not progress.is_empty():
					progress["organ_upgrades"] = SaveManager.data.get("organ_upgrades", {}).duplicate(true)
				_refresh_organ_lab_ui()
		)
		act_vb.add_child(cap_btn)
		act_vb.add_child(up_btn)
		_lab_rows_vb.add_child(row_card)


func _play_sfx_delayed(sfx_name: String, delay_sec: float, pitch_scale: float = 1.0, vol_db: float = 0.0) -> void:
	if delay_sec <= 0.0 or DisplayServer.get_name() == "headless":
		AudioManager.play_sfx(sfx_name, pitch_scale, vol_db)
		return
	var timer := get_tree().create_timer(delay_sec)
	timer.timeout.connect(func():
		AudioManager.play_sfx(sfx_name, pitch_scale, vol_db)
	)


func _unlock_and_announce(ach_id: String) -> void:
	if SaveManager.unlock_achievement(ach_id):
		var full := LocalizationManager.tr_key(ach_id)
		var short_name := full.split(" — ")[0]
		_board_renderer.show_banner(LocalizationManager.tr_key("BANNER_BADGE_UNLOCKED", {"name": short_name}), Color(1.0, 0.84, 0.22))
		_play_sfx_delayed("star_pop", 0.32, 1.08, 0.0)


func _use_tactical_ability(kind: String) -> void:
	if _current_screen != "game" or GameManager.play_state != GameManager.PlayState.READY:
		return
	var res: Dictionary = {}
	match kind:
		"bomb":
			res = BoosterSystem.cast_detox_bomb(board_state, level_def, progress, rng)
		"spark":
			res = BoosterSystem.cast_fruit_spark(board_state, level_def, progress, rng)
		"flow":
			res = BoosterSystem.cast_clear_flow(board_state, progress, 100)
		"rest":
			res = BoosterSystem.cast_rest_shield(board_state, progress, rng, 2)
	if not bool(res.get("used", false)):
		AudioManager.play_sfx("invalid_path", 1.0, -3.0)
		var rsn := str(res.get("reason", ""))
		if rsn == "no_effect":
			_lbl_preview.text = LocalizationManager.tr_key("ABL_NO_EFFECT_FLOW")
			_lbl_preview.add_theme_color_override("font_color", Color(0.76, 0.44, 0.08))
		elif rsn == "max_shields":
			_lbl_preview.text = LocalizationManager.tr_key("ABL_MAX_SHIELDS")
			_lbl_preview.add_theme_color_override("font_color", Color(0.76, 0.44, 0.08))
		return
	AudioManager.play_sfx("ability_cast")
	if kind == "bomb":
		AudioManager.play_sfx("match_large", 0.92)
		_play_sfx_delayed("endpoint_pulse", 0.08, 1.15)
		GameManager.trigger_haptic(50)
		var ov_n := int(res.get("overloads_destroyed", []).size())
		if ov_n > 0:
			SaveManager.increment_stat("total_overloads_cleared", ov_n)
			if int(SaveManager.data.get("stats", {}).get("total_overloads_cleared", 0)) >= 20:
				_unlock_and_announce("ACH_OVERLOAD_20")
	SaveManager.increment_stat("total_abilities_used", 1)
	_unlock_and_announce("ACH_ABILITY_1")
	SaveManager.save_to_disk()
	_board_renderer.animate_ability_effect(res)
	_refresh_hud()
	match kind:
		"bomb":
			var ov_cnt := int(res.get("overloads_destroyed", []).size())
			var total_cnt := ov_cnt + int(res.get("splash_cells", []).size())
			_lbl_preview.text = LocalizationManager.tr_key("ABL_USED_BOMB", {"overloads": ov_cnt, "total": total_cnt})
		"spark":
			_lbl_preview.text = LocalizationManager.tr_key("ABL_USED_SPARK", {"count": res.get("cells", []).size()})
		"flow":
			_lbl_preview.text = LocalizationManager.tr_key("ABL_USED_FLOW")
		"rest":
			_lbl_preview.text = LocalizationManager.tr_key("ABL_USED_REST")
	_lbl_preview.add_theme_color_override("font_color", Color(0.84, 0.24, 0.12) if kind == "bomb" else Color(0.06, 0.56, 0.34))
	# Check if Detox Bomb or Fruit Spark completed all objectives!
	if (kind == "bomb" or kind == "spark") and LevelManager.are_objectives_complete(level_def, progress):
		var balance: Dictionary = GameManager.config.get("balance", {})
		progress["star_score"] = int(progress.get("score", 0))
		var stars := ScoreManager.calculate_stars(int(progress["star_score"]), level_def.get("star_thresholds", [1000, 2000, 3000]))
		var move_bonus := ScoreManager.calculate_move_bonus(int(progress.get("moves_left", 0)), int(balance.get("remaining_move_bonus", 50)))
		progress["score"] = int(progress.get("score", 0)) + move_bonus
		_refresh_hud()
		_finish_turn_animations({"status": "win", "stars": stars, "move_bonus": move_bonus})


func _use_second_wind() -> void:
	if _current_screen != "game" or GameManager.play_state != GameManager.PlayState.LOSE:
		return
	if bool(progress.get("second_wind_used", false)):
		return
	if not SaveManager.spend_sanctuary_charm():
		AudioManager.play_sfx("invalid_path", 1.0, -3.0)
		return
	var sw := BoosterSystem.apply_second_wind(progress, 100, 2)
	if not bool(sw.get("used", false)):
		return
	_close_modals()
	GameManager.play_state = GameManager.PlayState.READY
	_touch_ctrl.set_input_enabled(true)
	_refresh_hud()
	AudioManager.play_sfx("ability_cast", 1.12)
	_play_sfx_delayed("star_pop", 0.14, 1.08)
	if is_instance_valid(_board_renderer):
		_board_renderer.show_banner(LocalizationManager.tr_key("BANNER_SECOND_WIND"), Color(1.0, 0.80, 0.18))
	_lbl_preview.text = LocalizationManager.tr_key("BANNER_SECOND_WIND")
	_lbl_preview.add_theme_color_override("font_color", Color(0.84, 0.48, 0.06))


func pause_game() -> void:
	if _current_screen != "game" and _current_screen != "arcade":
		return
	if GameManager.play_state in [GameManager.PlayState.READY, GameManager.PlayState.SELECTING] or (GameManager.play_state == GameManager.PlayState.PAUSED and not _modal_dim.visible):
		GameManager.play_state = GameManager.PlayState.PAUSED
		if _current_screen == "arcade":
			_set_arcade_paused(true)
		SaveManager.save_to_disk()
		_open_modal(_modal_pause)


func resume_game() -> void:
	if _current_screen == "game" or _current_screen == "arcade":
		GameManager.play_state = GameManager.PlayState.READY
		_close_modals()


func _on_chain_updated(chain: Array[Vector2i]) -> void:
	if _current_screen != "game" or board_state == null:
		return
	if chain.is_empty():
		if GameManager.play_state == GameManager.PlayState.SELECTING:
			GameManager.play_state = GameManager.PlayState.READY
		var empty_chain: Array[Vector2i] = []
		_board_renderer.set_chain_preview(empty_chain, {})
		_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_IDLE")
		_lbl_preview.add_theme_color_override("font_color", Color(0.08, 0.30, 0.28))
		_last_warning_active = false
		return

	GameManager.play_state = GameManager.PlayState.SELECTING
	if chain.size() < 3:
		_board_renderer.set_chain_preview(chain, {})
		_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_TOO_SHORT", {"need": 3 - chain.size()})
		_lbl_preview.add_theme_color_override("font_color", Color(0.18, 0.38, 0.42))
		_last_warning_active = false
		return

	var preview := PulseSystem.preview_endpoint(
		board_state,
		chain,
		int(progress.get("shield_charges", 0)),
		int(progress.get("pulse_meter", 100)),
		GameManager.config.get("balance", {})
	)
	_board_renderer.set_chain_preview(chain, preview)

	# Mega Combo thresholds (10+ Board Reset / 8-9 Super Nova) take visual priority in preview bar!
	if chain.size() >= 10:
		_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_MEGA_RESET")
		_lbl_preview.add_theme_color_override("font_color", Color(0.80, 0.10, 0.52))
		_last_warning_active = false
		return
	elif chain.size() >= 8:
		_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_SUPER_NOVA")
		_lbl_preview.add_theme_color_override("font_color", Color(0.88, 0.34, 0.06))
		_last_warning_active = false
		return

	var tag := str(preview.get("summary_tag", "neutral"))
	var est_score := ScoreManager.calculate_chain_score(chain.size(), GameManager.get_balance("base_tile_score", 25))
	match tag:
		"loop":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_LOOP")
			_lbl_preview.add_theme_color_override("font_color", Color(0.76, 0.44, 0.04))
			_last_warning_active = false
		"loop_danger":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_LOOP_DANGER")
			_lbl_preview.add_theme_color_override("font_color", Color(0.84, 0.22, 0.12))
			if not _last_warning_active:
				AudioManager.play_sfx("hazard_warning")
				_last_warning_active = true
		"care":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_CARE")
			_lbl_preview.add_theme_color_override("font_color", Color(0.06, 0.56, 0.30))
			_last_warning_active = false
		"bloom":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_BLOOM")
			_lbl_preview.add_theme_color_override("font_color", Color(0.72, 0.48, 0.04))
			_last_warning_active = false
		"overload_blocked":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_OVERLOAD_BLOCK")
			_lbl_preview.add_theme_color_override("font_color", Color(0.06, 0.56, 0.36))
			_last_warning_active = false
		"overload_cracked":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_OVERLOAD_CRACK")
			_lbl_preview.add_theme_color_override("font_color", Color(0.76, 0.44, 0.06))
			_last_warning_active = false
		"care_and_overload":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_CARE_AND_OVERLOAD")
			_lbl_preview.add_theme_color_override("font_color", Color(0.06, 0.54, 0.34))
			_last_warning_active = false
		"overload_danger":
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_OVERLOAD_WARN")
			_lbl_preview.add_theme_color_override("font_color", Color(0.82, 0.18, 0.12))
			if not _last_warning_active:
				AudioManager.play_sfx("hazard_warning")
				_last_warning_active = true
		_:
			if chain.size() >= 6:
				_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_VITALITY_BURST")
				_lbl_preview.add_theme_color_override("font_color", Color(0.05, 0.56, 0.30))
			else:
				_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_NEUTRAL", {"score": est_score})
				_lbl_preview.add_theme_color_override("font_color", Color(0.08, 0.40, 0.34))
			_last_warning_active = false


func _on_chain_cancelled(_reason: String) -> void:
	if _current_screen == "game" and GameManager.play_state == GameManager.PlayState.SELECTING:
		GameManager.play_state = GameManager.PlayState.READY


func _on_chain_committed(chain: Array[Vector2i]) -> void:
	if _current_screen != "game":
		return
	if GameManager.play_state != GameManager.PlayState.READY and GameManager.play_state != GameManager.PlayState.SELECTING:
		return

	GameManager.play_state = GameManager.PlayState.RESOLVING
	_touch_ctrl.set_input_enabled(false)

	var res := ChainResolver.resolve_turn(
		board_state,
		chain,
		level_def,
		progress,
		rng,
		GameManager.config.get("balance", {})
	)
	if not bool(res.get("committed", false)):
		GameManager.play_state = GameManager.PlayState.READY
		if not _modal_dim.visible:
			_touch_ctrl.set_input_enabled(true)
		return

	# Charge Captain Ultimate (+50% faster when chaining Captain Organ!) & award Golden Capsule coins + Hype Callout
	var cap_org_now := SaveManager.get_captain_organ()
	var chain_org := str(res.get("organ", ""))
	var is_loop_now := bool(res.get("is_loop", false))
	var u_len := int(res.get("unique_len", 3))
	var chg_gain := 0.22 + float(maxi(0, u_len - 3)) * 0.05 + (0.20 if is_loop_now else 0.0)
	if chain_org == cap_org_now:
		chg_gain *= 1.5
	progress["captain_charge"] = clampf(float(progress.get("captain_charge", 0.0)) + chg_gain, 0.0, 1.0)

	var streak_now := int(res.get("streak", 0))
	var mega_now := int(res.get("mega_tier", 0))
	var hype_tier := 0
	if mega_now >= 3 or u_len >= 9 or streak_now >= 5:
		hype_tier = 5
	elif mega_now >= 2 or u_len >= 7 or streak_now == 4:
		hype_tier = 4
	elif is_loop_now or u_len >= 6 or streak_now == 3:
		hype_tier = 3
	elif u_len >= 5 or streak_now == 2:
		hype_tier = 2
	elif u_len == 4:
		hype_tier = 1
	if hype_tier >= 1:
		_trigger_captain_cheer(0.85 + float(hype_tier) * 0.14)
		if hype_tier >= 3 and is_instance_valid(_ambient_biome):
			_ambient_biome.trigger_hype_aura(1.15 + float(hype_tier) * 0.14)
		if is_instance_valid(_global_vfx):
			var b_mid := (_board_host.global_position - global_position) + _board_host.size * 0.5 if is_instance_valid(_board_host) else size * 0.5
			_global_vfx.spawn_hype_callout(b_mid, hype_tier)

	var chain_coins := 16 if (is_loop_now or u_len >= 8) else (12 if u_len >= 6 else 0)
	if chain_coins > 0:
		SaveManager.add_wellness_coins(chain_coins)
		progress["bonus_coins_collected"] = int(progress.get("bonus_coins_collected", 0)) + chain_coins
		var b_orig := (_board_host.global_position - global_position) + _board_host.size * 0.5 if is_instance_valid(_board_host) else size * 0.5
		var h_tgt := (_hud_panel.global_position - global_position) + Vector2(_hud_panel.size.x - 90.0, 44.0) if is_instance_valid(_hud_panel) else Vector2(size.x - 100.0, 80.0)
		_trigger_coin_fountain_to_hud(chain_coins, b_orig, h_tgt, null)

	# Update career stats & mid-game achievements
	SaveManager.increment_stat("total_chains", 1)
	if bool(res.get("is_loop", false)):
		SaveManager.increment_stat("total_loops", 1)
		_unlock_and_announce("ACH_LOOP_1")
		if int(SaveManager.data.get("stats", {}).get("total_loops", 0)) >= 10:
			_unlock_and_announce("ACH_LOOP_10")
	var pulse: Dictionary = res.get("pulse", {})
	var neut := int(pulse.get("overloads_neutralized", 0)) + int(res.get("mega_overloads_destroyed", []).size())
	if neut > 0:
		SaveManager.increment_stat("total_overloads_cleared", neut)
		if int(SaveManager.data.get("stats", {}).get("total_overloads_cleared", 0)) >= 20:
			_unlock_and_announce("ACH_OVERLOAD_20")
	var healthy_count := int(res.get("healthy_popped", []).size()) + neut
	SaveManager.record_daily_quest_progress(
		SaveManager.get_today_date_str(),
		int(res.get("chain_len", 0)),
		1 if bool(res.get("is_loop", false)) else 0,
		healthy_count
	)
	SaveManager.save_to_disk()

	# Staggered SFX cadence across clear (0.00s) -> pulse/events (0.08s) -> refill (0.17s) -> score (0.25s)
	var mega_tier := int(res.get("mega_tier", 0))
	if mega_tier >= 2 or bool(res.get("is_large_match", false)) or bool(res.get("is_loop", false)):
		AudioManager.play_sfx("match_large", 1.08 if mega_tier >= 3 else 1.0)
	else:
		AudioManager.play_sfx("match_small")
	_play_sfx_delayed("endpoint_pulse", 0.08)

	if int(pulse.get("care_activated", 0)) > 0 or int(pulse.get("blooms_collected", 0)) > 0:
		_play_sfx_delayed("shield_activate", 0.09)
	if neut > 0 or int(pulse.get("overloads_cracked", 0)) > 0:
		_play_sfx_delayed("shield_block", 0.11)
	if int(pulse.get("overloads_triggered", 0)) > 0:
		_play_sfx_delayed("hazard_trigger", 0.11)
		GameManager.trigger_haptic(40)
	var cat_blast: Dictionary = res.get("catastrophic_blast", {})
	if bool(cat_blast.get("triggered", false)):
		_play_sfx_delayed("hazard_trigger", 0.18, 0.78, 2.0)
		GameManager.trigger_haptic(90)
	var h_event: Dictionary = res.get("health_event", {})
	if bool(h_event.get("triggered", false)):
		_play_sfx_delayed("event_alarm", 0.10, 1.0, 2.5)
		var extra_sfx := str(h_event.get("sfx_extra", "hazard_trigger"))
		if extra_sfx != "":
			_play_sfx_delayed(extra_sfx, 0.24, 1.0, 2.0)
		GameManager.trigger_haptic(85)
		_show_health_event_banner(h_event)
	if mega_tier >= 2:
		_play_sfx_delayed("ability_cast", 0.12, 1.15 if mega_tier >= 3 else 1.05)
		_play_sfx_delayed("star_pop", 0.20, 1.25, 1.0)
		GameManager.trigger_haptic(75 if mega_tier >= 3 else 55)
	elif bool(res.get("fever_triggered", false)) or bool(res.get("vitality_burst_triggered", false)):
		if bool(res.get("fever_triggered", false)):
			SaveManager.unlock_achievement("ACH_FEVER_1")
		_play_sfx_delayed("star_pop", 0.16, 1.18, 1.0)
		GameManager.trigger_haptic(45)
	_play_sfx_delayed("tile_refill", 0.17)
	_play_sfx_delayed("score_popup", 0.25)

	_refresh_hud()
	_board_renderer.animate_turn_resolution(res, func():
		_finish_turn_animations(res)
	)


func _finish_turn_animations(res: Dictionary) -> void:
	var status := str(res.get("status", "continue"))
	if status == "win":
		GameManager.trigger_haptic(30)
		if _current_mode == "endless":
			_advance_endless_wave()
			return
		GameManager.play_state = GameManager.PlayState.WIN
		var stars := int(res.get("stars", 1))
		if _current_mode == "daily":
			SaveManager.record_daily_win(str(level_def.get("daily_date", "")))
			_unlock_and_announce("ACH_DAILY_1")
			SaveManager.save_to_disk()
		else:
			var lid := int(level_def["id"])
			SaveManager.record_level_win(lid, stars, int(progress["score"]))
			_check_all_modes_achievement()
			if lid >= 1:
				_unlock_and_announce("ACH_FIRST_WIN")
			if lid >= 10:
				_unlock_and_announce("ACH_CH1")
			if lid >= 50:
				_unlock_and_announce("ACH_HALFWAY")
			if lid >= 100:
				_unlock_and_announce("ACH_MASTER_100")
			SaveManager.save_to_disk()
		AudioManager.play_sfx("victory")
		AudioManager.play_music("victory")
		_show_win_modal(stars, int(res.get("move_bonus", 0)))
	elif status == "lose":
		GameManager.play_state = GameManager.PlayState.LOSE
		if _current_mode == "endless":
			SaveManager.record_endless_run(_endless_wave, int(progress.get("score", 0)))
		SaveManager.save_to_disk()
		AudioManager.play_sfx("defeat")
		_show_lose_modal(str(res.get("lose_reason", "moves")))
	else:
		GameManager.play_state = GameManager.PlayState.READY
		if not _modal_dim.visible:
			_touch_ctrl.set_input_enabled(true)
		_refresh_captain_ult_widgets()
		var warn_pairs := HazardSystem.find_toxic_warning_pairs(board_state)
		if not warn_pairs.is_empty():
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_TOXIC_WARNING")
			_lbl_preview.add_theme_color_override("font_color", Color(0.84, 0.14, 0.22))
		else:
			_lbl_preview.text = LocalizationManager.tr_key("PREVIEW_IDLE")
			_lbl_preview.add_theme_color_override("font_color", Color(0.08, 0.30, 0.28))


func _advance_endless_wave() -> void:
	var cleared_wave := _endless_wave
	_endless_wave += 1
	SaveManager.record_endless_run(_endless_wave, int(progress.get("score", 0)))
	if _endless_wave >= 5:
		_unlock_and_announce("ACH_ENDLESS_5")
		SaveManager.save_to_disk()
	var wave_is_boss := (cleared_wave % 5 == 0)
	var move_reward := 8 if wave_is_boss else 7
	var prev_score := int(progress.get("score", 0)) + 500
	var prev_moves := int(progress.get("moves_left", 0)) + move_reward
	var prev_pulse := mini(100, int(progress.get("pulse_meter", 100)) + 10)
	var prev_energy := int(progress.get("care_energy", 0))
	var prev_shields := int(progress.get("shield_charges", 0))
	var prev_streak := int(progress.get("combo_streak", 0))
	var prev_fever_charge := int(progress.get("fever_charge", 0))
	var prev_fever_turns := int(progress.get("fever_turns", 0))
	var prev_cap_charge := float(progress.get("captain_charge", 0.0))
	var prev_bonus_coins := int(progress.get("bonus_coins_collected", 0))

	level_def = LevelManager.build_endless_wave_def(_endless_wave, 80000)
	rng.seed = int(level_def.get("seed", 80000))
	board_state = LevelManager.build_board_for_level(level_def, rng)
	progress = LevelManager.create_initial_progress(level_def)
	progress["score"] = prev_score
	progress["moves_left"] = prev_moves
	progress["pulse_meter"] = prev_pulse
	progress["care_energy"] = prev_energy
	progress["shield_charges"] = prev_shields
	progress["combo_streak"] = prev_streak
	progress["fever_charge"] = prev_fever_charge
	progress["fever_turns"] = prev_fever_turns
	progress["captain_charge"] = prev_cap_charge
	progress["bonus_coins_collected"] = prev_bonus_coins
	progress["organ_upgrades"] = SaveManager.data.get("organ_upgrades", {}).duplicate(true)
	progress["captain_organ"] = SaveManager.get_captain_organ()

	_board_renderer.set_board_state(board_state, false)
	_touch_ctrl.set_board_state(board_state)
	GameManager.play_state = GameManager.PlayState.READY
	_touch_ctrl.set_input_enabled(true)
	_refresh_hud()
	_lbl_preview.text = LocalizationManager.tr_key("EVENT_WAVE_CLEAR", {"wave": cleared_wave, "moves": move_reward})
	_lbl_preview.add_theme_color_override("font_color", Color(0.06, 0.56, 0.32))

	var zen_coins := 18 + mini(20, cleared_wave * 2)
	SaveManager.add_wellness_coins(zen_coins)
	if has_node("/root/SubscriptionManager"):
		SubscriptionManager.on_stage_ended()

	if is_instance_valid(_modal_arcade_level_up):
		_lvup_is_endless_chain = true
		_lbl_arc_lvup_title.text = LocalizationManager.tr_key("ENDLESS_WAVE_UP_TITLE", {"level": cleared_wave})
		_lbl_arc_lvup_sub.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_SUB")
		_lbl_arc_lvup_score.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_SCORE", {"score": prev_score})
		_lbl_arc_lvup_coins.text = LocalizationManager.tr_key("ARCADE_LEVEL_UP_COINS", {"coins": zen_coins})
		_lbl_arc_lvup_coins.visible = true
		_lbl_arc_lvup_next_desc.text = _format_arcade_next_challenge_desc("endless", _endless_wave, {"move_reward": move_reward})
		_btn_arc_lvup_next.text = LocalizationManager.tr_key("ENDLESS_WAVE_UP_NEXT_BTN", {"next": _endless_wave})
		_btn_arc_lvup_menu.text = LocalizationManager.tr_key("BTN_MENU")
		var zen_fact: Dictionary = {}
		if bool(SaveManager.get_setting("show_stage_facts", true)):
			zen_fact = MedicalFactDeck.draw_next_fact(SaveManager, rng)
		_populate_level_up_fact_card(zen_fact)
		AudioManager.play_sfx("victory")
		AudioManager.play_music("victory")
		_open_modal(_modal_arcade_level_up)
		if is_instance_valid(_global_vfx):
			var vsz := size if size.x > 100.0 else Vector2(1080, 2400)
			_global_vfx.spawn_firework_finale(Rect2(Vector2.ZERO, vsz), 5)
	else:
		AudioManager.play_sfx("victory")
		AudioManager.play_context_music("endless", _endless_wave, bool(level_def.get("is_boss", false)))
		_board_renderer.show_banner(LocalizationManager.tr_key("BANNER_WAVE_CLEAR", {"wave": cleared_wave}), Color(0.24, 0.96, 0.62))


func _process(delta: float) -> void:
	if _captain_cheer_timer > 0.0:
		_captain_cheer_timer = maxf(0.0, _captain_cheer_timer - delta)

	if not _modal_dim.visible and has_node("/root/SubscriptionManager"):
		if _screen_game != null and _screen_game.visible:
			if GameManager.play_state in [GameManager.PlayState.READY, GameManager.PlayState.SELECTING, GameManager.PlayState.RESOLVING]:
				SubscriptionManager.tick_active_gameplay(delta)
		elif _screen_arcade != null and _screen_arcade.visible:
			if GameManager.play_state == GameManager.PlayState.READY:
				SubscriptionManager.tick_active_gameplay(delta)

	if _screen_menu != null and _screen_menu.visible:
		_menu_anim_time += delta
		var t := _menu_anim_time
		if GameManager.is_reduce_motion():
			if is_instance_valid(_menu_logo_rect):
				_menu_logo_rect.scale = Vector2.ONE
			for mkey in _mode_card_icons.keys():
				var mic: TextureRect = _mode_card_icons[mkey]
				if is_instance_valid(mic):
					mic.position.y = 5.0
					mic.rotation = 0.0
					mic.scale = Vector2.ONE
		else:
			if is_instance_valid(_menu_logo_rect):
				_menu_logo_rect.pivot_offset = _menu_logo_rect.size * 0.5
				var ls := 1.0 + 0.032 * sin(t * 3.4)
				_menu_logo_rect.scale = Vector2(ls, ls)
			var m_idx := 0
			for mkey in _mode_card_icons.keys():
				var mic: TextureRect = _mode_card_icons[mkey]
				if is_instance_valid(mic):
					var ph := t * 5.4 + float(m_idx) * 0.78
					mic.position.y = 5.0 - absf(sin(ph)) * 6.5
					mic.rotation = sin(ph * 0.75) * 0.11
					var sc_m := 1.02 + 0.055 * sin(ph * 1.3)
					mic.scale = Vector2(sc_m, 2.04 - sc_m)
				m_idx += 1
			if is_instance_valid(_menu_fx_canvas) and DisplayServer.get_name() != "headless":
				_menu_fx_canvas.queue_redraw()

	if _modal_arcade_level_up != null and _modal_arcade_level_up.visible and not _lvup_dance_sprites.is_empty():
		_lvup_dance_time += delta
		for i in range(_lvup_dance_sprites.size()):
			var sp_lv: TextureRect = _lvup_dance_sprites[i]
			if not is_instance_valid(sp_lv):
				continue
			if GameManager.is_reduce_motion():
				sp_lv.position.y = 12.0
				sp_lv.rotation = 0.0
				sp_lv.scale = Vector2.ONE
			else:
				var ph_lv := _lvup_dance_time * 7.2 + float(i) * 0.76
				sp_lv.position.y = 12.0 - absf(sin(ph_lv)) * 16.0
				sp_lv.rotation = sin(ph_lv * 0.82) * 0.15
				var sq_lv := 1.04 + 0.08 * sin(ph_lv * 1.4)
				sp_lv.scale = Vector2(sq_lv, 2.08 - sq_lv)

	if _modal_win != null and _modal_win.visible and not _win_dance_sprites.is_empty():
		_win_dance_time += delta
		for i in range(_win_dance_sprites.size()):
			var sp: TextureRect = _win_dance_sprites[i]
			if not is_instance_valid(sp):
				continue
			if GameManager.is_reduce_motion():
				sp.position.y = 8.0
				sp.rotation = 0.0
				sp.scale = Vector2.ONE
			else:
				var phase := _win_dance_time * 7.2 + float(i) * 0.72
				sp.position.y = 8.0 - absf(sin(phase)) * 18.0
				sp.rotation = sin(phase * 0.8) * 0.16
				var sq := 1.04 + 0.08 * sin(phase * 1.4)
				sp.scale = Vector2(sq, 2.08 - sq)

	if DisplayServer.get_name() != "headless":
		var t_g := float(Time.get_ticks_msec()) * 0.001
		var reduce_m := GameManager.is_reduce_motion()

		if _screen_game != null and _screen_game.visible:
			# 60 FPS Score Odometer for Nadi Chain
			if is_instance_valid(_lbl_score_val):
				if reduce_m:
					_chain_disp_score = float(_chain_target_score)
					_lbl_score_val.text = str(_chain_target_score)
					_lbl_score_val.modulate = Color.WHITE
				elif absf(float(_chain_target_score) - _chain_disp_score) > 0.4:
					var spd_c := maxf(320.0, absf(float(_chain_target_score) - _chain_disp_score) * 10.5)
					_chain_disp_score = move_toward(_chain_disp_score, float(_chain_target_score), spd_c * delta)
					_lbl_score_val.text = str(int(round(_chain_disp_score)))
					_lbl_score_val.modulate = _lbl_score_val.modulate.lerp(Color.WHITE, minf(1.0, delta * 7.0))
				else:
					_lbl_score_val.modulate = Color.WHITE

			var chain_fever := int(progress.get("fever_turns", 0)) > 0
			var chain_danger := int(progress.get("moves_left", 99)) <= 3 or int(progress.get("pulse_meter", 100)) <= 25
			if is_instance_valid(_ambient_biome):
				_ambient_biome.fever_active = chain_fever
				_ambient_biome.danger_active = chain_danger and not chain_fever

			var abl_btns := [_btn_abl_bomb, _btn_abl_spark, _btn_abl_flow, _btn_abl_rest]
			for idx in range(abl_btns.size()):
				var ab: Button = abl_btns[idx]
				if not is_instance_valid(ab):
					continue
				if ab.disabled or reduce_m:
					ab.modulate = Color.WHITE
				else:
					var glow := 1.0 + 0.12 * (0.5 + 0.5 * sin(t_g * 4.2 + float(idx) * 1.1))
					ab.modulate = Color(glow, glow, 0.96 + 0.08 * glow, 1.0)

			var ult_ready_c := is_instance_valid(_btn_chain_captain_ult) and not _btn_chain_captain_ult.disabled
			if is_instance_valid(_btn_chain_captain_ult):
				if ult_ready_c and not reduce_m:
					var ug := 1.0 + 0.22 * (0.5 + 0.5 * sin(t_g * 7.8))
					_btn_chain_captain_ult.modulate = Color(ug, ug, 0.88 + 0.12 * ug, 1.0)
				else:
					_btn_chain_captain_ult.modulate = Color.WHITE
			if is_instance_valid(_chain_captain_icon):
				if reduce_m:
					_chain_captain_icon.rotation = 0.0
					_chain_captain_icon.scale = Vector2.ONE
					_chain_captain_icon.modulate = Color.WHITE
				else:
					var cheer_fast := _captain_cheer_timer > 0.0 or chain_fever or ult_ready_c
					var freq_c := 10.5 if cheer_fast else (14.0 if chain_danger else 4.6)
					var rot_amp_c := 0.20 if cheer_fast else (0.14 if chain_danger else 0.07)
					var sc_c := 1.0 + (0.14 if cheer_fast else 0.05) * sin(t_g * freq_c * 1.2)
					_chain_captain_icon.rotation = sin(t_g * freq_c) * rot_amp_c
					_chain_captain_icon.scale = Vector2(sc_c, 2.02 - sc_c)
					_chain_captain_icon.modulate = Color(1.18, 1.12, 0.86) if (ult_ready_c or chain_fever) else Color.WHITE

		elif _screen_arcade != null and _screen_arcade.visible:
			# 60 FPS Score Odometer for Arcade Host
			if is_instance_valid(_lbl_arc_score_val):
				if reduce_m:
					_arc_disp_score = float(_arc_target_score)
					_lbl_arc_score_val.text = str(_arc_target_score)
					_lbl_arc_score_val.modulate = Color.WHITE
				elif absf(float(_arc_target_score) - _arc_disp_score) > 0.4:
					var spd_a := maxf(360.0, absf(float(_arc_target_score) - _arc_disp_score) * 10.5)
					_arc_disp_score = move_toward(_arc_disp_score, float(_arc_target_score), spd_a * delta)
					_lbl_arc_score_val.text = str(int(round(_arc_disp_score)))
					_lbl_arc_score_val.modulate = _lbl_arc_score_val.modulate.lerp(Color.WHITE, minf(1.0, delta * 7.0))
				else:
					_lbl_arc_score_val.modulate = Color.WHITE

			var arc_fever := false
			var arc_danger := false
			if is_instance_valid(_active_arcade_node):
				if "fever_active" in _active_arcade_node:
					arc_fever = bool(_active_arcade_node.get("fever_active"))
				if "pulse_hp" in _active_arcade_node:
					arc_danger = int(_active_arcade_node.get("pulse_hp")) <= 30
				elif "moves_left" in _active_arcade_node:
					arc_danger = int(_active_arcade_node.get("moves_left")) <= 4
			if is_instance_valid(_ambient_biome):
				_ambient_biome.fever_active = arc_fever
				_ambient_biome.danger_active = arc_danger and not arc_fever

			_refresh_captain_ult_widgets()
			var ult_ready_a := is_instance_valid(_btn_arc_captain_ult) and not _btn_arc_captain_ult.disabled
			if is_instance_valid(_btn_arc_captain_ult):
				if ult_ready_a and not reduce_m:
					var uga := 1.0 + 0.22 * (0.5 + 0.5 * sin(t_g * 7.8))
					_btn_arc_captain_ult.modulate = Color(uga, uga, 0.88 + 0.12 * uga, 1.0)
				else:
					_btn_arc_captain_ult.modulate = Color.WHITE
			if is_instance_valid(_arc_captain_icon):
				if reduce_m:
					_arc_captain_icon.rotation = 0.0
					_arc_captain_icon.scale = Vector2.ONE
					_arc_captain_icon.modulate = Color.WHITE
				else:
					var cheer_a := _captain_cheer_timer > 0.0 or arc_fever or ult_ready_a
					var freq_a := 10.5 if cheer_a else (14.0 if arc_danger else 4.6)
					var rot_amp_a := 0.20 if cheer_a else (0.14 if arc_danger else 0.07)
					var sc_a := 1.0 + (0.14 if cheer_a else 0.05) * sin(t_g * freq_a * 1.2)
					_arc_captain_icon.rotation = sin(t_g * freq_a) * rot_amp_a
					_arc_captain_icon.scale = Vector2(sc_a, 2.02 - sc_a)
					_arc_captain_icon.modulate = Color(1.18, 1.12, 0.86) if (ult_ready_a or arc_fever) else Color.WHITE


func _show_win_modal(stars: int, move_bonus: int) -> void:
	if has_node("/root/SubscriptionManager"):
		SubscriptionManager.on_stage_ended()
	if is_instance_valid(_board_renderer):
		_board_renderer.start_victory_dance()
	_win_dance_time = 0.0
	if _current_mode == "daily":
		_lbl_win_sub.text = LocalizationManager.tr_key("WIN_DAILY_DONE", {"streak": int(SaveManager.data.get("daily_streak", 1))})
		_btn_win_next.text = LocalizationManager.tr_key("BTN_MENU")
		_btn_win_menu.visible = false
	else:
		var lid := int(level_def.get("id", 1))
		_lbl_win_sub.text = LocalizationManager.tr_key("WIN_ALL_DONE" if lid >= 100 else "WIN_SUBTITLE")
		_btn_win_next.text = LocalizationManager.tr_key("BTN_LEVELS" if lid >= 100 else "BTN_NEXT_LEVEL")
		_btn_win_menu.visible = true

	var final_score := int(progress.get("score", 0))
	_lbl_win_score.text = LocalizationManager.tr_key("WIN_SCORE", {"score": final_score})
	_lbl_win_bonus.text = LocalizationManager.tr_key("WIN_BONUS", {"bonus": move_bonus})
	if is_instance_valid(_lbl_win_stats):
		_lbl_win_stats.text = LocalizationManager.tr_key("WIN_STATS_SUMMARY", {
			"chain": int(progress.get("best_chain_len", 0)),
			"loops": int(progress.get("loops_formed", 0)),
			"fever": int(progress.get("fever_activations", 0))
		})

	if GameManager.is_reduce_motion() or DisplayServer.get_name() == "headless":
		var star_str := ""
		for i in range(3):
			star_str += "★" if i < stars else "☆"
		_lbl_win_stars.text = star_str
		_open_modal(_modal_win)
		if is_instance_valid(_global_vfx):
			var vsz_h := size if size.x > 100.0 else Vector2(1080, 2400)
			_global_vfx.spawn_firework_finale(Rect2(Vector2.ZERO, vsz_h), 5)
		return

	_lbl_win_stars.text = "☆☆☆"
	_lbl_win_score.text = LocalizationManager.tr_key("WIN_SCORE", {"score": 0})
	_open_modal(_modal_win)
	if is_instance_valid(_global_vfx):
		var vsz_w := size if size.x > 100.0 else Vector2(1080, 2400)
		_global_vfx.spawn_firework_finale(Rect2(Vector2.ZERO, vsz_w), 5)
	var score_tw := create_tween()
	score_tw.tween_method(func(val: float):
		if is_instance_valid(_lbl_win_score):
			_lbl_win_score.text = LocalizationManager.tr_key("WIN_SCORE", {"score": int(round(val))})
	, 0.0, float(final_score), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var tw := create_tween()
	for s_idx in range(1, stars + 1):
		var count_now := s_idx
		tw.tween_interval(0.22)
		tw.tween_callback(func():
			var st := ""
			for j in range(3):
				st += "★" if j < count_now else "☆"
			_lbl_win_stars.text = st
			AudioManager.play_sfx("star_pop", 1.0 + float(count_now - 1) * 0.12)
		)


func _show_lose_modal(reason: String) -> void:
	if has_node("/root/SubscriptionManager"):
		SubscriptionManager.on_stage_ended()
	if _current_mode == "endless":
		_lbl_lose_reason.text = LocalizationManager.tr_key("LOSE_ENDLESS", {"wave": _endless_wave, "score": int(progress.get("score", 0))})
	else:
		var key := "LOSE_REASON_PULSE" if reason == "pulse" else "LOSE_REASON_MOVES"
		_lbl_lose_reason.text = LocalizationManager.tr_key(key)
	var charms := SaveManager.get_sanctuary_charms()
	var can_revive := (not bool(progress.get("second_wind_used", false))) and charms > 0
	if is_instance_valid(_btn_lose_second_wind):
		_btn_lose_second_wind.visible = can_revive
		if can_revive:
			_btn_lose_second_wind.text = LocalizationManager.tr_key("BTN_SECOND_WIND", {"charms": charms})
	_open_modal(_modal_lose)


func _refresh_hud() -> void:
	if level_def.is_empty():
		return
	var lid := int(level_def.get("id", 1))
	var lv_title := str(level_def.get("title_id" if LocalizationManager.current_locale == "id" else "title_en", ""))
	var grid_tag := "(%d×%d)" % [BoardState.COLS, BoardState.ROWS]
	if _current_mode == "endless":
		_lbl_stage.text = "%s %s" % [LocalizationManager.tr_key("HUD_ENDLESS", {"wave": _endless_wave}), grid_tag]
	elif _current_mode == "daily":
		_lbl_stage.text = "%s %s" % [lv_title, grid_tag]
	else:
		_lbl_stage.text = "%s %s" % [LocalizationManager.tr_key("HUD_LEVEL", {"num": lid}), grid_tag]

	var streak := int(progress.get("combo_streak", 0))
	if streak >= 2:
		var mult := 1.0 + float(streak - 1) * 0.2
		_streak_pill.visible = true
		_lbl_streak.text = LocalizationManager.tr_key("HUD_STREAK", {"mult": "%.1f" % mult})
	else:
		_streak_pill.visible = false

	# Harmony Fever Pill & Board Glow
	var fever_turns := int(progress.get("fever_turns", 0))
	var fever_charge := int(progress.get("fever_charge", 0))
	if is_instance_valid(_fever_pill) and is_instance_valid(_lbl_fever):
		if fever_turns > 0:
			_lbl_fever.text = LocalizationManager.tr_key("HUD_FEVER_ACTIVE", {"turns": fever_turns})
			_lbl_fever.add_theme_color_override("font_color", Color.WHITE)
			_fever_pill.add_theme_stylebox_override("panel", _make_box(Color(0.96, 0.56, 0.08), 14, Color(1.0, 0.90, 0.42), 2, 12, 4))
		else:
			_lbl_fever.text = LocalizationManager.tr_key("HUD_FEVER_CHARGE", {"cur": fever_charge})
			_lbl_fever.add_theme_color_override("font_color", Color(0.56, 0.34, 0.04) if fever_charge >= 2 else Color(0.28, 0.38, 0.38))
			var f_bg := Color(1.0, 0.94, 0.76) if fever_charge >= 2 else Color(0.92, 0.95, 0.94)
			var f_bd := Color(0.94, 0.66, 0.16) if fever_charge >= 2 else Color(0.20, 0.50, 0.46, 0.25)
			_fever_pill.add_theme_stylebox_override("panel", _make_box(f_bg, 14, f_bd, 2, 12, 4))
	if is_instance_valid(_board_renderer):
		_board_renderer.set_fever_active(fever_turns > 0)

	var score_now := int(progress.get("score", 0))
	var moves_left := int(progress.get("moves_left", 0))
	_chain_target_score = score_now
	if DisplayServer.get_name() == "headless" or GameManager.is_reduce_motion() or score_now <= 0:
		_chain_disp_score = float(score_now)
		_lbl_score_val.text = str(score_now)
		_lbl_score_val.modulate = Color.WHITE
	elif float(score_now) - _chain_disp_score >= 140.0:
		_lbl_score_val.modulate = Color(1.18, 0.96, 0.28)
	_lbl_moves_val.text = str(moves_left)
	if is_instance_valid(_moves_pill):
		if moves_left <= 5:
			_moves_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.90, 0.88), 16, Color(0.88, 0.24, 0.20), 2, 16, 4))
			_lbl_moves_val.add_theme_color_override("font_color", Color(0.84, 0.16, 0.14))
		else:
			_moves_pill.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 16, Color(0.12, 0.54, 0.48, 0.32), 2, 16, 4))
			_lbl_moves_val.add_theme_color_override("font_color", Color(0.06, 0.30, 0.28))

	# Live 3-Star Score Progress Bar
	if is_instance_valid(_star_progress_bar) and is_instance_valid(_lbl_star_icons):
		var star_t: Array = level_def.get("star_thresholds", [600, 1200, 1900])
		var max_t := maxi(100, int(star_t[2]) if star_t.size() >= 3 else 1900)
		_star_progress_bar.max_value = max_t
		_star_progress_bar.value = mini(score_now, max_t)
		var cur_stars := 0
		for st_idx in range(mini(3, star_t.size())):
			if score_now >= int(star_t[st_idx]):
				cur_stars = st_idx + 1
		var star_icons := ""
		for j in range(3):
			star_icons += "★" if j < cur_stars else "☆"
		_lbl_star_icons.text = star_icons
		if cur_stars > _last_live_stars and GameManager.play_state == GameManager.PlayState.RESOLVING:
			_play_sfx_delayed("star_pop", 0.22, 1.0 + float(cur_stars - 1) * 0.12)
		_last_live_stars = cur_stars

	var pulse_val := clampi(int(progress.get("pulse_meter", 100)), 0, 100)
	_pulse_bar.value = pulse_val
	_lbl_pulse_val.text = "%d/100" % pulse_val
	var fill_col := Color(0.12, 0.76, 0.48) if pulse_val >= 60 else (Color(0.92, 0.62, 0.16) if pulse_val >= 30 else Color(0.88, 0.24, 0.20))
	_pulse_bar.add_theme_stylebox_override("fill", _make_box(fill_col, 8, Color(0, 0, 0, 0), 0, 0, 0))

	var shields := int(progress.get("shield_charges", 0))
	if shields > 0:
		_lbl_shield.text = LocalizationManager.tr_key("HUD_SHIELD_READY", {"count": shields})
		_lbl_shield.add_theme_color_override("font_color", Color(0.05, 0.46, 0.24))
		_shield_pill.add_theme_stylebox_override("panel", _make_box(Color(0.80, 0.98, 0.86), 12, Color(0.12, 0.72, 0.38), 2, 12, 3))
	else:
		_lbl_shield.text = LocalizationManager.tr_key("HUD_SHIELD_NONE")
		_lbl_shield.add_theme_color_override("font_color", Color(0.32, 0.42, 0.40))
		_shield_pill.add_theme_stylebox_override("panel", _make_box(Color(0.90, 0.94, 0.92), 12, Color(0.2, 0.5, 0.4, 0.25), 2, 12, 3))

	# Tactical Weapon & Care Dock state
	var energy := clampi(int(progress.get("care_energy", 0)), 0, 100)
	_energy_bar.value = energy
	_lbl_energy_val.text = "%s %d/100" % [LocalizationManager.tr_key("HUD_CARE_ENERGY"), energy]
	_btn_abl_bomb.text = "%s (%d)" % [LocalizationManager.tr_key("ABL_BOMB_NAME"), BoosterSystem.COST_DETOX_BOMB]
	_btn_abl_spark.text = "%s (%d)" % [LocalizationManager.tr_key("ABL_SPARK_NAME"), BoosterSystem.COST_FRUIT_SPARK]
	_btn_abl_flow.text = "%s (%d)" % [LocalizationManager.tr_key("ABL_FLOW_NAME"), BoosterSystem.COST_CLEAR_FLOW]
	_btn_abl_rest.text = "%s (%d)" % [LocalizationManager.tr_key("ABL_REST_NAME"), BoosterSystem.COST_REST_SHIELD]
	_btn_abl_bomb.disabled = (energy < BoosterSystem.COST_DETOX_BOMB)
	_btn_abl_spark.disabled = (energy < BoosterSystem.COST_FRUIT_SPARK)
	_btn_abl_flow.disabled = (energy < BoosterSystem.COST_CLEAR_FLOW)
	_btn_abl_rest.disabled = (energy < BoosterSystem.COST_REST_SHIELD)
	_refresh_captain_ult_widgets()

	for ch in _objectives_box.get_children():
		ch.queue_free()
	var objs: Dictionary = level_def.get("objectives", {})
	var obj_done_sum := 0.0
	var obj_count := 0
	if objs.has("collect"):
		var col_req: Dictionary = objs["collect"]
		for organ in col_req.keys():
			var cur := int(progress.get("collected", {}).get(organ, 0))
			var tgt := maxi(1, int(col_req[organ]))
			obj_done_sum += clampf(float(cur) / float(tgt), 0.0, 1.0)
			obj_count += 1
			var o_name := LocalizationManager.tr_key("ORGAN_" + str(organ).to_upper())
			_add_objective_chip(LocalizationManager.tr_key("OBJ_COLLECT_ORGAN", {"organ": o_name, "current": mini(cur, tgt), "target": tgt}), cur >= tgt, str(organ))
	if objs.has("score"):
		var cur_s := int(progress.get("score", 0))
		var tgt_s := maxi(1, int(objs["score"]))
		obj_done_sum += clampf(float(cur_s) / float(tgt_s), 0.0, 1.0)
		obj_count += 1
		_add_objective_chip(LocalizationManager.tr_key("OBJ_SCORE", {"current": mini(cur_s, tgt_s), "target": tgt_s}), cur_s >= tgt_s, "")
	if objs.has("activate_care"):
		var cur_c := int(progress.get("care_activated", 0))
		var tgt_c := maxi(1, int(objs["activate_care"]))
		obj_done_sum += clampf(float(cur_c) / float(tgt_c), 0.0, 1.0)
		obj_count += 1
		_add_objective_chip(LocalizationManager.tr_key("OBJ_CARE", {"current": mini(cur_c, tgt_c), "target": tgt_c}), cur_c >= tgt_c, "care")
	if objs.has("neutralize_overload"):
		var cur_o := int(progress.get("overloads_neutralized", 0))
		var tgt_o := maxi(1, int(objs["neutralize_overload"]))
		obj_done_sum += clampf(float(cur_o) / float(tgt_o), 0.0, 1.0)
		obj_count += 1
		_add_objective_chip(LocalizationManager.tr_key("OBJ_OVERLOAD", {"current": mini(cur_o, tgt_o), "target": tgt_o}), cur_o >= tgt_o, "overload")
	if objs.has("long_chains"):
		var cur_l := int(progress.get("long_chains", 0))
		var tgt_l := maxi(1, int(objs["long_chains"]))
		obj_done_sum += clampf(float(cur_l) / float(tgt_l), 0.0, 1.0)
		obj_count += 1
		_add_objective_chip(LocalizationManager.tr_key("OBJ_LONG_CHAIN", {"current": mini(cur_l, tgt_l), "target": tgt_l}), cur_l >= tgt_l, "")
	if objs.has("keep_pulse"):
		var tgt_p := int(objs["keep_pulse"])
		_add_objective_chip(LocalizationManager.tr_key("OBJ_KEEP_PULSE", {"target": tgt_p}), pulse_val >= tgt_p, "")

	if is_instance_valid(_lbl_cycle_badge):
		var avg_prog := obj_done_sum / float(maxi(1, obj_count))
		var cyc_txt := ""
		if avg_prog < 0.45:
			cyc_txt = LocalizationManager.tr_key("CYCLE_MORNING")
		elif avg_prog < 0.80:
			cyc_txt = LocalizationManager.tr_key("CYCLE_NOON")
		else:
			cyc_txt = LocalizationManager.tr_key("CYCLE_NIGHT")
		var cap_org := SaveManager.get_captain_organ()
		var cap_lbl := LocalizationManager.tr_key("ORGAN_" + cap_org.to_upper())
		_lbl_cycle_badge.text = "%s • 👑 %s" % [cyc_txt, cap_lbl]

	if is_instance_valid(_boss_bar_panel):
		var is_boss := bool(level_def.get("is_boss", false))
		_boss_bar_panel.visible = is_boss
		if is_boss:
			var pct_left := clampi(int(round((1.0 - (obj_done_sum / float(maxi(1, obj_count)))) * 100.0)), 0, 100)
			_boss_hp_bar.value = pct_left
			_lbl_boss_name.text = LocalizationManager.tr_key("BOSS_RESISTANCE", {
				"name": lv_title if lv_title != "" else ("#%d" % lid),
				"pct": pct_left
			})

	var tut_key := str(level_def.get("tutorial_key", ""))
	if tut_key != "":
		_tutorial_bar.visible = true
		_lbl_tutorial.text = LocalizationManager.tr_key(tut_key)
	else:
		_tutorial_bar.visible = false


func _add_objective_chip(text_str: String, done: bool, icon_key: String) -> void:
	var pill := PanelContainer.new()
	var bg := Color(0.82, 0.98, 0.88) if done else Color(0.92, 0.96, 0.95)
	var bcol := Color(0.10, 0.72, 0.42) if done else Color(0.18, 0.48, 0.46, 0.40)
	pill.add_theme_stylebox_override("panel", _make_box(bg, 16, bcol, 2, 16, 6))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pill.add_child(hb)
	if icon_key != "" and _tile_icons.has(icon_key) and _tile_icons[icon_key] != null:
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(50, 50)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tile_icons[icon_key]
		hb.add_child(ic)
	hb.add_child(_make_label(("✓ " if done else "") + text_str, 34, Color(0.05, 0.42, 0.24) if done else Color(0.08, 0.26, 0.26), true))
	_objectives_box.add_child(pill)


func _refresh_level_cards() -> void:
	if _current_screen == "levels" and is_instance_valid(_bg_rect):
		_bg_rect.texture = _get_chapter_bg(_selected_chapter)
	var unlocked := SaveManager.get_unlocked_level()
	_lbl_levels_stars.text = "★ %d/300" % SaveManager.get_total_stars()

	for idx in range(_chapter_buttons.size()):
		var ch_num := idx + 1
		var cbtn := _chapter_buttons[idx]
		var first_lid := (ch_num - 1) * 10 + 1
		var ch_open := first_lid <= unlocked
		cbtn.text = "%d" % ch_num
		var bg := Color(0.09, 0.62, 0.47) if ch_num == _selected_chapter else (Color(0.20, 0.44, 0.52) if ch_open else Color(0.72, 0.79, 0.77))
		var tcol := Color.WHITE if (ch_num == _selected_chapter or ch_open) else Color(0.20, 0.30, 0.30)
		_style_button(cbtn, bg, bg.lightened(0.1), tcol, 32, 14, 6, 6)

	var ch_info: Array = CHAPTER_NAMES[_selected_chapter - 1]
	var ch_name := str(ch_info[2] if LocalizationManager.current_locale == "id" else ch_info[1])
	var ch_stars := 0
	var start_id := (_selected_chapter - 1) * 10 + 1
	for k in range(start_id, start_id + 10):
		ch_stars += SaveManager.get_level_stars(k)
	_lbl_chapter_banner.text = "%s  •  %s" % [
		LocalizationManager.tr_key("CHAPTER_LABEL", {"num": _selected_chapter, "name": ch_name}),
		LocalizationManager.tr_key("CHAPTER_PROGRESS", {"stars": ch_stars})
	]

	for i in range(_level_buttons.size()):
		var lid := start_id + i
		var btn := _level_buttons[i]
		var lv := level_manager.get_level(lid)
		var stars := SaveManager.get_level_stars(lid)
		var best := SaveManager.get_level_best_score(lid)
		var is_open := lid <= unlocked
		var is_boss := bool(lv.get("is_boss", false))
		btn.disabled = not is_open

		var star_line := ""
		if is_open:
			for s in range(3):
				star_line += "★" if s < stars else "☆"
		else:
			star_line = LocalizationManager.tr_key("LEVEL_LOCKED")

		var lv_name := str(lv.get("title_id" if LocalizationManager.current_locale == "id" else "title_en", ""))
		btn.text = "%s%s\n%s\n%s%s" % [
			LocalizationManager.tr_key("LEVEL_BOSS_TAG") if is_boss else "",
			LocalizationManager.tr_key("LEVEL_CARD", {"num": lid}),
			lv_name,
			star_line,
			(" • %d" % best if best > 0 else "")
		]
		if is_open:
			var bg := Color(0.78, 0.44, 0.12) if is_boss else (Color(0.11, 0.58, 0.46) if stars > 0 else Color(0.16, 0.50, 0.62))
			_style_button(btn, bg, bg.lightened(0.10), Color.WHITE, 32, 22)
		else:
			_style_button(btn, Color(0.68, 0.75, 0.74), Color(0.68, 0.75, 0.74), Color(0.24, 0.34, 0.34), 30, 22)


func _refresh_almanac_ui() -> void:
	_lbl_almanac_title.text = LocalizationManager.tr_key("ALMANAC_TITLE")
	var unlocked_facts_cnt := SaveManager.get_unlocked_fact_count()
	var total_facts_cnt := maxi(330, MedicalFactDeck.get_fact_count())
	_btn_alm_cards.text = LocalizationManager.tr_key("ALMANAC_CARDS_TAB")
	if is_instance_valid(_btn_alm_villains):
		_btn_alm_villains.text = LocalizationManager.tr_key("ALMANAC_VILLAINS_TAB")
	if is_instance_valid(_btn_alm_facts):
		_btn_alm_facts.text = LocalizationManager.tr_key("ALMANAC_FACTS_TAB", {"cur": unlocked_facts_cnt, "total": total_facts_cnt})
	_btn_alm_badges.text = LocalizationManager.tr_key("ALMANAC_BADGES_TAB", {"count": SaveManager.get_unlocked_achievement_count(), "total": ACHIEVEMENT_KEYS.size()})
	_btn_alm_close.text = LocalizationManager.tr_key("BTN_CLOSE")

	var tab_specs := [
		[_btn_alm_cards, "cards", Color(0.09, 0.62, 0.47)],
		[_btn_alm_villains, "villains", Color(0.80, 0.26, 0.24)],
		[_btn_alm_facts, "facts", Color(0.14, 0.50, 0.72)],
		[_btn_alm_badges, "badges", Color(0.76, 0.50, 0.10)]
	]
	for ts in tab_specs:
		var tb: Button = ts[0]
		if not is_instance_valid(tb):
			continue
		var tname: String = ts[1]
		var act_c: Color = ts[2]
		var col := act_c if _almanac_tab == tname else Color(0.30, 0.42, 0.44)
		_style_button(tb, col, col.lightened(0.1), Color.WHITE, 27, 16)

	for ch in _alm_list_box.get_children():
		ch.queue_free()

	if _almanac_tab == "cards":
		for item in ALMANAC_CARDS:
			var ok_id := str(item[0])
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _make_box(Color(0.92, 0.97, 0.95), 22, Color(0.14, 0.48, 0.44, 0.32), 3, 20, 18))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 20)
			card.add_child(hb)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(124, 124)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = _tile_icons.get(ok_id + "_happy", _tile_icons.get(ok_id, null))
			hb.add_child(ic)
			var vb_info := VBoxContainer.new()
			vb_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vb_info.add_theme_constant_override("separation", 6)
			hb.add_child(vb_info)
			var txt := _make_label(LocalizationManager.tr_key(str(item[1])), 29, Color(0.06, 0.24, 0.22), true)
			txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb_info.add_child(txt)
			if ok_id in OrganPerks.ORGANS:
				var p_lbl := _make_label("🧬 " + LocalizationManager.tr_key(OrganPerks.get_perk_summary_key(ok_id)), 25, Color(0.42, 0.18, 0.62), true)
				p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb_info.add_child(p_lbl)
			_alm_list_box.add_child(card)
	elif _almanac_tab == "villains":
		for vitem in ALMANAC_VILLAIN_CARDS:
			var src_kind := str(vitem[0])
			var key_id := str(vitem[1])
			var tr_k := str(vitem[2])
			var vcard := PanelContainer.new()
			vcard.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.94, 0.93), 22, Color(0.76, 0.24, 0.22, 0.42), 3, 20, 18))
			var vhb := HBoxContainer.new()
			vhb.add_theme_constant_override("separation", 20)
			vcard.add_child(vhb)
			var vic := TextureRect.new()
			vic.custom_minimum_size = Vector2(124, 124)
			vic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			vic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			vic.texture = _event_textures.get(key_id, _tex_icon) if src_kind == "event" else _tile_icons.get(key_id, _tex_icon)
			vhb.add_child(vic)
			var vtxt := _make_label(LocalizationManager.tr_key(tr_k), 29, Color(0.32, 0.08, 0.10), true)
			vtxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vtxt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vtxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vhb.add_child(vtxt)
			_alm_list_box.add_child(vcard)
	elif _almanac_tab == "facts":
		var hdr_card := PanelContainer.new()
		hdr_card.add_theme_stylebox_override("panel", _make_box(Color(0.90, 0.96, 0.99), 20, Color(0.14, 0.50, 0.72, 0.50), 3, 18, 14))
		var hdr_hb := HBoxContainer.new()
		hdr_hb.add_theme_constant_override("separation", 14)
		hdr_card.add_child(hdr_hb)
		var hdr_lbl := _make_label(LocalizationManager.tr_key("FACT_ARCHIVE_HEADER", {
			"cur": unlocked_facts_cnt,
			"total": total_facts_cnt,
			"coins": SaveManager.get_wellness_coins()
		}), 28, Color(0.06, 0.28, 0.42), true)
		hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hdr_hb.add_child(hdr_lbl)

		var can_draw_fact := (unlocked_facts_cnt < total_facts_cnt) and (SaveManager.get_wellness_coins() >= 30)
		var btn_buy_fact := Button.new()
		btn_buy_fact.custom_minimum_size = Vector2(240, 74)
		btn_buy_fact.disabled = not can_draw_fact
		btn_buy_fact.text = LocalizationManager.tr_key("FACT_ARCHIVE_UNLOCK_BTN")
		var fb_c := Color(0.14, 0.54, 0.76) if can_draw_fact else Color(0.72, 0.78, 0.80)
		_style_button(btn_buy_fact, fb_c, fb_c.lightened(0.1), Color.WHITE if can_draw_fact else Color(0.32, 0.38, 0.40), 25, 16)
		btn_buy_fact.pressed.connect(func():
			if SaveManager.get_wellness_coins() >= 30:
				SaveManager.add_wellness_coins(-30, false)
				MedicalFactDeck.draw_next_fact(SaveManager)
				AudioManager.play_sfx("star_pop", 1.12)
				_refresh_almanac_ui()
				_refresh_texts()
		)
		hdr_hb.add_child(btn_buy_fact)
		_alm_list_box.add_child(hdr_card)

		var flt_grid := GridContainer.new()
		flt_grid.columns = 4
		flt_grid.add_theme_constant_override("h_separation", 8)
		flt_grid.add_theme_constant_override("v_separation", 8)
		_alm_list_box.add_child(flt_grid)
		var filters: Array[String] = ["all", "heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]
		for fk in filters:
			var filter_id: String = str(fk)
			var fbtn := Button.new()
			fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fbtn.custom_minimum_size = Vector2(0, 56)
			fbtn.clip_text = true
			fbtn.text = LocalizationManager.tr_key("FACT_FILTER_ALL") if filter_id == "all" else LocalizationManager.tr_key("ORGAN_" + filter_id.to_upper())
			var f_sel: bool = (_almanac_fact_filter == filter_id)
			var fc := Color(0.12, 0.56, 0.74) if f_sel else Color(0.36, 0.48, 0.52)
			_style_button(fbtn, fc, fc.lightened(0.1), Color.WHITE, 23, 12, 8, 4)
			fbtn.pressed.connect(func():
				AudioManager.play_sfx("menu_button")
				_almanac_fact_filter = filter_id
				_refresh_almanac_ui()
			)
			flt_grid.add_child(fbtn)

		var unlocked_ids := SaveManager.get_unlocked_fact_ids()
		var is_id_loc := (LocalizationManager.current_locale == "id")
		var shown_n := 0
		for fid in unlocked_ids:
			var fdict := MedicalFactDeck.get_fact_by_id(fid)
			if fdict.is_empty():
				continue
			var forg := str(fdict.get("organ", "heart"))
			if _almanac_fact_filter != "all" and forg != _almanac_fact_filter:
				continue
			shown_n += 1
			var fcard := PanelContainer.new()
			fcard.add_theme_stylebox_override("panel", _make_box(Color(0.95, 0.99, 0.98), 18, Color(0.14, 0.54, 0.62, 0.35), 2, 16, 14))
			var fhb := HBoxContainer.new()
			fhb.add_theme_constant_override("separation", 14)
			fcard.add_child(fhb)
			var fic := TextureRect.new()
			fic.custom_minimum_size = Vector2(78, 78)
			fic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			fic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fic.texture = _tile_icons.get(forg + "_happy", _tile_icons.get(forg, _tex_icon))
			fhb.add_child(fic)
			var fcat := str(fdict.get("cat_id" if is_id_loc else "cat_en", ""))
			var fbody := str(fdict.get("text_id" if is_id_loc else "text_en", ""))
			var flbl := _make_label("#%d • %s\n%s" % [fid, fcat, fbody], 26, Color(0.06, 0.24, 0.26), true)
			flbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			flbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fhb.add_child(flbl)
			_alm_list_box.add_child(fcard)
		if shown_n == 0:
			var empty_lbl := _make_label(LocalizationManager.tr_key("FACT_ARCHIVE_EMPTY"), 28, Color(0.28, 0.40, 0.42), true, HORIZONTAL_ALIGNMENT_CENTER)
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_alm_list_box.add_child(empty_lbl)
	else:
		var st_dict: Dictionary = SaveManager.data.get("stats", {})
		var stats_card := PanelContainer.new()
		stats_card.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.96, 0.96), 20, Color(0.14, 0.52, 0.56, 0.50), 3, 20, 16))
		var stats_lbl := _make_label(LocalizationManager.tr_key("ALMANAC_STATS_HEADER", {
			"chains": int(st_dict.get("total_chains", 0)),
			"loops": int(st_dict.get("total_loops", 0)),
			"abilities": int(st_dict.get("total_abilities_used", 0)),
			"overloads": int(st_dict.get("total_overloads_cleared", 0))
		}), 30, Color(0.06, 0.30, 0.34), true)
		stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats_card.add_child(stats_lbl)
		_alm_list_box.add_child(stats_card)

		for ak in ACHIEVEMENT_KEYS:
			var got := SaveManager.has_achievement(ak)
			var card := PanelContainer.new()
			var bg := Color(0.84, 0.98, 0.89) if got else Color(0.93, 0.95, 0.94)
			var bc := Color(0.10, 0.72, 0.40) if got else Color(0.6, 0.68, 0.66, 0.5)
			card.add_theme_stylebox_override("panel", _make_box(bg, 20, bc, 3, 20, 16))
			var txt := _make_label(("★ " if got else "○ ") + LocalizationManager.tr_key(ak), 28, Color(0.06, 0.36, 0.22) if got else Color(0.32, 0.40, 0.40), got)
			txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card.add_child(txt)
			_alm_list_box.add_child(card)


func _refresh_quests_ui() -> void:
	if _quests_list_box == null:
		return
	_lbl_quests_title.text = LocalizationManager.tr_key("QUESTS_TITLE")
	_lbl_quests_charms.text = LocalizationManager.tr_key("QUESTS_CHARMS_BANNER", {"count": SaveManager.get_sanctuary_charms()})
	_btn_quests_close.text = LocalizationManager.tr_key("BTN_CLOSE")

	for ch in _quests_list_box.get_children():
		ch.queue_free()

	var today := SaveManager.get_today_date_str()

	# 0. Daily 3-Game Sanctuary Circuit Card (+120 Coins & +1 Charm!)
	var circ := SaveManager.get_daily_circuit_state(today)
	var circ_cur := int(circ.get("current", 0))
	var circ_tgt := int(circ.get("target", 3))
	var circ_claimed := bool(circ.get("claimed", false))
	var circ_claimable := bool(circ.get("claimable", false))
	var feat_mode := SaveManager.get_featured_mode_for_date(today)
	var feat_title := LocalizationManager.tr_key(str(_get_mode_meta(feat_mode).get("title_key", "MODE_CHAIN_TITLE")))

	var circ_card := PanelContainer.new()
	var c_bg := Color(0.86, 0.98, 0.90) if circ_claimed else (Color(1.0, 0.95, 0.82) if circ_claimable else Color(0.92, 0.96, 1.0))
	var c_bc := Color(0.10, 0.70, 0.40) if circ_claimed else (Color(0.94, 0.58, 0.10) if circ_claimable else Color(0.24, 0.46, 0.78, 0.55))
	circ_card.add_theme_stylebox_override("panel", _make_box(c_bg, 22, c_bc, 3, 20, 16))
	var circ_vb := VBoxContainer.new()
	circ_vb.add_theme_constant_override("separation", 10)
	circ_card.add_child(circ_vb)
	var circ_hb := HBoxContainer.new()
	circ_hb.add_theme_constant_override("separation", 14)
	circ_vb.add_child(circ_hb)
	var circ_txt_vb := VBoxContainer.new()
	circ_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	circ_txt_vb.add_theme_constant_override("separation", 4)
	circ_hb.add_child(circ_txt_vb)
	circ_txt_vb.add_child(_make_label(LocalizationManager.tr_key("CIRCUIT_TITLE", {
		"current": mini(circ_cur, circ_tgt),
		"target": circ_tgt
	}), 32, Color(0.12, 0.24, 0.48), true))
	var circ_desc := _make_label(LocalizationManager.tr_key("CIRCUIT_DESC", {"featured": feat_title}), 25, Color(0.22, 0.34, 0.42), true)
	circ_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	circ_txt_vb.add_child(circ_desc)

	var btn_circ := Button.new()
	btn_circ.custom_minimum_size = Vector2(236, 84)
	btn_circ.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_circ.disabled = not circ_claimable
	if circ_claimed:
		btn_circ.text = LocalizationManager.tr_key("BTN_CLAIMED")
		_style_button(btn_circ, Color(0.12, 0.64, 0.42), Color(0.12, 0.64, 0.42), Color.WHITE, 27, 18)
	elif circ_claimable:
		btn_circ.text = LocalizationManager.tr_key("CIRCUIT_BTN_CLAIM")
		_style_button(btn_circ, Color(0.92, 0.56, 0.08), Color(0.98, 0.66, 0.16), Color.WHITE, 26, 18)
	else:
		btn_circ.text = LocalizationManager.tr_key("BTN_IN_PROGRESS")
		_style_button(btn_circ, Color(0.76, 0.82, 0.84), Color(0.76, 0.82, 0.84), Color(0.32, 0.40, 0.44), 25, 18)
	btn_circ.pressed.connect(func():
		if SaveManager.claim_daily_circuit(today):
			SaveManager.unlock_achievement("ACH_CIRCUIT_1")
			AudioManager.play_sfx("star_pop", 1.16)
			_refresh_quests_ui()
			_refresh_texts()
	)
	circ_hb.add_child(btn_circ)

	var circ_bar := ProgressBar.new()
	circ_bar.custom_minimum_size = Vector2(0, 20)
	circ_bar.show_percentage = false
	circ_bar.max_value = float(circ_tgt)
	circ_bar.value = minf(float(circ_cur), float(circ_tgt))
	circ_bar.add_theme_stylebox_override("background", _make_box(Color(0.84, 0.88, 0.90), 9, Color(0, 0, 0, 0), 0, 0, 0))
	circ_bar.add_theme_stylebox_override("fill", _make_box(Color(0.10, 0.72, 0.46) if (circ_claimed or circ_claimable) else Color(0.24, 0.52, 0.86), 9, Color(0, 0, 0, 0), 0, 0, 0))
	circ_vb.add_child(circ_bar)
	_quests_list_box.add_child(circ_card)

	# 1. Star Milestone Chest Card
	var chest := SaveManager.get_star_chest_info()
	var chest_claimable := bool(chest.get("claimable", false))
	var chest_card := PanelContainer.new()
	chest_card.add_theme_stylebox_override("panel", _make_box(
		Color(1.0, 0.96, 0.84) if chest_claimable else Color(0.95, 0.97, 0.95),
		22,
		Color(0.94, 0.66, 0.14) if chest_claimable else Color(0.16, 0.50, 0.46, 0.35),
		3,
		22,
		18
	))
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override("separation", 12)
	chest_card.add_child(ch_vb)
	var ch_top := HBoxContainer.new()
	ch_top.add_theme_constant_override("separation", 16)
	ch_vb.add_child(ch_top)
	var ch_txt_vb := VBoxContainer.new()
	ch_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_txt_vb.add_theme_constant_override("separation", 6)
	ch_top.add_child(ch_txt_vb)
	ch_txt_vb.add_child(_make_label(LocalizationManager.tr_key("STAR_CHEST_TITLE", {
		"current": int(chest.get("current_stars", 0)),
		"target": int(chest.get("next_milestone", 15))
	}), 34, Color(0.56, 0.32, 0.04), true))
	var ch_desc := _make_label(LocalizationManager.tr_key("STAR_CHEST_DESC", {"target": int(chest.get("next_milestone", 15))}), 28, Color(0.20, 0.32, 0.30), false)
	ch_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ch_txt_vb.add_child(ch_desc)

	var btn_chest := Button.new()
	btn_chest.custom_minimum_size = Vector2(226, 86)
	btn_chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_chest.disabled = not chest_claimable
	if chest_claimable:
		btn_chest.text = LocalizationManager.tr_key("BTN_CLAIM", {"reward": int(chest.get("reward", 2))})
		_style_button(btn_chest, Color(0.92, 0.58, 0.10), Color(0.98, 0.68, 0.18), Color.WHITE, 28, 18)
	else:
		btn_chest.text = LocalizationManager.tr_key("BTN_IN_PROGRESS")
		_style_button(btn_chest, Color(0.76, 0.82, 0.80), Color(0.76, 0.82, 0.80), Color(0.32, 0.40, 0.40), 26, 18)
	btn_chest.pressed.connect(func():
		if SaveManager.claim_star_chest():
			AudioManager.play_sfx("star_pop", 1.15)
			_refresh_quests_ui()
			_refresh_texts()
	)
	ch_top.add_child(btn_chest)

	var ch_bar := ProgressBar.new()
	ch_bar.custom_minimum_size = Vector2(0, 22)
	ch_bar.show_percentage = false
	ch_bar.max_value = maxf(1.0, float(chest.get("next_milestone", 15)))
	ch_bar.value = minf(float(chest.get("current_stars", 0)), ch_bar.max_value)
	ch_bar.add_theme_stylebox_override("background", _make_box(Color(0.84, 0.88, 0.86), 10, Color(0, 0, 0, 0), 0, 0, 0))
	ch_bar.add_theme_stylebox_override("fill", _make_box(Color(0.96, 0.66, 0.12), 10, Color(0, 0, 0, 0), 0, 0, 0))
	ch_vb.add_child(ch_bar)
	_quests_list_box.add_child(chest_card)

	# 2. Daily Quest Cards (+1 Charm & +40 Wellness Coins!)
	var quests := SaveManager.get_daily_quest_states(today)
	for q in quests:
		var q_idx := int(q.get("idx", 0))
		var cur := int(q.get("current", 0))
		var tgt := int(q.get("target", 1))
		var reward := int(q.get("reward", 1))
		var claimed := bool(q.get("claimed", false))
		var claimable := bool(q.get("claimable", false))

		var q_card := PanelContainer.new()
		var bg := Color(0.86, 0.98, 0.90) if claimed else (Color(1.0, 0.97, 0.86) if claimable else Color(0.95, 0.98, 0.96))
		var bc := Color(0.10, 0.70, 0.40) if claimed else (Color(0.92, 0.62, 0.12) if claimable else Color(0.16, 0.50, 0.46, 0.32))
		q_card.add_theme_stylebox_override("panel", _make_box(bg, 22, bc, 3, 20, 16))
		var q_vb := VBoxContainer.new()
		q_vb.add_theme_constant_override("separation", 12)
		q_card.add_child(q_vb)

		var q_hb := HBoxContainer.new()
		q_hb.add_theme_constant_override("separation", 16)
		q_vb.add_child(q_hb)

		var q_lbl := _make_label(LocalizationManager.tr_key(str(q.get("key", "QUEST_CHAINS")), {
			"current": mini(cur, tgt),
			"target": tgt
		}), 30, Color(0.06, 0.26, 0.24), true)
		q_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_hb.add_child(q_lbl)

		var q_btn := Button.new()
		q_btn.custom_minimum_size = Vector2(236, 84)
		q_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q_btn.disabled = not claimable
		if claimed:
			q_btn.text = LocalizationManager.tr_key("BTN_CLAIMED")
			_style_button(q_btn, Color(0.12, 0.64, 0.42), Color(0.12, 0.64, 0.42), Color.WHITE, 28, 18)
		elif claimable:
			q_btn.text = "%s +40🪙" % LocalizationManager.tr_key("BTN_CLAIM", {"reward": reward})
			_style_button(q_btn, Color(0.92, 0.58, 0.10), Color(0.98, 0.68, 0.18), Color.WHITE, 26, 18)
		else:
			q_btn.text = LocalizationManager.tr_key("BTN_IN_PROGRESS")
			_style_button(q_btn, Color(0.76, 0.82, 0.80), Color(0.76, 0.82, 0.80), Color(0.32, 0.40, 0.40), 26, 18)
		q_btn.pressed.connect(func():
			if SaveManager.claim_daily_quest(today, q_idx):
				AudioManager.play_sfx("star_pop", 1.12)
				_refresh_quests_ui()
				_refresh_texts()
		)
		q_hb.add_child(q_btn)

		var q_bar := ProgressBar.new()
		q_bar.custom_minimum_size = Vector2(0, 20)
		q_bar.show_percentage = false
		q_bar.max_value = maxf(1.0, float(tgt))
		q_bar.value = minf(float(cur), q_bar.max_value)
		q_bar.add_theme_stylebox_override("background", _make_box(Color(0.84, 0.88, 0.86), 9, Color(0, 0, 0, 0), 0, 0, 0))
		q_bar.add_theme_stylebox_override("fill", _make_box(Color(0.10, 0.72, 0.46) if (claimed or claimable) else Color(0.16, 0.60, 0.74), 9, Color(0, 0, 0, 0), 0, 0, 0))
		q_vb.add_child(q_bar)
		_quests_list_box.add_child(q_card)


func _select_board_theme(theme_id: String) -> void:
	if not SaveManager.is_board_theme_unlocked(theme_id):
		AudioManager.play_sfx("invalid_path", 1.0, -3.0)
		return
	AudioManager.play_sfx("menu_button")
	GameManager.trigger_haptic(14)
	SaveManager.set_setting("board_theme", theme_id)
	if is_instance_valid(_board_renderer):
		_board_renderer.set_board_theme(theme_id)
	_sync_settings_ui()


func _sync_settings_ui() -> void:
	var lang := LocalizationManager.current_locale
	_btn_lang_en.text = LocalizationManager.tr_key("SETTINGS_LANG_EN")
	_btn_lang_id.text = LocalizationManager.tr_key("SETTINGS_LANG_ID")
	var en_col := Color(0.09, 0.62, 0.47) if lang == "en" else Color(0.32, 0.44, 0.44)
	var id_col := Color(0.09, 0.62, 0.47) if lang == "id" else Color(0.32, 0.44, 0.44)
	_style_button(_btn_lang_en, en_col, en_col.lightened(0.1), Color.WHITE, 28, 16)
	_style_button(_btn_lang_id, id_col, id_col.lightened(0.1), Color.WHITE, 28, 16)

	if is_instance_valid(_chk_large_text):
		_chk_large_text.set_pressed_no_signal(bool(SaveManager.get_setting("large_text", true)))
	_slider_music.set_value_no_signal(float(SaveManager.get_setting("music_volume", 0.78)))
	_chk_music_mute.set_pressed_no_signal(bool(SaveManager.get_setting("music_muted", false)))
	_slider_sfx.set_value_no_signal(float(SaveManager.get_setting("sfx_volume", 0.85)))
	_chk_sfx_mute.set_pressed_no_signal(bool(SaveManager.get_setting("sfx_muted", false)))
	_chk_reduce_motion.set_pressed_no_signal(bool(SaveManager.get_setting("reduce_motion", false)))
	_chk_screen_shake.set_pressed_no_signal(bool(SaveManager.get_setting("screen_shake", true)))
	if is_instance_valid(_chk_haptics):
		_chk_haptics.set_pressed_no_signal(bool(SaveManager.get_setting("haptics", true)))
	if is_instance_valid(_chk_stage_facts):
		_chk_stage_facts.set_pressed_no_signal(bool(SaveManager.get_setting("show_stage_facts", true)))

	var cur_thm := str(SaveManager.get_setting("board_theme", "garden"))
	var theme_specs := [
		[_btn_theme_garden, "garden", "THEME_GARDEN", 1, Color(0.09, 0.62, 0.47)],
		[_btn_theme_sunset, "sunset", "THEME_SUNSET", 3, Color(0.84, 0.42, 0.24)],
		[_btn_theme_starlight, "starlight", "THEME_STARLIGHT", 6, Color(0.24, 0.30, 0.66)]
	]
	for sp in theme_specs:
		var btn: Button = sp[0]
		if not is_instance_valid(btn):
			continue
		var tid: String = sp[1]
		var name_txt := LocalizationManager.tr_key(str(sp[2]))
		var req_rank: int = sp[3]
		var col: Color = sp[4]
		var open := SaveManager.is_board_theme_unlocked(tid)
		btn.disabled = not open
		if open:
			btn.text = ("✓ " if cur_thm == tid else "") + name_txt
			var bg := col if cur_thm == tid else Color(0.35, 0.46, 0.46)
			_style_button(btn, bg, bg.lightened(0.1), Color.WHITE, 28, 14)
		else:
			btn.text = "%s\n(%s)" % [name_txt, LocalizationManager.tr_key("THEME_LOCKED_RANK", {"rank": req_rank})]
			_style_button(btn, Color(0.74, 0.79, 0.78), Color(0.74, 0.79, 0.78), Color(0.32, 0.38, 0.38), 24, 14)
	_refresh_jukebox_widgets()


func _on_hud_jukebox_pressed() -> void:
	AudioManager.play_sfx("menu_button")
	GameManager.trigger_haptic(12)
	AudioManager.cycle_jukebox_quick()
	_refresh_jukebox_widgets()
	show_jukebox_toast()


func show_jukebox_toast(custom_text: String = "") -> void:
	if not is_instance_valid(_jukebox_toast_panel) or not is_instance_valid(_jukebox_toast_lbl):
		return
	var info := AudioManager.get_jukebox_display_info()
	_jukebox_toast_lbl.text = custom_text if custom_text != "" else str(info.get("toast_text", ""))
	if is_instance_valid(_jukebox_toast_tween):
		_jukebox_toast_tween.kill()
		_jukebox_toast_tween = null
	_jukebox_toast_panel.visible = true
	_jukebox_toast_panel.modulate = Color(1, 1, 1, 1)
	if DisplayServer.get_name() == "headless" or GameManager.is_reduce_motion():
		_jukebox_toast_tween = create_tween()
		_jukebox_toast_tween.tween_interval(1.8)
		_jukebox_toast_tween.tween_callback(func():
			if is_instance_valid(_jukebox_toast_panel):
				_jukebox_toast_panel.visible = false
		)
		return
	_jukebox_toast_panel.pivot_offset = Vector2(450, 36)
	_jukebox_toast_panel.scale = Vector2(0.88, 0.88)
	_jukebox_toast_panel.modulate.a = 0.0
	_jukebox_toast_tween = create_tween()
	_jukebox_toast_tween.set_parallel(true)
	_jukebox_toast_tween.tween_property(_jukebox_toast_panel, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_jukebox_toast_tween.tween_property(_jukebox_toast_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_jukebox_toast_tween.set_parallel(false)
	_jukebox_toast_tween.tween_interval(1.9)
	_jukebox_toast_tween.tween_property(_jukebox_toast_panel, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_jukebox_toast_tween.tween_callback(func():
		if is_instance_valid(_jukebox_toast_panel):
			_jukebox_toast_panel.visible = false
	)


func _on_audio_jukebox_changed(_mode: String, _track: String) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	_refresh_jukebox_widgets()


func _refresh_jukebox_widgets() -> void:
	var info := AudioManager.get_jukebox_display_info()
	var mode := str(info.get("mode", "auto"))
	var icon := "🎵"
	var hud_col := Color(0.38, 0.22, 0.78)
	if mode == "shuffle":
		icon = "🔀"
		hud_col = Color(0.09, 0.56, 0.62)
	elif mode == "locked":
		icon = "🎶"
		hud_col = Color(0.68, 0.24, 0.62)
	elif mode == "mute":
		icon = "🔇"
		hud_col = Color(0.38, 0.44, 0.46)

	if is_instance_valid(_btn_game_jukebox):
		_btn_game_jukebox.text = icon
		_style_button(_btn_game_jukebox, hud_col, hud_col.lightened(0.10), Color.WHITE, 26, 16, 6, 4)
	if is_instance_valid(_btn_arc_jukebox):
		_btn_arc_jukebox.text = icon
		_style_button(_btn_arc_jukebox, hud_col, hud_col.lightened(0.10), Color.WHITE, 25, 16, 6, 4)
	if is_instance_valid(_chk_music_mute):
		_chk_music_mute.set_pressed_no_signal(AudioManager.is_music_effectively_muted())
	if is_instance_valid(_lbl_set_jukebox_title):
		_lbl_set_jukebox_title.text = LocalizationManager.tr_key("JUKEBOX_SECTION_TITLE")
	if is_instance_valid(_lbl_set_jukebox_now):
		_lbl_set_jukebox_now.text = str(info.get("now_playing", ""))
	if is_instance_valid(_btn_jb_prev):
		_btn_jb_prev.text = LocalizationManager.tr_key("JUKEBOX_BTN_PREV")
	if is_instance_valid(_btn_jb_next):
		_btn_jb_next.text = LocalizationManager.tr_key("JUKEBOX_BTN_NEXT")
	if is_instance_valid(_btn_jb_mode):
		_btn_jb_mode.text = LocalizationManager.tr_key("JUKEBOX_BTN_MODE", {"mode": str(info.get("mode_label", ""))})
		var m_col := Color(0.09, 0.58, 0.44)
		if mode == "shuffle":
			m_col = Color(0.10, 0.50, 0.66)
		elif mode == "locked":
			m_col = Color(0.64, 0.24, 0.60)
		elif mode == "mute":
			m_col = Color(0.42, 0.46, 0.48)
		_style_button(_btn_jb_mode, m_col, m_col.lightened(0.10), Color.WHITE, 23, 14, 8, 6)


func _on_language_changed(_locale: String) -> void:
	if is_queued_for_deletion():
		return
	_refresh_texts()


func _refresh_texts() -> void:
	# Welcome Onboarding Screen bilingual texts & language toggle styling
	if is_instance_valid(_lbl_welcome_title):
		_lbl_welcome_title.text = LocalizationManager.tr_key("WELCOME_TITLE")
		_lbl_welcome_sub.text = LocalizationManager.tr_key("WELCOME_SUBTITLE")
		_lbl_w_c1_t.text = LocalizationManager.tr_key("WELCOME_CARD1_TITLE")
		_lbl_w_c1_b.text = LocalizationManager.tr_key("WELCOME_CARD1_BODY")
		_lbl_w_c2_t.text = LocalizationManager.tr_key("WELCOME_CARD2_TITLE")
		_lbl_w_c2_b.text = LocalizationManager.tr_key("WELCOME_CARD2_BODY")
		_lbl_w_c3_t.text = LocalizationManager.tr_key("WELCOME_CARD3_TITLE")
		_lbl_w_c3_b.text = LocalizationManager.tr_key("WELCOME_CARD3_BODY")
		_btn_welcome_start.text = LocalizationManager.tr_key("WELCOME_BTN_START")
		var w_en_col := Color(0.09, 0.62, 0.47) if LocalizationManager.current_locale == "en" else Color(0.30, 0.44, 0.46)
		var w_id_col := Color(0.09, 0.62, 0.47) if LocalizationManager.current_locale == "id" else Color(0.30, 0.44, 0.46)
		_style_button(_btn_welcome_en, w_en_col, w_en_col.lightened(0.10), Color.WHITE, 32, 18, 12, 8)
		_style_button(_btn_welcome_id, w_id_col, w_id_col.lightened(0.10), Color.WHITE, 32, 18, 12, 8)

	_lbl_menu_title.text = LocalizationManager.tr_key("APP_TITLE")
	_lbl_menu_sub.text = LocalizationManager.tr_key("APP_SUBTITLE")
	_lbl_menu_tagline.text = LocalizationManager.tr_key("MENU_TAGLINE")
	_lbl_menu_worktag.text = LocalizationManager.tr_key("APP_WORKING_TAG")
	if is_instance_valid(_btn_menu_intro):
		_btn_menu_intro.text = LocalizationManager.tr_key("MENU_BTN_INTRO")
	if is_instance_valid(_lbl_storyworks_title):
		_lbl_storyworks_title.text = LocalizationManager.tr_key("MENU_STORYWORKS_TITLE")
	if is_instance_valid(_lbl_storyworks_sub):
		_lbl_storyworks_sub.text = LocalizationManager.tr_key("MENU_STORYWORKS_SUB")
	if is_instance_valid(_lbl_storyworks_play):
		_lbl_storyworks_play.text = LocalizationManager.tr_key("MENU_STORYWORKS_PLAY")
	if is_instance_valid(_btn_menu_welcome):
		_btn_menu_welcome.text = "? " + LocalizationManager.tr_key("BTN_WELCOME_INFO")
	var unlocked := SaveManager.get_unlocked_level()
	var total_stars := SaveManager.get_total_stars()
	var charms := SaveManager.get_sanctuary_charms()
	var rank_info := SaveManager.get_sanctuary_rank()
	if is_instance_valid(_lbl_menu_rank):
		_lbl_menu_rank.text = LocalizationManager.tr_key("RANK_LABEL", {
			"rank": int(rank_info.get("rank", 1)),
			"tier": LocalizationManager.tr_key(str(rank_info.get("tier_key", "RANK_SEEDLING")))
		})
	if is_instance_valid(_lbl_menu_stars_chip):
		_lbl_menu_stars_chip.text = "★ %d/300" % total_stars
	if is_instance_valid(_lbl_menu_charms_chip):
		_lbl_menu_charms_chip.text = "✦ %d" % charms
	_lbl_menu_progress.text = LocalizationManager.tr_key("MENU_PROGRESS", {
		"unlocked": unlocked,
		"stars": total_stars,
		"streak": int(SaveManager.data.get("daily_streak", 0)),
		"ach": SaveManager.get_unlocked_achievement_count()
	})
	_lbl_diff_title.text = LocalizationManager.tr_key("MENU_CHOOSE_GAME")
	_btn_diff_easy.text = LocalizationManager.tr_key("DIFF_EASY_SHORT")
	_btn_diff_medium.text = LocalizationManager.tr_key("DIFF_MEDIUM_SHORT")
	_btn_diff_hard.text = LocalizationManager.tr_key("DIFF_HARD_SHORT")
	_refresh_difficulty_buttons()
	_refresh_mode_hub_cards()
	if is_instance_valid(_modal_mode_guide) and _modal_mode_guide.visible and _guide_mode_key != "":
		_populate_mode_guide(_guide_mode_key, _guide_launch_on_confirm)
	_btn_levels.text = LocalizationManager.tr_key("MENU_DOCK_LEVELS")
	if is_instance_valid(_btn_lab):
		if SaveManager.can_afford_any_organ_upgrade():
			_btn_lab.text = LocalizationManager.tr_key("BTN_LAB_READY")
			_style_button(_btn_lab, Color(0.64, 0.26, 0.88), Color(0.74, 0.36, 0.96), Color.WHITE, 30, 18, 10, 5)
		else:
			_btn_lab.text = LocalizationManager.tr_key("MENU_DOCK_LAB")
			_style_button(_btn_lab, Color(0.56, 0.24, 0.78), Color(0.66, 0.34, 0.88), Color.WHITE, 30, 18, 10, 5)
	if is_instance_valid(_lbl_fact_title):
		_lbl_fact_title.text = LocalizationManager.tr_key("FACT_TITLE")
	if is_instance_valid(_btn_fact_shuffle):
		_btn_fact_shuffle.text = LocalizationManager.tr_key("FACT_SHUFFLE")
	if is_instance_valid(_btn_fact_start):
		_btn_fact_start.text = LocalizationManager.tr_key("FACT_START")
	if not _current_fact.is_empty():
		_display_fact(_current_fact)
	_refresh_organ_lab_ui()
	var unclaimed := SaveManager.get_unclaimed_rewards_count()
	if is_instance_valid(_btn_quests):
		if unclaimed > 0:
			_btn_quests.text = LocalizationManager.tr_key("BTN_QUESTS_READY", {"count": unclaimed})
			_style_button(_btn_quests, Color(0.94, 0.56, 0.08), Color(1.0, 0.66, 0.16), Color.WHITE, 30, 18, 10, 5)
		else:
			_btn_quests.text = LocalizationManager.tr_key("MENU_DOCK_QUESTS")
			_style_button(_btn_quests, Color(0.86, 0.54, 0.12), Color(0.94, 0.62, 0.18), Color.WHITE, 30, 18, 10, 5)
	_btn_endless.text = LocalizationManager.tr_key("BTN_ENDLESS")
	_btn_daily.text = LocalizationManager.tr_key("BTN_DAILY")
	_btn_almanac.text = LocalizationManager.tr_key("MENU_DOCK_ALMANAC")
	_btn_howto.text = LocalizationManager.tr_key("BTN_HOW_TO_PLAY")
	_btn_settings.text = LocalizationManager.tr_key("MENU_DOCK_SETTINGS")
	_btn_credits.text = LocalizationManager.tr_key("BTN_CREDITS")

	_lbl_levels_title.text = LocalizationManager.tr_key("LEVEL_SELECT_TITLE")
	_btn_levels_back.text = LocalizationManager.tr_key("BTN_BACK")
	_refresh_level_cards()

	_lbl_score_title.text = LocalizationManager.tr_key("HUD_SCORE")
	_lbl_moves_title.text = LocalizationManager.tr_key("HUD_MOVES")
	_lbl_pulse_label.text = LocalizationManager.tr_key("HUD_PULSE")
	if is_instance_valid(_btn_game_guide):
		_btn_game_guide.text = LocalizationManager.tr_key("HUD_BTN_GUIDE")
	_btn_pause.text = LocalizationManager.tr_key("BTN_PAUSE")
	_btn_game_retry.text = LocalizationManager.tr_key("BTN_RETRY")
	_refresh_hud()
	_refresh_arcade_host_static_ui()
	_refresh_captain_ult_widgets()

	_lbl_pause_title.text = LocalizationManager.tr_key("PAUSE_TITLE")
	_btn_pause_resume.text = LocalizationManager.tr_key("BTN_RESUME")
	_btn_pause_retry.text = LocalizationManager.tr_key("BTN_RETRY")
	_btn_pause_settings.text = LocalizationManager.tr_key("BTN_SETTINGS")
	_btn_pause_menu.text = LocalizationManager.tr_key("BTN_MENU")

	_lbl_win_title.text = LocalizationManager.tr_key("WIN_TITLE")
	_btn_win_retry.text = LocalizationManager.tr_key("BTN_RETRY")
	_btn_win_menu.text = LocalizationManager.tr_key("BTN_MENU")

	_lbl_lose_title.text = LocalizationManager.tr_key("LOSE_TITLE")
	_btn_lose_retry.text = LocalizationManager.tr_key("BTN_RETRY")
	_btn_lose_levels.text = LocalizationManager.tr_key("BTN_LEVELS")
	_btn_lose_menu.text = LocalizationManager.tr_key("BTN_MENU")

	_lbl_set_title.text = LocalizationManager.tr_key("SETTINGS_TITLE")
	if is_instance_valid(_chk_large_text):
		_chk_large_text.text = LocalizationManager.tr_key("SETTINGS_LARGE_TEXT")
	_lbl_set_lang.text = LocalizationManager.tr_key("SETTINGS_LANGUAGE")
	_lbl_set_music.text = LocalizationManager.tr_key("SETTINGS_MUSIC")
	_lbl_set_sfx.text = LocalizationManager.tr_key("SETTINGS_SFX")
	_chk_music_mute.text = LocalizationManager.tr_key("SETTINGS_MUTE")
	_chk_sfx_mute.text = LocalizationManager.tr_key("SETTINGS_MUTE")
	_chk_reduce_motion.text = LocalizationManager.tr_key("SETTINGS_REDUCE_MOTION")
	_chk_screen_shake.text = LocalizationManager.tr_key("SETTINGS_SCREEN_SHAKE")
	if is_instance_valid(_chk_haptics):
		_chk_haptics.text = LocalizationManager.tr_key("SETTINGS_HAPTICS")
	if is_instance_valid(_chk_stage_facts):
		_chk_stage_facts.text = LocalizationManager.tr_key("SETTINGS_STAGE_FACTS")
	if is_instance_valid(_lbl_set_theme):
		_lbl_set_theme.text = LocalizationManager.tr_key("SETTINGS_BOARD_THEME")
	_btn_set_reset.text = LocalizationManager.tr_key("BTN_RESET_PROGRESS")
	_btn_set_close.text = LocalizationManager.tr_key("BTN_CLOSE")
	_sync_settings_ui()

	_lbl_howto_title.text = LocalizationManager.tr_key("HOWTO_TITLE")
	_lbl_howto_body.text = LocalizationManager.tr_key("HOWTO_BODY")
	_btn_howto_close.text = LocalizationManager.tr_key("BTN_CLOSE")

	_lbl_credits_title.text = LocalizationManager.tr_key("CREDITS_TITLE")
	_lbl_credits_body.text = LocalizationManager.tr_key("CREDITS_BODY")
	_btn_credits_close.text = LocalizationManager.tr_key("BTN_CLOSE")

	_refresh_almanac_ui()
	_refresh_quests_ui()

	_lbl_reset_msg.text = LocalizationManager.tr_key("SETTINGS_RESET_CONFIRM")
	_btn_reset_confirm.text = LocalizationManager.tr_key("BTN_CONFIRM")
	_btn_reset_cancel.text = LocalizationManager.tr_key("BTN_CANCEL")
	if is_instance_valid(_btn_set_pass):
		_btn_set_pass.text = LocalizationManager.tr_key("SETTINGS_PASS_BTN")
	_refresh_pass_ui()


func _open_pass_modal() -> void:
	if is_instance_valid(_lbl_pass_msg):
		_lbl_pass_msg.visible = false
	_refresh_pass_ui()
	_open_modal(_modal_pass)


func _open_account_modal() -> void:
	if is_instance_valid(_lbl_acc_msg):
		_lbl_acc_msg.visible = false
	_refresh_pass_ui()
	_open_modal(_modal_account)


func _on_billing_message(text: String, is_error: bool) -> void:
	var col := Color(0.76, 0.18, 0.18) if is_error else Color(0.08, 0.48, 0.36)
	if is_instance_valid(_lbl_pass_msg):
		_lbl_pass_msg.text = text
		_lbl_pass_msg.add_theme_color_override("font_color", col)
		_lbl_pass_msg.visible = true
	if is_instance_valid(_lbl_acc_msg):
		_lbl_acc_msg.text = text
		_lbl_acc_msg.add_theme_color_override("font_color", col)
		_lbl_acc_msg.visible = true
	_refresh_pass_ui()


func _refresh_pass_ui() -> void:
	if not has_node("/root/SubscriptionManager"):
		return
	var sm := SubscriptionManager
	var is_sub := sm.is_subscribed()
	var is_exp := sm.is_free_time_expired()
	var rem_str := sm.get_remaining_formatted()
	var lang := LocalizationManager.current_locale

	# 1. Menu status pill
	if is_instance_valid(_btn_menu_pass_pill):
		if is_sub:
			_btn_menu_pass_pill.text = LocalizationManager.tr_key("PASS_PILL_ACTIVE")
			_style_button(_btn_menu_pass_pill, Color(0.78, 0.54, 0.08, 0.96), Color(0.88, 0.64, 0.14, 0.98), Color(0.14, 0.08, 0.02), 26, 22, 18, 5)
		elif is_exp:
			_btn_menu_pass_pill.text = LocalizationManager.tr_key("PASS_PILL_EXPIRED")
			_style_button(_btn_menu_pass_pill, Color(0.76, 0.22, 0.18, 0.96), Color(0.86, 0.28, 0.22, 0.98), Color.WHITE, 26, 22, 18, 5)
		else:
			_btn_menu_pass_pill.text = LocalizationManager.tr_key("PASS_PILL_FREE", {"time": rem_str})
			_style_button(_btn_menu_pass_pill, Color(0.14, 0.12, 0.34, 0.95), Color(0.22, 0.18, 0.48, 0.98), Color(1.0, 0.94, 0.58), 26, 22, 18, 5)

	# 2. In-game HUD & Arcade Host HUD mini timer pills (hidden for active dr. Erta Pass members)
	for pair in [[_hud_timer_pill, _lbl_hud_free_timer], [_arc_timer_pill, _lbl_arc_free_timer]]:
		var t_pill: PanelContainer = pair[0]
		var t_lbl: Label = pair[1]
		if is_instance_valid(t_pill) and is_instance_valid(t_lbl):
			t_pill.visible = not is_sub
			if not is_sub:
				if sm.is_grace_finish_active() or is_exp:
					t_lbl.text = LocalizationManager.tr_key("PASS_HUD_GRACE")
					t_lbl.add_theme_color_override("font_color", Color(1.0, 0.66, 0.44))
				else:
					t_lbl.text = LocalizationManager.tr_key("PASS_HUD_FREE", {"time": rem_str})
					var low_time := sm.get_remaining_free_seconds() <= 120
					t_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36) if low_time else Color(1.0, 0.94, 0.68))

	# 3. dr. Erta Pass Paywall modal
	if is_instance_valid(_lbl_pass_title):
		_lbl_pass_title.text = LocalizationManager.tr_key("PASS_TITLE")
		_lbl_pass_sub.text = LocalizationManager.tr_key("PASS_SUBTITLE")
		if is_sub:
			var exp_date := sm.get_entitlement_expiry_date_str()
			_lbl_pass_status.text = LocalizationManager.tr_key("PASS_ACTIVE_BANNER") + (("\n" + LocalizationManager.tr_key("PASS_ACTIVE_UNTIL", {"date": exp_date})) if exp_date != "" else "")
		elif is_exp:
			_lbl_pass_status.text = LocalizationManager.tr_key("PASS_EXPIRED_BANNER")
		else:
			_lbl_pass_status.text = LocalizationManager.tr_key("PASS_FREE_BANNER", {"time": rem_str})

		_lbl_pass_perks.text = "%s\n%s\n%s" % [
			LocalizationManager.tr_key("PASS_PERK_1"),
			LocalizationManager.tr_key("PASS_PERK_2"),
			LocalizationManager.tr_key("PASS_PERK_3")
		]

		var y_price := sm.get_plan_price_display("yearly", lang)
		var m_price := sm.get_plan_price_display("monthly", lang)
		var save_pct := sm.get_yearly_save_pct()
		_btn_plan_yearly.text = "%s  •  %s\n%s" % [
			LocalizationManager.tr_key("PASS_PLAN_YEARLY"),
			y_price,
			LocalizationManager.tr_key("PASS_PLAN_YEARLY_SUB", {"pct": save_pct})
		]
		_btn_plan_monthly.text = "%s  •  %s\n%s" % [
			LocalizationManager.tr_key("PASS_PLAN_MONTHLY"),
			m_price,
			LocalizationManager.tr_key("PASS_PLAN_MONTHLY_SUB")
		]
		var y_sel := (_selected_pass_plan == "yearly")
		_style_button(_btn_plan_yearly,
			Color(0.18, 0.12, 0.44) if y_sel else Color(0.92, 0.94, 0.96),
			Color(0.24, 0.18, 0.56) if y_sel else Color(0.86, 0.90, 0.94),
			Color(1.0, 0.92, 0.52) if y_sel else Color(0.16, 0.24, 0.30), 28, 22, 18, 12)
		_style_button(_btn_plan_monthly,
			Color(0.18, 0.12, 0.44) if not y_sel else Color(0.92, 0.94, 0.96),
			Color(0.24, 0.18, 0.56) if not y_sel else Color(0.86, 0.90, 0.94),
			Color(1.0, 0.92, 0.52) if not y_sel else Color(0.16, 0.24, 0.30), 28, 22, 18, 12)

		_btn_plan_yearly.visible = not is_sub
		_btn_plan_monthly.visible = not is_sub
		_btn_pass_subscribe.visible = not is_sub
		_btn_pass_subscribe.text = LocalizationManager.tr_key("PASS_BTN_SUBSCRIBE")
		_btn_pass_account.text = LocalizationManager.tr_key("PASS_BTN_ACCOUNT")
		_btn_pass_restore.text = LocalizationManager.tr_key("PASS_BTN_RESTORE")
		_btn_pass_close.text = LocalizationManager.tr_key("PASS_BTN_TOMORROW") if (is_exp and not is_sub) else LocalizationManager.tr_key("BTN_CLOSE")
		_lbl_pass_legal.text = LocalizationManager.tr_key("PASS_LEGAL_NOTE")

	# 4. dr. Erta Account modal
	if is_instance_valid(_lbl_acc_title):
		var signed := sm.is_signed_in()
		_lbl_acc_title.text = LocalizationManager.tr_key("ACC_TITLE")
		_lbl_acc_sub.text = LocalizationManager.tr_key("ACC_SUBTITLE")
		_lbl_acc_status.text = LocalizationManager.tr_key("ACC_STATUS_SIGNED", {"email": sm.get_account_email()}) if signed else LocalizationManager.tr_key("ACC_STATUS_GUEST")
		_inp_acc_email.placeholder_text = LocalizationManager.tr_key("ACC_EMAIL_PH")
		_inp_acc_pass.placeholder_text = LocalizationManager.tr_key("ACC_PASS_PH")
		_inp_acc_email.visible = not signed
		_inp_acc_pass.visible = not signed
		_btn_acc_signin.visible = not signed
		_btn_acc_signup.visible = not signed
		_btn_acc_reset.visible = not signed
		_btn_acc_sync.visible = signed
		_btn_acc_signout.visible = signed
		_btn_acc_delete.visible = signed
		_btn_acc_signin.text = LocalizationManager.tr_key("ACC_BTN_SIGNIN")
		_btn_acc_signup.text = LocalizationManager.tr_key("ACC_BTN_SIGNUP")
		_btn_acc_reset.text = LocalizationManager.tr_key("ACC_BTN_RESET")
		_btn_acc_sync.text = LocalizationManager.tr_key("ACC_BTN_SYNC")
		_btn_acc_signout.text = LocalizationManager.tr_key("ACC_BTN_SIGNOUT")
		_btn_acc_delete.text = LocalizationManager.tr_key("ACC_BTN_DELETE")
		_btn_acc_close.text = LocalizationManager.tr_key("BTN_BACK")


func _update_safe_area() -> void:
	var vp_sz := get_viewport_rect().size
	if size.x > 60.0 and size.y > 60.0:
		vp_sz = Vector2(
			minf(vp_sz.x, size.x) if vp_sz.x > 0.0 else size.x,
			minf(vp_sz.y, size.y) if vp_sz.y > 0.0 else size.y
		)
	elif vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1080.0, 2400.0)
	var pad_l := 20
	var pad_r := 20
	# Extra top margin on tall modern phones (Android punch-hole camera cutouts) while keeping 1080x1920 tight
	var pad_t := 64 if (OS.get_name() == "Android" or vp_sz.y >= 2100.0) else 22
	var pad_b := 22

	if OS.get_name() == "Android" or OS.get_name() == "iOS":
		var win_sz := DisplayServer.window_get_size()
		if win_sz.x > 0 and win_sz.y > 0 and vp_sz.x > 0 and vp_sz.y > 0:
			var safe := DisplayServer.get_display_safe_area()
			if safe.size.x > 0 and safe.size.y > 0:
				var sx := vp_sz.x / float(win_sz.x)
				var sy := vp_sz.y / float(win_sz.y)
				pad_l = maxi(pad_l, int(ceil(float(safe.position.x) * sx)) + 12)
				pad_t = maxi(pad_t, int(ceil(float(safe.position.y) * sy)) + 14)
				var right_inset := win_sz.x - (safe.position.x + safe.size.x)
				var bot_inset := win_sz.y - (safe.position.y + safe.size.y)
				pad_r = maxi(pad_r, int(ceil(float(right_inset) * sx)) + 12)
				pad_b = maxi(pad_b, int(ceil(float(bot_inset) * sy)) + 14)

	_safe_margin.add_theme_constant_override("margin_left", pad_l)
	_safe_margin.add_theme_constant_override("margin_right", pad_r)
	_safe_margin.add_theme_constant_override("margin_top", pad_t)
	_safe_margin.add_theme_constant_override("margin_bottom", pad_b)

	# Keep all modals & scroll bodies inside viewport bounds across 16:9 (1080x1920) to 20:9+ (1440x3200)!
	var avail_w := maxf(680.0, vp_sz.x - float(pad_l + pad_r) - 16.0)
	var avail_h := maxf(940.0, vp_sz.y - float(pad_t + pad_b) - 28.0)
	for m in _all_modals():
		if not is_instance_valid(m):
			continue
		if m.has_meta("is_fullscreen_modal"):
			m.custom_minimum_size = Vector2(minf(1024.0, avail_w), clampf(avail_h, 960.0, 2140.0))
		elif m.has_meta("base_modal_width"):
			var bw := float(int(m.get_meta("base_modal_width")))
			m.custom_minimum_size.x = minf(bw, avail_w)
		if m.has_meta("body_scroll"):
			var sc: ScrollContainer = m.get_meta("body_scroll")
			if is_instance_valid(sc):
				if m == _modal_settings:
					sc.custom_minimum_size.y = clampf(avail_h - 260.0, 520.0, 1140.0)
				elif m == _modal_mode_guide:
					sc.custom_minimum_size.y = clampf(avail_h - 460.0, 480.0, 1020.0)
				else:
					sc.custom_minimum_size.y = clampf(avail_h - 300.0, 420.0, 920.0)


func _handle_back_request() -> void:
	if _current_screen == "splash" and is_instance_valid(_intro_player) and _intro_player.is_playing:
		_intro_player.skip_intro()
		return
	if _modal_dim.visible:
		if _modal_pause.visible:
			resume_game()
		elif is_instance_valid(_modal_account) and _modal_account.visible:
			_open_pass_modal()
		elif is_instance_valid(_modal_reset_confirm) and _modal_reset_confirm.visible:
			_open_modal(_modal_settings)
		elif _lab_return_to_arcade_over and is_instance_valid(_modal_lab) and _modal_lab.visible and is_instance_valid(_modal_arcade_over):
			_lab_return_to_arcade_over = false
			_refresh_texts()
			_open_modal(_modal_arcade_over)
		elif _settings_return_to_pause and ((is_instance_valid(_modal_howto) and _modal_howto.visible) or (is_instance_valid(_modal_credits) and _modal_credits.visible) or (is_instance_valid(_modal_pass) and _modal_pass.visible)):
			_open_modal(_modal_settings)
		elif _settings_return_to_pause and is_instance_valid(_modal_settings) and _modal_settings.visible:
			_open_modal(_modal_pause)
		elif not _modal_win.visible and not _modal_lose.visible and not (is_instance_valid(_modal_arcade_over) and _modal_arcade_over.visible) and not (is_instance_valid(_modal_arcade_level_up) and _modal_arcade_level_up.visible):
			_close_modals()
	elif _current_screen == "game" or _current_screen == "arcade":
		pause_game()
	elif _current_screen == "levels" or _current_screen == "welcome":
		SaveManager.set_setting("welcome_seen", true)
		show_screen("menu")
	elif _current_screen == "menu":
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_handle_back_request()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()
	elif what == NOTIFICATION_RESIZED:
		if is_instance_valid(_safe_margin):
			_update_safe_area()


func get_layout_metrics() -> Dictionary:
	return {
		"viewport_size": get_viewport_rect().size,
		"board_host_size": _board_host.size if is_instance_valid(_board_host) else Vector2.ZERO,
		"board_rect": _board_renderer.get_board_rect() if is_instance_valid(_board_renderer) else Rect2(),
		"cell_px": _board_renderer.cell_px if is_instance_valid(_board_renderer) else 0,
		"hud_rect": _hud_panel.get_global_rect() if is_instance_valid(_hud_panel) else Rect2(),
		"bottom_rect": _bottom_panel.get_global_rect() if is_instance_valid(_bottom_panel) else Rect2()
	}
