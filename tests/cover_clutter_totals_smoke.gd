# tier: fast
extends "res://tests/test_support.gd"

const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")

const PLAIN: String = "model|plain_probe"
const PALETTE: String = "model|palette_probe"
const FAMILY: String = "all|model"

func probe_mesh(palette: bool) -> Mesh:
	var mesh := BoxMesh.new()
	var own := StandardMaterial3D.new()
	mesh.material = Palette.shade(own, Color.WHITE) if palette else own
	return mesh

func rows_of(key: String, base: int, ranked: int, at: float) -> Array:
	var rows: Array = []
	for i: int in range(base + ranked):
		var custom := Color(0.0 if i < base else 0.1 + 0.01 * i, 0, 0, 0)
		var pose := Transform3D(Basis.IDENTITY, Vector3(at + i, 0, 0))
		rows.append([key, pose, custom, 0.0, false, key.trim_prefix("model|")])
	return rows

func poses_of(rows: Array) -> Dictionary:
	var by_mesh: Dictionary = {}
	for row: Array in rows:
		if not by_mesh.has(row[0]):
			by_mesh[row[0]] = []
		by_mesh[row[0]].append([row[1], row[2]])
	return by_mesh

func held(clutter: Node, key: String) -> int:
	var sum: int = 0
	for node: Node3D in clutter.chunks.values():
		for child: Node in node.get_children():
			var batch := child as MultiMeshInstance3D
			if batch != null and batch.get_meta("key", "") == key:
				sum += batch.multimesh.instance_count
	return sum

func agree(clutter: Node, step: String) -> void:
	var totals: Dictionary[String, int] = clutter.totals()
	var family: int = 0
	for key: String in [PLAIN, PALETTE]:
		check_eq(int(totals.get(key, 0)), held(clutter, key), "%s: the total of %s is the pieces its batches hold" % [step, key])
		family += held(clutter, key)
	check_eq(int(totals.get(FAMILY, 0)), family, "%s: the model family total is the pieces its kinds' batches hold" % step)

func build(clutter: Node, chunk: Vector2i, rows: Array) -> void:
	clutter._plans[chunk] = [rows, true, {}]
	check(clutter.build_chunk(null, chunk), "chunk %s builds" % chunk)

func run() -> void:
	var clutter: Node = CoverClutterScript.new()
	clutter._origin = Vector3i.ZERO
	clutter._meshes[PLAIN] = probe_mesh(false)
	clutter._meshes[PALETTE] = probe_mesh(true)
	check(not DialRanks.palette_drawn(clutter._meshes[PLAIN], null), "the plain probe is a kind that is not palette-drawn")
	check(DialRanks.palette_drawn(clutter._meshes[PALETTE], null), "the palette probe is palette-drawn")
	var rows_a: Array = rows_of(PLAIN, 5, 7, 0.0) + rows_of(PALETTE, 3, 4, 20.0)
	var rows_b: Array = rows_of(PLAIN, 2, 6, 40.0) + rows_of(PALETTE, 1, 3, 60.0)
	build(clutter, Vector2i(0, 0), rows_a)
	agree(clutter, "after the first build")
	check_eq(held(clutter, PLAIN), 5, "a kind that is not palette-drawn holds its base poses only")
	build(clutter, Vector2i(1, 0), rows_b)
	agree(clutter, "after the second build")
	var before_free: Dictionary[String, int] = clutter.totals()

	clutter.chunks[Vector2i(0, 0)].set_meta(CoverClutterScript.POSES, poses_of(rows_a))
	clutter.rebatch(clutter.chunks[Vector2i(0, 0)])
	agree(clutter, "after a rebatch that changes nothing")
	check_eq(clutter.totals(), before_free, "a rebatch that changes nothing leaves every total as it was")

	clutter.chunks[Vector2i(0, 0)].set_meta(CoverClutterScript.POSES, poses_of(rows_a))
	clutter._meshes[PLAIN] = probe_mesh(true)
	clutter.rebatch(clutter.chunks[Vector2i(0, 0)])
	agree(clutter, "after a rebatch whose mesh became palette-drawn")
	check_eq(held(clutter, PLAIN), 12 + 2, "the rank-fill poses stand once the mesh is palette-drawn")

	clutter._meshes[PLAIN] = probe_mesh(false)
	clutter.free_chunk(Vector2i(1, 0))
	agree(clutter, "after freeing the second chunk")
	build(clutter, Vector2i(1, 0), rows_b)
	agree(clutter, "after building the second chunk again")
	clutter.free_chunk(Vector2i(1, 0))
	clutter.free_chunk(Vector2i(0, 0))
	agree(clutter, "after freeing every chunk")
	for key: String in [PLAIN, PALETTE, FAMILY]:
		check_eq(int(clutter.totals().get(key, 0)), 0, "no chunk is left, so %s counts nothing" % key)
	clutter.free()
	print("Cover clutter totals smoke: %d checks" % checks_run)
	end_test(0)
