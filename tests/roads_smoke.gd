# tier: map
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")


const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")

const WEST: int = 0
const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 3
const MEET: float = 0.01
const SHIFT_TOLERANCE: float = 0.01

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	users_case()
	one_way()
	row_of_three()
	lines()
	shifts()
	await walks_the_crossing()
	await draws_the_framed_road()
	await arrives_on_the_road()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		real_map(map_path)
		await real_walks(map_path)
	print("Roads smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func build(map: MapCatalogue, overlay: MapOverlay, ids: Array) -> Dictionary:
	var views: Dictionary = {}
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	return views

func free_all(views: Dictionary) -> void:
	for view: MapRoomView in views.values():
		view.free()

static func drawn_end(layout: MapLayout, view: MapRoomView, side: int) -> Dictionary:
	var widths: Vector4 = view.floor_inputs.get("road_widths", Vector4.ZERO)
	if widths[side] <= 0.0:
		return {}
	var offsets: Vector4 = view.floor_inputs.get("road_offsets", Vector4.ZERO)
	var edges: Vector4 = view.floor_inputs.get("edge_widths", Vector4.ZERO)
	return {"point": RoadLines.road_end(layout, view.id, side, offsets[side]), "width": edges[side] / Grid.SIZE}

func meets(layout: MapLayout, views: Dictionary, a: String, side: int, b: String, label: String) -> void:
	var crossing: Vector2 = RectIndex.way_crossing(layout, a, b)
	check(not is_nan(crossing.x) and RectIndex.side_toward(layout, a, b) == side, "%s: %s stands beside %s's side %d" % [label, b, a, side])
	var mine: Dictionary = drawn_end(layout, views[a], side)
	var theirs: Dictionary = drawn_end(layout, views[b], (side + 2) % 4)
	check(not mine.is_empty() and not theirs.is_empty(), "%s: both %s and %s draw a road that way: %s %s" % [label, a, b, mine, theirs])
	if mine.is_empty() or theirs.is_empty():
		return
	var shared: float = RectIndex.crossing_width(layout, a, b)
	check((mine["point"] as Vector2).distance_to(theirs["point"]) <= MEET and (mine["point"] as Vector2).distance_to(crossing) <= MEET,
		"%s: the two ends meet at the crossing %s: %s's %s, %s's %s" % [label, crossing, a, mine["point"], b, theirs["point"]])
	check(float(mine["width"]) <= shared + 0.0001 and float(theirs["width"]) <= shared + 0.0001
		and absf(float(mine["width"]) - float(theirs["width"])) <= 0.0001,
		"%s: the road is as wide at both ends and no wider than the %.3f cells they share: %.3f and %.3f" % [label, shared,
			mine["width"], theirs["width"]])
	print("Roads smoke: %s: both ends at (%.3f, %.3f), %.3f cells wide there, %.3f shared" % [label, crossing.x, crossing.y,
		mine["width"], shared])

func users_case() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "ROAD", {"east": "2"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "ROAD", {"west": "1"})
	LayoutOrder.add_room(map, "3", Vector3i(0, 3, 0), "ROAD", {"east": "4"})
	LayoutOrder.add_room(map, "4", Vector3i(1, 3, 0), "ROAD", {"west": "3"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {
		"2": {"at": [0.75, 0.25, 0], "size": {"cells": [0.5, 0.5]}},
		"4": {"at": [0.625, 2.5, 0], "size": {"cells": [0.25, 0.25]}},
	})
	check(layout.rect_of("2").is_equal_approx(Rect2(0.5, 0.0, 0.5, 0.5)), "Room 2 stands on the northern half of 1's east side: %s" % layout.rect_of("2"))
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var views: Dictionary = build(map, overlay, ["1", "2", "3", "4"])
	meets(layout, views, "1", EAST, "2", "The user's case, a whole room's road east into a room 0.5 on the north")
	meets(layout, views, "3", EAST, "4", "A road into a room sharing less than the road is wide")
	bends(views["1"], EAST, "The user's case")
	var kinds: Array[String] = []
	for entry: Variant in ((views["1"] as MapRoomView).long_sides[EAST] as Array):
		kinds.append(str(((entry as Array)[3] as Dictionary).get("kind", "")))
	check(not kinds.is_empty() and kinds.all(func(kind: String) -> bool: return kind == "none"),
		"No hedge stands on the side of 1 its road leaves by: %s" % [kinds])
	var pieces: Array[Dictionary] = MapRoomView.side_pieces(map, "1", EAST, ["2"], true)
	var opened: Array[Dictionary] = pieces.filter(func(piece: Dictionary) -> bool: return piece["open"])
	check(opened.size() == 1 and absf((float(opened[0]["from"]) + float(opened[0]["to"])) * 0.5 - 0.25) <= MEET,
		"The opening in 1's east side is at the crossing, 0.25 north: %s" % [opened])
	free_all(views)

func one_way() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "10", Vector3i(0, 0, 0), "ROAD", {"east": "11"})
	LayoutOrder.add_room(map, "11", Vector3i(1, 0, 0), "ROAD", {})
	LayoutOrder.add_room(map, "12", Vector3i(0, 3, 0), "ROAD", {"east": "13"})
	LayoutOrder.add_room(map, "13", Vector3i(1, 3, 0), "ROAD", {"west": "14"})
	LayoutOrder.add_room(map, "14", Vector3i(9, 9, 0), "ROAD", {"east": "13"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {
		"11": {"at": [0.75, -0.25, 0], "size": {"cells": [0.5, 0.5]}},
		"13": {"at": [0.75, 3.25, 0], "size": {"cells": [0.5, 0.5]}},
	})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var views: Dictionary = build(map, overlay, ["10", "11", "12", "13", "14"])
	meets(layout, views, "10", EAST, "11", "A one-way exit east into a room 0.5 on the south")
	meets(layout, views, "12", EAST, "13", "A room whose way back west leads elsewhere")
	var marker: Node3D = (views["10"] as Node).get_node_or_null("ExitWarning_east") as Node3D
	if marker != null and not marker.find_children("*", "Label3D", true, false).is_empty():
		marker = marker.find_children("*", "Label3D", true, false).front()
		var crossing: Vector2 = RectIndex.way_crossing(layout, "10", "11")
		check(absf(-marker.position.z / Grid.SIZE - (crossing.y - layout.rect_of("10").get_center().y)) <= MEET,
			"The one-way exit's marker stands in line with the crossing: %s, %s" % [marker.position, crossing])
	print("Roads smoke: the one-way exit's marker %s" % ("checked" if marker != null else "not built"))
	free_all(views)

func row_of_three() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "20", Vector3i(0, 0, 0), "ROAD", {"east": "21"})
	LayoutOrder.add_room(map, "21", Vector3i(1, 0, 0), "ROAD", {"west": "20", "east": "22"})
	LayoutOrder.add_room(map, "22", Vector3i(2, 0, 0), "ROAD", {"west": "21"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {
		"20": {"at": [-0.125, 0, 0], "size": {"cells": [0.75, 1]}},
		"21": {"at": [0.625, 0, 0], "size": {"cells": [0.75, 1]}},
		"22": {"at": [1.375, 0, 0], "size": {"cells": [0.75, 1]}},
	})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var views: Dictionary = build(map, overlay, ["20", "21", "22"])
	meets(layout, views, "20", EAST, "21", "A row of 0.75, the first two")
	meets(layout, views, "21", EAST, "22", "A row of 0.75, the last two")
	free_all(views)

static func crossing_at(side: int, offsets: Vector4, reach: Vector2) -> Vector2:
	match side:
		WEST:
			return Vector2(-reach.x, offsets[side])
		NORTH:
			return Vector2(offsets[side], -reach.y)
		EAST:
			return Vector2(reach.x, offsets[side])
	return Vector2(offsets[side], reach.y)

static func worst_turn(points: PackedVector2Array) -> float:
	var worst: float = 0.0
	for n: int in range(1, points.size() - 1):
		var before: Vector2 = points[n] - points[n - 1]
		var after: Vector2 = points[n + 1] - points[n]
		if before.length() < 0.0001 or after.length() < 0.0001:
			continue
		worst = maxf(worst, rad_to_deg(absf(before.angle_to(after))))
	return worst

static func off_square(first: Vector2, second: Vector2, side: int) -> float:
	if first.distance_to(second) < 0.0001:
		return 90.0
	var heading: Vector2 = (second - first).normalized()
	var normal := Vector2(1.0, 0.0) if side % 2 == 0 else Vector2(0.0, 1.0)
	return rad_to_deg(acos(clampf(absf(heading.dot(normal)), 0.0, 1.0)))

func lines() -> void:
	var reach := Vector2(8.0, 8.0)
	var dirt := Vector4(1.0, 1.0, 1.0, 1.0)
	var cases: Array = [
		["A road through, west to east", Vector4(3.6, 0.0, 3.6, 0.0), dirt, Vector4(1.6, 0.0, -2.0, 0.0), ["through"]],
		["A road through, north to south", Vector4(0.0, 3.6, 0.0, 3.6), dirt, Vector4(0.0, -1.2, 0.0, 2.0), ["through"]],
		["A corner, west to north", Vector4(3.6, 3.6, 0.0, 0.0), dirt, Vector4(1.5, -2.0, 0.0, 0.0), ["corner"]],
		["A corner, north to east", Vector4(0.0, 3.6, 3.6, 0.0), dirt, Vector4(0.0, 2.0, 1.1, 0.0), ["corner"]],
		["A corner, east to south", Vector4(0.0, 0.0, 3.6, 3.6), dirt, Vector4(0.0, 0.0, -1.7, 0.4), ["corner"]],
		["A footpath's corner, west to south", Vector4(1.6, 0.0, 0.0, 1.6), Vector4.ZERO, Vector4(2.0, 0.0, 0.0, -2.0), ["corner"]],
		["A road meeting a road through", Vector4(3.6, 0.0, 3.6, 3.6), dirt, Vector4(0.5, 0.0, -1.0, 1.8), ["through", "arm"]],
		["A road ending", Vector4(0.0, 0.0, 3.6, 0.0), dirt, Vector4(0.0, 0.0, -2.0, 0.0), ["arm"]],
	]
	for entry: Array in cases:
		var label: String = entry[0]
		var widths: Vector4 = entry[1]
		var styles: Vector4 = entry[2]
		var offsets: Vector4 = entry[3]
		var parts: Array[Dictionary] = RoadLines.road_parts(widths)
		var kinds: Array = parts.map(func(part: Dictionary) -> String: return str(part["kind"]))
		check(kinds == entry[4], "%s: drawn as %s, not %s" % [label, entry[4], kinds])
		for part: Dictionary in parts:
			var points: PackedVector2Array = RoadLines.road_line(part, widths, styles, offsets, reach)
			var sides: Array = part["sides"]
			var start: Vector2 = crossing_at(int(sides[0]), offsets, reach)
			var end: Vector2 = Vector2.ZERO if str(part["kind"]) == "arm" else crossing_at(int(sides[1]), offsets, reach)
			check(points.size() > 2 and points[0].distance_to(start) <= MEET and points[points.size() - 1].distance_to(end) <= MEET,
				"%s: its %s runs from %s to %s: %s .. %s" % [label, part["kind"], start, end, points[0], points[points.size() - 1]])
			if points.size() <= 2:
				continue
			var square: float = off_square(points[0], points[1], int(sides[0]))
			if str(part["kind"]) != "arm":
				square = maxf(square, off_square(points[points.size() - 2], points[points.size() - 1], int(sides[1])))
			var turn: float = worst_turn(points)
			var off: float = 0.0
			for point: Vector2 in points:
				off = maxf(off, RoadLines.road_distance(part, point, widths, styles, offsets, reach))
			check(square < 0.01 and turn <= MAX_TURN and off <= 0.02,
				"%s: its %s leaves its crossings square (%.4f degrees off), turns by at most %.1f degrees a step (%.2f), and lies on its own line (%.3f)" % [
					label, part["kind"], square, MAX_TURN, turn, off])
		print("Roads smoke: %s: %s, turning at most %.2f degrees a step" % [label, kinds,
			parts.map(func(part: Dictionary) -> float: return worst_turn(RoadLines.road_line(part, widths, styles, offsets, reach))).max()])

func shifts() -> void:
	var built: Array[MapLayout] = []
	for copy: int in range(2):
		var map := MapCatalogue.new()
		for x: int in range(8):
			var exits: Dictionary = {}
			if x > 0: exits["west"] = str(100 + x - 1)
			if x < 7: exits["east"] = str(100 + x + 1)
			LayoutOrder.add_room(map, str(100 + x), Vector3i(x, 0, 0), "ROAD", exits)
		for x: int in range(4):
			var exits: Dictionary = {}
			if x > 0: exits["west"] = str(200 + x - 1)
			if x < 3: exits["east"] = str(200 + x + 1)
			LayoutOrder.add_room(map, str(200 + x), Vector3i(x, 5, 0), "CITY", exits)
		for x: int in range(4):
			var exits: Dictionary = {}
			if x > 0: exits["west"] = str(300 + x - 1)
			if x < 3: exits["east"] = str(300 + x + 1)
			LayoutOrder.add_room(map, str(300 + x), Vector3i(x, 10, 0), "FIELD", exits)
		for x: int in range(3):
			map.room_table.change_exit(str(300 + x), "east", {"flags": map.room_table.exit_of(str(300 + x), "east")["flags"] + ["DOOR"]})
		LayoutOrder.add_room(map, "400", Vector3i(0, 20, 0), "FIELD", {"east": "401"})
		LayoutOrder.add_room(map, "401", Vector3i(2, 20, 0), "FIELD", {"west": "400"})
		LayoutSpaces.apply_spaces(map.layout, {}, null, {"400": {"size": {"cells": [2, 1], "grow": "ne"}}})
		built.append(map.layout)
	var layout: MapLayout = built[0]
	var shifted: int = 0
	var widest: float = 0.0
	var agree: bool = true
	for x: int in range(7):
		var a: String = str(100 + x)
		var b: String = str(100 + x + 1)
		var here: Vector2 = RectIndex.way_crossing(layout, a, b)
		agree = agree and here.is_equal_approx(RectIndex.way_crossing(layout, b, a)) and here.is_equal_approx(RectIndex.way_crossing(built[1], a, b))
		var off: float = absf(here.y) * Grid.SIZE
		widest = maxf(widest, off)
		shifted += 1 if off > 0.1 else 0
		check(is_equal_approx(here.x, x + 0.5), "The road's crossing %s-%s stands on the line between them: %s" % [a, b, here])
	check(agree, "Each pair's crossing is the same asked from either room and in another build of the map")
	check(widest <= MapLayout.CROSSING_SHIFT + 0.0001 and shifted >= 4,
		"The crossings along a road shift off their sides' middles, by at most %.1f units: %d of 7, the widest %.2f" % [
			MapLayout.CROSSING_SHIFT, shifted, widest])
	var pinned: int = roundi(RectIndex.line_hash(0, 5, 3, 0) * float(0xFFFFFF))
	check(pinned == LINE_HASH_5_3, "A line's shift is seeded from the line alone, as in every build: %d" % pinned)
	var still: Array[String] = []
	for pair: Array in [["200", "201"], ["201", "202"], ["300", "301"], ["301", "302"], ["400", "401"]]:
		var at: Vector2 = RectIndex.way_crossing(layout, str(pair[0]), str(pair[1]))
		var rect: Rect2 = layout.rect_of(str(pair[1]))
		if absf(at.y - rect.get_center().y) > 0.0001:
			still.append("%s-%s at %s" % [pair[0], pair[1], at])
	check(still.is_empty(), "No shift between a town's streets, through a gate, or beside a room of two cells: %s" % [still])
	for framed: Array in [["100", 2], ["101", 0]]:
		layout.framed_sides = {str(framed[0]): 1 << int(framed[1])}
		var held: Vector2 = RectIndex.way_crossing(layout, "100", "101")
		check(is_zero_approx(held.y) and held.is_equal_approx(RectIndex.way_crossing(layout, "101", "100")),
			"A framed way crosses at the middle of its side, asked from either room, framed at %s: %s" % [framed[0], held])
	layout.framed_sides = {}
	print("Roads smoke: along a road of 8 rooms %d of 7 crossings shift, the widest %.2f units; none in a town, at a gate or beside a room of two cells" % [
		shifted, widest])

const LINE_HASH_5_3: int = 11241900

func walks_the_crossing() -> void:
	var rooms: PackedStringArray = []
	for x: int in range(8):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 7: exits["east"] = str(x + 2)
		rooms.append(LocalSpaces.room_xml(str(x + 1), "", "Old Road", Vector3i(x, 0, 0), "ROAD", exits))
	var xml_path: String = "user://roads-smoke-%d.xml" % OS.get_process_id()
	SeedMaps.write(xml_path, SeedMaps.join(rooms))
	var baked_folder: String = BakedFixture.folder_for("roads-crossing")
	check_eq(BakedFixture.bake(xml_path, "", baked_folder), "", "the road of eight rooms is baked for the game to load")
	await BakedFixture.within(baked_folder, walk_crossing.bind(xml_path))

static func road_of_eight() -> String:
	var rooms: PackedStringArray = []
	for x: int in range(8):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 7: exits["east"] = str(x + 2)
		rooms.append(SeedMaps.room(str(x + 1), "", "Old Road", Vector3i(x, 0, 0), "ROAD", exits))
	var xml_path: String = "user://roads-framed-%d.xml" % OS.get_process_id()
	SeedMaps.write(xml_path, SeedMaps.join(rooms))
	return xml_path

func draws_the_framed_road() -> void:
	var plain := MapCatalogue.new()
	for x: int in range(8):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 7: exits["east"] = str(x + 2)
		LayoutOrder.add_room(plain, str(x + 1), Vector3i(x, 0, 0), "ROAD", exits)
	var from: int = 0
	for x: int in range(2, 7):
		var at: Vector2 = RectIndex.way_crossing(plain.layout, str(x), str(x + 1))
		if absf(at.y - plain.layout.rect_of(str(x)).get_center().y) * Grid.SIZE > SHIFT_TOLERANCE:
			from = x
			break
	check(from > 0, "A road of eight rooms has a crossing off its side's middle")
	if from == 0:
		return
	var xml_path: String = road_of_eight()
	var overlay_path: String = "user://roads-framed-%d.json" % OS.get_process_id()
	var hand: Dictionary = OverlaySchema.empty()
	hand["rooms"] = {str(from): {"props": [{"prop": "archway@east", "origin": "words", "evidence": "test"}]}}
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(hand)) == OK, "The overlay with an archway is written")
	var baked_folder: String = BakedFixture.folder_for("roads-framed")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the road with an archway is baked for the game to load")
	await BakedFixture.within(baked_folder, see_the_framed_road.bind(xml_path, overlay_path, str(from), str(from + 1)))

func see_the_framed_road(xml_path: String, overlay_path: String, a: String, b: String) -> void:
	var app: Node = await explorer(xml_path, overlay_path)
	check(app != null, "The explorer loads the road with an archway")
	if app == null:
		SeedMaps.remove(xml_path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay_path))
		return
	var layout: MapLayout = app.catalogue.layout
	check(int(layout.framed_sides.get(a, 0)) & (1 << EAST) != 0, "The bake frames the side the archway stands on: %s" % [layout.framed_sides])
	app.navigator.request_room(a, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	meets(layout, app.window.views, a, EAST, b, "A road through a framed side")
	var end: Dictionary = drawn_end(layout, app.window.views[a], EAST)
	check(not end.is_empty() and absf((end["point"] as Vector2).y - layout.rect_of(a).get_center().y) <= MEET,
		"A framed side's road is drawn through the middle of the side: %s" % [end])
	app.queue_free()
	await process_frame
	SeedMaps.remove(xml_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay_path))

func walk_crossing(xml_path: String) -> void:
	var app: Node = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(xml_path, "")
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var layout: MapLayout = app.catalogue.layout if app.catalogue != null else null
	check(layout != null, "The explorer loads the road of eight rooms")
	var from: String = ""
	for x: int in range(1, 7):
		var at: Vector2 = RectIndex.way_crossing(layout, str(x + 1), str(x + 2))
		if absf(at.y) * Grid.SIZE > Walker.DOORS_IN_LINE + 0.2:
			from = str(x + 1)
			break
	check(not from.is_empty(), "A crossing along the road is shifted by more than a step lets pass")
	if layout == null or from.is_empty():
		app.queue_free()
		SeedMaps.remove(xml_path)
		return
	var to: String = str(int(from) + 1)
	app.navigator.request_room(from, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	var crossing: Vector2 = RectIndex.way_crossing(layout, from, to)
	var point := Vector3((crossing.x - app.window.origin.x) * Grid.SIZE, 0.0, -(crossing.y - app.window.origin.y) * Grid.SIZE)
	var doors: PackedVector3Array = app.walker.doorways(from, to, "east", app.actor.position, app.walker.player_spot(to, "west"))
	check(doors.size() == 1 and RectIndex.flat(doors[0] - point, false).length() < 0.01,
		"A step east from %s goes through the crossing %s: %s" % [from, point, doors])
	walks_the_bank(app, from, to, point)
	app.navigator.request_room(to)
	var nearest: float = INF
	var furthest: float = 0.0
	for frame: int in range(600):
		if not app.actor.moving():
			break
		var at: Vector3 = app.actor.position
		nearest = minf(nearest, RectIndex.flat(at - point, false).length())
		for id: String in [from, to]:
			var local: Vector3 = at - app.window.center(id)
			if absf(local.x) <= Grid.SIZE * 0.5 and absf(local.z) <= Grid.SIZE * 0.5:
				furthest = maxf(furthest, road_off(app.window.views[id], local))
		await process_frame
	var spot: Vector3 = app.walker.player_spot(to, "west") - app.window.center(to)
	var stands: float = road_off(app.window.views[to], spot)
	check(nearest < 0.3 and furthest <= 1.8,
		"and the body walks through it (%.2f units off), never further off the road's line than its half-width: %.2f" % [nearest, furthest])
	print("Roads smoke: a step along a road through a crossing %.2f units off the straight way: through it %.2f units off, at most %.2f off the road's line, standing %.2f off it" % [
		absf(crossing.y) * Grid.SIZE, nearest, furthest, stands])
	app.queue_free()
	await process_frame
	SeedMaps.remove(xml_path)

const BANK_OFF: float = 4.0

func walks_the_bank(app: Node, from: String, to: String, crossing: Vector3) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var records: WayRecords = WayRecords.of(catalogue)
	var baked: Dictionary = records.side_rows
	var moved: Dictionary = baked.duplicate(true)
	var was_set: bool = catalogue.has_meta(WayRecords.OURS)
	var was: Variant = catalogue.get_meta(WayRecords.OURS) if was_set else null
	records.side_rows = moved
	var row: Dictionary = WayRecords.side_row(catalogue, from, "east")
	var faces: Dictionary = TypedRead.dict(row, "faces")
	check_eq(faces.size(), 2, "The way between the two rooms has a record with both its faces")
	var middle: Vector3 = app.window.center(from)
	var north: float = BANK_OFF if crossing.z > middle.z else -BANK_OFF
	for face: Dictionary in faces.values():
		var at: Array = TypedRead.arr(TypedRead.dict(face, "window"), "at")
		check(TypedRead.flag(face, "exit") and at.size() == 2, "Each face has an opening to pass: %s" % [face])
		if at.size() == 2:
			at[1] = north
	var opening := Vector3(crossing.x, 0.0, middle.z - north)
	for walk: Array in [[from, to, "east", app.actor.position, app.walker.player_spot(to, "west")],
			[to, from, "west", app.walker.player_spot(to, "west"), app.walker.player_spot(from, "east")]]:
		records.side_rows = baked
		put_ours(catalogue, was_set, was)
		var plain: PackedVector3Array = app.walker.doorways.callv(walk)
		check(plain.is_empty() or RectIndex.flat(plain[0] - opening, false).length() >= BANK_OFF, "The plain way %s keeps off the bank: %s" % [walk[2], plain])
		records.side_rows = moved
		catalogue.set_meta(WayRecords.OURS, true)
		row["on_bank"] = false
		check_eq(app.walker.doorways.callv(walk), plain, "A way %s without the bank's mark is walked as before" % walk[2])
		row["on_bank"] = true
		var doors: PackedVector3Array = app.walker.doorways.callv(walk)
		check(doors.size() == 1 and RectIndex.flat(doors[0] - opening, false).length() < 0.01,
			"A step %s from %s goes through the opening on the dry bank %s: %s" % [walk[2], walk[0], opening, doors])
	records.side_rows = baked
	put_ours(catalogue, was_set, was)

static func put_ours(catalogue: MapCatalogue, was_set: bool, was: Variant) -> void:
	if was_set:
		catalogue.set_meta(WayRecords.OURS, was)
	elif catalogue.has_meta(WayRecords.OURS):
		catalogue.remove_meta(WayRecords.OURS)

static func road_off(view: Node, local: Vector3) -> float:
	var record: Dictionary = view.ground_facts.road_lines
	if record.is_empty():
		return INF
	var nearest: float = INF
	for part: Dictionary in record["parts"]:
		nearest = minf(nearest, RoadLines.road_distance(part, Vector2(local.x, local.z), record["widths"], record["styles"],
			record["offsets"], record["reach"]))
	return nearest

const STANDS_OFF: float = 0.05
const WALK_OFF: float = 0.3
const CROWD_CLEAR: float = 1.5
const REAL_STRAIGHT: float = 0.96
const REAL_CORNER: float = 1.68

static func flagged_room(id: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary) -> String:
	var ways: Dictionary = {}
	for direction: String in exits:
		var exit: Array = exits[direction]
		ways[direction] = {"to": [exit[0]], "flags": exit.slice(1)}
	return SeedMaps.room(id, "", name, cell, terrain, ways)

func explorer(map_path: String, overlay_path: String) -> Node:
	var app: Node = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return null
	if app.catalogue == null:
		app.queue_free()
		return null
	return app

static func turns(view: Node) -> bool:
	var record: Dictionary = view.ground_facts.road_lines if view != null else {}
	for part: Dictionary in record.get("parts", []):
		if str(part["kind"]) == "corner":
			return true
	return false

func walk_road(app: Node, ids: Array) -> Dictionary:
	var result: Dictionary = {"straight": 0.0, "corner": 0.0, "stands": 0.0, "depth": 0.0, "aside": 0.0, "crowd": INF,
		"behind": [], "steps": 0}
	app.navigator.request_room(str(ids[0]), true)
	check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window round %s is drawn whole before the walk" % ids[0])
	var crowd: Array = []
	for k: int in range(12):
		crowd.append({"id": 500 + k, "name": "a traveller %d" % k, "type": "npc"})
	app.link.feed([["Room.Chars.Set", crowd]])
	for frame: int in range(240):
		if app.occupants._unbodied.is_empty():
			break
		await process_frame
	await create_timer(0.3).timeout
	for k: int in range(1, ids.size()):
		var from: String = str(ids[k - 1])
		var to: String = str(ids[k])
		var way: String = app.walker.step_way(from, to)
		app.navigator.request_room(to)
		for frame: int in range(900):
			var at: Vector3 = app.actor.position
			for id: String in [from, to]:
				var local: Vector3 = app.window.placement(id).affine_inverse() * at
				if absf(local.x) <= Grid.SIZE * 0.5 and absf(local.z) <= Grid.SIZE * 0.5:
					var view: Node = app.window.views.get(id)
					var kind: String = "corner" if turns(view) else "straight"
					result[kind] = maxf(float(result[kind]), road_off(view, Vector3(local.x, 0.0, local.z)))
					break
			if frame > 1 and not app.actor.moving():
				break
			await process_frame
		result["steps"] = int(result["steps"]) + 1
		var came: int = Grid.SIDES.find(MapPresentation.opposite(way))
		var spot: Vector3 = app.window.placement(to).affine_inverse() * app.actor.position
		spot.y = 0.0
		var view: Node = app.window.views.get(to)
		check(view != null, "The room walked into, %s, is built" % to)
		if came >= 0 and view != null and not (view.ground_facts.road_lines as Dictionary).is_empty():
			result["stands"] = maxf(float(result["stands"]), road_off(view, spot))
		if came >= 0:
			var normal: Vector3 = RectIndex.side_normal(came)
			result["depth"] = maxf(float(result["depth"]), absf(spot.dot(normal) - Walker.PLAYER_INSET))
			result["aside"] = maxf(float(result["aside"]), (spot - normal * spot.dot(normal)).length())
		var viewer: Vector3 = app.occupants.viewer
		for id: int in app.occupants.views:
			var stand: Vector3 = app.occupants.stand_point(id, app.occupants.mob_of(id))
			var towards := Vector3(stand.x - viewer.x, 0.0, stand.z - viewer.z)
			result["crowd"] = minf(float(result["crowd"]), towards.length())
			if towards.dot(app.occupants.viewer_facing) <= 0.0:
				(result["behind"] as Array).append("%d in %s" % [id, to])
		check(RectIndex.flat(viewer - app.actor.position, false).length() < 0.01,
			"The crowd stands ahead of where the body stands in %s: %s, %s" % [to, viewer, app.actor.position])
	app.link.feed([["Room.Chars.Set", []]])
	return result

func arrives_on_the_road() -> void:
	var rooms: PackedStringArray = []
	rooms.append(flagged_room("41", "Old Road", Vector3i(0, 0, 0), "ROAD", {"east": ["42"]}))
	rooms.append(flagged_room("42", "Old Road", Vector3i(1, 0, 0), "ROAD", {"west": ["41"], "east": ["43"], "north": ["60"]}))
	rooms.append(flagged_room("43", "Old Road", Vector3i(2, 0, 0), "ROAD", {"west": ["42"], "east": ["44"]}))
	rooms.append(flagged_room("44", "A Bend", Vector3i(3, 0, 0), "ROAD", {"west": ["43"], "north": ["45"]}))
	rooms.append(flagged_room("45", "A Bend", Vector3i(3, 1, 0), "ROAD", {"south": ["44"], "east": ["46"]}))
	rooms.append(flagged_room("46", "Old Road", Vector3i(4, 1, 0), "ROAD", {"west": ["45"], "east": ["47"]}))
	rooms.append(flagged_room("47", "Old Road", Vector3i(5, 1, 0), "ROAD", {"west": ["46"], "east": ["48"]}))
	rooms.append(flagged_room("48", "Old Road", Vector3i(6, 1, 0), "ROAD", {"west": ["47"]}))
	rooms.append(flagged_room("60", "Field", Vector3i(1, 1, 0), "FIELD", {"south": ["42"], "north": ["61"]}))
	rooms.append(flagged_room("61", "Field", Vector3i(1, 2, 0), "FIELD", {"south": ["60"]}))
	rooms.append(flagged_room("70", "Trail", Vector3i(0, 5, 0), "FIELD", {"east": ["71", "ROAD"]}))
	rooms.append(flagged_room("71", "Trail", Vector3i(1, 5, 0), "FIELD", {"west": ["70", "ROAD"], "north": ["72", "ROAD"]}))
	rooms.append(flagged_room("72", "Trail", Vector3i(1, 6, 0), "FIELD", {"south": ["71", "ROAD"], "east": ["73", "ROAD"]}))
	rooms.append(flagged_room("73", "Trail", Vector3i(2, 6, 0), "FIELD", {"west": ["72", "ROAD"], "east": ["74", "ROAD"]}))
	rooms.append(flagged_room("74", "Trail", Vector3i(3, 6, 0), "FIELD", {"west": ["73", "ROAD"]}))
	rooms.append(flagged_room("80", "Old Road", Vector3i(0, 9, 0), "ROAD", {"east": ["81"]}))
	rooms.append(flagged_room("81", "Old Road", Vector3i(1, 9, 0), "ROAD", {"west": ["80"], "east": ["82"]}))
	rooms.append(flagged_room("82", "Old Road", Vector3i(2, 9, 0), "ROAD", {"west": ["81"], "east": ["83"]}))
	rooms.append(flagged_room("83", "Old Road", Vector3i(3, 9, 0), "ROAD", {"west": ["82"]}))
	var xml_path: String = "user://roads-arrive-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://roads-arrive-%d.json" % OS.get_process_id()
	SeedMaps.write(xml_path, SeedMaps.join(rooms))
	var hand: Dictionary = OverlaySchema.empty()
	hand["rooms"] = {"81": {"place": {"spot:mobs": {"at": [0.0, 0.0], "facing": 0.0}}},
		"82": {"place": {"spot:shopkeeper": {"at": [3.0, 3.0], "facing": 0.0}}}}
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(hand)) == OK, "The made-up overlay is written")
	var baked_folder: String = BakedFixture.folder_for("roads")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the made-up map is baked for the game to load")
	await BakedFixture.within(baked_folder, arrive.bind(xml_path, overlay_path))

func arrive(xml_path: String, overlay_path: String) -> void:
	var app: Node = await explorer(xml_path, overlay_path)
	check(app != null, "The explorer loads the made-up roads")
	if app == null:
		SeedMaps.remove(xml_path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay_path))
		return
	var road: Dictionary = await walk_road(app, ["41", "42", "43", "44", "45", "46", "47", "48"])
	var trail: Dictionary = await walk_road(app, ["70", "71", "72", "73", "74"])
	for walked: Array in [["An earth road", road], ["A footpath", trail]]:
		var measure: Dictionary = walked[1]
		check(float(measure["stands"]) <= STANDS_OFF and float(measure["depth"]) < 0.01,
			"%s: after each step the body stands on the road's line, %.1f in from the middle: %.3f off it, %.3f off the depth" % [
				walked[0], Walker.PLAYER_INSET, measure["stands"], measure["depth"]])
		check(float(measure["straight"]) <= WALK_OFF and float(measure["corner"]) <= WALK_OFF,
			"%s: and walks there on the road's line, through its corners too: at most %.3f off it on straight stretches, %.3f in the corners" % [
				walked[0], measure["straight"], measure["corner"]])
		check(float(measure["crowd"]) >= CROWD_CLEAR and (measure["behind"] as Array).is_empty(),
			"%s: the crowd stands ahead of the body, %.1f clear of it at least: %.2f, behind it %s" % [walked[0], CROWD_CLEAR,
				measure["crowd"], measure["behind"]])
	check(maxf(float(road["aside"]), float(trail["aside"])) > 0.5,
		"The roads' crossings off the middle put the spots off the room's axis, as far as %.2f" % maxf(float(road["aside"]), float(trail["aside"])))
	var fields: Array[String] = []
	for pair: Array in [["42", "60"], ["60", "61"]]:
		app.navigator.request_room(str(pair[0]), true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		app.navigator.request_room(str(pair[1]))
		var expected: Vector3 = app.window.in_room(str(pair[1]), Vector3(0.0, 0.0, Walker.PLAYER_INSET))
		var spot: Vector3 = app.walker.player_spot(str(pair[1]), "south")
		if not spot.is_equal_approx(expected) or app.actor.target_position.distance_to(expected) > 0.001:
			fields.append("%s: %s, not %s" % [pair[1], spot, expected])
	check(fields.is_empty(), "A step into a field with no road stands where it always did: %s" % [fields])
	var arranged: Array[String] = []
	var would: float = 0.0
	app.navigator.request_room("80", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for id: String in ["81", "82"]:
		app.navigator.request_room(id)
		var record: Dictionary = (app.window.views[id] as MapRoomView).ground_facts.road_lines
		if not record.is_empty():
			would = maxf(would, absf(RoadLines.road_bend((record["offsets"] as Vector4)[WEST], (record["reach"] as Vector2).x,
				(record["widths"] as Vector4)[WEST], Walker.PLAYER_INSET)))
		var expected: Vector3 = app.window.in_room(id, Vector3(-Walker.PLAYER_INSET, 0.0, 0.0))
		if not app.walker.player_spot(id, "west").is_equal_approx(expected) or app.actor.target_position.distance_to(expected) > 0.001:
			arranged.append("%s: %s, not %s" % [id, app.walker.player_spot(id, "west"), expected])
		for frame: int in range(600):
			if not app.actor.moving():
				break
			await process_frame
	check(arranged.is_empty() and would > 0.5,
		"Where a hand placed the crowd's spot or a keeper's the body keeps to the room's axis, where the road would have moved it %.2f: %s" % [
			would, arranged])
	print("Roads smoke: arriving on a road the body stands %.3f off its line (a footpath %.3f), as far as %.2f off the room's axis; walking %.3f off it at most on straight stretches, %.3f in the corners (a footpath %.3f, %.3f); the crowd %.2f clear; on the axis where a hand arranged the room, which the road would have moved %.2f" % [
		road["stands"], trail["stands"], maxf(float(road["aside"]), float(trail["aside"])), road["straight"], road["corner"],
		trail["straight"], trail["corner"], minf(float(road["crowd"]), float(trail["crowd"])), would])
	app.queue_free()
	await process_frame
	SeedMaps.remove(xml_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay_path))

func real_walks(map_path: String) -> void:
	var app: Node = await explorer(map_path, MapSource.OVERLAY)
	check(app != null, "The explorer loads the real map")
	if app == null:
		return
	var walks: Array = [["the Old East Road's bend", ["5166", "5167", "5168", "5169", "5170", "5171", "5172", "5173"]],
		["the Hedge-trail", ["5054", "5052", "5030", "5036", "5029", "5028", "5002"]],
		["the Crossing of the Paths", ["3446", "3447", "3448", "4953", "3448", "4997"]]]
	for walk: Array in walks:
		var ids: Array = walk[1]
		var missing: bool = false
		for id: Variant in ids:
			missing = missing or not app.catalogue.room_table.has(str(id))
		if missing:
			check(false, "The map has %s: %s" % [walk[0], ids])
			continue
		var measure: Dictionary = await walk_road(app, ids)
		check(float(measure["stands"]) <= STANDS_OFF and float(measure["depth"]) < 0.01,
			"Along %s the body stands on the road's line after each step: %.3f off it, %.3f off the depth" % [walk[0],
				measure["stands"], measure["depth"]])
		check(float(measure["straight"]) <= REAL_STRAIGHT and float(measure["corner"]) <= REAL_CORNER,
			"and walks within %.2f of it on straight stretches and %.2f through corners: %.3f, %.3f" % [REAL_STRAIGHT, REAL_CORNER,
				measure["straight"], measure["corner"]])
		check(float(measure["crowd"]) >= CROWD_CLEAR and (measure["behind"] as Array).is_empty(),
			"with the crowd ahead of it, %.1f clear: %.2f, behind it %s" % [CROWD_CLEAR, measure["crowd"], measure["behind"]])
		print("Roads smoke: along %s (%d steps) the body stands %.3f off the road's line, as far as %.2f off the room's axis; walks %.3f off it at most on straight stretches, %.3f in corners; the crowd %.2f clear" % [
			walk[0], measure["steps"], measure["stands"], measure["aside"], measure["straight"], measure["corner"], measure["crowd"]])
	app.queue_free()
	await process_frame

func real_map(map_path: String) -> void:
	var layers: Array[String] = MapSource.overlays(OS.get_cmdline_user_args(), [MapSource.OVERLAY])
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack(layers))
	check(not loaded.has("error"), "The real map loads: %s" % loaded.get("error", ""))
	if loaded.has("error"):
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var checked: int = 0
	var one_sided: int = 0
	var apart: int = 0
	var failures: Array[String] = []
	var shifted: int = 0
	var widest: float = 0.0
	var gates: int = 0
	var gate_failures: Array[String] = []
	var open_country: int = 0
	var seen: Dictionary[String, bool] = {}
	var roads: Dictionary = {}
	var both_sided: int = 0
	var styles_differ: int = 0
	var style_kinds: Dictionary = {}
	var style_switches: Array[String] = []
	var style_pairs: Array[Array] = []
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		if not catalogue.drawn(id):
			continue
		for side: int in range(4):
			for target: String in catalogue.known_outgoing(id, Grid.SIDES[side]):
				if not catalogue.room_table.has(target) or not catalogue.drawn(target) or target == id:
					continue
				var key: String = "%s|%s|%d" % [id, target, side] if id < target else "%s|%s|%d" % [target, id, (side + 2) % 4]
				if seen.has(key):
					continue
				seen[key] = true
				var a: String = id if id < target else target
				var b: String = target if id < target else id
				var a_side: int = side if id < target else (side + 2) % 4
				for room: String in [a, b]:
					if not roads.has(room):
						roads[room] = MapPresentation.roads(catalogue, overlay, room)
				var a_road: bool = (roads[a] as Dictionary).has(Grid.SIDES[a_side])
				var b_road: bool = (roads[b] as Dictionary).has(Grid.SIDES[(a_side + 2) % 4])
				if not a_road and not b_road:
					continue
				if RectIndex.side_toward(layout, a, b) != a_side:
					apart += 1
					continue
				checked += 1
				var crossing: Vector2 = RectIndex.way_crossing(layout, a, b)
				var shared: Vector2 = RectIndex.overlap(layout, a, b, a_side)
				var shift: float = absf((crossing.y if a_side % 2 == 0 else crossing.x) - (shared.x + shared.y) * 0.5) * Grid.SIZE
				widest = maxf(widest, shift)
				shifted += 1 if shift > SHIFT_TOLERANCE else 0
				var gated: bool = false
				for pair: Array in [[a, a_side], [b, (a_side + 2) % 4]]:
					var entry: Dictionary = catalogue.room_table.exit_of(str(pair[0]), Grid.SIDES[int(pair[1])])
					gated = gated or "DOOR" in (entry.get("flags", []) as Array)
				if gated:
					gates += 1
					if shift > SHIFT_TOLERANCE:
						gate_failures.append("%s-%s by %.2f" % [a, b, shift])
				if MapLayout.unit_room(layout, a) and MapLayout.unit_room(layout, b) and not layout.built_or_dug(a) \
						and not layout.built_or_dug(b) and not gated:
					open_country += 1
				var ends: Array[Vector2] = []
				for pair: Array in [[a, a_side, a_road], [b, (a_side + 2) % 4, b_road]]:
					if not bool(pair[2]):
						continue
					var leaves: Dictionary = RoadLines.road_leaves(catalogue, str(pair[0]), int(pair[1]), KnownWays.side_facts(catalogue, str(pair[0]), DiscoveryPolicy.of(catalogue))[int(pair[1])])
					ends.append(RoadLines.road_end(layout, str(pair[0]), int(pair[1]), float(leaves["offset"])))
				if ends.size() == 1:
					one_sided += 1
				if a_road and b_road:
					both_sided += 1
					var a_end: Dictionary = (roads[a] as Dictionary)[Grid.SIDES[a_side]]
					var b_end: Dictionary = (roads[b] as Dictionary)[Grid.SIDES[(a_side + 2) % 4]]
					if str(a_end["style"]) != str(b_end["style"]):
						styles_differ += 1
						var kinds: Array = [str(a_end["style"]), str(b_end["style"])]
						kinds.sort()
						style_kinds["/".join(kinds)] = int(style_kinds.get("/".join(kinds), 0)) + 1
						if style_pairs.size() < 6 and not layout.ground.land_holds(a) and not layout.ground.land_holds(b):
							style_pairs.append([a, b, a_side])
						if str(a_end.get("partner_style", a_end["style"])) != str(b_end["style"]) \
								or str(b_end.get("partner_style", b_end["style"])) != str(a_end["style"]):
							style_switches.append("%s-%s (%s, %s)" % [a, b, a_end["style"], b_end["style"]])
				var bad: bool = false
				for end: Vector2 in ends:
					bad = bad or end.distance_to(crossing) > MEET
				if bad:
					failures.append("%s-%s side %d: crossing %s, ends %s" % [a, b, a_side, crossing, ends])
	check(failures.is_empty(), "Roads smoke: %d pairs whose road ends do not meet: %s" % [failures.size(), "; ".join(failures.slice(0, 20))])
	print("Roads smoke: %s: %d pairs joined by a way with a road checked (%d with the road on one side only), %d not beside each other (left to the exit lines), %d not meeting" % [
		", ".join(MapSource.stack(layers)), checked, one_sided, apart, failures.size()])
	check(style_switches.is_empty(), "Roads smoke: %d pairs whose road changes its style on the side between them: %s" % [
		style_switches.size(), "; ".join(style_switches.slice(0, 20))])
	print("Roads smoke: %d pairs with a road drawn on both sides, %d of them of two styles %s, %d switching style at the side" % [
		both_sided, styles_differ, str(style_kinds), style_switches.size()])
	var handed: int = 0
	for pair: Array in style_pairs:
		var views: Dictionary = build(catalogue, overlay, [pair[0], pair[1]])
		var first: Dictionary = (views[pair[0]] as MapRoomView).floor_inputs
		var second: Dictionary = (views[pair[1]] as MapRoomView).floor_inputs
		var side: int = int(pair[2])
		var back: int = (side + 2) % 4
		if first.has("road_partner_styles") and second.has("road_partner_styles"):
			var first_own: float = (first["road_styles"] as Vector4)[side]
			var second_own: float = (second["road_styles"] as Vector4)[back]
			if first_own != second_own and (first["road_partner_styles"] as Vector4)[side] == second_own \
					and (second["road_partner_styles"] as Vector4)[back] == first_own:
				handed += 1
		free_all(views)
	check(not style_pairs.is_empty() and handed == style_pairs.size(), "The floors of %d of %d pairs of two styles are handed each other's style for the side between them: %s" % [
		handed, style_pairs.size(), str(style_pairs)])
	check(widest <= MapLayout.CROSSING_SHIFT + 0.0001 and shifted * 2 >= open_country and gate_failures.is_empty(),
		"The roads' crossings shift off their sides' middles in open country, by at most %.1f units, and none at a gate: %d shifted of %d in open country, the widest %.2f; %d gates, shifted %s" % [
			MapLayout.CROSSING_SHIFT, shifted, open_country, widest, gates, gate_failures.slice(0, 10)])
	print("Roads smoke: %d crossings shifted off their sides' middles (%d pairs of rooms of one cell in open country), the widest by %.2f units; %d through a gate, none shifted" % [
		shifted, open_country, widest, gates])
	planted_clear(catalogue, overlay, roads.keys().filter(func(id: Variant) -> bool: return not (roads[id] as Dictionary).is_empty()))

func planted_clear(catalogue: MapCatalogue, overlay: MapOverlay, with_roads: Array) -> void:
	var ids: Array = with_roads.filter(func(id: Variant) -> bool: return catalogue.layout.frame_of(str(id)) == MapLayout.WORLD \
		and str(catalogue.field(str(id), "terrain", "")) in ["ROAD", "FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS"])
	ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var rooms: int = 0
	var placed: int = 0
	var on_road: Array[String] = []
	for n: int in range(mini(240, ids.size())):
		var id: String = str(ids[rng.randi_range(0, ids.size() - 1)])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var record: Dictionary = view.ground_facts.road_lines
		if not record.is_empty():
			rooms += 1
			for child: Node in view.get_children():
				if not child is MultiMeshInstance3D or not str(child.name).begins_with("Terrain_") or str(child.name).begins_with("Terrain_skirt_"):
					continue
				var kind: String = str(child.name).trim_prefix("Terrain_")
				if kind in TerrainPlacing.GROUND_PIECES or child.has_meta("overhead"):
					continue
				for pose: Variant in BatchPoses.of(child):
					placed += 1
					var at: Vector3 = (pose as Transform3D).origin
					if not RoadLines.clear_of_roads(record, at, 0.0, kind.begins_with("tree") or NatureKit.is_kit_tree(kind)):
						on_road.append("%s %s at (%.1f, %.1f)" % [id, child.name, at.x, at.z])
		view.free()
	check(on_road.is_empty(), "Nothing the terrain plants stands on a road: %d of %d in %d rooms do: %s" % [on_road.size(), placed,
		rooms, on_road.slice(0, 12)])
	roads_handed(catalogue, overlay, ids)
	print("Roads smoke: %d things planted in %d rooms with roads, none on a road" % [placed, rooms] if on_road.is_empty() else
		"Roads smoke: %d of %d things planted in %d rooms with roads stand on a road" % [on_road.size(), placed, rooms])

func roads_handed(catalogue: MapCatalogue, overlay: MapOverlay, ids: Array) -> void:
	for id: Variant in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, str(id))
		var record: Dictionary = view.ground_facts.road_lines
		view.free()
		if record.is_empty():
			continue
		for x: int in range(-70, 71, 2):
			for z: int in range(-70, 71, 2):
				var point := Vector3(x / 10.0, 0.0, z / 10.0)
				if TerrainPlacing.fits(RoomArea.plain(), point, 0.3) and not RoadLines.clear_of_roads(record, point, 0.3):
					check(not TerrainPlacing.fits(RoomArea.plain(), point, 0.3, -1.0, record) and TerrainPlacing.fits(RoomArea.plain(), point, 0.3, -1.0, TerrainPlacing.NO_ROADS),
						"fits() keeps off the roads handed to it and no others, in room %s at %s" % [id, point])
					return
	check(false, "a room with a road off its active area, to try fits() with roads on")

const MAX_TURN: float = 3.0
func bends(view: MapRoomView, side: int, label: String) -> void:
	var offsets: Vector4 = view.floor_inputs.get("road_offsets", Vector4.ZERO)
	var offset: float = offsets[side]
	check(absf(offset) > 0.01, "%s: the road leaves off its side's middle: %.2f" % [label, offset])
	if absf(offset) <= 0.01:
		return
	var scale: Vector2 = view.floor_inputs["room_scale"]
	var reach: float = 8.0 * (scale.x if side % 2 == 0 else scale.y)
	var width: float = (view.floor_inputs["road_widths"] as Vector4)[side]
	var step: float = 0.05
	var worst: float = 0.0
	var last: float = NAN
	var along: float = 0.0
	while along < reach - step * 0.5:
		var heading: float = rad_to_deg(atan2(RoadLines.road_bend(offset, reach, width, along + step) - RoadLines.road_bend(offset, reach, width, along), step))
		if not is_nan(last):
			worst = maxf(worst, absf(heading - last))
		last = heading
		along += step
	check(worst <= MAX_TURN, "%s: the road's line turns by at most %.1f degrees a step, not %.1f" % [label, MAX_TURN, worst])
	check(is_zero_approx(RoadLines.road_bend(offset, reach, width, 0.0)) and is_equal_approx(RoadLines.road_bend(offset, reach, width, reach), offset)
		and absf(last) < 0.01, "%s: it runs from the middle line to the crossing and leaves the side square to it (%.3f degrees)" % [label, last])
	print("Roads smoke: %s: the road bends %.2f units over %.1f with at most %.2f degrees a step of %.2f" % [label, offset, reach, worst, step])
