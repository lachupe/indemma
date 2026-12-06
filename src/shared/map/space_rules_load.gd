class_name SpaceRulesLoad
extends RefCounted

# How the space rules' result is had (ARCH.16): from this session's memory, the cache file an earlier run left, found.json
# (R.4), or a run of the rules (SpaceRules); and found.json's ids adopted over it. None of this decides what the rules
# find, so none of it is hashed (RulesHash.SOURCES): an edit here leaves found.json's stamp as it is.
#
# Threads: derive() and for_load() are safe on the loader thread; the session's memory is behind _lock.

## Where results are kept between runs, a file per map, overlay and rules' version (the key): up to
## CACHE_FILES for one map and CACHE_TOTAL in all, the least recently used going first. Since R.4 a load of the
## found layer takes its spaces from there (for_load()) and writes nothing here; the cache serves
## only the fallback: no found layer, a live area
## over a hand's statements (run_area()), and the tools and tests that ask derive() directly. A few results per
## map still stand side by side, for a worktree running other rules on the same map (TODO FIX.2), so that
## `main`'s next computed load does not run the rules again; landing 8 took it down from 6 and 24.
## `cache_dir` is CACHE_DIR, or a folder in it named by the code's key where run.sh gives one (tests, TODO T.15), or a
## test's own.
const CACHE_DIR: String = "user://cache/spaces"

const CACHE_FILES: int = 3

const CACHE_TOTAL: int = 8

static var cache_dir: String = default_cache_dir()

## The environment's word for the project's code, the hash run.sh makes for a test of every script and shader under
## src/ (TODO T.15). Every worktree's tests share one user:// (~/.local/share/indemma-tests), and the key above hashes
## only the rules' own scripts, not the code they call (MapPresentation, RoomSky, MapLayout, RectIndex ...): a result
## left by a worktree on another commit was read as this one's, and a checkout bisected back read its later self's.
## A folder per code keeps them apart; the shader caches beside it stay shared.
const CODE_KEY: String = "INDEMMA_CODE_KEY"

## How many code folders are kept, the most lately written; older ones go when a result is written.
const CODE_FOLDERS: int = 6

## CACHE_DIR, or its folder for the code run.sh named (CODE_KEY: twelve hexadecimal digits).
static func default_cache_dir() -> String:
	var key: String = OS.get_environment(CODE_KEY)
	if key.length() != 12 or not key.is_valid_hex_number():
		return CACHE_DIR
	return "%s/%s" % [CACHE_DIR, key]

## The results worked out this session, by key, the newest last, and a lock for the loader thread.
static var _memory: Dictionary[String, SpaceRules] = {}

static var _lock := Mutex.new()

## The rules' result for a map and an overlay: this session's where it has one for the same map
## and the same stated skies, else the file an earlier run left (CACHE_DIR), else a run of the rules
## now, which then leaves its file. With `use_cache` off the rules run whatever is kept. A map read
## from no file (a test's, built room by room) is never cached. Safe on the loader thread.
##
## With `adopt_ids` (TODO 2.22), where the overlay holds a found layer made from this map, the spaces take found.json's
## ids through the found tool's own matcher (adopt_found_ids()), after the run and after a cache hit alike: the cache
## keeps the rules' fresh names, adoption is a step after it. So a hand `frame` naming a stored id (`house:...#2`)
## resolves on this path as on found.json's. The found tool, which matches once itself, passes false.
static func derive(catalogue: MapCatalogue, overlay: MapOverlay, use_cache: bool = true, adopt_ids: bool = true) -> SpaceRules:
	var rules: SpaceRules = _derive_fresh(catalogue, overlay, use_cache)
	if not adopt_ids or catalogue == null or overlay == null:
		return rules
	var state: String = str(FoundLayer.check(overlay.found)["state"])
	if state == "missing":
		return rules
	var started: int = Time.get_ticks_usec()
	var adopted: SpaceRules = adopt_found_ids(rules, overlay.found, catalogue, overlay)
	adopted.elapsed_ms = rules.elapsed_ms + (Time.get_ticks_usec() - started) / 1000.0
	return adopted

## The rules' result under found.json's ids (TODO 2.22): FoundLayer.match_ids() over these spaces (as the found tool's
## finds: their members, front and parent) against `found`'s stored spaces (MapOverlay.found, bound to map ids), with its
## retired ids and the hand's own space ids not among these taken, then every id and `parent_id` renamed
## (FoundLayer.renamer(), renamed_entries()). An unmatched space keeps today's id where it is free, else (a found file of
## schema 4) an id minted again from its name, `-2` on, as the tool gives it. A new result: this one, which the session's
## memory may hold, is left as it was.
static func adopt_found_ids(rules: SpaceRules, found: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> SpaceRules:
	var finds: Dictionary = {}
	for id: StringName in rules.entries:
		var entry: Dictionary = rules.entries[id]
		var find: Dictionary = {"rooms": entry.get("members", []), "parent": str(entry.get("parent_id", ""))}
		for field: String in ["front", "family", "family_read"]:
			if entry.has(field):
				find[field] = entry[field]
		finds[str(id)] = find
	var retired: Array = []
	for id: Variant in found.get("retired", []):
		retired.append(SpaceIds.bound_space_id(str(id), catalogue))
	var reserved: Array = []
	var section: Dictionary = overlay.data.get("spaces", {}) if overlay != null else {}
	for id: Variant in section:
		if not finds.has(str(id)):
			reserved.append(str(id))
	# A new space's id as the found tool gives it (found_tool.gd run(), FEAT.83 step 5a): the rules' own where free, else
	# minted again from its name past the ids taken, so that a hand's line names it alike on both paths.
	var mint: Callable = Callable()
	if int(found.get("schema", 0)) == SpaceSchema.SCHEMA:
		mint = func(today: String, taken: Dictionary) -> String:
			if not taken.has(today):
				return today
			var entry: Dictionary = rules.entries.get(StringName(today), {})
			var name: String = str(entry.get("name", "")).strip_edges()
			return SpaceIds.mint(name if not name.is_empty() else SpaceIds.made_up_name(str(entry.get("family", "")), "", 1), taken)
	var matched: Dictionary = FoundLayer.match_ids(finds, {"spaces": found.get("spaces", {}), "retired": retired}, reserved, mint)
	var result := SpaceRules.new(null, null)
	result.entries.assign(FoundLayer.renamed_entries(rules.entries, FoundLayer.renamer(matched), matched.get("families", {})))
	# A stored space keeps its frame's numbers (found.json of schema 4, FEAT.83 DESIGN 2.3: seeded once), whichever path
	# finds its rooms, and the room its front leads into (SpaceSchema.reframe()).
	var stored: Dictionary = found.get("spaces", {})
	var targets: Callable = SpaceSchema.catalogue_targets(catalogue)
	var cell_of: Callable = SpaceSchema.catalogue_cells(catalogue)
	for id: StringName in result.entries:
		var kept: Variant = (stored.get(str(id), {}) as Dictionary).get("frame") if stored.get(str(id)) is Dictionary else null
		if kept is Dictionary:
			result.entries[id] = SpaceSchema.reframe(result.entries[id].duplicate(), (kept as Dictionary).duplicate(true), targets, cell_of)
	# And its stored number (FEAT.106), which settles the placing order's ties and seeds its looks on either path.
	carry_numbers(result, found)
	result.census = rules.census
	result.dropped = rules.dropped
	result.key = rules.key
	result.source = rules.source
	result.found_state = rules.found_state
	result.adopted = matched.get("how", {})
	return result

## derive() before its ids are adopted: the session's, the cache file's or a run's.
static func _derive_fresh(catalogue: MapCatalogue, overlay: MapOverlay, use_cache: bool) -> SpaceRules:
	var started: int = Time.get_ticks_usec()
	var rules := SpaceRules.new(catalogue, overlay)
	var code: String = RulesHash.cache_key(rules.settings)
	var cacheable: bool = not catalogue.source_hash.is_empty() and use_cache
	rules.key = "%s-%d-%s-%s" % [catalogue.source_hash.left(24), RulesHash.RULES_VERSION, code.left(12), fingerprint(overlay)]
	if cacheable:
		_lock.lock()
		var kept: SpaceRules = _memory.get(rules.key, null)
		_lock.unlock()
		if kept != null:
			var copy := SpaceRules.new(null, null)
			copy.entries = kept.entries
			copy.census = kept.census
			copy.dropped = kept.dropped
			copy.key = kept.key
			copy.source = "memory"
			copy.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
			return copy
		if read_cache(rules):
			rules.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
			remember(rules)
			return rules
	rules.run()
	rules.source = "run"
	if cacheable:
		write_cache(rules)
		remember(rules)
	return rules

## What the rules read of an overlay, as a short hash: every stated sky, environment and building
## flag, and which region each area and room is in, since those decide which rooms are roofed or
## under rock.
static func fingerprint(overlay: MapOverlay) -> String:
	if overlay == null:
		return "none"
	return fingerprint_of(overlay.data)

## fingerprint() of an overlay's sections as merged (`data` or `base` of a MapOverlay).
static func fingerprint_of(data: Dictionary) -> String:
	var lines: PackedStringArray = []
	for section: String in STATED_SECTIONS:
		var entries_of: Dictionary = data.get(section, {})
		for name: Variant in entries_of:
			var patch: Variant = entries_of[name]
			if not patch is Dictionary:
				continue
			for field: String in STATED_FIELDS:
				if (patch as Dictionary).has(field):
					lines.append("%s|%s|%s=%s" % [section, name, field, str(patch[field])])
	lines.sort()
	return "|".join(lines).md5_text().left(12)

## The overlay's sections and fields the rules read (fingerprint()): a stated sky, environment and building, and the
## region a room or an area is in.
const STATED_SECTIONS: Array[String] = ["terrain", "regions", "areas", "rooms"]

const STATED_FIELDS: Array[String] = ["sky", "environment", "building", "region"]

# --- The stored spaces (R.4, docs/current/map-knowledge.md, "The found layer") -------------------------------------------------------

## Past this many rooms stated otherwise than found.json was made with, the live area gives up and the rules run as
## before (section 5, "How bounded"): a terrain-wide or region-wide sky.
const LIVE_AREA_LIMIT: int = 2000

## The spaces the rules found on `catalogue` for `overlay`, from found.json (MapOverlay.found) where it holds for
## them and else as derive() works them out; `found_state` says which and why:
##   "stored"       found.json's spaces, read (from_found()), on any map their keys bind in (no map hash, ADR 0255),
##                  and the overlay states what it was made with
##   "rules changed" the same, but made by other rules than the code's: a warning (found_fresh_smoke fails such a
##                  landing, so it happens only on a branch)
##   "layers changed" the same, but a layer states a sky, environment, building or region otherwise than found.json
##                  was made with: the stored answers all the same, said aloud; `tools/found.gd run` folds the
##                  statements in (TODO 2.22: found.json is frozen base data)
##   "live area"    with `live_edits` only (the editor's relayout): the edited layer states one otherwise for at most
##                  LIVE_AREA_LIMIT rooms: the rules' answer for the spaces those reach, found.json's for the rest
##                  (run_area()); past the limit, "computed"
##   "computed"     derive(), as before found.json: no found layer
## A hand's entry asking for a rules' space found.json does not hold (unheld_entries()) is no reason to compute: its ids
## go into `why` and `unheld`. `found_state` = {"state", "why", "warn": whether a load says so}. Safe on the loader
## thread.
static func for_load(catalogue: MapCatalogue, overlay: MapOverlay, use_cache: bool = true, live_edits: bool = false) -> SpaceRules:
	var started: int = Time.get_ticks_usec()
	var found: Dictionary = overlay.found if overlay != null else {}
	var check: Dictionary = FoundLayer.check(found, RulesHash.stamp(catalogue.rule_settings))
	var state: String = str(check["state"])
	if state == "missing":
		return _computed(catalogue, overlay, use_cache, str(check["why"]), false)
	var top: Dictionary = found["found"]
	var layers: Dictionary = top.get("layers", {}) if top.get("layers") is Dictionary else {}
	var made_with: String = str(layers.get("rule_inputs", ""))
	var stored: SpaceRules = from_found(found, catalogue)
	if stored.entries.is_empty() and not (found.get("spaces", {}) as Dictionary).is_empty():
		return _computed(catalogue, overlay, use_cache, "found.json's spaces bind in no room of this map", false)
	var wanted: Array[String] = unheld_entries(overlay, stored)
	var unheld_note: String = unheld_text(wanted)
	var rules_note: String = " (%s)" % check["why"] if state == "rules changed" else ""
	stored.unheld = wanted
	if fingerprint_of(overlay.data) == made_with:
		stored.found_state = {"state": "stored" if state == "fresh" else "rules changed", "why": joined([str(check["why"]), unheld_note]),
			"warn": state != "fresh" or not wanted.is_empty()}
		stored.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
		return stored
	# Statements differ from what found.json was made with. Those of the layers under the edited one are what it
	# was made with where their hash says so; the edited layer's own are then the difference, which the editor's
	# relayout (`live_edits`) works out live. Otherwise the stored answers stand, and the load says so.
	var shipped: bool = fingerprint_of(overlay.base) != made_with
	if live_edits and not shipped:
		var seeds: Dictionary[String, bool] = stated_rooms(catalogue, overlay.base, overlay.data)
		if seeds.size() > LIVE_AREA_LIMIT:
			return _computed(catalogue, overlay, use_cache, "%d rooms stated otherwise than found.json was made with, over %d" % [seeds.size(), LIVE_AREA_LIMIT], false)
		var live: SpaceRules = run_area(catalogue, overlay, stored, seeds, use_cache)
		carry_numbers(live, found)
		live.unheld = wanted
		live.found_state["warn"] = state != "fresh" or not wanted.is_empty()
		live.found_state["why"] = joined([str(live.found_state.get("why", "")) + rules_note, unheld_note])
		live.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
		return live
	# How many rooms: the edited layer's own difference where only it differs; found.json keeps only the hash of the
	# shipped layers' statements, so their rooms cannot be counted.
	var said: String = "the shipped layers state a sky, environment, building or region otherwise than found.json was made with"
	if not shipped:
		var count: int = stated_rooms(catalogue, overlay.base, overlay.data).size()
		said = "%d room%s stated otherwise than found.json was made with" % [count, "" if count == 1 else "s"]
	stored.found_state = {"state": "layers changed", "why": joined(["%s: run tools/found.gd run%s" % [said, rules_note], unheld_note]), "warn": true}
	stored.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
	return stored

## derive(), said so in `found_state` ("computed", `why`; `warn` where a load should say it aloud).
static func _computed(catalogue: MapCatalogue, overlay: MapOverlay, use_cache: bool, why: String, warn: bool) -> SpaceRules:
	var rules: SpaceRules = derive(catalogue, overlay, use_cache)
	rules.found_state = {"state": "computed", "why": why, "warn": warn}
	return rules

## Each space the rules worked out afresh with the number found.json stores for it (FEAT.106, SpaceSchema.number_of()),
## by its id, in place: the rules do not say it, and the placing order's ties and the looks read it. A space found.json
## does not hold stays without one (its id settles them).
static func carry_numbers(rules: SpaceRules, found: Dictionary) -> void:
	var stored: Dictionary = found.get("spaces", {}) if found.get("spaces") is Dictionary else {}
	if stored.is_empty():
		return
	for id: StringName in rules.entries:
		var entry: Dictionary = rules.entries[id]
		var said: Variant = stored.get(str(id))
		if not entry.has("number") and said is Dictionary and (said as Dictionary).has("number"):
			var copy: Dictionary = entry.duplicate()
			copy["number"] = said["number"]
			rules.entries[id] = copy

## The stored spaces in the shape MapLayout.apply_spaces() reads from SpaceRules (section 5): `entries` by id, each with
## its `members` (the file's `rooms`) and `parent_id` (its `parent`), `census`, `dropped`, and `source` "found". `found`
## is a layer as a load holds it (MapOverlay.found, its keys bound to map ids); a member `catalogue` lacks is left out,
## and a space with none left goes to `dropped`.
static func as_rules(found: Dictionary, catalogue: MapCatalogue) -> SpaceRules:
	var rules := SpaceRules.new(null, null)
	rules.source = "found"
	var spaces: Dictionary = found.get("spaces", {})
	var ids: Array = spaces.keys()
	ids.sort()
	var counts: Dictionary = {}
	for id: Variant in ids:
		var stored: Dictionary = spaces[id]
		var members: Array[String] = FoundLayer.present(stored.get("rooms", []), catalogue)
		if members.is_empty():
			rules.dropped.append({"rule": str(stored.get("rule", "")), "rooms": (stored.get("rooms", []) as Array).size(),
				"name": str(stored.get("name", "")), "reason": "none of its stored rooms is in this map"})
			continue
		var entry: Dictionary = stored.duplicate(true)
		entry.erase("rooms")
		entry.erase("parent")
		entry["members"] = members
		entry["own"] = FoundLayer.present(stored.get("own", members), catalogue)
		entry["origin"] = "rule"
		entry["parent_id"] = StringName(str(stored.get("parent", "")))
		# Schema 4 as SpaceRules.emit() hands it on (`front`, `frame`, `into`; FEAT.83 step 4), as the layout reads it
		# (SpaceEntries.resolve_entry(), SpaceIds.room_inside()).
		rules.entries[StringName(str(id))] = entry
		var label: String = "%s %s" % [entry.get("rule", ""), "hidden" if str(entry.get("front", "")).is_empty() else str(entry.get("icon", ""))]
		counts[label] = int(counts.get(label, 0)) + 1
	rules.census = {"found": counts, "spaces": rules.entries.size(),
		"header": (found.get("found", {}) as Dictionary).duplicate(true)}
	return rules

## found.json's spaces (as_rules(), its keys bound to `catalogue`'s map ids) as emit() hands them on, so
## that the layout cannot tell the two apart: every space's rooms in the map's numeric order, its flags as
## {"kind", "reason"} again (the file keeps the kinds and puts each reason last among the notes, "kind: reason"),
## its counts as whole numbers, a name and an icon where the file leaves an empty one out, and the spaces in emit()'s
## order (outermost first, then by their lowest own room). The rules' `scores` are not stored, and nothing past the
## rules reads them; nor are the candidates they left out (`dropped`).
static func from_found(found: Dictionary, catalogue: MapCatalogue) -> SpaceRules:
	var started: int = Time.get_ticks_usec()
	var read: SpaceRules = as_rules(found, catalogue)
	var rules := SpaceRules.new(null, null)
	rules.source = "found"
	rules.census = read.census
	rules.dropped = read.dropped
	var by_number: Callable = func(a: String, b: String) -> bool: return int(a) < int(b)
	var order: Array[StringName] = []
	var first: Dictionary[StringName, int] = {}
	for id: StringName in read.entries:
		var entry: Dictionary = read.entries[id]
		for field: String in ["members", "own"]:
			var rooms: Array[String] = []
			rooms.assign(entry.get(field, []))
			rooms.sort_custom(by_number)
			entry[field] = rooms
		var own: Array[String] = entry["own"]
		first[id] = int(own[0]) if not own.is_empty() else -1
		entry["depth"] = int(entry.get("depth", 0))
		if entry.get("skies") is Dictionary:
			var skies: Dictionary = {}
			for sky_word: Variant in entry["skies"]:
				skies[sky_word] = int(entry["skies"][sky_word])
			entry["skies"] = skies
		var kinds: Array = entry.get("flags", [])
		var notes: Array = (entry.get("notes", []) as Array).duplicate()
		var flags: Array = []
		var reasons: Array = notes.slice(notes.size() - kinds.size()) if kinds.size() <= notes.size() else []
		for n: int in range(kinds.size()):
			var kind: String = str(kinds[n])
			var note: String = str(reasons[n]) if n < reasons.size() else ""
			flags.append({"kind": kind, "reason": note.trim_prefix(kind + ": ")})
		entry["flags"] = flags
		entry["notes"] = notes.slice(0, notes.size() - reasons.size())
		for field: String in ["name", "icon", "name_by", "kind"]:
			if not entry.has(field):
				entry[field] = ""
		entry.erase("rule_id")
		order.append(id)
	order.sort_custom(func(a: StringName, b: StringName) -> bool:
		var depth_a: int = int(read.entries[a]["depth"])
		var depth_b: int = int(read.entries[b]["depth"])
		return depth_a < depth_b or (depth_a == depth_b and (first[a] < first[b] or (first[a] == first[b] and str(a) < str(b)))))
	for id: StringName in order:
		rules.entries[id] = read.entries[id]
	rules.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
	return rules

## The ids of the overlay's entries that ask for a rules' space without saying its rooms (no `rule`, no `rooms`,
## not turned down) and that `stored` does not hold: derive() may find one -- a space the shipped layers turn down
## and found.json therefore leaves out, turned up again by a hand -- and found.json cannot say.
## What a load says of unheld_entries() `wanted`: the ids, that the layout ignores them, and the fix; "" for none.
static func unheld_text(wanted: Array[String]) -> String:
	if wanted.is_empty():
		return ""
	return "%d hand space entr%s name%s a space the rules no longer find, and %s ignored: %s; point %s at the space that holds its rooms now, or turn %s down (\"state\": \"rejected\"), in the layer that states %s" % [
		wanted.size(), "y" if wanted.size() == 1 else "ies", "s" if wanted.size() == 1 else "", "is" if wanted.size() == 1 else "are",
		", ".join(wanted), "it" if wanted.size() == 1 else "each", "it" if wanted.size() == 1 else "them", "it" if wanted.size() == 1 else "them"]

## `parts` that say something, joined by "; ": no empty field in a message.
static func joined(parts: Array[String]) -> String:
	var said: PackedStringArray = []
	for part: String in parts:
		if not part.strip_edges().is_empty():
			said.append(part)
	return "; ".join(said)

static func unheld_entries(overlay: MapOverlay, stored: SpaceRules) -> Array[String]:
	var result: Array[String] = []
	var section: Dictionary = overlay.data.get("spaces", {}) if overlay != null else {}
	for id: Variant in section:
		var entry: Variant = section[id]
		if not entry is Dictionary or stored.entries.has(StringName(str(id))):
			continue
		if SpaceIds.is_rejected(entry) or SpaceSchema.hand_picks_rooms(entry):
			continue
		result.append(str(id))
	result.sort()
	return result

## The overlay's space entries that bind no room of `catalogue` (FIX.660), each as "<id>: <why>", sorted: those asking for
## a rules' space `stored` does not hold (unheld_entries()), and those not turned down whose own `rooms` (or `add`), with no
## space `stored` holds under their id, name no room of this map. The layout ignores either ("Space ... has no rooms in this
## map", SpaceEntries), so a space a hand asked for is not drawn; tools/place_by_hand.py check fails on any
## (tools/place_by_hand_probe.gd `unbound`), and so does tests/hand_lines_fresh_smoke.gd on the real map.
static func unbound_entries(overlay: MapOverlay, stored: SpaceRules, catalogue: MapCatalogue) -> Array[String]:
	var result: Array[String] = []
	var unheld: Array[String] = unheld_entries(overlay, stored)
	for id: String in unheld:
		result.append("%s: names a space the rules no longer find (no `rooms` of its own)" % id)
	var section: Dictionary = overlay.data.get("spaces", {}) if overlay != null and catalogue != null else {}
	for id: Variant in section:
		var entry: Variant = section[id]
		if not entry is Dictionary or SpaceIds.is_rejected(entry) or stored.entries.has(StringName(str(id))) or str(id) in unheld:
			continue
		var listed: Array = []
		for field: String in ["rooms", "add"]:
			if (entry as Dictionary).get(field) is Array:
				listed.append_array(entry[field])
		if listed.is_empty():
			continue
		var bound: int = 0
		for key: Variant in listed:
			var room: String = SpaceIds.bound_key(str(key), catalogue)
			if room.begins_with(OverlayKeys.SERVER_PREFIX):	# as the layout resolves it (SpaceNesting.resolve_key())
				room = str(catalogue.server_ids.get(room.trim_prefix(OverlayKeys.SERVER_PREFIX), ""))
			if catalogue.rooms.has(room):
				bound += 1
		if bound == 0:
			result.append("%s: none of its %d rooms is in this map" % [id, listed.size()])
	result.sort()
	return result

## The rooms whose stated sky, environment, building or region (STATED_FIELDS, what fingerprint() reads) differs
## between two overlays' merged sections, `before` and `after`: a room's own statement, every room of an area, of a
## region (the rooms and areas either side puts in it) and of a terrain whose statement differs. By map id.
static func stated_rooms(catalogue: MapCatalogue, before: Dictionary, after: Dictionary) -> Dictionary[String, bool]:
	var seeds: Dictionary[String, bool] = {}
	var changed: Dictionary = {}
	for section: String in STATED_SECTIONS:
		var was: Dictionary = before.get(section, {})
		var now: Dictionary = after.get(section, {})
		var names: Dictionary = {}
		names.merge(was)
		names.merge(now)
		for name: Variant in names:
			var old_patch: Dictionary = was.get(name, {}) if was.get(name) is Dictionary else {}
			var new_patch: Dictionary = now.get(name, {}) if now.get(name) is Dictionary else {}
			for field: String in STATED_FIELDS:
				if old_patch.has(field) != new_patch.has(field) or str(old_patch.get(field, "")) != str(new_patch.get(field, "")):
					changed["%s|%s" % [section, name]] = true
					break
	if changed.is_empty():
		return seeds
	var regions_of: Callable = func(id: String, area: String) -> Array[String]:
		var found: Array[String] = []
		for data: Dictionary in [before, after]:
			var own: Variant = (data.get("rooms", {}) as Dictionary).get(id)
			var region: String = str((own as Dictionary).get("region", "")) if own is Dictionary else ""
			if region.is_empty():
				var of_area: Variant = (data.get("areas", {}) as Dictionary).get(area)
				region = str((of_area as Dictionary).get("region", "")) if of_area is Dictionary else ""
			if not region.is_empty():
				found.append(region)
		return found
	for id: String in catalogue.rooms:
		if changed.has("rooms|" + id):
			seeds[id] = true
			continue
		var fields: Dictionary = catalogue.rooms[id]["fields"]
		var area: String = str(fields["area"][0]).strip_edges() if fields.has("area") else ""
		if changed.has("areas|" + area) or changed.has("terrain|" + str(fields.get("terrain", [""])[0])):
			seeds[id] = true
			continue
		for region: String in regions_of.call(id, area):
			if changed.has("regions|" + region):
				seeds[id] = true
				break
	return seeds

## The live area (section 5, "The live-area stopgap"): the rules' answer for the spaces that the rooms `seeds` (stated
## otherwise than found.json was made with) reach, and `stored`'s, found.json's, for the rest. The rules run over the
## whole map, through derive() and its cache, since what a statement reaches is only known by running them; a space
## of found.json is kept only where the rules give it again as it is (its id, rooms, front room, parent and everything
## they said of it), so the result is the rules' own whatever the statements reach. `found_state` says how many
## spaces the area took ("live area"). Ids of the area are the rules' own, today's, which are found.json's while the
## found tool has renamed nothing.
static func run_area(catalogue: MapCatalogue, overlay: MapOverlay, stored: SpaceRules, seeds: Dictionary[String, bool], use_cache: bool = true) -> SpaceRules:
	var live: SpaceRules = derive(catalogue, overlay, use_cache)
	var result := SpaceRules.new(null, null)
	result.source = "found+" + live.source
	result.census = live.census
	result.dropped = live.dropped
	result.key = live.key
	# The spaces a layer turns down, which found.json leaves out: the rules' own, but not counted as the area's.
	var section: Dictionary = overlay.data.get("spaces", {}) if overlay != null else {}
	var taken: int = 0
	for id: StringName in live.entries:
		var now: Dictionary = live.entries[id]
		var kept: Dictionary = stored.entries.get(id, {})
		if not kept.is_empty() and not _reaches(now, seeds) and not _reaches(kept, seeds) and same_space(kept, now):
			result.entries[id] = kept
			continue
		result.entries[id] = now
		var hand: Variant = section.get(str(id))
		if not kept.is_empty() or not SpaceIds.is_rejected(hand):
			taken += 1
	result.found_state = {"state": "live area", "why": "%d room%s stated otherwise than found.json was made with; %d of %d spaces from the rules" % [
		seeds.size(), "" if seeds.size() == 1 else "s", taken, live.entries.size()], "warn": false, "rooms": seeds.size(), "spaces": taken}
	return result

## Whether a space holds, or is entered from or into, one of `rooms`.
static func _reaches(entry: Dictionary, rooms: Dictionary[String, bool]) -> bool:
	for room: Variant in entry.get("members", []):
		if rooms.has(str(room)):
			return true
	# Schema 4 (emit()): the room outside its front, and the room inside where it names one (else a member).
	if entry.get("front") is String and rooms.has(SpaceIds.way_of(str(entry["front"]))[0]):
		return true
	return rooms.has(str(entry.get("into", "")))

## Whether a stored space (from_found()) is the rules' `now` as it is: every field both hand on, `scores` aside, which
## found.json does not keep.
static func same_space(stored: Dictionary, now: Dictionary) -> bool:
	var fields: Dictionary = {}
	fields.merge(stored)
	fields.merge(now)
	for field: Variant in fields:
		# `frame`: a stored space's frame numbers (FEAT.83 step 3), and `number`, its stored number (FEAT.106), which the
		# rules do not say.
		if field == "scores" or field == "frame" or field == "number":
			continue
		if var_to_str(stored.get(field)) != var_to_str(now.get(field)):
			return false
	return true

static func cache_path(rules: SpaceRules) -> String:
	return "%s/%s.bin" % [cache_dir, rules.key]

## Takes the result from the file an earlier run left for the same key; false where there is none or
## it cannot be read. A file read is marked as used (touch()), so that it is the last to go.
static func read_cache(rules: SpaceRules) -> bool:
	if not FileAccess.file_exists(cache_path(rules)):
		return false
	var file := FileAccess.open(cache_path(rules), FileAccess.READ)
	if file == null:
		return false
	var data: Variant = file.get_var()
	file.close()
	if not data is Dictionary or int((data as Dictionary).get("version", -1)) != RulesHash.RULES_VERSION:
		return false
	rules.entries.assign(data.get("entries", {}))
	rules.census = data.get("census", {})
	rules.dropped.assign(data.get("dropped", []))
	rules.census["run_ms"] = data.get("run_ms", 0.0)
	rules.source = "cache"
	touch(cache_path(rules))
	return true

## Marks a file as just used: its first byte written again as it is, which moves its modified time on, the
## time write_cache() takes the least recently used by.
static func touch(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		return
	if file.get_length() > 0:
		var first: int = file.get_8()
		file.seek(0)
		file.store_8(first)
	file.close()

## Leaves the result in its file, then takes out the least recently used files past CACHE_FILES of this
## map (whatever rules they came from) and past CACHE_TOTAL in all.
static func write_cache(rules: SpaceRules) -> void:
	DirAccess.make_dir_recursive_absolute(cache_dir)
	var file := FileAccess.open(cache_path(rules), FileAccess.WRITE)
	if file == null:
		return
	file.store_var({"version": RulesHash.RULES_VERSION, "key": rules.key, "entries": rules.entries, "census": rules.census,
		"dropped": rules.dropped, "run_ms": rules.elapsed_ms})
	file.close()
	var dir := DirAccess.open(cache_dir)
	if dir == null:
		return
	var map_part: String = rules.key.get_slice("-", 0) + "-"
	var own: String = rules.key + ".bin"
	var files: Array[String] = []
	var used: Dictionary[String, int] = {}
	for name: String in dir.get_files():
		if name.ends_with(".bin"):
			files.append(name)
			used[name] = FileAccess.get_modified_time("%s/%s" % [cache_dir, name])
	# Oldest first; this run's own file last whatever the clock says, and ties by name so that every run
	# drops the same one.
	files.sort_custom(func(a: String, b: String) -> bool:
		if (a == own) != (b == own):
			return b == own
		return used[a] < used[b] if used[a] != used[b] else a < b)
	var of_map: Array[String] = []
	of_map.assign(files.filter(func(name: String) -> bool: return name.begins_with(map_part)))
	var gone: Array[String] = []
	gone.append_array(of_map.slice(0, maxi(0, of_map.size() - CACHE_FILES)))
	var left: Array[String] = []
	left.assign(files.filter(func(name: String) -> bool: return not gone.has(name)))
	gone.append_array(left.slice(0, maxi(0, left.size() - CACHE_TOTAL)))
	for name: String in gone:
		DirAccess.remove_absolute("%s/%s" % [cache_dir, name])
	if cache_dir.get_base_dir() == CACHE_DIR:
		prune_code_folders(cache_dir.get_file())

## Removes the code folders under CACHE_DIR past CODE_FOLDERS, the least lately written first, never `own`.
static func prune_code_folders(own: String) -> void:
	var folders: Array[String] = []
	var used: Dictionary[String, int] = {}
	for name: String in DirAccess.get_directories_at(CACHE_DIR):
		if name.length() == 12 and name.is_valid_hex_number() and name != own:
			folders.append(name)
			used[name] = FileAccess.get_modified_time("%s/%s" % [CACHE_DIR, name])
	folders.sort_custom(func(a: String, b: String) -> bool: return used[a] < used[b] if used[a] != used[b] else a < b)
	for name: String in folders.slice(0, maxi(0, folders.size() - (CODE_FOLDERS - 1))):
		var folder: String = "%s/%s" % [CACHE_DIR, name]
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute("%s/%s" % [folder, file])
		DirAccess.remove_absolute(folder)

## Keeps the result for this session, the last two only.
static func remember(rules: SpaceRules) -> void:
	_lock.lock()
	_memory[rules.key] = rules
	while _memory.size() > 2:
		_memory.erase(_memory.keys()[0])
	_lock.unlock()
