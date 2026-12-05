# tier: map
extends "res://tests/test_support.gd"
# GroundEdges (TODO R.2, docs/current/ground-and-ways.md, "Plates, edges and skirts"): one set of answers for how the grounds of level 0 meet. Every edge
# of the world's level 0 between two cells a room or a footprint lays, or one of them and the land, asked from both
# sides (GroundEdges.join()):
#
# - a disagreement: the two sides answer differently (STRAIGHT, GROUND, LAND);
# - a seam: two grounds that blend under the open sky (GroundEdges.cell_ground()'s kind), whose levels lie within
#   SEAM_GAP of each other, that do not both answer GROUND or LAND (the straight line the user sees, E1 in
#   docs/current/testing-and-tools.md, "Visual checks").
#
# Counted by the owners of the two cells (room, foot, land). Landing L1 moved the rules as they were: no edge between a
# room and a room or the land disagrees but beside a room under a bridge's deck, and every seam (220) had a footprint on
# one side: seams 1 and 2 of the design. L2 joins them: no seam is left, and nothing disagrees but under the deck. L3
# lets a street give way to the land on its open sides (check_streets()); L3b lets its paving blend with the rooms
# beside it where nothing is built along the side (a walled side is no seam).
#
# Without --map, made-up checks of the moved helpers only.
#
#   ./run.sh --headless --script tests/ground_edges_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

## The largest gap of level between two grounds that still meet as one ground (the design's "about 2"): a bigger one
## keeps its face, since heights are for play.
const SEAM_GAP: float = 2.0
## The names of GroundEdges' owners and joins, for the report.
const OWNERS: Array[String] = ["none", "room", "foot", "land"]
const JOINS: Array[String] = ["straight", "ground", "land"]

var failed: bool = false
var app: Node3D

func run() -> void:
	made_up()
	if not Array(OS.get_cmdline_user_args()).any(func(word: String) -> bool: return word.begins_with("--map=")):
		print("Ground edges: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	await real_map()
	end_test(1 if failed else 0)

## The helpers moved as they were.
func made_up() -> void:
	check(GroundEdges.from_land(Vector4(1, 0, 0, 0), Vector2(-8.0, 0.0)) == 0.0, "A side the land lies across is 0 from it")
	check(GroundEdges.from_land(Vector4.ZERO, Vector2.ZERO) == INF, "No side: nowhere near the land")
	# MapTerrain's own copies of these tables are gone (the forwarder round), so there is no twin left to hold them to:
	# what is held is that the lists of kinds name kinds a terrain has, and that land and water are told apart.
	var kinds: Array = GroundEdges.TYPES.values()
	var strangers: Array = (GroundEdges.BLENDED_TYPES + GroundEdges.LAND_TYPES + GroundEdges.WATER_TYPES).filter(func(kind: int) -> bool: return not kinds.has(kind))
	var both: Array = GroundEdges.LAND_TYPES.filter(func(kind: int) -> bool: return GroundEdges.WATER_TYPES.has(kind))
	check(strangers.is_empty() and both.is_empty() and GroundEdges.WATER_TYPES.has(GroundEdges.TYPES["WATER"]) and not GroundEdges.LAND_TYPES.has(GroundEdges.TYPES["CITY"]),
		"The blended, land and water kinds are kinds a terrain has (GroundEdges.TYPES), none both land and water: %s %s" % [strangers, both])
	check(GroundEdges.STRAIGHT != GroundEdges.GROUND and GroundEdges.GROUND != GroundEdges.LAND, "Three joins")
	# The easing by side (TerrainFacts.land_side()): an edge as land_edge() makes it for a room with the land MERGED
	# across its north side and FACED across its west one -- the land 3 under the floor everywhere, the north cell
	# eased towards, the west one faded out near. All of the land's height on the north line, none along the west side.
	var edge := PackedFloat32Array([0.0, 0.0])
	for _i: int in range(TerrainFacts.EDGE_LATTICE * TerrainFacts.EDGE_LATTICE):
		edge.append(-3.0)
	edge.append(float(TerrainFacts.side_bit(1)))
	edge.append(float(TerrainFacts.side_bit(0)))
	check(TerrainFacts.side_bit(0) == 1 << 3 and TerrainFacts.side_bit(1) == 1 << 7 and TerrainFacts.side_bit(2) == 1 << 5
		and TerrainFacts.side_bit(3) == 1 << 1, "A side's bit is its cell's among the nine")
	check(is_equal_approx(TerrainFacts.ease_weight(edge, Vector2(0.0, -8.0)), 1.0), "The merged side eases: all of it on the north line")
	check(is_equal_approx(GroundHeight.room_ground_at(PackedFloat32Array(), edge, Vector2(2.0, -8.0)), -3.0), "... down to the land there")
	var along_faced: float = 0.0
	for step: int in range(17):
		along_faced = maxf(along_faced, TerrainFacts.ease_weight(edge, Vector2(-8.0, -8.0 + step)))
	check(along_faced == 0.0, "The faced side does not ease: %.3f along the west line" % along_faced)
	check(TerrainFacts.ease_weight(edge, Vector2(-6.5, -8.0)) < 0.5 and TerrainFacts.ease_weight(edge, Vector2(-3.5, -8.0)) > 0.99,
		"The merged side's easing fades out over EASE_TAPER from the faced one")
	made_up_foot()

## A room of fields on a made-up land of 5 and the footprint of a space standing in the world beside it: they meet as one
## ground within JOIN_GAP, and stand apart past it (a side fact's drop, as at Rivendell's gate on the real map).
func made_up_foot() -> void:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "", "name": "A Field", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	var layout: MapLayout = map.layout
	# The land is 5 under the field and `beside` under the cell the space stands in (north of it), which says how far
	# the space's ground lies from the room's: its `land` (LayoutPlacement.stand()).
	var beside: Array[float] = [6.5]
	LayoutLand.set_land(layout, func(_x: int, y: int) -> float: return 5.0 if y <= 0 else beside[0])
	var overlay := MapOverlay.new()
	# A space of one room north of the field, laid out as a real one is (apply_spaces() lists its Portals and front way).
	map.index_room({"room_id": "2", "server_id": "", "name": "A Hut", "attributes": {}, "map_position_enu": [0, 1, 0],
		"fields": {"terrain": ["BUILDING"]}, "exits": {"south": {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]}}})
	map.rooms["1"]["exits"]["north"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["2"]}
	var id := &"space:made-up"
	var instance: Dictionary = lay_made_up(map, overlay, "instance")
	check(str(layout.front_way(id).get("room", "")) == "1", "The made-up space has its front way, outside at room 1")
	var floor_: float = layout.ground.room_floor("1")
	check(is_equal_approx(floor_, 5.0) and is_equal_approx(GroundEdges.room_foot_gap(map, overlay, "1", id), 1.5)
		and GroundEdges.room_meets_foot(map, overlay, "1", id),
		"A room and a footprint 1.5 apart meet as one ground: floor %.2f, gap %.2f, land %s" % [floor_, GroundEdges.room_foot_gap(map, overlay, "1", id), instance.get("land")])
	beside[0] = 5.0 - GroundEdges.JOIN_GAP - 0.5
	lay_made_up(map, overlay, "instance")
	check(not GroundEdges.room_meets_foot(map, overlay, "1", id) and GroundEdges.room_foot_gap(map, overlay, "1", id) < INF,
		"... and stand apart by their levels alone %.1f below it" % (GroundEdges.JOIN_GAP + 0.5))
	lay_made_up(map, overlay, "miniature")
	check(GroundEdges.room_foot_gap(map, overlay, "1", id) == INF, "A miniature's footprint never meets the land's ground, whatever the level")

## The made-up space, said as a hand's layer of schema 4 says it, loaded and laid out through the layout's own entry
## points (OverlayIO, apply_spaces()); returns its record.
func lay_made_up(map: MapCatalogue, overlay: MapOverlay, display: String) -> Dictionary:
	var file: String = "user://ground-edges-%d.json" % OS.get_process_id()
	AtomicFile.write_text(file, JSON.stringify({"schema": 4, "world": "mume", "spaces": {"space:made-up": {"name": "Made Up", "family": "house",
		"rooms": ["2"], "front": "1 north", "display": display, "origin": "hand",
		"portals": {"1 north": {"at": [0, 1], "size": [1, 1]}}}}}))
	check(OverlayIO.load_files(overlay, [file], map), "The made-up space loads: %s" % overlay.error)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), overlay.room_positions())
	return map.layout.space(&"space:made-up")

func real_map() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		return
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	check(layout.has_land(), "The world has its land")
	var started: int = Time.get_ticks_msec()
	# The cells of level 0 a room of the world or a footprint stands in.
	var cells: Dictionary[Vector3i, bool] = {}
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
			continue
		for cell: Vector3i in layout.cells_under(id):
			if cell.z == 0:
				cells[cell] = true
	var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	for cell: Vector3i in claimed:
		if cell.z == 0:
			cells[cell] = true
	var memo: Dictionary = {}
	var grounds: Dictionary[Vector3i, Dictionary] = {}
	var ground_of := func(cell: Vector3i) -> Dictionary:
		if not grounds.has(cell):
			grounds[cell] = GroundEdges.cell_ground(catalogue, overlay, cell, memo)
		return grounds[cell]
	var disagree: Dictionary[String, int] = {}
	var joins: Dictionary[String, int] = {}
	var street_blends: int = 0
	var seams: Dictionary[String, int] = {}
	var ledges: int = 0
	var examples: Dictionary[String, Array] = {}
	var edges: int = 0
	# The sides the planes-and-faces stage held a face on (a side fact or the catalogue's wall): a footprint across one lies
	# below or above its room as the words say (the coordinator, 2026-10-20: "the words win").
	var faced: Dictionary = faced_sides()
	var foot_straight: Dictionary[String, int] = {"with a fact": 0, "the way the fact says": 0, "beside a faced footprint": 0,
		"without": 0, "never meet": 0, "ledge": 0}
	var faced_feet: Dictionary[StringName, bool] = {}
	var apart: Array[Dictionary] = []
	var unfaced: Array[String] = []
	for cell: Vector3i in cells:
		for side: int in range(4):
			var other: Vector3i = cell + Grid.OFFSETS[side]
			# Each edge once: from the cell west or south of it where both are listed.
			if cells.has(other) and side in [0, 3]:
				continue
			var a: Dictionary = ground_of.call(cell)
			var b: Dictionary = ground_of.call(other)
			if int(a["owner"]) == GroundEdges.NONE or int(b["owner"]) == GroundEdges.NONE:
				continue
			# Inside one room or one footprint: one ground.
			if int(a["owner"]) == int(b["owner"]) and str(a["who"]) == str(b["who"]):
				continue
			edges += 1
			var pair: String = "%s|%s" % [OWNERS[mini(int(a["owner"]), int(b["owner"]))], OWNERS[maxi(int(a["owner"]), int(b["owner"]))]]
			var here: int = GroundEdges.join(catalogue, overlay, cell, side, memo)
			var there: int = GroundEdges.join(catalogue, overlay, other, (side + 2) % 4, memo)
			var join_key: String = "%s %s" % [pair, JOINS[here]]
			joins[join_key] = joins.get(join_key, 0) + 1
			if pair == "room|foot":
				var room_first: bool = int(a["owner"]) == GroundEdges.ROOM
				var room: String = str((a if room_first else b)["who"])
				var space := StringName(str((b if room_first else a)["who"]))
				var room_side: int = side if room_first else (side + 2) % 4
				var way: String = str((faced.get(room, {}) as Dictionary).get(Grid.SIDES[room_side].left(1), ""))
				if not way.is_empty():
					faced_feet[space] = true
				if here == GroundEdges.STRAIGHT or there == GroundEdges.STRAIGHT:
					var gap: float = GroundEdges.room_foot_gap(catalogue, overlay, room, space)
					if RoomFacts.climb_side(layout, room) == room_side:
						foot_straight["ledge"] += 1
					elif gap == INF:
						foot_straight["never meet"] += 1
					elif not way.is_empty():
						foot_straight["with a fact"] += 1
						var below: bool = float(layout.space(space).get("land", 0.0)) < layout.ground.room_floor(room)
						if below == (way == "down"):
							foot_straight["the way the fact says"] += 1
					else:
						apart.append({"space": space, "row": "%s %s (%s) | %s, %.2f apart" % [room, Grid.SIDES[room_side], layout.room_name(room), space, gap]})
			# A room of dry land under a bridge is ground only to the water on its course (GroundEdges.cell_room()), while
			# the rooms beside it take its ground for theirs: the one disagreement the rules always had, under the deck.
			var under_deck: bool = [a, b].any(func(g: Dictionary) -> bool:
				return int(g["owner"]) == GroundEdges.ROOM and not LayoutLand.under_bridge(layout, str(g["who"])).is_empty())
			if here != there:
				var key: String = "%s%s %s/%s" % [pair, " under a deck" if under_deck else "", JOINS[here], JOINS[there]]
				disagree[key] = disagree.get(key, 0) + 1
				note(examples, "disagree " + pair, "%s %s %s|%s" % [cell, Grid.SIDES[side], a["who"], b["who"]])
			var plates: bool = int(a["owner"]) in [GroundEdges.ROOM, GroundEdges.FOOT] and int(b["owner"]) in [GroundEdges.ROOM, GroundEdges.FOOT]
			# A street (paving, or bare earth or sand, FIX.116) keeps its edge where a wall, a fence or a hedge stands
			# along it (L3b).
			var paving: bool = int(a["owner"]) == GroundEdges.ROOM and int(b["owner"]) == GroundEdges.ROOM \
				and (int(a["kind"]) in GroundEdges.STREET_KINDS or int(b["kind"]) in GroundEdges.STREET_KINDS)
			if paving and here == GroundEdges.GROUND:
				street_blends += 1
			if paving and not GroundEdges.paving_open(catalogue, overlay, str(a["who"]), [-1, 0, 1, 0][side], [0, -1, 0, 1][side], str(b["who"])):
				plates = false
			# A way up or down drawn as a ledge on the side (RoomFacts.climb_side(), docs/current/ground-and-ways.md, "Ways up and down") keeps its face
			# from both rooms (GroundEdges.room_join()): the ledge is the edge, whatever the step. Since FIX.125 P1 and P4
			# (c3f282dd, 6d6ecf32; landed in the one bake for all, 423026b0, 2026-10-09) the readings' and the hand's ways
			# in the open are such ledges with steps of 1.5 too, under SEAM_GAP: a face kept on purpose, no seam.
			var ledge: bool = int(a["owner"]) == GroundEdges.ROOM and int(b["owner"]) == GroundEdges.ROOM \
				and (RoomFacts.climb_side(layout, str(a["who"])) == side or RoomFacts.climb_side(layout, str(b["who"])) == (side + 2) % 4)
			if plates and int(a["kind"]) >= 0 and int(b["kind"]) >= 0 and absf(float(a["level"]) - float(b["level"])) <= SEAM_GAP \
					and (here == GroundEdges.STRAIGHT or there == GroundEdges.STRAIGHT):
				if ledge:
					ledges += 1
					note(examples, "ledge kept " + pair, "%s %s %s|%s gap %.2f" % [cell, Grid.SIDES[side], a["who"], b["who"],
						absf(float(a["level"]) - float(b["level"]))])
					continue
				# The room under a bridge's deck kept apart on purpose (the one disagreement allowed above): its one-sided
				# straight edge is that rule, not a seam (FIX.159's rope bridge over the Sloping Ravine, 113179|113156).
				if under_deck and here != there:
					note(examples, "deck kept " + pair, "%s %s %s|%s gap %.2f" % [cell, Grid.SIDES[side], a["who"], b["who"],
						absf(float(a["level"]) - float(b["level"]))])
					continue
				seams[pair] = seams.get(pair, 0) + 1
				note(examples, "seam " + pair, "%s %s %s|%s gap %.2f" % [cell, Grid.SIDES[side], a["who"], b["who"],
					absf(float(a["level"]) - float(b["level"]))])
	print("Ground edges: %d edges of level 0 over %d cells in %d ms" % [edges, cells.size(), Time.get_ticks_msec() - started])
	print("  disagreements: %s" % [disagree])
	print("  seams (open grounds within %.1f, straight): %s; ledges' faces kept within it: %d" % [SEAM_GAP, seams, ledges])
	for key: String in examples:
		print("  %s: %s" % [key, ", ".join(PackedStringArray(examples[key]))])
	# L2: a footprint meets the rooms and the footprints beside it as one ground. Every edge agrees but beside the room
	# under the Wooden Bridge's deck (kept apart on purpose), and no two open grounds within SEAM_GAP meet straight.
	for key: String in disagree:
		check(key.contains("under a deck"), "Both sides of an edge answer alike: %s (%d)" % [key, disagree[key]])
	for pair: String in seams:
		check(false, "No seam between open grounds within %.1f: %s (%d)" % [SEAM_GAP, pair, seams[pair]])
	print("  joins: %s" % [joins])
	# A footprint meets its rooms as one ground wherever no side fact faces it (room_meets_foot(), the made-up case in
	# made_up()): where they stand apart by their levels alone, a fact or the catalogue's wall on the room's side says so.
	# A footprint a fact faces from one of its rooms stands where the words put it (below Rivendell's 119699 and 7487): the
	# others of its rooms may stand apart from it, by their levels alone.
	for row: Dictionary in apart:
		if faced_feet.has(row["space"]):
			foot_straight["beside a faced footprint"] += 1
		else:
			foot_straight["without"] += 1
			unfaced.append(str(row["row"]))
	print("  rooms and footprints apart (straight): %s; by their levels with no fact: %s" % [foot_straight, unfaced.slice(0, 12)])
	if faced.is_empty():
		check(int(joins.get("room|foot ground", 0)) > 0, "Rooms and footprints meet as one ground somewhere (a world with no planes-and-faces stage)")
	else:
		check(unfaced.is_empty(), "A room and a footprint stand apart only across a side a fact faces; these do not: %s" % [unfaced.slice(0, 12)])
	print("  streets' paving meeting the ground beside it as one ground: %d edges" % street_blends)
	check(street_blends > 0, "A street's paving blends with the ground beside it somewhere (L3b): %d" % street_blends)
	await check_foot_roads(catalogue)
	check_streets(catalogue, overlay)
	check_eased_edges(catalogue)

## Seam 3, the roads (landing L2): the land paints a footprint's cells with the roads of the rooms beside them
## (GroundEdges.foot_roads(), GroundRaster.Base.add_foot()). The base worked out from the load's input with the feet's
## roads and without them: the mask, the grounds and the offsets the same bytes, and every road byte that differs in a
## cell a footprint claims.
func check_foot_roads(catalogue: MapCatalogue) -> void:
	await await_until(func() -> bool: return app.window.horizon.ground_table(catalogue) != null, 120.0, "the level's table")
	var table: GroundModel.GroundTable = app.window.horizon.ground_table(catalogue)
	check(table != null, "The level's table is to hand")
	if table == null:
		return
	var input: GroundRaster.BaseInput = app.world_terrain.takeup.base_input(catalogue, table)
	input.mipmaps = false
	var painted: int = 0
	for foot: Dictionary in input.feet:
		painted += (foot.get("roads", {}) as Dictionary).size()
	var with_roads: GroundRaster.Base = GroundRaster.build(input)["base"]
	for foot: Dictionary in input.feet:
		foot["roads"] = {}
	var without: GroundRaster.Base = GroundRaster.build(input)["base"]
	check(with_roads.mask == without.mask and with_roads.grounds == without.grounds and with_roads.offsets == without.offsets,
		"The feet's roads change no mask, ground or offset byte")
	var claimed: Dictionary = SpaceNesting.footprints(catalogue.layout, MapLayout.WORLD)
	var changed: int = 0
	var outside: Array[Vector2i] = []
	for at: int in range(with_roads.roads.size()):
		if with_roads.roads[at] == without.roads[at]:
			continue
		changed += 1
		var texel: int = at / 4
		var cell := Vector2i(with_roads.west + texel % with_roads.width, with_roads.north - texel / with_roads.width)
		if not claimed.has(Vector3i(cell.x, cell.y, 0)) and outside.size() < 6:
			outside.append(cell)
	print("  feet's roads: %d cells carry roads, %d road bytes differ, %d outside a footprint's cells %s" % [painted, changed,
		outside.size(), outside])
	check(painted > 0 and changed > 0, "Some footprint carries the roads beside it: %d cells, %d bytes" % [painted, changed])
	check(outside.is_empty(), "Every road byte that differs is in a footprint's cell: %s" % [outside])

## Seam 4, the streets (landing L3): a room of CITY under the open sky gives way to the land on a side nothing is built
## along (GroundEdges.open_city_sides(): MapPresentation.boundary()'s kind "none"); a walled, fenced or hedged side, a
## room INDOORS or under a roof keeps its straight edge.
func check_streets(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var streets: int = 0
	var giving: int = 0
	var givers: Array[String] = []
	var indoors_spanned: Array[String] = []
	var walled_spanned: Array[String] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
			continue
		var terrain: String = catalogue.field(id, "terrain", "")
		if not terrain in ["CITY", "INDOORS"]:
			continue
		var spans: Array = GroundEdges.land_spans(catalogue, id, GroundEdges.ground_type(catalogue, id),
			GroundEdges.lies_open(catalogue, overlay, id), overlay)
		var any: bool = spans.any(func(s: Array) -> bool: return not s.is_empty())
		# an INDOORS room that is a natural place (a pen, a roofless ruin under the open sky: PlaceFloor, FIX.266) is the land's ground
		if terrain == "INDOORS" and not PlaceFloor.natural_terrain(catalogue, id).is_empty():
			continue
		if terrain == "INDOORS" or MapPresentation.is_indoor(catalogue, overlay, id):
			if any and indoors_spanned.size() < 6:
				indoors_spanned.append(id)
			continue
		streets += 1
		giving += 1 if any else 0
		if any and givers.size() < 12:
			givers.append(id)
		var open: Array[bool] = GroundEdges.open_city_sides(catalogue, overlay, id)
		for side: int in range(4):
			# A side's own stretch (the corner's stretch of no length lies on a west or east side and is the corner's).
			var real: bool = (spans[side] as Array).any(func(s: Vector2) -> bool: return s.y - s.x > 0.01)
			if real and not open[side] and walled_spanned.size() < 6:
				walled_spanned.append("%s %s" % [id, Grid.SIDES[side]])
	print("  streets: %d rooms of CITY on level 0, %d give way to the land somewhere %s; indoors giving way %s; walled sides giving way %s" % [
		streets, giving, givers, indoors_spanned, walled_spanned])
	check(giving > 0, "Some street gives way to the land: %d of %d" % [giving, streets])
	check(indoors_spanned.is_empty(), "No room indoors gives way to the land: %s" % [indoors_spanned])
	check(walled_spanned.is_empty(), "No walled side gives way to the land: %s" % [walled_spanned])

## L4-A: in steep country a room's ground eases down to the land at its edge (TerrainFacts.land_edge(), ground_height()).
## On the line the floor gives way along, the ground stands on the land as the land is drawn (land_between() less
## LAND_UNDER, EASE_LIFT over it); and two rooms sharing a side stand at one height all along it.
func check_eased_edges(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var us: int = 0
	var edges: Dictionary[String, PackedFloat32Array] = {}
	var asked: int = 0
	var reliefs: Dictionary[String, PackedFloat32Array] = {}
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
			continue
		var at_start: int = Time.get_ticks_usec()
		var whole: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
		us += Time.get_ticks_usec() - at_start
		asked += 1
		# The eased edge alone (land_edge() is it, or a grid edge where the floor is the grid's).
		var edge: PackedFloat32Array = whole.slice(0, TerrainFacts.EDGE_SIZE) if not TerrainFacts.eased_edge(catalogue, id).is_empty() else PackedFloat32Array()
		if edge.is_empty():
			continue
		edges[id] = edge
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id)
		reliefs[id] = relief if not relief.is_empty() else TerrainFacts.flat_relief(catalogue, id)
	var worst_line: float = 0.0
	var lines: int = 0
	var worst_side: float = 0.0
	var sides: int = 0
	var off_sides: Array[String] = []
	# The easing by side: the rooms with a face against the land on a side (TerrainFacts.land_side() FACED) that ease
	# alone towards the land across another.
	var alone: int = 0
	var alone_lines: int = 0
	var alone_sides: int = 0
	var alone_wrong: Array[String] = []
	for id: String in edges:
		var cell: Vector3i = layout.cell_of(id)
		var floor: float = layout.ground.room_floor(id)
		var bits: int = int(edges[id][TerrainFacts.EDGE_BITS])
		var faced: bool = not TerrainFacts.eases_whole(catalogue, id)
		alone += 1 if faced else 0
		for side: int in range(4):
			var normal := Vector2([-1.0, 0.0, 1.0, 0.0][side], [0.0, -1.0, 0.0, 1.0][side])
			var along := Vector2(absf(normal.y), absf(normal.x))
			var k: int = [3, 7, 5, 1][side]
			if faced:
				# It eases on its MERGED sides only, and stands at its own height all along a FACED one and a room's.
				var meets: int = TerrainFacts.land_side(catalogue, id, side)
				var weight: float = 0.0
				for s: int in range(17):
					weight = maxf(weight, TerrainFacts.ease_weight(edges[id], normal * 8.0 + along * (-8.0 + s)))
				if (meets == TerrainFacts.MERGED) != (bits & (1 << k) != 0) and layout.ground.at_cell(cell + Grid.OFFSETS[side]) > 0.5:
					alone_wrong.append("%s %s: eased towards %s, the side %d" % [id, Grid.SIDES[side], bits & (1 << k) != 0, meets])
				if weight > 0.0 and (meets == TerrainFacts.FACED or not layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side]).is_empty()):
					alone_wrong.append("%s %s: %.3f of the land's height along a faced side or a room's" % [id, Grid.SIDES[side], weight])
			if bits & (1 << k):
				# Along the line: the point of the side's normal where the land's reach is (a fixed point of edge_reach()).
				for a: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
					var d: float = 0.0
					for _i: int in range(6):
						var local: Vector2 = normal * (8.0 - d) + along * a
						d = TerrainFacts.edge_reach(Vector2(edges[id][0] + local.x, edges[id][1] + local.y))
					var at: Vector2 = normal * (8.0 - d) + along * a
					# Where a side that does not ease is near, the easing fades out (EASE_TAPER): not on the land there.
					if TerrainFacts.ease_weight(edges[id], at) < 0.999:
						continue
					var ground: float = floor + GroundHeight.room_ground_at(reliefs[id], edges[id], at)
					var land: float = TerrainFacts.land_between(layout, Vector2(cell.x + at.x / Grid.SIZE, cell.y - at.y / Grid.SIZE)) \
						- TerrainFacts.LAND_UNDER
					worst_line = maxf(worst_line, absf(ground - land - TerrainFacts.EASE_LIFT))
					lines += 1
					alone_lines += 1 if faced else 0
			# A side shared with another room that eases: one height along it.
			if side < 2:
				continue
			for other: Variant in layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side]):
				if not edges.has(str(other)):
					continue
				var theirs: String = str(other)
				var worst: float = 0.0
				var none := PackedFloat32Array()
				for s: int in range(17):
					var a: float = -8.0 + s
					var mine_at: Vector2 = normal * 8.0 + along * a
					var their_at: Vector2 = -normal * 8.0 + along * a
					var mine: float = floor + GroundHeight.room_ground_at(reliefs[id], edges[id], mine_at)
					var their: float = layout.ground.room_floor(theirs) + GroundHeight.room_ground_at(reliefs[theirs], edges[theirs], their_at)
					# Against what the two met at before (their relief alone): a face or a step there is the layout's.
					var before: float = absf(floor + GroundHeight.room_ground_at(reliefs[id], none, mine_at)
						- layout.ground.room_floor(theirs) - GroundHeight.room_ground_at(reliefs[theirs], none, their_at))
					worst = maxf(worst, absf(mine - their) - before)
				sides += 1
				worst_side = maxf(worst_side, worst)
				if worst > 0.01:
					off_sides.append("%s|%s %.3f" % [id, theirs, worst])
				# A room that eases alone and the room beside it: each at its own height along the side, exactly.
				if faced or not TerrainFacts.eases_whole(catalogue, theirs):
					alone_sides += 1
					if worst > 0.001:
						alone_wrong.append("%s|%s %.3f apart along their side" % [id, theirs, worst])
	print("  eased edges: %d rooms in steep country (land_edge() %.1f us a room asked, %d asked); on the line %d points, worst %.3f off the land; %d shared sides, worst %.3f %s" % [
		edges.size(), float(us) / maxi(asked, 1), asked, lines, worst_line, sides, worst_side, off_sides])
	# Cut (step 2b): "some rooms ease down to the land". No eased edge is drawn for world rooms any more (may_ease() is
	# false on storey 0); the floor mesh is the grid's (land_edge() is a grid edge). Step 3/4 re-establish the ground.
	check(worst_line < 0.02, "On the line the ground stands on the land: %.3f off" % worst_line)
	# TODO FIX.93: shared sides in the Misty block did not meet; no per-room exception (FIX.345).
	check(off_sides.is_empty(), "Two rooms that ease meet along their side; these do not (FIX.93): %s" % [off_sides])
	print("  eased by side: %d rooms with a face against the land ease alone; on their merged sides' lines %d points on the land; %d sides shared with a room that eases; wrong %s" % [
		alone, alone_lines, alone_sides, alone_wrong.slice(0, 8)])
	# Cut (step 2b): "some room with a face on one side eases towards the land across another". No face on a cell line
	# is drawn for world rooms since step 2b (land_side() is NONE); the bake's bands and cliffs bring them back (step 3/4).
	check(alone_wrong.is_empty(), "A room with a face on a side eases on its merged sides only, and meets the rooms beside it: %s" % [alone_wrong.slice(0, 8)])

## Keeps the first few examples of a kind.
## The planes-and-faces stage's `faced` (tools/planes_faces_stage.faced()): {room: {letter: "up"|"down"}} from the world's
## planes_faces.json of the bake folder (BakeFolder.folder()); {} for a world the stage did not make.
static func faced_sides() -> Dictionary:
	var path: String = BakeFolder.folder().path_join("planes_faces.json")
	if not FileAccess.file_exists(path):
		return {}
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return (report as Dictionary).get("faced", {}) if report is Dictionary else {}

func note(examples: Dictionary[String, Array], key: String, what: String) -> void:
	if not examples.has(key):
		examples[key] = []
	if (examples[key] as Array).size() < 6:
		(examples[key] as Array).append(what)
