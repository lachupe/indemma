class_name BakedLayout
extends RefCounted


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
	var layout: MapLayout = catalogue.layout
	var seen: Dictionary = {}
	var fields: Dictionary = {}
	for name: StringName in FIELDS:
		fields[str(name)] = _encode_field(layout.get(name), name, refused, seen)
	var metas: Dictionary = {}
	for name: StringName in METAS:
		if layout.has_meta(name):
			metas[str(name)] = _encode_field(layout.get_meta(name), name, refused, seen)
	var held: Dictionary = {}
	for name: StringName in CATALOGUE_FIELDS:
		held[str(name)] = _encode_field(catalogue.get(name), name, refused, seen)
	var ids: Array = []
	ids.append_array(catalogue.room_table.ids())
	ids.sort()
	var rows: Dictionary = _encode_field(layout.room_rows.state(), &"room_rows", refused, seen)
	return {"rooms": catalogue.room_table.size(), "room_ids": ids, "layout": fields, "meta": metas, "catalogue": held, ROOM_ROWS: rows}


static func refused_state(refused: Array[String]) -> String:
	return _refuse("the layout cannot be baked", refused)


static func _encode_field(value: Variant, name: StringName, refused: Array[String], seen: Dictionary) -> Variant:
	var before: int = refused.size()
	var kept: Variant = encode(value, refused, false, seen)
	for at: int in range(before, refused.size()):
		refused[at] = "%s: %s" % [name, refused[at]]
	return kept


static func _refuse(what: String, refused: Array[String]) -> String:
	var why: String = "%s (%s): %d values BakedLayout cannot hold: %s" % [what, FILE, refused.size(), "; ".join(PackedStringArray(refused.slice(0, 5)))]
	push_error(why)
	return why


static func path_in(folder: String) -> String:
	return folder.path_join(FILE)


static func open(folder: String) -> WorldRows:
	var path: String = path_in(folder)
	return WorldRows.open(path, WRITER) if FileAccess.file_exists(path) else null


static func take_neighbours(layout: MapLayout, rows: WorldRows) -> String:
	layout.neighbours = null
	var count: int = layout.room_table.size()
	if not rows.has_head("room_ids") or not rows.head("room_ids") is PackedStringArray:
		return "%s has no packed room ids: run the bake" % FILE
	var ids: PackedStringArray = rows.head("room_ids")
	if count == 0 or count != ids.size():
		return "%s differs from the packed room count: run the bake" % FILE
	for row: int in count:
		if ids[row] != layout.room_table.id_at(row):
			return "%s differs from the packed room order at %s: run the bake" % [FILE, ids[row]]
	for name: String in ["neighbour_starts", "neighbours"]:
		if not rows.has_head(name) or not rows.head(name) is PackedInt32Array:
			return "%s has no packed %s: run the bake" % [FILE, name]
	var starts: PackedInt32Array = rows.head("neighbour_starts")
	var rooms: PackedInt32Array = rows.head("neighbours")
	if starts.size() != count * 4 + 1 or starts[0] != 0 or starts[-1] != rooms.size():
		return "%s has incomplete neighbour ranges: run the bake" % FILE
	for at: int in range(1, starts.size()):
		if starts[at] < starts[at - 1]:
			return "%s has reversed neighbour range %d: run the bake" % [FILE, at]
	for row: int in rooms:
		if row < 0 or row >= count:
			return "%s has unknown neighbour row %d: run the bake" % [FILE, row]
	layout.neighbours = MapLayout.Neighbours.new(layout, starts, rooms)
	return ""


static func fill(catalogue: MapCatalogue, rows: WorldRows, frozen: bool = false) -> String:
	if rows == null:
		return "no baked layout the game can read (%s): %s" % [FILE, WRITER]
	if not frozen:
		var ids: PackedStringArray = rows.head("room_ids") if rows.has_head("room_ids") else PackedStringArray()
		var known: int = 0
		for id: String in ids:
			if catalogue.room_table.has(id):
				known += 1
		if ids.is_empty() or known * 2 <= ids.size():
			return "the baked layout (%s) was not made for this map (%d of its %d rooms here): run the bake" % [FILE, known, ids.size()]
	var layout: MapLayout = catalogue.layout
	var refused: Array[String] = []
	var made: Dictionary = {}
	rows.keep(FIELD_TABLE, 1)
	rows.keep(OBJECT_TABLE, 1)
	for name: StringName in FIELDS:
		if name == GROUNDS:
			continue
		if name == WORLD_CELLS:
			_put(layout, name, _cells_of(rows.head("world_cells")))
			continue
		var field: String = "layout/%s" % name
		if rows.has(FIELD_TABLE, field):
			_take(layout, name, rows.row(FIELD_TABLE, field).get(VALUE), rows, refused, made)
	for name: StringName in METAS:
		var field: String = "meta/%s" % name
		if rows.has(FIELD_TABLE, field):
			layout.set_meta(name, _native(rows.row(FIELD_TABLE, field).get(VALUE), rows, refused, made))
	for name: StringName in CATALOGUE_FIELDS:
		var field: String = "catalogue/%s" % name
		if rows.has(FIELD_TABLE, field):
			_put(catalogue, name, _native(rows.row(FIELD_TABLE, field).get(VALUE), rows, refused, made))
	rows.forget(FIELD_TABLE)
	rows.forget(OBJECT_TABLE)
	layout.story = HeightStory.read()
	layout.read_grounds_from(rows)
	var room_rows: RoomRowsFile = RoomRowsFile.open(rows.path.get_base_dir())
	if room_rows == null:
		return "the baked layout has no %s beside it: %s" % [RoomRowsFile.FILE, RoomRowsFile.WRITER]
	layout.room_rows = room_rows
	if not refused.is_empty():
		return _refuse("the baked layout cannot be read", refused)
	return take_neighbours(layout, rows) if frozen else ""


static func _cells_of(columns: Variant) -> Dictionary:
	var found: Dictionary = {}
	if not columns is Dictionary:
		return found
	var cells: PackedInt32Array = columns["cells"]
	var starts: PackedInt32Array = columns["starts"]
	var rooms: PackedStringArray = columns["rooms"]
	for at: int in starts.size() - 1:
		found[Vector3i(cells[at * 3], cells[at * 3 + 1], cells[at * 3 + 2])] = Array(rooms.slice(starts[at], starts[at + 1]))
	return found


static func _reference(value: Variant) -> bool:
	return value is Dictionary and (value as Dictionary).size() == 1 and (value as Dictionary).has(REFERENCE)


static func _native(value: Variant, rows: WorldRows, refused: Array[String], made: Dictionary) -> Variant:
	if value is Array:
		var items: Array = value
		for at: int in items.size():
			var item: Variant = items[at]
			if item is Array or item is Dictionary:
				var held: Variant = _native(item, rows, refused, made)
				if not is_same(held, item):
					items[at] = held
		return items
	if not value is Dictionary:
		return value
	var dictionary: Dictionary = value
	if _reference(dictionary):
		return _object(int(dictionary[REFERENCE]), rows, refused, made)
	for key: Variant in dictionary:
		var item: Variant = dictionary[key]
		if item is Array or item is Dictionary:
			var held: Variant = _native(item, rows, refused, made)
			if not is_same(held, item):
				dictionary[key] = held
	return dictionary


static func _object(id: int, rows: WorldRows, refused: Array[String], made: Dictionary) -> Object:
	if made.has(id):
		return made[id]
	var row: Dictionary = rows.row(OBJECT_TABLE, str(id))
	var script: Script = _script_of(str(row.get(CLASS, "")))
	if script == null:
		refused.append("a stored object of class %s, not in BakedLayout.CLASSES" % str(row.get(CLASS, "")))
		return null
	var object: Object = script.new()
	made[id] = object
	for name: String in row:
		if name != CLASS:
			_put(object, StringName(name), _native(row[name], rows, refused, made))
	return object


static func encode(value: Variant, refused: Array[String], typed: bool = false, seen: Dictionary = {}) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return value
		TYPE_FLOAT:
			return value if is_finite(value) else {TAG: "f", "v": _unfinite(value)}
		TYPE_INT:
			return value if typed else {TAG: "i", "v": value}
		TYPE_STRING_NAME:
			return value if typed else {TAG: "n", "v": str(value)}
		TYPE_VECTOR2:
			return {TAG: "v2", "v": [value.x, value.y]}
		TYPE_VECTOR2I:
			return {TAG: "v2i", "v": [value.x, value.y]}
		TYPE_VECTOR3:
			return {TAG: "v3", "v": [value.x, value.y, value.z]}
		TYPE_VECTOR3I:
			return {TAG: "v3i", "v": [value.x, value.y, value.z]}
		TYPE_VECTOR4:
			return {TAG: "v4", "v": [value.x, value.y, value.z, value.w]}
		TYPE_COLOR:
			return {TAG: "c", "v": [value.r, value.g, value.b, value.a]}
		TYPE_PACKED_BYTE_ARRAY:
			return {TAG: "pb", "v": Array(value)}
		TYPE_PACKED_COLOR_ARRAY:
			var colours: Array = []
			for colour: Color in value:
				colours.append_array([colour.r, colour.g, colour.b, colour.a])
			return {TAG: "pc", "v": colours}
		TYPE_PACKED_VECTOR3_ARRAY:
			var points3: Array = []
			for point: Vector3 in value:
				points3.append_array([point.x, point.y, point.z])
			return {TAG: "pv3", "v": points3}
		TYPE_PACKED_VECTOR2_ARRAY:
			var points: Array = []
			for point: Vector2 in value:
				points.append_array([point.x, point.y])
			return {TAG: "pv2", "v": points}
		TYPE_RECT2:
			return {TAG: "r2", "v": [value.position.x, value.position.y, value.size.x, value.size.y]}
		TYPE_TRANSFORM3D:
			var t: Transform3D = value
			return {TAG: "t3", "v": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
				t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]}
		TYPE_PACKED_STRING_ARRAY:
			return {TAG: "ps", "v": Array(value)}
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			return {TAG: "pi", "v": Array(value)}
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			var floats: Array = []
			for number: float in value:
				floats.append(number if is_finite(number) else _unfinite(number))
			return {TAG: "pf", "v": floats}
		TYPE_ARRAY:
			var array: Array = value
			var element_typed: bool = array.is_typed()
			var items: Array = []
			for item: Variant in array:
				items.append(encode(item, refused, element_typed, seen))
			return items
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value
			var keys_typed: bool = dictionary.is_typed_key()
			var values_typed: bool = dictionary.is_typed_value()
			var plain: bool = true
			for key: Variant in dictionary:
				if typeof(key) != TYPE_STRING and not (keys_typed and typeof(key) == TYPE_STRING_NAME):
					plain = false
					break
			if plain:
				var out: Dictionary = {}
				for key: Variant in dictionary:
					out[str(key)] = encode(dictionary[key], refused, values_typed, seen)
				return out
			var keys: Array = []
			var values: Array = []
			for key: Variant in dictionary:
				keys.append(encode(key, refused, keys_typed, seen))
				values.append(encode(dictionary[key], refused, values_typed, seen))
			return {TAG: "d", "k": keys, "v": values}
		TYPE_OBJECT:
			return _encode_object(value, refused, seen)
	refused.append("a value of type %s" % type_string(typeof(value)))
	return null


static func _unfinite(number: float) -> String:
	return "nan" if is_nan(number) else "inf" if number > 0.0 else "-inf"


static func _encode_object(value: Object, refused: Array[String], seen: Dictionary) -> Variant:
	if value == null:
		return null
	var script: Script = value.get_script()
	var name: String = _class_name(script)
	if name.is_empty():
		refused.append("an object of class %s, not in BakedLayout.CLASSES" % _named(value))
		return null
	var fields: Dictionary = {}
	for property: Dictionary in script.get_script_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var field: Variant = value.get(property["name"])
		if runtime_handle(property, field):
			continue
		fields[str(property["name"])] = encode(field, refused, false, seen)
	if not seen.has(value.get_instance_id()):
		seen[value.get_instance_id()] = seen.size()
	return {TAG: "o", "c": name, "id": seen[value.get_instance_id()], "v": fields}


static func runtime_handle(property: Dictionary, field: Variant) -> bool:
	if int(property["type"]) == TYPE_CALLABLE:
		return true
	if int(property["type"]) != TYPE_OBJECT or not ClassDB.class_exists(StringName(str(property["class_name"]))):
		return false
	return field == null or (field as Object).get_script() == null


static func _named(value: Object) -> String:
	var script: Script = value.get_script()
	if script == null:
		return value.get_class()
	if not script.get_global_name().is_empty():
		return str(script.get_global_name())
	return script.resource_path if not script.resource_path.is_empty() else "%s with an unnamed script" % value.get_class()


static func _take(target: Object, name: StringName, value: Variant, rows: WorldRows, refused: Array[String], made: Dictionary) -> void:
	var held: Variant = target.get(name)
	if held is Object and held != null and _reference(value) and not made.has(int(value[REFERENCE])):
		made[int(value[REFERENCE])] = held
		var row: Dictionary = rows.row(OBJECT_TABLE, str(int(value[REFERENCE])))
		for field: String in row:
			if field != CLASS:
				_take(held, StringName(field), row[field], rows, refused, made)
		return
	_put(target, name, _native(value, rows, refused, made))


static func _put(target: Object, name: StringName, value: Variant) -> void:
	var held: Variant = target.get(name)
	if held is Dictionary and value is Dictionary:
		var into: Dictionary = (held as Dictionary).duplicate()
		into.clear()
		for key: Variant in value:
			into[_as(key, into.get_typed_key_builtin())] = _as(value[key], into.get_typed_value_builtin())
		target.set(name, into)
		return
	if held is Array and value is Array:
		var list: Array = (held as Array).duplicate()
		list.clear()
		for item: Variant in value:
			list.append(_as(item, list.get_typed_builtin()))
		target.set(name, list)
		return
	if held is Object and value == null:
		return
	target.set(name, _as(value, typeof(held)) if held != null and not held is Object else value)


static func _as(value: Variant, type: int) -> Variant:
	match type:
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return float(value)
		TYPE_STRING:
			return str(value)
		TYPE_STRING_NAME:
			return StringName(str(value))
	return value


static func _class_name(script: Script) -> String:
	if script == null:
		return ""
	for key: String in CLASSES:
		if CLASSES[key] == script:
			return key
	return ""


static func _script_of(name: String) -> Script:
	return CLASSES.get(name, null) as Script


static func baked_room(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.layout.has_ground_record(id)
