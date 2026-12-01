extends SceneTree

# What the surface owns (R2, docs/tasks/archive/height-field/render.md): loads the map and the land, then prints per reported place whether
# its room is on the surface and retires its plate, and why not; and over the owned area a count by reason.
#
#   MUME_WORLD_FINE=DIR MUME_SURFACE=off|data|all ./run.sh --headless --script res://tools/surface_owns_probe.gd -- --map=$(tools/store_paths.py map) [--rooms=8186,8569] [--dump=retired.json]  (the cells of the rooms that retire their plate, for tools/see_through.py --retired)

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const PLACES: String = "8186,7625,7623,8083,8551,8569,8490,8256,15251,15274,118738,8207,8088"

func _initialize() -> void:
	call_deferred("run")

func why(catalogue: MapCatalogue, id: String) -> String:
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	if not catalogue.rooms.has(id):
		return "no such room"
	if ground == null or not ground.owns_any():
		return "nothing owned"
	var cell: Vector3i = layout.cell_of(id)
	if not MapElevation.on_grid(layout, id):
		return "not on the grid (storey or frame)"
	if not ground.owns(Vector2i(cell.x, cell.y)):
		return "cell not owned"
	if ground.is_fixed(id):
		return "fixed (a deck)"
	if layout.terrain_of(id) in GroundHeight.PLATE_TERRAINS:
		return "terrain " + str(layout.terrain_of(id))
	return "retired"

func run() -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	var map_path: String = ""
	var places: String = PLACES
	map_path = HeadlessWorld.argument("map", map_path)
	places = HeadlessWorld.argument("rooms", places)
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	print("OWNS source=", ground.surface.owned_source if ground != null and ground.surface != null else "-", " cells=", ground.surface.owned_cells if ground != null and ground.surface != null else 0)
	for id: String in places.split(","):
		print("OWNS room ", id, " ", catalogue.field(id, "terrain", "?"), ": ", why(catalogue, id))
	var dump: String = ""
	dump = HeadlessWorld.argument("dump", dump)
	var retired: Array = []
	var reasons: Dictionary = {}
	for id: String in catalogue.rooms:
		var cell: Vector3i = layout.cell_of(id)
		if ground != null and ground.owns(Vector2i(cell.x, cell.y)) and MapElevation.on_grid(layout, id):
			var reason: String = why(catalogue, id)
			reasons[reason] = int(reasons.get(reason, 0)) + 1
			if reason == "retired":
				retired.append([cell.x, cell.y])
	if not dump.is_empty():
		var file: FileAccess = FileAccess.open(dump, FileAccess.WRITE)
		file.store_string(JSON.stringify({"cells": retired}))
		file.close()
	for reason: String in reasons:
		print("OWNS owned-area rooms ", reason, ": ", reasons[reason])
	print("OWNS done")
	quit(0)
