class_name EndingScreen
extends Control

signal return_title_requested

var _panel: PanelContainer
var _lbl_cat: Label
var _lbl_title: Label
var _lbl_body: Label
var _lbl_stats: Label
var _lbl_share_tip: Label
var _last_share_title: String = ""
var _last_share_text: String = ""

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = GameState.ui_theme
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.035, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -336
	_panel.offset_right = 336
	_panel.offset_top = -360
	_panel.offset_bottom = 360
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.055, 0.06, 0.085, 0.97)
	p_sb.border_color = Color(0.92, 0.78, 0.48, 0.72)
	p_sb.border_width_top = 3
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(20)
	p_sb.shadow_color = Color(0, 0, 0, 0.72)
	p_sb.shadow_size = 28
	p_sb.content_margin_left = 30
	p_sb.content_margin_right = 30
	p_sb.content_margin_top = 26
	p_sb.content_margin_bottom = 24
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	_lbl_cat = Label.new()
	_lbl_cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_cat.add_theme_font_size_override("font_size", 19)
	vbox.add_child(_lbl_cat)

	_lbl_title = Label.new()
	_lbl_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(_lbl_title)

	var sep := ColorRect.new()
	sep.color = Color(0.90, 0.78, 0.50, 0.35)
	sep.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(sep)

	_lbl_body = Label.new()
	_lbl_body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_body.add_theme_font_size_override("font_size", 20)
	_lbl_body.add_theme_color_override("font_color", Color(0.93, 0.91, 0.87))
	vbox.add_child(_lbl_body)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	_lbl_stats = Label.new()
	_lbl_stats.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_stats.add_theme_font_size_override("font_size", 16)
	_lbl_stats.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86))
	vbox.add_child(_lbl_stats)

	var btn_share := _make_pill("炫耀通关结局战报", Color(0.14, 0.36, 0.24, 0.94), Color(0.50, 0.94, 0.72, 0.85), 56)
	btn_share.pressed.connect(_on_share)
	vbox.add_child(btn_share)

	var btn := _make_pill("再战一轮 · 集齐 7 结局", Color(0.72, 0.14, 0.20, 0.94), Color(0.98, 0.80, 0.48, 0.88), 58)
	btn.pressed.connect(func(): visible = false; return_title_requested.emit())
	vbox.add_child(btn)

	_lbl_share_tip = Label.new()
	_lbl_share_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_share_tip.add_theme_font_size_override("font_size", 14)
	_lbl_share_tip.add_theme_color_override("font_color", Color(0.52, 0.96, 0.72))
	_lbl_share_tip.text = ""
	vbox.add_child(_lbl_share_tip)

func _make_pill(txt: String, bg_c: Color, bd_c: Color, h: float) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color(0.99, 0.97, 0.94))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_c
	sb.border_color = bd_c
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(h * 0.5))
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_c.lightened(0.16)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b

func _on_share() -> void:
	if _last_share_text == "":
		return
	var used_native := WxMiniGameBridge.share_death_card(_last_share_title, _last_share_text)
	AudioManager.play_sfx("interact")
	_lbl_share_tip.text = "✓ 已拉起微信分享！" if used_native else "✓ 已复制通关战报！快发给好友炫耀"

func show_ending(ending_id: String) -> void:
	var e: Dictionary = StoryData.ENDINGS.get(ending_id, StoryData.ENDINGS["good_end"])
	_lbl_cat.text = e["category"]
	_lbl_title.text = e["title"]
	_lbl_title.add_theme_color_override("font_color", e["color"])
	_lbl_body.text = e["epilogue"]
	_lbl_share_tip.text = ""
	var forgiven := GameState.get_forgiven_heroines()
	_lbl_stats.text = "和解女主 %d/6（%s） · 顾青岚：%s · 死法 %d/27 · 结局 %d/7" % [
		forgiven.size(),
		("、".join(forgiven) if forgiven.size() > 0 else "无"),
		("已解" if GameState.is_guqinglan_resolved() else "未解"),
		GameState.get_death_count(),
		GameState.discovered_endings.size()
	]
	_last_share_title = "我在《七日情债》达成了%s%s！你敢活过7天吗？" % [e["category"], e["title"]]
	_last_share_text = "我在《七日情债》活过了第七夜，达成%s%s！已收集 %d/27 种死法、%d/7 个结局，和解 %d/6 位女主！" % [
		e["category"], e["title"], GameState.get_death_count(), GameState.discovered_endings.size(), forgiven.size()
	]
	visible = true
	AudioManager.play_sfx("piano")
	WxMiniGameBridge.vibrate_short("medium")
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.88, 0.88)
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.24)
