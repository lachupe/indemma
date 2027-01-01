# tier: fast
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	snap_checks()
	paired_checks()
	loft_checks()
	for kind: String in [Ceiling.VAULT, Ceiling.HEWN]:
		for dwarven: bool in [false, true]:
			for side: int in [0, 2]:
				for state: String in [Ceiling.WALL, Ceiling.OPEN, Ceiling.MOUTH]:
					end_checks(kind, dwarven, side, state)
				through_checks(kind, dwarven, side)
				for state: String in [Ceiling.WALL, Ceiling.OPEN]:
					joint_checks(kind, dwarven, side, state)
	end_test(1 if failed else 0)

func snap_checks() -> void:
	var half := Grid.SIZE * 0.5
	for stretch: Vector2 in [Vector2.ONE, Vector2(2.0, 2.0), Vector2(1.0, 5.0), Vector2(4.0, 0.5), Vector2(0.5, 0.5)]:
		var up := {WayShape.BACK: [1.0 / stretch.x, 1.0 / stretch.y]}
		for left: float in [Ceiling.SIDE_SNAP - 0.2, Ceiling.SIDE_SNAP + 0.2]:
			var gap := Vector2(left, left) / stretch
			var inner := Rect2(gap - Vector2(half, half), Vector2(1.0, 1.0))
			var opened := Ceiling.opening_for(inner.grow(-WayShape.opening_margin()), up)
			for side: int in [0, 1]:
				check(Ceiling.hole_touches(opened, side) == (left < Ceiling.SIDE_SNAP),
					"A room of %s cells: %.1f real metres of ceiling at side %d %s" % [stretch, left, side, "go" if left < Ceiling.SIDE_SNAP else "stay"])

func vault(kind: String, dwarven: bool, side: int, state: String, hole: Rect2) -> Dictionary:
	var sides: Array[String] = [Ceiling.WALL, Ceiling.WALL, Ceiling.WALL, Ceiling.WALL]
	sides[side] = state
	return {"kind": kind, "family": "worked", "variant": 0, "edge": 4.1, "rise": 3.0, "dwarven": dwarven, "large": true, "turn": 0,
		"hole": hole, "sides": sides, "through": [false, false, false, false]}

func opening(side: int) -> Rect2:
	var half := Grid.SIZE * 0.5
	return Rect2(-half if side == 0 else half - 5.0, -3.0, 5.0, 6.0)

func end_crossed(plan: Dictionary, side: int, height: float) -> bool:
	var faces := GpuReadback.faces(Ceiling.mesh_for(plan))
	var toward := -1.0 if side == 0 else 1.0
	var end := toward * Grid.SIZE * 0.5
	var from := Vector3(end - toward * 0.05, height, 0.1)
	var to := Vector3(end + toward * 0.05, height, 0.1)
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

func end_checks(kind: String, dwarven: bool, side: int, state: String) -> void:
	for hole: Rect2 in [Rect2(), opening(side)]:
		var plan := vault(kind, dwarven, side, state, hole)
		var edge := TypedRead.num(plan, "edge")
		var what := "%s%s, end %d %s%s" % [kind, " dwarven" if dwarven else "", side, state, " under an opening" if hole.has_area() else ""]
		for share: float in [0.15, 0.5, 0.85]:
			check(end_crossed(plan, side, lerpf(edge, Ceiling.vault_height(plan, 0.1), share)), "%s: stone closes the end up to the vault (%.2f)" % [what, share])
		if state != Ceiling.WALL:
			check(not end_crossed(plan, side, edge - 0.2), "%s: the way under the springing stays clear" % what)

func through_checks(kind: String, dwarven: bool, side: int) -> void:
	var plan := vault(kind, dwarven, side, Ceiling.OPEN, opening(side))
	var through: Array[bool] = [side == 0, false, side == 2, false]
	plan["through"] = through
	var middle := lerpf(TypedRead.num(plan, "edge"), Ceiling.vault_height(plan, 0.1), 0.5)
	check(not end_crossed(plan, side, middle), "%s%s: no wall where the vault runs on past end %d" % [kind, " dwarven" if dwarven else "", side])

func faces_met(faces: PackedVector3Array, side: int, at: Vector2) -> int:
	var toward := -1.0 if side == 0 else 1.0
	var end := toward * Grid.SIZE * 0.5
	var from := Vector3(end - toward * 0.05, at.y, at.x)
	var to := Vector3(end + toward * 0.05, at.y, at.x)
	var met: Dictionary[int, int] = {-1: 0, 1: 0}
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) == null:
			continue
		var facing := (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i])
		met[1 if facing.x > 0.0 else -1] += 1
	return maxi(met[-1], met[1])

func joint_checks(kind: String, dwarven: bool, side: int, state: String) -> void:
	var half := Grid.SIZE * 0.5
	var to_springing := Rect2(-half if side == 0 else half - 5.0, -half, 5.0, 9.6)
	for hole: Rect2 in [opening(side), to_springing]:
		var plan := vault(kind, dwarven, side, state, hole)
		var faces := GpuReadback.faces(Ceiling.mesh_for(plan))
		var edge := TypedRead.num(plan, "edge")
		var what := "%s%s, end %d %s, opening %s" % [kind, " dwarven" if dwarven else "", side, state, hole]
		for z: float in [-7.83, -7.41, -5.87, -2.71, -1.13, 0.11, 1.03, 1.49]:
			if z <= hole.position.y or z >= hole.end.y:
				continue
			for over: float in [-0.09, -0.03, 0.02, 0.043, 0.2]:
				var y := Ceiling.course_height(plan, z) + over
				if y > edge + 0.005:
					check_eq(faces_met(faces, side, Vector2(z, y)), 1, "%s: one stone face at z %.2f, %.2f from the vault's line" % [what, z, over])

func paired_checks() -> void:
	var map := made_up_catalogue({"1": {"exits": {"up": "2"}}, "2": {"cell": Vector3i(0, 0, 1), "exits": {"down": "1"}}})
	map.layout.take_grounds({"1": {"f": 0.0}, "2": {"f": 4.6}})
	var up := {"way": "ladder", "at": [0.0, 0.0], "facing": 180.0, "reach": 4.6}
	var down := {"way": "ladder", "at": [0.0, 0.0], "facing": 0.0, "placed_by": "linked", "column": "1", "facing_way": "arrow"}
	var lower := WayRecords.encode("up", up).merged({"far": "2", "room_name": "Room 1", "reach_by": "pair"})
	var upper := WayRecords.encode("down", down).merged({"far": "1", "room_name": "Room 2", "column": "1"})
	var ways := WayRecords.new()
	ways.rooms = {"1": {"up": lower}, "2": {"down": upper}}
	var edges := BakedEdges.new()
	map.set_meta(BakedEdges.HELD, edges)
	map.set_meta(WayRecords.HELD, ways)
	check(not RoomAnchors.linked_down(map, "1", up).is_empty(), "An open linked ladder uses its own upper cut")
	map.layout.frames.frame_of["2"] = &"elsewhere"
	check(RoomAnchors.linked_down(map, "1", up).is_empty(), "Different frames cannot share a local cut")
	map.layout.frames.frame_of.clear()
	map.layout.rects.scales["2"] = 0.5
	check(RoomAnchors.linked_down(map, "1", up).is_empty(), "Mismatched scales cannot share a local cut")
	map.layout.rects.scales.clear()
	edges.doors.faces["2:down"] = {"kind": "trapdoor"}
	check(RoomAnchors.linked_down(map, "1", up).is_empty(), "A lid at the upper end keeps the well covered")
	edges.doors.faces.clear()
	up["way_door"] = true
	check(RoomAnchors.linked_down(map, "1", up).is_empty(), "A lower door keeps the well covered")

func loft_checks() -> void:
	for kind: String in ["stairs", "ladder"]:
		for scale: float in [1.0, 1.0 / 6.0]:
			var up := {"way": kind, "at": [1.0, -0.5], "facing": 180.0, "reach": 4.6 * scale}
			var down := {"way": kind, "at": [1.0, -0.5], "facing": 180.0 if kind == "stairs" else 0.0}
			var section := Ceiling.loft_section(up, down, 4.45, scale)
			var landing := TypedRead.num(section, "landing")
			check(is_equal_approx(landing, 4.6), "Landing is in ceiling coordinates at scale %s" % scale)
			for turn: int in range(4):
				var cut := Ceiling.turn_rect(RoomSpots.hole_rect(down), -turn)
				var room_hole: Rect2 = section["hole"]
				var hole := Ceiling.turn_rect(room_hole, -turn)
				var plan := vault(Ceiling.TIMBER, false, 0, Ceiling.WALL, hole)
				plan["edge"] = 4.45
				plan["cap"] = 4.48
				plan["upper_cut"] = cut
				plan["landing"] = landing
				plan["loft"] = "2"
				var faces := GpuReadback.faces(Ceiling.mesh_for(plan))
				var what := "%s, scale %s, turn %d" % [kind, scale, turn]
				var clear := true
				for point: Vector3 in faces:
					if point.y > landing + 0.001:
						clear = false
				check(clear, "%s: no lining protrudes into the upper room" % what)
				for fraction: float in [0.1, 0.5, 0.9]:
					check(not crosses_landing(faces, cut.position + cut.size * fraction), "%s: the ceiling leaves the upper cut clear" % what)
				for band: Rect2 in Ceiling.outside_of(hole.position.x, hole.end.x, hole.position.y, hole.end.y, cut):
					check(crosses_landing(faces, band.get_center()), "%s: the underside meets the opening" % what)
				var shadow := Ceiling.loft_shadow(plan, null)
				check(InsideOnly.shows(shadow, "1") and not InsideOnly.shows(shadow, "2"), "%s: no backdrop upstairs" % what)
				check(crosses_landing(GpuReadback.faces(shadow.mesh), cut.get_center(), 10.0), "%s: no sky through the recess" % what)
				shadow.free()

func crosses_landing(faces: PackedVector3Array, point: Vector2, height: float = 6.6) -> bool:
	var a := Vector3(point.x, 3.0, point.y)
	var b := Vector3(point.x, height, point.y)
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false
