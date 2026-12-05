class_name FoundLayer
extends RefCounted

# The found layer (docs/current/map-knowledge.md, "The found layer", TODO R.4): what the space rules and the layout found, kept as shipped data in
# data/overlays/found.json, made by the found tool and read at load. This file holds its format and everything about
# it that is not the tool's run: reading, checking and writing the file, the header check against a map, and the matcher
# that keeps a space's id from one run to the next (section 3). The stored spaces in SpaceRules' shape are
# SpaceRulesLoad.as_rules(); the diff a run proposes with the user's accept and reject (section 4) is bake/steps/found_review.gd.
#
# The file is overlay-shaped (`world`, `schema`, `spaces`, `rooms`), so the key binding reads it, but OverlayIO keeps it
# apart as MapOverlay.found and never merges it into `data`. Its own sections:
#
#   found     the header: the tool's version, the rules' hash, the layers' hashes, the steps run, when, and a census; `format`
#             is FORMAT. No map hash (ADR 0255, the user: "We should never reference the map hash"): the stored answers apply to
#             any map their keys bind in; a key that binds to no room is reported (MapCatalogue.unresolved_keys)
#   retired   the ids once used and gone: never given again
#   spaces    by stored id, each space's members, front room and what the rules said of it (OverlaySchema.FOUND_SPACE_FIELDS)
#   rooms     a rule's move of a room (`position` with `origin: "rule"`) and room facts no overlay field holds (`found`: the
#             move's front room and order, the bridge a river runs under, the banks a deck may stand between; landing 5)
#   facts     per room, by fact: `sky` and `ways` keyed by room, `maze` and `aloft` lists of rooms
#   held      by id (a space's or a room's) and by diff type: a reviewed rejection of a change, {proposed, why, on},
#             so that the same proposal is not asked again
#   bake      what the bake reads (landing 7); opaque here
#
# Everything the tool handles (the matcher, the diff, accept and reject) works on the file as written, its rooms by
# their stored keys (`mume:<id>`, `fp:<hex>`). Only a load binds them to map ids (OverlayKeys.bind_found()).
#
# Threads: nothing here keeps state; every function works on what it is given.

## The found layer's path, the lowest of MapOverlay.DEFAULTS since R.4's landing 4 (SpaceRulesLoad.for_load() reads it).
const PATH: String = "res://data/overlays/found.json"
## A find's fields for the matcher alone (FoundMatch.same_family()): once a space has its stored id, renamed() (the file) and
## renamed_entries() (a load's spaces, the found tool's reference) leave them out, so the stored and the computed spaces
## are equal field by field (FIX.746: the rules' `family_read` made 40 fresh spaces read as changed).
const MATCHER_ONLY: Array[String] = ["family_read"]
## The version of this format, in the header's `format`. A file of a later format is refused.
const FORMAT: int = 1
## The sections a found file may have besides `world` and `schema`.
const SECTIONS: Array[String] = ["found", "retired", "spaces", "rooms", "facts", "held", "bake"]
## The facts a found file may hold, and whether each is keyed by room (a Dictionary) or a list of rooms. `masonry` and `chamber`
## are MasonryRule's answers the cave shell reads (FIX.816: bake/masonry.py).
const FACTS: Dictionary = {"sky": "keyed", "ways": "keyed", "maze": "list", "aloft": "list", "masonry": "keyed", "chamber": "list"}

const FRONT_SHARE: float = 0.3
const FRONT_BONUS: float = 0.3
## A split or a merge below SpaceIds.KEEP_SHARE: the smaller side lies at least PART_SHARE inside the larger and covers at least
## PART_LEAST of it. A cave cut in three keeps its id in the largest part; a house that took two rooms of a dissolved
## keep of forty does not take the keep's id, and two spaces that only share some rooms are left to the thresholds above.
const PART_SHARE: float = 0.8
const PART_LEAST: float = 0.3

## The kinds of diff entry, in the order a review lists them.
const TYPES: Array[String] = ["added", "gone", "rooms", "front", "name", "kind", "parent", "said", "moved", "unmoved",
	"found", "sky"]
## A found file with nothing in it, under `header`.
static func empty(header: Dictionary = {}) -> Dictionary:
	var top: Dictionary = header.duplicate(true)
	top["format"] = FORMAT
	return {"world": "mume", "schema": OverlaySchema.SCHEMA_V3, "found": top, "retired": [], "spaces": {}, "rooms": {},
		"facts": {}, "held": {}, "bake": {}}

## The header a run writes: what the caller gives (`tool`, `rules`, `layers`, `steps`, `census`) and when. Nothing of the
## map's file: the answers are keyed by stable room keys and hold for any map those keys bind in (no map hash, ADR 0255).
static func header(given: Dictionary = {}) -> Dictionary:
	var top: Dictionary = given.duplicate(true)
	top.erase("map")
	top["format"] = FORMAT
	if not top.has("made"):
		top["made"] = Time.get_datetime_string_from_system(false, false)
	return top

## Whether a file just read is a found layer: it has the `found` header.
static func is_found(candidate: Dictionary) -> bool:
	return candidate.get("found") is Dictionary

## Reads a found file as written (its keys not bound). An absent file is {} with no error, the state of a map nobody
## ran the tool for; a file that does not parse or check is {} with the reason in `errors`.
static func read(path: String, errors: Array[String]) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Dictionary:
		errors.append("Invalid found JSON: " + path)
		return {}
	var file: Dictionary = parsed
	var problem: String = validate(file)
	if not problem.is_empty():
		errors.append("%s (%s)" % [problem, path])
		return {}
	return file

## Returns "" when `file` is a usable found layer, or a description of the first problem.
static func validate(file: Dictionary) -> String:
	if file.get("world") != "mume":
		return "Found layer is not for the mume world"
	# Schema 4 since FEAT.83's rekey (SpaceSchema): spaces with a `front` and a `frame`, read back by as_rules().
	if not OverlaySchema.finite_number(file.get("schema")) or not int(file["schema"]) in [OverlaySchema.SCHEMA_V3, OverlaySchema.SCHEMA]:
		return "Expected overlay schema %d or %d in the found layer" % [OverlaySchema.SCHEMA_V3, OverlaySchema.SCHEMA]
	if not is_found(file):
		return "Found layer has no header"
	var format: Variant = (file["found"] as Dictionary).get("format", FORMAT)
	if not OverlaySchema.finite_number(format) or int(format) > FORMAT:
		return "Found layer format %s is newer than %d" % [str(format), FORMAT]
	for section: Variant in file:
		if not str(section) in SECTIONS and not str(section) in ["world", "schema"]:
			return "Unknown section '%s'" % section
	var retired: Variant = file.get("retired", [])
	if not retired is Array or not (retired as Array).all(func(id: Variant) -> bool: return id is String):
		return "'retired' must be a list of ids"
	for section: String in ["spaces", "rooms", "facts", "held", "bake"]:
		if not file.get(section, {}) is Dictionary:
			return "Found section '%s' must be an object" % section
	var spaces: Dictionary = file.get("spaces", {})
	for id: Variant in spaces:
		if not spaces[id] is Dictionary:
			return "Found space %s must be an object" % id
		var reason: String = OverlaySchema.found_space_error(spaces[id])
		if not reason.is_empty():
			return "%s in spaces/%s" % [reason, id]
	var rooms: Dictionary = file.get("rooms", {})
	for key: Variant in rooms:
		if not OverlaySchema.valid_room_key(key) or not rooms[key] is Dictionary:
			return "Found room %s must be a room key and an object" % key
		var reason: String = OverlaySchema.found_room_error(rooms[key])
		if not reason.is_empty():
			return "%s in rooms/%s" % [reason, key]
	var facts: Dictionary = file.get("facts", {})
	for fact: Variant in facts:
		var reason: String = fact_error(str(fact), facts[fact])
		if not reason.is_empty():
			return reason
	var held: Dictionary = file.get("held", {})
	for id: Variant in held:
		if not held[id] is Dictionary:
			return "Held %s must be an object" % id
		for type: Variant in held[id]:
			var record: Variant = held[id][type]
			if not str(type) in TYPES or not record is Dictionary or not (record as Dictionary).get("proposed") is String:
				return "Held %s/%s must be a diff type and {proposed, why, on}" % [id, type]
	return ""

## Returns "" when one fact of the `facts` section is usable, or the problem.
static func fact_error(fact: String, value: Variant) -> String:
	if not FACTS.has(fact):
		return "Unknown fact '%s'" % fact
	if FACTS[fact] == "list":
		if not value is Array or not (value as Array).all(func(key: Variant) -> bool: return OverlaySchema.valid_room_key(key)):
			return "Fact '%s' must be a list of room keys" % fact
		return ""
	if not value is Dictionary:
		return "Fact '%s' must be an object by room" % fact
	for key: Variant in value:
		if not OverlaySchema.valid_room_key(key):
			return "Fact '%s' names %s, not a room key" % [fact, key]
		var said: Variant = value[key]
		if fact == "sky" and not said in OverlaySchema.SKY_NAMES:
			return "Fact 'sky' of %s is not a sky" % key
		if fact == "ways" and (not said is Dictionary or not (said as Dictionary).values().all(func(kind: Variant) -> bool: return kind is String)):
			return "Fact 'ways' of %s must say a kind by direction" % key
	return ""

## Writes a found file as written: sorted, a line for each space, room, held id, fact or bake entry, so that a git diff
## of a changed space is one changed line (section 2).
static func write(path: String, file: Dictionary) -> Error:
	return AtomicFile.write_text(path, layout(file))

## A found file as its file is laid out (write()).
static func layout(written: Dictionary) -> String:
	var file: Dictionary = JsonFile.whole_numbers(written)
	var lines: PackedStringArray = []
	var keys: Array = file.keys()
	keys.sort()
	for key: Variant in keys:
		var depth: int = 0
		match str(key):
			"spaces", "rooms", "held":
				depth = 1
			"facts", "bake":
				depth = 2
		lines.append("\t%s: %s" % [JSON.stringify(str(key)), spread(file[key], depth, 1)])
	return "{\n" + ",\n".join(lines) + "\n}\n"

## `value` with its first `depth` levels of objects a key to a line, indented by `indent`, and inline below that.
static func spread(value: Variant, depth: int, indent: int) -> String:
	if depth <= 0 or not value is Dictionary or (value as Dictionary).is_empty():
		return OverlayIO.inline(value)
	var keys: Array = (value as Dictionary).keys()
	keys.sort()
	var tabs: String = "\t".repeat(indent + 1)
	var parts: PackedStringArray = []
	for key: Variant in keys:
		parts.append("%s%s: %s" % [tabs, JSON.stringify(str(key)), spread(value[key], depth - 1, indent + 1)])
	return "{\n" + ",\n".join(parts) + "\n" + "\t".repeat(indent) + "}"

# --- The header against a map ----------------------------------------------------------------------------------------

## How a found layer stands (section 5): {"state", "why"}, the state one of
##   "missing"        no found layer: the load computes as today
##   "rules changed"  made by other rules than `rules_hash` (when given): the stored answers are used, with a warning
##   "fresh"          made by these rules
## Never "another map": the answers are keyed by stable room keys and apply to whatever map they bind in (ADR 0255, the user:
## "We should never reference the map hash"); a key that binds to no room is reported by the binding (MapCatalogue.unresolved_keys).
## Which answers an edit changes is the found refresh's question (run the rules, diff the results), never the load's.
static func check(found: Dictionary, rules_hash: String = "") -> Dictionary:
	if not is_found(found):
		return {"state": "missing", "why": "no found layer"}
	var top: Dictionary = found["found"]
	if not rules_hash.is_empty() and str(top.get("rules", "")) != rules_hash:
		return {"state": "rules changed", "why": "made by rules %s, the code's are %s" % [str(top.get("rules", "")).left(12), rules_hash.left(12)]}
	return {"state": "fresh", "why": ""}

# --- The stored spaces for the layout --------------------------------------------------------------------------------

## The keys of `keys` that `catalogue` has, as strings; all of them without a catalogue.
static func present(keys: Variant, catalogue: MapCatalogue) -> Array[String]:
	var result: Array[String] = []
	if keys is Array:
		for key: Variant in keys:
			if key is String and (catalogue == null or catalogue.rooms.has(key)):
				result.append(key)
	return result

# --- The matcher (section 3) ----------------------------------------------------------------------------------------

## The finds under the ids `matched` (FoundMatch.match_ids()) gave them, each `parent` by its matched id and with the family its
## stored id keeps (refined by the find's words, FoundFamily.refine()): the spaces of the next found file. A find's
## `family_read` (what its words said, for the matcher) is not stored.
static func renamed(finds: Dictionary, matched: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var ids: Dictionary = matched.get("ids", {})
	var parents: Dictionary = matched.get("parents", {})
	var families: Dictionary = matched.get("families", {})
	for today: Variant in finds:
		var id: String = str(ids.get(today, today))
		var entry: Dictionary = (finds[today] as Dictionary).duplicate(true)
		if entry.has("parent") or parents.has(id):
			entry["parent"] = str(parents.get(id, entry.get("parent", "")))
		if families.has(id):
			entry["family"] = str(families[id])
		for field: String in MATCHER_ONLY:
			entry.erase(field)
		result[id] = entry
	return result

## What renames an id of a layout or of the rules' result to the one `matched` (FoundMatch.match_ids()) gave it: a Callable
## func(String) -> String. `portable` turns the id into the form `matched` was made in, and `bind` the matched id back
## (the found tool's file form and SpaceIds.bound_space_id(); none where `matched` was made on map ids already, as
## SpaceRulesLoad.adopt_found_ids() makes it). An id `matched` keeps, or does not know, comes back as it is.
static func renamer(matched: Dictionary, portable: Callable = Callable(), bind: Callable = Callable()) -> Callable:
	var ids: Dictionary = matched.get("ids", {})
	var renaming: bool = false
	for today: Variant in ids:
		if str(ids[today]) != str(today):
			renaming = true
			break
	var memo: Dictionary = {}
	return func(id: String) -> String:
		if id.is_empty() or not renaming:
			return id
		if not memo.has(id):
			var today: String = str(portable.call(id)) if portable.is_valid() else id
			var given: String = str(ids.get(today, today))
			memo[id] = id if given == today else (str(bind.call(given)) if bind.is_valid() else given)
		return memo[id]

## The rules' `entries` (SpaceRules.entries, by StringName id) under the ids `rename` (renamer()) gives them, each
## `parent_id` renamed too and the `family` `families` keeps for its new id (FoundMatch.match_ids()' "families", by the ids
## `rename` gives), in the same order, without the matcher's fields (MATCHER_ONLY); each entry a shallow copy, the given
## ones left as they were.
static func renamed_entries(entries: Dictionary, rename: Callable, families: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {}
	for id: Variant in entries:
		var entry: Dictionary = (entries[id] as Dictionary).duplicate()
		var parent: String = str(entry.get("parent_id", ""))
		if not parent.is_empty():
			entry["parent_id"] = StringName(str(rename.call(parent)))
		var given: String = str(rename.call(str(id)))
		if families.has(given):
			entry["family"] = str(families[given])
		for field: String in MATCHER_ONLY:
			entry.erase(field)
		result[StringName(given)] = entry
	return result

## `id` if nothing has taken it, else `<base>#2`, `#3` ... the first free, `base` being `id` without a `#n` it ends in.
static func fresh_id(id: String, taken: Dictionary) -> String:
	if not taken.has(id):
		return id
	var base: String = id
	var mark: int = id.rfind("#")
	if mark > 0 and id.substr(mark + 1).is_valid_int():
		base = id.left(mark)
	var suffix: int = 2
	while taken.has("%s#%d" % [base, suffix]):
		suffix += 1
	return "%s#%d" % [base, suffix]

## A space's members as a set: its `rooms`.
static func member_set(entry: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in entry.get("rooms", []):
		result[str(key)] = true
	return result

static func overlap(a: Dictionary, b: Dictionary) -> int:
	var small: Dictionary = a if a.size() <= b.size() else b
	var large: Dictionary = b if small == a else a
	var count: int = 0
	for key: Variant in small:
		if large.has(key):
			count += 1
	return count

## The share of `part`'s keys that `whole` holds too; 0 for an empty `part`.
static func inside(part: Dictionary, whole: Dictionary) -> float:
	if part.is_empty():
		return 0.0
	var shared: int = 0
	for key: Variant in part:
		if whole.has(key):
			shared += 1
	return float(shared) / part.size()

## |a ∩ b| / |a ∪ b|; 0 for two empty sets.
static func jaccard(a: Dictionary, b: Dictionary) -> float:
	var shared: int = overlap(a, b)
	var union: int = a.size() + b.size() - shared
	return float(shared) / float(union) if union > 0 else 0.0

## A space's main way, "<outside room> <direction>" (its `front`); "" for a space entered from nowhere.
static func front_way(entry: Dictionary) -> String:
	return str(entry["front"]) if entry.get("front") is String else ""

## Of `candidates` (ids of `sets`), the one sharing most members with `members`, ties to the lower id; "" for none.
static func most_shared(members: Dictionary, sets: Dictionary, candidates: Array) -> String:
	var best: String = ""
	var most: int = 0
	var sorted: Array = candidates.duplicate()
	sorted.sort()
	for id: Variant in sorted:
		var shared: int = overlap(members, sets[id])
		if shared > most:
			most = shared
			best = str(id)
	return best

# --- The diff and the review (section 4) ----------------------------------------------------------------------------

## What the answers of the placement searches were made with: every statement of the overlay's layers, the found layer
## aside, as one hash. A placement reads more of the statements than the rule's moves do (a room's ways, its props,
## what a room is called), so the stored answers are taken only where the layers say exactly what they said when the
## tool ran, and worked out otherwise (stored_placements()).
static func placement_inputs(data: Dictionary) -> String:
	return JSON.stringify(data, "", true).md5_text().left(12)

## The land the placement answers were searched on: the hash of the baked land's files (world.json's and heights.json's twins and the images it
## names), which the world bake writes from the found layer's spaces; so the answers are made after the bake, by the
## `land` verb of the found tool, and stamped in found_land.json's header (`land`). "none" where the files are not
## there. `dir` is the bake folder (BakeFolder.folder() when "").
const LAND_FILES: Array[String] = ["world.var", "height.bin", "height_fine.bin", "heights.var", "ground.bin", "classes.bin"]
static func land_stamp(dir: String = "") -> String:
	if dir.is_empty():
		dir = BakeFolder.folder()
	var sums: PackedStringArray = []
	for name: String in LAND_FILES:
		var path: String = dir.path_join(name)
		if FileAccess.file_exists(path):
			sums.append(name + ":" + FileAccess.get_md5(path))
	return "none" if sums.is_empty() else ";".join(sums).md5_text().left(12)

## The shipped answers file's name, in the bake folder (BakeFolder.folder()): found_land.json, a bake OUTPUT of the world pack.
const LAND_FILE: String = "found_land.json"
const LAND_FORMAT: int = 1

## found_land.json for `answers` (FoundMatch.placements()): the baked land it was searched on (land_stamp()),
## the statements of the layers it was made with (placement_inputs(), `placements`, read by the editor's relayout), and each
## space's answer by its file id. Land-dependent, so it is written after the bake and never lives in found.json.
static func land_file(answers: Dictionary, inputs: String, land: String) -> Dictionary:
	return {"format": LAND_FORMAT, "land": land, "placements": inputs, "spaces": answers}

## The answers file of the bake folder `dir` (BakeFolder.folder() when ""), its space ids bound to the map as found.json's are
## ({} where the file is absent, unreadable or of another format). No map hash (ADR 0255): the bake folder is its own bake's.
static func read_land(catalogue: MapCatalogue, dir: String = "") -> Dictionary:
	var path: String = (dir if not dir.is_empty() else BakeFolder.folder()).path_join(LAND_FILE)
	if catalogue == null or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Dictionary or int((parsed as Dictionary).get("format", 0)) != LAND_FORMAT:
		return {}
	return bound_land(parsed, catalogue)

## `file` (a found_land.json as parsed or as land_file() makes it) with its space ids bound to the map, as found.json's are
## (`source`: RoomKey.Source, FIX.941).
static func bound_land(file: Dictionary, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> Dictionary:
	var bound: Dictionary = {}
	for id: Variant in file.get("spaces", {}):
		bound[SpaceIds.bound_space_id(str(id), catalogue, source)] = file["spaces"][id]
	var result: Dictionary = file.duplicate()
	result["spaces"] = bound
	return result

## Writes found_land.json into `dir`.
static func write_land(dir: String, file: Dictionary) -> Error:
	return JsonFile.write(dir.path_join(LAND_FILE), file)

## The placement answers found_land.json keeps (overlay.found_land), for a load whose rule's moves are `moves` (RoomPositions.stored_moves()),
## as MapLayout.found_placed takes them: {"state", "why", "warn", "fits": {space id: placed}}, bound to map ids, the state one of
##   "stored"    the moves are stored and found.json was run with step 6: the searches are skipped where a space's `was`
##               holds (FoundMatch.placed_holds()), whatever the layers say since (TODO 2.22: found.json is frozen base data; a
##               stored answer that no longer fits fails its own space's `was` and that space is searched);
##   "live"      the moves are worked out live, or, with `live_edits` (the editor's relayout), the edited layer says
##               anything otherwise than found.json's placements were made with: the searches run, as before;
##   "computed"  found.json holds no answers (none, no step 6), the moves are not its own: the searches run.
## placement_inputs() is then read only by `found status`, and here for `live_edits`.
## Exact under those conditions: what a search reads (the map, the rooms of each frame, the footprints placed before it,
## the rooms' words, props and ways) is then what it read when the tool ran; a change to the code of the searches shows
## in tests/found_equivalence_smoke.gd, which lays the map out both ways.
static func stored_placements(overlay: MapOverlay, moves: Dictionary, live_edits: bool = false, given: Dictionary = {}) -> Dictionary:
	var state: String = str(moves.get("state", ""))
	if state != "stored":
		return {"state": "live" if state == "live" else "computed", "why": "the rule's moves are %s" % state, "warn": false}
	var land: Dictionary = given if not given.is_empty() else overlay.found_land
	var made_with: String = str(land.get("placements", ""))
	if made_with.is_empty():
		return {"state": "computed", "why": "no found_land.json for this map in the bake folder", "warn": false}
	if live_edits and placement_inputs(overlay.data) != placement_inputs(overlay.base):
		return {"state": "live", "why": "the edited layer says something: the placements are worked out", "warn": false}
	# Only the fits: a "stairwell" answer an older file still holds (a way's two spots) is not read, the way records being
	# the one place a way's spot is kept (fact way.vertical).
	var fits: Dictionary = {}
	var spaces: Dictionary = land.get("spaces", {})
	for id: Variant in spaces:
		var placed: Variant = spaces[id]
		if placed is Dictionary and str(placed.get("by", "")) == "fit":
			fits[StringName(str(id))] = placed
	return {"state": "stored", "why": "", "warn": false, "fits": fits}

