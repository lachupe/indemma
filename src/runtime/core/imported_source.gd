class_name ImportedSource
extends RefCounted

## An imported asset's mesh arrays and picture read from its imported file on the disk, on the CPU, with no GPU
## (FEAT.154, cold read backs). Godot 4.7.2 keeps neither on the CPU once it has loaded them: ArrayMesh._set_surfaces()
## hands the surfaces to the RenderingServer, which keeps only the GPU buffers, so surface_get_arrays() reads them back
## (RenderingDevice.buffer_get_data(), which flushes and waits for every frame in flight); a CompressedTexture2D keeps
## only its GPU texture, so get_image() waits the same way. No ResourceLoader flag keeps them, and reading before the
## first draw waits too. What the GPU holds is what the imported file holds, so this reads the file instead:
## - a mesh: its `_surfaces` property in the imported binary scene (`.godot/imported/<model>-<md5>.scn`, the .import
##   file's remap; or a binary `.res`/`.mesh`) and those surfaces decoded into arrays the way
##   RenderingServer._get_array_from_surface() does (servers/rendering/rendering_server.cpp, 4.7.2), bit for bit: the
##   same float32 steps, so the arrays equal surface_get_arrays()'s (tests/gpu_readback_smoke.gd compares them);
## - a picture: the CompressedTexture2D's `.ctex` (load_path), its PNG/WebP or raw image data, made the format the GPU
##   texture gives back; a VRAM-compressed one only where the GPU samples that format as it is.
## Anything else (a text resource, an unknown variant, a big-endian or double-precision file, a mesh with blend shapes)
## gives an empty answer, and GpuReadback reads the GPU as before. Thread-safe: plain file reads, no shared state.

static func surfaces(mesh: Mesh, from: String = "") -> Array:
	return surfaces_at(mesh.resource_path if from.is_empty() else from, lengths_of(mesh))

static func lengths_of(mesh: Mesh) -> PackedInt32Array:
	var lengths := PackedInt32Array()
	var array := mesh as ArrayMesh
	if array == null or array.get_blend_shape_count() > 0:
		return lengths
	for surface: int in range(array.get_surface_count()):
		lengths.append(array.surface_get_array_len(surface))
	return lengths

static func surfaces_at(path: String, lengths: PackedInt32Array) -> Array:
	if renderer().is_empty() or path.is_empty() or lengths.is_empty():
		return []
	var file: String = path.get_slice("::", 0)
	var id: String = path.get_slice("::", 1) if path.contains("::") else ""
	var data: String = _imported_file(file)
	if data.is_empty():
		return []
	var reader := _Binary.new()
	if not reader.open(data):
		return []
	var found: Variant = reader.property(id, &"_surfaces")
	if not found is Array:
		return []
	var listed: Array = found
	if listed.size() != lengths.size():
		return []
	for surface: int in range(listed.size()):
		var entry: Variant = listed[surface]
		if not entry is Dictionary:
			return []
		var entry_data: Dictionary = entry
		if TypedRead.int_of(entry_data, "vertex_count", -1) != lengths[surface]:
			return []
	return listed

## Surface `surface` of `mesh` as surface_get_arrays() gives it, from the imported file. Empty when it cannot be read so.
static func arrays(mesh: Mesh, surface: int) -> Array:
	var all: Array = surfaces(mesh)
	if surface >= all.size():
		return []
	var raw_surface: Dictionary = all[surface]
	return decode(raw_surface)

## The file a resource path's data is loaded from: the .import file's remap for an imported asset, else the file itself
## when it is a binary resource.
static func _imported_file(file: String) -> String:
	var settings: String = file + ".import"
	if FileAccess.file_exists(settings):
		var config := ConfigFile.new()
		if config.load(settings) != OK:
			return ""
		var remapped: String = str(config.get_value("remap", "path", ""))
		return remapped if remapped.get_extension() in ["scn", "res", "mesh"] and FileAccess.file_exists(remapped) else ""
	return file if file.get_extension() in ["scn", "res", "mesh"] and FileAccess.file_exists(file) else ""

## One surface's data (an entry of `_surfaces`) as arrays: RenderingServer::_get_array_from_surface(), step for step.
## Vector2/Vector3/Color hold float32, as real_t does; a division by 65535.0 is double, as in C++, then stored.
static func decode(data: Dictionary) -> Array:
	var format: int = TypedRead.int_of(data, "format")
	var count: int = TypedRead.int_of(data, "vertex_count")
	var vertex: PackedByteArray = data.get("vertex_data", PackedByteArray())
	var attrib: PackedByteArray = data.get("attribute_data", PackedByteArray())
	var skin: PackedByteArray = data.get("skin_data", PackedByteArray())
	var index: PackedByteArray = data.get("index_data", PackedByteArray())
	var index_count: int = TypedRead.int_of(data, "index_count")
	var box: AABB = data.get("aabb", AABB())
	var uv_scale: Vector4 = data.get("uv_scale", Vector4())
	if vertex.is_empty() and format & Mesh.ARRAY_FORMAT_VERTEX:
		return []
	var compressed: bool = format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0
	var layout: Dictionary = _offsets(format, count, index_count)
	var offsets: PackedInt32Array = layout["offsets"]
	var vertex_size: int = layout["vertex"]
	var normal_size: int = layout["normal"]
	var attrib_size: int = layout["attrib"]
	var skin_size: int = layout["skin"]
	var result: Array = []
	result.resize(Mesh.ARRAY_MAX)
	for i: int in range(Mesh.ARRAY_MAX):
		if not format & (1 << i):
			continue
		match i:
			Mesh.ARRAY_VERTEX:
				if format & Mesh.ARRAY_FLAG_USE_2D_VERTICES:
					var flat := PackedVector2Array()
					flat.resize(count)
					for j: int in range(count):
						var at: int = j * vertex_size + offsets[i]
						flat[j] = Vector2(vertex.decode_float(at), vertex.decode_float(at + 4))
					result[i] = flat
				elif compressed:
					var points := PackedVector3Array()
					points.resize(count)
					if not format & Mesh.ARRAY_FORMAT_NORMAL:
						# Godot's own `continue` here leaves the vertex array unset (4.7.2): the same.
						continue
					var normals := PackedVector3Array()
					normals.resize(count)
					var tangents := PackedFloat32Array()
					tangents.resize(count * 4)
					for j: int in range(count):
						var n: int = vertex.decode_u32(j * normal_size + offsets[Mesh.ARRAY_NORMAL])
						var axis: Vector3 = Vector3.octahedron_decode(Vector2((n & 0xFFFF) / 65535.0, ((n >> 16) & 0xFFFF) / 65535.0))
						var at: int = j * vertex_size + offsets[i]
						var vec := Vector3(vertex.decode_u16(at) / 65535.0, vertex.decode_u16(at + 2) / 65535.0, vertex.decode_u16(at + 4) / 65535.0)
						# float angle = float(v[3]) / 65535.0: kept as float32.
						var angle: float = _f32(vertex.decode_u16(at + 6) / 65535.0)
						points[j] = (vec * box.size) + box.position
						# _get_tbn_from_axis_angle()
						var sign: float = 1.0 if angle > 0.5 else -1.0
						var turn: float = absf(angle * 2.0 - 1.0) * PI
						var tbn := Basis(axis, turn)
						# tbn.rows[0] and rows[2] (GDScript's x/y/z are the columns).
						var tan := Vector3(tbn.x.x, tbn.y.x, tbn.z.x)
						normals[j] = Vector3(tbn.x.z, tbn.y.z, tbn.z.z)
						tangents[j * 4] = tan.x
						tangents[j * 4 + 1] = tan.y
						tangents[j * 4 + 2] = tan.z
						tangents[j * 4 + 3] = sign
					result[Mesh.ARRAY_NORMAL] = normals
					result[Mesh.ARRAY_TANGENT] = tangents
					result[i] = points
				else:
					var points := PackedVector3Array()
					points.resize(count)
					for j: int in range(count):
						var at: int = j * vertex_size + offsets[i]
						points[j] = Vector3(vertex.decode_float(at), vertex.decode_float(at + 4), vertex.decode_float(at + 8))
					result[i] = points
			Mesh.ARRAY_NORMAL:
				if not compressed:
					var normals := PackedVector3Array()
					normals.resize(count)
					for j: int in range(count):
						var v: int = vertex.decode_u32(j * normal_size + offsets[i])
						normals[j] = Vector3.octahedron_decode(Vector2((v & 0xFFFF) / 65535.0, ((v >> 16) & 0xFFFF) / 65535.0))
					result[i] = normals
			Mesh.ARRAY_TANGENT:
				if not compressed:
					var tangents := PackedFloat32Array()
					tangents.resize(count * 4)
					for j: int in range(count):
						var v: int = vertex.decode_u32(j * normal_size + offsets[i])
						# Vector3::octahedron_tangent_decode()
						var oct := Vector2((v & 0xFFFF) / 65535.0, ((v >> 16) & 0xFFFF) / 65535.0)
						oct.y = oct.y * 2 - 1
						var sign: float = 1.0 if oct.y >= 0.0 else -1.0
						oct.y = absf(oct.y)
						var res: Vector3 = Vector3.octahedron_decode(oct)
						tangents[j * 4] = res.x
						tangents[j * 4 + 1] = res.y
						tangents[j * 4 + 2] = res.z
						tangents[j * 4 + 3] = sign
					result[i] = tangents
			Mesh.ARRAY_COLOR:
				var colours := PackedColorArray()
				colours.resize(count)
				for j: int in range(count):
					var at: int = j * attrib_size + offsets[i]
					colours[j] = Color(attrib[at] / 255.0, attrib[at + 1] / 255.0, attrib[at + 2] / 255.0, attrib[at + 3] / 255.0)
				result[i] = colours
			Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
				var uvs := PackedVector2Array()
				uvs.resize(count)
				var scale := Vector2(uv_scale.x, uv_scale.y) if i == Mesh.ARRAY_TEX_UV else Vector2(uv_scale.z, uv_scale.w)
				var scaled: bool = not uv_scale.is_zero_approx()
				for j: int in range(count):
					var at: int = j * attrib_size + offsets[i]
					if compressed:
						var vec := Vector2(attrib.decode_u16(at) / 65535.0, attrib.decode_u16(at + 2) / 65535.0)
						if scaled:
							vec = (vec - Vector2(0.5, 0.5)) * scale
						uvs[j] = vec
					else:
						uvs[j] = Vector2(attrib.decode_float(at), attrib.decode_float(at + 4))
				result[i] = uvs
			Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3:
				var kind: int = (format >> (Mesh.ARRAY_FORMAT_CUSTOM_BASE + Mesh.ARRAY_FORMAT_CUSTOM_BITS * (i - Mesh.ARRAY_CUSTOM0))) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
				if kind <= Mesh.ARRAY_CUSTOM_RGBA_HALF:
					var size: int = 8 if kind == Mesh.ARRAY_CUSTOM_RGBA_HALF else 4
					var bytes := PackedByteArray()
					bytes.resize(count * size)
					for j: int in range(count):
						var at: int = j * attrib_size + offsets[i]
						for k: int in range(size):
							bytes[j * size + k] = attrib[at + k]
					result[i] = bytes
				elif kind <= Mesh.ARRAY_CUSTOM_RGBA_FLOAT:
					var size: int = kind - Mesh.ARRAY_CUSTOM_R_FLOAT + 1
					var floats := PackedFloat32Array()
					floats.resize(count * size)
					for j: int in range(count):
						var at: int = j * attrib_size + offsets[i]
						for k: int in range(size):
							floats[j * size + k] = attrib.decode_float(at + k * 4)
					result[i] = floats
			Mesh.ARRAY_WEIGHTS:
				var bones: int = 8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
				var weights := PackedFloat32Array()
				weights.resize(count * bones)
				for j: int in range(count):
					var at: int = j * skin_size + offsets[i]
					for k: int in range(bones):
						weights[j * bones + k] = skin.decode_u16(at + k * 2) / 65535.0
				result[i] = weights
			Mesh.ARRAY_BONES:
				var bones: int = 8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
				var ids := PackedInt32Array()
				ids.resize(count * bones)
				for j: int in range(count):
					var at: int = j * skin_size + offsets[i]
					for k: int in range(bones):
						ids[j * bones + k] = skin.decode_u16(at + k * 2)
				result[i] = ids
			Mesh.ARRAY_INDEX:
				var wide: bool = not (count <= (1 << 16) and count > 0)
				if wide:
					result[i] = index.slice(0, index_count * 4).to_int32_array()
				else:
					var ids := PackedInt32Array()
					ids.resize(index_count)
					for j: int in range(index_count):
						ids[j] = index.decode_u16(j * 2)
					result[i] = ids
	return result

## A double made float32, as C++ stores a `float` (Vector2 holds float32).
static func _f32(value: float) -> float:
	return Vector2(value, 0.0).x

## RenderingServer::mesh_surface_make_offsets_from_format(): each array's offset in its buffer and each buffer's stride.
static func _offsets(format: int, count: int, index_count: int) -> Dictionary:
	var offsets := PackedInt32Array()
	offsets.resize(Mesh.ARRAY_MAX)
	var sizes: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])  # vertex, normal, attrib, skin
	var accum: int = -1
	var compressed: bool = format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0
	for i: int in range(Mesh.ARRAY_MAX):
		offsets[i] = 0
		if i == Mesh.ARRAY_VERTEX:
			accum = 0
		elif i == Mesh.ARRAY_NORMAL:
			accum = 1
		elif i == Mesh.ARRAY_COLOR:
			accum = 2
		elif i == Mesh.ARRAY_BONES:
			accum = 3
		if not format & (1 << i):
			continue
		var size: int = 0
		match i:
			Mesh.ARRAY_VERTEX:
				size = (2 if format & Mesh.ARRAY_FLAG_USE_2D_VERTICES else (2 if compressed else 3)) * 4
			Mesh.ARRAY_NORMAL:
				size = 4
			Mesh.ARRAY_TANGENT:
				size = 0 if compressed else 4
			Mesh.ARRAY_COLOR:
				size = 4
			Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
				size = 4 if compressed else 8
			Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3:
				var kind: int = (format >> (Mesh.ARRAY_FORMAT_CUSTOM_BASE + Mesh.ARRAY_FORMAT_CUSTOM_BITS * (i - Mesh.ARRAY_CUSTOM0))) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
				size = [4, 4, 4, 8, 4, 8, 12, 16][kind] if kind < 8 else 0
			Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_BONES:
				size = 2 * (8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4)
			Mesh.ARRAY_INDEX:
				if index_count <= 0:
					continue
				offsets[i] = 2 if count <= (1 << 16) and count > 0 else 4
				continue
		offsets[i] = sizes[accum]
		if i == Mesh.ARRAY_NORMAL or i == Mesh.ARRAY_TANGENT:
			offsets[i] += sizes[0] * count
		sizes[accum] += size
	return {"offsets": offsets, "vertex": sizes[0], "normal": sizes[1], "attrib": sizes[2], "skin": sizes[3]}

## The picture of `texture` as Texture2D.get_image() gives it on the GPU renderer, from its `.ctex` file; null when it
## is not an imported CompressedTexture2D whose data and format this reads (see the class note).
static func image(texture: Texture2D) -> Image:
	if not texture is CompressedTexture2D:
		return null
	return image_file((texture as CompressedTexture2D).load_path)

class PictureRead:
	var original: Vector2i
	var skipped: int = 0

static func mip_level(size: Vector2i, limit: int) -> int:
	var longest: int = maxi(size.x, size.y)
	var level: int = 0
	while limit > 0 and longest > limit:
		longest >>= 1
		level += 1
	return level

static func image_file(path: String, limit: int = 0, info: PictureRead = null) -> Image:
	if path.is_empty():
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 52:
		return null
	var header: PackedByteArray = file.get_buffer(52)
	if header.size() != 52 or header.slice(0, 4).get_string_from_ascii() != "GST2" or header.decode_u32(4) > 1:
		return null
	var kind: int = header.decode_u32(36)
	var original := Vector2i(header.decode_u16(40), header.decode_u16(42))
	var mipmaps: int = header.decode_u32(44)
	var format: int = header.decode_u32(48)
	if original.x == 0 or original.y == 0 or mipmaps > 15 or format >= Image.FORMAT_MAX:
		return null
	var first: int = mini(mipmaps, mip_level(original, limit))
	var size := Vector2i(maxi(1, original.x >> first), maxi(1, original.y >> first))
	if info == null:
		info = PictureRead.new()
	info.original = original
	info.skipped = 0
	var result: Image = null
	if kind == 1 or kind == 2:
		result = _encoded_levels(file, kind, format, mipmaps, first, size, info)
	elif kind == 0:
		result = _raw_levels(file, format, mipmaps, first, size, info)
	return _as_texture(result) if result != null else null

static func _encoded_levels(file: FileAccess, kind: int, format: int, mipmaps: int, first: int, size: Vector2i, info: PictureRead) -> Image:
	var data := PackedByteArray()
	var length: int = file.get_length()
	for level: int in range(mipmaps + 1):
		if file.get_position() + 4 > length:
			return null
		var bytes: int = file.get_32()
		if bytes == 0 or file.get_position() + bytes > length:
			return null
		if level < first:
			file.seek(file.get_position() + bytes)
			info.skipped += bytes
			continue
		var picture := Image.new()
		var encoded: PackedByteArray = file.get_buffer(bytes)
		var error: int = picture.load_png_from_buffer(encoded) if kind == 1 else picture.load_webp_from_buffer(encoded)
		if error != OK or picture.is_empty():
			return null
		if picture.get_format() != format:
			picture.convert(format)
		if first == mipmaps:
			return picture
		data.append_array(picture.get_data())
	return Image.create_from_data(size.x, size.y, true, format, data)

static func _raw_levels(file: FileAccess, format: int, mipmaps: int, first: int, size: Vector2i, info: PictureRead) -> Image:
	if first > 0:
		var block: int = 4 if _BLOCKS.has(format) else 1
		if block == 1 and format not in _PIXELS:
			return null
		var stride: int = Image.create_empty(block, block, false, format).get_data_size()
		for level: int in first:
			var width: int = maxi(1, info.original.x >> level)
			var height: int = maxi(1, info.original.y >> level)
			info.skipped += ceili(float(width) / block) * ceili(float(height) / block) * stride
	var has_levels: bool = first < mipmaps
	var count: int = Image.create_empty(size.x, size.y, has_levels, format).get_data_size()
	if file.get_position() + info.skipped + count > file.get_length():
		return null
	if info.skipped > 0:
		file.seek(file.get_position() + info.skipped)
	var data: PackedByteArray = file.get_buffer(count)
	if data.size() != count:
		return null
	return Image.create_from_data(size.x, size.y, has_levels, format, data)

## Where this runs: "rd" (Forward+, Mobile: a RenderingDevice), "dummy" (--headless: the dummy renderer keeps what was
## loaded) or "" (Compatibility, GL: not read here, its textures and buffers are kept otherwise).
static func renderer() -> String:
	if RenderingServer.get_rendering_device() != null:
		return "rd"
	return "dummy" if DisplayServer.get_name() == "headless" else ""

## `picture` as the renderer's get_image() gives it, or null where that may differ from the file's data. The
## RenderingDevice holds RGB8 as RGBA8 and gives it back as RGB8 (TextureStorage::texture_2d_get()), and decompresses a
## VRAM format the GPU cannot sample (_validate_texture_format()), which is not read here; the dummy renderer keeps the
## picture as loaded.
const _PIXELS: Array[int] = [Image.FORMAT_L8, Image.FORMAT_LA8, Image.FORMAT_R8, Image.FORMAT_RG8, Image.FORMAT_RGB8, Image.FORMAT_RGBA8]
const _BLOCKS: Dictionary[int, int] = {
	Image.FORMAT_DXT1: RenderingDevice.DATA_FORMAT_BC1_RGB_UNORM_BLOCK,
	Image.FORMAT_DXT3: RenderingDevice.DATA_FORMAT_BC2_UNORM_BLOCK,
	Image.FORMAT_DXT5: RenderingDevice.DATA_FORMAT_BC3_UNORM_BLOCK,
	Image.FORMAT_RGTC_R: RenderingDevice.DATA_FORMAT_BC4_UNORM_BLOCK,
	Image.FORMAT_RGTC_RG: RenderingDevice.DATA_FORMAT_BC5_UNORM_BLOCK,
	Image.FORMAT_BPTC_RGBA: RenderingDevice.DATA_FORMAT_BC7_UNORM_BLOCK,
}
static func _as_texture(picture: Image) -> Image:
	match renderer():
		"dummy":
			return picture
		"rd":
			var format: int = picture.get_format()
			if format in _PIXELS:
				return picture
			if _BLOCKS.has(format) and RenderingServer.get_rendering_device().texture_is_format_supported_for_usage(_BLOCKS[format],
					RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT):
				return picture
	return null

## A reader of Godot's binary resource format (core/io/resource_format_binary.cpp, format 6), enough to read one
## property of one resource in the file: the header, the string table, the internal resources' offsets, and the variant
## encoding. Objects (materials, other resources) read as null.
class _Binary:
	var data: PackedByteArray
	var at: int = 0
	var strings: PackedStringArray = []
	var internal: Dictionary[String, int] = {}
	var last: int = -1

	func open(path: String) -> bool:
		var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if raw.size() < 8:
			return false
		var magic: String = raw.slice(0, 4).get_string_from_ascii()
		if magic == "RSCC":
			raw = _inflate(raw)
			if raw.is_empty():
				return false
		elif magic == "RSRC":
			raw = raw.slice(4)
		else:
			return false
		data = raw
		at = 0
		var big_endian: int = _u32()
		var real64: int = _u32()
		if big_endian != 0 or real64 != 0:
			return false
		_u32()  # major
		_u32()  # minor
		var version: int = _u32()
		if version > 6:
			return false
		_text()  # type
		at += 8  # import metadata offset
		var flags: int = _u32()
		if flags & 4:  # real_t is double
			return false
		at += 8  # uid
		if flags & 8:
			_text()  # script class
		at += 11 * 4
		var count: int = _u32()
		for i: int in range(count):
			strings.append(_text())
		count = _u32()
		for i: int in range(count):
			_text()
			_text()
			if flags & 2:
				at += 8
		count = _u32()
		for i: int in range(count):
			var name: String = _text()
			var offset: int = data.decode_u64(at)
			at += 8
			internal[name.trim_prefix("local://")] = offset
			last = offset
		return at <= data.size()

	## The file after the RSCC magic, uncompressed (FileAccessCompressed::open_after_magic()).
	static func _inflate(raw: PackedByteArray) -> PackedByteArray:
		var mode: int = raw.decode_u32(4)
		var block: int = raw.decode_u32(8)
		var total: int = raw.decode_u32(12)
		if block == 0:
			return PackedByteArray()
		var blocks: int = total / block + 1
		var offset: int = 16 + blocks * 4
		var whole := PackedByteArray()
		for i: int in range(blocks):
			var size: int = raw.decode_u32(16 + i * 4)
			var out: int = block if i < blocks - 1 else total - block * (blocks - 1)
			if out > 0:
				var part: PackedByteArray = raw.slice(offset, offset + size).decompress(out, mode)
				if part.size() != out:
					return PackedByteArray()
				whole.append_array(part)
			offset += size
		return whole

	## Property `property` of the internal resource `id` (the last one, the file's main resource, for "").
	func property(id: String, property: StringName) -> Variant:
		var offset: int = last if id.is_empty() else internal.get(id, -1)
		if offset < 0 or offset >= data.size():
			return null
		at = offset
		_text()  # type
		var count: int = _u32()
		for i: int in range(count):
			var name: String = _name()
			var value: Variant = _variant()
			if at < 0:
				return null
			if name == property:
				return value
		return null

	func _u32() -> int:
		if at + 4 > data.size():
			at = data.size() + 1
			return 0
		var value: int = data.decode_u32(at)
		at += 4
		return value

	func _f() -> float:
		var value: float = data.decode_float(at)
		at += 4
		return value

	func _text() -> String:
		var size: int = _u32()
		if size <= 0 or at + size > data.size():
			return ""
		var value: String = data.slice(at, at + size).get_string_from_utf8()
		at += size
		return value

	func _name() -> String:
		var id: int = _u32()
		if id & 0x80000000:
			var size: int = id & 0x7FFFFFFF
			var value: String = data.slice(at, at + size).get_string_from_utf8()
			at += size
			return value
		return strings[id] if id < strings.size() else ""

	func _pad(size: int) -> void:
		var extra: int = 4 - (size % 4)
		if extra < 4:
			at += extra

	func _bytes(size: int) -> PackedByteArray:
		var value: PackedByteArray = data.slice(at, at + size)
		at += size
		return value

	func _variant() -> Variant:
		if at < 0 or at + 4 > data.size():
			at = -1
			return null
		var kind: int = _u32()
		match kind:
			1:  # nil
				return null
			2:
				return _u32() != 0
			3:
				var v: int = _u32()
				return v - (1 << 32) if v & 0x80000000 else v
			40:
				var v: int = data.decode_s64(at)
				at += 8
				return v
			4:
				return _f()
			41:
				var v: float = data.decode_double(at)
				at += 8
				return v
			5:
				return _text()
			44:
				return StringName(_text())
			10:
				return Vector2(_f(), _f())
			45:
				return Vector2i(_s32(), _s32())
			11:
				return Rect2(_f(), _f(), _f(), _f())
			46:
				return Rect2i(_s32(), _s32(), _s32(), _s32())
			12:
				return Vector3(_f(), _f(), _f())
			47:
				return Vector3i(_s32(), _s32(), _s32())
			50:
				return Vector4(_f(), _f(), _f(), _f())
			51:
				return Vector4i(_s32(), _s32(), _s32(), _s32())
			13:
				var n := Vector3(_f(), _f(), _f())
				return Plane(n, _f())
			14:
				return Quaternion(_f(), _f(), _f(), _f())
			15:
				var p := Vector3(_f(), _f(), _f())
				return AABB(p, Vector3(_f(), _f(), _f()))
			18:
				var x := Vector2(_f(), _f())
				var y := Vector2(_f(), _f())
				return Transform2D(x, y, Vector2(_f(), _f()))
			16:
				var r0 := Vector3(_f(), _f(), _f())
				var r1 := Vector3(_f(), _f(), _f())
				var r2 := Vector3(_f(), _f(), _f())
				return Basis(Vector3(r0.x, r1.x, r2.x), Vector3(r0.y, r1.y, r2.y), Vector3(r0.z, r1.z, r2.z))
			17:
				var r0 := Vector3(_f(), _f(), _f())
				var r1 := Vector3(_f(), _f(), _f())
				var r2 := Vector3(_f(), _f(), _f())
				var basis := Basis(Vector3(r0.x, r1.x, r2.x), Vector3(r0.y, r1.y, r2.y), Vector3(r0.z, r1.z, r2.z))
				return Transform3D(basis, Vector3(_f(), _f(), _f()))
			52:
				var cols: Array[Vector4] = []
				for c: int in range(4):
					cols.append(Vector4(_f(), _f(), _f(), _f()))
				return Projection(cols[0], cols[1], cols[2], cols[3])
			20:
				return Color(_f(), _f(), _f(), _f())
			22:  # node path: read and dropped
				var names: int = data.decode_u16(at)
				var subnames: int = data.decode_u16(at + 2) & 0x7FFF
				at += 4
				for i: int in range(names + subnames):
					_name()
				return NodePath()
			23:
				return _u32()
			24:  # object: a reference read and dropped
				var object: int = _u32()
				match object:
					0:
						pass
					1:
						_text()
						_text()
					2, 3:
						_u32()
					_:
						at = -1
				return null
			42, 43:
				return null
			26:
				var size: int = _u32() & 0x7FFFFFFF
				var dict: Dictionary = {}
				for i: int in range(size):
					var key: Variant = _variant()
					var value: Variant = _variant()
					if at < 0:
						return null
					dict[key] = value
				return dict
			30:
				var size: int = _u32() & 0x7FFFFFFF
				var list: Array = []
				list.resize(size)
				for i: int in range(size):
					list[i] = _variant()
					if at < 0:
						return null
				return list
			31:
				var size: int = _u32()
				var value: PackedByteArray = _bytes(size)
				_pad(size)
				return value
			32:
				return _bytes(_u32() * 4).to_int32_array()
			48:
				return _bytes(_u32() * 8).to_int64_array()
			33:
				return _bytes(_u32() * 4).to_float32_array()
			49:
				return _bytes(_u32() * 8).to_float64_array()
			34:
				var size: int = _u32()
				var list := PackedStringArray()
				for i: int in range(size):
					list.append(_text())
				return list
			37:
				return _bytes(_u32() * 8).to_vector2_array()
			35:
				return _bytes(_u32() * 12).to_vector3_array()
			36:
				return _bytes(_u32() * 16).to_color_array()
			53:
				return _bytes(_u32() * 16).to_vector4_array()
		at = -1
		return null

	func _s32() -> int:
		var v: int = _u32()
		return v - (1 << 32) if v & 0x80000000 else v

static func reskinned(data: Dictionary, bones: PackedInt32Array, weights: PackedFloat32Array) -> Dictionary:
	var format: int = TypedRead.int_of(data, "format")
	var count: int = TypedRead.int_of(data, "vertex_count")
	var per: int = 8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
	if not format & Mesh.ARRAY_FORMAT_BONES or not format & Mesh.ARRAY_FORMAT_WEIGHTS:
		return {}
	if bones.size() != count * per or weights.size() != count * per:
		return {}
	var layout: Dictionary = _offsets(format, count, TypedRead.int_of(data, "index_count"))
	var offsets: PackedInt32Array = layout["offsets"]
	var skin_size: int = layout["skin"]
	var given: PackedByteArray = data.get("skin_data", PackedByteArray())
	if given.size() < count * skin_size:
		return {}
	var points: Array = decode(data)
	if points.is_empty() or not points[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return {}
	var vertices: PackedVector3Array = points[Mesh.ARRAY_VERTEX]
	var skin: PackedByteArray = given.duplicate()
	var given_boxes: Array = data.get("bone_aabbs", [])
	var boxes: Array = given_boxes.duplicate()
	for j: int in range(count):
		for k: int in range(per):
			var bone: int = bones[j * per + k]
			var weight: float = weights[j * per + k]
			skin.encode_u16(j * skin_size + offsets[Mesh.ARRAY_BONES] + k * 2, bone)
			skin.encode_u16(j * skin_size + offsets[Mesh.ARRAY_WEIGHTS] + k * 2, int(clampf(weight * 65535.0, 0.0, 65535.0)))
			if weight <= 0.0 or bone >= boxes.size():
				continue
			var box: AABB = boxes[bone]
			boxes[bone] = AABB(vertices[j], Vector3.ZERO) if box.size.x < 0.0 else box.expand(vertices[j])
	var result: Dictionary = data.duplicate()
	result["skin_data"] = skin
	result["bone_aabbs"] = boxes
	return result

## The arrays a renderer gives back (surface_get_arrays()) for a surface made with add_surface_from_arrays(`arrays`)
## and no compression flags: RenderingServer::_surface_set_data() (4.7.2) then _get_array_from_surface(), on the CPU, bit
## for bit. Vertices, UVs and indices come back as given; normals and tangents pass through their 16-bit octahedral
## encoding; a surface with normals and no tangents gets the tangents the renderer makes for it; colours come back as
## 8 bits a channel. Empty for what this does not follow (bones, weights, custom channels, double tangents, 2D
## vertices, no vertices): then the GPU is asked as before. Thread-safe.
static func held(arrays: Array) -> Array:
	if arrays.size() != Mesh.ARRAY_MAX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return []
	for i: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		if arrays[i] != null:
			return []
	if arrays[Mesh.ARRAY_TANGENT] != null and not arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
		return []
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var count: int = points.size()
	if count == 0:
		return []
	var result: Array = []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = points.duplicate()
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var given: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if given.size() != count:
			return []
		var normals := PackedVector3Array()
		normals.resize(count)
		for j: int in range(count):
			var n: int = _oct16(given[j].octahedron_encode())
			normals[j] = Vector3.octahedron_decode(Vector2((n & 0xFFFF) / 65535.0, ((n >> 16) & 0xFFFF) / 65535.0))
		result[Mesh.ARRAY_NORMAL] = normals
		var tangents := PackedFloat32Array()
		tangents.resize(count * 4)
		var source: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		if not source.is_empty() and source.size() != count * 4:
			return []
		for j: int in range(count):
			var tan: Vector3
			var sign: float = 1.0
			if source.is_empty():
				# An arbitrary vector tangential to the normal, as the renderer makes it.
				var normal: Vector3 = given[j]
				tan = Vector3(normal.z, -normal.x, normal.y).cross(normal.normalized()).normalized()
			else:
				tan = Vector3(source[j * 4], source[j * 4 + 1], source[j * 4 + 2])
				sign = source[j * 4 + 3]
			var v: int = _oct16(_tangent_encode(tan, sign))
			if v & 0xFFFF == 0 and (v >> 16) & 0xFFFF == 65535:
				v |= 0xFFFF
			# Vector3::octahedron_tangent_decode()
			var oct := Vector2((v & 0xFFFF) / 65535.0, ((v >> 16) & 0xFFFF) / 65535.0)
			oct.y = oct.y * 2 - 1
			var back: float = 1.0 if oct.y >= 0.0 else -1.0
			oct.y = absf(oct.y)
			var res: Vector3 = Vector3.octahedron_decode(oct)
			tangents[j * 4] = res.x
			tangents[j * 4 + 1] = res.y
			tangents[j * 4 + 2] = res.z
			tangents[j * 4 + 3] = back
		result[Mesh.ARRAY_TANGENT] = tangents
	elif arrays[Mesh.ARRAY_TANGENT] != null:
		return []
	if arrays[Mesh.ARRAY_COLOR] != null:
		var given: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if given.size() != count:
			return []
		var colours := PackedColorArray()
		colours.resize(count)
		for j: int in range(count):
			var c: Color = given[j]
			colours[j] = Color(_u8(c.r) / 255.0, _u8(c.g) / 255.0, _u8(c.b) / 255.0, _u8(c.a) / 255.0)
		result[Mesh.ARRAY_COLOR] = colours
	for i: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[i] != null:
			if not arrays[i] is PackedVector2Array:
				return []
			var uvs: PackedVector2Array = arrays[i]
			if uvs.size() != count:
				return []
			result[i] = uvs.duplicate()
	if arrays[Mesh.ARRAY_INDEX] != null:
		var index_array: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var ids := PackedInt32Array(index_array)
		if count > (1 << 16):
			result[Mesh.ARRAY_INDEX] = ids
		else:
			# Stored as 16 bits: what comes back is the low half, as a renderer reads it.
			for j: int in range(ids.size()):
				ids[j] = ids[j] & 0xFFFF
			result[Mesh.ARRAY_INDEX] = ids
	return result

## Two 16-bit halves of an octahedral pair as stored: (uint16_t)CLAMP(x * 65535, 0, 65535), the product in float32.
static func _oct16(at: Vector2) -> int:
	var x: float = clampf(_f32(at.x * 65535.0), 0.0, 65535.0)
	var y: float = clampf(_f32(at.y * 65535.0), 0.0, 65535.0)
	return int(x) | (int(y) << 16)

## Vector3::octahedron_tangent_encode(), each float32 step.
static func _tangent_encode(tan: Vector3, sign: float) -> Vector2:
	var res: Vector2 = tan.octahedron_encode()
	var y: float = maxf(res.y, _f32(1.0 / 32767.0))
	y = _f32(_f32(y * 0.5) + 0.5)
	y = y if sign >= 0.0 else _f32(1.0 - y)
	return Vector2(res.x, y)

## uint8_t(CLAMP(channel * 255.0, 0.0, 255.0)): the product in double.
static func _u8(channel: float) -> int:
	return int(clampf(channel * 255.0, 0.0, 255.0))
