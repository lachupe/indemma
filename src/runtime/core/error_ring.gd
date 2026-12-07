class_name ErrorRing
extends Logger

# The engine's errors and warnings of this run, with their script backtraces, kept in a small ring in memory (FEAT.505
# slice 5b), so that a player's bug ticket carries what went wrong before it (MapeditRequest.attach_errors(): the
# request's `engine_errors`). One owner (facts row report.engine_errors): MapExplorer builds the ring and adds it to
# the engine's loggers (OS.add_logger) only when it is the game itself, as it enters the tree, and removes it as it
# leaves. Only a bug ticket carries the ring (MapeditRequest.carries_bug_report()); a change request does not.
#
# Godot calls _log_error() on whichever thread raised the error, at the moment it is raised: everything here is under
# one Mutex (a Godot Mutex is recursive), allocates only the one entry's text, prints nothing and raises nothing; an
# error raised while an entry is being written on the same thread is dropped, never logged into the ring again.
# print() and printerr() lines (_log_message) are not kept: they carry MUME's text and the transcript's.
#
# Nothing the player typed or is named is kept on purpose: a SCRIPT ERROR keeps only its kind, where and its frames (its
# words quote values: a key, a node's name); any other error's quoted spans are blanked (blank_quotes()). Nothing of
# the player's machine is kept as it was (redactions_from()): the project's folder becomes res://, the user folder
# user://, the home and data folders ~, the user's name as a path segment ~, in any case and either slash, and a web
# link loses its scheme's slashes (hxxp://), so that the Worker's link limit never refuses a request for an error. Release builds have script backtraces because
# project.godot tracks call stacks always (debug/settings/gdscript/always_track_call_stacks).

## The most entries kept; a new one past it drops the oldest.
const SIZE: int = 12
## The most characters of one entry (message, where, backtrace) after redaction; the rest is cut.
const ENTRY_LIMIT: int = 400
## The most characters of an error's own words read, cut before anything else is done with them.
const MESSAGE_LIMIT: int = 2000
## The most script frames written per entry, most recent first.
const FRAMES: int = 4
const KINDS: PackedStringArray = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"]
## The folders whose next folder is a person's (blank_segment_after()).
const HOME_MARKERS: PackedStringArray = ["/home/", "/Users/", "\\Users\\"]
const PROFILE_MARKERS: PackedStringArray = ["user://profiles/.deleted/", "user://profiles\\.deleted\\", "user://profiles/", "user://profiles\\"]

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
	# A SCRIPT ERROR's words quote the values it met (a key, a node's name, a character's): only where it was is kept.
	# Any other error keeps its words with every quoted span blanked, cut first so that a huge one stays cheap here.
	var words: String = ""
	if error_type != ERROR_TYPE_SCRIPT:
		words = " " + ErrorRing.blank_quotes((rationale if not rationale.is_empty() else code).left(MESSAGE_LIMIT))
	var text: String = "[%.1fs] %s:%s (%s:%d %s)" % [Time.get_ticks_msec() / 1000.0, kind, words, file, line, function]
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

## What a report carries: {"kept": the newest entries whose JSON text (escapes and comma counted) fits in `budget`
## bytes, oldest first, "older_dropped": how many older ones it leaves out}; {} when none fits or none was kept.
func report(budget: int) -> Dictionary:
	var all: PackedStringArray = entries()
	var left_out: int = dropped()
	var kept: Array[String] = []
	var used: int = 0
	for i: int in range(all.size() - 1, -1, -1):
		var cost: int = JSON.stringify(all[i]).to_utf8_buffer().size() + 1
		if used + cost > budget:
			left_out += i + 1
			break
		used += cost
		kept.push_front(all[i])
	if kept.is_empty():
		return {}
	return {"kept": kept, "older_dropped": left_out}

## `text` with what stands between two quotes (' or ") replaced by _: the values an error quotes (a name, a typed line,
## a key). An apostrophe between two letters (Can't, doesn't) is a word's, not a quote. An unclosed quote blanks the rest.
static func blank_quotes(text: String) -> String:
	var out: String = ""
	var at: int = 0
	while at < text.length():
		var single: int = ErrorRing.quote_at(text, "'", at)
		var double: int = ErrorRing.quote_at(text, "\"", at)
		var open: int = single if double < 0 or (single >= 0 and single < double) else double
		if open < 0:
			out += text.substr(at)
			break
		var quote: String = text[open]
		out += text.substr(at, open - at) + quote + "_"
		var close: int = ErrorRing.quote_at(text, quote, open + 1)
		if close < 0:
			break
		out += quote
		at = close + 1
	return out

## The first `quote` in `text` from `from` that is a quote: for ', not one between two letters.
static func quote_at(text: String, quote: String, from: int) -> int:
	var at: int = text.find(quote, from)
	while at >= 0 and quote == "'" and at > 0 and at + 1 < text.length() \
			and ErrorRing.is_letter(text[at - 1]) and ErrorRing.is_letter(text[at + 1]):
		at = text.find(quote, at + 1)
	return at

static func is_letter(character: String) -> bool:
	return character.to_upper() != character.to_lower()

## Whether `character` may stand inside a name (letters, digits, _ and -): a folder or a name matched just before one is
## a longer name's start, not the folder or the name.
static func is_name_character(character: String) -> bool:
	return ErrorRing.is_letter(character) or (character >= "0" and character <= "9") or character == "_" or character == "-"

## The pairs redact() replaces for this machine: the project folder, the user folder, the home and data folders
## (HOME, USERPROFILE, XDG_DATA_HOME, XDG_CONFIG_HOME, APPDATA, LOCALAPPDATA) and the user's name as a path segment
## (USER, USERNAME, LOGNAME, the home's last folder).
static func redactions() -> PackedStringArray:
	var homes := PackedStringArray()
	for variable: String in ["HOME", "USERPROFILE", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "APPDATA", "LOCALAPPDATA"]:
		homes.append(OS.get_environment(variable))
	var names := PackedStringArray()
	for variable: String in ["USER", "USERNAME", "LOGNAME"]:
		names.append(OS.get_environment(variable))
	for home: String in [OS.get_environment("HOME"), OS.get_environment("USERPROFILE")]:
		names.append(home.replace("\\", "/").trim_suffix("/").get_file())
	return ErrorRing.redactions_from(ProjectSettings.globalize_path("res://"), ProjectSettings.globalize_path("user://"),
		homes, names)

## The pairs for these folders and names (a pure function: tests give made-up ones). Every folder in every spelling:
## slashes either way, spaces as %20, with and without its last separator; every name between separators. Longest
## first, so a folder goes before the name inside it; a web link loses its scheme's slashes (the Worker's link limit).
static func redactions_from(project: String, user: String, homes: PackedStringArray, names: PackedStringArray) -> PackedStringArray:
	var pairs: Array[PackedStringArray] = []
	var folders: Array[PackedStringArray] = [PackedStringArray([project, "res://", "res://"]), PackedStringArray([user, "user://", "user://"])]
	for home: String in homes:
		folders.append(PackedStringArray([home, "~", "~/"]))
	for folder: PackedStringArray in folders:
		var bare: String = folder[0].trim_suffix("/").trim_suffix("\\")
		if bare.length() <= 1:
			continue
		for spelt: String in [bare, bare.replace("\\", "/"), bare.replace("/", "\\")]:
			for written: String in [spelt, spelt.replace(" ", "%20")]:
				pairs.append(PackedStringArray([written + "/", folder[2]]))
				pairs.append(PackedStringArray([written + "\\", folder[2]]))
				pairs.append(PackedStringArray([written, folder[1]]))
	for name: String in names:
		if name.length() < 2 or name.contains("/") or name.contains("\\"):
			continue
		for written: String in [name, name.replace(" ", "%20")]:
			for before: String in ["/", "\\"]:
				pairs.append(PackedStringArray([before + written, before + "~"]))
	pairs.sort_custom(func(a: PackedStringArray, b: PackedStringArray) -> bool: return a[0].length() > b[0].length())
	var flat := PackedStringArray()
	var seen: Dictionary[String, bool] = {}
	for pair: PackedStringArray in pairs:
		if not seen.has(pair[0].to_lower()):
			seen[pair[0].to_lower()] = true
			flat.append_array(pair)
	flat.append_array(PackedStringArray(["https://", "hxxps://", "http://", "hxxp://"]))
	return flat

## `text` with every pair of `pairs` (redactions()) replaced in order, ignoring case (a Windows path is written in any
## case), each only where it ends at a boundary (a pair ending in a name's character never eats the start of a longer
## name: a home folder never eats the start of a longer name); then the folder after /home/, /Users/ or \Users\ is blanked whatever it is
## (a short 8.3 home, JOHNSM~1, or a home no variable names), and so is a profile's folder under user://profiles/ (named after
## the character, FIX.910). A user called src, core or data can blank a backtrace's
## folder of that name too: acceptable, the file and line stay.
static func redact(text: String, pairs: PackedStringArray) -> String:
	var out: String = text
	for i: int in range(0, pairs.size() - 1, 2):
		out = ErrorRing.replace_at_boundary(out, pairs[i], pairs[i + 1])
	for marker: String in HOME_MARKERS:
		out = ErrorRing.blank_segment_after(out, marker)
	for marker: String in PROFILE_MARKERS:
		out = ErrorRing.blank_segment_after(out, marker)
	return out

## `text` with `what` (any case) replaced by `with` wherever the match is not followed by a name's character, when
## `what` itself ends in one.
static func replace_at_boundary(text: String, what: String, with: String) -> String:
	if what.is_empty():
		return text
	var bounded: bool = ErrorRing.is_name_character(what[what.length() - 1])
	var out: String = ""
	var at: int = 0
	var found: int = text.findn(what, 0)
	while found >= 0:
		var end: int = found + what.length()
		if bounded and end < text.length() and ErrorRing.is_name_character(text[end]):
			out += text.substr(at, end - at)
		else:
			out += text.substr(at, found - at) + with
		at = end
		found = text.findn(what, at)
	return out + text.substr(at)

## `text` with the folder after `marker` (any case) replaced by ~: up to the next separator, line end or quote; after
## /home/ a space ends it too (a Windows user name may hold spaces, a Unix one does not).
static func blank_segment_after(text: String, marker: String) -> String:
	var stops: String = "/\\\n\r\t\"'()<>[],;:" + (" " if marker == "/home/" else "")
	var out: String = ""
	var at: int = 0
	var found: int = text.findn(marker, 0)
	while found >= 0:
		var start: int = found + marker.length()
		var end: int = start
		while end < text.length() and not stops.contains(text[end]):
			end += 1
		out += text.substr(at, start - at) + ("~" if end > start else "")
		at = end
		found = text.findn(marker, at)
	return out + text.substr(at)
