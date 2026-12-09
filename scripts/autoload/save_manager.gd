extends Node
## Versioned local save persistence (100 levels, Endless, Daily Streak, Achievements, backup & corrupt recovery).

signal progress_changed
signal settings_changed

const SCHEMA_VERSION: int = 2
const MAX_LEVELS: int = 100
const SAVE_PATH: String = "user://nadiloopa_save_v1.json"
const BACKUP_PATH: String = "user://nadiloopa_save_v1.bak.json"
const ARCADE_MODES := ["block", "swap", "shooter", "fit", "merge", "sort", "memory"]
const ALL_GAME_MODES := ["chain", "block", "swap", "shooter", "fit", "merge", "sort", "memory"]
const ARCADE_MEDAL_TARGETS := {
	"block": [1500, 4000, 8000],
	"swap": [1800, 4500, 9000],
	"shooter": [1600, 4200, 8500],
	"fit": [1400, 3800, 7600],
	"merge": [1600, 4200, 8400],
	"sort": [1200, 3200, 6500],
	"memory": [1400, 3600, 7200]
}
const ARCADE_MEDAL_COIN_REWARDS := [60, 120, 220]

var data: Dictionary = {}
var last_load_recovered_from_corruption: bool = false
var _save_path_override: String = ""


func _ready() -> void:
	load_save()


func get_save_path() -> String:
	return _save_path_override if _save_path_override != "" else SAVE_PATH


func get_backup_path() -> String:
	if _save_path_override != "":
		return _save_path_override + ".bak"
	return BACKUP_PATH


func set_test_save_path(path: String) -> void:
	_save_path_override = path


func clear_test_save_path() -> void:
	_save_path_override = ""


func _detect_initial_language() -> String:
	if DisplayServer.get_name() == "headless":
		return "en"
	var sys_lang := OS.get_locale_language().to_lower()
	return "id" if (sys_lang == "id" or sys_lang == "in") else "en"


func create_default_data() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"checksum": "",
		"unlocked_level": 1,
		"level_stars": {},
		"level_best_scores": {},
		"best_endless_wave": 0,
		"best_endless_score": 0,
		"daily_streak": 0,
		"last_daily_date": "",
		"sanctuary_charms": 2,
		"wellness_coins": 150,
		"captain_organ": "heart",
		"organ_upgrades": {
			"heart": 1,
			"brain": 1,
			"lungs": 1,
			"kidneys": 1,
			"stomach": 1,
			"liver": 1,
			"muscle": 1
		},
		"unlocked_facts": [],
		"fact_deck": {
			"order": [],
			"cursor": 0
		},
		"star_chests_claimed": 0,
		"daily_quests": {
			"date": "",
			"chains": 0,
			"loops": 0,
			"healthy": 0,
			"claimed": [false, false, false]
		},
		"daily_circuit": {
			"date": "",
			"modes": [],
			"claimed": false
		},
		"achievements": {},
		"arcade_best_scores": {
			"block": 0,
			"swap": 0,
			"shooter": 0,
			"fit": 0,
			"merge": 0,
			"sort": 0,
			"memory": 0
		},
		"arcade_medals": {
			"block": 0,
			"swap": 0,
			"shooter": 0,
			"fit": 0,
			"merge": 0,
			"sort": 0,
			"memory": 0
		},
		"arcade_best_levels": {
			"block": 1,
			"swap": 1,
			"shooter": 1,
			"fit": 1,
			"merge": 1,
			"sort": 1,
			"memory": 1
		},
		"stats": {
			"total_chains": 0,
			"total_loops": 0,
			"total_abilities_used": 0,
			"total_overloads_cleared": 0
		},
		"settings": {
			"language": _detect_initial_language(),
			"difficulty": "medium",
			"music_volume": 0.78,
			"sfx_volume": 0.85,
			"music_muted": false,
			"sfx_muted": false,
			"reduce_motion": false,
			"screen_shake": true,
			"haptics": true,
			"board_theme": "garden",
			"welcome_seen": false,
			"large_text": true,
			"show_stage_facts": true,
			"jukebox_mode": "auto",
			"jukebox_track": "gameplay"
		}
	}


func _compute_checksum(payload: Dictionary) -> String:
	var s: Dictionary = payload.get("settings", {})
	var st_dict: Dictionary = payload.get("stats", {})
	var parts := PackedStringArray([
		"v=%d" % int(payload.get("schema_version", SCHEMA_VERSION)),
		"u=%d" % clampi(int(payload.get("unlocked_level", 1)), 1, MAX_LEVELS),
		"ew=%d" % maxi(0, int(payload.get("best_endless_wave", 0))),
		"es=%d" % maxi(0, int(payload.get("best_endless_score", 0))),
		"ds=%d" % maxi(0, int(payload.get("daily_streak", 0))),
		"dd=%s" % str(payload.get("last_daily_date", "")),
		"stc=%d:%d:%d:%d" % [
			int(st_dict.get("total_chains", 0)),
			int(st_dict.get("total_loops", 0)),
			int(st_dict.get("total_abilities_used", 0)),
			int(st_dict.get("total_overloads_cleared", 0))
		],
		"lang=%s" % str(s.get("language", "en")),
		"mv=%d" % roundi(float(s.get("music_volume", 0.78)) * 1000.0),
		"sv=%d" % roundi(float(s.get("sfx_volume", 0.85)) * 1000.0),
		"mm=%d" % (1 if bool(s.get("music_muted", false)) else 0),
		"sm=%d" % (1 if bool(s.get("sfx_muted", false)) else 0),
		"rm=%d" % (1 if bool(s.get("reduce_motion", false)) else 0),
		"ss=%d" % (1 if bool(s.get("screen_shake", true)) else 0),
	])
	if s.has("difficulty"):
		parts.append("diff=%s" % str(s.get("difficulty", "hard")))
	if s.has("haptics"):
		parts.append("hap=%d" % (1 if bool(s.get("haptics", true)) else 0))
	if s.has("board_theme"):
		parts.append("thm=%s" % str(s.get("board_theme", "garden")))
	if s.has("welcome_seen"):
		parts.append("ws=%d" % (1 if bool(s.get("welcome_seen", false)) else 0))
	if s.has("large_text"):
		parts.append("lt=%d" % (1 if bool(s.get("large_text", true)) else 0))
	if s.has("show_stage_facts"):
		parts.append("ssf=%d" % (1 if bool(s.get("show_stage_facts", true)) else 0))
	if s.has("jukebox_mode"):
		parts.append("jbm=%s" % str(s.get("jukebox_mode", "auto")))
	if s.has("jukebox_track"):
		parts.append("jbt=%s" % str(s.get("jukebox_track", "gameplay")))
	if payload.has("sanctuary_charms"):
		parts.append("sc=%d" % clampi(int(payload.get("sanctuary_charms", 2)), 0, 99))
	if payload.has("star_chests_claimed"):
		parts.append("scc=%d" % maxi(0, int(payload.get("star_chests_claimed", 0))))
	if payload.has("captain_organ"):
		parts.append("cap=%s" % str(payload.get("captain_organ", "heart")))
	if payload.has("daily_quests") and typeof(payload["daily_quests"]) == TYPE_DICTIONARY:
		var dq: Dictionary = payload["daily_quests"]
		var cl: Array = dq.get("claimed", [false, false, false])
		var cl_str := "%d%d%d" % [
			1 if (cl.size() > 0 and bool(cl[0])) else 0,
			1 if (cl.size() > 1 and bool(cl[1])) else 0,
			1 if (cl.size() > 2 and bool(cl[2])) else 0
		]
		parts.append("dq=%s:%d:%d:%d:%s" % [
			str(dq.get("date", "")),
			maxi(0, int(dq.get("chains", 0))),
			maxi(0, int(dq.get("loops", 0))),
			maxi(0, int(dq.get("healthy", 0))),
			cl_str
		])
	if payload.has("daily_circuit") and typeof(payload["daily_circuit"]) == TYPE_DICTIONARY:
		var dc: Dictionary = payload["daily_circuit"]
		var dm_arr: Variant = dc.get("modes", [])
		var dm_cnt := (dm_arr as Array).size() if typeof(dm_arr) == TYPE_ARRAY else 0
		parts.append("dc=%s:%d:%d" % [
			str(dc.get("date", "")),
			dm_cnt,
			1 if bool(dc.get("claimed", false)) else 0
		])
	var stars_in: Variant = payload.get("level_stars", {})
	var scores_in: Variant = payload.get("level_best_scores", {})
	for lid in range(1, MAX_LEVELS + 1):
		var k := str(lid)
		var st := int(stars_in.get(k, 0)) if typeof(stars_in) == TYPE_DICTIONARY else 0
		var sc := int(scores_in.get(k, 0)) if typeof(scores_in) == TYPE_DICTIONARY else 0
		if st > 0 or sc > 0:
			parts.append("L%d:%d:%d" % [lid, st, sc])
	var ach_in: Variant = payload.get("achievements", {})
	if typeof(ach_in) == TYPE_DICTIONARY:
		var ach_dict: Dictionary = ach_in
		var ak: Array = ach_dict.keys()
		ak.sort()
		for a_id in ak:
			if bool(ach_dict[a_id]):
				parts.append("A:%s" % str(a_id))
	if payload.has("arcade_best_scores") and typeof(payload["arcade_best_scores"]) == TYPE_DICTIONARY:
		var abs_d: Dictionary = payload["arcade_best_scores"]
		parts.append("arc=%d:%d:%d" % [
			maxi(0, int(abs_d.get("block", 0))),
			maxi(0, int(abs_d.get("swap", 0))),
			maxi(0, int(abs_d.get("shooter", 0)))
		])
		if abs_d.has("fit") or abs_d.has("merge") or abs_d.has("sort") or abs_d.has("memory"):
			parts.append("arc2=%d:%d:%d:%d" % [
				maxi(0, int(abs_d.get("fit", 0))),
				maxi(0, int(abs_d.get("merge", 0))),
				maxi(0, int(abs_d.get("sort", 0))),
				maxi(0, int(abs_d.get("memory", 0)))
			])
	if payload.has("arcade_medals") and typeof(payload["arcade_medals"]) == TYPE_DICTIONARY:
		var med_d: Dictionary = payload["arcade_medals"]
		parts.append("med=%d:%d:%d:%d:%d:%d:%d" % [
			clampi(int(med_d.get("block", 0)), 0, 3),
			clampi(int(med_d.get("swap", 0)), 0, 3),
			clampi(int(med_d.get("shooter", 0)), 0, 3),
			clampi(int(med_d.get("fit", 0)), 0, 3),
			clampi(int(med_d.get("merge", 0)), 0, 3),
			clampi(int(med_d.get("sort", 0)), 0, 3),
			clampi(int(med_d.get("memory", 0)), 0, 3)
		])
	if payload.has("arcade_best_levels") and typeof(payload["arcade_best_levels"]) == TYPE_DICTIONARY:
		var alv_d: Dictionary = payload["arcade_best_levels"]
		parts.append("alvl=%d:%d:%d:%d:%d:%d:%d" % [
			maxi(1, int(alv_d.get("block", 1))),
			maxi(1, int(alv_d.get("swap", 1))),
			maxi(1, int(alv_d.get("shooter", 1))),
			maxi(1, int(alv_d.get("fit", 1))),
			maxi(1, int(alv_d.get("merge", 1))),
			maxi(1, int(alv_d.get("sort", 1))),
			maxi(1, int(alv_d.get("memory", 1)))
		])
	return "|".join(parts).sha256_text()


func _validate_and_normalize(raw_dict: Variant) -> Dictionary:
	if typeof(raw_dict) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = raw_dict
	var sv := int(d.get("schema_version", -1))
	if sv != 1 and sv != SCHEMA_VERSION:
		return {}
	if not d.has("settings") or typeof(d["settings"]) != TYPE_DICTIONARY:
		return {}

	var expected_checksum: String = str(d.get("checksum", ""))
	if expected_checksum != "" and sv == SCHEMA_VERSION:
		if _compute_checksum(d) != expected_checksum:
			return {}

	var clean := create_default_data()
	clean["unlocked_level"] = clampi(int(d.get("unlocked_level", 1)), 1, MAX_LEVELS)

	var stars_in: Variant = d.get("level_stars", {})
	if typeof(stars_in) == TYPE_DICTIONARY:
		for k in stars_in.keys():
			var lid := int(k)
			if lid >= 1 and lid <= MAX_LEVELS:
				clean["level_stars"][str(lid)] = clampi(int(stars_in[k]), 0, 3)

	var scores_in: Variant = d.get("level_best_scores", {})
	if typeof(scores_in) == TYPE_DICTIONARY:
		for k in scores_in.keys():
			var lid := int(k)
			if lid >= 1 and lid <= MAX_LEVELS:
				clean["level_best_scores"][str(lid)] = maxi(0, int(scores_in[k]))

	clean["best_endless_wave"] = maxi(0, int(d.get("best_endless_wave", 0)))
	clean["best_endless_score"] = maxi(0, int(d.get("best_endless_score", 0)))
	clean["daily_streak"] = maxi(0, int(d.get("daily_streak", 0)))
	clean["last_daily_date"] = str(d.get("last_daily_date", ""))
	clean["sanctuary_charms"] = clampi(int(d.get("sanctuary_charms", 2)), 0, 99)
	clean["star_chests_claimed"] = maxi(0, int(d.get("star_chests_claimed", 0)))
	if d.has("wellness_coins"):
		clean["wellness_coins"] = maxi(0, int(d.get("wellness_coins", 150)))
	var cap_in := str(d.get("captain_organ", "heart"))
	clean["captain_organ"] = cap_in if cap_in in ["heart", "brain", "lungs", "kidneys", "stomach", "liver", "muscle"] else "heart"
	if d.has("organ_upgrades") and typeof(d["organ_upgrades"]) == TYPE_DICTIONARY:
		var ou_in: Dictionary = d["organ_upgrades"]
		for ok in clean["organ_upgrades"].keys():
			if ou_in.has(ok):
				clean["organ_upgrades"][ok] = clampi(int(ou_in[ok]), 1, 5)
	if d.has("unlocked_facts") and typeof(d["unlocked_facts"]) == TYPE_ARRAY:
		var uf_clean: Array = []
		var seen_uf := {}
		for fv in (d["unlocked_facts"] as Array):
			var fid := int(fv)
			if fid > 0 and not seen_uf.has(fid):
				seen_uf[fid] = true
				uf_clean.append(fid)
		uf_clean.sort()
		clean["unlocked_facts"] = uf_clean
	if d.has("fact_deck") and typeof(d["fact_deck"]) == TYPE_DICTIONARY:
		var fd_in: Dictionary = d["fact_deck"]
		var ord_in: Variant = fd_in.get("order", [])
		clean["fact_deck"] = {
			"order": ord_in if typeof(ord_in) == TYPE_ARRAY else [],
			"cursor": maxi(0, int(fd_in.get("cursor", 0)))
		}
	if d.has("arcade_best_scores") and typeof(d["arcade_best_scores"]) == TYPE_DICTIONARY:
		var abs_in: Dictionary = d["arcade_best_scores"]
		for mk in ARCADE_MODES:
			clean["arcade_best_scores"][mk] = maxi(0, int(abs_in.get(mk, 0)))
	var med_in: Dictionary = d["arcade_medals"] if (d.has("arcade_medals") and typeof(d["arcade_medals"]) == TYPE_DICTIONARY) else {}
	for mk in ARCADE_MODES:
		var implied := compute_medal_tier_for_score(mk, int(clean["arcade_best_scores"][mk]))
		clean["arcade_medals"][mk] = maxi(implied, clampi(int(med_in.get(mk, 0)), 0, 3))
	if d.has("arcade_best_levels") and typeof(d["arcade_best_levels"]) == TYPE_DICTIONARY:
		var alv_in: Dictionary = d["arcade_best_levels"]
		for mk in ARCADE_MODES:
			clean["arcade_best_levels"][mk] = maxi(1, int(alv_in.get(mk, 1)))

	var dq_in: Variant = d.get("daily_quests", {})
	if typeof(dq_in) == TYPE_DICTIONARY:
		var cl_in: Variant = dq_in.get("claimed", [false, false, false])
		var cl_clean: Array = [false, false, false]
		if typeof(cl_in) == TYPE_ARRAY:
			for ci in range(mini(3, cl_in.size())):
				cl_clean[ci] = bool(cl_in[ci])
		clean["daily_quests"] = {
			"date": str(dq_in.get("date", "")),
			"chains": maxi(0, int(dq_in.get("chains", 0))),
			"loops": maxi(0, int(dq_in.get("loops", 0))),
			"healthy": maxi(0, int(dq_in.get("healthy", 0))),
			"claimed": cl_clean
		}

	if d.has("daily_circuit") and typeof(d["daily_circuit"]) == TYPE_DICTIONARY:
		var dc_in: Dictionary = d["daily_circuit"]
		var m_clean: Array = []
		if typeof(dc_in.get("modes", null)) == TYPE_ARRAY:
			for mv in (dc_in["modes"] as Array):
				var ms := str(mv)
				if ms in ALL_GAME_MODES and ms not in m_clean:
					m_clean.append(ms)
		clean["daily_circuit"] = {
			"date": str(dc_in.get("date", "")),
			"modes": m_clean,
			"claimed": bool(dc_in.get("claimed", false))
		}

	var ach_in: Variant = d.get("achievements", {})
	if typeof(ach_in) == TYPE_DICTIONARY:
		for k in ach_in.keys():
			if bool(ach_in[k]):
				clean["achievements"][str(k)] = true

	var st_in: Variant = d.get("stats", {})
	if typeof(st_in) == TYPE_DICTIONARY:
		for sk in ["total_chains", "total_loops", "total_abilities_used", "total_overloads_cleared"]:
			clean["stats"][sk] = maxi(0, int(st_in.get(sk, 0)))

	var s_in: Dictionary = d["settings"]
	var lang: String = str(s_in.get("language", "en"))
	if lang != "en" and lang != "id":
		lang = "en"
	clean["settings"]["language"] = lang
	var diff: String = str(s_in.get("difficulty", "medium"))
	if diff != "easy" and diff != "medium" and diff != "hard":
		diff = "medium"
	clean["settings"]["difficulty"] = diff
	clean["settings"]["music_volume"] = clampf(float(s_in.get("music_volume", 0.78)), 0.0, 1.0)
	clean["settings"]["sfx_volume"] = clampf(float(s_in.get("sfx_volume", 0.85)), 0.0, 1.0)
	clean["settings"]["music_muted"] = bool(s_in.get("music_muted", false))
	clean["settings"]["sfx_muted"] = bool(s_in.get("sfx_muted", false))
	clean["settings"]["reduce_motion"] = bool(s_in.get("reduce_motion", false))
	clean["settings"]["screen_shake"] = bool(s_in.get("screen_shake", true))
	clean["settings"]["haptics"] = bool(s_in.get("haptics", true))
	var thm: String = str(s_in.get("board_theme", "garden"))
	if thm != "garden" and thm != "sunset" and thm != "starlight":
		thm = "garden"
	clean["settings"]["board_theme"] = thm
	clean["settings"]["welcome_seen"] = bool(s_in.get("welcome_seen", false))
	clean["settings"]["large_text"] = bool(s_in.get("large_text", true))
	clean["settings"]["show_stage_facts"] = bool(s_in.get("show_stage_facts", true))
	var jb_mode: String = str(s_in.get("jukebox_mode", "auto"))
	if not (jb_mode in ["auto", "shuffle", "locked", "mute"]):
		jb_mode = "auto"
	clean["settings"]["jukebox_mode"] = jb_mode
	var jb_track: String = str(s_in.get("jukebox_track", "gameplay"))
	if not (jb_track in ["menu", "gameplay", "lofi", "funky", "zen", "orchestra", "boss"]):
		jb_track = "gameplay"
	clean["settings"]["jukebox_track"] = jb_track
	for gm in ALL_GAME_MODES:
		var skey := "skip_guide_" + str(gm)
		if s_in.has(skey):
			clean["settings"][skey] = bool(s_in[skey])
	return clean


func _try_read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	if txt.strip_edges() == "":
		return {}
	var parser := JSON.new()
	if parser.parse(txt) != OK:
		return {}
	return _validate_and_normalize(parser.data)


func load_save() -> bool:
	last_load_recovered_from_corruption = false
	var primary_path := get_save_path()
	var loaded := _try_read_file(primary_path)
	if not loaded.is_empty():
		data = loaded
		return true

	var had_primary := FileAccess.file_exists(primary_path)
	var backup := _try_read_file(get_backup_path())
	if not backup.is_empty():
		data = backup
		last_load_recovered_from_corruption = had_primary
		save_to_disk()
		return true

	data = create_default_data()
	if had_primary:
		last_load_recovered_from_corruption = true
	save_to_disk()
	return false


func save_to_disk() -> bool:
	if data.is_empty():
		data = create_default_data()
	data["schema_version"] = SCHEMA_VERSION
	data["checksum"] = _compute_checksum(data)
	var serialized := JSON.stringify(data, "\t", true)

	var primary_path := get_save_path()
	var backup_path := get_backup_path()
	if FileAccess.file_exists(primary_path):
		var existing_valid := _try_read_file(primary_path)
		if not existing_valid.is_empty():
			var fb := FileAccess.open(backup_path, FileAccess.WRITE)
			if fb != null:
				fb.store_string(JSON.stringify(existing_valid, "\t", true))
				fb.close()

	var f := FileAccess.open(primary_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(serialized)
	f.close()

	# Once primary is safely written, sync backup mirror so external primary corruption
	# recovers the complete latest committed state without losing the most recent save.
	var fm := FileAccess.open(backup_path, FileAccess.WRITE)
	if fm != null:
		fm.store_string(serialized)
		fm.close()
	return true


static func _date_hash(date_str: String) -> int:
	var h: int = 2166136261
	for i in range(date_str.length()):
		h = int(((h ^ date_str.unicode_at(i)) * 16777619) & 0x7FFFFFFF)
	return maxi(0, h)


static func get_featured_mode_for_date(date_str: String = "") -> String:
	var dstr := date_str if date_str != "" else get_today_date_str()
	var idx := _date_hash(dstr) % ALL_GAME_MODES.size()
	return str(ALL_GAME_MODES[idx])


func get_coin_bonus_multiplier(mode_key: String = "", date_str: String = "") -> float:
	var diff := str(get_setting("difficulty", "medium"))
	var mult := OrganPerks.get_difficulty_coin_multiplier(diff)
	if mode_key != "" and mode_key == get_featured_mode_for_date(date_str):
		mult *= 1.5
	return mult


func record_level_win(level_id: int, stars: int, score: int) -> int:
	var key := str(level_id)
	var prev_stars := int(data["level_stars"].get(key, 0))
	data["level_stars"][key] = maxi(prev_stars, clampi(stars, 1, 3))
	var prev_score := int(data["level_best_scores"].get(key, 0))
	data["level_best_scores"][key] = maxi(prev_score, maxi(0, score))
	var base_coins := clampi(stars, 1, 3) * 60 + maxi(0, score) / 120
	var coin_gain := maxi(1, int(round(float(base_coins) * get_coin_bonus_multiplier("chain"))))
	data["wellness_coins"] = get_wellness_coins() + coin_gain
	if level_id >= int(data.get("unlocked_level", 1)) and level_id < MAX_LEVELS:
		data["unlocked_level"] = level_id + 1
	record_daily_mode_played("chain", "", false)
	save_to_disk()
	progress_changed.emit()
	return coin_gain


func record_endless_run(wave: int, score: int) -> int:
	data["best_endless_wave"] = maxi(int(data.get("best_endless_wave", 0)), wave)
	data["best_endless_score"] = maxi(int(data.get("best_endless_score", 0)), score)
	var coin_gain := 0
	if score > 0 or wave > 1:
		var base_coins := 25 + maxi(0, wave - 1) * 18 + maxi(0, score) / 110
		coin_gain = maxi(1, int(round(float(base_coins) * get_coin_bonus_multiplier("chain"))))
		data["wellness_coins"] = get_wellness_coins() + coin_gain
	record_daily_mode_played("chain", "", false)
	save_to_disk()
	progress_changed.emit()
	return coin_gain


static func _is_consecutive_day(prev_date: String, cur_date: String) -> bool:
	var p := prev_date.split("-")
	var c := cur_date.split("-")
	if p.size() != 3 or c.size() != 3:
		return false
	var p_ts := Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12, "minute": 0, "second": 0})
	var c_ts := Time.get_unix_time_from_datetime_dict({"year": int(c[0]), "month": int(c[1]), "day": int(c[2]), "hour": 12, "minute": 0, "second": 0})
	return roundi(float(c_ts - p_ts) / 86400.0) == 1


func record_daily_win(date_str: String) -> void:
	var prev_date := str(data.get("last_daily_date", ""))
	if prev_date != date_str:
		data["daily_streak"] = (int(data.get("daily_streak", 0)) + 1) if _is_consecutive_day(prev_date, date_str) else 1
		data["last_daily_date"] = date_str
		save_to_disk()
		progress_changed.emit()


func increment_stat(key: String, delta: int = 1) -> void:
	if not data.has("stats") or typeof(data["stats"]) != TYPE_DICTIONARY:
		data["stats"] = create_default_data()["stats"]
	data["stats"][key] = int(data["stats"].get(key, 0)) + delta


func unlock_achievement(ach_id: String) -> bool:
	if not data.has("achievements") or typeof(data["achievements"]) != TYPE_DICTIONARY:
		data["achievements"] = {}
	if bool(data["achievements"].get(ach_id, false)):
		return false
	data["achievements"][ach_id] = true
	save_to_disk()
	progress_changed.emit()
	return true


func has_achievement(ach_id: String) -> bool:
	return bool(data.get("achievements", {}).get(ach_id, false))


func get_unlocked_achievement_count() -> int:
	var n := 0
	for v in data.get("achievements", {}).values():
		if bool(v):
			n += 1
	return n


func reset_progress_keep_settings() -> void:
	var saved_settings: Dictionary = data.get("settings", {}).duplicate(true)
	data = create_default_data()
	if not saved_settings.is_empty():
		data["settings"] = saved_settings
	save_to_disk()
	progress_changed.emit()


func get_unlocked_level() -> int:
	return clampi(int(data.get("unlocked_level", 1)), 1, MAX_LEVELS)


func get_level_stars(level_id: int) -> int:
	return clampi(int(data["level_stars"].get(str(level_id), 0)), 0, 3)


func get_total_stars() -> int:
	var total := 0
	for v in data.get("level_stars", {}).values():
		total += int(v)
	return total


func get_level_best_score(level_id: int) -> int:
	return int(data["level_best_scores"].get(str(level_id), 0))


func get_setting(key: String, default_val: Variant = null) -> Variant:
	var s: Dictionary = data.get("settings", {})
	return s.get(key, default_val)


func set_setting(key: String, val: Variant) -> void:
	if not data.has("settings") or typeof(data["settings"]) != TYPE_DICTIONARY:
		data["settings"] = create_default_data()["settings"]
	data["settings"][key] = val
	save_to_disk()
	settings_changed.emit()


static func get_today_date_str() -> String:
	var dt := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 11)), int(dt.get("day", 18))]


func get_sanctuary_charms() -> int:
	return clampi(int(data.get("sanctuary_charms", 2)), 0, 99)


func add_sanctuary_charms(amount: int) -> void:
	if amount <= 0:
		return
	data["sanctuary_charms"] = clampi(get_sanctuary_charms() + amount, 0, 99)
	save_to_disk()
	progress_changed.emit()


func spend_sanctuary_charm() -> bool:
	var cur := get_sanctuary_charms()
	if cur <= 0:
		return false
	data["sanctuary_charms"] = cur - 1
	save_to_disk()
	progress_changed.emit()
	return true


func can_afford_second_wind(coin_cost: int = 100) -> bool:
	return get_sanctuary_charms() > 0 or get_wellness_coins() >= coin_cost


func spend_second_wind_cost(coin_cost: int = 100) -> String:
	if spend_sanctuary_charm():
		return "charm"
	if get_wellness_coins() >= coin_cost:
		data["wellness_coins"] = get_wellness_coins() - coin_cost
		save_to_disk()
		progress_changed.emit()
		return "coins"
	return ""


func ensure_daily_quests_for_date(date_str: String = "") -> Dictionary:
	var dstr := date_str if date_str != "" else get_today_date_str()
	if not data.has("daily_quests") or typeof(data["daily_quests"]) != TYPE_DICTIONARY:
		data["daily_quests"] = {"date": dstr, "chains": 0, "loops": 0, "healthy": 0, "claimed": [false, false, false]}
	var dq: Dictionary = data["daily_quests"]
	if str(dq.get("date", "")) != dstr:
		data["daily_quests"] = {"date": dstr, "chains": 0, "loops": 0, "healthy": 0, "claimed": [false, false, false]}
		dq = data["daily_quests"]
	return dq


func record_daily_quest_progress(date_str: String, chains_delta: int, loops_delta: int, healthy_delta: int) -> void:
	var dq := ensure_daily_quests_for_date(date_str)
	if chains_delta > 0:
		dq["chains"] = int(dq.get("chains", 0)) + chains_delta
	if loops_delta > 0:
		dq["loops"] = int(dq.get("loops", 0)) + loops_delta
	if healthy_delta > 0:
		dq["healthy"] = int(dq.get("healthy", 0)) + healthy_delta


func get_daily_quest_states(date_str: String = "") -> Array[Dictionary]:
	var dstr := date_str if date_str != "" else get_today_date_str()
	var dq := ensure_daily_quests_for_date(dstr)
	var claimed: Array = dq.get("claimed", [false, false, false])
	var h := _date_hash(dstr)
	var chain_targets := [25, 30, 35]
	var loop_targets := [1, 2]
	var healthy_targets := [4, 5, 6]
	var specs := [
		{"idx": 0, "key": "QUEST_CHAINS", "current": int(dq.get("chains", 0)), "target": int(chain_targets[h % 3]), "reward": 1, "coin_reward": 40},
		{"idx": 1, "key": "QUEST_LOOPS", "current": int(dq.get("loops", 0)), "target": int(loop_targets[(h / 3) % 2]), "reward": 1, "coin_reward": 40},
		{"idx": 2, "key": "QUEST_HEALTHY", "current": int(dq.get("healthy", 0)), "target": int(healthy_targets[(h / 7) % 3]), "reward": 1, "coin_reward": 40}
	]
	var out: Array[Dictionary] = []
	for sp in specs:
		var idx: int = sp["idx"]
		var is_claimed := idx < claimed.size() and bool(claimed[idx])
		var cur: int = sp["current"]
		var tgt: int = sp["target"]
		sp["claimed"] = is_claimed
		sp["claimable"] = (not is_claimed) and (cur >= tgt)
		out.append(sp)
	return out


func claim_daily_quest(date_str: String, idx: int) -> bool:
	if idx < 0 or idx > 2:
		return false
	var states := get_daily_quest_states(date_str)
	if idx >= states.size() or not bool(states[idx].get("claimable", false)):
		return false
	var dq := ensure_daily_quests_for_date(date_str)
	var claimed: Array = dq.get("claimed", [false, false, false])
	while claimed.size() < 3:
		claimed.append(false)
	claimed[idx] = true
	dq["claimed"] = claimed
	data["sanctuary_charms"] = clampi(get_sanctuary_charms() + int(states[idx].get("reward", 1)), 0, 99)
	data["wellness_coins"] = get_wellness_coins() + int(states[idx].get("coin_reward", 40))
	save_to_disk()
	progress_changed.emit()
	return true


func ensure_daily_circuit_for_date(date_str: String = "") -> Dictionary:
	var dstr := date_str if date_str != "" else get_today_date_str()
	if not data.has("daily_circuit") or typeof(data["daily_circuit"]) != TYPE_DICTIONARY:
		data["daily_circuit"] = {"date": dstr, "modes": [], "claimed": false}
	var dc: Dictionary = data["daily_circuit"]
	if str(dc.get("date", "")) != dstr:
		data["daily_circuit"] = {"date": dstr, "modes": [], "claimed": false}
		dc = data["daily_circuit"]
	if typeof(dc.get("modes", null)) != TYPE_ARRAY:
		dc["modes"] = []
	return dc


func record_daily_mode_played(mode_key: String, date_str: String = "", persist: bool = true) -> void:
	if mode_key not in ALL_GAME_MODES:
		return
	var dc := ensure_daily_circuit_for_date(date_str)
	var modes: Array = dc.get("modes", [])
	if mode_key not in modes:
		modes.append(mode_key)
		dc["modes"] = modes
		if persist:
			save_to_disk()
			progress_changed.emit()


func get_daily_circuit_state(date_str: String = "") -> Dictionary:
	var dc := ensure_daily_circuit_for_date(date_str)
	var modes: Array = dc.get("modes", [])
	var is_claimed := bool(dc.get("claimed", false))
	var cur := modes.size()
	return {
		"current": cur,
		"target": 3,
		"modes": modes.duplicate(),
		"claimed": is_claimed,
		"claimable": (not is_claimed) and (cur >= 3),
		"coin_reward": 120,
		"charm_reward": 1
	}


func claim_daily_circuit(date_str: String = "") -> bool:
	var st := get_daily_circuit_state(date_str)
	if not bool(st.get("claimable", false)):
		return false
	var dc := ensure_daily_circuit_for_date(date_str)
	dc["claimed"] = true
	data["wellness_coins"] = get_wellness_coins() + int(st.get("coin_reward", 120))
	data["sanctuary_charms"] = clampi(get_sanctuary_charms() + int(st.get("charm_reward", 1)), 0, 99)
	save_to_disk()
	progress_changed.emit()
	return true


func get_star_chest_info() -> Dictionary:
	var claimed_count := maxi(0, int(data.get("star_chests_claimed", 0)))
	var next_milestone := (claimed_count + 1) * 15
	var cur_stars := get_total_stars()
	var can_claim := cur_stars >= next_milestone and next_milestone <= 300
	return {
		"claimed_count": claimed_count,
		"next_milestone": mini(300, next_milestone),
		"current_stars": cur_stars,
		"claimable": can_claim,
		"reward": 2
	}


func claim_star_chest() -> bool:
	var info := get_star_chest_info()
	if not bool(info.get("claimable", false)):
		return false
	data["star_chests_claimed"] = int(info["claimed_count"]) + 1
	data["sanctuary_charms"] = clampi(get_sanctuary_charms() + int(info["reward"]), 0, 99)
	save_to_disk()
	progress_changed.emit()
	return true


func get_unclaimed_rewards_count(date_str: String = "") -> int:
	var n := 0
	for q in get_daily_quest_states(date_str):
		if bool(q.get("claimable", false)):
			n += 1
	if bool(get_daily_circuit_state(date_str).get("claimable", false)):
		n += 1
	if bool(get_star_chest_info().get("claimable", false)):
		n += 1
	return n


func get_sanctuary_rank() -> Dictionary:
	var stars := get_total_stars()
	var chains := int(data.get("stats", {}).get("total_chains", 0))
	var xp := stars * 10 + chains
	var rank := clampi(1 + xp / 60, 1, 20)
	var tier_key := "RANK_SEEDLING"
	if rank >= 16:
		tier_key = "RANK_GRANDMASTER"
	elif rank >= 11:
		tier_key = "RANK_GUARDIAN"
	elif rank >= 6:
		tier_key = "RANK_HARMONIST"
	elif rank >= 3:
		tier_key = "RANK_BLOOMER"
	return {"rank": rank, "tier_key": tier_key, "xp": xp}


func is_board_theme_unlocked(theme_id: String) -> bool:
	var rank := int(get_sanctuary_rank().get("rank", 1))
	match theme_id:
		"garden":
			return true
		"sunset":
			return rank >= 3
		"starlight":
			return rank >= 6
	return false


func get_wellness_coins() -> int:
	return maxi(0, int(data.get("wellness_coins", 150)))


func add_wellness_coins(delta: int, persist: bool = true) -> int:
	data["wellness_coins"] = maxi(0, get_wellness_coins() + delta)
	if persist:
		save_to_disk()
		progress_changed.emit()
	return int(data["wellness_coins"])


func get_captain_organ() -> String:
	var cap := str(data.get("captain_organ", "heart"))
	if cap in OrganPerks.ORGANS:
		return cap
	return "heart"


func set_captain_organ(organ_key: String) -> bool:
	if organ_key not in OrganPerks.ORGANS:
		return false
	data["captain_organ"] = organ_key
	save_to_disk()
	progress_changed.emit()
	return true


func get_organ_level(organ_key: String) -> int:
	if not data.has("organ_upgrades") or typeof(data["organ_upgrades"]) != TYPE_DICTIONARY:
		return 1
	return clampi(int(data["organ_upgrades"].get(organ_key, 1)), 1, 5)


func get_organ_upgrade_cost(organ_key: String) -> int:
	var lv := get_organ_level(organ_key)
	if lv >= 5:
		return 0
	return lv * 120


func can_afford_any_organ_upgrade() -> bool:
	var coins := get_wellness_coins()
	for org in OrganPerks.ORGANS:
		var cost := get_organ_upgrade_cost(org)
		if cost > 0 and coins >= cost:
			return true
	return false


func upgrade_organ(organ_key: String) -> bool:
	var lv := get_organ_level(organ_key)
	if lv >= 5:
		return false
	var cost := get_organ_upgrade_cost(organ_key)
	if get_wellness_coins() < cost:
		return false
	if not data.has("organ_upgrades") or typeof(data["organ_upgrades"]) != TYPE_DICTIONARY:
		data["organ_upgrades"] = create_default_data()["organ_upgrades"]
	data["wellness_coins"] = get_wellness_coins() - cost
	data["organ_upgrades"][organ_key] = lv + 1
	if lv + 1 >= 5:
		if not data.has("achievements") or typeof(data["achievements"]) != TYPE_DICTIONARY:
			data["achievements"] = {}
		data["achievements"]["ACH_CAPTAIN_MAX"] = true
	save_to_disk()
	progress_changed.emit()
	return true


func unlock_fact_id(fact_id: int, persist: bool = true) -> bool:
	if fact_id <= 0:
		return false
	if not data.has("unlocked_facts") or typeof(data["unlocked_facts"]) != TYPE_ARRAY:
		data["unlocked_facts"] = []
	var arr: Array = data["unlocked_facts"]
	for existing in arr:
		if int(existing) == fact_id:
			return false
	arr.append(fact_id)
	arr.sort()
	data["unlocked_facts"] = arr
	if arr.size() >= 25 or arr.size() >= 100:
		if not data.has("achievements") or typeof(data["achievements"]) != TYPE_DICTIONARY:
			data["achievements"] = {}
		if arr.size() >= 25:
			data["achievements"]["ACH_SCHOLAR_25"] = true
		if arr.size() >= 100:
			data["achievements"]["ACH_SCHOLAR_100"] = true
	if persist:
		save_to_disk()
		progress_changed.emit()
	return true


func get_unlocked_fact_ids() -> Array[int]:
	var out: Array[int] = []
	if data.has("unlocked_facts") and typeof(data["unlocked_facts"]) == TYPE_ARRAY:
		for item in data["unlocked_facts"]:
			var fid := int(item)
			if fid > 0 and fid not in out:
				out.append(fid)
	out.sort()
	return out


func get_unlocked_fact_count() -> int:
	return get_unlocked_fact_ids().size()


func get_fact_deck_state() -> Dictionary:
	if not data.has("fact_deck") or typeof(data["fact_deck"]) != TYPE_DICTIONARY:
		return {"order": [], "cursor": 0}
	return data["fact_deck"]


func set_fact_deck_state(order: Array, cursor: int) -> void:
	data["fact_deck"] = {"order": order, "cursor": cursor}
	save_to_disk()


func get_arcade_best_score(mode_key: String) -> int:
	if not data.has("arcade_best_scores") or typeof(data["arcade_best_scores"]) != TYPE_DICTIONARY:
		return 0
	return maxi(0, int(data["arcade_best_scores"].get(mode_key, 0)))


func get_arcade_best_level(mode_key: String) -> int:
	if not data.has("arcade_best_levels") or typeof(data["arcade_best_levels"]) != TYPE_DICTIONARY:
		return 1
	return maxi(1, int(data["arcade_best_levels"].get(mode_key, 1)))


func record_arcade_level_clear(mode_key: String, cleared_level: int, current_score: int) -> Dictionary:
	if mode_key not in ARCADE_MODES:
		return {"best_level": 1, "coins_earned": 0, "coins_awarded": 0, "new_medal_tier": 0}
	if not data.has("arcade_best_levels") or typeof(data["arcade_best_levels"]) != TYPE_DICTIONARY:
		data["arcade_best_levels"] = create_default_data()["arcade_best_levels"]
	if not data.has("arcade_best_scores") or typeof(data["arcade_best_scores"]) != TYPE_DICTIONARY:
		data["arcade_best_scores"] = create_default_data()["arcade_best_scores"]
	if not data.has("arcade_medals") or typeof(data["arcade_medals"]) != TYPE_DICTIONARY:
		data["arcade_medals"] = create_default_data()["arcade_medals"]
	for mk in ARCADE_MODES:
		if not data["arcade_best_levels"].has(mk):
			data["arcade_best_levels"][mk] = 1
		if not data["arcade_best_scores"].has(mk):
			data["arcade_best_scores"][mk] = 0
		if not data["arcade_medals"].has(mk):
			data["arcade_medals"][mk] = 0

	var lv_reached := maxi(1, cleared_level + 1)
	var prev_lv := maxi(1, int(data["arcade_best_levels"].get(mode_key, 1)))
	var new_best_lv := maxi(prev_lv, lv_reached)
	data["arcade_best_levels"][mode_key] = new_best_lv

	var clean_sc := maxi(0, current_score)
	var prev_sc := maxi(0, int(data["arcade_best_scores"].get(mode_key, 0)))
	var prev_medal := maxi(
		clampi(int(data["arcade_medals"].get(mode_key, 0)), 0, 3),
		compute_medal_tier_for_score(mode_key, prev_sc)
	)
	var new_best_sc := maxi(prev_sc, clean_sc)
	data["arcade_best_scores"][mode_key] = new_best_sc
	var new_medal := maxi(prev_medal, compute_medal_tier_for_score(mode_key, new_best_sc))
	data["arcade_medals"][mode_key] = new_medal

	var medal_coins := 0
	var medal_charms := 0
	if new_medal > prev_medal:
		for t_idx in range(prev_medal + 1, new_medal + 1):
			medal_coins += int(ARCADE_MEDAL_COIN_REWARDS[clampi(t_idx - 1, 0, 2)])
			medal_charms += 1

	var base_lv_coins := 20 + mini(30, maxi(1, cleared_level) * 5)
	var stage_coins := maxi(10, int(round(float(base_lv_coins) * get_coin_bonus_multiplier(mode_key)))) + medal_coins
	data["wellness_coins"] = get_wellness_coins() + stage_coins
	if medal_charms > 0:
		data["sanctuary_charms"] = clampi(get_sanctuary_charms() + medal_charms, 0, 99)
	record_daily_mode_played(mode_key, "", false)
	save_to_disk()
	progress_changed.emit()
	return {
		"best_level": new_best_lv,
		"best_score": new_best_sc,
		"coins_earned": stage_coins,
		"coins_awarded": stage_coins,
		"new_medal_tier": new_medal if new_medal > prev_medal else 0
	}


func get_arcade_medal_targets(mode_key: String) -> Array:
	return ARCADE_MEDAL_TARGETS.get(mode_key, [1500, 4000, 8000])


func compute_medal_tier_for_score(mode_key: String, score: int) -> int:
	var targets := get_arcade_medal_targets(mode_key)
	var sc := maxi(0, score)
	if targets.size() >= 3 and sc >= int(targets[2]):
		return 3
	if targets.size() >= 2 and sc >= int(targets[1]):
		return 2
	if targets.size() >= 1 and sc >= int(targets[0]):
		return 1
	return 0


func get_arcade_medal_tier(mode_key: String) -> int:
	var saved_t := 0
	if data.has("arcade_medals") and typeof(data["arcade_medals"]) == TYPE_DICTIONARY:
		saved_t = clampi(int(data["arcade_medals"].get(mode_key, 0)), 0, 3)
	var live_t := compute_medal_tier_for_score(mode_key, get_arcade_best_score(mode_key))
	return maxi(saved_t, live_t)


static func get_arcade_medal_icon(tier: int) -> String:
	match tier:
		3:
			return "🥇"
		2:
			return "🥈"
		1:
			return "🥉"
	return ""


func record_arcade_score(mode_key: String, score: int) -> Dictionary:
	if mode_key not in ARCADE_MODES:
		return {"best_score": 0, "is_new_best": false, "coins_earned": 0, "medal_tier": 0, "new_medal_tier": 0, "medal_coins": 0, "medal_charms": 0, "featured_bonus": false}
	if not data.has("arcade_best_scores") or typeof(data["arcade_best_scores"]) != TYPE_DICTIONARY:
		data["arcade_best_scores"] = create_default_data()["arcade_best_scores"]
	if not data.has("arcade_medals") or typeof(data["arcade_medals"]) != TYPE_DICTIONARY:
		data["arcade_medals"] = create_default_data()["arcade_medals"]
	for mk in ARCADE_MODES:
		if not data["arcade_best_scores"].has(mk):
			data["arcade_best_scores"][mk] = 0
		if not data["arcade_medals"].has(mk):
			data["arcade_medals"][mk] = 0

	var clean_score := maxi(0, score)
	var prev_best := maxi(0, int(data["arcade_best_scores"].get(mode_key, 0)))
	var prev_medal := maxi(
		clampi(int(data["arcade_medals"].get(mode_key, 0)), 0, 3),
		compute_medal_tier_for_score(mode_key, prev_best)
	)
	var is_new_best := clean_score > prev_best and clean_score > 0
	var new_best := maxi(prev_best, clean_score)
	data["arcade_best_scores"][mode_key] = new_best

	var new_medal := maxi(prev_medal, compute_medal_tier_for_score(mode_key, new_best))
	data["arcade_medals"][mode_key] = new_medal
	var medal_coins := 0
	var medal_charms := 0
	if new_medal > prev_medal:
		for t_idx in range(prev_medal + 1, new_medal + 1):
			medal_coins += int(ARCADE_MEDAL_COIN_REWARDS[clampi(t_idx - 1, 0, 2)])
			medal_charms += 1

	var is_featured := mode_key == get_featured_mode_for_date()
	var run_coins := 0
	if clean_score > 0:
		var raw_run := 25 + clean_score / 90 + (25 if is_new_best else 0)
		run_coins = maxi(1, int(round(float(raw_run) * get_coin_bonus_multiplier(mode_key))))
	var coins_earned := run_coins + medal_coins
	if coins_earned > 0:
		data["wellness_coins"] = get_wellness_coins() + coins_earned
	if medal_charms > 0:
		data["sanctuary_charms"] = clampi(get_sanctuary_charms() + medal_charms, 0, 99)
	if clean_score > 0:
		record_daily_mode_played(mode_key, "", false)
	save_to_disk()
	progress_changed.emit()
	return {
		"best_score": new_best,
		"is_new_best": is_new_best,
		"coins_earned": coins_earned,
		"medal_tier": new_medal,
		"new_medal_tier": new_medal if new_medal > prev_medal else 0,
		"medal_coins": medal_coins,
		"medal_charms": medal_charms,
		"featured_bonus": is_featured
	}


func record_arcade_activity(chains_add: int, loops_add: int, healthy_add: int, overloads_add: int = 0, date_str: String = "", persist: bool = true) -> void:
	var use_date := date_str if date_str != "" else Time.get_date_string_from_system()
	record_daily_quest_progress(use_date, maxi(0, chains_add), maxi(0, loops_add), maxi(0, healthy_add))
	if not data.has("stats") or typeof(data["stats"]) != TYPE_DICTIONARY:
		data["stats"] = {"total_chains": 0, "total_loops": 0, "total_abilities_used": 0, "total_overloads_cleared": 0}
	var st: Dictionary = data["stats"]
	st["total_chains"] = maxi(0, int(st.get("total_chains", 0))) + maxi(0, chains_add)
	st["total_loops"] = maxi(0, int(st.get("total_loops", 0))) + maxi(0, loops_add)
	st["total_overloads_cleared"] = maxi(0, int(st.get("total_overloads_cleared", 0))) + maxi(0, overloads_add)
	if persist:
		save_to_disk()
		progress_changed.emit()


func get_organ_score_multiplier(organ_key: String = "") -> float:
	var ups: Dictionary = data.get("organ_upgrades", {}) if typeof(data.get("organ_upgrades", null)) == TYPE_DICTIONARY else {}
	var cap := get_captain_organ()
	var diff := str(get_setting("difficulty", "medium"))
	if organ_key != "":
		var eff := OrganPerks.get_effective_tier(organ_key, ups, cap)
		return (1.0 + eff * 0.08) * OrganPerks.get_difficulty_score_multiplier(diff)
	return float(OrganPerks.compute_active_perks(ups, cap, diff).get("global_score_mult", 1.0))
