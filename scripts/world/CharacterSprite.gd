class_name CharacterSprite
extends Node2D

# 2.5D 高清手绘三向精灵（正面 3/4、侧面 3/4、背面 3/4）+ 特殊演出动画 + 360° 2.5D 手电光束与接地投影
@export var char_id: String = "luchen":
	set(v):
		char_id = v
		_refresh_sprite_tex()
@export var display_name: String = "陆沉"
@export var facing: int = 1 # 1 右, -1 左
@export var facing_vec: Vector2 = Vector2.RIGHT # 2.5D 八向朝向向量
@export var dark_mode: bool = false
@export var is_walking: bool = false
@export var is_sprinting: bool = false
@export var is_crouching: bool = false
@export var is_lying_down: bool = false
@export var is_dragging: bool = false
@export var is_chained: bool = false
@export var knife_raise: float = 0.0
@export var flashlight_on: bool = false
@export var scene_scale: float = 1.0:
	set(v):
		scene_scale = v
		scale = Vector2(v, v)

var _anim_t: float = 0.0
var _idle_t: float = 0.0
var _walk_blend: float = 0.0
var _sprint_blend: float = 0.0
var _crouch_blend: float = 0.0
var _speech_text: String = ""
var _speech_timer: float = 0.0
var _speech_color: Color = Color(0.96, 0.95, 0.92)
var _dust_puffs: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []

var _sprite: Sprite2D
var _fx_overlay: Node2D
var _shader_mat: ShaderMaterial
var _has_tex: bool = false

var _walk_sheet_25d: Texture2D = null # 6列x3行: 行0=前3/4, 行1=侧3/4, 行2=后3/4; 列0=待机, 列1..5=五步循环行走
var _dir_sheet_25d: Texture2D = null # 3帧后备: 0=3/4正面, 1=3/4侧面, 2=3/4背面
var _idle_tex: Texture2D = null
var _walk_sheet: Texture2D = null
var _run_sheet: Texture2D = null
var _crouch_sheet: Texture2D = null
var _knife_sheet: Texture2D = null
var _drag_sheet: Texture2D = null
var _chainsaw_sheet: Texture2D = null
var _active_anim: String = "idle"
var _frame_timer: float = 0.0
var _current_frame: int = 0
var _walk25d_phase: float = 0.0
var _last_walk25d_col: int = 0

func _ready() -> void:
	var sh: Shader = load("res://shaders/character_sprite.gdshader")
	if sh:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = sh
		_shader_mat.set_shader_parameter("frame_count", 1.0)

	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if _shader_mat:
		_sprite.material = _shader_mat
	add_child(_sprite)

	_fx_overlay = Node2D.new()
	_fx_overlay.z_index = 2
	_fx_overlay.draw.connect(_draw_foreground_fx)
	add_child(_fx_overlay)

	_refresh_sprite_tex()

func _refresh_sprite_tex() -> void:
	if not _sprite:
		return
	_walk_sheet_25d = null
	_dir_sheet_25d = null
	_knife_sheet = null
	_drag_sheet = null
	_chainsaw_sheet = null
	if char_id == "cat":
		_walk_sheet = GameAssets.get_anim_sheet("cat", "walk")
		_idle_tex = _walk_sheet
		_run_sheet = null
		_crouch_sheet = null
		if _walk_sheet:
			_has_tex = true
			_sprite.visible = true
			_apply_sheet("idle", _walk_sheet, 2, 0)
		else:
			_has_tex = false
			_sprite.visible = false
		return

	_walk_sheet_25d = GameAssets.get_walk_sheet_25d(char_id)
	_dir_sheet_25d = GameAssets.get_dir_sheet_25d(char_id)
	_idle_tex = GameAssets.get_sprite(char_id)
	_walk_sheet = GameAssets.get_anim_sheet(char_id, "walk")
	_run_sheet = GameAssets.get_anim_sheet(char_id, "run")
	_crouch_sheet = GameAssets.get_anim_sheet(char_id, "crouch")
	_knife_sheet = GameAssets.get_anim_sheet(char_id, "knife")
	_drag_sheet = GameAssets.get_anim_sheet(char_id, "drag")
	_chainsaw_sheet = GameAssets.get_anim_sheet(char_id, "chainsaw")

	if _walk_sheet_25d != null:
		_has_tex = true
		_sprite.visible = true
		_apply_sheet("walk25d", _walk_sheet_25d, 6, 6, 3)
	elif _dir_sheet_25d != null:
		_has_tex = true
		_sprite.visible = true
		_apply_sheet("dir25d", _dir_sheet_25d, 3, 1, 1)
	elif _idle_tex != null:
		_has_tex = true
		_sprite.visible = true
		_apply_sheet("idle", _idle_tex, 1, 0, 1)
	else:
		_has_tex = false
		_sprite.visible = false

func _apply_sheet(anim_key: String, tex: Texture2D, hframes_cnt: int, frame_idx: int, vframes_cnt: int = 1) -> void:
	if not _sprite or tex == null:
		return
	if _sprite.texture != tex or _sprite.hframes != hframes_cnt or _sprite.vframes != vframes_cnt:
		_sprite.texture = tex
		_sprite.hframes = hframes_cnt
		_sprite.vframes = vframes_cnt
		var cell_h: float = float(tex.get_height()) / maxf(1.0, float(vframes_cnt))
		var target_h: float = _get_target_height()
		var sc: float = target_h / maxf(1.0, cell_h)
		_sprite.scale = Vector2(sc, sc)
		_sprite.offset = Vector2(0.0, -cell_h * 0.5 + 6.0)
	_sprite.frame = clampi(frame_idx, 0, maxi(0, hframes_cnt * vframes_cnt - 1))
	_active_anim = anim_key
	if _shader_mat:
		_shader_mat.set_shader_parameter("frame_count", float(hframes_cnt))
		_shader_mat.set_shader_parameter("vframe_count", float(vframes_cnt))

func _get_target_height() -> float:
	match char_id:
		"cat": return 58.0
		"anan": return 128.0
		"luchen", "mirror_luchen": return 184.0
		"shenman", "baijin", "guqinglan": return 176.0
		"jifei", "faceless_ghost": return 176.0
		_: return 168.0

func say(text: String, duration: float = 3.5, col: Color = Color(0.96, 0.95, 0.92)) -> void:
	_speech_text = text
	_speech_timer = duration
	_speech_color = col
	queue_redraw()
	if _fx_overlay:
		_fx_overlay.queue_redraw()

func clear_speech() -> void:
	_speech_text = ""
	_speech_timer = 0.0
	queue_redraw()
	if _fx_overlay:
		_fx_overlay.queue_redraw()

func _pick_25d_frame_and_flip() -> Vector2i:
	# 返回 Vector2i(frame_idx: 0=前3/4 1=侧3/4 2=后3/4, flip_h: 0/1)
	var fv: Vector2 = facing_vec
	if fv.length_squared() < 0.01:
		fv = Vector2(float(facing), 0.0)
	else:
		fv = fv.normalized()
	if fv.y > 0.42:
		return Vector2i(0, 1 if fv.x < -0.18 else 0)
	elif fv.y < -0.42:
		return Vector2i(2, 1 if fv.x < -0.18 else 0)
	else:
		return Vector2i(1, 1 if facing < 0 else 0)

func _process(delta: float) -> void:
	_idle_t += delta
	_walk_blend = lerpf(_walk_blend, 1.0 if is_walking else 0.0, minf(1.0, delta * 12.0))
	_sprint_blend = lerpf(_sprint_blend, 1.0 if (is_walking and is_sprinting) else 0.0, minf(1.0, delta * 10.0))
	_crouch_blend = lerpf(_crouch_blend, 1.0 if is_crouching else 0.0, minf(1.0, delta * 14.0))

	var walk_rate: float = lerpf(8.5, 14.0, _sprint_blend) if is_walking else 2.2
	var prev_sin: float = sin(_anim_t)
	_anim_t += delta * walk_rate

	# 2.5D 脚步轻尘（六帧行走表在精准落地帧触发；无六帧表时按正弦步频后备触发）
	if is_walking and not is_lying_down and _walk_sheet_25d == null:
		if (prev_sin < 0.0 and sin(_anim_t) >= 0.0) or (prev_sin > 0.0 and sin(_anim_t) <= 0.0):
			var puff_count: int = 2 if is_sprinting else 1
			var back_v: Vector2 = -facing_vec.normalized() if facing_vec.length_squared() > 0.01 else Vector2(-float(facing), 0.0)
			for _pi: int in range(puff_count):
				_dust_puffs.append({
					"pos": Vector2(back_v.x * randf_range(6.0, 14.0), back_v.y * randf_range(2.0, 6.0) - 2.0),
					"vel": Vector2(back_v.x * randf_range(22.0, 52.0 if is_sprinting else 34.0), back_v.y * randf_range(10.0, 22.0) - randf_range(6.0, 16.0)),
					"life": 0.36,
					"max_life": 0.36,
					"r": randf_range(3.2, 6.2 if is_sprinting else 4.8)
				})
	for i: int in range(_dust_puffs.size() - 1, -1, -1):
		_dust_puffs[i]["life"] -= delta
		_dust_puffs[i]["pos"] += _dust_puffs[i]["vel"] * delta
		if _dust_puffs[i]["life"] <= 0.0:
			_dust_puffs.remove_at(i)

	# 纪绯电锯火花
	if char_id == "jifei" and dark_mode and not is_lying_down:
		if randf() < delta * 26.0:
			var s_dir: float = float(facing)
			_sparks.append({
				"pos": Vector2(s_dir * randf_range(28.0, 62.0), -86.0 + randf_range(-6.0, 6.0)),
				"vel": Vector2(-s_dir * randf_range(35.0, 90.0), randf_range(-75.0, -15.0)),
				"life": 0.24,
				"max_life": 0.24
			})
	for i: int in range(_sparks.size() - 1, -1, -1):
		_sparks[i]["life"] -= delta
		_sparks[i]["pos"] += _sparks[i]["vel"] * delta
		_sparks[i]["vel"].y += 220.0 * delta
		if _sparks[i]["life"] <= 0.0:
			_sparks.remove_at(i)

	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_text = ""

	# 更新 2.5D 角色渲染姿态
	if _has_tex and _sprite:
		var s: float = float(facing)
		var tremble_x: float = sin(_idle_t * 36.0) * 1.5 * knife_raise if knife_raise > 0.6 else 0.0

		if char_id == "cat" and _walk_sheet != null:
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = 0.0
			_sprite.position = Vector2.ZERO
			if is_walking:
				_frame_timer += delta * 6.5
				_current_frame = int(floor(_frame_timer)) % 2
				_apply_sheet("walk", _walk_sheet, 2, _current_frame)
			else:
				_frame_timer = 0.0
				_current_frame = 0
				_apply_sheet("idle", _walk_sheet, 2, 0)
		elif is_lying_down:
			var lie_tex: Texture2D = GameAssets.get_sprite("luchen_lying")
			if lie_tex:
				_sprite.hframes = 1
				_sprite.vframes = 1
				_sprite.frame = 0
				if _sprite.texture != lie_tex:
					_sprite.texture = lie_tex
				var lsc: float = 166.0 / maxf(1.0, float(lie_tex.get_width()))
				_sprite.flip_h = (facing < 0)
				_sprite.rotation = 0.0
				_sprite.offset = Vector2(0.0, -float(lie_tex.get_height()) * 0.5)
				_sprite.position = Vector2(0.0, 2.0 + sin(_idle_t * 1.8) * 1.2)
				_sprite.scale = Vector2(lsc, lsc * (1.0 + sin(_idle_t * 1.8) * 0.015))
				if _shader_mat:
					_shader_mat.set_shader_parameter("frame_count", 1.0)
			else:
				var fallback_t: Texture2D = _dir_sheet_25d if _dir_sheet_25d != null else _idle_tex
				_apply_sheet("idle", fallback_t, 3 if _dir_sheet_25d != null else 1, 1 if _dir_sheet_25d != null else 0)
				var base_sc_l: float = _get_target_height() / maxf(1.0, float(fallback_t.get_height()))
				_sprite.flip_h = false
				_sprite.rotation = -PI * 0.48 * s
				_sprite.position = Vector2(26.0 * s, -18.0 + sin(_idle_t * 1.8) * 1.0)
				_sprite.scale = Vector2(base_sc_l * 0.94, base_sc_l * 0.94)
		elif knife_raise > 0.05 and _knife_sheet != null:
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(tremble_x, 0.0)
			_current_frame = 1 if knife_raise >= 0.52 else 0
			_apply_sheet("knife", _knife_sheet, 2, _current_frame)
		elif is_dragging and (_crouch_sheet != null or _drag_sheet != null):
			_sprite.flip_h = (facing < 0)
			var heave_x: float = (sin(_frame_timer * PI) * 3.0 * (-s)) if is_walking else 0.0
			_sprite.rotation = lerpf(_sprite.rotation, 0.12 * s, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(heave_x, 8.0)
			if _crouch_sheet != null:
				if is_walking:
					_frame_timer += delta * 5.2
					_current_frame = 1 + (int(floor(_frame_timer)) % 2)
					_apply_sheet("crouch_walk", _crouch_sheet, 3, _current_frame)
				else:
					_frame_timer = 0.0
					_current_frame = 0
					_apply_sheet("crouch", _crouch_sheet, 3, 0)
			else:
				if is_walking:
					_frame_timer += delta * 5.6
					_current_frame = int(floor(_frame_timer)) % 2
				else:
					_frame_timer = 0.0
					_current_frame = 0
				_apply_sheet("drag", _drag_sheet, 2, _current_frame)
		elif dark_mode and _chainsaw_sheet != null:
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(sin(_idle_t * 44.0) * 0.9, cos(_idle_t * 38.0) * 0.6)
			if is_walking:
				_frame_timer += delta * 7.5
				_current_frame = int(floor(_frame_timer)) % 2
			else:
				_frame_timer = 0.0
				_current_frame = 0
			_apply_sheet("chainsaw", _chainsaw_sheet, 2, _current_frame)
		elif _walk_sheet_25d != null:
			# 2.5D 六帧三向精细行走动画表（行 0=前3/4, 1=侧3/4, 2=后3/4; 列 0=待机, 列 1..5=连贯步态循环）
			var dfw: Vector2i = _pick_25d_frame_and_flip()
			var is_ghost_w: bool = (char_id == "guqinglan" or char_id == "faceless_ghost")
			var col_idx: int = 0
			if is_walking or is_ghost_w:
				var fps: float = 6.2 if is_ghost_w else (13.5 if is_sprinting else (6.5 if is_crouching else 9.2))
				_walk25d_phase = fmod(_walk25d_phase + delta * fps, 5.0)
				col_idx = 1 + int(floor(_walk25d_phase))
				# 精确踩点（列 1 与列 4 为左右脚落地瞬间）同步触发轻微脚步尘
				if is_walking and not is_ghost_w and col_idx != _last_walk25d_col and (col_idx == 1 or col_idx == 4):
					var bv: Vector2 = -facing_vec.normalized() if facing_vec.length_squared() > 0.01 else Vector2(-s, 0.0)
					_dust_puffs.append({
						"pos": Vector2(bv.x * randf_range(5.0, 12.0), bv.y * randf_range(2.0, 5.0) - 2.0),
						"vel": Vector2(bv.x * randf_range(20.0, 48.0 if is_sprinting else 30.0), bv.y * randf_range(8.0, 18.0) - randf_range(5.0, 13.0)),
						"life": 0.34, "max_life": 0.34, "r": randf_range(3.0, 5.6 if is_sprinting else 4.2)
					})
				_last_walk25d_col = col_idx
			else:
				_walk25d_phase = 0.0
				_last_walk25d_col = 0
				col_idx = 0
			_apply_sheet("walk25d", _walk_sheet_25d, 6, dfw.x * 6 + col_idx, 3)
			_sprite.flip_h = (dfw.y == 1)
			var cell_h_w: float = float(_walk_sheet_25d.get_height()) / 3.0
			var base_sc_w: float = _get_target_height() / maxf(1.0, cell_h_w)
			var ghost_bob_w: float = (sin(_idle_t * 2.4) * 3.5 + 6.0) if is_ghost_w else 0.0
			var sprint_hop_w: float = absf(sin(_anim_t)) * 3.2 * _sprint_blend if not is_ghost_w else 0.0
			var breath_sy_w: float = 1.0 + sin(_idle_t * 2.6) * 0.011 * (1.0 - _walk_blend)
			var crouch_sy_w: float = lerpf(1.0, 0.80, _crouch_blend) if not is_ghost_w else 1.0
			var target_rot_w: float = 0.0
			if is_walking and is_sprinting and not is_ghost_w:
				target_rot_w = 0.042 * clampf(facing_vec.x, -1.0, 1.0)
			elif is_crouching:
				target_rot_w = 0.055 * s
			elif knife_raise > 0.3:
				target_rot_w = -0.05 * knife_raise * s
			_sprite.rotation = lerpf(_sprite.rotation, target_rot_w, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(tremble_x, -sprint_hop_w - ghost_bob_w + lerpf(0.0, 12.0, _crouch_blend))
			_sprite.scale = Vector2(base_sc_w, base_sc_w * breath_sy_w * crouch_sy_w)
		elif _dir_sheet_25d != null:
			# 2.5D 手绘三向精灵后备渲染
			var df: Vector2i = _pick_25d_frame_and_flip()
			_apply_sheet("dir25d", _dir_sheet_25d, 3, df.x, 1)
			_sprite.flip_h = (df.y == 1)
			var base_sc: float = _get_target_height() / maxf(1.0, float(_dir_sheet_25d.get_height()))
			var is_ghost: bool = (char_id == "guqinglan" or char_id == "faceless_ghost")
			var step_hop: float = absf(sin(_anim_t)) * (8.5 if is_sprinting else 5.2) * _walk_blend
			var ghost_bob: float = (sin(_idle_t * 2.4) * 5.0 + 7.0) if is_ghost else 0.0
			var breath_sy: float = 1.0 + sin(_idle_t * 2.6) * 0.014 * (1.0 - _walk_blend)
			var stride_squash: float = 1.0 - absf(sin(_anim_t)) * (0.045 if is_sprinting else 0.025) * _walk_blend
			var crouch_sy: float = lerpf(1.0, 0.80, _crouch_blend) if not is_ghost else 1.0
			var target_rot: float = 0.0
			if is_walking and not is_ghost:
				var sway: float = sin(_anim_t) * (0.048 if is_sprinting else 0.028)
				var lean: float = (0.055 if is_sprinting else 0.022) * clampf(facing_vec.x, -1.0, 1.0)
				target_rot = sway + lean
			elif is_crouching:
				target_rot = 0.06 * s
			elif knife_raise > 0.3:
				target_rot = -0.05 * knife_raise * s
			_sprite.rotation = lerpf(_sprite.rotation, target_rot, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(tremble_x, -step_hop - ghost_bob + lerpf(0.0, 12.0, _crouch_blend))
			_sprite.scale = Vector2(base_sc * (1.0 + (1.0 - stride_squash) * 0.45), base_sc * breath_sy * stride_squash * crouch_sy)
		else:
			# 兼容后备
			_apply_sheet("idle", _idle_tex, 1, 0, 1)
			var base_sc2: float = _get_target_height() / maxf(1.0, float(_idle_tex.get_height()))
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = 0.0
			_sprite.position = Vector2(tremble_x, 0.0)
			_sprite.scale = Vector2(base_sc2, base_sc2 * lerpf(1.0, 0.84, _crouch_blend))

		if _shader_mat:
			_shader_mat.set_shader_parameter("idle_time", _idle_t)
			_shader_mat.set_shader_parameter("dark_mode", 1.0 if dark_mode else 0.0)
			_shader_mat.set_shader_parameter("mirror_tint", 1.0 if char_id == "mirror_luchen" else 0.0)
			var ga: float = 0.88 if (char_id == "guqinglan" or char_id == "faceless_ghost") else 1.0
			_shader_mat.set_shader_parameter("ghost_alpha", ga)
			_shader_mat.set_shader_parameter("is_idle", 0.0 if (is_walking or is_dragging or knife_raise > 0.05) else 1.0)

	queue_redraw()
	if _fx_overlay:
		_fx_overlay.queue_redraw()

func _draw() -> void:
	var s: float = float(facing)

	if _sprint_blend > 0.25 and not is_lying_down:
		var wind_a: float = (_sprint_blend - 0.25) * 0.42
		var back_v: Vector2 = -facing_vec.normalized() if facing_vec.length_squared() > 0.01 else Vector2(-s, 0.0)
		for wi: int in range(3):
			var wy: float = -48.0 - float(wi) * 34.0 + sin(_idle_t * 14.0 + float(wi) * 2.1) * 4.0
			var wlen: float = 28.0 + float((wi + 1) % 2) * 18.0 + sin(_anim_t * 2.0 + float(wi)) * 8.0
			var p0 := Vector2(back_v.x * (22.0 + float(wi) * 6.0), wy)
			draw_line(p0, p0 + Vector2(back_v.x * wlen, back_v.y * wlen * 0.45), Color(0.92, 0.94, 0.98, wind_a), 1.6, true)

	for p: Dictionary in _dust_puffs:
		var a: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0) * 0.34
		draw_circle(p["pos"], float(p["r"]) * (1.4 - a), Color(0.88, 0.87, 0.85, a))

	if char_id == "cat":
		if _has_tex:
			_draw_ellipse_on(self, Vector2(0, 2), Vector2(22, 6.5), Color(0.0, 0.0, 0.0, 0.36))
		else:
			_draw_cat(s)
		return

	# 2.5D 透视接地阴影（比 2D 更宽厚立体的斜俯视椭圆投影）
	if not is_lying_down:
		var base_sh_w: float = 26.0 if char_id == "anan" else 36.0
		var sh_w: float = base_sh_w + absf(sin(_anim_t)) * (9.0 if is_sprinting else 4.5) * _walk_blend
		_draw_ellipse_on(self, Vector2(0, 3), Vector2(sh_w, 11.5), Color(0.0, 0.0, 0.0, 0.44))

	if dark_mode or char_id == "guqinglan" or char_id == "faceless_ghost":
		var aura_a: float = 0.16 + 0.07 * sin(_idle_t * 3.8)
		_draw_ellipse_on(self, Vector2(0, -88), Vector2(58, 92), Color(0.76, 0.08, 0.14, aura_a))

func _draw_foreground_fx() -> void:
	var fx: Node2D = _fx_overlay
	var s: float = float(facing)

	if char_id == "cat":
		_draw_speech_on(fx, -64.0)
		return

	var crouch_off: float = lerpf(0.0, 36.0, _crouch_blend)

	# 1. 2.5D 八向手电筒体积光束（随角色 2.5D 朝向在地面斜俯视平面旋转照射！）
	if flashlight_on and not is_lying_down:
		var aim: Vector2 = facing_vec.normalized() if facing_vec.length_squared() > 0.01 else Vector2(s, 0.0)
		var aim_25d := Vector2(aim.x, aim.y * 0.58)
		if aim_25d.length_squared() < 0.01:
			aim_25d = Vector2(s, 0.0)
		var dir_n: Vector2 = aim_25d.normalized()
		var perp: Vector2 = Vector2(-dir_n.y, dir_n.x)
		var hand_p := Vector2(dir_n.x * 16.0, -88.0 + crouch_off + dir_n.y * 8.0 + sin(_idle_t * 2.5) * 1.6)
		var beam_len: float = 360.0
		var tip_c: Vector2 = hand_p + dir_n * beam_len
		var mid_c: Vector2 = hand_p + dir_n * (beam_len * 0.72)

		fx.draw_colored_polygon(PackedVector2Array([
			hand_p + dir_n * 8.0 - perp * 4.0,
			tip_c - perp * 94.0,
			tip_c + perp * 94.0,
			hand_p + dir_n * 8.0 + perp * 4.0
		]), Color(1.0, 0.96, 0.82, 0.14))
		fx.draw_colored_polygon(PackedVector2Array([
			hand_p + dir_n * 8.0 - perp * 2.5,
			mid_c - perp * 48.0,
			mid_c + perp * 48.0,
			hand_p + dir_n * 8.0 + perp * 2.5
		]), Color(1.0, 0.98, 0.88, 0.15))
		fx.draw_line(hand_p - dir_n * 4.0, hand_p + dir_n * 12.0, Color(0.22, 0.25, 0.30), 5.5, true)
		fx.draw_circle(hand_p + dir_n * 12.0, 4.2, Color(1.0, 0.97, 0.86, 0.92))

	# 2. 凌晨两点林微举刀特写
	if knife_raise > 0.02 and not is_lying_down:
		var k: float = clampf(knife_raise, 0.0, 1.0)
		if _knife_sheet != null:
			var tip_p := Vector2(-4.0 * s, -148.0 + crouch_off) if k >= 0.52 else Vector2(24.0 * s, -74.0 + crouch_off)
			if k > 0.35:
				var arc_a: float = (k - 0.35) * 0.62
				fx.draw_arc(Vector2(0.0, -146.0 + crouch_off), 48.0, -PI * 0.88 if s > 0 else -PI * 0.12, -PI * 0.12 if s > 0 else -PI * 0.88, 18, Color(0.96, 0.18, 0.22, arc_a), 2.6, true)
			var glint_r: float = (6.5 + sin(_idle_t * 12.0) * 2.2) * (0.55 + 0.65 * k)
			fx.draw_circle(tip_p, glint_r * 0.48, Color(1.0, 0.94, 0.94, 0.78))
			fx.draw_line(tip_p - Vector2(glint_r, 0), tip_p + Vector2(glint_r, 0), Color(1.0, 0.96, 0.98, 0.92), 1.6, true)
			fx.draw_line(tip_p - Vector2(0, glint_r), tip_p + Vector2(0, glint_r), Color(1.0, 0.96, 0.98, 0.92), 1.6, true)

	# 3. 纪绯电锯火花
	if char_id == "jifei" and dark_mode and not is_lying_down:
		for sp: Dictionary in _sparks:
			var sa: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
			fx.draw_circle(sp["pos"], 2.2 * sa + 0.8, Color(1.0, 0.78, 0.32, sa))

	# 4. Day 7 终局铁链（贴合躯干与手腕下垂弧度，避免遮挡面部）
	if is_chained:
		var rattle: float = sin(_idle_t * 6.5) * 1.2
		var chain_ys: Array[float] = [-42.0, -72.0, -98.0]
		for i: int in range(chain_ys.size()):
			var cy: float = chain_ys[i] + rattle * (1.0 if i % 2 == 0 else -1.0)
			var pts := PackedVector2Array()
			for s_i: int in range(7):
				var t: float = float(s_i) / 6.0
				var cx: float = lerpf(-21.0, 21.0, t)
				var sag: float = sin(t * PI) * 7.0 + (t - 0.5) * 4.0
				pts.append(Vector2(cx, cy + sag))
			fx.draw_polyline(pts, Color(0.12, 0.13, 0.16, 0.92), 4.6, true)
			fx.draw_polyline(pts, Color(0.42, 0.45, 0.52, 0.85), 2.0, true)
			for p: Vector2 in pts:
				fx.draw_circle(p, 2.1, Color(0.64, 0.68, 0.75, 0.80))
				fx.draw_circle(p, 0.9, Color(0.10, 0.11, 0.14, 0.95))

	# 5. 拖拽动感线
	if is_dragging and is_walking:
		var pull_a: float = 0.26 + 0.14 * absf(sin(_anim_t * 2.0))
		for j: int in range(3):
			var ly: float = -66.0 - float(j) * 18.0
			fx.draw_line(Vector2(-24.0 * s, ly), Vector2(-42.0 * s, ly + 4.0), Color(0.92, 0.94, 0.98, pull_a), 1.8, true)

	# 6. 头顶名牌与气泡
	var crouch_head_drop: float = lerpf(0.0, 36.0, _crouch_blend)
	var top_y: float = -76.0 if is_lying_down else (-_get_target_height() + crouch_head_drop - 10.0)
	_draw_name_tag_on(fx, top_y)
	_draw_speech_on(fx, top_y - 24.0)

func _draw_name_tag_on(canvas: Node2D, y_pos: float) -> void:
	if display_name == "" or char_id == "luchen":
		return
	var font: Font = GameState.ui_theme.default_font
	if not font:
		return
	var col: Color = Color(0.96, 0.46, 0.48, 0.94) if dark_mode else Color(0.94, 0.92, 0.86, 0.86)
	canvas.draw_string(font, Vector2(-60, y_pos), display_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, col)

func _draw_speech_on(canvas: Node2D, y_pos: float) -> void:
	if _speech_text == "":
		return
	var font: Font = GameState.ui_theme.default_font
	if not font:
		return
	var w: float = clampf(float(_speech_text.length()) * 14.5 + 32.0, 118.0, 340.0)
	var h: float = 34.0
	var rect := Rect2(Vector2(-w * 0.5, y_pos - h), Vector2(w, h))
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0.0, 0.0, 0.0, 0.44))
	canvas.draw_rect(rect, Color(0.07, 0.085, 0.12, 0.92))
	canvas.draw_rect(rect, Color(0.86, 0.78, 0.60, 0.55), false, 1.2)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-6, y_pos),
		Vector2(6, y_pos),
		Vector2(0, y_pos + 7)
	]), Color(0.07, 0.085, 0.12, 0.92))
	canvas.draw_string(font, rect.position + Vector2(10, 22), _speech_text, HORIZONTAL_ALIGNMENT_CENTER, w - 20, 13, _speech_color)

func _draw_cat(s: float) -> void:
	var bob: float = absf(sin(_anim_t)) * (3.0 if is_walking else 0.0)
	_draw_ellipse_on(self, Vector2(0, 2), Vector2(20, 6), Color(0, 0, 0, 0.35))
	var body := Color(0.94, 0.78, 0.52)
	draw_circle(Vector2(0, -14 - bob), 12.0, body)
	draw_circle(Vector2(10 * s, -22 - bob), 8.5, body)
	draw_colored_polygon(PackedVector2Array([Vector2(6 * s, -28 - bob), Vector2(9 * s, -36 - bob), Vector2(13 * s, -28 - bob)]), body)
	draw_circle(Vector2(13 * s, -23 - bob), 1.8, Color(0.14, 0.14, 0.16))
	draw_line(Vector2(-10 * s, -16 - bob), Vector2(-20 * s, -28 - bob + sin(_idle_t * 4.0) * 4.0), body, 3.2, true)

func _draw_ellipse_on(canvas: Node2D, center: Vector2, radii: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in range(20):
		var a: float = float(i) / 20.0 * TAU
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	canvas.draw_colored_polygon(pts, col)
