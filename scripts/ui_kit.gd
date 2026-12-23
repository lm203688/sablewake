class_name UIKit
extends RefCounted
## Shared draw helpers for the custom-drawn Sablewake interface.

const C_BG := Color("#0a0c14")
const C_INK := Color("#111522")
const C_SLATE := Color("#1b2133")
const C_FOG := Color("#2b3350")
const C_IVORY := Color("#f6ead0")
const C_BONE := Color("#d9c8a4")
const C_MUTED := Color("#9d917d")
const C_EMBER := Color("#ff8a3d")
const C_GOLD := Color("#ffc857")
const C_CRIMSON := Color("#e24c57")
const C_ROSE := Color("#ff6f87")
const C_VERDIGRIS := Color("#58d6c2")
const C_VIOLET := Color("#a78bfa")
const C_SHADOW := Color("#05070d")

static var _fonts: Dictionary = {}
static var _sb_cache: Dictionary = {}


static func col(hex: Variant, alpha: float = 1.0) -> Color:
	if typeof(hex) == TYPE_COLOR:
		var cc: Color = hex
		cc.a *= alpha
		return cc
	var c := Color(String(hex))
	c.a *= alpha
	return c


static func font(kind: String = "regular") -> FontFile:
	if _fonts.has(kind):
		return _fonts[kind]
	var file := "Lato-Regular.ttf"
	match kind:
		"bold":
			file = "Lato-Bold.ttf"
		"semibold":
			file = "Lato-Semibold.ttf"
		"regular":
			file = "Lato-Regular.ttf"
		"italic":
			file = "Lato-Italic.ttf"
	if not ResourceLoader.exists("res://assets/fonts/" + file):
		file = "Lato-Regular.ttf"
	var f: FontFile = load("res://assets/fonts/" + file)
	_fonts[kind] = f
	return f


static func text(ci: CanvasItem, kind: String, pos: Vector2, txt: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f := font(kind)
	ci.draw_string(f, Vector2(pos.x, pos.y + f.get_ascent(size)), txt, align, width, size, color)


static func text_w(ci: CanvasItem, kind: String, pos: Vector2, txt: String, size: int) -> float:
	return font(kind).get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func wrap_lines(fkind: String, txt: String, size: int, max_width: float) -> Array:
	var f := font(fkind)
	var lines: Array = []
	for para in txt.split("\n"):
		if para.strip_edges() == "":
			lines.append("")
			continue
		var words := para.split(" ")
		var cur := ""
		for w in words:
			var trial := w if cur == "" else cur + " " + w
			var tw: float = f.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if tw <= max_width or cur == "":
				cur = trial
			else:
				lines.append(cur)
				cur = w
		if cur != "":
			lines.append(cur)
	return lines


## Draws wrapped text from top-left; returns the y coordinate after the last line.
static func para(ci: CanvasItem, kind: String, pos: Vector2, txt: String, size: int, color: Color, width: float, line_h: float = 0.0, align: int = HORIZONTAL_ALIGNMENT_LEFT, max_lines: int = -1) -> float:
	var lines: Array = wrap_lines(kind, txt, size, width)
	var lh: float = line_h if line_h > 0.0 else float(size) * 1.32
	var y: float = pos.y
	var count := 0
	for line in lines:
		if max_lines > 0 and count >= max_lines:
			break
		text(ci, kind, Vector2(pos.x, y), String(line), size, color, align, width)
		y += lh
		count += 1
	return y


static func _sb(bg: Color, radius: int, border: Color, bw: int, shadow: bool = false) -> StyleBoxFlat:
	var key: String = "%s|%s|%d|%s|%d|%s" % [bg.to_html(true), border.to_html(true), radius, str(bw), int(shadow), str(bg.a)]
	if _sb_cache.has(key):
		return _sb_cache[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.38)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 4)
	_sb_cache[key] = sb
	return sb


static func panel(ci: CanvasItem, rect: Rect2, bg: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), bw: int = 0, shadow: bool = false) -> void:
	ci.draw_style_box(_sb(bg, radius, border, bw, shadow), rect)


static func pill(ci: CanvasItem, rect: Rect2, bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	panel(ci, rect, bg, int(min(rect.size.y * 0.5, 18.0)), border, bw)


static func gradient_rect(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	ci.draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


static func hgradient_rect(ci: CanvasItem, rect: Rect2, left: Color, right: Color) -> void:
	var pts := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	ci.draw_polygon(pts, PackedColorArray([left, right, right, left]))


static func glow(ci: CanvasItem, center: Vector2, radius: float, color: Color, strength: float = 0.16, layers: int = 5) -> void:
	var c := color
	for i in range(layers, 0, -1):
		var t: float = float(i) / float(layers)
		c.a = color.a * strength * (1.0 - t * 0.72)
		ci.draw_circle(center, radius * t, c)


static func diamond(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0)]), color)


static func star(ci: CanvasItem, center: Vector2, r: float, points: int, inner: float, color: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in range(points * 2):
		var ang: float = rot - PI * 0.5 + PI * float(i) / float(points)
		var rr: float = r if i % 2 == 0 else r * inner
		pts.append(center + Vector2.from_angle(ang) * rr)
	ci.draw_colored_polygon(pts, color)


static func flame(ci: CanvasItem, base: Vector2, h: float, w: float, outer: Color, inner: Color, sway: float = 0.0) -> void:
	var tip := base + Vector2(sway, -h)
	var pts := PackedVector2Array([
		base + Vector2(-w * 0.5, 0.0),
		base + Vector2(-w * 0.42, -h * 0.36),
		base + Vector2(-w * 0.18 + sway * 0.4, -h * 0.62),
		tip,
		base + Vector2(w * 0.22 + sway * 0.4, -h * 0.58),
		base + Vector2(w * 0.44, -h * 0.32),
		base + Vector2(w * 0.5, 0.0),
		base + Vector2(0.0, h * 0.09),
	])
	ci.draw_colored_polygon(pts, outer)
	var pts2 := PackedVector2Array([
		base + Vector2(-w * 0.26, -h * 0.04),
		base + Vector2(-w * 0.17 + sway * 0.3, -h * 0.36),
		base + Vector2(sway * 0.55, -h * 0.66),
		base + Vector2(w * 0.22 + sway * 0.3, -h * 0.32),
		base + Vector2(w * 0.26, -h * 0.04),
		base + Vector2(0.0, h * 0.02),
	])
	ci.draw_colored_polygon(pts2, inner)


static func heart(ci: CanvasItem, center: Vector2, s: float, color: Color) -> void:
	ci.draw_circle(center + Vector2(-s * 0.42, -s * 0.1), s * 0.5, color)
	ci.draw_circle(center + Vector2(s * 0.42, -s * 0.1), s * 0.5, color)
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(-s * 0.84, s * 0.12), center + Vector2(s * 0.84, s * 0.12), center + Vector2(0, s * 0.95)]), color)


static func wavy_line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float = 1.6, segments: int = 6) -> void:
	var pts := PackedVector2Array()
	var n: Vector2 = (b - a)
	var perp := Vector2(-n.y, n.x).normalized()
	for i in range(segments + 1):
		var t: float = float(i) / float(segments)
		var amp: float = sin(t * PI) * sin(float(i) * 2.7 + a.x * 0.05) * 4.0
		pts.append(a + n * t + perp * amp)
	ci.draw_polyline(pts, color, width, true)


static func draw_button(ci: CanvasItem, rect: Rect2, label: String, style: String = "ghost", pressed: bool = false, font_size: int = 13) -> void:
	var bg: Color
	var border: Color
	var fg: Color
	match style:
		"primary":
			bg = col("#ffc857") if not pressed else col("#ffb347")
			border = col("#fff2c4", 0.9)
			fg = Color("#1a140a")
		"danger":
			bg = col("#3a1820") if not pressed else col("#54202b")
			border = col("#e24c57", 0.75)
			fg = col("#ffd9dc")
		"goldline":
			bg = col("#1b1710") if not pressed else col("#2a2216")
			border = col("#ffc857", 0.82)
			fg = col("#ffe4a3")
		_:
			bg = col("#151a2a", 0.92) if not pressed else col("#232b42")
			border = col("#6b7597", 0.55)
			fg = col("#f6ead0")
	panel(ci, rect, bg, 9, border, 1, style == "primary")
	text(ci, "bold", Vector2(rect.position.x, rect.position.y + (rect.size.y - float(font_size) * 1.25) * 0.5), label, font_size, fg, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)


static func draw_lantern_emblem(ci: CanvasItem, center: Vector2, scale: float, t: float, lit: bool = true) -> void:
	# A stylized brass lantern with a living ember and moth wings.
	var s: float = scale
	var sway: float = sin(t * 1.7) * 1.4 * s
	# wings
	for side in [-1.0, 1.0]:
		var w1 := PackedVector2Array([
			center + Vector2(side * 9.0 * s, -4.0 * s),
			center + Vector2(side * 42.0 * s, -30.0 * s + sway),
			center + Vector2(side * 46.0 * s, -4.0 * s),
			center + Vector2(side * 24.0 * s, 7.0 * s),
		])
		var w2 := PackedVector2Array([
			center + Vector2(side * 9.0 * s, 4.0 * s),
			center + Vector2(side * 37.0 * s, 16.0 * s + sway * 0.6),
			center + Vector2(side * 28.0 * s, 34.0 * s),
			center + Vector2(side * 10.0 * s, 15.0 * s),
		])
		ci.draw_colored_polygon(w1, col("#f0c27b", 0.20))
		ci.draw_colored_polygon(w2, col("#a78bfa", 0.16))
		ci.draw_polyline(PackedVector2Array([w1[0], w1[1], w1[2], w1[3]]), col("#ffd166", 0.42), max(1.0, 1.2 * s))
		ci.draw_polyline(PackedVector2Array([w2[0], w2[1], w2[2], w2[3]]), col("#c4b5fd", 0.36), max(1.0, 1.0 * s))
	# top ring
	ci.draw_arc(center + Vector2(0, -38.0 * s), 7.0 * s, PI * 1.08, PI * 1.92, 16, col("#e0b878"), 2.4 * s)
	# cap
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-18.0 * s, -24.0 * s), center + Vector2(0.0, -34.0 * s),
		center + Vector2(18.0 * s, -24.0 * s), center + Vector2(14.0 * s, -18.0 * s),
		center + Vector2(-14.0 * s, -18.0 * s),
	]), col("#d9a45c"))
	# glass body
	var body := PackedVector2Array([
		center + Vector2(-14.0 * s, -17.0 * s), center + Vector2(14.0 * s, -17.0 * s),
		center + Vector2(17.0 * s, 15.0 * s), center + Vector2(-17.0 * s, 15.0 * s),
	])
	ci.draw_colored_polygon(body, col("#1a1320", 0.92))
	if lit:
		glow(ci, center + Vector2(0, 0), 48.0 * s, col("#ff8a3d"), 0.20, 5)
		glow(ci, center + Vector2(0, 1.0 * s), 23.0 * s, col("#ffc857"), 0.36, 4)
		flame(ci, center + Vector2(0, 9.0 * s), 26.0 * s, 15.0 * s, col("#ff8a3d"), col("#ffe8a0"), sway * 0.8)
	# brass ribs
	ci.draw_polyline(PackedVector2Array([body[0], body[3], body[2], body[1]]), col("#e0b878"), max(1.0, 1.6 * s))
	ci.draw_line(center + Vector2(0, -17.0 * s), center + Vector2(0, 15.0 * s), col("#e0b878", 0.42), max(1.0, 1.1 * s))
	ci.draw_line(center + Vector2(-14.0 * s, -1.0 * s), center + Vector2(14.0 * s, -1.0 * s), col("#e0b878", 0.30), max(1.0, 1.0 * s))
	# base
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-18.0 * s, 15.0 * s), center + Vector2(18.0 * s, 15.0 * s),
		center + Vector2(22.0 * s, 23.0 * s), center + Vector2(-22.0 * s, 23.0 * s),
	]), col("#b8854a"))
	ci.draw_line(center + Vector2(-22.0 * s, 23.0 * s), center + Vector2(22.0 * s, 23.0 * s), col("#ffe4a3", 0.55), max(1.0, 1.2 * s))


static func draw_character_portrait(ci: CanvasItem, center: Vector2, s: float, cid: String, t: float = 0.0, locked: bool = false) -> void:
	var ch: Dictionary = SableData.CHARACTERS.get(cid, SableData.CHARACTERS["wren"])
	var pc: Color = Color(String(ch.get("palette", "#ffc857")))
	var muted := Color(0.36, 0.37, 0.45)
	if locked:
		pc = muted
	# halo
	ci.draw_circle(center + Vector2(0, 2.0 * s), 34.0 * s, col("#0b0e18", 0.85))
	ci.draw_arc(center + Vector2(0, 2.0 * s), 34.0 * s, 0.0, TAU, 32, col(pc, 0.55 if not locked else 0.20), max(1.0, 1.6 * s))
	ci.draw_arc(center + Vector2(0, 2.0 * s), 37.5 * s, -0.8, 0.8, 12, col("#ffc857", 0.65 if not locked else 0.15), max(1.0, 1.1 * s))
	# shoulders / cloak
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-26.0 * s, 27.0 * s), center + Vector2(-17.0 * s, 4.0 * s),
		center + Vector2(0.0, -1.0 * s), center + Vector2(17.0 * s, 4.0 * s),
		center + Vector2(26.0 * s, 27.0 * s),
	]), col("#131829"))
	ci.draw_polyline(PackedVector2Array([center + Vector2(-17.0 * s, 6.0 * s), center + Vector2(0.0, 20.0 * s), center + Vector2(17.0 * s, 6.0 * s)]), col(pc, 0.55 if not locked else 0.2), max(1.0, 1.5 * s))
	# hood
	ci.draw_circle(center + Vector2(0, -10.0 * s), 15.5 * s, col("#1a2033"))
	ci.draw_circle(center + Vector2(0, -8.0 * s), 8.5 * s, col("#05070d"))
	# eyes
	var eye_c: Color = pc if not locked else muted
	ci.draw_circle(center + Vector2(-3.6 * s, -8.5 * s), 1.25 * s, eye_c)
	ci.draw_circle(center + Vector2(3.6 * s, -8.5 * s), 1.25 * s, eye_c)
	# emblem accents per character
	match cid:
		"wren":
			UIKit_glow_point(ci, center + Vector2(0, 15.0 * s), 4.5 * s, col("#ffc857", 0.9))
			ci.draw_arc(center + Vector2(0, 14.0 * s), 7.0 * s, 0, TAU, 16, col("#ffc857", 0.65), max(1.0, 1.2 * s))
		"mara":
			ci.draw_line(center + Vector2(-12.0 * s, 16.0 * s), center + Vector2(0, 5.0 * s), col("#ff8a3d", 0.8), max(1.0, 2.0 * s))
			ci.draw_line(center + Vector2(0, 5.0 * s), center + Vector2(12.0 * s, 16.0 * s), col("#ff8a3d", 0.8), max(1.0, 2.0 * s))
		"tobias":
			UIKit_glow_point(ci, center + Vector2(0, 14.0 * s), 4.0 * s, col("#7dd3fc", 0.9))
			ci.draw_arc(center + Vector2(0, 15.0 * s), 8.5 * s, PI * 1.1, PI * 1.9, 12, col("#7dd3fc", 0.7), max(1.0, 1.1 * s))
		"ione":
			for k in range(3):
				var ang: float = -PI * 0.5 + (k - 1) * 0.6
				var pos = center + Vector2(cos(ang), sin(ang)) * 12.0 * s + Vector2(0, 10.0 * s)
				ci.draw_circle(pos, 2.4 * s, col("#ffd166", 0.85))
			ci.draw_circle(center + Vector2(0, 15.0 * s), 3.2 * s, col("#e24c57", 0.9))
		"unlit":
			UIKit_glow_point(ci, center + Vector2(0, 14.0 * s), 4.6 * s, col("#a78bfa", 0.95))
			for k in range(3):
				var ang2: float = -PI * 0.5 + (k - 1) * 0.66
				ci.draw_line(center + Vector2(0, 15.0 * s), center + Vector2(0, 15.0 * s) + Vector2(cos(ang2), sin(ang2)) * 10.0 * s, col("#a78bfa", 0.8), max(1.0, 1.3 * s))
	if locked:
		# padlock
		var lc := Vector2(center.x, center.y + 24.0 * s)
		panel(ci, Rect2(lc - Vector2(8.0 * s, 3.0 * s), Vector2(16.0 * s, 12.0 * s)), col("#141827"), 3, col("#8d8b98", 0.6), 1)
		ci.draw_arc(lc + Vector2(0, -3.0 * s), 5.0 * s, PI, TAU, 12, col("#8d8b98", 0.8), max(1.0, 1.5 * s))


static func UIKit_glow_point(ci: CanvasItem, pos: Vector2, r: float, color: Color) -> void:
	ci.draw_circle(pos, r * 0.55, color)
	ci.draw_circle(pos, r * 0.22, col("#fff6d8", 0.9))

static func draw_glyph(ci: CanvasItem, center: Vector2, r: float, kind: String, color: Color, t: float = 0.0) -> void:
	ci.draw_circle(center, r, col("#0b0e18", 0.9))
	ci.draw_arc(center, r, 0.0, TAU, 28, col(color, 0.72), max(1.0, r * 0.06), true)
	match kind:
		"bolt":
			diamond(ci, center, r * 0.55, color)
			ci.draw_circle(center, r * 0.16, Color(1, 1, 0.9, 0.9))
		"orbit":
			ci.draw_arc(center, r * 0.56, 0.0, TAU, 22, col(color, 0.45), max(1.0, r * 0.07), true)
			for k in range(3):
				var a: float = t * 0.8 + float(k) * TAU / 3.0
				diamond(ci, center + Vector2.from_angle(a) * r * 0.56, r * 0.16, color)
		"nova":
			ci.draw_arc(center, r * 0.58, 0.0, TAU, 24, color, max(1.4, r * 0.12), true)
			ci.draw_arc(center, r * 0.32, 0.0, TAU, 18, col(color, 0.55), max(1.0, r * 0.07), true)
			glow(ci, center, r * 0.3, color, 0.35, 2)
		"homing":
			for side in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([center, center + Vector2(side * r * 0.72, -r * 0.48), center + Vector2(side * r * 0.42, r * 0.16)]), col(color, 0.62))
			ci.draw_circle(center, r * 0.2, color)
		"chain":
			var pts := PackedVector2Array([center + Vector2(-r * 0.62, -r * 0.2), center + Vector2(-r * 0.22, -r * 0.52), center + Vector2(-r * 0.02, 0.0), center + Vector2(r * 0.24, r * 0.48), center + Vector2(r * 0.62, -r * 0.34)])
			ci.draw_polyline(pts, color, max(1.8, r * 0.14), true)
		"aura":
			ci.draw_arc(center, r * 0.62, 0.0, TAU, 24, col(color, 0.55), max(1.0, r * 0.07), true)
			ci.draw_arc(center, r * 0.38, 0.0, TAU, 18, color, max(1.4, r * 0.11), true)
		"cone":
			for k in range(3):
				var a2: float = -PI * 0.5 + (float(k) - 1.0) * 0.46
				ci.draw_line(center + Vector2(0, r * 0.42), center + Vector2(0, r * 0.42) + Vector2.from_angle(a2) * r * 0.95, color, max(1.6, r * 0.12), true)
		"zone":
			for k in range(4):
				var a3: float = float(k) * TAU / 4.0 + 0.4
				ci.draw_line(center + Vector2.from_angle(a3) * r * 0.25, center + Vector2.from_angle(a3) * r * 0.68, color, max(1.5, r * 0.11), true)
			diamond(ci, center, r * 0.26, col(color, 0.85))
		"boomerang":
			ci.draw_arc(center, r * 0.5, -2.2, 2.2, 16, color, max(2.0, r * 0.15), true)
			ci.draw_arc(center, r * 0.68, -1.7, 1.7, 14, col(color, 0.5), max(1.0, r * 0.07), true)
		"sigil":
			star(ci, center, r * 0.6, 5, 0.45, col(color, 0.85), t * 0.4)
			ci.draw_arc(center, r * 0.68, 0.0, TAU, 24, col(color, 0.45), max(1.0, r * 0.06), true)
		"passive":
			ci.draw_arc(center, r * 0.52, 0.0, TAU, 22, color, max(1.4, r * 0.11), true)
			for k in range(4):
				var a4: float = float(k) * TAU / 4.0 + PI * 0.25
				ci.draw_circle(center + Vector2.from_angle(a4) * r * 0.52, r * 0.12, col("#fff1b8"))
		"heart":
			heart(ci, center, r * 0.6, color)
		"soot":
			ci.draw_circle(center, r * 0.6, color)
			ci.draw_circle(center, r * 0.38, col("#6b4a19"))
			flame(ci, center + Vector2(0, r * 0.3), r * 0.46, r * 0.32, col("#ffc857"), col("#fff1b8"))
		"lock":
			ci.draw_arc(center + Vector2(0, -r * 0.12), r * 0.32, PI, TAU, 12, color, max(1.2, r * 0.12), true)
			panel(ci, Rect2(center + Vector2(-r * 0.42, -r * 0.08), Vector2(r * 0.84, r * 0.64)), col("#151827"), 3, color, 1)
		_:
			diamond(ci, center, r * 0.5, color)
