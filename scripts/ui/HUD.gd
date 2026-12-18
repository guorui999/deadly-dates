class_name HUD
extends Control

signal phone_button_pressed
signal map_button_pressed

var _lbl_meta: Label
var _lbl_obj: Label
var _lbl_sub: Label
var _lbl_deja: Label
var _lbl_timer: Label
var _bar_stamina: ProgressBar

# 女主态度/好感微反馈浮条（右上角手机图标下方）
var _rel_card: PanelContainer
var _rel_portrait: TextureRect
var _rel_title: Label
var _rel_desc: Label
var _rel_timer: float = 0.0

# 现代可点击/可触屏交互选项浮条（彻底解决手机无法按 E/Q、电脑也可直接鼠标点选！）
var _interact_bar: HBoxContainer
var _btn_primary: Button
var _btn_secondary: Button
var _current_interactable: Interactable = null

# 手机/触屏端自动启用的极简半透明虚拟按键层（电脑端自动隐藏）
var _touch_root: Control
var _touch_enabled: bool = false
var _touch_allowed: bool = true
var _held_actions: Dictionary = {}

var _sub_timer: float = 0.0
var _deja_timer: float = 0.0

# 精致极简手机图标绘制节点（替代单调文字按钮）
class PhoneIconButton extends Button:
	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		# 极简智能手机轮廓
		var r := Rect2(cx - 8.5, cy - 13.0, 17.0, 26.0)
		draw_rect(r, Color(0.94, 0.96, 1.0, 0.90), false, 1.6)
		draw_rect(Rect2(cx - 3.5, cy - 10.5, 7.0, 2.0), Color(0.94, 0.96, 1.0, 0.72))
		draw_line(Vector2(cx - 3.5, cy + 10.0), Vector2(cx + 3.5, cy + 10.0), Color(0.94, 0.96, 1.0, 0.72), 1.4)
		# 右上角微亮红点提示（未读微信感）
		draw_circle(Vector2(cx + 9.0, cy - 11.0), 3.6, Color(0.96, 0.28, 0.32, 0.95))

# 精致极简城市折叠地图图标按钮
class MapIconButton extends Button:
	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		var col := Color(0.94, 0.88, 0.72, 0.92)
		var pts := PackedVector2Array([
			Vector2(cx - 12.0, cy - 8.0), Vector2(cx - 4.0, cy - 11.0),
			Vector2(cx + 4.0, cy - 7.0), Vector2(cx + 12.0, cy - 10.0),
			Vector2(cx + 12.0, cy + 8.0), Vector2(cx + 4.0, cy + 11.0),
			Vector2(cx - 4.0, cy + 7.0), Vector2(cx - 12.0, cy + 10.0)
		])
		draw_polyline(pts + PackedVector2Array([pts[0]]), col, 1.5, true)
		draw_line(Vector2(cx - 4.0, cy - 11.0), Vector2(cx - 4.0, cy + 7.0), Color(0.94, 0.88, 0.72, 0.55), 1.2)
		draw_line(Vector2(cx + 4.0, cy - 7.0), Vector2(cx + 4.0, cy + 11.0), Color(0.94, 0.88, 0.72, 0.55), 1.2)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = GameState.ui_theme
	_touch_enabled = _detect_mobile_or_touch()
	_build_ui()
	_build_touch_controls()
	_refresh_touch_visibility()
	GameState.state_changed.connect(_refresh_meta)
	_refresh_meta()

func _detect_mobile_or_touch() -> bool:
	return DisplayServer.is_touchscreen_available() \
		or OS.has_feature("mobile") \
		or OS.has_feature("android") \
		or OS.has_feature("ios") \
		or OS.has_feature("web_android") \
		or OS.has_feature("web_ios")

func _build_ui() -> void:
	# 左上角：现代半透明毛玻璃浮签（香槟金左侧竖线 + 日期地点 + 一行目标）
	var meta_card := PanelContainer.new()
	meta_card.position = Vector2(20, 14)
	meta_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mc_sb := StyleBoxFlat.new()
	mc_sb.bg_color = Color(0.05, 0.06, 0.09, 0.68)
	mc_sb.border_color = Color(0.88, 0.76, 0.50, 0.85)
	mc_sb.border_width_left = 3
	mc_sb.border_width_top = 0
	mc_sb.border_width_right = 0
	mc_sb.border_width_bottom = 0
	mc_sb.corner_radius_top_right = 10
	mc_sb.corner_radius_bottom_right = 10
	mc_sb.content_margin_left = 14
	mc_sb.content_margin_right = 18
	mc_sb.content_margin_top = 8
	mc_sb.content_margin_bottom = 8
	meta_card.add_theme_stylebox_override("panel", mc_sb)
	add_child(meta_card)

	var tl := VBoxContainer.new()
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_theme_constant_override("separation", 3)
	meta_card.add_child(tl)

	_lbl_meta = Label.new()
	_lbl_meta.add_theme_font_size_override("font_size", 16)
	_lbl_meta.add_theme_color_override("font_color", Color(0.96, 0.87, 0.66))
	tl.add_child(_lbl_meta)

	_lbl_obj = Label.new()
	_lbl_obj.add_theme_font_size_override("font_size", 13)
	_lbl_obj.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94, 0.92))
	tl.add_child(_lbl_obj)

	_bar_stamina = ProgressBar.new()
	_bar_stamina.max_value = 100.0
	_bar_stamina.value = 100.0
	_bar_stamina.show_percentage = false
	_bar_stamina.custom_minimum_size = Vector2(150, 4)
	_bar_stamina.visible = false
	tl.add_child(_bar_stamina)

	# 右上角：精致毛玻璃圆形智能手机图标按钮 + 城市地图图标按钮
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.07, 0.09, 0.13, 0.78)
	p_sb.border_color = Color(0.82, 0.86, 0.94, 0.35)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(24)
	p_sb.shadow_color = Color(0, 0, 0, 0.35)
	p_sb.shadow_size = 8
	var p_sb_h := p_sb.duplicate() as StyleBoxFlat
	p_sb_h.bg_color = Color(0.14, 0.18, 0.26, 0.92)
	p_sb_h.border_color = Color(0.95, 0.85, 0.58, 0.85)

	var btn_map := MapIconButton.new()
	btn_map.focus_mode = Control.FOCUS_NONE
	btn_map.tooltip_text = "城市场景地图 [M]"
	btn_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_map.offset_left = -124
	btn_map.offset_right = -76
	btn_map.offset_top = 16
	btn_map.offset_bottom = 64
	btn_map.add_theme_stylebox_override("normal", p_sb)
	btn_map.add_theme_stylebox_override("hover", p_sb_h)
	btn_map.add_theme_stylebox_override("pressed", p_sb_h)
	btn_map.pressed.connect(func(): map_button_pressed.emit())
	add_child(btn_map)

	var btn_phone := PhoneIconButton.new()
	btn_phone.focus_mode = Control.FOCUS_NONE
	btn_phone.tooltip_text = "手机与图鉴 [Tab]"
	btn_phone.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_phone.offset_left = -66
	btn_phone.offset_right = -18
	btn_phone.offset_top = 16
	btn_phone.offset_bottom = 64
	btn_phone.add_theme_stylebox_override("normal", p_sb)
	btn_phone.add_theme_stylebox_override("hover", p_sb_h)
	btn_phone.add_theme_stylebox_override("pressed", p_sb_h)
	btn_phone.pressed.connect(func(): phone_button_pressed.emit())
	add_child(btn_phone)

	# 右上角手机图标下方：女主态度/和解微反馈浮条
	_rel_card = PanelContainer.new()
	_rel_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rel_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_rel_card.offset_left = -286
	_rel_card.offset_right = -18
	_rel_card.offset_top = 74
	_rel_card.offset_bottom = 132
	_rel_card.visible = false
	var rc_sb := StyleBoxFlat.new()
	rc_sb.bg_color = Color(0.06, 0.075, 0.11, 0.90)
	rc_sb.border_color = Color(0.45, 0.90, 0.65, 0.78)
	rc_sb.border_width_left = 3
	rc_sb.set_corner_radius_all(12)
	rc_sb.content_margin_left = 10
	rc_sb.content_margin_right = 14
	rc_sb.content_margin_top = 7
	rc_sb.content_margin_bottom = 7
	rc_sb.shadow_color = Color(0, 0, 0, 0.45)
	rc_sb.shadow_size = 12
	_rel_card.add_theme_stylebox_override("panel", rc_sb)
	add_child(_rel_card)

	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 10)
	rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rel_card.add_child(rh)

	_rel_portrait = TextureRect.new()
	_rel_portrait.custom_minimum_size = Vector2(38, 38)
	_rel_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rel_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rh.add_child(_rel_portrait)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 2)
	rh.add_child(rv)

	_rel_title = Label.new()
	_rel_title.add_theme_font_size_override("font_size", 13)
	_rel_title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	rv.add_child(_rel_title)

	_rel_desc = Label.new()
	_rel_desc.add_theme_font_size_override("font_size", 12)
	_rel_desc.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94))
	rv.add_child(_rel_desc)

	# 顶部中央：限时倒计时（统一香槟金，不再用红字提示危险）
	_lbl_timer = Label.new()
	_lbl_timer.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_lbl_timer.offset_top = 18
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.add_theme_font_size_override("font_size", 19)
	_lbl_timer.add_theme_color_override("font_color", Color(0.94, 0.84, 0.58))
	_lbl_timer.visible = false
	add_child(_lbl_timer)

	# 既视感闪回提示
	_lbl_deja = Label.new()
	_lbl_deja.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_lbl_deja.offset_top = 54
	_lbl_deja.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_deja.add_theme_font_size_override("font_size", 14)
	_lbl_deja.add_theme_color_override("font_color", Color(0.96, 0.72, 0.48))
	_lbl_deja.visible = false
	add_child(_lbl_deja)

	# 底部中央：直接可点击 / 可触屏的现代交互选项胶囊条（手机点按 & 电脑键鼠双支持！）
	_interact_bar = HBoxContainer.new()
	_interact_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_bar.offset_left = -300
	_interact_bar.offset_right = 300
	_interact_bar.offset_top = -142
	_interact_bar.offset_bottom = -96
	_interact_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_interact_bar.add_theme_constant_override("separation", 14)
	_interact_bar.visible = false
	add_child(_interact_bar)

	_btn_primary = _make_choice_pill(Color(0.90, 0.78, 0.52), Color(0.11, 0.12, 0.15, 0.90))
	_btn_primary.pressed.connect(func():
		if _current_interactable != null and is_instance_valid(_current_interactable):
			var target := _current_interactable
			set_focused_interactable(null)
			target.fire(false)
	)
	_interact_bar.add_child(_btn_primary)

	_btn_secondary = _make_choice_pill(Color(0.90, 0.78, 0.52), Color(0.11, 0.12, 0.15, 0.90))
	_btn_secondary.pressed.connect(func():
		if _current_interactable != null and is_instance_valid(_current_interactable):
			var target := _current_interactable
			set_focused_interactable(null)
			target.fire(true)
	)
	_interact_bar.add_child(_btn_secondary)

	# 底部电影字幕
	_lbl_sub = Label.new()
	_lbl_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_sub.offset_top = -78
	_lbl_sub.offset_bottom = -18
	_lbl_sub.offset_left = 180
	_lbl_sub.offset_right = -180
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_sub.add_theme_font_size_override("font_size", 17)
	_lbl_sub.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	add_child(_lbl_sub)

func _make_choice_pill(border_col: Color, bg_col: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(148, 42)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(border_col.r, border_col.g, border_col.b, 0.80)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(21)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 10
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_col.lightened(0.14)
	sb_h.border_color = border_col
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b

func set_focused_interactable(it: Interactable) -> void:
	_current_interactable = it
	if it == null or not is_instance_valid(it) or not it.enabled or not _touch_allowed:
		_interact_bar.visible = false
		return
	var prefix_p: String = "" if _touch_enabled else "[E] "
	var prefix_s: String = "" if _touch_enabled else "[Q] "

	var neutral_border := Color(0.90, 0.78, 0.52, 0.80)
	var neutral_bg := Color(0.11, 0.12, 0.15, 0.90)

	_btn_primary.text = prefix_p + it.prompt_primary
	_btn_primary.visible = true
	var sb_p := _btn_primary.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	sb_p.border_color = neutral_border
	sb_p.bg_color = neutral_bg
	_btn_primary.add_theme_stylebox_override("normal", sb_p)

	if it.prompt_secondary != "":
		_btn_secondary.text = prefix_s + it.prompt_secondary
		_btn_secondary.visible = true
		var sb := _btn_secondary.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		sb.border_color = neutral_border
		sb.bg_color = neutral_bg
		_btn_secondary.add_theme_stylebox_override("normal", sb)
	else:
		_btn_secondary.visible = false

	_interact_bar.visible = true

func show_relation_feedback(heroine_name: String, delta_text: String, positive: bool = true) -> void:
	if _rel_card == null:
		return
	_rel_title.text = "%s · %s" % [heroine_name, "戒心消融 ▲" if positive else "执念加深 ▼"]
	_rel_desc.text = delta_text
	var col := Color(0.45, 0.92, 0.65) if positive else Color(0.96, 0.36, 0.38)
	_rel_title.add_theme_color_override("font_color", col)
	var sb := _rel_card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.border_color = Color(col.r, col.g, col.b, 0.85)
	_rel_card.add_theme_stylebox_override("panel", sb)
	var ptex := GameAssets.get_portrait_by_speaker(heroine_name)
	_rel_portrait.texture = ptex
	_rel_portrait.visible = (ptex != null)
	_rel_card.visible = true
	_rel_card.modulate.a = 1.0
	_rel_timer = 3.4
	AudioManager.play_sfx("relation_up" if positive else "relation_down")

# ----------------------------------------------------------------------------
# 手机/平板端极简磨砂虚拟按键（仅触屏设备自动显示）
# ----------------------------------------------------------------------------
func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)

	var dpad := HBoxContainer.new()
	dpad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.offset_left = 24
	dpad.offset_top = -92
	dpad.offset_right = 196
	dpad.offset_bottom = -20
	dpad.add_theme_constant_override("separation", 16)
	_touch_root.add_child(dpad)
	dpad.add_child(_make_action_btn("◀", "move_left", Vector2(72, 64), Color(0.08, 0.10, 0.15, 0.62), true))
	dpad.add_child(_make_action_btn("▶", "move_right", Vector2(72, 64), Color(0.08, 0.10, 0.15, 0.62), true))

	var right_h := HBoxContainer.new()
	right_h.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_h.offset_left = -246
	right_h.offset_right = -20
	right_h.offset_top = -84
	right_h.offset_bottom = -20
	right_h.alignment = BoxContainer.ALIGNMENT_END
	right_h.add_theme_constant_override("separation", 12)
	_touch_root.add_child(right_h)
	right_h.add_child(_make_action_btn("手电", "flashlight", Vector2(64, 56), Color(0.10, 0.13, 0.20, 0.64), false))
	right_h.add_child(_make_action_btn("冲刺", "sprint", Vector2(64, 56), Color(0.16, 0.20, 0.30, 0.68), true))
	right_h.add_child(_make_action_btn("屏息", "hold_breath", Vector2(68, 56), Color(0.18, 0.14, 0.22, 0.68), true))

func _make_action_btn(label_txt: String, action_name: String, min_sz: Vector2, bg_col: Color, holdable: bool) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))

	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.80, 0.84, 0.92, 0.34)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(28)
	btn.add_theme_stylebox_override("normal", sb)

	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = bg_col.lightened(0.24)
	sb_p.border_color = Color(0.96, 0.86, 0.58, 0.85)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("hover", sb)

	if holdable:
		btn.button_down.connect(func():
			_held_actions[action_name] = true
			Input.action_press(action_name)
		)
		btn.button_up.connect(func():
			_held_actions[action_name] = false
			Input.action_release(action_name)
		)
	else:
		btn.button_down.connect(func(): Input.action_press(action_name))
		btn.button_up.connect(func(): Input.action_release(action_name))
	return btn

func set_touch_controls_allowed(allow: bool) -> void:
	if _touch_allowed == allow:
		return
	_touch_allowed = allow
	if not allow:
		_interact_bar.visible = false
		for act: String in _held_actions.keys():
			if bool(_held_actions[act]):
				Input.action_release(act)
				_held_actions[act] = false
	_refresh_touch_visibility()

func _refresh_touch_visibility() -> void:
	if _touch_root:
		_touch_root.visible = _touch_enabled and _touch_allowed

func _refresh_meta() -> void:
	_lbl_meta.text = "DAY %d · %s  |  %s" % [GameState.current_day, GameState.current_time_label, GameState.current_location_name]
	_lbl_obj.text = GameState.current_objective

func set_stamina(v: float) -> void:
	_bar_stamina.value = v
	_bar_stamina.visible = v < 99.0

func show_subtitle(text: String, duration: float = 4.2, col: Color = Color(0.96, 0.94, 0.88)) -> void:
	_lbl_sub.text = text
	_lbl_sub.add_theme_color_override("font_color", col)
	_sub_timer = duration

func show_deja_vu(death_id: int) -> void:
	var txt: String = GameState.get_deja_vu_hint(death_id)
	if txt != "":
		_lbl_deja.text = txt
		_lbl_deja.visible = true
		_deja_timer = 5.0

func set_countdown(text: String) -> void:
	if text == "":
		_lbl_timer.visible = false
	else:
		_lbl_timer.text = text
		_lbl_timer.visible = true

func _process(delta: float) -> void:
	if _sub_timer > 0.0:
		_sub_timer -= delta
		if _sub_timer <= 0.0:
			_lbl_sub.text = ""
	if _deja_timer > 0.0:
		_deja_timer -= delta
		if _deja_timer <= 0.0:
			_lbl_deja.visible = false
	if _rel_timer > 0.0:
		_rel_timer -= delta
		if _rel_timer < 0.6:
			_rel_card.modulate.a = maxf(0.0, _rel_timer / 0.6)
		if _rel_timer <= 0.0:
			_rel_card.visible = false
