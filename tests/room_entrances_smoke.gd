# tier: map
extends "res://tests/test_support.gd"

# What a room's print draws for its entrances is what a window holds there (FIX.1313). tools/room_fingerprint.gd prints, under
# a room, the local space roots of SpaceRoots.wanted(); a window draws them through LocalSpaces.sync_spaces(). Two derivations
# of one set drift apart (that drift is the bug: the print saw only the room's view). A window stands in a room of each kind,
# and every root wanted() names for the room is a root the window really holds; its print names each of them and is equal
# when made twice.
#
#   ./run.sh --headless --script tests/room_entrances_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const SpaceRoots = preload("res://tools/lib/space_roots.gd")
const RoomFingerprint = preload("res://tools/room_fingerprint.gd")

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
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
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
	print("Room entrances smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
