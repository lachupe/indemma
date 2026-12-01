class_name BakedFile
extends RefCounted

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
	match format:
		Image.FORMAT_R8:
			return 1
		Image.FORMAT_RG8, Image.FORMAT_RH:
			return 2
		Image.FORMAT_RGB8:
			return 3
		Image.FORMAT_RGBA8:
			return 4
	return 0

## The name world.json gives a format (its "format" field starts with it), "" for one it does not name.
static func format_name(format: Image.Format) -> String:
	match format:
		Image.FORMAT_R8:
			return "R8"
		Image.FORMAT_RG8:
			return "RG8"
		Image.FORMAT_RGB8:
			return "RGB8"
		Image.FORMAT_RGBA8:
			return "RGBA8"
	return ""

## The compression `spec` says: its "codec" ("deflate", "zstd"), deflate where it names none.
static func codec_of(spec: Dictionary, fallback: String = "deflate") -> FileAccess.CompressionMode:
	return FileAccess.COMPRESSION_ZSTD if str(spec.get("codec", fallback)) == "zstd" else FileAccess.COMPRESSION_DEFLATE

## The image of the file `spec` names in `folder` (width and height from the spec, `format`'s texels), or {"image": null, "reason": ...}.
static func read(folder: String, spec: Dictionary, format: Image.Format, default_file: String = "", fallback_codec: String = "deflate") -> Dictionary:
	var wide: int = int(spec.get("width", 0))
	var deep: int = int(spec.get("height", 0))
	var path: String = folder.path_join(str(spec.get("file", default_file)))
	var per: int = texel_bytes(format)
	if per == 0 or wide <= 0 or deep <= 0:
		return {"image": null, "reason": "%s: world.json gives it no usable size or format (%d x %d)" % [path, wide, deep]}
	var named: String = str(spec.get("format", "")).get_slice(",", 0).get_slice(" ", 0)
	if named in ["R8", "RG8", "RGB8", "RGBA8"] and named != format_name(format):
		return {"image": null, "reason": "%s: world.json says %s, the reader decodes %s" % [path, named, format_name(format)]}
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.is_empty():
		return {"image": null, "reason": "Cannot read %s" % path}
	var size: int = wide * deep * per
	var bytes: PackedByteArray = packed.decompress(size, codec_of(spec, fallback_codec))
	if bytes.size() != size:
		return {"image": null, "reason": "%s inflates to %d bytes, not the %d world.json says (%d x %d)" % [path, bytes.size(), size, wide, deep]}
	return {"image": Image.create_from_data(wide, deep, false, format, bytes), "reason": ""}
