class_name SmallRing
extends RefCounted

const PATH: String = "res://data/house_kit/small_rings.json"
const STEP: float = 6.0
const SINK: float = 0.12
const CAP_HEIGHT: float = 0.9
const CAP_OVER: float = 0.35
const POST: float = 1.6
const LINTEL: float = 1.2
const LEAF_THICK: float = 0.3
const FRONT_RATIO: float = 2.4
const ARCH_OPENING := Vector2(0.54, 0.77)
const ARCH_LEAF_SHARE: float = 0.92
const MERLON_PITCH: float = 3.0
const MERLON_SHARE: float = 0.5
const MOST_GAP: float = 4.5
const MEETS: float = 0.5

var town: SmallTown
var form: SmallTown.Form
var data: Dictionary
var gap: float = 0.0


static func of(space: StringName) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "rings"), str(space))


static func tone(paint: Array) -> Color:
	return HouseKitCrown.mean_tone(TypedRead.text_of(paint[0]), TypedRead.text_of(paint[1]))


static func point_of(raw: Variant) -> Vector2:
	var pair: Array = TypedRead.arr_of(raw)
	return Vector2(TypedRead.num_of(pair[0]), TypedRead.num_of(pair[1]))


static func bounds(ring: Dictionary) -> Rect2:
	var found := Rect2()
	var seen := false
	for run: Variant in TypedRead.arr(ring, "runs"):
		var reach := TypedRead.num(TypedRead.dict_of(run), "thick") * 0.5 + TypedRead.num(TypedRead.dict_of(run), "over", CAP_OVER)
		for raw: Variant in TypedRead.arr(TypedRead.dict_of(run), "points"):
			var box := Rect2(point_of(raw), Vector2.ZERO).grow(reach)
			found = box if not seen else found.merge(box)
			seen = true
	for tower: Variant in TypedRead.arr(ring, "towers"):
		var row := TypedRead.dict_of(tower)
		var box := Rect2(point_of(row["at"]), Vector2.ZERO).grow(TypedRead.num(row, "width") * 0.5 + CAP_OVER)
		found = box if not seen else found.merge(box)
		seen = true
	return found


static func draw(into: SmallTown, made: SmallTown.Form, ring: Dictionary, gate_width: float) -> void:
	var drawer := SmallRing.new()
	drawer.town = into
	drawer.form = made
	drawer.data = ring
	drawer.gap = minf(gate_width * 0.5 / into.scale, MOST_GAP)
	drawer.lay()


func lay() -> void:
	var gates := TypedRead.arr(data, "gates")
	for run: Variant in TypedRead.arr(data, "runs"):
		var row := TypedRead.dict_of(run)
		var points: Array = TypedRead.arr(row, "points")
		for i: int in range(points.size() - 1):
			run_segment(row, point_of(points[i]), point_of(points[i + 1]), gates)
	for tower: Variant in TypedRead.arr(data, "towers"):
		stand_tower(TypedRead.dict_of(tower))
	for gate: Variant in gates:
		stand_gate(TypedRead.dict_of(gate))


func front_piece(row: Dictionary) -> Dictionary:
	var front := TypedRead.dict(row, "front")
	return NatureKit.entry_of(TypedRead.text(front, "gate")) if not front.is_empty() else {}


func front_scale(row: Dictionary) -> float:
	var entry := front_piece(row)
	var high := maxf(TypedRead.num(entry, "height", 6.5), 0.01)
	return TypedRead.num(nearest(point_of(row["at"])), "height", 5.0) * FRONT_RATIO / high


func gap_of(row: Dictionary) -> float:
	if TypedRead.dict(row, "front").is_empty():
		return gap
	return TypedRead.num(front_piece(row), "width", 7.0) * front_scale(row) * 0.5


func ground(at: Vector2) -> float:
	return town.lay(at.x, at.y)


func tall(metres: float) -> float:
	return metres * town.scale * SmallTown.STEEP


func cuts_of(from: Vector2, to: Vector2, gates: Array) -> Array[Vector2]:
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var cuts: Array[Vector2] = []
	for gate: Variant in gates:
		var at := point_of(TypedRead.dict_of(gate)["at"])
		var offset := (at - from).dot(along)
		var aside := absf((at - from).cross(along))
		var half := gap_of(TypedRead.dict_of(gate))
		if aside <= MEETS and offset >= -half and offset <= length + half:
			cuts.append(Vector2(offset - half, offset + half))
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return cuts


func run_segment(row: Dictionary, from: Vector2, to: Vector2, gates: Array) -> void:
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var start := 0.0
	for cut: Vector2 in cuts_of(from, to, gates):
		if cut.x > start:
			slab(row, from + along * start, from + along * minf(cut.x, length))
		start = maxf(start, cut.y)
	if start < length:
		slab(row, from + along * start, to)


func slab(row: Dictionary, from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	if length < 0.01:
		return
	var parts := maxi(ceili(length / STEP), 1)
	var body := tone(TypedRead.arr(row, "paint"))
	var cap := tone(TypedRead.arr(row, "cap"))
	var half := TypedRead.num(row, "thick") * 0.5
	var height := TypedRead.num(row, "height")
	var side := (to - from).normalized().rotated(PI * 0.5)
	for part: int in parts:
		var a := from.lerp(to, float(part) / parts)
		var b := from.lerp(to, float(part + 1) / parts)
		var low_a := ground(a) - SINK
		var low_b := ground(b) - SINK
		var top_a := ground(a) + tall(height)
		var top_b := ground(b) + tall(height)
		var cap_a := top_a - tall(CAP_HEIGHT)
		var cap_b := top_b - tall(CAP_HEIGHT)
		prism(a, b, side, half, low_a, low_b, cap_a, cap_b, body)
		prism(a, b, side, half + TypedRead.num(row, "over", CAP_OVER), cap_a, cap_b, top_a, top_b, cap, true)
		if TypedRead.num(row, "merlon") > 0.0:
			crenel(row, a, b, side, half, top_a, top_b, tall(TypedRead.num(row, "merlon")), cap)
		if TypedRead.num(row, "point") > 0.0:
			stakes(row, a, b, side, half, top_a, top_b, tall(TypedRead.num(row, "point")), cap)


func crenel(row: Dictionary, a: Vector2, b: Vector2, side: Vector2, half: float, top_a: float, top_b: float, rise: float, colour: Color) -> void:
	var near := form
	form = town.fine
	crenel_into(row, a, b, side, half, top_a, top_b, rise, colour)
	form = near


func stakes(row: Dictionary, a: Vector2, b: Vector2, side: Vector2, half: float, top_a: float, top_b: float, rise: float, colour: Color) -> void:
	var near := form
	form = town.fine
	var pitch := TypedRead.num(row, "pitch", MERLON_PITCH)
	var count := maxi(roundi(a.distance_to(b) / pitch), 1)
	for stake: int in count:
		var first := float(stake) / count
		var last := float(stake + 1) / count
		var low := a.lerp(b, first)
		var high := a.lerp(b, last)
		var middle := (low + high) * 0.5
		var base := lerpf(top_a, top_b, (first + last) * 0.5)
		var spread := side * half
		var corners: Array[Vector3] = [
			town.at((low + spread).x, base, (low + spread).y), town.at((high + spread).x, base, (high + spread).y),
			town.at((high - spread).x, base, (high - spread).y), town.at((low - spread).x, base, (low - spread).y)]
		var tip := town.at(middle.x, base + rise, middle.y)
		for i: int in 4:
			var from := corners[i]
			var to := corners[(i + 1) % 4]
			var outward := ((from + to) * 0.5 - town.at(middle.x, base, middle.y)).normalized() + Vector3.UP
			var held := PackedVector3Array([from, to, tip])
			if (held[1] - held[0]).cross(held[2] - held[0]).dot(outward) < 0.0:
				held.reverse()
			form.fan(held, colour)
	form = near


func crenel_into(row: Dictionary, a: Vector2, b: Vector2, side: Vector2, half: float, top_a: float, top_b: float, rise: float, colour: Color) -> void:
	var pitch := TypedRead.num(row, "pitch", MERLON_PITCH)
	var share := TypedRead.num(row, "share", MERLON_SHARE)
	var count := maxi(roundi(a.distance_to(b) / pitch), 1)
	for tooth: int in count:
		var first := (tooth + 0.5 - share * 0.5) / count
		var last := (tooth + 0.5 + share * 0.5) / count
		var low_a := lerpf(top_a, top_b, first)
		var low_b := lerpf(top_a, top_b, last)
		prism(a.lerp(b, first), a.lerp(b, last), side, half, low_a, low_b, low_a + rise, low_b + rise, colour)


func prism(a: Vector2, b: Vector2, side: Vector2, half: float, low_a: float, low_b: float, high_a: float, high_b: float, colour: Color, underside: bool = false) -> void:
	var over := side * half
	var a_out := town.at((a + over).x, 0.0, (a + over).y)
	var a_in := town.at((a - over).x, 0.0, (a - over).y)
	var b_out := town.at((b + over).x, 0.0, (b + over).y)
	var b_in := town.at((b - over).x, 0.0, (b - over).y)
	var out_face := Vector3(side.x, 0.0, side.y)
	var along := (b_out - a_out).normalized()
	quad([a_out + Vector3.UP * low_a, b_out + Vector3.UP * low_b, b_out + Vector3.UP * high_b, a_out + Vector3.UP * high_a], out_face, colour)
	quad([a_in + Vector3.UP * low_a, b_in + Vector3.UP * low_b, b_in + Vector3.UP * high_b, a_in + Vector3.UP * high_a], -out_face, colour)
	quad([a_out + Vector3.UP * high_a, b_out + Vector3.UP * high_b, b_in + Vector3.UP * high_b, a_in + Vector3.UP * high_a], Vector3.UP, colour)
	if underside:
		quad([a_out + Vector3.UP * low_a, b_out + Vector3.UP * low_b, b_in + Vector3.UP * low_b, a_in + Vector3.UP * low_a], Vector3.DOWN, colour)
	quad([a_out + Vector3.UP * low_a, a_in + Vector3.UP * low_a, a_in + Vector3.UP * high_a, a_out + Vector3.UP * high_a], -along, colour)
	quad([b_out + Vector3.UP * low_b, b_in + Vector3.UP * low_b, b_in + Vector3.UP * high_b, b_out + Vector3.UP * high_b], along, colour)


func quad(corners: Array[Vector3], outward: Vector3, colour: Color) -> void:
	var held := PackedVector3Array(corners)
	if (held[1] - held[0]).cross(held[2] - held[0]).dot(outward) < 0.0:
		held.reverse()
	form.fan(held, colour)


func block(middle: Vector2, half: Vector2, low: float, high: float, colour: Color, underside: bool = false) -> void:
	var corners: Array[Vector2] = [middle + Vector2(-half.x, -half.y), middle + Vector2(half.x, -half.y), middle + Vector2(half.x, half.y), middle + Vector2(-half.x, half.y)]
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var wall := (b - a).normalized().rotated(PI * 0.5)
		var from := town.at(a.x, low, a.y)
		var to := town.at(b.x, low, b.y)
		quad([from, to, Vector3(to.x, high, to.z), Vector3(from.x, high, from.z)], Vector3(wall.x, 0.0, wall.y), colour)
	var roof: Array[Vector3] = []
	var floor_corners: Array[Vector3] = []
	for corner: Vector2 in corners:
		roof.append(town.at(corner.x, high, corner.y))
		floor_corners.append(town.at(corner.x, low, corner.y))
	quad(roof, Vector3.UP, colour)
	if underside:
		quad(floor_corners, Vector3.DOWN, colour)


func stand_tower(row: Dictionary) -> void:
	var at := point_of(row["at"])
	if not TypedRead.text(row, "piece").is_empty():
		var entry := NatureKit.entry_of(TypedRead.text(row, "piece"))
		var made := TypedRead.num(row, "height") / maxf(TypedRead.num(entry, "height", 14.0), 0.01)
		town.fronts.append({"piece": TypedRead.text(row, "piece"), "at": at, "yaw": 0.0, "scale": made, "foot": ground(at) - SINK})
		return
	var half := TypedRead.num(row, "width") * 0.5
	var foot := ground(at)
	for corner: Vector2 in [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]:
		foot = minf(foot, ground(at + corner))
	var top := foot + tall(TypedRead.num(row, "height"))
	block(at, Vector2(half, half), foot - SINK, top - tall(CAP_HEIGHT), tone(TypedRead.arr(row, "paint")))
	block(at, Vector2(half + CAP_OVER, half + CAP_OVER), top - tall(CAP_HEIGHT), top, tone(TypedRead.arr(row, "cap")), true)


func stand_front(row: Dictionary, at: Vector2, across: bool) -> void:
	var made := front_scale(row)
	var yaw: float = {"south": 0.0, "north": PI, "east": PI * 0.5, "west": -PI * 0.5}[TypedRead.text(row, "side")]
	var foot := ground(at) - SINK
	town.fronts.append({"piece": TypedRead.text(TypedRead.dict(row, "front"), "gate"), "at": at, "yaw": yaw, "scale": made, "foot": foot})
	var entry := front_piece(row)
	var opening := Vector2(TypedRead.num(entry, "width", 7.0), TypedRead.num(entry, "height", 6.5)) * ARCH_OPENING * made
	var half := Vector2(opening.x * 0.5, LEAF_THICK * 0.5) if across else Vector2(LEAF_THICK * 0.5, opening.x * 0.5)
	block(at, half, foot, foot + tall(opening.y * ARCH_LEAF_SHARE), tone(TypedRead.arr(row, "leaf_paint")))


func stand_gate(row: Dictionary) -> void:
	var at := point_of(row["at"])
	var across := TypedRead.text(row, "side") in ["north", "south"]
	if not TypedRead.dict(row, "front").is_empty():
		stand_front(row, at, across)
		return
	var along := Vector2.RIGHT if across else Vector2.DOWN
	var thick := TypedRead.num(nearest(at), "thick", 1.6)
	var foot := ground(at)
	var shut := foot + tall(TypedRead.num(row, "height"))
	var frame := tone(TypedRead.arr(row, "frame"))
	var depth := Vector2(0.0, thick * 0.5) if across else Vector2(thick * 0.5, 0.0)
	var post := Vector2(POST * 0.5, 0.0) if across else Vector2(0.0, POST * 0.5)
	for way: float in [-1.0, 1.0]:
		block(at + along * way * (gap + POST * 0.5), post + depth, foot - SINK, shut, frame)
	var span := (Vector2(gap + POST, 0.0) if across else Vector2(0.0, gap + POST)) + depth
	block(at, span, shut, shut + tall(LINTEL), frame, true)
	if not TypedRead.text(row, "leaf").is_empty():
		var leaf_half := Vector2(gap, LEAF_THICK * 0.5) if across else Vector2(LEAF_THICK * 0.5, gap)
		block(at, leaf_half, foot - SINK, shut, tone(TypedRead.arr(row, "leaf_paint")))
	var top := foot + tall(TypedRead.num(nearest(at), "height", 9.0)) - tall(CAP_HEIGHT)
	if top > shut + tall(LINTEL):
		block(at, span, shut + tall(LINTEL), top, tone(TypedRead.arr(nearest(at), "paint")))


func nearest(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var reach := INF
	for run: Variant in TypedRead.arr(data, "runs"):
		var row := TypedRead.dict_of(run)
		var points: Array = TypedRead.arr(row, "points")
		for i: int in range(points.size() - 1):
			var near := Geometry2D.get_closest_point_to_segment(at, point_of(points[i]), point_of(points[i + 1]))
			if near.distance_to(at) < reach:
				reach = near.distance_to(at)
				best = row
	return best
