extends SceneTree

func _init() -> void:
	var zip_path: String = "res://assets/anim_special_patch.zip"
	var zr := ZIPReader.new()
	var err: Error = zr.open(zip_path)
	if err != OK:
		printerr("UNPACK_ERR: cannot open ", zip_path, " code=", err)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/sprites/anim"))
	var files: PackedStringArray = zr.get_files()
	for f: String in files:
		var data: PackedByteArray = zr.read_file(f)
		var out_path: String = ProjectSettings.globalize_path("res://assets/sprites/anim/" + f.get_file())
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa:
			fa.store_buffer(data)
			fa.close()
			print("UNPACKED: ", f.get_file(), " bytes=", data.size())
		else:
			printerr("WRITE_ERR: ", out_path)
			quit(1)
			return
	zr.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(zip_path))
	print("UNPACK_DONE: ", files.size(), " files")
	quit(0)
