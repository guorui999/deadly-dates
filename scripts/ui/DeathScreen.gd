class_name DeathScreen
extends Control

signal retry_day_requested
signal restart_loop_requested

var _lbl_num: Label
var _lbl_title: Label
var _lbl_meta: Label
var _lbl_comment: Label
var _lbl_deja: Label
var _lbl_milestone: Label
var _lbl_new_badge: Label
var _portrait_tex: TextureRect
var _polaroid_stamp: Label
var _bar_collection: ProgressBar

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = GameState.ui_theme
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.018, 0.93)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -336
	panel.offset_right = 336
	panel.offset_top = -360
	panel.offset_bottom = 360
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.06, 0.055, 0.075, 0.97)
	p_sb.border_color = Color(0.84, 0.24, 0.28, 0.68)
	p_sb.border_width_top = 2
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(18)
	p_sb.shadow_color = Color(0, 0, 0, 0.68)
	p_sb.shadow_size = 26
	p_sb.content_margin_left = 26
	p_sb.content_margin_right = 26
	p_sb.content_margin_top = 22
	p_sb.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", p_sb)
	add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	# 顶部编号 + NEW 徽章
	var top_h := HBoxContainer.new()
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	top_h.add_theme_constant_override("separation", 10)
	root_v.add_child(top_h)

	_lbl_num = Label.new()
	_lbl_num.add_theme_font_size_override("font_size", 18)
	_lbl_num.add_theme_color_override("font_color", Color(0.90, 0.34, 0.36))
	top_h.add_child(_lbl_num)

	_lbl_new_badge = Label.new()
	_lbl_new_badge.text = " NEW 新收录 "
	_lbl_new_badge.add_theme_font_size_override("font_size", 16)
	_lbl_new_badge.add_theme_color_override("font_color", Color(0.99, 0.94, 0.78))
	var nb_sb := StyleBoxFlat.new()
	nb_sb.bg_color = Color(0.76, 0.16, 0.20, 0.95)
	nb_sb.set_corner_radius_all(6)
	nb_sb.content_margin_left = 6
	nb_sb.content_margin_right = 6
	_lbl_new_badge.add_theme_stylebox_override("normal", nb_sb)
	_lbl_new_badge.visible = false
	top_h.add_child(_lbl_new_badge)

	# 中部左右分栏：左侧苏棠拍立得定格卡 + 右侧死法详情
	var mid_h := HBoxContainer.new()
	mid_h.add_theme_constant_override("separation", 20)
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(mid_h)

	# 左侧拍立得相框
	var polaroid := PanelContainer.new()
	polaroid.custom_minimum_size = Vector2(168, 212)
	polaroid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pol_sb := StyleBoxFlat.new()
	pol_sb.bg_color = Color(0.92, 0.89, 0.84, 1.0)
	pol_sb.border_color = Color(0.22, 0.16, 0.16, 0.65)
	pol_sb.set_border_width_all(1)
	pol_sb.set_corner_radius_all(4)
	pol_sb.content_margin_left = 10
	pol_sb.content_margin_right = 10
	pol_sb.content_margin_top = 10
	pol_sb.content_margin_bottom = 14
	pol_sb.shadow_color = Color(0, 0, 0, 0.50)
	pol_sb.shadow_size = 12
	polaroid.add_theme_stylebox_override("panel", pol_sb)
	mid_h.add_child(polaroid)

	var pol_v := VBoxContainer.new()
	pol_v.add_theme_constant_override("separation", 8)
	polaroid.add_child(pol_v)

	var photo_bg := ColorRect.new()
	photo_bg.color = Color(0.08, 0.04, 0.05, 1.0)
	photo_bg.custom_minimum_size = Vector2(146, 146)
	pol_v.add_child(photo_bg)

	_portrait_tex = TextureRect.new()
	_portrait_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_tex.modulate = Color(0.92, 0.72, 0.72, 0.94)
	photo_bg.add_child(_portrait_tex)

	_polaroid_stamp = Label.new()
	_polaroid_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_polaroid_stamp.add_theme_font_size_override("font_size", 16)
	_polaroid_stamp.add_theme_color_override("font_color", Color(0.42, 0.12, 0.14))
	pol_v.add_child(_polaroid_stamp)

	# 右侧死法文字区
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	mid_h.add_child(right_v)

	_lbl_title = Label.new()
	_lbl_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_title.add_theme_font_size_override("font_size", 28)
	_lbl_title.add_theme_color_override("font_color", Color(0.97, 0.92, 0.86))
	right_v.add_child(_lbl_title)

	_lbl_meta = Label.new()
	_lbl_meta.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_meta.add_theme_font_size_override("font_size", 17)
	_lbl_meta.add_theme_color_override("font_color", Color(0.72, 0.76, 0.82))
	right_v.add_child(_lbl_meta)

	var sep := ColorRect.new()
	sep.color = Color(0.75, 0.22, 0.26, 0.45)
	sep.custom_minimum_size = Vector2(0, 1)
	right_v.add_child(sep)

	_lbl_comment = Label.new()
	_lbl_comment.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_comment.add_theme_font_size_override("font_size", 21)
	_lbl_comment.add_theme_color_override("font_color", Color(0.94, 0.86, 0.78))
	right_v.add_child(_lbl_comment)

	_lbl_deja = Label.new()
	_lbl_deja.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_deja.add_theme_font_size_override("font_size", 18)
	_lbl_deja.add_theme_color_override("font_color", Color(0.96, 0.78, 0.46))
	right_v.add_child(_lbl_deja)

	# 死法收集里程碑进度条
	var ms_box := VBoxContainer.new()
	ms_box.add_theme_constant_override("separation", 6)
	root_v.add_child(ms_box)

	_lbl_milestone = Label.new()
	_lbl_milestone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_milestone.add_theme_font_size_override("font_size", 16)
	_lbl_milestone.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	ms_box.add_child(_lbl_milestone)

	_bar_collection = ProgressBar.new()
	_bar_collection.max_value = 27.0
	_bar_collection.show_percentage = false
	_bar_collection.custom_minimum_size = Vector2(0, 8)
	ms_box.add_child(_bar_collection)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	root_v.add_child(hbox)

	var btn_retry := _make_pill("带着既视感 · 重试当天", Color(0.68, 0.16, 0.20, 0.90), Color(0.98, 0.72, 0.56, 0.78))
	btn_retry.pressed.connect(func(): visible = false; retry_day_requested.emit())
	hbox.add_child(btn_retry)

	var btn_day1 := _make_pill("回到 Day 1 重新轮回", Color(0.12, 0.14, 0.20, 0.90), Color(0.76, 0.80, 0.88, 0.42))
	btn_day1.pressed.connect(func(): visible = false; restart_loop_requested.emit())
	hbox.add_child(btn_day1)

func _make_pill(txt: String, bg_c: Color, bd_c: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(246, 56)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", Color(0.97, 0.96, 0.94))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_c
	sb.border_color = bd_c
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(21)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_c.lightened(0.14)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b

func show_death(death_id: int, is_new: bool = false) -> void:
	var d: Dictionary = StoryData.DEATHS.get(death_id, StoryData.DEATHS[1])
	var cnt := GameState.get_death_count()
	_lbl_num.text = "苏棠手绘死法画稿 · #%02d / 27  （已收录 %d/27）" % [death_id, cnt]
	_lbl_new_badge.visible = is_new
	_lbl_title.text = "【%s】" % d["name"]
	_lbl_meta.text = "%s  |  %s  |  Day %d  |  %s" % [d["category"], d["character"], d["day"], d["cause"]]
	_lbl_comment.text = "“%s”" % d["comment"]
	_lbl_deja.text = "既视感残片：%s" % d["deja_vu"]

	var char_name: String = str(d["character"])
	var ptex := GameAssets.get_portrait_by_speaker(char_name)
	if ptex == null:
		ptex = GameAssets.get_portrait_by_speaker("陆沉")
	_portrait_tex.texture = ptex
	_polaroid_stamp.text = "NO.%02d · %s" % [death_id, char_name]

	_bar_collection.value = float(cnt)
	if cnt < 5:
		_lbl_milestone.text = "死法画册里程碑：再收录 %d 种解锁【00 号隐藏密文 #01】（5/27）" % (5 - cnt)
	elif cnt < 15:
		_lbl_milestone.text = "死法画册里程碑：已解锁密文 #01！再收录 %d 种解锁【00 号隐藏密文 #02】（15/27）" % (15 - cnt)
	elif cnt < 27:
		_lbl_milestone.text = "死法画册里程碑：已解锁密文 #02！再收录 %d 种达成【全死法终极密文】（27/27）" % (27 - cnt)
	else:
		_lbl_milestone.text = "★ 全部 27 种完美死法已收录！手机【00】聊天框已解锁终极密文 ★"

	visible = true
	AudioManager.play_sfx("glass")
