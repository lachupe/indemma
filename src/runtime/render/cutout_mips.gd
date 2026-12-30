extends RefCounted

const SHEETS: String = "_levels_color.png"
const BLOCK: int = 16
const TEXELS: int = 16
const OPAQUE: int = 255
const ALL_CLEAR: int = 0x249249249249

static func covered(image: Image, whole: bool) -> Image:
	if image.get_format() != Image.FORMAT_DXT5 or not image.has_mipmaps():
		return image
	var data: PackedByteArray = image.get_data()
	var levels: int = image.get_mipmap_count()
	for level: int in range(1 if whole else 0, levels + 1):
		var end: int = data.size() if level == levels else image.get_mipmap_offset(level + 1)
		var owed: int = 0
		for at: int in range(image.get_mipmap_offset(level), end, BLOCK):
			owed = _cut(data, at, owed)
	return Image.create_from_data(image.get_width(), image.get_height(), true, image.get_format(), data)

static func _cut(data: PackedByteArray, at: int, owed: int) -> int:
	var first: int = data[at]
	var second: int = data[at + 1]
	var codes: int = (data.decode_u64(at) >> 16) & 0xffffffffffff
	if codes == 0 and first == second and (first == 0 or first == OPAQUE):
		return owed
	var values: PackedInt32Array = _values(first, second)
	var total: int = owed
	for texel: int in TEXELS:
		total += values[(codes >> (3 * texel)) & 7]
	var passing: int = clampi(roundi(float(total) / OPAQUE), 0, TEXELS)
	var written: int = ALL_CLEAR
	var taken: int = 0
	var used: int = 0
	while taken < passing:
		var code: int = -1
		for other: int in 8:
			if used & (1 << other) == 0 and (code < 0 or values[other] > values[code]):
				code = other
		used |= 1 << code
		for texel: int in TEXELS:
			if taken < passing and (codes >> (3 * texel)) & 7 == code:
				written &= ~(7 << (3 * texel))
				taken += 1
	data.encode_u64(at, OPAQUE | (written << 16))
	return total - passing * OPAQUE

static func _values(first: int, second: int) -> PackedInt32Array:
	var steps: int = 7 if first > second else 5
	var values := PackedInt32Array([first, second])
	for step: int in range(1, steps):
		values.append(floori(float((steps - step) * first + step * second) / steps))
	if steps == 5:
		values.append(0)
		values.append(OPAQUE)
	return values
