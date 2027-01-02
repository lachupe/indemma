# tier: fast
extends "res://tests/test_support.gd"

const FAMILIES: Array[String] = ["rock", "stone", "rubble", "scree", "lip_crag"]
const RATCHET: String = "res://tests/side_rock_faces_ratchet.json"
const WELD: float = 1000.0

func _initialize() -> void: call_deferred("run")

func read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func faces_of(mesh: Mesh) -> Dictionary:
	var points: Dictionary = {}
	var edges: Dictionary = {}
	var volume: float = 0.0
	var inward: int = 0
	var triangles: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if indices.is_empty():
			indices.resize(vertices.size())
			for i: int in range(vertices.size()):
				indices[i] = i
		for t: int in range(0, indices.size() - 2, 3):
			var corner: Array[Vector3] = [vertices[indices[t]], vertices[indices[t + 1]], vertices[indices[t + 2]]]
			var welded: Array[int] = []
			for p: Vector3 in corner:
				var key := Vector3i(roundi(p.x * WELD), roundi(p.y * WELD), roundi(p.z * WELD))
				if not points.has(key):
					points[key] = points.size()
				welded.append(int(points[key]))
			if welded[0] == welded[1] or welded[1] == welded[2] or welded[0] == welded[2]:
				continue
			triangles += 1
			volume += corner[0].dot(corner[1].cross(corner[2])) / 6.0
			var face: Vector3 = (corner[1] - corner[0]).cross(corner[2] - corner[0])
			if not normals.is_empty() and face.length() > 1e-9:
				var along: Vector3 = normals[indices[t]] + normals[indices[t + 1]] + normals[indices[t + 2]]
				if face.dot(along) > 0.0:
					inward += 1
			for k: int in range(3):
				var edge := Vector2i(mini(welded[k], welded[(k + 1) % 3]), maxi(welded[k], welded[(k + 1) % 3]))
				edges[edge] = int(edges.get(edge, 0)) + 1
	var open: int = 0
	for edge: Vector2i in edges:
		if int(edges[edge]) != 2:
			open += 1
	return {"open": open, "outward": -volume, "inward": inward, "triangles": triangles}

func streaks_of(key: String) -> Array:
	var mesh: Mesh = SideDraw.piece_mesh(key)
	return range(mesh.get_surface_count()).map(func(surface: int) -> float:
		var look := mesh.surface_get_material(surface) as ShaderMaterial
		return TypedRead.num_of(look.get_shader_parameter("streaks") if look != null else null, 0.0))

func check_streaks(families: Dictionary) -> void:
	for family: String in families:
		var streaked: int = TypedRead.int_of(TypedRead.dict(families, family), "streaked", -1)
		if streaked < 0:
			continue
		for variant: int in range(SideDraw.models_of(family).size()):
			var worn: Array = streaks_of(SideDraw.drawn_of(family, variant))
			check(not worn.is_empty() and worn.all(func(much: float) -> bool: return (much > 0.0) == (variant == streaked)),
				"%s variant %d wears streaks only where it is the streaked one: %s" % [family, variant, worn])
	var plain := SideDraw.piece_mesh(SideDraw.drawn_of("lip_crag", 0)).surface_get_material(0) as ShaderMaterial
	var cut: ShaderMaterial = Palette.cut(Palette.streaked(plain), 1.0)
	check(TypedRead.num_of(cut.get_shader_parameter("streaks"), 0.0) > 0.0, "a streaked rock cut for the camera keeps its streaks")

func run() -> void:
	var families: Dictionary = read_json("res://data/props/side_families.json").get("families", {})
	var ratchet: Dictionary = read_json(RATCHET)
	check_streaks(families)
	var known: Dictionary = ratchet.get("inward_faces", {})
	var holes: Dictionary = ratchet.get("open_edges", {})
	var models: Array[String] = []
	for family: String in FAMILIES:
		check(families.has(family), "side_families.json has the family %s" % family)
		for model: Variant in (families.get(family, {}) as Dictionary).get("models", []):
			if not str(model) in models:
				models.append(str(model))
	check(not models.is_empty(), "the rock families name models")
	for model: String in models:
		var mesh: Mesh = NatureMeshes.mesh(model)
		check(mesh != null, "%s loads" % model)
		if mesh == null:
			continue
		var faces: Dictionary = faces_of(mesh)
		check(int(faces["triangles"]) > 0, "%s has faces" % model)
		var open_allowed: int = int(holes.get(model, 0))
		check(int(faces["open"]) <= open_allowed, "%s is closed: %d edges are not shared by exactly two faces, at most %d (%s)" % [model,
			faces["open"], open_allowed, RATCHET])
		check(int(faces["open"]) >= open_allowed, "%s now has %d open edges, fewer than the %d of %s: lower it" % [model, faces["open"],
			open_allowed, RATCHET])
		check(float(faces["outward"]) > 0.0, "%s is wound outward (enclosed volume %.4f)" % [model, faces["outward"]])
		var allowed: int = int(known.get(model, 0))
		check(int(faces["inward"]) <= allowed, "%s: %d faces whose normals point into the model, at most %d (%s)" % [model, faces["inward"],
			allowed, RATCHET])
		check(int(faces["inward"]) >= allowed, "%s now has %d inward faces, fewer than the %d of %s: lower it" % [model, faces["inward"],
			allowed, RATCHET])
	for model: String in known.keys() + holes.keys():
		check(model in models, "%s of %s is still a rock family's model" % [model, RATCHET])
	end_test(0)
