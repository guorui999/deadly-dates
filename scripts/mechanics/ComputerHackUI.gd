class_name ComputerHackUI
extends Control

signal puzzle_closed(solved: bool)

var _mode: String = "blueprint" # "blueprint" (Day 4 加密电脑) | "playback" (Day 5 录像逐帧对齐)
var _content_box: VBoxContainer
var _pin_code: String = ""
var _pin_lbl: Label
var _msg_lbl: Label
var _frame_slider: HSlider
var _playback_view: Control
var _panel: PanelContainer
var _playback_locked_once: bool = false

class PlaybackFrameView extends Control:
	var frame_idx: int = 12
	var target_frame: int = 41
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5
		var cy: float = h * 0.52
		draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.06, 1.0), true)
		var locked: bool = absi(frame_idx - target_frame) <= 2
		var bd := Color(0.98, 0.82, 0.42, 0.95) if locked else Color(0.35, 0.42, 0.52, 0.55)
		draw_rect(Rect2(0, 0, w, h), bd, false, 2.0)
		for sy in range(4, int(h), 6):
			draw_line(Vector2(0, sy), Vector2(w, sy), Color(0.18, 0.24, 0.32, 0.16), 1.0)

		var diff: float = float(frame_idx - target_frame)
		var offset_x: float = clampf(diff * 3.8, -110.0, 110.0)
		var offset_y: float = sin(diff * 0.18) * 10.0

		_draw_hand_silhouette(Vector2(cx - offset_x * 0.5, cy - offset_y * 0.4), Color(0.76, 0.82, 0.90, 0.62), Color(0.86, 0.28, 0.30, 0.80))
		_draw_hand_silhouette(Vector2(cx + offset_x * 0.5, cy + offset_y * 0.4), Color(0.46, 0.78, 0.92, 0.58), Color(0.96, 0.22, 0.28, 0.85))

		if locked:
			var pulse := 1.0 + 0.18 * sin(_t * 8.0)
			draw_circle(Vector2(cx - 10, cy + 4), 19.0 * pulse, Color(0.98, 0.32, 0.30, 0.28))
			draw_arc(Vector2(cx - 10, cy + 4), 16.0 * pulse, 0.0, TAU, 24, Color(0.98, 0.82, 0.44, 0.95), 2.2, true)

		draw_rect(Rect2(10, 8, 86, 20), Color(0.0, 0.0, 0.0, 0.55), true)
		var rec_col := Color(0.96, 0.24, 0.26) if fmod(_t, 1.0) < 0.5 else Color(0.55, 0.16, 0.18)
		draw_circle(Vector2(20, 18), 3.5, rec_col)

	func _draw_hand_silhouette(center: Vector2, hand_col: Color, scar_col: Color) -> void:
		var palm := PackedVector2Array([
			center + Vector2(-18, 28), center + Vector2(-22, -2),
			center + Vector2(-10, -14), center + Vector2(14, -14),
			center + Vector2(20, 4), center + Vector2(14, 28)
		])
		draw_colored_polygon(palm, hand_col)
		draw_line(center + Vector2(-18, 12), center + Vector2(-34, -4), hand_col, 7.5, true)
		draw_line(center + Vector2(-10, -10), center + Vector2(-12, -38), hand_col, 6.0, true)
		draw_line(center + Vector2(-1, -12), center + Vector2(-1, -43), hand_col, 6.2, true)
		draw_line(center + Vector2(8, -11), center + Vector2(10, -39), hand_col, 5.8, true)
		draw_line(center + Vector2(16, -6), center + Vector2(22, -28), hand_col, 5.0, true)
		draw_line(center + Vector2(-16, 6), center + Vector2(-6, -2), scar_col, 2.8, true)
		draw_line(center + Vector2(-13, 8), center + Vector2(-9, 1), scar_col, 1.8, true)

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_base()

func _build_base() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.04, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.theme = GameState.ui_theme
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -330
	_panel.offset_right = 330
	_panel.offset_top = -315
	_panel.offset_bottom = 315
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.06, 0.07, 0.10, 0.97)
	p_sb.border_color = Color(0.84, 0.72, 0.46, 0.70)
	p_sb.border_width_top = 3
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(18)
	p_sb.shadow_color = Color(0, 0, 0, 0.65)
	p_sb.shadow_size = 24
	p_sb.content_margin_left = 26
	p_sb.content_margin_right = 26
	p_sb.content_margin_top = 20
	p_sb.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	_content_box = VBoxContainer.new()
	_content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_box.add_theme_constant_override("separation", 12)
	_panel.add_child(_content_box)

func _update_pin_display() -> void:
	if _pin_lbl == null:
		return
	var slots: Array[String] = []
	for i in range(4):
		if i < _pin_code.length():
			slots.append(_pin_code[i])
		else:
			slots.append("_")
	_pin_lbl.text = "   ".join(slots)

func open_blueprint_hack() -> void:
	_mode = "blueprint"
	_pin_code = ""
	_clear_box()
	visible = true

	var t := Label.new()
	t.text = "苏棠的工位电脑 · 加密文件夹"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_content_box.add_child(t)

	var clue := Label.new()
	clue.text = "点击下方数字键盘输入 4 位密码："
	clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clue.add_theme_font_size_override("font_size", 17)
	clue.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	_content_box.add_child(clue)

	# 4位密码槽显示
	var pin_box := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.03, 0.04, 0.06, 0.96)
	psb.border_color = Color(0.88, 0.76, 0.48, 0.65)
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(12)
	psb.content_margin_top = 12
	psb.content_margin_bottom = 12
	pin_box.add_theme_stylebox_override("panel", psb)
	_content_box.add_child(pin_box)

	_pin_lbl = Label.new()
	_pin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin_lbl.add_theme_font_size_override("font_size", 36)
	_pin_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.72))
	pin_box.add_child(_pin_lbl)
	_update_pin_display()

	_msg_lbl = Label.new()
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_msg_lbl.custom_minimum_size = Vector2(0, 44)
	_msg_lbl.add_theme_font_size_override("font_size", 17)
	_content_box.add_child(_msg_lbl)

	# 微信小游戏免软键盘 3×4 数字按键面板
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content_box.add_child(grid)

	var solved_guard := {"done": false}
	var submit_check := func():
		if solved_guard["done"] or not visible:
			return
		if _pin_code == StoryData.PHONE_PASSWORD:
			solved_guard["done"] = true
			AudioManager.play_sfx("unlock")
			WxMiniGameBridge.vibrate_short("medium")
			_msg_lbl.text = "【已解密：《地下室改造图纸》】\n无门无窗的隔音卧室……她打算把你永远留在里面。"
			_msg_lbl.add_theme_color_override("font_color", Color(0.98, 0.45, 0.42))
			await get_tree().create_timer(1.6).timeout
			visible = false
			puzzle_closed.emit(true)
		elif _pin_code.length() == 4:
			AudioManager.play_sfx("relation_down")
			WxMiniGameBridge.vibrate_short("heavy")
			_msg_lbl.text = "密码错误，请重新输入（提示：门缝里那 4 位数字）"
			_msg_lbl.add_theme_color_override("font_color", Color(0.96, 0.36, 0.36))
			_pin_code = ""
			_update_pin_display()

	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "清空", "0", "⌫"]
	for k in keys:
		var kb := Button.new()
		kb.text = k
		kb.focus_mode = Control.FOCUS_NONE
		kb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb.custom_minimum_size = Vector2(0, 58)
		kb.add_theme_font_size_override("font_size", 22)
		var ksb := StyleBoxFlat.new()
		ksb.bg_color = Color(0.11, 0.13, 0.18, 0.94)
		ksb.border_color = Color(0.55, 0.60, 0.72, 0.45)
		ksb.set_border_width_all(1)
		ksb.set_corner_radius_all(12)
		kb.add_theme_stylebox_override("normal", ksb)
		var ksb_p := ksb.duplicate() as StyleBoxFlat
		ksb_p.bg_color = Color(0.22, 0.26, 0.36, 1.0)
		kb.add_theme_stylebox_override("hover", ksb_p)
		kb.add_theme_stylebox_override("pressed", ksb_p)
		var key_val: String = str(k)
		kb.pressed.connect(func():
			if solved_guard["done"]:
				return
			AudioManager.play_sfx("interact")
			if key_val == "清空":
				_pin_code = ""
			elif key_val == "⌫":
				if _pin_code.length() > 0:
					_pin_code = _pin_code.left(_pin_code.length() - 1)
			elif _pin_code.length() < 4:
				_pin_code += key_val
			_update_pin_display()
			if _pin_code.length() == 4:
				submit_check.call()
		)
		grid.add_child(kb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_content_box.add_child(h)

	var btn_hint := Button.new()
	btn_hint.text = "回想线索"
	btn_hint.focus_mode = Control.FOCUS_NONE
	btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hint.custom_minimum_size = Vector2(0, 48)
	btn_hint.add_theme_font_size_override("font_size", 18)
	btn_hint.pressed.connect(func():
		AudioManager.play_sfx("interact")
		_msg_lbl.text = "【备忘线索】台历上被反复圈出的日期，与门缝里手机亮起的数字相同……"
		_msg_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.50))
	)
	h.add_child(btn_hint)

	var btn_close := Button.new()
	btn_close.text = "离开"
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_close.custom_minimum_size = Vector2(0, 48)
	btn_close.add_theme_font_size_override("font_size", 18)
	btn_close.pressed.connect(func():
		if not visible or solved_guard["done"]:
			return
		visible = false
		puzzle_closed.emit(false)
	)
	h.add_child(btn_close)

func open_playback_align() -> void:
	_mode = "playback"
	_playback_locked_once = false
	_clear_box()
	visible = true

	var t := Label.new()
	t.text = "Day 5 宣传片回放 · 第十席异常帧"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 23)
	t.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_content_box.add_child(t)

	var desc := Label.new()
	desc.text = "左右拖动时间轴，让两只手的虎口旧伤完全重合！"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	desc.add_theme_font_size_override("font_size", 17)
	_content_box.add_child(desc)

	var view := PlaybackFrameView.new()
	view.custom_minimum_size = Vector2(0, 180)
	_content_box.add_child(view)
	_playback_view = view

	_frame_slider = HSlider.new()
	_frame_slider.min_value = 1
	_frame_slider.max_value = 60
	_frame_slider.value = 12
	_frame_slider.custom_minimum_size = Vector2(0, 48)
	_content_box.add_child(_frame_slider)

	_msg_lbl = Label.new()
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_msg_lbl.add_theme_font_size_override("font_size", 17)
	_content_box.add_child(_msg_lbl)

	var btn_close := Button.new()
	btn_close.text = "关闭回放"
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.custom_minimum_size = Vector2(0, 54)
	btn_close.add_theme_font_size_override("font_size", 20)
	btn_close.pressed.connect(func(): visible = false; puzzle_closed.emit(GameState.clue_seat10_scar))

	_frame_slider.value_changed.connect(func(v: float):
		var f := int(v)
		view.frame_idx = f
		if abs(f - 41) <= 2:
			if not _playback_locked_once:
				_playback_locked_once = true
				WxMiniGameBridge.vibrate_short("medium")
				AudioManager.play_sfx("clue")
			_msg_lbl.text = "★ 第 %d 帧 · 虎口旧伤完全重叠！\n第十席坐着的，是镜中保留旧记忆的原主陆沉。" % f
			_msg_lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.42))
			btn_close.text = "★ 锁定铁证并继续"
			GameState.clue_seat10_scar = true
			GameState.save_meta()
		elif abs(f - 41) <= 7:
			_msg_lbl.text = "第 %d 帧 · 非常接近了，再微调一点！" % f
			_msg_lbl.add_theme_color_override("font_color", Color(0.94, 0.86, 0.62))
		else:
			_msg_lbl.text = "第 %d 帧 · 影子错位较大，左右拖动寻找重合点" % f
			_msg_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82))
	)
	_frame_slider.value_changed.emit(12.0)
	_content_box.add_child(btn_close)

func _clear_box() -> void:
	for c in _content_box.get_children():
		c.queue_free()
