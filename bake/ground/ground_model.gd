class_name GroundModel
extends RefCounted


static func road_records(catalogue: MapCatalogue, layout: MapLayout) -> Dictionary:
	var found: Dictionary = {}
	for id: String in road_rooms(catalogue, layout):
		var cell: Variant = RoadFacts.centred_cell(layout, id)
		if cell == null:
			found[id] = {"ro": RoadOffsets.zero()}
			continue
		var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
		if shot.is_empty():
			continue
		var record: Dictionary = {"ro": RoadOffsets.offsets(shot), "rc": cell}
		if not (shot["near"] as PackedStringArray).is_empty():
			record["rs"] = kept_snapshot(shot)
		found[id] = record
	return found

static func kept_snapshot(shot: Dictionary) -> Dictionary:
	var sides: Array = []
	for here: Dictionary in shot["sides"]:
		var kept: Dictionary = here.duplicate()
		var crossings: Array = []
		for at: Vector2 in here["crossing"] as PackedVector2Array:
			crossings.append(null if is_nan(at.x) or is_nan(at.y) else at)
		kept["crossing"] = crossings
		sides.append(kept)
	var result: Dictionary = shot.duplicate()
	result["sides"] = sides
	return result

static func tile_record(catalogue: MapCatalogue, data: Dictionary, id: String) -> Dictionary:
	var ground: Array = room_ground(catalogue, data, id)
	var widths: Color = ground[2]
	if is_nan(widths.r + widths.g + widths.b + widths.a):
		push_error("GroundModel: room %s has a road style the land does not know" % id)
		widths = Color(0, 0, 0, 0)
	var record: Dictionary = {"tt": ground[0], "tk": int(ground[1])}
	if widths != Color(0, 0, 0, 0):
		record["tw"] = widths
	if ground[3]:
		record["ts"] = secret_sides(catalogue, id)
	return record

static func road_rooms(catalogue: MapCatalogue, layout: MapLayout) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		var any: bool = false
		var road: int = -1
		for side: String in RoadOffsets.SIDES:
			if not exits.has(side):
				continue
			var entry: Dictionary = exits[side]
			if entry.is_empty():
				continue
			if (entry.get("flags", []) as Array).has("ROAD"):
				any = true
				break
			if road < 0:
				road = 1 if catalogue.field(id, "terrain", "FIELD") == "ROAD" else 0
			if road == 1:
				any = true
				break
		if any and layout.frame_of(id) == MapLayout.WORLD and not layout.deathtrap(id) and layout.storey_in_space(id) == 0 \
				and layout.storey_of(id) == 0:
			found.append(id)
	return found


static func room_ground(catalogue: MapCatalogue, data: Dictionary, key: String) -> Array:
	var terrain: String = PlaceFloor.terrain_of(catalogue, key)
	var colour: Variant = GroundKinds.COLOURS.get(terrain, GroundKinds.COLOUR_NONE)
	var style: Variant = null
	var styled: bool = false
	var own: Dictionary = {}
	var rooms: Variant = data.get("rooms")
	if rooms is Dictionary and (rooms as Dictionary).has(key):
		own = rooms[key]
	var region: String = ""
	if own.has("region"):
		region = str(own["region"])
	else:
		var areas: Variant = data.get("areas")
		if areas is Dictionary:
			region = str(((areas as Dictionary).get(catalogue.field(key, "area", ""), {}) as Dictionary).get("region", ""))
	for patch: Variant in [(data.get("terrain", {}) as Dictionary).get(terrain), (data.get("regions", {}) as Dictionary).get(region), own]:
		if not patch is Dictionary:
			continue
		if (patch as Dictionary).has("ground_color"):
			colour = patch["ground_color"]
		if (patch as Dictionary).has("road_style"):
			style = patch["road_style"]
			styled = true
	var street_areas: Variant = data.get("areas")
	var street: String = MaterialRule.street_floor(terrain, (street_areas as Dictionary).get(catalogue.field(key, "area", "")) if street_areas is Dictionary else null, own,
		PlacePeople.read_culture(catalogue, key))
	if not street.is_empty() and not WallKitRule.roofed(terrain, own):
		var laid: Dictionary = MaterialRule.street_patch(street, {})
		if laid.has("ground_color") and not own.has("ground_color"):
			colour = laid["ground_color"]
		if laid.has("road_style") and not own.has("road_style"):
			style = laid["road_style"]
			styled = true
	var tint := Color(str(colour))
	var widths := Color(0, 0, 0, 0)
	var secret_road: bool = false
	var exits: Dictionary = catalogue.rooms[key]["exits"]
	for side: int in range(4):
		var entry: Dictionary = exits.get(Grid.SIDES[side], {})
		if entry.is_empty() or (terrain != "ROAD" and not (entry.get("flags", []) as Array).has("ROAD")):
			continue
		var width: float = road_width(catalogue, terrain, entry, style, styled)
		if is_nan(width) or width >= 0.0:
			widths[side] = width
			secret_road = secret_road or MapPresentation.secret_door(entry)
	return [tint, int(GroundKinds.TYPES.get(terrain, 0)), widths, secret_road]

static func road_width(catalogue: MapCatalogue, terrain: String, entry: Dictionary, style: Variant, styled: bool) -> float:
	if not MapPresentation.visible_exit(entry):
		return -1.0
	var road_to_road: bool = false
	if terrain == "ROAD":
		for target: Variant in entry["outgoing"]:
			if catalogue.rooms.has(str(target)) and catalogue.field(str(target), "terrain") == "ROAD":
				road_to_road = true
	if not road_to_road and not "ROAD" in entry["flags"]:
		return -1.0
	var name: String = "dirt" if terrain == "ROAD" else "trail"
	if terrain in ["CITY", "INDOORS"]:
		name = "paved"
	elif terrain in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"]:
		name = "gravel"
	if styled:
		name = str(style)
	if not MapPresentation.ROAD_WIDTH.has(name):
		return NAN
	return float(MapPresentation.ROAD_WIDTH[name])

static func secret_sides(catalogue: MapCatalogue, id: String) -> int:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var bits: int = 0
	for side: int in range(4):
		if MapPresentation.secret_door(exits.get(Grid.SIDES[side], {})):
			bits |= 1 << side
	return bits
