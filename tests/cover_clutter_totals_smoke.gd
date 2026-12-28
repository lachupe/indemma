# tier: fast
extends "res://tests/test_support.gd"

const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")

const PLAIN: String = "model|plain_probe"
const PALETTE: String = "model|palette_probe"
const FAMILY: String = "all|model"

class Probe extends CoverClutterScript:
	func _init() -> void:
		super()
		_origin = Vector3i.ZERO

	func lay_mesh(key: String, mesh: Mesh) -> void:
		_meshes[key] = mesh

	func laid_mesh(key: String) -> Mesh:
		return _meshes[key]

	func plan_rows(chunk: Vector2i, rows: Array) -> void:
		_plans[chunk] = [rows, true, {}]

	func stop_after_rows(chunk: Vector2i, rows: Array, by_mesh: Dictionary, admitted: Dictionary) -> void:
		plan_rows(chunk, rows)
		_progress[chunk] = [rows.size(), by_mesh, null, admitted, {}]
		count_in(admitted)

	func count_in(admitted: Dictionary) -> void:
		for key: String in admitted:
			_add(key, int(admitted[key]))

	func own_budget() -> Dictionary:
		return budgets(dial_of(null), _tier)

func probe_mesh(palette: bool) -> Mesh:
	var mesh := BoxMesh.new()
	var own := StandardMaterial3D.new()
	mesh.material = Palette.shade(own, Color.WHITE) if palette else own
	return mesh

func rows_of(key: String, base: int, ranked: int, at: float, kind: String = "") -> Array:
	var rows: Array = []
	for i: int in range(base + ranked):
		var custom := Color(0.0 if i < base else 0.1 + 0.01 * i, 0, 0, 0)
		var pose := Transform3D(Basis.IDENTITY, Vector3(at + i, 0, 0))
		rows.append([key, pose, custom, custom.r, false, key.trim_prefix("model|"), kind if not kind.is_empty() else key.trim_prefix("model|"), null])
	return rows

func poses_of(rows: Array) -> Dictionary:
	var by_mesh: Dictionary = {}
	for row: Array in rows:
		if not by_mesh.has(row[0]):
			by_mesh[row[0]] = []
		by_mesh[row[0]].append([row[1], row[2], row[0] == PALETTE or (row[2] as Color).r <= 0.0, row[0], null])
	return by_mesh

func held(clutter: Probe, key: String) -> int:
	var sum: int = 0
	for node: Node3D in clutter.chunks.values():
		for child: Node in node.get_children():
			var batch := child as MultiMeshInstance3D
			if batch != null and batch.get_meta("key", "") == key:
				sum += batch.multimesh.instance_count
	return sum

func agree(clutter: Probe, step: String) -> void:
	var totals: Dictionary[String, int] = clutter.totals()
	var family: int = 0
	for key: String in [PLAIN, PALETTE]:
		check_eq(int(totals.get(key, 0)), held(clutter, key), "%s: the total of %s is the pieces its batches hold" % [step, key])
		family += held(clutter, key)
	check_eq(int(totals.get(FAMILY, 0)), family, "%s: the model family total is the pieces its kinds' batches hold" % step)

func build(clutter: Probe, chunk: Vector2i, rows: Array) -> void:
	clutter.plan_rows(chunk, rows)
	check(clutter.build_chunk(null, chunk), "chunk %s builds" % chunk)

func run() -> void:
	var clutter := Probe.new()
	clutter.lay_mesh(PLAIN, probe_mesh(false))
	clutter.lay_mesh(PALETTE, probe_mesh(true))
	check(not DialRanks.palette_drawn(clutter.laid_mesh(PLAIN), null), "the plain probe is a kind that is not palette-drawn")
	check(DialRanks.palette_drawn(clutter.laid_mesh(PALETTE), null), "the palette probe is palette-drawn")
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
	clutter.lay_mesh(PLAIN, probe_mesh(true))
	clutter.rebatch(clutter.chunks[Vector2i(0, 0)])
	agree(clutter, "after a rebatch whose mesh became palette-drawn")
	check_eq(held(clutter, PLAIN), 12 + 2, "the rank-fill poses stand once the mesh is palette-drawn")

	clutter.lay_mesh(PLAIN, probe_mesh(false))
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
	check_caps()
	check_mid_build()
	check_swap_between_slices()
	check_kind_keeps_its_count()
	check_bunch_counts_once()
	print("Cover clutter totals smoke: %d checks" % checks_run)
	end_test(0)

func fill_room(clutter: Probe) -> int:
	var budget: Dictionary = clutter.own_budget()
	var share: float = float(budget["fill_share"])
	var room: int = mini(int(int(budget["model_kind"]) * share), int(int(budget["model"]) * share))
	check(room > 5, "the share leaves room for fills beside the five base poses: %d" % room)
	return room

func check_caps() -> void:
	var clutter := Probe.new()
	clutter.lay_mesh(PLAIN, probe_mesh(false))
	var room: int = fill_room(clutter)
	var rows: Array = rows_of(PLAIN, 5, room + 20, 0.0)
	build(clutter, Vector2i(0, 0), rows)
	check_eq(held(clutter, PLAIN), 5, "before the swap a plain kind holds its base poses only")
	clutter.chunks[Vector2i(0, 0)].set_meta(CoverClutterScript.POSES, poses_of(rows))
	clutter.lay_mesh(PLAIN, probe_mesh(true))
	clutter.rebatch(clutter.chunks[Vector2i(0, 0)])
	agree(clutter, "after a swap with more fills than the share")
	check_eq(held(clutter, PLAIN), room, "the fills stop at the share of the kind and the family")
	clutter.free_chunk(Vector2i(0, 0))
	agree(clutter, "after freeing the capped chunk")
	clutter.free()

func check_mid_build() -> void:
	var clutter := Probe.new()
	clutter.lay_mesh(PLAIN, probe_mesh(false))
	build(clutter, Vector2i(0, 0), rows_of(PLAIN, 3, 2, 0.0))
	var before: Dictionary[String, int] = clutter.totals()
	var admitted: Dictionary = {PLAIN: 4}
	clutter.count_in(admitted)
	clutter.release_admitted(admitted)
	check_eq(clutter.totals(), before, "a chunk dropped in the middle of its build gives back what it had admitted")
	clutter.free()

func check_swap_between_slices() -> void:
	var clutter := Probe.new()
	clutter.lay_mesh(PLAIN, probe_mesh(true))
	var chunk: Vector2i = Vector2i(0, 0)
	var room: int = fill_room(clutter)
	var rows: Array = rows_of(PLAIN, 5, room + 20, 0.0)
	clutter.stop_after_rows(chunk, rows, poses_of(rows), {PLAIN: 5})
	clutter.build_chunk(null, chunk)
	agree(clutter, "after a mesh arrived between two slices")
	check_eq(held(clutter, PLAIN), room, "the fills stop at the share when the mesh arrives between slices")
	clutter.free_chunk(chunk)
	clutter.free()

func check_kind_keeps_its_count() -> void:
	for names: Array in [["probe_a"], ["probe_a", "probe_b", "probe_c"]]:
		var clutter := Probe.new()
		var budget: Dictionary = clutter.own_budget()
		var share: float = float(budget["fill_share"])
		var holds: int = CoverClutterScript.kind_budgets("model|nettle")
		check(holds > 1, "the nettle row holds more than one model's budget: %d" % holds)
		var full: int = mini(int(budget["model_kind"]) * holds, int(budget["model"]))
		var fills: int = mini(int(int(budget["model_kind"]) * holds * share), int(int(budget["model"]) * share))
		check(fills > int(budget["model_kind"]) * share and full > int(budget["model_kind"]),
			"the kind's own budgets leave it more room than one mesh: %d base, %d fills" % [full, fills])
		for case: Array in [[full + 20, 0, full, "base poses"], [0, full + 20, fills, "rank fills"]]:
			var rows: Array = []
			for i: int in range(names.size()):
				clutter.lay_mesh("model|" + str(names[i]), probe_mesh(true))
				rows += rows_of("model|" + str(names[i]), case[0], case[1], 200.0 * i, "nettle")
			build(clutter, Vector2i(0, 0), rows)
			var stood: int = 0
			for name: String in names:
				stood += held(clutter, "model|" + name)
			check_eq(stood, case[2], "a kind of %d models holds its kind's count of %s" % [names.size(), case[3]])
			check_eq(int(clutter.totals().get("model|nettle", 0)), case[2], "and counts them under the kind")
			clutter.free_chunk(Vector2i(0, 0))
		clutter.free()

func check_bunch_counts_once() -> void:
	var clutter := Probe.new()
	clutter.lay_mesh(PLAIN, probe_mesh(false))
	var budget: Dictionary = clutter.own_budget()
	var most: int = mini(int(budget["model_kind"]), int(budget["model"]))
	var rows: Array = rows_of(PLAIN, (most + 5) * 3, 0, 0.0)
	for i: int in range(rows.size()):
		rows[i][CoverSettle.BUNCH] = Vector2(floorf(i / 3.0), 0.0)
	build(clutter, Vector2i(0, 0), rows)
	check_eq(held(clutter, PLAIN), most * 3, "a bunch of three is one placement of the budget")
	check_eq(int(clutter.totals().get(PLAIN, 0)), most, "the kind counts its bunches")
	check_eq(int(clutter.totals().get(FAMILY, 0)), most, "the model family counts its bunches")
	clutter.free_chunk(Vector2i(0, 0))
	check_eq(int(clutter.totals().get(PLAIN, 0)), 0, "a freed chunk gives its bunches back")
	clutter.free()
