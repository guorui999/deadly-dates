class_name DeathScreen
extends Control

signal retry_day_requested
signal restart_loop_requested

var _panel: PanelContainer
var _lbl_num: Label
var _lbl_title: Label
var _lbl_meta: Label
var _lbl_comment: Label
var _lbl_deja: Label
var _lbl_milestone: Label
var _lbl_new_badge: Label
var _lbl_share_tip: Label
var _btn_revive: Button
var _portrait_tex: TextureRect
var _polaroid_stamp: Label
var _bar_collection: ProgressBar
var _last_share_text: String = ""
var _last_share_title: String = ""

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = GameState.ui_theme
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.018, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -336
	_panel.offset_right = 336
	_panel.offset_top = -428
	_panel.offset_bottom = 428
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.06, 0.055, 0.075, 0.98)
	p_sb.border_color = Color(0.88, 0.24, 0.28, 0.78)
	p_sb.border_width_top = 3
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(20)
	p_sb.shadow_color = Color(0.65, 0.08, 0.12, 0.42)
	p_sb.shadow_size = 28
	p_sb.content_margin_left = 24
	p_sb.content_margin_right = 24
	p_sb.content_margin_top = 20
	p_sb.content_margin_bottom = 18
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 11)
	_panel.add_child(root_v)

	# 顶部编号 + NEW 徽章
	var top_h := HBoxContainer.new()
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	top_h.add_theme_constant_override("separation", 10)
	root_v.add_child(top_h)

	_lbl_num = Label.new()
	_lbl_num.add_theme_font_size_override("font_size", 18)
	_lbl_num.add_theme_color_override("font_color", Color(0.95, 0.36, 0.38))
	top_h.add_child(_lbl_num)

	_lbl_new_badge = Label.new()
	_lbl_new_badge.text = " NEW 新死法 "
	_lbl_new_badge.add_theme_font_size_override("font_size", 15)
	_lbl_new_badge.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	var nb_sb := StyleBoxFlat.new()
	nb_sb.bg_color = Color(0.80, 0.16, 0.22, 0.96)
	nb_sb.set_corner_radius_all(8)
	nb_sb.content_margin_left = 8
	nb_sb.content_margin_right = 8
	_lbl_new_badge.add_theme_stylebox_override("normal", nb_sb)
	_lbl_new_badge.visible = false
	top_h.add_child(_lbl_new_badge)

	# 中部拍立得死亡签 + 战报
	var mid_h := HBoxContainer.new()
	mid_h.add_theme_constant_override("separation", 18)
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(mid_h)

	var polaroid := PanelContainer.new()
	polaroid.custom_minimum_size = Vector2(168, 212)
	polaroid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pol_sb := StyleBoxFlat.new()
	pol_sb.bg_color = Color(0.93, 0.90, 0.85, 1.0)
	pol_sb.border_color = Color(0.22, 0.16, 0.16, 0.65)
	pol_sb.set_border_width_all(1)
	pol_sb.set_corner_radius_all(6)
	pol_sb.content_margin_left = 10
	pol_sb.content_margin_right = 10
	pol_sb.content_margin_top = 10
	pol_sb.content_margin_bottom = 12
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
	_portrait_tex.modulate = Color(0.95, 0.72, 0.72, 0.96)
	photo_bg.add_child(_portrait_tex)

	_polaroid_stamp = Label.new()
	_polaroid_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_polaroid_stamp.add_theme_font_size_override("font_size", 15)
	_polaroid_stamp.add_theme_color_override("font_color", Color(0.45, 0.12, 0.14))
	pol_v.add_child(_polaroid_stamp)

	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 9)
	mid_h.add_child(right_v)

	_lbl_title = Label.new()
	_lbl_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_title.add_theme_font_size_override("font_size", 28)
	_lbl_title.add_theme_color_override("font_color", Color(0.99, 0.93, 0.86))
	right_v.add_child(_lbl_title)

	_lbl_meta = Label.new()
	_lbl_meta.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_meta.add_theme_font_size_override("font_size", 16)
	_lbl_meta.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86))
	right_v.add_child(_lbl_meta)

	var sep := ColorRect.new()
	sep.color = Color(0.82, 0.24, 0.28, 0.48)
	sep.custom_minimum_size = Vector2(0, 1)
	right_v.add_child(sep)

	_lbl_comment = Label.new()
	_lbl_comment.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_comment.add_theme_font_size_override("font_size", 20)
	_lbl_comment.add_theme_color_override("font_color", Color(0.96, 0.88, 0.80))
	right_v.add_child(_lbl_comment)

	_lbl_deja = Label.new()
	_lbl_deja.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_deja.add_theme_font_size_override("font_size", 17)
	_lbl_deja.add_theme_color_override("font_color", Color(0.98, 0.80, 0.46))
	right_v.add_child(_lbl_deja)

	# 收集进度条
	var ms_box := VBoxContainer.new()
	ms_box.add_theme_constant_override("separation", 6)
	root_v.add_child(ms_box)

	_lbl_milestone = Label.new()
	_lbl_milestone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_milestone.add_theme_font_size_override("font_size", 15)
	_lbl_milestone.add_theme_color_override("font_color", Color(0.82, 0.85, 0.90))
	ms_box.add_child(_lbl_milestone)

	_bar_collection = ProgressBar.new()
	_bar_collection.max_value = 27.0
	_bar_collection.show_percentage = false
	_bar_collection.custom_minimum_size = Vector2(0, 10)
	ms_box.add_child(_bar_collection)

	# 微信小游戏激励视频复活入口（免费再战 + 提示保护）
	_btn_revive = _make_pill("看视频免死重来 · 保留当日线索", Color(0.76, 0.44, 0.08, 0.96), Color(1.0, 0.88, 0.48, 0.94), 56)
	_btn_revive.pressed.connect(_on_ad_revive)
	root_v.add_child(_btn_revive)

	# 主重试按钮（大拇指零阻力重开）
	var btn_retry := _make_pill("0.5秒重开 · 带着既视感避坑", Color(0.76, 0.14, 0.20, 0.96), Color(1.0, 0.80, 0.48, 0.92), 60)
	btn_retry.pressed.connect(func(): visible = false; retry_day_requested.emit())
	root_v.add_child(btn_retry)

	# 次级双按钮：炫耀死法战报（微信群社交裂变） + 回 Day 1
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	root_v.add_child(hbox)

	var btn_share := _make_pill("分享/复制战报", Color(0.14, 0.34, 0.24, 0.92), Color(0.48, 0.92, 0.70, 0.78), 50)
	btn_share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_share.pressed.connect(_on_copy_share)
	hbox.add_child(btn_share)

	var btn_day1 := _make_pill("回 Day 1 重开", Color(0.12, 0.14, 0.20, 0.90), Color(0.76, 0.80, 0.88, 0.42), 50)
	btn_day1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_day1.pressed.connect(func(): visible = false; restart_loop_requested.emit())
	hbox.add_child(btn_day1)

	_lbl_share_tip = Label.new()
	_lbl_share_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_share_tip.add_theme_font_size_override("font_size", 14)
	_lbl_share_tip.add_theme_color_override("font_color", Color(0.52, 0.96, 0.72))
	_lbl_share_tip.text = ""
	root_v.add_child(_lbl_share_tip)

func _make_pill(txt: String, bg_c: Color, bd_c: Color, h: float = 54.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", Color(0.99, 0.97, 0.94))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_c
	sb.border_color = bd_c
	sb.set_border_width_all(2 if h >= 56.0 else 1)
	sb.set_corner_radius_all(int(h * 0.5))
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_c.lightened(0.16)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b

func _on_ad_revive() -> void:
	if not WxMiniGameBridge.can_use_ad_revive():
		_lbl_share_tip.text = "今日免费复活次数已用完，请直接重开当天！"
		return
	WxMiniGameBridge.show_rewarded_ad("death_revive", func():
		AudioManager.play_sfx("interact")
		visible = false
		retry_day_requested.emit()
	)

func _on_copy_share() -> void:
	if _last_share_text == "":
		return
	var used_native := WxMiniGameBridge.share_death_card(_last_share_title, _last_share_text)
	AudioManager.play_sfx("interact")
	if used_native:
		_lbl_share_tip.text = "✓ 已拉起微信分享！快去考验好友"
	else:
		_lbl_share_tip.text = "✓ 已复制死法战报！快发给好友比比谁活得久"

func _get_death_rank(day: int) -> String:
	if day <= 1:
		return "S · 开局即坠"
	if day <= 3:
		return "A · 作死先锋"
	if day <= 5:
		return "B · 刀尖舞者"
	return "EX · 咫尺破局"

func show_death(death_id: int, is_new: bool = false) -> void:
	var d: Dictionary = StoryData.DEATHS.get(death_id, StoryData.DEATHS[1])
	var cnt := GameState.get_death_count()
	var day_num: int = int(d["day"])
	var rank := _get_death_rank(day_num)
	_lbl_num.text = "死亡签 #%02d / 27  ·  已收录 %d/27" % [death_id, cnt]
	_lbl_new_badge.visible = is_new
	_lbl_title.text = "【%s】" % d["name"]
	_lbl_meta.text = "评级 %s  |  %s  |  Day %d" % [rank, d["character"], day_num]
	_lbl_comment.text = "“%s”" % d["comment"]
	_lbl_deja.text = "破局提示：%s" % d["deja_vu"]
	_lbl_share_tip.text = ""

	_last_share_title = "我在《七日情债》第%d天触发了【%s】！你敢撑过今晚吗？" % [day_num, d["name"]]
	_last_share_text = "我在《七日情债》第%d天触发了【#%02d %s】！（%s）“%s” 已收录 %d/27 种死法，你敢撑过今晚吗？" % [
		day_num, death_id, d["name"], rank, d["comment"], cnt
	]

	var rem := WxMiniGameBridge.get_remaining_revives()
	_btn_revive.visible = rem > 0
	if rem > 0:
		_btn_revive.text = "看视频免死重来（剩余 %d 次）" % rem

	var char_name: String = str(d["character"])
	var ptex := GameAssets.get_portrait_by_speaker(char_name)
	if ptex == null:
		ptex = GameAssets.get_portrait_by_speaker("陆沉")
	_portrait_tex.texture = ptex
	_polaroid_stamp.text = "NO.%02d · %s" % [death_id, char_name]

	_bar_collection.value = float(cnt)
	if cnt < 5:
		_lbl_milestone.text = "再收录 %d 种死法，解锁手机【00 号隐藏密文 #01】" % (5 - cnt)
	elif cnt < 15:
		_lbl_milestone.text = "已解锁密文 #01！再收录 %d 种解锁【密文 #02】" % (15 - cnt)
	elif cnt < 27:
		_lbl_milestone.text = "已解锁密文 #02！再收录 %d 种达成【全死法真神】" % (27 - cnt)
	else:
		_lbl_milestone.text = "★ 27 种完美死法全达成！手机【00】已解锁终极密文 ★"

	visible = true
	AudioManager.play_sfx("glass")
	WxMiniGameBridge.vibrate_short("heavy")
	# 砸入卡片的强打击感入场动画
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.84, 0.84)
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.16)
