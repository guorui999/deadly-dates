extends SceneTree
# Day 3 专项测试：工位午睡陷阱、杂物室连环机关、古镜女鬼、货车救人、玄关修罗场、厨房拷问。
# 覆盖：主线流转 / 6 种死法(06,07,08,09,22,23) / rack 三分支(留体面/揭穿/勒索) /
#       货车双路线隔离(救人 vs 袖手旁观) / 状态机 Day3 语义判定 / retry 落点 / 执念与腐蚀。
# 运行：Godot --headless --path . --script tests/day3_suite.gd
const Kit = preload("res://tests/testkit.gd")

var t: Kit

# 从 start 走到 Day3 的 draft 节点（Day1+Day2 全安全选择，含救猫/护女）。
func to_draft() -> Array:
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
	]

# 从 draft 走到 rack（正确拆解杂物室机关）。
func draft_to_rack() -> Array:
	return ["draft:起身去清杂物", "paper:蹲下查看彩带", "broom:拿扫把"]

# 从 rack 走完 Day3 到 medicine（救人线，留体面）。
func rack_to_medicine() -> Array:
	return ["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去", "door:坦白救人经过，当面划清界限",
		"kitchen:有把握才救。为了家人，我愿舍弃一切。", "medicine:闭上眼睛"]

func _init():
	t = Kit.new()
	print("======== Day 3 专项测试 ========")
	test_main_flow()
	test_death_06_nap()
	test_death_07_paper()
	test_death_08_mirror()
	test_death_22_lift()
	test_death_23_door()
	test_death_09_kitchen()
	test_rack_three_branches()
	test_rescue_line_isolation()
	test_day3_semantics()
	test_retry_landings()
	test_obsession_corruption()
	print("")
	print("======== Day 3 测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

# 主线：draft → 杂物室 → 古镜 → 货车救人 → 玄关坦白 → 厨房坦诚 → 医药箱 → Day4
func test_main_flow():
	t.fresh()
	t.run(to_draft())
	t.check(t.s.id == "draft" and t.s.day == 3, "进入 Day3 的 draft 节点(day=3)")
	t.expect_flag("p2", false, "draft 尚未收稿时无 p2")
	t.run(draft_to_rack())
	t.check(t.s.id == "rack", "机关拆解后到达 rack")
	t.expect_flag("p2", true, "收稿写入 p2(进度2/4)")
	t.run(rack_to_medicine())
	t.check(t.s.su_tang_saved(), "su_tang_saved() 为真(货车扑过去)")
	t.check(t.s.shen_discreet(), "shen_discreet() 为真(替沈曼留体面)")
	t.check(t.s.day3_rescue_line() == "rescue", "day3_rescue_line()=rescue(救人线)")
	t.check(t.s.id == "pink", "-medicine 后进入 Day4 的 pink 节点")
	t.check(t.s.day == 4, "跨入 Day4(day=4)")
	t.summary("Day3-主线：收稿/机关/古镜/救人/玄关/厨房")

# 死法 06：工位趴桌午睡 -> 回 draft
func test_death_06_nap():
	t.fresh()
	t.run(to_draft())
	t.run(["draft:收稿，趴桌午睡"])
	t.expect_result(6, "死法06 工位午睡")
	t.check(t.s.retry == "draft", "06 retry 回 draft(工位前)")
	t.summary("Day3-死法06")

# 死法 07：杂物室直接穿过废纸堆 -> 回 paper
func test_death_07_paper():
	t.fresh()
	t.run(to_draft())
	t.run(["draft:起身去清杂物", "paper:直接穿过"])
	t.expect_result(7, "死法07 废纸堆机关")
	t.check(t.s.retry == "paper", "07 retry 回 paper(机关前)")
	t.summary("Day3-死法07")

# 死法 08：古镜异变拍门 QTE 超时(状态机层直接走 die 边) -> 回 bang
func test_death_08_mirror():
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	# bang 的 tap 失败由 game.gd 的 FAIL 触发；状态机层用 news 之外的路径不可直接触发，
	# 这里验证 retry 映射与画稿登记逻辑（机制层 FAIL={"tap":8} 已在 suite 自检覆盖）。
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边"])
	t.check(t.s.id == "bang", "古镜异变后到达 bang(拍门节点)")
	t.s.finish(8)
	t.expect_result(8, "死法08 镜中替身")
	t.check(t.s.retry == "bang", "08 retry 回 bang(反锁门机关前)")
	t.check(8 in t.s.meta.cards, "08 画稿登记")
	t.summary("Day3-死法08")

# 死法 22：袖手旁观货车 -> news -> lift -> 第三次开门结算 -> 回 truck
func test_death_22_lift():
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:袖手旁观", "news:次日下楼", "lift:第三次开门"])
	t.expect_result(22, "死法22 染血眼镜(独立电梯线)")
	t.check(not t.s.su_tang_saved(), "袖手旁观未设 saved")
	t.check(t.s.day3_rescue_line() == "independent", "day3_rescue_line()=independent(未救人线)")
	t.check(t.s.retry == "truck", "22 retry 回 truck(货车前)")
	t.summary("Day3-死法22")

# 死法 23：玄关含糊推搪 -> 回 door
func test_death_23_door():
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去", "door:含糊推搪"])
	t.expect_result(23, "死法23 玄关失控")
	t.check(t.s.retry == "door", "23 retry 回 door(玄关前)")
	t.summary("Day3-死法23")

# 死法 09：厨房对监控撒谎 -> 回 kitchen
func test_death_09_kitchen():
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去", "door:坦白救人经过，当面划清界限",
		"kitchen:否认救人"])
	t.expect_result(9, "死法09 案板上的肉泥")
	t.check(t.s.retry == "kitchen", "09 retry 回 kitchen(厨房拷问前)")
	t.summary("Day3-死法09")

# rack 三分支：留体面(discreet) / 公开揭穿(shenConfronted) / 借机勒索(extort)
func test_rack_three_branches():
	# 分支1：留体面
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面"])
	t.check(t.s.shen_discreet(), "rack-留体面 设置 discreet")
	t.check(not t.s.shen_confronted() and not t.s.extorted(), "rack-留体面 不设揭穿/勒索")
	# 分支2：公开揭穿
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:公开揭穿"])
	t.check(t.s.shen_confronted(), "rack-公开揭穿 设置 shenConfronted(彻底交恶)")
	t.check(not t.s.shen_discreet(), "rack-公开揭穿 不设 discreet(沈曼未和解铺垫)")
	# 分支3：借机勒索
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:借机勒索"])
	t.check(t.s.extorted(), "rack-借机勒索 设置 extort")
	t.check(t.s.corruption() >= 20, "勒索使灵魂腐蚀 >= 20")
	t.summary("Day3-rack三分支语义")

# 货车双路线隔离：救人线进 door/kitchen；未救人线进 news/lift，两条状态不串
func test_rescue_line_isolation():
	# 救人线：saved 为真，不经过 news/lift
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出", "truck:扑过去"])
	t.check(t.s.id == "door", "救人后进入 door(玄关)，跳过独立线")
	t.check(t.s.su_tang_saved() and t.s.day3_rescue_line() == "rescue", "救人线状态正确")
	# 未救人线：无 saved，走 news/lift 结算 22，不出现 door/kitchen
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出",
		"truck:袖手旁观", "news:次日下楼"])
	t.check(t.s.id == "lift", "未救人后进入 lift(独立电梯线)，跳过玄关/厨房")
	t.check(not t.s.su_tang_saved() and t.s.day3_rescue_line() == "independent", "未救人线状态正确")
	t.summary("Day3-货车双路线隔离")

# Day3 语义判定函数完整覆盖
func test_day3_semantics():
	t.fresh()
	t.check(not t.s.su_tang_saved() and not t.s.shen_discreet() and not t.s.shen_confronted() and not t.s.extorted(), "初始 Day3 标记全为假")
	t.check(t.s.day3_rescue_line() == "independent", "初始默认未救人线")
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出", "truck:扑过去"])
	t.check(t.s.su_tang_saved(), "su_tang_saved 语义:救人后为真")
	t.check(t.s.shen_discreet(), "shen_discreet 语义:留体面后为真")
	t.summary("Day3-语义判定")

# 6 种死法 retry 落点集中校验
func test_retry_landings():
	var expect={6:"draft",7:"paper",8:"bang",9:"kitchen",22:"truck",23:"door"}
	var checked=0
	for code in expect:
		t.fresh()
		t.s.finish(code)
		var ok = t.s.retry == expect[code]
		t.check(ok, "死法%d retry=%s" % [code, expect[code]])
		checked+=1
	t.check(checked==6, "6 种 Day3 死法 retry 全部校验")
	t.summary("Day3-retry落点")

# 执念/腐蚀：救猫+救人 影响执念；勒索/回避影响腐蚀
func test_obsession_corruption():
	t.fresh()
	var base=t.s.obsession()
	t.check(base==20, "初始执念=20")
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:借机勒索"])
	t.check(t.s.extorted() and t.s.corruption()>=20, "勒索后腐蚀计入 +20")
	# 救人后执念 +55（含救猫 +5）
	t.fresh()
	t.run(to_draft())
	t.run(draft_to_rack())
	t.run(["rack:拦住苏棠，替她留体面", "mirror:跑回门边", "bang:推门逃出", "truck:扑过去"])
	t.check(t.s.obsession() >= 80, "救猫(+5)+救人(+55) 执念>=80(极端病娇占有)")
	t.summary("Day3-执念与腐蚀")
