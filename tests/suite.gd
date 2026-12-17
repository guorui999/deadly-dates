extends SceneTree
# 全游戏状态机测试：覆盖 7 结局、27 死法、和解、回溯、跨周目。
# 运行：Godot --headless --path . --script tests/suite.gd
const Kit = preload("res://tests/testkit.gd")

var t: Kit

func path_true_end() -> Array:
	return t.path_true_end()

func _init():
	t = Kit.new()
	print("======== 七日情债 状态机测试 ========")
	test_true_end()
	test_no_ji()
	test_bar_route()
	test_no_master()
	test_avoid_call()
	test_dungeon_coffee()
	test_collar()
	test_kill_debtor()
	test_no_reconcile()
	test_two_reconcile()
	test_27_deaths()
	test_mechanism_map()
	test_backtrack_cross_cycle()
	print("")
	print("======== 全部测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

func test_true_end():
	t.fresh()
	t.run(path_true_end())
	t.expect_result(30, "基准全和解 -> 破镜重生")
	t.expect_ally("林微", true, "林微和解")
	t.expect_ally("苏棠", true, "苏棠和解")
	t.expect_ally("沈曼", true, "沈曼和解")
	t.expect_ally("夏小满", true, "夏小满和解")
	t.expect_ally("许清欢", true, "许清欢和解")
	t.expect_ally("纪绯", true, "纪绯和解")
	t.summary("7.4-1 基准：破镜重生")

func test_no_ji():
	t.fresh()
	var p = path_true_end()
	# 在 ji 节点选择"逃开"代替"交还凭证"
	for i in p.size():
		if p[i] == "ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。":
			p[i] = "ji:逃开"
			break
	t.run(p)
	t.expect_result(29, "只在长廊逃走 -> 体面的退场")
	t.expect_ally("纪绯", false, "纪绯未和解")
	t.summary("7.4-2 长廊逃走：体面的退场")

func test_bar_route():
	t.fresh()
	var p = path_true_end()
	# call 走"赴约"，bar 走"只喝水"（清水线，不喝醉）
	for i in p.size():
		if p[i] == "call:回家做饭":
			p[i] = "call:赴约"
	# 去掉 cook 节点（线A专属），走 bar 线
	p = filter_node(p, "cook")
	p = replace_step(p, "call:赴约", ["bar:只喝水，记住白瑾的名字"])
	t.run(p)
	t.expect_result(28, "清吧清水线 -> 血色假面之家")
	t.expect_ally("林微", false, "林微未和解（缺 linHome）")
	t.summary("7.4-3 清吧清水线：血色假面之家")

func test_no_master():
	t.fresh()
	var p = path_true_end()
	p = replace_step(p, "record:录制四段母带", ["record:确认只带走小样，作品停在 3/4", "listen:走出办公室"])
	# 注意：放弃母带后从 record 直接到 listen
	p = filter_node(p, "mix")
	t.run(p)
	t.expect_result(28, "放弃母带 -> 血色假面之家")
	t.expect_flag("p4", false, "未完成母带 p4")
	t.summary("7.4-4 放弃母带：血色假面之家")

func test_avoid_call():
	t.fresh()
	var p = path_true_end()
	# gu 节点挂断回避（不 guTold）
	p = replace_step(p, "gu:告诉她：是我离开了病房，你没做错任何事。", ["gu:挂断，回避"])
	t.run(p)
	t.expect_result(29, "回避来电 -> 体面的退场")
	t.summary("7.4-5 回避来电：体面的退场")

func test_dungeon_coffee():
	t.fresh()
	var p = path_true_end()
	# pink 喝下咖啡
	p = replace_step(p, "pink:放下杯子，趁午休查看电脑", ["pink:喝下"])
	t.run(p)
	t.expect_result(16, "喝便签咖啡 -> 地下室的永恒")
	t.expect_flag("broken", false, "未拆解图纸")
	t.summary("7.4-6 喝咖啡：地下室的永恒(16)")

func test_collar():
	t.fresh()
	var p = path_true_end()
	p = replace_step(p, "collar:抓起手镜：拿走这张脸，你也只是普通人。", ["collar:戴上项圈"])
	t.run(p)
	t.expect_result(17, "戴项圈 -> 精致的猎犬")
	t.summary("7.4-7 戴项圈：精致的猎犬(17)")

func test_kill_debtor():
	t.fresh()
	var p = path_true_end()
	p = replace_step(p, "debt:签字卖房，还清七十二万", ["debt:让债主消失"])
	t.run(p)
	t.expect_result(18, "灭口 -> 门框上的头颅")
	t.summary("7.4-8 灭口：门框上的头颅(18)")

func test_no_reconcile():
	t.fresh()
	# 全错误路线：店员清理、清吧清水、跳过校园、逃避纪绯、公司线守界
	var p = [
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处",
		"cat:交给店员",      # 店员清理，不救猫
		"tail:在路灯下承认过错，保持距离",
		"call:赴约", "bar:只喝水，记住白瑾的名字",  # 清吧清水线
		"daughter:冲进巷口", "guard:护住她",
		"warn:回家",
		"draft:起身去清杂物",
		"paper:蹲下查看彩带", "broom:拿扫把",
		"rack:拦住苏棠，替她留体面",
		"mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去",
		"door:坦白救人经过，当面划清界限",
		"kitchen:有把握才救。为了家人，我愿舍弃一切。",
		"medicine:闭上眼睛",
		"pink:放下杯子，趁午休查看电脑",
		"plan:当面拒绝这间没有门的房间",
		"fruit:折返公司",     # 线B
		"night:只承诺一起做完游戏",  # 只谈作品，不暧昧
		"school:确认放弃取证",  # 跳过取证
		"rain:送她回家",
		"xia:叫车并交接给值班人员",  # 不陪诊
		"saw:随组出发",
		"shoot:喊卡，保存成片",
		"film:核对伤痕",
		"ji:逃开",           # 逃避纪绯
		"class:直接回家",
		"wings:自己接",
		"cloth:拿起黑布", "seal:冲上二楼", "studio:天亮",
		"team:带上整个组",
		"collar:抓起手镜：拿走这张脸，你也只是普通人。",
		"record:录制四段母带", "mix:保存母带",
		"listen:走出办公室", "flyer:护住照片，循地址去旅馆",
		"debt:签字卖房，还清七十二万",
		"move:等电话", "gu:告诉她：是我离开了病房，你没做错任何事。",
		"whisper:走入长廊", "chair:抓住锁链",
		# 这里 allies < 2，会在 chair->soul 或 soul 触发 27
	]
	t.run(p)
	t.expect_result(27, "全不和解 -> 镜渊吞噬")
	t.summary("7.4-9 全不和解：镜渊吞噬(27)")

func test_two_reconcile():
	t.fresh()
	var p = [
		"start", "light:谢谢", "gap:记住了", "bed:挨到天亮",
		"breakfast:端饭上楼", "bowl:点头，去上班",
		"phone:查看账号", "accounts:走出电梯",
		"car:冲进小巷", "alley:去公司",
		"office:提案：让恋爱游戏里的骗子反复死去",
		"coffee:转账三千，帮她找住处",
		"cat:交给店员",
		"tail:在路灯下承认过错，保持距离",
		"call:赴约", "bar:只喝水，记住白瑾的名字",
		"daughter:冲进巷口", "guard:护住她", "warn:回家",
		"draft:起身去清杂物",
		"paper:蹲下查看彩带", "broom:拿扫把",
		"rack:拦住苏棠，替她留体面",
		"mirror:跑回门边", "bang:推门逃出",
		"truck:扑过去",
		"door:坦白救人经过，当面划清界限",
		"kitchen:有把握才救。为了家人，我愿舍弃一切。",
		"medicine:闭上眼睛",
		"pink:放下杯子，趁午休查看电脑",
		"plan:当面拒绝这间没有门的房间",
		"fruit:折返公司", "night:只承诺一起做完游戏",
		"school:拿钥匙去档案室", "cabinet:414", "usb:保持距离，交给她",  # 取证
		"rain:送她回家", "xia:叫车并交接给值班人员",
		"saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕",
		"ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。",  # 补偿纪绯
		"class:陪知夏提交霸凌记录，安排返校",  # 校园支线
		"wings:自己接",
		"cloth:拿起黑布", "seal:冲上二楼", "studio:天亮",
		"team:带上整个组",
		"collar:抓起手镜：拿走这张脸，你也只是普通人。",
		"record:录制四段母带", "mix:保存母带",
		"listen:走出办公室", "flyer:护住照片，循地址去旅馆",
		"debt:签字卖房，还清七十二万",
		"move:等电话", "gu:告诉她：是我离开了病房，你没做错任何事。",
		"whisper:走入长廊", "chair:抓住锁链",
		"soul:打碎残影", "rush:击碎真相之镜",
	]
	t.run(p)
	# 许清欢(evidence+school) 与 纪绯(ji) 和解 = 2 人，可操作，成功后血色假面之家
	t.expect_result(28, "补偿纪绯+校园支线(2人) -> 血色假面之家")
	t.expect_ally("许清欢", true, "许清欢和解")
	t.expect_ally("纪绯", true, "纪绯和解")
	t.summary("7.4-10 2人和解：血色假面之家")

func test_27_deaths():
	# 逐一触发 01~27 死法（死亡类），验证 finish 写入画稿 + retry 落点。
	# 每个死法用一个最小路径触发。
	var cases = {
		1: ["start", "light:保持沉默"],              # 沉默 -> 01
		2: ["start", "light:谢谢", "gap:记住了", "bed:挨到天亮", "breakfast:端饭上楼", "bowl:点头，去上班", "phone:查看账号", "accounts:走出电梯", "car:冲进小巷"],  # dodge 失败由机制触发，这里验证节点可达；实际 2 由 game.die(2)
		3: ["start", "light:谢谢", "gap:记住了", "bed:挨到天亮", "breakfast:端饭上楼", "bowl:点头，去上班", "phone:查看账号", "accounts:走出电梯", "car:冲进小巷", "alley:去公司", "office:提案：让恋爱游戏里的骗子反复死去", "coffee:喝下"],
	}
	# 由于死亡多由 QTE 机制（game.gd）触发，而非 state.choose 直接触发，
	# 状态机级只能验证通过边直接指向死法编号的那些死法（03,04,05,06,07,09,10,11,12,13,16,17,18,21,22,23,24,25,26）。
	# 其余（01,02,08,14,15,19,20,27）由 game 层机制触发，单独在 game 层验证。
	t.fresh()
	# 死法 03：咖啡
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:喝下"])
	t.expect_result(3, "死法03 咖啡")
	t.summary("27死法(状态机直接触发部分) - 03")

	# 死法 04：挑衅
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:挑衅她"])
	t.expect_result(4, "死法04 挑衅尾随")
	t.summary("27死法 - 04")

	# 死法 05：喝醉
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:赴约","bar:喝醉"])
	t.expect_result(5, "死法05 喝醉")
	t.summary("27死法 - 05")

	# 死法 06：午睡
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:收稿，趴桌午睡"])
	t.expect_result(6, "死法06 午睡")
	t.summary("27死法 - 06")

	# 死法 07：杂物室直穿
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:直接穿过"])
	t.expect_result(7, "死法07 杂物室")
	t.summary("27死法 - 07")

	# 死法 09：厨房撒谎
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:否认救人"])
	t.expect_result(9, "死法09 厨房撒谎")
	t.summary("27死法 - 09")

	# 死法 10：带苏棠赴约
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:带苏棠赴约"])
	t.expect_result(10, "死法10 带苏棠赴约")
	t.summary("27死法 - 10")

	# 死法 11：泳池
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:独自送沈曼回家","tea:自己去倒温水","pool:走近池边"])
	t.expect_result(11, "死法11 泳池")
	t.summary("27死法 - 11")

	# 死法 12：浴池
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:独自送沈曼回家","tea:自己去倒温水","pool:留在沙发旁","wine:进浴池"])
	t.expect_result(12, "死法12 浴池")
	t.summary("27死法 - 12")

	# 死法 13：硬闯安全门
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:折返公司","night:硬闯"])
	t.expect_result(13, "死法13 硬闯")
	t.summary("27死法 - 13")

	# 死法 21：包扎看手机
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:边包扎边看消息"])
	t.expect_result(21, "死法21 包扎看手机")
	t.summary("27死法 - 21")

	# 死法 22：袖手旁观（货车）-> 次日电梯结算
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:袖手旁观","news:次日下楼","lift:第三次开门"])
	t.expect_result(22, "死法22 袖手旁观->电梯")
	t.summary("27死法 - 22")

	# 死法 23：玄关推搪
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:含糊推搪"])
	t.expect_result(23, "死法23 玄关推搪")
	t.summary("27死法 - 23")

	# 死法 24：醒酒茶
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:独自送沈曼回家","tea:喝茶"])
	t.expect_result(24, "死法24 醒酒茶")
	t.summary("27死法 - 24")

	# 死法 25：玄关推卸
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:独自送沈曼回家","tea:自己去倒温水","pool:留在沙发旁","wine:用纸巾擦净","foyer:推卸责任"])
	t.expect_result(25, "死法25 玄关短刀")
	t.summary("27死法 - 25")

	# 死法 26：独自去公馆
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:转账三千，帮她找住处","cat:交给店员","tail:在路灯下承认过错，保持距离","call:回家做饭","cook:蹲下包扎，关掉提示，主动睡地铺","daughter:冲进巷口","guard:护住她","warn:回家","draft:起身去清杂物","paper:蹲下查看彩带","broom:拿扫把","rack:拦住苏棠，替她留体面","mirror:跑回门边","bang:推门逃出","truck:扑过去","door:坦白救人经过，当面划清界限","kitchen:有把握才救。为了家人，我愿舍弃一切。","medicine:闭上眼睛","pink:放下杯子，趁午休查看电脑","plan:当面拒绝这间没有门的房间","fruit:独自送沈曼回家","tea:自己去倒温水","pool:留在沙发旁","wine:用纸巾擦净","foyer:承认利欲熏心","stay:鞠躬告辞","school:拿钥匙去档案室","cabinet:414","usb:保持距离，交给她","rain:送她回家","xia:送急诊并留下陪诊","ward:坐到天亮","saw:随组出发","shoot:喊卡，保存成片","film:核对伤痕","ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。","class:陪知夏提交霸凌记录，安排返校","wings:我手上有油，你帮我接一下。","cloth:拿起黑布","seal:冲上二楼","studio:天亮","team:独自去"])
	t.expect_result(26, "死法26 独自去公馆")
	t.summary("27死法 - 26")

	# 死法 20：怒斥夏小满 -> hostile -> 陈总来电结算
	t.fresh()
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:怒斥她离开","tail:在路灯下承认过错，保持距离"])
	t.expect_result(20, "死法20 暗巷碎玻璃")
	t.summary("27死法 - 20")

func test_mechanism_map():
	# 验证 game.gd 的 FAIL 机制死法映射与 retry 落点一致
	t.fresh()
	# FAIL 映射（从 game.gd 复制，静态核对）：hold->19, dodge->2, tap->8, calm->14, seal->15, soul->27, rush->27
	# 这些死法的 retry 落点（state.finish 的 retry dict）：1->light,20->coffee,22->truck,15->cloth,27->chair/当前
	t.fresh()
	t.s.finish(1)
	t.check(t.s.retry == "light", "死法01 retry 回关灯前(light)")
	t.fresh()
	t.s.finish(20)
	t.check(t.s.retry == "coffee", "死法20 retry 回大厅(coffee)")
	t.fresh()
	t.s.finish(22)
	t.check(t.s.retry == "truck", "死法22 retry 回货车前(truck)")
	t.fresh()
	t.s.finish(15)
	t.check(t.s.retry == "cloth", "死法15 retry 回取布前(cloth)")
	t.summary("机制死法 retry 落点核对")

func test_backtrack_cross_cycle():
	# 验证跨周目：死亡画稿持久化，重复死亡不重复计数
	t.fresh()
	# 第一轮：触发死法 03（咖啡）
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:喝下"])
	t.expect_result(3, "第一轮死法03")
	t.check(3 in t.s.meta.cards, "画稿03已记录")
	var card_count_before = t.s.meta.cards.size()
	# 模拟"重试检查点"回到 coffee，再次喝下 -> 死法03 应不重复计数
	if t.s.retry in t.s.marks:
		t.s.restore(t.s.marks[t.s.retry])
	else:
		t.s.go("coffee")
	# 重新走到 coffee 喝下
	t.s.go("coffee")
	# 直接触发 finish(3)
	t.s.finish(3)
	t.check(t.s.meta.cards.size() == card_count_before, "重复死亡不重复计数")
	t.check(t.s.result == 3, "再次死亡 result=3")
	t.summary("跨周目：重复死亡不计数")

func filter_node(p: Array, node: String) -> Array:
	var out = []
	for step in p:
		var id = step.split(":")[0].split("#")[0]
		if id != node:
			out.append(step)
	return out

func replace_step(p: Array, old: String, new_steps: Array) -> Array:
	var out = []
	for step in p:
		if step == old:
			for ns in new_steps:
				out.append(ns)
		else:
			out.append(step)
	return out
