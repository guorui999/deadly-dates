extends SceneTree
# ---------------------------------------------------------------------------
# 程序化音效试听回放：把 core/sound.gd 运行时生成的波形导出成真实 WAV 与试听合集，
# 并做客观听感指标测量（峰值/RMS/削波/直流/首尾点击/循环接缝/包络/材质区分/音量平衡），
# 同时核对玩法接线：脚步材质、方向字幕、减弱动态、静音与 BGM 切换、多通道不打断。
# 运行：Godot_v4.8-stable_win64_console.exe --path . --script tests/audio_replay.gd
# 产物：dist/audio/*.wav、波形总览.png、试听说明.txt、dist/audio_replay_report.txt
# ---------------------------------------------------------------------------
const OUT_DIR = "res://dist/audio/"
const REPORT = "res://dist/audio_replay_report.txt"
const SURFACE_KEYS = ["step_wood", "step_tile", "step_carpet", "step_metal", "step_wet"]

var logs: Array[String] = []
var fails = 0
var n = 0
var sound
var tracks: Dictionary = {}
var g

func _init():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	sound = Node.new()
	sound.set_script(preload("res://core/sound.gd"))
	root.add_child(sound)
	tracks = sound.tracks
	for key in tracks:
		write_wav(key, tracks[key].data, tracks[key].mix_rate)
	for key in ["click", "step_wood", "heart", "death", "bed", "song"]:
		analyze(key)
	for key in SURFACE_KEYS:
		analyze_surface(key)
	check_surfaces()
	await export_preview()
	check_balance()
	check_wiring()
	write_report()
	print("AUDIO REPLAY: %d checks, %d failures" % [n, fails])
	quit(1 if fails > 0 else 0)

func rec(label: String, ok: bool, detail: String):
	n += 1
	if not ok:
		fails += 1
	logs.append("%s %02d %-26s | %s" % ["FAIL" if not ok else "PASS", n, label, detail])

# ---------- WAV 导出 ----------
func write_wav(name_: String, data: PackedByteArray, rate: int):
	var f = FileAccess.open(ProjectSettings.globalize_path(OUT_DIR + name_ + ".wav"), FileAccess.WRITE)
	f.store_string("RIFF")
	f.store_32(36 + data.size())
	f.store_string("WAVE")
	f.store_string("fmt ")
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(rate)
	f.store_32(rate * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_string("data")
	f.store_32(data.size())
	f.store_buffer(data)
	f.close()

func samples(key: String) -> Array:
	var d: PackedByteArray = tracks[key].data
	var out = []
	for i in d.size() / 2:
		out.append(float(d.decode_s16(i * 2)))
	return out

# ---------- 客观测量 ----------
func measure(a: Array, rate: int) -> Dictionary:
	var peak = 0.0
	var sum = 0.0
	var sq = 0.0
	var clipped = 0
	var zc = 0
	var prev = 0.0
	var win = maxi(1, int(rate * .02))
	var env = []
	var ws = 0.0
	var wn = 0
	for i in a.size():
		var v = a[i]
		var av = absf(v)
		peak = maxf(peak, av)
		sum += v
		sq += v * v
		if av >= 32760:
			clipped += 1
		if (v >= 0) != (prev >= 0) and i > 0:
			zc += 1
		prev = v
		ws += v * v
		wn += 1
		if wn == win:
			env.append(sqrt(ws / wn))
			ws = 0.0
			wn = 0
	if wn > 0:
		env.append(sqrt(ws / wn))
	var q1 = 0.0
	var q4 = 0.0
	if env.size() >= 4:
		var seg = maxi(1, env.size() / 4)
		for i in seg:
			q1 += env[i]
			q4 += env[env.size() - 1 - i]
		q1 /= seg
		q4 /= seg
	return {
		"dur": float(a.size()) / rate,
		"peak_db": 20 * log(maxf(peak / 32768.0, .00001)) / log(10.0),
		"rms_db": 20 * log(maxf(sqrt(sq / maxi(a.size(), 1)) / 32768.0, .00001)) / log(10.0),
		"clipped": clipped,
		"dc": sum / maxi(a.size(), 1),
		"first": a[0] if a.size() else 0.0,
		"last": a[a.size() - 1] if a.size() else 0.0,
		"seam": absf((a[a.size() - 1] if a.size() else 0.0) - (a[0] if a.size() else 0.0)),
		"zcr": float(zc) / maxf(float(a.size()) / rate, .001),
		"env": env,
		"attack": q1,
		"tail": q4,
	}

func analyze(key: String):
	var st: AudioStreamWAV = tracks[key]
	var m = measure(samples(key), st.mix_rate)
	var d = m.dur
	var stated = {"click": .3, "step_wood": .23, "heart": .56, "death": 2., "bed": 12., "song": 12.}[key]
	rec("音效_" + key + "_时长", absf(d - stated) < .03, "%.3fs（期望 %.2fs），%dHz 16bit 单声道" % [d, stated, st.mix_rate])
	rec("音效_" + key + "_响度", m.rms_db > -34 and m.rms_db < -6, "峰值 %.1fdBFS / RMS %.1fdBFS（非静音、不过响）" % [m.peak_db, m.rms_db])
	rec("音效_" + key + "_无削波", m.clipped == 0, "削波样本 %d，峰值 %.0f/32768" % [m.clipped, 32768.0 * pow(10, m.peak_db / 20)])
	rec("音效_" + key + "_无直流", absf(m.dc) < 300, "直流偏置 %.1f（<300）" % m.dc)
	rec("音效_" + key + "_无首尾爆音", absf(m.first) < 1800 and absf(m.last) < 1800, "首样本 %.0f 尾样本 %.0f（点击阈值 1800）" % [m.first, m.last])
	if key in ["bed", "song"]:
		rec("音效_" + key + "_循环设置", st.loop_mode == AudioStreamWAV.LOOP_FORWARD and st.loop_end == int(d * st.mix_rate), "loop_mode=%d loop_end=%d / %d" % [st.loop_mode, st.loop_end, int(d * st.mix_rate)])
		rec("音效_" + key + "_循环接缝", m.seam < 1500, "尾→首跳变 %.0f（<1500 才无周期爆音）" % m.seam)
		rec("音效_" + key + "_氛围纹理", m.env.size() >= 500 and m.attack > 20, "20ms 包络窗 %d 个，起始能量 %.0f" % [m.env.size(), m.attack])
	else:
		var decay = m.tail < m.attack * .45
		rec("音效_" + key + "_短促衰减", decay, "前 1/4 能量 %.0f → 后 1/4 %.0f（应 <45%%）" % [m.attack, m.tail])
	if key == "click" or key == "heart":
		var hi = key == "click"
		rec("音效_" + key + "_音高特征", (m.zcr > 500) if hi else (m.zcr < 400), "过零率 %.0f Hz（%s）" % [m.zcr, "高频点击" if hi else "低频心跳"])
	if key == "bed" or key == "song":
		rec("音效_" + key + "_旋律成分", m.zcr > 20, "过零率 %.0f Hz" % m.zcr)
	logs.append("      %s 波形：%s" % [key, spark(m.env)])

func analyze_surface(key: String):
	var m = measure(samples(key), tracks[key].mix_rate)
	rec("脚步_" + key + "_时长", absf(m.dur - .23) < .01, "%.3fs" % m.dur)
	rec("脚步_" + key + "_无爆音无削波", absf(m.first) < 1800 and absf(m.last) < 1800 and m.clipped == 0, "首 %.0f 尾 %.0f 削波 %d" % [m.first, m.last, m.clipped])
	rec("脚步_" + key + "_听感", m.rms_db > -34 and m.tail < m.attack * .5, "RMS %.1fdBFS，过零率 %.0fHz，衰减 %.0f→%.0f" % [m.rms_db, m.zcr, m.attack, m.tail])

func check_surfaces():
	# 五种材质音色两两不同，不是同一条脚步音轨换名字
	var min_diff = 1e9
	for i in SURFACE_KEYS.size():
		for j in range(i + 1, SURFACE_KEYS.size()):
			var a = samples(SURFACE_KEYS[i])
			var b = samples(SURFACE_KEYS[j])
			var d = 0.0
			for k in a.size():
				d += absf(a[k] - b[k])
			d /= a.size()
			min_diff = minf(min_diff, d)
	rec("脚步_材质音色可区分", min_diff > 300, "10 组两两平均样本差最小 %.0f（>300）" % min_diff)
	# 剧情所有房间都能映射到有效材质，且至少覆盖 4 种
	var src = FileAccess.get_file_as_string("res://core/story.gd")
	var rooms = {}
	for line in src.split("\n"):
		var v = line.split("|")
		if v.size() >= 8 and v[0].length() > 0 and not v[0].begins_with("\t") and "=" not in v[0]:
			rooms[v[1]] = true
	var kinds = {}
	for room in rooms:
		kinds[sound.surface_of(room)] = true
	rec("脚步_剧情场景材质覆盖", kinds.size() >= 4 and rooms.size() >= 20, "%d 个房间 → %d 种材质 %s" % [rooms.size(), kinds.size(), str(kinds.keys())])
	var gs = FileAccess.get_file_as_string("res://core/game.gd")
	rec("接线_脚步按房间取材质", gs.count('sound.play("step",art.room)') >= 2, "game.gd 中按 art.room 播放脚步 %d 处" % gs.count('sound.play("step",art.room)'))
	logs.append("      材质表：" + str(sound.SURFACES.keys()))

func spark(env: Array) -> String:
	if env.is_empty():
		return ""
	var out = ""
	var step_ = maxi(1, env.size() / 32)
	var chars = " .:-=+*#%@"
	for i in range(0, env.size(), step_):
		var v = clampf(float(env[i]) / 9000.0, 0, 1)
		out += chars[clampi(int(v * (chars.length() - 1)), 0, chars.length() - 1)]
	return out

# ---------- 音量平衡 ----------
func db(key: String) -> float:
	return measure(samples(key), tracks[key].mix_rate).rms_db

func check_balance():
	var fx = []
	for k in ["click", "step_wood", "heart", "death"]:
		fx.append(db(k))
	var spread = maxf(fx.max() - fx.min(), 0)
	rec("混音_音效组内平衡", spread < 12, "四条 fx RMS 极差 %.1fdB（<12dB）" % spread)
	var bg = absf(db("bed") - db("song"))
	rec("混音_两种BGM平衡", bg < 6, "bed/song RMS 差 %.1fdB（<6dB）" % bg)
	var effective = absf((db("bed") - 13) - (fx.reduce(func(a, b): return a + b, 0.0) / 4 - 9))
	rec("混音_音乐不盖音效", effective < 14, "总线后 BGM 与 fx 平均响度差 %.1fdB" % effective)
	var a = samples("bed")
	var b = samples("song")
	var diff = 0.0
	for i in mini(20000, mini(a.size(), b.size())):
		diff += absf(a[i] - b[i])
	diff /= mini(20000, mini(a.size(), b.size()))
	rec("混音_两种BGM可区分", diff > 200, "前 20000 样本平均差 %.0f" % diff)
	# 固定种子：两次生成的波形完全一致
	var again = sound.wave(520, .3, "click")
	rec("生成_音色可复现", again.data == tracks["click"].data, "相同参数二次生成与首次逐字节一致")

# ---------- 玩法接线 ----------
func check_wiring():
	var src = FileAccess.get_file_as_string("res://core/game.gd")
	var used = {}
	var re = RegEx.new()
	re.compile("sound\\.play\\(\"([a-z]+)\"\\)")
	for m in re.search_all(src):
		used[m.get_string(1)] = true
	var default_click = src.count("sound.play()")
	rec("接线_播放键均存在", used.keys().all(func(k): return k in sound.tracks), "显式键=%s；默认 click 调用 %d 处" % [str(used.keys()), default_click])
	rec("接线_六类音轨齐备", ["bed", "song", "death", "step", "click", "heart"].all(func(k): return k in sound.tracks), "tracks=%d 条" % sound.tracks.size())
	g = Node2D.new()
	g.set_script(preload("res://core/game.gd"))
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.s.meta.quiet = true
	g._process(1.0 / 60.0)
	var muted = AudioServer.is_bus_mute(0)
	g.s.meta.quiet = false
	g._process(1.0 / 60.0)
	var unmuted = not AudioServer.is_bus_mute(0)
	rec("接线_静音开关", muted and unmuted, "quiet=true 静音=%s，false 恢复=%s" % [str(muted), str(unmuted)])
	g.sound.music(true)
	var song_on = g.sound.bed.stream == g.sound.tracks["song"]
	g.sound.music(false)
	var bed_on = g.sound.bed.stream == g.sound.tracks["bed"]
	rec("接线_BGM切换", song_on and bed_on, "music(true)→song=%s，music(false)→bed=%s" % [str(song_on), str(bed_on)])
	# 多通道：心跳与点击连播时，两条音轨应同时处于播放状态
	for p in g.sound.fx_pool:
		p.stop()
	g.sound.play("heart")
	g.sound.play("click")
	var playing = 0
	var streams = {}
	for p in g.sound.fx_pool:
		if p.playing:
			playing += 1
			streams[p.stream.get_instance_id()] = true
	rec("接线_音效通道不打断", g.sound.fx_pool.size() >= 3 and playing >= 2 and streams.size() >= 2, "%d 通道，连播后 %d 通道在播、%d 条不同音轨" % [g.sound.fx_pool.size(), playing, streams.size()])
	# 方向字幕 + 减弱动态
	var cue_count = g.CUE.size()
	rec("节奏_危险声源方向字幕", cue_count >= 12 and "右方" in str(g.CUE.get("dodge", "")), "%d 个机制方向字幕，如 %s" % [cue_count, str(g.CUE.get("dodge", ""))])
	g.s.fresh()
	g.s.go("car")
	g.old_room = ""
	g.enter()
	g.mechanic()
	var cue_shown = "右方" in g.cue_text
	rec("节奏_进入危险机制即显字幕", cue_shown, "car/dodge 常驻字幕：%s" % g.cue_text)
	rec("节奏_方向字幕不重复", src.count('flash("♪")') == 0 and src.count('text_at("♪   "+cue_text') == 1, "常驻绘制 1 处，开场闪现重复 0 处")
	g.s.meta.still = true
	for i in 30:
		g._process(1.0 / 60.0)
	var shake = g.art.shake
	rec("节奏_减弱动态关闭抖动", g.art.still and shake < .01, "still=%s shake=%.3f（仍保留字幕：%s）" % [str(g.art.still), shake, str(cue_shown)])
	g.free()

# ---------- 试听合集与波形图 ----------
func export_preview():
	var rate = 22050
	var order = [["click", 1.0], ["heart", 1.0], ["death", 1.0], ["bed", .25], ["song", .25]]
	for k in SURFACE_KEYS:
		order.append([k, 1.0])
	var out = PackedByteArray()
	var gap = int(rate * .35) * 2
	for _i in gap / 2:
		out.append(0)
		out.append(0)
	for item in order:
		var d: PackedByteArray = tracks[item[0]].data
		var take = mini(int(d.size() * float(item[1])), d.size())
		take -= take % 2
		out.append_array(d.slice(0, take))
		for _i in gap / 2:
			out.append(0)
			out.append(0)
	write_wav("试听合集", out, rate)
	var lines = [
		"程序化音效试听合集（22050Hz / 16bit / 单声道）",
		"顺序，每段之间 0.35 秒静音：",
		"1. click     0.3s  选择 / 确认 / 数字键",
		"2. heart     0.56s 心跳 / 连按 / 双环命中",
		"3. death     2.0s  死亡与冻结反馈",
		"4. bed       3.0s  常规环境 BGM 片段（完整 12s 循环）",
		"5. song      3.0s  录音/终局主题 BGM 片段（完整 12s 循环）",
		"6～10. 脚步五材质 0.23s：wood 木地板 / tile 瓷砖 / carpet 地毯 / metal 金属 / wet 湿地",
		"",
		"单独完整音轨：click.wav / heart.wav / death.wav / bed.wav / song.wav / step_*.wav",
		"客观指标见 dist/audio_replay_report.txt，波形见 波形总览.png。",
	]
	var f = FileAccess.open(ProjectSettings.globalize_path(OUT_DIR + "试听说明.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	draw_waveforms()
	rec("试听_合集可播放", out.size() > 100000, "试听合集 %.1fs，%d 字节，%d 段" % [float(out.size()) / 2 / rate, out.size(), order.size()])

func draw_waveforms():
	var w = 1200
	var row_h = 150
	var keys = ["click", "step_wood", "heart", "death", "bed", "song"] + SURFACE_KEYS.duplicate()
	keys.remove_at(1)  # step_wood 已在材质段中，避免重复
	var img = Image.create(w, row_h * keys.size(), false, Image.FORMAT_RGB8)
	img.fill(Color("0d1119"))
	for r in keys.size():
		var a = samples(keys[r])
		var y0 = r * row_h
		for x in w:
			var i0 = int(float(x) / w * a.size())
			var i1 = int(float(x + 1) / w * a.size())
			var lo = 0.0
			var hi = 0.0
			for i in range(i0, maxi(i1, i0 + 1)):
				var v = a[i]
				lo = minf(lo, v)
				hi = maxf(hi, v)
			var cy = y0 + row_h / 2.0
			var top = int(cy - hi / 32768.0 * (row_h / 2.0 - 12))
			var bot = int(cy - lo / 32768.0 * (row_h / 2.0 - 12))
			for y in range(clampi(top, y0, y0 + row_h - 1), clampi(bot, y0, y0 + row_h - 1) + 1):
				img.set_pixel(x, y, Color("d5ae72"))
		for y in [y0, y0 + row_h - 1]:
			for x in w:
				img.set_pixel(x, y, Color("243040"))
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + "波形总览.png"))
	rec("试听_波形图", true, "波形总览.png：%d 条音轨，%d×%d" % [keys.size(), w, row_h * keys.size()])

func write_report():
	var lines = ["==== 程序化音效试听回放 ====", "运行时生成波形 → 导出 WAV → 逐样本客观测量；试听合集与波形图见 dist/audio/。", ""]
	for l in logs:
		lines.append(l)
	lines.append("")
	lines.append("总计 %d 项断言，失败 %d 项。" % [n, fails])
	var f = FileAccess.open(ProjectSettings.globalize_path(REPORT), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
