class_name BakedLayout
extends RefCounted
const LapSpy_baked_layout = preload("res://tools/lap_spy.gd")


const FILE: String = BakeFolder.LAYOUT
const TAG: String = "#"
const FIELD_TABLE: String = "fields"
const OBJECT_TABLE: String = "objects"
const GROUNDS: StringName = &"grounds"
const ROOM_ROWS: String = "room_rows"
const WORLD_CELLS: StringName = &"_world_cells"
const REFERENCE: String = "@"
const CLASS: String = "class"
const VALUE: String = "value"
const WRITER: String = ("run the bake, or pull the world pack of a release that holds the row file; on a checkout whose store holds "
	+ "the layout's pieces: python3 -m bake.layout.transform_layout export --out=DIR (the pieces come from python3 -m bake.layout.transform_layout step)")
const FIELDS: Array[StringName] = [
	&"_world_cells", &"frames", &"claimed", &"places", &"lifted", &"land", &"rects", &"derived", &"rules_census", &"rules_dropped",
	&"rules_source", &"found_moves", &"fit_answers", &"superseded", &"rejected", &"in_world", &"warnings",
	&"version", &"surface_version", &"elevation_groups", &"elevation_counts", &"elevation_version", &"paths", &"paths_drawn", &"doors",
	&"repointed_positions", &"seat_took_prepared", &"falls", &"grounds", &"space_grounds", &"storeys", &"buildings", &"space_facts", &"forest", &"sea_levels", &"framed_sides",
]
const METAS: Array[StringName] = [&"water_flow", &"water_pace"]
const CATALOGUE_FIELDS: Array[StringName] = [&"open_skies", &"house_floors", &"rock_floors", &"laid_floors"]

const _LAYOUTFRAMES = preload("res://src/shared/map/layout_frames.gd")
const _SPACECLAIMS = preload("res://src/shared/map/space_claims.gd")
const _ROOMPLACES = preload("res://src/shared/map/room_places.gd")
const _ROOMLIFTS = preload("res://src/shared/map/room_lifts.gd")
const _LANDSTATE = preload("res://src/shared/map/land_state.gd")
const _ROOMRECTS = preload("res://src/shared/map/room_rects.gd")
const _PATHRECORD = preload("res://src/shared/map/path_record.gd")
const _SPACEDOORS = preload("res://src/shared/map/space_doors.gd")

const CLASSES: Dictionary = {
	"LayoutFrames": _LAYOUTFRAMES,
	"SpaceClaims": _SPACECLAIMS,
	"RoomPlaces": _ROOMPLACES,
	"RoomLifts": _ROOMLIFTS,
	"LandState": _LANDSTATE,
	"RoomRects": _ROOMRECTS,
	"PathRecord": _PATHRECORD,
	"SpaceDoors": _SPACEDOORS,
	"PathRecord.Crossing": _PATHRECORD.Crossing,
}


static func state_of(catalogue: MapCatalogue, refused: Array[String]) -> Dictionary:
	LapSpy_baked_layout.lap("baked_layout:49")
	var layout: MapLayout = catalogue.layout
	LapSpy_baked_layout.lap("baked_layout:50")
	var seen: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:51")
	var fields: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:52")
	for name: StringName in FIELDS:
		LapSpy_baked_layout.lap("baked_layout:53")
		fields[str(name)] = _encode_field(layout.get(name), name, refused, seen)
	LapSpy_baked_layout.lap("baked_layout:54")
	var metas: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:55")
	for name: StringName in METAS:
		LapSpy_baked_layout.lap("baked_layout:56")
		if layout.has_meta(name):
			LapSpy_baked_layout.lap("baked_layout:57")
			metas[str(name)] = _encode_field(layout.get_meta(name), name, refused, seen)
	LapSpy_baked_layout.lap("baked_layout:58")
	var held: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:59")
	for name: StringName in CATALOGUE_FIELDS:
		LapSpy_baked_layout.lap("baked_layout:60")
		held[str(name)] = _encode_field(catalogue.get(name), name, refused, seen)
	LapSpy_baked_layout.lap("baked_layout:61")
	var ids: Array = []
	LapSpy_baked_layout.lap("baked_layout:62")
	ids.append_array(catalogue.room_table.ids())
	LapSpy_baked_layout.lap("baked_layout:63")
	ids.sort()
	LapSpy_baked_layout.lap("baked_layout:64")
	var rows: Dictionary = _encode_field(layout.room_rows.state(), &"room_rows", refused, seen)
	LapSpy_baked_layout.lap("baked_layout:65")
	return {"rooms": catalogue.room_table.size(), "room_ids": ids, "layout": fields, "meta": metas, "catalogue": held, ROOM_ROWS: rows}


static func refused_state(refused: Array[String]) -> String:
	LapSpy_baked_layout.lap("baked_layout:69")
	return _refuse("the layout cannot be baked", refused)


static func _encode_field(value: Variant, name: StringName, refused: Array[String], seen: Dictionary) -> Variant:
	LapSpy_baked_layout.lap("baked_layout:73")
	var before: int = refused.size()
	LapSpy_baked_layout.lap("baked_layout:74")
	var kept: Variant = encode(value, refused, false, seen)
	LapSpy_baked_layout.lap("baked_layout:75")
	for at: int in range(before, refused.size()):
		LapSpy_baked_layout.lap("baked_layout:76")
		refused[at] = "%s: %s" % [name, refused[at]]
	LapSpy_baked_layout.lap("baked_layout:77")
	return kept


static func _refuse(what: String, refused: Array[String]) -> String:
	LapSpy_baked_layout.lap("baked_layout:81")
	var why: String = "%s (%s): %d values BakedLayout cannot hold: %s" % [what, FILE, refused.size(), "; ".join(PackedStringArray(refused.slice(0, 5)))]
	LapSpy_baked_layout.lap("baked_layout:82")
	push_error(why)
	LapSpy_baked_layout.lap("baked_layout:83")
	return why


static func path_in(folder: String) -> String:
	LapSpy_baked_layout.lap("baked_layout:87")
	return folder.path_join(FILE)


static func open(folder: String) -> WorldRows:
	LapSpy_baked_layout.lap("baked_layout:91")
	var path: String = path_in(folder)
	LapSpy_baked_layout.lap("baked_layout:92")
	return WorldRows.open(path, WRITER) if FileAccess.file_exists(path) else null


static func take_neighbours(layout: MapLayout, rows: WorldRows) -> String:
	LapSpy_baked_layout.lap("baked_layout:96")
	layout.neighbours = null
	LapSpy_baked_layout.lap("baked_layout:97")
	var count: int = layout.room_table.size()
	LapSpy_baked_layout.lap("baked_layout:98")
	if not rows.has_head("room_ids") or not rows.head("room_ids") is PackedStringArray:
		LapSpy_baked_layout.lap("baked_layout:99")
		return "%s has no packed room ids: run the bake" % FILE
	LapSpy_baked_layout.lap("baked_layout:100")
	var ids: PackedStringArray = rows.head("room_ids")
	LapSpy_baked_layout.lap("baked_layout:101")
	if count == 0 or count != ids.size():
		LapSpy_baked_layout.lap("baked_layout:102")
		return "%s differs from the packed room count: run the bake" % FILE
	LapSpy_baked_layout.lap("baked_layout:103")
	for row: int in count:
		LapSpy_baked_layout.lap("baked_layout:104")
		if ids[row] != layout.room_table.id_at(row):
			LapSpy_baked_layout.lap("baked_layout:105")
			return "%s differs from the packed room order at %s: run the bake" % [FILE, ids[row]]
	LapSpy_baked_layout.lap("baked_layout:106")
	for name: String in ["neighbour_starts", "neighbours"]:
		LapSpy_baked_layout.lap("baked_layout:107")
		if not rows.has_head(name) or not rows.head(name) is PackedInt32Array:
			LapSpy_baked_layout.lap("baked_layout:108")
			return "%s has no packed %s: run the bake" % [FILE, name]
	LapSpy_baked_layout.lap("baked_layout:109")
	var starts: PackedInt32Array = rows.head("neighbour_starts")
	LapSpy_baked_layout.lap("baked_layout:110")
	var rooms: PackedInt32Array = rows.head("neighbours")
	LapSpy_baked_layout.lap("baked_layout:111")
	if starts.size() != count * 4 + 1 or starts[0] != 0 or starts[-1] != rooms.size():
		LapSpy_baked_layout.lap("baked_layout:112")
		return "%s has incomplete neighbour ranges: run the bake" % FILE
	LapSpy_baked_layout.lap("baked_layout:113")
	for at: int in range(1, starts.size()):
		LapSpy_baked_layout.lap("baked_layout:114")
		if starts[at] < starts[at - 1]:
			LapSpy_baked_layout.lap("baked_layout:115")
			return "%s has reversed neighbour range %d: run the bake" % [FILE, at]
	LapSpy_baked_layout.lap("baked_layout:116")
	for row: int in rooms:
		LapSpy_baked_layout.lap("baked_layout:117")
		if row < 0 or row >= count:
			LapSpy_baked_layout.lap("baked_layout:118")
			return "%s has unknown neighbour row %d: run the bake" % [FILE, row]
	LapSpy_baked_layout.lap("baked_layout:119")
	layout.neighbours = MapLayout.Neighbours.new(layout, starts, rooms)
	LapSpy_baked_layout.lap("baked_layout:120")
	return ""


static func fill(catalogue: MapCatalogue, rows: WorldRows, frozen: bool = false) -> String:
	LapSpy_baked_layout.lap("baked_layout:124")
	if rows == null:
		LapSpy_baked_layout.lap("baked_layout:125")
		return "no baked layout the game can read (%s): %s" % [FILE, WRITER]
	LapSpy_baked_layout.lap("baked_layout:126")
	if not frozen:
		LapSpy_baked_layout.lap("baked_layout:127")
		var ids: PackedStringArray = rows.head("room_ids") if rows.has_head("room_ids") else PackedStringArray()
		LapSpy_baked_layout.lap("baked_layout:128")
		var known: int = 0
		LapSpy_baked_layout.lap("baked_layout:129")
		for id: String in ids:
			LapSpy_baked_layout.lap("baked_layout:130")
			if catalogue.room_table.has(id):
				LapSpy_baked_layout.lap("baked_layout:131")
				known += 1
		LapSpy_baked_layout.lap("baked_layout:132")
		if ids.is_empty() or known * 2 <= ids.size():
			LapSpy_baked_layout.lap("baked_layout:133")
			return "the baked layout (%s) was not made for this map (%d of its %d rooms here): run the bake" % [FILE, known, ids.size()]
	LapSpy_baked_layout.lap("baked_layout:134")
	var layout: MapLayout = catalogue.layout
	LapSpy_baked_layout.lap("baked_layout:135")
	var refused: Array[String] = []
	LapSpy_baked_layout.lap("baked_layout:136")
	var made: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:137")
	rows.keep(FIELD_TABLE, 1)
	LapSpy_baked_layout.lap("baked_layout:138")
	rows.keep(OBJECT_TABLE, 1)
	LapSpy_baked_layout.lap("baked_layout:139")
	for name: StringName in FIELDS:
		LapSpy_baked_layout.lap("baked_layout:140")
		if name == GROUNDS:
			LapSpy_baked_layout.lap("baked_layout:141")
			continue
		LapSpy_baked_layout.lap("baked_layout:142")
		if name == WORLD_CELLS:
			LapSpy_baked_layout.lap("baked_layout:143")
			_put(layout, name, _cells_of(rows.head("world_cells")))
			LapSpy_baked_layout.lap("baked_layout:144")
			continue
		LapSpy_baked_layout.lap("baked_layout:145")
		var field: String = "layout/%s" % name
		LapSpy_baked_layout.lap("baked_layout:146")
		if rows.has(FIELD_TABLE, field):
			LapSpy_baked_layout.lap("baked_layout:147")
			_take(layout, name, rows.row(FIELD_TABLE, field).get(VALUE), rows, refused, made)
	LapSpy_baked_layout.lap("baked_layout:148")
	for name: StringName in METAS:
		LapSpy_baked_layout.lap("baked_layout:149")
		var field: String = "meta/%s" % name
		LapSpy_baked_layout.lap("baked_layout:150")
		if rows.has(FIELD_TABLE, field):
			LapSpy_baked_layout.lap("baked_layout:151")
			layout.set_meta(name, _native(rows.row(FIELD_TABLE, field).get(VALUE), rows, refused, made))
	LapSpy_baked_layout.lap("baked_layout:152")
	for name: StringName in CATALOGUE_FIELDS:
		LapSpy_baked_layout.lap("baked_layout:153")
		var field: String = "catalogue/%s" % name
		LapSpy_baked_layout.lap("baked_layout:154")
		if rows.has(FIELD_TABLE, field):
			LapSpy_baked_layout.lap("baked_layout:155")
			_put(catalogue, name, _native(rows.row(FIELD_TABLE, field).get(VALUE), rows, refused, made))
	LapSpy_baked_layout.lap("baked_layout:156")
	rows.forget(FIELD_TABLE)
	LapSpy_baked_layout.lap("baked_layout:157")
	rows.forget(OBJECT_TABLE)
	LapSpy_baked_layout.lap("baked_layout:158")
	layout.story = HeightStory.read()
	LapSpy_baked_layout.lap("baked_layout:159")
	layout.read_grounds_from(rows)
	LapSpy_baked_layout.lap("baked_layout:160")
	var room_rows: RoomRowsFile = RoomRowsFile.open(rows.path.get_base_dir())
	LapSpy_baked_layout.lap("baked_layout:161")
	if room_rows == null:
		LapSpy_baked_layout.lap("baked_layout:162")
		return "the baked layout has no %s beside it: %s" % [RoomRowsFile.FILE, RoomRowsFile.WRITER]
	LapSpy_baked_layout.lap("baked_layout:163")
	layout.room_rows = room_rows
	LapSpy_baked_layout.lap("baked_layout:164")
	if not refused.is_empty():
		LapSpy_baked_layout.lap("baked_layout:165")
		return _refuse("the baked layout cannot be read", refused)
	LapSpy_baked_layout.lap("baked_layout:166")
	return take_neighbours(layout, rows) if frozen else ""


static func _cells_of(columns: Variant) -> Dictionary:
	LapSpy_baked_layout.lap("baked_layout:170")
	var found: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:171")
	if not columns is Dictionary:
		LapSpy_baked_layout.lap("baked_layout:172")
		return found
	LapSpy_baked_layout.lap("baked_layout:173")
	var cells: PackedInt32Array = columns["cells"]
	LapSpy_baked_layout.lap("baked_layout:174")
	var starts: PackedInt32Array = columns["starts"]
	LapSpy_baked_layout.lap("baked_layout:175")
	var rooms: PackedStringArray = columns["rooms"]
	LapSpy_baked_layout.lap("baked_layout:176")
	for at: int in starts.size() - 1:
		LapSpy_baked_layout.lap("baked_layout:177")
		found[Vector3i(cells[at * 3], cells[at * 3 + 1], cells[at * 3 + 2])] = Array(rooms.slice(starts[at], starts[at + 1]))
	LapSpy_baked_layout.lap("baked_layout:178")
	return found


static func _reference(value: Variant) -> bool:
	LapSpy_baked_layout.lap("baked_layout:182")
	return value is Dictionary and (value as Dictionary).size() == 1 and (value as Dictionary).has(REFERENCE)


static func _native(value: Variant, rows: WorldRows, refused: Array[String], made: Dictionary) -> Variant:
	LapSpy_baked_layout.lap("baked_layout:186")
	if value is Array:
		LapSpy_baked_layout.lap("baked_layout:187")
		var items: Array = value
		LapSpy_baked_layout.lap("baked_layout:188")
		for at: int in items.size():
			LapSpy_baked_layout.lap("baked_layout:189")
			var item: Variant = items[at]
			LapSpy_baked_layout.lap("baked_layout:190")
			if item is Array or item is Dictionary:
				LapSpy_baked_layout.lap("baked_layout:191")
				var held: Variant = _native(item, rows, refused, made)
				LapSpy_baked_layout.lap("baked_layout:192")
				if not is_same(held, item):
					LapSpy_baked_layout.lap("baked_layout:193")
					items[at] = held
		LapSpy_baked_layout.lap("baked_layout:194")
		return items
	LapSpy_baked_layout.lap("baked_layout:195")
	if not value is Dictionary:
		LapSpy_baked_layout.lap("baked_layout:196")
		return value
	LapSpy_baked_layout.lap("baked_layout:197")
	var dictionary: Dictionary = value
	LapSpy_baked_layout.lap("baked_layout:198")
	if _reference(dictionary):
		LapSpy_baked_layout.lap("baked_layout:199")
		return _object(int(dictionary[REFERENCE]), rows, refused, made)
	LapSpy_baked_layout.lap("baked_layout:200")
	for key: Variant in dictionary:
		LapSpy_baked_layout.lap("baked_layout:201")
		var item: Variant = dictionary[key]
		LapSpy_baked_layout.lap("baked_layout:202")
		if item is Array or item is Dictionary:
			LapSpy_baked_layout.lap("baked_layout:203")
			var held: Variant = _native(item, rows, refused, made)
			LapSpy_baked_layout.lap("baked_layout:204")
			if not is_same(held, item):
				LapSpy_baked_layout.lap("baked_layout:205")
				dictionary[key] = held
	LapSpy_baked_layout.lap("baked_layout:206")
	return dictionary


static func _object(id: int, rows: WorldRows, refused: Array[String], made: Dictionary) -> Object:
	LapSpy_baked_layout.lap("baked_layout:210")
	if made.has(id):
		LapSpy_baked_layout.lap("baked_layout:211")
		return made[id]
	LapSpy_baked_layout.lap("baked_layout:212")
	var row: Dictionary = rows.row(OBJECT_TABLE, str(id))
	LapSpy_baked_layout.lap("baked_layout:213")
	var script: Script = _script_of(str(row.get(CLASS, "")))
	LapSpy_baked_layout.lap("baked_layout:214")
	if script == null:
		LapSpy_baked_layout.lap("baked_layout:215")
		refused.append("a stored object of class %s, not in BakedLayout.CLASSES" % str(row.get(CLASS, "")))
		LapSpy_baked_layout.lap("baked_layout:216")
		return null
	LapSpy_baked_layout.lap("baked_layout:217")
	var object: Object = script.new()
	LapSpy_baked_layout.lap("baked_layout:218")
	made[id] = object
	LapSpy_baked_layout.lap("baked_layout:219")
	for name: String in row:
		LapSpy_baked_layout.lap("baked_layout:220")
		if name != CLASS:
			LapSpy_baked_layout.lap("baked_layout:221")
			_put(object, StringName(name), _native(row[name], rows, refused, made))
	LapSpy_baked_layout.lap("baked_layout:222")
	return object


static func encode(value: Variant, refused: Array[String], typed: bool = false, seen: Dictionary = {}) -> Variant:
	LapSpy_baked_layout.lap("baked_layout:226")
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			LapSpy_baked_layout.lap("baked_layout:228")
			return value
		TYPE_FLOAT:
			LapSpy_baked_layout.lap("baked_layout:230")
			return value if is_finite(value) else {TAG: "f", "v": _unfinite(value)}
		TYPE_INT:
			LapSpy_baked_layout.lap("baked_layout:232")
			return value if typed else {TAG: "i", "v": value}
		TYPE_STRING_NAME:
			LapSpy_baked_layout.lap("baked_layout:234")
			return value if typed else {TAG: "n", "v": str(value)}
		TYPE_VECTOR2:
			LapSpy_baked_layout.lap("baked_layout:236")
			return {TAG: "v2", "v": [value.x, value.y]}
		TYPE_VECTOR2I:
			LapSpy_baked_layout.lap("baked_layout:238")
			return {TAG: "v2i", "v": [value.x, value.y]}
		TYPE_VECTOR3:
			LapSpy_baked_layout.lap("baked_layout:240")
			return {TAG: "v3", "v": [value.x, value.y, value.z]}
		TYPE_VECTOR3I:
			LapSpy_baked_layout.lap("baked_layout:242")
			return {TAG: "v3i", "v": [value.x, value.y, value.z]}
		TYPE_VECTOR4:
			LapSpy_baked_layout.lap("baked_layout:244")
			return {TAG: "v4", "v": [value.x, value.y, value.z, value.w]}
		TYPE_COLOR:
			LapSpy_baked_layout.lap("baked_layout:246")
			return {TAG: "c", "v": [value.r, value.g, value.b, value.a]}
		TYPE_PACKED_BYTE_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:248")
			return {TAG: "pb", "v": Array(value)}
		TYPE_PACKED_COLOR_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:250")
			var colours: Array = []
			LapSpy_baked_layout.lap("baked_layout:251")
			for colour: Color in value:
				LapSpy_baked_layout.lap("baked_layout:252")
				colours.append_array([colour.r, colour.g, colour.b, colour.a])
			LapSpy_baked_layout.lap("baked_layout:253")
			return {TAG: "pc", "v": colours}
		TYPE_PACKED_VECTOR3_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:255")
			var points3: Array = []
			LapSpy_baked_layout.lap("baked_layout:256")
			for point: Vector3 in value:
				LapSpy_baked_layout.lap("baked_layout:257")
				points3.append_array([point.x, point.y, point.z])
			LapSpy_baked_layout.lap("baked_layout:258")
			return {TAG: "pv3", "v": points3}
		TYPE_PACKED_VECTOR2_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:260")
			var points: Array = []
			LapSpy_baked_layout.lap("baked_layout:261")
			for point: Vector2 in value:
				LapSpy_baked_layout.lap("baked_layout:262")
				points.append_array([point.x, point.y])
			LapSpy_baked_layout.lap("baked_layout:263")
			return {TAG: "pv2", "v": points}
		TYPE_RECT2:
			LapSpy_baked_layout.lap("baked_layout:265")
			return {TAG: "r2", "v": [value.position.x, value.position.y, value.size.x, value.size.y]}
		TYPE_TRANSFORM3D:
			LapSpy_baked_layout.lap("baked_layout:267")
			var t: Transform3D = value
			LapSpy_baked_layout.lap("baked_layout:268")
			return {TAG: "t3", "v": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
				t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]}
		TYPE_PACKED_STRING_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:271")
			return {TAG: "ps", "v": Array(value)}
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:273")
			return {TAG: "pi", "v": Array(value)}
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:275")
			var floats: Array = []
			LapSpy_baked_layout.lap("baked_layout:276")
			for number: float in value:
				LapSpy_baked_layout.lap("baked_layout:277")
				floats.append(number if is_finite(number) else _unfinite(number))
			LapSpy_baked_layout.lap("baked_layout:278")
			return {TAG: "pf", "v": floats}
		TYPE_ARRAY:
			LapSpy_baked_layout.lap("baked_layout:280")
			var array: Array = value
			LapSpy_baked_layout.lap("baked_layout:281")
			var element_typed: bool = array.is_typed()
			LapSpy_baked_layout.lap("baked_layout:282")
			var items: Array = []
			LapSpy_baked_layout.lap("baked_layout:283")
			for item: Variant in array:
				LapSpy_baked_layout.lap("baked_layout:284")
				items.append(encode(item, refused, element_typed, seen))
			LapSpy_baked_layout.lap("baked_layout:285")
			return items
		TYPE_DICTIONARY:
			LapSpy_baked_layout.lap("baked_layout:287")
			var dictionary: Dictionary = value
			LapSpy_baked_layout.lap("baked_layout:288")
			var keys_typed: bool = dictionary.is_typed_key()
			LapSpy_baked_layout.lap("baked_layout:289")
			var values_typed: bool = dictionary.is_typed_value()
			LapSpy_baked_layout.lap("baked_layout:290")
			var plain: bool = true
			LapSpy_baked_layout.lap("baked_layout:291")
			for key: Variant in dictionary:
				LapSpy_baked_layout.lap("baked_layout:292")
				if typeof(key) != TYPE_STRING and not (keys_typed and typeof(key) == TYPE_STRING_NAME):
					LapSpy_baked_layout.lap("baked_layout:293")
					plain = false
					LapSpy_baked_layout.lap("baked_layout:294")
					break
			LapSpy_baked_layout.lap("baked_layout:295")
			if plain:
				LapSpy_baked_layout.lap("baked_layout:296")
				var out: Dictionary = {}
				LapSpy_baked_layout.lap("baked_layout:297")
				for key: Variant in dictionary:
					LapSpy_baked_layout.lap("baked_layout:298")
					out[str(key)] = encode(dictionary[key], refused, values_typed, seen)
				LapSpy_baked_layout.lap("baked_layout:299")
				return out
			LapSpy_baked_layout.lap("baked_layout:300")
			var keys: Array = []
			LapSpy_baked_layout.lap("baked_layout:301")
			var values: Array = []
			LapSpy_baked_layout.lap("baked_layout:302")
			for key: Variant in dictionary:
				LapSpy_baked_layout.lap("baked_layout:303")
				keys.append(encode(key, refused, keys_typed, seen))
				LapSpy_baked_layout.lap("baked_layout:304")
				values.append(encode(dictionary[key], refused, values_typed, seen))
			LapSpy_baked_layout.lap("baked_layout:305")
			return {TAG: "d", "k": keys, "v": values}
		TYPE_OBJECT:
			LapSpy_baked_layout.lap("baked_layout:307")
			return _encode_object(value, refused, seen)
	LapSpy_baked_layout.lap("baked_layout:308")
	refused.append("a value of type %s" % type_string(typeof(value)))
	LapSpy_baked_layout.lap("baked_layout:309")
	return null


static func _unfinite(number: float) -> String:
	LapSpy_baked_layout.lap("baked_layout:313")
	return "nan" if is_nan(number) else "inf" if number > 0.0 else "-inf"


static func _encode_object(value: Object, refused: Array[String], seen: Dictionary) -> Variant:
	LapSpy_baked_layout.lap("baked_layout:317")
	if value == null:
		LapSpy_baked_layout.lap("baked_layout:318")
		return null
	LapSpy_baked_layout.lap("baked_layout:319")
	var script: Script = value.get_script()
	LapSpy_baked_layout.lap("baked_layout:320")
	var name: String = _class_name(script)
	LapSpy_baked_layout.lap("baked_layout:321")
	if name.is_empty():
		LapSpy_baked_layout.lap("baked_layout:322")
		refused.append("an object of class %s, not in BakedLayout.CLASSES" % _named(value))
		LapSpy_baked_layout.lap("baked_layout:323")
		return null
	LapSpy_baked_layout.lap("baked_layout:324")
	var fields: Dictionary = {}
	LapSpy_baked_layout.lap("baked_layout:325")
	for property: Dictionary in script.get_script_property_list():
		LapSpy_baked_layout.lap("baked_layout:326")
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			LapSpy_baked_layout.lap("baked_layout:327")
			continue
		LapSpy_baked_layout.lap("baked_layout:328")
		var field: Variant = value.get(property["name"])
		LapSpy_baked_layout.lap("baked_layout:329")
		if runtime_handle(property, field):
			LapSpy_baked_layout.lap("baked_layout:330")
			continue
		LapSpy_baked_layout.lap("baked_layout:331")
		fields[str(property["name"])] = encode(field, refused, false, seen)
	LapSpy_baked_layout.lap("baked_layout:332")
	if not seen.has(value.get_instance_id()):
		LapSpy_baked_layout.lap("baked_layout:333")
		seen[value.get_instance_id()] = seen.size()
	LapSpy_baked_layout.lap("baked_layout:334")
	return {TAG: "o", "c": name, "id": seen[value.get_instance_id()], "v": fields}


static func runtime_handle(property: Dictionary, field: Variant) -> bool:
	LapSpy_baked_layout.lap("baked_layout:338")
	if int(property["type"]) == TYPE_CALLABLE:
		LapSpy_baked_layout.lap("baked_layout:339")
		return true
	LapSpy_baked_layout.lap("baked_layout:340")
	if int(property["type"]) != TYPE_OBJECT or not ClassDB.class_exists(StringName(str(property["class_name"]))):
		LapSpy_baked_layout.lap("baked_layout:341")
		return false
	LapSpy_baked_layout.lap("baked_layout:342")
	return field == null or (field as Object).get_script() == null


static func _named(value: Object) -> String:
	LapSpy_baked_layout.lap("baked_layout:346")
	var script: Script = value.get_script()
	LapSpy_baked_layout.lap("baked_layout:347")
	if script == null:
		LapSpy_baked_layout.lap("baked_layout:348")
		return value.get_class()
	LapSpy_baked_layout.lap("baked_layout:349")
	if not script.get_global_name().is_empty():
		LapSpy_baked_layout.lap("baked_layout:350")
		return str(script.get_global_name())
	LapSpy_baked_layout.lap("baked_layout:351")
	return script.resource_path if not script.resource_path.is_empty() else "%s with an unnamed script" % value.get_class()


static func _take(target: Object, name: StringName, value: Variant, rows: WorldRows, refused: Array[String], made: Dictionary) -> void:
	LapSpy_baked_layout.lap("baked_layout:355")
	var held: Variant = target.get(name)
	LapSpy_baked_layout.lap("baked_layout:356")
	if held is Object and held != null and _reference(value) and not made.has(int(value[REFERENCE])):
		LapSpy_baked_layout.lap("baked_layout:357")
		made[int(value[REFERENCE])] = held
		LapSpy_baked_layout.lap("baked_layout:358")
		var row: Dictionary = rows.row(OBJECT_TABLE, str(int(value[REFERENCE])))
		LapSpy_baked_layout.lap("baked_layout:359")
		for field: String in row:
			LapSpy_baked_layout.lap("baked_layout:360")
			if field != CLASS:
				LapSpy_baked_layout.lap("baked_layout:361")
				_take(held, StringName(field), row[field], rows, refused, made)
		LapSpy_baked_layout.lap("baked_layout:362")
		return
	LapSpy_baked_layout.lap("baked_layout:363")
	_put(target, name, _native(value, rows, refused, made))


static func _put(target: Object, name: StringName, value: Variant) -> void:
	LapSpy_baked_layout.lap("baked_layout:367")
	var held: Variant = target.get(name)
	LapSpy_baked_layout.lap("baked_layout:368")
	if held is Dictionary and value is Dictionary:
		LapSpy_baked_layout.lap("baked_layout:369")
		var into: Dictionary = (held as Dictionary).duplicate()
		LapSpy_baked_layout.lap("baked_layout:370")
		into.clear()
		LapSpy_baked_layout.lap("baked_layout:371")
		for key: Variant in value:
			LapSpy_baked_layout.lap("baked_layout:372")
			into[_as(key, into.get_typed_key_builtin())] = _as(value[key], into.get_typed_value_builtin())
		LapSpy_baked_layout.lap("baked_layout:373")
		target.set(name, into)
		LapSpy_baked_layout.lap("baked_layout:374")
		return
	LapSpy_baked_layout.lap("baked_layout:375")
	if held is Array and value is Array:
		LapSpy_baked_layout.lap("baked_layout:376")
		var list: Array = (held as Array).duplicate()
		LapSpy_baked_layout.lap("baked_layout:377")
		list.clear()
		LapSpy_baked_layout.lap("baked_layout:378")
		for item: Variant in value:
			LapSpy_baked_layout.lap("baked_layout:379")
			list.append(_as(item, list.get_typed_builtin()))
		LapSpy_baked_layout.lap("baked_layout:380")
		target.set(name, list)
		LapSpy_baked_layout.lap("baked_layout:381")
		return
	LapSpy_baked_layout.lap("baked_layout:382")
	if held is Object and value == null:
		LapSpy_baked_layout.lap("baked_layout:383")
		return
	LapSpy_baked_layout.lap("baked_layout:384")
	target.set(name, _as(value, typeof(held)) if held != null and not held is Object else value)


static func _as(value: Variant, type: int) -> Variant:
	LapSpy_baked_layout.lap("baked_layout:388")
	match type:
		TYPE_INT:
			LapSpy_baked_layout.lap("baked_layout:390")
			return int(value)
		TYPE_FLOAT:
			LapSpy_baked_layout.lap("baked_layout:392")
			return float(value)
		TYPE_STRING:
			LapSpy_baked_layout.lap("baked_layout:394")
			return str(value)
		TYPE_STRING_NAME:
			LapSpy_baked_layout.lap("baked_layout:396")
			return StringName(str(value))
	LapSpy_baked_layout.lap("baked_layout:397")
	return value


static func _class_name(script: Script) -> String:
	LapSpy_baked_layout.lap("baked_layout:401")
	if script == null:
		LapSpy_baked_layout.lap("baked_layout:402")
		return ""
	LapSpy_baked_layout.lap("baked_layout:403")
	for key: String in CLASSES:
		LapSpy_baked_layout.lap("baked_layout:404")
		if CLASSES[key] == script:
			LapSpy_baked_layout.lap("baked_layout:405")
			return key
	LapSpy_baked_layout.lap("baked_layout:406")
	return ""


static func _script_of(name: String) -> Script:
	LapSpy_baked_layout.lap("baked_layout:410")
	return CLASSES.get(name, null) as Script


static func baked_room(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_baked_layout.lap("baked_layout:414")
	return catalogue.layout.has_ground_record(id)
