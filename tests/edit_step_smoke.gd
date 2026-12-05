# tier: fast
extends "res://tests/test_support.gd"

# One EditStep (ARCH.24, src/runtime/features/edit/edit_step.gd): the step an operation answers and its undo, the one walk over the
# diff's groups that the explorer's undo stack and the shell tool's journal (tools/geo_tool.gd) both go through.
#
# On a made-up street, with scratch copies of the overlay and of heights_hand.json (never the shipped files):
#   - the bug: `geo apply` of mstorey, then `geo undo`, leaves the overlay AND the heights file byte for byte as they were
#     (it left the height statement in the committed file); a heights file laid out by hand is given back as it was;
#   - the contract: for every group GeometryOps.DIFF_GROUPS lists, an apply, a journal written and read back, an undo, leaves
#     every file the step touched byte for byte as before; a group the test has no script for fails, as one EditStep lacks;
#   - where the overlay changed elsewhere since, undo takes back the entries and the height statements it touched;
#   - an entry written before heights existed (no heights, no "files") still undoes its rooms;
#   - the undo stack (UndoRedo) takes the same step done and back, heights included.
#
#   ./run.sh --headless --script tests/edit_step_smoke.gd

const GeoTool = preload("res://tools/geo_tool.gd")
const GeoJournal = preload("res://tools/lib/geo_journal.gd")
const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "exits": {"east": "2"}},
	"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1", "east": "3"}},
	"3": {"cell": Vector3i(2, 0, 0), "exits": {"west": "2"}},
}
const HEIGHTS: Dictionary = {"schema": 1, "_comment": ["the hand's height statements"], "statements": [
	{"id": "HS.4", "kind": "above", "rooms": ["3", "2"], "by_at_least": 2.5, "reason": "a rise", "author": "the user", "made": "2026-10-17"}]}
## One script for each group of the diff: what makes a step that holds it.
const SCRIPTS: Dictionary = {
	"rooms": "mselect mume:1001\nmsetz 1",
	"spaces": "mselect mume:1001 mume:1002\nsnew The Pair",
	"heights": "mselect mume:1002\nmstorey 2",
}

var scratch: Array[String] = []
var serial: int = 0

func run() -> void:
	for group: String in GeometryOps.DIFF_GROUPS:
		check(SCRIPTS.has(group), "the test has a script for the diff group %s" % group)
	check_bug()
	check_hand_laid_file()
	for group: String in GeometryOps.DIFF_GROUPS:
		if SCRIPTS.has(group):
			check_group(group)
	check_changed_elsewhere()
	check_old_entry()
	check_undo_stack()
	for file: String in scratch:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Edit step smoke: " + ("FAILED" if checks_failed() else "ok"))
	end_test(1 if checks_failed() else 0)

func checks_failed() -> bool:
	return failed

var failed: bool = false

## A tool on the made-up street with scratch copies: {"tool", "overlay_file", "heights_file", "journal"}.
func world(heights_text: String) -> Dictionary:
	serial += 1
	var map: MapCatalogue = made_up_catalogue(ROOMS)
	var stem: String = "user://edit-step-%d-%d" % [OS.get_process_id(), serial]
	var overlay_file: String = stem + "-overlay.json"
	var heights_file: String = stem + "-heights.json"
	var journal: String = stem + "-journal"
	scratch.append_array([overlay_file, heights_file])
	AtomicFile.write_text(overlay_file, OverlayIO.layout({"schema": 2, "world": "mume", "rooms": {}, "spaces": {}}))
	AtomicFile.write_text(heights_file, heights_text)
	var overlay := MapOverlay.new()
	var files: Array[String] = [overlay_file]
	check(OverlayIO.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, overlay.room_positions())
	var tool := GeoTool.new()
	tool.journal.dir = journal
	tool.heights_path = heights_file
	tool.use_world(map, overlay, overlay_file)
	tool.layers = files
	var dir := DirAccess.open(journal)
	if dir != null:
		for name: String in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(journal + "/" + name))
	return {"tool": tool, "overlay_file": overlay_file, "heights_file": heights_file, "journal": journal}

static func bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)

static func laid(document: Dictionary) -> String:
	return JSON.stringify(document, "\t", false) + "\n"

func clean_journal(journal: String) -> void:
	var dir := DirAccess.open(journal)
	if dir != null:
		for name: String in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(journal + "/" + name))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(journal))

func check_bug() -> void:
	var w: Dictionary = world(laid(HEIGHTS))
	var tool: Variant = w["tool"]
	var overlay_before: PackedByteArray = bytes(w["overlay_file"])
	var heights_before: PackedByteArray = bytes(w["heights_file"])
	var applied: Dictionary = tool.apply_script(SCRIPTS["heights"])
	check(bool(applied.get("written", false)), "mstorey is applied: %s" % [applied])
	check(bytes(w["heights_file"]) != heights_before, "the apply put a statement in the heights file")
	var journal_entries: Array[GeoJournal.Entry] = tool.journal.entries_for(ProjectSettings.globalize_path(tool.edited))
	var entry: GeoJournal.Entry = journal_entries[0] if not journal_entries.is_empty() else GeoJournal.Entry.new()
	check((entry.after.get("heights", []) as Array).size() == 2 and (entry.before.get("heights", []) as Array).size() == 1,
		"the journal keeps the height statements, before and after: %s" % [entry.after])
	var undone: Dictionary = tool.undo()
	check(bool(undone.get("ok", false)), "undo is taken: %s" % [undone])
	check(bytes(w["overlay_file"]) == overlay_before, "undo leaves the overlay byte for byte as it was")
	check(bytes(w["heights_file"]) == heights_before, "undo leaves the heights file byte for byte as it was")
	check(OpsHeights.statements(tool.ops).size() == 1, "and the ops read the file as it is: %d statements" % OpsHeights.statements(tool.ops).size())
	clean_journal(w["journal"])

func check_hand_laid_file() -> void:
	var w: Dictionary = world(JSON.stringify(HEIGHTS))
	var tool: Variant = w["tool"]
	var heights_before: PackedByteArray = bytes(w["heights_file"])
	check(bool(tool.apply_script(SCRIPTS["heights"]).get("written", false)), "mstorey on a file laid out by hand")
	check(bool(tool.undo().get("ok", false)) and bytes(w["heights_file"]) == heights_before, "undo gives a hand-laid heights file back as it was")
	clean_journal(w["journal"])

## The contract for one group: a journal round trip leaves every file the step touched byte for byte.
func check_group(group: String) -> void:
	var w: Dictionary = world(laid(HEIGHTS))
	var tool: Variant = w["tool"]
	var before: Dictionary = {w["overlay_file"]: bytes(w["overlay_file"]), w["heights_file"]: bytes(w["heights_file"])}
	var applied: Dictionary = tool.apply_script(SCRIPTS[group])
	check(bool(applied.get("written", false)), "%s: the script is applied: %s" % [group, applied])
	var entries: Array[GeoJournal.Entry] = tool.journal.entries_for(ProjectSettings.globalize_path(tool.edited))
	check(not entries.is_empty(), "%s: a journal entry is kept" % group)
	if entries.is_empty():
		return
	var entry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(entries[0].path))
	var step: EditStep = EditStep.from_json(entry, func(key: String) -> String: return SpaceNesting.resolve_key(tool.catalogue.layout, key))
	check(step.diff.has(group) and (group == "heights" or not (step.diff[group] as Dictionary).is_empty()),
		"%s: the step read back from the journal holds the group" % group)
	check(bool(tool.undo().get("ok", false)), "%s: undo is taken" % group)
	for file: String in before:
		check(bytes(file) == before[file], "%s: %s is byte for byte as before" % [group, file.get_file()])
	clean_journal(w["journal"])

func check_changed_elsewhere() -> void:
	var w: Dictionary = world(laid(HEIGHTS))
	var tool: Variant = w["tool"]
	check(bool(tool.apply_script(SCRIPTS["heights"]).get("written", false)), "elsewhere: mstorey applied")
	check(bool(tool.apply_script("mselect mume:1003\nmsetz 1").get("written", false)), "elsewhere: another step applied")
	# The newest entry undone leaves the first's: both are the file's, and the second's md5 holds.
	check(bool(tool.undo().get("ok", false)), "elsewhere: the second step undone")
	# A change to the heights file by another hand: its statements no longer are what the apply wrote.
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(w["heights_file"]))
	(doc["statements"] as Array).append({"id": "HS.99", "kind": "level", "rooms": ["1", "3"]})
	AtomicFile.write_text(w["heights_file"], laid(doc))
	var refused: Dictionary = tool.undo()
	check(not bool(refused.get("ok", true)) and "heights" in str(refused.get("error", "")), "a heights file changed since is refused, nothing undone: %s" % [refused])
	check((JSON.parse_string(FileAccess.get_file_as_string(w["heights_file"]))["statements"] as Array).size() == 3, "and the statements stay as they are")
	clean_journal(w["journal"])
	# The overlay changed elsewhere: the entries and the statements are taken back, the rest of the file kept.
	var v: Dictionary = world(laid(HEIGHTS))
	var other: Variant = v["tool"]
	check(bool(other.apply_script(SCRIPTS["heights"]).get("written", false)), "elsewhere: mstorey applied again")
	var text: String = FileAccess.get_file_as_string(v["overlay_file"])
	AtomicFile.write_text(v["overlay_file"], text.replace("\"spaces\": {}", "\"spaces\": {}") + "\n")
	var undone: Dictionary = other.undo()
	check(bool(undone.get("ok", false)), "the overlay changed since: undo is taken: %s" % [undone])
	check(OpsHeights.statements(other.ops).size() == 1 and bytes(v["heights_file"]) == laid(HEIGHTS).to_utf8_buffer(),
		"and the height statements are back as they were: %s" % [OpsHeights.statements(other.ops)])
	clean_journal(v["journal"])

func check_old_entry() -> void:
	var w: Dictionary = world(laid(HEIGHTS))
	var tool: Variant = w["tool"]
	var overlay_before: PackedByteArray = bytes(w["overlay_file"])
	check(bool(tool.apply_script(SCRIPTS["rooms"]).get("written", false)), "old entry: a rooms step applied")
	var entries: Array[GeoJournal.Entry] = tool.journal.entries_for(ProjectSettings.globalize_path(tool.edited))
	var entry: Dictionary = entries[0].to_dict()
	entry.erase("files")
	for side: String in ["before", "after"]:
		(entry[side] as Dictionary).erase("heights")
	AtomicFile.write_text(entries[0].path, JSON.stringify(entry, "\t", true) + "\n")
	check(bool(tool.undo().get("ok", false)) and bytes(w["overlay_file"]) == overlay_before, "an entry written before heights existed still undoes")
	clean_journal(w["journal"])

func check_undo_stack() -> void:
	# The file as OpsHeights.store() lays it out (a number read from JSON is a float: "schema": 1.0), so that its bytes can be compared.
	var w: Dictionary = world(laid(JSON.parse_string(laid(HEIGHTS))))
	var tool: Variant = w["tool"]
	var ops: GeometryOps = tool.ops
	var result: GeometryOps.OpResult = ops.run("mselect mume:1002", EditSelection.new())
	var made: GeometryOps.OpResult = ops.run("mstorey 2", result.selection)
	check(made.ok and made.diff.has("heights"), "the undo stack: mstorey answers a step with heights: %s" % made.message)
	var step: EditStep = EditStep.of(made.diff)
	check(not step.is_empty() and ops.step_files(step).size() == 1, "the step is not empty and says the file it writes")
	var heights_before: PackedByteArray = bytes(w["heights_file"])
	var history := UndoRedo.new()
	history.create_action("mstorey")
	history.add_do_method(step.apply.bind(ops, false))
	history.add_undo_method(step.apply.bind(ops, true))
	history.commit_action()
	check(OpsHeights.statements(ops).size() == 2, "done through the stack: two statements")
	history.undo()
	check(OpsHeights.statements(ops).size() == 1 and bytes(w["heights_file"]) == heights_before, "undone through the stack: the file as it was")
	history.redo()
	check(OpsHeights.statements(ops).size() == 2, "redone: two statements")
	history.free()
	clean_journal(w["journal"])
