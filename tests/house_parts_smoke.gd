# tier: fast own
# own: late_parts() needs the house parts out of memory, and another test in the same process may have loaded them
extends "res://tests/test_support.gd"

class Held:
	extends KitLoad.Reader

	var done: bool = false

	func ask(_resolved: String) -> bool:
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)


func run() -> void:
	late_kit_house()
	late_parts()
	late_house()
	check_wall_faces()
	levels()
	gable_light()
	recorded_errors()
	detail_rows()
	leaf_surfaces()
	round_leaves()
	floor_line()
	slices()
	bays()
	stack()
	bars()
	unknown()
	bays_round_ways()
	hung_signs()
	shared_shapes()
	kept_cuts()
	beam_kinds()
	end_test()


func kept_cuts() -> void:
	var cuts := HouseKitParts.Cuts.new()
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "crowns")
	for anchor: String in crowns:
		var plan := {"placements": TypedRead.arr(TypedRead.dict(crowns, anchor), "miniature_ground")}
		var alone := HouseKitParts.fill(plan)
		var kept := HouseKitParts.fill(plan, HouseKitParts.Stock.new(true, cuts))
		check(kept.taken == alone.taken and kept.laid.size() == alone.laid.size(), anchor + ": the kept beams fill the same pieces")
		for at: int in mini(kept.laid.size(), alone.laid.size()):
			var one := kept.laid[at]
			var other := alone.laid[at]
			check(one.vertices == other.vertices and one.normals == other.normals and one.coords == other.coords and one.tones == other.tones, anchor + ": a kept beam has the same points")
			check(one.index == other.index and one.bold == other.bold and one.far == other.far and one.core == other.core, anchor + ": and the same faces")
			check(one.material == other.material and one.colour == other.colour, anchor + ": and the same finish")


func beam_kinds() -> void:
	var limits: Array = [[0.0, 0.0, 0.0], [9.0, 9.0, 9.0]]
	var plain := {"takes": ["beam", "post"], "deep": {"post": 0.5}, "files": ["beam-a"], "made": [1.0, 1.0, 1.0], "hold": [0.0, 0.0, 0.0], "size": limits, "along": true}
	var kit := {"pieces": {
		"tailed": plain.merged({"tail": "end", "grow": 0.1}, true),
		"solid": plain.merged({"roles": ["solid"], "grow": 0.2}, true),
		"any": plain}}
	var grown := {"pieces": {"any": plain.merged({"grow": 0.3}, true)}}
	var first := row("wall/beam", "beam", Vector3.ZERO, Vector3(2.0, 0.2, 0.2), {"role": "detail"})
	var cases: Array[Array] = [
		[{}, first, kit],
		[{}, first.merged({"part": "post"}, true), kit],
		[{}, first.merged({"role": "solid"}, true), kit],
		[{}, first.merged({"role": "frame"}, true), kit],
		[{}, first.merged({"size": [0.2, 2.0, 0.2]}, true), kit],
		[{}, first.merged({"key": "wall/end"}, true), kit],
		[{"family": "other"}, first, grown],
		[{"state": "worn"}, first, grown],
	]
	var cuts := HouseKitParts.Cuts.new()
	var parts := HouseKitParts.shapes("beam-a")
	check(not parts.is_empty(), "The beam's model is there")
	for turn: int in 2:
		for case: Array in cases:
			var kept := cuts.piece(case[0], case[1], case[2])
			var fresh := HouseKitParts.Piece.new(case[1], case[2])
			var cut := kept.cut_from("beam-a", parts)
			var anew := fresh.cut_from("beam-a", parts)
			check(kept.spec == fresh.spec and kept.size == fresh.size and kept.posed(case[1]) == fresh.posed(case[1]), "A kept beam answers for its own row: %s of %s" % [case[1], case[0]])
			check(cut.level == anew.level and cut.shapes == anew.shapes, "And wears its own model: %s of %s" % [case[1], case[0]])
			check(is_same(cut, cuts.piece(case[0], case[1], case[2]).cut_from("beam-a", parts)), "A beam already worked out is not worked out again")


func shared_shapes() -> void:
	var files: Array[String] = ["window"]
	for spec: Dictionary in TypedRead.dict(HouseKitParts.table(), "pieces").values():
		if spec.has("hides") or spec.has("far"):
			for file: String in TypedRead.arr(spec, "files"):
				files.append(file)
	var hides := {"back": ["stud"], "ends": ["stud"]}
	for file: String in files:
		for shape: Dictionary in HouseKitParts.shapes(file):
			var keys := shape.keys()
			var bared := HouseKitParts.bare(shape, hides, "stud")
			var outward := HouseKitParts.facing_out(shape)
			check(shape.keys() == keys and shape.is_read_only(), "%s: a shape handed out is never changed: %s, then %s" % [file, keys, shape.keys()])
			for field: String in ["index", "bold", "core"]:
				check(bared[field] == HouseKitParts.in_sight(shape, field, true, true), "%s: the bared %s holds the faces in sight" % [file, field])
			var fresh := shape.duplicate()
			fresh.erase("outward")
			check(outward == HouseKitParts.facing_out(fresh), file + ": the faces looking out are the shape's own")
	HouseKitParts.file_mesh("beam-a").remove_meta(HouseKitParts.SHAPES)
	var got: Array[Array] = []
	var lock := Mutex.new()
	var tasks: Array[int] = []
	for i: int in 8:
		tasks.append(Workers.start(func() -> void:
			var rows := HouseKitParts.shapes("beam-a")
			lock.lock()
			got.append(rows)
			lock.unlock(), null, true, "House parts test"))
	var own := HouseKitParts.shapes("beam-a")
	for task: int in tasks:
		Workers.wait(task)
		Workers.forget(task)
	check(not own.is_empty() and got.size() == tasks.size(), "every thread reads the part")
	for rows: Array in got:
		check(rows.size() == own.size() and is_same(rows[0], own[0]), "every thread is handed the one kept shape")


func check_wall_faces() -> void:
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "crowns")
	var offsets: Dictionary = {}
	for crown: Dictionary in crowns.values():
		for sides: Dictionary in TypedRead.dict(crown, "frames").values():
			for frame: Dictionary in sides.values():
				var offset: float = float(frame["out"])
				if not is_zero_approx(offset):
					offsets[offset] = true
	check(not offsets.is_empty(), "the house plans supply exterior wall offsets")
	for depth: float in [0.75, 1.0, 1.25]:
		var pieces := PropWallArt.house_parts({}, 1, true, Vector2(1.0, depth))
		var inset: float = (Grid.SIZE * 0.5 - float(pieces[0]["face"])) * depth
		for offset: float in offsets:
			check(is_equal_approx(inset, offset), "at depth %.2f the lining meets the planned exterior wall" % depth)


func row(key: String, part: String, origin: Vector3, size: Vector3, extra: Dictionary = {}) -> Dictionary:
	var made := {"key": key, "part": part, "shape": "box", "role": "frame", "origin": [origin.x, origin.y, origin.z],
		"size": [size.x, size.y, size.z], "yaw": 0.0, "pitch": 0.0, "material": "timber"}
	made.merge(extra, true)
	return made


func window(high: float) -> Array:
	return [row("w/0-4/anchor", "window", Vector3.ZERO, Vector3(4, 0, 0), {"shape": "anchor", "role": "anchor"}),
		row("w/0-4/lintel", "window", Vector3(0, 1.2 + high + 0.15, 0.1), Vector3(1.6, 0.3, 0.5)),
		row("w/0-4/sill", "window", Vector3(0, 1.05, 0.1), Vector3(1.6, 0.3, 0.5)),
		row("w/0-4/jamb-left", "window", Vector3(-0.95, 2.1, 0.1), Vector3(0.3, 2.4, 0.5)),
		row("w/0-4/jamb-right", "window", Vector3(0.95, 2.1, 0.1), Vector3(0.3, 2.4, 0.5)),
		row("w/0-4/glass", "blind_glass", Vector3(0, 2.1, 0.03), Vector3(1.6, high, 0.1), {"material": "glass"}),
		row("w/0-4/field-left", "plain_end", Vector3(-1.55, 2, -0.15), Vector3(0.9, 3.85, 0.3), {"material": "plaster"})]


func box_of(laid: Array[HouseKitParts.Laid]) -> AABB:
	var box := AABB()
	for each: HouseKitParts.Laid in laid:
		for vertex: Vector3 in each.vertices:
			box = AABB(vertex, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(vertex)
	return box


func slices() -> void:
	for want: float in [1.0, 2.0, 3.5]:
		check(is_equal_approx(HouseKitParts.sliced(1.0, 2.0, 0.2, want), want * 0.5), "The end lands on the wanted size")
		check(is_equal_approx(HouseKitParts.sliced(1.0, 2.0, 0.2, want) - HouseKitParts.sliced(0.9, 2.0, 0.2, want), 0.1), "A held end keeps its shape")
	check(HouseKitParts.sliced(0.0, 2.0, 0.2, 3.5) == 0.0, "The middle stays in the middle")


func bays() -> void:
	for high: float in [1.5, 1.8, 2.4]:
		var rows := window(high)
		var filled := HouseKitParts.fill({"placements": rows})
		check(not filled.laid.is_empty(), "A plain window bay takes the authored window")
		check(filled.taken.keys().all(func(at: int) -> bool: return at in [1, 2, 3, 4]), "Only the frame boxes give way")
		check(filled.taken.size() == 4 and filled.panes.has(5), "The pane moves behind the wall face")
		check(filled.panes[5].origin.z < 0.0 and is_equal_approx(filled.panes[5].basis.y.y, high), "The pane fills the clear opening")
		var box := box_of(filled.laid)
		check(box.position.y < 1.2 and box.end.y > 1.2 + high and box.end.z < 0.2, "The set surrounds the opening and stays near the wall")


func stack() -> void:
	for tall: float in [1.6, 5.0, 9.0]:
		var rows := [row("roof/chimney", "chimney", Vector3(0, 6, 0), Vector3(1.2, tall, 1.2), {"material": "stone"}),
			row("roof/chimney/cap", "chimney_cap", Vector3(0, 6.1 + tall * 0.5, 0), Vector3(1.5, 0.2, 1.5), {"material": "stone"}),
			row("roof/chimney/pot", "chimney_pot", Vector3(0, 6.5 + tall * 0.5, 0), Vector3(0.45, 0.64, 0.45), {"shape": "cylinder", "material": "red_brick"})]
		var filled := HouseKitParts.fill({"placements": rows})
		check(filled.taken.size() == 3, "The authored stack replaces shaft, cap and pot")
		check(is_equal_approx(box_of(filled.laid).position.y, 6.0 - tall * 0.5), "Whole courses reach the shaft's foot")
		rows.append(row("roof/chimney/anchor", "chimney_foot", Vector3(0, 5.5 + tall * 0.5, 0), Vector3.ZERO, {"shape": "anchor"}))
		check(HouseKitParts.fill({"placements": rows}).laid.size() < filled.laid.size() + 2, "With the roof known no course is laid deep inside the house")


func framed_house() -> Dictionary:
	var rows := window(1.8)
	rows.append(row("w/frame-0/stud-1", "stud", Vector3(3, 2, 0.02), Vector3(0.2, 3.6, 0.04), {"role": "detail"}))
	return {"placements": rows}


func poured(plan: Dictionary) -> Array[MeshInstance3D]:
	var pour := HouseKitCrown.Pour.new()
	HouseKitCrown.append_plan(plan, Vector3.ZERO, pour, pour, HouseKitCrown.Panes.new("", false))
	return pour.nodes()


func named_roof(catalogue: MapCatalogue, model: String) -> MapRoof:
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.anchor_id = "7"
	roof.rooms = ["7"]
	roof.named_model = model
	roof.model_over = true
	var covered: Array[Vector3i] = [Vector3i.ZERO]
	var present: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true}
	var eaves: Dictionary[Vector3i, Array] = {}
	roof.build_turf(covered, present, eaves, Vector3i.ZERO, {}, catalogue)
	return roof


func smial_pieces(roof: MapRoof) -> Array:
	return roof.labels.filter(func(label: String) -> bool: return label == "Turf" or label in MapRoof.FRONT_PARTS)


func late_kit_house() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.layout = MapLayout.new(catalogue)
	catalogue.layout.take_grounds({"7": {}})
	var plan := "res://data/house_kit/hobbit/stone-cottage.json"
	var spaces: Array[String] = ["space:house-110144", "space:old-watchtower"]
	var was: KitLoad.Reader = KitLoad.reader
	var reader := Held.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var early: Array[Node3D] = []
	for space: String in spaces:
		var icon := PortalIcon.new()
		check(HouseKitCrown.build_portal(icon, space), "A kit house whose parts are still being read is not one without a kit house: " + space)
		check(not ModelMeshes.under(icon).is_empty(), "It says which files it waits for: " + space)
		early.append(icon)
	var bare := named_roof(catalogue, plan)
	check(ModelMeshes.under(bare).size() > 1, "A house drawn from a plan waits for its walls and roof, not for its door alone")
	early.append(bare)
	reader.done = true
	var built: Array[Node3D] = []
	for space: String in spaces:
		built.append(renewed_until_whole(kit_front.bind(space)))
	built.append(renewed_until_whole(named_roof.bind(catalogue, plan)))
	for node: Node3D in early:
		node.free()
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	for i: int in built.size():
		var name_of: String = spaces[i] if i < spaces.size() else plan
		check(built[i] != null, "Renewed as its files arrive, the house ends with nothing to wait for: " + name_of)
		if built[i] == null:
			continue
		var at_once: Node3D = kit_front(spaces[i]) if i < spaces.size() else named_roof(catalogue, plan)
		check(MapProps.extent_of(built[i]).is_equal_approx(MapProps.extent_of(at_once)) and drawn_pieces(built[i]) == drawn_pieces(at_once),
			"And it is the house built with every part in from the start: " + name_of)
		at_once.free()
		built[i].free()


func kit_front(space: String) -> PortalIcon:
	var icon := PortalIcon.new()
	HouseKitCrown.build_portal(icon, space)
	return icon


func drawn_pieces(node: Node3D) -> int:
	return node.find_children("*", "GeometryInstance3D", true, false).size()


func renewed_until_whole(build: Callable) -> Node3D:
	for turn: int in 8:
		var node: Node3D = build.call()
		var waits := ModelMeshes.under(node)
		if waits.is_empty():
			return node
		node.free()
		var arrived: Array[bool] = []
		KitLoad.when_in(waits, func() -> void: arrived.append(true))
		for i: int in 10000:
			if not arrived.is_empty():
				break
			KitLoad.poll()
		if arrived.is_empty():
			return null
	return null


func late_house() -> void:
	var path := "res://src/runtime/houses/sentry_box.tscn"
	var catalogue := MapCatalogue.new()
	catalogue.layout = MapLayout.new(catalogue)
	catalogue.layout.take_grounds({"7": {}})
	var was: KitLoad.Reader = KitLoad.reader
	var reader := Held.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var early := named_roof(catalogue, path)
	check_eq(smial_pieces(early), [], "A house with a model of its own is never drawn as a hobbit hole while the model loads")
	check(MapRoof.TURF_MODEL in early.labels and path in ModelMeshes.under(early), "A plain shape stands for it and says which file it waits for")
	var absent := named_roof(catalogue, "res://assets/props/no_such_house.glb")
	check_eq(smial_pieces(absent), [], "Nor when its model is not installed at all")
	reader.done = true
	for i: int in 10000:
		if KitLoad.in_flight() == 0:
			break
		KitLoad.poll()
	var again := named_roof(catalogue, path)
	check(ModelMeshes.under(again).is_empty() and again.pieces.size() > 1, "Once it is in, the house itself stands")
	for roof: MapRoof in [early, absent, again]:
		roof.free()
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was


func late_parts() -> void:
	var was: KitLoad.Reader = KitLoad.reader
	var reader := Held.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var roof := Node3D.new()
	for node: MeshInstance3D in poured(framed_house()):
		roof.add_child(node)
	var waits := ModelMeshes.under(roof)
	check(waits.size() >= 2, "A house poured before its parts are in says which files it waits for")
	var renewed: Array[Node3D] = []
	KitLoad.when_in(waits, func() -> void:
		var again := Node3D.new()
		for node: MeshInstance3D in poured(framed_house()):
			again.add_child(node)
		renewed.append(again))
	reader.done = true
	for i: int in 10000:
		if KitLoad.in_flight() == 0 and not renewed.is_empty():
			break
		KitLoad.poll()
	check_eq(renewed.size(), 1, "The parts' arrival renews the house once")
	if not renewed.is_empty():
		check(ModelMeshes.under(renewed[0]).is_empty(), "The renewed house waits for nothing")
		check(MapProps.extent_of(renewed[0]).end.z > MapProps.extent_of(roof).end.z - 0.3 and HouseKitParts.fill(framed_house()).taken.size() == 5,
			"A part that arrives late ends as the real mesh")
		renewed[0].free()
	roof.free()
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was


func levels() -> void:
	var counts := PackedInt32Array([0, 0, 0])
	for node: MeshInstance3D in poured(framed_house()):
		if not node.mesh.has_meta(GpuReadback.WHOLE):
			continue
		counts[0] += (GpuReadback.arrays(node.mesh, 0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var held: Array = node.mesh.get_meta(GpuReadback.WHOLE)
		var own: Dictionary = held[0]
		var keys := own.keys()
		keys.sort()
		check_eq(keys.size(), 2, "A house with authored parts carries a middle and a far level")
		check((own[keys[0]] as PackedInt32Array).size() > 3, "Every material of a house still shows at the middle level")
		for i: int in keys.size():
			counts[i + 1] += (own[keys[i]] as PackedInt32Array).size() / 3
		node.free()
	for each: Dictionary in HouseKitParts.shapes("window") + HouseKitParts.shapes("door-frame"):
		check(not (each["bold"] as PackedInt32Array).is_empty(), "The %s of a window or door keeps a form at the middle level" % each["surface"])
	check(counts[1] < counts[0] * 0.75 and counts[2] < counts[0] * 0.25, "Each level is cheaper than the one before: %s" % counts)
	check_eq(level_keys(12, true), [], "A level that draws as much as the near crown is left out")
	check_eq(level_keys(6, false), [6, 3], "A smaller level is made, down to the empty one")
	check_eq(level_keys(6, true), [6], "A further level no smaller than the one before is left out")


func level_errors(house: Array[HouseKitParts.Laid], lod: float = 1.0) -> Array:
	var pour := HouseKitCrown.Pour.new()
	pour.lod_scale = lod
	for laid: HouseKitParts.Laid in house:
		pour.lay(laid)
	var held: Array = pour.mesh_of(pour.key_of(house[0].material, house[0].colour)).get_meta(GpuReadback.WHOLE, [{}])
	var own: Dictionary = held[0]
	var keys := own.keys()
	keys.sort()
	return keys


func levelled(errors: Array) -> Array[HouseKitParts.Laid]:
	var made: Array[HouseKitParts.Laid] = []
	var sizes: Dictionary[String, int] = {"near": 12, "middle": 6, "far": 3}
	for level: String in sizes:
		var laid := squares()
		laid.only = level
		laid.index = laid.index.slice(0, sizes[level])
		if laid.only == "near" and not errors.is_empty():
			laid.errors = [] as Array[float]
			laid.errors.assign(errors)
		made.append(laid)
	return made


func recorded_errors() -> void:
	var plain: Array = HouseKitParts.LEVEL_ERRORS
	check_eq(level_errors(levelled([])), plain, "Parts without a recorded error keep the common ones")
	check_eq(level_errors(levelled([0.1, 0.3])), [0.1, 0.3], "A level takes over at the error recorded for its parts")
	check_eq(level_errors(levelled([0.1, 0.3]), 0.5), [0.05, 0.15], "A house drawn at another scale takes its recorded errors along")
	check_eq(level_errors(levelled([0.1, 0.3]) + levelled([0.2, 0.25])), [0.2, 0.3], "Parts drawn as one take the largest error among them")
	check_eq(level_errors(levelled([0.01, 0.3]) + levelled([])), [plain[0], 0.3], "A part without a recorded error counts with the common one")
	var plan := TypedRead.dict_of(JsonFile.fixed("res://data/house_kit/hobbit/great-house.json"))
	var table := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitParts.ERRORS_PATH)), "parts")
	var recorded: Array = []
	for each: Dictionary in TypedRead.arr(plan, "placements"):
		var level := TypedRead.text(each, "only")
		if not level.is_empty():
			var part := TypedRead.text(each, "part")
			var own := TypedRead.arr(table, part.trim_suffix("-" + level))
			check(not own.is_empty(), "The table holds the errors of %s" % part)
			check_eq(HouseKitParts.errors_for(part, level), own, "%s counts with the errors of the table" % part)
			recorded.append(own)
	check_eq(HouseKitParts.errors_for("no/such-part-near", "near"), plain, "A part the table does not hold keeps the common errors")
	var levelled_nodes := 0
	for node: MeshInstance3D in poured(plan):
		if node.mesh.has_meta(GpuReadback.WHOLE):
			levelled_nodes += 1
			var held: Array = node.mesh.get_meta(GpuReadback.WHOLE)
			var own: Dictionary = held[0]
			for key: float in own:
				var known := recorded.any(func(errors: Array) -> bool: return key in errors)
				check(known, "A hobbit house changes level at an error its parts record, not at %s" % key)
		node.free()
	check(levelled_nodes > 0, "The great house draws parts with levels")


func gable_light() -> void:
	var plan := {"placements": [row("light/south-0", "gable_light", Vector3(0, 6.85, 8.0), Vector3(1.56, 4.2, 0.35),
		{"role": "cutaway", "layer": "roof", "material": "carved_wood", "colour": "e4dfd2"})]}
	check_eq(HouseKitParts.fill(plan).taken.get(0), HouseKitParts.Level.FORM, "A gable light is taken by its own far form")
	var pour := HouseKitCrown.Pour.new()
	HouseKitCrown.append_plan(plan, Vector3.ZERO, pour, pour, HouseKitCrown.Panes.new("", false))
	check_eq(pour.parts.size(), 2, "A gable light is a frame of carved wood and a pane of glass")
	check(pour.tools.is_empty() and pour.far.is_empty() and pour.plain.is_empty(), "No bare box of the plan stands in for the gable light at any level")
	pour.press()
	var drawn := 0
	for key: String in pour.kinds:
		var held: Array = pour.mesh_of(key).get_meta(GpuReadback.WHOLE, [{}])
		var own: Dictionary = held[0]
		var sizes: Array = []
		var keys := own.keys()
		keys.sort()
		for level: float in keys:
			sizes.append((own[level] as PackedInt32Array).size())
		if pour.kinds[key][0] == "glass":
			check(sizes.size() == 1 and sizes[0] > 3 and sizes[0] < (pour.parts[key][0] as HouseKitParts.Laid).index.size(), "The pane of a gable light shows only its outward faces at the far level: %s" % [sizes])
			drawn += 1
		else:
			check(sizes.size() == 2 and sizes[1] > 3 and sizes[1] < sizes[0], "The frame of a gable light keeps its outward faces at the far level: %s" % [sizes])
	check_eq(drawn, 1, "The gable light's pane is drawn")


func cube(key: String, at: Vector3, extra: Dictionary) -> Dictionary:
	var corners: Array = []
	for y: float in [0.0, 1.0]:
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			corners.append([corner.x, y, corner.y])
	var faces: Array = [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
	var made := row(key, "wall", at, Vector3.ONE, {"shape": "hull", "points": corners, "faces": faces, "material": "stone", "colour": "c9c1b0"})
	made.merge(extra, true)
	return made


func detail_rows() -> void:
	var levels := HouseKitCrown.detail_levels()
	check_eq([TypedRead.int_of(levels, "near"), TypedRead.int_of(levels, "middle"), TypedRead.int_of(levels, "whole")], [0, 1, 2], "The levels of detail are the record's own")
	var rows: Array = [cube("a", Vector3.ZERO, {}), cube("b", Vector3(2, 0, 0), {"detail": levels["middle"]}), cube("c", Vector3(4, 0, 0), {"detail": levels["near"]})]
	var counts := PackedInt32Array()
	for node: MeshInstance3D in poured({"placements": rows}):
		counts.append((GpuReadback.arrays(node.mesh, 0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
		var held: Array = node.mesh.get_meta(GpuReadback.WHOLE, [{}])
		var own: Dictionary = held[0]
		var keys := own.keys()
		keys.sort()
		check_eq(keys.size(), 2, "Rows that name their detail give a middle and a far level")
		for key: float in keys:
			counts.append((own[key] as PackedInt32Array).size() / 3)
		node.free()
	check_eq(counts, PackedInt32Array([36, 24, 12]), "A row of near detail is only in the near level, a middle row in near and middle, an unnamed row in all three")


func leaf_surfaces() -> void:
	var kit := HouseKitParts.table()
	var size := Vector3(1.5, 2.7, 0.1)
	var plank := {"material": "oak", "colour": "6b5138"}
	var plain := HouseKitParts.leaf(row("d", "door_leaf", Vector3.ZERO, size, plank), size, true, kit)
	check_eq(plain.size(), 1, "An ordinary house door's leaf is one surface")
	check(plain.size() == 1 and plain[0].material == "oak" and plain[0].colour == "6b5138", "An ordinary leaf keeps the finish of its row")
	var worn := HouseKitParts.leaf(row("d", "door_leaf", Vector3.ZERO, size, plank.merged({"role": "ruined"})), size, true, kit)
	var finishes: Array = worn.map(func(laid: HouseKitParts.Laid) -> String: return laid.material)
	finishes.sort()
	check_eq(finishes, ["brass", "oak"], "A leaf of several surfaces gives each its own finish")
	var src := {"leaf_kind": "plank"}
	var piece := row("d", "door_leaf", Vector3.ZERO, size, plank.merged({"pivot": [-0.75, 0.0, 0.0], "axis": 1.0}))
	var pose := Transform3D(Basis.IDENTITY, Vector3(0, 1.35, 0))
	var drawn := HouseKitCrown.leaf_parts(src, piece, size, pose)
	check(not drawn.is_empty() and drawn.all(func(part: Array) -> bool: return (part[0] as Mesh).get_surface_count() > 0), "An ordinary house door's leaf is drawn through the several-surface path")
	piece["role"] = "ruined"
	var gilded := HouseKitCrown.leaf_parts(src, piece, size, pose)
	check(gilded.size() > drawn.size(), "A leaf with a metal handle is drawn as one mesh per surface")
	piece["role"] = "leaf"
	piece["fittings"] = [{"at": [0.4, 0.9, 0.05], "size": [0.78, 0.1, 0.03]}, {"at": [1.39, 0.0, 0.05], "size": [0.2, 0.06, 0.03]}]
	for axis: float in [1.0, -1.0]:
		piece["axis"] = axis
		piece["pivot"] = [-0.75 * axis, 0.0, 0.0]
		var ironed := HouseKitCrown.leaf_parts(src, piece, size, pose)
		check_eq(ironed.size(), drawn.size() + 1, "The fittings of a leaf are one more mesh of it")
		var iron: Array = ironed.back()
		check(iron[1] == ironed[0][1] and iron[3] == ironed[0][3] and iron[4] == ironed[0][4], "The fittings turn about the hinge of their leaf")
		var reach := (iron[0] as Mesh).get_aabb()
		check(absf((reach.position.x if axis > 0.0 else -reach.end.x) - 0.01) < 0.001, "A strap starts at the hinge, on either hand")


func round_leaves() -> void:
	var size := Vector3(2.08, 2.0, 0.1)
	var pose := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.4, 1.14, 0.0))
	var piece := row("leaf/front/00", "door_leaf", pose.origin, size,
		{"file": "hobbit/stone-cottage-leaf", "material": "hobbit_door", "pivot": [4.4, 0.14, -1.04], "axis": 1.0,
		"surfaces": {"trim": {"material": "iron"}, "accent": {"material": "brass"}}})
	var drawn := HouseKitCrown.leaf_parts({"leaf_kind": "kit"}, piece, size, pose)
	check_eq(drawn.size(), 3, "A round leaf is its boards with their far disc, its straps and its knob")
	for part: Array in drawn:
		check_eq(part[1], drawn[0][1], "The metal of a leaf turns on the hinge of its boards")
		check_eq(part[4], drawn[0][4], "The metal of a leaf turns about the axis of its boards")
	for at: int in [1, 2]:
		var metal := drawn[at][2] as StandardMaterial3D
		check(metal != null and metal.metallic > 0.0, "The straps and the knob of a round leaf are metal")
		check(metal == HouseScans.material_for("iron" if at == 1 else "brass", ""), "The metal of a round leaf is the shared one")
		var levels: Array = (drawn[at][0] as Mesh).get_meta(GpuReadback.WHOLE, [{}])
		for error: float in levels[0]:
			var far_index: PackedInt32Array = levels[0][error]
			check(far_index.size() <= 3, "The far disc has no straps and no knob: %d" % (far_index.size() / 3))
	var mesh: Mesh = drawn[0][0]
	var held: Array = mesh.get_meta(GpuReadback.WHOLE, [{}])
	var own: Dictionary = held[0]
	check(not own.is_empty(), "A round leaf has a far level")
	var arrays := GpuReadback.arrays(mesh, 0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var middle: Vector3 = pose.origin - (drawn[0][1] as Transform3D).origin
	for error: float in own:
		var index: PackedInt32Array = own[error]
		var turned := 0
		var most := 0.0
		var least := INF
		for i: int in range(0, index.size(), 3):
			var a := vertices[index[i]]
			if (vertices[index[i + 1]] - a).cross(vertices[index[i + 2]] - a).dot(normals[index[i]]) > 0.0:
				turned += 1
			for at: int in index.slice(i, i + 3):
				var away := vertices[at] - middle
				var reach := Vector2(away.z, away.y).length()
				most = maxf(most, reach)
				least = minf(least, reach)
				check(tones[at].g > tones[at].r and tones[at].g < 0.3, "The far disc wears the paint of its leaf: %s" % tones[at])
		check(index.size() <= 60 * 3, "The far disc is light: %d" % (index.size() / 3))
		check(most < 1.03 and least > 0.95, "The far leaf is a disc about the middle of its leaf: %.3f to %.3f" % [least, most])
		check_eq(turned, 0, "Every face of the far disc looks outward")
	var carved := row("d", "door_leaf", pose.origin, size, {"file": "hobbit/great-house-leaf", "material": "hobbit_door"})
	check(HouseKitParts.disc(HouseKitParts.leaf(carved, size, true, {})) == null, "An arched leaf with a straight foot is no disc")
	check(HouseKitParts.disc(HouseKitParts.leaf(row("d", "door_leaf", Vector3.ZERO, Vector3(1.5, 2.7, 0.1)), Vector3(1.5, 2.7, 0.1), true, HouseKitParts.table())) == null,
		"A plank leaf is no disc")


func squares() -> HouseKitParts.Laid:
	var laid := HouseKitParts.Laid.new()
	for x: float in [0.0, 2.0]:
		for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]:
			laid.vertices.append(Vector3(x + corner.x, corner.y, 0))
			laid.normals.append(Vector3.BACK)
			laid.coords.append(corner)
			laid.tones.append(Color.WHITE)
	laid.index = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7])
	laid.material = "timber"
	return laid


func level_keys(bold: int, alone: bool) -> Array:
	var laid := squares()
	laid.bold = laid.index.slice(0, bold)
	laid.core = laid.bold
	laid.alone = alone
	var pour := HouseKitCrown.Pour.new()
	pour.lay(laid)
	var made := pour.mesh_of(pour.key_of(laid.material, laid.colour))
	check_eq(made.get_surface_count(), 1, "A made-up crown of laid parts is one surface")
	var held: Array = made.get_meta(GpuReadback.WHOLE, [{}])
	var own: Dictionary = held[0]
	var sizes: Array = []
	var keys := own.keys()
	keys.sort()
	for key: float in keys:
		sizes.append((own[key] as PackedInt32Array).size())
	return sizes


func floor_line() -> void:
	var kit := HouseKitParts.table()
	for hinge_left: bool in [true, false]:
		for size: Vector3 in [Vector3(1.475, 3.5, 0.1), Vector3(1.0, 2.4, 0.1), Vector3(2.0, 3.0, 0.1)]:
			var leaf := HouseKitParts.leaf(row("d", "door_leaf", Vector3.ZERO, size), size, hinge_left, kit)
			check(not leaf.is_empty() and is_equal_approx(box_of(leaf).position.y, -size.y * 0.5), "A leaf stands exactly on the floor line")
	var frame := HouseKitParts.fill({"placements": [row("d/anchor", "door", Vector3.ZERO, Vector3(4, 0, 0), {"shape": "anchor", "role": "anchor"}),
		row("d/lintel", "door", Vector3(0, 3.65, 0.1), Vector3(2.95, 0.3, 0.5)), row("d/jamb-left", "door", Vector3(-1.6, 1.9, 0.1), Vector3(0.3, 3.8, 0.5)),
		row("d/jamb-right", "door", Vector3(1.6, 1.9, 0.1), Vector3(0.3, 3.8, 0.5))]})
	check(not frame.laid.is_empty() and is_zero_approx(box_of(frame.laid).position.y), "A door set reaches down to the floor line and no further")


func bars() -> void:
	var upright := HouseKitParts.fill({"placements": [row("s", "stud", Vector3(0, 2, 0.02), Vector3(0.16, 3, 0.04), {"role": "detail"})]})
	var box := box_of(upright.laid)
	check(absf(box.size.y - 3.0) < 0.02 and box.size.x < 0.2 and is_equal_approx(box.position.z, 0.0), "A stud stands upright on the wall face")
	var tiny := HouseKitParts.fill({"placements": [row("s", "stud", Vector3.ZERO, Vector3(0.01, 0.05, 0.005), {"role": "detail"})]})
	check(tiny.taken.is_empty(), "A miniature keeps its boxes")


func unknown() -> void:
	var rows := window(1.8)
	rows.append(row("w/0-4/bay-roof", "window_hood", Vector3(0, 3, 0.2), Vector3(1.8, 0.1, 0.3)))
	var filled := HouseKitParts.fill({"placements": rows})
	check(filled.taken.is_empty() and filled.laid.is_empty(), "A bay with a row the table does not know keeps its boxes")


func fitted(rows: Array, gaps: Array[AABB]) -> Dictionary[String, Dictionary]:
	var left: Dictionary[String, Dictionary] = {}
	for each: Dictionary in rows:
		each["ground"] = true
	var plan := TypedRead.dict(HouseKitCrown.storey_plan({"placements": rows}, Vector3.DOWN * Grid.LEVEL_HEIGHT, gaps), "crown")
	for each: Dictionary in TypedRead.arr(plan, "placements"):
		left[TypedRead.text(each, "key").trim_prefix("w/0-4/")] = each
	return left


func way_through(wide: float, high: float) -> Array[AABB]:
	return [AABB(Vector3(-wide * 0.5, Grid.LEVEL_HEIGHT, -1), Vector3(wide, high, 2))]


func whole_bay() -> Array:
	return window(1.8) + [
		row("w/0-4/field-right", "plain_end", Vector3(1.55, 2, -0.15), Vector3(0.9, 4, 0.3), {"material": "plaster"}),
		row("w/0-4/field-head", "plain_end", Vector3(0, 3.65, -0.15), Vector3(2.2, 0.7, 0.3), {"material": "plaster"})]


func bays_round_ways() -> void:
	check(fitted(whole_bay(), []).has("glass"), "A window no way goes through stays")
	for wide: float in [1.1, 2.6]:
		var cut := fitted(whole_bay(), way_through(wide, 2.6))
		check(not cut.has("glass") and not cut.has("sill") and TypedRead.text(cut["anchor"], "part") == "door", "A way turns a window into a doorway")
		check(cut.has("lintel") and cut.has("field-head"), "A doorway keeps its lintel and the wall over it")
		var clear := AABB(Vector3(-wide * 0.5, 0, -1), Vector3(wide, 2.6, 2)).grow(-HouseKitParts.LEAST)
		for tail: String in cut:
			var size := HouseKitParts.point(cut[tail], "size")
			check(not clear.intersects(AABB(HouseKitParts.point(cut[tail], "origin") - size * 0.5, size)), "%s stands clear of the way" % tail)
	var door := whole_bay().filter(func(each: Dictionary) -> bool: return not each["key"] in ["w/0-4/glass", "w/0-4/sill"])
	door[0]["part"] = "door"
	check_eq(fitted(door, way_through(1.1, 2.6)).size(), door.size(), "A doorway the way fits through stays as planned")
	check(is_equal_approx(HouseKitParts.point(fitted(door, way_through(2.6, 3.4))["lintel"], "size").x, 2.6), "A wider way widens its doorway")
	portals_round_ways()


func portal_bay() -> Array:
	return [row("w/0-4/anchor", "portal", Vector3.ZERO, Vector3(4, 0, 0), {"shape": "anchor", "role": "anchor"}),
		row("w/0-4/jamb-left", "portal", Vector3(-1.275, 2.075, 0), Vector3(1.45, 4.15, 1.5)),
		row("w/0-4/jamb-right", "portal", Vector3(1.275, 2.075, 0), Vector3(1.45, 4.15, 1.5)),
		row("w/0-4/lintel", "lintel_heavy", Vector3(0, 3.375, 0), Vector3(1.1, 1.55, 1.5))]


func portals_round_ways() -> void:
	var plain := portal_bay()
	check_eq(fitted(plain, way_through(1.0, 2.5)), fitted(portal_bay(), []), "A portal the way fits through stays as planned")
	for size: Vector2 in [Vector2(2.4, 2.55), Vector2(1.0, 3.0)]:
		var cut := fitted(portal_bay(), way_through(size.x, size.y))
		check_eq(cut.size(), plain.size(), "A portal keeps both its sides and its lintel round a way of %s" % size)
		check_eq(TypedRead.text(cut["anchor"], "part"), "portal", "A portal fitted to its way is a portal still")
		var area := 0.0
		var clear := AABB(Vector3(-size.x * 0.5, 0, -1), Vector3(size.x, size.y, 2)).grow(-HouseKitParts.LEAST)
		for tail: String in ["jamb-left", "jamb-right", "lintel"]:
			var piece := HouseKitParts.point(cut[tail], "size")
			area += piece.x * piece.y
			check(not clear.intersects(AABB(HouseKitParts.point(cut[tail], "origin") - piece * 0.5, piece)), "%s stands clear of the way" % tail)
		check(is_equal_approx(area, 4.0 * 4.15 - size.x * size.y), "The wall fills its bay up to the way of %s" % size)


func hung_signs() -> void:
	var spec := {"pieces": [{"procedural": "trade_sign"}]}
	var painting := HouseScans.material_for("prancing_pony") as StandardMaterial3D
	check_eq(painting.albedo_texture.resource_path, TypedRead.text(TypedRead.dict(TypedRead.dict(JsonFile.fixed(HouseScans.MATERIALS_PATH), "materials"), "prancing_pony"), "picture"),
		"The board's picture is the one the table names")
	var worn: Array[PackedInt64Array] = []
	for time: String in ["first", "second"]:
		var holder := Node3D.new()
		MapProps.dress(holder, spec, "prancing_pony", {"position": Vector3.ZERO}, null, false)
		var painted := 0
		var ids := PackedInt64Array()
		for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
			var board := found as MeshInstance3D
			for surface: int in board.get_surface_override_material_count():
				var material: Material = board.get_surface_override_material(surface)
				painted += int(material == painting)
				if material != null:
					ids.append(material.get_instance_id())
		check_eq(painted, 1, "The %s inn sign in a street shows its painting" % time)
		worn.append(ids)
		holder.free()
	check_eq(worn[1], worn[0], "Two signs of one emblem wear the same materials, not a copy each")
