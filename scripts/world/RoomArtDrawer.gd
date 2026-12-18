class_name RoomArtDrawer
extends Node2D

# 全 14 关高清手绘横版插画场景渲染器 + 实时环境微动画与剧情机关叠层
# 逐张背景图实测标定的真实地板线 floor_y 与人物透视比例 char_scale（确保所有场景脚踏实地且比例自然）
const ROOM_METRICS := {
	"apartment_1402":   {"floor_y": 612.0, "char_scale": 1.36, "bed_y": 550.0},
	"elevator":         {"floor_y": 664.0, "char_scale": 1.62},
	"street_zebra":     {"floor_y": 652.0, "char_scale": 1.12},
	"office_starabyss": {"floor_y": 632.0, "char_scale": 1.26},
	"hotel_alley":      {"floor_y": 622.0, "char_scale": 1.18},
	"storage_room":     {"floor_y": 656.0, "char_scale": 1.40},
	"night_bar":        {"floor_y": 632.0, "char_scale": 1.28},
	"shenman_villa":    {"floor_y": 632.0, "char_scale": 1.25},
	"rainy_school":     {"floor_y": 642.0, "char_scale": 1.26},
	"red_rose_manor":   {"floor_y": 652.0, "char_scale": 1.20},
	"eden_aesthetics":  {"floor_y": 636.0, "char_scale": 1.36},
	"shabby_hotel":     {"floor_y": 646.0, "char_scale": 1.33},
	"old_rental":       {"floor_y": 650.0, "char_scale": 1.33},
	"eden_abyss":       {"floor_y": 656.0, "char_scale": 1.28}
}

var room_id: String = "apartment_1402"
var room_width: float = 1600.0
var floor_y: float = 612.0
var char_scale: float = 1.36
var bed_y: float = 552.0
var is_raining: bool = false
var lightning_alpha: float = 0.0
var light_flicker: float = 1.0
var sealed_mirrors: Dictionary = {}
var extra_state: Dictionary = {}
var uv_secret_text: String = ""
var uv_secret_x: float = -9999.0
var uv_reveal_alpha: float = 0.0

var _time: float = 0.0
var _rain_drops: Array[Vector2] = []
var _dust_motes: Array[Dictionary] = []

func _ready() -> void:
	for i: int in range(95):
		_rain_drops.append(Vector2(randf() * 2200.0, randf() * 680.0))
	for i: int in range(34):
		_dust_motes.append({
			"x": randf() * 1800.0,
			"y": randf_range(90.0, 520.0),
			"r": randf_range(1.2, 2.6),
			"phase": randf() * TAU,
			"spd": randf_range(6.0, 15.0)
		})

func configure(id: String, width: float = 1600.0, rain: bool = false) -> void:
	room_id = id
	room_width = width
	is_raining = rain
	var m: Dictionary = ROOM_METRICS.get(id, {"floor_y": 630.0, "char_scale": 1.26})
	floor_y = float(m.get("floor_y", 630.0))
	char_scale = float(m.get("char_scale", 1.26))
	bed_y = float(m.get("bed_y", floor_y - 60.0))
	sealed_mirrors.clear()
	extra_state.clear()
	uv_secret_text = ""
	uv_secret_x = -9999.0
	uv_reveal_alpha = 0.0
	queue_redraw()

func trigger_lightning() -> void:
	lightning_alpha = 0.88
	AudioManager.play_sfx("thunder")

func _process(delta: float) -> void:
	_time += delta
	if lightning_alpha > 0.0:
		lightning_alpha = maxf(0.0, lightning_alpha - delta * 2.4)
	if room_id == "office_starabyss" or room_id == "storage_room":
		light_flicker = 0.94 + sin(_time * 15.0) * 0.03 + (0.0 if fmod(_time, 4.6) > 0.12 else -0.18)
	elif room_id == "shabby_hotel" or room_id == "old_rental":
		light_flicker = 0.96 + sin(_time * 9.0) * 0.02 + (0.0 if fmod(_time, 6.2) > 0.10 else -0.14)
	else:
		light_flicker = 1.0

	if is_raining:
		for i: int in range(_rain_drops.size()):
			_rain_drops[i].x -= 130.0 * delta
			_rain_drops[i].y += 520.0 * delta
			if _rain_drops[i].y > floor_y + 40.0:
				_rain_drops[i] = Vector2(randf() * room_width, -20.0)
	queue_redraw()

func _draw() -> void:
	var bg_tex: Texture2D = GameAssets.get_bg(room_id)
	var total_h: float = 730.0 # 固定视口底边高度，避免切换 floor_y 时拉伸位移背景

	if room_id == "apartment_1402":
		# 云景公馆 1402 严格对齐剧情动线：左侧 0~1060 为玄关客厅厨房，右侧 1060~1600 为独立主卧（门框与地板线 1:1 齐平）
		var bed_tex: Texture2D = GameAssets.get_bg("apartment_bedroom")
		var split_x: float = 1060.0
		if bg_tex:
			draw_texture_rect(bg_tex, Rect2(0.0, -36.0, split_x, total_h + 36.0), false)
		if bed_tex:
			draw_texture_rect(bed_tex, Rect2(split_x, -36.0, maxf(540.0, room_width - split_x), total_h + 36.0), false)
		draw_rect(Rect2(split_x - 8.0, -36.0, 16.0, total_h + 36.0), Color(0.07, 0.075, 0.10, 0.96))
		draw_line(Vector2(split_x - 8.0, -36.0), Vector2(split_x - 8.0, total_h), Color(0.24, 0.26, 0.32, 0.65), 1.5)
		draw_line(Vector2(split_x + 8.0, -36.0), Vector2(split_x + 8.0, total_h), Color(0.24, 0.26, 0.32, 0.65), 1.5)
	elif bg_tex:
		var dst := Rect2(0.0, -36.0, room_width, total_h + 36.0)
		if room_width > 1750.0:
			var seg_w: float = room_width * 0.5
			draw_texture_rect(bg_tex, Rect2(0.0, -36.0, seg_w + 4.0, total_h + 36.0), false)
			draw_texture_rect(bg_tex, Rect2(seg_w, -36.0, seg_w, total_h + 36.0), false)
		else:
			draw_texture_rect(bg_tex, dst, false)
	else:
		draw_rect(Rect2(0, 0, room_width, floor_y), Color(0.10, 0.12, 0.16))
		draw_rect(Rect2(0, floor_y, room_width, 190.0), Color(0.15, 0.12, 0.10))

	# 顶部与底部柔和氛围暗角，增强横版电影纵深感
	draw_rect(Rect2(0, -40, room_width, 95), Color(0.02, 0.025, 0.04, 0.34))
	draw_rect(Rect2(0, floor_y + 68, room_width, 140), Color(0.02, 0.02, 0.03, 0.52))

	# 1. 各场景实时环境微动画（让画面活起来）
	_draw_ambient_scene_life()

	# 2. 动态剧情机关叠层（全部实操视觉反馈）
	_draw_dynamic_overlays()

	# 2.5 手电筒照射显现的隐藏血字/墙面真相涂鸦
	if uv_secret_text != "" and uv_reveal_alpha > 0.02:
		var uy: float = floor_y - 210.0
		var fnt: Font = GameState.ui_theme.default_font if (GameState.ui_theme != null and GameState.ui_theme.default_font != null) else ThemeDB.fallback_font
		draw_circle(Vector2(uv_secret_x, uy - 6.0), 115.0, Color(0.76, 0.14, 0.18, 0.14 * uv_reveal_alpha))
		draw_string(fnt, Vector2(uv_secret_x - 140.0, uy), uv_secret_text, HORIZONTAL_ALIGNMENT_CENTER, 280.0, 18, Color(0.96, 0.24, 0.28, 0.92 * uv_reveal_alpha))

	# 3. 空气柔和漂浮微尘 / 深渊红尘 / 庄园花瓣
	var dust_col: Color = Color(0.98, 0.95, 0.86)
	if room_id == "eden_abyss" or room_id == "red_rose_manor":
		dust_col = Color(0.96, 0.36, 0.40)
	elif room_id == "shenman_villa":
		dust_col = Color(0.76, 0.94, 0.98)
	for dm: Dictionary in _dust_motes:
		var mx: float = fmod(float(dm["x"]) + _time * float(dm["spd"]), room_width)
		var my: float = float(dm["y"]) + sin(_time * 1.4 + float(dm["phase"])) * 10.0
		if room_id == "eden_abyss":
			my = fmod(float(dm["y"]) - _time * 18.0 + 600.0, 520.0) + 40.0
		var ma: float = 0.16 + 0.12 * sin(_time * 2.1 + float(dm["phase"]))
		draw_circle(Vector2(mx, my), float(dm["r"]), Color(dust_col.r, dust_col.g, dust_col.b, ma))

	# 4. 灯光微闪叠层
	if light_flicker < 0.99:
		draw_rect(Rect2(0, -40, room_width, total_h + 60), Color(0.02, 0.025, 0.04, clampf((1.0 - light_flicker) * 1.2, 0.0, 0.45)))

	# 5. 动态雨幕
	if is_raining:
		for rd: Vector2 in _rain_drops:
			draw_line(rd, rd + Vector2(-7, 26), Color(0.76, 0.86, 0.98, 0.30), 1.2)

	# 6. 雷电瞬间白闪
	if lightning_alpha > 0.01:
		draw_rect(Rect2(0, -40, room_width, total_h + 80), Color(0.92, 0.96, 1.0, lightning_alpha * 0.55))

func _draw_ambient_scene_life() -> void:
	var breath: float = 0.5 + 0.5 * sin(_time * 2.2)

	if room_id == "apartment_1402":
		# 客厅落地灯柔和暖光呼吸
		var lamp_p := Vector2(360.0, 315.0)
		draw_circle(lamp_p, 88.0 + breath * 14.0, Color(1.0, 0.84, 0.56, 0.06 + breath * 0.03))
		draw_circle(lamp_p, 42.0 + breath * 6.0, Color(1.0, 0.88, 0.64, 0.09 + breath * 0.03))
		# 窗外冷蓝月光斜洒
		draw_colored_polygon(PackedVector2Array([
			Vector2(560, 120), Vector2(820, 120), Vector2(920, floor_y + 10), Vector2(620, floor_y + 10)
		]), Color(0.55, 0.72, 0.96, 0.035 + 0.015 * sin(_time * 1.1)))

	elif room_id == "elevator":
		# 顶部冷白灯管微扫光
		var scan_x: float = fmod(_time * 90.0, room_width)
		draw_rect(Rect2(scan_x - 60, 0, 120, floor_y + 40), Color(0.78, 0.88, 0.98, 0.025))

	elif room_id == "street_zebra" or room_id == "hotel_alley" or room_id == "night_bar":
		# 霓虹灯牌柔和脉冲光晕与湿滑路面倒影
		var neon_a: float = 0.07 + 0.04 * sin(_time * 3.8)
		var neon_b: float = 0.07 + 0.04 * cos(_time * 2.9)
		draw_circle(Vector2(room_width * 0.28, 175), 115, Color(0.96, 0.22, 0.46, neon_a))
		draw_circle(Vector2(room_width * 0.72, 165), 125, Color(0.20, 0.76, 0.96, neon_b))
		# 湿滑地面霓虹水波倒影条
		for i: int in range(6):
			var rx: float = room_width * (0.14 + float(i) * 0.14) + sin(_time * 2.4 + float(i)) * 12.0
			var rw: float = 48.0 + sin(_time * 3.1 + float(i)) * 10.0
			var rc: Color = Color(0.96, 0.28, 0.50, 0.10) if i % 2 == 0 else Color(0.24, 0.78, 0.98, 0.10)
			draw_rect(Rect2(rx, floor_y + 8.0 + float(i % 3) * 12.0, rw, 3.0), rc)

	elif room_id == "office_starabyss":
		# 电脑工位冷青屏幕呼吸光
		for cx: float in [340.0, 740.0, 1140.0]:
			draw_circle(Vector2(cx, 375), 72, Color(0.32, 0.78, 0.96, 0.05 + 0.025 * sin(_time * 3.2 + cx)))

	elif room_id == "shenman_villa":
		# 泳池/室内浴池碧蓝水波光影与缓缓上升热雾
		for i: int in range(5):
			var wx: float = 240.0 + float(i) * 260.0 + sin(_time * 1.8 + float(i)) * 22.0
			var wy: float = floor_y - 24.0 - fmod(_time * 16.0 + float(i) * 45.0, 130.0)
			draw_circle(Vector2(wx, wy), 46.0 + float(i % 2) * 18.0, Color(0.76, 0.94, 0.98, 0.05))
		draw_rect(Rect2(0, floor_y - 6, room_width, 16), Color(0.26, 0.82, 0.92, 0.06 + 0.03 * sin(_time * 2.6)))

	elif room_id == "red_rose_manor":
		# 枝形吊灯与烛台摇曳暖橙火苗光晕
		var flk: float = 0.08 + 0.04 * sin(_time * 8.4) + 0.02 * cos(_time * 13.7)
		for lx: float in [320.0, 800.0, 1280.0]:
			draw_circle(Vector2(lx, 170), 110, Color(1.0, 0.62, 0.24, flk))
			draw_circle(Vector2(lx, 170), 34, Color(1.0, 0.84, 0.48, flk * 1.3))

	elif room_id == "eden_abyss" or room_id == "eden_aesthetics":
		# 深渊暗金/猩红能量脉动
		var pulse: float = 0.08 + 0.05 * sin(_time * 2.5)
		draw_circle(Vector2(room_width * 0.5, 290), 210, Color(0.84, 0.12, 0.20, pulse))

func _draw_dynamic_overlays() -> void:
	# Day 1 主卧关灯与清晨暖光（严格对齐主卧分界线右侧 x=1068，杜绝漏光缝隙）
	if room_id == "apartment_1402":
		if bool(extra_state.get("morning_light", false)):
			draw_rect(Rect2(0, -40, room_width, floor_y + 200), Color(1.0, 0.86, 0.62, 0.14))
		elif bool(extra_state.get("bedroom_light_off", false)):
			draw_rect(Rect2(1068.0, -40, room_width - 1068.0, floor_y + 200), Color(0.02, 0.025, 0.055, 0.56))
			# 主卧窗外冷蓝月光斜影
			draw_colored_polygon(PackedVector2Array([
				Vector2(1420, 160), Vector2(1590, 160), Vector2(1590, floor_y), Vector2(1260, floor_y)
			]), Color(0.45, 0.68, 0.96, 0.06))

	# Day 2/3 电梯实时楼层数字与异常闪红（精确覆盖背景自带 LED 面板 y=70..102，杜绝双楼层牌重影）
	elif room_id == "elevator":
		var fl: String = str(extra_state.get("floor_display", extra_state.get("floor", "14")))
		var is_blood: bool = (fl == "04" or fl == "18" or fl == "44" or fl == "-1" or extra_state.has("floor_display"))
		if is_blood:
			draw_rect(Rect2(0, -40, room_width, floor_y + 200), Color(0.68, 0.06, 0.10, 0.22 + 0.12 * sin(_time * 10.0)))
		var font: Font = GameState.ui_theme.default_font
		if font:
			draw_rect(Rect2(room_width * 0.5 - 46, 70, 92, 32), Color(0.05, 0.06, 0.08, 0.98))
			draw_rect(Rect2(room_width * 0.5 - 46, 70, 92, 32), Color(0.86, 0.22, 0.26, 0.85) if is_blood else Color(0.65, 0.58, 0.42, 0.65), false, 1.4)
			draw_string(font, Vector2(room_width * 0.5 - 38, 93), fl + "F", HORIZONTAL_ALIGNMENT_CENTER, 76, 18, Color(0.98, 0.26, 0.28) if is_blood else Color(0.98, 0.78, 0.40))

	# Day 2 酒店暗巷：打翻的毒咖啡渍与清理后效果
	elif room_id == "hotel_alley":
		if bool(extra_state.get("poison_spill", false)) and not bool(extra_state.get("spill_cleaned", false)):
			var px: float = 520.0
			_draw_ellipse(Vector2(px, floor_y + 6.0), Vector2(54, 12), Color(0.14, 0.22, 0.12, 0.82))
			_draw_ellipse(Vector2(px + 10, floor_y + 4.0), Vector2(36, 7), Color(0.38, 0.68, 0.28, 0.45))
			# 微毒气泡动画
			for b: int in range(3):
				var bx: float = px - 18.0 + float(b) * 18.0
				var by: float = floor_y + 2.0 - fmod(_time * 14.0 + float(b) * 7.0, 14.0)
				draw_circle(Vector2(bx, by), 2.4, Color(0.54, 0.88, 0.40, 0.65))
		elif bool(extra_state.get("spill_cleaned", false)):
			_draw_ellipse(Vector2(520.0, floor_y + 6.0), Vector2(46, 9), Color(0.62, 0.80, 0.92, 0.18))

	# Day 3 杂物室：绊线 / 倾倒货架碎屑 / 掀开防尘布后的诡异古镜
	elif room_id == "storage_room":
		if not bool(extra_state.get("tripwire_cut", false)):
			draw_line(Vector2(room_width * 0.42, floor_y - 18), Vector2(room_width * 0.58, floor_y - 18), Color(0.95, 0.28, 0.30, 0.72), 1.8)
		if bool(extra_state.get("shelf_fallen", false)):
			var shelf_tex: Texture2D = GameAssets.get_prop("fallen_shelf")
			if shelf_tex != null:
				var sw: float = 220.0
				var sh: float = sw * float(shelf_tex.get_height()) / maxf(1.0, float(shelf_tex.get_width()))
				_draw_ellipse(Vector2(665.0, floor_y + 2.0), Vector2(102.0, 12.0), Color(0.0, 0.0, 0.0, 0.42))
				draw_texture_rect(shelf_tex, Rect2(555.0, floor_y - sh + 12.0, sw, sh), false)
			else:
				draw_rect(Rect2(590, floor_y - 34, 88, 34), Color(0.28, 0.20, 0.14, 0.92))
				draw_rect(Rect2(640, floor_y - 54, 62, 26), Color(0.36, 0.26, 0.18, 0.92))
		if bool(extra_state.get("mirror_uncovered", false)):
			# 古镜泛红波纹与暗影倒影（精准对齐杂物室右侧古镜位置）
			var mx: float = room_width * 0.825
			draw_circle(Vector2(mx, 440), 68 + sin(_time * 4.5) * 8.0, Color(0.88, 0.16, 0.22, 0.22))
			draw_rect(Rect2(mx - 36, 320, 72, 220), Color(0.86, 0.18, 0.24, 0.16 + 0.08 * sin(_time * 6.0)))

	# Day 4 沈曼豪宅：镜中红衣鬼影微光异变
	elif room_id == "shenman_villa":
		if bool(extra_state.get("mirror_haunt", false)):
			var ha: float = 0.24 + 0.14 * sin(_time * 5.2)
			draw_rect(Rect2(0, -40, room_width, floor_y + 200), Color(0.45, 0.05, 0.10, ha * 0.45))
			_draw_ellipse(Vector2(room_width * 0.62, 310), Vector2(44, 96), Color(0.92, 0.18, 0.24, ha))

	# Day 5 红玫瑰庄园：贴符封镜状态 + 镜中异动
	elif room_id == "red_rose_manor":
		if bool(extra_state.get("mirror_haunt", false)):
			draw_rect(Rect2(0, -40, room_width, floor_y + 200), Color(0.55, 0.06, 0.12, 0.14 + 0.06 * sin(_time * 4.8)))
		var idx: int = 0
		for mk: String in sealed_mirrors.keys():
			if bool(sealed_mirrors[mk]):
				var mx: float = 280.0 + float(idx) * 320.0
				draw_rect(Rect2(mx - 12, 260, 24, 54), Color(0.94, 0.80, 0.38, 0.94))
				draw_rect(Rect2(mx - 12, 260, 24, 54), Color(0.45, 0.22, 0.10, 0.85), false, 1.4)
				draw_line(Vector2(mx, 268), Vector2(mx, 306), Color(0.82, 0.14, 0.16), 2.4)
				draw_line(Vector2(mx - 6, 282), Vector2(mx + 6, 282), Color(0.82, 0.14, 0.16), 2.0)
			idx += 1

	# Day 7 深渊剧场：9 条动态破链 + 真相之镜渐进裂纹与破镜金光
	elif room_id == "eden_abyss":
		var broken: int = int(extra_state.get("broken_chains", 0))
		var cx: float = room_width * 0.5
		for i: int in range(9):
			var tx: float = cx - 280.0 + float(i) * 70.0
			var is_b: bool = i < broken
			var col: Color = Color(0.98, 0.84, 0.42, 0.90) if is_b else Color(0.26, 0.26, 0.32, 0.90)
			if is_b:
				draw_line(Vector2(tx, 0), Vector2(tx - 16, 170), col, 3.2, true)
				draw_circle(Vector2(tx - 16, 170), 7.0 + sin(_time * 6.0 + float(i)) * 2.5, Color(1.0, 0.92, 0.56, 0.55))
			else:
				draw_line(Vector2(tx, 0), Vector2(cx + (tx - cx) * 0.25, floor_y - 90), col, 4.0, true)

		# 真相之镜血量裂纹反馈（truth_mirror_hp: 3 -> 2 -> 1 -> 0，精准对齐中央猩红巨镜）
		if extra_state.has("truth_mirror_hp"):
			var hp: int = int(extra_state.get("truth_mirror_hp", 3))
			var dmg: int = clampi(3 - hp, 0, 3)
			var m_pos := Vector2(room_width * 0.5, 410.0)
			if dmg >= 1:
				draw_line(m_pos, m_pos + Vector2(-46, -68), Color(1.0, 0.92, 0.72, 0.85), 2.2, true)
				draw_line(m_pos, m_pos + Vector2(54, -44), Color(1.0, 0.92, 0.72, 0.85), 2.0, true)
			if dmg >= 2:
				draw_line(m_pos, m_pos + Vector2(-64, 52), Color(1.0, 0.86, 0.58, 0.92), 2.6, true)
				draw_line(m_pos, m_pos + Vector2(68, 66), Color(1.0, 0.86, 0.58, 0.92), 2.4, true)
				draw_circle(m_pos, 32.0 + sin(_time * 8.0) * 6.0, Color(1.0, 0.88, 0.55, 0.28))
			if dmg >= 3:
				# 破镜迸发炽白金光
				draw_circle(m_pos, 140.0, Color(1.0, 0.96, 0.82, 0.45))
				for ray_i: int in range(8):
					var ang: float = float(ray_i) / 8.0 * TAU + _time * 0.6
					draw_line(m_pos, m_pos + Vector2(cos(ang), sin(ang)) * 175.0, Color(1.0, 0.94, 0.72, 0.88), 3.4, true)

	# Day 7 老出租屋雷闪瞬间：纸箱异化为暗红宴会椅
	elif room_id == "old_rental" and bool(extra_state.get("chairs_morphed", false)):
		draw_rect(Rect2(0, -40, room_width, floor_y + 200), Color(0.56, 0.08, 0.12, 0.22))
		var chair_tex: Texture2D = GameAssets.get_prop("red_chair")
		for cx_i: int in [260, 420, 920, 1080]:
			if chair_tex != null:
				var ch: float = 165.0
				var cw: float = ch * float(chair_tex.get_width()) / maxf(1.0, float(chair_tex.get_height()))
				_draw_ellipse(Vector2(float(cx_i), floor_y + 2.0), Vector2(36.0, 8.0), Color(0.0, 0.0, 0.0, 0.44))
				draw_texture_rect(chair_tex, Rect2(float(cx_i) - cw * 0.5, floor_y - ch + 4.0, cw, ch), false)
			else:
				draw_rect(Rect2(cx_i - 22, floor_y - 104, 44, 64), Color(0.42, 0.08, 0.12, 0.85))
				draw_rect(Rect2(cx_i - 26, floor_y - 40, 52, 10), Color(0.52, 0.12, 0.16, 0.90))

func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in range(20):
		var a: float = float(i) / 20.0 * TAU
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, col)
