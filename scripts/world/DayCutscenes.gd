class_name DayCutscenes
extends RefCounted

# ============================================================================
# 七日完整剧情与游戏内 60fps 实时过场动画编排（严格依据设计文档，全程实时走位与运镜）
# ============================================================================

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
	await cut.show_title_card("DAY 1 · 23:45", "序幕：醉酒与刀锋 —— 云景公馆 1402", 2.4)
	if not is_instance_valid(lw): return

	AudioManager.play_sfx("breath")
	await cut.caption("你（失忆苏醒）", "头疼欲裂……冰冷的地板贴着脸颊。眼前满地碎瓷片，反光的菜汤倒映着翻倒的餐椅。", 3.6)
	if not is_instance_valid(lw): return

	if not cut.is_skipped:
		lw.is_walking = true
		var tw_walk := dir.create_tween()
		tw_walk.tween_property(lw, "position:x", 475.0, 1.3)
		await tw_walk.finished
		if not is_instance_valid(lw): return
		lw.is_walking = false
		lw.is_dragging = true
		lw.facing = 1
		AudioManager.play_sfx("footstep")
		lw.say("……又喝成这样。", 2.5)
		await cut.caption("林微", "穿着围裙的女人俯身发力，抓住你的双臂——", 2.2)
	if not is_instance_valid(lw): return

	var drag_steps: int = 5
	var start_x: float = 415.0
	var end_x: float = 1235.0
	for i: int in range(1, drag_steps + 1):
		if cut.is_skipped or not is_instance_valid(lw):
			break
		var frac: float = float(i) / float(drag_steps)
		var target_px: float = lerpf(start_x, end_x, frac)
		lw.is_walking = true
		AudioManager.play_sfx("footstep")
		var tw_d := dir.create_tween().set_parallel(true)
		tw_d.tween_property(player, "position:x", target_px, 0.72).set_trans(Tween.TRANS_SINE)
		tw_d.tween_property(lw, "position:x", target_px + 65.0, 0.72).set_trans(Tween.TRANS_SINE)
		await tw_d.finished
		if not is_instance_valid(lw): return
		lw.is_walking = false
		if i == 2:
			AudioManager.play_sfx("breath")
			await cut.caption("【过场】", "衣背擦过冰冷地板与碎瓷边缘，你的视线在昏暗客厅里剧烈摇晃。玄关镜、茶几、黑屏电视在余光中一闪而过。", 3.0)
		elif i == 4:
			await cut.caption("【过场】", "她喘着粗气，一步步把你拖进走廊尽头的主卧。", 2.2)

	if not is_instance_valid(lw): return
	player.position = Vector2(1395, dir.room_art.bed_y)
	player.sprite.is_lying_down = true
	player.sprite.facing = 1
	lw.position = Vector2(1255, dir.room_art.floor_y)
	lw.is_dragging = false
	lw.is_walking = false
	if mat:
		mat.set_shader_parameter("drunk_wobble", 0.30)

	AudioManager.play_sfx("breath")
	await cut.caption("【过场】", "她费力将你抬上大床，扯过棉被盖好。宿醉的眩晕稍稍褪去，但浑身仍使不上力气。", 2.8)
	if not is_instance_valid(lw): return

	if not cut.is_skipped:
		lw.facing = -1
		lw.is_walking = true
		var tw_door := dir.create_tween()
		tw_door.tween_property(lw, "position:x", 1165.0, 1.0)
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
		mat.set_shader_parameter("drunk_wobble", 0.05)

	lw.facing = 1
	if not cut.is_skipped:
		lw.say("……", 3.0)
	await cut.caption("【过场】", "啪嗒——卧室灯熄灭了。窗外冷蓝月光漫进来，她手搭门把停住，回头静静看了躺在床上的你一眼。", 3.5)

	await cut.end_cutscene(mat)
	player.position = Vector2(1395, dir.room_art.bed_y)
	player.sprite.is_lying_down = true
	player.sprite.facing = 1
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
	var tw_cam := dir.create_tween()
	tw_cam.tween_property(dir.camera, "position:x", 640.0, 1.0).set_trans(Tween.TRANS_SINE)
	await tw_cam.finished
	if not is_instance_valid(lw): return

	# 安安小步跑到沙发边拉妈妈衣角
	anan.is_walking = true
	var tw_a := dir.create_tween()
	tw_a.tween_property(anan, "position:x", 518.0, 0.7)
	await tw_a.finished
	if not is_instance_valid(anan): return
	anan.is_walking = false
	anan.say("妈妈，你怎么在哭呀？", 3.0)
	await cut.caption("陆安安（5岁）", "“妈妈，爸爸又把盘子打碎了吗？你为什么在客厅哭呀……”", 3.2)
	if not is_instance_valid(lw): return

	lw.is_crouching = true
	lw.say("妈妈没事，安安回屋睡觉好不好？", 3.0)
	await cut.caption("林微", "“妈妈没事，眼睛进了沙子。乖，快回房间睡觉。”", 3.0)
	if not is_instance_valid(lw): return
	lw.is_crouching = false
	anan.facing = -1
	anan.is_walking = true
	var tw_a2 := dir.create_tween()
	tw_a2.tween_property(anan, "position:x", 340.0, 0.9)
	await tw_a2.finished
	if is_instance_valid(anan):
		anan.visible = false

	for d: String in ["0", "4", "1", "4"]:
		if cut.is_skipped or not is_instance_valid(lw):
			break
		AudioManager.play_sfx("phone")
		lw.say("密码屏幕微光：[ %s ]" % d, 0.9, Color(0.98, 0.86, 0.45))
		await cut.wait_beat(0.75)

	await cut.caption("【门缝线索】", "客厅沙发上，手机屏幕微光按顺序亮起四位数字：0 - 4 - 1 - 4。记住这组密码！", 3.6, Color(0.98, 0.86, 0.48))

	var tw_back := dir.create_tween()
	tw_back.tween_property(dir.camera, "position:x", clampf(dir.player.position.x, 640.0, dir._room_width - 640.0), 0.8).set_trans(Tween.TRANS_SINE)
	await tw_back.finished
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
	await cut.show_title_card("DAY 1 · 02:00", "光脚踩过木地板的声音，由远及近……", 2.0)
	if not is_instance_valid(lw): return

	lw.is_walking = true
	for _s: int in range(3):
		if cut.is_skipped or not is_instance_valid(lw):
			break
		AudioManager.play_sfx("footstep")
		await cut.wait_beat(0.42)
	if not is_instance_valid(lw): return
	var tw := dir.create_tween()
	tw.tween_property(lw, "position:x", 1245.0, 1.4).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_instance_valid(lw): return
	lw.is_walking = false
	lw.is_crouching = true
	AudioManager.play_sfx("knife")
	var tw_k := dir.create_tween()
	tw_k.tween_property(lw, "knife_raise", 0.38, 0.55).set_trans(Tween.TRANS_SINE)
	SceneManager.flash_screen(Color(0.82, 0.14, 0.18, 0.22), 0.28)
	await cut.caption("【凌晨两点】", "房门无声推开。林微光脚蹲在床边，冷月映出她反握在手里的尖刀——她即将三次举刀，屏住呼吸，千万别惊动她！", 3.6, Color(0.98, 0.45, 0.45))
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
	await cut.show_title_card("DAY 2 · 07:40", "清晨的早餐桌与二楼紧闭的画室", 2.2)
	if not is_instance_valid(lw): return

	# 林微端着早餐从厨房走到二楼画室门口放饭
	lw.is_walking = true
	var tw1 := dir.create_tween()
	tw1.tween_property(lw, "position:x", 365.0, 1.8).set_trans(Tween.TRANS_SINE)
	await tw1.finished
	if not is_instance_valid(lw): return
	lw.is_walking = false
	lw.is_crouching = true
	AudioManager.play_sfx("interact")
	await cut.caption("【清晨 · 云景公馆 1402】", "昨晚举刀的妻子神色平静地递来温水、端出早餐，又盛了一份饭轻轻放在二楼紧闭的画室门外。", 3.6)
	if not is_instance_valid(lw): return

	lw.is_crouching = false
	lw.facing = 1
	lw.is_walking = true
	var tw2 := dir.create_tween()
	tw2.tween_property(lw, "position:x", 590.0, 1.0)
	await tw2.finished
	if not is_instance_valid(lw): return
	lw.is_walking = false
	anan.say("……爸爸早。", 2.6)
	lw.say("今晚回家吃饭吗？", 3.2)
	await cut.caption("【清晨 · 云景公馆 1402】", "5 岁的陆安安怯生生坐在餐桌前，偷瞄着你不敢先动筷。出门前，林微轻声问：“今晚回家吃饭吗？”", 3.6)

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
	await cut.caption("【天桥口惨剧】", "你晚了一步。失控货车吞没了苏棠。当晚电视播报一名女子身亡，关掉电视后黑屏里多出一副眼镜……", 3.6, Color(0.98, 0.55, 0.55))
	AudioManager.play_sfx("phone")
	await cut.caption("手机短信 · 糖霜（凌晨）", "“学长，帮我按一下电梯。”", 2.6, Color(0.98, 0.32, 0.32))

	for fl: String in ["14", "14", "14"]:
		if cut.is_skipped:
			break
		dir.room_art.extra_state["floor_display"] = fl
		dir._blood_pulse = 0.55
		dir._glitch_amount = 0.45
		AudioManager.play_sfx("door_bang")
		SceneManager.flash_screen(Color(0.85, 0.12, 0.16, 0.25), 0.20)
		await cut.wait_beat(0.75)

	var st: CharacterSprite = dir._spawn_npc("sutang", "苏棠", 470, 1, true)
	st.is_walking = true
	var tw_st := dir.create_tween()
	tw_st.tween_property(st, "position:x", 575.0, 0.9)
	await tw_st.finished
	if is_instance_valid(st):
		st.is_walking = false
		st.say("学长，你昨天为什么不拉我一把呢？", 3.0, Color(0.98, 0.25, 0.28))
	await cut.caption("【电梯轿厢】", "你按下 1 楼，楼层却三次跳回 14。第三次开门门外空无一人，轿厢倒影里却多出了戴着碎裂染血眼镜的她——", 3.6, Color(0.98, 0.28, 0.28))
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
	await cut.show_title_card("DAY 4 · 02:30", "网吧街口、关东煮摊与凌晨三点的急诊室", 2.2)

	if GameState.qinghuan_found_usb:
		var qh: CharacterSprite = dir._spawn_npc("qinghuan", "许清欢", 820, -1, false)
		qh.is_walking = true
		var tw_q := dir.create_tween()
		tw_q.tween_property(qh, "position:x", 650.0, 1.0)
		await tw_q.finished
		if is_instance_valid(qh):
			qh.is_walking = false
			qh.say("谢谢你……陆沉。", 2.8)
		await cut.caption("许清欢", "你在霓虹闪烁的网吧门口避嫌交出 U 盘。许清欢紧攥着翻案铁证，眼眶微红：“谢谢你……陆沉。”", 3.4)
		if is_instance_valid(qh): qh.queue_free()

	# 林微走近谈心
	var lw: CharacterSprite = dir._spawn_npc("linwei", "林微", 320, 1, false)
	lw.is_walking = true
	dir.player.sprite.facing = -1
	var tw_l := dir.create_tween()
	tw_l.tween_property(lw, "position:x", 475.0, 1.2)
	await tw_l.finished
	if is_instance_valid(lw):
		lw.is_walking = false
		lw.say("外头冷，披上衣服吧。", 3.0)
	await cut.caption("林微 · 关东煮路边摊", "走出网吧，你撞见撑伞暗中尾随的林微。两人在冒着热气的关东煮摊边披衣谈心，积压的寒冰消融了大半。", 3.6)
	if is_instance_valid(lw): lw.queue_free()

	if stayed_er:
		var xm: CharacterSprite = dir._spawn_npc("xiaoman", "夏小满", 760, -1, false)
		xm.is_crouching = true
		dir.player.sprite.facing = 1
		dir.player.sprite.is_walking = true
		var tw_p := dir.create_tween()
		tw_p.tween_property(dir.player, "position:x", 680.0, 0.9)
		await tw_p.finished
		dir.player.sprite.is_walking = false
		if is_instance_valid(xm):
			xm.say("原来……你快没时间了。", 3.2, Color(0.95, 0.84, 0.58))
		var cat_note: String = "看到你救猫的照片后，她轻轻把猫照夹回诊断书：“下次别让它一个人等。”" if GameState.xiaoman_saved_cat_cleaned else ""
		await cut.caption("夏小满 · 急诊留观区", "凌晨 3 点，你在雨里背起高烧的夏小满送进急诊并陪护至天亮。她醒来时从你外套里翻出了病变诊断书——成了唯一提前知道你命不久矣的人。" + cat_note, 4.4, Color(0.95, 0.84, 0.58))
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
	await cut.show_title_card("DAY 5 · 15:00", "电锯模特“绯红”与红玫瑰废弃公馆", 2.2)

	# 镜头优雅摇过血色十人餐桌并聚焦纪绯
	var tw_cam := dir.create_tween()
	tw_cam.tween_property(dir.camera, "position:x", 760.0, 1.3).set_trans(Tween.TRANS_SINE)
	await tw_cam.finished
	AudioManager.play_sfx("chainsaw")
	if is_instance_valid(jf):
		jf.dark_mode = true
		jf.is_walking = true
		var tw_jf := dir.create_tween()
		tw_jf.tween_property(jf, "position:x", 620.0, 1.0)
		await tw_jf.finished
		if is_instance_valid(jf):
			jf.is_walking = false
			jf.say("欢迎来到红玫瑰公馆，陆组长。", 3.0, Color(0.98, 0.44, 0.46))
	await cut.caption("纪绯（绯红）", "上午会议室，身高一米八的顶级模特提着真电锯空降点名找你；下午全组乘中巴抵达五年前查封的红玫瑰废弃公馆。", 3.8)
	SceneManager.flash_screen(Color(0.86, 0.14, 0.18, 0.25), 0.25)
	AudioManager.play_sfx("chainsaw")
	await cut.caption("【血色十人餐桌】", "地下室中央摆着沾染暗红漆迹的十人长餐桌。纪绯徒手撕破你的白衬衣、蒙上黑布，用锁链将你缚于桌面——电锯轰鸣启动！", 3.8, Color(0.98, 0.45, 0.45))

	var tw_back := dir.create_tween()
	tw_back.tween_property(dir.camera, "position:x", 640.0, 0.8)
	await tw_back.finished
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
	await cut.show_title_card("DAY 7 · 22:30", "卖房替灾 · 老旧出租屋", 2.2)

	AudioManager.play_sfx("phone")
	SceneManager.flash_screen(Color(0.85, 0.16, 0.20, 0.22), 0.28)
	await cut.caption("陈凯（来电·哭笑混杂）", "“陆沉！！你卖给我的 1402 里有个穿红衣的女人……她站在镜子里笑……救命啊！！”", 3.6, Color(0.95, 0.55, 0.55))

	if is_instance_valid(lw):
		lw.is_walking = true
		var tw_l := dir.create_tween()
		tw_l.tween_property(lw, "position:x", 820.0, 1.0)
		await tw_l.finished
		if is_instance_valid(lw):
			lw.is_walking = false
	if is_instance_valid(zx):
		zx.facing = -1
		zx.say("旧房里……是不是我妈妈？", 3.0)
	dir.room_art.trigger_lightning()
	dir.room_art.extra_state["chairs_morphed"] = true
	await cut.caption("【老旧出租屋】", "雷光一闪，墙角纸箱在阴影里隐约拉长成十人餐椅的轮廓。客厅里，陆知夏正沉默地看着你。", 3.6)
	dir.room_art.extra_state["chairs_morphed"] = false
	await cut.end_cutscene(mat)
	dir.player.can_move = true

# ---- DAY 7 血色十人餐桌终局 · 众女主实时登场破链运镜过场 ----
static func play_day7_abyss_awakening(dir: Node) -> void:
	var cut: CutscenePlayer = dir.cutscene_ui
	var mat := dir.post_fx.material as ShaderMaterial
	dir.player.can_move = false

	await cut.begin_cutscene(mat)
	await cut.show_title_card("DAY 7 · 00:00", "异化伊甸公馆 · 血色十人餐桌终局", 2.4)
	await cut.caption("【血肉深渊】", "23:59，纸箱化作空椅，地板异化为长廊。Day 5 拍摄的“血色十人餐桌”在此成真，银镜背面七道刻痕熄至最后一道！", 3.8, Color(0.98, 0.55, 0.55))

	var chains_broken: int = 0
	dir.room_art.extra_state["broken_chains"] = 0

	# 实时召唤并运镜展示每一位已和解觉醒的同伴，逐条拉断深渊锁链
	if GameState.is_shenman_forgiven():
		var sm: CharacterSprite = dir._spawn_npc("shenman", "沈曼", 300, 1, false)
		sm.is_walking = true
		var tw := dir.create_tween()
		tw.tween_property(sm, "position:x", 360.0, 0.7)
		await tw.finished
		if is_instance_valid(sm): sm.is_walking = false
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		AudioManager.play_sfx("glass")
		SceneManager.flash_screen(Color(0.92, 0.78, 0.98, 0.25), 0.25)
		var tail: String = "只是我输给了你的妻子——我没有陪你坠入深渊的勇气。" if GameState.is_linwei_forgiven() else ""
		await cut.caption("沈曼（觉醒破链）", "“我一直监控着你的电脑。满脑子名利色的陆沉，怎么可能准点下班、拒绝暧昧？我早就知道你不是他！”" + tail, 4.2, Color(0.92, 0.78, 0.96))

	if GameState.is_xiaoman_forgiven():
		var xm: CharacterSprite = dir._spawn_npc("xiaoman", "夏小满", 385, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		AudioManager.play_sfx("glass")
		xm.say("别让他一个人！", 2.6)
		await cut.caption("夏小满（觉醒）", "她想起急诊室里的诊断书与雨夜的背影，捧着滴血的真心放下杀心，替你挡开一条锁链。", 3.0)

	if GameState.is_sutang_forgiven():
		var st: CharacterSprite = dir._spawn_npc("sutang", "苏棠", 420, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		AudioManager.play_sfx("glass")
		st.say("这一页的结局，换我来画。", 2.8)
		await cut.caption("苏棠（觉醒）", "戴着车祸时碎裂染血旧眼镜的她挡在餐桌旁：“这一页的结局，换我来替学长画。”", 3.0)

	if GameState.is_jifei_forgiven():
		var jf: CharacterSprite = dir._spawn_npc("jifei", "纪绯", 510, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		AudioManager.play_sfx("glass")
		jf.say("相见时一无所有，分开时亦当如此。", 2.8)
		await cut.caption("纪绯（觉醒）", "她关掉轰鸣的电锯：“相见时一无所有，分开时亦当如此。”", 2.8)

	if GameState.is_qinghuan_forgiven():
		var qh: CharacterSprite = dir._spawn_npc("qinghuan", "许清欢", 555, 1, false)
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		AudioManager.play_sfx("glass")
		qh.say("快去击碎真相之镜！", 2.8)
		await cut.caption("许清欢（觉醒）", "她冷静地拉开锁死的铁门，为你清出通向真相之镜的道路。", 2.8)

	if GameState.is_guqinglan_resolved():
		chains_broken += 1
		dir.room_art.extra_state["broken_chains"] = chains_broken
		AudioManager.play_sfx("thunder")
		await cut.caption("顾青岚（心结已解）", "红衣怨影调转枪口，凄厉地扑向白瑾与裂面女鬼！", 3.0, Color(0.98, 0.35, 0.38))

	var lw: CharacterSprite = dir._npcs.get("linwei")
	if is_instance_valid(lw):
		lw.is_chained = true
		if GameState.is_linwei_forgiven():
			chains_broken += 3
			dir.room_art.extra_state["broken_chains"] = chains_broken
			AudioManager.play_sfx("glass")
			SceneManager.flash_screen(Color(1.0, 0.88, 0.55, 0.45), 0.45)
			lw.say("他不是陆沉！！", 5.5, Color(1.0, 0.90, 0.55))
			await cut.caption("林微（声嘶力竭）", "深渊锁链几乎将你拖入万劫不复之际，浑身缠满锁链的林微死死拉住锁链，含泪对着全场嘶吼——\n“他不是陆沉！！”", 4.4, Color(1.0, 0.90, 0.55))
		else:
			await cut.caption("【血色餐桌】", "深渊锁链剧烈收紧，林微始终沉默。身旁尚有愿意伸手的人替你拉住锁链——快击溃镜中陆沉，粉碎真相之镜！", 3.6)

	# 镜头短暂扫过镜中陆沉与白瑾再回主角
	var tw_boss := dir.create_tween()
	tw_boss.tween_property(dir.camera, "position:x", 920.0, 0.9).set_trans(Tween.TRANS_SINE)
	await tw_boss.finished
	await cut.wait_beat(0.6)
	var tw_ret := dir.create_tween()
	tw_ret.tween_property(dir.camera, "position:x", 640.0, 0.7).set_trans(Tween.TRANS_SINE)
	await tw_ret.finished

	await cut.end_cutscene(mat)
	dir.player.can_move = true
