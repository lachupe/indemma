# tier: fast
extends "res://tests/test_support.gd"

# The operations layer with no scene (tools/edit/geometry_ops.gd, docs/current/editor-and-map-edits.md, "The commands"), headless, on a
# made-up map: every verb run through GeometryOps.run() against the overlay and the layout, what each would
# write (its diff, entries before and after) and whether the map must be laid out again, the refusals with
# their codes and the ids in the way, a bare id refused where a script is read and taken where the explorer
# allows it, typing ahead read from the pending state, the script reader, the vocabulary from verbs(); then plan()
# leaving the real overlay untouched and measuring the map after, apply() writing the same diff as the lines
# typed one by one, and a script refused at its second line writing nothing.
#
#   ./run.sh --headless --script tests/geometry_ops_smoke.gd

var failed: bool = false
var map: MapCatalogue
var overlay: MapOverlay
var ops: GeometryOps
var sel: EditSelection
## Every verb run at least once, and the codes of the refusals seen.
var ran: Dictionary[String, bool] = {}
var codes: Dictionary[StringName, bool] = {}
var scratch: Array[String] = []

func _initialize() -> void:
	call_deferred("run_all")

func add_room(id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(5000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func link(id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

func both(a: String, direction: String, b: String) -> void:
	link(a, direction, b)
	link(b, MapPresentation.opposite(direction), a)

## The made-up map of tests/room_moves_smoke.gd: a street, a garden north of its west end with a little house
## of two rooms north of it, a backyard the rules stand across the east end's side, a platform up the oak the
## rules stand over it, and two rooms no exit reaches.
func make_map() -> void:
	map = MapCatalogue.new()
	BakedFixture.bake_input(map)
	add_room("1", Vector3i(0, 0, 0), "ROAD", "West End")
	add_room("2", Vector3i(1, 0, 0), "ROAD", "At the Old Oak")
	add_room("3", Vector3i(2, 0, 0), "ROAD", "East End")
	both("1", "east", "2")
	both("2", "east", "3")
	add_room("5", Vector3i(0, 1, 0), "FIELD", "A Garden")
	both("1", "north", "5")
	add_room("40", Vector3i(0, 2, 0), "INDOORS", "Front Room")
	add_room("41", Vector3i(1, 2, 0), "INDOORS", "Back Room")
	# A shed MMapper draws in the back room's cell: the house is not on its own cells (FEAT.119), and the fit holds it at half
	# its size beside the garden, a miniature.
	add_room("42", Vector3i(1, 2, 0), "FIELD", "A Shed")
	both("5", "north", "40")
	both("40", "east", "41")
	add_room("10", Vector3i(8, 3, 0), "FIELD", "Backyard")
	both("3", "east", "10")
	add_room("20", Vector3i(5, -3, 0), "FOREST", "Up in a Tree")
	both("2", "up", "20")
	add_room("60", Vector3i(20, 20, 0), "FIELD", "A Hollow")
	add_room("61", Vector3i(21, 20, 0), "FIELD", "Beyond the Hollow")
	both("60", "east", "61")

## The map laid out again from the overlay as it now stands, as the explorer's worker does, and taken up.
func relayout() -> void:
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), OverlayPositions.room_positions(overlay))
	ops.laid_out_again(map.layout)

## Runs a line, notes its verb, and takes up the selection it leaves; with `write` what it writes is written.
func step(line: String, write: bool = false, allow_bare: bool = false) -> GeometryOps.OpResult:
	var result: GeometryOps.OpResult = ops.run(line, sel, allow_bare)
	ran[GeometryOps.verb_of(GeometryOps.canonical(line))] = true
	if not result.ok:
		codes[result.code] = true
	check(result.selection != null, "%s leaves a selection" % line)
	if result.ok:
		sel = result.selection
		if write:
			ops.write(result.diff)
	return result

## Runs a line that must be refused with `code`, naming `ids`, and writing nothing.
func refused(line: String, code: StringName, ids: Array = [], allow_bare: bool = false) -> GeometryOps.OpResult:
	var result: GeometryOps.OpResult = step(line, false, allow_bare)
	check(not result.ok and result.code == code and result.message.begins_with("Refused: ") and GeometryOps.diff_empty(result.diff)
		and not result.relayout, "%s is refused with %s: %s %s" % [line, code, result.code, result.message])
	for id: Variant in ids:
		check(str(id) in result.blocking and ("%s" % id) in result.message, "%s names %s among the ids in the way: %s" % [line, id, result.blocking])
	return result

## What a result writes of one room's or one space's entry, after; {} where it writes nothing of it.
static func after_of(result: GeometryOps.OpResult, group: String, key: String) -> Dictionary:
	var entry: Variant = (result.diff.get(group, {}) as Dictionary).get(key)
	return (entry as Dictionary).get("after", {}) if entry is Dictionary else {}

static func written(result: GeometryOps.OpResult) -> bool:
	return result.ok and result.relayout and not GeometryOps.diff_empty(result.diff)

func run_all() -> void:
	make_map()
	var user_file: String = "user://geometry-ops-%d.json" % OS.get_process_id()
	scratch.append(user_file)
	AtomicFile.write_text(user_file, JSON.stringify({"schema": 2, "world": "mume", "rooms": {}}))
	overlay = MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [MapOverlay.REGIONS, user_file], map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), OverlayPositions.room_positions(overlay))
	ops = GeometryOps.new(map, overlay, map.layout, Callable())
	# FEAT.83 step 6 (DESIGN 2.9) ended the space-structure freeze; sdoor went with the anchor, naming what replaces it.
	var gone: GeometryOps.OpResult = ops.run("sdoor 1", EditSelection.new())
	codes[gone.code] = true
	check(not gone.ok and gone.code == &"unknown_verb" and "FEAT.84" in gone.message,
		"sdoor is gone, and says what replaces it: %s" % gone.message)
	sel = EditSelection.new()
	sel.looked_at = "2"
	sel.body = "2"
	check_words()
	check_rooms()
	check_stale()
	check_spaces()
	check_plan_and_apply()
	check_lift()
	check_heights()
	for verb: String in GeometryOps.VERBS:
		check(ran.has(verb), "%s was run" % verb)
	for code: StringName in GeometryOps.CODES:
		check(codes.has(code), "a refusal with %s was seen" % code)
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Geometry ops smoke: %s (%d verbs, %d codes)" % ["FAILED" if failed else "passed", ran.size(), codes.size()])
	end_test(1 if failed else 0)

## mstorey and mheight (FEAT.81; tests/height_commands_smoke.gd has the rest): statements held in memory here, never
## in data/overlays/heights_hand.json.
func check_heights() -> void:
	ops.heights_path = ""
	ops.heights = {"schema": 1, "statements": []}
	sel.rooms = []
	check(step("mheight at 50 -- a test", true).ok and OpsHeights.statements(ops).size() == 1, "mheight at states a floor")
	check(step("mheight").ok, "mheight lists it")
	check(ops.describe("mstorey").begins_with("mstorey N: "), "describe() says one verb: %s" % ops.describe("mstorey"))
	check(step("mstorey 0", true).ok and OpsHeights.statements(ops).size() == 2, "mstorey states a storey")
	refused("mstorey up", &"bad_args")

## mlift and mput (FEAT.80; tests/lift_put_smoke.gd has the frames): what is lifted is put down in its own frame.
func check_lift() -> void:
	sel.rooms = []
	var lifted: GeometryOps.OpResult = step("mlift")
	check(lifted.ok and GeometryOps.diff_empty(lifted.diff) and not ops.lifted.is_empty(), "mlift takes the room looked at up, writing nothing: %s" % lifted.message)
	check(step("mput").ok, "mput puts it down where it was lifted, in the frame looked at")
	refused("mput 1", &"bad_args")
	# FEAT.78: none here; clashes_smoke makes and squeezes them.
	check(step("mclashes").message.begins_with("No clashes"), "mclashes with none says so")
	check(step("msqueeze").message.begins_with("No clashes"), "msqueeze with none says so")

## The vocabulary, the script reader, and what is no command at all.
func check_words() -> void:
	var all: Array[String] = ops.verbs()
	for verb: String in GeometryOps.VERBS:
		check(verb in all and not ops.describe(verb).is_empty(), "%s is in the vocabulary, with a line of help: %s" % [verb, ops.describe(verb)])
	check(ops.describe("nonsense").is_empty(), "a word that is no verb has no help")
	var kinds: Array[String] = []
	for kind: Array in GeometryOps.HELP_KINDS:
		kinds.append(str(kind[0]))
	var kinded: bool = true
	for verb: String in all:
		kinded = kinded and str((GeometryOps.HELP[verb] as Array)[0]) in kinds
	check(all.size() == GeometryOps.VERBS.size() and kinded, "verbs() lists each verb once, under one of the help's kinds")
	refused("mhelp", &"unknown_verb")
	refused("", &"bad_args")
	refused("m_nothing", &"unknown_verb")
	refused("mrun somewhere.geo", &"unknown_verb")
	var empty := GeometryOps.new()
	var none: GeometryOps.OpResult = empty.run("mincx", EditSelection.new())
	codes[none.code] = true
	check(not none.ok and none.code == &"no_map", "with no map a step is refused: %s" % none.message)
	var read: Array[Dictionary] = GeometryOps.script_lines("# the east end\n\nselect mume:5003  # a comment after\nspace space:mume:5002#2\n  mincy 2\n")
	check(read.size() == 3 and read[0]["line"] == 3 and read[0]["text"] == "mselect mume:5003" and read[1]["text"] == "sselect space:mume:5002#2"
		and read[2]["line"] == 5 and read[2]["text"] == "mincy 2", "a script reads with its comments out, its aliases in and its line numbers: %s" % [read])
	DiscoveryPolicy.of(map).enabled = true
	refused("mincx", &"discovery_mode")
	DiscoveryPolicy.of(map).enabled = false

## The room verbs: selection, moves typed ahead, sizes, heights, keeping and resetting, where a room stands.
func check_rooms() -> void:
	var nobody := EditSelection.new()
	var nothing: GeometryOps.OpResult = ops.run("mincx", nobody)
	codes[nothing.code] = true
	check(nothing.code == &"nothing_selected", "with nothing selected and nothing looked at a step is refused: %s" % nothing.message)
	refused("mselect 3", &"bad_args", ["3"])
	refused("mselect mume:99999", &"no_such_room", ["mume:99999"])
	var picked: GeometryOps.OpResult = step("mselect 3", false, true)
	check(picked.ok and sel.rooms == ["3"] and picked.message == "Done: selected East End (3)." and not picked.relayout and GeometryOps.diff_empty(picked.diff),
		"the explorer's bare id selects, writing nothing: %s %s" % [sel.rooms, picked.message])
	check(step("mselect map:3").ok and step("mselect mume:5003").ok and sel.rooms == ["3"], "map: and mume: name the same room")
	# The backyard stands across the east end's side, where a rule put it: a step there is refused.
	refused("mincx", &"cell_taken", ["10"])
	var up: GeometryOps.OpResult = step("mincy", true)
	check(written(up) and OverlayIO.same(up.diff["rooms"]["3"]["before"], {})
		and OverlayIO.same(after_of(up, "rooms", "3"), {"position": {"at": [2, 1, 0], "was": [2, 0, 0]}, "server_id": "5003"}),
		"mincy writes the east end's position, with the cell it was found on: %s" % [up.diff])
	var again: GeometryOps.OpResult = step("mincy", true)
	check(OverlayIO.same((after_of(again, "rooms", "3").get("position", {}) as Dictionary).get("at"), [2, 2, 0]) and ops.cell_now("3") == Vector3i(2, 2, 0),
		"a second mincy typed ahead of the layout starts where the first put it: %s" % [again.diff])
	refused("mincx nonsense", &"bad_args")
	var back: GeometryOps.OpResult = step("mset 2 0", true)
	check(written(back) and after_of(back, "rooms", "3").is_empty(), "mset back to its own cell takes the line out: %s" % [back.diff])
	var still: GeometryOps.OpResult = step("msetx 2")
	check(still.ok and not still.relayout and still.message.begins_with("Nothing to change"), "a step that moves nothing says so: %s" % still.message)
	check(written(step("msety 5", true)) and written(step("mdecy 5", true)) and not overlay.room_entry("3").has("position"), "msety and mdecy")
	check(written(step("mincz", true)) and ops.cell_now("3") == Vector3i(2, 0, 1) and written(step("mdecz", true)), "mincz and mdecz")
	refused("mdecx", &"cell_taken", ["2"])
	check(written(step("msetz 1", true)) and written(step("msetz 0", true)) and not overlay.room_entry("3").has("position"), "msetz")
	refused("msize 2 1", &"cell_taken", ["10"])
	var sized: GeometryOps.OpResult = step("msize 1 2", true)
	check(OverlayIO.same(after_of(sized, "rooms", "3").get("size"), {"cells": [1, 2]}) and ops.size_now("3") == Vector2i(1, 2),
		"msize writes the room's size: %s" % [sized.diff])
	refused("msize 9 1", &"invalid_value")
	refused("msize wide", &"bad_args")
	check(written(step("msize off", true)) and not overlay.room_entry("3").has("size"), "msize off takes it off")
	# Floats (R2a, schema 3): a size in fractions keeps the south-west corner and writes the centre with it; a
	# rectangle reaching into the room beside on the same level is refused; out of bounds is refused.
	var half: GeometryOps.OpResult = step("msize 0.5 0.5", true)
	check(OverlayIO.same(after_of(half, "rooms", "3").get("size"), {"cells": [0.5, 0.5]})
		and OverlayIO.same(after_of(half, "rooms", "3").get("position"), {"at": [1.75, -0.25, 0], "was": [2, 0, 0]})
		and ops.rect_now("3") == Rect2(1.5, -0.5, 0.5, 0.5) and ops.cell_now("3") == Vector3i(2, 0, 0),
		"msize 0.5 0.5 writes the size and the centre: %s" % [half.diff])
	var nudged: GeometryOps.OpResult = step("msetx 1.8", true)
	check(OverlayIO.same((after_of(nudged, "rooms", "3").get("position", {}) as Dictionary).get("at"), [1.8, -0.25, 0]),
		"msetx takes a float, the centre: %s" % [nudged.diff])
	refused("msetx 1.25", &"cell_taken", ["2"])
	refused("mset 1.4 -0.25", &"cell_taken", ["2"])
	refused("msize 0.2 1", &"invalid_value")
	refused("msize 1 6.5", &"invalid_value")
	check(written(step("mset 1.75 -0.25", true)) and written(step("msize off", true)) and not overlay.room_entry("3").has("size")
		and not overlay.room_entry("3").has("position"), "msize off from the corner puts it back on its cell, both lines gone: %s" % [overlay.room_entry("3")])
	# R2d: mincx and mdecy take a float N; a step with none is one cell; a storey steps whole.
	var quarter: GeometryOps.OpResult = step("mincy 0.25", true)
	check(OverlayIO.same((after_of(quarter, "rooms", "3").get("position", {}) as Dictionary).get("at"), [2, 0.25, 0]),
		"mincy 0.25 steps a quarter cell: %s" % [quarter.diff])
	check(written(step("mdecy 0.25", true)) and not overlay.room_entry("3").has("position"), "mdecy 0.25 steps it back onto its cell")
	# The size a corner handle writes: the north-east corner kept, the size and the centre in one line.
	var cornered: GeometryOps.OpResult = OpsRooms.size_rooms(ops, ["3"], Vector2(0.75, 0.5), sel, Vector2.ONE)
	check(written(cornered) and (cornered.diff["rooms"] as Dictionary).size() == 1
		and OverlayIO.same(after_of(cornered, "rooms", "3").get("size"), {"cells": [0.75, 0.5]})
		and OverlayIO.same((after_of(cornered, "rooms", "3").get("position", {}) as Dictionary).get("at"), [2.125, 0.25, 0]),
		"a size with the north-east corner kept writes the size and the centre as one line: %s" % [cornered.diff])
	# The room's own scale (R2d): mscale on a room of the world writes its `scale`, auto takes it off.
	var own_scale: GeometryOps.OpResult = step("mscale 0.5", true)
	check(written(own_scale) and is_equal_approx(float(after_of(own_scale, "rooms", "3").get("scale", 0.0)), 0.5)
		and (own_scale.diff["spaces"] as Dictionary).is_empty(), "mscale 0.5 writes the room's own scale: %s" % [own_scale.diff])
	refused("mscale 1.5", &"invalid_value")
	refused("mscale big", &"bad_args")
	check(written(step("mscale auto", true)) and not overlay.room_entry("3").has("scale"), "mscale auto takes it off")
	var raised: GeometryOps.OpResult = step("mraise 2.5", true)
	check(is_equal_approx(float(after_of(raised, "rooms", "3").get("elevation", 0.0)), 2.5), "mraise writes the height: %s" % [raised.diff])
	refused("mraise 20", &"invalid_value")
	refused("mraise high", &"bad_args")
	check(written(step("mraise off", true)) and overlay.room_entry("3").has("elevation") and overlay.room_entry("3")["elevation"] == null, "mraise off keeps it level")
	check(written(step("mraise auto", true)) and not overlay.room_entry("3").has("elevation"), "mraise auto hands it back")
	# The backyard, which a rule moved: kept where MMapper has it, and handed back.
	step("mselect mume:5010")
	var kept: GeometryOps.OpResult = step("mkeep", true)
	check(OverlayIO.same(after_of(kept, "rooms", "10").get("position"), {"keep": true}), "mkeep writes keep: %s" % [kept.diff])
	check(written(step("mreset", true)) and not overlay.room_entry("10").has("position"), "mreset takes it out")
	var where: GeometryOps.OpResult = step("mwhere")
	check(where.ok and where.message.begins_with("Backyard (10): MMapper 8, 3, 0") and GeometryOps.diff_empty(where.diff), "mwhere says where: " + where.message)
	# The oak carries the platform the rules stood over it; with mcarry off it goes alone.
	step("mselect mume:5002")
	var carried: GeometryOps.OpResult = step("mincy -1")
	check(OverlayIO.same(after_of(carried, "rooms", "2").get("position"), {"at": [1, -1, 0], "was": [1, 0, 0]})
		and OverlayIO.same(after_of(carried, "rooms", "20").get("position"), {"at": [1, -1, 1], "was": [5, -3, 0]}),
		"a move carries the rooms over it: %s" % [carried.diff])
	check(step("mcarry off").ok and not ops.carry, "mcarry off")
	var alone: GeometryOps.OpResult = step("mincy -1")
	check((alone.diff["rooms"] as Dictionary).keys() == ["2"], "and the oak goes alone: %s" % [alone.diff["rooms"].keys()])
	refused("mcarry maybe", &"bad_args")
	check(step("mcarry on").ok and ops.carry, "mcarry on")
	check(step("mclear").ok and sel.rooms.is_empty(), "mclear selects nothing")
	# madd and mdrop: the room looked at, or the rooms named, into the selection and out of it.
	sel.looked_at = "2"
	check(step("madd").ok and sel.rooms == ["2"], "madd adds the room looked at: %s" % [sel.rooms])
	check(step("madd mume:5010").ok and sel.rooms == ["2", "10"], "madd adds a room named: %s" % [sel.rooms])
	check(step("madd").ok and sel.rooms == ["2", "10"], "madd takes a room once: %s" % [sel.rooms])
	check(step("mdrop").ok and sel.rooms == ["10"], "mdrop takes the room looked at out: %s" % [sel.rooms])
	refused("madd mume:999999", &"no_such_room")
	check(sel.rooms == ["10"], "a refused madd keeps the selection: %s" % [sel.rooms])
	var emptied: GeometryOps.OpResult = step("mdrop mume:5010")
	check(emptied.ok and sel.rooms.is_empty() and emptied.message.contains("nothing selected"), "mdrop of the last room selects none: " + emptied.message)
	sel.looked_at = ""
	refused("madd", &"nothing_selected")
	sel.looked_at = "2"
	# The macros (R4): the Hollow and the room beyond it in the Hollow's cell, by name, not written.
	var squashed: GeometryOps.OpResult = step("msquash mume:5060 mume:5061")
	var hollow: Dictionary = after_of(squashed, "rooms", "60")
	var beyond: Dictionary = after_of(squashed, "rooms", "61")
	check(written(squashed) and OverlayIO.same(hollow.get("local", {}).get("at"), [19.75, 20, 0]) and OverlayIO.same(beyond.get("local", {}).get("at"), [20.25, 20, 0])
		and OverlayIO.same(hollow.get("size", {}).get("cells"), [0.5, 1]) and hollow.get("local", {}).get("evidence") == "msquash mume:5060 mume:5061",
		"msquash stands the two in the first one's cell: %s" % [squashed.diff])
	var packed: GeometryOps.OpResult = step("mpack mume:5060 mume:5061")
	check(written(packed) and OverlayIO.same(after_of(packed, "rooms", "61").get("local", {}).get("at"), [20.25, 20, 0]), "mpack lays them in a row: %s" % [packed.diff])
	refused("msquash mume:5060", &"nothing_selected")
	# The relax solver (docs/current/map-layout.md, "Groups, macros and the relax solver"): the Hollow and the room beyond it relaxed into the Hollow's
	# cell, a box of one cell, come out half a cell each, side by side and touching, with origin relax; not written.
	step("mselect mume:5060 mume:5061")
	var relaxed: GeometryOps.OpResult = step("mrelax 20 20 20 20")
	var hollow_relaxed: Dictionary = after_of(relaxed, "rooms", "60")
	var beyond_relaxed: Dictionary = after_of(relaxed, "rooms", "61")
	check(written(relaxed) and OverlayIO.same(hollow_relaxed.get("local", {}).get("at"), [19.75, 20, 0]) and OverlayIO.same(beyond_relaxed.get("local", {}).get("at"), [20.25, 20, 0])
		and OverlayIO.same(hollow_relaxed.get("size", {}).get("cells"), [0.5, 0.5]) and hollow_relaxed.get("local", {}).get("origin") == "relax"
		and hollow_relaxed.get("local", {}).get("evidence") == "relax box 20 20 20 20 scale auto" and "ways across not touching 0 before, 0 after" in ops.warning,
		"mrelax lays the two out in a box of one cell, half a cell each, touching: %s %s" % [relaxed.diff, ops.warning])
	# Pinned, the Hollow stays and is not written; the room beyond it, in a box of two cells, stays on its own cell
	# beside it, which writes nothing.
	var pinned: GeometryOps.OpResult = step("mrelax 20 20 21 20 pin mume:5060")
	check(pinned.ok and pinned.message.begins_with("Nothing to change") and GeometryOps.diff_empty(pinned.diff) and "1 held (1 pinned" in ops.warning
		and "not touching 0 before, 0 after" in ops.warning, "mrelax with a pin holds the pinned room and leaves the other beside it: %s %s" % [pinned.message, ops.warning])
	refused("mrelax 20 20", &"bad_args")
	refused("mrelax 20 20 20 20 scale 3", &"invalid_value")
	refused("mrelax 20 20 20 20 pin mume:5001", &"invalid_value", ["1"])
	check(step("mclear").ok, "mclear after mrelax")

## The hand positions the map moved since: moved with it, kept, dropped; and a room named that is none.
func check_stale() -> void:
	overlay.set_room_entry("1", {"position": {"at": [-3, 0, 0], "was": [-1, 0, 0]}, "server_id": "5001"})
	relayout()
	check((OpsWhere.off_lines(ops)["stale"] as Array).size() == 1, "the position is stale: %s" % [OpsWhere.off_lines(ops)])
	refused("mstale nonsense", &"bad_args")
	refused("mstale move mume:99999", &"no_such_room", ["mume:99999"])
	var moved: GeometryOps.OpResult = step("mstale move")
	check(OverlayIO.same(after_of(moved, "rooms", "1").get("position"), {"at": [-2, 0, 0], "was": [0, 0, 0]}), "mstale move: %s" % [moved.diff])
	var kept: GeometryOps.OpResult = step("mstale keep mume:5001")
	check(OverlayIO.same(after_of(kept, "rooms", "1").get("position"), {"at": [-3, 0, 0], "was": [0, 0, 0]}), "mstale keep: %s" % [kept.diff])
	check(written(step("mstale drop", true)) and not overlay.room_entry("1").has("position"), "mstale drop")
	relayout()
	refused("mstale drop", &"nothing_selected")
	# A position naming a space no file defines cannot be moved with the map.
	overlay.set_room_entry("3", {"local": {"space": "space:gone", "at": [2, 5, 0], "was": [2, 0, 0]}, "server_id": "5003"})
	relayout()
	refused("mstale move", &"not_in_frame", ["3"])
	check(written(step("mstale drop", true)), "a dead line is dropped")
	relayout()

func check_graded_height(house: StringName) -> void:
	var space_before: Dictionary = overlay.space_entry(str(house)).duplicate(true)
	var room_before: Dictionary = overlay.room_entry("40").duplicate(true)
	var chosen: EditSelection = sel
	step("sdraw instance", true)
	relayout()
	step("mselect mume:5040")
	for grade: float in [2.0, -2.0]:
		overlay.set_room_entry("40", {"instance_grade": grade, "server_id": "5040"})
		for height: float in [3.0, 9.2, -9.2]:
			var entry: Dictionary = after_of(step("mraise %s" % height), "rooms", "40")
			check(is_equal_approx(float(entry.get("elevation", 0.0)) + float(entry.get("instance_grade", 0.0)), height),
				"mraise %s over ground graded %s stands the room there: %s" % [height, grade, entry])
			check(OverlaySchema.valid_value("elevation", entry.get("elevation")), "and writes a height the overlay holds: %s" % [entry])
	var tall: Dictionary = {}
	check(OpsRooms.stand_at(ops, "40", tall, 9.8) and is_equal_approx(float(tall["elevation"]) + float(tall["instance_grade"]), 9.8),
		"a height over the elevation's reach is kept whole: %s" % [tall])
	var brim: Dictionary = {}
	check(OpsRooms.stand_at(ops, "40", brim, 13.8) and OverlaySchema.valid_value("elevation", brim["elevation"])
		and OverlaySchema.valid_value("instance_grade", brim["instance_grade"]), "both fields filled to their limits are still held: %s" % [brim])
	check(not OpsRooms.stand_at(ops, "40", {}, 13.82), "a hundredth or two over both is not")
	check(not OpsRooms.stand_at(ops, "40", {}, 20.0), "one over both fields is refused, not cut")
	check(not OpsRooms.stand_at(ops, "3", {}, 9.8), "and so is one where the ground takes no grade")
	overlay.set_space_entry(str(house), space_before)
	overlay.set_room_entry("40", room_before)
	relayout()
	sel = chosen

## The space verbs.
func check_spaces() -> void:
	var house: StringName = map.layout.space_of("40")
	check(house != MapLayout.WORLD, "the rules make a house of the front and back rooms")
	refused("sselect nowhere:at:all", &"no_such_space", ["nowhere:at:all"])
	sel.looked_at = "40"
	check(step("shere").ok and sel.space == house, "shere takes the space the room looked at is in")
	var cleared: GeometryOps.OpResult = step("sclear")
	check(cleared.ok and sel.space == &"" and ops.space_name(house) in cleared.message, "sclear, and the one here named: " + cleared.message)
	sel.looked_at = "3"
	refused("sdraw miniature", &"nothing_selected")
	sel.looked_at = "2"
	check(step("sselect " + str(house)).ok and sel.space == house, "sselect")
	check(after_of(step("sname The Little House"), "spaces", str(house)).get("name") == "The Little House", "sname")
	check(after_of(step("sdraw instance"), "spaces", str(house)).get("display") == "instance", "sdraw instance")
	check_graded_height(house)
	refused("sdraw sideways", &"bad_args")
	check(after_of(step("smodel hut"), "spaces", str(house)).get("icon") == "hut", "smodel hut")
	refused("smodel castle", &"bad_args")
	check(step("smodel auto").message.begins_with("Nothing to change"), "smodel auto over nothing changes nothing")
	check(is_equal_approx(float(after_of(step("sscale 0.5"), "spaces", str(house)).get("scale", 0.0)), 0.5), "sscale")
	refused("sscale 2", &"invalid_value")
	check(step("sscale auto").ok, "sscale auto")
	# The footprint verbs act on the front Portal, written absolute in the frame (FEAT.83, OpsPortals): its `at` in cells,
	# under the main way's key (SpaceSchema.MAIN_WAY) where the hand states no `front`.
	var foot: Vector2 = OpsPortals.footprint_now(ops, house)["at"]
	var origin: Vector2 = OpsPortals.origin_now(ops, house)
	var east: GeometryOps.OpResult = step("sincx 0.5")
	var stepped: Variant = SpaceSchema.front_said(after_of(east, "spaces", str(house))).get("at")
	check(stepped is Array and Vector2(stepped[0], stepped[1]).is_equal_approx(origin + Vector2(foot.x + 8.0, foot.y) / Grid.SIZE)
		and not after_of(east, "spaces", str(house)).has("front"),
		"sincx steps the front Portal, absolute: %s from %s round %s" % [east.diff, foot, origin])
	for line: String in ["sincy 0.25", "sdecx", "sdecy 0.5", "ssetx 0", "ssety 2", "sset 0 2", "ssize 2 2", "sface 90"]:
		var moved: GeometryOps.OpResult = step(line)
		check(written(moved) and not SpaceSchema.front_said(after_of(moved, "spaces", str(house))).is_empty(), "%s writes the front Portal: %s" % [line, moved.message])
	# Far from its way in: written all the same (no room measures it), with a warning.
	check(written(step("ssetx 500")) and "cells from its way in" in ops.warning, "ssetx 500 puts the Portal far off, with a warning: %s" % ops.warning)
	refused("ssize 0 1", &"invalid_value")
	refused("ssize 30 1", &"footprint_reach")
	refused("sface north", &"bad_args")
	refused("sdoor mume:5005", &"unknown_verb")
	# Nicknames (DESIGN 4.3): kept in the hand's entry, found by sselect and mframe as the name is.
	var nick: GeometryOps.OpResult = step("salias add the Old Hut", true)
	check(written(nick) and after_of(nick, "spaces", str(house)).get("aliases") == ["the Old Hut"], "salias add keeps a nickname: %s" % [nick.diff])
	check(step("salias add the old hut").message.begins_with("Nothing to change"), "salias add of one it has changes nothing")
	refused("salias remove vellum", &"invalid_value", [house])
	refused("salias", &"bad_args")
	# FEAT.84's verbs, each run once here; tests/space_verbs_smoke.gd covers what they do.
	refused("smerge", &"bad_args")
	refused("sfront up and away", &"bad_args")
	check(step("sportal").ok, "sportal lists the house's Portals")
	check(not step("ssplit").ok, "ssplit of a room in no space is refused")
	relayout()
	sel.space = &""
	check(step("sselect the old hut").ok and sel.space == house, "sselect finds the space by its nickname: %s" % sel.space)
	check(SpaceNames.find(map.layout, "OLD HUT", true) == [house], "and the map's search, part of it: %s" % [SpaceNames.find(map.layout, "OLD HUT", true)])
	var unnick: GeometryOps.OpResult = step("salias remove the old hut", true)
	check(written(unnick) and not after_of(unnick, "spaces", str(house)).has("aliases"), "salias remove takes it out: %s" % [unnick.diff])
	relayout()
	refused("srestore", &"invalid_value", [house])
	var down: GeometryOps.OpResult = step("sreject", true)
	check(OverlayIO.same(after_of(down, "spaces", str(house)), {"state": "rejected"}) and sel.space == house, "sreject turns a rule's space down, still selected: %s" % [down.diff])
	relayout()
	check(map.layout.space(house).is_empty() and step("sselect " + str(house)).ok, "and sselect still takes it")
	check(written(step("srestore", true)) and overlay.space_entry(str(house)).is_empty(), "srestore takes it back")
	relayout()
	check(step("sreset").message.begins_with("Nothing to change"), "sreset with nothing changed changes nothing")
	# The oak put where the house's footprint stands is refused, naming the house.
	var claims: Dictionary = SpaceRead.footprints(map.layout, MapLayout.WORLD)
	var claimed := Vector3i.MAX
	for cell: Vector3i in claims:
		# No room of the world's own there: the house's rooms are rectangles of the world on it (R3).
		if claims[cell] == house and map.layout.rooms_at(MapLayout.WORLD, cell).all(func(room: Variant) -> bool: return map.layout.realised(str(room))) \
				and claimed == Vector3i.MAX:
			claimed = cell
	check(claimed != Vector3i.MAX, "the house's footprint takes a cell of the world: %s" % [claims])
	step("mselect mume:5002")
	refused("mset %d %d" % [claimed.x, claimed.y], &"footprint_taken", [house])
	sel.space = house
	# A hidden space of rooms no room leads into, and dissolved again.
	step("mselect mume:5060 mume:5061")
	var hollow: GeometryOps.OpResult = step("snew The Hollow", true)
	var hollow_id: StringName = sel.space
	check(written(hollow) and str(hollow_id) == "space:the-hollow" and after_of(hollow, "spaces", str(hollow_id)).get("display") == "hidden",
		"snew with no way in makes a hidden space and selects it: %s %s" % [hollow_id, hollow.diff])
	relayout()
	var gone: GeometryOps.OpResult = step("sreject", true)
	check(written(gone) and after_of(gone, "spaces", str(hollow_id)).is_empty() and sel.space == &"", "sreject dissolves a hand's own and selects none: %s" % [gone.diff])
	relayout()
	# A space entered from the oak, which the body stands in: among doors alike, the room stood in.
	step("mselect mume:5003")
	var street: GeometryOps.OpResult = step("snew East End", true)
	var street_id: StringName = sel.space
	check(written(street) and SpaceIds.way_of(str(after_of(street, "spaces", str(street_id)).get("front", "")))[0] == "mume:5002",
		"snew is entered from the oak, the room stood in, among doors alike: %s" % [street.diff])
	relayout()
	check(map.layout.space_of("3") == street_id, "and laid out, the east end is in it")
	var last: GeometryOps.OpResult = step("sremove")
	check(written(last) and after_of(last, "spaces", str(street_id)).is_empty(), "sremove of its last room dissolves it: %s" % [last.diff])
	check(step("sadd").message.begins_with("Nothing to add"), "sadd of a room in it already adds nothing")
	step("mselect mume:5010")
	var added: GeometryOps.OpResult = step("sadd", true)
	check(after_of(added, "spaces", str(street_id)).get("rooms") == ["mume:5003", "mume:5010"], "sadd puts the backyard in: %s" % [added.diff])
	relayout()
	step("mselect mume:5003")
	# The room it is entered by goes as any other (FEAT.83, the user's decision A): the space stays, its frame stored.
	var way_in: GeometryOps.OpResult = step("sremove")
	check(written(way_in) and after_of(way_in, "spaces", str(street_id)).get("rooms") == ["mume:5010"]
		and after_of(way_in, "spaces", str(street_id)).has("frame"),
		"sremove takes out the room the space is entered by too, the space kept: %s" % [way_in.diff])
	step("mselect mume:5010")
	check(written(step("sremove", true)), "sremove takes the backyard out")
	relayout()
	# The panel's Frame and Scale for rooms: mframe as sadd and sremove; mscale in a space is still the room's own
	# scale, not the space's (sscale's, R2d).
	var framed: GeometryOps.OpResult = step("mframe " + str(street_id), true)
	check(after_of(framed, "spaces", str(street_id)).get("rooms") == ["mume:5003", "mume:5010"], "mframe puts the backyard in, as sadd: %s" % [framed.diff])
	relayout()
	var room_scaled: GeometryOps.OpResult = step("mscale 0.5", true)
	check(is_equal_approx(float(after_of(room_scaled, "rooms", "10").get("scale", 0.0)), 0.5) and (room_scaled.diff["spaces"] as Dictionary).is_empty(),
		"mscale in a space sets the room's own scale, not the space's: %s" % [room_scaled.diff])
	check(written(step("mscale auto", true)), "mscale auto hands it back")
	refused("mframe space:nowhere", &"no_such_space", ["space:nowhere"])
	check(written(step("mframe world", true)), "mframe world takes the backyard out, as sremove")
	relayout()
	# The backyard put thirty rows south by hand still leads into the east end: as its door, the footprint
	# would stand out of reach of it.
	check(written(step("mset 3 -30", true)), "the backyard goes thirty rows south")
	relayout()
	check(written(step("mreset", true)), "and comes back")
	relayout()
	step("mselect mume:5001")
	refused("ssquash", &"nothing_selected", ["1"])
	step("mselect mume:5001 mume:5005")
	var squashed: GeometryOps.OpResult = step("ssquash")
	var squash_id: String = str(squashed.selection.space)
	check(written(squashed) and after_of(squashed, "spaces", squash_id).get("display") == "miniature"
		and OverlayIO.same(SpaceSchema.front_said(after_of(squashed, "spaces", squash_id)).get("size"), [1.0, 1.0]),
		"ssquash makes a miniature of one cell: %s" % [squashed.diff])
	step("mselect mume:5001 mume:5003")
	refused("ssquash", &"not_in_frame", ["1", "3"])
	step("mselect mume:5001 mume:5005")
	var fronted: GeometryOps.OpResult = step("sinto")
	check(written(fronted) and SpaceIds.way_of(str(after_of(fronted, "spaces", str(fronted.selection.space)).get("front", "")))[1] == "north",
		"sinto stands the garden in the west end's north front: %s" % [fronted.diff])
	step("mselect mume:5001 mume:5060")
	refused("sinto", &"not_in_frame", ["1"])
	sel.space = &""

## plan() on a copy, apply() as the lines typed, and a refused line writing nothing.
func check_plan_and_apply() -> void:
	sel.rooms = []
	var lines: Array[String] = ["select mume:5001", "mincy -1", "msize 1 2"]
	var before: String = JSON.stringify(overlay.data, "", true)
	var entry_before: Dictionary = overlay.room_entry("1")
	var started: int = Time.get_ticks_msec()
	var planned: Dictionary = ops.plan(lines, sel)
	var plan_ms: int = Time.get_ticks_msec() - started
	var after: Dictionary = planned["after"]
	check(bool(planned["ok"]) and (planned["steps"] as Array).size() == 3
		and OverlayIO.same(((planned["diff"]["rooms"] as Dictionary).get("1", {}) as Dictionary).get("after"),
			{"position": {"at": [0, -0.5, 0], "was": [0, 0, 0]}, "size": {"cells": [1, 2]}, "server_id": "5001"}),
		"a three-line plan runs each line from where the one before left things: %s" % [planned["diff"]])
	check(JSON.stringify(overlay.data, "", true) == before and ops.cell_now("1") == Vector3i(0, 0, 0), "and leaves the real overlay untouched")
	check(int(after.get("jumps", -1)) >= 0 and after.get("warnings") is Array and after.get("stale") is Array, "and measures the map laid out after it: %s" % [after.keys()])
	print("  a plan of 3 lines on the made-up map in %d ms, %d jumps after it" % [plan_ms, int(after.get("jumps", -1))])
	# The same lines typed one by one, then taken back.
	var typed: Dictionary = {"rooms": {}, "spaces": {}}
	var chosen: EditSelection = sel.copy()
	for line: String in lines:
		var result: GeometryOps.OpResult = ops.run(line, chosen)
		check(result.ok, "%s runs: %s" % [line, result.message])
		ops.write(result.diff)
		GeometryOps.merge_diff(typed, result.diff)
		chosen = result.selection
	var typed_entry: Dictionary = overlay.room_entry("1")
	ops.write(typed, true)
	check(OverlayIO.same(overlay.room_entry("1"), entry_before), "the typed lines are taken back")
	var applied: Dictionary = ops.apply(lines, sel)
	check(bool(applied["ok"]) and bool(applied["applied"]) and OverlayIO.same(applied["diff"], typed) and OverlayIO.same(overlay.room_entry("1"), typed_entry),
		"apply writes the same diff as the lines typed: %s against %s" % [applied["diff"], typed])
	ops.write(applied["diff"], true)
	check(JSON.stringify(overlay.data, "", true) == before, "and its diff taken back leaves the overlay as it was")
	# A script refused at its second line: nothing planned after it, nothing written.
	var bad: Array[String] = ["select mume:5001", "mincx nonsense", "msize 1 2"]
	var refused_plan: Dictionary = ops.plan(bad, sel)
	var steps: Array = refused_plan["steps"]
	check(not bool(refused_plan["ok"]) and steps.size() == 2 and (steps[1]["result"] as GeometryOps.OpResult).code == &"bad_args"
		and (refused_plan["after"] as Dictionary).is_empty(), "a plan stops at its refused second line: %s" % [steps.size()])
	var refused_apply: Dictionary = ops.apply(bad, sel)
	check(not bool(refused_apply["ok"]) and not bool(refused_apply["applied"]) and JSON.stringify(overlay.data, "", true) == before,
		"and applied, writes nothing")
	# A space made by one line is laid out before the next line works on it, as the explorer holds that line
	# for the layout: without it, ssize would be refused, the new space not laid out.
	relayout()
	var making: Array[String] = ["select mume:5060 mume:5061", "snew The Hollow Again", "ssize 2 1"]
	var made: Dictionary = ops.plan(making, sel)
	var hollow: Dictionary = ((made["diff"]["spaces"] as Dictionary).get("space:the-hollow-again", {}) as Dictionary).get("after", {})
	check(bool(made["ok"]) and int(made["laid_out"]) == 1 and hollow.get("display") == "hidden"
		and OverlayIO.same(SpaceSchema.front_said(hollow).get("size"), [2.0, 1.0]) and JSON.stringify(overlay.data, "", true) == before,
		"a plan lays the copy out after snew, so the next line finds the space: %s %s" % [made["laid_out"], made["steps"].map(func(s: Dictionary) -> String: return (s["result"] as GeometryOps.OpResult).message)])
	var made_applied: Dictionary = ops.apply(making, sel)
	check(bool(made_applied["applied"]) and OverlayIO.same(made_applied["diff"], made["diff"]) and overlay.space_entry("space:the-hollow-again").get("display") == "hidden",
		"and apply writes what the plan said: %s" % [made_applied["diff"]])
	ops.write(made_applied["diff"], true)
	ops.laid_out_again(map.layout)
	check(JSON.stringify(overlay.data, "", true) == before, "and taken back, the overlay is as it was")
	var bare: Dictionary = ops.plan(["mselect 1"], sel)
	check(not bool(bare["ok"]) and ((bare["steps"] as Array)[0]["result"] as GeometryOps.OpResult).code == &"bad_args"
		and bool(ops.plan(["mselect 1"], sel, true)["ok"]), "a script's bare id is refused, and taken where the explorer allows it")
