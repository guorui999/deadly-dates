extends SceneTree

func _init() -> void:
	var src_path := "res://assets/sprites/faceless_ghost.png"
	var out_path := "res://assets/sprites/anim/faceless_ghost_walk.png"
	var src_img := Image.new()
	var err := src_img.load(src_path)
	if err != OK:
		push_error("Failed to load %s: %d" % [src_path, err])
		quit(1)
		return
	src_img.convert(Image.FORMAT_RGBA8)

	var frame_w := 140
	var frame_h := 400
	var frames := 8
	var sheet := Image.create(frame_w * frames, frame_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))

	var sw := src_img.get_width()
	var sh := src_img.get_height()

	for f in range(frames):
		var phase := float(f) / float(frames) * TAU
		var bob_y := int(round(sin(phase) * 7.0))
		var sway_x := int(round(cos(phase) * 3.0))
		var alpha_mul := 0.84 + 0.14 * sin(phase * 2.0 + 0.4)
		var base_x := f * frame_w + int((frame_w - sw) / 2) + sway_x
		var base_y := int((frame_h - sh) / 2) + bob_y

		# Subtle ghostly trail echo on alternating frames
		var echo_x := -int(round(cos(phase) * 5.0))
		for y in range(sh):
			var wave_dx := int(round(sin(phase + float(y) * 0.035) * (2.5 if y > int(sh * 0.45) else 1.0)))
			for x in range(sw):
				var c := src_img.get_pixel(x, y)
				if c.a <= 0.01:
					continue
				var dx := base_x + x + wave_dx
				var dy := base_y + y
				if dx >= f * frame_w and dx < (f + 1) * frame_w and dy >= 0 and dy < frame_h:
					var out_c := Color(c.r * 0.94, c.g * 0.96, minf(1.0, c.b * 1.04), clampf(c.a * alpha_mul, 0.0, 1.0))
					sheet.set_pixel(dx, dy, out_c)
				# Faint spectral afterimage
				var ex := dx + echo_x
				if ex >= f * frame_w and ex < (f + 1) * frame_w and dy >= 0 and dy < frame_h:
					var cur := sheet.get_pixel(ex, dy)
					if cur.a < 0.05:
						sheet.set_pixel(ex, dy, Color(c.r * 0.55, c.g * 0.65, c.b * 0.85, c.a * 0.22))

	var save_err := sheet.save_png(out_path)
	if save_err != OK:
		push_error("Failed to save %s: %d" % [out_path, save_err])
		quit(2)
		return
	print("OK: baked %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])
	quit(0)
