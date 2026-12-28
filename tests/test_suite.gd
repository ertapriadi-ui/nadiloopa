extends SceneTree
## Headless automated QA suite & 100-level solvability simulator for NADILOOPA v2.0.

var _ran: bool = false
var _failures: Array[String] = []
var _passes: int = 0

var _save_mgr: Node
var _loc_mgr: Node
var _audio_mgr: Node
var _game_mgr: Node


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true

	_save_mgr = root.get_node("SaveManager")
	_loc_mgr = root.get_node("LocalizationManager")
	_audio_mgr = root.get_node("AudioManager")
	_game_mgr = root.get_node("GameManager")

	print("=== NADILOOPA v2.3 AUTOMATED QA SUITE START ===")
	_test_grid_bounds_and_84_slots()
	_test_chain_rules_backtrack_and_touch_signal()
	_test_nadi_loop_8way_and_bonus()
	_test_endpoint_orientation_and_pre_refill_pulse()
	_test_booster_hazard_armor_bloom_and_lock_expiry()
	_test_tactical_care_abilities()
	_test_detox_bomb_and_mega_combos()
	_test_catastrophic_toxic_combo()
	_test_dynamic_health_events()
	_test_medical_fact_deck_and_organ_upgrades()
	_test_board_renderer_tutorial_stage_init()
	_test_harmony_fever_mode()
	_test_second_wind_revival()
	_test_gravity_refill_and_reshuffle()
	_test_scoring_moves_win_lose()
	_test_persistence_and_corrupt_recovery()
	_test_daily_quests_star_chests_and_rank()
	_test_bilingual_sprites_and_audio_assets()
	_test_obstacles_and_chapter_biomes()
	_test_dr_erta_pass_and_daily_timer()
	_test_arcade_mini_games()
	_test_smooth_animations_and_xl_readability()
	_test_v33_concurrent_swap_skill_shooter_and_fever()
	_test_v34_eight_mode_sanctuary_hub()
	_test_v35_android_touch_guard_tutorials_and_medals()
	_test_v36_intro_cinematic_icons_and_polished_menu()
	_test_v361_anti_freeze_touch_release_and_modal_state_audit()
	_test_v37_organ_perks_difficulty_revive_archive_and_circuit()
	_test_v38_zero_board_shift_full_memory_and_arcade_level_up()
	_test_v39_storyworks_boot_snappy_animations_and_xl_scaling()
	_test_v40_captain_ultimates_golden_capsules_art_and_hype()
	print("[QA] running _test_v41_studio_multigenre_music_foley_sfx_and_jukebox")
	_test_v41_studio_multigenre_music_foley_sfx_and_jukebox()
	print("[QA] running _test_v42_difficulty_curve")
	_test_v42_difficulty_curve()
	print("[QA] running _test_endless_and_daily_modes")
	_test_endless_and_daily_modes()
	print("[QA] running _test_all_100_levels_and_simulations")
	_test_all_100_levels_and_simulations()

	print("=== QA SUMMARY: %d assertions passed, %d failed ===" % [_passes, _failures.size()])
	for f in _failures:
		printerr("FAIL: " + f)

	quit(0 if _failures.is_empty() else 1)
	return true


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
	else:
		_failures.append(msg)
		printerr("[ASSERT FAILED] " + msg)


func _assert_eq(a: Variant, b: Variant, msg: String) -> void:
	if a == b:
		_passes += 1
	else:
		var detail := "%s (got=%s, expected=%s)" % [msg, str(a), str(b)]
		_failures.append(detail)
		printerr("[ASSERT FAILED] " + detail)


func _test_grid_bounds_and_84_slots() -> void:
	BoardState.set_difficulty_grid("hard")
	var b := BoardState.new()
	_assert_eq(BoardState.COLS, 7, "Hard grid must have 7 columns")
	_assert_eq(BoardState.ROWS, 12, "Hard grid must have 12 rows")
	_assert_eq(BoardState.TOTAL_CELLS, 84, "Hard grid must have 84 cells")
	_assert_eq(b.cells.size(), 84, "BoardState.cells array must have 84 slots")
	_assert_eq(BoardState.ORGANS.size(), 7, "7 smiling organ families defined")
	_assert_true(BoardState.is_in_bounds(Vector2i(0, 0)), "(0,0) in bounds")
	_assert_true(BoardState.is_in_bounds(Vector2i(6, 11)), "(6,11) in bounds")
	_assert_true(not BoardState.is_in_bounds(Vector2i(-1, 0)), "(-1,0) out of bounds")
	_assert_true(not BoardState.is_in_bounds(Vector2i(7, 0)), "(7,0) out of bounds")
	_assert_true(not BoardState.is_in_bounds(Vector2i(0, 12)), "(0,12) out of bounds")
	_assert_eq(BoardState.get_orthogonal_neighbors(Vector2i(0, 0)).size(), 2, "Corner (0,0) has 2 clipped orthogonal neighbors")
	_assert_eq(BoardState.get_8way_neighbors(Vector2i(0, 0)).size(), 3, "Corner (0,0) has 3 clipped 8-way neighbors")
	_assert_eq(BoardState.get_8way_neighbors(Vector2i(3, 5)).size(), 8, "Center (3,5) has 8 8-way neighbors")

	# Verify adaptive Easy (5x7) & Medium (6x9) grids
	BoardState.set_difficulty_grid("easy")
	var be := BoardState.new()
	_assert_eq(BoardState.COLS, 5, "Easy grid has 5 columns")
	_assert_eq(BoardState.ROWS, 7, "Easy grid has 7 rows")
	_assert_eq(BoardState.TOTAL_CELLS, 35, "Easy grid has 35 cells")
	_assert_eq(be.cells.size(), 35, "Easy BoardState allocates 35 cells")
	var erng := RandomNumberGenerator.new()
	erng.seed = 101
	be.populate_initial(erng, {"heart": 25, "brain": 25, "lungs": 25, "muscle": 25}, [[5, 9]], [[6, 10]], [], [[1, 3]])
	_assert_true(be.has_any_valid_chain(3), "Easy 5x7 board remaps specials cleanly & guarantees playable chain")

	BoardState.set_difficulty_grid("medium")
	var bm := BoardState.new()
	_assert_eq(BoardState.COLS, 6, "Medium grid has 6 columns")
	_assert_eq(BoardState.ROWS, 9, "Medium grid has 9 rows")
	_assert_eq(BoardState.TOTAL_CELLS, 54, "Medium grid has 54 cells")
	_assert_eq(bm.cells.size(), 54, "Medium BoardState allocates 54 cells")

	BoardState.set_difficulty_grid("hard")


func _test_chain_rules_backtrack_and_touch_signal() -> void:
	var b := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "brain")
	b.set_organ(Vector2i(1, 1), "heart")
	b.set_organ(Vector2i(2, 1), "heart")
	b.set_organ(Vector2i(2, 2), "heart")
	b.set_organ(Vector2i(3, 2), "heart")
	b.set_organ(Vector2i(1, 2), "lungs")
	b.set_special(Vector2i(0, 1), "care")
	b.set_special(Vector2i(4, 2), "overload")

	_assert_true(not ChainValidator.can_start_at(b, Vector2i(0, 1)), "Cannot start on Care")
	_assert_true(not ChainValidator.can_start_at(b, Vector2i(4, 2)), "Cannot start on Overload")
	_assert_true(ChainValidator.can_start_at(b, Vector2i(1, 1)), "Can start on unrestricted organ")

	var chain: Array[Vector2i] = []
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(1, 1)), "added", "Start tile added")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(2, 2)), "invalid", "Diagonal step rejected")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(1, 2)), "invalid", "Different organ rejected")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(2, 1)), "added", "Orthogonal step added")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(2, 2)), "added", "Second orthogonal step added")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(3, 2)), "added", "Third orthogonal step added")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(2, 1)), "invalid", "Non-loop revisit rejected when not orthogonal/eligible")
	_assert_eq(ChainValidator.try_step(b, chain, Vector2i(2, 2)), "backtrack", "Backtrack pops last tile")
	_assert_eq(chain.size(), 3, "Backtrack leaves length 3")
	_assert_true(ChainValidator.is_valid_commit(b, chain), "Length-3 valid")

	var short_chain: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1)]
	var lv := {"id": 1, "moves": 10, "initial_pulse": 100, "objectives": {"collect": {"heart": 10}}, "weights": {"heart": 25, "brain": 25, "lungs": 25, "kidneys": 25}}
	var prog := LevelManager.create_initial_progress(lv)
	var test_rng := RandomNumberGenerator.new()
	test_rng.seed = 42
	var cancel_res := ChainResolver.resolve_turn(b, short_chain, lv, prog, test_rng, _game_mgr.config.get("balance", {}))
	_assert_true(not bool(cancel_res.get("committed", true)), "Too-short chain must not commit")
	_assert_eq(int(prog["moves_left"]), 10, "Cancelled short chain spends 0 moves")

	# Dynamically instantiate BoardRenderer & TouchInputController to avoid -s pre-autoload compile error
	var br_script: GDScript = load("res://scripts/ui/board_renderer.gd")
	var tic_script: GDScript = load("res://scripts/ui/touch_input_controller.gd")
	var br: Control = br_script.new()
	var tic: Control = tic_script.new()
	root.add_child(br)
	root.add_child(tic)
	tic.call("bind", br)
	tic.call("set_board_state", b)
	tic.call("set_input_enabled", true)
	var received_empty := [false]
	tic.connect("chain_updated", func(ch: Array[Vector2i]):
		if ch.is_empty():
			received_empty[0] = true
	)
	var single_arr: Array[Vector2i] = [Vector2i(1, 1)]
	tic.set("_chain", single_arr)
	tic.set("_is_dragging", true)
	tic.call("_end_drag")
	_assert_true(received_empty[0], "TouchInputController short drag cancel emits typed empty Array[Vector2i]")
	tic.queue_free()
	br.queue_free()


func _test_nadi_loop_8way_and_bonus() -> void:
	var b := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "brain")
	# 2x2 Heart square at (2,4), (3,4), (3,5), (2,5) -> loop back to (2,4)
	b.set_organ(Vector2i(2, 4), "heart")
	b.set_organ(Vector2i(3, 4), "heart")
	b.set_organ(Vector2i(3, 5), "heart")
	b.set_organ(Vector2i(2, 5), "heart")
	# Put extra Hearts far away to test 3 bonus clears + diagonal Overload at (1,3) from endpoint (2,4)!
	b.set_organ(Vector2i(0, 0), "heart")
	b.set_organ(Vector2i(6, 0), "heart")
	b.set_organ(Vector2i(6, 11), "heart")
	b.set_special(Vector2i(1, 3), "overload", 1)

	var loop_chain: Array[Vector2i] = []
	ChainValidator.try_step(b, loop_chain, Vector2i(2, 4))
	ChainValidator.try_step(b, loop_chain, Vector2i(3, 4))
	ChainValidator.try_step(b, loop_chain, Vector2i(3, 5))
	ChainValidator.try_step(b, loop_chain, Vector2i(2, 5))
	var step_res := ChainValidator.try_step(b, loop_chain, Vector2i(2, 4))
	_assert_eq(step_res, "loop", "Closing 2x2 square detects Nadi Loop")
	_assert_true(ChainValidator.is_loop(loop_chain), "is_loop true on closed 5-step circuit")
	_assert_true(ChainValidator.is_valid_commit(b, loop_chain), "Closed Nadi Loop is valid commit")

	var bal: Dictionary = _game_mgr.config.get("balance", {})
	var prev := PulseSystem.preview_endpoint(b, loop_chain, 0, 85, bal)
	_assert_true(bool(prev["is_loop"]), "Preview recognizes Nadi Loop")
	_assert_eq(int(prev["neighbors"].size()), 8, "Nadi Loop previews 8-way neighbors")
	_assert_eq(int(prev["overload_blocked"]), 1, "Loop +1 Shield blocks diagonal Overload at (1,3)")

	# Armored 2-HP Overload preview must emit overload_cracked, and unshielded Loop must flag loop_danger
	var ba := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			ba.set_organ(Vector2i(c, r), "brain")
	ba.set_organ(Vector2i(2, 4), "heart")
	ba.set_organ(Vector2i(3, 4), "heart")
	ba.set_organ(Vector2i(3, 5), "heart")
	ba.set_organ(Vector2i(2, 5), "heart")
	ba.set_special(Vector2i(1, 4), "overload", 2)
	ba.set_special(Vector2i(1, 3), "overload", 1)
	var prev_ld := PulseSystem.preview_endpoint(ba, [Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 4)], 0, 90, bal)
	_assert_eq(str(prev_ld["summary_tag"]), "loop_danger", "Nadi Loop hitting extra unshielded Overload flags loop_danger")
	_assert_eq(int(prev_ld["overload_cracked"]), 1, "Preview counts cracked 2-HP Armored Overload")
	var prev_crack := PulseSystem.preview_endpoint(ba, [Vector2i(2, 5), Vector2i(3, 4), Vector2i(2, 4)], 1, 90, bal)
	_assert_eq(str(prev_crack["summary_tag"]), "overload_cracked", "Shielded endpoint next to 2-HP Overload flags overload_cracked")

	var lv := {"id": 25, "moves": 15, "initial_pulse": 85, "objectives": {"collect": {"heart": 20}}, "weights": {"heart": 25, "brain": 25, "lungs": 25, "kidneys": 25}}
	var prog := LevelManager.create_initial_progress(lv)
	var lrng := RandomNumberGenerator.new()
	lrng.seed = 321
	var res := ChainResolver.resolve_turn(b, loop_chain, lv, prog, lrng, bal)
	_assert_true(bool(res["is_loop"]), "Turn resolved as Nadi Loop")
	_assert_eq(int(res["loop_bonus_clears"].size()), 3, "Nadi Loop clears 3 bonus matching organs")
	_assert_eq(int(res["chain_len"]), 7, "4 unique square tiles + 3 bonus clears = 7 collected")
	_assert_eq(int(res["pulse"]["overloads_neutralized"]), 1, "Diagonal Overload neutralized by loop shield")
	_assert_eq(int(prog["pulse_meter"]), 95, "Loop restored +10 Pulse from 85 to 95")


func _test_endpoint_orientation_and_pre_refill_pulse() -> void:
	var b := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "lungs")
	b.set_organ(Vector2i(2, 5), "heart")
	b.set_organ(Vector2i(3, 5), "heart")
	b.set_organ(Vector2i(4, 5), "heart")
	b.set_special(Vector2i(1, 5), "care")
	b.set_special(Vector2i(5, 5), "overload")

	var bal: Dictionary = _game_mgr.config.get("balance", {})
	var prev_lr := PulseSystem.preview_endpoint(b, [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)], 0, 100, bal)
	var prev_rl := PulseSystem.preview_endpoint(b, [Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5)], 0, 100, bal)
	_assert_eq(str(prev_lr["summary_tag"]), "overload_danger", "L->R endpoint previews Overload danger")
	_assert_eq(str(prev_rl["summary_tag"]), "care", "R->L endpoint previews Care activation")


func _test_booster_hazard_armor_bloom_and_lock_expiry() -> void:
	var b := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "kidneys")
	b.set_organ(Vector2i(1, 5), "heart")
	b.set_organ(Vector2i(2, 5), "heart")
	b.set_organ(Vector2i(3, 5), "heart")
	b.set_special(Vector2i(3, 4), "care")
	b.set_special(Vector2i(4, 5), "overload", 2) # Armored 2-HP Overload!
	b.set_special(Vector2i(3, 6), "bloom", 1)

	var bal: Dictionary = _game_mgr.config.get("balance", {})
	var lv := {"id": 35, "moves": 12, "initial_pulse": 90, "objectives": {"collect": {"heart": 50}}, "weights": {"heart": 25, "brain": 25, "lungs": 25, "kidneys": 25}}
	var prog := LevelManager.create_initial_progress(lv)
	prog["care_energy"] = 0
	var trng := RandomNumberGenerator.new()
	trng.seed = 123

	var res := ChainResolver.resolve_turn(b, [Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)], lv, prog, trng, bal)
	_assert_eq(int(res["pulse"]["care_activated"]), 1, "Care activated first")
	_assert_eq(int(res["pulse"]["blooms_collected"]), 1, "Vitality Bloom collected")
	_assert_eq(int(res["pulse"]["overloads_cracked"]), 1, "Armored Overload cracked hp 2->1")
	_assert_eq(int(res["pulse"]["overloads_neutralized"]), 0, "Armored Overload requires 2nd hit to clear")
	_assert_true(int(prog["care_energy"]) >= 38, "Bloom (+20) + chain (+18) charged Care Energy")

	# Side-chain Healthy Veggie ("care") & Antioxidant ("bloom") pop bonus ("ikut pecah") test
	var bh := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			bh.set_organ(Vector2i(c, r), "brain")
	bh.set_organ(Vector2i(1, 5), "muscle")
	bh.set_organ(Vector2i(2, 5), "muscle")
	bh.set_organ(Vector2i(3, 5), "muscle")
	bh.set_special(Vector2i(1, 4), "bloom", 1) # Adjacent to non-endpoint (1,5), outside endpoint (3,5)
	bh.set_special(Vector2i(2, 4), "care", 1) # Also adjacent to (2,5), wait (3,5) is endpoint and (2,4) is NOT orthogonal to (3,5)!
	var lvh := {"id": 40, "moves": 10, "initial_pulse": 80, "objectives": {"collect": {"muscle": 20}}, "weights": {"muscle": 25, "brain": 25, "heart": 25, "lungs": 25}}
	var progh := LevelManager.create_initial_progress(lvh)
	progh["care_energy"] = 0
	var hrng := RandomNumberGenerator.new()
	hrng.seed = 99
	var hres := ChainResolver.resolve_turn(bh, [Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)], lvh, progh, hrng, bal)
	_assert_eq(int(hres.get("healthy_popped", []).size()), 2, "Adjacent non-endpoint Healthy Veggies & Fruits pop with chain")
	_assert_eq(int(hres.get("healthy_bonus_score", 0)), 300, "Salad (120) + Antioxidant (180) grant +300 bonus points")
	_assert_eq(int(progh["pulse_meter"]), 90, "Both popped healthy tiles add +5 Pulse each (80 -> 90)")
	_assert_true(int(progh["care_energy"]) >= 38, "Both popped healthy tiles charge extra +10 Energy each")

	# Lock expiry test
	var b_haz := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b_haz.set_organ(Vector2i(c, r), "brain")
	b_haz.set_organ(Vector2i(1, 8), "heart")
	b_haz.set_organ(Vector2i(2, 8), "heart")
	b_haz.set_organ(Vector2i(3, 8), "heart")
	b_haz.set_special(Vector2i(4, 8), "overload", 1)
	b_haz.set_organ(Vector2i(0, 11), "lungs")
	b_haz.set_organ(Vector2i(1, 11), "lungs")
	b_haz.set_organ(Vector2i(2, 11), "lungs")

	var prog2 := LevelManager.create_initial_progress(lv)
	ChainResolver.resolve_turn(b_haz, [Vector2i(1, 8), Vector2i(2, 8), Vector2i(3, 8)], lv, prog2, trng, bal)
	_assert_eq(int(prog2["pulse_meter"]), 80, "Unshielded Overload deducted 10 from 90")
	var safe_chain := b_haz.find_sample_chain(3)
	ChainResolver.resolve_turn(b_haz, safe_chain, lv, prog2, trng, bal)
	var locked_after := 0
	for cdict in b_haz.cells:
		if int(cdict.get("restricted_turns", 0)) > 0:
			locked_after += 1
	_assert_eq(locked_after, 0, "1-move Overload restrictions expired after 1 player move")


func _test_tactical_care_abilities() -> void:
	var b := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "brain")
	b.set_organ(Vector2i(1, 1), "lungs", 1)
	b.set_special(Vector2i(4, 4), "overload", 2)

	var lv := {"id": 15, "objectives": {"collect": {"heart": 12}}, "weights": {"heart": 25, "brain": 25, "lungs": 25, "kidneys": 25}}
	var prog := {"collected": {"heart": 0}, "care_energy": 100, "pulse_meter": 80, "shield_charges": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 55

	var r_spark := BoosterSystem.cast_fruit_spark(b, lv, prog, rng)
	_assert_true(bool(r_spark["used"]), "Fruit Spark activated")
	_assert_eq(str(r_spark["organ"]), "heart", "Fruit Spark converts to needed objective organ")
	_assert_eq(int(r_spark["cells"].size()), 4, "Fruit Spark converted 4 cells")

	var r_flow := BoosterSystem.cast_clear_flow(b, prog, 100)
	_assert_true(bool(r_flow["used"]), "Clear Flow activated")
	_assert_eq(int(b.get_cell(Vector2i(1, 1))["restricted_turns"]), 0, "Clear Flow cleared restriction")
	_assert_eq(int(prog["pulse_meter"]), 92, "Clear Flow healed +12 Pulse")
	_assert_eq(int(b.get_cell(Vector2i(4, 4))["hp"]), 1, "Clear Flow weakened 2-HP Overload armor")

	var r_rest := BoosterSystem.cast_rest_shield(b, prog, rng, 2)
	_assert_true(bool(r_rest["used"]), "Rest Shield activated")
	_assert_eq(int(prog["shield_charges"]), 1, "Rest Shield granted +1 Shield")
	_assert_true(b.count_kind("care") >= 1, "Rest Shield spawned Care tile")

	# No-op guards
	var prog_full := {"care_energy": 100, "pulse_meter": 100, "shield_charges": 2}
	var b_clean := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b_clean.set_organ(Vector2i(c, r), "heart")
	var r_flow_noop := BoosterSystem.cast_clear_flow(b_clean, prog_full, 100)
	_assert_true(not bool(r_flow_noop["used"]), "Clear Flow blocks no-op when board clean & Pulse 100")
	_assert_eq(int(prog_full["care_energy"]), 100, "Clear Flow no-op spends 0 Care Energy")
	var r_rest_noop := BoosterSystem.cast_rest_shield(b_clean, prog_full, rng, 2)
	_assert_true(not bool(r_rest_noop["used"]), "Rest Shield blocks cast at max shields 2/2")
	_assert_eq(int(prog_full["care_energy"]), 100, "Rest Shield no-op spends 0 Care Energy")


func _test_gravity_refill_and_reshuffle() -> void:
	var b1 := BoardState.new()
	var b2 := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b1.set_organ(Vector2i(c, r), "heart")
			b2.set_organ(Vector2i(c, r), "heart")
	for p in [Vector2i(3, 9), Vector2i(3, 10), Vector2i(3, 11)]:
		b1.clear_cell(p)
		b2.clear_cell(p)
	var rng1 := RandomNumberGenerator.new()
	var rng2 := RandomNumberGenerator.new()
	rng1.seed = 7777
	rng2.seed = 7777
	var w := {"heart": 25, "brain": 25, "lungs": 25, "kidneys": 25}
	b1.apply_gravity_and_refill(rng1, w, 0)
	b2.apply_gravity_and_refill(rng2, w, 0)
	var same := true
	for i in range(BoardState.TOTAL_CELLS):
		if b1.cells[i].get("organ", "") != b2.cells[i].get("organ", ""):
			same = false
	_assert_true(same, "Seeded gravity/refill produces identical deterministic boards")

	var dead := BoardState.new()
	var pattern := ["heart", "brain", "lungs", "kidneys"]
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			dead.set_organ(Vector2i(c, r), pattern[(c + r * 2) % 4])
	_assert_true(not dead.has_any_valid_chain(3), "Checkerboard deadboard detected")
	dead.ensure_playable_board(rng1, 3, w)
	_assert_true(dead.has_any_valid_chain(3), "Deadboard reshuffled into playable state")


func _test_scoring_moves_win_lose() -> void:
	var s3 := ScoreManager.calculate_chain_score(3, 25)
	var s6 := ScoreManager.calculate_chain_score(6, 25)
	_assert_true(s6 > s3 * 2, "Long chains reward higher score")


func _test_persistence_and_corrupt_recovery() -> void:
	var tmp_path := "user://test_nadiloopa_save_v2_qa.json"
	var tmp_bak := tmp_path + ".bak"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))

	_save_mgr.set_test_save_path(tmp_path)
	_save_mgr.load_save()
	_save_mgr.set_setting("language", "id")
	_save_mgr.record_level_win(1, 3, 2100)
	_save_mgr.record_level_win(50, 2, 4800)
	_save_mgr.record_endless_run(7, 12500)
	_save_mgr.record_daily_win("2026-11-17")
	_assert_eq(int(_save_mgr.data.get("daily_streak", 0)), 1, "First daily win sets streak 1")
	_save_mgr.record_daily_win("2026-11-18")
	_assert_eq(int(_save_mgr.data.get("daily_streak", 0)), 2, "Consecutive daily win increments streak to 2")
	_save_mgr.record_daily_win("2026-11-20")
	_assert_eq(int(_save_mgr.data.get("daily_streak", 0)), 1, "Skipped day resets daily streak to 1")
	_save_mgr.unlock_achievement("ACH_HALFWAY")
	_save_mgr.save_to_disk()

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	f.store_string("{corrupt_json")
	f.close()

	_save_mgr.load_save()
	_assert_true(_save_mgr.last_load_recovered_from_corruption, "Corrupt primary save flagged recovery")
	_assert_eq(str(_save_mgr.get_setting("language", "en")), "id", "Recovered settings intact")
	_assert_true(_save_mgr.get_unlocked_level() >= 51, "Recovered 100-level progression up to 51")
	_assert_true(_save_mgr.has_achievement("ACH_HALFWAY"), "Recovered unlocked achievements")

	_save_mgr.reset_progress_keep_settings()
	_assert_eq(_save_mgr.get_unlocked_level(), 1, "Reset progress returns unlocked level to 1")
	_assert_eq(str(_save_mgr.get_setting("language", "en")), "id", "Reset progress keeps language")

	_save_mgr.clear_test_save_path()
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))
	_save_mgr.load_save()


func _test_bilingual_sprites_and_audio_assets() -> void:
	var missing: Array[String] = _loc_mgr.validate_parity()
	_assert_eq(missing.size(), 0, "Zero missing translation keys between EN and ID: " + str(missing))

	for o in BoardState.ORGANS:
		_assert_true(FileAccess.file_exists("res://assets/sprites/tiles/organ_%s.png" % o), "Organ sprite exists: %s" % o)
		_assert_true(FileAccess.file_exists("res://assets/sprites/tiles/organ_%s_happy.png" % o), "Organ happy sprite exists: %s" % o)
	for sp in ["special_care", "special_bloom", "special_overload", "special_overload_soda", "special_overload_snack", "special_overload_armor", "icon_ability_spark", "icon_ability_flow", "icon_ability_rest"]:
		_assert_true(FileAccess.file_exists("res://assets/sprites/tiles/%s.png" % sp), "Special sprite exists: %s" % sp)

	var sfx_list: Array = _audio_mgr.get_registered_sfx_names()
	_assert_true(sfx_list.size() >= 21, "At least 21 SFX events registered (%d)" % sfx_list.size())
	for k in sfx_list:
		_assert_true(FileAccess.file_exists(_audio_mgr.SFX_PATHS[k]), "SFX file exists: %s" % k)
	var mus_list: Array = _audio_mgr.get_registered_music_names()
	_assert_true(mus_list.size() >= 4, "4 original music tracks registered (%d)" % mus_list.size())
	for k in mus_list:
		_assert_true(FileAccess.file_exists(_audio_mgr.MUSIC_TRACKS[k]), "Music file exists: %s" % k)


func _test_endless_and_daily_modes() -> void:
	var ew := LevelManager.build_endless_wave_def(5)
	_assert_true(bool(ew["is_boss"]), "Endless Wave 5 marked boss")
	var dl := LevelManager.build_daily_level({"year": 2026, "month": 11, "day": 18})
	_assert_eq(str(dl["daily_date"]), "2026-11-18", "Daily date deterministic")
	var drng := RandomNumberGenerator.new()
	drng.seed = int(dl["seed"])
	var db := LevelManager.build_board_for_level(dl, drng)
	_assert_true(db.has_any_valid_chain(3), "Daily Challenge board playable")


func _test_all_100_levels_and_simulations() -> void:
	var lm := LevelManager.new()
	_assert_eq(lm.get_level_count(), 100, "Exactly 100 levels defined")

	var bal: Dictionary = _game_mgr.config.get("balance", {})
	var report_levels: Array = []
	var all_pass := 0
	var ratio_sum := 0.0
	var star3_hits := 0

	for i in range(1, 101):
		var lv := lm.get_level(i)
		var schema_errs := LevelManager.validate_level_schema(lv)
		_assert_eq(schema_errs.size(), 0, "Level %d schema valid" % i)

		var wins := 0
		var total_moves_used := 0
		var total_score_sum := 0
		var total_star_score_sum := 0
		var canonical_won := false

		for run_idx in range(3):
			var sim_seed := int(lv.get("seed", 1000 + i)) + run_idx * 17
			var sim_rng := RandomNumberGenerator.new()
			sim_rng.seed = sim_seed
			var b := LevelManager.build_board_for_level(lv, sim_rng)
			var prog := LevelManager.create_initial_progress(lv)
			var moves_used := 0
			var status := "continue"

			while status == "continue" and int(prog["moves_left"]) > 0 and int(prog["pulse_meter"]) > 0:
				if int(prog.get("pulse_meter", 100)) < 75 and int(prog.get("care_energy", 0)) >= BoosterSystem.COST_CLEAR_FLOW:
					BoosterSystem.cast_clear_flow(b, prog, 100)
				if int(prog.get("shield_charges", 0)) == 0 and int(prog.get("care_energy", 0)) >= BoosterSystem.COST_REST_SHIELD and lv.get("objectives", {}).has("neutralize_overload"):
					BoosterSystem.cast_rest_shield(b, prog, sim_rng, 2)
				if int(prog.get("care_energy", 0)) >= BoosterSystem.COST_FRUIT_SPARK:
					BoosterSystem.cast_fruit_spark(b, lv, prog, sim_rng)
				var chosen := _pick_smart_bot_chain(b, lv, prog, bal)
				if chosen.is_empty():
					break
				var res := ChainResolver.resolve_turn(b, chosen, lv, prog, sim_rng, bal)
				moves_used += 1
				status = str(res.get("status", "continue"))

			if status == "win":
				wins += 1
				if run_idx == 0:
					canonical_won = true
			total_moves_used += moves_used
			total_score_sum += int(prog.get("score", 0))
			total_star_score_sum += int(prog.get("star_score", prog.get("score", 0)))

		var win_rate := float(wins) / 3.0
		_assert_true(canonical_won, "Level %d canonical seed solvable by smart bot" % i)
		_assert_true(win_rate >= 0.66, "Level %d bot win rate >= 66%% (got %.0f%%)" % [i, win_rate * 100.0])
		if wins == 3:
			all_pass += 1

		var avg_m := float(total_moves_used) / 3.0
		var budget := maxi(1, int(lv.get("moves", 1)))
		ratio_sum += avg_m / float(budget)
		var avg_s := int(round(float(total_score_sum) / 3.0))
		var st_arr: Array = lv.get("star_thresholds", [1000, 2000, 3000])
		var avg_star_s := int(round(float(total_star_score_sum) / 3.0))
		if avg_star_s >= int(st_arr[2]):
			star3_hits += 1

		report_levels.append({
			"level_id": i,
			"chapter": int(lv.get("chapter", 1)),
			"title_en": lv.get("title_en", ""),
			"wins_of_3": wins,
			"win_rate": snappedf(win_rate, 0.01),
			"canonical_seed_won": canonical_won,
			"avg_moves_used": snappedf(avg_m, 0.1),
			"move_budget": budget,
			"move_usage_pct": snappedf((avg_m / float(budget)) * 100.0, 0.1),
			"avg_score": avg_s,
			"star_thresholds": st_arr
		})

	var avg_pct := (ratio_sum / 100.0) * 100.0
	print("100-Level Simulation Complete: %d/100 levels won 3/3 runs; avg move usage %.1f%%; %d/100 hit 3-star bar." % [all_pass, avg_pct, star3_hits])
	# v4.2.0: 3 stars must be earned (pre-bonus score, steeper curve) instead of near-automatic (was 78/100)
	_assert_true(star3_hits <= 60, "v4.2 Nadi Chain 3-star is no longer automatic (bot 3-star stages %d/100 <= 60)" % star3_hits)
	_assert_true(star3_hits >= 15, "v4.2 Nadi Chain 3-star remains reachable for skilled play (%d/100 >= 15)" % star3_hits)
	var out_report := {
		"generated_by": "tests/test_suite.gd",
		"total_levels": 100,
		"runs_per_level": 3,
		"perfect_100pct_levels": all_pass,
		"avg_move_usage_pct": snappedf(avg_pct, 0.1),
		"bot_3star_levels": star3_hits,
		"levels": report_levels
	}
	var rf := FileAccess.open("res://docs/sim_logs/level_verification_report.json", FileAccess.WRITE)
	if rf != null:
		rf.store_string(JSON.stringify(out_report, "\t", true))
		rf.close()


func _pick_smart_bot_chain(board: BoardState, lv: Dictionary, prog: Dictionary, bal: Dictionary) -> Array[Vector2i]:
	var candidates := _enumerate_candidate_chains(board, 9)
	if candidates.is_empty():
		return []

	var objs: Dictionary = lv.get("objectives", {})
	var col_req: Dictionary = objs.get("collect", {})
	var col_prog: Dictionary = prog.get("collected", {})
	var need_care := int(objs.get("activate_care", 0)) > int(prog.get("care_activated", 0))
	var need_neutralize := int(objs.get("neutralize_overload", 0)) > int(prog.get("overloads_neutralized", 0))
	var need_long := int(objs.get("long_chains", 0)) > int(prog.get("long_chains", 0))
	var shields := int(prog.get("shield_charges", 0))
	var pulse := int(prog.get("pulse_meter", 100))

	var best_chain: Array[Vector2i] = candidates[0]
	var best_score := -999999.0

	for ch in candidates:
		var organ := str(board.get_cell(ch[0]).get("organ", ""))
		var prev := PulseSystem.preview_endpoint(board, ch, shields, pulse, bal)
		var sc := float(ch.size()) * 14.0

		if col_req.has(organ):
			var rem := int(col_req[organ]) - int(col_prog.get(organ, 0))
			if rem > 0:
				sc += float(mini(ch.size(), rem)) * 45.0

		if need_long and ch.size() >= 5:
			sc += 220.0

		var care_hits := int(prev.get("care_hits", 0))
		var blocked := int(prev.get("overload_blocked", 0))
		var danger := int(prev.get("overload_unshielded", 0))

		if care_hits > 0:
			sc += (260.0 if (need_care or (need_neutralize and shields == 0)) else 95.0) * float(care_hits)
		if blocked > 0:
			sc += (320.0 if need_neutralize else 110.0) * float(blocked)
		if danger > 0:
			sc -= 380.0 * float(danger)

		if sc > best_score:
			best_score = sc
			best_chain = ch

	return best_chain


func _enumerate_candidate_chains(board: BoardState, max_depth: int = 8) -> Array[Array]:
	var results: Array[Array] = []
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			var p := Vector2i(c, r)
			if not ChainValidator.can_start_at(board, p):
				continue
			var organ := str(board.get_cell(p).get("organ", ""))
			var path: Array[Vector2i] = [p]
			var used := {p: true}
			_dfs_collect(board, organ, path, used, results, max_depth)
	return results


func _dfs_collect(board: BoardState, organ: String, path: Array[Vector2i], used: Dictionary, results: Array[Array], max_depth: int) -> void:
	if path.size() >= 3:
		results.append(path.duplicate())
	if path.size() >= max_depth or results.size() > 500:
		return
	var cur: Vector2i = path[path.size() - 1]
	var tries := 0
	for nb in BoardState.get_orthogonal_neighbors(cur):
		if used.has(nb):
			continue
		var nc := board.get_cell(nb)
		if nc.get("kind", "") == "organ" and int(nc.get("restricted_turns", 0)) <= 0 and str(nc.get("organ", "")) == organ:
			used[nb] = true
			path.append(nb)
			_dfs_collect(board, organ, path, used, results, max_depth)
			path.pop_back()
			used.erase(nb)
			tries += 1
			if tries >= 2 and path.size() >= 4:
				break


func _test_harmony_fever_mode() -> void:
	BoardState.set_difficulty_grid("hard")
	var b := BoardState.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2301
	var lv := {
		"id": 9901,
		"moves": 12,
		"objectives": {"score": 999999},
		"star_thresholds": [500, 1000, 1500],
		"weights": {"heart": 50, "brain": 50}
	}
	var prog := LevelManager.create_initial_progress(lv)
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "brain")
	# 4-tile heart chain -> +1 Fever charge
	for x in range(4):
		b.set_organ(Vector2i(x, 0), "heart")
	var ch4: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var r1 := ChainResolver.resolve_turn(b, ch4, lv, prog, rng, _game_mgr.config.get("balance", {}))
	_assert_true(bool(r1.get("committed", false)), "4-tile chain commits cleanly")
	_assert_eq(int(prog.get("fever_charge", 0)), 1, "4-tile chain adds +1 Harmony Fever charge")
	_assert_true(not bool(r1.get("fever_triggered", false)), "Fever not triggered at 1/3 charge")
	_assert_eq(int(prog.get("best_chain_len", 0)), 4, "best_chain_len records 4")

	# Closed 5-step Nadi Loop -> +2 Fever charge -> hits 3/3 and triggers 2 turns of Harmony Fever
	b.set_organ(Vector2i(1, 3), "heart")
	b.set_organ(Vector2i(2, 3), "heart")
	b.set_organ(Vector2i(2, 4), "heart")
	b.set_organ(Vector2i(1, 4), "heart")
	var loop_ch: Array[Vector2i] = [Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 4), Vector2i(1, 4), Vector2i(1, 3)]
	var r2 := ChainResolver.resolve_turn(b, loop_ch, lv, prog, rng, _game_mgr.config.get("balance", {}))
	_assert_true(bool(r2.get("fever_triggered", false)), "Loop reaching 3/3 charge triggers Harmony Fever")
	_assert_eq(int(prog.get("fever_turns", 0)), 2, "Harmony Fever grants 2 active turns")
	_assert_eq(int(prog.get("fever_activations", 0)), 1, "fever_activations incremented to 1")
	_assert_eq(int(prog.get("fever_charge", 0)), 0, "fever_charge resets to 0 on activation")

	# Next turn during Fever: 2.0x score + 1 bonus matching organ tile cleared + turns decrement to 1
	b.set_organ(Vector2i(0, 6), "heart")
	b.set_organ(Vector2i(1, 6), "heart")
	b.set_organ(Vector2i(2, 6), "heart")
	b.set_organ(Vector2i(5, 8), "heart")
	var ch3: Array[Vector2i] = [Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6)]
	var r3 := ChainResolver.resolve_turn(b, ch3, lv, prog, rng, _game_mgr.config.get("balance", {}))
	_assert_true(bool(r3.get("fever_active", false)), "Turn executed during active Harmony Fever")
	_assert_true(r3.get("fever_bonus_clears", []).size() >= 1, "Harmony Fever pops +1 bonus matching organ tile")
	_assert_eq(int(prog.get("fever_turns", 0)), 1, "Harmony Fever turns decrement from 2 to 1")

	# 6-tile chain triggers Vitality Burst 3x3 shockwave around endpoint
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "brain")
	var ch6: Array[Vector2i] = [
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4)
	]
	for p in ch6:
		b.set_organ(p, "heart")
	var r6 := ChainResolver.resolve_turn(b, ch6, lv, prog, rng, _game_mgr.config.get("balance", {}))
	_assert_true(bool(r6.get("vitality_burst_triggered", false)), "6+ chain triggers Vitality Burst 3x3 shockwave")
	_assert_true(r6.get("vitality_burst_cells", []).size() >= 3, "Vitality Burst clears surrounding 3x3 organ tiles")


func _test_second_wind_revival() -> void:
	var lv := {"id": 9902, "moves": 10, "objectives": {"score": 1000}, "star_thresholds": [500, 1000, 1500]}
	var prog := LevelManager.create_initial_progress(lv)
	prog["moves_left"] = 0
	prog["pulse_meter"] = 20
	prog["shield_charges"] = 0

	var res1 := BoosterSystem.apply_second_wind(prog, 100, 2)
	_assert_true(bool(res1.get("used", false)), "First Second Wind revival succeeds")
	_assert_eq(int(prog.get("moves_left", 0)), 3, "Second Wind adds +3 moves")
	_assert_eq(int(prog.get("pulse_meter", 0)), 45, "Second Wind restores +25 pulse")
	_assert_eq(int(prog.get("shield_charges", 0)), 1, "Second Wind grants +1 shield")
	_assert_true(bool(prog.get("second_wind_used", false)), "second_wind_used flag set to true")

	var res2 := BoosterSystem.apply_second_wind(prog, 100, 2)
	_assert_true(not bool(res2.get("used", false)), "Second Wind cannot be used twice on the same stage")
	_assert_eq(str(res2.get("reason", "")), "already_used", "Second Wind returns already_used reason")
	_assert_eq(int(prog.get("moves_left", 0)), 3, "Moves unchanged on rejected second revival")


func _test_daily_quests_star_chests_and_rank() -> void:
	var tmp_path := "user://test_nadiloopa_v23_quests.json"
	var tmp_bak := tmp_path + ".bak"
	_save_mgr.set_test_save_path(tmp_path)
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))

	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.save_to_disk()
	_assert_eq(_save_mgr.get_sanctuary_charms(), 2, "New profile starts with 2 Sanctuary Charms")
	var r0: Dictionary = _save_mgr.get_sanctuary_rank()
	_assert_eq(int(r0.get("rank", 0)), 1, "New profile starts at Sanctuary Rank 1")
	_assert_eq(str(r0.get("tier_key", "")), "RANK_SEEDLING", "Rank 1 tier is RANK_SEEDLING")
	_assert_true(_save_mgr.is_board_theme_unlocked("garden"), "Garden theme unlocked at Rank 1")
	_assert_true(not _save_mgr.is_board_theme_unlocked("sunset"), "Sunset theme locked at Rank 1")

	var test_date := "2026-11-18"
	_save_mgr.record_daily_quest_progress(test_date, 35, 2, 6)
	_assert_eq(_save_mgr.get_unclaimed_rewards_count(test_date), 3, "All 3 Daily Quests become claimable")
	_assert_true(_save_mgr.claim_daily_quest(test_date, 0), "Claim Daily Quest 0 succeeds")
	_assert_true(not _save_mgr.claim_daily_quest(test_date, 0), "Duplicate Daily Quest 0 claim rejected")
	_assert_true(_save_mgr.claim_daily_quest(test_date, 1), "Claim Daily Quest 1 succeeds")
	_assert_true(_save_mgr.claim_daily_quest(test_date, 2), "Claim Daily Quest 2 succeeds")
	_assert_eq(_save_mgr.get_sanctuary_charms(), 5, "Claiming 3 daily quests grants +3 Charms (total 5)")

	# Earn 15 campaign stars (5 levels x 3 stars) to unlock Star Milestone Chest
	for lid in range(1, 6):
		_save_mgr.record_level_win(lid, 3, 2500)
	var chest: Dictionary = _save_mgr.get_star_chest_info()
	_assert_true(bool(chest.get("claimable", false)), "Star Milestone Chest unlocks at 15 stars")
	_assert_true(_save_mgr.claim_star_chest(), "Claim Star Milestone Chest succeeds")
	_assert_eq(_save_mgr.get_sanctuary_charms(), 7, "Star Chest grants +2 Charms (total 7)")
	_assert_eq(int(_save_mgr.get_star_chest_info().get("next_milestone", 0)), 30, "Next Star Chest milestone advances to 30")

	_assert_true(_save_mgr.spend_sanctuary_charm(), "Spend 1 Sanctuary Charm succeeds")
	_assert_eq(_save_mgr.get_sanctuary_charms(), 6, "Sanctuary Charms decrements to 6")

	# Verify Sunset theme unlocks at Rank 3+, and haptics/board_theme/welcome_seen persist with checksum
	_assert_eq(bool(_save_mgr.get_setting("welcome_seen", false)), false, "Welcome screen defaults to unseen on fresh profile")
	_save_mgr.set_setting("haptics", false)
	_save_mgr.set_setting("board_theme", "sunset")
	_save_mgr.set_setting("welcome_seen", true)
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v2.5 save data passes SHA-256 checksum cleanly")
	_assert_eq(_save_mgr.get_sanctuary_charms(), 6, "Sanctuary Charms persists across reload")
	_assert_eq(bool(_save_mgr.get_setting("haptics", true)), false, "Haptics setting persists across reload")
	_assert_eq(str(_save_mgr.get_setting("board_theme", "garden")), "sunset", "Board theme setting persists across reload")
	_assert_eq(bool(_save_mgr.get_setting("welcome_seen", false)), true, "welcome_seen persists across reload")
	var r1: Dictionary = _save_mgr.get_sanctuary_rank()
	_assert_true(int(r1.get("rank", 1)) >= 3, "Sanctuary Rank advances with campaign stars")
	_assert_true(_save_mgr.is_board_theme_unlocked("sunset"), "Sunset theme unlocks at Rank 3+")

	# Cleanup isolated test save files
	_save_mgr.clear_test_save_path()
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))
	_save_mgr.load_save()


func _test_detox_bomb_and_mega_combos() -> void:
	BoardState.set_difficulty_grid("hard")
	var rng := RandomNumberGenerator.new()
	rng.seed = 26001
	var lv := {
		"id": 9926,
		"moves": 12,
		"weights": {"heart": 25, "brain": 25, "lungs": 25, "kidneys": 25},
		"objectives": {"neutralize_overload": 5, "score": 50000},
		"star_thresholds": [10000, 25000, 50000]
	}

	# 1. Detox Bomb destroys Overloads + 3x3 splash & costs 35 Care Energy
	var b_bomb := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b_bomb.set_organ(Vector2i(c, r), "brain")
	b_bomb.set_overload(Vector2i(2, 5), 2)
	b_bomb.set_overload(Vector2i(4, 7), 1)
	var prog_b := LevelManager.create_initial_progress(lv)
	prog_b["care_energy"] = 20
	var r_bomb_low := BoosterSystem.cast_detox_bomb(b_bomb, lv, prog_b, rng)
	_assert_true(not bool(r_bomb_low.get("used", false)), "Detox Bomb requires at least 35 Care Energy")

	prog_b["care_energy"] = 50
	var r_bomb := BoosterSystem.cast_detox_bomb(b_bomb, lv, prog_b, rng)
	_assert_true(bool(r_bomb.get("used", false)), "Detox Bomb fires when Care Energy >= 35")
	_assert_eq(int(prog_b.get("care_energy", 0)), 15, "Detox Bomb deducts 35 Care Energy")
	_assert_eq(r_bomb.get("overloads_destroyed", []).size(), 2, "Detox Bomb destroys both Overloads including 2-HP armored")
	_assert_eq(int(prog_b.get("overloads_neutralized", 0)), 2, "Detox Bomb credits overloads_neutralized objective")
	_assert_true(r_bomb.get("splash_cells", []).size() >= 4, "Detox Bomb deals 3x3 splash damage around blasted Overloads")
	_assert_true(int(r_bomb.get("score_gained", 0)) >= 400, "Detox Bomb awards bonus score")

	# 2. Chain 8-9 triggers Tier 2 Super Nova Cross-Blast (+1 Bonus Move, destroys cross Overloads)
	var b_nova := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b_nova.set_organ(Vector2i(c, r), "brain")
	var ch8: Array[Vector2i] = [
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1),
		Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(4, 5)
	]
	for p in ch8:
		b_nova.set_organ(p, "heart")
	# Place Overload on endpoint row (0, 5) and column (4, 10)
	b_nova.set_overload(Vector2i(0, 5), 1)
	b_nova.set_overload(Vector2i(4, 10), 2)
	var prog_n := LevelManager.create_initial_progress(lv)
	prog_n["moves_left"] = 10
	var r8 := ChainResolver.resolve_turn(b_nova, ch8, lv, prog_n, rng, _game_mgr.config.get("balance", {}))
	_assert_eq(int(r8.get("mega_tier", 0)), 2, "8-tile chain triggers Mega Tier 2 (Super Nova)")
	_assert_eq(int(r8.get("bonus_moves_gained", 0)), 1, "Super Nova grants +1 Bonus Move")
	_assert_eq(int(prog_n.get("moves_left", 0)), 10, "Net moves stay 10 after -1 turn cost and +1 Super Nova Bonus Move")
	_assert_eq(r8.get("mega_overloads_destroyed", []).size(), 2, "Super Nova cross-blast destroys Overloads in row & column")

	# 3. Chain 10+ triggers Tier 3 Grand Harmony Mega Blast & Board Reset (+2 Bonus Moves, destroys ALL Overloads, Pulse 100)
	var b_mega := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b_mega.set_organ(Vector2i(c, r), "lungs")
	var ch10: Array[Vector2i] = [
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1),
		Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6)
	]
	for p in ch10:
		b_mega.set_organ(p, "heart")
	b_mega.set_overload(Vector2i(0, 0), 2)
	b_mega.set_overload(Vector2i(6, 11), 1)
	b_mega.set_overload(Vector2i(2, 9), 1)
	var prog_m := LevelManager.create_initial_progress(lv)
	prog_m["moves_left"] = 8
	prog_m["pulse_meter"] = 55
	var r10 := ChainResolver.resolve_turn(b_mega, ch10, lv, prog_m, rng, _game_mgr.config.get("balance", {}))
	_assert_eq(int(r10.get("mega_tier", 0)), 3, "10+ tile chain triggers Mega Tier 3 (Grand Harmony Mega Blast)")
	_assert_true(bool(r10.get("board_reset_triggered", false)), "10+ tile chain triggers full Board Reset")
	_assert_eq(int(r10.get("bonus_moves_gained", 0)), 2, "10+ Mega Blast grants +2 Bonus Moves")
	_assert_eq(int(prog_m.get("moves_left", 0)), 9, "Net moves rise from 8 to 9 (-1 turn, +2 bonus)")
	_assert_eq(int(prog_m.get("pulse_meter", 0)), 100, "10+ Mega Blast restores Pulse Meter to 100")
	_assert_eq(r10.get("mega_overloads_destroyed", []).size(), 3, "10+ Mega Blast destroys ALL Overloads across the entire board")


func _test_catastrophic_toxic_combo() -> void:
	BoardState.set_difficulty_grid("hard")
	var b := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "heart")

	# 1. Two adjacent toxic hazards trigger warning pair but do NOT explode yet
	b.set_overload(Vector2i(3, 5), 1, "fast_food")
	b.set_overload(Vector2i(4, 5), 1, "sugary_drink")
	var pairs := HazardSystem.find_toxic_warning_pairs(b)
	_assert_eq(pairs.size(), 1, "Two adjacent toxic hazards produce 1 live warning pair")
	var prog := {"score": 3000, "pulse_meter": 100, "shield_charges": 0, "catastrophic_blasts": 0}
	var no_boom := HazardSystem.check_catastrophic_toxic_combo(b, prog)
	_assert_true(not bool(no_boom.get("triggered", false)), "2 adjacent hazards do not trigger Catastrophic Explosion yet")

	# 2. Adding the 3rd toxic type (cigarette_smoke) adjacent triggers Catastrophic Fat & Calorie Explosion!
	b.set_overload(Vector2i(3, 6), 1, "cigarette_smoke")
	var boom := HazardSystem.check_catastrophic_toxic_combo(b, prog)
	_assert_true(bool(boom.get("triggered", false)), "Fast Food + Sugary Drink + Cigarette Smoke triggers Catastrophic Explosion")
	_assert_true(bool(boom.get("is_triple_toxic", false)), "Catastrophic Explosion detects all 3 toxic types")
	_assert_eq(int(boom.get("score_lost", 0)), 900, "Catastrophic Explosion slashes 30% of 3000 score (-900)")
	_assert_eq(int(prog.get("score", 0)), 2100, "Score drops drastically from 3000 to 2100")
	_assert_eq(int(boom.get("pulse_lost", 0)), 18, "Unshielded Catastrophic Explosion deals 18 Pulse damage")
	_assert_eq(int(prog.get("pulse_meter", 0)), 82, "Pulse drops from 100 to 82")
	_assert_true(boom.get("injured_organs", []).size() >= 3, "Catastrophic Explosion injures surrounding organs in 5x5 radius")
	_assert_true(ResourceLoader.exists("res://assets/sprites/tiles/special_overload_smoke.png"), "3D Cigarette Smoke sprite exists")

	# 3. Shield mitigates Pulse damage from -18 to -8
	var b2 := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b2.set_organ(Vector2i(c, r), "lungs")
	b2.set_overload(Vector2i(2, 4), 1, "fast_food")
	b2.set_overload(Vector2i(3, 4), 1, "sugary_drink")
	b2.set_overload(Vector2i(2, 5), 1, "cigarette_smoke")
	var prog2 := {"score": 500, "pulse_meter": 90, "shield_charges": 1, "catastrophic_blasts": 0}
	var boom2 := HazardSystem.check_catastrophic_toxic_combo(b2, prog2)
	_assert_true(bool(boom2.get("shield_mitigated", false)), "Shield mitigates Catastrophic Explosion pulse damage")
	_assert_eq(int(boom2.get("pulse_lost", 0)), 8, "Shielded Catastrophic Explosion reduces Pulse loss to 8")
	_assert_eq(int(prog2.get("score", 0)), 100, "Minimum 400 score penalty slashes 500 score down to 100")


func _test_board_renderer_tutorial_stage_init() -> void:
	BoardState.set_difficulty_grid("easy")
	var rng := RandomNumberGenerator.new()
	rng.seed = 27001
	var b := BoardState.new()
	b.populate_initial(rng, {"heart": 30, "brain": 30, "lungs": 20, "kidneys": 20}, [], [], [], [])
	var br_script: GDScript = load("res://scripts/ui/board_renderer.gd")
	var br: Control = br_script.new()
	br.size = Vector2(960, 1280)
	root.add_child(br)
	br.call("set_board_state", b, true)
	_assert_true(int(br.get("cell_px")) >= 24, "BoardRenderer computes valid cell_px on Stage 1 tutorial init")
	_assert_true((br.get("_hint_chain") as Array).size() >= 3, "BoardRenderer computes FTUE spotlight hint chain without crashing")
	_assert_eq((br.get("_tile_nodes") as Dictionary).size(), BoardState.TOTAL_CELLS, "BoardRenderer spawns all organ tile nodes on Stage 1")
	br.queue_free()

	# Full Main scene integrity test at 1080x2400 portrait: ensures board fills center host & never shrinks to 30px!
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	_assert_true(main_packed != null, "Main scene loads cleanly")
	if main_packed != null:
		var main_inst: Control = main_packed.instantiate()
		main_inst.size = Vector2(1080, 2400)
		root.add_child(main_inst)
		main_inst.set_size(Vector2(1080, 2400))
		main_inst.show_screen("welcome")
		main_inst.show_screen("menu")
		main_inst.show_screen("levels")

		# Test Hard 7x12 layout on Stage 1
		_save_mgr.set_setting("difficulty", "hard")
		main_inst.start_level(1)
		main_inst._board_host.size = Vector2(1040, 1480)
		main_inst._board_renderer.refresh_layout_after_show()
		var m_hard: Dictionary = main_inst.get_layout_metrics()
		var br_rect_h: Rect2 = m_hard.get("board_rect", Rect2())
		_assert_true(int(m_hard.get("cell_px", 0)) >= 95, "Hard 7x12 cell_px fills phone viewport (>=95px, not 30px)")
		_assert_true(br_rect_h.position.y >= 0.0, "Hard 7x12 board origin Y is non-negative (never overlaps HUD)")
		_assert_true(main_inst._board_renderer.size.y >= 1000.0, "BoardRenderer matches BoardHost full height")

		# Test Easy 5x7 layout on Stage 1
		_save_mgr.set_setting("difficulty", "easy")
		main_inst.start_level(1)
		main_inst._board_host.size = Vector2(1040, 1480)
		main_inst._board_renderer.refresh_layout_after_show()
		var m_easy: Dictionary = main_inst.get_layout_metrics()
		_assert_true(int(m_easy.get("cell_px", 0)) >= 150, "Easy 5x7 cell_px fills phone viewport (>=150px)")

		# Test Daily & Endless modes start cleanly without errors
		main_inst.start_daily_challenge()
		_assert_true(main_inst.board_state != null and main_inst.board_state.has_any_valid_chain(3), "Daily Sanctuary initializes playable board")
		main_inst.start_endless_mode()
		_assert_true(main_inst.board_state != null and main_inst.board_state.has_any_valid_chain(3), "Endless Zen initializes playable board")
		main_inst.queue_free()

	_save_mgr.set_setting("difficulty", "hard")
	BoardState.set_difficulty_grid("hard")


func _test_dynamic_health_events() -> void:
	BoardState.set_difficulty_grid("hard")
	_assert_true(ResourceLoader.exists("res://assets/backgrounds/bg_hero_avengers.png"), "Avengers hero poster asset exists")
	_assert_eq(EventSystem.EVENT_IDS.size(), 6, "EventSystem registers 6 dynamic health events")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2028
	for eid in EventSystem.EVENT_IDS:
		var cfg: Dictionary = EventSystem.EVENT_CATALOG.get(eid, {})
		_assert_true(ResourceLoader.exists(str(cfg.get("sprite", ""))), "Event comic sprite exists for " + eid)
		var b := BoardState.new()
		b.populate_initial(rng, {"heart": 18, "brain": 16, "lungs": 16, "kidneys": 14, "stomach": 12, "liver": 12, "muscle": 12}, [], [], [], [])
		var prog := {
			"score": 1500,
			"pulse_meter": 80,
			"care_energy": 60,
			"shield_charges": 0,
			"turns_taken": 6
		}
		var ev := EventSystem.trigger_event(b, eid, prog, rng)
		_assert_true(bool(ev.get("triggered", false)), "Event triggers cleanly: " + eid)
		_assert_true(int(ev.get("score_lost", 0)) > 0, "Event slashes score: " + eid)
		_assert_true(int(prog.get("pulse_meter", 0)) >= 5, "Event never unfairly instant-kills pulse: " + eid)
		_assert_true((ev.get("locked_cells", []) as Array).size() >= 1, "Event stresses/locks at least 1 organ tile: " + eid)


func _test_medical_fact_deck_and_organ_upgrades() -> void:
	_assert_true(FileAccess.file_exists("res://assets/ui/logo_nadiloopa_3d.png"), "3D NADILOOPA title logo asset exists")
	_assert_true(FileAccess.file_exists("res://assets/ui/banner_welcome_heroes.png"), "Wide 7-organ superhero lineup banner exists")
	_assert_true(FileAccess.file_exists("res://docs/PRIVACY_POLICY.md"), "Play Store Privacy Policy exists")
	_assert_true(FileAccess.file_exists("res://docs/play_store/icon_512.png"), "Play Store 512x512 icon exists")
	_assert_true(FileAccess.file_exists("res://docs/play_store/feature_graphic_1024x500.png"), "Play Store 1024x500 feature graphic exists")
	_assert_true(FileAccess.file_exists("res://data/medical_facts_300.json"), "300+ medical facts JSON exists")
	_loc_mgr.set_language("en")
	var en_cred: String = _loc_mgr.tr_key("CREDITS_BODY")
	_assert_true(en_cred.find("Working Title") == -1 and en_cred.find("Codename") == -1, "EN Credits free of Working Title/Codename placeholder")
	_loc_mgr.set_language("id")
	var id_cred: String = _loc_mgr.tr_key("CREDITS_BODY")
	_assert_true(id_cred.find("Judul Kerja") == -1 and id_cred.find("Kode Proyek") == -1, "ID Credits free of Working Title placeholder")
	_loc_mgr.set_language("en")
	var total := MedicalFactDeck.get_fact_count()
	_assert_true(total >= 300, "MedicalFactDeck loads >= 300 unique facts (got %d)" % total)

	# Draw 25 consecutive facts and confirm zero duplicates (Fisher-Yates non-repeating deck!)
	var seen_ids := {}
	for _k in range(25):
		var f := MedicalFactDeck.draw_next_fact()
		_assert_true(not f.is_empty(), "Drawn medical fact is non-empty")
		var fid := int(f.get("id", -1))
		_assert_true(fid > 0 and not seen_ids.has(fid), "Shuffled medical fact ID %d does not repeat" % fid)
		seen_ids[fid] = true
		_assert_true(str(f.get("text_id", "")).length() > 15, "Medical fact has Indonesian text")
		_assert_true(str(f.get("text_en", "")).length() > 15, "Medical fact has English text")

	# Test Organ Lab permanent upgrades on isolated save
	var tmp_path := "user://test_nadiloopa_lab_v29.json"
	_save_mgr.set_test_save_path(tmp_path)
	_save_mgr.load_save()
	var start_coins: int = _save_mgr.get_wellness_coins()
	_assert_true(start_coins >= 120, "Player starts with Wellness Coins for Organ Lab")
	_assert_eq(_save_mgr.get_organ_level("heart"), 1, "Heart starts at Lv.1")
	var ok_up: bool = _save_mgr.upgrade_organ("heart")
	_assert_true(ok_up, "Organ Lab upgrades Heart from Lv.1 to Lv.2")
	_assert_eq(_save_mgr.get_organ_level("heart"), 2, "Heart is now Lv.2")
	_assert_eq(_save_mgr.get_wellness_coins(), start_coins - 120, "Organ Lab deducts 120 Wellness Coins")
	_save_mgr.clear_test_save_path()
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path + ".bak"))
	_save_mgr.load_save()


func _test_obstacles_and_chapter_biomes() -> void:
	# 1. Verify all 3 terrain obstacle sprites and all 10 unique chapter biome backgrounds exist
	for otype in BoardState.OBSTACLE_TYPES:
		var opath := "res://assets/sprites/tiles/obstacle_%s.png" % otype
		_assert_true(FileAccess.file_exists(opath), "Terrain obstacle sprite exists: " + opath)
	for ch_i in range(1, 11):
		var cpath := "res://assets/backgrounds/chapters/bg_ch%02d.jpg" % ch_i
		_assert_true(FileAccess.file_exists(cpath), "Chapter %d unique biome background exists" % ch_i)

	# 2. Verify Stages 1-3 are obstacle-free and Stages 4-100 have terrain obstacles
	var lm := LevelManager.new()
	for lid in [1, 2, 3]:
		var lv := lm.get_level(lid)
		_assert_eq((lv.get("obstacles", []) as Array).size(), 0, "Stage %d has 0 obstacles for clean FTUE" % lid)
	for lid in [4, 15, 35, 60, 100]:
		var lv := lm.get_level(lid)
		_assert_true((lv.get("obstacles", []) as Array).size() >= 2, "Stage %d has >= 2 terrain obstacles" % lid)

	# 3. Verify skip-obstacle flow-around gravity (zero voids below obstacle, obstacle stays fixed)
	BoardState.set_difficulty_grid("hard")
	var b := BoardState.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2110
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			b.set_organ(Vector2i(c, r), "heart")
	var obs_pos := Vector2i(3, 5)
	b.set_obstacle(obs_pos, "island")
	_assert_true(not ChainValidator.can_start_at(b, obs_pos), "ChainValidator rejects starting on obstacle cell")

	# Clear 3 cells directly below the obstacle in column 3
	b.clear_cell(Vector2i(3, 6))
	b.clear_cell(Vector2i(3, 7))
	b.clear_cell(Vector2i(3, 8))
	var refill := b.apply_gravity_and_refill(rng, {"heart": 50, "brain": 50}, 0, 0)
	_assert_eq(str(b.get_cell(obs_pos).get("kind", "")), "obstacle", "Obstacle stays anchored after gravity")
	_assert_eq(str(b.get_cell(obs_pos).get("obstacle_type", "")), "island", "Obstacle type preserved after gravity")
	_assert_eq(b.count_kind("empty"), 0, "Zero empty voids remain below or above obstacle after refill")
	var saw_flow_around := false
	for mv in refill.get("moves", []):
		if bool(mv.get("passed_obstacle", false)):
			saw_flow_around = true
			break
	_assert_true(saw_flow_around, "Falling tiles above obstacle flag passed_obstacle=true for flow-around animation")

	# 4. Verify obstacle survives Detox Bomb and 10+ Grand Harmony Mega Blast
	var lv_test := {"id": 9911, "moves": 10, "weights": {"heart": 50, "brain": 50}, "objectives": {"score": 99999}, "star_thresholds": [1000, 2000, 3000]}
	var prog := LevelManager.create_initial_progress(lv_test)
	prog["care_energy"] = 100
	var bomb_res := BoosterSystem.cast_detox_bomb(b, lv_test, prog, rng)
	_assert_true(bool(bomb_res.get("used", false)), "Detox bomb casts cleanly on board with obstacle")
	_assert_eq(str(b.get_cell(obs_pos).get("kind", "")), "obstacle", "Obstacle is immune to Detox Bomb")

	# Build a 10-tile chain to trigger Mega Tier 3 Board Reset and verify obstacle survives
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			if Vector2i(c, r) != obs_pos:
				b.set_organ(Vector2i(c, r), "brain")
	var ch10: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0),
		Vector2i(4, 1), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(0, 1)
	]
	for p in ch10:
		b.set_organ(p, "heart")
	var mega_res := ChainResolver.resolve_turn(b, ch10, lv_test, prog, rng, _game_mgr.config.get("balance", {}))
	_assert_eq(int(mega_res.get("mega_tier", 0)), 3, "10-tile chain triggers Grand Harmony Mega Blast")
	_assert_eq(str(b.get_cell(obs_pos).get("kind", "")), "obstacle", "Obstacle is immune to Grand Harmony Mega Blast")
	_assert_eq(b.count_kind("empty"), 0, "Zero empty cells after Mega Blast around obstacle")


func _test_dr_erta_pass_and_daily_timer() -> void:
	var sm: Node = root.get_node_or_null("SubscriptionManager")
	_assert_true(sm != null, "SubscriptionManager autoload is registered")
	if sm == null:
		return

	var tmp_path := "user://test_dr_erta_pass_v30.json"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	var day1_unix := 1795000000 # 2026-11-18 UTC
	sm.call("set_test_clock_unix", day1_unix)
	sm.call("set_test_state_path", tmp_path)

	_assert_eq(str(sm.call("get_brand_name")), "dr. Erta Pass", "Brand name is dr. Erta Pass")
	_assert_eq(int(sm.call("get_daily_free_seconds")), 900, "Daily free playtime is 900 seconds (15 minutes)")
	_assert_eq(str(sm.call("get_remaining_formatted")), "15:00", "Starts with 15:00 free today")
	_assert_true(bool(sm.call("can_start_new_game")), "Free user can start game when 15:00 remains")

	# Tick 5 minutes (300s) of active gameplay -> 10:00 left
	sm.call("tick_active_gameplay", 300.0)
	_assert_eq(int(sm.call("get_remaining_free_seconds")), 600, "Remaining free time drops to 600s after 5 min")
	_assert_eq(str(sm.call("get_remaining_formatted")), "10:00", "Formatted free time shows 10:00")

	# Tick remaining 10 minutes (600s) mid-stage -> Grace Finish activates, stage NOT interrupted
	sm.call("tick_active_gameplay", 600.0)
	_assert_eq(int(sm.call("get_remaining_free_seconds")), 0, "Remaining free time hits 0s after 15 min")
	_assert_true(bool(sm.call("is_grace_finish_active")), "Grace Finish active until current stage completes")
	_assert_true(not bool(sm.call("can_start_new_game")), "Cannot start a new stage once 15 min expired")

	# End stage -> Grace Finish ends cleanly
	var expired_after := bool(sm.call("on_stage_ended"))
	_assert_true(expired_after, "on_stage_ended reports expired free time")
	_assert_true(not bool(sm.call("is_grace_finish_active")), "Grace Finish clears after stage end")

	# Clock-rewind anti-tamper: rewinding clock 2 days backwards must NOT reset daily quota
	sm.call("set_test_clock_unix", day1_unix - 172800)
	_assert_eq(int(sm.call("get_remaining_free_seconds")), 0, "Clock rewind does NOT reset daily 15-min quota")

	# Legitimate next day (+24h) resets daily 15-min allowance
	sm.call("set_test_clock_unix", day1_unix + 86400)
	_assert_eq(int(sm.call("get_remaining_free_seconds")), 900, "Next calendar day resets daily quota to 900s")
	_assert_true(bool(sm.call("can_start_new_game")), "Free user can play again next day")

	# Active dr. Erta Pass member bypasses daily timer completely
	sm.call("_grant_entitlement_local", "dr_erta_pass_yearly", day1_unix + 86400 * 365)
	_assert_true(bool(sm.call("is_subscribed")), "dr. Erta Pass entitlement is active")
	sm.call("tick_active_gameplay", 1200.0)
	_assert_true(bool(sm.call("can_start_new_game")), "Subscribed dr. Erta Pass member has unlimited playtime")

	# Expired pass automatically reverts to free tier
	sm.call("set_test_clock_unix", day1_unix + 86400 * 400)
	_assert_true(not bool(sm.call("is_subscribed")), "Expired dr. Erta Pass cleanly reverts to free tier")

	# ISO-8601 & HTTP Date parsers
	var parsed_iso := int(sm.get_script().call("parse_iso8601_utc_to_unix", "2027-01-01T00:00:00Z"))
	_assert_true(parsed_iso > 1798000000, "ISO-8601 UTC expiry parser returns valid unix timestamp")

	sm.call("clear_test_state_path")
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_arcade_mini_games() -> void:
	_assert_eq(str(ProjectSettings.get_setting("application/config/version")), "4.2.0", "App version is 4.2.0")

	# 1. SaveManager arcade_best_scores + SHA-256 Checksum + Wellness Coins for Organ Lab
	var tmp_save := "user://test_arcade_hub_v31.json"
	var tmp_bak := tmp_save + ".bak"
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))

	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.save_to_disk()
	_assert_eq(int(_save_mgr.get_arcade_best_score("block")), 0, "Fresh profile Nadi Block best score is 0")
	_assert_eq(int(_save_mgr.get_arcade_best_score("swap")), 0, "Fresh profile Nadi Swap best score is 0")
	_assert_eq(int(_save_mgr.get_arcade_best_score("shooter")), 0, "Fresh profile Nadi Shooter best score is 0")

	var start_coins: int = _save_mgr.get_wellness_coins()
	var rec1: Dictionary = _save_mgr.record_arcade_score("block", 2700)
	_assert_true(bool(rec1.get("is_new_best", false)), "First 2700 Nadi Block run flags is_new_best=true")
	_assert_eq(int(_save_mgr.get_arcade_best_score("block")), 2700, "Nadi Block best score saved as 2700")
	_assert_true(int(rec1.get("coins_earned", 0)) >= 50, "Arcade run awards Wellness Coins for Organ Lab")
	_assert_eq(_save_mgr.get_wellness_coins(), start_coins + int(rec1.get("coins_earned", 0)), "Wellness Coins added to SaveManager")

	var rec2: Dictionary = _save_mgr.record_arcade_score("block", 1200)
	_assert_true(not bool(rec2.get("is_new_best", true)), "Lower score 1200 does not overwrite 2700 best")
	_assert_eq(int(_save_mgr.get_arcade_best_score("block")), 2700, "Nadi Block best score remains 2700")

	_save_mgr.record_arcade_score("swap", 3450)
	_save_mgr.record_arcade_score("shooter", 4120)
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.1 arcade_best_scores passes SHA-256 checksum cleanly")
	_assert_eq(int(_save_mgr.get_arcade_best_score("block")), 2700, "Reloaded Nadi Block best score intact")
	_assert_eq(int(_save_mgr.get_arcade_best_score("swap")), 3450, "Reloaded Nadi Swap best score intact")
	_assert_eq(int(_save_mgr.get_arcade_best_score("shooter")), 4120, "Reloaded Nadi Shooter best score intact")

	# 2. Nadi Block (6x12 Columns/Tetris Organ 3D)
	var block_script: GDScript = load("res://scripts/arcade/nadi_block_game.gd")
	_assert_true(block_script != null, "NadiBlockGame script loads cleanly")
	var block_game: Control = block_script.new()
	block_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	block_game.size = Vector2(980, 1420)
	root.add_child(block_game)
	block_game.call("setup_game", 31001, false)
	_assert_eq(int(block_script.get("COLS")), 6, "Nadi Block has 6 columns")
	_assert_eq(int(block_script.get("ROWS")), 12, "Nadi Block has 12 rows")
	_assert_eq(int(block_game.call("get_ghost_row")), 11, "Empty Nadi Block column projects ghost piece to row 11")

	var orig_triplet: Array = (block_game.get("piece_organs") as Array).duplicate()
	block_game.call("cycle_piece")
	_assert_eq((block_game.get("piece_organs") as Array)[0], orig_triplet[2], "cycle_piece rotates bottom organ to top")
	block_game.call("cycle_piece")
	block_game.call("cycle_piece")
	_assert_eq(block_game.get("piece_organs"), orig_triplet, "3 cycle_piece rotations restore original 3-organ order")

	var start_c := int(block_game.get("piece_col"))
	_assert_true(bool(block_game.call("move_horizontal", -1)), "Nadi Block moves piece left")
	_assert_eq(int(block_game.get("piece_col")), start_c - 1, "Piece column decremented")

	# Test Diagonal Match-3 + Adjacent Toxin Purification + Cascade Combo in Nadi Block!
	block_game.call("clear_grid")
	# Diagonal setup: (0,11)=heart, (1,10)=heart, (1,11)=brain, plus toxin at (2,10).
	# Dropping piece in col 2 with bottom="heart" onto (2,9) with support at (2,10)=toxin & (2,11)=lungs completes diagonal (0,11)-(1,10)-(2,9)!
	# Wait: also place cascade setup above toxin or in col 2: put "brain" at (0,10)? Even simpler:
	# Put (0,11)="lungs", (1,11)="lungs", (2,11)=toxin("overload"), and drop ["brain", "brain", "lungs"] at col 2?
	# Let's test BOTH diagonal match AND 2-step gravity cascade + toxin clear!
	block_game.call("set_organ_cell", Vector2i(0, 11), "heart")
	block_game.call("set_organ_cell", Vector2i(1, 11), "lungs")
	block_game.call("set_organ_cell", Vector2i(1, 10), "heart")
	block_game.call("set_organ_cell", Vector2i(2, 11), "lungs")
	block_game.call("set_toxin_cell", Vector2i(2, 10), "overload") # Adjacent to (2,9) and above (2,11)="lungs"!
	# When (2,9)="heart" matches diagonally with (1,10)="heart" & (0,11)="heart", toxin at (2,10) is purified!
	# Then piece's middle organ "lungs" at (2,8) falls down to (2,10), and if (0,10)="lungs" & (1,11)="lungs"... wait:
	# Put (3,11)="lungs" so (1,11)="lungs", (2,11)="lungs", and Wait — (1,11) & (2,11) are already 2 lungs; put (3,10)="lungs" so when (3,11) is... even cleaner:
	# Col 2 has toxin at (2,10) and "brain" at (2,11); (0,11)="brain", (1,11)="kidneys", (1,10)="heart", (0,9)="heart"? Let's trace exact coordinates:
	block_game.call("clear_grid")
	# Diagonal 3-match: (0,11)="heart", (1,10)="heart", and dropped bottom organ at (2,9)="heart"!
	# Support under (2,9): (2,10)=toxin("overload"), (2,11)="brain".
	# Also set (0,10)="brain" (falls to 0,11 after (0,11) heart clears!) and (1,11)="brain" (stays at 1,11 after (1,10) heart clears!).
	# Look what happens:
	# Pass 1: Diagonal hearts at (0,11), (1,10), (2,9) match & clear! Adjacent toxin at (2,10) purifies & clears!
	# Gravity after Pass 1: (0,10)="brain" falls to (0,11)! (1,11)="brain" is at (1,11)! (2,11)="brain" is at (2,11)!
	# Pass 2 (Cascade x2!): Horizontal brains at (0,11), (1,11), (2,11) match & clear!!
	block_game.call("set_organ_cell", Vector2i(0, 11), "heart")
	block_game.call("set_organ_cell", Vector2i(0, 10), "brain")
	block_game.call("set_organ_cell", Vector2i(1, 11), "brain")
	block_game.call("set_organ_cell", Vector2i(1, 10), "heart")
	block_game.call("set_organ_cell", Vector2i(2, 11), "brain")
	block_game.call("set_toxin_cell", Vector2i(2, 10), "overload")
	block_game.set("piece_col", 2)
	block_game.set("piece_row", 2)
	var custom_piece: Array[String] = ["kidneys", "stomach", "heart"]
	block_game.set("piece_organs", custom_piece)
	var drop_res: Dictionary = block_game.call("hard_drop")
	_assert_true(bool(drop_res.get("locked", false)), "Nadi Block hard_drop locks piece")
	_assert_eq(int(drop_res.get("toxins_cleared", 0)), 1, "Nadi Block diagonal match purifies adjacent toxin block")
	_assert_true(int(drop_res.get("cascades", 0)) >= 2, "Nadi Block resolves 2-step gravity cascade combo")
	_assert_true(int(drop_res.get("total_cleared", 0)) >= 6, "Nadi Block clears both diagonal hearts and cascaded horizontal brains")
	block_game.queue_free()

	# 3. Nadi Swap (7x9 Match-3 Organ 3D)
	var swap_script: GDScript = load("res://scripts/arcade/nadi_swap_game.gd")
	_assert_true(swap_script != null, "NadiSwapGame script loads cleanly")
	var swap_game: Control = swap_script.new()
	swap_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	swap_game.size = Vector2(980, 1420)
	root.add_child(swap_game)
	swap_game.call("setup_game", 31002)
	_assert_eq(int(swap_script.get("COLS")), 7, "Nadi Swap has 7 columns")
	_assert_eq(int(swap_script.get("ROWS")), 9, "Nadi Swap has 9 rows")
	_assert_eq((swap_game.call("find_match_runs") as Array).size(), 0, "Initial Nadi Swap board has 0 pre-matched 3-runs")
	_assert_true(bool(swap_game.call("has_valid_swap")), "Initial Nadi Swap board guarantees a valid swap")

	# Test Invalid Swap Bounce-Back
	var pat := ["heart", "brain", "lungs", "kidneys"]
	for r in range(9):
		for c in range(7):
			swap_game.call("set_cell", Vector2i(c, r), pat[(c + r * 2) % 4], "")
	var moves_before := int(swap_game.get("moves_left"))
	var bad_swap: Dictionary = swap_game.call("try_swap", Vector2i(0, 0), Vector2i(1, 0))
	_assert_true(not bool(bad_swap.get("valid", true)), "Invalid Nadi Swap is rejected")
	_assert_true(bool(bad_swap.get("bounced_back", false)), "Invalid Nadi Swap flags bounce-back")
	_assert_eq(int(swap_game.get("moves_left")), moves_before, "Invalid swap spends 0 moves")
	_assert_eq(str((swap_game.call("get_cell", Vector2i(0, 0)) as Dictionary).get("organ", "")), "heart", "Invalid swap reverts cell (0,0)")

	# Test Auto-Reshuffle on Deadboard
	_assert_true(not bool(swap_game.call("has_valid_swap")), "Patterned checkerboard has 0 valid swaps")
	var did_reshuffle := bool(swap_game.call("ensure_playable_or_reshuffle"))
	_assert_true(did_reshuffle, "Auto-reshuffle detects and shuffles deadboard")
	_assert_true(bool(swap_game.call("has_valid_swap")), "Auto-reshuffled Nadi Swap board has >= 1 valid swap")

	# Test Match-4 Row/Col Blaster creation & detonation
	var bg_pat := ["brain", "lungs", "kidneys"]
	for r in range(9):
		for c in range(7):
			swap_game.call("set_cell", Vector2i(c, r), bg_pat[(c + r) % 3], "")
	# Pure Horizontal Match-4 when swapping (2, 4) <-> (2, 3): row 3 gets hearts at c=0,1,2,3!
	swap_game.call("set_cell", Vector2i(0, 3), "heart", "")
	swap_game.call("set_cell", Vector2i(1, 3), "heart", "")
	swap_game.call("set_cell", Vector2i(2, 3), "lungs", "")
	swap_game.call("set_cell", Vector2i(3, 3), "heart", "")
	swap_game.call("set_cell", Vector2i(2, 4), "heart", "")
	var m4_res: Dictionary = swap_game.call("try_swap", Vector2i(2, 4), Vector2i(2, 3))
	_assert_true(bool(m4_res.get("valid", false)), "Match-4 swap is valid")
	var sp_created: Array = m4_res.get("specials_created", [])
	var saw_line_sp := false
	for sp_item in sp_created:
		if str(sp_item.get("special", "")).begins_with("line_"):
			saw_line_sp = true
	_assert_true(saw_line_sp, "Match-4 creates Row/Column Line Blaster special")

	# Test Match-5 Pelangi Harmoni (Rainbow) creation + Rainbow Swap + Wave +10 Moves!
	for r in range(9):
		for c in range(7):
			swap_game.call("set_cell", Vector2i(c, r), bg_pat[(c + r) % 3], "")
	swap_game.call("set_cell", Vector2i(0, 5), "stomach", "")
	swap_game.call("set_cell", Vector2i(1, 5), "stomach", "")
	swap_game.call("set_cell", Vector2i(2, 5), "kidneys", "")
	swap_game.call("set_cell", Vector2i(3, 5), "stomach", "")
	swap_game.call("set_cell", Vector2i(4, 5), "stomach", "")
	swap_game.call("set_cell", Vector2i(2, 6), "stomach", "")
	var m5_res: Dictionary = swap_game.call("try_swap", Vector2i(2, 6), Vector2i(2, 5))
	_assert_true(bool(m5_res.get("valid", false)), "Match-5 swap is valid")
	var saw_rainbow := false
	for sp_item in m5_res.get("specials_created", []):
		if str(sp_item.get("special", "")) == "rainbow":
			saw_rainbow = true
	_assert_true(saw_rainbow, "Match-5 creates Pelangi Harmoni (rainbow) special")

	# Place a rainbow at (3, 4) and line_h at (1, 4), set score near wave_target_score, and swap rainbow with heart at (4, 4)!
	swap_game.call("set_cell", Vector2i(3, 4), "heart", "rainbow")
	swap_game.call("set_cell", Vector2i(4, 4), "heart", "")
	swap_game.call("set_cell", Vector2i(1, 4), "heart", "line_h")
	swap_game.set("score", 1550)
	swap_game.set("wave_target_score", 1600)
	swap_game.set("wave", 1)
	swap_game.set("moves_left", 12)
	var rb_res: Dictionary = swap_game.call("try_swap", Vector2i(3, 4), Vector2i(4, 4))
	_assert_true(bool(rb_res.get("valid", false)), "Swapping Pelangi Harmoni rainbow wildcard succeeds")
	_assert_true(int(rb_res.get("rainbow_blasts", 0)) >= 1, "Pelangi Harmoni triggers full organ board blast")
	_assert_true(int(rb_res.get("line_blasts", 0)) >= 1, "Pelangi Harmoni chain-detonates matching Line Blaster")
	_assert_true(int(swap_game.get("wave")) >= 2, "Crossing wave score threshold advances Nadi Swap wave")
	_assert_true(int(swap_game.get("moves_left")) >= 21, "Advancing Nadi Swap wave grants +10 bonus moves (12 - 1 + 10 = 21)")
	swap_game.queue_free()

	# 4. Nadi Shooter (8x11 Hex Grid Bubble Shooter Organ 3D)
	var shooter_script: GDScript = load("res://scripts/arcade/nadi_shooter_game.gd")
	_assert_true(shooter_script != null, "NadiShooterGame script loads cleanly")
	var shooter_game: Control = shooter_script.new()
	shooter_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	shooter_game.size = Vector2(980, 1420)
	root.add_child(shooter_game)
	shooter_game.call("setup_game", 31003)
	_assert_eq(int(shooter_script.get("COLS")), 8, "Nadi Shooter has 8 hex columns")
	_assert_eq(int(shooter_script.get("ROWS")), 11, "Nadi Shooter has 11 hex rows")

	# Verify hex neighbor symmetry
	var nb_center: Array = shooter_game.call("get_hex_neighbors", Vector2i(3, 2))
	_assert_eq(nb_center.size(), 6, "Interior hex cell (3,2) has 6 hex neighbors")
	for nb in nb_center:
		var back_nb: Array = shooter_game.call("get_hex_neighbors", nb)
		_assert_true(Vector2i(3, 2) in back_nb, "Hex adjacency is symmetric for " + str(nb))

	# Test Bubble Swap
	shooter_game.set("current_organ", "heart")
	shooter_game.set("next_organ", "lungs")
	shooter_game.call("swap_bubbles")
	_assert_eq(str(shooter_game.get("current_organ")), "lungs", "swap_bubbles swaps current_organ to lungs")
	_assert_eq(str(shooter_game.get("next_organ")), "heart", "swap_bubbles swaps next_organ to heart")

	# Test Dotted Aim Trajectory Wall Bounce Reflection
	shooter_game.call("clear_grid")
	shooter_game.call("set_bubble", Vector2i(3, 0), "heart")
	var bounce_traj: Dictionary = shooter_game.call("compute_aim_trajectory", deg_to_rad(-28.0))
	_assert_true(int(bounce_traj.get("bounces", 0)) >= 1, "Shallow aim angle reflects off side wall (bounces >= 1)")
	_assert_true(bool(shooter_script.call("is_in_bounds", bounce_traj.get("landing_cell", Vector2i(-1, -1)))), "Bounced trajectory snaps to valid hex cell")

	# Test Pop 3+ & Avalanche BFS Floating Drop Bonus!
	shooter_game.call("clear_grid")
	# Ceiling bridge of 2 hearts at (3,0) and (4,0), with 3 brain/kidney bubbles hanging below ONLY from (3,0)/(4,0)!
	shooter_game.call("set_bubble", Vector2i(3, 0), "heart")
	shooter_game.call("set_bubble", Vector2i(4, 0), "heart")
	shooter_game.call("set_bubble", Vector2i(3, 1), "brain")
	shooter_game.call("set_bubble", Vector2i(3, 2), "kidneys")
	shooter_game.call("set_bubble", Vector2i(4, 2), "stomach")
	# Keep another anchored cluster at (0,0) so board doesn't wave-clear to a fresh board before checking
	shooter_game.call("set_bubble", Vector2i(0, 0), "lungs")
	# Landing a 3rd "heart" at (2, 0) connects (2,0)-(3,0)-(4,0) -> pops 3 hearts -> detaches (3,1), (3,2), (4,2) = 3 avalanche drops!
	var av_res: Dictionary = shooter_game.call("resolve_shot_at_cell", Vector2i(2, 0), "heart", 1)
	_assert_eq(int(av_res.get("popped_count", 0)), 3, "Nadi Shooter pops 3 connected matching heart bubbles")
	_assert_eq(int(av_res.get("avalanche_count", 0)), 3, "Nadi Shooter ceiling BFS drops all 3 unanchored floating bubbles")
	_assert_true(int(av_res.get("score_gained", 0)) >= 550, "Nadi Shooter awards pop + avalanche + wall-bounce bonus points")
	shooter_game.queue_free()

	# 5. MainController 4-Mode Hub Framing + Host Arcade + SubscriptionManager (15m Free + Grace Finish + dr. Erta Pass)
	var sm: Node = root.get_node_or_null("SubscriptionManager")
	var tmp_pass := "user://test_arcade_pass_v31.json"
	if FileAccess.file_exists(tmp_pass):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_pass))
	if sm != null:
		sm.call("set_test_clock_unix", 1796000000)
		sm.call("set_test_state_path", tmp_pass)

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.show_screen("menu")

	_assert_true(main_inst.get("_btn_play") != null, "Menu has Nadi Chain mode button")
	_assert_true(main_inst.get("_btn_mode_block") != null, "Menu has Nadi Block mode button")
	_assert_true(main_inst.get("_btn_mode_swap") != null, "Menu has Nadi Swap mode button")
	_assert_true(main_inst.get("_btn_mode_shooter") != null, "Menu has Nadi Shooter mode button")

	# Launch all 3 Arcade Modes on Host Arcade & verify 10-biome switching + Grace Finish
	for mkey in ["block", "swap", "shooter"]:
		var gnode: Control = main_inst.call("start_arcade_mode", mkey, 31010)
		_assert_true(gnode != null, "Host Arcade launches mode: " + mkey)
		_assert_eq(str(main_inst.get("_current_screen")), "arcade", "Host Arcade screen active for " + mkey)

	main_inst.call("_cycle_arcade_biome")
	_assert_eq(int(main_inst.get("_arcade_biome_idx")), 2, "Arcade Host cycles chapter biome background cleanly")

	if sm != null:
		# Exhaust 15-minute daily free timer mid-Arcade run -> Grace Finish keeps active game alive!
		sm.call("tick_active_gameplay", 900.0)
		_assert_true(bool(sm.call("is_grace_finish_active")), "Grace Finish activates mid-Arcade run without interrupting play")
		_assert_eq(str(main_inst.get("_current_screen")), "arcade", "Player stays on Arcade screen during Grace Finish")

		# End Arcade run -> records best score, grants Wellness Coins, finalizes Grace Finish
		var coins_pre: int = _save_mgr.get_wellness_coins()
		main_inst.call("_on_arcade_game_over", 5200, 4, "SHOOTER_REASON_DANGER", {})
		_assert_eq(int(_save_mgr.get_arcade_best_score("shooter")), 5200, "Host Arcade game over updates shooter best score to 5200")
		_assert_true(_save_mgr.get_wellness_coins() > coins_pre, "Host Arcade game over awards Wellness Coins")
		_assert_true(not bool(sm.call("is_grace_finish_active")), "Grace Finish completes cleanly on Arcade run end")

		# Starting a new Arcade run after 15m expired opens dr. Erta Pass paywall modal
		main_inst.call("_close_modals")
		var blocked_node: Control = main_inst.call("start_arcade_mode", "block", 31020)
		_assert_true(blocked_node == null, "Expired 15m free quota blocks new Arcade run")
		_assert_true((main_inst.get("_modal_pass") as Control).visible, "Expired free quota opens dr. Erta Pass modal")

		# Activating dr. Erta Pass unlocks unlimited Arcade play immediately
		main_inst.call("_close_modals")
		sm.call("_grant_entitlement_local", "dr_erta_pass_yearly", 1796000000 + 86400 * 365)
		var unlim_node: Control = main_inst.call("start_arcade_mode", "block", 31021)
		_assert_true(unlim_node != null, "Active dr. Erta Pass unlocks unlimited Arcade runs")

	main_inst.queue_free()

	if sm != null:
		sm.call("clear_test_state_path")
		if FileAccess.file_exists(tmp_pass):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_pass))
	_save_mgr.clear_test_save_path()
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))
	_save_mgr.load_save()


func _test_smooth_animations_and_xl_readability() -> void:
	var tmp_save := "user://test_smooth_xl_v32.json"
	var tmp_bak := tmp_save + ".bak"
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))

	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.load_save()

	# 1. Presbyopia-Friendly XL Readability Default + Live Toggle Scaling
	var default_xl: bool = bool(_save_mgr.get_setting("large_text", false))
	_assert_true(default_xl, "Eye-Friendly XL text mode (large_text) is enabled by default")

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.call("show_screen", "menu")

	var btn_chain: Button = main_inst.get("_btn_play")
	var fs_xl: int = btn_chain.get_theme_font_size("font_size")
	_assert_true(fs_xl >= 30, "Menu 4-Mode button font size >= 30px in XL mode for presbyopia comfort")

	var chk_xl: CheckButton = main_inst.get("_chk_large_text")
	_assert_true(chk_xl != null and chk_xl.button_pressed, "Settings Eye-Friendly XL CheckButton exists and starts checked")

	# Toggle XL off -> font scales down cleanly -> toggle XL back on -> restores >= 30px
	chk_xl.button_pressed = false
	var fs_std: int = btn_chain.get_theme_font_size("font_size")
	_assert_true(fs_xl > fs_std, "Toggling Eye-Friendly XL dynamically scales UI font sizes")
	chk_xl.button_pressed = true
	_assert_eq(btn_chain.get_theme_font_size("font_size"), fs_xl, "Re-enabling Eye-Friendly XL restores full XL font size")
	main_inst.queue_free()

	# 2. Nadi Swap Staged Choreography (SWAP -> SHATTER -> FALL -> IDLE)
	var swap_script: GDScript = load("res://scripts/arcade/nadi_swap_game.gd")
	var sw: Control = swap_script.new()
	sw.size = Vector2(1000, 1500)
	sw.set("force_animate_in_tests", true)
	root.add_child(sw)
	sw.call("setup_game", 3201)
	var bg_p := ["brain", "lungs", "kidneys"]
	for r in range(9):
		for c in range(7):
			sw.call("set_cell", Vector2i(c, r), bg_p[(c + r) % 3], "")
	sw.call("set_cell", Vector2i(0, 4), "heart", "")
	sw.call("set_cell", Vector2i(1, 4), "heart", "")
	sw.call("set_cell", Vector2i(2, 4), "stomach", "")
	sw.call("set_cell", Vector2i(2, 5), "heart", "")

	var sw_res: Dictionary = sw.call("try_swap", Vector2i(2, 4), Vector2i(2, 5), false)
	_assert_true(bool(sw_res.get("valid", false)), "Animated Nadi Swap registers valid 3-match swap")
	_assert_eq(str(sw.call("get_active_anim_phase")), "swap", "Nadi Swap begins in smooth tile-swapping phase (not instant jump)")
	sw.call("advance_animations", 0.18)
	_assert_eq(str(sw.call("get_active_anim_phase")), "shatter", "Nadi Swap transitions from swap into visible shatter phase")
	sw.call("advance_animations", 0.21)
	_assert_eq(str(sw.call("get_active_anim_phase")), "fall", "Nadi Swap transitions from shatter into smooth gravity fall phase")
	for _step_i in range(12):
		sw.call("advance_animations", 0.20)
	_assert_eq(str(sw.call("get_active_anim_phase")), "idle", "Nadi Swap settles back to idle after cascade animations complete")
	sw.queue_free()

	# 3. Nadi Shooter Constant-Velocity Flight, 180° Orbital Swap & Pop/Avalanche Physics
	var shooter_script: GDScript = load("res://scripts/arcade/nadi_shooter_game.gd")
	var sh: Control = shooter_script.new()
	sh.size = Vector2(1000, 1500)
	sh.set("force_animate_in_tests", true)
	root.add_child(sh)
	sh.call("setup_game", 3202)
	sh.call("swap_bubbles")
	_assert_true(float(sh.get("_swap_anim_t")) > 0.0, "Nadi Shooter triggers smooth 180° orbital swap animation")

	sh.call("clear_grid")
	sh.call("set_bubble", Vector2i(3, 0), "heart")
	sh.call("set_bubble", Vector2i(4, 0), "heart")
	sh.call("set_bubble", Vector2i(3, 1), "brain")
	sh.call("set_bubble", Vector2i(0, 0), "lungs")
	sh.set("current_organ", "heart")
	var shot_res: Dictionary = sh.call("shoot_at_angle", -PI * 0.5, false)
	_assert_true(bool(shot_res.get("animating", false)), "Nadi Shooter launches smooth constant-velocity projectile")
	sh.call("advance_animations", 0.06)
	var dist_mid: float = float(sh.get("_flying_dist_px"))
	_assert_true(dist_mid > 50.0, "Nadi Shooter projectile advances smoothly by true pixel arc-length")
	for _s_i in range(20):
		sh.call("advance_animations", 0.08)
	_assert_true(not bool(sh.get("_flying_active")), "Nadi Shooter projectile lands and resolves cleanly")

	# Verify visible pop shockwaves & gravity avalanche physics
	sh.call("clear_grid")
	sh.call("set_bubble", Vector2i(3, 0), "heart")
	sh.call("set_bubble", Vector2i(4, 0), "heart")
	sh.call("set_bubble", Vector2i(3, 1), "kidneys")
	sh.call("set_bubble", Vector2i(0, 0), "lungs")
	sh.call("resolve_shot_at_cell", Vector2i(2, 0), "heart", 0)
	var pop_arr: Array = sh.get("_popping_bubbles")
	var fall_arr: Array = sh.get("_falling_bubbles")
	_assert_eq(pop_arr.size(), 3, "Nadi Shooter spawns 3 visible two-stage popping bubble animations")
	_assert_eq(fall_arr.size(), 1, "Nadi Shooter spawns gravity-tumbling avalanche bubble animation")
	sh.queue_free()

	# 4. Nadi Block Sub-Pixel Horizontal Glide, Cycle Scroll & Hard-Drop/Shatter Choreography
	var block_script: GDScript = load("res://scripts/arcade/nadi_block_game.gd")
	var bl: Control = block_script.new()
	bl.size = Vector2(1000, 1500)
	bl.set("force_animate_in_tests", true)
	root.add_child(bl)
	bl.call("setup_game", 3203, false)
	var start_col: int = int(bl.get("piece_col"))
	bl.call("move_horizontal", 1)
	var vis_x_immediate: float = float(bl.get("_vis_col_f"))
	_assert_true(absf(vis_x_immediate - float(start_col)) < 0.05, "Nadi Block starts sub-pixel glide from previous column instead of snapping")
	bl.call("advance_animations", 0.08)
	var vis_x_mid: float = float(bl.get("_vis_col_f"))
	_assert_true(vis_x_mid > float(start_col) + 0.3 and vis_x_mid <= float(start_col + 1), "Nadi Block smoothly interpolates column slide")
	bl.call("cycle_piece")
	_assert_true(float(bl.get("_cycle_anim_t")) > 0.0, "Nadi Block triggers smooth vertical cycle-scroll animation")

	bl.call("clear_grid")
	bl.set("active_piece", true)
	bl.set("piece_col", 2)
	bl.set("piece_row", 2)
	var match_orgs: Array[String] = ["heart", "heart", "heart"]
	bl.set("piece_organs", match_orgs)
	bl.call("hard_drop", false)
	var bl_q: Array = bl.get("_anim_queue")
	_assert_true(bl_q.size() >= 2, "Nadi Block queues hard_drop speed-ribbon followed by visible shatter animation")
	bl.queue_free()

	_save_mgr.clear_test_save_path()
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))
	_save_mgr.load_save()


func _test_v33_concurrent_swap_skill_shooter_and_fever() -> void:
	# 1. AudioManager Do-Re-Mi Harmonic Scale & Fever Tempo Reset Safety
	var p_do: float = float(_audio_mgr.call("play_combo_scale_sfx", 1, false))
	var p_sol: float = float(_audio_mgr.call("play_combo_scale_sfx", 5, false))
	var p_high_do: float = float(_audio_mgr.call("play_combo_scale_sfx", 8, false))
	_assert_true(absf(p_do - 1.0) < 0.01, "Do-Re-Mi step 1 (Do) starts at root pitch 1.0")
	_assert_true(p_sol > p_do and p_high_do > p_sol, "Do-Re-Mi scale strictly ascends from Do -> Sol -> High Do")
	_assert_true(absf(p_high_do - 2.0) < 0.02, "Do-Re-Mi step 8 hits exact octave 2.0 pitch")
	_audio_mgr.call("set_fever_music_boost", true)
	_assert_true(bool(_audio_mgr.call("is_fever_music_boost_active")), "AudioManager enables Fever music boost")
	_audio_mgr.call("play_music", "menu")
	_assert_true(not bool(_audio_mgr.call("is_fever_music_boost_active")), "Switching to menu music resets Fever tempo boost")

	# 2. Nadi Swap Concurrent Active Cascade (Swipe #2 while Swipe #1 is still shattering/falling!)
	var swap_script: GDScript = load("res://scripts/arcade/nadi_swap_game.gd")
	var sw: Control = swap_script.new()
	sw.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sw.size = Vector2(1000, 1500)
	sw.set("force_animate_in_tests", true)
	root.add_child(sw)
	sw.call("setup_game", 3301)

	var bg_p := ["brain", "lungs", "kidneys"]
	for r in range(9):
		for c in range(7):
			sw.call("set_cell", Vector2i(c, r), bg_p[(c + r) % 3], "")

	# Left match setup: swapping (2,5)->(2,4) completes hearts at (0,4),(1,4),(2,4)
	sw.call("set_cell", Vector2i(0, 4), "heart", "")
	sw.call("set_cell", Vector2i(1, 4), "heart", "")
	sw.call("set_cell", Vector2i(2, 4), "muscle", "")
	sw.call("set_cell", Vector2i(2, 5), "heart", "")

	# Right match setup (completely independent columns 4..6): swapping (6,7)->(6,6) completes stomachs at (4,6),(5,6),(6,6)
	sw.call("set_cell", Vector2i(4, 6), "stomach", "")
	sw.call("set_cell", Vector2i(5, 6), "stomach", "")
	sw.call("set_cell", Vector2i(6, 6), "liver", "")
	sw.call("set_cell", Vector2i(6, 7), "stomach", "")

	var sw1: Dictionary = sw.call("try_swap", Vector2i(2, 5), Vector2i(2, 4), false)
	_assert_true(bool(sw1.get("valid", false)), "Concurrent Swap #1 on left columns starts cleanly")
	sw.call("advance_animations", 0.26)
	_assert_eq(str(sw.call("get_active_anim_phase")), "shatter", "Left match is actively shattering at t=0.26s")
	_assert_true(not bool(sw.call("is_board_completely_idle")), "Board is NOT idle while left columns shatter")

	# Invariant #1 check: Swiping a busy shattering cell is safely rejected without spending a move!
	var moves_mid: int = int(sw.get("moves_left"))
	var busy_try: Dictionary = sw.call("try_swap", Vector2i(1, 4), Vector2i(1, 3), false)
	_assert_true(not bool(busy_try.get("valid", true)), "Swiping an actively shattering cell is safely rejected")
	_assert_true(bool(busy_try.get("busy_cell", false)), "Rejected busy cell reports busy_cell=true")
	_assert_eq(int(sw.get("moves_left")), moves_mid, "Swiping a busy cell spends 0 moves")

	# Concurrent Swipe #2 on settled right columns WITHOUT waiting for left shatter/fall to finish!
	var sw2: Dictionary = sw.call("try_swap", Vector2i(6, 7), Vector2i(6, 6), false)
	_assert_true(bool(sw2.get("valid", false)), "Concurrent Swap #2 succeeds IMMEDIATELY while left combo is still shattering!")

	# Advance simulation until all concurrent shatters, segmented gravity drops, and cascades settle
	for _i in range(30):
		sw.call("advance_animations", 0.12)
	_assert_true(bool(sw.call("is_board_completely_idle")), "Concurrent cascades settle cleanly back to idle")
	_assert_true(int(sw.get("max_combo_chain")) >= 1, "Concurrent swaps register combo (v4.2: chain resets per player swap)")

	var all_63_valid := true
	for r in range(9):
		for c in range(7):
			var cd: Dictionary = sw.call("get_cell", Vector2i(c, r))
			if str(cd.get("state", "")) != "idle" or (str(cd.get("organ", "")) == "" and str(cd.get("special", "")) == ""):
				all_63_valid = false
	_assert_true(all_63_valid, "All 63 cells are non-empty and idle with zero ghost/empty slots after concurrent cascades")

	# 3. Invariant #3 & #4: Stolen-Match Move Refund & Mid-Swap Blast Immunity
	for r in range(9):
		for c in range(7):
			sw.call("set_cell", Vector2i(c, r), bg_p[(c + r) % 3], "")
	# Left match includes a horizontal Line Blaster at (0,4) that will blast ALL of row 4 when Swap #1 lands!
	sw.call("set_cell", Vector2i(0, 4), "heart", "line_h")
	sw.call("set_cell", Vector2i(1, 4), "heart", "")
	sw.call("set_cell", Vector2i(2, 4), "muscle", "")
	sw.call("set_cell", Vector2i(2, 5), "heart", "")
	# Right match on row 4: (4,4)=stomach, (5,4)=stomach, (6,4)=liver, (6,5)=stomach
	sw.call("set_cell", Vector2i(4, 4), "stomach", "")
	sw.call("set_cell", Vector2i(5, 4), "stomach", "")
	sw.call("set_cell", Vector2i(6, 4), "liver", "")
	sw.call("set_cell", Vector2i(6, 5), "stomach", "")
	sw.set("moves_left", 10)

	sw.call("try_swap", Vector2i(2, 5), Vector2i(2, 4), false) # moves_left -> 9
	sw.call("advance_animations", 0.11) # Swap #1 is 0.05s away from landing (SWAP_DURATION=0.16s)
	var steal_sw2: Dictionary = sw.call("try_swap", Vector2i(6, 5), Vector2i(6, 4), false) # moves_left -> 8
	_assert_true(bool(steal_sw2.get("valid", false)), "Second swap starts validly before row-4 laser fires")
	_assert_eq(int(sw.get("moves_left")), 8, "Both swaps initially deduct 1 move each (10 -> 8)")
	# Advance past Swap #1 landing (fires line_h across row 4, destroying (4,4) & (5,4) while (6,4)<->(6,5) is mid-swap!)
	# Then Swap #2 lands with its match stolen -> must refund +1 move (8 -> 9) without crashing!
	for _j in range(25):
		sw.call("advance_animations", 0.10)
	_assert_true(int(sw.get("moves_left")) >= 9, "Stolen mid-flight match automatically refunds +1 move to player")

	# 4. Invariant #5: Final Move Deferred Game-Over Rescue via Active Cascade Wave-Up
	for r in range(9):
		for c in range(7):
			sw.call("set_cell", Vector2i(c, r), bg_p[(c + r) % 3], "")
	sw.call("set_cell", Vector2i(0, 2), "heart", "")
	sw.call("set_cell", Vector2i(1, 2), "heart", "")
	sw.call("set_cell", Vector2i(2, 2), "muscle", "")
	sw.call("set_cell", Vector2i(2, 3), "heart", "")
	sw.set("wave", 1)
	sw.set("wave_start_score", 0)
	sw.set("wave_target_score", 1600)
	sw.set("score", 1560)
	sw.set("moves_left", 1)
	sw.set("is_game_over", false)

	sw.call("try_swap", Vector2i(2, 3), Vector2i(2, 2), false)
	_assert_eq(int(sw.get("moves_left")), 0, "Final move spent brings moves_left to 0 mid-swap")
	_assert_true(not bool(sw.get("is_game_over")), "Game Over is deferred while final swap/cascade is still active")
	for _k in range(25):
		sw.call("advance_animations", 0.10)
	_assert_true(not bool(sw.get("is_game_over")), "Crossing wave target during final cascade rescues player from Game Over")
	_assert_true(int(sw.get("wave")) >= 2 and int(sw.get("moves_left")) >= 10, "Rescued wave grants +10 bonus moves")

	# 5. Zona Harmoni (8s Fever Mode) Activation, x2 Multiplier & Clean Expiry
	sw.call("force_ignite_fever_for_test")
	_assert_true(bool(sw.call("is_fever_active")), "Zona Harmoni Fever Mode activates cleanly")
	_assert_true(bool(_audio_mgr.call("is_fever_music_boost_active")), "Fever Mode activates BGM tempo boost")
	sw.call("advance_animations", 8.2)
	_assert_true(not bool(sw.call("is_fever_active")), "Zona Harmoni Fever Mode expires cleanly after 8.0s")
	_assert_true(not bool(_audio_mgr.call("is_fever_music_boost_active")), "Fever expiry restores normal BGM tempo")
	sw.queue_free()

	# 6. Nadi Shooter Skillful Short Fading Aim (No Landing Slot Spoiler!)
	var shooter_script: GDScript = load("res://scripts/arcade/nadi_shooter_game.gd")
	var sh: Control = shooter_script.new()
	sh.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sh.size = Vector2(1000, 1500)
	root.add_child(sh)
	sh.call("setup_game", 3302)
	var test_ang := deg_to_rad(-68.0)
	var full_t: Dictionary = sh.call("compute_aim_trajectory", test_ang)
	var prev_t: Dictionary = sh.call("get_aim_preview_points", test_ang)
	var arena_h: float = (sh.get("arena_size") as Vector2).y
	var prev_len: float = float(prev_t.get("actual_len", 0.0))
	_assert_true(prev_len > 60.0 and prev_len <= arena_h * 0.43, "Nadi Shooter aim preview is capped to ~42% arena height")
	var prev_pts: Array = prev_t.get("points", [])
	var land_cell: Vector2i = full_t.get("landing_cell", Vector2i(0, 0))
	var land_px: Vector2 = sh.call("cell_center", land_cell)
	var end_prev_px: Vector2 = prev_pts[prev_pts.size() - 1]
	_assert_true(end_prev_px.distance_to(land_px) > 150.0, "Short fading aim preview stops well short of revealing landing slot")
	sh.queue_free()


func _test_v34_eight_mode_sanctuary_hub() -> void:
	# 1. Backward-Compatible SHA-256 Save Migration (v3.3 3-mode -> v3.4 7-mode) + Cross-Mode Daily Quests
	var tmp_save := "user://test_v34_8modes_save.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	_save_mgr.set_test_save_path(tmp_save)
	var legacy_v33: Dictionary = _save_mgr.create_default_data()
	legacy_v33["arcade_best_scores"] = {"block": 1800, "swap": 2400, "shooter": 3100}
	legacy_v33["checksum"] = _save_mgr._compute_checksum(legacy_v33)
	var wf := FileAccess.open(tmp_save, FileAccess.WRITE)
	wf.store_string(JSON.stringify(legacy_v33))
	wf.close()

	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.3 3-mode save loads into v3.4 without checksum false-positive")
	_assert_eq(int(_save_mgr.get_arcade_best_score("block")), 1800, "Migrated v3.3 block score intact")
	_assert_eq(int(_save_mgr.get_arcade_best_score("fit")), 0, "Migrated v3.3 initializes fit best score to 0")

	for idx in range(_save_mgr.ARCADE_MODES.size()):
		var mkey: String = _save_mgr.ARCADE_MODES[idx]
		_save_mgr.record_arcade_score(mkey, 4000 + idx * 250)
	_save_mgr.record_arcade_activity(6, 2, 3, 2, "2026-11-29")
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.4 7-mode arcade_best_scores passes SHA-256 checksum roundtrip")
	_assert_eq(int(_save_mgr.get_arcade_best_score("fit")), 4750, "Nadi Fit best score persisted")
	_assert_eq(int(_save_mgr.get_arcade_best_score("merge")), 5000, "Nadi Merge best score persisted")
	_assert_eq(int(_save_mgr.get_arcade_best_score("sort")), 5250, "Nadi Sort best score persisted")
	_assert_eq(int(_save_mgr.get_arcade_best_score("memory")), 5500, "Nadi Memori best score persisted")
	var q_states: Array = _save_mgr.get_daily_quest_states("2026-11-29")
	_assert_true(int(q_states[0].get("current", 0)) >= 6, "record_arcade_activity increments QUEST_CHAINS across Arcade modes")
	_assert_true(int(q_states[1].get("current", 0)) >= 2, "record_arcade_activity increments QUEST_LOOPS across Arcade modes")

	# 2. Nadi Fit (8x8 Spatial Block-Fit + Tap-Rotate + Cross-Pulse + 4-Rotation Game-Over Guard)
	var fit_script: GDScript = load("res://scripts/arcade/nadi_fit_game.gd")
	_assert_true(fit_script != null, "NadiFitGame script loads cleanly")
	var fit_game: Control = fit_script.new()
	fit_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	fit_game.size = Vector2(980, 1460)
	root.add_child(fit_game)
	fit_game.call("setup_game", 34001, false)
	_assert_eq(int(fit_script.get("COLS")), 8, "Nadi Fit has 8 columns")
	_assert_eq(int(fit_script.get("ROWS")), 8, "Nadi Fit has 8 rows")

	# 4x 90-degree tap rotations restore canonical shape
	fit_game.call("set_custom_tray_piece", 0, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], "heart", "")
	var orig_cells: Array = ((fit_game.get("tray_pieces") as Array)[0] as Dictionary).get("cells", []).duplicate()
	for _r in range(4):
		fit_game.call("rotate_tray_piece", 0)
	var after4_cells: Array = ((fit_game.get("tray_pieces") as Array)[0] as Dictionary).get("cells", [])
	_assert_eq(after4_cells, orig_cells, "4x 90-degree rotations in Nadi Fit restore canonical block shape")

	# Simultaneous Row + Column Cross-Pulse Blast + Villain Toxin Purification + Salad 3x3 Bonus
	fit_game.call("clear_grid")
	for c in range(8):
		if c != 3:
			fit_game.call("set_organ_cell", Vector2i(c, 4), "heart")
	for r in range(8):
		if r != 4:
			if r == 1:
				fit_game.call("set_toxin_cell", Vector2i(3, r), "overload")
			elif r == 6:
				fit_game.call("set_bonus_cell", Vector2i(3, r), "care")
			else:
				fit_game.call("set_organ_cell", Vector2i(3, r), "lungs")
	fit_game.call("set_organ_cell", Vector2i(4, 6), "muscle") # Adjacent to Salad at (3,6) -> cleared by 3x3 bloom!
	fit_game.call("set_custom_tray_piece", 0, [Vector2i(0, 0)], "heart", "")
	fit_game.call("set_custom_tray_piece", 1, [Vector2i(0, 0)], "brain", "")
	fit_game.call("set_custom_tray_piece", 2, [Vector2i(0, 0)], "stomach", "")
	var fit_res: Dictionary = fit_game.call("place_tray_piece", 0, Vector2i(3, 4))
	_assert_true(bool(fit_res.get("placed", false)), "Nadi Fit places piece at intersection (3,4)")
	_assert_eq(int(fit_res.get("lines_cleared", 0)), 2, "Nadi Fit detects simultaneous row+col Cross-Pulse (2 lines)")
	_assert_eq(int(fit_res.get("toxins_cleared", 0)), 1, "Nadi Fit Cross-Pulse purifies Villain Toxin on cleared column")
	_assert_eq(str((fit_game.call("get_cell", Vector2i(4, 6)) as Dictionary).get("kind", "")), "empty", "Salad bonus cell triggers 3x3 surrounding clear")

	# 4-Rotation Game-Over Guard: board has ONLY 1 vertical 1x2 slot open at (7,6)-(7,7), piece is horizontal 2x1!
	fit_game.call("clear_grid")
	for r in range(8):
		for c in range(8):
			if not (c == 7 and (r == 6 or r == 7)):
				fit_game.call("set_organ_cell", Vector2i(c, r), "kidneys")
	fit_game.call("set_custom_tray_piece", 0, [Vector2i(0, 0), Vector2i(1, 0)], "heart", "")
	(fit_game.get("tray_pieces") as Array)[1] = {}
	(fit_game.get("tray_pieces") as Array)[2] = {}
	_assert_true(not bool(fit_game.call("can_place_cells", [Vector2i(0, 0), Vector2i(1, 0)], Vector2i(7, 6))), "Unrotated horizontal domino cannot fit in 1x2 vertical slot")
	_assert_true(bool(fit_game.call("can_place_any_remaining_piece")), "Nadi Fit 4-rotation guard keeps game alive because 90-deg rotation fits!")
	fit_game.queue_free()

	# 3. Nadi Merge (2D Suika Circle Physics + Atomic Merge Lock + Fruit Catalyst + Toxin Purify + Golden Heart Supernova)
	var merge_script: GDScript = load("res://scripts/arcade/nadi_merge_game.gd")
	_assert_true(merge_script != null, "NadiMergeGame script loads cleanly")
	var merge_game: Control = merge_script.new()
	merge_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	merge_game.size = Vector2(980, 1460)
	root.add_child(merge_game)
	merge_game.call("setup_game", 34002)

	# 3 overlapping tier-0 balls -> atomic lock merges ONLY 2 into 1 tier-1 ball, leaving 1 tier-0 ball (total 2 balls, zero duplication!)
	merge_game.call("clear_balls")
	merge_game.call("spawn_ball_direct", "organ", 0, Vector2(460, 1100))
	merge_game.call("spawn_ball_direct", "organ", 0, Vector2(472, 1100))
	merge_game.call("spawn_ball_direct", "organ", 0, Vector2(484, 1100))
	merge_game.call("spawn_ball_direct", "toxin", 0, Vector2(475, 1045), "overload")
	_assert_eq(int(merge_game.call("count_toxins")), 1, "Nadi Merge has 1 Villain Toxin sphere before merge")
	merge_game.call("step_physics", 0.05)
	var post_balls: Array = merge_game.get("balls")
	_assert_eq(post_balls.size(), 2, "3 touching tier-0 balls merge atomically into 1 tier-1 + 1 tier-0 (and purify adjacent toxin)")
	_assert_eq(int(merge_game.call("count_toxins")), 0, "Adjacent Villain Toxin sphere purified by merge shockwave")

	# Antioxidant Fruit ("catalyst") upgrades touched tier-2 Kidneys -> tier-3 Lungs!
	merge_game.call("clear_balls")
	merge_game.call("spawn_ball_direct", "organ", 2, Vector2(480, 1120))
	merge_game.call("spawn_ball_direct", "catalyst", 0, Vector2(490, 1120))
	merge_game.call("step_physics", 0.05)
	var cat_balls: Array = merge_game.get("balls")
	_assert_eq(cat_balls.size(), 1, "Catalyst merges cleanly into target organ sphere")
	_assert_eq(int((cat_balls[0] as Dictionary).get("tier", -1)), 3, "Antioxidant Fruit catalyst evolves tier-2 Kidneys into tier-3 Lungs")

	# Two Tier-6 Golden Hearts -> Sanctuary Supernova (+1500+ score & Fever ignite)
	merge_game.call("clear_balls")
	var pre_super_sc := int(merge_game.get("score"))
	merge_game.call("spawn_ball_direct", "organ", 6, Vector2(470, 1060))
	merge_game.call("spawn_ball_direct", "organ", 6, Vector2(495, 1060))
	merge_game.call("step_physics", 0.05)
	_assert_eq((merge_game.get("balls") as Array).size(), 0, "Two Tier-6 Hearts vanish in Sanctuary Supernova")
	_assert_true(int(merge_game.get("score")) >= pre_super_sc + 1500, "Golden Heart Supernova awards >= 1500 bonus points")
	_assert_true(bool(merge_game.call("is_fever_active")), "Golden Heart Supernova ignites Zona Harmoni Fever Mode")
	merge_game.queue_free()

	# 4. Nadi Sort (Solver-Verified 100% Solvable Tubes + Toxin Seal + Unlimited Undo + Free +1 Tube)
	var sort_script: GDScript = load("res://scripts/arcade/nadi_sort_game.gd")
	_assert_true(sort_script != null, "NadiSortGame script loads cleanly")
	var sort_game: Control = sort_script.new()
	sort_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sort_game.size = Vector2(980, 1460)
	root.add_child(sort_game)
	sort_game.call("setup_game", 34003)
	_assert_eq(int(sort_game.call("count_pure_tubes")), 0, "Wave 1 Nadi Sort starts with 0 pre-completed tubes")

	sort_game.call("generate_wave", 3)
	_assert_true(int(sort_game.get("sealed_tube_idx")) >= 0, "Wave 3 Nadi Sort places Villain Toxin seal on an empty tube")
	_assert_true(bool(sort_game.call("_verify_solvable_dfs", sort_game.get("tubes"), int(sort_game.get("sealed_tube_idx")), int(sort_game.get("goal_pure_tubes")))), "Wave 3 Nadi Sort state is verified 100% solvable by DFS solver")

	# Controlled pour + undo + seal shatter verification (bottom = index 0, top = back())
	var custom_tubes: Array = [
		["heart", "heart", "heart"],
		["brain", "brain", "brain", "heart"],
		["brain"],
		["lungs", "lungs", "lungs", "kidneys"],
		["kidneys", "kidneys", "kidneys", "lungs"],
		[],
		[]
	]
	sort_game.set("tubes", custom_tubes)
	sort_game.set("goal_pure_tubes", 4)
	sort_game.set("sealed_tube_idx", 6)
	var pour_r: Dictionary = sort_game.call("pour_tube", 1, 0)
	_assert_true(bool(pour_r.get("poured", false)), "Valid matching top-organ pour succeeds")
	_assert_true(bool(pour_r.get("became_pure", false)), "Completing 4 hearts marks tube pure")
	_assert_true(bool(pour_r.get("unlocked_seal", false)) and int(sort_game.get("sealed_tube_idx")) == -1, "First pure tube shatters Villain Toxin seal")
	_assert_true(bool(sort_game.call("undo_last_move")), "Limited Undo (v4.2) reverses last pour")
	_assert_eq(((sort_game.get("tubes") as Array)[0] as Array).size(), 3, "Undo restores source/dest tube contents")
	var pre_tube_cnt := (sort_game.get("tubes") as Array).size()
	_assert_true(bool(sort_game.call("add_extra_tube")), "+1 Tube helper adds an extra empty tube")
	_assert_eq((sort_game.get("tubes") as Array).size(), pre_tube_cnt + 1, "Tube count incremented by +1")
	_assert_true(not bool(sort_game.call("add_extra_tube")), "+1 Tube helper is capped to 1x per wave")
	sort_game.queue_free()

	# 5. Nadi Memori (Brain Synapse Boss Cards + Input Lock + Heal Pair + dr. Erta MedicalFactDeck Card)
	var mem_script: GDScript = load("res://scripts/arcade/nadi_memory_game.gd")
	_assert_true(mem_script != null, "NadiMemoryGame script loads cleanly")
	var mem_game: Control = mem_script.new()
	mem_game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mem_game.size = Vector2(980, 1460)
	root.add_child(mem_game)
	mem_game.call("setup_game", 34004)
	_assert_eq(str(mem_game.get("phase")), "peek", "Nadi Memori starts in 2.0s opening peek phase")
	mem_game.call("finish_opening_peek")
	_assert_eq(str(mem_game.get("phase")), "ready", "finish_opening_peek transitions Nadi Memori to ready")

	# Controlled cards: 0,1 = heart pair; 2,3 = care heal pair; 4 = brain; 5 = lungs
	mem_game.call("set_card_for_test", 0, "organ", "heart")
	mem_game.call("set_card_for_test", 1, "organ", "heart")
	mem_game.call("set_card_for_test", 2, "heal", "care")
	mem_game.call("set_card_for_test", 3, "heal", "care")
	mem_game.call("set_card_for_test", 4, "organ", "brain")
	mem_game.call("set_card_for_test", 5, "organ", "lungs")

	# Mismatch test + 3rd card input lock!
	mem_game.call("flip_card", 4)
	var mm_res: Dictionary = mem_game.call("flip_card", 5)
	_assert_true(bool(mm_res.get("flipped", false)) and not bool(mm_res.get("matched", true)), "Flipping brain + lungs registers mismatch")
	_assert_eq(str(mem_game.get("phase")), "resolving_mismatch", "Mismatch enters 0.68s study hold phase")
	var blocked_3rd: Dictionary = mem_game.call("flip_card", 0)
	_assert_true(bool(blocked_3rd.get("busy", false)) and not bool(blocked_3rd.get("flipped", true)), "3rd card tap during mismatch hold is strictly locked out")
	mem_game.call("advance_animations", 0.75)
	_assert_eq(str(mem_game.get("phase")), "ready", "Mismatch hold finishes cleanly back to ready")
	_assert_eq(int(mem_game.get("pulse_hp")), 92, "Boss attack deducts -8 Pulse HP on mismatch (100 -> 92)")

	# Salad/Fruit Heal Pair restores +20 HP (capped at 100)
	mem_game.set("pulse_hp", 70)
	mem_game.call("flip_card", 2)
	var heal_res: Dictionary = mem_game.call("flip_card", 3)
	_assert_true(bool(heal_res.get("matched", false)), "Flipping 2 Salad cards matches cleanly")
	_assert_eq(int(mem_game.get("pulse_hp")), 90, "Matching Salad/Fruit pair heals +20 Pulse HP (70 -> 90)")

	# Boss NEVER dies prematurely while unmatched pairs remain — requires 100% card completion!
	mem_game.set("pulse_hp", 70)
	mem_game.call("flip_card", 0)
	var mid_res: Dictionary = mem_game.call("flip_card", 1)
	_assert_true(bool(mid_res.get("matched", false)) and not bool(mid_res.get("boss_defeated", true)), "Matching 2nd pair does NOT prematurely defeat Boss while 8 cards remain")
	mem_game.call("set_card_for_test", 4, "organ", "brain")
	mem_game.call("set_card_for_test", 5, "organ", "brain")
	mem_game.call("set_card_for_test", 6, "organ", "lungs")
	mem_game.call("set_card_for_test", 7, "organ", "lungs")
	mem_game.call("set_card_for_test", 8, "organ", "kidneys")
	mem_game.call("set_card_for_test", 9, "organ", "kidneys")
	mem_game.call("set_card_for_test", 10, "organ", "stomach")
	mem_game.call("set_card_for_test", 11, "organ", "stomach")
	for pair_idx in [[4, 5], [6, 7], [8, 9]]:
		mem_game.call("flip_card", pair_idx[0])
		var step_res: Dictionary = mem_game.call("flip_card", pair_idx[1])
		_assert_true(bool(step_res.get("matched", false)) and not bool(step_res.get("boss_defeated", true)), "Boss remains alive until the very last card pair is matched")
	mem_game.set("pulse_hp", 70)
	mem_game.call("flip_card", 10)
	var kill_res: Dictionary = mem_game.call("flip_card", 11)
	_assert_eq(int(mem_game.call("count_unmatched_pairs")), 0, "All 12 cards (6 pairs) opened and matched on Boss defeat")
	_assert_true(bool(kill_res.get("boss_defeated", false)), "Matching final pair (100% cards cleared) defeats Villain Boss")
	_assert_eq(str(mem_game.get("phase")), "fact_reward", "Defeating Boss opens dr. Erta Health Insight reward phase")
	_assert_eq(int(mem_game.get("pulse_hp")), 80, "Defeating Boss grants +10 Pulse HP recovery (v4.2: 70 -> 80)")
	var drawn_fact: Dictionary = mem_game.get("last_drawn_fact")
	_assert_true(not drawn_fact.is_empty() and str(drawn_fact.get("text_id", "")) != "", "dr. Erta Health Insight card draws bilingual fact from MedicalFactDeck")
	mem_game.call("advance_to_next_boss")
	_assert_eq(int(mem_game.get("wave")), 2, "advance_to_next_boss starts Wave 2 Villain Boss")
	mem_game.queue_free()

	# 6. MainController Unified All-8-Games Numbered Hub + All 7 Arcade Modes Launch
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.show_screen("menu")

	_assert_true((main_inst.get("_mode_grid_all") as Control).visible, "Menu displays unified 2x4 grid of all 8 games")
	for btn_name in ["_btn_play", "_btn_mode_block", "_btn_mode_swap", "_btn_mode_shooter", "_btn_mode_fit", "_btn_mode_merge", "_btn_mode_sort", "_btn_mode_memory"]:
		var mbtn: Control = main_inst.get(btn_name)
		_assert_true(mbtn != null and mbtn.is_visible_in_tree(), "Numbered game button visible on front menu: " + btn_name)

	for mkey in ["fit", "merge", "sort", "memory"]:
		var gnode: Control = main_inst.call("start_arcade_mode", mkey, 34010)
		_assert_true(gnode != null, "Arcade Super-Hub launches new mode cleanly: " + mkey)
		_assert_eq(str(main_inst.get("_current_screen")), "arcade", "Host Arcade active for new mode: " + mkey)

	main_inst.queue_free()

	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _send_android_tap_with_emulated_mouse(target_ctrl: Control, method_name: String, pos: Vector2) -> void:
	# Reproduces exact Android Godot runtime sequence when emulate_mouse_from_touch=true:
	# 1) InputEventScreenTouch(pressed=true) -> 2) Emulated InputEventMouseButton(pressed=true)
	# -> 3) InputEventScreenTouch(pressed=false) -> 4) Emulated InputEventMouseButton(pressed=false)
	var st_down := InputEventScreenTouch.new()
	st_down.index = 0
	st_down.pressed = true
	st_down.position = pos
	target_ctrl.call(method_name, st_down)

	var mb_down := InputEventMouseButton.new()
	mb_down.button_index = MOUSE_BUTTON_LEFT
	mb_down.pressed = true
	mb_down.position = pos
	target_ctrl.call(method_name, mb_down)

	var st_up := InputEventScreenTouch.new()
	st_up.index = 0
	st_up.pressed = false
	st_up.position = pos
	target_ctrl.call(method_name, st_up)

	var mb_up := InputEventMouseButton.new()
	mb_up.button_index = MOUSE_BUTTON_LEFT
	mb_up.pressed = false
	mb_up.position = pos
	target_ctrl.call(method_name, mb_up)


func _test_v35_android_touch_guard_tutorials_and_medals() -> void:
	# 1. CRITICAL REGRESSION: Android Touch + Emulated Mouse Double-Fire Guard on Nadi Sort!
	var sort_script: GDScript = load("res://scripts/arcade/nadi_sort_game.gd")
	var sort_g: Control = sort_script.new()
	sort_g.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sort_g.size = Vector2(980, 1460)
	root.add_child(sort_g)
	sort_g.call("setup_game", 35001)
	var test_tubes: Array = [
		["brain", "brain", "brain", "heart"],
		["heart", "heart", "heart"],
		["lungs", "lungs", "lungs", "brain"],
		[],
		[]
	]
	sort_g.set("tubes", test_tubes)
	sort_g.set("goal_pure_tubes", 3)
	sort_g.set("sealed_tube_idx", -1)
	sort_g.call("_recompute_geometry")
	var rects: Array = sort_g.get("_tube_rects")
	var t0_center: Vector2 = (rects[0] as Rect2).get_center()
	var t1_center: Vector2 = (rects[1] as Rect2).get_center()
	var t3_center: Vector2 = (rects[3] as Rect2).get_center()

	# Single Android tap on Tube 0 MUST select Tube 0 and NOT immediately deselect via emulated MouseButton!
	_send_android_tap_with_emulated_mouse(sort_g, "_on_canvas_gui_input", t0_center)
	_assert_eq(int(sort_g.get("selected_tube")), 0, "Android single tap selects Tube 0 without emulated-mouse deselection")

	# Second Android tap on Tube 1 MUST pour top heart from Tube 0 into Tube 1!
	_send_android_tap_with_emulated_mouse(sort_g, "_on_canvas_gui_input", t1_center)
	_assert_eq(((sort_g.get("tubes") as Array)[1] as Array).size(), 4, "Second Android tap pours heart onto Tube 1 to complete 4/4 pure tube")

	# Drag-to-Pour test: drag top brain from Tube 2 directly onto Tube 0!
	var t2_center: Vector2 = (rects[2] as Rect2).get_center()
	var st_p := InputEventScreenTouch.new()
	st_p.index = 0
	st_p.pressed = true
	st_p.position = t2_center
	sort_g.call("_on_canvas_gui_input", st_p)
	var sd_m := InputEventScreenDrag.new()
	sd_m.index = 0
	sd_m.position = t0_center
	sort_g.call("_on_canvas_gui_input", sd_m)
	var st_r := InputEventScreenTouch.new()
	st_r.index = 0
	st_r.pressed = false
	st_r.position = t0_center
	sort_g.call("_on_canvas_gui_input", st_r)
	_assert_eq(((sort_g.get("tubes") as Array)[0] as Array).size(), 4, "Drag-to-pour transfers brain from Tube 2 to complete Tube 0")
	var _unused_c := t3_center

	# Hint solver test on a fresh wave
	sort_g.call("generate_wave", 2)
	var h_pair: Array = sort_g.call("trigger_hint")
	_assert_eq(h_pair.size(), 2, "Nadi Sort trigger_hint finds a valid [from, to] pour pair")
	_assert_true(bool(sort_g.call("can_pour", int(h_pair[0]), int(h_pair[1]))), "Hint move is legal according to can_pour")
	sort_g.queue_free()

	# 2. Android Touch + Emulated Mouse Guard on Nadi Shooter Cannon Swap & Nadi Memori Card Flip!
	var shooter_script: GDScript = load("res://scripts/arcade/nadi_shooter_game.gd")
	var sh_g: Control = shooter_script.new()
	sh_g.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sh_g.size = Vector2(980, 1460)
	root.add_child(sh_g)
	sh_g.call("setup_game", 35002)
	sh_g.call("_on_resized")
	sh_g.set("current_organ", "heart")
	sh_g.set("next_organ", "lungs")
	var lpos: Vector2 = sh_g.get("launcher_pos")
	_send_android_tap_with_emulated_mouse(sh_g, "_on_canvas_gui_input", lpos)
	_assert_eq(str(sh_g.get("current_organ")), "lungs", "Android tap on Nadi Shooter launcher swaps bubble ONCE (no double-swap cancel)")
	sh_g.queue_free()

	# 3. Nadi Fit Golden Full-Line Hover Preview Glow!
	var fit_script: GDScript = load("res://scripts/arcade/nadi_fit_game.gd")
	var fit_g: Control = fit_script.new()
	fit_g.set_anchors_preset(Control.PRESET_TOP_LEFT)
	fit_g.size = Vector2(980, 1460)
	root.add_child(fit_g)
	fit_g.call("setup_game", 35003, false)
	fit_g.call("clear_grid")
	for c in range(7):
		fit_g.call("set_organ_cell", Vector2i(c, 2), "heart")
	fit_g.call("set_custom_tray_piece", 0, [Vector2i(0, 0)], "heart", "")
	fit_g.set("_drag_slot", 0)
	fit_g.set("_drag_moved", true)
	fit_g.set("_hover_anchor", Vector2i(7, 2))
	fit_g.set("_hover_valid", true)
	var hover_comp: Dictionary = fit_g.call("get_hover_completable_lines")
	_assert_true(2 in (hover_comp.get("rows", []) as Array), "Nadi Fit highlights row 2 in gold when hovered block completes the row")
	fit_g.queue_free()

	# 4. 3-Tier Sanctuary Medals + v3.4 Save Backward Compatibility + 1-Page Pre-Game Tutorial Modal!
	var tmp_save := "user://test_v35_medals_guide.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	_save_mgr.set_test_save_path(tmp_save)
	var legacy_v34: Dictionary = _save_mgr.create_default_data()
	legacy_v34.erase("arcade_medals")
	legacy_v34["arcade_best_scores"]["sort"] = 3500 # Silver threshold (3200)
	legacy_v34["checksum"] = _save_mgr._compute_checksum(legacy_v34)
	var wf := FileAccess.open(tmp_save, FileAccess.WRITE)
	wf.store_string(JSON.stringify(legacy_v34))
	wf.close()

	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.4 save without arcade_medals loads cleanly into v3.5")
	_assert_eq(int(_save_mgr.get_arcade_medal_tier("sort")), 2, "Existing 3500 score in Nadi Sort automatically maps to Silver Medal (tier 2)")

	var charms_pre := int(_save_mgr.get_sanctuary_charms())
	var coins_pre := int(_save_mgr.get_wellness_coins())
	var gold_rec: Dictionary = _save_mgr.record_arcade_score("swap", 9200)
	_assert_eq(int(gold_rec.get("medal_tier", 0)), 3, "9200 score in Nadi Swap unlocks Gold Medal (tier 3)")
	_assert_eq(int(gold_rec.get("new_medal_tier", 0)), 3, "First-time Gold Medal reports new_medal_tier=3")
	_assert_eq(int(gold_rec.get("medal_coins", 0)), 400, "Unlocking Bronze+Silver+Gold together awards 60+120+220 = 400 bonus coins")
	_assert_eq(int(_save_mgr.get_sanctuary_charms()), charms_pre + 3, "Unlocking all 3 medal tiers awards +3 Sanctuary Charms")
	_assert_true(int(_save_mgr.get_wellness_coins()) >= coins_pre + 400, "Medal bonus coins added to SaveManager")

	var repeat_rec: Dictionary = _save_mgr.record_arcade_score("swap", 9300)
	_assert_eq(int(repeat_rec.get("new_medal_tier", -1)), 0, "Subsequent high score does not double-award claimed Gold Medal")

	# Test 1-Page Pre-Game Tutorial Modal flow on MainController
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.show_screen("menu")

	main_inst.call("request_start_game_mode", "sort")
	var guide_modal: Control = main_inst.get("_modal_mode_guide")
	_assert_true(guide_modal != null and guide_modal.visible, "Selecting 7. Nadi Sort opens 1-page visual pre-game tutorial card")
	var step1_lbl: Label = main_inst.get("_lbl_guide_step1")
	_assert_true(step1_lbl.text.length() > 15, "1-page tutorial populates localized step-by-step instructions")

	# Check "skip next time", confirm -> launches Nadi Sort AND persists skip preference!
	var skip_chk: CheckBox = main_inst.get("_chk_guide_skip")
	skip_chk.button_pressed = true
	main_inst.call("confirm_mode_guide")
	_assert_eq(str(main_inst.get("_current_screen")), "arcade", "Confirming 1-page tutorial launches Nadi Sort immediately")
	_assert_eq(str(main_inst.get("_active_arcade_mode")), "sort", "Active arcade mode is sort")
	_save_mgr.load_save()
	_assert_true(bool(_save_mgr.get_setting("skip_guide_sort", false)), "skip_guide_sort setting persists across save reload")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_v36_intro_cinematic_icons_and_polished_menu() -> void:
	# 1. Full-Screen Cold-Boot Poster & 3D Android Icon Suite Verification
	_assert_eq(
		str(ProjectSettings.get_setting("application/boot_splash/image")),
		"res://assets/intro/storyworks_boot_1080x2400.png",
		"Boot splash uses official dr. Erta STORYWORKS 1080x2400 full-screen boot cover"
	)
	_assert_eq(
		int(ProjectSettings.get_setting("application/boot_splash/stretch_mode")),
		4,
		"Boot splash stretch_mode=4 (COVER) enabled so cold boot fills entire phone screen"
	)

	var icon_specs := [
		["res://assets/icons/icon_1024.png", Vector2i(1024, 1024)],
		["res://assets/icons/launcher_192.png", Vector2i(192, 192)],
		["res://assets/icons/adaptive_fg_432.png", Vector2i(432, 432)],
		["res://assets/icons/adaptive_bg_432.png", Vector2i(432, 432)],
		["res://assets/backgrounds/boot_poster_1080x2400.png", Vector2i(1080, 2400)],
		["res://assets/backgrounds/intro_act1_sanctuary.jpg", Vector2i(1080, 2400)],
		["res://assets/backgrounds/intro_act2_villains.jpg", Vector2i(1080, 2400)],
		["res://assets/backgrounds/intro_act3_clash.jpg", Vector2i(1080, 2400)]
	]
	for spec in icon_specs:
		var p := str(spec[0])
		var expected_sz: Vector2i = spec[1]
		var tex: Texture2D = load(p) if ResourceLoader.exists(p) else null
		_assert_true(tex != null, "v3.6 asset loads cleanly: " + p)
		if tex != null:
			_assert_eq(Vector2i(tex.get_width(), tex.get_height()), expected_sz, "Exact dimensions for " + p)

	# 2. 4 Procedural Cinematic Sound Effects in AudioManager
	for sfx_key in ["intro_heartbeat", "intro_villain_storm", "intro_nadi_blast", "intro_logo_fanfare"]:
		_assert_true(bool(_audio_mgr.call("has_sfx_stream", sfx_key)), "AudioManager registers cinematic SFX: " + sfx_key)
		var wav: AudioStreamWAV = _audio_mgr.call("get_sfx_stream", sfx_key)
		_assert_true(wav != null and wav.data.size() > 40000, "Cinematic WAV has rich PCM payload: " + sfx_key)

	# 3. 4-Act IntroCinematicPlayer Full Playback + Synchronized SFX + Skip Button + 8 Unique Menu Icons
	var tmp_save := "user://test_v36_intro_menu.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.load_save()
	_save_mgr.set_setting("welcome_seen", true)

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.call("show_screen", "menu")

	# Verify all 8 game cards on Main Menu use 8 distinct non-duplicate icons!
	var icon_dict: Dictionary = main_inst.get("_mode_card_icons")
	var seen_tex_paths: Dictionary = {}
	for mkey_raw in _save_mgr.ALL_GAME_MODES:
		var mkey := str(mkey_raw)
		var ic_rect: TextureRect = icon_dict.get(mkey, null)
		_assert_true(ic_rect != null and ic_rect.texture != null, "Menu card has valid icon texture for mode: " + mkey)
		if ic_rect != null and ic_rect.texture != null:
			var rpath := ic_rect.texture.resource_path
			_assert_true(not seen_tex_paths.has(rpath), "Menu card icon is unique (no duplicate icon) for mode: " + mkey)
			seen_tex_paths[rpath] = mkey

	# Trigger 4-Act Intro Trailer from Main Menu 🎬 Intro button!
	_audio_mgr.call("clear_sfx_history")
	var btn_intro: Button = main_inst.get("_btn_menu_intro")
	_assert_true(btn_intro != null and btn_intro.is_visible_in_tree(), "Main Menu exposes visible 🎬 Intro button")
	main_inst.call("play_intro_cinematic")
	_assert_eq(str(main_inst.get("_current_screen")), "splash", "play_intro_cinematic switches to splash trailer screen")

	var intro_p: Control = main_inst.get("_intro_player")
	_assert_true(intro_p != null and bool(intro_p.get("is_playing")), "IntroCinematicPlayer starts playing")
	_assert_eq(int(intro_p.get("current_act")), 1, "IntroCinematicPlayer begins on Act 1 (Body Sanctuary)")

	intro_p.call("step_cinematic", 2.25)
	_assert_eq(int(intro_p.get("current_act")), 2, "IntroCinematicPlayer advances to Act 2 (Villain Invasion)")

	intro_p.call("step_cinematic", 2.30)
	_assert_eq(int(intro_p.get("current_act")), 3, "IntroCinematicPlayer advances to Act 3 (Nadi Pulse Blast)")

	intro_p.call("step_cinematic", 2.30)
	_assert_eq(int(intro_p.get("current_act")), 4, "IntroCinematicPlayer advances to Act 4 (NADILOOPA Finale)")

	var hist: Array = _audio_mgr.call("get_sfx_history")
	for expected_cue in ["intro_heartbeat", "intro_villain_storm", "intro_nadi_blast", "intro_logo_fanfare"]:
		_assert_true(expected_cue in hist, "IntroCinematicPlayer fired synchronized SFX cue: " + expected_cue)

	# Complete Act 4 -> automatically transitions to Main Menu!
	intro_p.call("step_cinematic", 2.00)
	_assert_true(not bool(intro_p.get("is_playing")), "IntroCinematicPlayer stops cleanly at end of Act 4")
	_assert_eq(str(main_inst.get("_current_screen")), "menu", "Completing 4-act intro transitions cleanly to Main Menu")

	# Replay intro & test Android tap + emulated MouseButton on ⏭ Skip button!
	main_inst.call("play_intro_cinematic")
	_assert_eq(str(main_inst.get("_current_screen")), "splash", "Replaying intro enters splash screen")
	_send_android_tap_with_emulated_mouse(intro_p, "_on_skip_gui_input", Vector2(920, 60))
	_assert_eq(str(main_inst.get("_current_screen")), "menu", "Android tap on ⏭ Skip exits intro cleanly to Main Menu")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_v361_anti_freeze_touch_release_and_modal_state_audit() -> void:
	var tmp_save := "user://test_v361_antifreeze.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.load_save()
	_save_mgr.set_setting("welcome_seen", true)
	for gm in _save_mgr.ALL_GAME_MODES:
		_save_mgr.set_setting("skip_guide_" + str(gm), true)

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)

	# 1. Nadi Chain: Off-Canvas Touch-Up + Swallowed Touch-Up Self-Healing + Modal/Pause PlayState Invariant
	main_inst.call("start_level", 1)
	var touch_ctrl: Control = main_inst.get("_touch_ctrl")
	var board_rend: Control = main_inst.get("_board_renderer")
	board_rend.size = Vector2(980, 1480)
	touch_ctrl.size = Vector2(980, 1480)
	board_rend.call("_recompute_geometry")
	var c00: Vector2 = board_rend.call("cell_center", Vector2i(0, 0))
	var c10: Vector2 = board_rend.call("cell_center", Vector2i(1, 0))

	var st_down := InputEventScreenTouch.new()
	st_down.index = 0
	st_down.pressed = true
	st_down.position = c00
	touch_ctrl.call("_gui_input", st_down)
	_assert_eq(int(touch_ctrl.get("_active_touch_idx")), 0, "Nadi Chain begins touch drag with index 0")

	# Release finger OUTSIDE TouchInputController rect -> _input must catch it and clear _active_touch_idx!
	var st_up_outside := InputEventScreenTouch.new()
	st_up_outside.index = 0
	st_up_outside.pressed = false
	st_up_outside.position = Vector2(540, -180)
	touch_ctrl.call("_input", st_up_outside)
	_assert_eq(int(touch_ctrl.get("_active_touch_idx")), -1, "Nadi Chain off-canvas finger release clears _active_touch_idx cleanly")
	_assert_eq(int(_game_mgr.get("play_state")), int(_game_mgr.PlayState.READY), "Nadi Chain returns to READY after off-canvas release")

	# Swallowed release (OS gesture eats pressed=false) -> next pressed=true MUST self-heal and accept immediately!
	touch_ctrl.call("_gui_input", st_down)
	_assert_eq(int(touch_ctrl.get("_active_touch_idx")), 0, "Nadi Chain touch 1 active before OS interruption")
	var st_down_next := InputEventScreenTouch.new()
	st_down_next.index = 0
	st_down_next.pressed = true
	st_down_next.position = c10
	touch_ctrl.call("_gui_input", st_down_next)
	_assert_true(bool(touch_ctrl.get("_is_dragging")), "Nadi Chain self-heals stale touch and accepts new press immediately")
	touch_ctrl.call("cancel_active_gesture")

	# Modal/Pause Deadlock Regression: Jeda -> Pengaturan -> Cara Main -> _close_modals() MUST NOT leave game frozen!
	main_inst.call("pause_game")
	_assert_eq(int(_game_mgr.get("play_state")), int(_game_mgr.PlayState.PAUSED), "pause_game enters PAUSED")
	_assert_true(not bool(touch_ctrl.get("input_enabled")), "pause_game disables board input while paused")
	main_inst.set("_settings_return_to_pause", true)
	main_inst.call("_open_modal", main_inst.get("_modal_settings"))
	main_inst.call("_open_modal", main_inst.get("_modal_howto"))
	# Pressing HowTo Close when _settings_return_to_pause=true returns to Settings, and direct _close_modals() resumes READY!
	(main_inst.get("_btn_howto_close") as Button).pressed.emit()
	_assert_true((main_inst.get("_modal_settings") as Control).visible, "Closing HowTo from Pause->Settings returns cleanly to Settings")
	main_inst.call("_close_modals")
	_assert_eq(int(_game_mgr.get("play_state")), int(_game_mgr.PlayState.READY), "_close_modals normalizes PAUSED back to READY so game never freezes")
	_assert_true(bool(touch_ctrl.get("input_enabled")), "_close_modals re-enables TouchInputController input")

	# Guide opened mid-SELECTING -> closing modal restores READY + input_enabled!
	_game_mgr.set("play_state", _game_mgr.PlayState.SELECTING)
	main_inst.call("open_mode_guide", "chain", false)
	main_inst.call("_close_modals")
	_assert_eq(int(_game_mgr.get("play_state")), int(_game_mgr.PlayState.READY), "Closing guide opened during SELECTING restores READY")
	_assert_true(bool(touch_ctrl.get("input_enabled")), "Closing guide re-enables board input")

	# 2. All 6 Drag/Aim Arcade Games: Off-Canvas Touch-Up + Mid-Animation Release + Self-Healing Press Audit
	# 2a. Nadi Block (including mid-pop animation release!)
	var blk_g: Control = main_inst.call("start_arcade_mode", "block", 36101)
	var blk_cv: Control = blk_g.get("_board_canvas")
	blk_cv.size = Vector2(980, 1380)
	blk_g.call("_recompute_geometry")
	var st_blk_d := InputEventScreenTouch.new()
	st_blk_d.index = 0
	st_blk_d.pressed = true
	st_blk_d.position = Vector2(400, 500)
	blk_g.call("_on_canvas_gui_input", st_blk_d)
	_assert_eq(int(blk_g.get("_touch_idx")), 0, "Nadi Block starts touch gesture")
	# Simulate pop animation starting while finger is down, then finger lifts inside canvas!
	blk_g.set("_pop_timer", 0.20)
	var st_blk_u := InputEventScreenTouch.new()
	st_blk_u.index = 0
	st_blk_u.pressed = false
	st_blk_u.position = Vector2(400, 500)
	blk_g.call("_on_canvas_gui_input", st_blk_u)
	_assert_eq(int(blk_g.get("_touch_idx")), -1, "Nadi Block releases _touch_idx even when is_animating() is true")
	blk_g.set("_pop_timer", 0.0)

	# 2b. Nadi Swap off-canvas release
	var swp_g: Control = main_inst.call("start_arcade_mode", "swap", 36102)
	var swp_cv: Control = swp_g.get("_board_canvas")
	swp_cv.size = Vector2(980, 1380)
	swp_g.call("_recompute_geometry")
	var swp_p0: Vector2 = swp_g.call("_cell_center", Vector2i(2, 2))
	var st_swp_d := InputEventScreenTouch.new()
	st_swp_d.index = 0
	st_swp_d.pressed = true
	st_swp_d.position = swp_p0
	swp_g.call("_on_canvas_gui_input", st_swp_d)
	_assert_eq(int(swp_g.get("_drag_touch_idx")), 0, "Nadi Swap starts drag")
	var st_swp_out := InputEventScreenTouch.new()
	st_swp_out.index = 0
	st_swp_out.pressed = false
	st_swp_out.position = Vector2(500, -250)
	swp_g.call("_input", st_swp_out)
	_assert_eq(int(swp_g.get("_drag_touch_idx")), -1, "Nadi Swap clears _drag_touch_idx on off-canvas release")

	# 2c. Nadi Shooter mid-flight & off-canvas release
	var sht_g: Control = main_inst.call("start_arcade_mode", "shooter", 36103)
	var sht_cv: Control = sht_g.get("_board_canvas")
	sht_cv.size = Vector2(980, 1380)
	sht_g.call("_recompute_geometry")
	var st_sht_d := InputEventScreenTouch.new()
	st_sht_d.index = 0
	st_sht_d.pressed = true
	st_sht_d.position = Vector2(490, 500)
	sht_g.call("_on_canvas_gui_input", st_sht_d)
	_assert_eq(int(sht_g.get("_aim_touch_idx")), 0, "Nadi Shooter begins aiming")
	sht_g.set("_flying_active", true)
	var st_sht_u := InputEventScreenTouch.new()
	st_sht_u.index = 0
	st_sht_u.pressed = false
	st_sht_u.position = Vector2(490, 500)
	sht_g.call("_on_canvas_gui_input", st_sht_u)
	_assert_eq(int(sht_g.get("_aim_touch_idx")), -1, "Nadi Shooter clears _aim_touch_idx even if _flying_active is true")
	sht_g.set("_flying_active", false)

	# 2d. Nadi Fit off-canvas release + bottom-row placement near tray slot
	var fit_g: Control = main_inst.call("start_arcade_mode", "fit", 36104)
	var fit_cv: Control = fit_g.get("_board_canvas")
	fit_cv.size = Vector2(980, 1460)
	fit_g.call("_recompute_geometry")
	var fit_slots: Array = fit_g.get("_slot_rects")
	var slot0_c: Vector2 = (fit_slots[0] as Rect2).get_center()
	var st_fit_d := InputEventScreenTouch.new()
	st_fit_d.index = 0
	st_fit_d.pressed = true
	st_fit_d.position = slot0_c
	fit_g.call("_on_canvas_gui_input", st_fit_d)
	_assert_eq(int(fit_g.get("_drag_slot")), 0, "Nadi Fit grabs tray piece 0")
	var st_fit_out := InputEventScreenTouch.new()
	st_fit_out.index = 0
	st_fit_out.pressed = false
	st_fit_out.position = Vector2(500, 2350)
	fit_g.call("_input", st_fit_out)
	_assert_eq(int(fit_g.get("_drag_slot")), -1, "Nadi Fit clears _drag_slot on off-canvas release")
	_assert_eq(int(fit_g.get("_drag_touch_id")), -1, "Nadi Fit clears _drag_touch_id on off-canvas release")

	# 2e. Nadi Merge off-canvas release onto bottom button cancels drop cleanly without freezing
	var mrg_g: Control = main_inst.call("start_arcade_mode", "merge", 36105)
	var mrg_cv: Control = mrg_g.get("_board_canvas")
	mrg_cv.size = Vector2(980, 1460)
	mrg_g.call("_recompute_geometry")
	var st_mrg_d := InputEventScreenTouch.new()
	st_mrg_d.index = 0
	st_mrg_d.pressed = true
	st_mrg_d.position = Vector2(490, 400)
	mrg_g.call("_on_canvas_gui_input", st_mrg_d)
	_assert_eq(int(mrg_g.get("_aim_touch_id")), 0, "Nadi Merge begins aim")
	var st_mrg_out := InputEventScreenTouch.new()
	st_mrg_out.index = 0
	st_mrg_out.pressed = false
	st_mrg_out.position = Vector2(490, 2380)
	mrg_g.call("_input", st_mrg_out)
	_assert_eq(int(mrg_g.get("_aim_touch_id")), -1, "Nadi Merge clears _aim_touch_id on off-canvas release")

	# 2f. Nadi Sort: Arcade Pause->_close_modals() unfreeze + Off-Canvas Release + 0-Move Deadlock Auto-Rescue!
	var srt_g: Control = main_inst.call("start_arcade_mode", "sort", 36106)
	var srt_cv: Control = srt_g.get("_board_canvas")
	srt_cv.size = Vector2(980, 1460)
	srt_g.call("_recompute_geometry")
	main_inst.call("pause_game")
	_assert_true(bool(srt_g.get("is_paused")), "Arcade Nadi Sort pauses cleanly")
	main_inst.call("_close_modals")
	_assert_true(not bool(srt_g.get("is_paused")), "_close_modals unpauses Arcade Nadi Sort so it never freezes")
	_assert_eq(int(_game_mgr.get("play_state")), int(_game_mgr.PlayState.READY), "Arcade play_state restored to READY")

	# Force a human-created 0-move deadlock in Nadi Sort and verify trigger_hint() rescues it automatically!
	var dead_tubes: Array = [
		["heart", "brain", "heart", "lungs"],
		["brain", "lungs", "brain", "heart"],
		["lungs", "heart", "lungs", "brain"]
	]
	srt_g.set("tubes", dead_tubes)
	srt_g.set("goal_pure_tubes", 3)
	srt_g.set("sealed_tube_idx", -1)
	srt_g.set("extra_tube_used", true)
	srt_g.call("_recompute_geometry")
	srt_g.call("_sync_helper_buttons")
	_assert_true(not bool(srt_g.call("has_any_valid_move")), "Deadlocked Nadi Sort board accurately detected as 0 valid moves")
	var rescue_pair: Array = srt_g.call("trigger_hint")
	_assert_eq(rescue_pair.size(), 2, "trigger_hint() auto-rescues deadlocked Nadi Sort board with free reshuffle and valid hint")
	_assert_true(bool(srt_g.call("has_any_valid_move")), "Rescued Nadi Sort board has valid playable moves again")

	# 3. Arcade Game-Over -> Organ Lab -> Android Back returns to _modal_arcade_over instead of stranding on dead board!
	srt_g.set("is_game_over", true)
	_game_mgr.set("play_state", _game_mgr.PlayState.LOSE)
	main_inst.call("_open_modal", main_inst.get("_modal_arcade_over"))
	main_inst.set("_lab_return_to_arcade_over", true)
	main_inst.call("_open_modal", main_inst.get("_modal_lab"))
	main_inst.call("_handle_back_request")
	_assert_true((main_inst.get("_modal_arcade_over") as Control).visible, "Android Back from post-game Organ Lab returns to Arcade Over modal cleanly")

	# 4. Shorter 16:9 Phone (1080x1920) Responsive Fullscreen Modal Verification (Close button never clipped!)
	main_inst.size = Vector2(1080, 1920)
	main_inst.call("_update_safe_area")
	var alm_modal: Control = main_inst.get("_modal_almanac")
	var lab_modal: Control = main_inst.get("_modal_lab")
	_assert_true(alm_modal.custom_minimum_size.y <= 1880.0, "Fullscreen Almanac modal fits inside 1080x1920 16:9 screen without clipping Close button")
	_assert_true(lab_modal.custom_minimum_size.y <= 1880.0, "Fullscreen Organ Lab modal fits inside 1080x1920 16:9 screen without clipping Close button")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_v37_organ_perks_difficulty_revive_archive_and_circuit() -> void:
	var tmp_save := "user://test_v370_deepening.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	_save_mgr.set_test_save_path(tmp_save)

	# 1. Backward-Compatible v3.6.1 Save Migration (No Checksum Corruption!) + Medium Fresh Default
	var fresh_def: Dictionary = _save_mgr.create_default_data()
	_assert_eq(str(fresh_def["settings"]["difficulty"]), "medium", "Fresh v3.7.0 profile defaults difficulty to friendly Medium (6x9)")
	var legacy_v361: Dictionary = fresh_def.duplicate(true)
	legacy_v361.erase("captain_organ")
	legacy_v361.erase("unlocked_facts")
	legacy_v361.erase("daily_circuit")
	(legacy_v361["settings"] as Dictionary).erase("show_stage_facts")
	legacy_v361["unlocked_level"] = 14
	legacy_v361["wellness_coins"] = 380
	legacy_v361["checksum"] = _save_mgr._compute_checksum(legacy_v361)
	var fw := FileAccess.open(tmp_save, FileAccess.WRITE)
	fw.store_string(JSON.stringify(legacy_v361))
	fw.close()
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.6.1 save loads into v3.7.0 with 0 SHA-256 checksum mismatch")
	_assert_eq(int(_save_mgr.get_unlocked_level()), 14, "v3.6.1 unlocked_level preserved after migration")
	_assert_eq(str(_save_mgr.get_captain_organ()), "heart", "Migrated v3.6.1 profile receives default Captain Organ 'heart'")

	# 2. Organ Lab 2.0 Passive Superpowers & 1.5x Captain Synergy
	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.data["wellness_coins"] = 2500
	_assert_true(_save_mgr.set_captain_organ("lungs"), "set_captain_organ('lungs') succeeds")
	_assert_eq(str(_save_mgr.get_captain_organ()), "lungs", "Captain Organ updated to 'lungs'")
	_assert_true(_save_mgr.upgrade_organ("lungs"), "Upgrade lungs Lv1->2")
	_assert_true(_save_mgr.upgrade_organ("heart"), "Upgrade heart Lv1->2")
	var perks_now := OrganPerks.from_save_manager(_save_mgr)
	_assert_true(float(perks_now.get("lungs_fever_bonus_sec", 0.0)) > 0.9, "Captain Lungs Lv.2 grants 1.5x boosted Fever duration (>0.9s)")
	_assert_true(int(perks_now.get("heart_pulse_heal", 0)) >= 2, "Non-Captain Heart Lv.2 still grants simultaneous passive Pulse heal")

	# Verify Heart Perk heals Pulse on a 5-tile chain in ChainResolver!
	BoardState.set_difficulty_grid("medium")
	var bs_p := BoardState.new()
	for r in range(BoardState.ROWS):
		for c in range(BoardState.COLS):
			bs_p.set_organ(Vector2i(c, r), "brain")
	var chain5: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
	for pt in chain5:
		bs_p.set_organ(pt, "heart")
	var lv_p := {"id": 1, "moves": 10, "organ_pool": ["heart", "brain", "lungs"], "objectives": {"score": 99999}}
	var prog_p := LevelManager.create_initial_progress(lv_p)
	prog_p["pulse_meter"] = 70
	prog_p["organ_upgrades"] = _save_mgr.data["organ_upgrades"].duplicate(true)
	prog_p["captain_organ"] = "heart"
	var rng_p := RandomNumberGenerator.new()
	rng_p.seed = 3701
	var res_p := ChainResolver.resolve_turn(bs_p, chain5, lv_p, prog_p, rng_p, _game_mgr.config.get("balance", {}))
	_assert_true(int(res_p.get("perk_pulse_heal", 0)) > 0 and int(prog_p["pulse_meter"]) > 70, "Heart Perk heals Pulse Meter on 5+ chain")

	# 3. Global Difficulty (Easy / Medium / Hard) Scaling Across Arcade Modes
	var swap_sc: GDScript = load("res://scripts/arcade/nadi_swap_game.gd")
	var shoot_sc: GDScript = load("res://scripts/arcade/nadi_shooter_game.gd")
	var mem_sc: GDScript = load("res://scripts/arcade/nadi_memory_game.gd")
	var blk_sc: GDScript = load("res://scripts/arcade/nadi_block_game.gd")

	_save_mgr.set_setting("difficulty", "easy")
	var sw_e: Control = swap_sc.new()
	root.add_child(sw_e)
	sw_e.call("setup_game", 3710)
	var sh_e: Control = shoot_sc.new()
	root.add_child(sh_e)
	sh_e.call("setup_game", 3711)
	var mm_e: Control = mem_sc.new()
	root.add_child(mm_e)
	mm_e.call("setup_game", 3712)
	var bl_e: Control = blk_sc.new()
	root.add_child(bl_e)
	bl_e.call("setup_game", 3713)

	_save_mgr.set_setting("difficulty", "hard")
	var sw_h: Control = swap_sc.new()
	root.add_child(sw_h)
	sw_h.call("setup_game", 3710)
	var sh_h: Control = shoot_sc.new()
	root.add_child(sh_h)
	sh_h.call("setup_game", 3711)
	var mm_h: Control = mem_sc.new()
	root.add_child(mm_h)
	mm_h.call("setup_game", 3712)
	var bl_h: Control = blk_sc.new()
	root.add_child(bl_h)
	bl_h.call("setup_game", 3713)

	_assert_true(int(sw_e.get("moves_left")) > int(sw_h.get("moves_left")), "Nadi Swap Easy grants more starting moves than Hard")
	_assert_true(int(sh_e.get("shots_until_push")) > int(sh_h.get("shots_until_push")), "Nadi Shooter Easy grants more shots before ceiling push than Hard")
	_assert_true(int(mm_e.get("boss_max_hp")) < int(mm_h.get("boss_max_hp")), "Nadi Memory Easy spawns gentler Boss HP than Hard")
	_assert_true(float(bl_e.call("_get_fall_interval")) > float(bl_h.call("_get_fall_interval")), "Nadi Block Easy falls slower than Hard")

	# 4. Arcade Second Wind Revival (All 6 Losing Modes + 1x Cap + Charm/Coin Payment)
	var fit_sc: GDScript = load("res://scripts/arcade/nadi_fit_game.gd")
	var mrg_sc: GDScript = load("res://scripts/arcade/nadi_merge_game.gd")
	var ft_g: Control = fit_sc.new()
	root.add_child(ft_g)
	ft_g.call("setup_game", 3720)
	var mg_g: Control = mrg_sc.new()
	mg_g.size = Vector2(980, 1420)
	root.add_child(mg_g)
	mg_g.call("setup_game", 3721)

	for arc_n in [bl_e, sw_e, sh_e, ft_g, mg_g, mm_e]:
		arc_n.set("is_game_over", true)
		_assert_true(bool(arc_n.call("apply_second_wind")), "%s apply_second_wind() rescues dead board on 1st revive" % arc_n.get_class())
		_assert_true(not bool(arc_n.get("is_game_over")), "Revived Arcade mode clears is_game_over")
		arc_n.set("is_game_over", true)
		_assert_true(not bool(arc_n.call("apply_second_wind")), "Arcade Second Wind strictly capped to 1x per session")

	_save_mgr.data["sanctuary_charms"] = 1
	_save_mgr.data["wellness_coins"] = 250
	_assert_eq(str(_save_mgr.spend_second_wind_cost(100)), "charm", "Second Wind spends 1 Sanctuary Charm first when available")
	_assert_eq(str(_save_mgr.spend_second_wind_cost(100)), "coins", "Second Wind falls back to 100 Wellness Coins when Charms == 0")
	_assert_eq(int(_save_mgr.get_wellness_coins()), 150, "Wellness Coins deducted by 100 on coin-based Second Wind")

	for n_free in [sw_e, sh_e, mm_e, bl_e, sw_h, sh_h, mm_h, bl_h, ft_g, mg_g]:
		n_free.queue_free()

	# 5. Fact Archive (330 Facts), 4-Tab Encyclopedia, 20 Achievements, Daily 3-Game Circuit, Featured 1.5x & Endless Wave 2+ Fix
	_save_mgr.set_setting("difficulty", "medium")
	var fact_drawn := MedicalFactDeck.draw_next_fact(_save_mgr)
	_assert_true(not fact_drawn.is_empty() and _save_mgr.get_unlocked_fact_count() >= 1, "Drawing a Medical Fact automatically records it in unlocked_facts archive")
	var arch_fact := MedicalFactDeck.get_fact_by_id(int(fact_drawn.get("id", 1)))
	_assert_true(not arch_fact.is_empty(), "MedicalFactDeck.get_fact_by_id retrieves archived fact cleanly")

	var test_day := "2026-12-01"
	var feat_m := str(_save_mgr.call("get_featured_mode_for_date", test_day))
	_assert_true(feat_m in (_save_mgr.get("ALL_GAME_MODES") as Array), "Daily Featured 1.5x Mode selects valid game mode")
	_save_mgr.record_daily_mode_played("chain", test_day)
	_save_mgr.record_daily_mode_played("swap", test_day)
	_assert_true(not bool(_save_mgr.get_daily_circuit_state(test_day).get("claimable", true)), "2 modes played does not yet unlock 3-Game Circuit")
	_save_mgr.record_daily_mode_played("memory", test_day)
	_assert_true(bool(_save_mgr.get_daily_circuit_state(test_day).get("claimable", false)), "Playing 3 distinct modes unlocks Daily 3-Game Circuit")
	var pre_circ_coins := int(_save_mgr.get_wellness_coins())
	var pre_circ_charms := int(_save_mgr.get_sanctuary_charms())
	_assert_true(_save_mgr.claim_daily_circuit(test_day), "Claiming Daily 3-Game Circuit succeeds")
	_assert_eq(int(_save_mgr.get_wellness_coins()), pre_circ_coins + 120, "Daily 3-Game Circuit awards +120 Wellness Coins")
	_assert_eq(int(_save_mgr.get_sanctuary_charms()), pre_circ_charms + 1, "Daily 3-Game Circuit awards +1 Sanctuary Charm")

	var end_coins := int(_save_mgr.record_endless_run(4, 3300))
	_assert_true(end_coins > 0, "Endless Zen runs now award Wellness Coins for Organ Lab")

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	_assert_eq((main_inst.get("ACHIEVEMENT_KEYS") as Array).size(), 20, "Sanctuary Encyclopedia registers 20 Achievements across all 8 games")

	# Verify all 4 Almanac tabs render without errors
	for t_key in ["cards", "villains", "facts", "badges"]:
		main_inst.set("_almanac_tab", t_key)
		main_inst.call("_refresh_almanac_ui")
		_assert_true((main_inst.get("_alm_list_box") as VBoxContainer).get_child_count() > 0, "Almanac tab '%s' populates entries cleanly" % t_key)

	# Verify Endless Wave 2+ preserves organ_upgrades, captain_organ, and fever state!
	_save_mgr.set_captain_organ("lungs")
	main_inst.call("start_endless_mode")
	var prog_w1: Dictionary = main_inst.get("progress")
	prog_w1["fever_charge"] = 2
	prog_w1["fever_turns"] = 1
	main_inst.call("_advance_endless_wave")
	var prog_w2: Dictionary = main_inst.get("progress")
	_assert_eq(str(prog_w2.get("captain_organ", "")), "lungs", "Endless Wave 2+ preserves Captain Organ")
	_assert_true(typeof(prog_w2.get("organ_upgrades", null)) == TYPE_DICTIONARY and int((prog_w2["organ_upgrades"] as Dictionary).get("lungs", 1)) >= 2, "Endless Wave 2+ preserves Organ Lab upgrades")
	_assert_eq(int(prog_w2.get("fever_turns", 0)), 1, "Endless Wave 2+ preserves active Harmony Fever turns")

	main_inst.queue_free()
	_save_mgr.set_setting("difficulty", "hard")
	BoardState.set_difficulty_grid("hard")
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_v38_zero_board_shift_full_memory_and_arcade_level_up() -> void:
	var tmp_save := "user://nadiloopa_test_v38.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	_save_mgr.set_test_save_path(tmp_save)

	# 1. Backward-compatible SaveManager v3.7.0 -> v3.8.0 checksum & arcade_best_levels persistence
	var legacy_v37: Dictionary = _save_mgr.create_default_data()
	legacy_v37.erase("arcade_best_levels")
	legacy_v37["wellness_coins"] = 777
	legacy_v37["checksum"] = _save_mgr._compute_checksum(legacy_v37)
	var f_leg := FileAccess.open(tmp_save, FileAccess.WRITE)
	f_leg.store_string(JSON.stringify(legacy_v37))
	f_leg.close()
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.7.0 save without arcade_best_levels loads cleanly with valid checksum")
	_assert_eq(_save_mgr.get_wellness_coins(), 777, "v3.7.0 wellness_coins preserved across v3.8.0 migration")
	_assert_eq(_save_mgr.get_arcade_best_level("block"), 1, "Default arcade_best_level starts at 1")
	var lv_rec: Dictionary = _save_mgr.record_arcade_level_clear("block", 1, 950)
	_assert_eq(int(lv_rec.get("best_level", 0)), 2, "Clearing Level 1 unlocks Level 2 in arcade_best_levels")
	_assert_true(int(lv_rec.get("coins_earned", 0)) >= 18, "Stage clear awards Wellness Coin bonus")
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "v3.8.0 save with arcade_best_levels reloads with valid SHA-256 checksum")
	_assert_eq(_save_mgr.get_arcade_best_level("block"), 2, "arcade_best_levels persists across disk reload")

	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.set_setting("difficulty", "hard")
	_save_mgr.set_setting("show_stage_facts", true)
	for mk in _save_mgr.ALL_GAME_MODES:
		_save_mgr.set_setting("skip_guide_" + str(mk), true)

	# 2. Zero Horizontal HUD Overflow + Drift-Proof Shake Lock Across All 8 Games (ID & EN, 1080x2400 & 1080x1920)
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.show_screen("menu")

	var vfx_inst: Control = (load("res://scripts/ui/vfx_controller.gd") as GDScript).new()
	root.add_child(vfx_inst)

	for vp_sz_raw in [Vector2(1080, 2400), Vector2(1080, 1920)]:
		var vp_sz: Vector2 = vp_sz_raw
		main_inst.size = vp_sz
		main_inst.call("_update_safe_area")
		var inner_w: float = vp_sz.x - 40.0
		for loc in ["id", "en"]:
			_loc_mgr.set_language(loc, false)
			main_inst.call("_refresh_texts")
			main_inst.call("start_level", 50)
			var prog: Dictionary = main_inst.get("progress")
			prog["score"] = 999999
			prog["moves_left"] = 99
			prog["combo_streak"] = 5
			prog["fever_turns"] = 3
			main_inst.call("_refresh_hud")

			var game_screen: Control = main_inst.get("_screen_game")
			var game_vb: Control = game_screen.get_child(0) as Control
			_assert_true(game_vb.size.x <= vp_sz.x + 1.0 and game_vb.get_combined_minimum_size().x <= inner_w + 1.0, "Nadi Chain root_vb never overflows horizontally (%s @ %dx%d: size=%.1f, min=%.1f)" % [loc, int(vp_sz.x), int(vp_sz.y), game_vb.size.x, game_vb.get_combined_minimum_size().x])

			var br: Control = main_inst.get("_board_renderer")
			var tc: Control = main_inst.get("_touch_ctrl")
			var bh: Control = main_inst.get("_board_host")
			bh.size = Vector2(inner_w, vp_sz.y - 620.0)
			br.call("refresh_layout_after_show")
			for _s in range(25):
				vfx_inst.call("trigger_shake", br, 12.0)
				br.call("apply_visual_shake", 12.0)
			_assert_eq(br.position, Vector2.ZERO, "BoardRenderer.position stays locked at (0,0) after 25 overlapping shakes")
			_assert_eq(tc.position, Vector2.ZERO, "TouchInputController.position stays locked at (0,0)")
			var b_orig: Vector2 = br.get("board_origin")
			var b_sz: Vector2 = br.get("board_pixel_size")
			_assert_true(b_orig.x >= 0.0 and (b_orig.x + b_sz.x) <= bh.size.x + 1.0, "Nadi Chain grid stays centered inside _board_host (%s @ %dx%d)" % [loc, int(vp_sz.x), int(vp_sz.y)])

			for mkey in ["block", "swap", "shooter", "fit", "merge", "sort", "memory"]:
				var gnode: Control = main_inst.call("start_arcade_mode", mkey, 38000)
				var arc_screen: Control = main_inst.get("_screen_arcade")
				var arc_vb: Control = arc_screen.get_child(0) as Control
				_assert_true(arc_vb.size.x <= vp_sz.x + 1.0 and arc_vb.get_combined_minimum_size().x <= inner_w + 1.0, "Arcade %s HUD never overflows horizontally (%s @ %dx%d: size=%.1f, min=%.1f)" % [mkey, loc, int(vp_sz.x), int(vp_sz.y), arc_vb.size.x, arc_vb.get_combined_minimum_size().x])
				for _s2 in range(15):
					vfx_inst.call("trigger_shake", gnode, 9.0)
				_assert_eq(gnode.position, Vector2.ZERO, "Arcade %s root position never drifts from (0,0) under rapid shakes" % mkey)
				if mkey == "block":
					var b_canvas: Control = gnode.get("_board_canvas")
					_assert_eq(b_canvas.position, Vector2.ZERO, "NadiBlock _board_canvas position never drifts from (0,0)")
				elif mkey == "memory":
					var f_ov: Control = gnode.get("_fact_overlay")
					_assert_true(f_ov != null and f_ov.get_parent() is CenterContainer, "NadiMemory _fact_overlay is wrapped in full-rect CenterContainer")

	vfx_inst.queue_free()

	main_inst.size = Vector2(1080, 2400)
	main_inst.call("_update_safe_area")
	_loc_mgr.set_language("id", false)
	main_inst.call("_refresh_texts")

	# 3. Nadi Memory 100% Card-Completion Invariant Across Waves 1 (4x3), 3 (4x4), 5 (4x5), 8 (4x6) even in Fever Mode!
	var mem_standalone: Control = (load("res://scripts/arcade/nadi_memory_game.gd") as GDScript).new()
	mem_standalone.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mem_standalone.size = Vector2(980, 1500)
	root.add_child(mem_standalone)
	mem_standalone.call("setup_game", 38101)
	var expected_cards := {1: 12, 3: 16, 5: 20, 8: 24}
	for w_test in [1, 3, 5, 8]:
		mem_standalone.call("_start_boss_wave", w_test)
		mem_standalone.call("finish_opening_peek")
		var cards_arr: Array = mem_standalone.get("cards")
		_assert_eq(cards_arr.size(), int(expected_cards[w_test]), "Nadi Memory Wave %d deals %d cards" % [w_test, int(expected_cards[w_test])])
		var num_pairs := cards_arr.size() / 2
		for p_i in range(num_pairs):
			var org_id: String = str(BoardState.ORGANS[p_i % BoardState.ORGANS.size()])
			mem_standalone.call("set_card_for_test", p_i * 2, "organ", org_id)
			mem_standalone.call("set_card_for_test", p_i * 2 + 1, "organ", org_id)
		# Activate Fever Mode (2x score) — Boss must STILL require 100% card completion!
		mem_standalone.set("fever_timer", 8.0)
		for p_i in range(num_pairs - 1):
			mem_standalone.call("flip_card", p_i * 2)
			var r_mid: Dictionary = mem_standalone.call("flip_card", p_i * 2 + 1)
			_assert_true(not bool(r_mid.get("boss_defeated", true)), "Wave %d: matching pair %d/%d with Fever active never kills Boss prematurely" % [w_test, p_i + 1, num_pairs])
			_assert_true(int(mem_standalone.get("boss_hp")) > 0, "Wave %d: Boss HP stays > 0 while cards remain unmatched" % w_test)
		mem_standalone.call("flip_card", (num_pairs - 1) * 2)
		var r_last: Dictionary = mem_standalone.call("flip_card", (num_pairs - 1) * 2 + 1)
		_assert_eq(int(mem_standalone.call("count_unmatched_pairs")), 0, "Wave %d: 0 unmatched pairs left on final flip" % w_test)
		_assert_true(bool(r_last.get("boss_defeated", false)), "Wave %d: matching final pair defeats Boss cleanly" % w_test)
	mem_standalone.queue_free()

	# 4. End-to-End Stage-by-Stage Level-Up Modal + Progressive Escalation Across ALL 7 Arcade Modes + Endless Zen
	var lv_modal: PanelContainer = main_inst.get("_modal_arcade_level_up")
	_assert_true(lv_modal != null, "_modal_arcade_level_up constructed in MainController")

	# 4a. Block
	var g_block: Control = main_inst.call("start_arcade_mode", "block", 38201)
	_assert_true(bool(g_block.get("pause_on_level_complete")), "Block sets pause_on_level_complete = true in MainController")
	var block_t1 := int(g_block.get("level_target_score"))
	g_block.set("score", block_t1)
	g_block.call("_trigger_level_complete")
	_assert_true(lv_modal.visible and bool(g_block.get("awaiting_next_level")), "Block Level 1 clear pauses board & opens Celebration Modal")
	_assert_eq(_save_mgr.get_arcade_best_level("block"), 2, "Block Level 1 clear saves best level 2")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_block.get("speed_level")) == 2, "Block advances to Level 2 on Confirm")
	_assert_true(int(g_block.get("level_target_score")) > block_t1, "Block Level 2 escalates target score")

	# 4b. Swap
	var g_swap: Control = main_inst.call("start_arcade_mode", "swap", 38202)
	var swap_t1 := int(g_swap.get("wave_target_score"))
	g_swap.set("score", swap_t1)
	g_swap.call("_check_wave_advance")
	_assert_true(lv_modal.visible and bool(g_swap.get("awaiting_next_level")), "Swap Level 1 clear opens Celebration Modal")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_swap.get("wave")) == 2, "Swap advances to Level 2 with fresh board")
	_assert_true(int(g_swap.get("wave_target_score")) > swap_t1, "Swap Level 2 escalates target score")

	# 4c. Shooter
	var g_shoot: Control = main_inst.call("start_arcade_mode", "shooter", 38203)
	_assert_true(int(g_shoot.get("ceiling_pushes_left")) >= 1, "Shooter Wave 1 has ceiling headroom before the danger row")
	g_shoot.call("clear_grid")
	g_shoot.call("set_bubble", Vector2i(3, 0), "heart")
	g_shoot.call("set_bubble", Vector2i(4, 0), "heart")
	g_shoot.call("resolve_shot_at_cell", Vector2i(2, 0), "heart", 1)
	_assert_true(lv_modal.visible and bool(g_shoot.get("awaiting_next_level")), "Shooter clearing all bubbles opens Celebration Modal")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_shoot.get("wave")) == 2 and int(g_shoot.call("count_occupied")) > 0, "Shooter advances to Wave 2 with new bubble rows")

	# 4d. Fit
	var g_fit: Control = main_inst.call("start_arcade_mode", "fit", 38204)
	var fit_t1 := int(g_fit.get("level_target_score"))
	g_fit.set("score", fit_t1)
	g_fit.call("_trigger_level_complete")
	_assert_true(lv_modal.visible and bool(g_fit.get("awaiting_next_level")), "Fit Level 1 clear opens Celebration Modal")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_fit.get("wave")) == 2 and int(g_fit.get("level_target_score")) > fit_t1, "Fit advances to Level 2 with higher target & new obstacles")

	# 4e. Merge
	var g_merge: Control = main_inst.call("start_arcade_mode", "merge", 38205)
	var merge_t1 := int(g_merge.get("level_target_score"))
	g_merge.set("score", merge_t1)
	g_merge.call("_trigger_level_complete")
	_assert_true(lv_modal.visible and bool(g_merge.get("awaiting_next_level")), "Merge Level 1 clear opens Celebration Modal")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_merge.get("level")) == 2 and int(g_merge.get("level_target_score")) > merge_t1, "Merge advances to Level 2 with escalated target")

	# 4f. Sort
	var g_sort: Control = main_inst.call("start_arcade_mode", "sort", 38206)
	g_sort.set("tubes", [["heart", "heart", "heart"], ["heart"], []])
	g_sort.set("goal_pure_tubes", 1)
	g_sort.set("sealed_tube_idx", -1)
	g_sort.call("pour_tube", 1, 0)
	_assert_true(lv_modal.visible and bool(g_sort.get("awaiting_next_level")) and int(g_sort.get("wave")) == 1, "Sort solving tubes pauses on Wave 1 & opens Celebration Modal")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_sort.get("wave")) == 2, "Sort advances to Wave 2 on Confirm")

	# 4g. Memory
	var g_mem: Control = main_inst.call("start_arcade_mode", "memory", 38207)
	g_mem.call("finish_opening_peek")
	var mem_cards: Array = g_mem.get("cards")
	for p_i in range(mem_cards.size() / 2):
		var org_k: String = str(BoardState.ORGANS[p_i % BoardState.ORGANS.size()])
		g_mem.call("set_card_for_test", p_i * 2, "organ", org_k)
		g_mem.call("set_card_for_test", p_i * 2 + 1, "organ", org_k)
	for p_i in range(mem_cards.size() / 2):
		g_mem.call("flip_card", p_i * 2)
		g_mem.call("flip_card", p_i * 2 + 1)
	var mem_fact_ov: Control = g_mem.get("_fact_overlay")
	_assert_true(lv_modal.visible and not mem_fact_ov.visible, "Memory Boss clear opens unified Celebration Modal with dr. Erta fact card")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and int(g_mem.get("wave")) == 2, "Memory advances to Boss Level 2 on Confirm")

	# 4h. Endless Zen Wave Clear Modal
	main_inst.call("start_endless_mode")
	main_inst.call("_advance_endless_wave")
	_assert_true(lv_modal.visible and bool(main_inst.get("_lvup_is_endless_chain")), "Endless Zen wave clear opens Celebration Modal")
	main_inst.call("_confirm_arcade_next_level")
	_assert_true(not lv_modal.visible and _game_mgr.play_state == _game_mgr.PlayState.READY, "Endless Zen resumes Wave 2 cleanly on Confirm")

	# Verify Menu Hub displays unlocked Arcade levels (Lv.2)
	main_inst.show_screen("menu")
	var card_map: Dictionary = main_inst.get("_mode_card_labels")
	var block_sub_lbl: Label = card_map["block"]["sub"]
	_assert_true(block_sub_lbl.text.find("Lv.2") != -1, "Menu Hub displays unlocked Arcade level ('Lv.2') on game card")

	main_inst.queue_free()
	_save_mgr.set_setting("difficulty", "hard")
	BoardState.set_difficulty_grid("hard")
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_v39_storyworks_boot_snappy_animations_and_xl_scaling() -> void:
	# 1. Official dr. Erta STORYWORKS SOP Cold-Boot & Asset Verification
	_assert_eq(
		str(ProjectSettings.get_setting("application/run/main_scene")),
		"res://scenes/boot_splash.tscn",
		"Main entry scene is official dr. Erta STORYWORKS boot_splash.tscn"
	)
	_assert_eq(
		Color(ProjectSettings.get_setting("application/boot_splash/bg_color")),
		Color(0, 0, 0, 1),
		"Android native boot_splash/bg_color is pure #000000 black for zero-flash handoff"
	)
	_assert_true(ResourceLoader.exists("res://assets/intro/storyworks_intro.ogv"), "Official storyworks_intro.ogv exists")
	var vstream := load("res://assets/intro/storyworks_intro.ogv")
	_assert_true(vstream is VideoStream, "storyworks_intro.ogv loads cleanly as Godot 4 VideoStream")

	var cover_tex: Texture2D = load("res://assets/intro/storyworks_cover_9x16.jpg")
	_assert_true(cover_tex != null, "Official Dr. Erta Storyworks 9:16 cover loads cleanly")
	if cover_tex != null:
		_assert_eq(Vector2i(cover_tex.get_width(), cover_tex.get_height()), Vector2i(1080, 1920), "Storyworks cover is exact 1080x1920 9:16 HD")

	var boot_tex: Texture2D = load("res://assets/intro/storyworks_boot_1080x2400.png")
	_assert_true(boot_tex != null, "Official 1080x2400 Storyworks boot cover loads cleanly")
	if boot_tex != null:
		_assert_eq(Vector2i(boot_tex.get_width(), boot_tex.get_height()), Vector2i(1080, 2400), "Storyworks boot image is exact 1080x2400")

	# 2. BootSplash 0.80s Skip Lock & Overlay Playback Contract
	var boot_packed: PackedScene = load("res://scenes/boot_splash.tscn")
	_assert_true(boot_packed != null, "scenes/boot_splash.tscn loads cleanly")
	var boot_inst: Control = boot_packed.instantiate()
	boot_inst.set("is_overlay_mode", true)
	boot_inst.size = Vector2(1080, 2400)
	root.add_child(boot_inst)
	boot_inst.call("start_playback")
	_assert_true(boot_inst.visible and not bool(boot_inst.get("_exiting")), "BootSplash overlay playback starts visible")

	var tap_ev := InputEventScreenTouch.new()
	tap_ev.index = 0
	tap_ev.pressed = true
	tap_ev.position = Vector2(540, 1200)
	boot_inst.set("_elapsed", 0.30)
	boot_inst.call("_input", tap_ev)
	_assert_true(not bool(boot_inst.get("_exiting")), "BootSplash enforces 0.80s skip lock against accidental early tap")

	boot_inst.set("_elapsed", 0.95)
	boot_inst.call("_input", tap_ev)
	_assert_true(bool(boot_inst.get("_exiting")) or not boot_inst.visible, "BootSplash skips cleanly on tap after 0.80s")
	boot_inst.queue_free()

	# 3. Front Main Page dr. Erta STORYWORKS Cover Card, Interactive Video Showcase & 60 FPS Icon Motion
	var tmp_save := "user://test_v39_storyworks_xl.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.set_setting("welcome_seen", true)
	_save_mgr.set_setting("intro_cinematic_seen_v36", true)
	_save_mgr.set_setting("reduce_motion", false)

	var boot_gd: GDScript = load("res://scripts/ui/boot_splash.gd")
	boot_gd.set("has_played_boot_video", false)

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)
	main_inst.call("show_screen", "menu")

	var btn_sw: Button = main_inst.get("_btn_menu_storyworks_cover")
	_assert_true(btn_sw != null and btn_sw.visible, "Front Main Page displays interactive dr. Erta STORYWORKS Cover & Video Card")
	if btn_sw != null:
		_assert_true(btn_sw.custom_minimum_size.y >= 104.0, "Storyworks Front-Page Cover Card is large & prominent (>=104px tall)")
		btn_sw.pressed.emit()
		var sw_ov: Control = main_inst.get("_storyworks_overlay")
		_assert_true(sw_ov != null and sw_ov.visible, "Tapping Storyworks Front-Page Cover Card launches official opening video overlay")
		if sw_ov != null:
			sw_ov.call("force_skip_now")
			_assert_true(not sw_ov.visible, "Skipping Storyworks video overlay returns cleanly to Main Menu")

	# Verify 60 FPS staggered bounce & tilt on Main Menu game icons
	main_inst.call("_process", 0.21)
	var menu_icons: Dictionary = main_inst.get("_mode_card_icons")
	var chain_ic: Control = menu_icons.get("chain", null)
	_assert_true(chain_ic != null and (chain_ic.scale.distance_to(Vector2.ONE) > 0.001 or absf(chain_ic.rotation) > 0.001), "Main Menu game icons animate with lively 60 FPS bounce & tilt")

	# 4. Large-Screen (1080x2400) Viewport-Filling Proportions & Snappy Animation Speeds Across All Games
	# 4a. Nadi Memory: 3x4 portrait XL grid on Wave 1 + snappy flip & mismatch hold
	var g_mem: Control = main_inst.call("start_arcade_mode", "memory", 39001)
	var mem_cv: Control = g_mem.get("_board_canvas")
	mem_cv.size = Vector2(1024, 1860)
	g_mem.call("_recompute_geometry")
	_assert_eq(Vector2i(int(g_mem.get("cols")), int(g_mem.get("rows"))), Vector2i(3, 4), "Nadi Memory Wave 1 uses tall-screen 3x4 portrait layout (12 XL cards)")
	var mem_rects: Array = g_mem.get("_card_rects")
	_assert_eq(mem_rects.size(), 12, "Nadi Memory computes 12 XL card rectangles")
	var mem_r0: Rect2 = mem_rects[0]
	_assert_true(mem_r0.size.x >= 310.0 and mem_r0.size.y >= 350.0, "Nadi Memory Wave 1 cards fill tall screen generously (>=310x350 px)")
	var mem_consts: Dictionary = (g_mem.get_script() as GDScript).get_script_constant_map()
	_assert_true(float(mem_consts.get("MISMATCH_HOLD_SEC", 1.0)) <= 0.55, "Nadi Memory mismatch hold tightened for snappy pacing")

	# 4b. Nadi Sort: 2-row spacious crystal tubes (6 tubes = 3x2, >=215px wide) + fast 0.15s pour
	var g_sort: Control = main_inst.call("start_arcade_mode", "sort", 39002)
	var sort_cv: Control = g_sort.get("_board_canvas")
	sort_cv.size = Vector2(1024, 1860)
	g_sort.call("_recompute_geometry")
	var t_rects: Array = g_sort.get("_tube_rects")
	_assert_eq(t_rects.size(), 6, "Nadi Sort Wave 1 renders 6 crystal tubes in 3x2 portrait grid")
	var tr0: Rect2 = t_rects[0]
	var tr3: Rect2 = t_rects[3]
	_assert_true(tr3.position.y > tr0.position.y + 400.0, "Nadi Sort 6 tubes use spacious 2-row portrait layout on tall screens")
	_assert_true(tr0.size.x >= 215.0 and float(g_sort.get("_icon_px")) >= 190.0, "Nadi Sort crystal tubes & organ icons are +50% larger (>=215px tube, >=190px icon)")
	var sort_consts: Dictionary = (g_sort.get_script() as GDScript).get_script_constant_map()
	_assert_true(float(sort_consts.get("POUR_DURATION", 1.0)) <= 0.16, "Nadi Sort pour animation is snappy (<=0.16s)")

	# 4c. Nadi Merge: Tall XL Sanctuary Jar (>=960x1400 px) + snappy gravity/drop cooldown
	var g_merge: Control = main_inst.call("start_arcade_mode", "merge", 39003)
	var merge_cv: Control = g_merge.get("_board_canvas")
	merge_cv.size = Vector2(1024, 1680)
	g_merge.call("_recompute_geometry")
	var jrect: Rect2 = g_merge.get("jar_rect")
	_assert_true(jrect.size.x >= 960.0 and jrect.size.y >= 1400.0, "Nadi Merge Sanctuary Jar expands to fill tall 1080x2400 screen (>=960x1400 px)")
	var merge_consts: Dictionary = (g_merge.get_script() as GDScript).get_script_constant_map()
	_assert_true(float(merge_consts.get("DROP_COOLDOWN_SEC", 1.0)) <= 0.32 and float(merge_consts.get("GRAVITY_PX", 0.0)) >= 2100.0, "Nadi Merge drop physics & cooldown are fast and responsive")

	# 4d. Nadi Fit: Edge-to-edge 8x8 board (cell_px >= 122) + larger tray preview blocks
	var g_fit: Control = main_inst.call("start_arcade_mode", "fit", 39004)
	var fit_cv: Control = g_fit.get("_board_canvas")
	fit_cv.size = Vector2(1024, 1560)
	g_fit.call("_recompute_geometry")
	_assert_true(int(g_fit.get("cell_px")) >= 122, "Nadi Fit 8x8 board scales edge-to-edge on 1080px screen (cell_px >= 122)")

	# 4e. Nadi Swap, Nadi Block & Nadi Shooter snappy animation constants & board width
	var g_swap: Control = main_inst.call("start_arcade_mode", "swap", 39005)
	var swap_cv: Control = g_swap.get("_board_canvas")
	swap_cv.size = Vector2(1024, 1520)
	g_swap.call("_recompute_geometry")
	var swap_consts: Dictionary = (g_swap.get_script() as GDScript).get_script_constant_map()
	_assert_true(int(g_swap.get("cell_px")) >= 122 and float(swap_consts.get("SWAP_DURATION", 1.0)) <= 0.17, "Nadi Swap scales edge-to-edge with snappy <=0.17s swap")

	var g_blk: Control = main_inst.call("start_arcade_mode", "block", 39006)
	var blk_consts: Dictionary = (g_blk.get_script() as GDScript).get_script_constant_map()
	_assert_true(float(blk_consts.get("HARD_DROP_DURATION", 1.0)) <= 0.10 and float(blk_consts.get("CYCLE_DURATION", 1.0)) <= 0.11, "Nadi Block hard-drop & cycle animations are snappy")

	var g_sht: Control = main_inst.call("start_arcade_mode", "shooter", 39007)
	var sht_consts: Dictionary = (g_sht.get_script() as GDScript).get_script_constant_map()
	_assert_true(float(sht_consts.get("PROJECTILE_SPEED_PX", 0.0)) >= 2400.0 and float(sht_consts.get("POP_SHATTER_DURATION", 1.0)) <= 0.20, "Nadi Shooter projectile & pop animations are snappy")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_v40_captain_ultimates_golden_capsules_art_and_hype() -> void:
	# 1. Verify all 5 new v4.0.0 3D RGBA art assets load cleanly with non-zero dimensions
	var art_paths := [
		"res://assets/sprites/tiles/card_back_sanctuary.png",
		"res://assets/sprites/tiles/special_golden_capsule.png",
		"res://assets/sprites/tiles/particle_coin_gold.png",
		"res://assets/sprites/tiles/particle_lightning.png",
		"res://assets/ui/banner_captain_cutin_bg.png"
	]
	for ap in art_paths:
		_assert_true(ResourceLoader.exists(ap), "v4.0.0 art asset exists: " + ap)
		var tex: Texture2D = load(ap)
		_assert_true(tex != null and tex.get_width() >= 128 and tex.get_height() >= 128, "v4.0.0 Texture2D valid size: " + ap)

	# 2. Verify all 4 new procedural AudioManager excitement SFX exist with rich PCM data
	var sfx_dict: Dictionary = _audio_mgr.get("_sfx_streams")
	for sfx_key in ["captain_ultimate", "coin_magnet", "firework_burst", "hype_ultra"]:
		_assert_true(sfx_dict.has(sfx_key), "AudioManager synthesized v4.0.0 SFX: " + sfx_key)
		var wav: AudioStreamWAV = sfx_dict.get(sfx_key, null)
		_assert_true(wav != null and wav.data.size() >= 12000, "v4.0.0 SFX has rich PCM data: " + sfx_key)

	# 3. Bilingual EN/ID parity for all v4.0.0 Captain Ultimate, Hype Callout & Golden Capsule keys
	var parity_issues: Array = _loc_mgr.call("validate_parity")
	_assert_eq(parity_issues.size(), 0, "LocalizationManager EN/ID parity 100% valid in v4.0.0")
	var v40_keys := [
		"CAPTAIN_ULT_CHARGE", "CAPTAIN_ULT_READY", "CAPTAIN_CUTIN_TITLE",
		"CAPTAIN_ULT_DESC_CHAIN", "CAPTAIN_ULT_DESC_BLOCK", "CAPTAIN_ULT_DESC_SWAP",
		"CAPTAIN_ULT_DESC_SHOOTER", "CAPTAIN_ULT_DESC_FIT", "CAPTAIN_ULT_DESC_MERGE",
		"CAPTAIN_ULT_DESC_SORT", "CAPTAIN_ULT_DESC_MEMORY",
		"HYPE_TIER_1", "HYPE_TIER_2", "HYPE_TIER_3", "HYPE_TIER_4", "HYPE_TIER_5",
		"GOLDEN_CAPSULE_BURST"
	]
	for loc_code in ["id", "en"]:
		_loc_mgr.call("set_language", loc_code, false)
		for k in v40_keys:
			var val := str(_loc_mgr.call("tr_key", k, {"pct": 50, "organ": "HEART", "coins": 16}))
			_assert_true(val != "" and val != k, "v4.0.0 localized key valid (%s): %s" % [loc_code, k])

	# 4. OrganPerks Captain Ultimate Spec across all 7 organs x 8 modes + AmbientBiomeCanvas
	var perks_gd: GDScript = load("res://scripts/core/organ_perks.gd")
	for org in ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]:
		for mk in ["chain", "block", "swap", "shooter", "fit", "merge", "sort", "memory"]:
			var spec: Dictionary = perks_gd.call("get_captain_ultimate_spec", org, mk)
			_assert_eq(str(spec.get("organ", "")), org, "Captain Ultimate spec organ matches: " + org)
			_assert_eq(str(spec.get("desc_key", "")), "CAPTAIN_ULT_DESC_" + mk.to_upper(), "Captain Ultimate desc key matches: " + mk)

	var biome_gd: GDScript = load("res://scripts/ui/ambient_biome_canvas.gd")
	_assert_true(biome_gd != null, "AmbientBiomeCanvas script loads cleanly")
	var biome_inst: Control = biome_gd.new()
	root.add_child(biome_inst)
	_assert_eq((biome_inst.get("_motes") as Array).size(), 26, "AmbientBiomeCanvas initializes 26 ambient motes/bubbles")
	biome_inst.call("set_biome_chapter", 7)
	_assert_eq(int(biome_inst.get("biome_chapter")), 7, "AmbientBiomeCanvas updates biome chapter")
	biome_inst.call("trigger_hype_aura", 1.5)
	_assert_true(float(biome_inst.get("hype_flash_timer")) >= 1.49, "AmbientBiomeCanvas triggers Golden-Rainbow hype aura")
	biome_inst.queue_free()

	# 5. Active Captain Organ Supermove (⚡ JURUS!) across ALL 8 GAMES + Golden Capsule Coin Banking + Zero HUD Overflow
	var tmp_save := "user://test_v40_ultimates_coins.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.set_setting("welcome_seen", true)
	_save_mgr.set_setting("intro_cinematic_seen_v36", true)
	_save_mgr.set_setting("show_stage_facts", false)
	_save_mgr.set_captain_organ("heart")
	_save_mgr.save_to_disk()

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)

	# 5a. Game 1: Nadi Chain Captain Ultimate + HUD layout bounds
	main_inst.call("start_level", 12)
	var btn_chain_ult: Button = main_inst.get("_btn_chain_captain_ult")
	_assert_true(btn_chain_ult != null and btn_chain_ult.disabled, "Nadi Chain Captain Ultimate button starts disabled at 0% charge")
	var prog_ref: Dictionary = main_inst.get("progress")
	prog_ref["captain_charge"] = 1.0
	main_inst.call("_refresh_hud")
	_assert_true(not btn_chain_ult.disabled, "Nadi Chain Captain Ultimate button enables at 100% charge")
	var pre_chain_coins := int(_save_mgr.get_wellness_coins())
	var pre_chain_sc := int(prog_ref.get("score", 0))
	var chain_ult_res: Dictionary = main_inst.call("cast_active_captain_ultimate")
	_assert_true(bool(chain_ult_res.get("cast", false)), "Nadi Chain Captain Ultimate casts deterministically")
	_assert_true(float(prog_ref.get("captain_charge", 1.0)) < 0.01, "Nadi Chain Captain Ultimate resets charge to 0.0")
	_assert_true(int(prog_ref.get("score", 0)) > pre_chain_sc, "Nadi Chain Captain Ultimate awards score")
	_assert_eq(int(_save_mgr.get_wellness_coins()), pre_chain_coins + 16, "Nadi Chain Captain Ultimate banks +16 Wellness Coins")

	for vp_sz in [Vector2(1080, 2400), Vector2(1080, 1920)]:
		main_inst.size = vp_sz
		main_inst.call("_update_safe_area")
		var hud_p: Control = main_inst.get("_hud_panel")
		var bot_p: Control = main_inst.get("_bottom_panel")
		_assert_true(hud_p.get_combined_minimum_size().x <= 1040.0, "Nadi Chain top HUD has zero horizontal overflow at " + str(vp_sz))
		_assert_true(bot_p.get_combined_minimum_size().x <= 1040.0, "Nadi Chain bottom dock + Captain Ultimate has zero horizontal overflow at " + str(vp_sz))
	main_inst.size = Vector2(1080, 2400)
	main_inst.call("_update_safe_area")

	# 5b. Games 2–8: All 7 Arcade Modes Captain Ultimate + Arcade HUD layout bounds
	for mkey in ["block", "swap", "shooter", "fit", "merge", "sort", "memory"]:
		var gnode: Control = main_inst.call("start_arcade_mode", mkey, 40010)
		_assert_true(gnode != null, "v4.0.0 launches Arcade mode: " + mkey)
		if mkey == "memory":
			gnode.call("finish_opening_peek")
		elif mkey == "merge":
			gnode.call("spawn_ball_direct", "organ", 1, Vector2(460, 1080))
			gnode.call("spawn_ball_direct", "toxin", 0, Vector2(540, 1080), "overload")
		elif mkey == "fit":
			gnode.call("set_organ_cell", Vector2i(2, 2), "heart")
			gnode.call("set_toxin_cell", Vector2i(3, 3), "overload")
		elif mkey == "block":
			gnode.call("set_organ_cell", Vector2i(1, 11), "heart")
			gnode.call("set_toxin_cell", Vector2i(2, 11), "overload")

		var arc_hud: Control = main_inst.get("_arcade_hud_panel")
		_assert_true(arc_hud.get_combined_minimum_size().x <= 1040.0, "Arcade HUD + Captain Ultimate has zero horizontal overflow for " + mkey)

		var btn_arc_ult: Button = main_inst.get("_btn_arc_captain_ult")
		_assert_true(btn_arc_ult != null and btn_arc_ult.disabled, "Arcade Captain Ultimate button starts disabled at 0% for " + mkey)

		gnode.set("captain_charge", 1.0)
		main_inst.call("_refresh_captain_ult_widgets")
		_assert_true(bool(gnode.call("can_cast_captain_ultimate")), "can_cast_captain_ultimate() is true at 100% for " + mkey)
		_assert_true(not btn_arc_ult.disabled, "Arcade Captain Ultimate button enables at 100% for " + mkey)

		var sc_before := int(gnode.get("score"))
		var coins_before := int(_save_mgr.get_wellness_coins())
		var arc_ult_res: Dictionary = main_inst.call("cast_active_captain_ultimate")
		_assert_true(bool(arc_ult_res.get("cast", false)), "Captain Ultimate casts cleanly in mode: " + mkey)
		_assert_true(float(gnode.get("captain_charge")) < 0.01, "Captain Ultimate resets captain_charge to 0 in mode: " + mkey)
		_assert_true(int(gnode.get("score")) > sc_before, "Captain Ultimate increases score in mode: " + mkey)
		_assert_true(int(_save_mgr.get_wellness_coins()) >= coins_before, "Wellness Coins preserved/increased after Ultimate in mode: " + mkey)
		if mkey == "shooter":
			_assert_true(bool(gnode.get("supernova_shot_armed")), "Nadi Shooter Captain Ultimate arms Golden Supernova Cannonball")
		_assert_true(not bool(gnode.get("is_game_over")), "Game remains alive & playable after Captain Ultimate in mode: " + mkey)

	# 5c. Golden Vitality Capsule Pair in Nadi Memory Wave 2 -> bonus_coins_spawned -> SaveManager banking & SHA-256 roundtrip
	var mem_g: Control = main_inst.call("start_arcade_mode", "memory", 40099)
	mem_g.call("_start_boss_wave", 2)
	mem_g.call("finish_opening_peek")
	var cap_indices: Array[int] = []
	var deck_cards: Array = mem_g.get("cards")
	for idx_c in range(deck_cards.size()):
		if str((deck_cards[idx_c] as Dictionary).get("kind", "")) == "capsule":
			cap_indices.append(idx_c)
	_assert_eq(cap_indices.size(), 2, "Nadi Memory Wave 2 deals 1 Golden Vitality Capsule pair (2 cards)")
	var coins_pre_cap := int(_save_mgr.get_wellness_coins())
	var hp_pre_cap := 65
	mem_g.set("pulse_hp", hp_pre_cap)
	mem_g.call("flip_card", cap_indices[0])
	var cap_match_res: Dictionary = mem_g.call("flip_card", cap_indices[1])
	_assert_true(bool(cap_match_res.get("matched", false)), "Golden Vitality Capsule pair matches cleanly in Nadi Memory")
	_assert_eq(int(_save_mgr.get_wellness_coins()), coins_pre_cap + 18, "Matching Golden Vitality Capsule banks +18 Wellness Coins into SaveManager")
	_assert_eq(int(mem_g.get("pulse_hp")), mini(100, hp_pre_cap + 10), "Matching Golden Vitality Capsule heals +10 Pulse HP (v4.2)")

	_save_mgr.save_to_disk()
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "SaveManager SHA-256 checksum roundtrip passes after v4.0.0 coin bursts")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.load_save()


func _test_v41_studio_multigenre_music_foley_sfx_and_jukebox() -> void:
	# 1. Studio assets: 8 OGG tracks + 31 WAV SFX load as non-null streams
	var music_names: Array = _audio_mgr.get_registered_music_names()
	_assert_eq(music_names.size(), 8, "v4.1 registers 8 studio music tracks")
	for mk in music_names:
		var st: AudioStream = load(_audio_mgr.MUSIC_TRACKS[mk])
		_assert_true(st is AudioStreamOggVorbis, "Music track loads as AudioStreamOggVorbis: " + str(mk))
		if st != null:
			var min_len := 5.0 if str(mk) == "victory" else 45.0
			_assert_true(st.get_length() >= min_len, "Music track %s has rich duration (%.1fs)" % [mk, st.get_length()])
	var sfx_names: Array = _audio_mgr.get_registered_sfx_names()
	_assert_eq(sfx_names.size(), 31, "v4.1 registers 31 studio SFX")
	for foley in ["card_flip", "card_match", "glass_pour", "tube_purify", "bubble_shoot", "bubble_pop", "gem_swap", "gem_shatter", "jelly_bounce", "merge_evolve"]:
		_assert_true(_audio_mgr.has_sfx_stream(foley) and _audio_mgr.get_sfx_stream(foley) is AudioStreamWAV, "Foley SFX loaded: " + foley)

	# 2. Context-aware auto mapping
	var tmp_save := "user://test_v41_jukebox.json"
	var tmp_bak := tmp_save + ".bak"
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.save_to_disk()
	_assert_eq(_audio_mgr.get_jukebox_mode(), "auto", "Jukebox defaults to Auto")
	var expect := [
		["menu", 1, false, "menu"], ["levels", 1, false, "menu"],
		["swap", 1, false, "funky"], ["block", 1, false, "funky"], ["shooter", 1, false, "funky"],
		["sort", 1, false, "lofi"], ["merge", 1, false, "lofi"],
		["memory", 1, false, "zen"], ["endless", 2, false, "zen"],
		["daily", 1, false, "orchestra"], ["campaign", 1, false, "gameplay"],
		["campaign", 4, false, "lofi"], ["campaign", 6, false, "zen"],
		["campaign", 8, false, "funky"], ["campaign", 10, false, "orchestra"],
		["campaign", 3, true, "boss"], ["swap", 5, true, "boss"]
	]
	for e in expect:
		var got: String = _audio_mgr.play_context_music(str(e[0]), int(e[1]), bool(e[2]))
		_assert_eq(got, str(e[3]), "Auto context %s ch%d boss=%s -> %s" % [e[0], e[1], str(e[2]), e[3]])
		_assert_eq(_audio_mgr.get_current_track(), str(e[3]), "Current track follows context: " + str(e[3]))

	# 3. Jukebox quick cycle: auto -> shuffle -> locked x7 -> mute -> auto
	var seen_modes: Array[String] = []
	var locked_tracks: Array[String] = []
	for i in range(10):
		var info: Dictionary = _audio_mgr.cycle_jukebox_quick()
		seen_modes.append(str(info.get("mode", "")))
		if str(info.get("mode", "")) == "locked":
			locked_tracks.append(_audio_mgr.get_jukebox_locked_track())
		_assert_true(str(info.get("toast_text", "")) != "", "Jukebox toast text is localized at step %d" % i)
	_assert_eq(seen_modes[0], "shuffle", "Quick cycle step 1 -> Shuffle")
	_assert_eq(locked_tracks.size(), 7, "Quick cycle auditions all 7 looping genres")
	_assert_eq(seen_modes[8], "mute", "Quick cycle reaches Music Off")
	_assert_eq(seen_modes[9], "auto", "Quick cycle returns to Auto")

	_audio_mgr.set_jukebox_mode("locked", "zen")
	_assert_eq(_audio_mgr.play_context_music("swap", 1, false), "zen", "Locked Jukebox overrides game context")
	var nxt: String = _audio_mgr.step_jukebox_track(1)
	_assert_eq(nxt, "orchestra", "step_jukebox_track(+1) advances zen -> orchestra")
	_save_mgr.save_to_disk()
	_save_mgr.load_save()
	_assert_true(not _save_mgr.last_load_recovered_from_corruption, "Jukebox settings pass SHA-256 checksum roundtrip")
	_assert_eq(str(_save_mgr.get_setting("jukebox_mode", "")), "locked", "jukebox_mode persists across reload")
	_assert_eq(str(_save_mgr.get_setting("jukebox_track", "")), "orchestra", "jukebox_track persists across reload")
	_audio_mgr.set_jukebox_mode("mute")
	_assert_eq(_audio_mgr.play_context_music("menu"), "", "Mute mode silences BGM")
	_assert_true(_audio_mgr.is_music_effectively_muted(), "Mute mode reports music effectively muted")
	_audio_mgr.set_jukebox_mode("shuffle")
	var shuf_t: String = _audio_mgr.play_context_music("campaign", 1, false)
	_assert_true(shuf_t in _audio_mgr.LOOPING_TRACK_ORDER, "Shuffle picks a looping genre")
	_audio_mgr.set_jukebox_mode("auto")

	# 4. Sidechain ducking + humanization (combo scale stays exact)
	_audio_mgr.trigger_music_duck(-5.5, 0.5)
	_audio_mgr.call("_process", 0.1)
	_assert_true(_audio_mgr.get_current_duck_db() < -1.0, "Sidechain duck dips music volume")
	_audio_mgr.call("_process", 2.0)
	_audio_mgr.call("_process", 2.0)
	_assert_true(_audio_mgr.get_current_duck_db() > -0.5, "Sidechain duck recovers smoothly")
	var pitches := {}
	for i in range(8):
		_audio_mgr.play_sfx("bubble_pop", 1.0)
		pitches[snappedf(_audio_mgr.get_last_humanized_pitch(), 0.0001)] = true
		_assert_true(absf(_audio_mgr.get_last_humanized_pitch() - 1.0) <= 0.045, "Humanized pitch jitter stays subtle")
	_assert_true(pitches.size() >= 4, "Repeated pops get varied micro-pitch (anti-robotic)")
	_assert_true(absf(float(_audio_mgr.play_combo_scale_sfx(8, false)) - 2.0) < 0.001, "Combo scale pitch remains exact")

	# 5. Foley SFX wired into arcade games + HUD Jukebox buttons fit
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)

	var mem_g: Control = main_inst.call("start_arcade_mode", "memory", 41001)
	mem_g.call("finish_opening_peek")
	mem_g.call("set_card_for_test", 0, "organ", "heart")
	mem_g.call("set_card_for_test", 1, "organ", "heart")
	_audio_mgr.clear_sfx_history()
	mem_g.call("flip_card", 0)
	mem_g.call("flip_card", 1)
	var hist: Array[String] = _audio_mgr.get_sfx_history()
	_assert_true("card_flip" in hist and "card_match" in hist, "Nadi Memori plays card_flip + card_match Foley")

	var sort_g: Control = main_inst.call("start_arcade_mode", "sort", 41002)
	sort_g.set("tubes", [
		["heart", "heart", "heart"],
		["brain", "brain", "brain", "heart"],
		["brain"],
		["lungs", "lungs", "lungs", "kidneys"],
		["kidneys", "kidneys", "kidneys", "lungs"],
		[],
		[]
	])
	sort_g.set("goal_pure_tubes", 4)
	sort_g.set("sealed_tube_idx", -1)
	_audio_mgr.clear_sfx_history()
	sort_g.call("pour_tube", 1, 0)
	hist = _audio_mgr.get_sfx_history()
	_assert_true("glass_pour" in hist, "Nadi Sort plays glass_pour Foley")
	_assert_true("tube_purify" in hist, "Nadi Sort plays tube_purify on pure tube")

	var shoot_g: Control = main_inst.call("start_arcade_mode", "shooter", 41003)
	shoot_g.call("clear_grid")
	shoot_g.call("set_bubble", Vector2i(3, 0), "heart")
	shoot_g.call("set_bubble", Vector2i(4, 0), "heart")
	shoot_g.call("set_bubble", Vector2i(5, 0), "brain")
	_audio_mgr.clear_sfx_history()
	shoot_g.call("resolve_shot_at_cell", Vector2i(2, 0), "heart", 0)
	_assert_true("bubble_pop" in _audio_mgr.get_sfx_history(), "Nadi Shooter plays bubble_pop Foley on cluster pop")

	# Indonesian strings are the longest -> worst-case HUD width check (one language switch keeps the suite fast)
	_loc_mgr.set_language("id", false)
	for mkey in ["block", "swap", "shooter", "fit", "merge", "sort", "memory"]:
		main_inst.call("start_arcade_mode", mkey, 41010)
		main_inst.call("_refresh_texts")
		var btn_jb: Button = main_inst.get("_btn_arc_jukebox")
		_assert_true(btn_jb != null and btn_jb.is_visible_in_tree(), "Arcade HUD shows 🎵 Jukebox button in " + mkey)
		var arc_hud: Control = main_inst.get("_arcade_hud_panel")
		_assert_true(arc_hud.get_combined_minimum_size().x <= 1040.0, "Arcade HUD + Jukebox no overflow (%s, id)" % mkey)
	main_inst.call("start_level", 3)
	var btn_cj: Button = main_inst.get("_btn_game_jukebox")
	_assert_true(btn_cj != null and btn_cj.is_visible_in_tree(), "Nadi Chain HUD shows 🎵 Jukebox button")
	for vp_sz in [Vector2(1080, 2400), Vector2(1080, 1920)]:
		main_inst.size = vp_sz
		main_inst.call("_update_safe_area")
		main_inst.call("_refresh_texts")
		var hud_p: Control = main_inst.get("_hud_panel")
		_assert_true(hud_p.get_combined_minimum_size().x <= 1040.0, "Nadi Chain HUD + Jukebox no overflow at %s (id)" % str(vp_sz))
	main_inst.call("_on_hud_jukebox_pressed")
	var toast: PanelContainer = main_inst.get("_jukebox_toast_panel")
	_assert_true(toast != null and toast.visible and toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HUD Jukebox tap shows non-blocking toast")
	_assert_eq(_audio_mgr.get_jukebox_mode(), "shuffle", "HUD Jukebox tap cycles Auto -> Shuffle")
	var lbl_now: Label = main_inst.get("_lbl_set_jukebox_now")
	_assert_true(lbl_now != null and lbl_now.text != "", "Settings Jukebox card shows Now Playing")
	_assert_true(lbl_now != null and not ("{" in lbl_now.text), "Now Playing label has no unfilled {placeholders}")
	_assert_true(not ("{" in str(_audio_mgr.get_jukebox_display_info().get("toast_text", "{"))), "Jukebox toast has no unfilled {placeholders}")
	_loc_mgr.set_language("en", false)
	_audio_mgr.set_jukebox_mode("auto")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.load_save()


func _test_v42_difficulty_curve() -> void:
	var tmp_save := "user://test_v42_difficulty.json"
	for p in [tmp_save, tmp_save + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.set_test_save_path(tmp_save)
	_save_mgr.data = _save_mgr.create_default_data()
	_save_mgr.set_setting("difficulty", "medium")
	_save_mgr.save_to_disk()

	# 1. Global: difficulty no longer cancels itself out (effort = target_scale / score_mult)
	var pe := OrganPerks.compute_active_perks({}, "heart", "easy")
	var pm := OrganPerks.compute_active_perks({}, "heart", "medium")
	var ph := OrganPerks.compute_active_perks({}, "heart", "hard")
	var eff_e := OrganPerks.get_target_scale(pe) / float(pe["global_score_mult"])
	var eff_m := OrganPerks.get_target_scale(pm) / float(pm["global_score_mult"])
	var eff_h := OrganPerks.get_target_scale(ph) / float(ph["global_score_mult"])
	_assert_true(eff_e < eff_m and eff_m < eff_h, "v4.2 required effort strictly rises Easy < Medium < Hard")
	_assert_true(eff_h / eff_m >= 1.30, "v4.2 Hard needs >= 30% more effort than Medium (was ~2%)")
	var maxed := {}
	for org in OrganPerks.ORGANS:
		maxed[org] = 5
	var pmax := OrganPerks.compute_active_perks(maxed, "heart", "medium")
	_assert_true(absf(OrganPerks.get_target_scale(pmax) / float(pmax["global_score_mult"]) - 1.0) < 0.001, "v4.2 organ upgrades no longer shrink level effort (targets scale with score multiplier)")

	var main_packed: PackedScene = load("res://scenes/main.tscn")
	var main_inst: Control = main_packed.instantiate()
	main_inst.set("_skip_splash", true)
	main_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_inst.size = Vector2(1080, 2400)
	root.add_child(main_inst)

	# 2. Sort: real fail state + limited helpers
	var sg: Control = main_inst.call("start_arcade_mode", "sort", 42001)
	_assert_eq(int(sg.get("moves_limit")), int(sg.call("compute_moves_limit", int(sg.get("goal_pure_tubes")), 1)), "v4.2 Sort wave 1 has a move budget")
	_assert_eq(int(sg.call("get_undos_left")), 3, "v4.2 Sort Medium allows 3 undos per wave")
	_assert_eq(int(sg.call("get_free_hints_left")), 1, "v4.2 Sort gives 1 free hint per wave")
	var mv0 := int(sg.get("moves_count"))
	sg.call("trigger_hint")
	_assert_eq(int(sg.get("moves_count")), mv0, "v4.2 Sort first hint is free")
	_assert_eq(int(sg.call("get_hint_cost")), 2, "v4.2 Sort later hints cost 2 moves")
	sg.set("tubes", [["heart", "brain"], ["brain"], ["lungs", "lungs"], ["kidneys"], [], []])
	sg.set("sealed_tube_idx", -1)
	sg.set("goal_pure_tubes", 4)
	sg.set("moves_count", int(sg.get("moves_limit")) - 1)
	sg.call("pour_tube", 0, 1)
	_assert_true(bool(sg.get("is_game_over")), "v4.2 Sort ends the run when the move budget runs out")

	# 3. Memory: harsher misses, shorter peek, scarcer heals, 5x6 late grid
	var mg: Control = main_inst.call("start_arcade_mode", "memory", 42002)
	_assert_eq(int(mg.call("get_mismatch_hp_cost", 1)), 8, "v4.2 Memory miss costs 8 HP at wave 1")
	_assert_eq(int(mg.call("get_mismatch_hp_cost", 7)), 14, "v4.2 Memory miss costs 14 HP at wave 7")
	_assert_true(absf(float(mg.call("get_opening_peek_sec", 10)) - 1.0) < 0.01, "v4.2 Memory opening peek shrinks to 1.0s by wave 10")
	mg.call("_start_boss_wave", 2)
	var has_heal := false
	for cd in (mg.get("cards") as Array):
		if str((cd as Dictionary).get("kind", "")) == "heal":
			has_heal = true
	_assert_true(not has_heal, "v4.2 Memory even waves deal no free heal pair")
	mg.call("_start_boss_wave", 10)
	_assert_eq((mg.get("cards") as Array).size(), 30, "v4.2 Memory wave 10 deals a 5x6 grid (15 pairs)")

	# 4. Swap: fewer moves later, no free auto-hint late, tougher targets
	var swg: Control = main_inst.call("start_arcade_mode", "swap", 42003)
	_assert_eq(int(swg.call("_stage_moves_for_wave", 1)), 21, "v4.2 Swap wave 1 keeps 21 moves")
	_assert_eq(int(swg.call("_stage_moves_for_wave", 10)), 15, "v4.2 Swap wave 10 drops to 15 moves")
	_assert_eq(int(swg.call("get_free_invalid_swaps_left")), -1, "v4.2 Swap misses are free on wave 1")
	swg.set("wave", 4)
	_assert_true(not bool(swg.call("is_auto_hint_enabled")), "v4.2 Swap auto-hint is off from wave 4")
	_assert_true(int(swg.call("_stage_delta_for_wave", 5)) > 3500, "v4.2 Swap wave 5 target grows above 3500")

	# 5. Fit: score alone can no longer finish a wave; line goal keeps growing
	var fg: Control = main_inst.call("start_arcade_mode", "fit", 42004)
	_assert_eq(int(fg.call("_stage_lines_goal", 10)), 12, "v4.2 Fit line goal reaches 12 (was capped at 8)")
	fg.call("clear_grid")
	fg.set("score", 999999)
	fg.call("set_custom_tray_piece", 0, [Vector2i(0, 0)], "heart")
	fg.call("place_tray_piece", 0, Vector2i(0, 0))
	_assert_eq(int(fg.get("wave")), 1, "v4.2 Fit wave is NOT completed by score alone (lines required)")

	# 6. Shooter: ceiling keeps dropping and can end the run
	var shg: Control = main_inst.call("start_arcade_mode", "shooter", 42005)
	_assert_true(int(shg.call("_stage_init_rows", 14)) <= 8, "v4.2 Shooter start rows cap at 8")
	shg.call("clear_grid")
	for r in range(10):
		shg.call("set_bubble", Vector2i(0, r), "brain")
	shg.set("shots_until_push", 1)
	shg.call("resolve_shot_at_cell", Vector2i(6, 0), "heart", 0)
	_assert_true(bool(shg.get("is_game_over")), "v4.2 Shooter ceiling push into the danger row ends the run")

	# 7. Merge / Block late-game pressure
	var mrg: Control = main_inst.call("start_arcade_mode", "merge", 42006)
	mrg.set("level", 5)
	_assert_true(absf(float(mrg.call("get_overflow_grace_sec")) - 1.6) < 0.01, "v4.2 Merge overflow grace shrinks to 1.6s from level 5")
	var blg: Control = main_inst.call("start_arcade_mode", "block", 42007)
	_assert_eq(int(blg.call("get_toxin_cap", 6)), 8, "v4.2 Block allows 8 toxins from level 6")
	_assert_true(int(blg.call("_compute_level_delta", 5)) > 3000, "v4.2 Block level 5 target grows above 3000")

	# 8. Nadi Chain: star thresholds follow difficulty scaling; Hard collects more on the big board
	var lm := LevelManager.new()
	var raw_lv: Dictionary = lm.get_level(1) if lm.has_method("get_level") else {}
	if not raw_lv.is_empty():
		BoardState.set_difficulty_grid("medium")
		var med_lv: Dictionary = main_inst.call("_scale_level_for_difficulty", raw_lv)
		_assert_true(int((med_lv["star_thresholds"] as Array)[0]) < int((raw_lv["star_thresholds"] as Array)[0]), "v4.2 Chain Medium star thresholds scale with difficulty")
		BoardState.set_difficulty_grid("hard")
		var hard_lv: Dictionary = main_inst.call("_scale_level_for_difficulty", raw_lv)
		var raw_col: Dictionary = (raw_lv.get("objectives", {}) as Dictionary).get("collect", {})
		var hard_col: Dictionary = (hard_lv.get("objectives", {}) as Dictionary).get("collect", {})
		if not raw_col.is_empty():
			var k0 = raw_col.keys()[0]
			_assert_true(int(hard_col[k0]) > int(raw_col[k0]), "v4.2 Chain Hard collect targets grow x1.25 on the 7x12 board")
		BoardState.set_difficulty_grid("medium")
	_assert_eq(int((_game_mgr.config.get("balance", {}) as Dictionary).get("remaining_move_bonus", 0)), 50, "v4.2 Chain leftover-move bonus trimmed to 50")

	main_inst.queue_free()
	_save_mgr.clear_test_save_path()
	for p in [tmp_save, tmp_save + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_save_mgr.load_save()
