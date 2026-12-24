class_name ActionQTEBar
extends Control

signal finished(success: bool)

const BASE_LEFT := -332.0
const BASE_RIGHT := 332.0

var _active: bool = false
var _mode: String = "timing" # 统一为高爽感精准反击模式
var _time_left: float = 0.0
var _shake_t: float = 0.0
var _input_grace: float = 0.0

# 精准时机模式参数（含中央金区 PERFECT 双倍推进！）
var _timing_cursor: float = 0.0
var _timing_dir: float = 1.0
var _timing_speed: float = 1.15
var _timing_zone_center: float = 0.5
var _timing_zone_half: float = 0.14
var _timing_hits: int = 0
var _timing_needed: int = 3
var _timing_misses: int = 0
var _combo: int = 0
var _feedback_timer: float = 0.0

var _panel: PanelContainer
var _lbl_title: Label
var _lbl_timer: Label
var _lbl_pop: Label
var _timing_view: Control
var _btn_tap: Button

class TimingStrikeView extends Control:
	var cursor: float = 0.0
	var zone_center: float = 0.5
	var zone_half: float = 0.14
	var flash_col: Color = Color(0, 0, 0, 0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# 深邃轨道
		draw_rect(Rect2(0, 6, w, h - 12), Color(0.08, 0.10, 0.15, 0.96), true)
		draw_rect(Rect2(0, 6, w, h - 12), Color(0.55, 0.60, 0.72, 0.45), false, 1.5)
		# 普通命中红金区
		var zl := clampf(zone_center - zone_half, 0.0, 1.0) * w
		var zr := clampf(zone_center + zone_half, 0.0, 1.0) * w
		draw_rect(Rect2(zl, 6, zr - zl, h - 12), Color(0.88, 0.24, 0.28, 0.52), true)
		draw_rect(Rect2(zl, 6, zr - zl, h - 12), Color(0.98, 0.76, 0.44, 0.92), false, 2.0)
		# 中央 PERFECT 黄金核心区（触发双倍连击！）
		var ph := zone_half * 0.36
		var pl := clampf(zone_center - ph, 0.0, 1.0) * w
		var pr := clampf(zone_center + ph, 0.0, 1.0) * w
		draw_rect(Rect2(pl, 4, pr - pl, h - 8), Color(1.0, 0.88, 0.36, 0.85), true)
		# 高亮指针
		var cx := clampf(cursor, 0.0, 1.0) * w
		draw_rect(Rect2(cx - 5, 0, 10, h), Color(1.0, 0.98, 0.90, 1.0), true)
		draw_rect(Rect2(cx - 8, 2, 16, h - 4), Color(1.0, 0.86, 0.45, 0.35), false, 2.0)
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
	_panel.offset_left = BASE_LEFT
	_panel.offset_right = BASE_RIGHT
	_panel.offset_top = -238
	_panel.offset_bottom = -20
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.05, 0.06, 0.09, 0.86)
	p_sb.border_color = Color(0.96, 0.78, 0.44, 0.82)
	p_sb.border_width_top = 3
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(18)
	p_sb.shadow_color = Color(0, 0, 0, 0.55)
	p_sb.shadow_size = 16
	p_sb.content_margin_left = 20
	p_sb.content_margin_right = 20
	p_sb.content_margin_top = 14
	p_sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	_lbl_title = Label.new()
	_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_title.add_theme_font_size_override("font_size", 21)
	_lbl_title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.50))
	hdr.add_child(_lbl_title)

	_lbl_pop = Label.new()
	_lbl_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_pop.add_theme_font_size_override("font_size", 20)
	_lbl_pop.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
	_lbl_pop.text = ""
	hdr.add_child(_lbl_pop)

	_timing_view = TimingStrikeView.new()
	_timing_view.custom_minimum_size = Vector2(0, 42)
	vbox.add_child(_timing_view)

	_lbl_timer = Label.new()
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.add_theme_font_size_override("font_size", 17)
	_lbl_timer.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	vbox.add_child(_lbl_timer)

	_btn_tap = Button.new()
	_btn_tap.text = "点击反击 · 瞄准金区双倍!"
	_btn_tap.focus_mode = Control.FOCUS_NONE
	_btn_tap.custom_minimum_size = Vector2(0, 74)
	_btn_tap.add_theme_font_size_override("font_size", 22)
	_btn_tap.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.76, 0.16, 0.22, 0.94)
	b_sb.border_color = Color(1.0, 0.86, 0.46, 0.90)
	b_sb.set_border_width_all(2)
	b_sb.set_corner_radius_all(37)
	_btn_tap.add_theme_stylebox_override("normal", b_sb)
	var b_p := b_sb.duplicate() as StyleBoxFlat
	b_p.bg_color = Color(0.95, 0.28, 0.24, 1.0)
	_btn_tap.add_theme_stylebox_override("hover", b_p)
	_btn_tap.add_theme_stylebox_override("pressed", b_p)
	_btn_tap.pressed.connect(_on_trigger_input)
	vbox.add_child(_btn_tap)

func start_mash(title: String, _duration: float = 7.0, _gain: float = 11.5, _decay: float = 15.0) -> void:
	start_timing_strike(title, 3, 1.05, 0.16)

func start_timing_strike(title: String, rounds: int = 3, speed: float = 1.15, sweet_half: float = 0.14) -> void:
	_mode = "timing"
	_lbl_title.text = title
	_lbl_pop.text = ""
	_timing_needed = rounds
	_timing_hits = 0
	_timing_misses = 0
	_combo = 0
	_timing_speed = speed
	_timing_zone_half = sweet_half
	_timing_cursor = 0.08
	_timing_dir = 1.0
	_timing_zone_center = randf_range(0.32, 0.72)
	_time_left = 10.5
	_feedback_timer = 0.0
	_timing_view.visible = true
	_btn_tap.text = "点击反击 · 瞄准金区双倍!"
	_input_grace = 0.22
	_panel.offset_left = BASE_LEFT
	_panel.offset_right = BASE_RIGHT
	_active = true
	visible = true
	AudioManager.set_heartbeat(138.0)

func stop_qte() -> void:
	_active = false
	visible = false
	_panel.offset_left = BASE_LEFT
	_panel.offset_right = BASE_RIGHT
	AudioManager.set_heartbeat(0.0)

func _show_pop(text: String, col: Color) -> void:
	_lbl_pop.text = text
	_lbl_pop.add_theme_color_override("font_color", col)
	_feedback_timer = 0.85

func _on_trigger_input() -> void:
	if not _active:
		return
	var tv := _timing_view as TimingStrikeView
	var dist := absf(_timing_cursor - _timing_zone_center)
	var perfect_half := _timing_zone_half * 0.38

	if dist <= perfect_half:
		# 中央金区：PERFECT 双倍命中！
		_combo += 1
		_timing_hits += 2
		_shake_t = 0.20
		AudioManager.play_sfx("strike_hit", 0.15)
		WxMiniGameBridge.vibrate_short("medium")
		SceneManager.flash_screen(Color(1.0, 0.90, 0.42, 0.34), 0.20)
		_show_pop("★ 完美双倍 ×%d!" % _combo, Color(1.0, 0.90, 0.34))
		if tv:
			tv.flash_col = Color(1.0, 0.88, 0.32, 0.65)
		if _timing_hits >= _timing_needed:
			stop_qte()
			finished.emit(true)
			return
		_timing_zone_center = randf_range(0.24, 0.76)
		_timing_speed += 0.16
	elif dist <= _timing_zone_half:
		# 红金区：GOOD 命中
		_combo += 1
		_timing_hits += 1
		_shake_t = 0.14
		AudioManager.play_sfx("strike_hit")
		WxMiniGameBridge.vibrate_short("light")
		SceneManager.flash_screen(Color(0.55, 0.96, 0.68, 0.22), 0.16)
		_show_pop("命中! 连击 ×%d" % _combo, Color(0.52, 0.96, 0.72))
		if tv:
			tv.flash_col = Color(0.45, 0.95, 0.62, 0.50)
		if _timing_hits >= _timing_needed:
			stop_qte()
			finished.emit(true)
			return
		_timing_zone_center = randf_range(0.24, 0.76)
		_timing_speed += 0.14
	else:
		_combo = 0
		_timing_misses += 1
		_shake_t = 0.22
		AudioManager.play_sfx("relation_down")
		WxMiniGameBridge.vibrate_short("heavy")
		SceneManager.flash_screen(Color(0.96, 0.18, 0.20, 0.28), 0.18)
		_show_pop("失手!", Color(0.98, 0.34, 0.36))
		if tv:
			tv.flash_col = Color(0.96, 0.22, 0.24, 0.60)
		if _timing_misses >= 3:
			stop_qte()
			finished.emit(false)

func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta

	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			_lbl_pop.text = ""

	if _shake_t > 0.0:
		_shake_t -= delta
		var jx := randf_range(-6.5, 6.5)
		_panel.offset_left = BASE_LEFT + jx
		_panel.offset_right = BASE_RIGHT + jx
	else:
		_panel.offset_left = BASE_LEFT
		_panel.offset_right = BASE_RIGHT

	if _input_grace > 0.0:
		_input_grace -= delta
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("hold_breath"):
		_on_trigger_input()

	if not _active:
		return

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
	_lbl_timer.text = "进度 %d / %d  ·  失误 %d / 3  ·  %.1fs" % [mini(_timing_hits, _timing_needed), _timing_needed, _timing_misses, maxf(0.0, _time_left)]
	if _time_left <= 0.0:
		stop_qte()
		finished.emit(false)
