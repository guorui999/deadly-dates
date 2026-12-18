extends Node

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _wipe_rect: ColorRect
var _lid_top: ColorRect
var _lid_bottom: ColorRect
var _glitch_root: Control
var _glitch_bars: Array[ColorRect] = []
var _card_box: CenterContainer
var _lbl_time: Label
var _lbl_place: Label
var _lbl_bridge: Label
var _is_transitioning: bool = false
var _skip_card: bool = false

func _ready() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)

	# 1. 方向性横扫遮罩（同建筑相邻切换）
	_wipe_rect = ColorRect.new()
	_wipe_rect.color = Color(0.015, 0.018, 0.025, 1.0)
	_wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe_rect.visible = false
	_fade_layer.add_child(_wipe_rect)

	# 2. 上下眼皮眨眼遮罩（宿醉/惊醒/昏迷）
	_lid_top = ColorRect.new()
	_lid_top.color = Color(0.01, 0.01, 0.015, 1.0)
	_lid_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lid_top.visible = false
	_fade_layer.add_child(_lid_top)

	_lid_bottom = ColorRect.new()
	_lid_bottom.color = Color(0.01, 0.01, 0.015, 1.0)
	_lid_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lid_bottom.visible = false
	_fade_layer.add_child(_lid_bottom)

	# 3. 故障色差撕裂层（恐怖异变/既视感）
	_glitch_root = Control.new()
	_glitch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_root.visible = false
	_fade_layer.add_child(_glitch_root)
	for _i: int in range(8):
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glitch_root.add_child(bar)
		_glitch_bars.append(bar)

	# 4. 电影感时间/地点过渡卡
	_card_box = CenterContainer.new()
	_card_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.modulate.a = 0.0
	_fade_layer.add_child(_card_box)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(vb)

	_lbl_time = Label.new()
	_lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_time.add_theme_font_size_override("font_size", 15)
	_lbl_time.add_theme_color_override("font_color", Color(0.92, 0.78, 0.50))
	vb.add_child(_lbl_time)

	_lbl_place = Label.new()
	_lbl_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_place.add_theme_font_size_override("font_size", 28)
	_lbl_place.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	vb.add_child(_lbl_place)

	_lbl_bridge = Label.new()
	_lbl_bridge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_bridge.custom_minimum_size = Vector2(680, 0)
	_lbl_bridge.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_bridge.add_theme_font_size_override("font_size", 15)
	_lbl_bridge.add_theme_color_override("font_color", Color(0.76, 0.78, 0.84))
	vb.add_child(_lbl_bridge)

	add_child(_fade_layer)

func _input(event: InputEvent) -> void:
	if not _is_transitioning:
		return
	if event is InputEventMouseButton and event.pressed:
		_skip_card = true
	elif event is InputEventKey and event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_E):
		_skip_card = true

func goto_scene(scene_path: String, fade_time: float = 0.45) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_card_box.modulate.a = 0.0
	_fade_rect.color = Color(0.02, 0.02, 0.03, _fade_rect.color.a)
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, fade_time)
	await tw.finished
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, fade_time)
	await tw2.finished
	_is_transitioning = false

# 4 级分级场景转场引擎：
# style = "wipe" (同建筑方向横扫) | "blink" (上下眼皮眨眼醒来) | "glitch" (故障色差异变) | "card" (跨地点淡黑+字卡/快速淡入)
func transition_stage(time_label: String, place_label: String, bridge_line: String, on_midpoint: Callable, style: String = "card", opts: Dictionary = {}) -> void:
	if _is_transitioning:
		on_midpoint.call()
		return
	_is_transitioning = true
	_skip_card = false

	var is_headless: bool = DisplayServer.get_name() == "headless"
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)

	var jcut_sfx: String = str(opts.get("jcut_sfx", ""))
	var compact_card: bool = bool(opts.get("compact", false))

	if style == "wipe":
		# 1. 同建筑相邻切换：开门声 + 快速方向性黑幕横扫（不弹字卡）
		var dir: int = int(opts.get("dir", 1))
		var dur: float = 0.04 if is_headless else 0.25
		_wipe_rect.visible = true
		_wipe_rect.size = Vector2(vp.x + 80.0, vp.y + 40.0)
		_wipe_rect.position = Vector2(vp.x if dir >= 0 else -(vp.x + 80.0), -20.0)
		AudioManager.play_sfx("footstep")
		var tw_in := create_tween()
		tw_in.tween_property(_wipe_rect, "position:x", -40.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		await tw_in.finished
		if jcut_sfx != "":
			AudioManager.play_sfx(jcut_sfx)
		on_midpoint.call()
		await get_tree().process_frame
		var tw_out := create_tween()
		tw_out.tween_property(_wipe_rect, "position:x", -(vp.x + 80.0) if dir >= 0 else vp.x, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await tw_out.finished
		_wipe_rect.visible = false
		_is_transitioning = false
		return

	if style == "blink":
		# 2. 宿醉/惊醒/昏迷：淡黑闭眼 -> 切换 -> 上下眼皮半睁 -> 轻眨 -> 完全睁开
		var close_dur: float = 0.04 if is_headless else 0.34
		var half_h: float = vp.y * 0.5 + 12.0
		_lid_top.visible = true
		_lid_bottom.visible = true
		_lid_top.size = Vector2(vp.x + 20.0, half_h)
		_lid_bottom.size = Vector2(vp.x + 20.0, half_h)
		_lid_top.position = Vector2(-10.0, -half_h)
		_lid_bottom.position = Vector2(-10.0, vp.y)

		var tw_c := create_tween().set_parallel(true)
		tw_c.tween_property(_lid_top, "position:y", -6.0, close_dur).set_trans(Tween.TRANS_SINE)
		tw_c.tween_property(_lid_bottom, "position:y", vp.y * 0.5 - 6.0, close_dur).set_trans(Tween.TRANS_SINE)
		await tw_c.finished

		if jcut_sfx != "":
			AudioManager.play_sfx(jcut_sfx)
		on_midpoint.call()
		await get_tree().process_frame

		if not is_headless:
			# 先半睁
			var tw_o1 := create_tween().set_parallel(true)
			tw_o1.tween_property(_lid_top, "position:y", -half_h * 0.42, 0.32).set_trans(Tween.TRANS_SINE)
			tw_o1.tween_property(_lid_bottom, "position:y", vp.y * 0.5 + half_h * 0.42, 0.32).set_trans(Tween.TRANS_SINE)
			await tw_o1.finished
			# 轻眨一下
			var tw_b := create_tween().set_parallel(true)
			tw_b.tween_property(_lid_top, "position:y", -6.0, 0.11).set_trans(Tween.TRANS_SINE)
			tw_b.tween_property(_lid_bottom, "position:y", vp.y * 0.5 - 6.0, 0.11).set_trans(Tween.TRANS_SINE)
			await tw_b.finished
			# 完全睁开
			var tw_o2 := create_tween().set_parallel(true)
			tw_o2.tween_property(_lid_top, "position:y", -half_h - 10.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_o2.tween_property(_lid_bottom, "position:y", vp.y + 10.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			await tw_o2.finished

		_lid_top.visible = false
		_lid_bottom.visible = false
		_is_transitioning = false
		return

	if style == "glitch":
		# 3. 恐怖异变/既视感：短促色差撕裂 + 低频冲击音
		_glitch_root.visible = true
		_fade_rect.color = Color(0.02, 0.01, 0.02, 0.0)
		AudioManager.play_sfx(jcut_sfx if jcut_sfx != "" else "tinnitus")
		var steps: int = 1 if is_headless else 6
		for s: int in range(steps):
			_randomize_glitch_bars(vp, float(s + 1) / float(steps))
			_fade_rect.color = Color(0.08, 0.01, 0.03, 0.35 + 0.1 * float(s))
			await get_tree().create_timer(0.03 if is_headless else 0.045).timeout
		_fade_rect.color = Color(0.02, 0.01, 0.02, 0.96)
		on_midpoint.call()
		await get_tree().process_frame
		for s2: int in range(1 if is_headless else 4):
			_randomize_glitch_bars(vp, 1.0 - float(s2) * 0.25)
			_fade_rect.color.a = maxf(0.0, 0.72 - float(s2) * 0.22)
			await get_tree().create_timer(0.02 if is_headless else 0.045).timeout
		_fade_rect.color.a = 0.0
		_glitch_root.visible = false
		_is_transitioning = false
		return

	# 4. 跨地点/跨天：淡黑 + 声音先行（J-Cut）+ 简洁时间地点过渡卡
	if GameState.ui_theme and GameState.ui_theme.default_font:
		var fnt: Font = GameState.ui_theme.default_font
		_lbl_time.add_theme_font_override("font", fnt)
		_lbl_place.add_theme_font_override("font", fnt)
		_lbl_bridge.add_theme_font_override("font", fnt)

	_lbl_time.text = time_label
	_lbl_place.text = place_label
	_lbl_bridge.text = bridge_line
	_lbl_bridge.visible = (bridge_line != "")

	var fade_in_dur: float = 0.05 if is_headless else (0.26 if compact_card else 0.38)
	var hold_dur: float = 0.04 if is_headless else (0.65 if compact_card else 1.15)
	var fade_out_dur: float = 0.05 if is_headless else (0.34 if compact_card else 0.44)

	_fade_rect.color = Color(0.02, 0.022, 0.03, 0.0)
	_card_box.modulate.a = 0.0

	var tw1 := create_tween().set_parallel(true)
	tw1.tween_property(_fade_rect, "color:a", 1.0, fade_in_dur).set_trans(Tween.TRANS_SINE)
	if time_label != "" or place_label != "":
		tw1.tween_property(_card_box, "modulate:a", 1.0, fade_in_dur * 0.85).set_delay(fade_in_dur * 0.2)
	await tw1.finished

	if jcut_sfx != "":
		AudioManager.play_sfx(jcut_sfx)

	on_midpoint.call()
	await get_tree().process_frame

	var elapsed := 0.0
	while elapsed < hold_dur and not _skip_card:
		await get_tree().create_timer(0.05).timeout
		elapsed += 0.05

	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_card_box, "modulate:a", 0.0, fade_out_dur * 0.65)
	tw2.tween_property(_fade_rect, "color:a", 0.0, fade_out_dur).set_trans(Tween.TRANS_SINE)
	await tw2.finished

	_is_transitioning = false

func _randomize_glitch_bars(vp: Vector2, intensity: float) -> void:
	for bar in _glitch_bars:
		var h: float = randf_range(10.0, 58.0)
		bar.size = Vector2(vp.x * randf_range(0.35, 1.0), h)
		bar.position = Vector2(randf_range(-40.0, vp.x * 0.45), randf_range(0.0, vp.y - h))
		var pick: int = randi() % 3
		if pick == 0:
			bar.color = Color(0.88, 0.14, 0.22, 0.42 * intensity)
		elif pick == 1:
			bar.color = Color(0.22, 0.84, 0.94, 0.32 * intensity)
		else:
			bar.color = Color(0.02, 0.02, 0.03, 0.82 * intensity)

func flash_screen(flash_color: Color = Color(0.75, 0.05, 0.08, 0.6), duration: float = 0.35) -> void:
	if _is_transitioning:
		return
	_fade_rect.color = flash_color
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, duration)
