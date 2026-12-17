extends SceneTree
# QTE 真人手感回放：在真实 Godot 场景中驱动 game.gd 的 _input/_process，
# 按 60fps 固定时间轴注入按键，验证每个机制的判定窗口、失败映射与画面反馈。
# 运行：
#   Godot_v4.8-stable_win64_console.exe --path . --script tests/qte_replay.gd
# 产物：dist/qte_replay/*.png + dist/qte_replay_report.txt

const DT = 1.0 / 60.0
const OUT_DIR = "res://dist/qte_replay/"
const REPORT = "res://dist/qte_replay_report.txt"

var g
var logs: Array[String] = []
var fails = 0
var case_no = 0

func _init():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var memory = ProjectSettings.globalize_path("user://qte_replay.dat")
	if FileAccess.file_exists(memory):
		DirAccess.remove_absolute(memory)

	g = Node2D.new()
	g.set_script(preload("res://core/game.gd"))
	g.s.path = "user://qte_replay.dat"
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.s.meta.assist = false
	g.s.meta.quiet = true
	g.s.meta.still = false

	await case_hold()
	await case_tap()
	await case_dodge()
	await case_truck()
	await case_guard()
	await case_calm()
	await case_seal()
	await case_rush()
	await case_soul()
	await case_mix()
	await case_align()
	await case_peek()
	await case_voices()
	await case_lift()
	await case_thank()
	await case_drag()
	await case_pin()

	write_report()
	print("QTE REPLAY: %d checks, %d failures" % [logs.size(), fails])
	g.free()
	quit(1 if fails > 0 else 0)

# ---------- 场景/输入工具 ----------
func release_all():
	for k in [KEY_A, KEY_D, KEY_E, KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_ENTER]:
		key(k, false)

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

func enter_mode(id: String, flags: Array = []):
	release_all()
	g.s.fresh()
	g.s.meta.assist = false
	g.s.meta.quiet = true
	g.s.meta.still = false
	for fl in flags:
		g.s.f[fl] = true
	g.s.go(id)
	g.old_room = ""
	g.enter()
	if g.screen == "walk":
		g.begin()
	if g.screen == "talk":
		g.choose(0)

func shot(name: String):
	# 输入事件本身不排队重绘；先跑一帧，确保截图反映最新状态。
	step(1)
	await process_frame
	await RenderingServer.frame_post_draw
	var img = get_root().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))

func rec(case: String, ok: bool, detail: String):
	case_no += 1
	if not ok:
		fails += 1
	logs.append("%s %02d %-22s | %s" % ["FAIL" if not ok else "PASS", case_no, case, detail])

func expect_state(case: String, id: String, result: int = -1):
	var ok = g.s.id == id and (result < 0 or g.s.result == result)
	rec(case, ok, "id=%s result=%d screen=%s (expect %s/%d)" % [g.s.id, g.s.result, g.screen, id, result])

func move_to(x: float):
	var k = KEY_D if g.hero < x else KEY_A
	key(k, true)
	var guard = 0
	while absf(g.hero - x) > 8 and guard < 300:
		step(1)
		guard += 1
	key(k, false)
	step(1)

func write_report():
	var lines = ["==== QTE 真人手感回放 ====", "时间轴 60fps，按键由 InputEventKey 注入，画面为真实渲染帧。", ""]
	for l in logs:
		lines.append(l)
	lines.append("")
	lines.append("总计 %d 项，失败 %d 项。" % [logs.size(), fails])
	var f = FileAccess.open(ProjectSettings.globalize_path(REPORT), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()

# ---------- 逐机制回放 ----------
func case_hold():
	enter_mode("bed")
	step(12)
	key(KEY_SPACE, true)
	step(60)
	await shot("01_hold_bar")
	step(420)
	key(KEY_SPACE, false)
	expect_state("hold_长按成功", "breakfast")

	enter_mode("bed")
	step(120)
	expect_state("hold_未按键死亡", "bed", 19)

func case_tap():
	enter_mode("bang")
	for i in 6:
		tap(KEY_E)
		if i == 2:
			await shot("02_tap_3of6")
		step(24)
	expect_state("tap_六连成功", "truck")

	enter_mode("bang")
	step(330)
	expect_state("tap_超时死亡", "bang", 8)

func case_dodge():
	enter_mode("car")
	step(24)
	tap(KEY_A)
	expect_state("dodge_左闪成功", "alley")

	enter_mode("car")
	step(90)
	expect_state("dodge_超时死亡", "car", 2)

func case_truck():
	enter_mode("truck")
	step(36)
	await shot("03_truck_window")
	tap(KEY_E)
	expect_state("truck_扑救成功", "door")
	rec("truck_saved标记", "saved" in g.s.f, "f=%s" % str(g.s.f))

	enter_mode("truck")
	step(150)
	expect_state("truck_等待超时", "news")
	rec("truck_未救人", not ("saved" in g.s.f), "f=%s" % str(g.s.f))

func case_guard():
	enter_mode("guard")
	step(60)
	await shot("04_guard_ring")
	tap(KEY_E)
	step(78)
	tap(KEY_E)
	expect_state("guard_双拍成功", "warn")
	rec("guard_protect标记", "protect" in g.s.f, "f=%s" % str(g.s.f))

	enter_mode("guard")
	tap(KEY_E)
	expect_state("guard_抢拍分支", "warn")
	rec("guard_抢拍无protect", not ("protect" in g.s.f), "f=%s" % str(g.s.f))

func case_calm():
	enter_mode("shoot")
	var cycles = 3
	for _i in cycles:
		key(KEY_SPACE, true)
		step(120)
		await shot("05_calm_low")
		key(KEY_SPACE, false)
		step(120)
	expect_state("calm_稳态成功", "film")
	rec("calm_p3标记", "p3" in g.s.f, "f=%s" % str(g.s.f))

	enter_mode("shoot")
	step(300)
	expect_state("calm_越界死亡", "shoot", 14)

func case_seal():
	enter_mode("seal")
	var spots = [440, 856, 1302, 1750, 2225]
	for i in 5:
		move_to(spots[i])
		key(KEY_E, true)
		step(66)
		if i == 2:
			await shot("06_seal_3of5")
		key(KEY_E, false)
		step(2)
	expect_state("seal_五面成功", "studio")
	rec("seal_sealed标记", "sealed" in g.s.f, "f=%s" % str(g.s.f))

	enter_mode("seal")
	g.remaining = 0.05
	step(6)
	expect_state("seal_超时死亡", "seal", 15)

func case_rush():
	enter_mode("rush")
	var dodges = 0
	var stage0_done = false
	var finished = false
	key(KEY_D, true)
	for i in 600:
		if i % 15 == 0:
			tap(KEY_SPACE)
			dodges += 1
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
			finished = g.screen != "action"
			break
	key(KEY_D, false)
	rec("rush_阶段推进", stage0_done and finished, "hero=%.0f stage=%d count=%d screen=%s" % [g.hero, g.stage, g.count, g.screen])
	# 无和解人数时，状态机按文档结算 27；QTE 本身已完成并写入 shattered。
	expect_state("rush_冲刺完成(人数不足结算27)", "rush", 27)
	rec("rush_shattered标记", "shattered" in g.s.f, "f=%s" % str(g.s.f))
	rec("rush_闪避次数", dodges >= 8, "dodges=%d" % dodges)
	await shot("07_rush_end")

func wait_freeze():
	var guard = 0
	while g.freeze > 0 and guard < 180:
		step(1)
		guard += 1

func case_soul():
	enter_mode("soul")
	tap(KEY_A)
	await shot("08_soul_arrow")
	step(24)
	tap(KEY_D)
	step(24)
	tap(KEY_A)
	expect_state("soul_三次反向成功", "rush")
	rec("soul_crushed标记", "crushed" in g.s.f, "f=%s" % str(g.s.f))

	enter_mode("soul")
	tap(KEY_D)
	expect_state("soul_错键死亡", "soul", 27)

func case_mix():
	enter_mode("mix")
	for target in [25, 75, 35, 60]:
		var frames = move_meter(target)
		rec("mix_移动对齐", frames > 0 and frames < 180, "target=%d 移动 %d 帧；±5 格约 0.17 秒窗" % [target, frames])
		tap(KEY_E)
		if target == 35:
			await shot("09_mix_wave")
	expect_state("mix_四段成功", "listen")
	rec("mix_p4标记", "p4" in g.s.f, "f=%s" % str(g.s.f))

func case_align():
	enter_mode("film")
	var frames = move_meter(25)
	rec("align_移动对齐", frames > 0 and frames < 180, "移动 %d 帧；±5 格约 0.17 秒窗" % frames)
	await shot("10_align_wave")
	tap(KEY_E)
	expect_state("align_单次锁定", "ji")

func move_meter(target: float) -> int:
	var k = KEY_D if g.meter < target else KEY_A
	key(k, true)
	var guard = 0
	while absf(g.meter - target) > 2 and guard < 180:
		step(1)
		guard += 1
	key(k, false)
	step(1)
	return guard

func case_peek():
	enter_mode("gap")
	key(KEY_D, true)
	var guard = 0
	while g.meter < 72 and guard < 60:
		step(1)
		guard += 1
	key(KEY_D, false)
	step(30)
	await shot("11_peek_digits")
	step(60)
	expect_state("peek_对准一秒", "bed")

func case_voices():
	enter_mode("chair", ["ji", "school", "evidence"])
	var target = g.voices().size()
	for _i in target:
		tap(KEY_E)
	await shot("12_voices")
	expect_state("voices_依次倾听", "soul")

func case_lift():
	enter_mode("lift")
	for _i in 3:
		tap(KEY_E)
		step(6)
	expect_state("lift_三次开门", "lift", 22)

func case_thank():
	enter_mode("light")
	tap(KEY_E)
	expect_state("thank_道谢", "gap")

	enter_mode("light")
	step(390)
	expect_state("thank_沉默超时", "gap")
	rec("thank_silent标记", "silent" in g.s.f, "f=%s" % str(g.s.f))

func case_drag():
	enter_mode("start")
	step(330)
	expect_state("drag_拖入卧室", "light")

func case_pin():
	enter_mode("phone")
	for ch in "041":
		tap(KEY_0 + int(ch))
	await shot("13_pin")
	tap(KEY_4)
	expect_state("pin_0414", "accounts")
	rec("pin_跨周目记忆", g.s.phone_unlocked(), "meta=%s" % str(g.s.meta))
