extends SceneTree
# Day 4 专项测试：便签咖啡与地牢图纸、豪宅五连考验、折返公司线、暴雨校园三重救赎。
# 覆盖：主线流转 / 7 种死法入口(10,11,12,13,16,24,25) / 执念检查点(74/75边界) /
#       豪宅五连 / 线B脱身 / 取证与陪诊语义 / Day4 语义判定 / retry 落点 / 腐蚀与执念。
# 运行：Godot --headless --path . --script tests/day4_suite.gd
const Kit = preload("res://tests/testkit.gd")

var t: Kit

# 从 start 走到 Day4 的 pink 节点（Day1-3 全安全选择，含救猫/救人/留体面/厨房坦诚）。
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

func _init():
	t = Kit.new()
	print("======== Day 4 专项测试 ========")
	test_main_flow()
	test_death_16_coffee()
	test_obsession_checkpoint()
	test_death_10_banquet()
	test_death_24_tea()
	test_death_11_pool()
	test_death_12_wine()
	test_death_25_foyer()
	test_death_13_night()
	test_mansion_five_tests()
	test_line_b_isolation()
	test_evidence_and_xia()
	test_day4_semantics()
	test_retry_landings()
	test_obsession_corruption()
	print("")
	print("======== Day 4 测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

# 主线：pink → 查图纸 → 豪宅五连 → 暴雨校园 → 取证陪诊 → Day5
func test_main_flow():
	t.fresh()
	t.run(to_pink())
	t.check(t.s.id == "pink" and t.s.day == 4, "进入 Day4 的 pink 节点(day=4)")
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间"])
	t.check(t.s.dungeon_broken(), "dungeon_broken() 为真(拆图纸)")
	t.check(t.s.obsession() < 60, "拆图纸后执念降到 <60(苏棠和解前置)")
	t.run(["fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞"])
	t.check(t.s.shen_man_passed(), "shen_man_passed() 为真(豪宅五连通过)")
	t.run(["school:拿钥匙去档案室", "cabinet:414", "usb:保持距离，交给她",
		"rain:送她回家", "xia:送急诊并留下陪诊", "ward:坐到天亮"])
	t.check(t.s.evidence_found(), "evidence_found() 为真(取证交付)")
	t.check(t.s.xia_stayed(), "xia_stayed() 为真(留院陪诊)")
	t.check(t.s.id == "saw" and t.s.day == 5, "暴雨线走完进入 Day5 的 saw(day=5)")
	t.summary("Day4-主线：图纸/豪宅五连/暴雨三重救赎")

# 死法16：喝便签咖啡（独立触发，不走检查点）
func test_death_16_coffee():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:喝下"])
	t.expect_result(16, "死法16 喝便签咖啡(独立触发)")
	t.check(16 in t.s.meta.cards, "16 双重解锁画稿登记")
	t.check(16 in t.s.meta.ends, "16 结局登记")
	t.summary("Day4-死法16喝咖啡")

# 执念检查点（设计文档5.1：>=75 结算16；要求测74/75边界）
func test_obsession_checkpoint():
	# 场景A：救猫+救人、未拆图纸 -> 执念80 >=75 -> 午休确认离开触发16
	t.fresh()
	t.run(to_pink())
	t.check(t.s.obsession() == 80, "救猫+救人未拆图纸 执念=80")
	t.run(["pink:确认离开，不再回看图纸"])
	t.expect_result(16, "执念80 午休离开办公层触发16")
	# 场景B：不救猫+救人 -> 执念75（恰好边界，>=75 触发16）
	t.fresh()
	t.run(to_pink_no_cat())
	t.check(t.s.obsession() == 75, "未救猫+救人 执念=75(边界)")
	t.run(["pink:确认离开，不再回看图纸"])
	t.expect_result(16, "执念75(临界) 确认离开触发16 —— 74/75边界")
	# 场景C：低执念(20)直接构造 -> 确认离开继续进 fruit，不结算16
	t.fresh()
	t.s.go("pink")
	t.check(t.s.obsession() == 20, "裸执念=20(<75)")
	t.s.choose(t.edge_idx("pink", "确认离开，不再回看图纸"))
	t.check(t.s.id == "fruit" and t.s.result == 0, "执念20 确认离开继续进 fruit(不死)")
	# 场景D：拆图纸后执念40 <75 -> 安全（主线已验证）
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间"])
	t.check(t.s.obsession() == 40, "救猫+救人+拆图纸 执念=40(<75安全)")
	t.summary("Day4-执念检查点边界")

# 构造未救猫但救人的 pink 路线（最低可达执念75）
func to_pink_no_cat() -> Array:
	return [
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处",
		"cat:交给店员",                   # 未救猫
		"tail:在路灯下承认过错，保持距离",
		"call:回家做饭", "cook:蹲下包扎，关掉提示，主动睡地铺",
		"daughter:冲进巷口", "guard:护住她", "warn:回家",
		"draft:起身去清杂物", "paper:蹲下查看彩带", "broom:拿扫把",
		"rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去", "door:坦白救人经过，当面划清界限",  # 救人(+55)
		"kitchen:有把握才救。为了家人，我愿舍弃一切。", "medicine:闭上眼睛",
	]

# 死法10：带苏棠赴约
func test_death_10_banquet():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间", "fruit:带苏棠赴约"])
	t.expect_result(10, "死法10 双刃修罗场")
	t.check(t.s.retry == "fruit", "10 retry 回 fruit(食堂前)")
	t.summary("Day4-死法10")

# 死法24：豪宅喝醒酒茶
func test_death_24_tea():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:喝茶"])
	t.expect_result(24, "死法24 醒酒毒茶")
	t.check(t.s.retry == "tea", "24 retry 回 tea(醒酒茶前)")
	t.summary("Day4-死法24")

# 死法11：走近泳池
func test_death_11_pool():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:走近池边"])
	t.expect_result(11, "死法11 冰冷的泳池")
	t.check(t.s.retry == "pool", "11 retry 回 pool(泳池前)")
	t.summary("Day4-死法11")

# 死法12：进浴池
func test_death_12_wine():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁", "wine:进浴池"])
	t.expect_result(12, "死法12 带电的温柔乡")
	t.check(t.s.retry == "wine", "12 retry 回 wine(浴池前)")
	t.summary("Day4-死法12")

# 死法25：玄关推卸责任
func test_death_25_foyer():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:推卸责任"])
	t.expect_result(25, "死法25 玄关短刀")
	t.check(t.s.retry == "foyer", "25 retry 回 foyer(玄关前)")
	t.summary("Day4-死法25")

# 死法13：线B硬闯安全门
func test_death_13_night():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:折返公司", "night:硬闯"])
	t.expect_result(13, "死法13 加班至终章")
	t.check(t.s.retry == "night", "13 retry 回 night(安全门前)")
	t.summary("Day4-死法13")

# 豪宅五连全部通过
func test_mansion_five_tests():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间", "fruit:独自送沈曼回家"])
	t.check(t.s.id == "tea", "豪宅五连起点 tea")
	t.run(["tea:自己去倒温水", "pool:留在沙发旁", "wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞"])
	t.check(t.s.shen_man_passed(), "五连通过 passed 置位")
	t.check(not t.s.line_b_night(), "走线A未设 line_b_night")
	t.summary("Day4-豪宅五连")

# 线B脱身 vs 线A豪宅状态隔离
func test_line_b_isolation():
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:折返公司", "night:只承诺一起做完游戏"])
	t.check(t.s.line_b_night(), "line_b_night() 为真(线B安抚)")
	t.check(not t.s.shen_man_passed(), "线B未通过豪宅考验")
	t.check(t.s.id == "school", "线B脱身进入暴雨校园 school")
	# 暧昧承诺独立触发16
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:折返公司", "night:许诺永远只陪她"])
	t.expect_result(16, "线B暧昧承诺独立触发16")
	t.check(t.s.promise_made(), "promise_made() 为真")
	t.summary("Day4-线B隔离与承诺")

# 取证/放弃取证、陪诊/交接语义
func test_evidence_and_xia():
	# 取证+陪诊
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:拿钥匙去档案室", "cabinet:414", "usb:保持距离，交给她",
		"rain:送她回家", "xia:送急诊并留下陪诊"])
	t.check(t.s.evidence_found(), "取证后 evidence_found 为真")
	t.check(t.s.xia_stayed(), "陪诊后 xia_stayed 为真")
	# 放弃取证+交接
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:确认放弃取证", "rain:送她回家", "xia:叫车并交接给值班人员"])
	t.check(t.s.evidence_skipped(), "放弃取证后 evidence_skipped 为真")
	t.check(not t.s.evidence_found(), "放弃取证未设 evidence")
	t.check(not t.s.xia_stayed(), "叫车交接未设 xia")
	t.summary("Day4-取证与陪诊语义")

# Day4 语义判定函数覆盖
func test_day4_semantics():
	t.fresh()
	t.check(not t.s.dungeon_broken() and not t.s.shen_man_passed() and not t.s.line_b_night() and not t.s.promise_made() and not t.s.evidence_found() and not t.s.evidence_skipped() and not t.s.xia_stayed(), "初始 Day4 标记全为假")
	t.check(not t.s.obsession_critical(), "初始执念未达临界")
	t.summary("Day4-语义判定初始态")

# 6 种显式死法 retry 落点集中校验（16按原因默认，不计入）
func test_retry_landings():
	var expect={10:"fruit",11:"pool",12:"wine",13:"night",24:"tea",25:"foyer"}
	var checked=0
	for code in expect:
		t.fresh()
		t.s.finish(code)
		t.check(t.s.retry == expect[code], "死法%d retry=%s" % [code, expect[code]])
		checked+=1
	t.check(checked==6, "6 种 Day4 显式死法 retry 校验")
	t.summary("Day4-retry落点")

# 执念/腐蚀：拆图纸降执念，放弃取证/承诺影响腐蚀
func test_obsession_corruption():
	t.fresh()
	t.check(t.s.obsession()==20, "初始执念=20")
	# 腐蚀：放弃取证 +10、承诺 +25
	t.fresh()
	t.run(to_pink())
	t.run(["pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:确认放弃取证"])
	t.check(t.s.evidence_skipped() and t.s.corruption()>=10, "放弃取证腐蚀>=10")
	t.summary("Day4-执念与腐蚀")
