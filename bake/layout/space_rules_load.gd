class_name SpaceRulesLoad
extends RefCounted


const CACHE_DIR: String = "user://cache/spaces"

const CACHE_FILES: int = 3

const CACHE_TOTAL: int = 8

static var cache_dir: String = default_cache_dir()

const CODE_KEY: String = "INDEMMA_CODE_KEY"

const CODE_FOLDERS: int = 6

static func default_cache_dir() -> String:
	var key: String = OS.get_environment(CODE_KEY)
	if key.length() != 12 or not key.is_valid_hex_number():
		return CACHE_DIR
	return "%s/%s" % [CACHE_DIR, key]

static var _memory: Dictionary[String, SpaceRules] = {}

static var _lock := Mutex.new()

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
	var mint: Callable = Callable()
	if int(found.get("schema", 0)) == SpaceSchema.SCHEMA:
		mint = func(today: String, taken: Dictionary) -> String:
			if not taken.has(today):
				return today
			var entry: Dictionary = rules.entries.get(StringName(today), {})
			var name: String = str(entry.get("name", "")).strip_edges()
			return SpaceIds.mint(name if not name.is_empty() else SpaceIds.made_up_name(str(entry.get("family", "")), "", 1), taken)
	var matched: Dictionary = FoundMatch.match_ids(finds, {"spaces": found.get("spaces", {}), "retired": retired}, reserved, mint)
	var result := SpaceRules.new(null, null)
	result.entries.assign(FoundLayer.renamed_entries(rules.entries, FoundLayer.renamer(matched), matched.get("families", {})))
	var stored: Dictionary = found.get("spaces", {})
	var targets: Callable = SpaceSchema.catalogue_targets(catalogue)
	var cell_of: Callable = SpaceSchema.catalogue_cells(catalogue)
	for id: StringName in result.entries:
		var kept: Variant = (stored.get(str(id), {}) as Dictionary).get("frame") if stored.get(str(id)) is Dictionary else null
		if kept is Dictionary:
			result.entries[id] = SpaceSchema.reframe(result.entries[id].duplicate(), (kept as Dictionary).duplicate(true), targets, cell_of)
	carry_numbers(result, found)
	result.census = rules.census
	result.dropped = rules.dropped
	result.key = rules.key
	result.source = rules.source
	result.found_state = rules.found_state
	result.adopted = matched.get("how", {})
	return result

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

static func fingerprint(overlay: MapOverlay) -> String:
	if overlay == null:
		return "none"
	return fingerprint_of(overlay.data)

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

const STATED_SECTIONS: Array[String] = ["terrain", "regions", "areas", "rooms"]

const STATED_FIELDS: Array[String] = ["sky", "environment", "building", "region"]


const LIVE_AREA_LIMIT: int = 2000

static func for_load(catalogue: MapCatalogue, overlay: MapOverlay, use_cache: bool = true, live_edits: bool = false) -> SpaceRules:
	var started: int = Time.get_ticks_usec()
	var found: Dictionary = overlay.found if overlay != null else {}
	var check: Dictionary = FoundLayer.check(found, RulesHash.stamp(RuleSettings.of_map(catalogue)))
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
	var said: String = "the shipped layers state a sky, environment, building or region otherwise than found.json was made with"
	if not shipped:
		var count: int = stated_rooms(catalogue, overlay.base, overlay.data).size()
		said = "%d room%s stated otherwise than found.json was made with" % [count, "" if count == 1 else "s"]
	stored.found_state = {"state": "layers changed", "why": joined(["%s: run tools/found.gd run%s" % [said, rules_note], unheld_note]), "warn": true}
	stored.elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
	return stored

static func _computed(catalogue: MapCatalogue, overlay: MapOverlay, use_cache: bool, why: String, warn: bool) -> SpaceRules:
	var rules: SpaceRules = derive(catalogue, overlay, use_cache)
	rules.found_state = {"state": "computed", "why": why, "warn": warn}
	return rules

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
		rules.entries[StringName(str(id))] = entry
		var label: String = "%s %s" % [entry.get("rule", ""), "hidden" if str(entry.get("front", "")).is_empty() else str(entry.get("icon", ""))]
		counts[label] = int(counts.get(label, 0)) + 1
	rules.census = {"found": counts, "spaces": rules.entries.size(),
		"header": (found.get("found", {}) as Dictionary).duplicate(true)}
	return rules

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

static func unheld_text(wanted: Array[String]) -> String:
	if wanted.is_empty():
		return ""
	return "%d hand space entr%s name%s a space the rules no longer find, and %s ignored: %s; point %s at the space that holds its rooms now, or turn %s down (\"state\": \"rejected\"), in the layer that states %s" % [
		wanted.size(), "y" if wanted.size() == 1 else "ies", "s" if wanted.size() == 1 else "", "is" if wanted.size() == 1 else "are",
		", ".join(wanted), "it" if wanted.size() == 1 else "each", "it" if wanted.size() == 1 else "them", "it" if wanted.size() == 1 else "them"]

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
			if room.begins_with(OverlayKeys.SERVER_PREFIX):
				room = str(catalogue.server_ids.get(room.trim_prefix(OverlayKeys.SERVER_PREFIX), ""))
			if catalogue.rooms.has(room):
				bound += 1
		if bound == 0:
			result.append("%s: none of its %d rooms is in this map" % [id, listed.size()])
	result.sort()
	return result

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

static func run_area(catalogue: MapCatalogue, overlay: MapOverlay, stored: SpaceRules, seeds: Dictionary[String, bool], use_cache: bool = true) -> SpaceRules:
	var live: SpaceRules = derive(catalogue, overlay, use_cache)
	var result := SpaceRules.new(null, null)
	result.source = "found+" + live.source
	result.census = live.census
	result.dropped = live.dropped
	result.key = live.key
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

static func _reaches(entry: Dictionary, rooms: Dictionary[String, bool]) -> bool:
	for room: Variant in entry.get("members", []):
		if rooms.has(str(room)):
			return true
	if entry.get("front") is String and rooms.has(SpaceIds.way_of(str(entry["front"]))[0]):
		return true
	return rooms.has(str(entry.get("into", "")))

static func same_space(stored: Dictionary, now: Dictionary) -> bool:
	var fields: Dictionary = {}
	fields.merge(stored)
	fields.merge(now)
	for field: Variant in fields:
		if field == "scores" or field == "frame" or field == "number":
			continue
		if var_to_str(stored.get(field)) != var_to_str(now.get(field)):
			return false
	return true

static func cache_path(rules: SpaceRules) -> String:
	return "%s/%s.bin" % [cache_dir, rules.key]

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

static func touch(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		return
	if file.get_length() > 0:
		var first: int = file.get_8()
		file.seek(0)
		file.store_8(first)
	file.close()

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

static func remember(rules: SpaceRules) -> void:
	_lock.lock()
	_memory[rules.key] = rules
	while _memory.size() > 2:
		_memory.erase(_memory.keys()[0])
	_lock.unlock()
