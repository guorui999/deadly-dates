extends Node2D

const CHARS := [
	"luchen", "linwei", "anan", "xiaoman", "shenman", "sutang",
	"jifei", "qinghuan", "baijin", "zhixia", "guqinglan", "faceless_ghost"
]

var _sprites: Array[CharacterSprite] = []
var _frame: int = 0

func _ready() -> void:
	# 自动解压逐帧精灵表压缩包到 assets/sprites/anim/
	var anim_dir: String = ProjectSettings.globalize_path("res://assets/sprites/anim")
	var zip_path: String = anim_dir.path_join("deadly_dates_anim_sheets.zip")
	if FileAccess.file_exists(zip_path):
		var zr := ZIPReader.new()
		if zr.open(zip_path) == OK:
			for f_name: String in zr.get_files():
				if f_name.ends_with(".png"):
					var data: PackedByteArray = zr.read_file(f_name)
					var out_f := FileAccess.open(anim_dir.path_join(f_name), FileAccess.WRITE)
					if out_f:
						out_f.store_buffer(data)
						out_f.close()
			zr.close()
			DirAccess.remove_absolute(zip_path)
			print("UNPACKED ANIM SHEETS INTO: ", anim_dir)

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.12)
	bg.size = Vector2(1280, 720)
	add_child(bg)

	for row: int in range(4):
		var floor_y: float = 170.0 + float(row) * 172.0
		var line := ColorRect.new()
		line.color = Color(0.35, 0.40, 0.50, 0.55)
		line.position = Vector2(20, floor_y)
		line.size = Vector2(1240, 2)
		add_child(line)

		for col: int in range(12):
			var cid: String = CHARS[col]
			var sp := CharacterSprite.new()
			sp.char_id = cid
			sp.display_name = cid if row == 0 else ""
			sp.facing = 1
			sp.scene_scale = 0.68
			sp.position = Vector2(68.0 + float(col) * 104.0, floor_y)
			match row:
				0:
					pass
				1:
					sp.is_walking = true
				2:
					sp.is_walking = true
					sp.is_sprinting = true
				3:
					sp.is_crouching = true
			add_child(sp)
			_sprites.append(sp)

	print("=== ALL 12 CHARACTERS SPRITE SHEET ANIMATION AUDIT ===")
	var passed: int = 0
	var failed: int = 0
	for cid: String in CHARS:
		var test_sp := CharacterSprite.new()
		test_sp.char_id = cid
		add_child(test_sp)
		var is_ghost: bool = (cid == "guqinglan" or cid == "faceless_ghost")
		var has_walk: bool = (test_sp._walk_sheet != null)
		var has_run: bool = (test_sp._run_sheet != null)
		var has_crouch: bool = (test_sp._crouch_sheet != null)

		# 验证行走帧切换
		test_sp.is_walking = true
		var walk_frames_seen: Dictionary = {}
		for _i: int in range(24):
			test_sp._process(0.06)
			walk_frames_seen[test_sp._sprite.frame] = true

		# 验证疾跑
		test_sp.is_sprinting = true
		test_sp._process(0.10)
		var sprint_anim: String = test_sp._active_anim

		# 验证静止蹲伏 & 蹲行
		test_sp.is_walking = false
		test_sp.is_sprinting = false
		test_sp.is_crouching = true
		test_sp._process(0.10)
		var crouch_idle_frame: int = test_sp._sprite.frame
		var crouch_anim: String = test_sp._active_anim

		var ok: bool = true
		if is_ghost:
			ok = (test_sp._idle_tex != null and test_sp._sprite.hframes == 1)
		elif cid == "luchen":
			ok = has_walk and has_run and has_crouch and walk_frames_seen.size() == 4 and sprint_anim == "run" and crouch_anim == "crouch" and crouch_idle_frame == 0
		else:
			ok = has_walk and walk_frames_seen.size() == 4

		if ok:
			print("[PASS] %-14s walk_sheet=%s(frames=%d) run=%s crouch=%s" % [
				cid, str(has_walk), walk_frames_seen.size(), sprint_anim, crouch_anim
			])
			passed += 1
		else:
			print("[FAIL] %-14s walk_sheet=%s(frames=%d) run=%s crouch=%s" % [
				cid, str(has_walk), walk_frames_seen.size(), sprint_anim, crouch_anim
			])
			failed += 1
		test_sp.queue_free()
	print("SPRITE SHEET AUDIT: PASSED=%d FAILED=%d" % [passed, failed])

func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 12:
		var out_dir: String = ProjectSettings.globalize_path("res://screenshots")
		DirAccess.make_dir_recursive_absolute(out_dir)
		var img: Image = get_viewport().get_texture().get_image()
		var out_path: String = out_dir.path_join("all_chars_motion_audit.png")
		img.save_png(out_path)
		print("SAVED CONTACT SHEET: ", out_path)
		get_tree().quit()
