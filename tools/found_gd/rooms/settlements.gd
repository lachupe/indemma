class_name Settlements
extends RefCounted


const PALISADE_RING_FAMILIES: Array[String] = ["patch", "enclosed"]
const PALISADE_RING_MAX_ROOMS: int = 40
const PALISADE_RING_GATE: int = 3

static func palisaded_space(catalogue: MapCatalogue, _overlay: MapOverlay, laid: MapLayout, space: StringName) -> bool:
	var record: Dictionary = laid.space(space)
	if not str(record.get("family", "")) in PALISADE_RING_FAMILIES:
		return false
	var members: Array = record.get("members", [])
	if members.is_empty() or members.size() > PALISADE_RING_MAX_ROOMS:
		return false
	var open_rooms: int = 0
	var named: int = 0
	var palisade := WordLists.rx("map_presentation.PALISADE_WORDS")
	for member: Variant in members:
		var room: String = str(member)
		if not catalogue.room_table.has(room):
			continue
		if not catalogue.field(room, "terrain", "") in ["INDOORS", "TUNNEL", "CAVERN"]:
			open_rooms += 1
		if palisade.search(MapPresentation.room_text(catalogue, room)) != null:
			named += 1
	if open_rooms < 2:
		return false
	if named >= 2:
		return true
	var front: String = str((record.get("front", {}) as Dictionary).get("room", ""))
	if catalogue.room_table.has(front) and palisade.search(MapPresentation.room_text(catalogue, front)) != null:
		return true
	for nested: Variant in record.get("claimed", []):
		if not nested in members and catalogue.room_table.has(str(nested)) and palisade.search(MapPresentation.room_text(catalogue, str(nested))) != null:
			return true
	return false

static func stands_on_ground(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.field(id, "terrain", "") in ["TUNNEL", "CAVERN"]:
		return false
	var vertical: bool = false
	for side: String in Grid.SIDES:
		if not catalogue.room_table.leads(id, side).is_empty():
			return true
	for way: String in ["up", "down"]:
		vertical = vertical or not catalogue.room_table.leads(id, way).is_empty()
	return not vertical

static func ring_inside(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, space: StringName, storey: int) -> Dictionary:
	if laid == null or SettleRead.palisade_footprint(laid, space) or not SettleRead.ring_on_footprint(laid, space) or not palisaded_space(catalogue, overlay, laid, space):
		return {}
	var held: Array = Array(SpaceRead.members_at(laid, space, storey))
	if not held.any(func(id: String) -> bool: return stands_on_ground(catalogue, id)):
		return {}
	var bounds := Rect2()
	var anchor: String = ""
	for id: String in held:
		anchor = id if anchor.is_empty() else anchor
		var rect: Rect2 = laid.rect_of(id)
		bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
	for cell: Vector3i in SpaceRead.footprints(laid, space):
		if cell.z == storey and bounds.size != Vector2.ZERO:
			bounds = bounds.merge(Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE))
	if bounds.size == Vector2.ZERO:
		return {}
	var front: Dictionary = laid.front_way(space)
	var side: int = Grid.SIDES.find(str(front.get("dir", "")))
	var into: String = str(front.get("to", ""))
	var gate: String = Grid.SIDES[(side + 2) % 4] if side >= 0 and laid.room_table.has(into) else ""
	return {"rect": bounds.grow(0.5), "gate": gate, "at": laid.rect_of(into).get_center() if not gate.is_empty() else Vector2.ZERO,
		"room": into if not gate.is_empty() else anchor}

static func ring_key(space: StringName, room: String, storey: int) -> String:
	return "ring:%s/%s#%d" % [str(space), room, storey]

static func palisade_ring(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	var laid: MapLayout = MapPresentation.on(catalogue, layout)
	var space: StringName = ring_space(catalogue, overlay, id, side, laid)
	return space != &"" and not SettleRead.ring_on_footprint(laid, space)

static func palisade_inner(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	var laid: MapLayout = MapPresentation.on(catalogue, layout)
	var space: StringName = ring_space(catalogue, overlay, id, side, laid)
	return space != &"" and SettleRead.ring_on_footprint(laid, space)

static func faces_ring(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout = null) -> bool:
	laid = MapPresentation.on(catalogue, laid)
	if side < 0 or laid == null or not catalogue.room_table.has(id) or laid.frame_of(id) != MapLayout.WORLD:
		return false
	var space: Variant = SpaceRead.footprints(laid, MapLayout.WORLD).get(laid.cell_of(id) + Grid.OFFSETS[side])
	return space != null and SettleRead.ring_on_footprint(laid, StringName(str(space))) \
		and palisaded_space(catalogue, overlay, laid, StringName(str(space)))

static func ring_prop(catalogue: MapCatalogue, overlay: MapOverlay, id: String, prop: String) -> bool:
	return prop.get_slice("@", 0) == "palisade" and faces_ring(catalogue, overlay, id, Grid.SIDES.find(prop.get_slice("@", 1)))

static func ring_space(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> StringName:
	if laid == null or catalogue == null or overlay == null:
		return &""
	var space: StringName = settlement_of(laid, id)
	if space == MapLayout.WORLD:
		return &""
	var frame: StringName = laid.frame_of(id)
	if frame != MapLayout.WORLD and frame != space:
		return &""
	var record: Dictionary = laid.space(space)
	if (record.get("members", []) as Array).size() > PALISADE_RING_MAX_ROOMS:
		return &""
	var claimed: Array = record.get("claimed", record.get("members", []))
	for other: String in laid.beside(id, side):
		if other in claimed:
			return &""
	return space if palisaded_space(catalogue, overlay, laid, space) else &""

static func palisade_gate(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null, all_known: bool = false) -> int:
	var across: String = MapPresentation.outdoor_edge(catalogue, overlay, id, side, layout, all_known)
	if across.is_empty() or not catalogue.room_table.has(across):
		var targets: Array = RoomWays.outgoing(catalogue, id, MapPresentation.SIDES[side], all_known)
		across = str(targets[0]) if not targets.is_empty() else ""
	if across.is_empty() or not catalogue.room_table.has(across):
		return 0
	if palisade_ring(catalogue, overlay, id, side, layout) or palisade_ring(catalogue, overlay, across, (side + 2) % 4, layout):
		return PALISADE_RING_GATE
	var town: String = id if MapPresentation.built_room(catalogue, overlay, id, layout) else across if MapPresentation.built_room(catalogue, overlay, across, layout) else ""
	if town.is_empty() or (MapPresentation.built_room(catalogue, overlay, id, layout) and MapPresentation.built_room(catalogue, overlay, across, layout)):
		return 0
	if catalogue.field(town, "terrain", "") != "CITY":
		return 0
	var palisade := WordLists.rx("map_presentation.PALISADE_WORDS")
	if palisade.search(MapPresentation.room_text(catalogue, id)) == null and palisade.search(MapPresentation.room_text(catalogue, across)) == null:
		return 0
	return 2 if WordLists.rx("map_presentation.GATE_NAME").search(catalogue.room_table.name_of(town)) != null else 1

const DUNLAND_HUT_MODEL: String = "res://assets/props/meshy-next/Dunland_Round_House.glb"
const DUNLAND_LODGE_MODEL: String = "res://assets/props/meshy-next/Dunland_Longhouse.glb"
const DUNLAND_HALL_MODEL: String = "res://assets/props/meshy-next/Dunland_Chiefs_Hall.glb"
static func dunland_hut(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> bool:
	if catalogue.field(room, "terrain", "") != "INDOORS" or catalogue.layout == null:
		return false
	var name: String = catalogue.room_table.name_of(room)
	if WordLists.rx("settlements.TENT").search(name) != null:
		return false
	var own: bool = PlacePeople.kit_culture(catalogue, room) == SettleRead.DUNLAND_CULTURE
	if own and WordLists.rx("settlements.DUNLAND_BUILDING").search(name) != null:
		return true
	var space: StringName = settlement_of(catalogue.layout, room)
	return space != MapLayout.WORLD and palisaded_space(catalogue, overlay, catalogue.layout, space) \
		and (own or settlement_culture(catalogue, overlay, space) == SettleRead.DUNLAND_CULTURE)

static func settlement_of(laid: MapLayout, room: String) -> StringName:
	var space: StringName = laid.space_of(room)
	while space != MapLayout.WORLD and not str(laid.family_of(space)) in PALISADE_RING_FAMILIES:
		space = laid.parent_of(space)
	return space

static func timber_village(catalogue: MapCatalogue, overlay: MapOverlay, id: String, _patch: Dictionary, laid: MapLayout) -> bool:
	var own: String = PlacePeople.read_culture(catalogue, id)
	if own.is_empty() and laid != null:
		var space: StringName = laid.space_of(id)
		if space != MapLayout.WORLD:
			own = Settlements.settlement_culture(catalogue, overlay, space)
	return own in MaterialRule.TIMBER_CULTURES

static func settlement_culture(catalogue: MapCatalogue, _overlay: MapOverlay, space: StringName) -> String:
	var read: Dictionary = {}
	var given: Dictionary = {}
	for member: Variant in catalogue.layout.space(space).get("members", []):
		if not catalogue.room_table.has(str(member)):
			continue
		var own: String = PlacePeople.read_culture(catalogue, str(member))
		var tally: Dictionary = read if not own.is_empty() else given
		var culture: String = PlacePeople.kit_culture(catalogue, str(member))
		if not culture.is_empty():
			tally[culture] = int(tally.get(culture, 0)) + 1
	var most: String = ""
	for culture: String in (read if not read.is_empty() else given):
		var tally: Dictionary = read if not read.is_empty() else given
		if most.is_empty() or int(tally[culture]) > int(tally[most]):
			most = culture
	return most

static func ring_gate(catalogue: MapCatalogue, space: StringName) -> String:
	var record: Dictionary = catalogue.layout.space(space)
	var rooms: Array = (record.get("members", []) as Array).duplicate()
	rooms.append(str(catalogue.layout.front_way(space).get("room", "")))
	for room: Variant in rooms:
		if catalogue.room_table.has(str(room)) and WordLists.rx("settlements.BRONZE_GATE").search(str(catalogue.field(str(room), "description", ""))) != null:
			return "bronze"
	return ""

static func hut_model(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array[String]) -> String:
	for room: String in rooms:
		if not catalogue.room_table.has(room) or not dunland_hut(catalogue, overlay, room):
			continue
		var name: String = catalogue.room_table.name_of(room)
		var path: String = DUNLAND_HALL_MODEL if WordLists.rx("settlements.DUNLAND_HALL").search(name) != null \
			else DUNLAND_LODGE_MODEL if WordLists.rx("settlements.DUNLAND_LODGE").search(name) != null else DUNLAND_HUT_MODEL
		return path if ResourceLoader.exists(path) else ""
	return ""

static func house_inside(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	return overlay != null and rooms.any(func(id: Variant) -> bool: return bool(overlay.resolve(catalogue, str(id)).get("house_inside", false)))

static func in_place_rooms(catalogue: MapCatalogue, overlay: MapOverlay, room: String, building: String) -> Array[String]:
	var found: Dictionary = {room: true}
	var queue: Array[String] = [room]
	while not queue.is_empty():
		var at: String = queue.pop_back()
		for direction: Variant in catalogue.room_table.exits(at):
			for next: String in catalogue.room_table.leads(at, str(direction)):
				if found.has(next):
					continue
				if str(TypedRead.dict(overlay.resolve(catalogue, next), "house_in_place").get("with", "")) == building:
					found[next] = true
					queue.append(next)
	var out: Array[String] = []
	for id: Variant in found:
		out.append(str(id))
	out.sort()
	return out

const SMIAL_REGIONS: Array[String] = ["shire"]
const SMALL_HOUSE: int = 3

static func is_home(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	if catalogue == null or overlay == null or rooms.is_empty():
		return false
	var home_words: RegEx = WordLists.rx("smial.HOME_WORDS")
	var named: bool = false
	for id: Variant in rooms:
		if catalogue.room_table.has(str(id)) and home_words.search(catalogue.room_table.name_of(str(id))) != null:
			named = true
	return named and not region_around(catalogue, overlay, rooms) in SMIAL_REGIONS

static func hobbit_house(catalogue: MapCatalogue, overlay: MapOverlay, icon: String, rooms: Array) -> bool:
	return icon in ["house", "hut"] and (is_smial(catalogue, overlay, rooms) or is_home(catalogue, overlay, rooms))

const HOUSE_PLANS: Array[String] = ["res://data/house_kit/plain/", "res://data/house_kit/hobbit/"]

static func is_house_plan(path: String) -> bool:
	return HOUSE_PLANS.any(func(folder: String) -> bool: return path.begins_with(folder))

static func named_a_built_house(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	return rooms.any(func(id: Variant) -> bool:
		return catalogue.room_table.has(str(id)) and is_house_plan(str(overlay.resolve(catalogue, str(id)).get("house_model", ""))))

static func is_smial(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	if catalogue == null or overlay == null or rooms.is_empty():
		return false
	if not region_around(catalogue, overlay, rooms) in SMIAL_REGIONS:
		return false
	var text: String = ""
	for id: Variant in rooms:
		if catalogue.room_table.has(str(id)):
			text += " " + MapPresentation.room_text(catalogue, str(id))
	var inn: bool = rooms.any(func(id: Variant) -> bool:
		return catalogue.room_table.has(str(id)) and WordLists.rx("smial.INN_WORDS").search(RoomWords.name_of(catalogue, str(id)).to_lower()) != null)
	var dug: String = WordLists.rx("smial.ROUND_WORDS").sub(text, "", true) if inn else text
	if WordLists.rx("smial.HOLE_WORDS").search(dug) != null:
		return true
	if WordLists.rx("smial.HOUSE_WORDS").search(text) != null or named_a_built_house(catalogue, overlay, rooms):
		return false
	return rooms.size() <= SMALL_HOUSE

const TOWN_WALLS: Array[String] = ["low_wall", "town_wall"]
const TOWN_WALL_EVIDENCE: String = "town_edge %s of its area (FIX.57)"

static func town_wall_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	if overlay == null or not catalogue.room_table.has(id):
		return ""
	var edge: String = overlay.town_edge(catalogue, id)
	if not edge in TOWN_WALLS:
		return ""
	return edge if bool(MapPresentation.local_boundary(catalogue, overlay, id, side).get("town_edge", false)) else ""

const REGION_STEPS: int = 6

static func region_around(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> String:
	return nearest_named(catalogue, rooms, func(room: String) -> String: return overlay.region_of(catalogue, room))

static func culture_around(catalogue: MapCatalogue, _overlay: MapOverlay, rooms: Array) -> String:
	return nearest_named(catalogue, rooms, func(room: String) -> String: return PlacePeople.kit_culture(catalogue, room))

static func nearest_named(catalogue: MapCatalogue, rooms: Array, reading: Callable) -> String:
	var seen: Dictionary[String, bool] = {}
	var ring: Array[String] = []
	for id: Variant in rooms:
		if catalogue.room_table.has(str(id)) and not seen.has(str(id)):
			seen[str(id)] = true
			ring.append(str(id))
	for step: int in range(REGION_STEPS + 1):
		var named: Dictionary[String, int] = {}
		for room: String in ring:
			var word: String = str(reading.call(room))
			if not word.is_empty():
				named[word] = named.get(word, 0) + 1
		if not named.is_empty():
			var best: String = ""
			for word: String in named:
				if best.is_empty() or named[word] > named[best]:
					best = word
			return best
		var next: Array[String] = []
		for room: String in ring:
			for direction: String in catalogue.exits_of(room):
				for target: String in catalogue.room_table.leads(room, direction):
					if not seen.has(target):
						seen[target] = true
						next.append(target)
		ring = next
		if ring.is_empty():
			break
	return ""


const TOWN_SIDE: Dictionary = {"CITY": "stone", "TUNNEL": "rock", "CAVERN": "rock"}

const OPEN_PLACE_NAMES: Array[String] = ["balcony", "terrace", "terrasse", "patio", "battlements", "battlement", "rampart", "ramparts",
	"rooftop", "rooftops", "roof", "roofs", "tower-roof", "top of", "atop", "platform", "veranda", "porch", "portico", "ledge", "garden",
	"gardens", "park", "lawn", "orchard", "grove", "beach", "overlook", "lookout", "look-out", "gazebo", "deck", "promenade", "pavilion"]

const ROOFLESS_BUILDING_NAMES: Array[String] = ["hut", "huts", "house", "houses", "home", "cottage", "cabin", "shack", "shed", "hovel", "barn",
	"stable", "stables", "storeroom", "store room", "storage", "building", "farmhouse", "watchtower", "watchroom", "watch room", "guardroom",
	"guard room", "tower", "shelter", "cellar", "quarters", "inn", "tavern", "shop", "chapel", "temple", "mill", "smithy", "workshop"]
const ROOFLESS_OPEN_NAMES: Array[String] = ["top", "under", "beneath", "below", "above", "before", "outside", "in front of", "yard", "courtyard",
	"path to", "path towards", "trail to", "trail towards", "lane to", "lane towards"]
const ENCLOSURE_NAMES: Array[String] = ["pen", "pens", "corral", "corrals", "stall", "stalls", "sty", "pigsty", "kennel", "kennels"]
const BESIDE_NAMES: Array[String] = ["by", "beside", "near", "behind", "path", "trail"]

static func roofless_building(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or not catalogue.room_table.has(id) or str(catalogue.field(id, "terrain", "")) != "INDOORS":
		return false
	var laid: MapLayout = MapPresentation.on(catalogue, layout)
	if (laid != null and laid.undrawn(id)) or MapPresentation.is_indoor(catalogue, overlay, id, layout) or RoomFacts.stands_aloft(catalogue, overlay, id, layout):
		return false
	var name: String = RoomWords.name_of(catalogue, id).to_lower()
	return (MapPresentation.names_word(name, ROOFLESS_BUILDING_NAMES) or enclosure_name(name)) and not MapPresentation.names_word(name, OPEN_PLACE_NAMES) \
		and not MapPresentation.names_word(name, ROOFLESS_OPEN_NAMES)

static func enclosure_name(name: String) -> bool:
	return MapPresentation.names_word(name, ENCLOSURE_NAMES) and not MapPresentation.names_word(name, BESIDE_NAMES) \
		and not MapPresentation.names_word(name, ROOFLESS_OPEN_NAMES)

static func ring_own_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	if walled_building(catalogue, overlay, id, layout):
		return "stone"
	if catalogue != null and catalogue.room_table.has(id) and enclosure_name(RoomWords.name_of(catalogue, id).to_lower()):
		return "fence"
	return ""

static func walled_building(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return MapPresentation.is_indoor(catalogue, overlay, id, layout) or roofless_building(catalogue, overlay, id, layout)

static func open_place(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or not catalogue.room_table.has(id) or catalogue.field(id, "terrain", "") != "CITY" \
			or MapPresentation.is_indoor(catalogue, overlay, id, layout):
		return false
	return MapPresentation.names_word(RoomWords.name_of(catalogue, id).to_lower(), OPEN_PLACE_NAMES)

static func town_open(catalogue: MapCatalogue, overlay: MapOverlay, id: String, laid: MapLayout) -> String:
	if not MapPresentation.waterfront(catalogue, overlay, id).is_empty():
		return "waterfront"
	if laid != null and laid.is_deck(id):
		return "bridge"
	for prop: String in overlay.room_props(catalogue, id):
		if MapOverlay.is_span(PropNames.kind_of(prop)):
			return "bridge"
	return ""

static func own_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, terrain: String, kind: String, laid: MapLayout) -> Dictionary:
	if kind == "none" and PlaceFloor.city_lawn(catalogue, id):
		return {"kind": "none", "open_by": "lawn"}
	if kind != "none" or not terrain in TOWN_SIDE:
		return {}
	var why: String = town_open(catalogue, overlay, id, laid)
	if not why.is_empty():
		return {"kind": "none", "open_by": why}
	return {"kind": str(TOWN_SIDE[terrain]), "town_side": terrain == "CITY"}

static func side_said(said: Dictionary, own: Dictionary, patch: Dictionary, side: int) -> Dictionary:
	if said["kind"] == "none" and own.has("open_by"):
		said["open_by"] = own["open_by"]
	elif said["kind"] == "stone" and bool(own.get("town_side", false)) \
			and not (patch.get("boundaries", {}) as Dictionary).has(MapPresentation.SIDES[side]):
		said["town_side"] = true
	return said

static func merge_side(result: Dictionary, other: Dictionary) -> void:
	var weak_ours: bool = bool(result.get("town_side", false))
	var weak_theirs: bool = bool(other.get("town_side", false))
	if weak_ours and not weak_theirs and other["kind"] != "none":
		result["kind"] = other["kind"]
		result.erase("town_side")
	elif weak_theirs and not weak_ours and result["kind"] != "none":
		pass
	elif int(MapPresentation.BOUNDARY_RANK[other["kind"]]) > int(MapPresentation.BOUNDARY_RANK[result["kind"]]):
		result["kind"] = other["kind"]
		if weak_theirs:
			result["town_side"] = true
	if other.has("open_by") and not result.has("open_by"):
		result["open_by"] = other["open_by"]

static func closed_or_why(result: Dictionary) -> Dictionary:
	if result["kind"] != "none" or bool(result["opening"]):
		result.erase("open_by")
	return result
