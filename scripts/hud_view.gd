class_name HudView
extends Control
## In-run HUD drawn over FieldView in world coordinates (360x640 logical).

const D = preload("res://scripts/data.gd")
const U = preload("res://scripts/ui_kit.gd")

var host: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _metrics() -> Array:
	var w: float = max(1.0, size.x)
	var h: float = max(1.0, size.y)
	var s: float = min(w / D.VIEW_W, h / D.VIEW_H)
	var off := Vector2((w - D.VIEW_W * s) * 0.5, (h - D.VIEW_H * s) * 0.5)
	return [s, off]


func to_screen(p: Vector2) -> Vector2:
	var m := _metrics()
	return m[1] + p * float(m[0])


func burst_center() -> Vector2:
	return Vector2(318.0, 564.0)


func hit_burst(ui_pos: Vector2) -> bool:
	var m := _metrics()
	var wp: Vector2 = (ui_pos - m[1]) / float(m[0])
	return wp.distance_to(burst_center()) <= 34.0


func pause_rect_world() -> Rect2:
	return Rect2(328.0, 6.0, 24.0, 24.0)


func hit_pause(ui_pos: Vector2) -> bool:
	var m := _metrics()
	var wp: Vector2 = (ui_pos - m[1]) / float(m[0])
	return pause_rect_world().grow(6.0).has_point(wp)


func _draw() -> void:
	if host == null or host.engine == null:
		return
	var e: GameEngine = host.engine
	var t: float = float(host.ui_time)
	var m := _metrics()
	var s: float = m[0]
	var off: Vector2 = m[1]
	draw_set_transform(off, 0.0, Vector2(s, s))
	_draw_top(e, t)
	_draw_burst(e, t)
	_draw_bottom_strip(e, t)
	_draw_banner(t)
	_draw_ending_fade(e, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_top(e: GameEngine, t: float) -> void:
	# Top strip gradient
	U.gradient_rect(self, Rect2(0, 0, 360, 72), Color(0.02, 0.025, 0.045, 0.94), Color(0.02, 0.025, 0.045, 0.0))
	# subtle bottom line
	draw_line(Vector2(12, 64), Vector2(348, 64), U.col("#ffc857", 0.18), 1.0)
	# Timer
	var time_c: Color = U.col("#f6ead0")
	if e.time > 420.0:
		time_c = U.col("#ffe08a").lerp(U.col("#ff8a3d"), 0.5 + 0.5 * sin(t * 8.0))
	U.text(self, "bold", Vector2(14.0, 3.0), D.format_time(e.time), 21, Color(0, 0, 0, 0.6))
	U.text(self, "bold", Vector2(13.0, 2.0), D.format_time(e.time), 21, time_c)
	# Level pill
	var lv_rect := Rect2(76.0, 7.0, 42.0, 18.0)
	U.pill(self, lv_rect, U.col("#16140c", 0.9), U.col("#ffc857", 0.55), 1)
	U.text(self, "bold", Vector2(lv_rect.position.x, lv_rect.position.y + 3.0), "LV %d" % e.level, 9, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, lv_rect.size.x)
	# XP bar
	var xp_rect := Rect2(123.0, 11.0, 76.0, 8.0)
	U.panel(self, xp_rect, U.col("#0a0e19", 0.9), 4, U.col("#6b7597", 0.45), 1)
	var xp_ratio: float = clampf(float(e.xp) / max(1.0, float(e.xp_next)), 0.0, 1.0)
	if xp_ratio > 0.0:
		U.pill(self, Rect2(xp_rect.position.x + 1.0, xp_rect.position.y + 1.0, max(3.0, (xp_rect.size.x - 2.0) * xp_ratio), xp_rect.size.y - 2.0), U.col("#58d6c2"), U.col("#58d6c2", 0.0), 0)
	U.diamond(self, Vector2(xp_rect.end.x + 6.0, xp_rect.position.y + 4.0), 3.0, U.col("#58d6c2"))
	# Kills and soot
	draw_circle(Vector2(211.0, 16.0), 3.0, U.col("#e24c57"))
	U.text(self, "bold", Vector2(218.0, 6.0), "%d" % e.kills, 10.5, U.col("#f6ead0"))
	U.draw_glyph(self, Vector2(268.0, 16.0), 8.0, "soot", U.col("#ffc857"), t)
	U.text(self, "bold", Vector2(280.0, 6.0), "%d" % int(round(e.run_soot)), 10.5, U.col("#ffe4a3"))
	# Daily tag
	if String(host.mode) == "daily":
		U.pill(self, Rect2(304.0, 8.0, 20.0, 14.0), U.col("#58d6c2", 0.16), U.col("#58d6c2", 0.6), 1)
		U.text(self, "bold", Vector2(304.0, 10.0), "D", 7.5, U.col("#9ef2e6"), HORIZONTAL_ALIGNMENT_CENTER, 20.0)
	# Pause button
	var pr := pause_rect_world()
	U.panel(self, pr, U.col("#141a2b", 0.9), 6, U.col("#6b7597", 0.6), 1)
	draw_rect(Rect2(pr.position.x + 7.0, pr.position.y + 6.0, 3.2, 12.0), U.col("#f6ead0"))
	draw_rect(Rect2(pr.position.x + 13.5, pr.position.y + 6.0, 3.2, 12.0), U.col("#f6ead0"))
	# HP bar row
	var hp_max: float = max(1.0, e.player_max_hp)
	var hp_ratio: float = clampf(e.player_hp / hp_max, 0.0, 1.0)
	var hb := Rect2(32.0, 36.0, 104.0, 8.0)
	var low: bool = hp_ratio < 0.3
	var hp_col: Color = U.col("#e24c57") if low else U.col("#ff6f87")
	U.heart(self, Vector2(20.0, 40.0), 5.0, hp_col)
	U.panel(self, hb, U.col("#0a0e19", 0.92), 4, U.col("#6b7597", 0.5), 1)
	if hp_ratio > 0.0:
		U.pill(self, Rect2(hb.position.x + 1.0, hb.position.y + 1.0, max(3.0, (hb.size.x - 2.0) * hp_ratio), hb.size.y - 2.0), hp_col, Color(0, 0, 0, 0), 0)
		U.pill(self, Rect2(hb.position.x + 1.5, hb.position.y + 1.5, max(2.0, (hb.size.x - 3.0) * hp_ratio), 2.0), Color(1, 1, 1, 0.22), Color(0, 0, 0, 0), 0)
	U.text(self, "bold", Vector2(140.0, 34.0), "%d / %d" % [int(ceil(max(0.0, e.player_hp))), int(round(hp_max))], 8.0, U.col("#ffd9dc") if low else U.col("#e5d9c4"))
	# Heat bar + Burst charges
	var heat_ratio: float = clampf(e.heat / 100.0, 0.0, 1.0)
	var heat_col: Color = U.col("#ff8a3d").lerp(U.col("#ffe4a3"), 0.4 + 0.4 * sin(t * 6.0)) if e.heat >= 40.0 else U.col("#ff8a3d")
	U.text(self, "semibold", Vector2(194.0, 34.0), "HEAT", 7.2, U.col("#b7ab94"))
	U.panel(self, Rect2(224.0, 37.0, 82.0, 6.0), U.col("#0a0e19", 0.92), 3, U.col("#6b7597", 0.45), 1)
	if heat_ratio > 0.0:
		U.pill(self, Rect2(225.0, 38.0, max(2.0, 80.0 * heat_ratio), 4.0), heat_col, Color(0, 0, 0, 0), 0)
	# Blaze badge
	if e.heat >= 40.0:
		U.pill(self, Rect2(310.0, 33.0, 38.0, 14.0), U.col("#ff8a3d", 0.24), U.col("#ffc857", 0.8), 1)
		U.text(self, "bold", Vector2(310.0, 35.0), "BLAZE", 6.3, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 38.0)
	# Act label OR boss bar
	if e.boss_alive:
		var boss_name: String = String(e.boss_name).to_upper()
		U.text(self, "bold", Vector2(14.0, 47.0), boss_name, 8.2, U.col("#ffd9dc"), HORIZONTAL_ALIGNMENT_CENTER, 332.0)
		var bb := Rect2(14.0, 57.0, 332.0, 6.0)
		var br: float = clampf(e.boss_hp / max(1.0, e.boss_max_hp), 0.0, 1.0)
		U.panel(self, bb, U.col("#0a0e19", 0.94), 3, U.col("#e24c57", 0.7), 1)
		if br > 0.0:
			U.pill(self, Rect2(bb.position.x + 1.0, bb.position.y + 1.0, max(3.0, (bb.size.x - 2.0) * br), bb.size.y - 2.0), U.col("#e24c57"), Color(0, 0, 0, 0), 0)
			U.pill(self, Rect2(bb.position.x + 1.5, bb.position.y + 1.5, max(2.0, (bb.size.x - 3.0) * br), 1.6), Color(1, 0.85, 0.7, 0.35), Color(0, 0, 0, 0), 0)
		for k in range(1, 4):
			var sx: float = bb.position.x + bb.size.x * float(k) / 4.0
			draw_line(Vector2(sx, bb.position.y + 1.0), Vector2(sx, bb.end.y - 1.0), U.col("#05070d", 0.55), 1.0)
	else:
		var act: int = 1 + int(e.time / 160.0)
		var act_names := ["THE NAVE OF ASH", "THE WAX CHOIR", "THE UNLIT THRONE"]
		U.text(self, "semibold", Vector2(14.0, 51.0), "ACT %s  ·  %s" % [["I", "II", "III"][clamp(act - 1, 0, 2)], act_names[clamp(act - 1, 0, 2)]], 7.5, U.col("#9d917d"))
		# next boss countdown mini
		var next_boss: float = -1.0
		for bt in D.BOSS_TIMES:
			if float(bt) > e.time:
				next_boss = float(bt)
				break
		if next_boss > 0.0 and next_boss - e.time < 25.0:
			U.text(self, "semibold", Vector2(200.0, 51.0), "NEXT BELL  %s" % D.format_time(next_boss - e.time), 7.5, U.col("#ffc857"), HORIZONTAL_ALIGNMENT_RIGHT, 146.0)
		else:
			U.text(self, "semibold", Vector2(200.0, 51.0), "%s" % String(host.selected_threat).to_upper(), 7.5, U.col("#7f849b"), HORIZONTAL_ALIGNMENT_RIGHT, 146.0)


func _draw_burst(e: GameEngine, t: float) -> void:
	var c: Vector2 = burst_center()
	var ready: bool = e.burst_charges > 0
	var full_ready: bool = e.burst_charges >= e.burst_max
	# Outer recharge ring
	if ready:
		U.glow(self, c, 48.0, U.col("#ff8a3d"), 0.24, 4)
		draw_circle(c, 31.0, U.col("#20150d", 0.86))
		draw_arc(c, 31.0, 0.0, TAU, 36, U.col("#ffc857"), 2.4, true)
		draw_arc(c, 27.0, 0.0, TAU, 30, U.col("#ff8a3d", 0.5), 1.2, true)
	else:
		draw_circle(c, 31.0, U.col("#0e1220", 0.82))
		draw_arc(c, 31.0, 0.0, TAU, 36, U.col("#515a7a", 0.6), 1.8, true)
		var prog: float = clampf(float(e.burst_recharge) / 100.0, 0.0, 1.0)
		if prog > 0.0:
			draw_arc(c, 31.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 30, U.col("#ff8a3d", 0.85), 2.2, true)
	# flame icon
	var fc_outer: Color = U.col("#ff8a3d") if ready else U.col("#5d6478")
	var fc_inner: Color = U.col("#ffe8a0") if ready else U.col("#7c8398")
	U.flame(self, c + Vector2(0, 11.0), 27.0 + sin(t * 8.0) * 1.6, 17.0, fc_outer, fc_inner, sin(t * 6.0) * 1.5)
	U.text(self, "bold", Vector2(c.x - 30.0, c.y + 16.0), "BURST", 7.4, U.col("#ffe4a3") if ready else U.col("#8d93a8"), HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	# charge pips
	for i in range(e.burst_max):
		var px: float = c.x - float(e.burst_max - 1) * 5.0 + float(i) * 10.0
		var on: bool = i < e.burst_charges
		draw_circle(Vector2(px, c.y - 39.0), 3.0, U.col("#ffc857") if on else U.col("#2a3047"))
		if on:
			draw_circle(Vector2(px, c.y - 39.0), 1.2, U.col("#fff6d8"))


func _draw_bottom_strip(e: GameEngine, t: float) -> void:
	# Build summary bottom-left: small relic pips
	var bx: float = 18.0
	var by: float = 606.0
	var idx: int = 0
	for w in e.weapons:
		var wd: Dictionary = D.WEAPONS.get(w["id"], {})
		U.draw_glyph(self, Vector2(bx, by), 9.0, String(wd.get("kind", "bolt")), U.col(wd.get("palette", "#ffc857"), 0.95), t)
		if bool(w.get("evolved", false)):
			draw_arc(Vector2(bx, by), 10.6, 0.0, TAU, 16, U.col("#ffc857", 0.9), 1.1, true)
		bx += 22.0
		idx += 1
		if idx >= 6:
			break
	# Passive pips to the right
	for pid in e.passives.keys():
		var pd: Dictionary = D.PASSIVES.get(pid, {})
		draw_circle(Vector2(bx + 3.0, by), 6.5, U.col("#0b0e18", 0.85))
		draw_arc(Vector2(bx + 3.0, by), 6.5, 0.0, TAU, 14, U.col(pd.get("palette", "#ffc857"), 0.65), 1.1, true)
		U.diamond(self, Vector2(bx + 3.0, by), 3.2, U.col(pd.get("palette", "#ffc857"), 0.9))
		bx += 16.0
		if bx > 250.0:
			break
	# Touch hint only during opening seconds
	if e.time < 16.0:
		var a: float = clampf((16.0 - e.time) / 3.0, 0.0, 1.0) * 0.7
		U.text(self, "semibold", Vector2(70.0, 600.0), "DRAG ANYWHERE TO MOVE  ·  AUTO-ATTACK IS ALWAYS ON", 7.2, U.col("#c7bca6", a), HORIZONTAL_ALIGNMENT_CENTER, 220.0)
	# thin bottom bar
	draw_line(Vector2(12, 624), Vector2(348, 624), U.col("#ffc857", 0.12), 1.0)


func _draw_banner(t: float) -> void:
	var bt: float = float(host.banner_t)
	if bt <= 0.0:
		return
	var txt: String = String(host.banner_text)
	var colr: Color = U.col(host.get("banner_color") if host.get("banner_color") != null else "#ffc857")
	var a: float = clampf(bt / 0.45, 0.0, 1.0)
	var slide: float = (1.0 - clampf((2.2 - bt) / 0.35, 0.0, 1.0)) * 10.0 if bt > 1.8 else 0.0
	var w: float = min(336.0, U.text_w(self, "bold", Vector2.ZERO, txt, 13.0) + 52.0)
	var rect := Rect2((360.0 - w) * 0.5, 86.0 - slide, w, 34.0)
	U.panel(self, rect, Color(0.03, 0.04, 0.07, 0.88 * a), 8, U.col(colr, 0.75 * a), 1, true)
	U.diamond(self, Vector2(rect.position.x + 16.0, rect.position.y + 17.0), 4.0, U.col(colr, a))
	U.diamond(self, Vector2(rect.end.x - 16.0, rect.position.y + 17.0), 4.0, U.col(colr, a))
	U.text(self, "bold", Vector2(rect.position.x, rect.position.y + 9.0), txt, 13.0, U.col("#fff1d0", a), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)


func _draw_ending_fade(e: GameEngine, t: float) -> void:
	if not e.finished:
		return
	# Soft fade behind the result overlay is handled by MenuView; add an edge vignette pulse.
	var pulse: float = 0.5 + 0.5 * sin(t * 2.2)
	draw_rect(Rect2(0, 0, 360, 640), Color(0.02, 0.02, 0.05, 0.18 + pulse * 0.08))