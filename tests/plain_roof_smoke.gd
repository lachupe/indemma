# tier: fast
extends "res://tests/test_support.gd"

# The plain lid (MapRoof.build_plain_roof(), built when the town kit is not installed) over a building of two cells
# keeps map north as the world's -Z: with its ridge along map north its gables close the building's south and north
# ends, not the line between its two rooms; with its ridge along X over two rooms one north of the other, no eave
# reaches over the line between them, where the slopes of the two rooms meet; and every slope faces up and away from
# its ridge, every gable away from the building. Synthetic: a bare MapRoof, no map, no catalogue. Headless: nothing
# is drawn.
#
#   ./run.sh --headless --script tests/plain_roof_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## A plain lid over `cells`, anchored on the first of them, with free eaves all round.
func lid(cells: Array[Vector3i], ridge_x: bool) -> MapRoof:
	var roof := MapRoof.new()
	roof.anchor_id = "plain-roof-smoke"
	roof.covering = "slate"
	root.add_child(roof)
	var present: Dictionary[Vector3i, bool] = {}
	var eaves: Dictionary[Vector3i, Array] = {}
	for cell: Vector3i in cells:
		present[cell] = true
		eaves[cell] = [true, true, true, true]
	roof.build_plain_roof(cells, present, eaves, cells[0], ridge_x,
		{"roof": Color.GRAY, "gable": Color.GRAY})
	return roof

func piece(roof: MapRoof, label: String) -> MeshInstance3D:
	for view: MeshInstance3D in roof.pieces:
		if str(view.name) == label:
			return view
	return null

## The triangles of `view`'s mesh, each as [a, b, c, normal].
func triangles(view: MeshInstance3D) -> Array:
	var out: Array = []
	if view == null:
		return out
	var arrays: Array = view.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var count: int = index.size() if not index.is_empty() else points.size()
	for i: int in range(0, count, 3):
		var ids: Array = [i, i + 1, i + 2] if index.is_empty() else [index[i], index[i + 1], index[i + 2]]
		out.append([points[ids[0]], points[ids[1]], points[ids[2]], normals[ids[0]]])
	return out

func run() -> void:
	var half: float = Grid.SIZE / 2.0

	# Two rooms, the second north of the first (map +y, world -Z), with the ridge along map north.
	var north := lid([Vector3i(0, 0, 0), Vector3i(0, 1, 0)], false)
	var gables: Array = triangles(piece(north, "Gables"))
	check(gables.size() == 2, "A ridge along map north over two rooms has two gables: %d" % gables.size())
	var ends: Array[float] = []
	for tri: Array in gables:
		var z: float = (tri[0] as Vector3).z
		ends.append(snappedf(z, 0.01))
		var normal: Vector3 = tri[3]
		check(signf(normal.z) == signf(z) and absf(normal.z) > 0.99,
			"the gable at z %.1f faces out of the building (normal %s)" % [z, normal])
	ends.sort()
	check(ends.size() == 2 and is_equal_approx(ends[0], -Grid.SIZE - half) and is_equal_approx(ends[1], half),
		"its gables close the north end (z %.1f) and the south end (z %.1f), not the line between the rooms (z %.1f): %s"
		% [-Grid.SIZE - half, half, -half, ends])
	slopes_face_out(north, false, "ridge along map north")
	north.free()

	# Two rooms side by side east and west, the ridge along X: the same, turned.
	var east := lid([Vector3i(0, 0, 0), Vector3i(1, 0, 0)], true)
	var x_ends: Array[float] = []
	for tri: Array in triangles(piece(east, "Gables")):
		x_ends.append(snappedf((tri[0] as Vector3).x, 0.01))
		check(signf((tri[3] as Vector3).x) == signf((tri[0] as Vector3).x), "the gable at x %.1f faces out" % (tri[0] as Vector3).x)
	x_ends.sort()
	check(x_ends.size() == 2 and is_equal_approx(x_ends[0], -half) and is_equal_approx(x_ends[1], Grid.SIZE + half),
		"A ridge along X closes the west and east ends: %s" % [x_ends])
	slopes_face_out(east, true, "ridge along X")
	east.free()

	# Two rooms one north of the other with the ridge along X: two parallel ridges whose slopes meet over the line
	# between the rooms (z = -half), where neither may reach past it by an eave.
	var across := lid([Vector3i(0, 0, 0), Vector3i(0, 1, 0)], true)
	var crossing: Array[float] = []
	for tri: Array in triangles(piece(across, "Slopes")):
		for i: int in range(3):
			var p: Vector3 = tri[i]
			if absf(p.y - across.base) < 0.01 and p.z < half - 0.01 and p.z > -Grid.SIZE - half + 0.01 \
					and absf(p.z + half) > 0.01:
				crossing.append(snappedf(p.z, 0.01))
	check(crossing.is_empty(), "No eave of two joined rooms reaches over the line between them (eave points at z %s)"
		% [crossing])
	slopes_face_out(across, true, "two ridges along X")
	across.free()

	print("plain_roof_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## Every slope of `roof` faces up and away from the ridge line of its own cell.
func slopes_face_out(roof: MapRoof, ridge_x: bool, label: String) -> void:
	var bad: int = 0
	var all: Array = triangles(piece(roof, "Slopes"))
	for tri: Array in all:
		var normal: Vector3 = tri[3]
		var centre: Vector3 = ((tri[0] as Vector3) + (tri[1] as Vector3) + (tri[2] as Vector3)) / 3.0
		# The ridge of a cell runs through the middle of the cell: how far this triangle is from it, across.
		var off: float = fposmod(centre.z + Grid.SIZE / 2.0, Grid.SIZE) - Grid.SIZE / 2.0 if ridge_x \
			else fposmod(centre.x + Grid.SIZE / 2.0, Grid.SIZE) - Grid.SIZE / 2.0
		var out: float = normal.z if ridge_x else normal.x
		if normal.y <= 0.0 or signf(out) != signf(off):
			bad += 1
	check(not all.is_empty() and bad == 0, "%s: all %d slope triangles face up and outwards (%d do not)" % [label, all.size(), bad])
