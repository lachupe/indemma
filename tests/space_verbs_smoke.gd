# tier: fast
extends "res://tests/test_support.gd"

# Every space verb of the editor on the space model (FEAT.83 step 6, docs/tasks/archive/space-model/DESIGN.md 2.9 and 4.3), run
# on a made-up map, each on a fresh space, under the user's rule (decision A): "If this member is only used once for
# initialization - ok. If it becomes reincarnation of the anchor under another name - not ok. This room should be
# possible to delete right after the space with it was created. Delete, remove, move - anything."
#
# The map: a street 1-2-3-4 (y 0); a tunnel 10-11-12 north of it, entered from 2 north (into 10) and 3 north (into 11),
# a loft 20 over 11 and a loft 21 stacked over 10 by its way up; two rooms 30-31 south of 1 and 2; two rooms 40-41 south
# of 4.
#   - snew: id minted from the name, the main way, the frame's numbers and the parent seeded once; the seed room 10
#     taken out (sremove), deleted from the map and moved (mset) right after, every other room staying where it stood;
#   - sadd of the room the main way leaves from: entered by another way, every room where it stood; mframe by name;
#   - the footprint verbs on the front Portal, absolute (sset, sincx, ssize, sface), which stays where it is put when the
#     main way changes;
#   - sname (the id stays), salias add|remove and the lookup by name or nickname (SpaceNames), a hand's first;
#   - ssquash and sinto (a window at the cell / in the host's front), each with its seed room taken out right after;
#   - sdraw, sreject / srestore / sreset over a layer under the file, sdoor gone;
#   - a save in overlay schema 4, read back to the same layout;
#   - FEAT.84: smerge (the cellars join the tunnel as they stood, the cellar space goes), ssplit (part of the tunnel leaves
#     as a space of its own, standing as it stood), each with the seed room taken out, deleted and moved right after; sfront
#     and sportal (list, select, restyle a Portal); the steps, sset and sface move and turn another way's Portal's model.
#
#   ./run.sh --headless --script tests/space_verbs_smoke.gd

var failed: bool = false
var scratch: Array[String] = []

const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "exits": {"east": "2", "south": "30"}},
	"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1", "east": "3", "north": "10", "south": "31"}},
	"3": {"cell": Vector3i(2, 0, 0), "exits": {"west": "2", "east": "4", "north": "11"}},
	"4": {"cell": Vector3i(3, 0, 0), "exits": {"west": "3", "south": "40"}},
	"10": {"cell": Vector3i(1, 1, 0), "terrain": "TUNNEL", "exits": {"south": "2", "east": "11", "up": "21"}},
	"11": {"cell": Vector3i(2, 1, 0), "terrain": "TUNNEL", "exits": {"south": "3", "west": "10", "east": "12", "up": "20"}},
	"12": {"cell": Vector3i(3, 1, 0), "terrain": "TUNNEL", "exits": {"west": "11"}},
	"20": {"cell": Vector3i(2, 1, 1), "terrain": "TUNNEL", "exits": {"down": "11"}},
	"21": {"cell": Vector3i(6, 1, 1), "terrain": "TUNNEL", "exits": {"down": "10"}},
	"30": {"cell": Vector3i(0, -1, 0), "name": "Cellar", "exits": {"north": "1", "east": "31"}},
	"31": {"cell": Vector3i(1, -1, 0), "name": "Back Cellar", "exits": {"north": "2", "west": "30"}},
	"40": {"cell": Vector3i(3, -1, 0), "name": "Shed", "exits": {"north": "4", "east": "41"}},
	"41": {"cell": Vector3i(4, -1, 0), "name": "Shed Loft", "exits": {"west": "40"}},
}
const TUNNEL: Array[String] = ["10", "11", "12", "20", "21"]

func run() -> void:
	made_space()
	seed_taken_out()
	seed_deleted()
	seed_moved()
	front_room_taken_in()
	portal_verbs()
	names_and_nicknames()
	squashed()
	grouped_rooms_leave_world_lines()
	drawn_and_turned_down()
	saved_in_schema_4()
	merged()
	split()
	split_seed_deleted()
	fronts_and_portals()
	shipped_round_trip()
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Space verbs smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- A fresh map, overlay and ops --------------------------------------------------------------------------------------

## A fresh map of `rooms`, an overlay of files of its own (`under` written first, a layer under the edited file) and the
## ops: {"map", "overlay", "ops", "sel", "file"}.
func fresh(rooms: Dictionary = ROOMS, under: Dictionary = {}) -> Dictionary:
	var map: MapCatalogue = made_up_catalogue(rooms)
	var files: Array[String] = []
	if not under.is_empty():
		files.append(scratch_file(under))
	var edited: String = scratch_file({"schema": 3, "world": "mume", "rooms": {}, "spaces": {}})
	files.append(edited)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	var sel := EditSelection.new()
	sel.body = "2"
	sel.looked_at = "2"
	return {"map": map, "overlay": overlay, "ops": ops, "sel": sel, "file": edited}

func scratch_file(content: Dictionary) -> String:
	var path: String = "user://space-verbs-%d-%d.json" % [OS.get_process_id(), scratch.size()]
	scratch.append(path)
	AtomicFile.write_text(path, JSON.stringify(content))
	return path

## Runs `line`, checks it does what `what` says (written where `writes`), writes it and lays the map out again.
func step(world: Dictionary, line: String, what: String, writes: bool = true) -> GeometryOps.OpResult:
	var ops: GeometryOps = world["ops"]
	var result: GeometryOps.OpResult = ops.run(line, world["sel"])
	check(result.ok and (not writes or not GeometryOps.diff_empty(result.diff)), "%s: %s" % [what, result.message])
	if result.ok:
		world["sel"] = result.selection
		ops.write(result.diff)
		relayout(world)
	return result

func relayout(world: Dictionary) -> void:
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	(world["ops"] as GeometryOps).laid_out_again(map.layout)

func select(world: Dictionary, rooms: Array) -> void:
	world["sel"] = (world["ops"] as GeometryOps).run("mselect " + " ".join(PackedStringArray(rooms.map(func(room: String) -> String: return "mume:%d" % (1000 + int(room))))),
		world["sel"]).selection

## A fresh world with the tunnel made a space by snew, the body in 2: [world, id].
func tunnel(rooms: Dictionary = ROOMS) -> Array:
	var world: Dictionary = fresh(rooms)
	select(world, TUNNEL)
	var made: GeometryOps.OpResult = step(world, "snew The Tunnel", "snew makes the tunnel a space")
	return [world, made.selection.space]

static func cells_of(layout: MapLayout, rooms: Array) -> Dictionary:
	var cells: Dictionary = {}
	for room: Variant in rooms:
		if layout.room_table.has(str(room)):
			cells[str(room)] = RectIndex.authored_cell(layout, str(room))
	return cells

## Every room of `rooms` stands in space `id` where `before` has it.
func kept(layout: MapLayout, id: StringName, before: Dictionary, rooms: Array, what: String) -> void:
	var now: Dictionary = cells_of(layout, rooms)
	for room: Variant in rooms:
		check(layout.space_of(str(room)) == id and now.get(str(room)) == before[str(room)],
			"%s: %s stays in %s at %s (now %s in %s)" % [what, room, id, before[str(room)], now.get(str(room)), layout.space_of(str(room))])

# --- snew, and its seed room right after --------------------------------------------------------------------------------

func made_space() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var entry: Dictionary = (world["overlay"] as MapOverlay).space_entry(str(id))
	check(id == &"space:the-tunnel" and entry.get("name") == "The Tunnel" and entry.get("family") == "space",
		"snew mints the id from the name, no room in it: %s %s" % [id, entry])
	check(map.layout.front_way(id).get("room") == "2" and map.layout.front_way(id).get("dir") == "north" and map.layout.front_way(id).get("to") == "10",
		"its main way is 2 north into 10, from the room the body stands in: %s" % [map.layout.front_way(id)])
	check(entry.get("frame") == {"base": [1, 1, 0]} and entry.get("parent") == "" and not entry.has("into"),
		"the frame's numbers and the parent are seeded once; the way names no room inside: %s" % [entry])
	var keys: Array[String] = []
	for portal: Dictionary in map.layout.portals_of(id):
		keys.append(str(portal["key"]))
	check(keys.has("2 north") and keys.has("3 north"), "its Portals are every way in: %s" % [keys])
	# Typed again, the same name takes the next id.
	select(world, ["30", "31"])
	var again: GeometryOps.OpResult = step(world, "snew The Tunnel", "snew of the same name")
	check(again.selection.space == &"space:the-tunnel-2", "a second space of the name takes the next id: %s" % again.selection.space)

func seed_taken_out() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var before: Dictionary = cells_of(map.layout, TUNNEL)
	select(world, ["10"])
	var out: GeometryOps.OpResult = step(world, "sremove", "sremove takes the seed room 10 out right after snew")
	check(not map.layout.space(id).is_empty() and map.layout.space_of("10") == MapLayout.WORLD, "the space stays, 10 back in the world")
	kept(map.layout, id, before, ["11", "12", "20", "21"], "10 taken out")
	check(map.layout.front_way(id).get("room") == "3", "it is entered by its other way, 3 north: %s" % [map.layout.front_way(id)])
	check(not GeometryOps.diff_empty(out.diff) and ((out.diff["spaces"][str(id)] as Dictionary)["after"] as Dictionary).get("frame") == {"base": [1, 1, 0]},
		"its frame's numbers stay as seeded")
	# mframe puts it back, the space named by its name.
	var back: GeometryOps.OpResult = step(world, "mframe The Tunnel", "mframe by the space's name puts 10 back")
	check(map.layout.space_of("10") == id, "10 is in the tunnel again: %s" % [back.diff])
	kept(map.layout, id, before, ["11", "12", "20"], "10 put back")
	check(step(world, "mframe world", "mframe world takes it out again").ok and map.layout.space_of("10") == MapLayout.WORLD, "and mframe world takes it out")

func seed_deleted() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var entry: Dictionary = (world["overlay"] as MapOverlay).space_entry(str(id))
	var before: Dictionary = cells_of((world["map"] as MapCatalogue).layout, TUNNEL)
	var rooms: Dictionary = ROOMS.duplicate(true)
	rooms.erase("10")
	for room: String in rooms:
		var exits: Dictionary = rooms[room]["exits"]
		for direction: String in exits.keys():
			if exits[direction] == "10":
				exits.erase(direction)
	var map: MapCatalogue = made_up_catalogue(rooms)
	LayoutSpaces.apply_spaces(map.layout, {str(id): entry}, null, {})
	check(not map.layout.space(id).is_empty(), "10 deleted from the map right after snew: the space stays: %s" % [map.layout.warnings])
	kept(map.layout, id, before, ["11", "12", "20"], "10 deleted from the map")

func seed_moved() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var before: Dictionary = cells_of(map.layout, TUNNEL)
	select(world, ["10"])
	step(world, "mset 1 4 0", "mset moves the seed room 10 right after snew")
	check(RectIndex.authored_cell(map.layout, "10") == Vector3i(1, 4, 0), "10 stands where it was put: %s" % RectIndex.authored_cell(map.layout, "10"))
	kept(map.layout, id, before, ["11", "12", "20"], "10 moved")

# --- sadd of the room the main way leaves from ------------------------------------------------------------------------

func front_room_taken_in() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var before: Dictionary = cells_of(map.layout, TUNNEL)
	select(world, ["2"])
	step(world, "sadd", "sadd takes in 2, the room the main way leaves from")
	check(map.layout.space_of("2") == id and str(map.layout.front_way(id).get("room", "")) in ["1", "3"],
		"2 is in it, and it is entered by another way: %s" % [map.layout.front_way(id)])
	kept(map.layout, id, before, TUNNEL, "2 taken in")

# --- The footprint verbs: the front Portal, absolute --------------------------------------------------------------------

func portal_verbs() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	(world["sel"] as EditSelection).space = id
	step(world, "sset 1 3", "sset puts the front Portal's middle on 1, 3")
	check(OverlayIO.same(SpaceSchema.front_said(overlay.space_entry(str(id))).get("at"), [1.0, 3.0]),
		"written absolute: %s" % [overlay.space_entry(str(id)).get("portals")])
	step(world, "sincx 1", "sincx steps it a cell east")
	step(world, "ssize 2 1", "ssize sizes it")
	step(world, "sface 90", "sface turns it")
	var front: Dictionary = map.layout.front_portal(id)
	check((front.get("at", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(2, 3)) and (front.get("size", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(2, 1))
		and is_equal_approx(float(front.get("facing", 0.0)), 90.0), "the front Portal stands at 2, 3, 2 by 1, facing 90: %s" % [front])
	# Its way's room taken out: the main way changes, the Portal stays where it was put.
	select(world, ["10"])
	step(world, "sremove", "sremove takes 10 out")
	front = map.layout.front_portal(id)
	check(map.layout.front_way(id).get("room") == "3" and (front.get("at", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(2, 3)),
		"entered by 3 north now, its Portal stays at 2, 3: %s" % [front])

# --- sname, salias, and the lookup -------------------------------------------------------------------------------------

func names_and_nicknames() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	(world["sel"] as EditSelection).space = id
	step(world, "sname The Troll Den", "sname renames it")
	check(not map.layout.space(id).is_empty() and map.layout.space(id).get("name") == "The Troll Den", "the id stays, the name changes")
	step(world, "salias add vellum", "salias add keeps a nickname")
	check(overlay.space_entry(str(id)).get("aliases") == ["vellum"], "in the hand's entry: %s" % [overlay.space_entry(str(id))])
	(world["sel"] as EditSelection).space = &""
	var found: GeometryOps.OpResult = (world["ops"] as GeometryOps).run("sselect Vellum", world["sel"])
	check(found.ok and found.selection.space == id, "sselect finds it by its nickname, any case: %s" % found.message)
	check(SpaceNames.find(map.layout, "the troll den") == [id] and SpaceNames.find(map.layout, "vell", true) == [id] and SpaceNames.label(map.layout, id) == "The Troll Den (vellum)",
		"the lookup finds it by name and by part of its nickname: %s" % [SpaceNames.find(map.layout, "vell", true)])
	# A hand's name or alias before a rule's name: a second space named Vellum by the rules (its hand entry names none).
	select(world, ["30", "31"])
	var other: StringName = step(world, "snew Vellum", "snew a second space called Vellum").selection.space
	(map.layout.frames.spaces[other]["hand"] as Dictionary).erase("name")
	check(SpaceNames.find(map.layout, "vellum") == [id, other], "the hand's nickname comes before the rules' name: %s" % [SpaceNames.find(map.layout, "vellum")])
	(world["sel"] as EditSelection).space = id
	step(world, "salias remove vellum", "salias remove takes it out")
	check(not overlay.space_entry(str(id)).has("aliases"), "and the entry has none")

# --- ssquash and sinto -------------------------------------------------------------------------------------------------

func squashed() -> void:
	var world: Dictionary = fresh()
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	select(world, ["30", "31"])
	var cellar: StringName = step(world, "ssquash", "ssquash makes a miniature of the cellars in 30's cell").selection.space
	var entry: Dictionary = overlay.space_entry(str(cellar))
	check(cellar == &"space:cellar" and entry.get("display") == "miniature" and OverlayIO.same(SpaceSchema.front_said(entry).get("at"), [0, -1])
		and map.layout.front_way(cellar).get("room") == "1" and SpaceRead.footprints(map.layout, MapLayout.WORLD).get(Vector3i(0, -1, 0), &"") == cellar,
		"its window is 30's cell, entered from 1 south: %s %s" % [entry, map.layout.front_way(cellar)])
	var before: Dictionary = cells_of(map.layout, ["31"])
	select(world, ["30"])
	step(world, "sremove", "sremove takes 30, the room its frame was seeded from, out right after")
	check(not map.layout.space(cellar).is_empty() and map.layout.front_way(cellar).get("room") == "2", "the space stays, entered by 2 south now")
	kept(map.layout, cellar, before, ["31"], "30 taken out of the squashed space")
	select(world, ["4", "40", "41"])
	var shed: StringName = step(world, "sinto", "sinto stands the shed rooms in 4's south front").selection.space
	var into: Dictionary = overlay.space_entry(str(shed))
	check(into.get("display") == "miniature" and OverlayIO.same(SpaceSchema.front_said(into).get("at"), [3.0, -0.25])
		and OverlayIO.same(SpaceSchema.front_said(into).get("size"), [1.0, 0.5]) and map.layout.front_way(shed).get("room") == "4"
		and map.layout.space_of("4") == MapLayout.WORLD and map.layout.space_of("40") == shed,
		"its window is 4's south half, entered from 4: %s %s" % [into, map.layout.front_way(shed)])
	before = cells_of(map.layout, ["41"])
	select(world, ["40"])
	step(world, "sremove", "sremove takes 40, the room its frame was seeded from, out right after")
	check(not map.layout.space(shed).is_empty(), "the space stays")
	kept(map.layout, shed, before, ["41"], "40 taken out of the shed")

func grouped_rooms_leave_world_lines() -> void:
	var rooms: Array[String] = ["30", "31"]
	for verb: String in ["snew The Cellars", "ssquash", "sinto", "sadd"]:
		var world: Dictionary = fresh()
		var overlay: MapOverlay = world["overlay"]
		var at: int = 5
		for room: String in rooms:
			select(world, [room])
			step(world, "mset %d -6 0" % at, "mset puts %s where a world line holds it" % room)
			step(world, "msize 0.5 0.5", "msize sizes %s in the world" % room)
			check(overlay.room_entry(room).has("position") and overlay.room_entry(room).has("size"), "%s holds a world position and size line before %s" % [room, verb])
			at += 1
		var group: Array = rooms.duplicate()
		if verb == "sinto":
			group.push_front("2")
		if verb == "sadd":
			select(world, ["10"])
			var home: StringName = step(world, "snew The Tunnel", "snew makes a space to add to").selection.space
			world["sel"] = (world["ops"] as GeometryOps).run("sselect %s" % home, world["sel"]).selection
		select(world, group)
		var before: Dictionary[String, Dictionary] = {}
		for room: String in rooms:
			before[room] = overlay.room_entry(room)
		var grouped: GeometryOps.OpResult = step(world, verb, "%s groups them" % verb)
		for room: String in rooms:
			var entry: Dictionary = overlay.room_entry(room)
			check(not entry.has("position") and not entry.has("size"), "%s leaves no position or size line made in the world for %s: %s" % [verb, room, entry])
		var layout: MapLayout = (world["map"] as MapCatalogue).layout
		check(layout.places.stale.is_empty(), "%s leaves no stale hand line: %s" % [verb, layout.places.stale])
		(world["ops"] as GeometryOps).write(grouped.diff, true)
		for room: String in rooms:
			check(OverlayIO.same(overlay.room_entry(room), before[room]), "undoing %s gives %s its whole entry back: %s" % [verb, room, overlay.room_entry(room)])

# --- sdraw, sreject, srestore, sreset, sdoor ---------------------------------------------------------------------------

func drawn_and_turned_down() -> void:
	# The tunnel made, its entry written into a layer under a fresh edited file.
	var made: Array = tunnel()
	var id: StringName = made[1]
	var said: Dictionary = OverlayIO.saved((made[0] as Dictionary)["overlay"])["file"]
	var world: Dictionary = fresh(ROOMS, said)
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	check(not map.layout.space(id).is_empty() and map.layout.front_way(id).get("room") == "2", "the tunnel read from schema 4 under the file: %s" % [map.layout.warnings])
	(world["sel"] as EditSelection).space = id
	for pair: Array in [["sdraw miniature", "miniature"], ["sdraw hidden", "hidden"], ["sdraw legendhome", "legendhome"], ["sdraw instance", "portal"]]:
		step(world, str(pair[0]), str(pair[0]))
		check(map.layout.space(id).get("display") == pair[1], "%s draws it so: %s" % [pair[0], map.layout.space(id).get("display")])
	step(world, "sdraw auto", "sdraw auto")
	step(world, "sreject", "sreject turns a layer's space down")
	check(map.layout.space(id).is_empty() and overlay.space_entry(str(id)).get("state") == "rejected", "turned down")
	step(world, "srestore", "srestore takes it back")
	check(not map.layout.space(id).is_empty(), "and it is laid out again")
	step(world, "sname The Other Tunnel", "sname over the layer's name")
	step(world, "sreset", "sreset drops the file's changes")
	check(OverlayIO.same(overlay.space_entry(str(id)), overlay.space_under(str(id))), "the layer's entry alone")
	var gone: GeometryOps.OpResult = (world["ops"] as GeometryOps).run("sdoor mume:1003", world["sel"])
	check(not gone.ok and "FEAT.84" in gone.message, "sdoor is gone, and says what replaces it: %s" % gone.message)

# --- smerge and ssplit (FEAT.84) ----------------------------------------------------------------------------------------

func merged() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	select(world, ["30", "31"])
	var cellar: StringName = step(world, "snew Cellar", "snew makes the cellars a space").selection.space
	var before: Dictionary = cells_of(map.layout, TUNNEL + ["30", "31"])
	var itself: GeometryOps.OpResult = (world["ops"] as GeometryOps).run("smerge %s %s" % [id, id], world["sel"])
	check(not itself.ok, "smerge refuses a space into itself: %s" % itself.message)
	step(world, "smerge %s %s" % [id, cellar], "smerge takes the cellars into the tunnel")
	check(map.layout.space(cellar).is_empty() and overlay.space_entry(str(cellar)).is_empty(), "the cellar space goes, its hand's line with it")
	kept(map.layout, id, before, TUNNEL + ["30", "31"], "the cellars merged into the tunnel")
	var keys: Array[String] = []
	for portal: Dictionary in map.layout.portals_of(id):
		keys.append(str(portal["key"]))
	check(keys.has("1 south") and keys.has("2 south") and keys.has("2 north"), "the cellar's ways in are the tunnel's Portals now: %s" % [keys])
	# The tunnel's seed room 10, right after: taken out, every other room where it stood.
	select(world, ["10"])
	step(world, "sremove", "sremove takes the seed room 10 out right after smerge")
	kept(map.layout, id, before, ["11", "12", "20", "30", "31"], "10 taken out after smerge")
	# smerge B with A selected, by name.
	select(world, ["40", "41"])
	var shed: StringName = step(world, "snew Shed", "snew makes the shed a space").selection.space
	(world["sel"] as EditSelection).space = id
	step(world, "smerge Shed", "smerge Shed takes the shed into the tunnel selected")
	check(map.layout.space(shed).is_empty() and map.layout.space_of("40") == id and map.layout.space_of("41") == id, "the shed's rooms are the tunnel's")

func split() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var before: Dictionary = cells_of(map.layout, TUNNEL)
	select(world, TUNNEL)
	var whole: GeometryOps.OpResult = (world["ops"] as GeometryOps).run("ssplit", world["sel"])
	check(not whole.ok, "ssplit refuses every room of the space: %s" % whole.message)
	# The tunnel's display is the rule's, which may change once rooms leave it: the new space takes it as it was.
	var display: String = str(map.layout.space(id).get("display", ""))
	select(world, ["11", "12", "20"])
	var deep: StringName = step(world, "ssplit Deep End", "ssplit takes 11, 12 and 20 out as a space of their own").selection.space
	var entry: Dictionary = (world["overlay"] as MapOverlay).space_entry(str(deep))
	check(deep == &"space:deep-end" and entry.get("family") == "space" and map.layout.space(deep).get("display") == display,
		"a new space of the same family and display, its id from its name: %s %s" % [deep, entry])
	kept(map.layout, deep, before, ["11", "12", "20"], "split off")
	kept(map.layout, id, before, ["10", "21"], "left in the tunnel")
	check(map.layout.front_way(deep).get("room") == "3" and map.layout.front_way(deep).get("to") == "11" and not map.layout.portal(deep, "10 east").is_empty(),
		"entered by 3 north into 11, and from the tunnel's 10 east: %s %s" % [map.layout.front_way(deep), map.layout.portals_of(deep)])
	# Its seed room 11, right after: moved (20 over it not carried along, mcarry off), then taken out, every other room
	# where it stood.
	step(world, "mcarry off", "mcarry off", false)
	select(world, ["11"])
	step(world, "mset 2 5 0", "mset moves the seed room 11 right after ssplit")
	kept(map.layout, deep, before, ["12", "20"], "11 moved after ssplit")
	step(world, "sremove", "sremove takes the seed room 11 out right after")
	check(not map.layout.space(deep).is_empty() and map.layout.space_of("11") != deep, "the space stays, 11 out of it")
	kept(map.layout, deep, before, ["12", "20"], "11 taken out after ssplit")

## The split space's seed room deleted from the map right after: what the overlay says, laid out on a map without it.
func split_seed_deleted() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var overlay: MapOverlay = world["overlay"]
	var before: Dictionary = cells_of((world["map"] as MapCatalogue).layout, TUNNEL)
	select(world, ["11", "12", "20"])
	var deep: StringName = step(world, "ssplit Deep End", "ssplit before 11 is deleted").selection.space
	var rooms: Dictionary = ROOMS.duplicate(true)
	rooms.erase("11")
	for room: String in rooms:
		var exits: Dictionary = rooms[room]["exits"]
		for direction: String in exits.keys():
			if exits[direction] == "11":
				exits.erase(direction)
	var map: MapCatalogue = made_up_catalogue(rooms)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	check(not map.layout.space(deep).is_empty(), "11 deleted from the map right after ssplit: the space stays: %s" % [map.layout.warnings])
	kept(map.layout, deep, before, ["12"], "11 deleted from the map after ssplit")

# --- sfront and sportal (FEAT.84) --------------------------------------------------------------------------------------

func fronts_and_portals() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	var ops: GeometryOps = world["ops"]
	(world["sel"] as EditSelection).space = id
	var listed: GeometryOps.OpResult = ops.run("sportal", world["sel"])
	check(listed.ok and listed.message.count("\n") == 2 and "front: " in listed.message, "sportal lists both Portals, the front first: %s" % listed.message)
	step(world, "sset 1 3", "sset places the front Portal by hand")
	var picked: GeometryOps.OpResult = step(world, "sportal mume:1003 north", "sportal selects the Portal at 3 north", false)
	check(picked.selection.portal == "3 north", "it is selected: %s" % picked.selection.portal)
	# Another way's Portal moved and turned (FEAT.84 after FEAT.83 step 8): its model where the hand puts it, its look kept.
	var look_before: Dictionary = map.layout.portal(id, "3 north")
	check(str(look_before.get("look", "")) == "model", "the way 3 north is drawn as a model: %s" % [look_before])
	step(world, "sset 4 4", "sset moves another way's Portal")
	var placed: Dictionary = map.layout.portal(id, "3 north")
	var entrance: Dictionary = SpaceSchema.portal_said(overlay.space_entry(str(id)), "mume:1003 north")
	check((placed.get("at", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(4, 4)) and placed.get("hand_at") == Vector2(4, 4) and placed.get("look") == "model"
		and placed.get("icon") == look_before.get("icon") and OverlayIO.same(entrance.get("at"), [4.0, 4.0]) and not entrance.has("look"),
		"its model stands at 4, 4, the rules' look kept, the hand's Portal there a placed one: %s %s" % [placed, entrance])
	step(world, "sdecx", "a step moves it a cell west")
	check((map.layout.portal(id, "3 north").get("at", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(3, 4)), "to 3, 4: %s" % [map.layout.portal(id, "3 north").get("at")])
	step(world, "sface 90", "sface turns it")
	check(is_equal_approx(float(map.layout.portal(id, "3 north").get("facing", 0.0)), 90.0), "it faces 90: %s" % [map.layout.portal(id, "3 north")])
	var stands: Dictionary = LocalSpaceRoot.side_door_stand(map, overlay, map.layout.portal(id, "3 north"))
	check(is_equal_approx(float(stands["facing"]), 90.0) and (stands["at"] as Vector2).is_equal_approx((Vector2(3, 4) - map.layout.centre_of("3")) * Grid.SIZE),
		"and is drawn there, so turned: %s" % [stands])
	var sized: GeometryOps.OpResult = ops.run("ssize 2 2", world["sel"])
	check(not sized.ok and sized.code == &"invalid_value" and "sportal" in sized.message, "ssize refuses another way's Portal, naming sportal size: %s" % sized.message)
	var kept: Dictionary = SpaceSchema.portal_said(overlay.space_entry(str(id)), "mume:1003 north")
	var ways: Array = SpaceSchema.said_ways(overlay.space_entry(str(id)))
	check(OverlayIO.same(kept.get("at"), [3.0, 4.0]) and is_equal_approx(float(kept.get("facing", 0.0)), 90.0) and not kept.has("look")
		and not ways.is_empty() and OverlaySchema.entrance_display(ways[0]) == "rule",
		"the space's Portal there keeps the place and the bearing, no look of its own (the rules' model, placed): %s / %s" % [kept, ways])
	var missing: GeometryOps.OpResult = ops.run("sfront mume:1001 east", world["sel"])
	check(not missing.ok and "2 north" in missing.message, "sfront refuses a way that is no Portal, naming them: %s" % missing.message)
	step(world, "sfront mume:1003 north", "sfront makes 3 north the front")
	var front: Dictionary = map.layout.front_portal(id)
	var ruled: String = str(map.layout.portal(id, "2 north").get("look", ""))
	check(map.layout.front_way(id).get("room") == "3" and str(front.get("key", "")) == "3 north" and (front.get("at", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(1, 3)),
		"entered by 3 north first, its Portal where the hand put it, 1, 3: %s" % [front])
	step(world, "sset 1 2", "with the front selected, sset moves it")
	step(world, "sportal north look none", "sportal of the way from the room looked at, 2, its look none")
	step(world, "sportal mume:1002 north look model", "sportal draws 2 north as a model")
	step(world, "sportal mume:1002 north icon cave", "and a cave")
	var side: Dictionary = map.layout.portal(id, "2 north")
	var said: Dictionary = SpaceSchema.portal_said(overlay.space_entry(str(id)), "mume:1002 north")
	check(side.get("look") == "model" and side.get("icon") == "cave" and said.get("look") == "model" and said.get("icon") == "cave",
		"the way's Portal is a cave model, the space's Portal there says so: %s %s" % [side, said])
	# A hand's room place of the way ("exit:north" with `at`, FIX.555, 5706 west) is the Portal's hand_front: its `along` is the
	# bake's seat along the side (bake/planes/mouth_land.py) and the game stands the model there, on the side, facing the room square.
	var unplaced: Dictionary = (overlay.data["rooms"] as Dictionary).get("2", {}).duplicate(true)
	overlay.set_room_entry("2", unplaced.merged({"place": {"exit:north": {"at": [3.0, 5.25]}}}))
	relayout(world)
	var hand_placed: Dictionary = map.layout.portal(id, "2 north")
	check(hand_placed.get("hand_front") is Dictionary and is_equal_approx(float((hand_placed["hand_front"] as Dictionary).get("along", NAN)), 3.0),
		"a hand's room place of the way is its Portal's front along the side: %s" % [hand_placed])
	var stood: Dictionary = LocalSpaceRoot.side_door_stand(map, overlay, hand_placed)
	var north: int = MapLayout.HORIZONTAL.find("north")
	check(not stood.is_empty() and is_equal_approx((stood["at"] as Vector2).x, 3.0)
		and is_equal_approx(float(stood["facing"]), MapLayout.BEARINGS[(north + 2) % 4]) and bool(stood["hand"]),
		"the model stands there on the side, facing the room square: %s" % [stood])
	overlay.set_room_entry("2", unplaced)
	relayout(world)
	check(not map.layout.portal(id, "2 north").has("hand_front"), "no room place, no hand front: %s" % [map.layout.portal(id, "2 north")])
	# A body come out by a way whose model a hand sized stands before that model's door, never inside it (MAPEDIT.1112): its
	# model's near face is half of `sized` from its middle (side_door_stand()), the body that and more from it, toward the room.
	step(world, "sportal mume:1002 north size 8", "sportal sizes the way's model")
	var sized_way: Dictionary = map.layout.side_portal("2", MapLayout.HORIZONTAL.find("north"))
	check(sized_way.has("sized"), "the way's model is sized: %s" % [sized_way])
	if sized_way.has("sized"):
		var model_at: Vector2 = LocalSpaceRoot.side_door_stand(map, overlay, sized_way)["at"]
		var body: Vector3 = LocalSpaceRoot.side_door_front(map, overlay, "2", MapLayout.HORIZONTAL.find("north"), 1.0)
		var near_face: float = model_at.y - float(sized_way["sized"]) * 0.5
		check(-body.z <= near_face - 0.99, "the body stands before the sized model (%s north of the middle, its face at %s)" % [-body.z, near_face])
	step(world, "sportal mume:1002 north reset", "sportal reset drops what the hand said")
	check(SpaceSchema.portal_said(overlay.space_entry(str(id)), "mume:1002 north").is_empty() and map.layout.portal(id, "2 north").get("look") == ruled,
		"drawn as the rules say again: %s" % ruled)
	step(world, "sportal mume:1003 north look none", "the front Portal's look none")
	check(map.layout.front_portal(id).get("look") == "none" and SpaceSchema.front_said(overlay.space_entry(str(id))).get("look") == "none", "nothing drawn at the main way")

# --- Saved in schema 4 --------------------------------------------------------------------------------------------------

func saved_in_schema_4() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	(world["sel"] as EditSelection).space = id
	step(world, "sset 1 3", "sset places the front Portal")
	step(world, "salias add the hole", "salias")
	select(world, ["10"])
	step(world, "sremove", "sremove 10")
	select(world, ["30", "31"])
	step(world, "ssquash", "ssquash")
	var before: Dictionary = cells_of(map.layout, TUNNEL + ["30", "31"])
	var front: Dictionary = map.layout.front_portal(id)
	check(OverlayIO.save_file(world["overlay"], world["file"]) == OK, "the edited file saves")
	var file: Variant = JSON.parse_string(FileAccess.get_file_as_string(world["file"]))
	var space: Dictionary = (file as Dictionary).get("spaces", {}).get(str(id), {}) if file is Dictionary else {}
	check(file is Dictionary and int(file.get("schema", 0)) == OverlaySchema.SCHEMA and not space.has("anchor") and not space.has("footprint")
		and space.get("front") == "mume:1002 north" and OverlayIO.same(((space.get("portals", {}) as Dictionary).get("mume:1002 north", {}) as Dictionary).get("at"), [1.0, 3.0])
		and space.get("aliases") == ["the hole"],
		"in overlay schema 4: its main way as front, the Portal absolute, no anchor: %s" % [space])
	var pinned: Dictionary = ((file as Dictionary).get("rooms", {}) as Dictionary).get("mume:1021", {}) if file is Dictionary else {}
	check((pinned.get("local", {}) as Dictionary).get("space") == str(id) and not pinned.has("position"), "a pinned room's place in its space is its `local`: %s" % [pinned])
	var reread := MapOverlay.new()
	var again: MapCatalogue = made_up_catalogue(ROOMS)
	check(OverlayMerge.load_files(reread, [world["file"]], again), reread.error)
	LayoutSpaces.apply_spaces(again.layout, reread.spaces(), null, OverlayPositions.room_positions(reread))
	check(cells_of(again.layout, TUNNEL + ["30", "31"]) == before and (again.layout.front_portal(id).get("at", Vector2.ZERO) as Vector2).is_equal_approx(front["at"]),
		"read back, the map is laid out as before: %s against %s" % [cells_of(again.layout, TUNNEL + ["30", "31"]), before])
	# Saved again it says the same (a number read back is a float, written 1.0 where it was 1).
	var resaved: String = OverlayIO.layout(OverlayIO.saved(reread)["file"])
	check(OverlayIO.same(JSON.parse_string(resaved), file), "and saved again, the file says the same:\n%s" % resaved)
	var twice: MapOverlay = MapOverlay.new()
	AtomicFile.write_text(world["file"], resaved)
	check(OverlayMerge.load_files(twice, [world["file"]], again), twice.error)
	check(OverlayIO.layout(OverlayIO.saved(twice)["file"]) == resaved, "and from then on byte for byte")

# --- The shipped hand layer, read and saved (with --map= only) ----------------------------------------------------------

## The shipped layers laid out with data/overlays/layout_hand.json as the file being edited, saved again with no step:
## the file it writes is the shipped file, byte for byte (FEAT.83 step 6: the hand layer is saved over again).
func shipped_round_trip() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		print("  the shipped hand layer's round trip: skipped, no --map")
		return
	var layers: Array[String] = []
	for path: String in MapOverlay.DEFAULTS:
		if path != MapOverlay.SPACES:
			layers.append(path)
	layers.append(MapOverlay.SPACES)
	var options := LayoutPipeline.Options.new()
	options.edited_path = MapOverlay.SPACES
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, options)
	check(result.error.is_empty(), "the shipped layers load: %s" % result.error)
	if not result.error.is_empty():
		return
	var written: Dictionary = OverlayIO.saved(result.overlay)
	check(str(written["problem"]).is_empty(), "the shipped hand layer converts to schema 4: %s" % written["problem"])
	var copy: String = "user://space-verbs-layout-hand-%d.json" % OS.get_process_id()
	scratch.append(copy)
	AtomicFile.write_text(copy, OverlayIO.layout(written["file"]))
	# Read back in its place, every layer merged: each space and each room says what it said (a number by value).
	var again := MapOverlay.new()
	var layers_again: Array[String] = layers.duplicate()
	layers_again[layers_again.size() - 1] = copy
	check(OverlayMerge.load_files(again, layers_again, result.catalogue), again.error)
	var differing: PackedStringArray = []
	var shown: PackedStringArray = []
	var ids: Dictionary = {}
	for id: Variant in result.overlay.spaces().keys() + again.spaces().keys():
		ids[str(id)] = true
	for id: String in ids:
		# A space turned down lays nothing out: its schema-3 leftovers (Hobbiton's old anchor and footprint) are written as
		# schema 4 and read back as such, the same nothing.
		var down: bool = str(result.overlay.space_entry(id).get("state", "")) == "rejected" and str(again.space_entry(id).get("state", "")) == "rejected"
		if not down and not OverlayIO.same(result.overlay.space_entry(id), again.space_entry(id)):
			differing.append("spaces/" + id)
			if shown.size() < 4:
				shown.append("spaces/%s\n  read back %s\n  shipped   %s" % [id, JSON.stringify(again.space_entry(id)).left(300), JSON.stringify(result.overlay.space_entry(id)).left(300)])
	var rooms: Dictionary = {}
	for room: Variant in (result.overlay.data.get("rooms", {}) as Dictionary).keys() + (again.data.get("rooms", {}) as Dictionary).keys():
		rooms[str(room)] = true
	for room: String in rooms:
		if not OverlayIO.same(result.overlay.room_entry(room), again.room_entry(room)):
			differing.append("rooms/" + room)
			if shown.size() < 8:
				shown.append("rooms/%s\n  read back %s\n  shipped   %s" % [room, JSON.stringify(again.room_entry(room)).left(300), JSON.stringify(result.overlay.room_entry(room)).left(300)])
	check(differing.is_empty(), "the shipped hand layer saved over and read back says what it said, %d spaces and %d rooms: %d differ %s\n%s" % [
		ids.size(), rooms.size(), differing.size(), differing, "\n".join(shown)])
