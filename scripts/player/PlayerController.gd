class_name PlayerController
extends Node2D

signal moved(new_x: float)
signal dashed(dir: int)
signal flashlight_toggled(is_on: bool)

@export var min_x: float = 80.0
@export var max_x: float = 1200.0
@export var walk_speed: float = 215.0
@export var sprint_speed: float = 345.0

var sprite: CharacterSprite
var can_move: bool = true
var input_blocked: bool = false
var is_holding_breath: bool = false
var is_hidden: bool = false
var is_dashing: bool = false
var stamina: float = 100.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var dash_dir: int = 1
var flashlight_on: bool = false

var _step_timer: float = 0.0

func _ready() -> void:
	sprite = CharacterSprite.new()
	sprite.char_id = "luchen"
	sprite.display_name = ""
	add_child(sprite)

func set_bounds(left_x: float, right_x: float) -> void:
	min_x = left_x
	max_x = right_x
	position.x = clampf(position.x, min_x, max_x)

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
		return

	if is_dashing:
		dash_timer -= delta
		sprite.is_walking = true
		sprite.is_sprinting = true
		position.x = clampf(position.x + dash_dir * 580.0 * delta, min_x, max_x)
		if dash_timer <= 0.0:
			is_dashing = false
		moved.emit(position.x)
		return

	var axis := Input.get_axis("move_left", "move_right")
	if is_hidden:
		if absf(axis) > 0.25:
			set_hidden(false)
		else:
			sprite.is_walking = false
			sprite.is_sprinting = false
			return
	if is_holding_breath:
		axis *= 0.25 # 屏息潜行时极慢挪动

	if absf(axis) > 0.05:
		var dir := 1 if axis > 0.0 else -1
		sprite.facing = dir
		sprite.is_walking = true

		# Shift 疾跑 / 快速闪避冲刺
		var sprinting := Input.is_action_pressed("sprint") and stamina > 10.0 and not is_holding_breath
		sprite.is_sprinting = sprinting
		if Input.is_action_just_pressed("sprint") and dash_cooldown <= 0.0 and stamina >= 25.0 and not is_holding_breath:
			is_dashing = true
			dash_dir = dir
			dash_timer = 0.34
			dash_cooldown = 0.55
			stamina = maxf(0.0, stamina - 25.0)
			AudioManager.play_sfx("breath")
			dashed.emit(dir)
			return

		var decay_penalty := 1.0 - GameState.body_decay * 0.16
		var spd := (sprint_speed if sprinting else walk_speed) * decay_penalty
		if sprinting:
			stamina = maxf(0.0, stamina - 26.0 * delta)
		else:
			stamina = minf(100.0, stamina + 18.0 * delta)

		position.x = clampf(position.x + axis * spd * delta, min_x, max_x)
		moved.emit(position.x)

		_step_timer -= delta * (1.45 if sprinting else 1.0)
		if _step_timer <= 0.0:
			_step_timer = 0.36
			AudioManager.play_sfx("footstep")
	else:
		sprite.is_walking = false
		sprite.is_sprinting = false
		stamina = minf(100.0, stamina + 24.0 * delta)
