# tier: fast
extends "res://tests/test_support.gd"

const Bridge = preload("res://src/runtime/rooms/garden_bridge.gd")
const HEADROOM := 2.2
const FIT := {"metres": Vector3(0.375, 0.433, 0.433), "toward": 1.0, "foot": 8.7, "drop": 4.6}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	arch()
	flight()
	curve()
	pots()
	joins()
	print("Garden crossing smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func points_of(piece: Node3D, metres: Vector3, labels: Array[String]) -> PackedVector3Array:
	var points := PackedVector3Array()
	for label: String in labels:
		var node := piece.get_node(label) as MeshInstance3D
		for point: Vector3 in GpuReadback.faces(node.mesh):
			points.append(node.transform * point * metres)
	return points

func top_at(pieces: Array[Array], at: Vector3, low: float, high: float) -> float:
	var top := -INF
	for piece: Array in pieces:
		var surface: TriangleMesh = piece[0]
		var back: Transform3D = (piece[1] as Transform3D).affine_inverse()
		var hit := surface.intersect_segment(back * Vector3(at.x, high, at.z), back * Vector3(at.x, low, at.z))
		if not hit.is_empty():
			var point: Vector3 = hit["position"]
			top = maxf(top, ((piece[1] as Transform3D) * point).y)
	return top

func surfaces(piece: Node3D, metres: Vector3, labels: Array[String]) -> Array[Array]:
	var found: Array[Array] = []
	for label: String in labels:
		var node := piece.get_node(label) as MeshInstance3D
		found.append([GpuReadback.triangles(node.mesh), Transform3D(Basis.from_scale(metres), Vector3.ZERO) * node.transform])
	return found

func triangles_of(piece: Node3D) -> int:
	var count := 0
	for found: Node in piece.find_children("*", "MeshInstance3D", true, false):
		count += GpuReadback.faces((found as MeshInstance3D).mesh).size() / 3
	return count

func arch() -> void:
	var metres: Vector3 = FIT["metres"]
	for toward: float in [1.0, -1.0]:
		var fit := FIT.duplicate()
		fit["toward"] = toward
		var deck := BridgeModel.make(BridgeModel.GARDEN_ARCH, 1.0, 0.0, false, 0.0, [], fit)
		var stone := surfaces(deck, metres, [Bridge.Span.ROAD_NODE])
		var half := GardenCrossing.NARROW * 0.5
		var worst := 0.0
		for i: int in 25:
			var x := lerpf(-2.98, 2.98, i / 24.0)
			for across: float in [-half + 0.05, 0.0, half - 0.05]:
				worst = maxf(worst, absf(top_at(stone, Vector3(x * toward, 0.0, across), -0.1, 0.8) - GardenCrossing.lift_at(x, 6.0)))
		check(worst < 0.02, "The narrow way is clear from end to end and follows its rise: %.3f off" % worst)
		var joint := GardenCrossing.HEDGED * 0.5
		check(absf(top_at(stone, Vector3(2.99 * toward, 0.0, joint - 0.06), -0.1, 0.8)) < 0.02, "It opens to the hedged walk's width where they join")
		var profile: PackedFloat32Array = deck.get_meta(BridgeModel.PROFILE)
		check(is_zero_approx(profile[0]) and is_zero_approx(profile[-1]) and is_equal_approx(profile[BridgeModel.INTERVALS >> 1] * metres.y, GardenCrossing.RISE),
			"The walked height is the drawn one, level at both joints")
		var blocking := 0
		var lowest := INF
		for point: Vector3 in points_of(deck, metres, [Bridge.Span.ROAD_NODE]):
			var along := point.x * toward
			lowest = minf(lowest, point.y)
			if point.y < HEADROOM - 4.6 and along > -2.95 and along < 8.0:
				blocking += 1
		check(blocking == 0, "Nothing of the supports stands in the garden between the stair's head and its far edge: %d corners" % blocking)
		check(absf(lowest + 4.6) < 0.01, "The supports stand on the garden's floor: %.2f" % lowest)
		boxes_seated(deck, metres, stone, toward)
		var legs: Array[Vector2] = []
		for side: float in [-1.0, 1.0]:
			legs.append(Vector2(-3.1, (GardenCrossing.NARROW + GardenCrossing.EDGE) * 0.5 * side) * toward)
			legs.append(Vector2(8.7, (GardenCrossing.HEDGED + GardenCrossing.EDGE) * 0.5 * side) * toward)
		ribs_sprout(points_of(deck, metres, [Bridge.Span.ROAD_NODE]), legs)
		for i: int in [1, 3]:
			var top := -INF
			for point: Vector3 in points_of(deck, metres, [Bridge.Span.ROAD_NODE]):
				var off := legs[i].distance_to(Vector2(point.x, point.z))
				if off > 0.068 and off < 0.1 and absf(point.y - GardenCrossing.SPRING + 4.6) < 0.05:
					top = maxf(top, point.y - GardenCrossing.SPRING + 4.6)
			check(top > 0.0065, "The far legs reach into their ribs: %.4f" % top)
		caps_whole(deck, metres, toward)
		for i: int in GardenCrossing.post_bays(6.0):
			for side: float in [-1.0, 1.0]:
				var at := GardenCrossing.box_at(i, side, 6.0) * Vector3(toward, 1.0, toward)
				planted(deck, metres, at + Vector3.UP * GardenCrossing.BOX.y * 0.5, GardenCrossing.BOX * 0.5, "box")
		check(triangles_of(deck) <= 9000, "The arch stays within its triangles: %d" % triangles_of(deck))
		deck.free()

func planted(deck: Node3D, metres: Vector3, brim: Vector3, half: Vector3, label: String) -> void:
	var soil := -INF
	for point: Vector3 in points_of(deck, metres, ["Hedges"]):
		if absf(point.x - brim.x) < half.x and absf(point.z - brim.z) < half.z and absf(point.y - brim.y) < 0.15:
			soil = maxf(soil, point.y)
	check(soil > brim.y - 0.06 and soil < brim.y - 0.015, "The soil lies below the rim of its %s: %.3f under it" % [label, brim.y - soil])
	var inside := 0
	var over := 0
	for point: Vector3 in points_of(deck, metres, ["Leaves"]):
		if absf(point.x - brim.x) < half.x and absf(point.z - brim.z) < half.z and absf(point.y - brim.y) < 0.3:
			inside += int(point.y < brim.y)
			over += int(point.y > brim.y + 0.04)
	check(inside > 0 and over > 0, "and herbs grow out of it: %d corners in the %s, %d over it" % [inside, label, over])

func caps_whole(deck: Node3D, metres: Vector3, toward: float) -> void:
	var line := GardenCrossing.NARROW * 0.5 + GardenCrossing.EDGE * 0.5
	var out := 0.0
	var seen := 0
	for point: Vector3 in points_of(deck, metres, [Bridge.Span.ROAD_NODE]):
		for i: int in GardenCrossing.post_bays(6.0):
			var x := GardenCrossing.post_at(i, 6.0)
			var above := point.y - GardenCrossing.lift_at(x, 6.0) - GardenCrossing.COPING - GardenCrossing.RAIL
			if absf(point.x * toward - x) < 0.05 and above > 0.03:
				out = maxf(out, absf(absf(point.z) - line))
				seen += 1
	check(seen > 0 and out < 0.085, "Nothing stands out of the posts' caps: %.3f from their middle" % out)

func ribs_sprout(points: PackedVector3Array, legs: Array[Vector2]) -> void:
	var out := 0.0
	var seen := 0
	for point: Vector3 in points:
		if absf(point.y - GardenCrossing.SPRING + 4.6) > 0.03:
			continue
		var nearest := INF
		for leg: Vector2 in legs:
			nearest = minf(nearest, leg.distance_to(Vector2(point.x, point.z)))
		out = maxf(out, nearest)
		seen += 1
	check(seen > 0 and out < GardenCrossing.LEG + 0.005, "Every rib starts inside its leg: %.3f from the leg's middle" % out)

func boxes_seated(deck: Node3D, metres: Vector3, stone: Array[Array], toward: float) -> void:
	var rail := GardenCrossing.NARROW * 0.5 + GardenCrossing.EDGE * 0.5
	var nearest := INF
	var lowest := INF
	for point: Vector3 in points_of(deck, metres, ["Boxes"]):
		nearest = minf(nearest, absf(point.z))
		lowest = minf(lowest, point.y)
	var gap := nearest - rail - GardenCrossing.HANDRAIL
	check(gap <= 0.0 and gap > -0.03, "The clay boxes rest against the outside of the rails: %.3f m clear" % gap)
	var unheld := 0
	var on_post := 0
	for i: int in GardenCrossing.post_bays(6.0):
		for side: float in [-1.0, 1.0]:
			for post: int in GardenCrossing.post_bays(6.0) + 1:
				on_post += int(absf(GardenCrossing.box_at(i, side, 6.0).x - GardenCrossing.post_at(post, 6.0)) < GardenCrossing.BOX.x * 0.5 + 0.11)
			var at := GardenCrossing.box_at(i, side, 6.0) * Vector3(toward, 1.0, toward)
			var held := 0
			for end: float in [-1.0, 1.0]:
				var under := Vector3(at.x + GardenCrossing.BOX.x * 0.3 * end, 0.0, at.z)
				held += int(absf(top_at(stone, under, at.y - 0.3, at.y) - (at.y - GardenCrossing.BOX.y * 0.5)) < 0.03)
			unheld += int(held != 2)
	check(lowest > 0.6 and unheld == 0, "Every box stands on two brackets: %d do not" % unheld)
	check(on_post == 0, "No post of the rail stands in a box: %d do" % on_post)

func joins() -> void:
	var arch_metres: Vector3 = FIT["metres"]
	var arch_deck := BridgeModel.make(BridgeModel.GARDEN_ARCH, 1.0, 0.0, false, 0.0, [], FIT)
	var curve_deck := BridgeModel.make(BridgeModel.GARDEN)
	var arch_road := surfaces(arch_deck, arch_metres, [Bridge.Span.ROAD_NODE])
	var curve_road := surfaces(curve_deck, Bridge.METRES, [Bridge.Span.ROAD_NODE])
	var worst := 0.0
	for i: int in 21:
		var across := lerpf(-1.0, 1.0, i / 20.0) * (Bridge.WALK * Bridge.UNIT - 0.02)
		var from := top_at(arch_road, Vector3(2.99, 0.0, across), -0.1, 0.8)
		var onto := top_at(curve_road, Vector3(Bridge.ELBOW * Bridge.UNIT + across, 0.0, Bridge.WEST * Bridge.UNIT + 0.02), -0.1, 0.8)
		worst = maxf(worst, absf(from - onto))
	check(worst < 0.02, "The arch opens onto the whole width of the curve without a step: %.3f" % worst)
	curve_deck.free()
	var holder := Node3D.new()
	GardenCrossing.build_flight(holder, 4.6, Vector2(3.0, 3.0), 1.0, GardenCrossing.NARROW)
	var steps := surfaces(holder, Vector3.ONE, [GardenCrossing.FLIGHT])
	for across: float in [-GardenCrossing.NARROW * 0.5 + 0.06, 0.0, GardenCrossing.NARROW * 0.5 - 0.06]:
		var head := top_at(steps, Vector3(across, 0.0, 1.49), 4.4, 4.8) - 4.6
		check(absf(head - top_at(arch_road, Vector3(-2.99, 0.0, across), -0.1, 0.8)) < 0.02, "The flight's last step meets the arch at %.2f across" % across)
	arch_deck.free()
	holder.free()

func flight() -> void:
	for shown: Vector3 in [Vector3(3.0, 0.70711, 1.15), Vector3(4.0, 1.0, 1.4)]:
		var holder := Node3D.new()
		var node := GardenCrossing.build_flight(holder, 4.6, Vector2(2.4, shown.x / shown.y), shown.y, shown.z)
		var metres := Vector3(shown.y, 1.0, shown.y)
		var body := surfaces(holder, metres, [GardenCrossing.FLIGHT])
		var half := shown.z * 0.5
		var head := shown.x * 0.5
		var before := 0.0
		var steps := true
		for i: int in 41:
			var z := lerpf(-head + 0.01, head - 0.01, i / 40.0)
			var line := (z + head) / shown.x * 4.6
			for across: float in [-half + 0.05, 0.0, half - 0.05]:
				var top := top_at(body, Vector3(across, 0.0, z), line - 0.2, line + 0.5)
				steps = steps and top >= line - 0.02 and top <= line + GardenCrossing.RISER + 0.02 and top >= before - 0.001
				before = top if across > 0.0 else before
		check(steps, "Every step is there across the whole clear width at %s" % shown)
		check(absf(before - 4.6) < 0.001, "The last step is level with the deck: %.3f" % before)
		check(top_at(body, Vector3(0.0, 0.0, head - 0.3), 0.0, 3.2) == -INF, "The flight is open below its head")
		var reach := AABB(Vector3.ZERO, Vector3.ZERO)
		for point: Vector3 in points_of(holder, metres, [GardenCrossing.FLIGHT]):
			reach = reach.expand(point)
		check(reach.position.y > -0.03 and reach.end.y > 4.6 + 0.9, "It stands on the floor and its rail rises over the landing")
		check(triangles_of(holder) <= 3000, "A flight stays within its triangles: %d" % triangles_of(holder))
		check(node.name == GardenCrossing.FLIGHT, "The flight is the way's stair")
		holder.free()

func pots() -> void:
	var deck := BridgeModel.make(BridgeModel.GARDEN)
	var points := points_of(deck, Bridge.METRES, ["Pots"])
	for side: float in [-1.0, 1.0]:
		var box := AABB()
		for point: Vector3 in points:
			if point.z * side > 0.0:
				box = AABB(point, Vector3.ZERO) if box == AABB() else box.expand(point)
		var near := minf(absf(box.position.z), absf(box.end.z))
		var far := maxf(absf(box.position.z), absf(box.end.z))
		check(box.size.y > 0.25 and box.size.y < 0.35 and absf(box.position.y) < 0.005, "A low pot stands on the landing: %s" % box)
		check(near > GardenCrossing.ORDINARY * 0.5 + GardenCrossing.EDGE + 0.3, "It leaves the stair's opening and the turn before it free: %.2f from the middle" % near)
		check(far < Bridge.WALK * Bridge.UNIT + 0.87 * Bridge.UNIT - 0.15, "and stands clear of the hedge: %.2f" % far)
		var end := Bridge.LANDING * Bridge.UNIT
		check(box.end.x < end - GardenCrossing.EDGE and box.position.x > end - 0.7, "before the rail at the landing's end: %.2f to %.2f" % [box.position.x, box.end.x])
	check(points.size() > 0, "The landing has its pots")
	for side: float in [-1.0, 1.0]:
		var top := GardenCrossing.POT[-1]
		var foot := Vector3(Bridge.LANDING * Bridge.UNIT - Bridge.POT_IN, top.y, Bridge.POT_ASIDE * side)
		planted(deck, Bridge.METRES, foot, Vector3(top.x, 0.0, top.x), "pot")
	deck.free()

func foot_covered(deck: Node3D) -> void:
	var bins := {}
	var from := Bridge.WEST * Bridge.UNIT
	for point: Vector3 in points_of(deck, Bridge.METRES, ["Leaves"]):
		var off := point.x - Bridge.ELBOW * Bridge.UNIT
		var way := (point.z - from) / 0.3
		if point.y < 0.06 and way >= 0.0 and way < 3.0 and absf(off) < 2.0:
			bins[Vector3i(floori(way), int(signf(off)), int(signf(absf(off) - (Bridge.WALK + Bridge.LEAF * 0.5) * Bridge.UNIT)))] = true
	check(bins.size() == 12, "Leaves grow over the hedge's foot on both its faces: %d of 12 stretches" % bins.size())

func curve() -> void:
	var deck := BridgeModel.make(BridgeModel.GARDEN)
	var points := points_of(deck, Bridge.METRES, ["Supports"])
	var lowest := INF
	var blocking := 0
	for point: Vector3 in points:
		lowest = minf(lowest, point.y)
		var over_garden := point.x < -4.0
		if over_garden and point.y < HEADROOM - 4.6:
			blocking += 1
	check(absf(lowest + 4.6) < 0.01, "The curve's supports reach the ground: %.2f" % lowest)
	var legs: Array[Vector2] = []
	for at: float in Bridge.TRESTLES:
		for side: float in [-1.0, 1.0]:
			legs.append(Vector2(at, Bridge.bend_at(at / Bridge.UNIT) * Bridge.UNIT + Bridge.edge_line(at / Bridge.UNIT) * side))
	ribs_sprout(points, legs)
	check(blocking == 0, "None of them stands in the garden below: %d corners" % blocking)
	var edge := surfaces(deck, Bridge.METRES, ["Edging"])
	var outer := Bridge.WALK + Bridge.LEAF
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			var z := lerpf(Bridge.WEST * Bridge.UNIT + 0.2, -Bridge.RADIUS * Bridge.UNIT, i / 4.0)
			var at := Vector3((Bridge.ELBOW + outer * side) * Bridge.UNIT, 0.0, z)
			var brim := top_at(edge, at - Vector3.RIGHT * side * GardenCrossing.EDGE * 0.5, -0.5, 1.0)
			check(absf(brim - GardenCrossing.COPING) < 0.005, "The curve has the arch's coping, no higher: %.3f" % brim)
			check(top_at(edge, at - Vector3.RIGHT * side * (GardenCrossing.EDGE + 0.02), -0.5, 1.0) == -INF, "and no wider, at %.2f" % z)
	for label: String in ["Hedges", "Leaves"]:
		var worn := (deck.get_node(label) as MeshInstance3D).material_override as ShaderMaterial
		check(worn != null and Palette.is_palette(worn.shader), "The hedge and its leaves clear alike before the figure: %s" % label)
	foot_covered(deck)
	check(triangles_of(deck) <= 11400, "The curve stays within its triangles: %d" % triangles_of(deck))
	var walked := surfaces(deck, Bridge.METRES, ["Supports"])
	for i: int in 30:
		var x := lerpf(Bridge.ELBOW + Bridge.RADIUS, Bridge.LANDING, i / 29.0)
		check(top_at(walked, Vector3(x * Bridge.UNIT, 0.0, Bridge.bend_at(x) * Bridge.UNIT), -0.1, 2.0) == -INF, "No support comes through the walk at %.1f" % x)
	check(top_at(walked, Vector3(Bridge.LANDING * Bridge.UNIT - 0.02, 0.0, 0.5), -0.1, 2.0) == -INF, "The landing is open to the stair")
	check(top_at(walked, Vector3(Bridge.LANDING * Bridge.UNIT - 0.05, 0.0, 1.3), -0.1, 2.0) > 0.8, "and railed beside it")
	deck.free()
