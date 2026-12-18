class_name ActionQTEBar
extends Control

signal finished(success: bool)

var _active: bool = false
var _mode: String = "mash" # "mash" (连点挣脱) | "timing" (精准时机反击)
var _progress: float = 0.0
var _time_left: float = 0.0
var _decay_rate: float = 16.0
var _gain_per_tap: float = 12.0
var _combo: int = 0
var _shake_t: float = 0.0
var _input_grace: float = 0.0

# 精准时机模式参数
var _timing_cursor: float = 0.0 # 0.0 ~ 1.0
var _timing_dir: float = 1.0
var _timing_speed: float = 1.15
var _timing_zone_center: float = 0.5
var _timing_zone_half: float = 0.13
var _timing_hits: int = 0
var _timing_needed: int = 3
var _timing_misses: int = 0

var _panel: PanelContainer
var _lbl_title: Label
var _lbl_timer: Label
var _bar: ProgressBar
var _timing_view: Control
var _btn_tap: Button

class TimingStrikeView extends Control:
	var cursor: float = 0.0
	var zone_center: float = 0.5
	var zone_half: float = 0.13
	var flash_col: Color = Color(0, 0, 0, 0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 4, w, h - 8), Color(0.10, 0.12, 0.17, 0.95), true)
		draw_rect(Rect2(0, 4, w, h - 8), Color(0.50, 0.55, 0.65, 0.45), false, 1.4)
		# 精准判定金红区
		var zl := clampf(zone_center - zone_half, 0.0, 1.0) * w
		var zr := clampf(zone_center + zone_half, 0.0, 1.0) * w
		draw_rect(Rect2(zl, 4, zr - zl, h - 8), Color(0.92, 0.28, 0.30, 0.48), true)
		draw_rect(Rect2(zl, 4, zr - zl, h - 8), Color(0.98, 0.84, 0.48, 0.92), false, 2.0)
		# 游标
		var cx := clampf(cursor, 0.0, 1.0) * w
		draw_rect(Rect2(cx - 4, 0, 8, h), Color(1.0, 0.96, 0.86, 0.98), true)
		if flash_col.a > 0.02:
			draw_rect(Rect2(0, 4, w, h - 8), flash_col, true)

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.theme = GameState.ui_theme
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -255
	_panel.offset_right = 255
	_panel.offset_top = -232
	_panel.offset_bottom = -74
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.06, 0.065, 0.095, 0.94)
	p_sb.border_color = Color(0.96, 0.78, 0.44, 0.75)
	p_sb.border_width_top = 2
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(16)
	p_sb.shadow_color = Color(0, 0, 0, 0.65)
	p_sb.shadow_size = 20
	p_sb.content_margin_left = 20
	p_sb.content_margin_right = 20
	p_sb.content_margin_top = 14
	p_sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	_lbl_title = Label.new()
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 20)
	_lbl_title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.48))
	vbox.add_child(_lbl_title)

	_bar = ProgressBar.new()
	_bar.max_value = 100.0
	_bar.custom_minimum_size = Vector2(0, 26)
	vbox.add_child(_bar)

	_timing_view = TimingStrikeView.new()
	_timing_view.custom_minimum_size = Vector2(0, 32)
	_timing_view.visible = false
	vbox.add_child(_timing_view)

	_lbl_timer = Label.new()
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_timer)

	_btn_tap = Button.new()
	_btn_tap.text = "连点挣脱"
	_btn_tap.focus_mode = Control.FOCUS_NONE
	_btn_tap.custom_minimum_size = Vector2(0, 46)
	_btn_tap.add_theme_font_size_override("font_size", 16)
	_btn_tap.pressed.connect(_on_trigger_input)
	vbox.add_child(_btn_tap)

func start_mash(title: String, duration: float = 7.0, gain: float = 11.5, decay: float = 15.0) -> void:
	_mode = "mash"
	_lbl_title.text = title
	_time_left = duration
	_gain_per_tap = gain
	_decay_rate = decay
	_progress = 12.0
	_combo = 0
	_bar.visible = true
	_timing_view.visible = false
	_btn_tap.text = "连点挣脱（PC 连按 E / 空格）"
	_input_grace = 0.24
	_active = true
	visible = true
	AudioManager.set_heartbeat(132.0)

func start_timing_strike(title: String, rounds: int = 3, speed: float = 1.15, sweet_half: float = 0.13) -> void:
	_mode = "timing"
	_lbl_title.text = title
	_timing_needed = rounds
	_timing_hits = 0
	_timing_misses = 0
	_timing_speed = speed
	_timing_zone_half = sweet_half
	_timing_cursor = 0.08
	_timing_dir = 1.0
	_timing_zone_center = randf_range(0.32, 0.72)
	_time_left = 10.5
	_bar.visible = false
	_timing_view.visible = true
	_btn_tap.text = "精准反击！（指针滑入红金区瞬间按下）"
	_input_grace = 0.24
	_active = true
	visible = true
	AudioManager.set_heartbeat(138.0)

func stop_qte() -> void:
	_active = false
	visible = false
	_panel.offset_left = -255
	_panel.offset_right = 255
	AudioManager.set_heartbeat(0.0)

func _on_trigger_input() -> void:
	if not _active:
		return
	if _mode == "mash":
		_combo += 1
		_progress += _gain_per_tap
		_shake_t = 0.12
		AudioManager.play_sfx("door_bang", randf_range(-0.25, 0.25))
	else:
		var tv := _timing_view as TimingStrikeView
		if absf(_timing_cursor - _timing_zone_center) <= _timing_zone_half:
			_timing_hits += 1
			_shake_t = 0.16
			AudioManager.play_sfx("strike_hit")
			SceneManager.flash_screen(Color(1.0, 0.90, 0.56, 0.25), 0.18)
			if tv:
				tv.flash_col = Color(0.45, 0.95, 0.62, 0.55)
			if _timing_hits >= _timing_needed:
				stop_qte()
				finished.emit(true)
				return
			_timing_zone_center = randf_range(0.24, 0.76)
			_timing_speed += 0.18
		else:
			_timing_misses += 1
			_shake_t = 0.20
			AudioManager.play_sfx("relation_down")
			if tv:
				tv.flash_col = Color(0.96, 0.22, 0.24, 0.60)
			if _timing_misses >= 3:
				stop_qte()
				finished.emit(false)

func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta

	if _shake_t > 0.0:
		_shake_t -= delta
		var jx := randf_range(-5.5, 5.5)
		_panel.offset_left = -255 + jx
		_panel.offset_right = 255 + jx
	else:
		_panel.offset_left = -255
		_panel.offset_right = 255

	if _input_grace > 0.0:
		_input_grace -= delta
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("hold_breath"):
		_on_trigger_input()

	if not _active:
		return

	if _mode == "mash":
		_progress = maxf(0.0, _progress - _decay_rate * delta)
		_bar.value = clampf(_progress, 0.0, 100.0)
		var combo_str := ("  |  连击 x%d" % _combo) if _combo >= 2 else ""
		_lbl_timer.text = "狂点挣脱！剩余 %.1f 秒%s" % [maxf(0.0, _time_left), combo_str]
		if _progress >= 100.0:
			AudioManager.play_sfx("strike_hit")
			stop_qte()
			finished.emit(true)
		elif _time_left <= 0.0:
			stop_qte()
			finished.emit(false)
	else:
		_timing_cursor += _timing_dir * _timing_speed * delta
		if _timing_cursor >= 1.0:
			_timing_cursor = 1.0
			_timing_dir = -1.0
		elif _timing_cursor <= 0.0:
			_timing_cursor = 0.0
			_timing_dir = 1.0
		var tv := _timing_view as TimingStrikeView
		if tv:
			tv.cursor = _timing_cursor
			tv.zone_center = _timing_zone_center
			tv.zone_half = _timing_zone_half
			tv.flash_col.a = maxf(0.0, tv.flash_col.a - delta * 2.8)
			tv.queue_redraw()
		_lbl_timer.text = "命中 %d / %d  |  失误 %d / 3  |  剩余 %.1f 秒" % [_timing_hits, _timing_needed, _timing_misses, maxf(0.0, _time_left)]
		if _time_left <= 0.0:
			stop_qte()
			finished.emit(false)
