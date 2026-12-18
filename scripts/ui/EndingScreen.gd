class_name EndingScreen
extends Control

signal return_title_requested

var _lbl_cat: Label
var _lbl_title: Label
var _lbl_body: Label
var _lbl_stats: Label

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

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -336
	panel.offset_right = 336
	panel.offset_top = -310
	panel.offset_bottom = 310
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.055, 0.06, 0.085, 0.96)
	p_sb.border_color = Color(0.88, 0.76, 0.48, 0.62)
	p_sb.border_width_top = 2
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(18)
	p_sb.shadow_color = Color(0, 0, 0, 0.68)
	p_sb.shadow_size = 26
	p_sb.content_margin_left = 34
	p_sb.content_margin_right = 34
	p_sb.content_margin_top = 28
	p_sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", p_sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	_lbl_cat = Label.new()
	_lbl_cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_cat.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_lbl_cat)

	_lbl_title = Label.new()
	_lbl_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 34)
	vbox.add_child(_lbl_title)

	_lbl_body = Label.new()
	_lbl_body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_body.add_theme_font_size_override("font_size", 22)
	_lbl_body.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	vbox.add_child(_lbl_body)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	_lbl_stats = Label.new()
	_lbl_stats.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_stats.add_theme_font_size_override("font_size", 18)
	_lbl_stats.add_theme_color_override("font_color", Color(0.72, 0.78, 0.82))
	vbox.add_child(_lbl_stats)

	var btn := Button.new()
	btn.text = "返回标题界面"
	btn.custom_minimum_size = Vector2(240, 56)
	btn.add_theme_font_size_override("font_size", 20)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func(): visible = false; return_title_requested.emit())
	vbox.add_child(btn)

func show_ending(ending_id: String) -> void:
	var e: Dictionary = StoryData.ENDINGS.get(ending_id, StoryData.ENDINGS["good_end"])
	_lbl_cat.text = e["category"]
	_lbl_title.text = e["title"]
	_lbl_title.add_theme_color_override("font_color", e["color"])
	_lbl_body.text = e["epilogue"]
	var forgiven := GameState.get_forgiven_heroines()
	_lbl_stats.text = "本轮和解女主：%d/6（%s） | 顾青岚心结：%s | 戏中戏：%s | 画册收录：%d/27 | 结局：%d/7" % [
		forgiven.size(),
		("、".join(forgiven) if forgiven.size() > 0 else "无"),
		("已解" if GameState.is_guqinglan_resolved() else "未解"),
		("完成" if GameState.is_game_completed() else "未完"),
		GameState.get_death_count(),
		GameState.discovered_endings.size()
	]
	visible = true
	AudioManager.play_sfx("piano")
