extends Node

# 统一美术资源加载器（Autoload 单例 GameAssets）
# 2.5D 升级版：优先读取 res://assets/assets_25d_pack.zip 与 res://assets/，自动内存解码并缓存。

var _tex_cache: Dictionary = {}
var _zip_25d_walk: ZIPReader = null
var _zip_25d: ZIPReader = null
var _zip_art: ZIPReader = null
var _zip_bg: ZIPReader = null
var _zip_patch: ZIPReader = null
var _zips_inited: bool = false

func _init_zips() -> void:
	if _zips_inited:
		return
	_zips_inited = true
	var p_25d_walk: String = ProjectSettings.globalize_path("res://assets/assets_25d_walk_pack.zip")
	if FileAccess.file_exists(p_25d_walk):
		var zrw := ZIPReader.new()
		if zrw.open(p_25d_walk) == OK:
			_zip_25d_walk = zrw
	var p_25d: String = ProjectSettings.globalize_path("res://assets/assets_25d_pack.zip")
	if FileAccess.file_exists(p_25d):
		var zr0 := ZIPReader.new()
		if zr0.open(p_25d) == OK:
			_zip_25d = zr0
	var p_art: String = ProjectSettings.globalize_path("res://assets/art_pack.zip")
	if FileAccess.file_exists(p_art):
		var zr := ZIPReader.new()
		if zr.open(p_art) == OK:
			_zip_art = zr
	var p_bg: String = ProjectSettings.globalize_path("res://assets/bg_pack.zip")
	if FileAccess.file_exists(p_bg):
		var zr2 := ZIPReader.new()
		if zr2.open(p_bg) == OK:
			_zip_bg = zr2
	var p_patch: String = ProjectSettings.globalize_path("res://assets/patch_pack.zip")
	if FileAccess.file_exists(p_patch):
		var zr3 := ZIPReader.new()
		if zr3.open(p_patch) == OK:
			_zip_patch = zr3

func _load_tex(rel_path: String, is_bg: bool = false, prefer_25d_zip: bool = false) -> Texture2D:
	var cache_key: String = ("25d:" if prefer_25d_zip else "") + rel_path
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key]

	_init_zips()

	# 0. 2.5D 行走多帧包 & 2.5D 重绘资源包最高优先级
	if prefer_25d_zip and _zip_25d_walk != null and _zip_25d_walk.file_exists(rel_path):
		var bytes_w: PackedByteArray = _zip_25d_walk.read_file(rel_path)
		var tex_w: Texture2D = _decode_bytes(bytes_w, rel_path)
		if tex_w:
			_tex_cache[cache_key] = tex_w
			return tex_w
	if prefer_25d_zip and _zip_25d != null and _zip_25d.file_exists(rel_path):
		var bytes_25d: PackedByteArray = _zip_25d.read_file(rel_path)
		var tex_25d: Texture2D = _decode_bytes(bytes_25d, rel_path)
		if tex_25d:
			_tex_cache[cache_key] = tex_25d
			return tex_25d

	# 1. 直接从磁盘或 Web .pck 虚拟文件系统字节解码（优先加载最新重绘的磁盘文件）
	var res_path: String = "res://assets/" + rel_path
	if FileAccess.file_exists(res_path):
		var bytes_res: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
		var tex_res: Texture2D = _decode_bytes(bytes_res, rel_path)
		if tex_res:
			_tex_cache[cache_key] = tex_res
			return tex_res
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if abs_path != "" and FileAccess.file_exists(abs_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(abs_path)
		var tex: Texture2D = _decode_bytes(bytes, rel_path)
		if tex:
			_tex_cache[cache_key] = tex
			return tex

	# 2. 若已有 Godot 导入资源，直接加载
	if ResourceLoader.exists(res_path):
		var r: Resource = load(res_path)
		if r is Texture2D:
			_tex_cache[cache_key] = r
			return r

	# 3. 从内置压缩包内存解码（2.5D包 -> 补丁包 -> 原资源包）
	if _zip_25d != null and _zip_25d.file_exists(rel_path):
		var bytes_0: PackedByteArray = _zip_25d.read_file(rel_path)
		var tex_0: Texture2D = _decode_bytes(bytes_0, rel_path)
		if tex_0:
			_tex_cache[cache_key] = tex_0
			return tex_0
	if _zip_patch != null and _zip_patch.file_exists(rel_path):
		var bytes_p: PackedByteArray = _zip_patch.read_file(rel_path)
		var tex_p: Texture2D = _decode_bytes(bytes_p, rel_path)
		if tex_p:
			_tex_cache[cache_key] = tex_p
			return tex_p
	var zr: ZIPReader = _zip_bg if is_bg else _zip_art
	if zr != null and zr.file_exists(rel_path):
		var bytes2: PackedByteArray = zr.read_file(rel_path)
		var tex2: Texture2D = _decode_bytes(bytes2, rel_path)
		if tex2:
			_tex_cache[cache_key] = tex2
			return tex2

	_tex_cache[cache_key] = null
	return null

func _decode_bytes(bytes: PackedByteArray, path: String) -> Texture2D:
	if bytes.is_empty():
		return null
	var img := Image.new()
	var err: Error = ERR_FILE_UNRECOGNIZED
	var lower: String = path.to_lower()
	if lower.ends_with(".png"):
		err = img.load_png_from_buffer(bytes)
	elif lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
		err = img.load_jpg_from_buffer(bytes)
	elif lower.ends_with(".webp"):
		err = img.load_webp_from_buffer(bytes)
	if err != OK:
		return null
	return ImageTexture.create_from_image(img)

func get_sprite(char_id: String) -> Texture2D:
	var key: String = char_id
	if key == "mirror_luchen":
		key = "luchen"
	elif key == "wanqing":
		key = "qinghuan"
	return _load_tex("sprites/%s.png" % key, false)

func get_walk_sheet_25d(char_id: String) -> Texture2D:
	var key: String = char_id
	if key == "mirror_luchen":
		key = "luchen"
	elif key == "wanqing":
		key = "qinghuan"
	var t: Texture2D = _load_tex("sprites/25d/%s_walk6.webp" % key, false, true)
	if t != null:
		return t
	return _load_tex("sprites/25d/%s_walk6.png" % key, false, true)

func get_dir_sheet_25d(char_id: String) -> Texture2D:
	var key: String = char_id
	if key == "mirror_luchen":
		key = "luchen"
	elif key == "wanqing":
		key = "qinghuan"
	return _load_tex("sprites/25d/%s_dirs.png" % key, false, true)

func get_anim_sheet(char_id: String, anim_name: String) -> Texture2D:
	var key: String = char_id
	if key == "mirror_luchen":
		key = "luchen"
	elif key == "wanqing":
		key = "qinghuan"
	return _load_tex("sprites/anim/%s_%s.png" % [key, anim_name], false)

func get_portrait(char_id: String) -> Texture2D:
	var tex: Texture2D = _load_tex("portraits/%s.png" % char_id, false)
	if tex != null:
		return tex
	var key: String = char_id
	if key == "mirror_luchen":
		key = "luchen"
	elif key == "wanqing":
		key = "qinghuan"
	return _load_tex("portraits/%s.png" % key, false)

func get_portrait_by_speaker(speaker: String) -> Texture2D:
	if "林微" in speaker:
		return get_portrait("linwei")
	if "安安" in speaker:
		return get_portrait("anan")
	if "苏棠" in speaker or "糖霜" in speaker:
		return get_portrait("sutang")
	if "沈曼" in speaker or "曼姐" in speaker:
		return get_portrait("shenman")
	if "季绯" in speaker or "纪绯" in speaker or "Scarlet" in speaker:
		return get_portrait("jifei")
	if "白瑾" in speaker:
		return get_portrait("baijin")
	if "小满" in speaker:
		return get_portrait("xiaoman")
	if "知夏" in speaker:
		return get_portrait("zhixia")
	if "晚晴" in speaker:
		return get_portrait("wanqing")
	if "清欢" in speaker or "许老师" in speaker:
		return get_portrait("qinghuan")
	if "青岚" in speaker:
		return get_portrait("guqinglan")
	if "裂面" in speaker or "女鬼" in speaker:
		return get_portrait("faceless_ghost")
	if "镜中" in speaker:
		return get_portrait("mirror_luchen")
	if "陆沉" in speaker or speaker == "我":
		return get_portrait("luchen")
	return null

func get_ui(name: String) -> Texture2D:
	return _load_tex("ui/%s" % name, false)

func get_bg(room_id: String) -> Texture2D:
	return _load_tex("backgrounds/%s.jpg" % room_id, true)

func get_prop(prop_name: String) -> Texture2D:
	return _load_tex("props/%s.png" % prop_name, false, true)
