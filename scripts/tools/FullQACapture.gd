extends Node

const OUT_DIR := "res://screenshots/qa/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	call_deferred("_run_qa")

func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + filename)
		img.save_jpg(abs_path, 0.86)
		print("QA_SHOT: ", filename)

func _run_qa() -> void:
	var report: Array[String] = []
	report.append("=== FULL QA TEST START ===")

	# 1. Title Screen
	var title_scene: Node = (load("res://scenes/TitleScreen.tscn") as PackedScene).instantiate()
	add_child(title_scene)
	await _wait_frames(8)
	await _save_shot("qa_01_title.jpg")
	title_scene.queue_free()
	await _wait_frames(3)
	report.append("[OK] TitleScreen rendered")

	# 2. Load GamePlay
	GameState.reset_run(1)
	var gp: Node = (load("res://scenes/GamePlay.tscn") as PackedScene).instantiate()
	add_child(gp)
	await _wait_frames(6)

	# Skip opening cutscene cleanly
	gp.cutscene_ui.is_skipped = true
	await _wait_frames(4)
	gp.cutscene_ui.visible = false
	var mat := gp.post_fx.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.0)
		mat.set_shader_parameter("letterbox", 0.0)

	# 3. Phone UI: Lock Screen -> Desktop -> WeChat List -> WeChat Chat -> Album
	GameState.phone_unlocked = false
	gp.phone_ui.toggle_phone()
	await _wait_frames(12)
	await _save_shot("qa_02_phone_lock.jpg")
	report.append("[OK] Phone Lock Screen rendered")

	# Unlock via PIN 0414
	for ch: String in ["0", "4", "1", "4"]:
		gp.phone_ui._on_pin_key(ch)
	await _wait_frames(8)
	if not GameState.phone_unlocked:
		report.append("[FAIL] Phone failed to unlock with 0414!")
	else:
		report.append("[OK] Phone unlocked with PIN 0414 -> Desktop")
	await _save_shot("qa_03_phone_desktop.jpg")

	# Open WeChat List
	gp.phone_ui._open_app("wechat")
	await _wait_frames(8)
	await _save_shot("qa_04_phone_wechat_list.jpg")
	report.append("[OK] Phone WeChat List rendered")

	# Open WeChat Chat Detail (林微)
	var family_chats: Array = StoryData.PHONE_CHATS["family"]
	if not family_chats.is_empty():
		var item: Dictionary = family_chats[0].duplicate(true)
		item["tag"] = "日常号"
		item["tag_col"] = Color(0.36, 0.80, 0.56)
		gp.phone_ui._selected_chat = item
		gp.phone_ui._render_active_app()
		await _wait_frames(8)
		await _save_shot("qa_05_phone_wechat_chat.jpg")
		report.append("[OK] Phone WeChat Chat Detail rendered")

	# Open Album (original + zoomed)
	gp.phone_ui._open_app("album")
	await _wait_frames(8)
	await _save_shot("qa_06_phone_album.jpg")
	gp.phone_ui.visible = false
	report.append("[OK] Phone Album rendered")

	# 4. Day 1 02:00 Knife Raise + BreathStealthUI
	gp.darkness_overlay.color = Color(0.015, 0.03, 0.06, 0.50)
	gp.player.position = Vector2(1320, 505)
	gp.player.sprite.is_lying_down = true
	gp._npcs["linwei"].is_crouching = true
	gp._npcs["linwei"].dark_mode = true
	gp._npcs["linwei"].knife_raise = 0.98
	gp._npcs["linwei"].position = Vector2(1220, 545)
	gp._npcs["linwei"].facing = 1
	gp._npcs["linwei"].clear_speech()
	gp.camera.position = Vector2(960, 360)
	gp.breath_ui.start_challenge("凌晨 02:00 · 林微床边三次举刀", "举刀瞬间屏息，落刀间隙换气", 3, 5.0, 2.0)
	gp.breath_ui._in_danger = true
	gp.breath_ui._wave_idx = 2
	gp.breath_ui._oxygen = 66.0
	gp.breath_ui._exposure = 24.0
	await _wait_frames(8)
	await _save_shot("qa_07_day1_knife_breath.jpg")
	gp.breath_ui.stop_challenge()
	gp.player.sprite.is_lying_down = false
	report.append("[OK] BreathStealthUI + Knife Raise rendered")

	# 5. Smoke test ALL 22 stages across Day 1 - Day 7
	var all_stages: Array[String] = [
		"day1_bedroom",
		"day2_elevator", "day2_street", "day2_office", "day2_hotel_alley", "day2_night_choice", "day2_midnight_alley",
		"day3_office", "day3_storage", "day3_overpass", "day3_home_standoff",
		"day4_office", "day4_villa", "day4_rainy_school",
		"day5_manor", "day5_midnight_mirrors",
		"day6_office", "day6_eden_vip", "day6_studio",
		"day7_hotel", "day7_rental", "day7_abyss_boss"
	]
	for st: String in all_stages:
		gp.cutscene_ui.is_skipped = true
		gp._load_stage(st)
		await _wait_frames(4)
		gp.cutscene_ui.visible = false
		if mat:
			mat.set_shader_parameter("letterbox", 0.0)
			mat.set_shader_parameter("drunk_wobble", 0.0)
		var bg_ok: bool = (GameAssets.get_bg(gp.room_art.room_id) != null)
		var npc_count: int = gp._npcs.size()
		var inter_count: int = gp._interactables.size()
		report.append("[STAGE] %s | bg=%s | npcs=%d | interactables=%d" % [st, ("OK" if bg_ok else "FALLBACK"), npc_count, inter_count])

		if st == "day3_storage":
			gp.player.position = Vector2(460, 545)
			gp.player.set_flashlight(true)
			gp.camera.position = Vector2(680, 360)
			await _wait_frames(6)
			await _save_shot("qa_08_day3_storage_flashlight.jpg")
		elif st == "day4_office":
			gp.computer_ui.open_blueprint_hack()
			await _wait_frames(6)
			await _save_shot("qa_09_computer_hack.jpg")
			gp.computer_ui.visible = false
		elif st == "day5_manor":
			if gp._npcs.has("jifei"):
				gp._npcs["jifei"].dark_mode = true
			gp.player.position = Vector2(620, 545)
			gp.camera.position = Vector2(720, 360)
			gp.qte_ui.start_mash("挣脱红玫瑰餐桌束缚！", 8.0, 12.0, 10.0)
			gp.qte_ui._progress = 52.0
			await _wait_frames(8)
			await _save_shot("qa_10_day5_chainsaw_qte.jpg")
			gp.qte_ui.stop_qte()
		elif st == "day6_studio":
			gp.audio_minigame.open_minigame()
			await _wait_frames(6)
			await _save_shot("qa_11_audio_sync.jpg")
			gp.audio_minigame.visible = false
		elif st == "day7_abyss_boss":
			if gp._npcs.has("linwei"):
				gp._npcs["linwei"].is_chained = true
				gp._npcs["linwei"].say("他不是陆沉！！", 6.0, Color(1.0, 0.90, 0.55))
			gp.room_art.extra_state["broken_chains"] = 4
			gp.room_art.extra_state["truth_mirror_hp"] = 2
			gp.player.position = Vector2(760, 545)
			gp.camera.position = Vector2(880, 360)
			await _wait_frames(8)
			await _save_shot("qa_12_day7_abyss_boss.jpg")

	# 6. DeathScreen & EndingScreen
	gp.death_screen.show_death(1)
	await _wait_frames(8)
	await _save_shot("qa_13_death_screen.jpg")
	gp.death_screen.visible = false

	gp.ending_screen.show_ending("true_end")
	await _wait_frames(8)
	await _save_shot("qa_14_ending_screen.jpg")
	gp.ending_screen.visible = false

	report.append("=== FULL QA TEST COMPLETE ===")
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT_DIR + "qa_report.txt"), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(report))
		f.close()
	print("QA_DONE")
	get_tree().quit()
