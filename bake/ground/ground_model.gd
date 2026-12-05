class_name GroundModel
extends RefCounted


const COLOURS: Dictionary = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f", "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361", "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}
const COLOUR_NONE: String = "73796c"
const HIDDEN_SCALE: float = 0.000001
const STRIDE: int = 20
const NOT_LISTED: int = -1000000

class GroundInput:
	extends RefCounted
	var layout: MapLayout = null
	var catalogue: MapCatalogue = null
	var offsets: Dictionary[String, PackedByteArray] = {}
	var cells: Dictionary[String, Vector2i] = {}
	var sensitive: Dictionary[String, Dictionary] = {}
	var stats: Dictionary = {}
	var table: GroundTable = null

	func offsets_at(id: String, cell: Vector2i, enabled: bool, secrets: Dictionary) -> PackedByteArray:
		if not offsets.has(id):
			return PackedByteArray()
		if not cells.has(id) or cells[id] != cell:
			return PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
		if sensitive.has(id):
			return RoadFacts.offsets(sensitive[id], enabled, secrets)
		return offsets[id]

	func carried(to: MapLayout, ids: PackedStringArray) -> GroundInput:
		var next := GroundInput.new()
		next.layout = to
		next.catalogue = catalogue
		next.offsets = offsets.duplicate()
		next.cells = cells.duplicate()
		next.sensitive = sensitive.duplicate()
		for id: String in ids:
			next.offsets.erase(id)
			next.cells.erase(id)
			next.sensitive.erase(id)
		next.stats = stats
		return next

class GroundTable:
	extends RefCounted
	var catalogue: MapCatalogue = null
	var layout: MapLayout = null
	var version: int = -1
	var overlay: MapOverlay = null
	var ground_overlay: MapOverlay = null
	var ids: PackedStringArray = []
	var rows: Dictionary[String, int] = {}
	var rects: PackedVector2Array = []
	var colours: PackedColorArray = []
	var kinds: PackedByteArray = []
	var roads: PackedColorArray = []
	var secret: PackedByteArray = []
	var secret_sides: PackedByteArray = []
	var ranks: PackedInt32Array = []
	var rank_count: int = 0
	var level_rooms: Dictionary[int, PackedStringArray] = {}
	var rank_of: Dictionary[String, int] = {}
	var realised: Dictionary[String, int] = {}
	var realised_storey: Dictionary[String, int] = {}
	var stats: Dictionary = {}

	func rect(row: int) -> Rect2:
		return Rect2(rects[row * 2], rects[row * 2 + 1])

class PathRow:
	extends RefCounted
	var from: String = ""
	var to: String = ""
	var doors: Array = []
	var cells: Array[Vector2i] = []
	var roads: PackedColorArray = []
	var offsets: Array[PackedByteArray] = []

static func path_rows(catalogue: MapCatalogue, layout: MapLayout) -> Array[PathRow]:
	var rows: Array[PathRow] = []
	var seen: Dictionary[PathRecord, bool] = {}
	var width: float = float(WayShape.TRAIL["width"])
	for key: String in layout.paths:
		var record: PathRecord = layout.paths[key]
		if seen.has(record):
			continue
		seen[record] = true
		if record.river or record.cells.is_empty() or record.crossings.size() != record.cells.size() + 1:
			continue
		if not catalogue.rooms.has(record.from) or not catalogue.rooms.has(record.to) \
				or listed_storey(layout, record.from) != 0 or listed_storey(layout, record.to) != 0:
			continue
		var row := PathRow.new()
		row.from = record.from
		row.to = record.to
		if MapPresentation.secret_door((catalogue.rooms[record.from]["exits"] as Dictionary).get(record.dir, {})):
			row.doors.append([record.from, record.dir])
		for index: int in range(record.cells.size()):
			var coming: PathRecord.Crossing = record.crossings[index]
			var leaving: PathRecord.Crossing = record.crossings[index + 1]
			var widths := Color(0, 0, 0, 0)
			var bytes := PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
			var into: int = (coming.side + 2) % 4
			widths[into] = width
			bytes[into] = path_offset_byte(into, coming.offset, width)
			widths[leaving.side] = width
			bytes[leaving.side] = path_offset_byte(leaving.side, leaving.offset, width)
			row.cells.append(record.cells[index])
			row.roads.append(widths)
			row.offsets.append(bytes)
		rows.append(row)
	return rows

const PATH_CORNER_CLEAR: float = PathRecord.CORNER_CLEAR

static func path_offset_byte(side: int, offset: float, width: float) -> int:
	var units: float = offset * Grid.SIZE
	if side % 2 == 0:
		units = -units
	var reach: float = maxf(Grid.SIZE * 0.5 - width * 0.5 - PATH_CORNER_CLEAR, 0.0)
	units = clampf(units, -reach, reach)
	return clampi(roundi(units * RoadFacts.OFFSET_STEP) + RoadFacts.OFFSET_ZERO, 0, 255)

static func path_shown(row: PathRow, enabled: bool, visited: Dictionary, secrets: Dictionary) -> bool:
	if not enabled:
		return true
	if not visited.has(row.from) or not visited.has(row.to):
		return false
	for door: Array in row.doors:
		if not (secrets.get(str(door[0]), {}) as Dictionary).has(str(door[1])):
			return false
	return true

class FrameMeter:
	extends RefCounted
	const LIMIT_USEC: int = 25000
	var frame: int = -1
	var spent: int = 0
	var most: int = 0
	var over: int = 0
	var total: int = 0
	var _depth: int = 0
	var _started: int = 0

	func begin() -> void:
		if _depth == 0:
			_started = Time.get_ticks_usec()
		_depth += 1

	func end() -> void:
		_depth -= 1
		if _depth == 0:
			add(Time.get_ticks_usec() - _started)

	func add(usec: int) -> void:
		var now: int = Engine.get_process_frames()
		if now != frame:
			frame = now
			spent = 0
		var was_over: bool = spent > LIMIT_USEC
		spent += usec
		total += usec
		most = maxi(most, spent)
		if spent > LIMIT_USEC and not was_over:
			over += 1

	func reset() -> void:
		frame = -1
		spent = 0
		most = 0
		over = 0
		total = 0

static func prepare(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay) -> GroundInput:
	if layout == null or catalogue == null:
		return null
	var input: GroundInput = prepare_for(catalogue, layout)
	if overlay != null:
		add_table(input, overlay)
	return input

static func add_table(input: GroundInput, overlay: MapOverlay) -> void:
	var table: GroundTable = table_for(input.catalogue, input.layout, overlay)
	input.stats["table_ms"] = table.stats.get("ms", 0.0)
	if table.stats.has("error"):
		input.stats["table_error"] = table.stats["error"]
		return
	input.table = table

const WARM_ROOMS: int = 64

static func warm_stage(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay) -> void:
	var data: Dictionary = overlay.data if overlay != null else {}
	var left: int = WARM_ROOMS
	for id: String in catalogue.rooms:
		listed_storey(layout, id)
		layout.rect_of(id)
		room_ground(catalogue, data, id)
		secret_sides(catalogue, id)
		RoadFacts.has_secret(catalogue, id)
		if not is_same(RoadFacts.centred_cell(layout, id), null):
			var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
			if not shot.is_empty():
				RoadFacts.offsets(shot)
		left -= 1
		if left <= 0:
			break

static func prepare_for(catalogue: MapCatalogue, layout: MapLayout) -> GroundInput:
	var input := GroundInput.new()
	input.layout = layout
	input.catalogue = catalogue
	var started: int = Time.get_ticks_usec()
	var zero := PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
	var facts: Array[Dictionary] = []
	var left: int = 0
	for id: String in road_rooms(catalogue, layout):
		var cell: Variant = RoadFacts.centred_cell(layout, id)
		if cell == null:
			input.offsets[id] = zero
			continue
		var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
		if shot.is_empty():
			left += 1
			continue
		input.cells[id] = cell
		facts.append(shot)
	var snapshot_us: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for shot: Dictionary in facts:
		var id: String = shot["id"]
		input.offsets[id] = RoadFacts.offsets(shot)
		if not (shot["near"] as PackedStringArray).is_empty():
			input.sensitive[id] = shot
	input.stats = {"rooms": input.offsets.size(), "centred": facts.size(), "sensitive": input.sensitive.size(), "left": left,
		"snapshot_ms": snapshot_us / 1000.0, "offsets_ms": (Time.get_ticks_usec() - started) / 1000.0}
	return input

static func road_rooms(catalogue: MapCatalogue, layout: MapLayout) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		var any: bool = false
		var road: int = -1
		for side: String in RoadFacts.SIDES:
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


static func listed_storey(layout: MapLayout, id: String) -> int:
	if layout.frame_of(id) != MapLayout.WORLD or layout.deathtrap(id) or layout.storey_in_space(id) != 0:
		return NOT_LISTED
	return layout.storey_of(id)

static func room_ground(catalogue: MapCatalogue, data: Dictionary, key: String) -> Array:
	var terrain: String = PlaceFloor.terrain_of(catalogue, key)
	var colour: Variant = COLOURS.get(terrain, COLOUR_NONE)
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
	return [tint, int(GroundEdges.TYPES.get(terrain, 0)), widths, secret_road]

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

static func known_roads(widths: Color, id: String, sides: int, enabled: bool, secrets: Dictionary) -> Color:
	if not enabled or sides == 0:
		return widths
	var known: Color = widths
	var found: Dictionary = secrets.get(id, {})
	for side: int in range(4):
		if sides & (1 << side) and not found.has(Grid.SIDES[side]):
			known[side] = 0.0
	return known

static func pose_of(rect: Rect2, storey: int, origin: Vector3i) -> Transform3D:
	var middle: Vector2 = rect.get_center() - Vector2(origin.x, origin.y)
	var center := Vector3(middle.x * Grid.SIZE, (storey - origin.z) * Grid.LEVEL_HEIGHT, -middle.y * Grid.SIZE)
	var basis: Basis = Basis.IDENTITY if rect.size == Vector2.ONE else Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y))
	return Transform3D(basis, center)

static func half_extent(pose: Transform3D) -> Vector3:
	return (pose.basis * Vector3(Grid.SIZE / 2.0, 0.0, Grid.SIZE / 2.0)).abs()

static func table_for(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay) -> GroundTable:
	var started: int = Time.get_ticks_usec()
	var table := GroundTable.new()
	table.catalogue = catalogue
	table.layout = layout
	table.version = layout.version
	table.overlay = overlay
	table.ground_overlay = GroundDiff.overlay_snapshot(overlay)
	var sorted: Dictionary[int, Array] = {}
	var rank: int = 0
	for candidate: String in catalogue.rooms:
		table.rank_of[candidate] = rank
		rank += 1
		var storey: int = listed_storey(layout, candidate)
		if storey == NOT_LISTED:
			continue
		if not sorted.has(storey):
			sorted[storey] = []
		sorted[storey].append(candidate)
	table.rank_count = rank
	for z: int in sorted:
		table.level_rooms[z] = PackedStringArray(sorted[z])
	var ids := PackedStringArray(sorted.get(0, []))
	table.ids = ids
	var data: Dictionary = overlay.data
	var count: int = ids.size()
	table.rects.resize(count * 2)
	table.colours.resize(count)
	table.kinds.resize(count)
	table.roads.resize(count)
	table.secret.resize(count)
	table.secret_sides.resize(count)
	table.ranks.resize(count)
	for row: int in range(count):
		var id: String = ids[row]
		table.rows[id] = row
		var rect: Rect2 = layout.rect_of(id)
		table.rects[row * 2] = rect.position
		table.rects[row * 2 + 1] = rect.size
		var ground: Array = room_ground(catalogue, data, id)
		var widths: Color = ground[2]
		if is_nan(widths.r + widths.g + widths.b + widths.a):
			table.stats["error"] = "room %s has a road style the land does not know" % id
			break
		table.colours[row] = ground[0]
		table.kinds[row] = int(ground[1])
		table.roads[row] = widths
		table.secret[row] = 1 if ground[3] else 0
		table.secret_sides[row] = secret_sides(catalogue, id) if ground[3] else 0
		table.ranks[row] = table.rank_of[id]
	var realised: Dictionary = layout.diff_tables()["rooms"]["realised"]
	for id: String in realised:
		table.realised[id] = int(table.rows.get(id, -1))
		table.realised_storey[id] = listed_storey(layout, id)
	table.stats["rooms"] = count
	table.stats["ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return table

static func holds(table: GroundTable) -> bool:
	if table == null or table.layout == null or table.catalogue == null or table.stats.has("error"):
		return false
	var layout: MapLayout = table.layout
	if not is_same(table.catalogue.layout, layout):
		return false
	if layout.version == table.version:
		return true
	var realised: Dictionary = layout.diff_tables()["rooms"]["realised"]
	if realised.size() != table.realised.size():
		return false
	for id: String in realised:
		if not table.realised.has(id) or listed_storey(layout, id) != table.realised_storey[id]:
			return false
		var row: int = table.realised[id]
		if row < 0:
			continue
		var rect: Rect2 = layout.rect_of(id)
		if rect.position != table.rects[row * 2] or rect.size != table.rects[row * 2 + 1]:
			return false
	return true

static func batch(table: GroundTable, origin: Vector3i, enabled: bool, visited: Dictionary, secrets: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var ids: PackedStringArray = table.ids
	var rects: PackedVector2Array = table.rects
	var colours: PackedColorArray = table.colours
	var roads: PackedColorArray = table.roads
	var secret: PackedByteArray = table.secret
	var count: int = ids.size()
	var buffer := PackedFloat32Array()
	buffer.resize(count * STRIDE)
	var transforms: Array[Transform3D] = []
	transforms.resize(count)
	var fogged: Dictionary[String, bool] = {}
	var secret_roads: Dictionary[String, Color] = {}
	var low := Vector3.INF
	var high := -Vector3.INF
	var shown_low := Vector3.INF
	var shown_high := -Vector3.INF
	var none := Basis.from_scale(Vector3.ONE * HIDDEN_SCALE)
	for row: int in range(count):
		var id: String = ids[row]
		var pose: Transform3D = pose_of(Rect2(rects[row * 2], rects[row * 2 + 1]), 0, origin)
		transforms[row] = pose
		var half: Vector3 = half_extent(pose)
		var centre: Vector3 = pose.origin
		low = low.min(centre - half)
		high = high.max(centre + half)
		var basis: Basis = pose.basis
		if enabled and not visited.has(id):
			fogged[id] = true
			basis = none
		else:
			shown_low = shown_low.min(centre - half)
			shown_high = shown_high.max(centre + half)
		var widths: Color = roads[row]
		if secret[row] != 0:
			secret_roads[id] = widths
			widths = known_roads(widths, id, table.secret_sides[row], enabled, secrets)
		var tint: Color = colours[row]
		var at: int = row * STRIDE
		buffer[at] = basis.x.x
		buffer[at + 1] = basis.y.x
		buffer[at + 2] = basis.z.x
		buffer[at + 3] = centre.x
		buffer[at + 4] = basis.x.y
		buffer[at + 5] = basis.y.y
		buffer[at + 6] = basis.z.y
		buffer[at + 7] = centre.y
		buffer[at + 8] = basis.x.z
		buffer[at + 9] = basis.y.z
		buffer[at + 10] = basis.z.z
		buffer[at + 11] = centre.z
		buffer[at + 12] = tint.r
		buffer[at + 13] = tint.g
		buffer[at + 14] = tint.b
		buffer[at + 15] = tint.a
		buffer[at + 16] = widths.r
		buffer[at + 17] = widths.g
		buffer[at + 18] = widths.b
		buffer[at + 19] = widths.a
	var kept_colours: PackedColorArray = colours.duplicate()
	var kept_roads: PackedColorArray = roads.duplicate()
	var kept_kinds: PackedByteArray = table.kinds.duplicate()
	var digest: int = [ids, kept_colours, kept_roads, kept_kinds, secret_roads.keys()].hash()
	return {"buffer": buffer, "transforms": transforms, "indices": table.rows.duplicate(), "colours": kept_colours,
		"roads": kept_roads, "kinds": kept_kinds, "rects": rects.duplicate(), "secret_roads": secret_roads,
		"minimum": low, "maximum": high, "low": shown_low, "high": shown_high, "fogged": fogged, "digest": digest,
		"us": Time.get_ticks_usec() - started}
