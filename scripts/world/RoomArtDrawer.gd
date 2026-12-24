class_name RoomArtDrawer
extends Node2D

# 全 15 关 2.5D 手绘 3/4 斜俯视透视场景渲染器 + 纵深地面标定 + 动态环境微动画与剧情机关叠层
# 每个场景定义 2.5D 纵深可行走区间（floor_top_y ~ floor_bottom_y）、远近透视缩放（scale_far ~ scale_near）以及立体掩体障碍物

const ROOM_METRICS := {
	"apartment_1402": {
		"floor_top_y": 486.0, "floor_bottom_y": 686.0, "floor_y": 592.0,
		"char_scale": 1.18, "scale_far": 0.82, "scale_near": 1.16, "bed_y": 526.0,
		"obstacles": [
			{"id": "obs_sofa", "prop": "sofa_25d", "x": 570.0, "y": 538.0, "w": 210.0, "half_x": 78.0, "half_y": 24.0, "solid": true},
			{"id": "obs_wardrobe", "prop": "wardrobe_25d", "x": 225.0, "y": 512.0, "w": 115.0, "half_x": 42.0, "half_y": 20.0, "solid": true}
		]
	},
	"elevator": {
		"floor_top_y": 496.0, "floor_bottom_y": 684.0, "floor_y": 598.0,
		"char_scale": 1.38, "scale_far": 0.84, "scale_near": 1.16,
		"obstacles": []
	},
	"street_zebra": {
		"floor_top_y": 468.0, "floor_bottom_y": 692.0, "floor_y": 590.0,
		"char_scale": 1.04, "scale_far": 0.78, "scale_near": 1.18,
		"obstacles": []
	},
	"office_starabyss": {
		"floor_top_y": 484.0, "floor_bottom_y": 688.0, "floor_y": 594.0,
		"char_scale": 1.12, "scale_far": 0.80, "scale_near": 1.16,
		"obstacles": [
			{"id": "obs_office_screen", "prop": "screen_25d", "x": 920.0, "y": 556.0, "w": 150.0, "half_x": 52.0, "half_y": 18.0, "solid": true}
		]
	},
	"hotel_alley": {
		"floor_top_y": 476.0, "floor_bottom_y": 690.0, "floor_y": 592.0,
		"char_scale": 1.08, "scale_far": 0.80, "scale_near": 1.18,
		"obstacles": []
	},
	"storage_room": {
		"floor_top_y": 486.0, "floor_bottom_y": 686.0, "floor_y": 594.0,
		"char_scale": 1.22, "scale_far": 0.82, "scale_near": 1.16,
		"obstacles": [
			{"id": "obs_storage_cab", "prop": "wardrobe_25d", "x": 830.0, "y": 546.0, "w": 122.0, "half_x": 44.0, "half_y": 20.0, "solid": true}
		]
	},
	"night_bar": {
		"floor_top_y": 484.0, "floor_bottom_y": 688.0, "floor_y": 592.0,
		"char_scale": 1.14, "scale_far": 0.80, "scale_near": 1.16,
		"obstacles": [
			{"id": "obs_bar_sofa", "prop": "sofa_25d", "x": 640.0, "y": 552.0, "w": 200.0, "half_x": 74.0, "half_y": 24.0, "solid": true}
		]
	},
	"shenman_villa": {
		"floor_top_y": 482.0, "floor_bottom_y": 686.0, "floor_y": 592.0,
		"char_scale": 1.14, "scale_far": 0.80, "scale_near": 1.16,
		"obstacles": [
			{"id": "obs_villa_sofa", "prop": "sofa_25d", "x": 470.0, "y": 548.0, "w": 210.0, "half_x": 76.0, "half_y": 24.0, "solid": true},
			{"id": "obs_villa_pillar", "prop": "pillar_25d", "x": 960.0, "y": 556.0, "w": 92.0, "half_x": 32.0, "half_y": 18.0, "solid": true}
		]
	},
	"rainy_school": {
		"floor_top_y": 486.0, "floor_bottom_y": 688.0, "floor_y": 596.0,
		"char_scale": 1.14, "scale_far": 0.80, "scale_near": 1.16,
		"obstacles": []
	},
	"red_rose_manor": {
		"floor_top_y": 474.0, "floor_bottom_y": 692.0, "floor_y": 616.0,
		"char_scale": 1.10, "scale_far": 0.78, "scale_near": 1.18,
		"obstacles": [
			# 血色十人餐桌：实体 2.5D 障碍物，玩家与纪绯可在 2.5D 平面绕桌周旋！
			{"id": "obs_blood_table", "prop": "red_table_25d", "x": 820.0, "y": 578.0, "w": 390.0, "half_x": 152.0, "half_y": 38.0, "solid": true},
			{"id": "obs_manor_pillar_l", "prop": "pillar_25d", "x": 360.0, "y": 542.0, "w": 96.0, "half_x": 34.0, "half_y": 20.0, "solid": true},
			{"id": "obs_manor_pillar_r", "prop": "pillar_25d", "x": 1240.0, "y": 542.0, "w": 96.0, "half_x": 34.0, "half_y": 20.0, "solid": true}
		]
	},
	"eden_aesthetics": {
		"floor_top_y": 482.0, "floor_bottom_y": 686.0, "floor_y": 594.0,
		"char_scale": 1.18, "scale_far": 0.82, "scale_near": 1.16,
		"obstacles": [
			{"id": "obs_eden_screen_l", "prop": "screen_25d", "x": 340.0, "y": 556.0, "w": 165.0, "half_x": 58.0, "half_y": 20.0, "solid": true},
			{"id": "obs_eden_screen_r", "prop": "screen_25d", "x": 760.0, "y": 544.0, "w": 165.0, "half_x": 58.0, "half_y": 20.0, "solid": true}
		]
	},
	"shabby_hotel": {
		"floor_top_y": 490.0, "floor_bottom_y": 686.0, "floor_y": 596.0,
		"char_scale": 1.18, "scale_far": 0.82, "scale_near": 1.16,
		"obstacles": []
	},
	"old_rental": {
		"floor_top_y": 488.0, "floor_bottom_y": 688.0, "floor_y": 596.0,
		"char_scale": 1.18, "scale_far": 0.82, "scale_near": 1.16,
		"obstacles": []
	},
	"eden_abyss": {
		"floor_top_y": 476.0, "floor_bottom_y": 692.0, "floor_y": 618.0,
		"char_scale": 1.14, "scale_far": 0.78, "scale_near": 1.18,
		"obstacles": [
			{"id": "obs_abyss_pillar_l", "prop": "pillar_25d", "x": 360.0, "y": 554.0, "w": 102.0, "half_x": 34.0, "half_y": 20.0, "solid": true},
			{"id": "obs_abyss_table", "prop": "red_table_25d", "x": 780.0, "y": 572.0, "w": 360.0, "half_x": 140.0, "half_y": 34.0, "solid": true},
			{"id": "obs_abyss_pillar_r", "prop": "pillar_25d", "x": 1160.0, "y": 554.0, "w": 102.0, "half_x": 34.0, "half_y": 20.0, "solid": true}
		]
	}
}

var room_id: String = "apartment_1402"
var room_width: float = 1600.0
var floor_top_y: float = 486.0
var floor_bottom_y: float = 686.0
var floor_y: float = 592.0
var char_scale: float = 1.18
var scale_far: float = 0.82
var scale_near: float = 1.16
var bed_y: float = 526.0
var is_raining: bool = false
var lightning_alpha: float = 0.0
var light_flicker: float = 1.0
var sealed_mirrors: Dictionary = {}
var extra_state: Dictionary = {}
var uv_secret_text: String = ""
var uv_secret_x: float = -9999.0
var uv_reveal_alpha: float = 0.0
var _obstacles: Array = []

var _time: float = 0.0
var _rain_drops: Array[Vector2] = []
var _dust_motes: Array[Dictionary] = []

func _ready() -> void:
	for i: int in range(95):
		_rain_drops.append(Vector2(randf() * 2200.0, randf() * 680.0))
	for i: int in range(34):
		_dust_motes.append({
			"x": randf() * 1800.0,
			"y": randf_range(90.0, 560.0),
			"r": randf_range(1.2, 2.6),
			"phase": randf() * TAU,
			"spd": randf_range(6.0, 15.0)
		})

func configure(id: String, width: float = 1600.0, rain: bool = false) -> void:
	room_id = id
	room_width = width
	is_raining = rain
	var m: Dictionary = ROOM_METRICS.get(id, {
		"floor_top_y": 484.0, "floor_bottom_y": 686.0, "floor_y": 594.0,
		"char_scale": 1.16, "scale_far": 0.80, "scale_near": 1.16, "obstacles": []
	})
	floor_top_y = float(m.get("floor_top_y", 484.0))
	floor_bottom_y = float(m.get("floor_bottom_y", 686.0))
	floor_y = float(m.get("floor_y", (floor_top_y + floor_bottom_y) * 0.54))
	char_scale = float(m.get("char_scale", 1.16))
	scale_far = float(m.get("scale_far", 0.80))
	scale_near = float(m.get("scale_near", 1.16))
	bed_y = float(m.get("bed_y", floor_top_y + 38.0))
	_obstacles = m.get("obstacles", [])
	sealed_mirrors.clear()
	extra_state.clear()
	uv_secret_text = ""
	uv_secret_x = -9999.0
	uv_reveal_alpha = 0.0
	queue_redraw()

func get_depth_t(world_y: float) -> float:
	return clampf((world_y - floor_top_y) / maxf(1.0, floor_bottom_y - floor_top_y), 0.0, 1.0)

func get_depth_scale(world_y: float) -> float:
	var t: float = get_depth_t(world_y)
	return char_scale * lerpf(scale_far, scale_near, t)

func get_room_obstacles() -> Array:
	return _obstacles

func clamp_walkable_pos(pos: Vector2, min_x: float, max_x: float) -> Vector2:
	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, floor_top_y, floor_bottom_y))

func resolve_obstacle_collision(pos: Vector2, radius: float = 22.0) -> Vector2:
	var out: Vector2 = pos
	for ob in _obstacles:
		if not bool(ob.get("solid", true)):
			continue
		var ox: float = float(ob["x"])
		var oy: float = float(ob["y"])
		var hx: float = float(ob.get("half_x", 50.0)) + radius
		var hy: float = float(ob.get("half_y", 20.0)) + radius * 0.55
		var dx: float = out.x - ox
		var dy: float = out.y - oy
		if absf(dx) < hx and absf(dy) < hy:
			var pen_x: float = hx - absf(dx)
			var pen_y: float = hy - absf(dy)
			if pen_x < pen_y:
				out.x += pen_x if dx >= 0.0 else -pen_x
			else:
				out.y += pen_y if dy >= 0.0 else -pen_y
	return out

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
			if _rain_drops[i].y > floor_bottom_y + 36.0:
				_rain_drops[i] = Vector2(randf() * room_width, -20.0)
	queue_redraw()

func _draw() -> void:
	var bg_tex: Texture2D = GameAssets.get_bg(room_id)
	var total_h: float = 730.0

	if room_id == "apartment_1402":
		# 云景公馆 1402 2.5D 客厅 + 主卧无缝拼接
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
		draw_rect(Rect2(0, 0, room_width, floor_top_y), Color(0.10, 0.12, 0.16))
		draw_rect(Rect2(0, floor_top_y, room_width, floor_bottom_y - floor_top_y + 80.0), Color(0.15, 0.12, 0.10))

	# 2.5D 纵深地面墙角柔和环境遮蔽（AO）与前景暗角，强化 3/4 俯视立体纵深感
	draw_rect(Rect2(0, -40, room_width, 84), Color(0.02, 0.025, 0.04, 0.32))
	draw_rect(Rect2(0, floor_top_y - 10.0, room_width, 26.0), Color(0.01, 0.015, 0.025, 0.20))
	draw_rect(Rect2(0, floor_bottom_y + 12.0, room_width, 120.0), Color(0.015, 0.02, 0.03, 0.48))

	# 1. 各场景实时环境微动画
	_draw_ambient_scene_life()

	# 2. 动态剧情机关叠层
	_draw_dynamic_overlays()

	# 2.5 手电筒照射显现的隐藏血字/墙面真相涂鸦
	if uv_secret_text != "" and uv_reveal_alpha > 0.02:
		var uy: float = floor_top_y - 96.0
		var fnt: Font = GameState.ui_theme.default_font if (GameState.ui_theme != null and GameState.ui_theme.default_font != null) else ThemeDB.fallback_font
		draw_circle(Vector2(uv_secret_x, uy - 6.0), 115.0, Color(0.76, 0.14, 0.18, 0.14 * uv_reveal_alpha))
		draw_string(fnt, Vector2(uv_secret_x - 140.0, uy), uv_secret_text, HORIZONTAL_ALIGNMENT_CENTER, 280.0, 18, Color(0.96, 0.24, 0.28, 0.92 * uv_reveal_alpha))

	# 3. 空气柔和漂浮微尘 / 深渊红尘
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

	# 5. 动态雨幕与地面雨滴涟漪（2.5D 纵深地面水花）
	if is_raining:
		for rd: Vector2 in _rain_drops:
			draw_line(rd, rd + Vector2(-7, 26), Color(0.76, 0.86, 0.98, 0.28), 1.2)
		for rip: int in range(8):
			var rp_t: float = fmod(_time * 1.4 + float(rip) * 0.37, 1.0)
			var rx: float = fmod(float(rip) * 217.0 + floor(_time * 1.4 + float(rip) * 0.37) * 93.0, room_width)
			var ry: float = lerpf(floor_top_y + 18.0, floor_bottom_y - 12.0, fmod(float(rip) * 0.29, 1.0))
			_draw_ellipse(Vector2(rx, ry), Vector2(4.0 + rp_t * 16.0, 1.8 + rp_t * 5.2), Color(0.76, 0.88, 1.0, (1.0 - rp_t) * 0.18))

	# 6. 雷电瞬间白闪
	if lightning_alpha > 0.01:
		draw_rect(Rect2(0, -40, room_width, total_h + 80), Color(0.92, 0.96, 1.0, lightning_alpha * 0.55))

func _draw_ambient_scene_life() -> void:
	var breath: float = 0.5 + 0.5 * sin(_time * 2.2)

	if room_id == "apartment_1402":
		var lamp_p := Vector2(475.0, 290.0)
		draw_circle(lamp_p, 88.0 + breath * 14.0, Color(1.0, 0.84, 0.56, 0.06 + breath * 0.03))
		draw_circle(lamp_p, 42.0 + breath * 6.0, Color(1.0, 0.88, 0.64, 0.09 + breath * 0.03))
		draw_colored_polygon(PackedVector2Array([
			Vector2(560, 240), Vector2(820, 240), Vector2(900, floor_bottom_y - 20.0), Vector2(520, floor_bottom_y - 20.0)
		]), Color(0.55, 0.72, 0.96, 0.035 + 0.015 * sin(_time * 1.1)))

	elif room_id == "elevator":
		var scan_x: float = fmod(_time * 90.0, room_width)
		draw_rect(Rect2(scan_x - 60, 0, 120, floor_bottom_y + 40), Color(0.78, 0.88, 0.98, 0.025))

	elif room_id == "street_zebra" or room_id == "hotel_alley" or room_id == "night_bar":
		var neon_a: float = 0.07 + 0.04 * sin(_time * 3.8)
		var neon_b: float = 0.07 + 0.04 * cos(_time * 2.9)
		draw_circle(Vector2(room_width * 0.28, 175), 115, Color(0.96, 0.22, 0.46, neon_a))
		draw_circle(Vector2(room_width * 0.72, 165), 125, Color(0.20, 0.76, 0.96, neon_b))
		for i: int in range(6):
			var rx: float = room_width * (0.14 + float(i) * 0.14) + sin(_time * 2.4 + float(i)) * 12.0
			var rw: float = 52.0 + sin(_time * 3.1 + float(i)) * 10.0
			var ry: float = lerpf(floor_top_y + 24.0, floor_bottom_y - 20.0, float(i % 3) / 2.5)
			var rc: Color = Color(0.96, 0.28, 0.50, 0.10) if i % 2 == 0 else Color(0.24, 0.78, 0.98, 0.10)
			draw_rect(Rect2(rx, ry, rw, 3.5), rc)

	elif room_id == "office_starabyss":
		for cx: float in [340.0, 740.0, 1140.0]:
			draw_circle(Vector2(cx, 355), 72, Color(0.32, 0.78, 0.96, 0.05 + 0.025 * sin(_time * 3.2 + cx)))

	elif room_id == "shenman_villa":
		for i: int in range(5):
			var wx: float = 240.0 + float(i) * 260.0 + sin(_time * 1.8 + float(i)) * 22.0
			var wy: float = floor_y - 24.0 - fmod(_time * 16.0 + float(i) * 45.0, 130.0)
			draw_circle(Vector2(wx, wy), 46.0 + float(i % 2) * 18.0, Color(0.76, 0.94, 0.98, 0.05))
		draw_rect(Rect2(room_width * 0.65, floor_top_y, room_width * 0.35, floor_bottom_y - floor_top_y), Color(0.20, 0.80, 0.92, 0.04 + 0.025 * sin(_time * 2.6)))

	elif room_id == "red_rose_manor":
		var flk: float = 0.08 + 0.04 * sin(_time * 8.4) + 0.02 * cos(_time * 13.7)
		for lx: float in [320.0, 800.0, 1280.0]:
			draw_circle(Vector2(lx, 170), 110, Color(1.0, 0.62, 0.24, flk))
			draw_circle(Vector2(lx, 170), 34, Color(1.0, 0.84, 0.48, flk * 1.3))

	elif room_id == "eden_abyss" or room_id == "eden_aesthetics":
		var pulse: float = 0.08 + 0.05 * sin(_time * 2.5)
		draw_circle(Vector2(room_width * 0.5, 290), 210, Color(0.84, 0.12, 0.20, pulse))

func _draw_dynamic_overlays() -> void:
	if room_id == "apartment_1402":
		if bool(extra_state.get("morning_light", false)):
			draw_rect(Rect2(0, -40, room_width, floor_bottom_y + 120), Color(1.0, 0.86, 0.62, 0.14))
		elif bool(extra_state.get("bedroom_light_off", false)):
			draw_rect(Rect2(1068.0, -40, room_width - 1068.0, floor_bottom_y + 120), Color(0.02, 0.025, 0.055, 0.56))
			draw_colored_polygon(PackedVector2Array([
				Vector2(1420, 160), Vector2(1590, 160), Vector2(1590, floor_bottom_y), Vector2(1260, floor_bottom_y)
			]), Color(0.45, 0.68, 0.96, 0.06))

	elif room_id == "elevator":
		var fl: String = str(extra_state.get("floor_display", extra_state.get("floor", "14")))
		var is_blood: bool = (fl == "04" or fl == "18" or fl == "44" or fl == "-1" or extra_state.has("floor_display"))
		if is_blood:
			draw_rect(Rect2(0, -40, room_width, floor_bottom_y + 120), Color(0.68, 0.06, 0.10, 0.22 + 0.12 * sin(_time * 10.0)))
		var font: Font = GameState.ui_theme.default_font
		if font:
			draw_rect(Rect2(room_width * 0.5 - 46, 70, 92, 32), Color(0.05, 0.06, 0.08, 0.98))
			draw_rect(Rect2(room_width * 0.5 - 46, 70, 92, 32), Color(0.86, 0.22, 0.26, 0.85) if is_blood else Color(0.65, 0.58, 0.42, 0.65), false, 1.4)
			draw_string(font, Vector2(room_width * 0.5 - 38, 93), fl + "F", HORIZONTAL_ALIGNMENT_CENTER, 76, 18, Color(0.98, 0.26, 0.28) if is_blood else Color(0.98, 0.78, 0.40))

	elif room_id == "hotel_alley":
		if bool(extra_state.get("poison_spill", false)) and not bool(extra_state.get("spill_cleaned", false)):
			var px: float = 520.0
			var py: float = floor_y + 10.0
			_draw_ellipse(Vector2(px, py), Vector2(56, 16), Color(0.14, 0.22, 0.12, 0.82))
			_draw_ellipse(Vector2(px + 10, py - 2.0), Vector2(36, 9), Color(0.38, 0.68, 0.28, 0.45))
			for b: int in range(3):
				var bx: float = px - 18.0 + float(b) * 18.0
				var by: float = py - fmod(_time * 14.0 + float(b) * 7.0, 14.0)
				draw_circle(Vector2(bx, by), 2.4, Color(0.54, 0.88, 0.40, 0.65))
		elif bool(extra_state.get("spill_cleaned", false)):
			_draw_ellipse(Vector2(520.0, floor_y + 10.0), Vector2(46, 12), Color(0.62, 0.80, 0.92, 0.18))

	elif room_id == "storage_room":
		if not bool(extra_state.get("tripwire_cut", false)):
			draw_line(Vector2(room_width * 0.42, floor_y - 12), Vector2(room_width * 0.58, floor_y + 14), Color(0.95, 0.28, 0.30, 0.74), 1.8)
		if bool(extra_state.get("shelf_fallen", false)):
			var shelf_tex: Texture2D = GameAssets.get_prop("fallen_shelf")
			if shelf_tex != null:
				var sw: float = 220.0
				var sh: float = sw * float(shelf_tex.get_height()) / maxf(1.0, float(shelf_tex.get_width()))
				_draw_ellipse(Vector2(665.0, floor_y + 2.0), Vector2(102.0, 16.0), Color(0.0, 0.0, 0.0, 0.42))
				draw_texture_rect(shelf_tex, Rect2(555.0, floor_y - sh + 12.0, sw, sh), false)
			else:
				draw_rect(Rect2(590, floor_y - 34, 88, 34), Color(0.28, 0.20, 0.14, 0.92))
		if bool(extra_state.get("mirror_uncovered", false)):
			var mx: float = room_width * 0.86
			draw_circle(Vector2(mx, 390), 68 + sin(_time * 4.5) * 8.0, Color(0.88, 0.16, 0.22, 0.22))
			draw_rect(Rect2(mx - 36, 280, 72, 220), Color(0.86, 0.18, 0.24, 0.16 + 0.08 * sin(_time * 6.0)))

	elif room_id == "shenman_villa":
		if bool(extra_state.get("mirror_haunt", false)):
			var ha: float = 0.24 + 0.14 * sin(_time * 5.2)
			draw_rect(Rect2(0, -40, room_width, floor_bottom_y + 120), Color(0.45, 0.05, 0.10, ha * 0.45))
			_draw_ellipse(Vector2(room_width * 0.12, 310), Vector2(44, 96), Color(0.92, 0.18, 0.24, ha))

	elif room_id == "red_rose_manor":
		if bool(extra_state.get("mirror_haunt", false)):
			draw_rect(Rect2(0, -40, room_width, floor_bottom_y + 120), Color(0.55, 0.06, 0.12, 0.14 + 0.06 * sin(_time * 4.8)))
		var idx: int = 0
		for mk: String in sealed_mirrors.keys():
			if bool(sealed_mirrors[mk]):
				var mx: float = 280.0 + float(idx) * 320.0
				draw_rect(Rect2(mx - 12, 260, 24, 54), Color(0.94, 0.80, 0.38, 0.94))
				draw_rect(Rect2(mx - 12, 260, 24, 54), Color(0.45, 0.22, 0.10, 0.85), false, 1.4)
				draw_line(Vector2(mx, 268), Vector2(mx, 306), Color(0.82, 0.14, 0.16), 2.4)
				draw_line(Vector2(mx - 6, 282), Vector2(mx + 6, 282), Color(0.82, 0.14, 0.16), 2.0)
			idx += 1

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
				draw_line(Vector2(tx, 0), Vector2(cx + (tx - cx) * 0.25, floor_top_y - 30.0), col, 4.0, true)

		if extra_state.has("truth_mirror_hp"):
			var hp: int = int(extra_state.get("truth_mirror_hp", 3))
			var dmg: int = clampi(3 - hp, 0, 3)
			var m_pos := Vector2(room_width * 0.5, 310.0)
			if dmg >= 1:
				draw_line(m_pos, m_pos + Vector2(-46, -68), Color(1.0, 0.92, 0.72, 0.85), 2.2, true)
				draw_line(m_pos, m_pos + Vector2(54, -44), Color(1.0, 0.92, 0.72, 0.85), 2.0, true)
			if dmg >= 2:
				draw_line(m_pos, m_pos + Vector2(-64, 52), Color(1.0, 0.86, 0.58, 0.92), 2.6, true)
				draw_line(m_pos, m_pos + Vector2(68, 66), Color(1.0, 0.86, 0.58, 0.92), 2.4, true)
				draw_circle(m_pos, 32.0 + sin(_time * 8.0) * 6.0, Color(1.0, 0.88, 0.55, 0.28))
			if dmg >= 3:
				draw_circle(m_pos, 140.0, Color(1.0, 0.96, 0.82, 0.45))
				for ray_i: int in range(8):
					var ang: float = float(ray_i) / 8.0 * TAU + _time * 0.6
					draw_line(m_pos, m_pos + Vector2(cos(ang), sin(ang)) * 175.0, Color(1.0, 0.94, 0.72, 0.88), 3.4, true)

	elif room_id == "old_rental" and bool(extra_state.get("chairs_morphed", false)):
		draw_rect(Rect2(0, -40, room_width, floor_bottom_y + 120), Color(0.56, 0.08, 0.12, 0.22))
		var chair_tex: Texture2D = GameAssets.get_prop("red_chair")
		for cx_i: int in [260, 420, 920, 1080]:
			if chair_tex != null:
				var ch: float = 152.0
				var cw: float = ch * float(chair_tex.get_width()) / maxf(1.0, float(chair_tex.get_height()))
				_draw_ellipse(Vector2(float(cx_i), floor_y + 2.0), Vector2(36.0, 10.0), Color(0.0, 0.0, 0.0, 0.44))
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
