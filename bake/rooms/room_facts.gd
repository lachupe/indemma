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
	if MapPresentation.is_indoor(catalogue, overlay, room_id, layout):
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
	var rooms: int = catalogue.rooms.size()
	var held: Variant = catalogue.derived_get(CLIMBED, 0)
	var kept: Dictionary = held if held != null else {}
	var found: Dictionary = kept.get("found", {}) if int(kept.get("rooms", -1)) == rooms else {}
	if int(kept.get("rooms", -1)) != rooms:
		for id: String in catalogue.rooms:
			if catalogue.field(id, "terrain", "") != "FOREST":
				continue
			for target: String in ExitRule.of_room(catalogue.rooms, id, "up"):
				if catalogue.field(target, "terrain", "") == "FOREST":
					found[target] = true
		catalogue.derived_set(CLIMBED, 0, {"rooms": rooms, "found": found})
	if not found.has(room_id):
		return false
	var name: String = RoomWords.name_of(catalogue, room_id)
	if WordLists.rx("room_facts.LAND_RISE_NAME").search(name) != null or WordLists.rx("room_facts.NOT_UP_A_TREE").search(name) != null:
		return false
	return WordLists.rx("room_facts.FOREST_GROUND_NAME").search(name) == null or WordLists.rx("room_facts.ALOFT_NAME").search(name) != null


const ALONG_EPSILON: float = 0.0001

static func cut_points(cuts: Array[float], from: float, to: float, epsilon: float) -> Array[float]:
	var inside: Array[float] = []
	for at: float in cuts:
		if at > from + epsilon and at < to - epsilon:
			inside.append(at)
	inside.sort()
	var points: Array[float] = [from]
	for at: float in inside:
		if at - points.back() > epsilon:
			points.append(at)
	points.append(to)
	return points

static func land_cell(layout: MapLayout, room_id: String) -> bool:
	if not layout.rect_of(room_id).size.is_equal_approx(Vector2.ONE):
		return false
	var relief: float = ReliefScale.of(layout, room_id)
	return is_equal_approx(MapLayout.room_scale(layout, room_id), 1.0 if relief >= ReliefScale.HIGHEST - ReliefMaths.NONE_EPSILON else relief)

static func elsewhere_way(catalogue: MapCatalogue, neighbor: String, back: int, id: String, laid: MapLayout) -> bool:
	var way: Dictionary = catalogue.exits_of(neighbor).get(Grid.SIDES[back], {})
	if not MapPresentation.visible_exit(way) or id in way.get("outgoing", []):
		return false
	var across: Array = laid.beside(neighbor, back)
	return across.size() > 1 and (way.get("outgoing", []) as Array).any(func(target: Variant) -> bool: return str(target) in across)

static func climb_side(layout: MapLayout, id: String) -> int:
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return -1
	return int(climb_of(layout, id).get("side", -1))

static func climb_of(layout: MapLayout, id: String) -> Dictionary:
	var found: Array[Dictionary] = climbs_of(layout, id)
	return found[0] if not found.is_empty() else {}

static func climbs_of(layout: MapLayout, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return found
	for direction: String in ["up", "down"]:
		var way: Dictionary = LayoutLand.border_way(layout, id, direction)
		if bool(way.get("ledge", false)):
			found.append({"side": int(way["side"]), "to": str(way["to"]), "rise": float(way["rise"]),
				"run": float(way.get("run", 0.0)), "along": float(way.get("along", 0.0)), "flank": int(way.get("flank", -1)),
				"kind": str(way.get("kind", "path")), "by": str(way.get("by", "")), "why": str(way.get("why", "")),
				"lay": str(way.get("lay", "flank")), "lanes": int(way.get("lanes", 1))})
	return found

static func side_span(rect: Rect2, side: int) -> Vector2:
	return Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)

static func way_along(layout: MapLayout, room_id: String, side: int, targets: Array, partner: String = "",
		lists: Array = []) -> float:
	var span: Vector2 = side_span(layout.rect_of(room_id), side)
	var next: Array = lists[side] if lists.size() == 4 else layout.beside(room_id, side)
	var through: String = partner if partner in next else ""
	for target: Variant in targets:
		if through.is_empty() and str(target) in next:
			through = str(target)
	if not through.is_empty():
		var at: Vector2 = RectIndex.way_crossing(layout, room_id, through, lists)
		if not is_nan(at.x):
			return clampf(at.y if side % 2 == 0 else at.x, span.x, span.y)
	for target: Variant in targets:
		if RectIndex.stair_across(layout, room_id, str(target), side):
			var shared: Vector2 = RectIndex.overlap(layout, room_id, str(target), side)
			return clampf((shared.x + shared.y) * 0.5, span.x, span.y)
	var cells: Array[Vector3i] = layout.edge_cells(room_id, side)
	if cells.size() > 1:
		var cell: Vector3i = cells[clampi(RectIndex.way_cell(layout, room_id, side, targets), 0, cells.size() - 1)]
		return clampf(float(cell.y if side % 2 == 0 else cell.x), span.x, span.y)
	return (span.x + span.y) * 0.5

static func toward_at(layout: MapLayout, room_id: String, side: int, at: float) -> Vector3:
	var span: Vector2 = side_span(layout.rect_of(room_id), side)
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	if is_zero_approx(along):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0)

static func way_partner(catalogue: MapCatalogue, room_id: String, side: int, targets: Array, lists: Array = []) -> String:
	var next: Array = lists[side] if lists.size() == 4 else catalogue.layout.beside(room_id, side)
	for target: Variant in targets:
		if str(target) in next:
			return str(target)
	var back: String = Grid.SIDES[(side + 2) % 4]
	for other: Variant in next:
		if room_id in ((catalogue.exits_of(str(other)).get(back, {}) as Dictionary).get("outgoing", []) as Array):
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
	var exits: Dictionary = catalogue.exits_of(room_id)
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(room_id, side))
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		var targets: Array = (exits.get(Grid.SIDES[side], {}) as Dictionary).get("outgoing", [])
		var partner: String = way_partner(catalogue, room_id, side, targets, lists)
		var along: float = way_along(layout, room_id, side, targets, partner, lists)
		facts.append({"beside": lists[side], "lists": lists, "targets": targets, "partner": partner, "along": along,
			"toward": toward_at(layout, room_id, side, along)})
	return facts


const WORD_FAMILIES: Array[Array] = [
	["barred", "map_presentation.BARS_WAY_WORDS"],
	["cloth", "map_presentation.CLOTH_WAY_WORDS"],
	["rock", "map_presentation.SLAB_WAY_WORDS"],
]

static func words_look(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null) -> String:
	if portcullis_on(catalogue, overlay, id, side):
		return "barred"
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction)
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

static func door_hidden(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var direction: String = MapPresentation.SIDES[side]
	if MapPresentation.secret_door(catalogue.exits_of(id).get(direction, {})):
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	return not far.is_empty() and MapPresentation.secret_door(catalogue.exits_of(far).get(MapPresentation.opposite(direction), {}))

static func hidden_look(catalogue: MapCatalogue, id: String, side: int) -> String:
	if not door_hidden(catalogue, id, side):
		return ""
	var far: String = RoomWays.far_end(catalogue, id, MapPresentation.SIDES[side])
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
	if catalogue == null or overlay == null or side < 0 or side > 3 or not catalogue.rooms.has(id):
		return {}
	var direction: String = MapPresentation.SIDES[side]
	var found: Dictionary = overlay.opening_on(catalogue, id, direction)
	if not found.is_empty():
		return found
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if far.is_empty() or far == id or not catalogue.rooms.has(far):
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

static func portcullis_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if catalogue == null or overlay == null or side < 0 or side > 3 or not catalogue.rooms.has(id):
		return false
	var direction: String = MapPresentation.SIDES[side]
	if PropNames.kind_of(str(overlay.opening_on(catalogue, id, direction).get("prop", ""))) == "portcullis":
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	return not far.is_empty() and far != id and catalogue.rooms.has(far) \
		and PropNames.kind_of(str(overlay.opening_on(catalogue, far, MapPresentation.opposite(direction)).get("prop", ""))) == "portcullis"

static func arch_reading(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	if catalogue == null or side < 0 or side > 3 or not catalogue.rooms.has(id):
		return {}
	var arch_rx: RegEx = any_of(ARCH_WORDS)
	var ruin_rx: RegEx = any_of(RUIN_ARCH_WORDS)
	var wood_rx: RegEx = any_of(WOOD_ARCH_WORDS)
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var heard: Array[Array] = [[id, direction]]
	if not far.is_empty():
		heard.append([far, MapPresentation.opposite(direction)])
	var away: RegEx = catalogue.rule_settings.regex("opening_away")
	var distant: RegEx = catalogue.rule_settings.regex("opening_far")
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

static func side_runs(span: Vector2, others: Array) -> Array[Dictionary]:
	var at_rooms: Array[float] = []
	for entry: Array in others:
		var shared: Vector2 = entry[1]
		at_rooms.append(shared.x)
		at_rooms.append(shared.y)
	var cuts: Array[float] = cut_points(at_rooms, span.x, span.y, ALONG_EPSILON)
	var runs: Array[Dictionary] = []
	for k: int in range(cuts.size() - 1):
		var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
		var rooms: Array[String] = []
		for entry: Array in others:
			var shared: Vector2 = entry[1]
			if shared.x <= middle and middle <= shared.y:
				rooms.append(str(entry[0]))
		if not runs.is_empty() and runs.back()["rooms"] == rooms:
			runs.back()["to"] = cuts[k + 1]
		else:
			runs.append({"from": cuts[k], "to": cuts[k + 1], "rooms": rooms})
	return runs

static func side_runs_of(layout: MapLayout, id: String, side: int, beside: Array) -> Array[Dictionary]:
	var others: Array = []
	for other: Variant in beside:
		others.append([str(other), RectIndex.overlap(layout, id, str(other), side)])
	return side_runs(side_span(layout.rect_of(id), side), others)
