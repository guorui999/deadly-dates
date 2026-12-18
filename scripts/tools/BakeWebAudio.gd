extends Node

# 一键将 AudioManager 全部程序化 BGM / 雨声 / SFX 烘焙为标准 16-bit PCM .wav 文件（22050Hz）
# 输出目录：res://assets/audio/，用于 Web 单线程（手机/浏览器）与桌面端零延迟稳定发声

const SAMPLE_RATE: int = 22050

const MOOD_SCALES := {
	"domestic": [293.66, 349.23, 440.00, 466.16, 440.00, 349.23, 329.63, 277.18],
	"tense":    [220.00, 261.63, 311.13, 261.63, 233.08, 220.00, 196.00, 207.65],
	"abyss":    [146.83, 155.56, 220.00, 185.00, 146.83, 138.59, 110.00, 138.59]
}

const SFX_SPECS := {
	"footstep":      {"dur": 0.09, "freq": 105.0},
	"interact":      {"dur": 0.11, "freq": 620.0},
	"knife":         {"dur": 0.42, "freq": 1680.0},
	"glass":         {"dur": 0.65, "freq": 2500.0},
	"heartbeat":     {"dur": 0.26, "freq": 54.0},
	"chainsaw":      {"dur": 0.68, "freq": 86.0},
	"car_horn":      {"dur": 0.65, "freq": 392.0},
	"door_bang":     {"dur": 0.20, "freq": 76.0},
	"phone":         {"dur": 0.32, "freq": 880.0},
	"wechat_msg":    {"dur": 0.32, "freq": 880.0},
	"phone_vibe":    {"dur": 0.28, "freq": 128.0},
	"unlock":        {"dur": 0.22, "freq": 740.0},
	"breath":        {"dur": 0.48, "freq": 300.0},
	"whisper":       {"dur": 0.75, "freq": 520.0},
	"tinnitus":      {"dur": 0.85, "freq": 3420.0},
	"thunder":       {"dur": 1.05, "freq": 42.0},
	"piano":         {"dur": 0.58, "freq": 440.0},
	"clue":          {"dur": 0.55, "freq": 523.25},
	"strike_hit":    {"dur": 0.24, "freq": 920.0},
	"relation_up":   {"dur": 0.42, "freq": 587.33},
	"relation_down": {"dur": 0.46, "freq": 233.08},
	"tone_pure":     {"dur": 0.30, "freq": 440.0},
	"tone_grit":     {"dur": 0.30, "freq": 440.0}
}

func _ready() -> void:
	var out_dir: String = ProjectSettings.globalize_path("res://assets/audio")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var total_files: int = 0
	var total_bytes: int = 0

	# 1. 烘焙全部 23 个单次音效（含 tone_pure / tone_grit 基准音）
	for k: String in SFX_SPECS.keys():
		var spec: Dictionary = SFX_SPECS[k]
		var samples: PackedFloat32Array = _render_sfx(k, float(spec["dur"]), float(spec["freq"]))
		var path: String = out_dir.path_join("sfx_%s.wav" % k)
		var sz: int = _save_wav_mono16(path, samples)
		total_files += 1
		total_bytes += sz

	# 2. 烘焙 3 首无缝循环悬疑 BGM（domestic / tense / abyss）
	for mood: String in ["domestic", "tense", "abyss"]:
		var samples_bgm: PackedFloat32Array = _render_bgm_loop(mood)
		var path_bgm: String = out_dir.path_join("bgm_%s.wav" % mood)
		var sz_bgm: int = _save_wav_mono16(path_bgm, samples_bgm)
		total_files += 1
		total_bytes += sz_bgm

	# 3. 烘焙无缝循环低通雨声环境音
	var samples_rain: PackedFloat32Array = _render_rain_loop(4.0)
	var path_rain: String = out_dir.path_join("amb_rain.wav")
	var sz_rain: int = _save_wav_mono16(path_rain, samples_rain)
	total_files += 1
	total_bytes += sz_rain

	print("BAKED WEB AUDIO WAV PACK: files=%d total=%.2f MB dir=%s" % [
		total_files, float(total_bytes) / (1024.0 * 1024.0), out_dir
	])
	get_tree().quit()

func _render_sfx(k: String, dur: float, f: float) -> PackedFloat32Array:
	var n: int = maxi(1, int(round(dur * float(SAMPLE_RATE))))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var dt: float = 1.0 / float(SAMPLE_RATE)
	for i: int in range(n):
		var t: float = float(i) * dt
		var prog: float = float(i) / float(n)
		var env: float = 1.0 - prog
		var sig: float = 0.0
		if k == "footstep":
			sig = (sin(t * f * TAU) * 0.55 + sin(t * f * 1.9 * TAU) * 0.15 + (rng.randf() * 2.0 - 1.0) * 0.30) * env * env * 0.48
		elif k == "door_bang":
			sig = (sin(t * f * TAU) * 0.65 + sin(t * f * 0.5 * TAU) * 0.35 + (rng.randf() * 2.0 - 1.0) * 0.35) * exp(-prog * 5.0) * 0.72
		elif k == "knife":
			var ring: float = sin(t * (f + prog * 1150.0) * TAU) * sin(t * 280.0 * TAU)
			sig = (ring * 0.42 + (rng.randf() * 2.0 - 1.0) * 0.18) * env * 0.52
		elif k == "glass":
			sig = ((rng.randf() * 2.0 - 1.0) * 0.38 + sin(t * f * TAU) * 0.25 + sin(t * f * 1.41 * TAU) * 0.22 + sin(t * f * 1.87 * TAU) * 0.15) * exp(-prog * 3.4) * 0.68
		elif k == "heartbeat":
			var pulse: float = sin(prog * PI * 2.0) if prog < 0.45 else sin((prog - 0.45) * PI * 1.82) * 0.68
			sig = (sin(t * f * TAU) * 0.8 + sin(t * f * 0.5 * TAU) * 0.35) * absf(pulse) * 0.75
		elif k == "chainsaw":
			var saw: float = fmod(t * (f + sin(t * 28.0) * 8.0), 1.0) * 2.0 - 1.0
			sig = (saw * 0.38 + (rng.randf() * 2.0 - 1.0) * 0.24) * env * 0.58
		elif k == "car_horn":
			sig = (sin(t * f * TAU) * 0.48 + sin(t * (f * 1.24) * TAU) * 0.42 + sin(t * (f * 2.0) * TAU) * 0.15) * minf(1.0, prog * 12.0) * env * 0.56
		elif k == "thunder":
			sig = ((rng.randf() * 2.0 - 1.0) * 0.48 + sin(t * f * TAU) * 0.38) * exp(-prog * 2.6) * 0.75
		elif k == "breath":
			sig = (rng.randf() * 2.0 - 1.0) * sin(prog * PI) * 0.28
		elif k == "whisper":
			sig = ((rng.randf() * 2.0 - 1.0) * 0.45 + sin(t * (f + sin(t * 14.0) * 65.0) * TAU) * 0.12) * sin(prog * PI) * 0.30
		elif k == "tinnitus":
			sig = sin(t * f * TAU) * sin(prog * PI) * 0.18
		elif k == "phone" or k == "wechat_msg":
			var f2: float = f if prog < 0.42 else f * 1.25
			var e2: float = exp(-(fmod(prog, 0.42)) * 9.0)
			sig = (sin(t * f2 * TAU) * 0.7 + sin(t * f2 * 2.0 * TAU) * 0.25) * e2 * 0.42
		elif k == "phone_vibe":
			sig = sin(t * f * TAU) * (0.5 + 0.5 * sin(t * 24.0 * TAU)) * env * 0.42
		elif k == "unlock":
			var f_u: float = f if prog < 0.45 else f * 1.5
			sig = sin(t * f_u * TAU) * exp(-prog * 6.0) * 0.42
		elif k == "clue" or k == "relation_up":
			var f_c: float = f if prog < 0.33 else (f * 1.25 if prog < 0.66 else f * 1.5)
			sig = (sin(t * f_c * TAU) * 0.7 + sin(t * f_c * 2.0 * TAU) * 0.22) * env * 0.40
		elif k == "relation_down":
			var f_d: float = f if prog < 0.5 else f * 0.84
			sig = (sin(t * f_d * TAU) * 0.75 + sin(t * f_d * 1.41 * TAU) * 0.25) * env * 0.42
		elif k == "strike_hit":
			sig = (sin(t * f * TAU) * 0.5 + sin(t * f * 1.5 * TAU) * 0.35 + (rng.randf() * 2.0 - 1.0) * 0.25) * exp(-prog * 8.0) * 0.64
		elif k == "tone_pure":
			sig = (sin(t * f * TAU) * 0.72 + sin(t * f * 2.0 * TAU) * 0.22) * exp(-prog * 5.0) * 0.40
		elif k == "tone_grit":
			sig = (sin(t * f * TAU) * 0.55 + (rng.randf() * 2.0 - 1.0) * 0.18) * exp(-prog * 6.5) * 0.34
		else:
			sig = (sin(t * f * TAU) * 0.75 + sin(t * f * 2.0 * TAU) * 0.18) * exp(-prog * 4.5) * 0.38
		out[i] = clampf(sig, -0.92, 0.92)
	return out

func _render_bgm_loop(mood: String) -> PackedFloat32Array:
	var scale: Array = MOOD_SCALES[mood]
	var step_dur: float = 1.15 if mood == "domestic" else (0.82 if mood == "tense" else 0.64)
	var total_dur: float = step_dur * float(scale.size())
	var n: int = int(round(total_dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / float(SAMPLE_RATE)
	var drone_hz: float = 52.0 if mood == "domestic" else (58.0 if mood == "tense" else 44.0)
	var tension: float = 0.18 if mood == "domestic" else (0.48 if mood == "tense" else 0.85)
	var note_dur: float = 1.85 if mood == "domestic" else 1.35
	var note_gain: float = 0.13 if mood == "domestic" else 0.15

	# 底层持续低频 Drone（周期取整保证首尾平滑衔接）
	var c1: float = round(drone_hz * total_dur) / total_dur
	var c2: float = round((drone_hz * (1.498 + tension * 0.08)) * total_dur) / total_dur
	var lfo_c: float = round(0.22 * total_dur) / total_dur
	for i: int in range(n):
		var t: float = float(i) * dt
		var breath_lfo: float = 0.78 + 0.22 * sin(t * lfo_c * TAU)
		out[i] = (sin(t * c1 * TAU) * 0.20 + sin(t * c2 * TAU) * (0.12 * tension)) * breath_lfo

	# 叠加 8 个音乐盒/钢琴音符（尾音循环折回开头，实现零咔哒无缝循环）
	for s_idx: int in range(scale.size()):
		var start_i: int = int(round(float(s_idx) * step_dur * float(SAMPLE_RATE)))
		var freq: float = float(scale[s_idx])
		var note_samples: int = int(round(note_dur * float(SAMPLE_RATE)))
		for k: int in range(note_samples):
			var lt: float = float(k) * dt
			var env: float = exp(-lt * 3.1) * minf(1.0, lt / 0.015)
			var note: float = (sin(lt * freq * TAU) * 0.72 + sin(lt * freq * 2.0 * TAU) * 0.20 + sin(lt * freq * 3.01 * TAU) * 0.08) * env * note_gain
			var idx: int = (start_i + k) % n
			out[idx] = clampf(out[idx] + note, -0.88, 0.88)
	return out

func _render_rain_loop(dur: float) -> PackedFloat32Array:
	var n: int = int(round(dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40414
	var lp: float = 0.0
	for i: int in range(n):
		lp = lp * 0.82 + (rng.randf() * 2.0 - 1.0) * 0.18
		out[i] = clampf(lp * 0.36, -0.85, 0.85)
	# 首尾 0.15s 交叉淡入淡出消除循环接缝
	var fade: int = int(0.15 * float(SAMPLE_RATE))
	for i: int in range(fade):
		var w: float = float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return out

func _save_wav_mono16(abs_path: String, samples: PackedFloat32Array) -> int:
	var data_size: int = samples.size() * 2
	var buf := PackedByteArray()
	buf.resize(44 + data_size)
	# RIFF header
	buf.encode_u32(0, 0x46464952) # "RIFF"
	buf.encode_u32(4, 36 + data_size)
	buf.encode_u32(8, 0x45564157) # "WAVE"
	# fmt chunk
	buf.encode_u32(12, 0x20746d66) # "fmt "
	buf.encode_u32(16, 16) # PCM chunk size
	buf.encode_u16(20, 1)  # PCM format
	buf.encode_u16(22, 1)  # mono
	buf.encode_u32(24, SAMPLE_RATE)
	buf.encode_u32(28, SAMPLE_RATE * 2) # byte rate
	buf.encode_u16(32, 2)  # block align
	buf.encode_u16(34, 16) # bits per sample
	# data chunk
	buf.encode_u32(36, 0x61746164) # "data"
	buf.encode_u32(40, data_size)
	for i: int in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		buf.encode_s16(44 + i * 2, v)
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f:
		f.store_buffer(buf)
		f.close()
	return buf.size()
