# tier: map
extends "res://tests/local_spaces_base.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

# Local spaces, phases 1, 4 and 5 (docs/current/map-layout.md, "Frames and local spaces"), on the real map. The made-up maps' half is
# tests/local_spaces_synthetic_smoke.gd (fast; one test with this until 2026-10-15, FEAT.37).
#
#   ./run.sh --headless --script tests/local_spaces_smoke.gd -- --map=/path/to/arda.xml
#   ./run.sh --headless --script tests/local_spaces_smoke.gd -- --map=/path/to/arda.xml --full --perf
#
# It checks the identity for the rooms of the real map with no spaces applied, then the rules over the whole map --
# 35 parts no exit reaches and about 174 patches at the 10-cell cut, no room in two frames, every space entered from
# its anchor, every space entered by a way up or down at its stairwell, Moria and Goblin-town as cave mouths, Tharbad
# and Rivendell as gates, the ruined tower off the Old East Road stacked, Forlond part of the Grey Havens -- the places
# a hand made as they ship (data/overlays/*.json alone, not the fixture with a hand's Hobbiton the explorer loads over
# them, data/fixtures/hobbiton_hand.json, which since 2026-10-02 says what the shipped layers say), and then the
# explorer at the four places of phase 1 (Elostirion, the Weapon Shop and Forge, the Prancing Pony and Bree, whose
# rooms the world's window at its gate holds none of) and at a stairwell. Last, tools/spaces.gd writing and taking back
# its lines on the made-up map (no map needed, but some 90 s: out of local_spaces_synthetic_smoke for the fast tier).
#
# In the map tier (FEAT.37, 2026-10-15) the identity is held for every tenth room and the picks for 11 by 7 points of
# the screen at each of the three poses. `--full` holds the identity for every room and the picks for 21 by 13, and
# `--perf` holds what the rules cost at load to its budgets (taken again under 250 ms, laid out under 2500 ms,
# stretched by how much busier than it has cores the machine is; skipped on a busy machine, test_support.machine_busy()):
# both are the nightly variant's, local_spaces_smoke@full (tests/tiers.txt).

const MapSource = preload("res://tests/map_source.gd")
## A hand's Hobbiton, laid over the shipped layers for the real map's checks: the entries the user made in the editor
## for Hobbiton south of the Water (six miniatures, the East Road's space, their rooms' positions and sizes, and the
## rejections of the shipped village and of two houses the hand's Green Dragon holds), copied from the user's
## data/world_overlay.json on 2026-10-01 and frozen. The live file is never read (tests/map_source.gd). Since
## 2026-10-02 the shipped layers hold the same entries (data/overlays/spaces.json), so the fixture changes nothing.
const HAND: String = "res://data/fixtures/hobbiton_hand.json"
const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
## The made-up maps (tests/local_spaces_maps.gd), for tools/geo_tool.gd's checks (check_tool_on_made_up_map()).
const Maps = preload("res://tests/local_spaces_maps.gd")
const GeoTool = preload("res://tools/geo_tool.gd")

## Every room's identity and the whole grid of picks (the nightly variant), else a sample.
var full: bool = OS.get_cmdline_user_args().has("--full")
## What the rules cost held to its budgets (the nightly variant on an idle machine), else only printed.
var perf: bool = OS.get_cmdline_user_args().has("--perf")

## How far inside a footprint's edge a point must lie to be asked of the space's pick (see check_picks()).
const EDGE_STRIP: float = 2.0

func run() -> void:
	fast_rooms_off() # its time budgets (--perf) were set without fast rooms (test_support.fast_rooms_off())
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		end_test(1)
		return
	await real_map(map_path)
	check_tool_on_made_up_map()
	lap("tools/spaces.gd on the made-up map")
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Local spaces smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- The real map ------------------------------------------------------------------------------

func real_map(map_path: String) -> void:
	var started: int = Time.get_ticks_msec()
	var world := MapCatalogue.new()
	check(world.load_map(map_path), world.error)
	if not world.error.is_empty(): return
	var every: Array = world.rooms.keys()
	lap("the map read")
	# Every tenth room in the map tier (some 3,000 of 29,991), every room with --full.
	var identity_ids: Array = every if full else range(0, every.size(), 10).map(func(index: int) -> String: return every[index])
	identity(world, identity_ids, "the map")
	var sampled: int = 0
	for index: int in range(0, every.size(), 37):
		var id: String = every[index]
		# But for the deathtraps, which are never drawn.
		var grid: Array[String] = []
		for room: String in world.neighborhood(id, 8, 100000):
			if room == id or not world.layout.deathtrap(room):
				grid.append(room)
		check(RectIndex.near(world.layout, id, 8, 100000) == grid, "near(%s) is the grid's neighbourhood less its deathtraps" % id)
		check(pick_agrees(world, id, Vector3i(world.coordinate(id).x - 3, world.coordinate(id).y + 5, 0), ""),
			"A point in room %s picks what the old formula picked" % id)
		sampled += 1
	print("Identity over %d rooms of %d, windows and picks over %d, in %d ms" % [identity_ids.size(), every.size(), sampled, Time.get_ticks_msec() - started])
	lap("the identity")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	# The reach stays on, as the game runs: switched off (FEAT.37, 2026-10-15) the map tier's run took 337 s against 364,
	# within the machine's noise, and the window's checks would no longer be of the game's window.
	# Over the shipped layers the committed fixture with a hand's Hobbiton (HAND), as the game lays the one overlay it
	# edits over them: white_square() checks a hand's entries, and the explorer's
	# crossings below were measured with them in place. Never the user's live overlay (tests/map_source.gd).
	app.startup_watch.begin_load(map_path, HAND)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null: return
	check(app.overlay.sources == MapSource.layers(HAND), "over the shipped layers and the fixture: %s" % [app.overlay.sources])
	lap("the explorer's load")
	check(app.layout != null and app.layout == app.catalogue.layout, "The explorer's layout is its catalogue's")
	check_real_layout(app.layout)
	white_square(app.catalogue, app.overlay, app.layout)
	lap("the layout, the white square, the hand's miniatures")
	check_rules_real(app.layout, SpaceRulesLoad.derive(app.catalogue, app.overlay), app.catalogue, app.overlay)
	lap("the rules over the map")
	# The places a hand made, as they ship, without the fixture the explorer loaded over the shipped layers (the
	# user's own record of Hobbiton, which the shipped layers hold too since 2026-10-02).
	var shipped := MapOverlay.new()
	check(OverlayIO.load_files(shipped, OverlayIO.stack(""), app.catalogue, false), "The shipped layers load: " + shipped.error)
	check_hand_places(shipped_layout(app.catalogue, shipped, app.layout), app.catalogue, shipped.spaces())
	lap("the places a hand made")
	# Bree's gate on the Old East Road, the base of the White Tower, the Prancing Pony's sign and
	# Metalworker's Square: where the four local spaces of phase 1 stand.
	for place: String in ["117063", "1191", "117078", "117651"]:
		if not app.catalogue.rooms.has(place):
			check(false, "Room %s is in the map" % place)
			continue
		app.navigator.request_room(place, true)
		await settle_scene()
		var window: MapWindow = app.window
		check(window.active_frame == app.layout.frame_of(place), "At %s the window draws the room's frame" % place)
		# The frame's rooms near it, less the storeys of the miniatures the body is not on (MapLayout.drawn_with()).
		var near_drawn: Array[String] = RectIndex.near(app.layout, place, window.reach_for(place), window.limit).filter(func(id: String) -> bool:
			return app.catalogue.drawn(id) and Storeys.drawn_with(app.layout, id, place))
		check(window.desired == near_drawn, "At %s the window holds its frame's rooms near it" % place)
		if window.active_frame != MapLayout.WORLD:
			# In Bree, an instance of fewer rooms than the window holds, every room of the storey is built in detail,
			# however far from the body: past `radius` the distant map drew a town's far streets as flat grey cells.
			var whole: Array[String] = RectIndex.near(app.layout, place, 64, 100000).filter(func(id: String) -> bool:
				return app.catalogue.drawn(id) and Storeys.drawn_with(app.layout, id, place))
			var held: Array[String] = window.desired.duplicate()
			held.sort()
			whole.sort()
			check(whole.size() <= window.limit and held == whole and window.reach_for(place) > window.radius,
				"At %s the window holds the instance's whole storey: %d of %d rooms, reach %d" % [place, held.size(), whole.size(), window.reach_for(place)])
		if window.active_frame == MapLayout.WORLD:
			# Spaces stand all over the map now: the grid's neighbourhood less the rooms they hold, and the
			# miniatures' rooms drawn as rectangles of the world among them (MapLayout.realise()).
			var grid: Array[String] = []
			for id: String in app.catalogue.neighborhood(place, window.radius, window.limit):
				if app.layout.space_of(id) == MapLayout.WORLD and not app.layout.deathtrap(id):
					grid.append(id)
			var own: Array[String] = window.desired.filter(func(id: String) -> bool: return not app.layout.realised(id))
			# A room the bake's story put on another storey than MMapper's (heights.json storeys_dropped, step 3) is not where the grid's
			# neighbourhood counts it: left out of both lists.
			# So is a room a hand moved off its MMapper cell in the world (MAPEDIT.89: Beneath a Small Bridge 17694, from (57,-68)
			# to under the bridge at (69,-76), near 1191).
			var kept_storey: Callable = func(id: String) -> bool: return app.layout.cell_of(id) == app.layout.mmapper_cell(id)
			own = own.filter(kept_storey)
			grid = grid.filter(kept_storey)
			var common: int = mini(own.size(), grid.size())
			check(own.slice(0, common) == grid.slice(0, common) and common > 50,
				"At %s that is the grid's neighbourhood less the spaces' rooms, %d of them" % [place, common])
		var misplaced: Array[String] = []
		var foreign: Array[String] = []
		for id: String in window.views:
			var view: MapRoomView = window.views[id]
			var where: Transform3D = RectIndex.room_transform(app.layout, id, window.active_frame, window.origin)
			if window.center(id) != where.origin or window.placement(id) != where or view.transform != where:
				misplaced.append(id)
			if app.layout.frame_of(id) != window.active_frame:
				foreign.append(id)
			# A room of the world is where it always was, but for the land under it (the world surface)
			# and a raised room's height off its level (MapElevation): its floor.
			# (a room the story put on storey 0 stands at its floor on the storey the layout has now, old_center() counts MMapper's)
			# (and a room squeezed into half a cell, or any room whose rectangle is not centred on its MMapper cell, stands at its rectangle's middle)
			if window.active_frame == MapLayout.WORLD and not app.layout.realised(id) and app.layout.cell_of(id).z == app.layout.mmapper_cell(id).z \
					and app.layout.rect_of(id).get_center() == Vector2(app.catalogue.coordinate(id).x, app.catalogue.coordinate(id).y) \
					and where != Transform3D(Basis.IDENTITY,
					old_center(app.catalogue, id, window.origin) + Vector3.UP * app.layout.ground.room_floor(id)):
				misplaced.append(id)
		check(misplaced.is_empty(), "At %s every room is built where the layout puts it: %s" % [place, misplaced])
		check(foreign.is_empty(), "At %s the window holds no room of another frame: %s" % [place, foreign])
		if place == "117063":
			var bree_rooms: Array[String] = []
			for id: String in SpaceNesting.members_of(app.layout, space_holding(app.layout, "mume:5449420")):
				if window.views.has(id):
					bree_rooms.append(id)
			check(bree_rooms.is_empty() and window.local_spaces.space_roots.has(space_holding(app.layout, "mume:5449420")),
				"At Bree's gate the world's window holds none of Bree's rooms, and Bree's gate stands there: %s" % [bree_rooms])
			# The world's distant map: no room of any space, and one tile for each space on its level that draws anything at
			# its way in (not one whose `outside` is "none": Avallone, a legend's home).
			var in_batch: int = 0
			for id: String in window.horizon.indices:
				if app.layout.frame_of(id) != MapLayout.WORLD:
					in_batch += 1
			var on_level: int = 0
			for id: StringName in RectIndex.spaces_in(app.layout, MapLayout.WORLD):
				if app.layout.cell_of(str(app.layout.front_way(id).get("room", ""))).z == window.horizon.level \
						and str(app.layout.space(id).get("outside", "")) != "none":
					on_level += 1
			check(in_batch == 0 and window.horizon.tile_indices.size() == on_level and on_level > 300,
				"The world's distant map leaves out every space's rooms and has a tile for each of its %d spaces: %d, %d" % [on_level,
					in_batch, window.horizon.tile_indices.size()])
		var walks: int = 0
		for id: String in window.views:
			for direction: String in app.catalogue.rooms[id]["exits"]:
				for to: String in ExitRule.of_room(app.catalogue.rooms, id, direction):
					walks += 1
					var moved: bool = app.layout.cell_of(id) != app.catalogue.coordinate(id) or app.layout.cell_of(to) != app.catalogue.coordinate(to)
					if app.layout.frame_of(to) == app.layout.frame_of(id) and not app.layout.realised(id) and not app.layout.realised(to) and moved:
						# A hand moved one of them in its frame (FIX.52: Bree's Hummock Lane quarter a cell south, so that
						# its way to Stone Passage no longer jumps): it is walked where the two now meet across the side.
						var side: int = Grid.SIDES.find(direction)
						var meets: bool = side >= 0 and app.layout.cell_of(to) - app.layout.cell_of(id) == Grid.OFFSETS[side]
						if meets:
							check(app.walker.can_animate(id, to), "A step from %s to %s, moved by a hand to meet, is walked" % [id, to])
					elif app.layout.frame_of(to) == app.layout.frame_of(id) and not app.layout.realised(id) and not app.layout.realised(to):
						check(app.walker.can_animate(id, to) == old_can_animate(app.catalogue, id, to),
							"A step from %s to %s is walked as it was" % [id, to])
					elif app.layout.frame_of(to) == app.layout.frame_of(id):
						# Into or out of a miniature, or within one: a step like any other, in one frame.
						check(RectIndex.crossing(app.layout, id, to).is_empty() and not app.walker.step_way(id, to) in ["enter", "leave"],
							"A step from %s into or out of the miniature of %s is no crossing" % [id, to])
					else:
						# Across a boundary it is a cut, entered or left, never walked.
						check(not app.walker.can_animate(id, to) and app.walker.step_way(id, to) in ["enter", "leave", ""],
							"A step from %s to %s crosses into or out of a space" % [id, to])
		check(walks > 50, "At %s the window's exits were walked: %d" % [place, walks])
		lap("the window at %s" % place)
		await picks_agree(place)
		lap("the picks at %s" % place)
	await check_stairwell_marker()
	lap("the stairwell's marker")
	await real_crossings()
	lap("the crossings")
	await side_doors_drawn()
	lap("the side doors")
	await perch_walked_in_place()
	lap("the perch walked in place")

## tools/spaces.gd on the made-up map (tests/local_spaces_maps.gd) and its overlay: check_tool(). Here, not in
## local_spaces_synthetic_smoke with the made-up map's other checks (it needs no map): each change reads the shipped
## layers again (some 4 s), and the tool run from the command line starts two Godots of its own (some 30 s each), a
## minute and a half in all, too long for the fast tier (FEAT.37).
func check_tool_on_made_up_map() -> void:
	var xml_path: String = "user://local-spaces-tool-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://local-spaces-tool-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, Maps.made_up_map())
	# tools/spaces.gd edits a layer of overlay schema 4 as it is written (FEAT.83 step 5: spaces are held so).
	var made_up: Dictionary = Maps.made_up_spaces()
	check(int(made_up.get("schema", 0)) == OverlaySchema.SCHEMA, "The made-up layer is of schema 4")
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(made_up)) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The made-up overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	check_tool(map, overlay_path)

## One geo script on the made-up map: the overlay read again, the script applied (a journal entry, the file written as the game
## saves it). {"ok", "error", ...} as GeoTool.apply_script() answers.
func geo(tool: RefCounted, script: String) -> Dictionary:
	tool.reload_overlay()
	return tool.apply_script(script)

## tools/geo_tool.gd on the made-up map: each space change one line of the overlay, read back the same, and taken back again
## (these checks were tools/spaces.gd's, which ARCH.30 reduced to a door). A refused script writes nothing.
func check_tool(map: MapCatalogue, overlay_path: String) -> void:
	var journal: String = "user://local-spaces-journal-%d" % OS.get_process_id()
	var tool := GeoTool.new()
	tool.journal.dir = journal
	var layers: Array[String] = OverlayIO.stack(overlay_path)
	tool.layers = layers
	var held := MapOverlay.new()
	check(OverlayIO.load_files(held, layers, map), held.error)
	# geo writes the layer as the game saves it (OverlayIO.save_file()): the baseline is the file so written, before any change.
	check(OverlayIO.save_file(held, overlay_path) == OK, "The made-up overlay is saved as the game saves it")
	var before: String = FileAccess.get_file_as_string(overlay_path)
	tool.use_world(map, held, overlay_path)
	var said: Dictionary = geo(tool, "space cottage:test\nsdraw instance")
	check(bool(said.get("ok", false)), "Drawing the cottage as a portal is applied: %s" % [said])
	var after: String = FileAccess.get_file_as_string(overlay_path)
	check(differing_lines(before, after) == 1, "Setting a display writes one line: %d" % differing_lines(before, after))
	var reread := MapOverlay.new()
	check(OverlayIO.load_files(reread, OverlayIO.stack(overlay_path), map), reread.error)
	LayoutSpaces.apply_spaces(map.layout, reread.spaces())
	check(map.layout.space(&"cottage:test")["display"] == "portal" and map.layout.space(&"cottage:test")["display_by"] == "hand",
		"and the cottage is a portal by hand")
	said = geo(tool, "space cottage:test\nsdraw auto")
	check(FileAccess.get_file_as_string(overlay_path) == before, "Taking it back leaves the file as it was: %s" % [said])
	said = geo(tool, "space house:test\nssize 2 1")
	after = FileAccess.get_file_as_string(overlay_path)
	check(bool(said.get("ok", false)) and differing_lines(before, after) == 1 and '"size": [2.0, 1.0]' in after, "Sizing a footprint writes one line: %s" % [said])
	OverlayIO.load_files(reread, OverlayIO.stack(overlay_path), map)
	LayoutSpaces.apply_spaces(map.layout, reread.spaces())
	check((LayoutPlacement.fit_in_units(map.layout.space(&"house:test"))["size"] as Vector2).is_equal_approx(Vector2(32.0, 16.0))
		and map.layout.space(&"house:test")["footprint_by"] == "hand", "and the house stands as large as it was sized")
	tool.reload_overlay()
	said = tool.run(PackedStringArray(["undo"]), PackedStringArray())
	check(FileAccess.get_file_as_string(overlay_path) == before, "and geo undo takes the line out again: %s" % [said])
	# geo's sreject dissolves a space a hand wrote (the closet); `geo undo` gives it back.
	said = geo(tool, "space closet:test\nsreject")
	OverlayIO.load_files(reread, OverlayIO.stack(overlay_path), map)
	LayoutSpaces.apply_spaces(map.layout, reread.spaces())
	check(bool(said.get("ok", false)) and map.layout.space(&"closet:test").is_empty() and map.layout.frame_of("56") == &"tower:test",
		"A rejected space is gone and its room back in the tower: %s" % [said])
	tool.reload_overlay()
	said = tool.run(PackedStringArray(["undo"]), PackedStringArray())
	check(FileAccess.get_file_as_string(overlay_path) == before, "and geo undo takes it back, the file as it was: %s" % [said])
	said = geo(tool, "space tower:test\nsmodel castle")
	check(not bool(said.get("ok", false)) and FileAccess.get_file_as_string(overlay_path) == before, "A value the overlay does not know is refused, and nothing written")
	said = geo(tool, "space nowhere:test\nsdraw instance")
	check(not bool(said.get("ok", false)) and FileAccess.get_file_as_string(overlay_path) == before, "A space no layer names is refused")
	# The deprecated tool is a door now: it names the geo command and edits nothing.
	var output: Array = []
	var arguments: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/spaces.gd",
		"--", "--overlay=" + ProjectSettings.globalize_path(overlay_path), "icon", "tower:test", "cave"]
	var code: int = OS.execute(OS.get_executable_path(), arguments, output, true)
	check(code != 0 and FileAccess.get_file_as_string(overlay_path) == before and "geo.gd" in str(output), "tools/spaces.gd names the geo command and writes nothing: %d %s" % [code, output])
	var dir := DirAccess.open(journal)
	if dir != null:
		for name: String in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(journal + "/" + name))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(journal))
	LayoutSpaces.apply_spaces(map.layout, {})

## The four places as the layout lays them out.
func check_real_layout(layout: MapLayout) -> void:
	check(layout.warnings.is_empty(), "The shipped spaces apply without warnings: %s" % [layout.warnings])
	var tower: Dictionary = layout.space(space_holding(layout, "mume:6638479"))
	var shop: Dictionary = layout.space(space_holding(layout, "mume:10977145"))
	var pony: Dictionary = layout.space(space_holding(layout, "mume:11103264"))
	var bree: Dictionary = layout.space(space_holding(layout, "mume:5449420"))
	check(not tower.is_empty() and not shop.is_empty() and not pony.is_empty() and not bree.is_empty(), "The four spaces of phase 1")
	if tower.is_empty() or shop.is_empty() or pony.is_empty() or bree.is_empty():
		return
	check((tower["members"] as Array).size() == 10 and tower["parent"] == MapLayout.WORLD and tower["display"] == "portal"
		and tower["icon"] == "tower" and bool(tower["inside"]), "Elostirion: ten rooms, the model of a tower inside the base of it")
	check(str(layout.front_way(space_holding(layout, "mume:6638479")).get("room", "")) == "1191"
		and str(layout.front_way(space_holding(layout, "mume:6638479")).get("to", "")) == "1494" and int(tower["storeys"]) == 6, "entered from 1191 into 1494, six storeys")
	var stacked: Array[String] = []
	for pair: Array in [["1494", "113791", -1], ["1494", "114531", 1], ["114531", "114532", 1], ["114532", "114534", 1],
			["114534", "114537", 1], ["1494", "113542", 0], ["114531", "114535", 0]]:
		var expected: Vector3i = layout.cell_of(str(pair[0])) + Vector3i(0, 0, int(pair[2]))
		if int(pair[2]) == 0:
			expected = layout.cell_of(str(pair[0])) + Vector3i(0, 1, 0)
		if layout.cell_of(str(pair[1])) != expected:
			stacked.append(str(pair[1]))
	check(stacked.is_empty(), "Elostirion's storeys stand over each other, their side rooms north of them: %s" % [stacked])
	check((tower["fallbacks"] as Array).is_empty(), "and every storey stacked")
	check(RectIndex.above(layout, "1494") == ["114531"] and RectIndex.below(layout, "1494") == ["113791"], "Over the tower's ground floor is its first floor")
	# Bree, the displaced rule's walled town (FIX.651: the rule, not one map's room count): a portal with the town's icon, its parent
	# the world, and every room it claims either its own or one of a building nested in it -- the Pony and the shop by hand, the
	# rest by the house rule, which finds every building of more than one room on its streets -- each counted once.
	var held: Dictionary[String, int] = {}
	for id: Variant in bree["members"]:
		held[str(id)] = held.get(str(id), 0) + 1
	var nested_by_rule: bool = true
	for id: StringName in RectIndex.spaces_in(layout, space_holding(layout, "mume:5449420")):
		for room: Variant in layout.space(id)["claimed"]:
			held[str(room)] = held.get(str(room), 0) + 1
		# The hand's lifted houses (family `stack`, FIX.52: the guard tower at the East Gate) and its miniatures (`nook`,
		# FIX.67: An Old Garden in Westhill Way's cell) nest like the rules' houses.
		nested_by_rule = nested_by_rule and (id in [space_holding(layout, "mume:11103264"), space_holding(layout, "mume:10977145")] or layout.family_of(id) in ["stack", "nook"]
			or str(layout.space(id)["found"].get("rule", "")) in ["house", "keep", "cave", "tower"])
	var claimed_by_bree: Dictionary[String, bool] = {}
	for id: Variant in bree["claimed"]:
		claimed_by_bree[str(id)] = true
	var stray: Array[String] = []
	for id: String in held:
		if held[id] != 1 or not claimed_by_bree.has(id):
			stray.append(id)
	for id: String in claimed_by_bree:
		if not held.has(id):
			stray.append(id)
	check(bree["display"] == "portal" and bree["icon"] == "town" and bree["parent"] == MapLayout.WORLD and nested_by_rule and stray.is_empty()
		and claimed_by_bree.size() > (bree["members"] as Array).size(),
		"Bree is a walled town portal of the world, each of its %d rooms its own (%d) or a nested building's, once (display %s, icon %s, parent %s, by rule %s, not so: %s)" % [
			claimed_by_bree.size(), (bree["members"] as Array).size(), bree["display"], bree["icon"], bree["parent"], nested_by_rule, stray.slice(0, 10)])
	# On the land of the cell its footprint takes (the world surface, docs/current/ground-and-ways.md, "The land on screen"), where one is
	# laid under the map.
	var bree_land: float = layout.ground.at_cell(Vector3i(213, -78, 0))
	check((bree["footprint_centre"] as Vector3).is_equal_approx(RectIndex.units(Vector3i(213, -78, 0)) + Vector3.UP * bree_land),
		"Bree's gate stands in the empty cell west of the road, on the land there")
	check(pony["parent"] == space_holding(layout, "mume:5449420") and shop["parent"] == space_holding(layout, "mume:5449420"), "The Pony and the Weapon Shop nest in Bree")
	check(pony["display"] == "miniature" and absf(float(pony["scale"]) - 2.0 / 3.0) < 0.01, "The Pony is a miniature at two thirds: %s" % pony["scale"])
	check(shop["display"] == "miniature" and float(shop["scale"]) >= layout.settings.miniature_floor,
		"The Weapon Shop is a miniature: %s at %s" % [shop["display"], shop["scale"]])
	check(layout.space_of("117079") == space_holding(layout, "mume:11103264") and layout.frame_of("117064") == space_holding(layout, "mume:5449420")
		and layout.frame_of("117063") == MapLayout.WORLD and layout.space_of("117652") == space_holding(layout, "mume:10977145"), "The four places' rooms are in their spaces")
	# R3: the Prancing Pony's five rooms are rectangles of the frame it is entered from -- Bree's, an instance --
	# at two thirds (each row a cell deep in Bree, the widths a hand's since FIX.117 (a), the door room under the
	# model's door), side by side as their exits say; Elostirion and the tower at the East Gate still instances.
	var pony_rooms: Array[String] = SpaceNesting.members_of(layout, space_holding(layout, "mume:11103264"))
	var pony_wrong: Array[String] = []
	for id: String in pony_rooms:
		if not layout.realised(id) or layout.frame_of(id) != space_holding(layout, "mume:5449420") or absf(layout.scale_of(id) - 2.0 / 3.0) > 0.01 \
				or absf(layout.dims_of(id).y - 1.0) > 0.01:
			pony_wrong.append(id)
		for side: int in range(4):
			for to: String in ExitRule.of_room(layout.rooms, id, RectIndex.side_name(side)):
				if to in pony_rooms and not to in layout.beside(id, side):
					pony_wrong.append("%s>%s" % [id, to])
	check(pony_rooms.size() == 5 and pony_wrong.is_empty() and layout.miniature_space(space_holding(layout, "mume:11103264")),
		"The Prancing Pony's five rooms are rectangles of Bree's frame at two thirds, beside each other as their exits say: %s" % [pony_wrong])
	# The tower at Bree's East Gate is a lifted house in Bree's frame since FIX.52 (the user's answer 4, 2026-10-03):
	# its storeys straight over its Base of the Guard Tower (117644).
	check(tower["display"] == "portal" and layout.frame_of("1494") == space_holding(layout, "mume:6638479") and not layout.miniature_space(space_holding(layout, "mume:6638479"))
		and layout.frame_of("117647") == space_holding(layout, "mume:5449420")
		and layout.rect_of("117647").get_center() == layout.rect_of("117644").get_center(),
		"Elostirion is still an instance, its rooms in its own frame; the tower at Bree's East Gate stands in Bree, its top over its base")
	# A hole drawn as a building in a frame is a cell a room left for a frame of its own (an instance), never one a room the frame
	# itself draws elsewhere left -- moved within it, or a miniature's realised into it (ADR 0187, FIX.565): the Pony's Game Room,
	# realised in Bree's frame, leaves Bree's ground at its old cell.
	var traces: Array[String] = []
	for frame: StringName in [MapLayout.WORLD] + layout.frames.spaces.keys():
		var left: Dictionary[Vector3i, bool] = {}
		for room: String in layout.rooms:
			if layout.frame_of(room) != frame:
				left[layout.mmapper_cell(room)] = true
		for cell: Vector3i in SpaceNesting.holes(layout, frame):
			if not left.has(cell):
				traces.append("%s %s" % [frame, cell])
	check(traces.is_empty(), "Every hole of every frame is a cell a room drawn in another frame left: %s" % [traces.slice(0, 10)])

## White Square (a hand's, in the fixture HAND: space:mume:2944614), its footprint a hand placed east
## of its door room, the Path Surrounded by Trees (2420). Measured from the door room's rectangle
## (LayoutPlacement.put_fit(), R3), it moves as that room moves: a quarter of a cell for a quarter of a cell. It
## was measured from the door room's cell and moved a whole cell west when the door room's middle crossed into the
## cell west of it. The square's rooms, rectangles of the world (MapLayout.realise()), go with it.
func white_square(map: MapCatalogue, visuals: MapOverlay, beside: MapLayout) -> void:
	var square: StringName = space_holding(beside, "mume:11173232")
	var door: String = "2420"
	if beside.space(square).is_empty() or not map.rooms.has(door):
		check(false, "White Square (%s) is laid out from the fixture: %s" % [square, why_not_laid_out(beside, square, visuals.spaces())])
		return
	var entrance: String = SpaceEntries.front_into(beside.space(square))
	var start: Vector2 = beside.centre_of(door)
	var level: int = beside.storey_of(door)
	var rules: SpaceRules = SpaceRulesLoad.derive(map, visuals)
	var centres: Array[Vector3] = []
	var rooms: Array[Vector2] = []
	var origins: Array[Vector2] = []
	for shift: float in [0.0, -0.25, -0.5, -0.75, 0.25]:
		var positions: Dictionary = visuals.room_positions().duplicate(true)
		var line: Dictionary = (positions.get(door, {}) as Dictionary).duplicate(true)
		line["at"] = [start.x + shift, start.y, level]
		line.erase("was")
		positions[door] = line
		var layout := MapLayout.new(map)
		layout.share_caches(beside)
		if LayoutLand.land_sampler(beside).is_valid():
			LayoutLand.use_land(layout, LayoutLand.land_sampler(beside))
		LayoutSpaces.apply_spaces(layout, visuals.spaces(), rules, positions)
		centres.append(layout.space(square).get("footprint_centre", Vector3.INF))
		rooms.append(layout.centre_of(entrance))
		var fit: Dictionary = layout.space(square)["front_fit"]
		origins.append((fit["at"] as Vector2) + (fit["toward"] as Vector2) / Grid.SIZE)
	var wrong: Array[String] = []
	for k: int in range(1, centres.size()):
		var moved: float = [-0.25, -0.5, -0.75, 0.25][k - 1]
		if absf((centres[k].x - centres[0].x) - moved * Grid.SIZE) > 0.01 or absf(centres[k].z - centres[0].z) > 0.01 \
				or absf((rooms[k].x - rooms[0].x) - moved) > 0.001 or absf((origins[k].x - origins[0].x) - moved) > 0.001:
			wrong.append("%+.2f: footprint %+.2f units, entrance %+.3f cells" % [moved, centres[k].x - centres[0].x, rooms[k].x - rooms[0].x])
	check(wrong.is_empty(), "White Square's footprint and rooms follow its door room's rectangle, a quarter cell for a quarter cell: %s" % [wrong])

## The real map laid out from the shipped layers alone (`shipped`, MapOverlay.DEFAULTS), as the loader lays
## a map out: the rules, the hand's spaces and positions, the raised rooms, on the land the explorer's own
## layout `beside` stands on.
func shipped_layout(map: MapCatalogue, shipped: MapOverlay, beside: MapLayout) -> MapLayout:
	var layout := MapLayout.new(map)
	layout.share_caches(beside)
	if LayoutLand.land_sampler(beside).is_valid():
		LayoutLand.use_land(layout, LayoutLand.land_sampler(beside))
	LayoutSpaces.apply_spaces(layout, shipped.spaces(), SpaceRulesLoad.derive(map, shipped), shipped.room_positions())
	LayoutLand.apply_elevation(layout, SpaceElevation.solve(map, shipped, layout))
	return layout

## Why a space a check expects is not laid out, in words: turned down by a layer, stood in for by a
## hand's own, or what the layout's warnings say of it.
## The rules' entry that holds the room `key` as a member ({} for none): a space is named by one of its rooms, not by an id.
static func rules_entry_holding(layout: MapLayout, rules: SpaceRules, key: String) -> Dictionary:
	var room: String = key if layout.rooms.has(key) else SpaceNesting.resolve_key(layout, key)
	for id: StringName in rules.entries:
		var entry: Dictionary = rules.entries[id]
		if room in (entry.get("members", []) as Array) or key in (entry.get("members", []) as Array):
			return entry
	return {}

static func why_not_laid_out(layout: MapLayout, id: StringName, spaces: Dictionary) -> String:
	var entry: Variant = spaces.get(str(id))
	if entry is Dictionary and str((entry as Dictionary).get("state", "")) == "rejected":
		return "a layer turns it down (state: rejected)"
	if layout.rejected.has(id):
		return "the rules' space is turned down"
	if layout.superseded.has(id):
		return "a hand's space stands in for it: %s" % layout.superseded[id]
	var said: Array[String] = []
	for warning: String in layout.warnings:
		if str(id) in warning:
			said.append(warning)
	if not said.is_empty():
		return "; ".join(said)
	return "no layer names it" if entry == null else "the layout left it out without a warning"

## Places a hand made what they are (data/overlays/spaces.json): the castle by the Old East Road, rooms
## of the world; the fields of Scary, a miniature in their own cells, round the lane and the village in
## an L; the tunnels in the hills, the Hidden Trail and the Abandoned Hobbit Holes, one instance; and
## Hobbiton south of the Water, the user's seven hand miniatures with the small street inside one. `layout` is laid out from
## the layers whose merged `spaces` section is `spaces`, for saying why a space is missing.
func check_hand_places(layout: MapLayout, map: MapCatalogue, spaces: Dictionary = {}) -> void:
	var fields: Dictionary = layout.space(space_holding(layout, "mume:15337660"))
	if fields.is_empty():
		check(false, "Scary's fields are not laid out: %s" % why_not_laid_out(layout, space_holding(layout, "mume:15337660"), spaces))
		return
	check(fields["display"] == "miniature" and fields["footprint_by"] == "own cells"
		and is_equal_approx(float(fields["scale"]), 1.0) and (fields["members"] as Array).size() == 9
		and layout.space_of("2527") == space_holding(layout, "mume:15337660") and layout.space(&"house:2528").is_empty(),
		"Scary's fields, the barn and the toolshed are one miniature at full size in their own cells: %s" % [
			[fields.get("display"), fields.get("footprint_by"), fields.get("scale"), (fields.get("members", []) as Array).size()]])
	var astray: Array[String] = []
	for id: String in fields["members"]:
		var at: Vector3 = RectIndex.room_transform(layout, id, MapLayout.WORLD, Vector3i.ZERO).origin
		var own: Vector3 = RectIndex.units(layout.mmapper_cell(id))
		if not Vector2(at.x, at.z).is_equal_approx(Vector2(own.x, own.z)):
			astray.append(id)
	check(astray.is_empty(), "each where the map has it: %s" % [astray])
	# Only its own cells are its: the lane and Scary inside the rectangle round them are the world's.
	var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	var taken: int = 0
	for cell: Vector3i in claimed:
		if claimed[cell] == space_holding(layout, "mume:15337660"):
			taken += 1
	check(taken == 9 and not claimed.has(Vector3i(176, -71, 0)) and not claimed.has(Vector3i(178, -71, 0)),
		"It takes its nine cells, not the lane's or the village's: %d" % taken)
	var scary: Vector3 = RectIndex.units(layout.cell_of("2541")) + Vector3.UP * layout.ground.at_cell(layout.cell_of("2541"))
	check(not RectIndex.footprint_holds(fields, scary) and RectIndex.pick(layout, MapLayout.WORLD, scary + Vector3.UP * 0.01) == "2541",
		"and Scary, inside the rectangle, is picked as Scary")
	# The tunnels, the trail and the holes: one instance, the trail's rooms in a row into the tunnels.
	var tunnels: StringName = space_holding(layout, "mume:10760459")
	if layout.space(tunnels).is_empty():
		check(false, "The tunnels in the hills (%s) are not laid out: %s" % [tunnels, why_not_laid_out(layout, tunnels, spaces)])
	check(layout.frame_of("2778") == tunnels and layout.frame_of("2727") == tunnels and layout.space(tunnels).get("display", "") == "portal",
		"The Abandoned Hobbit Holes and the Side Tunnel are one instance")
	var hole: Dictionary = layout.side_door("2773", 0)
	check(hole.get("space", &"") == tunnels and bool(hole.get("inside", false)) and layout.side_door("2776", 0).get("space", &"") == tunnels,
		"and Bridgefields' ways into the holes have theirs inside the rooms, the hills taking the cells across: %s" % [hole])
	var main: int = SpaceEntries.front_side(layout.space(tunnels))
	check(main >= 0 and layout.side_door("2718", main).is_empty() and SpaceNesting.outer_portal(layout, "2718", main) == tunnels,
		"The anchor's way in keeps the space's own model")
	# Hobbiton south of the Water ships as the user laid it out in the editor (2026-09-28, shipped 2026-10-02: "make my
	# layout default to everyone"): seven small hand miniatures in the cells between the Water and the East Road, their
	# rooms drawn in the world -- the square round Hobbiton Central with the Small Street a miniature inside it, White
	# Square, the Mill Yard, the Green Dragon holding the Ivy Bush, its Reception and the Inn Stables, Bywater, the Road
	# to the Hill and the East Road -- and the shipped one-miniature village (village:hobbiton) and the three houses the
	# Green Dragon and the fields hold turned down. The bridge stays over Under the Bridge. The Hill behind the bridge is
	# an instance, and Bag End one off the Road around the Hill.
	var street: Dictionary = layout.space(space_holding(layout, "mume:8135276"))
	var hill: Dictionary = layout.space(space_holding(layout, "mume:1424457"))
	var bag_end: Dictionary = layout.space(space_holding(layout, "mume:4374302"))
	var hill_front: Dictionary = layout.front_way(space_holding(layout, "mume:1424457"))
	check(hill.get("display", "") == "portal" and hill_front.get("room", "") == "2434" and hill_front.get("to", "") == "2435"
		and bag_end.get("display", "") == "portal" and layout.front_way(space_holding(layout, "mume:4374302")).get("room", "") == "2450" and layout.space_of("2448") == space_holding(layout, "mume:4374302")
		and bag_end.get("parent", &"") == space_holding(layout, "mume:1424457"),
		"The Hill is an instance behind the bridge, Bag End one off the Road around the Hill")
	check(layout.space_of("2480") == space_holding(layout, "mume:3511474") and layout.space_of("2481") == space_holding(layout, "mume:3511474")
		and layout.space_of("17722") == space_holding(layout, "mume:3511474") and layout.space_of("2482") == space_holding(layout, "mume:3511474"),
		"the Green Dragon holds the Ivy Bush, its Reception and the Inn Stables")
	check(layout.frame_of("2434") == MapLayout.WORLD and layout.cell_of("2434") == Vector3i(162, -75, 0) and LayoutLand.river_under(layout, "2434") == "2466",
		"The bridge stands in the world over Under the Bridge: %s" % [layout.cell_of("2434")])
	check(street.get("display", "") == "miniature" and street.get("parent", &"") == space_holding(layout, "mume:4824327")
		and layout.front_way(space_holding(layout, "mume:8135276")).get("room", "") == "2432" and layout.front_way(space_holding(layout, "mume:8135276")).get("to", "") == "2428"
		and is_equal_approx(float(street.get("scale", 0.0)), 1.0 / 3.0) and layout.space_of("2426") == space_holding(layout, "mume:8135276"),
		"and the small street a miniature inside the square: %s" % [street.get("parent")])
	# A point on a room drawn in a miniature, nested or not, picks that room, not the miniature's entrance.
	var picked: Dictionary = {}
	for id: String in ["2426", "2480", "17722", "2479", "2462"]:
		picked[id] = RectIndex.pick(layout, MapLayout.WORLD, RectIndex.room_transform(layout, id, MapLayout.WORLD, Vector3i.ZERO).origin, Vector3i.ZERO)
	check(picked.keys().all(func(id: String) -> bool: return picked[id] == id),
		"A point on a room of a miniature, nested or not, picks that room: %s" % [picked])
	var street_ground: String = GroundEdges.ground_terrain(map, street, str(layout.front_way(StringName(str(street.get("id", "")))).get("room", ""))) \
		if not street.is_empty() else "(no street)"
	check(street_ground == "CITY", "A space that says nothing of its ground takes the room outside its main way's: %s" % street_ground)

## The rules over the whole of the real map: what they count, every room in one frame, every space
## with its way in, the spaces entered by a way up or down at their stairwell, a few named places as
## the survey of 2026-09-25 found them, and what it all costs at load.
func check_rules_real(layout: MapLayout, rules: SpaceRules, map: MapCatalogue, visuals: MapOverlay) -> void:
	# Since R.4's landing 4 the explorer reads the rules' spaces from found.json, which keeps neither the rules' own
	# counts nor the spaces a shipped layer turns down: those are asked of the rules (`rules`, from their cache).
	check(layout.rules_source == "found", "The explorer applied the rules' spaces from found.json: '%s'" % layout.rules_source)
	var census: Dictionary = rules.census
	var special: Dictionary = census.get("special", {})
	var cut: Dictionary = census.get("cut", {})
	check(int(special.get("components", 0)) == 35, "35 parts of the map no exit reaches: %s" % [special])
	check(absi(int(cut.get("patches", 0)) - 174) <= 3, "About 174 patches of two rooms or more at the 10-cell cut: %s" % [cut])
	var counts: Dictionary = {}
	var holder: Dictionary[String, StringName] = {}
	var twice: Array[String] = []
	var doorless: Array[StringName] = []
	var not_entered: Array[StringName] = []
	var stairs: int = 0
	var off_stair: Array[StringName] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var rule: String = str((record.get("found", {}) as Dictionary).get("rule", "hand"))
		var key: String = "%s %s" % [rule, record["display"]]
		counts[key] = int(counts.get(key, 0)) + 1
		for room: String in SpaceNesting.members_of(layout, id):
			if holder.has(room) or layout.space_of(room) != id or (layout.frame_of(room) != id) != layout.miniature_space(id) \
					or (layout.miniature_space(id) and layout.frame_of(room) != layout.drawn_frame(id)):
				twice.append(room)
			holder[room] = id
		var front: Dictionary = layout.front_way(id)
		if not str(front.get("to", "")) in record["members"]:
			doorless.append(id)
		if record["display"] != "hidden":
			var entering: Dictionary = RectIndex.crossing(layout, str(front.get("room", "")), str(front.get("to", "")))
			if layout.miniature_space(id):
				# A miniature -- a perch, one entered across a side -- crosses nothing: its rooms are the frame's.
				if str(front.get("room", "")).is_empty() or not entering.is_empty() or not layout.realised(str(front.get("to", ""))):
					not_entered.append(id)
			elif str(front.get("room", "")).is_empty() or not bool(entering.get("entering", false)) or entering.get("space") != id:
				not_entered.append(id)
		var way: String = SpaceEntries.front_stair(record)
		# A legend's home keeps no footprint: only a hatch stands at its stairwell (tests/legend_home_smoke.gd).
		if way.is_empty() or str(record["display"]) == LayoutPlacement.LEGEND_HOME or not BankMouth.way_of(map, id, record, layout.front_way(id)).is_empty():
			continue   # (a cave up out of a river stands at its bank, not at the stairwell: BankMouth, FIX.636)
		stairs += 1
		var spot: Array = RoomLayout.EXITS[way]["at"]
		# Seated (MapLayout.seat_vertical(), which the explorer calls once the layout is the catalogue's) it stands
		# at its anchor's way as placed, not at the way's default spot; unseated, at the default spot.
		var seated: bool = bool(record.get("seated", false))
		# A hand may choose the model standing there (the Dark Tower by the Grey Mountains road). What stands there is
		# LocalSpaceRoot.stairwell_model(): a rules' icon gives way to the anchor's own way, a stair head or a shaft's rim,
		# so a space a hand enters by a way up or down that the rules found across a side, its icon "cave" from them
		# (the Misty mine under A Small Depression, 2026-10-05), stands there as a shaft too.
		# A footprint a hand stood (its Portal's `at`: Under the Waterfall behind the fall of 8469, MAPEDIT.74) stands where the
		# hand put it (Storeys.place_vertical()), still inside its anchor and under its way's model.
		var by_hand: bool = record["footprint_by"] == "hand"
		var at_stairwell: bool = (record["footprint_by"] == "stairwell" or by_hand) and bool(record["inside"]) and SpaceEntries.front_side(record) == -1 \
			and (by_hand or seated or (LayoutPlacement.fit_in_units(record)["at"] as Vector2).is_equal_approx(Vector2(float(spot[0]), float(spot[1])))) \
			and (record["icon"] in ["stair", "shaft"] or record["icon_by"] == "hand"
				or LocalSpaceRoot.stairwell_model_of(map, visuals, record) in ["stair", "shaft"])
		if at_stairwell and record["display"] == "miniature":
			# Where it fits over or under its anchor, its entrance stands right over or under the stairwell -- seated,
			# moved off it by the reach of its way back at its scale (east to +X, north to -Z), so that the way back
			# is over or under the anchor's way.
			var entrance: Vector3 = RectIndex.room_transform(layout, SpaceEntries.front_into(record), record["parent"]).origin
			var centre: Vector3 = record["footprint_centre"]
			var reach: Vector2 = (record.get("reach", Vector2.ZERO) as Vector2) * float(record["scale"]) if seated else Vector2.ZERO
			var middle := Vector2(centre.x - reach.x, centre.z + reach.y)
			at_stairwell = Vector2(entrance.x, entrance.z).is_equal_approx(middle) \
				and is_equal_approx(entrance.y, centre.y + (1.0 if way == "up" else -1.0) * Grid.LEVEL_HEIGHT)
		if not at_stairwell:
			off_stair.append(id)
	print("  %d spaces: %s" % [SpaceNesting.space_ids(layout).size(), counts])
	check(twice.is_empty(), "No room is in two frames: %s" % [twice.slice(0, 5)])
	check(doorless.is_empty(), "Every space has its entrance among its own rooms: %s" % [doorless.slice(0, 5)])
	check(not_entered.is_empty(), "Every space drawn is entered from its anchor into its entrance: %s" % [not_entered.slice(0, 5)])
	check(stairs >= 150 and off_stair.is_empty(),
		"The %d spaces entered by a way up or down stand at their anchor's stairwell as a stair head or a shaft: %s" % [stairs, off_stair.slice(0, 5)])
	# A few named places, as the survey found them.
	var moria: Dictionary = layout.space(space_holding(layout, "mume:14605767"))
	var goblins: Dictionary = layout.space(space_holding(layout, "mume:7647268"))
	check(moria.get("display", "") == "portal" and moria.get("icon", "") == "cave" and moria.get("name", "") == "Moria",
		"Moria's gate is a cave mouth: %s %s" % [moria.get("display"), moria.get("icon")])
	check(goblins.get("display", "") == "portal" and goblins.get("icon", "") == "cave" and goblins.get("name", "") == "Goblin-town",
		"Goblin-town's gate is a cave mouth: %s %s" % [goblins.get("display"), goblins.get("icon")])
	var tharbad: Dictionary = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if record["name"] == "Tharbad" and (tharbad.is_empty() or (record["members"] as Array).size() > (tharbad["members"] as Array).size()):
			tharbad = record
	var rivendell: Dictionary = layout.space(space_holding(layout, "mume:15593793"))
	check(tharbad.get("display", "") == "portal" and tharbad.get("icon", "") == "town" and (tharbad.get("claimed", []) as Array).size() > 164
		and str(tharbad.get("evidence", "")).contains("merged"),
		"Tharbad, the town within its walls and the rooms outside them merged, is a walled town: %s %s, %d rooms" % [tharbad.get("display"),
			tharbad.get("icon"), (tharbad.get("claimed", []) as Array).size()])
	check(rivendell.get("display", "") == "portal" and rivendell.get("icon", "") == "gate" and rivendell.get("name", "") == "Rivendell",
		"Rivendell keeps its gate, by hand: %s %s" % [rivendell.get("display"), rivendell.get("icon")])
	# MAPEDIT.83: the old dwarven mine is entered down from A Small Depression (8224) into A Crumbling Shaft (8132), the
	# hand's way in, over Pandora's layer too; the Icy Blackness's way out west to Bottom of a Waterfall (8210) is a way out
	# only, and no cave mouth stands there.
	var mine: Dictionary = layout.space(space_holding(layout, "mume:13186082"))
	var mine_front: Dictionary = layout.front_way(space_holding(layout, "mume:13186082"))
	check(str(mine_front.get("room", "")) == "8224" and SpaceEntries.front_stair(mine) == "down" and str(mine_front.get("to", "")) == "8132",
		"The Misty mine is entered down from 8224 into 8132, not at 8210's one-way way out: %s %s %s" % [mine_front.get("room"),
			SpaceEntries.front_stair(mine), mine_front.get("to")])
	# A town is drawn as one (TownModel) and a village as one, not as a town's gate; a camp keeps its gate.
	check(str(rules_entry_holding(layout, rules, "2422").get("icon", "")) == "village", "Bagshot Row, Hobbiton, is a village by the rules")
	# FIX.64b: Fornost's A Long Hallway, nine roofed rooms of one house, is a house by the rules, as the hand has it;
	# Tharbad's sewers (The Tube) keep their door, no word of theirs saying a building.
	check(str(rules.entries.get(space_holding(layout, "mume:15854124"), {}).get("icon", "")) == "house"
		and str(rules.entries.get(space_holding(layout, "mume:12552802"), {}).get("icon", "")) == "door",
		"A Long Hallway is a house by the rules, The Tube keeps its door: %s %s" % [rules.entries.get(space_holding(layout, "mume:15854124"), {}).get("icon"),
		rules.entries.get(space_holding(layout, "mume:12552802"), {}).get("icon")])
	var icon_settings := RuleSettings.new()
	check(SpaceKind.settlement_icon("Trail in the Camp", 34, true, icon_settings) == "gate" and SpaceKind.settlement_icon("Small Street", 70, true, icon_settings) == "town"
		and SpaceKind.settlement_icon("Homestead Road", 16, true, icon_settings) == "village" and SpaceKind.settlement_icon("Hallway", 9, false, icon_settings) == "gate",
		"A camp keeps its gate, a large place of streets is a town, a homestead a village, a hallway nothing of the kind")
	for model: Array in [["town", TownModel.walled(16.0, 16.0, {}, "test")], ["village", TownModel.village(16.0, 16.0, {}, "test", true)]]:
		var labels: PackedStringArray = []
		for part: Array in model[1]:
			labels.append(str(part[2]))
		if model[0] == "town":
			check("Wall" in labels and "Houses" in labels and labels.size() >= 5, "A walled town has its wall, its houses and their roofs: %s" % labels)
		else:
			# Its hobbit-holes are hills or the Shire's hobbit-hole models (SmialModel), by its seed.
			var holes: bool = ("HillTurf" in labels and "HillDoor" in labels) or Array(labels).any(func(label: String) -> bool: return label.begins_with("HillModel_"))
			check("Hedge" in labels and holes, "A Shire village has its hedge and its hobbit-holes: %s" % labels)
	var ruin: Dictionary = layout.space(space_holding(layout, "mume:1676006"))
	var low: Vector3i = (ruin.get("box", {}) as Dictionary).get("low", Vector3i.ZERO)
	var high: Vector3i = (ruin.get("box", {}) as Dictionary).get("high", Vector3i.ZERO)
	check(not ruin.is_empty() and low.x == high.x and low.y == high.y and high.z - low.z == 6 and (ruin["fallbacks"] as Array).is_empty()
		and ruin["icon"] == "tower", "The ruined tower off the Old East Road stands stacked, seven storeys in one column: %s to %s" % [low, high])
	# Forlond was a gate of its own by hand (2026-09-25); since TODO 1.18 (the user, 2026-09-29) the Grey
	# Havens are one instance and Forlond is part of it, its North Gate a second way in
	# (tests/big_places_smoke.gd checks its rooms).
	var havens: Dictionary = layout.space(space_holding(layout, "mume:10673363"))
	check(havens.get("display", "") == "portal" and space_holding(layout, "mume:11130152") == space_holding(layout, "mume:10673363"),
		"Forlond is part of the Grey Havens' one instance, not a space of its own: the Havens %s" % [havens.get("display", "none")])
	# What the rules cost: a run (kept in the cache), the result taken again, and laying out. The budgets are
	# stretched by how much busier than it has cores the machine is: with other builds running the same work
	# takes two or three times as long, and says nothing of the layout.
	var started: int = Time.get_ticks_usec()
	var again: SpaceRules = SpaceRulesLoad.derive(app.catalogue, app.overlay)
	var derived_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var run_ms: float = float((census.get("ms", {}) as Dictionary).get("total", 0.0))
	var busy: float = load_factor()
	print("  the rules run in %.0f ms and were kept; taken again from %s in %.1f ms; the spaces laid out in %s ms; the machine %.2f times as busy as it has cores" % [
		run_ms, again.source, derived_ms, layout.apply_ms, busy])
	check(again.source in ["memory", "cache"], "The rules' result is taken again, not worked out: %s" % again.source)
	# By the clock only with --perf (the nightly variant, on an idle machine; FEAT.37): beside other tests these failed
	# four times at a load of 11-14 (301-565 ms) while every other check passed, which made the test serial.
	if perf:
		timing_check(derived_ms < 250.0 * busy, "The rules' result is taken again in %.1f ms, under %.0f" % [derived_ms, 250.0 * busy])
		timing_check(float(layout.apply_ms.get("total", INF)) < 2500.0 * busy,
			"Laying out every space costs well under the load: %s against %.0f ms" % [layout.apply_ms, 2500.0 * busy])

## How much busier than it has cores the machine is: its load over the last minute (/proc/loadavg) over
## its processors, and 1 where that is less or cannot be read, as off Linux (machine_load(), tests/test_support.gd).
static func load_factor() -> float:
	var minute: float = machine_load()
	if minute < 0.0:
		return 1.0
	return maxf(1.0, minute / maxf(1.0, float(OS.get_processor_count())))

## A space entered by a way down, seen from its anchor: its marker stands at the anchor room's
## stairwell, and none of its rooms is built.
func check_stairwell_marker() -> void:
	var layout: MapLayout = app.layout
	var chosen: StringName = &""
	for id: StringName in RectIndex.spaces_in(layout, MapLayout.WORLD):
		# One its anchor has the way down into: where the space is left only by a one-way exit up into the anchor,
		# nothing stands there (LocalSpaceRoot.way_leads_in()).
		# Not one entered out of water: nothing stands at the lake's face (MapLayout.water_down(), MAPEDIT.77).
		if SpaceEntries.front_stair(layout.space(id)) == "down" and LocalSpaceRoot.way_leads_in(app.catalogue, layout.space(id)) \
				and not layout.water_down(str(layout.front_way(id).get("room", "")), "down"):
			chosen = id
			break
	check(not chosen.is_empty(), "Some space in the world is entered by a way down")
	if chosen.is_empty():
		return
	var record: Dictionary = layout.space(chosen)
	var anchor: String = str(layout.front_way(chosen).get("room", ""))
	app.navigator.request_room(anchor, true)
	await settle_scene()
	var window: MapWindow = app.window
	var root: LocalSpaceRoot = window.local_spaces.space_roots.get(chosen)
	check(root != null and root.icon != null and root.icon.kind in ["stair", "shaft"] and none_built(window, root),
		"At %s the space %s entered by its way down is a %s, none of its rooms built" % [anchor, chosen, root.icon.kind if root != null and root.icon != null else "nothing"])
	if root == null:
		return
	var place: Dictionary = window.places(anchor).get("exit:down", {})
	var pivot: Vector3 = window.center(anchor) + RoomLayout.point(place)
	check(root.global_position.is_equal_approx(pivot), "and it stands at the room's stairwell: %s at %s" % [root.global_position, pivot])
	# The marker is the head of the way the room itself is drawn with: a stair's over a flight or a slope, a shaft's over anything climbed.
	var way_kind: String = str(place.get("way", ""))
	var wanted: String = "stair" if way_kind in LocalSpaceRoot.STAIR_WAYS else "shaft"
	check(root.icon != null and (way_kind.is_empty() or str(record.get("icon_by", "")) == "hand" or root.icon.kind == wanted),
		"and it is the head of the room's own way down, a %s over its %s" % [root.icon.kind if root.icon != null else "nothing", way_kind])
	# The head of a way up is a landing and no doorway: the door at the top is the room upstairs', not the room's below -- the Pine Grove's "fully renders its doorway, even though its up there".
	app.navigator.request_room("17720", true)
	await settle_scene()
	if space_holding(layout, "mm:18070") == layout.space_of("17720"):
		return      # one legend home holds the Pine Grove and the Guild (MAPEDIT.293): the way up has no head
	var up: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space_holding(layout, "mm:18070"))
	check(up != null and up.icon != null and up.icon.kind == "stair" and up.icon.has_node("Landing") and not up.icon.has_node("Arch"),
		"At the Pine Grove the way up to the Guild of Mystics is a landing and no arch: %s" % [
			up.icon.get_children().map(func(child: Node) -> String: return str(child.name)) if up != null and up.icon != null else "nothing"])

## The models at an instance's other ways in, as the window stands them: a hobbit-hole's front inside
## Bridgefields, facing into the room, with no door of the room's own on that side. (The tunnels' mouth in the cell west
## of A Beautiful Valley is no longer pinned: MAPEDIT.850, 2073e875d, moved the valley a cell east.)
func side_doors_drawn() -> void:
	for case: Array in [["2773", "hut", true]]:
		var room: String = case[0]
		app.navigator.request_room(room, true)
		await settle_scene()
		var key := StringName("%s|%s|0" % [space_holding(app.layout, "mume:10760459"), room])
		var door: LocalSpaceRoot = app.window.local_spaces.space_roots.get(key)
		check(door != null and door.icon != null and door.icon.kind == case[1] and none_built(app.window, door),
			"At %s the way into the tunnels' instance stands as a %s: %s" % [room, case[1], door.icon.kind if door != null and door.icon != null else "nothing"])
		if door == null:
			continue
		var middle: Vector3 = app.window.center(room)
		var offset: Vector3 = door.global_position - middle
		check((offset.x < -Grid.SIZE * 0.5 + 0.01) != bool(case[2]) and offset.x < 0.0 and absf(offset.z) < 0.01,
			"on the west, %s the room: %s" % ["inside" if case[2] else "across the side from", offset])
		var bound: Dictionary = MapPresentation.boundary(app.catalogue, app.overlay, room, 0)
		check(not bool(bound["door"]), "and the room builds no door of its own there: %s" % [bound])
	# Which footprints meet the world's land along a wandering line (GroundEdges.blends_with_land()): portals in the
	# world beside their anchor. A space standing in another frame -- an instance's, a miniature's -- keeps its flat
	# ground, and so does every miniature (its ground is stands_on_land()'s matter).
	var blending: int = 0
	var wrong: Array[String] = []
	for id: StringName in SpaceNesting.space_ids(app.layout):
		var record: Dictionary = app.layout.space(id)
		if not GroundEdges.blends_with_land(app.layout, id):
			continue
		blending += 1
		if str(record.get("display", "")) == "miniature" or StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD \
				or bool(record.get("inside", true)) or record.has("cells"):
			wrong.append(str(id))
	print("  %d portals' footprints blend with the land" % blending)
	check(blending > 0 and wrong.is_empty(), "%d portals' footprints blend with the land, none in another frame nor a miniature: %s" % [blending, wrong])
	var hole: LocalSpaceRoot = app.window.local_spaces.space_roots.get(StringName("%s|2773|0" % space_holding(app.layout, "mume:10760459")))
	if hole != null and hole.icon != null:
		var names: Array = hole.icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
		check(("Door" in names and "Front" in names) or ("Model" in names and hole.icon.has_meta("smial_model")),
			"The holes' way in is a hobbit-hole's front, or one of the Shire's hobbit-hole models: %s %s" % [names, hole.icon.get_meta("smial_model", "")])

## Stepping into and out of the places drawn as models, and what the window does then; and walking
## into the miniatures, which keeps the world drawn round them.
func real_crossings() -> void:
	var window: MapWindow = app.window
	# The Prancing Pony at two thirds and the Weapon Shop, both in Bree: Bree's streets stay drawn, the
	# body goes in at the miniature's size, and walks back out.
	for walk: Array in [["117078", "117079", space_holding(app.layout, "mume:11103264")], ["117651", "117652", space_holding(app.layout, "mume:10977145")]]:
		app.navigator.request_room(str(walk[0]), true)
		await settle_scene()
		var outside: StringName = window.active_frame
		var kept: Array[String] = window.cache.order()
		var street: MapRoomView = window.views.get(str(walk[0]))
		var miniature: LocalSpaceRoot = window.local_spaces.space_roots.get(walk[2])
		check(miniature != null and miniature.display == "miniature", "At %s the miniature %s stands in the window" % [walk[0], walk[2]])
		var way: String = app.walker.step_way(str(walk[0]), str(walk[1]))
		check(way in Grid.SIDES, "From %s into %s is a walk: %s" % [walk[0], walk[1], way])
		app.navigator.request_room(str(walk[1]))
		await settle_scene()
		app.walker.settle_size(app.actor)
		app.walker.fit_to_room(1.0)
		var scale: float = miniature.scale.x if miniature != null else 1.0
		check(window.active_frame == outside and window.cache.order() == kept and street != null and street.visible,
			"Into %s the frame round it stays drawn: %s" % [walk[2], window.active_frame])
		check(is_equal_approx(app.actor.scale.x, scale) and is_equal_approx(window.drawn_scale(str(walk[1])), scale),
			"and the body stands at the miniature's size: %s of %s" % [app.actor.scale.x, scale])
		app.navigator.request_room(str(walk[0]))
		await settle_scene()
		app.walker.settle_size(app.actor)
		app.walker.fit_to_room(1.0)
		check(window.views.get(str(walk[0])) == street and is_equal_approx(app.actor.scale.x, 1.0), "and back out in the same street, at full size")
	for walk: Array in [["1191", "1494", space_holding(app.layout, "mume:6638479")], ["117063", "117064", space_holding(app.layout, "mume:5449420")],
			["14967", "34357", space_holding(app.layout, "mume:14605767")], ["8896", "113418", space_holding(app.layout, "mm:113418")]]:
		app.navigator.request_room(str(walk[0]), true)
		await settle_scene()
		var outside: StringName = window.active_frame
		var roots: Array[StringName] = []
		roots.assign(window.local_spaces.space_roots.keys())
		check(walk[2] in roots, "At %s the space entered from it stands in the window: %s" % [walk[0], roots])
		var views_before: int = window.views.size()
		var started: int = Time.get_ticks_usec()
		check(app.walker.step_way(str(walk[0]), str(walk[1])) == "enter", "From %s into %s is entering" % [walk[0], walk[1]])
		app.navigator.request_room(str(walk[1]))
		var entering_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		var put_away: FrameCache.Entry = window.cache.entry_of(str(walk[0]))
		check(window.active_frame == walk[2] and put_away != null and put_away.frame == outside, "Into %s, with %s kept hidden" % [walk[2], outside])
		var hidden: bool = put_away != null
		for view: MapRoomView in (put_away.state.views.values() if put_away != null else []):
			hidden = hidden and not view.visible
		check(hidden, "Everything of the frame outside is hidden")
		await settle_scene()
		var inside_views: int = window.views.size()
		started = Time.get_ticks_usec()
		app.navigator.request_room(str(walk[0]))
		var leaving_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		check(window.active_frame == outside and window.views.size() == views_before, "and out again, the same rooms shown: %d %d" % [window.views.size(), views_before])
		print("  %s -> %s: entering %.1f ms, leaving %.1f ms, %d rooms inside, %d outside" % [walk[0], walk[1], entering_ms, leaving_ms, inside_views, views_before])
	# The ridge's one way north leads into whichever state of the Small Village MUME puts the body in (MAPEDIT.82, MAPEDIT.1018):
	# the map of 2026-11-25 has the door to the Razed Village (113418) only (walked above), the intact village's room (9191) a
	# way back south; the hand's `into` keeps the ridge the intact village's way in.
	app.navigator.request_room("8896", true)
	await settle_scene()
	var ridge_frame: StringName = window.active_frame
	app.navigator.request_room("9191")
	await settle_scene()
	check(window.active_frame == space_holding(app.layout, "mume:12440403"), "From the ridge into the intact Small Village: %s" % window.active_frame)
	app.navigator.request_room("8896")
	await settle_scene()
	check(window.active_frame == ridge_frame, "and back on the ridge: %s" % window.active_frame)
	# Elostirion's storeys: only the body's is drawn, up the stair is the storey over it, and out of
	# the door the body stands in front of the model.
	app.navigator.request_room("1191", true)
	await settle_scene()
	app.navigator.request_room("1494")
	await settle_scene()
	check(window.views.has("113542") and not window.views.has("114531") and not window.views.has("113791"),
		"Inside Elostirion only the ground floor is drawn: %s" % [window.views.keys()])
	app.navigator.request_room("114531")
	await settle_scene()
	check(window.center("114531").is_equal_approx(window.center("1494") + Vector3.UP * Grid.LEVEL_HEIGHT)
		and window.views.has("114535") and not window.views.has("1494"), "The first floor stands over the ground floor, drawn alone")
	var first_floor: Vector3 = window.center("114531")
	app.navigator.request_room("1494")
	await settle_scene()
	check(first_floor.is_equal_approx(window.center("1494") + Vector3.UP * Grid.LEVEL_HEIGHT), "one level height up")
	app.navigator.request_room("1191")
	await settle_scene()
	var door: Dictionary = SpaceNesting.inner_footprint(app.layout, "1191", 1)
	check(not door.is_empty() and app.actor.position.z > window.center("1191").z - 0.01, "Out of the tower the body stands in front of its door")
	# A click on the Pony's common room, drawn at two thirds in the street.
	app.navigator.request_room("117078", true)
	await settle_scene()
	var pony: LocalSpaceRoot = window.local_spaces.space_roots.get(space_holding(app.layout, "mume:11103264"))
	if pony != null and window.views.has("117611"):
		check(pony.lamp_count() == 0 and is_equal_approx(pony.window_scale(), 2.0 / 3.0) and window.views["117611"].miniature,
			"The Pony's root is at two thirds, with no lamps, and stretched to fill its footprint: %s" % pony.scale)
		var hit: Vector3 = window.views["117611"].global_position
		check(RectIndex.pick(app.layout, window.active_frame, hit, window.origin, app.body_view.current) == "117611", "A click on the Pony's common room picks it")
	else:
		check(false, "The Pony's common room is built in the street")
	# A closed building stands only on a hole of the frame drawn (SpaceNesting.holes(); FIX.565: the Game Room, realised in Bree,
	# leaves Bree's ground at its old cell, no box).
	var stray_masses: Array = window.masses.keys().filter(func(cell: Vector3i) -> bool: return not SpaceNesting.holes(app.layout, window.active_frame).has(cell))
	check(stray_masses.is_empty(), "Every closed building in the street stands on a hole of its frame: %s" % [stray_masses])

## Top of the Hill, a perch: squeezed into the cell of the Foot of the Hill and drawn with it as a
## miniature there, the top higher than the foot. Both are walked in place: from the path into the
## foot, up to the top and back, the window never leaves the world, keeps the rooms round the path
## drawn, and the body stands on the miniature.
func perch_walked_in_place() -> void:
	var window: MapWindow = app.window
	var space: StringName = space_holding(app.layout, "mume:14661055")
	check(app.layout.space_of("12524") == space and app.layout.space_of("12535") == space
		and app.layout.frame_of("12524") == MapLayout.WORLD and app.layout.frame_of("12535") == MapLayout.WORLD
		and RectIndex.authored_cell(app.layout, "12524") == app.catalogue.coordinate("12524")
		and RectIndex.authored_cell(app.layout, "12535") - RectIndex.authored_cell(app.layout, "12524") == Vector3i(-1, 0, 0),
		"The top of the hill stands beside its foot, which keeps its own cell, on one storey of its own layout, both rooms of the world: %s %s" % [
			RectIndex.authored_cell(app.layout, "12524"), RectIndex.authored_cell(app.layout, "12535")])
	app.navigator.request_room("12160", true)
	await settle_scene()
	var outside: StringName = window.active_frame
	var root: LocalSpaceRoot = window.local_spaces.space_roots.get(space)
	check(outside == MapLayout.WORLD and root != null and root.display == "miniature" and window.views.has("12524") and window.views.has("12535"),
		"From the path the hill stands in the window, its two rooms the window's")
	check(app.walker.step_way("12160", "12524") == "south", "The path's way south into the foot of the hill is walked: %s" % app.walker.step_way("12160", "12524"))
	var path_rooms: Array[String] = []
	path_rooms.assign(window.views.keys())
	app.navigator.request_room("12524")
	await settle_scene()
	# The window is centred on the foot's rectangle now, a room's width from the path's: about as many rooms.
	check(window.active_frame == outside and window.views.has("12160") and window.views.has("12524") and window.views.size() * 10 >= path_rooms.size() * 9,
		"At the foot the world stays drawn round it: %d rooms, %d from the path" % [window.views.size(), path_rooms.size()])
	var foot: Vector3 = window.center("12524")
	check(foot.is_equal_approx(window.to_global(window.views["12524"].position)), "The body's room at the foot is where the layout draws it")
	check(app.walker.step_way("12524", "12535") == "up", "and the way up is walked: %s" % app.walker.step_way("12524", "12535"))
	app.navigator.request_room("12535")
	await settle_scene()
	var top: Vector3 = window.center("12535")
	check(window.active_frame == outside and window.views.has("12160") and top.is_equal_approx(window.to_global(window.views["12535"].position))
		and top.y > foot.y + 0.5, "Up on the top the world is still drawn, and the top stands higher than the foot: %.2f over %.2f" % [top.y, foot.y])
	print("  Top of the Hill: the body at %.2f on the top, %.2f at the foot, %d rooms drawn round it" % [top.y, foot.y, window.views.size()])
	check(app.layout.ground.band_lift("12535") > 0.5 and is_equal_approx(app.layout.ground.band_lift("12524"), 0.0),
		"The top is lifted over its foot, a room of the world raised: %s" % app.layout.ground.band_lift("12535"))
	app.navigator.request_room("12524")
	await settle_scene()
	check(app.walker.step_way("12524", "12160") == "north", "and from the foot the way north back to the path is walked")
	app.navigator.request_room("12160")
	await settle_scene()
	check(window.active_frame == outside and window.views.has("12160"), "Back on the path")

## The room under the mouse, all over the screen, at room zoom and zoomed out: in the world, away
## from the spaces standing in it and the cells their rooms left, what the old formula picked through
## the same camera; on a space's footprint, the room its miniature draws there or its entrance; and
## anywhere else the room of the window's frame drawn at the point.
func picks_agree(place: String) -> void:
	var camera: Camera3D = app.rig.camera
	var screen: Vector2 = app.get_viewport().get_visible_rect().size
	var layout: MapLayout = app.layout
	var window: MapWindow = app.window
	var tried: int = 0
	var found: int = 0
	var spaced: int = 0
	var vacated: int = 0
	# At the game's angle, and at the steepest the player can set (OrbitRig's 1.35), zoomed out: there a point on
	# house:mume:1758033's footprint picked 103346 at 1191, and one 0.6 off patch:mume:14342778's a room of it at
	# 117063 (FIX.92, 3ccd6f69's body; with the click on the land as drawn now, Walker.drawn_field()).
	for pose: Vector2 in [Vector2(48.0, 0.8), Vector2(400.0, 0.8), Vector2(400.0, 1.35)]:
		var size: float = pose.x
		app.rig.follow_enabled = false
		app.rig.focus = window.center(place) + Vector3.UP * 0.7
		app.rig.pitch = pose.y
		camera.size = size
		app.rig.update_camera()
		# The camera's rays follow its transform as the frame takes it up: where the window had nothing left to build
		# (an instance's whole storey, MapWindow.storey_reach()) settle_scene() returned in the step's own frame, and the rays
		# went out from where the camera stood before.
		await process_frame
		# 11 by 7 points in the map tier, every other point of the nightly variant's 21 by 13 (--full).
		var columns: int = 20 if full else 10
		var rows: int = 12 if full else 6
		for u: int in range(0, columns + 1):
			for v: int in range(0, rows + 1):
				var point := Vector2(screen.x * u / float(columns), screen.y * v / float(rows))
				var ray_origin: Vector3 = camera.project_ray_origin(point)
				var ray: Vector3 = camera.project_ray_normal(point)
				var picked: String = app.room_menu.room_at_screen(point)
				tried += 1
				if not picked.is_empty(): found += 1
				if absf(ray.y) < 0.00001:
					check(picked.is_empty(), "At %s a ray along the floor picks nothing" % place)
					continue
				# Where the ray meets the floors: the ground as drawn (RoomMenu.ground_hit(), R.3 P1), which the click
				# reads too; where it finds none, the eye's room's plane and over the land the storey's floor on the land
				# under each point (LayoutLand.ray_floor()), which over a hill or a raised room's ramp stood a few units off
				# the drawn ground and named the cell beside or behind.
				var hit: Vector3 = LayoutLand.ray_floor(layout, window.active_frame, ray_origin, ray, window.origin, app.body_view.current)
				var drawn: Dictionary = app.room_menu.ground_hit(ray_origin, ray)
				if not drawn.is_empty():
					hit = drawn["point"]
					if window.is_inside_tree():
						hit = window.global_transform.affine_inverse() * hit
				if hit == Vector3.INF:
					check(picked.is_empty(), "At %s a ray away from the floor picks nothing" % place)
					continue
				var at: Vector3 = hit + RectIndex.units(window.origin)
				var on: StringName = &""
				var strip: bool = false
				for space: StringName in RectIndex.spaces_in(layout, window.active_frame):
					# Not in the strip along the footprint's edge: a footprint spills up to a few units past the cells it
					# claims, and the pick asks the claimed cells (SpaceNesting.spaces_over()), so a point in that strip
					# is in the footprint and not yet over the space. The drawn ground moved with height-field step 2b
					# (the ground is the grid's), and one pixel of the 5,000 landed there (1191 at the patch 7048574's edge):
					# such a point is not asked.
					var record: Dictionary = layout.space(space)
					if RectIndex.footprint_holds(record, at):
						if RectIndex.footprint_holds(record, at + Vector3(EDGE_STRIP, 0.0, 0.0)) \
								and RectIndex.footprint_holds(record, at - Vector3(EDGE_STRIP, 0.0, 0.0)) \
								and RectIndex.footprint_holds(record, at + Vector3(0.0, 0.0, EDGE_STRIP)) \
								and RectIndex.footprint_holds(record, at - Vector3(0.0, 0.0, EDGE_STRIP)):
							on = space
						else:
							strip = true
				if strip and on.is_empty():
					checks_run += 1
					continue
				if not on.is_empty():
					spaced += 1
					# One of its rooms, or of a space nested in it drawn there: a house in a town.
					var within: bool = false
					var up: StringName = layout.space_of(picked) if not picked.is_empty() else MapLayout.WORLD
					while up != MapLayout.WORLD and not within:
						within = up == on
						up = layout.space(up).get("parent", MapLayout.WORLD)
					# The message is made only for a failure: some 2,500 checks a run.
					if picked == SpaceEntries.front_into(layout.space(on)) or within:
						checks_run += 1
					else:
						check(false, "At %s, zoom %d pitch %.2f, %s on %s picks one of its rooms or of a space nested in it, not %s" % [place, int(size), pose.y, point, on, picked])
					continue
				var cell := Vector3i(floori(hit.x / Grid.SIZE + 0.5) + window.origin.x,
					floori(-hit.z / Grid.SIZE + 0.5) + window.origin.y, window.horizon.level)
				var here: Array = layout.rooms_at(window.active_frame, cell)
				var expected: String = app.body_view.current if app.body_view.current in here else (str(here[0]) if not here.is_empty() else "")
				# Where rooms share the cell (a sized room's rectangle takes part of it), the one whose rectangle holds the
				# point: the eye's room, then the room whose drawn ground the ray met, then the first (RectIndex.pick_room()).
				var spot := Vector2(hit.x / Grid.SIZE + window.origin.x, -hit.z / Grid.SIZE + window.origin.y)
				var holding: Array = here.filter(func(id: Variant) -> bool:
					return layout.rect_in(str(id), window.active_frame).grow(0.0001).has_point(spot))
				var met: String = str(drawn.get("room", ""))
				if not holding.is_empty():
					expected = app.body_view.current if app.body_view.current in holding else (met if met in holding else str(holding[0]))
				elif not here.is_empty() and not app.body_view.current in here:
					# The free part of a cell its one sized room left (MAPEDIT.38: A Shack, 108324, in the west half of its
					# cell): nothing stands there, so nothing is picked.
					expected = ""
				# A ray landing within a hundredth of a cell outside the picked room's rectangle is the edge of that room, not a
				# stray pick (2026-10-17: 1191, 113591's north edge, 0.01 over, after the land's heights moved by hundredths).
				var on_edge: bool = expected.is_empty() and not picked.is_empty() and layout.rect_in(picked, window.active_frame).grow(0.02).has_point(spot)
				if picked == expected or on_edge:
					checks_run += 1
				else:
					var rects: Array = []
					for id: Variant in here:
						rects.append("%s %s" % [id, layout.rect_in(str(id), window.active_frame)])
					check(false, "At %s, zoom %d pitch %.2f, %s picks %s, not %s (at %s, the ground's room %s, the cell's %s)" % [
						place, int(size), pose.y, point, expected, picked, spot, met, rects])
				if window.active_frame == MapLayout.WORLD and not layout.has_land():
					var grid: String = old_pick(app.catalogue, hit, window.origin, window.horizon.level, app.body_view.current)
					if grid != expected:
						vacated += 1
						check(expected.is_empty() and layout.space_of(grid) != MapLayout.WORLD,
							"At %s, zoom %d pitch %.2f, %s the grid's %s is only left out where a space took it: %s" % [place, int(size), pose.y, point, grid, expected])
		await process_frame
	app.rig.pitch = 0.8
	app.rig.update_camera()
	check(found > 20, "At %s the screen was mostly over rooms: %d of %d points" % [place, found, tried])
	print("  picks at %s: %d of %d on a room, %d on a space, %d where a space's room left the world" % [place, found, tried, spaced, vacated])
	app.rig.follow_enabled = true
