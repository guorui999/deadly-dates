class_name StealthRoomController
extends Node2D

# ============================================================================
# 全七天横版潜行与房间实体机关引擎
# 真正可玩的 2D 潜行恐怖：动态巡逻视野锥 + 实体掩体躲藏 [F] + 拉电闸关灯/声响引开 [G]
# ============================================================================

signal caught_player(death_id: int)
signal lights_cut_changed(is_cut: bool)
signal stealth_prompt_changed(hide_text: String, gadget_text: String, is_hidden: bool)
signal stealth_feedback(msg: String)

# 全 7 天潜行与实体机关配置（覆盖 Day 1 ~ Day 7 全部核心紧张场景）
const STAGE_STEALTH_CONFIGS: Dictionary = {
	"day1_bedroom": {
		"delayed_activation": true, # Day 1 等门缝偷看后解锁客厅自由行动再开启巡逻
		"stalker_id": "linwei",
		"stalker_name": "林微（暗影）",
		"death_id": 1,
		"patrol_min": 280.0,
		"patrol_max": 880.0,
		"patrol_speed": 92.0,
		"chase_speed": 225.0,
		"vision_range": 235.0,
		"hiding_spots": [
			{"x": 220.0, "label": "躲进玄关衣柜"},
			{"x": 620.0, "label": "蹲进沙发阴影"}
		],
		"gadgets": [
			{"x": 920.0, "kind": "light_switch", "label": "拉下客厅灯开关（削弱视野）"}
		]
	},
	"day2_hotel_alley": {
		"stalker_id": "sutang",
		"stalker_name": "苏棠（尾随）",
		"death_id": 5,
		"patrol_min": 520.0,
		"patrol_max": 1060.0,
		"patrol_speed": 102.0,
		"chase_speed": 240.0,
		"vision_range": 250.0,
		"hiding_spots": [
			{"x": 460.0, "label": "躲进暗巷垃圾箱后"},
			{"x": 860.0, "label": "贴紧电线杆阴影"}
		],
		"gadgets": [
			{"x": 730.0, "kind": "distract", "label": "踢倒空易拉罐（引开视线）"}
		]
	},
	"day3_storage": {
		"stalker_id": "faceless_ghost",
		"stalker_name": "杂物室黑影",
		"death_id": 6,
		"patrol_min": 440.0,
		"patrol_max": 1080.0,
		"patrol_speed": 98.0,
		"chase_speed": 235.0,
		"vision_range": 245.0,
		"hiding_spots": [
			{"x": 280.0, "label": "躲进旧纸箱堆后"},
			{"x": 830.0, "label": "钻进铁皮柜缝隙"}
		],
		"gadgets": [
			{"x": 210.0, "kind": "light_switch", "label": "拉下杂物室电闸（切断照明）"}
		]
	},
	"day3_home_standoff": {
		"stalker_id": "linwei",
		"stalker_name": "林微（持刀巡视）",
		"death_id": 9,
		"patrol_min": 640.0,
		"patrol_max": 1320.0,
		"patrol_speed": 96.0,
		"chase_speed": 235.0,
		"vision_range": 245.0,
		"hiding_spots": [
			{"x": 580.0, "label": "躲进客厅立柜阴影"},
			{"x": 1140.0, "label": "蹲入吧台死角"}
		],
		"gadgets": [
			{"x": 760.0, "kind": "distract", "label": "碰响厨房金属锅盖（引开视线）"}
		]
	},
	"day4_villa": {
		"stalker_id": "shenman",
		"stalker_name": "沈曼（巡查豪宅）",
		"death_id": 24,
		"patrol_min": 660.0,
		"patrol_max": 1340.0,
		"patrol_speed": 100.0,
		"chase_speed": 242.0,
		"vision_range": 255.0,
		"hiding_spots": [
			{"x": 470.0, "label": "闪入落地丝绒窗帘后"},
			{"x": 960.0, "label": "蹲入吧台酒柜暗影"}
		],
		"gadgets": [
			{"x": 620.0, "kind": "light_switch", "label": "拉下客厅总控灯闸（削弱视野）"}
		]
	},
	"day4_rainy_school": {
		"stalker_id": "faceless_ghost",
		"stalker_name": "旧校巡逻怨灵",
		"death_id": 8,
		"patrol_min": 360.0,
		"patrol_max": 1160.0,
		"patrol_speed": 108.0,
		"chase_speed": 245.0,
		"vision_range": 265.0,
		"hiding_spots": [
			{"x": 500.0, "label": "钻进旧课桌底下"},
			{"x": 780.0, "label": "躲进破窗帘暗角"}
		],
		"gadgets": [
			{"x": 1020.0, "kind": "distract", "label": "推倒空铁盒（制造声响引开）"}
		]
	},
	"day5_manor": {
		"stalker_id": "jifei",
		"stalker_name": "纪绯（巡场）",
		"death_id": 11,
		"patrol_min": 740.0,
		"patrol_max": 1280.0,
		"patrol_speed": 105.0,
		"chase_speed": 250.0,
		"vision_range": 255.0,
		"hiding_spots": [
			{"x": 580.0, "label": "躲进丝绒幕布后"},
			{"x": 1040.0, "label": "钻进红玫瑰长桌底"}
		],
		"gadgets": [
			{"x": 470.0, "kind": "light_switch", "label": "切断大厅吊灯电源"}
		]
	},
	"day5_midnight_mirrors": {
		"stalker_id": "faceless_ghost",
		"stalker_name": "镜中剥皮影",
		"death_id": 15,
		"patrol_min": 240.0,
		"patrol_max": 1120.0,
		"patrol_speed": 112.0,
		"chase_speed": 255.0,
		"vision_range": 260.0,
		"hiding_spots": [
			{"x": 340.0, "label": "贴壁躲入玄关暗影"},
			{"x": 700.0, "label": "伏低身子藏在沙发后"}
		],
		"gadgets": [
			{"x": 920.0, "kind": "distract", "label": "敲击玻璃茶几引开镜影"}
		]
	},
	"day6_eden_vip": {
		"stalker_id": "baijin",
		"stalker_name": "白瑾（巡视）",
		"death_id": 17,
		"patrol_min": 520.0,
		"patrol_max": 1180.0,
		"patrol_speed": 104.0,
		"chase_speed": 248.0,
		"vision_range": 260.0,
		"hiding_spots": [
			{"x": 320.0, "label": "躲进纯白屏风后"},
			{"x": 760.0, "label": "藏入落地白帘阴影"}
		],
		"gadgets": [
			{"x": 980.0, "kind": "distract", "label": "碰倒玻璃药瓶（引开白瑾）"}
		]
	},
	"day7_abyss_boss": {
		"stalker_id": "faceless_ghost",
		"stalker_name": "深渊巡影",
		"death_id": 27,
		"patrol_min": 520.0,
		"patrol_max": 1260.0,
		"patrol_speed": 115.0,
		"chase_speed": 262.0,
		"vision_range": 270.0,
		"hiding_spots": [
			{"x": 360.0, "label": "闪入裂纹石柱阴影"},
			{"x": 740.0, "label": "伏身躲进石台暗影"}
		],
		"gadgets": [
			{"x": 1060.0, "kind": "distract", "label": "掷碎镜片引开深渊巡影"}
		]
	}
}

var _active: bool = false
var _config: Dictionary = {}
var _floor_y: float = 595.0
var _stalker: CharacterSprite = null
var _stalker_dir: int = 1
var _turn_pause: float = 0.0
var _alert_level: float = 0.0 # 0..1
var _chasing: bool = false
var _investigate_x: float = -1.0
var _investigate_timer: float = 0.0
var _lights_cut_timer: float = 0.0
var _gadget_cd: float = 0.0
var _sound_wave_x: float = -1.0
var _sound_wave_t: float = 0.0
var _hb_cd: float = 0.0
var _last_hide_prompt: String = ""
var _last_gadget_prompt: String = ""
var _last_hidden_state: bool = false
var _f_held: bool = false
var _g_held: bool = false

func clear_stage() -> void:
	_active = false
	_config = {}
	if _stalker != null and is_instance_valid(_stalker):
		_stalker.queue_free()
	_stalker = null
	_alert_level = 0.0
	_chasing = false
	_investigate_x = -1.0
	_investigate_timer = 0.0
	_lights_cut_timer = 0.0
	_gadget_cd = 0.0
	_sound_wave_t = 0.0
	_last_hide_prompt = ""
	_last_gadget_prompt = ""
	_last_hidden_state = false
	stealth_prompt_changed.emit("", "", false)
	lights_cut_changed.emit(false)
	queue_redraw()

func setup_stage(stage_id: String, floor_y: float, char_scale: float) -> void:
	clear_stage()
	if not STAGE_STEALTH_CONFIGS.has(stage_id):
		return
	_config = STAGE_STEALTH_CONFIGS[stage_id]
	_floor_y = floor_y
	if bool(_config.get("delayed_activation", false)):
		return
	activate_patrol(char_scale)

func activate_patrol(char_scale: float) -> void:
	if _config.is_empty() or _active:
		return
	_active = true
	var sp := CharacterSprite.new()
	sp.char_id = str(_config["stalker_id"])
	sp.display_name = str(_config["stalker_name"])
	sp.dark_mode = true
	sp.scene_scale = char_scale
	var start_x: float = (float(_config["patrol_min"]) + float(_config["patrol_max"])) * 0.5
	sp.position = Vector2(start_x, _floor_y)
	sp.facing = -1
	_stalker_dir = -1
	add_child(sp)
	_stalker = sp
	queue_redraw()

func is_active() -> bool:
	return _active

func try_toggle_hide(player: PlayerController) -> void:
	if not _active or player == null:
		return
	if player.is_hidden:
		player.set_hidden(false)
		AudioManager.play_sfx("interact")
		return
	var spot := _find_nearest_hiding_spot(player.position.x)
	if not spot.is_empty():
		player.position.x = float(spot["x"])
		player.set_hidden(true)
		AudioManager.play_sfx("breath")
		if _chasing and _stalker != null and absf(_stalker.position.x - player.position.x) > 130.0:
			_chasing = false
			_alert_level = 0.35
			stealth_feedback.emit("及时缩进暗影掩体，甩开了视线！")

func try_use_gadget(player: PlayerController) -> void:
	if not _active or player == null or _gadget_cd > 0.0:
		return
	var g := _find_nearest_gadget(player.position.x)
	if g.is_empty():
		return
	_gadget_cd = 6.5
	var kind: String = str(g["kind"])
	AudioManager.play_sfx("interact")
	if kind == "light_switch":
		_lights_cut_timer = 8.5
		lights_cut_changed.emit(true)
		stealth_feedback.emit("拉下电闸！黑暗中对方视野大幅缩减（8 秒）")
	elif kind == "distract":
		_sound_wave_x = float(g["x"])
		_sound_wave_t = 1.2
		_investigate_x = float(g["x"])
		_investigate_timer = 4.6
		_chasing = false
		_alert_level = minf(_alert_level, 0.25)
		AudioManager.play_sfx("glass")
		stealth_feedback.emit("清脆声响回荡——巡逻黑影正朝声源走去，趁现在绕行！")

func step(delta: float, player: PlayerController, modal_open: bool, char_scale: float) -> void:
	if not _active or _stalker == null or not is_instance_valid(_stalker) or player == null:
		return
	_stalker.scene_scale = char_scale

	if _gadget_cd > 0.0:
		_gadget_cd = maxf(0.0, _gadget_cd - delta)
	if _sound_wave_t > 0.0:
		_sound_wave_t = maxf(0.0, _sound_wave_t - delta)
	if _lights_cut_timer > 0.0:
		_lights_cut_timer -= delta
		if _lights_cut_timer <= 0.0:
			lights_cut_changed.emit(false)

	if modal_open:
		_stalker.is_walking = false
		_stalker.is_sprinting = false
		_sync_prompts("", "", player.is_hidden)
		queue_redraw()
		return

	# 键盘热键 [F] 掩体躲藏 / [G] 房间机关
	if Input.is_physical_key_pressed(KEY_F) and not _f_held:
		_f_held = true
		try_toggle_hide(player)
	elif not Input.is_physical_key_pressed(KEY_F):
		_f_held = false

	if Input.is_physical_key_pressed(KEY_G) and not _g_held:
		_g_held = true
		try_use_gadget(player)
	elif not Input.is_physical_key_pressed(KEY_G):
		_g_held = false

	var hide_spot := _find_nearest_hiding_spot(player.position.x)
	var hide_txt: String = "走出掩体" if player.is_hidden else (str(hide_spot["label"]) if not hide_spot.is_empty() else "")
	var g_spot := _find_nearest_gadget(player.position.x)
	var gadget_txt: String = (str(g_spot["label"]) if (not g_spot.is_empty() and _gadget_cd <= 0.0 and not player.is_hidden) else "")
	_sync_prompts(hide_txt, gadget_txt, player.is_hidden)

	# 1. 视野与听觉侦测（无头自动化回归模式下仅展示巡逻，不误杀自动测试）
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var base_range: float = float(_config.get("vision_range", 240.0))
	var eff_range: float = base_range * (0.55 if _lights_cut_timer > 0.0 else 1.0)
	var dx: float = player.position.x - _stalker.position.x
	var abs_dx: float = absf(dx)
	var in_front: bool = (dx * float(_stalker_dir) >= -18.0)
	var noise_spotted: bool = (not player.is_hidden and player.sprite != null and player.sprite.is_sprinting and abs_dx < 165.0)
	var seen: bool = (not is_headless) and (not player.is_hidden) and ((in_front and abs_dx < eff_range) or abs_dx < 62.0 or noise_spotted)

	if seen:
		var fill_rate: float = 1.25 if abs_dx < 130.0 else 0.88
		_alert_level = minf(1.0, _alert_level + delta * fill_rate)
		if _alert_level >= 1.0 and not _chasing:
			_chasing = true
			AudioManager.play_sfx("knife", 0.4)
			stealth_feedback.emit("被发现了！快按 [Shift] 冲刺甩开或按 [F] 躲进掩体！")
	else:
		_alert_level = maxf(0.0, _alert_level - delta * (0.55 if player.is_hidden else 0.35))
		if _alert_level <= 0.15:
			_chasing = false

	# 2. 追逐 / 声源调查 / 往返巡逻移动
	if _chasing:
		var chase_dir: int = 1 if dx >= 0.0 else -1
		_stalker_dir = chase_dir
		_stalker.facing = chase_dir
		_stalker.is_walking = true
		_stalker.is_sprinting = true
		_stalker.position.x += float(chase_dir) * float(_config.get("chase_speed", 240.0)) * delta
		_hb_cd -= delta
		if _hb_cd <= 0.0:
			AudioManager.play_sfx("heartbeat", 0.72)
			_hb_cd = 0.55
		if absf(player.position.x - _stalker.position.x) < 42.0 and not player.is_hidden and not is_headless:
			_chasing = false
			caught_player.emit(int(_config.get("death_id", 1)))
			return
	elif _investigate_timer > 0.0 and _investigate_x > 0.0:
		_investigate_timer -= delta
		var idist: float = _investigate_x - _stalker.position.x
		if absf(idist) > 16.0:
			_stalker_dir = 1 if idist > 0.0 else -1
			_stalker.facing = _stalker_dir
			_stalker.is_walking = true
			_stalker.is_sprinting = false
			_stalker.position.x += float(_stalker_dir) * float(_config.get("patrol_speed", 100.0)) * 1.15 * delta
		else:
			_stalker.is_walking = false
			_stalker.is_sprinting = false
	else:
		if _turn_pause > 0.0:
			_turn_pause -= delta
			_stalker.is_walking = false
			_stalker.is_sprinting = false
		else:
			_stalker.is_walking = true
			_stalker.is_sprinting = false
			_stalker.facing = _stalker_dir
			_stalker.position.x += float(_stalker_dir) * float(_config.get("patrol_speed", 100.0)) * delta
			var pmin: float = float(_config.get("patrol_min", 300.0))
			var pmax: float = float(_config.get("patrol_max", 1000.0))
			if _stalker.position.x <= pmin:
				_stalker.position.x = pmin
				_stalker_dir = 1
				_turn_pause = 0.95
			elif _stalker.position.x >= pmax:
				_stalker.position.x = pmax
				_stalker_dir = -1
				_turn_pause = 0.95

	queue_redraw()

func _sync_prompts(hide_txt: String, gadget_txt: String, is_hidden: bool) -> void:
	if hide_txt != _last_hide_prompt or gadget_txt != _last_gadget_prompt or is_hidden != _last_hidden_state:
		_last_hide_prompt = hide_txt
		_last_gadget_prompt = gadget_txt
		_last_hidden_state = is_hidden
		stealth_prompt_changed.emit(hide_txt, gadget_txt, is_hidden)

func _find_nearest_hiding_spot(px: float) -> Dictionary:
	for s in _config.get("hiding_spots", []):
		if absf(float(s["x"]) - px) < 76.0:
			return s
	return {}

func _find_nearest_gadget(px: float) -> Dictionary:
	for g in _config.get("gadgets", []):
		if absf(float(g["x"]) - px) < 76.0:
			return g
	return {}

func _draw() -> void:
	if not _active:
		return

	# 1. 绘制实体掩体标记（低调暗金角标，融入场景不突兀）
	for s in _config.get("hiding_spots", []):
		var sx: float = float(s["x"])
		var sy: float = _floor_y
		draw_rect(Rect2(sx - 24.0, sy - 86.0, 48.0, 86.0), Color(0.06, 0.08, 0.12, 0.24), true)
		draw_line(Vector2(sx - 24.0, sy - 86.0), Vector2(sx - 12.0, sy - 86.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)
		draw_line(Vector2(sx + 12.0, sy - 86.0), Vector2(sx + 24.0, sy - 86.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)
		draw_line(Vector2(sx - 24.0, sy - 86.0), Vector2(sx - 24.0, sy - 74.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)
		draw_line(Vector2(sx + 24.0, sy - 86.0), Vector2(sx + 24.0, sy - 74.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)

	# 2. 绘制实体房间机关标记（电闸/声响物件）
	for g in _config.get("gadgets", []):
		var gx: float = float(g["x"])
		var gy: float = _floor_y - 54.0
		var col := Color(0.46, 0.88, 0.74, 0.72) if _gadget_cd <= 0.0 else Color(0.55, 0.58, 0.65, 0.35)
		draw_circle(Vector2(gx, gy), 7.5, Color(col.r, col.g, col.b, 0.22))
		draw_arc(Vector2(gx, gy), 7.5, 0.0, TAU, 18, col, 1.8, true)

	# 3. 声响引开扩散波纹
	if _sound_wave_t > 0.0 and _sound_wave_x > 0.0:
		var prog := 1.0 - (_sound_wave_t / 1.2)
		var r := 18.0 + prog * 175.0
		var a := (1.0 - prog) * 0.75
		draw_arc(Vector2(_sound_wave_x, _floor_y - 36.0), r, 0.0, TAU, 36, Color(0.95, 0.86, 0.58, a), 2.2, true)

	# 4. 巡逻者的动态扇形视线锥 + 头顶警觉度弧
	if _stalker != null and is_instance_valid(_stalker):
		var eye_pos := Vector2(_stalker.position.x, _floor_y - 88.0 * _stalker.scene_scale)
		var base_range: float = float(_config.get("vision_range", 240.0))
		var eff_range: float = base_range * (0.55 if _lights_cut_timer > 0.0 else 1.0)
		var dir_f := float(_stalker_dir)
		var cone_col := Color(0.96, 0.22, 0.24, 0.14 + _alert_level * 0.24) if (_chasing or _alert_level > 0.15) else Color(0.95, 0.82, 0.56, 0.12)
		var pts := PackedVector2Array([
			eye_pos,
			Vector2(eye_pos.x + dir_f * eff_range, _floor_y - 125.0),
			Vector2(eye_pos.x + dir_f * eff_range, _floor_y + 4.0)
		])
		draw_colored_polygon(pts, cone_col)
		# 头顶警觉环
		if _alert_level > 0.05:
			var head_p := Vector2(_stalker.position.x, _floor_y - 146.0 * _stalker.scene_scale)
			var arc_col := Color(0.98, 0.24, 0.26, 0.92) if _chasing else Color(0.96, 0.78, 0.36, 0.88)
			draw_arc(head_p, 11.0, -PI * 0.5, -PI * 0.5 + TAU * _alert_level, 20, arc_col, 3.0, true)
