class_name DayCutscenes
extends RefCounted

# ============================================================================
# 七日完整剧情与游戏内 60fps 实时过场动画编排（严格依据设计文档，全程实时走位与运镜）
# ============================================================================

# 可即时中断的水平补间：按下“跳过”瞬间立即定格到终点，绝不干等动画结束
static func _tween_pos_x(dir: Node, cut: CutscenePlayer, target: Node2D, to_x: float, dur: float) -> void:
	if not is_instance_valid(target):
		return
	if cut.is_skipped or dur <= 0.01:
		target.position.x = to_x
		return
	var from_x: float = target.position.x
	var elapsed: float = 0.0
	while elapsed < dur:
		if not is_instance_valid(target):
			return
		if cut.is_skipped:
			target.position.x = to_x
			return
		await dir.get_tree().process_frame
		elapsed += dir.get_process_delta_time()
		var t: float = clampf(elapsed / dur, 0.0, 1.0)
		var s: float = t * t * (3.0 - 2.0 * t)
		if is_instance_valid(target):
			target.position.x = lerpf(from_x, to_x, s)
	if is_instance_valid(target):
		target.position.x = to_x

static func play_day1_prologue(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var player: PlayerController = dir.player
	var mat := dir.post_fx.material as ShaderMaterial
	var lw: CharacterSprite = dir._npcs["linwei"]

	player.can_move = false
	player.sprite.is_lying_down = true
	player.sprite.facing = 1
	player.position = Vector2(415, dir.room_art.floor_y)
	lw.position = Vector2(650, dir.room_art.floor_y)
	lw.facing = -1
	lw.dark_mode = false

	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.92)
	dir.darkness_overlay.color = Color(0.01, 0.012, 0.02, 0.72)

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 1 · 23:45", "云景公馆 1402 · 别惹她", 1.3)
	if not is_instance_valid(lw): return

	AudioManager.play_sfx("breath")
	await cut.caption("你（失忆苏醒）", "头疼欲裂……满地碎瓷片，脸颊贴着冰冷的地板。", 1.9)
	if not is_instance_valid(lw): return

	if not cut.is_skipped:
		lw.is_walking = true
		var tw_walk := dir.create_tween()
		tw_walk.tween_property(lw, "position:x", 505.0, 0.7)
		await tw_walk.finished
		if not is_instance_valid(lw): return
		lw.is_walking = false
		lw.is_dragging = true
		lw.facing = -1
		AudioManager.play_sfx("footstep")
		lw.say("……又喝成这样。", 1.6)
		await cut.caption("林微", "她扣住你的脚踝，把你拖向主卧——", 1.3)
	if not is_instance_valid(lw): return

	var drag_steps: int = 3
	var start_x: float = 415.0
	var end_x: float = 1235.0
	for i: int in range(1, drag_steps + 1):
		if cut.is_skipped or not is_instance_valid(lw):
			break
		var frac: float = float(i) / float(drag_steps)
		var target_px: float = lerpf(start_x, end_x, frac)
		lw.facing = -1
		lw.is_walking = true
		AudioManager.play_sfx("footstep")
		var tw_d := dir.create_tween().set_parallel(true)
		tw_d.tween_property(player, "position:x", target_px, 0.45).set_trans(Tween.TRANS_SINE)
		tw_d.tween_property(lw, "position:x", target_px + 90.0, 0.45).set_trans(Tween.TRANS_SINE)
		await tw_d.finished
		if not is_instance_valid(lw): return
		lw.is_walking = false
		if i == 2:
			AudioManager.play_sfx("breath")
			await cut.caption("【异样】", "玄关镜、黑屏电视……余光里似乎有道冷笑一闪而过。", 1.5)

	if not is_instance_valid(lw): return
	player.position = Vector2(1385, dir.room_art.bed_y)
	player.sprite.is_lying_down = true
	player.sprite.facing = -1
	lw.position = Vector2(1255, dir.room_art.floor_y)
	lw.is_dragging = false
	lw.is_walking = false
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.25)

	if not cut.is_skipped:
		lw.facing = -1
		lw.is_walking = true
		var tw_door := dir.create_tween()
		tw_door.tween_property(lw, "position:x", 1165.0, 0.55)
		await tw_door.finished
		if not is_instance_valid(lw): return
		lw.is_walking = false
	else:
		lw.position.x = 1165.0
		lw.is_walking = false
	AudioManager.play_sfx("interact")
	dir.room_art.extra_state["bedroom_light_off"] = true
	dir.darkness_overlay.color = Color(0.02, 0.04, 0.09, 0.34)
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.04)

	lw.facing = 1
	if not cut.is_skipped:
		lw.say("……", 1.8)
	await cut.caption("【关键抉择】", "灯灭了。她手搭门把回眸看了你一眼——要开口吗？", 1.8)

	await cut.end_cutscene(mat)
	player.position = Vector2(1385, dir.room_art.bed_y)
	player.sprite.is_lying_down = true
	player.sprite.facing = -1
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.0)
	player.can_move = false

static func play_day1_door_crack_0414(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false

	var anan: CharacterSprite = dir._spawn_npc("anan", "陆安安", 470, 1, false)
	var lw: CharacterSprite = dir._npcs["linwei"]
	lw.visible = true
	lw.position = Vector2(560, dir.room_art.floor_y)
	lw.facing = -1

	await cut.begin_cutscene(mat)
	await _tween_pos_x(dir, cut, dir.camera, 640.0, 1.0)
	if not is_instance_valid(lw): return

	# 安安小步跑到沙发边拉妈妈衣角
	anan.is_walking = true
	await _tween_pos_x(dir, cut, anan, 518.0, 0.7)
	if not is_instance_valid(anan): return
	anan.is_walking = false
	if not cut.is_skipped: anan.say("妈妈，你怎么在哭呀？", 3.0)
	await cut.caption("陆安安（5岁）", "“妈妈，爸爸又把盘子打碎了吗？你为什么在客厅哭呀……”", 3.2)
	if not is_instance_valid(lw): return

	lw.is_crouching = true
	if not cut.is_skipped: lw.say("妈妈没事，安安回屋睡觉好不好？", 3.0)
	await cut.caption("林微", "“妈妈没事，眼睛进了沙子。乖，快回房间睡觉。”", 3.0)
	if not is_instance_valid(lw): return
	lw.is_crouching = false
	anan.facing = -1
	anan.is_walking = true
	await _tween_pos_x(dir, cut, anan, 340.0, 0.9)
	if is_instance_valid(anan):
		anan.visible = false

	for d: String in ["0", "4", "1", "4"]:
		if cut.is_skipped or not is_instance_valid(lw):
			break
		AudioManager.play_sfx("phone")
		lw.say("密码屏幕微光：[ %s ]" % d, 0.9, Color(0.98, 0.86, 0.45))
		await cut.wait_beat(0.75)

	await cut.caption("【门缝线索】", "客厅沙发上，手机屏幕微光按顺序亮起四位数字：0 - 4 - 1 - 4。记住这组密码！", 3.6, Color(0.98, 0.86, 0.48))

	await _tween_pos_x(dir, cut, dir.camera, clampf(dir.player.position.x, 640.0, dir._room_width - 640.0), 0.8)
	await cut.end_cutscene(mat)
	dir.player.can_move = true

static func play_day1_0200_approach(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	var lw: CharacterSprite = dir._npcs["linwei"]

	dir.player.can_move = false
	dir.player.sprite.is_lying_down = true
	dir.player.sprite.facing = 1
	dir.player.position = Vector2(1395, dir.room_art.bed_y)
	lw.visible = true
	lw.position = Vector2(1080, dir.room_art.floor_y)
	lw.facing = 1
	lw.dark_mode = true
	lw.knife_raise = 0.0

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 1 · 02:00", "光脚逼近床边……", 1.2)
	if not is_instance_valid(lw): return

	lw.is_walking = true
	for _s: int in range(2):
		if cut.is_skipped or not is_instance_valid(lw):
			break
		AudioManager.play_sfx("footstep")
		await cut.wait_beat(0.28)
	if not is_instance_valid(lw): return
	await _tween_pos_x(dir, cut, lw, 1245.0, 0.85)
	if not is_instance_valid(lw): return
	lw.is_walking = false
	lw.is_crouching = true
	AudioManager.play_sfx("knife")
	WxMiniGameBridge.vibrate_short("heavy")
	var tw_k := dir.create_tween()
	tw_k.tween_property(lw, "knife_raise", 0.38, 0.38).set_trans(Tween.TRANS_SINE)
	SceneManager.flash_screen(Color(0.82, 0.14, 0.18, 0.28), 0.24)
	await cut.caption("【凌晨两点】", "冷月映出她手里的尖刀——即将三次举刀，屏住呼吸别出声！", 2.1, Color(0.98, 0.88, 0.72))
	await cut.end_cutscene(mat)

# ---- DAY 2 清晨实景过场：先在云景公馆 1402 演出清晨送餐与安安，再切回电梯 ----
static func play_day2_morning_home(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false

	# 临时切换为清晨暖光公寓实景演出
	dir.room_art.configure("apartment_1402", 1600.0, false)
	dir.darkness_overlay.color = Color(1.0, 0.92, 0.76, 0.08)
	dir.player.position = Vector2(680, dir.room_art.floor_y)
	dir.player.sprite.facing = -1
	dir.camera.position.x = 640.0
	var anan: CharacterSprite = dir._spawn_npc("anan", "陆安安", 540, 1, false)
	var lw: CharacterSprite = dir._spawn_npc("linwei", "林微", 940, -1, false)

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 2 · 07:40", "清晨餐桌与紧闭的画室", 1.2)
	if not is_instance_valid(lw): return

	# 林微端着早餐从厨房走到二楼画室门口放饭
	lw.is_walking = true
	await _tween_pos_x(dir, cut, lw, 365.0, 1.0)
	if not is_instance_valid(lw): return
	lw.is_walking = false
	lw.is_crouching = true
	AudioManager.play_sfx("interact")
	await cut.caption("【清晨 · 1402】", "昨晚举刀的妻子平静递来温水，又把一份早餐放进二楼画室门外。", 2.0)
	if not is_instance_valid(lw): return

	lw.is_crouching = false
	lw.facing = 1
	lw.is_walking = true
	await _tween_pos_x(dir, cut, lw, 590.0, 0.65)
	if not is_instance_valid(lw): return
	lw.is_walking = false
	anan.say("……爸爸早。", 1.6)
	lw.say("今晚回家吃饭吗？", 1.8)
	await cut.caption("【清晨 · 1402】", "安安怯生生不敢动筷。林微轻声问：“今晚回家吃饭吗？”", 2.0)

	# 切回电梯关卡实景
	if is_instance_valid(anan): anan.queue_free()
	if is_instance_valid(lw): lw.queue_free()
	dir._npcs.erase("anan")
	dir._npcs.erase("linwei")
	dir.room_art.configure("elevator", 1280.0, false)
	dir.darkness_overlay.color = Color(0.01, 0.015, 0.025, 0.0)
	dir.player.position = Vector2(640, dir.room_art.floor_y)
	dir.player.sprite.facing = 1
	await cut.end_cutscene(mat)
	dir.player.can_move = true

# ---- DAY 3 染血眼镜电梯死法 22 实时惊悚演出 ----
static func play_day3_bloody_glasses_death22(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false
	dir._clear_world()
	dir._room_width = 1280.0
	dir.room_art.configure("elevator", 1280.0, false)
	dir.player.position = Vector2(640, dir.room_art.floor_y)
	dir.player.sprite.facing = -1

	await cut.begin_cutscene(mat)
	await cut.caption("【天桥口惨剧】", "你晚了一步。失控货车吞没了苏棠……", 2.0, Color(0.98, 0.55, 0.55))
	AudioManager.play_sfx("phone")
	await cut.caption("手机短信 · 糖霜", "“学长，帮我按一下电梯。”", 1.8, Color(0.98, 0.32, 0.32))

	for fl: String in ["14", "14", "14"]:
		if cut.is_skipped:
			break
		dir.room_art.extra_state["floor_display"] = fl
		dir._blood_pulse = 0.55
		dir._glitch_amount = 0.45
		AudioManager.play_sfx("door_bang")
		WxMiniGameBridge.vibrate_short("medium")
		SceneManager.flash_screen(Color(0.85, 0.12, 0.16, 0.25), 0.18)
		await cut.wait_beat(0.42)

	var st: CharacterSprite = dir._spawn_npc("sutang", "苏棠", 470, 1, true)
	st.is_walking = true
	await _tween_pos_x(dir, cut, st, 575.0, 0.55)
	if is_instance_valid(st):
		st.is_walking = false
		if not cut.is_skipped: st.say("学长，你昨天为什么不拉我一把呢？", 1.8, Color(0.98, 0.25, 0.28))
	await cut.caption("【电梯轿厢】", "三次跳回 14 楼。倒影里多出了戴着染血碎镜片的她——", 2.1, Color(0.98, 0.28, 0.28))
	await cut.end_cutscene(mat)
	GameState.trigger_death(22)

# ---- DAY 4 深夜雨街交接、关东煮摊与急诊室实景演出 ----
static func play_day4_oden_and_er(dir: Node, stayed_er: bool) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false

	dir.room_art.configure("street_zebra", 1600.0, true)
	dir.darkness_overlay.color = Color(0.02, 0.04, 0.08, 0.25)
	dir.player.position = Vector2(560, dir.room_art.floor_y)
	dir.player.sprite.facing = 1
	dir.camera.position.x = 680.0

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 4 · 02:30", "雨夜交接与急诊室", 1.2)

	if GameState.qinghuan_found_usb:
		var qh: CharacterSprite = dir._spawn_npc("qinghuan", "许清欢", 820, -1, false)
		qh.is_walking = true
		await _tween_pos_x(dir, cut, qh, 650.0, 0.6)
		if is_instance_valid(qh):
			qh.is_walking = false
			if not cut.is_skipped: qh.say("谢谢你……陆沉。", 1.6)
		await cut.caption("许清欢", "她在霓虹网吧门口攥紧翻案 U 盘：“谢谢你……陆沉。”", 2.0)
		if is_instance_valid(qh): qh.queue_free()

	var lw: CharacterSprite = dir._spawn_npc("linwei", "林微", 320, 1, false)
	lw.is_walking = true
	dir.player.sprite.facing = -1
	await _tween_pos_x(dir, cut, lw, 475.0, 0.7)
	if is_instance_valid(lw):
		lw.is_walking = false
		if not cut.is_skipped: lw.say("外头冷，披上衣服吧。", 1.6)
	await cut.caption("林微 · 关东煮摊", "撑伞跟来的她为你披上外套，积压的寒冰消融了大半。", 2.0)
	if is_instance_valid(lw): lw.queue_free()

	if stayed_er:
		var xm: CharacterSprite = dir._spawn_npc("xiaoman", "夏小满", 760, -1, false)
		xm.is_crouching = true
		dir.player.sprite.facing = 1
		dir.player.sprite.is_walking = true
		await _tween_pos_x(dir, cut, dir.player, 680.0, 0.55)
		dir.player.sprite.is_walking = false
		if is_instance_valid(xm) and not cut.is_skipped:
			xm.say("原来……你快没时间了。", 1.8, Color(0.95, 0.84, 0.58))
		var cat_note: String = " 她把救猫照夹回诊断书：“下次别让它一个人等。”" if GameState.xiaoman_saved_cat_cleaned else ""
		await cut.caption("夏小满 · 急诊区", "她从你外套里翻出了病变诊断书——成了唯一提前知道你命不久矣的人。" + cat_note, 2.5, Color(0.95, 0.84, 0.58))
		if is_instance_valid(xm): xm.queue_free()

	await cut.end_cutscene(mat)
	dir.player.can_move = true

# ---- DAY 5 红玫瑰公馆运镜与纪绯电锯逼近过场 ----
static func play_day5_manor_intro(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false
	var jf: CharacterSprite = dir._npcs.get("jifei")

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 5 · 15:00", "电锯模特 · 红玫瑰废弃公馆", 1.2)

	await _tween_pos_x(dir, cut, dir.camera, 760.0, 0.75)
	if not cut.is_skipped:
		AudioManager.play_sfx("chainsaw")
		WxMiniGameBridge.vibrate_short("heavy")
	if is_instance_valid(jf):
		jf.dark_mode = true
		jf.is_walking = true
		await _tween_pos_x(dir, cut, jf, 620.0, 0.65)
		if is_instance_valid(jf):
			jf.is_walking = false
			if not cut.is_skipped: jf.say("欢迎来到红玫瑰公馆，陆组长。", 1.8, Color(0.98, 0.44, 0.46))
	await cut.caption("纪绯（绯红）", "提着真电锯的顶级模特，把全组带进了五年前查封的血色十人餐桌。", 2.1)
	if not cut.is_skipped:
		SceneManager.flash_screen(Color(0.86, 0.14, 0.18, 0.25), 0.20)
		AudioManager.play_sfx("chainsaw")
	await cut.caption("【血色十人餐桌】", "黑布蒙眼、锁链缚身——电锯轰鸣启动！稳住心神！", 2.0, Color(0.95, 0.90, 0.80))

	await _tween_pos_x(dir, cut, dir.camera, 640.0, 0.5)
	await cut.end_cutscene(mat)
	dir.player.can_move = true

# ---- DAY 7 陈凯来电与纸箱异化前兆实景过场 ----
static func play_day7_chenkai_and_chairs(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false
	var zx: CharacterSprite = dir._npcs.get("zhixia")
	var lw: CharacterSprite = dir._npcs.get("linwei")

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 7 · 22:30", "卖房替灾 · 老旧出租屋", 1.2)

	if not cut.is_skipped:
		AudioManager.play_sfx("phone")
		WxMiniGameBridge.vibrate_short("medium")
		SceneManager.flash_screen(Color(0.85, 0.16, 0.20, 0.22), 0.22)
	await cut.caption("陈凯（哭笑来电）", "“陆沉！！1402 里有个红衣女人站在镜子里笑……救命啊！！”", 2.2, Color(0.95, 0.90, 0.80))

	if is_instance_valid(lw):
		lw.is_walking = true
		await _tween_pos_x(dir, cut, lw, 820.0, 0.6)
		if is_instance_valid(lw):
			lw.is_walking = false
	if is_instance_valid(zx):
		zx.facing = -1
		zx.say("旧房里……是不是我妈妈？", 1.8)
	dir.room_art.trigger_lightning()
	dir.room_art.extra_state["chairs_morphed"] = true
	await cut.caption("【异变前兆】", "雷光一闪，墙角纸箱拉长成十人餐椅的轮廓。陆知夏沉默地盯着你。", 2.0)
	dir.room_art.extra_state["chairs_morphed"] = false
	await cut.end_cutscene(mat)
	dir.player.can_move = true

# ---- DAY 7 血色十人餐桌终局 · 众女主实时登场破链运镜过场 ----
static func play_day7_abyss_awakening(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 7 · 00:00", "终局 · 血色十人餐桌", 1.4)
	await cut.caption("【血肉深渊】", "纸箱化作空椅，银镜背面七道刻痕熄至最后一道！", 2.0, Color(0.98, 0.55, 0.55))

	var chains_broken: int = 0
	dir.room_art.extra_state["broken_chains"] = 0

	if GameState.is_shenman_forgiven():
		var sm: CharacterSprite = dir._spawn_npc("shenman", "沈曼", 300, 1, false)
		sm.is_walking = true
		await _tween_pos_x(dir, cut, sm, 360.0, 0.45)
		if is_instance_valid(sm): sm.is_walking = false
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		if not cut.is_skipped:
			AudioManager.play_sfx("glass")
			WxMiniGameBridge.vibrate_short("light")
			SceneManager.flash_screen(Color(0.92, 0.78, 0.98, 0.25), 0.20)
		var tail: String = "只是我输给了你的妻子。" if GameState.is_linwei_forgiven() else ""
		await cut.caption("沈曼（破链）", "“陆沉怎么可能准点下班？我早就知道你不是他！”" + tail, 2.1, Color(0.92, 0.78, 0.96))

	if GameState.is_xiaoman_forgiven():
		var xm: CharacterSprite = dir._spawn_npc("xiaoman", "夏小满", 385, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		if not cut.is_skipped:
			AudioManager.play_sfx("glass")
			xm.say("别让他一个人！", 1.6)
		await cut.caption("夏小满（觉醒）", "她放下杀心，替你挡开一条深渊锁链。", 1.6)

	if GameState.is_sutang_forgiven():
		var st: CharacterSprite = dir._spawn_npc("sutang", "苏棠", 420, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		if not cut.is_skipped:
			AudioManager.play_sfx("glass")
			st.say("这一页的结局，换我来画。", 1.6)
		await cut.caption("苏棠（觉醒）", "“这一页的结局，换我来替学长画。”", 1.6)

	if GameState.is_jifei_forgiven():
		var jf: CharacterSprite = dir._spawn_npc("jifei", "纪绯", 510, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		if not cut.is_skipped:
			AudioManager.play_sfx("glass")
			jf.say("相见时一无所有，分开时亦当如此。", 1.6)
		await cut.caption("纪绯（觉醒）", "她关掉轰鸣的电锯：“相见时一无所有，分开时亦当如此。”", 1.6)

	if GameState.is_qinghuan_forgiven():
		var qh: CharacterSprite = dir._spawn_npc("qinghuan", "许清欢", 555, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		if not cut.is_skipped:
			AudioManager.play_sfx("glass")
			qh.say("快去击碎真相之镜！", 1.6)
		await cut.caption("许清欢（觉醒）", "她拉开锁死的铁门，清出通向真相之镜的道路。", 1.6)

	if GameState.is_guqinglan_resolved():
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		if not cut.is_skipped: AudioManager.play_sfx("thunder")
		await cut.caption("顾青岚（破念）", "红衣怨影调转枪口，扑向白瑾与裂面女鬼！", 1.8, Color(0.95, 0.90, 0.80))

	var lw: CharacterSprite = dir._npcs.get("linwei")
	if is_instance_valid(lw):
		lw.is_chained = true
		if GameState.is_linwei_forgiven():
			chains_broken += 3
			dir.room_art.extra_state["broken_chains"] = chains_broken
			if not cut.is_skipped:
				AudioManager.play_sfx("glass")
				WxMiniGameBridge.vibrate_short("heavy")
				SceneManager.flash_screen(Color(1.0, 0.88, 0.55, 0.45), 0.35)
				lw.say("他不是陆沉！！", 3.2, Color(1.0, 0.90, 0.55))
			await cut.caption("林微（声嘶力竭）", "浑身缠满锁链的她含泪嘶吼——\n“他不是陆沉！！”", 2.6, Color(1.0, 0.90, 0.55))
		else:
			await cut.caption("【血色餐桌】", "锁链收紧——快击溃镜中陆沉，粉碎真相之镜！", 2.0)

	await _tween_pos_x(dir, cut, dir.camera, 920.0, 0.55)
	await cut.wait_beat(0.35)
	await _tween_pos_x(dir, cut, dir.camera, 640.0, 0.45)

	await cut.end_cutscene(mat)
	dir.player.can_move = true
