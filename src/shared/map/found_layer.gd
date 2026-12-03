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
#   found     the header: the map it was made from (file, sha256 as MapCatalogue.source_hash, rooms), the tool's
#             version, the rules' hash, the layers' hashes, the steps run, when, and a census; `format` is FORMAT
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
## A find's fields for the matcher alone (same_family()): once a space has its stored id, renamed() (the file) and
## renamed_entries() (a load's spaces, the found tool's reference) leave them out, so the stored and the computed spaces
## are equal field by field (FIX.746: the rules' `family_read` made 40 fresh spaces read as changed).
const MATCHER_ONLY: Array[String] = ["family_read"]
## The version of this format, in the header's `format`. A file of a later format is refused.
const FORMAT: int = 1
## The sections a found file may have besides `world` and `schema`.
const SECTIONS: Array[String] = ["found", "retired", "spaces", "rooms", "facts", "held", "bake"]
## The facts a found file may hold, and whether each is keyed by room (a Dictionary) or a list of rooms.
const FACTS: Dictionary = {"sky": "keyed", "ways": "keyed", "maze": "list", "aloft": "list"}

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

## The header a run writes: the map's file, hash and room count from `catalogue`, then what the caller gives (`tool`,
## `rules`, `layers`, `steps`, `census`) and when.
static func header(catalogue: MapCatalogue, given: Dictionary = {}) -> Dictionary:
	var top: Dictionary = given.duplicate(true)
	if catalogue != null:
		top["map"] = {"file": catalogue.source_path.get_file(), "sha256": catalogue.source_hash, "rooms": catalogue.rooms.size()}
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

## How a found layer stands against the map loaded (section 5): {"state", "why"}, the state one of
##   "missing"        no found layer: the load computes as today
##   "other map"      made from another export of the map (its sha256 differs): the load computes, and says so
##   "rules changed"  made by other rules than `rules_hash` (when given): the stored answers are used, with a warning
##   "fresh"          made from this map (and these rules)
static func check(found: Dictionary, catalogue: MapCatalogue, rules_hash: String = "") -> Dictionary:
	if not is_found(found):
		return {"state": "missing", "why": "no found layer"}
	var top: Dictionary = found["found"]
	var map: Dictionary = top.get("map", {}) if top.get("map") is Dictionary else {}
	var made_from: String = str(map.get("sha256", ""))
	if catalogue == null or made_from.is_empty() or made_from != catalogue.source_hash:
		return {"state": "other map", "why": "made from %s (%s), the map loaded is %s" % [str(map.get("file", "?")),
			made_from.left(12), (catalogue.source_hash if catalogue != null else "").left(12)]}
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

## Gives each of a run's finds its stored id, by their members (FEAT.83 step 4: an id holds no room, DESIGN 2.4). `finds`
## are by today's id (as SpaceRules names them: minted from the name), each with its `rooms` (keys), its `front` (the main
## way, "<outside room> <direction>"), its `family` and its `parent` by today's id; `stored` is the found file.
## `reserved` are ids used elsewhere that a new find must not take (a hand layer's own ids). Only stored spaces of
## `origin: "rule"` (or none said) take part. In order:
##   1. exact: a find and a stored space of the same front way and family (what the rules' id said before step 4), with
##      Jaccard(members) >= SpaceIds.KEEP_SHARE or the find holding PART_SHARE of the stored space's rooms (a space grown round
##      its old rooms, as S-18's places are), the highest Jaccard first;
##   2. overlap: every other pair sharing a member is scored J (+FRONT_BONUS for the same front way) and taken greedily,
##      highest first, ties to the lower stored id and then the lower find id; a pair matches when J >= SpaceIds.KEEP_SHARE, or
##      J >= FRONT_SHARE with the same front way. Each find and each stored space once, so of a split the larger part
##      keeps the id and of a merge the larger part gives it;
##   3. split and merge below SpaceIds.KEEP_SHARE: of the pairs left, by overlap, largest first, one whose smaller side lies
##      PART_SHARE inside the larger and covers PART_LEAST of it matches ("split" where the find is the smaller,
##      "merge" where it is the larger);
##   4. new: today's id, unless it is stored, retired, reserved or given already this run: then `#2`, `#3` ... on its
##      base (a `#n` it carries replaced), the first free. Ids are never reused. With `mint` (a found file of schema 4),
##      mint.call(today's id, the ids taken) gives it instead;
##   5. gone: a stored space no find matched.
## Returns {"ids": {today: id}, "how": {today: exact|overlap|split|merge|new}, "gone": [stored ids], "into": {gone id:
## the id now holding most of its rooms}, "from": {new id: the stored id it split from}, "parents": {id: parent id},
## "families": {id: family} for every stored id kept (stored_family()): a space keeps its family with its id}.
static func match_ids(finds: Dictionary, stored: Dictionary, reserved: Array = [], mint: Callable = Callable()) -> Dictionary:
	var spaces: Dictionary = stored.get("spaces", {})
	var olds: Array[String] = []
	for id: Variant in spaces:
		if str((spaces[id] as Dictionary).get("origin", "rule")) == "rule":
			olds.append(str(id))
	olds.sort()
	var news: Array[String] = []
	for id: Variant in finds:
		news.append(str(id))
	news.sort()
	var old_sets: Dictionary[String, Dictionary] = {}
	for id: String in olds:
		old_sets[id] = member_set(spaces[id])
	var new_sets: Dictionary[String, Dictionary] = {}
	for id: String in news:
		new_sets[id] = member_set(finds[id])
	var ids: Dictionary = {}
	var how: Dictionary = {}
	var used: Dictionary[String, String] = {}
	# 1. Exact: the same front way and family, through the stored spaces by their front ways.
	var by_front: Dictionary[String, Array] = {}
	for s: String in olds:
		var way: String = front_way(spaces[s])
		if not way.is_empty():
			if not by_front.has(way):
				by_front[way] = []
			by_front[way].append(s)
	for n: String in news:
		var best: String = ""
		var best_share: float = -1.0
		for s: Variant in by_front.get(front_way(finds[n]), []):
			if used.has(str(s)) or not same_family(finds[n], str(s), spaces[s]):
				continue
			var share: float = jaccard(new_sets[n], old_sets[str(s)])
			if (share >= SpaceIds.KEEP_SHARE or inside(old_sets[str(s)], new_sets[n]) >= PART_SHARE) and share > best_share:
				best = str(s)
				best_share = share
		if not best.is_empty():
			ids[n] = best
			how[n] = "exact"
			used[best] = n
	# 2. Overlap: the pairs that share a member, through an index of the stored spaces by room.
	var holders: Dictionary[String, Array] = {}
	for s: String in olds:
		if used.has(s):
			continue
		for room: String in old_sets[s]:
			if not holders.has(room):
				holders[room] = []
			holders[room].append(s)
	var pairs: Array[Dictionary] = []
	for n: String in news:
		if ids.has(n):
			continue
		var met: Dictionary[String, bool] = {}
		for room: String in new_sets[n]:
			for s: Variant in holders.get(room, []):
				met[str(s)] = true
		for s: String in met:
			var shared: int = overlap(new_sets[n], old_sets[s])
			var union: int = new_sets[n].size() + old_sets[s].size() - shared
			var share: float = float(shared) / float(maxi(union, 1))
			var same_front: bool = front_way(finds[n]) != "" and front_way(finds[n]) == front_way(spaces[s])
			pairs.append({"n": n, "s": s, "shared": shared, "share": share, "front": same_front,
				"score": share + (FRONT_BONUS if same_front else 0.0)})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["score"]), float(b["score"])):
			return float(a["score"]) > float(b["score"])
		if a["s"] != b["s"]:
			return str(a["s"]) < str(b["s"])
		return str(a["n"]) < str(b["n"]))
	for pair: Dictionary in pairs:
		var n: String = pair["n"]
		var s: String = pair["s"]
		if ids.has(n) or used.has(s):
			continue
		if float(pair["share"]) >= SpaceIds.KEEP_SHARE or (float(pair["share"]) >= FRONT_SHARE and bool(pair["front"])):
			ids[n] = s
			how[n] = "overlap"
			used[s] = n
	# 3. Split and merge below SpaceIds.KEEP_SHARE, the largest overlap first.
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["shared"]) != int(b["shared"]):
			return int(a["shared"]) > int(b["shared"])
		if bool(a["front"]) != bool(b["front"]):
			return bool(a["front"])
		if a["s"] != b["s"]:
			return str(a["s"]) < str(b["s"])
		return str(a["n"]) < str(b["n"]))
	for pair: Dictionary in pairs:
		var n: String = pair["n"]
		var s: String = pair["s"]
		if ids.has(n) or used.has(s):
			continue
		var shared: float = float(pair["shared"])
		var in_old: float = shared / float(maxi(new_sets[n].size(), 1))
		var in_new: float = shared / float(maxi(old_sets[s].size(), 1))
		if (in_old >= PART_SHARE and in_new >= PART_LEAST) or (in_new >= PART_SHARE and in_old >= PART_LEAST):
			ids[n] = s
			how[n] = "split" if new_sets[n].size() < old_sets[s].size() else "merge"
			used[s] = n
	# 4. New, on ids nothing has used.
	var taken: Dictionary[String, bool] = {}
	for id: Variant in spaces:
		taken[str(id)] = true
	for id: Variant in stored.get("retired", []):
		taken[str(id)] = true
	for id: Variant in reserved:
		taken[str(id)] = true
	var from: Dictionary = {}
	for n: String in news:
		if ids.has(n):
			continue
		# A found file of schema 4 (FEAT.83) mints a new space's id from its name (SpaceIds.mint(), the caller's `mint`).
		var id: String = str(mint.call(n, taken)) if mint.is_valid() else fresh_id(n, taken)
		taken[id] = true
		ids[n] = id
		how[n] = "new"
		# A part of a stored space that kept its id elsewhere: where it came from, for the review.
		var best: String = most_shared(new_sets[n], old_sets, used.keys())
		if not best.is_empty():
			from[id] = best
	# 5. Gone, and where most of each one's rooms went.
	var gone: Array = []
	var into: Dictionary = {}
	var final_sets: Dictionary[String, Dictionary] = {}
	for n: String in news:
		final_sets[str(ids[n])] = new_sets[n]
	for s: String in olds:
		if used.has(s):
			continue
		gone.append(s)
		var best: String = most_shared(old_sets[s], final_sets, final_sets.keys())
		if not best.is_empty():
			into[s] = best
	var parents: Dictionary = {}
	var families: Dictionary = {}
	for n: String in news:
		var parent: String = str((finds[n] as Dictionary).get("parent", ""))
		parents[ids[n]] = str(ids.get(parent, parent)) if not parent.is_empty() else ""
		if how[n] != "new":
			families[ids[n]] = FoundFamily.refine(stored_family(spaces[ids[n]]), str((finds[n] as Dictionary).get("family_read", "")))
	return {"ids": ids, "how": how, "gone": gone, "into": into, "from": from, "parents": parents, "families": families}

## The `family` a stored space keeps (FEAT.83): its own, which every stored space says since the rekey; "" for none.
static func stored_family(stored: Dictionary) -> String:
	return str(stored.get("family", ""))

## The finds under the ids `matched` (match_ids()) gave them, each `parent` by its matched id and with the family its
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

## What renames an id of a layout or of the rules' result to the one `matched` (match_ids()) gave it: a Callable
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
## `parent_id` renamed too and the `family` `families` keeps for its new id (match_ids()' "families", by the ids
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

## Whether a find and the stored space `id` are of one family (stored_family()); a find that says none is of any. Both are
## compared as the find's words refine them (its `family_read`, FoundFamily.refine()): a stored house the words now call a den
## is the den's, and keeps its id (FIX.664).
static func same_family(find: Dictionary, id: String, space: Dictionary) -> bool:
	if not find.has("family"):
		return true
	var said: String = str(find.get("family_read", ""))
	return FoundFamily.refine(str(find["family"]), said) == FoundFamily.refine(stored_family(space), said)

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

## The land the placement answers were searched on: the hash of the baked land's files (world.json and the images it
## names), which the world bake writes from the found layer's spaces; so the answers are made after the bake, by the
## `land` verb of the found tool, and stamped in found_land.json's header (`land`). "none" where the files are not
## there. `dir` is the bake folder (BakeFolder.folder() when "").
const LAND_FILES: Array[String] = ["world.json", "height.bin", "height_fine.bin", "heights.json", "ground.bin", "classes.bin"]
static func land_stamp(dir: String = "") -> String:
	if dir.is_empty():
		dir = BakeFolder.folder()
	var sums: PackedStringArray = []
	for name: String in LAND_FILES:
		var path: String = dir.path_join(name)
		if FileAccess.file_exists(path):
			sums.append(name + ":" + FileAccess.get_md5(path))
	return "none" if sums.is_empty() else ";".join(sums).md5_text().left(12)

## The answers of `layout`'s placement searches, by space id as `portable` turns a layout's id into a file's, as
## found_land.json's `spaces` keep them: for a space entered across a side, the fit search's rectangle
## (LayoutPlacement.place(): [left, right, deep, free], or [] where no column beside the front room was free) with its
## scale for the reader; for a space entered up or down, the two way spots seat_vertical() stands it by, from
## `vertical` (Storeys.prepare_vertical() at the end of the load or relayout that laid `layout` out:
## Options.prepare_vertical), each `at` as RoomLayout gives it, written for the reader to a thousandth and exactly in
## `exact` (the doubles' bytes, little-endian: JSON does not carry every double through Godot's writer and reader
## unchanged, 25,478 of 200,000 in a probe at full precision). Each with its `was`, what the load checks the answer still
## applies to (placed_holds()).
static func placements(layout: MapLayout, vertical: Dictionary, portable: Callable) -> Dictionary:
	var answers: Dictionary = {}
	for id: StringName in layout.fit_answers:
		var fit: Array = layout.fit_answers[id]["fit"]
		var placed: Dictionary = {"by": "fit", "fit": fit.duplicate(), "was": placed_was(layout, layout.space(id))}
		if fit.size() == 4:
			placed["scale"] = snappedf(float(layout.fit_answers[id]["scale"]), 0.001)
		answers[str(portable.call(str(id)))] = placed
	var ways: Dictionary = vertical.get("ways", {})
	for id: Variant in ways:
		var seat: Dictionary = {}
		var exact := PackedFloat64Array()
		for end: String in ["outside", "inside"]:
			var place: Dictionary = (ways[id] as Dictionary).get(end, {})
			if place.is_empty():
				continue
			var at: Array = place.get("at", [0.0, 0.0])
			seat[end + "_at"] = [snappedf(float(at[0]), 0.001), snappedf(float(at[1]), 0.001)]
			exact.append(float(at[0]))
			exact.append(float(at[1]))
		seat["exact"] = exact.to_byte_array().hex_encode()
		answers[str(portable.call(str(id)))] = {"by": "stairwell", "seat": seat, "was": placed_was(layout, layout.space(id))}
	return answers

## What a stored placement answer applies to (placements(), placed_holds()): the cell of the room its main way is taken
## from (`front`), in its frame, the side or the way it is entered by, how many rooms the space has, and its box.
static func placed_was(layout: MapLayout, record: Dictionary) -> Dictionary:
	var front_room: String = SpaceEntries.front_room(record)
	var cell: Vector3i = layout.cell_of(front_room)
	var low: Vector3i = (record.get("box", {}) as Dictionary).get("low", Vector3i.ZERO)
	var high: Vector3i = (record.get("box", {}) as Dictionary).get("high", Vector3i.ZERO)
	var was: Dictionary = {"front": [cell.x, cell.y, cell.z], "rooms": (record.get("members", []) as Array).size(),
		"box": [[low.x, low.y, low.z], [high.x, high.y, high.z]]}
	if SpaceEntries.front_stair(record).is_empty():
		was["side"] = SpaceEntries.front_side(record)
	else:
		was["way"] = SpaceEntries.front_stair(record)
	return was

## Whether a stored answer's `was` holds for the space as the layout has it now (placed_was()).
static func placed_holds(layout: MapLayout, record: Dictionary, placed: Dictionary) -> bool:
	return OverlayIO.same(placed.get("was"), placed_was(layout, record))

## The shipped answers file's name, in the bake folder (BakeFolder.folder()): found_land.json, a bake OUTPUT of the world pack.
const LAND_FILE: String = "found_land.json"
const LAND_FORMAT: int = 1

## found_land.json for `answers` (placements()): the map it was made from, the baked land it was searched on (land_stamp()),
## the statements of the layers it was made with (placement_inputs(), `placements`, read by the editor's relayout), and each
## space's answer by its file id. Land-dependent, so it is written after the bake and never lives in found.json.
static func land_file(answers: Dictionary, inputs: String, land: String, map_sha: String) -> Dictionary:
	return {"format": LAND_FORMAT, "map": map_sha, "land": land, "placements": inputs, "spaces": answers}

## The answers file of the bake folder `dir` (BakeFolder.folder() when ""), its space ids bound to the map as found.json's are
## ({} where the file is absent, unreadable, of another format or made from another map than `catalogue`'s).
static func read_land(catalogue: MapCatalogue, dir: String = "") -> Dictionary:
	var path: String = (dir if not dir.is_empty() else BakeFolder.folder()).path_join(LAND_FILE)
	if catalogue == null or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Dictionary or int((parsed as Dictionary).get("format", 0)) != LAND_FORMAT:
		return {}
	var file: Dictionary = parsed
	if str(file.get("map", "")) != str(catalogue.source_hash):
		return {}
	return bound_land(file, catalogue)

## `file` (a found_land.json as parsed or as land_file() makes it) with its space ids bound to the map, as found.json's are.
static func bound_land(file: Dictionary, catalogue: MapCatalogue) -> Dictionary:
	var bound: Dictionary = {}
	for id: Variant in file.get("spaces", {}):
		bound[SpaceIds.bound_space_id(str(id), catalogue)] = file["spaces"][id]
	var result: Dictionary = file.duplicate()
	result["spaces"] = bound
	return result

## Writes found_land.json into `dir`.
static func write_land(dir: String, file: Dictionary) -> Error:
	return JsonFile.write(dir.path_join(LAND_FILE), file)

## The placement answers found_land.json keeps (overlay.found_land), for a load whose rule's moves are `moves` (RoomPositions.stored_moves()),
## as MapLayout.found_placed takes them: {"state", "why", "warn", "fits": {space id: placed}, "seats": {space id:
## placed}}, bound to map ids, the state one of
##   "stored"    the moves are stored and found.json was run with step 6: the searches are skipped where a space's `was`
##               holds (placed_holds()), whatever the layers say since (TODO 2.22: found.json is frozen base data; a
##               stored answer that no longer fits fails its own space's `was` and that space is searched);
##   "live"      the moves are worked out live, or, with `live_edits` (the editor's relayout), the edited layer says
##               anything otherwise than found.json's placements were made with: the searches run, as before;
##   "computed"  found.json holds no answers (none, another map, no step 6), the moves are not its own: the searches run.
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
	var fits: Dictionary = {}
	var seats: Dictionary = {}
	var spaces: Dictionary = land.get("spaces", {})
	for id: Variant in spaces:
		var placed: Variant = spaces[id]
		if not placed is Dictionary:
			continue
		match str(placed.get("by", "")):
			"fit":
				fits[StringName(str(id))] = placed
			"stairwell":
				seats[StringName(str(id))] = placed
	return {"state": "stored", "why": "", "warn": false, "fits": fits, "seats": seats}

## The way spots of Storeys.prepare_vertical()'s `vertical` as one text, each space's ends to the bit, in id order: two
## such texts are equal where the spots are (the tool's step-6 check).
static func seats_text(vertical: Dictionary) -> String:
	var ways: Dictionary = vertical.get("ways", {})
	var ids: Array = ways.keys()
	ids.sort()
	var lines: PackedStringArray = []
	for id: Variant in ids:
		var exact := PackedFloat64Array()
		var ends: PackedStringArray = []
		for end: String in ["outside", "inside"]:
			var at: Array = ((ways[id] as Dictionary).get(end, {}) as Dictionary).get("at", [])
			if not at.is_empty():
				ends.append(end)
				exact.append(float(at[0]))
				exact.append(float(at[1]))
		lines.append("%s|%s|%s" % [id, ",".join(ends), exact.to_byte_array().hex_encode()])
	return "\n".join(lines)

## A stored seat (placements()) as Storeys.vertical_ways() gives it: {"outside": {"at": [x, y]}, "inside": ...}, an end
## with no spot left out, which Storeys.place_vertical() reads as one with an empty place; null where `exact` does not
## carry the spots the seat names.
static func seat_ways(placed: Dictionary) -> Variant:
	var seat: Dictionary = placed.get("seat", {}) if placed.get("seat") is Dictionary else {}
	var exact: PackedFloat64Array = str(seat.get("exact", "")).hex_decode().to_float64_array()
	var ways: Dictionary = {}
	var next: int = 0
	for end: String in ["outside", "inside"]:
		if not seat.has(end + "_at"):
			continue
		if exact.size() < next + 2:
			return null
		ways[end] = {"at": [exact[next], exact[next + 1]]}
		next += 2
	return ways if exact.size() == next else null
