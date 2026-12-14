class_name FoundReview
extends RefCounted

# The found tool's review of a run (section 4 of docs/current/map-knowledge.md, "The found layer"): the diff from the stored
# file to a run's answers, the numbered lines a person reads, and accepting or turning down entries into found.json. Only
# tools/found_gd/steps/found_tool.gd and the found tests call it, so it is not in the game's code (ARCH.16: it was FoundLayer's, which the
# game loads, and which named SpaceRules to hand the stored spaces on; the game and the review no longer share a file).
#
# Threads: nothing here keeps state.

## The diff types about a space's field, and the field each changes.
const SPACE_TYPES: Dictionary = {"rooms": "rooms", "front": "front", "name": "name", "kind": "kind", "parent": "parent"}

## The "said" entry: what the rules say of a kept space beside the fields above (its evidence, notes, rules, skies, icon,
## flags ...), as one value, so that an accept never leaves a space's rooms the rules' new ones and its words their old.
const SAID: String = "said"

## The fields of a stored space a "said" entry carries: every one but those SPACE_TYPES names.
static func said_of(space: Dictionary) -> Dictionary:
	var said: Dictionary = {}
	for field: Variant in space:
		if not str(field) in SPACE_TYPES.values():
			said[field] = space[field]
	return said

## S-16's flags, which a review lists first.
const FLAGS: Array[String] = ["split place", "single room", "small patch", "opens into a building", "storeys disagree", "maze"]

# --- The file -------------------------------------------------------------------------------------------------------

## What a run proposes: a list of entries, one per change from the stored file `stored` to the run's `next` (its
## spaces by their matched ids, FoundLayer.renamed()), numbered from 1, in FoundLayer.TYPES order with the flagged first in each type. Each
## entry has `n`, `id`, `type`, `before`, `after` (for `rooms` the member counts and the keys `added` and `removed`),
## `value` (what accepting writes), `rule_id`, `flags`, `evidence`, `hand` (what the shipped `layers` say of it, by
## layer name) and `hash` (of `value`). Left out: a proposal whose hash `held` has for that id and type (a reviewed
## rejection), and an added space a layer has rejected (`state: "rejected"`). `matched` (FoundMatch.match_ids()) adds where a
## gone space's rooms went and where a new one split from.
static func diff(stored: Dictionary, next: Dictionary, matched: Dictionary = {}, layers: Dictionary = {}) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var before: Dictionary = stored.get("spaces", {})
	var after: Dictionary = next.get("spaces", {})
	var into: Dictionary = matched.get("into", {})
	var from: Dictionary = matched.get("from", {})
	for id: Variant in after:
		var now: Dictionary = after[id]
		if not before.has(id):
			var said: String = str(now.get("evidence", ""))
			if from.has(id):
				said = "split from %s; %s" % [from[id], said]
			entries.append(proposal(str(id), "added", null, (now.get("rooms", []) as Array).size(), sorted_value(now), now, said))
			continue
		var was: Dictionary = before[id]
		for type: String in SPACE_TYPES:
			var field: String = SPACE_TYPES[type]
			var old_value: Variant = sorted_value(was.get(field))
			var new_value: Variant = sorted_value(now.get(field))
			if OverlayIO.same(old_value, new_value):
				continue
			var change: Dictionary = proposal(str(id), type, old_value, new_value, new_value, now, str(now.get("evidence", "")))
			if type == "rooms":
				var old_set: Dictionary = FoundLayer.member_set(was)
				var new_set: Dictionary = FoundLayer.member_set(now)
				change["before"] = old_set.size()
				change["after"] = new_set.size()
				change["added"] = sorted_value(new_set.keys().filter(func(key: Variant) -> bool: return not old_set.has(key)))
				change["removed"] = sorted_value(old_set.keys().filter(func(key: Variant) -> bool: return not new_set.has(key)))
			entries.append(change)
		var said_was: Variant = sorted_value(said_of(was))
		var said_now: Variant = sorted_value(said_of(now))
		if not OverlayIO.same(said_was, said_now):
			entries.append(proposal(str(id), SAID, said_was, said_now, said_now, now, str(now.get("evidence", ""))))
	for id: Variant in before:
		if after.has(id) or str((before[id] as Dictionary).get("origin", "rule")) != "rule":
			continue
		var said: String = "its rooms are now mostly in %s" % into[id] if into.has(id) else "no find holds its rooms"
		entries.append(proposal(str(id), "gone", (before[id].get("rooms", []) as Array).size(), null, null, before[id], said))
	var rooms_before: Dictionary = stored.get("rooms", {})
	var rooms_after: Dictionary = next.get("rooms", {})
	var keys: Dictionary = {}
	keys.merge(rooms_before)
	keys.merge(rooms_after)
	for key: Variant in keys:
		var old_position: Variant = (rooms_before.get(key, {}) as Dictionary).get("position")
		var new_position: Variant = (rooms_after.get(key, {}) as Dictionary).get("position")
		if OverlayIO.same(old_position, new_position):
			continue
		var position: Dictionary = (new_position if new_position != null else old_position) as Dictionary
		entries.append(proposal(str(key), "moved" if new_position != null else "unmoved", old_position, new_position,
			new_position, {"rule_id": position.get("rule", "")}, str(position.get("evidence", ""))))
	# A room's facts the layout reads beside a rule's move (R.4 landing 5): the move's front room and order (`move`), the
	# bridge a river runs under (`under`), the banks of a room a deck may stand in (`banks`). One entry for the lot.
	for key: Variant in keys:
		var old_facts: Variant = (rooms_before.get(key, {}) as Dictionary).get("found")
		var new_facts: Variant = (rooms_after.get(key, {}) as Dictionary).get("found")
		if OverlayIO.same(old_facts, new_facts):
			continue
		var room_now: Dictionary = rooms_after.get(key, {}) if new_facts != null else rooms_before.get(key, {})
		var moved_by: Variant = room_now.get("position")
		var rule_id: String = str((moved_by as Dictionary).get("rule", "")) if moved_by is Dictionary else "L-2a"
		var said: String = str((moved_by as Dictionary).get("evidence", "")) if moved_by is Dictionary \
			else "water with land across two sides: a bridge drawn here stands at its banks"
		entries.append(proposal(str(key), "found", old_facts, new_facts, new_facts, {"rule_id": rule_id}, said))
	var facts_before: Dictionary = stored.get("facts", {})
	var facts_after: Dictionary = next.get("facts", {})
	for fact: String in FoundLayer.FACTS:
		if FoundLayer.FACTS[fact] == "keyed":
			var fact_before: Dictionary = facts_before.get(fact, {})
			var fact_after: Dictionary = facts_after.get(fact, {})
			var rooms: Dictionary = {}
			rooms.merge(fact_before)
			rooms.merge(fact_after)
			for key: Variant in rooms:
				var old_val: Variant = sorted_value(fact_before.get(key))
				var new_val: Variant = sorted_value(fact_after.get(key))
				if not OverlayIO.same(old_val, new_val):
					entries.append(proposal(str(key), fact, old_val, new_val, new_val, {}, ""))
		else:
			var list_before: Dictionary = {}
			for key: Variant in (facts_before.get(fact, []) as Array):
				list_before[str(key)] = true
			var list_after: Dictionary = {}
			for key: Variant in (facts_after.get(fact, []) as Array):
				list_after[str(key)] = true
			var rooms: Dictionary = {}
			rooms.merge(list_before)
			rooms.merge(list_after)
			for key: Variant in rooms:
				var had: bool = list_before.has(key)
				var has_now: bool = list_after.has(key)
				if had != has_now:
					var before_val: Variant = true if had else null
					var after_val: Variant = true if has_now else null
					entries.append(proposal(str(key), fact, before_val, after_val, after_val, {}, ""))
	var held: Dictionary = stored.get("held", {})
	var rejected: Dictionary = rejected_ids(layers)
	var kept: Array[Dictionary] = []
	for change: Dictionary in entries:
		var record: Variant = (held.get(change["id"], {}) as Dictionary).get(change["type"])
		if record is Dictionary and str((record as Dictionary).get("proposed", "")) == str(change["hash"]):
			continue
		if change["type"] == "added" and rejected.has(change["id"]):
			continue
		change["hand"] = hand_notes(str(change["id"]), layers)
		kept.append(change)
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: int = FoundLayer.TYPES.find(a["type"])
		var tb: int = FoundLayer.TYPES.find(b["type"])
		if ta != tb:
			return ta < tb
		var fa: bool = not (a["flags"] as Array).is_empty()
		var fb: bool = not (b["flags"] as Array).is_empty()
		if fa != fb:
			return fa
		return str(a["id"]) < str(b["id"]))
	for index: int in range(kept.size()):
		kept[index]["n"] = index + 1
	return kept

## One diff entry; `about` is the space (or the room's record) it reads its rule id and flags from.
static func proposal(id: String, type: String, before: Variant, after: Variant, value: Variant, about: Dictionary, evidence: String) -> Dictionary:
	var flags: Array = []
	for flag: Variant in about.get("flags", []):
		if str(flag) in FLAGS:
			flags.append(str(flag))
	return {"n": 0, "id": id, "type": type, "before": before, "after": after, "value": value,
		"rule_id": str(about.get("rule_id", "")), "flags": flags, "evidence": evidence, "hand": [], "hash": value_hash(value)}

## A value with its lists of keys sorted, so that the same members in another order are the same proposal; a space's
## entry has its `rooms` and `own` sorted.
static func sorted_value(value: Variant) -> Variant:
	if value is Array:
		var copy: Array = (value as Array).duplicate(true)
		if copy.all(func(item: Variant) -> bool: return item is String):
			copy.sort()
		return copy
	if value is Dictionary:
		var copy: Dictionary = (value as Dictionary).duplicate(true)
		for field: String in ["rooms", "own"]:
			if copy.get(field) is Array:
				copy[field] = sorted_value(copy[field])
		return copy
	return value

## The hash a held rejection is recorded by: of the value written on one line, keys sorted.
static func value_hash(value: Variant) -> String:
	return OverlayIO.inline(value).md5_text().left(16)

## The ids a layer has turned down (`state: "rejected"`), over `layers` ({name: file as written}).
static func rejected_ids(layers: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for name: Variant in layers:
		var spaces: Dictionary = (layers[name] as Dictionary).get("spaces", {})
		for id: Variant in spaces:
			if SpaceIds.is_rejected(spaces[id]):
				result[str(id)] = true
	return result

## What each shipped layer says of a space or a room `id`: the fields of its entry, and the rooms placed in its frame.
static func hand_notes(id: String, layers: Dictionary) -> Array:
	var notes: Array = []
	var names: Array = layers.keys()
	names.sort()
	for name: Variant in names:
		var layer: Dictionary = layers[name]
		for section: String in ["spaces", "rooms"]:
			var said: Variant = (layer.get(section, {}) as Dictionary).get(id)
			if said is Dictionary:
				var fields: Array = (said as Dictionary).keys()
				fields.sort()
				notes.append("%s: says %s" % [name, ", ".join(PackedStringArray(fields))])
		var framed: int = 0
		var rooms: Dictionary = layer.get("rooms", {})
		for key: Variant in rooms:
			# As written: a `local` of the space (schema 4), or a position or size framed by it (a layer of schema 3).
			for pair: Array in [["local", "space"], ["position", "frame"], ["size", "frame"]]:
				var line: Variant = (rooms[key] as Dictionary).get(pair[0]) if rooms[key] is Dictionary else null
				if line is Dictionary and str((line as Dictionary).get(pair[1], "")) == id:
					framed += 1
					break
		if framed > 0:
			notes.append("%s: places %d room%s in its frame" % [name, framed, "" if framed == 1 else "s"])
	return notes

## The review's lines (`found review`): one per entry, flagged first within each type as diff() orders them.
static func review_lines(entries: Array[Dictionary]) -> PackedStringArray:
	var lines: PackedStringArray = []
	var type: String = ""
	for change: Dictionary in entries:
		if change["type"] != type:
			type = change["type"]
			lines.append("%s:" % type)
		var what: String = ""
		match str(change["type"]):
			"rooms":
				what = "%s -> %s rooms (+%d -%d)" % [change["before"], change["after"], (change["added"] as Array).size(), (change["removed"] as Array).size()]
			"added":
				what = "%s rooms" % change["after"]
			"gone":
				what = "%s rooms" % change["before"]
			_:
				what = "%s -> %s" % [OverlayIO.inline(change["before"]), OverlayIO.inline(change["after"])]
		var flags: String = " [%s]" % ", ".join(PackedStringArray(change["flags"])) if not (change["flags"] as Array).is_empty() else ""
		var hand: String = "; hand: %s" % "; ".join(PackedStringArray(change["hand"])) if not (change["hand"] as Array).is_empty() else ""
		lines.append("%4d  %s %s%s  %s%s" % [change["n"], change["id"], what, flags, change["evidence"], hand])
	return lines

## The entries numbered `numbers`, and with `unflagged` every entry without a flag besides.
static func pick(entries: Array[Dictionary], numbers: Array[int], unflagged: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for change: Dictionary in entries:
		if int(change["n"]) in numbers or (unflagged and (change["flags"] as Array).is_empty()):
			result.append(change)
	return result

## Accepting entries writes their `value` into the found file `found`: an added space is stored, a gone one leaves
## `spaces` and its id goes to `retired` for good, a changed field takes the value (or goes, for none), a moved room
## takes the position, an unmoved one loses it, a room's `found` facts are set or cleared, a sky is set or cleared. A
## rejection held for that id and type is dropped, since the stored value is now the proposal.
static func accept(found: Dictionary, entries: Array[Dictionary]) -> void:
	var spaces: Dictionary = found.get_or_add("spaces", {})
	var rooms: Dictionary = found.get_or_add("rooms", {})
	for change: Dictionary in entries:
		var id: String = change["id"]
		var value: Variant = change["value"]
		match str(change["type"]):
			"added":
				spaces[id] = (value as Dictionary).duplicate(true)
			"gone":
				spaces.erase(id)
				var retired: Array = found.get_or_add("retired", [])
				if not id in retired:
					retired.append(id)
					retired.sort()
			"moved":
				var room: Dictionary = rooms.get_or_add(id, {})
				room["position"] = (value as Dictionary).duplicate(true)
			"unmoved":
				if rooms.get(id) is Dictionary:
					(rooms[id] as Dictionary).erase("position")
					if (rooms[id] as Dictionary).is_empty():
						rooms.erase(id)
			"found":
				if value != null:
					var facts_of: Dictionary = rooms.get_or_add(id, {})
					facts_of["found"] = (value as Dictionary).duplicate(true)
				elif rooms.get(id) is Dictionary:
					(rooms[id] as Dictionary).erase("found")
					if (rooms[id] as Dictionary).is_empty():
						rooms.erase(id)
			"sky", "masonry":
				var bucket: Dictionary = (found.get_or_add("facts", {}) as Dictionary).get_or_add(str(change["type"]), {})
				if value == null:
					bucket.erase(id)
				else:
					bucket[id] = value.duplicate(true) if (value is Array or value is Dictionary) else value
			"maze", "aloft", "chamber":
				var bucket: Array = (found.get_or_add("facts", {}) as Dictionary).get_or_add(str(change["type"]), [])
				if value == null or (value is bool and not value):
					while id in bucket:
						bucket.erase(id)
				elif not id in bucket:
					bucket.append(id)
					bucket.sort()
			SAID:
				if not spaces.get(id) is Dictionary:
					continue
				var space: Dictionary = spaces[id]
				for field: Variant in said_of(space):
					space.erase(field)
				for field: Variant in (value as Dictionary):
					space[field] = value[field].duplicate(true) if (value[field] is Array or value[field] is Dictionary) else value[field]
			_:
				if not spaces.get(id) is Dictionary:
					continue
				var field: String = SPACE_TYPES[str(change["type"])]
				if value == null:
					(spaces[id] as Dictionary).erase(field)
				else:
					spaces[id][field] = value.duplicate(true) if (value is Array or value is Dictionary) else value
		var held: Dictionary = found.get("held", {})
		if held.get(id) is Dictionary:
			(held[id] as Dictionary).erase(change["type"])
			if (held[id] as Dictionary).is_empty():
				held.erase(id)


static func ensure_facts(found: Dictionary, next: Dictionary) -> bool:
	var next_facts: Dictionary = next.get("facts", {})
	if next_facts.is_empty():
		return false
	var facts: Dictionary = found.get_or_add("facts", {})
	var added: bool = false
	for fact: Variant in next_facts:
		var name: String = str(fact)
		if not FoundLayer.FACTS.has(name) or facts.has(name):
			continue
		facts[name] = {} if FoundLayer.FACTS[name] == "keyed" else []
		added = true
	return added

## Rejecting entries (answer 8): an added space is turned down in the hand's spaces layer `spaces_layer` (as written,
## data/overlays/spaces.json) as `{"state": "rejected", "origin": "hand", "evidence": why}`, the form its rejections
## have today, so the load needs nothing new; any other entry keeps the stored value and is held in `found`, by id and
## type, with the proposal's hash, `why` and the date `on`, so that the next run does not ask it again (diff()). A
## rejected `gone` keeps the space as it was, frozen.
static func reject(found: Dictionary, spaces_layer: Dictionary, entries: Array[Dictionary], why: String, on: String) -> void:
	for change: Dictionary in entries:
		var id: String = change["id"]
		if change["type"] == "added":
			var spaces: Dictionary = spaces_layer.get_or_add("spaces", {})
			spaces[id] = {"state": SpaceIds.REJECTED, "origin": "hand", "evidence": why}
			continue
		var held: Dictionary = (found.get_or_add("held", {}) as Dictionary).get_or_add(id, {})
		held[change["type"]] = {"proposed": str(change["hash"]), "why": why, "on": on}

## The diff as `found.diff.json` holds it: a list, an entry to a line.
static func diff_text(entries: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	for change: Dictionary in entries:
		lines.append("\t" + OverlayIO.inline(change))
	return "[\n" + ",\n".join(lines) + "\n]\n" if not lines.is_empty() else "[]\n"

## A diff written by diff_text(), or [] with the reason in `errors`.
static func read_diff(path: String, errors: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Array:
		errors.append("Invalid found diff: " + path)
		return result
	for item: Variant in parsed:
		if item is Dictionary:
			var change: Dictionary = item
			change["n"] = int(change.get("n", 0))
			result.append(change)
	return result

# --- Step 6: the placement answers (R.4 landing 6) ------------------------------------------------------------------
