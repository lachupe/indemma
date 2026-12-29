# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var longest: int = 0
var slowest: String = ""
var at_once: int = 0

func _initialize() -> void: call_deferred("run")

func run() -> void:
	own_rows()
	var folder := DirAccess.open(HouseKitCrown.PLOT_FOLDER)
	check(folder != null, "the plot houses are shipped")
	for file: String in folder.get_files() if folder != null else PackedStringArray():
		if file.get_extension() == "json":
			await check_design(HouseKitCrown.PLOT_FOLDER + file)
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "crowns")
	check(not crowns.is_empty(), "Bree's houses are shipped")
	for anchor: String in crowns:
		await drawn_in_steps(anchor, TypedRead.dict(crowns, anchor))
	for path: String in [HouseKitCrown.ROOM_CROWNS_PATH, HouseKitCrown.SHACK_CROWNS_PATH, HouseKitCrown.ROOF_CROWNS_PATH]:
		var authored := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "crowns")
		check(not authored.is_empty(), path + " has room crowns")
		for anchor: String in authored:
			var plan := TypedRead.dict(authored, anchor)
			if path == HouseKitCrown.ROOF_CROWNS_PATH:
				check(TypedRead.arr(plan, "rooms") == [anchor] and TypedRead.dict(plan, "frames").is_empty(), anchor + " has a single roof-only room")
				var pieces := TypedRead.arr(plan, "placements")
				check(not pieces.is_empty() and pieces.all(func(piece: Dictionary) -> bool:
					return TypedRead.text(piece, "layer") == "roof" and not TypedRead.flag(piece, "ground")), anchor + " has only roof pieces")
			await drawn_in_steps(anchor, plan)
	var standalone := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.STANDALONE_PATH)), "roofs")
	check(not standalone.is_empty(), "Standalone roofs are shipped")
	for anchor: String in standalone:
		await drawn_in_steps(anchor, TypedRead.dict(standalone, anchor))
	var elven := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "roofs")
	check(elven.size() > 1, "the elven roofs are shipped")
	var row: Array[Dictionary] = []
	for room: String in elven:
		await drawn_in_steps(room, TypedRead.dict(elven, room))
		if row.size() < 2:
			row.append({"crown": elven[room], "shift": Vector3(Grid.SIZE * row.size(), 0.0, 0.0)})
	await laid_in_steps(HouseDraft.new("two elven roofs in a row", row, true))
	for plans: String in HouseKitCrown.PLAN_FOLDERS:
		for file: String in DirAccess.get_files_at(plans):
			if file.get_extension() == "json":
				await laid_in_steps(HouseDraft.new(file, HouseKitCrown.plan_walls(TypedRead.dict_of(JsonFile.fixed(plans + file))), false))
	print("the longest main-thread step of one house: %.1f ms, %s; the longest house built at once: %.1f ms" % [longest / 1000.0, slowest, at_once / 1000.0])
	if longest > FrameBudget.SLICE_CAP_USEC:
		push_warning("one step of the house %s held the main thread %.1f ms, longer than a frame's slice" % [slowest, longest / 1000.0])
	end_test(1 if failed else 0)

func own_rows() -> void:
	var files: Dictionary[String, bool] = {}
	for piece: Dictionary in TypedRead.dict(HouseKitParts.table(), "pieces").values():
		for file: String in TypedRead.arr(piece, "files"):
			files[file] = true
	check(not files.is_empty(), "the house parts are listed")
	for file: String in files:
		var stock := HouseKitParts.Stock.new(false)
		stock.fetch(file)
		var kept := HouseKitParts.shapes(file)
		var own := stock.part(file)
		check(not own.is_empty() and own.size() == kept.size(), file + " is read")
		for at: int in mini(own.size(), kept.size()):
			check(not is_same(own[at], kept[at]), file + ": a worker's rows are not the kept ones")

func check_design(path: String) -> void:
	var design := TypedRead.dict_of(JsonFile.fixed(path))
	var cells := TypedRead.arr(design, "rooms")
	var rooms: Array = range(1, cells.size() + 1).map(func(id: int) -> String: return str(id))
	var plan := HouseKitCrown.stood_on(rooms, design)
	check(TypedRead.arr(plan, "rooms") == rooms and TypedRead.arr(design, "rooms") == cells, path + " stands on its rooms and keeps its own cells")
	check(not TypedRead.dict(plan, "finish").is_empty() and TypedRead.num(plan, "wall_top") > 0.0, path + " has a finish and a wall's height")
	var frames := TypedRead.dict(plan, "frames")
	for i: int in rooms.size():
		check(frames.get(rooms[i], {}) == TypedRead.dict(design, "frames").get(cells[i], {}), path + " frames each side of its own room")
	for finish: String in ["lining", "material"]:
		check(HouseScans.material_for(TypedRead.text(TypedRead.dict(plan, "finish"), finish)) != null, "%s: its %s is a material" % [path, finish])
	await drawn_in_steps(path, plan)

func note_step(began: int, what: String) -> void:
	var took := Time.get_ticks_usec() - began
	if took > longest:
		longest = took
		slowest = what

func laid_in_steps(draft: HouseDraft) -> void:
	var pressed: Dictionary[String, HouseKitCrown.Sheet] = {}
	var whole := false
	while not whole:
		if draft.task >= 0:
			while not Workers.is_done(draft.task):
				await process_frame
			pressed = draft.pour.pressed.duplicate()
		var step_began := Time.get_ticks_usec()
		whole = draft.step(0)
		note_step(step_began, draft.anchor)
	var same := HouseDraft.new(draft.anchor, draft.targets, draft.only_shown, true)
	var began := Time.get_ticks_usec()
	same.lay()
	at_once = maxi(at_once, Time.get_ticks_usec() - began)
	check(same.pour.kinds == draft.pour.kinds and pressed.keys() == same.pour.pressed.keys(), draft.anchor + " has the same materials in steps as at once")
	for key: String in same.pour.pressed:
		var one: HouseKitCrown.Sheet = pressed.get(key)
		check(one != null and one.arrays == same.pour.pressed[key].arrays and one.levels == same.pour.pressed[key].levels,
			"%s: %s has the same arrays in steps as at once" % [draft.anchor, key])
	check(same.panes.poses == draft.panes.poses and same.panes.data == draft.panes.data and same.pour.lanterns == draft.pour.lanterns,
		draft.anchor + " has the same panes and lanterns in steps as at once")

func drawn_in_steps(path: String, plan: Dictionary) -> void:
	var targets: Array[Dictionary] = [{"crown": plan, "shift": Vector3.ZERO}]
	var roof := MapRoof.new()
	root.add_child(roof)
	roof.draft = HouseDraft.planned(roof, path, targets)
	await laid_in_steps(roof.draft)
	var meshes: Array = roof.draft.pour.meshes.values()
	var began := Time.get_ticks_usec()
	var drawn := HouseKitCrown.draw_plans(roof, path, targets)
	note_step(began, path + " stood up")
	if TypedRead.arr(plan, "placements").is_empty():
		check(roof.pieces.is_empty(), path + " is a bare plan and draws no piece")
	else:
		check(drawn and not roof.pieces.is_empty(), path + " is drawn")
	check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return meshes.has(piece.mesh)), path + " stands with the meshes made in steps")
	root.remove_child(roof)
	roof.free()
