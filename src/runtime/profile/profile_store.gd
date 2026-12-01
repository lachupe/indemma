class_name ProfileStore
extends RefCounted

# Where each player's own data is kept: one folder per profile under a root, which is
# user://profiles/ unless a test names another. The root holds an index of the profiles, for
# the picker and for which one was played last; each profile's folder holds the profile itself
# and what it knows of the map (see ProfileKnowledge).
#
#     <root>/index.json            {"schema":1, "last": slug, "profiles": [{slug, name, race, class, created, last_used}]}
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
## How long after the first field set and not yet written the profile is written (a few seconds: these are small and rare).
const SAVE_DELAY_MS: int = 3000

## A profile was opened to be played (open_profile()): whatever keeps something in a profile (the group's pins, the slots'
## choices, the badges' wimpy, the spells' lengths, the friends' list) takes it in here, saved through `store`.
signal profile_opened(store: ProfileStore, profile: Dictionary)

## The profile being played: what profile_opened last said, {} before the first.
var opened: Dictionary = {}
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

## Why the name cannot be used, or "" when it can. `keeping` is the slug of a profile that may
## keep its own name.
func name_problem(name: String, keeping: String = "") -> String:
	var tidy: String = tidy_name(name)
	if tidy.is_empty():
		return "A name is needed."
	for character: String in tidy:
		var code: int = character.unicode_at(0)
		if not ((code >= 65 and code <= 90) or (code >= 97 and code <= 122)):
			return "Letters only, as in MUME."
	if tidy.length() < NAME_MIN:
		return "At least %d letters." % NAME_MIN
	if tidy.length() > NAME_MAX:
		return "At most %d letters." % NAME_MAX
	var slug: String = slug_of(tidy)
	if slug != keeping and not row(slug).is_empty():
		return "There is already a profile called %s." % tidy
	return ""

## Why `name` cannot be the MUME character a profile plays, or "" when it can. The field is
## optional: a blank one means the character has the profile's own name. The spelling rules are
## MUME's, as for a profile's name; two profiles may play the same character.
static func character_problem(name: String) -> String:
	var tidy: String = tidy_name(name)
	if tidy.is_empty():
		return ""
	for character: String in tidy:
		var code: int = character.unicode_at(0)
		if not ((code >= 65 and code <= 90) or (code >= 97 and code <= 122)):
			return "The character's name: letters only, as in MUME."
	if tidy.length() < NAME_MIN or tidy.length() > NAME_MAX:
		return "The character's name: %d to %d letters." % [NAME_MIN, NAME_MAX]
	return ""

# -- The index --------------------------------------------------------------------------

func folder(slug: String) -> String:
	return root.path_join(slug)

func load_index() -> void:
	index = {"schema": SCHEMA, "last": "", "profiles": []}
	var path: String = root.path_join(INDEX_FILE)
	if FileAccess.file_exists(path):
		var parsed: Variant = read_json(path)
		if TypedRead.dict_of(parsed).get("profiles") is Array:
			index = parsed
			return
	# No index, or a broken one: the folders themselves say which profiles there are.
	var directory := DirAccess.open(root)
	if directory == null:
		return
	for slug: String in directory.get_directories():
		if slug.begins_with("."):
			continue
		var profile: Dictionary = read_json(folder(slug).path_join(PROFILE_FILE))
		if not profile.is_empty():
			TypedRead.arr(index, "profiles").append(row_of(slug, profile))

## The profiles, the one played most recently first.
func list() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry: Variant in index.get("profiles", []):
		if entry is Dictionary:
			rows.append(entry)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_used: int = TypedRead.int_of(a, "last_used", 0)
		var b_used: int = TypedRead.int_of(b, "last_used", 0)
		if a_used != b_used:
			return a_used > b_used
		return str(a.get("slug", "")) < str(b.get("slug", "")))
	return rows

## The profile that plays MUME character `character` (its `character` field, or its own name where that
## is blank), the one played last where several do; {} for none. Reads each profile's file.
func find_character(character: String) -> Dictionary:
	var wanted: String = character.strip_edges().to_lower()
	if wanted.is_empty():
		return {}
	for entry: Dictionary in list():
		var found: Dictionary = load_profile(str(entry.get("slug", "")))
		if found.is_empty():
			continue
		var plays: String = str(found.get("character", ""))
		if plays.is_empty():
			plays = str(found.get("name", ""))
		if plays.to_lower() == wanted:
			return found
	return {}

func row(slug: String) -> Dictionary:
	for entry: Variant in index.get("profiles", []):
		if entry is Dictionary and str(TypedRead.dict_of(entry).get("slug", "")) == slug:
			return entry
	return {}

## The profile played last, where it still exists.
func last_slug() -> String:
	var last: String = str(index.get("last", ""))
	return last if not row(last).is_empty() else ""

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

func save_index() -> Error:
	return write_json(root.path_join(INDEX_FILE), index)

# -- Profiles ---------------------------------------------------------------------------

## A new profile from what the creation screen chose: `name`, `sex`, `side`, `race`, `subrace`,
## `class`, `model` and `mode`, and `character` where the MUME character has another name than the
## profile. Returns it, with its `slug`, or an empty dictionary with `error` saying why not.
func create(fields: Dictionary) -> Dictionary:
	error = name_problem(str(fields.get("name", "")))
	if error.is_empty():
		error = character_problem(str(fields.get("character", "")))
	if not error.is_empty():
		return {}
	var now: int = int(Time.get_unix_time_from_system())
	var name: String = tidy_name(str(fields.get("name", "")))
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
		"character": tidy_name(str(fields.get("character", ""))),
		"observed": {"name": "", "race": "", "subrace": "", "level": 0},
		"created": now,
		"last_used": now,
		"prefs": {"view_mode": "high"},
	}
	# The create-profile dialog's Discovery section (FEAT.9): its options beside the mode.
	if fields.get("discovery") is Dictionary:
		DiscoveryOptions.store_in(profile, TypedRead.dict(fields, "discovery"))
	var slug: String = slug_of(name)
	if persist and DirAccess.make_dir_recursive_absolute(folder(slug)) != OK:
		error = "Could not make the folder " + folder(slug)
		return {}
	profile["slug"] = slug
	index["last"] = slug
	if save_profile(profile) != OK:
		return {}
	return profile

## What a new profile starts from (FEAT.9; the user, 2026-10-17): the shipped defaults (almost empty: nothing copied),
## My profile (the user's Core rules, and the per-profile settings of the profile played now), or another profile.
const START_DEFAULTS: String = "defaults"
const START_MINE: String = "mine"
const START_OTHER: String = "other"
## What is copied, in groups the dialog shows ticked, each uncheckable. The rules' groups are files of the user folder
## (InputProfile: aliases, bindings, vars, buttons), copied by the dialog (ProfileScreen.copy_rules()); the rest are
## the profile's own, copied by copy_groups(). Discovery options travel in the dialog's Discovery section, which the
## group fills from the source. Never copied, never offered (decision 3): the Log and Highlight rules, which are the
## user's, client-wide -- highlights.txt and its state in the user folder, the Log's rules in MMapper -- and nothing of
## them is kept in a profile. The actions and Gags (actions.txt, FEAT.368) are the Core's for all, a Character's own
## where it has them, and not copied.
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
## The other per-profile settings beside the preferences: the friends' hand list, the group frames' pins, the wimpy
## share. What a session observed of the character (its level, the experience floors, the spells' lengths) is not a
## setting and stays the source's.
const SETTINGS_FIELDS: PackedStringArray = ["friends", "group_frames", "wimpy_share"]
## The action bar's cells, by character (ActionButtons.SLOTS_FIELD).
const SLOTS_FIELD: String = "slots"
const KNOWLEDGE_FILE: String = "knowledge.json"

## The MUME character `profile` plays: its `character`, or its own name where that is blank.
static func plays_of(profile: Dictionary) -> String:
	var plays: String = str(profile.get("character", ""))
	return tidy_name(plays if not plays.is_empty() else str(profile.get("name", "")))

## Copies into `profile` (made already) the groups `groups` of the profile kept under `source_slug`, and its knowledge
## of the map where `knowledge`. Saves `profile`. OK, or why not in `error`.
func copy_groups(profile: Dictionary, source_slug: String, groups: PackedStringArray, knowledge: bool = false) -> Error:
	var source: Dictionary = load_profile(source_slug)
	if source.is_empty():
		return ERR_DOES_NOT_EXIST
	var into: String = folder(str(profile.get("slug", "")))
	var from: String = folder(source_slug)
	if GROUP_SETTINGS in groups:
		var prefs: Dictionary = profile.get("prefs", {}) if profile.get("prefs") is Dictionary else {}
		var theirs: Dictionary = source.get("prefs", {}) if source.get("prefs") is Dictionary else {}
		for key: String in theirs:
			# Discovery's are the dialog's section's, already in `profile`.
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
	if persist:
		var directory := DirAccess.open(from)
		if directory != null:
			for file: String in directory.get_files():
				if file == PROFILE_FILE or file == KNOWLEDGE_FILE or file.ends_with(".tmp") or GROUP_SETTINGS not in groups:
					continue
				DirAccess.copy_absolute(from.path_join(file), into.path_join(file))
	if knowledge and persist and FileAccess.file_exists(from.path_join(KNOWLEDGE_FILE)):
		var copied: Error = DirAccess.copy_absolute(from.path_join(KNOWLEDGE_FILE), into.path_join(KNOWLEDGE_FILE))
		if copied != OK:
			error = "Could not copy the knowledge of %s (%s)" % [source_slug, error_string(copied)]
			return copied
	return save_profile(profile)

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

## Edit only identity/presentation fields and Discovery's options; keep knowledge, other preferences, friends and XP data.
## The folder/name remains stable. Changing the MUME character is supported separately. Race, subrace, sex and side
## are not among them: they stay as the profile was made (the user, 2026-12-01: "There should be not much selection for
## an existing char btw - race, sex, side are chosen"; ProfileScreen.FIXED_WORDS).
const EDITABLE_FIELDS: PackedStringArray = ["character", "class", "model", "mode", "avatar_id"]

func update_identity(slug: String, fields: Dictionary) -> Dictionary:
	var profile: Dictionary = load_profile(slug)
	if profile.is_empty():
		return {}
	error = character_problem(str(fields.get("character", profile.get("character", ""))))
	if not error.is_empty():
		return {}
	var previous_character: String = str(profile.get("character", ""))
	for key: String in EDITABLE_FIELDS:
		if fields.has(key):
			profile[key] = str(fields[key])
	profile["character"] = tidy_name(str(profile.get("character", "")))
	# The edit view's Discovery section (FEAT.9) beside the mode.
	if fields.get("discovery") is Dictionary:
		DiscoveryOptions.store_in(profile, TypedRead.dict(fields, "discovery"))
	if profile.get("character", "") != previous_character:
		profile["observed"] = {"name": "", "race": "", "subrace": "", "level": 0}
	if save_profile(profile) != OK:
		return {}
	return profile

## Marks the profile as the one being played now, and the one to offer first next time.
## Says that `chosen` is the profile now played: everything bound to this store takes it in.
func open_profile(chosen: Dictionary) -> void:
	opened = chosen
	profile_opened.emit(self, chosen)

func touch(profile: Dictionary) -> Error:
	profile["last_used"] = int(Time.get_unix_time_from_system())
	index["last"] = str(profile.get("slug", ""))
	return save_profile(profile)

## Moves the profile's folder to <root>/.deleted/<slug>-<unix time>/, where it can be recovered by
## hand, and drops it from the index. Nothing is ever erased.
func delete(slug: String) -> Error:
	# Nothing the writer holds for the folder is written after it is moved away.
	IoQueue.settle()
	if row(slug).is_empty():
		error = "No profile called " + slug
		return ERR_DOES_NOT_EXIST
	if persist and DirAccess.dir_exists_absolute(folder(slug)):
		var bin: String = root.path_join(DELETED_FOLDER)
		DirAccess.make_dir_recursive_absolute(bin)
		var target: String = bin.path_join("%s-%d" % [slug, int(Time.get_unix_time_from_system())])
		var suffix: int = 1
		while DirAccess.dir_exists_absolute(target):
			target = bin.path_join("%s-%d-%d" % [slug, int(Time.get_unix_time_from_system()), suffix])
			suffix += 1
		var moved: Error = DirAccess.rename_absolute(folder(slug), target)
		if moved != OK:
			error = "Could not move %s aside (%s)" % [slug, error_string(moved)]
			return moved
	_unsaved.erase(slug)
	var rows: Array = index.get("profiles", [])
	for i: int in range(rows.size() - 1, -1, -1):
		if rows[i] is Dictionary and str(TypedRead.dict_of(rows[i]).get("slug", "")) == slug:
			rows.remove_at(i)
	if str(index.get("last", "")) == slug:
		var remaining: Array[Dictionary] = list()
		index["last"] = str(remaining[0]["slug"]) if not remaining.is_empty() else ""
	return save_index() if persist else OK

# -- Files ------------------------------------------------------------------------------

static func read_json(path: String) -> Dictionary:
	# A file the writer still holds is written before it is read.
	IoQueue.settle()
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read(path)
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
