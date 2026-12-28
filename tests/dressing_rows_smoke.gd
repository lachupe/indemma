# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var terrains: Array[String] = ["FOREST", "FIELD", "BRUSH", "HILLS", "MOUNTAINS", "SHALLOW", "FOREST", "ROAD"]
	for i: int in range(terrains.size()):
		var exits: Dictionary = {}
		if i > 0: exits["west"] = str(100 + i - 1)
		if i < terrains.size() - 1: exits["east"] = str(100 + i + 1)
		LayoutOrder.add_room(map, str(100 + i), Vector3i(i, 0, 0), terrains[i], exits)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	BakedFixture.land(map.layout, func(x: int, y: int) -> float: return 3.0 + 0.2 * x + 0.1 * y)
	return map

func run() -> void:
	check_plant_scale()
	var map: MapCatalogue = made_up_map()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	DistanceDial.use(map, DistanceDial.with("tier", DistanceDial.RICHEST))
	var kinds: Array[String] = []
	var groups: Array = []
	var made: Array[DressingRows] = []
	var extras: int = 0
	for id: String in map.room_table.ids():
		var view := MapRoomView.new()
		root.add_child(view)
		var plans := RoomPlans.new()
		view.plans = plans
		plans.begin(view)
		view.begin_build(map, overlay, id)
		var more: bool = true
		while more:
			plans.enter(view)
			more = view.build_next_piece()
			plans.leave()
		var job: DressingJob = null
		for held: PlanJob in plans.open_jobs(view):
			if held is DressingJob:
				job = held as DressingJob
		plans.end(view, func() -> void: pass)
		plans.finish_all()
		if job == null:
			continue
		check(job.usable(), "%s: the room's dressing was planned on RoomPlans' worker and laid" % id)
		var again: DressingJob = job.reset({}) as DressingJob
		again.compute(false)
		check_eq(again.plan.rows.size(), job.plan.rows.size(), "%s: the main thread plans the room's kinds as the worker did" % id)
		for k: int in range(mini(again.plan.rows.size(), job.plan.rows.size())):
			check(again.plan.rows[k].laid == job.plan.rows[k].laid, "%s %s: the main thread lays the same rows as the worker" % [id, job.plan.rows[k].kind])
		for rows: DressingRows in job.plan.rows:
			check_laid(view, rows, id)
			check_order(rows, id)
			extras += rows.size() - rows.own
			if not rows.kind in kinds:
				kinds.append(rows.kind)
			groups.append(rows.to_p(int(id) - 100, kinds.find(rows.kind)))
			made.append(rows)
		view.free()
	check(extras > 0, "the richest preset places extra ranks on the made-up map (%d)" % extras)
	round_trip(kinds, groups, made)
	finish()

func check_plant_scale() -> void:
	var dial := DistanceDial.with("classes", {"undergrowth": {"size_far": 0.5}})
	var shown: Dictionary[int, int] = {DistanceDial.UNDERGROWTH: 1}
	var rows := DressingRows.new("grass")
	rows.lay_out(dial, shown, true)
	check(rows.bias == 1.0 and rows.own_bias == 1.0, "an empty batch uses the safe default")
	rows.own = 1
	rows.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.3, 0.5)), Vector3.ZERO), Color.WHITE, DistanceDial.UNDERGROWTH, 0, 0.0)
	rows.append(Transform3D(Basis.from_scale(Vector3(0.4, 0.75, 0.4)), Vector3.RIGHT), Color.WHITE, DistanceDial.UNDERGROWTH, 0, 0.0)
	rows.append(Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3.LEFT), Color.WHITE, DistanceDial.UNDERGROWTH, 1, 0.0)
	shown[DistanceDial.UNDERGROWTH] = 2
	rows.lay_out(dial, shown, true)
	check(rows.bias == 2.0 and rows.own_bias == 0.5, "a large rank still protects its original scale")
	shown[DistanceDial.UNDERGROWTH] = 1
	rows.lay_out(dial, shown, true)
	rows.keep_laid()
	check(rows.bias == 0.75 and rows.own_bias == 0.5, "retained rows include hidden ranks in the batch, exclude discarded ranks and measure own rows separately")
	var view := MapRoomView.new()
	root.add_child(view)
	var job := DressingJob.new()
	job.site = DressingSite.new()
	var look := [BoxMesh.new(), null, true]
	job.lay_rows(view, rows, look, "Terrain_", true)
	rows.kind = "fence"
	job.lay_rows(view, rows, look, "Terrain_", true)
	var grass := view.get_node_or_null(^"Terrain_grass") as MultiMeshInstance3D
	var fence := view.get_node_or_null(^"Terrain_fence") as MultiMeshInstance3D
	check(grass != null and fence != null, "terrain rows make batches")
	if grass != null and fence != null:
		DialFollow.count(dial, view, Vector3.ZERO, 0.0, true)
		check(is_equal_approx(grass.lod_bias, 0.75) and is_equal_approx(fence.lod_bias, 1.0), "only vegetation follows its subunit scale")
		DialFollow.count(dial, view, Vector3.ZERO, 0.0, false)
		check(is_equal_approx(grass.lod_bias, 1.0), "through the eyes the near plant keeps full fidelity")
		DialFollow.count(dial, view, Vector3.ZERO, 0.0, true)
		check(is_equal_approx(grass.lod_bias, 0.75), "restoring dial levels at the same zoom restores the plant scale")
		DialFollow.count(dial, view, Vector3.ZERO, 1.0, true)
		var share: float = float(grass.get_meta(DrawReach.META_DIAL_SHARE, 1.0))
		check(share < 1.0 and is_equal_approx(grass.lod_bias, 0.75 * share), "the dial scales the batch exactly once")
	view.free()

func check_laid(view: MapRoomView, rows: DressingRows, id: String) -> void:
	var batch := view.get_node_or_null(NodePath("Terrain_" + rows.kind)) as MultiMeshInstance3D
	if batch == null:
		return
	var drawn: int = batch.multimesh.instance_count
	check(drawn == rows.count or drawn == rows.own, "%s %s: the batch draws the rows laid (%d of %d)" % [id, rows.kind, drawn, rows.count])
	var poses: Array = BatchPoses.of(batch)
	var same: bool = poses.size() == drawn
	for k: int in range(mini(poses.size(), drawn)):
		same = same and (poses[k] as Transform3D).is_equal_approx(BatchPoses.from_rows(rows.laid, k * rows.stride))
	check(same, "%s %s: the batch's poses are the laid rows" % [id, rows.kind])

func check_order(rows: DressingRows, id: String) -> void:
	var sorted: bool = true
	for k: int in range(1, rows.starts.size()):
		sorted = sorted and rows.starts[k - 1] <= rows.starts[k]
	check(sorted, "%s %s: extras are laid by their start, as DialFollow reads them" % [id, rows.kind])
	var own_first: bool = true
	for i: int in range(rows.own):
		own_first = own_first and rows.rank[i] == 0
	check(own_first and rows.count >= rows.own and rows.count <= rows.size(), "%s %s: own rows first, a prefix of the extras laid" % [id, rows.kind])

func round_trip(kinds: Array[String], groups: Array, made: Array[DressingRows]) -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("dressing_rows"))
	DirAccess.make_dir_recursive_absolute(folder)
	var rows_path: String = folder.path_join("rows.json")
	var file := FileAccess.open(rows_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"kinds": kinds, "groups": groups}))
	file.close()
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/tile_sample.py"), folder, rows_path], output, true)
	check_eq(code, 0, "bake/tiles/pack.py packed the rows: %s" % str(output))
	if code != 0:
		return
	var store: TileStore = TileStore.read(folder.path_join("rows.bin"))
	var tile: Dictionary = store.tile_at(store.frames["space:rows"]["storeys"]["0"]["0,0"])
	var back: Array = tile.get(TileStore.PLACEMENTS, [])
	check_eq(back.size(), made.size(), "every room's kind comes back as one group")
	for k: int in range(mini(back.size(), made.size())):
		var want: DressingRows = made[k]
		var got: DressingRows = DressingRows.from_p(back[k], kinds[int((back[k] as Dictionary)["kind"])])
		check(got.kind == want.kind and got.own == want.own and got.size() == want.size(), "group %d: kind and counts" % k)
		if got.size() != want.size():
			continue
		var close: bool = true
		var why: String = ""
		for i: int in range(want.size()):
			close = close and got.where[i].distance_to(want.where[i]) <= 0.9 / TileStore.QUANTUM
			close = close and absf(angle_difference(got.yaw[i], want.yaw[i])) <= PI / 256.0 + 1e-4
			close = close and absf(log(got.scale[i] / want.scale[i]) / log(2.0)) <= 0.5 / TileStore.ROW_SCALE_STEPS + 1e-4
			close = close and absf(log(got.rise[i] / want.rise[i]) / log(2.0)) <= 0.5 / TileStore.ROW_SCALE_STEPS + 1e-4
			close = close and absf(got.colour[i].r - want.colour[i].r) <= DressingPlan.COLOUR_TOP / 255.0
			close = close and got.kind_class[i] == want.kind_class[i] and got.rank[i] == want.rank[i]
			close = close and absf(got.start[i] - want.start[i]) <= 1.0 / 255.0
			if not close and why.is_empty():
				why = "row %d: %s/%s yaw %f/%f scale %f/%f rise %f/%f colour %s/%s class %d/%d rank %d/%d start %f/%f" % [i, got.where[i], want.where[i], got.yaw[i], want.yaw[i], got.scale[i], want.scale[i], got.rise[i], want.rise[i], got.colour[i], want.colour[i], got.kind_class[i], want.kind_class[i], got.rank[i], want.rank[i], got.start[i], want.start[i]]
		check(close, "group %d (%s): the rows Python packed read back as DressingPlan made them %s" % [k, want.kind, why])

func finish() -> void:
	print("Dressing rows smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
