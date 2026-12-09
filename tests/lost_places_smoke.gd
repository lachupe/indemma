# tier: fast
extends "res://tests/test_support.gd"

# Lost hand places (FEAT.79, OpsWhere.lost()) on a made-up map: a hand position the layout does not apply, or applies
# over a base that moved, is listed, said with the step that lost it, answered, and holds an Edit pack's close.
#
# The map is a street 1-2-3-4 (y 0). Room 2's hand position was made where the map had it at 5, 5 (MMapper has since
# moved it: stale, applied over a base that moved); room 3's names a space no file defines (dead).
#   - bare mstale lists both, numbered, each with why, and the step the editor saw lose it (GeometryOps.lost_after);
#   - an mstale word that is no answer is refused; mstale drop answers them and none is left;
#   - tools/geo.gd lost is refused while one is lost and done with none, the rooms by key.
#
#   ./run.sh --headless --script tests/lost_places_smoke.gd

const GeoTool = preload("res://tools/geo_tool.gd")

var failed: bool = false
var scratch: Array[String] = []

const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "exits": {"east": "2"}},
	"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1", "east": "3"}},
	"3": {"cell": Vector3i(2, 0, 0), "exits": {"west": "2", "east": "4"}},
	"4": {"cell": Vector3i(3, 0, 0), "exits": {"west": "3"}},
}
const LOST_LINES: Dictionary = {
	"mume:1002": {"position": {"at": [1, 2, 0], "was": [5, 5, 0], "origin": "hand"}},
	"mume:1003": {"position": {"frame": "space:gone", "at": [1, 1, 0], "was": [1, 0, 0], "origin": "hand"}},
}

func run() -> void:
	none_lost()
	listed_and_answered()
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Lost places smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func fresh(rooms: Dictionary) -> Dictionary:
	var map: MapCatalogue = made_up_catalogue(ROOMS)
	var path: String = "user://lost-places-%d-%d.json" % [OS.get_process_id(), scratch.size()]
	scratch.append(path)
	AtomicFile.write_text(path, JSON.stringify({"schema": 3, "world": "mume", "rooms": rooms, "spaces": {}}))
	var overlay := MapOverlay.new()
	var files: Array[String] = [path]
	check(OverlayMerge.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	var sel := EditSelection.new()
	sel.body = "1"
	sel.looked_at = "1"
	return {"map": map, "overlay": overlay, "ops": ops, "sel": sel, "edited": path}

func geo_lost(world: Dictionary) -> Dictionary:
	var tool := GeoTool.new()
	tool.use_world(world["map"], world["overlay"], world["edited"])
	tool.ops = world["ops"]
	return tool.run(PackedStringArray(["lost"]), PackedStringArray(["--json"]))

func none_lost() -> void:
	var world: Dictionary = fresh({})
	var ops: GeometryOps = world["ops"]
	check(OpsWhere.lost(ops).is_empty(), "a map with no hand lines has no lost place")
	var listed: GeometryOps.OpResult = ops.run("mstale", world["sel"])
	check(listed.ok and GeometryOps.diff_empty(listed.diff) and listed.message.begins_with("No lost hand places"), "bare mstale says there is none: %s" % listed.message)
	var answer: Dictionary = geo_lost(world)
	check(int(answer["code"]) == GeoTool.DONE, "geo lost with none is done: %s %s" % [answer["code"], answer["out"]])

func listed_and_answered() -> void:
	var world: Dictionary = fresh(LOST_LINES)
	var ops: GeometryOps = world["ops"]
	var found: Array[Dictionary] = OpsWhere.lost(ops)
	var rooms: PackedStringArray = []
	for item: Dictionary in found:
		rooms.append(str(item["room"]))
	check(",".join(rooms) == "2,3", "rooms 2 (moved by the map) and 3 (its space gone) are lost: %s" % ",".join(rooms))
	ops.lost_after["2"] = "Move Room 2"
	var listed: GeometryOps.OpResult = ops.run("mstale", world["sel"])
	check(listed.ok and GeometryOps.diff_empty(listed.diff) and listed.message.begins_with("2 lost hand places,") and "1. " in listed.message and "2. " in listed.message,
		"bare mstale lists both, numbered, writing nothing: %s" % listed.message)
	check("lost after: Move Room 2" in listed.message, "with the step that lost room 2: %s" % listed.message)
	var bad: GeometryOps.OpResult = ops.run("mstale list", world["sel"])
	check(not bad.ok and bad.code == &"bad_args", "an mstale word that is no answer is refused: %s %s" % [bad.code, bad.message])
	var open: Dictionary = geo_lost(world)
	check(int(open["code"]) == GeoTool.REFUSED and "mume:1002" in str(open["out"]) and "mume:1003" in str(open["out"]),
		"geo lost is refused while they are lost, the rooms by key: %s %s" % [open["code"], open["out"]])
	var dropped: GeometryOps.OpResult = ops.run("mstale drop", world["sel"])
	check(dropped.ok and not GeometryOps.diff_empty(dropped.diff), "mstale drop answers them: %s" % dropped.message)
	ops.write(dropped.diff)
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	ops.laid_out_again(map.layout)
	check(OpsWhere.lost(ops).is_empty(), "none is lost once they are answered: %d" % OpsWhere.lost(ops).size())
	var closed: Dictionary = geo_lost(world)
	check(int(closed["code"]) == GeoTool.DONE, "and geo lost is done: %s %s" % [closed["code"], closed["out"]])
