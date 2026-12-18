extends Control

# 《返校》《烟火》电影级悬疑游戏主菜单
# 特点：全屏无缝渐隐暗角（无生硬竖切黑块）、宋体/衬线悬疑标题排版、无框极简竖排游戏菜单项（悬停柔光+菱形游标）、活态台灯微闪与悬浮微尘、章节选择收纳进子面板
var _gallery_panel: PanelContainer
var _gallery_title: Label
var _gallery_box: VBoxContainer
var _lamp_glow: ColorRect
var _dust_layer: Control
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
				"r": randf_range(1.0, 2.4),
				"spd": randf_range(5.0, 14.0),
				"ph": randf() * TAU
			})

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for m: Dictionary in _motes:
			var mx: float = fmod(float(m["x"]) + _t * float(m["spd"]) * 0.6, maxf(1.0, size.x))
			var my: float = fmod(float(m["y"]) - _t * float(m["spd"]) * 0.4 + size.y, maxf(1.0, size.y))
			var a: float = 0.14 + 0.12 * sin(_t * 1.8 + float(m["ph"]))
			draw_circle(Vector2(mx, my), float(m["r"]), Color(0.98, 0.92, 0.78, a))

func _ready() -> void:
	theme = GameState.ui_theme
	_serif_font = _load_chinese_serif_font()
	AudioManager.set_atmosphere(48.0, 0.35, 0.25)
	AudioManager.set_heartbeat(0.0)
	_build_ui()

func _load_chinese_serif_font() -> Font:
	# 优先加载 Windows 系统自带中式衬线/宋体字体，大幅提升恐怖悬疑标题质感
	for p: String in [
		"C:/Windows/Fonts/STZHONGS.TTF",
		"C:/Windows/Fonts/simsun.ttc",
		"C:/Windows/Fonts/simfang.ttf",
		"C:/Windows/Fonts/STSONG.TTF",
		"C:/Windows/Fonts/msyh.ttc"
	]:
		if FileAccess.file_exists(p):
			var f := FontFile.new()
			if f.load_dynamic_font(p) == OK:
				return f
	return GameState.ui_theme.default_font

func _process(delta: float) -> void:
	_time += delta
	if _lamp_glow:
		_lamp_glow.color.a = 0.045 + 0.022 * sin(_time * 2.8) + 0.01 * sin(_time * 7.3)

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

	# 2. 竖屏上下渐隐电影暗角（中部透出主视觉插画，上下自然压暗衬托标题与菜单）
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.54, 0.80, 1.0])
	grad.colors = PackedColorArray([
		Color(0.015, 0.018, 0.026, 0.78),
		Color(0.015, 0.018, 0.026, 0.18),
		Color(0.015, 0.018, 0.026, 0.14),
		Color(0.015, 0.018, 0.026, 0.72),
		Color(0.015, 0.018, 0.026, 0.92)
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

	# 3. 暖黄微闪呼吸环境光 + 空气浮尘（让标题画面“活”起来）
	_lamp_glow = ColorRect.new()
	_lamp_glow.color = Color(1.0, 0.78, 0.44, 0.05)
	_lamp_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lamp_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lamp_glow)

	_dust_layer = DustOverlay.new()
	_dust_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dust_layer)

	# 4A. 上半区居中电影海报式标题排版（适配 720x1280 竖屏构图）
	var header_v := VBoxContainer.new()
	header_v.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header_v.offset_left = 44
	header_v.offset_right = -44
	header_v.offset_top = 112
	header_v.offset_bottom = 390
	header_v.add_theme_constant_override("separation", 0)
	add_child(header_v)

	# 顶部细猩红英文副标
	var sub := Label.new()
	sub.text = "D E A D L Y   D A T E S  ·  7   D A Y S"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.88, 0.30, 0.32, 0.92))
	header_v.add_child(sub)

	var sp1 := Control.new()
	sp1.custom_minimum_size = Vector2(0, 14)
	header_v.add_child(sp1)

	# 主标题（衬线宋体 + 柔和投影 + 纵深层次）
	var title_main := Label.new()
	title_main.text = "七日情债"
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _serif_font:
		title_main.add_theme_font_override("font", _serif_font)
	title_main.add_theme_font_size_override("font_size", 76)
	title_main.add_theme_color_override("font_color", Color(0.97, 0.93, 0.86))
	title_main.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.80))
	title_main.add_theme_constant_override("shadow_offset_x", 2)
	title_main.add_theme_constant_override("shadow_offset_y", 5)
	header_v.add_child(title_main)

	# 副标题与左右细红线装饰
	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 14)
	header_v.add_child(sub_row)

	var red_bar := ColorRect.new()
	red_bar.color = Color(0.76, 0.16, 0.20, 0.90)
	red_bar.custom_minimum_size = Vector2(36, 2)
	red_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(red_bar)

	var title_sub := Label.new()
	title_sub.text = "夜半镜影 · 情债难偿"
	if _serif_font:
		title_sub.add_theme_font_override("font", _serif_font)
	title_sub.add_theme_font_size_override("font_size", 24)
	title_sub.add_theme_color_override("font_color", Color(0.86, 0.78, 0.66, 0.94))
	sub_row.add_child(title_sub)

	var red_bar_r := ColorRect.new()
	red_bar_r.color = Color(0.76, 0.16, 0.20, 0.90)
	red_bar_r.custom_minimum_size = Vector2(36, 2)
	red_bar_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(red_bar_r)

	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 18)
	header_v.add_child(sp2)

	var quote := Label.new()
	quote.text = "“他不是陆沉。”"
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _serif_font:
		quote.add_theme_font_override("font", _serif_font)
	quote.add_theme_font_size_override("font_size", 18)
	quote.add_theme_color_override("font_color", Color(0.76, 0.74, 0.74, 0.88))
	header_v.add_child(quote)

	# 4B. 下半区极简竖排无框游戏菜单（适配竖屏单手点击热区）
	var menu_v := VBoxContainer.new()
	menu_v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	menu_v.offset_left = -210
	menu_v.offset_right = 210
	menu_v.offset_top = -380
	menu_v.offset_bottom = -86
	menu_v.add_theme_constant_override("separation", 12)
	add_child(menu_v)

	menu_v.add_child(_make_menu_item("开始游戏", true, func(): _start_day(1)))
	menu_v.add_child(_make_menu_item("章节选择", false, _open_chapters_panel))
	menu_v.add_child(_make_menu_item("死法画册", false, _open_deaths_gallery))
	menu_v.add_child(_make_menu_item("结局图鉴", false, _open_endings_gallery))
	menu_v.add_child(_make_menu_item("退出游戏", false, func(): get_tree().quit()))

	# 底部居中极淡版本落款
	var ver := Label.new()
	ver.text = "支持 键鼠 / 触屏 双端操作"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ver.offset_top = -46
	ver.offset_bottom = -20
	ver.add_theme_font_size_override("font_size", 13)
	ver.add_theme_color_override("font_color", Color(0.60, 0.62, 0.66, 0.62))
	add_child(ver)

	# 5. 二级收纳弹窗（章节回溯 / 死法画册 / 结局图鉴，适配 720x1280 留白边距）
	_gallery_panel = PanelContainer.new()
	_gallery_panel.visible = false
	_gallery_panel.set_anchors_preset(Control.PRESET_CENTER)
	_gallery_panel.offset_left = -332
	_gallery_panel.offset_right = 332
	_gallery_panel.offset_top = -430
	_gallery_panel.offset_bottom = 430
	var g_sb := StyleBoxFlat.new()
	g_sb.bg_color = Color(0.05, 0.055, 0.075, 0.94)
	g_sb.border_color = Color(0.84, 0.72, 0.48, 0.45)
	g_sb.set_border_width_all(1)
	g_sb.set_corner_radius_all(12)
	g_sb.shadow_color = Color(0, 0, 0, 0.70)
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

func _make_menu_item(label_txt: String, is_primary: bool, cb: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var marker := Label.new()
	marker.text = "◆"
	marker.custom_minimum_size = Vector2(18, 0)
	marker.add_theme_font_size_override("font_size", 16)
	marker.add_theme_color_override("font_color", Color(0.86, 0.24, 0.28, 1.0 if is_primary else 0.0))
	row.add_child(marker)

	var b := Button.new()
	b.text = label_txt
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(280, 50)
	if _serif_font:
		b.add_theme_font_override("font", _serif_font)
	b.add_theme_font_size_override("font_size", 26 if is_primary else 22)
	b.add_theme_color_override("font_color", Color(0.98, 0.93, 0.84) if is_primary else Color(0.76, 0.78, 0.82))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.62))
	b.add_theme_color_override("font_pressed_color", Color(0.92, 0.34, 0.36))
	b.mouse_entered.connect(func():
		marker.add_theme_color_override("font_color", Color(0.92, 0.28, 0.30, 1.0))
	)
	b.mouse_exited.connect(func():
		marker.add_theme_color_override("font_color", Color(0.86, 0.24, 0.28, 1.0 if is_primary else 0.0))
	)
	b.pressed.connect(cb)
	row.add_child(b)
	return row

func _start_day(day: int) -> void:
	AudioManager.play_sfx("interact")
	GameState.reset_run(day)
	SceneManager.goto_scene("res://scenes/GamePlay.tscn")

func _clear_gallery() -> void:
	for c: Node in _gallery_box.get_children():
		c.queue_free()

func _open_chapters_panel() -> void:
	_clear_gallery()
	_gallery_title.text = "章节选择"
	var day_titles: Array[String] = [
		"Day 1 · 云景公馆 1402（宿醉归家与凌晨两点）",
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
		b.custom_minimum_size = Vector2(0, 54)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.85)
		sb.border_color = Color(0.84, 0.72, 0.48, 0.22)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(0.18, 0.14, 0.16, 0.96)
		sb_h.border_color = Color(0.92, 0.36, 0.38, 0.75)
		b.add_theme_stylebox_override("hover", sb_h)
		b.pressed.connect(_start_day.bind(d))
		_gallery_box.add_child(b)
	_gallery_panel.visible = true

func _open_deaths_gallery() -> void:
	_clear_gallery()
	var cnt: int = GameState.get_death_count()
	_gallery_title.text = "死法画册" if cnt == 0 else ("死法画册 · 已收录 %d 条" % cnt)
	if cnt == 0:
		var empty_l := Label.new()
		empty_l.text = "尚未收录任何异常死法记录。"
		empty_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		empty_l.add_theme_font_size_override("font_size", 17)
		empty_l.add_theme_color_override("font_color", Color(0.58, 0.60, 0.66))
		_gallery_box.add_child(empty_l)
	else:
		for i: int in range(1, 28):
			if not GameState.discovered_deaths.has(str(i)):
				continue
			var d: Dictionary = StoryData.DEATHS[i]
			var l := Label.new()
			l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			l.add_theme_font_size_override("font_size", 17)
			l.text = "#%02d 【%s】（Day %d · %s）—— %s" % [i, d["name"], d["day"], d["character"], d["comment"]]
			l.add_theme_color_override("font_color", Color(0.95, 0.85, 0.78))
			_gallery_box.add_child(l)
	_gallery_panel.visible = true

func _open_endings_gallery() -> void:
	_clear_gallery()
	var ecnt: int = GameState.discovered_endings.size()
	_gallery_title.text = "结局图鉴" if ecnt == 0 else ("结局图鉴 · 已达成 %d 个" % ecnt)
	if ecnt == 0:
		var empty_e := Label.new()
		empty_e.text = "尚未达成任何结局。"
		empty_e.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		empty_e.add_theme_font_size_override("font_size", 17)
		empty_e.add_theme_color_override("font_color", Color(0.58, 0.60, 0.66))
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
