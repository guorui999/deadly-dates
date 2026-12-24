extends Node2D

# ============================================================================
# 七日完整实操关卡导演（Day 1 ~ Day 7 全场景、27死法、7结局实操闭环）
# ============================================================================

@onready var room_art: RoomArtDrawer = $World/RoomArt
@onready var props_root: Node2D = $World/PropOccluders
@onready var interactables_root: Node2D = $World/Interactables
@onready var npcs_root: Node2D = $World/NPCs
@onready var hazards_root: Node2D = $World/Hazards
@onready var player: PlayerController = $World/Player
@onready var camera: Camera2D = $World/Camera2D

@onready var darkness_overlay: ColorRect = $LightingLayer/DarknessOverlay
@onready var post_fx: ColorRect = $PostFXLayer/FilmShader
@onready var hud: HUD = $UILayer/HUD
@onready var phone_ui: PhoneOverlay = $UILayer/PhoneOverlay
@onready var breath_ui: BreathStealthUI = $UILayer/BreathStealthUI
@onready var qte_ui: ActionQTEBar = $UILayer/ActionQTEBar
@onready var audio_minigame: AudioSyncMinigame = $UILayer/AudioSyncMinigame
@onready var computer_ui: ComputerHackUI = $UILayer/ComputerHackUI
@onready var death_screen: DeathScreen = $UILayer/DeathScreen
@onready var ending_screen: EndingScreen = $UILayer/EndingScreen
@onready var cutscene_ui: CutscenePlayer = $UILayer/CutscenePlayer
@onready var city_map_ui = $UILayer/CityMapOverlay

var _stage_id: String = ""
var _npcs: Dictionary = {} # id -> CharacterSprite
var _interactables: Array[Interactable] = []
var _prop_occluders: Array = []
var _focused_interactable: Interactable = null
var _room_width: float = 1600.0

# 实时场景计时/危险物状态
var _countdown_timer: float = 0.0
var _countdown_tag: String = ""
var _car_node: Node2D = null
var _car_speed: float = 0.0
var _car_active: bool = false
var _car_dodged: bool = false
var _car_death_id: int = 2
var _lightning_cd: float = 4.5
var _dark_room_mode: bool = false
var _blood_pulse: float = 0.0
var _glitch_amount: float = 0.0
var _has_broom: bool = false
var _villa_step: int = 0
var _mirror_boss_phase: int = 0
var _mirror_hp: int = 3
var _stage_locked: bool = false
const _ExpData = preload("res://scripts/data/ExplorationData.gd")
const _StealthCtrlScript = preload("res://scripts/mechanics/StealthRoomController.gd")
const _PropOccluderScript = preload("res://scripts/world/PropOccluder25D.gd")
var _stealth_ctrl = null
var _cam_shake_t: float = 0.0
var _cam_shake_amp: float = 0.0
var _decay_hallucination_cd: float = 18.0
var _uv_secret_found_in_stage: bool = false
var _m_key_held: bool = false
var _r_key_held: bool = false
var _stage_seq: int = 0
var _proximity_hb_cd: float = 0.0
var _cam_zoom_tween: Tween = null
var _stealth_lights_cut: bool = false

# 致命交互点既视感映射：interact_id -> [primary_death_id, secondary_death_id]
const LETHAL_INTERACTABLE_MAP := {
	"d1_thank_linwei": [0, 1],
	"d2_xiaoman_coffee": [0, 3],
	"d2_xiaoman_scold": [20, 0],
	"d2_sutang_stalk": [0, 4],
	"d2_cook_and_bandage": [0, 21],
	"d2_go_bar": [0, 5],
	"d3_monitor_drafts": [0, 6],
	"d3_disarm_shelf": [0, 7],
	"d3_foyer_resolve": [0, 23],
	"d3_kitchen_truth": [0, 9],
	"d4_pink_coffee": [0, 16],
	"d4_evening_depart": [0, 10],
	"d4_fire_door": [13, 0],
	"d4_villa_tea": [24, 0],
	"d4_villa_pool": [11, 0],
	"d4_villa_bath": [12, 0],
	"d4_villa_exit": [0, 25],
	"d6_baijin_collar": [0, 17],
	"d7_pay_debt": [0, 18]
}

# 暗房手电筒隐藏真相血字：stage_id -> {x, text, hint}
const UV_SECRETS := {
	"day1_bedroom": {"x": 860.0, "text": "04/14 · 镜中人不是陆沉", "hint": "手电光束扫过客厅墙角，浮现出一行干涸的暗红小字：《04/14 · 镜中人不是陆沉》！"},
	"day3_storage": {"x": 1120.0, "text": "纸堆下拴着货架钢丝", "hint": "手电照亮杂物室墙根的刻痕：《纸堆下拴着货架钢丝》，绝不能直接踩过去！"},
	"day5_midnight_mirrors": {"x": 680.0, "text": "五处反光面 · 缺一即剥皮", "hint": "手电扫过暗处墙面，血字一闪而逝：《五处反光面，玄关、茶几、电视、浴室、梳妆镜，缺一不可》！"},
	"day7_abyss_boss": {"x": 640.0, "text": "第十席虎口有旧疤", "hint": "手电照出深渊石柱上的铭文：《第十席虎口有旧疤——击碎真相之镜即可终结轮回》！"}
}

func _ready() -> void:
	player.room_art_ref = room_art
	player.position = Vector2(220, room_art.floor_y)
	player.flashlight_toggled.connect(_on_flashlight_toggled)
	hud.virtual_joystick_changed.connect(func(v: Vector2): player.virtual_move_vec = v)
	breath_ui.danger_wave_changed.connect(_on_breath_wave_changed)
	phone_ui.phone_unlocked_now.connect(_on_phone_unlocked)
	hud.phone_button_pressed.connect(func():
		if not cutscene_ui.is_playing and not death_screen.visible and not ending_screen.visible and not city_map_ui.is_open:
			phone_ui.toggle_phone()
	)
	hud.phone_ping_clicked.connect(func(contact_name: String):
		if not cutscene_ui.is_playing and not death_screen.visible and not ending_screen.visible and not city_map_ui.is_open:
			phone_ui.open_wechat_contact(contact_name)
	)
	hud.evidence_button_pressed.connect(_on_evidence_counter)
	hud.map_button_pressed.connect(_toggle_city_map)
	city_map_ui.map_closed.connect(func():
		if not _stage_locked and not cutscene_ui.is_playing:
			player.can_move = true
	)
	phone_ui.phone_reply_feedback.connect(func(heroine: String, text: String, positive: bool):
		hud.show_relation_feedback(heroine, text, positive)
	)
	cutscene_ui.mood_changed.connect(_on_cutscene_mood_changed)
	_stealth_ctrl = _StealthCtrlScript.new()
	_stealth_ctrl.z_index = 0
	_stealth_ctrl.y_sort_enabled = true
	$World.add_child(_stealth_ctrl)
	_stealth_ctrl.caught_player.connect(func(did: int):
		if not death_screen.visible and not ending_screen.visible:
			GameState.trigger_death(did)
	)
	_stealth_ctrl.lights_cut_changed.connect(func(is_cut: bool):
		_stealth_lights_cut = is_cut
		_refresh_darkness_overlay()
	)
	_stealth_ctrl.stealth_prompt_changed.connect(func(h_txt: String, g_txt: String, hidden: bool):
		hud.set_stealth_prompts(h_txt, g_txt, hidden)
	)
	_stealth_ctrl.stealth_feedback.connect(func(msg: String):
		hud.show_subtitle(msg, 3.2, Color(0.95, 0.88, 0.68))
	)
	_stealth_ctrl.flash_burst_requested.connect(func(_pos: Vector2, is_perfect: bool):
		trigger_camera_shake(12.0 if is_perfect else 7.0, 0.30 if is_perfect else 0.18)
		_glitch_amount = maxf(_glitch_amount, 0.32 if is_perfect else 0.14)
		var col := Color(1.0, 0.92, 0.60) if is_perfect else Color(0.90, 0.96, 1.0)
		if is_perfect:
			hud.show_subtitle("★ 完美破招！强光震退追踪者并回复电量 +18% / 镇定 +12%！", 2.8, col)
			_trigger_perfect_counter_hitstop()
	)
	_stealth_ctrl.proximity_tension_changed.connect(func(tension: float, is_chasing: bool, mist_active: bool):
		hud.set_stealth_tension(tension)
		if tension > 0.25:
			_blood_pulse = maxf(_blood_pulse, tension * (0.48 if is_chasing else 0.28))
			if is_chasing:
				GameState.adjust_composure(-0.12)
		if mist_active:
			_glitch_amount = maxf(_glitch_amount, 0.26)
		elif not is_chasing:
			_glitch_amount = maxf(0.0, _glitch_amount - 0.04)
	)
	_stealth_ctrl.scare_flash_requested.connect(func(stalker_id: String, intensity: float):
		hud.trigger_jumpscare(stalker_id, intensity)
		trigger_camera_shake(7.0 + intensity * 7.0, 0.24)
	)
	hud.stealth_hide_pressed.connect(func(): _stealth_ctrl.try_toggle_hide(player))
	hud.stealth_gadget_pressed.connect(func(): _stealth_ctrl.try_use_gadget(player))
	phone_ui.chapter_jump_requested.connect(_on_chapter_jump)
	phone_ui.stage_jump_requested.connect(_on_stage_jump)
	death_screen.retry_day_requested.connect(_on_retry_day)
	death_screen.restart_loop_requested.connect(_on_restart_loop)
	ending_screen.return_title_requested.connect(func(): SceneManager.goto_scene("res://scenes/TitleScreen.tscn"))
	GameState.death_triggered.connect(_on_death_triggered)
	GameState.ending_triggered.connect(_on_ending_triggered)

	start_day(GameState.current_day)

func trigger_camera_shake(intensity: float = 8.0, duration: float = 0.25) -> void:
	_cam_shake_amp = maxf(_cam_shake_amp, intensity)
	_cam_shake_t = maxf(_cam_shake_t, duration)

func _trigger_perfect_counter_hitstop() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if camera != null:
		var base_z: Vector2 = _get_base_camera_zoom()
		camera.zoom = base_z * 1.075
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(camera, "zoom", base_z, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	Engine.time_scale = 0.15
	await get_tree().create_timer(0.06, true, false, true).timeout
	if is_inside_tree():
		Engine.time_scale = 1.0

func start_day(day: int) -> void:
	_stage_locked = false
	death_screen.visible = false
	ending_screen.visible = false
	breath_ui.stop_challenge()
	qte_ui.stop_qte()
	audio_minigame.visible = false
	computer_ui.visible = false
	city_map_ui.visible = false
	city_map_ui.is_open = false
	hud.set_countdown("")
	_countdown_tag = ""
	_countdown_timer = 0.0

	match day:
		1: _load_stage("day1_bedroom")
		2: _load_stage("day2_elevator")
		3: _load_stage("day3_office")
		4: _load_stage("day4_office")
		5: _load_stage("day5_manor")
		6: _load_stage("day6_office")
		7: _load_stage("day7_hotel")
		_: _load_stage("day1_bedroom")

func _clear_world() -> void:
	_stage_locked = false
	if props_root != null:
		for c in props_root.get_children(): c.queue_free()
	for c in interactables_root.get_children(): c.queue_free()
	for c in npcs_root.get_children(): c.queue_free()
	for c in hazards_root.get_children(): c.queue_free()
	_prop_occluders.clear()
	_npcs.clear()
	_interactables.clear()
	_focused_interactable = null
	_car_node = null
	_car_active = false
	_car_dodged = false
	_countdown_timer = 0.0
	_countdown_tag = ""
	hud.set_countdown("")
	_dark_room_mode = false
	darkness_overlay.color.a = 0.0
	_blood_pulse = 0.0
	_glitch_amount = 0.0

func _spawn_room_occluders() -> void:
	if props_root == null:
		return
	for ob in room_art.get_room_obstacles():
		var oc = _PropOccluderScript.new()
		oc.prop_name = str(ob.get("prop", "sofa_25d"))
		oc.target_width = float(ob.get("w", 200.0))
		oc.half_x = float(ob.get("half_x", 60.0))
		oc.half_y = float(ob.get("half_y", 22.0))
		oc.solid = bool(ob.get("solid", true))
		oc.position = Vector2(float(ob["x"]), float(ob["y"]))
		props_root.add_child(oc)
		_prop_occluders.append(oc)

func _spawn_npc(id: String, disp: String, x: float, facing: int = -1, dark: bool = false, y_offset: float = 0.0) -> CharacterSprite:
	var sp := CharacterSprite.new()
	sp.char_id = id
	sp.display_name = disp
	var sy: float = clampf(room_art.floor_y + y_offset, room_art.floor_top_y + 10.0, room_art.floor_bottom_y - 10.0)
	var pos := room_art.resolve_obstacle_collision(Vector2(x, sy), 20.0)
	sp.position = pos
	sp.scene_scale = room_art.get_depth_scale(pos.y)
	sp.facing = facing
	sp.facing_vec = Vector2(float(facing), 0.0)
	sp.dark_mode = dark
	npcs_root.add_child(sp)
	_npcs[id] = sp
	return sp

func _spawn_interactable(id: String, x: float, p1: String, p2: String = "", danger2: bool = false, col: Color = Color(0.95, 0.84, 0.55), y_offset: float = 0.0) -> Interactable:
	var it := Interactable.new()
	it.interact_id = id
	var sy: float = clampf(room_art.floor_y + y_offset, room_art.floor_top_y + 8.0, room_art.floor_bottom_y - 8.0)
	it.position = Vector2(x, sy)
	it.prompt_primary = p1
	it.prompt_secondary = p2
	it.danger_secondary = danger2
	if LETHAL_INTERACTABLE_MAP.has(id):
		var pair: Array = LETHAL_INTERACTABLE_MAP[id]
		it.primary_death_id = int(pair[0])
		it.secondary_death_id = int(pair[1])
	it.highlight_color = col
	it.triggered.connect(_on_interact)
	interactables_root.add_child(it)
	_interactables.append(it)
	return it

class VehicleSprite extends Node2D:
	var is_truck: bool = false
	var depth_scale: float = 1.0
	var _wheel_rot: float = 0.0
	func _process(delta: float) -> void:
		_wheel_rot -= delta * 18.0
		queue_redraw()
	func _draw() -> void:
		# 2.5D 车道红色预警带（提示玩家可上下侧移跨车道闪避）
		draw_rect(Rect2(-520.0, -24.0, 560.0, 48.0), Color(0.96, 0.18, 0.20, 0.14), true)
		draw_line(Vector2(-520.0, -24.0), Vector2(40.0, -24.0), Color(1.0, 0.34, 0.34, 0.42), 1.6)
		draw_line(Vector2(-520.0, 24.0), Vector2(40.0, 24.0), Color(1.0, 0.34, 0.34, 0.42), 1.6)
		var tex: Texture2D = GameAssets.get_prop("truck" if is_truck else "sedan")
		if tex != null:
			var target_h: float = (164.0 if is_truck else 102.0) * depth_scale
			var sc: float = target_h / maxf(1.0, float(tex.get_height()))
			var tw: float = float(tex.get_width()) * sc
			var bounce: float = sin(_wheel_rot * 1.4) * 1.0
			# 2.5D 透视椭圆接地阴影（紧贴水平前后轮底边）
			var sh_pts := PackedVector2Array()
			for i: int in range(20):
				var a: float = float(i) / 20.0 * TAU
				sh_pts.append(Vector2(cos(a) * tw * 0.45, sin(a) * 11.0 + 2.0))
			draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.44))
			draw_texture_rect(tex, Rect2(-tw * 0.5, -target_h + 6.0 + bounce, tw, target_h), false)
			return
		var ink := Color(0.08, 0.09, 0.12, 0.95)
		if is_truck:
			draw_rect(Rect2(-60, -118, 175, 96), Color(0.46, 0.18, 0.16))
			draw_rect(Rect2(-60, -118, 175, 96), ink, false, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-128, -22), Vector2(-128, -72), Vector2(-104, -104), Vector2(-60, -104), Vector2(-60, -22)]), Color(0.32, 0.35, 0.42))
			draw_circle(Vector2(-124, -42), 6.0, Color(1.0, 0.96, 0.78))
		else:
			var body := PackedVector2Array([
				Vector2(-98, -18), Vector2(-94, -46), Vector2(-60, -52),
				Vector2(-28, -76), Vector2(40, -76), Vector2(68, -50),
				Vector2(96, -44), Vector2(98, -18)
			])
			draw_colored_polygon(body, Color(0.20, 0.25, 0.34))
			draw_polyline(body, ink, 2.0, true)
			draw_circle(Vector2(-92, -34), 5.5, Color(1.0, 0.96, 0.78))
		for wx: float in ([-88.0, 48.0, 92.0] if is_truck else [-58.0, 56.0]):
			var wc := Vector2(wx, -16.0)
			draw_circle(wc, 16.0, Color(0.10, 0.11, 0.14))
			draw_circle(wc, 9.0, Color(0.68, 0.72, 0.78))
			draw_line(wc + Vector2(cos(_wheel_rot) * 7.0, sin(_wheel_rot) * 7.0), wc - Vector2(cos(_wheel_rot) * 7.0, sin(_wheel_rot) * 7.0), ink, 2.0)

func _spawn_vehicle_hazard(start_x: float, speed: float, death_id: int, is_truck: bool = false, lane_y: float = -1.0) -> void:
	var node := VehicleSprite.new()
	node.is_truck = is_truck
	var use_y: float = lane_y if lane_y > 0.0 else room_art.floor_y
	node.position = Vector2(start_x, use_y)
	node.depth_scale = room_art.get_depth_scale(use_y) / maxf(0.1, room_art.char_scale)
	var beam := Polygon2D.new()
	beam.color = Color(1.0, 0.96, 0.76, 0.24)
	var bx: float = (-156.0 if is_truck else -126.0) * node.depth_scale
	var lamp_top: float = (-54.0 if is_truck else -44.0) * node.depth_scale
	var lamp_bot: float = (-24.0 if is_truck else -20.0) * node.depth_scale
	beam.polygon = PackedVector2Array([
		Vector2(bx, lamp_top),
		Vector2(bx - 340.0, lamp_top - 42.0),
		Vector2(bx - 340.0, lamp_bot + 32.0),
		Vector2(bx, lamp_bot)
	])
	node.add_child(beam)
	hazards_root.add_child(node)
	_car_node = node
	_car_speed = speed
	_car_death_id = death_id
	_car_active = true
	AudioManager.play_sfx("car_horn")

# ============================================================================
# 全 22 关统一场景注册表（城市地图节点 + 4 级分级转场 + 声音先行 + 进场步态）
# style: "wipe" (同建筑方向横扫) | "blink" (眨眼醒来) | "glitch" (恐怖异变) | "card" (跨地点淡入)
# map: true = 切场前拉起全城地图，只点亮目标场景供玩家点击进入
# ============================================================================
const STAGE_TRANSITIONS := {
	"day1_bedroom":         {"loc": "apartment_1402",   "style": "blink",  "map": false, "jcut": "breath",    "walk_in": false, "time": "DAY 1 · 23:45", "place": "云景公馆 1402", "bridge": "冰冷的木地板贴着脸颊，宿醉的头痛如潮水般袭来……"},
	"day2_elevator":        {"loc": "elevator",         "style": "blink",  "map": false, "jcut": "door_bang", "walk_in": false, "time": "DAY 2 · 08:15", "place": "云景公馆电梯", "bridge": "熬过漫长一夜，你匆忙抓起外套冲进电梯，金属门缓缓合拢。"},
	"day2_street":          {"loc": "street_zebra",     "style": "wipe",   "map": false, "jcut": "footstep",  "walk_in": true,  "time": "DAY 2 · 08:25", "place": "小区门口斑马线", "bridge": "走出单元门，微凉的晨风扑面而来，你低头翻看着手机里的隐身小号……"},
	"day2_office":          {"loc": "office_starabyss", "style": "card",   "map": true,  "jcut": "door_bang", "walk_in": true,  "time": "DAY 2 · 10:30", "place": "星渊互动办公层", "bridge": "甩开暗巷里的诡异惊悸，你一路快步赶往公司。"},
	"day2_hotel_alley":     {"loc": "hotel_alley",      "style": "card",   "map": true,  "jcut": "footstep",  "walk_in": true,  "time": "DAY 2 · 17:40", "place": "旅店门口 & 傍晚街道", "bridge": "傍晚下起了细雨，安顿好夏小满后你走出旅店，湿漉漉的街角传来轻响。"},
	"day2_night_choice":    {"loc": "apartment_1402",   "style": "card",   "map": true,  "jcut": "phone_vibe","walk_in": true,  "time": "DAY 2 · 20:15", "place": "云景公馆 1402 · 夜", "bridge": "夜色沉沉，回到 1402 门口时，口袋里的手机突然震动起来。"},
	"day2_midnight_alley":  {"loc": "hotel_alley",      "style": "card",   "map": true,  "jcut": "footstep",  "walk_in": true,  "time": "DAY 2 · 00:30", "place": "便利店路灯后巷", "bridge": "午夜听见二楼轻响，你披上外套一路尾随陆知夏来到雨夜后的暗巷。"},
	"day3_office":          {"loc": "office_starabyss", "style": "blink",  "map": false, "jcut": "breath",    "walk_in": false, "time": "DAY 3 · 10:00", "place": "星渊互动设计组", "bridge": "一夜未眠。第三天清晨，你带着满身淤青坐回工位，苏棠已在桌边等你。"},
	"day3_storage":         {"loc": "storage_room",     "style": "wipe",   "map": false, "jcut": "door_bang", "walk_in": true,  "time": "DAY 3 · 14:20", "place": "走廊尽头 · 闹鬼杂物室", "bridge": "穿过昏暗的办公走廊，你推开那扇积满灰尘的杂物室铁门。"},
	"day3_overpass":        {"loc": "street_zebra",     "style": "card",   "map": true,  "jcut": "car_horn",  "walk_in": true,  "time": "DAY 3 · 18:10", "place": "下班天桥口", "bridge": "夕阳染红街角，你与苏棠一前一后走下公司天桥。"},
	"day3_home_standoff":   {"loc": "apartment_1402",   "style": "card",   "map": true,  "jcut": "door_bang", "walk_in": true,  "time": "DAY 3 · 19:30", "place": "云景公馆 1402 · 玄关", "bridge": "强忍后背擦伤回到家门前，却发现玄关的门半掩着，屋内气氛凝重如冰。"},
	"day4_office":          {"loc": "office_starabyss", "style": "blink",  "map": false, "jcut": "breath",    "walk_in": false, "time": "DAY 4 · 11:30", "place": "星渊互动设计组", "bridge": "第四天上午，工位上静静放着一杯贴了粉色便签的咖啡。"},
	"day4_villa":           {"loc": "shenman_villa",    "style": "card",   "map": true,  "jcut": "door_bang", "walk_in": true,  "time": "DAY 4 · 21:30", "place": "沈曼独栋豪宅", "bridge": "夜色渐深，你扶着微醺的沈曼前往她位于半山的独栋豪宅。"},
	"day4_rainy_school":    {"loc": "rainy_school",     "style": "card",   "map": true,  "jcut": "thunder",   "walk_in": true,  "time": "DAY 4 · 01:40", "place": "暴雨校园旧楼档案室", "bridge": "离开豪宅后暴雨倾盆，你顶着雷声赶往停电的旧教学楼档案室。"},
	"day5_manor":           {"loc": "red_rose_manor",   "style": "card",   "map": true,  "jcut": "thunder",   "walk_in": true,  "time": "DAY 5 · 15:00", "place": "红玫瑰废弃公馆", "bridge": "第五天午后，剧组车辆停在荒废的红玫瑰公馆门前。"},
	"day5_midnight_mirrors":{"loc": "apartment_1402",   "style": "glitch", "map": true,  "jcut": "heartbeat", "walk_in": true,  "time": "DAY 5 · 23:45", "place": "云景公馆 1402 · 午夜", "bridge": "逃离公馆赶回家时已近午夜，客厅里的每一面反光玻璃都在隐隐泛寒。"},
	"day6_office":          {"loc": "office_starabyss", "style": "blink",  "map": false, "jcut": "phone_vibe","walk_in": false, "time": "DAY 6 · 10:00", "place": "星渊互动 · 出发前", "bridge": "第六天清晨，公司突发变故——白瑾一夜之间抽干了项目的全部外部资源。"},
	"day6_eden_vip":        {"loc": "eden_aesthetics",  "style": "card",   "map": true,  "jcut": "door_bang", "walk_in": true,  "time": "DAY 6 · 14:00", "place": "伊甸美学公馆 · 四楼 VIP 套房", "bridge": "推开伊甸公馆四楼厚重的雕花木门，白瑾正端坐在纯白沙发上微笑等你。"},
	"day6_studio":          {"loc": "office_starabyss", "style": "card",   "map": true,  "jcut": "footstep",  "walk_in": true,  "time": "DAY 6 · 17:30", "place": "星渊互动录音棚", "bridge": "从伊甸公馆脱身后，你一路狂奔回公司录音棚，必须赶在天黑前录完母带。"},
	"day7_hotel":           {"loc": "shabby_hotel",     "style": "card",   "map": true,  "jcut": "thunder",   "walk_in": true,  "time": "DAY 7 · 11:00", "place": "小巷尽头破旧旅馆", "bridge": "第七天，暴雨未歇。循着旧照片背面的地址，你前往周晚晴母女藏身的旅馆。"},
	"day7_rental":          {"loc": "old_rental",       "style": "card",   "map": true,  "jcut": "thunder",   "walk_in": true,  "time": "DAY 7 · 22:30", "place": "老旧出租屋 · 终局前夜", "bridge": "卖房还清债务后，一家人搬进了简陋的老出租屋。窗外雷声滚滚，零点将至。"},
	"day7_abyss_boss":      {"loc": "eden_abyss",       "style": "glitch", "map": false, "jcut": "tinnitus",  "walk_in": false, "time": "DAY 7 · 00:00", "place": "异化伊甸公馆 · 血色十人餐桌", "bridge": "零点钟声敲响，出租屋的墙壁在血雾中剥落，化作十人长桌的终局深渊。"}
}

func _get_current_loc_id() -> String:
	var cur: Dictionary = STAGE_TRANSITIONS.get(_stage_id, {})
	return str(cur.get("loc", "apartment_1402"))

func _toggle_city_map() -> void:
	if cutscene_ui.is_playing or death_screen.visible or ending_screen.visible or phone_ui.visible or audio_minigame.visible or computer_ui.visible or breath_ui.visible or qte_ui.visible:
		return
	if city_map_ui.is_open:
		city_map_ui.close_map()
	else:
		player.can_move = false
		city_map_ui.open_browse(_get_current_loc_id())

func _transition_to_stage(stage_id: String) -> void:
	player.can_move = false
	_stage_locked = true
	var info: Dictionary = STAGE_TRANSITIONS.get(stage_id, {"loc": "apartment_1402", "style": "card", "map": false, "jcut": "", "walk_in": false, "time": "", "place": "", "bridge": ""})
	var cur_loc: String = _get_current_loc_id()
	var target_loc: String = str(info.get("loc", "apartment_1402"))
	var is_new_loc: bool = GameState.unlock_location(target_loc)
	var use_map: bool = bool(info.get("map", false))

	# 跨地点关键剧情：拉起全城地图，只点亮目标场景，由玩家点击进入
	if use_map and target_loc != "eden_abyss":
		city_map_ui.open_travel(cur_loc, target_loc, str(info.get("time", "")), str(info.get("bridge", "")), is_new_loc)
		await city_map_ui.location_selected

	var style: String = str(info.get("style", "card"))
	var opts: Dictionary = {
		"jcut_sfx": str(info.get("jcut", "")),
		"compact": use_map,
		"dir": 1
	}
	await SceneManager.transition_stage(
		str(info.get("time", "")),
		str(info.get("place", "")),
		"" if use_map else str(info.get("bridge", "")),
		func():
			_stage_locked = false
			_load_stage(stage_id)
			var init_half_w: float = (get_viewport_rect().size.x * 0.5) / maxf(0.1, camera.zoom.x)
			camera.position.x = clampf(player.position.x, init_half_w, maxf(init_half_w, _room_width - init_half_w)),
		style,
		opts
	)
	_play_entry_polish(bool(info.get("walk_in", false)))

func _get_base_camera_zoom() -> Vector2:
	var vp_sz: Vector2 = get_viewport_rect().size
	return Vector2(1.78, 1.78) if vp_sz.y > vp_sz.x else Vector2.ONE

func _play_entry_polish(walk_in: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# 入场镜头微推呼吸感（在竖屏 1.42x 放大基底上做微推）
	var base_z: Vector2 = _get_base_camera_zoom()
	camera.zoom = base_z * 1.035
	var cam_tw := create_tween()
	cam_tw.tween_property(camera, "zoom", base_z, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 从门边自然走入 2 步
	if walk_in and player.can_move and not cutscene_ui.is_playing:
		var target_x: float = player.position.x
		var start_x: float = maxf(player.min_x, target_x - 42.0)
		if target_x - start_x > 10.0:
			player.can_move = false
			player.position.x = start_x
			if player.sprite:
				player.sprite.facing = 1
				player.sprite.is_walking = true
			var wtw := create_tween()
			wtw.tween_property(player, "position:x", target_x, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await wtw.finished
			if player.sprite:
				player.sprite.is_walking = false
			if not _stage_locked and not cutscene_ui.is_playing and not city_map_ui.is_open:
				player.can_move = true

# ============================================================================
# 各天实操舞台加载
# ============================================================================
func _load_stage(stage_id: String) -> void:
	_clear_world()
	_stage_seq += 1
	_stage_id = stage_id
	_stealth_lights_cut = false
	hud.close_inspect_panel()
	if _stealth_ctrl:
		_stealth_ctrl.clear_stage()
	if camera:
		camera.zoom = _get_base_camera_zoom()
	var st_info: Dictionary = STAGE_TRANSITIONS.get(stage_id, {})
	if st_info.has("loc"):
		GameState.unlock_location(str(st_info["loc"]))
	_uv_secret_found_in_stage = false
	_decay_hallucination_cd = randf_range(16.0, 24.0)
	player.can_move = true
	player.set_hidden(false)
	player.set_flashlight(false)
	if player.sprite:
		player.sprite.is_lying_down = false
		player.sprite.is_crouching = false
		player.sprite.is_dragging = false
		player.sprite.is_chained = false
		player.sprite.dark_mode = false
		player.sprite.knife_raise = 0.0
		player.sprite.say("", 0.0)
	hud.show_subtitle("", 0.0)

	match stage_id:
		# ---------------- DAY 1 ----------------
		"day1_bedroom":
			_room_width = 1600.0
			room_art.configure("apartment_1402", _room_width, false)
			player.set_bounds(120, 1480)
			player.position = Vector2(415, room_art.floor_y)
			AudioManager.set_atmosphere(46.0, 0.0, 0.35)
			GameState.set_day_meta(1, "23:45", "云景公馆 1402 · 客厅→主卧", "宿醉初醒，先看看客厅里的动静")
			_spawn_npc("linwei", "林微", 650, -1, false)
			_run_day1_prologue()

		# ---------------- DAY 2 ----------------
		"day2_elevator":
			_room_width = 1280.0
			room_art.configure("elevator", _room_width, false)
			player.set_bounds(400, 880)
			player.position = Vector2(640, room_art.floor_y)
			AudioManager.set_atmosphere(54.0, 0.0, 0.25)
			GameState.set_day_meta(2, "08:15", "公寓电梯", "打开手机看看未读消息（PC按 Tab），再走出电梯")
			_spawn_interactable("d2_exit_elevator", 830, "走出公寓大门")
			_run_day2_intro()

		"day2_street":
			_room_width = 1600.0
			room_art.configure("street_zebra", _room_width, false)
			player.set_bounds(100, 1500)
			player.position = Vector2(190, room_art.floor_y)
			AudioManager.set_atmosphere(58.0, 0.0, 0.55)
			GameState.set_day_meta(2, "08:25", "小区门口斑马线 → 碎镜暗巷", "穿过斑马线前往公司，留意路边动静与来车")
			hud.show_subtitle("低头翻看隐身小号走出大门……右侧马路突然传来刺耳的引擎轰鸣！", 4.5, Color(0.98, 0.65, 0.45))
			hud.show_deja_vu(2)
			_spawn_interactable("d2_street_newsstand", 325, "翻看路边报刊亭的旧社会版报纸", "", false, Color(0.76, 0.88, 0.98))
			_spawn_interactable("d2_alley_mirror", 1220, "走近巷口碎裂的落地大镜")

		"day2_office":
			_room_width = 1600.0
			room_art.configure("office_starabyss", _room_width, false)
			player.set_bounds(100, 1500)
			player.position = Vector2(180, room_art.floor_y)
			AudioManager.set_atmosphere(52.0, 0.0, 0.30)
			GameState.set_day_meta(2, "10:30", "星渊互动办公层 & 大堂", "向苏棠汇报新项目方向，再处理大堂里找上门的夏小满")
			var sm := _spawn_npc("shenman", "沈曼", 380, -1, false)
			sm.say("迟到半小时，动作方案呢？", 4.0)
			var st := _spawn_npc("sutang", "苏棠", 660, -1, false)
			st.say("学长早安，刚刚差点没认出你。", 4.0)
			_spawn_npc("xiaoman", "夏小满", 1180, -1, false)
			_spawn_interactable("d2_propose_game", 660, "提案改做《七日情债》恐怖恋爱游戏")
			_spawn_interactable("d2_xiaoman_coffee", 1180, "婉拒咖啡，转一笔住宿费让她先安顿", "接过黑咖啡喝下", false)
			_spawn_interactable("d2_xiaoman_scold", 1360, "厉声斥责夏小满，把她赶出大堂")
			hud.show_deja_vu(3)

		"day2_hotel_alley":
			_room_width = 1600.0
			room_art.configure("hotel_alley", _room_width, true)
			room_art.extra_state["poison_spill"] = true
			player.set_bounds(100, 1500)
			player.position = Vector2(240, room_art.floor_y)
			AudioManager.set_atmosphere(50.0, 0.55, 0.35)
			GameState.set_day_meta(2, "17:40", "旅店门口 & 傍晚街道", "旅店门口一片狼藉，先看眼地上的污渍，再应对路口的苏棠")
			_spawn_npc("cat", "流浪猫", 680, -1, false)
			var st := _spawn_npc("sutang", "苏棠", 1180, -1, true)
			st.say("学长，你的背影真好看。", 4.5)
			_spawn_interactable("d2_save_cat_mop", 670, "抱开流浪猫，用拖把冲净地面污渍", "交给店员清理，直接离开", false)
			_spawn_interactable("d2_sutang_stalk", 1160, "停在路灯亮处保持距离，坦白过错", "走近询问她鼓囊囊的背包", true)
			hud.show_deja_vu(4)

		"day2_night_choice":
			_room_width = 1600.0
			room_art.configure("apartment_1402", _room_width, false)
			player.set_bounds(120, 1480)
			player.position = Vector2(220, room_art.floor_y)
			AudioManager.set_atmosphere(48.0, 0.0, 0.35)
			GameState.set_day_meta(2, "20:15", "云景公馆 1402 · 夜晚", "陈总来电约清吧，家里也有人在等你——决定今晚的去向")
			_spawn_npc("anan", "陆安安", 540, -1, false)
			var lw := _spawn_npc("linwei", "林微", 960, -1, false)
			lw.say("你……今晚真回家吃饭了？", 4.0)
			_spawn_interactable("d2_cook_and_bandage", 960, "下厨做饭，蹲下替林微包扎伤口", "包扎时顺手点开手机弹窗", true)
			_spawn_interactable("d2_go_bar", 260, "赴陈总清吧酒局，保持清醒套话", "去清吧痛饮买醉", true)
			hud.show_deja_vu(21)

		"day2_midnight_alley":
			_room_width = 1600.0
			room_art.configure("street_zebra", _room_width, true)
			player.set_bounds(100, 1500)
			player.position = Vector2(180, room_art.floor_y)
			AudioManager.set_atmosphere(44.0, 0.65, 0.60)
			GameState.set_day_meta(2, "00:30", "便利店路灯后巷", "暗巷深处传来争执声，快过去看看情况")
			var zx := _spawn_npc("zhixia", "陆知夏", 1180, -1, false)
			zx.say("别碰她的遗照！！", 4.5, Color(0.98, 0.72, 0.65))
			_spawn_interactable("d2_protect_zhixia", 1140, "冲进暗巷挡在知夏身前", "留在亮处喊店员帮忙", false)
			hud.show_subtitle("你听见二楼开门声尾随至此。暗巷里，陆知夏满身泥泞仍死死护着黑白遗照！", 5.0)

		# ---------------- DAY 3 ----------------
		"day3_office":
			_room_width = 1600.0
			room_art.configure("office_starabyss", _room_width, false)
			player.set_bounds(100, 1500)
			player.position = Vector2(200, room_art.floor_y)
			AudioManager.set_atmosphere(50.0, 0.0, 0.35)
			GameState.set_day_meta(3, "10:00", "星渊互动设计组", "和苏棠核对游戏草稿，再去走廊尽头的杂物室看看")
			var st := _spawn_npc("sutang", "苏棠", 560, -1, true)
			st.say("伤害无法愈合，学长最好选个不那么痛的死法。", 4.5)
			_spawn_interactable("d3_monitor_drafts", 560, "收下草稿，顺手擦掉黑屏上的指纹", "趴在工位上小憩片刻", true)
			_spawn_interactable("d3_office_shredder", 760, "翻找打印室碎纸机里的残页", "", false, Color(0.76, 0.88, 0.98))
			_spawn_interactable("d3_office_fuse_peek", 1140, "观察走廊闪烁的杂物室老电箱", "", false, Color(0.95, 0.72, 0.56))
			_spawn_interactable("d3_enter_storage", 1360, "前往走廊尽头的杂物室")
			hud.show_deja_vu(6)

		"day3_storage":
			_room_width = 1400.0
			room_art.configure("storage_room", _room_width, false)
			player.set_bounds(100, 1280)
			player.position = Vector2(180, room_art.floor_y)
			_dark_room_mode = true
			_has_broom = false
			darkness_overlay.color = Color(0.01, 0.015, 0.02, 0.78)
			AudioManager.set_atmosphere(40.0, 0.0, 0.65)
			GameState.set_day_meta(3, "14:20", "星渊互动 · 杂物室", "屋里漆黑一片，打开手电（PC按 F）小心摸清里面的情况")
			hud.show_subtitle("杂物室伸手不见五指，空气里弥漫着发霉的纸张味……", 4.5)
			hud.show_deja_vu(7)
			_spawn_interactable("d3_take_broom", 345, "拾取墙边的长柄扫把")
			_spawn_interactable("d3_disarm_shelf", 620, "用长柄扫把远远探一探废纸堆后的货架", "直接迈步踩进废纸堆", true)
			_spawn_interactable("d3_antique_mirror", 1160, "走近最深处盖着旧布的雕花古镜")

		"day3_overpass":
			_room_width = 1600.0
			room_art.configure("street_zebra", _room_width, false)
			player.set_bounds(100, 1500)
			player.position = Vector2(260, room_art.floor_y)
			AudioManager.set_atmosphere(54.0, 0.0, 0.75)
			GameState.set_day_meta(3, "18:10", "下班天桥口", "失控货车冲向苏棠——快赶过去！")
			_spawn_npc("sutang", "苏棠", 960, -1, false)
			_spawn_interactable("d3_save_sutang", 940, "飞扑推开苏棠！")
			_spawn_vehicle_hazard(1620.0, 145.0, 22, true)
			hud.show_deja_vu(22)

		"day3_home_standoff":
			_room_width = 1600.0
			room_art.configure("apartment_1402", _room_width, false)
			room_art.extra_state["mirror_haunt"] = true
			player.set_bounds(120, 1480)
			player.position = Vector2(210, room_art.floor_y)
			AudioManager.set_atmosphere(46.0, 0.0, 0.60)
			GameState.set_day_meta(3, "19:30", "云景公馆 1402 · 玄关与厨房", "玄关与厨房气氛紧绷，小心应对眼前的一切")
			var qh := _spawn_npc("qinghuan", "许清欢", 420, -1, true)
			qh.say("陆沉，你嘴里到底有哪一句是真的？", 4.5)
			_spawn_npc("sutang", "苏棠", 520, -1, true)
			var lw := _spawn_npc("linwei", "林微", 980, -1, true)
			lw.say("你救她的时候，是不是没有任何犹豫？", 5.0)
			_spawn_interactable("d3_foyer_resolve", 450, "坦白救人经过并明确划清界限", "含糊敷衍试图蒙混过关", true)
			_spawn_interactable("d3_kitchen_truth", 980, "直视林微的双眼，说出心里话", "否认监控里的画面", true)
			hud.show_deja_vu(9)

		# ---------------- DAY 4 ----------------
		"day4_office":
			_room_width = 1600.0
			room_art.configure("office_starabyss", _room_width, false)
			player.set_bounds(100, 1500)
			player.position = Vector2(200, room_art.floor_y)
			AudioManager.set_atmosphere(50.0, 0.0, 0.45)
			GameState.set_day_meta(4, "11:30", "星渊互动设计组", "留意办公桌上的异样，再决定今晚的去向")
			_spawn_npc("sutang", "苏棠", 860, -1, true)
			_spawn_interactable("d4_pink_coffee", 420, "把贴着粉色便签的咖啡倒掉", "直接喝下咖啡", false)
			_spawn_interactable("d4_hack_pc", 620, "查看苏棠加密的工作电脑")
			_spawn_interactable("d4_evening_depart", 1200, "独自送微醺的沈曼回豪宅", "带苏棠同赴沈曼的私人酒局", false)
			_spawn_interactable("d4_peephole_door", 1330, "贴近安全通道门玻璃缝窥视门外", "", false, Color(0.76, 0.88, 0.98))
			_spawn_interactable("d4_fire_door", 1420, "推开反锁的安全通道门")
			hud.show_deja_vu(16)

		"day4_villa":
			_room_width = 1600.0
			room_art.configure("shenman_villa", _room_width, false)
			player.set_bounds(110, 1490)
			player.position = Vector2(240, room_art.floor_y)
			_villa_step = 0
			AudioManager.set_atmosphere(48.0, 0.0, 0.55)
			GameState.set_day_meta(4, "21:30", "沈曼独栋豪宅", "在豪宅里周旋，看清沈曼的意图再设法脱身")
			var sm := _spawn_npc("shenman", "沈曼", 620, -1, true)
			sm.say("喝口醒酒茶，或者去泳池边吹吹风？", 4.8)
			_spawn_interactable("d4_villa_tea", 545, "喝下茶几上的醒酒茶")
			_spawn_interactable("d4_villa_water", 820, "借口去吧台倒温水")
			_spawn_interactable("d4_villa_pool", 1090, "走到幽蓝泳池边缘吹风")
			_spawn_interactable("d4_villa_bath", 1380, "红酒湿衣：进蒸汽浴池洗澡")
			_spawn_interactable("d4_villa_exit", 180, "在玄关坦承过去的亏欠，婉拒留宿", "在玄关找借口推卸责任", false)
			hud.show_deja_vu(24)

		"day4_rainy_school":
			_room_width = 1500.0
			room_art.configure("rainy_school", _room_width, true)
			player.set_bounds(100, 1400)
			player.position = Vector2(180, room_art.floor_y)
			_dark_room_mode = true
			darkness_overlay.color = Color(0.01, 0.015, 0.025, 0.80)
			AudioManager.set_atmosphere(42.0, 0.85, 0.55)
			GameState.set_day_meta(4, "01:40", "暴雨校园旧楼档案室", "旧楼断电了，打开手电（PC按 F）在档案柜里寻找当年的证物")
			hud.show_subtitle("暴雨停电的旧教学楼，黑暗中立着几排生锈的铁皮档案柜。", 4.5)
			_spawn_interactable("d4_cab_1", 380, "翻查 1 号铁皮柜")
			_spawn_interactable("d4_cab_2", 620, "翻查 2 号铁皮柜")
			_spawn_interactable("d4_cab_3", 900, "翻查 3 号铁皮柜")
			_spawn_interactable("d4_school_exit", 1320, "带走 U 盘离开旧楼，继续今晚的行程", "两手空空离开旧楼", false)

		# ---------------- DAY 5 ----------------
		"day5_manor":
			_room_width = 1600.0
			room_art.configure("red_rose_manor", _room_width, false)
			player.set_bounds(120, 1480)
			player.position = Vector2(220, room_art.floor_y)
			AudioManager.set_atmosphere(44.0, 0.0, 0.72)
			GameState.set_day_meta(5, "15:00", "红玫瑰废弃公馆 · 地下室", "红玫瑰地下室寒意逼人，稳住心神完成拍摄，再面对长廊里的纪绯")
			var jf := _spawn_npc("jifei", "纪绯（绯红）", 680, -1, true)
			jf.say("最冷漠的绯红，献上最热烈的电锯。", 4.5, Color(0.98, 0.42, 0.42))
			_spawn_npc("shenman", "沈曼", 480, 1, false)
			_spawn_interactable("d5_blood_table", 680, "走上血色十人餐桌开始拍摄")
			_spawn_interactable("d5_playback", 940, "回看刚刚录下的拍摄素材")
			_spawn_interactable("d5_jifei_hall", 1360, "留步面对纪绯，交还转账凭证并担责", "趁乱逃离红玫瑰公馆", false)
			hud.show_deja_vu(14)
			DayCutscenes.play_day5_manor_intro(self)

		"day5_midnight_mirrors":
			_room_width = 1600.0
			room_art.configure("apartment_1402", _room_width, false)
			room_art.extra_state["mirror_haunt"] = true
			player.set_bounds(110, 1490)
			player.position = Vector2(960, room_art.floor_y)
			GameState.mirrors_sealed_count = 0
			AudioManager.set_atmosphere(38.0, 0.0, 0.80)
			GameState.set_day_meta(5, "23:45", "云景公馆 1402 · 午夜", "午夜将至，家里的反光面泛着寒意——先处理客厅的电话")
			var lw := _spawn_npc("linwei", "林微", 990, -1, false)
			lw.say("可乐鸡翅好了……客厅手机响了，你接吗？", 4.5)
			_spawn_interactable("d5_let_linwei_phone", 980, "“我手上有油，你帮我接一下”", "自己走过去接电话", false)
			hud.show_deja_vu(15)

		# ---------------- DAY 6 ----------------
		"day6_office":
			_room_width = 1600.0
			room_art.configure("office_starabyss", _room_width, false)
			player.set_bounds(100, 1500)
			player.position = Vector2(220, room_art.floor_y)
			AudioManager.set_atmosphere(50.0, 0.0, 0.50)
			GameState.set_day_meta(6, "10:00", "星渊互动 · 出发前", "项目资源突遭抽干，决定如何前往伊甸美学公馆交涉")
			_spawn_npc("sutang", "苏棠", 580, -1, false)
			_spawn_npc("shenman", "沈曼", 840, -1, false)
			_spawn_interactable("d6_go_eden", 1280, "召集全组同事一同前往伊甸公馆", "独自一人前往伊甸公馆谈判", true)
			hud.show_deja_vu(26)

		"day6_eden_vip":
			_room_width = 1400.0
			room_art.configure("eden_aesthetics", _room_width, false)
			player.set_bounds(140, 1260)
			player.position = Vector2(260, room_art.floor_y)
			AudioManager.set_atmosphere(46.0, 0.0, 0.65)
			GameState.set_day_meta(6, "14:00", "伊甸美学公馆 · 四楼 VIP 套房", "白瑾抛出了最后通牒，留意套房里的陈设，寻找破局之法")
			var bj := _spawn_npc("baijin", "白瑾", 960, -1, false)
			bj.say("戴上这条项圈当听话的猎犬，否则毁掉你全家。", 5.0)
			_spawn_interactable("d6_silver_mirror", 415, "拿起桌边的银框镜子")
			_spawn_interactable("d6_collar", 880, "拾起桌上的宝石丝巾项圈")
			hud.show_deja_vu(17)

		"day6_studio":
			_room_width = 1600.0
			room_art.configure("office_starabyss", _room_width, false)
			player.set_bounds(120, 1480)
			player.position = Vector2(240, room_art.floor_y)
			AudioManager.set_atmosphere(52.0, 0.0, 0.45)
			GameState.set_day_meta(6, "17:30", "星渊互动录音棚 & 大堂", "在录音棚录完主题曲母带，再下楼处理大堂里的骚动")
			_spawn_npc("sutang", "苏棠", 880, -1, false)
			_spawn_npc("shenman", "沈曼", 1040, -1, false)
			_spawn_interactable("d6_record_song", 520, "操作录音台录制主题曲母带")
			_spawn_interactable("d6_protect_photo", 1320, "冲进纷飞的传单中拾起照片")

		# ---------------- DAY 7 ----------------
		"day7_hotel":
			_room_width = 1400.0
			room_art.configure("shabby_hotel", _room_width, true)
			player.set_bounds(120, 1280)
			player.position = Vector2(220, room_art.floor_y)
			AudioManager.set_atmosphere(44.0, 0.60, 0.60)
			GameState.set_day_meta(7, "11:00", "小巷尽头破旧旅馆", "破旧旅馆里藏着原主最沉重的一笔债，做出最终抉择")
			var wq := _spawn_npc("wanqing", "周晚晴", 880, -1, false)
			wq.say("白医生说，只要拿到这笔钱，小念就能活下去……", 5.0)
			_spawn_interactable("d7_pay_debt", 860, "揭穿骗局，签字卖房还清 72 万债务", "动杀心让债主彻底消失", false)
			hud.show_deja_vu(18)

		"day7_rental":
			_room_width = 1400.0
			room_art.configure("old_rental", _room_width, true)
			player.set_bounds(120, 1280)
			player.position = Vector2(240, room_art.floor_y)
			AudioManager.set_atmosphere(40.0, 0.70, 0.65)
			GameState.set_day_meta(7, "22:30", "老旧出租屋 · 终局前夜", "终局前夜，解开知夏的心结，准备迎接 00:00")
			var zx := _spawn_npc("zhixia", "陆知夏", 680, -1, false)
			zx.say("刚才陈凯打来电话……旧房里是不是我妈妈？", 5.0)
			_spawn_npc("linwei", "林微", 980, -1, false)
			_spawn_interactable("d7_confess_zhixia", 680, "向知夏坦白当年的真相", "回避问题，保持沉默", false)
			_spawn_interactable("d7_enter_midnight", 1180, "踏入 23:59 异化的公馆长廊（终局之夜）")
			DayCutscenes.play_day7_chenkai_and_chairs(self)

		"day7_abyss_boss":
			_room_width = 1560.0
			room_art.configure("eden_abyss", _room_width, false)
			_mirror_boss_phase = 1
			_mirror_hp = 3
			room_art.extra_state["truth_mirror_hp"] = 3
			room_art.extra_state["broken_chains"] = GameState.get_helper_count()
			player.set_bounds(110, 1440)
			player.position = Vector2(220, room_art.floor_y)
			AudioManager.set_atmosphere(34.0, 0.0, 0.95)
			AudioManager.set_heartbeat(128.0)
			_blood_pulse = 0.45
			GameState.set_day_meta(7, "00:00", "异化伊甸公馆 · 血色十人餐桌", "抵抗镜中陆沉残魂，在觉醒众人掩护下击碎真相之镜！")

			_spawn_npc("linwei", "林微", 460, 1, false)
			if GameState.is_guqinglan_resolved():
				_spawn_npc("guqinglan", "顾青岚", 640, 1, true)
			_spawn_npc("mirror_luchen", "镜中陆沉", 880, -1, true)
			_spawn_npc("baijin", "白瑾", 1240, -1, true)
			_spawn_npc("faceless_ghost", "裂面女鬼", 1310, -1, true)
			_run_day7_abyss_intro()

	_spawn_room_occluders()
	_spawn_stage_clues(stage_id)
	_schedule_stage_phone_ping(stage_id, _stage_seq)
	if _stealth_ctrl:
		_stealth_ctrl.setup_stage(stage_id, room_art.floor_y, room_art.char_scale, room_art)

func _on_cutscene_mood_changed(mood: String) -> void:
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var base_z: Vector2 = _get_base_camera_zoom()
	var target_z: Vector2 = base_z
	match mood:
		"yandere":
			target_z = base_z * 1.09
			trigger_camera_shake(4.5, 0.20)
		"broken":
			target_z = base_z * 1.04
	if _cam_zoom_tween and _cam_zoom_tween.is_valid():
		_cam_zoom_tween.kill()
	_cam_zoom_tween = create_tween()
	_cam_zoom_tween.tween_property(camera, "zoom", target_z, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _spawn_stage_clues(stage_id: String) -> void:
	var clues: Array = _ExpData.STAGE_CLUES.get(stage_id, [])
	for c in clues:
		var cid: String = str(c["id"])
		var prefix: String = "重看：" if GameState.has_clue(cid) else "调查："
		var it := _spawn_interactable(cid, float(c["x"]), prefix + str(c["prompt"]), "", false, Color(0.76, 0.88, 0.98))
		it.interact_radius = 96.0
	# 可拾取的物理道具
	var pickups: Array = _ExpData.STAGE_PICKUPS.get(stage_id, [])
	for p in pickups:
		var pid: String = str(p["id"])
		if not GameState.has_item(pid) and not GameState.is_item_used(pid):
			var pit := _spawn_interactable(pid, float(p["x"]), "拾取：" + str(p["prompt"]), "", false, Color(0.96, 0.84, 0.44))
			pit.interact_radius = 92.0
	# 实体道具使用目标点（暗格、档案柜、老电箱、镜面封印等）
	var targets: Array = _ExpData.STAGE_ITEM_TARGETS.get(stage_id, [])
	for tg in targets:
		var tid: String = str(tg["id"])
		var req: String = str(tg["requires_item"])
		if not GameState.is_item_used(req):
			var p_txt: String = str(tg["unlocked_prompt"]) if GameState.has_item(req) else str(tg["locked_prompt"])
			var tit := _spawn_interactable(tid, float(tg["x"]), p_txt, "", false, Color(0.54, 0.92, 0.74))
			tit.interact_radius = 96.0
	# 死后轮回残影：只有真正死过对应死法后，重来该场景才会刷出淡紫色记忆残影！
	var echo: Dictionary = _ExpData.DEATH_ECHOES.get(stage_id, {})
	if not echo.is_empty() and GameState.discovered_deaths.has(str(echo["death_id"])):
		var eit := _spawn_interactable(str(echo["id"]), float(echo["x"]), str(echo["prompt"]), "", false, Color(0.76, 0.58, 0.98))
		eit.interact_radius = 100.0

func _schedule_stage_phone_ping(stage_id: String, seq: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ping: Dictionary = _ExpData.STAGE_PHONE_PINGS.get(stage_id, {})
	if ping.is_empty():
		return
	var delay_s: float = float(ping.get("delay", 1.8))
	await get_tree().create_timer(delay_s).timeout
	while is_inside_tree() and _stage_seq == seq and cutscene_ui.is_playing:
		await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or _stage_seq != seq or death_screen.visible or ending_screen.visible:
		return
	hud.show_phone_ping(str(ping["sender"]), str(ping["preview"]), str(ping.get("contact", "")))

func _handle_clue_interact(clue_id: String) -> void:
	var clues: Array = _ExpData.STAGE_CLUES.get(_stage_id, [])
	for c in clues:
		if str(c["id"]) == clue_id:
			var is_new: bool = GameState.add_clue(clue_id, int(c["day"]), str(c["title"]), str(c["detail"]), str(c["heroine"]))
			AudioManager.play_sfx("interact")
			for it in _interactables:
				if it.interact_id == clue_id:
					it.prompt_primary = "重看：" + str(c["prompt"])
					break
			hud.show_inspect_panel(str(c["title"]), str(c["detail"]), str(c["heroine"]), is_new)
			return

func _handle_echo_interact(echo_id: String) -> void:
	var echo: Dictionary = _ExpData.DEATH_ECHOES.get(_stage_id, {})
	if not echo.is_empty() and str(echo["id"]) == echo_id:
		AudioManager.play_sfx("heartbeat", 0.55)
		trigger_camera_shake(4.0, 0.18)
		hud.show_inspect_panel(str(echo["title"]), str(echo["detail"]), str(echo["heroine"]), false)

func _on_evidence_counter(interact_id: String) -> void:
	if _stage_locked:
		return
	var counter: Dictionary = _ExpData.get_unlocked_counter(interact_id, GameState.discovered_clues)
	if counter.is_empty():
		return
	GameState.record_breakthrough(interact_id)
	AudioManager.play_sfx("relation_up")
	var hero: String = str(counter["heroine"])
	hud.show_relation_feedback(hero, str(counter["feedback"]), true)
	hud.show_subtitle("【线索破局】%s：“%s”" % [str(counter["speaker"]), str(counter["line"])], 4.2, Color(0.76, 0.94, 0.84))
	# 触发该对峙点的最优安全破局分支
	_on_interact(interact_id, false)

# ============================================================================
# 实操交互核心路由
# ============================================================================
func _handle_pickup_interact(item_id: String) -> void:
	var pickups: Array = _ExpData.STAGE_PICKUPS.get(_stage_id, [])
	for p in pickups:
		if str(p["id"]) == item_id:
			GameState.add_item(item_id, str(p["name"]), str(p["icon"]), str(p["desc"]), int(p["day"]))
			AudioManager.play_sfx("clue")
			_disable_interactable(item_id)
			hud.show_subtitle("获得随身道具：%s %s —— %s" % [str(p["icon"]), str(p["name"]), str(p["desc"])], 4.6, Color(0.98, 0.90, 0.62))
			# 动态刷新本场景对应目标点的解锁提示
			var targets: Array = _ExpData.STAGE_ITEM_TARGETS.get(_stage_id, [])
			for tg in targets:
				if str(tg["requires_item"]) == item_id:
					for it in _interactables:
						if it.interact_id == str(tg["id"]):
							it.prompt_primary = str(tg["unlocked_prompt"])
			return

func _handle_item_target_interact(target_id: String) -> void:
	var targets: Array = _ExpData.STAGE_ITEM_TARGETS.get(_stage_id, [])
	for tg in targets:
		if str(tg["id"]) == target_id:
			var req: String = str(tg["requires_item"])
			if not GameState.has_item(req):
				AudioManager.play_sfx("interact")
				hud.show_subtitle(str(tg["locked_hint"]), 4.2, Color(0.95, 0.86, 0.68))
				return
			GameState.use_item(req)
			_disable_interactable(target_id)
			AudioManager.play_sfx("unlock")
			trigger_camera_shake(5.0, 0.20)
			var is_new: bool = GameState.add_clue(str(tg["reward_clue_id"]), int(tg["day"]), str(tg["reward_title"]), str(tg["reward_detail"]), str(tg["reward_heroine"]))
			# 真实场景物理收益联动
			if target_id == "use_d3_fusebox":
				darkness_overlay.color.a = minf(darkness_overlay.color.a, 0.42)
				if _stealth_ctrl:
					_stealth_ctrl.apply_item_weaken("lights_boost")
			elif target_id == "use_d5_ward_mirror":
				if _stealth_ctrl:
					_stealth_ctrl.apply_item_weaken("slow_and_stun")
			elif target_id == "use_d6_purifier":
				if _stealth_ctrl:
					_stealth_ctrl.apply_item_weaken("suppress_mist")
			elif target_id == "use_d7_altar":
				_mirror_hp = maxi(1, _mirror_hp - 1)
				if _stealth_ctrl:
					_stealth_ctrl.apply_item_weaken("slow_and_stun")
			hud.show_inspect_panel(str(tg["reward_title"]), str(tg["reward_detail"]), str(tg["reward_heroine"]), is_new)
			return

func _on_interact(id: String, is_sec: bool) -> void:
	if _stage_locked:
		return
	_focused_interactable = null
	hud.set_focused_interactable(null)
	if id.begins_with("clue_"):
		_handle_clue_interact(id)
		return
	if id.begins_with("echo_"):
		_handle_echo_interact(id)
		return
	if id.begins_with("item_"):
		_handle_pickup_interact(id)
		return
	if id.begins_with("use_"):
		_handle_item_target_interact(id)
		return

	match id:
		"d2_street_newsstand":
			AudioManager.play_sfx("interact")
			var n_new: bool = GameState.add_clue("clue_d2_newsstand", 2, "04/14 凌晨车祸简讯", "报刊亭角落的旧晚报写着：4 月 14 日凌晨 04:14，城郊环线发生一起蹊跷单车事故，肇事车辆现场未留刹车痕，伤者身份被私立美学机构接管。", "未知")
			hud.show_inspect_panel("04/14 凌晨车祸简讯", "报刊亭角落的旧晚报写着：4 月 14 日凌晨 04:14，城郊环线发生一起蹊跷单车事故，肇事车辆现场未留刹车痕，伤者身份被私立美学机构接管。", "未知", n_new)
		"d3_office_shredder":
			AudioManager.play_sfx("clue")
			var s_new: bool = GameState.add_clue("clue_d3_shredder", 3, "碎纸机拼合的加班单", "你从碎纸篓里拼出半张带红章的加班审批单：04/14 凌晨 02:30，原主陆沉曾最后一次刷卡进出公司，随后直奔城郊方向。", "苏棠 / 沈曼")
			hud.show_inspect_panel("碎纸机拼合的加班单", "你从碎纸篓里拼出半张带红章的加班审批单：04/14 凌晨 02:30，原主陆沉曾最后一次刷卡进出公司，随后直奔城郊方向。", "苏棠 / 沈曼", s_new)
		"d3_office_fuse_peek":
			_disable_interactable("d3_office_fuse_peek")
			AudioManager.play_sfx("door_bang")
			hud.trigger_jumpscare("faceless_ghost", 0.72)
			trigger_camera_shake(9.0, 0.28)
			hud.show_subtitle("滋啦！电箱火花爆闪的一瞬，杂物室门缝里似乎有一张没有五官的苍白脸贴着玻璃一闪而过！", 4.8, Color(0.98, 0.68, 0.62))
		"d4_peephole_door":
			AudioManager.play_sfx("whisper")
			hud.trigger_jumpscare("baijin", 0.52)
			trigger_camera_shake(6.0, 0.22)
			hud.show_subtitle("透过狭窄门缝，你看见楼梯间阴影里站着一抹纯白大褂的轮廓——此刻强闯安全通道门必死无疑！", 4.8, Color(0.96, 0.74, 0.64))
		# ---- DAY 1 ----
		"d1_thank_linwei":
			_countdown_tag = ""
			hud.set_countdown("")
			_disable_interactable("d1_thank_linwei")
			_stage_locked = true
			var lw: CharacterSprite = _npcs["linwei"]
			if not is_sec:
				GameState.linwei_thanked = true
				hud.show_relation_feedback("林微", "她记住了你久违的那句谢谢", true)
				player.sprite.say("……谢谢。", 2.2)
				lw.say("……你刚才，说了谢谢？", 2.8)
				hud.show_subtitle("你在床上虚弱道谢，林微怔住凝视许久后轻轻合门离开……", 3.5)
				await get_tree().create_timer(1.4).timeout
			else:
				GameState.linwei_thanked = false
				hud.show_relation_feedback("林微", "沉默让她眼底最后一点光熄灭了", false)
				hud.show_subtitle("你闭眼沉默不语。她关上门离开，客厅传来压抑的轻泣……", 3.5)
				await get_tree().create_timer(0.9).timeout
			# 林微关门退出主卧
			lw.facing = -1
			lw.is_walking = true
			var tw_exit := create_tween()
			tw_exit.tween_property(lw, "position:x", 1065.0, 0.85)
			await tw_exit.finished
			lw.is_walking = false
			lw.visible = false
			AudioManager.play_sfx("interact")
			# 关门后解锁下床行动！
			player.sprite.is_lying_down = false
			player.position = Vector2(1245, room_art.floor_y)
			player.sprite.facing = -1
			player.can_move = true
			_stage_locked = false
			hud.show_subtitle("卧室门轻轻合上，客厅里隐约传来压抑的低泣声……", 4.5)
			_spawn_interactable("d1_door_crack", 1160, "透过主卧门缝窥探客厅沙发")

		"d1_door_crack":
			GameState.saw_password_door_crack = true
			_disable_interactable("d1_door_crack")
			await DayCutscenes.play_day1_door_crack_0414(self)
			if _stealth_ctrl:
				_stealth_ctrl.activate_patrol(room_art.char_scale)
			hud.show_subtitle("密码是 0414……客厅暗影在走廊徘徊，趁它转身按 [F] 躲掩体或 [G] 关灯去调查线索，再回床躺好。", 5.5, Color(0.95, 0.88, 0.72))
			_spawn_interactable("d1_bed_stealth", 1345, "退回床上装睡（凌晨 02:00 将至）")

		"d1_bed_stealth":
			_disable_interactable("d1_bed_stealth")
			await DayCutscenes.play_day1_0200_approach(self)
			if not GameState.linwei_thanked:
				_npcs["linwei"].knife_raise = 1.0
				AudioManager.play_sfx("knife")
				hud.show_subtitle("凌晨两点，黑暗中寒光一闪——她没有再犹豫。", 2.0, Color(0.98, 0.25, 0.25))
				_trigger_death_delayed(1, 1.3)
				return
			hud.show_deja_vu(19)
			breath_ui.start_challenge("凌晨 02:00 · 林微床边三次举刀", "举刀瞬间按住屏息按钮（PC按空格），落刀间隙松开换气", 3, 2.4, 1.8)
			var ok: bool = await breath_ui.completed
			if ok:
				_stage_locked = true
				player.can_move = false
				var lw_night: CharacterSprite = _npcs["linwei"]
				lw_night.knife_raise = 0.0
				lw_night.is_crouching = false
				lw_night.facing = -1
				lw_night.is_walking = true
				var tw_leave := create_tween()
				tw_leave.tween_property(lw_night, "position:x", 1065.0, 1.1)
				hud.show_subtitle("第三次举刀后，她颤抖着收刀退出了卧室。你在被窝里僵卧到天明，活过了第一夜。", 3.5, Color(0.72, 0.92, 0.78))
				await tw_leave.finished
				lw_night.is_walking = false
				lw_night.visible = false
				await get_tree().create_timer(0.55).timeout
				_transition_to_stage("day2_elevator")
			else:
				GameState.trigger_death(19)

		# ---- DAY 2 ----
		"d2_exit_elevator":
			if not GameState.phone_unlocked:
				hud.show_subtitle("先点右上角手机图标（PC按 Tab）输入 0414 解锁手机，确认你的身份再出门！", 3.5, Color(0.98, 0.72, 0.42))
				return
			_disable_interactable("d2_exit_elevator")
			_transition_to_stage("day2_street")

		"d2_alley_mirror":
			_disable_interactable("d2_alley_mirror")
			AudioManager.play_sfx("glass")
			SceneManager.flash_screen(Color(0.85, 0.1, 0.12, 0.55), 0.4)
			var g := _spawn_npc("faceless_ghost", "裂面女鬼", 1180, -1, true)
			g.say("……把脸给我……", 2.5, Color(0.95, 0.25, 0.28))
			await get_tree().create_timer(1.5).timeout
			_transition_to_stage("day2_office")

		"d2_propose_game":
			GameState.game_step_proposal = true
			_disable_interactable("d2_propose_game")
			_npcs["sutang"].dark_mode = true
			_npcs["sutang"].say("被黑化女友追杀的恐怖恋爱游戏？学长，我来画死法草稿。", 4.5)
			hud.show_subtitle("《七日情债》立项完成！现在向右走到大堂，穿鹅黄裙的夏小满正捧着黑咖啡等你。", 4.5)

		"d2_xiaoman_coffee":
			if is_sec:
				GameState.trigger_death(3)
				return
			_disable_interactable("d2_xiaoman_coffee")
			GameState.xiaoman_hotel_settled = true
			_npcs["xiaoman"].say("你给我钱打发我？骗子！！", 3.0)
			await get_tree().create_timer(1.4).timeout
			_transition_to_stage("day2_hotel_alley")

		"d2_xiaoman_scold":
			GameState.xiaoman_scolded = true
			GameState.trigger_death(20)

		"d2_save_cat_mop":
			if not is_sec:
				GameState.xiaoman_saved_cat_cleaned = true
				GameState.sutang_saved_cat = true
				hud.show_relation_feedback("夏小满", "抱开流浪猫并冲净污渍", true)
				room_art.extra_state["spill_cleaned"] = true
				hud.show_subtitle("你抱开流浪猫并亲手冲净地上的咖啡渍。暗处偷看的苏棠，在草稿旁多画了一只守着你的流浪猫。", 4.5, Color(0.75, 0.92, 0.80))
			else:
				hud.show_subtitle("你示意店员处理，独自走向傍晚街头。", 3.0)
			_disable_interactable("d2_save_cat_mop")

		"d2_sutang_stalk":
			if is_sec:
				GameState.trigger_death(4)
				return
			_disable_interactable("d2_sutang_stalk")
			player.can_move = false
			AudioManager.play_sfx("heartbeat")
			_npcs["sutang"].say("学长，你的手怎么在抖……你在怕我包里的东西吗？", 3.5)
			qte_ui.start_timing_strike("路灯下直面苏棠 · 在光区按下保持绝对冷静！", 2, 0.95, 0.16)
			var calm_ok: bool = await qte_ui.finished
			player.can_move = true
			if not calm_ok:
				GameState.trigger_death(4)
				return
			_npcs["sutang"].dark_mode = false
			_npcs["sutang"].say("……我知道了，学长。", 2.5)
			await get_tree().create_timer(1.2).timeout
			_transition_to_stage("day2_night_choice")

		"d2_cook_and_bandage":
			if is_sec:
				GameState.trigger_death(21)
				return
			_disable_interactable("d2_cook_and_bandage")
			GameState.linwei_cooked_bandaged = true
			hud.show_subtitle("你专注替林微包扎好割伤的脚踝，没有分心看手机。后半夜，二楼传来轻响……", 3.5)
			await get_tree().create_timer(1.6).timeout
			_transition_to_stage("day2_midnight_alley")

		"d2_go_bar":
			if is_sec:
				GameState.trigger_death(5)
				return
			_disable_interactable("d2_go_bar")
			GameState.knows_baijin_eden_intel = true
			hud.show_subtitle("你在清吧滴酒不沾，套出白瑾暗中掌控伊甸美学公馆的情报后赶回家。深夜二楼传来脚步声……", 4.0)
			await get_tree().create_timer(1.6).timeout
			_transition_to_stage("day2_midnight_alley")

		"d2_protect_zhixia":
			_disable_interactable("d2_protect_zhixia")
			if not is_sec:
				player.can_move = false
				AudioManager.play_sfx("door_bang")
				trigger_camera_shake(8.0, 0.25)
				qte_ui.start_mash("死死护住陆知夏与遗照，硬扛拳脚撑到店员冲出来！", 5.5, 11.0, 12.0)
				var held: bool = await qte_ui.finished
				player.can_move = true
				if held:
					GameState.linwei_protected_zhixia = true
					hud.show_relation_feedback("林微", "暗处目睹你拼命护住知夏", true)
					hud.show_subtitle("你死死护住了知夏与遗照，暗处尾随的林微目睹了一切。", 3.5)
				else:
					hud.show_subtitle("你被推倒在地，好在店员及时喝退了混混。", 3.0)
			_npcs["zhixia"].say("你身后站着一个没有脸的女人，她想要杀死你。", 4.5, Color(0.98, 0.65, 0.58))
			await get_tree().create_timer(2.2).timeout
			_transition_to_stage("day3_office")

		# ---- DAY 3 ----
		"d3_monitor_drafts":
			if is_sec:
				GameState.trigger_death(6)
				return
			GameState.game_step_drafts = true
			GameState.clue_monitor_pencil = true
			GameState.save_meta()
			_disable_interactable("d3_monitor_drafts")
			hud.show_subtitle("擦掉显示器指纹的瞬间，屏幕里的铅笔线竟比苏棠的笔尖早动了一下！快去右侧闹鬼杂物室。", 5.0, Color(0.98, 0.80, 0.48))

		"d3_enter_storage":
			_disable_interactable("d3_enter_storage")
			_transition_to_stage("day3_storage")

		"d3_take_broom":
			_has_broom = true
			room_art.extra_state["has_broom"] = true
			GameState.add_item("item_d3_broom", "长柄木扫把", "🧹", "可用于远距离挑开废纸堆下的重货架鱼线机关。", 3)
			AudioManager.play_sfx("clue")
			_disable_interactable("d3_take_broom")
			hud.show_subtitle("获得道具：🧹 长柄木扫把，可远距离拆解废纸堆机关！", 3.8, Color(0.98, 0.90, 0.62))

		"d3_disarm_shelf":
			if is_sec or not _has_broom:
				GameState.trigger_death(7)
				return
			GameState.use_item("item_d3_broom")
			room_art.extra_state["shelf_fallen"] = true
			AudioManager.play_sfx("door_bang")
			trigger_camera_shake(9.0, 0.25)
			GameState.shenman_storage_face_saved = true
			hud.show_relation_feedback("沈曼", "替她保住体面并拆解货架机关", true)
			var sm := _spawn_npc("shenman", "沈曼", 480, 1, false)
			sm.say("你……竟然主动拦住苏棠替我圆场？", 4.0)
			_disable_interactable("d3_disarm_shelf")
			hud.show_subtitle("你用长柄扫把远距离挑断鱼线并替沈曼留足体面！现在去最右侧清扫蒙布古镜。", 4.5)

		"d3_antique_mirror":
			_disable_interactable("d3_antique_mirror")
			room_art.extra_state["mirror_uncovered"] = true
			AudioManager.play_sfx("glass")
			_blood_pulse = 0.65
			_spawn_npc("faceless_ghost", "裂面女鬼", 1120, -1, true)
			hud.show_subtitle("旧布滑落，房门反锁！裂面女鬼正从古镜爬出！快拍门呼救！", 5.0, Color(0.95, 0.90, 0.80))
			hud.show_deja_vu(8)
			player.can_move = false
			qte_ui.start_mash("狂拍铁门呼救，撑到夕阳破门而入！", 7.5, 11.5, 14.0)
			var survived: bool = await qte_ui.finished
			if survived:
				SceneManager.flash_screen(Color(1.0, 0.78, 0.42, 0.55), 0.5)
				hud.show_subtitle("苏棠推开门，夕阳暖光击退了镜中异象！", 3.0)
				await get_tree().create_timer(1.4).timeout
				_transition_to_stage("day3_overpass")
			else:
				GameState.trigger_death(8)

		"d3_save_sutang":
			_disable_interactable("d3_save_sutang")
			_car_active = false
			GameState.sutang_saved_truck = true
			hud.show_relation_feedback("苏棠", "生死关头推开她并挡下货车", true)
			AudioManager.play_sfx("car_horn")
			trigger_camera_shake(10.0, 0.30)
			SceneManager.flash_screen(Color(0.95, 0.92, 0.85, 0.5), 0.35)
			hud.show_subtitle("你飞扑推开了苏棠！后背重重擦伤，手机摔落在地，她捡起了碎裂染血的眼镜……", 3.8)
			await get_tree().create_timer(1.8).timeout
			_transition_to_stage("day3_home_standoff")

		"d3_foyer_resolve":
			if is_sec:
				GameState.trigger_death(23)
				return
			_disable_interactable("d3_foyer_resolve")
			hud.show_subtitle("你坦白救人掉手机并划清界限，化解了玄关三女对峙。走向右侧厨房面对林微。", 4.5)

		"d3_kitchen_truth":
			if is_sec:
				GameState.trigger_death(9)
				return
			_disable_interactable("d3_kitchen_truth")
			player.can_move = false
			_npcs["linwei"].knife_raise = 0.85
			AudioManager.play_sfx("knife")
			qte_ui.start_timing_strike("厨房刀锋悬停 · 直视林微双眼稳稳说出真心话！", 2, 1.0, 0.15)
			var honest_ok: bool = await qte_ui.finished
			player.can_move = true
			if not honest_ok:
				GameState.trigger_death(9)
				return
			GameState.linwei_kitchen_honest = true
			_npcs["linwei"].knife_raise = 0.0
			_npcs["linwei"].dark_mode = false
			_npcs["linwei"].say("……转过身，我给你后背上药。", 3.5)
			await get_tree().create_timer(1.6).timeout
			_transition_to_stage("day4_office")

		# ---- DAY 4 ----
		"d4_pink_coffee":
			if is_sec:
				GameState.trigger_death(16)
				return
			_disable_interactable("d4_pink_coffee")
			hud.show_subtitle("你不动声色倒掉了迷药咖啡。快去调查苏棠的加密电脑！", 4.0)

		"d4_hack_pc":
			player.can_move = false
			computer_ui.open_blueprint_hack()
			var solved: bool = await computer_ui.puzzle_closed
			player.can_move = true
			if solved:
				GameState.sutang_exposed_blueprint = true
				_disable_interactable("d4_hack_pc")
				hud.show_subtitle("你当面拆穿了《地下室改造图纸》并严格控距！现在前往右侧决定今晚去向。", 4.5)

		"d4_evening_depart":
			if is_sec:
				GameState.trigger_death(10)
				return
			_disable_interactable("d4_evening_depart")
			_transition_to_stage("day4_villa")

		"d4_fire_door":
			GameState.trigger_death(13)

		"d4_villa_tea":
			GameState.trigger_death(24)

		"d4_villa_water":
			_disable_interactable("d4_villa_water")
			player.can_move = false
			_npcs["shenman"].say("哎呀，红酒洒你身上了……怎么心跳这么快？", 4.0)
			breath_ui.start_challenge("沈曼贴身试探 · 稳住呼吸绝不露怯", "她凑近凝视时按住屏息（PC按空格），保持绝对冷静", 2, 2.1, 1.6)
			var calm_villa: bool = await breath_ui.completed
			player.can_move = true
			if not calm_villa:
				GameState.trigger_death(25)
				return
			_villa_step = 1
			hud.show_subtitle("你神色如常地拿纸巾擦干红酒，沈曼眼里闪过一丝诧异。现在可以回玄关告别了。", 5.0)

		"d4_villa_pool":
			GameState.trigger_death(11)

		"d4_villa_bath":
			GameState.trigger_death(12)

		"d4_villa_exit":
			if is_sec:
				GameState.trigger_death(25)
				return
			if _villa_step < 1:
				hud.show_subtitle("直接离开显得心虚，先去吧台倒杯温水稳住沈曼。", 3.5)
				return
			_disable_interactable("d4_villa_exit")
			GameState.shenman_villa_passed = true
			_npcs["shenman"].say("你果然已经不是那个陆沉了……小心白瑾。", 3.5)
			await get_tree().create_timer(1.6).timeout
			_transition_to_stage("day4_rainy_school")

		"d4_cab_1":
			_disable_interactable("d4_cab_1")
			hud.show_subtitle("1 号柜里全是发霉的旧成绩单，继续往右找。", 3.0)

		"d4_cab_2":
			_disable_interactable("d4_cab_2")
			hud.show_subtitle("2 号柜里只有一张当年校长的表扬信，不是这个。", 3.0)

		"d4_cab_3":
			GameState.qinghuan_found_usb = true
			hud.show_relation_feedback("许清欢", "找回替父亲平反的旧档 U 盘", true)
			_disable_interactable("d4_cab_3")
			room_art.trigger_lightning()
			hud.show_subtitle("找到了！泛黄牛皮袋里藏着替许清欢父亲平反的旧档 U 盘！快向右撤离！", 4.8, Color(0.65, 0.95, 0.72))

		"d4_school_exit":
			_disable_interactable("d4_school_exit")
			if not is_sec:
				GameState.xiaoman_er_stayed = true
			await DayCutscenes.play_day4_oden_and_er(self, not is_sec)
			_transition_to_stage("day5_manor")

		# ---- DAY 5 ----
		"d5_blood_table":
			_disable_interactable("d5_blood_table")
			player.can_move = false
			AudioManager.play_sfx("chainsaw")
			breath_ui.start_challenge("血色十人餐桌 · 纪绯真电锯绕桌", "电锯掠过衣襟时按住屏息按钮（PC按空格）稳住心神，撑到喊卡！", 3, 2.5, 1.7)
			var ok5: bool = await breath_ui.completed
			player.can_move = true
			if ok5:
				GameState.game_step_promo = true
				hud.show_subtitle("“卡！”宣传片成片保存。你可以检视右侧回放，或前往长廊面对纪绯。", 4.5, Color(0.75, 0.94, 0.80))
			else:
				GameState.trigger_death(14)

		"d5_playback":
			player.can_move = false
			computer_ui.open_playback_align()
			await computer_ui.puzzle_closed
			player.can_move = true

		"d5_jifei_hall":
			if not is_sec:
				GameState.jifei_stayed_compensated = true
				hud.show_relation_feedback("纪绯", "归还转账凭证并签下真实赔偿承诺", true)
				hud.show_subtitle("你交还两周前的原始转账凭证并签下赔偿承诺。卸妆后的纪绯用本名签字，第一次没有看镜头。", 4.5)
			else:
				hud.show_subtitle("你趁乱逃出了红玫瑰公馆，身后传来电锯冷冷的余音……", 3.5)
			_disable_interactable("d5_jifei_hall")
			await get_tree().create_timer(1.8).timeout
			_transition_to_stage("day5_midnight_mirrors")

		"d5_let_linwei_phone":
			_disable_interactable("d5_let_linwei_phone")
			GameState.qinghuan_school_bullying = true
			if not is_sec:
				GameState.linwei_answered_phone = true
				hud.show_subtitle("林微接听电话后，把修好的全家福摆回桌上！现在午夜将至——快在 45 秒内封严全部 5 处反光面！", 5.5, Color(0.98, 0.82, 0.45))
			else:
				hud.show_subtitle("午夜将至，用黑布遮严屋里的 5 处反光面。", 5.0, Color(0.95, 0.88, 0.72))
			_start_midnight_mirror_sealing()

		"seal_mirror_foyer", "seal_mirror_table", "seal_mirror_tv", "seal_mirror_bath", "seal_mirror_vanity":
			var key := id.replace("seal_", "")
			if not room_art.sealed_mirrors.get(key, false):
				room_art.sealed_mirrors[key] = true
				GameState.mirrors_sealed_count += 1
				_disable_interactable(id)
				hud.show_subtitle("已用黑布封严（%d / 5）！" % GameState.mirrors_sealed_count, 2.0, Color(0.72, 0.92, 0.78))
				if GameState.mirrors_sealed_count >= 5:
					_countdown_tag = ""
					hud.set_countdown("")
					AudioManager.play_sfx("glass")
					hud.show_subtitle("全部 5 处反光面封严！二楼突然传来巨响——知夏用闹钟砸碎了异化镜面：“她已经锁定你了。”", 4.5)
					await get_tree().create_timer(2.2).timeout
					_transition_to_stage("day6_office")

		# ---- DAY 6 ----
		"d6_go_eden":
			if is_sec:
				GameState.trigger_death(26)
				return
			_disable_interactable("d6_go_eden")
			GameState.shenman_brought_team_eden = true
			_transition_to_stage("day6_eden_vip")

		"d6_collar":
			GameState.trigger_death(17)

		"d6_silver_mirror":
			_disable_interactable("d6_silver_mirror")
			player.can_move = false
			qte_ui.start_timing_strike("抓准白瑾逼近瞬间 · 举起银框镜反光直刺其面门！", 2, 1.05, 0.15)
			var mirror_ok: bool = await qte_ui.finished
			player.can_move = true
			if not mirror_ok:
				GameState.trigger_death(17)
				return
			AudioManager.play_sfx("glass")
			trigger_camera_shake(9.0, 0.25)
			SceneManager.flash_screen(Color(1.0, 0.96, 0.88, 0.55), 0.35)
			_npcs["baijin"].dark_mode = true
			_npcs["baijin"].say("你竟敢拿镜子照我……我要你全家陪葬！！", 4.0, Color(0.98, 0.30, 0.32))
			hud.show_subtitle("白瑾瓷娃娃般的脸皮下渗出极细血线裂痕！速回公司录音棚完成《诅咒主题曲》！", 4.0)
			await get_tree().create_timer(2.0).timeout
			_transition_to_stage("day6_studio")

		"d6_record_song":
			player.can_move = false
			audio_minigame.open_minigame()
			var ok_song: bool = await audio_minigame.finished
			player.can_move = true
			_disable_interactable("d6_record_song")
			if ok_song:
				GameState.game_step_theme_song = true
				GameState.sutang_heard_theme_song = true
				GameState.shenman_heard_theme_song = true
				hud.show_subtitle("《诅咒主题曲》母带完成！苏棠画了一扇能从里面打开的门，沈曼递出垫资合同。突然流鼻血、大堂传单漫天飞来！", 5.5, Color(0.98, 0.84, 0.52))
			else:
				hud.show_subtitle("你只带走了试听小样，游戏停在了最后一步之前……大堂突然漫天飞起黑白传单！", 4.5)

		"d6_protect_photo":
			_disable_interactable("d6_protect_photo")
			player.can_move = false
			trigger_camera_shake(7.0, 0.25)
			qte_ui.start_mash("顶着狂涌人群与漫天传单，死死护住周小念的照片！", 5.5, 11.0, 12.0)
			await qte_ui.finished
			player.can_move = true
			hud.show_subtitle("你冲进人群护住了周小念的照片，丢掉工作身败名裂。第七天，必须找到周晚晴母女还清 72 万。", 4.0)
			await get_tree().create_timer(1.8).timeout
			_transition_to_stage("day7_hotel")

		# ---- DAY 7 ----
		"d7_pay_debt":
			if is_sec:
				GameState.trigger_death(18)
				return
			_disable_interactable("d7_pay_debt")
			GameState.paid_720k_debt = true
			hud.show_subtitle("你签字低价卖房给陈凯，倾尽积蓄还清 72 万债务，一家人搬入简陋却温暖的老旧出租屋。", 4.0)
			await get_tree().create_timer(1.8).timeout
			_transition_to_stage("day7_rental")

		"d7_confess_zhixia":
			_disable_interactable("d7_confess_zhixia")
			if not is_sec:
				GameState.confessed_past_to_zhixia = true
				_npcs["zhixia"].say("……谢谢你告诉我，爸。", 4.0, Color(0.85, 0.94, 0.88))
				hud.show_subtitle("知夏的心结彻底解开。23:59，纸箱一个个变成空椅，地板异化为伊甸公馆长廊！", 4.5)
			else:
				hud.show_subtitle("你选择了沉默。23:59，客厅灯灭，纸箱化作空椅……", 4.0)
			room_art.extra_state["chairs_morphed"] = true

		"d7_enter_midnight":
			_disable_interactable("d7_enter_midnight")
			_transition_to_stage("day7_abyss_boss")

		"d7_fight_mirror_self":
			_disable_interactable("d7_fight_mirror_self")
			GameState.clue_0414_audio = true
			GameState.save_meta()
			player.can_move = false
			hud.show_subtitle("04/14 原声回荡，镜中残影扑面而来！", 4.5, Color(0.95, 0.88, 0.72))
			qte_ui.start_timing_strike("精准反击 · 抹杀镜中原主陆沉残魂！", 3, 1.15, 0.14)
			var win1: bool = await qte_ui.finished
			player.can_move = true
			if win1:
				_mirror_boss_phase = 2
				_npcs["mirror_luchen"].visible = false
				trigger_camera_shake(14.0, 0.4)
				SceneManager.flash_screen(Color(1.0, 0.90, 0.65, 0.6), 0.45)
				hud.show_subtitle("原主残魂消散，右侧的真相之镜露出了裂痕！", 4.5, Color(0.95, 0.88, 0.72))
			else:
				GameState.trigger_death(27)

		"d7_shatter_truth_mirror":
			if _mirror_boss_phase < 2:
				hud.show_subtitle("镜中残影挡在身前，无法靠近真相之镜。", 3.5, Color(0.95, 0.88, 0.72))
				return
			_mirror_hp -= 1
			room_art.extra_state["truth_mirror_hp"] = _mirror_hp
			AudioManager.play_sfx("glass")
			trigger_camera_shake(11.0, 0.28)
			SceneManager.flash_screen(Color(1.0, 0.94, 0.86, 0.55), 0.3)
			if _mirror_hp > 0:
				hud.show_subtitle("真相之镜裂痕蔓延！再击打 %d 次彻底粉碎它！" % _mirror_hp, 3.0, Color(0.98, 0.82, 0.48))
			else:
				_disable_interactable("d7_shatter_truth_mirror")
				_stage_locked = true
				AudioManager.set_heartbeat(0.0)
				hud.show_subtitle("白瑾的纯白伪神像与真相之镜轰然崩塌！七日诅咒彻底终结……", 3.5, Color(1.0, 0.95, 0.80))
				await get_tree().create_timer(2.4).timeout
				var end_id := GameState.resolve_final_ending(true)
				GameState.trigger_ending(end_id)

func _start_midnight_mirror_sealing() -> void:
	_spawn_interactable("seal_mirror_foyer", 190, "用黑布封严【1. 玄关全身镜】")
	_spawn_interactable("seal_mirror_table", 555, "用黑布封严【2. 玻璃茶几】")
	_spawn_interactable("seal_mirror_tv", 805, "用黑布封严【3. 黑屏电视】")
	_spawn_interactable("seal_mirror_bath", 1155, "用黑布封严【4. 卫生间镜】")
	_spawn_interactable("seal_mirror_vanity", 1475, "用黑布封严【5. 卧室梳妆镜】")
	_countdown_tag = "d5_seal_mirrors"
	_countdown_timer = 45.0

func _disable_interactable(id: String) -> void:
	for it in _interactables:
		if it.interact_id == id:
			it.completed = true
			it.enabled = false
			if _focused_interactable == it:
				_focused_interactable = null
				hud.set_focused_interactable(null)

func _trigger_death_delayed(death_id: int, delay_sec: float) -> void:
	_stage_locked = true
	await get_tree().create_timer(delay_sec).timeout
	GameState.trigger_death(death_id)

func _on_flashlight_toggled(is_on: bool) -> void:
	if _dark_room_mode:
		darkness_overlay.color.a = 0.28 if is_on else 0.80
	elif _stealth_lights_cut:
		darkness_overlay.color.a = 0.25 if is_on else 0.62

func _refresh_darkness_overlay() -> void:
	if _dark_room_mode:
		darkness_overlay.color.a = 0.28 if player.flashlight_on else 0.80
	elif _stealth_lights_cut:
		darkness_overlay.color = Color(0.01, 0.015, 0.025, 0.25 if player.flashlight_on else 0.62)
	else:
		darkness_overlay.color.a = 0.0

func _on_phone_unlocked() -> void:
	hud.show_subtitle("手机已解锁！翻看三账号聊天与 04/14 相册后，向右走出电梯。", 4.5, Color(0.75, 0.92, 0.82))

func _on_chapter_jump(day: int) -> void:
	GameState.reset_run(day)
	start_day(day)

func _on_stage_jump(stage_id: String, day: int) -> void:
	GameState.reset_run(day)
	_stage_locked = false
	death_screen.visible = false
	ending_screen.visible = false
	breath_ui.stop_challenge()
	qte_ui.stop_qte()
	audio_minigame.visible = false
	computer_ui.visible = false
	city_map_ui.visible = false
	city_map_ui.is_open = false
	_load_stage(stage_id)

func _on_death_triggered(death_id: int) -> void:
	_stage_locked = true
	player.can_move = false
	city_map_ui.visible = false
	city_map_ui.is_open = false
	hud.close_inspect_panel()
	AudioManager.set_heartbeat(0.0)
	AudioManager.play_sfx("tinnitus", 0.0)
	hud.trigger_jumpscare("faceless_ghost", 0.95)
	trigger_camera_shake(14.0, 0.34)
	death_screen.show_death(death_id, GameState.last_death_was_new)

func _on_ending_triggered(ending_id: String) -> void:
	_stage_locked = true
	player.can_move = false
	hud.close_inspect_panel()
	AudioManager.set_heartbeat(0.0)
	ending_screen.show_ending(ending_id)

func _on_retry_day() -> void:
	var d := GameState.current_day
	GameState.reset_run(d)
	start_day(d)

func _on_restart_loop() -> void:
	GameState.reset_run(1)
	start_day(1)

func _run_day1_prologue() -> void:
	await DayCutscenes.play_day1_prologue(self)
	if _stage_id != "day1_bedroom":
		return
	hud.show_subtitle("她手搭门把回眸，静静望着床上的你。门随时会合上……", 5.5)
	hud.show_deja_vu(1)
	var it := _spawn_interactable("d1_thank_linwei", 1345, "在床上低声说“谢谢”", "闭眼保持沉默装作昏睡", true)
	it.interact_radius = 120.0
	_countdown_tag = "d1_thank_window"
	_countdown_timer = 14.0

func _run_day2_intro() -> void:
	await DayCutscenes.play_day2_morning_home(self)
	hud.show_subtitle("金属轿厢映出你疲惫陌生的脸。先打开右上角手机（PC按 Tab）看看原主陆沉究竟是什么人——锁屏密码或许藏在他的日常习惯里。", 5.5)

func _run_day7_abyss_intro() -> void:
	await DayCutscenes.play_day7_abyss_awakening(self)
	if _stage_id != "day7_abyss_boss":
		return
	var helpers := GameState.get_helper_count()
	hud.show_subtitle("当前觉醒援手：%d 人（需至少 2 人稳住锁链）。播放 04/14 原声并击溃镜中陆沉！" % helpers, 6.0, Color(0.98, 0.82, 0.52))
	if helpers < 2:
		_countdown_tag = "d7_no_helpers"
		_countdown_timer = 3.2
	else:
		_spawn_interactable("d7_fight_mirror_self", 850, "播放 04/14 原声并正面反击镜中陆沉残魂")
		_spawn_interactable("d7_shatter_truth_mirror", 1340, "挥击击碎白瑾伪神像与真相之镜")

func _on_breath_wave_changed(in_danger: bool, _wave_idx: int) -> void:
	if _stage_id == "day1_bedroom" and _npcs.has("linwei"):
		var lw: CharacterSprite = _npcs["linwei"]
		var tw := create_tween()
		tw.tween_property(lw, "knife_raise", 1.0 if in_danger else 0.18, 0.32 if in_danger else 0.48).set_trans(Tween.TRANS_BACK if in_danger else Tween.TRANS_SINE)
		if in_danger:
			AudioManager.play_sfx("knife", 0.35)
			trigger_camera_shake(6.5, 0.22)
			_blood_pulse = 0.42
			SceneManager.flash_screen(Color(0.85, 0.12, 0.16, 0.20), 0.24)
		else:
			_blood_pulse = 0.08

func _process(delta: float) -> void:
	# 自动同步主角与 NPC 的 2.5D 纵深透视比例，并驱动立体家具半透明遮挡反馈
	if player.sprite:
		var target_ps: float = room_art.get_depth_scale(player.position.y)
		if absf(player.sprite.scene_scale - target_ps) > 0.001:
			player.sprite.scene_scale = target_ps
	for npc_val in _npcs.values():
		if is_instance_valid(npc_val) and npc_val is CharacterSprite:
			var npc_sp: CharacterSprite = npc_val
			var ns: float = room_art.get_depth_scale(npc_sp.position.y)
			if absf(npc_sp.scene_scale - ns) > 0.002:
				npc_sp.scene_scale = ns
	for oc in _prop_occluders:
		if is_instance_valid(oc):
			oc.update_player_occlusion(player.position, delta)

	# 2.5D 相机平滑跟随（X 轴横移 + Y 轴柔和纵深视差，竖屏 1.78x 全屏铺满）
	var vp_sz: Vector2 = get_viewport_rect().size
	var half_w: float = (vp_sz.x * 0.5) / maxf(0.1, camera.zoom.x)
	var allow_follow_in_cutscene: bool = (_stage_id == "day1_bedroom" and player.sprite.is_lying_down and not GameState.saw_password_door_crack)
	if not cutscene_ui.is_playing or allow_follow_in_cutscene:
		var target_cam_x := clampf(player.position.x, half_w, maxf(half_w, _room_width - half_w))
		camera.position.x = lerpf(camera.position.x, target_cam_x, minf(1.0, delta * 8.0))
	if _cam_shake_t > 0.0:
		_cam_shake_t = maxf(0.0, _cam_shake_t - delta)
		camera.offset = Vector2(randf_range(-_cam_shake_amp, _cam_shake_amp), randf_range(-_cam_shake_amp * 0.65, _cam_shake_amp * 0.65))
		if _cam_shake_t <= 0.0:
			_cam_shake_amp = 0.0
			camera.offset = Vector2.ZERO
	var depth_t: float = room_art.get_depth_t(player.position.y)
	var target_cam_y: float = 352.0 + depth_t * 16.0
	camera.position.y = lerpf(camera.position.y, target_cam_y, minf(1.0, delta * 5.0))

	hud.set_stamina(player.stamina)
	var modal_open: bool = cutscene_ui.is_playing or city_map_ui.is_open or hud.is_inspect_open() or phone_ui.visible or audio_minigame.visible or computer_ui.visible or death_screen.visible or ending_screen.visible or breath_ui.visible or qte_ui.visible
	player.input_blocked = modal_open
	hud.set_touch_controls_allowed(not modal_open)
	if not modal_open and not _stage_locked and player.flashlight_on:
		if not GameState.consume_battery(delta * 1.4):
			player.set_flashlight(false)
			hud.show_subtitle("手电电量耗尽！搜集线索或道具可补充光能。", 2.6, Color(0.98, 0.45, 0.38))
	if _stealth_ctrl:
		_stealth_ctrl.step(delta, player, modal_open or _stage_locked, room_art.char_scale)

	# 靠近黑化女主/怨灵时的 2.5D 近距离心跳与呼吸暗角氛围
	if not modal_open and _stage_id != "day7_abyss_boss":
		var min_dark_dist := 9999.0
		for npc_val in _npcs.values():
			if is_instance_valid(npc_val) and npc_val is CharacterSprite:
				var npc: CharacterSprite = npc_val
				if npc.visible and npc.dark_mode:
					var dd := npc.position - player.position
					min_dark_dist = minf(min_dark_dist, Vector2(dd.x, dd.y * 1.25).length())
		if min_dark_dist < 250.0:
			var closeness := 1.0 - (min_dark_dist / 250.0)
			_blood_pulse = maxf(_blood_pulse, closeness * 0.22)
			_proximity_hb_cd -= delta
			if _proximity_hb_cd <= 0.0:
				AudioManager.play_sfx("heartbeat", 0.30 + closeness * 0.35)
				_proximity_hb_cd = lerpf(1.35, 0.68, closeness)
		else:
			_blood_pulse = maxf(0.0, _blood_pulse - delta * 0.35)
			_proximity_hb_cd = 0.0

	# 后处理 Shader 动态联动
	var mat := post_fx.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("decay_darkness", GameState.body_decay * 0.55)
		mat.set_shader_parameter("blood_pulse", _blood_pulse)
		mat.set_shader_parameter("glitch_amount", _glitch_amount)

	# 过场演出期间暂停常规操作与热键
	if cutscene_ui.is_playing:
		return

	# 手机热键
	if Input.is_action_just_pressed("toggle_phone") and not death_screen.visible and not ending_screen.visible and not city_map_ui.is_open and not hud.is_inspect_open():
		phone_ui.toggle_phone()

	# 城市场景地图热键 [M]
	if Input.is_physical_key_pressed(KEY_M) and not _m_key_held and not death_screen.visible and not ending_screen.visible and not hud.is_inspect_open():
		_m_key_held = true
		_toggle_city_map()
	elif not Input.is_physical_key_pressed(KEY_M):
		_m_key_held = false

	if _stage_locked or city_map_ui.is_open or hud.is_inspect_open() or phone_ui.visible or audio_minigame.visible or computer_ui.visible:
		if _focused_interactable != null:
			_focused_interactable = null
		hud.set_focused_interactable(null)
		return

	# Day 2 斑马线轿车触发点（2.5D 多车道：锁定玩家当前车道高速冲来，可上下换道或冲刺闪避！）
	if _stage_id == "day2_street" and not _car_active and _car_node == null and player.position.x > 470.0:
		_car_dodged = false
		var lane_y: float = clampf(player.position.y, room_art.floor_top_y + 34.0, room_art.floor_bottom_y - 34.0)
		_spawn_vehicle_hazard(1480.0, 460.0, 2, false, lane_y)
		hud.show_subtitle("刺耳的引擎轰鸣逼近——轿车正沿红色车道冲上斑马线！上下换道 [W/S] 或冲刺闪避！", 3.4, Color(0.95, 0.90, 0.80))

	# 2.5D 移动车辆车道碰撞判定（上下跨车道避开 / Shift 疾跑冲刺 / 退回左侧安全区均可成功躲避）
	if _car_active and _car_node != null:
		_car_node.position.x -= _car_speed * delta
		if _stage_id == "day2_street":
			var dist_x: float = absf(_car_node.position.x - player.position.x)
			var dist_y: float = absf(_car_node.position.y - player.position.y)
			var in_same_lane: bool = dist_y < 36.0
			var evading: bool = player.is_dashing or (player.sprite != null and player.sprite.is_sprinting) or Input.is_action_pressed("sprint")
			if not _car_dodged and dist_x < 115.0 and (evading or not in_same_lane):
				_car_dodged = true
				GameState.register_perfect_counter()
				AudioManager.play_sfx("breath")
				trigger_camera_shake(8.5, 0.26)
				var dodge_msg: String = "★ 极限换道！擦肩躲过轿车（电量 +18% / 镇定 +12%）！向右进入碎镜暗巷！" if not in_same_lane else "★ 极限冲刺！擦肩躲过轿车（电量 +18% / 镇定 +12%）！向右进入碎镜暗巷！"
				hud.show_subtitle(dodge_msg, 3.5, Color(1.0, 0.92, 0.60))
			elif not _car_dodged and player.position.x > 320.0 and dist_x < 62.0 and in_same_lane:
				_car_active = false
				GameState.trigger_death(2)
				return
			elif _car_node.position.x < -200.0:
				_car_active = false
				if not _car_dodged:
					hud.show_subtitle("死里逃生！向右跑进碎镜暗巷！", 3.5, Color(0.72, 0.94, 0.80))
		elif _stage_id == "day3_overpass":
			if _car_node.position.x <= 990.0:
				_car_active = false
				DayCutscenes.play_day3_bloody_glasses_death22(self)
				return

	# 手电筒照射暗处墙面浮现隐藏血字线索
	if UV_SECRETS.has(_stage_id):
		var sec: Dictionary = UV_SECRETS[_stage_id]
		var sx: float = float(sec["x"])
		room_art.uv_secret_text = str(sec["text"])
		room_art.uv_secret_x = sx
		var lit: bool = player.flashlight_on and absf(player.position.x - sx) < 220.0
		room_art.uv_reveal_alpha = lerpf(room_art.uv_reveal_alpha, 1.0 if lit else 0.0, minf(1.0, delta * 6.0))
		if lit and not _uv_secret_found_in_stage:
			_uv_secret_found_in_stage = true
			AudioManager.play_sfx("clue")
			hud.show_subtitle(str(sec["hint"]), 4.8, Color(0.98, 0.42, 0.44))

	# Day 5~7 躯壳机能枯竭（body_decay）渐进幻觉演出
	if GameState.body_decay >= 0.52 and not breath_ui.visible and not qte_ui.visible:
		_decay_hallucination_cd -= delta
		if _decay_hallucination_cd <= 0.0:
			_decay_hallucination_cd = randf_range(18.0, 26.0)
			_glitch_amount = 0.42
			AudioManager.play_sfx("tinnitus" if randf() < 0.5 else "whisper", randf_range(-0.7, 0.7))
			var whispers := [
				"一阵尖锐耳鸣掠过——这具躯壳的倒计时快走到尽头了……",
				"视野边缘闪过重影，镜子里仿佛有人在替你微笑。",
				"手机在兜里莫名震了一下，屏幕上闪过“00 正在看着你”。"
			]
			hud.show_subtitle(whispers[randi() % whispers.size()], 3.2, Color(0.88, 0.72, 0.76))
			var tw_g := create_tween()
			tw_g.tween_property(self, "_glitch_amount", 0.0, 0.45)

	# 暴雨闪电周期
	if _stage_id == "day4_rainy_school":
		_lightning_cd -= delta
		if _lightning_cd <= 0.0:
			_lightning_cd = randf_range(4.5, 8.0)
			room_art.trigger_lightning()
			trigger_camera_shake(5.0, 0.25)

	# 倒计时事件
	if _countdown_tag != "":
		_countdown_timer -= delta
		if _countdown_tag == "d5_seal_mirrors":
			hud.set_countdown("午夜封镜倒计时：%.1f 秒（已封 %d/5）" % [maxf(0.0, _countdown_timer), GameState.mirrors_sealed_count])
		elif _countdown_tag == "d1_thank_window":
			hud.set_countdown("林微即将关门离去：%.1f 秒" % maxf(0.0, _countdown_timer))
		if _countdown_timer <= 0.0:
			var tag := _countdown_tag
			_countdown_tag = ""
			hud.set_countdown("")
			if tag == "d1_thank_window":
				_on_interact("d1_thank_linwei", true)
			elif tag == "d5_seal_mirrors":
				GameState.trigger_death(15)
				return
			elif tag == "d7_no_helpers":
				GameState.trigger_death(27)
				return

	# 查找最近的 2.5D 可交互物体
	var best: Interactable = null
	var best_dist := 9999.0
	for it in _interactables:
		if not it.enabled:
			it.is_focused = false
			continue
		var delta_it: Vector2 = it.position - player.position
		var d: float = Vector2(delta_it.x, delta_it.y * 1.15).length()
		if d <= (it.interact_radius + 18.0) and d < best_dist:
			best = it
			best_dist = d
		it.is_focused = false

	_focused_interactable = best
	hud.set_focused_interactable(_focused_interactable)
	if _focused_interactable != null:
		_focused_interactable.is_focused = true
		if Input.is_action_just_pressed("interact"):
			_focused_interactable.fire(false)
		elif Input.is_action_just_pressed("secondary_action"):
			_focused_interactable.fire(true)
		elif Input.is_physical_key_pressed(KEY_R) and not _r_key_held:
			_r_key_held = true
			var c_hit: Dictionary = _ExpData.get_unlocked_counter(_focused_interactable.interact_id, GameState.discovered_clues)
			if not c_hit.is_empty():
				_on_evidence_counter(_focused_interactable.interact_id)
	if not Input.is_physical_key_pressed(KEY_R):
		_r_key_held = false
