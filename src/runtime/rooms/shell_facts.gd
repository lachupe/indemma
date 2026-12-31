class_name ShellFacts
extends RefCounted
const LapSpy_shell_facts = preload("res://tools/lap_spy.gd")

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
	LapSpy_shell_facts.lap("shell_facts:35")
	var made := ShellFacts.new()
	LapSpy_shell_facts.lap("shell_facts:36")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_shell_facts.lap("shell_facts:37")
	made.id = room_id
	LapSpy_shell_facts.lap("shell_facts:38")
	made.indoor = BakedRooms.indoor(catalogue, room_id)
	LapSpy_shell_facts.lap("shell_facts:39")
	made.bridge = BakedRooms.flag(catalogue, room_id, "bridge")
	LapSpy_shell_facts.lap("shell_facts:40")
	made.sky = BakedRooms.look_sky(catalogue, room_id)
	LapSpy_shell_facts.lap("shell_facts:41")
	var wears: Dictionary = BakedRooms.kit(catalogue, room_id)
	LapSpy_shell_facts.lap("shell_facts:42")
	made.wall_kit = str(wears["kit"])
	LapSpy_shell_facts.lap("shell_facts:43")
	made.walls_roofed = bool(wears["roofed"])
	LapSpy_shell_facts.lap("shell_facts:44")
	made.spiral = not RoomAnchors.spiral(catalogue, room_id).is_empty()
	LapSpy_shell_facts.lap("shell_facts:45")
	made.whole = MapLayout.unit_room(catalogue.layout, room_id)
	LapSpy_shell_facts.lap("shell_facts:46")
	made.known = KnownWays.side_facts(catalogue, room_id, policy)
	LapSpy_shell_facts.lap("shell_facts:47")
	var walls := RoomWalls.new()
	LapSpy_shell_facts.lap("shell_facts:48")
	if made.bridge:
		LapSpy_shell_facts.lap("shell_facts:49")
		walls.deck_ways = DeckArms.ways_of(catalogue, overlay, room_id, made.known)
	LapSpy_shell_facts.lap("shell_facts:50")
	walls.floor = RoomMaterials.floor_look(catalogue, overlay, room_id)
	LapSpy_shell_facts.lap("shell_facts:51")
	walls.own = RoomMaterials.own_wear(catalogue, overlay, room_id, made.wall_kit, made.walls_roofed)
	LapSpy_shell_facts.lap("shell_facts:52")
	var exits: Dictionary = catalogue.exits_of(room_id)
	LapSpy_shell_facts.lap("shell_facts:53")
	for side: int in range(4):
		LapSpy_shell_facts.lap("shell_facts:54")
		walls.toward.append(made.known[side]["toward"])
		LapSpy_shell_facts.lap("shell_facts:55")
		walls.sides.append(made.side_of(catalogue, overlay, index, side, exits.has(Grid.SIDES[side]), listed[side]))
	LapSpy_shell_facts.lap("shell_facts:56")
	return walls

static func listed_of(room_id: String) -> Array[bool]:
	LapSpy_shell_facts.lap("shell_facts:59")
	var out: Array[bool] = []
	LapSpy_shell_facts.lap("shell_facts:60")
	for side: int in range(4):
		LapSpy_shell_facts.lap("shell_facts:61")
		out.append(MapRoomView.listed_openings.has(room_id + ":" + str(side)))
	LapSpy_shell_facts.lap("shell_facts:62")
	return out

func side_of(catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, side: int, present: bool, listed: bool) -> Dictionary:
	LapSpy_shell_facts.lap("shell_facts:65")
	var facts: Dictionary = known[side]
	LapSpy_shell_facts.lap("shell_facts:66")
	var pieces: Array[Dictionary] = MapRoomView.side_pieces(catalogue, id, side, facts["targets"], present, facts)
	LapSpy_shell_facts.lap("shell_facts:67")
	if not whole or pieces.size() != 1:
		LapSpy_shell_facts.lap("shell_facts:68")
		return segments_of(catalogue, overlay, index, side, pieces)
	LapSpy_shell_facts.lap("shell_facts:69")
	var beside: Array = facts["beside"]
	LapSpy_shell_facts.lap("shell_facts:70")
	var layout_beside: Array = catalogue.layout.beside(id, side)
	LapSpy_shell_facts.lap("shell_facts:71")
	var boundary: Dictionary = KnownExits.closure_on(catalogue, id, side)
	LapSpy_shell_facts.lap("shell_facts:72")
	if listed:
		LapSpy_shell_facts.lap("shell_facts:73")
		boundary[OPENING] = true
	LapSpy_shell_facts.lap("shell_facts:74")
	for other: String in beside:
		LapSpy_shell_facts.lap("shell_facts:75")
		if ElevationRead.eased_between(catalogue.layout, id, other):
			LapSpy_shell_facts.lap("shell_facts:76")
			boundary[OPENING] = true
	LapSpy_shell_facts.lap("shell_facts:77")
	close_to_frame(catalogue, side, beside, boundary)
	LapSpy_shell_facts.lap("shell_facts:78")
	open_to_unclaimed(catalogue, overlay, side, pieces[0], boundary)
	LapSpy_shell_facts.lap("shell_facts:79")
	if beside.is_empty():
		LapSpy_shell_facts.lap("shell_facts:80")
		open_to_footprint(catalogue, side, catalogue.layout.cell_of(id) + Grid.OFFSETS[side], boundary)
	LapSpy_shell_facts.lap("shell_facts:81")
	open_to_envelope(catalogue, overlay, beside, boundary)
	LapSpy_shell_facts.lap("shell_facts:82")
	var across: bool = false
	LapSpy_shell_facts.lap("shell_facts:83")
	for other: String in beside:
		LapSpy_shell_facts.lap("shell_facts:84")
		across = across or ElevationRead.joined_across(catalogue, id, side, other)
	LapSpy_shell_facts.lap("shell_facts:85")
	var kind: String = boundary[KIND]
	LapSpy_shell_facts.lap("shell_facts:86")
	if (bridge or spiral) and not boundary[DOOR]:
		LapSpy_shell_facts.lap("shell_facts:87")
		kind = "none"
	LapSpy_shell_facts.lap("shell_facts:88")
	return {SEGMENTED: false, KIND: kind, CAVE: BakedRooms.cave_masonry(catalogue, id, side),
		KIT: side_kit(catalogue, overlay, beside), OPENING: bool(boundary[OPENING]), MOUTH: bool(boundary.get(MOUTH, false)),
		BUILDING: neighbouring_building(catalogue, index, side), WIDE: open_wide(catalogue, overlay, boundary, beside),
		DOOR: bool(boundary[DOOR]), ENTRY: KnownExits.entry_on(catalogue, id, side),
		FACES: int(BakedEdges.door_on(catalogue, id, side).get("faces", 3)), AWAY: bool(boundary[DOOR]) and not across,
		ACROSS: RoomMaterials.across_materials(catalogue, overlay, layout_beside), NOBODY: layout_beside.is_empty()}

func segments_of(catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, side: int, pieces: Array[Dictionary]) -> Dictionary:
	LapSpy_shell_facts.lap("shell_facts:96")
	var layout: MapLayout = catalogue.layout
	LapSpy_shell_facts.lap("shell_facts:97")
	var rect: Rect2 = layout.rect_of(id)
	LapSpy_shell_facts.lap("shell_facts:98")
	var storey: int = layout.storey_of(id)
	LapSpy_shell_facts.lap("shell_facts:99")
	var span: Vector2 = RoomSpots.side_span(rect, side)
	LapSpy_shell_facts.lap("shell_facts:100")
	var beyond: float = ((rect.position.x - 0.5) if side == 0 else (rect.end.x + 0.5)) if side % 2 == 0 \
		else ((rect.end.y + 0.5) if side == 1 else (rect.position.y - 0.5))
	LapSpy_shell_facts.lap("shell_facts:102")
	var middle_of_side: float = (span.x + span.y) * 0.5
	LapSpy_shell_facts.lap("shell_facts:103")
	var layout_beside: Array = layout.beside(id, side)
	LapSpy_shell_facts.lap("shell_facts:104")
	var open_way: bool = false
	LapSpy_shell_facts.lap("shell_facts:105")
	for piece: Dictionary in pieces:
		LapSpy_shell_facts.lap("shell_facts:106")
		if bool(piece["way"]) or bool(piece["open"]):
			LapSpy_shell_facts.lap("shell_facts:107")
			var leaving: Dictionary = KnownExits.run_closure_on(catalogue, id, side, piece["rooms"], bool(piece["way"]))
			LapSpy_shell_facts.lap("shell_facts:108")
			close_to_frame(catalogue, side, piece["rooms"], leaving)
			LapSpy_shell_facts.lap("shell_facts:109")
			open_way = open_way or (str(leaving[KIND]) == "none" and not bool(leaving[DOOR]))
	LapSpy_shell_facts.lap("shell_facts:110")
	var out: Array[Dictionary] = []
	LapSpy_shell_facts.lap("shell_facts:111")
	var summary: Dictionary = {}
	LapSpy_shell_facts.lap("shell_facts:112")
	var summary_rank: int = -1
	LapSpy_shell_facts.lap("shell_facts:113")
	var opened: bool = false
	LapSpy_shell_facts.lap("shell_facts:114")
	var with_door: bool = false
	LapSpy_shell_facts.lap("shell_facts:115")
	for piece: Dictionary in pieces:
		LapSpy_shell_facts.lap("shell_facts:116")
		var neighbours: Array = piece["rooms"]
		LapSpy_shell_facts.lap("shell_facts:117")
		var own_way: bool = bool(piece["way"])
		LapSpy_shell_facts.lap("shell_facts:118")
		var boundary: Dictionary = KnownExits.run_closure_on(catalogue, id, side, neighbours, own_way)
		LapSpy_shell_facts.lap("shell_facts:119")
		close_to_frame(catalogue, side, neighbours, boundary)
		LapSpy_shell_facts.lap("shell_facts:120")
		open_to_unclaimed(catalogue, overlay, side, piece, boundary)
		LapSpy_shell_facts.lap("shell_facts:121")
		if open_way and neighbours.is_empty() and not own_way and not bool(piece["open"]) and not bool(piece["closed"]):
			LapSpy_shell_facts.lap("shell_facts:122")
			boundary[KIND] = "none"
			LapSpy_shell_facts.lap("shell_facts:123")
			boundary[OPENING] = false
			LapSpy_shell_facts.lap("shell_facts:124")
			boundary[DOOR] = false
		LapSpy_shell_facts.lap("shell_facts:125")
		if bool(piece["closed"]):
			LapSpy_shell_facts.lap("shell_facts:126")
			boundary[OPENING] = false
			LapSpy_shell_facts.lap("shell_facts:127")
			boundary[DOOR] = false
			LapSpy_shell_facts.lap("shell_facts:128")
			boundary[MOUTH] = false
		LapSpy_shell_facts.lap("shell_facts:129")
		if bridge and not boundary[DOOR]:
			LapSpy_shell_facts.lap("shell_facts:130")
			boundary[KIND] = "none"
		LapSpy_shell_facts.lap("shell_facts:131")
		if neighbours.is_empty():
			LapSpy_shell_facts.lap("shell_facts:132")
			var mid: float = (float(piece["from"]) + float(piece["to"])) * 0.5
			LapSpy_shell_facts.lap("shell_facts:133")
			open_to_footprint(catalogue, side, RectIndex.cell_at(Vector2(beyond, mid) if side % 2 == 0 else Vector2(mid, beyond), storey), boundary)
		LapSpy_shell_facts.lap("shell_facts:134")
		open_to_envelope(catalogue, overlay, neighbours, boundary)
		LapSpy_shell_facts.lap("shell_facts:135")
		var here: bool = own_way or bool(piece["open"])
		LapSpy_shell_facts.lap("shell_facts:136")
		var joined: bool = false
		LapSpy_shell_facts.lap("shell_facts:137")
		for other: Variant in neighbours:
			LapSpy_shell_facts.lap("shell_facts:138")
			joined = joined or ElevationRead.joined_across(catalogue, id, side, str(other))
		LapSpy_shell_facts.lap("shell_facts:139")
		var record: Dictionary = piece.duplicate()
		LapSpy_shell_facts.lap("shell_facts:140")
		record[BOUNDARY] = boundary
		LapSpy_shell_facts.lap("shell_facts:141")
		record[KIND] = str(boundary[KIND])
		LapSpy_shell_facts.lap("shell_facts:142")
		record[CAVE] = BakedRooms.cave_masonry(catalogue, id, side, neighbours)
		LapSpy_shell_facts.lap("shell_facts:143")
		record[KIT] = side_kit(catalogue, overlay, neighbours)
		LapSpy_shell_facts.lap("shell_facts:144")
		record[OPENING] = bool(boundary[OPENING])
		LapSpy_shell_facts.lap("shell_facts:145")
		record[MOUTH] = bool(boundary.get(MOUTH, false))
		LapSpy_shell_facts.lap("shell_facts:146")
		record[BUILDING] = neighbouring_building(catalogue, index, side, neighbours)
		LapSpy_shell_facts.lap("shell_facts:147")
		record[WIDE] = open_wide(catalogue, overlay, boundary, neighbours)
		LapSpy_shell_facts.lap("shell_facts:148")
		record[DOOR] = bool(boundary[DOOR])
		LapSpy_shell_facts.lap("shell_facts:149")
		record[ENTRY] = KnownExits.entry_on(catalogue, id, side) if here else {}
		LapSpy_shell_facts.lap("shell_facts:150")
		record[FACES] = int(BakedEdges.door_on(catalogue, id, side).get(FACES, 3))
		LapSpy_shell_facts.lap("shell_facts:151")
		record[AWAY] = bool(boundary[DOOR]) and not joined
		LapSpy_shell_facts.lap("shell_facts:152")
		var middle_along: float = (float(piece["from"]) + float(piece["to"])) * 0.5
		LapSpy_shell_facts.lap("shell_facts:153")
		var across_cell: Vector3i = RectIndex.cell_at(
			Vector2(beyond, middle_along) if side % 2 == 0 else Vector2(middle_along, beyond), storey)
		LapSpy_shell_facts.lap("shell_facts:155")
		var across_rooms: Array = RoomMaterials.across_cell_rooms(layout, id, across_cell, layout_beside)
		LapSpy_shell_facts.lap("shell_facts:156")
		record[ACROSS] = RoomMaterials.across_materials(catalogue, overlay, across_rooms)
		LapSpy_shell_facts.lap("shell_facts:157")
		record[NOBODY] = across_rooms.is_empty()
		LapSpy_shell_facts.lap("shell_facts:158")
		out.append(record)
		LapSpy_shell_facts.lap("shell_facts:159")
		opened = opened or bool(boundary[OPENING])
		LapSpy_shell_facts.lap("shell_facts:160")
		with_door = with_door or bool(boundary[DOOR])
		LapSpy_shell_facts.lap("shell_facts:161")
		var from: float = piece["from"]
		LapSpy_shell_facts.lap("shell_facts:162")
		var to: float = piece["to"]
		LapSpy_shell_facts.lap("shell_facts:163")
		var rank: int = 3 if own_way else 2 if bool(piece["open"]) \
			else 1 if from <= middle_of_side + RoomSpots.ALONG_EPSILON and middle_of_side <= to + RoomSpots.ALONG_EPSILON else 0
		LapSpy_shell_facts.lap("shell_facts:165")
		if rank > summary_rank:
			LapSpy_shell_facts.lap("shell_facts:166")
			summary_rank = rank
			LapSpy_shell_facts.lap("shell_facts:167")
			summary = record
	LapSpy_shell_facts.lap("shell_facts:168")
	return {SEGMENTED: true, PIECES: out, SUMMARY: summary, OPENED: opened, WITH_DOOR: with_door, NOBODY: layout_beside.is_empty()}

static func whole_side(told: Dictionary) -> Dictionary:
	LapSpy_shell_facts.lap("shell_facts:171")
	if not bool(told[SEGMENTED]):
		LapSpy_shell_facts.lap("shell_facts:172")
		return told
	LapSpy_shell_facts.lap("shell_facts:173")
	var said := TypedRead.dict(told, SUMMARY)
	LapSpy_shell_facts.lap("shell_facts:174")
	var pieces := TypedRead.arr(told, PIECES)
	LapSpy_shell_facts.lap("shell_facts:175")
	var last := TypedRead.dict_of(pieces.back()) if not pieces.is_empty() else {}
	LapSpy_shell_facts.lap("shell_facts:176")
	return {KIND: TypedRead.text(said, KIND, "none"), CAVE: TypedRead.text(said, CAVE), KIT: TypedRead.text(last, KIT),
		OPENING: told[OPENED], MOUTH: TypedRead.flag(said, MOUTH), BUILDING: TypedRead.flag(said, BUILDING), WIDE: TypedRead.flag(said, WIDE),
		DOOR: told[WITH_DOOR], ENTRY: TypedRead.dict(said, ENTRY), FACES: TypedRead.int_val(last.get(FACES, 3)), AWAY: TypedRead.flag(said, AWAY)}

func close_to_frame(catalogue: MapCatalogue, side: int, neighbours: Array, boundary: Dictionary) -> void:
	LapSpy_shell_facts.lap("shell_facts:181")
	var layout: MapLayout = catalogue.layout
	LapSpy_shell_facts.lap("shell_facts:182")
	if str(boundary[KIND]) != "none" or neighbours.is_empty() or not layout.realised(id) or not indoor:
		LapSpy_shell_facts.lap("shell_facts:183")
		return
	LapSpy_shell_facts.lap("shell_facts:184")
	var own: StringName = layout.space_of(id)
	LapSpy_shell_facts.lap("shell_facts:185")
	for other: Variant in neighbours:
		LapSpy_shell_facts.lap("shell_facts:186")
		if layout.space_of(str(other)) == own:
			LapSpy_shell_facts.lap("shell_facts:187")
			return
	LapSpy_shell_facts.lap("shell_facts:188")
	if BakedRooms.on_side(catalogue, id, "stated", side):
		LapSpy_shell_facts.lap("shell_facts:189")
		return
	LapSpy_shell_facts.lap("shell_facts:190")
	boundary[KIND] = BakedRooms.word(catalogue, id, "closed")

func open_to_footprint(catalogue: MapCatalogue, side: int, cell: Vector3i, boundary: Dictionary) -> void:
	LapSpy_shell_facts.lap("shell_facts:193")
	if indoor or str(boundary[KIND]) == "none" or bool(boundary[OPENING]) or bool(boundary[DOOR]):
		LapSpy_shell_facts.lap("shell_facts:194")
		return
	LapSpy_shell_facts.lap("shell_facts:195")
	if BakedRooms.built(catalogue, id):
		LapSpy_shell_facts.lap("shell_facts:196")
		return
	LapSpy_shell_facts.lap("shell_facts:197")
	var layout: MapLayout = catalogue.layout
	LapSpy_shell_facts.lap("shell_facts:198")
	var claim: Variant = SpaceRead.footprints(layout, layout.frame_of(id)).get(cell)
	LapSpy_shell_facts.lap("shell_facts:199")
	if claim == null or not layout.miniature_space(StringName(str(claim))) or layout.space_of(id) == StringName(str(claim)):
		LapSpy_shell_facts.lap("shell_facts:200")
		return
	LapSpy_shell_facts.lap("shell_facts:201")
	if BakedRooms.on_side(catalogue, id, "stated", side):
		LapSpy_shell_facts.lap("shell_facts:202")
		return
	LapSpy_shell_facts.lap("shell_facts:203")
	if not DiscoveryPolicy.of(catalogue).building_drawn(catalogue, layout.frame_of(id), cell):
		LapSpy_shell_facts.lap("shell_facts:204")
		return
	LapSpy_shell_facts.lap("shell_facts:205")
	boundary[KIND] = "none"

func open_to_unclaimed(catalogue: MapCatalogue, overlay: MapOverlay, side: int, piece: Dictionary, boundary: Dictionary) -> void:
	LapSpy_shell_facts.lap("shell_facts:208")
	if not bool(piece.get("unclaimed", false)) or indoor or bool(boundary[OPENING]) or bool(boundary[DOOR]):
		LapSpy_shell_facts.lap("shell_facts:209")
		return
	LapSpy_shell_facts.lap("shell_facts:210")
	if BakedRooms.on_side(catalogue, id, "stated", side) or bool(boundary.get("town_edge", false)) or bool(boundary.get("town_side", false)):
		LapSpy_shell_facts.lap("shell_facts:211")
		return
	LapSpy_shell_facts.lap("shell_facts:212")
	if (overlay.resolve(catalogue, id).get("side_kinds", {}) as Dictionary).has(Grid.SIDES[side]):
		LapSpy_shell_facts.lap("shell_facts:213")
		return
	LapSpy_shell_facts.lap("shell_facts:214")
	if SidePieces.closed_arrival(catalogue, id, side):
		LapSpy_shell_facts.lap("shell_facts:215")
		return
	LapSpy_shell_facts.lap("shell_facts:216")
	boundary[KIND] = "none"
	LapSpy_shell_facts.lap("shell_facts:217")
	boundary[MOUTH] = false

func open_to_envelope(catalogue: MapCatalogue, overlay: MapOverlay, across: Array, boundary: Dictionary) -> void:
	LapSpy_shell_facts.lap("shell_facts:220")
	if overlay == null or bool(boundary.get(DOOR, false)):
		LapSpy_shell_facts.lap("shell_facts:221")
		return
	LapSpy_shell_facts.lap("shell_facts:222")
	var place: String = MapRoomView.envelope_place(catalogue, overlay, id)
	LapSpy_shell_facts.lap("shell_facts:223")
	if place.is_empty():
		LapSpy_shell_facts.lap("shell_facts:224")
		return
	LapSpy_shell_facts.lap("shell_facts:225")
	var others: Array[String] = []
	LapSpy_shell_facts.lap("shell_facts:226")
	for other: Variant in across:
		LapSpy_shell_facts.lap("shell_facts:227")
		if str(other) != id:
			LapSpy_shell_facts.lap("shell_facts:228")
			others.append(str(other))
	LapSpy_shell_facts.lap("shell_facts:229")
	if others.is_empty():
		LapSpy_shell_facts.lap("shell_facts:230")
		if bool(boundary.get(OPENING, false)):
			LapSpy_shell_facts.lap("shell_facts:231")
			return
		LapSpy_shell_facts.lap("shell_facts:232")
		boundary["envelope"] = "outer"
	else:
		LapSpy_shell_facts.lap("shell_facts:234")
		for other: String in others:
			LapSpy_shell_facts.lap("shell_facts:235")
			if not catalogue.drawn(other) or MapRoomView.envelope_place(catalogue, overlay, other) != place:
				LapSpy_shell_facts.lap("shell_facts:236")
				return
		LapSpy_shell_facts.lap("shell_facts:237")
		boundary["envelope"] = "joined"
		LapSpy_shell_facts.lap("shell_facts:238")
		boundary[OPENING] = true
	LapSpy_shell_facts.lap("shell_facts:239")
	boundary[KIND] = "none"
	LapSpy_shell_facts.lap("shell_facts:240")
	boundary[MOUTH] = false
	LapSpy_shell_facts.lap("shell_facts:241")
	boundary["named"] = false

func open_wide(catalogue: MapCatalogue, overlay: MapOverlay, boundary: Dictionary, across: Array) -> bool:
	LapSpy_shell_facts.lap("shell_facts:244")
	if not bool(boundary.get(OPENING, false)) or bool(boundary.get(DOOR, false)) or bool(boundary.get(MOUTH, false)) \
			or bool(boundary.get("named", false)):
		LapSpy_shell_facts.lap("shell_facts:246")
		return false
	LapSpy_shell_facts.lap("shell_facts:247")
	if envelope_joined(catalogue, overlay, across):
		LapSpy_shell_facts.lap("shell_facts:248")
		return true
	LapSpy_shell_facts.lap("shell_facts:249")
	if indoor or sky != BakedRooms.OPEN:
		LapSpy_shell_facts.lap("shell_facts:250")
		return false
	LapSpy_shell_facts.lap("shell_facts:251")
	for other: Variant in across:
		LapSpy_shell_facts.lap("shell_facts:252")
		if str(other) == id or not catalogue.drawn(str(other)):
			LapSpy_shell_facts.lap("shell_facts:253")
			continue
		LapSpy_shell_facts.lap("shell_facts:254")
		if BakedRooms.indoor(catalogue, str(other)) or BakedRooms.look_sky(catalogue, str(other)) != BakedRooms.OPEN:
			LapSpy_shell_facts.lap("shell_facts:255")
			return false
	LapSpy_shell_facts.lap("shell_facts:256")
	return true

func envelope_joined(catalogue: MapCatalogue, overlay: MapOverlay, across: Array) -> bool:
	LapSpy_shell_facts.lap("shell_facts:259")
	if overlay == null:
		LapSpy_shell_facts.lap("shell_facts:260")
		return false
	LapSpy_shell_facts.lap("shell_facts:261")
	var place: String = MapRoomView.envelope_place(catalogue, overlay, id)
	LapSpy_shell_facts.lap("shell_facts:262")
	if place.is_empty():
		LapSpy_shell_facts.lap("shell_facts:263")
		return false
	LapSpy_shell_facts.lap("shell_facts:264")
	for other: Variant in across:
		LapSpy_shell_facts.lap("shell_facts:265")
		if str(other) != id and catalogue.drawn(str(other)) and MapRoomView.envelope_place(catalogue, overlay, str(other)) == place:
			LapSpy_shell_facts.lap("shell_facts:266")
			return true
	LapSpy_shell_facts.lap("shell_facts:267")
	return false

func neighbouring_building(catalogue: MapCatalogue, index: BuildingIndex, side: int, across: Variant = null) -> bool:
	LapSpy_shell_facts.lap("shell_facts:270")
	if index == null:
		LapSpy_shell_facts.lap("shell_facts:271")
		return false
	LapSpy_shell_facts.lap("shell_facts:272")
	for neighbor: String in (across if across is Array else catalogue.layout.beside(id, side)):
		LapSpy_shell_facts.lap("shell_facts:273")
		if not index.key_of(neighbor).is_empty():
			LapSpy_shell_facts.lap("shell_facts:274")
			return true
	LapSpy_shell_facts.lap("shell_facts:275")
	if not SpaceRead.building_beside(catalogue.layout, id, side):
		LapSpy_shell_facts.lap("shell_facts:276")
		return false
	LapSpy_shell_facts.lap("shell_facts:277")
	return DiscoveryPolicy.of(catalogue).building_drawn(catalogue, catalogue.layout.frame_of(id), catalogue.layout.cell_of(id) + Grid.OFFSETS[side])

func side_kit(catalogue: MapCatalogue, overlay: MapOverlay, beside: Array) -> String:
	LapSpy_shell_facts.lap("shell_facts:280")
	var across: Dictionary = RoomMaterials.wearing_of(catalogue, overlay, beside)
	LapSpy_shell_facts.lap("shell_facts:281")
	return WallKits.side_kit(wall_kit, walls_roofed, str(across.get(RoomMaterials.WEARS, "")), bool(across.get(RoomMaterials.ROOFED, false)))
