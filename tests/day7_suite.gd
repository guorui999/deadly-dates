extends SceneTree
# Day 7 专项测试：72万债务、卖房替灾、深夜来电、终局觉醒、七结局精确公式。
# 覆盖：还债/揭穿白瑾/灭口三分支 / gu 坦承与回避(腐蚀+20) / 破镜存活四前提 /
#       n=0/2/4/6 结局边界 / 终局两段 QTE 与人数不足 27 / retry 落点。
# 运行：Godot --headless --path . --script tests/day7_suite.gd
const Kit = preload("res://tests/testkit.gd")
const Game = preload("res://core/game.gd")

var t: Kit

func replace_step(p: Array, old: String, new_steps: Array) -> Array:
	var out := []
	for step in p:
		if step == old:
			for x in new_steps: out.append(x)
		else: out.append(step)
	return out

func filter_node(p: Array, node: String) -> Array:
	var out := []
	for step in p:
		if step != node and not step.begins_with(node + ":"): out.append(step)
	return out

func to_debt() -> Array:
	var out := []
	for step in t.path_true_end():
		if step.begins_with("debt:"): break
		out.append(step)
	return out

# Day1-Day7 全错误路线：无一人和解（用于人数不足 27）。
func no_reconcile_path() -> Array:
	return [
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处", "cat:交给店员",
		"tail:在路灯下承认过错，保持距离",
		"call:赴约", "bar:只喝水，记住白瑾的名字",
		"daughter:冲进巷口", "guard:护住她", "warn:回家",
		"draft:起身去清杂物", "paper:蹲下查看彩带", "broom:拿扫把",
		"rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去", "door:坦白救人经过，当面划清界限",
		"kitchen:有把握才救。为了家人，我愿舍弃一切。", "medicine:闭上眼睛",
		"pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:折返公司", "night:只承诺一起做完游戏",
		"school:确认放弃取证", "rain:送她回家",
		"xia:叫车并交接给值班人员",
		"saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕", "ji:逃开",
		"class:直接回家", "wings:自己接",
		"cloth:拿起黑布", "seal:冲上二楼", "studio:天亮",
		"team:带上整个组", "collar:抓起手镜：拿走这张脸，你也只是普通人。",
		"record:录制四段母带", "mix:保存母带", "listen:走出办公室",
		"flyer:护住照片，循地址去旅馆", "debt:签字卖房，还清七十二万",
		"move:等电话", "gu:告诉她：是我离开了病房，你没做错任何事。",
		"whisper:走入长廊", "chair:抓住锁链",
	]

func _init():
	t = Kit.new()
	print("======== Day 7 专项测试 ========")
	test_main_flow()
	test_kill_debtor()
	test_exposed_branch()
	test_gu_avoid()
	test_gu_resolved_helper()
	test_true_end_requires_gu()
	test_allies_boundaries()
	test_low_allies_27()
	test_mirror_survived_helper()
	test_retry_landings()
	test_corruption_window()
	print("")
	print("======== Day 7 测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

func test_main_flow():
	t.fresh()
	t.run(to_debt())
	t.check(t.s.id == "debt" and not t.s.debt_paid(), "走到旅馆末日尚未还债")
	t.run(["debt:签字卖房，还清七十二万"])
	t.check(t.s.id == "move" and t.s.debt_paid(), "签字卖房后进入出租屋且记 paid")
	t.run(["move:等电话"])
	t.check(t.s.id == "gu", "出租屋晚饭进入陈凯来电")
	t.run(["gu:告诉她：是我离开了病房，你没做错任何事。"])
	t.check(t.s.gu_told() and t.s.gu_resolved(), "坦承来电记 told 且顾青岚心结解")
	t.run(["whisper:走入长廊"])
	t.check(t.s.id == "chair", "深夜卧室进入异化伊甸第十席")
	t.check(not t.s.soul_crushed() and not t.s.mirror_shattered(), "终局两段操作尚未完成")
	t.run(["chair:抓住锁链"])
	t.check(t.s.id == "soul", "抓住锁链进入灵魂对抗")
	t.run(["soul:打碎残影"])
	t.check(t.s.soul_crushed() and t.s.id == "rush", "打碎残影记 crushed 进入冲刺碎镜")
	t.run(["rush:击碎真相之镜"])
	t.check(t.s.mirror_shattered() and t.s.mirror_survived(), "碎镜记 shattered 且破镜存活")
	t.expect_result(30, "主线全和解 -> 破镜重生")
	t.check(30 in t.s.meta.ends, "真结局写入结局档案")
	t.check(not 30 in t.s.meta.cards, "主结局不计入死法画稿（仅16/17/18/27双重解锁）")
	t.summary("Day7-主线流转与破镜存活")

func test_kill_debtor():
	t.fresh()
	var p = replace_step(t.path_true_end(), "debt:签字卖房，还清七十二万", ["debt:让债主消失"])
	t.run(p)
	t.expect_result(18, "灭口 -> 门框上的头颅")
	t.check(not t.s.debt_paid(), "灭口未还债")
	t.check(t.s.retry == "debt", "死法18 retry 回旅馆决策前")
	t.check(18 in t.s.meta.ends and 18 in t.s.meta.cards, "死法18 双重解锁")
	t.summary("Day7-灭口与死法18")

func test_exposed_branch():
	t.fresh()
	var p = replace_step(t.path_true_end(), "debt:签字卖房，还清七十二万", ["debt:当着她的面撕下“白医生”的伪装，再签字卖房"])
	t.run(p)
	t.check(t.s.bai_exposed() and t.s.debt_paid(), "揭穿分支仍记还债与 exposed")
	t.expect_result(30, "揭穿白瑾后主线仍可达真结局")
	t.summary("Day7-揭穿白瑾分支")

func test_gu_avoid():
	t.fresh()
	var p = replace_step(t.path_true_end(), "gu:告诉她：是我离开了病房，你没做错任何事。", ["gu:挂断，回避"])
	t.run(p)
	t.check(t.s.call_avoided() and not t.s.gu_told(), "回避来电记 avoid 无 told")
	t.check(t.s.corruption() == 20, "回避来电灵魂腐蚀 +20")
	t.check(not t.s.gu_resolved(), "回避来电不能解顾青岚心结")
	t.expect_result(29, "回避来电失去真结局 -> 体面的退场")
	t.summary("Day7-回避来电与腐蚀")

func test_gu_resolved_helper():
	t.fresh()
	t.s.f["protect"] = true
	t.check(not t.s.gu_resolved(), "仅护女未坦承 -> 心结未解")
	t.s.f.erase("protect")
	t.s.f["told"] = true
	t.check(not t.s.gu_resolved(), "仅坦承未护女 -> 心结未解")
	t.s.f["protect"] = true
	t.check(t.s.gu_resolved(), "护女 + 坦承 -> 心结解")
	t.summary("Day7-顾青岚心结双前提")

func test_true_end_requires_gu():
	t.fresh()
	# 全和解但回避来电：n=6、母带完成，却因心结未解只能体面退场。
	var p = replace_step(t.path_true_end(), "gu:告诉她：是我离开了病房，你没做错任何事。", ["gu:挂断，回避"])
	t.run(p)
	t.check(t.s.allies().size() == 6, "回避来电时六人仍和解")
	t.check(t.s.master_done(), "母带仍完成")
	t.check(not t.s.gu_resolved(), "心结未解阻断真结局")
	t.expect_result(29, "真结局还需 guResolved -> 体面的退场")
	t.summary("Day7-真结局心结门槛")

func test_allies_boundaries():
	# n=4 且林微在场、母带完成、还债成功 -> 体面的退场。
	t.fresh()
	var p = replace_step(t.path_true_end(), "ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。", ["ji:逃开"])
	p = replace_step(p, "xia:送急诊并留下陪诊", ["xia:叫车并交接给值班人员"])
	p = filter_node(p, "ward")
	t.run(p)
	t.check(t.s.allies().size() == 4, "去掉纪绯与夏小满后四人和解")
	t.check("林微" in t.s.allies(), "林微仍在和解集合")
	t.expect_result(29, "n=4 且林微在场母带完成 -> 体面的退场")
	t.summary("Day7-n=4 边界")

func test_low_allies_27():
	t.fresh()
	t.run(no_reconcile_path())
	t.check(t.s.allies().size() < 2, "全错误路线和解人数不足2")
	t.expect_result(27, "人数不足 -> 镜渊吞噬")
	t.check(t.s.retry == "chair", "人数不足27 retry 回第十席前提示回溯关系")
	t.summary("Day7-人数不足27")

func test_mirror_survived_helper():
	t.fresh()
	t.s.f["paid"] = true
	t.check(not t.s.mirror_survived(), "仅还债不足以破镜存活")
	t.s.f["crushed"] = true
	t.s.f["shattered"] = true
	t.check(not t.s.mirror_survived(), "缺和解人数不足以破镜存活")
	t.s.f["protect"] = true
	t.s.f["home"] = true
	t.s.f["frank"] = true
	t.s.f["linCall"] = true
	t.s.f["ji"] = true  # 纪绯和解，凑够两人
	t.check(t.s.allies().size() >= 2 and t.s.mirror_survived(), "还债+两人+两段操作 -> 破镜存活")
	t.summary("Day7-破镜存活四前提")

func test_retry_landings():
	t.fresh()
	t.s.finish(18)
	t.check(t.s.retry == "debt", "18 回旅馆决策前")
	t.fresh()
	t.s.go("chair")
	t.s.finish(27)
	t.check(t.s.retry == "chair", "人数不足27 回第十席前")
	# QTE 失败仅在人数>=2 时发生（人数不足在 chair->soul 已被拦下），先备齐两名和解者。
	t.fresh()
	t.s.f["paid"] = true
	t.s.f["home"] = true
	t.s.f["protect"] = true
	t.s.f["frank"] = true
	t.s.f["linCall"] = true
	t.s.f["ji"] = true
	t.check(t.s.allies().size() >= 2, "QTE 失败场景已备齐两名和解者")
	t.s.go("soul")
	t.s.finish(27)
	t.check(t.s.retry == "soul", "灵魂对抗失败27 回本段前")
	t.fresh()
	t.s.f["paid"] = true
	t.s.f["home"] = true
	t.s.f["protect"] = true
	t.s.f["frank"] = true
	t.s.f["linCall"] = true
	t.s.f["ji"] = true
	t.s.go("rush")
	t.s.finish(27)
	t.check(t.s.retry == "rush", "碎镜失败27 回本段前")
	t.fresh()
	t.s.finish(28)
	t.check(t.s.retry == "chair", "普通结局28 回终局前")
	t.fresh()
	t.s.finish(29)
	t.check(t.s.retry == "chair", "普通结局29 回终局前")
	t.fresh()
	t.s.finish(30)
	t.check(t.s.retry == "chair", "普通结局30 回终局前")
	t.summary("Day7-retry 落点")

func test_corruption_window():
	var g = Game.new()
	g.s = t.s
	t.s.fresh()
	t.check(absf(g.window_time() - 2.4) < 0.001, "腐蚀0 -> 灵魂对抗窗口2.4秒")
	t.s.f["avoid"] = true
	t.check(t.s.corruption() == 20 and absf(g.window_time() - 2.2) < 0.001, "回避来电腐蚀20 -> 窗口2.2秒")
	t.s.f["bar"] = true
	t.s.f["extort"] = true
	t.s.f["promise"] = true
	t.s.f["skip"] = true
	t.s.f["escape"] = true
	t.s.f["demo"] = true
	t.check(t.s.corruption() == 100 and absf(g.window_time() - 1.4) < 0.001, "腐蚀满100 -> 窗口1.4秒")
	g.free()
	t.summary("Day7-腐蚀压缩灵魂对抗窗口")
