class_name KitMisses
extends RefCounted

# The model files the kits had to read on the main thread (KitLoad.scene()'s slow "cold" reads, KitLoad.slow()), learned by area and read
# ahead next time (FIX.578, decided by Fable, 2026-11-20). KitWarmer asks for what its scan and likely() name; whatever a
# rule draws that no list names (a cover's plants, a side kit's piece, a space's entrance model) was read in the frame
# that wanted it, on the laptop up to ~1 s in a walk. A per-rule list goes stale with each new rule; this list learns
# every such file unasked: the warmer files each cold read under the area of the room it was building, and when it
# looks ahead at a room it asks for the files learned for that room's area, behind its other reads and never pinned
# (KitWarmer.likely()). The first visit to a place is still a cold one.
#
# Bounded (not the whole 390 MB of models): AREA_MOST files an area, ALL_MOST in all, an entry not met for FORGET_AFTER
# starts forgotten, an entry whose file is gone dropped. Kept in user://kit_misses.json, written at most every
# SAVE_MSEC while something changed. Main thread only.

const PATH: String = "user://kit_misses.json"
const VERSION: int = 1
const AREA_MOST: int = 40
const ALL_MOST: int = 400
const FORGET_AFTER: int = 10
const SAVE_MSEC: int = 30000

## Where the list is kept ("" keeps it in memory only: the tests).
var path: String = PATH
## The starts counted so far, this one included (begin()).
var start: int = 0
## area -> {file path -> the start it was last met in}.
var areas: Dictionary = {}
var _dirty: bool = false
var _saved_msec: int = -SAVE_MSEC

## Reads the list (where there is one), counts this start and forgets the stale and the gone. Once a run.
func begin() -> void:
	areas = {}
	start = 0
	if not path.is_empty() and FileAccess.file_exists(path):
		var parsed: Variant = JsonFile.read_quiet(path)
		if parsed is Dictionary and int((parsed as Dictionary).get("version", 0)) == VERSION:
			start = int((parsed as Dictionary).get("start", 0))
			var stored: Variant = (parsed as Dictionary).get("areas", {})
			if stored is Dictionary:
				areas = stored
	start += 1
	for area: String in areas.keys():
		var files: Dictionary = areas[area]
		for file: String in files.keys():
			if start - int(files[file]) > FORGET_AFTER or not ResourceLoader.exists(file):
				files.erase(file)
		if files.is_empty():
			areas.erase(area)
	_dirty = true

## `file` was read cold while a room of `area` was being built.
func note(area: String, file: String) -> void:
	if file.is_empty():
		return
	if not areas.has(area):
		areas[area] = {}
	var files: Dictionary = areas[area]
	files[file] = start
	while files.size() > AREA_MOST:
		files.erase(oldest(files))
	while count() > ALL_MOST:
		var most: String = ""
		for each: String in areas:
			if most.is_empty() or (areas[each] as Dictionary).size() > (areas[most] as Dictionary).size():
				most = each
		var largest: Dictionary = areas[most]
		largest.erase(oldest(largest))
		if largest.is_empty():
			areas.erase(most)
	_dirty = true

## The files learned for `area`.
func files_of(area: String) -> PackedStringArray:
	return PackedStringArray((areas.get(area, {}) as Dictionary).keys())

## How many files the list holds, every area.
func count() -> int:
	var total: int = 0
	for area: String in areas:
		total += (areas[area] as Dictionary).size()
	return total

## Writes the list where it changed and SAVE_MSEC went by since the last write (`now` in msec), or at once with `force`.
func save(now: int, force: bool = false) -> void:
	if not _dirty or path.is_empty() or (not force and now - _saved_msec < SAVE_MSEC):
		return
	if JsonFile.write(path, {"version": VERSION, "start": start, "areas": areas}) != OK:
		return
	_dirty = false
	_saved_msec = now

static func oldest(files: Dictionary) -> String:
	var found: String = ""
	for file: String in files:
		if found.is_empty() or int(files[file]) < int(files[found]):
			found = file
	return found
