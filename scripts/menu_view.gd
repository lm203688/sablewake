class_name MenuView
extends Control
## Custom-drawn menus and overlays. Layout helpers are shared by drawing and hit-testing.

const D = preload("res://scripts/data.gd")
const U = preload("res://scripts/ui_kit.gd")

var host: Node
var _last_buttons: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	if host == null:
		return
	var t: float = float(host.ui_time)
	match String(host.screen):
		"title":
			_draw_title(t)
		"prepare":
			_draw_prepare(t)
		"daily":
			_draw_daily(t)
		"sanctum":
			_draw_sanctum(t)
		"compendium":
			_draw_compendium(t)
		"settings":
			_draw_settings(t)
		"help":
			_draw_help(t)
		"levelup":
			_draw_levelup(t)
		"pause":
			_draw_pause(t)
		"result":
			_draw_result(t)
		_:
			pass


# ---------------------------------------------------------------------------
# Shared layout + buttons
# ---------------------------------------------------------------------------

func _dims() -> Dictionary:
	var W: float = size.x
	var H: float = size.y
	var cw: float = min(340.0, W - 32.0)
	return {"W": W, "H": H, "cw": cw, "cx": (W - cw) * 0.5}


func _title_rects() -> Dictionary:
	var d := _dims()
	var W: float = d["W"]
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var by: float = clampf(H * 0.48, 336.0, 380.0)
	var r := {}
	r["emblem"] = Vector2(W * 0.5, by - 156.0)
	r["word"] = by - 116.0
	r["sub"] = by - 70.0
	r["tag"] = by - 44.0
	r["by"] = by
	r["info_y"] = by + 194.0
	r["quote_y"] = max(r["info_y"] + 42.0, H - 66.0)
	r["credits_y"] = H - 22.0
	r["begin"] = Rect2(cx, by, cw, 50.0)
	r["daily"] = Rect2(cx, by + 58.0, cw, 42.0)
	var bw: float = (cw - 16.0) / 3.0
	r["sanctum"] = Rect2(cx, by + 108.0, bw, 36.0)
	r["relics"] = Rect2(cx + bw + 8.0, by + 108.0, bw, 36.0)
	r["settings"] = Rect2(cx + (bw + 8.0) * 2.0, by + 108.0, bw, 36.0)
	var bw2: float = (cw - 10.0) / 2.0
	r["prepare"] = Rect2(cx, by + 151.0, bw2, 34.0)
	r["help"] = Rect2(cx + bw2 + 10.0, by + 151.0, bw2, 34.0)
	return r


func _prepare_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["back"] = Rect2(cx, 24.0, 70.0, 32.0)
	r["soot"] = Rect2(cx + cw - 88.0, 24.0, 88.0, 32.0)
	var gap: float = 6.0
	var top: float = 84.0
	var card_h: float = clampf((H - 268.0 - 5.0 * gap) / 5.0, 62.0, 88.0)
	var cards: Array = []
	for i in range(5):
		cards.append(Rect2(cx, top + float(i) * (card_h + gap), cw, card_h))
	r["cards"] = cards
	var threaten_y: float = top + 5.0 * (card_h + gap) + 6.0
	r["threat_label_y"] = threaten_y
	var chip_w: float = (cw - 12.0) / 3.0
	var chips: Array = []
	for i in range(3):
		chips.append(Rect2(cx + float(i) * (chip_w + 6.0), threaten_y + 16.0, chip_w, 30.0))
	r["chips"] = chips
	r["threat_desc_y"] = threaten_y + 52.0
	r["start"] = Rect2(cx, H - 66.0, cw, 48.0)
	r["tip_y"] = max(r["threat_desc_y"] + 22.0, r["start"].position.y - 34.0)
	return r


func _daily_rects() -> Dictionary:
	var d := _dims()
	var W: float = d["W"]
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["back"] = Rect2(cx, 24.0, 70.0, 32.0)
	var ph: float = min(430.0, H - 150.0)
	var py: float = max(76.0, (H - ph) * 0.46)
	r["panel"] = Rect2(cx, py, cw, ph)
	r["start"] = Rect2(cx + 16.0, py + ph - 62.0, cw - 32.0, 46.0)
	return r


func _sanctum_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["back"] = Rect2(cx, 24.0, 70.0, 32.0)
	r["soot"] = Rect2(cx + cw - 88.0, 24.0, 88.0, 32.0)
	var top: float = 86.0
	var gap: float = 6.0
	var row_h: float = clampf((H - top - 78.0 - 6.0 * gap) / 6.0, 60.0, 86.0)
	var rows: Array = []
	for i in range(6):
		rows.append(Rect2(cx, top + float(i) * (row_h + gap), cw, row_h))
	r["rows"] = rows
	r["row_h"] = row_h
	r["footer_y"] = H - 26.0
	return r


func _compendium_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["back"] = Rect2(cx, 24.0, 70.0, 32.0)
	var tw: float = (cw - 12.0) / 3.0
	r["tabs"] = [
		Rect2(cx, 74.0, tw, 34.0),
		Rect2(cx + tw + 6.0, 74.0, tw, 34.0),
		Rect2(cx + (tw + 6.0) * 2.0, 74.0, tw, 34.0),
	]
	var top: float = 118.0
	var tab: String = String(host.compendium_tab)
	var count: int = 10
	if tab == "shades":
		count = 14
	var gap: float = 4.0
	var row_h: float = clampf((H - top - 56.0 - float(count) * gap) / float(count), 29.0, 56.0)
	if tab == "shades":
		row_h = min(row_h, 38.0)
	var rows: Array = []
	for i in range(count):
		rows.append(Rect2(cx, top + float(i) * (row_h + gap), cw, row_h))
	r["rows"] = rows
	r["row_h"] = row_h
	return r


func _settings_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["back"] = Rect2(cx, 24.0, 70.0, 32.0)
	var rows: Array = []
	var keys: Array = ["music", "sfx", "shake", "damage_numbers"]
	var top: float = 86.0
	for i in range(4):
		rows.append(Rect2(cx, top + float(i) * 54.0, cw, 48.0))
	r["rows"] = rows
	r["keys"] = keys
	var info_y: float = top + 4.0 * 54.0 + 8.0
	r["info"] = Rect2(cx, info_y, cw, 78.0)
	r["reset"] = Rect2(cx, info_y + 92.0, cw, 44.0)
	r["confirm"] = Rect2(cx + 14.0, H * 0.5 - 104.0, cw - 28.0, 208.0)
	r["cancel"] = Rect2(cx + 28.0, H * 0.5 + 52.0, (cw - 70.0) * 0.5, 40.0)
	r["erase"] = Rect2(cx + 42.0 + (cw - 70.0) * 0.5, H * 0.5 + 52.0, (cw - 70.0) * 0.5, 40.0)
	return r


func _help_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["back"] = Rect2(cx, 24.0, 70.0, 32.0)
	r["skip"] = Rect2(cx + cw - 78.0, 24.0, 78.0, 32.0)
	r["panel"] = Rect2(cx, 122.0, cw, H - 122.0 - 142.0)
	r["dots_y"] = H - 124.0
	var bw: float = (cw - 10.0) / 2.0
	r["prev"] = Rect2(cx, H - 96.0, bw, 44.0)
	r["next"] = Rect2(cx + bw + 10.0, H - 96.0, bw, 44.0)
	return r


func _levelup_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var gap: float = 10.0
	var top: float = 92.0
	var card_h: float = clampf((H - top - 74.0 - 2.0 * gap) / 3.0, 112.0, 164.0)
	var cards: Array = []
	for i in range(3):
		cards.append(Rect2(cx, top + float(i) * (card_h + gap), cw, card_h))
	return {"cards": cards, "card_h": card_h, "hint_y": H - 36.0}


func _pause_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var py: float = clampf(H * 0.2, 110.0, 170.0)
	var ph: float = 356.0
	var r := {"panel": Rect2(cx, py, cw, ph)}
	r["resume"] = Rect2(cx + 18.0, py + ph - 188.0, cw - 36.0, 46.0)
	r["restart"] = Rect2(cx + 18.0, py + ph - 132.0, cw - 36.0, 40.0)
	r["abandon"] = Rect2(cx + 18.0, py + ph - 84.0, cw - 36.0, 40.0)
	return r


func _result_rects() -> Dictionary:
	var d := _dims()
	var H: float = d["H"]
	var cw: float = d["cw"]
	var cx: float = d["cx"]
	var r := {}
	r["panel"] = Rect2(cx, 32.0, cw, H - 64.0)
	var py: float = r["panel"].position.y
	var ph: float = r["panel"].size.y
	r["again"] = Rect2(cx + 16.0, py + ph - 154.0, cw - 32.0, 48.0)
	var bw: float = (cw - 44.0) * 0.5
	r["to_sanctum"] = Rect2(cx + 16.0, py + ph - 96.0, bw, 38.0)
	r["to_title"] = Rect2(cx + 28.0 + bw, py + ph - 96.0, bw, 38.0)
	return r


func build_buttons() -> Array:
	var out: Array = []
	match String(host.screen):
		"title":
			var r := _title_rects()
			for id in ["begin", "daily", "sanctum", "relics", "settings", "prepare", "help"]:
				out.append({"id": id, "rect": r[id]})
		"prepare":
			var r2 := _prepare_rects()
			out.append({"id": "back_title", "rect": r2["back"]})
			for i in range(D.CHARACTER_ORDER.size()):
				out.append({"id": "char:" + String(D.CHARACTER_ORDER[i]), "rect": r2["cards"][i]})
			for i in range(D.THREATS.size()):
				out.append({"id": "threat:" + String(D.THREATS[i]["id"]), "rect": r2["chips"][i]})
			out.append({"id": "start_run", "rect": r2["start"]})
		"daily":
			var r3 := _daily_rects()
			out.append({"id": "back_title", "rect": r3["back"]})
			out.append({"id": "start_daily", "rect": r3["start"]})
		"sanctum":
			var r4 := _sanctum_rects()
			out.append({"id": "back_title", "rect": r4["back"]})
			for i in range(D.META_ORDER.size()):
				out.append({"id": "meta:" + String(D.META_ORDER[i]), "rect": r4["rows"][i]})
		"compendium":
			var r5 := _compendium_rects()
			out.append({"id": "back_title", "rect": r5["back"]})
			for i in range(3):
				out.append({"id": "tab:" + String(["relics", "rites", "shades"][i]), "rect": r5["tabs"][i]})
		"settings":
			var r6 := _settings_rects()
			out.append({"id": "back_title", "rect": r6["back"]})
			for i in range(4):
				out.append({"id": "toggle:" + String(r6["keys"][i]), "rect": r6["rows"][i]})
			if bool(host.settings_reset_confirm):
				out.append({"id": "reset_cancel", "rect": r6["cancel"]})
				out.append({"id": "reset_confirm", "rect": r6["erase"]})
			else:
				out.append({"id": "reset_ask", "rect": r6["reset"]})
		"help":
			var r7 := _help_rects()
			out.append({"id": "help_close", "rect": r7["back"]})
			out.append({"id": "help_skip", "rect": r7["skip"]})
			out.append({"id": "help_prev", "rect": r7["prev"]})
			out.append({"id": "help_next", "rect": r7["next"]})
		"levelup":
			var r8 := _levelup_rects()
			var choices: Array = host.engine.get_choices() if host.engine != null else []
			for i in range(min(3, choices.size())):
				out.append({"id": "card:%d" % i, "rect": r8["cards"][i]})
		"pause":
			var r9 := _pause_rects()
			out.append({"id": "resume", "rect": r9["resume"]})
			out.append({"id": "restart", "rect": r9["restart"]})
			out.append({"id": "abandon", "rect": r9["abandon"]})
		"result":
			var r10 := _result_rects()
			out.append({"id": "again", "rect": r10["again"]})
			out.append({"id": "to_sanctum", "rect": r10["to_sanctum"]})
			out.append({"id": "to_title", "rect": r10["to_title"]})
	_last_buttons = out
	return out


# ---------------------------------------------------------------------------
# Backgrounds
# ---------------------------------------------------------------------------

func _draw_atmosphere(t: float, rose_y: float, rose_scale: float = 1.0, strength: float = 1.0) -> void:
	var W: float = size.x
	var H: float = size.y
	U.gradient_rect(self, Rect2(0, 0, W, H), Color("#141a31"), Color("#070910"))
	# Rose window
	var rc := Vector2(W * 0.5, rose_y)
	var rr: float = 104.0 * rose_scale
	U.glow(self, rc, rr * 2.1, U.col("#5b4bb7"), 0.20 * strength, 6)
	U.glow(self, rc, rr * 1.15, U.col("#ffc857"), 0.12 * strength, 4)
	for i in range(12):
		var a0: float = -PI + float(i) * TAU / 12.0
		var a1: float = a0 + TAU / 12.0
		var c1: Color = U.col("#5b4bb7") if i % 2 == 0 else U.col("#2dd4bf")
		var pts := PackedVector2Array([rc, rc + Vector2.from_angle(a0) * rr, rc + Vector2.from_angle(a1) * rr])
		draw_colored_polygon(pts, U.col(c1, 0.14 * strength))
		draw_arc(rc, rr, a0, a1, 10, U.col("#ffd166", 0.18 * strength), 1.0, true)
	draw_arc(rc, rr, 0.0, TAU, 48, U.col("#ffd166", 0.30 * strength), 1.8, true)
	draw_arc(rc, rr * 0.7, 0.0, TAU, 40, U.col("#ffd166", 0.22 * strength), 1.3, true)
	draw_arc(rc, rr * 0.34, 0.0, TAU, 28, U.col("#ffd166", 0.35 * strength), 1.6, true)
	for i in range(12):
		var a: float = float(i) * TAU / 12.0
		draw_line(rc + Vector2.from_angle(a) * rr * 0.34, rc + Vector2.from_angle(a) * rr, U.col("#ffd166", 0.13 * strength), 1.0, true)
		U.diamond(self, rc + Vector2.from_angle(a) * rr * 0.86, 3.0, U.col("#ffd166", 0.45 * strength))
	# Long shafts
	for i in range(4):
		var x0: float = W * 0.5 + (float(i) - 1.5) * 72.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - 11, rose_y + 30), Vector2(x0 + 11, rose_y + 30), Vector2(x0 + 46 + (i - 1.5) * 14, H), Vector2(x0 - 28 + (i - 1.5) * 14, H)]), U.col("#8ea2ff", 0.026 * strength))
	# Side pillars / shadow
	for side in [0.0, 1.0]:
		var px: float = 0.0 if side == 0.0 else W - 18.0
		U.hgradient_rect(self, Rect2(px, 0, 18.0, H), Color(0, 0, 0, 0.55) if side == 0.0 else Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0) if side == 0.0 else Color(0, 0, 0, 0.55))
		draw_rect(Rect2(px, 0, 4.0, H), U.col("#39415f", 0.12))
	# Embers
	for i in range(28):
		var fi: float = float(i)
		var ex: float = fmod(fi * 61.3 + sin(t * 0.3 + fi) * 26.0 + t * (fmod(fi, 3.0) - 1.0) * 6.0 + 1200.0, W + 20.0) - 10.0
		var ey: float = H - fmod(t * (16.0 + fmod(fi * 5.1, 20.0)) + fi * 43.0, H + 40.0) + 20.0
		var a2: float = 0.5 + 0.5 * sin(t * (1.1 + fmod(fi, 4.0) * 0.3) + fi)
		var cc: Color = U.col("#ffb347") if i % 3 != 0 else U.col("#c4b5fd")
		draw_circle(Vector2(ex, ey), 1.2 + fmod(fi, 2.2) * 0.6, U.col(cc, (0.12 + 0.32 * a2) * strength))
	U.gradient_rect(self, Rect2(0, H - 120, W, 120), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))


# ---------------------------------------------------------------------------
# Title
# ---------------------------------------------------------------------------

func _draw_title(t: float) -> void:
	var r := _title_rects()
	var W: float = size.x
	var H: float = size.y
	var cw: float = r["begin"].size.x
	var cx: float = r["begin"].position.x
	_draw_atmosphere(t, 142.0, 1.22, 1.0)
	# Central halo behind emblem
	var ec: Vector2 = r["emblem"]
	U.glow(self, ec, 118.0, U.col("#ff8a3d"), 0.16, 6)
	draw_arc(ec, 82.0, 0.0, TAU, 48, U.col("#ffd166", 0.20), 1.4, true)
	for i in range(16):
		var a: float = float(i) * TAU / 16.0 + t * 0.05
		draw_line(ec + Vector2.from_angle(a) * 86.0, ec + Vector2.from_angle(a) * (96.0 + sin(t * 2.0 + i) * 4.0), U.col("#ffd166", 0.26), 1.2, true)
	U.draw_lantern_emblem(self, ec, 0.92, t, true)
	# Wordmark
	var title := "SABLEWAKE"
	var f := U.font("bold")
	var tsize := 38
	var tw: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x
	var tx: float = (W - tw) * 0.5
	U.text(self, "bold", Vector2(tx + 2.0, float(r["word"]) + 2.0), title, tsize, Color(0, 0, 0, 0.65))
	U.text(self, "bold", Vector2(tx, float(r["word"])), title, tsize, U.col("#f6ead0"))
	# subtitle with ornaments
	var sub := "E M B E R   H O R D E"
	U.text(self, "bold", Vector2(cx, float(r["sub"])), sub, 11, U.col("#ffc857"), HORIZONTAL_ALIGNMENT_CENTER, cw)
	var sw: float = U.text_w(self, "bold", Vector2.ZERO, sub, 11)
	draw_line(Vector2(W * 0.5 - sw * 0.5 - 42.0, float(r["sub"]) + 8.0), Vector2(W * 0.5 - sw * 0.5 - 12.0, float(r["sub"]) + 8.0), U.col("#ffc857", 0.45), 1.2)
	draw_line(Vector2(W * 0.5 + sw * 0.5 + 12.0, float(r["sub"]) + 8.0), Vector2(W * 0.5 + sw * 0.5 + 42.0, float(r["sub"]) + 8.0), U.col("#ffc857", 0.45), 1.2)
	U.text(self, "regular", Vector2(cx, float(r["tag"])), "Carry the last flame through the dark.", 10, U.col("#d9c8a4", 0.92), HORIZONTAL_ALIGNMENT_CENTER, cw)
	# Buttons
	U.draw_button(self, r["begin"], "BEGIN VIGIL", "primary", false, 15)
	U.draw_button(self, r["daily"], "DAILY WATCH", "goldline", false, 12)
	# streak pill inside daily
	var ds: Dictionary = host.daily_status
	var streak: int = int(ds.get("streak", 0))
	var pill := Rect2(r["daily"].end.x - 88.0, r["daily"].position.y + 9.0, 78.0, 24.0)
	U.pill(self, pill, U.col("#ffc857", 0.16), U.col("#ffc857", 0.55), 1)
	U.flame(self, Vector2(pill.position.x + 16.0, pill.position.y + 18.0), 11.0, 6.0, U.col("#ff8a3d"), U.col("#ffe8a0"), sin(t * 8.0) * 1.0)
	U.text(self, "bold", Vector2(pill.position.x + 23.0, pill.position.y + 6.0), ("STREAK %d" % streak) if streak > 0 else "STREAK 0", 8, U.col("#ffe4a3"))
	U.draw_button(self, r["sanctum"], "SANCTUM", "ghost", false, 10)
	U.draw_button(self, r["relics"], "RELICS", "ghost", false, 11)
	U.draw_button(self, r["settings"], "SETTINGS", "ghost", false, 10)
	U.draw_button(self, r["prepare"], "LAMPLIGHTERS", "ghost", false, 10)
	U.draw_button(self, r["help"], "HOW TO PLAY", "ghost", false, 10)
	# Info line
	var sv = host.save
	var best_score: int = int(sv.data["best"].get("score", 0))
	var best_time: float = float(sv.data["best"].get("time", 0.0))
	var soot: int = int(sv.data["soot"])
	var info_y: float = r["info_y"]
	var iy: float = info_y
	U.draw_glyph(self, Vector2(cx + 18.0, iy + 7.0), 9.0, "soot", U.col("#ffc857"), t)
	U.text(self, "semibold", Vector2(cx + 32.0, iy), "%d SOOT" % soot, 9, U.col("#ffe4a3"))
	U.text(self, "semibold", Vector2(cx, iy), ("BEST %s  ·  WATCH %s" % [D.format_number(best_score), D.format_time(best_time)]) if best_score > 0 else "NO WATCH RECORDED YET", 9, U.col("#d9c8a4"), HORIZONTAL_ALIGNMENT_RIGHT, cw)
	U.text(self, "regular", Vector2(cx, iy + 18.0), "%s  ·  %s" % [String(D.CHARACTERS[host.selected_char]["name"]).to_upper(), String(host.selected_threat).to_upper()], 8.5, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_CENTER, cw)
	# Quote + credits
	var qline: String = D.LINES_INTRO[int(t / 7.0) % D.LINES_INTRO.size()]
	U.text(self, "regular", Vector2(cx + 6.0, r["quote_y"]), "“" + qline + "”", 8.5, U.col("#b8ab90", 0.82), HORIZONTAL_ALIGNMENT_CENTER, cw - 12.0)
	U.text(self, "semibold", Vector2(cx, r["credits_y"]), "PREMIUM  ·  OFFLINE  ·  NO ADS  ·  NO ACCOUNTS", 7.5, U.col("#7b7f96"), HORIZONTAL_ALIGNMENT_CENTER, cw)


# ---------------------------------------------------------------------------
# Prepare / Lamplighters
# ---------------------------------------------------------------------------

func _draw_prepare(t: float) -> void:
	var r := _prepare_rects()
	var sv = host.save
	_draw_atmosphere(t, 76.0, 0.9, 0.55)
	U.draw_button(self, r["back"], "‹ BACK", "ghost", false, 10)
	U.text(self, "bold", Vector2(r["back"].end.x + 6.0, 29.0), "LAMPLIGHTERS", 16, U.col("#f6ead0"))
	U.text(self, "regular", Vector2(r["back"].end.x + 7.0, 52.0), "Choose who carries the ember tonight.", 8.5, U.col("#9d917d"))
	_draw_soot_pill(r["soot"], t)
	for i in range(D.CHARACTER_ORDER.size()):
		var cid: String = D.CHARACTER_ORDER[i]
		var ch: Dictionary = D.CHARACTERS[cid]
		var rect: Rect2 = r["cards"][i]
		var unlocked: bool = sv.character_unlocked(cid)
		var selected: bool = String(host.selected_char) == cid
		var pc: Color = U.col(ch["palette"])
		var bg: Color = U.col("#1b1a2c", 0.96) if selected else U.col("#121727", 0.90)
		if not unlocked:
			bg = U.col("#0e111d", 0.84)
		U.panel(self, rect, bg, 11, (U.col(pc if unlocked else "#6b6e82", 0.95 if selected else 0.38)), 2 if selected else 1, selected)
		if selected:
			U.panel(self, Rect2(rect.position.x, rect.position.y + 10.0, 3.2, rect.size.y - 20.0), pc, 2)
			U.glow(self, Vector2(rect.position.x + 36.0, rect.position.y + rect.size.y * 0.5), 36.0, pc, 0.16, 4)
		var ps: float = clampf(rect.size.y / 102.0, 0.64, 0.80)
		U.draw_character_portrait(self, Vector2(rect.position.x + 38.0, rect.position.y + rect.size.y * 0.5 - 1.0), ps, cid, t, not unlocked)
		var tx: float = rect.position.x + 74.0
		var name_c: Color = U.col("#f6ead0") if unlocked else U.col("#777b92")
		U.text(self, "bold", Vector2(tx, rect.position.y + 8.0), String(ch["name"]), 13.5, name_c)
		U.text(self, "semibold", Vector2(tx, rect.position.y + 25.0), String(ch["title"]).to_upper(), 7.8, U.col(pc if unlocked else "#6b6e82", 0.9))
		var desc: String = String(ch["desc"]) if unlocked else ("Locked — " + String(ch["unlock_text"]))
		var desc_c: Color = U.col("#c7bca6") if unlocked else U.col("#ffc857", 0.82)
		var aw: float = rect.size.x - 74.0 - 14.0
		U.para(self, "regular", Vector2(tx, rect.position.y + 37.0), desc, 8.5, desc_c, aw, 10.6, HORIZONTAL_ALIGNMENT_LEFT, 2)
		# right-side status
		if unlocked:
			var best: Dictionary = sv.data["best_by_character"].get(cid, {})
			if not best.is_empty():
				U.text(self, "semibold", Vector2(rect.end.x - 102.0, rect.position.y + 8.0), D.format_number(int(best.get("score", 0))), 8.5, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_RIGHT, 72.0)
				if bool(best.get("victory", false)):
					U.star(self, Vector2(rect.end.x - 14.0, rect.position.y + 14.0), 4.5, 5, 0.44, U.col("#ffc857"))
			if selected:
				U.pill(self, Rect2(rect.end.x - 66.0, rect.end.y - 20.0, 56.0, 15.0), U.col(pc, 0.20), U.col(pc, 0.8), 1)
				U.text(self, "bold", Vector2(rect.end.x - 66.0, rect.end.y - 18.0), "CHOSEN", 6.8, U.col(pc), HORIZONTAL_ALIGNMENT_CENTER, 56.0)
		else:
			U.draw_glyph(self, Vector2(rect.end.x - 22.0, rect.position.y + 21.0), 10.0, "lock", U.col("#8d8b98"), t)
	# Threat chips
	U.text(self, "semibold", Vector2(r["cards"][0].position.x, r["threat_label_y"]), "THREAT LEVEL", 8.2, U.col("#9d917d"))
	for i in range(D.THREATS.size()):
		var th: Dictionary = D.THREATS[i]
		var rect2: Rect2 = r["chips"][i]
		var sel: bool = String(host.selected_threat) == String(th["id"])
		var tc_hex: String = "#ffc857" if String(th["id"]) == "cinder" else ("#ff8a3d" if String(th["id"]) == "flame" else "#a78bfa")
		var tc: Color = U.col(tc_hex)
		U.panel(self, rect2, U.col(tc, 0.20) if sel else U.col("#131827", 0.88), 8, U.col(tc, 0.9 if sel else 0.28), 2 if sel else 1)
		U.text(self, "bold", Vector2(rect2.position.x, rect2.position.y + 7.0), String(th["name"]).to_upper(), 10, U.col("#fff1d0") if sel else U.col("#c9bda7"), HORIZONTAL_ALIGNMENT_CENTER, rect2.size.x)
	var ts: Dictionary = D.THREATS[D.threat_index(String(host.selected_threat))]
	U.text(self, "regular", Vector2(r["cards"][0].position.x, r["threat_desc_y"]), String(ts["desc"]), 8.6, U.col("#b7ab94"), HORIZONTAL_ALIGNMENT_CENTER, r["cards"][0].size.x)
	# Tip or toast
	if float(host.toast_t) > 0.0:
		var ta: float = clampf(float(host.toast_t) / 0.5, 0.0, 1.0)
		U.text(self, "bold", Vector2(r["cards"][0].position.x + 12.0, r["tip_y"]), String(host.toast_text), 8.6, U.col("#ffe4a3", ta), HORIZONTAL_ALIGNMENT_CENTER, r["cards"][0].size.x - 24.0)
	else:
		var tip: String = D.TIPS[int(t / 6.0) % D.TIPS.size()]
		U.text(self, "regular", Vector2(r["cards"][0].position.x + 12.0, r["tip_y"]), "Tip: " + tip, 8.3, U.col("#8f8aa0"), HORIZONTAL_ALIGNMENT_CENTER, r["cards"][0].size.x - 24.0)
	var ch2: Dictionary = D.CHARACTERS[host.selected_char]
	var th2: Dictionary = D.THREATS[D.threat_index(String(host.selected_threat))]
	U.draw_button(self, r["start"], "SET OUT  ·  %s / %s" % [String(ch2["name"]).to_upper(), String(th2["name"]).to_upper()], "primary", false, 13)


func _draw_soot_pill(rect: Rect2, t: float) -> void:
	U.panel(self, rect, U.col("#16140c", 0.92), 16, U.col("#ffc857", 0.42), 1)
	U.draw_glyph(self, Vector2(rect.position.x + 18.0, rect.position.y + rect.size.y * 0.5), 9.5, "soot", U.col("#ffc857"), t)
	U.text(self, "bold", Vector2(rect.position.x + 32.0, rect.position.y + 9.0), str(int(host.save.data["soot"])), 11, U.col("#ffe4a3"))


# ---------------------------------------------------------------------------
# Daily
# ---------------------------------------------------------------------------

func _draw_daily(t: float) -> void:
	var r := _daily_rects()
	var ds: Dictionary = host.daily_status
	_draw_atmosphere(t, 122.0, 0.86, 0.7)
	U.draw_button(self, r["back"], "‹ BACK", "ghost", false, 10)
	U.text(self, "bold", Vector2(r["back"].end.x + 6.0, 24.0), "DAILY WATCH", 18, U.col("#f6ead0"))
	U.text(self, "regular", Vector2(r["back"].end.x + 7.0, 52.0), "One shared watch. One streak.", 8.5, U.col("#9d917d"))
	var p: Rect2 = r["panel"]
	U.panel(self, p, U.col("#121727", 0.93), 14, U.col("#ffc857", 0.38), 1, true)
	var ix: float = p.position.x + 20.0
	var iw: float = p.size.x - 40.0
	var iy: float = p.position.y + 18.0
	U.text(self, "semibold", Vector2(ix, iy), "TODAY’S WATCH", 8, U.col("#ffc857"))
	U.text(self, "bold", Vector2(ix, iy + 13.0), String(host.daily_date), 19, U.col("#f6ead0"))
	# Big streak block
	var sy: float = iy + 52.0
	U.draw_glyph(self, Vector2(ix + 22.0, sy + 24.0), 22.0, "soot", U.col("#ff8a3d"), t)
	U.text(self, "bold", Vector2(ix + 54.0, sy - 1.0), ("%d" % int(ds["streak"])) + (" DAY" if int(ds["streak"]) == 1 else " DAYS"), 29, U.col("#ffc857"))
	U.text(self, "semibold", Vector2(ix + 55.0, sy + 35.0), "CURRENT STREAK", 7.6, U.col("#9d917d"))
	var best_txt: String = "Best %s" % D.format_number(int(ds.get("best", 0)))
	if String(ds.get("best_date", "")) != "":
		best_txt += " · " + String(ds["best_date"])
	U.text(self, "semibold", Vector2(ix, sy + 62.0), best_txt, 9, U.col("#b7ab94"), HORIZONTAL_ALIGNMENT_LEFT, iw)
	if bool(ds.get("played_today", false)):
		U.pill(self, Rect2(p.end.x - 126.0, p.position.y + 20.0, 108.0, 24.0), U.col("#58d6c2", 0.16), U.col("#58d6c2", 0.6), 1)
		U.text(self, "bold", Vector2(p.end.x - 126.0, p.position.y + 27.0), "TODAY RECORDED", 7.3, U.col("#9ef2e6"), HORIZONTAL_ALIGNMENT_CENTER, 108.0)
	# Divider
	draw_line(Vector2(ix, sy + 84.0), Vector2(p.end.x - 20.0, sy + 84.0), U.col("#6b7597", 0.32), 1.0)
	# Rules list
	var ry: float = sy + 98.0
	var rules := [
		["ONE SEED", "Every lamplighter walks the same horde pattern today."],
		["WREN · CINDER", "Fixed lamplighter and threat; Sanctum rites are set aside."],
		["DAILY RECORD", "Your best score of the day is kept with your streak."],
		["PRACTICE COUNTS", "You may walk it again; the streak only advances once a day."],
	]
	for i in range(rules.size()):
		var yy: float = ry + float(i) * 38.0
		U.diamond(self, Vector2(ix + 5.0, yy + 7.0), 3.4, U.col("#ffc857"))
		U.text(self, "bold", Vector2(ix + 16.0, yy), String(rules[i][0]), 8.6, U.col("#ffe4a3"))
		U.para(self, "regular", Vector2(ix + 16.0, yy + 12.0), String(rules[i][1]), 8.4, U.col("#c7bca6"), iw - 16.0, 10.4, HORIZONTAL_ALIGNMENT_LEFT, 2)
	var label: String = "WALK IT AGAIN" if bool(ds.get("played_today", false)) else "BEGIN DAILY WATCH"
	U.draw_button(self, r["start"], label, "primary", false, 13)


# ---------------------------------------------------------------------------
# Sanctum
# ---------------------------------------------------------------------------

func _draw_sanctum(t: float) -> void:
	var r := _sanctum_rects()
	var sv = host.save
	_draw_atmosphere(t, 76.0, 0.9, 0.5)
	U.draw_button(self, r["back"], "‹ BACK", "ghost", false, 10)
	U.text(self, "bold", Vector2(r["back"].end.x + 6.0, 25.0), "SANCTUM", 18, U.col("#f6ead0"))
	U.text(self, "regular", Vector2(r["back"].end.x + 7.0, 52.0), "Permanent rites. Every future vigil burns brighter.", 8.4, U.col("#9d917d"))
	_draw_soot_pill(r["soot"], t)
	for i in range(D.META_ORDER.size()):
		var tid: String = D.META_ORDER[i]
		var md: Dictionary = D.META_DEFS[tid]
		var lvl: int = sv.meta_level(tid)
		var cost: int = sv.meta_cost(tid)
		var can: bool = sv.can_buy_meta(tid)
		var rect: Rect2 = r["rows"][i]
		var pc: Color = U.col(md["palette"])
		var maxed: bool = lvl >= 5
		U.panel(self, rect, U.col("#131827", 0.92) if not maxed else U.col("#171a24", 0.9), 10, U.col(pc, 0.55 if can else 0.22), 1, can)
		U.draw_glyph(self, Vector2(rect.position.x + 26.0, rect.position.y + rect.size.y * 0.5), 15.0, "passive", U.col(pc, 0.95 if not maxed else 0.6), t)
		U.text(self, "bold", Vector2(rect.position.x + 48.0, rect.position.y + 8.0), String(md["name"]), 12, U.col("#f6ead0") if not maxed else U.col("#c7bca6"))
		var aw: float = rect.size.x - 48.0 - 86.0
		U.para(self, "regular", Vector2(rect.position.x + 48.0, rect.position.y + 24.0), String(md["desc"]), 8.2, U.col("#b7ab94"), aw, 10.0, HORIZONTAL_ALIGNMENT_LEFT, 2)
		# 5 pips
		for k in range(5):
			var pp := Vector2(rect.position.x + 52.0 + float(k) * 11.0, rect.end.y - 10.0)
			if k < lvl:
				draw_circle(pp, 3.0, pc)
				draw_circle(pp, 1.0, U.col("#fff6dc"))
			else:
				draw_arc(pp, 3.0, 0.0, TAU, 12, U.col("#6b7597", 0.65), 1.0, true)
		# cost pill
		var pr := Rect2(rect.end.x - 78.0, rect.position.y + rect.size.y * 0.5 - 13.0, 66.0, 26.0)
		if maxed:
			U.pill(self, pr, U.col("#ffc857", 0.16), U.col("#ffc857", 0.6), 1)
			U.text(self, "bold", Vector2(pr.position.x, pr.position.y + 6.0), "MAX", 9, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
		else:
			U.pill(self, pr, U.col("#ffc857") if can else U.col("#1c2133"), U.col("#ffe4a3") if can else U.col("#6b7597", 0.5), 1)
			U.text(self, "bold", Vector2(pr.position.x - 4.0, pr.position.y + 6.0), str(cost), 9.5, U.col("#1a140a") if can else U.col("#8d8b98"), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 4.0)
			U.draw_glyph(self, Vector2(pr.end.x - 13.0, pr.position.y + 13.0), 7.0, "soot", U.col("#ffc857") if can else U.col("#6b707f"), t)
	U.text(self, "regular", Vector2(16.0, r["footer_y"]), "Tap a rite to kindle it. Soot is earned in every vigil.", 8.2, U.col("#7f849b"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 32.0)


# ---------------------------------------------------------------------------
# Compendium
# ---------------------------------------------------------------------------

func _enemy_blurb(eid: String) -> String:
	if D.BOSS_DEFS.has(eid):
		var b: Dictionary = D.BOSS_DEFS[eid]
		var ab: Array = b["abilities"]
		var names := {"ring": "bullet rings", "summon": "summons", "fan": "aimed fans", "dash": "charges", "puddles": "cinder puddles"}
		var parts: Array = []
		for a in ab:
			parts.append(names.get(a, a))
		var joined := ""
		for j in range(parts.size()):
			if j > 0:
				joined += ", "
			joined += String(parts[j])
		return "Boss · %s. Uses %s." % [String(b.get("title", "")), joined]
	var d: Dictionary = D.ENEMY_DEFS[eid]
	match String(d["behavior"]):
		"zigzag":
			return "Swarm · weaves toward you. Fragile alone."
		"ranged":
			return "Controls space: keeps its distance and fires bolts."
		"dash":
			return "Winds up, then lunges across the floor."
		"orbit_ranged":
			return "Circles you and spits three-way rings."
		_:
			if int(d.get("split", 0)) > 0:
				return "Splits into two Motes when it falls."
			if float(d.get("armor", 0.0)) > 0.0:
				return "Armoured husk. Fast weapons waste hits on it."
			return "Relentless walker. Easy to cinder-chain in packs."


func _draw_compendium(t: float) -> void:
	var r := _compendium_rects()
	var sv = host.save
	_draw_atmosphere(t, 76.0, 0.9, 0.45)
	U.draw_button(self, r["back"], "‹ BACK", "ghost", false, 10)
	U.text(self, "bold", Vector2(r["back"].end.x + 6.0, 25.0), "COMPENDIUM", 18, U.col("#f6ead0"))
	var found: int = 0
	for k in D.WEAPON_ORDER:
		if sv.data["compendium"].has(k):
			found += 1
	for k2 in D.PASSIVE_ORDER:
		if sv.data["compendium"].has(k2):
			found += 1
	U.text(self, "semibold", Vector2(r["back"].end.x + 7.0, 52.0), "%d / 20 relics & rites discovered" % found, 8.3, U.col("#9d917d"))
	var tabs := ["relics", "rites", "shades"]
	var labels := ["RELICS", "RITES", "SHADES"]
	for i in range(3):
		var rect: Rect2 = r["tabs"][i]
		var sel: bool = String(host.compendium_tab) == tabs[i]
		U.panel(self, rect, U.col("#ffc857", 0.16) if sel else U.col("#111624", 0.85), 8, U.col("#ffc857", 0.8 if sel else 0.22), 1)
		U.text(self, "bold", Vector2(rect.position.x, rect.position.y + 9.0), labels[i], 9.6, U.col("#ffe4a3") if sel else U.col("#a9a08f"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	var tab: String = String(host.compendium_tab)
	var rows: Array = r["rows"]
	if tab == "relics":
		for i in range(D.WEAPON_ORDER.size()):
			var wid: String = D.WEAPON_ORDER[i]
			var wd: Dictionary = D.WEAPONS[wid]
			var evo: Dictionary = D.WEAPONS[wd["evo"]]
			var pair: Dictionary = D.PASSIVES[wd["pair"]]
			var rect2: Rect2 = rows[i]
			var known: bool = sv.data["compendium"].has(wid)
			var pc: Color = U.col(wd["palette"])
			U.panel(self, rect2, U.col("#121727", 0.88), 8, U.col(pc, 0.30 if known else 0.14), 1)
			U.draw_glyph(self, Vector2(rect2.position.x + 22.0, rect2.position.y + rect2.size.y * 0.5), min(14.0, rect2.size.y * 0.36), String(wd["kind"]), U.col(pc, 0.95 if known else 0.45), t)
			U.text(self, "bold", Vector2(rect2.position.x + 42.0, rect2.position.y + 5.0), String(wd["name"]), 10.8, U.col("#f6ead0") if known else U.col("#b9b2a1"))
			U.text(self, "semibold", Vector2(rect2.end.x - 78.0, rect2.position.y + 6.0), String(wd["tag"]).to_upper(), 7.2, U.col(pc, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 68.0)
			if rect2.size.y >= 44.0:
				U.para(self, "regular", Vector2(rect2.position.x + 42.0, rect2.position.y + 19.0), String(wd["desc"]), 8.1, U.col("#b7ab94"), rect2.size.x - 52.0, 9.8, HORIZONTAL_ALIGNMENT_LEFT, 1)
				U.text(self, "semibold", Vector2(rect2.position.x + 42.0, rect2.end.y - 13.0), "Lv5 + %s → %s" % [String(pair["name"]), String(evo["name"])], 7.7, U.col("#ffc857", 0.88))
			else:
				U.text(self, "regular", Vector2(rect2.position.x + 42.0, rect2.position.y + 19.0), "Lv5 + %s → %s" % [String(pair["name"]), String(evo["name"])], 7.8, U.col("#d0bea0"))
	elif tab == "rites":
		for i in range(D.PASSIVE_ORDER.size()):
			var pid: String = D.PASSIVE_ORDER[i]
			var pd: Dictionary = D.PASSIVES[pid]
			var rect3: Rect2 = rows[i]
			var known2: bool = sv.data["compendium"].has(pid)
			var pc2: Color = U.col(pd["palette"])
			U.panel(self, rect3, U.col("#121727", 0.88), 8, U.col(pc2, 0.30 if known2 else 0.14), 1)
			U.draw_glyph(self, Vector2(rect3.position.x + 22.0, rect3.position.y + rect3.size.y * 0.5), min(14.0, rect3.size.y * 0.36), "passive", U.col(pc2, 0.95 if known2 else 0.45), t)
			U.text(self, "bold", Vector2(rect3.position.x + 42.0, rect3.position.y + 5.0), String(pd["name"]), 10.8, U.col("#f6ead0") if known2 else U.col("#b9b2a1"))
			U.text(self, "semibold", Vector2(rect3.end.x - 78.0, rect3.position.y + 6.0), "RITE · 5 LV", 7.2, U.col(pc2, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 68.0)
			U.para(self, "regular", Vector2(rect3.position.x + 42.0, rect3.position.y + 19.0), String(pd["desc"]), 8.2, U.col("#b7ab94"), rect3.size.x - 52.0, 10.0, HORIZONTAL_ALIGNMENT_LEFT, 2)
	else:
		var ids: Array = D.ENEMY_DEFS.keys() + D.BOSS_ORDER
		for i in range(ids.size()):
			var eid: String = ids[i]
			var is_boss: bool = D.BOSS_DEFS.has(eid)
			var ed: Dictionary = D.BOSS_DEFS[eid] if is_boss else D.ENEMY_DEFS[eid]
			var rect4: Rect2 = rows[i]
			var ec: Color = U.col(ed["color"])
			U.panel(self, rect4, U.col("#121727", 0.86) if not is_boss else U.col("#191522", 0.92), 8, U.col(ec, 0.42 if is_boss else 0.22), 1)
			draw_circle(Vector2(rect4.position.x + 20.0, rect4.position.y + rect4.size.y * 0.5), 9.5, U.col(ec, 0.24))
			U.diamond(self, Vector2(rect4.position.x + 20.0, rect4.position.y + rect4.size.y * 0.5), 5.0, ec)
			if is_boss:
				U.star(self, Vector2(rect4.position.x + 20.0, rect4.position.y + rect4.size.y * 0.5), 8.0, 5, 0.42, U.col("#ffc857", 0.55), 0.0)
			U.text(self, "bold", Vector2(rect4.position.x + 38.0, rect4.position.y + 2.0), String(ed["name"]), 9.8 if is_boss else 9.3, U.col("#f6ead0"))
			U.text(self, "regular", Vector2(rect4.position.x + 38.0, rect4.position.y + (16.0 if is_boss else 14.0)), _enemy_blurb(eid), 7.6 if is_boss else 7.2, U.col("#b7ab94"), HORIZONTAL_ALIGNMENT_LEFT, rect4.size.x - 46.0)
	U.text(self, "regular", Vector2(16.0, size.y - 22.0), "Relics and rites are discovered by carrying them through a watch.", 7.9, U.col("#7f849b"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 32.0)


# ---------------------------------------------------------------------------
# Settings + Help
# ---------------------------------------------------------------------------

func _draw_settings(t: float) -> void:
	var r := _settings_rects()
	_draw_atmosphere(t, 76.0, 0.9, 0.45)
	U.draw_button(self, r["back"], "‹ BACK", "ghost", false, 10)
	U.text(self, "bold", Vector2(r["back"].end.x + 6.0, 25.0), "SETTINGS", 18, U.col("#f6ead0"))
	var labels := {"music": ["MUSIC", "A low cathedral drone, synthesized on device."], "sfx": ["SOUND EFFECTS", "Weapon, cinder and interface sounds."], "shake": ["SCREEN SHAKE", "Impact rumble on bursts and boss blows."], "damage_numbers": ["DAMAGE NUMBERS", "Show floating damage values on hits."]}
	for i in range(4):
		var rect: Rect2 = r["rows"][i]
		var key: String = r["keys"][i]
		var on: bool = bool(host.save.get_setting(key, true))
		U.panel(self, rect, U.col("#121727", 0.90), 9, U.col("#5b6588", 0.35), 1)
		U.text(self, "bold", Vector2(rect.position.x + 14.0, rect.position.y + 8.0), String(labels[key][0]), 10.5, U.col("#f6ead0"))
		U.text(self, "regular", Vector2(rect.position.x + 14.0, rect.position.y + 25.0), String(labels[key][1]), 8.0, U.col("#a49b8a"))
		var tr := Rect2(rect.end.x - 66.0, rect.position.y + rect.size.y * 0.5 - 13.0, 52.0, 26.0)
		U.pill(self, tr, U.col("#ffc857") if on else U.col("#242a3e"), U.col("#ffe4a3") if on else U.col("#69708a"), 1)
		draw_circle(Vector2(tr.position.x + (38.0 if on else 14.0), tr.position.y + 13.0), 9.0, U.col("#1a140a") if on else U.col("#a7acbd"))
		U.text(self, "bold", Vector2(tr.position.x + (4.0 if on else 21.0), tr.position.y + 6.0), "ON" if on else "OFF", 7.2, U.col("#1a140a") if on else U.col("#d2d6e4"))
	var info: Rect2 = r["info"]
	U.panel(self, info, U.col("#101522", 0.78), 9, U.col("#5b6588", 0.28), 1)
	U.text(self, "bold", Vector2(info.position.x + 14.0, info.position.y + 10.0), "PRIVATE BY DESIGN", 8.8, U.col("#ffe4a3"))
	U.para(self, "regular", Vector2(info.position.x + 14.0, info.position.y + 26.0), "Sablewake is fully offline. Progress, settings and records live only on this device. No accounts, no analytics, no advertising, no purchases.", 8.2, U.col("#b7ab94"), info.size.x - 28.0, 10.8, HORIZONTAL_ALIGNMENT_LEFT, 4)
	U.text(self, "regular", Vector2(info.position.x + 14.0, info.end.y - 15.0), D.APP_NAME + "  v" + D.VERSION + "  ·  " + D.BUNDLE_ID, 7.2, U.col("#777b92"))
	U.draw_button(self, r["reset"], "RESET ALL PROGRESS", "danger", false, 10)
	U.text(self, "regular", Vector2(16.0, r["reset"].end.y + 16.0), "Resetting erases soot, rites, unlock records and best scores.", 7.9, U.col("#8f8aa0"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 32.0)
	if bool(host.settings_reset_confirm):
		draw_rect(Rect2(0, 0, size.x, size.y), Color(0.01, 0.015, 0.03, 0.82))
		var c: Rect2 = r["confirm"]
		U.panel(self, c, U.col("#171322", 0.98), 14, U.col("#e24c57", 0.8), 2, true)
		U.text(self, "bold", Vector2(c.position.x, c.position.y + 20.0), "ERASE EVERY VIGIL?", 14, U.col("#ffd9dc"), HORIZONTAL_ALIGNMENT_CENTER, c.size.x)
		U.para(self, "regular", Vector2(c.position.x + 18.0, c.position.y + 50.0), "This permanently removes all soot, Sanctum rites, unlocked lamplighters, daily streaks and best scores from this device. It cannot be undone.", 8.8, U.col("#c7bca6"), c.size.x - 36.0, 12.0, HORIZONTAL_ALIGNMENT_CENTER)
		U.draw_button(self, r["cancel"], "KEEP MY VIGIL", "ghost", false, 10)
		U.draw_button(self, r["erase"], "ERASE", "danger", false, 10)


func _draw_help(t: float) -> void:
	var r := _help_rects()
	var page: int = clamp(int(host.help_page), 0, D.HELP_PAGES.size() - 1)
	var pg: Dictionary = D.HELP_PAGES[page]
	_draw_atmosphere(t, 70.0, 0.85, 0.5)
	U.draw_button(self, r["back"], "‹ CLOSE", "ghost", false, 9)
	U.text(self, "bold", Vector2(r["back"].end.x + 6.0, 26.0), "HOW TO PLAY", 17, U.col("#f6ead0"))
	U.draw_button(self, r["skip"], "SKIP", "ghost", false, 9)
	var p: Rect2 = r["panel"]
	U.panel(self, p, U.col("#111624", 0.92), 14, U.col("#ffc857", 0.32), 1)
	# page number
	var ix: float = p.position.x + 20.0
	var iw: float = p.size.x - 40.0
	U.text(self, "bold", Vector2(ix, p.position.y + 18.0), "0%d / 0%d" % [page + 1, D.HELP_PAGES.size()], 8.5, U.col("#ffc857"))
	U.draw_glyph(self, Vector2(p.end.x - 34.0, p.position.y + 32.0), 16.0, "soot" if page == 3 else ("bolt" if page == 0 else ("chain" if page == 1 else "passive")), U.col("#ffc857"), t)
	U.text(self, "bold", Vector2(ix, p.position.y + 38.0), String(pg["title"]), 21, U.col("#f6ead0"))
	var body_end: float = U.para(self, "regular", Vector2(ix, p.position.y + 76.0), String(pg["body"]), 10.8, U.col("#c7bca6"), iw, 16.0, HORIZONTAL_ALIGNMENT_LEFT)
	var art_top: float = body_end + 18.0
	if p.end.y - 18.0 - art_top > 60.0:
		_draw_help_art(page, Rect2(ix, art_top, iw, p.end.y - 18.0 - art_top), t)
	# Page dots
	for i in range(D.HELP_PAGES.size()):
		var dx: float = size.x * 0.5 + (float(i) - float(D.HELP_PAGES.size() - 1) * 0.5) * 18.0
		if i == page:
			draw_circle(Vector2(dx, r["dots_y"]), 4.0, U.col("#ffc857"))
		else:
			draw_arc(Vector2(dx, r["dots_y"]), 3.6, 0.0, TAU, 14, U.col("#7c8198"), 1.2, true)
	var last: bool = page == D.HELP_PAGES.size() - 1
	U.draw_button(self, r["prev"], "‹ PREVIOUS", "ghost", page == 0, 10)
	var next_label: String = ("LIGHT THE LANTERN" if bool(host.help_launch) else "DONE") if last else "NEXT ›"
	U.draw_button(self, r["next"], next_label, "primary", false, 11)


# ---------------------------------------------------------------------------
# In-run overlays
# ---------------------------------------------------------------------------

func _draw_levelup(t: float) -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.015, 0.02, 0.04, 0.90))
	var r := _levelup_rects()
	var e: GameEngine = host.engine
	if e == null:
		return
	var W: float = size.x
	U.glow(self, Vector2(W * 0.5, 34.0), 220.0, U.col("#ff8a3d"), 0.16, 6)
	U.text(self, "bold", Vector2(16.0, 24.0), "LEVEL %d" % e.level, 25, U.col("#ffc857"), HORIZONTAL_ALIGNMENT_CENTER, W - 32.0)
	U.text(self, "semibold", Vector2(16.0, 58.0), "STOKE THE FLAME  ·  CHOOSE ONE", 8.8, U.col("#d9c8a4"), HORIZONTAL_ALIGNMENT_CENTER, W - 32.0)
	if e.pending_levels > 1:
		U.pill(self, Rect2(W * 0.5 + 72.0, 18.0, 76.0, 20.0), U.col("#ffc857", 0.18), U.col("#ffc857", 0.65), 1)
		U.text(self, "bold", Vector2(W * 0.5 + 72.0, 23.0), "+%d MORE" % (e.pending_levels - 1), 7.5, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 76.0)
	var choices: Array = e.get_choices()
	for i in range(min(3, choices.size())):
		var c: Dictionary = choices[i]
		var rect: Rect2 = r["cards"][i]
		var pc: Color = U.col(c.get("palette", "#ffc857"))
		var is_evo: bool = String(c["kind"]) == "evolve"
		var bg: Color = U.col("#231c12", 0.97) if is_evo else U.col("#141a2c", 0.96)
		U.panel(self, rect, bg, 12, U.col("#ffc857" if is_evo else pc, 0.95 if is_evo else 0.55), 2, true)
		if is_evo:
			U.glow(self, Vector2(rect.end.x - 44.0, rect.position.y + 40.0), 50.0, U.col("#ffc857"), 0.22, 4)
		# accent strip
		U.panel(self, Rect2(rect.position.x, rect.position.y + 12.0, 4.0, rect.size.y - 24.0), pc, 2)
		# Icon
		var glyph_kind := _choice_glyph(c)
		U.draw_glyph(self, Vector2(rect.position.x + 38.0, rect.position.y + rect.size.y * 0.5), clampf(rect.size.y * 0.19, 17.0, 23.0), glyph_kind, pc, t)
		# Tag
		var tag: String = String(c.get("tag", ""))
		var tag_rect := Rect2(rect.position.x + 72.0, rect.position.y + 10.0, max(72.0, U.text_w(self, "bold", Vector2.ZERO, tag, 7.6) + 18.0), 18.0)
		U.pill(self, tag_rect, U.col(pc, 0.18), U.col(pc, 0.6), 1)
		U.text(self, "bold", Vector2(tag_rect.position.x, tag_rect.position.y + 4.0), tag.to_upper(), 7.6, U.col(pc), HORIZONTAL_ALIGNMENT_CENTER, tag_rect.size.x)
		if is_evo:
			U.star(self, Vector2(rect.end.x - 24.0, rect.position.y + 24.0), 9.0, 5, 0.44, U.col("#ffc857"), t * 0.3)
		# Name & desc
		U.text(self, "bold", Vector2(rect.position.x + 72.0, rect.position.y + 32.0), String(c["name"]), 16 if not is_evo else 18, U.col("#ffe4a3") if is_evo else U.col("#f6ead0"))
		U.para(self, "regular", Vector2(rect.position.x + 72.0, rect.position.y + 56.0), String(c["desc"]), 9.2, U.col("#c7bca6"), rect.size.x - 88.0, 11.8, HORIZONTAL_ALIGNMENT_LEFT, 3 if rect.size.y >= 128.0 else 2)
		U.text(self, "semibold", Vector2(rect.end.x - 98.0, rect.end.y - 16.0), "TAP TO CLAIM", 7.2, U.col(pc, 0.88), HORIZONTAL_ALIGNMENT_RIGHT, 86.0)
	U.text(self, "regular", Vector2(16.0, r["hint_y"]), "Every pick also restores 5% health.  Six relics + six rites make a full build.", 8.0, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 32.0)


func _draw_help_art(page: int, area: Rect2, t: float) -> void:
	# Compact illustrated cheat-sheet at the bottom of each help page.
	U.panel(self, area, U.col("#0c1120", 0.72), 10, U.col("#5b6588", 0.25), 1)
	var cy: float = area.position.y + area.size.y * 0.5
	var ax0: float = area.position.x
	var aw: float = area.size.x
	match page:
		0:
			# Thumb drag + auto attack diagram
			var a := Vector2(ax0 + 56.0, cy + 14.0)
			var b := Vector2(ax0 + 108.0, cy - 8.0)
			U.glow(self, a, 22.0, U.col("#ffc857"), 0.28, 3)
			draw_arc(a, 10.0, 0.0, TAU, 20, U.col("#ffc857", 0.9), 2.0, true)
			draw_circle(a, 4.0, U.col("#ffe4a3"))
			for k in range(3):
				draw_arc(b, 6.0 + float(k) * 7.0, 0.0, TAU, 16, U.col("#58d6c2", 0.35 - float(k) * 0.08), 1.2, true)
			draw_line(a + Vector2(10, -2), b, U.col("#ffc857", 0.5), 1.4, true)
			U.diamond(self, b, 4.0, U.col("#58d6c2"))
			U.text(self, "semibold", Vector2(ax0 + 124.0, cy - 14.0), "DRAG TO MOVE", 8, U.col("#ffe4a3"))
			U.text(self, "regular", Vector2(ax0 + 124.0, cy + 2.0), "Relics fire on their own\nwhile you kite the horde.", 7, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_LEFT, aw - 134.0)
		1:
			var xs: Array = [ax0 + 38.0, ax0 + 104.0, ax0 + 170.0]
			for k in range(xs.size()):
				var p: Vector2 = Vector2(xs[k], cy + (8.0 if k == 1 else -8.0))
				U.diamond(self, p, 10.0, U.col("#2a3350"))
				U.diamond(self, p, 6.0, U.col("#ff8a3d" if k < 2 else "#ffe08a"))
				if k < xs.size() - 1:
					U.wavy_line(self, p, Vector2(xs[k + 1], cy + (-8.0 if k == 0 else 8.0)), U.col("#ff8a3d", 0.8), 2.2, 5)
			U.text(self, "semibold", Vector2(ax0 + 206.0, cy - 14.0), "CINDER SPREADS", 8, U.col("#ffe4a3"))
			U.para(self, "regular", Vector2(ax0 + 206.0, cy + 2.0), "Tag packs, then\nlet one death\nlight the next.", 7, U.col("#9d917d"), aw - 214.0, 10.0, HORIZONTAL_ALIGNMENT_LEFT, 3)
		2:
			var c1 := Rect2(ax0 + 12.0, cy - 20.0, 70.0, 40.0)
			U.panel(self, c1, U.col("#141a2c"), 6, U.col("#7c86a8", 0.5), 1)
			U.text(self, "bold", Vector2(c1.position.x, c1.position.y + 6.0), "RELIC LV 5", 7, U.col("#c7bca6"), HORIZONTAL_ALIGNMENT_CENTER, c1.size.x)
			U.text(self, "bold", Vector2(c1.position.x, c1.position.y + 20.0), "+ RITE LV 3", 7, U.col("#58d6c2"), HORIZONTAL_ALIGNMENT_CENTER, c1.size.x)
			var ax: float = c1.end.x + 18.0
			draw_line(Vector2(ax, cy), Vector2(ax + 22.0, cy), U.col("#ffc857", 0.8), 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(ax + 22.0, cy - 5.0), Vector2(ax + 32.0, cy), Vector2(ax + 22.0, cy + 5.0)]), U.col("#ffc857"))
			var c2 := Rect2(ax + 38.0, cy - 22.0, 86.0, 44.0)
			U.panel(self, c2, U.col("#231c12"), 6, U.col("#ffc857", 0.9), 1, true)
			U.star(self, Vector2(c2.end.x - 12.0, c2.position.y + 12.0), 5.0, 5, 0.44, U.col("#ffc857"))
			U.text(self, "bold", Vector2(c2.position.x, c2.position.y + 7.0), "AWAKENED", 8, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, c2.size.x)
			U.text(self, "semibold", Vector2(c2.position.x, c2.position.y + 23.0), "gold card", 7, U.col("#ffc857"), HORIZONTAL_ALIGNMENT_CENTER, c2.size.x)
			U.para(self, "regular", Vector2(c2.end.x + 10.0, cy - 14.0), "Then seek the\nnext pairing.", 7, U.col("#9d917d"), aw - (c2.end.x - ax0) - 18.0, 10.0, HORIZONTAL_ALIGNMENT_LEFT, 3)
		3:
			var bc := Vector2(ax0 + 42.0, cy)
			U.glow(self, bc, 34.0, U.col("#ff8a3d"), 0.28, 4)
			draw_circle(bc, 23.0, U.col("#20150d", 0.9))
			draw_arc(bc, 23.0, 0.0, TAU, 28, U.col("#ffc857"), 2.2, true)
			U.flame(self, bc + Vector2(0, 9.0), 22.0 + sin(t * 7.0) * 1.5, 14.0, U.col("#ff8a3d"), U.col("#ffe8a0"), sin(t * 6.0) * 1.2)
			U.text(self, "semibold", Vector2(ax0 + 82.0, cy - 16.0), "WICK BURST", 8, U.col("#ffe4a3"))
			U.para(self, "regular", Vector2(ax0 + 82.0, cy - 1.0), "Spend a charge to clear space and\ngain a brief ward. Refills as you fight.", 7, U.col("#9d917d"), aw - 92.0, 10.0, HORIZONTAL_ALIGNMENT_LEFT, 3)


func _choice_glyph(c: Dictionary) -> String:
	match String(c["kind"]):
		"passive_new", "passive_up":
			return "passive"
		"weapon_new", "weapon_up":
			var wd: Dictionary = D.WEAPONS.get(String(c.get("weapon", "")), {})
			return String(wd.get("kind", "bolt"))
		"evolve":
			var ed: Dictionary = D.WEAPONS.get(String(c.get("weapon", "")), {})
			return String(ed.get("kind", "bolt"))
		_:
			return "soot"


func _draw_pause(t: float) -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.015, 0.02, 0.04, 0.78))
	var r := _pause_rects()
	var p: Rect2 = r["panel"]
	U.panel(self, p, U.col("#111624", 0.98), 15, U.col("#ffc857", 0.45), 1, true)
	var e: GameEngine = host.engine
	U.text(self, "bold", Vector2(p.position.x, p.position.y + 22.0), "WATCH PAUSED", 22, U.col("#f6ead0"), HORIZONTAL_ALIGNMENT_CENTER, p.size.x)
	U.text(self, "semibold", Vector2(p.position.x, p.position.y + 56.0), "The dark waits. Take a breath.", 9.2, U.col("#b7ab94"), HORIZONTAL_ALIGNMENT_CENTER, p.size.x)
	if e != null:
		# stats row
		var sy: float = p.position.y + 88.0
		var vals := [["TIME", D.format_time(e.time)], ["LEVEL", str(e.level)], ["KILLS", D.format_number(e.kills)]]
		for i in range(3):
			var cx: float = p.position.x + p.size.x * (float(i) + 0.5) / 3.0
			U.text(self, "bold", Vector2(cx - 50.0, sy), String(vals[i][1]), 17, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 100.0)
			U.text(self, "semibold", Vector2(cx - 50.0, sy + 23.0), String(vals[i][0]), 7.4, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_CENTER, 100.0)
		# current build glyphs
		var bx: float = p.position.x + 24.0
		var by: float = p.position.y + 138.0
		for w in e.weapons:
			var wd: Dictionary = D.WEAPONS[w["id"]]
			U.draw_glyph(self, Vector2(bx + 12.0, by), 11.5, String(wd["kind"]), U.col(wd["palette"]), t)
			bx += 27.0
			if bx > p.end.x - 38.0:
				break
		U.text(self, "regular", Vector2(p.position.x + 20.0, p.position.y + 158.0), "Cinder marks explode. Wick Burst is on the ember seal.", 8.0, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_CENTER, p.size.x - 40.0)
	U.draw_button(self, r["resume"], "RESUME THE WATCH", "primary", false, 12)
	U.draw_button(self, r["restart"], "RESTART RUN", "ghost", false, 10.5)
	U.draw_button(self, r["abandon"], "ABANDON RUN", "danger", false, 10.5)


func _draw_result(t: float) -> void:
	var summary: Dictionary = host.result_summary
	if summary.is_empty():
		return
	var victory: bool = bool(summary.get("victory", false))
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.015, 0.02, 0.04, 0.80))
	var r := _result_rects()
	var p: Rect2 = r["panel"]
	var theme: Color = U.col("#ffc857") if victory else U.col("#a78bfa")
	# celebratory or mournful halo
	U.glow(self, Vector2(size.x * 0.5, p.position.y + 70.0), 190.0, theme, 0.18, 5)
	U.panel(self, p, U.col("#121625", 0.985) if not victory else U.col("#171610", 0.985), 15, U.col(theme, 0.55), 1, true)
	var cx: float = p.position.x
	var cw: float = p.size.x
	var ix: float = cx + 18.0
	var iw: float = cw - 36.0
	var y: float = p.position.y + 18.0
	U.text(self, "semibold", Vector2(cx, y), "DAWN WATCH" if victory else "THE WATCH ENDS", 8.2, U.col(theme), HORIZONTAL_ALIGNMENT_CENTER, cw)
	y += 14.0
	U.text(self, "bold", Vector2(cx, y), "VICTORY" if victory else "FALLEN TO DARK", 29, U.col("#ffe4a3") if victory else U.col("#e4dcff"), HORIZONTAL_ALIGNMENT_CENTER, cw)
	y += 38.0
	var reason: String = String(summary.get("reason", ""))
	var lines: Array = D.VICTORY_LINES if victory else D.DEFEAT_LINES
	var subline: String = String(lines[0]) if reason == "" else reason
	U.para(self, "regular", Vector2(ix, y), subline, 9.4, U.col("#c7bca6"), iw, 12.4, HORIZONTAL_ALIGNMENT_CENTER, 2)
	y += 34.0
	# Score banner
	U.panel(self, Rect2(ix, y, iw, 50.0), U.col(theme, 0.13), 10, U.col(theme, 0.42), 1)
	U.text(self, "semibold", Vector2(ix + 12.0, y + 8.0), "SCORE", 7.6, U.col("#b7ab94"))
	U.text(self, "bold", Vector2(ix + 12.0, y + 18.0), D.format_number(int(summary.get("score", 0))), 22, U.col("#ffe4a3") if victory else U.col("#e4dcff"))
	U.text(self, "semibold", Vector2(ix, y + 9.0), "+%d SOOT" % int(summary.get("soot", 0)), 10, U.col("#ffc857"), HORIZONTAL_ALIGNMENT_RIGHT, iw - 14.0)
	U.text(self, "regular", Vector2(ix, y + 27.0), "Total soot %s" % D.format_number(int(host.save.data["soot"])), 7.8, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_RIGHT, iw - 14.0)
	y += 60.0
	# Stats grid 3 cols x 2 rows
	var stats := [["WATCH", String(summary.get("time_text", D.format_time(float(summary.get("time", 0.0)))))], ["KILLS", D.format_number(int(summary.get("kills", 0)))], ["LEVEL", str(int(summary.get("level", 1)))], ["BOSSES", str(int(summary.get("boss_kills", 0)))], ["AWAKENED", str(int(summary.get("awakened", 0)))], ["THREAT", String(summary.get("threat", "cinder")).capitalize()]]
	for i in range(6):
		var col_i: int = i % 3
		var row_i: int = i / 3
		var cell:= Rect2(ix + float(col_i) * (iw / 3.0), y + float(row_i) * 46.0, iw / 3.0 - 5.0, 40.0)
		U.panel(self, cell, U.col("#171d30", 0.85), 7, U.col("#5b6588", 0.25), 1)
		U.text(self, "bold", Vector2(cell.position.x, cell.position.y + 5.0), String(stats[i][1]), 14, U.col("#f6ead0"), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x)
		U.text(self, "semibold", Vector2(cell.position.x, cell.position.y + 24.0), String(stats[i][0]), 6.6, U.col("#9d917d"), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x)
	y += 100.0
	# Build row
	var build: Array = summary.get("weapons", [])
	U.text(self, "semibold", Vector2(ix, y), "RELICS & RITES CARRIED", 7.2, U.col("#9d917d"))
	y += 26.0
	var bx: float = ix
	var by: float = y
	for b in build:
		if bx > ix + iw - 22.0:
			break
		var bc: Color = U.col(b.get("palette", "#ffc857"))
		U.draw_glyph(self, Vector2(bx + 11.0, by), 11.5, "passive" if bool(b.get("passive", false)) else "bolt", bc, t)
		if bool(b.get("evolved", false)):
			draw_arc(Vector2(bx + 11.0, by), 13.5, 0.0, TAU, 18, U.col("#ffc857", 0.8), 1.2, true)
		bx += 25.0
	y += 24.0
	# New unlocks
	var new_list: Array = host.result_new
	if not new_list.is_empty():
		U.panel(self, Rect2(ix, y, iw, min(68.0, 18.0 + float(new_list.size()) * 14.0)), U.col("#ffc857", 0.10), 8, U.col("#ffc857", 0.42), 1)
		U.text(self, "bold", Vector2(ix + 10.0, y + 7.0), "THE WATCH REMEMBERS", 7.4, U.col("#ffc857"))
		var ly: float = y + 20.0
		for nl in new_list:
			if ly > y + 60.0:
				break
			U.diamond(self, Vector2(ix + 13.0, ly + 4.5), 2.4, U.col("#ffc857"))
			U.text(self, "semibold", Vector2(ix + 20.0, ly), String(nl), 7.4, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_LEFT, iw - 28.0)
			ly += 14.0
		y += min(68.0, 18.0 + float(new_list.size()) * 14.0) + 6.0
	if String(summary.get("mode", "vigil")) == "daily":
		var ds: Dictionary = host.daily_status
		U.text(self, "semibold", Vector2(ix, y), "DAILY STREAK  ·  %d" % int(ds.get("streak", 0)), 8.2, U.col("#ffc857"), HORIZONTAL_ALIGNMENT_CENTER, iw)
	# Counsel block fills the lower panel on short results
	var tip_box_y: float = y + 4.0
	var tip_limit: float = r["again"].position.y - 10.0
	if tip_limit - tip_box_y >= 42.0:
		var box_h: float = min(56.0, tip_limit - tip_box_y)
		U.panel(self, Rect2(ix, tip_box_y, iw, box_h), U.col("#171d30", 0.6), 8, U.col("#5b6588", 0.28), 1)
		U.text(self, "bold", Vector2(ix + 10.0, tip_box_y + 7.0), "LAMPLIGHTER’S COUNSEL", 7.2, U.col("#ffc857"))
		var tip_idx: int = (int(summary.get("kills", 0)) + int(summary.get("level", 1)) * 3) % D.TIPS.size()
		U.para(self, "regular", Vector2(ix + 10.0, tip_box_y + 20.0), String(D.TIPS[tip_idx]), 8.3, U.col("#b7ab94"), iw - 20.0, 10.4, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# Buttons
	var again_label: String = "WALK THE DAILY AGAIN" if String(summary.get("mode", "vigil")) == "daily" else "VOW AGAIN"
	U.draw_button(self, r["again"], again_label, "primary", false, 13)
	U.draw_button(self, r["to_sanctum"], "SANCTUM", "ghost", false, 10)
	U.draw_button(self, r["to_title"], "RETURN", "ghost", false, 10)