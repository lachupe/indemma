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
	stair_heads()
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if result.error.is_empty():
		real_ways(result.catalogue)
		own_ways(result.catalogue, result.overlay)
		dug_stairs(result.catalogue, result.overlay)
		var climbed: Dictionary = (MapRoomView.steps_of(result.catalogue, result.overlay, "5425", false, false)[0] as Array[Dictionary])[0]
		check((climbed.get("stairs", []) as Array).size() == 1, "the small stair from 5426 is known to the rock face it climbs: %s" % [climbed.get("stairs", [])])
		crossing_ways(result.catalogue, result.overlay)
		undrawn_way(result.catalogue.layout)
		var policy: DiscoveryPolicy = DiscoveryPolicy.of(result.catalogue)
		policy.configure(result.catalogue, {}, true)
		for id: String in result.catalogue.layout.room_table.ids():
			policy.visit(id)
		land_ways(result.catalogue, result.overlay)
		policy.configure(result.catalogue, {}, false)
		learnt_ways(result.catalogue)
		unfound_stay_shut(result.catalogue)
		shared_walls(result.catalogue)
		leaves_in_walls(result.catalogue)
		ways_under(result.catalogue)
		other_frames(result.catalogue)
		ways_apart(result.catalogue)
		pulled_panels(result.catalogue)
		shell_panels(result.catalogue)
		low_by_regime()
		nobody_across(result.catalogue)
		shells_keep(result.catalogue, result.overlay)
		drawn_dark(result.catalogue, result.overlay, dark_beside_sky(result.catalogue))
		backed_ways(result.catalogue, result.overlay)
		passages(result.catalogue, result.overlay)
	end_test(0)

func dug_stairs(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var tiles: TileStore = TileStore.of(catalogue)
	var dug: int = 0
	var barred: int = 0
	var shut_in: Array[String] = []
	var lost: Array[String] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id) or BakedRooms.sky(catalogue, id) != BakedRooms.UNDERGROUND:
			continue
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var stands: String = TypedRead.text(face, "stands")
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			var far: String = str(face.get("far", ""))
			if stands.is_empty() or side < 0 or not TypedRead.flag(face, "exit") or WayRecords.unseen(face) or not catalogue.drawn(far):
				continue
			var blind: Array[Vector3] = []
			var opened: Array[Vector3] = MapRoomView.openings_of(catalogue, id, side, id, blind)
			var closed: bool = WayRecords.shuts(row) or TypedRead.flag(face, "secret")
			if closed:
				if stands == "up" and not StairRun.seen(catalogue, id, far) and not opened.is_empty() and not MapRoomView.looks_out(catalogue, id, side):
					barred += 1
					if blind.is_empty():
						lost.append("%s %s" % [id, Grid.SIDES[side]])
				continue
			var end: Dictionary = TypedRead.dict(WayRecords.ends(catalogue, id, [stands]), stands)
			if TypedRead.text(end, "branch") != StairRun.PASSAGE or not tiles.owns(id) or not tiles.owns(far) or opened.is_empty():
				continue
			dug += 1
			var steps: Array = MapRoomView.steps_of(catalogue, overlay, id, false, false)[0]
			var stood: Array = (steps[side] as Dictionary).get("blind", [])
			var level: Array = MapRoomView.level_step(catalogue, id, side).get("blind", [])
			var back: int = (side + 2) % 4
			var above: Array = (MapRoomView.steps_of(catalogue, overlay, far, false, false)[0][back] as Dictionary).get("blind", [])
			if not stood.is_empty() or not level.is_empty() or not above.is_empty():
				shut_in.append("%s %s %s" % [id, Grid.SIDES[side], stands])
	print("face_opening_smoke: stairs in dug passages %d, barred stairs with no flight drawn behind them %d" % [dug, barred])
	check(dug > 0, "stairs in dug passages were looked at: %d" % dug)
	check(shut_in.is_empty(), "no dark stands in a stair passage the cave shell digs through (%d of %d): %s" % [shut_in.size(), dug, ", ".join(shut_in)])
	check(lost.is_empty(), "a stair behind a door or a hidden way keeps its dark (%d of %d): %s" % [lost.size(), barred, ", ".join(lost)])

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
					if not leads_next_door(catalogue, id, side, opening):
						bare.append("%s %s" % [id, Grid.SIDES[side]])
					(doorways[id] as Array).pop_back()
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

func leads_next_door(catalogue: MapCatalogue, id: String, side: int, opening: Vector3) -> bool:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		var far: String = str(face.get("far", ""))
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not TypedRead.flag(face, "exit") or far.is_empty() or not layout.room_table.has(far):
			continue
		if TypedRead.text(face, "stands") == "up" and (StairRun.seen(catalogue, id, far) \
				or not WayRecords.shuts(row) and not TypedRead.flag(face, "secret") and MapRoomView.dug_stair(catalogue, id, far)):
			return true
		if is_equal_approx(float(TypedRead.dict(face, "window").get("width", 0.0)) * 0.5, opening.y) and catalogue.drawn(far) \
				and (MapRoomView.abuts(layout, id, side, far) and absf(layout.ground.floor_gap(far, id)) <= MapRoomView.OPENING_SLACK \
					or MapRoomView.passes_under(layout, id, side, far) and MapRoomView.stands_above(layout, id, far)):
			return true
	return false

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

func plain_ways(catalogue: MapCatalogue, id: String, side: int) -> int:
	var rows: Dictionary = WayRecords.sides(catalogue)
	var count: int = 0
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) == side and TypedRead.flag(face, "exit") and not HouseDoor.kept_from(catalogue, row, id):
			count += 1
	return count

func into_another_space(catalogue: MapCatalogue) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var found: Array[Array] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			var far: String = str(face.get("far", ""))
			var window: Dictionary = TypedRead.dict(face, "window")
			if side < 0 or not TypedRead.flag(face, "exit") or not window.has("at") or not window.has("width") or not layout.room_table.has(far) \
					or layout.frame_of(far) == layout.frame_of(id) or OutdoorWays.open_land(catalogue, far) \
					or SidePieces.drawer_of(catalogue, id, side) != "bake" or pieces.wall_layout(pieces.key_of(ways, id, side)).is_empty() \
					or MapRoomView.room_beside(catalogue, id, side, float(window.get("height", 0.0))):
				continue
			found.append([id, side])
	return found

func drawn_both_sides(dark: MeshInstance3D) -> bool:
	var into: Vector3 = dark.get_meta(RoomFaces.BLIND)
	return (dark.material_override as ShaderMaterial).get_shader_parameter("one_way") != into

func ways_apart(catalogue: MapCatalogue) -> void:
	var found: Array[Array] = into_another_space(catalogue)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var bare: Array[String] = []
	var unfound: Array[Array] = []
	var under: Array[String] = []
	var through: Array[String] = []
	var two_sided: Array[String] = []
	var stood: int = 0
	for way: Array in found:
		if WayRecords.side_concealed(catalogue, way[0], Grid.SIDES[way[1]]):
			continue
		var step: Dictionary = MapRoomView.level_step(catalogue, way[0], way[1])
		var normal: Vector3 = FaceInput.NORMALS[way[1]]
		for opening: Vector3 in step.get("blind", []):
			var dark: MeshInstance3D = RoomFaces.blind_rock(normal, Vector3.ZERO, opening, 0.0, Color.WHITE, RoomFaces.blind_back(step), RoomFaces.blind_lift(step),
				Color.TRANSPARENT, float(step.get("blind_top", 0.0)))
			var lift: float = float((dark.material_override as ShaderMaterial).get_shader_parameter("lift"))
			if drawn_both_sides(dark):
				two_sided.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
			var seen: float = dark.position.dot(normal) - RoomFaces.BLIND_THICK * 0.5 - lift
			var out: float = pulled_before(normal, dark.position, dark.mesh as PrimitiveMesh, lift)
			if out > 0.03:
				through.append("%s %s %.2f" % [way[0], Grid.SIDES[way[1]], out])
			stood += 1
			if seen >= 0.0 or seen < -0.03:
				under.append("%s %s %.2f" % [way[0], Grid.SIDES[way[1]], seen])
			dark.free()
		if not (step.get("openings", []) as Array).is_empty() and (step.get("blind", []) as Array).size() < (step.get("openings", []) as Array).size():
			bare.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
	check(not found.is_empty(), "a way into another space is looked at")
	check(bare.is_empty(), "no open way into a space that is not drawn here shows what lies behind (%d of %d): %s" % [bare.size(), found.size(), ", ".join(bare.slice(0, 30))])
	check(stood > 0 and under.is_empty(), "the dark covers ground standing on the room's side and stays behind a door leaf (%d of %d do not): %s" % [under.size(), stood, ", ".join(under.slice(0, 30))])
	check(stood > 0 and two_sided.is_empty(), "the dark is seen only from the room's side of its way, never as a panel from behind (%d of %d are not): %s" % [two_sided.size(), stood, ", ".join(two_sided.slice(0, 30))])
	check(stood > 0 and through.is_empty(), "no face of the dark comes through the wall seen from beside or above the way (%d of %d do): %s" % [through.size(), stood, ", ".join(through.slice(0, 30))])
	policy.configure(catalogue, {}, true)
	for way: Array in found:
		if WayRecords.side_concealed(catalogue, way[0], Grid.SIDES[way[1]]):
			unfound.append(way)
	var told: Array[String] = []
	var still: Array[String] = []
	var opened: int = 0
	for way: Array in unfound:
		var shut: Dictionary = MapRoomView.level_step(catalogue, way[0], way[1])
		var plain: int = plain_ways(catalogue, way[0], way[1])
		if (shut.get("openings", []) as Array).size() > plain or (shut.get("blind", []) as Array).size() > plain:
			told.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
		policy.learn(way[0], Grid.SIDES[way[1]])
		var known: Dictionary = MapRoomView.level_step(catalogue, way[0], way[1])
		if (known.get("openings", []) as Array).is_empty():
			continue
		opened += 1
		if (known.get("blind", []) as Array).is_empty():
			still.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
	policy.configure(catalogue, {}, false)
	check(told.is_empty(), "an unfound way keeps its wall (%d of %d): %s" % [told.size(), unfound.size(), ", ".join(told)])
	check(opened > 0 and still.is_empty(), "once found it opens onto the dark (%d opened of %d, %d bare): %s" % [opened, unfound.size(), still.size(), ", ".join(still.slice(0, 30))])

func pulled_panels(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var past: Array[String] = []
	var holed: Array[String] = []
	var stood: int = 0
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		for side: int in 4:
			if SidePieces.drawer_of(catalogue, id, side) != "bake" or WayRecords.side_concealed(catalogue, id, Grid.SIDES[side]):
				continue
			var step: Dictionary = MapRoomView.level_step(catalogue, id, side)
			var normal: Vector3 = FaceInput.NORMALS[side]
			var wall: float = float(step.get("blind_top", 0.0))
			for opening: Vector3 in step.get("blind", []):
				var dark: MeshInstance3D = RoomFaces.blind_rock(normal, Vector3.ZERO, opening, 0.0, Color.WHITE, RoomFaces.blind_back(step), RoomFaces.blind_lift(step), Color.TRANSPARENT, wall)
				var spill: Vector2 = shown_past(normal, dark, opening, wall)
				if spill.x > 0.01 or spill.y > 0.15:
					past.append("%s %s above %.2f beside %.2f" % [id, Grid.SIDES[side], spill.x, spill.y])
				var cut: Variant = (dark.material_override as ShaderMaterial).get_shader_parameter("cut")
				var tip: float = minf(opening.z, wall) if wall > 0.0 else opening.z
				if cut != null and ((cut as Vector3).x < opening.y or (cut as Vector3).y + dark.position.y < tip - 0.01):
					holed.append("%s %s" % [id, Grid.SIDES[side]])
				stood += 1
				dark.free()
	print("pulled panels: %d" % stood)
	check(stood > 0 and past.is_empty(), "no panel shows above its wall's top or beside its opening (%d of %d do): %s" % [past.size(), stood, ", ".join(past.slice(0, 30))])
	check(stood > 0 and holed.is_empty(), "the panel fills its opening up to the arch's tip (%d of %d do not): %s" % [holed.size(), stood, ", ".join(holed.slice(0, 30))])

func shell_panels(catalogue: MapCatalogue) -> void:
	var past: Array[String] = []
	var holed: Array[String] = []
	var stood: int = 0
	for id: String in catalogue.layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		for side: int in 4:
			if SidePieces.drawer_of(catalogue, id, side) != "shell":
				continue
			var step: Dictionary = MapRoomView.level_step(catalogue, id, side)
			var normal: Vector3 = FaceInput.NORMALS[side]
			for opening: Vector3 in step.get("blind", []):
				var dark: MeshInstance3D = RoomFaces.blind_rock(normal, Vector3.ZERO, opening, 0.0, Color.WHITE, RoomFaces.blind_back(step), RoomFaces.blind_lift(step),
					Color.TRANSPARENT, 0.0, RoomFaces.blind_low(step))
				var mouth := Vector3(opening.x, opening.y - MapRoomView.SHELL_MOUTH, opening.z)
				var spill: Vector2 = shown_past(normal, dark, mouth, MapRoomView.SHELL_ROCK_TOP)
				if spill.x > 0.01 or spill.y > 0.15:
					past.append("%s %s above %.2f beside %.2f" % [id, Grid.SIDES[side], spill.x, spill.y])
				var cut: Variant = (dark.material_override as ShaderMaterial).get_shader_parameter("cut")
				if cut != null and ((cut as Vector3).x < opening.y or (cut as Vector3).y + dark.position.y < opening.z - 0.01):
					holed.append("%s %s" % [id, Grid.SIDES[side]])
				stood += 1
				dark.free()
	print("shell panels: %d" % stood)
	check(stood > 0 and past.is_empty(), "from the map no cave's panel shows above the rock beside its opening (%d of %d do): %s" % [past.size(), stood, ", ".join(past.slice(0, 30))])
	check(stood > 0 and holed.is_empty(), "from inside the panel fills the whole mouth (%d of %d do not): %s" % [holed.size(), stood, ", ".join(holed.slice(0, 30))])

func low_by_regime() -> void:
	for row: Array in [[ViewRegime.MAP, 1.0], [ViewRegime.THIRD, 0.0], [ViewRegime.EYES, 0.0]]:
		var low: float = CaveShellDraw.low_for(row[0])
		check(low == float(row[1]), "a cave's panel is kept under the low rock on the map alone (%s: %.1f)" % [row[0], low])

func shown_past(normal: Vector3, dark: MeshInstance3D, opening: Vector3, wall: float) -> Vector2:
	var arrays: Array = (dark.mesh as PrimitiveMesh).get_mesh_arrays()
	var box := AABB((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[0], Vector3.ZERO)
	for point: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		box = box.expand(point)
	var along := Vector3(-normal.z, 0.0, normal.x)
	var material := dark.material_override as ShaderMaterial
	var cut: Variant = material.get_shader_parameter("cut")
	var low: Variant = material.get_shader_parameter("low")
	if cut != null and low != null:
		cut = Vector3(minf((cut as Vector3).x, (low as Vector2).x), minf((cut as Vector3).y, (low as Vector2).y), (cut as Vector3).z)
	var wide: float = box.size.dot(along.abs())
	var spill := Vector2.ZERO
	for beside: int in range(-12, 13):
		for high: float in [1.7, 6.0, 12.0]:
			var eye: Vector3 = -normal * 4.0 + along * (dark.position.dot(along) + beside * 0.5) + Vector3.UP * high
			for column: int in 21:
				for row: int in 41:
					var spot: Vector3 = dark.position + box.get_center() + along * wide * (column / 20.0 - 0.5) + Vector3.UP * box.size.y * (row / 40.0 - 0.5)
					var hit: Vector3 = eye + (spot - eye) * (-eye.dot(normal) / (spot - eye).dot(normal))
					var across: float = absf((hit - dark.position).dot(along))
					if cut != null and (across > (cut as Vector3).x or hit.y - dark.position.y > (cut as Vector3).y):
						continue
					spill.y = maxf(spill.y, across - opening.y)
					if wall > 0.0:
						spill.x = maxf(spill.x, hit.y - wall)
	return spill

func pulled_before(normal: Vector3, at: Vector3, mesh: PrimitiveMesh, lift: float) -> float:
	var arrays: Array = mesh.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var faces: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var along := Vector3(-normal.z, 0.0, normal.x)
	var before: float = 0.0
	for beside: int in range(-12, 13):
		for high: float in [1.7, 6.0, 12.0]:
			var eye: Vector3 = -normal * 4.0 + along * (at.dot(along) + beside * 0.5) + Vector3.UP * high
			for index: int in points.size():
				var spot: Vector3 = at + points[index]
				var off: float = faces[index].dot(spot - eye)
				if off < -lift:
					spot = eye + (spot - eye) * (1.0 + lift / off)
				before = maxf(before, -spot.dot(normal))
	return before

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

func shells_keep(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var kept: int = 0
	var gained: Array[String] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		var shells: Array = range(4).filter(func(side: int) -> bool: return SidePieces.drawer_of(catalogue, id, side) == "shell")
		if shells.is_empty():
			continue
		var steps: Array = MapRoomView.steps_of(catalogue, overlay, id, layout.realised(id), BakedRooms.flag(catalogue, id, "aloft"))[0]
		for side: int in shells:
			var panels: int = (MapRoomView.level_step(catalogue, id, side).get("blind", []) as Array).size() + (steps[side].get("blind", []) as Array).size()
			if panels == 0:
				continue
			if BakedRooms.sky(catalogue, id) == BakedRooms.UNDERGROUND and not MapRoomView.looks_out(catalogue, id, side):
				kept += 1
			else:
				gained.append("%s %s" % [id, Grid.SIDES[side]])
	print("shell sides with a dark panel: %d underground, %d others: %s" % [kept, gained.size(), ", ".join(gained)])
	check(kept > 0 and gained.is_empty(), "no shell side under the sky or looking out gets a dark panel (%d do, %d underground keep theirs): %s" % [gained.size(), kept, ", ".join(gained.slice(0, 30))])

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
		var across: float = at.dot(along) * view.scale.dot(along)
		if deep > framed and deep < maxf(1.0, framed + RoomFaces.BLIND_THICK) and absf(across - opening.x) < 0.5:
			return true
	return false

func room_behind(catalogue: MapCatalogue, room: String, side: int, high: float) -> bool:
	for other: String in catalogue.layout.beside(room, side):
		var step: Dictionary = catalogue.layout.ground.across(room, side)
		var ramped: bool = bool(step.get("joined", false)) and str(step.get("room", "")) == other
		if catalogue.drawn(other) and (ramped or absf(catalogue.layout.ground.floor_gap(other, room)) < high):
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
	var climbed: Dictionary = step_at(catalogue, overlay, "5426", Grid.SIDES.find("east"))
	check((climbed.get("openings", []) as Array).size() == 1, "a stair without a door to the room beside opens the face it climbs: %s" % [climbed])
	sloped_doorway("104156:east|104157:west")
	for door: Array in [["38009", 0]]:
		var doored: Dictionary = step_at(catalogue, overlay, str(door[0]), int(door[1]))
		check(float(doored.get("rise", 0.0)) > 0.5 and doored.has("openings"), "a way with a door that nothing hides opens its face, room %s: %s" % [door[0], doored])

func crossing_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var side: int = Grid.SIDES.find("north")
	var back: int = Grid.SIDES.find("south")
	var own: Array = step_at(catalogue, overlay, "37927", side).get("openings", [])
	check(own.size() == 1, "the sunk room's way north has one doorway: %s" % [own])
	if own.size() != 1:
		return
	var doorway: Vector3 = own[0]
	var middle: float = layout.rect_of("37927").get_center().x * Grid.SIZE + doorway.x
	var spanned: float = 0.0
	for over: String in ["37922", "37921"]:
		var step: Dictionary = step_at(catalogue, overlay, over, back)
		var rect: Rect2 = layout.rect_of(over)
		var centre: float = rect.get_center().x * Grid.SIZE
		var from: float = maxf(middle - doorway.y - centre, -rect.size.x * Grid.SIZE / 2.0)
		var to: float = minf(middle + doorway.y - centre, rect.size.x * Grid.SIZE / 2.0)
		check(bool(step.get("face", false)) and to > from, "the side of room %s crosses over the doorway: %s" % [over, step])
		if not bool(step.get("face", false)) or to <= from:
			continue
		spanned += to - from
		var rows: FaceRows = RoomFaces.face_rows(FaceInput.new(), back, FaceInput.NORMALS[back] * Grid.SIZE / 2,
			{"rise": step["rise"], "ground": step["ground"], "face": true, "openings": step.get("openings", [] as Array[Vector3])})
		var sill: float = layout.ground.floor_gap("37927", over)
		var walled: Array[Vector2] = []
		for along: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
			for high: float in [0.3, doorway.z * 0.5, doorway.z - 0.2]:
				var spot := Vector2(lerpf(from, to, along), sill + high)
				if covers(rows, spot):
					walled.append(spot)
		check(rows.drawn() and walled.is_empty(), "no face of room %s stands in the doorway under it: %s" % [over, walled])
	check(is_equal_approx(spanned, doorway.y * 2.0), "the two sides over the doorway span the whole of it: %s of %s" % [spanned, doorway.y * 2.0])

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
		if TypedRead.text(face as Dictionary, "room") == across:
			continue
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
						and TypedRead.dict(WayRecords.side_row(catalogue, str(across), facing), "faces").size() > 1:
					return [id, str(across), facing]
	return []

func faces_built(catalogue: MapCatalogue) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var built: Array[Array] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id) or layout.ground.surfaced(id):
			continue
		var steps: Array[Dictionary] = MapRoomView.steps_across(catalogue, id, layout.realised(id))
		for side: int in range(steps.size()):
			if bool(steps[side].get("face", false)):
				built.append([id, side, steps[side]])
	return built

func cutting(catalogue: MapCatalogue, id: String, side: int, step: Dictionary) -> Array[Vector3]:
	var half: float = catalogue.layout.rect_of(id).size[0 if side % 2 == 1 else 1] * Grid.SIZE / 2.0
	var bottom: float = minf(0.0, float(step["rise"]))
	return MapRoomView.step_openings(catalogue, id, side, step).filter(func(opening: Vector3) -> bool:
		return absf(opening.x) - opening.y < half - 0.05 and opening.z > bottom + 0.05)

func without_unshown(catalogue: MapCatalogue, rows: Dictionary, seen: bool) -> Dictionary:
	var stripped: Dictionary = rows.duplicate(true)
	for key: String in stripped:
		for face: Dictionary in TypedRead.dict(stripped[key], "faces").values():
			var unshown: bool = HouseDoor.kept_from(catalogue, rows[key], TypedRead.text(face, "room")) if seen else DiscoveryPolicy.row_conceals(rows[key])
			if unshown:
				face.erase("window")
	return stripped

func unfound_stay_shut(catalogue: MapCatalogue) -> void:
	var records: WayRecords = WayRecords.of(catalogue)
	var rows: Dictionary = records.side_rows
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var built: Array[Array] = faces_built(catalogue)
	for seen: bool in [false, true]:
		policy.configure(catalogue, {}, true)
		if seen:
			for id: String in catalogue.layout.room_table.ids():
				policy.visit(id)
		var stripped: Dictionary = without_unshown(catalogue, rows, seen)
		var leaking: Array[String] = []
		for face: Array in built:
			var drawn: Array[Vector3] = cutting(catalogue, face[0], face[1], face[2])
			if drawn.is_empty():
				continue
			records.side_rows = stripped
			var shown: Array[Vector3] = cutting(catalogue, face[0], face[1], face[2])
			records.side_rows = rows
			if drawn != shown:
				leaking.append("%s %s" % [face[0], Grid.SIDES[face[1]]])
		var state: String = "every room visited" if seen else "nothing visited"
		print("faces opened by an unfound way, %s: %d of %d: %s" % [state, leaking.size(), built.size(), ", ".join(leaking)])
		check(leaking.is_empty(), "no unfound way opens a face, %s (%d of %d): %s" % [state, leaking.size(), built.size(), ", ".join(leaking)])
	policy.configure(catalogue, {}, false)

func leaves_in_walls(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var standing: int = 0
	var secret: int = 0
	var walled: Array[String] = []
	for wall: Array in faces_built(catalogue):
		var id: String = wall[0]
		var side: int = wall[1]
		var step: Dictionary = wall[2]
		var cut: Array[Vector3] = cutting(catalogue, id, side, step)
		var half: float = layout.rect_of(id).size[0 if side % 2 == 1 else 1] * Grid.SIZE / 2.0
		var owners: Array = MapRoomView.step_neighbours(catalogue, id, side, step).filter(func(other: Variant) -> bool:
			return not str(other).is_empty() and MapRoomView.abuts(layout, id, side, str(other)))
		owners.append(id)
		for owner: String in owners:
			var facing: int = side if owner == id else (side + 2) % 4
			var floor_at: float = 0.0 if owner == id else layout.ground.floor_gap(owner, id)
			for pair: Variant in WayRecords.sides_of(catalogue, owner):
				var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
				var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
				var window: Dictionary = TypedRead.dict(face, "window")
				var leaf: String = TypedRead.text(TypedRead.dict(row, "leaf"), "kind")
				if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != facing or not window.has("at") or not window.has("width") \
						or not TypedRead.flag(face, "exit") or not WayRecords.shuts(row) or leaf in ["", "none"]:
					continue
				var centre: float = MapRoomView.opening_centre(layout, pieces, ways, id, owner, side, window)
				var low: float = maxf(floor_at, minf(0.0, float(step["rise"])))
				var high: float = minf(floor_at + float(window.get("height", 0.0)), maxf(0.0, float(step["rise"])))
				if absf(centre) >= half or high - low <= 0.05:
					continue
				standing += 1
				secret += int(DiscoveryPolicy.row_conceals(row))
				if not cut.any(func(opening: Vector3) -> bool: return absf(opening.x - centre) < 0.05 and opening.z >= high - 0.05):
					walled.append("%s %s (rise %.2f): %s %s (floor %.2f) to %s, %s by %s%s" % [id, Grid.SIDES[side], float(step["rise"]), owner, str(face.get("dir", "")), floor_at,
						str(face.get("far", "")), leaf, TypedRead.text(row, "drawer"), ", hidden" if DiscoveryPolicy.row_conceals(row) else ""])
	print("door leaves standing in a face: %d, of them on a hidden way: %d, behind a face without an opening: %d: %s" % [standing, secret, walled.size(), "; ".join(walled)])
	check(standing > 0, "no door leaf in a face was looked at")
	check(walled.is_empty(), "every found door leaf that stands in a face has its opening (%d of %d): %s" % [walled.size(), standing, "; ".join(walled)])

func ways_under(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var looked: int = 0
	var walled: Array[String] = []
	for wall: Array in faces_built(catalogue):
		var id: String = wall[0]
		var side: int = wall[1]
		var step: Dictionary = wall[2]
		if float(step["rise"]) <= MapRoomView.OPENING_SLACK:
			continue
		var cut: Array[Vector3] = cutting(catalogue, id, side, step)
		var half: float = layout.rect_of(id).size[0 if side % 2 == 1 else 1] * Grid.SIZE / 2.0
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var window: Dictionary = TypedRead.dict(face, "window")
			var far: String = str(face.get("far", ""))
			if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not window.has("width") \
					or not TypedRead.flag(face, "exit") or HouseDoor.kept_from(catalogue, row, id) or not layout.room_table.has(far) or layout.frame_of(far) != layout.frame_of(id):
				continue
			var under: bool = layout.edge_cells(id, side).any(func(cell: Vector3i) -> bool:
				return layout.rooms_at(layout.frame_of(id), cell).any(func(over: String) -> bool:
					return over != far and MapRoomView.stands_above(layout, over, id) and MapRoomView.stands_above(layout, over, far) \
						and RectIndex.rects_overlap(layout.rect_of(over), layout.rect_of(far))))
			var centre: float = MapRoomView.opening_centre(layout, pieces, ways, id, id, side, window)
			if not under or absf(centre) >= half:
				continue
			looked += 1
			if not cut.any(func(opening: Vector3) -> bool: return absf(opening.x - centre) < 0.05):
				walled.append("%s %s to %s" % [id, Grid.SIDES[side], far])
	print("ways that pass under a raised room across the side: %d, walled off: %d: %s" % [looked, walled.size(), ", ".join(walled)])
	check(looked > 0, "no way under a raised room was looked at")
	check(walled.is_empty(), "a way that passes under a raised room has its opening in the step up to that room (%d of %d): %s" % [walled.size(), looked, ", ".join(walled)])

func lintel_at(openings: Array[Vector3], along: float, low: float, high: float) -> float:
	var lintel: float = low
	for opening: Vector3 in openings:
		if absf(along - opening.x) < opening.y:
			lintel = maxf(lintel, minf(opening.z, high))
	return lintel

func shared_walls(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var faces: Dictionary = {}
	for face: Array in faces_built(catalogue):
		faces["%s %d" % [face[0], face[1]]] = face
	var walls: int = 0
	var differing: Array[String] = []
	var holed: Array[String] = []
	for face: Array in faces.values():
		var id: String = face[0]
		var side: int = face[1]
		if side > 1:
			continue
		var axis: int = 0 if side % 2 == 1 else 1
		var turn: float = 1.0 if axis == 0 else -1.0
		for across: Variant in MapRoomView.step_neighbours(catalogue, id, side, face[2]):
			var other: String = "%s %d" % [across, (side + 2) % 4]
			if not faces.has(other) or not MapRoomView.abuts(layout, id, side, str(across)):
				continue
			walls += 1
			var mine: Rect2 = layout.rect_of(id)
			var theirs: Rect2 = layout.rect_of(str(across))
			var gap: float = layout.ground.floor_gap(str(across), id)
			var first: Array[Vector3] = []
			for opening: Vector3 in cutting(catalogue, id, side, face[2]):
				first.append(Vector3(opening.x + turn * mine.get_center()[axis] * Grid.SIZE, opening.y, opening.z))
			var second: Array[Vector3] = []
			for opening: Vector3 in cutting(catalogue, str(across), (side + 2) % 4, faces[other][2]):
				second.append(Vector3(opening.x + turn * theirs.get_center()[axis] * Grid.SIZE, opening.y, opening.z + gap))
			if not first.is_empty() or not second.is_empty():
				holed.append("%s/%s side %d gap %.1f" % [id, across, side, gap])
			var from: float = maxf(mine.position[axis], theirs.position[axis]) * Grid.SIZE
			var to: float = minf(mine.end[axis], theirs.end[axis]) * Grid.SIZE
			var along: float = from + 0.05
			while along < to:
				var at: float = turn * along
				var one: float = lintel_at(first, at, minf(0.0, gap), maxf(0.0, gap))
				var two: float = lintel_at(second, at, minf(0.0, gap), maxf(0.0, gap))
				if absf(one - two) > 0.05:
					differing.append("%s/%s side %d gap %.1f at %.1f: %.1f against %.1f" % [id, across, side, gap, at, one, two])
					break
				along += 0.1
	print("shared walls built by both rooms with an opening: %d: %s" % [holed.size(), "; ".join(holed)])
	print("shared walls built by both rooms: %d, drawn differently: %d: %s" % [walls, differing.size(), "; ".join(differing)])
	check(walls > 0, "no wall that both rooms build was looked at")
	check(differing.is_empty(), "both rooms draw their shared wall with the same openings (%d of %d): %s" % [differing.size(), walls, "; ".join(differing)])

func step_at(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	return MapRoomView.steps_of(catalogue, overlay, id, catalogue.layout.realised(id), false)[0][side]

## A pavilion on a baked slope has no step face; its doorway must still be on the side.
func sloped_doorway(key: String) -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://data/world/edges.json.gz")
	var world: Dictionary = JSON.parse_string(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	var sides: Array = (world["edges"] as Array).filter(func(edge: Dictionary) -> bool: return edge.get("key", "") == key)
	check(sides.size() == 1 and sides[0]["door"] != null and str((sides[0]["doorway"] as Dictionary).get("file", "")) != "",
		"the sloped room's door keeps its doorway, side %s" % key)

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
		var row: Dictionary = TypedRead.dict(rows, str(pair[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not window.has("width") or not HouseDoor.kept_from(catalogue, row, id):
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

func in_cave(catalogue: MapCatalogue, id: String, side: int) -> bool:
	return BakedRooms.flag(catalogue, id, "cave") or Array(catalogue.known_targets(id, Grid.SIDES[side])).any(func(far: Variant) -> bool:
		return BakedRooms.flag(catalogue, str(far), "cave"))

func passages(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var found: Array[Array] = into_another_space(catalogue)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var flat: Array[String] = []
	var caves: Array[String] = []
	var built: int = 0
	var first: Array = []
	policy.configure(catalogue, {}, true)
	var concealed: Array[Array] = found.filter(func(way: Array) -> bool: return WayRecords.side_concealed(catalogue, way[0], Grid.SIDES[way[1]]))
	policy.configure(catalogue, {}, false)
	for way: Array in found:
		if concealed.has(way):
			continue
		var step: Dictionary = MapRoomView.level_step(catalogue, way[0], way[1])
		var blind: Array = step.get("blind", [])
		var passage: Array = step.get("passage", [])
		if blind.is_empty():
			continue
		if in_cave(catalogue, way[0], way[1]):
			if not passage.is_empty():
				caves.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
			continue
		built += 1
		if passage.size() < blind.size():
			flat.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
		elif first.is_empty():
			first = way
	check(built > 0 and flat.is_empty(), "an open way between built spaces shows a passage behind it (%d of %d flat): %s" % [flat.size(), built, ", ".join(flat.slice(0, 30))])
	check(caves.is_empty(), "a cave's way keeps its flat dark: %s" % ", ".join(caves.slice(0, 30)))
	var shown: int = 0
	var behind: int = 0
	if not first.is_empty():
		var window := MapWindow.new()
		window.radius = 1
		root.add_child(window)
		window.configure(catalogue, overlay, first[0])
		window.build_all_pending()
		window.update_boundaries()
		for node: Node in window.find_children("*", "MeshInstance3D", true, false):
			var dark := node as MeshInstance3D
			if dark.has_meta(RoomFaces.BLIND) and dark.material_override is ShaderMaterial \
					and int((dark.material_override as ShaderMaterial).get_shader_parameter("shape")) == 5:
				shown += 1
				if drawn_both_sides(dark):
					behind += 1
		window.free()
	check(shown > 0, "the passage is drawn on the way's panel")
	check(behind == 0, "a passage is seen only from the room's side of its way (%d of %d are not)" % [behind, shown])
	policy.configure(catalogue, {}, true)
	var told: Array[String] = []
	var opened: Array[String] = []
	for way: Array in concealed:
		var shut: Dictionary = MapRoomView.level_step(catalogue, way[0], way[1])
		if (shut.get("passage", []) as Array).size() > plain_ways(catalogue, way[0], way[1]):
			told.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
		policy.learn(way[0], Grid.SIDES[way[1]])
		if not (MapRoomView.level_step(catalogue, way[0], way[1]).get("passage", []) as Array).is_empty():
			opened.append("%s %s" % [way[0], Grid.SIDES[way[1]]])
	policy.configure(catalogue, {}, false)
	check(told.is_empty() and not opened.is_empty(), "an unfound way shows no passage, only once found does it (%d told, %d found of %d): %s" % [told.size(), opened.size(), concealed.size(), ", ".join(told)])
	print("PASSAGE built=%d first=%s opened=%s" % [built, str(first), ", ".join(opened)])

func stair_heads() -> void:
	var side: int = 0
	var plane: Vector3 = FaceInput.NORMALS[side] * Grid.SIZE / 2
	var step: Dictionary = {"rise": -RISE, "ground": -RISE, "face": true, "ledge": true}
	var bare: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, plane, step)
	check(over_stair(bare) > 0, "without a stair the crest runs along the whole face")
	step["stairs"] = [Vector3(0.0, HALF, 0.0)] as Array[Vector3]
	var stair: FaceRows = RoomFaces.face_rows(FaceInput.new(), side, plane, step)
	check(over_stair(stair) == 0, "no crest stands at the head of a stair: %d points" % over_stair(stair))
	check((stair.rocks[3] as Array).size() == 1, "the loose rocks are told of the stair")
	var kept: Array[Vector3] = [Vector3(-HALF, HALF, 0.0)]
	check(FaceDressing.on_stair(kept, 2.0, 1.0) and not FaceDressing.on_stair(kept, 2.5, 1.0), "a rock keeps its own half width clear of a stair")

func over_stair(rows: FaceRows) -> int:
	var found: int = 0
	for point: Vector3 in rows.arrays[Mesh.ARRAY_VERTEX]:
		if absf(point.z) < 1.1 and point.y > 0.01:
			found += 1
	return found
