class_name CutscenePlayer
extends Control

# 现代电影感实时过场字幕系统（《烟火》《返校》风格）
# 带说话角色高清头像、紧凑暗黑毛玻璃条、无多余空白、点击/触屏/按键均可推进
var is_playing: bool = false
var is_skipped: bool = false

var _title_card: ColorRect
var _tc_main: Label
var _tc_sub: Label
var _caption_box: PanelContainer
var _portrait_frame: PanelContainer
var _portrait_tex: TextureRect
var _lbl_speaker: Label
var _lbl_text: Label
var _lbl_next: Label
var _advance_pressed: bool = false
var _pulse: float = 0.0

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = GameState.ui_theme
	_build_ui()

func _build_ui() -> void:
	_title_card = ColorRect.new()
	_title_card.color = Color(0.015, 0.018, 0.024, 0.0)
	_title_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card.visible = false
	add_child(_title_card)

	var tc_v := VBoxContainer.new()
	tc_v.set_anchors_preset(Control.PRESET_CENTER)
	tc_v.offset_left = -420
	tc_v.offset_right = 420
	tc_v.offset_top = -80
	tc_v.offset_bottom = 80
	tc_v.alignment = BoxContainer.ALIGNMENT_CENTER
	tc_v.add_theme_constant_override("separation", 12)
	_title_card.add_child(tc_v)

	_tc_main = Label.new()
	_tc_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tc_main.add_theme_font_size_override("font_size", 34)
	_tc_main.add_theme_color_override("font_color", Color(0.96, 0.90, 0.80))
	tc_v.add_child(_tc_main)

	_tc_sub = Label.new()
	_tc_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tc_sub.add_theme_font_size_override("font_size", 16)
	_tc_sub.add_theme_color_override("font_color", Color(0.84, 0.34, 0.36))
	tc_v.add_child(_tc_sub)

	# 底部紧凑现代暗黑毛玻璃对话栏（带角色高清头像，告别黑框大空白）
	_caption_box = PanelContainer.new()
	_caption_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption_box.offset_left = -430
	_caption_box.offset_right = 430
	_caption_box.offset_top = -126
	_caption_box.offset_bottom = -18
	_caption_box.visible = false
	var cb_sb := StyleBoxFlat.new()
	cb_sb.bg_color = Color(0.05, 0.06, 0.09, 0.88)
	cb_sb.border_color = Color(0.86, 0.74, 0.48, 0.55)
	cb_sb.border_width_top = 2
	cb_sb.border_width_left = 1
	cb_sb.border_width_right = 1
	cb_sb.border_width_bottom = 1
	cb_sb.set_corner_radius_all(14)
	cb_sb.shadow_color = Color(0, 0, 0, 0.55)
	cb_sb.shadow_size = 18
	cb_sb.content_margin_left = 16
	cb_sb.content_margin_right = 18
	cb_sb.content_margin_top = 12
	cb_sb.content_margin_bottom = 12
	_caption_box.add_theme_stylebox_override("panel", cb_sb)
	add_child(_caption_box)

	var main_h := HBoxContainer.new()
	main_h.add_theme_constant_override("separation", 14)
	_caption_box.add_child(main_h)

	# 说话人高清头像框
	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(78, 78)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pf_sb := StyleBoxFlat.new()
	pf_sb.bg_color = Color(0.10, 0.12, 0.17)
	pf_sb.border_color = Color(0.88, 0.76, 0.50, 0.65)
	pf_sb.set_border_width_all(1)
	pf_sb.set_corner_radius_all(10)
	_portrait_frame.add_theme_stylebox_override("panel", pf_sb)
	main_h.add_child(_portrait_frame)

	_portrait_tex = TextureRect.new()
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_tex.custom_minimum_size = Vector2(74, 74)
	_portrait_frame.add_child(_portrait_tex)

	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_theme_constant_override("separation", 6)
	main_h.add_child(cv)

	var top_h := HBoxContainer.new()
	cv.add_child(top_h)

	_lbl_speaker = Label.new()
	_lbl_speaker.add_theme_font_size_override("font_size", 15)
	_lbl_speaker.add_theme_color_override("font_color", Color(0.96, 0.80, 0.50))
	_lbl_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(_lbl_speaker)

	var btn_skip := Button.new()
	btn_skip.text = "跳过 >>"
	btn_skip.flat = true
	btn_skip.focus_mode = Control.FOCUS_NONE
	btn_skip.add_theme_font_size_override("font_size", 12)
	btn_skip.add_theme_color_override("font_color", Color(0.68, 0.72, 0.78, 0.82))
	btn_skip.add_theme_color_override("font_hover_color", Color(0.98, 0.88, 0.62))
	btn_skip.pressed.connect(func():
		is_skipped = true
		_advance_pressed = true
		_caption_box.visible = false
		_title_card.visible = false
	)
	top_h.add_child(btn_skip)

	var text_row := HBoxContainer.new()
	text_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(text_row)

	_lbl_text = Label.new()
	_lbl_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_text.add_theme_font_size_override("font_size", 17)
	_lbl_text.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90))
	text_row.add_child(_lbl_text)

	_lbl_next = Label.new()
	_lbl_next.text = "▼"
	_lbl_next.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_lbl_next.add_theme_font_size_override("font_size", 14)
	_lbl_next.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52, 0.80))
	text_row.add_child(_lbl_next)

func _process(delta: float) -> void:
	if _caption_box and _caption_box.visible:
		_pulse += delta * 4.5
		_lbl_next.modulate.a = 0.45 + 0.50 * (0.5 + 0.5 * sin(_pulse))

func _input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			is_skipped = true
			_advance_pressed = true
			_caption_box.visible = false
			_title_card.visible = false
		elif event.keycode == KEY_SPACE or event.keycode == KEY_E or event.keycode == KEY_ENTER:
			_advance_pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance_pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		_advance_pressed = true

func begin_cutscene(film_mat: ShaderMaterial) -> void:
	is_playing = true
	is_skipped = false
	_advance_pressed = false
	visible = true
	_caption_box.visible = false
	if film_mat:
		var tw := create_tween()
		tw.tween_method(func(v: float): film_mat.set_shader_parameter("letterbox", v), 0.0, 0.085, 0.35)

func end_cutscene(film_mat: ShaderMaterial) -> void:
	is_playing = false
	_caption_box.visible = false
	_title_card.visible = false
	if film_mat:
		var tw := create_tween()
		tw.tween_method(func(v: float): film_mat.set_shader_parameter("letterbox", v), 0.085, 0.0, 0.35)
		await tw.finished
	visible = false

func show_title_card(main_text: String, sub_text: String, duration: float = 2.6) -> void:
	if is_skipped:
		return
	_tc_main.text = main_text
	_tc_sub.text = sub_text
	_title_card.color.a = 0.0
	_title_card.visible = true
	var tw := create_tween()
	tw.tween_property(_title_card, "color:a", 0.96, 0.4)
	await tw.finished
	await wait_beat(duration)
	if is_skipped:
		_title_card.visible = false
		return
	var tw2 := create_tween()
	tw2.tween_property(_title_card, "color:a", 0.0, 0.45)
	await tw2.finished
	_title_card.visible = false

func caption(speaker: String, text: String, duration: float = 3.8, col: Color = Color(0.95, 0.94, 0.90)) -> void:
	if is_skipped:
		return
	var clean_sp: String = speaker.strip_edges()
	_lbl_speaker.text = clean_sp if clean_sp != "" else "旁白"
	_lbl_text.text = text
	_lbl_text.add_theme_color_override("font_color", col)
	var ptex: Texture2D = GameAssets.get_portrait_by_speaker(clean_sp) if clean_sp != "" else null
	if ptex:
		_portrait_tex.texture = ptex
		_portrait_frame.visible = true
	else:
		_portrait_frame.visible = false
	_caption_box.visible = true
	await wait_beat(duration)

func hide_caption() -> void:
	_caption_box.visible = false

func wait_beat(duration: float) -> void:
	if is_skipped:
		return
	_advance_pressed = false
	var elapsed := 0.0
	while elapsed < duration and not is_skipped:
		if _advance_pressed and elapsed > 0.25:
			break
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	_advance_pressed = false
