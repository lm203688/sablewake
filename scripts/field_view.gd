class_name FieldView
extends Control
## Custom-drawn gameplay field. Reads GameEngine state; owns no rules.

const D = preload("res://scripts/data.gd")
const U = preload("res://scripts/ui_kit.gd")

var engine: GameEngine
var ui_time: float = 0.0
var shake: float = 0.0
var show_damage_numbers := true
var low_power_mode := false

var _scale: float = 1.0
var _offset: Vector2 = Vector2.ZERO
var _shake_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func refresh_metrics() -> void:
	var w: float = max(1.0, size.x)
	var h: float = max(1.0, size.y)
	_scale = min(w / D.VIEW_W, h / D.VIEW_H)
	_offset = Vector2((w - D.VIEW_W * _scale) * 0.5, (h - D.VIEW_H * _scale) * 0.5)
	_shake_offset = Vector2(sin(ui_time * 91.0), cos(ui_time * 83.0)) * shake if shake > 0.0 else Vector2.ZERO


func to_world(root_pos: Vector2) -> Vector2:
	refresh_metrics()
	return (root_pos - _offset - _shake_offset) / _scale


func screen_delta_to_world(delta: Vector2) -> Vector2:
	refresh_metrics()
	return delta / max(0.001, _scale)


func _draw() -> void:
	if engine == null:
		return
	refresh_metrics()
	draw_set_transform(_offset + _shake_offset, 0.0, Vector2(_scale, _scale))
	_draw_background(engine.time)
	_draw_world_edge_vignette()
	_draw_zones(engine.time)
	_draw_gems(engine.time)
	_draw_pickups(engine.time)
	_draw_enemy_shots()
	_draw_enemies(engine.time)
	_draw_player(engine.time)
	_draw_projectiles(engine.time)
	_draw_effects(engine.time)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------------------
# Background
# ---------------------------------------------------------------------------

func _act_palette(t: float) -> Array:
	# Returns [jewel A, jewel B, accent]
	if t < 150.0:
		return [Color("#5b4bb7"), Color("#2dd4bf"), Color("#ffc857")]
	elif t < 310.0:
		var k: float = (t - 150.0) / 160.0
		return [Color("#5b4bb7").lerp(Color("#c2410c"), k), Color("#2dd4bf").lerp(Color("#eab308"), k), Color("#ffd166")]
	else:
		var k2: float = clampf((t - 310.0) / 170.0, 0.0, 1.0)
		return [Color("#c2410c").lerp(Color("#7c3aed"), k2), Color("#eab308").lerp(Color("#e24c57"), k2), Color("#ffb347")]


func _draw_background(t: float) -> void:
	var pal := _act_palette(t)
	var ja: Color = pal[0]
	var jb: Color = pal[1]
	var ac: Color = pal[2]
	# Deep night base
	U.gradient_rect(self, Rect2(0, 0, D.VIEW_W, D.VIEW_H), Color("#11162a").lerp(Color("#1a0f1f"), clampf(t / 480.0, 0.0, 1.0)), Color("#070910"))
	# Rose window glow
	var rose_c := Vector2(180.0, 108.0)
	U.glow(self, rose_c, 160.0, ja, 0.16, 6)
	U.glow(self, rose_c, 84.0, jb, 0.13, 4)
	# Stained glass wedges
	for i in range(12):
		var a0: float = -PI + float(i) * TAU / 12.0
		var a1: float = a0 + TAU / 12.0
		var c1: Color = ja if i % 2 == 0 else jb
		var pts := PackedVector2Array([rose_c, rose_c + Vector2.from_angle(a0) * 80.0, rose_c + Vector2.from_angle(a1) * 80.0])
		draw_colored_polygon(pts, U.col(c1, 0.085))
		draw_arc(rose_c, 80.0, a0, a1, 8, U.col(ac, 0.14), 1.0, true)
	# Rose window rings and spokes
	draw_arc(rose_c, 84.0, 0.0, TAU, 48, U.col(ac, 0.26), 1.8, true)
	draw_arc(rose_c, 58.0, 0.0, TAU, 40, U.col(ac, 0.20), 1.2, true)
	draw_arc(rose_c, 28.0, 0.0, TAU, 28, U.col(ac, 0.34), 1.6, true)
	for i in range(12):
		var a: float = float(i) * TAU / 12.0
		draw_line(rose_c + Vector2.from_angle(a) * 28.0, rose_c + Vector2.from_angle(a) * 84.0, U.col(ac, 0.14), 1.0, true)
	# Soft light shafts falling onto nave
	for i in range(5):
		var x0: float = 116.0 + float(i) * 32.0
		var pts2 := PackedVector2Array([Vector2(x0 - 9.0, 150.0), Vector2(x0 + 9.0, 150.0), Vector2(x0 + 42.0 + (i - 2) * 10.0, 640.0), Vector2(x0 - 20.0 + (i - 2) * 10.0, 640.0)])
		draw_colored_polygon(pts2, U.col(ja.lerp(Color.WHITE, 0.2), 0.035))
	# Cathedral pillars
	for side in [0.0, 1.0]:
		var px: float = 0.0 if side == 0.0 else 350.0
		draw_rect(Rect2(px, 0, 10, 640), U.col("#0a0d18", 0.9))
		draw_rect(Rect2(px + (2.0 if side == 0.0 else 6.0), 0, 2, 640), U.col("#39415f", 0.35))
		# Fluted lines
		for k in range(3):
			var lx: float = px + 2.0 + k * 2.6
			draw_line(Vector2(lx, 90), Vector2(lx, 560), U.col("#59617c", 0.13), 1.0)
		# Candle sconces on pillars
		for cy in [168.0, 360.0, 552.0]:
			var cx: float = 5.0 if side == 0.0 else 355.0
			U.glow(self, Vector2(cx, cy - 8.0), 26.0, U.col("#ff8a3d"), 0.24, 4)
			draw_rect(Rect2(cx - 1.5, cy - 6.0, 3.0, 12.0), U.col("#e9d8b4"))
			U.flame(self, Vector2(cx, cy - 6.0), 11.0 + sin(t * 9.0 + cx) * 1.2, 5.2, U.col("#ff8a3d"), U.col("#ffe8a0"), sin(t * 6.0 + cy) * 1.5)
	# Floor perspective
	var vp := Vector2(180.0, 270.0)
	for i in range(-7, 8):
		var fx0: float = 180.0 + float(i) * 24.0
		var fx1: float = 180.0 + float(i) * 66.0
		draw_line(Vector2(vp.x + (fx0 - vp.x) * 0.42, 330.0), Vector2(fx1, 640.0), U.col("#8b93b5", 0.075), 1.0, true)
	var yy: float = 336.0
	var step: float = 13.0
	while yy < 644.0:
		draw_line(Vector2(10.0, yy), Vector2(350.0, yy), U.col("#8b93b5", 0.065), 1.0, true)
		yy += step
		step *= 1.15
	# Central sigil under the nave (environment)
	draw_arc(Vector2(180.0, 390.0), 96.0, 0.0, TAU, 48, U.col(ac, 0.085), 1.4, true)
	draw_arc(Vector2(180.0, 390.0), 62.0, 0.0, TAU, 36, U.col(jb, 0.07), 1.2, true)
	for i in range(8):
		var a2: float = float(i) * TAU / 8.0 + t * 0.06
		draw_line(Vector2(180.0, 390.0) + Vector2.from_angle(a2) * 62.0, Vector2(180.0, 390.0) + Vector2.from_angle(a2) * 96.0, U.col(ac, 0.075), 1.2, true)
	# Drifting embers
	if not low_power_mode:
		for i in range(30):
			var fi: float = float(i)
			var speed: float = 14.0 + fmod(fi * 7.3, 22.0)
			var ex: float = fmod(fi * 53.7 + sin(t * 0.35 + fi) * 22.0 + t * (fmod(fi, 3.0) - 1.0) * 5.0 + 360.0, 344.0) + 8.0
			var life_t: float = fmod(t * speed + fi * 37.0, 610.0)
			var ey: float = 630.0 - life_t
			var a3: float = sin(t * (1.2 + fmod(fi, 3.0) * 0.4) + fi) * 0.5 + 0.5
			var colr: Color = U.col("#ffb347") if i % 3 != 0 else U.col("#a78bfa")
			draw_circle(Vector2(ex, ey), 1.1 + fmod(fi, 2.0) * 0.6, U.col(colr, 0.18 + 0.32 * a3))
	# Ceiling shadow gradient
	U.gradient_rect(self, Rect2(0, 0, D.VIEW_W, D.PLAY_TOP + 6.0), Color(0.02, 0.025, 0.045, 0.88), Color(0.02, 0.025, 0.045, 0.0))
	# Act accent line at floor base
	draw_line(Vector2(14.0, 626.0), Vector2(346.0, 626.0), U.col(ac, 0.18), 1.0)


func _draw_world_edge_vignette() -> void:
	U.hgradient_rect(self, Rect2(0, 0, 26, D.VIEW_H), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0))
	U.hgradient_rect(self, Rect2(D.VIEW_W - 26, 0, 26, D.VIEW_H), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.5))
	U.gradient_rect(self, Rect2(0, D.VIEW_H - 36, D.VIEW_W, 36), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55))


# ---------------------------------------------------------------------------
# Hazards / zones / pickups / gems
# ---------------------------------------------------------------------------

func _draw_zones(_t: float) -> void:
	for z in engine.zones:
		var p: Vector2 = z["pos"]
		var r: float = z["radius"]
		var ratio: float = clampf(float(z["life"]) / max(0.01, float(z["max_life"])), 0.0, 1.0)
		var c: Color = Color(String(z["color"]))
		draw_circle(p, r, U.col(c, 0.10 + 0.05 * sin(ui_time * 5.0 + p.x)))
		draw_arc(p, r, 0.0, TAU, 28, U.col(c, 0.42 * ratio + 0.1), 1.4, true)
		draw_arc(p, r * ratio, -PI * 0.5, -PI * 0.5 + TAU * ratio, 24, U.col(c, 0.45), 1.0, true)
		if bool(z["frost"]):
			for k in range(6):
				var a: float = float(k) * TAU / 6.0 + ui_time * 0.4
				draw_line(p + Vector2.from_angle(a) * r * 0.25, p + Vector2.from_angle(a) * r * 0.8, U.col(c, 0.24), 1.0, true)
		else:
			U.diamond(self, p, r * 0.35, U.col(c, 0.18))
	for s in engine.sigils:
		var sp: Vector2 = s["pos"]
		var sr: float = s["radius"]
		var prog: float = 1.0 - clampf(float(s["delay"]) / max(0.01, float(s["max_delay"])), 0.0, 1.0)
		var sc: Color = Color(String(s["color"]))
		U.glow(self, sp, sr * 1.15, sc, 0.10, 3)
		draw_circle(sp, sr, U.col(sc, 0.08))
		draw_arc(sp, sr, 0.0, TAU, 28, U.col(sc, 0.55), 1.5, true)
		draw_arc(sp, sr * 0.72, ui_time * 1.5, ui_time * 1.5 + TAU * prog, 22, U.col(sc, 0.9), 2.2, true)
		U.star(self, sp, sr * 0.45, 4, 0.42, U.col(sc, 0.42), ui_time * 1.2)
		if bool(s["evolved"]):
			draw_arc(sp, sr * 0.34, 0.0, TAU, 16, U.col("#fff1b8", 0.7), 1.4, true)
	for h in engine.hazards:
		var hp: Vector2 = h["pos"]
		var hr: float = h["radius"]
		var hprog: float = 1.0 - clampf(float(h["delay"]) / max(0.01, float(h["max_delay"])), 0.0, 1.0)
		draw_circle(hp, hr, U.col("#e24c57", 0.08 + 0.12 * hprog))
		draw_arc(hp, hr, 0.0, TAU, 24, U.col("#e24c57", 0.62), 1.5, true)
		draw_arc(hp, hr * (1.0 - hprog), 0.0, TAU, 20, U.col("#ffb347", 0.7), 1.2, true)
		draw_line(hp + Vector2(-hr * 0.28, 0), hp + Vector2(hr * 0.28, 0), U.col("#e24c57", 0.65), 1.4)
		draw_line(hp + Vector2(0, -hr * 0.28), hp + Vector2(0, hr * 0.28), U.col("#e24c57", 0.65), 1.4)


func _draw_gems(t: float) -> void:
	for g in engine.gems:
		var p: Vector2 = g["pos"]
		var val: int = int(round(float(g["value"])))
		var c: Color = U.col("#ffd166") if val >= 4 else (U.col("#58d6c2") if val >= 2 else U.col("#f6ead0"))
		var r: float = 2.4 if val < 4 else (3.2 if val < 8 else 4.2)
		var bob: float = sin(t * 4.0 + p.x * 0.15 + p.y * 0.1) * 1.0
		U.glow(self, p, r * 3.2, c, 0.25, 2)
		U.diamond(self, p + Vector2(0, bob), r, c)
		draw_circle(p + Vector2(-r * 0.25, bob - r * 0.3), r * 0.28, Color(1, 1, 1, 0.75))


func _draw_pickups(t: float) -> void:
	for p in engine.pickups:
		var pos: Vector2 = p["pos"]
		var pulse: float = 0.5 + 0.5 * sin(t * 5.0 + pos.x)
		if String(p["kind"]) == "heart":
			U.glow(self, pos, 24.0 + pulse * 5.0, U.col("#ff4d6d"), 0.28, 4)
			draw_circle(pos, 11.0, U.col("#170b12", 0.85))
			draw_arc(pos, 11.0, 0.0, TAU, 20, U.col("#ff6f87", 0.8), 1.3, true)
			U.heart(self, pos + Vector2(0, -1.0 + pulse * 0.8), 7.0, U.col("#ff6f87"))
		else:
			U.glow(self, pos, 26.0 + pulse * 6.0, U.col("#ffc857"), 0.26, 4)
			draw_circle(pos, 12.0, U.col("#171208", 0.88))
			# beam
			U.gradient_rect(self, Rect2(pos.x - 5.0, pos.y - 42.0, 10.0, 36.0), U.col("#ffc857", 0.32), U.col("#ffc857", 0.0))
			U.panel(self, Rect2(pos.x - 9.0, pos.y - 5.0, 18.0, 12.0), U.col("#c8913e"), 3, U.col("#ffe4a3"), 1)
			draw_arc(pos + Vector2(0, -5.0), 9.0, PI, TAU, 12, U.col("#ffe4a3"), 1.8, true)
			draw_rect(Rect2(pos.x - 2.0, pos.y - 1.0, 4.0, 5.0), U.col("#ffc857"))


func _draw_enemy_shots() -> void:
	for s in engine.enemy_shots:
		var p: Vector2 = s["pos"]
		var c: Color = U.col(s["color"])
		if c.r < 0.35 and c.g < 0.35:
			c = U.col("#e24c57")
		var v: Vector2 = s["vel"]
		var dir: Vector2 = v.normalized() if v.length() > 0.1 else Vector2.RIGHT
		draw_line(p - dir * 9.0, p, U.col(c, 0.35), 3.0, true)
		U.glow(self, p, 10.0, c, 0.28, 3)
		draw_circle(p, float(s["radius"]) - 0.8, U.col(c, 0.95))
		draw_circle(p, float(s["radius"]) * 0.42, Color(1, 1, 1, 0.78))


# ---------------------------------------------------------------------------
# Enemies
# ---------------------------------------------------------------------------

func _pts(origin: Vector2, arr: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in arr:
		p.append(origin + v)
	return p


func _poly(origin: Vector2, arr: Array, color: Color) -> void:
	draw_colored_polygon(_pts(origin, arr), color)


func _outline(origin: Vector2, arr: Array, color: Color, width: float = 1.2) -> void:
	var p := _pts(origin, arr)
	if p.size() > 0:
		p.append(p[0])
		draw_polyline(p, color, width, true)


func _draw_enemies(t: float) -> void:
	# Sort roughly by y so closer enemies overlap correctly (cheap insertion-ish sort).
	var arr: Array = engine.enemies
	for e in arr:
		if float(e["hp"]) <= 0.0:
			continue
		_draw_one_enemy(e, t)


func _draw_one_enemy(e: Dictionary, t: float) -> void:
	var p: Vector2 = e["pos"]
	var r: float = e["radius"]
	var c: Color = U.col(e["color"])
	var dark := Color("#070912")
	var flash: float = float(e["flash"])
	if flash > 0.0:
		c = c.lerp(Color(1, 1, 1), clampf(flash * 7.0, 0.0, 0.9))
	var bob: float = sin(t * 4.6 + float(int(e["uid"])) * 1.7) * 1.2
	p.y += bob
	var is_boss: bool = bool(e["is_boss"])
	var elite: bool = bool(e["elite"])
	var shape: String = String(e["shape"])
	# Ground shadow
	draw_circle(Vector2(p.x, p.y + r * 0.82 - bob), r * 0.85, Color(0, 0, 0, 0.34))
	if is_boss:
		U.glow(self, p, r * 3.1, c, 0.18, 5)
		draw_arc(p, r + 8.0 + sin(t * 2.2) * 2.0, t * 0.5, t * 0.5 + PI * 1.25, 26, U.col(c, 0.45), 1.6, true)
		draw_arc(p, r + 14.0, -t * 0.35, -t * 0.35 + PI * 0.7, 18, U.col("#ffc857", 0.36), 1.2, true)
	elif elite:
		draw_arc(p, r + 5.0, t * 0.8, t * 0.8 + TAU, 24, U.col("#ffc857", 0.72), 1.4, true)
		for k in range(3):
			var a: float = -PI * 0.5 + (k - 1) * 0.5
			var bp: Vector2 = p + Vector2(cos(a), sin(a)) * (r + 5.0) - Vector2(0, r * 0.35)
			U.diamond(self, bp, 2.6, U.col("#ffe4a3"))
	match shape:
		"mote":
			var flap: float = sin(t * 16.0 + p.x * 0.2) * 0.55
			_poly(p, [Vector2(-r * 0.2, -r * 0.2), Vector2(-r * 1.9, -r * 0.9 - flap * r), Vector2(-r * 1.2, r * 0.35)], U.col(c, 0.55))
			_poly(p, [Vector2(r * 0.2, -r * 0.2), Vector2(r * 1.9, -r * 0.9 - flap * r), Vector2(r * 1.2, r * 0.35)], U.col(c, 0.55))
			U.diamond(self, p, r, c)
			draw_circle(p + Vector2(0, -r * 0.15), r * 0.25, Color(1, 1, 1, 0.62))
		"husk":
			_poly(p, [Vector2(0, -r * 1.15), Vector2(-r * 0.95, -r * 0.15), Vector2(-r * 0.72, r), Vector2(r * 0.72, r), Vector2(r * 0.95, -r * 0.15)], U.col(c, 0.92))
			_poly(p, [Vector2(0, -r * 0.75), Vector2(-r * 0.55, -r * 0.05), Vector2(0, r * 0.25), Vector2(r * 0.55, -r * 0.05)], dark)
			draw_circle(p + Vector2(-r * 0.25, -r * 0.1), max(0.8, r * 0.12), U.col("#ffb347"))
			draw_circle(p + Vector2(r * 0.25, -r * 0.1), max(0.8, r * 0.12), U.col("#ffb347"))
			_outline(p, [Vector2(0, -r * 1.15), Vector2(-r * 0.95, -r * 0.15), Vector2(-r * 0.72, r), Vector2(r * 0.72, r), Vector2(r * 0.95, -r * 0.15)], U.col("#05070d", 0.8), 1.2)
		"wretch":
			for k in range(2):
				var sx: float = -1.0 if k == 0 else 1.0
				draw_line(p + Vector2(sx * r * 0.4, 0), p + Vector2(sx * r * 1.6, r * 0.7), U.col(c, 0.8), max(1.0, r * 0.16), true)
				draw_line(p + Vector2(sx * r * 0.4, r * 0.2), p + Vector2(sx * r * 1.35, -r * 0.5 + sin(t * 9.0 + k) * r * 0.3), U.col(c, 0.65), max(1.0, r * 0.14), true)
			U.diamond(self, p, r * 1.15, c)
			draw_circle(p + Vector2(-r * 0.22, -r * 0.15), max(0.8, r * 0.14), dark)
			draw_circle(p + Vector2(r * 0.22, -r * 0.15), max(0.8, r * 0.14), dark)
		"bloat":
			draw_circle(p, r, U.col(c, 0.95))
			draw_circle(p + Vector2(-r * 0.28, -r * 0.35), r * 0.34, U.col("#d6e6b8", 0.30))
			draw_circle(p + Vector2(r * 0.42, r * 0.12), r * 0.24, U.col("#d6e6b8", 0.20))
			draw_arc(p, r, 0.0, TAU, 24, U.col("#05070d", 0.7), 1.4, true)
			draw_circle(p + Vector2(-r * 0.32, -r * 0.12), max(1.0, r * 0.13), dark)
			draw_circle(p + Vector2(r * 0.32, -r * 0.12), max(1.0, r * 0.13), dark)
			draw_line(p + Vector2(-r * 0.26, r * 0.38), p + Vector2(r * 0.26, r * 0.38), dark, max(1.0, r * 0.12), true)
		"knight":
			_poly(p, [Vector2(0, -r * 1.1), Vector2(-r * 0.95, -r * 0.62), Vector2(-r * 0.82, r * 0.45), Vector2(0, r * 1.1), Vector2(r * 0.82, r * 0.45), Vector2(r * 0.95, -r * 0.62)], U.col(c, 0.96))
			draw_line(p + Vector2(-r * 0.52, -r * 0.12), p + Vector2(r * 0.52, -r * 0.12), dark, max(1.4, r * 0.18), true)
			draw_line(p + Vector2(0, -r * 0.9), p + Vector2(0, -r * 0.45), U.col("#d9c8a4", 0.55), max(1.0, r * 0.12))
			draw_circle(p + Vector2(-r * 0.22, -r * 0.12), max(0.8, r * 0.09), U.col("#ffb347"))
			draw_circle(p + Vector2(r * 0.22, -r * 0.12), max(0.8, r * 0.09), U.col("#ffb347"))
			_outline(p, [Vector2(0, -r * 1.1), Vector2(-r * 0.95, -r * 0.62), Vector2(-r * 0.82, r * 0.45), Vector2(0, r * 1.1), Vector2(r * 0.82, r * 0.45), Vector2(r * 0.95, -r * 0.62)], U.col("#05070d", 0.85), 1.3)
		"spitter":
			_poly(p, [Vector2(0, -r * 1.05), Vector2(-r * 0.55, -r * 0.55), Vector2(-r * 0.9, r * 0.35), Vector2(-r * 0.55, r * 0.82), Vector2(0, r * 0.55), Vector2(r * 0.55, r * 0.82), Vector2(r * 0.9, r * 0.35), Vector2(r * 0.55, -r * 0.55)], U.col(c, 0.95))
			draw_circle(p + Vector2(0, -r * 0.25), r * 0.28, dark)
			draw_circle(p + Vector2(0, -r * 0.25), r * 0.13, U.col("#ffb347"))
			draw_arc(p, r * 0.7, 0.1, PI - 0.1, 14, U.col("#05070d", 0.55), 1.2, true)
		"dasher":
			var dirv: Vector2 = (engine.player_pos - p).normalized() if p.distance_to(engine.player_pos) > 0.1 else Vector2.DOWN
			var ang: float = dirv.angle()
			for k in range(2):
				draw_line(p - dirv * r * (1.1 + k * 0.5), p - dirv * r * (2.1 + k * 0.5), U.col(c, 0.32 - k * 0.1), max(1.2, r * 0.26), true)
			var arrow := [Vector2(r * 1.25, 0), Vector2(-r * 0.7, -r * 0.9), Vector2(-r * 0.35, 0), Vector2(-r * 0.7, r * 0.9)]
			var pa := PackedVector2Array()
			for v in arrow:
				pa.append(p + Vector2(v.x, v.y).rotated(ang))
			draw_colored_polygon(pa, c)
			draw_circle(p + dirv * r * 0.35, r * 0.2, dark)
		"splitter":
			draw_circle(p + Vector2(-r * 0.42, 0), r * 0.72, c)
			draw_circle(p + Vector2(r * 0.42, 0), r * 0.72, U.col(c, 0.82).lerp(dark, 0.2))
			draw_arc(p + Vector2(-r * 0.42, 0), r * 0.72, 0.0, TAU, 18, U.col("#05070d", 0.7), 1.2, true)
			draw_arc(p + Vector2(r * 0.42, 0), r * 0.72, 0.0, TAU, 18, U.col("#05070d", 0.7), 1.2, true)
			draw_line(p + Vector2(0, -r * 0.45), p + Vector2(0, r * 0.45), U.col("#ffb347", 0.55), 1.0, true)
			draw_circle(p + Vector2(-r * 0.5, -r * 0.18), max(0.8, r * 0.11), dark)
			draw_circle(p + Vector2(r * 0.5, -r * 0.18), max(0.8, r * 0.11), dark)
		"eater":
			draw_line(p + Vector2(0, -r * 1.1), p + Vector2(0, -r * 1.65), U.col("#d9c8a4", 0.6), max(1.0, r * 0.14))
			_poly(p, [Vector2(-r * 0.52, -r), Vector2(r * 0.52, -r), Vector2(r * 0.82, r * 0.95), Vector2(-r * 0.82, r * 0.95)], U.col("#171208", 0.94))
			draw_circle(p + Vector2(0, 0), r * 0.62, U.col(c, 0.95))
			draw_circle(p + Vector2(0, -r * 0.08), r * 0.28, dark)
			draw_circle(p + Vector2(0, -r * 0.08), r * 0.13, U.col("#fff1b8"))
			draw_arc(p + Vector2(0, 0), r * 0.7, 0.3, PI - 0.3, 14, dark, max(1.0, r * 0.14), true)
			_outline(p, [Vector2(-r * 0.52, -r), Vector2(r * 0.52, -r), Vector2(r * 0.82, r * 0.95), Vector2(-r * 0.82, r * 0.95)], U.col("#e0b878", 0.62), 1.1)
		"gargoyle":
			_poly(p, [Vector2(-r * 0.35, -r * 0.15), Vector2(-r * 1.65, -r * 0.85), Vector2(-r * 1.15, r * 0.1)], U.col(c, 0.6))
			_poly(p, [Vector2(r * 0.35, -r * 0.15), Vector2(r * 1.65, -r * 0.85), Vector2(r * 1.15, r * 0.1)], U.col(c, 0.6))
			_poly(p, [Vector2(-r * 0.72, -r * 0.35), Vector2(-r * 0.45, -r * 1.15), Vector2(-r * 0.15, -r * 0.68)], c)
			_poly(p, [Vector2(r * 0.72, -r * 0.35), Vector2(r * 0.45, -r * 1.15), Vector2(r * 0.15, -r * 0.68)], c)
			draw_circle(p, r * 0.88, c)
			draw_circle(p + Vector2(-r * 0.32, -r * 0.18), max(1.0, r * 0.14), dark)
			draw_circle(p + Vector2(r * 0.32, -r * 0.18), max(1.0, r * 0.14), dark)
			draw_circle(p + Vector2(-r * 0.32, -r * 0.18), max(0.6, r * 0.06), U.col("#ffb347"))
			draw_circle(p + Vector2(r * 0.32, -r * 0.18), max(0.6, r * 0.06), U.col("#ffb347"))
			draw_line(p + Vector2(0, r * 0.22), p + Vector2(0, r * 0.6), dark, 1.4, true)
		"choir":
			# tall bell with halo and mouths
			U.glow(self, p, r * 1.7, c, 0.2, 4)
			draw_arc(p + Vector2(0, -r * 0.45), r * 1.05, 0.0, TAU, 28, U.col("#ffd166", 0.62), 2.0, true)
			_poly(p, [Vector2(0, -r * 1.25), Vector2(-r * 0.55, -r * 0.55), Vector2(-r * 0.95, r * 0.55), Vector2(-r * 1.15, r * 0.95), Vector2(r * 1.15, r * 0.95), Vector2(r * 0.95, r * 0.55), Vector2(r * 0.55, -r * 0.55)], c)
			draw_circle(p + Vector2(0, -r * 0.52), r * 0.2, dark)
			draw_circle(p + Vector2(-r * 0.42, r * 0.05), r * 0.18, dark)
			draw_circle(p + Vector2(r * 0.42, r * 0.05), r * 0.18, dark)
			draw_circle(p + Vector2(0, r * 0.42), r * 0.24, dark)
			draw_arc(p, r, 0.0, TAU, 24, U.col("#ffe4a3", 0.5), 1.2, true)
			_outline(p, [Vector2(0, -r * 1.25), Vector2(-r * 0.55, -r * 0.55), Vector2(-r * 0.95, r * 0.55), Vector2(-r * 1.15, r * 0.95), Vector2(r * 1.15, r * 0.95), Vector2(r * 0.95, r * 0.55), Vector2(r * 0.55, -r * 0.55)], U.col("#05070d", 0.85), 1.8)
			draw_line(p + Vector2(0, -r * 1.75), p + Vector2(0, -r * 1.25), U.col("#e0b878"), 3.0, true)
			U.diamond(self, p + Vector2(0, -r * 1.85), 4.0, U.col("#ffd166"))
		"vicar":
			U.glow(self, p, r * 1.8, c, 0.2, 4)
			_poly(p, [Vector2(-r * 0.62, -r * 0.15), Vector2(0, -r * 1.75), Vector2(r * 0.62, -r * 0.15)], U.col("#e6d4b0"))
			draw_line(p + Vector2(0, -r * 1.2), p + Vector2(0, -r * 0.55), dark, 2.0)
			draw_line(p + Vector2(-r * 0.28, -r * 0.9), p + Vector2(r * 0.28, -r * 0.9), dark, 2.0)
			draw_circle(p + Vector2(0, r * 0.05), r * 0.72, U.col(c, 0.95))
			draw_circle(p + Vector2(-r * 0.25, -r * 0.05), r * 0.15, dark)
			draw_circle(p + Vector2(r * 0.25, -r * 0.05), r * 0.15, dark)
			draw_line(p + Vector2(-r * 0.18, r * 0.34), p + Vector2(r * 0.18, r * 0.34), dark, 1.6, true)
			# staff
			draw_line(p + Vector2(r * 0.95, -r * 1.1), p + Vector2(r * 0.95, r * 1.2), U.col("#c9a36b"), 2.2, true)
			draw_arc(p + Vector2(r * 0.95, -r * 1.25), r * 0.28, 0.0, TAU, 14, U.col("#ffd166"), 2.0, true)
			_outline(p, [Vector2(-r * 0.72, r * 0.4), Vector2(-r * 0.52, r * 1.25), Vector2(r * 0.52, r * 1.25), Vector2(r * 0.72, r * 0.4)], U.col("#05070d", 0.8), 1.6)
		"matriarch":
			U.glow(self, p, r * 1.9, c, 0.2, 4)
			_poly(p, [Vector2(-r * 1.0, r * 0.85), Vector2(-r * 0.85, -r * 0.45), Vector2(-r * 0.5, -r * 0.05), Vector2(-r * 0.32, -r * 0.95), Vector2(0, -r * 0.28), Vector2(r * 0.32, -r * 0.95), Vector2(r * 0.5, -r * 0.05), Vector2(r * 0.85, -r * 0.45), Vector2(r * 1.0, r * 0.85)], U.col(c, 0.94))
			# wax drips
			for k in range(4):
				var dx: float = (-0.64 + float(k) * 0.42) * r
				draw_circle(p + Vector2(dx, r * 0.55 + fmod(dx * 0.07 + 1.0, 0.4) * r), r * 0.14, U.col("#ffe4a3"))
			draw_circle(p + Vector2(0, r * 0.22), r * 0.55, U.col("#2a1b14", 0.68))
			draw_circle(p + Vector2(-r * 0.2, r * 0.15), r * 0.12, U.col("#ffb347"))
			draw_circle(p + Vector2(r * 0.2, r * 0.15), r * 0.12, U.col("#ffb347"))
			for k in range(3):
				var ang2: float = -PI * 0.5 + (k - 1) * 0.72
				U.flame(self, p + Vector2(cos(ang2) * r * 0.42, -r * 0.2 + sin(ang2) * r * 0.2), r * 0.55, r * 0.28, U.col("#ff8a3d"), U.col("#ffe8a0"), sin(t * 8.0 + k) * 1.6)
			_outline(p, [Vector2(-r * 1.0, r * 0.85), Vector2(-r * 0.85, -r * 0.45), Vector2(-r * 0.5, -r * 0.05), Vector2(-r * 0.32, -r * 0.95), Vector2(0, -r * 0.28), Vector2(r * 0.32, -r * 0.95), Vector2(r * 0.5, -r * 0.05), Vector2(r * 0.85, -r * 0.45), Vector2(r * 1.0, r * 0.85)], U.col("#05070d", 0.85), 1.8)
		"king":
			# dark crown / cloak
			U.glow(self, p, r * 2.1, U.col("#a78bfa"), 0.22, 5)
			_poly(p, [Vector2(-r * 1.35, r * 1.1), Vector2(-r * 1.1, -r * 0.1), Vector2(-r * 0.55, -r * 0.55), Vector2(0, -r * 0.2), Vector2(r * 0.55, -r * 0.55), Vector2(r * 1.1, -r * 0.1), Vector2(r * 1.35, r * 1.1)], U.col("#211338", 0.95))
			draw_circle(p, r * 0.82, U.col("#0d0b1a", 0.95))
			# crown spikes
			var crown := [Vector2(-r * 0.85, -r * 0.55), Vector2(-r * 0.95, -r * 1.45), Vector2(-r * 0.4, -r * 0.92), Vector2(0, -r * 1.7), Vector2(r * 0.4, -r * 0.92), Vector2(r * 0.95, -r * 1.45), Vector2(r * 0.85, -r * 0.55)]
			_poly(p, crown, U.col("#c9a36b"))
			_outline(p, crown, U.col("#fff0c2", 0.55), 1.4)
			U.diamond(self, p + Vector2(0, -r * 0.9), r * 0.2, U.col("#a78bfa"))
			# eyes
			draw_circle(p + Vector2(-r * 0.3, -r * 0.08), r * 0.14, U.col("#c4b5fd"))
			draw_circle(p + Vector2(r * 0.3, -r * 0.08), r * 0.14, U.col("#c4b5fd"))
			U.glow(self, p + Vector2(-r * 0.3, -r * 0.08), r * 0.4, U.col("#a78bfa"), 0.3, 2)
			U.glow(self, p + Vector2(r * 0.3, -r * 0.08), r * 0.4, U.col("#a78bfa"), 0.3, 2)
			draw_arc(p + Vector2(0, r * 0.22), r * 0.35, 0.25, PI - 0.25, 14, U.col("#a78bfa", 0.5), 1.4, true)
			draw_arc(p, r + 6.0, 0.0, TAU, 30, U.col("#a78bfa", 0.35), 1.4, true)
		_:
			U.diamond(self, p, r, c)
	# Cinder markers
	var stacks: int = int(e["cinder"])
	if stacks > 0:
		for k in range(stacks):
			var a3: float = t * 2.6 + TAU * float(k) / float(stacks) + float(int(e["uid"])) * 0.3
			var mp: Vector2 = p + Vector2.from_angle(a3) * (r + 5.5)
			draw_circle(mp, 2.0, U.col("#ffb347"))
			draw_circle(mp, 0.9, U.col("#fff0c2"))
	# Slow/frost ring
	if float(e["slow_t"]) > 0.0:
		draw_arc(p, r + 2.5, 0.0, TAU, 20, U.col("#93e7ff", 0.7), 1.3, true)
	# HP bar for elites (bosses use HUD)
	if elite and not is_boss:
		var w: float = max(24.0, r * 2.6)
		var ratio: float = clampf(float(e["hp"]) / max(1.0, float(e["max_hp"])), 0.0, 1.0)
		var bx: float = p.x - w * 0.5
		var by: float = p.y - r - 10.0
		draw_rect(Rect2(bx - 1.0, by - 1.0, w + 2.0, 4.5), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(bx, by, w * ratio, 2.5), U.col("#ffc857"))


# ---------------------------------------------------------------------------
# Player and player projectiles
# ---------------------------------------------------------------------------

func _draw_player(t: float) -> void:
	var e := engine
	var p: Vector2 = e.player_pos
	var dirv: Vector2 = e.facing if e.facing.length() > 0.05 else Vector2(0, -1)
	var blink: float = 1.0
	if e.invuln > 0.0 and e.invuln < 0.9:
		blink = 0.55 + 0.45 * sin(t * 34.0)
	# Auras and orbit weapons behind the player first
	for w in e.weapons:
		var def: Dictionary = D.WEAPONS[w["id"]]
		var st: Dictionary = e._weapon_stats(w)
		if String(def["kind"]) == "aura":
			var ar: float = float(st["radius"])
			var acol: Color = U.col(def["palette"])
			draw_circle(p, ar, U.col(acol, 0.055 + 0.02 * sin(t * 5.0)))
			draw_arc(p, ar, 0.0, TAU, 40, U.col(acol, 0.42), 1.4, true)
			draw_arc(p, ar * 0.72, 0.0, TAU, 32, U.col(acol, 0.16), 1.0, true)
	# Ground glow
	U.glow(self, p + Vector2(0, 7), 30.0, U.col("#ff8a3d"), 0.22, 5)
	draw_circle(p + Vector2(0, 14), 11.0, Color(0, 0, 0, 0.35))
	# Cloak
	var sway: float = sin(t * 5.0) * 1.3 + clampf(-e.move_dir.x * 3.0, -3.0, 3.0)
	var cloak := [Vector2(-9.5, 15.0), Vector2(-8.0, -2.0), Vector2(-4.5, -11.0), Vector2(0.0, -14.0), Vector2(4.5, -11.0), Vector2(8.0, -2.0), Vector2(9.5, 15.0), Vector2(4.0 + sway, 18.0), Vector2(0.0 + sway * 0.5, 14.5), Vector2(-4.0 + sway, 18.0)]
	_poly(p, cloak, U.col("#1b2138", 0.97))
	_outline(p, cloak, U.col("#e0b878", 0.68), 1.3)
	# Shoulder mantle
	_poly(p, [Vector2(-9.0, 0.0), Vector2(0, -5.0), Vector2(9.0, 0.0), Vector2(5.5, 6.0), Vector2(0, 3.0), Vector2(-5.5, 6.0)], U.col("#2b3350"))
	# Hood
	draw_circle(p + Vector2(0, -7.5), 7.2, U.col("#151b2e"))
	draw_circle(p + Vector2(0, -6.5), 4.7, U.col("#05070d"))
	draw_circle(p + Vector2(-1.7, -6.5), 1.05, U.col("#ffc857"))
	draw_circle(p + Vector2(1.7, -6.5), 1.05, U.col("#ffc857"))
	# Lantern in hand
	var side: Vector2 = Vector2(-dirv.y, dirv.x) * 10.0 + dirv * 3.0
	var lp: Vector2 = p + side + Vector2(0, 2.0)
	U.glow(self, lp, 26.0 + sin(t * 7.0) * 2.5, U.col("#ff8a3d"), 0.34, 5)
	draw_line(p + Vector2(side.x * 0.55, -2.0), lp + Vector2(0, -5.0), U.col("#b8854a"), 1.8, true)
	U.panel(self, Rect2(lp.x - 4.6, lp.y - 4.0, 9.2, 10.5), U.col("#2a1b10", 0.94), 2, U.col("#e0b878"), 1)
	U.flame(self, lp + Vector2(0, 4.0), 8.5 + sin(t * 11.0) * 1.0, 5.2, U.col("#ff8a3d"), U.col("#ffe8a0"), sin(t * 8.0) * 1.0)
	# Blaze aura when heat is high
	if e.heat > 35.0:
		var hn: float = e.heat / 100.0
		for k in range(3):
			var ang: float = t * 3.2 + float(k) * TAU / 3.0
			var fp: Vector2 = p + Vector2.from_angle(ang) * (15.0 + sin(t * 9.0 + k) * 2.0) + Vector2(0, 2)
			draw_circle(fp, 2.2 + hn * 1.2, U.col("#ff8a3d", 0.35 + 0.45 * hn))
	# Orbit blades
	for w in e.weapons:
		var def2: Dictionary = D.WEAPONS[w["id"]]
		if String(def2["kind"]) != "orbit":
			continue
		var st2: Dictionary = e._weapon_stats(w)
		var count: int = int(st2["count"])
		var rad: float = float(st2["radius"])
		var bc: Color = U.col(def2["palette"])
		for k in range(count):
			var ang2: float = float(w["angle"]) + TAU * float(k) / float(max(1, count))
			var bp: Vector2 = p + Vector2.from_angle(ang2) * rad
			U.glow(self, bp, 13.0, bc, 0.34, 3)
			var tangent: float = ang2 + PI * 0.5
			draw_arc(bp, 7.5, tangent - 1.15, tangent + 1.15, 10, bc, 3.0, true)
			draw_arc(bp, 7.5, tangent - 0.9, tangent + 0.9, 10, Color(1, 0.97, 0.85, 0.8), 1.0, true)
			if bool(w["evolved"]):
				draw_arc(bp, 11.0, 0.0, TAU, 16, U.col("#ffd166", 0.32), 1.0, true)
	# Hurt flash ring
	if e.hit_flash > 0.0:
		draw_arc(p, 18.0 + (0.25 - e.hit_flash) * 70.0, 0.0, TAU, 24, U.col("#e24c57", e.hit_flash * 3.0), 2.0, true)
	# Invulnerable ward shimmer
	if e.invuln > 0.85:
		draw_arc(p, 20.0 + sin(t * 14.0) * 2.0, 0.0, TAU, 28, U.col("#ffc857", 0.7), 2.0, true)


func _draw_projectiles(t: float) -> void:
	for p in engine.projectiles:
		var pos: Vector2 = p["pos"]
		var c: Color = U.col(p["color"])
		var kind: String = String(p["kind"])
		if kind == "homing":
			var dir: Vector2 = Vector2(p["vel"]).normalized() if Vector2(p["vel"]).length() > 0.1 else Vector2.UP
			var flap: float = sin(t * 20.0 + pos.x) * 2.2
			var perp := Vector2(-dir.y, dir.x)
			_poly(pos, [Vector2(0, 0), -dir * 5.0 + perp * (5.5 + flap), -dir * 2.0 + perp * 2.0], U.col(c, 0.6))
			_poly(pos, [Vector2(0, 0), -dir * 5.0 - perp * (5.5 + flap), -dir * 2.0 - perp * 2.0], U.col(c, 0.6))
			U.glow(self, pos, 8.0, c, 0.28, 2)
			draw_circle(pos, 2.8, U.col("#fff6da"))
		elif kind == "boomerang":
			var dir2: Vector2 = Vector2(p["vel"]).normalized()
			if bool(p["returning"]):
				dir2 = (engine.player_pos - pos).normalized()
			U.glow(self, pos, 14.0, c, 0.28, 3)
			draw_arc(pos, 8.5, dir2.angle() - 1.15, dir2.angle() + 1.15, 10, c, 3.2, true)
			draw_arc(pos, 11.5, dir2.angle() - 0.7, dir2.angle() + 0.7, 8, U.col("#fff6da", 0.55), 1.2, true)
			draw_circle(pos + dir2.rotated(PI * 0.5) * 3.5, 2.2, U.col(c, 0.85))
		else:
			var vel: Vector2 = p["vel"]
			var dir3: Vector2 = vel.normalized() if vel.length() > 0.1 else Vector2.UP
			draw_line(pos - dir3 * 10.0, pos, U.col(c, 0.24), 4.0, true)
			U.glow(self, pos, 11.0, c, 0.30, 3)
			if bool(p.get("evolved", false)):
				# diamond-headed lance
				U.diamond(self, pos, float(p["radius"]) + 1.6, c)
				draw_circle(pos, 2.0, Color(1, 0.97, 0.86, 0.9))
				draw_line(pos - dir3 * 16.0, pos, U.col(c, 0.55), 2.0, true)
			else:
				draw_circle(pos, float(p["radius"]), c)
				draw_circle(pos, max(1.0, float(p["radius"]) * 0.46), Color(1, 0.97, 0.86, 0.9))
				if String(p["kind"]) == "bolt":
					U.diamond(self, pos - dir3 * 3.0, 1.8, U.col(c, 0.8))


# ---------------------------------------------------------------------------
# Effects
# ---------------------------------------------------------------------------

func _draw_effects(t: float) -> void:
	for ef in engine.effects:
		var k: float = clampf(float(ef["t"]) / max(0.01, float(ef["life"])), 0.0, 1.0)
		var pos: Vector2 = ef["pos"] if ef.has("pos") else Vector2.ZERO
		var c: Color = U.col(String(ef.get("color", "#ffc857")))
		var alpha: float = 1.0 - k
		match String(ef["type"]):
			"nova", "burst":
				var target_r: float = float(ef["radius"])
				var rr: float = target_r * (0.25 + 0.75 * ease(k, 0.35))
				draw_circle(pos, rr, U.col(c, 0.055 * alpha))
				draw_arc(pos, rr, 0.0, TAU, 44, U.col(c, 0.85 * alpha), 3.0, true)
				draw_arc(pos, rr * 0.82, 0.0, TAU, 40, U.col(c, 0.5 * alpha), 1.4, true)
				if String(ef["type"]) == "burst":
					for i in range(12):
						var a: float = float(i) * TAU / 12.0 + k * 0.4
						draw_line(pos + Vector2.from_angle(a) * rr * 0.5, pos + Vector2.from_angle(a) * rr * 1.08, U.col("#fff1b8", 0.6 * alpha), 1.6, true)
				elif bool(ef.get("evolved", false)):
					draw_arc(pos, rr * 1.1, 0.0, TAU, 40, U.col("#fff1b8", 0.45 * alpha), 1.6, true)
			"cinder_boom":
				var r2: float = float(ef["radius"]) * (0.3 + 0.7 * ease(k, 0.3))
				U.glow(self, pos, r2 * 0.9, U.col("#ff8a3d"), 0.16 * alpha, 3)
				draw_arc(pos, r2, 0.0, TAU, 36, U.col("#ff8a3d", 0.86 * alpha), 2.6, true)
				draw_circle(pos, r2 * 0.45, U.col("#ffc857", 0.13 * alpha))
				var stacks: int = int(ef.get("stacks", 1))
				for i in range(4 + stacks * 2):
					var a2: float = float(i) * 2.39 + k * 2.0
					var rp: Vector2 = pos + Vector2.from_angle(a2) * r2 * (0.5 + 0.5 * k)
					draw_circle(rp, 2.2 * (1.0 - k * 0.6), U.col("#ffb347", alpha))
			"small_nova":
				var rr2: float = float(ef["radius"]) * (0.4 + 0.6 * k)
				draw_arc(pos, rr2, 0.0, TAU, 24, U.col(c, 0.7 * alpha), 2.0, true)
			"sigil_boom", "hazard_boom", "boss_ring":
				var rr3: float = float(ef["radius"]) * (0.3 + 0.7 * ease(k, 0.3))
				draw_circle(pos, rr3, U.col(c, 0.06 * alpha))
				draw_arc(pos, rr3, 0.0, TAU, 32, U.col(c, 0.8 * alpha), 2.4, true)
				if String(ef["type"]) == "sigil_boom" and bool(ef.get("evolved", false)):
					U.star(self, pos, rr3 * 0.8, 8, 0.45, U.col("#fff1b8", 0.6 * alpha), k * 1.4)
			"chain":
				var pts: Array = ef["pts"]
				if pts.size() >= 2:
					var bright: Color = U.col("#e6f6ff" if bool(ef.get("evolved", false)) else c.lerp(Color.WHITE, 0.55), 0.95 * alpha)
					for i in range(pts.size() - 1):
						U.wavy_line(self, pts[i], pts[i + 1], U.col(c, 0.3 * alpha), 6.0, 5)
						U.wavy_line(self, pts[i], pts[i + 1], bright, 2.0, 5)
					for i in range(pts.size()):
						U.glow(self, pts[i], 12.0, c, 0.3 * alpha, 2)
						draw_circle(pts[i], 2.6, Color(1, 1, 1, 0.8 * alpha))
			"dmg_num":
				if show_damage_numbers:
					var txt: String = str(ef.get("text", ""))
					var crit: bool = bool(ef.get("crit", false))
					var fs: int = 11 if crit else 8
					var dp: Vector2 = pos + Vector2(0, -k * 18.0)
					var tc: Color = U.col("#ffe08a") if crit else U.col("#f6ead0")
					tc.a = alpha
					draw_string(U.font("bold"), dp + Vector2(0.8, 0.8), txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, Color(0, 0, 0, alpha * 0.7))
					draw_string(U.font("bold"), dp, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, tc)
			"death_puff":
				var pr: float = float(ef["radius"]) * (0.4 + 0.6 * k)
				draw_circle(pos, pr, U.col(c, 0.18 * alpha))
				for i in range(4):
					var a3: float = float(i) * 1.57 + pos.x * 0.1
					draw_circle(pos + Vector2.from_angle(a3) * pr * 0.9, 2.4 * (1.0 - k * 0.5), U.col(c, 0.5 * alpha))
			"boss_warn":
				draw_arc(pos, float(ef["radius"]) * (0.5 + 0.5 * k), 0.0, TAU, 32, U.col("#e24c57", 0.7 * alpha), 3.0, true)
				draw_arc(pos, float(ef["radius"]) * 0.55, t, t + TAU * 0.75, 24, U.col("#ffc857", 0.6 * alpha), 2.0, true)
			"boss_death":
				var br: float = float(ef["radius"]) * (0.4 + 0.6 * k)
				draw_circle(pos, br, U.col(c, 0.14 * alpha))
				draw_arc(pos, br, 0.0, TAU, 36, U.col("#ffe4a3", 0.85 * alpha), 3.5, true)
				for i in range(10):
					var a4: float = float(i) * TAU / 10.0 + k
					var bp2: Vector2 = pos + Vector2.from_angle(a4) * br * (0.7 + 0.3 * k)
					U.diamond(self, bp2, 4.0 * (1.0 - k * 0.5), U.col("#ffd166", alpha))
			"aura_pulse":
				draw_arc(pos, float(ef["radius"]) * (0.9 + 0.1 * k), 0.0, TAU, 36, U.col(c, 0.36 * alpha), 2.0, true)
			"zone_tick":
				draw_arc(pos, float(ef["radius"]) * 0.85, 0.0, TAU, 28, U.col(c, 0.35 * alpha), 1.4, true)
			"levelup":
				draw_arc(pos, float(ef["radius"]) * (0.35 + 0.65 * k), 0.0, TAU, 28, U.col("#ffe4a3", 0.8 * alpha), 2.4, true)
				for i in range(6):
					var a5: float = float(i) * TAU / 6.0 + k
					U.diamond(self, pos + Vector2.from_angle(a5) * float(ef["radius"]) * k, 3.2 * (1.0 - k * 0.4), U.col("#ffd166", alpha))
			"heal":
				U.heart(self, pos + Vector2(0, -10.0 - k * 16.0), 6.0 * (1.0 - k * 0.3), U.col("#ff6f87", alpha))
				draw_arc(pos, float(ef["radius"]) * (0.4 + 0.7 * k), 0.0, TAU, 22, U.col("#ff6f87", 0.65 * alpha), 1.8, true)
			"player_hit":
				draw_circle(pos, float(ef["radius"]) * (0.5 + 0.7 * k), U.col("#e24c57", 0.22 * alpha))
				draw_arc(pos, float(ef["radius"]) * (0.5 + 0.7 * k), 0.0, TAU, 20, U.col("#e24c57", 0.75 * alpha), 2.0, true)
			"hit_spark":
				draw_circle(pos, float(ef["radius"]) * (1.0 - k * 0.5), U.col("#ffd9dc", 0.7 * alpha))
			"awaken":
				var ar: float = float(ef["radius"]) * (0.25 + 0.75 * k)
				draw_arc(pos, ar, 0.0, TAU, 40, U.col("#ffc857", 0.85 * alpha), 3.0, true)
				draw_arc(pos, ar * 0.8, 0.0, TAU, 36, U.col("#fff1b8", 0.55 * alpha), 1.8, true)
				U.star(self, pos, ar * 0.6, 8, 0.42, U.col("#fff1b8", 0.5 * alpha), k * 2.0)
			"ending":
				var er: float = float(ef["radius"]) * (0.2 + 0.8 * ease(k, 0.25))
				draw_circle(pos, er, U.col(c, 0.10 * alpha))
				draw_arc(pos, er, 0.0, TAU, 44, U.col(c, 0.85 * alpha), 3.0, true)
				if bool(engine.victory):
					for i in range(14):
						var a6: float = float(i) * TAU / 14.0 + k * 0.8
						U.diamond(self, pos + Vector2.from_angle(a6) * er * (0.6 + 0.4 * k), 4.2 * (1.0 - k * 0.5), U.col("#ffe4a3", alpha))