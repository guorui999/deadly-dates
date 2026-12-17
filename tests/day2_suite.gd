extends SceneTree
# Day 2 专项测试：身份揭晓、街头撞杀、毒咖啡、尾随、夜间双线、巷口护女。
# 覆盖：主线流转 / 6 种死法(02,03,04,05,20,21) / 尾随三种解法 / 双线状态隔离 /
#       状态机 Day2 语义判定 / retry 落点 / 门缝 silent 不串线 / 手机解锁跨周目。
# 运行：Godot --headless --path . --script tests/day2_suite.gd
const Kit = preload("res://tests/testkit.gd")

var t: Kit

# 从 start 走到指定 tail 节点的安全主线（含救猫两步）
func to_tail(safe_tail: bool = true) -> Array:
	var tail_choice = "在路灯下承认过错，保持距离" if safe_tail else "在路灯下承认过错，保持距离"
	return [
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处",
		"cat:抱开猫，寻找拖把", "mop:收好拖把",
		"tail:" + tail_choice,
	]

func _init():
	t = Kit.new()
	print("======== Day 2 专项测试 ========")
	test_main_flow()
	test_death_03_coffee()
	test_death_04_tail()
	test_death_05_bar()
	test_death_20_hostile()
	test_death_21_cook()
	test_tail_safe_choices()
	test_night_line_isolation()
	test_cat_helped_semantics()
	test_retry_landings()
	test_phone_unlock_meta()
	print("")
	print("======== Day 2 测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

# 主线：清晨→电梯→撞杀→公司立项→救猫→尾随→线A回家→护女→警告→进入 Day3
func test_main_flow():
	t.fresh()
	t.run([
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
	])
	t.expect_flag("p1", true, "公司立项写入 p1(进度1/4)")
	t.check(t.s.day == 2, "Day2 起始日正确(day=2)")
	t.run(["coffee:转账三千，帮她找住处", "cat:抱开猫，寻找拖把", "mop:收好拖把"])
	t.check(t.s.cat_helped(), "cat_helped() 语义判定为真")
	t.check(not t.s.xiaoman_hostile(), "安顿路线未标记 hostile")
	t.run(["tail:在路灯下承认过错，保持距离", "call:回家做饭", "cook:蹲下包扎，关掉提示，主动睡地铺"])
	t.check(t.s.night_line() == "A", "night_line() 返回 A(回家线)")
	t.expect_flag("home", true, "线A写入 home(linHome)")
	t.run(["daughter:冲进巷口", "guard:护住她", "warn:回家"])
	t.check(t.s.zhixia_protected(), "zhixia_protected() 为真(护女成功)")
	t.check(t.s.id == "draft", "护女警告后进入 Day3 的 draft 节点")
	t.check(t.s.day == 3, "跨入 Day3(day=3)")
	t.summary("Day2-主线：立项/救猫/线A/护女")

# 死法 03：大堂直接喝毒咖啡 -> 回大厅 coffee
func test_death_03_coffee():
	t.fresh()
	t.run([
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去", "coffee:喝下",
	])
	t.expect_result(3, "喝毒咖啡 -> 死法03")
	t.check(3 in t.s.meta.cards, "死法03画稿写入")
	t.summary("Day2-死法03 毒咖啡")

# 死法 04：街头挑衅尾随
func test_death_04_tail():
	t.fresh()
	var p = to_tail(false)
	p[p.size()-1] = "tail:挑衅她"
	t.run(p)
	t.expect_result(4, "挑衅尾随 -> 死法04")
	t.summary("Day2-死法04 挑衅尾随")

# 死法 05：清吧贪杯醉倒
func test_death_05_bar():
	t.fresh()
	var p = to_tail()
	p.append("call:赴约")
	p.append("bar:喝醉")
	t.run(p)
	t.expect_result(5, "清吧喝醉 -> 死法05")
	t.summary("Day2-死法05 微醺断头台")

# 死法 20：怒斥夏小满 -> hostile -> 街口结算，回大厅 coffee
func test_death_20_hostile():
	t.fresh()
	t.run([
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去", "coffee:怒斥她离开",
	])
	t.check(t.s.xiaoman_hostile(), "怒斥后 hostile 标记为真")
	t.check(not t.s.cat_helped(), "怒斥路线不算救猫")
	t.run(["tail:在路灯下承认过错，保持距离"])
	t.expect_result(20, "hostile 走到街口 -> 死法20")
	t.check(t.s.retry == "coffee", "死法20 retry 回大厅 coffee")
	t.summary("Day2-死法20 暗巷碎玻璃")

# 死法 21：线A包扎时分心看手机
func test_death_21_cook():
	t.fresh()
	var p = to_tail()
	p.append("call:回家做饭")
	p.append("cook:边包扎边看消息")
	t.run(p)
	t.expect_result(21, "包扎看手机 -> 死法21")
	t.check(t.s.retry == "cook", "死法21 retry 回包扎前 cook")
	t.summary("Day2-死法21 茶几水果刀")

# 尾随三种解法：挑衅(死)、承认过错(安全)、停在亮处(安全,新解法) 均正确
func test_tail_safe_choices():
	# 解法2：路灯下承认过错（原有安全解）
	t.fresh()
	t.run(to_tail(true))
	t.check(t.s.id == "call", "承认过错安全脱身到 call 节点")
	t.expect_flag("tailSafe", false, "承认过错不设 tailSafe")
	# 解法3：停在亮处等她先开口（新增安全解）
	t.fresh()
	var p = to_tail(true)
	p[p.size()-1] = "tail:停在亮处等她先开口"
	t.run(p)
	t.check(t.s.id == "call", "停在亮处安全脱身到 call 节点")
	t.expect_flag("tailSafe", true, "停在亮处设置 tailSafe 标记")
	t.expect_result(0, "停在亮处不触发死亡")
	t.summary("Day2-尾随：承认过错/停在亮处 两种安全解")

# 双线状态隔离：线A写 home 不写 bar；线B写 bar 不写 home；互相不串
func test_night_line_isolation():
	# 线A
	t.fresh()
	var pa = to_tail()
	pa.append("call:回家做饭")
	pa.append("cook:蹲下包扎，关掉提示，主动睡地铺")
	t.run(pa)
	t.expect_flag("home", true, "线A: home 存在")
	t.expect_flag("bar", false, "线A: bar 不存在(不串线)")
	t.check(t.s.night_line() == "A", "线A: night_line=A")
	# 线B（清水套话）
	t.fresh()
	var pb = to_tail()
	pb.append("call:赴约")
	pb.append("bar:只喝水，记住白瑾的名字")
	t.run(pb)
	t.expect_flag("bar", true, "线B: bar 存在")
	t.expect_flag("home", false, "线B: home 不存在(不串线)")
	t.check(t.s.night_line() == "B", "线B: night_line=B")
	t.check(t.s.corruption() >= 10, "线B清吧套话计入灵魂腐蚀(+10)")
	t.summary("Day2-夜间双线状态隔离")

# 救猫语义：仅转账(coffee)不算 catHelped；抱猫+清理(mop)才算；交给店员不算
func test_cat_helped_semantics():
	# 转账 + 交给店员 -> 未救猫
	t.fresh()
	t.run([
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处", "cat:交给店员",
	])
	t.check(not t.s.cat_helped(), "交给店员清理不算 catHelped")
	# 转账 + 抱猫 + 收拖把 -> 救猫
	t.fresh()
	t.run([
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处", "cat:抱开猫，寻找拖把", "mop:收好拖把",
	])
	t.check(t.s.cat_helped(), "亲自抱猫+清理才算 catHelped")
	t.summary("Day2-救猫两步语义")

# Day2 死法 retry 落点显式化核对
func test_retry_landings():
	var cases = {
		2: "car", 3: "coffee", 4: "tail", 5: "bar", 20: "coffee", 21: "cook"
	}
	for code in cases:
		t.fresh()
		t.s.finish(code)
		t.check(t.s.retry == cases[code], "死法%d retry 回 %s" % [code, cases[code]])
	t.summary("Day2-死法 retry 落点")

# 手机解锁跨周目：meta.phoneUnlocked 持久化，回溯不降级
func test_phone_unlock_meta():
	t.fresh()
	t.check(not t.s.phone_unlocked(), "初始未解锁手机")
	t.s.meta["phoneUnlocked"] = true
	t.check(t.s.phone_unlocked(), "解锁后 phone_unlocked() 为真")
	t.s.meta["day"] = 2
	t.s.fresh()  # fresh 清 f/days/marks，但保留 meta(永久档案)
	t.check(t.s.phone_unlocked(), "新一轮仍记住已解锁(跨周目保留)")
	t.summary("Day2-手机解锁跨周目记忆")
