class_name PlayerController
extends Node2D

signal moved(new_x: float)
signal moved_25d(new_pos: Vector2)
signal dashed(dir: int)
signal flashlight_toggled(is_on: bool)

@export var min_x: float = 80.0
@export var max_x: float = 1200.0
@export var min_y: float = 486.0
@export var max_y: float = 686.0
@export var walk_speed: float = 225.0
@export var sprint_speed: float = 355.0
@export var depth_speed_ratio: float = 0.66 # 2.5D 透视纵深移动比例（匹配 35° 斜俯视视角）

var sprite: CharacterSprite
var room_art_ref: RoomArtDrawer = null
var can_move: bool = true
var input_blocked: bool = false
var is_holding_breath: bool = false
var is_hidden: bool = false
var is_dashing: bool = false
var stamina: float = 100.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var dash_dir: int = 1
var dash_vec: Vector2 = Vector2.RIGHT
var flashlight_on: bool = false
var facing_vec: Vector2 = Vector2.RIGHT
var virtual_move_vec: Vector2 = Vector2.ZERO # 由触屏 360° 虚拟摇杆注入

var _step_timer: float = 0.0

func _ready() -> void:
	sprite = CharacterSprite.new()
	sprite.char_id = "luchen"
	sprite.display_name = ""
	add_child(sprite)

func set_bounds(left_x: float, right_x: float) -> void:
	min_x = left_x
	max_x = right_x
	if room_art_ref != null:
		min_y = room_art_ref.floor_top_y
		max_y = room_art_ref.floor_bottom_y
	position.x = clampf(position.x, min_x, max_x)
	position.y = clampf(position.y, min_y, max_y)
	_sync_depth_scale()

func set_bounds_25d(left_x: float, right_x: float, top_y: float, bottom_y: float) -> void:
	min_x = left_x
	max_x = right_x
	min_y = top_y
	max_y = bottom_y
	position.x = clampf(position.x, min_x, max_x)
	position.y = clampf(position.y, min_y, max_y)
	_sync_depth_scale()

func set_flashlight(on: bool) -> void:
	flashlight_on = on
	if sprite:
		sprite.flashlight_on = on
	flashlight_toggled.emit(on)

func set_hidden(hidden: bool) -> void:
	is_hidden = hidden
	if hidden and flashlight_on:
		set_flashlight(false)
	if sprite:
		sprite.is_crouching = hidden
		sprite.modulate.a = 0.26 if hidden else 1.0

func _sync_depth_scale() -> void:
	if sprite != null and room_art_ref != null:
		sprite.scene_scale = room_art_ref.get_depth_scale(position.y)

func _apply_position_25d(next_pos: Vector2) -> void:
	var p := Vector2(clampf(next_pos.x, min_x, max_x), clampf(next_pos.y, min_y, max_y))
	if room_art_ref != null:
		p = room_art_ref.resolve_obstacle_collision(p, 22.0)
		p = Vector2(clampf(p.x, min_x, max_x), clampf(p.y, min_y, max_y))
	position = p
	_sync_depth_scale()

func _get_input_vec() -> Vector2:
	var kb := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	var v: Vector2 = kb + virtual_move_vec
	if v.length() > 1.0:
		v = v.normalized()
	return v

func _physics_process(delta: float) -> void:
	if dash_cooldown > 0.0:
		dash_cooldown -= delta

	var allow_ctrl: bool = can_move and not input_blocked
	if Input.is_action_just_pressed("flashlight") and allow_ctrl:
		set_flashlight(not flashlight_on)
		AudioManager.play_sfx("interact")

	is_holding_breath = Input.is_action_pressed("hold_breath") and allow_ctrl and not is_dashing
	if sprite:
		sprite.is_crouching = is_holding_breath or is_hidden
		sprite.modulate.a = 0.26 if is_hidden else 1.0

	if not allow_ctrl:
		if sprite:
			sprite.is_walking = false
			sprite.is_sprinting = false
		_sync_depth_scale()
		return

	if is_dashing:
		dash_timer -= delta
		sprite.is_walking = true
		sprite.is_sprinting = true
		var dash_step := Vector2(dash_vec.x * 580.0, dash_vec.y * 580.0 * depth_speed_ratio) * delta
		_apply_position_25d(position + dash_step)
		if dash_timer <= 0.0:
			is_dashing = false
		moved.emit(position.x)
		moved_25d.emit(position)
		return

	var move_vec := _get_input_vec()
	if is_hidden:
		if move_vec.length() > 0.25:
			set_hidden(false)
		else:
			sprite.is_walking = false
			sprite.is_sprinting = false
			_sync_depth_scale()
			return
	if is_holding_breath:
		move_vec *= 0.28 # 屏息潜行时极慢挪动

	if move_vec.length() > 0.06:
		facing_vec = move_vec.normalized()
		if absf(move_vec.x) > 0.08:
			sprite.facing = 1 if move_vec.x > 0.0 else -1
		sprite.facing_vec = facing_vec
		sprite.is_walking = true

		# Shift 2.5D 八向疾跑 / 快速闪避冲刺（支持上下切道躲避来车与电锯冲锋！）
		var sprinting := Input.is_action_pressed("sprint") and stamina > 10.0 and not is_holding_breath
		sprite.is_sprinting = sprinting
		if Input.is_action_just_pressed("sprint") and dash_cooldown <= 0.0 and stamina >= 25.0 and not is_holding_breath:
			is_dashing = true
			dash_vec = facing_vec
			dash_dir = 1 if dash_vec.x >= 0.0 else -1
			dash_timer = 0.34
			dash_cooldown = 0.55
			stamina = maxf(0.0, stamina - 25.0)
			AudioManager.play_sfx("breath")
			dashed.emit(dash_dir)
			return

		var decay_penalty := 1.0 - GameState.body_decay * 0.16
		var spd := (sprint_speed if sprinting else walk_speed) * decay_penalty
		if sprinting:
			stamina = maxf(0.0, stamina - 26.0 * delta)
		else:
			stamina = minf(100.0, stamina + 18.0 * delta)

		var step_v := Vector2(move_vec.x * spd, move_vec.y * spd * depth_speed_ratio) * delta
		_apply_position_25d(position + step_v)
		moved.emit(position.x)
		moved_25d.emit(position)

		_step_timer -= delta * (1.45 if sprinting else 1.0)
		if _step_timer <= 0.0:
			_step_timer = 0.36
			AudioManager.play_sfx("footstep")
	else:
		sprite.is_walking = false
		sprite.is_sprinting = false
		stamina = minf(100.0, stamina + 24.0 * delta)
		_sync_depth_scale()
