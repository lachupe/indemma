# tier: fast
extends "res://tests/test_support.gd"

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
	var st: Dictionary = {"rise": RISE, "ground": RISE, "face": true, "openings": openings}
	var g: Array = RoomFaces.face_grounds(FaceInput.new(), side, plane, st, RISE)
	print("DBG own ", g[0], " theirs ", g[1], " pts ", g[2], " breaks ", g[5], " cliff ", g[4], " look ", RoomFaces.face_look(st, 5.0), " opened ", RoomFaces.face_openings(st, plane, Vector3(1, 0, 0)))
	check(opened.drawn(), "the face still stands beside and over the opening")
	check(within(opened, false) == 0, "no face stands in an opening under its lintel: %d points" % within(opened, false))
	check(within(opened, true) > 0, "the face stands over the lintel")
	check(beside(opened) > 0, "the face stands beside the opening")
	end_test(0)

func within(rows: FaceRows, high: bool) -> int:
	var count: int = 0
	for point: Vector3 in rows.arrays[Mesh.ARRAY_VERTEX]:
		if absf(point.x - CENTRE) < HALF - 0.1 and (point.y >= LINTEL - 0.001) == high:
			count += 1
			if not high:
				print("DBG ", point)
	return count

func beside(rows: FaceRows) -> int:
	var count: int = 0
	for point: Vector3 in rows.arrays[Mesh.ARRAY_VERTEX]:
		if absf(point.x - CENTRE) > HALF + 0.1:
			count += 1
	return count
