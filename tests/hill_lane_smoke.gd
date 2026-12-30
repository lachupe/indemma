# tier: fast
extends "res://tests/test_support.gd"

const WIDTH: float = 3.2
const RISE: float = 0.15

var failed: bool = false

func ground(at: Vector3) -> float:
	return at.z * -RISE

func run() -> void:
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i: int in range(6):
		var middle := Vector3(sin(i * 0.4), 0.0, -float(i))
		var west := middle + Vector3.LEFT * WIDTH * 0.5
		var east := middle + Vector3.RIGHT * WIDTH * 0.5
		left.append(Vector3(west.x, ground(west), west.z))
		right.append(Vector3(east.x, ground(east), east.z))
	var stair := PackedVector3Array()
	for i: int in range(5):
		stair.append(Vector3(0.0, i * RISE, 4.0 - i))
	var land := Node3D.new()
	var node: Node3D = HillLaneBuilder.laid(land, [left, right], [stair], WIDTH, Color.WHITE)
	check(node.get_child_count() == 2 and str(node.get_meta("piece")) == "lane", "One lane: a gravel mesh and a stair mesh")
	check(WayMaterial.untextured_under(node).is_empty(), "Both draw with their grain: %s" % [WayMaterial.untextured_under(node)])
	check_gravel(node.get_node("Gravel") as MeshInstance3D)
	check_stairs(node.get_node("Stairs") as MeshInstance3D, stair)
	land.free()
	check_clear()
	check_rows()
	if failed:
		end_test(1)
		return
	print("PASS: a hill lane lies on its ground, its steps rise evenly and its floor is kept clear")
	end_test(0)

func check_gravel(shown: MeshInstance3D) -> void:
	var arrays: Array = GpuReadback.arrays(shown.mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var top: int = 0
	for i: int in points.size():
		if normals[i].y > 0.5:
			top += 1
			var over: float = points[i].y - ground(points[i])
			check(over > 0.0 and over < 0.1, "Gravel lies just over the ground: %.3f" % over)
		else:
			check(absf(normals[i].y) < 0.2, "The verges stand upright: %s" % normals[i])
	check(top == 30, "Every station's floor faces up: %d corners" % top)

func check_stairs(shown: MeshInstance3D, stair: PackedVector3Array) -> void:
	var arrays: Array = GpuReadback.arrays(shown.mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tops: Dictionary[float, bool] = {}
	var widest: float = 0.0
	for point: Vector3 in points:
		widest = maxf(widest, absf(point.x))
		if absf(point.x) < WIDTH * 0.5 - 0.01 or absf(absf(point.x) - WIDTH * 0.5) < 0.001 and point.y <= stair[-1].y + 0.07:
			tops[snappedf(point.y, 0.001)] = true
	check(absf(widest - (WIDTH * 0.5 + WayShape.lane_edge())) < 0.01, "The kerbs stand outside the clear walk: %.2f" % widest)
	for i: int in range(1, stair.size()):
		var wanted: float = snappedf(stair[i].y + SurfaceRank.offset(SurfaceRank.Layer.TRACK), 0.001)
		check(tops.has(wanted), "Tread %d ends level with the ground above it: %.3f in %s" % [i, wanted, tops.keys()])

func check_clear() -> void:
	var kept: Array[Rect2] = RoomSpots.route_kept({"ground_route": PackedVector3Array([Vector3.ZERO, Vector3.RIGHT]),
		"lane_kept": [[-2.0, -8.0, 4.0, 3.0]]})
	check(kept.size() == 1 and kept[0] == Rect2(-2.0, -8.0, 4.0, 3.0), "The lane's own floor is kept clear: %s" % [kept])

func check_rows() -> void:
	var course: Dictionary = {"points": [[0.0, 0.0], [0.5, 1.0], [0.0, 2.0]], "width": 3.2, "stairs": [0.0]}
	check(OverlaySchema.valid_value("path_course", {"up": course, "east": "straight"}), "A course up a hill is read")
	for change: Dictionary in [{"points": [[0.0, 0.0]]}, {"points": [[0.0, 0.0], [0.0, 0.0]]}, {"width": 0.5}, {"width": "wide"},
			{"stairs": [2.0]}, {"stairs": [1.0, 0.0]}, {"stairs": [0.5]}, {"stairs": [-1.0]}, {"heights": [1.0]}]:
		var wrong: Dictionary = course.duplicate(true)
		wrong.merge(change, true)
		check(not OverlaySchema.valid_value("path_course", {"up": wrong}), "Refused: %s" % change)
	for value: Dictionary in [{"down": course}, {"up": "straight"}, {"up": [[0.0, 1.0]]}, {"north": course}, {"up": {}}]:
		check(not OverlaySchema.valid_value("path_course", value), "Refused: %s" % value)
