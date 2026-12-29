class_name JsonStore
extends Node

# A JSON file of entries this client fills in play: the collector's exits (ExitDatabase) and items (ItemDatabase), and
# the zones' models met (ZoneModels).
#
# The client never writes a tracked file (FEAT.417, ADR 0175: the user, 2026-11-29, "sending updates ... over the
# cloudflare worker. But only updates"): the shipped file (`path`, data/world/exits.json, data/items/items.json; read
# from res://) is a read-only base, and what this install learns or changes in play is kept apart in its own file,
# `local_path` (user://play/<store>.json), holding only those entries. Loading lays them over the base, entry by entry
# (merge_entry(): this install's fields win, what only the base has is kept). Each entry saved is told once as
# `learned`, which FindsShare sends as an `update` record (in the data program only); a review applies them to main
# (tools/finds.py, skill indemma-apply-finds). The base's `version` (written by the release packer, "dev" where there is
# none) is kept with the own entries as `base_version`.
#
# The own file keeps mobs.json's discipline (MobDatabase):
#
# - one section of entries, `section`, beside the file's `about`, `schema` and `base_version`;
# - each writer its own part: an entry this client has in memory replaces the one on disk, and an entry only on disk --
#   written by another run since this one read the file -- is taken in and kept;
# - the file is read again before every write, so what another run wrote since is kept;
# - written through a temporary file moved into place (AtomicFile.write_text), with one space of indent, keys sorted and
#   whole numbers written whole;
# - a file that is there but cannot be read is left alone, and nothing is written over it;
# - nothing that changes on every meeting -- a count, a last-seen time -- is sent: those stores name no `store_name`.
#
# A save is due a minute after the first change not yet written (SAVE_DELAY_MS, IoQueue.DB_SAVE_INTERVAL_MS), sooner at
# a quiet moment (IoQueue.save_due()), and always when the store closes; it is made on the writer's thread (IoQueue.run())
# from a copy of the own entries. At most one save is under way; a change made meanwhile makes the store dirty again and
# is saved after it. Closing the window and freeing the store wait for the save under way and write what is left at once.

signal changed(key: String)
## An entry this install learned or changed, once it is saved in `local_path`: `entry` as the store now holds it (FindsShare
## sends it as an `update` record). Only for a store with a `store_name`.
signal learned(key: String, entry: Dictionary)

## A save is due this long after the first change not yet written: at most once a minute (IoQueue).
const SAVE_DELAY_MS: int = IoQueue.DB_SAVE_INTERVAL_MS
const DESCRIPTION_LIMIT: int = 4000
## The base version of a file with none (agreed with the release build, FEAT.417).
const BASE_DEV: String = "dev"
## The fields that say only when a client saw something: left out of an update's id and of comparing what two copies
## know (tools/finds_updates.py VOLATILE is the same list).
const VOLATILE: PackedStringArray = ["at", "first_seen"]

const MISTAKEN: Dictionary[String, Array] = {
	"exits": [{"key": "mume:4242926", "field": "south", "description": "You are hungry.\nYou are thirsty."}],
}

## The shipped file, read-only: "" for a store with no base.
var path: String = ""
## This install's own entries (user://play/<store>.json): the only file the store writes.
var local_path: String = ""
## The store's name in an update record ("items", "exits"); "" for a store whose entries are not sent.
var store_name: String = ""
## The shipped file's `version`, "dev" where it states none (a checkout, a test).
var base_version: String = BASE_DEV
## The entries this install learned or changed, by key: what `local_path` holds.
var own_entries: Dictionary[String, Dictionary] = {}
## Keys saved since they changed, not yet told as `learned`.
var _unsent: Dictionary[String, bool] = {}
## Own entries a newer shipped file holds (take_in_own()'s prune): the next save removes them from the own file, where
## the merge with the file on disk would otherwise keep them as another run's.
var pruned: PackedStringArray = []
## The section the entries are in, and what the file says of itself.
var section: String = "entries"
var about: String = ""
var schema: int = 1
var persist: bool = true
var dirty: bool = false
var error: String = ""
## The entries, by key.
var entries: Dictionary[String, Dictionary] = {}

## The debounced save: when it is due, the quiet-moment rule, the close and the free (SavedStore).
var saver: SavedStore = SavedStore.new(self, save_at_exit, SAVE_DELAY_MS)
## The save being written on the writer's thread (IoQueue.run(); a Thread of its own where none is installed). At
## most one is ever under way, and every other save waits for it.
var _writer: IoJob = null

func load_file(file: String = "") -> bool:
	finish_writing()
	if not file.is_empty():
		path = file
	# The shipped file as res:// has it (the release's data pack); no data root (FEAT.417).
	entries.clear()
	own_entries.clear()
	_unsent.clear()
	pruned.clear()
	error = ""
	base_version = BASE_DEV
	if not path.is_empty() and FileAccess.file_exists(path):
		var data: Dictionary = read(path)
		if data.is_empty():
			return false
		take_in(data)
		base_version = str(data.get("version", BASE_DEV))
	var mine: String = own_file()
	if not mine.is_empty() and FileAccess.file_exists(mine):
		var data: Dictionary = read(mine)
		if data.is_empty():
			return false
		var mistaken: int = drop_mistaken(section, data[section])
		if take_in_own(data[section], true) + mistaken > 0:
			dirty = true
			if persist:
				saver.touch()
	return true

## Where the own entries are: `local_path`, or the same under a script run's scratch folder (ScriptRun).
func own_file() -> String:
	return ScriptRun.players(local_path) if not local_path.is_empty() else ""

## This install's own entries, laid over what the store has (merge_entry()).
## With `prune` (on load, over the shipped entries only), an own entry the shipped one already holds whole is dropped
## instead. How many were dropped.
func take_in_own(stored: Dictionary, prune: bool = false) -> int:
	var dropped: int = 0
	for key: Variant in stored:
		if not stored[key] is Dictionary:
			continue
		var entry_key: String = str(key)
		if prune and entries.has(entry_key) and same_knowledge(merge_entry(stored[key], entries[entry_key]), entries[entry_key]):
			dropped += 1
			pruned.append(entry_key)
			continue
		own_entries[entry_key] = stored[key]
		entries[entry_key] = merge_entry(stored[key], entries[entry_key]) if entries.has(entry_key) else stored[key]
	return dropped

## Whether two values know the same, their day stamps (VOLATILE) aside, JSON's floats and whole numbers alike.
static func same_knowledge(a: Variant, b: Variant) -> bool:
	return JSON.stringify(JsonFile.whole_numbers(without_volatile(a)), "", true) \
		== JSON.stringify(JsonFile.whole_numbers(without_volatile(b)), "", true)

## `value` without its day stamps (VOLATILE), at every depth.
static func without_volatile(value: Variant) -> Variant:
	if value is Dictionary:
		var kept: Dictionary = {}
		for key: Variant in value:
			if not str(key) in VOLATILE:
				kept[key] = without_volatile((value as Dictionary)[key])
		return kept
	if value is Array:
		var items: Array = []
		for item: Variant in value:
			items.append(without_volatile(item))
		return items
	return value

## The file as it is on disk, or an empty Dictionary when it is missing or not this store's.
func read(file: String) -> Dictionary:
	var data: Dictionary = read_store(file, section)
	if data.is_empty() and FileAccess.file_exists(file):
		error = "%s has no '%s' section" % [file, section]
		push_warning("%s: %s" % [get_script().get_global_name(), error])
	return data

## The file at `file` when it has a `store_section`, and otherwise an empty Dictionary. It touches
## nothing of a store's own, so that a save's thread can read with it.
static func read_store(file: String, store_section: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var parsed: Variant = JsonFile.read_quiet(file)
	if not parsed is Dictionary or not (parsed as Dictionary).get(store_section) is Dictionary:
		return {}
	return parsed

static func drop_mistaken(store_section: String, stored: Dictionary) -> int:
	var dropped: int = ThingWords.clean(stored) if store_section == "items" else 0
	for wrong: Dictionary in MISTAKEN.get(store_section, []):
		var key: String = wrong["key"]
		var field: String = wrong["field"]
		var entry: Dictionary = TypedRead.dict(stored, key)
		if TypedRead.text(TypedRead.dict(entry, field), "description") != wrong["description"]:
			continue
		entry.erase(field)
		if entry.is_empty():
			stored.erase(key)
		dropped += 1
	return dropped

func take_in(data: Dictionary) -> void:
	var stored: Dictionary = data.get(section, {})
	for key: Variant in stored:
		if not stored[key] is Dictionary:
			continue
		var entry_key: String = str(key)
		entries[entry_key] = merge_entry(entries[entry_key], stored[key]) if entries.has(entry_key) else stored[key]

## An entry both in memory and on disk: this client's wins, and what only the disk has is kept.
static func merge_entry(ours: Dictionary, theirs: Dictionary) -> Dictionary:
	var merged: Dictionary = theirs.duplicate(true)
	merged.merge(ours, true)
	return merged

## Writes the entries into the file as it is now, what another run added since being kept, and
## waits for it: for a store that is closing, or a caller that wants it done.
func save_file(file: String = "") -> Error:
	if not file.is_empty():
		local_path = file
	finish_writing()
	return finish_save(write_out(own_file(), section, about, schema, base_version, saved_entries(), pruned), false)

## What a save writes: the own entries, or every entry where there is no shipped base (all of them are this install's).
func saved_entries() -> Dictionary:
	return entries if path.is_empty() else own_entries

## Starts a save on a thread of its own, from a copy of the entries, so that the game does not wait
## for it. Waits for the next frame instead while an earlier save is still being written.
##
## The copy is of the list of entries, not of each entry: an entry filed is never changed in place,
## only replaced by a changed copy (ExitDatabase.record(), ItemDatabase.file_reply() and saw_object(),
## take_in()), so the thread reads entries nothing changes. A deep copy of 30,000 rooms' exits held
## the game for some 60 ms, this one for a few. A new way of filing must keep to it.
func save_in_background() -> void:
	if _writer != null:
		return
	var copy: Dictionary = saved_entries().duplicate()
	# A change made while the copy is being written makes the store dirty again and is saved after it.
	dirty = false
	saver.began()
	var target: String = own_file()
	_writer = IoQueue.run(write_out.bind(target, section, about, schema, base_version, copy, pruned.duplicate()), target)

## Waits for a save being written on its own thread, if there is one, and takes in how it went.
func finish_writing() -> void:
	if _writer == null:
		return
	var result: Dictionary = _writer.wait_to_finish()
	_writer = null
	finish_save(result, true)

## Writes `ours` into `file` as the file is now: it is read again, and the entries only it has are
## kept, and of an entry both have, what only the file has. Returns {error, path, news, problem}:
## path is where it went, news the entries of the
## file this client did not have whole, to be taken in, and problem why a file that is there was
## not written over. It touches nothing of a store's own, so that it can run on a thread of its own
## with a copy of the entries.
static func write_out(file: String, store_section: String, store_about: String, store_schema: int, version: String,
		ours: Dictionary, gone: PackedStringArray = PackedStringArray()) -> Dictionary:
	var news: Dictionary = {}
	if file.is_empty():
		return {"error": ERR_FILE_BAD_PATH, "path": file, "news": news, "problem": "no own file to write"}
	var data: Dictionary = {}
	if FileAccess.file_exists(file):
		data = read_store(file, store_section)
		if data.is_empty():
			# Not something to write over.
			return {"error": ERR_FILE_CORRUPT, "path": file, "news": news,
				"problem": "%s has no '%s' section" % [file, store_section]}
	else:
		data = {"about": store_about, "schema": store_schema, store_section: {}}
	var stored: Dictionary = data[store_section]
	drop_mistaken(store_section, stored)
	for key: String in gone:
		if not ours.has(key):
			stored.erase(key)
	for key: Variant in stored:
		var theirs: Variant = stored[key]
		if not theirs is Dictionary:
			continue
		var entry_key: String = str(key)
		if not ours.has(entry_key):
			news[entry_key] = theirs
			continue
		var mine_entry: Dictionary = ours[entry_key]
		for field: Variant in theirs:
			if not mine_entry.has(field):
				news[entry_key] = theirs
				break
	for key: Variant in ours:
		var entry_key: String = str(key)
		stored[entry_key] = merge_entry(ours[key], news[entry_key]) if news.has(entry_key) else ours[key]
	data[store_section] = stored
	data["base_version"] = version
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var written: Error = AtomicFile.write_text(file, JsonFile.text(data, JsonFile.Style.SORTED))
	return {"error": written, "path": file, "news": news, "problem": ""}

## Takes in how writing a save went: the entries of the file this client did not have whole, and
## where it went. `background` says it was written on its own thread, and the store was already
## marked clean when it began; a save that failed there leaves it dirty again, to be tried with the
## next change or when the store closes, as a failed save in place is.
func finish_save(result: Dictionary, background: bool) -> Error:
	var written: Error = result["error"]
	if not str(result["problem"]).is_empty():
		error = str(result["problem"])
		push_warning("%s: %s" % [get_script().get_global_name(), error])
	elif written != OK:
		error = "Could not write %s" % str(result["path"])
	if written != OK:
		if background:
			dirty = true
		return written
	log_write(str(result["path"]))
	pruned.clear()
	take_in_own(result["news"])
	if not background:
		dirty = false
		saver.clear()
	tell_learned()
	return OK

## Each entry saved since it changed, told once (`learned`).
func tell_learned() -> void:
	if store_name.is_empty():
		_unsent.clear()
		return
	var keys: Array[String] = _unsent.keys()
	_unsent.clear()
	for key: String in keys:
		if own_entries.has(key):
			learned.emit(key, own_entries[key])

## A line for every write.
func log_write(written_to: String) -> void:
	IoQueue.log_line("%s: wrote %d own entries to %s" % [get_script().get_global_name(), own_entries.size(),
		ProjectSettings.globalize_path(written_to)])

## Something about `key` changed; it is written SAVE_DELAY_MS after the first change not yet written, or sooner at a
## quiet moment (process_frame_work()), and always when the store closes.
func touch(key: String) -> void:
	if entries.has(key):
		own_entries[key] = entries[key]
		_unsent[key] = true
	dirty = true
	if persist:
		saver.touch()
	changed.emit(key)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"save")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	if _writer != null and not _writer.is_alive():
		finish_writing()
	# At most once a DB_SAVE_INTERVAL_MS, or sooner at a quiet moment (IoQueue.save_due()).
	if saver.due():
		save_in_background()

## Closing the window and freeing the store each write what is left, once: the file is written only while there is a
## change not yet in it (`dirty`), so a store the close request saved is not written again when it is freed, unless
## it changed in between (FIX.190: the quit's log named each store twice, once at the close request and once as the
## tree freed it, and neither wrote; the second line timed the nodes freed before it).
func _notification(what: int) -> void:
	saver.notify(what, local_path.get_file())

## What is left to write, written (the close request, the free, and QuitExit before the process ends without the
## free). Whether it wrote.
func save_at_exit() -> bool:
	finish_writing()
	var wrote: bool = dirty and persist
	if wrote:
		save_file()
		QuitClock.mark("%s written" % local_path.get_file())
	return wrote

## Keeps `value` in `record[field]`, a list of at most `limit`, the newest last.
static func remember(record: Dictionary, field: String, value: String, limit: int) -> void:
	if value.is_empty():
		return
	var values: Array = record.get(field, [])
	if value in values:
		return
	values.append(value)
	if values.size() > limit:
		values = values.slice(values.size() - limit)
	record[field] = values

static func today() -> String:
	return Time.get_date_string_from_system(true)
