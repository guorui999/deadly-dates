extends RefCounted
# 状态机测试工具：驱动 State 沿指定路径走查，断言结局/死法/和解/标记。
# 路径 DSL：每条路线是一系列 "节点名" 或 "节点名:边索引"。
#   - "节点名" 表示在该节点选择第 0 条边（默认安全/主线边）。
#   - "节点名:边索引" 表示选择第 index 条边（0 起）。
# 测试器逐节点调用 choose(i)，直到 result != 0（死亡或结局）或走完路径。

const State = preload("res://core/state.gd")
const LABELS = State.LABELS  # {16,17,18,27,28,29,30}

var s: State
var log = []
var failures = 0
var checks = 0

func fresh():
	s = State.new()
	s.fresh()

# 根据边标签（label 精确匹配）返回边索引；找不到返回 -1
func edge_idx(id: String, label: String) -> int:
	var n = s.book.nodes[id]
	for i in n.edges.size():
		if n.edges[i][0] == label:
			return i
	return -1

# 路径执行：steps 是 "节点" 或 "节点:标签" 或 "节点#索引"
# 用标签更稳，但某些边标签含特殊字符，所以也支持 # 索引。
func run(steps: Array) -> void:
	for step in steps:
		if s.result != 0:
			return
		var id = step
		var idx = 0
		if ":" in step:
			var p = step.split(":")
			id = p[0]
			idx = edge_idx(id, p[1])
		elif "#" in step:
			var p = step.split("#")
			id = p[0]
			idx = int(p[1])
		if id != s.id:
			# 允许路径经过的节点与当前节点不一致时用 go() 强制跳转（仅测试用）
			push_warning("路径节点不匹配：期望 %s，实际 %s" % [id, s.id])
			s.go(id)
		var n = s.book.nodes[id]
		if idx < 0 or idx >= n.edges.size():
			push_warning("边索引越界：%s 的 %d" % [id, idx])
			return
		s.choose(idx)

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		log.append("FAIL  " + msg)
	else:
		log.append("PASS  " + msg)

func expect_result(expected: int, msg: String) -> void:
	check(s.result == expected, "%s：期望 result=%d，实际 %d" % [msg, expected, s.result])

func expect_flag(flag: String, present: bool, msg: String) -> void:
	check((flag in s.f) == present, "%s：flag '%s' 期望 %s" % [msg, flag, "存在" if present else "不存在"])

func expect_ally(name: String, present: bool, msg: String) -> void:
	check((name in s.allies()) == present, "%s：和解 '%s' 期望 %s" % [msg, name, "是" if present else "否"])

func summary(title: String) -> void:
	print("")
	print("==== %s ====" % title)
	var pass_count = 0
	var total = 0
	for line in log:
		print("  " + line)
		if line.begins_with("PASS"):
			pass_count += 1
		total += 1
	print("  [%d/%d 通过]" % [pass_count, total])
	log = []
	checks = 0

# 基准全和解路线（Day1 -> Day7 终局，全部正确选择，最终破镜重生）
func path_true_end() -> Array:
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
		"kitchen:有把握才救。为了家人，我愿舍弃一切。",
		"medicine:闭上眼睛", "pink:放下杯子，趁午休查看电脑",
		"plan:当面拒绝这间没有门的房间",
		"fruit:独自送沈曼回家", "tea:自己去倒温水", "pool:留在沙发旁",
		"wine:用纸巾擦净", "foyer:承认利欲熏心", "stay:鞠躬告辞",
		"school:拿钥匙去档案室", "cabinet:414", "usb:保持距离，交给她",
		"rain:送她回家", "xia:送急诊并留下陪诊", "ward:坐到天亮",
		"saw:随组出发", "shoot:喊卡，保存成片", "film:核对伤痕",
		"ji:交还凭证，签赔偿承诺。她卸下妆，用本名签收。",
		"class:陪知夏提交霸凌记录，安排返校",
		"wings:我手上有油，你帮我接一下。",
		"cloth:拿起黑布", "seal:冲上二楼", "studio:天亮",
		"team:带上整个组",
		"collar:抓起手镜：拿走这张脸，你也只是普通人。",
		"record:录制四段母带", "mix:保存母带",
		"listen:走出办公室", "flyer:护住照片，循地址去旅馆",
		"debt:签字卖房，还清七十二万", "move:等电话",
		"gu:告诉她：是我离开了病房，你没做错任何事。",
		"whisper:走入长廊", "chair:抓住锁链",
		"soul:打碎残影", "rush:击碎真相之镜",
	]
