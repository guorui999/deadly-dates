extends Node

# ============================================================================
# 6大好玩性优化专项真实测试 + 实机截图采集
# ============================================================================
var gp: Node = null
var _passed: Array[String] = []
var _failed: Array[String] = []
var _out_dir: String = "F:/个人资料/恐怖恋爱游戏/deadly-dates/screenshots/fun_opt_qa"
var _meta_backup: String = ""
var _had_meta: bool = false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_out_dir)
	if FileAccess.file_exists(GameState.SAVE_PATH):
		_had_meta = true
		var rf := FileAccess.open(GameState.SAVE_PATH, FileAccess.READ)
		if rf:
			_meta_backup = rf.get_as_text()
			rf.close()
	call_deferred("_run")

func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _snap(fname: String) -> void:
	await _wait_frames(4)
	if DisplayServer.get_name() == "headless":
		return
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(_out_dir + "/" + fname)

func _check(cond: bool, label: String) -> void:
	if cond:
		_passed.append(label)
		print("[PASS] " + label)
	else:
		_failed.append(label)
		print("[FAIL] " + label)

func _run() -> void:
	var packed := load("res://scenes/GamePlay.tscn") as PackedScene
	gp = packed.instantiate()
	add_child(gp)
	await _wait_frames(6)

	# 跳过 Day 1 开场过场并等待 d1_thank_linwei 交互点生成
	GameState.discovered_deaths["1"] = true
	for _i in range(300):
		if gp.cutscene_ui.is_playing:
			gp.cutscene_ui.is_skipped = true
			gp.cutscene_ui._advance_pressed = true
		var found_d1 := false
		for it in gp._interactables:
			if it.interact_id == "d1_thank_linwei":
				found_d1 = true
				break
		if found_d1 and not gp.cutscene_ui.is_playing:
			break
		await get_tree().create_timer(0.05).timeout
	await _wait_frames(6)

	# --- 1. 音频引擎多层氛围与立体声测试 ---
	AudioManager.set_mood("tense")
	AudioManager.play_sfx("wechat_msg", -0.5)
	AudioManager.play_sfx("knife", 0.6)
	AudioManager.play_tone(440.0, 0.15, true, 0.0)
	_check(AudioManager._mood == "tense", "AudioManager 氛围切换与立体声SFX")

	# --- 2. 既视感二周目危险标记 + 好感微反馈浮条 + 手电隐藏血字 ---
	for it in gp._interactables:
		if it.interact_id == "d1_thank_linwei":
			gp.player.position = it.position
			break
	await _wait_frames(6)
	var sec_txt: String = gp.hud._btn_secondary.text
	_check("既视感" in sec_txt, "既视感危险选项自动标注 (" + sec_txt + ")")
	gp.hud.show_relation_feedback("林微", "她记住了你久违的那句谢谢", true)
	await _wait_frames(3)
	_check(gp.hud._rel_card.visible, "女主态度/好感微反馈浮条显示")
	await _snap("01_deja_vu_and_relation.png")

	# 手电隐藏血字（Day 1 客厅墙角 x=860）
	gp.player.can_move = true
	gp.player.position.x = 860.0
	gp.player.set_flashlight(true)
	for _i in range(45):
		await _wait_frames(2)
		if gp._uv_secret_found_in_stage and gp.room_art.uv_reveal_alpha > 0.4:
			break
	_check(gp._uv_secret_found_in_stage and gp.room_art.uv_reveal_alpha > 0.35, "手电筒照出暗处隐藏血字 (alpha=%.2f)" % gp.room_art.uv_reveal_alpha)
	await _snap("02_flashlight_uv_secret.png")
	gp.player.set_flashlight(false)

	# --- 3. 混音台无剧透 + 实时示波器共振 ---
	gp.audio_minigame.open_minigame()
	await _wait_frames(4)
	var has_spoiler := false
	for ch in gp.audio_minigame.find_children("*", "Label", true, false):
		if "目标刻度" in ch.text:
			has_spoiler = true
	_check(not has_spoiler, "混音台已去除目标刻度剧透")
	gp.audio_minigame._sliders[0].value = gp.audio_minigame._targets[0]
	gp.audio_minigame._sliders[1].value = gp.audio_minigame._targets[1]
	await _wait_frames(4)
	await _snap("03_audio_sync_wave.png")
	gp.audio_minigame.visible = false

	# --- 4. 逐帧检视无剧透 + 双影虎口旧伤视窗 ---
	gp.computer_ui.open_playback_align()
	await _wait_frames(4)
	var pb_spoiler := false
	for ch in gp.computer_ui.find_children("*", "Label", true, false):
		if "第 41 帧" in ch.text:
			pb_spoiler = true
	_check(not pb_spoiler, "逐帧回放已去除41帧剧透")
	gp.computer_ui._frame_slider.value = 41.0
	await _wait_frames(4)
	_check(GameState.clue_seat10_scar, "逐帧对齐第41帧成功解锁虎口旧伤线索")
	await _snap("04_playback_align.png")
	gp.computer_ui.visible = false

	# --- 5. 屏息潜行窒息暗角 + 精准时机反击 QTE ---
	gp.breath_ui.start_challenge("凌晨 02:00 · 林微床边三次举刀", "屏息测试", 3, 2.4, 1.8)
	gp.breath_ui._oxygen = 32.0
	gp.breath_ui._exposure = 65.0
	gp.breath_ui._in_danger = true
	await _wait_frames(5)
	await _snap("05_breath_vignette.png")
	gp.breath_ui.stop_challenge()

	gp.qte_ui.start_timing_strike("精准反击 · 抹杀镜中原主陆沉残魂！", 3, 1.15, 0.14)
	await _wait_frames(4)
	await _snap("06_timing_strike_qte.png")
	# 模拟 3 次精准命中
	var timing_res := [false]
	gp.qte_ui.finished.connect(func(ok: bool): timing_res[0] = ok, CONNECT_ONE_SHOT)
	for _k in range(3):
		gp.qte_ui._timing_cursor = gp.qte_ui._timing_zone_center
		gp.qte_ui._on_trigger_input()
		await _wait_frames(2)
	_check(bool(timing_res[0]), "精准时机反击 QTE 3连命中通关")

	# --- 6. 死亡拍立得定格卡 + 里程碑密文 + 七日因果节点图直接跳关 ---
	for d_i in range(1, 16):
		GameState.discovered_deaths[str(d_i)] = true
	var logs15 := StoryData.get_contact_00_milestone_logs(15, 7)
	_check(logs15.size() == 3, "00号死法收集里程碑密文解锁 (%d条)" % logs15.size())

	gp.death_screen.show_death(14, true)
	await _wait_frames(4)
	await _snap("07_death_polaroid.png")
	gp.death_screen.visible = false

	# 打开手机 -> 因果节点图 -> 测试直接跳转到 day4_villa
	GameState.phone_unlocked = true
	gp.phone_ui.visible = true
	gp.phone_ui._open_app("loop")
	await _wait_frames(5)
	await _snap("08_phone_flowchart.png")
	gp.phone_ui.stage_jump_requested.emit("day4_villa", 4)
	await _wait_frames(8)
	_check(gp._stage_id == "day4_villa", "因果节点图一键跳关至 day4_villa (got=" + gp._stage_id + ")")

	# 恢复玩家存档
	if _had_meta:
		var wf := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if wf:
			wf.store_string(_meta_backup)
			wf.close()
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

	print("========================================")
	print("FUN OPT QA PASSED: %d | FAILED: %d" % [_passed.size(), _failed.size()])
	print("========================================")
	get_tree().quit(0 if _failed.size() == 0 else 1)
