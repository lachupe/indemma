# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const MapSource = preload("res://tests/map_source.gd")

const LINTEL: float = 3.4
const CENTRE: float = 3.0
const HALF: float = 1.35
const RISE: float = 5.0

func run() -> void:
	var side: int = 1
	var plane: Vector3 = FaceInput.NORMALS[side] * Grid.SIZE / 2
	var plain: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, plane, {"rise": RISE, "ground": RISE, "face": true})
	check(plain.drawn(), "a face stands where the ground rises")
	check(within(plain, false) > 0, "without an opening the face stands across the span")
	var openings: Array[Vector3] = [Vector3(CENTRE, HALF, LINTEL)]
	var opened: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, plane, {"rise": RISE, "ground": RISE, "face": true, "openings": openings})
	check(opened.drawn(), "the face still stands beside and over the opening")
	check(within(opened, false) == 0, "no face stands in an opening under its lintel: %d points" % within(opened, false))
	check(within(opened, true) > 0, "the face stands over the lintel")
	check(beside(opened) > 0, "the face stands beside the opening")
	var held: Dictionary = RoomFaces.in_piece({"rise": RISE, "ground": RISE, "face": true, "openings": [Vector3(7.0, 2.0, LINTEL)] as Array[Vector3]}, Vector2(4.0, 4.0))
	var local: Vector3 = (held["openings"] as Array[Vector3])[0]
	check(is_equal_approx(local.x, 0.75) and is_equal_approx(local.y, 0.5) and is_equal_approx(local.z, LINTEL), "an opening in a piece of the side is counted from the piece's middle and its length: %s" % local)
	var piece_rows: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, plane, held)
	var inside: int = 0
	for point: Vector3 in piece_rows.arrays[Mesh.ARRAY_VERTEX]:
		if absf(point.x - local.x) < local.y - 0.1 and point.y < LINTEL - 0.001:
			inside += 1
	check(inside == 0, "no face stands in the opening of a piece: %d points" % inside)
	check(RoomFaces.in_piece({"face": true}, Vector2(4.0, 4.0)) == {"face": true}, "a side without openings is left as it is")
	overlapping()
	jambs()
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if result.error.is_empty():
		real_ways(result.catalogue)
		own_ways(result.catalogue, result.overlay)
		undrawn_way(result.catalogue.layout)
		land_ways(result.catalogue, result.overlay)
		learnt_ways(result.catalogue)
		other_frames(result.catalogue)
		nobody_across(result.catalogue)
		drawn_dark(result.catalogue, result.overlay, dark_beside_sky(result.catalogue))
		backed_ways(result.catalogue, result.overlay)
	end_test(0)

func jambs() -> void:
	var side: int = 1
	var plane: Vector3 = FaceInput.NORMALS[side] * Grid.SIZE / 2
	var openings: Array[Vector3] = [Vector3(CENTRE, HALF, LINTEL)]
	var rows: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, plane, {"rise": RISE, "ground": RISE, "face": true, "openings": openings})
	var open: Array[String] = []
	for edge: float in [CENTRE - HALF, CENTRE + HALF]:
		var outward: float = signf(edge - CENTRE)
		for spot: Vector2 in [Vector2(edge + outward * 0.01, 1.0), Vector2(edge + outward * 0.01, 4.4), Vector2(edge - outward * 0.01, 4.4)]:
			if not covers(rows, spot):
				open.append("%s" % spot)
	check(open.is_empty(), "no slot stands open beside a doorway or over its corners: %s" % [open])

func covers(rows: FaceRows, spot: Vector2) -> bool:
	var points: PackedVector3Array = rows.arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = rows.arrays[Mesh.ARRAY_INDEX] if rows.arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var count: int = indices.size() if not indices.is_empty() else points.size()
	for first: int in range(0, count, 3):
		var corners: Array[Vector2] = []
		for k: int in 3:
			var at: Vector3 = points[indices[first + k] if not indices.is_empty() else first + k]
			corners.append(Vector2(at.x, at.y))
		if Geometry2D.point_is_inside_triangle(spot, corners[0], corners[1], corners[2]):
			return true
	return false

func backed_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var ways: int = 0
	var bare: Array[String] = []
	var narrow: Array[String] = []
	var doorways: Dictionary = {}
	var level: Array[String] = []
	var toward_nobody: int = 0
	var gated: int = 0
	var into_a_room: Array[String] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id) or layout.ground.surfaced(id) or BakedRooms.sky(catalogue, id) != BakedRooms.UNDERGROUND:
			continue
		var steps: Array = MapRoomView.steps_of(catalogue, overlay, id, layout.realised(id), BakedRooms.flag(catalogue, id, "aloft"))[0]
		for side: int in range(4):
			var step: Dictionary = steps[side]
			if OutdoorWays.shows_outside(catalogue, id, Grid.SIDES[side], MapRoomView.closed_behind):
				continue
			if not bool(step.get("face", false)):
				if leads_away(catalogue, id, side):
					level.append("%s %s" % [id, Grid.SIDES[side]])
				for opening: Vector3 in MapRoomView.level_step(catalogue, id, side).get("blind", [] as Array[Vector3]):
					if room_behind(catalogue, id, side, opening.z):
						into_a_room.append("%s %s" % [id, Grid.SIDES[side]])
					gated += 1
					(doorways.get_or_add(id, []) as Array).append([side, opening])
				continue
			for neighbour: Variant in MapRoomView.step_neighbours(catalogue, id, side, step):
				if catalogue.drawn(str(neighbour)):
					continue
				for opening: Vector3 in MapRoomView.openings_of(catalogue, id, side, str(neighbour)):
					toward_nobody += 1
					if (step.get("blind", [] as Array[Vector3]) as Array).has(opening):
						(doorways.get_or_add(id, []) as Array).append([side, opening])
					elif not room_behind(catalogue, str(neighbour), (side + 2) % 4, opening.z - layout.ground.floor_gap(str(neighbour), id)):
						bare.append("%s %s" % [id, Grid.SIDES[side]])
			for opening: Vector3 in MapRoomView.own_openings(catalogue, id, side, step):
				ways += 1
				(doorways.get_or_add(id, []) as Array).append([side, opening])
				var normal: Vector3 = FaceInput.NORMALS[side]
				var rise: float = RoomFaces.blind_rise(step)
				if not (step.get("blind", [] as Array[Vector3]) as Array).has(opening):
					bare.append("%s %s" % [id, Grid.SIDES[side]])
					continue
				var box: AABB = RoomFaces.blind_box(normal, normal * Grid.SIZE / 2, opening, rise)
				var along: int = 0 if absf(normal.z) > 0.5 else 2
				if box.position[along] > opening.x - opening.y or box.end[along] < opening.x + opening.y \
						or box.end.y < minf(opening.z, rise) - 0.1 or box.position.y > 0.0:
					narrow.append("%s %s" % [id, Grid.SIDES[side]])
	print("underground doorways to a room not across the line: %d" % ways)
	check(ways > 0, "the map holds underground doorways to rooms not across the line")
	check(bare.is_empty(), "no underground doorway opens onto nothing (%d of %d): %s" % [bare.size(), ways, ", ".join(bare)])
	check(narrow.is_empty(), "the dark behind a doorway fills its opening (%d of %d): %s" % [narrow.size(), ways, ", ".join(narrow)])
	print("underground ways elsewhere on a side with no raised face: %d: %s" % [level.size(), ", ".join(level)])
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	var unfound: Dictionary = concealed_dark(catalogue)
	policy.configure(catalogue, {}, false)
	check(int(unfound["sides"]) > 0, "no unfound hidden way on a level side was looked at")
	check_eq(unfound["dark"], [] as Array[String], "unfound hidden ways that cut a hole or stand a dark")
	print("unfound hidden sides looked at: %d" % int(unfound["sides"]))
	check(into_a_room.is_empty(), "no dark stands on a level side into the room beside: %s" % ", ".join(into_a_room))
	check(gated > 0, "no walled level side with a way elsewhere was looked at")
	print("baked sides level with a way elsewhere: %d" % gated)
	print("holes cut toward a room across that is not drawn: %d" % toward_nobody)
	drawn_dark(catalogue, overlay, doorways)
	for case: Array in [["116587", 1], ["38534", 3]]:
		var step: Dictionary = step_at(catalogue, overlay, str(case[0]), int(case[1]))
		check(step.has("blind"), "dark rock stands behind the doorway of room %s: %s" % [case[0], step])
	var found: Array = way_under_face(catalogue)
	if not found.is_empty():
		var id: String = found[0]
		var rect: Rect2 = layout.rect_of(id)
		var gaps: Array = LandDoorways.gaps_of(catalogue, id)
		var cut: Array[Dictionary] = LandDoorways.of(catalogue, id, rect, 0.0)
		check(cut.size() == gaps.size() and not cut.is_empty(), "the land is cut at each doorway of room %s" % id)
		for i: int in range(mini(cut.size(), gaps.size())):
			var opening: Vector3 = gaps[i][1]
			check(float(cut[i]["high"]) >= opening.z + RoomFaces.FACE_TOE - 0.001 and float(cut[i]["to"]) - float(cut[i]["from"]) > opening.y * 2.0,
				"the land is cut to all the face leaves open: %s against %s" % [cut[i], opening])

func other_frames(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var touching: int = 0
	var across: Array[String] = []
	var doorways: int = 0
	var lit: Array[String] = []
	var dark_outside: Array[String] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			var far: String = str(face.get("far", ""))
			if side < 0 or not layout.room_table.has(far) or layout.frame_of(far) == layout.frame_of(id):
				continue
			if layout.rect_of(id).grow(0.02).intersects(layout.rect_of(far)):
				touching += 1
				if MapRoomView.abuts(layout, id, side, far):
					across.append("%s %s" % [id, Grid.SIDES[side]])
			var window: Dictionary = TypedRead.dict(face, "window")
			if layout.ground.surfaced(id) or BakedRooms.sky(catalogue, id) != BakedRooms.UNDERGROUND or not TypedRead.flag(face, "exit") \
					or TypedRead.flag(face, "secret") or WayRecords.shuts(row) or not window.has("at") or not window.has("width"):
				continue
			if SidePieces.drawer_of(catalogue, id, side) != "bake" or pieces.wall_layout(pieces.key_of(ways, id, side)).is_empty() \
					or MapRoomView.room_beside(catalogue, id, side, float(window.get("height", 0.0))):
				continue
			var blind: Array = MapRoomView.level_step(catalogue, id, side).get("blind", [] as Array[Vector3])
			if OutdoorWays.shows_outside(catalogue, id, Grid.SIDES[side], MapRoomView.closed_behind):
				if not blind.is_empty():
					dark_outside.append("%s %s" % [id, Grid.SIDES[side]])
				continue
			doorways += 1
			if blind.is_empty():
				lit.append("%s %s" % [id, Grid.SIDES[side]])
	print("ways into another frame whose rooms' rects touch: %d, underground doorways into another frame: %d" % [touching, doorways])
	check(touching > 0 and doorways > 0, "no way into another frame was looked at")
	check(across.is_empty(), "a room of another coordinate frame is never across a side, however their rects lie (%d of %d): %s" % [across.size(), touching, ", ".join(across.slice(0, 20))])
	check(lit.is_empty(), "an underground doorway into another frame shows its dark (%d of %d): %s" % [lit.size(), doorways, ", ".join(lit)])
	check(dark_outside.is_empty(), "a way out into the open in another frame shows land and sky, no dark: %s" % ", ".join(dark_outside.slice(0, 20)))

func nobody_across(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var looked_at: Dictionary[String, int] = {"bake": 0, "shell": 0}
	var bare: Array[String] = []
	var swallowed: Array[String] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id) or layout.ground.surfaced(id) or BakedRooms.sky(catalogue, id) != BakedRooms.UNDERGROUND:
			continue
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			var far: String = str(face.get("far", ""))
			var window: Dictionary = TypedRead.dict(face, "window")
			if side < 0 or not TypedRead.flag(face, "exit") or not layout.room_table.has(far) or not window.has("at") or not window.has("width") \
					or OutdoorWays.shows_outside(catalogue, id, Grid.SIDES[side], MapRoomView.closed_behind) or WayRecords.side_concealed(catalogue, id, Grid.SIDES[side]):
				continue
			var drawer: String = SidePieces.drawer_of(catalogue, id, side)
			var closed: bool = false
			match drawer:
				"bake":
					closed = TypedRead.flag(face, "secret") or WayRecords.shuts(row) or layout.beside(id, side).has(far) \
						or pieces.wall_layout(pieces.key_of(ways, id, side)).is_empty() or MapRoomView.room_beside(catalogue, id, side, float(window.get("height", 0.0)))
				"shell":
					closed = layout.frame_of(far) == layout.frame_of(id) or not layout.beside(id, side).is_empty()
				_:
					closed = true
			if closed:
				continue
			looked_at[drawer] += 1
			var step: Dictionary = MapRoomView.level_step(catalogue, id, side)
			if (step.get("blind", []) as Array).is_empty():
				bare.append("%s %s" % [id, Grid.SIDES[side]])
			elif drawer == "shell" and RoomFaces.blind_back(step) < TypedRead.num(window, "depth"):
				swallowed.append("%s %s" % [id, Grid.SIDES[side]])
	print("underground openings with nobody drawn across: %s" % [looked_at])
	check(looked_at["bake"] > 0 and looked_at["shell"] > 0, "no opening with nobody across was looked at")
	check(swallowed.is_empty(), "the dark behind a cave's opening stands behind the frame in it (%d): %s" % [swallowed.size(), ", ".join(swallowed)])
	check(bare.is_empty(), "an underground opening with nobody drawn across it shows its dark (%d): %s" % [bare.size(), ", ".join(bare)])

func dark_beside_sky(catalogue: MapCatalogue) -> Dictionary:
	var doorways: Dictionary = {}
	for id: String in catalogue.layout.room_table.ids():
		if not catalogue.drawn(id) or BakedRooms.sky(catalogue, id) != BakedRooms.UNDERGROUND or MapLighting.ways_outdoors(catalogue, id, MapRoomView.closed_behind).is_empty():
			continue
		for side: int in 4:
			for far: String in catalogue.known_targets(id, Grid.SIDES[side]):
				if not OutdoorWays.leads_outdoors(catalogue, id, Grid.SIDES[side]) and not OutdoorWays.stands_beside(catalogue, id, Grid.SIDES[side], far):
					for opening: Vector3 in MapRoomView.level_step(catalogue, id, side).get("blind", []):
						(doorways.get_or_add(id, []) as Array).append([side, opening])
	return doorways

func concealed_dark(catalogue: MapCatalogue) -> Dictionary:
	var sides: int = 0
	var dark: Array[String] = []
	for id: String in catalogue.layout.room_table.ids():
		for side: int in 4:
			if not WayRecords.side_concealed(catalogue, id, Grid.SIDES[side]):
				continue
			sides += 1
			var blind: Array[Vector3] = []
			var openings: Array[Vector3] = MapRoomView.own_openings(catalogue, id, side, {"rise": 0.0}, blind)
			if not openings.is_empty() or not blind.is_empty() or not (MapRoomView.level_step(catalogue, id, side).get("blind", []) as Array).is_empty():
				dark.append("%s %s" % [id, Grid.SIDES[side]])
	return {"sides": sides, "dark": dark}

func leads_away(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		var far: String = str(face.get("far", ""))
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret") \
				or WayRecords.shuts(row) or far.is_empty() or not layout.room_table.has(far) or MapRoomView.abuts(layout, id, side, far):
			continue
		return true
	return false

func drawn_dark(catalogue: MapCatalogue, overlay: MapOverlay, doorways: Dictionary) -> void:
	var empty: Array[String] = []
	for id: String in doorways:
		var window := MapWindow.new()
		window.radius = 1
		root.add_child(window)
		window.configure(catalogue, overlay, id)
		window.build_all_pending()
		window.update_boundaries()
		var view: MapRoomView = window.views.get(id)
		for doorway: Array in doorways[id]:
			var side: int = doorway[0]
			var opening: Vector3 = doorway[1]
			if view == null or not dark_behind(catalogue, window, view, side, opening):
				empty.append("%s %s" % [id, Grid.SIDES[side]])
		window.free()
	check(empty.is_empty() and not doorways.is_empty(), "the built room draws the dark behind each such doorway: %s" % ", ".join(empty))

func dark_behind(catalogue: MapCatalogue, window: MapWindow, view: MapRoomView, side: int, opening: Vector3) -> bool:
	var normal: Vector3 = view.normals[side]
	var step: Dictionary = view.side_steps[side]
	var into: Vector3 = RoomFaces.blind_into(normal, RoomFaces.blind_rise(step) if bool(step.get("face", false)) else 0.0)
	var drawn: Dictionary = step if bool(step.get("face", false)) else MapRoomView.level_step(catalogue, view.id, side)
	var framed: float = float(drawn.get("blind_back", 0.0))
	var along: Vector3 = Vector3(-normal.z, 0.0, normal.x).abs()
	for node: Node in window.find_children("*", "MeshInstance3D", true, false):
		var dark := node as MeshInstance3D
		if not dark.has_meta(RoomFaces.BLIND) or not dark.is_visible_in_tree() or not (dark.get_meta(RoomFaces.BLIND) as Vector3).is_equal_approx(into):
			continue
		var at: Vector3 = view.to_local(dark.global_position)
		var deep: float = (at - normal * Grid.SIZE / 2).dot(into)
		if deep > framed and deep < maxf(1.0, framed + RoomFaces.BLIND_THICK) and absf(at.dot(along) - opening.x) < 0.5:
			return true
	return false

func room_behind(catalogue: MapCatalogue, room: String, side: int, high: float) -> bool:
	for other: String in catalogue.layout.beside(room, side):
		if catalogue.drawn(other) and absf(catalogue.layout.ground.floor_gap(other, room)) < high:
			return true
	return false

func real_ways(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var half: Array[Vector3] = MapRoomView.openings_of(catalogue, "37325", 3, "37392")
	check(half.size() == 1, "the half-wide room's way opens the south side of the room above it once: %s" % [half])
	if half.size() == 1:
		var middle: float = (layout.rect_of("37392").get_center().x - layout.rect_of("37325").get_center().x) * Grid.SIZE
		check(is_equal_approx(half[0].x, middle), "the opening is cut at the half-wide room's middle, %s from the room above: %s" % [middle, half[0].x])
	var whole: Array[Vector3] = MapRoomView.openings_of(catalogue, "101439", 1, "101438")
	check(whole.size() == 1 and is_equal_approx(whole[0].x, 0.0), "a way between whole rooms opens at their common middle: %s" % [whole])
	var west: Array[Vector3] = MapRoomView.openings_of(catalogue, "101439", 0, "119419")
	check(west.size() == 1 and is_equal_approx(west[0].x, 0.0), "a way on the west side opens at the common middle: %s" % [west])
	var east: Array[Vector3] = MapRoomView.openings_of(catalogue, "101439", 2, "101436")
	check(east.size() == 1 and is_equal_approx(east[0].x, 0.0), "a way on the east side opens at the common middle: %s" % [east])
	var raised: Array[Vector3] = MapRoomView.openings_of(catalogue, "60809", 1, "60841")
	check(raised.is_empty(), "a way of a room that stands higher leaves the wall below it whole: %s" % [raised])

func undrawn_way(layout: MapLayout) -> void:
	for case: Array in [["37325", "37392", 3, 0, 1.0], ["37325", "101335", 0, 1, -1.0]]:
		var axis: int = case[3]
		var rect: Rect2 = layout.rect_of(case[1])
		var apart: Vector2 = rect.get_center() - layout.rect_of(case[0]).get_center()
		var expected: float = (apart[axis] * Grid.SIZE + rect.size[axis] * 4.0) * float(case[4])
		var window: Dictionary = {"at": [4.0, 4.0]}
		var centre: float = MapRoomView.opening_centre(layout, null, null, case[0], case[1], case[2], window)
		check(is_equal_approx(centre, expected), "an undrawn window is in its room's units, %s: %s" % [case[1], centre])

func own_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var step: Dictionary = step_at(catalogue, overlay, "37927", 1)
	check(float(step.get("rise", 0.0)) > 1.0, "a face stands on the side of the sunk room's way: %s" % [step])
	var cut: Array = step.get("openings", [])
	check(cut.size() == 1 and is_equal_approx((cut[0] as Vector3).x, 0.0), "the room's own way is opened in its own face: %s" % [cut])
	if cut.size() == 1:
		var side: int = 1
		var rows: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, FaceInput.NORMALS[side] * Grid.SIZE / 2,
			{"rise": step["rise"], "ground": step["ground"], "face": true, "openings": cut})
		var opening: Vector3 = cut[0]
		var held: int = 0
		for point: Vector3 in rows.arrays[Mesh.ARRAY_VERTEX]:
			if absf(point.x - opening.x) < opening.y - 0.1 and point.y > 0.3 and point.y < opening.z - 0.1:
				held += 1
		check(rows.drawn() and held == 0, "the face stands beside the doorway and not in it: %d points" % held)
	for shut: Array in [["38009", 0], ["104156", 2]]:
		var whole: Dictionary = step_at(catalogue, overlay, str(shut[0]), int(shut[1]))
		check(float(whole.get("rise", 0.0)) > 0.5 and not whole.has("openings"), "a secret way and a way with a door keep their whole face, room %s: %s" % [shut[0], whole])

func learnt_ways(catalogue: MapCatalogue) -> void:
	var found: Array = way_under_face(catalogue)
	check(not found.is_empty(), "a way of the room across opens a face")
	if found.is_empty():
		return
	var id: String = found[0]
	var across: String = found[1]
	var facing: String = found[2]
	var records: WayRecords = WayRecords.of(catalogue)
	var rows: Dictionary = records.side_rows
	records.side_rows = rows.duplicate(true)
	for face: Variant in TypedRead.dict(WayRecords.side_row(catalogue, across, facing), "faces").values():
		(face as Dictionary)["secret"] = true
		(face as Dictionary)["covered"] = true
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	catalogue.derived_drop(LandDoorways.KEPT)
	var hidden: Array = LandDoorways.gaps_of(catalogue, id)
	policy.visit(id)
	check(is_same(LandDoorways.gaps_of(catalogue, id), hidden), "a room's doorways are kept from one step to the next")
	policy.learn(across, facing)
	var learnt: Array = LandDoorways.gaps_of(catalogue, id)
	check(learnt.size() > hidden.size(), "learning a way opens its doorway at once: room %s, %d then %d" % [id, hidden.size(), learnt.size()])
	policy.configure(catalogue, {}, true)
	check(LandDoorways.gaps_of(catalogue, id) == hidden, "a way no longer known closes its doorway: room %s" % id)
	policy.configure(catalogue, {}, false)
	records.side_rows = rows
	catalogue.derived_drop(LandDoorways.KEPT)

func way_under_face(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	for id: String in layout.room_table.ids():
		if layout.ground.surfaced(id):
			continue
		var steps: Array[Dictionary] = MapRoomView.steps_across(catalogue, id, layout.realised(id))
		for side: int in range(steps.size()):
			if not bool(steps[side].get("face", false)):
				continue
			var facing: String = Grid.SIDES[(side + 2) % 4]
			for across: Variant in MapRoomView.step_neighbours(catalogue, id, side, steps[side]):
				if MapRoomView.openings_of(catalogue, id, side, str(across)).any(func(opening: Vector3) -> bool: return opening.z > 0.0) \
						and not WayRecords.side_row(catalogue, str(across), facing).is_empty():
					return [id, str(across), facing]
	return []

func step_at(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	return MapRoomView.steps_of(catalogue, overlay, id, catalogue.layout.realised(id), false)[0][side]

func overlapping() -> void:
	var both: Array[Vector3] = [Vector3(0.0, 4.0, 3.0), Vector3(2.0, 6.0, 5.0)]
	check(is_equal_approx(RoomFaces.face_lifted(both, 3.0, 0.0, 9.0).x, 5.0), "where openings overlap the highest lintel counts")
	check(is_equal_approx(RoomFaces.face_lifted(both, 1.0, 0.0, 9.0).x, 3.0), "outside the overlap each opening keeps its own lintel")
	check(is_equal_approx(RoomFaces.face_lifted([Vector3(2.0, 6.0, 5.0), Vector3(0.0, 4.0, 3.0)] as Array[Vector3], 3.0, 0.0, 9.0).x, 5.0), "the order of the openings does not matter")

func within(rows: FaceRows, high: bool) -> int:
	var count: int = 0
	for point: Vector3 in rows.arrays[Mesh.ARRAY_VERTEX]:
		if absf(point.x - CENTRE) < HALF - 0.1 and (point.y >= LINTEL - 0.001) == high:
			count += 1
	return count

func beside(rows: FaceRows) -> int:
	var count: int = 0
	for point: Vector3 in rows.arrays[Mesh.ARRAY_VERTEX]:
		if absf(point.x - CENTRE) > HALF + 0.1:
			count += 1
	return count

func land_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var open_ways: Dictionary = {}
	var hidden_ways: Dictionary = {}
	for id: String in layout.room_table.ids():
		var space: StringName = layout.space_of(id)
		if not catalogue.drawn(id) or layout.ground.surfaced(id) or not FrameLandFile.has(catalogue, space):
			continue
		var group: Array = [space, RectIndex.authored_cell(layout, id).z]
		var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(id), Vector3i(0, 0, group[1]))
		var floor_y: float = RectIndex.room_transform(layout, id, space, Vector3i(0, 0, group[1])).origin.y
		var steps: Array = MapRoomView.steps_of(catalogue, overlay, id, layout.realised(id), BakedRooms.flag(catalogue, id, "aloft"))[0]
		for side: int in range(4):
			var step: Dictionary = steps[side]
			if not bool(step.get("face", false)):
				continue
			for opening: Vector3 in step.get("openings", []):
				(open_ways.get_or_add(group, []) as Array).append(doorway(id, rect, floor_y, side, opening))
			for opening: Vector3 in hidden_openings(catalogue, id, side):
				(hidden_ways.get_or_add(group, []) as Array).append(doorway(id, rect, floor_y, side, opening))
	var ways: int = 0
	var filled: Array[String] = []
	var hidden: int = 0
	var shown: Array[String] = []
	var kept_face: int = 0
	var upside: int = 0
	var groups: Dictionary = open_ways.merged(hidden_ways)
	for group: Array in groups:
		var state: Dictionary = InstanceSurround.gather_state(catalogue, overlay, group[0], group[1], Vector3i(0, 0, group[1]), "", group[0], {} as Dictionary[String, bool])
		InstanceSurround.gather_some(state, -1)
		var floors: Array = FrameLand.floors_of(state["holes"])
		for record: Dictionary in floors:
			for gap: Dictionary in record.get("doorways", []):
				upside += int(float(gap["high"]) <= float(gap["low"]) or float(gap["to"]) <= float(gap["from"]))
		var walls: Dictionary = walls_of(catalogue, group, floors)
		var doorways: Array = open_ways.get(group, [])
		for way: Dictionary in doorways:
			ways += 1
			if standing(walls, way) > 0:
				filled.append("%s %s" % [way["id"], Grid.SIDES[way["side"]]])
		if not hidden_ways.has(group):
			continue
		var closed: Array = []
		for record: Dictionary in floors:
			var plain: Dictionary = record.duplicate()
			plain.erase("doorways")
			closed.append(plain)
		var before: Dictionary = walls_of(catalogue, group, closed)
		for way: Dictionary in hidden_ways[group]:
			if overlapped(doorways, way):
				continue
			hidden += 1
			var held: int = standing(before, way)
			kept_face += int(held > 0)
			if standing(walls, way) != held:
				shown.append("%s %s" % [way["id"], Grid.SIDES[way["side"]]])
	print("land at open ways: %d of %d filled, in %d storeys; hidden ways %d, %d with land behind, %d changed" % [filled.size(), ways, groups.size(), hidden, kept_face, shown.size()])
	filled.sort()
	print("filled: %s" % ", ".join(filled))
	check(ways > 0 and filled.is_empty(), "no land stands in an open doorway: %d of %d, %s" % [filled.size(), ways, ", ".join(filled.slice(0, 12))])
	check(upside == 0, "no gap is cut in the land with its top under its foot: %d" % upside)
	check(kept_face > 0 and shown.is_empty(), "the land at a hidden way is as it was: %d of %d behind land, changed %s" % [kept_face, hidden, ", ".join(shown.slice(0, 12))])

func overlapped(doorways: Array, way: Dictionary) -> bool:
	for other: Dictionary in doorways:
		if other["axis"] == way["axis"] and absf(other["plane"] - way["plane"]) < 2.0 and other["from"] < way["to"] and other["to"] > way["from"]:
			return true
	return false

func hidden_openings(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not window.has("width") or not TypedRead.flag(face, "secret"):
			continue
		var centre: float = MapRoomView.opening_centre(layout, SidePieces.of(ways), ways, id, id, side, window)
		found.append(Vector3(centre, float(window["width"]) * 0.5, float(window.get("height", 0.0))))
	return found

func doorway(id: String, rect: Rect2, floor_y: float, side: int, opening: Vector3) -> Dictionary:
	var along: float = (rect.get_center().x if side % 2 == 1 else rect.get_center().y) + opening.x
	var plane: float = [rect.position.x, rect.position.y, rect.end.x, rect.end.y][side]
	return {"id": id, "side": side, "axis": side % 2, "plane": plane, "from": along - opening.y, "to": along + opening.y, "low": floor_y, "high": floor_y + opening.z}

func walls_of(catalogue: MapCatalogue, group: Array, floors: Array) -> Dictionary:
	var made: Dictionary = FrameLand.make(FrameLandFile.of(catalogue), group[0], Vector3i(0, 0, group[1]), [], group[1], floors)
	var walls: Dictionary = {}
	if made.is_empty():
		return walls
	var verts: PackedVector3Array = made["ground"][0]
	var norms: PackedVector3Array = made["ground"][1]
	for at: int in range(0, verts.size(), 3):
		if absf(norms[at].y) > 0.001:
			continue
		var low: Vector3 = verts[at].min(verts[at + 1]).min(verts[at + 2])
		var high: Vector3 = verts[at].max(verts[at + 1]).max(verts[at + 2])
		var axis: int = 0 if high.x - low.x < high.z - low.z else 1
		var key := Vector2i(axis, roundi(low.x if axis == 0 else low.z))
		(walls.get_or_add(key, []) as Array).append([low, high])
	return walls

func standing(walls: Dictionary, way: Dictionary) -> int:
	var found: int = 0
	var axis: int = way["axis"]
	var near: float = Grid.SIZE / 8.0 + 0.05
	for line: int in range(floori(way["plane"] - near), ceili(way["plane"] + near) + 1):
		for wall: Array in walls.get(Vector2i(axis, line), []):
			var low: Vector3 = wall[0]
			var high: Vector3 = wall[1]
			var at: float = low.x if axis == 0 else low.z
			var from: float = low.z if axis == 0 else low.x
			var to: float = high.z if axis == 0 else high.x
			if absf(at - float(way["plane"])) <= near and minf(to, float(way["to"]) - 0.15) - maxf(from, float(way["from"]) + 0.15) > 0.01 \
					and minf(high.y, float(way["high"]) - 0.1) - maxf(low.y, float(way["low"]) + 0.15) > 0.01:
				found += 1
	return found
