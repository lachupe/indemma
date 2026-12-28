class_name RoomFacts
extends RefCounted


static func stands_aloft(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, layout: MapLayout = null) -> bool:
	if not BuildClock.on:
		return _stands_aloft_body(catalogue, overlay, room_id, layout)
	var clock_at: int = BuildClock.enter()
	var result: bool = _stands_aloft_body(catalogue, overlay, room_id, layout)
	BuildClock.leave(&"RoomFacts.stands_aloft", clock_at)
	return result

static func _stands_aloft_body(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, layout: MapLayout = null) -> bool:
	if MapPresentation.is_indoor(catalogue, overlay, room_id, layout) and SkyRule.on(catalogue, overlay, layout).look_sky(room_id) != SkyRule.OPEN:
		return false
	for prop: String in overlay.room_props(catalogue, room_id):
		if MapOverlay.is_span(PropNames.kind_of(prop)):
			return false
	return up_a_tree(catalogue, overlay, room_id)

const CANOPY_NONE: StringName = &""
const CANOPY_BAKE: StringName = &"bake"
const CANOPY_FRAME: StringName = &"frame"

static func canopy_of(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, layout: MapLayout = null) -> StringName:
	var laid: MapLayout = layout if layout != null else catalogue.layout
	if not stands_aloft(catalogue, overlay, room_id, layout):
		return CANOPY_NONE
	return CANOPY_BAKE if laid.frame_of(room_id) == MapLayout.WORLD else CANOPY_FRAME

static func up_a_tree(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String) -> bool:
	var said: Variant = said_up_a_tree(overlay, room_id)
	if said != null:
		return bool(said)
	return climbed_into_tree(catalogue, room_id)

static func said_up_a_tree(overlay: MapOverlay, room_id: String) -> Variant:
	if overlay == null:
		return null
	var said: Variant = (overlay.rooms().get(room_id, {}) as Dictionary).get("up_a_tree", null)
	return said if said is bool else null

const CLIMBED: StringName = &"climbed"

static func climbed_into_tree(catalogue: MapCatalogue, room_id: String) -> bool:
	var rooms: int = catalogue.room_table.size()
	var held: Variant = catalogue.derived_get(CLIMBED, 0)
	var kept: Dictionary = held if held != null else {}
	var found: Dictionary = kept.get("found", {}) if int(kept.get("rooms", -1)) == rooms else {}
	if int(kept.get("rooms", -1)) != rooms:
		for id: String in catalogue.room_table.ids():
			if catalogue.field(id, "terrain", "") != "FOREST":
				continue
			for target: String in catalogue.room_table.leads(id, "up"):
				if catalogue.field(target, "terrain", "") == "FOREST":
					found[target] = true
		catalogue.derived_set(CLIMBED, 0, {"rooms": rooms, "found": found})
	if not found.has(room_id):
		return false
	var name: String = RoomWords.name_of(catalogue, room_id)
	if WordLists.rx("room_facts.LAND_RISE_NAME").search(name) != null or WordLists.rx("room_facts.NOT_UP_A_TREE").search(name) != null:
		return false
	return WordLists.rx("room_facts.FOREST_GROUND_NAME").search(name) == null or WordLists.rx("room_facts.ALOFT_NAME").search(name) != null


static func elsewhere_way(catalogue: MapCatalogue, neighbor: String, back: int, id: String, laid: MapLayout) -> bool:
	var way: Dictionary = catalogue.exits_of(neighbor).get(Grid.SIDES[back], {})
	if not MapPresentation.visible_exit(way) or id in catalogue.known_outgoing(neighbor, Grid.SIDES[back]):
		return false
	var across: Array = laid.beside(neighbor, back)
	return across.size() > 1 and catalogue.known_outgoing(neighbor, Grid.SIDES[back]).any(func(target: Variant) -> bool: return str(target) in across)

static func climb_side(layout: MapLayout, id: String) -> int:
	if layout == null or not LandRead.has_ledge(layout, id):
		return -1
	return int(climb_of(layout, id).get("side", -1))

static func climb_of(layout: MapLayout, id: String) -> Dictionary:
	var found: Array[Dictionary] = LandRead.climbs_of(layout, id)
	return found[0] if not found.is_empty() else {}

static func way_partner(catalogue: MapCatalogue, room_id: String, side: int, targets: Array, lists: Array = []) -> String:
	var next: Array = lists[side] if lists.size() == 4 else catalogue.layout.beside(room_id, side)
	for target: Variant in targets:
		if str(target) in next:
			return str(target)
	var back: String = Grid.SIDES[(side + 2) % 4]
	for other: Variant in next:
		if room_id in catalogue.known_outgoing(str(other), back):
			return str(other)
	return ""

static func side_facts(catalogue: MapCatalogue, room_id: String) -> Array[Dictionary]:
	if not BuildClock.on:
		return _side_facts_body(catalogue, room_id)
	var clock_at: int = BuildClock.enter()
	var result: Array[Dictionary] = _side_facts_body(catalogue, room_id)
	BuildClock.leave(&"RoomFacts.side_facts", clock_at)
	return result

static func _side_facts_body(catalogue: MapCatalogue, room_id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(room_id, side))
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		var targets: Array = catalogue.known_outgoing(room_id, Grid.SIDES[side])
		var partner: String = way_partner(catalogue, room_id, side, targets, lists)
		var along: float = RoomSpots.way_along(layout, room_id, side, targets, partner, lists)
		facts.append({"beside": lists[side], "lists": lists, "targets": targets, "partner": partner, "along": along,
			"toward": RoomSpots.toward_at(layout, room_id, side, along)})
	return facts


const WORD_FAMILIES: Array[Array] = [
	["barred", "map_presentation.BARS_WAY_WORDS"],
	["cloth", "map_presentation.CLOTH_WAY_WORDS"],
	["rock", "map_presentation.SLAB_WAY_WORDS"],
]

static func words_look(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null, all_known: bool = false) -> String:
	if portcullis_on(catalogue, overlay, id, side, all_known):
		return "barred"
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction, all_known)
	var heard: Array[Array] = [[id, direction]]
	if not far.is_empty():
		heard.append([far, MapPresentation.opposite(direction)])
	for family: Array in WORD_FAMILIES:
		var words: RegEx = WordLists.rx(str(family[1]))
		for room: Array in heard:
			var text: String = str(catalogue.field(str(room[0]), "description", "")).replace("\n", " ").to_lower()
			for found: RegExMatch in words.search_all(text):
				var named: Array[String] = MapPresentation.clause_sides(text, found)
				if named.size() == 1 and named[0] == str(room[1]):
					return str(family[0])
	return ""

static func door_hidden(catalogue: MapCatalogue, id: String, side: int, all_known: bool = false) -> bool:
	var direction: String = MapPresentation.SIDES[side]
	if MapPresentation.secret_door(RoomWays.exits_of(catalogue, id, all_known).get(direction, {})):
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction, all_known)
	return not far.is_empty() and MapPresentation.secret_door(RoomWays.exits_of(catalogue, far, all_known).get(MapPresentation.opposite(direction), {}))

static func hidden_look(catalogue: MapCatalogue, id: String, side: int, all_known: bool = false) -> String:
	if not door_hidden(catalogue, id, side, all_known):
		return ""
	var far: String = RoomWays.far_end(catalogue, id, MapPresentation.SIDES[side], all_known)
	for room: String in [id, far]:
		if not room.is_empty() and catalogue.field(room, "terrain", "") in ["TUNNEL", "CAVERN"]:
			return "rock"
	return ""


const ARCH_WORDS: Array[String] = ["archways?", "arched (?:[a-z-]+ ){0,2}(?:opening|doorway|entrance|entry|passage|portal|gate|exit|way)s?", "gateways?",
	"(?:an?|the) (?:[a-z-]+,? ){0,2}arch"]
const RUIN_ARCH_WORDS: Array[String] = ["ruined", "ruins?", "broken", "crumbl\\w+", "collapsed", "fallen", "shattered", "tumbled"]
const WOOD_ARCH_WORDS: Array[String] = ["wooden", "wood", "timber", "timbered", "oaken", "log"]

static func any_of(words: Array[String]) -> RegEx:
	return WordLists.compiled("\\b(?:" + "|".join(words) + ")\\b")

static func arch_word(catalogue: MapCatalogue, id: String, side: int) -> String:
	return str(arch_reading(catalogue, id, side).get("word", ""))

static func way_prop(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	if catalogue == null or overlay == null or side < 0 or side > 3 or not catalogue.room_table.has(id):
		return {}
	var direction: String = MapPresentation.SIDES[side]
	var found: Dictionary = overlay.opening_on(catalogue, id, direction)
	if not found.is_empty():
		return found
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if far.is_empty() or far == id or not catalogue.room_table.has(far):
		return {}
	return overlay.opening_on(catalogue, far, MapPresentation.opposite(direction))

static func way_reading(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	var said: Dictionary = arch_reading(catalogue, id, side)
	var prop: Dictionary = way_prop(catalogue, overlay, id, side)
	if prop.is_empty():
		return said
	if said.is_empty():
		said = {"word": "arch", "ruin": str(prop.get("state", "")) in ["ruined", "broken"],
			"wood": str(prop.get("material", "")) in ["timber", "living_wood"]}
	else:
		said = said.duplicate()
	if portcullis_on(catalogue, overlay, id, side):
		said["bars"] = true
	return said

static func portcullis_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, all_known: bool = false) -> bool:
	if catalogue == null or overlay == null or side < 0 or side > 3 or not catalogue.room_table.has(id):
		return false
	var direction: String = MapPresentation.SIDES[side]
	if PropNames.kind_of(str(overlay.opening_on(catalogue, id, direction).get("prop", ""))) == "portcullis":
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction, all_known)
	return not far.is_empty() and far != id and catalogue.room_table.has(far) \
		and PropNames.kind_of(str(overlay.opening_on(catalogue, far, MapPresentation.opposite(direction)).get("prop", ""))) == "portcullis"

static func arch_reading(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	if catalogue == null or side < 0 or side > 3 or not catalogue.room_table.has(id):
		return {}
	var arch_rx: RegEx = any_of(ARCH_WORDS)
	var ruin_rx: RegEx = any_of(RUIN_ARCH_WORDS)
	var wood_rx: RegEx = any_of(WOOD_ARCH_WORDS)
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var heard: Array[Array] = [[id, direction]]
	if not far.is_empty():
		heard.append([far, MapPresentation.opposite(direction)])
	var away: RegEx = RuleSettings.of_map(catalogue).regex("opening_away")
	var distant: RegEx = RuleSettings.of_map(catalogue).regex("opening_far")
	for room: Array in heard:
		var text: String = str(catalogue.field(str(room[0]), "description", "")).replace("\n", " ").to_lower()
		for found: RegExMatch in arch_rx.search_all(text):
			if away.search(text.substr(0, found.get_start())) != null:
				continue
			var bounds: Vector2i = MapPresentation.clause_of(text, found)
			var clause: String = text.substr(bounds.x, bounds.y - bounds.x)
			if distant.search(clause) != null:
				continue
			var named: Array[String] = MapPresentation.clause_sides(text, found)
			if named.size() == 1 and named[0] == str(room[1]):
				return {"word": "gateway" if found.get_string().contains("gateway") else "arch", "ruin": ruin_rx.search(clause) != null,
					"wood": wood_rx.search(clause) != null}
	return {}

static func side_runs_of(layout: MapLayout, id: String, side: int, beside: Array) -> Array[Dictionary]:
	var others: Array = []
	for other: Variant in beside:
		others.append([str(other), RectIndex.overlap(layout, id, str(other), side)])
	return RoomSpots.side_runs(RoomSpots.side_span(layout.rect_of(id), side), others)

static func side_records(catalogue: MapCatalogue, room_id: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var exits: Dictionary = catalogue.exits_of(room_id)
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(room_id, side))
	var found: Array = []
	var hidden: Array = []
	var secrets: Array = []
	for side: int in range(4):
		var entry: Variant = exits.get(Grid.SIDES[side], {})
		var targets: Array = catalogue.known_outgoing(room_id, Grid.SIDES[side])
		var own_secret: bool = entry is Dictionary and not (entry as Dictionary).is_empty() and MapPresentation.secret_door(entry)
		var back: String = Grid.SIDES[(side + 2) % 4]
		var depends: Array = [[room_id, Grid.SIDES[side]]] if own_secret else []
		var open_back: Array = []
		for other: Variant in lists[side]:
			var theirs: Variant = catalogue.exits_of(str(other)).get(back, {})
			if not room_id in catalogue.known_outgoing(str(other), back):
				continue
			if MapPresentation.secret_door(theirs):
				depends.append([str(other), back])
			else:
				open_back.append(str(other))
		var partner: String = way_partner(catalogue, room_id, side, targets, lists)
		var all: Dictionary = {"targets": targets, "partner": partner,
			"along": RoomSpots.way_along(layout, room_id, side, targets, partner, lists)}
		found.append(all)
		secrets.append(depends)
		if depends.is_empty():
			hidden.append(all)
			continue
		var shown: Array = [] if own_secret else targets
		var shut: String = ""
		for target: Variant in shown:
			if str(target) in lists[side]:
				shut = str(target)
				break
		if shut.is_empty() and not open_back.is_empty():
			shut = str(open_back[0])
		hidden.append({"targets": shown, "partner": shut, "along": RoomSpots.way_along(layout, room_id, side, shown, shut, lists)})
	return {"found": found, "hidden": hidden, "secrets": secrets}
