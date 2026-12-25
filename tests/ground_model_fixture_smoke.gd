# tier: fast
extends "res://tests/ground_model_smoke.gd"


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const FIXTURE_MAP: String = "res://tests/fixtures/ground_map"
const FIXTURE_LAYER: String = "res://tests/fixtures/ground_map.json"
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ALOFT_CASES: String = "res://tests/fixtures/parity/aloft_floor.json"
const BOX := Rect2i(-6, -8, 22, 18)
const TEXELS: int = 2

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
	surface.fine = made_heights(surface, WorldSurfaceScript.FINE_PER_CELL)
	surface.ground = Image.create_empty(surface.width * TEXELS, surface.height * TEXELS, false, Image.FORMAT_RGB8)
	surface.ground.fill(Color(0.42, 0.45, 0.34))
	surface.ground.generate_mipmaps()
	surface.info = {"schema": WorldSurfaceScript.SCHEMA, "made_up": "tests/ground_model_fixture_smoke.gd"}
	BakedFixture.whole_land(surface)
	surface.loaded = true
	return surface

static func made_heights(surface: WorldSurfaceScript, per: int) -> Image:
	var image := Image.create_empty(surface.width * per, surface.height * per, false, Image.FORMAT_RH)
	for j: int in range(surface.height * per):
		for i: int in range(surface.width * per):
			var x: float = surface.west + (i + 0.5) / per - 0.5
			var y: float = surface.north - (j + 0.5) / per + 0.5
			var h: float = 3.0 + 6.0 * smoothstep(6.5, 7.5, x)
			h -= 1.5 * exp(-pow(x - 5.0, 2.0) / 0.3) * smoothstep(0.4, 1.0, y) * (1.0 - smoothstep(4.0, 4.6, y))
			h -= 2.0 * exp(-(pow(x - 0.5, 2.0) + pow(y + 2.5, 2.0)) / 1.2)
			image.set_pixel(i, j, Color(h, 0.0, 0.0))
	return image

func run() -> void:
	OS.low_processor_usage_mode_sleep_usec = 0
	check_aloft()
	var opts := LayoutPipeline.Options.new()
	opts.seeding = RoomSeeding.seeded_items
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
	check_eq(BakedFixture.layout(catalogue, laid.overlay), "", "the fixture's layout is baked")
	check_eq(BakedFixture.ways(catalogue, laid.overlay), "", "the fixture's edges and ways are baked")
	check(laid.overlay.sources.size() == 1, "the fixture's layer is the only one laid over it: %s" % [laid.overlay.sources])
	check(catalogue.layout.has_land(), "the rooms stand on the made-up land")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:101"
	app.startup_watch.finish_load(StartupWatch.load_result(catalogue, laid.overlay, map_path, "", laid.surface,
		GroundInput.of(laid.catalogue, laid.layout, laid.overlay)))
	app.window.radius = WINDOW_RADIUS
	await settle()
	var terrain: Node3D = app.world_terrain
	check(terrain.visible and terrain.level == 0 and not terrain.takeup.base.mask.is_empty() and app.window.active_frame == MapLayout.WORLD,
		"the land is drawn on level 0 with its base: visible %s, level %d, frame %s" % [terrain.visible, terrain.level, app.window.active_frame])
	kinds_held(terrain, catalogue)
	await paths_turned_on(terrain, catalogue)
	end_test(1 if failed else 0)

func check_aloft() -> void:
	var cases: Array = (JsonFile.read(ALOFT_CASES) as Dictionary).get("cases", [])
	check(not cases.is_empty(), "the cases of a room up a tree are read")
	for case: Dictionary in cases:
		var map := MapCatalogue.new()
		LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FOREST", {"down": "2"})
		LayoutOrder.add_room(map, "2", Vector3i(0, 1, 0), "FIELD", {"up": "1"})
		LayoutSpaces.apply_spaces(map.layout, {}, null, {})
		var surface: WorldSurfaceScript = fixture_surface()
		if case["fixed"] != null:
			surface.room_fixed = {"1": case["fixed"]}
		var ground: GroundHeight = map.layout.ground
		ground.attach(surface)
		var land: float = ground.land_under("1")
		var want: float = land if case["floor"] == null else float(case["floor"])
		check(is_equal_approx(ground.baked_floor("1"), want) and is_equal_approx(ground.fine_floor("1"), want),
			"%s: the floor %.3f is %.3f over land at %.3f" % [case["name"], ground.fine_floor("1"), want, land])
		check(ground.is_aloft("1") == bool(case["aloft"]), "%s: up a tree %s" % [case["name"], ground.is_aloft("1")])
		var drop: float = WayRules.deck_drop(map.layout, "1", "2", "down")
		check(is_nan(drop) if case["deck_drop"] == null else is_equal_approx(drop, float(case["deck_drop"]) - ground.baked_floor("2")),
			"%s: the drop off a deck %.3f" % [case["name"], drop])
		check_eq(GroundWays.aloft_climb(ground, "1", "2", Vector3(0.0, want, 0.0), Vector3(0.0, want - 5.0, 0.0)), case["climb"], "%s: the way" % case["name"])

func kinds_held(terrain: Node3D, catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var table: GroundTable = app.window.horizon.ground_table(catalogue)
	check(table != null, "the level's table is made")
	if table == null:
		return
	var kinds: Dictionary[int, int] = {}
	for code: int in table.kinds:
		var kind: int = code & GroundTable.KIND_MASK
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
	for row: GroundPath in base.paths:
		path_cells += row.cells.size()
	var land_rise: float = layout.ground.room_floor("171") - layout.ground.room_floor("101")
	print("Ground model fixture: %d rooms on level 0, kinds %s, %d with roads, %d secret, %d paths over %d cells, footprints %s, spaces %s, %d texels marked; floors: road %.2f, hills %.2f, outcrop %.2f (elevation %.2f)" % [
		table.ids.size(), kinds, roads, secret, base.paths.size(), path_cells, spaces, SpaceRead.space_ids(layout), terrain.takeup.mask_texels,
		layout.ground.room_floor("101"), layout.ground.room_floor("171"), layout.ground.room_floor("174"), layout.ground.raise_of("174")])
	for kind: int in [0, 1, 2, 3, 4, 5]:
		check(kinds.has(kind), "level 0 has ground of type %d (GroundKinds.TYPES)" % kind)
	check(roads > 0 and secret > 0, "and roads (%d), one through a secret door (%d)" % [roads, secret])
	check(base.paths.size() > 0 and path_cells > 0, "the base paints a path over free cells: %d paths, %d cells" % [base.paths.size(), path_cells])
	check(not spaces.is_empty(), "a footprint stands on level 0: %s" % [spaces])
	check(not layout.space(&"hamlet:fixture").is_empty() and not layout.space(&"shop:fixture").is_empty(), "the miniature and the portal are laid out")
	check(layout.space_of("182") != MapLayout.WORLD and layout.space_of("185") != MapLayout.WORLD,
		"the cave's rooms are a space of their own: %s, %s" % [layout.space_of("182"), layout.space_of("185")])
	check(land_rise > 2.0, "the hills stand on the land's rise above the road: %.2f" % land_rise)
