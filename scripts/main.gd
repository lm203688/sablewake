extends Control
## Sablewake: Ember Horde — main controller, input, state flow and presentation.

const D = preload("res://scripts/data.gd")
const U = preload("res://scripts/ui_kit.gd")
const STEP := 1.0 / 60.0

var save: SableSave
var engine: GameEngine
var audio: SableAudio
var field_view: FieldView
var hud_view: HudView
var menu_view: MenuView

var screen := "title"
var selected_char := "wren"
var selected_threat := "cinder"
var mode := "vigil"
var help_page := 0
var help_launch := false
var compendium_tab := "relics"
var settings_reset_confirm := false
var daily_date := ""
var daily_yesterday := ""
var daily_status: Dictionary = {}
var result_summary: Dictionary = {}
var result_new: Array = []
var banner_text := ""
var banner_color := "#ffc857"
var banner_t := 0.0
var toast_text := ""
var toast_t := 0.0
var ui_time := 0.0

var _pointer_active := false
var _dragging := false
var _pointer_origin := Vector2.ZERO
var _pointer_pos := Vector2.ZERO
var _burst_pointer := false
var _accum := 0.0
var _shake := 0.0
var _result_t := 0.0
var _recorded := false
var _capture_mode := false
var save_path_override := ""
var debug_seed := 0
var _bg: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_capture_mode = OS.get_cmdline_user_args().has("--capture")
	_bg = ColorRect.new()
	_bg.color = Color("#070910")
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	field_view = FieldView.new()
	add_child(field_view)
	field_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_view.visible = false
	hud_view = HudView.new()
	hud_view.host = self
	add_child(hud_view)
	hud_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_view.visible = false
	menu_view = MenuView.new()
	menu_view.host = self
	add_child(menu_view)
	menu_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	audio = SableAudio.new()
	audio.enabled = not _capture_mode
	add_child(audio)
	# Save & settings
	if save_path_override != "":
		save = SableSave.new(save_path_override)
	else:
		save = SableSave.new()
	save.load_save()
	if save.data.has("last_character") and D.CHARACTERS.has(String(save.data["last_character"])) and save.character_unlocked(String(save.data["last_character"])):
		selected_char = String(save.data["last_character"])
	if save.data.has("last_threat") and D.threat_index(String(save.data["last_threat"])) >= 0:
		selected_threat = String(save.data["last_threat"])
	_apply_audio_settings()
	refresh_daily()
	resized.connect(_on_resized)
	_on_resized()
	screen = "title"
	audio.set_track("menu")
	menu_view.queue_redraw()


func _on_resized() -> void:
	if field_view != null:
		field_view.refresh_metrics()
	queue_redraw_all()


func queue_redraw_all() -> void:
	if field_view != null:
		field_view.queue_redraw()
	if hud_view != null:
		hud_view.queue_redraw()
	if menu_view != null:
		menu_view.queue_redraw()


func _apply_audio_settings() -> void:
	if audio != null:
		audio.apply_settings(bool(save.get_setting("music", true)), bool(save.get_setting("sfx", true)))


func refresh_daily() -> void:
	var now: Dictionary = Time.get_datetime_dict_from_system()
	daily_date = "%04d-%02d-%02d" % [int(now["year"]), int(now["month"]), int(now["day"])]
	var unix_now: int = int(Time.get_unix_time_from_datetime_dict(now))
	var y: Dictionary = Time.get_datetime_dict_from_unix_time(unix_now - 86400)
	daily_yesterday = "%04d-%02d-%02d" % [int(y["year"]), int(y["month"]), int(y["day"])]
	daily_status = save.daily_status(daily_date, daily_yesterday)


# ---------------------------------------------------------------------------
# Main loop
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	var dt: float = min(delta, 0.1)
	ui_time += dt
	if toast_t > 0.0:
		toast_t = max(0.0, toast_t - dt)
	if banner_t > 0.0:
		banner_t = max(0.0, banner_t - dt)
	if _shake > 0.0:
		_shake = max(0.0, _shake - dt * 16.0)
	if field_view != null:
		field_view.ui_time = ui_time
		field_view.shake = _shake if bool(save.get_setting("shake", true)) else 0.0
		field_view.show_damage_numbers = bool(save.get_setting("damage_numbers", true))
	if screen == "play":
		_update_play(dt)
	# Visibility
	var in_world: bool = screen == "play" or screen == "levelup" or screen == "pause" or screen == "result"
	if field_view != null:
		field_view.visible = in_world
	if hud_view != null:
		hud_view.visible = screen == "play" or screen == "pause" or screen == "result"
	if menu_view != null:
		menu_view.visible = screen != "play"
	# Redraw
	if in_world:
		if field_view != null:
			field_view.queue_redraw()
		if hud_view != null:
			hud_view.queue_redraw()
	if menu_view != null and menu_view.visible:
		menu_view.queue_redraw()


func _update_play(delta: float) -> void:
	if engine == null:
		return
	if not engine.finished and engine.pending_levels <= 0:
		_accum = min(_accum + delta, 0.25)
		var dir: Vector2 = _input_dir()
		var guard := 0
		while _accum >= STEP and guard < 5:
			engine.step(STEP, dir)
			_accum -= STEP
			guard += 1
			_process_events()
			if engine.finished or engine.pending_levels > 0:
				break
		if engine.finished:
			if not _recorded:
				_finish_run()
		elif engine.pending_levels > 0:
			_goto_levelup()
	elif engine.finished:
		_process_events()
		if not _recorded:
			_finish_run()
		_result_t += delta
		if _result_t >= 1.15:
			_show_result()
	else:
		# Pending level-up: open the chooser.
		_goto_levelup()


func _input_dir() -> Vector2:
	var drag := Vector2.ZERO
	if _pointer_active and _dragging and not _burst_pointer:
		drag = (_pointer_pos - _pointer_origin) / 38.0
		if drag.length() < 0.12:
			drag = Vector2.ZERO
		else:
			drag = drag.limit_length(1.0)
	if drag != Vector2.ZERO:
		return drag
	var key := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		key.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		key.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		key.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		key.y += 1.0
	if key.length() > 1.0:
		key = key.normalized()
	return key


func _process_events() -> void:
	if engine == null:
		return
	var evs: Array = engine.pop_events()
	for ev in evs:
		var typ: String = String(ev.get("type", ""))
		match typ:
			"shoot":
				var w: String = String(ev.get("weapon", ""))
				if w == "moth":
					audio.play("moth", 0.9 + 0.2 * fmod(ui_time, 1.0))
				elif w == "chain":
					audio.play("chain", 0.92 + 0.16 * fmod(ui_time, 1.0))
				else:
					audio.play("shoot", 0.92 + 0.16 * fmod(ui_time, 1.0))
			"kill":
				if engine.kills % 3 == 0:
					audio.play("kill", 0.85 + 0.25 * fmod(ui_time * 0.37, 1.0))
				audio.play("hit", 0.9)
			"cinder":
				audio.play("cinder", 0.9 + 0.2 * fmod(ui_time * 0.53, 1.0))
				_shake = max(_shake, 2.4)
			"boom":
				audio.play("boom", 0.9)
				_shake = max(_shake, 3.2)
			"burst":
				audio.play("burst")
				_shake = max(_shake, 7.0)
			"hurt":
				audio.play("hurt")
				_shake = max(_shake, 4.5)
			"levelup":
				audio.play("levelup")
			"pick", "select":
				audio.play("select")
			"awaken":
				audio.play("awaken")
				_set_banner("AWAKENED  ·  " + String(ev.get("name", "")), "#ffc857", 3.0)
				_shake = max(_shake, 4.0)
			"boss":
				audio.play("boss")
				_set_banner(String(ev.get("line", "A BELL TOLLS")).to_upper(), "#ff8a3d", 3.4)
				_shake = max(_shake, 5.0)
			"boss_down":
				audio.play("boss_down")
				_set_banner(String(ev.get("name", "BOSS")).to_upper() + "  FALLS", "#ffe4a3", 2.8)
				_shake = max(_shake, 8.0)
			"elite":
				_set_banner("ELITE SHADE  ·  IT DROPS A RELIQUARY", "#ffc857", 1.9)
			"chest":
				audio.play("chest")
				_set_banner("RELIQUARY OPENED", "#ffc857", 1.7)
			"heal":
				audio.play("heal")
			"victory", "defeat":
				_result_t = 0.0
			_:
				pass


func _set_banner(txt: String, color_hex: String, dur: float) -> void:
	banner_text = txt
	banner_color = color_hex
	banner_t = dur


# ---------------------------------------------------------------------------
# Run flow
# ---------------------------------------------------------------------------

func _start_run(char_id: String, threat_id: String, p_mode: String) -> void:
	refresh_daily()
	mode = p_mode
	var seed_val: int = 0
	var meta: Dictionary = {}
	var c: String = char_id
	var th: String = threat_id
	if mode == "daily":
		c = "wren"
		th = "cinder"
		var digits: int = int(daily_date.replace("-", ""))
		seed_val = (digits * 97 + 13) % 2147483000
		if seed_val <= 0:
			seed_val = 20261223
	else:
		seed_val = (int(Time.get_unix_time_from_system()) % 2000000000 + randi() % 100000) if debug_seed <= 0 else debug_seed
		meta = save.get_meta_levels()
	selected_char = c
	selected_threat = th
	save.data["last_character"] = c
	save.data["last_threat"] = th
	save.save()
	engine = GameEngine.new()
	engine.start_run(c, th, seed_val, mode, meta)
	field_view.engine = engine
	field_view.shake = 0.0
	_shake = 0.0
	_accum = 0.0
	_result_t = 0.0
	_recorded = false
	_pointer_reset()
	result_summary = {}
	result_new = []
	banner_t = 0.0
	if mode == "daily":
		_set_banner("DAILY WATCH  ·  " + daily_date, "#58d6c2", 2.4)
	else:
		_set_banner("THE VIGIL BEGINS", "#ffc857", 1.9)
	screen = "play"
	audio.set_track("run")
	audio.play("select")
	_process_events()
	queue_redraw_all()


func _finish_run() -> void:
	if _recorded or engine == null:
		return
	_recorded = true
	result_summary = engine.get_summary()
	var rec: Dictionary = save.record_run(result_summary, daily_date, daily_yesterday)
	result_new = []
	for a in rec.get("new_achievements", []):
		result_new.append(String(a))
	for cid in rec.get("new_unlocked", []):
		var cd: Dictionary = D.CHARACTERS.get(String(cid), {})
		var nm: String = String(cd.get("name", cid)) + ", " + String(cd.get("title", "Lamplighter"))
		result_new.append("New lamplighter — " + nm + ".")
	refresh_daily()
	audio.set_track("end")
	audio.play("victory" if bool(result_summary.get("victory", false)) else "defeat")
	# Keep engine for display; result overlay will appear shortly.


func _show_result() -> void:
	screen = "result"
	_pointer_reset()
	_apply_audio_settings()
	menu_view.queue_redraw()


func _goto_levelup() -> void:
	screen = "levelup"
	_accum = 0.0
	_pointer_reset()
	menu_view.queue_redraw()


func _open_pause() -> void:
	if engine == null or engine.finished:
		return
	screen = "pause"
	_pointer_reset()
	audio.play("click")
	menu_view.queue_redraw()


func _resume_from_pause() -> void:
	screen = "play"
	_accum = 0.0
	_pointer_reset()
	audio.play("click")


func _goto(scr: String) -> void:
	screen = scr
	_pointer_reset()
	settings_reset_confirm = false
	if scr == "title":
		refresh_daily()
		audio.set_track("menu")
	elif scr in ["prepare", "daily", "sanctum", "compendium", "settings", "help"]:
		audio.set_track("menu")
	menu_view.queue_redraw()


func _pointer_reset() -> void:
	_pointer_active = false
	_dragging = false
	_burst_pointer = false


# ---------------------------------------------------------------------------
# Button dispatch
# ---------------------------------------------------------------------------

func _on_button(id: String) -> void:
	if id.begins_with("char:"):
		var cid: String = id.substr(5)
		if save.character_unlocked(cid):
			selected_char = cid
			save.data["last_character"] = cid
			save.save()
			audio.play("select")
		else:
			audio.play("deny")
			var cd: Dictionary = D.CHARACTERS.get(cid, {})
			toast_text = "Locked — " + String(cd.get("unlock_text", "Keep walking."))
			toast_t = 2.6
		return
	if id.begins_with("threat:"):
		var tid: String = id.substr(7)
		if D.threat_index(tid) >= 0:
			selected_threat = tid
			save.data["last_threat"] = tid
			save.save()
			audio.play("select")
		return
	if id.begins_with("meta:"):
		var mt: String = id.substr(5)
		if save.buy_meta(mt):
			audio.play("buy")
		else:
			audio.play("deny")
		return
	if id.begins_with("tab:"):
		compendium_tab = id.substr(4)
		audio.play("click")
		return
	if id.begins_with("toggle:"):
		var key: String = id.substr(7)
		var cur: bool = bool(save.get_setting(key, true))
		save.set_setting(key, not cur)
		_apply_audio_settings()
		audio.play("select" if not cur else "deny", 1.2 if not cur else 0.9)
		queue_redraw_all()
		return
	if id.begins_with("card:"):
		var idx: int = int(id.substr(5))
		if engine == null:
			return
		var choices: Array = engine.get_choices()
		if idx < 0 or idx >= choices.size():
			audio.play("deny")
			return
		var cid2: String = String(choices[idx]["id"])
		if engine.choose_upgrade(cid2):
			_process_events()
			if engine.pending_levels > 0:
				_pointer_reset()
				menu_view.queue_redraw()
			else:
				screen = "play"
				_accum = 0.0
				_pointer_reset()
			queue_redraw_all()
		else:
			audio.play("deny")
		return
	match id:
		"begin":
			audio.play("select")
			_goto("prepare")
		"daily":
			audio.play("select")
			refresh_daily()
			_goto("daily")
		"sanctum":
			audio.play("select")
			_goto("sanctum")
		"relics":
			audio.play("select")
			_goto("compendium")
		"settings":
			audio.play("select")
			_goto("settings")
		"prepare":
			audio.play("select")
			_goto("prepare")
		"help":
			audio.play("select")
			help_launch = false
			help_page = 0
			_goto("help")
		"back_title":
			audio.play("click")
			_goto("title")
		"start_run":
			if save.character_unlocked(selected_char):
				if not bool(save.data.get("seen_help", false)):
					audio.play("select")
					help_launch = true
					help_page = 0
					_goto("help")
				else:
					_start_run(selected_char, selected_threat, "vigil")
			else:
				audio.play("deny")
		"start_daily":
			if not bool(save.data.get("seen_help", false)):
				audio.play("select")
				help_launch = true
				help_page = 0
				_goto("help")
			else:
				_start_run("wren", "cinder", "daily")
		"help_close":
			audio.play("click")
			if help_launch:
				help_launch = false
				_goto("prepare")
			else:
				_goto("title")
		"help_skip":
			audio.play("click")
			if help_launch:
				help_launch = false
				save.mark_help_seen()
				_start_run(selected_char, selected_threat, "vigil")
			else:
				_goto("title")
		"help_prev":
			if help_page > 0:
				help_page -= 1
				audio.play("click")
		"help_next":
			if help_page < D.HELP_PAGES.size() - 1:
				help_page += 1
				audio.play("click")
			else:
				audio.play("select")
				if help_launch:
					help_launch = false
					save.mark_help_seen()
					_start_run(selected_char, selected_threat, "vigil")
				else:
					_goto("title")
		"reset_ask":
			settings_reset_confirm = true
			audio.play("click")
		"reset_cancel":
			settings_reset_confirm = false
			audio.play("click")
		"reset_confirm":
			var keep_settings: Dictionary = (save.data.get("settings", {}) as Dictionary).duplicate(true)
			save.data = save.defaults()
			save.data["settings"] = keep_settings
			save.save()
			settings_reset_confirm = false
			selected_char = "wren"
			selected_threat = "cinder"
			refresh_daily()
			_apply_audio_settings()
			audio.play("deny")
		"resume":
			_resume_from_pause()
		"restart":
			audio.play("select")
			_start_run(selected_char, selected_threat, mode)
		"abandon":
			audio.play("click")
			if engine != null and not engine.finished:
				engine._end_run(false, "You left the watch.")
				_process_events()
				_finish_run()
			_result_t = 1.2
			_pointer_reset()
		"again":
			audio.play("select")
			var c3: String = String(result_summary.get("character", selected_char))
			var th3: String = String(result_summary.get("threat", selected_threat))
			var m3: String = String(result_summary.get("mode", "vigil"))
			if m3 == "daily":
				_start_run("wren", "cinder", "daily")
			else:
				_start_run(c3, th3, "vigil")
		"to_sanctum":
			audio.play("select")
			_goto("sanctum")
		"to_title":
			audio.play("click")
			_goto("title")
		_:
			pass
	queue_redraw_all()


# ---------------------------------------------------------------------------
# Pointer / touch handling
# ---------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_pointer_press(st.position)
		else:
			_pointer_release(st.position)
		accept_event()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_pointer_move(sd.position)
		accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pointer_press(mb.position)
			else:
				_pointer_release(mb.position)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _pointer_active:
			_pointer_move(mm.position)
			accept_event()


func _pointer_press(pos: Vector2) -> void:
	if _pointer_active:
		return
	_pointer_active = true
	_pointer_origin = pos
	_pointer_pos = pos
	_dragging = false
	_burst_pointer = false
	if screen == "play":
		if hud_view.hit_pause(pos):
			_pointer_reset()
			_open_pause()
			return
		if hud_view.hit_burst(pos):
			_burst_pointer = true
			_pointer_use_burst()
			return
		return
	# Menus / overlays: emit press feedback only.
	audio.play("click", 1.35)


func _pointer_move(pos: Vector2) -> void:
	if not _pointer_active:
		return
	_pointer_pos = pos
	if screen == "play" and not _burst_pointer:
		if not _dragging and pos.distance_to(_pointer_origin) > 9.0:
			_dragging = true


func _pointer_release(pos: Vector2) -> void:
	if not _pointer_active:
		return
	_pointer_pos = pos
	var was_drag: bool = _dragging
	var was_burst: bool = _burst_pointer
	_pointer_active = false
	_dragging = false
	_burst_pointer = false
	if screen == "play":
		return
	if screen == "title" or screen == "prepare" or screen == "daily" or screen == "sanctum" or screen == "compendium" or screen == "settings" or screen == "help" or screen == "levelup" or screen == "pause" or screen == "result":
		if not was_drag and not was_burst:
			_dispatch_tap(pos)


func _dispatch_tap(pos: Vector2) -> void:
	if settings_reset_confirm and screen != "settings":
		settings_reset_confirm = false
	if menu_view == null:
		return
	var buttons: Array = menu_view.build_buttons()
	for b in buttons:
		var rect: Rect2 = b["rect"]
		if rect.has_point(pos):
			_on_button(String(b["id"]))
			return


func _pointer_use_burst() -> void:
	if engine == null or screen != "play":
		return
	if engine.pending_levels > 0 or engine.finished:
		return
	if engine.use_burst():
		_process_events()
		queue_redraw_all()
	else:
		audio.play("deny", 1.1)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			match screen:
				"play":
					_open_pause()
				"pause":
					_resume_from_pause()
				"levelup":
					pass
				"help":
					_on_button("help_close")
				"settings":
					if settings_reset_confirm:
						settings_reset_confirm = false
					else:
						_goto("title")
				"result":
					pass
				_:
					_goto("title")
			get_viewport().set_input_as_handled()
		elif ke.pressed and not ke.echo and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER):
			if screen == "title":
				_on_button("begin")
				get_viewport().set_input_as_handled()
			elif screen == "result":
				_on_button("again")
				get_viewport().set_input_as_handled()