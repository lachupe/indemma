class_name RoomProps
extends RefCounted

# What the map's own words say is standing in a room.
#
# A room record carries more than its shape: a name, a description, the things that were
# seen in it while it was mapped, and the flags a mapper set for what loads there. Read
# together they say a good deal about what the place looks like -- a chest in the corner, a
# fountain, a notice on the wall, herbs growing, a smithy -- and none of it is used by the
# renderer otherwise. This turns that text into a list of props for MapProps to place.
#
# The rules live in data/props/rules.json rather than here, so that adding a word or a
# piece is a data change. This file is the engine: it decides which rule applies to which
# text, in what order, and how many props a room may earn.
#
# Everything here is derived, and derived data never wins over an author. MapOverlay layers
# a room's own `props` over this, so a curated room states its props once and this stays
# out of it. The bake tool writes exactly this output into an overlay file for review.

const GEM_WALL_KINDS: Array[String] = ["palisade", "town_wall"]      # the wall things a gem's own model already is (walled_across())
const GEM_WALL_STEP: Dictionary = {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}
const RULES_PATH: String = "res://data/props/rules.json"

## Terrains that are built or underground. A rule marked `indoor: true` applies to these.
const BUILT: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "CITY"]
## Terrains that certainly have a roof. A rule marked `indoor: false` skips these. CITY is
## in neither the one nor the other list's complement by accident: the map does not say
## which rooms of a city are streets and which are shops, so a city room may take a
## street-lamp from one rule and a counter from another.
const UNDER_ROOF: Array[String] = ["INDOORS", "TUNNEL", "CAVERN"]
const SOURCES: Array[String] = ["name", "contents", "description", "note"]
## Characters of surrounding text kept either side of a match, as the evidence shown for it.
const CONTEXT: int = 40

# A room name that puts the landmark somewhere else. 'Hills south of the Cairn' has no
# cairn in it; 'Cairn in the Plains' does. Matched against the words before the keyword.
# (the list: data/vocab/room_words.json, "room_props.RELATIVE_PATTERN")
# A line of contents describing what someone is holding, not what is in the room.
# (the list: data/vocab/room_words.json, "room_props.CARRIED_PATTERN")
## A compass direction the words put a thing at, for kinds that are a way through -- an
## archway "to the south" is the south doorway, not something standing in the room. Only the
## four sides a room has: "north-west" names no side, and is left alone.
const DIRECTION_PATTERN: String = "(?<![a-z-])(north|south|east|west)(?:ern|wards?)?(?![a-z-])"
## How far from the matched words a direction may stand and still be about them, within the
## same sentence. "An archway to the south reveals..." is close; the "westward" corridor two
## sentences on is not.
const DIRECTION_REACH: int = 48
## The kinds that, where the words say they lead somewhere, are the doorway of one of the room's ways out rather than a
## thing standing in it (FIX.68): "a low archway ... leads to a bigger room due west" (Bree's Entrance Hall, 120172) is
## the west exit's doorway. Such a prop stands on that side, as its way through, or not at all (doorway_side()).
const DOORWAY_KINDS: Array[String] = ["archway", "portcullis"]
## The doorway kinds that are only ever a way's look, never a thing standing in a room: a portcullis hangs in its gateway (its
## bars over the way, RoomArches) or is not drawn. Stood loose on the floor its model (points down, the castle kit's metal gate)
## read as a palisade upside down at the Old Castle Gate (5048: "A large iron gate hangs here", read without a side). An archway
## stays free to stand alone (a garden's arch).
const WAY_ONLY_KINDS: Array[String] = ["portcullis"]
## Whether the prop `name` is a way's own look and not a prop standing in the room (FEAT.144 T2): a doorway kind put on a side
## ("archway@south", "portcullis@east": that side's look, RoomArches), or a WAY_ONLY_KINDS one with or without a side.
static func side_owned(name: String) -> bool:
	var kind: String = kind_of(name)
	return kind in WAY_ONLY_KINDS or (kind in DOORWAY_KINDS and not side_of(name).is_empty())

# Words after the doorway's own that say it leads somewhere: leads to, leads out into, opens onto, through which, beyond
# which lies. Asked of the rest of the sentence, up to the next thing the sentence goes on to (LEADS_BREAKS).
# (the list: data/vocab/room_words.json, "room_props.LEADS_PATTERN")
# The words just before the doorway's that put the way through it: "through the archway", "beyond the gate lies", "you
# may leave via the grate".
# (the list: data/vocab/room_words.json, "room_props.THROUGH_PATTERN")
## What between the doorway's words and the leading verb says the verb is another thing's: "an archway stands here and a
## corridor leads north"; and before the doorway's words, where its part of the sentence begins ("a larger chamber, which
## can be seen beyond a sturdy iron portcullis"). " which " only counts before them.
const LEADS_BREAKS: Array[String] = [" and ", "; ", " while ", " whereas ", " but ", " where ", " which "]
## How far after the doorway's words the leading verb may stand and still be its own.
const LEADS_REACH: int = 60
# Where the words put a thing that is no way through, by a compass side in the same clause (PropSlots.toward_slots()):
# "a sturdy wooden fence stands to the south", "against the northern wall", "south of here". A side named only as a
# direction ("the road runs south") does not count, nor a diagonal ("to the north-east").
# (the list: data/vocab/room_words.json, "room_props.PLACED_PATTERN")
## Words of a room's name too common to say which room a doorway leads to.
const NAME_STOPWORDS: Array[String] = ["room", "rooms", "the", "and", "with", "into", "from", "small", "large", "inside", "outside"]

static var error: String = ""
static var _loaded: bool = false
static var _kinds: Dictionary = {}
static var _limits: Dictionary = {"max_props": 6, "max_same": 2}
## Load flags that earn no prop, from rules.json's `loadflags_off`: the flags for what items load
## in a room (treasure, weapons, armour, equipment, food) are switched off, because a crate and a
## workbench in every room that loads equipment is furniture nobody asked for (FIX.23). A rule
## naming such a flag still fires on its words, if it has any. Public so that a check can turn
## them back on; clearing it is what turning the rules back on would be.
static var loadflags_off: Array[String] = []
static var _rules: Array[Dictionary] = []
static var _variant_rules: Array[Dictionary] = []
## The compiled patterns besides _relative and _direction: CARRIED_PATTERN, LEADS_PATTERN, THROUGH_PATTERN and
## PLACED_PATTERN by their names ("carried", "leads", "through", "placed"). Filled by load_rules() on the thread that
## loads first (warm(): the main thread), only read afterwards.
static var _patterns: Dictionary = {}
static var _direction: RegEx = RegEx.create_from_string(DIRECTION_PATTERN)

## Reads and compiles the rules once. False, with `error` set, when the file is unusable.
static func load_rules() -> bool:
	if _loaded:
		return error.is_empty()
	var read: bool = _read_rules()
	# Published after the tables are filled, a failure included (`error` says it): a reader that sees it set sees them whole.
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

## Reads the rules and compiles the patterns this file would otherwise make on first use (load_rules(),
## DIRECTION_PATTERN), on the calling thread: LayoutPipeline.warm() calls it on the main thread before the loader's
## thread derives props (MapOverlay.room_props(), through MapLayout.prepare_vertical()). The patterns that are constants
## are made at class load; the tables read from data/props/rules.json are made here, once, and load_rules() publishes
## `_loaded` only after them.
static func warm() -> void:
	load_rules()

## One rule made ready: patterns compiled, defaults filled in. Empty when it cannot be used,
## which is reported rather than silently ignored -- a broken pattern in an authored file
## is a mistake someone wants to hear about.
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
		# -1 any, 0 only unroofed, 1 only built or underground.
		"indoor": -1 if not source.has("indoor") else (1 if bool(source["indoor"]) else 0),
		"terrain": source.get("terrain", []),
		"loadflags": source.get("loadflags", []),
		"mobflags": source.get("mobflags", []),
		"unless": source.get("unless", []),
		"appearance": null,
		# Words in the room's name or description that veto the rule: a room under a bridge
		# describes the bridge without being one.
		"not": null,
		# Words the room's name or description must also hold for the rule to fire, whatever
		# else matched: a guild in an orc hold is dressed in the orcs' colours, a flag alone says
		# nothing of whose guild it is.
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

## Every kind a rule or an overlay may name, with how it is built and where it goes.
static func kinds() -> Dictionary:
	load_rules()
	return _kinds

## The compiled pattern rule `id` reads `source` ("description", "contents", "name") with; null where it has none.
static func rule_pattern(id: String, source: String) -> RegEx:
	load_rules()
	for rule: Dictionary in _rules:
		if str(rule["id"]) == id:
			return (rule["patterns"] as Dictionary).get(source) as RegEx
	return null

static func limits() -> Dictionary:
	load_rules()
	return _limits

## "tree:apple" names the kind "tree" in its "apple" appearance.
## A prop's name is `kind[:appearance][@side]`: what it is, how it looks, and, for a thing
## that is a way through, which side of the room it is the way through on. On any other kind the
## part after `@` is where in the room it stands, a side or a corner ("north", "southeast"), as the
## room's words put it (PropSlots.toward_slots(); written by tools/props_bake.py).
static func kind_of(name: String) -> String:
	return name.get_slice("@", 0).get_slice(":", 0)

static func appearance_of(name: String) -> String:
	var base: String = name.get_slice("@", 0)
	return base.get_slice(":", 1) if base.contains(":") else ""

static func side_of(name: String) -> String:
	return name.get_slice("@", 1) if name.contains("@") else ""

## Whether a prop of `kind` (its rules `spec`) the words put on side `toward` of room `id` is one that a room across or the
## side itself already stands as. An edge thing (a kind's `edge`: the side style it is, a palisade or a fence) stands once
## on a side two rooms share (the user, 2026-11-07: the same palisade comes in the room, between rooms or in the next
## room, "only place it once"): by the lower-numbered room where both rooms' words name it, and not where the side is
## drawn as that style already (MapPresentation.side_style()).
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

## Whether a wall the words put on side `side` of room `id` is the wall of a gem's own model standing in the cell across it (Outside the
## Walls of Fornost 116671's "ramparts" west: the town model is those walls, and a palisade run stood against it). A gem of parts keeps them.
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

## The names MapOverlay and the bake tool use: one string per prop.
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

## The props a room's own text and flags call for, in order of trust, each with the rule
## that produced it and the words it was read from.
##
## `tally`, where given, counts what became of the props whose place the words decide, by outcome: a doorway the words
## say leads somewhere (DOORWAY_KINDS) "doorway: on its side", "doorway: the exit's door draws it", "doorway: the opening
## draws it" (a kind that is no way through), "doorway: which way unclear" (left out); and "side: <side>" for a thing
## the words put at a side (PLACED_PATTERN). For the map-wide counts and the checks.
static func derive(catalogue: MapCatalogue, id: String, tally: Dictionary = {}) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	if not load_rules():
		return records
	var texts: Dictionary = room_texts(catalogue, id)
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	var loadflags: Array = catalogue.rooms[id]["fields"].get("loadflag", [])
	var mobflags: Array = catalogue.rooms[id]["fields"].get("mobflag", [])
	var counts: Dictionary[String, int] = {}
	# The kinds left out as a doorway something else draws (FIX.68): there, as far as a later rule's `unless` asks.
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
					# Something a mob holds is on the mob, not in the room.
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
			# A room's name is its mapper's summary, not a sentence that places anything.
			var where: Dictionary = {} if source == "name" else placing(text, found)
			matches.append([source, snippet(text, found), directions_near(text, found), where])
		if matches.is_empty():
			continue
		# The vetoes and the words a rule requires, asked only of a rule that matched: most rules
		# match nothing in most rooms, and a veto is a long pattern run over the whole description.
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
		# Each line of contents is one thing, so a rule that matched two lines fires twice;
		# a rule that matched the description fires once however often the word occurs.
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
				# A way through stands where the words put it, one per side named, and only
				# on a side the room actually has a way out on. Words that name no side, or
				# only sides with no exit, leave it standing free in the room as before.
				var spec: Dictionary = _kinds[kind]
				var sided: bool = bool(spec.get("sided", false))
				var where: Dictionary = firing[3] if firing.size() > 3 else {}
				var sides: Array[String] = []
				if sided:
					for side: String in firing[2]:
						if exits_towards(catalogue, id, side):
							sides.append(side)
				# A doorway the words say leads somewhere is the doorway of one way out (FIX.68): on that side, as its
				# way through, where nothing else draws it; never loose in the room.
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
				# Anything else stands where the words put it, a side named in its own clause (PropSlots.toward_slots()).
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
	# Later rules are the less trusted ones, so they are what a crowded room loses.
	if records.size() > cap:
		records.resize(cap)
	return records

## Which of a terrain's looks the room's own words call for, or -1 when they do not say.
##
## For a forest: the trees it names. A room that mentions pines is a conifer wood whatever
## its region's default is, and a room that mentions oaks and pines equally says nothing.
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
			# The name is the mapper's own summary of the room, and counts for more.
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
	if indoor == 0 and terrain in UNDER_ROOF:
		return false
	var terrains: Array = rule["terrain"]
	return terrains.is_empty() or terrain in terrains

## The room's text, lower-cased with whitespace collapsed, contents as one entry per line.
##
## MUME wraps its prose at eighty columns, so a "wooden\nchest" is one chest, and the
## patterns are written for single spaces.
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
		# Not read with Discovery mode on: the map's notes hold what mappers found -- "search exit",
		# "Hidden: bar of gold" -- which the room's own words do not say.
		"note": "" if catalogue.discovery.enabled else RoomWords.normalize(catalogue.field(id, "note")),
		"contents": contents,
	}

## The sides named in the same sentence as the matched words and within reach of them, in
## the order they appear, each once. A room's own sides only: a diagonal names none.
static func directions_near(text: String, found: RegExMatch) -> Array[String]:
	var from: int = maxi(0, found.get_start() - DIRECTION_REACH)
	var to: int = mini(text.length(), found.get_end() + DIRECTION_REACH)
	# Stay inside the sentence: a full stop between the words and the direction means the
	# direction belongs to the next thing described.
	var stop: int = text.rfind(".", found.get_start())
	if stop >= from:
		from = stop + 1
	stop = text.find(".", found.get_end())
	if stop >= 0 and stop < to:
		to = stop
	# Within the sentence, the clause: "a door fills a doorway to the west, while empty
	# archways lead east and south" puts the door west and the archways east and south. A
	# clause that names no side falls back to the sentence: "To the south, an archway".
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
	# Made here too: MapPresentation.named_opening() asks without derive() having run (a tool, a test; warm() in the game).
	var result: Array[String] = []
	for seen: RegExMatch in _direction.search_all(text):
		var side: String = seen.get_string(1)
		if not side in result:
			result.append(side)
	return result

## Where the words around a match put the thing it names, for derive(): `leads` whether they say it leads somewhere
## (LEADS_PATTERN after it, THROUGH_PATTERN before it), `scope` the words about it (its sentence, cut at the next thing the
## sentence goes on to) and `beyond` those after the leading verb, for doorway_side(); `side` the one compass side its
## own clause puts it at (PLACED_PATTERN), or "".
static func placing(text: String, found: RegExMatch) -> Dictionary:
	var start: int = found.get_start()
	var end: int = found.get_end()
	var from: int = text.rfind(".", start) + 1 if start > 0 else 0
	var to: int = text.find(".", end)
	if to < 0:
		to = text.length()
	var result: Dictionary = {"leads": false, "scope": "", "beyond": "", "side": ""}
	# The thing's own part of its sentence: from the last break before it to the first after it.
	var scope_from: int = from
	var scope_to: int = to
	for boundary: String in LEADS_BREAKS:
		var before: int = text.rfind(boundary, start)
		if before >= scope_from and before + boundary.length() <= start:
			scope_from = before + boundary.length()
		# "Arches which lead out of this place": after the doorway's words, "which" is the doorway's own.
		var after: int = text.find(boundary, end) if boundary != " which " else -1
		if after >= 0 and after < scope_to:
			scope_to = after
	var rest: String = text.substr(end, scope_to - end)
	var led: RegExMatch = (_patterns["leads"] as RegEx).search(rest)
	if led != null and led.get_start() <= LEADS_REACH:
		result["leads"] = true
		result["beyond"] = rest.substr(led.get_end())
	elif (_patterns["through"] as RegEx).search(text.substr(scope_from, start - scope_from)) != null:
		# "A path leads there through a wood-beamed archway in the hedge": what follows says where the archway is, not
		# which room it leads to.
		result["leads"] = true
	result["scope"] = text.substr(scope_from, scope_to - scope_from)
	# The clause, as directions_near() cuts it, for where a thing that is no way through stands.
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

## The side a doorway the words say leads somewhere is the way through on (FIX.68), from placing()'s `where`, or "" when
## the words and the room do not settle it:
##   - a side its words name ("leads to a bigger room due west"), when the room has a way out there;
##   - else the one way out whose room the words name ("leads into the kitchen", to a room called Kitchen);
##   - else the room's one way out on a side without a door.
## Only the four sides: a doorway is in a wall.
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

## Whether `words` hold a word of a room's name that says which room it is (four letters or more, not NAME_STOPWORDS).
static func names_room(words: String, name: String) -> bool:
	for word: String in RoomWords.normalize(name).replace("'", " ").replace(",", " ").replace("-", " ").split(" ", false):
		if word.length() >= 4 and not word in NAME_STOPWORDS and (" %s " % words.replace(",", " ")).contains(" %s " % word):
			return true
	return false

## Whether the room has a way out on that side that a player would see.
static func exits_towards(catalogue: MapCatalogue, id: String, side: String) -> bool:
	var exits: Dictionary = catalogue.rooms[id].get("exits", {})
	return exits.has(side) and MapPresentation.visible_exit(exits[side])

## The matched words with a little of what surrounds them: enough to see why a rule fired.
static func snippet(text: String, found: RegExMatch) -> String:
	var from: int = maxi(0, found.get_start() - CONTEXT)
	var to: int = mini(text.length(), found.get_end() + CONTEXT)
	var result: String = text.substr(from, to - from)
	if from > 0:
		result = "…" + result
	if to < text.length():
		result += "…"
	return result
