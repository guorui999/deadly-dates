class_name AudioSyncMinigame
extends Control

signal finished(master_completed: bool)

var _sliders: Array[HSlider] = []
var _waves: Array[Control] = []
var _leds: Array[Label] = []
var _targets: Array[float] = [32.0, 68.0, 45.0, 77.0]
var _status_lbl: Label
var _last_sfx_ms: int = 0

class TrackWaveView extends Control:
	var closeness: float = 0.0 # 0.0 (远/杂波) -> 1.0 (锁定/纯净共振)
	var phase: float = 0.0

	func _process(delta: float) -> void:
		phase += delta * (4.0 + (1.0 - closeness) * 7.0)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cy: float = h * 0.5
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.05, 0.075, 0.92), true)
		draw_rect(Rect2(0, 0, w, h), Color(0.45, 0.92, 0.62, 0.65) if closeness >= 0.88 else Color(0.32, 0.36, 0.44, 0.45), false, 1.0)
		# 中轴线
		draw_line(Vector2(0, cy), Vector2(w, cy), Color(0.28, 0.32, 0.40, 0.35), 1.0)
		var pts := PackedVector2Array()
		var segs := 44
		var noise_amp := (1.0 - closeness) * (h * 0.36)
		var wave_amp := lerpf(h * 0.14, h * 0.34, closeness)
		var col := Color(0.95, 0.34, 0.34).lerp(Color(0.96, 0.84, 0.48), clampf(closeness * 1.15, 0.0, 1.0))
		if closeness >= 0.88:
			col = Color(0.42, 0.94, 0.64)
		for i in range(segs + 1):
			var u := float(i) / float(segs)
			var x := u * w
			var jitter := sin(u * 39.0 + phase * 2.7) * cos(u * 23.0 - phase * 1.9) * noise_amp
			var y := cy + sin(u * TAU * 3.0 + phase) * wave_amp + jitter
			pts.append(Vector2(x, clampf(y, 3.0, h - 3.0)))
		draw_polyline(pts, col, 2.0 if closeness >= 0.88 else 1.5, true)

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.04, 0.86)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.theme = GameState.ui_theme
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -336
	panel.offset_right = 336
	panel.offset_top = -290
	panel.offset_bottom = 290
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.06, 0.07, 0.10, 0.96)
	p_sb.border_color = Color(0.88, 0.76, 0.48, 0.65)
	p_sb.border_width_top = 2
	p_sb.border_width_left = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.set_corner_radius_all(16)
	p_sb.shadow_color = Color(0, 0, 0, 0.65)
	p_sb.shadow_size = 24
	p_sb.content_margin_left = 26
	p_sb.content_margin_right = 26
	p_sb.content_margin_top = 20
	p_sb.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", p_sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "公司录音棚 · 《诅咒主题曲》母带混音台"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	vbox.add_child(title)

	var desc := Label.new()
	desc.text = "拖动四条呼吸音轨，当红噪收敛为【翠绿纯波】即进入共振区，全部锁定后按下录制母带。"
	desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	desc.add_theme_font_size_override("font_size", 17)
	desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	vbox.add_child(desc)

	var names := [
		"音轨 1 · 凌晨床边屏息",
		"音轨 2 · 暴雨旧楼喘息",
		"音轨 3 · 血色餐桌心跳",
		"音轨 4 · 04/14 镜前低语"
	]
	for i in range(4):
		var row_v := VBoxContainer.new()
		row_v.add_theme_constant_override("separation", 6)
		vbox.add_child(row_v)

		var head := HBoxContainer.new()
		row_v.add_child(head)
		var lbl := Label.new()
		lbl.text = names[i]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 18)
		head.add_child(lbl)

		var led := Label.new()
		led.text = "● 失谐杂波"
		led.add_theme_font_size_override("font_size", 16)
		led.add_theme_color_override("font_color", Color(0.92, 0.36, 0.36))
		head.add_child(led)
		_leds.append(led)

		var ctrl_row := HBoxContainer.new()
		ctrl_row.add_theme_constant_override("separation", 12)
		row_v.add_child(ctrl_row)

		var sl := HSlider.new()
		sl.min_value = 0
		sl.max_value = 100
		sl.value = 10 + i * 18
		sl.custom_minimum_size = Vector2(0, 34)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var idx := i
		sl.value_changed.connect(func(v: float): _on_slider_moved(idx, v))
		ctrl_row.add_child(sl)
		_sliders.append(sl)

		var wave := TrackWaveView.new()
		wave.custom_minimum_size = Vector2(180, 38)
		ctrl_row.add_child(wave)
		_waves.append(wave)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_status_lbl)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)

	var btn_ok := Button.new()
	btn_ok.text = "对齐并录制母带"
	btn_ok.add_theme_font_size_override("font_size", 19)
	btn_ok.custom_minimum_size = Vector2(210, 54)
	btn_ok.pressed.connect(_on_record_pressed)
	hbox.add_child(btn_ok)

	var btn_demo := Button.new()
	btn_demo.text = "放弃正式录制（仅带走试听小样）"
	btn_demo.custom_minimum_size = Vector2(220, 40)
	btn_demo.pressed.connect(func():
		if not visible: return
		visible = false
		finished.emit(false)
	)
	hbox.add_child(btn_demo)

func open_minigame() -> void:
	visible = true
	for i in range(4):
		_sliders[i].set_value_no_signal(float((i * 23 + 12) % 90))
	_update_status()

func _on_slider_moved(idx: int, v: float) -> void:
	var dist := absf(v - _targets[idx])
	var now := Time.get_ticks_msec()
	if now - _last_sfx_ms > 90:
		_last_sfx_ms = now
		var base_freqs := [293.66, 349.23, 440.0, 523.25]
		var aligned := dist <= 6.0
		var pitch: float = float(base_freqs[idx]) * (1.0 if aligned else (1.0 + clampf((v - _targets[idx]) * 0.008, -0.25, 0.25)))
		AudioManager.play_tone(pitch, 0.18 if aligned else 0.12, aligned)
	_update_status()

func _is_all_aligned() -> bool:
	for i in range(4):
		if absf(_sliders[i].value - _targets[i]) > 6.0:
			return false
	return true

func _update_status() -> void:
	var aligned := 0
	for i in range(4):
		var dist := absf(_sliders[i].value - _targets[i])
		var closeness := clampf(1.0 - (dist / 42.0), 0.0, 1.0)
		if dist <= 6.0:
			closeness = 1.0
			aligned += 1
			_leds[i].text = "● 共振锁定"
			_leds[i].add_theme_color_override("font_color", Color(0.42, 0.94, 0.64))
		elif dist <= 16.0:
			_leds[i].text = "◐ 接近共振…"
			_leds[i].add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
		else:
			_leds[i].text = "● 失谐杂波"
			_leds[i].add_theme_color_override("font_color", Color(0.92, 0.36, 0.36))
		var wv := _waves[i] as TrackWaveView
		if wv:
			wv.closeness = closeness

	if aligned == 4:
		_status_lbl.text = "四段呼吸音轨已完全共振！按下【对齐并录制母带】完成录制。"
		_status_lbl.add_theme_color_override("font_color", Color(0.45, 0.94, 0.64))
	else:
		_status_lbl.text = "当前已锁定：%d / 4 段音轨（绿波亮起即对齐）" % aligned
		_status_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.48))

func _on_record_pressed() -> void:
	if not visible:
		return
	if _is_all_aligned():
		AudioManager.play_sfx("clue")
		visible = false
		finished.emit(true)
	else:
		AudioManager.play_sfx("relation_down")
		_status_lbl.text = "仍有音轨处于失谐杂波！请拖动滑块直到所有示波器亮起翠绿共振波。"
		_status_lbl.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35))
