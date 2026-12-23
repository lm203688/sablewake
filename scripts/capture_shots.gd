extends SceneTree
## Deterministic screenshot driver for Sablewake.
## Run under xvfb: SABLE_SHOT_DIR=... godot --path . --resolution 360x640 --script scripts/capture_shots.gd -- --capture

const D = preload("res://scripts/data.gd")
const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var shot_count := 0
var save_path := "/tmp/sablewake_capture_save.json"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(filename: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir.path_join(filename)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("failed to save " + path)
	else:
		shot_count += 1
		print("shot ", filename, " ", img.get_width(), "x", img.get_height())


func _seed_fixture() -> void:
	var sv = main.save
	sv.data["soot"] = 286
	sv.data["meta"] = {"kindling": 2, "pace": 1, "vitality": 2, "greed": 1, "grace": 1, "fortune": 1}
	sv.data["unlocked"] = ["wren", "mara", "tobias", "ione"]
	sv.data["achievements"] = {"survive_180": true, "survive_360": true, "evolve_once": true, "defeat_unlit_king": false}
	sv.data["best"] = {"time": 439.0, "score": 34570, "kills": 5082, "victories": 3}
	sv.data["best_by_character"] = {
		"wren": {"score": 34570, "time": 439.0, "victory": true},
		"mara": {"score": 28140, "time": 421.0, "victory": false},
		"tobias": {"score": 24980, "time": 402.0, "victory": false},
		"ione": {"score": 19320, "time": 366.0, "victory": false},
	}
	sv.data["daily"] = {"last_date": main.daily_date, "streak": 4, "best": 31240, "best_date": main.daily_date, "plays": 7}
	sv.data["totals"] = {"runs": 14, "kills": 21874, "victories": 3, "awakened": 11, "bosses": 23}
	sv.data["seen_help"] = true
	sv.data["compendium"] = ["cinder_bolt", "sunlance", "halo_blades", "eclipse_crown", "chain_spark", "thorn_hymn", "candle_fan", "bellows", "wax_seal", "wide_veil", "storm_coil", "iron_rosary", "tallow_heart"]
	sv.save()
	main.refresh_daily()


func _pose_combat(seed_v: int, char_id: String, threat_id: String, target_t: float, with_burst: bool = false, with_cinder: bool = false) -> void:
	main.debug_seed = seed_v
	main._start_run(char_id, threat_id, "vigil")
	var e: GameEngine = main.engine
	e.simulate(target_t, Vector2.ZERO, true)
	e.pending_levels = 0
	e.pending_choices.clear()
	main._process_events()
	main.banner_t = 0.0
	if with_burst and not e.finished:
		e.pending_levels = 0
		e.use_burst()
		main._process_events()
		main.banner_t = 0.0
	if with_cinder and not e.finished:
		# Pose active cinder detonations, frost zones and a lightning chain at real enemy positions.
		var centers: Array = []
		for en in e.enemies:
			if float(en["hp"]) > 0.0 and centers.size() < 5:
				centers.append(Vector2(en["pos"]))
		if centers.is_empty():
			centers = [e.player_pos + Vector2(40, -30), e.player_pos + Vector2(-50, 20)]
		for i in range(centers.size()):
			var c: Vector2 = centers[i]
			e.effects.append({"type": "cinder_boom", "pos": c, "radius": 52.0 + 6.0 * float(i), "stacks": 4, "t": 0.07 + 0.02 * float(i), "life": 0.38, "color": "#ff8a3d"})
			if i % 2 == 0:
				e.effects.append({"type": "dmg_num", "pos": c + Vector2(4, -12), "text": str(31 + i * 9), "crit": i == 0, "t": 0.08, "life": 0.55, "color": "#ffe08a"})
		for en in e.enemies:
			if float(en["hp"]) > 0.0 and float(en["pos"].distance_to(e.player_pos)) < 120.0:
				en["cinder"] = max(int(en["cinder"]), 2)
				if int(centers.size()) % 2 == 0:
					en["slow_t"] = 1.0
		var pts: Array = [e.player_pos]
		for c2 in centers:
			if pts.size() < 4:
				pts.append(c2)
		e.effects.append({"type": "chain", "pts": pts, "t": 0.07, "life": 0.22, "color": "#7dd3fc", "evolved": true})
		if e.zones.is_empty():
			e.zones.append({"pos": e.player_pos + Vector2(28, -26), "radius": 42.0, "life": 2.4, "max_life": 3.5, "tick": 0.12, "dmg": 6.0, "cinder": 0, "frost": true, "color": "#93e7ff"})
	e.player_hp = max(e.player_hp, e.player_max_hp * 0.62)
	main.field_view.engine = e
	main.field_view.queue_redraw()
	main.hud_view.queue_redraw()


func _run() -> void:
	out_dir = OS.get_environment("SABLE_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	var scene: PackedScene = load("res://scenes/Sablewake.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	main.debug_seed = 7001
	root.add_child(main)
	await _frames(4)
	_seed_fixture()

	# 01 — title
	main.selected_char = "wren"
	main.selected_threat = "cinder"
	main._goto("title")
	await _frames(4)
	await _shot("01_title.png")

	# 02 — lamplighters
	main.selected_char = "mara"
	main.selected_threat = "flame"
	main._goto("prepare")
	await _frames(3)
	await _shot("02_lamplighters.png")

	# 03 — combat early, act I
	_pose_combat(7001, "wren", "cinder", 96.0)
	await _frames(3)
	await _shot("03_combat_early.png")

	# 04 — cinder chain mid-run
	_pose_combat(7001, "wren", "cinder", 158.0, false, true)
	await _frames(3)
	await _shot("04_combat_cinder.png")

	# 05 — level-up with an Awakening card
	main.debug_seed = 7001
	main._start_run("wren", "flame", "vigil")
	var e2: GameEngine = main.engine
	e2.debug_add_weapon("halo_blades", 5)
	e2.debug_add_passive("wax_seal", 3)
	e2.debug_add_weapon("cinder_bolt", 4)
	e2.debug_add_passive("bellows", 2)
	e2.debug_add_weapon("chain_spark", 2)
	e2.debug_add_passive("storm_coil", 1)
	e2.debug_add_passive("tallow_heart", 1)
	e2.time = 188.0
	e2.level = 19
	e2.kills = 648
	e2.run_soot = 132.0
	e2.simulate(1.5, Vector2.ZERO, true)
	e2.player_hp = min(e2.player_max_hp, 104.0)
	e2.events.clear()
	main.banner_t = 0.0
	e2.debug_force_levelup()
	main._goto_levelup()
	await _frames(3)
	await _shot("05_levelup.png")

	# 06 — act III boss fight against The Unlit King
	main.debug_seed = 7001
	main._start_run("wren", "flame", "vigil")
	var e3: GameEngine = main.engine
	e3.simulate(429.4, Vector2.ZERO, true)
	var guard := 0
	while not e3.finished and not e3.boss_alive and guard < 60:
		e3.simulate(0.2, Vector2.ZERO, true)
		guard += 1
	if e3.finished:
		print("WARN boss pose finished early")
	if e3.boss_alive and not e3.finished:
		e3.simulate(1.7, Vector2.ZERO, true)
	e3.pending_levels = 0
	e3.pending_choices.clear()
	main._process_events()
	main.banner_t = 0.0
	print("BOSS POSE t=%.1f boss=%s hp=%.0f alive=%s" % [e3.time, e3.boss_name, e3.boss_hp, str(e3.boss_alive)])
	e3.player_hp = max(e3.player_hp, e3.player_max_hp * 0.55)
	main.field_view.engine = e3
	main.field_view.queue_redraw()
	main.hud_view.queue_redraw()
	await _frames(3)
	await _shot("06_combat_boss.png")

	# 07 — sanctum
	main._goto("sanctum")
	await _frames(3)
	await _shot("07_sanctum.png")

	# 08 — compendium relics
	main.compendium_tab = "relics"
	main._goto("compendium")
	await _frames(3)
	await _shot("08_compendium.png")

	# 09 — bestiary shades
	main.compendium_tab = "shades"
	await _frames(3)
	await _shot("09_bestiary.png")

	# 10 — daily watch
	main._goto("daily")
	await _frames(3)
	await _shot("10_daily.png")

	# 11 — settings
	main._goto("settings")
	await _frames(3)
	await _shot("11_settings.png")

	# 12 — help page
	main.help_launch = false
	main.help_page = 1
	main._goto("help")
	await _frames(3)
	await _shot("12_help.png")

	# 13 — victory result
	main.debug_seed = 7006
	main._start_run("wren", "cinder", "vigil")
	var e4: GameEngine = main.engine
	e4.simulate(520.0, Vector2.ZERO, true)
	print("RESULT POSE t=%.1f fin=%s vic=%s" % [e4.time, str(e4.finished), str(e4.victory)])
	main._process_events()
	main._finish_run()
	main._result_t = 1.2
	main._show_result()
	await _frames(4)
	await _shot("13_victory.png")

	# 14 — pause overlay
	main._start_run("tobias", "flame", "vigil")
	main.engine.simulate(110.0, Vector2.ZERO, true)
	main.engine.pending_levels = 0
	main._process_events()
	main.banner_t = 0.0
	main._open_pause()
	await _frames(3)
	await _shot("14_pause.png")

	print("CAPTURE DONE ", shot_count, " shots -> ", out_dir)
	quit(0)
