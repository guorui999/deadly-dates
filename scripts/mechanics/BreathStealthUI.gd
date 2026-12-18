class_name BreathStealthUI
extends Control

signal completed(success: bool)
signal danger_wave_changed(in_danger: bool, wave_idx: int)

var _active: bool = false
var _title: String = ""
var _hint: String = ""
var _waves_total: int = 3
var _wave_idx: int = 0
var _phase_timer: float = 0.0
var _in_danger: bool = false
var _in_telegraph: bool = false
var _oxygen: float = 100.0
var _exposure: float = 0.0
var _danger_dur: float = 2.6
var _safe_dur: float = 1.9

var _vignette: Control
var _panel: PanelContainer
var _lbl_title: Label
var _lbl_state: Label
var _bar_oxy: ProgressBar
var _bar_exp: ProgressBar
var _lbl_wave: Label
var _touch_holding: bool = false
var _base_panel_left: float = -336.0
var _base_panel_right: float = 336.0

class BreathVignette extends Control:
	var suffocation: float = 0.0 # 0..1 (氧气越低越高)
	var danger_alpha: float = 0.0 # 0..1 (暴露越高越高)
	var pulse_t: float = 0.0

	func _process(delta: float) -> void:
		pulse_t += delta * (4.0 + danger_alpha * 8.0)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# 窒息边缘黑雾收缩
		if suffocation > 0.02:
			var thick := 40.0 + suffocation * 185.0
			var a := suffocation * 0.72
			var col := Color(0.01, 0.01, 0.02, a)
			draw_rect(Rect2(0, 0, w, thick * 0.65), col, true)
			draw_rect(Rect2(0, h - thick * 0.65, w, thick * 0.65), col, true)
			draw_rect(Rect2(0, 0, thick, h), col, true)
			draw_rect(Rect2(w - thick, 0, thick, h), col, true)
		# 暴露红脉边缘警示
		if danger_alpha > 0.02:
			var p := 0.65 + 0.35 * sin(pulse_t)
			var ra := danger_alpha * 0.48 * p
			var rcol := Color(0.85, 0.08, 0.12, ra)
			var bw := 22.0 + danger_alpha * 48.0
			draw_rect(Rect2(0, 0, w, bw), rcol, true)
			draw_rect(Rect2(0, h - bw, w, bw), rcol, true)
			draw_rect(Rect2(0, 0, bw, h), rcol, true)
			draw_rect(Rect2(w - bw, 0, bw, h), rcol, true)

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()

func _build_ui() -> void:
	_vignette = BreathVignette.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vignette)

	_panel = PanelContainer.new()
	_panel.theme = GameState.ui_theme
	_panel.custom_minimum_size = Vector2(672, 118)
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = _base_panel_left
	_panel.offset_right = _base_panel_right
	_panel.offset_top = -346
	_panel.offset_bottom = -222
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.04, 0.05, 0.08, 0.56)
	p_sb.border_color = Color(0.88, 0.76, 0.52, 0.52)
	p_sb.border_width_top = 2
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(12)
	p_sb.shadow_color = Color(0, 0, 0, 0.35)
	p_sb.shadow_size = 10
	p_sb.content_margin_left = 16
	p_sb.content_margin_right = 16
	p_sb.content_margin_top = 8
	p_sb.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_panel.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vbox.add_child(top_row)

	_lbl_title = Label.new()
	_lbl_title.add_theme_font_size_override("font_size", 14)
	_lbl_title.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72))
	top_row.add_child(_lbl_title)

	_lbl_wave = Label.new()
	_lbl_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_wave.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_wave.add_theme_font_size_override("font_size", 12)
	_lbl_wave.add_theme_color_override("font_color", Color(0.82, 0.85, 0.90, 0.88))
	top_row.add_child(_lbl_wave)

	_lbl_state = Label.new()
	_lbl_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_state.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_lbl_state)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 12)
	vbox.add_child(ctrl_row)

	var oxy_box := VBoxContainer.new()
	oxy_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oxy_box.add_theme_constant_override("separation", 2)
	ctrl_row.add_child(oxy_box)
	var l1 := Label.new()
	l1.text = "气息"
	l1.add_theme_font_size_override("font_size", 11)
	l1.add_theme_color_override("font_color", Color(0.82, 0.88, 0.94, 0.90))
	oxy_box.add_child(l1)
	_bar_oxy = ProgressBar.new()
	_bar_oxy.max_value = 100.0
	_bar_oxy.value = 100.0
	_bar_oxy.show_percentage = false
	_bar_oxy.custom_minimum_size = Vector2(0, 9)
	oxy_box.add_child(_bar_oxy)

	var exp_box := VBoxContainer.new()
	exp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_box.add_theme_constant_override("separation", 2)
	ctrl_row.add_child(exp_box)
	var l2 := Label.new()
	l2.text = "暴露"
	l2.add_theme_font_size_override("font_size", 11)
	l2.add_theme_color_override("font_color", Color(0.92, 0.82, 0.82, 0.90))
	exp_box.add_child(l2)
	_bar_exp = ProgressBar.new()
	_bar_exp.max_value = 100.0
	_bar_exp.value = 0.0
	_bar_exp.show_percentage = false
	_bar_exp.custom_minimum_size = Vector2(0, 9)
	exp_box.add_child(_bar_exp)

	var btn_hold := Button.new()
	btn_hold.text = "按住屏息 [空格]"
	btn_hold.focus_mode = Control.FOCUS_NONE
	btn_hold.custom_minimum_size = Vector2(150, 32)
	btn_hold.add_theme_font_size_override("font_size", 13)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.10, 0.13, 0.18, 0.72)
	b_sb.border_color = Color(0.90, 0.78, 0.52, 0.75)
	b_sb.set_border_width_all(1)
	b_sb.set_corner_radius_all(8)
	btn_hold.add_theme_stylebox_override("normal", b_sb)
	var b_sb_h := b_sb.duplicate() as StyleBoxFlat
	b_sb_h.bg_color = Color(0.18, 0.22, 0.30, 0.88)
	btn_hold.add_theme_stylebox_override("hover", b_sb_h)
	btn_hold.add_theme_stylebox_override("pressed", b_sb_h)
	btn_hold.button_down.connect(func(): _touch_holding = true)
	btn_hold.button_up.connect(func(): _touch_holding = false)
	ctrl_row.add_child(btn_hold)

func start_challenge(title: String, hint: String, waves: int = 3, danger_sec: float = 2.6, safe_sec: float = 1.9) -> void:
	_title = title
	_hint = hint
	_waves_total = waves
	_danger_dur = danger_sec
	_safe_dur = safe_sec
	_wave_idx = 0
	_in_danger = false
	_in_telegraph = false
	_phase_timer = 1.1
	_oxygen = 100.0
	_exposure = 0.0
	_active = true
	visible = true
	_lbl_title.text = title
	AudioManager.set_heartbeat(96.0)

func stop_challenge() -> void:
	_active = false
	_touch_holding = false
	visible = false
	_panel.offset_left = _base_panel_left
	_panel.offset_right = _base_panel_right
	var vg := _vignette as BreathVignette
	if vg:
		vg.suffocation = 0.0
		vg.danger_alpha = 0.0
	AudioManager.set_heartbeat(0.0)

func _process(delta: float) -> void:
	if not _active:
		return

	var holding: bool = Input.is_action_pressed("hold_breath") or _touch_holding
	_phase_timer -= delta
	if _phase_timer <= 0.0:
		if not _in_danger and not _in_telegraph:
			# 先进入 0.55s 脚步逼近前摇预警，打破机械读条感
			_in_telegraph = true
			_phase_timer = 0.55
			AudioManager.play_sfx("footstep", randf_range(-0.6, 0.6))
		elif _in_telegraph:
			_in_telegraph = false
			_in_danger = true
			_wave_idx += 1
			_phase_timer = maxf(1.5, _danger_dur + randf_range(-0.30, 0.42))
			AudioManager.play_sfx("knife", randf_range(-0.35, 0.35))
			danger_wave_changed.emit(true, _wave_idx)
		else:
			if _wave_idx >= _waves_total:
				danger_wave_changed.emit(false, _wave_idx)
				stop_challenge()
				completed.emit(true)
				return
			_in_danger = false
			_phase_timer = maxf(1.3, _safe_dur + randf_range(-0.22, 0.35))
			AudioManager.play_sfx("breath")
			danger_wave_changed.emit(false, _wave_idx)

	if holding:
		_oxygen -= 29.0 * delta
		if _in_danger:
			_exposure = maxf(0.0, _exposure - 16.0 * delta)
	else:
		_oxygen = minf(100.0, _oxygen + 48.0 * delta)
		if _in_danger:
			_exposure += 56.0 * delta

	# 动态心跳 BPM + 全屏窒息/暴露视觉压迫感
	var dyn_bpm := 92.0 + (_exposure / 100.0) * 68.0 + (18.0 if _in_danger else 0.0)
	AudioManager.set_heartbeat(clampf(dyn_bpm, 88.0, 170.0))

	var vg := _vignette as BreathVignette
	if vg:
		vg.suffocation = clampf((58.0 - _oxygen) / 58.0, 0.0, 1.0)
		vg.danger_alpha = clampf((_exposure / 100.0) + (0.28 if (_in_danger and not holding) else 0.0), 0.0, 1.0)

	# 危险且未屏息时轻微抖动面板
	if _in_danger and not holding:
		var jx := randf_range(-4.5, 4.5)
		_panel.offset_left = _base_panel_left + jx
		_panel.offset_right = _base_panel_right + jx
	else:
		_panel.offset_left = _base_panel_left
		_panel.offset_right = _base_panel_right

	_bar_oxy.value = clampf(_oxygen, 0.0, 100.0)
	_bar_exp.value = clampf(_exposure, 0.0, 100.0)
	_lbl_wave.text = "第 %d / %d 次逼近  |  %s" % [maxi(1, _wave_idx), _waves_total, _hint]

	if _in_danger:
		_lbl_state.text = "【危险逼近】按住下方按钮 / [Space] 屏住呼吸！" if not holding else "【屏息中】死死忍住，别发出一点声响……"
		_lbl_state.add_theme_color_override("font_color", Color(0.98, 0.25, 0.25))
	elif _in_telegraph:
		_lbl_state.text = "【脚步停在床边……】准备屏息！"
		_lbl_state.add_theme_color_override("font_color", Color(0.98, 0.78, 0.36))
	else:
		_lbl_state.text = "【短暂间隙】松开按钮 / [Space] 迅速换气！" if holding else "【换气中】平稳吸气，留意下一次脚步……"
		_lbl_state.add_theme_color_override("font_color", Color(0.52, 0.88, 0.65))

	if _oxygen <= 0.0 or _exposure >= 100.0:
		stop_challenge()
		completed.emit(false)
