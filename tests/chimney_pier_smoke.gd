# tier: fast
extends "res://tests/test_support.gd"

const PILLAR: Dictionary = {"at": [-4.5, 1.25], "radius": 5.0, "sides": 16, "recess": 0.1, "foot": -3.0, "top": 6.0, "course": 0.6,
	"colours": ["6f6c66", "67645f", "75716a"]}
const LOW: String = "1"
const LANDING: String = "2"
const BESIDE: String = "3"
const AXIS: String = "4"
const PLAIN: String = "5"
const CLOSE: float = 0.01

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for turn: float in [0.0, 37.0, 90.0, 180.0, 270.0]:
		for scale: float in [1.0, 1.5]:
			for sink: float in [0.0, 0.4]:
				check_place({"at": [3.25, -1.5], "turn": turn, "scale": scale, "sink": sink})
	for floor_y: float in [20.0, 24.6]:
		check_column(floor_y)
	check_cliffs()
	check_levels()
	print("Chimney pier smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func core_for(row: Dictionary) -> Dictionary:
	return ChimneyLevels.core_from(row, PILLAR, Vector3i.ZERO, 20.0)

func parts_of(pier: Node3D) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	parts.assign(pier.get_children())
	return parts

func check_place(row: Dictionary) -> void:
	var what: String = "turned %s, scaled %s, sunk %s" % [row["turn"], row["scale"], row["sink"]]
	var model: Transform3D = GemLeaves.floor_spot(row)
	var at: Array = PILLAR["at"]
	var middle := Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))
	var pier: Node3D = ChimneyPier.build(core_for(row), 20.0, Vector3i.ZERO)
	var apart: Vector3 = pier.position - Vector3.UP * 20.0 - model * middle
	check(apart.length() < 0.001, "the pier stands where the model has its own pillar, %s: %s apart" % [what, apart])
	var shape: ArrayMesh = ChimneyPier.mesh(PILLAR, 0, 1, 0.0)
	var wrong: int = 0
	for corner: Vector3 in points_of(shape):
		var in_world: Vector3 = pier.transform * corner - Vector3.UP * 20.0
		var in_model: Vector3 = model.affine_inverse() * in_world - middle
		var angle: float = atan2(in_model.z, in_model.x) / (TAU / 16.0)
		if absf(angle - roundf(angle)) > 0.01 or Vector2(in_model.x, in_model.z).length() > 5.001 or in_model.y > 0.601:
			wrong += 1
	check(wrong == 0, "its corners and size are the model's, %s: %d are not" % [what, wrong])
	pier.free()

func points_of(shape: ArrayMesh) -> PackedVector3Array:
	return shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func check_column(floor_y: float) -> void:
	var pier: Node3D = ChimneyPier.build(core_for({"at": [3.25, -1.5], "turn": 0.0, "scale": 1.0}), floor_y, Vector3i.ZERO)
	var spans: Array[Vector2] = []
	var inward: int = 0
	for part: MeshInstance3D in parts_of(pier):
		var box: AABB = pier.transform * part.transform * part.mesh.get_aabb()
		spans.append(Vector2(box.position.y, box.end.y))
		check(part.material_override != null and part.get_meta("dim") == part.material_override, "every part has the stone it returns to after it was seen through")
		inward += inward_faces(part.mesh as ArrayMesh)
	check(inward == 0, "every face of the pier is turned outward: %d are not" % inward)
	spans.sort()
	var gaps: Array[float] = []
	for k: int in range(1, spans.size()):
		if absf(spans[k].x - spans[k - 1].y) > 0.001:
			gaps.append(spans[k].x)
	check(gaps.is_empty(), "no gap and no overlap in the pier: %s" % [gaps])
	check(spans[0].x <= floor_y - ChimneyShaft.TOWER_UNDER and spans[-1].y >= floor_y + ChimneyShaft.TOWER_OVER,
		"from a floor at %.1f the pier runs from the dark to the dark: %s %s" % [floor_y, spans[0], spans[-1]])
	var widest: float = 0.0
	for corner: Vector3 in points_of(ChimneyPier.mesh(PILLAR, 0, 15, ChimneyPier.INSET)):
		widest = maxf(widest, Vector2(corner.x, corner.z).length())
	check(widest < 5.0 - 0.1, "beside the model's own pillar the pier stands behind its recessed courses: %.2f" % widest)
	pier.free()

func inward_faces(shape: ArrayMesh) -> int:
	var arrays: Array = shape.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var wrong: int = 0
	for i: int in range(0, points.size(), 3):
		var across: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i])
		var out := Vector3(points[i].x, 0.0, points[i].z)
		if across.dot(normals[i]) >= 0.0 or (absf(normals[i].y) < 0.5 and out.dot(normals[i]) <= 0.0):
			wrong += 1
	return wrong

func check_cliffs() -> void:
	for middle: float in [0.0, 118.0, 119.5, 119.75, -3.25]:
		for side: int in [-1, 1]:
			var edge: float = -INF
			for cell: int in range(floori(middle) - 4, ceili(middle) + 5):
				if absf(cell - middle) <= ChimneyLevels.REACH:
					edge = maxf(edge, side * (cell - middle) + 0.5)
			var out: float = ChimneyDepths.face_out(Vector2(middle, 0.0), side)
			check(absf(edge - out - ChimneyDepths.FACE_IN) < CLOSE, "the cliff stands just inside the shaft's wall at %s, side %d: %.2f of %.2f" % [middle, side, out, edge])

func check_levels() -> void:
	var map := made_up_catalogue({LOW: {}, LANDING: {"cell": Vector3i(0, 0, 1)}, BESIDE: {"cell": Vector3i(2, 0, 0)},
		AXIS: {"cell": Vector3i(30, 3, 0)}, PLAIN: {"cell": Vector3i(31, 0, 5)}})
	map.layout.take_grounds({LOW: {"f": 0.0}, LANDING: {"f": 0.0}, BESIDE: {"f": 0.0}, AXIS: {"f": 0.0}, PLAIN: {"f": 0.0}})
	map.room_table.set_server(AXIS, ChimneyLevels.AXIS_ROOM)
	map.room_table.set_server(LOW, "6868746")
	map.room_table.set_server(LANDING, "9631024")
	map.room_table.set_server(PLAIN, "4419893")
	var levels: Array[Dictionary] = ChimneyLevels.levels(map)
	check_eq(levels.size(), 3, "the made-up Chimney has three levels")
	for level: Dictionary in levels:
		check(not level.has("core") and level["middle"] == Vector2(30.0, 0.0), "without the model %s keeps the tower's one point: %s" % [level["name"], level["middle"]])
		check_eq(ChimneyLevels.storeys_of(level).size(), 1, "and looks at its own storey alone")
	var core: Dictionary = core_for({"at": [3.25, -1.5], "turn": 0.0, "scale": 1.0})
	var above: Dictionary = {"frame": MapLayout.WORLD, "storey": 1, "middle": Vector2.ZERO, "floor": 24.6}
	check(ChimneyDepths.cuts_of(map, above, Vector2.ZERO, 1).is_empty(), "a room a storey below leaves another level's cliff whole")
	above["core"] = core
	check_eq(ChimneyLevels.storeys_of(above), [1, 0] as Array[int], "a level on the pier looks at the pier's storey too")
	check_eq(ChimneyDepths.cuts_of(map, above, Vector2.ZERO, 1).size(), 1, "and its cliff opens where the crossing below meets it")
	check(ChimneyDepths.cuts_of(map, above, Vector2.ZERO, -1).is_empty(), "but not on the side without a room")
