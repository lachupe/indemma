extends "res://tools/lib/tool_base.gd"

# The rock lids (LocalSpaceRoot.build_cap(), RockMass): every miniature under rock or natural, built alone as the window builds it,
# and whether it gets its rock, why or why not, how many cells it covers, its massif, the rooms' floors round it, its colour, and
# massif cells two lids both take. Headless; prints, writes --out= (JSON) if given.
#
#   ./run.sh --headless --script tools/rock_lids_probe.gd -- --map=$(tools/store_paths.py map) [--out=FILE]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const STEEP_DEGREES: int = 75

## The share of a rock's own surface (its first surface: the hill and its mouth's face, not the pieces on it) steeper than
## STEEP_DEGREES, by area.
static func steep_share(mesh: Mesh) -> float:
	if mesh == null or mesh.get_surface_count() == 0:
		return 0.0
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var limit: float = cos(deg_to_rad(STEEP_DEGREES))
	var all: float = 0.0
	var steep: float = 0.0
	for k: int in range(0, indices.size() - 2, 3):
		var cross: Vector3 = (points[indices[k + 1]] - points[indices[k]]).cross(points[indices[k + 2]] - points[indices[k]])
		var area: float = cross.length() * 0.5
		if area <= 0.0:
			continue
		all += area
		if absf(cross.normalized().y) < limit:
			steep += area
	return steep / maxf(all, 0.0001)

func run() -> void:
	var out: String = ""
	out = HeadlessWorld.argument("out", out)
	var world: Node = load("res://scenes/world.tscn").instantiate()
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	if not await await_until(func() -> bool: return not world.loading, 300.0, "the map load"):
		end_test(1)
		return
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = catalogue.layout
	var window: MapWindow = world.window
	var found: Array = []
	var counts: Dictionary = {}
	var taken: Dictionary = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "miniature" or not SpaceEntries.front_stair(record).is_empty():
			continue
		var space := LocalSpaceRoot.new()
		window.add_child(space)
		space.configure(catalogue, window.overlay, id, window.buildings, Vector3i.ZERO, StringName(str(record.get("parent", MapLayout.WORLD))))
		var rocky: bool = space.natural or space.under_rock()
		if not rocky:
			space.queue_free()
			continue
		var reason: String = "natural" if space.natural else "under rock"
		var state: String = "rock" if space.cap != null else ("model" if space.shell != null else ("town, refused" if space.cap_refused() else "none"))
		counts[state] = int(counts.get(state, 0)) + 1
		var entry: Dictionary = {"space": str(id), "name": str(record.get("name", "")), "anchor": SpaceEntries.front_room(record), "reason": reason,
			"state": state, "town": space.in_town(), "words_rock": space.words_say_rock()}
		if space.cap != null:
			var massif: Array = space.cap.get_meta("massif", [])
			entry["cells"] = int(space.cap.get_meta("cells", 0))
			entry["massif"] = massif.size()
			entry["floors"] = int(space.cap.get_meta("floors", 0))
			entry["colour_before"] = ((space.look()["tint"] as Color) * RockMass.ROCK_TONE).to_html(false)
			entry["colour"] = space.rock_colour(space.look()["tint"] as Color).to_html(false)
			entry["steep"] = snappedf(steep_share(space.cap.mesh), 0.001)
			for cell: Variant in massif:
				var key: String = str(cell)
				if taken.has(key):
					entry["shares"] = str(taken[key])
				taken[key] = str(id)
		found.append(entry)
		checks_run += 1
		space.queue_free()
	print("rock lids: %s" % [counts])
	var colours: Dictionary = {}
	var before: Dictionary = {}
	for entry: Dictionary in found:
		if entry.has("colour"):
			colours[entry["colour"]] = true
			before[entry["colour_before"]] = true
		if str(entry["state"]) == "town, refused" or entry.has("shares"):
			print("  %s" % [entry])
	print("rock lids: %d colours over %d lids (the anchor's palette alone: %d)" % [colours.size(), int(counts.get("rock", 0)), before.size()])
	# The lid-shape check (height/mesh): how much of each rock's area stands steeper than STEEP_DEGREES, a face as a box's.
	var steepest: Array = found.filter(func(e: Dictionary) -> bool: return e.has("steep"))
	steepest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["steep"]) > float(b["steep"]))
	var total: float = 0.0
	for entry: Dictionary in steepest:
		total += float(entry["steep"])
	print("rock lids: area steeper than %d degrees, mean %.3f over %d lids" % [STEEP_DEGREES, total / maxf(steepest.size(), 1.0), steepest.size()])
	for entry: Dictionary in steepest.slice(0, 6):
		print("  steepest: %s %s (anchor %s) %.3f" % [entry["space"], entry["name"], entry["anchor"], float(entry["steep"])])
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("massif", 0)) + int(a.get("cells", 0)) > int(b.get("massif", 0)) + int(b.get("cells", 0)))
	for entry: Dictionary in found.slice(0, 8):
		print("  largest: %s" % [entry])
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(found, " "))
		file.close()
	end_test(0)
