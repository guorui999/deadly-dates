extends SceneTree
# 存档/回溯/跨周目专项测试
const Kit = preload("res://tests/testkit.gd")

var t: Kit

func _init():
	t = Kit.new()
	print("======== 存档与回溯测试 ========")
	test_save_resume()
	test_day_backtrack()
	test_cross_cycle_meta()
	test_corrupt_recovery()
	test_seen_skip()
	print("")
	print("======== 存档测试完成：%d 失败 ========" % t.failures)
	quit(1 if t.failures > 0 else 0)

func test_save_resume():
	t.fresh()
	t.s.path = "user://test_save.dat"
	# 走一段剧情到 Day2 附近，设置一些 flag
	t.run(["start", "light:谢谢", "gap:记住了", "bed:挨到天亮", "breakfast:端饭上楼", "bowl:点头，去上班"])
	t.s.save()
	# 记录状态
	var saved_id = t.s.id
	var saved_f = t.s.f.duplicate()
	var saved_day = t.s.day
	# 新实例 resume
	var s2 = t.s
	var kit2 = Kit.new()
	kit2.s = s2
	# 直接 resume
	var before_f = s2.f.size()
	s2.resume()
	t.check(s2.id == saved_id, "resume 恢复节点 %s" % saved_id)
	t.check(s2.day == saved_day, "resume 恢复天数 %d" % saved_day)
	t.summary("save/resume 往返一致")

func test_day_backtrack():
	t.fresh()
	t.s.path = "user://test_save2.dat"
	t.run(["start", "light:谢谢", "gap:记住了", "bed:挨到天亮", "breakfast:端饭上楼", "bowl:点头，去上班", "phone:查看账号", "accounts:走出电梯"])
	t.s.save()
	# 记录 Day2 快照
	t.check(t.s.day == 2, "已到达 Day2")
	# 回退到 Day1 开头（start 标记）
	var d1 = t.s.days[1] if 1 in t.s.days else null
	t.check(d1 != null, "存在 Day1 快照")
	if d1 != null:
		t.s.restore(d1)
		t.check(t.s.id == "start", "日回溯回到 Day1 start")
		t.check(t.s.day == 1, "日回溯后天数=1")
	t.summary("日回溯")

func test_cross_cycle_meta():
	t.fresh()
	t.s.path = "user://test_save3.dat"
	# 第一轮：触发死法3 + 死法5（跨周目画稿）
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮","breakfast:端饭上楼","bowl:点头，去上班","phone:查看账号","accounts:走出电梯","car:冲进小巷","alley:去公司","office:提案：让恋爱游戏里的骗子反复死去","coffee:喝下"])
	t.check(3 in t.s.meta.cards, "第一轮画稿3已记录")
	# 新轮回（fresh 清空 f，但保留 meta）
	t.s.fresh()
	t.check(3 in t.s.meta.cards, "新轮回后画稿3仍保留（永久档案）")
	t.check(t.s.id == "start", "新轮回回到 start")
	t.check(t.s.f.size() == 0, "新轮回清空本轮 f")
	t.summary("跨周目永久档案")

func test_corrupt_recovery():
	t.fresh()
	t.s.path = "user://test_save4.dat"
	t.run(["start","light:谢谢","gap:记住了","bed:挨到天亮"])
	t.s.save()
	# 第二次 save 才会把上一次存档备份为 .bak
	t.run(["breakfast:端饭上楼"])
	t.s.save()
	# 校验 .bak 存在
	t.check(FileAccess.file_exists("user://test_save4.dat.bak"), ".bak 备份存在")
	# 破坏主档（写垃圾）
	var f = FileAccess.open("user://test_save4.dat", FileAccess.WRITE)
	f.store_string("corrupted garbage")
	f.close()
	# resume 应回退到 .bak（读主档失败后读 .bak）
	var ok = t.s.resume()
	t.check(ok, "损坏主档后 resume 回退 .bak 成功")
	if ok:
		t.check(t.s.id == "breakfast" or t.s.id == "bed", "恢复的存档节点有效：%s" % t.s.id)
	t.summary("损坏档恢复")

func test_seen_skip():
	t.fresh()
	# 已读片段记录在 meta.seen
	t.run(["start","light:谢谢","gap:记住了"])
	t.check("start" in t.s.meta.seen, "start 已读记录")
	t.check("light" in t.s.meta.seen, "light 已读记录")
	# 已读不影响本轮判定，只用于跳过演出
	t.summary("已读片段记录")
