# tier: fast
extends "res://tests/test_support.gd"

# The engine's error ring (FEAT.505 slice 5b, src/runtime/core/error_ring.gd), the system report (system_report.gd) and
# the bug ticket that carries both (MapeditRequest.attach_bug_report()). Pins the rules any correct ring keeps:
#   - past ErrorRing.SIZE the oldest entry is dropped, and counted;
#   - an error raised with push_error and one raised by a bad engine call (get_node of a missing node) both land in it,
#     each with a backtrace line naming this script, and so does one raised on another thread;
#   - an entry is at most ErrorRing.ENTRY_LIMIT characters, and carries no home, user or project folder, no web link and
#     no quoted value (a name, a typed line);
#   - redaction as pure strings (ErrorRing.redactions_from() with made-up folders and names): either slash, any case,
#     the bare folder, %20 spaces, the user's name as a path segment outside the home;
#   - a change request carries neither; a bug ticket carries `system` (versions, system, graphics, screen) and the
#     ring's entries, no absolute path of this machine and not its host name, stays under MapeditRequest.REQUEST_BUDGET
#     even with backslashes, and gets no engine_errors when the request alone is over it.
# The backtrace checks run on the debug binary the tests use; that a release export has them too (project.godot's
# always_track_call_stacks) is checked on the test machine with an export, not here.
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
	var bad_call: String = first_with(entries, "Node not found")
	var threaded: String = first_with(entries, "ring smoke thread")
	check(not pushed.is_empty(), "push_error lands in the ring: %s" % [entries])
	check(pushed.contains(SCRIPT_LINE), "push_error's entry has a backtrace line of this script: %s" % pushed)
	check(not bad_call.is_empty(), "a bad call's engine error lands in the ring: %s" % [entries])
	check(bad_call.contains(SCRIPT_LINE), "the bad call's entry has a backtrace line of this script: %s" % bad_call)
	check(not threaded.is_empty() and threaded.contains(SCRIPT_LINE),
		"an error raised on another thread lands in the ring with its backtrace line: %s" % [entries])
	var parent: String = first_with(entries, "add child")
	check(parent.contains("Can't add child '_' to '_', already has a parent '_'.") and not parent.contains("Frodo")
		and not parent.contains("Room") , "an apostrophe in a word is no quote; the quoted names go: %s" % parent)
	var doesnt: String = first_with(entries, "ring smoke it doesn't")
	check(doesnt.contains("ring smoke it doesn't fit, nothing quoted"), "a message with only an apostrophe keeps its words: %s" % doesnt)
	for said: String in ["ring smoke IoQueue", "ring smoke kept", "ring smoke windows"]:
		var named: String = first_with(entries, said)
		check(not named.is_empty() and not named.containsn("samwise") and named.contains(".json"),
			"a profile's folder under user://profiles/ is blanked, its file kept: %s" % named)
	var quoted: String = first_with(entries, "ring smoke quoted")
	check(not quoted.is_empty() and not quoted.contains("Frodo") and not quoted.contains("hello there")
		and not bad_call.contains("ring-smoke-missing"), "quoted values are blanked: %s | %s" % [quoted, bad_call])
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

	var versions: Dictionary = {"client": "0.0.0-smoke", "world_pack": "smoke-key"}
	var change: Dictionary = {"schema_version": 1, "kind": MapeditRequest.KIND_CHANGE, "description": "ring smoke change"}
	MapeditRequest.attach_bug_report(change, ring, versions)
	check(not change.has("engine_errors") and not change.has("system"), "a change request carries no errors and no system report")
	var request: Dictionary = {"schema_version": 1, "kind": MapeditRequest.KIND_BUG, "description": "ring smoke ticket",
		"context": {"overlay_path": "data/x.json"}}
	MapeditRequest.attach_bug_report(request, ring, versions)
	var system: Dictionary = request.get("system", {})
	check(str((system.get("versions", {}) as Dictionary).get("client", "")) == "0.0.0-smoke"
		and not str((system.get("versions", {}) as Dictionary).get("engine", "")).is_empty()
		and int((system.get("system", {}) as Dictionary).get("cores", 0)) > 0 and system.has("graphics") and system.has("screen"),
		"a bug ticket carries the versions, the system, the graphics and the screen: %s" % [system])
	var host: String = OS.get_environment("COMPUTERNAME")
	if host.is_empty() and FileAccess.file_exists("/etc/hostname"):
		host = FileAccess.get_file_as_string("/etc/hostname").strip_edges()
	check(host.length() < 4 or not JSON.stringify(system).contains(host), "the system report does not name the host")
	var text: String = JSON.stringify(request)
	var report: Dictionary = request.get("engine_errors", {})
	var kept: Array = report.get("kept", [])
	check(kept.size() == entries.size() and kept == Array(entries), "the report carries the whole ring: %d of %d" % [kept.size(), entries.size()])
	check(text.contains("ring smoke pushed") and text.contains("Node not found") and text.contains("error_ring_smoke.gd:"),
		"the report text holds the ring's errors and their backtraces")
	check(machine_path(text, home, user_folder, project_folder).is_empty(),
		"the report text carries no absolute path of this machine: %s" % machine_path(text, home, user_folder, project_folder))
	check(text.to_utf8_buffer().size() <= MapeditRequest.REQUEST_BUDGET, "the request stays under its budget: %d bytes" % text.length())

	var small: Dictionary = ring.report(JSON.stringify(entries[entries.size() - 1]).to_utf8_buffer().size() + 1)
	var small_kept: Array = small.get("kept", [])
	check(small_kept.size() == 1 and str(small_kept[0]) == entries[entries.size() - 1],
		"a small budget keeps the newest entry only: %s" % [small_kept])
	check(int(small.get("older_dropped", -1)) == entries.size() - 1 + ring.dropped(),
		"and counts the older ones as dropped: %s" % small.get("older_dropped"))
	var none: Dictionary = {"kind": MapeditRequest.KIND_BUG, "description": "no ring"}
	MapeditRequest.attach_errors(none, ErrorRing.new())
	check(not none.has("engine_errors"), "an empty ring adds nothing to a request")
	var full: Dictionary = {"kind": MapeditRequest.KIND_BUG, "description": "d".repeat(MapeditRequest.REQUEST_BUDGET)}
	MapeditRequest.attach_bug_report(full, ring, versions)
	check(not full.has("engine_errors") and not full.has("system"), "a request already over the budget gets neither at all")
	check_backslash_budget()
	check_redaction()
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
	push_error("ring smoke quoted 'Frodo' said \"hello there\"")
	push_error("Can't add child 'Frodo' to 'Room', already has a parent 'X'.")
	push_warning("ring smoke it doesn't fit, nothing quoted")
	push_warning("ring smoke IoQueue: could not write %s (%s)" % [user_folder.path_join("profiles/samwise/profile.json"), "ERR_FILE_CANT_WRITE"])
	push_warning("ring smoke kept %s" % user_folder.path_join("profiles/.deleted/samwise-1796600000/knowledge.json"))
	push_warning("ring smoke windows %s" % (user_folder.replace("/", "\\").trim_suffix("\\") + "\\profiles\\samwise\\profile.json"))
	push_error("ring smoke links https://a.example http://b.example HTTPS://c.example https://d.example")
	var thread := Thread.new()
	thread.start(func() -> void:
		push_error("ring smoke thread"))
	thread.wait_to_finish()

## A ring of backslash-heavy entries (each doubles in JSON) attached to a request near the budget stays under it.
func check_backslash_budget() -> void:
	var ring := ErrorRing.new()
	OS.add_logger(ring)
	for i: int in ErrorRing.SIZE:
		push_warning("ring smoke slashes %d %s" % [i, "\\\t".repeat(150)])
	OS.remove_logger(ring)
	var request: Dictionary = {"kind": MapeditRequest.KIND_BUG, "description": "d".repeat(MapeditRequest.REQUEST_BUDGET / 2)}
	MapeditRequest.attach_bug_report(request, ring, {"client": "0.0.0-smoke"})
	var size: int = JSON.stringify(request).to_utf8_buffer().size()
	check(request.has("engine_errors") and size <= MapeditRequest.REQUEST_BUDGET,
		"backslashes and tabs are counted as JSON writes them: %d bytes, budget %d" % [size, MapeditRequest.REQUEST_BUDGET])

## Redaction as pure strings, with made-up folders and names (not this machine's).
const H := "/" + "home/"
const U := "/" + "Users/"


func check_redaction() -> void:
	var pairs: PackedStringArray = ErrorRing.redactions_from("/srv/game/indemma/",
		H + "Alice/.local/share/godot/app_userdata/Indemma/",
		PackedStringArray([H + "Alice", "C:\\Users\\John Smith", "/data/xdg-store"]), PackedStringArray(["Alice", "John Smith"]))
	var cases: Dictionary[String, String] = {
		"C:\\Users\\John Smith\\AppData\\x.txt": "~",
		"c:\\users\\john smith\\x.txt": "~",
		"file:///C:" + U + "John%20Smith/x.gd": "~",
		"D:\\Work\\John Smith\\x.gd": "\\~\\",
		"/media/Alice/usb/x.txt": "/media/~/usb",
		"/run/media/Alice": "/run/media/~",
		"/media/Alice. then": "/media/~. then",
		"[/media/Alice]": "/media/~]",
		"C:\\Users\\JOHNSM~1\\AppData\\Local\\Temp\\x": "\\Users\\~\\AppData",
		U + "bob/Library/x": U + "~/Library",
		"/data/xdg-store/godot/x": "~/godot",
		"the folder /srv/game/indemma": "res://",
		"\\srv\\game\\indemma\\a.gd": "res://a.gd",
		H + "Alice/.local/share/godot/app_userdata/Indemma/logs/x": "user:" + "//logs/x",
		H + "alice/notes": "~/notes",
	}
	for raw: String in cases:
		var out: String = ErrorRing.redact(raw, pairs)
		var low: String = out.to_lower()
		check(out.contains(cases[raw]) and not low.contains("alice") and not low.contains("john") and not low.contains("srv")
			and not low.contains("xdg-store"), "redacted %s -> %s (wants %s)" % [raw, out, cases[raw]])
	check_eq(ErrorRing.blank_quotes("key 'Frodo' and \"a b\" then 'open"), "key '_' and \"_\" then '_", "quoted spans are blanked")
	check_eq(ErrorRing.blank_quotes("Can't add child 'Frodo' to 'Room', already has a parent 'X'."),
		"Can't add child '_' to '_', already has a parent '_'.", "an apostrophe between letters is a word's")
	check_eq(ErrorRing.blank_quotes("it doesn't fit"), "it doesn't fit", "a lone word's apostrophe blanks nothing")
	# A folder or name is replaced only where it ends: a longer name that starts with it stays.
	for kept: String in ["/data/xdg-store2/x", "/media/Alicette/x"]:
		check_eq(ErrorRing.redact(kept, pairs), kept, "a longer name is not eaten: %s" % kept)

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
