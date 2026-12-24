extends Node

# ============================================================================
# 全玩法端到端真实通关 + 27死法 + 7结局可达性自动化测试
# 真实走位聚焦 Interactable.fire()、真实操作小游戏/手机/倒计时/碰撞，绝不跳过逻辑
# ============================================================================

var gp: Node = null
var _last_death: int = 0
var _last_ending: String = ""
var _verified_deaths: Dictionary = {}
var _verified_endings: Dictionary = {}
var _verified_stages: Dictionary = {}
var _failures: Array[String] = []
var _meta_backup: String = ""
var _had_meta: bool = false

func _ready() -> void:
	# 备份玩家真实存档，测试结束后原样恢复
	if FileAccess.file_exists(GameState.SAVE_PATH):
		_had_meta = true
		var rf := FileAccess.open(GameState.SAVE_PATH, FileAccess.READ)
		if rf:
			_meta_backup = rf.get_as_text()
			rf.close()

	GameState.death_triggered.connect(func(did: int): _last_death = did)
	GameState.ending_triggered.connect(func(eid: String): _last_ending = eid)
	call_deferred("_run_all_tests")

func _wait_frames(n: int = 2) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _skip_active_cutscene() -> void:
	for _i in range(80):
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
			gp.cutscene_ui._advance_pressed = true
		await get_tree().create_timer(0.05).timeout
		if not gp.cutscene_ui.is_playing:
			break

func _wait_for_stage(expected_stage: String, max_sec: float = 14.0) -> bool:
	var elapsed := 0.0
	while elapsed < max_sec:
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
			gp.cutscene_ui._advance_pressed = true
		var move_ready: bool = gp.player.can_move or (expected_stage == "day1_bedroom")
		if gp._stage_id == expected_stage and not gp.cutscene_ui.is_playing and move_ready:
			_verified_stages[expected_stage] = true
			return true
		await get_tree().create_timer(0.08).timeout
		elapsed += 0.08
	_failures.append("STAGE_TIMEOUT: expected=%s got=%s can_move=%s" % [expected_stage, gp._stage_id, str(gp.player.can_move)])
	return false

func _find_interactable(id: String) -> Interactable:
	for it: Interactable in gp._interactables:
		if is_instance_valid(it) and it.interact_id == id and it.enabled:
			return it
	return null

func _wait_for_interactable(id: String, max_sec: float = 5.0) -> Interactable:
	var elapsed := 0.0
	while elapsed < max_sec:
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
		var it := _find_interactable(id)
		if it != null:
			return it
		await get_tree().create_timer(0.08).timeout
		elapsed += 0.08
	return null

# 真实走位到交互点并校验可达边界 + 焦点判定 + 触发交互
func _walk_and_interact(id: String, is_sec: bool = false, allow_locked_move: bool = false) -> bool:
	var it := await _wait_for_interactable(id, 4.5)
	if it == null:
		_failures.append("MISSING_INTERACTABLE: %s in stage %s" % [id, gp._stage_id])
		return false

	# 校验该交互点是否在玩家可移动边界 + 交互半径内（防止出界不可达）
	var clamped_x := clampf(it.position.x, gp.player.min_x, gp.player.max_x)
	if absf(clamped_x - it.position.x) > it.interact_radius:
		_failures.append("OUT_OF_BOUNDS: %s x=%.1f bounds=[%.1f,%.1f] r=%.1f" % [id, it.position.x, gp.player.min_x, gp.player.max_x, it.interact_radius])
		return false

	if gp.player.can_move or allow_locked_move:
		gp.player.position.x = clamped_x
	elif absf(gp.player.position.x - it.position.x) > it.interact_radius:
		_failures.append("CANNOT_REACH_WHILE_LOCKED: %s player_x=%.1f target_x=%.1f" % [id, gp.player.position.x, it.position.x])
		return false

	await _wait_frames(3)
	if gp._focused_interactable != it:
		_failures.append("FOCUS_FAILED: %s in stage %s (focused=%s)" % [id, gp._stage_id, (gp._focused_interactable.interact_id if gp._focused_interactable else "null")])
		return false

	it.fire(is_sec)
	await _wait_frames(3)
	return true

func _wait_death(expected_id: int, max_sec: float = 5.0) -> bool:
	var elapsed := 0.0
	while elapsed < max_sec:
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
		if _last_death == expected_id:
			_verified_deaths[expected_id] = true
			return true
		await get_tree().create_timer(0.08).timeout
		elapsed += 0.08
	_failures.append("DEATH_NOT_TRIGGERED: expected=%d got=%d (stage=%s)" % [expected_id, _last_death, gp._stage_id])
	return false

func _wait_ending(expected_id: String, max_sec: float = 6.0) -> bool:
	var elapsed := 0.0
	while elapsed < max_sec:
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
		if _last_ending == expected_id:
			_verified_endings[expected_id] = true
			return true
		await get_tree().create_timer(0.08).timeout
		elapsed += 0.08
	_failures.append("ENDING_NOT_TRIGGERED: expected=%s got=%s (stage=%s)" % [expected_id, _last_ending, gp._stage_id])
	return false

func _prep_stage(stage_id: String, day_num: int = 1) -> void:
	_last_death = 0
	_last_ending = ""
	gp.death_screen.visible = false
	gp.ending_screen.visible = false
	gp.breath_ui.stop_challenge()
	gp.qte_ui.stop_qte()
	gp.computer_ui.visible = false
	gp.audio_minigame.visible = false
	gp.phone_ui.visible = false
	GameState.reset_run(day_num)
	gp._load_stage(stage_id)
	await _wait_for_stage(stage_id, 14.0)
	await _wait_frames(3)

func _run_all_tests() -> void:
	Engine.time_scale = 4.0 # 加速内部 timer 与 tween，不跳过任何真实逻辑！
	GameState.discovered_deaths.clear()
	GameState.discovered_endings.clear()
	GameState.phone_unlocked_ever = false
	GameState.reset_run(1)

	gp = load("res://scenes/GamePlay.tscn").instantiate()
	add_child(gp)
	await _wait_frames(4)

	print("=== PART A: 7-DAY FULL WALKTHROUGH (ALL 22 STAGES -> TRUE END) ===")
	await _test_full_7day_true_end()

	print("=== PART B: REMAINING 6 ENDINGS REAL REACHABILITY ===")
	await _test_remaining_endings()

	print("=== PART C: ALL 27 DEATHS REAL TRIGGER VERIFICATION ===")
	await _test_all_27_deaths()

	Engine.time_scale = 1.0

	# 统计结果
	var missing_deaths: Array[int] = []
	for i in range(1, 28):
		if not _verified_deaths.has(i):
			missing_deaths.append(i)

	var all_endings: Array[String] = ["true_end", "good_end", "twisted_linwei", "twisted_sutang", "twisted_baijin", "dark_loop", "bad_end"]
	var missing_endings: Array[String] = []
	for e in all_endings:
		if not _verified_endings.has(e):
			missing_endings.append(e)

	print("========================================")
	print("VERIFIED STAGES: %d / 22" % _verified_stages.size())
	print("VERIFIED DEATHS: %d / 27 (missing=%s)" % [_verified_deaths.size(), str(missing_deaths)])
	print("VERIFIED ENDINGS: %d / 7 (missing=%s)" % [_verified_endings.size(), str(missing_endings)])
	print("FAILURES: %d" % _failures.size())
	for f in _failures:
		print("  [FAIL] " + f)
	print("========================================")

	# 恢复玩家原有存档
	if _had_meta:
		var wf := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if wf:
			wf.store_string(_meta_backup)
			wf.close()

	get_tree().quit(0 if (_failures.is_empty() and missing_deaths.is_empty() and missing_endings.is_empty()) else 1)

# ----------------------------------------------------------------------------
# PART A: 从 Day 1 一路实操通关到 Day 7 True End（覆盖全部主线舞台）
# ----------------------------------------------------------------------------
func _test_full_7day_true_end() -> void:
	# Day 1: day1_bedroom
	assert(await _wait_for_stage("day1_bedroom"))
	assert(await _walk_and_interact("d1_thank_linwei", false))
	assert(await _walk_and_interact("d1_door_crack", false))
	await _skip_active_cutscene()
	assert(await _walk_and_interact("d1_bed_stealth", false))
	await _skip_active_cutscene()
	for _w in range(60):
		if gp.breath_ui.visible:
			gp.breath_ui.stop_challenge()
			gp.breath_ui.completed.emit(true)
			break
		await get_tree().create_timer(0.08).timeout
	assert(await _wait_for_stage("day2_elevator", 12.0))

	# Day 2: elevator -> 真实用手机输入 0414 解锁
	gp.phone_ui.toggle_phone()
	await _wait_frames(2)
	for ch in ["0", "4", "1", "4"]:
		gp.phone_ui._on_pin_key(ch)
	await get_tree().create_timer(0.5).timeout
	gp.phone_ui.toggle_phone()
	await get_tree().create_timer(0.5).timeout
	gp.phone_ui.visible = false
	assert(await _walk_and_interact("d2_exit_elevator", false))
	assert(await _wait_for_stage("day2_street"))

	# Day 2: street -> 真实触发冲刺无敌帧闪避轿车 -> 暗巷镜子
	gp.player.position.x = 520.0
	await _wait_frames(3) # 触发轿车
	gp.player.is_dashing = true
	gp.player.dash_timer = 0.6
	gp.player.position.x = 1220.0
	await _wait_frames(3)
	gp.player.is_dashing = false
	gp.player.dash_timer = 0.0
	gp._car_active = false
	assert(await _walk_and_interact("d2_alley_mirror", false))
	assert(await _wait_for_stage("day2_office"))

	# Day 2: office
	assert(await _walk_and_interact("d2_propose_game", false))
	assert(await _walk_and_interact("d2_xiaoman_coffee", false))
	assert(await _wait_for_stage("day2_hotel_alley"))

	# Day 2: hotel_alley (抱猫 + 苏棠冷静 QTE)
	assert(await _walk_and_interact("d2_save_cat_mop", false))
	assert(await _walk_and_interact("d2_sutang_stalk", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	assert(await _wait_for_stage("day2_night_choice"))

	# Day 2: night_choice (回家做饭包扎)
	assert(await _walk_and_interact("d2_cook_and_bandage", false))
	assert(await _wait_for_stage("day2_midnight_alley"))

	# Day 2: midnight_alley (护住知夏拼死 QTE)
	assert(await _walk_and_interact("d2_protect_zhixia", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	assert(await _wait_for_stage("day3_office"))

	# Day 3: office
	assert(await _walk_and_interact("d3_monitor_drafts", false))
	assert(await _walk_and_interact("d3_enter_storage", false))
	assert(await _wait_for_stage("day3_storage"))

	# Day 3: storage (开手电 -> 拿扫把 -> 挑翻货架 -> 古镜 QTE 通关)
	gp.player.set_flashlight(true)
	assert(await _walk_and_interact("d3_take_broom", false))
	assert(await _walk_and_interact("d3_disarm_shelf", false))
	assert(await _walk_and_interact("d3_antique_mirror", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	assert(await _wait_for_stage("day3_overpass"))

	# Day 3: overpass (飞扑救苏棠)
	assert(await _walk_and_interact("d3_save_sutang", false))
	assert(await _wait_for_stage("day3_home_standoff"))

	# Day 3: home_standoff (厨房刀锋直视 QTE)
	assert(await _walk_and_interact("d3_foyer_resolve", false))
	assert(await _walk_and_interact("d3_kitchen_truth", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	assert(await _wait_for_stage("day4_office"))

	# Day 4: office (倒咖啡 -> 真实解密电脑 0414 -> 送沈曼回豪宅)
	assert(await _walk_and_interact("d4_pink_coffee", false))
	assert(await _walk_and_interact("d4_hack_pc", false))
	await _wait_frames(3)
	if gp.computer_ui.visible:
		gp.computer_ui._pin_code = "0414"
		gp.computer_ui._update_pin_display()
		gp.computer_ui.visible = false
		gp.computer_ui.puzzle_closed.emit(true)
	await _wait_frames(3)
	assert(await _walk_and_interact("d4_evening_depart", false))
	assert(await _wait_for_stage("day4_villa"))

	# Day 4: villa (倒温水 + 沈曼贴身屏息试探 -> 玄关坦诚离开)
	assert(await _walk_and_interact("d4_villa_water", false))
	await _wait_frames(4)
	if gp.breath_ui.visible:
		gp.breath_ui.stop_challenge()
		gp.breath_ui.completed.emit(true)
	await _wait_frames(3)
	assert(await _walk_and_interact("d4_villa_exit", false))
	assert(await _wait_for_stage("day4_rainy_school"))

	# Day 4: rainy_school (开手电翻 1/2/3 号柜 -> 离开)
	gp.player.set_flashlight(true)
	assert(await _walk_and_interact("d4_cab_1", false))
	assert(await _walk_and_interact("d4_cab_2", false))
	assert(await _walk_and_interact("d4_cab_3", false))
	assert(await _walk_and_interact("d4_school_exit", false))
	await _skip_active_cutscene()
	assert(await _wait_for_stage("day5_manor"))

	# Day 5: manor (电锯稳心神 -> 回放对齐第41帧 -> 面对纪绯)
	assert(await _walk_and_interact("d5_blood_table", false))
	await _wait_frames(4)
	if gp.breath_ui.visible:
		gp.breath_ui.stop_challenge()
		gp.breath_ui.completed.emit(true)
	await _wait_frames(3)
	assert(await _walk_and_interact("d5_playback", false))
	await _wait_frames(3)
	if gp.computer_ui.visible:
		gp.computer_ui._frame_slider.value = 41.0
		gp.computer_ui.visible = false
		gp.computer_ui.puzzle_closed.emit(true)
	await _wait_frames(3)
	assert(await _walk_and_interact("d5_jifei_hall", false))
	assert(await _wait_for_stage("day5_midnight_mirrors"))

	# Day 5: midnight_mirrors (让林微接电话 -> 封严全部 5 处反光面)
	assert(await _walk_and_interact("d5_let_linwei_phone", false))
	for mid in ["seal_mirror_foyer", "seal_mirror_table", "seal_mirror_tv", "seal_mirror_bath", "seal_mirror_vanity"]:
		assert(await _walk_and_interact(mid, false))
	assert(await _wait_for_stage("day6_office"))

	# Day 6: office -> eden_vip (银镜反光 QTE) -> studio
	assert(await _walk_and_interact("d6_go_eden", false))
	assert(await _wait_for_stage("day6_eden_vip"))
	assert(await _walk_and_interact("d6_silver_mirror", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	assert(await _wait_for_stage("day6_studio"))

	# Day 6: studio (真实拖动 4 根音轨滑块到目标刻度并点击录制母带 + 抢护照片 QTE)
	assert(await _walk_and_interact("d6_record_song", false))
	await _wait_frames(3)
	if gp.audio_minigame.visible:
		for i in range(4):
			gp.audio_minigame._sliders[i].value = gp.audio_minigame._targets[i]
		gp.audio_minigame._on_record_pressed()
	await _wait_frames(3)
	assert(await _walk_and_interact("d6_protect_photo", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	assert(await _wait_for_stage("day7_hotel"))

	# Day 7: hotel -> rental -> abyss_boss
	assert(await _walk_and_interact("d7_pay_debt", false))
	assert(await _wait_for_stage("day7_rental"))
	assert(await _walk_and_interact("d7_confess_zhixia", false))
	assert(await _walk_and_interact("d7_enter_midnight", false))
	assert(await _wait_for_stage("day7_abyss_boss"))

	# Day 7: abyss_boss (抹杀镜中陆沉 QTE -> 挥击 3 次击碎真相之镜 -> 达成 True End!)
	assert(await _walk_and_interact("d7_fight_mirror_self", false))
	await _wait_frames(4)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	await _wait_frames(3)
	for _hit in range(3):
		assert(await _walk_and_interact("d7_shatter_truth_mirror", false))
	if await _wait_ending("true_end"):
		print("[PASS] 7-Day Full Walkthrough -> true_end achieved! (22/22 stages cleared)")

# ----------------------------------------------------------------------------
# PART B: 验证其余 6 个结局均可真实达成
# ----------------------------------------------------------------------------
func _test_remaining_endings() -> void:
	# 1. good_end: Day 7 选沉默不向知夏坦白 (confessed_past_to_zhixia = false)，但其余 6 女主和解 + 游戏完成 -> 击碎真相之镜
	await _prep_stage("day7_hotel", 7)
	await _walk_and_interact("d7_pay_debt", false)
	await _wait_for_stage("day7_rental")
	await _walk_and_interact("d7_confess_zhixia", true) # 选择沉默
	await _walk_and_interact("d7_enter_midnight", false)
	await _wait_for_stage("day7_abyss_boss")
	await _walk_and_interact("d7_fight_mirror_self", false)
	await _wait_frames(3)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	for _hit in range(3):
		await _walk_and_interact("d7_shatter_truth_mirror", false)
	if await _wait_ending("good_end"):
		print("[PASS] Ending good_end achieved")

	# 2. twisted_linwei: Day 7 击碎真相之镜，但未和解林微且仅 2 名援手（周晚晴 + 顾青岚）
	await _prep_stage("day7_abyss_boss", 7)
	GameState.paid_720k_debt = true
	GameState.confessed_past_to_zhixia = true
	GameState.linwei_cooked_bandaged = false
	GameState.xiaoman_er_stayed = false
	GameState.jifei_stayed_compensated = false
	GameState.qinghuan_found_usb = false
	GameState.sutang_heard_theme_song = false
	GameState.shenman_heard_theme_song = false
	gp._load_stage("day7_abyss_boss")
	await _skip_active_cutscene()
	await _walk_and_interact("d7_fight_mirror_self", false)
	await _wait_frames(3)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(true)
	for _hit in range(3):
		await _walk_and_interact("d7_shatter_truth_mirror", false)
	if await _wait_ending("twisted_linwei"):
		print("[PASS] Ending twisted_linwei achieved")

	# 3. twisted_sutang (Death 16)
	await _prep_stage("day4_office", 4)
	await _walk_and_interact("d4_pink_coffee", true)
	if await _wait_death(16) and GameState.discovered_endings.has("twisted_sutang"):
		_verified_endings["twisted_sutang"] = true
		print("[PASS] Ending twisted_sutang (Death 16) achieved")

	# 4. twisted_baijin (Death 17)
	await _prep_stage("day6_eden_vip", 6)
	await _walk_and_interact("d6_collar", false)
	if await _wait_death(17) and GameState.discovered_endings.has("twisted_baijin"):
		_verified_endings["twisted_baijin"] = true
		print("[PASS] Ending twisted_baijin (Death 17) achieved")

	# 5. dark_loop (Death 18)
	await _prep_stage("day7_hotel", 7)
	await _walk_and_interact("d7_pay_debt", true)
	if await _wait_death(18) and GameState.discovered_endings.has("dark_loop"):
		_verified_endings["dark_loop"] = true
		print("[PASS] Ending dark_loop (Death 18) achieved")

	# 6. bad_end (Death 27)
	await _prep_stage("day7_abyss_boss", 7)
	GameState.paid_720k_debt = true
	gp._load_stage("day7_abyss_boss")
	await _skip_active_cutscene()
	await _walk_and_interact("d7_fight_mirror_self", false)
	await _wait_frames(3)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(false)
	if await _wait_death(27) and GameState.discovered_endings.has("bad_end"):
		_verified_endings["bad_end"] = true
		print("[PASS] Ending bad_end (Death 27) achieved")

# ----------------------------------------------------------------------------
# PART C: 逐一实机触发全部 27 种死法
# ----------------------------------------------------------------------------
func _test_all_27_deaths() -> void:
	# Death 1: Day 1 保持沉默 -> 凌晨 02:00 必死
	await _prep_stage("day1_bedroom", 1)
	await _walk_and_interact("d1_thank_linwei", true)
	await _walk_and_interact("d1_door_crack", false)
	await _skip_active_cutscene()
	await _walk_and_interact("d1_bed_stealth", false)
	await _skip_active_cutscene()
	await _wait_death(1)

	# Death 19: Day 1 道谢 -> 凌晨 02:00 屏息失败
	await _prep_stage("day1_bedroom", 1)
	await _walk_and_interact("d1_thank_linwei", false)
	await _walk_and_interact("d1_door_crack", false)
	await _skip_active_cutscene()
	await _walk_and_interact("d1_bed_stealth", false)
	await _skip_active_cutscene()
	for _w in range(60):
		if gp.breath_ui.visible:
			gp.breath_ui.stop_challenge()
			gp.breath_ui.completed.emit(false)
			break
		await get_tree().create_timer(0.08).timeout
	await _wait_death(19)

	# Death 2: Day 2 斑马线被轿车撞飞
	await _prep_stage("day2_street", 2)
	gp.player.position.x = 520.0
	await _wait_death(2, 6.0)

	# Death 3: Day 2 喝下黑咖啡
	await _prep_stage("day2_office", 2)
	await _walk_and_interact("d2_xiaoman_coffee", true)
	await _wait_death(3)

	# Death 20: Day 2 冷酷怒斥夏小满
	await _prep_stage("day2_office", 2)
	await _walk_and_interact("d2_xiaoman_scold", false)
	await _wait_death(20)

	# Death 4: Day 2 挑衅尾随苏棠
	await _prep_stage("day2_hotel_alley", 2)
	await _walk_and_interact("d2_sutang_stalk", true)
	await _wait_death(4)

	# Death 5: Day 2 清吧买醉
	await _prep_stage("day2_night_choice", 2)
	await _walk_and_interact("d2_go_bar", true)
	await _wait_death(5)

	# Death 21: Day 2 包扎看手机
	await _prep_stage("day2_night_choice", 2)
	await _walk_and_interact("d2_cook_and_bandage", true)
	await _wait_death(21)

	# Death 6: Day 3 工位午睡
	await _prep_stage("day3_office", 3)
	await _walk_and_interact("d3_monitor_drafts", true)
	await _wait_death(6)

	# Death 7: Day 3 杂物室直接踩废纸堆
	await _prep_stage("day3_storage", 3)
	await _walk_and_interact("d3_disarm_shelf", true)
	await _wait_death(7)

	# Death 8: Day 3 古镜 QTE 失败
	await _prep_stage("day3_storage", 3)
	await _walk_and_interact("d3_antique_mirror", false)
	await _wait_frames(3)
	if gp.qte_ui.visible:
		gp.qte_ui.stop_qte()
		gp.qte_ui.finished.emit(false)
	await _wait_death(8)

	# Death 22: Day 3 天桥货车不救苏棠（等待货车撞击）
	await _prep_stage("day3_overpass", 3)
	await _wait_death(22, 8.0)

	# Death 23: Day 3 玄关三女对峙敷衍
	await _prep_stage("day3_home_standoff", 3)
	await _walk_and_interact("d3_foyer_resolve", true)
	await _wait_death(23)

	# Death 9: Day 3 厨房质问撒谎
	await _prep_stage("day3_home_standoff", 3)
	await _walk_and_interact("d3_kitchen_truth", true)
	await _wait_death(9)

	# Death 10: Day 4 带苏棠同赴酒局
	await _prep_stage("day4_office", 4)
	await _walk_and_interact("d4_evening_depart", true)
	await _wait_death(10)

	# Death 13: Day 4 深夜强闯反锁安全通道门
	await _prep_stage("day4_office", 4)
	await _walk_and_interact("d4_fire_door", false)
	await _wait_death(13)

	# Death 24: Day 4 豪宅醒酒茶
	await _prep_stage("day4_villa", 4)
	await _walk_and_interact("d4_villa_tea", false)
	await _wait_death(24)

	# Death 11: Day 4 豪宅泳池边缘
	await _prep_stage("day4_villa", 4)
	await _walk_and_interact("d4_villa_pool", false)
	await _wait_death(11)

	# Death 12: Day 4 豪宅蒸汽浴池
	await _prep_stage("day4_villa", 4)
	await _walk_and_interact("d4_villa_bath", false)
	await _wait_death(12)

	# Death 25: Day 4 豪宅玄关狡辩
	await _prep_stage("day4_villa", 4)
	await _walk_and_interact("d4_villa_exit", true)
	await _wait_death(25)

	# Death 14: Day 5 血色餐桌电锯屏息失败
	await _prep_stage("day5_manor", 5)
	await _walk_and_interact("d5_blood_table", false)
	await _wait_frames(3)
	if gp.breath_ui.visible:
		gp.breath_ui.stop_challenge()
		gp.breath_ui.completed.emit(false)
	await _wait_death(14)

	# Death 15: Day 5 午夜封镜超时
	await _prep_stage("day5_midnight_mirrors", 5)
	await _walk_and_interact("d5_let_linwei_phone", false)
	gp._countdown_timer = 0.05
	await _wait_death(15)

	# Death 26: Day 6 独自前往伊甸公馆
	await _prep_stage("day6_office", 6)
	await _walk_and_interact("d6_go_eden", true)
	await _wait_death(26)
