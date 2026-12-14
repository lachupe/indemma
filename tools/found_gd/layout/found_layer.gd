class_name FoundLayer
extends RefCounted


const PATH: String = OverlaySchema.FOUND_LAYER
const MATCHER_ONLY: Array[String] = ["family_read"]
const FORMAT: int = 1
const SECTIONS: Array[String] = ["found", "retired", "spaces", "rooms", "facts", "held", "bake"]
const FACTS_PATH: String = "res://bake/shared/found_facts.json"
static var _facts_cache: Dictionary = {}

static func facts_spec() -> Dictionary:
	if _facts_cache.is_empty():
		var parsed: Variant = JsonFile.read(FACTS_PATH)
		assert(parsed is Dictionary and not (parsed as Dictionary).is_empty(), "Missing or invalid " + FACTS_PATH)
		var loaded: Dictionary = {}
		for name: Variant in parsed:
			var entry: Dictionary = parsed[name]
			loaded[str(name)] = str(entry["shape"])
		_facts_cache = loaded
	return _facts_cache

const FRONT_SHARE: float = 0.3
const FRONT_BONUS: float = 0.3
const PART_SHARE: float = 0.8
const PART_LEAST: float = 0.3

const CORE_TYPES: Array[String] = ["added", "gone", "rooms", "front", "name", "kind", "parent", "said", "moved", "unmoved", "found"]

static func diff_types() -> Array[String]:
	var all_types: Array[String] = CORE_TYPES.duplicate()
	for fact: Variant in facts_spec():
		all_types.append(str(fact))
	return all_types

static func is_diff_type(type: String) -> bool:
	return type in CORE_TYPES or facts_spec().has(type)
static func empty(header: Dictionary = {}) -> Dictionary:
	var top: Dictionary = header.duplicate(true)
	top["format"] = FORMAT
	return {"world": "mume", "schema": OverlaySchema.SCHEMA_V3, "found": top, "retired": [], "spaces": {}, "rooms": {},
		"facts": {}, "held": {}, "bake": {}}

static func header(given: Dictionary = {}) -> Dictionary:
	var top: Dictionary = given.duplicate(true)
	top.erase("map")
	top["format"] = FORMAT
	if not top.has("made"):
		top["made"] = Time.get_datetime_string_from_system(false, false)
	return top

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

static func validate(file: Dictionary) -> String:
	if file.get("world") != "mume":
		return "Found layer is not for the mume world"
	if not OverlaySchema.finite_number(file.get("schema")) or not int(file["schema"]) in [OverlaySchema.SCHEMA_V3, OverlaySchema.SCHEMA]:
		return "Expected overlay schema %d or %d in the found layer" % [OverlaySchema.SCHEMA_V3, OverlaySchema.SCHEMA]
	if not OverlaySchema.is_found(file):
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
			if not is_diff_type(str(type)) or not record is Dictionary or not (record as Dictionary).get("proposed") is String:
				return "Held %s/%s must be a diff type and {proposed, why, on}" % [id, type]
	return ""

static func fact_error(fact: String, value: Variant) -> String:
	var spec: Dictionary = facts_spec()
	if not spec.has(fact):
		return "Unknown fact '%s'" % fact
	if spec[fact] == "list":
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
		if fact == "masonry" and not said is Dictionary:
			return "Fact 'masonry' of %s must be an object" % key
	return ""

static func write(path: String, file: Dictionary) -> Error:
	return AtomicFile.write_text(path, layout(file))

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


static func check(found: Dictionary, rules_hash: String = "") -> Dictionary:
	if not OverlaySchema.is_found(found):
		return {"state": "missing", "why": "no found layer"}
	var top: Dictionary = found["found"]
	if not rules_hash.is_empty() and str(top.get("rules", "")) != rules_hash:
		return {"state": "rules changed", "why": "made by rules %s, the code's are %s" % [str(top.get("rules", "")).left(12), rules_hash.left(12)]}
	return {"state": "fresh", "why": ""}


static func present(keys: Variant, catalogue: MapCatalogue) -> Array[String]:
	var result: Array[String] = []
	if keys is Array:
		for key: Variant in keys:
			if key is String and (catalogue == null or catalogue.rooms.has(key)):
				result.append(key)
	return result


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

static func inside(part: Dictionary, whole: Dictionary) -> float:
	if part.is_empty():
		return 0.0
	var shared: int = 0
	for key: Variant in part:
		if whole.has(key):
			shared += 1
	return float(shared) / part.size()

static func jaccard(a: Dictionary, b: Dictionary) -> float:
	var shared: int = overlap(a, b)
	var union: int = a.size() + b.size() - shared
	return float(shared) / float(union) if union > 0 else 0.0

static func front_way(entry: Dictionary) -> String:
	return str(entry["front"]) if entry.get("front") is String else ""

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


static func placement_inputs(data: Dictionary) -> String:
	return JSON.stringify(data, "", true).md5_text().left(12)

const PLACEMENTS: String = "placements"
const PLACEMENT_LAYERS: String = "placement_layers"

static func stamp_placements(layers: Dictionary, data: Dictionary, paths: Array[String]) -> void:
	var names: Array[String] = []
	for path: String in paths:
		names.append(path.get_file())
	layers[PLACEMENTS] = placement_inputs(data)
	layers[PLACEMENT_LAYERS] = names

static func placements_made(file: Dictionary) -> Dictionary:
	var header: Variant = file.get("found")
	var layers: Variant = (header as Dictionary).get("layers") if header is Dictionary else null
	var listed: Variant = (layers as Dictionary).get(PLACEMENT_LAYERS) if layers is Dictionary else null
	var names: Array[String] = []
	if listed is Array:
		for name: Variant in listed:
			names.append(str(name))
	return {"inputs": str((layers as Dictionary).get(PLACEMENTS, "")) if layers is Dictionary else "", "layers": names}

static func placement_layers(file: Dictionary) -> Array[String]:
	var names: Array[String] = []
	names.assign(placements_made(file)["layers"])
	return names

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

const LAND_FILE: String = "found_land.json"
const LAND_FORMAT: int = 1

static func land_file(answers: Dictionary, inputs: String, land: String) -> Dictionary:
	return {"format": LAND_FORMAT, "land": land, "placements": inputs, "spaces": answers}

static func read_land(catalogue: MapCatalogue, dir: String = "") -> Dictionary:
	var path: String = (dir if not dir.is_empty() else BakeFolder.folder()).path_join(LAND_FILE)
	if catalogue == null or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Dictionary or int((parsed as Dictionary).get("format", 0)) != LAND_FORMAT:
		return {}
	return bound_land(parsed, catalogue)

static func bound_land(file: Dictionary, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> Dictionary:
	var bound: Dictionary = {}
	for id: Variant in file.get("spaces", {}):
		bound[SpaceIds.bound_space_id(str(id), catalogue, source)] = file["spaces"][id]
	var result: Dictionary = file.duplicate()
	result["spaces"] = bound
	return result

static func write_land(dir: String, file: Dictionary) -> Error:
	return JsonFile.write(dir.path_join(LAND_FILE), file)

static func stored_placements(overlay: MapOverlay, moves: Dictionary, live_edits: bool = false) -> Dictionary:
	var state: String = str(moves.get("state", ""))
	if state != "stored":
		return {"state": "live" if state == "live" else "computed", "why": "the rule's moves are %s" % state, "warn": false}
	var land: Dictionary = overlay.found_land
	var made_with: String = str(land.get("placements", ""))
	if made_with.is_empty():
		return {"state": "computed", "why": "no found_land.json for this map in the bake folder", "warn": false}
	if live_edits and placement_inputs(overlay.data) != placement_inputs(overlay.base):
		return {"state": "live", "why": "the edited layer says something: the placements are worked out", "warn": false}
	var fits: Dictionary = {}
	var spaces: Dictionary = land.get("spaces", {})
	for id: Variant in spaces:
		var placed: Variant = spaces[id]
		if placed is Dictionary and str(placed.get("by", "")) == "fit":
			fits[StringName(str(id))] = placed
	return {"state": "stored", "why": "", "warn": false, "fits": fits}

