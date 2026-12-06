class_name OneWayKind
extends RefCounted


const KINDS: Array[String] = ["into-deathtrap", "reverse-unmapped", "random-or-special", "maze", "water-current",
	"trapdoor-or-chute", "slide-or-slope", "drop-or-ledge", "climb-one-side", "portal-or-magic", "guarded-or-door",
	"growth-closes-behind", "far-jump", "bent-way", "silent"]
const UNMARKED: Array[String] = ["maze", "random-or-special", "into-deathtrap", "reverse-unmapped"]
const WATERY: Array[String] = ["WATER", "RAPIDS", "UNDERWATER", "SHALLOW"]
const GROWN: Array[String] = ["FOREST", "BRUSH"]
const STRONG_SLIDE: Array[String] = ["slid", "slip", "slick", "scree", "slither", "loose", "shale", "tumbl", "chute"]
const RETURN_CAP: int = 60

static func of(catalogue: MapCatalogue, from: String, direction: String, to: String) -> Dictionary:
	var back: String = MapPresentation.opposite(direction)
	if not catalogue.rooms.has(from) or not catalogue.rooms.has(to) or from == to or back.is_empty() \
			or from in ExitRule.of_room(catalogue.rooms, to, back):
		return {"kind": ""}
	var settings: RuleSettings = RuleSettings.of_map(catalogue)
	var room_a: Dictionary = catalogue.rooms[from]
	var room_b: Dictionary = catalogue.rooms[to]
	var entry: Dictionary = (room_a["exits"] as Dictionary).get(direction, {})
	var flags: Array = entry.get("flags", [])
	var back_entry: Dictionary = (room_b["exits"] as Dictionary).get(back, {})
	var reverse: String = "none"
	if MapPresentation.visible_exit(back_entry):
		reverse = "unmapped" if ExitRule.of_room(catalogue.rooms, to, back).is_empty() else "elsewhere"
	var said: PackedStringArray = direction_sentences(MapCatalogue.first_field(room_a, "description"), direction)
	var cue: String = said[0].left(240) if not said.is_empty() else ""
	said.append(str(room_a.get("name", "")))
	var there: PackedStringArray = sentences(MapCatalogue.first_field(room_b, "description"))
	there.append(str(room_b.get("name", "")))
	var words_a: Dictionary = words_of(settings, said)
	var words_b: Dictionary = words_of(settings, there)
	var arrival: bool = settings.regex("oneway_arrival").search(RoomWords.normalize(MapCatalogue.first_field(room_b, "description"))) != null
	var at_a: Vector3i = catalogue.coordinate(from)
	var at_b: Vector3i = catalogue.coordinate(to)
	var off: Vector3i = at_b - at_a
	var jump: bool = maxi(absi(off.x), absi(off.y)) > 2 or absi(off.z) > 1
	var terrain_a: String = catalogue.field(from, "terrain", "")
	var terrain_b: String = catalogue.field(to, "terrain", "")
	var deathtrap: bool = MapPresentation.is_deathtrap(catalogue, to)
	var made: Array = _classify(catalogue, from, direction, flags, reverse, deathtrap, words_a, words_b, arrival, off.z, jump,
		terrain_a, terrain_b)
	return {"kind": made[0], "reason": made[1], "cue": cue, "words_from": words_a, "words_to": words_b, "reverse": reverse,
		"way_back": -1 if deathtrap else way_back(catalogue, to, from)}

static func marked(kind: String) -> bool:
	return not kind.is_empty() and not kind in UNMARKED

static func _classify(catalogue: MapCatalogue, from: String, direction: String, flags: Array, reverse: String, deathtrap: bool,
		wa: Dictionary, wb: Dictionary, arrival: bool, dz: int, jump: bool, terrain_a: String, terrain_b: String) -> Array:
	var down: bool = direction == "down" or dz < 0
	if deathtrap:
		return ["into-deathtrap", "B is a DEATHTRAP"]
	if reverse == "unmapped":
		return ["reverse-unmapped", "B has an exit back that nobody mapped"]
	if "RANDOM" in flags or "SPECIAL" in flags:
		return ["random-or-special", "RANDOM/SPECIAL flag"]
	if MazeRule.of(catalogue).is_maze(from):
		return ["maze", "A is a maze's room (MazeRule)"]
	var water: bool = terrain_a in WATERY or terrain_b in WATERY
	if "FLOW" in flags:
		return ["water-current", "FLOW flag"]
	if water and wa.has("water"):
		return ["water-current", "water terrain + current words"]
	if "RAPIDS" in [terrain_a, terrain_b]:
		return ["water-current", "RAPIDS terrain"]
	if wa.has("chute") and (down or wa.has("drop") or wa.has("slide")):
		return ["trapdoor-or-chute", "hole/trapdoor/chute words with a way down"]
	if wa.has("slide") and _strong_slide(wa["slide"]):
		return ["slide-or-slope", "slide/slippery/scree words"]
	if "FALL" in flags:
		return ["drop-or-ledge", "FALL flag"]
	if wa.has("drop") and (down or arrival):
		return ["drop-or-ledge", "drop/ledge words going down"]
	if "CLIMB" in flags:
		return ["climb-one-side", "CLIMB flag, no climb back"]
	if wa.has("slide") and down:
		return ["slide-or-slope", "weak: slope/steep words going down"]
	if wa.has("magic") or (jump and wb.has("magic")):
		return ["portal-or-magic", "magic/portal words"]
	if "GUARDED" in flags or wa.has("guard"):
		return ["guarded-or-door", "GUARDED flag or one-way words"]
	if "DOOR" in flags:
		return ["guarded-or-door", "a door on one side only"]
	if wa.has("drop"):
		return ["drop-or-ledge", "drop/ledge words (no height)"]
	if (wa.has("growth") or wb.has("growth")) and terrain_b in GROWN:
		return ["growth-closes-behind", "dense growth words into a wood or brush (the user: bushes that close behind you)"]
	if jump:
		return ["far-jump", "B is not beside A on the grid, nothing says why"]
	if reverse == "elsewhere":
		return ["bent-way", "B's way back leads to another room"]
	return ["silent", "nothing in flags or words"]

static func _strong_slide(found: Array) -> bool:
	for word: Variant in found:
		for start: String in STRONG_SLIDE:
			if str(word).begins_with(start):
				return true
	return false

static func words_of(settings: RuleSettings, said: PackedStringArray) -> Dictionary:
	var found: Dictionary = {}
	for kind: String in ["water", "chute", "slide", "drop", "magic", "guard", "growth"]:
		var pattern: RegEx = settings.regex("oneway_" + kind)
		var hits: Dictionary[String, bool] = {}
		for sentence: String in said:
			for hit: RegExMatch in pattern.search_all(RoomWords.normalize(sentence)):
				hits[hit.get_string().to_lower()] = true
		if not hits.is_empty():
			var listed: Array = hits.keys()
			listed.sort()
			found[kind] = listed
	return found

static func sentences(text: String) -> PackedStringArray:
	var spaced: String = WordLists.rx("one_way_kind.WHITESPACE").sub(text, " ", true).strip_edges()
	var cut: String = WordLists.rx("one_way_kind.SENTENCE_END").sub(spaced, "\n", true)
	var found: PackedStringArray = []
	for part: String in cut.split("\n", false):
		if not part.strip_edges().is_empty():
			found.append(part.strip_edges())
	return found

static func direction_sentences(text: String, direction: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var named: RegEx = null
	match direction:
		"north": named = WordLists.rx("one_way_kind.DIR_NORTH")
		"south": named = WordLists.rx("one_way_kind.DIR_SOUTH")
		"east": named = WordLists.rx("one_way_kind.DIR_EAST")
		"west": named = WordLists.rx("one_way_kind.DIR_WEST")
		"up": named = WordLists.rx("one_way_kind.DIR_UP")
		"down": named = WordLists.rx("one_way_kind.DIR_DOWN")
	if named == null:
		return found
	for sentence: String in sentences(text):
		if named.search(RoomWords.normalize(sentence)) != null:
			found.append(sentence)
	return found

static func way_back(catalogue: MapCatalogue, start: String, goal: String) -> int:
	if start == goal:
		return 0
	var seen: Dictionary[String, bool] = {start: true}
	var frontier: Array[String] = [start]
	for depth: int in range(1, RETURN_CAP + 1):
		var next: Array[String] = []
		for id: String in frontier:
			for direction: Variant in catalogue.rooms[id]["exits"]:
				for to: String in ExitRule.of_room(catalogue.rooms, id, str(direction)):
					if to == goal:
						return depth
					if not seen.has(to) and not MapPresentation.is_deathtrap(catalogue, to):
						seen[to] = true
						next.append(to)
		if next.is_empty():
			return -1
		frontier = next
	return -1
