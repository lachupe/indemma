# tier: map
extends "res://tests/test_support.gd"


const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var catalogue: MapCatalogue
var layout: MapLayout

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack([MapSource.OVERLAY]))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		end_test(1)
		return
	catalogue = loaded["catalogue"]
	layout = catalogue.layout
	for warning: String in layout.warnings:
		check(false, "the layout warns: %s" % warning)
	one_frame_each()
	fornost()
	old_castle()
	grey_havens()
	weathertop()
	moria()
	emyn_nu_fuin()
	rivendell()
	caves()
	print("Big places smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func room(key: String) -> String:
	return MapLayout.resolve_key(layout, key) if key.begins_with("mume:") else catalogue.room_of_key(key)

func all_in(space: StringName, keys: Array) -> Array:
	var outside: Array = []
	for key: Variant in keys:
		var id: String = room(str(key))
		if id.is_empty() or layout.space_of(id) != space or layout.frame_of(id) != space:
			outside.append(key)
	return outside

func in_world(keys: Array) -> Array:
	var outside: Array = []
	for key: Variant in keys:
		var id: String = room(str(key))
		if id.is_empty() or layout.space_of(id) != MapLayout.WORLD or layout.frame_of(id) != MapLayout.WORLD:
			outside.append(key)
	return outside

func one_frame_each() -> void:
	var holder: Dictionary[String, StringName] = {}
	var twice: Array = []
	for id: StringName in SpaceRead.space_ids(layout):
		for member: String in SpaceRead.members_of(layout, id):
			if holder.has(member):
				twice.append([member, holder[member], id])
			holder[member] = id
			if layout.space_of(member) != id:
				twice.append([member, id, layout.space_of(member)])
	check(twice.is_empty(), "No room is in two frames: %s" % [twice.slice(0, 5)])

func fornost() -> void:
	var id := space_holding(layout, "mume:2205711")
	var record: Dictionary = layout.space(id)
	check(record.get("display", "") == "portal", "Fornost is an instance: %s" % record.get("display"))
	var in_place: Array = ["3926", "102616", "3906", "103261", "3898", "3932", "102589", "102590", "17888", "17889",
		"102587", "102588", "3917", "3916", "95679", "17890", "17891"]
	var astray: Array = in_place.filter(func(m: String) -> bool: return layout.space_of(m) != id or layout.frame_of(m) != id)
	check(astray.is_empty(), "FIX.134/135's inn, houses and nooks are rooms of Fornost's own frame: %s" % [astray])
	var rooms: Array = ["mume:2205711"]
	check(all_in(id, rooms).is_empty(), "their rooms are rooms of the instance's frame: %s" % [all_in(id, rooms)])
	var brethil := space_holding(layout, "mume:8299340")
	check(layout.space(brethil).get("parent", &"none") == id and all_in(brethil, ["mume:184276", "mume:14427940"]).is_empty(),
		"Minas Brethil and its gate are an instance inside Fornost: %s" % [all_in(brethil, ["mume:184276", "mume:14427940"])])
	var ruins_rooms: Array = ["mume:5956233", "mume:10982257", "mume:20085", "mume:4608368", "mume:13322210",
		"mume:12728835", "mume:9807304", "mume:13144447", "mume:7993250"]
	var ruins := space_holding(layout, "mume:5705338")
	var astray_ruins: Array = all_in(ruins, ruins_rooms)
	check(layout.space(ruins).get("display", "") == "portal" and layout.parent_of(ruins) == MapLayout.WORLD
		and ruins != id and astray_ruins.is_empty(),
		"MAPEDIT.1107: the ruins west of the palisade and their cellars are an instance of their own in the world, not Fornost's and not a miniature: %s, parent %s, %s" % [
			layout.space(ruins).get("display"), layout.parent_of(ruins), astray_ruins])

func old_castle() -> void:
	var id := space_holding(layout, "mume:12476201")
	var record: Dictionary = layout.space(id)
	check(record.get("display", "") == "portal" and layout.parent_of(id) == MapLayout.WORLD,
		"the Old Castle is an instance in the world: %s, parent %s" % [record.get("display"), layout.parent_of(id)])
	var rooms: Array = ["mume:14617128", "mume:16191827", "mume:11567056", "mume:4606366", "mume:12476201",
		"mume:11736986", "mume:16425849", "mume:15346018"]
	check(all_in(id, rooms).is_empty(), "the castle's rooms are rooms of its own frame: %s" % [all_in(id, rooms)])
	var quay: String = room("mume:16425849")
	var pool: String = room("mume:15346018")
	check(pool in layout.beside(quay, Grid.SIDES.find("east")), "In the Stinking Pool stands east of By the Stinking Pool")
	var hall: String = room("mume:14617128")
	var keep: String = room("mume:16191827")
	check(keep in layout.beside(hall, Grid.SIDES.find("north")), "the keep's Great Hall stands north of the Great Hall, in one frame")
	var foot: Rect2 = FootRead.footprint_rect(layout, id)
	check(foot.has_point(Vector2(217.0, -28.0)) and not SpaceNesting.holes(layout, MapLayout.WORLD).has(Vector3i(217, -28, 0)),
		"the Old Castle's footprint takes (217,-28), no vacated block there: %s" % [foot])

func grey_havens() -> void:
	var id := space_holding(layout, "mume:10673363")
	var record: Dictionary = layout.space(id)
	check(record.get("display", "") == "portal", "the Grey Havens are one instance: %s" % record.get("display"))
	check(all_in(id, ["mume:11130152", "mume:10673363"]).is_empty(), "Forlond's North Gate and Inside the Grey Havens are rooms of the one frame")
	check(in_world(["mume:10287257", "mume:5102453"]).size() <= 1 and in_world(["mume:10287257"]).is_empty(),
		"Before the North Gate of Forlond stays in the world, a second way in")
	var fishnet: Dictionary = layout.space(space_holding(layout, "mume:6921107"))
	check(fishnet.get("parent", &"none") == id, "Forlond's Fishnet Inn nests in the one instance: %s" % fishnet.get("parent"))

func weathertop() -> void:
	var id := space_holding(layout, "mume:4822682")
	var record: Dictionary = layout.space(id)
	check(record.get("display", "") == "portal", "Weathertop is one instance: %s" % record.get("display"))
	var rooms: Array = ["mume:12602967", "mume:4022350", "mume:5567152", "mume:16468046"]
	check(all_in(id, rooms).is_empty(), "the caves, the chute, the Cairn and Celepharn's hall are rooms of its frame: %s" % [all_in(id, rooms)])
	var vault: Dictionary = layout.space(space_holding(layout, "mume:6485291"))
	check(vault.get("display", "") == "hidden", "the vault with no way in stays hidden: %s" % vault.get("display"))
	check(not layout.space(space_holding(layout, "mume:12609965")).is_empty(), "the Fallen Inn's village stays a small instance of its own")

func moria() -> void:
	var id := space_holding(layout, "mume:14605767")
	var record: Dictionary = layout.space(id)
	var members: Array = record.get("members", [])
	check(record.get("display", "") == "portal" and record.get("icon", "") == "cave" and not members.is_empty(),
		"Moria is one instance (the Great Gates, 17903, stand in the world since MAPEDIT.13; Durin's Tower, the peak of Zirakzigil and its three falls since 2026-10-09), its gate a cave mouth: %s %s, %d rooms" % [record.get("display"), record.get("icon"), members.size()])
	var nested: Array = []
	for other: StringName in SpaceRead.space_ids(layout):
		if layout.parent_of(other) == id:
			nested.append(other)
	check(nested.is_empty(), "nothing is nested in it: one frame: %s" % [nested])
	var rooms: Array = ["mume:2254835", "mume:7771581", "mume:16419120", "mume:8424396", "mume:684344", "mume:6167114",
		"mume:3578932"]
	check(all_in(id, rooms).is_empty(), "the old pieces' rooms and the rooms that look out are rooms of its one frame: %s" % [all_in(id, rooms)])
	check(layout.frame_of(room("mume:1829749")) == MapLayout.WORLD and layout.cell_of(room("mume:1829749")) == Vector3i(377, -158, 0)
		and layout.frame_of(room("mume:9991446")) == space_holding(layout, "mume:9991446") and layout.frame_of(room("mume:12779453")) == id,
		"the peak of Zirakzigil stands in the world on the summit, Durin's Tower where its place holds it, Beneath the Tower in Moria: %s %s, '%s', '%s'" % [
			layout.frame_of(room("mume:1829749")), layout.cell_of(room("mume:1829749")), layout.frame_of(room("mume:9991446")), layout.frame_of(room("mume:12779453"))])
	var tower: String = room("mume:9991446")
	var beneath: String = room("mume:12779453")
	var way_down: Dictionary = layout.way_door(tower, "down")
	var way_up: Dictionary = layout.way_door(beneath, "up")
	var tower_frame: StringName = layout.frame_of(tower)
	var up_door: Dictionary = {} if tower_frame == MapLayout.WORLD else {"space": tower_frame, "member": tower}
	check(way_down.get("space", &"") == id and str(way_down.get("member", "")) == beneath
		and StringName(way_up.get("space", &"")) == StringName(up_door.get("space", &"")) and str(way_up.get("member", "")) == str(up_door.get("member", ""))
		and beneath in ExitRule.of_room(layout.rooms, tower, "down") and tower in ExitRule.of_room(layout.rooms, beneath, "up"),
		"the tower's way down is the way into Moria at Beneath the Tower and Moria's way up the way out to the tower, both ways (a way into the world is no place's door): %s, %s" % [way_down, way_up])
	var levels: Dictionary[int, int] = {}
	for member: Variant in members:
		var level: int = layout.cell_of(str(member)).z
		levels[level] = levels.get(level, 0) + 1
	var peak: String = room("mume:12779453")
	var top: int = layout.cell_of(peak).z
	for level: int in levels:
		top = maxi(top, level)
	check(levels.size() >= 3 and layout.cell_of(peak).z == top,
		"its storeys: %d levels, the Endless Stair up to Beneath the Tower on level %d, the top one" % [levels.size(), layout.cell_of(peak).z])
	check(levels.get(0, 0) * 5 < members.size() * 4, "its main level holds the gates' flat halls, %d of %d rooms, not the storeys off it" % [levels.get(0, 0), members.size()])
	var lore: String = room("mume:968610")
	var ramp: String = room("mume:9253225")
	check(layout.cell_of(ramp).z < layout.cell_of(lore).z,
		"the ramp down from Lore Stairs leads below it: %s under %s" % [layout.cell_of(ramp), layout.cell_of(lore)])
	var lined: Dictionary = rooms_with_lines(id)
	var astray: Array = []
	for fallback: Dictionary in record.get("fallbacks", []):
		var own: Dictionary = {}
		var by_line: bool = false
		for member: Variant in fallback["rooms"]:
			own[str(member)] = true
			by_line = by_line or lined.has(str(member))
		if by_line:
			continue
		var reached: bool = false
		var agreed: bool = false
		for member: String in own:
			for direction: String in ["up", "down"]:
				for target: String in ExitRule.of_room(layout.rooms, member, direction):
					if own.has(target) or layout.frame_of(target) != id:
						continue
					reached = true
					agreed = agreed or layout.cell_of(target).z - layout.cell_of(member).z == (1 if direction == "up" else -1)
		if reached and not agreed:
			astray.append(fallback["reason"])
	check(astray.is_empty(), "every storey it could not stack is on a level one of its ways gives it: %s" % [astray])
	var sides: Dictionary = {"mume:684344": "west", "mume:6167114": "east", "mume:3578932": "west", "mume:1829749": "north"}
	var blocked: Array = []
	for key: String in sides:
		var across: Array = layout.beside(room(key), Grid.SIDES.find(str(sides[key])))
		for other: Variant in across:
			if not layout.deathtrap(str(other)):
				blocked.append([key, other])
	check(blocked.is_empty(), "nothing stands across the side each room that looks out opens on: %s" % [blocked])

func rooms_with_lines(id: StringName) -> Dictionary:
	var said: Dictionary = {}
	for path: String in [MapOverlay.SPACES, OverlaySchema.PANDORA_SEED_LAYER]:
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not read is Dictionary:
			continue
		var rooms: Dictionary = (read as Dictionary).get("rooms", {})
		for key: String in rooms:
			var local: Dictionary = (rooms[key] as Dictionary).get("local", {})
			if str(local.get("space", "")) == str(id) and (local.get("at", []) as Array).size() == 3:
				said[MapLayout.resolve_key(layout, SpaceIds.bound_key(key, catalogue))] = true
	return said

func emyn_nu_fuin() -> void:
	var world: Array = ["mume:16246789", "mume:9624337", "mume:3651788"]
	check(in_world(world).is_empty(), "its rooms stand in the world: %s" % [in_world(world)])
	var city := space_holding(layout, "mume:4776386")
	var outpost: Dictionary = layout.space(city)
	var caves := space_holding(layout, "mume:16586302")
	check(outpost.get("display", "") == "portal" and outpost.get("display_by", "") == "hand" and all_in(city, ["mume:4776386"]).is_empty()
		and caves != city and layout.space(caves).get("parent", &"") == city and all_in(caves, ["mume:3221776"]).is_empty(),
		"the Blackened Outpost is the city, an instance, its caves an instance inside it: %s %s" % [outpost.get("display"), caves])
	var nether: Dictionary = layout.space(space_holding(layout, "mume:10280893"))
	check(layout.space_of(room("mume:10187696")) == space_holding(layout, "mume:10280893"),
		"the Den under the Hills is part of the Nether Route (S-18): the room of its own cave is a room of the route")
	for hideout: String in [str(space_holding(layout, "mume:10280893")), str(space_holding(layout, "mume:5678240")), str(space_holding(layout, "mume:6172139"))]:
		var record: Dictionary = layout.space(StringName(hideout))
		check(not record.is_empty() and record.get("parent", &"none") == MapLayout.WORLD,
			"%s (%s) stays a place of its own, entered from the world" % [record.get("name", hideout), hideout])

func rivendell() -> void:
	var id := space_holding(layout, "mume:15593793")
	var record: Dictionary = layout.space(id)
	check(record.get("display", "") == "portal", "Rivendell is an instance: %s" % record.get("display"))
	var core: Array = ["mume:12052673", "mume:8682859", "mume:11617171", "mume:6527585"]
	check(all_in(id, core).is_empty(), "the house's core is rooms of Rivendell's frame: %s" % [all_in(id, core)])
	var stair := space_holding(layout, "mume:8585124")
	check(layout.space(stair).get("parent", &"none") == id and layout.space_of(room("mume:8585124")) == stair,
		"Elrond's Suite is a storey of the Private Stair's stack in Rivendell: %s" % [layout.space(stair).get("members")])
	var squeezed: Array = ["mume:8682859", "mume:10934753", "mume:10534618"]
	var full: Array = []
	for key: String in core:
		if key in squeezed:
			continue
		if not is_equal_approx(layout.scale_of(room(key)), 1.0):
			full.append([key, layout.scale_of(room(key))])
	check(full.is_empty(), "at full size: %s" % [full])
	var homes: Array = ["mm:8054"]
	var small: Array = []
	for key: String in homes:
		if not is_equal_approx(layout.scale_of(room(key)), 1.0):
			small.append(key)
	check(all_in(id, homes).is_empty() and small.is_empty(),
		"they are rooms of Rivendell's frame at full size: %s %s" % [all_in(id, homes), small])
	var legends: Array = [["mume:10934753", "mume:8682859", "north"], ["mume:10534618", "mume:8682859", "west"],
		["mume:15942915", "mume:6527585", "north"]]
	var not_doors: Array = []
	for legend: Array in legends:
		var home: StringName = layout.space_of(room(legend[0]))
		var home_record: Dictionary = layout.space(home)
		var side: int = SpaceSchema.front_side(home_record)
		if str(home_record.get("display", "")) != "legendhome" or str(home_record.get("parent", "")) != str(id) \
				or SpaceSchema.front_room(home_record) != room(legend[1]) or side != MapLayout.HORIZONTAL.find(legend[2]):
			not_doors.append([legend[0], home, home_record.get("display"), home_record.get("parent"), SpaceSchema.front_room(home_record), side])
	check(not_doors.is_empty(), "Ankor's Bower, Aiddar's Bedchamber and Galadon's Sanctum are legends' homes in Rivendell, "
		+ "each a door in its anchor's side (Hall of Fire north and west, the Great Library north): %s" % [not_doors])
	var north: Dictionary = layout.space(space_holding(layout, "mume:14834"))
	var lightning: Dictionary = layout.space(layout.space_of(room("mume:13321097")))
	check(north.get("parent", &"none") == id and lightning.get("parent", &"none") == space_holding(layout, "mume:14834"),
		"the Northern Entrance's player homes stay a miniature in it, the Chamber of Lightning a home inside it: %s %s" % [
			north.get("parent"), lightning.get("parent")])

func caves() -> void:
	var ten: Array = [str(space_holding(layout, "mume:2715745")), str(space_holding(layout, "mume:2842892")), str(space_holding(layout, "mume:7106014")), str(space_holding(layout, "mume:8658309")), str(space_holding(layout, "mume:14578138")),
		str(space_holding(layout, "mume:10514358")), str(space_holding(layout, "mume:729359")), str(space_holding(layout, "mume:1473266")), str(space_holding(layout, "mume:13356570")), str(space_holding(layout, "mume:250664"))]
	var wrong: Array = []
	for id: String in ten:
		var record: Dictionary = layout.space(StringName(id))
		if record.get("display", "") != "portal" or record.get("display_by", "") != "hand" or record.get("parent", &"none") != MapLayout.WORLD:
			wrong.append([id, record.get("display"), record.get("display_by")])
	check(wrong.is_empty(), "the ten larger caves the user chose are instances by hand: %s" % [wrong])
	var kept: Array = []
	for id: String in [str(space_holding(layout, "mume:14648365")), str(space_holding(layout, "mume:2125613"))]:
		if layout.space(StringName(id)).get("display_by", "") == "hand":
			kept.append(id)
	check(kept.is_empty(), "Rocky Ledge and the Brush-filled Valley stay as the rules draw them: %s" % [kept])
