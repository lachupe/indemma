# tier: parked
extends "res://tests/test_support.gd"

# The map report (tools/map_report.gd, src/runtime/map/map_measures.gd, docs/current/testing-and-tools.md, "The map report").
#
# A made-up map of two areas, loaded the way the tool loads a map, the rules' spaces and all, with
# a user's overlay over the shipped layers: a street of Testland joined across a gap of two cells to
# a street of Otherland (a jump); a ring of eight rooms round an empty cell (a hole); a room kept by
# hand three cells north of the ring room it is joined to (a far room, and a second jump); two huts of
# one name, one footprint laid by hand over the other's (a split place, and a cell claimed twice by two
# footprints); a shed whose footprint a hand laid over a room of the street (a room under a
# footprint); a lean-to put by hand into the cell of the street's last room (two rooms in one cell,
# and a vacated cell); a hall whose storey above cannot be stacked, since its two ways up disagree (a
# storey that falls back: since TODO 1.18 it keeps the level its ways give it, one up, at its MMapper
# cells across, so its ways up are drawn as stairs to the next level and are no jumps); and two hand
# positions the layout does not apply (stale). The jumps are the gap's and the knoll's alone. Every measure is checked against what the map was made to hold, for all of it and for
# Otherland alone, and then the tool's JSON and text for the same map and overlay.
#
# Then the overlay stack the tools share (tests/map_source.gd) and what a capture loads
# for --overlay and --shipped (HeadlessWorld.overlay_plan()); with a map, the tool on it with its JSON read
# back, and the text for one area.
#
#   ./run.sh --headless --script tests/map_report_smoke.gd
#   ./run.sh --headless --script tests/map_report_smoke.gd -- --map=$(tools/store_paths.py map)

const SpaceFixture = preload("res://tests/space_fixture.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var failed: bool = false
## Files the test wrote, removed at the end.
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	made_up()
	off_grid()
	stacks()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		real_map(map_path)
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Map report smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- The made-up map ---------------------------------------------------------------------------------

## One room as MMapper writes it, with an area.
static func room(id: String, name: String, cell: Vector3i, area: String, exits: Dictionary) -> String:
	var text: String = '<room id="%s" name="%s"><area>%s</area><coord x="%d" y="%d" z="%d"/><terrain>FIELD</terrain>' % [
		id, name, area, cell.x, cell.y, cell.z]
	for direction: String in exits:
		text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	# The street of Testland, 1 to 7 along y 0, its last room joined east across a gap of two cells to
	# the street of Otherland, 11 to 18. Seven rooms and eight: too many for the rules to move either.
	for x: int in range(7):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		exits["east"] = str(x + 2) if x < 6 else "11"
		match x:
			2: exits["north"] = "21"
			4: exits["north"] = "43"
			5: exits["north"] = "41"
			6: exits["north"] = "42"
		rooms.append(room(str(x + 1), "Testland Street", Vector3i(x, 0, 0), "Testland", exits))
	for x: int in range(8):
		var exits: Dictionary = {"west": str(10 + x) if x > 0 else "7"}
		if x < 7: exits["east"] = str(12 + x)
		if x == 3: exits["south"] = "50"
		rooms.append(room(str(11 + x), "Otherland Street", Vector3i(9 + x, 0, 0), "Otherland", exits))
	# The ring round the empty cell (2, 2), joined to the street by its south room.
	var ring: Array[Array] = [["21", Vector3i(2, 1, 0), {"south": "3", "west": "22", "east": "28"}],
		["22", Vector3i(1, 1, 0), {"east": "21", "north": "23"}], ["23", Vector3i(1, 2, 0), {"south": "22", "north": "24"}],
		["24", Vector3i(1, 3, 0), {"south": "23", "east": "25"}], ["25", Vector3i(2, 3, 0), {"west": "24", "east": "26"}],
		["26", Vector3i(3, 3, 0), {"west": "25", "south": "27", "north": "30"}], ["27", Vector3i(3, 2, 0), {"north": "26", "south": "28"}],
		["28", Vector3i(3, 1, 0), {"north": "27", "west": "21"}]]
	for entry: Array in ring:
		rooms.append(room(entry[0], "Ring", entry[1], "Testland", entry[2]))
	rooms.append(room("30", "Lonely Knoll", Vector3i(3, 6, 0), "Testland", {"south": "26"}))
	rooms.append(room("41", "Hut", Vector3i(5, 1, 0), "Testland", {"south": "6"}))
	rooms.append(room("42", "Hut", Vector3i(6, 1, 0), "Testland", {"south": "7"}))
	rooms.append(room("43", "Shed", Vector3i(4, 1, 0), "Testland", {"south": "5"}))
	rooms.append(room("19", "Lean-to", Vector3i(16, 4, 0), "Otherland", {"west": "17"}))
	# The hall and its upper storey, drawn three cells south of it; both ways up lead to 52, so the
	# second cannot come out over the room it leaves from: the loft keeps its MMapper cells across, a
	# level up, the level its ways give it (TODO 1.18).
	rooms.append(room("50", "Hall", Vector3i(12, -1, 0), "Otherland", {"north": "14", "east": "51", "up": "52"}))
	rooms.append(room("51", "Hall", Vector3i(13, -1, 0), "Otherland", {"west": "50", "up": "52"}))
	rooms.append(room("52", "Loft", Vector3i(12, -4, 0), "Otherland", {"east": "53", "down": "50"}))
	rooms.append(room("53", "Loft", Vector3i(13, -4, 0), "Otherland", {"west": "52"}))
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

## The user's overlay of the made-up map: the huts, the shed and the hall as spaces, the lean-to put
## into the last room's cell, the knoll kept where it is, and two positions the layout cannot apply.
static func made_up_overlay() -> Dictionary:
	return SpaceFixture.file({
		"hut:a": {"name": "Twin Hut", "rooms": ["41"], "front": "6 north", "origin": "hand"},
		"hut:b": {"name": "Twin Hut", "rooms": ["42"], "front": "7 north", "origin": "hand",
			"portals": {"7 north": {"at": [5, 1], "size": [1, 1]}}},
		"shed:c": {"name": "Shed", "rooms": ["43"], "front": "5 north", "origin": "hand", "portals": {"5 north": {"at": [3, 0]}}},
		"loop:d": {"name": "Hall", "rooms": ["50", "51", "52", "53"], "front": "14 south", "origin": "hand"},
	}, {
		"19": {"position": {"at": [16, 0]}},
		"30": {"position": {"keep": true}},
		"6": {"position": {"at": [5, 0], "was": [50, 50]}},
		"1": {"local": {"space": "space:gone", "at": [0, -2]}},
	})

func made_up() -> void:
	var xml_path: String = "user://map-report-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://map-report-%d.json" % OS.get_process_id()
	var json_path: String = "user://map-report-%d.out.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path, json_path])
	var xml := FileAccess.open(xml_path, FileAccess.WRITE)
	xml.store_string(made_up_map())
	xml.close()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(made_up_overlay())) == OK, "The made-up overlay is written")
	var laid: Array[String] = [overlay_path]
	var loaded: Dictionary = MapReportTool.load_map(xml_path, MapSource.stack(laid))
	check(not loaded.has("error"), "The made-up map loads as the tool loads it: %s" % loaded.get("error", ""))
	if loaded.has("error"):
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var layout: MapLayout = catalogue.layout
	var overlay: MapOverlay = loaded["overlay"]
	check(catalogue.rooms.size() == 32, "32 rooms: %d" % catalogue.rooms.size())
	check((loaded["rules"] as SpaceRules).entries.is_empty(), "The rules find no space of their own on it: %s" % [(loaded["rules"] as SpaceRules).entries.keys()])
	check(SpaceNesting.space_ids(layout) == [&"hut:a", &"hut:b", &"loop:d", &"shed:c"], "The four spaces of the overlay are laid out: %s" % [SpaceNesting.space_ids(layout)])
	check(layout.cell_of("19") == Vector3i(16, 0, 0) and layout.cell_of("18") == Vector3i(16, 0, 0), "The lean-to stands in the last room's cell")
	check(layout.cell_of("7") == Vector3i(6, 0, 0) and layout.cell_of("11") == Vector3i(9, 0, 0), "The two streets stay where they were drawn")
	check(layout.cell_of("30") == Vector3i(3, 6, 0), "The knoll is kept where it was drawn")
	var report: Dictionary = MapMeasures.measure(catalogue, layout, overlay)
	var totals: Dictionary = report["totals"]
	var expected: Dictionary = {"rooms": 32, "jumps": 2, "jump_exits": 4, "jumps_one_way": 0, "jumps_special": 0,
		"unstackable_storeys": 1, "unstackable_spaces": 1, "unstackable_rooms": 2, "far_rooms": 1, "split_places": 1,
		"split_spaces": 2, "holes": 1, "hole_cells": 1, "vacated": 3, "vacated_in_holes": 0, "vacated_masses": 0,
		"claimed_twice": 2, "claimed_twice_rooms": 1, "claimed_twice_under_footprints": 1, "claimed_twice_footprints": 0,
		"stale": 1, "base_moved": 1, "spaces": 4, "claimed_twice_warned": 1, "instance_candidates": 0}
	# No miniature here is large, holds two spaces or lies under the ground: no instance candidate (R4).
	check((report.get("instance_candidates", null) as Array).is_empty(), "No instance candidates on the made-up map: %s" % [report.get("instance_candidates")])
	for key: String in expected:
		check(totals.get(key) == expected[key], "Total %s is %s: %s" % [key, expected[key], totals.get(key)])
	check(totals["spaces_by_display"] == {"miniature": 4} and totals["spaces_by_rule"] == {"hand": 4},
		"The spaces by display and by rule: %s %s" % [totals["spaces_by_display"], totals["spaces_by_rule"]])
	var measured: bool = overlay.has_method("dead_positions")
	check(bool(report["dead_measured"]) == measured and (int(totals["dead"]) >= 0) == measured,
		"The dead positions are measured exactly where the overlay can say: %s" % totals["dead"])
	# The items themselves.
	var pairs: Array = []
	for item: Dictionary in report["jumps"]:
		pairs.append([item["rooms"], item["distance"], item["kind"], item["exits"], item["one_way"], item["areas"]])
	check(pairs == [[["7", "11"], 3, "near", ["11 west", "7 east"], false, ["Otherland", "Testland"]],
		[["26", "30"], 3, "near", ["26 north", "30 south"], false, ["Testland"]]],
		"The jumps: the gap and the knoll; the hall's ways up reach the loft a level up, no jump: %s" % [pairs])
	var gap: Dictionary = report["jumps"][0]
	check(gap["cells"] == [[6, 0, 0], [9, 0, 0]] and gap["frame"] == "", "with both cells in their frame: %s" % [gap["cells"]])
	check(RectIndex.authored_cell(layout, "52").z == RectIndex.authored_cell(layout, "50").z + 1 and RectIndex.authored_cell(layout, "53").z == RectIndex.authored_cell(layout, "51").z + 1,
		"The loft that cannot be stacked keeps the level its ways give it: %s %s" % [RectIndex.authored_cell(layout, "50"), RectIndex.authored_cell(layout, "52")])
	var far: Array = report["far_rooms"]
	check(far.size() == 1 and far[0]["room"] == "30" and far[0]["joined"] == ["26"] and far[0]["nearest"] == 3,
		"The knoll is the one room far from all its neighbours: %s" % [far])
	var holes: Array = report["holes"]
	check(holes.size() == 1 and holes[0]["cells"] == [[2, 2, 0]] and holes[0]["areas"] == ["Testland"],
		"The one hole is the ring's middle: %s" % [holes])
	var vacated: Array = []
	for item: Dictionary in report["vacated"]:
		vacated.append([item["cell"], item["rooms"], item["by"], item["spaces"]])
	check(vacated == [[[4, 1, 0], ["43"], ["space"], ["shed:c"]], [[6, 1, 0], ["42"], ["space"], ["hut:b"]],
		[[16, 4, 0], ["19"], ["moved"], []]], "The cells the shed, the second hut and the lean-to left: %s" % [vacated])
	var twice: Array = []
	for item: Dictionary in report["claimed_twice"]:
		twice.append([item["cell"], item["reasons"], item["rooms"], item["spaces"], item["claimed_by"]])
	# Since the layout places hand footprints in a settled order and warns of one laid over another (the
	# layout-correctness work of 2026-09-28), the second hut's footprint over the first is a layout warning
	# (claimed_twice_warned above), not a cell the scan finds claimed by two footprints.
	check(twice == [[[3, 0, 0], [MapMeasures.UNDER_FOOTPRINT], ["4"], ["shed:c"], "shed:c"],
		[[16, 0, 0], [MapMeasures.TWO_ROOMS], ["18", "19"], [], ""]], "The cells claimed twice: %s" % [twice])
	var stale: Array = report["stale"]
	check(stale.size() == 1 and stale[0]["room"] == "1" and str(stale[0]["reason"]) == "frame_undefined"
		and str(stale[0]["frame"]) == "space:gone", "The one stale position and why: %s" % [stale])
	# A position whose base moved since the hand was made applies all the same, and is noted (TODO 2.22).
	var moved: Array = report["base_moved"]
	check(moved.size() == 1 and moved[0]["room"] == "6" and str(moved[0]["reason"]) == "moved_by_map"
		and "(50, 50, 0)" in str(moved[0]["text"]) and int(report["totals"]["base_moved"]) == 1,
		"The one hand position whose base moved: %s" % [moved])
	# What MapOverlay.dead_positions() answers, however it is shaped: entries with a room or a key, a line
	# of text, or entries by room.
	var area_of: Dictionary[String, String] = {}
	for id: String in catalogue.rooms:
		area_of[id] = MapMeasures.room_area(catalogue, id)
	var dead: Array[Dictionary] = MapMeasures.dead_items(catalogue, layout, [{"room": "1", "reason": "names space:gone"},
		{"key": "mume:999999", "reason": "no such room"}, "a line of its own"], area_of)
	check(dead.size() == 3 and dead[0]["reason"] == "a line of its own" and dead[1]["room"] == "1" and dead[1]["areas"] == ["Testland"]
		and dead[2]["key"] == "mume:999999" and dead[2]["room"] == "" and dead[2]["areas"] == [MapMeasures.NO_AREA],
		"Dead positions are listed by room where one can be told: %s" % [dead])
	var by_room: Array[Dictionary] = MapMeasures.dead_items(catalogue, layout, {"6": {"reason": "was somewhere else"}}, area_of)
	check(by_room.size() == 1 and by_room[0]["room"] == "6" and by_room[0]["reason"] == "was somewhere else", "and by room: %s" % [by_room])
	var storeys: Array = report["unstackable"]
	check(storeys.size() == 1 and storeys[0]["space"] == "loop:d" and storeys[0]["rooms"] == ["52", "53"]
		and "does not come out over" in str(storeys[0]["reason"]), "The loft kept where MMapper drew it: %s" % [storeys])
	var split: Array = report["split_places"]
	check(split.size() == 1 and split[0]["name"] == "Twin Hut" and split[0]["spaces"] == ["hut:a", "hut:b"]
		and split[0]["area"] == "Testland" and split[0]["joined"] == 0, "The two huts of one name: %s" % [split])
	var by_area: Dictionary = report["by_area"]
	check(by_area.keys().size() == 2 and by_area["Testland"]["rooms"] == 19 and by_area["Otherland"]["rooms"] == 13,
		"Two areas, 19 and 13 rooms: %s" % [by_area.keys()])
	check(by_area["Testland"]["jumps"] == 2 and by_area["Otherland"]["jumps"] == 1, "The gap counts in both areas")
	check(by_area["Testland"]["claimed_twice"] == 1 and by_area["Otherland"]["claimed_twice"] == 1
		and by_area["Otherland"]["unstackable_storeys"] == 1 and by_area["Testland"]["spaces"] == 3, "and the rest where it stands")
	# One area alone.
	var other: Dictionary = MapMeasures.measure(catalogue, layout, overlay, PackedStringArray(["otherland"]))
	var other_totals: Dictionary = other["totals"]
	var other_expected: Dictionary = {"rooms": 13, "jumps": 1, "far_rooms": 0, "holes": 0, "vacated": 1, "claimed_twice": 1,
		"stale": 0, "unstackable_storeys": 1, "split_places": 0, "spaces": 1}
	for key: String in other_expected:
		check(other_totals.get(key) == other_expected[key], "Otherland's %s is %s: %s" % [key, other_expected[key], other_totals.get(key)])
	check(other["by_area"].keys() == ["Otherland"], "and only Otherland is in its table: %s" % [other["by_area"].keys()])
	var nowhere: Dictionary = MapMeasures.measure(catalogue, layout, overlay, PackedStringArray(["The Nowhere"]))
	check(nowhere["totals"]["rooms"] == 0 and nowhere["unknown_areas"] == ["The Nowhere"], "An area no room carries is said to be unknown")
	check(MapMeasures.normal_area("the Shire") == MapMeasures.normal_area("Shire") and MapMeasures.normal_area(" THE SHIRE ") == "shire",
		"An area is named without case, spaces or a leading the")
	# The tool on the same map and overlay: its JSON reads back to the same totals.
	var made: Dictionary = MapReportTool.make(PackedStringArray(["--map=" + xml_path, "--overlay=" + overlay_path, "--json", "--out=" + json_path]))
	check(not made.has("error") and FileAccess.file_exists(json_path), "The tool writes its JSON: %s" % made.get("error", ""))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	check(parsed is Dictionary, "and the JSON parses")
	if parsed is Dictionary:
		var read: Dictionary = parsed
		for key: String in expected:
			check(int(read["totals"][key]) == int(expected[key]), "The tool's %s is %s: %s" % [key, expected[key], read["totals"][key]])
		check(read["layers"] == MapSource.stack(laid) and read["map_rooms"] == 32.0 and read["schema"] == float(MapMeasures.SCHEMA),
			"and says what it measured: %s" % [read["layers"]])
		check((read["jumps"] as Array).size() == 2 and read["jumps"][0]["cells"] == [[6.0, 0.0, 0.0], [9.0, 0.0, 0.0]], "with its lists")
	var text: Dictionary = MapReportTool.make(PackedStringArray(["--map=" + xml_path, "--overlay=" + overlay_path, "--area=Testland"]))
	var printed: String = str(text.get("text", ""))
	check(not text.has("error") and "areas: Testland" in printed and "  jumps                2 pairs of rooms" in printed
		and "  26 Ring (3,3,0) ~ 30 Lonely Knoll (3,6,0): 3, near; 26 north, 30 south" in printed
		and "  level 0, 1 cell: 2,2" in printed and "Otherland" in printed, "The text for one area:\n%s" % printed)
	var shipped: Dictionary = MapReportTool.make(PackedStringArray(["--map=" + xml_path, "--summary"]))
	check(not shipped.has("error") and int(shipped["report"]["totals"]["spaces"]) == 0 and int(shipped["report"]["totals"]["stale"]) == 0
		and not "Jumps (" in str(shipped["text"]), "With no overlay the shipped layers alone, which name nothing of this map; --summary prints no lists")
	check(MapReportTool.make(PackedStringArray(["--map=" + xml_path, "--areas=Testland"])).has("error"), "An argument the tool does not know is an error")
	check(MapReportTool.make(PackedStringArray(["--json"])).has("error"), "and so is no map")
	check(MapReportTool.make(PackedStringArray(["--map=" + xml_path, "--overlay=user://no-such-overlay.json"])).has("error"), "and a layer that is not there")

# --- The overlay stack the tools share, and what the capture loads -----------------------------------

## Two rooms of one cell each that a layer placed off the grid (as Pandora's layout places Moria's leaning columns): side
## by side they are entered in one cell both and stand in nobody's place; overlapping by half a cell they are a cell
## claimed twice. Until 2026-10-08 the measure counted the first too (168 cells on adra.xml, 148 of them Moria's pairs
## side by side and corner to corner; 14 since).
func off_grid() -> void:
	for half: bool in [false, true]:
		var xml_path: String = "user://map-report-grid-%d-%d.xml" % [OS.get_process_id(), int(half)]
		var overlay_path: String = "user://map-report-grid-%d-%d.json" % [OS.get_process_id(), int(half)]
		scratch.append_array([xml_path, overlay_path])
		var xml := FileAccess.open(xml_path, FileAccess.WRITE)
		xml.store_string('<map type="mmapper2xml" version="1.0.0">' + room("1", "Hall", Vector3i(0, 0, 0), "Testland", {"east": "2"})
			+ room("2", "Hall", Vector3i(1, 0, 0), "Testland", {"west": "1", "east": "3"}) + room("3", "Hall", Vector3i(4, 0, 0), "Testland", {"west": "2"}) + "</map>")
		xml.close()
		var file: Dictionary = OverlaySchema.empty()
		file["rooms"] = {"2": {"position": {"at": [1.5, 0]}}, "3": {"position": {"at": [2.0 if half else 2.5, 0]}}}
		check(AtomicFile.write_text(overlay_path, OverlayIO.layout(file)) == OK, "The off-grid overlay is written")
		var laid: Array[String] = [overlay_path]
		var loaded: Dictionary = MapReportTool.load_map(xml_path, MapSource.stack(laid))
		check(not loaded.has("error"), "The off-grid map loads: %s" % loaded.get("error", ""))
		if loaded.has("error"):
			continue
		var catalogue: MapCatalogue = loaded["catalogue"]
		var layout: MapLayout = catalogue.layout
		var shared: bool = false
		for cell: Vector3i in RoomPositions.covered_cells(layout, "2"):
			shared = shared or RoomPositions.covered_cells(layout, "3").has(cell)
		check(shared, "The two rooms are entered in one cell both (%s, %s)" % [layout.rect_of("2"), layout.rect_of("3")])
		var twice: Array = (MapMeasures.measure(catalogue, layout, loaded["overlay"])["claimed_twice"] as Array).filter(
			func(item: Dictionary) -> bool: return (item["reasons"] as Array).has(MapMeasures.TWO_ROOMS))
		if half:
			check(not twice.is_empty() and twice[0]["rooms"] == ["2", "3"], "Half a cell into each other: a cell claimed twice: %s" % [twice])
		else:
			check(twice.is_empty(), "Side by side off the grid: no cell claimed twice: %s" % [twice])

func stacks() -> void:
	var shipped: Array[String] = []
	shipped.assign(MapOverlay.DEFAULTS)
	var none_named: Array[String] = []
	check(MapSource.stack(none_named) == shipped, "No overlay: the shipped layers alone")
	var hand: String = MapSource.fixture("hobbiton_hand")
	var user: Array[String] = [hand]
	check(MapSource.stack(user) == shipped + user, "An overlay laid over them")
	var unnamed: Array[String] = [""]
	check(MapSource.stack(unnamed) == shipped, "and an empty path names none")
	var own: Array[String] = ["res://data/overlays/layout_hand.json"]
	# Every other shipped layer in its order (the relief layers were added since), spaces.json last.
	var spaces_last: Array[String] = shipped.duplicate()
	spaces_last.erase("res://data/overlays/layout_hand.json")
	spaces_last.append("res://data/overlays/layout_hand.json")
	check(spaces_last.size() == shipped.size() and spaces_last[0] == FoundLayer.PATH and spaces_last.has(OverlaySchema.RELIEF_CLIMBS_LAYER)
		and MapSource.stack(own) == spaces_last, "A shipped layer named is laid last, and once, as MapOverlay.stack() does")
	var both: Array[String] = ["user://a.json", "user://b.json"]
	check(MapSource.stack(both) == shipped + both, "Several, in order")
	check(MapSource.overlays(PackedStringArray(["--map=x", "--overlay=" + hand.trim_prefix("res://"), "--overlay=/tmp/o.json",
		"--overlay=" + hand])) == [hand, "/tmp/o.json"],
		"--overlay paths relative to the project are read as res://, each once")
	var fallback: Array[String] = ["fallback"]
	check(MapSource.overlays(PackedStringArray(["--map=x"]), fallback) == fallback, "and with none, the fallback")
	# The tests' own overlay is none: the shipped layers alone, and never the user's live file (the user's decision,
	# 2026-10-01; tests/map_source.gd, tests/overlay_source_smoke.gd). A capture is a tool and shows the world as the
	# user has it: only what it plans to load is read here, no file is opened.
	check(MapSource.OVERLAY == "" and MapSource.layers() == shipped and MapSource.layers(hand) == shipped + user,
		"The tests' own overlay is the shipped layers alone, or a fixture over them")
	var plain: Dictionary = HeadlessWorld.overlay_plan(PackedStringArray(["--map=x"]))
	check(MapSource.is_live(plain["load"]) and plain["load"] != MapSource.OVERLAY and (plain["adopt"] as Array).is_empty(),
		"The capture loads the user's own overlay by default, which is not the tests': " + str(plain["load"]))
	var none: Dictionary = HeadlessWorld.overlay_plan(PackedStringArray(["--shipped"]))
	check(none["load"] == "" and (none["layers"] as Array).is_empty() and (none["adopt"] as Array).is_empty(), "--shipped loads the shipped layers alone")
	var one: Dictionary = HeadlessWorld.overlay_plan(PackedStringArray(["--overlay=" + hand.trim_prefix("res://")]))
	check(one["load"] == hand and (one["adopt"] as Array).is_empty(), "One overlay is loaded as the game loads its own")
	var two: Dictionary = HeadlessWorld.overlay_plan(PackedStringArray(["--overlay=user://a.json", "--overlay=user://b.json"]))
	check(two["load"] == "" and two["adopt"] == shipped + both, "Several are taken up over the shipped layers after the load")

# --- The real map ------------------------------------------------------------------------------------

func real_map(map_path: String) -> void:
	var json_path: String = "user://map-report-real-%d.json" % OS.get_process_id()
	scratch.append(json_path)
	var made: Dictionary = MapReportTool.make(PackedStringArray(["--map=" + map_path, "--json", "--out=" + json_path]))
	check(not made.has("error"), "The tool runs on %s: %s" % [map_path.get_file(), made.get("error", "")])
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	check(parsed is Dictionary, "and its JSON parses")
	if not parsed is Dictionary:
		return
	var read: Dictionary = parsed
	var totals: Dictionary = read["totals"]
	print("Map report smoke: %s, shipped layers: %d jumps, %d holes, %d far rooms, %d split places, %d claimed twice, %d stale, %d spaces" % [
		map_path.get_file(), totals["jumps"], totals["holes"], totals["far_rooms"], totals["split_places"], totals["claimed_twice"],
		totals["stale"], totals["spaces"]])
	check(int(totals["rooms"]) == int(read["map_rooms"]) and int(totals["rooms"]) > 20000, "Every room is counted: %s" % totals["rooms"])
	check(int(totals["spaces"]) == int(read["spaces_laid_out"]) and int(totals["spaces"]) > 500, "and every space: %s" % totals["spaces"])
	check(int(totals["jumps"]) == (read["jumps"] as Array).size() and int(totals["jumps"]) > 0, "The jumps are listed as counted")
	var display: Dictionary = totals["spaces_by_display"]
	# A legend's home is a fourth way, its own display since d7412dcee (the user, 2026-10-18; MAPEDIT.71).
	check(int(display.get("miniature", 0)) + int(display.get("portal", 0)) + int(display.get("hidden", 0))
			+ int(display.get("legendhome", 0)) == int(totals["spaces"]),
		"Every space is drawn one of four ways (miniature, portal, hidden, legendhome): %s" % [display])
	var areas: int = 0
	for area: Variant in read["by_area"]:
		areas += int(read["by_area"][area]["rooms"])
	check(areas == int(totals["rooms"]), "The areas' rooms add up to every room")
	check(read["by_area"].has("the Shire"), "The Shire is one of the areas")
	var shire: Dictionary = MapReportTool.make(PackedStringArray(["--map=" + map_path, "--area=Shire", "--summary"]))
	check(not shire.has("error") and "areas: Shire" in str(shire.get("text", "")) and (shire["report"]["by_area"] as Dictionary).keys() == ["the Shire"],
		"The text for the Shire alone: %s" % shire.get("error", ""))
