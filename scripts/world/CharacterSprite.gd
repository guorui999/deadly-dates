class_name CharacterSprite
extends Node2D

# 高清手绘二次元逐帧精灵 + 60fps 氛围着色器与前景动作道具层
# 特点：完整不切分的手绘逐帧行走/疾跑/蹲伏精灵表（零断腿、零剪裙子）、前景独立 FX 层确保举刀/电锯/锁链/手电/气泡绝不被遮挡
@export var char_id: String = "luchen":
	set(v):
		char_id = v
		_refresh_sprite_tex()
@export var display_name: String = "陆沉"
@export var facing: int = 1 # 1 右, -1 左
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

	# 前景特效与道具层：z_index 在立绘之前，保证举刀、电锯、锁链、手电、气泡永远清晰可见
	_fx_overlay = Node2D.new()
	_fx_overlay.z_index = 2
	_fx_overlay.draw.connect(_draw_foreground_fx)
	add_child(_fx_overlay)

	_refresh_sprite_tex()

func _refresh_sprite_tex() -> void:
	if not _sprite:
		return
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

	_idle_tex = GameAssets.get_sprite(char_id)
	_walk_sheet = GameAssets.get_anim_sheet(char_id, "walk")
	_run_sheet = GameAssets.get_anim_sheet(char_id, "run")
	_crouch_sheet = GameAssets.get_anim_sheet(char_id, "crouch")
	_knife_sheet = GameAssets.get_anim_sheet(char_id, "knife")
	_drag_sheet = GameAssets.get_anim_sheet(char_id, "drag")
	_chainsaw_sheet = GameAssets.get_anim_sheet(char_id, "chainsaw")

	if _idle_tex:
		_has_tex = true
		_sprite.visible = true
		_apply_sheet("idle", _idle_tex, 1, 0)
	else:
		_has_tex = false
		_sprite.visible = false

func _apply_sheet(anim_key: String, tex: Texture2D, hframes_cnt: int, frame_idx: int) -> void:
	if not _sprite or tex == null:
		return
	if _sprite.texture != tex or _sprite.hframes != hframes_cnt:
		_sprite.texture = tex
		_sprite.hframes = hframes_cnt
		_sprite.vframes = 1
		var target_h: float = _get_target_height()
		var sc: float = target_h / maxf(1.0, float(tex.get_height()))
		_sprite.scale = Vector2(sc, sc)
		_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 4.0)
	_sprite.frame = clampi(frame_idx, 0, maxi(0, hframes_cnt - 1))
	_active_anim = anim_key
	if _shader_mat:
		_shader_mat.set_shader_parameter("frame_count", float(hframes_cnt))

func _get_target_height() -> float:
	match char_id:
		"cat": return 58.0
		"anan": return 132.0
		"luchen", "mirror_luchen": return 188.0
		"shenman", "baijin", "guqinglan": return 180.0
		"jifei", "faceless_ghost": return 178.0
		_: return 172.0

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

func _process(delta: float) -> void:
	_idle_t += delta
	_walk_blend = lerpf(_walk_blend, 1.0 if is_walking else 0.0, minf(1.0, delta * 12.0))
	_sprint_blend = lerpf(_sprint_blend, 1.0 if (is_walking and is_sprinting) else 0.0, minf(1.0, delta * 10.0))
	_crouch_blend = lerpf(_crouch_blend, 1.0 if is_crouching else 0.0, minf(1.0, delta * 14.0))

	var walk_rate: float = lerpf(8.0, 13.5, _sprint_blend) if is_walking else 2.2
	var prev_sin: float = sin(_anim_t)
	_anim_t += delta * walk_rate

	# 脚步轻尘（疾跑时更密集、粒子更有冲劲）
	if is_walking and not is_lying_down:
		if (prev_sin < 0.0 and sin(_anim_t) >= 0.0) or (prev_sin > 0.0 and sin(_anim_t) <= 0.0):
			var puff_count: int = 2 if is_sprinting else 1
			for _pi: int in range(puff_count):
				_dust_puffs.append({
					"pos": Vector2(-facing * randf_range(6.0, 16.0), -2.0),
					"vel": Vector2(-facing * randf_range(22.0, 56.0 if is_sprinting else 36.0), randf_range(-22.0 if is_sprinting else -14.0, -5.0)),
					"life": 0.36,
					"max_life": 0.36,
					"r": randf_range(3.2, 6.2 if is_sprinting else 4.8)
				})
	for i: int in range(_dust_puffs.size() - 1, -1, -1):
		_dust_puffs[i]["life"] -= delta
		_dust_puffs[i]["pos"] += _dust_puffs[i]["vel"] * delta
		if _dust_puffs[i]["life"] <= 0.0:
			_dust_puffs.remove_at(i)

	# 纪绯电锯飞溅火花粒子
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

	# 更新完整逐帧精灵姿态（绝不切割腿部或裙摆）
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
				_apply_sheet("idle", _idle_tex, 1, 0)
				var base_sc_l: float = _get_target_height() / maxf(1.0, float(_idle_tex.get_height()))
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
			var vib_c := Vector2(sin(_idle_t * 44.0) * 0.9, cos(_idle_t * 38.0) * 0.6)
			_sprite.position = vib_c
			if is_walking:
				_frame_timer += delta * 7.5
				_current_frame = int(floor(_frame_timer)) % 2
			else:
				_frame_timer = 0.0
				_current_frame = 0
			_apply_sheet("chainsaw", _chainsaw_sheet, 2, _current_frame)
		elif is_crouching and _crouch_sheet != null:
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(tremble_x, 0.0)
			if is_walking:
				_frame_timer += delta * 6.0
				var c_step: int = 1 + (int(floor(_frame_timer)) % 2)
				_current_frame = c_step
				_apply_sheet("crouch_walk", _crouch_sheet, 3, c_step)
			else:
				_frame_timer = 0.0
				_current_frame = 0
				_apply_sheet("crouch", _crouch_sheet, 3, 0)
		elif is_walking and is_sprinting and _run_sheet != null:
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, minf(1.0, delta * 14.0))
			_sprite.position = Vector2(tremble_x, 0.0)
			_frame_timer += delta * 10.5
			_current_frame = int(floor(_frame_timer)) % 4
			_apply_sheet("run", _run_sheet, 4, _current_frame)
		elif is_walking and _walk_sheet != null:
			_sprite.flip_h = (facing < 0)
			_sprite.rotation = lerpf(_sprite.rotation, (0.04 * s) if is_sprinting else 0.0, minf(1.0, delta * 12.0))
			_sprite.position = Vector2(tremble_x, 0.0)
			var fps: float = 10.5 if is_sprinting else 7.2
			_frame_timer += delta * fps
			_current_frame = int(floor(_frame_timer)) % 4
			_apply_sheet("walk", _walk_sheet, 4, _current_frame)
		else:
			_frame_timer = 0.0
			_current_frame = 0
			_apply_sheet("idle", _idle_tex, 1, 0)
			var base_sc: float = _get_target_height() / maxf(1.0, float(_idle_tex.get_height()))
			_sprite.flip_h = (facing < 0)
			var is_ghost: bool = (char_id == "guqinglan" or char_id == "faceless_ghost")
			var bob: float = (sin(_idle_t * 2.4) * 5.0 + 6.0) if is_ghost else 0.0
			var target_rot: float = 0.0
			if is_ghost and is_walking:
				target_rot = 0.05 * s
			elif is_crouching:
				target_rot = 0.08 * s
			elif knife_raise > 0.3:
				target_rot = -0.05 * knife_raise * s
			_sprite.rotation = lerpf(_sprite.rotation, target_rot, minf(1.0, delta * 12.0))
			var crouch_sy: float = lerpf(1.0, 0.84, _crouch_blend) if not is_ghost else 1.0
			_sprite.position = Vector2(tremble_x, -bob)
			_sprite.scale = Vector2(base_sc, base_sc * crouch_sy)

		if _shader_mat:
			_shader_mat.set_shader_parameter("idle_time", _idle_t)
			_shader_mat.set_shader_parameter("dark_mode", 1.0 if dark_mode else 0.0)
			_shader_mat.set_shader_parameter("mirror_tint", 1.0 if char_id == "mirror_luchen" else 0.0)
			var ga: float = 0.88 if (char_id == "guqinglan" or char_id == "faceless_ghost") else 1.0
			_shader_mat.set_shader_parameter("ghost_alpha", ga)

	queue_redraw()
	if _fx_overlay:
		_fx_overlay.queue_redraw()

# 背景层绘制（位于立绘背后：脚步尘土、疾跑风痕、地面投影、角色背后气场光环、小猫本体）
func _draw() -> void:
	var s: float = float(facing)

	# 疾跑高速风痕线
	if _sprint_blend > 0.25 and not is_lying_down:
		var wind_a: float = (_sprint_blend - 0.25) * 0.42
		for wi: int in range(3):
			var wy: float = -48.0 - float(wi) * 34.0 + sin(_idle_t * 14.0 + float(wi) * 2.1) * 4.0
			var wlen: float = 28.0 + float((wi + 1) % 2) * 18.0 + sin(_anim_t * 2.0 + float(wi)) * 8.0
			var x_start: float = -s * (22.0 + float(wi) * 6.0)
			draw_line(Vector2(x_start, wy), Vector2(x_start - s * wlen, wy), Color(0.92, 0.94, 0.98, wind_a), 1.6, true)

	for p: Dictionary in _dust_puffs:
		var a: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0) * 0.34
		draw_circle(p["pos"], float(p["r"]) * (1.4 - a), Color(0.88, 0.87, 0.85, a))

	if char_id == "cat":
		if _has_tex:
			_draw_ellipse_on(self, Vector2(0, 2), Vector2(22, 5.5), Color(0.0, 0.0, 0.0, 0.34))
		else:
			_draw_cat(s)
		return

	# 地面柔和接触投影（躺姿在床上不画地面黑影，避免压在被子上）
	if not is_lying_down:
		var base_sh_w: float = 24.0 if char_id == "anan" else 34.0
		var sh_w: float = base_sh_w + absf(sin(_anim_t)) * (10.0 if is_sprinting else 5.0) * _walk_blend
		_draw_ellipse_on(self, Vector2(0, 2), Vector2(sh_w, 7.5), Color(0.0, 0.0, 0.0, 0.42))

	# 里状态/厉鬼暗红压迫气场光环（角色背后）
	if dark_mode or char_id == "guqinglan" or char_id == "faceless_ghost":
		var aura_a: float = 0.16 + 0.07 * sin(_idle_t * 3.8)
		_draw_ellipse_on(self, Vector2(0, -90), Vector2(58, 92), Color(0.76, 0.08, 0.14, aura_a))

# 前景层绘制（位于立绘正前方：举刀特写、电锯火花、缠身锁链、手电光束、拖拽动感、名牌与气泡）
func _draw_foreground_fx() -> void:
	var fx: Node2D = _fx_overlay
	var s: float = float(facing)

	if char_id == "cat":
		_draw_speech_on(fx, -64.0)
		return

	var crouch_off: float = lerpf(0.0, 38.0, _crouch_blend)

	# 1. 手电筒机身 + 体积光束（角色手部前侧发出）
	if flashlight_on and not is_lying_down:
		var hand_p := Vector2(18.0 * s, -92.0 + crouch_off + sin(_idle_t * 2.5) * 1.6)
		var beam_len: float = 380.0
		# 外层柔和锥光
		fx.draw_colored_polygon(PackedVector2Array([
			hand_p + Vector2(10.0 * s, -3.0),
			hand_p + Vector2(beam_len * s, -96.0),
			hand_p + Vector2(beam_len * s, 102.0),
			hand_p + Vector2(10.0 * s, 3.0)
		]), Color(1.0, 0.96, 0.82, 0.13))
		# 内层高亮核心光束
		fx.draw_colored_polygon(PackedVector2Array([
			hand_p + Vector2(10.0 * s, -2.0),
			hand_p + Vector2(beam_len * 0.72 * s, -48.0),
			hand_p + Vector2(beam_len * 0.72 * s, 52.0),
			hand_p + Vector2(10.0 * s, 2.0)
		]), Color(1.0, 0.98, 0.88, 0.14))
		# 金属手电筒实体
		fx.draw_line(hand_p - Vector2(4.0 * s, 0.0), hand_p + Vector2(12.0 * s, 0.0), Color(0.22, 0.25, 0.30), 5.5, true)
		fx.draw_circle(hand_p + Vector2(12.0 * s, 0.0), 4.2, Color(1.0, 0.97, 0.86, 0.92))

	# 2. 凌晨两点林微举刀特写（已有手绘举刀精灵表时仅叠加猩红警示弧与刀尖寒芒）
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
		else:
			var tremor := Vector2(sin(_idle_t * 34.0), cos(_idle_t * 29.0)) * (1.4 * k)
			var grip := Vector2(22.0 * s, -82.0 + crouch_off - k * 76.0) + tremor
			var blade_ang: float = lerpf(0.55, -1.12, k)
			var dir_v := Vector2(cos(blade_ang) * s, sin(blade_ang))
			var perp_v := Vector2(-dir_v.y, dir_v.x)
			if k > 0.35:
				var arc_a2: float = (k - 0.35) * 0.65
				fx.draw_arc(grip + Vector2(-10.0 * s, 18.0), 46.0, -PI * 0.85 if s > 0 else -PI * 0.15, -PI * 0.15 if s > 0 else -PI * 0.85, 18, Color(0.96, 0.18, 0.22, arc_a2), 3.0, true)
			var handle_end: Vector2 = grip - dir_v * 14.0
			fx.draw_line(handle_end, grip, Color(0.14, 0.12, 0.14), 5.5, true)
			fx.draw_line(grip - perp_v * 5.5, grip + perp_v * 5.5, Color(0.72, 0.74, 0.80), 2.8, true)
			var tip: Vector2 = grip + dir_v * 38.0
			var mid_back: Vector2 = grip + dir_v * 20.0 + perp_v * 4.5
			var mid_edge: Vector2 = grip + dir_v * 16.0 - perp_v * 3.8
			var blade_poly := PackedVector2Array([grip + perp_v * 3.2, mid_back, tip, mid_edge, grip - perp_v * 2.5])
			fx.draw_colored_polygon(blade_poly, Color(0.90, 0.94, 0.99, 0.98))
			fx.draw_line(grip + perp_v * 2.0, tip, Color(1.0, 1.0, 1.0, 0.95), 1.8, true)
			fx.draw_line(grip - perp_v * 2.0, tip, Color(0.94, 0.16, 0.22, 0.78), 1.6, true)
			var glint_r2: float = (7.0 + sin(_idle_t * 12.0) * 2.5) * (0.55 + 0.65 * k)
			fx.draw_circle(tip, glint_r2 * 0.52, Color(1.0, 0.94, 0.94, 0.75))
			fx.draw_line(tip - Vector2(glint_r2, 0), tip + Vector2(glint_r2, 0), Color(1.0, 0.96, 0.98, 0.90), 1.6, true)
			fx.draw_line(tip - Vector2(0, glint_r2), tip + Vector2(0, glint_r2), Color(1.0, 0.96, 0.98, 0.90), 1.6, true)

	# 3. 纪绯红黑电锯 + 飞溅火花（已有手绘持锯精灵表时仅叠加动态飞溅火花）
	if char_id == "jifei" and dark_mode and not is_lying_down:
		if _chainsaw_sheet == null:
			var vib := Vector2(sin(_idle_t * 48.0) * 1.6, cos(_idle_t * 42.0) * 1.4)
			var base_p := Vector2(14.0 * s, -84.0 + crouch_off) + vib
			var bar_tip := base_p + Vector2(54.0 * s, -8.0)
			var body_rect := Rect2(base_p + Vector2(-12.0 if s > 0 else -10.0, -11.0), Vector2(22.0, 18.0))
			fx.draw_rect(body_rect, Color(0.76, 0.12, 0.18, 0.98))
			fx.draw_rect(body_rect, Color(0.12, 0.10, 0.12), false, 1.6)
			fx.draw_line(base_p + Vector2(8.0 * s, -2.0), bar_tip, Color(0.76, 0.80, 0.86), 8.5, true)
			fx.draw_line(base_p + Vector2(8.0 * s, -2.0), bar_tip, Color(0.24, 0.26, 0.30), 4.5, true)
			var tooth_phase: float = fmod(_idle_t * 24.0, 1.0)
			for ti: int in range(5):
				var frac: float = clampf((float(ti) + tooth_phase) / 5.0, 0.08, 0.96)
				var tp: Vector2 = (base_p + Vector2(8.0 * s, -2.0)).lerp(bar_tip, frac)
				fx.draw_circle(tp + Vector2(0, -5.0), 1.8, Color(0.95, 0.96, 0.98))
				fx.draw_circle(tp + Vector2(0, 5.0), 1.8, Color(0.95, 0.96, 0.98))
		for sp: Dictionary in _sparks:
			var sa: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
			fx.draw_circle(sp["pos"], 2.2 * sa + 0.8, Color(1.0, 0.78, 0.32, sa))

	# 4. Day 7 终局林微缠满重型铁链（前景清晰缠绕角色身体）
	if is_chained:
		var rattle: float = sin(_idle_t * 7.5) * 1.6
		for i: int in range(5):
			var cy: float = -34.0 - float(i) * 26.0 + rattle * (1.0 if i % 2 == 0 else -1.0)
			var p1 := Vector2(-34.0, cy - 8.0)
			var p2 := Vector2(34.0, cy + 8.0)
			fx.draw_line(p1, p2, Color(0.16, 0.18, 0.22, 0.95), 6.2, true)
			fx.draw_line(p1, p2, Color(0.46, 0.50, 0.58, 0.90), 2.8, true)
			# 链环金属高光节点
			for k_i: int in range(5):
				var lp: Vector2 = p1.lerp(p2, float(k_i) / 4.0)
				fx.draw_circle(lp, 3.0, Color(0.72, 0.76, 0.84, 0.85))
				fx.draw_circle(lp, 1.4, Color(0.14, 0.16, 0.20, 0.95))

	# 5. 拖拽蓄力动感线（Day 1 序幕拖主角进主卧）
	if is_dragging and is_walking:
		var pull_a: float = (0.22 + 0.14 * absf(sin(_anim_t * 2.0))) if _drag_sheet != null else (0.35 + 0.20 * absf(sin(_anim_t * 2.0)))
		for j: int in range(3):
			var ly: float = -66.0 - float(j) * 18.0
			fx.draw_line(Vector2(-24.0 * s, ly), Vector2(-42.0 * s, ly + 4.0), Color(0.92, 0.94, 0.98, pull_a), 1.8, true)

	# 6. 头顶名牌与精致毛玻璃气泡（蹲伏时同步随身高下移）
	var crouch_head_drop: float = lerpf(0.0, 38.0, _crouch_blend)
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
	_draw_ellipse_on(self, Vector2(0, 2), Vector2(20, 5), Color(0, 0, 0, 0.35))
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
