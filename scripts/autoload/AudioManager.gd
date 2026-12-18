extends Node

# ============================================================================
# 多层心理恐怖音频引擎（立体声环境氛围 + 动态悬疑音乐盒 BGM + 质感音效 + 可选外部音频热加载）
# ============================================================================
var _ambient_player: AudioStreamPlayer
var _ambient_playback: AudioStreamGeneratorPlayback
var _sfx_player: AudioStreamPlayer
var _sfx_playback: AudioStreamGeneratorPlayback
var _custom_bgm_player: AudioStreamPlayer

var _sample_rate: float = 22050.0
var _phase: float = 0.0
var _phase2: float = 0.0
var _lfo_phase: float = 0.0
var _drone_freq: float = 52.0
var _rain_level: float = 0.0
var _tension_level: float = 0.15
var _heartbeat_timer: float = 0.0
var _heartbeat_rate: float = 0.0

# 悬疑钢琴/音乐盒 BGM 生成状态
var _mood: String = "domestic" # "domestic" | "tense" | "abyss" | "silent"
var _bgm_note_timer: float = 0.0
var _bgm_step: int = 0
var _bgm_voices: Array[Dictionary] = []
var _rain_lp: float = 0.0

var _sfx_queue: Array[Dictionary] = []

# D小调 / 减七和弦心理悬疑动机（Hz）
const MOOD_SCALES := {
	"domestic": [293.66, 349.23, 440.00, 466.16, 440.00, 349.23, 329.63, 277.18], # D4 F4 A4 Bb4 A4 F4 E4 C#4
	"tense":    [220.00, 261.63, 311.13, 261.63, 233.08, 220.00, 196.00, 207.65], # A3 C4 Eb4 ...
	"abyss":    [146.83, 155.56, 220.00, 185.00, 146.83, 138.59, 110.00, 138.59]  # D3 Eb3 A3 F#3 ...
}

func _ready() -> void:
	_ambient_player = AudioStreamPlayer.new()
	var amb_gen := AudioStreamGenerator.new()
	amb_gen.mix_rate = _sample_rate
	amb_gen.buffer_length = 0.25
	_ambient_player.stream = amb_gen
	_ambient_player.volume_db = -12.5
	add_child(_ambient_player)
	_ambient_player.play()
	_ambient_playback = _ambient_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_sfx_player = AudioStreamPlayer.new()
	var sfx_gen := AudioStreamGenerator.new()
	sfx_gen.mix_rate = _sample_rate
	sfx_gen.buffer_length = 0.2
	_sfx_player.stream = sfx_gen
	_sfx_player.volume_db = -5.5
	add_child(_sfx_player)
	_sfx_player.play()
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_custom_bgm_player = AudioStreamPlayer.new()
	_custom_bgm_player.volume_db = -10.0
	add_child(_custom_bgm_player)

func set_mood(mood: String) -> void:
	if _mood == mood:
		return
	_mood = mood
	_bgm_step = 0
	# 如果用户在 assets/audio/ 下放置了自定义 bgm_<mood>.ogg，则优先播放
	var custom_path := "res://assets/audio/bgm_%s.ogg" % mood
	if ResourceLoader.exists(custom_path):
		var st := load(custom_path) as AudioStream
		if st:
			_custom_bgm_player.stream = st
			_custom_bgm_player.play()
	else:
		_custom_bgm_player.stop()

func set_atmosphere(drone_hz: float = 52.0, rain: float = 0.0, tension: float = 0.15) -> void:
	_drone_freq = drone_hz
	_rain_level = clampf(rain, 0.0, 1.0)
	_tension_level = clampf(tension, 0.0, 1.0)
	if tension >= 0.65:
		set_mood("abyss")
	elif tension >= 0.36:
		set_mood("tense")
	else:
		set_mood("domestic")

func set_heartbeat(bpm: float) -> void:
	_heartbeat_rate = bpm

func play_tone(freq: float, dur: float = 0.24, harmonic: bool = true, pan: float = 0.0) -> void:
	_sfx_queue.append({
		"kind": "tone_pure" if harmonic else "tone_grit",
		"t": 0.0,
		"dur": dur,
		"freq": freq,
		"pan": clampf(pan, -1.0, 1.0)
	})

func play_sfx(kind: String, pan: float = 0.0) -> void:
	var item := {"kind": kind, "t": 0.0, "dur": 0.25, "freq": 220.0, "pan": clampf(pan, -1.0, 1.0)}
	match kind:
		"footstep":
			item.dur = 0.09
			item.freq = randf_range(88.0, 122.0)
		"interact":
			item.dur = 0.11
			item.freq = 620.0
		"knife":
			item.dur = 0.42
			item.freq = 1680.0
		"glass":
			item.dur = 0.65
			item.freq = 2500.0
		"heartbeat":
			item.dur = 0.26
			item.freq = 54.0
		"chainsaw":
			item.dur = 0.68
			item.freq = 86.0
		"car_horn":
			item.dur = 0.65
			item.freq = 392.0
		"door_bang":
			item.dur = 0.20
			item.freq = 76.0
		"phone", "wechat_msg":
			item.dur = 0.32
			item.freq = 880.0
		"phone_vibe":
			item.dur = 0.28
			item.freq = 128.0
		"unlock":
			item.dur = 0.22
			item.freq = 740.0
		"breath":
			item.dur = 0.48
			item.freq = 300.0
		"whisper":
			item.dur = 0.75
			item.freq = 520.0
		"tinnitus":
			item.dur = 0.85
			item.freq = 3420.0
		"thunder":
			item.dur = 1.05
			item.freq = 42.0
		"piano":
			item.dur = 0.58
			item.freq = 440.0
		"clue":
			item.dur = 0.55
			item.freq = 523.25
		"strike_hit":
			item.dur = 0.24
			item.freq = 920.0
		"relation_up":
			item.dur = 0.42
			item.freq = 587.33
		"relation_down":
			item.dur = 0.46
			item.freq = 233.08
	_sfx_queue.append(item)

func _process(delta: float) -> void:
	if _heartbeat_rate > 1.0:
		_heartbeat_timer += delta
		var interval := 60.0 / _heartbeat_rate
		if _heartbeat_timer >= interval:
			_heartbeat_timer = 0.0
			play_sfx("heartbeat")

	# 悬疑音乐盒/钢琴 BGM 节拍调度（若无外部音频则自动演奏）
	if _mood != "silent" and not _custom_bgm_player.playing:
		_bgm_note_timer -= delta
		if _bgm_note_timer <= 0.0:
			var scale: Array = MOOD_SCALES.get(_mood, MOOD_SCALES["domestic"])
			var freq: float = float(scale[_bgm_step % scale.size()])
			# 轻微失谐营造心理恐怖的“裂镜”不安感
			var detune := 1.0 + randf_range(-0.006, 0.006) * (1.0 + _tension_level)
			var note_pan := sin(float(_bgm_step) * 0.9) * 0.38
			_bgm_voices.append({
				"t": 0.0,
				"dur": 1.85 if _mood == "domestic" else 1.35,
				"freq": freq * detune,
				"pan": note_pan,
				"gain": 0.095 if _mood == "domestic" else 0.11
			})
			_bgm_step += 1
			var base_iv := 1.15 if _mood == "domestic" else (0.82 if _mood == "tense" else 0.64)
			_bgm_note_timer = base_iv + randf_range(-0.08, 0.14)

	_fill_ambient()
	_fill_sfx()

func _fill_ambient() -> void:
	if _ambient_playback == null:
		return
	var frames := _ambient_playback.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / _sample_rate
	var inc1 := _drone_freq / _sample_rate
	var inc2 := (_drone_freq * (1.498 + _tension_level * 0.08)) / _sample_rate
	var lfo_inc := 0.22 / _sample_rate
	for i in range(frames):
		_phase = fmod(_phase + inc1, 1.0)
		_phase2 = fmod(_phase2 + inc2, 1.0)
		_lfo_phase = fmod(_lfo_phase + lfo_inc, 1.0)
		var breath_lfo := 0.78 + 0.22 * sin(_lfo_phase * TAU)
		var drone := (sin(_phase * TAU) * 0.18 + sin(_phase2 * TAU) * (0.10 * _tension_level)) * breath_lfo
		# 一阶低通滤雨声，消除刺耳白噪感
		var raw_noise := randf() * 2.0 - 1.0
		_rain_lp = _rain_lp * 0.82 + raw_noise * 0.18
		var rain_n := _rain_lp * 0.28 * _rain_level

		var left := drone + rain_n
		var right := drone + rain_n * 0.95

		# 叠加音乐盒/钢琴 BGM 声部
		for j in range(_bgm_voices.size() - 1, -1, -1):
			var v: Dictionary = _bgm_voices[j]
			var t: float = v["t"]
			var dur: float = v["dur"]
			if t >= dur:
				_bgm_voices.remove_at(j)
				continue
			var env := exp(-t * 3.1) * minf(1.0, t / 0.015)
			var f: float = v["freq"]
			var note := (sin(t * f * TAU) * 0.72 + sin(t * f * 2.0 * TAU) * 0.20 + sin(t * f * 3.01 * TAU) * 0.08) * env * float(v["gain"])
			var p: float = v["pan"]
			left += note * (1.0 - maxf(0.0, p))
			right += note * (1.0 + minf(0.0, p))
			v["t"] = t + dt

		_ambient_playback.push_frame(Vector2(clampf(left, -0.88, 0.88), clampf(right, -0.88, 0.88)))

func _fill_sfx() -> void:
	if _sfx_playback == null:
		return
	var frames := _sfx_playback.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / _sample_rate
	for i in range(frames):
		var mix_l := 0.0
		var mix_r := 0.0
		for j in range(_sfx_queue.size() - 1, -1, -1):
			var item := _sfx_queue[j]
			var t: float = item["t"]
			var dur: float = item["dur"]
			var prog := t / dur
			if prog >= 1.0:
				_sfx_queue.remove_at(j)
				continue
			var env := (1.0 - prog)
			var f: float = item["freq"]
			var k: String = item["kind"]
			var pan: float = item.get("pan", 0.0)
			var sig := 0.0
			if k == "footstep":
				sig = (sin(t * f * TAU) * 0.55 + sin(t * f * 1.9 * TAU) * 0.15 + (randf() * 2.0 - 1.0) * 0.30) * env * env * 0.42
			elif k == "door_bang":
				sig = (sin(t * f * TAU) * 0.65 + sin(t * f * 0.5 * TAU) * 0.35 + (randf() * 2.0 - 1.0) * 0.35) * exp(-prog * 5.0) * 0.68
			elif k == "knife":
				# 金属拔刃泛音
				var ring := sin(t * (f + prog * 1150.0) * TAU) * sin(t * 280.0 * TAU)
				sig = (ring * 0.42 + (randf() * 2.0 - 1.0) * 0.18) * env * 0.48
			elif k == "glass":
				sig = ((randf() * 2.0 - 1.0) * 0.38 + sin(t * f * TAU) * 0.25 + sin(t * f * 1.41 * TAU) * 0.22 + sin(t * f * 1.87 * TAU) * 0.15) * exp(-prog * 3.4) * 0.64
			elif k == "heartbeat":
				var pulse := sin(prog * PI * 2.0) if prog < 0.45 else sin((prog - 0.45) * PI * 1.82) * 0.68
				sig = (sin(t * f * TAU) * 0.8 + sin(t * f * 0.5 * TAU) * 0.35) * absf(pulse) * 0.72
			elif k == "chainsaw":
				var saw := fmod(t * (f + sin(t * 28.0) * 8.0), 1.0) * 2.0 - 1.0
				sig = (saw * 0.38 + (randf() * 2.0 - 1.0) * 0.24) * env * 0.55
			elif k == "car_horn":
				sig = (sin(t * f * TAU) * 0.48 + sin(t * (f * 1.24) * TAU) * 0.42 + sin(t * (f * 2.0) * TAU) * 0.15) * minf(1.0, prog * 12.0) * env * 0.52
			elif k == "thunder":
				sig = ((randf() * 2.0 - 1.0) * 0.48 + sin(t * f * TAU) * 0.38) * exp(-prog * 2.6) * 0.72
			elif k == "breath":
				sig = (randf() * 2.0 - 1.0) * sin(prog * PI) * 0.24
			elif k == "whisper":
				sig = ((randf() * 2.0 - 1.0) * 0.45 + sin(t * (f + sin(t * 14.0) * 65.0) * TAU) * 0.12) * sin(prog * PI) * 0.26
			elif k == "tinnitus":
				sig = sin(t * f * TAU) * sin(prog * PI) * 0.14
			elif k == "phone" or k == "wechat_msg":
				# 双音清脆消息提示音
				var f2 := f if prog < 0.42 else f * 1.25
				var e2 := exp(-(fmod(prog, 0.42)) * 9.0)
				sig = (sin(t * f2 * TAU) * 0.7 + sin(t * f2 * 2.0 * TAU) * 0.25) * e2 * 0.36
			elif k == "phone_vibe":
				sig = sin(t * f * TAU) * (0.5 + 0.5 * sin(t * 24.0 * TAU)) * env * 0.38
			elif k == "unlock":
				var f_u := f if prog < 0.45 else f * 1.5
				sig = sin(t * f_u * TAU) * exp(-prog * 6.0) * 0.36
			elif k == "clue" or k == "relation_up":
				var f_c := f if prog < 0.33 else (f * 1.25 if prog < 0.66 else f * 1.5)
				sig = (sin(t * f_c * TAU) * 0.7 + sin(t * f_c * 2.0 * TAU) * 0.22) * env * 0.34
			elif k == "relation_down":
				var f_d := f if prog < 0.5 else f * 0.84
				sig = (sin(t * f_d * TAU) * 0.75 + sin(t * f_d * 1.41 * TAU) * 0.25) * env * 0.38
			elif k == "strike_hit":
				sig = (sin(t * f * TAU) * 0.5 + sin(t * f * 1.5 * TAU) * 0.35 + (randf() * 2.0 - 1.0) * 0.25) * exp(-prog * 8.0) * 0.60
			elif k == "tone_pure":
				sig = (sin(t * f * TAU) * 0.72 + sin(t * f * 2.0 * TAU) * 0.22) * exp(-prog * 5.0) * 0.34
			elif k == "tone_grit":
				sig = (sin(t * f * TAU) * 0.55 + (randf() * 2.0 - 1.0) * 0.18) * exp(-prog * 6.5) * 0.28
			else:
				sig = (sin(t * f * TAU) * 0.75 + sin(t * f * 2.0 * TAU) * 0.18) * exp(-prog * 4.5) * 0.34

			var g_l := clampf(1.0 - maxf(0.0, pan), 0.15, 1.0)
			var g_r := clampf(1.0 + minf(0.0, pan), 0.15, 1.0)
			mix_l += sig * g_l
			mix_r += sig * g_r
			item["t"] = t + dt
		_sfx_playback.push_frame(Vector2(clampf(mix_l, -0.92, 0.92), clampf(mix_r, -0.92, 0.92)))
