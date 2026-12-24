extends SceneTree

# The land-loaded equivalence check (TODO T.11): what the rooms of the world do WITH THE LAND UNDER THEM, one line a
# room, so that two builds of the code can be compared before and after a change to anything that reads the land:
# the easing (TerrainFacts.eases(), land_edge()), the land across a side (GroundEdges.land_spans()), the faces and
# plinths against the land (MapRoomView.steps_of()).
#
# tools/room_signatures.gd cannot see such a change. It loads through MapReportTool.load_map(), which drops the
# pipeline's result and with it the WorldSurface: the layout holds only a Callable of its height_at(), which does not
# keep it alive, so MapLayout.has_land() is false afterwards, eases() is false for every room and no face stands
# against the land. This tool keeps the surface (load_world()) and refuses to run where has_land() is false.
#
# Per drawn room of the world's frame on the level asked for (0), tab-separated (FIELDS):
#   id, cell, eases, land_edge (a hash, - where it does not ease), land_spans (a hash),
#   and where the room was built: sides (a letter a side, west north east south: . nothing, F a face against the land,
#   f a face to a room, P a plinth, c a climb, s any other step), floor (the floor meshes' boxes), faces (the steps'
#   numbers and the face and plinth meshes' boxes), signature (RoomSignatures.signature_of(): walls, openings, the
#   floor's parameters, the markers); - in the four where it was not built; then its name.
# Built: every room listed with --build; else a seeded sample (--sample=N, 400) of the listed rooms with an empty cell
# beside them, where the land meets a room. The file holds no path and no time, so `cmp` works on two runs of one build too.
# tests/land_signatures_smoke.gd holds the reading and the comparing; no test holds the collecting.
#
# --against=FILE compares with a file written earlier: every room that differs is printed (id, name, cell, the fields
# and both values), a room in one file only counts as differing, the built fields are compared where both files built
# the room. Exit codes: 0 written and nothing differs; 1 rooms differ, or the land is not loaded, or the map does not
# load; 2 a usage error.
#
# The layers are the shipped ones, or --overlay=PATH (once or more) laid over them, as tools/map_report.gd takes them.
# It writes nothing but --out; give it a scratch user:// (XDG_DATA_HOME) while the game runs, and run it at nice 19
# (run.sh does) under tools/godot_slot.sh.
#
#   ./run.sh --headless --script tools/land_signatures.gd -- --map=/path/to/arda.xml --out=FILE [--against=FILE]
#       [--build | --sample=N] [--level=N|all] [--cells=x0,y0,x1,y1] [--rooms=N] [--overlay=PATH] [--show=N]
#
# On adra.xml (2026-10-02, at nice 19): level 0, 21,591 rooms, in about 27 s with the sample; --level=all --build, 21,680
# rooms every one built, in about 7 minutes.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const RoomSignatures = preload("res://tools/room_signatures.gd")

## A line's fields, in order; the name is last and is never compared.
const FIELDS: Array[String] = ["id", "cell", "eases", "land_edge", "land_spans", "sides", "floor", "faces", "signature", "name"]
## What the land decides without a view.
const LAND_FIELDS: Array[String] = ["cell", "eases", "land_edge", "land_spans"]
## What the built room shows; NOT_BUILT in all four where it was not built.
const BUILT_FIELDS: Array[String] = ["sides", "floor", "faces", "signature"]
const NOT_BUILT: String = "-"
## The sample built without --build, and its seed.
const SAMPLE: int = 400
const SEED: int = 2718
## How many differing rooms --against prints (--show=N).
const SHOW: int = 200
const DONE: int = 0
const DIFFERS: int = 1
const USAGE: int = 2

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = ""
	var out: String = ""
	var against: String = ""
	var build_all: bool = false
	var sample_size: int = SAMPLE
	var levels: Array[int] = [0]
	var cells := Rect2i()
	var limit: int = 0
	var show: int = SHOW
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for argument: String in arguments:
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
		elif argument.begins_with("--out="): out = argument.trim_prefix("--out=")
		elif argument.begins_with("--against="): against = argument.trim_prefix("--against=")
		elif argument == "--build": build_all = true
		elif argument.begins_with("--sample="): sample_size = maxi(int(argument.trim_prefix("--sample=")), 0)
		elif argument.begins_with("--rooms="): limit = maxi(int(argument.trim_prefix("--rooms=")), 0)
		elif argument.begins_with("--show="): show = maxi(int(argument.trim_prefix("--show=")), 0)
		elif argument.begins_with("--level="):
			var word: String = argument.trim_prefix("--level=")
			levels.clear()
			if word != "all":
				levels.append(int(word))
		elif argument.begins_with("--cells="):
			var numbers: PackedStringArray = argument.trim_prefix("--cells=").split(",")
			if numbers.size() != 4:
				return usage("--cells wants x0,y0,x1,y1 (cells of the world, both corners included)")
			var low := Vector2i(mini(int(numbers[0]), int(numbers[2])), mini(int(numbers[1]), int(numbers[3])))
			var high := Vector2i(maxi(int(numbers[0]), int(numbers[2])), maxi(int(numbers[1]), int(numbers[3])))
			cells = Rect2i(low, high - low + Vector2i.ONE)
		elif not argument.begins_with("--overlay="):
			return usage("unknown argument %s" % argument)
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		return usage("give --map=<the MMapper XML map>%s" % ("" if map_path.is_empty() else "; not found: " + map_path))
	if out.is_empty():
		return usage("give --out=FILE")
	if against == out:
		return usage("--against and --out name the same file")
	# Read before anything is written, and before the minutes the load and the builds take.
	var earlier: Dictionary = {}
	if not against.is_empty():
		earlier = read(against)
		if earlier.has("error"):
			return usage(str(earlier["error"]))
	var started: int = Time.get_ticks_msec()
	print("land_signatures: started %s, map %s" % [Time.get_time_string_from_system(), map_path])
	var named: Array[String] = HeadlessWorld.overlays(arguments)
	var world: Dictionary = load_world(map_path, HeadlessWorld.stack(named), "" if named.is_empty() else named[named.size() - 1])
	if world.has("error"):
		printerr("land_signatures: the map does not load: %s" % world["error"])
		return end(DIFFERS, started)
	var catalogue: MapCatalogue = world["catalogue"]
	var overlay: MapOverlay = world["overlay"]
	if not catalogue.layout.has_land():
		printerr("land_signatures: THE LAND IS NOT LOADED (MapLayout.has_land() is false): %s. Nothing written; without the land this check says nothing." % world["land"])
		return end(DIFFERS, started)
	var ids: Array[String] = listed(catalogue, levels, cells, limit)
	var building: Array[String] = ids if build_all else sample(catalogue, ids, sample_size)
	print("land_signatures: the land is loaded; %d rooms of %s%s, %d of them built (%s); loaded in %.1f s" % [ids.size(),
		"every level" if levels.is_empty() else "level %d" % levels[0], "" if not cells.has_area() else " in cells %s to %s" % [cells.position, cells.end - Vector2i.ONE],
		building.size(), "--build" if build_all else "the sample", (Time.get_ticks_msec() - started) / 1000.0])
	var lines: PackedStringArray = collect(catalogue, overlay, ids, building, self, true)
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		printerr("land_signatures: cannot write %s" % out)
		return end(USAGE, started)
	file.store_string(header(levels, ids.size(), building.size()) + "\n".join(lines) + "\n")
	file.close()
	print("land_signatures: %d rooms written to %s" % [ids.size(), out])
	var code: int = DONE
	if not against.is_empty():
		var answer: Dictionary = compare(earlier["rooms"], parse(lines), show)
		for line: String in answer["lines"]:
			print(line)
		print("land_signatures: against %s: %d rooms compared, %d differ%s; built in both files %d, in one only %d (not compared there)" % [against,
			int(answer["compared"]), int(answer["differing"]), "" if (answer["by_field"] as Dictionary).is_empty() else " %s" % answer["by_field"],
			int(answer["built_both"]), int(answer["built_one"])])
		if int(answer["differing"]) > 0:
			code = DIFFERS
	end(code, started)

func usage(why: String) -> void:
	printerr("land_signatures: %s" % why)
	printerr("  ./run.sh --headless --script tools/land_signatures.gd -- --map=MAP --out=FILE [--against=FILE] [--build | --sample=N] [--level=N|all] [--cells=x0,y0,x1,y1] [--rooms=N] [--overlay=PATH] [--show=N]")
	quit(USAGE)

func end(code: int, started: int) -> void:
	print("land_signatures: ended %s after %.1f s, exit %d" % [Time.get_time_string_from_system(), (Time.get_ticks_msec() - started) / 1000.0, code])
	quit(code)

## The map laid out as the game's load lays it out (LayoutPipeline.load() and commit(), with the game's seeding of
## the rooms' accents), on `layers`, the last of them the edited one where `edited` names it: {"catalogue",
## "overlay", "surface", "land"} or {"error"}. "surface" is the land the pipeline read: THE CALLER KEEPS THE
## DICTIONARY while it asks anything of the layout, since the layout's sampler does not keep the surface alive
## (tools/geo_tool.gd's load_world() says the same); "land" says in words whether the rooms stand on it.
static func load_world(map_path: String, layers: Array[String], edited: String = "") -> Dictionary:
	var options := LayoutPipeline.Options.new()
	options.edited_path = edited
	options.check_edits = false
	options.seeding = RoomSeeding.seeded_items
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, options)
	if not result.error.is_empty():
		return {"error": result.error}
	LayoutPipeline.commit(result)
	var land: String = "the rooms stand on it"
	if result.surface == null or not result.surface.loaded:
		land = "no land was read: %s" % (result.surface.error if result.surface != null else "no surface")
	elif not result.layout.has_land():
		land = "the land was not made for this map"
	return {"catalogue": result.catalogue, "overlay": result.overlay, "surface": result.surface, "land": land}

## The drawn rooms of the world's frame on `levels` (every level when empty), in `cells` (everywhere when it has no
## area), sorted by id; with `limit`, that many of them spread evenly over the sorted list.
static func listed(catalogue: MapCatalogue, levels: Array[int], cells: Rect2i, limit: int = 0) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var ids: Array[String] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or not catalogue.drawn(id):
			continue
		var cell: Vector3i = layout.cell_of(id)
		if (levels.is_empty() or levels.has(cell.z)) and (not cells.has_area() or cells.has_point(Vector2i(cell.x, cell.y))):
			ids.append(id)
	ids.sort()
	if limit <= 0 or ids.size() <= limit:
		return ids
	var spread: Array[String] = []
	for i: int in range(limit):
		spread.append(ids[i * ids.size() / limit])
	return spread

## The rooms built without --build: `count` of `ids`, seeded, among those with an empty cell of the world beside them
## (nobody stands there: the land, or a footprint), which is where a room meets the land. In the order of `ids`.
static func sample(catalogue: MapCatalogue, ids: Array[String], count: int) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var beside_land: Array[String] = []
	for id: String in ids:
		var cell: Vector3i = layout.cell_of(id)
		for side: int in range(4):
			if layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side]).is_empty():
				beside_land.append(id)
				break
	if beside_land.size() <= count:
		return beside_land
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var chosen: Dictionary[String, bool] = {}
	while chosen.size() < count:
		chosen[beside_land[rng.randi_range(0, beside_land.size() - 1)]] = true
	return beside_land.filter(func(id: String) -> bool: return chosen.has(id))

## The lines of `ids` (FIELDS, tab-separated), the rooms of `building` built alone as tools/room_signatures.gd builds
## them and signed (built_fields()). `tree` holds the views while they are signed. With `telling`, a line every
## 5,000 rooms.
static func collect(catalogue: MapCatalogue, overlay: MapOverlay, ids: Array[String], building: Array[String], tree: SceneTree,
		telling: bool = false) -> PackedStringArray:
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var wanted: Dictionary[String, bool] = {}
	for id: String in building:
		wanted[id] = true
	var lines: PackedStringArray = []
	for id: String in ids:
		var row: Dictionary = land_fields(catalogue, id)
		row.merge(built_fields(catalogue, overlay, id, buildings, tree) if wanted.has(id) else not_built())
		row["id"] = id
		row["name"] = str((catalogue.rooms[id] as Dictionary).get("name", "")).replace("\t", " ").replace("\n", " ")
		var words: PackedStringArray = []
		for field: String in FIELDS:
			words.append(str(row[field]))
		lines.append("\t".join(words))
		if telling and lines.size() % 5000 == 0:
			print("land_signatures: %d of %d rooms at %s" % [lines.size(), ids.size(), Time.get_time_string_from_system()])
	return lines

## What the land decides for a room without a view (LAND_FIELDS).
static func land_fields(catalogue: MapCatalogue, id: String) -> Dictionary:
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var edge: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
	var numbers: PackedStringArray = []
	for value: float in edge:
		numbers.append("%.4f" % value)
	var spans: Array = catalogue.layout.ground.land_spans(id)
	return {"cell": "%d,%d,%d" % [cell.x, cell.y, cell.z], "eases": "1" if TerrainFacts.eases(catalogue, id) else "0",
		"land_edge": NOT_BUILT if edge.is_empty() else short(" ".join(numbers)), "land_spans": short(str(spans))}

static func not_built() -> Dictionary:
	var row: Dictionary = {}
	for field: String in BUILT_FIELDS:
		row[field] = NOT_BUILT
	return row

## What a room built alone shows (BUILT_FIELDS): its sides' steps as letters, its floor meshes' boxes, its steps'
## numbers with its face and plinth meshes' boxes, and RoomSignatures.signature_of()'s hash.
static func built_fields(catalogue: MapCatalogue, overlay: MapOverlay, id: String, buildings: BuildingIndex, tree: SceneTree) -> Dictionary:
	var view := MapRoomView.new()
	tree.root.add_child(view)
	view.build_map_room(catalogue, overlay, id, buildings)
	var sides: String = ""
	var faces: PackedStringArray = []
	for side: int in range(4):
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		sides += side_letter(step)
		if not step.is_empty():
			faces.append("%d|%s|%s|%s|%s|%s|%.3f|%.3f" % [side, step.get("room", ""), step.get("face", false), step.get("climb", false),
				step.get("plinth", false), step.get("joined", false), float(step.get("rise", 0.0)), float(step.get("ground", 0.0))])
	var floors: PackedStringArray = []
	for child: Node in RoomGroundFrame.ground_node(view).get_children():
		var floor_view := child as MeshInstance3D
		if floor_view != null and str(floor_view.name).begins_with("TerrainSurface") and floor_view.mesh != null:
			floors.append(str(floor_view.mesh.get_aabb()))
	if view.floor_undrawn:
		var held: Variant = view.get_meta("floor_mesh") if view.has_meta("floor_mesh") else null
		var keys: Array = view.floor_inputs.keys()
		keys.sort()
		var facts: PackedStringArray = []
		for key: Variant in keys:
			var value: Variant = view.floor_inputs[key]
			facts.append("%s=%s" % [key, "object" if value is Object else str(value)])
		floors.append("undrawn %s %s %s" % [str((held as ArrayMesh).get_aabb()) if held is ArrayMesh else "-", str(view.floor_transform),
			",".join(facts).hash()])
	for pattern: String in ["Face*", "Plinth*"]:
		for holder: Node in view.find_children(pattern, "", true, false):
			var meshes: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
			if holder is MeshInstance3D:
				meshes.push_front(holder)
			for rock: Node in meshes:
				if (rock as MeshInstance3D).mesh != null:
					faces.append("%s %s" % [holder.name, (rock as MeshInstance3D).mesh.get_aabb()])
	var signed: Dictionary = RoomSignatures.signature_of(view, catalogue.layout.size_of(id) != Vector2i.ONE)
	view.free()
	return {"sides": sides, "floor": short(" ".join(floors)), "faces": short("; ".join(faces)), "signature": str(signed["hash"]).left(16)}

## A side's step (MapRoomView.side_steps) as a letter: . nothing, P a plinth, F a face against the land (nobody
## across), f a face to a room, c a climb, s any other step.
static func side_letter(step: Dictionary) -> String:
	if step.is_empty():
		return "."
	if bool(step.get("plinth", false)):
		return "P"
	if bool(step.get("face", false)):
		return "F" if str(step.get("room", "")).is_empty() else "f"
	return "c" if bool(step.get("climb", false)) else "s"

static func short(text: String) -> String:
	return text.sha256_text().left(16)

## The file's head: what the lines are. No path and no time, so that two runs can be compared byte for byte.
static func header(levels: Array[int], rooms: int, built: int) -> String:
	return "# land_signatures 1: %s, %d rooms, %d built\n# %s\n" % ["every level" if levels.is_empty() else "level %d" % levels[0], rooms, built,
		"\t".join(PackedStringArray(FIELDS))]

## The rooms of lines as collect() gives them, by id: each its fields by name.
static func parse(lines: PackedStringArray) -> Dictionary:
	var rooms: Dictionary = {}
	for line: String in lines:
		if line.is_empty() or line.begins_with("#"):
			continue
		var words: PackedStringArray = line.split("\t")
		if words.size() < FIELDS.size():
			continue
		var row: Dictionary = {}
		for i: int in range(FIELDS.size()):
			row[FIELDS[i]] = words[i]
		rooms[words[0]] = row
	return rooms

## A file this tool wrote: {"rooms": parse()'s} or {"error"}.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "not found: %s" % path}
	var text: String = FileAccess.get_file_as_string(path)
	if not text.begins_with("# land_signatures "):
		return {"error": "%s is not a file land_signatures wrote" % path}
	return {"rooms": parse(text.split("\n"))}

## `after` against `before` (parse()'s rooms): {"lines": a line for each differing room, `show` of them at most;
## "compared", "differing"; "by_field": how many rooms differ in each field; "built_both" and "built_one": the rooms
## built in both files, whose built fields are compared, and in one only, where they are not}.
static func compare(before: Dictionary, after: Dictionary, show: int = SHOW) -> Dictionary:
	var ids: Dictionary[String, bool] = {}
	for id: String in before:
		ids[id] = true
	for id: String in after:
		ids[id] = true
	var sorted: Array[String] = ids.keys()
	sorted.sort()
	var lines: PackedStringArray = []
	var by_field: Dictionary = {}
	var differing: int = 0
	var built_both: int = 0
	var built_one: int = 0
	for id: String in sorted:
		var told: PackedStringArray = []
		var row: Dictionary = after.get(id, before.get(id, {}))
		if not before.has(id) or not after.has(id):
			var which: String = "only in the new file" if after.has(id) else "only in the earlier file"
			by_field[which] = int(by_field.get(which, 0)) + 1
			told.append(which)
		else:
			var old: Dictionary = before[id]
			var fields: Array[String] = LAND_FIELDS.duplicate()
			var built_old: bool = str(old["signature"]) != NOT_BUILT
			var built_new: bool = str(row["signature"]) != NOT_BUILT
			if built_old and built_new:
				built_both += 1
				fields.append_array(BUILT_FIELDS)
			elif built_old or built_new:
				built_one += 1
			for field: String in fields:
				if str(old[field]) != str(row[field]):
					by_field[field] = int(by_field.get(field, 0)) + 1
					told.append("%s %s -> %s" % [field, old[field], row[field]])
		if told.is_empty():
			continue
		differing += 1
		if lines.size() < show:
			lines.append("  %s %s at %s: %s" % [id, row.get("name", ""), row.get("cell", ""), "; ".join(told)])
		elif lines.size() == show:
			lines.append("  ... and more (--show=N for more than %d)" % show)
	return {"lines": lines, "compared": sorted.size(), "differing": differing, "by_field": by_field, "built_both": built_both, "built_one": built_one}
