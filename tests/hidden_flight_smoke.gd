# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

const FLIGHT: String = "res://tests/fixtures/hidden_flight.json"
const NEAR: float = 0.05

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	if not NatureKit.available():
		skip("the nature kit is not installed")
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FLIGHT))
	DiscoveryPolicy.of(app.catalogue).learn(str(kept["room"]), str(kept["direction"]))
	var view := MapRoomView.new()
	view.build_map_room(app.catalogue, app.overlay, str(kept["builder"]))
	root.add_child(view)
	flight_is_the_kept_one(view, kept)
	view.free()
	app.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func flight_is_the_kept_one(view: MapRoomView, kept: Dictionary) -> void:
	var laid: Array[Node] = view.find_children("GroundWay", "Node3D", true, false)
	check_eq(laid.size(), 1, "one flight stands on the hidden way's ground")
	if laid.size() != 1:
		return
	var way := laid[0] as Node3D
	print("drawn on the hidden way: piece %s, model %s" % [way.get_meta("piece", ""), way.get_meta("model", "")])
	check_eq(str(way.get_meta("model", "")), str(kept["model"]), "the flight is the kept stair model")
	var stair := way.find_child("StairModel", true, false) as MeshInstance3D
	if stair == null:
		return
	var direction: String = str(kept["builder_direction"])
	var planned: Dictionary = (view.anchors["exit:" + direction] as Dictionary)["ground_way"]
	var points: PackedVector3Array = WayShape.local_profile(app.catalogue.layout, view.id, planned)
	var first: Vector3 = points[0]
	var last: Vector3 = points[points.size() - 1]
	var foot: Vector3 = first if first.y <= last.y else last
	var head: Vector3 = last if foot == first else first
	check(absf(head.y - foot.y - float(kept["rise"])) < NEAR, "its climb is the kept one (%.3f)" % (head.y - foot.y))
	var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	check(absf(along.length() - float(kept["run"])) < NEAR, "its run is the kept one (%.3f)" % along.length())
	var faces: PackedVector3Array = (way.global_transform.affine_inverse() * stair.global_transform) * stair.mesh.get_faces()
	var rows: Array = kept["treads"]
	var offsets: Array = kept["across"]
	var worst: float = 0.0
	for i: int in range(offsets.size()):
		var row: Array = rows[i]
		var drawn := PackedStringArray()
		for j: int in range(row.size()):
			var at: Vector3 = foot + along * ((j + 0.5) / row.size()) + along.normalized().cross(Vector3.UP) * float(offsets[i])
			var top: float = top_at(faces, at) - foot.y
			drawn.append("%.2f" % top)
			worst = maxf(worst, absf(top - float(row[j])))
		print("treads over the foot's floor, %.2f across: %s" % [float(offsets[i]), " ".join(drawn)])
	print("farthest from the kept treads: %.3f" % worst)
	check(worst < NEAR, "its treads stand at the kept heights (%.3f apart)" % worst)

func top_at(faces: PackedVector3Array, at: Vector3) -> float:
	var top: float = -INF
	var flat := Vector2(at.x, at.z)
	for i: int in range(0, faces.size() - 2, 3):
		var a := Vector2(faces[i].x, faces[i].z)
		var b := Vector2(faces[i + 1].x, faces[i + 1].z)
		var c := Vector2(faces[i + 2].x, faces[i + 2].z)
		var area: float = (b - a).cross(c - a)
		if absf(area) < 0.0000001:
			continue
		var u: float = (b - a).cross(flat - a) / area
		var v: float = (flat - a).cross(c - a) / area
		if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
			top = maxf(top, faces[i].y + (faces[i + 1].y - faces[i].y) * v + (faces[i + 2].y - faces[i].y) * u)
	return top
