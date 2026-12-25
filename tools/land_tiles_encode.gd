extends SceneTree

const BLOCK_BYTES: int = 16


func _initialize() -> void:
	var raw: String = ""
	var noise_out: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--raw="):
			raw = argument.trim_prefix("--raw=")
		elif argument.begins_with("--noise-out="):
			noise_out = argument.trim_prefix("--noise-out=")
	if raw.is_empty() and noise_out.is_empty():
		push_error("land_tiles_encode: --raw=DIR or --noise-out=FILE is needed")
		quit(2)
		return
	var failed: int = 0
	if not noise_out.is_empty():
		failed += write_noise(noise_out)
	if not raw.is_empty():
		failed += encode_folder(raw)
	quit(1 if failed > 0 else 0)


func write_noise(path: String) -> int:
	var noise: Image = LandBind.noise_image()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("land_tiles_encode: cannot write %s" % path)
		return 1
	file.store_buffer(noise.get_data())
	print("land_tiles_encode: noise %d bytes to %s" % [noise.get_data().size(), path])
	return 0


func blocks_for(side: int) -> int:
	var across: int = maxi(1, (side + 3) >> 2)
	return across * across


func encode_folder(folder: String) -> int:
	var raw_dir: String = folder.path_join("raw")
	var out_dir: String = folder.path_join("encoded")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var names: PackedStringArray = DirAccess.get_files_at(raw_dir)
	var failed: int = 0
	var done: int = 0
	for name: String in names:
		if name.get_extension() != "png":
			continue
		var image: Image = Image.load_from_file(raw_dir.path_join(name))
		if image == null:
			push_error("land_tiles_encode: cannot read %s" % name)
			failed += 1
			continue
		image.convert(Image.FORMAT_RGBA8)
		var side: int = image.get_width()
		var error: Error = image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
		var bytes: PackedByteArray = image.get_data()
		if error != OK or image.get_format() != Image.FORMAT_BPTC_RGBA or image.has_mipmaps() or bytes.size() != blocks_for(side) * BLOCK_BYTES:
			push_error("land_tiles_encode: %s did not encode as one BC7 level (error %d, format %d, %d bytes)" % [name, error, image.get_format(), bytes.size()])
			failed += 1
			continue
		var file: FileAccess = FileAccess.open(out_dir.path_join(name.get_basename() + ".bc7"), FileAccess.WRITE)
		file.store_buffer(bytes)
		done += 1
	print("land_tiles_encode: %d levels encoded, %d failed" % [done, failed])
	return failed
