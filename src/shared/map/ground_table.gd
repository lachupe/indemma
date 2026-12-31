class_name GroundTable
extends RefCounted
const LapSpy_ground_table = preload("res://tools/lap_spy.gd")

const KIND_BITS: int = 4

const KIND_MASK: int = 15

const MARSH_STEPS: int = 10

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
	LapSpy_ground_table.lap("ground_table:28")
	return Rect2(rects[row * 2], rects[row * 2 + 1])

static func of(catalogue: MapCatalogue, layout: MapLayout) -> GroundTable:
	LapSpy_ground_table.lap("ground_table:31")
	var table: GroundTable = of_rows(layout.room_rows, layout.ground.marshiness)
	LapSpy_ground_table.lap("ground_table:32")
	table.catalogue = catalogue
	LapSpy_ground_table.lap("ground_table:33")
	table.layout = layout
	LapSpy_ground_table.lap("ground_table:34")
	table.version = layout.version
	LapSpy_ground_table.lap("ground_table:35")
	return table

static func kind_code(id: String, kind: int, marshiness: Callable) -> int:
	LapSpy_ground_table.lap("ground_table:38")
	var marsh: float = marshiness.call(id) if kind == GroundKinds.TYPES["SHALLOW"] else 0.0
	LapSpy_ground_table.lap("ground_table:39")
	return kind | (roundi(clampf(marsh, 0.0, 1.0) * MARSH_STEPS) << KIND_BITS)

static func of_rows(source: RoomRowsFile, marshiness: Callable) -> GroundTable:
	LapSpy_ground_table.lap("ground_table:42")
	var started: int = Time.get_ticks_usec()
	LapSpy_ground_table.lap("ground_table:43")
	var table := GroundTable.new()
	LapSpy_ground_table.lap("ground_table:44")
	for id: String in source.rooms:
		LapSpy_ground_table.lap("ground_table:45")
		table.rank_of[id] = source.rank(id)
	LapSpy_ground_table.lap("ground_table:46")
	table.rank_count = source.rank_count
	LapSpy_ground_table.lap("ground_table:47")
	table.level_rooms = source.level_rooms()
	LapSpy_ground_table.lap("ground_table:48")
	var ids: PackedStringArray = table.level_rooms.get(0, PackedStringArray())
	LapSpy_ground_table.lap("ground_table:49")
	table.ids = ids
	LapSpy_ground_table.lap("ground_table:50")
	var count: int = ids.size()
	LapSpy_ground_table.lap("ground_table:51")
	table.rects.resize(count * 2)
	LapSpy_ground_table.lap("ground_table:52")
	table.colours.resize(count)
	LapSpy_ground_table.lap("ground_table:53")
	table.kinds.resize(count)
	LapSpy_ground_table.lap("ground_table:54")
	table.roads.resize(count)
	LapSpy_ground_table.lap("ground_table:55")
	table.secret.resize(count)
	LapSpy_ground_table.lap("ground_table:56")
	table.secret_sides.resize(count)
	LapSpy_ground_table.lap("ground_table:57")
	table.ranks.resize(count)
	LapSpy_ground_table.lap("ground_table:58")
	for row: int in range(count):
		LapSpy_ground_table.lap("ground_table:59")
		var id: String = ids[row]
		LapSpy_ground_table.lap("ground_table:60")
		table.rows[id] = row
		LapSpy_ground_table.lap("ground_table:61")
		var at: Rect2 = source.rect(id)
		LapSpy_ground_table.lap("ground_table:62")
		table.rects[row * 2] = at.position
		LapSpy_ground_table.lap("ground_table:63")
		table.rects[row * 2 + 1] = at.size
		LapSpy_ground_table.lap("ground_table:64")
		var ground: Array = source.tile_ground(id)
		LapSpy_ground_table.lap("ground_table:65")
		table.colours[row] = ground[0]
		LapSpy_ground_table.lap("ground_table:66")
		table.kinds[row] = kind_code(id, TypedRead.int_val(ground[1]), marshiness)
		LapSpy_ground_table.lap("ground_table:67")
		table.roads[row] = ground[2]
		LapSpy_ground_table.lap("ground_table:68")
		table.secret[row] = 1 if ground[3] else 0
		LapSpy_ground_table.lap("ground_table:69")
		table.secret_sides[row] = source.secret_sides(id)
		LapSpy_ground_table.lap("ground_table:70")
		table.ranks[row] = table.rank_of[id]
	LapSpy_ground_table.lap("ground_table:71")
	table.stats["rooms"] = count
	LapSpy_ground_table.lap("ground_table:72")
	table.stats["ms"] = (Time.get_ticks_usec() - started) / 1000.0
	LapSpy_ground_table.lap("ground_table:73")
	return table

static func known_roads(widths: Color, id: String, sides: int, enabled: bool, secrets: Dictionary) -> Color:
	LapSpy_ground_table.lap("ground_table:76")
	if not enabled or sides == 0:
		LapSpy_ground_table.lap("ground_table:77")
		return widths
	LapSpy_ground_table.lap("ground_table:78")
	var known: Color = widths
	LapSpy_ground_table.lap("ground_table:79")
	var found: Dictionary = secrets.get(id, {})
	LapSpy_ground_table.lap("ground_table:80")
	for side: int in range(4):
		LapSpy_ground_table.lap("ground_table:81")
		if sides & (1 << side) and not found.has(Grid.SIDES[side]):
			LapSpy_ground_table.lap("ground_table:82")
			known[side] = 0.0
	LapSpy_ground_table.lap("ground_table:83")
	return known

static func pose_of(rect: Rect2, storey: int, origin: Vector3i) -> Transform3D:
	LapSpy_ground_table.lap("ground_table:86")
	var middle: Vector2 = rect.get_center() - Vector2(origin.x, origin.y)
	LapSpy_ground_table.lap("ground_table:87")
	var center := Vector3(middle.x * Grid.SIZE, (storey - origin.z) * Grid.LEVEL_HEIGHT, -middle.y * Grid.SIZE)
	LapSpy_ground_table.lap("ground_table:88")
	var basis: Basis = Basis.IDENTITY if rect.size == Vector2.ONE else Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y))
	LapSpy_ground_table.lap("ground_table:89")
	return Transform3D(basis, center)

static func half_extent(pose: Transform3D) -> Vector3:
	LapSpy_ground_table.lap("ground_table:92")
	return (pose.basis * Vector3(Grid.SIZE / 2.0, 0.0, Grid.SIZE / 2.0)).abs()

static func batch(table: GroundTable, origin: Vector3i, enabled: bool, visited: Dictionary, secrets: Dictionary) -> Dictionary:
	LapSpy_ground_table.lap("ground_table:95")
	var started: int = Time.get_ticks_usec()
	LapSpy_ground_table.lap("ground_table:96")
	var ids: PackedStringArray = table.ids
	LapSpy_ground_table.lap("ground_table:97")
	var rects: PackedVector2Array = table.rects
	LapSpy_ground_table.lap("ground_table:98")
	var colours: PackedColorArray = table.colours
	LapSpy_ground_table.lap("ground_table:99")
	var roads: PackedColorArray = table.roads
	LapSpy_ground_table.lap("ground_table:100")
	var secret: PackedByteArray = table.secret
	LapSpy_ground_table.lap("ground_table:101")
	var count: int = ids.size()
	LapSpy_ground_table.lap("ground_table:102")
	var buffer := PackedFloat32Array()
	LapSpy_ground_table.lap("ground_table:103")
	buffer.resize(count * GroundKinds.STRIDE)
	LapSpy_ground_table.lap("ground_table:104")
	var transforms: Array[Transform3D] = []
	LapSpy_ground_table.lap("ground_table:105")
	transforms.resize(count)
	LapSpy_ground_table.lap("ground_table:106")
	var fogged: Dictionary[String, bool] = {}
	LapSpy_ground_table.lap("ground_table:107")
	var secret_roads: Dictionary[String, Color] = {}
	LapSpy_ground_table.lap("ground_table:108")
	var low := Vector3.INF
	LapSpy_ground_table.lap("ground_table:109")
	var high := -Vector3.INF
	LapSpy_ground_table.lap("ground_table:110")
	var shown_low := Vector3.INF
	LapSpy_ground_table.lap("ground_table:111")
	var shown_high := -Vector3.INF
	LapSpy_ground_table.lap("ground_table:112")
	var none := Basis.from_scale(Vector3.ONE * GroundKinds.HIDDEN_SCALE)
	LapSpy_ground_table.lap("ground_table:113")
	for row: int in range(count):
		LapSpy_ground_table.lap("ground_table:114")
		var id: String = ids[row]
		LapSpy_ground_table.lap("ground_table:115")
		var pose: Transform3D = pose_of(Rect2(rects[row * 2], rects[row * 2 + 1]), 0, origin)
		LapSpy_ground_table.lap("ground_table:116")
		transforms[row] = pose
		LapSpy_ground_table.lap("ground_table:117")
		var half: Vector3 = half_extent(pose)
		LapSpy_ground_table.lap("ground_table:118")
		var centre: Vector3 = pose.origin
		LapSpy_ground_table.lap("ground_table:119")
		low = low.min(centre - half)
		LapSpy_ground_table.lap("ground_table:120")
		high = high.max(centre + half)
		LapSpy_ground_table.lap("ground_table:121")
		var basis: Basis = pose.basis
		LapSpy_ground_table.lap("ground_table:122")
		if enabled and not visited.has(id):
			LapSpy_ground_table.lap("ground_table:123")
			fogged[id] = true
			LapSpy_ground_table.lap("ground_table:124")
			basis = none
		else:
			LapSpy_ground_table.lap("ground_table:126")
			shown_low = shown_low.min(centre - half)
			LapSpy_ground_table.lap("ground_table:127")
			shown_high = shown_high.max(centre + half)
		LapSpy_ground_table.lap("ground_table:128")
		var widths: Color = roads[row]
		LapSpy_ground_table.lap("ground_table:129")
		if secret[row] != 0:
			LapSpy_ground_table.lap("ground_table:130")
			secret_roads[id] = widths
			LapSpy_ground_table.lap("ground_table:131")
			widths = known_roads(widths, id, table.secret_sides[row], enabled, secrets)
		LapSpy_ground_table.lap("ground_table:132")
		var tint: Color = colours[row]
		LapSpy_ground_table.lap("ground_table:133")
		var at: int = row * GroundKinds.STRIDE
		LapSpy_ground_table.lap("ground_table:134")
		buffer[at] = basis.x.x
		LapSpy_ground_table.lap("ground_table:135")
		buffer[at + 1] = basis.y.x
		LapSpy_ground_table.lap("ground_table:136")
		buffer[at + 2] = basis.z.x
		LapSpy_ground_table.lap("ground_table:137")
		buffer[at + 3] = centre.x
		LapSpy_ground_table.lap("ground_table:138")
		buffer[at + 4] = basis.x.y
		LapSpy_ground_table.lap("ground_table:139")
		buffer[at + 5] = basis.y.y
		LapSpy_ground_table.lap("ground_table:140")
		buffer[at + 6] = basis.z.y
		LapSpy_ground_table.lap("ground_table:141")
		buffer[at + 7] = centre.y
		LapSpy_ground_table.lap("ground_table:142")
		buffer[at + 8] = basis.x.z
		LapSpy_ground_table.lap("ground_table:143")
		buffer[at + 9] = basis.y.z
		LapSpy_ground_table.lap("ground_table:144")
		buffer[at + 10] = basis.z.z
		LapSpy_ground_table.lap("ground_table:145")
		buffer[at + 11] = centre.z
		LapSpy_ground_table.lap("ground_table:146")
		buffer[at + 12] = tint.r
		LapSpy_ground_table.lap("ground_table:147")
		buffer[at + 13] = tint.g
		LapSpy_ground_table.lap("ground_table:148")
		buffer[at + 14] = tint.b
		LapSpy_ground_table.lap("ground_table:149")
		buffer[at + 15] = tint.a
		LapSpy_ground_table.lap("ground_table:150")
		buffer[at + 16] = widths.r
		LapSpy_ground_table.lap("ground_table:151")
		buffer[at + 17] = widths.g
		LapSpy_ground_table.lap("ground_table:152")
		buffer[at + 18] = widths.b
		LapSpy_ground_table.lap("ground_table:153")
		buffer[at + 19] = widths.a
	LapSpy_ground_table.lap("ground_table:154")
	var kept_colours: PackedColorArray = colours.duplicate()
	LapSpy_ground_table.lap("ground_table:155")
	var kept_roads: PackedColorArray = roads.duplicate()
	LapSpy_ground_table.lap("ground_table:156")
	var kept_kinds: PackedByteArray = table.kinds.duplicate()
	LapSpy_ground_table.lap("ground_table:157")
	var digest: int = [ids, kept_colours, kept_roads, kept_kinds, secret_roads.keys()].hash()
	LapSpy_ground_table.lap("ground_table:158")
	return {"buffer": buffer, "transforms": transforms, "indices": table.rows.duplicate(), "colours": kept_colours,
		"roads": kept_roads, "kinds": kept_kinds, "rects": rects.duplicate(), "secret_roads": secret_roads,
		"minimum": low, "maximum": high, "low": shown_low, "high": shown_high, "fogged": fogged, "digest": digest,
		"us": Time.get_ticks_usec() - started}

static func foot_roads(cells: Array, beside: Array, roads_of: Callable) -> Dictionary:
	LapSpy_ground_table.lap("ground_table:164")
	var result: Dictionary = {}
	LapSpy_ground_table.lap("ground_table:165")
	for at: int in range(cells.size()):
		LapSpy_ground_table.lap("ground_table:166")
		var cell: Vector3i = cells[at]
		LapSpy_ground_table.lap("ground_table:167")
		var widths := Color(0, 0, 0, 0)
		LapSpy_ground_table.lap("ground_table:168")
		var sides: Array = beside[at]
		LapSpy_ground_table.lap("ground_table:169")
		for side: int in range(4):
			LapSpy_ground_table.lap("ground_table:170")
			var rooms: PackedStringArray = sides[side]
			LapSpy_ground_table.lap("ground_table:171")
			for room: String in rooms:
				LapSpy_ground_table.lap("ground_table:172")
				var theirs: Color = roads_of.call(room)
				LapSpy_ground_table.lap("ground_table:173")
				var width: float = theirs[(side + 2) % 4]
				LapSpy_ground_table.lap("ground_table:174")
				if not is_nan(width) and width > 0.0:
					LapSpy_ground_table.lap("ground_table:175")
					widths[side] = width
		LapSpy_ground_table.lap("ground_table:176")
		if widths != Color(0, 0, 0, 0):
			LapSpy_ground_table.lap("ground_table:177")
			result[cell] = widths
	LapSpy_ground_table.lap("ground_table:178")
	return result

static func table_roads(table: GroundTable, hidden: bool = false, visited: Dictionary = {}) -> Callable:
	LapSpy_ground_table.lap("ground_table:181")
	var rows: Dictionary = table.rows
	LapSpy_ground_table.lap("ground_table:182")
	if rows.is_empty():
		LapSpy_ground_table.lap("ground_table:183")
		rows = {}
		LapSpy_ground_table.lap("ground_table:184")
		for row: int in range(table.ids.size()):
			LapSpy_ground_table.lap("ground_table:185")
			rows[table.ids[row]] = row
	LapSpy_ground_table.lap("ground_table:186")
	return func(id: String) -> Color:
		LapSpy_ground_table.lap("ground_table:187")
		var row: int = TypedRead.int_of(rows, id, -1)
		LapSpy_ground_table.lap("ground_table:188")
		if row < 0 or table.secret[row] != 0 or (hidden and not visited.has(id)):
			LapSpy_ground_table.lap("ground_table:189")
			return Color(0, 0, 0, 0)
		LapSpy_ground_table.lap("ground_table:190")
		return table.roads[row]

static func data_roads(catalogue: MapCatalogue) -> Callable:
	LapSpy_ground_table.lap("ground_table:193")
	return func(id: String) -> Color:
		LapSpy_ground_table.lap("ground_table:194")
		if not catalogue.room_table.has(id):
			LapSpy_ground_table.lap("ground_table:195")
			return Color(0, 0, 0, 0)
		LapSpy_ground_table.lap("ground_table:196")
		var ground: Array = catalogue.layout.room_rows.tile_ground(id)
		LapSpy_ground_table.lap("ground_table:197")
		return Color(0, 0, 0, 0) if TypedRead.flag_of(ground[3]) else ground[2]
