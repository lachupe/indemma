class_name LandPlaceTile
extends RefCounted

const SIDE: int = 264
const WHOLE: int = 528
const POINTS: int = 132
const LAYERS: int = 12
const SHARE_LAYERS: int = 3
const FACTS: int = 3
const CLIFF: int = 4
const SPOTS: int = 5
const WAYS: int = 6
const NEAR: int = 7
const SQUARES: int = 4
const FAR: int = 11
const SQUARE_AT: int = 4
const SQUARE_STEP: int = 256
const LAYER_BYTES: int = SIDE * SIDE * 4

var layers: Array[PackedByteArray] = []
var whole := PackedByteArray()

static func square_corner(k: int) -> Vector2i:
	return Vector2i(SQUARE_AT + SQUARE_STEP * (k & 1), SQUARE_AT + SQUARE_STEP * (k >> 1))

static func webp_bytes(data: PackedByteArray, size: Vector2i, format: Image.Format) -> PackedByteArray:
	var image := Image.new()
	if data.is_empty() or image.load_webp_from_buffer(data) != OK or image.get_size() != size:
		return PackedByteArray()
	image.convert(format)
	return image.get_data()

static func webp(data: PackedByteArray, side: int) -> Image:
	var image := Image.new()
	if image.load_webp_from_buffer(data) != OK or image.get_width() != side or image.get_height() != side:
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image

static func decoded(raw: PackedByteArray, frame_at: Array[int], near: PackedByteArray, far: PackedByteArray, cliff: PackedByteArray) -> LandPlaceTile:
	var out := LandPlaceTile.new()
	out.layers.resize(LAYERS)
	var held: int = raw.size() / LAYER_BYTES
	for n: int in range(held):
		out.layers[frame_at[n] if not frame_at.is_empty() else n] = raw.slice(n * LAYER_BYTES, (n + 1) * LAYER_BYTES)
	if frame_at.is_empty():
		var picture := Image.create_empty(WHOLE, WHOLE, false, Image.FORMAT_RGBA8)
		for k: int in range(SQUARES):
			var square: Image = Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, out.layers[NEAR + k])
			picture.blit_rect(square, Rect2i(0, 0, SIDE, SIDE), square_corner(k))
		out.whole = picture.get_data()
		return out
	var whole_image: Image = webp(near, WHOLE)
	var far_image: Image = webp(far, SIDE)
	var cliff_image: Image = webp(cliff, SIDE)
	if whole_image == null or far_image == null or cliff_image == null:
		return null
	out.whole = whole_image.get_data()
	out.layers[FAR] = far_image.get_data()
	out.layers[CLIFF] = cliff_image.get_data()
	return out

func images() -> Array[Image]:
	var out: Array[Image] = []
	var picture: Image = Image.create_from_data(WHOLE, WHOLE, false, Image.FORMAT_RGBA8, whole)
	for n: int in range(LAYERS):
		if n >= NEAR and n < NEAR + SQUARES:
			out.append(picture.get_region(Rect2i(square_corner(n - NEAR), Vector2i(SIDE, SIDE))))
		else:
			out.append(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, layers[n]))
	return out

func lay_pair(body: PackedByteArray, rect: Rect2i, rank: PackedByteArray) -> void:
	var wide: int = rect.size.x
	var points: int = wide * rect.size.y
	var ways: PackedByteArray = layers[WAYS]
	for n: int in range(points):
		var strength: int = body[8 * points + n]
		if strength == 0:
			continue
		var px: int = rect.position.x + n % wide
		var py: int = rect.position.y + n / wide
		var at_a: int = (py * SIDE + px) * 4
		var at_b: int = (py * SIDE + POINTS + px) * 4
		var wet: int = maxi(ways[at_a + 3], body[n * 4 + 3])
		if strength > rank[py * POINTS + px]:
			rank[py * POINTS + px] = strength
			for c: int in range(3):
				ways[at_a + c] = body[n * 4 + c]
			for c: int in range(4):
				ways[at_b + c] = body[4 * points + n * 4 + c]
		ways[at_a + 3] = wet

func lay_miniature(body: PackedByteArray, rect: Rect2i, rank: PackedByteArray) -> void:
	var wide: int = rect.size.x
	var points: int = wide * rect.size.y
	var fine: int = 16 * points
	var near_at: int = points + 5 * fine
	var far_at: int = near_at + 4 * fine
	var spots_at: int = far_at + fine
	var marks_a_at: int = spots_at + fine
	var marks_b_at: int = marks_a_at + 4 * points
	for n: int in range(points):
		var strength: int = body[n]
		var px: int = rect.position.x + n % wide
		var py: int = rect.position.y + n / wide
		if strength == 0 or strength <= rank[py * POINTS + px]:
			continue
		rank[py * POINTS + px] = strength
		var i: int = n % wide
		var j: int = n / wide
		for b: int in range(2):
			for a: int in range(2):
				var local: int = ((2 * j + b) * 2 * wide + 2 * i + a) * 4
				var texel: int = ((2 * py + b) * SIDE + 2 * px + a) * 4
				for layer: int in range(CLIFF + 1):
					_copy(body, points + layer * fine + local, layers[layer], texel)
				_copy(body, far_at + local, layers[FAR], texel)
		for b: int in range(4):
			for a: int in range(4):
				var local: int = ((4 * j + b) * 4 * wide + 4 * i + a) * 4
				var texel: int = ((4 * py + b) * WHOLE + 4 * px + a) * 4
				whole[texel] = body[near_at + local]
				whole[texel + 1] = body[near_at + local + 1]
				whole[texel + 2] = body[near_at + local + 2]
		for q: int in range(4):
			_copy(body, spots_at + (n * 4 + q) * 4, layers[SPOTS], (((q >> 1) * POINTS + py) * SIDE + (q & 1) * POINTS + px) * 4)
		_copy(body, marks_a_at + n * 4, layers[WAYS], ((POINTS + py) * SIDE + px) * 4)
		_copy(body, marks_b_at + n * 4, layers[WAYS], ((POINTS + py) * SIDE + POINTS + px) * 4)

static func _copy(from: PackedByteArray, at: int, into: PackedByteArray, to: int) -> void:
	into[to] = from[at]
	into[to + 1] = from[at + 1]
	into[to + 2] = from[at + 2]
	into[to + 3] = from[at + 3]
