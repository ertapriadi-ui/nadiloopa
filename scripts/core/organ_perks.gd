class_name OrganPerks
extends RefCounted
## Centralizes Organ Lab 2.0 passive superpowers, Captain Organ 1.5x synergy,
## and global Easy/Medium/Hard difficulty multipliers across all 8 game modes.

const ORGANS: Array[String] = ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"]


static func get_difficulty_coin_multiplier(diff: String) -> float:
	match diff:
		"easy":
			return 1.00
		"medium":
			return 1.15
		"hard":
			return 1.35
	return 1.15


static func get_difficulty_score_multiplier(diff: String) -> float:
	match diff:
		"easy":
			return 1.00
		"medium":
			return 1.10
		"hard":
			return 1.25
	return 1.10


## v4.2.0: required-effort multiplier per difficulty for level/wave score targets
static func get_difficulty_effort_multiplier(diff: String) -> float:
	match diff:
		"easy":
			return 0.80
		"medium":
			return 1.00
		"hard":
			return 1.35
	return 1.00


## v4.2.0: final score-target scale = effort × the player's score multiplier (difficulty + organ upgrades).
## Multiplying targets by the same factor that inflates scores means difficulty can no longer
## cancel itself out, and upgrades reward coins/records instead of skipping levels.
static func get_target_scale(perks: Dictionary) -> float:
	var diff := str(perks.get("difficulty", "medium"))
	var score_mult := float(perks.get("global_score_mult", get_difficulty_score_multiplier(diff)))
	return get_difficulty_effort_multiplier(diff) * score_mult

static func get_effective_tier(organ_key: String, upgrades: Dictionary, captain_organ: String) -> float:
	var lv := clampi(int(upgrades.get(organ_key, 1)), 1, 5)
	var steps := float(lv - 1)
	if organ_key != "" and organ_key == captain_organ:
		return 0.75 + steps * 1.5
	return steps


static func compute_active_perks(upgrades: Dictionary, captain_organ: String = "", diff: String = "medium") -> Dictionary:
	var eff_heart := get_effective_tier("heart", upgrades, captain_organ)
	var eff_brain := get_effective_tier("brain", upgrades, captain_organ)
	var eff_lungs := get_effective_tier("lungs", upgrades, captain_organ)
	var eff_kidneys := get_effective_tier("kidneys", upgrades, captain_organ)
	var eff_stomach := get_effective_tier("stomach", upgrades, captain_organ)
	var eff_liver := get_effective_tier("liver", upgrades, captain_organ)
	var eff_muscle := get_effective_tier("muscle", upgrades, captain_organ)

	var sum_lv := 0.0
	for org in ORGANS:
		sum_lv += float(clampi(int(upgrades.get(org, 1)), 1, 5) - 1) * 0.08
	var base_org_mult := 1.0 + (sum_lv / float(ORGANS.size())) + (0.05 if captain_organ in ORGANS else 0.0)

	return {
		"captain_organ": captain_organ if captain_organ in ORGANS else "heart",
		"difficulty": diff if diff in ["easy", "medium", "hard"] else "medium",
		"diff_coin_mult": get_difficulty_coin_multiplier(diff),
		"diff_score_mult": get_difficulty_score_multiplier(diff),
		"global_score_mult": base_org_mult * get_difficulty_score_multiplier(diff),
		"heart_pulse_heal": int(round(eff_heart * 1.5)),
		"heart_memory_hp_heal": int(round(eff_heart * 2.0)),
		"brain_peek_bonus_sec": eff_brain * 0.24,
		"brain_hint_delay_sec": maxf(2.4, 5.0 - eff_brain * 0.35),
		"lungs_fever_bonus_sec": eff_lungs * 0.45,
		"lungs_fever_gain_mult": 1.0 + eff_lungs * 0.06,
		"kidneys_detox_chance": clampf(eff_kidneys * 0.08, 0.0, 0.54),
		"stomach_care_energy_bonus": int(round(eff_stomach * 2.5)),
		"stomach_care_score_bonus": int(round(eff_stomach * 25.0)),
		"liver_bloom_energy_bonus": int(round(eff_liver * 3.0)),
		"liver_bloom_score_bonus": int(round(eff_liver * 30.0)),
		"liver_bloom_fever_bonus": eff_liver * 0.04,
		"muscle_boss_dmg_mult": 1.0 + eff_muscle * 0.07,
		"muscle_toxin_score_bonus": int(round(eff_muscle * 22.0))
	}


static func from_save_manager(sm: Node) -> Dictionary:
	if sm == null:
		return compute_active_perks({}, "heart", "medium")
	var ups: Dictionary = {}
	if "data" in sm and typeof(sm.get("data")) == TYPE_DICTIONARY:
		var d: Dictionary = sm.get("data")
		if typeof(d.get("organ_upgrades", null)) == TYPE_DICTIONARY:
			ups = d["organ_upgrades"]
	var cap := str(sm.call("get_captain_organ")) if sm.has_method("get_captain_organ") else "heart"
	var diff := str(sm.call("get_setting", "difficulty", "medium")) if sm.has_method("get_setting") else "medium"
	return compute_active_perks(ups, cap, diff)


static func get_perk_summary_key(organ_key: String) -> String:
	match organ_key:
		"heart":
			return "LAB_PERK_HEART"
		"brain":
			return "LAB_PERK_BRAIN"
		"lungs":
			return "LAB_PERK_LUNGS"
		"kidneys":
			return "LAB_PERK_KIDNEYS"
		"stomach":
			return "LAB_PERK_STOMACH"
		"liver":
			return "LAB_PERK_LIVER"
		"muscle":
			return "LAB_PERK_MUSCLE"
	return "LAB_PERK_HEART"


static func get_organ_accent_color(organ_key: String) -> Color:
	match organ_key:
		"heart":
			return Color(1.0, 0.26, 0.42)
		"brain":
			return Color(0.76, 0.46, 1.0)
		"lungs":
			return Color(0.24, 0.88, 1.0)
		"kidneys":
			return Color(1.0, 0.68, 0.24)
		"stomach":
			return Color(1.0, 0.52, 0.22)
		"liver":
			return Color(1.0, 0.86, 0.20)
		"muscle":
			return Color(0.98, 0.24, 0.62)
	return Color(1.0, 0.84, 0.28)


static func get_captain_ultimate_spec(organ_key: String, mode_key: String) -> Dictionary:
	var clean_org := organ_key if organ_key in ORGANS else "heart"
	var m := mode_key.to_upper()
	var desc_key := "CAPTAIN_ULT_DESC_" + m
	if not m in ["CHAIN", "BLOCK", "SWAP", "SHOOTER", "FIT", "MERGE", "SORT", "MEMORY"]:
		desc_key = "CAPTAIN_ULT_DESC_CHAIN"
	return {
		"organ": clean_org,
		"mode": mode_key,
		"title_key": "CAPTAIN_CUTIN_TITLE",
		"desc_key": desc_key,
		"accent": get_organ_accent_color(clean_org)
	}

