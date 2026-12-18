extends Node

const OUT_DIR := "res://screenshots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	call_deferred("_run_captures")

func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + filename)
		img.save_png(abs_path)
		print("SAVED: ", abs_path)

func _run_captures() -> void:
	# 1. 标题界面
	var title_scene: Node = (load("res://scenes/TitleScreen.tscn") as PackedScene).instantiate()
	add_child(title_scene)
	await _wait_frames(8)
	await _save_shot("01_title_screen.png")
	title_scene.queue_free()
	await _wait_frames(4)

	# 加载主游玩场景进行关键场景实机截图
	GameState.reset_run(1)
	var gp: Node = (load("res://scenes/GamePlay.tscn") as PackedScene).instantiate()
	add_child(gp)
	await _wait_frames(6)

	# 2. Day 1 序幕：宿醉被拖行过场动画定格
	gp.cutscene_ui.is_skipped = true
	await _wait_frames(4)
	gp.cutscene_ui.is_skipped = false
	gp.player.can_move = false
	gp.player.sprite.is_lying_down = true
	gp.player.sprite.facing = 1
	gp.player.position = Vector2(560, 545)
	gp._npcs["linwei"].position = Vector2(630, 545)
	gp._npcs["linwei"].facing = 1
	gp._npcs["linwei"].is_dragging = true
	gp._npcs["linwei"].say("……又喝成这样。", 5.0)
	gp.darkness_overlay.color = Color(0.01, 0.015, 0.025, 0.48)
	var mat := gp.post_fx.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.55)
		mat.set_shader_parameter("letterbox", 0.10)
	gp.cutscene_ui.visible = true
	gp.cutscene_ui._caption_box.visible = true
	gp.cutscene_ui._lbl_speaker.text = "【过场 · DAY 1 23:45】"
	gp.cutscene_ui._lbl_text.text = "穿着围裙的妻子俯身抓住你的双臂，沿冰冷地板与碎瓷片将宿醉的你一路拖进主卧……"
	gp.camera.position = Vector2(640, 360)
	await _wait_frames(8)
	await _save_shot("02_day1_drag_prologue.png")

	# 3. Day 1 凌晨 02:00 床边举刀 + 《返校》式屏息潜行
	gp.cutscene_ui.visible = false
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.0)
		mat.set_shader_parameter("letterbox", 0.0)
	gp.darkness_overlay.color = Color(0.015, 0.03, 0.06, 0.52)
	gp.player.position = Vector2(1320, 505)
	gp.player.sprite.is_lying_down = true
	gp._npcs["linwei"].is_dragging = false
	gp._npcs["linwei"].is_crouching = true
	gp._npcs["linwei"].dark_mode = true
	gp._npcs["linwei"].knife_raise = 0.95
	gp._npcs["linwei"].position = Vector2(1225, 545)
	gp._npcs["linwei"].facing = 1
	gp._npcs["linwei"].clear_speech()
	gp.camera.position = Vector2(960, 360)
	gp.breath_ui.start_challenge("凌晨 02:00 · 林微床边三次举刀", "举刀瞬间按住 [Space] 屏息，落刀间隙换气", 3, 5.0, 2.0)
	gp.breath_ui._in_danger = true
	gp.breath_ui._wave_idx = 2
	gp.breath_ui._oxygen = 64.0
	gp.breath_ui._exposure = 28.0
	await _wait_frames(8)
	await _save_shot("03_day1_0200_knife.png")
	gp.breath_ui.stop_challenge()
	gp.player.sprite.is_lying_down = false

	# 4. Day 3 闹鬼杂物室 · 手电筒照亮倾斜重货架机关与古镜
	GameState.reset_run(3)
	gp._load_stage("day3_storage")
	gp.player.position = Vector2(460, 545)
	gp.player.sprite.facing = 1
	gp.player.set_flashlight(true)
	gp.camera.position = Vector2(680, 360)
	await _wait_frames(8)
	await _save_shot("04_day3_storage_flashlight.png")

	# 5. Day 5 红玫瑰废弃公馆 · 血色十人餐桌与电锯绯红
	GameState.reset_run(5)
	gp._load_stage("day5_manor")
	await _wait_frames(3)
	gp.cutscene_ui.is_skipped = true
	await _wait_frames(5)
	gp.cutscene_ui.visible = false
	if mat:
		mat.set_shader_parameter("letterbox", 0.0)
	gp.player.position = Vector2(580, 545)
	gp.camera.position = Vector2(680, 360)
	await _wait_frames(8)
	await _save_shot("05_day5_red_rose_table.png")

	# 6. Day 7 凌晨 00:00 异化伊甸公馆 · 血色十人餐桌终局
	GameState.reset_run(7)
	GameState.paid_720k_debt = true
	GameState.confessed_past_to_zhixia = true
	gp._load_stage("day7_abyss_boss")
	await _wait_frames(3)
	gp.cutscene_ui.is_skipped = true
	await _wait_frames(5)
	gp.cutscene_ui.visible = false
	if mat:
		mat.set_shader_parameter("letterbox", 0.0)
	gp._npcs["linwei"].is_chained = true
	gp._npcs["linwei"].say("他不是陆沉！！", 6.0, Color(1.0, 0.90, 0.55))
	gp.player.position = Vector2(720, 545)
	gp.camera.position = Vector2(880, 360)
	await _wait_frames(8)
	await _save_shot("06_day7_eden_abyss.png")

	get_tree().quit()
