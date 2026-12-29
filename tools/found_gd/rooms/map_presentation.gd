class_name MapPresentation
extends RefCounted

const SIDES: Array[String] = ["west", "north", "east", "south"]
const OFFSETS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]
const BOUNDARY_RANK: Dictionary = {"none": 0, "fence": 1, "hedge": 2, "rock": 3, "stone": 4}
const LAID_STONE: Array[String] = ["flagstones", "cobbles", "tiles", "marble", "broken"]
const BARE_FLOORS: Array[String] = ["", "rock"]
const ROAD_WIDTH: Dictionary = {"trail": 1.6, "dirt": 3.6, "gravel": 2.8, "paved": 3.8}
const MapElevationScript = preload("res://tools/found_gd/ground/map_elevation.gd")

static func visible_exit(entry: Dictionary) -> bool:
	return ExitRule.exit_of(entry)

static func on(catalogue: MapCatalogue, layout: MapLayout) -> MapLayout:
	return layout if layout != null else catalogue.layout

static func is_indoor(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if not BuildClock.on:
		return _is_indoor_body(catalogue, overlay, id, layout)
	var clock_at: int = BuildClock.enter()
	var result: bool = _is_indoor_body(catalogue, overlay, id, layout)
	BuildClock.leave(&"MapPresentation.is_indoor", clock_at)
	return result

static func _is_indoor_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return SkyRule.on(catalogue, overlay, layout).indoor(id)

static func cave_masonry(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		layout: MapLayout = null) -> String:
	if in_rock(catalogue, overlay, id):
		return str(overlay.resolve(catalogue, id).get("masonry", WallKits.DEFAULT_FAMILY))
	if natural_city(catalogue, id):
		return WallKits.DEFAULT_FAMILY
	for neighbor: String in (across if across is Array else on(catalogue, layout).beside(id, side)):
		if in_rock(catalogue, overlay, neighbor):
			return str(overlay.resolve(catalogue, neighbor).get("masonry", WallKits.DEFAULT_FAMILY))
		if natural_city(catalogue, neighbor):
			return WallKits.DEFAULT_FAMILY
	return ""

static func in_rock(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if CaveRule.hollow_room(catalogue, overlay, id):
		return true
	var entry: Variant = overlay.rooms().get(id)
	return entry is Dictionary and (str((entry as Dictionary).get("masonry", "")) in ["natural", "hewn"] or catalogue.field(id, "terrain", "") == "INDOORS" and (entry as Dictionary).get("materials") is Dictionary and str(((entry as Dictionary)["materials"] as Dictionary).get("family", "")) == "natural")

static func local_boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, ignore_exit: bool = false,
		layout: MapLayout = null, looked: bool = true) -> Dictionary:
	var laid: MapLayout = on(catalogue, layout)
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var entry: Dictionary = {} if ignore_exit else catalogue.exits_of(id).get(SIDES[side], {})
	var leads: Array[String] = []
	if not ignore_exit:
		leads = catalogue.known_outgoing(id, SIDES[side])
	if not ignore_exit and not entry.is_empty():
		entry = LegendHomeWay.back_door(catalogue, id, side, entry, laid)
	var inlaid: bool = not ignore_exit and inlaid_door(patch, side)
	if not ignore_exit and not visible_exit(entry) and catalogue.room_table.has(id) and inlaid:
		entry = catalogue.room_table.exit_of(id, SIDES[side])
		leads = catalogue.room_table.outgoing(id, SIDES[side])
	var side_door: Dictionary = laid.side_door(id, side)
	var home: StringName = laid.door_only(id, side) if visible_exit(entry) else &""
	if inlaid:
		pass
	elif home.is_empty() and visible_exit(entry) and (not SpaceRead.inner_footprint(laid, id, side).is_empty() or bool(side_door.get("inside", false))):
		entry = {}
	elif home.is_empty() and visible_exit(entry) and (not SpaceNesting.outer_portal(laid, id, side).is_empty() or not side_door.is_empty()):
		return {"kind": str(patch.get("boundaries", {}).get(SIDES[side], "none")), "opening": true, "door": false}
	elif home.is_empty() and visible_exit(entry) and not leads.is_empty() and leads.all(
			func(target: String) -> bool: return small_building_across(catalogue, overlay, id, target, laid)):
		return {"kind": str(patch.get("boundaries", {}).get(SIDES[side], "none")), "opening": true, "door": false}
	var doorway_home: bool = not home.is_empty() and not "DOOR" in entry.get("flags", []) and LegendHomeWay.is_doorway(catalogue, id, side, home, laid)
	var opening: bool = visible_exit(entry)
	var door: bool = opening and ("DOOR" in entry.get("flags", []) or LegendHomeWay.is_door(catalogue, id, side))
	var terrain: String = PlaceFloor.water_terrain(catalogue, id, "FIELD")
	var kind: String = "none"
	var town_edge: bool = false
	var unstated: bool = false
	var own: Dictionary = {}
	if door:
		var made: String = LandAsk.door_look(catalogue, overlay, id, side, laid) if looked else ""
		if made == "ground":
			made = "rock" if terrain in ["HILLS", "MOUNTAINS"] else "growth"
		var roofed: bool = is_indoor(catalogue, overlay, id, laid) and not terrain in ["TUNNEL", "CAVERN"]
		kind = "hedge" if made in ["growth", "log"] and not is_indoor(catalogue, overlay, id, laid) \
			else "rock" if made == "rock" and not roofed else "fence" if made == "fence" else "stone"
	elif not opening and Settlements.walled_building(catalogue, overlay, id, laid):
		kind = "rock" if terrain in ["TUNNEL", "CAVERN"] else "stone"
	elif not opening:
		kind = "rock" if terrain == "CITY" and natural_city(catalogue, id) else SideWater.shore_kind(catalogue, laid, id, side, terrain)
		unstated = kind == "none"
		if terrain == "CITY":
			var edge: String = overlay.town_edge(catalogue, id)
			if not edge.is_empty() and outer_side(catalogue, overlay, id, side, laid):
				kind = TOWN_FENCE_KIND if edge == TOWN_FENCE else "stone" if edge in Settlements.TOWN_WALLS else edge
				town_edge = true
		own = Settlements.own_side(catalogue, overlay, id, terrain, kind, laid)
		kind = str(own.get("kind", kind))
		unstated = unstated and kind == "none"
		if terrain in Vocab.terrain("water") and not rocky_bank(catalogue, id):
			var across: Array = laid.beside(id, side)
			for neighbor: String in across:
				if not PlaceFloor.water_terrain(catalogue, neighbor) in WATERY and not rocky_bank(catalogue, neighbor):
					kind = "hedge"
			if across.is_empty() and laid.frame_of(id) == MapLayout.WORLD and LandAsk.land_at(laid, id, side, laid.cell_of(id) + OFFSETS[side]):
				kind = "hedge"
	if not opening and not is_indoor(catalogue, overlay, id, laid) and Settlements.palisade_inner(catalogue, overlay, id, side, laid):
		var kept: String = Settlements.ring_own_side(catalogue, overlay, id, laid)
		if kept.is_empty():
			return {"kind": "none", "opening": false, "door": false, "open_by": "palisade"}
		if kind == "none":
			kind = kept
			unstated = false
	elif not opening and Settlements.faces_ring(catalogue, overlay, id, side, laid):
		return {"kind": "none", "opening": false, "door": false, "open_by": "palisade"}
	if not home.is_empty() and (doorway_home or not is_indoor(catalogue, overlay, id, laid)) and not terrain in ["TUNNEL", "CAVERN"]:
		kind = "hedge" if str(laid.space(home).get("door_look", "")) == "garden" else "stone"
	kind = str(patch.get("boundaries", {}).get(SIDES[side], "fence" if kind == "stone" and not town_edge and not is_indoor(catalogue, overlay, id, laid) and Settlements.timber_village(catalogue, overlay, id, patch, laid) else kind))
	if side_kind(patch, side) == SEA_EDGE:
		return {"kind": kind, "opening": opening, "door": door, "sea": true}
	if side_kind(patch, side) == OPEN_WATER and not door:
		return {"kind": "none", "opening": opening, "door": door}
	if town_edge and not (patch.get("boundaries", {}) as Dictionary).has(SIDES[side]):
		return {"kind": kind, "opening": opening, "door": door, "town_edge": true}
	if doorway_home:
		return {"kind": kind, "opening": opening, "door": door, "named": true}
	if unstated and kind == "none":
		return Settlements.side_said({"kind": kind, "opening": opening, "door": door, "unstated": true}, own, patch, side)
	return Settlements.side_said({"kind": kind, "opening": opening, "door": door}, own, patch, side)

static func stated_leaf(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, leads: Array) -> String:
	if overlay == null or catalogue == null:
		return ""
	var own: String = str((overlay.resolve(catalogue, id).get("door_leaves", {}) as Dictionary).get(SIDES[side], ""))
	if not own.is_empty():
		return own
	for other: Variant in leads:
		if catalogue.room_table.has(str(other)):
			var theirs: String = str((overlay.resolve(catalogue, str(other)).get("door_leaves", {}) as Dictionary).get(SIDES[(side + 2) % 4], ""))
			if not theirs.is_empty():
				return theirs
	return ""

static func leaf_name(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary) -> String:
	var stated: String = stated_leaf(catalogue, overlay, id, side, entry.get("leads", []))
	return stated if not stated.is_empty() else str(entry.get("door_name", ""))

static func outer_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> bool:
	var area: String = catalogue.field(id, "area", "")
	for other: String in laid.beside(id, side):
		if Settlement.town_room(catalogue, overlay, other, area, laid):
			return false
	return not Settlement.town_stacked(catalogue, overlay, id, side, area, laid)

static func stray_way(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		layout: MapLayout = null) -> bool:
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	if not visible_exit(entry) or "DOOR" in entry.get("flags", []):
		return false
	var targets: Array[String] = catalogue.known_outgoing(id, SIDES[side])
	if targets.is_empty():
		return false
	var drawn: Array[String] = []
	for neighbor: Variant in neighbours:
		var other: String = str(neighbor)
		if other in targets:
			return false
		if catalogue.drawn(other):
			drawn.append(other)
	if drawn.is_empty():
		return false
	var laid: MapLayout = on(catalogue, layout)
	if not SpaceNesting.outer_portal(laid, id, side).is_empty() or not SpaceRead.inner_footprint(laid, id, side).is_empty() \
			or not laid.side_door(id, side).is_empty() or not laid.door_only(id, side).is_empty() or laid.side_models_of(id).has(side):
		return false
	var town: bool = built_room(catalogue, overlay, id, laid)
	for other: String in drawn:
		var reverse: Dictionary = catalogue.exits_of(other).get(SIDES[(side + 2) % 4], {})
		if visible_exit(reverse) and id in catalogue.known_outgoing(other, SIDES[(side + 2) % 4]):
			return false
		town = town or built_room(catalogue, overlay, other, laid)
	return town

static func natural_city(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.field(id, "terrain", "") != "CITY":
		return false
	var name: String = catalogue.room_table.name_of(id)
	if WordLists.rx("map_presentation.NATURAL_CITY_NAME").search(name) == null:
		return false
	var words: String = str(catalogue.field(id, "description", ""))
	return WordLists.rx("map_presentation.NATURAL_CITY_WORDS").search(words) != null \
		and WordLists.rx("map_presentation.BUILT_CITY_WORDS").search(name + ". " + words) == null

static func river_bank(laid: MapLayout, id: String, side: int) -> String:
	return LandAsk.bank(laid, id, side)

static func walled_in(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return catalogue.field(id, "terrain", "") in ["TUNNEL", "CAVERN"] or is_indoor(catalogue, overlay, id, layout)

static func built_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return catalogue.field(id, "terrain", "") in ["CITY", "INDOORS"] or is_indoor(catalogue, overlay, id, layout)


static func rocky_bank(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.ROCKY_BANK").search(room_text(catalogue, id)) != null

static func boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		own_way: bool = true, layout: MapLayout = null) -> Dictionary:
	return _boundary_clocked(catalogue, overlay, id, side, across, own_way, layout, true)

static func boundary_closed(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		own_way: bool = true, layout: MapLayout = null) -> bool:
	return str(_boundary_clocked(catalogue, overlay, id, side, across, own_way, layout, false).get("kind", "none")) != "none"

static func _boundary_clocked(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant,
		own_way: bool, layout: MapLayout, looked: bool) -> Dictionary:
	if not BuildClock.on:
		return _boundary_body(catalogue, overlay, id, side, across, own_way, layout, looked)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _boundary_body(catalogue, overlay, id, side, across, own_way, layout, looked)
	BuildClock.leave(&"MapPresentation.boundary", clock_at)
	return result

static func _boundary_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		own_way: bool = true, layout: MapLayout = null, looked: bool = true) -> Dictionary:
	var laid: MapLayout = on(catalogue, layout)
	var neighbours: Array = across if across is Array else laid.beside(id, side)
	var result: Dictionary = local_boundary(catalogue, overlay, id, side,
		not own_way or stray_way(catalogue, overlay, id, side, neighbours, laid), laid, looked)
	var doorless: String = ""
	var sea_across: bool = false
	for neighbor: String in neighbours:
		if not catalogue.drawn(neighbor):
			continue
		if small_building_across(catalogue, overlay, id, neighbor, laid):
			continue
		var back: int = (side + 2) % 4
		var other: Dictionary = local_boundary(catalogue, overlay, neighbor, back,
			RoomFacts.elsewhere_way(catalogue, neighbor, back, id, laid) or stray_way(catalogue, overlay, neighbor, back, laid.beside(neighbor, back), laid), laid, looked)
		var reverse: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
		var connects: bool = id in catalogue.known_outgoing(neighbor, SIDES[(side + 2) % 4]) and visible_exit(reverse) \
			and not (not bool(result["opening"]) and water_one_way(catalogue, id, neighbor))
		result["opening"] = result["opening"] or connects
		result["door"] = result["door"] or (connects and other["door"])
		if result["opening"] and not result["door"]:
			var ours_explicit: Dictionary = overlay.resolve(catalogue, id).get("boundaries", {})
			var theirs_explicit: Dictionary = overlay.resolve(catalogue, neighbor).get("boundaries", {})
			result["kind"] = str(ours_explicit.get(SIDES[side], "none"))
			other["kind"] = str(theirs_explicit.get(SIDES[(side + 2) % 4], "none"))
			if doorless.is_empty():
				doorless = MapBuildings.doorless_wall(catalogue, overlay, id, neighbor, side, laid)
		if not bool(result["opening"]) and (natural_city(catalogue, id) or natural_city(catalogue, neighbor)):
			if not waterfront_deck(catalogue, overlay, neighbor, laid).is_empty() and other["kind"] == "stone":
				other["kind"] = "rock"
			if not waterfront_deck(catalogue, overlay, id, laid).is_empty() and result["kind"] == "stone":
				result["kind"] = "rock"
		Settlements.merge_side(result, other)
		result["unstated"] = bool(result.get("unstated", false)) and (other["kind"] != "none" or bool(other.get("unstated", false)))
		if bool(other.get("town_edge", false)):
			result["town_edge"] = true
		sea_across = sea_across or bool(other.get("sea", false))
	if not bool(result["opening"]) and not bool(result["door"]) and hand_none(catalogue, overlay, id, side, neighbours):
		result.merge({"kind": "none", "unstated": false, "open_by": "hand"}, true)
	if not bool(result["opening"]) and not bool(result["door"]) and result["kind"] == "rock" \
			and not river_bank(laid, id, side).is_empty() and not walled_in(catalogue, overlay, id, laid) \
			and not neighbours.any(func(n: Variant) -> bool: return walled_in(catalogue, overlay, str(n), laid)) \
			and not SideWater.words_over_bar(catalogue, overlay, laid, id, side, neighbours):
		result.merge({"kind": "none", "bank": river_bank(laid, id, side), "open_by": "bank"}, true)
	if bool(result["door"]) and not stated_boundary(catalogue, overlay, id, side, laid) and Settlements.palisade_gate(catalogue, overlay, id, side, laid) > 0:
		result["kind"] = "fence"
	if not doorless.is_empty() and result["kind"] == "none" and bool(result["opening"]) and not bool(result["door"]) \
			and not stated_boundary(catalogue, overlay, id, side, laid):
		result["kind"] = doorless
	result["mouth"] = bool(result["opening"]) and cave_mouth(catalogue, overlay, id, side, laid)
	if bool(result["door"]) and boulder_door(catalogue, overlay, id, side, neighbours) \
			and not stated_boundary(catalogue, overlay, id, side, laid):
		result["mouth"] = true
		result["kind"] = "rock"
	if result["mouth"] and result["kind"] == "none" and not stated_boundary(catalogue, overlay, id, side, laid):
		result["kind"] = "rock"
	if result["kind"] == "none" and bool(result["opening"]) and not bool(result["door"]) and not bool(result["mouth"]) \
			and not stated_boundary(catalogue, overlay, id, side, laid):
		var walled: String = named_wall(catalogue, overlay, id, side, neighbours, laid)
		if not walled.is_empty():
			result["kind"] = walled
			result["named"] = true
	if result["kind"] == "none" and bool(result["opening"]) and edge_of_space(catalogue, id, side, laid) \
			and not stated_boundary(catalogue, overlay, id, side, laid) and not open_space_edge(catalogue, overlay, id, laid):
		result["kind"] = stated_kind(catalogue, overlay, id, laid)
	var unstated: bool = result["kind"] == "none" and bool(result.get("unstated", false))
	result.erase("unstated")
	if (result["kind"] == "hedge" or unstated) and not result["opening"] and laid.has_elevation() and not bool(result.get("town_edge", false)) \
			and not overlay.resolve(catalogue, id).get("boundaries", {}).has(SIDES[side]):
		if LandAsk.face(id, side, raised_face.bind(catalogue, id, side, laid)):
			result["kind"] = "rock"
	if bool(result.get("sea", false)) or sea_across:
		result.erase("sea")
		if not bool(result["door"]):
			result.merge({"kind": "none", "sea": true, "open_by": "sea"}, true)
	return Settlements.closed_or_why(result)

static func raised_face(catalogue: MapCatalogue, id: String, side: int, laid: MapLayout) -> bool:
	var step: Dictionary = MapElevationScript.across(catalogue, id, side, laid)
	var higher: String = ""
	if bool(step.get("face", false)):
		higher = str(step["room"]) if float(step["rise"]) > 0.0 else id
	elif step.is_empty() and absf(laid.ground.raise_of(id)) > ElevationRead.SAME:
		higher = id
	return not higher.is_empty() and str(laid.elevation_record(higher).get("kind", "")) != "tree"

const SEA_EDGE: String = "sea_edge"
const OPEN_WATER: String = "open_water"
const DECK_FRONTS: Array[String] = ["pier", "jetty", "dock", "landing", "vessel"]
const VESSEL: String = "vessel"

static func water_one_way(catalogue: MapCatalogue, id: String, land: String) -> bool:
	return PlaceFloor.water_terrain(catalogue, id) in WATERY and not PlaceFloor.water_terrain(catalogue, land) in WATERY

static func water_bank_shown(catalogue: MapCatalogue, water: String, water_open: bool, land: String, land_open: bool) -> bool:
	return not water_open and land_open and water_one_way(catalogue, water, land)

static func small_building_across(catalogue: MapCatalogue, overlay: MapOverlay, id: String, other: String, laid: MapLayout) -> bool:
	if not catalogue.room_table.has(other) or built_room(catalogue, overlay, id, laid) or not built_room(catalogue, overlay, other, laid) or MapBuildings.encloses(catalogue, overlay, id, laid):
		return false
	return laid.scale_of(other) < laid.scale_of(id) - 0.001

static func sea_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	return side_kind(overlay.resolve(catalogue, id), side) == SEA_EDGE

static func sea_cliff(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var kinds: Variant = overlay.resolve(catalogue, id).get("side_kinds", {})
	if not kinds is Dictionary or not (kinds as Dictionary).get(SIDES[side]) is Dictionary:
		return false
	var entry: Dictionary = (kinds as Dictionary)[SIDES[side]]
	return str(entry.get("kind", "")) == SEA_EDGE and bool(entry.get("cliff", false))

static func seen_gate(patch: Dictionary, side: int) -> bool:
	var kinds: Variant = patch.get("side_kinds", {})
	if not kinds is Dictionary or not (kinds as Dictionary).get(SIDES[side]) is Dictionary:
		return false
	var entry: Dictionary = (kinds as Dictionary)[SIDES[side]]
	return bool(entry.get("gate", false)) and bool(entry.get("seen", false))

static func inlaid_door(patch: Dictionary, side: int) -> bool:
	var looks: Variant = patch.get("door_looks", {})
	return looks is Dictionary and str((looks as Dictionary).get(SIDES[side], "")) in OverlaySchema.INLAID_LOOKS

static func side_kind(patch: Dictionary, side: int) -> String:
	var kinds: Variant = patch.get("side_kinds", {})
	if not kinds is Dictionary or not (kinds as Dictionary).get(SIDES[side]) is Dictionary:
		return ""
	return str(((kinds as Dictionary)[SIDES[side]] as Dictionary).get("kind", ""))

const TOWN_FENCE: String = "fence"
const TOWN_FENCE_KIND: String = "hedge"
const TOWN_FENCE_EVIDENCE: String = "town_edge fence of its area (FIX.57)"

static func town_fence(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if overlay == null or not catalogue.room_table.has(id) or overlay.town_edge(catalogue, id) != TOWN_FENCE:
		return false
	return bool(local_boundary(catalogue, overlay, id, side).get("town_edge", false))

const WALL_TOP_WORDS: Array[String] = ["city wall", "town wall", "battlement", "battlements", "rampart", "ramparts",
	"parapet", "parapets", "wall walk", "wall-walk"]
const WALL_TOP_EVIDENCE: String = "a wall top: open town room over its town, its words name the wall (FIX.71)"

static func wall_top(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or overlay == null or not catalogue.room_table.has(id) or catalogue.field(id, "terrain", "") != "CITY":
		return false
	var text: String = room_text(catalogue, id).to_lower()
	if not names_word(text, WALL_TOP_WORDS):
		return false
	var laid: MapLayout = on(catalogue, layout)
	if laid == null or is_indoor(catalogue, overlay, id, laid) or MapBuildings.encloses(catalogue, overlay, id, laid):
		return false
	return not wall_top_under(catalogue, id, laid).is_empty()

static func parapet_make(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var culture: String = PlacePeople.kit_culture(catalogue, id)
	if culture.is_empty():
		var place: String = place_room(catalogue, overlay, id)
		culture = PlacePeople.kit_culture(catalogue, place) if not place.is_empty() else ""
	return "elven" if culture == "elven" else ""

const PLACE_STEPS: int = 6

static func place_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if overlay == null or not catalogue.room_table.has(id):
		return ""
	var seen: Dictionary = {id: true}
	var ring: Array[String] = [id]
	for step: int in range(PLACE_STEPS + 1):
		var next: Array[String] = []
		for room: String in ring:
			if not overlay.region_of(catalogue, room).is_empty():
				return room
			for direction: Variant in catalogue.room_table.exits(room).keys():
				for target: String in catalogue.room_table.leads(room, str(direction)):
					if not seen.has(target):
						seen[target] = true
						next.append(target)
		ring = next
	return ""

const EARTH_WALL_REGIONS: Array[String] = ["lorien"]
const EARTH_WALL_WORDS: Array[String] = ["wall", "walls", "bulwark", "bulwarks"]
const EARTH_WALL_EVIDENCE: String = "the top of a green earth wall: open town room of Lorien a storey up, its words name the wall"
static func earth_wall_top(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or overlay == null or not catalogue.room_table.has(id) or catalogue.field(id, "terrain", "") != "CITY":
		return false
	var laid: MapLayout = on(catalogue, layout)
	if laid == null:
		return false
	var height: float = laid.cell_of(id).z * Grid.LEVEL_HEIGHT + laid.ground.room_floor(id)
	if height <= 0.01 or height > Grid.LEVEL_HEIGHT + 0.01:
		return false
	if not names_word(room_text(catalogue, id).to_lower(), EARTH_WALL_WORDS):
		return false
	var place: String = place_room(catalogue, overlay, id)
	if place.is_empty() or not overlay.region_of(catalogue, place) in EARTH_WALL_REGIONS:
		return false
	return not is_indoor(catalogue, overlay, id, laid) and not MapBuildings.encloses(catalogue, overlay, id, laid)

const WATCH_WORDS: Array[String] = ["outlook", "lookout", "look-out", "watchtower", "watch-tower", "watch post", "watchpost"]
const WATCH_TIMBER: Array[String] = ["timber", "timbers", "log", "logs", "plank", "planks", "wooden", "boards", "thatch",
	"thatched", "poles", "posts", "hides"]
const WATCH_CLOSED: Array[String] = ["window", "windows", "crenellations", "crenellated", "battlement", "battlements",
	"stone walls", "walls of stone", "enclosed", "tree", "branches", "leaves", "crumbled"]
const ABOVE_BATTLEMENTS: String = "(?i)\\babove\\s+(?:the\\s+)?(?:\\w+\\s+)?battlements?\\b"
const WATCH_EVIDENCE: String = "an open timber watch platform: built room under the open sky, its words a timber lookout (the user, 98356, 2026-10-25)"
static func watch_platform(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or overlay == null or not catalogue.room_table.has(id) or catalogue.field(id, "terrain", "") != "INDOORS":
		return false
	var text: String = room_text(catalogue, id).to_lower()
	var closed_text: String = RegEx.create_from_string(ABOVE_BATTLEMENTS).sub(text, "", true)
	if not names_word(text, WATCH_WORDS) or not names_word(text, WATCH_TIMBER) or names_word(closed_text, WATCH_CLOSED):
		return false
	return SkyRule.on(catalogue, overlay).look_sky(id) == SkyRule.OPEN and not catalogue.layout.undrawn(id)

static func names_word(text: String, words: Array[String]) -> bool:
	for word: String in words:
		var at: int = text.find(word)
		while at >= 0:
			var end: int = at + word.length()
			var before: bool = at == 0 or not is_letter(text.unicode_at(at - 1))
			var after: bool = end >= text.length() or not is_letter(text.unicode_at(end))
			if before and after:
				return true
			at = text.find(word, at + 1)
	return false

static func is_letter(code: int) -> bool:
	return (code >= 97 and code <= 122) or (code >= 65 and code <= 90)

static func wall_top_under(catalogue: MapCatalogue, id: String, laid: MapLayout) -> Array[String]:
	var frame: StringName = laid.space_of(id)
	var cell: Vector3i = laid.cell_of(id)
	var rect: Rect2 = laid.rect_in(id, frame)
	var found: Array[String] = []
	for other: String in laid.taken_by(rect, frame, cell.z - 1):
		if catalogue.drawn(other):
			found.append(other)
	for other: String in laid.taken_by(rect, frame, cell.z, [id]):
		if catalogue.drawn(other) and laid.ground.room_floor(other) < laid.ground.room_floor(id) - 0.01:
			found.append(other)
	return found

const SIDE_STYLES: Array[String] = ["hedge", "bank", "brush", "thorns", "wood_edge", "fence", "scree", "crag", "ruin_wall",
	"cliff", "low_wall", "parapet", "earth_wall", "palisade", "town_wall"]
const SIDE_STYLE_KIND: Dictionary = {"hedge": "hedge", "bank": "hedge", "brush": "hedge", "thorns": "hedge",
	"wood_edge": "hedge", "fence": "hedge", "scree": "rock", "crag": "rock", "ruin_wall": "stone", "cliff": "rock",
	"low_wall": "stone", "parapet": "stone", "earth_wall": "stone", "palisade": "stone", "town_wall": "stone"}

static func side_style(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		kind: String) -> Dictionary:
	if not BuildClock.on:
		return _side_style_body(catalogue, overlay, id, side, neighbours, kind)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _side_style_body(catalogue, overlay, id, side, neighbours, kind)
	BuildClock.leave(&"MapPresentation.side_style", clock_at)
	return result

static func _side_style_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		kind: String) -> Dictionary:
	var best: Dictionary = {}
	var best_rank: int = -1
	var best_room: String = ""
	var pairs: Array = [[id, side]]
	for other: Variant in neighbours:
		if catalogue.room_table.has(str(other)):
			pairs.append([str(other), (side + 2) % 4])
	for pair: Array in pairs:
		var kinds: Variant = overlay.resolve(catalogue, str(pair[0])).get("side_kinds", {})
		if not kinds is Dictionary:
			continue
		var entry: Variant = (kinds as Dictionary).get(SIDES[int(pair[1])])
		if not entry is Dictionary:
			continue
		var style: String = str((entry as Dictionary).get("kind", ""))
		var drawn: String = str(SIDE_STYLE_KIND.get(style, ""))
		if drawn != kind and not (style == "ruin_wall" and kind == "rock"):
			continue
		var rank: int = SIDE_STYLES.find(style) * 2 + (1 if bool((entry as Dictionary).get("gate", false)) else 0)
		if rank > best_rank or (rank == best_rank and str(pair[0]) < best_room):
			best = entry
			best_rank = rank
			best_room = str(pair[0])
	if best.is_empty() and kind == TOWN_FENCE_KIND:
		for pair: Array in pairs:
			if town_fence(catalogue, overlay, str(pair[0]), int(pair[1])):
				return {"kind": "fence", "evidence": TOWN_FENCE_EVIDENCE}
	if best.is_empty() and kind == "stone":
		if wall_top(catalogue, overlay, id):
			return {"kind": "parapet", "make": parapet_make(catalogue, overlay, id), "evidence": WALL_TOP_EVIDENCE}
		if earth_wall_top(catalogue, overlay, id):
			return {"kind": "earth_wall", "evidence": EARTH_WALL_EVIDENCE}
		if watch_platform(catalogue, overlay, id):
			return {"kind": "parapet", "make": "timber", "evidence": WATCH_EVIDENCE}
		for pair: Array in pairs:
			var walled: String = Settlements.town_wall_kind(catalogue, overlay, str(pair[0]), int(pair[1]))
			if not walled.is_empty():
				return {"kind": walled, "evidence": Settlements.TOWN_WALL_EVIDENCE % walled}
	return best

static func waterfront(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var front: Variant = overlay.resolve(catalogue, id).get("waterfront", {})
	return front if front is Dictionary else {}

static func waterfront_deck(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Dictionary:
	var front: Dictionary = waterfront(catalogue, overlay, id)
	if not str(front.get("kind", "")) in DECK_FRONTS or catalogue.field(id, "terrain", "") == "UNDERWATER" \
			or is_indoor(catalogue, overlay, id, layout):
		return {}
	return front

static func deck_over_water(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var front: Dictionary = waterfront_deck(catalogue, overlay, id, layout)
	if not front.is_empty():
		return str(front.get("kind", ""))
	return "wharf" if wharf(catalogue, overlay, id, layout) else ""

static func wharf(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var front: Dictionary = waterfront(catalogue, overlay, id)
	return str(front.get("kind", "")) == "quay" and str(front.get("deck", "")) == "planks" \
		and not PlaceFloor.water_terrain(catalogue, id) in WATERY and not is_indoor(catalogue, overlay, id, layout)

static func inside_landing(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Dictionary:
	var front: Dictionary = waterfront(catalogue, overlay, id)
	if front.is_empty() or PlaceFloor.water_terrain(catalogue, id) in WATERY or not is_indoor(catalogue, overlay, id, layout):
		return {}
	var water: Array = front.get("water_sides", [])
	var side: int = -1
	for at: int in range(4):
		if not SIDES[at] in water:
			continue
		if side < 0:
			side = at
		for target: String in catalogue.room_table.leads(id, SIDES[at]):
			if PlaceFloor.water_terrain(catalogue, target) in WATERY:
				return {"side": at, "deck": str(front.get("deck", "planks"))}
	return {} if side < 0 else {"side": side, "deck": str(front.get("deck", "planks"))}

static func quay_sides(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Array[int]:
	var result: Array[int] = []
	var front: Dictionary = waterfront(catalogue, overlay, id)
	if str(front.get("kind", "")) != "quay" or PlaceFloor.water_terrain(catalogue, id) in WATERY or is_indoor(catalogue, overlay, id, layout):
		return result
	for side: int in range(4):
		if not SIDES[side] in front.get("water_sides", []):
			continue
		var edge: Dictionary = boundary(catalogue, overlay, id, side, null, true, layout)
		if str(edge["kind"]) == "none" and not bool(edge["opening"]):
			result.append(side)
	return result

static func boulder_door(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array) -> bool:
	if overlay == null:
		return false
	if envelope_door(catalogue, overlay, id, side) == "boulder":
		return true
	for other: Variant in neighbours:
		if catalogue.drawn(str(other)) and envelope_door(catalogue, overlay, str(other), (side + 2) % 4) == "boulder":
			return true
	return false

static func envelope_door(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var envelope: Variant = overlay.resolve(catalogue, id).get("envelope")
	if not envelope is Dictionary or not (envelope as Dictionary).get("sides") is Dictionary:
		return ""
	var entry: Variant = (envelope["sides"] as Dictionary).get(SIDES[side])
	return str((entry as Dictionary).get("door", "")) if entry is Dictionary else ""

static func named_wall(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		layout: MapLayout = null) -> String:
	var laid: MapLayout = on(catalogue, layout)
	var rooms: Array[String] = [id]
	var faces: Array[int] = [side]
	for neighbor: Variant in neighbours:
		var other: String = str(neighbor)
		if other == id or not catalogue.drawn(other):
			continue
		rooms.append(other)
		faces.append((side + 2) % 4)
	if SideWater.wet(catalogue, rooms):
		return ""
	var built: bool = false
	var inside: bool = false
	for room: String in rooms:
		inside = inside or is_indoor(catalogue, overlay, room, laid) or SkyRule.on(catalogue, overlay, laid).look_sky(room) != SkyRule.OPEN
		built = built or built_room(catalogue, overlay, room, laid)
	var kind: String = ""
	for i: int in range(rooms.size()):
		var named: String = named_opening(catalogue, rooms[i], faces[i], built or inside, inside)
		if named == CLOSED:
			named = stated_kind(catalogue, overlay, rooms[i], laid)
		if not named.is_empty() and (kind.is_empty() or int(BOUNDARY_RANK[named]) > int(BOUNDARY_RANK[kind])):
			kind = named
	return kind

const CLOSED: String = "closed"

static func named_opening(catalogue: MapCatalogue, id: String, side: int, built: bool = true, inside: bool = false) -> String:
	if not catalogue.room_table.has(id):
		return ""
	var text: String = room_text(catalogue, id)
	var settings: RuleSettings = RuleSettings.of_map(catalogue)
	for found: RegExMatch in settings.regex("gap_words").search_all(text):
		if only_side(clause_sides(text, found), side):
			var through: String = found.get_string(1)
			return "hedge" if through.begins_with("hedge") else CLOSED if through.begins_with("fence") else "stone"
	if not built:
		return ""
	var away: RegEx = settings.regex("opening_away")
	var far: RegEx = settings.regex("opening_far")
	for found: RegExMatch in settings.regex("opening_words").search_all(text):
		if away.search(text.substr(0, found.get_start())) != null:
			continue
		if inside and found.get_string() in ["gate", "gates"]:
			continue
		var bounds: Vector2i = clause_of(text, found)
		if far.search(text.substr(bounds.x, bounds.y - bounds.x)) != null:
			continue
		if only_side(clause_sides(text, found), side):
			return CLOSED
	return ""

static func clause_sides(text: String, found: RegExMatch) -> Array[String]:
	var bounds: Vector2i = clause_of(text, found)
	var offset: RegEx = WordLists.rx("map_presentation.SIDE_OFFSET")
	return RoomProps.directions_in(text.substr(bounds.x, bounds.y - bounds.x), offset)

static func clause_of(text: String, found: RegExMatch) -> Vector2i:
	var from: int = text.rfind(".", found.get_start()) + 1
	var to: int = text.find(".", found.get_end())
	if to < 0:
		to = text.length()
	for boundary: String in [", ", "; ", " while ", " whereas ", " but "]:
		var before: int = text.rfind(boundary, found.get_start())
		if before >= from and before + boundary.length() <= found.get_start():
			from = before + boundary.length()
		var after: int = text.find(boundary, found.get_end())
		if after >= 0 and after < to:
			to = after
	return Vector2i(from, to)

static func only_side(named: Array[String], side: int) -> bool:
	return named.size() == 1 and named[0] == SIDES[side]

static func cave_mouth(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, on_layout: MapLayout = null) -> bool:
	var layout: MapLayout = on(catalogue, on_layout)
	if not SpaceNesting.outer_portal(layout, id, side).is_empty() or not SpaceRead.inner_footprint(layout, id, side).is_empty() \
			or not layout.side_door(id, side).is_empty():
		return false
	var others: Array = across(catalogue, id, side, layout)
	var mine: bool = CaveRule.applies_to(catalogue.field(id, "terrain", ""))
	var caves: bool = mine
	for other: String in others:
		caves = caves or CaveRule.applies_to(catalogue.field(other, "terrain", ""))
	if not caves:
		return false
	var sky: String = SkyRule.on(catalogue, overlay, layout).look_sky(id)
	for other: String in others:
		var theirs: String = SkyRule.on(catalogue, overlay, layout).look_sky(other)
		if mine and sky == SkyRule.UNDERGROUND and theirs == SkyRule.OPEN:
			return true
		if sky == SkyRule.OPEN and theirs == SkyRule.UNDERGROUND \
				and CaveRule.applies_to(catalogue.field(other, "terrain", "")):
			return true
	return false

static func across(catalogue: MapCatalogue, id: String, side: int, on_layout: MapLayout = null) -> Array:
	var layout: MapLayout = on(catalogue, on_layout)
	var found: Array = layout.beside(id, side).duplicate()
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	var frame: StringName = layout.frame_of(id)
	if visible_exit(entry) and frame != MapLayout.WORLD:
		for target: String in catalogue.known_outgoing(id, SIDES[side]):
			if catalogue.room_table.has(target) and not target in found and encloses(layout, layout.frame_of(target), frame):
				found.append(target)
	return found

static func encloses(layout: MapLayout, outer: StringName, frame: StringName) -> bool:
	var up: StringName = frame
	for step: int in range(64):
		if up == MapLayout.WORLD:
			return false
		up = layout.parent_of(up)
		if up == outer:
			return true
	return false

static func edge_of_space(catalogue: MapCatalogue, id: String, side: int, on_layout: MapLayout = null) -> bool:
	var layout: MapLayout = on(catalogue, on_layout)
	if layout.space_of(id) == MapLayout.WORLD or not layout.beside(id, side).is_empty():
		return false
	return SpaceNesting.outer_portal(layout, id, side).is_empty() and SpaceRead.inner_footprint(layout, id, side).is_empty() \
		and layout.side_door(id, side).is_empty()

static func closed_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	return stated_kind(catalogue, overlay, id, layout) if Settlements.walled_building(catalogue, overlay, id, layout) else "none"

static func stated_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	if is_indoor(catalogue, overlay, id, layout):
		return "rock" if CaveRule.hollow_room(catalogue, overlay, id, layout) else "stone"
	return "stone" if terrain in ["CITY", "INDOORS"] else "rock" if terrain in Vocab.terrain("rock_look") else "hedge"

static func open_space_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var laid: MapLayout = on(catalogue, layout)
	if laid.realised(id):
		return false
	return not walled_in(catalogue, overlay, id, laid) and not built_room(catalogue, overlay, id, laid) \
		and catalogue.field(id, "terrain", "") != "UNDERWATER"

static func hand_none(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array) -> bool:
	var stated: Array[String] = []
	var ours: Dictionary = overlay.resolve(catalogue, id).get("boundaries", {})
	if ours.has(SIDES[side]):
		stated.append(str(ours[SIDES[side]]))
	for neighbor: Variant in neighbours:
		var theirs: Dictionary = overlay.resolve(catalogue, str(neighbor)).get("boundaries", {})
		if theirs.has(SIDES[(side + 2) % 4]):
			stated.append(str(theirs[SIDES[(side + 2) % 4]]))
	return not stated.is_empty() and stated.all(func(kind: String) -> bool: return kind == "none")

static func stated_boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	if (overlay.resolve(catalogue, id).get("boundaries", {}) as Dictionary).has(SIDES[side]):
		return true
	for neighbor: String in on(catalogue, layout).beside(id, side):
		if (overlay.resolve(catalogue, neighbor).get("boundaries", {}) as Dictionary).has(SIDES[(side + 2) % 4]):
			return true
	return false

static func stands_on_laid_stone(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var materials: Variant = overlay.resolve(catalogue, id).get("materials")
	return materials is Dictionary and str((materials as Dictionary).get("floor", "")) in LAID_STONE \
		and SkyRule.on(catalogue, overlay).look_sky(id) != SkyRule.OPEN

static func bare_rock_without_tracks(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var materials: Variant = overlay.resolve(catalogue, id).get("materials")
	var laid: String = str((materials as Dictionary).get("floor", "")) if materials is Dictionary else ""
	return laid in BARE_FLOORS and SkyRule.on(catalogue, overlay).look_sky(id) != SkyRule.OPEN \
		and WordLists.rx("map_presentation.CART_TRACK_WORDS").search(room_text(catalogue, id)) == null

static func way_style(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> String:
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var said: Variant = (patch.get("trodden", {}) as Dictionary).get(direction, patch.get("road_style"))
	if said != null:
		return str(said)
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	if terrain in ["CITY", "INDOORS"] or stands_on_laid_stone(catalogue, overlay, id):
		return "paved"
	if terrain in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"]:
		return "gravel"
	if terrain == "ROAD":
		return "trail" if bare_rock_without_tracks(catalogue, overlay, id) else "dirt"
	return "trail"

static func road(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, whole: bool = false) -> Dictionary:
	var entry: Dictionary = (catalogue.room_table.exits(id) if whole else catalogue.exits_of(id)).get(direction, {})
	if not visible_exit(entry): return {}
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var road_to_road: bool = false
	for target: String in (catalogue.room_table.outgoing(id, direction) if whole else catalogue.known_outgoing(id, direction)):
		if catalogue.room_table.has(target) and terrain == "ROAD" and catalogue.field(target, "terrain") == "ROAD":
			road_to_road = true
	if not road_to_road and not "ROAD" in entry["flags"] and not (overlay.resolve(catalogue, id).get("trodden", {}) as Dictionary).has(direction): return {}
	var style: String = way_style(catalogue, overlay, id, direction)
	return {"classification": "road" if terrain == "ROAD" else "trail", "style": style, "width": float(ROAD_WIDTH[style])}

static func roads(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if not BuildClock.on:
		return _roads_body(catalogue, overlay, id)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _roads_body(catalogue, overlay, id)
	BuildClock.leave(&"MapPresentation.roads", clock_at)
	return result

static func _roads_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var result: Dictionary = {}
	for side: int in range(4):
		var direction: String = SIDES[side]
		if way_unknown(catalogue, id, direction): continue
		var own: Dictionary = road(catalogue, overlay, id, direction)
		var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
		for neighbor: String in catalogue.layout.beside(id, side):
			var reverse: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
			if not ((neighbor in catalogue.known_outgoing(id, direction) and visible_exit(entry)) or (id in catalogue.known_outgoing(neighbor, SIDES[(side + 2) % 4]) and visible_exit(reverse))): continue
			var other: Dictionary = road(catalogue, overlay, neighbor, SIDES[(side + 2) % 4])
			if own.is_empty() and not other.is_empty(): own = other.duplicate()
			if not own.is_empty() and not other.is_empty():
				own["edge_width"] = (float(own["width"]) + float(other["width"])) / 2
				own["partner_style"] = other["style"]
		if not own.is_empty():
			if not own.has("edge_width"): own["edge_width"] = own["width"]
			if not own.has("partner_style"): own["partner_style"] = own["style"]
			result[direction] = own
	var arms: Dictionary = path_arms(catalogue, id)
	for direction: String in arms:
		var arm: Dictionary = arms[direction]
		if not result.has(direction):
			result[direction] = arm
		elif bool(arm["own"]):
			(result[direction] as Dictionary)["offset"] = arm["offset"]
	return result


static func path_arms(catalogue: MapCatalogue, id: String) -> Dictionary:
	var arms: Dictionary = {}
	var layout: MapLayout = catalogue.layout
	if layout == null or not layout.paths_drawn:
		return arms
	for record: PathRecord in layout.paths_touching(id):
		if record.river or record.kind == PathRecord.UNDER or record.crossings.is_empty():
			continue
		var crossings: Array[PathRecord.Crossing] = record.crossings
		if id == record.from and not way_unknown(catalogue, id, record.dir):
			add_path_arm(arms, layout, id, crossings[0].side, crossings[0], record, true)
		if not path_shown(catalogue, record):
			continue
		if id == record.to:
			var back: PathRecord = layout.path_of(id, Grid.SIDES[record.enter_side])
			add_path_arm(arms, layout, id, record.enter_side, crossings[crossings.size() - 1], record, back == record)
		if id == record.pivot:
			var at: Vector3i = layout.cell_of(id)
			for index: int in range(1, crossings.size()):
				var crossing: PathRecord.Crossing = crossings[index]
				if crossing.cell != Vector2i(at.x, at.y):
					continue
				var before: PathRecord.Crossing = crossings[index - 1]
				add_path_arm(arms, layout, id, (before.side + 2) % 4, before, record, false)
				add_path_arm(arms, layout, id, crossing.side, crossing, record, false)
	return arms

static func add_path_arm(arms: Dictionary, layout: MapLayout, id: String, side: int, crossing: PathRecord.Crossing,
		record: PathRecord, own: bool) -> void:
	if side < 0 or arms.has(SIDES[side]):
		return
	var arm: Dictionary = WayShape.trail()
	arm["edge_width"] = arm["width"]
	arm["partner_style"] = arm["style"]
	arm["offset"] = PathRecord.offset_on(layout, id, side, crossing, float(arm["width"]))
	arm["path"] = record.kind
	arm["own"] = own
	arms[SIDES[side]] = arm

static func path_shown(catalogue: MapCatalogue, record: PathRecord) -> bool:
	return not way_unknown(catalogue, record.from, record.dir)

static func path_rooms(layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	if layout == null or not layout.paths_drawn:
		return found
	for record: PathRecord in layout.paths_touching(id):
		for room: String in [record.from, record.to, record.pivot]:
			if not room.is_empty() and not room in found:
				found.append(room)
	return found

static func is_deathtrap(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.deathtrap(id)

static func way_unknown(catalogue: MapCatalogue, id: String, direction: String, all_known: bool = false) -> bool:
	return not all_known and catalogue.discovery != null and catalogue.discovery.way_unknown(catalogue, id, direction)

static func secret_door(entry: Dictionary) -> bool:
	if not BuildClock.on:
		return _secret_door_body(entry)
	var clock_at: int = BuildClock.enter()
	var result: bool = _secret_door_body(entry)
	BuildClock.leave(&"MapPresentation.secret_door", clock_at)
	return result

static func _secret_door_body(entry: Dictionary) -> bool:
	return "DOOR" in entry.get("flags", []) and "HIDDEN" in entry.get("door_flags", [])

static func opposite(direction: String) -> String:
	return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")

static func one_way(catalogue: MapCatalogue, id: String, direction: String, target: String) -> bool:
	return not id in catalogue.room_table.leads(target, opposite(direction))

static func back_unmapped(catalogue: MapCatalogue, direction: String, target: String) -> bool:
	var back: String = opposite(direction)
	if back.is_empty() or not catalogue.room_table.has(target):
		return false
	return visible_exit(catalogue.room_table.exit_of(target, back)) and catalogue.room_table.leads(target, back).is_empty()

static func says_one_way(catalogue: MapCatalogue, id: String, direction: String, target: String) -> bool:
	return one_way(catalogue, id, direction, target) and not back_unmapped(catalogue, direction, target) \
		and not shifting_exit(catalogue.room_table.exit_of(id, direction)) and not maze_room(catalogue, id)

static func ranked_targets(catalogue: MapCatalogue, id: String, direction: String) -> Array[String]:
	var ranked: Array[String] = catalogue.room_table.leads(id, direction)
	if ranked.size() < 2:
		return ranked
	var ranks: Dictionary[String, int] = {}
	for target: String in ranked:
		ranks[target] = target_rank(catalogue, id, direction, target)
	var order: Dictionary[String, int] = {}
	for index: int in range(ranked.size()):
		order[ranked[index]] = index
	ranked.sort_custom(func(a: String, b: String) -> bool:
		return ranks[a] > ranks[b] or (ranks[a] == ranks[b] and order[a] < order[b]))
	return ranked

static func target_rank(catalogue: MapCatalogue, id: String, direction: String, target: String) -> int:
	var rank: int = 0 if is_deathtrap(catalogue, target) else 4
	if not one_way(catalogue, id, direction, target):
		rank += 2
	var side: int = SIDES.find(direction)
	var layout: MapLayout = catalogue.layout
	if side >= 0:
		if RectIndex.adjacent(layout, id, target, side):
			rank += 1
	elif direction in ["up", "down"] and layout.frame_of(id) == layout.frame_of(target) \
			and layout.cell_of(target) - layout.cell_of(id) == Vector3i(0, 0, 1 if direction == "up" else -1):
		rank += 1
	return rank

static func step_target(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if way_unknown(catalogue, id, direction):
		return ""
	var ranked: Array[String] = ranked_targets(catalogue, id, direction)
	return ranked[0] if not ranked.is_empty() else ""

static func step_tied(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var ranked: Array[String] = ranked_targets(catalogue, id, direction)
	return ranked.size() > 1 and target_rank(catalogue, id, direction, ranked[0]) \
		== target_rank(catalogue, id, direction, ranked[1])

static func exit_manner(entry: Dictionary) -> String:
	var flags: Array = entry.get("flags", [])
	if not "EXIT" in flags:
		return ""
	var climb: bool = "CLIMB" in flags
	if "FALL" in flags:
		return "climb, may fall" if climb else "fall"
	if "DAMAGE" in flags:
		return "climb, hurts" if climb else "hurts"
	return "climb" if climb else ""

static func shifting_exit(entry: Dictionary) -> bool:
	var flags: Array = entry.get("flags", [])
	return "RANDOM" in flags or "SPECIAL" in flags

static func maze_room(catalogue: MapCatalogue, id: String) -> bool:
	return MazeRule.of(catalogue).is_maze(id)

static func mark_rooms(catalogue: MapCatalogue, id: String) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	if not catalogue.room_table.has(id):
		return found
	found[id] = true
	var layout: MapLayout = catalogue.layout
	for direction: String in catalogue.room_table.exits(id):
		for to: String in catalogue.room_table.leads(id, direction):
			found[to] = true
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			found[other] = true
	layout.build_incoming()
	for from: String in layout.frames.incoming.get(id, []):
		found[from] = true
	return found

static func rides_into_noride(catalogue: MapCatalogue, id: String, taken: String) -> bool:
	return catalogue.field(id, "ridable") == "RIDABLE" and catalogue.field(taken, "ridable") == "NOT_RIDABLE"

static func step_rise(catalogue: MapCatalogue, id: String, direction: String) -> float:
	var taken: String = step_target(catalogue, id, direction)
	if taken.is_empty() or not catalogue.room_table.has(taken):
		return 0.0
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var origin: Vector3i = layout.cell_of(id)
	return RectIndex.room_transform(layout, taken, frame, origin).origin.y - RectIndex.room_transform(layout, id, frame, origin).origin.y
const CLIMB_RISE: float = 0.75

static func climb_way(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if direction == "up" or direction == "down":
		return direction
	var rise: float = step_rise(catalogue, id, direction)
	return "up" if rise >= CLIMB_RISE else "down" if rise <= -CLIMB_RISE else ""

static func door_entry(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null, all_known: bool = false) -> Dictionary:
	if way_unknown(catalogue, id, SIDES[side], all_known):
		return {}
	var found: Dictionary = {}
	var leads: Array[String] = RoomWays.outgoing(catalogue, id, SIDES[side], all_known)
	var entry: Dictionary = RoomWays.exits_of(catalogue, id, all_known).get(SIDES[side], {})
	if visible_exit(entry) and ("DOOR" in entry.get("flags", []) or LegendHomeWay.is_door(catalogue, id, side)):
		found = named_door(catalogue, id, SIDES[side], entry, all_known)
	else:
		for neighbor: String in catalogue.layout.beside(id, side):
			var other: Dictionary = RoomWays.exits_of(catalogue, neighbor, all_known).get(SIDES[(side + 2) % 4], {})
			var theirs: Array[String] = RoomWays.outgoing(catalogue, neighbor, SIDES[(side + 2) % 4], all_known)
			if visible_exit(other) and id in theirs and "DOOR" in other.get("flags", []):
				found = named_door(catalogue, neighbor, SIDES[(side + 2) % 4], other, all_known).duplicate()
				leads = theirs
				found["said_by"] = [neighbor, SIDES[(side + 2) % 4]]
				break
	if found.is_empty():
		return found
	var copy: Dictionary = found.duplicate()
	copy["leads"] = leads
	copy["flags_both"] = side_door_flags(catalogue, id, side, all_known)
	copy["shown_face"] = one_sided_face(catalogue, id, side, overlay)
	return copy

static func side_door_flags(catalogue: MapCatalogue, id: String, side: int, all_known: bool = false) -> Array[String]:
	var flags: Array[String] = []
	var entries: Array[Dictionary] = [RoomWays.exits_of(catalogue, id, all_known).get(SIDES[side], {})]
	for neighbor: String in catalogue.layout.beside(id, side):
		var other: Dictionary = RoomWays.exits_of(catalogue, neighbor, all_known).get(SIDES[(side + 2) % 4], {})
		if id in RoomWays.outgoing(catalogue, neighbor, SIDES[(side + 2) % 4], all_known):
			entries.append(other)
	for entry: Dictionary in entries:
		if visible_exit(entry) and "DOOR" in entry.get("flags", []):
			for flag: Variant in entry.get("door_flags", []):
				if not str(flag) in flags:
					flags.append(str(flag))
	return flags

const SEAMLESS_DOOR: Array[String] = ["NO_BLOCK", "NO_BREAK", "NO_PICK"]

static func seamless_door(entry: Dictionary) -> bool:
	var flags: Array = entry.get("flags_both", entry.get("door_flags", []))
	for flag: String in SEAMLESS_DOOR:
		if not flag in flags:
			return false
	return true

static func delayed_door(entry: Dictionary) -> bool:
	return "DELAYED" in entry.get("flags_both", entry.get("door_flags", []))

static func concealed_exit(entry: Dictionary) -> bool:
	return visible_exit(entry) and "DOOR" in entry.get("flags", []) and "HIDDEN" in entry.get("door_flags", []) \
		and ExitRule.unlisted(entry.get("flags", []))

static func one_sided_face(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null) -> int:
	var mine: Dictionary = catalogue.room_table.exit_of(id, SIDES[side]) if catalogue.room_table.has(id) else {}
	for neighbor: String in catalogue.layout.beside(id, side):
		if not catalogue.room_table.has(neighbor):
			continue
		var theirs: Dictionary = catalogue.room_table.exit_of(neighbor, SIDES[(side + 2) % 4])
		var hidden_theirs: bool = "DOOR" in theirs.get("flags", []) and "HIDDEN" in theirs.get("door_flags", [])
		var hidden_mine: bool = "DOOR" in mine.get("flags", []) and "HIDDEN" in mine.get("door_flags", [])
		if not (concealed_exit(mine) and visible_exit(theirs) and not hidden_theirs) and not (concealed_exit(theirs) and visible_exit(mine) and not hidden_mine):
			continue
		if neighbor in catalogue.room_table.outgoing(id, SIDES[side]) and id in catalogue.room_table.outgoing(neighbor, SIDES[(side + 2) % 4]):
			return 2 if concealed_exit(mine) and not hidden_theirs else 1
	match hand_face_secret(catalogue, overlay, id, side):
		1:
			return 2
		-1:
			return 1
	return 0

static func hand_face_secret(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> int:
	if overlay == null or not catalogue.room_table.has(id) or side < 0 or side > 3:
		return 0
	if hand_one_sided(overlay.resolve(catalogue, id), side):
		return 1
	for neighbor: String in catalogue.layout.beside(id, side):
		if catalogue.room_table.has(neighbor) and hand_one_sided(overlay.resolve(catalogue, neighbor), (side + 2) % 4):
			return -1
	return 0

static func hand_one_sided(patch: Dictionary, side: int) -> bool:
	var doors: Variant = patch.get("one_sided_doors", {})
	return doors is Dictionary and (doors as Dictionary).has(SIDES[side])

static func climb_side(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	if visible_exit(entry) and "CLIMB" in entry.get("flags", []):
		return true
	for neighbor: String in catalogue.layout.beside(id, side):
		var other: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
		if visible_exit(other) and id in catalogue.known_outgoing(neighbor, SIDES[(side + 2) % 4]) and "CLIMB" in other.get("flags", []):
			return true
	return false

static func name_from(catalogue: MapCatalogue, id: String, direction: String, all_known: bool = false) -> Array:
	var entry: Dictionary = RoomWays.exits_of(catalogue, id, all_known).get(direction, {})
	if not str(entry.get("door_name", "")).is_empty():
		return []
	var back: String = opposite(direction)
	for target: String in RoomWays.outgoing(catalogue, id, direction, all_known):
		if not catalogue.room_table.has(target):
			continue
		var reverse: Dictionary = RoomWays.exits_of(catalogue, target, all_known).get(back, {})
		if id in RoomWays.outgoing(catalogue, target, back, all_known) and not str(reverse.get("door_name", "")).is_empty():
			return [target, back]
	return []

static func door_name(catalogue: MapCatalogue, id: String, direction: String, all_known: bool = false) -> String:
	var source: Array = name_from(catalogue, id, direction, all_known)
	if not source.is_empty():
		return str(RoomWays.exits_of(catalogue, str(source[0]), all_known)[source[1]]["door_name"])
	return str(RoomWays.exits_of(catalogue, id, all_known).get(direction, {}).get("door_name", ""))

static func door_family(name: String) -> String:
	if not BuildClock.on:
		return _door_family_body(name)
	var clock_at: int = BuildClock.enter()
	var result: String = _door_family_body(name)
	BuildClock.leave(&"MapPresentation.door_family", clock_at)
	return result

static func _door_family_body(name: String) -> String:
	if name.is_empty():
		return ""
	var lowered: String = name.to_lower()
	if WordLists.rx("map_presentation.MATERIAL_DOOR").search(lowered) != null:
		return ""
	if WordLists.rx("map_presentation.GROWTH_DOOR").search(lowered) != null:
		return "growth"
	if WordLists.rx("map_presentation.CLOTH_DOOR").search(lowered) != null:
		return "cloth"
	if WordLists.rx("map_presentation.FURNITURE_DOOR").search(lowered) != null:
		return "furniture"
	if WordLists.rx("map_presentation.ROCK_DOOR").search(lowered) != null:
		return "rock"
	if WordLists.rx("map_presentation.WALL_DOOR").search(lowered) != null:
		return "wall"
	return ""

static func material_door(name: String) -> bool:
	return not name.is_empty() and WordLists.rx("map_presentation.MATERIAL_DOOR").search(name.to_lower()) != null

static func stone_door(name: String) -> bool:
	return material_door(name) and WordLists.rx("map_presentation.STONE_DOOR").search(name.to_lower()) != null


static func door_wall(name: String) -> bool:
	return not name.is_empty() and WordLists.rx("map_presentation.WALL_DOOR").search(name.to_lower()) != null

static func door_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null,
		named: Variant = null, all_known: bool = false) -> String:
	var name: String = str(named) if named is String else door_name(catalogue, id, SIDES[side], all_known)
	var made: String = door_family(name)
	var across: String = outdoor_edge(catalogue, overlay, id, side, layout, all_known)
	var stated: String = str(stated_side(catalogue, overlay, "door_looks", id, side, across, ""))
	if not stated.is_empty():
		return "" if stated == "stone" else stated
	if Settlements.palisade_gate(catalogue, overlay, id, side, layout, all_known) > 0:
		return "fence"
	var built: bool = not across.is_empty() and (built_room(catalogue, overlay, id, layout) or built_room(catalogue, overlay, across, layout))
	if name.is_empty() and (across.is_empty() or built or RoomFacts.words_look(catalogue, id, side, overlay, all_known) == "barred"):
		var said_look: String = RoomFacts.words_look(catalogue, id, side, overlay, all_known)
		return said_look if not said_look.is_empty() else RoomFacts.hidden_look(catalogue, id, side, all_known)
	if across.is_empty() or built:
		return made
	var kitted: bool = not str(overlay.resolve(catalogue, id).get("wall_kit", "")).is_empty() \
		or not str(overlay.resolve(catalogue, across).get("wall_kit", "")).is_empty()
	var lowered: String = name.to_lower()
	if ground_door(lowered):
		return "ground"
	if made in ["growth", "rock"]:
		return made
	var sentences: PackedStringArray = way_sentences(catalogue, id, SIDES[side])
	sentences.append_array(way_sentences(catalogue, across, opposite(SIDES[side])))
	var said: String = " ".join(sentences).to_lower()
	var lands: Array[String] = [catalogue.field(id, "terrain", ""), catalogue.field(across, "terrain", "")]
	var built_in_kit: bool = kitted and WordLists.rx("map_presentation.FENCE_WORDS").search(lowered + " " + said) == null
	for word: String in BUILT_DOOR_WORDS:
		if lowered.contains(word):
			return built_look(lowered, said, lands, built_in_kit)
	if made in ["wall", "furniture", "cloth"]:
		return made
	if WordLists.rx("map_presentation.BUILT_WAY_WORDS").search(said) != null:
		return built_look(lowered, said, lands, built_in_kit)
	if kitted and lowered.is_empty():
		return ""
	if WordLists.rx("map_presentation.LOG_WAY_WORDS").search(said) != null:
		return "log"
	if WordLists.rx("map_presentation.GROWTH_DOOR").search(said) != null:
		return "growth"
	if WordLists.rx("map_presentation.ROCK_WAY_WORDS").search(said) != null:
		return "rock"
	if kitted:
		return ""
	if lands[0] in ["HILLS", "MOUNTAINS"] and lands[1] in ["HILLS", "MOUNTAINS"]:
		return "rock"
	return "growth"

static func stated_side(catalogue: MapCatalogue, overlay: MapOverlay, field: String, id: String, side: int, across: String,
		unsaid: Variant) -> Variant:
	for pair: Array in ([[id, side], [across, (side + 2) % 4]] if overlay != null else []):
		var said: Variant = {} if str(pair[0]).is_empty() else overlay.resolve(catalogue, pair[0]).get(field, {})
		if said is Dictionary and (said as Dictionary).has(SIDES[pair[1]]):
			return (said as Dictionary)[SIDES[pair[1]]]
	return unsaid


static func growth_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, name: String) -> Dictionary:
	var look: Dictionary = {"style": "thicket", "tall": 1.0, "thorny": false, "origin": "land", "evidence": ""}
	var lowered: String = name.to_lower()
	var said: Array[String] = []
	if not lowered.is_empty():
		look["origin"] = "name"
		said.append("the door's name \"%s\"" % name)
	if WordLists.rx("map_presentation.BRANCH_DOOR").search(lowered) != null:
		look["style"] = "branches"
	if WordLists.rx("map_presentation.GROWTH_THORN").search(lowered) != null:
		look["thorny"] = true
	var rooms: Array[String] = [id]
	if catalogue != null and catalogue.layout != null:
		for other: Variant in catalogue.layout.beside(id, side):
			rooms.append(str(other))
	rooms.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	var tall: RegEx = WordLists.rx("map_presentation.GROWTH_TALL_SAID")
	var thin: RegEx = WordLists.rx("map_presentation.GROWTH_THIN_SAID")
	var thorny: RegEx = WordLists.rx("map_presentation.GROWTH_THORN")
	for room: String in rooms:
		if catalogue == null or not catalogue.room_table.has(room):
			continue
		for sentence: String in str(catalogue.field(room, "description", "")).replace("\n", " ").split(".", false):
			var words: String = sentence.to_lower()
			if float(look["tall"]) == 1.0 and tall.search(words) != null:
				look["tall"] = 1.3
				said.append("%s's words \"%s\"" % [room, sentence.strip_edges()])
			elif float(look["tall"]) == 1.0 and thin.search(words) != null:
				look["tall"] = 0.8
				said.append("%s's words \"%s\"" % [room, sentence.strip_edges()])
			if not bool(look["thorny"]) and thorny.search(words) != null and WordLists.rx("map_presentation.GROWTH_STAND").search(words) != null:
				look["thorny"] = true
	if lowered.is_empty() and not said.is_empty():
		look["origin"] = "words"
	look["evidence"] = "; ".join(said)
	return look

static func built_look(name: String, said: String, lands: Array[String], kitted: bool = false) -> String:
	if "CITY" in lands or "INDOORS" in lands or kitted or stone_door(name):
		return ""
	if WordLists.rx("map_presentation.STONE_WAY_WORDS").search(name + " " + said) != null:
		return ""
	return "fence"


const GROUND_DOOR_WORDS: Array[String] = ["burrow", "hole", "den", "lair", "warren", "tunnel", "underhill", "hollow", "dirtclump"]

static func ground_door(name: String) -> bool:
	var lowered: String = name.to_lower()
	for word: String in GROUND_DOOR_WORDS:
		if lowered == word or (word.length() > 3 and lowered.contains(word)):
			return true
	return false
const BUILT_DOOR_WORDS: Array[String] = ["gate", "door", "portcullis", "fence", "palisade", "stockade", "plank", "board", "wicket", "stile", "grate", "bars", "lattice", "shutter"]

static func outdoor_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null, all_known: bool = false) -> String:
	var laid: MapLayout = on(catalogue, layout)
	if SkyRule.on(catalogue, overlay, laid).look_sky(id) != SkyRule.OPEN or is_indoor(catalogue, overlay, id, laid):
		return ""
	for neighbor: String in laid.beside(id, side):
		if not catalogue.room_table.has(neighbor):
			continue
		if not (neighbor in RoomWays.outgoing(catalogue, id, SIDES[side], all_known) or id in RoomWays.outgoing(catalogue, neighbor, SIDES[(side + 2) % 4], all_known)):
			continue
		if SkyRule.on(catalogue, overlay, laid).look_sky(neighbor) == SkyRule.OPEN and not is_indoor(catalogue, overlay, neighbor, laid):
			return neighbor
	return ""

static func way_sentences(catalogue: MapCatalogue, id: String, direction: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var text: String = catalogue.field(id, "description").replace("\n", " ")
	var way := WordLists.compiled("\\b" + direction + "(?:wards?|ern)?\\b|" + WordLists.pattern("map_presentation.WAY_WORDS"))
	for sentence: String in text.split(".", false):
		if way.search(sentence.to_lower()) != null:
			found.append(sentence)
	return found

static func door_faces(catalogue: MapCatalogue, id: String, side: int, name: String) -> int:
	var family: String = door_family(name)
	if not family in ["furniture", "cloth"]:
		return 3
	var found: RegExMatch = (WordLists.rx("map_presentation.FURNITURE_DOOR") if family == "furniture" else WordLists.rx("map_presentation.CLOTH_DOOR")).search(name.to_lower())
	var word: String = found.get_string().left(5) if found != null else ""
	if word.length() < 3:
		return 3
	var near: bool = room_text(catalogue, id).to_lower().contains(word)
	var far: bool = false
	for neighbor: String in catalogue.layout.beside(id, side):
		far = far or (catalogue.drawn(neighbor) and room_text(catalogue, neighbor).to_lower().contains(word))
	if near == far:
		return 3
	return 1 if near else 2

static func named_door(catalogue: MapCatalogue, id: String, direction: String, entry: Dictionary, all_known: bool = false) -> Dictionary:
	if entry.is_empty() or not str(entry.get("door_name", "")).is_empty():
		return entry
	var source: Array = name_from(catalogue, id, direction, all_known)
	if source.is_empty():
		return entry
	var copy: Dictionary = entry.duplicate()
	copy["door_name"] = str(RoomWays.exits_of(catalogue, str(source[0]), all_known)[source[1]]["door_name"])
	copy["name_from"] = source
	return copy

static func door_label(entry: Dictionary) -> String:
	var name: String = str(entry.get("door_name", ""))
	if name.is_empty() or not secret_door(entry):
		return name
	return "◇ " + name

static func biome_density(catalogue: MapCatalogue, id: String, terrain: String) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var count: int = 0
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if x == 0 and y == 0: continue
			for neighbor: String in layout.rooms_at(frame, cell + Vector3i(x, y, 0)):
				if catalogue.field(neighbor, "terrain") == terrain:
					count += 1
					break
	return count / 8.0

static func water_edges(catalogue: MapCatalogue, id: String, overlay: MapOverlay = null) -> Vector4:
	var result := Vector4.ZERO
	var wet: bool = overlay != null and (PlaceFloor.water_terrain(catalogue, id) in Vocab.terrain("water_still") or not waterfront_deck(catalogue, overlay, id).is_empty())
	for side: int in range(4):
		for neighbor: String in catalogue.layout.beside(id, side):
			if PlaceFloor.water_terrain(catalogue, neighbor) in Vocab.terrain("water_and_under"):
				result[side] = 1.0
		if wet and result[side] == 0.0 and catalogue.layout.beside(id, side).is_empty() and (sea_edge(catalogue, overlay, id, side)
				or side_kind(overlay.resolve(catalogue, id), side) == OPEN_WATER):
			result[side] = 1.0
	return result

static func water_kinds(catalogue: MapCatalogue, id: String) -> Vector4:
	var result := Vector4.ZERO
	for side: int in range(4):
		for neighbor: String in catalogue.layout.beside(id, side):
			var kind: float = {"SHALLOW": 1.0, "WATER": 2.0, "RAPIDS": 2.0, "UNDERWATER": 3.0}.get(PlaceFloor.water_terrain(catalogue, neighbor), 0.0)
			if kind == 2.0 or (kind > 0.0 and result[side] == 0.0):
				result[side] = kind
	return result

static func water_kind(catalogue: MapCatalogue, id: String) -> String:
	if not catalogue.room_table.has(id):
		return ""
	match PlaceFloor.water_terrain(catalogue, id):
		"WATER", "RAPIDS":
			return "swim"
		"UNDERWATER":
			return "dive"
	return ""

static func water_flow(catalogue: MapCatalogue, id: String) -> Vector2:
	return WaterFlow.flow(catalogue, id)

const WATERY: Array[String] = SkyRule.WATER_TERRAIN


static func room_text(catalogue: MapCatalogue, id: String) -> String:
	return RoomWords.joined(catalogue, id)

static func roofed_city(catalogue: MapCatalogue, id: String) -> bool:
	return SkyRule.on(catalogue, null).roofed_words(id)

static func street_like(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.STREET_NAME").search(RoomWords.name_of(catalogue, id)) != null or many_buildings(catalogue, id)

static func many_buildings(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.BUILDINGS").search(RoomWords.description_of(catalogue, id)) != null


static func over_lava(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.LAVA").search(room_text(catalogue, id)) != null

static func over_water(catalogue: MapCatalogue, id: String) -> bool:
	if PlaceFloor.water_terrain(catalogue, id) in WATERY:
		return true
	for side: int in range(4):
		for neighbor: String in catalogue.layout.beside(id, side):
			if PlaceFloor.water_terrain(catalogue, neighbor) in WATERY:
				return true
	return false


const SHOP_TRADES: Dictionary = {"WEAPON_SHOP": "weapon shop", "ARMOUR_SHOP": "armour shop",
	"FOOD_SHOP": "food shop", "PET_SHOP": "pet shop"}
const SHOP_FLAGS: Array[String] = ["SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "FOOD_SHOP", "PET_SHOP"]
const GUILD_KINDS: Dictionary = {"MAGE_GUILD": "mage", "CLERIC_GUILD": "cleric", "WARRIOR_GUILD": "warrior",
	"RANGER_GUILD": "ranger", "SCOUT_GUILD": "scout"}
static func guild_hints() -> Array:
	return [["scout", WordLists.rx("map_presentation.GUILD_SCOUT")], ["mage", WordLists.rx("map_presentation.GUILD_MAGE")],
		["ranger", WordLists.rx("map_presentation.GUILD_RANGER")], ["cleric", WordLists.rx("map_presentation.GUILD_CLERIC")],
		["warrior", WordLists.rx("map_presentation.GUILD_WARRIOR")]]

static func services(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var words: PackedStringArray = []
	if not catalogue.room_table.has(id):
		return words
	var mobflags: Array = catalogue.room_table.values(id, "mobflag")
	var loadflags: Array = catalogue.room_table.values(id, "loadflag")
	for flag: String in SHOP_TRADES:
		if flag in mobflags:
			words.append(SHOP_TRADES[flag])
	if "SHOP" in mobflags and words.is_empty():
		words.append("shop")
	var guild: String = guild_kind(catalogue, id)
	if not guild.is_empty():
		words.append("guild" if guild == "guild" else guild + " guild")
	if "RENT" in mobflags:
		words.append("inn")
	if "STABLE" in loadflags:
		words.append("stable")
	if "MAIL" in loadflags:
		words.append("post")
	return words

static func guild_kind(catalogue: MapCatalogue, id: String) -> String:
	var mobflags: Array = catalogue.room_table.values(id, "mobflag")
	for flag: String in GUILD_KINDS:
		if flag in mobflags:
			return GUILD_KINDS[flag]
	if not "GUILD" in mobflags:
		return ""
	var texts: PackedStringArray = [RoomWords.name_of(catalogue, id)]
	for line: String in catalogue.field(id, "contents").split("\n"):
		texts.append(RoomWords.normalize(line))
	for hint: Array in guild_hints():
		for text: String in texts:
			if (hint[1] as RegEx).search(text) != null:
				return str(hint[0])
	return "guild"

static func keeper_roles(catalogue: MapCatalogue, id: String) -> Array[String]:
	var roles: Array[String] = []
	if not catalogue.room_table.has(id):
		return roles
	var mobflags: Array = catalogue.room_table.values(id, "mobflag")
	for flag: String in SHOP_FLAGS:
		if flag in mobflags:
			roles.append("shopkeeper")
			break
	if not guild_kind(catalogue, id).is_empty():
		roles.append("guildmaster")
	if "RENT" in mobflags:
		roles.append("innkeeper")
	return roles
