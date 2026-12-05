# tier: map
extends "res://tests/test_support.gd"

# A space entered by a way up or down -- a tower's storey, a cellar -- stands with the way back out of its
# entrance right over or under its anchor's way into it (MapLayout.place_vertical(), seat_vertical()): one
# stair or ladder for the two rooms, as a stacked pair of one frame shares one (RoomLayout.placed_ways()).
#
#   ./run.sh --headless --script tests/vertical_entrance_smoke.gd
#   ./run.sh --headless --script tests/vertical_entrance_smoke.gd -- --map=/path/to/arda.xml
#
# - On a made-up map: laid out (apply_spaces()) a tower's storey and a cellar stand as before, the entrance's
#   middle over the default spot of the anchor's way (RoomLayout.EXITS); seated (seat_vertical()), the two ways
#   meet in plan, a storey up or down, the footprint -- the distant map's tile -- at the anchor's way as it is
#   built, the storey's cells claimed where it now stands, a space nested in the storey carried with it, a
#   space placed across a side left as it was, and seating again changes nothing. A footprint a hand stood
#   stays where the hand put it.
# - With a map, loaded as the explorer loads it, which seats the spaces (MapExplorer.finish_load()): every
#   such space seated there, and the time that first seating took. Then laid out again in place (as adopt_overlay()
#   did before package D6) but not seated -- as the loader's thread leaves it -- and seated once more: the plan distance between the
#   two ends of every such way before and after seating; nearly every way meets, the rest are the ones whose
#   storey fits only with the entrance's middle there, and the footprint stands at the anchor's way. Prints the
#   distances, the worst left, what changed display or scale (with the anchor room), and both times.

const SpaceFixture = preload("res://tests/space_fixture.gd")
const MapSource = preload("res://tests/map_source.gd")
const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, name: String, description: String, position: Array, exits: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": ["NO_SUNDEATH"]}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	synthetic_checks()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await map_checks()
	if failed:
		end_test(1)
		return
	print("PASS: a space entered by a way up or down stands with its way back over or under its anchor's way")
	end_test(0)

## The two ends of the way into a space entered by a way up or down, in the units of the frame its anchor is
## drawn in, as the rooms are built (RoomLayout.resolve()): [the anchor's way, the entrance's way back].
static func ends(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> Array[Vector3]:
	var layout: MapLayout = catalogue.layout
	var way: String = SpaceEntries.front_stair(record)
	var back: String = "down" if way == "up" else "up"
	var anchor: String = SpaceEntries.front_room(record)
	var entrance: String = SpaceEntries.front_into(record)
	var active: StringName = layout.frame_of(anchor)
	var asked: Array[String] = [way]
	var returning: Array[String] = [back]
	var here: Dictionary = RoomLayout.resolve(catalogue, overlay, anchor, asked)["exit:" + way]
	var there: Dictionary = RoomLayout.resolve(catalogue, overlay, entrance, returning)["exit:" + back]
	return [RectIndex.room_transform(layout, anchor, active) * RoomLayout.point(here), RectIndex.room_transform(layout, entrance, active) * RoomLayout.point(there)]

static func apart(points: Array[Vector3]) -> float:
	return Vector2(points[0].x - points[1].x, points[0].z - points[1].z).length()

func synthetic_checks() -> void:
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	# A hall with a tower's storey over it, drawn far off by MMapper, and a closet off the storey.
	catalogue.index_room(room("1", "INDOORS", "Hall", "A bare hall.", [0, 0, 0], {"up": "10"}))
	catalogue.index_room(room("10", "INDOORS", "Tower Room", "A round room.", [30, 0, 1], {"down": "1", "east": "11"}))
	catalogue.index_room(room("11", "INDOORS", "Tower Store", "Sacks.", [31, 0, 1], {"west": "10", "east": "12"}))
	catalogue.index_room(room("12", "INDOORS", "Closet", "Brooms.", [32, 0, 1], {"west": "11"}))
	# A kitchen with a cellar under it; a yard with a shed beside it; a barn with a loft a hand placed.
	catalogue.index_room(room("2", "INDOORS", "Kitchen", "A trapdoor in the floor leads down.", [6, 0, 0], {"down": "20"}))
	catalogue.index_room(room("20", "INDOORS", "Cellar", "A cold cellar.", [40, 4, -1], {"up": "2"}))
	catalogue.index_room(room("3", "FIELD", "Yard", "A yard.", [12, 0, 0], {"east": "30", "up": "40"}))
	catalogue.index_room(room("30", "INDOORS", "Shed", "A shed.", [50, 0, 0], {"west": "3"}))
	catalogue.index_room(room("40", "INDOORS", "Loft", "A loft.", [60, 0, 1], {"down": "3"}))
	var layout: MapLayout = catalogue.layout
	# The loft's front Portal a hand put an eighth of a room west and three sixteenths south of the yard's middle (12, 0).
	LayoutSpaces.apply_spaces(layout, SpaceFixture.section({
		"tower": {"rooms": ["10", "11", "12"], "front": "1 up", "origin": "hand"},
		"closet": {"rooms": ["12"], "front": "11 east", "origin": "hand"},
		"cellar": {"rooms": ["20"], "front": "2 down", "origin": "hand"},
		"shed": {"rooms": ["30"], "front": "3 east", "origin": "hand"},
		"loft": {"rooms": ["40"], "front": "3 up", "origin": "hand", "portals": {"3 up": {"at": [11.875, -0.1875]}}}}))
	check(layout.warnings.is_empty(), "The made-up spaces apply without warnings: %s" % [layout.warnings])
	var tower: Dictionary = layout.space(&"tower")
	var cellar: Dictionary = layout.space(&"cellar")
	check(SpaceEntries.front_stair(tower) == "up" and SpaceEntries.front_stair(cellar) == "down" and layout.space(&"closet").get("parent", "") == &"tower",
		"The storey is entered up, the cellar down, and the closet from the storey: %s %s %s" % [SpaceEntries.front_stair(tower), SpaceEntries.front_stair(cellar),
			layout.space(&"closet").get("parent")])
	# Laid out on the loader's thread: the default spot, the entrance's middle over it.
	for record: Dictionary in [tower, cellar]:
		var spot: Array = RoomLayout.EXITS[SpaceEntries.front_stair(record)]["at"]
		var middle: Vector3 = RectIndex.room_transform(layout, SpaceEntries.front_into(record), MapLayout.WORLD).origin
		var centre: Vector3 = record["footprint_centre"]
		check(not bool(record["seated"]) and (LayoutPlacement.fit_in_units(record)["at"] as Vector2).is_equal_approx(Vector2(float(spot[0]), float(spot[1])))
			and Vector2(middle.x, middle.z).is_equal_approx(Vector2(centre.x, centre.z)),
			"Laid out, %s stands with its entrance's middle over the default spot of the way %s: %s under %s" % [record["id"],
				SpaceEntries.front_stair(record), middle, centre])
	var before: Dictionary = {"tower": apart(ends(catalogue, overlay, tower)), "cellar": apart(ends(catalogue, overlay, cellar))}
	var shed_before: Transform3D = layout.frame_transform(&"shed")
	var closet_before: Transform3D = layout.frame_transform(&"closet")
	var version: int = layout.version

	# Seated, on the main thread with the overlay: the two ways meet.
	var met: int = layout.seat_vertical(catalogue, overlay)
	check(met == 2 and layout.version > version, "Seated, the storey's and the cellar's ways meet, and the layout is newer: %d, version %d to %d" % [
		met, version, layout.version])
	for record: Dictionary in [tower, cellar]:
		var anchor: String = SpaceEntries.front_room(record)
		var way: String = SpaceEntries.front_stair(record)
		var points: Array[Vector3] = ends(catalogue, overlay, record)
		check(bool(record["ways_meet"]) and apart(points) < 0.01,
			"Seated, the way back out of %s stands right over or under its anchor's way %s: %.3f apart (%.3f before)" % [record["id"], way,
				apart(points), before[str(record["id"])]])
		check(is_equal_approx(points[1].y - points[0].y, (1.0 if way == "up" else -1.0) * Grid.LEVEL_HEIGHT),
			"a storey %s: %.2f" % [way, points[1].y - points[0].y])
		var asked: Array[String] = [way]
		var place: Dictionary = RoomLayout.resolve(catalogue, overlay, anchor, asked)["exit:" + way]
		var centre: Vector3 = record["footprint_centre"]
		check((LayoutPlacement.fit_in_units(record)["at"] as Vector2).is_equal_approx(Storeys.way_spot(layout, anchor, place))
			and Vector2(centre.x, centre.z).is_equal_approx(Vector2(points[0].x, points[0].z)),
			"and its footprint, the distant map's tile, stands at the anchor's way as built: %s at %s" % [LayoutPlacement.fit_in_units(record)["at"], place["at"]])
		# The storey's cells claimed where it stands now: the entrance's middle is on one of them.
		var middle: Vector3 = RectIndex.room_transform(layout, SpaceEntries.front_into(record), MapLayout.WORLD).origin
		var cell: Vector3i = RectIndex.cell_at(Vector2(middle.x / Grid.SIZE, -middle.z / Grid.SIZE),
			layout.cell_of(anchor).z + (1 if way == "up" else -1))
		check(record["display"] == "miniature" and (layout.claimed.vertical.get(MapLayout.WORLD, {}) as Dictionary).get(cell, &"") == record["id"],
			"and the cells it covers there are its own: %s at %s" % [record["display"], cell])
	print("Made-up map: the storey's two ways %.2f apart laid out, %.3f seated; the cellar's %.2f, %.3f" % [before["tower"],
		apart(ends(catalogue, overlay, tower)), before["cellar"], apart(ends(catalogue, overlay, cellar))])
	# What is placed in the storey goes with it; a space across a side stays where it was; a hand's footprint too.
	check(layout.frame_transform(&"closet").is_equal_approx(closet_before)
		and layout.chain_of(&"closet").is_equal_approx(layout.chain_of(&"tower") * layout.frame_transform(&"closet")),
		"The closet off the storey stands where it did in the storey, and the storey carries it: %s" % [layout.chain_of(&"closet").origin])
	check(layout.frame_transform(&"shed").is_equal_approx(shed_before), "The shed across the yard's side stands where it did")
	var loft: Dictionary = layout.space(&"loft")
	check(not bool(loft["seated"]) and (LayoutPlacement.fit_in_units(loft)["at"] as Vector2).is_equal_approx(Vector2(-2.0, -3.0)),
		"A footprint a hand stood stays where the hand put it: %s" % [LayoutPlacement.fit_in_units(loft)["at"]])
	# Seating again changes nothing.
	var placed: Transform3D = layout.frame_transform(&"tower")
	check(layout.seat_vertical(catalogue, overlay) == 2 and layout.frame_transform(&"tower").is_equal_approx(placed),
		"Seating again stands the storey where it stood")

func map_checks() -> void:
	var app: Node = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), "")
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	check_storeys_build_the_town(layout, catalogue, overlay)   # as the explorer laid it out, before the re-layout below
	var ids: Array[StringName] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if SpaceEntries.front_stair(record) in MapLayout.VERTICAL and catalogue.rooms.has(SpaceEntries.front_room(record)) \
				and SpaceEntries.front_room(record) in ExitRule.of_room(catalogue.rooms, SpaceEntries.front_into(record), "down" if SpaceEntries.front_stair(record) == "up" else "up"):
			ids.append(id)
	# The explorer seated them as it took the map up (finish_load()).
	var first_ms: float = layout.seat_ms
	var unseated: Array[StringName] = []
	for id: StringName in ids:
		var record: Dictionary = layout.space(id)
		var own: Dictionary = SpaceSchema.said_fit(record["entry"])
		if not bool(record.get("seated", false)) and not (own.has("cell_at") or own.has("at")):
			unseated.append(id)
	check(first_ms > 0.0 and unseated.is_empty(), "The explorer seats every such space as it takes the map up (%.0f ms): unseated %s" % [
		first_ms, unseated.slice(0, 8)])
	# Laid out again in place (adopt_overlay()'s way before D6), but not seated: as the loader's thread leaves it.
	layout.set_decks(LayoutLand.find_decks(layout, catalogue, overlay))
	LayoutSpaces.apply_spaces(layout, overlay.spaces(), SpaceRulesLoad.derive(catalogue, overlay), overlay.room_positions())
	LayoutLand.apply_elevation(layout, SpaceElevation.solve(catalogue, overlay))
	var before: Dictionary = {}
	var shown: Dictionary = {}
	var total: float = 0.0
	for id: StringName in ids:
		var record: Dictionary = layout.space(id)
		before[id] = apart(ends(catalogue, overlay, record))
		shown[id] = "%s %.2f" % [record["display"], float(record["scale"])]
		total += float(before[id])
	var started: int = Time.get_ticks_usec()
	var met: int = layout.seat_vertical(catalogue, overlay)
	var seat_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var after: Dictionary = {}
	var apart_met: Array[String] = []
	var left: Array[StringName] = []
	var off_way: Array[String] = []
	var changed: Array[String] = []
	var total_after: float = 0.0
	for id: StringName in ids:
		var record: Dictionary = layout.space(id)
		var points: Array[Vector3] = ends(catalogue, overlay, record)
		after[id] = apart(points)
		total_after += float(after[id])
		if bool(record["ways_meet"]):
			if float(after[id]) >= 0.01:
				apart_met.append("%s %.3f" % [id, after[id]])
		else:
			left.append(id)
			# One the hand did not stand stands with its entrance's middle over the way, on the cells that fit it so.
			if bool(record["seated"]) and not (record["reach"] as Vector2).is_zero_approx():
				apart_met.append("%s unmet but shifted" % id)
		# The footprint stands in the parent's frame: a miniature's own, where the anchor is a room of one.
		var centre: Vector3 = RectIndex.frame_in(layout, record["parent"], layout.frame_of(SpaceEntries.front_room(record))) * (record["footprint_centre"] as Vector3)
		if bool(record["seated"]) and Vector2(centre.x - points[0].x, centre.z - points[0].z).length() > 0.01:
			off_way.append("%s %s / %s" % [id, centre, points[0]])
		var now: String = "%s %.2f" % [record["display"], float(record["scale"])]
		if now != str(shown[id]):
			changed.append("%s (anchor %s) %s -> %s" % [id, SpaceEntries.front_room(record), shown[id], now])
	left.sort_custom(func(a: StringName, b: StringName) -> bool: return float(after[a]) > float(after[b]))
	var worst: Array[String] = []
	for id: StringName in left.slice(0, 8):
		var record: Dictionary = layout.space(id)
		worst.append("%s (%s %s from %s) %.2f, %s %.2f" % [id, SpaceEntries.front_into(record), SpaceEntries.front_stair(record), SpaceEntries.front_room(record), after[id],
			record["display"], float(record["scale"])])
	var count: int = maxi(ids.size(), 1)
	print("Spaces entered by a way up or down with a way back: %d; plan distance between the two ends, mean %.2f before, %.3f after; %d meet; seated in %.0f ms at first start, %.0f ms again" % [
		ids.size(), total / count, total_after / count, met, first_ms, seat_ms])
	print("Left apart (they fit only with the entrance's middle over the way): %s" % [worst])
	print("Display or scale changed by seating (%d): %s" % [changed.size(), changed])
	check(ids.size() >= 150, "The map has spaces entered by a way up or down: %d" % ids.size())
	check(apart_met.is_empty(), "Every space whose ways meet has them at one point, and no other is shifted: %s" % [apart_met.slice(0, 8)])
	check(met * 100 >= ids.size() * 95, "Nearly every such space has its two ways meet: %d of %d" % [met, ids.size()])
	check(off_way.is_empty(), "Every seated space's footprint stands at its anchor's way: %s" % [off_way.slice(0, 8)])
	app.queue_free()
	await process_frame

## Standing in a room of a town's frame builds the town (the Coordinator, 2026-11-07: from 11581, High above the City, the
## window built none of Tharbad after the 1107 map edits, its rooftops standing on storeys with nothing of the town's under
## them): by rule, for every frame that is not the world's nor a miniature's and holds a town -- twenty or more rooms of
## the open sky on CITY or ROAD terrain on one storey, its ground (the storey with most) -- every storey over it that holds a room not under rock
## and not a miniature's is kept under the ground's, or lower where the ground itself stands over a ledge (Storeys.town_base(), what MapWindow.key_storey() reads), so the window
## round a room there draws the town's rooms too.
func check_storeys_build_the_town(layout: MapLayout, map: MapCatalogue, visuals: MapOverlay) -> void:
	var cut_off: Array[String] = []
	var towns: int = 0
	for id: StringName in SpaceNesting.space_ids(layout):
		if layout.miniature_space(id):
			continue
		var frame: StringName = id
		var streets: Dictionary[int, int] = {}
		var rooms: Dictionary[int, Array] = {}
		var index: Dictionary = layout.index_of(frame)
		for cell: Vector3i in index:
			for room: String in index[cell]:
				if layout.realised(room) or layout.deathtrap(room) or RoomSky.sky_of(map, visuals, room, layout) == RoomSky.UNDERGROUND:
					continue
				(rooms.get_or_add(cell.z, []) as Array).append(room)
				if Storeys.street(map, layout, room) and RoomSky.sky_of(map, visuals, room, layout) == RoomSky.OPEN:
					streets[cell.z] = int(streets.get(cell.z, 0)) + 1
		# Its ground: the storey with most of such rooms (a gate or a ledge below it holds a few).
		var ground: int = 1000000
		var most: int = 0
		for storey: int in streets:
			if streets[storey] >= 20 and streets[storey] > most:
				ground = storey
				most = streets[storey]
		if ground == 1000000:
			continue
		towns += 1
		for storey: int in rooms:
			if storey > ground and Storeys.town_base(map, visuals, layout, frame, storey) > ground:
				cut_off.append("%s storey %d (%d rooms, e.g. %s) kept under %d, the ground %d (%s)" % [frame, storey, (rooms[storey] as Array).size(), (rooms[storey] as Array)[0], Storeys.town_base(map, visuals, layout, frame, storey), ground, streets])
	check(towns > 0, "Towns found to check: %d" % towns)
	check(cut_off.is_empty(), "Every storey over a town's ground is drawn with it, so that standing in a room of a space builds the space: %s" % [cut_off])
