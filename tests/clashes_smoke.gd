# tier: fast
extends "res://tests/test_support.gd"

# Clashes (FEAT.78, OpsClashes; CONTEXT.md "Clash") on a made-up map: the editor's rough moves may stand a room on
# another, and every clash is shown, listed and resolved.
#
# The map is lift_put_smoke's: a street 1-2-3-4 (y 0); a tunnel 10-11-12 north of it, entered from 2 north (into 10) and
# 3 north (into 11), a loft 20 over 11 and a loft 21 stacked over 10 by its way up; two rooms 30-31 south of 1 and 2; two
# rooms 40-41 south of 4.
#   - strict (the shell's scripts): a move onto a room is refused, cell_taken, as before;
#   - rough (the editor's, GeometryOps.rough): mset, msize and mput stand a room on another; mclashes lists the clash, the
#     room that stood there first; a space's footprint still refuses (footprint_taken);
#   - msqueeze runs mpack on the rooms of a clash, in the rectangle of the room that stood there, and none is left;
#     the macros are never rough: mpack is refused where a room not among them stands in the rectangle;
#   - a plan's copy of the ops is as rough as they are; tools/geo.gd clashes is refused
#     while one stands and done with none.
#
#   ./run.sh --headless --script tests/clashes_smoke.gd

const GeoTool = preload("res://tools/geo_tool.gd")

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
	strict_and_rough()
	squeeze()
	sized_and_put()
	macros_never_rough()
	footprints_still_refuse()
	editor_and_shell()
	pier_over_its_water()
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Clashes smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- A fresh map, overlay and ops (as lift_put_smoke's) --------------------------------------------------------------

func fresh(rough: bool, rooms: Dictionary = ROOMS) -> Dictionary:
	var map: MapCatalogue = made_up_catalogue(rooms)
	var edited: String = scratch_file({"schema": 3, "world": "mume", "rooms": {}, "spaces": {}})
	var overlay := MapOverlay.new()
	var files: Array[String] = [edited]
	check(OverlayMerge.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	ops.rough = rough
	var sel := EditSelection.new()
	sel.body = "2"
	sel.looked_at = "2"
	return {"map": map, "overlay": overlay, "ops": ops, "sel": sel, "edited": edited}

func scratch_file(content: Dictionary) -> String:
	var path: String = "user://clashes-%d-%d.json" % [OS.get_process_id(), scratch.size()]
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

## The clashes as "a b" pairs, the room kept first, joined by commas.
static func pairs(ops: GeometryOps) -> String:
	var found: PackedStringArray = []
	for clash: Dictionary in OpsClashes.find(ops):
		found.append(" ".join(PackedStringArray(clash["rooms"])))
	return ",".join(found)

# --- The checks -------------------------------------------------------------------------------------------------------

func strict_and_rough() -> void:
	var strict: Dictionary = fresh(false)
	select(strict, ["31"])
	refused(strict, "mset 0 0", &"cell_taken", "a strict move onto room 1")
	check(pairs(strict["ops"]).is_empty(), "the map's own rooms make no clash: %s" % pairs(strict["ops"]))
	var world: Dictionary = fresh(true)
	var ops: GeometryOps = world["ops"]
	select(world, ["31"])
	step(world, "mset 0 0", "a rough move stands 31 on room 1")
	check(RectIndex.authored_cell((world["map"] as MapCatalogue).layout, "31") == Vector3i(0, 0, 0), "31 stands at 0, 0 with room 1")
	check(pairs(ops) == "1 31", "one clash, room 1 (where it stood) first: %s" % pairs(ops))
	var listed: GeometryOps.OpResult = ops.run("mclashes", world["sel"])
	check(listed.ok and listed.message.begins_with("1 clash,") and "1. " in listed.message and "(31)" in listed.message and "the world" in listed.message,
		"mclashes lists it, numbered: %s" % listed.message)
	refused(world, "mclashes 2", &"bad_args", "mclashes with a word")
	# Pending, not laid out yet: a step's clash is seen before the layout takes it up.
	var pending: GeometryOps.OpResult = ops.run("mincx", world["sel"])
	check(pending.ok, "31 steps east onto room 2: %s" % pending.message)
	ops.write(pending.diff)
	check(pairs(ops) == "2 31", "the clash is read from the step not laid out yet: %s" % pairs(ops))
	relayout(world)
	check(pairs(ops) == "2 31", "and from the layout once it is: %s" % pairs(ops))

func squeeze() -> void:
	var world: Dictionary = fresh(true)
	var ops: GeometryOps = world["ops"]
	refused(world, "msqueeze 0", &"bad_args", "msqueeze 0")
	refused(world, "msqueeze two", &"bad_args", "msqueeze with a word")
	var none: GeometryOps.OpResult = ops.run("msqueeze", world["sel"])
	check(none.ok and GeometryOps.diff_empty(none.diff) and none.message.begins_with("No clashes"), "msqueeze with no clash says so: %s" % none.message)
	select(world, ["31"])
	step(world, "mset 0 0", "31 onto room 1")
	refused(world, "msqueeze 2", &"invalid_value", "msqueeze of a clash not there")
	var squeezed: GeometryOps.OpResult = step(world, "msqueeze", "msqueeze packs 1 and 31 in room 1's rectangle")
	check("Pack" in squeezed.message, "as mpack does: %s" % squeezed.message)
	check(pairs(ops).is_empty(), "no clash is left: %s" % pairs(ops))
	var one: Rect2 = ops.rect_now("1")
	var other: Rect2 = ops.rect_now("31")
	check(one.is_equal_approx(Rect2(-0.5, -0.5, 0.5, 1.0)) and other.is_equal_approx(Rect2(0.0, -0.5, 0.5, 1.0)),
		"room 1 keeps the west half of its cell, 31 the east: %s %s" % [one, other])
	var macro: Dictionary = (world["overlay"] as MapOverlay).room_entry("31").get("size", {})
	check(str(macro.get("origin", "")) == "macro" and str(macro.get("evidence", "")).begins_with("mpack "), "written as mpack writes: %s" % [macro])

func sized_and_put() -> void:
	var world: Dictionary = fresh(true)
	var ops: GeometryOps = world["ops"]
	select(world, ["1"])
	step(world, "msize 2 1", "a rough msize grows room 1 east over room 2")
	check(pairs(ops) == "2 1", "room 2 stood there, so it is kept first: %s" % pairs(ops))
	select(world, ["40", "41"])
	step(world, "mlift", "mlift takes the shed up", false)
	step(world, "mput 3 0 in world", "a rough mput drops the shed on room 4 and beside it")
	check(pairs(ops) in ["2 1,4 40", "4 40,2 1"], "the drop's clash is listed beside the other: %s" % pairs(ops))
	var listed: GeometryOps.OpResult = ops.run("mclashes", world["sel"])
	check(listed.message.begins_with("2 clashes,") and "2. " in listed.message, "mclashes numbers both: %s" % listed.message)
	var sel: EditSelection = world["sel"]
	sel.rooms = []
	sel.looked_at = "4"
	step(world, "msqueeze", "msqueeze takes the clash of the room looked at")
	check(pairs(ops) == "2 1", "only that one went: %s" % pairs(ops))

func macros_never_rough() -> void:
	var world: Dictionary = fresh(true)
	select(world, ["1"])
	step(world, "msize 2 1", "room 1 over room 2")
	refused(world, "mpack mume:1001 mume:1030", &"cell_taken", "mpack into a rectangle room 2 stands in, rough or not")
	check((world["ops"] as GeometryOps).copy_on((world["overlay"] as MapOverlay).snapshot()).rough, "a plan's copy of the ops is as rough")

func footprints_still_refuse() -> void:
	var world: Dictionary = fresh(true)
	var ops: GeometryOps = world["ops"]
	select(world, TUNNEL)
	var made: GeometryOps.OpResult = step(world, "snew The Tunnel", "snew makes the tunnel a space")
	# Where the tunnel's rooms stood its footprint stands (lift_put_smoke's out_of_a_space).
	var claimed: StringName = OpsOccupancy.claim_now(ops, MapLayout.WORLD, Vector3i(2, 1, 0))
	check(claimed == made.selection.space, "the tunnel's footprint takes 2, 1 of the world: %s" % claimed)
	select(world, ["41"])
	refused(world, "mset 2 1", &"footprint_taken", "a rough move onto the tunnel's footprint")

func editor_and_shell() -> void:
	var world: Dictionary = fresh(true)
	var tool := GeoTool.new()
	tool.use_world(world["map"], world["overlay"], world["edited"])
	var clean: Dictionary = tool.run(PackedStringArray(["clashes"]), PackedStringArray())
	check(int(clean["code"]) == GeoTool.DONE and "No clashes" in str(clean["out"]), "geo clashes with none is done: %s %s" % [clean["code"], clean["out"]])
	select(world, ["31"])
	step(world, "mset 0 0", "31 onto room 1")
	tool.ops = world["ops"]
	var open: Dictionary = tool.run(PackedStringArray(["clashes"]), PackedStringArray(["--json"]))
	check(int(open["code"]) == GeoTool.REFUSED and "mume:1031" in str(open["out"]), "geo clashes is refused while one stands, the rooms by key: %s %s" % [open["code"], open["out"]])

const PIER_ROOMS: Dictionary = {
	"50": {"cell": Vector3i(0, 0, 0), "name": "Shallows", "terrain": "WATER", "exits": {}},
	"51": {"cell": Vector3i(5, 0, 0), "name": "Pier", "terrain": "CITY", "exits": {"down": "50"}},
	"52": {"cell": Vector3i(8, 0, 0), "name": "Shed", "terrain": "CITY", "exits": {}},
}

func pier_over_its_water() -> void:
	for given: Array in [["51", [1.0, 0.5], ""], ["51", [1.0, 1.0], "50 51"], ["52", [1.0, 0.5], "50 52"]]:
		var room: String = given[0]
		var size: Array = given[1]
		var world: Dictionary = fresh(true, PIER_ROOMS)
		var overlay: MapOverlay = world["overlay"]
		var at: Array = [0.0, (float(size[1]) - 1.0) * 0.5, 0.0]
		overlay.data["rooms"][room] = {"position": {"at": at, "origin": "hand"}, "size": {"cells": size, "origin": "hand"}}
		relayout(world)
		check(pairs(world["ops"]) == str(given[2]), "%s of %s on the shallows clashes as '%s': '%s'" % [room, size, given[2], pairs(world["ops"])])
