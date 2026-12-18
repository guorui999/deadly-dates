class_name CityMapOverlay
extends Control

signal location_selected(loc_id: String)
signal map_closed

# 全城 12 处核心场景 + 终局隐藏深渊（每解锁一处即点亮；关键剧情时仅亮起目标地点，点击进入）
const LOCATIONS: Array[Dictionary] = [
	{"id": "apartment_1402",   "name": "云景公馆 1402",   "sub": "陆沉与林微的家",       "grid": Vector2i(0, 0)},
	{"id": "elevator",         "name": "云景公寓电梯",     "sub": "清晨出门必经之处",     "grid": Vector2i(1, 0)},
	{"id": "street_zebra",     "name": "斑马线 & 天桥口",  "sub": "车流密集的主干道",     "grid": Vector2i(2, 0)},
	{"id": "office_starabyss", "name": "星渊互动办公层",   "sub": "设计组 · 录音棚",      "grid": Vector2i(3, 0)},

	{"id": "hotel_alley",      "name": "旅店门口 & 后巷",  "sub": "雨夜霓虹街角",         "grid": Vector2i(0, 1)},
	{"id": "storage_room",     "name": "走廊尽头杂物室",   "sub": "星渊互动旧档案间",     "grid": Vector2i(1, 1)},
	{"id": "shenman_villa",    "name": "沈曼独栋豪宅",     "sub": "半山私邸 · 泳池",      "grid": Vector2i(2, 1)},
	{"id": "rainy_school",     "name": "旧教学楼档案室",   "sub": "停电的暴雨校园",       "grid": Vector2i(3, 1)},

	{"id": "red_rose_manor",   "name": "红玫瑰废弃公馆",   "sub": "荒废片场 · 地下室",    "grid": Vector2i(0, 2)},
	{"id": "eden_aesthetics",  "name": "伊甸美学公馆",     "sub": "四楼 VIP 纯白套房",    "grid": Vector2i(1, 2)},
	{"id": "shabby_hotel",     "name": "小巷破旧旅馆",     "sub": "城南老街尽头",         "grid": Vector2i(2, 2)},
	{"id": "old_rental",       "name": "老旧出租屋",       "sub": "终局前夜的落脚点",     "grid": Vector2i(3, 2)}
]

# 城市道路连线（增强地图网络感）
const ROAD_EDGES: Array[Array] = [
	["apartment_1402", "elevator"],
	["elevator", "street_zebra"],
	["street_zebra", "office_starabyss"],
	["office_starabyss", "storage_room"],
	["street_zebra", "hotel_alley"],
	["office_starabyss", "shenman_villa"],
	["shenman_villa", "rainy_school"],
	["rainy_school", "red_rose_manor"],
	["office_starabyss", "eden_aesthetics"],
	["eden_aesthetics", "shabby_hotel"],
	["shabby_hotel", "old_rental"],
	["apartment_1402", "hotel_alley"]
]

var is_open: bool = false
var _travel_mode: bool = false
var _current_loc_id: String = "apartment_1402"
var _required_loc_id: String = ""
var _newly_unlocked_id: String = ""
var _pulse_time: float = 0.0

var _road_layer: Control
var _lbl_header: Label
var _lbl_status: Label
var _lbl_bridge: Label
var _btn_close: Button
var _cards: Dictionary = {} # loc_id -> Dictionary{panel, btn, thumb, title, badge, center}

class RoadCanvas extends Control:
	var owner_map: CityMapOverlay = null
	func _draw() -> void:
		if owner_map == null:
			return
		owner_map._draw_city_roads(self)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = GameState.ui_theme
	visible = false
	_build_ui()

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	if _road_layer:
		_road_layer.queue_redraw()
	if _travel_mode and _required_loc_id != "" and _cards.has(_required_loc_id):
		var c: Dictionary = _cards[_required_loc_id]
		var glow: float = 0.55 + 0.45 * sin(_pulse_time * 4.5)
		var sb: StyleBoxFlat = c["panel"].get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = Color(0.98, 0.86, 0.54, 0.65 + 0.35 * glow)
			sb.shadow_color = Color(0.95, 0.78, 0.40, 0.25 + 0.30 * glow)
			sb.shadow_size = int(12 + 10 * glow)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		if not _travel_mode and (event.keycode == KEY_ESCAPE or event.keycode == KEY_M):
			close_map()
			get_viewport().set_input_as_handled()
		elif _travel_mode and _required_loc_id != "" and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
			_on_card_pressed(_required_loc_id)
			get_viewport().set_input_as_handled()

func _build_ui() -> void:
	# 深邃雨夜城市底图
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.035, 0.042, 0.062, 0.96)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	# 城市路网连线层
	var rc := RoadCanvas.new()
	rc.owner_map = self
	rc.set_anchors_preset(Control.PRESET_FULL_RECT)
	rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rc)
	_road_layer = rc

	# 顶部信息栏（适配 720px 竖屏宽度）
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 20
	top_bar.offset_right = -20
	top_bar.offset_top = 18
	top_bar.offset_bottom = 92
	var tb_sb := StyleBoxFlat.new()
	tb_sb.bg_color = Color(0.06, 0.075, 0.11, 0.90)
	tb_sb.border_color = Color(0.88, 0.76, 0.50, 0.55)
	tb_sb.border_width_bottom = 2
	tb_sb.set_corner_radius_all(10)
	tb_sb.content_margin_left = 20
	tb_sb.content_margin_right = 18
	tb_sb.content_margin_top = 10
	tb_sb.content_margin_bottom = 10
	top_bar.add_theme_stylebox_override("panel", tb_sb)
	add_child(top_bar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 16)
	top_bar.add_child(th)

	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	th.add_child(tv)

	_lbl_header = Label.new()
	_lbl_header.add_theme_font_size_override("font_size", 24)
	_lbl_header.add_theme_color_override("font_color", Color(0.96, 0.87, 0.64))
	tv.add_child(_lbl_header)

	_lbl_bridge = Label.new()
	_lbl_bridge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_bridge.add_theme_font_size_override("font_size", 16)
	_lbl_bridge.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88))
	tv.add_child(_lbl_bridge)

	_lbl_status = Label.new()
	_lbl_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_status.add_theme_font_size_override("font_size", 17)
	_lbl_status.add_theme_color_override("font_color", Color(0.94, 0.82, 0.54))
	th.add_child(_lbl_status)

	_btn_close = Button.new()
	_btn_close.text = "返回"
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.custom_minimum_size = Vector2(104, 46)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.11, 0.13, 0.18, 0.92)
	cb.border_color = Color(0.84, 0.74, 0.52, 0.65)
	cb.set_border_width_all(1)
	cb.set_corner_radius_all(10)
	_btn_close.add_theme_stylebox_override("normal", cb)
	var cb_h := cb.duplicate() as StyleBoxFlat
	cb_h.bg_color = Color(0.18, 0.21, 0.28, 0.96)
	_btn_close.add_theme_stylebox_override("hover", cb_h)
	_btn_close.add_theme_font_size_override("font_size", 18)
	_btn_close.pressed.connect(close_map)
	th.add_child(_btn_close)

	# 2 列大卡片滚动网格（手机竖屏清晰大字、易点击不拥挤）
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 20
	scroll.offset_right = -20
	scroll.offset_top = 114
	scroll.offset_bottom = -20
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)

	for loc in LOCATIONS:
		var loc_id: String = str(loc["id"])

		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.custom_minimum_size = Vector2(0, 214)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.085, 0.12, 0.95)
		sb.border_color = Color(0.28, 0.31, 0.38, 0.65)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		panel.add_theme_stylebox_override("panel", sb)
		grid.add_child(panel)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(vb)

		var thumb_box := Control.new()
		thumb_box.custom_minimum_size = Vector2(0, 122.0)
		thumb_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		thumb_box.clip_contents = true
		thumb_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(thumb_box)

		var thumb := TextureRect.new()
		thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.texture = GameAssets.get_bg(loc_id)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_box.add_child(thumb)

		var lock_veil := ColorRect.new()
		lock_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_veil.color = Color(0.02, 0.025, 0.04, 0.72)
		lock_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_box.add_child(lock_veil)

		var badge_bg := PanelContainer.new()
		badge_bg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge_bg.offset_left = -126
		badge_bg.offset_right = -6
		badge_bg.offset_top = 6
		badge_bg.offset_bottom = 34
		badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var b_sb := StyleBoxFlat.new()
		b_sb.bg_color = Color(0.04, 0.05, 0.08, 0.86)
		b_sb.set_corner_radius_all(8)
		b_sb.content_margin_left = 8
		b_sb.content_margin_right = 8
		b_sb.content_margin_top = 2
		b_sb.content_margin_bottom = 2
		badge_bg.add_theme_stylebox_override("panel", b_sb)
		thumb_box.add_child(badge_bg)

		var badge := Label.new()
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 15)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_bg.add_child(badge)

		var info_h := HBoxContainer.new()
		info_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(info_h)

		var title := Label.new()
		title.text = str(loc["name"])
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.add_theme_font_size_override("font_size", 20)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_h.add_child(title)

		var sub := Label.new()
		sub.text = str(loc["sub"])
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.add_theme_font_size_override("font_size", 15)
		sub.add_theme_color_override("font_color", Color(0.68, 0.72, 0.80))
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(sub)

		# 覆盖整张卡片的透明点击按钮
		var btn := Button.new()
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.focus_mode = Control.FOCUS_NONE
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("disabled", empty_sb)
		var hover_sb := StyleBoxFlat.new()
		hover_sb.bg_color = Color(0.96, 0.86, 0.56, 0.12)
		hover_sb.set_corner_radius_all(10)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		btn.pressed.connect(_on_card_pressed.bind(loc_id))
		panel.add_child(btn)

		_cards[loc_id] = {
			"panel": panel,
			"btn": btn,
			"thumb": thumb,
			"veil": lock_veil,
			"title": title,
			"sub": sub,
			"badge": badge
		}

func open_browse(current_loc_id: String) -> void:
	_travel_mode = false
	_current_loc_id = current_loc_id
	_required_loc_id = ""
	_newly_unlocked_id = ""
	_refresh_cards("DAY %d · %s | 城市全览地图" % [GameState.current_day, GameState.current_time_label], "已探索的地点均已点亮，未踏足区域保持暗影。")
	visible = true
	is_open = true
	AudioManager.play_sfx("interact")

func open_travel(current_loc_id: String, target_loc_id: String, header_time: String, bridge_text: String, is_newly_unlocked: bool = false) -> void:
	_travel_mode = true
	_current_loc_id = current_loc_id
	_required_loc_id = target_loc_id
	_newly_unlocked_id = target_loc_id if is_newly_unlocked else ""
	_refresh_cards("%s | 前往下一地点" % header_time, bridge_text)
	visible = true
	is_open = true
	AudioManager.play_sfx("unlock" if is_newly_unlocked else "interact")

	# 无头自动化测试自动点击亮起目标，保证全流程测试畅通
	if DisplayServer.get_name() == "headless":
		call_deferred("_auto_pick_headless", target_loc_id)

func _auto_pick_headless(target_loc_id: String) -> void:
	if visible and _travel_mode and _required_loc_id == target_loc_id:
		_on_card_pressed(target_loc_id)

func close_map() -> void:
	if _travel_mode:
		return
	visible = false
	is_open = false
	map_closed.emit()

func _refresh_cards(header: String, bridge: String) -> void:
	_lbl_header.text = header
	_lbl_bridge.text = bridge
	_btn_close.visible = not _travel_mode

	var unlocked_cnt: int = 0
	for loc in LOCATIONS:
		if GameState.is_location_unlocked(str(loc["id"])):
			unlocked_cnt += 1

	if _travel_mode:
		_lbl_status.text = "关键剧情 · 点击亮起地点前往"
	else:
		_lbl_status.text = "已点亮 %d / %d 处场景" % [unlocked_cnt, LOCATIONS.size()]

	for loc in LOCATIONS:
		var loc_id: String = str(loc["id"])
		var c: Dictionary = _cards[loc_id]
		var unlocked: bool = GameState.is_location_unlocked(loc_id) or loc_id == _required_loc_id
		var panel: PanelContainer = c["panel"]
		var sb: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
		var btn: Button = c["btn"]
		var veil: ColorRect = c["veil"]
		var title: Label = c["title"]
		var sub: Label = c["sub"]
		var badge: Label = c["badge"]

		if _travel_mode:
			if loc_id == _required_loc_id:
				# 关键剧情：仅此目标场景点亮并可点击进入
				btn.disabled = false
				btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				veil.color = Color(0.02, 0.02, 0.03, 0.08)
				title.text = str(loc["name"])
				title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66))
				sub.visible = true
				badge.text = "★ 新地点 · 点击前往 ▸" if loc_id == _newly_unlocked_id else "点击前往 ▸"
				badge.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
				sb.border_color = Color(0.96, 0.84, 0.52, 0.95)
				sb.bg_color = Color(0.11, 0.125, 0.17, 0.98)
				sb.shadow_color = Color(0.95, 0.78, 0.40, 0.35)
				sb.shadow_size = 16
			elif unlocked:
				# 其他已解锁场景在关键剧情时压暗
				btn.disabled = true
				btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
				veil.color = Color(0.02, 0.025, 0.04, 0.68)
				title.text = str(loc["name"])
				title.add_theme_color_override("font_color", Color(0.56, 0.60, 0.68))
				sub.visible = true
				badge.text = "当前所在" if loc_id == _current_loc_id else "已点亮"
				badge.add_theme_color_override("font_color", Color(0.58, 0.62, 0.70))
				sb.border_color = Color(0.24, 0.27, 0.34, 0.55)
				sb.bg_color = Color(0.06, 0.07, 0.10, 0.92)
				sb.shadow_size = 0
			else:
				# 未解锁场景
				btn.disabled = true
				btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
				veil.color = Color(0.015, 0.018, 0.028, 0.88)
				title.text = "？？？"
				title.add_theme_color_override("font_color", Color(0.36, 0.39, 0.46))
				sub.visible = false
				badge.text = "未解锁"
				badge.add_theme_color_override("font_color", Color(0.42, 0.45, 0.52))
				sb.border_color = Color(0.16, 0.18, 0.24, 0.45)
				sb.bg_color = Color(0.045, 0.052, 0.075, 0.88)
				sb.shadow_size = 0
		else:
			# 自由查看模式：所有已解锁地点点亮展示
			btn.disabled = true
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
			if unlocked:
				var is_here: bool = (loc_id == _current_loc_id)
				veil.color = Color(0.02, 0.025, 0.04, 0.12 if is_here else 0.28)
				title.text = str(loc["name"])
				title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66) if is_here else Color(0.88, 0.90, 0.94))
				sub.visible = true
				badge.text = "● 当前位置" if is_here else "已点亮"
				badge.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54) if is_here else Color(0.70, 0.78, 0.86))
				sb.border_color = Color(0.95, 0.82, 0.50, 0.92) if is_here else Color(0.55, 0.52, 0.44, 0.65)
				sb.bg_color = Color(0.09, 0.11, 0.15, 0.96)
				sb.shadow_color = Color(0.90, 0.76, 0.42, 0.28 if is_here else 0.0)
				sb.shadow_size = 12 if is_here else 0
			else:
				veil.color = Color(0.015, 0.018, 0.028, 0.88)
				title.text = "？？？"
				title.add_theme_color_override("font_color", Color(0.36, 0.39, 0.46))
				sub.visible = false
				badge.text = "未解锁"
				badge.add_theme_color_override("font_color", Color(0.42, 0.45, 0.52))
				sb.border_color = Color(0.16, 0.18, 0.24, 0.45)
				sb.bg_color = Color(0.045, 0.052, 0.075, 0.88)
				sb.shadow_size = 0

func _on_card_pressed(loc_id: String) -> void:
	if not _travel_mode or loc_id != _required_loc_id:
		return
	visible = false
	is_open = false
	_travel_mode = false
	AudioManager.play_sfx("footstep")
	location_selected.emit(loc_id)

func _card_center(loc_id: String, canvas: Control) -> Vector2:
	var panel: Control = _cards[loc_id]["panel"]
	return panel.get_global_rect().get_center() - canvas.global_position

func _draw_city_roads(canvas: Control) -> void:
	# 极简城市经纬网格（适配 720x1280 竖屏）
	var sz: Vector2 = canvas.size
	for gx: int in range(0, int(sz.x) + 1, 64):
		canvas.draw_line(Vector2(gx, 100), Vector2(gx, sz.y), Color(0.18, 0.22, 0.30, 0.12), 1.0)
	for gy: int in range(100, int(sz.y) + 1, 64):
		canvas.draw_line(Vector2(0, gy), Vector2(sz.x, gy), Color(0.18, 0.22, 0.30, 0.12), 1.0)

	# 地点间道路连线
	for edge in ROAD_EDGES:
		var a_id: String = str(edge[0])
		var b_id: String = str(edge[1])
		if not _cards.has(a_id) or not _cards.has(b_id):
			continue
		var pa: Vector2 = _card_center(a_id, canvas)
		var pb: Vector2 = _card_center(b_id, canvas)
		var both_open: bool = GameState.is_location_unlocked(a_id) and GameState.is_location_unlocked(b_id)
		var col: Color = Color(0.84, 0.72, 0.46, 0.32) if both_open else Color(0.24, 0.28, 0.36, 0.24)
		canvas.draw_line(pa, pb, col, 2.0, true)

	# 关键剧情行程高亮连线（从当前位置指向亮起目标）
	if _travel_mode and _cards.has(_current_loc_id) and _cards.has(_required_loc_id) and _current_loc_id != _required_loc_id:
		var p1: Vector2 = _card_center(_current_loc_id, canvas)
		var p2: Vector2 = _card_center(_required_loc_id, canvas)
		var pulse: float = 0.55 + 0.45 * sin(_pulse_time * 4.5)
		canvas.draw_line(p1, p2, Color(0.98, 0.85, 0.52, 0.35 + 0.45 * pulse), 3.2, true)
		var t: float = fmod(_pulse_time * 0.75, 1.0)
		var dot_p: Vector2 = p1.lerp(p2, t)
		canvas.draw_circle(dot_p, 5.0, Color(1.0, 0.92, 0.68, 0.92))
