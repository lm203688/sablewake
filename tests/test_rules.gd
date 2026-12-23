extends SceneTree
## Rules + content + save tests. Runs headless.

const D = preload("res://scripts/data.gd")
const EngineScript = preload("res://scripts/engine.gd")
const SaveScript = preload("res://scripts/save.gd")

var checks := 0
var failures := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("  FAIL: " + msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("== Sablewake rules tests ==")
	_test_content()
	_test_weapon_stats()
	_test_combat_basics()
	_test_evolution()
	_test_cinder_chain()
	_test_boss_and_victory()
	_test_daily_and_meta()
	_test_save()
	_test_soak_and_balance()
	print("RULES %s: %d checks, %d failures" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(0 if failures == 0 else 1)


func _test_content() -> void:
	print("- content integrity")
	check(D.WEAPON_ORDER.size() == 10, "10 weapons in order")
	check(D.WEAPONS.size() == 20, "10 base + 10 evolved weapons")
	for wid in D.WEAPON_ORDER:
		var w: Dictionary = D.WEAPONS[wid]
		check(w.has("evo") and w.has("pair"), wid + " has evolution pair")
		var evo: String = String(w["evo"])
		check(D.WEAPONS.has(evo), wid + " evolution exists")
		check(bool(D.WEAPONS[evo].get("evolved", false)), evo + " marked evolved")
		check(D.PASSIVES.has(w["pair"]), wid + " pair exists")
		check(w["count_by"].size() == 5, wid + " has 5 level counts")
		check(float(w["dmg"]) > 0.0 and float(w["cd"]) > 0.0, wid + " positive stats")
	check(D.PASSIVE_ORDER.size() == 10 and D.PASSIVES.size() == 10, "10 passives")
	check(D.CHARACTERS.size() == 5 and D.CHARACTER_ORDER.size() == 5, "5 characters")
	for cid in D.CHARACTER_ORDER:
		var ch: Dictionary = D.CHARACTERS[cid]
		check(D.WEAPONS.has(ch["starter"]), cid + " starter weapon exists")
	check(D.ENEMY_DEFS.size() == 10, "10 enemy types")
	check(D.BOSS_DEFS.size() == 4 and D.BOSS_ORDER.size() == 4, "4 bosses")
	check(D.BOSS_TIMES.size() == 4 and D.BOSS_TIMES[3] < D.RUN_DURATION, "four bell times inside run")
	check(D.THREATS.size() == 3, "3 threat tiers")
	check(D.META_ORDER.size() == 6 and D.META_COSTS.size() == 5, "meta grid 6x5")
	check(D.LEVEL_CAP >= 40, "level cap generous")
	check(D.HELP_PAGES.size() == 4, "4 help pages")
	for wid2 in D.WEAPONS.keys():
		var evo2: Dictionary = D.WEAPONS[wid2]
		check(evo2.has("name") and evo2.has("desc") and evo2.has("kind"), "weapon metadata " + wid2)
	# All colors parse.
	for key in D.PALETTE.keys():
		check(Color(String(D.PALETTE[key])).a > 0.9, "palette color " + key)


func _test_weapon_stats() -> void:
	print("- weapon stats")
	var eng = EngineScript.new()
	eng.start_run("wren", "cinder", 12345)
	eng.debug_add_weapon("cinder_bolt", 5)
	var w0: Dictionary = eng.weapons[0]
	var s1: Dictionary = eng._weapon_stats(w0)
	check(is_equal_approx(float(s1["dmg"]), 34.0), "cinder bolt lvl5 dmg 14+4*5=34")
	check(int(s1["count"]) == 3, "cinder bolt lvl5 count 3")
	check(int(s1["cinder"]) == 1, "cinder bolt applies cinder")
	# Pinion at 5 adds projectile; passive area/damage are applied at runtime.
	eng.debug_add_passive("pinion_charm", 5)
	s1 = eng._weapon_stats(w0)
	check(int(s1["count"]) == 4, "pinion charm lvl5 adds +1 projectile")
	eng.debug_add_passive("bellows", 5)
	check(is_equal_approx(eng.damage_mult, 1.40), "wren damage with bellows 5 = 1.40")
	check(is_equal_approx(eng.area_mult, 1.10), "wren base area 1.10")
	eng.debug_add_passive("wax_seal", 5)
	check(is_equal_approx(eng.area_mult, 1.10 * 1.45), "wax seal adds 45% area")
	eng.debug_add_passive("storm_coil", 5)
	check(is_equal_approx(eng.cooldown_mult, pow(0.94, 5)), "storm coil cooldown multiplier")
	eng.debug_add_passive("reliquary", 5)
	check(is_equal_approx(eng.crit_chance, 0.35), "reliquary lvl5 crit 35%")
	check(eng.soot_mult > 1.3, "reliquary boosts soot")
	# Every evolved weapon must be stronger than its base in raw stats.
	for wid in D.WEAPON_ORDER:
		var base: Dictionary = D.WEAPONS[wid]
		var evo: Dictionary = D.WEAPONS[base["evo"]]
		check(float(evo["dmg"]) > float(base["dmg"]) + float(base["dmg_l"]) * 4.0 or int(evo["count_by"][0]) > int(base["count_by"][0]) or float(evo.get("radius", 0.0)) > float(base.get("radius", 0.0)), wid + " evo upgrades something")
	# Weapon slots cap at 6
	var eng2 = EngineScript.new()
	eng2.start_run("wren", "cinder", 99)
	for i in range(6):
		eng2.debug_add_weapon(D.WEAPON_ORDER[i], 1)
	eng2.debug_force_levelup()
	var choices: Array = eng2.get_choices()
	check(choices.size() == 3, "three level-up choices")
	for c in choices:
		check(not (String(c["kind"]) == "weapon_new" and not eng2._has_weapon(c["weapon"])), "no new weapon offered when 6 owned")


func _test_combat_basics() -> void:
	print("- combat basics")
	var eng = EngineScript.new()
	eng.start_run("wren", "cinder", 777)
	eng.invuln = 0.0
	eng.debug_spawn_enemy("husk", eng.player_pos + Vector2(22, 0))
	var before_kills: int = eng.kills
	eng.weapons[0]["cd"] = 0.01
	eng.step(1.0 / 60.0, Vector2.ZERO)
	check(eng.projectiles.size() >= 1, "cinder bolt fires a projectile")
	# Put an enemy directly in front and force a hit.
	eng.projectiles.clear()
	eng.enemies.clear()
	eng.enemies.append(eng._create_enemy("husk", eng.player_pos + Vector2(30, 0), false, 5.0))
	eng.weapons[0]["cd"] = 0.01
	eng.step(1.0 / 60.0, Vector2.ZERO)
	for i in range(30):
		eng.step(1.0 / 60.0, Vector2.ZERO)
	check(eng.damage_dealt > 0.0, "bolt damages an enemy")
	# Movement clamps inside the playfield.
	eng.enemies.clear()
	eng.player_pos = Vector2(180, 360)
	for i in range(600):
		eng.step(1.0 / 60.0, Vector2(1, 0))
	check(eng.player_pos.x <= D.PLAY_RIGHT - eng.player_radius + 0.01, "player clamped right")
	for i in range(600):
		eng.step(1.0 / 60.0, Vector2(0, 1))
	check(eng.player_pos.y <= D.PLAY_BOTTOM - eng.player_radius + 0.01, "player clamped bottom")
	# Burst consumes a charge, deals damage, refunds invulnerability.
	eng.pending_levels = 0
	eng.pending_choices.clear()
	eng.player_pos = Vector2(180, 360)
	eng.enemies.clear()
	eng.debug_spawn_enemy("husk", Vector2(200, 360))
	var old_hp: float = eng.enemies[0]["hp"]
	eng.burst_charges = 3
	check(eng.use_burst(), "burst can be used with charge")
	check(eng.burst_charges == 2, "burst spends a charge")
	check(float(eng.enemies[0]["hp"]) < old_hp, "burst damages nearby enemy")
	check(eng.invuln > 0.5, "burst grants invulnerability")
	eng.burst_charges = 0
	check(not eng.use_burst(), "burst cannot be used with no charge")
	# XP -> level up -> pending choice -> choose.
	eng.enemies.clear()
	eng._add_xp(100)
	check(eng.pending_levels >= 1 and eng.level >= 2, "xp causes level-up")
	check(eng.get_choices().size() == 3, "level-up offers 3 cards")
	var cid: String = eng.pick_auto_choice()
	check(cid != "" and eng.choose_upgrade(cid), "auto choice is accepted")
	check(eng.get_choices().size() == 3, "another card offered while pending levels remain")
	while eng.pending_levels > 0:
		var c2: String = eng.pick_auto_choice()
		check(eng.choose_upgrade(c2), "pending level pick accepted")
	check(eng.pending_levels == 0, "all pending levels resolved")
	# Damage reduction armor.
	var eng3 = EngineScript.new()
	eng3.start_run("ione", "cinder", 22)
	eng3.invuln = 0.0
	eng3.player_hp = 100.0
	eng3._hurt_player(10.0, Vector2.ZERO)
	check(is_equal_approx(100.0 - eng3.player_hp, 8.0), "Sister Ione armor 2 reduces 10 to 8")


func _test_evolution() -> void:
	print("- evolution flow")
	var eng = EngineScript.new()
	eng.start_run("wren", "cinder", 555)
	eng.debug_add_weapon("cinder_bolt", 5)
	eng.debug_add_passive("bellows", 3)
	eng.pending_levels = 1
	eng.pending_choices.clear()
	eng.debug_force_levelup()
	var choices: Array = eng.get_choices()
	var found_evo := false
	for c in choices:
		if String(c["id"]) == "evolve:sunlance":
			found_evo = true
	check(found_evo, "awaken card offered with weapon lvl5 + pair lvl3")
	check(eng.choose_upgrade("evolve:sunlance"), "awaken choice accepted")
	check(eng._has_weapon("sunlance"), "weapon transformed to Sunlance")
	check(not eng._has_weapon("cinder_bolt"), "base weapon removed")
	check(eng.awakened_count == 1, "awakened count incremented")
	# Cannot evolve without pair 3.
	var eng2 = EngineScript.new()
	eng2.start_run("wren", "cinder", 556)
	eng2.debug_add_weapon("halo_blades", 5)
	eng2.debug_add_passive("wax_seal", 2)
	eng2.debug_force_levelup()
	for c in eng2.get_choices():
		check(String(c["kind"]) != "evolve", "no evolution at pair level 2")
	# All ten evolution pairings are reachable and executable.
	for wid in D.WEAPON_ORDER:
		var e3 = EngineScript.new()
		e3.start_run("wren", "cinder", 600 + int(wid.hash() % 1000))
		e3.debug_add_weapon(wid, 5)
		var pair: String = String(D.WEAPONS[wid]["pair"])
		e3.debug_add_passive(pair, 3)
		e3.debug_force_levelup()
		var evo_id: String = String(D.WEAPONS[wid]["evo"])
		check(e3.choose_upgrade("evolve:" + evo_id), "can choose evolution " + evo_id)
		# Fire the evolved weapon once against a target.
		e3.damage_dealt = 0.0
		e3.enemies.clear()
		e3.debug_spawn_enemy("bloat", e3.player_pos + Vector2(24, 0))
		for w in e3.weapons:
			w["cd"] = 0.01
		for i in range(12):
			e3.step(1.0 / 60.0, Vector2.ZERO)
		check(e3.damage_dealt > 0.0, evo_id + " deals damage")


func _test_cinder_chain() -> void:
	print("- cinder chain")
	var eng = EngineScript.new()
	eng.start_run("wren", "cinder", 4242)
	eng.weapons.clear()  # isolate cinder mechanics
	eng.enemies.clear()
	eng.player_pos = Vector2(80, 300)
	var a: Dictionary = eng._create_enemy("mote", Vector2(180, 300), false, 5.0)
	a["cinder"] = 2
	var b: Dictionary = eng._create_enemy("mote", Vector2(196, 300), false, 24.0)
	var far: Dictionary = eng._create_enemy("mote", Vector2(330, 560), false, 24.0)
	eng._deal_damage(a, 100.0, 0, false)
	eng._process_pending_cinder()
	check(eng.kills >= 1, "first enemy dies")
	check(float(b["hp"]) < float(b["max_hp"]), "cinder explosion damages neighbour")
	check(int(b["cinder"]) >= 1, "explosion spreads cinder to neighbour")
	check(is_equal_approx(float(far["hp"]), float(far["max_hp"])), "explosion respects radius limit")
	# A chain reaction kills the neighbour if it was marked with cinder.
	var eng2 = EngineScript.new()
	eng2.start_run("wren", "cinder", 4243)
	eng2.weapons.clear()
	eng2.enemies.clear()
	var x: Dictionary = eng2._create_enemy("mote", Vector2(180, 300), false, 1.0)
	x["cinder"] = 2
	var y: Dictionary = eng2._create_enemy("mote", Vector2(195, 300), false, 1.0)
	y["cinder"] = 2
	var z: Dictionary = eng2._create_enemy("mote", Vector2(210, 300), false, 40.0)
	eng2._deal_damage(x, 100.0, 0, false)
	eng2._process_pending_cinder()
	check(eng2.kills >= 2, "cinder detonates a second marked enemy")
	check(float(z["hp"]) < float(z["max_hp"]), "chain reaches third enemy")
	# The Unlit has +25% cinder radius.
	var e3 = EngineScript.new()
	e3.start_run("unlit", "cinder", 4244)
	check(is_equal_approx(e3.cinder_radius_mult, 1.25), "The Unlit cinder radius 1.25")
	# Compare explosion radius by damage falloff boundary.
	var e4 = EngineScript.new()
	e4.start_run("wren", "cinder", 4245)
	e4.weapons.clear()
	e4.enemies.clear()
	var src: Dictionary = e4._create_enemy("mote", Vector2(100, 300), false, 1.0)
	src["cinder"] = 3
	var edge: Dictionary = e4._create_enemy("mote", Vector2(100 + 46.0, 300), false, 500.0)
	e4._deal_damage(src, 100.0, 0, false)
	e4._process_pending_cinder()
	check(float(edge["hp"]) < float(edge["max_hp"]), "base cinder radius reaches 46px for 3 stacks")
	var e5 = EngineScript.new()
	e5.start_run("unlit", "cinder", 4246)
	e5.weapons.clear()
	e5.enemies.clear()
	var src2: Dictionary = e5._create_enemy("mote", Vector2(100, 300), false, 1.0)
	src2["cinder"] = 3
	var edge2: Dictionary = e5._create_enemy("mote", Vector2(100 + 52.0, 300), false, 500.0)
	e5._deal_damage(src2, 100.0, 0, false)
	e5._process_pending_cinder()
	check(float(edge2["hp"]) < float(edge2["max_hp"]), "Unlit cinder radius reaches 52px")


func _test_boss_and_victory() -> void:
	print("- bosses and victory")
	var eng = EngineScript.new()
	eng.start_run("wren", "cinder", 8888)
	check(eng.next_boss_index == 0, "no boss at start")
	# Jump time to first bell while keeping player safe.
	eng.time = 89.9
	eng.invuln = 999.0
	eng.step(0.2, Vector2.ZERO)
	# The boss spawn is checked at start of wave update; step advances time first.
	if not eng.boss_alive:
		eng.time = 90.0
		eng.step(0.02, Vector2.ZERO)
	check(eng.boss_alive, "first boss spawns at 90s")
	check(eng.boss_name == "The Hollow Choir", "first boss name")
	check(eng.next_boss_index == 1, "boss index advanced")
	# Directly kill final boss -> victory.
	var eng2 = EngineScript.new()
	eng2.start_run("wren", "cinder", 8889)
	eng2.invuln = 999.0
	eng2._spawn_boss("unlit_king")
	eng2.final_boss_spawned = true
	check(eng2.boss_alive, "final boss alive")
	var boss: Dictionary = eng2._enemy_by_uid(eng2.boss_uid)
	check(not boss.is_empty(), "final boss entity exists")
	eng2._deal_damage(boss, 999999.0, 0, false)
	check(eng2.finished and eng2.victory, "killing Unlit King wins run")
	check(eng2.get_score() > 5000, "victory score bonus applied")
	var sum: Dictionary = eng2.get_summary()
	check(sum.has("victory") and bool(sum["victory"]), "summary records victory")
	# Player death ends run as defeat.
	var eng3 = EngineScript.new()
	eng3.start_run("wren", "cinder", 8890)
	eng3.invuln = 0.0
	eng3._hurt_player(1000.0, Vector2.ZERO)
	check(eng3.finished and not eng3.victory, "lethal damage ends run as defeat")
	# All bosses can be spawned, have abilities, and drop loot on death.
	for bid in D.BOSS_ORDER:
		var e4 = EngineScript.new()
		e4.start_run("wren", "cinder", 9000 + int(bid.hash() % 500))
		e4.invuln = 999.0
		e4._spawn_boss(bid)
		check(e4.boss_alive and e4.boss_name == D.BOSS_DEFS[bid]["name"], "boss spawns " + bid)
		var b: Dictionary = e4._enemy_by_uid(e4.boss_uid)
		check(b["abilities"].size() >= 2, bid + " has boss abilities")
		e4._deal_damage(b, 9999999.0, 0, false)
		check(e4.boss_kills == 1 and e4.pickups.size() >= 2, bid + " drops pickups")
		check(e4.boss_alive == false, bid + " clears boss flag")


func _test_daily_and_meta() -> void:
	print("- daily and meta")
	var eng = EngineScript.new()
	eng.start_run("ione", "eclipse", 20261223, "daily", {"kindling": 5, "pace": 5})
	check(eng.character_id == "wren" and eng.threat_id == "cinder", "daily locks Wren + Cinder")
	check(eng.meta_levels.is_empty(), "daily ignores meta rites")
	check(is_equal_approx(eng.damage_mult, 1.0), "daily has no meta damage")
	# Determinism: same seed + same inputs -> same state.
	var a = EngineScript.new()
	a.start_run("wren", "cinder", 31337)
	a.simulate(20.0, Vector2.ZERO, true)
	var b = EngineScript.new()
	b.start_run("wren", "cinder", 31337)
	b.simulate(20.0, Vector2.ZERO, true)
	check(a.kills == b.kills and a.level == b.level and int(a.time * 60) == int(b.time * 60), "same seed/input deterministic")
	check(abs(a.player_pos.x - b.player_pos.x) < 0.001 and abs(a.damage_dealt - b.damage_dealt) < 0.01, "deterministic positions/damage")
	# Different seed diverges.
	var c = EngineScript.new()
	c.start_run("wren", "cinder", 31338)
	c.simulate(20.0, Vector2.ZERO, true)
	check(abs(a.player_pos.x - c.player_pos.x) > 0.001 or abs(a.damage_dealt - c.damage_dealt) > 0.01, "different seed diverges")
	# Threat scaling
	var t0 = EngineScript.new()
	t0.start_run("wren", "cinder", 1)
	var t2 = EngineScript.new()
	t2.start_run("wren", "eclipse", 1)
	check(t2.soot_mult > t0.soot_mult, "eclipse increases soot")
	check(t2.enemies.is_empty(), "no enemies before first step")
	# Character differences
	var mara = EngineScript.new()
	mara.start_run("mara", "cinder", 1)
	check(is_equal_approx(mara.damage_mult, 1.18), "Mara +18% damage")
	check(mara.player_max_hp < 100.0, "Mara -10% health")
	var tob = EngineScript.new()
	tob.start_run("tobias", "cinder", 1)
	check(is_equal_approx(tob.cooldown_mult, 0.86), "Tobias -14% cooldown")
	check(tob._has_weapon("chain_spark"), "Tobias starts Chain Spark")
	var uni = EngineScript.new()
	uni.start_run("unlit", "cinder", 1)
	check(uni.burst_max == 4, "Unlit gets +1 burst charge")
	check(uni._has_weapon("grave_sigil"), "Unlit starts Grave Sigil")


func _test_save() -> void:
	print("- save and unlocks")
	var tmp := "/tmp/sablewake_test_save.json"
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	var s = SaveScript.new(tmp)
	check(s.data["soot"] == 0 and s.character_unlocked("wren"), "fresh save defaults")
	check(not s.character_unlocked("mara"), "Mara locked initially")
	s.data["soot"] = 100
	check(s.buy_meta("kindling"), "buy kindling rite")
	check(s.meta_level("kindling") == 1 and s.data["soot"] == 75, "rite costs 25 soot")
	check(s.buy_meta("kindling") and s.data["soot"] == 20 and s.meta_level("kindling") == 2, "second kindling rite deducts 55")
	var before: int = int(s.data["soot"])
	var sum := {
		"victory": false, "mode": "vigil", "time": 190.0, "kills": 120, "level": 11,
		"soot": 40, "score": 4000, "damage": 5000, "weapons": [], "weapon_ids": ["cinder_bolt"],
		"passive_ids": ["bellows"], "awakened": 0, "boss_kills": 0, "character": "wren",
	}
	var res: Dictionary = s.record_run(sum)
	check(int(s.data["soot"]) == before + 40, "run adds soot")
	check(s.character_unlocked("mara"), "3:00 survive unlocks Mara")
	check(s.data["compendium"].has("cinder_bolt") and s.data["compendium"].has("bellows"), "compendium records build")
	check(int(s.data["best"]["score"]) == 4000, "best score updated")
	# evolution unlock
	sum["time"] = 120.0
	sum["awakened"] = 1
	sum["soot"] = 0
	res = s.record_run(sum)
	check(s.character_unlocked("tobias"), "first awakening unlocks Tobias")
	sum = sum.duplicate(true)
	sum["victory"] = true
	sum["time"] = 400.0
	sum["awakened"] = 0
	sum["soot"] = 0
	res = s.record_run(sum)
	check(s.character_unlocked("ione"), "6:00 survive unlocks Sister Ione")
	check(s.character_unlocked("unlit"), "victory unlocks The Unlit")
	# Daily streak logic
	sum = sum.duplicate(true)
	sum["mode"] = "daily"
	sum["victory"] = false
	sum["time"] = 100.0
	sum["score"] = 1234
	sum["soot"] = 10
	s.record_run(sum, "2026-12-23", "2026-12-22")
	check(int(s.data["daily"]["streak"]) == 1, "first daily sets streak 1")
	s.record_run(sum, "2026-12-23", "2026-12-22")
	check(int(s.data["daily"]["streak"]) == 1, "same-day replay does not double streak")
	s.record_run(sum, "2026-12-24", "2026-12-23")
	check(int(s.data["daily"]["streak"]) == 2, "consecutive day increments streak")
	# Persistence
	var s2 = SaveScript.new(tmp)
	check(s2.meta_level("kindling") == 2, "meta persists")
	check(s2.character_unlocked("mara") and s2.character_unlocked("unlit"), "unlocks persist")
	check(int(s2.data["daily"]["streak"]) == 2, "daily streak persists")
	# Corrupt file recovery
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string("{not valid json")
	f.close()
	var s3 = SaveScript.new(tmp)
	check(s3.data["soot"] == 0 and s3.character_unlocked("wren"), "corrupt save falls back safely")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)


func _test_soak_and_balance() -> void:
	print("- soak and balance simulation")
	# 30s smoke across every character and threat with movement and auto-picks.
	for cid in D.CHARACTER_ORDER:
		for th in D.THREATS:
			var e = EngineScript.new()
			e.start_run(cid, String(th["id"]), 5000 + int(th["id"].hash() % 97) + int(cid.hash() % 31))
			e.simulate(30.0, Vector2.ZERO, true)
			check(not e.finished or e.victory or e.time > 1.0, "%s/%s 30s runs cleanly" % [cid, th["id"]])
			check(e.enemies.size() <= D.MAX_ENEMIES + 10, "%s/%s enemy cap respected" % [cid, th["id"]])
			check(e.projectiles.size() <= 140 and e.enemy_shots.size() <= 130, "%s/%s projectile caps respected" % [cid, th["id"]])
	# Full-run simulation for baseline Wren/Cinder with an auto-pick bot.
	for i in range(3):
		var e2 = EngineScript.new()
		e2.start_run("wren", "cinder", 7000 + i)
		e2.simulate(560.0, Vector2.ZERO, true)
		print("  sim %d: t=%.1f victory=%s kills=%d level=%d awakened=%d bosses=%d hp=%.0f dmg=%.0f soot=%d score=%d" % [i, e2.time, str(e2.victory), e2.kills, e2.level, e2.awakened_count, e2.boss_kills, e2.player_hp, e2.damage_dealt, int(e2.run_soot), e2.get_score()])
		check(e2.time > 60.0, "baseline bot survives past 1 minute (sim %d)" % i)
		check(e2.level >= 8, "baseline bot levels up meaningfully")
		if e2.finished and not e2.victory:
			check(e2.time >= 90.0, "bot reaches first boss before dying")
	# Victory must be achievable by a reasonable bot (retry up to 4 seeds).
	var won := false
	for i in range(4):
		var e3 = EngineScript.new()
		e3.start_run("wren", "cinder", 9100 + i)
		e3.simulate(560.0, Vector2.ZERO, true)
		if e3.victory:
			won = true
			break
	check(won, "auto-pick bot can achieve victory on Cinder within 4 seeds")
	# No infinite loops / state corruption when idle for a long time on Flame.
	var e4 = EngineScript.new()
	e4.start_run("wren", "flame", 123)
	e4.simulate(120.0, Vector2.ZERO, true)
	check(e4.time > 0.0, "flame sim progressed")