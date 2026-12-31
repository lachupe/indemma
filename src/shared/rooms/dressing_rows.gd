class_name DressingRows
extends RefCounted
const LapSpy_dressing_rows = preload("res://tools/lap_spy.gd")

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
	LapSpy_dressing_rows.lap("dressing_rows:28")
	kind = row_kind

func size() -> int:
	LapSpy_dressing_rows.lap("dressing_rows:31")
	return where.size()

func append(pose: Transform3D, tint: Color, row_class: int, row_rank: int, row_start: float) -> void:
	LapSpy_dressing_rows.lap("dressing_rows:34")
	var x: Vector3 = pose.basis.x
	LapSpy_dressing_rows.lap("dressing_rows:35")
	where.append(pose.origin)
	LapSpy_dressing_rows.lap("dressing_rows:36")
	yaw.append(atan2(-x.z, x.x))
	LapSpy_dressing_rows.lap("dressing_rows:37")
	scale.append(Vector2(x.x, x.z).length())
	LapSpy_dressing_rows.lap("dressing_rows:38")
	rise.append(pose.basis.y.length())
	LapSpy_dressing_rows.lap("dressing_rows:39")
	colour.append(tint)
	LapSpy_dressing_rows.lap("dressing_rows:40")
	kind_class.append(row_class)
	LapSpy_dressing_rows.lap("dressing_rows:41")
	rank.append(row_rank)
	LapSpy_dressing_rows.lap("dressing_rows:42")
	start.append(row_start)

func pose(i: int) -> Transform3D:
	LapSpy_dressing_rows.lap("dressing_rows:45")
	return Transform3D(Basis(Vector3.UP, yaw[i]).scaled(Vector3(scale[i], rise[i], scale[i])), where[i])

func poses(upto: int = -1) -> Array:
	LapSpy_dressing_rows.lap("dressing_rows:48")
	var out: Array = []
	LapSpy_dressing_rows.lap("dressing_rows:49")
	for i: int in range(where.size() if upto < 0 else upto):
		LapSpy_dressing_rows.lap("dressing_rows:50")
		out.append(pose(i))
	LapSpy_dressing_rows.lap("dressing_rows:51")
	return out

func lay_out(dial: Dictionary, shown: Dictionary[int, int], with_custom: bool) -> void:
	LapSpy_dressing_rows.lap("dressing_rows:54")
	var span: Vector2 = DistanceDial.starts(dial)
	LapSpy_dressing_rows.lap("dressing_rows:55")
	var picked: Array[int] = []
	LapSpy_dressing_rows.lap("dressing_rows:56")
	var laid_start: Dictionary[int, float] = {}
	LapSpy_dressing_rows.lap("dressing_rows:57")
	for i: int in range(own, where.size()):
		LapSpy_dressing_rows.lap("dressing_rows:58")
		var wanted: int = int(shown.get(int(kind_class[i]), 0))
		LapSpy_dressing_rows.lap("dressing_rows:59")
		if rank[i] >= wanted:
			LapSpy_dressing_rows.lap("dressing_rows:60")
			continue
		LapSpy_dressing_rows.lap("dressing_rows:61")
		picked.append(i)
		LapSpy_dressing_rows.lap("dressing_rows:62")
		laid_start[i] = lerpf(span.x, span.y, (float(rank[i]) + 0.5) / float(wanted))
	LapSpy_dressing_rows.lap("dressing_rows:63")
	picked.sort_custom(func(a: int, b: int) -> bool:
		return laid_start[a] < laid_start[b] or laid_start[a] == laid_start[b] and rank[a] < rank[b])
	LapSpy_dressing_rows.lap("dressing_rows:65")
	var order: Array[int] = []
	LapSpy_dressing_rows.lap("dressing_rows:66")
	for i: int in range(own):
		LapSpy_dressing_rows.lap("dressing_rows:67")
		order.append(i)
	LapSpy_dressing_rows.lap("dressing_rows:68")
	order.append_array(picked)
	LapSpy_dressing_rows.lap("dressing_rows:69")
	count = order.size()
	LapSpy_dressing_rows.lap("dressing_rows:70")
	stride = STRIDE if with_custom else PLAIN_STRIDE
	LapSpy_dressing_rows.lap("dressing_rows:71")
	laid = PackedFloat32Array()
	LapSpy_dressing_rows.lap("dressing_rows:72")
	laid.resize(count * stride)
	LapSpy_dressing_rows.lap("dressing_rows:73")
	custom = PackedColorArray()
	LapSpy_dressing_rows.lap("dressing_rows:74")
	starts = PackedFloat32Array()
	LapSpy_dressing_rows.lap("dressing_rows:75")
	bias = 1.0
	LapSpy_dressing_rows.lap("dressing_rows:76")
	own_bias = 1.0
	LapSpy_dressing_rows.lap("dressing_rows:77")
	for k: int in range(count):
		LapSpy_dressing_rows.lap("dressing_rows:78")
		var i: int = order[k]
		LapSpy_dressing_rows.lap("dressing_rows:79")
		var form: Transform3D = pose(i)
		LapSpy_dressing_rows.lap("dressing_rows:80")
		var at: int = k * stride
		LapSpy_dressing_rows.lap("dressing_rows:81")
		var b: Basis = form.basis
		LapSpy_dressing_rows.lap("dressing_rows:82")
		laid[at] = b.x.x
		LapSpy_dressing_rows.lap("dressing_rows:83")
		laid[at + 1] = b.y.x
		LapSpy_dressing_rows.lap("dressing_rows:84")
		laid[at + 2] = b.z.x
		LapSpy_dressing_rows.lap("dressing_rows:85")
		laid[at + 3] = form.origin.x
		LapSpy_dressing_rows.lap("dressing_rows:86")
		laid[at + 4] = b.x.y
		LapSpy_dressing_rows.lap("dressing_rows:87")
		laid[at + 5] = b.y.y
		LapSpy_dressing_rows.lap("dressing_rows:88")
		laid[at + 6] = b.z.y
		LapSpy_dressing_rows.lap("dressing_rows:89")
		laid[at + 7] = form.origin.y
		LapSpy_dressing_rows.lap("dressing_rows:90")
		laid[at + 8] = b.x.z
		LapSpy_dressing_rows.lap("dressing_rows:91")
		laid[at + 9] = b.y.z
		LapSpy_dressing_rows.lap("dressing_rows:92")
		laid[at + 10] = b.z.z
		LapSpy_dressing_rows.lap("dressing_rows:93")
		laid[at + 11] = form.origin.z
		LapSpy_dressing_rows.lap("dressing_rows:94")
		var tint: Color = colour[i]
		LapSpy_dressing_rows.lap("dressing_rows:95")
		laid[at + 12] = tint.r
		LapSpy_dressing_rows.lap("dressing_rows:96")
		laid[at + 13] = tint.g
		LapSpy_dressing_rows.lap("dressing_rows:97")
		laid[at + 14] = tint.b
		LapSpy_dressing_rows.lap("dressing_rows:98")
		laid[at + 15] = tint.a
		LapSpy_dressing_rows.lap("dressing_rows:99")
		var most: float = maxf(scale[i], rise[i])
		LapSpy_dressing_rows.lap("dressing_rows:100")
		bias = maxf(bias, most)
		LapSpy_dressing_rows.lap("dressing_rows:101")
		if k < own:
			LapSpy_dressing_rows.lap("dressing_rows:102")
			own_bias = maxf(own_bias, most)
		LapSpy_dressing_rows.lap("dressing_rows:103")
		feet = AABB(form.origin, Vector3.ZERO) if k == 0 else feet.expand(form.origin)
		LapSpy_dressing_rows.lap("dressing_rows:104")
		if with_custom:
			LapSpy_dressing_rows.lap("dressing_rows:105")
			var data: Color = PiecePlacer.row_custom(dial, int(kind_class[i]), float(laid_start.get(i, 0.0)))
			LapSpy_dressing_rows.lap("dressing_rows:106")
			custom.append(data)
			LapSpy_dressing_rows.lap("dressing_rows:107")
			laid[at + 16] = data.r
			LapSpy_dressing_rows.lap("dressing_rows:108")
			laid[at + 17] = data.g
			LapSpy_dressing_rows.lap("dressing_rows:109")
			laid[at + 18] = data.b
			LapSpy_dressing_rows.lap("dressing_rows:110")
			laid[at + 19] = data.a
			LapSpy_dressing_rows.lap("dressing_rows:111")
			if k >= own:
				LapSpy_dressing_rows.lap("dressing_rows:112")
				starts.append(data.r)

func keep_laid() -> void:
	LapSpy_dressing_rows.lap("dressing_rows:115")
	where = PackedVector3Array()
	LapSpy_dressing_rows.lap("dressing_rows:116")
	yaw = PackedFloat32Array()
	LapSpy_dressing_rows.lap("dressing_rows:117")
	scale = PackedFloat32Array()
	LapSpy_dressing_rows.lap("dressing_rows:118")
	rise = PackedFloat32Array()
	LapSpy_dressing_rows.lap("dressing_rows:119")
	colour = PackedColorArray()
	LapSpy_dressing_rows.lap("dressing_rows:120")
	kind_class = PackedByteArray()
	LapSpy_dressing_rows.lap("dressing_rows:121")
	rank = PackedInt32Array()
	LapSpy_dressing_rows.lap("dressing_rows:122")
	start = PackedFloat32Array()

func to_p(room: int, kind_index: int) -> Dictionary:
	LapSpy_dressing_rows.lap("dressing_rows:125")
	var position: Array = []
	LapSpy_dressing_rows.lap("dressing_rows:126")
	var tint: Array = []
	LapSpy_dressing_rows.lap("dressing_rows:127")
	for i: int in range(where.size()):
		LapSpy_dressing_rows.lap("dressing_rows:128")
		position.append([where[i].x, where[i].y, where[i].z])
		LapSpy_dressing_rows.lap("dressing_rows:129")
		tint.append([colour[i].r / DressingPlan.COLOUR_TOP, colour[i].g / DressingPlan.COLOUR_TOP, colour[i].b / DressingPlan.COLOUR_TOP])
	LapSpy_dressing_rows.lap("dressing_rows:130")
	return {"room": room, "kind": kind_index, "own": own, "extra": where.size() - own, "position": position,
		"yaw": Array(yaw), "scale": Array(scale), "rise": Array(rise), "colour": tint, "class": Array(kind_class),
		"rank": Array(rank), "start": Array(start)}

static func from_p(group: Dictionary, row_kind: String) -> DressingRows:
	LapSpy_dressing_rows.lap("dressing_rows:135")
	var out := DressingRows.new(row_kind)
	LapSpy_dressing_rows.lap("dressing_rows:136")
	out.own = int(group["own"])
	LapSpy_dressing_rows.lap("dressing_rows:137")
	out.where = group["position"]
	LapSpy_dressing_rows.lap("dressing_rows:138")
	out.yaw = group["yaw"]
	LapSpy_dressing_rows.lap("dressing_rows:139")
	out.scale = group["scale"]
	LapSpy_dressing_rows.lap("dressing_rows:140")
	out.rise = group["rise"]
	LapSpy_dressing_rows.lap("dressing_rows:141")
	for tint: Color in group["colour"] as PackedColorArray:
		LapSpy_dressing_rows.lap("dressing_rows:142")
		out.colour.append(Color(tint.r * DressingPlan.COLOUR_TOP, tint.g * DressingPlan.COLOUR_TOP, tint.b * DressingPlan.COLOUR_TOP))
	LapSpy_dressing_rows.lap("dressing_rows:143")
	out.kind_class = group["class"]
	LapSpy_dressing_rows.lap("dressing_rows:144")
	out.rank = group["rank"]
	LapSpy_dressing_rows.lap("dressing_rows:145")
	out.start = group["start"]
	LapSpy_dressing_rows.lap("dressing_rows:146")
	return out
