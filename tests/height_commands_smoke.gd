# tier: fast
extends "res://tests/test_support.gd"

# The world's heights in words (FEAT.81, OpsHeights) on a made-up map: mstorey and mheight write the hand's height
# statements, each one step undone as the others, and list each as "needs bake" until a bake has seen it.
#
# The map is a street 1-2-3-4 (y 0) and a tunnel 10-11 north of 2 and 3, made a space. The statements go to a scratch
# copy of a heights_hand.json with one statement the "last bake" (layout.story) saw, HS.4.
#   - mheight above B [by U], level B, at U write one statement each, the next id, the reason after --, the line typed
#     as evidence; the same kind again for the room (and B) replaces it; mheight off takes the room's out;
#   - mstorey N puts the room on storey N (its position, as msetz) and writes a storey statement;
#   - bare mheight lists the room's statements, the new ones "needs bake", HS.4 as the bake held it;
#   - a room of a space, a bad word, B the room itself, are refused; the file keeps its other keys and its tabs;
#   - the diff's "heights" is undone by GeometryOps.write(diff, true); a plan's copy never writes the file.
#
#   ./run.sh --headless --script tests/height_commands_smoke.gd

var failed: bool = false
var scratch: Array[String] = []

const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "exits": {"east": "2"}},
	"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1", "east": "3", "north": "10"}},
	"3": {"cell": Vector3i(2, 0, 0), "exits": {"west": "2", "east": "4", "north": "11"}},
	"4": {"cell": Vector3i(3, 0, 0), "exits": {"west": "3"}},
	"10": {"cell": Vector3i(1, 1, 0), "terrain": "TUNNEL", "exits": {"south": "2", "east": "11"}},
	"11": {"cell": Vector3i(2, 1, 0), "terrain": "TUNNEL", "exits": {"south": "3", "west": "10"}},
}
const FILE: Dictionary = {"schema": 1, "_comment": ["the hand's height statements"], "statements": [
	{"id": "HS.4", "kind": "above", "rooms": ["4", "3"], "by_at_least": 2.5, "storey": false, "reason": "a rise", "author": "the user", "made": "2026-10-17"}]}

func run() -> void:
	var map: MapCatalogue = made_up_catalogue(ROOMS)
	var path: String = "user://height-commands-%d.json" % OS.get_process_id()
	scratch.append(path)
	AtomicFile.write_text(path, JSON.stringify(FILE, "\t", false) + "\n")
	var overlay := MapOverlay.new()
	var files: Array[String] = []
	check(OverlayMerge.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var story := HeightStory.new()
	story.data = {"statements": [{"id": "HS.4", "held": true, "why": ""}]}
	map.layout.story = story
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	ops.heights_path = path
	var sel := EditSelection.new()
	sel.body = "2"
	sel.looked_at = "2"
	var tunnel: GeometryOps.OpResult = ops.run("mselect mume:1010 mume:1011", sel)
	var made: GeometryOps.OpResult = ops.run("snew The Tunnel", tunnel.selection)
	check(made.ok, "the tunnel is made a space: %s" % made.message)
	ops.write(made.diff)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	ops.laid_out_again(map.layout)
	sel.looked_at = "2"

	check(OpsHeights.needs_bake(ops).is_empty(), "nothing needs a bake before an edit")
	var above: GeometryOps.OpResult = step(ops, "mheight above mume:1001 by 3 -- the shop stands over the lane", sel, "mheight above")
	var list: Array = OpsHeights.statements(ops)
	var last: Dictionary = list[list.size() - 1]
	check(list.size() == 2 and str(last["id"]) == "HS.5" and str(last["kind"]) == "above" and last["rooms"] == ["2", "1"] and float(last["by_at_least"]) == 3.0
		and str(last["reason"]) == "the shop stands over the lane" and str(last["evidence"]) == "mheight above mume:1001 by 3" and str(last["author"]) == "the user",
		"mheight above writes HS.5, room 2 over room 1 by 3, the reason and the line: %s" % [last])
	check("needs bake" in above.message, "said to need a bake: %s" % above.message)
	var raw: String = FileAccess.get_file_as_string(path)
	check(raw.begins_with("{\n\t\"schema\"") and "\"_comment\"" in raw, "the file keeps its other keys and its tabs: %s" % raw.left(60))
	step(ops, "mheight above mume:1001", sel, "mheight above again")
	list = OpsHeights.statements(ops)
	check(list.size() == 2 and str(list[1]["id"]) == "HS.6" and not (list[1] as Dictionary).has("by_at_least") and str(list[1]["reason"]) == "set in the editor: mheight above mume:1001",
		"the same kind for the same rooms is replaced, the bake's default by, the line its reason: %s" % [list])
	step(ops, "mheight level mume:1004", sel, "mheight level")
	var at: GeometryOps.OpResult = step(ops, "mheight at 62.25", sel, "mheight at")
	list = OpsHeights.statements(ops)
	check(list.size() == 4 and str(list[3]["kind"]) == "at" and is_equal_approx(float(list[3]["height"]), 62.3), "mheight at writes the floor in units: %s" % [list[3]])
	check(OpsHeights.needs_bake(ops).size() == 3, "three statements need a bake: %d" % OpsHeights.needs_bake(ops).size())
	var report: GeometryOps.OpResult = ops.run("mheight", sel)
	check(report.ok and GeometryOps.diff_empty(report.diff) and "HS.4" not in report.message and "HS.6 above 2 1" in report.message and "needs bake" in report.message
		and "3 statements of the map need a bake" in report.message, "bare mheight lists the room's, needing a bake: %s" % report.message)
	sel.looked_at = "4"
	var held: GeometryOps.OpResult = ops.run("mheight", sel)
	check("HS.4 above 4 3: a rise (held)" in held.message, "and one the bake saw, as it held it: %s" % held.message)
	sel.looked_at = "2"
	# Undone by the diff's before.
	ops.write(at.diff, true)
	check(OpsHeights.statements(ops).size() == 3, "the step undone takes HS.8 out again")
	ops.write(at.diff)
	step(ops, "mheight off", sel, "mheight off")
	check(OpsHeights.statements(ops).size() == 1, "mheight off takes the room's three out: %s" % [OpsHeights.statements(ops)])
	refusals(ops, sel)
	storey(ops, map, overlay, sel)
	planned(ops, path, sel)
	for file: String in scratch:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Height commands smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func step(ops: GeometryOps, line: String, sel: EditSelection, what: String) -> GeometryOps.OpResult:
	var result: GeometryOps.OpResult = ops.run(line, sel)
	check(result.ok and not GeometryOps.diff_empty(result.diff), "%s: %s" % [what, result.message])
	if result.ok:
		ops.write(result.diff)
	return result

func refusals(ops: GeometryOps, sel: EditSelection) -> void:
	for pair: Array in [["mheight above", &"bad_args"], ["mheight below mume:1001", &"bad_args"], ["mheight above mume:1001 by -1", &"bad_args"],
			["mheight level mume:1001 by 2", &"bad_args"], ["mheight at", &"bad_args"], ["mheight above mume:1002", &"invalid_value"],
			["mheight above mume:1099", &"no_such_room"], ["mheight above mume:1010", &"not_in_frame"], ["mstorey", &"bad_args"], ["mstorey 1.5", &"bad_args"]]:
		var result: GeometryOps.OpResult = ops.run(str(pair[0]), sel)
		check(not result.ok and result.code == pair[1], "%s is refused with %s: %s %s" % [pair[0], pair[1], result.code, result.message])
	var inside := sel.copy()
	inside.looked_at = "10"
	var result: GeometryOps.OpResult = ops.run("mstorey 1", inside)
	check(not result.ok and result.code == &"not_in_frame", "mstorey of a room of a space is refused: %s %s" % [result.code, result.message])

func storey(ops: GeometryOps, map: MapCatalogue, overlay: MapOverlay, sel: EditSelection) -> void:
	step(ops, "mstorey 1 -- the loft is up a storey", sel, "mstorey 1")
	var list: Array = OpsHeights.statements(ops)
	var last: Dictionary = list[list.size() - 1]
	check(str(last["kind"]) == "storey" and last["rooms"] == ["2"] and int(last["storey"]) == 1, "mstorey writes a storey statement: %s" % [last])
	var position: Dictionary = overlay.room_entry("2").get("position", {})
	check(position.get("at") is Array and int((position["at"] as Array)[2]) == 1, "and the room's position on storey 1, as msetz: %s" % [position])
	step(ops, "mstorey 2", sel, "mstorey 2")
	var storeys: int = 0
	for statement: Variant in OpsHeights.statements(ops):
		storeys += 1 if str((statement as Dictionary)["kind"]) == "storey" else 0
	check(storeys == 1, "a second mstorey replaces the room's first: %d" % storeys)

func planned(ops: GeometryOps, path: String, sel: EditSelection) -> void:
	var before: String = FileAccess.get_file_as_string(path)
	var plan: Dictionary = ops.plan(["mheight at 70"], sel)
	check(bool(plan["ok"]), "a plan of mheight runs: %s" % [plan.get("steps", [])])
	check(FileAccess.get_file_as_string(path) == before, "and never writes the file")
