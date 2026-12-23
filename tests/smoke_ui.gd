extends SceneTree
## Quick UI smoke: cycle every screen, a run, levelup, pause and result.

var main: Control
var save_path := "/tmp/sablewake_smoke_save.json"

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _run() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	var scene: PackedScene = load("res://scenes/Sablewake.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	root.add_child(main)
	await _frames(4)
	print("SMOKE screen title ok")
	for scr in ["prepare", "daily", "sanctum", "compendium", "settings", "help"]:
		main._goto(scr)
		await _frames(3)
		print("SMOKE screen ", scr, " buttons=", main.menu_view.build_buttons().size())
	main.compendium_tab = "shades"
	main._goto("compendium")
	await _frames(3)
	main.compendium_tab = "rites"
	await _frames(3)
	main.selected_threat = "flame"
	main._goto("prepare")
	await _frames(3)
	main._start_run("wren", "cinder", "vigil")
	await _frames(4)
	print("SMOKE run started time=", main.engine.time)
	# simulate 40 seconds using engine directly (bot) then render
	main.engine.simulate(42.0, Vector2.ZERO, true)
	main._process_events()
	main.field_view.queue_redraw()
	main.hud_view.queue_redraw()
	await _frames(4)
	print("SMOKE mid-run time=", main.engine.time, " enemies=", main.engine.enemies.size(), " hp=", main.engine.player_hp)
	# force levelup overlay
	main.engine.debug_force_levelup()
	main._goto_levelup()
	await _frames(3)
	print("SMOKE levelup choices=", main.engine.get_choices().size())
	var ch: Array = main.engine.get_choices()
	if ch.size() > 0:
		main._on_button("card:0")
	await _frames(3)
	print("SMOKE after card screen=", main.screen, " pending=", main.engine.pending_levels)
	while main.engine.pending_levels > 0:
		main._goto_levelup()
		await _frames(1)
		var c2: Array = main.engine.get_choices()
		main._on_button("card:0")
		await _frames(1)
	main.screen = "play"
	await _frames(2)
	main._open_pause()
	await _frames(3)
	print("SMOKE pause screen=", main.screen)
	main._resume_from_pause()
	await _frames(2)
	# end run quickly
	main.engine._end_run(false, "Smoke test.")
	main._process_events()
	main._finish_run()
	main._result_t = 1.2
	await _frames(3)
	print("SMOKE result screen=", main.screen, " summary keys=", main.result_summary.size())
	main._on_button("to_title")
	await _frames(3)
	print("SMOKE back title screen=", main.screen)
	quit(0)
