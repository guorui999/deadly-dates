class_name StealthRoomController
extends Node2D

# ============================================================================
# 全七天横版潜行与差异化恐怖 AI 引擎（6 种专属行为模式 + 实体掩体 + 房间机关）
# 1. sound_hunter     (林微): 极度听觉敏感，疾跑/连续脚步触发声纹锁定与疾速回头
# 2. stalker_shadow   (苏棠/沈曼): 周期性回眸盯梢（红眼预警闪光），防盲目尾随
# 3. light_phobia     (杂物室黑影/旧校怨灵): 畏光！用手电直照可灼伤硬直 2.6 秒
# 4. chainsaw_rush    (纪绯): 周期蓄力红光预警后高速直线冲锋，需躲掩体或断电打断
# 5. mirror_weeping   (镜中剥皮影/深渊巡影): 不可背对！直视时减速颤抖，背对瞬间加速扑杀
# 6. hallucination_fog(白瑾): 周期释放神经迷雾扩大警戒并扭曲视野，掩体/机关可规避
# ============================================================================

signal caught_player(death_id: int)
signal lights_cut_changed(is_cut: bool)
signal stealth_prompt_changed(hide_text: String, gadget_text: String, is_hidden: bool)
signal stealth_feedback(msg: String)
signal proximity_tension_changed(tension: float, is_chasing: bool, mist_active: bool)
signal scare_flash_requested(stalker_id: String, intensity: float)

const STAGE_STEALTH_CONFIGS: Dictionary = {
	"day1_bedroom": {
		"delayed_activation": true,
		"ai_mode": "sound_hunter",
		"ai_hint": "林微对脚步声极度敏感——轻步移动，切勿在她附近疾跑！",
		"stalker_id": "linwei",
		"stalker_name": "林微（暗影）",
		"death_id": 1,
		"patrol_min": 280.0,
		"patrol_max": 880.0,
		"patrol_speed": 90.0,
		"chase_speed": 225.0,
		"vision_range": 215.0,
		"hiding_spots": [
			{"x": 220.0, "label": "躲进玄关衣柜"},
			{"x": 620.0, "label": "蹲进沙发阴影"}
		],
		"gadgets": [
			{"x": 920.0, "kind": "light_switch", "label": "拉下客厅灯开关（削弱视野）"}
		]
	},
	"day2_hotel_alley": {
		"ai_mode": "stalker_shadow",
		"ai_hint": "苏棠会突然回头张望——看到红光预警立刻停步或躲进掩体！",
		"stalker_id": "sutang",
		"stalker_name": "苏棠（尾随）",
		"death_id": 5,
		"patrol_min": 520.0,
		"patrol_max": 1060.0,
		"patrol_speed": 100.0,
		"chase_speed": 240.0,
		"vision_range": 245.0,
		"hiding_spots": [
			{"x": 460.0, "label": "躲进暗巷垃圾箱后"},
			{"x": 860.0, "label": "贴紧电线杆阴影"}
		],
		"gadgets": [
			{"x": 730.0, "kind": "distract", "label": "踢倒空易拉罐（引开视线）"}
		]
	},
	"day3_storage": {
		"ai_mode": "light_phobia",
		"ai_hint": "杂物室黑影畏惧强光——开启手电正面对准它可使其灼伤硬直！",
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
		"ai_mode": "sound_hunter",
		"ai_hint": "林微正持刀听声辨位——脚步声会立刻招来她，善用锅盖引开！",
		"stalker_id": "linwei",
		"stalker_name": "林微（持刀巡视）",
		"death_id": 9,
		"patrol_min": 640.0,
		"patrol_max": 1320.0,
		"patrol_speed": 96.0,
		"chase_speed": 235.0,
		"vision_range": 225.0,
		"hiding_spots": [
			{"x": 580.0, "label": "躲进客厅立柜阴影"},
			{"x": 1140.0, "label": "蹲入吧台死角"}
		],
		"gadgets": [
			{"x": 760.0, "kind": "distract", "label": "碰响厨房金属锅盖（引开视线）"}
		]
	},
	"day4_villa": {
		"ai_mode": "stalker_shadow",
		"ai_hint": "沈曼警觉性极高且频繁回眸——别紧贴她身后，善用窗帘与灯闸！",
		"stalker_id": "shenman",
		"stalker_name": "沈曼（巡查豪宅）",
		"death_id": 24,
		"patrol_min": 660.0,
		"patrol_max": 1340.0,
		"patrol_speed": 102.0,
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
		"ai_mode": "light_phobia",
		"ai_hint": "暴雨旧校怨灵极度畏光——用手电照射驱退它，或躲进课桌底下！",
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
		"ai_mode": "chainsaw_rush",
		"ai_hint": "纪绯会周期性拉响电锯红光蓄力并直线冲锋——立刻钻入掩体或断电！",
		"stalker_id": "jifei",
		"stalker_name": "纪绯（巡场）",
		"death_id": 11,
		"patrol_min": 740.0,
		"patrol_max": 1280.0,
		"patrol_speed": 104.0,
		"chase_speed": 250.0,
		"vision_range": 250.0,
		"hiding_spots": [
			{"x": 580.0, "label": "躲进丝绒幕布后"},
			{"x": 1040.0, "label": "钻进红玫瑰长桌底"}
		],
		"gadgets": [
			{"x": 470.0, "kind": "light_switch", "label": "切断大厅吊灯电源"}
		]
	},
	"day5_midnight_mirrors": {
		"ai_mode": "mirror_weeping",
		"ai_hint": "切忌背对镜中剥皮影！面向它可延缓其逼近，背对瞬间它会高速扑来！",
		"stalker_id": "faceless_ghost",
		"stalker_name": "镜中剥皮影",
		"death_id": 15,
		"patrol_min": 240.0,
		"patrol_max": 1120.0,
		"patrol_speed": 108.0,
		"chase_speed": 255.0,
		"vision_range": 255.0,
		"hiding_spots": [
			{"x": 340.0, "label": "贴壁躲入玄关暗影"},
			{"x": 700.0, "label": "伏低身子藏在沙发后"}
		],
		"gadgets": [
			{"x": 920.0, "kind": "distract", "label": "敲击玻璃茶几引开镜影"}
		]
	},
	"day6_eden_vip": {
		"ai_mode": "hallucination_fog",
		"ai_hint": "白瑾会定时释放致幻甜雾放大警戒——雾起时躲入屏风后或碰倒药瓶！",
		"stalker_id": "baijin",
		"stalker_name": "白瑾（巡视）",
		"death_id": 17,
		"patrol_min": 520.0,
		"patrol_max": 1180.0,
		"patrol_speed": 102.0,
		"chase_speed": 248.0,
		"vision_range": 255.0,
		"hiding_spots": [
			{"x": 320.0, "label": "躲进纯白屏风后"},
			{"x": 760.0, "label": "藏入落地白帘阴影"}
		],
		"gadgets": [
			{"x": 980.0, "kind": "distract", "label": "碰倒玻璃药瓶（引开白瑾）"}
		]
	},
	"day7_abyss_boss": {
		"ai_mode": "mirror_weeping",
		"ai_hint": "深渊巡影在被注视时会凝滞，背对则会瞬间撕裂空间扑来！",
		"stalker_id": "faceless_ghost",
		"stalker_name": "深渊巡影",
		"death_id": 27,
		"patrol_min": 520.0,
		"patrol_max": 1260.0,
		"patrol_speed": 114.0,
		"chase_speed": 262.0,
		"vision_range": 268.0,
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
var _ai_mode: String = "sound_hunter"
var _floor_y: float = 595.0
var _stalker: CharacterSprite = null
var _stalker_dir: int = 1
var _turn_pause: float = 0.0
var _alert_level: float = 0.0
var _chasing: bool = false
var _investigate_x: float = -1.0
var _investigate_timer: float = 0.0
var _lights_cut_timer: float = 0.0
var _gadget_cd: float = 0.0
var _sound_wave_x: float = -1.0
var _sound_wave_t: float = 0.0
var _player_noise_t: float = 0.0
var _player_noise_x: float = -1.0

# 专属恐怖机制状态
var _stun_timer: float = 0.0
var _stun_cd: float = 0.0
var _glance_cd: float = 4.2
var _glance_warn_t: float = 0.0
var _glance_active_t: float = 0.0
var _rush_cd: float = 6.2
var _rush_charge_t: float = 0.0
var _rush_active_t: float = 0.0
var _rush_dir: int = -1
var _mist_cd: float = 6.8
var _mist_active_t: float = 0.0
var _mist_suppressed: bool = false
var _speed_debuff_mult: float = 1.0
var _weeping_surge: bool = false
var _weeping_frozen: bool = false
var _close_call_cd: float = 0.0

# 听觉压迫（脚步声 & 心跳）
var _hb_cd: float = 0.0
var _step_sfx_cd: float = 0.0
var _last_hide_prompt: String = ""
var _last_gadget_prompt: String = ""
var _last_hidden_state: bool = false
var _f_held: bool = false
var _g_held: bool = false

func clear_stage() -> void:
	_active = false
	_config = {}
	_ai_mode = "sound_hunter"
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
	_player_noise_t = 0.0
	_stun_timer = 0.0
	_stun_cd = 0.0
	_glance_cd = 4.2
	_glance_warn_t = 0.0
	_glance_active_t = 0.0
	_rush_cd = 6.2
	_rush_charge_t = 0.0
	_rush_active_t = 0.0
	_mist_cd = 6.8
	_mist_active_t = 0.0
	_mist_suppressed = false
	_speed_debuff_mult = 1.0
	_weeping_surge = false
	_weeping_frozen = false
	_close_call_cd = 0.0
	_hb_cd = 0.0
	_step_sfx_cd = 0.0
	_last_hide_prompt = ""
	_last_gadget_prompt = ""
	_last_hidden_state = false
	stealth_prompt_changed.emit("", "", false)
	lights_cut_changed.emit(false)
	proximity_tension_changed.emit(0.0, false, false)
	queue_redraw()

func setup_stage(stage_id: String, floor_y: float, char_scale: float) -> void:
	clear_stage()
	if not STAGE_STEALTH_CONFIGS.has(stage_id):
		return
	_config = STAGE_STEALTH_CONFIGS[stage_id]
	_ai_mode = str(_config.get("ai_mode", "sound_hunter"))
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
	var hint: String = str(_config.get("ai_hint", ""))
	if hint != "" and DisplayServer.get_name() != "headless":
		stealth_feedback.emit(hint)
	queue_redraw()

func apply_item_weaken(mode: String) -> void:
	if not _active:
		return
	if mode == "suppress_mist":
		_mist_suppressed = true
		_mist_active_t = 0.0
		_speed_debuff_mult = minf(_speed_debuff_mult, 0.85)
	elif mode == "slow_and_stun":
		_stun_timer = maxf(_stun_timer, 3.8)
		_chasing = false
		_alert_level = 0.0
		_speed_debuff_mult = minf(_speed_debuff_mult, 0.72)
	elif mode == "lights_boost":
		_stun_timer = maxf(_stun_timer, 3.2)
		_speed_debuff_mult = minf(_speed_debuff_mult, 0.78)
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
		if _chasing and _stalker != null and absf(_stalker.position.x - player.position.x) > 120.0:
			_chasing = false
			_rush_active_t = 0.0
			_alert_level = 0.30
			stealth_feedback.emit("及时缩进暗影掩体，屏住呼吸躲过了视线！")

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
		_rush_charge_t = 0.0
		_rush_active_t = 0.0
		lights_cut_changed.emit(true)
		stealth_feedback.emit("拉下电闸！黑暗中对方视野大幅缩减（8 秒）")
	elif kind == "distract":
		_sound_wave_x = float(g["x"])
		_sound_wave_t = 1.2
		_investigate_x = float(g["x"])
		_investigate_timer = 4.8
		_chasing = false
		_rush_charge_t = 0.0
		_alert_level = minf(_alert_level, 0.22)
		AudioManager.play_sfx("glass")
		stealth_feedback.emit("清脆声响回荡——追踪者正朝声源走去，趁现在绕行！")

func step(delta: float, player: PlayerController, modal_open: bool, char_scale: float) -> void:
	if not _active or _stalker == null or not is_instance_valid(_stalker) or player == null:
		return
	_stalker.scene_scale = char_scale

	if _gadget_cd > 0.0:
		_gadget_cd = maxf(0.0, _gadget_cd - delta)
	if _sound_wave_t > 0.0:
		_sound_wave_t = maxf(0.0, _sound_wave_t - delta)
	if _player_noise_t > 0.0:
		_player_noise_t = maxf(0.0, _player_noise_t - delta)
	if _stun_cd > 0.0:
		_stun_cd = maxf(0.0, _stun_cd - delta)
	if _close_call_cd > 0.0:
		_close_call_cd = maxf(0.0, _close_call_cd - delta)
	if _lights_cut_timer > 0.0:
		_lights_cut_timer -= delta
		if _lights_cut_timer <= 0.0:
			lights_cut_changed.emit(false)

	if modal_open:
		_stalker.is_walking = false
		_stalker.is_sprinting = false
		_sync_prompts("", "", player.is_hidden)
		proximity_tension_changed.emit(0.0, false, false)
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

	var is_headless: bool = DisplayServer.get_name() == "headless"
	var dx: float = player.position.x - _stalker.position.x
	var abs_dx: float = absf(dx)
	var stereo_pan: float = clampf((_stalker.position.x - player.position.x) / 340.0, -0.85, 0.85)
	var proximity: float = clampf(1.0 - (abs_dx / 420.0), 0.0, 1.0)

	# ------------------------------------------------------------------
	# 专属机制 A: 畏光硬直（light_phobia）
	# ------------------------------------------------------------------
	if _ai_mode == "light_phobia" and _stun_timer <= 0.0 and _stun_cd <= 0.0 and not player.is_hidden:
		var facing_stalker: bool = (player.sprite != null and float(player.sprite.facing) * (-dx) > 0.0)
		if player.flashlight_on and facing_stalker and abs_dx < 265.0:
			_stun_timer = 2.6
			_stun_cd = 5.5
			_chasing = false
			_alert_level = 0.0
			AudioManager.play_sfx("whisper", stereo_pan)
			stealth_feedback.emit("强光灼伤了暗影！趁它硬直（2.6 秒）立刻绕过！")

	if _stun_timer > 0.0:
		_stun_timer -= delta
		_stalker.is_walking = false
		_stalker.is_sprinting = false
		_stalker.modulate = Color(1.4, 1.4, 1.6, 0.55 + sin(_stun_timer * 28.0) * 0.35)
		proximity_tension_changed.emit(proximity * 0.35, false, false)
		queue_redraw()
		return
	else:
		_stalker.modulate = Color(1, 1, 1, 1)

	# ------------------------------------------------------------------
	# 专属机制 B: 周期回眸盯梢（stalker_shadow）
	# ------------------------------------------------------------------
	if _ai_mode == "stalker_shadow" and not _chasing:
		if _glance_active_t > 0.0:
			_glance_active_t -= delta
			if _glance_active_t <= 0.0:
				_stalker_dir = -_stalker_dir
				_stalker.facing = _stalker_dir
				_glance_cd = randf_range(3.8, 5.4)
		elif _glance_warn_t > 0.0:
			_glance_warn_t -= delta
			if _glance_warn_t <= 0.0:
				_stalker_dir = -_stalker_dir
				_stalker.facing = _stalker_dir
				_glance_active_t = 1.25
				AudioManager.play_sfx("interact", stereo_pan)
		else:
			_glance_cd -= delta
			if _glance_cd <= 0.0:
				_glance_warn_t = 0.60

	# ------------------------------------------------------------------
	# 专属机制 C: 暴怒电锯冲锋（chainsaw_rush）
	# ------------------------------------------------------------------
	if _ai_mode == "chainsaw_rush":
		if _rush_active_t > 0.0:
			_rush_active_t -= delta
			_stalker_dir = _rush_dir
			_stalker.facing = _rush_dir
			_stalker.is_walking = true
			_stalker.is_sprinting = true
			_stalker.position.x = clampf(_stalker.position.x + float(_rush_dir) * 375.0 * _speed_debuff_mult * delta, float(_config["patrol_min"]) - 90.0, float(_config["patrol_max"]) + 90.0)
			if absf(player.position.x - _stalker.position.x) < 46.0 and not player.is_hidden and not is_headless:
				_rush_active_t = 0.0
				scare_flash_requested.emit(str(_config["stalker_id"]), 1.0)
				caught_player.emit(int(_config.get("death_id", 11)))
				return
			proximity_tension_changed.emit(1.0, true, false)
			queue_redraw()
			return
		elif _rush_charge_t > 0.0:
			_rush_charge_t -= delta
			_stalker.is_walking = false
			_stalker.is_sprinting = false
			_stalker.facing = _rush_dir
			if _rush_charge_t <= 0.0:
				_rush_active_t = 0.92
				_rush_cd = 6.8
				AudioManager.play_sfx("chainsaw", stereo_pan)
				stealth_feedback.emit("电锯轰鸣冲锋！立刻躲进掩体！")
			proximity_tension_changed.emit(maxf(proximity, 0.72), true, false)
			queue_redraw()
			return
		elif not _chasing and _lights_cut_timer <= 0.0:
			_rush_cd -= delta
			if _rush_cd <= 0.0 and abs_dx < 460.0:
				_rush_charge_t = 0.95
				_rush_dir = 1 if dx >= 0.0 else -1
				AudioManager.play_sfx("chainsaw", stereo_pan)

	# ------------------------------------------------------------------
	# 专属机制 D: 神经致幻迷雾（hallucination_fog）
	# ------------------------------------------------------------------
	if _ai_mode == "hallucination_fog" and not _mist_suppressed:
		if _mist_active_t > 0.0:
			_mist_active_t -= delta
		else:
			_mist_cd -= delta
			if _mist_cd <= 0.0:
				_mist_active_t = 3.4
				_mist_cd = 7.4
				AudioManager.play_sfx("whisper", stereo_pan)
				stealth_feedback.emit("淡紫色神经迷雾弥漫！白瑾警戒范围扩大，快躲入屏风！")

	# ------------------------------------------------------------------
	# 专属机制 E: 镜影凝视 / 不可背对（mirror_weeping）
	# ------------------------------------------------------------------
	_weeping_surge = false
	_weeping_frozen = false
	if _ai_mode == "mirror_weeping" and not player.is_hidden and abs_dx < 420.0:
		var player_facing_stalker: bool = (player.sprite != null and float(player.sprite.facing) * (-dx) > 0.0)
		if player_facing_stalker:
			_weeping_frozen = true
		else:
			_weeping_surge = true

	# ------------------------------------------------------------------
	# 1. 视野与听觉侦测
	# ------------------------------------------------------------------
	var base_range: float = float(_config.get("vision_range", 240.0))
	var eff_range: float = base_range * (0.55 if _lights_cut_timer > 0.0 else 1.0)
	if _mist_active_t > 0.0:
		eff_range *= 1.24
	var in_front: bool = (dx * float(_stalker_dir) >= -18.0)

	# 听觉猎手（sound_hunter）对脚步声高度敏感
	var player_moving: bool = (player.sprite != null and player.sprite.is_walking)
	var player_sprinting: bool = (player.sprite != null and player.sprite.is_sprinting)
	var heard_dist: float = 340.0 if _ai_mode == "sound_hunter" else 170.0
	var noise_spotted: bool = (not player.is_hidden and player_sprinting and abs_dx < heard_dist)
	if _ai_mode == "sound_hunter" and not player.is_hidden and player_moving and abs_dx < 210.0 and not _chasing:
		if _player_noise_t <= 0.0:
			_player_noise_x = player.position.x
			_player_noise_t = 0.85
			_investigate_x = player.position.x
			_investigate_timer = 2.6
			AudioManager.play_sfx("interact", stereo_pan)
			stealth_feedback.emit("脚步声惊动了林微！她正朝刚才发声的位置走来！")

	var seen: bool = (not is_headless) and (not player.is_hidden) and ((in_front and abs_dx < eff_range) or abs_dx < 62.0 or noise_spotted or _weeping_surge)

	if seen:
		var fill_rate: float = 1.28 if abs_dx < 130.0 else 0.90
		if _weeping_surge:
			fill_rate = 1.65
		elif _weeping_frozen:
			fill_rate = 0.25
		_alert_level = minf(1.0, _alert_level + delta * fill_rate)
		if _alert_level >= 1.0 and not _chasing:
			_chasing = true
			AudioManager.play_sfx("knife", stereo_pan)
			scare_flash_requested.emit(str(_config["stalker_id"]), 0.45)
			stealth_feedback.emit("被发现了！快按 [Shift] 冲刺甩开或按 [F] 躲进掩体！")
	else:
		_alert_level = maxf(0.0, _alert_level - delta * (0.58 if player.is_hidden else 0.36))
		if _alert_level <= 0.15:
			_chasing = false

	# ------------------------------------------------------------------
	# 2. 追逐 / 声源调查 / 往返巡逻移动
	# ------------------------------------------------------------------
	var move_mult: float = _speed_debuff_mult
	if _weeping_frozen:
		move_mult *= 0.18
	elif _weeping_surge:
		move_mult *= 1.52

	var stalker_moving: bool = false
	if _chasing or _weeping_surge:
		var chase_dir: int = 1 if dx >= 0.0 else -1
		_stalker_dir = chase_dir
		_stalker.facing = chase_dir
		_stalker.is_walking = true
		_stalker.is_sprinting = not _weeping_frozen
		stalker_moving = true
		_stalker.position.x += float(chase_dir) * float(_config.get("chase_speed", 240.0)) * move_mult * delta
		if absf(player.position.x - _stalker.position.x) < 42.0 and not player.is_hidden and not is_headless:
			_chasing = false
			scare_flash_requested.emit(str(_config["stalker_id"]), 1.0)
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
			stalker_moving = true
			_stalker.position.x += float(_stalker_dir) * float(_config.get("patrol_speed", 100.0)) * 1.15 * move_mult * delta
		else:
			_stalker.is_walking = false
			_stalker.is_sprinting = false
	elif _glance_active_t > 0.0 or _glance_warn_t > 0.0:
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
			stalker_moving = true
			_stalker.position.x += float(_stalker_dir) * float(_config.get("patrol_speed", 100.0)) * move_mult * delta
			var pmin: float = float(_config.get("patrol_min", 300.0))
			var pmax: float = float(_config.get("patrol_max", 1000.0))
			if _stalker.position.x <= pmin:
				_stalker.position.x = pmin
				_stalker_dir = 1
				_turn_pause = 0.90
			elif _stalker.position.x >= pmax:
				_stalker.position.x = pmax
				_stalker_dir = -1
				_turn_pause = 0.90

	# ------------------------------------------------------------------
	# 3. 距离衰减立体声脚步 + 递进心跳压迫 + 躲藏擦肩而过紧张演出
	# ------------------------------------------------------------------
	if not is_headless:
		if stalker_moving and abs_dx < 420.0:
			_step_sfx_cd -= delta
			if _step_sfx_cd <= 0.0:
				AudioManager.play_sfx("footstep", stereo_pan)
				_step_sfx_cd = 0.24 if (_chasing or _weeping_surge) else lerpf(0.62, 0.36, proximity)
		else:
			_step_sfx_cd = 0.08

		var tension_val: float = maxf(proximity * (0.88 if player.is_hidden else 0.72), _alert_level)
		if _chasing or _weeping_surge:
			tension_val = 1.0
		if tension_val > 0.28:
			_hb_cd -= delta
			if _hb_cd <= 0.0:
				AudioManager.play_sfx("heartbeat", stereo_pan * 0.5)
				_hb_cd = lerpf(1.25, 0.42, clampf(tension_val, 0.0, 1.0))
		else:
			_hb_cd = 0.0

		if player.is_hidden and abs_dx < 110.0 and _close_call_cd <= 0.0:
			_close_call_cd = 5.5
			AudioManager.play_sfx("breath", 0.0)
			stealth_feedback.emit("……脚步声就在掩体门外停顿了一秒，屏住呼吸别出声！")

		proximity_tension_changed.emit(tension_val, _chasing or _weeping_surge, _mist_active_t > 0.0)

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

	# 1. 绘制实体掩体标记（低调暗金角标）
	for s in _config.get("hiding_spots", []):
		var sx: float = float(s["x"])
		var sy: float = _floor_y
		draw_rect(Rect2(sx - 24.0, sy - 86.0, 48.0, 86.0), Color(0.06, 0.08, 0.12, 0.24), true)
		draw_line(Vector2(sx - 24.0, sy - 86.0), Vector2(sx - 12.0, sy - 86.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)
		draw_line(Vector2(sx + 12.0, sy - 86.0), Vector2(sx + 24.0, sy - 86.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)
		draw_line(Vector2(sx - 24.0, sy - 86.0), Vector2(sx - 24.0, sy - 74.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)
		draw_line(Vector2(sx + 24.0, sy - 86.0), Vector2(sx + 24.0, sy - 74.0), Color(0.86, 0.78, 0.56, 0.55), 1.8)

	# 2. 绘制实体房间机关标记
	for g in _config.get("gadgets", []):
		var gx: float = float(g["x"])
		var gy: float = _floor_y - 54.0
		var col := Color(0.46, 0.88, 0.74, 0.72) if _gadget_cd <= 0.0 else Color(0.55, 0.58, 0.65, 0.35)
		draw_circle(Vector2(gx, gy), 7.5, Color(col.r, col.g, col.b, 0.22))
		draw_arc(Vector2(gx, gy), 7.5, 0.0, TAU, 18, col, 1.8, true)

	# 3. 声响引开波纹 & 玩家脚步惊动波纹
	if _sound_wave_t > 0.0 and _sound_wave_x > 0.0:
		var prog := 1.0 - (_sound_wave_t / 1.2)
		draw_arc(Vector2(_sound_wave_x, _floor_y - 36.0), 18.0 + prog * 175.0, 0.0, TAU, 36, Color(0.95, 0.86, 0.58, (1.0 - prog) * 0.75), 2.2, true)
	if _player_noise_t > 0.0 and _player_noise_x > 0.0:
		var pprog := 1.0 - (_player_noise_t / 0.85)
		draw_arc(Vector2(_player_noise_x, _floor_y - 18.0), 14.0 + pprog * 110.0, 0.0, TAU, 28, Color(0.96, 0.32, 0.34, (1.0 - pprog) * 0.78), 2.0, true)

	# 4. 巡逻者的动态视线锥 + 专属恐怖机制可视化预警
	if _stalker != null and is_instance_valid(_stalker):
		var eye_pos := Vector2(_stalker.position.x, _floor_y - 88.0 * _stalker.scene_scale)
		var base_range: float = float(_config.get("vision_range", 240.0))
		var eff_range: float = base_range * (0.55 if _lights_cut_timer > 0.0 else 1.0)
		if _mist_active_t > 0.0:
			eff_range *= 1.24
		var dir_f := float(_stalker_dir)

		if _stun_timer > 0.0:
			# 畏光灼伤白光环
			draw_arc(eye_pos, 32.0, 0.0, TAU, 24, Color(0.86, 0.96, 1.0, 0.85), 3.0, true)
		else:
			var cone_col := Color(0.96, 0.22, 0.24, 0.16 + _alert_level * 0.24) if (_chasing or _alert_level > 0.15 or _weeping_surge) else Color(0.95, 0.82, 0.56, 0.12)
			if _mist_active_t > 0.0:
				cone_col = Color(0.76, 0.42, 0.92, 0.22)
			var pts := PackedVector2Array([
				eye_pos,
				Vector2(eye_pos.x + dir_f * eff_range, _floor_y - 125.0),
				Vector2(eye_pos.x + dir_f * eff_range, _floor_y + 4.0)
			])
			draw_colored_polygon(pts, cone_col)

		# 专属预警：回眸闪光
		if _glance_warn_t > 0.0:
			draw_circle(eye_pos, 10.0, Color(1.0, 0.25, 0.28, 0.85))
			draw_arc(eye_pos, 22.0, 0.0, TAU, 18, Color(1.0, 0.78, 0.35, 0.90), 2.2, true)

		# 专属预警：电锯红光冲锋轨道
		if _rush_charge_t > 0.0:
			var rdir := float(_rush_dir)
			draw_rect(Rect2(eye_pos.x if rdir > 0.0 else eye_pos.x - 360.0, _floor_y - 96.0, 360.0, 96.0), Color(0.96, 0.14, 0.18, 0.22), true)
			draw_line(Vector2(eye_pos.x, _floor_y - 48.0), Vector2(eye_pos.x + rdir * 360.0, _floor_y - 48.0), Color(1.0, 0.28, 0.28, 0.85), 2.5)

		# 专属预警：镜影凝视紫红波纹
		if _weeping_surge:
			draw_arc(eye_pos, 38.0, 0.0, TAU, 24, Color(0.88, 0.22, 0.96, 0.82), 2.6, true)
		elif _weeping_frozen:
			draw_arc(eye_pos, 26.0, 0.0, TAU, 20, Color(0.56, 0.88, 0.98, 0.65), 1.8, true)

		# 专属预警：白瑾致幻迷雾圈
		if _mist_active_t > 0.0:
			draw_circle(Vector2(_stalker.position.x, _floor_y - 54.0), 165.0, Color(0.62, 0.32, 0.82, 0.14))

		# 头顶警觉环
		if _alert_level > 0.05:
			var head_p := Vector2(_stalker.position.x, _floor_y - 146.0 * _stalker.scene_scale)
			var arc_col := Color(0.98, 0.24, 0.26, 0.92) if _chasing else Color(0.96, 0.78, 0.36, 0.88)
			draw_arc(head_p, 11.0, -PI * 0.5, -PI * 0.5 + TAU * _alert_level, 20, arc_col, 3.0, true)
