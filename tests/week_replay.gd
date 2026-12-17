extends SceneTree
# ---------------------------------------------------------------------------
# 连续七天端到端整体节奏回放：真实渲染场景 + InputEventKey 注入，从标题「新的轮回」
# 一路打通 Day1–Day7 基准路线（所有 QTE 由真实按键完成），逐帧记录节奏数据。
# 覆盖文档 7.1/7.3：追杀后安全区、暂停冻结计时、限时禁用手机、辅助 1.5 倍与
# 长按替代连击、跨日回溯、强退重启、零死亡 6 人破镜重生与单张结果页。
# 运行：Godot_v4.8-stable_win64_console.exe --path . --script tests/week_replay.gd
# 产物：dist/week_replay/*.png + dist/week_replay_report.txt
# ---------------------------------------------------------------------------
const DT = 1.0 / 60.0
const OUT_DIR = "res://dist/week_replay/"
const REPORT = "res://dist/week_replay_report.txt"
const SPOTS = [440, 856, 1302, 1750, 2225]

var g
var logs: Array[String] = []
var fails = 0
var n = 0
var route = {}
var days_seen = []
var day_nodes = {}
var day_frames = {}
var screen_frames = {}
var action_frames = {}
var letters = 0
var edge_labels = 0
var total_frames = 0
var safe_zones = 0
var interactions = 0
var qte_time = {}
var seen_nodes = {}
var paused_checked = false
var phone_block_checked = false
var resume_checked = false
var day_first_shot = {}
var transitions = []
var last_screen = ""

func _init():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var memory = ProjectSettings.globalize_path("user://week_replay.dat")
	if FileAccess.file_exists(memory):
		DirAccess.remove_absolute(memory)
	if FileAccess.file_exists(memory + ".bak"):
		DirAccess.remove_absolute(memory + ".bak")
	g = Node2D.new()
	g.set_script(preload("res://core/game.gd"))
	g.s.path = "user://week_replay.dat"
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.s.meta.quiet = true
	g.s.meta.assist = false
	g.s.meta.still = false
	route = build_route()
	await play_week()
	await check_pacing_rules()
	await check_assist_and_restart()
	write_report()
	print("WEEK REPLAY: %d checks, %d failures" % [n, fails])
	quit(1 if fails > 0 else 0)

func rec(label: String, ok: bool, detail: String):
	n += 1
	if not ok:
		fails += 1
	logs.append("%s %02d %-28s | %s" % ["FAIL" if not ok else "PASS", n, label, detail])

# ---------- 输入工具 ----------
func key(k: int, pressed: bool):
	var e = InputEventKey.new()
	e.keycode = k
	e.pressed = pressed
	e.echo = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	g._input(e)

func tap(k: int):
	key(k, true)
	key(k, false)

func step(frames: int):
	for _i in frames:
		g._process(DT)
		total_frames += 1
		var d = g.s.day
		day_frames[d] = day_frames.get(d, 0) + 1
		screen_frames[g.screen] = screen_frames.get(g.screen, 0) + 1
		if g.screen != last_screen:
			transitions.append([g.screen, total_frames])
			last_screen = g.screen
		if g.screen == "action":
			action_frames[d] = action_frames.get(d, 0) + 1

func shot(name_: String):
	step(1)
	await process_frame
	await RenderingServer.frame_post_draw
	var img = get_root().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + name_ + ".png"))

func release_all():
	for k in [KEY_A, KEY_D, KEY_E, KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_SHIFT]:
		key(k, false)

func build_route() -> Dictionary:
	var kit = preload("res://tests/testkit.gd").new()
	var out = {}
	for st in kit.path_true_end():
		var parts = st.split(":", true, 1)
		var id = parts[0]
		var idx = 0
		if parts.size() > 1:
			var edges = g.s.book.nodes[id].edges
			for i in edges.size():
				if edges[i][0] == parts[1]:
					idx = i
					break
		out[id] = idx
	return out

# ---------- 七天连续操作 ----------
func play_week():
	g.title()
	# 标题真实操作：↓ 选到「新的轮回」，回车确认
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	rec("开端_标题真实操作进入", g.screen != "title" and g.s.id == "start", "screen=%s id=%s day=%d" % [g.screen, g.s.id, g.s.day])
	var guard = 0
	while g.s.result == 0 and guard < 400:
		guard += 1
		await on_node()
		if g.screen == "end":
			break
	rec("流程_节点数上限内走完", guard < 400, "驱动步数 %d，已访问节点 %d" % [guard, seen_nodes.size()])
	check_route_result()

func on_node():
	var id = g.s.id
	var d = g.s.day
	if not day_first_shot.has(d):
		day_first_shot[d] = true
		days_seen.append(d)
		await shot("Day%d_%s" % [d, id])
	if not seen_nodes.has(id):
		seen_nodes[id] = true
		day_nodes[d] = day_nodes.get(d, 0) + 1
		letters += g.s.node.line.length()
		for e in g.s.node.edges:
			edge_labels += e[0].length()
	if not id in route:
		rec("流程_偏离基准路线", false, "进入非基准节点 %s / %s" % [id, g.screen])
		g.s.go("start")
		return
	if g.screen == "walk":
		await solve_walk()
	elif g.screen == "talk":
		solve_talk()
	elif g.screen == "phone":
		solve_phone()
	elif g.screen == "action":
		await solve_action()
	elif g.screen == "end":
		return
	else:
		rec("流程_未知屏幕", false, "screen=%s id=%s" % [g.screen, id])
		g.s.go("start")

func solve_walk():
	var goal = float(g.s.node.x)
	var k = KEY_D if g.hero < goal else KEY_A
	key(KEY_SHIFT, true)
	key(k, true)
	var guard = 0
	while absf(g.hero - goal) > 60 and guard < 400 and g.screen == "walk":
		step(1)
		guard += 1
	key(k, false)
	key(KEY_SHIFT, false)
	if g.screen != "walk":
		return
	key(KEY_E, true)
	guard = 0
	while g.screen == "walk" and guard < 90:
		step(1)
		guard += 1
	key(KEY_E, false)
	interactions += 1
	# 追杀后自由停留的安全区：进入 walk 后可停 30 帧，计时不推进、屏幕不变
	if g.screen == "talk":
		return
	if g.screen == "walk":
		var r0 = g.remaining
		step(30)
		if g.screen == "walk" and is_equal_approx(g.remaining, r0):
			safe_zones += 1

func solve_talk():
	var idx = route.get(g.s.id, 0)
	if g.s.node.mode == "":
		tap(KEY_1 + idx)
	else:
		tap(KEY_1)
	interactions += 1

func solve_phone():
	# accounts：依次查看前三个账号后返回，限时机制中不允许用手机做无关调查
	for _i in 2:
		tap(KEY_RIGHT)
	tap(KEY_ESCAPE)
	interactions += 1

func solve_action():
	var m = g.s.node.mode
	var day = g.s.day
	var f0 = total_frames
	var limit0 = g.remaining
	var id0 = g.s.id
	if m in ["dodge", "car"] and not paused_checked:
		await check_pause_freeze(limit0)
	if day > 1 and "phone" in g.s.meta.seen and not phone_block_checked and m not in ["accounts"]:
		check_phone_block()
	match m:
		"drag":
			tap(KEY_E)
		"thank":
			tap(KEY_E)
		"hold":
			key(KEY_SPACE, true)
			step(372)
			key(KEY_SPACE, false)
		"peek":
			move_meter(72, KEY_D)
			step(72)
		"dodge":
			tap(KEY_A)
		"truck":
			tap(KEY_E)
		"guard":
			step(60)
			tap(KEY_E)
			step(78)
			tap(KEY_E)
		"tap":
			for i in 6:
				tap(KEY_E)
				step(20)
		"calm":
			for _i in 3:
				key(KEY_SPACE, true)
				step(120)
				key(KEY_SPACE, false)
				step(120)
		"pin":
			for ch in "0414":
				tap(KEY_0 + int(ch))
		"align":
			move_meter(25, KEY_D if g.meter < 25 else KEY_A)
			tap(KEY_E)
		"mix":
			for target in [25, 75, 35, 60]:
				move_meter(float(target), KEY_D if g.meter < target else KEY_A)
				tap(KEY_E)
		"seal":
			for i in 5:
				move_to(SPOTS[i])
				key(KEY_E, true)
				step(66)
				key(KEY_E, false)
				step(2)
		"soul":
			tap(KEY_A)
			step(24)
			tap(KEY_D)
			step(24)
			tap(KEY_A)
		"rush":
			await solve_rush()
		"voices":
			for _i in g.voices().size():
				tap(KEY_E)
		_:
			rec("流程_未覆盖机制", false, "mode=%s id=%s" % [m, id0])
	var spent = (total_frames - f0) * DT
	qte_time[id0] = [m, spent, limit0]
	interactions += 1
	rec("机制_%s_%s" % [id0, m], g.s.id != id0 or g.s.result != 0, "%s/%s 耗时 %.2fs，起始限时 %.1fs → %s" % [id0, m, spent, limit0, g.s.id])
	if g.screen == "walk":
		var r0 = g.remaining
		step(20)
		if g.screen == "walk" and is_equal_approx(g.remaining, r0):
			safe_zones += 1

func move_to(x: float):
	var k = KEY_D if g.hero < x else KEY_A
	key(k, true)
	var guard = 0
	while absf(g.hero - x) > 8 and guard < 400:
		step(1)
		guard += 1
	key(k, false)
	step(1)

func move_meter(target: float, k: int):
	key(k, true)
	var guard = 0
	while absf(g.meter - target) > 2 and guard < 200:
		step(1)
		guard += 1
	key(k, false)
	step(1)

func solve_rush():
	var stage0_done = false
	key(KEY_D, true)
	for i in 700:
		if i % 15 == 0:
			tap(KEY_SPACE)
		step(1)
		if not stage0_done and g.stage == 0 and absf(g.hero - 1860) < 100:
			key(KEY_D, false)
			wait_freeze()
			key(KEY_E, true)
			step(60)
			key(KEY_E, false)
			if g.stage == 1:
				stage0_done = true
			key(KEY_D, true)
		if stage0_done and absf(g.hero - 2380) < 100:
			key(KEY_D, false)
			wait_freeze()
			key(KEY_E, true)
			step(60)
			key(KEY_E, false)
			break
	key(KEY_D, false)

func wait_freeze():
	var guard = 0
	while g.freeze > 0 and guard < 180:
		step(1)
		guard += 1

# ---------- 文档 7.1 节奏规则 ----------
func check_pause_freeze(limit0: float):
	paused_checked = true
	var before = g.remaining
	tap(KEY_ESCAPE)
	var paused = g.screen == "pause"
	step(60)
	var frozen = is_equal_approx(g.remaining, before)
	await shot("节奏_暂停冻结")
	tap(KEY_ESCAPE)
	rec("节奏_暂停冻结计时", paused and frozen and g.screen == "action", "pause=%s，60 帧内限时 %.2f→%.2f，返回=%s" % [str(paused), before, g.remaining, g.screen])
	# 暂停 60 帧后继续，本机制起始限时不变
	if not is_equal_approx(g.remaining, limit0):
		rec("节奏_暂停不吞时限", false, "%.2f → %.2f" % [limit0, g.remaining])
	else:
		rec("节奏_暂停不吞时限", true, "%.2fs" % limit0)

func check_phone_block():
	phone_block_checked = true
	var before = g.screen
	tap(KEY_P)
	rec("节奏_限时禁用手机", g.screen == before and before == "action", "%s 中按 P → %s" % [before, g.screen])

func check_pacing_rules():
	rec("七天_天数单调递增", days_seen == [1, 2, 3, 4, 5, 6, 7], "到达序列 %s" % str(days_seen))
	var counts = []
	for d in 7:
		counts.append(day_nodes.get(d + 1, 0))
	# Day1 只有 start/light/gap/bed 四个节点（breakfast 起算 Day2），故阈值取 4。
	rec("七天_每日节点覆盖", counts.min() >= 4, "每日节点数 %s" % str(counts))
	var starts = {"start": 1, "breakfast": 2, "draft": 3, "pink": 4, "saw": 5, "team": 6, "debt": 7}
	var ok = true
	for id in starts:
		if not seen_nodes.has(id):
			ok = false
	rec("七天_七个日节点全部抵达", ok, "DAYS 起点=%s" % str(starts.keys()))
	# 追杀后的安全区：每次离开 action 后，下一段非限时屏幕应能自由停留 >=20 帧
	var exits = []
	for i in transitions.size():
		if i > 0 and transitions[i - 1][0] == "action" and transitions[i][0] != "action":
			var end_frame = transitions[i + 1][1] if i + 1 < transitions.size() else total_frames
			exits.append([transitions[i][0], end_frame - transitions[i][1]])
	# 最终结局页不是游玩段，不计入「追杀后安全区」
	var play_exits = exits.filter(func(e): return e[0] != "end")
	var all_free = play_exits.all(func(e): return e[1] >= 20)
	var shortest = play_exits.map(func(e): return e[1]).min() if play_exits.size() else 0
	rec("七天_追杀后有安全区", play_exits.size() >= 10 and all_free, "游玩段 %d 次，最短自由停留 %d 帧，全部段 %s" % [play_exits.size(), shortest, str(exits)])
	# 文字/操作比：用户要求「多操作与交互，不要太多文字和对话」
	var talk_share = float(screen_frames.get("talk", 0)) / maxf(total_frames, 1)
	var density = float(letters + edge_labels) / maxf(total_frames * DT, 1.)
	rec("节奏_对话页占比低", talk_share < .05, "talk 占帧 %.2f%%（<5%%），walk+action 占 %.2f%%" % [talk_share * 100, (screen_frames.get("walk", 0) + screen_frames.get("action", 0)) * 100.0 / total_frames])
	rec("节奏_文字密度短句化", density < 40, "%.1f 字/操作秒（<40）" % density)
	# QTE 硬参数分两类：持续型必须守满，窗口型只要求在上限内完成且窗口值正确
	var sustain = {"bed": [6., .6], "gap": [1., .8], "shoot": [12., 1.]}
	var deadline = {"car": [1.2, 2.2], "bang": [5., .1], "truck": [2., .1], "seal": [90., 1.], "rush": [30., 1.]}
	for id in sustain:
		if qte_time.has(id):
			var q = qte_time[id]
			rec("硬参数_持续_%s" % id, q[1] >= sustain[id][0] - sustain[id][1] and q[1] <= sustain[id][0] + sustain[id][1] + 1., "%s 守满 %.2fs（文档约 %.1fs）" % [q[0], q[1], sustain[id][0]])
	for id in deadline:
		if qte_time.has(id):
			var q = qte_time[id]
			var lim = g.LIMIT.get(q[0], deadline[id][0])
			var c1 = q[1] <= deadline[id][0] + deadline[id][1]
			var c2 = absf(q[2] - lim) < .05  # 机制启动与首次 update_action 同帧，容许 1 帧计时误差
			rec("硬参数_窗口_%s" % id, c1 and c2, "%s %.2fs 内完成（上限 %.1fs），起始限时 %.4f=%.4f，时限内=%s 窗口值=%s" % [q[0], q[1], deadline[id][0], q[2], lim, str(c1), str(c2)])
	var lsum = 0
	for q in qte_time:
		lsum += qte_time[q][1]
	logs.append("      节奏统计：总帧 %d（%.1f 分钟），QTE 实耗 %.1fs，交互 %d 次" % [total_frames, total_frames * DT / 60.0, lsum, interactions])
	logs.append("      文字量：正文 %d 字 + 选项标签 %d 字；平均每天 %.0f 字 / %.1f 秒操作" % [letters, edge_labels, float(letters + edge_labels) / 7.0, total_frames * DT / 7.0])
	var lines = []
	for d in 7:
		lines.append("      Day%d  节点 %2d  操作帧 %4d (%.1fs)  其中限时机制 %4d 帧" % [d + 1, day_nodes.get(d + 1, 0), day_frames.get(d + 1, 0), day_frames.get(d + 1, 0) * DT, action_frames.get(d + 1, 0)])
	logs.append_array(lines)
	logs.append("      屏幕分布：%s" % str(screen_frames))
	await shot("结局_破镜重生")
	rec("七天_已验证暂停与手机禁用", paused_checked and phone_block_checked, "暂停冻结=%s，限时禁手机=%s" % [str(paused_checked), str(phone_block_checked)])

func check_route_result():
	rec("结局_零死亡六人破镜重生", g.s.result == 30 and g.s.allies().size() == 6 and g.s.meta.cards.is_empty(), "result=%d allies=%s cards=%s" % [g.s.result, str(g.s.allies()), str(g.s.meta.cards)])
	rec("结局_单张结果页", g.screen == "end" and g.s.meta.ends == [30] and g.menu() == ["回到某日", "返回标题"], "screen=%s ends=%s menu=%s" % [g.screen, str(g.s.meta.ends), str(g.menu())])
	rec("结局_作品与进度", g.s.master_done() and g.s.mirror_survived() and g.progress() == 4, "母带=%s 破镜存活=%s 进度=%d" % [str(g.s.master_done()), str(g.s.mirror_survived()), g.progress()])

# ---------- 文档 7.1/7.3 辅助、回溯与重启 ----------
func check_assist_and_restart():
	# 1. 操作辅助：限时 1.5 倍 + 长按替代连击（独立从基准改，不冒充通关）
	release_all()
	g.s.meta.assist = true
	g.s.fresh()
	g.s.go("bang")
	g.old_room = ""
	g.enter()
	g.begin()
	g.mechanic()
	var lim = g.remaining
	rec("辅助_限时延长1.5倍", is_equal_approx(lim, 7.5), "bang/tap 起始限时 %.2fs（基础 5.0×1.5）" % lim)
	key(KEY_SPACE, true)
	step(140)
	key(KEY_SPACE, false)
	rec("辅助_长按替代连击", g.s.id == "truck", "长按空格 %.2fs 后 id=%s" % [140 * DT, g.s.id])
	await shot("辅助_长按替代连击")
	# 2. 跨日回溯：日快照齐备，回到第 3 日撤销其后本轮快照、保留永久档案
	g.s.meta.assist = false
	g.s.fresh()
	for id in ["start", "breakfast", "draft", "pink", "saw", "team", "debt"]:
		g.s.go(id)
	g.s.finish(3)
	var days_before = g.s.days.keys()
	var max_day = g.s.meta.day
	var cards_before = g.s.meta.cards.duplicate()
	g.screen = "pause"
	g.return_to = "pause"
	g.handle_menu(g.menu().find("回到某日"))
	var day3 = g.menu().find("第 3 日")
	rec("回溯_日菜单列出已到达日", day3 >= 0 and g.menu().size() == 8, "days=%s menu=%s" % [str(days_before), str(g.menu())])
	g.handle_menu(day3)
	var after = g.s.days.keys()
	rec("回溯_撤销其后本轮快照", g.s.day == 3 and after.max() == 3, "day=%d days=%s" % [g.s.day, str(after)])
	rec("回溯_永久档案保留", g.s.meta.day == max_day and g.s.meta.cards == cards_before, "最高日 %d 画稿 %s" % [g.s.meta.day, str(g.s.meta.cards)])
	# 3. 强退重启：保存后用新 State 恢复，天数/节点/事件标记一致
	g.s.save()
	var reloaded = preload("res://core/state.gd").new()
	reloaded.path = g.s.path
	var ok = reloaded.resume()
	resume_checked = ok and reloaded.id == g.s.id and reloaded.day == g.s.day and reloaded.f == g.s.f
	rec("重启_存档恢复一致", resume_checked, "resume=%s id=%s day=%d flags=%d" % [str(ok), reloaded.id, reloaded.day, reloaded.f.size()])

func write_report():
	var lines = ["==== 连续七天端到端整体节奏回放 ====", "60fps 真实渲染场景，InputEventKey 注入；从标题「新的轮回」连续打通 Day1–Day7 基准路线。", ""]
	for l in logs:
		lines.append(l)
	lines.append("")
	lines.append("总计 %d 项断言，失败 %d 项。" % [n, fails])
	var f = FileAccess.open(ProjectSettings.globalize_path(REPORT), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
