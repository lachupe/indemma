# tier: map
extends "res://tests/test_support.gd"


const SpaceFixture = preload("res://tests/space_fixture.gd")
const MapSource = preload("res://tests/map_source.gd")
const MapElevationScript = preload("res://tools/found_gd/ground/map_elevation.gd")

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

static func ends(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> Array[Vector3]:
	var layout: MapLayout = catalogue.layout
	var way: String = SpaceSchema.front_stair(record)
	var back: String = "down" if way == "up" else "up"
	var anchor: String = SpaceSchema.front_room(record)
	var entrance: String = SpaceSchema.front_into(record)
	var active: StringName = layout.frame_of(anchor)
	var asked: Array[String] = [way]
	var returning: Array[String] = [back]
	var here: Dictionary = RoomLayout.resolve(catalogue, overlay, anchor, asked)["exit:" + way]
	var there: Dictionary = RoomLayout.resolve(catalogue, overlay, entrance, returning)["exit:" + back]
	return [RectIndex.room_transform(layout, anchor, active) * WayShape.point(here), RectIndex.room_transform(layout, entrance, active) * WayShape.point(there)]

static func apart(points: Array[Vector3]) -> float:
	return Vector2(points[0].x - points[1].x, points[0].z - points[1].z).length()

func climb_catalogue() -> MapCatalogue:
	var rooms: Dictionary = {}
	var rows: Dictionary = {}
	var cases: Array = [["1", BakedRooms.OPEN, "climb", {}], ["3", BakedRooms.ROOFED, "climb", {}], ["5", BakedRooms.OPEN, "climb", {"aloft": true}],
		["7", BakedRooms.OPEN, "hole", {}]]
	for at: int in range(cases.size()):
		var near: String = cases[at][0]
		var far: String = str(int(near) + 1)
		rooms[near] = {"cell": Vector3i(at * 3, 0, 0), "exits": {"up": far}}
		rooms[far] = {"cell": Vector3i(at * 3, 0, 1), "exits": {"down": near}}
		rows[near] = {"look_sky": cases[at][1], "exits": {"up": {"far_end": far, "derived_kind": cases[at][2]}}}
		var far_row: Dictionary = (cases[at][3] as Dictionary).duplicate()
		far_row["look_sky"] = BakedRooms.OPEN
		rows[far] = far_row
	var map: MapCatalogue = made_up_catalogue(rooms)
	BakedFixture.room_rows(map, rows)
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	map.set_meta(&"way_records", WayRecords.new())
	return map

func climb_door(catalogue: MapCatalogue, id: String, sky: String, is_aloft: bool, way: Dictionary) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.sky = sky
	view.aloft = is_aloft
	view.trim = view.make_material(Color.BROWN)
	view.room_build = RoomBuild.new(catalogue, null)
	view.vertical_exits = ["up"]
	view.anchors["exit:up"] = {"at": [0.0, 0.0, 0.0], "way": "ladder", "ground_way": way}
	root.add_child(view)
	RoomExits.build_vertical_door(view, catalogue, {"flags": ["EXIT", "DOOR"]}, "up")
	return view

func leaf_box(view: MapRoomView) -> AABB:
	var leaf := view.find_child("DoorLeaf", true, false) as MeshInstance3D
	return leaf.global_transform * leaf.mesh.get_aabb() if leaf != null and leaf.mesh != null else AABB()

func climb_head_checks() -> void:
	var catalogue: MapCatalogue = climb_catalogue()
	var world := PackedVector3Array()
	for step: int in range(12):
		world.append(Vector3(step * 0.5, 0.0 if step < 4 else (step - 3) * 1.0 if step < 8 else 4.0, 0.0))
	var cases: Array = [["open climb", "1", BakedRooms.OPEN, false, true], ["roofed climb", "3", BakedRooms.ROOFED, false, false],
		["aloft climb", "5", BakedRooms.OPEN, true, false], ["hole", "7", BakedRooms.OPEN, false, false]]
	for given: Array in cases:
		var id: String = given[1]
		var way: Dictionary = {"profile": world, "faces": [[4, 8]], "lo": id, "hi": str(int(id) + 1), "piece": "ladder"}
		var view: MapRoomView = climb_door(catalogue, id, given[2], given[3], way)
		var local: PackedVector3Array = WayShape.local_profile(catalogue.layout, id, way)
		var box: AABB = leaf_box(view)
		check(box.size != Vector3.ZERO, "%s: the door draws a leaf" % given[0])
		if bool(given[4]):
			check(box.size.y > 0.8, "%s: the leaf stands upright in the face: %s" % [given[0], box.size])
			check(box.position.y > local[8].y - 0.2, "%s: the leaf's sill is on the head, not down in the rock: sill %s, face top %s" % [given[0], box.position.y, local[8].y])
			check(box.position.y < local[8].y + 0.4, "%s: and no higher than the head: sill %s, face top %s" % [given[0], box.position.y, local[8].y])
			check(box.get_center().x > local[8].x, "%s: and it stands on the head, set back from the lip away from the climber: %s" % [given[0], box.get_center()])
		else:
			check(box.size.y < 0.4, "%s: the leaf lies flat: %s" % [given[0], box.size])
			check(box.size.x > 0.8 and box.size.z > 0.8, "%s: a flat lid still covers its opening: %s" % [given[0], box.size])
		view.free()

func synthetic_checks() -> void:
	climb_head_checks()
	var catalogue := MapCatalogue.new()
	BakedFixture.bake_input(catalogue)
	var overlay := RoomLook.adopt(MapOverlay.new())
	catalogue.index_room(room("1", "INDOORS", "Hall", "A bare hall.", [0, 0, 0], {"up": "10"}))
	catalogue.index_room(room("10", "INDOORS", "Tower Room", "A round room.", [30, 0, 1], {"down": "1", "east": "11"}))
	catalogue.index_room(room("11", "INDOORS", "Tower Store", "Sacks.", [31, 0, 1], {"west": "10", "east": "12"}))
	catalogue.index_room(room("12", "INDOORS", "Closet", "Brooms.", [32, 0, 1], {"west": "11"}))
	catalogue.index_room(room("2", "INDOORS", "Kitchen", "A trapdoor in the floor leads down.", [6, 0, 0], {"down": "20"}))
	catalogue.index_room(room("20", "INDOORS", "Cellar", "A cold cellar.", [40, 4, -1], {"up": "2"}))
	catalogue.index_room(room("3", "FIELD", "Yard", "A yard.", [12, 0, 0], {"east": "30", "up": "40"}))
	catalogue.index_room(room("30", "INDOORS", "Shed", "A shed.", [50, 0, 0], {"west": "3"}))
	catalogue.index_room(room("40", "INDOORS", "Loft", "A loft.", [60, 0, 1], {"down": "3"}))
	var layout: MapLayout = catalogue.layout
	LayoutSpaces.apply_spaces(layout, SpaceFixture.section({
		"tower": {"rooms": ["10", "11", "12"], "front": "1 up", "origin": "hand"},
		"closet": {"rooms": ["12"], "front": "11 east", "origin": "hand"},
		"cellar": {"rooms": ["20"], "front": "2 down", "origin": "hand"},
		"shed": {"rooms": ["30"], "front": "3 east", "origin": "hand"},
		"loft": {"rooms": ["40"], "front": "3 up", "origin": "hand", "portals": {"3 up": {"at": [11.875, -0.1875]}}}}))
	check(layout.warnings.is_empty(), "The made-up spaces apply without warnings: %s" % [layout.warnings])
	var tower: Dictionary = layout.space(&"tower")
	var cellar: Dictionary = layout.space(&"cellar")
	check(SpaceSchema.front_stair(tower) == "up" and SpaceSchema.front_stair(cellar) == "down" and layout.space(&"closet").get("parent", "") == &"tower",
		"The storey is entered up, the cellar down, and the closet from the storey: %s %s %s" % [SpaceSchema.front_stair(tower), SpaceSchema.front_stair(cellar),
			layout.space(&"closet").get("parent")])
	for record: Dictionary in [tower, cellar]:
		var spot: Array = WayShape.exit_place(SpaceSchema.front_stair(record))["at"]
		var middle: Vector3 = RectIndex.room_transform(layout, SpaceSchema.front_into(record), MapLayout.WORLD).origin
		var centre: Vector3 = record["footprint_centre"]
		check(not bool(record["seated"]) and (LayoutPlacement.fit_in_units(record)["at"] as Vector2).is_equal_approx(Vector2(float(spot[0]), float(spot[1])))
			and Vector2(middle.x, middle.z).is_equal_approx(Vector2(centre.x, centre.z)),
			"Laid out, %s stands with its entrance's middle over the default spot of the way %s: %s under %s" % [record["id"],
				SpaceSchema.front_stair(record), middle, centre])
	var before: Dictionary = {"tower": apart(ends(catalogue, overlay, tower)), "cellar": apart(ends(catalogue, overlay, cellar))}
	var shed_before: Transform3D = layout.frame_transform(&"shed")
	var closet_before: Transform3D = layout.frame_transform(&"closet")
	var version: int = layout.version

	var met: int = LayoutSeat.seat_vertical(layout, catalogue, overlay)
	check(met == 2 and layout.version > version, "Seated, the storey's and the cellar's ways meet, and the layout is newer: %d, version %d to %d" % [
		met, version, layout.version])
	for record: Dictionary in [tower, cellar]:
		var anchor: String = SpaceSchema.front_room(record)
		var way: String = SpaceSchema.front_stair(record)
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
		var middle: Vector3 = RectIndex.room_transform(layout, SpaceSchema.front_into(record), MapLayout.WORLD).origin
		var cell: Vector3i = RectIndex.cell_at(Vector2(middle.x / Grid.SIZE, -middle.z / Grid.SIZE),
			layout.cell_of(anchor).z + (1 if way == "up" else -1))
		check(record["display"] == "miniature" and (layout.claimed.vertical.get(MapLayout.WORLD, {}) as Dictionary).get(cell, &"") == record["id"],
			"and the cells it covers there are its own: %s at %s" % [record["display"], cell])
	print("Made-up map: the storey's two ways %.2f apart laid out, %.3f seated; the cellar's %.2f, %.3f" % [before["tower"],
		apart(ends(catalogue, overlay, tower)), before["cellar"], apart(ends(catalogue, overlay, cellar))])
	check(layout.frame_transform(&"closet").is_equal_approx(closet_before)
		and layout.chain_of(&"closet").is_equal_approx(layout.chain_of(&"tower") * layout.frame_transform(&"closet")),
		"The closet off the storey stands where it did in the storey, and the storey carries it: %s" % [layout.chain_of(&"closet").origin])
	check(layout.frame_transform(&"shed").is_equal_approx(shed_before), "The shed across the yard's side stands where it did")
	var loft: Dictionary = layout.space(&"loft")
	check(not bool(loft["seated"]) and (LayoutPlacement.fit_in_units(loft)["at"] as Vector2).is_equal_approx(Vector2(-2.0, -3.0)),
		"A footprint a hand stood stays where the hand put it: %s" % [LayoutPlacement.fit_in_units(loft)["at"]])
	var placed: Transform3D = layout.frame_transform(&"tower")
	check(LayoutSeat.seat_vertical(layout, catalogue, overlay) == 2 and layout.frame_transform(&"tower").is_equal_approx(placed),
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
	check_storeys_build_the_town(layout, catalogue, overlay)
	var ids: Array[StringName] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if SpaceSchema.front_stair(record) in MapLayout.VERTICAL and catalogue.room_table.has(SpaceSchema.front_room(record)) \
				and SpaceSchema.front_into(record) in catalogue.room_table.leads(SpaceSchema.front_room(record), SpaceSchema.front_stair(record)) \
				and SpaceSchema.front_room(record) in catalogue.room_table.leads(SpaceSchema.front_into(record), "down" if SpaceSchema.front_stair(record) == "up" else "up"):
			ids.append(id)
	var unseated: Array[StringName] = []
	for id: StringName in ids:
		var record: Dictionary = layout.space(id)
		var own: Dictionary = SpaceSchema.said_fit(record["entry"])
		if not bool(record.get("seated", false)) and not (own.has("cell_at") or own.has("at")):
			unseated.append(id)
	check(unseated.is_empty(), "The baked layout seats every such space: unseated %s" % [unseated.slice(0, 8)])
	layout.set_decks(LayoutLand.find_decks(layout, catalogue, overlay))
	LayoutSpaces.apply_spaces(layout, overlay.spaces(), SpaceRulesLoad.derive(catalogue, overlay), OverlayPositions.room_positions(overlay))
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
	var met: int = LayoutSeat.seat_vertical(layout, catalogue, overlay)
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
			if bool(record["seated"]) and not (record["reach"] as Vector2).is_zero_approx():
				apart_met.append("%s unmet but shifted" % id)
		var centre: Vector3 = RectIndex.frame_in(layout, record["parent"], layout.frame_of(SpaceSchema.front_room(record))) * (record["footprint_centre"] as Vector3)
		if bool(record["seated"]) and Vector2(centre.x - points[0].x, centre.z - points[0].z).length() > 0.01:
			off_way.append("%s %s / %s" % [id, centre, points[0]])
		var now: String = "%s %.2f" % [record["display"], float(record["scale"])]
		if now != str(shown[id]):
			changed.append("%s (anchor %s) %s -> %s" % [id, SpaceSchema.front_room(record), shown[id], now])
	left.sort_custom(func(a: StringName, b: StringName) -> bool: return float(after[a]) > float(after[b]))
	var worst: Array[String] = []
	for id: StringName in left.slice(0, 8):
		var record: Dictionary = layout.space(id)
		worst.append("%s (%s %s from %s) %.2f, %s %.2f" % [id, SpaceSchema.front_into(record), SpaceSchema.front_stair(record), SpaceSchema.front_room(record), after[id],
			record["display"], float(record["scale"])])
	var count: int = maxi(ids.size(), 1)
	print("Spaces entered by a way up or down with a way back: %d; plan distance between the two ends, mean %.2f before, %.3f after; %d meet; seated again in %.0f ms" % [
		ids.size(), total / count, total_after / count, met, seat_ms])
	print("Left apart (they fit only with the entrance's middle over the way): %s" % [worst])
	print("Display or scale changed by seating (%d): %s" % [changed.size(), changed])
	check(not ids.is_empty(), "The map has spaces entered by a way up or down: %d" % ids.size())
	check(apart_met.is_empty(), "Every space whose ways meet has them at one point, and no other is shifted: %s" % [apart_met.slice(0, 8)])
	check(met * 100 >= ids.size() * 95, "Nearly every such space has its two ways meet: %d of %d" % [met, ids.size()])
	check(off_way.is_empty(), "Every seated space's footprint stands at its anchor's way: %s" % [off_way.slice(0, 8)])
	app.queue_free()
	await process_frame

func check_storeys_build_the_town(layout: MapLayout, map: MapCatalogue, visuals: MapOverlay) -> void:
	var cut_off: Array[String] = []
	var checked: int = 0
	var sky := SkyRule.on(map, visuals, layout)
	for frame: StringName in SpaceRead.space_ids(layout):
		if layout.miniature_space(frame):
			continue
		var seen := {}
		var index: Dictionary = layout.index_of(frame)
		for cell: Vector3i in index:
			if seen.has(cell.z):
				continue
			for room: String in index[cell]:
				if layout.realised(room) or layout.deathtrap(room) or sky.sky(room) == SkyRule.UNDERGROUND:
					continue
				var streets := Storeys.town_under(map, visuals, layout, room)
				if streets.is_empty():
					continue
				seen[cell.z] = true
				checked += 1
				var base := StoreyRead.town_base(layout, frame, cell.z)
				if base > layout.storey_of(streets[0]):
					cut_off.append("%s storey %d room %s excludes street %s below (base %d)" % [frame, cell.z, room, streets[0], base])
				break
	check(checked > 0, "Storeys above open streets found to check: %d" % checked)
	check(cut_off.is_empty(), "Each storey over an open street includes the street below: %s" % [cut_off])
