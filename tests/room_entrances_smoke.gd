# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const SpaceRoots = preload("res://tools/lib/space_roots.gd")
const RoomFingerprint = preload("res://tools/room_fingerprint.gd")
const RoomAround = preload("res://tools/lib/room_around.gd")

var failed: bool = false
var app: MapExplorer

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var kinds: Dictionary = {"portal": "", "side door": "", "inside a space": ""}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for room: String in ids:
		if not catalogue.drawn(room):
			continue
		var wanted: Array[Dictionary] = SpaceRoots.wanted(catalogue, room)
		if wanted.is_empty():
			continue
		var has_door: bool = wanted.any(func(entry: Dictionary) -> bool: return int(entry["side"]) >= 0)
		if str(kinds["portal"]).is_empty() and not has_door and layout.space_of(room) == MapLayout.WORLD:
			kinds["portal"] = room
		if str(kinds["side door"]).is_empty() and has_door:
			kinds["side door"] = room
		if str(kinds["inside a space"]).is_empty() and layout.space_of(room) != MapLayout.WORLD and not layout.miniature_space(layout.space_of(room)):
			kinds["inside a space"] = room
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	for kind: String in kinds:
		var room: String = kinds[kind]
		check(not room.is_empty(), "The map has a room of the kind '%s' with an entrance" % kind)
		if room.is_empty():
			continue
		app.navigator.request_room(room, true)
		check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window at %s (%s) draws whole" % [room, kind])
		var window: MapWindow = app.window
		var wanted: Array[Dictionary] = SpaceRoots.wanted(catalogue, room)
		var held: Array[String] = []
		for entry: Dictionary in wanted:
			held.append(str(entry["key"]))
			var key: StringName = entry["key"]
			check(window.local_spaces.space_roots.has(key) or window.local_spaces.resting_spaces.has(key),
				"At %s (%s) the window holds %s, which the room's print draws" % [room, kind, key])
		var first: Array[String] = RoomFingerprint.entrances(root, catalogue, app.overlay, buildings, room)
		var second: Array[String] = RoomFingerprint.entrances(root, catalogue, app.overlay, buildings, room)
		check(first == second, "At %s (%s) the entrances print the same twice" % [room, kind])
		for key: String in held:
			check(first.any(func(line: String) -> bool: return line == "entrance %s from %s" % [key, room]),
				"At %s (%s) the print names the entrance %s" % [room, kind, key])
		for key: StringName in window.local_spaces.space_roots:
			var near: bool = false
			for id: String in window.desired:
				if SpaceRoots.wanted(catalogue, id).any(func(entry: Dictionary) -> bool: return entry["key"] == key):
					near = true
					break
			check(near or window.local_spaces.far_spaces().has(key) or window.local_spaces.spaces_waiting.has(key),
				"At %s (%s) the window holds %s, which no room it holds wants" % [room, kind, key])
	around(RoomAround.new(catalogue, app.overlay, app.world_surface), ids)
	print("Room entrances smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func around(rooms: RoomAround, ids: Array) -> void:
	var layout: MapLayout = app.catalogue.layout
	var shell: TileStore = TileStore.of(app.catalogue)
	var wanted: Dictionary[String, String] = {"cave rock": "", "land heights": "", "water sheet": "", "frame land": ""}
	for room: String in ids:
		if not app.catalogue.drawn(room):
			continue
		var part: String = "frame land"
		if shell.owns(room):
			part = "cave rock"
		elif not is_nan(app.world_surface.water_level_of(room)):
			part = "water sheet"
		elif layout.frame_of(room) == MapLayout.WORLD and BakedRooms.look_sky(app.catalogue, room) == BakedRooms.OPEN:
			part = "land heights"
		elif not FrameLandFile.of(app.catalogue).has_frame(layout.frame_of(room)):
			continue
		if wanted[part].is_empty():
			wanted[part] = room
	for part: String in wanted:
		var room: String = wanted[part]
		check(not room.is_empty(), "The map has a room with %s round it" % part)
		if room.is_empty():
			continue
		var lines: Array[String] = RoomFingerprint.around(rooms, room)
		check(lines.any(func(line: String) -> bool: return line.begins_with("around %s " % part)), "The print of %s holds its %s: %s" % [room, part, lines])
		check(lines == RoomFingerprint.around(rooms, room), "What lies round %s prints the same twice" % room)
	for room: String in rooms.drawn["particles"]:
		check(rooms.rows_of(room).has("particles"), "The print of %s holds its particles" % room)
		break
