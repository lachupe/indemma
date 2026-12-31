class_name BakedFile
extends RefCounted
const LapSpy_baked_file = preload("res://tools/lap_spy.gd")

# One decoder for the bake's raster files (BAKE.20): the size, format and codec come from the file's entry in world.json, never from a
# literal in the reader, and a file that is there but wrong says why (`reason`) instead of being dropped silently. WorldSurface keeps
# the reasons of the optional files it could not use (`notes`).
#
#   var read: Dictionary = BakedFile.read(folder, spec, BakedFile.RG8)   # {"image": Image or null, "reason": String}

const R8: Image.Format = Image.FORMAT_R8
const RG8: Image.Format = Image.FORMAT_RG8
const RGB8: Image.Format = Image.FORMAT_RGB8
const RGBA8: Image.Format = Image.FORMAT_RGBA8
const RH: Image.Format = Image.FORMAT_RH

## The bytes a texel of `format` takes, 0 for a format this reader does not decode.
static func texel_bytes(format: Image.Format) -> int:
	LapSpy_baked_file.lap("baked_file:18")
	match format:
		Image.FORMAT_R8:
			LapSpy_baked_file.lap("baked_file:20")
			return 1
		Image.FORMAT_RG8, Image.FORMAT_RH:
			LapSpy_baked_file.lap("baked_file:22")
			return 2
		Image.FORMAT_RGB8:
			LapSpy_baked_file.lap("baked_file:24")
			return 3
		Image.FORMAT_RGBA8:
			LapSpy_baked_file.lap("baked_file:26")
			return 4
	LapSpy_baked_file.lap("baked_file:27")
	return 0

## The name world.json gives a format (its "format" field starts with it), "" for one it does not name.
static func format_name(format: Image.Format) -> String:
	LapSpy_baked_file.lap("baked_file:31")
	match format:
		Image.FORMAT_R8:
			LapSpy_baked_file.lap("baked_file:33")
			return "R8"
		Image.FORMAT_RG8:
			LapSpy_baked_file.lap("baked_file:35")
			return "RG8"
		Image.FORMAT_RGB8:
			LapSpy_baked_file.lap("baked_file:37")
			return "RGB8"
		Image.FORMAT_RGBA8:
			LapSpy_baked_file.lap("baked_file:39")
			return "RGBA8"
	LapSpy_baked_file.lap("baked_file:40")
	return ""

## The compression `spec` says: its "codec" ("deflate", "zstd"), deflate where it names none.
static func codec_of(spec: Dictionary, fallback: String = "deflate") -> FileAccess.CompressionMode:
	LapSpy_baked_file.lap("baked_file:44")
	return FileAccess.COMPRESSION_ZSTD if str(spec.get("codec", fallback)) == "zstd" else FileAccess.COMPRESSION_DEFLATE

## The image of the file `spec` names in `folder` (width and height from the spec, `format`'s texels), or {"image": null, "reason": ...}.
static func read(folder: String, spec: Dictionary, format: Image.Format, default_file: String = "", fallback_codec: String = "deflate") -> Dictionary:
	LapSpy_baked_file.lap("baked_file:48")
	var wide: int = int(spec.get("width", 0))
	LapSpy_baked_file.lap("baked_file:49")
	var deep: int = int(spec.get("height", 0))
	LapSpy_baked_file.lap("baked_file:50")
	var path: String = folder.path_join(str(spec.get("file", default_file)))
	LapSpy_baked_file.lap("baked_file:51")
	var per: int = texel_bytes(format)
	LapSpy_baked_file.lap("baked_file:52")
	if per == 0 or wide <= 0 or deep <= 0:
		LapSpy_baked_file.lap("baked_file:53")
		return {"image": null, "reason": "%s: world.json gives it no usable size or format (%d x %d)" % [path, wide, deep]}
	LapSpy_baked_file.lap("baked_file:54")
	var named: String = str(spec.get("format", "")).get_slice(",", 0).get_slice(" ", 0)
	LapSpy_baked_file.lap("baked_file:55")
	if named in ["R8", "RG8", "RGB8", "RGBA8"] and named != format_name(format):
		LapSpy_baked_file.lap("baked_file:56")
		return {"image": null, "reason": "%s: world.json says %s, the reader decodes %s" % [path, named, format_name(format)]}
	LapSpy_baked_file.lap("baked_file:57")
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	LapSpy_baked_file.lap("baked_file:58")
	if packed.is_empty():
		LapSpy_baked_file.lap("baked_file:59")
		return {"image": null, "reason": "Cannot read %s" % path}
	LapSpy_baked_file.lap("baked_file:60")
	var size: int = wide * deep * per
	LapSpy_baked_file.lap("baked_file:61")
	var bytes: PackedByteArray = packed.decompress(size, codec_of(spec, fallback_codec))
	LapSpy_baked_file.lap("baked_file:62")
	if bytes.size() != size:
		LapSpy_baked_file.lap("baked_file:63")
		return {"image": null, "reason": "%s inflates to %d bytes, not the %d world.json says (%d x %d)" % [path, bytes.size(), size, wide, deep]}
	LapSpy_baked_file.lap("baked_file:64")
	return {"image": Image.create_from_data(wide, deep, false, format, bytes), "reason": ""}
