class_name HUD
extends Control

signal phone_button_pressed
signal phone_ping_clicked(contact_name: String)
signal map_button_pressed
signal evidence_button_pressed(interact_id: String)
signal stealth_hide_pressed
signal stealth_gadget_pressed
signal virtual_joystick_changed(vec: Vector2)

var _lbl_meta: Label
var _lbl_obj: Label
var _lbl_resources: Label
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

# 实时手机查岗/来信弹窗（右上角可点击直达对应女主微信聊天页）
var _ping_btn: Button
var _ping_sender: Label
var _ping_preview: Label
var _ping_contact: String = ""
var _ping_timer: float = 0.0

# 环境线索特写调查面板
var _inspect_layer: Control
var _inspect_badge: Label
var _inspect_tag: Label
var _inspect_title: Label
var _inspect_body: Label
var _inspect_open: bool = false

# 现代可点击/可触屏交互选项浮条（含动态解锁的 [R] 出示线索破局按钮，双行居中防超宽）
var _interact_bar: VBoxContainer
var _btn_primary: Button
var _btn_secondary: Button
var _btn_evidence: Button
var _current_interactable: Interactable = null
var _stealth_bar: HBoxContainer
var _btn_hide: Button
var _btn_gadget: Button
var _lbl_hidden_badge: Label
var _inv_bar: HBoxContainer
var _hide_peek_overlay: Control
var _scare_layer: Control
var _scare_portrait: TextureRect
var _scare_flash: ColorRect
var _scare_timer: float = 0.0
var _peek_tension: float = 0.0

# 手机/触屏端自动启用的 2.5D 虚拟摇杆与极简半透明按键层（电脑端自动隐藏）
var _touch_root: Control
var _touch_joystick: Control = null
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
	GameState.inventory_changed.connect(_refresh_inventory)
	_refresh_meta()
	_refresh_inventory()

func _detect_mobile_or_touch() -> bool:
	return DisplayServer.is_touchscreen_available() \
		or OS.has_feature("mobile") \
		or OS.has_feature("android") \
		or OS.has_feature("ios") \
		or OS.has_feature("web_android") \
		or OS.has_feature("web_ios")

func _build_ui() -> void:
	# 全屏实景探索模式：无任何上下黑框，所有 HUD 元素半透明轻浮于画面边缘

	# 左上角：现代半透明毛玻璃浮签（香槟金左侧竖线 + 日期地点 + 一行目标，适配720px窄屏）
	var meta_card := PanelContainer.new()
	meta_card.position = Vector2(14, 10)
	meta_card.custom_minimum_size = Vector2(0, 0)
	meta_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mc_sb := StyleBoxFlat.new()
	mc_sb.bg_color = Color(0.06, 0.07, 0.11, 0.80)
	mc_sb.border_color = Color(0.88, 0.76, 0.50, 0.85)
	mc_sb.border_width_left = 3
	mc_sb.border_width_top = 0
	mc_sb.border_width_right = 0
	mc_sb.border_width_bottom = 0
	mc_sb.corner_radius_top_right = 10
	mc_sb.corner_radius_bottom_right = 10
	mc_sb.content_margin_left = 12
	mc_sb.content_margin_right = 14
	mc_sb.content_margin_top = 6
	mc_sb.content_margin_bottom = 6
	meta_card.add_theme_stylebox_override("panel", mc_sb)
	add_child(meta_card)

	var tl := VBoxContainer.new()
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_theme_constant_override("separation", 2)
	meta_card.add_child(tl)

	_lbl_meta = Label.new()
	_lbl_meta.custom_minimum_size = Vector2(430, 0)
	_lbl_meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_meta.add_theme_font_size_override("font_size", 18)
	_lbl_meta.add_theme_color_override("font_color", Color(0.96, 0.87, 0.66))
	tl.add_child(_lbl_meta)

	_lbl_obj = Label.new()
	_lbl_obj.custom_minimum_size = Vector2(430, 0)
	_lbl_obj.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_obj.add_theme_font_size_override("font_size", 15)
	_lbl_obj.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94, 0.94))
	tl.add_child(_lbl_obj)

	_lbl_resources = Label.new()
	_lbl_resources.custom_minimum_size = Vector2(430, 0)
	_lbl_resources.add_theme_font_size_override("font_size", 13)
	_lbl_resources.add_theme_color_override("font_color", Color(0.76, 0.90, 0.80, 0.92))
	tl.add_child(_lbl_resources)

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

	var btn_audio := Button.new()
	btn_audio.text = "♪"
	btn_audio.add_theme_font_size_override("font_size", 20)
	btn_audio.add_theme_color_override("font_color", Color(0.94, 0.88, 0.72, 0.94))
	btn_audio.focus_mode = Control.FOCUS_NONE
	btn_audio.tooltip_text = "音频与音量设置"
	btn_audio.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_audio.offset_left = -182
	btn_audio.offset_right = -134
	btn_audio.offset_top = 16
	btn_audio.offset_bottom = 64
	btn_audio.add_theme_stylebox_override("normal", p_sb)
	btn_audio.add_theme_stylebox_override("hover", p_sb_h)
	btn_audio.add_theme_stylebox_override("pressed", p_sb_h)
	add_child(btn_audio)

	var audio_panel := PanelContainer.new()
	audio_panel.visible = false
	audio_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	audio_panel.offset_left = -286
	audio_panel.offset_right = -18
	audio_panel.offset_top = 74
	audio_panel.offset_bottom = 228
	var ap_sb := StyleBoxFlat.new()
	ap_sb.bg_color = Color(0.06, 0.075, 0.11, 0.94)
	ap_sb.border_color = Color(0.88, 0.76, 0.50, 0.80)
	ap_sb.set_border_width_all(1)
	ap_sb.set_corner_radius_all(12)
	ap_sb.content_margin_left = 14
	ap_sb.content_margin_right = 14
	ap_sb.content_margin_top = 10
	ap_sb.content_margin_bottom = 10
	audio_panel.add_theme_stylebox_override("panel", ap_sb)
	add_child(audio_panel)

	var ap_vb := VBoxContainer.new()
	ap_vb.add_theme_constant_override("separation", 8)
	audio_panel.add_child(ap_vb)

	var ap_title := Label.new()
	ap_title.text = "音频设置（自动保存）"
	ap_title.add_theme_font_size_override("font_size", 14)
	ap_title.add_theme_color_override("font_color", Color(0.96, 0.87, 0.66))
	ap_vb.add_child(ap_title)

	var lbl_bgm := Label.new()
	lbl_bgm.text = "背景音乐：%d%%" % int(round(AudioManager.bgm_volume * 100.0))
	lbl_bgm.add_theme_font_size_override("font_size", 12)
	ap_vb.add_child(lbl_bgm)
	var sl_bgm := HSlider.new()
	sl_bgm.min_value = 0.0
	sl_bgm.max_value = 1.0
	sl_bgm.step = 0.05
	sl_bgm.value = AudioManager.bgm_volume
	sl_bgm.value_changed.connect(func(v: float):
		AudioManager.set_bgm_volume(v)
		lbl_bgm.text = "背景音乐：%d%%" % int(round(v * 100.0))
	)
	ap_vb.add_child(sl_bgm)

	var lbl_sfx := Label.new()
	lbl_sfx.text = "游戏音效：%d%%" % int(round(AudioManager.sfx_volume * 100.0))
	lbl_sfx.add_theme_font_size_override("font_size", 12)
	ap_vb.add_child(lbl_sfx)
	var sl_sfx := HSlider.new()
	sl_sfx.min_value = 0.0
	sl_sfx.max_value = 1.0
	sl_sfx.step = 0.05
	sl_sfx.value = AudioManager.sfx_volume
	sl_sfx.value_changed.connect(func(v: float):
		AudioManager.set_sfx_volume(v)
		lbl_sfx.text = "游戏音效：%d%%" % int(round(v * 100.0))
	)
	ap_vb.add_child(sl_sfx)

	var chk_mute := CheckButton.new()
	chk_mute.text = "全局静音"
	chk_mute.button_pressed = AudioManager.muted
	chk_mute.toggled.connect(func(on: bool):
		AudioManager.set_muted(on)
	)
	ap_vb.add_child(chk_mute)

	btn_audio.pressed.connect(func():
		audio_panel.visible = not audio_panel.visible
		AudioManager.play_sfx("interact")
	)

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
	_rel_title.add_theme_font_size_override("font_size", 16)
	_rel_title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	rv.add_child(_rel_title)

	_rel_desc = Label.new()
	_rel_desc.add_theme_font_size_override("font_size", 15)
	_rel_desc.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94))
	rv.add_child(_rel_desc)

	# 顶部中央：限时倒计时
	_lbl_timer = Label.new()
	_lbl_timer.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_lbl_timer.offset_top = 84
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.add_theme_font_size_override("font_size", 22)
	_lbl_timer.add_theme_color_override("font_color", Color(0.98, 0.86, 0.54))
	_lbl_timer.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.92))
	_lbl_timer.add_theme_constant_override("outline_size", 4)
	_lbl_timer.visible = false
	add_child(_lbl_timer)

	# 既视感闪回提示（已瘦身隐藏，避免与顶栏倒计时/隐蔽状态重叠）
	_lbl_deja = Label.new()
	_lbl_deja.visible = false
	add_child(_lbl_deja)

	# 底部悬浮半透明交互胶囊（手机大字号大热区，上移避让触控键与底部字幕）
	_interact_bar = VBoxContainer.new()
	_interact_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_bar.offset_left = -336
	_interact_bar.offset_right = 336
	_interact_bar.offset_top = -384
	_interact_bar.offset_bottom = -198
	_interact_bar.alignment = BoxContainer.ALIGNMENT_END
	_interact_bar.add_theme_constant_override("separation", 8)
	_interact_bar.visible = false
	add_child(_interact_bar)

	_btn_evidence = _make_choice_pill(Color(0.54, 0.90, 0.72), Color(0.08, 0.14, 0.14, 0.84))
	_btn_evidence.custom_minimum_size = Vector2(0, 52)
	_btn_evidence.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_evidence.visible = false
	_btn_evidence.pressed.connect(func():
		if _current_interactable != null and is_instance_valid(_current_interactable):
			var target_id: String = _current_interactable.interact_id
			set_focused_interactable(null)
			evidence_button_pressed.emit(target_id)
	)
	_interact_bar.add_child(_btn_evidence)

	_btn_primary = _make_choice_pill(Color(0.90, 0.78, 0.52), Color(0.08, 0.10, 0.14, 0.84))
	_btn_primary.custom_minimum_size = Vector2(0, 52)
	_btn_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_primary.pressed.connect(func():
		if _current_interactable != null and is_instance_valid(_current_interactable):
			var target := _current_interactable
			set_focused_interactable(null)
			target.fire(false)
	)
	_interact_bar.add_child(_btn_primary)

	_btn_secondary = _make_choice_pill(Color(0.90, 0.78, 0.52), Color(0.08, 0.10, 0.14, 0.84))
	_btn_secondary.custom_minimum_size = Vector2(0, 52)
	_btn_secondary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_secondary.pressed.connect(func():
		if _current_interactable != null and is_instance_valid(_current_interactable):
			var target := _current_interactable
			set_focused_interactable(null)
			target.fire(true)
	)
	_interact_bar.add_child(_btn_secondary)

	# 底部悬浮电影字幕（位于虚拟按键上方，避免遮挡，Web中文按字符换行）
	_lbl_sub = Label.new()
	_lbl_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_sub.offset_top = -194
	_lbl_sub.offset_bottom = -114
	_lbl_sub.offset_left = 22
	_lbl_sub.offset_right = -22
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_sub.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_sub.add_theme_font_size_override("font_size", 20)
	_lbl_sub.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	_lbl_sub.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.96))
	_lbl_sub.add_theme_constant_override("outline_size", 6)
	add_child(_lbl_sub)

	# 潜行掩体 / 房间机关悬浮按钮条（大热区，位于选项上方）
	_stealth_bar = HBoxContainer.new()
	_stealth_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_stealth_bar.offset_left = 18
	_stealth_bar.offset_right = -18
	_stealth_bar.offset_top = -444
	_stealth_bar.offset_bottom = -390
	_stealth_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_stealth_bar.add_theme_constant_override("separation", 10)
	_stealth_bar.visible = false
	add_child(_stealth_bar)

	_btn_hide = _make_choice_pill(Color(0.86, 0.78, 0.56), Color(0.06, 0.08, 0.12, 0.86))
	_btn_hide.custom_minimum_size = Vector2(160, 50)
	_btn_hide.visible = false
	_btn_hide.pressed.connect(func(): stealth_hide_pressed.emit())
	_stealth_bar.add_child(_btn_hide)

	_btn_gadget = _make_choice_pill(Color(0.46, 0.88, 0.74), Color(0.06, 0.11, 0.12, 0.86))
	_btn_gadget.custom_minimum_size = Vector2(160, 50)
	_btn_gadget.visible = false
	_btn_gadget.pressed.connect(func(): stealth_gadget_pressed.emit())
	_stealth_bar.add_child(_btn_gadget)

	_lbl_hidden_badge = Label.new()
	_lbl_hidden_badge.text = "● 已隐蔽在暗影中（移动或再次点击走出）"
	_lbl_hidden_badge.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_lbl_hidden_badge.offset_top = 114
	_lbl_hidden_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_hidden_badge.add_theme_font_size_override("font_size", 17)
	_lbl_hidden_badge.add_theme_color_override("font_color", Color(0.56, 0.94, 0.78, 0.95))
	_lbl_hidden_badge.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.92))
	_lbl_hidden_badge.add_theme_constant_override("outline_size", 4)
	_lbl_hidden_badge.visible = false
	add_child(_lbl_hidden_badge)

	# 左上角元信息下方：随身物理道具悬浮栏（无道具时自动隐藏，最多显示当前持有道具）
	_inv_bar = HBoxContainer.new()
	_inv_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inv_bar.position = Vector2(14, 68)
	_inv_bar.custom_minimum_size = Vector2(0, 28)
	_inv_bar.add_theme_constant_override("separation", 6)
	_inv_bar.visible = false
	add_child(_inv_bar)

	# 躲藏窥视狭缝遮罩（仅躲进掩体时浮现，左右门缝暗影+中央窥视窗，增强恐怖压迫感）
	_hide_peek_overlay = HidePeekOverlay.new()
	_hide_peek_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hide_peek_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_peek_overlay.visible = false
	add_child(_hide_peek_overlay)
	move_child(_hide_peek_overlay, 0)

	# 短促惊吓闪影层（追逐发现 / 走廊黑影 / 死亡瞬间 0.30 秒冲击演出）
	_scare_layer = Control.new()
	_scare_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scare_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scare_layer.visible = false
	add_child(_scare_layer)

	_scare_flash = ColorRect.new()
	_scare_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scare_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scare_flash.color = Color(0.55, 0.04, 0.08, 0.42)
	_scare_layer.add_child(_scare_flash)

	_scare_portrait = TextureRect.new()
	_scare_portrait.set_anchors_preset(Control.PRESET_CENTER)
	_scare_portrait.offset_left = -220
	_scare_portrait.offset_right = 220
	_scare_portrait.offset_top = -320
	_scare_portrait.offset_bottom = 320
	_scare_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scare_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scare_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_scare_layer.add_child(_scare_portrait)

	_build_phone_ping_banner()
	_build_inspect_panel()

func _build_phone_ping_banner() -> void:
	_ping_btn = Button.new()
	_ping_btn.focus_mode = Control.FOCUS_NONE
	_ping_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_ping_btn.offset_left = -346
	_ping_btn.offset_right = -18
	_ping_btn.offset_top = 74
	_ping_btn.offset_bottom = 138
	_ping_btn.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.11, 0.92)
	sb.border_color = Color(0.38, 0.86, 0.62, 0.85)
	sb.border_width_left = 3
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.10, 0.14, 0.19, 0.96)
	sb_h.border_color = Color(0.94, 0.84, 0.56, 0.95)
	_ping_btn.add_theme_stylebox_override("normal", sb)
	_ping_btn.add_theme_stylebox_override("hover", sb_h)
	_ping_btn.add_theme_stylebox_override("pressed", sb_h)
	_ping_btn.pressed.connect(func():
		_ping_btn.visible = false
		_ping_timer = 0.0
		if _ping_contact != "":
			phone_ping_clicked.emit(_ping_contact)
		else:
			phone_button_pressed.emit()
	)
	add_child(_ping_btn)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	_ping_btn.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	m.add_child(vb)

	_ping_sender = Label.new()
	_ping_sender.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ping_sender.add_theme_font_size_override("font_size", 15)
	_ping_sender.add_theme_color_override("font_color", Color(0.48, 0.92, 0.68))
	vb.add_child(_ping_sender)

	_ping_preview = Label.new()
	_ping_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ping_preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ping_preview.add_theme_font_size_override("font_size", 16)
	_ping_preview.add_theme_color_override("font_color", Color(0.94, 0.95, 0.97))
	vb.add_child(_ping_preview)

func _build_inspect_panel() -> void:
	_inspect_layer = Control.new()
	_inspect_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_inspect_layer.visible = false
	add_child(_inspect_layer)

	var bg := Button.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.focus_mode = Control.FOCUS_NONE
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.02, 0.025, 0.04, 0.66)
	bg.add_theme_stylebox_override("normal", bg_sb)
	bg.add_theme_stylebox_override("hover", bg_sb)
	bg.add_theme_stylebox_override("pressed", bg_sb)
	bg.pressed.connect(close_inspect_panel)
	_inspect_layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.06, 0.07, 0.10, 0.96)
	csb.border_color = Color(0.90, 0.78, 0.50, 0.88)
	csb.set_border_width_all(1)
	csb.border_width_top = 3
	csb.set_corner_radius_all(16)
	csb.content_margin_left = 24
	csb.content_margin_right = 24
	csb.content_margin_top = 22
	csb.content_margin_bottom = 22
	csb.shadow_color = Color(0, 0, 0, 0.60)
	csb.shadow_size = 18
	card.add_theme_stylebox_override("panel", csb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)

	_inspect_badge = Label.new()
	_inspect_badge.add_theme_font_size_override("font_size", 16)
	_inspect_badge.add_theme_color_override("font_color", Color(0.48, 0.92, 0.68))
	top_row.add_child(_inspect_badge)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)

	_inspect_tag = Label.new()
	_inspect_tag.add_theme_font_size_override("font_size", 16)
	_inspect_tag.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88))
	top_row.add_child(_inspect_tag)

	_inspect_title = Label.new()
	_inspect_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_inspect_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_title.add_theme_font_size_override("font_size", 24)
	_inspect_title.add_theme_color_override("font_color", Color(0.96, 0.87, 0.64))
	vb.add_child(_inspect_title)

	_inspect_body = Label.new()
	_inspect_body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_inspect_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_body.custom_minimum_size = Vector2(580, 0)
	_inspect_body.add_theme_font_size_override("font_size", 19)
	_inspect_body.add_theme_color_override("font_color", Color(0.92, 0.91, 0.88))
	vb.add_child(_inspect_body)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(foot)

	var btn_ok := _make_choice_pill(Color(0.90, 0.78, 0.52), Color(0.12, 0.14, 0.19, 0.94))
	btn_ok.text = "收起线索"
	btn_ok.custom_minimum_size = Vector2(180, 50)
	btn_ok.pressed.connect(close_inspect_panel)
	foot.add_child(btn_ok)

func _make_choice_pill(border_col: Color, bg_col: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	b.custom_minimum_size = Vector2(160, 52)
	b.add_theme_font_size_override("font_size", 19)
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

	var p_deja: bool = it.primary_death_id > 0 and GameState.discovered_deaths.has(str(it.primary_death_id))
	_btn_primary.text = prefix_p + it.prompt_primary + (" · ⚠既视感" if p_deja else "")
	_btn_primary.visible = true
	var sb_p := _btn_primary.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	sb_p.border_color = Color(0.95, 0.28, 0.32, 0.92) if p_deja else neutral_border
	sb_p.bg_color = Color(0.22, 0.07, 0.10, 0.92) if p_deja else neutral_bg
	_btn_primary.add_theme_stylebox_override("normal", sb_p)

	if it.prompt_secondary != "":
		var s_deja: bool = it.secondary_death_id > 0 and GameState.discovered_deaths.has(str(it.secondary_death_id))
		_btn_secondary.text = prefix_s + it.prompt_secondary + (" · ⚠既视感" if s_deja else "")
		_btn_secondary.visible = true
		var sb := _btn_secondary.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		sb.border_color = Color(0.95, 0.28, 0.32, 0.92) if s_deja else neutral_border
		sb.bg_color = Color(0.22, 0.07, 0.10, 0.92) if s_deja else neutral_bg
		_btn_secondary.add_theme_stylebox_override("normal", sb)
	else:
		_btn_secondary.visible = false

	var exp_data = preload("res://scripts/data/ExplorationData.gd")
	var counter: Dictionary = exp_data.get_unlocked_counter(it.interact_id, GameState.discovered_clues)
	if not counter.is_empty():
		var prefix_r: String = "" if _touch_enabled else "[R] "
		_btn_evidence.text = prefix_r + str(counter["prompt"])
		_btn_evidence.visible = true
	else:
		_btn_evidence.visible = false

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
# 手机/平板端 2.5D 360° 磨砂虚拟摇杆 + 快捷动作键（仅触屏设备自动显示）
# ----------------------------------------------------------------------------
class VirtualJoystick25D extends Control:
	signal vector_changed(v: Vector2)
	var _dragging: bool = false
	var _touch_idx: int = -1
	var _knob_offset: Vector2 = Vector2.ZERO
	const MAX_RADIUS: float = 46.0

	func reset_stick() -> void:
		_dragging = false
		_touch_idx = -1
		if _knob_offset != Vector2.ZERO:
			_knob_offset = Vector2.ZERO
			vector_changed.emit(Vector2.ZERO)
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var center: Vector2 = size * 0.5
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed and not _dragging:
				_dragging = true
				_touch_idx = st.index
				_update_knob(st.position - center)
				accept_event()
			elif not st.pressed and st.index == _touch_idx:
				reset_stick()
				accept_event()
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if _dragging and sd.index == _touch_idx:
				_update_knob(sd.position - center)
				accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_dragging = true
					_update_knob(mb.position - center)
				else:
					reset_stick()
				accept_event()
		elif event is InputEventMouseMotion and _dragging:
			var mm := event as InputEventMouseMotion
			_update_knob(mm.position - center)
			accept_event()

	func _update_knob(delta_v: Vector2) -> void:
		if delta_v.length() > MAX_RADIUS:
			delta_v = delta_v.normalized() * MAX_RADIUS
		_knob_offset = delta_v
		var out_v: Vector2 = _knob_offset / MAX_RADIUS
		if out_v.length() < 0.14:
			out_v = Vector2.ZERO
		vector_changed.emit(out_v)
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, 58.0, Color(0.06, 0.08, 0.13, 0.56))
		draw_arc(c, 58.0, 0.0, TAU, 36, Color(0.84, 0.86, 0.94, 0.34), 1.8, true)
		# 2.5D 八向微指示点
		for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			draw_circle(c + Vector2(cos(a), sin(a)) * 44.0, 2.5, Color(0.88, 0.84, 0.72, 0.45))
		var kc: Vector2 = c + _knob_offset
		draw_circle(kc, 24.0, Color(0.92, 0.86, 0.72, 0.82 if _dragging else 0.58))
		draw_arc(kc, 24.0, 0.0, TAU, 24, Color(1.0, 0.96, 0.86, 0.90), 1.6, true)

func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)

	var joy := VirtualJoystick25D.new()
	joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 18
	joy.offset_top = -152
	joy.offset_right = 158
	joy.offset_bottom = -12
	joy.mouse_filter = Control.MOUSE_FILTER_STOP
	joy.vector_changed.connect(func(v: Vector2): virtual_joystick_changed.emit(v))
	_touch_root.add_child(joy)
	_touch_joystick = joy

	var right_h := HBoxContainer.new()
	right_h.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_h.offset_left = -286
	right_h.offset_right = -18
	right_h.offset_top = -94
	right_h.offset_bottom = -18
	right_h.alignment = BoxContainer.ALIGNMENT_END
	right_h.add_theme_constant_override("separation", 10)
	_touch_root.add_child(right_h)
	right_h.add_child(_make_action_btn("手电", "flashlight", Vector2(82, 68), Color(0.10, 0.13, 0.20, 0.68), false))
	right_h.add_child(_make_action_btn("冲刺", "sprint", Vector2(82, 68), Color(0.16, 0.20, 0.30, 0.72), true))
	right_h.add_child(_make_action_btn("屏息", "hold_breath", Vector2(86, 68), Color(0.18, 0.14, 0.22, 0.72), true))

func _make_action_btn(label_txt: String, action_name: String, min_sz: Vector2, bg_col: Color, holdable: bool) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 18)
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
		if _touch_joystick != null and _touch_joystick.has_method("reset_stick"):
			_touch_joystick.call("reset_stick")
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
	if _lbl_resources:
		var bat: int = int(ceil(GameState.torch_battery))
		var san: int = int(ceil(GameState.composure))
		_lbl_resources.text = "手电 %d%%  |  镇定 %d%%  |  行动点 %d/%d  |  破招 %d  ([Space]爆闪)" % [bat, san, GameState.action_points, GameState.max_action_points, GameState.perfect_counters]
		var low: bool = bat <= 25 or san <= 35
		_lbl_resources.add_theme_color_override("font_color", Color(0.98, 0.45, 0.38, 0.96) if low else Color(0.76, 0.90, 0.80, 0.92))

func set_stamina(v: float) -> void:
	_bar_stamina.value = v
	_bar_stamina.visible = v < 99.0

func show_subtitle(text: String, duration: float = 4.2, col: Color = Color(0.96, 0.94, 0.88)) -> void:
	_lbl_sub.text = text
	_lbl_sub.add_theme_color_override("font_color", col)
	_sub_timer = duration

func show_deja_vu(_death_id: int) -> void:
	# 已精简顶部既视感飘字，避免与倒计时/道具栏叠字；既视感线索统一保留在死亡页与轮回残影中
	pass

func set_countdown(text: String) -> void:
	if text == "":
		_lbl_timer.visible = false
	else:
		_lbl_timer.text = text
		_lbl_timer.visible = true

func set_stealth_prompts(hide_txt: String, gadget_txt: String, is_hidden: bool) -> void:
	if _stealth_bar == null:
		return
	var pf_f: String = "" if _touch_enabled else "[F] "
	var pf_g: String = "" if _touch_enabled else "[G] "
	_btn_hide.visible = (hide_txt != "")
	if _btn_hide.visible:
		_btn_hide.text = pf_f + hide_txt
	_btn_gadget.visible = (gadget_txt != "")
	if _btn_gadget.visible:
		_btn_gadget.text = pf_g + gadget_txt
	_stealth_bar.visible = _btn_hide.visible or _btn_gadget.visible
	_lbl_hidden_badge.visible = is_hidden
	if _hide_peek_overlay:
		_hide_peek_overlay.visible = is_hidden

func set_stealth_tension(tension: float) -> void:
	_peek_tension = clampf(tension, 0.0, 1.0)
	if _hide_peek_overlay and _hide_peek_overlay.visible:
		_hide_peek_overlay.set("tension", _peek_tension)
		_hide_peek_overlay.queue_redraw()

func trigger_jumpscare(char_id: String, intensity: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or _scare_layer == null:
		return
	var tex: Texture2D = GameAssets.get_portrait(char_id)
	_scare_portrait.texture = tex
	_scare_portrait.visible = (tex != null)
	_scare_portrait.modulate = Color(1.0, 0.35, 0.38, clampf(0.42 + intensity * 0.48, 0.35, 0.92))
	_scare_flash.color = Color(0.65, 0.04, 0.08, clampf(0.18 + intensity * 0.36, 0.16, 0.56))
	_scare_layer.visible = true
	_scare_layer.modulate.a = 1.0
	_scare_timer = 0.22 + intensity * 0.12

func _refresh_inventory() -> void:
	if _inv_bar == null:
		return
	for c in _inv_bar.get_children():
		c.queue_free()
	var items: Array = GameState.get_inventory_list()
	_inv_bar.visible = not items.is_empty()
	for i in range(mini(items.size(), 3)):
		var it: Dictionary = items[i]
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.10, 0.15, 0.84)
		sb.border_color = Color(0.92, 0.80, 0.50, 0.78)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 8
		sb.content_margin_right = 9
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		chip.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "◆ %s" % str(it.get("name", "道具"))
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
		chip.add_child(lbl)
		_inv_bar.add_child(chip)

func show_phone_ping(sender: String, preview: String, contact_name: String = "") -> void:
	if _ping_btn == null:
		return
	_ping_contact = contact_name
	_ping_sender.text = "微信查岗 · %s  (点击立即回复)" % sender
	_ping_preview.text = preview
	var top_y: float = 142.0 if _rel_card.visible else 74.0
	_ping_btn.offset_top = top_y
	_ping_btn.offset_bottom = top_y + 64.0
	_ping_btn.modulate.a = 1.0
	_ping_btn.visible = true
	_ping_timer = 5.6
	AudioManager.play_sfx("phone_vibrate", 0.72)

func show_inspect_panel(title: String, body: String, heroine_tag: String, is_new_clue: bool) -> void:
	if _inspect_layer == null:
		return
	_inspect_title.text = title
	_inspect_body.text = body
	_inspect_tag.text = "关联人物：" + heroine_tag
	if is_new_clue:
		_inspect_badge.text = "★ 新线索已记入手机 · 备忘录"
		_inspect_badge.add_theme_color_override("font_color", Color(0.48, 0.92, 0.68))
	else:
		_inspect_badge.text = "● 已收录环境线索"
		_inspect_badge.add_theme_color_override("font_color", Color(0.88, 0.78, 0.52))
	_inspect_open = true
	_inspect_layer.visible = true
	set_focused_interactable(null)

func close_inspect_panel() -> void:
	_inspect_open = false
	if _inspect_layer:
		_inspect_layer.visible = false

func is_inspect_open() -> bool:
	return _inspect_open

func _input(event: InputEvent) -> void:
	if not _inspect_open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		close_inspect_panel()
		get_viewport().set_input_as_handled()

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
	if _ping_timer > 0.0:
		_ping_timer -= delta
		if _ping_timer < 0.6:
			_ping_btn.modulate.a = maxf(0.0, _ping_timer / 0.6)
		if _ping_timer <= 0.0:
			_ping_btn.visible = false
	if _scare_timer > 0.0:
		_scare_timer -= delta
		if _scare_layer:
			_scare_layer.modulate.a = clampf(_scare_timer / 0.24, 0.0, 1.0)
			if _scare_portrait and _scare_portrait.visible:
				_scare_portrait.position = Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0))
			if _scare_timer <= 0.0:
				_scare_layer.visible = false
				if _scare_portrait:
					_scare_portrait.position = Vector2.ZERO

class HidePeekOverlay extends Control:
	var tension: float = 0.0
	var _t: float = 0.0
	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var breath: float = sin(_t * (2.6 + tension * 4.2)) * 8.0
		var slit_w: float = clampf(w * 0.24 - tension * 22.0 + breath * 0.4, 86.0, 185.0)
		# 左右门缝/柜壁暗影（中央留出窥视视野窗，不遮挡潜行观察）
		draw_rect(Rect2(0, 0, slit_w, h), Color(0.015, 0.018, 0.028, 0.78), true)
		draw_rect(Rect2(w - slit_w, 0, slit_w, h), Color(0.015, 0.018, 0.028, 0.78), true)
		# 竖向柜门百叶暗条纹理
		for i in range(4):
			var lx: float = slit_w - 18.0 - float(i) * 26.0
			if lx > 0.0:
				draw_line(Vector2(lx, 0), Vector2(lx, h), Color(0.0, 0.0, 0.0, 0.45), 4.0)
			var rx: float = (w - slit_w) + 18.0 + float(i) * 26.0
			if rx < w:
				draw_line(Vector2(rx, 0), Vector2(rx, h), Color(0.0, 0.0, 0.0, 0.45), 4.0)
		# 追踪者擦肩逼近时的暗红心跳边缘辉光
		if tension > 0.35:
			var a: float = (tension - 0.35) * (0.45 + 0.25 * sin(_t * 9.0))
			draw_line(Vector2(slit_w, 0), Vector2(slit_w, h), Color(0.88, 0.14, 0.18, a), 5.0)
			draw_line(Vector2(w - slit_w, 0), Vector2(w - slit_w, h), Color(0.88, 0.14, 0.18, a), 5.0)
