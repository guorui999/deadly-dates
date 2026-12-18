extends Node

const OUT_DIR := "res://screenshots/browser_audit"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	print("=== REAL MOBILE BROWSER AUDIT (390x650 Fallback) START ===")
	await _run_audit()
	print("=== REAL MOBILE BROWSER AUDIT DONE ===")
	get_tree().quit()

func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _snap_and_check(root: Node, tag: String) -> void:
	await _wait_frames(4)
	var vp: Viewport = get_viewport()
	var img: Image = vp.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, tag])
	img.save_png(path)

	var vp_rect := Rect2(Vector2.ZERO, Vector2(720.0, 1280.0))
	var issues: Array[String] = []
	_walk_check(root, vp_rect, issues)
	if issues.is_empty():
		print("[OK] %s" % tag)
	else:
		print("[WARN] %s (%d issues):" % [tag, issues.size()])
		for s in issues:
			print("   - " + s)

func _walk_check(node: Node, vp_rect: Rect2, issues: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is Control:
		var c: Control = node as Control
		var r: Rect2 = c.get_global_rect()
		if r.size.x > 1.0 and r.size.y > 1.0:
			var in_scroll: bool = _has_ancestor_scroll(c)
			if not in_scroll:
				if r.position.x < -6.0 or r.end.x > vp_rect.size.x + 6.0:
					if c is Label or c is Button or c is PanelContainer:
						var txt: String = ""
						if c is Label: txt = (c as Label).text.substr(0, 22)
						elif c is Button: txt = (c as Button).text.substr(0, 22)
						issues.append("X-OVERFLOW %s [%s] rect=(%.0f..%.0f)" % [c.get_class(), txt, r.position.x, r.end.x])
				if r.position.y < -6.0 or r.end.y > vp_rect.size.y + 6.0:
					if c is Label or c is Button or c is PanelContainer:
						var txt2: String = ""
						if c is Label: txt2 = (c as Label).text.substr(0, 22)
						elif c is Button: txt2 = (c as Button).text.substr(0, 22)
						issues.append("Y-OVERFLOW %s [%s] rect=(%.0f..%.0f)" % [c.get_class(), txt2, r.position.y, r.end.y])
			if c is Label:
				var lb: Label = c as Label
				var fs: int = lb.get_theme_font_size("font_size")
				if fs > 0 and fs < 14 and lb.text.strip_edges() != "":
					issues.append("SMALL-FONT(%dpx) Label [%s]" % [fs, lb.text.substr(0, 20)])
	for ch in node.get_children():
		_walk_check(ch, vp_rect, issues)

func _has_ancestor_scroll(c: Control) -> bool:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false

func _run_audit() -> void:
	# 1. Title Screen + Sub-panels
	var ts_scene: PackedScene = load("res://scenes/TitleScreen.tscn")
	var ts: Node = ts_scene.instantiate()
	add_child(ts)
	await _snap_and_check(ts, "01_title_main")
	ts.call("_open_chapters_panel")
	await _snap_and_check(ts, "02_title_chapters")
	ts.call("_open_deaths_gallery")
	await _snap_and_check(ts, "03_title_deaths")
	ts.queue_free()
	await _wait_frames(2)

	# 2. Gameplay + HUD + Touch + Clue + Cutscene + Phone + CityMap + Minigames
	GameState.reset_run(1)
	GameState.add_item("item_d1_key", "黄铜暗格钥匙", "◆", "沾着茶渍的小铜钥匙", 1)
	GameState.add_clue("c_d1_pills", 1, "安眠药与未寄出的协议", "茶几底压着一板抠空的助眠药，下面垫着折皱的离婚协议草案。签字栏空白，但日期写着去年冬天。", "林微")
	var gp_scene: PackedScene = load("res://scenes/GamePlay.tscn")
	var gp: Node = gp_scene.instantiate()
	add_child(gp)
	await _wait_frames(8)

	# Force touch controls ON to audit real mobile layout
	gp.hud._touch_enabled = true
	gp.hud._touch_allowed = true
	gp.hud._refresh_touch_visibility()
	gp.cutscene_ui._trigger_skip()
	await _wait_frames(4)

	# 2a. HUD + Touch + Subtitle + Interact bar
	gp.hud.show_subtitle("获得随身道具：◆ 黄铜暗格钥匙 — 沾着茶渍的小铜钥匙，能打开客厅电视柜最下层的反锁暗格。", 8.0)
	if gp._interactables.size() > 0:
		gp.hud.set_focused_interactable(gp._interactables[0])
	await _snap_and_check(gp, "04_hud_touch_sub")

	# 2b. Clue Inspect Popup
	gp.hud.show_inspect_panel("安眠药与未寄出的协议", "茶几底压着一板抠空的助眠药，下面垫着折皱的离婚协议草案。签字栏空白，但日期写着去年冬天，折痕里还残留着干涸的水渍。", "林微", true)
	await _snap_and_check(gp, "05_clue_inspect")
	gp.hud.close_inspect_panel()

	# 2c. Cutscene Dragging Pose + Long Dialogue Wrapping
	var lw: CharacterSprite = gp._npcs.get("linwei", null)
	gp.player.sprite.is_lying_down = true
	gp.player.sprite.facing = 1
	gp.player.position = Vector2(560, gp.room_art.floor_y)
	if lw:
		lw.position = Vector2(650, gp.room_art.floor_y)
		lw.facing = -1
		lw.is_dragging = true
		lw.is_walking = true
	gp.camera.position.x = 600.0
	gp.cutscene_ui._caption_box.visible = true
	gp.cutscene_ui._lbl_speaker.text = "【过场】"
	gp.cutscene_ui._lbl_text.text = "衣背擦过冰冷地板与碎瓷边缘，你的视线在昏暗客厅里剧烈摇晃。玄关镜、茶几、黑屏电视在余光中一闪而过。"
	gp.cutscene_ui._lbl_text.visible_characters = -1
	gp.hud.set_touch_controls_allowed(false)
	await _snap_and_check(gp, "06_cutscene_drag")

	# 2d. Cutscene Bed Pose + Long Dialogue
	gp.player.position = Vector2(1385, gp.room_art.bed_y)
	gp.player.sprite.is_lying_down = true
	gp.player.sprite.facing = -1
	if lw:
		lw.is_dragging = false
		lw.is_walking = false
		lw.position = Vector2(1165, gp.room_art.floor_y)
		lw.facing = 1
	gp.camera.position.x = 1320.0
	gp.cutscene_ui._lbl_text.text = "啪嗒——卧室灯熄灭了。窗外冷蓝月光漫进来，她手搭门把停住，回头静静看了躺在床上的你一眼。"
	await _snap_and_check(gp, "07_cutscene_bed")
	gp.cutscene_ui._caption_box.visible = false

	# 3. Phone Overlay (Lock -> Desktop -> WeChat List -> Chat Detail -> Moments -> Album -> Notes)
	GameState.current_day = 2
	GameState.phone_unlocked = false
	gp.phone_ui.visible = true
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "08_phone_lock")

	GameState.phone_unlocked = true
	gp.phone_ui._active_app = "desktop"
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "09_phone_desktop")

	gp.phone_ui._active_app = "wechat"
	gp.phone_ui._wechat_tab = "chats"
	gp.phone_ui._selected_chat = {}
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "10_phone_wechat_list")

	var first_chat: Dictionary = StoryData.PHONE_CHATS["family"][0]
	gp.phone_ui._selected_chat = first_chat
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "11_phone_wechat_chat")

	gp.phone_ui._selected_chat = {}
	gp.phone_ui._active_app = "moments"
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "12_phone_moments")

	gp.phone_ui._active_app = "album"
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "13_phone_album")

	gp.phone_ui._active_app = "clues"
	gp.phone_ui._hint_expanded = true
	gp.phone_ui._refresh_view()
	await _snap_and_check(gp.phone_ui, "14_phone_notes")
	gp.phone_ui.visible = false

	# 4. City Map Overlay
	gp.city_map_ui.open_browse("office_starabyss")
	await _snap_and_check(gp.city_map_ui, "15_city_map")
	gp.city_map_ui.visible = false

	# 5. Computer Hack UI
	gp.hack_ui.open_blueprint_hack()
	await _snap_and_check(gp.hack_ui, "16_computer_hack")
	gp.hack_ui.visible = false

	# 6. Audio Sync Minigame
	gp.audio_sync_ui.open_minigame()
	await _snap_and_check(gp.audio_sync_ui, "17_audio_sync")
	gp.audio_sync_ui.visible = false

	gp.queue_free()
	await _wait_frames(2)

	# 7. Death Screen
	GameState.pending_death_id = 1
	var ds_scene: PackedScene = load("res://scenes/DeathScreen.tscn")
	var ds: Node = ds_scene.instantiate()
	add_child(ds)
	await _snap_and_check(ds, "18_death_screen")
	ds.queue_free()
	await _wait_frames(2)

	# 8. Ending Screen
	GameState.pending_ending_key = "true_end"
	var es_scene: PackedScene = load("res://scenes/EndingScreen.tscn")
	var es: Node = es_scene.instantiate()
	add_child(es)
	await _snap_and_check(es, "19_ending_screen")
	es.queue_free()
