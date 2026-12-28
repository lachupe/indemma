class_name DressingRows
extends RefCounted

const STRIDE: int = 20
const PLAIN_STRIDE: int = 16

var kind: String = ""
var own: int = 0
var where := PackedVector3Array()
var yaw := PackedFloat32Array()
var scale := PackedFloat32Array()
var rise := PackedFloat32Array()
var colour := PackedColorArray()
var kind_class := PackedByteArray()
var rank := PackedInt32Array()
var start := PackedFloat32Array()

var laid := PackedFloat32Array()
var stride: int = PLAIN_STRIDE
var count: int = 0
var custom := PackedColorArray()
var starts := PackedFloat32Array()
var feet := AABB()
var bias: float = 1.0
var own_bias: float = 1.0

func _init(row_kind: String = "") -> void:
	kind = row_kind

func size() -> int:
	return where.size()

func append(pose: Transform3D, tint: Color, row_class: int, row_rank: int, row_start: float) -> void:
	var x: Vector3 = pose.basis.x
	where.append(pose.origin)
	yaw.append(atan2(-x.z, x.x))
	scale.append(Vector2(x.x, x.z).length())
	rise.append(pose.basis.y.length())
	colour.append(tint)
	kind_class.append(row_class)
	rank.append(row_rank)
	start.append(row_start)

func pose(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw[i]).scaled(Vector3(scale[i], rise[i], scale[i])), where[i])

func poses(upto: int = -1) -> Array:
	var out: Array = []
	for i: int in range(where.size() if upto < 0 else upto):
		out.append(pose(i))
	return out

func lay_out(dial: Dictionary, shown: Dictionary[int, int], with_custom: bool) -> void:
	var span: Vector2 = DistanceDial.starts(dial)
	var picked: Array[int] = []
	var laid_start: Dictionary[int, float] = {}
	for i: int in range(own, where.size()):
		var wanted: int = int(shown.get(int(kind_class[i]), 0))
		if rank[i] >= wanted:
			continue
		picked.append(i)
		laid_start[i] = lerpf(span.x, span.y, (float(rank[i]) + 0.5) / float(wanted))
	picked.sort_custom(func(a: int, b: int) -> bool:
		return laid_start[a] < laid_start[b] or laid_start[a] == laid_start[b] and rank[a] < rank[b])
	var order: Array[int] = []
	for i: int in range(own):
		order.append(i)
	order.append_array(picked)
	count = order.size()
	stride = STRIDE if with_custom else PLAIN_STRIDE
	laid = PackedFloat32Array()
	laid.resize(count * stride)
	custom = PackedColorArray()
	starts = PackedFloat32Array()
	bias = 0.0
	own_bias = 0.0
	for k: int in range(count):
		var i: int = order[k]
		var form: Transform3D = pose(i)
		var at: int = k * stride
		var b: Basis = form.basis
		laid[at] = b.x.x
		laid[at + 1] = b.y.x
		laid[at + 2] = b.z.x
		laid[at + 3] = form.origin.x
		laid[at + 4] = b.x.y
		laid[at + 5] = b.y.y
		laid[at + 6] = b.z.y
		laid[at + 7] = form.origin.y
		laid[at + 8] = b.x.z
		laid[at + 9] = b.y.z
		laid[at + 10] = b.z.z
		laid[at + 11] = form.origin.z
		var tint: Color = colour[i]
		laid[at + 12] = tint.r
		laid[at + 13] = tint.g
		laid[at + 14] = tint.b
		laid[at + 15] = tint.a
		var most: float = maxf(scale[i], rise[i]) if is_finite(scale[i]) and is_finite(rise[i]) else 1.0
		bias = maxf(bias, most)
		if k < own:
			own_bias = maxf(own_bias, most)
		feet = AABB(form.origin, Vector3.ZERO) if k == 0 else feet.expand(form.origin)
		if with_custom:
			var data: Color = PiecePlacer.row_custom(dial, int(kind_class[i]), float(laid_start.get(i, 0.0)))
			custom.append(data)
			laid[at + 16] = data.r
			laid[at + 17] = data.g
			laid[at + 18] = data.b
			laid[at + 19] = data.a
			if k >= own:
				starts.append(data.r)
	if bias <= 0.0:
		bias = 1.0
	if own_bias <= 0.0:
		own_bias = 1.0

func keep_laid() -> void:
	where = PackedVector3Array()
	yaw = PackedFloat32Array()
	scale = PackedFloat32Array()
	rise = PackedFloat32Array()
	colour = PackedColorArray()
	kind_class = PackedByteArray()
	rank = PackedInt32Array()
	start = PackedFloat32Array()

func to_p(room: int, kind_index: int) -> Dictionary:
	var position: Array = []
	var tint: Array = []
	for i: int in range(where.size()):
		position.append([where[i].x, where[i].y, where[i].z])
		tint.append([colour[i].r / DressingPlan.COLOUR_TOP, colour[i].g / DressingPlan.COLOUR_TOP, colour[i].b / DressingPlan.COLOUR_TOP])
	return {"room": room, "kind": kind_index, "own": own, "extra": where.size() - own, "position": position,
		"yaw": Array(yaw), "scale": Array(scale), "rise": Array(rise), "colour": tint, "class": Array(kind_class),
		"rank": Array(rank), "start": Array(start)}

static func from_p(group: Dictionary, row_kind: String) -> DressingRows:
	var out := DressingRows.new(row_kind)
	out.own = int(group["own"])
	out.where = group["position"]
	out.yaw = group["yaw"]
	out.scale = group["scale"]
	out.rise = group["rise"]
	for tint: Color in group["colour"] as PackedColorArray:
		out.colour.append(Color(tint.r * DressingPlan.COLOUR_TOP, tint.g * DressingPlan.COLOUR_TOP, tint.b * DressingPlan.COLOUR_TOP))
	out.kind_class = group["class"]
	out.rank = group["rank"]
	out.start = group["start"]
	return out
