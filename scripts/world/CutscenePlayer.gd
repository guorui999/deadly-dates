class_name CutscenePlayer
extends Control

signal mood_changed(mood: String)

# 动态差分表情叠层（在角色半身立绘上实时叠加刘海阴影遮眼、微红脸颊、泪光、病娇失焦瞳孔高光）
class ExpressionOverlay extends Control:
	var mood: String = "gentle"
	var phase: float = 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		match mood:
			"gentle":
				draw_circle(Vector2(w * 0.34, h * 0.44), w * 0.11, Color(0.98, 0.48, 0.56, 0.14))
				draw_circle(Vector2(w * 0.66, h * 0.44), w * 0.11, Color(0.98, 0.48, 0.56, 0.14))
			"cold":
				draw_rect(Rect2(0, 0, w, h * 0.43), Color(0.02, 0.03, 0.06, 0.46))
				draw_rect(Rect2(0, h * 0.43, w, h * 0.08), Color(0.02, 0.03, 0.06, 0.22))
			"broken":
				draw_rect(Rect2(0, 0, w, h * 0.36), Color(0.03, 0.05, 0.12, 0.30))
				var tear_y := h * 0.40 + sin(phase * 1.4) * 3.0
				draw_line(Vector2(w * 0.37, tear_y), Vector2(w * 0.37, tear_y + 11.0), Color(0.76, 0.90, 1.0, 0.65), 1.8, true)
				draw_line(Vector2(w * 0.63, tear_y + 2.0), Vector2(w * 0.63, tear_y + 13.0), Color(0.76, 0.90, 1.0, 0.60), 1.8, true)
			"yandere":
				draw_rect(Rect2(0, 0, w, h * 0.46), Color(0.03, 0.01, 0.02, 0.64))
				draw_rect(Rect2(0, h * 0.46, w, h * 0.09), Color(0.03, 0.01, 0.02, 0.28))
				var glow_a := 0.68 + 0.28 * sin(phase * 3.2)
				draw_circle(Vector2(w * 0.38, h * 0.36), 4.2, Color(0.96, 0.24, 0.28, glow_a * 0.38))
				draw_circle(Vector2(w * 0.62, h * 0.36), 4.2, Color(0.96, 0.24, 0.28, glow_a * 0.38))
				draw_circle(Vector2(w * 0.38, h * 0.36), 1.9, Color(1.0, 0.84, 0.72, glow_a))
				draw_circle(Vector2(w * 0.62, h * 0.36), 1.9, Color(1.0, 0.84, 0.72, glow_a))

# 现代电影感实时过场演出系统（半身情绪特写立绘 + 表情差分 + 突袭静音 + 节奏打字机 + 一键秒跳过）
var is_playing: bool = false
var is_skipped: bool = false
var _expr_overlay: ExpressionOverlay

var _title_card: ColorRect
var _tc_main: Label
var _tc_sub: Label
var _mood_vignette: ColorRect
var _stage_bust_panel: PanelContainer
var _stage_bust_tex: TextureRect
var _stage_mood_tag: Label
var _caption_box: PanelContainer
var _portrait_frame: PanelContainer
var _portrait_tex: TextureRect
var _lbl_speaker: Label
var _lbl_text: Label
var _lbl_next: Label
var _advance_pressed: bool = false
var _pulse: float = 0.0
var _active_mood: String = "gentle"
var _bust_base_pos: Vector2 = Vector2(20, 944)
var _typewriter_done: bool = true

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = GameState.ui_theme
	_build_ui()

func _build_ui() -> void:
	# 情绪暗角柔光层（病娇/寒意台词时微弱压迫感）
	_mood_vignette = ColorRect.new()
	_mood_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mood_vignette.color = Color(0.0, 0.0, 0.0, 0.0)
	_mood_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mood_vignette)

	_title_card = ColorRect.new()
	_title_card.color = Color(0.015, 0.018, 0.024, 0.0)
	_title_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card.visible = false
	add_child(_title_card)

	var tc_v := VBoxContainer.new()
	tc_v.set_anchors_preset(Control.PRESET_CENTER)
	tc_v.offset_left = -330
	tc_v.offset_right = 330
	tc_v.offset_top = -100
	tc_v.offset_bottom = 100
	tc_v.alignment = BoxContainer.ALIGNMENT_CENTER
	tc_v.add_theme_constant_override("separation", 12)
	_title_card.add_child(tc_v)

	_tc_main = Label.new()
	_tc_main.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_tc_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tc_main.add_theme_font_size_override("font_size", 32)
	_tc_main.add_theme_color_override("font_color", Color(0.96, 0.90, 0.80))
	tc_v.add_child(_tc_main)

	_tc_sub = Label.new()
	_tc_sub.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_tc_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tc_sub.add_theme_font_size_override("font_size", 18)
	_tc_sub.add_theme_color_override("font_color", Color(0.86, 0.78, 0.58))
	tc_v.add_child(_tc_sub)

	# 角色情绪特写半身画框（紧凑尺寸轻贴左下角，不遮挡中央实景）
	_stage_bust_panel = PanelContainer.new()
	_stage_bust_panel.position = _bust_base_pos
	_stage_bust_panel.size = Vector2(150, 174)
	_stage_bust_panel.pivot_offset = Vector2(75, 87)
	_stage_bust_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_bust_panel.visible = false
	var bp_sb := StyleBoxFlat.new()
	bp_sb.bg_color = Color(0.05, 0.06, 0.09, 0.92)
	bp_sb.border_color = Color(0.88, 0.76, 0.50, 0.65)
	bp_sb.set_border_width_all(2)
	bp_sb.set_corner_radius_all(12)
	bp_sb.shadow_color = Color(0, 0, 0, 0.62)
	bp_sb.shadow_size = 18
	bp_sb.content_margin_left = 5
	bp_sb.content_margin_right = 5
	bp_sb.content_margin_top = 5
	bp_sb.content_margin_bottom = 5
	_stage_bust_panel.add_theme_stylebox_override("panel", bp_sb)
	add_child(_stage_bust_panel)

	var bust_clip := Control.new()
	bust_clip.clip_contents = true
	bust_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_bust_panel.add_child(bust_clip)

	_stage_bust_tex = TextureRect.new()
	_stage_bust_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_bust_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_bust_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_stage_bust_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust_clip.add_child(_stage_bust_tex)

	_expr_overlay = ExpressionOverlay.new()
	_expr_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_expr_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust_clip.add_child(_expr_overlay)

	_stage_mood_tag = Label.new()
	_stage_mood_tag.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_stage_mood_tag.offset_top = -24
	_stage_mood_tag.offset_bottom = -2
	_stage_mood_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_mood_tag.add_theme_font_size_override("font_size", 15)
	_stage_mood_tag.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72, 0.92))
	_stage_mood_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust_clip.add_child(_stage_mood_tag)

	# 底部现代暗黑毛玻璃对话栏（适配 720x1280 手机大字号阅读）
	_caption_box = PanelContainer.new()
	_caption_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption_box.offset_left = -342
	_caption_box.offset_right = 342
	_caption_box.offset_top = -204
	_caption_box.offset_bottom = -18
	_caption_box.clip_contents = true
	_caption_box.visible = false
	var cb_sb := StyleBoxFlat.new()
	cb_sb.bg_color = Color(0.04, 0.05, 0.08, 0.78)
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

	# 说话人头像框（保留作辅助角标）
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
	_lbl_speaker.add_theme_font_size_override("font_size", 20)
	_lbl_speaker.add_theme_color_override("font_color", Color(0.96, 0.80, 0.50))
	_lbl_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(_lbl_speaker)

	var btn_skip := Button.new()
	btn_skip.text = "跳过 >>"
	btn_skip.flat = true
	btn_skip.focus_mode = Control.FOCUS_NONE
	btn_skip.custom_minimum_size = Vector2(108, 38)
	btn_skip.add_theme_font_size_override("font_size", 17)
	btn_skip.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 0.90))
	btn_skip.add_theme_color_override("font_hover_color", Color(0.98, 0.88, 0.62))
	btn_skip.pressed.connect(_trigger_skip)
	top_h.add_child(btn_skip)

	var text_row := HBoxContainer.new()
	text_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(text_row)

	_lbl_text = Label.new()
	_lbl_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_text.custom_minimum_size = Vector2(10, 0)
	_lbl_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lbl_text.add_theme_font_size_override("font_size", 23)
	_lbl_text.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92))
	text_row.add_child(_lbl_text)

	_lbl_next = Label.new()
	_lbl_next.text = "▼"
	_lbl_next.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_lbl_next.add_theme_font_size_override("font_size", 18)
	_lbl_next.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52, 0.80))
	text_row.add_child(_lbl_next)

func _trigger_skip() -> void:
	is_skipped = true
	_advance_pressed = true
	_typewriter_done = true
	_caption_box.visible = false
	_stage_bust_panel.visible = false
	_title_card.visible = false
	_mood_vignette.color = Color(0, 0, 0, 0)
	mood_changed.emit("gentle")

func _detect_mood(text: String) -> String:
	for k in ["菜刀", "举刀", "电锯", "死", "别动", "看着你", "不是陆沉", "夺舍", "血", "锁", "回收", "裂", "把脸给我", "地下室"]:
		if text.contains(k):
			return "yandere"
	for k in ["哭", "泣", "对不起", "原谅", "遗照", "颤抖", "疼", "爸爸", "父亲", "愧疚", "求"]:
		if text.contains(k):
			return "broken"
	for k in ["冷静", "合同", "条件", "迟到", "记住", "别回头", "真相", "密码", "0414"]:
		if text.contains(k):
			return "cold"
	return "gentle"

func _apply_mood_visuals(mood: String) -> void:
	_active_mood = mood
	mood_changed.emit(mood)
	if _expr_overlay:
		_expr_overlay.mood = mood
		_expr_overlay.queue_redraw()
	var sb := _stage_bust_panel.get_theme_stylebox("panel") as StyleBoxFlat
	match mood:
		"yandere":
			if sb:
				sb.border_color = Color(0.92, 0.30, 0.34, 0.85)
				sb.shadow_color = Color(0.55, 0.05, 0.08, 0.55)
			_stage_bust_tex.modulate = Color(1.0, 0.86, 0.86)
			_stage_mood_tag.text = "压迫感骤升"
			_mood_vignette.color = Color(0.18, 0.02, 0.04, 0.18)
			if DisplayServer.get_name() != "headless":
				AudioManager.duck_bgm(0.55)
				AudioManager.play_sfx("heartbeat")
		"broken":
			if sb:
				sb.border_color = Color(0.56, 0.68, 0.84, 0.72)
				sb.shadow_color = Color(0.02, 0.04, 0.08, 0.60)
			_stage_bust_tex.modulate = Color(0.86, 0.90, 0.98)
			_stage_mood_tag.text = "情绪低落"
			_mood_vignette.color = Color(0.02, 0.04, 0.09, 0.12)
		"cold":
			if sb:
				sb.border_color = Color(0.72, 0.80, 0.92, 0.75)
				sb.shadow_color = Color(0.02, 0.04, 0.08, 0.55)
			_stage_bust_tex.modulate = Color(0.92, 0.95, 1.0)
			_stage_mood_tag.text = "神色凝重"
			_mood_vignette.color = Color(0.01, 0.02, 0.05, 0.10)
		_:
			if sb:
				sb.border_color = Color(0.88, 0.76, 0.50, 0.68)
				sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
			_stage_bust_tex.modulate = Color(1.0, 0.98, 0.95)
			_stage_mood_tag.text = ""
			_mood_vignette.color = Color(0.0, 0.0, 0.0, 0.0)

func _process(delta: float) -> void:
	if _caption_box and _caption_box.visible:
		_pulse += delta * 4.5
		_lbl_next.modulate.a = (0.45 + 0.50 * (0.5 + 0.5 * sin(_pulse))) if _typewriter_done else 0.15
	if _stage_bust_panel and _stage_bust_panel.visible:
		if _expr_overlay:
			_expr_overlay.phase = _pulse
			_expr_overlay.queue_redraw()
		match _active_mood:
			"yandere":
				var s: float = 1.03 + 0.025 * sin(_pulse * 1.6)
				_stage_bust_panel.scale = Vector2(s, s)
				_stage_bust_panel.position = _bust_base_pos + Vector2(sin(_pulse * 7.5) * 1.6, cos(_pulse * 6.0) * 1.0)
			"broken":
				_stage_bust_panel.scale = Vector2.ONE
				_stage_bust_panel.position = _bust_base_pos + Vector2(sin(_pulse * 5.0) * 0.8, 2.0 + sin(_pulse * 0.9) * 1.4)
			_:
				_stage_bust_panel.scale = Vector2.ONE
				_stage_bust_panel.position = _bust_base_pos + Vector2(0.0, sin(_pulse * 0.85) * 2.2)

func _input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_trigger_skip()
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
	_typewriter_done = true
	visible = true
	_caption_box.visible = false
	_stage_bust_panel.visible = false
	_mood_vignette.color = Color(0, 0, 0, 0)
	if film_mat:
		var tw := create_tween()
		tw.tween_method(func(v: float): film_mat.set_shader_parameter("letterbox", v), 0.0, 0.085, 0.35)

func end_cutscene(film_mat: ShaderMaterial) -> void:
	is_playing = false
	_caption_box.visible = false
	_stage_bust_panel.visible = false
	_title_card.visible = false
	_mood_vignette.color = Color(0, 0, 0, 0)
	mood_changed.emit("gentle")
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
		_stage_bust_tex.texture = ptex
		_stage_bust_panel.visible = true
		_apply_mood_visuals(_detect_mood(text))
	else:
		_portrait_frame.visible = false
		_stage_bust_panel.visible = false
		_apply_mood_visuals("gentle")
	_caption_box.visible = true

	# 节奏打字机演出（无头测试模式直接瞬显）
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var total_chars: int = text.length()
	if is_headless or total_chars <= 2:
		_lbl_text.visible_characters = -1
		_typewriter_done = true
		await wait_beat(duration)
		return

	_lbl_text.visible_characters = 0
	_typewriter_done = false
	_advance_pressed = false
	var shown: float = 0.0
	var chars_per_sec: float = 28.0
	while int(shown) < total_chars and not is_skipped:
		if _advance_pressed:
			_advance_pressed = false
			break
		var dt := get_process_delta_time()
		var idx: int = mini(int(shown), total_chars - 1)
		var ch: String = text.substr(idx, 1)
		var speed_mul: float = 0.25 if ch in ["…", "—", "。", "？", "！"] else 1.0
		shown += dt * chars_per_sec * speed_mul
		_lbl_text.visible_characters = mini(total_chars, int(shown))
		await get_tree().process_frame

	_lbl_text.visible_characters = -1
	_typewriter_done = true
	if is_skipped:
		return
	var remain: float = maxf(1.2, duration - float(total_chars) / chars_per_sec * 0.5)
	await wait_beat(remain)

func hide_caption() -> void:
	_caption_box.visible = false
	_stage_bust_panel.visible = false
	_mood_vignette.color = Color(0, 0, 0, 0)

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
