# ticket: BAKE.5
extends SceneTree

# BAKE.5 part 6, S3 step 3: a WARNING tool, never runtime. The client draws the bake's letter (CliffSide.of()); this reports where the
# final land does not back the letter, edge by edge, by the room and side it is read from (CliffSide.owner_of()):
#   closed_no_face   the bake closes the edge and the land has no steep face across it (4 of CLIFF_ALONG's 5 points step by LAND_STEP)
#   open_full_face   the bake leaves the edge open (or climb) and the land has such a face across it
# Words, readings and exits that close or open a side on a land with no face are legitimate (the bake's rules), so these are hints for
# a bake review, not failures. The measurement is the one the bake used (bake/closed_sides.py face()); the client holds none.
#
#   MUME_WORLD_FINE=TRIAL_DIR tools/godot_slot.sh ./run.sh --headless --script tools/side_closure_census.gd -- --map=$(tools/store_paths.py map) [--rows=FILE]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var rows_path: String = HeadlessWorld.argument("rows")
	var rows: PackedStringArray = []
	var counts: Dictionary = {}
	var edges: int = 0
	var seen: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var id: String = str(key)
		if layout.frame_of(id) != MapLayout.WORLD or not layout.ground.land_holds(id):
			continue
		for side: int in range(4):
			var owner: Array = CliffSide.owner_of(catalogue, overlay, id, side)
			if owner.is_empty():
				continue
			var tag: String = "%s %d" % [owner[0], owner[1]]
			if seen.has(tag):
				continue
			seen[tag] = true
			edges += 1
			var oid: String = str(owner[0])
			var oside: int = int(owner[1])
			var read: CliffSide = CliffSide.of(catalogue, overlay, oid, oside)
			var steps: int = land_steps(catalogue, oid, oside)
			var bake: bool = read.cliff()
			if bake == (steps >= CliffSide.CLIFF_POINTS):
				continue
			var label: String = "closed_no_face" if bake else "open_full_face"
			counts[label] = int(counts.get(label, 0)) + 1
			rows.append("%s %s %s" % [oid, Grid.SIDES[oside], label])
	print("side_closure_census: %d edges" % edges)
	var names: Array = counts.keys()
	names.sort()
	for name: Variant in names:
		print("  WARNING %s: %d" % [name, counts[name]])
	if not rows_path.is_empty():
		var out: FileAccess = FileAccess.open(rows_path, FileAccess.WRITE)
		out.store_string("\n".join(rows) + "\n")
		out.close()
	quit(0)

## At how many of CLIFF_ALONG's points the land's steep part across side `side` of room `id` exceeds LAND_STEP.
func land_steps(catalogue: MapCatalogue, id: String, side: int) -> int:
	var layout: MapLayout = catalogue.layout
	var ground: Callable = Placement.land_through(layout.ground, Vector3i.ZERO, RectIndex.room_transform(layout, id))
	var normal: Vector3 = CliffSide.NORMALS[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var line: Vector3 = normal * Grid.SIZE * 0.5
	var scale: float = CliffSide.land_scale(catalogue, id)
	var stepped: int = 0
	for along: float in CliffSide.CLIFF_ALONG:
		var inside: Vector3 = line - normal * CliffSide.READ_INSIDE + tangent * along
		var out: Vector3 = line + normal * CliffSide.READ_ACROSS / scale + tangent * along
		if CliffSide.steep_part(ground, inside, out, CliffSide.STEEP_SLOPE * scale) > CliffSide.LAND_STEP * scale:
			stepped += 1
	return stepped
