class_name Settings
extends RefCounted
## The one owner of where a setting is kept and when it is written (facts row `settings.store`; Fable's UI plan, owner 4).
## The user: "Make sure whatever we come up with is centralized, configurable and easy to change later"; a setting is
## "permanent for the user, stored".
##
## Not a file format: a registry of sections. Each owner keeps its own keys and reads and writes them in its own code;
## the explorer registers the section once (ExplorerRoot.register_settings()), and saving and restoring are one loop:
##
##   section(name, scope, to, from, old)
##     to    () -> Dictionary   the section's keys as they stand now
##     from  (Dictionary)       takes them back from the whole kept dictionary; a missing key gives what ships, so a
##                              missing section gives the defaults. An older name of a key is read here, once.
##     old   keys `from` reads once and `to` no longer writes: left out at the next save.
##
## Scopes, written in the registration and nowhere else:
##   USER       the client's settings file (USER_FILE), read once at the start (load_user()), written whole by the
##              writer (IoQueue) at every save() of a game that keeps state (`persist`).
##   CHARACTER  the played profile's `prefs` in its profile.json, through ProfileStore; written when they changed.
##   ACCOUNT    kept per MUME account: no store yet (FEAT.476 adds it), so a registration is refused.
##
## The file stays as it was before sections: every section's keys sit at its top level, so a file an older client wrote
## loads unchanged and an older client reads a newer one. A key no section names (another build's) survives a save.

const USER := &"user"
const CHARACTER := &"character"
const ACCOUNT := &"account"
## The client's settings file. No other file names it (tests/test_settings_store.py).
const USER_FILE := "user://map-loader.json"

class Section:
	var name: StringName
	var scope: StringName
	var to: Callable
	var from: Callable
	var old: PackedStringArray

## Whether save() writes the user file: false in a test run, which must never overwrite what a real session left.
var persist: bool = true
## The profile played (empty for none), and its store: the CHARACTER scope's file.
var profile: Callable = func() -> Dictionary: return {}
var profiles: Callable = func() -> ProfileStore: return null

var _sections: Array[Section] = []
## The user file as last read: what no section names is written back as it was.
var _user_kept: Dictionary = {}

## Registers a section. False, and nothing registered, for a name taken, an unknown scope or ACCOUNT (no store yet).
func section(name: StringName, scope: StringName, to: Callable, from: Callable, old: PackedStringArray = PackedStringArray()) -> bool:
	if not scope in [USER, CHARACTER, ACCOUNT]:
		push_error("Settings: section %s has no scope %s" % [name, scope])
		return false
	if scope == ACCOUNT:
		push_error("Settings: section %s: the account scope has no store yet" % name)
		return false
	if find(name) != null:
		push_error("Settings: section %s is registered twice" % name)
		return false
	var made := Section.new()
	made.name = name
	made.scope = scope
	made.to = to
	made.from = from
	made.old = old
	_sections.append(made)
	return true

func find(name: StringName) -> Section:
	for each: Section in _sections:
		if each.name == name:
			return each
	return null

## The sections of `scope`, in the order registered (the order they are restored in).
func names(scope: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for each: Section in _sections:
		if each.scope == scope:
			out.append(each.name)
	return out

## The user file's contents: {} where it is missing or is not a JSON object.
static func read_user_file() -> Dictionary:
	if not FileAccess.file_exists(USER_FILE):
		return {}
	var read: Variant = JsonFile.read(USER_FILE)
	return read if read is Dictionary else {}

## Reads the user file once, at the start, and keeps it for the keys no section names. Returns it.
func load_user() -> Dictionary:
	_user_kept = read_user_file()
	return _user_kept

## Every section of `scope` takes its keys back from `kept` (a missing key: what ships).
func restore(scope: StringName, kept: Dictionary) -> void:
	for each: Section in _sections:
		if each.scope == scope:
			each.from.call(kept)

## One section takes its keys back (one read the start needs before the rest: the link).
func restore_one(name: StringName, kept: Dictionary) -> void:
	var found: Section = find(name)
	if found != null:
		found.from.call(kept)

## What `scope` keeps now: `base` (the kept file or prefs) with each section's old keys left out and its keys written over.
## A key two sections write is refused with an error; the first keeps it.
func saved(scope: StringName = USER, base: Variant = null) -> Dictionary:
	var from_base: Dictionary = _user_kept if scope == USER else _character_prefs()
	if base is Dictionary:
		from_base = base
	var out: Dictionary = from_base.duplicate(true)
	var written: Dictionary = {}
	for each: Section in _sections:
		if each.scope != scope:
			continue
		for key: String in each.old:
			out.erase(key)
		var part: Variant = each.to.call()
		if not part is Dictionary:
			push_error("Settings: section %s gave no dictionary" % each.name)
			continue
		for key: Variant in part:
			if written.has(key):
				push_error("Settings: key %s is written by %s and %s" % [key, written[key], each.name])
				continue
			written[key] = each.name
			out[key] = part[key]
	return out

## Keeps everything for the next run: the played profile's prefs where they changed, and the user file whole where this
## game keeps state. The only writer of either (the user file by the writer, IoQueue, off the main thread).
func save() -> void:
	_save_character()
	if persist:
		IoQueue.replace(USER_FILE, JsonFile.text(saved(USER), JsonFile.Style.COMPACT, false))

func _character_prefs() -> Dictionary:
	var played: Dictionary = profile.call()
	var prefs: Variant = played.get("prefs", {})
	return prefs if prefs is Dictionary else {}

func _save_character() -> void:
	var played: Dictionary = profile.call()
	var store: ProfileStore = profiles.call()
	if played.is_empty() or store == null or names(CHARACTER).is_empty():
		return
	var before: Dictionary = _character_prefs()
	var after: Dictionary = saved(CHARACTER, before)
	if after != before:
		store.set_field_now(played, "prefs", after)
