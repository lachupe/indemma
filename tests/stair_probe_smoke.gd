# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const SightSurface := preload("res://tools/lib/sight_surface.gd")
const CASES: Array[Array] = [["5424", "5400", false], ["5425", "5424", true], ["5426", "5425", true], ["95853", "95860", true]]

var app: MapExplorer
var shapes: Dictionary[Mesh, Array] = {}

func _initialize() -> void:
	call_deferred("run")

func shift(map: MapCatalogue, lo: String, hi: String) -> void:
	var file: WayRecords = WayRecords.of(map)
	for pair: Array in [[lo, "up"], [hi, "down"]]:
		var record: Dictionary = file.rooms[pair[0]][pair[1]]
		var place: Dictionary = (JSON.to_native(record["place"]) as Dictionary).duplicate(true)
		var way: Dictionary = place["ground_way"]
		var a: Vector3 = way["a"]
		var b: Vector3 = way["b"]
		var up: Vector3 = (b - a) if b.y > a.y else (a - b)
		up.y = 0.0
		var move: Vector3 = up.normalized() * 3.0
		way["a"] = a + move
		way["b"] = b + move
		var line := PackedVector3Array()
		for k: int in range(13):
			line.append((a + move).lerp(b + move, k / 12.0))
		way["profile"] = line
		record["place"] = JSON.from_native(place)
	file._anchors.clear()

func run() -> void:
	var map_path: String = real_map_path()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var map: MapCatalogue = app.catalogue
	DiscoveryPolicy.of(map).configure(map, {}, false)
	for case: Array in CASES:
		if case[2] and false:
			shift(map, case[0], case[1])
	for case: Array in CASES:
		for low: bool in [true, false]:
			await look(map, case[0], case[1], low)
	end_test(0)

func look(map: MapCatalogue, lo: String, hi: String, low: bool) -> void:
	app.navigator.confirm_room(lo if low else hi, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	app.camera_controller.set_first_person(true)
	await create_timer(1.5).timeout
	var way: Dictionary = RoomAnchors.placed_ways(map, lo, ["up"])["up"]["ground_way"]
	var points: PackedVector3Array = way["profile"]
	if points[0].y > points[-1].y:
		points.reverse()
	var off: Vector3 = RectIndex.units(app.window.origin)
	var foot: Vector3 = points[0] - off
	var head: Vector3 = points[-1] - off
	var out := Vector3(head.x - foot.x, 0.0, head.z - foot.z).normalized()
	var across := Vector3(-out.z, 0.0, out.x)
	print("\nCASE ", lo, " ", hi, " from ", "below" if low else "above", " foot ", foot, " head ", head, " frames ", map.layout.frame_of(lo), " ", map.layout.frame_of(hi),
		" drawn ", map.drawn(hi), " wells ", LandHoles.room_well(map, hi, map.layout.storey_of(hi), app.window.origin), " origin ", app.window.origin, " storey ", map.layout.storey_of(hi), " owns ", TileStore.of(map).owns(hi), " views ", app.window.views.keys())
	var pieces: Array[GeometryInstance3D] = []
	var box := AABB(foot - Vector3.ONE * 24.0, Vector3.ONE * 48.0).merge(AABB(head - Vector3.ONE * 24.0, Vector3.ONE * 48.0))
	for node: Node in app.find_children("*", "GeometryInstance3D", true, false):
		var piece := node as GeometryInstance3D
		if piece.is_visible_in_tree() and not app.actor.is_ancestor_of(piece) and (piece.global_transform * piece.get_aabb()).intersects(box):
			pieces.append(piece)
	print("  pieces ", pieces.size())
	if low:
		var eye: Vector3 = foot - out * 5.0 + Vector3.UP * 1.65
		for high: float in [0.1, 0.8, 1.6, 2.4, 3.1]:
			for aside: float in [-1.6, 0.0, 1.6]:
				report(pieces, eye, foot + across * aside + Vector3.UP * high, "low h %.1f a %.1f" % [high, aside], foot, out)
	else:
		var eye: Vector3 = head + out * 5.0 + Vector3.UP * 1.65
		for along: float in [0.5, 2.0, 4.0, 5.5]:
			for aside: float in [-2.4, -1.6, 0.0, 1.6, 2.4]:
				report(pieces, eye, foot + out * along + across * aside + Vector3.UP * 0.05 + Vector3.UP * (head.y - foot.y) * 0.5, "high l %.1f a %.1f" % [along, aside], foot, out)

func report(pieces: Array[GeometryInstance3D], eye: Vector3, at: Vector3, named: String, foot: Vector3, out: Vector3) -> void:
	var to: Vector3 = eye + (at - eye).normalized() * 40.0
	var hits: Array[Dictionary] = []
	for piece: GeometryInstance3D in pieces:
		var mesh: Mesh = (piece as MeshInstance3D).mesh if piece is MeshInstance3D else ((piece as MultiMeshInstance3D).multimesh.mesh if piece is MultiMeshInstance3D and (piece as MultiMeshInstance3D).multimesh != null else null)
		if mesh == null:
			continue
		if not shapes.has(mesh):
			shapes[mesh] = SightSurface.shapes(mesh)
		var poses: Array[Transform3D] = [piece.global_transform]
		if piece is MultiMeshInstance3D:
			poses.clear()
			for pose: Transform3D in BatchPoses.of(piece as MultiMeshInstance3D):
				poses.append(piece.global_transform * pose)
		var culls := PackedInt32Array()
		for surface: int in mesh.get_surface_count():
			var material: Material = piece.material_override
			if material == null and piece is MeshInstance3D:
				material = (piece as MeshInstance3D).get_active_material(surface)
			if material == null:
				material = mesh.surface_get_material(surface)
			culls.append(SightSurface.cull_of(material) if material != null else 0)
		for pose: Transform3D in poses:
			if not (pose * mesh.get_aabb()).grow(0.01).intersects_segment(eye, to):
				continue
			var typed: Array[TriangleMesh] = []
			typed.assign(shapes[mesh])
			for hit: Dictionary in SightSurface.crossed(typed, culls, pose, eye, to):
				hits.append({"along": hit["along"], "at": hit["at"], "face": hit["face"], "piece": piece, "blind": piece.has_meta(RoomFaces.BLIND)})
				break
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["along"]) < float(b["along"]))
	var said: Array[String] = []
	for hit: Dictionary in hits.slice(0, 5):
		var spot: Vector3 = hit["at"]
		var path: String = str(app.get_path_to(hit["piece"]))
		said.append("%.1f(%s%.1f,%.1f) %s" % [hit["along"], "in" if (spot - foot).dot(out) > 0.0 else "", (spot - foot).dot(out), spot.y - foot.y, "/".join(path.split("/").slice(-4))])
	print("  ", named, " | ", " | ".join(said) if not said.is_empty() else "NOTHING")
