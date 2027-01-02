class_name LandCutGrid
extends RefCounted

const BUCKET: float = 32.0
const TEXEL: int = 4
const ENTRY_TEXELS: int = 2
const ENTRY: int = ENTRY_TEXELS * TEXEL
const ROW: int = 190
const RECORDS_A_ROW: int = ROW / ENTRY_TEXELS
const HELD_BITS: int = 6
const HELD_MOST: int = 63

var box := Vector4(0.0, 0.0, BUCKET, 0.0)
var wide: int = 0
var deep: int = 0
var count: int = 0
var buckets := PackedFloat32Array()
var records := PackedFloat32Array()
var _filled := PackedInt32Array()
var _image: Image = null

static func of(cuts: Array) -> LandCutGrid:
	var made := LandCutGrid.new()
	made.count = cuts.size()
	if cuts.is_empty():
		return made
	var bounds: Rect2 = cuts[0][0]
	for cut: Array in cuts:
		bounds = bounds.merge(cut[0])
	made.box = Vector4(bounds.position.x, bounds.position.y, BUCKET, 0.0)
	made.wide = floori(bounds.size.x / BUCKET) + 1
	made.deep = floori(bounds.size.y / BUCKET) + 1
	var held: Dictionary[int, Array] = {}
	for at: int in range(cuts.size()):
		var first: Vector2i = made.bucket_of((cuts[at][0] as Rect2).position)
		var last: Vector2i = made.bucket_of((cuts[at][0] as Rect2).end)
		for row: int in range(first.y, mini(last.y, made.deep - 1) + 1):
			for col: int in range(first.x, mini(last.x, made.wide - 1) + 1):
				held.get_or_add(row * made.wide + col, []).append(at)
	made.buckets.resize(made.wide * made.deep)
	for bucket: int in held:
		var kept: int = mini(held[bucket].size(), HELD_MOST)
		if kept < held[bucket].size():
			push_error("LandCutGrid: bucket %d holds %d cuts, the shader reads %d" % [bucket, held[bucket].size(), HELD_MOST])
		made.buckets[bucket] = float(((made.records.size() / ENTRY) << HELD_BITS) | kept)
		made._filled.append(bucket)
		for place: int in range(kept):
			var rect: Rect2 = cuts[held[bucket][place]][0]
			made.records.append_array([rect.position.x, rect.position.y, rect.end.x, rect.end.y, float(cuts[held[bucket][place]][1]), 0.0, 0.0, 0.0])
	return made

func bucket_of(at: Vector2) -> Vector2i:
	return Vector2i(floori((at.x - box.x) / box.z), floori((at.y - box.y) / box.z))

func bucket_rows() -> int:
	return ceili(float(buckets.size()) / ROW)

func record_rows() -> int:
	return ceili(float(records.size() / ENTRY) / RECORDS_A_ROW)

func rows_at(_width: int) -> int:
	return bucket_rows() + record_rows()

func image_at(width: int) -> Image:
	if _image != null and _image.get_width() == width:
		return _image
	_image = Image.create_empty(width, rows_at(width), false, Image.FORMAT_RGBAF)
	for at: int in _filled:
		_image.set_pixel(at % ROW, at / ROW, Color(buckets[at], 0.0, 0.0, 0.0))
	var padded: PackedFloat32Array = records.duplicate()
	padded.resize(record_rows() * ROW * TEXEL)
	var below := Image.create_from_data(ROW, record_rows(), false, Image.FORMAT_RGBAF, padded.to_byte_array())
	_image.blit_rect(below, Rect2i(Vector2i.ZERO, below.get_size()), Vector2i(0, bucket_rows()))
	return _image

func cuts_at(at: Vector2) -> Array[Array]:
	var found: Array[Array] = []
	var bucket: Vector2i = bucket_of(at)
	if bucket.x < 0 or bucket.y < 0 or bucket.x >= wide or bucket.y >= deep:
		return found
	var told: int = roundi(buckets[bucket.y * wide + bucket.x])
	var first: int = told >> HELD_BITS
	for k: int in range(told & HELD_MOST):
		var e: int = (first + k) * ENTRY
		if at.x > records[e] and at.y > records[e + 1] and at.x < records[e + 2] and at.y < records[e + 3]:
			found.append([Rect2(records[e], records[e + 1], records[e + 2] - records[e], records[e + 3] - records[e + 1]), records[e + 4]])
	return found
