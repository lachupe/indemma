# tier: map
extends "res://tests/test_support.gd"

# The Roof of Elostirion (114537) is a flat roof round with a low wall, open to the sky (the user, 2026-10-18:
# "description says 'low wall' i'd like to be able to see surroundings from"). Its hand entry in
# data/overlays/readings.json makes its four closed sides the elven low wall (side_kinds low_wall); the wall is drawn by the
# bake (FEAT.67 S4c), so only the stated kind is read here; the hatch down stays. The tower's rooms under it are no low wall.
# Its `looks_out` all round (side "all"): past the wall the instance's surround falls away on every side and the world
# seen from the tower's anchor stands below, its ground at the floor of the tower's entrance, so the roof is as high over
# the land as over its foot; the rooms under it keep the surround's ground level with their floors and look out on
# nothing. The shipped layers alone (MapSource), headless:
#
#   ./run.sh --headless --script tests/elostirion_roof_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const ROOF: String = "114537"
## Inside Elostirion, and the room the hatch leads down into: their walls stay room-high.
const WALLED: Array[String] = ["114535", "114536"]
## How far out from a room's middle the surround is sampled on each side: two tiles, clear of the room's own.
const OUT: float = 32.0
## The roof stands at least this high over the land seen round it.
const ROOF_HIGH: float = 10.0

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func view_at(id: String) -> MapRoomView:
	app.navigator.request_room(id, true)
	await await_frames_until(func() -> bool: return app.window.settled(), 120.0)
	app.window.settle_now()
	await process_frame
	return app.window.views.get(id)

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	check(RoomSky.sky_of(catalogue, overlay, ROOF) == RoomSky.OPEN and not MapPresentation.is_indoor(catalogue, overlay, ROOF, layout),
		"The roof is open to the sky")
	# Up from the land at the tower's foot, as a player comes: the world's level kept, which the view past the wall shows.
	await view_at(SpaceEntries.front_room(layout.space(layout.frame_of(ROOF))))
	# The horizon's landmarks are worked out on a worker after the load; a player climbing the tower finds them long done.
	var horizon_view: Node = app.get("horizon_view")
	if not await await_until(func() -> bool: return bool(horizon_view.get("built")) and bool(horizon_view.get("landmarks").get("resolved")), 120.0, "the horizon"):
		return
	var view: MapRoomView = await view_at(ROOF)
	check(view != null, "The roof is built")
	if view != null:
		for side: int in range(4):
			var style: Dictionary = MapPresentation.side_style(catalogue, overlay, ROOF, side, layout.beside(ROOF, side), "stone")
			# The wall itself is the bake's (FEAT.67 S4c): the room's stated kind is what the client still reads.
			check(str(style.get("kind", "")) == "low_wall", "The roof's %s side is the elven low wall" % Grid.SIDES[side])
		check(not view.find_children("Hatch_down", "", true, false).is_empty(), "The hatch down stays")
		var surround: InstanceSurround = app.window.surround
		var floor_y: float = view.global_position.y
		var centre := Vector2(view.global_position.x, view.global_position.z)
		check(OverlaySchema.valid_value("looks_out", {"side": "all", "note": "a roof"}), "A room may look out all round")
		check(surround.looking_out.has(ROOF) and str(surround.looking_out[ROOF].get("side", "")) == "all",
			"The roof's hand entry that it looks out all round is read: %s" % [surround.looking_out])
		var seen: Node3D = surround.views.get(ROOF)
		check(seen != null and not seen.find_children("World", "MultiMeshInstance3D", true, false).is_empty(),
			"The world is drawn round the roof: %s" % [surround.views.keys()])
		if seen != null:
			var land: Node3D = seen.get_node_or_null("Land")
			var entrance: String = SpaceEntries.front_into(layout.space(layout.frame_of(ROOF)))
			var foot: float = RectIndex.room_transform(layout, entrance, layout.frame_of(ROOF), app.window.origin).origin.y
			var sea_under: float = float(app.world_terrain.height_under(layout.rect_of(SpaceEntries.front_room(layout.space(layout.frame_of(ROOF))))))
			var plane: float = land.global_position.y + 0.4 if land != null else NAN
			check(floor_y - foot > ROOF_HIGH and is_equal_approx(plane, foot - sea_under),
				"The roof stands %.1f over the tower's foot (%s at %.1f); the land plane under the view at the sea's level, %.1f under the foot"
				% [floor_y - foot, entrance, foot, sea_under])
			# The ranges and landmarks seen from the anchor (HorizonView's choice there: Ered Luin's ridge, drawn where
			# the horizon's ranges are on, as in the world).
			var horizon: Node = app.get("horizon_view")
			var ridges: Node = seen.get_node_or_null("Horizon")
			check(horizon != null and bool(horizon.get("built")) and ridges != null and ridges.get_child_count() > 0,
				"and the ranges seen from the tower's anchor stand round it: %d" % [ridges.get_child_count() if ridges != null else -1])
			# The land's heights: the tiles and the ranges stand on them, read where each point stood in the world, lifted
			# by their height over the anchor's (the user: "it looks like height is not in play here").
			var anchor: String = SpaceEntries.front_room(layout.space(layout.frame_of(ROOF)))
			var under: float = float(app.world_terrain.height_under(layout.rect_of(anchor)))
			for key: String in ["tiles", "relief"]:
				var material: ShaderMaterial = seen.get_meta("tiles" if key == "tiles" else "relief_view", null)
				var shift: Vector3 = seen.position
				var origin: Variant = material.get_shader_parameter("world_origin") if material != null else null
				var world_origin: Vector2 = (app.window.horizon.material if key == "tiles" else horizon.get("material")).get_shader_parameter("world_origin")
				check(material != null and float(material.get_shader_parameter("world_on")) > 0.5 and material.get_shader_parameter("world_height") != null
					and is_equal_approx(float(material.get_shader_parameter("world_focus_height")), under)
					and origin is Vector2 and (origin as Vector2).is_equal_approx(world_origin - Vector2(shift.x, -shift.z) / Grid.SIZE),
					"The view's %s stand on the land's heights, the anchor's (%.1f) at the tower's foot" % [key, under])
		for facing: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			var top: float = surround.height_at(centre + facing * OUT)
			check(top < floor_y - ROOF_HIGH, "Past the roof's %s the surround has fallen away: %.1f against the floor's %.1f" % [facing, top, floor_y])
	for id: String in WALLED:
		var below: MapRoomView = await view_at(id)
		check(below != null, "%s is built" % id)
		if below == null:
			continue
		for side: int in range(4):
			check(str(MapPresentation.side_style(catalogue, overlay, id, side, layout.beside(id, side), "stone").get("kind", "")) != "low_wall",
				"%s %s is no low wall" % [id, Grid.SIDES[side]])
		var round_it: InstanceSurround = app.window.surround
		var at := Vector2(below.global_position.x, below.global_position.z)
		var tops: Array[float] = []
		for facing: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			tops.append(round_it.height_at(at + facing * OUT))
		check(round_it.views.is_empty() and tops.max() > below.global_position.y - 3.0 and tops.min() > below.global_position.y - ROOF_HIGH,
			"%s looks out on nothing and its surround stays level with its floor: %s against %.1f" % [id, tops, below.global_position.y])
	end_test(1 if failed else 0)
