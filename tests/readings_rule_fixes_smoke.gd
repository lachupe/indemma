# tier: map
# world: readonly
extends "res://tests/test_support.gd"



var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
var layout: MapLayout

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = open_baked_parts(map_path)
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		failed = true
		end_test(1)
		return
	catalogue = loaded["catalogue"]
	overlay = loaded["overlay"]
	layout = catalogue.layout
	sun_flag()
	hand_over_flag()
	sunlit_deathtraps()
	trees()
	print("Readings rule fixes smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func room(key: String) -> String:
	return MapLayout.resolve_key(layout, key) if key.begins_with("mume:") else catalogue.room_of_key(key)


func sun_flag() -> void:
	var rooms: Dictionary = {
		"mume:7991517": ["The Top of the Tower", "INDOORS", "the INDOORS terrain"],
		"mume:5672285": ["Top of the Tower", "INDOORS", "its roof words"],
		"mume:3234970": ["Battlements of a Tower", "INDOORS", "the INDOORS terrain"],
		"mume:1829749": ["Upon the Peak of Zirakzigil", "MOUNTAINS", "Moria's stated sky and environment"],
		"mume:11555257": ["Michel Delving", "CITY", "its rock words"],
		"mume:15679114": ["Crevice in the Rock", "TUNNEL", "the TUNNEL terrain"],
	}
	for key: String in rooms:
		var id: String = room(key)
		var want: Array = rooms[key]
		if not catalogue.room_table.has(id):
			check(false, "%s (%s) is on the map" % [want[0], key])
			continue
		check(catalogue.room_table.name_of(id) == want[0] and catalogue.field(id, "terrain", "") == want[1]
			and catalogue.field(id, "sundeath", "") == "SUNDEATH", "%s (%s) is %s and SUNDEATH on the map" % [want[0], key, want[1]])
		check(SkyRule.on(catalogue, overlay).sky(id) == SkyRule.OPEN,
			"%s is under the open sky, %s notwithstanding: %s" % [want[0], want[2], SkyRule.on(catalogue, overlay).sky(id)])
		check(not MapPresentation.is_indoor(catalogue, overlay, id), "%s is not indoors" % want[0])
	var moria: Array[String] = []
	var said := SkyRule.OnLayout.new(catalogue, overlay, layout)
	for id: String in catalogue.room_table.ids():
		if overlay.region_of(catalogue, id) == "moria" and catalogue.field(id, "sundeath", "") != "SUNDEATH" \
				and not catalogue.field(id, "terrain", "") in SkyRule.CAVE_TERRAIN and said.own_stated(id, "sky").is_empty():
			moria.append(id)
			if moria.size() >= 20:
				break
	var under: int = moria.filter(func(id: String) -> bool: return SkyRule.on(catalogue, overlay).sky(id) == SkyRule.UNDERGROUND).size()
	check(not moria.is_empty() and under == moria.size(), "Moria's tunnels the sun does not reach stay under rock: %d of %d" % [under, moria.size()])

func hand_over_flag() -> void:
	var id: String = room("mume:7991517")
	if not catalogue.room_table.has(id):
		check(false, "The Top of the Tower is on the map")
		return
	var edited := MapOverlay.new()
	check_eq(OverlayCompiled.fill(edited, catalogue, OverlayCompiled.read(BakeFolder.folder())), "", "An overlay of its own to edit fills from the bake")
	var rooms: Dictionary = edited.data["rooms"]
	var kept: Variant = rooms.get(id)
	rooms[id] = {"sky": "roofed", "environment": "interior"}
	var rule := SkyRule.OnLayout.new(catalogue, edited, layout)
	check(rule.sky(id) == SkyRule.ROOFED and rule.indoor(id),
		"A hand entry of the room's own roofs a SUNDEATH room: %s, indoor %s" % [rule.sky(id), rule.indoor(id)])
	if kept == null:
		rooms.erase(id)
	else:
		rooms[id] = kept
	rule = SkyRule.OnLayout.new(catalogue, edited, layout)
	check(rule.sky(id) == SkyRule.OPEN and not rule.indoor(id), "and without it the flag stands: %s" % rule.sky(id))
	var unread := SkyRule.OnLayout.new(catalogue, edited, layout)
	unread.reads_sun = false
	check(unread.sky(id) == SkyRule.ROOFED and unread.indoor(id),
		"A reader that does not take the flag (the rules' GridSky) roofs it as before: %s" % unread.sky(id))

func sunlit_deathtraps() -> void:
	var found: int = 0
	var open: int = 0
	var rule := SkyRule.OnLayout.new(catalogue, overlay, layout)
	for id: String in catalogue.room_table.ids():
		if catalogue.field(id, "sundeath", "") == "SUNDEATH" and rule.deathtrap(id):
			found += 1
			if rule.deathtrap_sky(id) == SkyRule.OPEN and rule.sky(id) == SkyRule.OPEN and not rule.indoor(id):
				open += 1
	check(found > 0 and open == found, "Every deathtrap the map flags SUNDEATH is in the open: %d of %d" % [open, found])


func trees() -> void:
	for key: String in ["mume:10158749", "mume:10600568", "mume:7418198", "mume:11828517", "mume:8460574"]:
		var id: String = room(key)
		var record: Dictionary = layout.elevation_record(id)
		check(catalogue.room_table.has(id) and str(record.get("kind", "")) != "tree"
				and not RoomFacts.stands_aloft(catalogue, overlay, id),
			"%s (%s) is not a tree climb: %s, raised %.2f" % [catalogue.room_table.name_of(id), key, record.get("kind"),
				layout.ground.raise_of(id)])
	for key: String in ["mume:2401953", "mume:14241063", "mume:4804875", "mume:11083176"]:
		var id: String = room(key)
		var record: Dictionary = layout.elevation_record(id)
		var carried: bool = layout.space_of(id) != MapLayout.WORLD
		check(catalogue.room_table.has(id) and RoomFacts.stands_aloft(catalogue, overlay, id)
				and (not carried or layout.ground.raise_of(id) > 2.0),
			"%s (%s) is still a tree climb, aloft (and a storey up where a space carries it): %s, raised %.2f" % [catalogue.room_table.name_of(id), key,
				str(record.get("kind", "the space " + str(layout.space_of(id)))), layout.ground.raise_of(id)])
