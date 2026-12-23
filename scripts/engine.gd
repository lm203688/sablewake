class_name GameEngine
extends RefCounted
## Pure deterministic rules/simulation for Sablewake: Ember Horde.
## No scene-tree dependencies: the UI and FieldView read state from here.

const D = preload("res://scripts/data.gd")
const MAX_STEP := 0.05

var rng := RandomNumberGenerator.new()

# Run identity
var character_id := "wren"
var threat_id := "cinder"
var mode := "vigil"
var run_seed := 1
var meta_levels: Dictionary = {}

# Run clock / result
var time := 0.0
var finished := false
var victory := false
var result_reason := ""
var pending_levels := 0
var pending_choices: Array = []

# Progress
var level := 1
var xp := 0
var xp_next := 8
var kills := 0
var elite_kills := 0
var boss_kills := 0
var run_soot := 0.0
var damage_dealt := 0.0
var damage_taken := 0.0
var awakened_count := 0

# Player
var player_pos := Vector2(180.0, 360.0)
var player_radius := 9.0
var player_hp := 100.0
var player_max_hp := 100.0
var facing := Vector2(0.0, -1.0)
var move_dir := Vector2.ZERO
var invuln := 0.0
var hit_flash := 0.0
var regen := 0.0
var armor := 0.0
var move_speed := 94.0
var damage_mult := 1.0
var area_mult := 1.0
var cooldown_mult := 1.0
var duration_mult := 1.0
var proj_speed_mult := 1.0
var crit_chance := 0.05
var magnet_radius := 34.0
var xp_mult := 1.0
var soot_mult := 1.0
var cinder_radius_mult := 1.0
var burst_max := 3
var burst_charges := 3
var burst_recharge := 0.0
var burst_energy_rate := 9.0
var heat := 0.0
var last_hit_time := -99.0

# Build
var weapons: Array = []
var passives: Dictionary = {}

# Entities
var enemies: Array = []
var projectiles: Array = []
var enemy_shots: Array = []
var gems: Array = []
var pickups: Array = []
var zones: Array = []
var sigils: Array = []
var hazards: Array = []
var effects: Array = []
var events: Array = []
var pending_cinder: Array = []

# Wave / boss
var spawn_timer := 0.35
var elite_timer := 42.0
var next_boss_index := 0
var final_boss_spawned := false
var boss_alive := false
var boss_name := ""
var boss_hp := 0.0
var boss_max_hp := 0.0
var boss_uid := -1
var next_uid := 1
var _cinder_depth := 0
var _recompute_pending := false
var _last_hp_base := 100.0

# Run settings captured at start
var _char: Dictionary = {}
var _threat: Dictionary = {}
var _meta_damage := 0.0
var _meta_speed := 0.0
var _meta_hp := 0.0
var _meta_xp := 0.0
var _meta_armor := 0.0
var _meta_burst := 0.0
var _meta_soot := 0.0


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func start_run(p_character: String = "wren", p_threat: String = "cinder", p_seed: int = 0, p_mode: String = "vigil", p_meta: Dictionary = {}) -> void:
	mode = p_mode
	character_id = p_character
	threat_id = p_threat
	meta_levels = p_meta.duplicate(true) if p_meta != null else {}
	if mode == "daily":
		# Daily Watch is a fixed, fair watch: Wren, Cinder, no meta rites.
		character_id = "wren"
		threat_id = "cinder"
		meta_levels = {}
	if not D.CHARACTERS.has(character_id):
		character_id = "wren"
	var threat_ok := false
	for th in D.THREATS:
		if String(th["id"]) == threat_id:
			threat_ok = true
	if not threat_ok:
		threat_id = "cinder"
	_char = D.character_def(character_id)
	_threat = D.THREATS[D.threat_index(threat_id)]
	run_seed = p_seed if p_seed != 0 else int(Time.get_unix_time_from_system()) % 2000000000 + 17
	rng.seed = run_seed

	# Reset everything
	time = 0.0
	finished = false
	victory = false
	result_reason = ""
	pending_levels = 0
	pending_choices.clear()
	level = 1
	xp = 0
	xp_next = 8
	kills = 0
	elite_kills = 0
	boss_kills = 0
	run_soot = 0.0
	damage_dealt = 0.0
	damage_taken = 0.0
	awakened_count = 0
	player_pos = Vector2(D.VIEW_W * 0.5, D.VIEW_H * 0.56)
	facing = Vector2(0.0, -1.0)
	move_dir = Vector2.ZERO
	invuln = 1.0
	hit_flash = 0.0
	heat = 0.0
	last_hit_time = -99.0
	weapons.clear()
	passives.clear()
	enemies.clear()
	projectiles.clear()
	enemy_shots.clear()
	gems.clear()
	pickups.clear()
	zones.clear()
	sigils.clear()
	hazards.clear()
	effects.clear()
	events.clear()
	pending_cinder.clear()
	spawn_timer = 0.35
	elite_timer = 42.0
	next_boss_index = 0
	final_boss_spawned = false
	boss_alive = false
	boss_name = ""
	boss_hp = 0.0
	boss_max_hp = 0.0
	boss_uid = -1
	next_uid = 1
	_cinder_depth = 0
	_recompute_pending = false

	_meta_damage = float(meta_levels.get("kindling", 0)) * 0.04
	_meta_speed = float(meta_levels.get("pace", 0)) * 0.03
	_meta_hp = float(meta_levels.get("vitality", 0)) * 10.0
	_meta_xp = float(meta_levels.get("greed", 0)) * 0.06
	_meta_armor = floor(float(meta_levels.get("grace", 0)) * 0.5)
	_meta_burst = float(meta_levels.get("grace", 0)) * 0.06
	_meta_soot = float(meta_levels.get("fortune", 0)) * 0.08

	# Initial stats
	player_max_hp = 100.0
	player_hp = 100.0
	_recompute_stats(true)
	player_hp = player_max_hp
	burst_max = 3 + int(_char.get("burst_bonus", 0))
	burst_charges = burst_max
	burst_recharge = 0.0
	burst_energy_rate = 9.0 * (1.0 + _meta_burst)
	armor = max(armor, 0.0)
	_add_weapon(String(_char.get("starter", "cinder_bolt")), 1, false)
	events.append({"type": "run_start"})


func _recompute_stats(initial: bool = false) -> void:
	var old_max := player_max_hp
	var wis := int(passives.get("wax_seal", 0))
	var mdi := int(passives.get("moon_dial", 0))
	var wve := int(passives.get("wide_veil", 0))
	var sto := int(passives.get("storm_coil", 0))
	var bel := int(passives.get("bellows", 0))
	var pin := int(passives.get("pinion_charm", 0))
	var iro := int(passives.get("iron_rosary", 0))
	var gro := int(passives.get("glass_rosary", 0))
	var tal := int(passives.get("tallow_heart", 0))
	var rel := int(passives.get("reliquary", 0))

	damage_mult = float(_char.get("damage_mult", 1.0)) * (1.0 + bel * 0.08) * (1.0 + _meta_damage)
	area_mult = float(_char.get("area_mult", 1.0)) * (1.0 + wis * 0.09 + mdi * 0.04)
	cooldown_mult = float(_char.get("cooldown_mult", 1.0)) * pow(0.94, sto)
	move_speed = 94.0 * float(_char.get("speed_mult", 1.0)) * (1.0 + wve * 0.06) * (1.0 + _meta_speed)
	duration_mult = 1.0 + mdi * 0.10
	proj_speed_mult = float(_char.get("proj_speed_mult", 1.0)) * (1.0 + pin * 0.08)
	crit_chance = 0.05 + rel * 0.06
	magnet_radius = 38.0 * float(_char.get("magnet_mult", 1.0)) * (1.0 + gro * 0.20)
	xp_mult = float(_char.get("xp_mult", 1.0)) * (1.0 + _meta_xp) * (1.0 + gro * 0.05)
	soot_mult = _threat.get("soot_mult", 1.0) * (1.0 + _meta_soot) * (1.0 + rel * 0.08)
	cinder_radius_mult = float(_char.get("cinder_radius_mult", 1.0))
	armor = float(_char.get("armor_bonus", 0.0)) + _meta_armor + floor(float(iro) * 0.5)
	regen = tal * 0.2
	var new_max: float = 100.0 * float(_char.get("max_hp_mult", 1.0)) + tal * 18.0 + iro * 5.0 + _meta_hp
	player_max_hp = max(20.0, new_max)
	if initial:
		player_hp = player_max_hp
	else:
		player_hp = min(player_max_hp, player_hp + max(0.0, player_max_hp - old_max))


func _add_weapon(id: String, lvl: int = 1, evolved: bool = false) -> void:
	if not D.WEAPONS.has(id):
		return
	for w in weapons:
		if w["id"] == id:
			w["level"] = max(int(w["level"]), lvl)
			w["evolved"] = evolved
			return
	weapons.append({"id": id, "level": lvl, "evolved": evolved, "cd": 0.15, "angle": 0.0, "tick": 0.0})


# ---------------------------------------------------------------------------
# Public actions
# ---------------------------------------------------------------------------

func step(dt: float = 1.0 / 60.0, input_dir: Vector2 = Vector2.ZERO) -> void:
	if finished or pending_levels > 0:
		return
	dt = clampf(dt, 0.0001, MAX_STEP)
	move_dir = input_dir.limit_length(1.0)
	time += dt
	_update_player(dt)
	_update_wave_spawner(dt)
	_update_enemies(dt)
	_update_weapons(dt)
	_update_projectiles(dt)
	_update_enemy_shots(dt)
	_update_zones(dt)
	_update_sigils(dt)
	_update_hazards(dt)
	_update_pickups(dt)
	_update_gems(dt)
	_process_pending_cinder()
	_update_effects(dt)
	if pending_levels > 0:
		return
	if player_hp <= 0.0 and not finished:
		_end_run(false, "The dark took you.")


func use_burst() -> bool:
	if finished or pending_levels > 0 or burst_charges <= 0:
		return false
	burst_charges -= 1
	var radius: float = 96.0 * area_mult
	var raw: float = 40.0 * (1.0 + 0.035 * float(level))
	invuln = max(invuln, 0.95)
	heat = min(100.0, heat + 12.0)
	_area_damage(player_pos, radius, raw, 2, 72.0, true, -1)
	effects.append({"type": "burst", "pos": player_pos, "radius": radius, "t": 0.0, "life": 0.45, "color": "#ffc857"})
	events.append({"type": "burst"})
	return true


func get_choices() -> Array:
	if pending_levels <= 0:
		return []
	if pending_choices.is_empty():
		_roll_choices()
	return pending_choices


func _roll_choices() -> void:
	pending_choices.clear()
	if pending_levels <= 0:
		return
	var pool: Array = []
	# Evolution cards always come first in priority if available.
	for w in weapons:
		if bool(w["evolved"]):
			continue
		var def: Dictionary = D.WEAPONS[w["id"]]
		if not def.has("evo"):
			continue
		var pair_id: String = String(def["pair"])
		if int(w["level"]) >= 5 and int(passives.get(pair_id, 0)) >= 3:
			var evo_def: Dictionary = D.WEAPONS[def["evo"]]
			pool.append({"id": "evolve:" + def["evo"], "kind": "evolve", "weapon": def["evo"], "from": w["id"], "name": evo_def["name"], "desc": evo_def["desc"], "tag": "AWAKEN", "palette": evo_def["palette"], "weight": 100.0})
	# Upgrades to owned weapons
	for w in weapons:
		if bool(w["evolved"]):
			continue
		if int(w["level"]) < 5:
			var def2: Dictionary = D.WEAPONS[w["id"]]
			pool.append({"id": "w:" + String(w["id"]), "kind": "weapon_up", "weapon": w["id"], "name": def2["name"], "desc": def2["desc"], "tag": "Relic Lv %d" % (int(w["level"]) + 1), "palette": def2["palette"], "weight": 8.0})
	# New weapons
	if weapons.size() < D.MAX_WEAPONS:
		for wid in D.WEAPON_ORDER:
			if not _can_offer_new_weapon(wid):
				continue
			var wd: Dictionary = D.WEAPONS[wid]
			pool.append({"id": "w:" + wid, "kind": "weapon_new", "weapon": wid, "name": wd["name"], "desc": wd["desc"], "tag": "New Relic", "palette": wd["palette"], "weight": 5.0})
	# Passive upgrades
	for pid in passives.keys():
		if int(passives[pid]) < 5:
			var pd: Dictionary = D.PASSIVES[pid]
			pool.append({"id": "p:" + String(pid), "kind": "passive_up", "passive": pid, "name": pd["name"], "desc": pd["desc"], "tag": "Rite Lv %d" % (int(passives[pid]) + 1), "palette": pd["palette"], "weight": 6.0})
	# New passives
	if passives.size() < D.MAX_PASSIVES:
		for pid2 in D.PASSIVE_ORDER:
			if passives.has(pid2):
				continue
			var pd2: Dictionary = D.PASSIVES[pid2]
			pool.append({"id": "p:" + pid2, "kind": "passive_new", "passive": pid2, "name": pd2["name"], "desc": pd2["desc"], "tag": "New Rite", "palette": pd2["palette"], "weight": 4.0})
	# Weighted sample without replacement (rng deterministic)
	var chosen: Array = []
	var guard := 0
	while chosen.size() < 3 and pool.size() > 0 and guard < 40:
		guard += 1
		var total := 0.0
		for c in pool:
			total += float(c["weight"])
		var roll := rng.randf() * total
		var acc := 0.0
		var idx := 0
		for j in range(pool.size()):
			acc += float(pool[j]["weight"])
			if roll <= acc:
				idx = j
				break
		chosen.append(pool[idx])
		pool.remove_at(idx)
	# Failsafe in late game when everything is maxed: offer small boons.
	if chosen.is_empty():
		chosen.append({"id": "boon:heal", "kind": "boon", "boon": "heal", "name": "Ember Draught", "desc": "Restore 25% health and gain 30 soot.", "tag": "Boon", "palette": "#ff6f87"})
		chosen.append({"id": "boon:soot", "kind": "boon", "boon": "soot", "name": "Soot Cache", "desc": "Gain 60 soot.", "tag": "Boon", "palette": "#ffc857"})
		chosen.append({"id": "boon:guard", "kind": "boon", "boon": "guard", "name": "Iron Ward", "desc": "Refill one Wick Burst charge and gain 15 health.", "tag": "Boon", "palette": "#58d6c2"})
	# Ensure no duplicate evolution and non-evolve cards for same weapon
	pending_choices = chosen


func choose_upgrade(choice_id: String) -> bool:
	if pending_levels <= 0:
		return false
	if pending_choices.is_empty():
		_roll_choices()
	var pick: Dictionary = {}
	for c in pending_choices:
		if String(c["id"]) == choice_id:
			pick = c
			break
	if pick.is_empty():
		return false
	_apply_choice(pick)
	pending_levels -= 1
	pending_choices.clear()
	if pending_levels > 0:
		_roll_choices()
	if String(pick["kind"]) != "boon":
		player_hp = min(player_max_hp, player_hp + player_max_hp * 0.05)
	events.append({"type": "pick", "name": pick.get("name", "")})
	return true


func pick_auto_choice() -> String:
	var ch := get_choices()
	if ch.is_empty():
		return ""
	# A sane build planner: specialise 2-3 relics, raise their linked rites, then Awaken.
	var best_id := ""
	var best_score := -999.0
	for c in ch:
		var s := 0.0
		var kind: String = String(c["kind"])
		match kind:
			"evolve":
				s = 100.0
			"weapon_new":
				s = 72.0 if weapons.size() == 0 else (56.0 if weapons.size() < 2 else (44.0 if weapons.size() < 4 else 26.0))
				# Prefer a new weapon whose rite is already owned.
				var wd: Dictionary = D.WEAPONS[c["weapon"]]
				if passives.has(String(wd.get("pair", ""))):
					s += 12.0
			"weapon_up":
				s = 62.0
				for w in weapons:
					if w["id"] == c["weapon"]:
						var lv: int = int(w["level"])
						var wd2: Dictionary = D.WEAPONS[w["id"]]
						var pl: int = int(passives.get(String(wd2.get("pair", "")), 0))
						if pl >= 3:
							s += 16.0
						if lv >= 3 and pl < 3 and passives.size() < D.MAX_PASSIVES:
							s -= 10.0
						if lv == 4 and pl >= 3:
							s += 18.0
						break
			"passive_new":
				s = 30.0
				for w in weapons:
					var wd3: Dictionary = D.WEAPONS[w["id"]]
					if String(wd3.get("pair", "")) == String(c["passive"]):
						s = 68.0 + (8.0 if int(w["level"]) >= 3 else 0.0)
						break
			"passive_up":
				s = 34.0
				for w in weapons:
					var wd4: Dictionary = D.WEAPONS[w["id"]]
					if String(wd4.get("pair", "")) == String(c["passive"]):
						s = 60.0 + (10.0 if int(w["level"]) >= 3 else 0.0)
						break
			"boon":
				s = 12.0
		if s > best_score:
			best_score = s
			best_id = String(c["id"])
	return best_id


func _apply_choice(pick: Dictionary) -> void:
	match String(pick["kind"]):
		"evolve":
			var from_id: String = String(pick["from"])
			for w in weapons:
				if w["id"] == from_id:
					w["id"] = pick["weapon"]
					w["evolved"] = true
					w["level"] = 5
					w["cd"] = 0.05
					break
			awakened_count += 1
			events.append({"type": "awaken", "name": pick["name"]})
			effects.append({"type": "awaken", "pos": player_pos, "radius": 110.0, "t": 0.0, "life": 0.8, "color": "#ffc857"})
		"weapon_new":
			_add_weapon(String(pick["weapon"]), 1, false)
		"weapon_up":
			for w in weapons:
				if w["id"] == pick["weapon"]:
					w["level"] = min(5, int(w["level"]) + 1)
					break
		"passive_new":
			var pid: String = String(pick["passive"])
			passives[pid] = 1
			_recompute_stats()
		"passive_up":
			var pid2: String = String(pick["passive"])
			passives[pid2] = min(5, int(passives.get(pid2, 0)) + 1)
			_recompute_stats()
		"boon":
			match String(pick["boon"]):
				"heal":
					player_hp = min(player_max_hp, player_hp + player_max_hp * 0.25)
					run_soot += 30.0
				"soot":
					run_soot += 60.0
				"guard":
					burst_charges = min(burst_max, burst_charges + 1)
					player_hp = min(player_max_hp, player_hp + 15.0)


# ---------------------------------------------------------------------------
# Player
# ---------------------------------------------------------------------------

func _update_player(dt: float) -> void:
	invuln = max(0.0, invuln - dt)
	hit_flash = max(0.0, hit_flash - dt)
	heat = max(0.0, heat - dt * 5.0)
	if move_dir.length() > 0.05:
		facing = facing.lerp(move_dir.normalized(), min(1.0, dt * 12.0)).normalized()
		player_pos += move_dir * move_speed * dt
	player_pos.x = clampf(player_pos.x, D.PLAY_LEFT + player_radius, D.PLAY_RIGHT - player_radius)
	player_pos.y = clampf(player_pos.y, D.PLAY_TOP + player_radius + 4.0, D.PLAY_BOTTOM - player_radius)
	if regen > 0.0:
		player_hp = min(player_max_hp, player_hp + regen * dt)
	# Burst recharge
	if burst_charges < burst_max:
		burst_recharge += burst_energy_rate * dt
		while burst_recharge >= 100.0 and burst_charges < burst_max:
			burst_recharge -= 100.0
			burst_charges += 1
		if burst_charges >= burst_max:
			burst_recharge = 0.0
	else:
		burst_recharge = 0.0


func _hurt_player(raw_dmg: float, source_pos: Vector2) -> void:
	if finished or invuln > 0.0:
		return
	var dmg: float = max(1.0, raw_dmg - armor)
	player_hp -= dmg
	damage_taken += dmg
	invuln = 0.50
	hit_flash = 0.25
	last_hit_time = time
	heat = max(0.0, heat * 0.72)
	effects.append({"type": "player_hit", "pos": player_pos, "radius": 18.0, "t": 0.0, "life": 0.3, "color": "#e24c57"})
	events.append({"type": "hurt"})
	if player_hp <= 0.0:
		player_hp = 0.0
		_end_run(false, "The dark took you.")


func _end_run(won: bool, reason: String) -> void:
	if finished:
		return
	finished = true
	victory = won
	result_reason = reason
	effects.append({"type": "ending", "pos": player_pos, "radius": 160.0 if won else 70.0, "t": 0.0, "life": 1.0, "color": "#ffc857" if won else "#8a6cff"})
	events.append({"type": "victory" if won else "defeat"})


func get_score() -> int:
	var s: int = int(time) * 10 + kills * 3 + level * 100 + boss_kills * 1000 + int(run_soot)
	if victory:
		s += 5000
	return s


func get_summary() -> Dictionary:
	var weapon_ids: Array = []
	for w in weapons:
		weapon_ids.append(String(w["id"]))
	return {
		"victory": victory,
		"reason": result_reason,
		"time": time,
		"time_text": D.format_time(time),
		"kills": kills,
		"elite_kills": elite_kills,
		"boss_kills": boss_kills,
		"level": level,
		"soot": int(round(run_soot)),
		"score": get_score(),
		"damage": int(round(damage_dealt)),
		"damage_taken": int(round(damage_taken)),
		"weapons": get_build_snapshot(),
		"weapon_ids": weapon_ids,
		"passive_ids": passives.keys(),
		"awakened": awakened_count,
		"character": character_id,
		"threat": threat_id,
		"mode": mode,
	}


func get_build_snapshot() -> Array:
	var arr: Array = []
	for w in weapons:
		var wd: Dictionary = D.WEAPONS[w["id"]]
		arr.append({"name": wd["name"], "level": int(w["level"]), "evolved": bool(w["evolved"]), "palette": wd["palette"], "tag": wd["tag"]})
	for pid in passives.keys():
		var pd: Dictionary = D.PASSIVES[pid]
		arr.append({"name": pd["name"], "level": int(passives[pid]), "passive": true, "palette": pd["palette"], "tag": "Rite"})
	return arr


func _has_weapon(id: String) -> bool:
	for w in weapons:
		if w["id"] == id:
			return true
	return false


func _can_offer_new_weapon(id: String) -> bool:
	if _has_weapon(id):
		return false
	if D.WEAPONS.has(id) and D.WEAPONS[id].has("evo") and _has_weapon(String(D.WEAPONS[id]["evo"])):
		return false
	return true


# ---------------------------------------------------------------------------
# Spawning
# ---------------------------------------------------------------------------

func _update_wave_spawner(dt: float) -> void:
	# Boss bells
	if next_boss_index < D.BOSS_TIMES.size() and time >= float(D.BOSS_TIMES[next_boss_index]):
		var bid: String = D.BOSS_ORDER[next_boss_index]
		_spawn_boss(bid)
		next_boss_index += 1
		if bid == "unlit_king":
			final_boss_spawned = true
	# Regular horde until the final bell; after that only the King remains.
	if time < D.RUN_DURATION:
		spawn_timer -= dt
		if spawn_timer <= 0.0 and enemies.size() < D.MAX_ENEMIES:
			var interval: float = max(0.17, 0.58 - time * 0.00076) / float(_threat.get("spawn_mult", 1.0))
			spawn_timer = interval
			var batch: int = 1 + int(time / 72.0) + int(mode == "daily" and time > 240)
			if threat_id == "flame":
				batch += 1
			elif threat_id == "eclipse":
				batch += 2
			var room: int = D.MAX_ENEMIES - enemies.size()
			batch = min(batch, room)
			for i in range(batch):
				_spawn_random_enemy(false)
		# Elites
		if time >= 40.0 and time < D.RUN_DURATION:
			elite_timer -= dt
			if elite_timer <= 0.0:
				elite_timer = 47.0
				_spawn_elite()


func _pick_weighted_type() -> String:
	var total := 0.0
	for row in D.SPAWN_TABLE:
		if time >= float(row[0]):
			total += float(row[2])
	if total <= 0.0:
		return "mote"
	var roll := rng.randf() * total
	var acc := 0.0
	for row in D.SPAWN_TABLE:
		if time >= float(row[0]):
			acc += float(row[2])
			if roll <= acc:
				return String(row[1])
	return "mote"


func _edge_spawn_pos() -> Vector2:
	var side: int = rng.randi_range(0, 3)
	var x: float = rng.randf_range(18.0, D.VIEW_W - 18.0)
	var y: float = rng.randf_range(D.PLAY_TOP + 12.0, D.PLAY_BOTTOM - 12.0)
	match side:
		0: return Vector2(x, D.PLAY_TOP - 16.0)
		1: return Vector2(D.VIEW_W + 16.0, y)
		2: return Vector2(x, D.PLAY_BOTTOM + 16.0)
		_: return Vector2(-16.0, y)


func _spawn_random_enemy(force_elite: bool = false) -> Dictionary:
	var eid := _pick_weighted_type()
	var pos := _edge_spawn_pos()
	return _create_enemy(eid, pos, force_elite)


func _spawn_elite() -> Dictionary:
	var pool: Array = ["husk", "wretch", "bloat", "knight", "spitter", "dasher", "splitter", "eater"]
	if time < 80.0:
		pool = ["husk", "wretch", "splitter"]
	var eid: String = pool[rng.randi_range(0, pool.size() - 1)]
	var e := _create_enemy(eid, _edge_spawn_pos(), true)
	events.append({"type": "elite"})
	return e


func _create_enemy(eid: String, pos: Vector2, elite: bool = false, hp_override: float = -1.0, from_boss: bool = false) -> Dictionary:
	var def: Dictionary = D.ENEMY_DEFS.get(eid, D.ENEMY_DEFS["mote"])
	var hp_scale: float = (1.0 + time / 60.0 * 0.30) * float(_threat.get("hp_mult", 1.0))
	if from_boss:
		hp_scale *= 0.55
	var max_hp: float = float(def["hp"]) * hp_scale
	if elite:
		max_hp *= 4.6
	if hp_override > 0.0:
		max_hp = hp_override
	var dmg_scale: float = (1.0 + time / 300.0 * 0.25) * float(_threat.get("dmg_mult", 1.0))
	var e := {
		"uid": next_uid, "id": eid, "is_boss": false, "elite": elite,
		"name": String(def["name"]) + (" (Elite)" if elite else ""),
		"shape": def["shape"], "color": def["color"],
		"behavior": def["behavior"],
		"hp": max_hp, "max_hp": max_hp,
		"speed": float(def["speed"]) * (1.08 if elite else 1.0),
		"dmg": float(def["dmg"]) * dmg_scale * 0.55 * (1.25 if elite else 1.0),
		"radius": float(def["radius"]) * (1.25 if elite else 1.0),
		"xp": int(def["xp"]) * (4 if elite else 1),
		"armor": float(def.get("armor", 0.0)) + (1.0 if elite else 0.0),
		"pos": pos, "flash": 0.0, "knock": Vector2.ZERO,
		"touch_cd": rng.randf_range(0.0, 0.3), "shoot_cd": rng.randf_range(0.8, 2.4),
		"dash_cd": rng.randf_range(0.7, 2.0), "dash_t": 0.0, "dash_dir": Vector2.ZERO,
		"zig_phase": rng.randf_range(0.0, TAU), "slow_t": 0.0,
		"orbit_cd": 0.0, "cinder": 0, "from_boss": from_boss,
		"ability_t": {"ring": 2.4, "summon": 1.4, "fan": 1.8, "dash": 1.6, "puddles": 2.2},
		"abilities": [],
	}
	next_uid += 1
	enemies.append(e)
	return e


func _spawn_boss(bid: String) -> void:
	if not D.BOSS_DEFS.has(bid):
		return
	var def: Dictionary = D.BOSS_DEFS[bid]
	var px: float = rng.randf_range(110.0, 250.0)
	var pos := Vector2(px, D.PLAY_TOP + 36.0)
	var max_hp: float = float(def["hp"]) * float(_threat.get("hp_mult", 1.0))
	var e := {
		"uid": next_uid, "id": bid, "is_boss": true, "elite": false,
		"name": def["name"], "shape": def["shape"], "color": def["color"], "behavior": "boss",
		"hp": max_hp, "max_hp": max_hp,
		"speed": float(def["speed"]), "dmg": float(def["dmg"]) * float(_threat.get("dmg_mult", 1.0)) * 0.68,
		"radius": float(def["radius"]), "xp": int(def["xp"]), "armor": 0.0,
		"pos": pos, "flash": 0.0, "knock": Vector2.ZERO,
		"touch_cd": 0.5, "shoot_cd": 2.0, "dash_cd": 2.0, "dash_t": 0.0, "dash_dir": Vector2.ZERO,
		"zig_phase": 0.0, "slow_t": 0.0, "orbit_cd": 0.0, "cinder": 0, "from_boss": false,
		"ability_t": {"ring": 2.2, "summon": 1.4, "fan": 1.6, "dash": 1.8, "puddles": 2.0},
		"abilities": def.get("abilities", []),
		"title": def.get("title", ""), "soot": int(def.get("soot", 50)),
	}
	next_uid += 1
	enemies.append(e)
	boss_alive = true
	boss_name = def["name"]
	boss_uid = int(e["uid"])
	boss_hp = max_hp
	boss_max_hp = max_hp
	effects.append({"type": "boss_warn", "pos": pos, "radius": 60.0, "t": 0.0, "life": 1.2, "color": "#e24c57"})
	events.append({"type": "boss", "id": bid, "name": def["name"], "line": D.BOSS_LINES.get(bid, "A BELL TOLLS")})


# ---------------------------------------------------------------------------
# Enemies
# ---------------------------------------------------------------------------

func _update_enemies(dt: float) -> void:
	var i := 0
	while i < enemies.size():
		var e: Dictionary = enemies[i]
		if e["hp"] <= 0.0:
			enemies.remove_at(i)
			continue
		var pos: Vector2 = e["pos"]
		e["flash"] = max(0.0, float(e["flash"]) - dt)
		e["touch_cd"] = max(0.0, float(e["touch_cd"]) - dt)
		e["orbit_cd"] = max(0.0, float(e["orbit_cd"]) - dt)
		e["slow_t"] = max(0.0, float(e["slow_t"]) - dt)
		var to_player: Vector2 = player_pos - pos
		var dist: float = max(0.001, to_player.length())
		var dir: Vector2 = to_player / dist
		var spd: float = float(e["speed"]) * (0.58 if float(e["slow_t"]) > 0.0 else 1.0)
		var move: Vector2 = Vector2.ZERO
		if bool(e["is_boss"]):
			move = _update_boss(e, dt, dir, dist, spd)
		else:
			match String(e["behavior"]):
				"zigzag":
					var ph: float = float(e["zig_phase"]) + time * 5.2
					move = dir.rotated(sin(ph) * 0.62)
				"ranged":
					e["shoot_cd"] = float(e["shoot_cd"]) - dt
					if dist > 104.0:
						move = dir
					elif dist < 68.0:
						move = -dir * 0.8
					else:
						move = dir.rotated(PI * 0.5) * 0.45
					if float(e["shoot_cd"]) <= 0.0 and dist < 230.0:
						e["shoot_cd"] = float(D.ENEMY_DEFS[e["id"]].get("shot_cd", 2.4))
						_enemy_fire(e, dir, float(D.ENEMY_DEFS[e["id"]].get("shot_dmg", 7.0)) * _enemy_dmg_scale() * 0.72, 1)
				"dash":
					if float(e["dash_t"]) > 0.0:
						e["dash_t"] = float(e["dash_t"]) - dt
						move = e["dash_dir"] * 2.65
					else:
						e["dash_cd"] = float(e["dash_cd"]) - dt
						move = dir
						if float(e["dash_cd"]) <= 0.0 and dist < 150.0 and dist > 24.0:
							e["dash_t"] = 0.34
							e["dash_dir"] = dir
							e["dash_cd"] = float(D.ENEMY_DEFS[e["id"]].get("dash_cd", 2.8))
				"orbit_ranged":
					e["shoot_cd"] = float(e["shoot_cd"]) - dt
					var tangent: Vector2 = dir.rotated(PI * 0.5)
					if dist > 100.0:
						move = dir
					elif dist < 72.0:
						move = -dir * 0.9
					else:
						move = tangent * 0.8
					if float(e["shoot_cd"]) <= 0.0 and dist < 220.0:
						e["shoot_cd"] = float(D.ENEMY_DEFS[e["id"]].get("shot_cd", 3.0))
						var base_ang: float = dir.angle()
						for k in range(3):
							var v: Vector2 = Vector2.from_angle(base_ang + (k - 1) * 0.26) * 95.0
							_spawn_enemy_shot(e, pos, v, float(D.ENEMY_DEFS[e["id"]].get("shot_dmg", 6.0)) * _enemy_dmg_scale() * 0.72)
				_:
					move = dir
		var knock: Vector2 = e["knock"]
		pos += (move * spd + knock) * dt
		e["knock"] = knock * max(0.0, 1.0 - dt * 8.0)
		# Keep enemies loosely inside an expanded arena so they stay reachable.
		pos.x = clampf(pos.x, -34.0, D.VIEW_W + 34.0)
		pos.y = clampf(pos.y, D.PLAY_TOP - 38.0, D.PLAY_BOTTOM + 34.0)
		e["pos"] = pos
		# Contact with player
		if dist < float(e["radius"]) + player_radius + 1.0 and float(e["touch_cd"]) <= 0.0:
			e["touch_cd"] = 0.78 if not bool(e["is_boss"]) else 0.95
			_hurt_player(float(e["dmg"]), pos)
			# Push the enemy back from the player to avoid instant re-hit.
			e["knock"] = (pos - player_pos).normalized() * 32.0
		i += 1
	_separate_enemies(dt)
	# Update boss banner values once per frame
	if boss_alive:
		var boss_found := false
		for b in enemies:
			if int(b["uid"]) == boss_uid:
				boss_hp = max(0.0, float(b["hp"]))
				boss_max_hp = float(b["max_hp"])
				boss_found = true
				break
		if not boss_found:
			boss_alive = false


func _update_boss(e: Dictionary, dt: float, dir: Vector2, dist: float, spd: float) -> Vector2:
	var ab: Array = e["abilities"]
	var timers: Dictionary = e["ability_t"]
	var move := dir
	if float(e["dash_t"]) > 0.0:
		e["dash_t"] = float(e["dash_t"]) - dt
		return e["dash_dir"] * 3.2
	for key in ["ring", "summon", "fan", "dash", "puddles"]:
		if not ab.has(key):
			continue
		timers[key] = float(timers[key]) - dt
		if float(timers[key]) <= 0.0:
			match key:
				"ring":
					timers[key] = 5.2 if e["id"] != "unlit_king" else 4.4
					var n: int = 10 if e["id"] in ["hollow_choir", "wax_matriarch"] else 14
					var off: float = rng.randf_range(0.0, TAU)
					for k in range(n):
						var v: Vector2 = Vector2.from_angle(off + TAU * float(k) / float(n)) * 92.0
						_spawn_enemy_shot(e, e["pos"], v, float(e["dmg"]) * 0.55)
					effects.append({"type": "boss_ring", "pos": e["pos"], "radius": 42.0, "t": 0.0, "life": 0.5, "color": "#e24c57"})
					events.append({"type": "boss_cast"})
				"summon":
					timers[key] = 8.0 if e["id"] != "unlit_king" else 6.8
					var n2: int = 4 if e["id"] == "hollow_choir" else 6
					for k in range(n2):
						var ang: float = TAU * float(k) / float(n2) + rng.randf() * 0.4
						var p2: Vector2 = e["pos"] + Vector2.from_angle(ang) * rng.randf_range(28.0, 54.0)
						var pool: Array = ["mote", "wretch", "husk"] if time < 240.0 else ["wretch", "bloat", "splitter", "husk"]
						_create_enemy(pool[rng.randi_range(0, pool.size() - 1)], p2, false, -1.0, true)
					events.append({"type": "boss_cast"})
				"fan":
					timers[key] = 4.7
					var aim: float = dir.angle()
					for k in range(5):
						var v2: Vector2 = Vector2.from_angle(aim + (k - 2) * 0.22) * 118.0
						_spawn_enemy_shot(e, e["pos"], v2, float(e["dmg"]) * 0.62)
					events.append({"type": "boss_cast"})
				"dash":
					timers[key] = 6.2
					e["dash_t"] = 0.46
					e["dash_dir"] = dir
					events.append({"type": "boss_dash"})
				"puddles":
					timers[key] = 6.6
					for k in range(3):
						var hpos: Vector2 = player_pos + Vector2(rng.randf_range(-38.0, 38.0), rng.randf_range(-38.0, 38.0))
						hpos.x = clampf(hpos.x, D.PLAY_LEFT + 12.0, D.PLAY_RIGHT - 12.0)
						hpos.y = clampf(hpos.y, D.PLAY_TOP + 14.0, D.PLAY_BOTTOM - 12.0)
						hazards.append({"pos": hpos, "radius": 29.0, "delay": 0.85, "max_delay": 0.85, "dmg": float(e["dmg"]) * 0.7})
					events.append({"type": "boss_cast"})
	return move


func _separate_enemies(dt: float) -> void:
	if enemies.size() < 2:
		return
	var grid: Dictionary = {}
	var cell: float = 24.0
	for idx in range(enemies.size()):
		var p: Vector2 = enemies[idx]["pos"]
		var key: int = int(floor(p.x / cell)) + int(floor(p.y / cell)) * 64
		if not grid.has(key):
			grid[key] = []
		grid[key].append(idx)
	for idx in range(enemies.size()):
		var e: Dictionary = enemies[idx]
		if bool(e["is_boss"]):
			continue
		var p: Vector2 = e["pos"]
		var cx: int = int(floor(p.x / cell))
		var cy: int = int(floor(p.y / cell))
		var push := Vector2.ZERO
		for ox in range(-1, 2):
			for oy in range(-1, 2):
				var key2: int = (cx + ox) + (cy + oy) * 64
				var bucket = grid.get(key2, [])
				for j in bucket:
					if j <= idx:
						continue
					var o: Dictionary = enemies[j]
					if bool(o["is_boss"]):
						continue
					var d: Vector2 = p - o["pos"]
					var min_d: float = (float(e["radius"]) + float(o["radius"])) * 0.78
					var dl: float = d.length()
					if dl > 0.01 and dl < min_d:
						var f: Vector2 = d / dl * (min_d - dl) * 2.2
						push += f
						o["pos"] = o["pos"] - f * 0.5
		if push.length() > 0.0:
			e["pos"] = p + push * dt * 10.0


func _enemy_dmg_scale() -> float:
	return (1.0 + time / 300.0 * 0.25) * float(_threat.get("dmg_mult", 1.0))


func _spawn_enemy_shot(e: Dictionary, pos: Vector2, vel: Vector2, raw_dmg: float) -> void:
	if enemy_shots.size() >= 120:
		return
	enemy_shots.append({"pos": pos, "vel": vel, "radius": 4.0, "dmg": raw_dmg, "life": 3.8, "color": e.get("color", "#ff8a3d")})


func _enemy_fire(e: Dictionary, dir: Vector2, raw_dmg: float, shots: int) -> void:
	var base_ang := dir.angle()
	for k in range(shots):
		var ang: float = base_ang + (float(k) - float(shots - 1) * 0.5) * 0.16
		_spawn_enemy_shot(e, e["pos"] + dir * 6.0, Vector2.from_angle(ang) * 105.0, raw_dmg)


func _update_enemy_shots(dt: float) -> void:
	var i := 0
	while i < enemy_shots.size():
		var s: Dictionary = enemy_shots[i]
		s["life"] = float(s["life"]) - dt
		s["pos"] = s["pos"] + s["vel"] * dt
		var p: Vector2 = s["pos"]
		if float(s["life"]) <= 0.0 or p.x < -20.0 or p.x > D.VIEW_W + 20.0 or p.y < D.PLAY_TOP - 30.0 or p.y > D.PLAY_BOTTOM + 20.0:
			enemy_shots.remove_at(i)
			continue
		if p.distance_to(player_pos) < float(s["radius"]) + player_radius - 1.0:
			if invuln <= 0.0:
				_hurt_player(float(s["dmg"]), p)
			effects.append({"type": "hit_spark", "pos": p, "radius": 8.0, "t": 0.0, "life": 0.22, "color": "#e24c57"})
			enemy_shots.remove_at(i)
			continue
		i += 1


# ---------------------------------------------------------------------------
# Player weapons
# ---------------------------------------------------------------------------

func _update_weapons(dt: float) -> void:
	for w in weapons:
		var def: Dictionary = D.WEAPONS[w["id"]]
		var stats := _weapon_stats(w)
		match String(def["kind"]):
			"orbit":
				w["angle"] = float(w["angle"]) + float(stats["spin"]) * dt
				_apply_orbit(w, stats)
			"aura":
				w["cd"] = float(w["cd"]) - dt
				if float(w["cd"]) <= 0.0:
					w["cd"] = float(stats["cd"]) * cooldown_mult
					_area_damage(player_pos, float(stats["radius"]), float(stats["dmg"]), int(stats["cinder"]), 6.0, false, -1)
					effects.append({"type": "aura_pulse", "pos": player_pos, "radius": float(stats["radius"]), "t": 0.0, "life": 0.28, "color": def["palette"]})
			_:
				w["cd"] = float(w["cd"]) - dt
				if float(w["cd"]) <= 0.0:
					w["cd"] = max(0.12, float(stats["cd"]) * cooldown_mult)
					_fire_weapon(w, def, stats)


func _weapon_stats(w: Dictionary) -> Dictionary:
	var def: Dictionary = D.WEAPONS[w["id"]]
	var evo: bool = bool(w["evolved"])
	var lvl: int = clamp(int(w["level"]), 1, 5)
	var count_idx: int = lvl - 1
	var counts: Array = def["count_by"]
	var count: int = int(counts[clamp(count_idx, 0, counts.size() - 1)])
	if not evo and int(passives.get("pinion_charm", 0)) >= 5 and String(def["kind"]) in ["bolt", "homing", "cone", "boomerang", "sigil", "orbit"]:
		count += 1
	var dmg: float = float(def["dmg"]) + (0.0 if evo else float(def.get("dmg_l", 0.0)) * float(lvl - 1))
	var cd: float = float(def["cd"]) + (0.0 if evo else float(def.get("cd_l", 0.0)) * float(lvl - 1))
	var radius: float = float(def.get("radius", 0.0)) + (0.0 if evo else float(def.get("radius_l", 0.0)) * float(lvl - 1))
	var rng_r: float = float(def.get("range", 0.0)) + (0.0 if evo else float(def.get("range_l", 0.0)) * float(lvl - 1))
	var jumps: int = int(def.get("jumps_by", [1, 1, 1, 1, 1])[clamp(count_idx, 0, 4)])
	var pierce: int = int(def.get("pierce", 0)) + (1 if int(passives.get("pinion_charm", 0)) >= 5 and evo else 0)
	return {
		"name": def["name"], "kind": def["kind"], "palette": def["palette"],
		"dmg": dmg, "cd": max(0.14, cd), "count": count,
		"radius": radius * area_mult, "range": rng_r * (1.0 + (duration_mult - 1.0) * 0.6),
		"speed": float(def.get("speed", 220.0)) * proj_speed_mult,
		"spin": float(def.get("spin", 2.5)), "pierce": pierce, "jumps": jumps,
		"arc": float(def.get("arc", 50.0)), "life": float(def.get("life", 1.6)) * duration_mult,
		"delay": float(def.get("delay", 0.85)), "knock": float(def.get("knock", 0.0)),
		"cinder": int(def.get("cinder", 0)), "explode": float(def.get("explode", 0.0)),
		"evolved": evo,
	}


func _nearest_enemy(from: Vector2, max_dist: float = 9999.0, exclude: Array = []) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_dist
	for e in enemies:
		if float(e["hp"]) <= 0.0 or exclude.has(int(e["uid"])):
			continue
		var d: float = from.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best = e
	return best


func _aim_dir() -> Vector2:
	if move_dir.length() > 0.08:
		return facing
	var e := _nearest_enemy(player_pos, 210.0)
	if not e.is_empty():
		return (Vector2(e["pos"]) - player_pos).normalized()
	return facing


func _fire_weapon(w: Dictionary, def: Dictionary, stats: Dictionary) -> void:
	var kind: String = String(stats["kind"])
	var count: int = int(stats["count"])
	var aim := _aim_dir()
	match kind:
		"bolt":
			var target := _nearest_enemy(player_pos, 420.0)
			var base_ang: float = aim.angle()
			if not target.is_empty():
				base_ang = (Vector2(target["pos"]) - player_pos).angle()
			for k in range(count):
				var ang: float = base_ang + (float(k) - float(count - 1) * 0.5) * 0.16
				_spawn_player_projectile({
					"kind": "bolt", "pos": player_pos, "vel": Vector2.from_angle(ang) * float(stats["speed"]),
					"dmg": float(stats["dmg"]), "radius": 5.0, "life": 1.5 * duration_mult, "pierce": int(stats["pierce"]),
					"cinder": int(stats["cinder"]), "explode": float(stats["explode"]), "color": stats["palette"],
					"hit": {}, "evolved": bool(stats["evolved"]),
				})
			events.append({"type": "shoot", "weapon": "bolt"})
		"homing":
			var homes: Array = []
			for e in enemies:
				if float(e["hp"]) > 0.0:
					homes.append(e)
			for k in range(count):
				var v: Vector2 = Vector2.from_angle(aim.angle() + rng.randf_range(-1.2, 1.2)) * float(stats["speed"]) * 0.72
				var tgt_id: int = -1
				if not homes.is_empty():
					tgt_id = int(homes[(k + rng.randi_range(0, max(0, homes.size() - 1))) % homes.size()]["uid"])
				_spawn_player_projectile({
					"kind": "homing", "pos": player_pos, "vel": v, "target": tgt_id,
					"dmg": float(stats["dmg"]), "radius": 5.0, "life": float(stats["life"]), "pierce": 0,
					"cinder": int(stats["cinder"]), "explode": float(stats["explode"]), "color": stats["palette"],
					"speed": float(stats["speed"]), "hit": {}, "evolved": bool(stats["evolved"]),
				})
			events.append({"type": "shoot", "weapon": "moth"})
		"cone":
			var base_ang2: float = aim.angle()
			var arc: float = deg_to_rad(float(stats["arc"]))
			var life: float = float(stats["range"]) / max(30.0, float(stats["speed"]))
			for k in range(count):
				var frac: float = 0.0 if count <= 1 else (float(k) / float(count - 1) - 0.5)
				var ang2: float = base_ang2 + frac * arc
				_spawn_player_projectile({
					"kind": "bolt", "pos": player_pos, "vel": Vector2.from_angle(ang2) * float(stats["speed"]),
					"dmg": float(stats["dmg"]), "radius": 5.0 if not bool(stats["evolved"]) else 7.0, "life": life * 1.08,
					"pierce": int(stats["pierce"]), "cinder": int(stats["cinder"]), "explode": float(stats["explode"]),
					"color": stats["palette"], "hit": {}, "evolved": bool(stats["evolved"]),
				})
			events.append({"type": "shoot", "weapon": "cone"})
		"boomerang":
			var base_ang3: float = aim.angle()
			for k in range(count):
				var off: float = 0.0 if count <= 1 else (float(k) - float(count - 1) * 0.5) * 0.65
				_spawn_player_projectile({
					"kind": "boomerang", "pos": player_pos, "vel": Vector2.from_angle(base_ang3 + off) * float(stats["speed"]),
					"dmg": float(stats["dmg"]), "radius": 8.0, "life": 3.2, "pierce": 99,
					"cinder": int(stats["cinder"]), "explode": float(stats["explode"]), "color": stats["palette"],
					"travel": 0.0, "max_range": float(stats["range"]), "returning": false, "speed": float(stats["speed"]),
					"hit": {}, "hit_cd_map": {}, "evolved": bool(stats["evolved"]),
				})
			events.append({"type": "shoot", "weapon": "boomerang"})
		"nova":
			var radius: float = float(stats["radius"])
			_area_damage(player_pos, radius, float(stats["dmg"]), int(stats["cinder"]), float(stats["knock"]), false, -1)
			effects.append({"type": "nova", "pos": player_pos, "radius": radius, "t": 0.0, "life": 0.42, "color": stats["palette"], "evolved": bool(stats["evolved"])})
			events.append({"type": "nova"})
		"chain":
			_do_chain(stats)
		"zone":
			var targets: Array = _random_targets(count, 260.0)
			for k in range(count):
				var tpos: Vector2
				if k < targets.size():
					tpos = targets[k]["pos"]
				else:
					tpos = player_pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30.0, 110.0)
				tpos.x = clampf(tpos.x, D.PLAY_LEFT + 8.0, D.PLAY_RIGHT - 8.0)
				tpos.y = clampf(tpos.y, D.PLAY_TOP + 8.0, D.PLAY_BOTTOM - 8.0)
				zones.append({
					"kind": "zone", "pos": tpos, "radius": float(stats["radius"]), "life": float(stats["life"]),
					"max_life": float(stats["life"]), "tick": 0.05, "dmg": float(stats["dmg"]) * 0.45,
					"cinder": int(stats["cinder"]), "color": stats["palette"], "evolved": bool(stats["evolved"]),
					"frost": bool(stats["evolved"]),
				})
			events.append({"type": "shoot", "weapon": "zone"})
		"sigil":
			var targets2: Array = _random_targets(count, 250.0)
			for k in range(count):
				var tpos2: Vector2
				if k < targets2.size():
					tpos2 = targets2[k]["pos"]
				else:
					tpos2 = player_pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(36.0, 100.0)
				tpos2.x = clampf(tpos2.x, D.PLAY_LEFT + 8.0, D.PLAY_RIGHT - 8.0)
				tpos2.y = clampf(tpos2.y, D.PLAY_TOP + 8.0, D.PLAY_BOTTOM - 8.0)
				sigils.append({
					"pos": tpos2, "radius": float(stats["radius"]), "delay": float(stats["delay"]),
					"max_delay": float(stats["delay"]), "dmg": float(stats["dmg"]), "cinder": int(stats["cinder"]),
					"explode": float(stats["explode"]), "color": stats["palette"], "evolved": bool(stats["evolved"]),
				})
			events.append({"type": "shoot", "weapon": "sigil"})


func _random_targets(count: int, max_dist: float) -> Array:
	var cand: Array = []
	for e in enemies:
		if float(e["hp"]) > 0.0 and player_pos.distance_to(e["pos"]) <= max_dist:
			cand.append(e)
	var out: Array = []
	var guard := 0
	while out.size() < count and cand.size() > 0 and guard < 16:
		guard += 1
		var idx: int = rng.randi_range(0, cand.size() - 1)
		out.append(cand[idx])
		cand.remove_at(idx)
	return out


func _do_chain(stats: Dictionary) -> void:
	var first := _nearest_enemy(player_pos, float(stats["range"]))
	if first.is_empty():
		return
	var pts: Array = [player_pos]
	var hit_ids: Array = []
	var current: Dictionary = first
	var jumps: int = int(stats["jumps"])
	var per_jump_dmg: float = float(stats["dmg"]) * (1.0 if jumps <= 2 else 0.86)
	for j in range(jumps):
		if current.is_empty():
			break
		pts.append(current["pos"])
		hit_ids.append(int(current["uid"]))
		_deal_damage(current, per_jump_dmg, int(stats["cinder"]), true)
		current = _nearest_enemy(current["pos"], 76.0, hit_ids)
	if pts.size() > 1:
		effects.append({"type": "chain", "pts": pts, "t": 0.0, "life": 0.22, "color": stats["palette"], "evolved": bool(stats["evolved"])})
	events.append({"type": "shoot", "weapon": "chain"})


func _apply_orbit(w: Dictionary, stats: Dictionary) -> void:
	var count: int = int(stats["count"])
	var radius: float = float(stats["radius"])
	var blade_dmg: float = float(stats["dmg"])
	for k in range(count):
		var ang: float = float(w["angle"]) + TAU * float(k) / float(max(1, count))
		var bp: Vector2 = player_pos + Vector2.from_angle(ang) * radius
		for e in enemies:
			if float(e["hp"]) <= 0.0 or float(e["orbit_cd"]) > 0.0:
				continue
			var er: float = float(e["radius"])
			if bp.distance_to(e["pos"]) <= er + 9.0:
				e["orbit_cd"] = max(0.16, float(stats["cd"]))
				_deal_damage(e, blade_dmg, int(stats["cinder"]), true)
				if float(stats["explode"]) > 0.0 and float(e["hp"]) <= 0.0:
					_area_damage(e["pos"], 24.0 * area_mult, float(stats["explode"]), 0, 0.0, false, int(e["uid"]))


func _spawn_player_projectile(p: Dictionary) -> void:
	if projectiles.size() >= 130:
		return
	projectiles.append(p)


func _update_projectiles(dt: float) -> void:
	var i := 0
	while i < projectiles.size():
		var p: Dictionary = projectiles[i]
		p["life"] = float(p["life"]) - dt
		var remove := false
		var kind: String = String(p["kind"])
		if float(p["life"]) <= 0.0:
			remove = true
		elif kind == "homing":
			var tgt := _enemy_by_uid(int(p["target"]))
			if tgt.is_empty():
				tgt = _nearest_enemy(p["pos"], 240.0)
				if not tgt.is_empty():
					p["target"] = int(tgt["uid"])
			if not tgt.is_empty():
				var want: Vector2 = (Vector2(tgt["pos"]) - Vector2(p["pos"])).normalized() * float(p["speed"])
				var cur_v: Vector2 = p["vel"]
				p["vel"] = cur_v.lerp(want, min(1.0, dt * 5.5))
			var np: Vector2 = Vector2(p["pos"]) + Vector2(p["vel"]) * dt
			p["pos"] = np
			# Collision
			for e in enemies:
				if float(e["hp"]) <= 0.0:
					continue
				if np.distance_to(e["pos"]) <= float(e["radius"]) + float(p["radius"]):
					_deal_damage(e, float(p["dmg"]), int(p["cinder"]), true)
					if float(p["explode"]) > 0.0:
						_area_damage(np, 30.0 * area_mult, float(p["explode"]), 0, 0.0, false, int(e["uid"]))
						effects.append({"type": "small_nova", "pos": np, "radius": 30.0 * area_mult, "t": 0.0, "life": 0.22, "color": p["color"]})
					remove = true
					break
		elif kind == "boomerang":
			if bool(p["returning"]):
				var to_p: Vector2 = player_pos - Vector2(p["pos"])
				var dist: float = to_p.length()
				if dist < 16.0:
					remove = true
				else:
					p["pos"] = Vector2(p["pos"]) + to_p / dist * float(p["speed"]) * dt
			else:
				var stepv: Vector2 = Vector2(p["vel"]) * dt
				p["pos"] = Vector2(p["pos"]) + stepv
				p["travel"] = float(p["travel"]) + stepv.length()
				if float(p["travel"]) >= float(p["max_range"]):
					p["returning"] = true
			if not remove:
				var hmap: Dictionary = p["hit_cd_map"]
				for k in hmap.keys():
					hmap[k] = float(hmap[k]) - dt
				for e in enemies:
					if float(e["hp"]) <= 0.0:
						continue
					var uid: int = int(e["uid"])
					if float(hmap.get(uid, 0.0)) > 0.0:
						continue
					if Vector2(p["pos"]).distance_to(e["pos"]) <= float(e["radius"]) + float(p["radius"]):
						hmap[uid] = 0.5
						_deal_damage(e, float(p["dmg"]), int(p["cinder"]), true)
						if not bool(p["returning"]):
							p["pierce"] = int(p.get("pierce", 0))
		else:
			var np2: Vector2 = Vector2(p["pos"]) + Vector2(p["vel"]) * dt
			p["pos"] = np2
			if np2.x < -24.0 or np2.x > D.VIEW_W + 24.0 or np2.y < D.PLAY_TOP - 30.0 or np2.y > D.PLAY_BOTTOM + 26.0:
				remove = true
			if not remove:
				var hits: Dictionary = p["hit"]
				var pierce: int = int(p["pierce"])
				for e in enemies:
					if float(e["hp"]) <= 0.0:
						continue
					var uid2: int = int(e["uid"])
					if hits.has(uid2):
						continue
					if np2.distance_to(e["pos"]) <= float(e["radius"]) + float(p["radius"]):
						_deal_damage(e, float(p["dmg"]), int(p["cinder"]), true)
						hits[uid2] = true
						if float(p["explode"]) > 0.0 and bool(p.get("evolved", false)):
							_area_damage(np2, 26.0 * area_mult, float(p["explode"]), 0, 0.0, false, uid2)
						if pierce > 0:
							pierce -= 1
							p["pierce"] = pierce
						else:
							remove = true
							break
		if remove:
			projectiles.remove_at(i)
		else:
			i += 1


func _update_zones(dt: float) -> void:
	var i := 0
	while i < zones.size():
		var z: Dictionary = zones[i]
		z["life"] = float(z["life"]) - dt
		z["tick"] = float(z["tick"]) - dt
		if float(z["tick"]) <= 0.0:
			z["tick"] = 0.34
			var hit_any := false
			for e in enemies:
				if float(e["hp"]) <= 0.0:
					continue
				if Vector2(z["pos"]).distance_to(e["pos"]) <= float(z["radius"]) + float(e["radius"]) * 0.5:
					_deal_damage(e, float(z["dmg"]), int(z["cinder"]), false)
					if bool(z["frost"]):
						e["slow_t"] = 1.1
					hit_any = true
			if hit_any:
				effects.append({"type": "zone_tick", "pos": z["pos"], "radius": float(z["radius"]), "t": 0.0, "life": 0.3, "color": z["color"]})
		if float(z["life"]) <= 0.0:
			zones.remove_at(i)
		else:
			i += 1


func _update_sigils(dt: float) -> void:
	var i := 0
	while i < sigils.size():
		var s: Dictionary = sigils[i]
		s["delay"] = float(s["delay"]) - dt
		if float(s["delay"]) <= 0.0:
			var radius: float = float(s["radius"])
			_area_damage(s["pos"], radius, float(s["dmg"]), int(s["cinder"]), 40.0, false, -1)
			effects.append({"type": "sigil_boom", "pos": s["pos"], "radius": radius, "t": 0.0, "life": 0.4, "color": s["color"], "evolved": bool(s["evolved"])})
			events.append({"type": "boom"})
			sigils.remove_at(i)
		else:
			i += 1


func _update_hazards(dt: float) -> void:
	var i := 0
	while i < hazards.size():
		var h: Dictionary = hazards[i]
		h["delay"] = float(h["delay"]) - dt
		if float(h["delay"]) <= 0.0:
			if player_pos.distance_to(h["pos"]) <= float(h["radius"]) + player_radius * 0.4:
				_hurt_player(float(h["dmg"]), h["pos"])
			effects.append({"type": "hazard_boom", "pos": h["pos"], "radius": float(h["radius"]), "t": 0.0, "life": 0.35, "color": "#e24c57"})
			hazards.remove_at(i)
		else:
			i += 1


# ---------------------------------------------------------------------------
# Damage, cinder chains and death
# ---------------------------------------------------------------------------

func _enemy_by_uid(uid: int) -> Dictionary:
	for e in enemies:
		if int(e["uid"]) == uid and float(e["hp"]) > 0.0:
			return e
	return {}


func _deal_damage(e: Dictionary, raw: float, add_cinder: int = 0, can_crit: bool = true) -> void:
	if float(e["hp"]) <= 0.0:
		return
	var dmg: float = raw * damage_mult * (1.0 + heat * 0.003)
	var crit := false
	if can_crit and rng.randf() < crit_chance:
		dmg *= 2.0
		crit = true
	dmg = max(1.0, dmg - float(e["armor"]))
	e["hp"] = float(e["hp"]) - dmg
	e["flash"] = 0.12
	damage_dealt += dmg
	if add_cinder > 0:
		e["cinder"] = min(5, int(e["cinder"]) + add_cinder)
	# Small damage popups for crits/boss hits only, to keep draws clean.
	if crit or bool(e["is_boss"]) or damage_dealt < 0.0:
		effects.append({"type": "dmg_num", "pos": Vector2(e["pos"]) + Vector2(rng.randf_range(-6, 6), -float(e["radius"]) - 5.0), "text": str(int(round(dmg))), "crit": crit, "t": 0.0, "life": 0.5})
	elif dmg >= 22.0 and effects.size() < 90:
		effects.append({"type": "dmg_num", "pos": Vector2(e["pos"]) + Vector2(rng.randf_range(-5, 5), -float(e["radius"]) - 4.0), "text": str(int(round(dmg))), "crit": false, "t": 0.0, "life": 0.42})
	if float(e["hp"]) <= 0.0:
		_kill_enemy(e)


func _area_damage(center: Vector2, radius: float, raw: float, add_cinder: int = 0, knock: float = 0.0, can_crit: bool = false, exclude_uid: int = -1) -> void:
	var targets: Array = []
	for e in enemies:
		if float(e["hp"]) <= 0.0 or int(e["uid"]) == exclude_uid:
			continue
		if center.distance_to(e["pos"]) <= radius + float(e["radius"]) * 0.45:
			targets.append(e)
	for e in targets:
		if knock > 0.0 and not bool(e["is_boss"]):
			var d: Vector2 = (Vector2(e["pos"]) - center)
			if d.length() < 0.01:
				d = Vector2.from_angle(rng.randf() * TAU)
			var k_cur: Vector2 = e["knock"]
			e["knock"] = k_cur + d.normalized() * knock
		_deal_damage(e, raw, add_cinder, can_crit)


func _kill_enemy(e: Dictionary) -> void:
	if bool(e.get("_dead", false)):
		return
	e["_dead"] = true
	kills += 1
	heat = min(100.0, heat + 4.0)
	_add_burst_energy(0.42)
	var xp_val: int = int(e["xp"])
	# Base soot scales with kill tier.
	var base_soot: float = 0.05 + float(xp_val) * 0.015
	if bool(e["is_boss"]):
		base_soot = float(e.get("soot", 20))
	elif bool(e["elite"]):
		base_soot *= 12.0
		elite_kills += 1
	run_soot += base_soot * soot_mult
	# Gems
	_spawn_gems(e["pos"], xp_val)
	# Special drops
	if bool(e["is_boss"]):
		boss_kills += 1
		pickups.append({"pos": Vector2(e["pos"]) + Vector2(-14, 0), "kind": "heart", "life": 30.0})
		pickups.append({"pos": Vector2(e["pos"]) + Vector2(14, 0), "kind": "chest", "life": 30.0})
		if boss_uid == int(e["uid"]):
			boss_alive = false
		effects.append({"type": "boss_death", "pos": e["pos"], "radius": 80.0, "t": 0.0, "life": 0.9, "color": e["color"]})
		events.append({"type": "boss_down", "name": e["name"]})
		if String(e["id"]) == "unlit_king":
			_end_run(true, "The Unlit King falls. Dawn breaks over Sablewake.")
	elif bool(e["elite"]):
		pickups.append({"pos": e["pos"], "kind": "chest", "life": 26.0})
		if rng.randf() < 0.75:
			pickups.append({"pos": Vector2(e["pos"]) + Vector2(10, 0), "kind": "heart", "life": 26.0})
	# Splitter children
	if not bool(e["is_boss"]) and String(e["id"]) == "splitter":
		for k in range(2):
			var child: Dictionary = _create_enemy("mote", Vector2(e["pos"]) + Vector2(-8 + 16 * k, 4), false, max(8.0, float(e["max_hp"]) * 0.33), true)
			child["color"] = e["color"]
			child["knock"] = Vector2(-18 + 36 * k, 12)
	# Cinder explosion queued (iterative to avoid recursion depth issues)
	if int(e["cinder"]) > 0:
		var stacks: int = int(e["cinder"])
		pending_cinder.append({"pos": e["pos"], "radius": (34.0 + 4.0 * float(stacks)) * cinder_radius_mult * area_mult, "dmg": 8.5 * float(stacks), "stacks": stacks, "uid": int(e["uid"])})
	# Small death puff
	effects.append({"type": "death_puff", "pos": e["pos"], "radius": float(e["radius"]) * (2.6 if bool(e["is_boss"]) else 1.5), "t": 0.0, "life": 0.3, "color": e["color"]})
	events.append({"type": "kill"})


func _process_pending_cinder() -> void:
	var guard := 0
	while not pending_cinder.is_empty() and guard < 120:
		guard += 1
		var c: Dictionary = pending_cinder.pop_front()
		effects.append({"type": "cinder_boom", "pos": c["pos"], "radius": c["radius"], "stacks": c["stacks"], "t": 0.0, "life": 0.38, "color": "#ff8a3d"})
		events.append({"type": "cinder"})
		_area_damage(c["pos"], float(c["radius"]), float(c["dmg"]), 1, 18.0, false, int(c["uid"]))


func _add_burst_energy(amount: float) -> void:
	if burst_charges >= burst_max:
		return
	burst_recharge += amount
	while burst_recharge >= 100.0 and burst_charges < burst_max:
		burst_recharge -= 100.0
		burst_charges += 1
	if burst_charges >= burst_max:
		burst_recharge = 0.0


func _spawn_gems(pos: Vector2, total_xp: int) -> void:
	if gems.size() >= 230:
		var g: Dictionary = gems[rng.randi_range(0, gems.size() - 1)]
		g["value"] = int(g["value"]) + total_xp
		return
	var pieces: int = 1 if total_xp < 4 else (2 if total_xp < 10 else 3)
	if bool(enemies.size() > 0) and total_xp >= 40:
		pieces = 6
	var each: float = float(total_xp) / float(pieces)
	for k in range(pieces):
		var ang: float = rng.randf() * TAU
		gems.append({"pos": Vector2(pos) + Vector2.from_angle(ang) * rng.randf_range(0.0, 10.0), "vel": Vector2.from_angle(ang) * rng.randf_range(12.0, 46.0), "value": max(1.0, each), "age": 0.0})


# ---------------------------------------------------------------------------
# Pickups, gems, XP and level-ups
# ---------------------------------------------------------------------------

func _update_pickups(dt: float) -> void:
	var i := 0
	while i < pickups.size():
		var p: Dictionary = pickups[i]
		p["life"] = float(p["life"]) - dt
		var d: Vector2 = player_pos - Vector2(p["pos"])
		var dist: float = d.length()
		if dist < magnet_radius + 26.0:
			p["pos"] = Vector2(p["pos"]) + d / max(0.01, dist) * 120.0 * dt
		if dist < 16.0:
			if String(p["kind"]) == "heart":
				player_hp = min(player_max_hp, player_hp + player_max_hp * 0.18)
				effects.append({"type": "heal", "pos": player_pos, "radius": 26.0, "t": 0.0, "life": 0.5, "color": "#ff6f87"})
				events.append({"type": "heal"})
			else:
				run_soot += 8.0 * soot_mult
				_grant_cache()
				events.append({"type": "chest"})
			pickups.remove_at(i)
			continue
		if float(p["life"]) <= 0.0:
			pickups.remove_at(i)
			continue
		i += 1


func _grant_cache() -> void:
	# Chests grant one random, legal build upgrade immediately (never an evolution card).
	var pool: Array = []
	for w in weapons:
		if not bool(w["evolved"]) and int(w["level"]) < 5:
			pool.append({"kind": "weapon_up", "weapon": w["id"]})
	if weapons.size() < D.MAX_WEAPONS:
		for wid in D.WEAPON_ORDER:
			if _can_offer_new_weapon(wid):
				pool.append({"kind": "weapon_new", "weapon": wid})
	for pid in passives.keys():
		if int(passives[pid]) < 5:
			pool.append({"kind": "passive_up", "passive": pid})
	if passives.size() < D.MAX_PASSIVES:
		for pid2 in D.PASSIVE_ORDER:
			if not passives.has(pid2):
				pool.append({"kind": "passive_new", "passive": pid2})
	if pool.is_empty():
		player_hp = min(player_max_hp, player_hp + player_max_hp * 0.12)
		return
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	# Build a minimal pick payload matching _apply_choice.
	if String(pick["kind"]) == "weapon_up":
		for w in weapons:
			if w["id"] == pick["weapon"]:
				w["level"] = min(5, int(w["level"]) + 1)
				break
	elif String(pick["kind"]) == "weapon_new":
		_add_weapon(String(pick["weapon"]), 1, false)
	elif String(pick["kind"]) == "passive_new":
		var pid3: String = String(pick["passive"])
		passives[pid3] = 1
		_recompute_stats()
	elif String(pick["kind"]) == "passive_up":
		var pid4: String = String(pick["passive"])
		passives[pid4] = min(5, int(passives.get(pid4, 0)) + 1)
		_recompute_stats()


func _update_gems(dt: float) -> void:
	var i := 0
	while i < gems.size():
		var g: Dictionary = gems[i]
		g["age"] = float(g["age"]) + dt
		var d: Vector2 = player_pos - Vector2(g["pos"])
		var dist: float = d.length()
		if dist < magnet_radius or (float(g["age"]) < 0.22 and dist < magnet_radius * 1.2):
			# Pull speed accelerates as gem gets closer.
			var pull: float = max(150.0, 260.0 - dist * 1.2)
			g["pos"] = Vector2(g["pos"]) + d / max(0.01, dist) * pull * dt
		elif float(g["age"]) > 4.5:
			# Uncollected embers slowly find their way home so kiting never wastes a kill.
			var seek: float = min(165.0, 58.0 + float(g["age"]) * 5.0)
			g["pos"] = Vector2(g["pos"]) + d / max(0.01, dist) * seek * dt
		else:
			g["pos"] = Vector2(g["pos"]) + Vector2(g["vel"]) * dt
			g["vel"] = Vector2(g["vel"]) * max(0.0, 1.0 - dt * 5.0)
		d = player_pos - Vector2(g["pos"])
		dist = d.length()
		if dist < 12.0:
			_add_xp(int(round(float(g["value"]))))
			gems.remove_at(i)
			continue
		i += 1


func _add_xp(amount: int) -> void:
	if amount <= 0 or finished:
		return
	var gained: float = float(amount) * xp_mult
	xp += int(round(gained))
	while xp >= xp_next and pending_levels < 4:
		xp -= xp_next
		level = min(D.LEVEL_CAP, level + 1)
		pending_levels += 1
		xp_next = int(8.0 + float(level - 1) * 4.0 + float(level - 1) * float(level - 1) * 0.18)
		events.append({"type": "levelup", "level": level})
		effects.append({"type": "levelup", "pos": player_pos, "radius": 60.0, "t": 0.0, "life": 0.5, "color": "#ffc857"})
		if level >= D.LEVEL_CAP:
			xp = 0
			break
	if pending_levels > 0 and pending_choices.is_empty():
		_roll_choices()


# ---------------------------------------------------------------------------
# Effects + simulation helper
# ---------------------------------------------------------------------------

func _update_effects(dt: float) -> void:
	var i := 0
	while i < effects.size():
		var ef: Dictionary = effects[i]
		ef["t"] = float(ef["t"]) + dt
		if float(ef["t"]) >= float(ef["life"]):
			effects.remove_at(i)
		else:
			i += 1
	if effects.size() > 150:
		effects = effects.slice(effects.size() - 150, effects.size())


func pop_events() -> Array:
	var out := events.duplicate()
	events.clear()
	return out


## Runs the simulation without rendering. Used by balance tests and demo posing.
func simulate(seconds: float, move: Vector2 = Vector2.ZERO, auto_pick: bool = true) -> void:
	var elapsed := 0.0
	var dt := 1.0 / 30.0
	while elapsed < seconds and not finished:
		if pending_levels > 0:
			if auto_pick:
				var cid := pick_auto_choice()
				if cid == "" or not choose_upgrade(cid):
					pending_levels = 0
					pending_choices.clear()
			else:
				break
		if move == Vector2.ZERO and burst_charges > 0:
			var crowd := 0
			for e2 in enemies:
				if float(e2["hp"]) > 0.0 and player_pos.distance_to(e2["pos"]) < 84.0:
					crowd += 1
			if crowd >= 5 or (player_hp < player_max_hp * 0.52 and crowd >= 2):
				use_burst()
		var dir: Vector2 = move if move != Vector2.ZERO else _bot_dir()
		step(dt, dir)
		elapsed += dt


## A competent-enough kiting bot for deterministic balance simulation and capture posing.
func _bot_dir() -> Vector2:
	# 1) Repel from the weighted crowd around us (gradient handles encirclement).
	var away := Vector2.ZERO
	var near_count := 0
	for e in enemies:
		if float(e["hp"]) <= 0.0:
			continue
		var d: Vector2 = player_pos - Vector2(e["pos"])
		var dl: float = d.length()
		if dl < 88.0 and dl > 0.01:
			var weight: float = (88.0 - dl) / 88.0
			if bool(e["is_boss"]):
				weight *= 1.7
			away += d / dl * weight
			if dl < 64.0:
				near_count += 1
	if near_count > 0 or away.length() > 0.55:
		var fdir: Vector2 = away.normalized()
		if fdir.length() < 0.01:
			fdir = Vector2.from_angle(time * 2.0)
		# Slide along the arena edge instead of pinning in a corner.
		if player_pos.x < D.PLAY_LEFT + 46.0 and fdir.x < 0.0:
			fdir.x = 0.45
		if player_pos.x > D.PLAY_RIGHT - 46.0 and fdir.x > 0.0:
			fdir.x = -0.45
		if player_pos.y < D.PLAY_TOP + 52.0 and fdir.y < 0.0:
			fdir.y = 0.45
		if player_pos.y > D.PLAY_BOTTOM - 52.0 and fdir.y > 0.0:
			fdir.y = -0.45
		return fdir.normalized()
	# 1b) Grab helpful drops (hearts when hurt, caches always) before sweeping gems.
	for p in pickups:
		var pd: float = player_pos.distance_to(p["pos"])
		if pd < 132.0 and (String(p["kind"]) == "chest" or (String(p["kind"]) == "heart" and player_hp < player_max_hp * 0.78)):
			return (Vector2(p["pos"]) - player_pos).normalized()
	# 2) Sweep toward the nearest uncollected gem
	var best_g: Vector2 = Vector2.ZERO
	var best_gd: float = 155.0
	for g in gems:
		var gd: float = player_pos.distance_to(g["pos"])
		if gd < best_gd:
			best_gd = gd
			best_g = g["pos"]
	if best_gd < 155.0:
		return (best_g - player_pos).normalized()
	# 3) Otherwise circle the nave at a comfortable radius.
	var center := Vector2(D.VIEW_W * 0.5, D.VIEW_H * 0.55)
	var to_center: Vector2 = center - player_pos
	var radial: float = to_center.length()
	var tangent: Vector2 = Vector2(-to_center.y, to_center.x).normalized()
	var corr: Vector2 = to_center.normalized() * clampf((radial - 92.0) / 55.0, -1.0, 1.0)
	return (tangent + corr).normalized()


## Test / capture helper: advance the run to a specific time while auto-picking.
func fast_forward(target_time: float) -> void:
	var guard := 0
	while time < target_time and not finished and guard < 30000:
		guard += 1
		if pending_levels > 0:
			var cid := pick_auto_choice()
			if cid == "" or not choose_upgrade(cid):
				pending_levels = 0
				pending_choices.clear()
		step(1.0 / 30.0, _bot_dir())


func debug_add_weapon(id: String, lvl: int = 5, evolved: bool = false) -> void:
	_add_weapon(id, lvl, evolved)


func debug_add_passive(id: String, lvl: int = 3) -> void:
	passives[id] = lvl
	_recompute_stats()


func debug_spawn_enemy(id: String, pos: Vector2, elite: bool = false) -> void:
	_create_enemy(id, pos, elite)


func debug_force_levelup() -> void:
	pending_levels = 1
	_roll_choices()