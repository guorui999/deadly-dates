class_name PhoneOverlay
extends Control

signal phone_unlocked_now
signal chapter_jump_requested(day: int)
signal stage_jump_requested(stage_id: String, day: int)
signal phone_reply_feedback(heroine: String, text: String, positive: bool)

# 2026 旗舰全面屏仿真手机 UI
# 架构：真实手机锁屏 -> 手机桌面（天气组件 + 矢量应用图标 + 毛玻璃 Dock）-> 独立仿真 App（微信4栏+双层聊天 / 相册 / 资讯 / 死法画册 / 时间回溯）
# 修复：使用圆角 Shader 替代嵌套 CLIP_CHILDREN_AND_DRAW，彻底解决头像/相册变纯色方块的问题；隐藏桌面滚动条；全矢量图标无廉价 Emoji

var _phone_root: Control
var _bezel: PanelContainer
var _screen_clip: PanelContainer
var _wallpaper_rect: TextureRect
var _wallpaper_dim: ColorRect
var _lbl_status_time: Label
var _status_icons: StatusIcons
var _lbl_lock_date: Label
var _lbl_lock_time: Label
var _lbl_lock_notif: Label
var _pin_dots_box: HBoxContainer
var _lock_container: VBoxContainer
var _desktop_container: VBoxContainer
var _app_container: VBoxContainer
var _pin_dots: Array[Panel] = []
var _pin_entered: String = ""
var _pin_hint: Label

var _header_bar: PanelContainer
var _btn_back: Button
var _lbl_header: Label
var _header_right_icon: Control
var _scroll: ScrollContainer
var _tab_content: VBoxContainer
var _chat_input_bar: PanelContainer
var _chat_toast_lbl: Label
var _wechat_tab_bar: PanelContainer
var _wechat_tab_buttons: Dictionary = {}

var _active_app: String = "desktop"   # desktop | wechat | album | news | deaths | loop
var _wechat_tab: String = "chats"     # chats | contacts | discover | me
var _selected_chat: Dictionary = {}
var _read_chats: Dictionary = {}
var _hint_expanded: bool = false
var _photo_zoomed: bool = false
var _rounded_shader: Shader

# ---- 1. 状态栏右侧：5G + 信号柱 + Wi-Fi + 电量胶囊 ----
class StatusIcons extends Control:
	var battery_pct: float = 0.82
	var signal_bars: int = 4

	func _draw() -> void:
		var col := Color(0.96, 0.97, 0.99, 0.95)
		# 4 格信号柱（随恐怖天数与深夜信号波动）
		for i: int in range(4):
			var bh: float = 4.2 + float(i) * 2.3
			var bar_col: Color = col if i < signal_bars else Color(col.r, col.g, col.b, 0.26)
			draw_rect(Rect2(1.0 + float(i) * 4.0, 15.5 - bh, 2.6, bh), bar_col)
		# 5G 标识
		var fnt: Font = ThemeDB.fallback_font
		draw_string(fnt, Vector2(19.5, 14.5), "5G", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col.r, col.g, col.b, 0.92))
		# iOS 风格电池外框 + 动态电量色 + 正极凸起
		draw_rect(Rect2(39.0, 5.5, 24.0, 11.0), Color(col.r, col.g, col.b, 0.58), false, 1.3)
		draw_rect(Rect2(63.6, 8.6, 2.0, 4.8), Color(col.r, col.g, col.b, 0.58))
		var fill_w: float = clampf(battery_pct, 0.08, 1.0) * 20.0
		var bat_col: Color = Color(0.26, 0.86, 0.46, 0.96)
		if battery_pct <= 0.20:
			bat_col = Color(0.96, 0.26, 0.28, 0.98)
		elif battery_pct <= 0.45:
			bat_col = Color(0.96, 0.72, 0.24, 0.96)
		draw_rect(Rect2(41.0, 7.4, fill_w, 7.2), bat_col)

# ---- 2. 灵动岛（含前置镜头暗蓝反光） ----
class DynamicIsland extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var r: float = h * 0.5
		# 纯黑胶囊
		draw_circle(Vector2(r, r), r, Color(0.01, 0.01, 0.02))
		draw_circle(Vector2(w - r, r), r, Color(0.01, 0.01, 0.02))
		draw_rect(Rect2(r, 0, w - h, h), Color(0.01, 0.01, 0.02))
		# 听筒微槽
		draw_line(Vector2(w * 0.30, r), Vector2(w * 0.58, r), Color(0.14, 0.15, 0.18, 0.7), 1.6, true)
		# 前置摄像头镜片微光
		var cam_c := Vector2(w - r - 5.0, r)
		draw_circle(cam_c, 4.4, Color(0.06, 0.07, 0.12))
		draw_circle(cam_c, 2.5, Color(0.11, 0.18, 0.34, 0.85))
		draw_circle(cam_c + Vector2(-0.9, -0.9), 0.9, Color(0.55, 0.74, 0.98, 0.55))

# ---- 3. 桌面 App 矢量图标（彻底告别 Windows Emoji） ----
class AppVectorIcon extends Control:
	var icon_kind: String = "wechat"
	var badge_text: String = ""

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		match icon_kind:
			"wechat":
				# 微信经典双气泡
				draw_circle(c + Vector2(-s * 0.11, -s * 0.05), s * 0.24, Color(1, 1, 1, 0.96))
				draw_circle(c + Vector2(s * 0.13, s * 0.09), s * 0.19, Color(0.92, 0.99, 0.94, 0.96))
				draw_circle(c + Vector2(-s * 0.18, -s * 0.07), 2.1, Color(0.03, 0.72, 0.36))
				draw_circle(c + Vector2(-s * 0.04, -s * 0.07), 2.1, Color(0.03, 0.72, 0.36))
				draw_circle(c + Vector2(s * 0.08, s * 0.08), 1.8, Color(0.03, 0.72, 0.36))
				draw_circle(c + Vector2(s * 0.19, s * 0.08), 1.8, Color(0.03, 0.72, 0.36))
			"album":
				# iOS 相册八瓣彩色花轮
				var cols: Array[Color] = [
					Color(0.98, 0.35, 0.32, 0.85), Color(0.99, 0.62, 0.18, 0.85),
					Color(0.96, 0.84, 0.18, 0.85), Color(0.32, 0.80, 0.38, 0.85),
					Color(0.22, 0.74, 0.88, 0.85), Color(0.24, 0.48, 0.96, 0.85),
					Color(0.58, 0.36, 0.92, 0.85), Color(0.94, 0.34, 0.66, 0.85)
				]
				for i: int in range(8):
					var ang: float = float(i) * TAU / 8.0 - PI * 0.5
					var p: Vector2 = c + Vector2(cos(ang), sin(ang)) * (s * 0.19)
					draw_circle(p, s * 0.135, cols[i])
				draw_circle(c, s * 0.08, Color(1, 1, 1, 0.92))
			"news":
				# 资讯卡片矢量图标
				var w: float = s * 0.56
				var h: float = s * 0.50
				var r := Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)
				draw_rect(r, Color(1, 1, 1, 0.95))
				draw_rect(Rect2(r.position.x + 4, r.position.y + 4, w * 0.42, h * 0.40), Color(0.92, 0.28, 0.28))
				draw_line(Vector2(r.position.x + w * 0.54, r.position.y + 7), Vector2(r.end.x - 4, r.position.y + 7), Color(0.22, 0.24, 0.28), 2.0)
				draw_line(Vector2(r.position.x + w * 0.54, r.position.y + 13), Vector2(r.end.x - 4, r.position.y + 13), Color(0.45, 0.48, 0.54), 1.6)
				draw_line(Vector2(r.position.x + 4, r.position.y + h * 0.62), Vector2(r.end.x - 4, r.position.y + h * 0.62), Color(0.35, 0.38, 0.44), 1.8)
				draw_line(Vector2(r.position.x + 4, r.position.y + h * 0.80), Vector2(r.end.x - 8, r.position.y + h * 0.80), Color(0.55, 0.58, 0.64), 1.6)
			"deaths":
				# iOS 备忘录 / 死法档案风格
				var w2: float = s * 0.56
				var h2: float = s * 0.58
				var r2 := Rect2(c.x - w2 * 0.5, c.y - h2 * 0.5, w2, h2)
				draw_rect(r2, Color(0.98, 0.97, 0.94))
				draw_rect(Rect2(r2.position.x, r2.position.y, w2, h2 * 0.26), Color(0.96, 0.72, 0.18))
				for li: int in range(3):
					var ly: float = r2.position.y + h2 * (0.44 + float(li) * 0.19)
					draw_line(Vector2(r2.position.x + 4, ly), Vector2(r2.end.x - 4, ly), Color(0.76, 0.74, 0.70), 1.4)
			"clues":
				# iOS 备忘录图标（明黄顶条 + 横线纸页）
				var nw: float = s * 0.60
				var nh: float = s * 0.62
				var nr := Rect2(c.x - nw * 0.5, c.y - nh * 0.5, nw, nh)
				draw_rect(nr, Color(0.98, 0.97, 0.94))
				draw_rect(Rect2(nr.position.x, nr.position.y, nw, nh * 0.28), Color(0.96, 0.75, 0.16))
				for nli: int in range(3):
					var nly: float = nr.position.y + nh * (0.46 + float(nli) * 0.18)
					draw_line(Vector2(nr.position.x + 5, nly), Vector2(nr.end.x - 5, nly), Color(0.74, 0.72, 0.68), 1.5)
			"loop":
				# 时间回溯表盘
				draw_arc(c, s * 0.27, 0.0, TAU, 28, Color(0.95, 0.80, 0.46, 0.95), 2.2, true)
				draw_line(c, c + Vector2(0, -s * 0.17), Color(0.98, 0.96, 0.92), 2.0, true)
				draw_line(c, c + Vector2(s * 0.13, s * 0.07), Color(0.95, 0.78, 0.42), 1.8, true)
				draw_circle(c, 2.2, Color(0.98, 0.86, 0.54))
			"lock":
				# 息屏锁图标
				draw_arc(c + Vector2(0, -s * 0.08), s * 0.13, PI, TAU, 16, Color(0.92, 0.94, 0.98), 2.4, true)
				draw_rect(Rect2(c.x - s * 0.19, c.y - s * 0.05, s * 0.38, s * 0.28), Color(0.92, 0.94, 0.98))
				draw_circle(c + Vector2(0, s * 0.08), 2.6, Color(0.14, 0.16, 0.22))

# ---- 4. 微信底部/顶部小矢量图标 ----
class MiniIcon extends Control:
	var kind: String = "chat"
	var icon_color: Color = Color(0.60, 0.64, 0.70)

	func _draw() -> void:
		var c := size * 0.5
		match kind:
			"chat":
				draw_circle(c + Vector2(0, -1), 7.5, icon_color)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 4), c + Vector2(-7, 9), c + Vector2(0, 5.5)]), icon_color)
			"contacts":
				draw_circle(c + Vector2(0, -4.5), 3.6, icon_color)
				draw_arc(c + Vector2(0, 8.0), 7.5, PI * 1.15, PI * 1.85, 16, icon_color, 2.0, true)
			"discover":
				draw_arc(c, 7.6, 0.0, TAU, 24, icon_color, 1.6, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(2.6, 0), c + Vector2(0, 5), c + Vector2(-2.6, 0)]), icon_color)
			"me":
				draw_arc(c + Vector2(0, -4.0), 3.8, 0.0, TAU, 18, icon_color, 1.6, true)
				draw_arc(c + Vector2(0, 8.5), 7.4, PI * 1.12, PI * 1.88, 16, icon_color, 1.7, true)
			"plus":
				draw_arc(c, 8.2, 0.0, TAU, 24, icon_color, 1.5, true)
				draw_line(c + Vector2(-4.2, 0), c + Vector2(4.2, 0), icon_color, 1.5, true)
				draw_line(c + Vector2(0, -4.2), c + Vector2(0, 4.2), icon_color, 1.5, true)
			"search":
				draw_arc(c + Vector2(-1.5, -1.5), 4.6, 0.0, TAU, 18, icon_color, 1.4, true)
				draw_line(c + Vector2(2.0, 2.0), c + Vector2(5.6, 5.6), icon_color, 1.6, true)
			"voice":
				draw_arc(c, 8.5, 0.0, TAU, 24, icon_color, 1.4, true)
				draw_arc(c + Vector2(-2, 0), 3.0, -PI * 0.35, PI * 0.35, 8, icon_color, 1.4, true)
				draw_arc(c + Vector2(-2, 0), 5.8, -PI * 0.35, PI * 0.35, 10, icon_color, 1.4, true)
			"smile":
				draw_arc(c, 8.5, 0.0, TAU, 24, icon_color, 1.4, true)
				draw_circle(c + Vector2(-3.0, -2.0), 1.1, icon_color)
				draw_circle(c + Vector2(3.0, -2.0), 1.1, icon_color)
				draw_arc(c + Vector2(0, 0.5), 4.2, PI * 0.18, PI * 0.82, 12, icon_color, 1.4, true)

# ---- 5. 神秘联系人 00 专属故障头像 ----
class GlitchAvatar00 extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.16, 0.03, 0.05, 1.0))
		for i: int in range(0, int(size.y), 4):
			draw_line(Vector2(0, float(i)), Vector2(size.x, float(i)), Color(0.95, 0.18, 0.24, 0.12), 1.0)
		draw_rect(Rect2(2, size.y * 0.32, size.x - 4, 2.0), Color(0.98, 0.26, 0.34, 0.35))
		draw_rect(Rect2(0, 0, size.x, size.y), Color(0.86, 0.20, 0.26, 0.55), false, 1.4)

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rounded_shader = Shader.new()
	_rounded_shader.code = """
shader_type canvas_item;
uniform float radius = 0.16;
void fragment() {
	vec2 p = abs(UV - vec2(0.5)) - vec2(0.5 - radius);
	float d = length(max(p, vec2(0.0))) - radius;
	float alpha = 1.0 - smoothstep(-0.015, 0.015, d);
	COLOR.a *= alpha;
}
"""
	_build_ui()

func _build_ui() -> void:
	# 点击手机外暗幕直接收起手机
	var bg := Button.new()
	bg.flat = true
	bg.focus_mode = Control.FOCUS_NONE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.01, 0.015, 0.025, 0.72)
	bg.add_theme_stylebox_override("normal", bg_sb)
	bg.add_theme_stylebox_override("hover", bg_sb)
	bg.add_theme_stylebox_override("pressed", bg_sb)
	bg.pressed.connect(func(): visible = false)
	add_child(bg)

	# 手机整体容器（含左右物理侧键；竖屏 720x1280 下居中放大至 1.48x 铺满约 80% 屏幕）
	_phone_root = Control.new()
	_phone_root.set_anchors_preset(Control.PRESET_CENTER)
	_phone_root.offset_left = -196
	_phone_root.offset_right = 196
	_phone_root.offset_top = -342
	_phone_root.offset_bottom = 342
	_phone_root.pivot_offset = Vector2(196, 342)
	_phone_root.scale = Vector2(1.48, 1.48)
	add_child(_phone_root)

	# 左侧物理静音键 & 音量键
	for spec: Array in [[118, 26], [164, 46], [220, 46]]:
		var btn_l := Panel.new()
		btn_l.position = Vector2(0, float(spec[0]))
		btn_l.size = Vector2(4, float(spec[1]))
		var sb_l := StyleBoxFlat.new()
		sb_l.bg_color = Color(0.42, 0.45, 0.50, 0.95)
		sb_l.set_corner_radius_all(2)
		btn_l.add_theme_stylebox_override("panel", sb_l)
		_phone_root.add_child(btn_l)

	# 右侧物理电源键（点击直接息屏收起手机）
	var pwr := Button.new()
	pwr.flat = true
	pwr.focus_mode = Control.FOCUS_NONE
	pwr.position = Vector2(388, 178)
	pwr.size = Vector2(5, 68)
	var sb_p := StyleBoxFlat.new()
	sb_p.bg_color = Color(0.46, 0.49, 0.55, 0.95)
	sb_p.set_corner_radius_all(2)
	pwr.add_theme_stylebox_override("normal", sb_p)
	pwr.add_theme_stylebox_override("hover", sb_p)
	pwr.add_theme_stylebox_override("pressed", sb_p)
	pwr.pressed.connect(func(): visible = false)
	_phone_root.add_child(pwr)

	# 钛金属旗舰全面屏机身外框
	_bezel = PanelContainer.new()
	_bezel.theme = GameState.ui_theme
	_bezel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bezel.offset_left = 3
	_bezel.offset_right = -3
	var bezel_sb := StyleBoxFlat.new()
	bezel_sb.bg_color = Color(0.05, 0.055, 0.068, 1.0)
	bezel_sb.border_color = Color(0.52, 0.55, 0.62, 0.92)
	bezel_sb.set_border_width_all(3)
	bezel_sb.set_corner_radius_all(44)
	bezel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	bezel_sb.shadow_size = 34
	bezel_sb.content_margin_left = 8
	bezel_sb.content_margin_right = 8
	bezel_sb.content_margin_top = 8
	bezel_sb.content_margin_bottom = 8
	_bezel.add_theme_stylebox_override("panel", bezel_sb)
	_phone_root.add_child(_bezel)

	# 内部圆角屏幕裁切层（仅此一层使用 CLIP_CHILDREN_AND_DRAW，子节点严禁嵌套！）
	_screen_clip = PanelContainer.new()
	_screen_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var sc_sb := StyleBoxFlat.new()
	sc_sb.bg_color = Color(0.067, 0.067, 0.071, 1.0) # 真深色模式底色 #111112
	sc_sb.set_corner_radius_all(36)
	_screen_clip.add_theme_stylebox_override("panel", sc_sb)
	_bezel.add_child(_screen_clip)

	# 手机系统壁纸（锁屏与桌面共用）
	_wallpaper_rect = TextureRect.new()
	_wallpaper_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wallpaper_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_wallpaper_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var wp: Texture2D = GameAssets.get_ui("phone_wallpaper.jpg")
	if wp:
		_wallpaper_rect.texture = wp
	_screen_clip.add_child(_wallpaper_rect)

	_wallpaper_dim = ColorRect.new()
	_wallpaper_dim.color = Color(0.02, 0.03, 0.06, 0.36)
	_wallpaper_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wallpaper_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_clip.add_child(_wallpaper_dim)

	var screen_v := VBoxContainer.new()
	screen_v.add_theme_constant_override("separation", 0)
	_screen_clip.add_child(screen_v)

	# ---- 顶部状态栏 + 灵动岛 ----
	var status_pad := MarginContainer.new()
	status_pad.add_theme_constant_override("margin_left", 20)
	status_pad.add_theme_constant_override("margin_right", 18)
	status_pad.add_theme_constant_override("margin_top", 9)
	status_pad.add_theme_constant_override("margin_bottom", 6)
	screen_v.add_child(status_pad)

	var status_h := HBoxContainer.new()
	status_h.custom_minimum_size = Vector2(0, 22)
	status_pad.add_child(status_h)

	_lbl_status_time = Label.new()
	_lbl_status_time.text = "23:45"
	_lbl_status_time.custom_minimum_size = Vector2(68, 0)
	_lbl_status_time.add_theme_font_size_override("font_size", 13)
	_lbl_status_time.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	status_h.add_child(_lbl_status_time)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_h.add_child(sp_l)

	var island := DynamicIsland.new()
	island.custom_minimum_size = Vector2(98, 23)
	status_h.add_child(island)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_h.add_child(sp_r)

	_status_icons = StatusIcons.new()
	_status_icons.custom_minimum_size = Vector2(68, 20)
	status_h.add_child(_status_icons)

	# ---- 视图 1：真实 iOS 锁屏界面 ----
	_build_lock_screen(screen_v)

	# ---- 视图 2：真实手机主屏幕（桌面 + 组件 + App 图标 + 毛玻璃 Dock） ----
	_build_desktop_screen(screen_v)

	# ---- 视图 3：独立 App 容器（微信 / 相册 / 资讯 / 死法画册 / 回溯） ----
	_build_app_container(screen_v)

	# ---- 底部全面屏手势白条（Home Indicator） ----
	var home_pad := MarginContainer.new()
	home_pad.add_theme_constant_override("margin_top", 4)
	home_pad.add_theme_constant_override("margin_bottom", 8)
	screen_v.add_child(home_pad)

	var home_bar_btn := Button.new()
	home_bar_btn.flat = true
	home_bar_btn.focus_mode = Control.FOCUS_NONE
	home_bar_btn.custom_minimum_size = Vector2(126, 5)
	home_bar_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hb_bar_sb := StyleBoxFlat.new()
	hb_bar_sb.bg_color = Color(0.94, 0.96, 1.0, 0.68)
	hb_bar_sb.set_corner_radius_all(3)
	var hb_bar_h := hb_bar_sb.duplicate() as StyleBoxFlat
	hb_bar_h.bg_color = Color(1.0, 1.0, 1.0, 0.95)
	home_bar_btn.add_theme_stylebox_override("normal", hb_bar_sb)
	home_bar_btn.add_theme_stylebox_override("hover", hb_bar_h)
	home_bar_btn.add_theme_stylebox_override("pressed", hb_bar_h)
	home_bar_btn.pressed.connect(_on_home_indicator_pressed)
	home_pad.add_child(home_bar_btn)

func _build_lock_screen(parent_v: VBoxContainer) -> void:
	_lock_container = VBoxContainer.new()
	_lock_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lock_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_lock_container.add_theme_constant_override("separation", 8)
	parent_v.add_child(_lock_container)

	var lbl_carrier := Label.new()
	lbl_carrier.text = "中国移动  ·  已锁定"
	lbl_carrier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_carrier.add_theme_font_size_override("font_size", 11)
	lbl_carrier.add_theme_color_override("font_color", Color(0.82, 0.86, 0.94, 0.72))
	_lock_container.add_child(lbl_carrier)

	_lbl_lock_date = Label.new()
	_lbl_lock_date.text = "4月14日  星期二"
	_lbl_lock_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_lock_date.add_theme_font_size_override("font_size", 14)
	_lbl_lock_date.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98, 0.92))
	_lock_container.add_child(_lbl_lock_date)

	_lbl_lock_time = Label.new()
	_lbl_lock_time.text = "23:45"
	_lbl_lock_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_lock_time.add_theme_font_size_override("font_size", 56)
	_lbl_lock_time.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	_lock_container.add_child(_lbl_lock_time)

	# 锁屏毛玻璃微信通知条
	var notif_margin := MarginContainer.new()
	notif_margin.add_theme_constant_override("margin_left", 22)
	notif_margin.add_theme_constant_override("margin_right", 22)
	_lock_container.add_child(notif_margin)

	var notif_card := PanelContainer.new()
	var n_sb := StyleBoxFlat.new()
	n_sb.bg_color = Color(0.11, 0.13, 0.19, 0.74)
	n_sb.border_color = Color(1.0, 1.0, 1.0, 0.18)
	n_sb.set_border_width_all(1)
	n_sb.set_corner_radius_all(16)
	n_sb.content_margin_left = 12
	n_sb.content_margin_right = 12
	n_sb.content_margin_top = 8
	n_sb.content_margin_bottom = 8
	notif_card.add_theme_stylebox_override("panel", n_sb)
	notif_margin.add_child(notif_card)

	_lbl_lock_notif = Label.new()
	_lbl_lock_notif.text = "微信 · 刚刚\n00：你收到了一条未读消息"
	_lbl_lock_notif.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_lbl_lock_notif.add_theme_font_size_override("font_size", 12)
	_lbl_lock_notif.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.94))
	notif_card.add_child(_lbl_lock_notif)

	# 4 位密码圆点（支持错误时横向抖动）
	_pin_dots_box = HBoxContainer.new()
	_pin_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_pin_dots_box.add_theme_constant_override("separation", 18)
	_lock_container.add_child(_pin_dots_box)
	_pin_dots.clear()
	for i: int in range(4):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(13, 13)
		var d_sb := StyleBoxFlat.new()
		d_sb.bg_color = Color(0.98, 0.99, 1.0, 0.0)
		d_sb.border_color = Color(0.94, 0.96, 1.0, 0.88)
		d_sb.set_border_width_all(1)
		d_sb.set_corner_radius_all(7)
		dot.add_theme_stylebox_override("panel", d_sb)
		_pin_dots_box.add_child(dot)
		_pin_dots.append(dot)

	_pin_hint = Label.new()
	_pin_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin_hint.add_theme_font_size_override("font_size", 12)
	_pin_hint.add_theme_color_override("font_color", Color(0.96, 0.84, 0.56))
	_lock_container.add_child(_pin_hint)

	# iOS 圆形毛玻璃密码键盘（带底部字母）
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 11)
	_lock_container.add_child(grid)

	var key_sb := StyleBoxFlat.new()
	key_sb.bg_color = Color(0.20, 0.24, 0.32, 0.52)
	key_sb.border_color = Color(1.0, 1.0, 1.0, 0.18)
	key_sb.set_border_width_all(1)
	key_sb.set_corner_radius_all(31)
	var key_sb_p := key_sb.duplicate() as StyleBoxFlat
	key_sb_p.bg_color = Color(0.54, 0.60, 0.72, 0.78)

	var keys: Array = [
		["1", ""], ["2", "ABC"], ["3", "DEF"],
		["4", "GHI"], ["5", "JKL"], ["6", "MNO"],
		["7", "PQRS"], ["8", "TUV"], ["9", "WXYZ"],
		["清除", ""], ["0", ""], ["删除", ""]
	]
	for item: Array in keys:
		var k: String = str(item[0])
		var sub: String = str(item[1])
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(62, 62)
		if k == "清除" or k == "删除":
			b.text = k
			b.flat = true
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.9))
		else:
			b.text = k if sub == "" else "%s\n%s" % [k, sub]
			b.add_theme_font_size_override("font_size", 18 if sub != "" else 22)
			b.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
			b.add_theme_stylebox_override("normal", key_sb)
			b.add_theme_stylebox_override("hover", key_sb_p)
			b.add_theme_stylebox_override("pressed", key_sb_p)
		b.pressed.connect(_on_pin_key.bind(k))
		grid.add_child(b)

func _build_desktop_screen(parent_v: VBoxContainer) -> void:
	_desktop_container = VBoxContainer.new()
	_desktop_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desktop_container.add_theme_constant_override("separation", 0)
	parent_v.add_child(_desktop_container)

func _rebuild_desktop() -> void:
	for c: Node in _desktop_container.get_children():
		c.queue_free()

	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 8)
	_desktop_container.add_child(pad)

	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 18)
	pad.add_child(v)

	# ---- 顶部毛玻璃天气 & 日程小组件 ----
	var w_card := PanelContainer.new()
	var w_sb := StyleBoxFlat.new()
	w_sb.bg_color = Color(0.08, 0.11, 0.17, 0.68)
	w_sb.border_color = Color(1.0, 1.0, 1.0, 0.16)
	w_sb.set_border_width_all(1)
	w_sb.set_corner_radius_all(22)
	w_sb.content_margin_left = 16
	w_sb.content_margin_right = 16
	w_sb.content_margin_top = 14
	w_sb.content_margin_bottom = 14
	w_card.add_theme_stylebox_override("panel", w_sb)
	v.add_child(w_card)

	var wh := HBoxContainer.new()
	wh.add_theme_constant_override("separation", 10)
	w_card.add_child(wh)

	var wl := VBoxContainer.new()
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wl.add_theme_constant_override("separation", 2)
	wh.add_child(wl)

	var wx_info: Dictionary = _get_day_weather_and_schedule(GameState.current_day)
	var city := Label.new()
	city.text = "江城 · " + str(wx_info["weather"])
	city.add_theme_font_size_override("font_size", 13)
	city.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98, 0.92))
	wl.add_child(city)

	var temp := Label.new()
	temp.text = str(wx_info["temp"])
	temp.add_theme_font_size_override("font_size", 36)
	temp.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	wl.add_child(temp)

	var wr := VBoxContainer.new()
	wr.alignment = BoxContainer.ALIGNMENT_END
	wr.add_theme_constant_override("separation", 3)
	wh.add_child(wr)

	var day_lbl := Label.new()
	day_lbl.text = _get_date_str(GameState.current_day)
	day_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	day_lbl.add_theme_font_size_override("font_size", 14)
	day_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.56))
	wr.add_child(day_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = str(wx_info["schedule"])
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92, 0.90))
	wr.add_child(sub_lbl)

	# ---- App 图标网格（仿真原生应用图标 + 动态未读角标） ----
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 16)
	v.add_child(grid)

	var unread_wx: int = _get_unread_wechat_count()
	var unread_news: int = StoryData.get_news_for_day(GameState.current_day, GameState.sutang_saved_truck, GameState.qinghuan_found_usb).size()
	var app_specs: Array = [
		["wechat", "微信", Color(0.03, 0.76, 0.38), str(unread_wx) if unread_wx > 0 else ""],
		["album", "相册", Color(0.97, 0.97, 0.98), ""],
		["news", "资讯", Color(0.92, 0.27, 0.28), str(unread_news) if unread_news > 0 else ""],
		["clues", "备忘录", Color(0.96, 0.95, 0.92), str(GameState.get_clue_count()) if GameState.get_clue_count() > 0 else ""],
		["lock", "息屏", Color(0.18, 0.21, 0.27), ""]
	]
	for sp: Array in app_specs:
		grid.add_child(_make_desktop_app_tile(str(sp[0]), str(sp[1]), sp[2], str(sp[3]), true))

	# 弹性空白把底部搜索胶囊与毛玻璃 Dock 推到最下方
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	# iOS 仿真桌面底部 Spotlight 搜索胶囊
	var spot := PanelContainer.new()
	spot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.18, 0.21, 0.28, 0.56)
	sp_sb.border_color = Color(1.0, 1.0, 1.0, 0.16)
	sp_sb.set_border_width_all(1)
	sp_sb.set_corner_radius_all(12)
	sp_sb.content_margin_left = 14
	sp_sb.content_margin_right = 14
	sp_sb.content_margin_top = 4
	sp_sb.content_margin_bottom = 4
	spot.add_theme_stylebox_override("panel", sp_sb)
	var sp_lbl := Label.new()
	sp_lbl.text = "搜索"
	sp_lbl.add_theme_font_size_override("font_size", 11)
	sp_lbl.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96, 0.85))
	spot.add_child(sp_lbl)
	v.add_child(spot)

	# ---- 底部 iOS 毛玻璃 Dock 栏 ----
	var dock := PanelContainer.new()
	var dock_sb := StyleBoxFlat.new()
	dock_sb.bg_color = Color(0.16, 0.19, 0.26, 0.56)
	dock_sb.border_color = Color(1.0, 1.0, 1.0, 0.18)
	dock_sb.set_border_width_all(1)
	dock_sb.set_corner_radius_all(26)
	dock_sb.content_margin_left = 14
	dock_sb.content_margin_right = 14
	dock_sb.content_margin_top = 10
	dock_sb.content_margin_bottom = 10
	dock.add_theme_stylebox_override("panel", dock_sb)
	v.add_child(dock)

	var dock_h := HBoxContainer.new()
	dock_h.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_h.add_theme_constant_override("separation", 18)
	dock.add_child(dock_h)

	for dsp: Array in [
		["wechat", "微信", Color(0.03, 0.76, 0.38), str(unread_wx) if unread_wx > 0 else ""],
		["album", "相册", Color(0.97, 0.97, 0.98), ""],
		["clues", "备忘录", Color(0.96, 0.95, 0.92), ""],
		["loop", "回溯", Color(0.11, 0.13, 0.18), ""]
	]:
		dock_h.add_child(_make_desktop_app_tile(str(dsp[0]), str(dsp[1]), dsp[2], str(dsp[3]), false))

func _make_desktop_app_tile(app_id: String, label_txt: String, bg_col: Color, badge: String, show_label: bool) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(58, 58)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(holder)

	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 6
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_col.lightened(0.08)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.pressed.connect(func():
		AudioManager.play_sfx("interact")
		if app_id == "lock":
			visible = false
		else:
			_open_app(app_id)
	)
	holder.add_child(btn)

	var ico := AppVectorIcon.new()
	ico.icon_kind = app_id
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(ico)

	# 红色未读角标
	if badge != "":
		var bd := PanelContainer.new()
		bd.position = Vector2(40, -5)
		bd.custom_minimum_size = Vector2(20, 20)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.98, 0.22, 0.24, 1.0)
		bsb.set_corner_radius_all(10)
		bsb.content_margin_left = 5
		bsb.content_margin_right = 5
		bd.add_theme_stylebox_override("panel", bsb)
		var bl := Label.new()
		bl.text = badge
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bl.add_theme_font_size_override("font_size", 13)
		bl.add_theme_color_override("font_color", Color(1, 1, 1))
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bd.add_child(bl)
		holder.add_child(bd)

	if show_label:
		var lb := Label.new()
		lb.text = label_txt
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 13)
		lb.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99, 0.95))
		box.add_child(lb)
	return box

func _build_app_container(parent_v: VBoxContainer) -> void:
	_app_container = VBoxContainer.new()
	_app_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_app_container.add_theme_constant_override("separation", 0)
	parent_v.add_child(_app_container)

	# App 顶部导航栏
	_header_bar = PanelContainer.new()
	var hb_sb := StyleBoxFlat.new()
	hb_sb.bg_color = Color(0.067, 0.067, 0.071, 1.0)
	hb_sb.border_color = Color(1.0, 1.0, 1.0, 0.07)
	hb_sb.border_width_bottom = 1
	hb_sb.content_margin_left = 10
	hb_sb.content_margin_right = 12
	hb_sb.content_margin_top = 8
	hb_sb.content_margin_bottom = 8
	_header_bar.add_theme_stylebox_override("panel", hb_sb)
	_app_container.add_child(_header_bar)

	var hdr_h := HBoxContainer.new()
	_header_bar.add_child(hdr_h)

	_btn_back = Button.new()
	_btn_back.text = "‹ 桌面"
	_btn_back.flat = true
	_btn_back.focus_mode = Control.FOCUS_NONE
	_btn_back.custom_minimum_size = Vector2(70, 26)
	_btn_back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_back.add_theme_font_size_override("font_size", 14)
	_btn_back.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	_btn_back.pressed.connect(_on_back_pressed)
	hdr_h.add_child(_btn_back)

	_lbl_header = Label.new()
	_lbl_header.text = "微信"
	_lbl_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_header.add_theme_font_size_override("font_size", 16)
	_lbl_header.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	hdr_h.add_child(_lbl_header)

	var right_slot := Control.new()
	right_slot.custom_minimum_size = Vector2(70, 26)
	hdr_h.add_child(right_slot)

	var plus_ico := MiniIcon.new()
	plus_ico.kind = "plus"
	plus_ico.icon_color = Color(0.88, 0.90, 0.94)
	plus_ico.position = Vector2(46, 3)
	plus_ico.size = Vector2(20, 20)
	right_slot.add_child(plus_ico)
	_header_right_icon = plus_ico

	# 滚动内容区（彻底隐藏 Windows 风格滚动条，支持滚轮与触屏拖拽）
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_app_container.add_child(_scroll)

	var content_pad := MarginContainer.new()
	content_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_pad.add_theme_constant_override("margin_left", 0)
	content_pad.add_theme_constant_override("margin_right", 0)
	content_pad.add_theme_constant_override("margin_top", 4)
	content_pad.add_theme_constant_override("margin_bottom", 8)
	_scroll.add_child(content_pad)

	_tab_content = VBoxContainer.new()
	_tab_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_content.add_theme_constant_override("separation", 0)
	content_pad.add_child(_tab_content)

	# 微信二级聊天窗口：固定底部输入栏（不随聊天记录滚动）
	_chat_input_bar = PanelContainer.new()
	_chat_input_bar.visible = false
	var ci_sb := StyleBoxFlat.new()
	ci_sb.bg_color = Color(0.11, 0.112, 0.12, 1.0)
	ci_sb.border_color = Color(1.0, 1.0, 1.0, 0.08)
	ci_sb.border_width_top = 1
	ci_sb.content_margin_left = 10
	ci_sb.content_margin_right = 10
	ci_sb.content_margin_top = 8
	ci_sb.content_margin_bottom = 8
	_chat_input_bar.add_theme_stylebox_override("panel", ci_sb)
	_app_container.add_child(_chat_input_bar)

	var ci_h := HBoxContainer.new()
	ci_h.add_theme_constant_override("separation", 8)
	_chat_input_bar.add_child(ci_h)

	var v_ico := MiniIcon.new()
	v_ico.kind = "voice"
	v_ico.icon_color = Color(0.82, 0.84, 0.88)
	v_ico.custom_minimum_size = Vector2(24, 24)
	ci_h.add_child(v_ico)

	var input_btn := Button.new()
	input_btn.text = "按住 说话"
	input_btn.focus_mode = Control.FOCUS_NONE
	input_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_btn.add_theme_font_size_override("font_size", 13)
	input_btn.add_theme_color_override("font_color", Color(0.78, 0.80, 0.85))
	var ip_sb := StyleBoxFlat.new()
	ip_sb.bg_color = Color(0.16, 0.165, 0.18, 1.0)
	ip_sb.set_corner_radius_all(6)
	ip_sb.content_margin_left = 10
	ip_sb.content_margin_right = 10
	ip_sb.content_margin_top = 6
	ip_sb.content_margin_bottom = 6
	var ip_sb_h := ip_sb.duplicate() as StyleBoxFlat
	ip_sb_h.bg_color = Color(0.22, 0.23, 0.26, 1.0)
	input_btn.add_theme_stylebox_override("normal", ip_sb)
	input_btn.add_theme_stylebox_override("hover", ip_sb_h)
	input_btn.add_theme_stylebox_override("pressed", ip_sb_h)
	input_btn.pressed.connect(func():
		AudioManager.play_sfx("interact")
		if _chat_toast_lbl != null:
			var cn: String = str(_selected_chat.get("contact", ""))
			_chat_toast_lbl.text = "对方已开启隐私保护，无法主动发消息" if cn == "00" else "当前信号微弱，消息发送失败"
			_chat_toast_lbl.visible = true
	)
	ci_h.add_child(input_btn)

	_chat_toast_lbl = Label.new()
	_chat_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chat_toast_lbl.add_theme_font_size_override("font_size", 11)
	_chat_toast_lbl.add_theme_color_override("font_color", Color(0.92, 0.56, 0.52))
	_chat_toast_lbl.visible = false
	_app_container.add_child(_chat_toast_lbl)

	var sm_ico := MiniIcon.new()
	sm_ico.kind = "smile"
	sm_ico.icon_color = Color(0.82, 0.84, 0.88)
	sm_ico.custom_minimum_size = Vector2(24, 24)
	ci_h.add_child(sm_ico)

	var pl_ico := MiniIcon.new()
	pl_ico.kind = "plus"
	pl_ico.icon_color = Color(0.82, 0.84, 0.88)
	pl_ico.custom_minimum_size = Vector2(24, 24)
	ci_h.add_child(pl_ico)

	# 微信专属底部 4 栏 Tab（微信 / 通讯录 / 发现 / 我）
	_wechat_tab_bar = PanelContainer.new()
	_wechat_tab_bar.visible = false
	var tb_sb := StyleBoxFlat.new()
	tb_sb.bg_color = Color(0.095, 0.098, 0.105, 1.0)
	tb_sb.border_color = Color(1.0, 1.0, 1.0, 0.07)
	tb_sb.border_width_top = 1
	tb_sb.content_margin_left = 4
	tb_sb.content_margin_right = 4
	tb_sb.content_margin_top = 5
	tb_sb.content_margin_bottom = 4
	_wechat_tab_bar.add_theme_stylebox_override("panel", tb_sb)
	_app_container.add_child(_wechat_tab_bar)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 0)
	_wechat_tab_bar.add_child(tabs)

	for pair: Array in [["chats", "chat", "微信"], ["contacts", "contacts", "通讯录"], ["discover", "discover", "发现"], ["me", "me", "我"]]:
		var tid: String = str(pair[0])
		var ikind: String = str(pair[1])
		var ttxt: String = str(pair[2])

		var tb := Button.new()
		tb.flat = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 44)
		tb.pressed.connect(func():
			AudioManager.play_sfx("interact")
			_selected_chat = {}
			_wechat_tab = tid
			_render_active_app()
		)
		tabs.add_child(tb)

		var tv := VBoxContainer.new()
		tv.set_anchors_preset(Control.PRESET_FULL_RECT)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_theme_constant_override("separation", 2)
		tb.add_child(tv)

		var mi := MiniIcon.new()
		mi.kind = ikind
		mi.custom_minimum_size = Vector2(20, 20)
		mi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(mi)

		var tl := Label.new()
		tl.text = ttxt
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.add_theme_font_size_override("font_size", 13)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(tl)

		_wechat_tab_buttons[tid] = {"icon": mi, "label": tl}

func toggle_phone() -> void:
	visible = not visible
	if visible:
		AudioManager.play_sfx("phone")
		_refresh_view()
		_phone_root.modulate.a = 0.0
		_phone_root.offset_top = -306
		_phone_root.offset_bottom = 378
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_phone_root, "modulate:a", 1.0, 0.16)
		tw.tween_property(_phone_root, "offset_top", -342.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_phone_root, "offset_bottom", 342.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func open_wechat_contact(contact_name: String) -> void:
	if not visible:
		toggle_phone()
	if not GameState.phone_unlocked:
		return
	_active_app = "wechat"
	_wechat_tab = "chats"
	_selected_chat = {}
	for grp in StoryData.PHONE_CHATS.values():
		for entry: Dictionary in grp:
			if str(entry.get("contact", "")) == contact_name:
				_selected_chat = entry
				break
		if not _selected_chat.is_empty():
			break
	_refresh_view()

func _on_home_indicator_pressed() -> void:
	AudioManager.play_sfx("interact")
	if not GameState.phone_unlocked:
		visible = false
		return
	if _active_app != "desktop":
		_selected_chat = {}
		_active_app = "desktop"
		_refresh_view()
	else:
		visible = false

func _on_back_pressed() -> void:
	AudioManager.play_sfx("interact")
	if _active_app == "wechat" and not _selected_chat.is_empty():
		_selected_chat = {}
		_render_active_app()
	else:
		_active_app = "desktop"
		_refresh_view()

func _open_app(app_id: String) -> void:
	_active_app = app_id
	_selected_chat = {}
	_refresh_view()
	_app_container.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_app_container, "modulate:a", 1.0, 0.12)

func _refresh_view() -> void:
	_lbl_status_time.text = GameState.current_time_label
	_lbl_lock_time.text = GameState.current_time_label
	if _lbl_lock_date != null:
		_lbl_lock_date.text = _get_date_str(GameState.current_day)
	if _status_icons != null:
		var bat_map: Array[float] = [0.86, 0.74, 0.61, 0.48, 0.34, 0.21, 0.11]
		var di: int = clampi(GameState.current_day - 1, 0, bat_map.size() - 1)
		_status_icons.battery_pct = bat_map[di]
		_status_icons.signal_bars = 2 if GameState.current_day >= 6 else (3 if GameState.current_day >= 4 else 4)
		_status_icons.queue_redraw()
	if _chat_toast_lbl != null:
		_chat_toast_lbl.visible = false

	var locked: bool = not GameState.phone_unlocked
	var on_desktop: bool = (not locked and _active_app == "desktop")
	var in_app: bool = (not locked and _active_app != "desktop")

	_lock_container.visible = locked
	_desktop_container.visible = on_desktop
	_app_container.visible = in_app
	_wallpaper_rect.visible = locked or on_desktop
	_wallpaper_dim.visible = locked or on_desktop
	_wallpaper_dim.color = Color(0.02, 0.03, 0.06, 0.42 if locked else 0.28)

	if locked:
		_pin_entered = ""
		_update_pin_dots()
		_pin_hint.text = "输入密码" if not GameState.saw_password_door_crack else "好像是昨夜门缝里瞥见的 4 位数字"
		_lbl_lock_notif.text = "微信 · 刚刚\n00：%s" % StoryData.get_contact_00_message(GameState.get_death_count(), GameState.max_day_reached).substr(0, 22)
	elif on_desktop:
		_hint_expanded = false
		_rebuild_desktop()
	else:
		_render_active_app()

func _get_date_str(day_n: int) -> String:
	var weekdays: Array[String] = ["星期二", "星期三", "星期四", "星期五", "星期六", "星期日", "星期一"]
	var idx: int = clampi(day_n - 1, 0, weekdays.size() - 1)
	return "4月%d日  %s" % [13 + clampi(day_n, 1, 7), weekdays[idx]]

func _get_day_weather_and_schedule(day_n: int) -> Dictionary:
	match clampi(day_n, 1, 7):
		1: return {"weather": "阴 · 16°/12°", "temp": "14°", "schedule": "待办：早点回家陪林微"}
		2: return {"weather": "小雨 · 18°/13°", "temp": "16°", "schedule": "日程：10:30 星渊项目早会"}
		3: return {"weather": "多云 · 19°/14°", "temp": "17°", "schedule": "日程：14:20 清理公司杂物室"}
		4: return {"weather": "暴雨 · 15°/11°", "temp": "13°", "schedule": "日程：晚间沈曼私人晚宴"}
		5: return {"weather": "阴沉 · 16°/10°", "temp": "14°", "schedule": "日程：15:00 红玫瑰公馆拍摄"}
		6: return {"weather": "雾霾 · 17°/11°", "temp": "15°", "schedule": "日程：14:00 伊甸公馆交涉"}
		_: return {"weather": "雷暴 · 13°/9°", "temp": "11°", "schedule": "提醒：00:00 伊甸公馆赴约"}

func _get_unread_wechat_count() -> int:
	var count: int = 0 if _read_chats.has("00") else 1
	var exp_data = preload("res://scripts/data/ExplorationData.gd")
	for grp in StoryData.PHONE_CHATS.values():
		for entry: Dictionary in grp:
			var cn: String = str(entry.get("contact", ""))
			var pings: Array = exp_data.get_pings_for_contact(cn, GameState.current_day)
			for p: Dictionary in pings:
				if not GameState.has_phone_reply(str(p["id"])):
					count += 1
					break
	return count

func _update_pin_dots() -> void:
	for i: int in range(4):
		var sb: StyleBoxFlat = _pin_dots[i].get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.bg_color = Color(0.98, 0.99, 1.0, 1.0 if i < _pin_entered.length() else 0.0)

func _shake_pin_dots() -> void:
	if _pin_dots_box == null:
		return
	var orig_x: float = _pin_dots_box.position.x
	var tw := create_tween()
	tw.tween_property(_pin_dots_box, "position:x", orig_x - 10.0, 0.04)
	tw.tween_property(_pin_dots_box, "position:x", orig_x + 10.0, 0.05)
	tw.tween_property(_pin_dots_box, "position:x", orig_x - 6.0, 0.05)
	tw.tween_property(_pin_dots_box, "position:x", orig_x + 6.0, 0.04)
	tw.tween_property(_pin_dots_box, "position:x", orig_x, 0.04)

func _on_pin_key(k: String) -> void:
	AudioManager.play_sfx("interact")
	if k == "清除":
		_pin_entered = ""
	elif k == "删除":
		if _pin_entered.length() > 0:
			_pin_entered = _pin_entered.substr(0, _pin_entered.length() - 1)
	else:
		if _pin_entered.length() < 4:
			_pin_entered += k
	_update_pin_dots()
	if _pin_entered.length() == 4:
		if _pin_entered == StoryData.PHONE_PASSWORD:
			GameState.unlock_phone()
			phone_unlocked_now.emit()
			_active_app = "desktop"
			_refresh_view()
		else:
			AudioManager.play_sfx("relation_down")
			_pin_hint.text = "密码不正确"
			_shake_pin_dots()
			_pin_entered = ""
			_update_pin_dots()

func _clear_tab() -> void:
	for c: Node in _tab_content.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0

# ---- 使用 Shader 圆角裁切头像（零嵌套 clip_children，永不空白！） ----
func _make_avatar(name_str: String, sz: int = 44, unread_dot: bool = false) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if name_str == "00":
		var g := GlitchAvatar00.new()
		g.set_anchors_preset(Control.PRESET_FULL_RECT)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(g)
		var lb0 := Label.new()
		lb0.text = "00"
		lb0.set_anchors_preset(Control.PRESET_FULL_RECT)
		lb0.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb0.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb0.add_theme_font_size_override("font_size", int(sz * 0.40))
		lb0.add_theme_color_override("font_color", Color(0.98, 0.34, 0.38))
		lb0.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lb0)
	else:
		var tex: Texture2D = GameAssets.get_portrait_by_speaker(name_str)
		if tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mat := ShaderMaterial.new()
			mat.shader = _rounded_shader
			mat.set_shader_parameter("radius", 0.14)
			tr.material = mat
			holder.add_child(tr)
		else:
			var bg := Panel.new()
			bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.24, 0.30, 0.42)
			sb.set_corner_radius_all(6)
			bg.add_theme_stylebox_override("panel", sb)
			holder.add_child(bg)
			var lb := Label.new()
			lb.text = name_str.substr(0, 1)
			lb.set_anchors_preset(Control.PRESET_FULL_RECT)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lb.add_theme_font_size_override("font_size", int(sz * 0.42))
			lb.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
			lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(lb)

	if unread_dot:
		var dot := Panel.new()
		dot.position = Vector2(float(sz) - 7.0, -3.0)
		dot.size = Vector2(10, 10)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color(0.98, 0.24, 0.24, 1.0)
		dsb.set_corner_radius_all(5)
		dot.add_theme_stylebox_override("panel", dsb)
		holder.add_child(dot)

	return holder

func _render_active_app() -> void:
	_clear_tab()
	_chat_input_bar.visible = false
	_wechat_tab_bar.visible = false
	_header_right_icon.visible = false
	_btn_back.text = "‹ 桌面"

	match _active_app:
		"wechat":
			_render_wechat_app()
		"album":
			_lbl_header.text = "所有照片"
			_render_album()
		"news":
			_lbl_header.text = "江城头条"
			_render_news()
		"deaths":
			var d_cnt: int = GameState.get_death_count()
			_lbl_header.text = "死法画册" if d_cnt == 0 else ("死法画册 (%d)" % d_cnt)
			_render_deaths()
		"clues":
			var exp_data = preload("res://scripts/data/ExplorationData.gd")
			_lbl_header.text = "备忘录 (%d/%d)" % [GameState.get_clue_count(), exp_data.get_total_clues()]
			_render_clues()
		"moments":
			_lbl_header.text = "朋友圈"
			_render_moments()
		"loop":
			_lbl_header.text = "七日回溯"
			_render_loop()

# ==================== 1. 微信 APP ====================
func _render_wechat_app() -> void:
	if not _selected_chat.is_empty():
		_render_chat_detail(_selected_chat)
		return

	_wechat_tab_bar.visible = true
	_header_right_icon.visible = (_wechat_tab == "chats")
	for tid: String in _wechat_tab_buttons.keys():
		var active: bool = (tid == _wechat_tab)
		var col: Color = Color(0.03, 0.76, 0.38) if active else Color(0.56, 0.58, 0.62)
		var entry: Dictionary = _wechat_tab_buttons[tid]
		var ico: MiniIcon = entry["icon"]
		ico.icon_color = col
		ico.queue_redraw()
		var lb: Label = entry["label"]
		lb.add_theme_color_override("font_color", col)

	match _wechat_tab:
		"chats":
			var unread_n: int = _get_unread_wechat_count()
			_lbl_header.text = ("微信(%d)" % unread_n) if unread_n > 0 else "微信"
			_render_wechat_list()
		"contacts":
			_lbl_header.text = "通讯录"
			_render_wechat_contacts()
		"discover":
			_lbl_header.text = "发现"
			_render_wechat_discover()
		"me":
			_lbl_header.text = "我"
			_render_wechat_me()

func _render_wechat_list() -> void:
	# 微信搜索栏（纯矢量放大镜，无 Emoji）
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 10)
	sm.add_theme_constant_override("margin_right", 10)
	sm.add_theme_constant_override("margin_top", 4)
	sm.add_theme_constant_override("margin_bottom", 8)
	_tab_content.add_child(sm)

	var search := PanelContainer.new()
	var s_sb := StyleBoxFlat.new()
	s_sb.bg_color = Color(0.125, 0.128, 0.138, 1.0)
	s_sb.set_corner_radius_all(6)
	s_sb.content_margin_top = 6
	s_sb.content_margin_bottom = 6
	search.add_theme_stylebox_override("panel", s_sb)
	sm.add_child(search)

	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", 5)
	search.add_child(sh)

	var s_ico := MiniIcon.new()
	s_ico.kind = "search"
	s_ico.icon_color = Color(0.46, 0.48, 0.52)
	s_ico.custom_minimum_size = Vector2(14, 14)
	sh.add_child(s_ico)

	var sl := Label.new()
	sl.text = "搜索"
	sl.add_theme_font_size_override("font_size", 13)
	sl.add_theme_color_override("font_color", Color(0.46, 0.48, 0.52))
	sh.add_child(sl)

	# 置顶神秘联系人 00（含 5/15/27 死法收集里程碑隐藏密文）
	var c00 := {
		"contact": "00",
		"messages": StoryData.get_contact_00_milestone_logs(GameState.get_death_count(), GameState.max_day_reached)
	}
	_add_wechat_row(c00, true, not _read_chats.has("00"))

	var exp_data = preload("res://scripts/data/ExplorationData.gd")
	for grp_key: String in ["work", "family", "secret"]:
		var grp: Array = StoryData.PHONE_CHATS[grp_key]
		for entry: Dictionary in grp:
			var item := entry.duplicate(true)
			var cn: String = str(item.get("contact", ""))
			var has_unreplied: bool = false
			for p: Dictionary in exp_data.get_pings_for_contact(cn, GameState.current_day):
				if not GameState.has_phone_reply(str(p["id"])):
					has_unreplied = true
					break
			_add_wechat_row(item, false, has_unreplied)

func _add_wechat_row(entry: Dictionary, is_pinned: bool, has_unread: bool) -> void:
	var visible_msgs: Array = []
	for m: Dictionary in entry["messages"]:
		if not m.has("min_day") or GameState.current_day >= int(m["min_day"]):
			visible_msgs.append(m)
	if visible_msgs.is_empty():
		return
	var last_m: Dictionary = visible_msgs[visible_msgs.size() - 1]
	var cname: String = str(entry["contact"])

	var row_btn := Button.new()
	row_btn.flat = true
	row_btn.focus_mode = Control.FOCUS_NONE
	row_btn.custom_minimum_size = Vector2(0, 66)
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.115, 0.118, 0.128, 1.0) if is_pinned else Color(0.067, 0.067, 0.071, 1.0)
	row_btn.add_theme_stylebox_override("normal", r_sb)
	var r_sb_h := r_sb.duplicate() as StyleBoxFlat
	r_sb_h.bg_color = Color(0.15, 0.155, 0.17, 1.0)
	row_btn.add_theme_stylebox_override("hover", r_sb_h)
	row_btn.add_theme_stylebox_override("pressed", r_sb_h)
	row_btn.pressed.connect(func():
		AudioManager.play_sfx("interact")
		_read_chats[cname] = true
		_selected_chat = entry
		_render_active_app()
	)
	_tab_content.add_child(row_btn)

	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -14
	h.offset_top = 10
	h.offset_bottom = -10
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	row_btn.add_child(h)

	h.add_child(_make_avatar(cname, 46, has_unread))

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_theme_constant_override("separation", 4)
	h.add_child(mid)

	var top_r := HBoxContainer.new()
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_theme_constant_override("separation", 6)
	mid.add_child(top_r)

	var nm := Label.new()
	nm.text = cname
	nm.add_theme_font_size_override("font_size", 15)
	nm.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	top_r.add_child(nm)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(sp)

	var tm := Label.new()
	tm.text = str(last_m["time"])
	tm.add_theme_font_size_override("font_size", 13)
	tm.add_theme_color_override("font_color", Color(0.42, 0.44, 0.48))
	top_r.add_child(tm)

	var preview := Label.new()
	var pt: String = str(last_m["text"])
	preview.text = pt if pt.length() <= 17 else pt.substr(0, 17) + "…"
	preview.add_theme_font_size_override("font_size", 14)
	preview.add_theme_color_override("font_color", Color(0.52, 0.54, 0.58))
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(preview)

	# 微信标志性右缩进 1px 细分割线
	var div_wrap := MarginContainer.new()
	div_wrap.add_theme_constant_override("margin_left", 72)
	div_wrap.add_theme_constant_override("margin_right", 0)
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = Color(1.0, 1.0, 1.0, 0.065)
	div_wrap.add_child(div)
	_tab_content.add_child(div_wrap)

func _render_wechat_contacts() -> void:
	for pair: Array in [
		["工作号联系人", StoryData.PHONE_CHATS["work"]],
		["日常号联系人", StoryData.PHONE_CHATS["family"]],
		["隐身小号联系人", StoryData.PHONE_CHATS["secret"]]
	]:
		var sec := PanelContainer.new()
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0.10, 0.105, 0.115, 1.0)
		ssb.content_margin_left = 14
		ssb.content_margin_top = 4
		ssb.content_margin_bottom = 4
		sec.add_theme_stylebox_override("panel", ssb)
		var sl := Label.new()
		sl.text = str(pair[0])
		sl.add_theme_font_size_override("font_size", 13)
		sl.add_theme_color_override("font_color", Color(0.52, 0.55, 0.60))
		sec.add_child(sl)
		_tab_content.add_child(sec)

		for entry: Dictionary in pair[1]:
			var item := entry.duplicate(true)
			item["tag"] = str(pair[0]).substr(0, 3)
			item["tag_col"] = Color(0.60, 0.64, 0.72)
			var btn := Button.new()
			btn.flat = true
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(0, 54)
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Color(0.067, 0.067, 0.071, 1.0)
			btn.add_theme_stylebox_override("normal", bsb)
			var bsb_h := bsb.duplicate() as StyleBoxFlat
			bsb_h.bg_color = Color(0.14, 0.145, 0.16, 1.0)
			btn.add_theme_stylebox_override("hover", bsb_h)
			btn.pressed.connect(func():
				AudioManager.play_sfx("interact")
				_selected_chat = item
				_render_active_app()
			)
			_tab_content.add_child(btn)

			var h := HBoxContainer.new()
			h.set_anchors_preset(Control.PRESET_FULL_RECT)
			h.offset_left = 14
			h.offset_right = -14
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_theme_constant_override("separation", 12)
			btn.add_child(h)
			h.add_child(_make_avatar(str(entry["contact"]), 36, false))
			var lb := Label.new()
			lb.text = str(entry["contact"])
			lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lb.add_theme_font_size_override("font_size", 14)
			lb.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98))
			lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(lb)

func _render_wechat_discover() -> void:
	_add_wechat_menu_item("朋友圈 · 矛盾比对", "已戳穿 %d / 3 处时间线矛盾" % GameState.exposed_contradictions.size(), func(): _open_app("moments"))
	_add_wechat_menu_item("江城本地资讯", "查看今日新闻推送", func(): _open_app("news"))
	_add_wechat_menu_item("手机相册线索", "检视 04/14 镜面原图", func(): _open_app("album"))
	_add_wechat_menu_item("线索板档案", "已收录 %d 条真相线索" % GameState.get_clue_count(), func(): _open_app("clues"))
	_add_wechat_menu_item("死法画册档案", "已记录 %d / 27" % GameState.get_death_count(), func(): _open_app("deaths"))
	_add_wechat_menu_item("七日时间回溯", "跳转任意章节重新推理", func(): _open_app("loop"))

func _render_wechat_me() -> void:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.105, 0.108, 0.118, 1.0)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", sb)
	_tab_content.add_child(card)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	card.add_child(h)
	h.add_child(_make_avatar("陆沉", 56, false))

	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)

	var nm := Label.new()
	nm.text = "陆沉"
	nm.add_theme_font_size_override("font_size", 18)
	nm.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	v.add_child(nm)

	var wxid := Label.new()
	wxid.text = "微信号：luchen_design"
	wxid.add_theme_font_size_override("font_size", 12)
	wxid.add_theme_color_override("font_color", Color(0.55, 0.58, 0.64))
	v.add_child(wxid)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	_tab_content.add_child(sp)

	_add_wechat_menu_item("当前进度", "Day %d · 第 %d 次轮回" % [GameState.current_day, GameState.loop_count], func(): _open_app("loop"))
	_add_wechat_menu_item("死法画册", "%d / 27 已解锁" % GameState.get_death_count(), func(): _open_app("deaths"))

func _add_wechat_menu_item(title_txt: String, sub_txt: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.102, 0.112, 1.0)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.06)
	sb.border_width_bottom = 1
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.15, 0.155, 0.17, 1.0)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.pressed.connect(func():
		AudioManager.play_sfx("interact")
		cb.call()
	)
	_tab_content.add_child(btn)

	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -16
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(h)

	var l1 := Label.new()
	l1.text = title_txt
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 14)
	l1.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98))
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l1)

	var l2 := Label.new()
	l2.text = sub_txt + "  ›"
	l2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 12)
	l2.add_theme_color_override("font_color", Color(0.52, 0.56, 0.62))
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l2)

# ---- 微信二级界面：独立聊天窗口 ----
func _render_chat_detail(entry: Dictionary) -> void:
	var cname: String = str(entry["contact"])
	_lbl_header.text = cname
	_btn_back.text = "‹ 微信"
	_wechat_tab_bar.visible = false
	_chat_input_bar.visible = true

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 12)
	_tab_content.add_child(pad)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	pad.add_child(cv)

	for m: Dictionary in entry["messages"]:
		if m.has("min_day") and GameState.current_day < int(m["min_day"]):
			continue
		var t_lbl := Label.new()
		t_lbl.text = str(m["time"])
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.add_theme_color_override("font_color", Color(0.45, 0.47, 0.52))
		cv.add_child(t_lbl)

		var sender: String = str(m["sender"])
		var is_me: bool = (sender == "我" or sender == "陆沉")

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END if is_me else BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 8)
		cv.add_child(row)

		var bub := PanelContainer.new()
		var b_sb := StyleBoxFlat.new()
		b_sb.bg_color = Color(0.17, 0.65, 0.35, 1.0) if is_me else Color(0.175, 0.178, 0.195, 1.0)
		b_sb.corner_radius_top_left = 10 if is_me else 3
		b_sb.corner_radius_top_right = 3 if is_me else 10
		b_sb.corner_radius_bottom_left = 10
		b_sb.corner_radius_bottom_right = 10
		b_sb.content_margin_left = 11
		b_sb.content_margin_right = 11
		b_sb.content_margin_top = 8
		b_sb.content_margin_bottom = 8
		bub.add_theme_stylebox_override("panel", b_sb)

		var txt: String = str(m["text"])
		var ml := Label.new()
		ml.text = txt
		ml.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		ml.custom_minimum_size = Vector2(minf(216.0, maxf(44.0, float(txt.length()) * 15.0)), 0)
		ml.add_theme_font_size_override("font_size", 15)
		ml.add_theme_color_override("font_color", Color(0.05, 0.11, 0.07) if is_me else Color(0.93, 0.94, 0.97))
		bub.add_child(ml)

		if is_me:
			row.add_child(bub)
			row.add_child(_make_avatar("陆沉", 36, false))
		else:
			row.add_child(_make_avatar(cname, 36, false))
			row.add_child(bub)

	# 实时查岗来信与可交互回复分支（选择不同回复会立刻改变女主态度！）
	var exp_data = preload("res://scripts/data/ExplorationData.gd")
	var pings: Array = exp_data.get_pings_for_contact(cname, GameState.current_day)
	for ping: Dictionary in pings:
		var pid: String = str(ping["id"])
		var t_live := Label.new()
		t_live.text = "%s · 新消息" % _get_date_str(int(ping.get("day", 1)))
		t_live.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_live.add_theme_font_size_override("font_size", 12)
		t_live.add_theme_color_override("font_color", Color(0.46, 0.49, 0.54))
		cv.add_child(t_live)

		_append_chat_bubble(cv, cname, str(ping["preview"]), false)

		var choices: Array = ping.get("choices", [])
		if GameState.has_phone_reply(pid):
			var idx: int = clampi(GameState.get_phone_reply(pid), 0, choices.size() - 1)
			var ch: Dictionary = choices[idx]
			_append_chat_bubble(cv, "陆沉", str(ch["player_text"]), true)
			_append_chat_bubble(cv, cname, str(ch["npc_reply"]), false)
		else:
			var reply_box := PanelContainer.new()
			var rsb := StyleBoxFlat.new()
			rsb.bg_color = Color(0.09, 0.11, 0.15, 0.96)
			rsb.border_color = Color(0.88, 0.76, 0.50, 0.45)
			rsb.set_border_width_all(1)
			rsb.set_corner_radius_all(10)
			rsb.content_margin_left = 10
			rsb.content_margin_right = 10
			rsb.content_margin_top = 8
			rsb.content_margin_bottom = 8
			reply_box.add_theme_stylebox_override("panel", rsb)
			cv.add_child(reply_box)

			var rv := VBoxContainer.new()
			rv.add_theme_constant_override("separation", 6)
			reply_box.add_child(rv)

			var rh := Label.new()
			rh.text = "快捷回复"
			rh.add_theme_font_size_override("font_size", 12)
			rh.add_theme_color_override("font_color", Color(0.72, 0.76, 0.82))
			rv.add_child(rh)

			for ci: int in range(choices.size()):
				var ch_d: Dictionary = choices[ci]
				var rb := Button.new()
				rb.text = str(ch_d["label"])
				rb.focus_mode = Control.FOCUS_NONE
				rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				rb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
				rb.add_theme_font_size_override("font_size", 14)
				rb.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98))
				var bsb := StyleBoxFlat.new()
				bsb.bg_color = Color(0.14, 0.17, 0.22, 1.0)
				bsb.border_color = Color(0.76, 0.80, 0.88, 0.35)
				bsb.set_border_width_all(1)
				bsb.set_corner_radius_all(8)
				bsb.content_margin_left = 10
				bsb.content_margin_right = 10
				bsb.content_margin_top = 7
				bsb.content_margin_bottom = 7
				rb.add_theme_stylebox_override("normal", bsb)
				var bsb_h := bsb.duplicate() as StyleBoxFlat
				bsb_h.bg_color = Color(0.20, 0.24, 0.32, 1.0)
				bsb_h.border_color = Color(0.94, 0.84, 0.56, 0.85)
				rb.add_theme_stylebox_override("hover", bsb_h)
				var cap_pid: String = pid
				var cap_idx: int = ci
				var cap_sender: String = str(ping["sender"])
				var cap_fb: String = str(ch_d["feedback"])
				var cap_pos: bool = bool(ch_d["positive"])
				rb.pressed.connect(func():
					AudioManager.play_sfx("interact")
					GameState.record_phone_reply(cap_pid, cap_idx)
					phone_reply_feedback.emit(cap_sender, cap_fb, cap_pos)
					_render_active_app()
				)
				rv.add_child(rb)

func _append_chat_bubble(parent: VBoxContainer, avatar_name: String, txt: String, is_me: bool) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END if is_me else BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var bub := PanelContainer.new()
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.17, 0.65, 0.35, 1.0) if is_me else Color(0.175, 0.178, 0.195, 1.0)
	b_sb.corner_radius_top_left = 10 if is_me else 3
	b_sb.corner_radius_top_right = 3 if is_me else 10
	b_sb.corner_radius_bottom_left = 10
	b_sb.corner_radius_bottom_right = 10
	b_sb.content_margin_left = 11
	b_sb.content_margin_right = 11
	b_sb.content_margin_top = 8
	b_sb.content_margin_bottom = 8
	bub.add_theme_stylebox_override("panel", b_sb)
	var ml := Label.new()
	ml.text = txt
	ml.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	ml.custom_minimum_size = Vector2(minf(216.0, maxf(44.0, float(txt.length()) * 14.0)), 0)
	ml.add_theme_font_size_override("font_size", 13)
	ml.add_theme_color_override("font_color", Color(0.05, 0.11, 0.07) if is_me else Color(0.93, 0.94, 0.97))
	bub.add_child(ml)
	if is_me:
		row.add_child(bub)
		row.add_child(_make_avatar("陆沉", 36, false))
	else:
		row.add_child(_make_avatar(avatar_name, 36, false))
		row.add_child(bub)

func _render_moments() -> void:
	var exp_data = preload("res://scripts/data/ExplorationData.gd")
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 14)
	_tab_content.add_child(m)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	m.add_child(mv)

	_add_app_card(mv, "动态时间线", "留意同一时间点发出的不同动态，发现可疑矛盾可随时记入备忘录。", Color(0.94, 0.84, 0.56))

	for item: Dictionary in exp_data.MOMENTS_CONTRADICTIONS:
		var cid: String = str(item["id"])
		var exposed: bool = GameState.has_contradiction(cid)
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.10, 0.11, 0.14, 0.98)
		csb.border_color = Color(0.45, 0.90, 0.65, 0.65) if exposed else Color(0.86, 0.74, 0.48, 0.28)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(12)
		csb.content_margin_left = 12
		csb.content_margin_right = 12
		csb.content_margin_top = 10
		csb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", csb)
		mv.add_child(card)

		var cv2 := VBoxContainer.new()
		cv2.add_theme_constant_override("separation", 6)
		card.add_child(cv2)

		var lt := Label.new()
		lt.text = ("✓ " if exposed else "● ") + str(item["title"])
		lt.add_theme_font_size_override("font_size", 14)
		lt.add_theme_color_override("font_color", Color(0.48, 0.92, 0.68) if exposed else Color(0.95, 0.86, 0.62))
		cv2.add_child(lt)

		var la := Label.new()
		la.text = "%s · %s\n%s" % [str(item["post_a_author"]), str(item["post_a_time"]), str(item["post_a_text"])]
		la.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		la.add_theme_font_size_override("font_size", 12)
		la.add_theme_color_override("font_color", Color(0.84, 0.86, 0.90))
		cv2.add_child(la)

		var lb := Label.new()
		lb.text = "%s · %s\n%s" % [str(item["post_b_author"]), str(item["post_b_time"]), str(item["post_b_text"])]
		lb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		lb.add_theme_font_size_override("font_size", 12)
		lb.add_theme_color_override("font_color", Color(0.84, 0.86, 0.90))
		cv2.add_child(lb)

		if exposed:
			var ld := Label.new()
			ld.text = "【已记入备忘录】" + str(item["deduction"])
			ld.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			ld.add_theme_font_size_override("font_size", 12)
			ld.add_theme_color_override("font_color", Color(0.56, 0.92, 0.72))
			cv2.add_child(ld)
		else:
			var btn := Button.new()
			btn.text = "标记时间线矛盾 → 记入备忘录"
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 12)
			btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Color(0.15, 0.18, 0.24, 1.0)
			bsb.border_color = Color(0.90, 0.78, 0.50, 0.70)
			bsb.set_border_width_all(1)
			bsb.set_corner_radius_all(8)
			bsb.content_margin_top = 6
			bsb.content_margin_bottom = 6
			btn.add_theme_stylebox_override("normal", bsb)
			var cap_item: Dictionary = item
			btn.pressed.connect(func():
				AudioManager.play_sfx("relation_up")
				GameState.expose_contradiction(str(cap_item["id"]))
				GameState.add_clue(str(cap_item["id"]), int(cap_item["day"]), "【时间线疑点】" + str(cap_item["title"]), str(cap_item["deduction"]), str(cap_item["heroine"]))
				phone_reply_feedback.emit(str(cap_item["heroine"]), "已将时间线疑点记入备忘录", true)
				_render_active_app()
			)
			cv2.add_child(btn)

# ==================== 2. 相册 APP ====================
func _render_album() -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 12)
	_tab_content.add_child(pad)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 10)
	pad.add_child(av)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(0, 244)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex: Texture2D = GameAssets.get_ui("photo_0414_zoom.jpg" if _photo_zoomed else "photo_0414.jpg")
	if tex:
		tr.texture = tex
	var mat := ShaderMaterial.new()
	mat.shader = _rounded_shader
	mat.set_shader_parameter("radius", 0.05)
	tr.material = mat
	av.add_child(tr)

	var exif := PanelContainer.new()
	var esb := StyleBoxFlat.new()
	esb.bg_color = Color(0.09, 0.095, 0.11, 1.0)
	esb.set_corner_radius_all(8)
	esb.content_margin_left = 10
	esb.content_margin_right = 10
	esb.content_margin_top = 6
	esb.content_margin_bottom = 6
	exif.add_theme_stylebox_override("panel", esb)
	var el := Label.new()
	el.text = "IMG_0414.JPG · 2026/04/14 00:00 · 3.4 MB · f/1.8"
	el.add_theme_font_size_override("font_size", 11)
	el.add_theme_color_override("font_color", Color(0.55, 0.58, 0.64))
	exif.add_child(el)
	av.add_child(exif)

	if not _photo_zoomed:
		_add_app_card(av, "2026年4月14日  00:00 · 伊甸公馆", "空椅右侧的金边立镜里，似乎映出了一只举着手机的手臂。", Color(0.95, 0.84, 0.56))
		var zbtn := Button.new()
		zbtn.text = "放大检视镜面边缘"
		zbtn.focus_mode = Control.FOCUS_NONE
		zbtn.custom_minimum_size = Vector2(0, 42)
		var zsb := StyleBoxFlat.new()
		zsb.bg_color = Color(0.14, 0.19, 0.27, 1.0)
		zsb.border_color = Color(0.95, 0.84, 0.54, 0.65)
		zsb.set_border_width_all(1)
		zsb.set_corner_radius_all(12)
		zbtn.add_theme_stylebox_override("normal", zsb)
		zbtn.pressed.connect(func():
			AudioManager.play_sfx("interact")
			_photo_zoomed = true
			GameState.clue_0414_photo = true
			GameState.save_meta()
			_render_active_app()
		)
		av.add_child(zbtn)
	else:
		_add_app_card(av, "局部放大 · 镜中人影", "拍摄者穿着与你今天同款的深蓝西装与白袖口，镜面里却照不出脸。", Color(0.98, 0.68, 0.42))
		var rbtn := Button.new()
		rbtn.text = "恢复原图"
		rbtn.flat = true
		rbtn.focus_mode = Control.FOCUS_NONE
		rbtn.add_theme_color_override("font_color", Color(0.56, 0.78, 0.98))
		rbtn.pressed.connect(func():
			AudioManager.play_sfx("interact")
			_photo_zoomed = false
			_render_active_app()
		)
		av.add_child(rbtn)

# ==================== 3. 资讯 APP ====================
func _render_news() -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 8)
	_tab_content.add_child(pad)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 8)
	pad.add_child(nv)

	var items: Array = StoryData.get_news_for_day(GameState.current_day, GameState.sutang_saved_truck, GameState.qinghuan_found_usb)
	if items.is_empty():
		_add_app_card(nv, "今日暂无新推送", "推进日程后将自动同步江城最新快讯。", Color(0.66, 0.70, 0.78))
	for it: Dictionary in items:
		_add_app_card(nv, "江城快讯 · " + str(it["day"]), str(it["title"]), Color(0.96, 0.78, 0.48))

# ==================== 4. 死法画册 APP ====================
func _render_deaths() -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 8)
	_tab_content.add_child(pad)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	pad.add_child(dv)

	if GameState.get_death_count() >= 27:
		_add_app_card(dv, "末页隐藏", "画册最后一页，出现了一幅空白的自画像。", Color(0.98, 0.86, 0.50))
	for i: int in range(1, 28):
		var d: Dictionary = StoryData.DEATHS[i]
		if GameState.discovered_deaths.has(str(i)):
			_add_app_card(dv, "#%02d %s · Day %d" % [i, d["name"], d["day"]], "%s\n%s" % [d["comment"], d["deja_vu"]], Color(0.94, 0.80, 0.60))
		else:
			var l := Label.new()
			l.text = "  #%02d   ？？？  ·  Day %d" % [i, d["day"]]
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color(0.42, 0.45, 0.52))
			dv.add_child(l)

# ==================== 5. 七日因果节点图（时间回溯 APP） ====================
func _render_loop() -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 14)
	_tab_content.add_child(pad)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	pad.add_child(lv)

	# 顶部轮回总览 + 6位女主和解状态徽章
	var forgiven := GameState.get_forgiven_heroines()
	_add_app_card(
		lv,
		"第 %d 次轮回 · 死法 %d/27 · 结局 %d/7" % [GameState.loop_count, GameState.get_death_count(), GameState.discovered_endings.size()],
		"点击任意场景节点直接跳回该处补刷死法与分支（不需重打整天）。",
		Color(0.95, 0.82, 0.54)
	)

	# 六位女主和解状态胶囊行
	var h_grid := GridContainer.new()
	h_grid.columns = 3
	h_grid.add_theme_constant_override("h_separation", 6)
	h_grid.add_theme_constant_override("v_separation", 6)
	lv.add_child(h_grid)
	for h_name: String in ["林微", "夏小满", "纪绯", "许清欢", "苏棠", "沈曼"]:
		var ok := forgiven.has(h_name)
		var badge := Label.new()
		badge.text = ("✓ " if ok else "○ ") + h_name
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", Color(0.45, 0.94, 0.66) if ok else Color(0.62, 0.66, 0.74))
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.10, 0.22, 0.16, 0.85) if ok else Color(0.12, 0.13, 0.16, 0.90)
		bsb.border_color = Color(0.42, 0.88, 0.60, 0.65) if ok else Color(0.32, 0.35, 0.42, 0.40)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(8)
		bsb.content_margin_top = 4
		bsb.content_margin_bottom = 4
		badge.add_theme_stylebox_override("normal", bsb)
		h_grid.add_child(badge)

	# 七日因果节点卡片
	for d_info: Dictionary in StoryData.FLOWCHART_DAYS:
		var day_n: int = int(d_info["day"])
		var deaths_arr: Array = d_info["deaths"]
		var got_d := 0
		var dots := ""
		for did in deaths_arr:
			if GameState.discovered_deaths.has(str(did)):
				got_d += 1
				dots += "● "
			else:
				dots += "○ "

		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.11, 0.12, 0.15, 0.96)
		csb.border_color = Color(0.45, 0.90, 0.62, 0.42) if got_d == deaths_arr.size() else Color(0.86, 0.74, 0.48, 0.28)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(12)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 8
		csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		lv.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var head := HBoxContainer.new()
		cv.add_child(head)
		var lt := Label.new()
		lt.text = str(d_info["title"])
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_theme_font_size_override("font_size", 13)
		lt.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62))
		head.add_child(lt)

		var ld := Label.new()
		ld.text = "死法 %d/%d %s" % [got_d, deaths_arr.size(), dots.strip_edges()]
		ld.add_theme_font_size_override("font_size", 11)
		ld.add_theme_color_override("font_color", Color(0.45, 0.92, 0.64) if got_d == deaths_arr.size() else Color(0.88, 0.46, 0.46))
		head.add_child(ld)

		var st_grid := GridContainer.new()
		st_grid.columns = 2
		st_grid.add_theme_constant_override("h_separation", 6)
		st_grid.add_theme_constant_override("v_separation", 6)
		cv.add_child(st_grid)

		for st_pair in d_info["stages"]:
			var st_id: String = str(st_pair[0])
			var st_lbl: String = str(st_pair[1])
			var b := Button.new()
			b.text = "▸ " + st_lbl
			b.focus_mode = Control.FOCUS_NONE
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 32)
			b.add_theme_font_size_override("font_size", 12)
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Color(0.15, 0.17, 0.22, 1.0)
			bsb.border_color = Color(0.72, 0.78, 0.88, 0.28)
			bsb.set_border_width_all(1)
			bsb.set_corner_radius_all(8)
			b.add_theme_stylebox_override("normal", bsb)
			var bsb_h := bsb.duplicate() as StyleBoxFlat
			bsb_h.bg_color = Color(0.22, 0.25, 0.32, 1.0)
			bsb_h.border_color = Color(0.95, 0.82, 0.50, 0.75)
			b.add_theme_stylebox_override("hover", bsb_h)
			b.pressed.connect(func():
				AudioManager.play_sfx("interact")
				visible = false
				stage_jump_requested.emit(st_id, day_n)
			)
			st_grid.add_child(b)

func _get_balanced_hint(day_n: int) -> String:
	var has_deaths: bool = GameState.get_death_count() > 0
	match clampi(day_n, 1, 7):
		1: return "林微关灯回眸的那几秒很关键——装睡只会让她觉得你和从前一样冷漠。" if has_deaths else "多留意屋里反常的细节，尤其是她临走前回头的瞬间。"
		2: return "原主常用一个反复出现的 4 位日期当密码；陌生人递来的饮品与路边来车都要留个心眼。" if has_deaths else "手机里的聊天记录和照片藏着原主的过去，出门后多留意马路和身后的动静。"
		3: return "漆黑房间先开手电，别徒手去碰不稳的重物；遇到危急情况，坦诚往往比敷衍更安全。" if has_deaths else "在黑暗空间里先找顺手的工具探路，回家后别试图用谎言搪塞。"
		4: return "苏棠电脑的密码和桌上的日期有关；沈曼豪宅里别轻信递到嘴边的茶水，旧楼断电记得开手电。" if has_deaths else "办公桌上的便签与日期值得推敲，晚上的应酬要时刻保持清醒。"
		5: return "红玫瑰地下室别慌乱逃跑；午夜家里有几处反光面，先请林微帮忙分担，再趁时间归零前全部遮严。" if has_deaths else "面对极端威胁时稳住心神，午夜前后尽量别让自己直视任何反光物。"
		6: return "去伊甸公馆别孤身一人；白瑾最忌讳的东西就摆在套房桌边，而不是她递给你的那条项圈。" if has_deaths else "孤身谈判极易落入圈套，进入套房后先环顾四周陈设再做决定。"
		_: return "还清旧债、向知夏说清当年真相，能换来终局时稳住锁链的援手。" if has_deaths else "未了的旧债和压在心底的真相，都将在今晚零点前给出答案。"

func _render_clues() -> void:
	var exp_data = preload("res://scripts/data/ExplorationData.gd")
	var total_clues: int = exp_data.get_total_clues()
	var found_count: int = GameState.get_clue_count()
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 14)
	_tab_content.add_child(m)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	m.add_child(cv)

	# 可选折叠式「卡关直觉」提示卡：默认折叠不剧透，需要时手动点开
	var hint_btn := Button.new()
	hint_btn.text = "▾ 收起今日直觉提示" if _hint_expanded else "▸ 卡关直觉（点此查看今日提示）"
	hint_btn.focus_mode = Control.FOCUS_NONE
	hint_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_btn.add_theme_font_size_override("font_size", 13)
	hint_btn.add_theme_color_override("font_color", Color(0.95, 0.85, 0.56))
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.14, 0.13, 0.10, 0.96)
	hsb.border_color = Color(0.95, 0.82, 0.45, 0.42)
	hsb.set_border_width_all(1)
	hsb.set_corner_radius_all(10)
	hsb.content_margin_left = 12
	hsb.content_margin_right = 12
	hsb.content_margin_top = 8
	hsb.content_margin_bottom = 8
	hint_btn.add_theme_stylebox_override("normal", hsb)
	hint_btn.pressed.connect(func():
		AudioManager.play_sfx("interact")
		_hint_expanded = not _hint_expanded
		_render_active_app()
	)
	cv.add_child(hint_btn)

	if _hint_expanded:
		_add_app_card(cv, "第 %d 日 · 直觉备忘" % GameState.current_day, _get_balanced_hint(GameState.current_day), Color(0.95, 0.84, 0.54))

	_add_app_card(cv, "随手笔记：%d / %d" % [found_count, total_clues], "在场景里留心反常的物件与字迹，随手记下的细节往往能拼出真相。", Color(0.78, 0.82, 0.90))

	if found_count == 0:
		_add_app_card(cv, "暂无记录", "房间、办公室与街头都有值得留意的地方，靠近可疑物件即可查看并记入此处。", Color(0.65, 0.70, 0.78))
		return

	var items: Array = []
	for cid: String in GameState.discovered_clues.keys():
		var entry: Dictionary = GameState.discovered_clues[cid]
		items.append(entry)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("day", 1)) < int(b.get("day", 1))
	)
	for entry: Dictionary in items:
		var d_num: int = int(entry.get("day", 1))
		var hero: String = str(entry.get("heroine", "未知"))
		var ttl: String = "DAY %d · [%s] %s" % [d_num, hero, str(entry.get("title", ""))]
		_add_app_card(cv, ttl, str(entry.get("detail", "")), Color(0.56, 0.90, 0.72))

func _add_app_card(parent: VBoxContainer, title_txt: String, body_txt: String, accent: Color) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.115, 0.12, 0.135, 1.0)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var lt := Label.new()
	lt.text = title_txt
	lt.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	lt.add_theme_font_size_override("font_size", 14)
	lt.add_theme_color_override("font_color", accent)
	v.add_child(lt)
	if body_txt != "":
		var lb := Label.new()
		lb.text = body_txt
		lb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		lb.add_theme_font_size_override("font_size", 13)
		lb.add_theme_color_override("font_color", Color(0.84, 0.86, 0.90))
		v.add_child(lb)
	parent.add_child(p)
