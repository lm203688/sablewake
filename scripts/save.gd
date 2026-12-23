class_name SableSave
extends RefCounted
## Offline JSON save. No network, no accounts, no identifiers.

const D = preload("res://scripts/data.gd")
var path: String = "user://sablewake_save.json"
var data: Dictionary = {}


func _init(p_path: String = "user://sablewake_save.json") -> void:
	path = p_path
	data = defaults()
	load_save()


func defaults() -> Dictionary:
	return {
		"version": 1,
		"soot": 0,
		"meta": {"kindling": 0, "pace": 0, "vitality": 0, "greed": 0, "grace": 0, "fortune": 0},
		"unlocked": ["wren"],
		"achievements": {"survive_180": false, "survive_360": false, "evolve_once": false, "defeat_unlit_king": false},
		"best": {"time": 0.0, "score": 0, "kills": 0, "victories": 0},
		"best_by_character": {},
		"daily": {"last_date": "", "streak": 0, "best": 0, "best_date": "", "plays": 0},
		"totals": {"runs": 0, "kills": 0, "victories": 0, "awakened": 0, "bosses": 0},
		"seen_help": false,
		"settings": {"music": true, "sfx": true, "shake": true, "damage_numbers": true},
		"compendium": [],
		"last_run": {},
		"last_character": "wren",
		"last_threat": "cinder",
	}


func load_save() -> void:
	if not FileAccess.file_exists(path):
		data = defaults()
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		data = defaults()
		return
	var txt := f.get_as_text()
	f.close()
	var jp := JSON.new()
	var jerr := jp.parse(txt)
	if jerr != OK or typeof(jp.data) != TYPE_DICTIONARY:
		data = defaults()
		return
	var parsed: Dictionary = jp.data
	var base := defaults()
	_merge_into(base, parsed)
	data = base
	# Repair shape after manual edits or old versions.
	for k in ["meta", "achievements", "best", "daily", "totals", "settings"]:
		if typeof(data.get(k)) != TYPE_DICTIONARY:
			data[k] = base[k]
	for tid in D.META_ORDER:
		if not data["meta"].has(tid):
			data["meta"][tid] = 0
		data["meta"][tid] = clamp(int(data["meta"][tid]), 0, 5)
	data["soot"] = max(0, int(data.get("soot", 0)))
	if typeof(data.get("unlocked")) != TYPE_ARRAY:
		data["unlocked"] = ["wren"]
	if not data["unlocked"].has("wren"):
		data["unlocked"].append("wren")
	if typeof(data.get("compendium")) != TYPE_ARRAY:
		data["compendium"] = []
	if typeof(data.get("best_by_character")) != TYPE_DICTIONARY:
		data["best_by_character"] = {}


func _merge_into(base: Dictionary, incoming: Dictionary) -> void:
	for k in incoming.keys():
		if typeof(base.get(k)) == TYPE_DICTIONARY and typeof(incoming[k]) == TYPE_DICTIONARY:
			_merge_into(base[k], incoming[k])
		else:
			base[k] = incoming[k]


func save() -> bool:
	var dir_path := path.get_base_dir()
	if dir_path != "" and not DirAccess.dir_exists_absolute(dir_path):
		DirAccess.make_dir_recursive_absolute(dir_path)
	var tmp_path := path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(path))
	return err == OK


func get_meta_levels() -> Dictionary:
	return data["meta"].duplicate(true)


func meta_level(track: String) -> int:
	return int(data["meta"].get(track, 0))


func meta_cost(track: String) -> int:
	var lv := meta_level(track)
	if lv >= 5:
		return -1
	return D.META_COSTS[lv]


func can_buy_meta(track: String) -> bool:
	var cost := meta_cost(track)
	return cost >= 0 and int(data["soot"]) >= cost


func buy_meta(track: String) -> bool:
	if not D.META_DEFS.has(track) or not can_buy_meta(track):
		return false
	var cost := meta_cost(track)
	data["soot"] = int(data["soot"]) - cost
	data["meta"][track] = meta_level(track) + 1
	save()
	return true


func character_unlocked(cid: String) -> bool:
	if not D.CHARACTERS.has(cid):
		return false
	if String(D.CHARACTERS[cid]["unlock"]) == "unlocked":
		return true
	return data["unlocked"].has(cid)


func character_unlock_hint(cid: String) -> String:
	if not D.CHARACTERS.has(cid):
		return ""
	if character_unlocked(cid):
		return "Unlocked"
	return String(D.CHARACTERS[cid]["unlock_text"])


func record_run(summary: Dictionary, date_str: String = "", yesterday_str: String = "") -> Dictionary:
	# Returns a dict of newly earned achievements / unlocks for the result screen.
	var newly: Array = []
	var unlocked_now: Array = []
	var earned_soot: int = max(0, int(summary.get("soot", 0)))
	data["soot"] = int(data["soot"]) + earned_soot
	data["totals"]["runs"] = int(data["totals"]["runs"]) + 1
	data["totals"]["kills"] = int(data["totals"]["kills"]) + int(summary.get("kills", 0))
	data["totals"]["awakened"] = int(data["totals"]["awakened"]) + int(summary.get("awakened", 0))
	data["totals"]["bosses"] = int(data["totals"]["bosses"]) + int(summary.get("boss_kills", 0))
	if bool(summary.get("victory", false)):
		data["totals"]["victories"] = int(data["totals"]["victories"]) + 1
	var t: float = float(summary.get("time", 0.0))
	var sc: int = int(summary.get("score", 0))
	var old_time: float = float(data["best"].get("time", 0.0))
	if t > old_time:
		data["best"]["time"] = t
	if sc > int(data["best"].get("score", 0)):
		data["best"]["score"] = sc
	if int(summary.get("kills", 0)) > int(data["best"].get("kills", 0)):
		data["best"]["kills"] = int(summary.get("kills", 0))
	if bool(summary.get("victory", false)):
		data["best"]["victories"] = int(data["best"].get("victories", 0)) + 1
	var cid: String = String(summary.get("character", "wren"))
	if not data["best_by_character"].has(cid) or sc > int(data["best_by_character"][cid].get("score", 0)):
		data["best_by_character"][cid] = {"score": sc, "time": t, "victory": bool(summary.get("victory", false))}
	# Compendium
	for wid in summary.get("weapon_ids", []):
		if not data["compendium"].has(wid):
			data["compendium"].append(wid)
	for pid in summary.get("passive_ids", []):
		if not data["compendium"].has(pid):
			data["compendium"].append(pid)
	# Achievements
	if t >= 180.0 and not bool(data["achievements"]["survive_180"]):
		data["achievements"]["survive_180"] = true
		newly.append("Survived 3:00 — Mara, The Ashwright unlocks.")
	if t >= 360.0 and not bool(data["achievements"]["survive_360"]):
		data["achievements"]["survive_360"] = true
		newly.append("Survived 6:00 — Sister Ione unlocks.")
	if int(summary.get("awakened", 0)) > 0 and not bool(data["achievements"]["evolve_once"]):
		data["achievements"]["evolve_once"] = true
		newly.append("First Awakening — Tobias, The Bellringer unlocks.")
	if bool(summary.get("victory", false)) and not bool(data["achievements"]["defeat_unlit_king"]):
		data["achievements"]["defeat_unlit_king"] = true
		newly.append("The Unlit King falls — The Unlit unlocks.")
	for c in D.CHARACTER_ORDER:
		if not character_unlocked(c):
			var ach: String = String(D.CHARACTERS[c]["unlock"])
			if ach == "survive_180" and bool(data["achievements"]["survive_180"]):
				pass
			elif ach == "survive_360" and bool(data["achievements"]["survive_360"]):
				pass
			elif ach == "evolve_once" and bool(data["achievements"]["evolve_once"]):
				pass
			elif ach == "defeat_unlit_king" and bool(data["achievements"]["defeat_unlit_king"]):
				pass
			else:
				continue
			data["unlocked"].append(c)
			unlocked_now.append(c)
	# Daily streak
	if String(summary.get("mode", "vigil")) == "daily" and date_str != "":
		var dd: Dictionary = data["daily"]
		if String(dd.get("last_date", "")) != date_str:
			if yesterday_str != "" and String(dd.get("last_date", "")) == yesterday_str:
				dd["streak"] = int(dd.get("streak", 0)) + 1
			else:
				dd["streak"] = 1
			dd["last_date"] = date_str
			dd["plays"] = int(dd.get("plays", 0)) + 1
		if sc > int(dd.get("best", 0)):
			dd["best"] = sc
			dd["best_date"] = date_str
	data["last_run"] = summary.duplicate(true)
	save()
	return {"new_achievements": newly, "new_unlocked": unlocked_now}


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save()


func get_setting(key: String, fallback: Variant = true) -> Variant:
	return data["settings"].get(key, fallback)


func mark_help_seen() -> void:
	data["seen_help"] = true
	save()


func daily_status(date_str: String, yesterday_str: String) -> Dictionary:
	var dd: Dictionary = data["daily"]
	var streak: int = int(dd.get("streak", 0))
	var last: String = String(dd.get("last_date", ""))
	# If the streak has lapsed, display 0 until today's run restores it.
	if last != date_str and last != yesterday_str and last != "":
		streak = 0
	return {"streak": streak, "played_today": last == date_str, "best": int(dd.get("best", 0)), "best_date": String(dd.get("best_date", ""))}