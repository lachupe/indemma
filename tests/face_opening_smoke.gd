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
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if result.error.is_empty():
		real_ways(result.catalogue)
		own_ways(result.catalogue, result.overlay)
		undrawn_way(result.catalogue.layout)
	end_test(0)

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
			if absf(point.x - opening.x) < opening.y - 0.1 and point.y > 0.3:
				held += 1
		check(rows.drawn() and held == 0, "the face stands beside the doorway and not in it: %d points" % held)
	for shut: Array in [["38009", 0], ["104156", 2]]:
		var whole: Dictionary = step_at(catalogue, overlay, str(shut[0]), int(shut[1]))
		check(float(whole.get("rise", 0.0)) > 0.5 and not whole.has("openings"), "a secret way and a way with a door keep their whole face, room %s: %s" % [shut[0], whole])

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
