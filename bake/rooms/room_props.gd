class_name RoomProps
extends RefCounted


const GEM_WALL_KINDS: Array[String] = ["palisade", "town_wall"]
const GEM_WALL_STEP: Dictionary = {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}
const RULES_PATH: String = "res://data/props/rules.json"

const BUILT: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "CITY"]
const SOURCES: Array[String] = ["name", "contents", "description", "note"]
const CONTEXT: int = 40

const DIRECTION_PATTERN: String = "(?<![a-z-])(north|south|east|west)(?:ern|wards?)?(?![a-z-])"
const DIRECTION_REACH: int = 48
const DOORWAY_KINDS: Array[String] = ["archway", "portcullis"]
const WAY_ONLY_KINDS: Array[String] = ["portcullis"]
static func side_owned(name: String) -> bool:
	var kind: String = kind_of(name)
	return kind in WAY_ONLY_KINDS or (kind in DOORWAY_KINDS and not side_of(name).is_empty())

const LEADS_BREAKS: Array[String] = [" and ", "; ", " while ", " whereas ", " but ", " where ", " which "]
const LEADS_REACH: int = 60
const NAME_STOPWORDS: Array[String] = ["room", "rooms", "the", "and", "with", "into", "from", "small", "large", "inside", "outside"]

static var error: String = ""
static var _loaded: bool = false
static var _kinds: Dictionary = {}
static var _limits: Dictionary = {"max_props": 6, "max_same": 2}
static var loadflags_off: Array[String] = []
static var _rules: Array[Dictionary] = []
static var _variant_rules: Array[Dictionary] = []
static var _patterns: Dictionary = {}
static var _direction: RegEx = RegEx.create_from_string(DIRECTION_PATTERN)

static func load_rules() -> bool:
	if _loaded:
		return error.is_empty()
	var read: bool = _read_rules()
	_loaded = true
	return read

static func _read_rules() -> bool:
	_patterns = {
		"carried": WordLists.rx("room_props.CARRIED_PATTERN"),
		"leads": WordLists.rx("room_props.LEADS_PATTERN"),
		"through": WordLists.rx("room_props.THROUGH_PATTERN"),
		"placed": WordLists.rx("room_props.PLACED_PATTERN"),
	}
	var parsed: Variant = JsonFile.read_quiet(RULES_PATH) if FileAccess.file_exists(RULES_PATH) else null
	if not parsed is Dictionary:
		error = "Invalid prop rules: " + RULES_PATH
		push_error(error)
		return false
	var data: Dictionary = parsed
	if int(data.get("schema", 0)) != 1:
		error = "Expected prop rules schema 1 in " + RULES_PATH
		push_error(error)
		return false
	_kinds = data.get("kinds", {})
	_limits.merge(data.get("limits", {}), true)
	loadflags_off.clear()
	for flag: Variant in data.get("loadflags_off", []):
		loadflags_off.append(str(flag))
	for raw: Variant in data.get("rules", []):
		var rule: Dictionary = compile_rule(raw)
		if rule.is_empty():
			continue
		if int(rule["variant"]) >= 0:
			_variant_rules.append(rule)
		else:
			_rules.append(rule)
	return true

static func warm() -> void:
	load_rules()

static func compile_rule(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		push_error("Prop rule is not an object")
		return {}
	var source: Dictionary = raw
	var id: String = str(source.get("id", "?"))
	var rule: Dictionary = {
		"id": id,
		"props": source.get("props", []),
		"variant": int(source.get("variant", -1)),
		"landmark": bool(source.get("landmark", false)),
		"indoor": -1 if not source.has("indoor") else (1 if bool(source["indoor"]) else 0),
		"terrain": source.get("terrain", []),
		"loadflags": source.get("loadflags", []),
		"mobflags": source.get("mobflags", []),
		"unless": source.get("unless", []),
		"appearance": null,
		"not": null,
		"requires": null,
		"patterns": {},
	}
	for name: Variant in rule["props"]:
		if not _kinds.has(kind_of(str(name))):
			push_error("Prop rule %s names unknown kind %s" % [id, name])
			return {}
	if source.has("appearance"):
		var captured := RegEx.create_from_string(str(source["appearance"]))
		if not captured.is_valid():
			push_error("Prop rule %s has an invalid appearance pattern" % id)
			return {}
		rule["appearance"] = captured
	if source.has("not"):
		var veto := RegEx.create_from_string(str(source["not"]))
		if not veto.is_valid():
			push_error("Prop rule %s has an invalid not pattern" % id)
			return {}
		rule["not"] = veto
	if source.has("requires"):
		var needed := RegEx.create_from_string(str(source["requires"]))
		if not needed.is_valid():
			push_error("Prop rule %s has an invalid requires pattern" % id)
			return {}
		rule["requires"] = needed
	for text_source: String in SOURCES:
		if not source.has(text_source):
			continue
		var pattern := RegEx.create_from_string(str(source[text_source]))
		if not pattern.is_valid():
			push_error("Prop rule %s has an invalid %s pattern" % [id, text_source])
			return {}
		rule["patterns"][text_source] = pattern
	if rule["patterns"].is_empty() and rule["loadflags"].is_empty() and rule["mobflags"].is_empty():
		push_error("Prop rule %s matches nothing" % id)
		return {}
	return rule

static func kinds() -> Dictionary:
	load_rules()
	return _kinds

static func rule_pattern(id: String, source: String) -> RegEx:
	load_rules()
	for rule: Dictionary in _rules:
		if str(rule["id"]) == id:
			return (rule["patterns"] as Dictionary).get(source) as RegEx
	return null

static func limits() -> Dictionary:
	load_rules()
	return _limits

static func kind_of(name: String) -> String:
	return name.get_slice("@", 0).get_slice(":", 0)

static func appearance_of(name: String) -> String:
	var base: String = name.get_slice("@", 0)
	return base.get_slice(":", 1) if base.contains(":") else ""

static func side_of(name: String) -> String:
	return name.get_slice("@", 1) if name.contains("@") else ""

static func edge_shared(catalogue: MapCatalogue, overlay: MapOverlay, id: String, kind: String, spec: Dictionary, toward: String) -> bool:
	var side: int = MapPresentation.SIDES.find(toward)
	if not spec.has("edge") or side < 0:
		return false
	var across: Array = catalogue.layout.beside(id, side)
	var facing: String = MapPresentation.SIDES[(side + 2) % 4]
	for other: Variant in across:
		if str(other) != id and int(str(other)) < int(id) and overlay.room_props(catalogue, str(other)).any(
				func(name: Variant) -> bool: return kind_of(str(name)) == kind and side_of(str(name)) == facing):
			return true
	var style: String = str(spec["edge"])
	return str(MapPresentation.side_style(catalogue, overlay, id, side, across, str(MapPresentation.SIDE_STYLE_KIND[style])).get("kind", "")) == style

static func walled_across(catalogue: MapCatalogue, id: String, kind: String, side: String) -> bool:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if not kind in GEM_WALL_KINDS or not GEM_WALL_STEP.has(side) or layout == null or layout.ground == null or layout.ground.surface == null:
		return false
	var cell: Vector3i = layout.cell_of(id)
	var step: Vector2i = GEM_WALL_STEP[side]
	for row: Dictionary in layout.ground.surface.sockets:
		if row.get("piece") is String and "sides" in (row.get("replaces", []) as Array):
			for at: Variant in row.get("cells", []):
				if int((at as Array)[0]) == cell.x + step.x and int((at as Array)[1]) == cell.y + step.y:
					return true
	return false

static func names(records: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for record: Dictionary in records:
		result.append(name_of(record))
	return result

static func name_of(record: Dictionary) -> String:
	var name: String = str(record["kind"])
	var appearance: String = str(record.get("appearance", ""))
	if not appearance.is_empty():
		name += ":" + appearance
	var side: String = str(record.get("side", ""))
	if not side.is_empty():
		name += "@" + side
	return name

static func derive(catalogue: MapCatalogue, id: String, tally: Dictionary = {}) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	if not load_rules():
		return records
	var texts: Dictionary = room_texts(catalogue, id)
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	var loadflags: Array = catalogue.rooms[id]["fields"].get("loadflag", [])
	var mobflags: Array = catalogue.rooms[id]["fields"].get("mobflag", [])
	var counts: Dictionary[String, int] = {}
	var drawn_elsewhere: Dictionary[String, bool] = {}
	var cap: int = int(_limits["max_props"])
	for rule: Dictionary in _rules:
		if not applies(rule, terrain):
			continue
		var matches: Array[Array] = []
		for flag: Variant in loadflags:
			if flag in rule["loadflags"] and not str(flag) in loadflags_off:
				matches.append(["loadflag", str(flag)])
		for flag: Variant in mobflags:
			if flag in rule["mobflags"]:
				matches.append(["mobflag", str(flag)])
		var patterns: Dictionary = rule["patterns"]
		for source: String in patterns:
			var pattern: RegEx = patterns[source]
			if source == "contents":
				for line: String in texts["contents"]:
					if (_patterns["carried"] as RegEx).search(line) != null:
						continue
					var seen_line: RegExMatch = pattern.search(line)
					if seen_line != null:
						matches.append(["contents", line, directions_near(line, seen_line), placing(line, seen_line)])
				continue
			var text: String = texts[source]
			var found: RegExMatch = pattern.search(text)
			if found == null:
				continue
			if source == "name" and rule["landmark"] and WordLists.rx("room_props.RELATIVE_PATTERN").search(text.substr(0, found.get_start())) != null:
				continue
			var where: Dictionary = {} if source == "name" else placing(text, found)
			matches.append([source, snippet(text, found), directions_near(text, found), where])
		if matches.is_empty():
			continue
		if rule["not"] != null and ((rule["not"] as RegEx).search(texts["name"]) != null
				or (rule["not"] as RegEx).search(texts["description"]) != null):
			continue
		if rule["requires"] != null and (rule["requires"] as RegEx).search(texts["name"]) == null \
				and (rule["requires"] as RegEx).search(texts["description"]) == null:
			continue
		var redundant: bool = false
		for kind: Variant in rule["unless"]:
			if counts.has(str(kind)) or drawn_elsewhere.has(str(kind)):
				redundant = true
		if redundant:
			continue
		var firings: Array[Array] = []
		var lines_only: bool = true
		for found: Array in matches:
			if found[0] != "contents":
				lines_only = false
		if lines_only:
			firings = matches
		else:
			firings.append(matches[0])
		for firing: Array in firings:
			var evidence: String = firing[1]
			for name: Variant in rule["props"]:
				var kind: String = kind_of(str(name))
				var appearance: String = appearance_of(str(name))
				if appearance.is_empty() and rule["appearance"] != null:
					var seen: RegExMatch = (rule["appearance"] as RegEx).search(evidence)
					if seen != null:
						appearance = seen.get_string(1)
				var spec: Dictionary = _kinds[kind]
				var sided: bool = bool(spec.get("sided", false))
				var where: Dictionary = firing[3] if firing.size() > 3 else {}
				var sides: Array[String] = []
				if sided:
					for side: String in firing[2]:
						if exits_towards(catalogue, id, side):
							sides.append(side)
				if sides.is_empty() and kind in DOORWAY_KINDS and bool(where.get("leads", false)):
					var way: String = doorway_side(catalogue, id, where)
					var outcome: String = "doorway: on its side"
					if way.is_empty():
						outcome = "doorway: which way unclear"
					elif "DOOR" in (catalogue.exits_of(id)[way] as Dictionary).get("flags", []):
						outcome = "doorway: the exit's door draws it"
					elif not sided:
						outcome = "doorway: the opening draws it"
					tally[outcome] = int(tally.get(outcome, 0)) + 1
					if outcome != "doorway: on its side":
						drawn_elsewhere[kind] = true
						continue
					sides.append(way)
				elif sides.is_empty() and not sided and not str(spec.get("place", "edge")) in ["span", "center", "water"] \
						and not str(where.get("side", "")).is_empty():
					var stated: String = str(where["side"])
					sides.append(stated)
					tally["side: " + stated] = int(tally.get("side: " + stated, 0)) + 1
				if sides.is_empty():
					sides.append("")
				for side: String in sides:
					var allowed: int = int(_kinds[kind].get("max", _limits["max_same"]))
					if counts.get(kind, 0) >= allowed:
						break
					counts[kind] = counts.get(kind, 0) + 1
					records.append({
						"kind": kind, "appearance": appearance, "side": side, "source": firing[0],
						"evidence": evidence, "rule": rule["id"],
					})
	if records.size() > cap:
		records.resize(cap)
	return records

static func derive_variant(catalogue: MapCatalogue, id: String) -> int:
	if not load_rules() or _variant_rules.is_empty():
		return -1
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	var texts: Dictionary = {}
	var scores: Dictionary[int, int] = {}
	for rule: Dictionary in _variant_rules:
		if not applies(rule, terrain):
			continue
		if texts.is_empty():
			texts = room_texts(catalogue, id)
		var patterns: Dictionary = rule["patterns"]
		var score: int = 0
		for source: String in patterns:
			var pattern: RegEx = patterns[source]
			var weight: int = 3 if source == "name" else 1
			if source == "contents":
				for line: String in texts["contents"]:
					score += pattern.search_all(line).size() * weight
			else:
				score += pattern.search_all(texts[source]).size() * weight
		if score > 0:
			var variant: int = int(rule["variant"])
			scores[variant] = scores.get(variant, 0) + score
	var best: int = -1
	var best_score: int = 0
	var tied: bool = false
	for variant: int in scores:
		if scores[variant] > best_score:
			best = variant
			best_score = scores[variant]
			tied = false
		elif scores[variant] == best_score:
			tied = true
	return -1 if tied else best

static func applies(rule: Dictionary, terrain: String) -> bool:
	var indoor: int = int(rule["indoor"])
	if indoor == 1 and not terrain in BUILT:
		return false
	if indoor == 0 and SkyRule.terrain_sky(terrain) != SkyRule.OPEN:
		return false
	var terrains: Array = rule["terrain"]
	return terrains.is_empty() or terrain in terrains

static func room_texts(catalogue: MapCatalogue, id: String) -> Dictionary:
	var room: Dictionary = catalogue.rooms[id]
	var contents: Array[String] = []
	for line: String in catalogue.field(id, "contents").split("\n"):
		var clean: String = RoomWords.normalize(line)
		if not clean.is_empty():
			contents.append(clean)
	return {
		"name": RoomWords.normalize(str(room.get("name", ""))),
		"description": RoomWords.normalize(catalogue.field(id, "description")),
		"note": "" if catalogue.discovery.enabled else RoomWords.normalize(catalogue.field(id, "note")),
		"contents": contents,
	}

static func directions_near(text: String, found: RegExMatch) -> Array[String]:
	var from: int = maxi(0, found.get_start() - DIRECTION_REACH)
	var to: int = mini(text.length(), found.get_end() + DIRECTION_REACH)
	var stop: int = text.rfind(".", found.get_start())
	if stop >= from:
		from = stop + 1
	stop = text.find(".", found.get_end())
	if stop >= 0 and stop < to:
		to = stop
	var clause_from: int = from
	var clause_to: int = to
	for boundary: String in [", ", "; ", " while ", " whereas ", " but "]:
		var before: int = text.rfind(boundary, found.get_start())
		if before >= clause_from and before + boundary.length() <= found.get_start():
			clause_from = before + boundary.length()
		var after: int = text.find(boundary, found.get_end())
		if after >= 0 and after < clause_to:
			clause_to = after
	var result: Array[String] = directions_in(text.substr(clause_from, clause_to - clause_from))
	if result.is_empty():
		result = directions_in(text.substr(from, to - from))
	return result

static func directions_in(text: String) -> Array[String]:
	var result: Array[String] = []
	for seen: RegExMatch in _direction.search_all(text):
		var side: String = seen.get_string(1)
		if not side in result:
			result.append(side)
	return result

static func placing(text: String, found: RegExMatch) -> Dictionary:
	var start: int = found.get_start()
	var end: int = found.get_end()
	var from: int = text.rfind(".", start) + 1 if start > 0 else 0
	var to: int = text.find(".", end)
	if to < 0:
		to = text.length()
	var result: Dictionary = {"leads": false, "scope": "", "beyond": "", "side": ""}
	var scope_from: int = from
	var scope_to: int = to
	for boundary: String in LEADS_BREAKS:
		var before: int = text.rfind(boundary, start)
		if before >= scope_from and before + boundary.length() <= start:
			scope_from = before + boundary.length()
		var after: int = text.find(boundary, end) if boundary != " which " else -1
		if after >= 0 and after < scope_to:
			scope_to = after
	var rest: String = text.substr(end, scope_to - end)
	var led: RegExMatch = (_patterns["leads"] as RegEx).search(rest)
	if led != null and led.get_start() <= LEADS_REACH:
		result["leads"] = true
		result["beyond"] = rest.substr(led.get_end())
	elif (_patterns["through"] as RegEx).search(text.substr(scope_from, start - scope_from)) != null:
		result["leads"] = true
	result["scope"] = text.substr(scope_from, scope_to - scope_from)
	var clause_from: int = from
	var clause_to: int = to
	for boundary: String in [", ", "; ", " while ", " whereas ", " but "]:
		var before: int = text.rfind(boundary, start)
		if before >= clause_from and before + boundary.length() <= start:
			clause_from = before + boundary.length()
		var after: int = text.find(boundary, end)
		if after >= 0 and after < clause_to:
			clause_to = after
	var sides: Array[String] = []
	for seen: RegExMatch in (_patterns["placed"] as RegEx).search_all(text.substr(clause_from, clause_to - clause_from)):
		for group: int in [1, 2, 3]:
			var side: String = seen.get_string(group)
			if not side.is_empty() and not side in sides:
				sides.append(side)
	if sides.size() == 1:
		result["side"] = sides[0]
	return result

static func doorway_side(catalogue: MapCatalogue, id: String, where: Dictionary) -> String:
	var exits: Dictionary = catalogue.exits_of(id)
	var open: Array[String] = []
	for side: String in MapPresentation.SIDES:
		if exits_towards(catalogue, id, side):
			open.append(side)
	var named: Array[String] = directions_in(str(where.get("scope", "")))
	if not named.is_empty():
		for side: String in named:
			if side in open:
				return side
		return ""
	var beyond: String = str(where.get("beyond", ""))
	var led_to: Array[String] = []
	for side: String in open:
		for target: Variant in (exits[side] as Dictionary).get("outgoing", []):
			var room: Dictionary = catalogue.rooms.get(str(target), {})
			if names_room(beyond, str(room.get("name", ""))) and not side in led_to:
				led_to.append(side)
	if not led_to.is_empty():
		return led_to[0] if led_to.size() == 1 else ""
	var plain: Array[String] = []
	for side: String in open:
		if not "DOOR" in (exits[side] as Dictionary).get("flags", []):
			plain.append(side)
	return plain[0] if plain.size() == 1 else ""

static func names_room(words: String, name: String) -> bool:
	for word: String in RoomWords.normalize(name).replace("'", " ").replace(",", " ").replace("-", " ").split(" ", false):
		if word.length() >= 4 and not word in NAME_STOPWORDS and (" %s " % words.replace(",", " ")).contains(" %s " % word):
			return true
	return false

static func exits_towards(catalogue: MapCatalogue, id: String, side: String) -> bool:
	var exits: Dictionary = catalogue.rooms[id].get("exits", {})
	return exits.has(side) and MapPresentation.visible_exit(exits[side])

static func snippet(text: String, found: RegExMatch) -> String:
	var from: int = maxi(0, found.get_start() - CONTEXT)
	var to: int = mini(text.length(), found.get_end() + CONTEXT)
	var result: String = text.substr(from, to - from)
	if from > 0:
		result = "…" + result
	if to < text.length():
		result += "…"
	return result
