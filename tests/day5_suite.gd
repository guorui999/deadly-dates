extends SceneTree
# Day 5 专项测试：会议室电锯、血色十人餐桌、第十席回放、纪绯长廊、
# 校园护女、厨房来电、午夜封镜与画室异化。
# 覆盖：主线流转 / 成片进度 3/4 / saw 与 ji 三分支 / 死法 14、15 retry /
#       校园护女与证据解耦 / linCall 与 Day2 call 隔离 / Day3 厨房坦诚前置 /
#       Day5 语义判定 / 腐蚀与跨日。
# 运行：Godot --headless --path . --script tests/day5_suite.gd
const Kit = preload("res://tests/testkit.gd")

var t: Kit

func progress() -> int:
	var p := 0
	for i in range(1, 5):
		if "p" + str(i) in t.s.f:
			p += 1
	return p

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

# 取证+陪诊的 Day4 主线，走到 Day5 的 saw。
func to_saw() -> Array:
	var p := to_pink()
	p += [
		"pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:拿钥匙去档案室", "cabinet:414", "usb:保持距离，交给她",
		"rain:送她回家", "xia:送急诊并留下陪诊", "ward:坐到天亮",
	]
	return p

# 放弃取证但完成陪诊，走到 Day5 的 saw（验证护女与平反证据解耦）。
func to_saw_no_evidence() -> Array:
	var p := to_pink()
	p += [
		"pink:放下杯子，趁午休查看电脑", "plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:确认放弃取证", "rain:送她回家",
		"xia:送急诊并留下陪诊", "ward:坐到天亮",
	]
	return p

func to_wings() -> Array:
	return [
		"saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕",
		"ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。",
		"class:陪知夏提交霸凌记录，安排返校",
	]

func _init():
	t = Kit.new()
	print("======== Day 5 专项测试 ========")
	test_main_flow()
	test_saw_three_choices()
	test_ji_three_branches()
	test_death_14_15()
	test_progress_gating()
	test_school_help_without_evidence()
	test_lin_call_requirement()
	test_day3_frank_requirement()
	test_day5_semantics()
	test_corruption_escape()
	test_retry_landings()
	print("")
	print("======== Day 5 测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

# 主线：电锯会议室 -> 餐桌蒙眼 -> 第十席 -> 长廊赔偿 -> 护女 -> 厨房来电 -> 封镜 -> Day6
func test_main_flow():
	t.fresh()
	t.run(to_saw())
	t.check(t.s.id == "saw" and t.s.day == 5, "暴雨线走完进入 Day5 的 saw(day=5)")
	t.run(["saw:随组出发"])
	t.check(t.s.id == "shoot", "会议室电锯后进入血色餐桌 shoot")
	t.check(not t.s.film_saved() and progress() == 2, "成片未保存时进度停在 2/4")
	t.run(["shoot:喊卡，保存成片"])
	t.check(t.s.film_saved() and progress() == 3, "保存成片后进度 3/4")
	t.run(["film:核对伤痕"])
	t.check(t.s.id == "ji" and t.s.tenth_seat_checked(), "第十席回放核对后进入长廊")
	t.run(["ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。"])
	t.check(t.s.ji_amends() and "纪绯" in t.s.allies(), "签署赔偿承诺后纪绯和解")
	t.run(["class:陪知夏提交霸凌记录，安排返校"])
	t.check(t.s.school_help() and "许清欢" in t.s.allies(), "取证+护女后许清欢和解")
	t.run(["wings:我手上有油，你帮我接一下。"])
	t.check(t.s.lin_call(), "厨房来电由林微接听(linCall)")
	t.run(["cloth:拿起黑布"])
	t.check(t.s.id == "seal", "取布后进入午夜封镜机制")
	t.run(["seal:冲上二楼"])
	t.check(t.s.mirrors_sealed() and t.s.id == "studio", "五镜封完后进入画室异化镜")
	t.run(["studio:天亮"])
	t.check(t.s.id == "team" and t.s.day == 6, "画室警告后跨入 Day6 的 team")
	t.summary("Day5-主线：电锯/餐桌/长廊/护女/来电/封镜")

# saw 三分支：无视 / 回消息 / 躲到沈曼身后（逃避 +15 腐蚀）
func test_saw_three_choices():
	t.fresh()
	t.run(to_saw())
	t.run(["saw:随组出发"])
	t.check(not t.s.ji_replied() and not t.s.ji_escaped(), "随组出发不设回复/逃避标记")
	t.check(t.s.corruption() == 0, "随组出发腐蚀 0")
	t.fresh()
	t.run(to_saw())
	t.run(["saw:先回一句：我马上过去"])
	t.check(t.s.ji_replied() and not t.s.ji_escaped(), "先回消息只设 jiReply，不算和解")
	t.check(t.s.corruption() == 0, "回消息不增加腐蚀")
	t.fresh()
	t.run(to_saw())
	t.run(["saw:把手机反扣，躲到沈曼身后"])
	t.check(t.s.ji_escaped() and not t.s.ji_replied(), "躲到沈曼身后记 escape")
	t.check(t.s.corruption() == 15, "Day5 逃避纪绯腐蚀 +15")
	t.summary("Day5-会议室三分支")

# ji 三分支：赔偿 / 逃开 / 先认债再赔偿（后者与赔偿同属 jiAmends）
func test_ji_three_branches():
	t.fresh()
	t.run(to_saw())
	t.run(to_wings())
	t.check(t.s.ji_amends() and not t.s.ji_escaped(), "交还凭证并签署承诺 -> jiAmends")
	t.fresh()
	t.run(to_saw())
	t.run(["saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕", "ji:逃开"])
	t.check(t.s.ji_escaped() and not t.s.ji_amends(), "长廊逃开 -> 逃避标记，未和解")
	t.fresh()
	t.run(to_saw())
	t.run(["saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕",
		"ji:先认下原主的债，再把凭证与赔偿一起递上"])
	t.check(t.s.ji_amends(), "先认债再赔偿同样写 jiAmends")
	t.check(t.s.id == "class", "长廊第三分支同样进入校园门口")
	t.summary("Day5-纪绯长廊三分支")

# 死法 14/15：由 game 层 QTE 触发，状态机负责写画稿与 retry 落点
func test_death_14_15():
	t.fresh()
	t.s.finish(14)
	t.expect_result(14, "死法14 最后的晚餐（十等分）")
	t.check(t.s.retry == "shoot", "14 retry 回餐桌蒙眼前(shoot)")
	t.check(14 in t.s.meta.cards, "死法14 画稿登记")
	t.fresh()
	t.s.finish(15)
	t.expect_result(15, "死法15 碎镜剥皮")
	t.check(t.s.retry == "cloth", "15 retry 回取布前(cloth)")
	t.check(15 in t.s.meta.cards, "死法15 画稿登记")
	t.summary("Day5-死法14/15与retry")

# 成片进度严格由 shoot 的保存动作推进，p4 属 Day6
func test_progress_gating():
	t.fresh()
	t.check(progress() == 0, "初始作品进度 0/4")
	t.run(to_saw())
	t.check(progress() == 2, "Day3 收稿后进度 2/4")
	t.run(["saw:随组出发", "shoot:喊卡，保存成片"])
	t.check(progress() == 3 and not "p4" in t.s.f, "保存成片后恰好 3/4")
	t.s.f["p4"] = true
	t.check(progress() == 4, "Day6 母带确认后进度 4/4")
	t.summary("Day5-成片进度门槛")

# 未取得 U 盘仍能护女：schoolHelp 与平反证据解耦
func test_school_help_without_evidence():
	t.fresh()
	t.run(to_saw_no_evidence())
	t.check(t.s.evidence_skipped() and not t.s.evidence_found(), "已确认放弃取证")
	t.run(to_wings())
	t.check(t.s.school_help(), "未取证仍可陪知夏提交霸凌记录")
	t.check("许清欢" not in t.s.allies(), "未取证时许清欢不计入和解")
	t.summary("Day5-无证据护女")

# 林微和解必须取 Day5 的 linCall，不能复用 Day2 尾随进入 call 节点的标记
func test_lin_call_requirement():
	t.fresh()
	t.run(to_saw())
	t.run(to_wings())
	t.run(["wings:我手上有油，你帮我接一下。"])
	t.check(not "call" in t.s.f and t.s.lin_call(), "解析器已剥离 Day2 尾随的 call 污染，厨房接听专写 linCall")
	t.s.f["paid"] = true
	t.check("林微" in t.s.allies(), "还清债务且完成全部前置 -> 林微和解")
	t.fresh()
	t.run(to_saw())
	t.run(to_wings())
	var idx := t.edge_idx("wings", "自己接")
	t.s.choose(idx)
	t.check(not "call" in t.s.f and not t.s.lin_call(), "自己接电话时既无 Day2 污染也无 linCall")
	t.s.f["paid"] = true
	t.check("林微" not in t.s.allies(), "缺 linCall 时林微未和解（Day2 call 不顶替）")
	t.summary("Day5-linCall 语义隔离")

# Day3 厨房坦诚是林微和解前置，撒谎路线不写入 frank
func test_day3_frank_requirement():
	t.fresh()
	t.s.go("kitchen")
	t.s.choose(t.edge_idx("kitchen", "有把握才救。为了家人，我愿舍弃一切。"))
	t.check(t.s.day3_frank(), "厨房坦诚写 frank")
	t.fresh()
	t.s.go("kitchen")
	t.s.choose(t.edge_idx("kitchen", "否认救人"))
	t.expect_result(9, "厨房撒谎触发死法09")
	t.check(not t.s.day3_frank(), "撒谎路线不写 frank")
	t.summary("Day5-Day3厨房坦诚前置")

# Day5 语义 helper 初始态
func test_day5_semantics():
	t.fresh()
	t.check(not t.s.ji_amends() and not t.s.ji_escaped() and not t.s.ji_replied(), "纪绯三态初始为假")
	t.check(not t.s.film_saved() and not t.s.tenth_seat_checked(), "成片/第十席初始为假")
	t.check(not t.s.school_help() and not t.s.lin_call() and not t.s.mirrors_sealed(), "护女/来电/封镜初始为假")
	t.check(not t.s.day3_frank(), "厨房坦诚初始为假")
	t.summary("Day5-语义判定初始态")

# Day5 逃避纪绯 +15 腐蚀，与其他日来源叠加
func test_corruption_escape():
	t.fresh()
	t.check(t.s.corruption() == 0, "初始腐蚀 0")
	t.s.f["escape"] = true
	t.check(t.s.corruption() == 15, "escape 单源腐蚀 15")
	t.summary("Day5-腐蚀来源")

# 两种显式 retry 落点集中校验
func test_retry_landings():
	var expect := {14: "shoot", 15: "cloth"}
	var checked := 0
	for code in expect:
		t.fresh()
		t.s.finish(code)
		t.check(t.s.retry == expect[code], "死法%d retry=%s" % [code, expect[code]])
		checked += 1
	t.check(checked == 2, "2 种 Day5 显式死法 retry 校验")
	t.summary("Day5-retry落点")
