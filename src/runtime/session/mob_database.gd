class_name MobDatabase
extends Node

# One database of MUME's creatures: what players have written down about them, what this client
# has seen of them, what examining them showed, and the body a hand chose for each.
#
# It is one file, data/mobs/mobs.json, with one entry per creature under the name Room.Chars
# gives it, reduced the way tools/import_mobs.py reduces it: lower case, without its article,
# stars or closing stop. Each fact stays under the source that gave it:
#
#   names, room        what the imported sources call it, and the lines they say MUME prints
#   sources.<import>   mobs.yml, wiki and the rest, written by tools/import_mobs.py alone; mumedb
#                      (tools/merge_mumedb.py) adds a divination, a description and the gear the
#                      mob had on, each piece's key in data/items/item_stats.json (gear_of())
#   sources.seen       what this client saw of it: the names and room lines it showed up with,
#                      including those it takes on mid-fight ("a magpie" becoming "an angry
#                      magpie", which MUME reports as a rename of the same id), MUME's labels,
#                      the rooms it was met in and the day it was first met
#   sources.examined   what examining it showed: the description, the equipment lines, the
#                      command that showed it and the word it answered to
#   model              the body a hand chose for it; absent means the creature catalogue's own
#                      match on its name words, worked out afresh every time rather than frozen
#                      into the file, so a better catalogue improves every creature nobody has
#                      decided about
#
# A creature's tags are the strings it shows up with in a room: each of its names and each of its
# room lines, from every source. They are worked out when the file is read rather than stored, so
# a re-import cannot leave them stale. Keywords -- the words MUME answers to when a creature is
# looked at -- are kept apart from them.
#
# The importer (tools/import_mobs.py) owns the file and writes it; this client never does (FEAT.417, ADR 0175). What
# this install learns or sets of its three parts -- seen, examined, model -- is kept in its own file, local_path
# (user://play/mobs.json, only the creatures it changed, in the file's shape: own_entry()), laid over the shipped file
# part by part when it is read, written by the stores' one writer (JsonStore.write_out(): one space of indent, keys
# sorted, whole numbers whole, what another run wrote there since kept). Nothing that changes on every
# meeting, a count or a last-seen time, is kept.
#
# The importer files a line it could not put a name to as "line:<the line>". Once this client has
# seen the creature that shows up with that line, the two are read as one here, and the importer
# folds them together on its next run.
#
# Nothing here reads MUME's prose. The names and fields come from GMCP, and a description is the
# reply to a look sent at a creature standing in the room, by the player or the collector: the
# client knows what it asked, of whom, and where the reply ends, because MUME's prompt closes it.
# The reply is caught by ExamineCapture, which every kind of look shares; this database only says
# which looks are at creatures (resolve_look) and files the replies that describe one.
#
# Players are not recorded. They are people, not a kind of creature to give a body to.

signal changed(key: String)
## A plain line for the client's log about what the database did by itself (the user, 2026-10-11: "I think i need a log
## entry for stuff the automatic examination is doing"): "Examined a stray dog (new; 981 known)", "Updated a woman:
## description, 2 rooms", "Model for a stray dog: wolf (was human)", and at each save "Mobs saved: 1 new, 3 updated"
## in place of the bare "wrote N entries". The session writes them to the full stream (SessionController).
signal noted(text: String, kind: String)
signal learned(key: String, entry: Dictionary)

## What changed since the last save, for its summary: keys new this time, and key -> the fields updated.
var _new_keys: PackedStringArray = []
var _updated: Dictionary = {}
## How many keys' updates are written one line each at a save; more are summed up in the save's line.
const NOTE_EACH: int = 5

const DEFAULT_PATH: String = "res://data/mobs/mobs.json"
## This install's own parts of the creatures (FEAT.417, ADR 0175): the only file this client writes; never mobs.json.
const LOCAL_PATH: String = "user://play/mobs.json"
## Which model was made for which mob (data/mobs/made_for.json, FEAT.507): asked first by assignment().
var made_for: MadeFor = MadeFor.load_default()
const SCHEMA: int = 2
## The sources this client writes. Everything else in the file belongs to the importer.
const OWN_SOURCES: PackedStringArray = ["seen", "examined"]
## A mob's own fields beside its names and lines, written by tools/mob_sides.py from the wiki, the flags,
## word rules and data/mobs/sides_hand.json; `sources.sides` says how each was known. Absent when unknown.
##   side          "free", "shadow" or "neutral": whose side the mob is on in MUME's war
##   race          a lower-case word: orc, troll, man, elf, undead, wolf, ...
##   aggro_group   the id of a crowd its anger brings (`aggro_groups` has the label): a garrison, a town's watch
##   do_not_anger  true for guards and staff whose anger is costly to a player of the mob's own side
##   mount         true for a creature a player can lead and ride (the mobs.yml flag or a hand line; FEAT.58 decision 9)
const SIDE_FIELDS: PackedStringArray = ["side", "race", "aggro_group", "do_not_anger", "mount"]
const SIDES: PackedStringArray = ["free", "shadow", "neutral"]
## A save is due this long after the first change not yet written: at most once a minute (IoQueue).
const SAVE_DELAY_MS: int = IoQueue.DB_SAVE_INTERVAL_MS
const LOOK_AGAIN_SECONDS: int = 7 * 24 * 3600
const ROOM_LIMIT: int = 16
const LINE_LIMIT: int = 8
const NAME_LIMIT: int = 12
const DESCRIPTION_LIMIT: int = 4000
const ARTICLES: PackedStringArray = ["a ", "an ", "the ", "some "]
const ABOUT: String = "MUME's mobs, filed by the short name Room.Chars gives (lower case, no article). Each fact stays under the source that gave it: tools/import_mobs.py writes the imported sources, names and room lines; Indemma writes sources.seen, sources.examined and model."

## The shipped file, read-only (FEAT.417).
var path: String = DEFAULT_PATH
## This install's own parts: what it learned or changed in play, in the shipped file's shape (own_entry()).
var local_path: String = LOCAL_PATH
## The shipped file's `version`, "dev" where it states none.
var base_version: String = JsonStore.BASE_DEV
## The creatures this install learned or changed, by key, as local_path holds them.
var own_entries: Dictionary[String, Dictionary] = {}
var _unsent: Dictionary[String, bool] = {}
## Creatures a newer shipped file holds: the next save removes them from the own file (JsonStore.write_out()'s `gone`).
var pruned: PackedStringArray = []
var persist: bool = true
var dirty: bool = false
## What this client owns, by creature: {"seen": {...}, "examined": {...}, "model": {...}}, each
## present only once there is something in it.
var mobs: Dictionary[String, Dictionary] = {}
var _shipped_models: Dictionary[String, bool] = {}
## What the importer owns, by creature, as the file last had it: {"names", "room", "sources"},
## the sources without this client's own.
var imported: Dictionary = {}
## The file's aggro groups: id -> {label, side}.
var aggro_groups: Dictionary = {}
## Where the player's body is, as the overlay names rooms: "mume:<server id>" where known.
var room: String = ""
var error: String = ""

## Every name a creature has shown up with, reduced, to the entry it is filed under. Renames
## included.
var _index: Dictionary[String, String] = {}
## "line:" entries of the importer, by their reduced line, for folding into the named creature.
var _lines: Dictionary[String, String] = {}
## Which entry each id in the room was filed under, so a rename lands on the right creature.
var _by_id: Dictionary[int, String] = {}
var _chars: RoomChars
## The debounced save: when it is due, the quiet-moment rule, the close and the free (SavedStore).
var clock := SessionClock.new()

var saver: SavedStore = SavedStore.new(self, save_at_exit, SAVE_DELAY_MS)
## The reply capture looks at creatures go through; see use_capture().
var capture: ExamineCapture = null
## The save being written on the writer's thread (IoQueue.run(); a Thread of its own where none is installed). At most
## one is ever under way, and every other save waits for it.
var _writer: IoJob = null

## The name a creature is filed under, as tools/import_mobs.py reduces it.
static func key_of(mob_name: String) -> String:
	var text: String = " ".join(mob_name.strip_edges().replace("*", " ").split(" ", false)).to_lower()
	while text.ends_with(".") or text.ends_with("!"):
		text = text.left(text.length() - 1)
	for article: String in ARTICLES:
		if text.begins_with(article):
			text = text.substr(article.length())
			break
	return text.strip_edges()

## A room line reduced for matching, as tools/import_mobs.py reduces it.
static func line_key(line: String) -> String:
	var text: String = " ".join(line.replace("|", "").strip_edges().split(" ", false)).to_lower()
	while text.ends_with(".") or text.ends_with("!"):
		text = text.left(text.length() - 1)
	return text

func listen(chars: RoomChars) -> void:
	_chars = chars
	chars.occupant_added.connect(func(id: int, mob: Dictionary) -> void: record_seen(id, mob))
	chars.occupant_updated.connect(record_update)
	chars.occupants_reset.connect(func() -> void:
		_by_id.clear()
		for id: int in chars.occupants:
			record_seen(id, chars.occupants[id]))

# -- The file -----------------------------------------------------------------------------

func load_file(file: String = DEFAULT_PATH) -> bool:
	finish_writing()
	path = file
	mobs.clear()
	_shipped_models.clear()
	imported = {}
	own_entries.clear()
	_unsent.clear()
	pruned.clear()
	var data: Dictionary = read(file)
	if data.is_empty() and FileAccess.file_exists(file):
		return false
	take_in(data)
	base_version = str(data.get("version", JsonStore.BASE_DEV))
	var mine: String = own_file()
	if FileAccess.file_exists(mine):
		var local: Dictionary = read(mine)
		if local.is_empty():
			return false
		# A newer shipped file may hold what this install set: those creatures leave the own file (FEAT.417).
		if take_in_own(local["mobs"], true) > 0:
			dirty = true
			if persist:
				saver.touch()
		reindex()
	return true

## Where the own parts are: `local_path`, or the same under a script run's scratch folder (ScriptRun).
func own_file() -> String:
	return ScriptRun.players(local_path)

func take_in_own(stored: Dictionary, prune: bool = false) -> int:
	var changed_count: int = 0
	for key: Variant in stored:
		if not stored[key] is Dictionary:
			continue
		var name: String = str(key)
		if split_stored(stored[key], names_of(name), false):
			changed_count += 1
		var shipped: Dictionary = mobs.get(name, {})
		var merged: Dictionary = shipped.duplicate()
		merged.merge(own_parts(stored[key]), true)
		if (stored[key] as Dictionary).has("model") and (stored[key] as Dictionary)["model"] == null:
			merged.erase("model")
		if prune and JsonStore.same_knowledge(merged, shipped):
			changed_count += 1
			pruned.append(name)
			continue
		own_entries[name] = stored[key]
		if merged.is_empty():
			mobs.erase(name)
		else:
			mobs[name] = merged
	return changed_count

static func split_stored(stored: Dictionary, names: PackedStringArray, another: bool) -> bool:
	var own: Dictionary = own_parts(stored)
	var examined: Dictionary = own.get("examined", {})
	if not examined.has("description"):
		return false
	var said: String = examined["description"]
	if examined.has("equipment") and not said.contains(CreatureWords.USING + "\n"):
		var kept: Array[String] = CreatureWords.unworn(examined["equipment"] as Array)
		if kept == examined["equipment"]:
			return false
		examined["equipment"] = kept
		return true
	var parts: Dictionary = CreatureWords.split(said)
	var description: String = parts["description"]
	var known: PackedStringArray = names.duplicate()
	for shown: String in TypedRead.strings(own.get("seen", {}) as Dictionary, "names"):
		known.append(key_of(shown))
	if not description.is_empty() and CreatureWords.names_owner(CreatureWords.owner_key(str(parts["owner"])), known, another):
		examined["description"] = description
		examined["equipment"] = CreatureWords.unworn(parts["equipment"] as Array)
		return true
	var sources: Dictionary = stored["sources"]
	sources.erase("examined")
	if sources.is_empty():
		stored.erase("sources")
	return true

static func lasting(key: String, entry: Dictionary) -> Dictionary:
	var copy: Dictionary = entry.duplicate(true)
	split_stored(copy, PackedStringArray([key]), false)
	return update_of(copy)

static func told(update: Dictionary) -> Dictionary:
	var kept: Dictionary = update.duplicate(true)
	for record: Dictionary in (kept.get("sources", {}) as Dictionary).get("examined", []):
		record.erase("at")
		record.erase("with")
		record["description"] = CreatureWords.squeezed(str(record["description"]))
	return kept

static func update_of(entry: Dictionary) -> Dictionary:
	var own: Dictionary = own_parts(entry)
	var sources: Dictionary = {}
	var seen: Dictionary = own.get("seen", {})
	if seen.has("keeper"):
		sources["seen"] = [{"keeper": seen["keeper"]}]
	var examined: Dictionary = own.get("examined", {})
	if examined.has("description") and examined.has("equipment"):
		var told: Dictionary = examined.duplicate()
		told.erase("looked_at")
		sources["examined"] = [told]
	var update: Dictionary = {}
	if not sources.is_empty():
		update["sources"] = sources
	if entry.has("model"):
		update["model"] = entry["model"]
	return update

## A creature's own parts in the shipped file's shape, as the own file and an update carry them: {"sources": {"seen":
## [...], "examined": [...]}, "model": {...}}, each part only where there is one; "model": null where the shipped file
## has a model this install cleared.
func own_entry(key: String) -> Dictionary:
	var parts: Dictionary = mobs.get(key, {})
	var entry: Dictionary = {}
	var sources: Dictionary = {}
	for source: String in OWN_SOURCES:
		if parts.has(source):
			sources[source] = [parts[source]]
	if not sources.is_empty():
		entry["sources"] = sources
	if parts.has("model"):
		entry["model"] = parts["model"]
	elif _shipped_models.has(key):
		entry["model"] = null
	return entry

## The file as it is on disk now, or an empty dictionary when it is missing or not a database.
func read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	# JSON.parse rather than parse_string: a damaged file is reported once, as a warning, rather
	# than through the engine's error channel.
	# The bytes are kept with what they held (_read_bytes), so a save can tell the file has not changed.
	var taken: Dictionary = JsonFile.read_bytes_quiet(file)
	var parsed: Variant = taken["data"]
	if not parsed is Dictionary or not (parsed as Dictionary).get("mobs") is Dictionary:
		error = "%s is not a mob database" % file
		push_warning("MobDatabase: " + error)
		return {}
	return parsed

## Splits a file into what the importer owns and what this client owns.
func take_in(data: Dictionary) -> void:
	var stored: Dictionary = data.get("mobs", {})
	for key: Variant in stored:
		var entry: Variant = stored[key]
		if not entry is Dictionary:
			continue
		var name: String = str(key)
		var sources: Dictionary = (entry as Dictionary).get("sources", {}) if (entry as Dictionary).get("sources") is Dictionary else {}
		var own: Dictionary = own_parts(entry)
		if own.has("model"):
			_shipped_models[name] = true
		if not own.is_empty():
			mobs[name] = own
		var theirs: Dictionary = {}
		for source: Variant in sources:
			if not str(source) in OWN_SOURCES:
				theirs[str(source)] = sources[source]
		var names: Array = (entry as Dictionary).get("names", []) if (entry as Dictionary).get("names") is Array else []
		var lines: Array = (entry as Dictionary).get("room", []) if (entry as Dictionary).get("room") is Array else []
		# Whose side it is on, its race, and whose anger it brings (tools/mob_sides.py), where the file says.
		var sides: Dictionary = {}
		for field: String in SIDE_FIELDS:
			if (entry as Dictionary).has(field):
				sides[field] = (entry as Dictionary)[field]
		if not theirs.is_empty() or not names.is_empty() or not lines.is_empty() or not sides.is_empty():
			imported[name] = {"names": names, "room": lines, "sources": theirs}
			imported[name].merge(sides)
	var groups: Variant = data.get("aggro_groups", {})
	aggro_groups = groups if groups is Dictionary else {}
	reindex()

## What a file's entry holds of the parts this client owns: {"seen", "examined", "model"}, each only where
## the entry has it.
static func own_parts(entry: Dictionary) -> Dictionary:
	var sources: Dictionary = entry.get("sources", {}) if entry.get("sources") is Dictionary else {}
	var own: Dictionary = {}
	for source: String in OWN_SOURCES:
		var given: Variant = sources.get(source)
		if given is Array and not (given as Array).is_empty() and (given as Array)[0] is Dictionary:
			own[source] = (given as Array)[0]
	if entry.get("model") is Dictionary:
		own["model"] = entry["model"]
	return own

## Writes what this install owns and changed into its own file (local_path), never the shipped one (FEAT.417),
## keeping what another run wrote there since (JsonStore.write_out(), the one writer of the stores' own files).
func save_file(file: String = "") -> Error:
	if not file.is_empty():
		local_path = file
	finish_writing()
	return finish_save(JsonStore.write_out(own_file(), "mobs", ABOUT, SCHEMA, base_version, own_entries, pruned), false)

## Starts a save on a thread of its own, from a copy of the own entries, so that the game does not wait for it. Waits
## for the next frame instead while an earlier save is still being written.
func save_in_background() -> void:
	if _writer != null:
		return
	var copy: Dictionary = own_entries.duplicate()
	# A change made while the copy is being written makes the database dirty again and is saved after it.
	dirty = false
	saver.began()
	var target: String = own_file()
	_writer = IoQueue.run(JsonStore.write_out.bind(target, "mobs", ABOUT, SCHEMA, base_version, copy, pruned.duplicate()), target)

## Waits for a save being written on its own thread, if there is one, and takes in how it went.
func finish_writing() -> void:
	if _writer == null:
		return
	var result: Dictionary = _writer.wait_to_finish()
	_writer = null
	finish_save(result, true)

func finish_save(result: Dictionary, background: bool) -> Error:
	var written: Error = result["error"]
	if not str(result["problem"]).is_empty():
		error = str(result["problem"])
		push_warning("MobDatabase: " + error)
	elif written != OK:
		error = "Could not write %s" % str(result["path"])
	if written != OK:
		if background:
			dirty = true
			saver.touch_now()
		return written
	IoQueue.log_line("MobDatabase: wrote %d own entries to %s" % [own_entries.size(), ProjectSettings.globalize_path(str(result["path"]))])
	flush_notes()
	pruned.clear()
	var news: Dictionary = result["news"]
	take_in_own(news)
	index_own(news)
	if not background:
		dirty = false
		saver.clear()
	var keys: Array[String] = _unsent.keys()
	_unsent.clear()
	for key: String in keys:
		var update: Dictionary = update_of(own_entries.get(key, {}))
		if not update.is_empty():
			learned.emit(key, update)
	return OK

## A field updated on `key`, for the save's summary; a count ("2 rooms") adds up.
func note_update(key: String, field: String) -> void:
	var fields: PackedStringArray = _updated.get(key, PackedStringArray())
	var word: String = field.get_slice(" ", 1) if field.contains(" ") else field
	for index: int in range(fields.size()):
		var have: String = fields[index]
		var have_word: String = have.get_slice(" ", 1) if have.contains(" ") else have
		if have_word == word:
			if field.contains(" ") and have.contains(" "):
				fields[index] = "%d %s" % [int(have.get_slice(" ", 0)) + int(field.get_slice(" ", 0)), word]
			_updated[key] = fields
			return
	fields.append(field)
	_updated[key] = fields

## The save's lines: each new creature's and updated one's where they are few, then "Mobs saved: 1 new, 3 updated".
func flush_notes() -> void:
	if _new_keys.is_empty() and _updated.is_empty():
		return
	var updated: Array = _updated.keys().filter(func(key: String) -> bool: return not key in _new_keys)
	if _new_keys.size() + updated.size() <= NOTE_EACH:
		for key: String in _new_keys:
			noted.emit("Seen %s (new; %d known)" % [shown_name(key), mobs.size()], "creature.seen")
		for key: String in updated:
			noted.emit("Updated %s: %s" % [shown_name(key), ", ".join(_updated[key] as PackedStringArray)], "creature.updated")
	noted.emit("Mobs saved: %d new, %d updated" % [_new_keys.size(), updated.size()], "creature.saved")
	_new_keys.clear()
	_updated.clear()

## A creature as the log names it: the last name seen, else its key.
func shown_name(key: String) -> String:
	var names: Array = seen_of(key).get("names", []) if seen_of(key).get("names") is Array else []
	return str(names.back()) if not names.is_empty() else key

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

func _notification(what: int) -> void:
	saver.notify(what, local_path.get_file())

## What is left to write, written (the close request, the free, and QuitExit before the process ends without the free).
## Whether it wrote.
func save_at_exit() -> bool:
	finish_writing()
	var wrote: bool = dirty and persist
	if wrote:
		save_file()
		QuitClock.mark("%s written" % local_path.get_file())
	return wrote

func touch(key: String, was: Dictionary) -> void:
	own_entries[key] = own_entry(key)
	if told(update_of(own_entries[key])) != was:
		_unsent[key] = true
	dirty = true
	if persist:
		saver.touch()
	changed.emit(key)

# -- Reading ------------------------------------------------------------------------------

func reindex() -> void:
	_index.clear()
	_lines.clear()
	for key: Variant in imported:
		var name: String = str(key)
		# A line nobody could name is an entry too, under its own key: entry() and assignment() find it, so the
		# Mobs panel can show what was written under it. No name leads to it (key_of() never gives "line:...").
		if is_line(name):
			_lines[name.trim_prefix("line:")] = name
		_index[name] = name
	for key: String in mobs:
		_index[key] = key
	for key: Variant in imported:
		var name: String = str(key)
		if name.begins_with("line:"):
			continue
		for shown: Variant in (imported[key] as Dictionary).get("names", []):
			add_alias(key_of(str(shown)), name)
	for key: String in mobs:
		index_seen(key)

func index_own(stored: Dictionary) -> void:
	for key: Variant in stored:
		var name: String = str(key)
		if not mobs.has(name):
			reindex()
			return
		index_seen(name)

func add_alias(alias: String, key: String) -> void:
	if not alias.is_empty() and not _index.has(alias):
		_index[alias] = key

## Files the names a creature has been seen under with it, so that a rename finds it.
func index_seen(key: String) -> void:
	_index[key] = key
	for shown: Variant in seen_of(key).get("names", []):
		add_alias(key_of(str(shown)), key)

## The entry a name is filed under, following renames, or "" for a creature nobody has met or
## written about. A "line:" key of the importer is its own entry.
func primary(key: String) -> String:
	return str(_index.get(key, ""))

## Whether `key` is a room line the importer could not put a name to, rather than a creature's name.
static func is_line(key: String) -> bool:
	return key.begins_with("line:")

## The entry a creature is filed under: the one its name leads to, or the name itself for one
## nobody has met or written about yet.
func filed_under(key: String) -> String:
	var filed: String = primary(key)
	return key if filed.is_empty() else filed

## Whose side a mob is on ("free", "shadow", "neutral"), or "" where the file does not say.
func side_of(key: String) -> String:
	var said: String = str(fact_of(key, "side", ""))
	return said if said in SIDES else ""

func race_of(key: String) -> String:
	return str(fact_of(key, "race", ""))

## The id of the crowd a mob's anger brings, or "".
func aggro_group_of(key: String) -> String:
	return str(fact_of(key, "aggro_group", ""))

func do_not_anger(key: String) -> bool:
	return bool(fact_of(key, "do_not_anger", false))

## Whether the creature is a mount, one a player can lead and ride: only where the file says so (tools/mob_sides.py,
## from the mobs.yml flag or a hand line), never guessed from its name.
func is_mount(key: String) -> bool:
	return fact_of(key, "mount", false) == true

## An aggro group's words for a reason: its label, else its id; "" for no group.
func group_label(group: String) -> String:
	if group.is_empty():
		return ""
	var row: Variant = aggro_groups.get(group, {})
	var label: String = str((row as Dictionary).get("label", "")) if row is Dictionary else ""
	return label if not label.is_empty() else group

func fact_of(key: String, field: String, fallback: Variant) -> Variant:
	return (imported.get(filed_under(key), {}) as Dictionary).get(field, fallback)

## The gear players saw the creature with, slot by slot, from every source that wrote it down: each
## {"slot", "item", "condition", "key", "source"} as given ("key" is the item's key in item_stats.json
## where it is there). A source that saw it twice, two of the same name, gives each piece once.
func gear_of(key: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var filed: String = primary(key)
	if filed.is_empty():
		return found
	var seen_pieces: Dictionary = {}
	for part: Dictionary in written_about(filed):
		var given: Dictionary = part.get("sources", {}) if part.get("sources") is Dictionary else {}
		for source: Variant in given:
			for record: Variant in (given[source] if given[source] is Array else []):
				if not record is Dictionary or not (record as Dictionary).get("gear") is Array:
					continue
				for piece: Variant in (record as Dictionary)["gear"]:
					if not piece is Dictionary:
						continue
					var said: String = "%s|%s" % [str((piece as Dictionary).get("slot", "")), str((piece as Dictionary).get("item", ""))]
					if seen_pieces.has(said):
						continue
					seen_pieces[said] = true
					var shown: Dictionary = (piece as Dictionary).duplicate()
					shown["source"] = str(source)
					found.append(shown)
	return found

func seen_of(key: String) -> Dictionary:
	return (mobs.get(key, {}) as Dictionary).get("seen", {})

## Everything known about a creature, gathered from every source into one view:
##
##   tags          every name and room line it has shown up with, from any source
##   names, room_lines                   the names and the room lines, apart
##   labels, rooms, first_seen           what this client saw, where it did
##   description, examined {with, at}    what examining it showed
##   keywords      the words it answered to, examined or written down
##   model         the body a hand chose
##   sources       what each imported source says, by source
##   met           whether this client has seen it
##
## Empty for a creature nobody has met or written about.
func entry(key: String) -> Dictionary:
	var filed: String = primary(key)
	if filed.is_empty():
		return {}
	var own: Dictionary = mobs.get(filed, {})
	var seen: Dictionary = own.get("seen", {})
	var examined: Dictionary = own.get("examined", {})
	var view: Dictionary = {"met": not seen.is_empty()}
	var names: Array = []
	var lines: Array = []
	var keywords: Array = []
	var sources: Dictionary = {}
	for part: Dictionary in written_about(filed):
		merge_into(names, part.get("names", []))
		merge_into(lines, part.get("room", []))
		var given: Dictionary = part.get("sources", {})
		for source: Variant in given:
			var facts: Array = sources.get(source, [])
			facts.append_array(given[source] if given[source] is Array else [])
			sources[source] = facts
			for fact: Variant in given[source]:
				if fact is Dictionary:
					merge_into(keywords, (fact as Dictionary).get("keywords", []))
	merge_into(names, seen.get("names", []))
	merge_into(lines, seen.get("room", []))
	merge_into(keywords, examined.get("keywords", []))
	var tags: Array = names.duplicate()
	merge_into(tags, lines)
	view["tags"] = tags
	view["names"] = names
	view["room_lines"] = lines
	view["keywords"] = keywords
	if not sources.is_empty():
		view["sources"] = sources
	for field: String in ["labels", "rooms", "first_seen"]:
		if seen.has(field):
			view[field] = seen[field]
	if examined.has("description"):
		view["description"] = examined["description"]
		view["examined"] = {"with": examined.get("with", ""), "at": examined.get("at", "")}
	if own.get("model") is Dictionary:
		view["model"] = own["model"]
	return view

func described(key: String) -> bool:
	var filed: String = primary(key)
	if filed.is_empty():
		return false
	var own: Dictionary = mobs.get(filed, {})
	var examined: Dictionary = own.get("examined", {})
	if examined.has("description"):
		return true
	for part: Dictionary in written_about(filed):
		var sources: Dictionary = part.get("sources", {})
		for facts: Variant in sources.values():
			for fact: Variant in facts if facts is Array else []:
				if fact is Dictionary and not str((fact as Dictionary).get("description", "")).is_empty():
					return true
	return false

## What the importer has about a creature: its own entry, and any line it could not name that
## this client has since seen the creature show up with.
func written_about(key: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if imported.get(key) is Dictionary:
		found.append(imported[key])
	for line: Variant in seen_of(key).get("room", []):
		var folded: String = str(_lines.get(line_key(str(line)), ""))
		if not folded.is_empty() and imported.get(folded) is Dictionary:
			found.append(imported[folded])
	return found

static func merge_into(target: Array, values: Variant) -> void:
	if not (values is Array or values is PackedStringArray):
		return
	for value: Variant in values:
		if not value in target:
			target.append(value)

## The model a hand chose for this creature: {"archetype", "model"}, or empty when none did; by its name, else by the
## room line it was seen with (`desc`, Room.Chars), for a creature filed only under its line ("line:...").
##
## A mob bound to the model made for it (MadeFor, data/mobs/made_for.json) is drawn with that model whatever the hand's
## entry says: the hand's look (archetype, height, tint, clips) stays, its model does not (FEAT.507).
func assignment(key: String, desc: String = "") -> Dictionary:
	var own: String = primary(key)
	var by_line: String = str(_lines.get(line_key(desc), "")) if not desc.is_empty() else ""
	var model: Variant = (mobs.get(own, {}) as Dictionary).get("model")
	if not model is Dictionary and not by_line.is_empty():
		model = (mobs.get(by_line, {}) as Dictionary).get("model")
	var choice: Dictionary = model if model is Dictionary else {}
	var bound: String = made_for.model_of_mob([own, by_line])
	return made_for.bind(choice, bound, own if made_for.by_mob.has(own) else by_line)

static func chosen_by_hand(choice: Dictionary) -> bool:
	return str(choice.get("by", "")) == "hand"

## Every creature whose name, tags or keywords contain `text`: those met first, the most widely
## met first, then those known only from what players have written, so that a body can be chosen
## before the first meeting. A line the importer could not name is left out once the creature it
## belongs to has been seen, since it is then that creature.
func search(text: String, limit: int = 60) -> Array[String]:
	var wanted: String = text.strip_edges().to_lower()
	var found: Array[String] = []
	for key: String in mobs:
		if wanted.is_empty() or matches(key, wanted):
			found.append(key)
	found.sort_custom(func(a: String, b: String) -> bool:
		return (seen_of(a).get("rooms", []) as Array).size() > (seen_of(b).get("rooms", []) as Array).size())
	if found.size() < limit and not wanted.is_empty():
		var folded: Dictionary = {}
		for key: String in mobs:
			for line: Variant in seen_of(key).get("room", []):
				folded[str(_lines.get(line_key(str(line)), ""))] = true
		var written: Array[String] = []
		for key: Variant in imported:
			var name: String = str(key)
			if not mobs.has(name) and not folded.has(name) and matches(name, wanted):
				written.append(name)
		written.sort()
		found.append_array(written)
	return found.slice(0, limit)

func matches(key: String, wanted: String) -> bool:
	if wanted in key:
		return true
	var view: Dictionary = entry(key)
	for field: String in ["tags", "keywords"]:
		for value: Variant in view.get(field, []):
			if wanted in str(value).to_lower():
				return true
	return false

# -- Recording what MUME shows ------------------------------------------------------------

func record_seen(id: int, mob: Dictionary) -> void:
	if RoomChars.is_player(mob):
		return
	var shown: String = str(mob.get("name", "")).strip_edges()
	var key: String = key_of(shown)
	if key.is_empty():
		return
	var filed: String = filed_under(key)
	_by_id[id] = filed
	var before: Dictionary = seen_of(filed)
	var seen: Dictionary = before.duplicate(true)
	JsonStore.remember(seen, "names", shown, NAME_LIMIT)
	if not seen.has("first_seen"):
		seen["first_seen"] = JsonStore.today()
	if not room.is_empty():
		JsonStore.remember(seen, "rooms", room, ROOM_LIMIT)
	absorb_fields(seen, mob)
	store_seen(filed, seen, before)

## A field changed on someone already in the room. A new name is the same creature under another
## description -- MUME's magpie becoming an angry magpie -- so it is filed with the old one.
func record_update(id: int, mob: Dictionary, fields: PackedStringArray) -> void:
	if RoomChars.is_player(mob):
		return
	var filed: String = str(_by_id.get(id, ""))
	if filed.is_empty():
		record_seen(id, mob)
		return
	var before: Dictionary = seen_of(filed)
	var seen: Dictionary = before.duplicate(true)
	if "name" in fields:
		JsonStore.remember(seen, "names", str(mob.get("name", "")).strip_edges(), NAME_LIMIT)
	absorb_fields(seen, mob)
	store_seen(filed, seen, before)

func store_seen(key: String, seen: Dictionary, before: Dictionary) -> void:
	if seen == before:
		return
	if before.is_empty():
		if not key in _new_keys:
			_new_keys.append(key)
	else:
		for field: String in ["names", "rooms", "room", "labels"]:
			var grew: int = (seen.get(field, []) as Array).size() - (before.get(field, []) as Array).size()
			if grew > 0:
				note_update(key, ("%d %s" % [grew, field]) if field == "rooms" else field)
	var was: Dictionary = update_of(own_entry(key))
	var own: Dictionary = mobs.get(key, {})
	own["seen"] = seen
	mobs[key] = own
	index_seen(key)
	touch(key, was)

func absorb_fields(seen: Dictionary, mob: Dictionary) -> void:
	var line: String = str(mob.get("desc", "")).strip_edges()
	if not line.is_empty():
		JsonStore.remember(seen, "room", line, LINE_LIMIT)
	var labels: Variant = mob.get("labels")
	if labels is PackedStringArray or labels is Array:
		for label: Variant in labels:
			JsonStore.remember(seen, "labels", str(label), 24)

# -- Choosing a body by hand --------------------------------------------------------------

## `archetype` names one of the creature catalogue's; `model` a model file, or "" for the
## archetype's own. Either may be given alone.
func assign(key: String, archetype: String, model: String = "") -> void:
	var filed: String = filed_under(key)
	var choice: Dictionary = {"by": "hand", "at": JsonStore.today()}
	if not archetype.is_empty(): choice["archetype"] = archetype
	if not model.is_empty(): choice["model"] = model
	var was: Dictionary = told(update_of(own_entry(filed)))
	var own: Dictionary = mobs.get(filed, {})
	var before: Dictionary = (mobs.get(filed, {}) as Dictionary).get("model", {}) if (mobs.get(filed, {}) as Dictionary).get("model") is Dictionary else {}
	own["model"] = choice
	mobs[filed] = own
	noted.emit("Model for %s: %s (was %s)" % [shown_name(filed), str(choice.get("archetype", choice.get("model", "?"))),
		str(before.get("archetype", before.get("model", "automatic")))], "creature.model")
	_index[filed] = filed
	touch(filed, was)

func unassign(key: String) -> void:
	var filed: String = primary(key)
	if filed.is_empty() or not (mobs.get(filed, {}) as Dictionary).has("model"):
		return
	var was: Dictionary = told(update_of(own_entry(filed)))
	(mobs[filed] as Dictionary).erase("model")
	touch(filed, was)

# -- Examining ----------------------------------------------------------------------------

## The reply capture looks at creatures go through: the collector's, which every kind of look
## shares, or one of this database's own when it stands alone.
func use_capture(shared: ExamineCapture) -> void:
	if capture == shared:
		return
	if capture != null:
		capture.remove_resolver(resolve_look)
		if capture.replied.is_connected(on_replied):
			capture.replied.disconnect(on_replied)
	capture = shared
	capture.add_resolver(resolve_look)
	capture.replied.connect(on_replied)

func own_capture() -> ExamineCapture:
	if capture == null:
		use_capture(ExamineCapture.new())
	return capture

## The creature in the room a look at `target` means, counted the way a target is: see
## RoomChars.nth_answering. A player it lands on is not filed.
static func match_occupant(chars: RoomChars, target: Dictionary) -> Dictionary:
	if chars == null or target.is_empty():
		return {}
	var id: int = chars.nth_answering(str(target["word"]), int(target["index"]))
	if id < 0:
		return {}
	var mob: Dictionary = chars.occupants[id]
	return {} if RoomChars.is_player(mob) else mob

## The capture's resolver: a look at a creature standing here is a look at the entry it is filed
## under, {"kind": "mob", "key", "word"}; anything else is not this database's.
func resolve_look(command: String) -> Dictionary:
	var target: Dictionary = ExamineCapture.examine_target(command)
	var mob: Dictionary = match_occupant(_chars, target)
	if mob.is_empty():
		return {}
	return {"kind": "mob", "key": filed_under(key_of(str(mob.get("name", "")))), "word": str(target["word"])}

## Called with every command the player sends; see ExamineCapture.command_sent.
func command_sent(command: String) -> void:
	own_capture().command_sent(command)

## Terminal output as it arrives; see ExamineCapture.output_received.
func output_received(text: String, source: String, go_ahead: bool) -> void:
	own_capture().output_received(text, source, go_ahead)

func examining() -> bool:
	return capture != null and capture.examining()

func on_replied(target: Dictionary, command: String, text: String) -> void:
	if str(target.get("kind", "")) != "mob" or not ExamineCapture.reply_kind(text).is_empty():
		return
	record_examined(str(target["key"]), command, str(target.get("word", "")), text)

func note_looked(key: String) -> void:
	var filed: String = filed_under(key)
	var was: Dictionary = told(update_of(own_entry(filed)))
	var own: Dictionary = mobs.get(filed, {})
	var examined: Dictionary = (own.get("examined", {}) as Dictionary).duplicate(true)
	examined["looked_at"] = int(clock.wall())
	own["examined"] = examined
	mobs[filed] = own
	_index[filed] = filed
	touch(filed, was)

func looked_recently(key: String) -> bool:
	var examined: Dictionary = (mobs.get(filed_under(key), {}) as Dictionary).get("examined", {})
	var at: int = int(examined.get("looked_at", 0))
	return at > 0 and int(clock.wall()) - at < LOOK_AGAIN_SECONDS

func names_of(key: String) -> PackedStringArray:
	var names: PackedStringArray = [key]
	for source: Dictionary in [seen_of(key), imported.get(key, {})]:
		for shown: Variant in source.get("names", []):
			names.append(key_of(str(shown)))
	return names

func standing(named: String) -> Array[String]:
	var found: Array[String] = []
	if _chars == null or named.is_empty():
		return found
	for mob: Dictionary in _chars.occupants.values():
		var shown: String = key_of(str(mob.get("name", "")))
		if not RoomChars.is_player(mob) and shown == named and not filed_under(shown) in found:
			found.append(filed_under(shown))
	return found

func another_stands(named: String, key: String) -> bool:
	var found: Array[String] = standing(named)
	return not found.is_empty() and not key in found

func answers_as(key: String, owner: String) -> bool:
	var named: String = CreatureWords.owner_key(owner)
	return CreatureWords.names_owner(named, names_of(key), another_stands(named, key))

func standing_as(owner: String) -> String:
	var found: Array[String] = standing(CreatureWords.owner_key(owner))
	return found[0] if found.size() == 1 else ""

func record_examined(key: String, command: String, word: String, text: String) -> void:
	var asked: String = filed_under(key)
	var parts: Dictionary = CreatureWords.split(text)
	var owner: String = parts["owner"]
	var description: String = str(parts["description"]).left(DESCRIPTION_LIMIT)
	var filed: String = asked if answers_as(asked, owner) else standing_as(owner)
	if str(parts["condition"]).is_empty():
		var lines: PackedStringArray = description.split("\n", false)
		noted.emit("Not filed: examine of %s, no condition line recognised in \"%s\"" % [shown_name(asked),
			"" if lines.is_empty() else lines[-1]], "creature.examined")
	if filed != asked or description.is_empty():
		note_looked(asked)
	if filed.is_empty() or description.is_empty():
		return
	var was: Dictionary = told(update_of(own_entry(filed)))
	var own: Dictionary = mobs.get(filed, {})
	var examined: Dictionary = (own.get("examined", {}) as Dictionary).duplicate(true)
	var had: String = str(examined.get("description", ""))
	var keywords_before: int = (examined.get("keywords", []) as Array).size()
	if CreatureWords.squeezed(had) != CreatureWords.squeezed(description):
		examined["description"] = description
	if (examined.get("equipment", []) as Array).is_empty():
		examined["equipment"] = CreatureWords.unworn(parts["equipment"] as Array)
	examined["with"] = command
	examined["at"] = JsonStore.today()
	examined["looked_at"] = int(clock.wall())
	if filed == asked:
		JsonStore.remember(examined, "keywords", word, 12)
	own["examined"] = examined
	mobs[filed] = own
	_index[filed] = filed
	if had.is_empty():
		noted.emit("Examined %s (new; %d known)" % [shown_name(filed), mobs.size()], "creature.examined")
	else:
		if examined["description"] != had:
			note_update(filed, "description")
		if (examined.get("keywords", []) as Array).size() > keywords_before:
			note_update(filed, "keywords")
	touch(filed, was)
