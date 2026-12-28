class_name ProfileStore
extends RefCounted

# Where each player's own data is kept: one folder per profile under a root, which is
# user://profiles/ unless a test names another. The root holds an index of the profiles, for
# the picker and for which one was played last; each profile's folder holds the profile itself
# and what it knows of the map (see ProfileKnowledge).
#
#     <root>/index.json            {"schema":1, "last": slug, "last_offline": slug, "profiles": [{slug, name, race, class, created, last_used}]}
#     <root>/offline-N/            an offline character's folder (offline_only(), ADR 0333): never a MUME profile's
#     <root>/<slug>/profile.json   the name, sex, side, race, subrace, class, body, map mode, the
#                                  MUME character it plays and what a session reported of it, and
#                                  the profile's own preferences
#     <root>/<slug>/knowledge.json the rooms it has been in
#     <root>/.deleted/<slug>-<unix time>/   a deleted profile's folder, kept to be recovered by hand
#
# Every file is written beside itself first and renamed into place, so a failed write never
# truncates what was there. Nothing at all is written while `persist` is false, which is how the
# tests run: the index is then kept in memory only.

const SCHEMA: int = 1
const DEFAULT_ROOT: String = "user://profiles"
const INDEX_FILE: String = "index.json"
const PROFILE_FILE: String = "profile.json"
const DELETED_FOLDER: String = ".deleted"
## MUME's names are letters only, and this long at most.
const NAME_MIN: int = 2
const NAME_MAX: int = 20
const OFFLINE_PREFIX: String = "offline-"
const NAMELESS: String = "Nameless"
## How long after the first field set and not yet written the profile is written (a few seconds: these are small and rare).
const SAVE_DELAY_MS: int = 3000

## A profile was opened to be played (open_profile()): whatever keeps something in a profile (the group's pins, the slots'
## choices, the badges' wimpy, the spells' lengths, the friends' list) takes it in here, saved through `store`.
signal profile_opened(store: ProfileStore, profile: Dictionary)

## The profile being played: what profile_opened last said, {} before the first.
var opened: Dictionary = {}
var live_knowledge: ProfileKnowledge
var root: String = DEFAULT_ROOT
var persist: bool = true
var index: Dictionary = {"schema": SCHEMA, "last": "", "profiles": []}
## Why the last call that could fail did, or "".
var error: String = ""
## What create and save_profile would have written, by slug, while nothing may be.
var _unsaved: Dictionary = {}
## The profiles changed through set_field() and not yet written, by slug (the very dictionaries their owners hold).
var _pending: Dictionary = {}
## The one debounced save for every field set_field() changes (bind()); null until the store has a place in the tree.
var _saver: SavedStore = null

func _init(at: String = DEFAULT_ROOT, keep: bool = true) -> void:
	root = at.trim_suffix("/")
	persist = keep and not touches_users_profiles(root)
	load_index()

## A script run (a test, a probe, a capture) must never write the player's own profiles: user:// of a script run is
## the machine's real one when XDG_DATA_HOME is not set (run.sh sets a test one). Such a store keeps nothing and says so
## (2026-10-17: the real profile was rewritten at the time tests and gates ran in other worktrees).
static func touches_users_profiles(at: String) -> bool:
	if not ScriptRun.players_file(at) or not (at == DEFAULT_ROOT or at.begins_with(DEFAULT_ROOT + "/")):
		return false
	push_error("ProfileStore: a script run may not write the real %s; this store keeps nothing (set XDG_DATA_HOME)" % at)
	return true

# -- Names ------------------------------------------------------------------------------

## The name as MUME would write it: trimmed, its first letter a capital and the rest small.
static func tidy_name(name: String) -> String:
	var bare: String = name.strip_edges()
	if bare.is_empty():
		return ""
	return bare.left(1).to_upper() + bare.substr(1).to_lower()

## The folder a name is kept under.
static func slug_of(name: String) -> String:
	return tidy_name(name).validate_filename().to_lower()

func name_problem(name: String, keeping: String = "") -> String:
	var tidy: String = tidy_name(name)
	var spelling: String = spelling_problem(tidy)
	if not spelling.is_empty():
		return spelling
	if slug_of(tidy) != keeping and not row(slug_of(tidy)).is_empty():
		return "There is already a profile called %s." % tidy
	for entry: Dictionary in list():
		if str(entry.get("slug", "")) != keeping and tidy_name(str(entry.get("name", ""))) == tidy:
			return "There is already a profile called %s." % tidy
	return ""

static func is_letter(code: int) -> bool:
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122) \
		or (code >= 0xC0 and code <= 0xD6) or (code >= 0xD8 and code <= 0xF6) \
		or (code >= 0xF8 and code <= 0xFF) or (code >= 0x0100 and code <= 0x024F)

static func spelling_problem(name: String) -> String:
	var tidy: String = tidy_name(name)
	if tidy.is_empty():
		return "A name is needed."
	for letter: String in tidy:
		if not is_letter(letter.unicode_at(0)):
			return "Letters only, as in MUME."
	if tidy.length() < NAME_MIN:
		return "At least %d letters." % NAME_MIN
	if tidy.length() > NAME_MAX:
		return "At most %d letters." % NAME_MAX
	return ""

static func one_name(profile: Dictionary) -> bool:
	if not profile.has(FORMER_CHARACTER):
		return false
	var played: String = tidy_name(str(profile[FORMER_CHARACTER]))
	if not played.is_empty():
		profile["name"] = played
	profile.erase(FORMER_CHARACTER)
	return true

# -- The index --------------------------------------------------------------------------

func folder(slug: String) -> String:
	return root.path_join(slug)

func load_index() -> void:
	index = {"schema": SCHEMA, "last": "", "profiles": []}
	var path: String = root.path_join(INDEX_FILE)
	var parsed: Dictionary = read_json(path)
	if parsed.get("profiles") is Array:
		index = parsed
		return
	var directory := DirAccess.open(root)
	if directory == null:
		return
	for slug: String in directory.get_directories():
		if slug.begins_with("."):
			continue
		var profile: Dictionary = read_json(folder(slug).path_join(PROFILE_FILE))
		if not profile.is_empty():
			TypedRead.arr(index, "profiles").append(row_of(slug, profile))

static func offline_only(profile_or_row: Dictionary) -> bool:
	return str(profile_or_row.get("slug", "")).begins_with(OFFLINE_PREFIX)

static func label_of(profile_or_row: Dictionary) -> String:
	var name: String = str(profile_or_row.get("name", "")).strip_edges()
	return name if not name.is_empty() else NAMELESS

## The MUME profiles, the one played most recently first.
func list() -> Array[Dictionary]:
	return rows_of(false)

## The offline characters, the one played most recently first.
func list_offline() -> Array[Dictionary]:
	return rows_of(true)

func rows_of(offline: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry: Variant in index.get("profiles", []):
		if entry is Dictionary and offline_only(TypedRead.dict_of(entry)) == offline:
			rows.append(entry)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_used: int = TypedRead.int_of(a, "last_used", 0)
		var b_used: int = TypedRead.int_of(b, "last_used", 0)
		if a_used != b_used:
			return a_used > b_used
		return str(a.get("slug", "")) < str(b.get("slug", "")))
	return rows

func find_character(character: String) -> Dictionary:
	var wanted: String = character.strip_edges().to_lower()
	if wanted.is_empty():
		return {}
	for entry: Dictionary in list():
		var found: Dictionary = load_profile(str(entry.get("slug", "")))
		if found.is_empty():
			continue
		if plays_of(found).to_lower() == wanted:
			return found
	return {}

func row(slug: String) -> Dictionary:
	for entry: Variant in index.get("profiles", []):
		if entry is Dictionary and str(TypedRead.dict_of(entry).get("slug", "")) == slug:
			return entry
	return {}

## The profile played last, where it still exists.
func last_slug(offline: bool = false) -> String:
	var last: String = str(index.get(last_key(offline), ""))
	return last if not row(last).is_empty() else ""

static func last_key(offline: bool) -> String:
	return "last_offline" if offline else "last"

## A deep copy of a Dictionary or an Array; any other value as it is.
static func deep_copy(value: Variant) -> Variant:
	if value is Dictionary:
		var d: Dictionary = value
		return d.duplicate(true)
	if value is Array:
		var a: Array = value
		return a.duplicate(true)
	return value

static func row_of(slug: String, profile: Dictionary) -> Dictionary:
	return {"slug": slug, "name": str(profile.get("name", "")), "race": str(profile.get("race", "")),
		"class": str(profile.get("class", "")), "created": TypedRead.int_of(profile, "created", 0),
		"last_used": TypedRead.int_of(profile, "last_used", 0)}

func put_row(slug: String, profile: Dictionary) -> void:
	var rows: Array = index.get("profiles", [])
	var fresh: Dictionary = row_of(slug, profile)
	for i: int in range(rows.size()):
		if rows[i] is Dictionary and str(TypedRead.dict_of(rows[i]).get("slug", "")) == slug:
			rows[i] = fresh
			return
	rows.append(fresh)
	index["profiles"] = rows

func save_index(confirm: bool = false) -> Error:
	var path := root.path_join(INDEX_FILE)
	if confirm and persist and IoQueue.shared() != null:
		var job := IoQueue.run(JsonFile.write.bind(path, index.duplicate(true), JsonFile.Style.TAB), path)
		var result: Error = job.wait_to_finish()
		return result
	return write_json(path, index)

# -- Profiles ---------------------------------------------------------------------------

func create(fields: Dictionary, source_slug: String = "",
		groups: PackedStringArray = [], knowledge: bool = false) -> Dictionary:
	error = name_problem(str(fields.get("name", "")))
	if not error.is_empty():
		return {}
	var name: String = tidy_name(str(fields.get("name", "")))
	return create_as(fields, name, slug_of(name), source_slug, groups, knowledge)

func create_as(fields: Dictionary, name: String, slug: String, source_slug: String = "",
		groups: PackedStringArray = [], knowledge: bool = false) -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system())
	var profile: Dictionary = {
		"schema": SCHEMA,
		"name": name,
		"sex": str(fields.get("sex", "male")),
		"side": str(fields.get("side", "free")),
		"race": str(fields.get("race", "")),
		"subrace": str(fields.get("subrace", "")),
		"class": str(fields.get("class", "")),
		"model": str(fields.get("model", "")),
		"avatar_id": str(fields.get("avatar_id", "")),
		"mode": str(fields.get("mode", "cartographer")),
		"observed": {"name": "", "race": "", "subrace": "", "level": 0},
		"created": now,
		"last_used": now,
		"prefs": TypedRead.dict_of(fields.get("prefs", {})).duplicate(true),
	}
	if fields.get("discovery") is Dictionary:
		DiscoveryOptions.store_in(profile, TypedRead.dict(fields, "discovery"))
	var new_folder: bool = persist and not DirAccess.dir_exists_absolute(folder(slug))
	if new_folder and DirAccess.make_dir_recursive_absolute(folder(slug)) != OK:
		error = "Could not make the folder " + folder(slug)
		return {}
	profile["slug"] = slug
	if not source_slug.is_empty() and (knowledge or not groups.is_empty()):
		var targets: PackedStringArray = []
		if _copy_groups(profile, source_slug, groups, knowledge, targets) != OK:
			if new_folder:
				for target: String in targets:
					if FileAccess.file_exists(target):
						DirAccess.remove_absolute(target)
				DirAccess.remove_absolute(folder(slug))
			return {}
	index[last_key(offline_only(profile))] = slug
	if save_profile(profile) != OK:
		return {}
	return profile

func offline_name_problem(name: String) -> String:
	var tidy: String = tidy_name(name)
	if tidy.is_empty():
		return ""
	var spelling: String = spelling_problem(tidy)
	if not spelling.is_empty():
		return spelling
	for entry: Dictionary in list_offline():
		if tidy_name(str(entry.get("name", ""))) == tidy:
			return "There is already an offline character called %s." % tidy
	return ""

func create_offline(fields: Dictionary, source_slug: String = "",
		groups: PackedStringArray = [], knowledge: bool = false) -> Dictionary:
	error = offline_name_problem(str(fields.get("name", "")))
	if not error.is_empty():
		return {}
	var number: int = 1
	while not row(OFFLINE_PREFIX + str(number)).is_empty() or (persist and DirAccess.dir_exists_absolute(folder(OFFLINE_PREFIX + str(number)))):
		number += 1
	return create_as(fields, tidy_name(str(fields.get("name", ""))), OFFLINE_PREFIX + str(number), source_slug, groups, knowledge)

const START_OTHER: String = "other"
const START_TEMPLATES: String = "templates"
const START_IMPORT: String = "import"
## What is copied, in groups the dialog shows ticked, each uncheckable. The rules' groups are the kinds of line of the
## new character's config file (ConfigTree.start_character()); the rest are the profile's own, copied by copy_groups().
## Discovery options travel in the dialog's Discovery section, which the group fills from the source. Never copied,
## never offered (decision 3): the Log and Highlight rules, which are the user's, client-wide, and the actions and Gags.
const GROUP_ALIASES: String = "aliases"
const GROUP_BINDINGS: String = "bindings"
const GROUP_VARIABLES: String = "variables"
const GROUP_ACTION_BAR: String = "action_bar"
const GROUP_DISCOVERY: String = "discovery"
const GROUP_SETTINGS: String = "settings"
const GROUPS: PackedStringArray = [GROUP_ALIASES, GROUP_BINDINGS, GROUP_VARIABLES, GROUP_ACTION_BAR, GROUP_DISCOVERY, GROUP_SETTINGS]
const GROUP_NAMES: Dictionary[String, String] = {GROUP_ALIASES: "Aliases", GROUP_BINDINGS: "Bindings",
	GROUP_VARIABLES: "Variables", GROUP_ACTION_BAR: "Action bar cells", GROUP_DISCOVERY: "Discovery options",
	GROUP_SETTINGS: "Other settings"}
const SETTINGS_FIELDS: PackedStringArray = ["friends", "group_view", "wimpy_share"]
## The action bar's cells, by character (ActionButtons.SLOTS_FIELD).
const SLOTS_FIELD: String = "slots"
const KNOWLEDGE_FILE: String = ProfileKnowledge.FILE

static func plays_of(profile: Dictionary) -> String:
	if offline_only(profile):
		return str(profile.get("slug", ""))
	return tidy_name(str(profile.get("name", "")))

## Copies into `profile` (made already) the groups `groups` of the profile kept under `source_slug`, and its knowledge
## of the map where `knowledge`. Saves `profile`. OK, or why not in `error`.
func copy_groups(profile: Dictionary, source_slug: String, groups: PackedStringArray, knowledge: bool = false) -> Error:
	var result: Error = _copy_groups(profile, source_slug, groups, knowledge)
	return save_profile(profile) if result == OK else result

func _copy_groups(profile: Dictionary, source_slug: String, groups: PackedStringArray,
		knowledge: bool, targets: PackedStringArray = []) -> Error:
	var source: Dictionary = load_profile(source_slug)
	if source.is_empty():
		return ERR_DOES_NOT_EXIST
	var into: String = folder(str(profile.get("slug", "")))
	var from: String = folder(source_slug)
	if GROUP_SETTINGS in groups:
		var prefs: Dictionary = profile.get("prefs", {}) if profile.get("prefs") is Dictionary else {}
		var theirs: Dictionary = source.get("prefs", {}) if source.get("prefs") is Dictionary else {}
		for key: String in theirs:
			if key != DiscoveryOptions.PREFS_FIELD and key != DiscoveryOptions.LEGACY_FOUND_DOORS:
				prefs[key] = deep_copy(theirs[key])
		profile["prefs"] = prefs
		for key: String in SETTINGS_FIELDS:
			if source.has(key):
				profile[key] = deep_copy(source[key])
	if GROUP_ACTION_BAR in groups and source.get(SLOTS_FIELD) is Dictionary:
		var all: Dictionary = source[SLOTS_FIELD]
		var record: Variant = all.get(plays_of(source))
		if not record is Dictionary and all.size() == 1:
			record = all.values()[0]
		if record is Dictionary:
			profile[SLOTS_FIELD] = {plays_of(profile): TypedRead.dict_of(record).duplicate(true)}
	if persist and knowledge:
		targets.append(into.path_join(KNOWLEDGE_FILE))
		var result: Error = _copy_knowledge(from, into)
		if result != OK:
			return result
	if persist and GROUP_SETTINGS in groups and DirAccess.dir_exists_absolute(from):
		var directory := DirAccess.open(from)
		if directory == null:
			error = "Could not open " + from
			return ERR_CANT_OPEN
		for file: String in directory.get_files():
			if file == PROFILE_FILE or file == KNOWLEDGE_FILE or file.ends_with(".tmp"):
				continue
			var target: String = into.path_join(file)
			targets.append(target)
			var copied: Error = DirAccess.copy_absolute(from.path_join(file), target)
			if copied != OK:
				error = "Could not copy %s (%s)" % [file, error_string(copied)]
				return copied
	return OK

func _copy_knowledge(from: String, into: String) -> Error:
	var path: String = from.path_join(KNOWLEDGE_FILE)
	var records: Dictionary
	if is_instance_valid(live_knowledge) and live_knowledge.path == path:
		if not live_knowledge.persist and not live_knowledge.error.is_empty():
			error = live_knowledge.error
			return ERR_FILE_CORRUPT
		records = live_knowledge.data
	else:
		if not IoQueue.has_file(path):
			return OK
		var saved := ProfileKnowledge.new()
		saved.open(from, false)
		error = saved.error
		records = saved.data
		saved.free()
		if not error.is_empty():
			return ERR_FILE_CORRUPT
	var result: Error = ProfileKnowledge.write_out(into.path_join(KNOWLEDGE_FILE), records)
	if result != OK:
		error = "Could not copy map knowledge from %s (%s)" % [from, error_string(result)]
	return result

## The profile kept under `slug`, with its `slug` added, or an empty dictionary.
func load_profile(slug: String) -> Dictionary:
	if slug.is_empty():
		return {}
	var profile: Dictionary = read_json(folder(slug).path_join(PROFILE_FILE))
	if profile.is_empty():
		# Kept in memory only, while nothing is written.
		profile = TypedRead.dict(_unsaved, slug).duplicate(true)
	if profile.is_empty():
		error = "No profile called " + slug
		return {}
	profile["slug"] = slug
	if one_name(profile):
		put_row(slug, profile)
	return profile

# -- The fields: the one way a profile is read and changed in play (ARCH.10) ----------------------------------

## Gives the store's debounced save a place in the tree: a child of `parent` that calls process_frame_work() each frame, writes
## what is left at the close request and the free, and is found by QuitExit. One timer for every field set, whoever sets it.
func bind(parent: Node) -> void:
	if _saver != null or parent == null:
		return
	var ticker := ProfileSaver.new()
	ticker.name = "ProfileSaver"
	ticker.store = self
	parent.add_child(ticker)
	_saver = SavedStore.new(ticker, save_at_exit, SAVE_DELAY_MS)

## `field` of `profile`, or `fallback` where it has none.
static func get_field(profile: Dictionary, field: String, fallback: Variant = null) -> Variant:
	return profile.get(field, fallback)

## Puts `value` in `profile`'s `field` and nothing else: the profile is not marked, nothing is written (a profile being made,
## or a field written by whoever saves the profile next).
static func put_field(profile: Dictionary, field: String, value: Variant) -> void:
	profile[field] = value

## Puts `value` in `field` and writes the profile a few seconds after the first change not yet written (SAVE_DELAY_MS), at once
## when the window is closed, the profile is switched (flush()) or the store is freed. A profile without a slug is not kept.
func set_field(profile: Dictionary, field: String, value: Variant) -> void:
	profile[field] = value
	var slug: String = str(profile.get("slug", ""))
	if slug.is_empty():
		return
	_pending[slug] = profile
	if _saver != null:
		_saver.touch()

## Puts `value` in `field` and writes the profile now (a mark made from a menu, a choice made once).
func set_field_now(profile: Dictionary, field: String, value: Variant) -> Error:
	profile[field] = value
	return save_profile(profile)

## Puts Discovery's `values` (every option, DiscoveryOptions.of()) in `profile`'s preferences and writes the profile now (what
## else was put in it with put_field() rides along): the Settings window's choices, the edit view's section.
func set_fields_now(profile: Dictionary, values: Dictionary) -> Error:
	for field: String in values:
		put_field(profile, field, values[field])
	return save_profile(profile)

func set_discovery(profile: Dictionary, values: Dictionary) -> Error:
	DiscoveryOptions.store_in(profile, values)
	return save_profile(profile)

## The debounced save (null until bind()): its window, for the tests.
func saver() -> SavedStore:
	return _saver

## Whether a field set has not been written yet.
func pending() -> bool:
	return not _pending.is_empty()

## Writes what is not yet written, now. The first error, or OK.
func flush() -> Error:
	if _saver != null:
		_saver.clear()
	var first: Error = OK
	for slug: String in _pending.keys():
		var result: Error = save_profile(TypedRead.dict(_pending, slug))
		if result != OK and first == OK:
			first = result
	return first

## The frame's work: the save once its time has come.
func process_frame_work() -> void:
	if _saver != null and _saver.due(false):
		flush()

## The bound node's _notification(): what is left is written at the close request and at the free.
func notify(what: int) -> bool:
	return _saver != null and _saver.notify(what)

## What is left to write, written (the close request, the free, and QuitExit before the process ends without the free).
## Whether it wrote.
func save_at_exit() -> bool:
	var wrote: bool = not _pending.is_empty()
	flush()
	return wrote

## Writes the profile and brings its row in the index up to date. The slug is where it is kept,
## not part of what is kept.
func save_profile(profile: Dictionary) -> Error:
	var slug: String = str(profile.get("slug", ""))
	if slug.is_empty():
		error = "A profile without a slug cannot be saved."
		return ERR_INVALID_PARAMETER
	var kept: Dictionary = profile.duplicate(true)
	kept.erase("slug")
	put_row(slug, kept)
	if not persist:
		_unsaved[slug] = kept
		_settled(slug, profile)
		return OK
	var result: Error = write_json(folder(slug).path_join(PROFILE_FILE), kept)
	if result != OK:
		error = "Could not write the profile %s (%s)" % [slug, error_string(result)]
		return result
	_settled(slug, profile)
	return save_index()

## `profile` is written: nothing of it waits.
func _settled(slug: String, profile: Dictionary) -> void:
	if _pending.has(slug) and is_same(_pending[slug], profile):
		_pending.erase(slug)

const EDITABLE_FIELDS: PackedStringArray = ["class", "model", "mode", "avatar_id"]
const FORMER_CHARACTER: String = "character"

func update_identity(slug: String, fields: Dictionary) -> Dictionary:
	var profile := TypedRead.dict(_pending, slug).duplicate(true) if _pending.has(slug) else load_profile(slug)
	if profile.is_empty():
		return {}
	for key: String in EDITABLE_FIELDS:
		if fields.has(key):
			profile[key] = str(fields[key])
	if fields.get("discovery") is Dictionary:
		DiscoveryOptions.store_in(profile, TypedRead.dict(fields, "discovery"))
	if save_profile(profile) != OK:
		return {}
	_pending.erase(slug)
	return profile

## Marks the profile as the one being played now, and the one to offer first next time.
## Says that `chosen` is the profile now played: everything bound to this store takes it in.
func open_profile(chosen: Dictionary) -> void:
	opened = chosen
	profile_opened.emit(self, chosen)

func touch(profile: Dictionary) -> Error:
	profile["last_used"] = int(Time.get_unix_time_from_system())
	index[last_key(offline_only(profile))] = str(profile.get("slug", ""))
	return save_profile(profile)

func delete(slug: String) -> Error:
	IoQueue.settle(folder(slug))
	if row(slug).is_empty():
		error = "No profile called " + slug
		return ERR_DOES_NOT_EXIST
	var target: String = ""
	if persist and DirAccess.dir_exists_absolute(folder(slug)):
		var bin: String = root.path_join(DELETED_FOLDER)
		var made: Error = DirAccess.make_dir_recursive_absolute(bin)
		if made != OK:
			error = "Could not make the folder %s (%s)" % [bin, error_string(made)]
			return made
		target = bin.path_join("%s-%d" % [slug, int(Time.get_unix_time_from_system())])
		var suffix: int = 1
		while DirAccess.dir_exists_absolute(target):
			target = bin.path_join("%s-%d-%d" % [slug, int(Time.get_unix_time_from_system()), suffix])
			suffix += 1
		var moved: Error = DirAccess.rename_absolute(folder(slug), target)
		if moved != OK:
			error = "Could not move %s aside (%s)" % [slug, error_string(moved)]
			return moved
	var previous := index.duplicate(true)
	var rows: Array = index.get("profiles", [])
	for i: int in range(rows.size() - 1, -1, -1):
		if rows[i] is Dictionary and str(TypedRead.dict_of(rows[i]).get("slug", "")) == slug:
			rows.remove_at(i)
	var offline: bool = offline_only({"slug": slug})
	if str(index.get(last_key(offline), "")) == slug:
		var remaining: Array[Dictionary] = rows_of(offline)
		index[last_key(offline)] = str(remaining[0]["slug"]) if not remaining.is_empty() else ""
	var saved: Error = save_index(true)
	if saved != OK:
		index = previous
		error = "Could not save the profile index (%s)" % error_string(saved)
		if not target.is_empty() and DirAccess.rename_absolute(target, folder(slug)) != OK:
			error += ". The profile is still in " + target
		return saved
	_pending.erase(slug)
	_unsaved.erase(slug)
	return OK

# -- Files ------------------------------------------------------------------------------

static func read_json(path: String) -> Dictionary:
	if not IoQueue.has_file(path):
		return {}
	var parsed: Variant = IoQueue.read_json(path)
	return JsonFile.whole_numbers(parsed) if parsed is Dictionary else {}

## Writes one of the store's files, whole or not at all, by the game's writer (IoQueue.replace(), off the main thread:
## a profile is written in play, a wimpy or an experience floor at a time), or at once where none is installed. A
## write that fails is the writer's warning. Nothing while `persist` is false.
func write_json(path: String, data: Dictionary) -> Error:
	if not persist:
		return OK
	if IoQueue.shared() == null:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		return JsonFile.write(path, data, JsonFile.Style.TAB)
	IoQueue.replace(path, JsonFile.text(data, JsonFile.Style.TAB))
	return OK
