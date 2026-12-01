# tier: fast
extends "res://tests/ground_model_smoke.gd"

# The ground's frozen digests on a fixed test map (tests/ground_model_smoke.gd's step 8, frozen()): the user, 2026-10-04,
# "Yes, fixture". Frozen on adra.xml with the shipped layers, every data landing moved them; here the input is fixed,
# so only a change of the ground's code (or of the code that lays the map out and makes the ground's table) moves them.
#
#   ./run.sh --headless --script tests/ground_model_fixture_smoke.gd [-- --refreeze-ok]
#
# No map is needed; a --map is ignored. The fixture: tests/fixtures/ground_map.xml (42 made-up rooms: a road, fields, a
# forest and brush, a secret door, a path over two free cells, a river and a lake with its shore, a hamlet drawn as a
# miniature in its own cells, a shop behind a door as a portal with the footprint the layout fits it, hills on the
# land's rise and an outcrop raised by hand, a cave's mouth with its rooms behind and under it), laid out with
# tests/fixtures/ground_map.json as its only layer -- no shipped layer, no found.json -- on a land made up here
# (fixture_surface(): a box round the rooms, a plain with a rise in the east, the river's channel and the lake's dip;
# no file of data/world is read for it). Loaded as the game loads (LayoutPipeline.load() on a thread, then
# MapExplorer.finish_load()), the base the land took from the worker after the load (the paths on), the base worked
# out again with the paths off, and on again, are held to FROZEN_PATHS and FROZEN (frozen(), paths_turned_on()). It
# checks first that the fixture still holds every kind it is there for, so that a change to the layout's rules which
# empties one of them says so rather than freezing less.
#
# A session that changes the input on purpose runs this with --refreeze-ok (or INDEMMA_GROUND_REFREEZE=1), checks that
# nothing but the input changed, pastes the values it prints below and says old and new input hashes in the CHANGELOG.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const FIXTURE_MAP: String = "res://tests/fixtures/ground_map.xml"
const FIXTURE_LAYER: String = "res://tests/fixtures/ground_map.json"
## The made-up land's box, in MMapper cells (inclusive), and its texels to a cell.
const BOX := Rect2i(-6, -8, 22, 18)
const TEXELS: int = 2

## Frozen on 2026-10-04 (branch soil-fixture, on main cc729723's code), with the paths off: the base of the 40 rooms
## of level 0 and the cave's and the shop's footprints, 172 texels marked. The mask is FROZEN_PATHS' (a path marks no
## texel of the mask). Frozen again on 2026-10-28 (claude/red-four, main 2b95d47a3): FEAT.119 (186611a5f) draws the rules'
## cave as an instance, so its rooms leave level 0's table (40 rooms -> 37); roads and offsets unchanged. Input 8816c44e ->
## 9ab8bbd8 (paths off), fc52a621 -> 09ea25cb (paths on). Frozen again on 2026-12-01 (fix/main-reds-1201, main 128141007):
## FIX.662 (fb02cb796) owns a miniature's ground per cell, not per bounding box, which changes the base's input; the
## mask, grounds, roads and offsets are unchanged. Input 9ab8bbd8 -> 07b2d865 (paths off), 09ea25cb -> e9364bcc (paths on).
const FROZEN: Dictionary = {
	"input": "07b2d8653928c4c3aa1688863640fac6",
	"mask": "6e0fb403ef8fe6e749e15c77babb2ff0",
	"grounds": "1c98d791c8555d61997e5c219643e689",
	"roads": "fba1b028aab93a08d3bd6cdcffbd8be0",
	"offsets": "ba381b783aef42040619fd246c0b5128",
}

## The same with the paths painted (the default): 3 paths over 6 free cells.
const FROZEN_PATHS: Dictionary = {
	"input": "e9364bcc2818ef36210f3817eec2a280",
	"mask": "6e0fb403ef8fe6e749e15c77babb2ff0",
	"grounds": "fba6b15ddc0ea91fe9fd83df9de0a60e",
	"roads": "a370ad388f3bda9387c8ebc696302e34",
	"offsets": "ff5687fceab407caa18d8d85ed4cd170",
}

func reference(paths_on: bool) -> Dictionary:
	return FROZEN_PATHS if paths_on else FROZEN

## The land under the fixture: 3 units over the sea, rising 6 more east of x 6.5 to 7.5 (the hills stand on it, the road's
## east end below them), 1.5 lower along the river's channel (x 5, y 1 to 4) and 2 lower in the lake's dip (round 0.5,
## -2.5). Smooth, so the eased edges and the faces come of the rise alone. A plain colour, no classes.
static func fixture_surface() -> WorldSurfaceScript:
	var surface := WorldSurfaceScript.new()
	surface.west = BOX.position.x
	surface.south = BOX.position.y
	surface.east = BOX.end.x - 1
	surface.north = BOX.end.y - 1
	surface.width = BOX.size.x
	surface.height = BOX.size.y
	surface.texels = TEXELS
	surface.heights = made_heights(surface, TEXELS)
	# The fine grid the ground reads (GroundHeight: the bake's land is the fine grid, BAKE.15), of the same rise.
	surface.fine = made_heights(surface, WorldSurfaceScript.FINE_PER_CELL)
	surface.ground = Image.create_empty(surface.width * TEXELS, surface.height * TEXELS, false, Image.FORMAT_RGB8)
	surface.ground.fill(Color(0.42, 0.45, 0.34))
	surface.ground.generate_mipmaps()
	surface.info = {"schema": WorldSurfaceScript.SCHEMA, "made_up": "tests/ground_model_fixture_smoke.gd"}
	surface.loaded = true
	return surface

## The fixture's land (fixture_surface()) as an image of `per` points to a cell, each at its middle, rows from the north.
static func made_heights(surface: WorldSurfaceScript, per: int) -> Image:
	var image := Image.create_empty(surface.width * per, surface.height * per, false, Image.FORMAT_RH)
	for j: int in range(surface.height * per):
		for i: int in range(surface.width * per):
			# The point's middle in cells, x east and y north (rows run from the north).
			var x: float = surface.west + (i + 0.5) / per - 0.5
			var y: float = surface.north - (j + 0.5) / per + 0.5
			var h: float = 3.0 + 6.0 * smoothstep(6.5, 7.5, x)
			h -= 1.5 * exp(-pow(x - 5.0, 2.0) / 0.3) * smoothstep(0.4, 1.0, y) * (1.0 - smoothstep(4.0, 4.6, y))
			h -= 2.0 * exp(-(pow(x - 0.5, 2.0) + pow(y + 2.5, 2.0)) / 1.2)
			image.set_pixel(i, j, Color(h, 0.0, 0.0))
	return image

func run() -> void:
	strict = true
	OS.low_processor_usage_mode_sleep_usec = 0
	var opts := LayoutPipeline.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	opts.ground_prep = GroundModel.prepare
	opts.ground_warm = GroundModel.warm_stage
	opts.check_edits = false
	opts.use_rules_cache = false
	opts.surface = fixture_surface()
	var layers: Array[String] = [FIXTURE_LAYER]
	var map_path: String = ProjectSettings.globalize_path(FIXTURE_MAP)
	LayoutPipeline.warm()
	var loader := Thread.new()
	loader.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, layers, opts))
	var laid: LayoutPipeline.LayoutResult = loader.wait_to_finish()
	check(laid.error.is_empty() and laid.catalogue != null, "the fixture is laid out: %s" % laid.error)
	if not laid.error.is_empty() or laid.catalogue == null:
		end_test(1)
		return
	var catalogue: MapCatalogue = laid.catalogue
	check(laid.overlay.sources.size() == 1, "the fixture's layer is the only one laid over it: %s" % [laid.overlay.sources])
	check(catalogue.layout.has_land(), "the rooms stand on the made-up land")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:101"
	app.startup_watch.finish_load({"catalogue": catalogue, "overlay": laid.overlay, "map_path": map_path, "overlay_path": "",
		"stale": {}, "dead_positions": [], "surface": laid.surface, "laid": laid})
	app.window.radius = WINDOW_RADIUS
	await settle()
	var terrain: Node3D = app.world_terrain
	check(terrain.visible and terrain.level == 0 and not terrain.takeup.base.mask.is_empty() and app.window.active_frame == MapLayout.WORLD,
		"the land is drawn on level 0 with its base: visible %s, level %d, frame %s" % [terrain.visible, terrain.level, app.window.active_frame])
	kinds_held(terrain, catalogue)
	frozen(terrain, catalogue, "after the load")
	await paths_turned_on(terrain, catalogue)
	end_test(1 if failed else 0)

## The fixture still holds every kind it is there for, on level 0 and in the base: the ground types of a field, a forest,
## the hills' rock, paving, deep and shallow water; a road; a secret door; a path's painted cells; a footprint; a room
## raised by hand and one raised by the land; the miniature, the portal and a space the rules found for the cave.
func kinds_held(terrain: Node3D, catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var table: GroundModel.GroundTable = app.window.horizon.ground_table(catalogue)
	check(table != null, "the level's table is made")
	if table == null:
		return
	var kinds: Dictionary[int, int] = {}
	for kind: int in table.kinds:
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	var roads: int = 0
	for widths: Color in table.roads:
		roads += 1 if widths.r > 0.0 or widths.g > 0.0 or widths.b > 0.0 or widths.a > 0.0 else 0
	var secret: int = 0
	for flag: int in table.secret:
		secret += flag
	var base: GroundRaster.Base = terrain.takeup.base
	var spaces: Array = (base.space_cells as Dictionary).keys()
	var path_cells: int = 0
	for row: GroundModel.PathRow in base.paths:
		path_cells += row.cells.size()
	var land_rise: float = layout.ground.room_floor("171") - layout.ground.room_floor("101")
	print("Ground model fixture: %d rooms on level 0, kinds %s, %d with roads, %d secret, %d paths over %d cells, footprints %s, spaces %s, %d texels marked; floors: road %.2f, hills %.2f, outcrop %.2f (elevation %.2f)" % [
		table.ids.size(), kinds, roads, secret, base.paths.size(), path_cells, spaces, SpaceNesting.space_ids(layout), terrain.takeup.mask_texels,
		layout.ground.room_floor("101"), layout.ground.room_floor("171"), layout.ground.room_floor("174"), layout.ground.raise_of("174")])
	for kind: int in [0, 1, 2, 3, 4, 5]:
		check(kinds.has(kind), "level 0 has ground of type %d (GroundEdges.TYPES)" % kind)
	check(roads > 0 and secret > 0, "and roads (%d), one through a secret door (%d)" % [roads, secret])
	check(base.paths.size() > 0 and path_cells > 0, "the base paints a path over free cells: %d paths, %d cells" % [base.paths.size(), path_cells])
	check(not spaces.is_empty(), "a footprint stands on level 0: %s" % [spaces])
	check(not layout.space(&"hamlet:fixture").is_empty() and not layout.space(&"shop:fixture").is_empty(), "the miniature and the portal are laid out")
	check(layout.space_of("182") != MapLayout.WORLD and layout.space_of("185") != MapLayout.WORLD,
		"the cave's rooms are a space of their own: %s, %s" % [layout.space_of("182"), layout.space_of("185")])
	check(land_rise > 2.0, "the hills stand on the land's rise above the road: %.2f" % land_rise)
	# CUT (step 2b): "rooms at the land's edge are eased down to it" (TerrainFacts.eased_edge()) and "the outcrop is raised by
	# hand" (elevation_of("174") == 2.5 from the fixture layer's `elevation`). The world is the grid's since step 2b: no
	# world room is raised off its land (SpaceElevation.solve() skips its pairs), may_ease() is false and eased_edge() empty
	# on storey 0. The height of a made-up outcrop is the land's now, the bake's in the game (step 3).
