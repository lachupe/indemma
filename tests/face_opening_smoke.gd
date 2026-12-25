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
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if result.error.is_empty():
		real_ways(result.catalogue)
	end_test(0)

func real_ways(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var half: Array[Vector3] = MapRoomView.openings_of(catalogue, "37325", 3, "37392")
	check(half.size() == 1, "the half-wide room's way opens the south side of the room above it once: %s" % [half])
	if half.size() == 1:
		var drawn: float = SidePieces.of(BakedEdges.of(catalogue)).way_middle(layout, "37391:south|37392:north", "37392", 1).x - layout.rect_of("37325").get_center().x * Grid.SIZE
		check(is_equal_approx(half[0].x, drawn), "the opening stands where the way's gate is drawn: opening %s, gate %s" % [half[0].x, drawn])
		check(is_equal_approx(half[0].x, 8.0), "the opening is cut at the half-wide room's middle, 8 from the room above: %s" % half[0].x)
	var whole: Array[Vector3] = MapRoomView.openings_of(catalogue, "37326", 2, "37325")
	check(whole.size() == 1 and is_equal_approx(whole[0].x, 0.0), "a way between whole rooms opens at their common middle: %s" % [whole])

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
