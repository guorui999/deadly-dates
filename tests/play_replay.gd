extends SceneTree
# 可玩性回放：验证“操作试玩”关卡可全程靠按键完成，并确认主流程不再使用大对话面板。
# 运行：Godot_v4.8-stable_win64_console.exe --path . --script tests/play_replay.gd

const DT = 1.0 / 60.0
const OUT_DIR = "res://dist/play_replay/"
const REPORT = "res://dist/play_replay_report.txt"

var g
var logs: Array[String] = []
var fails = 0
var n = 0

func _init():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	g = Node2D.new()
	g.set_script(preload("res://core/game.gd"))
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.s.meta.quiet = true

	await test_demo()
	await test_action_ui()

	var f = FileAccess.open(ProjectSettings.globalize_path(REPORT), FileAccess.WRITE)
	var lines = ["==== 可玩性回放 ====", ""]
	for l in logs: lines.append(l)
	lines.append("")
	lines.append("总计 %d 项，失败 %d 项。" % [logs.size(), fails])
	f.store_string("\n".join(lines))
	f.close()
	print("PLAY REPLAY: %d checks, %d failures" % [logs.size(), fails])
	g.free()
	quit(1 if fails > 0 else 0)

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
	for _i in frames: g._process(DT)

func shot(name: String):
	step(1)
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))

func rec(label: String, ok: bool, detail: String):
	n += 1
	if not ok: fails += 1
	logs.append("%s %02d %-24s | %s" % ["FAIL" if not ok else "PASS", n, label, detail])

func move_to(x: float):
	var k = KEY_D if g.demo_hero < x else KEY_A
	key(k, true)
	var guard = 0
	while absf(g.demo_hero - x) > 20 and guard < 400:
		step(1)
		guard += 1
	key(k, false)
	step(1)

func test_demo():
	var was = g.screen
	g.screen = "title"
	var title_menu = g.menu()
	g.screen = was
	rec("demo_标题入口", title_menu.size() > 0 and title_menu[0] == "操作试玩", "menu=%s" % str(title_menu))
	g.demo_start()
	await shot("01_试玩_起点")
	for i in g.demo_targets.size():
		var t = g.demo_targets[i]
		move_to(float(t[0]))
		if t[2] == "hold":
			key(KEY_E, true)
			step(int(float(t[3]) * 60) + 8)
			key(KEY_E, false)
		elif t[2] == "tap":
			for _j in int(t[3]):
				tap(KEY_E)
				step(2)
		else:
			tap(KEY_A)
		step(2)
		if g.demo_score == 2:
			await shot("02_试玩_完成2")
	await shot("03_试玩_结算")
	rec("demo_五目标完成", g.screen == "demo_end" and g.demo_score == 5, "screen=%s score=%d t=%.1f" % [g.screen, g.demo_score, g.demo_t])
	rec("demo_无对话面板", g.screen != "talk", "screen=%s" % g.screen)

func test_action_ui():
	g.s.fresh()
	g.s.go("coffee")
	g.old_room = ""
	g.enter()
	g.begin()
	step(1)
	await shot("04_主流程_场景行动页")
	rec("行动页非对话面板", g.screen == "talk" and not g.art.talkMode, "screen=%s talkMode=%s" % [g.screen, str(g.art.talkMode)])
	tap(KEY_3)
	rec("数字键快捷行动", g.s.id == "cat", "id=%s" % g.s.id)
