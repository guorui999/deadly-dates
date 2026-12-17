extends SceneTree
# Day 6 专项测试：撤资避嫌、伊甸项圈、诅咒主题曲、试听双线、传单风暴。
# 覆盖：主线流转 / 死法 17、26 retry / 同行三态（独自/仅苏棠/全组）/
#       母带完成与放弃 / 沈曼“带全组”和解前置 / 腐蚀 25 层级 / 进度 4/4。
# 运行：Godot --headless --path . --script tests/day6_suite.gd
const Kit = preload("res://tests/testkit.gd")

var t: Kit

func progress() -> int:
	var p := 0
	for i in range(1, 5):
		if "p" + str(i) in t.s.f:
			p += 1
	return p

# Day1-3 全安全选择，含救猫/救人/留体面/厨房坦诚。
func to_pink() -> Array:
	return [
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处",
		"cat:抱开猫，寻找拖把", "mop:收好拖把",
		"tail:在路灯下承认过错，保持距离",
		"call:回家做饭", "cook:蹲下包扎，关掉提示，主动睡地铺",
		"daughter:冲进巷口", "guard:护住她", "warn:回家",
		"draft:起身去清杂物", "paper:蹲下查看彩带", "broom:拿扫把",
		"rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去", "door:坦白救人经过，当面划清界限",
		"kitchen:有把握才救。为了家人，我愿舍弃一切。", "medicine:闭上眼睛",
	]

# 走到 Day6 起始节点 team（Day4/5 全部安全选择）。
func to_team() -> Array:
	var p := to_pink()
	p += [
		"pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:拿钥匙去档案室", "cabinet:414", "usb:保持距离，交给她",
		"rain:送她回家", "xia:送急诊并留下陪诊", "ward:坐到天亮",
		"saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕",
		"ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。",
		"class:陪知夏提交霸凌记录，安排返校",
		"wings:我手上有油，你帮我接一下。", "cloth:拿起黑布",
		"seal:冲上二楼", "studio:天亮",
	]
	return p

# 从 team 走到录音棚 record，可指定同行分支。
func to_record(team_choice: String) -> void:
	t.run(to_team())
	t.run([team_choice])
	t.check(t.s.id == "collar", "同行分支 %s 进入伊甸公馆" % team_choice)
	t.run(["collar:抓起手镜：拿走这张脸，你也只是普通人。"])
	t.check(t.s.id == "record", "手镜反击后进入录音棚")

func _init():
	t = Kit.new()
	print("======== Day 6 专项测试 ========")
	test_main_flow()
	test_death_26_alone()
	test_death_17_collar()
	test_partial_group()
	test_demo_branch()
	test_master_progress()
	test_semantics_and_retry()
	test_corruption_tier()
	test_photo_protected()
	print("")
	print("======== Day 6 测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

# 主线：全组同行 -> 手镜反击 -> 四段母带 -> 试听双线 -> 传单护女 -> Day7
func test_main_flow():
	t.fresh()
	t.run(to_team())
	t.check(t.s.id == "team" and t.s.day == 6, "画室之后进入 Day6 的 team")
	t.check(progress() == 3, "Day6 起点作品进度 3/4")
	t.run(["team:带上整个组"])
	t.check(t.s.all_group() and not t.s.su_only(), "带全组同行写 group")
	t.run(["collar:抓起手镜：拿走这张脸，你也只是普通人。"])
	t.check(t.s.white_cracked(), "手镜反击写 whiteCracked")
	t.check(not t.s.demo_taken(), "未放弃母带")
	t.run(["record:录制四段母带"])
	t.check(t.s.id == "mix" and not t.s.master_done(), "进入波形对齐，母带未确认")
	t.run(["mix:保存母带"])
	t.check(t.s.master_done() and progress() == 4, "保存母带后进度 4/4")
	t.run(["listen:走出办公室"])
	t.check(t.s.id == "flyer", "试听后进入传单风暴")
	t.check("沈曼" in t.s.allies(), "带全组+豪宅通过+母带 -> 沈曼和解")
	t.check("苏棠" in t.s.allies(), "救猫+救人+拆图+低执念+母带 -> 苏棠和解")
	t.run(["flyer:护住照片，循地址去旅馆"])
	t.check(t.s.photo_protected() and t.s.day == 7, "护住周小念照片后进入 Day7")
	t.summary("Day6-主线：避嫌/项圈/母带/试听/传单")

# 独自前往 -> 死法26 公馆失联
func test_death_26_alone():
	t.fresh()
	t.run(to_team())
	t.run(["team:独自去"])
	t.expect_result(26, "死法26 独自去伊甸公馆")
	t.check(t.s.retry == "team", "26 retry 回撤资通知前(team)")
	t.check(26 in t.s.meta.cards, "死法26 画稿登记")
	t.summary("Day6-死法26")

# 跪地戴项圈 -> 扭曲结局02 / 死法17
func test_death_17_collar():
	t.fresh()
	t.run(to_team())
	t.run(["team:带上整个组", "collar:戴上项圈"])
	t.expect_result(17, "死法17 精致的猎犬")
	t.check(t.s.retry == "collar", "17 retry 回项圈前(collar)")
	t.check(17 in t.s.meta.cards and 17 in t.s.meta.ends, "17 双重解锁画稿与结局")
	t.check(not t.s.white_cracked(), "戴项圈未触发手镜反击")
	t.summary("Day6-死法17")

# 只带苏棠：避开了 26，但沈曼因未带全组而不得和解
func test_partial_group():
	t.fresh()
	to_record("team:只带苏棠同行，让沈曼留守")
	t.check(t.s.su_only() and not t.s.all_group(), "仅带苏棠写 suOnly，不写 group")
	t.run(["record:录制四段母带", "mix:保存母带", "listen:走出办公室"])
	t.check("苏棠" in t.s.allies(), "部分同行不影响苏棠和解")
	t.check("沈曼" not in t.s.allies(), "未带全组时沈曼未和解（即使豪宅通过+母带完成）")
	t.summary("Day6-部分同行隔离")

# 放弃母带：进度停在 3/4，腐蚀 +10，沈曼/苏棠均不和解
func test_demo_branch():
	t.fresh()
	to_record("team:带上整个组")
	t.run(["record:确认只带走小样，作品停在 3/4"])
	t.check(t.s.demo_taken() and not t.s.master_done(), "放弃正式母带只留小样")
	t.check(progress() == 3, "放弃母带后进度停在 3/4")
	t.check(t.s.corruption() == 10, "放弃母带腐蚀 +10")
	t.check("沈曼" not in t.s.allies() and "苏棠" not in t.s.allies(), "未完成母带时二人都不和解")
	t.fresh()
	to_record("team:带上整个组")
	t.run(["record:把母带锁进抽屉，只带走试听小样"])
	t.check(t.s.demo_taken() and progress() == 3, "第三条小样分支同样写 demo、停在 3/4")
	t.summary("Day6-放弃母带")

# 四段波形保存是进度 4/4 的唯一来源
func test_master_progress():
	t.fresh()
	t.check(progress() == 0, "初始进度 0/4")
	t.run(to_team())
	t.check(progress() == 3 and not t.s.master_done(), "Day6 起点仅 3/4")
	t.run(["team:带上整个组", "collar:抓起手镜：拿走这张脸，你也只是普通人。",
		"record:录制四段母带", "mix:保存母带"])
	t.check(progress() == 4 and t.s.master_done(), "mix 保存后恰好 4/4")
	t.summary("Day6-进度门槛")

# Day6 语义 helper 初始态与 retry 落点
func test_semantics_and_retry():
	t.fresh()
	t.check(not t.s.all_group() and not t.s.su_only() and not t.s.white_cracked(), "同行/反击标记初始为假")
	t.check(not t.s.master_done() and not t.s.demo_taken() and not t.s.photo_protected(), "母带/小样/照片标记初始为假")
	t.check(t.s.corruption_tier() == 0, "初始腐蚀层级 0")
	for pair in [[17, "collar"], [26, "team"]]:
		t.fresh()
		t.s.finish(pair[0])
		t.check(t.s.retry == pair[1], "死法%d retry=%s" % [pair[0], pair[1]])
	t.summary("Day6-语义初始态与retry")

# 腐蚀跨过 25 的倍数时层级递增，供【00】光标在安全区闪现
func test_corruption_tier():
	t.fresh()
	t.check(t.s.corruption_tier() == 0, "腐蚀0 -> 层级0")
	t.s.f["demo"] = true
	t.check(t.s.corruption() == 10 and t.s.corruption_tier() == 0, "放弃母带10 -> 层级0")
	t.s.f["escape"] = true
	t.check(t.s.corruption() == 25 and t.s.corruption_tier() == 1, "叠加逃避15 -> 层级1")
	t.s.f["promise"] = true
	t.check(t.s.corruption() == 50 and t.s.corruption_tier() == 2, "叠加承诺25 -> 层级2")
	t.summary("Day6-腐蚀层级")

# 传单中护住周小念照片
func test_photo_protected():
	t.fresh()
	t.s.go("flyer")
	t.check(not t.s.photo_protected(), "传单节点初始未护照片")
	t.s.choose(0)
	t.check(t.s.photo_protected() and t.s.id == "debt", "护住照片后进入旅馆 debt")
	t.summary("Day6-传单护照")
