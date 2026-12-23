extends SceneTree
# Renders the 1024x1024 App icon from the in-game lantern emblem and rose-window motif.

class IconArt extends Control:
	const U = preload("res://scripts/ui_kit.gd")

	func _draw() -> void:
		var c := Vector2(512.0, 470.0)
		# Rose window behind the emblem.
		var rc := Vector2(512.0, 446.0)
		var rr := 392.0
		draw_circle(rc, rr * 0.98, U.col("#131228", 0.55))
		draw_arc(rc, rr, 0.0, TAU, 96, U.col("#e0b878", 0.34), 5.0, true)
		draw_arc(rc, rr - 18.0, 0.0, TAU, 96, U.col("#8f8bd8", 0.26), 2.5, true)
		draw_arc(rc, rr * 0.60, 0.0, TAU, 72, U.col("#8f8bd8", 0.22), 2.5, true)
		draw_arc(rc, 118.0, 0.0, TAU, 64, U.col("#e0b878", 0.28), 3.0, true)
		for i in range(12):
			var ang: float = float(i) * TAU / 12.0
			var dir := Vector2(cos(ang), sin(ang))
			var p0 := rc + dir * 118.0
			var p1 := rc + dir * rr * 0.98
			draw_line(p0, p1, U.col("#8f8bd8", 0.16), 2.0, true)
			var mid := rc + dir * 252.0
			var tint: Color = U.col("#f0c27b" if i % 2 == 0 else "#9b8cf0", 0.22)
			draw_circle(mid, 34.0, tint)
			draw_arc(mid, 34.0, 0.0, TAU, 24, U.col("#ffd166", 0.18), 2.0, true)
			U.diamond(self, mid, 14.0, U.col("#ffe4a3", 0.28))
		# Lower mist bands.
		for i in range(5):
			var y := 760.0 + float(i) * 36.0
			draw_line(Vector2(90.0, y), Vector2(934.0, y + sin(float(i) * 1.4) * 10.0), U.col("#3b3566", 0.16), 10.0, true)
		# Warm halo behind the lantern.
		U.glow(self, c + Vector2(0.0, -8.0), 330.0, U.col("#ff8a3d"), 0.24, 9)
		U.glow(self, c + Vector2(0.0, 0.0), 190.0, U.col("#ffc857"), 0.26, 8)
		# Embers drifting upward.
		for i in range(14):
			var a: float = float(i) * 2.399 + 0.6
			var rad: float = 190.0 + float((i * 53) % 250)
			var p := c + Vector2(cos(a) * rad, sin(a) * rad * 0.78 - 30.0)
			if p.x > 70.0 and p.x < 954.0 and p.y > 80.0 and p.y < 900.0:
				draw_circle(p, 4.0 + float(i % 3) * 2.0, U.col("#ffc857", 0.32 + float(i % 4) * 0.1))
		U.draw_lantern_emblem(self, c, 9.2, 0.35, true)
		# Foreground candle-glow puddle.
		U.glow(self, Vector2(512.0, 792.0), 150.0, U.col("#ff8a3d"), 0.20, 5)

	func _process(_delta: float) -> void:
		queue_redraw()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets")
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)

	var bg := ColorRect.new()
	bg.size = Vector2(1024, 1024)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.46);
	float d = length(p);
	vec3 inner = vec3(0.145, 0.105, 0.235);
	vec3 mid = vec3(0.062, 0.052, 0.132);
	vec3 outer = vec3(0.022, 0.018, 0.048);
	vec3 col = mix(inner, mid, smoothstep(0.04, 0.42, d));
	col = mix(col, outer, smoothstep(0.38, 0.80, d));
	col += vec3(0.26, 0.165, 0.055) * smoothstep(0.46, 0.0, length(UV - vec2(0.5, 0.47))) * 0.55;
	col += vec3(0.10, 0.08, 0.22) * smoothstep(0.55, 0.0, length(UV - vec2(0.18, 0.16)));
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += vec3(grain * 0.018);
	COLOR = vec4(col, 1.0);
}
"""
	mat.shader = sh
	bg.material = mat
	vp.add_child(bg)

	var art := IconArt.new()
	art.position = Vector2.ZERO
	art.size = Vector2(1024, 1024)
	vp.add_child(art)

	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img == null:
		print("ICON FAIL: no image")
		quit(1)
		return
	img.convert(Image.FORMAT_RGB8)
	var out_path := "res://assets/icon.png"
	var err := img.save_png(out_path)
	print("ICON %s -> %s (%dx%d)" % ["OK" if err == OK else "FAIL", ProjectSettings.globalize_path(out_path), img.get_width(), img.get_height()])
	quit(0 if err == OK else 1)