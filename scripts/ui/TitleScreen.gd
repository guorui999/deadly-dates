extends Control

# 微信小游戏爆款级悬疑主菜单（竖屏单手大热区 · 强情绪钩子 · 零废话直入高能）
var _gallery_panel: PanelContainer
var _gallery_title: Label
var _gallery_box: VBoxContainer
var _lamp_glow: ColorRect
var _dust_layer: Control
var _cta_btn: Button
var _time: float = 0.0
var _serif_font: Font = null

class DustOverlay extends Control:
	var _motes: Array[Dictionary] = []
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i: int in range(36):
			_motes.append({
				"x": randf() * 720.0,
				"y": randf() * 1280.0,
				"r": randf_range(1.0, 2.6),
				"spd": randf_range(6.0, 16.0),
				"ph": randf() * TAU
			})

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for m: Dictionary in _motes:
			var mx: float = fmod(float(m["x"]) + _t * float(m["spd"]) * 0.6, maxf(1.0, size.x))
			var my: float = fmod(float(m["y"]) - _t * float(m["spd"]) * 0.4 + size.y, maxf(1.0, size.y))
			var a: float = 0.16 + 0.14 * sin(_t * 1.9 + float(m["ph"]))
			draw_circle(Vector2(mx, my), float(m["r"]), Color(0.98, 0.90, 0.72, a))

func _ready() -> void:
	theme = GameState.ui_theme
	_serif_font = _load_chinese_serif_font()
	AudioManager.set_atmosphere(48.0, 0.35, 0.25)
	AudioManager.set_heartbeat(72.0)
	_build_ui()

func _load_chinese_serif_font() -> Font:
	# 优先加载随包或系统衬线字体；Web/微信小游戏环境自动安全回退到主题字体
	for p: String in [
		"res://assets/fonts/serif.ttf",
		"res://assets/fonts/title.ttf",
		"C:/Windows/Fonts/STZHONGS.TTF",
		"C:/Windows/Fonts/simsun.ttc",
		"C:/Windows/Fonts/msyh.ttc"
	]:
		if p.begins_with("res://"):
			if ResourceLoader.exists(p):
				var rf := load(p) as Font
				if rf:
					return rf
		elif not OS.has_feature("web") and FileAccess.file_exists(p):
			var f := FontFile.new()
			if f.load_dynamic_font(p) == OK:
				return f
	return GameState.ui_theme.default_font if GameState.ui_theme else null

func _process(delta: float) -> void:
	_time += delta
	if _lamp_glow:
		_lamp_glow.color.a = 0.045 + 0.025 * sin(_time * 3.1) + 0.012 * sin(_time * 7.8)
	if _cta_btn:
		# 主按钮轻微呼吸脉冲，引导第一眼点击
		var pulse := 1.0 + 0.022 * sin(_time * 4.2)
		_cta_btn.pivot_offset = _cta_btn.size * 0.5
		_cta_btn.scale = Vector2(pulse, pulse)

func _build_ui() -> void:
	# 1. 全屏主视觉插画
	var bg_tex: Texture2D = GameAssets.get_ui("title_bg.jpg")
	if bg_tex:
		var tr := TextureRect.new()
		tr.texture = bg_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(tr)
	else:
		var bg := ColorRect.new()
		bg.color = Color(0.03, 0.035, 0.048, 1.0)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(bg)

	# 2. 竖屏上下渐隐电影暗角
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.52, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.015, 0.018, 0.026, 0.80),
		Color(0.015, 0.018, 0.026, 0.16),
		Color(0.015, 0.018, 0.026, 0.14),
		Color(0.015, 0.018, 0.026, 0.76),
		Color(0.015, 0.018, 0.026, 0.94)
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var vignette := TextureRect.new()
	vignette.texture = gtex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	# 3. 呼吸暖光 + 悬浮微尘
	_lamp_glow = ColorRect.new()
	_lamp_glow.color = Color(1.0, 0.76, 0.42, 0.05)
	_lamp_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lamp_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lamp_glow)

	_dust_layer = DustOverlay.new()
	_dust_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dust_layer)

	# 4A. 上半区强情绪钩子标题
	var header_v := VBoxContainer.new()
	header_v.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header_v.offset_left = 36
	header_v.offset_right = -36
	header_v.offset_top = 92
	header_v.offset_bottom = 410
	header_v.add_theme_constant_override("separation", 0)
	add_child(header_v)

	# 顶部热梗角标（微信小游戏首屏吸睛钩子）
	var hook_row := HBoxContainer.new()
	hook_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_v.add_child(hook_row)

	var hook_badge := PanelContainer.new()
	var hb_sb := StyleBoxFlat.new()
	hb_sb.bg_color = Color(0.68, 0.12, 0.18, 0.88)
	hb_sb.border_color = Color(0.98, 0.78, 0.48, 0.80)
	hb_sb.set_border_width_all(1)
	hb_sb.set_corner_radius_all(16)
	hb_sb.content_margin_left = 14
	hb_sb.content_margin_right = 14
	hb_sb.content_margin_top = 4
	hb_sb.content_margin_bottom = 4
	hook_badge.add_theme_stylebox_override("panel", hb_sb)
	var hook_lbl := Label.new()
	var d_cnt: int = GameState.get_death_count()
	hook_lbl.text = ("已收录 %d/27 种死法 · 敢继续作死吗？" % d_cnt) if d_cnt > 0 else "27种完美死法 · 建议戴耳机游玩"
	hook_lbl.add_theme_font_size_override("font_size", 15)
	hook_lbl.add_theme_color_override("font_color", Color(0.99, 0.94, 0.82))
	hook_badge.add_child(hook_lbl)
	hook_row.add_child(hook_badge)

	var sp1 := Control.new()
	sp1.custom_minimum_size = Vector2(0, 18)
	header_v.add_child(sp1)

	var title_main := Label.new()
	title_main.text = "七日情债"
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _serif_font:
		title_main.add_theme_font_override("font", _serif_font)
	title_main.add_theme_font_size_override("font_size", 80)
	title_main.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	title_main.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.86))
	title_main.add_theme_constant_override("shadow_offset_x", 2)
	title_main.add_theme_constant_override("shadow_offset_y", 6)
	header_v.add_child(title_main)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 14)
	header_v.add_child(sub_row)

	var red_bar := ColorRect.new()
	red_bar.color = Color(0.84, 0.18, 0.22, 0.92)
	red_bar.custom_minimum_size = Vector2(36, 2)
	red_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(red_bar)

	var title_sub := Label.new()
	title_sub.text = "开局 10 秒 · 生死抉择"
	if _serif_font:
		title_sub.add_theme_font_override("font", _serif_font)
	title_sub.add_theme_font_size_override("font_size", 24)
	title_sub.add_theme_color_override("font_color", Color(0.94, 0.82, 0.64, 0.96))
	sub_row.add_child(title_sub)

	var red_bar_r := ColorRect.new()
	red_bar_r.color = Color(0.84, 0.18, 0.22, 0.92)
	red_bar_r.custom_minimum_size = Vector2(36, 2)
	red_bar_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(red_bar_r)

	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 14)
	header_v.add_child(sp2)

	var quote := Label.new()
	quote.text = "“他不是陆沉。今晚别闭眼。”"
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _serif_font:
		quote.add_theme_font_override("font", _serif_font)
	quote.add_theme_font_size_override("font_size", 19)
	quote.add_theme_color_override("font_color", Color(0.82, 0.78, 0.76, 0.90))
	header_v.add_child(quote)

	# 4B. 下半区拇指大热区 CTA（主按钮醒目 + 副按钮轻量三格）
	var menu_v := VBoxContainer.new()
	menu_v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	menu_v.offset_left = -280
	menu_v.offset_right = 280
	menu_v.offset_top = -318
	menu_v.offset_bottom = -64
	menu_v.add_theme_constant_override("separation", 14)
	add_child(menu_v)

	# 醒目主按钮：立即开局
	_cta_btn = Button.new()
	_cta_btn.text = ("继续轮回 · 第 %d 天" % GameState.max_day_reached) if GameState.max_day_reached > 1 else "立即开局 · 活过今晚"
	_cta_btn.focus_mode = Control.FOCUS_NONE
	_cta_btn.custom_minimum_size = Vector2(0, 74)
	if _serif_font:
		_cta_btn.add_theme_font_override("font", _serif_font)
	_cta_btn.add_theme_font_size_override("font_size", 28)
	_cta_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	var cta_sb := StyleBoxFlat.new()
	cta_sb.bg_color = Color(0.74, 0.14, 0.19, 0.96)
	cta_sb.border_color = Color(0.98, 0.80, 0.48, 0.90)
	cta_sb.set_border_width_all(2)
	cta_sb.set_corner_radius_all(37)
	cta_sb.shadow_color = Color(0.85, 0.12, 0.18, 0.45)
	cta_sb.shadow_size = 18
	_cta_btn.add_theme_stylebox_override("normal", cta_sb)
	var cta_h := cta_sb.duplicate() as StyleBoxFlat
	cta_h.bg_color = Color(0.88, 0.20, 0.25, 1.0)
	_cta_btn.add_theme_stylebox_override("hover", cta_h)
	_cta_btn.add_theme_stylebox_override("pressed", cta_h)
	_cta_btn.pressed.connect(func():
		var start_d := GameState.max_day_reached if GameState.max_day_reached > 1 else 1
		_start_day(start_d)
	)
	menu_v.add_child(_cta_btn)

	# 如果已经推进过进度，提供从 Day 1 重开的次级按钮
	if GameState.max_day_reached > 1:
		var fresh_btn := _make_sub_pill("从 Day 1 重新开始", func(): _start_day(1))
		menu_v.add_child(fresh_btn)

	# 底部横向三格：章节 / 死法画册 / 结局图鉴（无多余“退出游戏”）
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 12)
	menu_v.add_child(tab_row)

	var b_chap := _make_sub_pill("章节选择", _open_chapters_panel)
	b_chap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(b_chap)

	var b_death := _make_sub_pill("死法 %d/27" % d_cnt, _open_deaths_gallery)
	b_death.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(b_death)

	var ecnt: int = GameState.discovered_endings.size()
	var b_end := _make_sub_pill("结局 %d/7" % ecnt, _open_endings_gallery)
	b_end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(b_end)

	# 底部健康提示落款
	var ver := Label.new()
	ver.text = "点击任意处交互 · 含惊悚与情感悬疑元素"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ver.offset_top = -42
	ver.offset_bottom = -16
	ver.add_theme_font_size_override("font_size", 13)
	ver.add_theme_color_override("font_color", Color(0.62, 0.64, 0.68, 0.68))
	add_child(ver)

	# 5. 二级收纳弹窗
	_gallery_panel = PanelContainer.new()
	_gallery_panel.visible = false
	_gallery_panel.set_anchors_preset(Control.PRESET_CENTER)
	_gallery_panel.offset_left = -332
	_gallery_panel.offset_right = 332
	_gallery_panel.offset_top = -430
	_gallery_panel.offset_bottom = 430
	var g_sb := StyleBoxFlat.new()
	g_sb.bg_color = Color(0.05, 0.055, 0.075, 0.96)
	g_sb.border_color = Color(0.84, 0.72, 0.48, 0.50)
	g_sb.set_border_width_all(1)
	g_sb.set_corner_radius_all(16)
	g_sb.shadow_color = Color(0, 0, 0, 0.72)
	g_sb.shadow_size = 24
	g_sb.content_margin_left = 24
	g_sb.content_margin_right = 24
	g_sb.content_margin_top = 18
	g_sb.content_margin_bottom = 18
	_gallery_panel.add_theme_stylebox_override("panel", g_sb)
	add_child(_gallery_panel)

	var g_root := VBoxContainer.new()
	g_root.add_theme_constant_override("separation", 12)
	_gallery_panel.add_child(g_root)

	var g_hdr := HBoxContainer.new()
	g_root.add_child(g_hdr)

	_gallery_title = Label.new()
	_gallery_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _serif_font:
		_gallery_title.add_theme_font_override("font", _serif_font)
	_gallery_title.add_theme_font_size_override("font_size", 24)
	_gallery_title.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72))
	g_hdr.add_child(_gallery_title)

	var close_b := Button.new()
	close_b.text = "✕ 关闭"
	close_b.flat = true
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.custom_minimum_size = Vector2(100, 44)
	close_b.add_theme_font_size_override("font_size", 18)
	close_b.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	close_b.add_theme_color_override("font_hover_color", Color(0.98, 0.84, 0.56))
	close_b.pressed.connect(func(): _gallery_panel.visible = false)
	g_hdr.add_child(close_b)

	var sep := ColorRect.new()
	sep.color = Color(0.84, 0.72, 0.48, 0.25)
	sep.custom_minimum_size = Vector2(0, 1)
	g_root.add_child(sep)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g_root.add_child(sc)
	_gallery_box = VBoxContainer.new()
	_gallery_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_box.add_theme_constant_override("separation", 10)
	sc.add_child(_gallery_box)

func _make_sub_pill(label_txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.93, 0.90, 0.84))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, 0.86)
	sb.border_color = Color(0.86, 0.74, 0.50, 0.42)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(26)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.16, 0.14, 0.19, 0.96)
	sb_h.border_color = Color(0.98, 0.78, 0.48, 0.88)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	b.pressed.connect(cb)
	return b

func _start_day(day: int) -> void:
	AudioManager.play_sfx("interact")
	AudioManager.set_heartbeat(0.0)
	GameState.reset_run(day)
	SceneManager.goto_scene("res://scenes/GamePlay.tscn")

func _clear_gallery() -> void:
	for c: Node in _gallery_box.get_children():
		c.queue_free()

func _open_chapters_panel() -> void:
	_clear_gallery()
	_gallery_title.text = "章节选择（直通任意日）"
	var day_titles: Array[String] = [
		"Day 1 · 云景公馆 1402（宿醉与凌晨两点刀锋）",
		"Day 2 · 星渊办公室与雨夜斑马线",
		"Day 3 · 午夜杂物室、古镜与清吧",
		"Day 4 · 暴雨档案室与沈曼豪宅",
		"Day 5 · 红玫瑰庄园十人宴会厅",
		"Day 6 · 伊甸美学 VIP 室与快捷旅馆",
		"Day 7 · 老出租屋雷夜与深渊终局剧场"
	]
	for d: int in range(1, 8):
		var b := Button.new()
		b.text = "  " + day_titles[d - 1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.88)
		sb.border_color = Color(0.84, 0.72, 0.48, 0.28)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", sb)
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(0.20, 0.14, 0.16, 0.96)
		sb_h.border_color = Color(0.92, 0.36, 0.38, 0.80)
		b.add_theme_stylebox_override("hover", sb_h)
		b.pressed.connect(_start_day.bind(d))
		_gallery_box.add_child(b)
	_gallery_panel.visible = true

func _open_deaths_gallery() -> void:
	_clear_gallery()
	var cnt: int = GameState.get_death_count()
	_gallery_title.text = "死法画册 · %d / 27" % cnt
	if cnt == 0:
		var empty_l := Label.new()
		empty_l.text = "尚未收录任何死法。\n\n在关键抉择中故意作死或失手，即可解锁全部 27 张隐藏死法签与 00 号密文！"
		empty_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		empty_l.add_theme_font_size_override("font_size", 17)
		empty_l.add_theme_color_override("font_color", Color(0.72, 0.74, 0.80))
		_gallery_box.add_child(empty_l)
	else:
		for i: int in range(1, 28):
			if not GameState.discovered_deaths.has(str(i)):
				continue
			var d: Dictionary = StoryData.DEATHS[i]
			var card := PanelContainer.new()
			var csb := StyleBoxFlat.new()
			csb.bg_color = Color(0.09, 0.08, 0.11, 0.92)
			csb.border_color = Color(0.82, 0.28, 0.30, 0.45)
			csb.border_width_left = 3
			csb.set_corner_radius_all(8)
			csb.content_margin_left = 12
			csb.content_margin_right = 12
			csb.content_margin_top = 8
			csb.content_margin_bottom = 8
			card.add_theme_stylebox_override("panel", csb)
			var l := Label.new()
			l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			l.add_theme_font_size_override("font_size", 16)
			l.text = "#%02d 【%s】（Day %d · %s）\n%s" % [i, d["name"], d["day"], d["character"], d["comment"]]
			l.add_theme_color_override("font_color", Color(0.95, 0.86, 0.78))
			card.add_child(l)
			_gallery_box.add_child(card)
	_gallery_panel.visible = true

func _open_endings_gallery() -> void:
	_clear_gallery()
	var ecnt: int = GameState.discovered_endings.size()
	_gallery_title.text = "结局图鉴 · %d / 7" % ecnt
	if ecnt == 0:
		var empty_e := Label.new()
		empty_e.text = "尚未达成任何结局。\n\n化解每位女主的执念、守住底线并击碎真相之镜，可解锁隐藏真结局【破镜重生】。"
		empty_e.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		empty_e.add_theme_font_size_override("font_size", 17)
		empty_e.add_theme_color_override("font_color", Color(0.72, 0.74, 0.80))
		_gallery_box.add_child(empty_e)
	else:
		for key: String in StoryData.ENDINGS.keys():
			if not GameState.discovered_endings.has(key):
				continue
			var e: Dictionary = StoryData.ENDINGS[key]
			var l := Label.new()
			l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			l.add_theme_font_size_override("font_size", 17)
			l.text = "%s %s\n%s" % [e["category"], e["title"], e["epilogue"]]
			l.add_theme_color_override("font_color", e["color"])
			_gallery_box.add_child(l)
	_gallery_panel.visible = true
