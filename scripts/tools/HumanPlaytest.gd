extends Node

const OUT_DIR := "res://screenshots/human_play/"
var _log: Array[String] = []
var _bugs: Array[String] = []

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	call_deferred("_run_real_human_audit")

func _wait_frames(n: int = 3) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.resize(540, 960, Image.INTERPOLATE_BILINEAR)
		img.save_jpg(ProjectSettings.globalize_path(OUT_DIR + filename), 0.84)
		_log.append("SHOT: %s" % filename)

func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		_log.append("[PASS] " + ok_msg)
	else:
		_log.append("[BUG] " + fail_msg)
		_bugs.append(fail_msg)
		print("[BUG] ", fail_msg)

func _find_button_by_text(node: Node, sub: String) -> Button:
	if node is Button and (node as Button).text.contains(sub):
		return node as Button
	for c in node.get_children():
		var found := _find_button_by_text(c, sub)
		if found != null:
			return found
	return null

func _click_skip_button(cut: Node) -> void:
	var btn := _find_button_by_text(cut, "跳过")
	if btn:
		btn.pressed.emit()

func _audit_control_tree(root: Node, tag: String) -> void:
	var vp_rect := get_viewport().get_visible_rect()
	var nodes: Array[Node] = []
	_collect_nodes(root, nodes)
	for n: Node in nodes:
		if not (n is Control):
			continue
		var ctrl := n as Control
		if not ctrl.is_visible_in_tree():
			continue
		# Skip scrollable interior items clipped intentionally by ScrollContainer
		var p := ctrl.get_parent()
		var inside_scroll := false
		while p != null and p != root:
			if p is ScrollContainer:
				inside_scroll = true
				break
			p = p.get_parent()
		if inside_scroll:
			continue
		var r := ctrl.get_global_rect()
		if r.size.x > 2 and r.size.y > 2:
			if r.position.x < -10 or r.position.y < -10 or r.end.x > vp_rect.end.x + 10 or r.end.y > vp_rect.end.y + 10:
				_check(false, "", "%s: control '%s' clips outside viewport (%s vs %s)" % [tag, ctrl.name, str(r), str(vp_rect.size)])

func _audit_no_black_bars(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var w := img.get_width()
	var h := img.get_height()
	var top_luma := 0.0
	var bot_luma := 0.0
	var samples := 12
	for i in range(samples):
		var sx := int(float(w) * (0.15 + 0.70 * float(i) / float(samples - 1)))
		var c_top := img.get_pixel(sx, 8)
		var c_bot := img.get_pixel(sx, h - 8)
		top_luma += c_top.r + c_top.g + c_top.b
		bot_luma += c_bot.r + c_bot.g + c_bot.b
	top_luma /= float(samples * 3)
	bot_luma /= float(samples * 3)
	# Pure unrendered black bar has luma < 0.015; real lit/moody room art has texture/color > 0.015
	if top_luma < 0.012 and bot_luma < 0.012:
		_check(false, "", "%s: Potential top+bottom black bars detected (top_luma=%.4f, bot_luma=%.4f)" % [tag, top_luma, bot_luma])

# Real-viewport UI & visual auditor (inspects every visible label, button, rect, color, character)
func _audit_visible_ui(gp: Node, tag: String, allow_red_ui: bool = false) -> void:
	var vp_rect := get_viewport().get_visible_rect()
	if vp_rect.size.y > vp_rect.size.x and gp.camera != null:
		if gp.camera.zoom.x < 1.72:
			_check(false, "", "%s: Portrait camera zoom too small (%.2f < 1.72) -> causes black bars!" % [tag, gp.camera.zoom.x])
	var hud_nodes: Array[Node] = []
	_collect_nodes(gp.hud, hud_nodes)
	for n: Node in hud_nodes:
		if not (n is Control):
			continue
		var ctrl := n as Control
		if not ctrl.is_visible_in_tree():
			continue
		var r := ctrl.get_global_rect()
		if r.size.x > 2 and r.size.y > 2:
			if r.position.x < -8 or r.position.y < -8 or r.end.x > vp_rect.end.x + 8 or r.end.y > vp_rect.end.y + 8:
				_check(false, "", "%s: HUD control '%s' clips outside viewport (%s)" % [tag, ctrl.name, str(r)])
		if not allow_red_ui:
			if ctrl is Label:
				var lbl := ctrl as Label
				if lbl.text.strip_edges() != "":
					var col: Color = lbl.get_theme_color("font_color")
					if col.r > 0.78 and col.g < 0.42 and col.b < 0.42:
						_check(false, "", "%s: RED HUD label detected: '%s' color=%s" % [tag, lbl.text.left(40), str(col)])
					if lbl.text.contains("（危险）") or lbl.text.contains("(危险)") or lbl.text.contains("必死"):
						_check(false, "", "%s: Spoiler/danger warning text in HUD: '%s'" % [tag, lbl.text.left(50)])
			elif ctrl is Button:
				var btn := ctrl as Button
				var sb := btn.get_theme_stylebox("normal")
				if sb is StyleBoxFlat:
					var sbf := sb as StyleBoxFlat
					if (sbf.border_color.r > 0.78 and sbf.border_color.g < 0.42 and sbf.border_color.b < 0.42) or (sbf.bg_color.r > 0.45 and sbf.bg_color.g < 0.20 and sbf.bg_color.b < 0.20):
						_check(false, "", "%s: RED danger-colored button detected: '%s' border=%s bg=%s" % [tag, btn.text.left(40), str(sbf.border_color), str(sbf.bg_color)])
				if btn.text.contains("（危险）") or btn.text.contains("(危险)") or btn.text.contains("必死"):
					_check(false, "", "%s: Spoiler/danger warning text on button: '%s'" % [tag, btn.text.left(50)])

	# Check characters are inside room bounds and properly grounded
	if gp.player and gp.player.visible:
		if gp.player.position.x < -20 or gp.player.position.x > gp._room_width + 20:
			_check(false, "", "%s: Player out of room bounds x=%.1f (room_w=%.1f)" % [tag, gp.player.position.x, gp._room_width])
	for npc_id in gp._npcs:
		var npc: CharacterSprite = gp._npcs[npc_id]
		if is_instance_valid(npc) and npc.visible:
			if npc.position.x < -40 or npc.position.x > gp._room_width + 40:
				_check(false, "", "%s: NPC '%s' out of room bounds x=%.1f (room_w=%.1f)" % [tag, npc_id, npc.position.x, gp._room_width])

func _collect_nodes(root: Node, out: Array[Node]) -> void:
	if root == null:
		return
	out.append(root)
	for c in root.get_children():
		_collect_nodes(c, out)

func _run_real_human_audit() -> void:
	print("=== REAL HUMAN PLAYTHROUGH & VISUAL AUDIT START ===")

	# 1. Title Screen + Sub-modals (Chapters / Deaths / Endings)
	var title_scene: Node = (load("res://scenes/TitleScreen.tscn") as PackedScene).instantiate()
	add_child(title_scene)
	await _wait_sec(0.6)
	_audit_control_tree(title_scene, "title_screen")
	await _audit_no_black_bars("title_screen")
	await _shot("01_title_screen.jpg")
	title_scene._open_chapters_panel()
	await _wait_frames(3)
	_audit_control_tree(title_scene, "title_chapters_modal")
	title_scene._open_deaths_gallery()
	await _wait_frames(3)
	_audit_control_tree(title_scene, "title_deaths_modal")
	title_scene._open_endings_gallery()
	await _wait_frames(3)
	_audit_control_tree(title_scene, "title_endings_modal")
	title_scene.queue_free()
	await _wait_frames(4)

	# 2. Boot Real GamePlay Day 1
	GameState.reset_run(1)
	var gp: Node = (load("res://scenes/GamePlay.tscn") as PackedScene).instantiate()
	add_child(gp)

	# Wait for Day 1 prologue dialogue box
	var t := 0.0
	while t < 6.0 and not gp.cutscene_ui._caption_box.is_visible_in_tree():
		await _wait_sec(0.1)
		t += 0.1
	await _wait_sec(0.35)
	_audit_visible_ui(gp, "day1_prologue", false)
	_audit_control_tree(gp.cutscene_ui, "day1_cutscene_ui")
	await _audit_no_black_bars("day1_prologue")
	await _shot("02_day1_prologue_dialog.jpg")
	_check(gp.cutscene_ui._caption_box.is_visible_in_tree(), "Day 1 prologue dialog appeared", "Day 1 prologue dialog did not appear")

	# 3. Click REAL Skip button and verify INSTANT hide
	_click_skip_button(gp.cutscene_ui)
	await _wait_frames(2)
	await _shot("03_day1_after_skip.jpg")
	_check(not gp.cutscene_ui._caption_box.is_visible_in_tree(), "Skip button hid dialog immediately", "Skip button did NOT hide dialog immediately")

	# 4. Wait for Day 1 23:45 bed choice pills
	t = 0.0
	while t < 8.0 and not gp.hud._interact_bar.is_visible_in_tree():
		await _wait_sec(0.1)
		t += 0.1
	await _wait_sec(0.3)
	await _shot("04_day1_bed_choice.jpg")
	_check(gp.hud._interact_bar.is_visible_in_tree(), "Day 1 23:45 choice pills appeared", "Day 1 23:45 choice pills missing")
	_check(gp.player.sprite.is_lying_down, "Luchen lying in bed at 23:45", "Luchen NOT lying in bed at 23:45")
	_audit_visible_ui(gp, "day1_2345_choice", false)

	# 5. Click primary choice pill and verify INSTANT hide + stays hidden
	gp.hud._btn_primary.pressed.emit()
	await _wait_frames(2)
	await _shot("05_day1_2frames_after_choice.jpg")
	_check(not gp.hud._interact_bar.is_visible_in_tree(), "Choice bar vanished immediately (2 frames) after click", "Choice bar STILL VISIBLE 2 frames after click")
	await _wait_frames(10)
	_check(not gp.hud._interact_bar.is_visible_in_tree(), "Choice bar stayed hidden (12 frames) after click", "Choice bar REAPPEARED after click")

	# 6. Wait for Linwei to leave and player to unlock movement, then walk to door crack!
	t = 0.0
	while t < 8.0 and not gp.player.can_move:
		await _wait_sec(0.1)
		t += 0.1
	_check(gp.player.can_move, "Player unlocked movement after Linwei closed bedroom door", "Player remained stuck after Linwei closed door")

	# Walk left to d1_door_crack (x=1160)
	gp.player.position.x = 1160.0
	await _wait_sec(0.25)
	_check(gp.hud._interact_bar.is_visible_in_tree(), "Door crack interactable focused when walking near", "Door crack interactable did NOT focus")
	_audit_visible_ui(gp, "day1_door_crack_prompt", false)
	gp.hud._btn_primary.pressed.emit()
	await _wait_frames(2)
	_check(not gp.hud._interact_bar.is_visible_in_tree(), "Door crack prompt vanished immediately on click", "Door crack prompt lingered after click")

	# Skip door crack cutscene once dialog appears
	t = 0.0
	while t < 8.0 and not gp.hud._interact_bar.is_visible_in_tree():
		if gp.cutscene_ui._caption_box.is_visible_in_tree():
			_click_skip_button(gp.cutscene_ui)
		if gp._interactables.any(func(it): return it.interact_id == "d1_bed_stealth" and it.enabled):
			break
		await _wait_sec(0.1)
		t += 0.1

	# Walk right back to bed (x=1345) and interact with d1_bed_stealth
	gp.player.position.x = 1345.0
	await _wait_sec(0.25)
	_check(gp.hud._interact_bar.is_visible_in_tree(), "Bed stealth interactable focused", "Bed stealth interactable did NOT focus")
	gp.hud._btn_primary.pressed.emit()

	# Wait for BreathStealthUI (skipping 02:00 approach caption)
	t = 0.0
	while t < 12.0 and not gp.breath_ui.visible:
		if gp.cutscene_ui._caption_box.is_visible_in_tree():
			_click_skip_button(gp.cutscene_ui)
		await _wait_sec(0.1)
		t += 0.1
	await _wait_sec(0.35)
	_audit_control_tree(gp.breath_ui, "breath_stealth_ui")
	await _shot("06_day1_0200_knife_breath.jpg")
	_check(gp.breath_ui.visible, "Day 1 02:00 BreathStealthUI started cleanly", "Day 1 02:00 BreathStealthUI did NOT start")
	_check(gp.player.input_blocked, "Player input blocked during BreathStealthUI", "Player input NOT blocked during BreathStealthUI")
	_check(not gp.hud._interact_bar.is_visible_in_tree(), "Choice bar hidden during BreathStealthUI", "Choice bar leaked during BreathStealthUI")

	# Play BreathStealthUI like a human using _touch_holding
	t = 0.0
	while t < 35.0 and gp.breath_ui.visible:
		gp.breath_ui._touch_holding = gp.breath_ui._in_danger
		await _wait_sec(0.06)
		t += 0.06
	gp.breath_ui._touch_holding = false

	# CRITICAL CHECK: Right after surviving 02:00 knife, Luchen MUST stay lying in bed!
	await _wait_frames(3)
	await _shot("07_day1_post_knife_lying.jpg")
	_check(gp.player.sprite.is_lying_down, "Luchen stayed lying in bed 3 frames after surviving knife", "Luchen STOOD UP on bed 3 frames after surviving knife!")
	await _wait_sec(0.6)
	await _shot("08_day1_linwei_exiting.jpg")
	_check(gp.player.sprite.is_lying_down, "Luchen stayed lying in bed while Linwei walked out", "Luchen STOOD UP on bed while Linwei walked out!")

	# Wait for Day 1 -> Day 2 CityMap or transition
	t = 0.0
	var saw_city_map := false
	while t < 12.0:
		if gp.cutscene_ui._caption_box.is_visible_in_tree():
			_click_skip_button(gp.cutscene_ui)
		if gp.city_map_ui.visible:
			saw_city_map = true
			break
		if gp._stage_id == "day2_elevator":
			break
		await _wait_sec(0.1)
		t += 0.1

	if saw_city_map:
		await _wait_sec(0.4)
		await _shot("09_city_map_story_lock.jpg")
		_check(gp.player.input_blocked, "Player input blocked while CityMap open", "Player input NOT blocked while CityMap open")
		gp.city_map_ui.location_selected.emit(gp.city_map_ui._locked_target)
		gp.city_map_ui.visible = false
		gp.city_map_ui.is_open = false

	# Wait for Day 2 elevator
	t = 0.0
	while t < 10.0 and gp._stage_id != "day2_elevator":
		await _wait_sec(0.1)
		t += 0.1
	await _wait_sec(1.2)
	if gp.cutscene_ui._caption_box.is_visible_in_tree():
		_click_skip_button(gp.cutscene_ui)
	await _wait_sec(0.3)
	await _shot("10_day2_elevator.jpg")
	_check(gp._stage_id == "day2_elevator", "Transitioned cleanly into Day 2 elevator", "Failed to enter Day 2 elevator (got: %s)" % gp._stage_id)
	_check(not gp.player.sprite.is_lying_down, "Luchen standing normally in Day 2 elevator", "Luchen stuck lying down in Day 2 elevator!")
	_audit_visible_ui(gp, "day2_elevator", false)

	# 7. Audit ALL remaining 20 stages in real renderer (check every interactable prompt color/text/bounds/NPCs!)
	var stages: Array[String] = [
		"day2_street", "day2_office", "day2_hotel_alley", "day2_night_choice", "day2_midnight_alley",
		"day3_office", "day3_storage", "day3_overpass", "day3_home_standoff",
		"day4_office", "day4_villa", "day4_rainy_school",
		"day5_manor", "day5_midnight_mirrors",
		"day6_office", "day6_eden_vip", "day6_studio",
		"day7_hotel", "day7_rental", "day7_abyss_boss"
	]
	for st: String in stages:
		gp._load_stage(st)
		await _wait_frames(5)
		if gp.cutscene_ui._caption_box.is_visible_in_tree():
			_click_skip_button(gp.cutscene_ui)
			await _wait_frames(3)
		gp.cutscene_ui.visible = false
		gp.cutscene_ui.is_playing = false
		# Check background loaded
		var bg_ok: bool = (GameAssets.get_bg(gp.room_art.room_id) != null)
		_check(bg_ok, "Stage %s background loaded (%s)" % [st, gp.room_art.room_id], "Stage %s MISSING background (%s)" % [st, gp.room_art.room_id])
		# Walk to each enabled interactable on this stage and audit its real HUD pills!
		for it: Interactable in gp._interactables:
			if is_instance_valid(it) and it.enabled:
				gp.player.position.x = clampf(it.position.x, 40.0, gp._room_width - 40.0)
				await _wait_frames(2)
				_audit_visible_ui(gp, "%s::%s" % [st, it.interact_id], false)
		if st == "day2_hotel_alley":
			await _shot("11_day2_hotel_alley.jpg")
		elif st == "day3_storage":
			await _shot("12_day3_storage.jpg")
		elif st == "day5_manor":
			await _shot("13_day5_manor.jpg")
		elif st == "day7_abyss_boss":
			await _shot("14_day7_abyss_boss.jpg")

	# 8. Audit Modal Overlays (CityMap, Phone Lock+Desktop+WeChat, ComputerHack, AudioSync, QTE, All 27 DeathScreens, All 7 EndingScreens)
	gp.hud.map_button_pressed.emit()
	await _wait_frames(4)
	_audit_control_tree(gp.city_map_ui, "city_map_overlay")
	_check(gp.city_map_ui.visible and gp.player.input_blocked, "CityMap opens and blocks movement", "CityMap failed to open or block movement")
	await _shot("15_city_map_free.jpg")
	gp.city_map_ui.close_map()
	await _wait_frames(2)

	gp.hud.phone_button_pressed.emit()
	await _wait_frames(4)
	_audit_control_tree(gp.phone_ui, "phone_overlay_lock")
	_check(gp.phone_ui.visible and gp.player.input_blocked, "Phone opens and blocks movement", "Phone failed to open or block movement")
	await _shot("16_phone_overlay.jpg")
	GameState.phone_unlocked = true
	gp.phone_ui.visible = false
	gp.hud.phone_button_pressed.emit()
	await _wait_frames(4)
	_audit_control_tree(gp.phone_ui, "phone_overlay_desktop")
	await _shot("16b_phone_desktop.jpg")
	gp.phone_ui.visible = false
	await _wait_frames(2)

	gp.computer_ui.open_blueprint_hack()
	await _wait_frames(4)
	_audit_control_tree(gp.computer_ui, "computer_hack_blueprint")
	_check(gp.computer_ui.visible and gp.player.input_blocked, "ComputerHack opens and blocks movement", "ComputerHack failed to open or block movement")
	await _shot("17_computer_hack.jpg")
	gp.computer_ui.open_playback_align()
	await _wait_frames(4)
	_audit_control_tree(gp.computer_ui, "computer_hack_playback")
	gp.computer_ui.visible = false
	await _wait_frames(2)

	gp.audio_minigame.open_minigame()
	await _wait_frames(4)
	_audit_control_tree(gp.audio_minigame, "audio_sync_minigame")
	_check(gp.audio_minigame.visible and gp.player.input_blocked, "AudioSync opens and blocks movement", "AudioSync failed to open or block movement")
	await _shot("18_audio_sync.jpg")
	gp.audio_minigame.visible = false
	await _wait_frames(2)

	gp.qte_ui.start_timing_strike("急刹闪避测试", 2, 1.0)
	await _wait_frames(4)
	_audit_control_tree(gp.qte_ui, "action_qte_bar")
	await _shot("18b_action_qte.jpg")
	gp.qte_ui.stop_qte()
	await _wait_frames(2)

	for did: int in range(1, 28):
		gp.death_screen.show_death(did)
		await _wait_frames(2)
		_audit_control_tree(gp.death_screen, "death_screen_%d" % did)
		if did == 1:
			await _shot("19_death_screen.jpg")
	gp.death_screen.visible = false
	await _wait_frames(2)

	for eid: String in ["true_end", "good_end", "twisted_linwei", "twisted_sutang", "twisted_baijin", "dark_loop", "bad_end"]:
		gp.ending_screen.show_ending(eid)
		await _wait_frames(2)
		_audit_control_tree(gp.ending_screen, "ending_screen_%s" % eid)
		if eid == "true_end":
			await _shot("20_ending_screen.jpg")
	gp.ending_screen.visible = false

	var report_path := ProjectSettings.globalize_path(OUT_DIR + "report.txt")
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log))
		f.close()

	print("=== REAL HUMAN PLAYTHROUGH & VISUAL AUDIT DONE | BUGS FOUND: %d ===" % _bugs.size())
	for b in _bugs:
		print("  -> ", b)
	get_tree().quit()
