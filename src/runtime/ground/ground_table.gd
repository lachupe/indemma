class_name GroundTable
extends RefCounted


var catalogue: MapCatalogue = null
var layout: MapLayout = null
var version: int = -1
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
var stats: Dictionary = {}

func rect(row: int) -> Rect2:
	return Rect2(rects[row * 2], rects[row * 2 + 1])

static func listed_storey(layout: MapLayout, id: String) -> int:
	if layout.frame_of(id) != MapLayout.WORLD or layout.deathtrap(id) or layout.storey_in_space(id) != 0:
		return GroundKinds.NOT_LISTED
	return layout.storey_of(id)

static func of(catalogue: MapCatalogue) -> GroundTable:
	var started: int = Time.get_ticks_usec()
	var layout: MapLayout = catalogue.layout
	var table := GroundTable.new()
	table.catalogue = catalogue
	table.layout = layout
	table.version = layout.version
	var sorted: Dictionary[int, Array] = {}
	var rank: int = 0
	for candidate: String in catalogue.rooms:
		table.rank_of[candidate] = rank
		rank += 1
		var storey: int = listed_storey(layout, candidate)
		if storey == GroundKinds.NOT_LISTED:
			continue
		if not sorted.has(storey):
			sorted[storey] = []
		sorted[storey].append(candidate)
	table.rank_count = rank
	for z: int in sorted:
		table.level_rooms[z] = PackedStringArray(sorted[z])
	var first: Array = sorted.get(0, [])
	var ids := PackedStringArray(first)
	table.ids = ids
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
		var at: Rect2 = layout.rect_of(id)
		table.rects[row * 2] = at.position
		table.rects[row * 2 + 1] = at.size
		var ground: Array = layout.ground.tile_ground(id)
		table.colours[row] = ground[0]
		table.kinds[row] = TypedRead.int_val(ground[1])
		table.roads[row] = ground[2]
		table.secret[row] = 1 if ground[3] else 0
		table.secret_sides[row] = layout.ground.secret_sides(id)
		table.ranks[row] = table.rank_of[id]
	table.stats["rooms"] = count
	table.stats["ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return table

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

static func batch(table: GroundTable, origin: Vector3i, enabled: bool, visited: Dictionary, secrets: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var ids: PackedStringArray = table.ids
	var rects: PackedVector2Array = table.rects
	var colours: PackedColorArray = table.colours
	var roads: PackedColorArray = table.roads
	var secret: PackedByteArray = table.secret
	var count: int = ids.size()
	var buffer := PackedFloat32Array()
	buffer.resize(count * GroundKinds.STRIDE)
	var transforms: Array[Transform3D] = []
	transforms.resize(count)
	var fogged: Dictionary[String, bool] = {}
	var secret_roads: Dictionary[String, Color] = {}
	var low := Vector3.INF
	var high := -Vector3.INF
	var shown_low := Vector3.INF
	var shown_high := -Vector3.INF
	var none := Basis.from_scale(Vector3.ONE * GroundKinds.HIDDEN_SCALE)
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
		var at: int = row * GroundKinds.STRIDE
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

static func foot_roads(layout: MapLayout, cells: Array, roads_of: Callable, frame: StringName = MapLayout.WORLD) -> Dictionary:
	var result: Dictionary = {}
	for cell: Vector3i in cells:
		var widths := Color(0, 0, 0, 0)
		for side: int in range(4):
			for room: Variant in layout.rooms_at(frame, cell + Grid.OFFSETS[side]):
				var theirs: Color = roads_of.call(str(room))
				var width: float = theirs[(side + 2) % 4]
				if not is_nan(width) and width > 0.0:
					widths[side] = width
		if widths != Color(0, 0, 0, 0):
			result[cell] = widths
	return result

static func table_roads(table: GroundTable, hidden: bool = false, visited: Dictionary = {}) -> Callable:
	var rows: Dictionary = table.rows
	if rows.is_empty():
		rows = {}
		for row: int in range(table.ids.size()):
			rows[table.ids[row]] = row
	return func(id: String) -> Color:
		var row: int = TypedRead.int_of(rows, id, -1)
		if row < 0 or table.secret[row] != 0 or (hidden and not visited.has(id)):
			return Color(0, 0, 0, 0)
		return table.roads[row]

static func data_roads(catalogue: MapCatalogue) -> Callable:
	return func(id: String) -> Color:
		if not catalogue.rooms.has(id):
			return Color(0, 0, 0, 0)
		var ground: Array = catalogue.layout.ground.tile_ground(id)
		return Color(0, 0, 0, 0) if TypedRead.flag_of(ground[3]) else ground[2]
