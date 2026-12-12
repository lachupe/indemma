class_name LandCutGrid
extends RefCounted

const BUCKET: float = 128.0
const SPAN: int = 2
const ENTRY: int = 5

var box := Vector4(0.0, 0.0, BUCKET, 0.0)
var wide: int = 0
var deep: int = 0
var count: int = 0
var stream := PackedFloat32Array()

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
	var held: Array[PackedInt32Array] = []
	held.resize(made.wide * made.deep)
	for at: int in range(cuts.size()):
		var first: Vector2i = made.bucket_of((cuts[at][0] as Rect2).position)
		var last: Vector2i = made.bucket_of((cuts[at][0] as Rect2).end)
		for row: int in range(first.y, mini(last.y, made.deep - 1) + 1):
			for col: int in range(first.x, mini(last.x, made.wide - 1) + 1):
				held[row * made.wide + col].append(at)
	made.stream.resize(held.size() * SPAN)
	for bucket: int in range(held.size()):
		made.stream[bucket * SPAN] = float(made.stream.size())
		made.stream[bucket * SPAN + 1] = float(held[bucket].size())
		for at: int in held[bucket]:
			var rect: Rect2 = cuts[at][0]
			made.stream.append_array([rect.position.x, rect.position.y, rect.end.x, rect.end.y, float(cuts[at][1])])
	return made

func bucket_of(at: Vector2) -> Vector2i:
	return Vector2i(floori((at.x - box.x) / box.z), floori((at.y - box.y) / box.z))

func rows_at(width: int) -> int:
	return ceili(float(stream.size()) / width)

func image_at(width: int) -> Image:
	var padded: PackedFloat32Array = stream.duplicate()
	padded.resize(width * rows_at(width))
	return Image.create_from_data(width, rows_at(width), false, Image.FORMAT_RF, padded.to_byte_array())

func cuts_at(at: Vector2) -> Array[Array]:
	var found: Array[Array] = []
	var bucket: Vector2i = bucket_of(at)
	if bucket.x < 0 or bucket.y < 0 or bucket.x >= wide or bucket.y >= deep:
		return found
	var index: int = (bucket.y * wide + bucket.x) * SPAN
	var first: int = roundi(stream[index])
	for k: int in range(roundi(stream[index + 1])):
		var e: int = first + k * ENTRY
		if at.x > stream[e] and at.y > stream[e + 1] and at.x < stream[e + 2] and at.y < stream[e + 3]:
			found.append([Rect2(stream[e], stream[e + 1], stream[e + 2] - stream[e], stream[e + 3] - stream[e + 1]), stream[e + 4]])
	return found
