# tier: fast
extends "res://tests/test_support.gd"

# The engine's error ring (FEAT.505 slice 5b, src/runtime/core/error_ring.gd) and the #createticket report that carries
# it (MapeditRequest.attach_errors()). Pins the rules any correct ring keeps:
#   - past ErrorRing.SIZE the oldest entry is dropped, and counted;
#   - an error raised with push_error and one raised by a bad engine call (get_node of a missing node) both land in it,
#     each with a backtrace line naming this script, and so does one raised on another thread;
#   - an entry is at most ErrorRing.ENTRY_LIMIT characters, and carries no home, user or project folder and no web link;
#   - the report a request carries holds the ring's entries, and no absolute path of this machine; a small budget
#     keeps the newest and counts the rest as dropped.
#
#   ./run.sh --headless --script tests/error_ring_smoke.gd

const SCRIPT_LINE: String = "\n  at res://tests/error_ring_smoke.gd:"

var failed: bool = false

func run() -> void:
	check_bound()
	var ring := ErrorRing.new()
	var home: String = OS.get_environment("HOME")
	var user_folder: String = ProjectSettings.globalize_path("user://")
	var project_folder: String = ProjectSettings.globalize_path("res://")
	OS.add_logger(ring)
	raise_errors(home, user_folder)
	OS.remove_logger(ring)

	var entries: PackedStringArray = ring.entries()
	var pushed: String = first_with(entries, "ring smoke pushed")
	var bad_call: String = first_with(entries, "ring-smoke-missing")
	var threaded: String = first_with(entries, "ring smoke thread")
	check(not pushed.is_empty(), "push_error lands in the ring: %s" % [entries])
	check(pushed.contains(SCRIPT_LINE), "push_error's entry has a backtrace line of this script: %s" % pushed)
	check(not bad_call.is_empty(), "a bad call's engine error lands in the ring: %s" % [entries])
	check(bad_call.contains(SCRIPT_LINE), "the bad call's entry has a backtrace line of this script: %s" % bad_call)
	check(not threaded.is_empty(), "an error raised on another thread lands in the ring: %s" % [entries])
	var long_one: String = first_with(entries, "ring smoke long")
	check(not long_one.is_empty() and long_one.length() <= ErrorRing.ENTRY_LIMIT,
		"an entry is cut to ErrorRing.ENTRY_LIMIT: %d characters" % long_one.length())
	var links: String = first_with(entries, "ring smoke links")
	check(not links.is_empty() and not links.containsn("http://") and not links.containsn("https://"),
		"a web link in an error loses its scheme's slashes: %s" % links)
	for entry: String in entries:
		check(machine_path(entry, home, user_folder, project_folder).is_empty(),
			"no entry keeps a folder of this machine (%s): %s" % [machine_path(entry, home, user_folder, project_folder), entry])
	check(pushed.contains("/secret/notes.txt"), "the folder is redacted, the file's own path kept: %s" % pushed)

	var request: Dictionary = {"schema_version": 1, "description": "ring smoke ticket", "context": {"overlay_path": "data/x.json"}}
	MapeditRequest.attach_errors(request, ring)
	var text: String = JSON.stringify(request)
	var report: Dictionary = request.get("engine_errors", {})
	var kept: Array = report.get("kept", [])
	check(kept.size() == entries.size() and kept == Array(entries), "the report carries the whole ring: %d of %d" % [kept.size(), entries.size()])
	check(text.contains("ring smoke pushed") and text.contains("ring-smoke-missing") and text.contains("error_ring_smoke.gd:"),
		"the report text holds the ring's errors and their backtraces")
	check(machine_path(text, home, user_folder, project_folder).is_empty(),
		"the report text carries no absolute path of this machine: %s" % machine_path(text, home, user_folder, project_folder))
	check(text.to_utf8_buffer().size() <= MapeditRequest.REQUEST_BUDGET, "the request stays under its budget: %d bytes" % text.length())

	var small: Dictionary = ring.report(entries[entries.size() - 1].to_utf8_buffer().size() + 20)
	var small_kept: Array = small.get("kept", [])
	check(small_kept.size() == 1 and str(small_kept[0]) == entries[entries.size() - 1],
		"a small budget keeps the newest entry only: %s" % [small_kept])
	check(int(small.get("older_dropped", -1)) == entries.size() - 1 + ring.dropped(),
		"and counts the older ones as dropped: %s" % small.get("older_dropped"))
	var none: Dictionary = {"description": "no ring"}
	MapeditRequest.attach_errors(none, ErrorRing.new())
	check(not none.has("engine_errors"), "an empty ring adds nothing to a request")
	end_test(1 if failed else 0)

## SIZE + 3 entries: the ring keeps the newest SIZE, oldest first, and counts three dropped.
func check_bound() -> void:
	var ring := ErrorRing.new()
	OS.add_logger(ring)
	for i: int in ErrorRing.SIZE + 3:
		push_warning("fill %d " % i)
	OS.remove_logger(ring)
	var kept: PackedStringArray = ring.entries()
	check_eq(kept.size(), ErrorRing.SIZE, "the ring holds at most SIZE entries")
	check(kept.size() > 0 and kept[0].contains("fill 3 ") and kept[kept.size() - 1].contains("fill %d " % (ErrorRing.SIZE + 2)),
		"past its bound the oldest entries are dropped: first %s, last %s" % [kept[0] if kept.size() > 0 else "", kept[kept.size() - 1] if kept.size() > 0 else ""])
	check_eq(ring.dropped(), 3, "the dropped ones are counted")
	check(kept[0].contains("WARNING"), "an entry names its kind: %s" % kept[0])

func raise_errors(home: String, user_folder: String) -> void:
	push_error("ring smoke pushed, reading %s" % user_folder.path_join("secret/notes.txt"))
	var lonely := Node.new()
	lonely.get_node("ring-smoke-missing")
	lonely.free()
	if not home.is_empty():
		push_warning("ring smoke home %s/.config/indemma" % home)
	push_error("ring smoke long " + "x".repeat(600))
	push_error("ring smoke links https://a.example http://b.example HTTPS://c.example https://d.example")
	var thread := Thread.new()
	thread.start(func() -> void: push_error("ring smoke thread"))
	thread.wait_to_finish()

func first_with(entries: PackedStringArray, words: String) -> String:
	for entry: String in entries:
		if entry.contains(words):
			return entry
	return ""

## The first folder of this machine `text` still names, or "".
func machine_path(text: String, home: String, user_folder: String, project_folder: String) -> String:
	for folder: String in [home, user_folder.trim_suffix("/"), project_folder.trim_suffix("/")]:
		if folder.length() > 1 and text.contains(folder):
			return folder
	return ""
