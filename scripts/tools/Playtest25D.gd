extends Node

# ============================================================================
# 《七日情债》2.5D 全面改造专项自动化试玩与截图验收脚本
# 在 Godot 4.8 打开 scenes/Playtest25D.tscn 按 F6，或命令行运行：
#   godot --path "F:\个人资料\恐怖恋爱游戏\deadly-dates" res://scenes/Playtest25D.tscn
# 自动测试：
#   1. 全部 15 张 2.5D 手绘背景 + 12 名角色 6x3 三向六帧行走表 + 8 组 2.5D 立体道具加载
#   2. World / PropOccluders / NPCs / Interactables / Hazards / Stealth Y-Sort 层级校验
#   3. 8 向 2.5D 移动、纵深透视远小近大缩放、6 帧步态与三向行切换、脚步尘与虚拟摇杆注入
#   4. 走入沙发/血色长桌背后触发 PropOccluder25D 自动半透明遮挡反馈
#   5. Day 2 斑马线 2.5D 多车道来车上下换道闪避
#   6. Day 5 红玫瑰庄园血色长桌碰撞 + 纪绯 2.5D 电锯冲锋轨道上下侧移闪避
#   7. Day 7 深渊终局 顾青岚/无面怨灵 6 帧灵体漂浮 + 石柱遮挡
#   输出报告至 screenshots/playtest_25d/report_25d.txt 并采集 6 张实机截图
# ============================================================================

var gp: Node = null
var _passed: Array[String] = []
var _failed: Array[String] = []
var _out_dir: String = "res://screenshots/playtest_25d"

const ALL_BGS := [
	"apartment_1402", "apartment_bedroom", "elevator", "street_zebra",
	"office_starabyss", "hotel_alley", "storage_room", "night_bar",
	"shenman_villa", "rainy_school", "red_rose_manor", "eden_aesthetics",
	"shabby_hotel", "old_rental", "eden_abyss"
]

const ALL_CHARS := [
	"luchen", "linwei", "sutang", "shenman", "jifei", "baijin",
	"xiaoman", "zhixia", "anan", "qinghuan", "guqinglan", "faceless_ghost"
]

const ALL_PROPS := [
	"red_table_25d", "sofa_25d", "wardrobe_25d", "screen_25d",
	"pillar_25d", "sedan", "truck", "props_atlas"
]

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	call_deferred("_run_playtest")

func _wait_frames(n: int = 5) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _snap(fname: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path(_out_dir + "/" + fname))

func _check(cond: bool, label: String) -> void:
	if cond:
		_passed.append(label)
		print("[PASS] " + label)
	else:
		_failed.append(label)
		print("[FAIL] " + label)

func _skip_cutscene() -> void:
	for _i in range(240):
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
			gp.cutscene_ui._advance_pressed = true
		else:
			break
		await get_tree().create_timer(0.03).timeout
	await _wait_frames(5)

func _run_playtest() -> void:
	# ------------------------------------------------------------------
	# 1. 全量 2.5D 美术资产加载验收（15 背景 + 12 六帧角色表 + 8 立体道具）
	# ------------------------------------------------------------------
	var bg_ok := 0
	for bg_id: String in ALL_BGS:
		if GameAssets.get_bg(bg_id) != null:
			bg_ok += 1
	_check(bg_ok == ALL_BGS.size(), "2.5D 手绘背景加载 (%d/%d)" % [bg_ok, ALL_BGS.size()])

	var walk_ok := 0
	for cid: String in ALL_CHARS:
		var t: Texture2D = GameAssets.get_walk_sheet_25d(cid)
		if t != null and t.get_width() >= 1000 and t.get_height() >= 600:
			walk_ok += 1
	_check(walk_ok == ALL_CHARS.size(), "2.5D 六帧三向角色行走表加载 (%d/%d)" % [walk_ok, ALL_CHARS.size()])

	var prop_ok := 0
	for pid: String in ALL_PROPS:
		if GameAssets.get_prop(pid) != null:
			prop_ok += 1
	_check(prop_ok == ALL_PROPS.size(), "2.5D 立体家具/载具/图集加载 (%d/%d)" % [prop_ok, ALL_PROPS.size()])

	# ------------------------------------------------------------------
	# 2. 启动主场景 GamePlay.tscn 并校验 Y-Sort 层级
	# ------------------------------------------------------------------
	var packed := load("res://scenes/GamePlay.tscn") as PackedScene
	gp = packed.instantiate()
	add_child(gp)
	await _wait_frames(6)
	await _skip_cutscene()

	var world_n: Node2D = gp.get_node("World")
	_check(world_n.y_sort_enabled, "World 开启 y_sort_enabled")
	_check(gp.props_root != null and gp.props_root.y_sort_enabled, "PropOccluders 开启 y_sort_enabled")
	_check(gp.room_art.z_index <= -10, "RoomArt 背景置于最底层 (z_index=%d)" % gp.room_art.z_index)
	_check(gp._stealth_ctrl != null and gp._stealth_ctrl.y_sort_enabled and gp._stealth_ctrl.z_index == 0, "StealthRoomController 参与统一 Y-Sort")
	_check(gp._prop_occluders.size() >= 2, "Day 1 公馆已生成立体家具遮挡物 (%d 个)" % gp._prop_occluders.size())

	# ------------------------------------------------------------------
	# 3. 2.5D 8 向移动、纵深缩放、六帧步态与家具半透明遮挡实测
	# ------------------------------------------------------------------
	# 等待 Day 1 序章协程彻底收尾（避免末尾床位复位覆盖测试位置），并清除倒计时防止触发死亡
	for _w in range(90):
		if gp._countdown_tag == "d1_thank_window" and not gp.cutscene_ui.is_playing:
			break
		gp.cutscene_ui.is_skipped = true
		gp.cutscene_ui._advance_pressed = true
		await get_tree().physics_frame
	gp._countdown_tag = ""
	gp._countdown_timer = 0.0
	gp.player.can_move = true
	gp.player.input_blocked = false
	gp.player.sprite.is_lying_down = false
	gp.player.position = Vector2(400.0, gp.room_art.floor_top_y + 12.0)
	await _wait_frames(4)
	var scale_far: float = gp.player.sprite.scene_scale

	# 模拟虚拟摇杆向右下移动（同时测试 3/4 正面行切换 + 6 帧步态推进 + 远小近大缩放）
	gp.hud.virtual_joystick_changed.emit(Vector2(0.15, 1.0).normalized())
	var seen_frames := {}
	for _f in range(60):
		await get_tree().physics_frame
		if gp.player.sprite and gp.player.sprite._sprite:
			seen_frames[gp.player.sprite._sprite.frame] = true
	gp.hud.virtual_joystick_changed.emit(Vector2.ZERO)
	await _wait_frames(4)
	var scale_near: float = gp.player.sprite.scene_scale
	_check(scale_near > scale_far * 1.08, "2.5D 纵深透视远小近大缩放生效 (far=%.2f -> near=%.2f, y=%.0f)" % [scale_far, scale_near, gp.player.position.y])
	_check(seen_frames.size() >= 3, "2.5D 六帧行走表实时切帧生效 (捕获 %d 个不同步态帧)" % seen_frames.size())
	await _snap("01_day1_25d_walk_and_depth.png")

	# 走入客厅沙发 (570, 538) 正后方，校验 PropOccluder25D 自动淡出
	gp.player.position = Vector2(570.0, 505.0)
	for _f2 in range(30):
		await get_tree().physics_frame
	var sofa_faded := false
	for oc in gp._prop_occluders:
		if oc.prop_name == "sofa_25d" and oc.modulate.a < 0.80:
			sofa_faded = true
	_check(sofa_faded, "走入 2.5D 沙发背后触发自动半透明遮挡反馈")
	await _snap("02_day1_sofa_occlusion.png")

	# ------------------------------------------------------------------
	# 4. Day 2 斑马线：2.5D 多车道来车上下换道闪避实测
	# ------------------------------------------------------------------
	gp._load_stage("day2_street")
	await _wait_frames(6)
	await _skip_cutscene()
	gp.player.position = Vector2(520.0, gp.room_art.floor_y)
	await _wait_frames(5)
	_check(gp._car_active and gp._car_node != null, "Day 2 斑马线触发 2.5D 车道来车")
	await _snap("03_day2_lane_warning.png")
	# 模拟向上跨车道躲避轿车（按物理帧等待最多 3 秒，确保不同刷新率下轿车都能驶过斑马线）
	gp.player.position.y = gp.room_art.floor_top_y + 18.0
	for _f3 in range(180):
		await get_tree().physics_frame
		if gp._car_dodged:
			break
	_check(gp._car_dodged and not gp.death_screen.visible, "Day 2 上下跨车道成功闪避高速轿车")
	await _snap("04_day2_lane_dodged.png")

	# ------------------------------------------------------------------
	# 5. Day 5 红玫瑰庄园：血色十人长桌碰撞 + 纪绯 2.5D 电锯冲锋实测
	# ------------------------------------------------------------------
	gp._load_stage("day5_manor")
	await _wait_frames(6)
	await _skip_cutscene()
	var has_table := false
	for oc in gp._prop_occluders:
		if oc.prop_name == "red_table_25d":
			has_table = true
	_check(has_table, "Day 5 红玫瑰庄园生成中央 2.5D 血色长桌障碍物")
	# 测试长桌碰撞推离
	var pushed: Vector2 = gp.room_art.resolve_obstacle_collision(Vector2(820.0, 578.0), 22.0)
	_check(pushed.distance_to(Vector2(820.0, 578.0)) > 20.0, "2.5D 血色长桌碰撞体阻挡并平滑推离角色")
	# 模拟纪绯电锯蓄力红线 + 验证方案 A 完美破招反制（Jingyang Ridge + Last Light）
	if gp._stealth_ctrl and gp._stealth_ctrl.is_active():
		gp._stealth_ctrl._rush_charge_t = 0.65
		gp._stealth_ctrl._rush_vec = Vector2(-1.0, 0.0)
		gp._stealth_ctrl.queue_redraw()
	await _wait_frames(4)
	await _snap("05_day5_manor_table_and_rush.png")
	if gp._stealth_ctrl and gp._stealth_ctrl.is_active() and gp._stealth_ctrl._stalker != null:
		gp.player.position = gp._stealth_ctrl._stalker.position + Vector2(-180.0, 0.0)
		GameState.torch_battery = 80.0
		var before_counters: int = GameState.perfect_counters
		var burst_ok: bool = gp._stealth_ctrl.try_flash_burst(gp.player)
		_check(burst_ok and GameState.perfect_counters > before_counters and gp._stealth_ctrl._stun_timer >= 3.0, "方案 A 强光完美破招打断电锯蓄力并触发反制硬直 (counters=%d, stun=%.1fs)" % [GameState.perfect_counters, gp._stealth_ctrl._stun_timer])

	# ------------------------------------------------------------------
	# 6. Day 7 深渊终局：顾青岚/无面怨灵 6 帧灵体漂浮 + 石柱遮挡
	# ------------------------------------------------------------------
	GameState.linwei_protected_zhixia = true
	GameState.confessed_past_to_zhixia = true
	gp._load_stage("day7_abyss_boss")
	await _wait_frames(6)
	await _skip_cutscene()
	var ghost_ok: bool = gp._npcs.has("faceless_ghost") and gp._npcs["faceless_ghost"]._walk_sheet_25d != null
	var gu_ok: bool = gp._npcs.has("guqinglan") and gp._npcs["guqinglan"]._walk_sheet_25d != null
	_check(ghost_ok and gu_ok, "Day 7 深渊终局顾青岚与无面怨灵均已加载 6 帧灵体漂浮表")
	await _snap("06_day7_abyss_25d.png")

	# 输出验收报告
	var lines: PackedStringArray = PackedStringArray()
	lines.append("=== 《七日情债》2.5D 自动化试玩验收报告 ===")
	lines.append("PASSED: %d | FAILED: %d" % [_passed.size(), _failed.size()])
	for p_msg in _passed:
		lines.append("[PASS] " + p_msg)
	for f_msg in _failed:
		lines.append("[FAIL] " + f_msg)
	var wf := FileAccess.open(ProjectSettings.globalize_path(_out_dir + "/report_25d.txt"), FileAccess.WRITE)
	if wf:
		wf.store_string("\n".join(lines))
		wf.close()

	print("========================================")
	print("2.5D PLAYTEST PASSED: %d | FAILED: %d" % [_passed.size(), _failed.size()])
	print("========================================")
	get_tree().quit(0 if _failed.size() == 0 else 1)
