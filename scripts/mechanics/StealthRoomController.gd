class_name StealthRoomController
extends Node2D

# ============================================================================
# 全七天 2.5D 空间潜行与差异化恐怖 AI 引擎（6 种专属行为模式 + 2.5D 掩体 + 房间机关）
# 1. sound_hunter     (林微): 极度听觉敏感，疾跑/连续脚步触发 2.5D 声纹锁定与疾速回头
# 2. stalker_shadow   (苏棠/沈曼): 周期性回眸盯梢（红眼预警闪光 + 2.5D 地面视线扇区）
# 3. light_phobia     (杂物室黑影/旧校怨灵): 畏光！用 360° 2.5D 手电直照可灼伤硬直 2.6 秒
# 4. chainsaw_rush    (纪绯): 周期蓄力红光预警后沿 2.5D 危险车道直线冲锋，可上下侧移躲避或躲掩体/断电
# 5. mirror_weeping   (镜中剥皮影/深渊巡影): 不可背对！2.5D 朝向直视时减速颤抖，背对瞬间加速扑杀
# 6. hallucination_fog(白瑾): 周期释放 2.5D 神经迷雾扩大警戒并扭曲视野，掩体/机关可规避
# ============================================================================

signal caught_player(death_id: int)
signal lights_cut_changed(is_cut: bool)
signal stealth_prompt_changed(hide_text: String, gadget_text: String, is_hidden: bool)
signal stealth_feedback(msg: String)
signal proximity_tension_changed(tension: float, is_chasing: bool, mist_active: bool)
signal scare_flash_requested(stalker_id: String, intensity: float)
signal flash_burst_requested(pos: Vector2, is_perfect_counter: bool)

const STAGE_STEALTH_CONFIGS: Dictionary = {
	"day1_bedroom": {
		"delayed_activation": true,
		"ai_mode": "sound_hunter",
		"ai_hint": "屋里安静得可怕，任何急促的脚步声都可能惊动她……",
		"stalker_id": "linwei",
		"stalker_name": "林微（暗影）",
		"death_id": 1,
		"patrol_min": 280.0,
		"patrol_max": 880.0,
		"patrol_y": 598.0,
		"patrol_speed": 90.0,
		"chase_speed": 225.0,
		"vision_range": 225.0,
		"hiding_spots": [
			{"x": 225.0, "y": 534.0, "label": "躲进玄关衣柜"},
			{"x": 570.0, "y": 566.0, "label": "蹲进沙发阴影"}
		],
		"gadgets": [
			{"x": 920.0, "y": 510.0, "kind": "light_switch", "label": "按灭客厅灯开关"}
		]
	},
	"day2_hotel_alley": {
		"ai_mode": "stalker_shadow",
		"ai_hint": "她随时可能回头张望，留意地面视线扇区并借纵深绕行。",
		"stalker_id": "sutang",
		"stalker_name": "苏棠（尾随）",
		"death_id": 5,
		"patrol_min": 520.0,
		"patrol_max": 1060.0,
		"patrol_y": 592.0,
		"patrol_speed": 100.0,
		"chase_speed": 240.0,
		"vision_range": 250.0,
		"hiding_spots": [
			{"x": 460.0, "y": 518.0, "label": "躲进暗巷垃圾箱后"},
			{"x": 860.0, "y": 522.0, "label": "贴紧电线杆阴影"}
		],
		"gadgets": [
			{"x": 730.0, "y": 635.0, "kind": "distract", "label": "踢倒路边空易拉罐"}
		]
	},
	"day3_storage": {
		"ai_mode": "light_phobia",
		"ai_hint": "黑暗里的影子似乎在躲避手电光束……",
		"stalker_id": "faceless_ghost",
		"stalker_name": "杂物室黑影",
		"death_id": 6,
		"patrol_min": 440.0,
		"patrol_max": 1080.0,
		"patrol_y": 602.0,
		"patrol_speed": 98.0,
		"chase_speed": 235.0,
		"vision_range": 248.0,
		"hiding_spots": [
			{"x": 280.0, "y": 526.0, "label": "躲进旧纸箱堆后"},
			{"x": 830.0, "y": 572.0, "label": "钻进铁皮柜缝隙"}
		],
		"gadgets": [
			{"x": 210.0, "y": 518.0, "kind": "light_switch", "label": "拉下杂物室电闸"}
		]
	},
	"day3_home_standoff": {
		"ai_mode": "sound_hunter",
		"ai_hint": "她在凝神听着屋里的动静，放轻脚步，或制造声响转移她的注意。",
		"stalker_id": "linwei",
		"stalker_name": "林微（持刀巡视）",
		"death_id": 9,
		"patrol_min": 640.0,
		"patrol_max": 1320.0,
		"patrol_y": 604.0,
		"patrol_speed": 96.0,
		"chase_speed": 235.0,
		"vision_range": 230.0,
		"hiding_spots": [
			{"x": 570.0, "y": 566.0, "label": "躲进客厅沙发阴影"},
			{"x": 1140.0, "y": 524.0, "label": "蹲入吧台死角"}
		],
		"gadgets": [
			{"x": 760.0, "y": 518.0, "kind": "distract", "label": "碰响厨房金属锅盖"}
		]
	},
	"day4_villa": {
		"ai_mode": "stalker_shadow",
		"ai_hint": "沈曼警觉性很高，借家具与立柱的纵深视野差绕行。",
		"stalker_id": "shenman",
		"stalker_name": "沈曼（巡查豪宅）",
		"death_id": 24,
		"patrol_min": 660.0,
		"patrol_max": 1340.0,
		"patrol_y": 606.0,
		"patrol_speed": 102.0,
		"chase_speed": 242.0,
		"vision_range": 258.0,
		"hiding_spots": [
			{"x": 470.0, "y": 576.0, "label": "闪入沙发幕影后"},
			{"x": 960.0, "y": 580.0, "label": "蹲入立柱酒柜暗影"}
		],
		"gadgets": [
			{"x": 620.0, "y": 510.0, "kind": "light_switch", "label": "拉下客厅总控灯闸（削弱视野）"}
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
		"patrol_y": 598.0,
		"patrol_speed": 108.0,
		"chase_speed": 245.0,
		"vision_range": 265.0,
		"hiding_spots": [
			{"x": 500.0, "y": 530.0, "label": "钻进旧课桌底下"},
			{"x": 780.0, "y": 518.0, "label": "躲进破窗帘暗角"}
		],
		"gadgets": [
			{"x": 1020.0, "y": 628.0, "kind": "distract", "label": "推倒空铁盒（制造声响引开）"}
		]
	},
	"day5_manor": {
		"ai_mode": "chainsaw_rush",
		"ai_hint": "纪绯蓄力红光后将沿地面红线直线冲锋——上下侧移 [W/S] 躲开冲锋轨道，或绕桌周旋！",
		"stalker_id": "jifei",
		"stalker_name": "纪绯（巡场）",
		"death_id": 11,
		"patrol_min": 540.0,
		"patrol_max": 1280.0,
		"patrol_y": 638.0,
		"patrol_speed": 104.0,
		"chase_speed": 250.0,
		"vision_range": 252.0,
		"hiding_spots": [
			{"x": 360.0, "y": 566.0, "label": "躲进石柱丝绒幕后"},
			{"x": 820.0, "y": 624.0, "label": "钻进红玫瑰长桌底"}
		],
		"gadgets": [
			{"x": 470.0, "y": 506.0, "kind": "light_switch", "label": "切断大厅吊灯电源"}
		]
	},
	"day5_midnight_mirrors": {
		"ai_mode": "mirror_weeping",
		"ai_hint": "切忌背对镜中剥皮影！面朝它可延缓其逼近，背对瞬间它会高速扑来！",
		"stalker_id": "faceless_ghost",
		"stalker_name": "镜中剥皮影",
		"death_id": 15,
		"patrol_min": 240.0,
		"patrol_max": 1120.0,
		"patrol_y": 602.0,
		"patrol_speed": 108.0,
		"chase_speed": 255.0,
		"vision_range": 258.0,
		"hiding_spots": [
			{"x": 225.0, "y": 534.0, "label": "贴壁躲入玄关暗影"},
			{"x": 570.0, "y": 566.0, "label": "伏低身子藏在沙发后"}
		],
		"gadgets": [
			{"x": 920.0, "y": 622.0, "kind": "distract", "label": "敲击玻璃茶几引开镜影"}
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
		"patrol_y": 602.0,
		"patrol_speed": 102.0,
		"chase_speed": 248.0,
		"vision_range": 258.0,
		"hiding_spots": [
			{"x": 340.0, "y": 580.0, "label": "躲进纯白屏风后"},
			{"x": 760.0, "y": 568.0, "label": "藏入落地白帘阴影"}
		],
		"gadgets": [
			{"x": 980.0, "y": 524.0, "kind": "distract", "label": "碰倒玻璃药瓶（引开白瑾）"}
		]
	},
	"day7_abyss_boss": {
		"ai_mode": "mirror_weeping",
		"ai_hint": "深渊巡影在被注视时会凝滞，背对则会瞬间撕裂空间扑来！",
		"stalker_id": "faceless_ghost",
		"stalker_name": "深渊巡影",
		"death_id": 27,
		"patrol_min": 500.0,
		"patrol_max": 1260.0,
		"patrol_y": 636.0,
		"patrol_speed": 114.0,
		"chase_speed": 262.0,
		"vision_range": 268.0,
		"hiding_spots": [
			{"x": 360.0, "y": 578.0, "label": "闪入裂纹石柱阴影"},
			{"x": 780.0, "y": 616.0, "label": "伏身躲进血色长桌暗影"}
		],
		"gadgets": [
			{"x": 1060.0, "y": 522.0, "kind": "distract", "label": "掷碎镜片引开深渊巡影"}
		]
	}
}

var _active: bool = false
var _config: Dictionary = {}
var _ai_mode: String = "sound_hunter"
var _floor_y: float = 595.0
var _floor_top_y: float = 484.0
var _floor_bottom_y: float = 686.0
var _patrol_y: float = 595.0
var _room_art: RoomArtDrawer = null
var _stalker: CharacterSprite = null
var _stalker_dir: int = -1
var _stalker_facing_vec: Vector2 = Vector2(-1.0, 0.0)
var _turn_pause: float = 0.0
var _alert_level: float = 0.0
var _chasing: bool = false
var _investigate_pos: Vector2 = Vector2(-1.0, -1.0)
var _investigate_timer: float = 0.0
var _lights_cut_timer: float = 0.0
var _gadget_cd: float = 0.0
var _sound_wave_pos: Vector2 = Vector2(-1.0, -1.0)
var _sound_wave_t: float = 0.0
var _player_noise_t: float = 0.0
var _player_noise_pos: Vector2 = Vector2(-1.0, -1.0)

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
var _rush_vec: Vector2 = Vector2(-1.0, 0.0)
var _rush_lane_y: float = 595.0
var _mist_cd: float = 6.8
var _mist_active_t: float = 0.0
var _mist_suppressed: bool = false
var _speed_debuff_mult: float = 1.0
var _weeping_surge: bool = false
var _weeping_frozen: bool = false
var _beam_pinned: bool = false
var _flash_burst_cd: float = 0.0
var _space_held: bool = false
var _close_call_cd: float = 0.0

# 听觉压迫（脚步声 & 心跳）
var _hb_cd: float = 0.0
var _step_sfx_cd: float = 0.0
var _last_hide_prompt: String = ""
var _last_gadget_prompt: String = ""
var _last_hidden_state: bool = false
var _f_held: bool = false
var _g_held: bool = false

func _ready() -> void:
	y_sort_enabled = true

func clear_stage() -> void:
	_active = false
	_config = {}
	_ai_mode = "sound_hunter"
	if _stalker != null and is_instance_valid(_stalker):
		_stalker.queue_free()
	_stalker = null
	_alert_level = 0.0
	_chasing = false
	_investigate_pos = Vector2(-1.0, -1.0)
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
	_beam_pinned = false
	_flash_burst_cd = 0.0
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

func setup_stage(stage_id: String, floor_y: float, char_scale: float, room_art: RoomArtDrawer = null) -> void:
	clear_stage()
	_room_art = room_art
	if _room_art != null:
		_floor_top_y = _room_art.floor_top_y
		_floor_bottom_y = _room_art.floor_bottom_y
	else:
		_floor_top_y = floor_y - 95.0
		_floor_bottom_y = floor_y + 90.0
	if not STAGE_STEALTH_CONFIGS.has(stage_id):
		return
	_config = STAGE_STEALTH_CONFIGS[stage_id]
	_ai_mode = str(_config.get("ai_mode", "sound_hunter"))
	_floor_y = floor_y
	_patrol_y = clampf(float(_config.get("patrol_y", floor_y)), _floor_top_y + 12.0, _floor_bottom_y - 12.0)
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
	var start_x: float = (float(_config["patrol_min"]) + float(_config["patrol_max"])) * 0.5
	var start_pos := Vector2(start_x, _patrol_y)
	if _room_art != null:
		start_pos = _room_art.resolve_obstacle_collision(start_pos, 22.0)
		start_pos = _room_art.clamp_walkable_pos(start_pos, float(_config["patrol_min"]) - 60.0, float(_config["patrol_max"]) + 60.0)
		sp.scene_scale = _room_art.get_depth_scale(start_pos.y)
	else:
		sp.scene_scale = char_scale
	sp.position = start_pos
	sp.facing = -1
	sp.facing_vec = Vector2(-1.0, 0.0)
	_stalker_dir = -1
	_stalker_facing_vec = Vector2(-1.0, 0.0)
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
	var spot := _find_nearest_hiding_spot(player.position)
	if not spot.is_empty():
		player.position = Vector2(float(spot["x"]), float(spot.get("y", _floor_y)))
		player.set_hidden(true)
		AudioManager.play_sfx("breath")
		if _chasing and _stalker != null and _dist_25d(_stalker.position, player.position) > 125.0:
			_chasing = false
			_rush_active_t = 0.0
			_alert_level = 0.30
			stealth_feedback.emit("及时缩进暗影掩体，屏住呼吸躲过了视线！")

func try_use_gadget(player: PlayerController) -> void:
	if not _active or player == null or _gadget_cd > 0.0:
		return
	var g := _find_nearest_gadget(player.position)
	if g.is_empty():
		return
	_gadget_cd = 6.5
	var kind: String = str(g["kind"])
	var gpos := Vector2(float(g["x"]), float(g.get("y", _floor_y)))
	AudioManager.play_sfx("interact")
	if kind == "light_switch":
		_lights_cut_timer = 8.5
		_rush_charge_t = 0.0
		_rush_active_t = 0.0
		lights_cut_changed.emit(true)
		stealth_feedback.emit("拉下电闸！黑暗中对方视野大幅缩减（8 秒）")
	elif kind == "distract":
		_sound_wave_pos = gpos
		_sound_wave_t = 1.2
		_investigate_pos = gpos
		_investigate_timer = 4.8
		_chasing = false
		_rush_charge_t = 0.0
		_alert_level = minf(_alert_level, 0.22)
		AudioManager.play_sfx("glass")
		stealth_feedback.emit("清脆声响回荡——追踪者正朝声源走去，趁现在绕行！")

func try_flash_burst(player: PlayerController) -> bool:
	if not _active or _stalker == null or not is_instance_valid(_stalker) or player == null or player.is_hidden:
		return false
	if _flash_burst_cd > 0.0:
		return false
	if GameState.torch_battery < 15.0:
		stealth_feedback.emit("手电电量不足 15%，快搜集线索或道具补充光能！")
		return false
	_flash_burst_cd = 4.0
	GameState.consume_battery(15.0)
	var dist_2d: float = _dist_25d(player.position, _stalker.position)
	var in_telegraph: bool = (_rush_charge_t > 0.0) or (_rush_active_t > 0.0) or (_glance_warn_t > 0.0) or (_mist_active_t > 0.0)
	if dist_2d < 340.0:
		var push_dir: Vector2 = (_stalker.position - player.position).normalized()
		_move_stalker_25d(push_dir * 75.0)
		_chasing = false
		_alert_level = 0.0
		_rush_charge_t = 0.0
		_rush_active_t = 0.0
		_glance_warn_t = 0.0
		_mist_active_t = 0.0
		if in_telegraph:
			_stun_timer = maxf(_stun_timer, 3.6)
			GameState.register_perfect_counter()
			AudioManager.play_sfx("perfect_counter")
			flash_burst_requested.emit(player.position, true)
			stealth_feedback.emit("【完美破招！】强光打断前摇并反制 3.6 秒，电量 +18% / 镇定 +12%！")
		else:
			_stun_timer = maxf(_stun_timer, 2.2)
			AudioManager.play_sfx("flash_burst")
			flash_burst_requested.emit(player.position, false)
			stealth_feedback.emit("强光爆闪命中！追踪者被逼退硬直 2.2 秒！")
		queue_redraw()
		return true
	AudioManager.play_sfx("flash_burst")
	flash_burst_requested.emit(player.position, false)
	stealth_feedback.emit("强光爆闪释放！距离过远未命中追踪者。")
	return true

func _dist_25d(a: Vector2, b: Vector2) -> float:
	# 2.5D 透视纵深距离：Y 轴在斜俯视中略有压缩，因此权重略放大以贴合视觉真实距离
	var d := a - b
	return Vector2(d.x, d.y * 1.25).length()

func _move_stalker_25d(delta_vec: Vector2) -> void:
	var next_pos: Vector2 = _stalker.position + delta_vec
	var min_x: float = float(_config.get("patrol_min", 260.0)) - 120.0
	var max_x: float = float(_config.get("patrol_max", 1200.0)) + 120.0
	if _room_art != null:
		next_pos = _room_art.resolve_obstacle_collision(next_pos, 22.0)
		next_pos = _room_art.clamp_walkable_pos(next_pos, min_x, max_x)
	else:
		next_pos.x = clampf(next_pos.x, min_x, max_x)
		next_pos.y = clampf(next_pos.y, _floor_top_y, _floor_bottom_y)
	_stalker.position = next_pos
	if delta_vec.length_squared() > 0.01:
		_stalker_facing_vec = delta_vec.normalized()
		if absf(_stalker_facing_vec.x) > 0.12:
			_stalker_dir = 1 if _stalker_facing_vec.x > 0.0 else -1
		_stalker.facing = _stalker_dir
		_stalker.facing_vec = _stalker_facing_vec

func step(delta: float, player: PlayerController, modal_open: bool, char_scale: float) -> void:
	if not _active or _stalker == null or not is_instance_valid(_stalker) or player == null:
		return
	if _room_art != null:
		_stalker.scene_scale = _room_art.get_depth_scale(_stalker.position.y)
	else:
		_stalker.scene_scale = char_scale

	if _gadget_cd > 0.0:
		_gadget_cd = maxf(0.0, _gadget_cd - delta)
	if _sound_wave_t > 0.0:
		_sound_wave_t = maxf(0.0, _sound_wave_t - delta)
	if _player_noise_t > 0.0:
		_player_noise_t = maxf(0.0, _player_noise_t - delta)
	if _stun_cd > 0.0:
		_stun_cd = maxf(0.0, _stun_cd - delta)
	if _flash_burst_cd > 0.0:
		_flash_burst_cd = maxf(0.0, _flash_burst_cd - delta)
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

	# 键盘热键 [F] 掩体躲藏 / [G] 房间机关 / [Space] 强光爆闪与完美破招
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

	if Input.is_physical_key_pressed(KEY_SPACE) and not _space_held:
		_space_held = true
		try_flash_burst(player)
	elif not Input.is_physical_key_pressed(KEY_SPACE):
		_space_held = false

	var hide_spot := _find_nearest_hiding_spot(player.position)
	var hide_txt: String = "走出掩体" if player.is_hidden else (str(hide_spot["label"]) if not hide_spot.is_empty() else "")
	var g_spot := _find_nearest_gadget(player.position)
	var gadget_txt: String = (str(g_spot["label"]) if (not g_spot.is_empty() and _gadget_cd <= 0.0 and not player.is_hidden) else "")
	_sync_prompts(hide_txt, gadget_txt, player.is_hidden)

	var is_headless: bool = DisplayServer.get_name() == "headless"
	var to_player: Vector2 = player.position - _stalker.position
	var dist_2d: float = _dist_25d(player.position, _stalker.position)
	var stereo_pan: float = clampf((_stalker.position.x - player.position.x) / 340.0, -0.85, 0.85)
	var proximity: float = clampf(1.0 - (dist_2d / 440.0), 0.0, 1.0)
	var player_face: Vector2 = player.sprite.facing_vec.normalized() if (player.sprite != null and player.sprite.facing_vec.length_squared() > 0.01) else Vector2(float(player.sprite.facing if player.sprite != null else 1), 0.0)
	var to_stalker_dir: Vector2 = (-to_player).normalized() if to_player.length_squared() > 0.01 else Vector2.RIGHT

	# ------------------------------------------------------------------
	# 专属机制 A: Last Light 通用光束压制 + 畏光定身（全 6 种 AI 生效）
	# ------------------------------------------------------------------
	_beam_pinned = false
	if not player.is_hidden and player.flashlight_on and GameState.torch_battery > 0.0 and dist_2d < 320.0:
		var facing_stalker: bool = player_face.dot(to_stalker_dir) > 0.42
		if facing_stalker:
			_beam_pinned = true
			GameState.consume_battery(delta * 3.6)
			if _ai_mode == "light_phobia" and _stun_timer <= 0.0 and _stun_cd <= 0.0:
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
	elif _beam_pinned:
		_stalker.modulate = Color(1.25, 1.22, 1.08, 1.0)
		_alert_level = maxf(0.0, _alert_level - delta * 0.55)
		if _ai_mode == "light_phobia" or _ai_mode == "mirror_weeping":
			_stalker.is_walking = false
			_stalker.is_sprinting = false
			proximity_tension_changed.emit(proximity * 0.45, false, false)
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
				_stalker_facing_vec = Vector2(float(_stalker_dir), 0.0)
				_stalker.facing = _stalker_dir
				_stalker.facing_vec = _stalker_facing_vec
				_glance_cd = randf_range(3.8, 5.4)
		elif _glance_warn_t > 0.0:
			_glance_warn_t -= delta
			if _glance_warn_t <= 0.0:
				_stalker_dir = -_stalker_dir
				_stalker_facing_vec = Vector2(float(_stalker_dir), 0.0)
				_stalker.facing = _stalker_dir
				_stalker.facing_vec = _stalker_facing_vec
				_glance_active_t = 1.25
				AudioManager.play_sfx("interact", stereo_pan)
		else:
			_glance_cd -= delta
			if _glance_cd <= 0.0:
				_glance_warn_t = 0.60

	# ------------------------------------------------------------------
	# 专属机制 C: 暴怒电锯 2.5D 轨道冲锋（chainsaw_rush）
	# 玩家可按 [W]/[S] 上下侧移出红色地面冲锋带，或躲进掩体/断电打断
	# ------------------------------------------------------------------
	if _ai_mode == "chainsaw_rush":
		if _rush_active_t > 0.0:
			_rush_active_t -= delta
			_stalker.is_walking = true
			_stalker.is_sprinting = true
			_move_stalker_25d(_rush_vec * 375.0 * _speed_debuff_mult * delta)
			var hit_x: bool = absf(player.position.x - _stalker.position.x) < 48.0
			var hit_y: bool = absf(player.position.y - _stalker.position.y) < 34.0
			if hit_x and hit_y and not player.is_hidden and not is_headless:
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
			_stalker.facing_vec = _rush_vec
			if _rush_charge_t <= 0.0:
				_rush_active_t = 0.92
				_rush_cd = 6.8
				AudioManager.play_sfx("chainsaw", stereo_pan)
				stealth_feedback.emit("电锯轰鸣冲锋！上下侧移避开红线或钻入掩体！")
			proximity_tension_changed.emit(maxf(proximity, 0.72), true, false)
			queue_redraw()
			return
		elif not _chasing and _lights_cut_timer <= 0.0:
			_rush_cd -= delta
			if _rush_cd <= 0.0 and dist_2d < 480.0:
				_rush_charge_t = 0.95
				_rush_dir = 1 if to_player.x >= 0.0 else -1
				_rush_lane_y = _stalker.position.y
				# 锁定主要水平 + 轻微纵深偏差的冲锋矢量，保留上下闪避空间
				var raw_v := Vector2(float(_rush_dir) * 1.0, clampf(to_player.y / 380.0, -0.22, 0.22))
				_rush_vec = raw_v.normalized()
				_stalker_facing_vec = _rush_vec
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
	# 专属机制 E: 镜影凝视 / 不可背对（mirror_weeping）— 2.5D 朝向点积判定
	# ------------------------------------------------------------------
	_weeping_surge = false
	_weeping_frozen = false
	if _ai_mode == "mirror_weeping" and not player.is_hidden and dist_2d < 440.0:
		var player_facing_stalker: bool = player_face.dot(to_stalker_dir) > 0.22
		if player_facing_stalker:
			_weeping_frozen = true
		else:
			_weeping_surge = true

	# ------------------------------------------------------------------
	# 1. 2.5D 视线扇区与听觉侦测
	# ------------------------------------------------------------------
	var base_range: float = float(_config.get("vision_range", 240.0))
	var eff_range: float = base_range * (0.55 if _lights_cut_timer > 0.0 else 1.0)
	if _mist_active_t > 0.0:
		eff_range *= 1.24
	var to_p_dir: Vector2 = to_player.normalized() if to_player.length_squared() > 0.01 else Vector2.RIGHT
	var in_cone: bool = _stalker_facing_vec.normalized().dot(to_p_dir) > 0.35

	# 听觉猎手（sound_hunter）对脚步声高度敏感
	var player_moving: bool = (player.sprite != null and player.sprite.is_walking)
	var player_sprinting: bool = (player.sprite != null and player.sprite.is_sprinting)
	var heard_dist: float = 340.0 if _ai_mode == "sound_hunter" else 175.0
	var noise_spotted: bool = (not player.is_hidden and player_sprinting and dist_2d < heard_dist)
	if _ai_mode == "sound_hunter" and not player.is_hidden and player_moving and dist_2d < 220.0 and not _chasing:
		if _player_noise_t <= 0.0:
			_player_noise_pos = player.position
			_player_noise_t = 0.85
			_investigate_pos = player.position
			_investigate_timer = 2.6
			AudioManager.play_sfx("interact", stereo_pan)
			stealth_feedback.emit("脚步声惊动了林微！她正朝刚才发声的位置走来！")

	var seen: bool = (not is_headless) and (not player.is_hidden) and ((in_cone and dist_2d < eff_range) or dist_2d < 64.0 or noise_spotted or _weeping_surge)

	if seen:
		var fill_rate: float = 1.28 if dist_2d < 135.0 else 0.90
		if _weeping_surge:
			fill_rate = 1.65
		elif _weeping_frozen:
			fill_rate = 0.25
		_alert_level = minf(1.0, _alert_level + delta * fill_rate)
		if _alert_level >= 1.0 and not _chasing:
			_chasing = true
			AudioManager.play_sfx("knife", stereo_pan)
			scare_flash_requested.emit(str(_config["stalker_id"]), 0.45)
			stealth_feedback.emit("被发现了！快按 [Shift] 冲刺绕开障碍或按 [F] 躲进掩体！")
	else:
		_alert_level = maxf(0.0, _alert_level - delta * (0.58 if player.is_hidden else 0.36))
		if _alert_level <= 0.15:
			_chasing = false

	# ------------------------------------------------------------------
	# 2. 2.5D 追逐 / 声源调查 / 往返巡逻移动
	# ------------------------------------------------------------------
	var move_mult: float = _speed_debuff_mult
	if _beam_pinned:
		move_mult *= 0.24
	if _weeping_frozen:
		move_mult *= 0.18
	elif _weeping_surge:
		move_mult *= 1.52

	var stalker_moving: bool = false
	if _chasing or _weeping_surge:
		var chase_dir_v: Vector2 = to_p_dir
		_stalker.is_walking = true
		_stalker.is_sprinting = not _weeping_frozen
		stalker_moving = true
		var cspd: float = float(_config.get("chase_speed", 240.0)) * move_mult
		_move_stalker_25d(Vector2(chase_dir_v.x * cspd, chase_dir_v.y * cspd * 0.72) * delta)
		if _dist_25d(player.position, _stalker.position) < 44.0 and not player.is_hidden and not is_headless:
			_chasing = false
			scare_flash_requested.emit(str(_config["stalker_id"]), 1.0)
			caught_player.emit(int(_config.get("death_id", 1)))
			return
	elif _investigate_timer > 0.0 and _investigate_pos.x > 0.0:
		_investigate_timer -= delta
		var idelta: Vector2 = _investigate_pos - _stalker.position
		if idelta.length() > 18.0:
			var idir := idelta.normalized()
			_stalker.is_walking = true
			_stalker.is_sprinting = false
			stalker_moving = true
			var ispd: float = float(_config.get("patrol_speed", 100.0)) * 1.15 * move_mult
			_move_stalker_25d(Vector2(idir.x * ispd, idir.y * ispd * 0.72) * delta)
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
			stalker_moving = true
			var pspd: float = float(_config.get("patrol_speed", 100.0)) * move_mult
			# 巡逻时缓慢回归 _patrol_y 深度线
			var dy_pull: float = clampf(_patrol_y - _stalker.position.y, -28.0, 28.0) * 0.65
			_move_stalker_25d(Vector2(float(_stalker_dir) * pspd, dy_pull) * delta)
			var pmin: float = float(_config.get("patrol_min", 300.0))
			var pmax: float = float(_config.get("patrol_max", 1000.0))
			if _stalker.position.x <= pmin:
				_stalker.position.x = pmin
				_stalker_dir = 1
				_stalker_facing_vec = Vector2(1.0, 0.0)
				_stalker.facing = 1
				_stalker.facing_vec = _stalker_facing_vec
				_turn_pause = 0.90
			elif _stalker.position.x >= pmax:
				_stalker.position.x = pmax
				_stalker_dir = -1
				_stalker_facing_vec = Vector2(-1.0, 0.0)
				_stalker.facing = -1
				_stalker.facing_vec = _stalker_facing_vec
				_turn_pause = 0.90

	# ------------------------------------------------------------------
	# 3. 距离衰减立体声脚步 + 递进心跳压迫 + 躲藏擦肩而过紧张演出
	# ------------------------------------------------------------------
	if not is_headless:
		if stalker_moving and dist_2d < 440.0:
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

		if player.is_hidden and dist_2d < 115.0 and _close_call_cd <= 0.0:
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

func _find_nearest_hiding_spot(ppos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 92.0
	for s in _config.get("hiding_spots", []):
		var sp := Vector2(float(s["x"]), float(s.get("y", _floor_y)))
		var d: float = _dist_25d(sp, ppos)
		if d < best_d:
			best_d = d
			best = s
	return best

func _find_nearest_gadget(ppos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 92.0
	for g in _config.get("gadgets", []):
		var gp := Vector2(float(g["x"]), float(g.get("y", _floor_y)))
		var d: float = _dist_25d(gp, ppos)
		if d < best_d:
			best_d = d
			best = g
	return best

func _draw_floor_ellipse(center: Vector2, rx: float, ry: float, fill_col: Color, stroke_col: Color = Color(0, 0, 0, 0), width: float = 1.6) -> void:
	var pts := PackedVector2Array()
	for i: int in range(28):
		var a: float = float(i) / 28.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	if fill_col.a > 0.001:
		draw_colored_polygon(pts, fill_col)
	if stroke_col.a > 0.001:
		pts.append(pts[0])
		draw_polyline(pts, stroke_col, width, true)

func _draw() -> void:
	if not _active:
		return

	# 1. 绘制 2.5D 地面实体掩体标记（椭圆暗影垫 + 低调暗金角标）
	for s in _config.get("hiding_spots", []):
		var sx: float = float(s["x"])
		var sy: float = float(s.get("y", _floor_y))
		_draw_floor_ellipse(Vector2(sx, sy), 34.0, 14.0, Color(0.05, 0.07, 0.12, 0.34), Color(0.86, 0.78, 0.56, 0.55), 1.6)

	# 2. 绘制 2.5D 地面房间机关标记
	for g in _config.get("gadgets", []):
		var gx: float = float(g["x"])
		var gy: float = float(g.get("y", _floor_y))
		var col := Color(0.46, 0.88, 0.74, 0.78) if _gadget_cd <= 0.0 else Color(0.55, 0.58, 0.65, 0.35)
		_draw_floor_ellipse(Vector2(gx, gy), 18.0, 8.0, Color(col.r, col.g, col.b, 0.20), col, 1.8)

	# 3. 2.5D 透视椭圆声纹波纹（引开机关 & 玩家脚步惊动）
	if _sound_wave_t > 0.0 and _sound_wave_pos.x > 0.0:
		var prog := 1.0 - (_sound_wave_t / 1.2)
		var r := 20.0 + prog * 185.0
		_draw_floor_ellipse(_sound_wave_pos, r, r * 0.42, Color(0, 0, 0, 0), Color(0.95, 0.86, 0.58, (1.0 - prog) * 0.78), 2.2)
	if _player_noise_t > 0.0 and _player_noise_pos.x > 0.0:
		var pprog := 1.0 - (_player_noise_t / 0.85)
		var pr := 16.0 + pprog * 120.0
		_draw_floor_ellipse(_player_noise_pos, pr, pr * 0.42, Color(0, 0, 0, 0), Color(0.96, 0.32, 0.34, (1.0 - pprog) * 0.80), 2.0)

	# 4. 巡逻者的 2.5D 地面视线扇区 + 专属恐怖机制地面可视化预警
	if _stalker != null and is_instance_valid(_stalker):
		var foot_pos: Vector2 = _stalker.position
		var eye_pos := Vector2(foot_pos.x, foot_pos.y - 88.0 * _stalker.scene_scale)
		var base_range: float = float(_config.get("vision_range", 240.0))
		var eff_range: float = base_range * (0.55 if _lights_cut_timer > 0.0 else 1.0)
		if _mist_active_t > 0.0:
			eff_range *= 1.24
		var fwd: Vector2 = _stalker_facing_vec.normalized() if _stalker_facing_vec.length_squared() > 0.01 else Vector2(float(_stalker_dir), 0.0)
		var base_ang: float = atan2(fwd.y, fwd.x)

		if _stun_timer > 0.0:
			_draw_floor_ellipse(foot_pos, 46.0, 20.0, Color(0.86, 0.96, 1.0, 0.22), Color(0.86, 0.96, 1.0, 0.85), 2.6)
		else:
			var cone_col := Color(0.96, 0.22, 0.24, 0.16 + _alert_level * 0.24) if (_chasing or _alert_level > 0.15 or _weeping_surge) else Color(0.95, 0.82, 0.56, 0.13)
			if _mist_active_t > 0.0:
				cone_col = Color(0.76, 0.42, 0.92, 0.22)
			# 2.5D 地面透视扇区（沿脚底平面铺开）
			var cone_pts := PackedVector2Array([foot_pos])
			var spread: float = 0.52
			for i: int in range(9):
				var a: float = base_ang - spread + (spread * 2.0 * float(i) / 8.0)
				cone_pts.append(foot_pos + Vector2(cos(a) * eff_range, sin(a) * eff_range * 0.46))
			draw_colored_polygon(cone_pts, cone_col)

		# 专属预警：回眸闪光
		if _glance_warn_t > 0.0:
			draw_circle(eye_pos, 10.0, Color(1.0, 0.25, 0.28, 0.85))
			draw_arc(eye_pos, 22.0, 0.0, TAU, 18, Color(1.0, 0.78, 0.35, 0.90), 2.2, true)

		# 专属预警：电锯 2.5D 地面红光冲锋车道（清晰标示可上下侧移躲避的危险宽度）
		if _rush_charge_t > 0.0 or _rush_active_t > 0.0:
			var r_end: Vector2 = foot_pos + _rush_vec * 370.0
			var perp := Vector2(-_rush_vec.y, _rush_vec.x) * 26.0
			var lane_pts := PackedVector2Array([
				foot_pos - perp,
				r_end - perp,
				r_end + perp,
				foot_pos + perp
			])
			draw_colored_polygon(lane_pts, Color(0.96, 0.14, 0.18, 0.24 if _rush_charge_t > 0.0 else 0.14))
			draw_line(foot_pos, r_end, Color(1.0, 0.30, 0.30, 0.85), 2.4)

		# 专属预警：镜影凝视紫红波纹
		if _weeping_surge:
			_draw_floor_ellipse(foot_pos, 54.0, 24.0, Color(0.88, 0.22, 0.96, 0.14), Color(0.88, 0.22, 0.96, 0.84), 2.4)
		elif _weeping_frozen:
			_draw_floor_ellipse(foot_pos, 40.0, 18.0, Color(0.56, 0.88, 0.98, 0.12), Color(0.56, 0.88, 0.98, 0.68), 1.8)

		# 专属预警：白瑾 2.5D 致幻迷雾椭圆领域
		if _mist_active_t > 0.0:
			_draw_floor_ellipse(foot_pos, 190.0, 82.0, Color(0.62, 0.32, 0.82, 0.16), Color(0.76, 0.48, 0.94, 0.38), 1.8)

		# 头顶警觉环
		if _alert_level > 0.05:
			var head_p := Vector2(foot_pos.x, foot_pos.y - 146.0 * _stalker.scene_scale)
			var arc_col := Color(0.98, 0.24, 0.26, 0.92) if _chasing else Color(0.96, 0.78, 0.36, 0.88)
			draw_arc(head_p, 11.0, -PI * 0.5, -PI * 0.5 + TAU * _alert_level, 20, arc_col, 3.0, true)
