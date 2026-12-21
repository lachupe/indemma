# tier: fast
extends "res://tests/test_support.gd"

# mlift and mput (FEAT.80, docs/tasks/archive/space-model/DESIGN.md 2.9) on a made-up map: a selection taken up with its
# arrangement and put down in another frame, every position rewritten there.
#
# The map is space_verbs_smoke's: a street 1-2-3-4 (y 0); a tunnel 10-11-12 north of it, entered from 2 north (into 10) and
# 3 north (into 11), a loft 20 over 11 and a loft 21 stacked over 10 by its way up; two rooms 30-31 south of 1 and 2; two
# rooms 40-41 south of 4.
#   - into the world at a cell: the rooms keep their places beside the first, written as world positions; undone, back;
#   - into a space (the tunnel, made by snew): the rooms join it at the cell given, written as their `local`, every room of
#     the tunnel staying where it stood;
#   - out of a space into the world, the rooms over them carried along (mcarry): the space keeps its other rooms where they
#     stood (where they stood its footprint stands: refused); the last rooms of a space put out dissolve it;
#   - mput front: in front of the tunnel's front Portal, in the frame it stands in, the arrangement kept;
#   - in the same frame, a move; a plan of mput on a copy keeps what is lifted;
#   - refused: nothing lifted, a taken cell (strict ops; the editor's are rough, clashes_smoke), a space unknown, the room a space is entered from
#     put into that space.
#
#   ./run.sh --headless --script tests/lift_put_smoke.gd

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
	into_the_world()
	into_a_space()
	out_of_a_space()
	last_rooms_dissolve()
	in_front_of_a_portal()
	same_frame_and_plan()
	refusals()
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Lift and put smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- A fresh map, overlay and ops (as space_verbs_smoke's) ---------------------------------------------------------------

func fresh() -> Dictionary:
	var map: MapCatalogue = made_up_catalogue(ROOMS)
	BakedFixture.bake_input(map)
	var edited: String = scratch_file({"schema": 3, "world": "mume", "rooms": {}, "spaces": {}})
	var overlay := MapOverlay.new()
	var files: Array[String] = [edited]
	check(OverlayMerge.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	var sel := EditSelection.new()
	sel.body = "2"
	sel.looked_at = "2"
	return {"map": map, "overlay": overlay, "ops": ops, "sel": sel}

func scratch_file(content: Dictionary) -> String:
	var path: String = "user://lift-put-%d-%d.json" % [OS.get_process_id(), scratch.size()]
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

## Runs `line`, which must be refused with `code`, writing nothing.
func refused(world: Dictionary, line: String, code: StringName, what: String) -> void:
	var result: GeometryOps.OpResult = (world["ops"] as GeometryOps).run(line, world["sel"])
	check(not result.ok and result.code == code and GeometryOps.diff_empty(result.diff), "%s is refused with %s: %s %s" % [what, code, result.code, result.message])

func relayout(world: Dictionary) -> void:
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	(world["ops"] as GeometryOps).laid_out_again(map.layout)

func select(world: Dictionary, rooms: Array) -> void:
	world["sel"] = (world["ops"] as GeometryOps).run("mselect " + " ".join(PackedStringArray(rooms.map(func(room: String) -> String: return "mume:%d" % (1000 + int(room))))),
		world["sel"]).selection

## A fresh world with the tunnel made a space by snew: [world, id].
func tunnel() -> Array:
	var world: Dictionary = fresh()
	select(world, TUNNEL)
	var made: GeometryOps.OpResult = step(world, "snew The Tunnel", "snew makes the tunnel a space")
	return [world, made.selection.space]

static func cells_of(layout: MapLayout, rooms: Array) -> Dictionary:
	var cells: Dictionary = {}
	for room: Variant in rooms:
		cells[str(room)] = RectIndex.authored_cell(layout, str(room))
	return cells

## Every room of `rooms` stands in `frame` where `before` has it.
func kept(layout: MapLayout, frame: StringName, before: Dictionary, rooms: Array, what: String) -> void:
	var now: Dictionary = cells_of(layout, rooms)
	for room: Variant in rooms:
		check(layout.space_of(str(room)) == frame and now[str(room)] == before[str(room)],
			"%s: %s stays in %s at %s (now %s in %s)" % [what, room, frame, before[str(room)], now[str(room)], layout.space_of(str(room))])

# --- The verbs --------------------------------------------------------------------------------------------------------

func into_the_world() -> void:
	var world: Dictionary = fresh()
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	select(world, ["30", "31"])
	var lifted: GeometryOps.OpResult = step(world, "mlift", "mlift takes the cellars up", false)
	check(GeometryOps.diff_empty(lifted.diff) and lifted.message.begins_with("Done: lifted"), "mlift writes nothing: %s" % lifted.message)
	var put: GeometryOps.OpResult = step(world, "mput 10 10 in world", "mput puts them down at 10, 10")
	check(RectIndex.authored_cell(map.layout, "30") == Vector3i(10, 10, 0) and RectIndex.authored_cell(map.layout, "31") == Vector3i(11, 10, 0),
		"the first at 10, 10, the second beside it as it stood: %s %s" % [RectIndex.authored_cell(map.layout, "30"), RectIndex.authored_cell(map.layout, "31")])
	check(overlay.room_entry("31").get("position", {}).get("at") == [11, 10, 0] and not (overlay.room_entry("31").get("position", {}) as Dictionary).has("frame"),
		"written as a world position: %s" % [overlay.room_entry("31")])
	check(",".join(PackedStringArray(put.selection.rooms)) == "30,31", "the rooms put down are selected: %s" % [put.selection.rooms])
	(world["ops"] as GeometryOps).write(put.diff, true)
	relayout(world)
	check(overlay.room_entry("30").is_empty() and RectIndex.authored_cell(map.layout, "30") == Vector3i(0, -1, 0), "undone, they stand where they stood")

func into_a_space() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	var before: Dictionary = cells_of(map.layout, TUNNEL)
	select(world, ["40", "41"])
	step(world, "mlift", "mlift takes the shed up", false)
	step(world, "mput 4 1 0 in The Tunnel", "mput puts the shed into the tunnel, named by its name")
	check(map.layout.space_of("40") == id and map.layout.space_of("41") == id, "the shed is in the tunnel: %s %s" % [map.layout.space_of("40"), map.layout.space_of("41")])
	check(RectIndex.authored_cell(map.layout, "40") == Vector3i(4, 1, 0) and RectIndex.authored_cell(map.layout, "41") == Vector3i(5, 1, 0),
		"standing at 4, 1 and 5, 1 of its frame: %s %s" % [RectIndex.authored_cell(map.layout, "40"), RectIndex.authored_cell(map.layout, "41")])
	var local: Dictionary = overlay.room_entry("41").get("local", {})
	check(local.get("space") == str(id) and local.get("at") == [5, 1, 0], "written as the room's local in the tunnel: %s" % [overlay.room_entry("41")])
	check("mume:1040" in (overlay.space_entry(str(id)).get("rooms", []) as Array), "named among the tunnel's rooms: %s" % [overlay.space_entry(str(id))])
	kept(map.layout, id, before, TUNNEL, "the shed put in")

func out_of_a_space() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	var overlay: MapOverlay = world["overlay"]
	var before: Dictionary = cells_of(map.layout, TUNNEL)
	select(world, ["11", "12"])
	var lifted: GeometryOps.OpResult = step(world, "mlift", "mlift takes 11 and 12 up, the loft 20 over 11 with them", false)
	check(lifted.message.contains("with 1 over and under"), "the loft goes along: %s" % lifted.message)
	# Where they stood the tunnel's own footprint stands in the world: refused as any taken cell.
	refused(world, "mput in world", &"footprint_taken", "mput in world onto the tunnel's footprint")
	step(world, "mput 2 5 in world", "mput 2 5 in world puts them out north of it")
	for room: String in ["11", "12", "20"]:
		var goes: Vector3i = before[room] + Vector3i(0, 4, 0)
		check(map.layout.space_of(room) == MapLayout.WORLD and RectIndex.authored_cell(map.layout, room) == goes,
			"%s is in the world at %s: %s in %s" % [room, goes, RectIndex.authored_cell(map.layout, room), map.layout.space_of(room)])
		check(not overlay.room_entry(room).has("local") and overlay.room_entry(room).get("position", {}).get("at") == [goes.x, goes.y, goes.z],
			"%s has a world position and no local left: %s" % [room, overlay.room_entry(room)])
	check(not map.layout.space(id).is_empty(), "the tunnel stays")
	kept(map.layout, id, before, ["10", "21"], "11, 12 and 20 put out")

func last_rooms_dissolve() -> void:
	var world: Dictionary = fresh()
	var map: MapCatalogue = world["map"]
	select(world, ["30", "31"])
	var id: StringName = step(world, "snew Cellars", "snew makes the cellars a space").selection.space
	step(world, "mlift", "mlift takes every room of the cellars up", false)
	step(world, "mput 10 10 in world", "mput puts them out into the world")
	check(map.layout.space(id).is_empty() and map.layout.space_of("30") == MapLayout.WORLD and RectIndex.authored_cell(map.layout, "31") == Vector3i(11, 10, 0),
		"the cellars' space is gone, its rooms in the world where put: %s" % [RectIndex.authored_cell(map.layout, "31")])

func in_front_of_a_portal() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	var id: StringName = made[1]
	var map: MapCatalogue = world["map"]
	select(world, ["40", "41"])
	step(world, "mlift", "mlift takes the shed up", false)
	var put: GeometryOps.OpResult = step(world, "mput front The Tunnel", "mput front puts the shed in front of the tunnel's front Portal")
	var a: Vector3i = RectIndex.authored_cell(map.layout, "40")
	var b: Vector3i = RectIndex.authored_cell(map.layout, "41")
	check(map.layout.space_of("40") == MapLayout.WORLD and b - a == Vector3i(1, 0, 0), "in the world, as they stood: %s %s" % [a, b])
	check(a.y < 0 and absi(a.x - 1) <= 2, "south of the Portal on 2 north, the side its way comes from, near it: %s (%s)" % [a, put.message])
	check(map.layout.front_way(id).get("room") == "2", "the tunnel is entered as before: %s" % [map.layout.front_way(id)])

func same_frame_and_plan() -> void:
	var world: Dictionary = fresh()
	var map: MapCatalogue = world["map"]
	var ops: GeometryOps = world["ops"]
	select(world, ["40", "41"])
	step(world, "mlift", "mlift takes the shed up", false)
	var planned: Dictionary = ops.plan(["mput 7 -3"], world["sel"])
	check(bool(planned["ok"]) and (world["overlay"] as MapOverlay).room_entry("40").is_empty(), "a plan of mput runs on a copy, what is lifted with it: %s" % [planned["steps"]])
	step(world, "mput 7 -3", "mput in the frame looked at moves them")
	check(RectIndex.authored_cell(map.layout, "40") == Vector3i(7, -3, 0) and RectIndex.authored_cell(map.layout, "41") == Vector3i(8, -3, 0),
		"moved as one: %s %s" % [RectIndex.authored_cell(map.layout, "40"), RectIndex.authored_cell(map.layout, "41")])

func refusals() -> void:
	var made: Array = tunnel()
	var world: Dictionary = made[0]
	refused(world, "mput 10 10", &"nothing_selected", "mput with nothing lifted")
	select(world, ["30", "31"])
	step(world, "mlift", "mlift takes the cellars up", false)
	refused(world, "mput 0 0 in world", &"cell_taken", "mput onto room 1")
	refused(world, "mput 10 10 in nowhere-at-all", &"no_such_space", "mput into a space unknown")
	refused(world, "mput 10", &"bad_args", "mput with one number")
	select(world, ["2"])
	step(world, "mlift", "mlift takes 2 up", false)
	refused(world, "mput 5 5 0 in space:the-tunnel", &"invalid_value", "mput of the room the tunnel is entered from into the tunnel")
