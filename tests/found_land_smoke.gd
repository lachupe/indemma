# tier: fast
extends "res://tests/test_support.gd"

# The found tool's `land` verb on a baked land (BAKE.16 step 1; was step 6, TODO FIX.217): the placement answers (a space's fit, the
# way spots a space entered up or down is seated by) are searched with the land under the rooms, because a way's spot may depend on it
# (a cliff's rock), and written as found_land.json into the bake folder; the game reads them and searches nothing. found.json
# holds none of them and no land stamp. On the made-up map of tests/local_spaces_maps.gd with a made-up land (a step in the ground,
# a test's sampler, stamp "test"), synthetic:
#
# - a run takes no step that reads the land: found.json has no `placed` and no `layers.land`;
# - the file's seats are the live search's on that land: each space entered by a way up or down has the spots
#   Storeys.vertical_ways() gives it asked alone on the land, to the bit;
# - a second `land` writes the same bytes; a seat moved by hand in the file is the search's again after it; a hand's `place` for
#   the anchor's way wins over the search, and the seat stores it;
# - the stamp: the file names the land it was searched on; `status` says so and says nothing is to refresh after the bake, and
#   found.json stays fresh whatever land is there.
#
#   ./run.sh --headless --script tests/found_land_smoke.gd

const FoundTool = preload("res://bake/steps/found_tool.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")


var failed: bool = false
var base: PackedStringArray = []
var dir: String = ""

## A land with a step in it, 6 m up from the fourth column on.
static func made_up_land(x: int, _y: int) -> float:
	return 6.0 if x >= 4 else 0.0

func tool_run(words: Array, land: bool = true) -> Array:
	var tool := FoundTool.new()
	tool.echo = false
	tool.land_dir = dir + "/world"
	if land:
		tool.land_override = made_up_land
	var arguments: PackedStringArray = base.duplicate()
	for word: Variant in words:
		arguments.append(str(word))
	var answer: Dictionary = tool.main(arguments)
	return [answer, tool]

## A street, a kitchen on it with a trapdoor down, and a cellar drawn far away: the rules find the cellar, entered by a way down.
func cellar_map() -> String:
	var rooms: PackedStringArray = []
	for x: int in range(5):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 4: exits["east"] = str(x + 2)
		if x == 1: exits["north"] = "30"
		rooms.append(LocalSpaces.room_xml(str(x + 1), "", "Street", Vector3i(x, 0, 0), "ROAD", exits))
	rooms.append(LocalSpaces.room_xml("30", "", "Kitchen", Vector3i(1, 1, 0), "INDOORS", {"south": "2", "down": "20"}))
	rooms.append(LocalSpaces.room_xml("20", "", "Cellar", Vector3i(40, 4, -1), "INDOORS", {"up": "30", "east": "21"}))
	rooms.append(LocalSpaces.room_xml("21", "", "Cellar Store", Vector3i(41, 4, -1), "INDOORS", {"west": "20"}))
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

func stairwells(land_file: Dictionary) -> Array:
	var ids: Array = []
	for id: Variant in land_file.get("spaces", {}):
		var placed: Variant = land_file["spaces"][id]
		if placed is Dictionary and str((placed as Dictionary).get("by", "")) == "stairwell":
			ids.append(str(id))
	ids.sort()
	return ids

func land_text() -> String:
	return FileAccess.get_file_as_string(dir + "/world/" + FoundLayer.LAND_FILE)

func land_json() -> Dictionary:
	return JSON.parse_string(land_text())

func run() -> void:
	dir = test_path("found_land_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir + "/world")
	var map_path: String = dir + "/map.xml"
	var layer_path: String = dir + "/spaces.json"
	var found_path: String = dir + "/found.json"
	var work: String = dir + "/work"
	var file := FileAccess.open(map_path, FileAccess.WRITE)
	file.store_string(cellar_map())
	file.close()
	var spaces_layer: Dictionary = OverlaySchema.empty()
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(spaces_layer)) == OK, "the spaces layer is written")
	base = PackedStringArray(["--map=" + map_path, "--found=" + found_path, "--spaces=" + layer_path, "--layers=" + layer_path,
		"--dir=" + work])
	# The first run, everything accepted: it reads no land and keeps no answer.
	var first: Array = tool_run(["run"], false)
	check(first[0]["code"] == FoundTool.DONE and (first[1] as FoundTool).problems.is_empty(), "the first run is done and its checks hold: %s %s %s" % [
		first[0]["out"], first[0]["err"], (first[1] as FoundTool).problems])
	check(tool_run(["accept", "--all"], false)[0]["code"] == FoundTool.DONE, "everything is accepted")
	var errors: Array[String] = []
	var found: Dictionary = FoundLayer.read(found_path, errors)
	var kept: bool = false
	for id: Variant in found["spaces"]:
		kept = kept or (found["spaces"][id] as Dictionary).has("placed")
	check(not kept and not (found["found"]["layers"] as Dictionary).has("land"), "found.json holds no placement answer and no land stamp: %s" % [found["found"]["layers"]])
	check(not FileAccess.file_exists(dir + "/world/" + FoundLayer.LAND_FILE), "and no found_land.json is made by a run")
	# The `land` verb: the answers on the land, into the bake folder.
	var landed: Array = tool_run(["land"])
	check(landed[0]["code"] == FoundTool.DONE, "land is done: %s %s" % [landed[0]["out"], landed[0]["err"]])
	check((landed[1] as FoundTool).land_holder() != null, "the land was laid under the rooms")
	var made: Dictionary = land_json()
	check(str(made.get("land", "")) == "test" and int(made.get("format", 0)) == FoundLayer.LAND_FORMAT and str(made.get("map", "")) == (landed[1] as FoundTool).catalogue.source_hash
		and str(made.get("placements", "")) == FoundLayer.placement_inputs((landed[1] as FoundTool).overlay.data),
		"the file names the map, the land the answers were searched on and the statements: %s" % [made.keys()])
	var seated: Array = stairwells(made)
	check(not seated.is_empty(), "the made-up map has a space entered down, seated by a stairwell answer: %s" % [(made["spaces"] as Dictionary).keys()])
	# The stored seats are the live search's on the land, to the bit.
	var reader: FoundTool = tool_run(["status"])[1]
	var laid: LayoutPipeline.LayoutResult = reader.lay_out_from(found.duplicate(true), true, false, made)
	check(laid.error.is_empty() and str(laid.placed.get("state", "")) == "stored", "the map lays out on the land from the stored answers: %s %s" % [laid.error, laid.placed])
	for id: String in seated:
		var live_id := StringName(SpaceIds.bound_space_id(id, reader.catalogue))
		var record: Dictionary = laid.layout.space(live_id)
		check(not record.is_empty(), "%s is in the layout" % id)
		if record.is_empty():
			continue
		var alone: Dictionary = Storeys.vertical_ways(reader.catalogue, reader.overlay, record, {}, laid.layout)
		var stored: Variant = FoundLayer.seat_ways((made["spaces"][id] as Dictionary))
		check(stored != null and FoundLayer.seats_text({"ways": {live_id: alone}}) == FoundLayer.seats_text({"ways": {live_id: stored}}),
			"%s: the stored seat is the live search on the land: %s against %s" % [id, alone, stored])
	# Unchanged: the same bytes. found.json is not touched by it.
	var bytes: String = land_text()
	var found_bytes: String = FileAccess.get_file_as_string(found_path)
	check(tool_run(["land"])[0]["code"] == FoundTool.DONE and land_text() == bytes and FileAccess.get_file_as_string(found_path) == found_bytes,
		"a second land on the same land writes the same bytes and leaves found.json as it was")
	# A seat that is not the search's is the search's again after it.
	var moved_id: String = seated[0]
	var tampered: Dictionary = made.duplicate(true)
	var seat: Dictionary = tampered["spaces"][moved_id]["seat"]
	seat["outside_at"] = [-9.0, -9.0]
	seat["exact"] = ""
	check(JsonFile.write(dir + "/world/" + FoundLayer.LAND_FILE, tampered) == OK, "%s's stored seat is moved in the file" % moved_id)
	check(tool_run(["land"])[0]["code"] == FoundTool.DONE and land_text() == bytes, "land makes the file as it was")
	# A hand's place for the anchor's way wins: the seat stores it.
	var way: String = SpaceEntries.front_stair(laid.layout.space(StringName(SpaceIds.bound_space_id(moved_id, reader.catalogue))))
	way = way if not way.is_empty() else "up"
	var hand: Dictionary = spaces_layer.duplicate(true)
	var anchor_id: String = SpaceEntries.front_room(laid.layout.space(StringName(SpaceIds.bound_space_id(moved_id, reader.catalogue))))
	var room_key: String = OverlayKeys.stable_key(reader.catalogue, anchor_id)
	hand["rooms"] = {room_key: {"place": {"exit:" + way: {"at": [-3.0, -4.0], "facing": 90.0}}}}
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(hand)) == OK, "the hand places the way %s of %s" % [way, anchor_id])
	var fourth: Array = tool_run(["land"])
	check(fourth[0]["code"] == FoundTool.DONE, "land with the hand's place passes its check: %s %s" % [fourth[0]["out"], fourth[0]["err"]])
	var seat_now: Dictionary = (land_json()["spaces"][moved_id]["seat"] as Dictionary)
	check(seat_now.get("outside_at") == [-3.0, -4.0], "the hand's place is the way's spot, not the search's: %s" % [seat_now])
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(spaces_layer)) == OK, "the hand's place is taken away again")
	check(tool_run(["land"])[0]["code"] == FoundTool.DONE and land_text() == bytes, "and the file is the search's again")
	# The stamp: status names the land the answers were searched on, and never asks for a refresh after the bake.
	var fresh: Array = tool_run(["status"])
	check(fresh[0]["code"] == FoundTool.DONE and str(fresh[0]["out"]).contains("searched on the land test") and not str(fresh[0]["out"]).contains("after the bake"),
		"status says the land the answers were searched on: %s" % [fresh[0]["out"]])
	var other_land: String = dir + "/world2"
	DirAccess.make_dir_recursive_absolute(other_land)
	check(AtomicFile.write_text(other_land + "/world.json", "{}") == OK, "another land is written")
	var changed := FoundTool.new()
	changed.echo = false
	changed.land_dir = other_land
	var arguments: PackedStringArray = base.duplicate()
	arguments.append("status")
	var said: Dictionary = changed.main(arguments)
	check(said["code"] == FoundTool.DONE and not str(said["out"]).contains("after the bake"),
		"status where the land is another still finds found.json fresh: %s" % [said["out"]])
	end_test(1 if failed else 0)
