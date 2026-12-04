class_name ErrorRing
extends Logger

# The engine's errors and warnings of this run, with their script backtraces, kept in a small ring in memory (FEAT.505
# slice 5b), so that a player's #createticket carries what went wrong before it (MapeditRequest.attach_errors(): the
# request's `engine_errors`). One owner (facts row report.engine_errors): MapExplorer builds the ring and adds it to
# the engine's loggers (OS.add_logger) only when it is the game itself, and removes it as it leaves the tree.
#
# Godot calls _log_error() on whichever thread raised the error, at the moment it is raised: everything here is under
# one Mutex (a Godot Mutex is recursive), allocates only the one entry's text, prints nothing and raises nothing; an
# error raised while an entry is being written on the same thread is dropped, never logged into the ring again.
# print() and printerr() lines (_log_message) are not kept: they carry MUME's text and the transcript's.
#
# Nothing of the player's machine is kept as it was: the project's folder becomes res://, the user folder user://,
# the home folder ~ (HOME, USERPROFILE), and a web link loses its scheme's slashes (hxxp://), so that the Worker's
# link limit never refuses a request for an error's words. Release builds have script backtraces because
# project.godot tracks call stacks always (debug/settings/gdscript/always_track_call_stacks).

## The most entries kept; a new one past it drops the oldest.
const SIZE: int = 12
## The most characters of one entry (message, where, backtrace) after redaction; the rest is cut.
const ENTRY_LIMIT: int = 400
## The most script frames written per entry, most recent first.
const FRAMES: int = 4
const KINDS: PackedStringArray = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"]

var _mutex: Mutex = Mutex.new()
## SIZE slots written round; `_next` is the slot the next entry takes.
var _entries: PackedStringArray = PackedStringArray()
var _next: int = 0
var _kept: int = 0
var _dropped: int = 0
var _inside: bool = false
## What is replaced and by what, in pairs, longest first: read once here, on the thread that builds the ring.
var _redactions: PackedStringArray = ErrorRing.redactions()

func _init() -> void:
	_entries.resize(SIZE)

func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	_mutex.lock()
	if _inside:
		_mutex.unlock()
		return
	_inside = true
	var kind: String = KINDS[error_type] if error_type >= 0 and error_type < KINDS.size() else "ERROR"
	var text: String = "[%.1fs] %s: %s (%s:%d %s)" % [Time.get_ticks_msec() / 1000.0, kind,
		rationale if not rationale.is_empty() else code, file, line, function]
	var frames: int = 0
	for trace: ScriptBacktrace in script_backtraces:
		if trace == null:
			continue
		for i: int in trace.get_frame_count():
			if frames >= FRAMES:
				break
			text += "\n  at %s:%d %s()" % [trace.get_frame_file(i), trace.get_frame_line(i), trace.get_frame_function(i)]
			frames += 1
	text = ErrorRing.redact(text, _redactions)
	if text.length() > ENTRY_LIMIT:
		text = text.left(ENTRY_LIMIT - 3) + "..."
	_entries[_next] = text
	_next = (_next + 1) % SIZE
	if _kept < SIZE:
		_kept += 1
	else:
		_dropped += 1
	_inside = false
	_mutex.unlock()

## The entries kept, oldest first.
func entries() -> PackedStringArray:
	_mutex.lock()
	var out := PackedStringArray()
	for i: int in _kept:
		out.append(_entries[(_next - _kept + i + SIZE) % SIZE])
	_mutex.unlock()
	return out

## How many entries were dropped past SIZE since the start.
func dropped() -> int:
	_mutex.lock()
	var count: int = _dropped
	_mutex.unlock()
	return count

## What a report carries: {"kept": the newest entries whose text fits in `budget` bytes (UTF-8), oldest first,
## "older_dropped": how many older ones it leaves out}; {} when nothing was kept.
func report(budget: int) -> Dictionary:
	var all: PackedStringArray = entries()
	var left_out: int = dropped()
	if all.is_empty():
		return {}
	var kept: Array[String] = []
	var used: int = 0
	for i: int in range(all.size() - 1, -1, -1):
		# Each entry costs its bytes and a JSON string's quotes, comma and escapes, roughly.
		var cost: int = all[i].to_utf8_buffer().size() + 8 + all[i].count("\n") + all[i].count("\"")
		if used + cost > budget:
			left_out += i + 1
			break
		used += cost
		kept.push_front(all[i])
	return {"kept": kept, "older_dropped": left_out}

## The pairs redact() replaces, longest first: the project folder, the user folder, the home folder (both slashes).
static func redactions() -> PackedStringArray:
	var pairs: Array[PackedStringArray] = []
	for named: PackedStringArray in [PackedStringArray([ProjectSettings.globalize_path("res://"), "res://"]),
			PackedStringArray([ProjectSettings.globalize_path("user://"), "user://"])]:
		var folder: String = named[0].trim_suffix("/")
		if folder.length() > 1:
			pairs.append(PackedStringArray([folder + "/", named[1]]))
	for variable: String in ["HOME", "USERPROFILE"]:
		var home: String = OS.get_environment(variable).trim_suffix("/").trim_suffix("\\")
		if home.length() <= 1:
			continue
		for spelt: String in [home, home.replace("\\", "/"), home.replace("/", "\\")]:
			pairs.append(PackedStringArray([spelt, "~"]))
	pairs.sort_custom(func(a: PackedStringArray, b: PackedStringArray) -> bool: return a[0].length() > b[0].length())
	var flat := PackedStringArray()
	for pair: PackedStringArray in pairs:
		flat.append_array(pair)
	flat.append_array(PackedStringArray(["https://", "hxxps://", "http://", "hxxp://"]))
	return flat

## `text` with every pair of `pairs` (redactions()) replaced in order.
static func redact(text: String, pairs: PackedStringArray) -> String:
	var out: String = text
	for i: int in range(0, pairs.size() - 1, 2):
		out = out.replacen(pairs[i], pairs[i + 1]) if pairs[i].begins_with("http") else out.replace(pairs[i], pairs[i + 1])
	return out
