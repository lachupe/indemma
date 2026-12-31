class_name ShellFacts
extends RefCounted

const KIND: String = "kind"
const OPENING: String = "opening"
const DOOR: String = "door"
const MOUTH: String = "mouth"
const CAVE: String = "cave"
const KIT: String = "kit"
const BUILDING: String = "building"
const WIDE: String = "wide"
const ENTRY: String = "entry"
const FACES: String = "faces"
const AWAY: String = "away"
const BOUNDARY: String = "boundary"
const PIECES: String = "pieces"
const SEGMENTED: String = "segmented"
const SUMMARY: String = "summary"
const OPENED: String = "opened"
const WITH_DOOR: String = "with_door"
const ACROSS: String = "across"
const NOBODY: String = "nobody"

var id: String = ""
var indoor: bool = false
var bridge: bool = false
var sky: String = BakedRooms.OPEN
var wall_kit: String = ""
var walls_roofed: bool = false
var spiral: bool = false
var whole: bool = false
var known: Array[Dictionary] = []

static func of(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, index: BuildingIndex, listed: Array[bool] = [false, false, false, false]) -> RoomWalls:
	var made := ShellFacts.new()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	made.id = room_id
	made.indoor = BakedRooms.indoor(catalogue, room_id)
	made.bridge = BakedRooms.flag(catalogue, room_id, "bridge")
	made.sky = BakedRooms.look_sky(catalogue, room_id)
	var wears: Dictionary = BakedRooms.kit(catalogue, room_id)
	made.wall_kit = str(wears["kit"])
	made.walls_roofed = bool(wears["roofed"])
	made.spiral = not RoomAnchors.spiral(catalogue, room_id).is_empty()
	made.whole = MapLayout.unit_room(catalogue.layout, room_id)
	made.known = KnownWays.side_facts(catalogue, room_id, policy)
	var walls := RoomWalls.new()
	if made.bridge:
		walls.deck_ways = DeckArms.ways_of(catalogue, overlay, room_id, made.known)
	walls.floor = RoomMaterials.floor_look(catalogue, overlay, room_id)
	walls.own = RoomMaterials.own_wear(catalogue, overlay, room_id, made.wall_kit, made.walls_roofed)
	var exits: Dictionary = catalogue.exits_of(room_id)
	for side: int in range(4):
		walls.toward.append(made.known[side]["toward"])
		walls.sides.append(made.side_of(catalogue, overlay, index, side, exits.has(Grid.SIDES[side]), listed[side]))
	return walls

static func listed_of(room_id: String) -> Array[bool]:
	var out: Array[bool] = []
	for side: int in range(4):
		out.append(MapRoomView.listed_openings.has(room_id + ":" + str(side)))
	return out

func side_of(catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, side: int, present: bool, listed: bool) -> Dictionary:
	var facts: Dictionary = known[side]
	var pieces: Array[Dictionary] = MapRoomView.side_pieces(catalogue, id, side, facts["targets"], present, facts)
	if not whole or pieces.size() != 1:
		return segments_of(catalogue, overlay, index, side, pieces)
	var beside: Array = facts["beside"]
	var layout_beside: Array = catalogue.layout.beside(id, side)
	var boundary: Dictionary = KnownExits.closure_on(catalogue, id, side)
	if listed:
		boundary[OPENING] = true
	for other: String in beside:
		if ElevationRead.eased_between(catalogue.layout, id, other):
			boundary[OPENING] = true
	close_to_frame(catalogue, side, beside, boundary)
	open_to_unclaimed(catalogue, overlay, side, pieces[0], boundary)
	if beside.is_empty():
		open_to_footprint(catalogue, side, catalogue.layout.cell_of(id) + Grid.OFFSETS[side], boundary)
	open_to_envelope(catalogue, overlay, beside, boundary)
	var across: bool = false
	for other: String in beside:
		across = across or ElevationRead.joined_across(catalogue, id, side, other)
	var kind: String = boundary[KIND]
	if (bridge or spiral) and not boundary[DOOR]:
		kind = "none"
	return {SEGMENTED: false, KIND: kind, CAVE: BakedRooms.cave_masonry(catalogue, id, side),
		KIT: side_kit(catalogue, overlay, beside), OPENING: bool(boundary[OPENING]), MOUTH: bool(boundary.get(MOUTH, false)),
		BUILDING: neighbouring_building(catalogue, index, side), WIDE: open_wide(catalogue, overlay, boundary, beside),
		DOOR: bool(boundary[DOOR]), ENTRY: KnownExits.entry_on(catalogue, id, side),
		FACES: int(BakedEdges.door_on(catalogue, id, side).get("faces", 3)), AWAY: bool(boundary[DOOR]) and not across,
		ACROSS: RoomMaterials.across_materials(catalogue, overlay, layout_beside), NOBODY: layout_beside.is_empty()}

func segments_of(catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, side: int, pieces: Array[Dictionary]) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var rect: Rect2 = layout.rect_of(id)
	var storey: int = layout.storey_of(id)
	var span: Vector2 = RoomSpots.side_span(rect, side)
	var beyond: float = ((rect.position.x - 0.5) if side == 0 else (rect.end.x + 0.5)) if side % 2 == 0 \
		else ((rect.end.y + 0.5) if side == 1 else (rect.position.y - 0.5))
	var middle_of_side: float = (span.x + span.y) * 0.5
	var layout_beside: Array = layout.beside(id, side)
	var open_way: bool = false
	for piece: Dictionary in pieces:
		if bool(piece["way"]) or bool(piece["open"]):
			var leaving: Dictionary = KnownExits.run_closure_on(catalogue, id, side, piece["rooms"], bool(piece["way"]))
			close_to_frame(catalogue, side, piece["rooms"], leaving)
			open_way = open_way or (str(leaving[KIND]) == "none" and not bool(leaving[DOOR]))
	var out: Array[Dictionary] = []
	var summary: Dictionary = {}
	var summary_rank: int = -1
	var opened: bool = false
	var with_door: bool = false
	for piece: Dictionary in pieces:
		var neighbours: Array = piece["rooms"]
		var own_way: bool = bool(piece["way"])
		var boundary: Dictionary = KnownExits.run_closure_on(catalogue, id, side, neighbours, own_way)
		close_to_frame(catalogue, side, neighbours, boundary)
		open_to_unclaimed(catalogue, overlay, side, piece, boundary)
		if open_way and neighbours.is_empty() and not own_way and not bool(piece["open"]) and not bool(piece["closed"]):
			boundary[KIND] = "none"
			boundary[OPENING] = false
			boundary[DOOR] = false
		if bool(piece["closed"]):
			boundary[OPENING] = false
			boundary[DOOR] = false
			boundary[MOUTH] = false
		if bridge and not boundary[DOOR]:
			boundary[KIND] = "none"
		if neighbours.is_empty():
			var mid: float = (float(piece["from"]) + float(piece["to"])) * 0.5
			open_to_footprint(catalogue, side, RectIndex.cell_at(Vector2(beyond, mid) if side % 2 == 0 else Vector2(mid, beyond), storey), boundary)
		open_to_envelope(catalogue, overlay, neighbours, boundary)
		var here: bool = own_way or bool(piece["open"])
		var joined: bool = false
		for other: Variant in neighbours:
			joined = joined or ElevationRead.joined_across(catalogue, id, side, str(other))
		var record: Dictionary = piece.duplicate()
		record[BOUNDARY] = boundary
		record[KIND] = str(boundary[KIND])
		record[CAVE] = BakedRooms.cave_masonry(catalogue, id, side, neighbours)
		record[KIT] = side_kit(catalogue, overlay, neighbours)
		record[OPENING] = bool(boundary[OPENING])
		record[MOUTH] = bool(boundary.get(MOUTH, false))
		record[BUILDING] = neighbouring_building(catalogue, index, side, neighbours)
		record[WIDE] = open_wide(catalogue, overlay, boundary, neighbours)
		record[DOOR] = bool(boundary[DOOR])
		record[ENTRY] = KnownExits.entry_on(catalogue, id, side) if here else {}
		record[FACES] = int(BakedEdges.door_on(catalogue, id, side).get(FACES, 3))
		record[AWAY] = bool(boundary[DOOR]) and not joined
		var middle_along: float = (float(piece["from"]) + float(piece["to"])) * 0.5
		var across_cell: Vector3i = RectIndex.cell_at(
			Vector2(beyond, middle_along) if side % 2 == 0 else Vector2(middle_along, beyond), storey)
		var across_rooms: Array = RoomMaterials.across_cell_rooms(layout, id, across_cell, layout_beside)
		record[ACROSS] = RoomMaterials.across_materials(catalogue, overlay, across_rooms)
		record[NOBODY] = across_rooms.is_empty()
		out.append(record)
		opened = opened or bool(boundary[OPENING])
		with_door = with_door or bool(boundary[DOOR])
		var from: float = piece["from"]
		var to: float = piece["to"]
		var rank: int = 3 if own_way else 2 if bool(piece["open"]) \
			else 1 if from <= middle_of_side + RoomSpots.ALONG_EPSILON and middle_of_side <= to + RoomSpots.ALONG_EPSILON else 0
		if rank > summary_rank:
			summary_rank = rank
			summary = record
	return {SEGMENTED: true, PIECES: out, SUMMARY: summary, OPENED: opened, WITH_DOOR: with_door, NOBODY: layout_beside.is_empty()}

static func whole_side(told: Dictionary) -> Dictionary:
	if not bool(told[SEGMENTED]):
		return told
	var said := TypedRead.dict(told, SUMMARY)
	var pieces := TypedRead.arr(told, PIECES)
	var last := TypedRead.dict_of(pieces.back()) if not pieces.is_empty() else {}
	return {KIND: TypedRead.text(said, KIND, "none"), CAVE: TypedRead.text(said, CAVE), KIT: TypedRead.text(last, KIT),
		OPENING: told[OPENED], MOUTH: TypedRead.flag(said, MOUTH), BUILDING: TypedRead.flag(said, BUILDING), WIDE: TypedRead.flag(said, WIDE),
		DOOR: told[WITH_DOOR], ENTRY: TypedRead.dict(said, ENTRY), FACES: TypedRead.int_val(last.get(FACES, 3)), AWAY: TypedRead.flag(said, AWAY),
		ACROSS: TypedRead.dict(said, ACROSS), NOBODY: told[NOBODY]}

func close_to_frame(catalogue: MapCatalogue, side: int, neighbours: Array, boundary: Dictionary) -> void:
	var layout: MapLayout = catalogue.layout
	if str(boundary[KIND]) != "none" or neighbours.is_empty() or not layout.realised(id) or not indoor:
		return
	var own: StringName = layout.space_of(id)
	for other: Variant in neighbours:
		if layout.space_of(str(other)) == own:
			return
	if BakedRooms.on_side(catalogue, id, "stated", side):
		return
	boundary[KIND] = BakedRooms.word(catalogue, id, "closed")

func open_to_footprint(catalogue: MapCatalogue, side: int, cell: Vector3i, boundary: Dictionary) -> void:
	if indoor or str(boundary[KIND]) == "none" or bool(boundary[OPENING]) or bool(boundary[DOOR]):
		return
	if BakedRooms.built(catalogue, id):
		return
	var layout: MapLayout = catalogue.layout
	var claim: Variant = SpaceRead.footprints(layout, layout.frame_of(id)).get(cell)
	if claim == null or not layout.miniature_space(StringName(str(claim))) or layout.space_of(id) == StringName(str(claim)):
		return
	if BakedRooms.on_side(catalogue, id, "stated", side):
		return
	if not DiscoveryPolicy.of(catalogue).building_drawn(catalogue, layout.frame_of(id), cell):
		return
	boundary[KIND] = "none"

func open_to_unclaimed(catalogue: MapCatalogue, overlay: MapOverlay, side: int, piece: Dictionary, boundary: Dictionary) -> void:
	if not bool(piece.get("unclaimed", false)) or indoor or bool(boundary[OPENING]) or bool(boundary[DOOR]):
		return
	if BakedRooms.on_side(catalogue, id, "stated", side) or bool(boundary.get("town_edge", false)) or bool(boundary.get("town_side", false)):
		return
	if (overlay.resolve(catalogue, id).get("side_kinds", {}) as Dictionary).has(Grid.SIDES[side]):
		return
	if SidePieces.closed_arrival(catalogue, id, side):
		return
	boundary[KIND] = "none"
	boundary[MOUTH] = false

func open_to_envelope(catalogue: MapCatalogue, overlay: MapOverlay, across: Array, boundary: Dictionary) -> void:
	if overlay == null or bool(boundary.get(DOOR, false)):
		return
	var place: String = MapRoomView.envelope_place(catalogue, overlay, id)
	if place.is_empty():
		return
	var others: Array[String] = []
	for other: Variant in across:
		if str(other) != id:
			others.append(str(other))
	if others.is_empty():
		if bool(boundary.get(OPENING, false)):
			return
		boundary["envelope"] = "outer"
	else:
		for other: String in others:
			if not catalogue.drawn(other) or MapRoomView.envelope_place(catalogue, overlay, other) != place:
				return
		boundary["envelope"] = "joined"
		boundary[OPENING] = true
	boundary[KIND] = "none"
	boundary[MOUTH] = false
	boundary["named"] = false

func open_wide(catalogue: MapCatalogue, overlay: MapOverlay, boundary: Dictionary, across: Array) -> bool:
	if not bool(boundary.get(OPENING, false)) or bool(boundary.get(DOOR, false)) or bool(boundary.get(MOUTH, false)) \
			or bool(boundary.get("named", false)):
		return false
	if envelope_joined(catalogue, overlay, across):
		return true
	if indoor or sky != BakedRooms.OPEN:
		return false
	for other: Variant in across:
		if str(other) == id or not catalogue.drawn(str(other)):
			continue
		if BakedRooms.indoor(catalogue, str(other)) or BakedRooms.look_sky(catalogue, str(other)) != BakedRooms.OPEN:
			return false
	return true

func envelope_joined(catalogue: MapCatalogue, overlay: MapOverlay, across: Array) -> bool:
	if overlay == null:
		return false
	var place: String = MapRoomView.envelope_place(catalogue, overlay, id)
	if place.is_empty():
		return false
	for other: Variant in across:
		if str(other) != id and catalogue.drawn(str(other)) and MapRoomView.envelope_place(catalogue, overlay, str(other)) == place:
			return true
	return false

func neighbouring_building(catalogue: MapCatalogue, index: BuildingIndex, side: int, across: Variant = null) -> bool:
	if index == null:
		return false
	for neighbor: String in (across if across is Array else catalogue.layout.beside(id, side)):
		if not index.key_of(neighbor).is_empty():
			return true
	if not SpaceRead.building_beside(catalogue.layout, id, side):
		return false
	return DiscoveryPolicy.of(catalogue).building_drawn(catalogue, catalogue.layout.frame_of(id), catalogue.layout.cell_of(id) + Grid.OFFSETS[side])

func side_kit(catalogue: MapCatalogue, overlay: MapOverlay, beside: Array) -> String:
	var across: Dictionary = RoomMaterials.wearing_of(catalogue, overlay, beside)
	return WallKits.side_kit(wall_kit, walls_roofed, str(across.get(RoomMaterials.WEARS, "")), bool(across.get(RoomMaterials.ROOFED, false)))
