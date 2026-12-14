# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false
const SEEDS: Array[int] = [0, 1, 2, 3, 5, 7, 11, 100, 12345, -4]
const EPS: float = 0.001

func _opening(kind: String, tag: String, f: Dictionary, box: AABB) -> void:
	var grown: AABB = box.grow(EPS)
	if StandInOpenings.is_leaf(kind):
		var size: Vector2 = f["leaf_size"]
		var side: int = int(f["hinge_side"])
		var hinge: Vector3 = f["hinge_point"]
		check(size.x > 0.0 and size.y > 0.0 and size.x <= box.size.x + EPS and size.y <= box.size.y + EPS, "%s: leaf size inside the mesh" % tag)
		check(side == -1 or side == 1, "%s: a hinge side" % tag)
		check(grown.has_point(hinge) and signf(hinge.x) == float(side), "%s: the hinge lies on the side it names" % tag)
		check(StandInOpenings.STATES == f["states"], "%s: the three states" % tag)
		check(StandInOpenings.leaf_transform(f, "closed").is_equal_approx(Transform3D.IDENTITY), "%s: closed is the drawn pose" % tag)
		for state: String in ["ajar", "open"]:
			var moved: Vector3 = StandInOpenings.leaf_transform(f, state) * hinge
			check(moved.is_equal_approx(hinge), "%s: %s swings about the hinge" % [tag, state])
		return
	if not f.has("passage_width"):
		check(kind == "ford_stones" or kind.begins_with("ornament"), "%s: only fords and ornaments lack a passage" % tag)
		return
	var w: float = float(f["passage_width"])
	var h: float = float(f["passage_height"])
	var centre: Vector3 = f["passage_center"]
	check(w > 0.0 and h > 0.0 and w < box.size.x - EPS and h < box.size.y - EPS, "%s: passage %.2f x %.2f smaller than the frame" % [tag, w, h])
	var low := centre + Vector3(-w * 0.5, 0.0, 0.0)
	var high := centre + Vector3(w * 0.5, h, 0.0)
	check(grown.has_point(low) and grown.has_point(high), "%s: passage inside the extent" % tag)
	check(absf(centre.y) < EPS, "%s: passage stands on the base" % tag)
	var axis: Vector3 = f["axis"]
	var facing: Vector3 = f["facing"]
	check(absf(axis.length() - 1.0) < EPS and absf(facing.length() - 1.0) < EPS and absf(axis.dot(facing)) < EPS, "%s: axis and facing are square" % tag)

func _leaves_fit_frames() -> void:
	for frame: String in ["arch_built", "arch_natural", "arch_grown", "gate_frame", "tunnel_mouth", "portal_front"]:
		for leaf: String in ["door_leaf_planks", "door_leaf_slab", "door_leaf_bars", "door_leaf_hide"]:
			for seed: int in SEEDS:
				var ff: Dictionary = StandIns.facts(frame, seed)
				var lf: Dictionary = StandIns.facts(leaf, seed)
				var fit: Vector2 = StandInOpenings.fit_leaf(ff, lf)
				check(fit.x > 0.4 and fit.x < 2.5 and fit.y > 0.4 and fit.y < 2.5, "%s/%s/%d: leaf fits the passage (scale %s)" % [leaf, frame, seed, fit])
				var size: Vector2 = (lf["leaf_size"] as Vector2) * fit
				check(size.x <= float(ff["passage_width"]) + EPS and size.y <= float(ff["passage_height"]) + EPS, "%s/%s/%d: leaf not larger than the passage" % [leaf, frame, seed])

func _loading_shapes() -> void:
	for shape: String in StandIns.SHAPES:
		var made: Mesh = StandIns.shape_mesh(shape)
		check(made != null and made.get_surface_count() == 1 and made.surface_get_material(0) == StandInMesh.material(),
			"world shape %s: one surface in the stand-in material" % shape)
	for shape: String in Silhouettes.SHAPES:
		var made: Mesh = Silhouettes.mesh(shape)
		check(made != null and made.get_surface_count() == 1 and made.surface_get_material(0) == StandInMesh.material(),
			"silhouette %s: one surface in the stand-in material" % shape)
		if made == null:
			continue
		var box: AABB = made.get_aabb()
		var triangles: int = int(Silhouettes.facts(shape)["triangles"])
		check(triangles >= 12 and triangles <= 400, "silhouette %s: %d triangles" % [shape, triangles])
		check(absf(box.position.y) < EPS and box.size.y > 0.0 and box.size.is_finite(), "silhouette %s stands on y 0" % shape)
		check(Silhouettes.mesh(shape) == made, "silhouette %s: shared, not made again" % shape)
		var scene: PackedScene = BodyModel.load_scene(Silhouettes.path_of(shape))
		var body: Node3D = scene.instantiate() as Node3D if scene != null else null
		check(body != null and BodyModel.measure(body).size.is_equal_approx(box.size), "silhouette %s: its path draws it" % shape)
		if body != null:
			body.free()
	var saddle: Vector3 = Silhouettes.facts("mount")["saddle"]
	check(Silhouettes.mesh("mount").get_aabb().grow(EPS).has_point(saddle), "the mount's saddle lies on it")
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/render/model_stand_ins.json"))
	var rows: Dictionary = TypedRead.dict(record, "models") if record is Dictionary else {}
	check(not rows.is_empty(), "the model stand-in record reads")
	for pieces: Dictionary in [NatureKit.PIECES, NatureKit.imported_pieces()]:
		for piece: String in pieces:
			var path: String = NatureKit.path_of(piece)
			if not path.is_empty() and ResourceLoader.exists(path):
				check(rows.has(path) and (rows[path] as Array)[3] == FileAccess.get_sha256(path).left(16),
					"%s: the room model has a current loading stand-in for %s" % [piece, path])
	var unknown: PackedStringArray = []
	for path: Variant in rows:
		if not StandIns.SHAPES.has(str((rows[path] as Array)[0])):
			unknown.append(str(path))
	check(unknown.is_empty(), "every model's stand-in is a shape of StandIns.SHAPES: %s" % ", ".join(unknown.slice(0, 5)))
	check(Silhouettes.mesh("nothing") == null and StandIns.shape_mesh("nothing") == null, "an unknown shape gives null")

func run() -> void:
	var kinds: PackedStringArray = StandIns.KINDS + StandInOpenings.KINDS
	for kind: String in kinds:
		check(StandIns.HEIGHT.has(kind) and StandIns.TINT.has(kind), "%s has a range and a tint" % kind)
		for seed: int in SEEDS:
			var tag := "%s/%d" % [kind, seed]
			var made: Mesh = StandIns.mesh(kind, seed)
			check(made != null and made.get_surface_count() > 0, "%s: a mesh" % tag)
			if made == null or made.get_surface_count() == 0:
				continue
			var vertices: PackedVector3Array = (made.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			check(vertices.size() >= 12 and vertices.size() % 3 == 0, "%s: whole triangles (%d)" % [tag, vertices.size()])
			var box: AABB = made.get_aabb()
			check(box.size.is_finite() and box.position.is_finite() and box.size.y > 0.0, "%s: finite bounds" % tag)
			check(absf(box.position.y) < EPS, "%s: stands on y 0" % tag)
			var f: Dictionary = StandIns.facts(kind, seed)
			var range_h: Vector2 = StandIns.HEIGHT[kind]
			var tall: float = float(f["height"])
			check(tall >= range_h.x - EPS and tall <= range_h.y + EPS, "%s: height %.2f in %s" % [tag, tall, range_h])
			check(absf(tall - box.size.y) < EPS, "%s: height fact is the bounds'" % tag)
			var extent: Vector3 = f["extent"]
			check((extent - box.size).length() < EPS, "%s: extent is the bounds' size" % tag)
			var radius: float = float(f["radius"])
			var side: float = maxf(box.size.x, box.size.z)
			check(radius >= side * 0.5 - EPS and radius <= Vector2(box.size.x, box.size.z).length() * 0.5 + EPS,
				"%s: radius %.2f fits the bounds" % [tag, radius])
			var seat: PackedVector3Array = f["seat"]
			check(not seat.is_empty(), "%s: has seat points" % tag)
			var grown: AABB = box.grow(EPS)
			var low_enough: bool = true
			for p: Vector3 in seat:
				low_enough = low_enough and grown.has_point(p) and p.y <= tall * StandIns.SEAT_BAND + StandIns.SEAT_FLAT + EPS
			check(low_enough, "%s: seat points lie in the base band" % tag)
			var low_seen: bool = false
			for p: Vector3 in seat:
				low_seen = low_seen or p.y < EPS
			check(low_seen, "%s: one seat point touches the base" % tag)
			var finite: bool = true
			for v: Vector3 in vertices:
				finite = finite and v.is_finite()
			check(finite, "%s: every vertex finite" % tag)
			if kind == "wall":
				var top_low: float = INF
				var top_high: float = -INF
				for v: Vector3 in vertices:
					if v.y > tall * 0.8:
						top_low = minf(top_low, v.x)
						top_high = maxf(top_high, v.x)
				check(top_high - top_low >= extent.x * 0.85, "%s: the top course runs the wall's length (%.2f of %.2f)" % [tag, top_high - top_low, extent.x])
			if StandInOpenings.KINDS.has(kind):
				_opening(kind, tag, f, box)
			check(StandIns.mesh(kind, seed) == made, "%s: shared, not made again" % tag)
			check(StandIns.mesh(kind, seed + StandIns.BUCKETS) == made, "%s: a bucket's seeds share a mesh" % tag)
		var again: Mesh = StandIns._make(kind, 3)
		var first: Mesh = StandIns.mesh(kind, 3)
		check((again.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array) == (first.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array),
			"%s: the same seed builds the same vertices" % kind)
	_leaves_fit_frames()
	_loading_shapes()
	check(StandIns.mesh("nothing", 1) == null, "an unknown kind gives null")
	end_test(1 if failed else 0)
