# tier: fast
extends "res://tests/test_support.gd"


func _initialize() -> void: call_deferred("run")

func made_up(kind: String = "sea") -> PackedByteArray:
	var bodies: Array = [{"id": 1, "level": 0.0, "storey": 0, "kind": kind, "kind_by": "world", "rooms": ["a"], "opens": "west"}]
	var frames: Dictionary = {"f": {"west": 0, "north": 0, "wide": 2, "deep": 1, "offset": 0, "count": 8, "base": -1.5, "storeys": [0, 1], "bodies": bodies}}
	var head: PackedByteArray = JSON.stringify({"schema": FrameLandFile.SCHEMA, "per": 2, "level_height": 4.6, "families": ["rock", "clay"], "frames": frames}).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("FLND".to_ascii_buffer())
	var size := PackedByteArray()
	size.resize(4)
	size.encode_u32(0, head.size())
	raw.append_array(size)
	raw.append_array(head)
	var heights := PackedByteArray()
	heights.resize(16)
	for row: int in range(2):
		for column: int in range(4):
			heights.encode_s16(2 * (row * 4 + column), -150 if column < 2 else 300)
	raw.append_array(heights)
	var kinds := PackedByteArray([3, 3, 0, 0, 3, 3, 0, 0])
	var face := PackedByteArray([0, 0, 2, 0, 0, 0, 2, 0])
	var water := PackedByteArray([1, 1, 0, 0, 1, 1, 0, 0])
	raw.append_array(kinds)
	raw.append_array(face)
	raw.append_array(water)
	raw.append_array(PackedByteArray([0, 0, 1, 1, 0, 0, 1, 1]))
	return raw

func check_dry_dike() -> void:
	check_eq(RoomFloor.straight_span([0, 2]), Vector2.RIGHT, "An east-west crossing uses both approaches")
	check_eq(RoomFloor.straight_span([3, 1]), Vector2.DOWN, "A north-south crossing works in either order")
	check_eq(RoomFloor.straight_span([1, 2]), Vector2.ZERO, "A bend cannot cut a straight channel")
	check_eq(RoomFloor.straight_span([0, 1, 2]), Vector2.ZERO, "A branch preserves its third approach")
	check_eq(RoomFloor.straight_span([3]), Vector2.ZERO, "A pier has no far landing")
	var rect := Rect2(-8, -8, 16, 16)
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var holes: Array[Dictionary] = [{"rect":rect, "floor":0.6, "dry_dike":axis}]
		var cuts := FrameLand.floors_of(holes)
		check_eq(cuts.size(), 3, "The dry channel has two sloping banks and a bed")
		for cut: Dictionary in cuts:
			var band: Rect2 = cut["rect"]
			check(not band.has_point(axis * 7.0) and not band.has_point(axis * -7.0), "Both landings remain at approach height")
			check(band.has_point(axis.orthogonal() * 7.0) and band.has_point(axis.orthogonal() * -7.0), "The channel continues either side of the deck")
		check(is_equal_approx(cuts.back()["floor"], 0.6 - RoomFloor.DRY_BRIDGE_DROP), "Room and frame agree on dry channel depth")
		var frame := {"wide":3, "deep":3, "west":-1, "north":1}
		var heights := PackedFloat32Array()
		heights.resize(24 * 24)
		heights.fill(0.6)
		var kinds := PackedByteArray()
		kinds.resize(heights.size())
		kinds.fill(FrameLand.OPEN)
		var water := PackedByteArray()
		water.resize(heights.size())
		var corners := PackedFloat32Array()
		corners.resize(25 * 25)
		corners.fill(NAN)
		FrameLand.under_floors(heights, frame, 8, Vector3i.ZERO, cuts)
		FrameLand.join_banks(corners, heights, kinds, water, cuts[0]["banks"], frame, 8, Vector3i.ZERO)
		var stride := 1 if axis == Vector2.RIGHT else 25
		var middle := 12 * 25 + 12
		check(is_equal_approx(corners[middle], heights[12 * 24 + 12]), "The shared bed stays at its measured depth")
		for signum: int in [-1, 1]:
			var landing := middle + signum * stride * 4
			check(is_equal_approx(corners[landing], 0.6), "Slope meets its approach")
			for n: int in 4:
				var k := middle + signum * stride * n
				check(corners[k] < corners[k + signum * stride], "Every bank segment rises continuously")
			check(is_nan(corners[landing + signum * stride]), "Keep neighbouring terrain intact")
		water[12 * 24 + 12] = 1
		corners.fill(NAN)
		FrameLand.join_banks(corners, heights, kinds, water, cuts[0]["banks"], frame, 8, Vector3i.ZERO)
		check(is_nan(corners[middle]), "No bank cuts a water sheet")
		holes[0].erase("dry_dike")
		check_eq(FrameLand.floors_of(holes), holes, "Ordinary plots keep their floor")

func check_over_dike() -> void:
	var frame := {"wide": 1, "deep": 1, "west": 0, "north": 0}
	var rect := Rect2(-8, -8, 16, 16)
	var dike := PackedFloat32Array()
	var kinds := PackedByteArray()
	for row: int in 8:
		for column: int in 8:
			dike.append(0.6 - clampf(minf(row, 7 - row), 0, 2) * 1.8)
			kinds.append(FrameLand.OPEN)
	var beside := Rect2(-24, -8, 16, 16)
	var holes: Array[Dictionary] = [{"rect": rect, "floor": 0.6, "over_dike": true}, {"rect": beside, "floor": 0.0, "socket": true}]
	var heights := dike.duplicate()
	FrameLand.under_floors(heights, frame, 8, Vector3i.ZERO, FrameLand.floors_of(holes), kinds)
	check(kinds.count(FrameLand.OPEN) == 64, "The dike's banks stay open land under the bridge")
	for k: int in 64:
		check(is_equal_approx(heights[k], minf(dike[k], 0.6 + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND))), "The deck stands clear of its landing and no foundation fills the dike")
	var corners := PackedFloat32Array()
	corners.resize(81)
	corners.fill(NAN)
	var water := PackedByteArray()
	water.resize(64)
	FrameLand.join_soil(corners, heights, kinds, water, 8, 8, 2.0)
	for row: int in range(1, 8):
		for column: int in [1, 4, 7]:
			var corner := corners[row * 9 + column]
			check(row in [3, 4, 5] or not is_nan(corner), "Each bank under the bridge is one slope")

func hill_file(tag: int) -> PackedByteArray:
	var frames: Dictionary = {"f": {"west": 0, "north": 0, "wide": 2, "deep": 1, "offset": 0, "count": 8, "base": 0.0, "storeys": [0, 0], "bodies": []}}
	var head: PackedByteArray = JSON.stringify({"schema": FrameLandFile.SCHEMA, "per": 2, "level_height": 4.6,
		"families": ["rock", "clay", "sandstone", "ice", "bank", "chalk"], "frames": frames}).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("FLND".to_ascii_buffer())
	var size := PackedByteArray()
	size.resize(4)
	size.encode_u32(0, head.size())
	raw.append_array(size)
	raw.append_array(head)
	var heights := PackedByteArray()
	heights.resize(16)
	for k: int in range(8):
		heights.encode_s16(2 * k, 300)
	raw.append_array(heights)
	raw.append_array(PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]))
	raw.append_array(PackedByteArray([tag, tag, tag, tag, tag, tag, tag, tag]))
	raw.append_array(PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]))
	raw.append_array(PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]))
	return raw

func cut_face_colour(tag: int) -> Color:
	var land := FrameLandFile.new()
	check(land.from_raw(hill_file(tag)), "the hill file decodes (%s)" % land.reason)
	var floors: Array = [{"rect": Rect2(8.0, -8.0, 16.0, 16.0), "floor": 0.0}]
	var ground: Array = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 0, floors)["ground"]
	var found := Color.TRANSPARENT
	for i: int in (ground[0] as PackedVector3Array).size():
		if absf((ground[1] as PackedVector3Array)[i].x) > 0.9 and is_equal_approx((ground[0] as PackedVector3Array)[i].x, 8.0):
			found = (ground[2] as PackedColorArray)[i]
	return found

func check_cut_into_hill() -> void:
	for family: String in ["rock", "clay", "sandstone"]:
		var tag: int = ["rock", "clay", "sandstone", "ice", "bank", "chalk"].find(family) + 1
		var want: Color = FrameLand.FAMILY_COLOURS[family]
		var got := cut_face_colour(tag)
		check(is_equal_approx(got.r / got.b, want.r / want.b), "a face cut into a %s hill is %s (%s)" % [family, family, got])
	var none := cut_face_colour(0)
	var clay: Color = FrameLand.FAMILY_COLOURS[FrameLand.FAMILY_DEFAULT]
	check(is_equal_approx(none.r / none.b, clay.r / clay.b), "a face cut into land that states no kind takes the default (%s)" % none)

func check_over_a_find() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(hill_file(0)), "the hill file decodes (%s)" % land.reason)
	var room := Rect2(8.0, -8.0, 16.0, 16.0)
	var hill: Dictionary = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 0)["drawn"]
	check(FrameLand.stands_over(hill, room, 2.9) and not FrameLand.stands_over(hill, room, 3.1), "Land drawn at 3 stands over a room found at its foot")
	check(not FrameLand.stands_over(hill, Rect2(200.0, 200.0, 16.0, 16.0), 0.0), "and over none beyond its edge")
	var cut: Dictionary = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 0, [{"rect": room, "floor": 0.0}])["drawn"]
	check(not FrameLand.stands_over(cut, room, 0.3), "The land made for the room leaves it free")
	var voids: Array[Rect2] = [room]
	check(not FrameLand.stands_over(FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 0, [], voids)["drawn"], room, 0.3), "and so does a hole in it")

func check_step_seam() -> void:
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for shared: int in 4:
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var cols := PackedColorArray()
			FrameLand.step_face(verts, norms, cols, Vector3.ZERO, axis, 2.0, 0.4 if shared & 1 else NAN,
				1.2 if shared & 2 else NAN, axis.cross(Vector3.UP), Color.WHITE)
			check_eq(verts.size(), [12, 6, 6, 0][shared], "Each unjoined end needs one double-sided triangle")
			check_eq(norms.size(), verts.size(), "Every seam vertex has a normal")
			check_eq(cols.size(), verts.size(), "Every seam vertex has a colour")
			if shared in [1, 2]:
				var foot := axis if shared == 1 else Vector3.ZERO
				var tip := Vector3.UP * 0.4 if shared == 1 else axis + Vector3.UP * 1.2
				for start: int in [0, 3]:
					var triangle := verts.slice(start, start + 3)
					check(triangle.has(foot) and triangle.has(foot + Vector3.UP * 2.0) and triangle.has(tip), "The step closes exactly at the shared corner")

const STOOD_BACK: float = 0.3
const WALL_PLANE: float = 0.12

func beside_doorway(plot: Dictionary) -> PackedVector3Array:
	var way: Dictionary = {"axis": 1, "plane": 0.0, "from": 1.2, "to": 2.8, "low": 0.0, "high": 2.2}
	var lines := FrameLand.doorway_lines([plot.merged({"doorways": [way]})], Vector2.ZERO, 2.0)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	FrameLand.open_face(verts, norms, cols, Vector3(-2.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0), 3.0, NAN, NAN, Vector3.BACK, Color.WHITE,
		lines.get(Vector2i(1, 0), []))
	return verts

func upright_at(verts: PackedVector3Array, plane: float, from: float, to: float) -> int:
	var found: int = 0
	for k: int in range(0, verts.size(), 3):
		var flat: bool = absf(verts[k].z - plane) < 0.001 and absf(verts[k + 1].z - plane) < 0.001 and absf(verts[k + 2].z - plane) < 0.001
		var middle: float = (verts[k].x + verts[k + 1].x + verts[k + 2].x) / 3.0
		if flat and middle > from and middle < to:
			found += 1
	return found

func before_the_wall(verts: PackedVector3Array) -> int:
	var found: int = 0
	for k: int in range(0, verts.size(), 3):
		if absf(verts[k].y - verts[k + 1].y) < 0.001 and absf(verts[k].y - verts[k + 2].y) < 0.001:
			continue
		for point: Vector3 in verts.slice(k, k + 3):
			if point.x > -0.001 and point.x < 4.001 and point.y < 2.199 and point.z > -WALL_PLANE + 0.001:
				found += 1
	return found

func returns_reach(verts: PackedVector3Array) -> float:
	var reach: float = -INF
	for k: int in range(0, verts.size(), 3):
		for x: float in [-0.15, 4.15]:
			if absf(verts[k].x - x) < 0.001 and absf(verts[k + 1].x - x) < 0.001 and absf(verts[k + 2].x - x) < 0.001:
				reach = maxf(reach, maxf(verts[k].z, maxf(verts[k + 1].z, verts[k + 2].z)))
	return reach

func across_reach(x: float, line: int) -> float:
	var way: Dictionary = {"axis": 1, "plane": 0.0, "from": 1.2, "to": 2.8, "low": 0.0, "high": 2.2}
	var lines := FrameLand.doorway_lines([{"behind": true, "rect": Rect2(0.0, 0.0, 4.0, 4.0), "doorways": [way]}], Vector2.ZERO, 2.0)
	var reach: float = -INF
	for ends: Array in [[-2.0, 0.0], [0.0, -2.0]]:
		var verts := PackedVector3Array()
		FrameLand.open_face(verts, PackedVector3Array(), PackedColorArray(), Vector3(x, 0.0, ends[0]), Vector3(x, 0.0, ends[1]), 3.0, NAN, NAN,
			Vector3.RIGHT, Color.WHITE, lines.get(Vector2i(2, line), []))
		for point: Vector3 in verts:
			reach = maxf(reach, point.z)
	return reach

func check_step_beside_doorway() -> void:
	var walled := beside_doorway({"behind": true, "rect": Rect2(0.0, 0.0, 4.0, 4.0)})
	check_eq(upright_at(walled, 0.0, 0.0, 1.2) + upright_at(walled, 0.0, 2.8, 4.0), 0, "No step stands on the side of an underground room beside its doorway")
	check(upright_at(walled, 0.0, 1.2, 2.8) > 0, "Above the doorway the step stays on the side")
	check(upright_at(walled, -STOOD_BACK, 0.0, 1.2) > 0 and upright_at(walled, -STOOD_BACK, 2.8, 4.0) > 0,
		"The step beside the doorway stands behind what closes the side")
	check(upright_at(walled, 0.0, -2.0, 0.0) > 0 and upright_at(walled, 0.0, 4.0, 6.0) > 0, "The step beyond the room's side stays where it was")
	check_eq(upright_at(walled, -STOOD_BACK, 1.2, 2.8), 0, "The doorway stays open")
	var floored: int = 0
	var jambs: int = 0
	for k: int in range(0, walled.size(), 3):
		var points := walled.slice(k, k + 3)
		if absf(points[0].y) < 0.001 and absf(points[1].y) < 0.001 and absf(points[2].y) < 0.001:
			floored += 1
		for x: float in [1.2, 2.8]:
			if absf(points[0].x - x) < 0.001 and absf(points[1].x - x) < 0.001 and absf(points[2].x - x) < 0.001:
				jambs += 1
	check(floored > 0, "The floor reaches the step that stands behind the side")
	check(jambs > 0, "The doorway's jambs close the depth behind the side")
	check_eq(before_the_wall(walled), 0, "Nothing beside the doorway stands in front of the wall that closes the side")
	check(not walled.is_empty() and returns_reach(walled) <= -WALL_PLANE + 0.001, "The returns beside the step start behind the wall")
	check(absf(across_reach(2.0, 1) - (-STOOD_BACK)) < 0.001, "A face across the side ends behind the wall, at the step beside the doorway")
	check(absf(across_reach(0.0, 0) - (-STOOD_BACK)) < 0.001, "So does one on the room's corner")
	check(absf(across_reach(6.0, 3) - (0.0)) < 0.001, "A face across the side beyond the room stays where it was")
	check(upright_at(beside_doorway({}), 0.0, 0.0, 1.2) > 0, "Under the sky the step beside a doorway is the room's side")

func check_plot_datum() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up()), "Read a room and adjacent open land")
	land.body[16 + 2] = FrameLand.ROOM
	land.body.encode_s16(2 * 3, 303)
	var expected := 3.0 + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	var floors := [{"floor": 3.0, "rect": Rect2(8, -8, 8, 8)}]
	var drawn := FrameLand.drawn_heights(land, &"f", Vector3i.ZERO, 1, floors)
	check(is_equal_approx(drawn[2], expected), "A plotted floor uses the rank offset once")
	var ground: Array = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 1, floors)["ground"]
	var joined := false
	var dry := false
	var wet := false
	for i: int in ground[0].size():
		var vertex: Vector3 = ground[0][i]
		var normal: Vector3 = ground[1][i]
		var colour: Color = ground[2][i]
		if normal == Vector3.UP:
			if is_equal_approx(vertex.y, -1.5):
				wet = colour.a < 0.9
			if is_equal_approx(vertex.y, expected):
				dry = colour.a >= 0.9
		elif absf(normal.x) > 0.9 and is_equal_approx(vertex.x, 16.0) and is_equal_approx(vertex.y, expected):
			joined = true
	check(dry and wet, "Only the dry surface takes the soil texture")
	check(joined, "A centimetre step meets the actual drawn floor")

func check_dry_shore() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up("river")), "the river file decodes (%s)" % land.reason)
	var ground: Array = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 1)["ground"]
	var verts: PackedVector3Array = ground[0]
	var colours: PackedColorArray = ground[2]
	var shore: float = FrameLand.window_x(land.entry(&"f"), 2, Vector3i.ZERO, 2)
	var dry_at_shore: int = 0
	var bed_on_dry: int = 0
	for start: int in range(0, verts.size(), 3):
		var normal: Vector3 = (ground[1] as PackedVector3Array)[start]
		if absf(normal.y) < 0.5 or (verts[start].x + verts[start + 1].x + verts[start + 2].x) / 3.0 <= shore:
			continue
		for i: int in range(start, start + 3):
			if is_equal_approx(verts[i].x, shore):
				dry_at_shore += 1
				if colours[i].a < 0.9:
					bed_on_dry += 1
	check(dry_at_shore > 0, "Dry land reaches the river's shore")
	check_eq(bed_on_dry, 0, "Dry land up to the water line is soil, with no tooth of bed colour at a shore point")

func check_open_corners() -> void:
	var corners := PackedFloat32Array()
	corners.resize(9)
	var heights := PackedFloat32Array([0.0, 0.4, 0.6, 1.0])
	var kinds := PackedByteArray([0, 0, 0, 0])
	var water := PackedByteArray([0, 0, 0, 0])
	for kind: int in [FrameLand.OPEN, FrameLand.ROOM, FrameLand.ROCK, FrameLand.WATER]:
		kinds[1] = kind
		corners.fill(NAN)
		FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0)
		if kind == FrameLand.OPEN:
			check(is_equal_approx(corners[4], 0.5), "Dry slopes share the corner of all four samples")
		else:
			check(is_nan(corners[4]), "Keep occupied ground intact")
	kinds[1] = FrameLand.OPEN
	water[3] = 1
	FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0)
	check(is_nan(corners[4]), "Water beds never slope onto dry ground")
	water[3] = 0
	heights[3] = 2.0
	var gradients := FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0)
	check(gradients[4].is_equal_approx(Vector3(-1.8, 4.0, -2.2).normalized()), "Adjoining slopes share the same lighting gradient")
	check(is_equal_approx(corners[4], 0.75), "Open ground under a one-to-one grade flows across the old terrace break")
	corners.fill(NAN)
	heights[3] = 4.6
	FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0)
	check(is_nan(corners[4]), "A storey drop retains its vertical face")
	var slope := PackedByteArray([1, 1, 1, 0])
	FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0, slope)
	check(is_nan(corners[4]), "A hillside ends at a separate ledge")
	slope[3] = 1
	water[3] = 1
	FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0, slope)
	check(is_nan(corners[4]), "A steep hillside cannot drag up the river bed")
	water[3] = 0
	heights[3] = 1.0
	FrameLand.under_floors(heights, {"west":0, "north":0, "wide":1, "deep":1}, 2, Vector3i.ZERO,
		[{"rect": Rect2(0, 0, 8, 8), "floor": 1.0}], kinds)
	FrameLand.join_soil(corners, heights, kinds, water, 2, 2, 2.0)
	check(is_nan(corners[4]), "A floor over open land also reserves its ground")

func check_steep_hillside() -> void:
	var land := FrameLandFile.new()
	var raw := land_of(1, 1, 8, 0.0, func(column: int, row: int) -> float: return 3.0 * column + row,
		func(_column: int, _row: int) -> int: return FrameLand.OPEN, false)
	check(land.from_raw(raw), "Read a steep dry slope")
	check(land.slope_on(&"f", 0).is_empty(), "Land without a hillside keeps step faces")
	var entry := land.entry(&"f")
	entry["slope_offset"] = land.body.size()
	var slope := PackedByteArray()
	slope.resize(land.point_count(&"f"))
	slope.fill(1)
	land.body.append_array(slope)
	check_eq(land.slope_on(&"f", -1).count(1), 0, "A lower cut hides even steep hillside points")
	check_eq(land.slope_on(&"f", 0), slope, "The surface still has its own slope after the cut")
	entry["trees"] = [[36, "pine", 12.0, 0.5]]
	var made := FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 0)
	var roots := TypedRead.arr(TypedRead.dict(made, "trees"), "pine")
	check_eq(roots.size(), 1, "One hillside pine belongs to the drawn surface")
	if not roots.is_empty():
		var pose: Transform3D = roots[0]
		check(pose.origin.is_equal_approx(Vector3(0, 14.0 - ForestBand.SINK, 0)), "The trunk starts at the shared corner on the steep slope")
		check(is_equal_approx(pose.basis.y.length(), 12.0), "Tree height stays independent of the slope")
	var cut := FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], -1)
	check(TypedRead.dict(cut, "trees").is_empty(), "A hidden slope has no floating pines")
	var ground := TypedRead.arr(made, "ground")
	var verts: PackedVector3Array = ground[0]
	var norms: PackedVector3Array = ground[1]
	var shared := 0
	for i: int in verts.size():
		if is_zero_approx(verts[i].x) and is_zero_approx(verts[i].z):
			shared += 1
			check(is_equal_approx(verts[i].y, 14.0), "All faces on the steep slope share one corner")
			check(norms[i].is_equal_approx(Vector3(-6, 4, -2).normalized()), "Lighting follows the steep ground")
	check_eq(shared, 6, "Four adjacent quads share the point with no vertical fins")

func soil_levels(ground: Array, at: Vector2) -> int:
	var verts: PackedVector3Array = ground[0]
	var norms: PackedVector3Array = ground[1]
	var levels := {}
	for i: int in range(verts.size()):
		if absf(norms[i].y) > 0.5 and Vector2(verts[i].x, verts[i].z).distance_to(at) < 0.01:
			levels[snappedf(verts[i].y, 0.01)] = true
	return levels.size()

func check_cliff_along_slope() -> void:
	var spacing: float = Grid.SIZE / 8.0
	var open := func(_column: int, _row: int) -> int: return FrameLand.OPEN
	for turned: bool in [false, true]:
		var land := FrameLandFile.new()
		check(land.from_raw(land_of(4, 8, 8, -100.0,
				func(column: int, row: int) -> float: return (8.0 if column < 16 else 0.0) - 1.5 * row, open, turned)), "the cliff decodes (%s)" % land.reason)
		var ground: Array = drawn(land, [], turned)
		var line: float = 16.0 * spacing - Grid.SIZE * 0.5
		var toothed: int = 0
		for row: int in range(12, 53):
			toothed += int(soil_levels(ground, Vector2(line, row * spacing - Grid.SIZE * 0.5)) != 2)
		check_eq(toothed, 0, "A cliff running along a slope has one unbroken top edge and one foot")
		var face := Rect2(line - 0.5, 12.0 * spacing - Grid.SIZE * 0.5, 1.0, 40.0 * spacing)
		check_eq(hanging(ground, face), [] as Array[Vector3], "Its face meets the ground above and below")
		var ending := FrameLandFile.new()
		check(ending.from_raw(land_of(4, 4, 8, -100.0,
				func(column: int, row: int) -> float: return 0.0 if row < 16 else (1.5 if column < 16 else 3.0), open, turned)), "the end decodes (%s)" % ending.reason)
		var middle: float = 16.0 * spacing - Grid.SIZE * 0.5
		check_eq(soil_levels(drawn(ending, [], turned), Vector2(middle, middle)), 1, "Where a drop can be walked round, the ground is one surface")

func check_bank_beside_water() -> void:
	var spacing: float = Grid.SIZE / 8.0
	var open := func(_column: int, _row: int) -> int: return FrameLand.OPEN
	for turned: bool in [false, true]:
		var land := FrameLandFile.new()
		check(land.from_raw(land_of(2, 2, 8, -100.0,
				func(column: int, row: int) -> float: return -2.0 if column < 8 else 2.0 - 0.3 * row, open, turned,
				func(column: int, _row: int) -> int: return int(column < 8))), "the shore decodes (%s)" % land.reason)
		var ground: Array = drawn(land, [], turned)
		var line: float = 8.0 * spacing - Grid.SIZE * 0.5
		var toothed: int = 0
		for row: int in range(4, 13):
			toothed += int(soil_levels(ground, Vector2(line, row * spacing - Grid.SIZE * 0.5)) != 2)
		check_eq(toothed, 0, "A bank sloping along the water has one unbroken top edge over its bed (turned %s)" % turned)
		var face := Rect2(line - 0.5, spacing - Grid.SIZE * 0.5, 1.0, 14.0 * spacing)
		check_eq(hanging(ground, face), [] as Array[Vector3], "The bank's face meets the ground above and the bed below")

func check_wall_foot_beside_water() -> void:
	var spacing: float = Grid.SIZE / 8.0
	for turned: bool in [false, true]:
		var land := FrameLandFile.new()
		check(land.from_raw(land_of(2, 2, 8, -100.0,
				func(column: int, row: int) -> float: return 0.4 * column if row < 8 else -4.0,
				func(column: int, row: int) -> int: return FrameLand.OPEN if row < 8 else (FrameLand.ROOM if column < 8 else FrameLandFile.WATER),
				turned, func(column: int, row: int) -> int: return int(row >= 8 and column >= 8))), "the wet wall decodes (%s)" % land.reason)
		var ground: Array = drawn(land, [], turned)
		var line: float = 8.0 * spacing - Grid.SIZE * 0.5
		var face := Rect2(line - 3.0 * spacing, line - 0.1, 3.0 * spacing + 0.1, 0.2)
		check_eq(hanging(ground, face), [] as Array[Vector3], "A wall's foot follows the ground to the water's corner (turned %s)" % turned)

func land_of(wide: int, deep: int, per: int, base: float, height_at: Callable, kind_at: Callable, turned: bool,
		water_at: Callable = func(_column: int, _row: int) -> int: return 0) -> PackedByteArray:
	var size_of := Vector2i(deep, wide) if turned else Vector2i(wide, deep)
	var across: int = size_of.x * per
	var down: int = size_of.y * per
	var frames: Dictionary = {"f": {"west": 0, "north": 0, "wide": size_of.x, "deep": size_of.y, "offset": 0, "count": across * down,
			"base": base, "storeys": [0, 0], "bodies": []}}
	var head: PackedByteArray = JSON.stringify({"schema": FrameLandFile.SCHEMA, "per": per, "level_height": 4.6, "families": ["rock"],
			"frames": frames}).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("FLND".to_ascii_buffer())
	var size := PackedByteArray()
	size.resize(4)
	size.encode_u32(0, head.size())
	raw.append_array(size)
	raw.append_array(head)
	var heights := PackedByteArray()
	heights.resize(2 * across * down)
	var kinds := PackedByteArray()
	var waters := PackedByteArray()
	for row: int in range(down):
		for column: int in range(across):
			var at := Vector2i(row, column) if turned else Vector2i(column, row)
			heights.encode_s16(2 * (row * across + column), roundi(float(height_at.call(at.x, at.y)) * 100.0))
			kinds.append(int(kind_at.call(at.x, at.y)))
			waters.append(int(water_at.call(at.x, at.y)))
	raw.append_array(heights)
	raw.append_array(kinds)
	var none := PackedByteArray()
	none.resize(across * down)
	raw.append_array(none)
	raw.append_array(waters)
	raw.append_array(none)
	return raw

func strip_file(turned: bool = false) -> PackedByteArray:
	return land_of(2, 1, 3, -4.0,
			func(column: int, row: int) -> float: return -0.5 - row if column in [2, 3] else 0.0,
			func(column: int, _row: int) -> int: return FrameLand.OPEN if column in [2, 3] else (FrameLand.ROOM if column < 2 else FrameLand.ROCK),
			turned)

func swapped(point: Vector3, turned: bool) -> Vector3:
	return Vector3(point.z, point.y, point.x) if turned else point

func drawn(land: FrameLandFile, floors: Array, turned: bool) -> Array:
	var ground: Array = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], 0, floors)["ground"]
	var verts: PackedVector3Array = ground[0]
	var norms: PackedVector3Array = ground[1]
	for i: int in range(verts.size()):
		verts[i] = swapped(verts[i], turned)
		norms[i] = swapped(norms[i], turned)
	return [verts, norms]

func on_triangle(point: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var share: Vector3 = Geometry3D.get_triangle_barycentric_coords(point, a, b, c)
	return share[share.min_axis_index()] > -0.001 and point.distance_to(a * share.x + b * share.y + c * share.z) < 0.01

func hanging(ground: Array, within: Rect2) -> Array[Vector3]:
	var verts: PackedVector3Array = ground[0]
	var norms: PackedVector3Array = ground[1]
	var soil: PackedInt32Array = []
	for start: int in range(0, verts.size(), 3):
		if absf(norms[start].y) > 0.5:
			soil.append(start)
	var out: Array[Vector3] = []
	for i: int in range(verts.size()):
		var at: Vector3 = verts[i]
		if absf(norms[i].y) <= 0.5 and within.has_point(Vector2(at.x, at.z)) and not Array(soil).any(
				func(start: int) -> bool: return on_triangle(at, verts[start], verts[start + 1], verts[start + 2])):
			out.append(at.snappedf(0.01))
	return out

func check_ground_under_walls() -> void:
	for turned: bool in [false, true]:
		var land := FrameLandFile.new()
		check(land.from_raw(strip_file(turned)), "the strip file decodes (%s)" % land.reason)
		var ground: Array = drawn(land, [], turned)
		var verts: PackedVector3Array = ground[0]
		var norms: PackedVector3Array = ground[1]
		var room_side: float = 2.0 * Grid.SIZE / 3.0 - Grid.SIZE * 0.5
		var rock_side: float = room_side + 2.0 * Grid.SIZE / 3.0
		var plate: float = SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
		for line: int in [1, 2]:
			var z: float = line * Grid.SIZE / 3.0 - Grid.SIZE * 0.5
			var across: float = -float(line)
			var seen: Dictionary = {}
			var teeth: int = 0
			var foot: float = INF
			for start: int in range(0, verts.size(), 3):
				var middle: float = (verts[start].x + verts[start + 1].x + verts[start + 2].x) / 3.0
				var flat: bool = absf(norms[start].y) > 0.5
				for i: int in range(start, start + 3):
					if not is_equal_approx(verts[i].z, z):
						continue
					if flat and middle > room_side and middle < rock_side:
						seen[snappedf(verts[i].y, 0.01)] = true
					elif not flat and absf(norms[start].z) > 0.5 and middle > room_side and middle < rock_side:
						teeth += 1
					elif not flat and is_equal_approx(verts[i].x, room_side):
						foot = minf(foot, verts[i].y)
			check_eq(seen.keys(), [across], "The ground beside a wall lies as the open ground beside it, to the wall (turned %s)" % turned)
			check_eq(teeth, 0, "No wedge stands or falls along a wall (turned %s)" % turned)
			check(is_equal_approx(foot, across), "The step down from a room's floor reaches the ground (%s, floor %s)" % [foot, plate])

func check_wall_foot_at_joined_soil() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(strip_file()), "the strip file decodes (%s)" % land.reason)
	var line: float = Grid.SIZE / 3.0 - Grid.SIZE * 0.5
	var room_side: float = line + Grid.SIZE / 3.0
	var away := Rect2(1000.0, 1000.0, 1.0, 1.0)
	var banked: Array = drawn(land, [{"rect": away, "floor": 0.0,
			"banks": Rect2(room_side, -Grid.SIZE * 0.5, Grid.SIZE / 3.0, Grid.SIZE / 3.0)}], false)
	check_eq(hanging(banked, Rect2(room_side - 0.1, -Grid.SIZE * 0.5 + 0.1, 0.2, Grid.SIZE - 0.2)), [],
			"The face at a wall's foot takes a corner the ground already joins")
	var door := {"axis": 0, "plane": room_side, "from": line + 1.0, "to": line + Grid.SIZE / 3.0 + 1.0, "low": -10.0, "high": 10.0}
	var shut: int = 0
	var ground: Array = drawn(land, [{"rect": away, "floor": 0.0, "doorways": [door]}], false)
	var verts: PackedVector3Array = ground[0]
	for start: int in range(0, verts.size(), 3):
		var middle: Vector3 = (verts[start] + verts[start + 1] + verts[start + 2]) / 3.0
		if absf((ground[1] as PackedVector3Array)[start].x) > 0.5 and is_equal_approx(middle.x, room_side) \
				and middle.z > float(door["from"]) and middle.z < float(door["to"]):
			shut += 1
	check_eq(shut, 0, "No earth face stands in a doorway with one end of its edge outside")

func socket_file(low: float, turned: bool = false) -> PackedByteArray:
	return land_of(2, 3, 8, -8.0,
			func(column: int, row: int) -> float: return low - 0.25 * (row - 8) if column < 8 else 0.0,
			func(column: int, _row: int) -> int: return FrameLand.OPEN if column < 8 else FrameLand.ROOM,
			turned)

func check_ground_beside_socket() -> void:
	for turned: bool in [false, true]:
		for low: float in [-4.0, 0.0]:
			var land := FrameLandFile.new()
			check(land.from_raw(socket_file(low, turned)), "the socket file decodes (%s)" % land.reason)
			var step: float = Grid.SIZE / 8.0
			var side: float = 8.0 * step - Grid.SIZE * 0.5
			var rect := Rect2(side, -Grid.SIZE * 0.5, 16.0, 3.0 * Grid.SIZE)
			if turned:
				rect = Rect2(rect.position.y, rect.position.x, rect.size.y, rect.size.x)
			var holes: Array[Dictionary] = [{"rect": rect, "floor": 0.0, "socket": true}]
			var ground: Array = drawn(land, FrameLand.floors_of(holes), turned)
			var verts: PackedVector3Array = ground[0]
			var norms: PackedVector3Array = ground[1]
			var inside := Rect2(side - 3.0 * step, -Grid.SIZE * 0.5 + step, 4.0 * step, 3.0 * Grid.SIZE - 2.0 * step)
			var wedges: int = 0
			var faces: int = 0
			for start: int in range(0, verts.size(), 3):
				var middle: Vector3 = (verts[start] + verts[start + 1] + verts[start + 2]) / 3.0
				if not inside.has_point(Vector2(middle.x, middle.z)) or absf(norms[start].y) > 0.5:
					continue
				if absf(norms[start].z) > 0.5 and middle.x > side - 2.0 * step and middle.x < side:
					wedges += 1
				elif absf(norms[start].x) > 0.5 and is_equal_approx(middle.x, side - step):
					faces += 1
			var said: String = "land %s, turned %s" % [low, turned]
			check_eq(wedges, 0, "No wedge stands or falls beside a socket's graded ground (%s)" % said)
			check_eq(hanging(ground, inside), [], "Every upright face beside a socket ends on the ground (%s)" % said)
			check(faces > 0, "A step too high to join stands as a face (%s)" % said)

func check_socket() -> void:
	var plots := PackedByteArray([FrameLand.OPEN, FrameLand.ROOM, FrameLand.ROOM, FrameLand.OPEN])
	var heights := PackedFloat32Array([-2.0, 6.0, -0.5, 3.0])
	var holes: Array[Dictionary] = [{"rect":Rect2(-8,-8,8,16), "floor":2.3, "socket":true}]
	FrameLand.under_floors(heights, {"west":0, "north":0, "wide":1, "deep":1}, 2, Vector3i.ZERO, FrameLand.floors_of(holes), plots)
	var grade := 2.3 + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	check(is_equal_approx(heights[0], grade) and is_equal_approx(heights[2], grade), "A socket raises low terrain to its floor")
	check(heights[1] == 6.0 and heights[3] == 3.0, "The neighbouring terrain keeps its own height")

	var levels := PackedByteArray([255, 0, 0, 0])
	var layered := PackedFloat32Array([-4.6, 0, -4.6, 0])
	holes[0]["storey"] = -1
	FrameLand.under_floors(layered, {"west":0, "north":0, "wide":1, "deep":1}, 2, Vector3i.ZERO,
			FrameLand.floors_of(holes), plots, PackedByteArray(), PackedByteArray(), levels)
	check(is_equal_approx(layered[0], grade) and is_equal_approx(layered[2], -4.6), "A socket follows its signed storey without filling the other level")
	holes[0]["storey"] = 0
	var field := PackedFloat32Array()
	field.resize(64)
	field.fill(-1.0)
	var mask := PackedByteArray()
	mask.resize(64)
	var water := mask.duplicate()
	water[4] = 1
	mask[12] = FrameLand.ROCK
	mask[20] = FrameLand.ROOM
	field[2] = 9.0
	FrameLand.under_floors(field, {"west":0, "north":0, "wide":1, "deep":1}, 8, Vector3i.ZERO, FrameLand.floors_of(holes), mask, water)
	check(is_equal_approx(field[2], grade), "High ground is cut below the floor")
	check(field[4] == -1.0 and field[12] == -1.0 and field[20] == -1.0, "The apron skips water, rock and neighbouring plots")
	check(is_equal_approx(field[28], grade) and mask[28] == FrameLand.OPEN, "The ground beside the foundation keeps its surface")
	check(field[29] > -1.0 and field[29] < grade and field[30] == -1.0, "Dry soil eases back to its original grade")

func check_dry_profile() -> void:
	var land := FrameLandFile.new()
	var entry := {"west":0, "north":0, "wide":1, "deep":1, "offset":0, "count":64, "cover_offset":384}
	land.header = {"frames":{"s":entry}, "per":8}
	land.body.resize(7 * 64)
	land.loaded = true
	for k: int in 64:
		var col := k % 8
		land.body.encode_s16(k * 2, (col + k / 8) * 115 if col < 5 else 1600)
		land.body[384 + k] = CoverCodecs.LAYER_GRASS_SHORT if col < 5 else CoverCodecs.LAYER_ROCK
	var layers := land.cover_plane(&"s")
	check(layers[4] == CoverCodecs.LAYER_GRASS_SHORT and layers[5] == CoverCodecs.LAYER_ROCK, "The land reads the room's ground layer")
	var surface: Array = FrameLand.make(land, &"s", Vector3i.ZERO, [Color.WHITE], 4)["ground"]
	var slope := false
	var wall := false
	for k: int in (surface[0] as PackedVector3Array).size():
		var vertex: Vector3 = surface[0][k]
		var normal: Vector3 = surface[1][k]
		if is_equal_approx(vertex.x, -2.0) and is_equal_approx(vertex.z, 0.0):
			check(is_equal_approx(vertex.y, 6.9) and normal.y > 0.0 and normal.y < 1.0, "The diagonal grade has one shared corner without a riser")
			slope = true
		if is_equal_approx(vertex.x, 2.0) and is_zero_approx(normal.y) and is_equal_approx(vertex.y, 16.0):
			wall = true
	check(slope and wall, "Both a continuous grade and a retained steep edge reach the mesh")

func highest_drawn(land: FrameLandFile, shown: int) -> float:
	var highest: float = -INF
	var ground: Array = FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], shown)["ground"]
	var points: PackedVector3Array = ground[0]
	for point: Vector3 in points:
		highest = maxf(highest, point.y)
	return highest

class HeldLand:
	extends FrameLandFile
	var entered := Semaphore.new()
	var resume := Semaphore.new()

	func kinds_on(frame: StringName, shown: int) -> PackedByteArray:
		if not Threads.main():
			entered.post()
			var deadline: int = Time.get_ticks_msec() + 3000
			while not resume.try_wait() and Time.get_ticks_msec() < deadline:
				OS.delay_msec(1)
		return super.kinds_on(frame, shown)

func concurrent_caps_and_shells() -> void:
	var land := HeldLand.new()
	check(land.from_raw(made_up()), "the shared frame loads")
	land.header["shells"] = {"f": {"west": 0, "north": 0, "wide": 2, "deep": 1, "count": 8, "storeys": {"0": 48}}}
	land.body.append(0x33)
	var worker: Thread = Workers.thread(land.cap_of.bind(&"f", 0))
	var deadline: int = Time.get_ticks_msec() + 3000
	while not land.entered.try_wait() and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
	check(worker.is_alive(), "the worker is still building the missing cap")
	var first := land.cap_of(&"f", 0)
	var plane := land.shell_plane(&"f", 0)
	land.resume.post()
	var other: Variant = worker.wait_to_finish()
	check(is_same(first, other) and is_same(first, land.cap_of(&"f", 0)), "a late cap computation keeps the first result")
	check(is_same(plane, land.shell_plane(&"f", 0)), "computing a cap reuses the same shell plane")
	var answers: Array[Dictionary] = []
	answers.resize(FrameLandFile.CAPS_MOST * 2)
	var group: int = Workers.start_fan_out(func(i: int) -> void: answers[i] = land.shell_plane(&"f", i), answers.size(), "shell planes")
	for i: int in answers.size():
		land.cap_of(&"f", i)
	FanOut.wait(group)
	for i: int in answers.size():
		check_eq(answers[i], plane if i == 0 else {}, "each storey keeps its own shell under eviction")

func check_hill_over_cave() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up()), "The hill fixture loads")
	for k: int in [2, 3, 6, 7]:
		land.body.encode_s16(2 * k, 4000)
		land.body.encode_s8(40 + k, 0)
	land.header["shells"] = {"f": {"west": 0, "north": 0, "wide": 2, "deep": 1, "count": 8, "storeys": {"0": 48, "1": 49}}}
	land.body.append(0)
	land.body.append(0x33)
	check(is_equal_approx(highest_drawn(land, 0), 40.0), "The hill stands whole over the cave while the ground storey is shown")
	check(highest_drawn(land, 1) <= FrameLandFile.cut_level(land.header, 1), "No land stands over the cave while its own storey is shown")
	for shown: int in [0, 1]:
		var kinds := land.kinds_on(&"f", shown)
		var rock: PackedByteArray = land.cap_of(&"f", shown)["rock"]
		check(kinds[2] == (FrameLand.ROCK if shown else FrameLand.OPEN) and rock[2] == shown, "The land and the surround agree on the hill")
	var bare := FrameLandFile.new()
	bare.header = land.header.duplicate(true)
	bare.body = land.body.duplicate()
	bare.body[49] = 0
	bare.loaded = true
	check(is_equal_approx(highest_drawn(bare, 1), 40.0), "A hill that holds no cave stays while the storey over the ground is shown")

func run() -> void:
	concurrent_caps_and_shells()
	var stacked := FrameLandFile.new()
	check(stacked.from_raw(made_up()), "Stacked room fixture loads")
	stacked.body[18] = FrameLand.ROCK
	stacked.body[19] = FrameLandFile.SHELL
	for shown: int in [0, 1, 0]:
		var surface := stacked.kinds_on(&"f", shown)
		var surround: PackedByteArray = stacked.cap_of(&"f", shown)["rock"]
		check(surface[2] == (FrameLand.ROCK if shown else FrameLand.OPEN) and surround[2] == shown, "Ground and rock agree across storey changes")
		check(surface[3] == FrameLandFile.SHELL and surround[3] == 1, "The cave shell retains its own storey mask")
	check_hill_over_cave()
	check_dry_profile()
	check_socket()
	check_open_corners()
	check_steep_hillside()
	check_cliff_along_slope()
	check_bank_beside_water()
	check_wall_foot_beside_water()
	check_ground_under_walls()
	check_wall_foot_at_joined_soil()
	check_ground_beside_socket()
	check_plot_datum()
	check_dry_shore()
	check_step_seam()
	check_step_beside_doorway()
	check_dry_dike()
	check_over_dike()
	check_cut_into_hill()
	check_over_a_find()
	var land := FrameLandFile.new()
	check(land.from_raw(made_up()), "the made-up file decodes (%s)" % land.reason)
	check(land.has_frame(&"f") and not land.has_frame(&"g"), "a frame has a land by the file")
	check_eq(land.point_count(&"f"), 8, "8 points")
	check(is_equal_approx(land.height_at_index(&"f", 0), -1.5) and is_equal_approx(land.height_at_index(&"f", 3), 3.0), "heights are hundredths")
	check(is_equal_approx(land.height_at_index(&"f", 3), 3.0) and land.plane_at_index(&"f", 2, 2) == 2, "the face plane is read")
	check(land.storey_at_index(&"f", 0) == 0 and land.storey_at_index(&"f", 3) == 1, "the storey plane is read")
	var made: Dictionary = FrameLand.make(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], 1)
	var ground: Array = made["ground"]
	check((ground[0] as PackedVector3Array).size() > 0, "the land's mesh is built")
	var tall: bool = false
	for point: Vector3 in ground[0]:
		tall = tall or is_equal_approx(point.y, 3.0)
	check(tall, "land stands at its height")
	var step: bool = false
	for k: int in range(0, (ground[0] as PackedVector3Array).size(), 6):
		var a: Vector3 = ground[0][k]
		var c: Vector3 = ground[0][k + 2]
		step = step or (is_equal_approx(a.x, c.x) and absf(a.y - c.y) > 4.0)
	check(step, "a face stands at the 4.5 drop")
	check_eq((made["water"] as Dictionary).keys(), [1], "one water sheet, the body's")
	for point: Vector3 in (made["water"][1] as Array)[0]:
		check(is_equal_approx(point.y, 0.0), "the sheet is at the body's level")
		break
	var root_node: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), 1)
	check(root_node != null and root_node.get_node_or_null("Land") != null and root_node.get_node_or_null("Water1") != null, "the node has land and the body's sheet")
	check(str(land.body_at(&"f", Vector2(0.0, 0.0)).get("kind", "")) == "sea", "a room's middle in the body is the sea's")
	check(land.body_at(&"f", Vector2(1.5, 0.0)).is_empty(), "a room on the land is in no body")
	check(land.sheet_of(&"f", "a", Rect2(-0.5, -0.5, 1.0, 1.0)) and not land.sheet_of(&"f", "a", Rect2(1.0, -0.5, 1.0, 1.0)),
		"the land's sheet draws the water of a room in its own body (its own plate is hidden: one surface), not a dry room's")
	check(not land.sheet_of(&"f", "b", Rect2(-0.5, -0.5, 1.0, 1.0)), "a room in another room's body keeps its own floor and water")
	check(land.water_under(&"f", Rect2(-0.5, -0.5, 1.0, 1.0)) and not land.water_under(&"f", Rect2(1.0, -0.5, 1.0, 1.0)),
		"the land's sheet is the water under a deck in a body, so the deck lays none of its own; a deck on the land is over no body")
	if root_node != null:
		root_node.free()
	check_banked(land)
	check_beach(land)
	check_body_surface()
	check_cut(land)
	check_floors(land)
	check_rock_cap(land)
	check_edge()
	check_far_runs()
	check_far_bumps()
	check_far_river()
	check_rock_kinds()
	end_test()

func made_up_wide(rock_east: bool = false, sea_east_band: bool = false, kind: String = "sea", dip: bool = false) -> PackedByteArray:
	var wide: int = 24
	var deep: int = 20
	var count: int = wide * deep
	var bodies: Array = [{"id": 1, "level": 0.0, "storey": 0, "kind": kind, "kind_by": "hand", "rooms": [], "opens": "west"}]
	var frames: Dictionary = {"w": {"west": 0, "north": 0, "wide": 12, "deep": 10, "offset": 0, "count": count, "base": 3.0, "storeys": [0, 0], "bodies": bodies}}
	var head: PackedByteArray = JSON.stringify({"schema": FrameLandFile.SCHEMA, "per": 2, "level_height": 4.6, "families": ["rock", "clay"], "frames": frames}).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("FLND".to_ascii_buffer())
	var size := PackedByteArray()
	size.resize(4)
	size.encode_u32(0, head.size())
	raw.append_array(size)
	raw.append_array(head)
	var heights := PackedByteArray()
	heights.resize(2 * count)
	var kinds := PackedByteArray()
	kinds.resize(count)
	var water := PackedByteArray()
	water.resize(count)
	for j: int in range(deep):
		for i: int in range(wide):
			var k: int = j * wide + i
			var h: float = 3.0 + 0.5 * float(i % 3)
			kinds[k] = FrameLandFile.OPEN
			if i < 2:
				h = -1.5
				kinds[k] = FrameLandFile.WATER
				water[k] = 1
			elif i >= 10 and i < 14 and j >= 8 and j < 12:
				h = 3.0
				kinds[k] = FrameLandFile.ROOM
			elif rock_east and i >= 20:
				kinds[k] = FrameLandFile.ROCK
			elif sea_east_band and i >= 18 and j >= 4 and j < 8:
				h = -1.5
				kinds[k] = FrameLandFile.WATER
				water[k] = 1
			if dip and i >= 6 and i < 9 and j < 4:
				h = 0.0
			heights.encode_s16(2 * k, int(round(h * 100.0)))
	raw.append_array(heights)
	raw.append_array(kinds)
	var faces := PackedByteArray()
	faces.resize(count)
	raw.append_array(faces)
	raw.append_array(water)
	var storeys := PackedByteArray()
	storeys.resize(count)
	raw.append_array(storeys)
	return raw

func check_edge() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up_wide()), "the wide made-up file decodes (%s)" % land.reason)
	var made: Dictionary = FrameLand.make(land, &"w", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], 0)
	var verts: PackedVector3Array = (made["ground"] as Array)[0]
	var colours: PackedColorArray = (made["ground"] as Array)[2]
	check(not colours.has(Color.BLACK), "Dry slopes use ground colour at every corner")
	var e: Dictionary = land.entry(&"w")
	var west: float = FrameLand.window_x(e, 2, Vector3i.ZERO, 0)
	var east: float = FrameLand.window_x(e, 2, Vector3i.ZERO, 24)
	var north: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 0)
	var south: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 20)
	var highest: float = -INF
	var room_floor: bool = false
	var farthest: float = 0.0
	for v: Vector3 in verts:
		highest = maxf(highest, v.y)
		farthest = maxf(farthest, maxf(maxf(west - v.x, v.x - east), maxf(north - v.z, v.z - south)))
		var inside: bool = v.x > west + 0.01 and v.x < east - 0.01 and v.z > north + 0.01 and v.z < south - 0.01
		if inside and absf(v.y - (3.0 + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND))) < 0.001 and v.x >= west + 10.0 * Grid.SIZE / 2.0 - 0.01 \
				and v.x <= west + 14.0 * Grid.SIZE / 2.0 + 0.01:
			room_floor = true
	var loose: int = 0
	for side: int in range(4):
		for t: int in range(24 if side < 2 else 20):
			var along: float = (float(t) + 0.5) * Grid.SIZE / 2.0
			var at: Vector2 = [Vector2(west + along, north), Vector2(west + along, south), Vector2(west, north + along), Vector2(east, north + along)][side]
			var out: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][side]
			loose += 1 if absf(height_under(verts, at + out * 0.001) - height_under(verts, at - out * 0.001)) > 0.02 else 0
	check_eq(loose, 0, "past the border the land starts at its own edge's height: no step or gap there")
	var mid := Vector2(west + east, north + south) * 0.5
	var far_out: float = FrameLand.FAR * 0.5
	var north_y: float = height_under(verts, Vector2(mid.x + 0.1, north - far_out))
	var east_y: float = height_under(verts, Vector2(east + far_out, mid.y + 0.1))
	var west_y: float = height_under(verts, Vector2(west - far_out, mid.y + 0.1))
	check(absf(north_y - 3.5) < 0.05 and absf(east_y - 4.0) < 0.05,
		"each dry side runs on at its own border's level (north %.2f, east %.2f)" % [north_y, east_y])
	check(absf(west_y - -1.5) < 0.05, "past the sea's side lies its bed, never a dry sheet over it (%.2f)" % west_y)
	check(highest <= 4.0 + 0.001, "the taper never raises a point (highest %.3f)" % highest)
	check(room_floor, "the room's floor stands as it was, the taper never reaches it")
	check(farthest <= FrameLand.FAR + 0.01 and farthest >= FrameLand.FAR - 0.01, "the far plane reaches FAR, no further (%.1f)" % farthest)
	var sea: PackedVector3Array = ((made["water"] as Dictionary).get(1, [PackedVector3Array()]) as Array)[0]
	var sea_far: bool = false
	for v: Vector3 in sea:
		sea_far = sea_far or v.x < west - FrameLand.FAR + 1.0
		check(absf(v.y) < 0.001, "the sea's sheet stays at its level")
		if absf(v.y) >= 0.001:
			break
	check(sea_far, "the sea on the west border goes on over the far plane to the horizon")
	var hole := Rect2(west - 8.0, north + 16.0, 16.0, 16.0)
	var open := FrameLand.make(land, &"w", Vector3i.ZERO, [Color.WHITE], 0, [], [hole])
	for points: PackedVector3Array in [open["ground"][0], open["water"][1][0]]:
		var overlaps := 0
		for i: int in range(0, points.size(), 3):
			var bounds := Rect2(Vector2(points[i].x, points[i].z), Vector2.ZERO)
			for k: int in [i + 1, i + 2]:
				bounds = bounds.expand(Vector2(points[k].x, points[k].z))
			if bounds.intersection(hole).has_area():
				overlaps += 1
		check(points.size() > 0 and overlaps == 0, "Land and sea leave the opening clear across the frame boundary")

func height_under(verts: PackedVector3Array, at: Vector2) -> float:
	var out: float = -INF
	for k: int in range(0, verts.size(), 3):
		var a := Vector2(verts[k].x, verts[k].z)
		var b := Vector2(verts[k + 1].x, verts[k + 1].z)
		var c := Vector2(verts[k + 2].x, verts[k + 2].z)
		var area: float = (b - a).cross(c - a)
		if is_zero_approx(area):
			continue
		var u: float = (c - b).cross(at - b) / area
		var v: float = (a - c).cross(at - c) / area
		var w: float = 1.0 - u - v
		if u >= -0.0001 and v >= -0.0001 and w >= -0.0001:
			out = maxf(out, u * verts[k].y + v * verts[k + 1].y + w * verts[k + 2].y)
	return out

func check_far_runs() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up_wide(false, true)), "the made-up file with an east sea band decodes (%s)" % land.reason)
	var made: Dictionary = FrameLand.make(land, &"w", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], 0)
	var e: Dictionary = land.entry(&"w")
	var west: float = FrameLand.window_x(e, 2, Vector3i.ZERO, 0)
	var east: float = FrameLand.window_x(e, 2, Vector3i.ZERO, 24)
	var north: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 0)
	var south: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 20)
	var band_start: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 4)
	var band_end: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 8)
	var sea: PackedVector3Array = ((made["water"] as Dictionary).get(1, [PackedVector3Array()]) as Array)[0]
	var east_sea: bool = false
	var outside_band: int = 0
	var nw_corner_sea: bool = false
	var sw_corner_sea: bool = false
	for v: Vector3 in sea:
		if v.x > east + 1.0:
			if v.z >= band_start - 0.01 and v.z <= band_end + 0.01:
				east_sea = east_sea or v.x > east + FrameLand.FAR - 1.0
			else:
				outside_band += 1
		if v.x < west - FrameLand.FAR + 1.0 and v.z < north - FrameLand.FAR + 1.0:
			nw_corner_sea = true
		if v.x < west - FrameLand.FAR + 1.0 and v.z > south + FrameLand.FAR - 1.0:
			sw_corner_sea = true
	check(east_sea, "the sea on four rows of the east border goes on to the horizon along them")
	check_eq(outside_band, 0, "past the east border, neither the land stretches nor the land corners carry sea")
	check(nw_corner_sea and sw_corner_sea, "corners whose border point is sea still carry sea to the horizon")

func check_far_bumps() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up_wide(false, true, "sea", true)), "the made-up file with a dip on the north border decodes (%s)" % land.reason)
	var verts: PackedVector3Array = (FrameLand.make(land, &"w", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], 0)["ground"] as Array)[0]
	var e: Dictionary = land.entry(&"w")
	var west: float = FrameLand.window_x(e, 2, Vector3i.ZERO, 0)
	var east: float = FrameLand.window_x(e, 2, Vector3i.ZERO, 24)
	var north: float = FrameLand.window_z(e, 2, Vector3i.ZERO, 0)
	var point: float = Grid.SIZE / 2.0
	var run: float = float(FrameLand.edge_band(2, 24, 20)) * point
	var dip_x: float = west + 7.5 * point
	var at_edge: float = height_under(verts, Vector2(dip_x, north - 0.001))
	check(absf(at_edge) < 0.05, "a dip on the border starts the far land at its own height (%.2f)" % at_edge)
	for out: float in [run + 0.5, FrameLand.FAR * 0.5, FrameLand.FAR - 1.0]:
		var found: Array[float] = []
		for t: int in range(6, 23):
			var y: float = height_under(verts, Vector2(west + (float(t) + 0.5) * point, north - out))
			if absf(y - 3.5) > 0.05:
				found.append(y)
		check(found.is_empty(), "no bump of the border is carried %.0f out, past its run-out of %.0f: %s" % [out, run, found])
	var bank: float = height_under(verts, Vector2(east + FrameLand.FAR * 0.5, north + 8.5 * point))
	var dry: float = height_under(verts, Vector2(east + FrameLand.FAR * 0.5, north + 10.5 * point))
	check(bank > -1.4 and bank < dry - 0.1, "beside water carried on, the far land comes down to it by a bank (%.2f, the land %.2f)" % [bank, dry])
	var rise: Array[float] = []
	for t: int in range(7, 16):
		rise.append(height_under(verts, Vector2(east + FrameLand.FAR * 0.5, north + (float(t) + 0.5) * point)))
	var steepest: float = 0.0
	for t: int in range(1, rise.size()):
		steepest = maxf(steepest, rise[t] - rise[t - 1])
	var allowed: float = (rise[-1] + 1.5) / float(FrameLand.edge_band(2, 24, 20))
	check(steepest <= allowed + 0.05, "the far bank beside water rises over the edge band, not in one point: %s" % [rise])

func check_far_river() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up_wide(false, false, "river")), "the made-up file with a river decodes (%s)" % land.reason)
	var made: Dictionary = FrameLand.make(land, &"w", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], 0)
	var west: float = FrameLand.window_x(land.entry(&"w"), 2, Vector3i.ZERO, 0)
	var sheet: PackedVector3Array = ((made["water"] as Dictionary).get(1, [PackedVector3Array()]) as Array)[0]
	var goes: bool = false
	for v: Vector3 in sheet:
		goes = goes or v.x < west - FrameLand.FAR + 1.0
	check(goes, "a river on the border goes on over the far plane: no dry sheet over it")

## FIX.519: the sheet of a body, whatever its kind, is water people see: the rooms standing in it have no floor and no water of their own
## (FrameLandFile.sheet_room()), so a sheet that is see-through and clears round the character (water_surface.gdshader without `body`,
## the sheet over a room at the water's bottom) left a pool's room a pit with its bed showing.
func check_body_surface() -> void:
	for kind: String in ["sea", "lake", "river"]:
		var land := FrameLandFile.new()
		land.from_raw(made_up(kind))
		var node: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), 0)
		var sheet := node.get_node_or_null("Water1") as MeshInstance3D
		check(sheet != null, "a %s has its sheet" % kind)
		if sheet != null:
			var material := sheet.material_override as ShaderMaterial
			var body: Variant = material.get_shader_parameter("body") if material != null else null
			var veil: bool = material != null and WaterShaders.is_surface_shader(material.shader) and (body == null or float(body) < 0.5)
			check(material != null and not veil, "a %s's sheet is the water's surface, not the see-through sheet over a room under water" % kind)
		node.free()

## The land cut at the storey shown (FrameLand.make()), as the window draws no room of a storey over the body's: with storey s shown no
## vertex of the land (tops, faces, skirt) stands over the higher of s's cut level and the highest point of a storey at or under s; with
## the top storey shown the land is whole (its highest point drawn). A rule over every storey of the frame, not this file's numbers.
func check_cut(land: FrameLandFile) -> void:
	var storeys: Array = land.entry(&"f")["storeys"]
	var top: int = int(storeys[1])
	var highest: float = -INF
	for k: int in range(land.point_count(&"f")):
		highest = maxf(highest, land.height_at_index(&"f", k))
	for shown: int in range(int(storeys[0]), top + 1):
		var own: float = -INF
		for k: int in range(land.point_count(&"f")):
			if land.storey_at_index(&"f", k) <= shown:
				own = maxf(own, land.height_at_index(&"f", k))
		var most: float = maxf(FrameLandFile.cut_level(land.header, shown), own)
		var drawn: float = -INF
		for point: Vector3 in (FrameLand.make(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], shown)["ground"] as Array)[0]:
			drawn = maxf(drawn, point.y)
		check(drawn <= most + 0.001, "storey %d shown: no land over its cut (%.2f, the cut %.2f)" % [shown, drawn, most])
		if shown == top:
			check(is_equal_approx(drawn, highest), "the top storey shown: the land is whole (%.2f of %.2f)" % [drawn, highest])
	var low: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color.WHITE], null, int(storeys[0]))
	var whole: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color.WHITE], null, top)
	check((low.get_node("Land") as MeshInstance3D).mesh != (whole.get_node("Land") as MeshInstance3D).mesh, "the mesh is kept by the storey shown")
	low.free()
	whole.free()

## FIX.504: the land never stands over the floor of a room drawn with the storey shown (FrameLand.make()'s `floors`): a room of storey 0
## in the east cell under the land of storey 1, at its own floor or under the cut, has no vertex of the land inside its rectangle over its
## floor, at every storey shown and every floor; the west cell's land is untouched.
func check_banked(land: FrameLandFile) -> void:
	var plate := Rect2(-0.5, -0.5, 1.0, 1.0)
	check(not land.banked_room(&"f", "a", plate), "A room of still water without a course keeps its level floor")
	var body: Dictionary = land.entry(&"f")["bodies"][0]
	body["course"] = 1
	check(land.banked_room(&"f", "a", plate), "A room of a course is laid by the land")
	check(not land.banked_room(&"f", "b", plate), "A room over another room's course is not")
	check(not land.banked_room(&"f", "a", Rect2(0.5, -0.5, 1.0, 1.0)) and not land.banked_room(&"g", "a", plate), "Dry land and a frame without a land have no banked room")
	body.erase("course")
	var water := land.spot_at(&"f", Vector2.ZERO)
	check(water.get("wet") == true and is_zero_approx(TypedRead.num(water, "y", NAN)), "In the body the spot is wet at its level: %s" % water)
	var bank := land.spot_at(&"f", Vector2(1.0, 0.0))
	check(bank.get("wet") == false and is_equal_approx(TypedRead.num(bank, "y", NAN), 3.0), "Beside it the spot is the dry land's height: %s" % bank)
	check(land.spot_at(&"f", Vector2(9.0, 0.0)).is_empty(), "Off the land there is no spot")

func check_beach(land: FrameLandFile) -> void:
	check(not land.beach_room(&"f", "b"), "Without a stated beach every dry room keeps its plate")
	land.entry(&"f")["beaches"] = ["b"]
	check(land.beach_room(&"f", "b") and not land.beach_room(&"f", "a") and not land.beach_room(&"g", "b"), "The stated room of the frame alone is a beach")
	land.entry(&"f").erase("beaches")
	check(is_equal_approx(land.slope_at(&"f", Vector2(1.0, 0.0)), 3.0), "On level land the slope is its height")
	check(is_equal_approx(land.slope_at(&"f", Vector2(0.5, 0.0)), 0.75), "Between two points of the land the slope is between their heights")
	check(is_zero_approx(land.slope_at(&"f", Vector2.ZERO)), "In the water the sheet is stood at, not the bed")
	check(is_nan(land.slope_at(&"f", Vector2(9.0, 0.0))), "Off the land there is no slope")

func check_floors(land: FrameLandFile) -> void:
	var rect := Rect2(0.5 * Grid.SIZE, -0.5 * Grid.SIZE, Grid.SIZE, Grid.SIZE)
	var inner: Rect2 = rect.grow(-0.01)
	var storeys: Array = land.entry(&"f")["storeys"]
	for shown: int in range(int(storeys[0]), int(storeys[1]) + 1):
		for floor: float in [FrameLandFile.cut_level(land.header, shown) - 0.1, 0.0, -2.0]:
			var floors: Array = [{"rect": rect, "floor": floor}]
			var over: float = -INF
			var west: float = -INF
			for point: Vector3 in (FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], shown, floors)["ground"] as Array)[0]:
				if inner.has_point(Vector2(point.x, point.z)):
					over = maxf(over, point.y)
				elif point.x < rect.position.x - 0.01 and point.x >= -0.5 * Grid.SIZE - 0.01:
					west = maxf(west, point.y)
			check(over <= floor + 0.001, "storey %d shown, a room's floor at %.2f: no land over it in its rectangle (%.2f)" % [shown, floor, over])
			check(is_equal_approx(west, -1.5), "the land outside the room keeps its height (%.2f)" % west)

## FIX.449: the surround's rock round a room under rock standing a storey up, east of the frame, rises high; over the frame land's
## body (a room of a lower storey's water) it keeps under the land's floor there, and away from the land it rises as before.
func check_rock_kinds() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up_wide(true)), "the made-up file with rock in the east decodes (%s)" % land.reason)
	var holes: Array[Dictionary] = [{"rect": Rect2(72.0, 56.0, 32.0, 32.0), "floor": 3.0, "sky": InstanceSurround.OPEN},
		{"rect": Rect2(8.0, 8.0, 16.0, 16.0), "floor": 3.0, "sky": InstanceSurround.UNDERGROUND}]
	var look: Dictionary = {"land_cap": {"file": land, "frame": "w", "origin": Vector3i.ZERO}}
	var field := SurroundField.new(holes, look, 1)
	var said: Array[String] = []
	for at: Vector2 in [Vector2(28.0, 120.0), Vector2(44.0, 36.0), Vector2(120.0, 120.0)]:
		field.sample(at)
		if field.s_rockness > 0.001:
			said.append("%s %.2f" % [at, field.s_rockness])
	check(said.is_empty(), "Open land of the bake's kinds is never the surround's rock, an underground room beside it or not (FIX.1065): %s" % [said])
	said.clear()
	for at: Vector2 in [Vector2(172.0, 36.0), Vector2(180.0, 140.0), Vector2(260.0, 60.0)]:
		field.sample(at)
		if field.s_rockness < 0.999:
			said.append("%s %.2f" % [at, field.s_rockness])
	check(said.is_empty(), "Rock of the bake's kinds, and past a border of it, is the surround's rock: %s" % [said])
	check(field.over_land_gap(Vector3(148.0, 0.0, 36.0), Vector3(156.0, 0.0, 36.0), Vector3(148.0, 0.0, 40.0)),
		"a face with one corner over what the land leaves to the rock is the rock's, its other corners over open land (FIX.1471)")
	check(not field.over_land_gap(Vector3(140.0, 0.0, 36.0), Vector3(152.0, 0.0, 36.0), Vector3(140.0, 0.0, 40.0)),
		"a face that only reaches the border of it is the land's")
	var made: Dictionary = SurroundMesh.make(holes, look, 1)
	var gapped: int = 0
	var ground_faces: PackedVector3Array = SurroundMesh.mesh_of(made["ground_arrays"]).get_faces()
	for first: int in range(0, ground_faces.size(), 3):
		gapped += 1 if field.over_land_gap(ground_faces[first], ground_faces[first + 1], ground_faces[first + 2]) else 0
	check(ground_faces.size() > 0 and gapped == 0, "no face of the surround's ground reaches over what the land leaves to the rock: %d of %d" % [gapped, ground_faces.size() / 3])
	var over_open: int = 0
	var rock_faces: PackedVector3Array = SurroundMesh.mesh_of(made["rock_arrays"]).get_faces()
	for first: int in range(0, rock_faces.size(), 3):
		for corner: int in range(3):
			field.sample(Vector2(rock_faces[first + corner].x, rock_faces[first + corner].z))
			if field.s_rockness < 0.001:
				over_open += 1
				break
	check(over_open > 0, "the surround's rock holds a face with a corner over open land: %d of %d" % [over_open, rock_faces.size() / 3])

func check_rock_cap(land: FrameLandFile) -> void:
	var cap: Dictionary = land.cap_of(&"f")
	check(not cap.is_empty() and (cap["box"] as Rect2i).has_area(), "the frame's land has a ceiling for the rock")
	check(is_equal_approx(float((cap["cap"] as PackedFloat32Array)[2]), -1.5), "widened past the body by CAP_REACH points")
	var holes: Array[Dictionary] = [{"rect": Rect2(24.0, -8.0, 16.0, 16.0), "floor": 4.6, "sky": InstanceSurround.UNDERGROUND}]
	var field := SurroundField.new(holes, {"land_cap": {"file": land, "frame": "f", "origin": Vector3i.ZERO}}, 1)
	check(field.has_cap, "the surround reads the frame's ceiling")
	field.sample(Vector2(-4.0, 0.0))
	check(field.s_height <= -1.5 - InstanceSurround.FOOT + 0.001, "over the lower storey's water the rock keeps under its bed: %.2f" % field.s_height)
	field.sample(Vector2(64.0, 0.0))
	check(field.s_rockness < 0.001, "past a border of open land and water no rock stands, whatever room is under rock: %.2f" % field.s_rockness)
