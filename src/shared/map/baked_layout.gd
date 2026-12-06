class_name BakedLayout
extends RefCounted


const FILE: String = "layout.json"
const TAG: String = "#"
const FIELDS: Array[StringName] = [
	&"_world_cells", &"frames", &"claimed", &"places", &"lifted", &"land", &"rects", &"derived", &"rules_census", &"rules_dropped",
	&"rules_source", &"found_moves", &"found_placed", &"fit_answers", &"superseded", &"rejected", &"in_world", &"story", &"warnings",
	&"version", &"surface_version", &"elevation_groups", &"elevation_counts", &"elevation_version", &"paths", &"paths_drawn", &"doors",
	&"repointed_positions", &"seat_took_prepared", &"falls", &"grounds", &"space_grounds", &"storeys", &"buildings", &"space_facts", &"forest", &"sea_levels",
]
const METAS: Array[StringName] = [&"water_flow", &"water_pace"]
const CATALOGUE_FIELDS: Array[StringName] = [&"open_skies", &"house_floors", &"rock_floors"]

static var _classes: Dictionary = {}
static var _classes_lock := Mutex.new()


static func state_of(catalogue: MapCatalogue) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var fields: Dictionary = {}
	for name: StringName in FIELDS:
		fields[str(name)] = encode(layout.get(name))
	var metas: Dictionary = {}
	for name: StringName in METAS:
		if layout.has_meta(name):
			metas[str(name)] = encode(layout.get_meta(name))
	var held: Dictionary = {}
	for name: StringName in CATALOGUE_FIELDS:
		held[str(name)] = encode(catalogue.get(name))
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	return {"rooms": catalogue.rooms.size(), "room_ids": ids, "layout": fields, "meta": metas, "catalogue": held}


static func path_in(folder: String) -> String:
	return folder.path_join(FILE)


static func exists(folder: String = "") -> bool:
	return WorldPack.exists(path_in(folder if not folder.is_empty() else BakeFolder.folder()))


static func read(folder: String = "") -> Dictionary:
	var value: Variant = WorldPack.read(path_in(folder if not folder.is_empty() else BakeFolder.folder()))
	return value if value is Dictionary else {}


static func fill(catalogue: MapCatalogue, state: Dictionary) -> String:
	if state.is_empty():
		return "no baked layout (%s): run the bake" % FILE
	var ids: Array = state.get("room_ids", [])
	var known: int = ids.filter(func(id: Variant) -> bool: return catalogue.rooms.has(str(id))).size()
	if ids.is_empty() or known * 2 <= ids.size():
		return "the baked layout (%s) was not made for this map (%d of its %d rooms here): run the bake" % [FILE, known, ids.size()]
	var layout: MapLayout = catalogue.layout
	var fields: Dictionary = state.get("layout", {})
	for name: StringName in FIELDS:
		if fields.has(str(name)):
			_take(layout, name, fields[str(name)])
	var metas: Dictionary = state.get("meta", {})
	for name: StringName in METAS:
		if metas.has(str(name)):
			layout.set_meta(name, decode(metas[str(name)]))
	var held: Dictionary = state.get("catalogue", {})
	for name: StringName in CATALOGUE_FIELDS:
		if held.has(str(name)):
			_put(catalogue, name, decode(held[str(name)]))
	return ""


static func encode(value: Variant, typed: bool = false) -> Variant:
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
				items.append(encode(item, element_typed))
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
					out[str(key)] = encode(dictionary[key], values_typed)
				return out
			var keys: Array = []
			var values: Array = []
			for key: Variant in dictionary:
				keys.append(encode(key, keys_typed))
				values.append(encode(dictionary[key], values_typed))
			return {TAG: "d", "k": keys, "v": values}
		TYPE_OBJECT:
			return _encode_object(value)
	return null


static func decode(value: Variant) -> Variant:
	if value is Array:
		var items: Array = []
		for item: Variant in value:
			items.append(decode(item))
		return items
	if not value is Dictionary:
		return value
	var dictionary: Dictionary = value
	var tag: Variant = dictionary.get(TAG)
	if tag == null:
		var out: Dictionary = {}
		for key: Variant in dictionary:
			out[key] = decode(dictionary[key])
		return out
	var v: Variant = dictionary.get("v")
	match str(tag):
		"i":
			return int(v)
		"n":
			return StringName(str(v))
		"v2":
			return Vector2(v[0], v[1])
		"v2i":
			return Vector2i(int(v[0]), int(v[1]))
		"v3":
			return Vector3(v[0], v[1], v[2])
		"v3i":
			return Vector3i(int(v[0]), int(v[1]), int(v[2]))
		"r2":
			return Rect2(v[0], v[1], v[2], v[3])
		"v4":
			return Vector4(v[0], v[1], v[2], v[3])
		"c":
			return Color(v[0], v[1], v[2], v[3])
		"pb":
			return PackedByteArray(v)
		"pc":
			var colours := PackedColorArray()
			for at: int in range(0, (v as Array).size() - 3, 4):
				colours.append(Color(v[at], v[at + 1], v[at + 2], v[at + 3]))
			return colours
		"pv2":
			var points := PackedVector2Array()
			for at: int in range(0, (v as Array).size() - 1, 2):
				points.append(Vector2(v[at], v[at + 1]))
			return points
		"pv3":
			var points3 := PackedVector3Array()
			for at: int in range(0, (v as Array).size() - 2, 3):
				points3.append(Vector3(v[at], v[at + 1], v[at + 2]))
			return points3
		"t3":
			return Transform3D(Basis(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8])), Vector3(v[9], v[10], v[11]))
		"ps":
			return PackedStringArray(v)
		"pi":
			return PackedInt64Array(v)
		"f":
			return _finite_or(v)
		"pf":
			var numbers := PackedFloat64Array()
			for item: Variant in v:
				numbers.append(_finite_or(item))
			return numbers
		"d":
			var out: Dictionary = {}
			var keys: Array = dictionary["k"]
			for i: int in keys.size():
				out[decode(keys[i])] = decode(dictionary["v"][i])
			return out
		"o":
			return _decode_object(dictionary)
	return null


static func _unfinite(number: float) -> String:
	return "nan" if is_nan(number) else "inf" if number > 0.0 else "-inf"


static func _finite_or(item: Variant) -> float:
	match str(item) if item is String else "":
		"nan":
			return NAN
		"inf":
			return INF
		"-inf":
			return -INF
	return float(item)


static func _encode_object(value: Object) -> Variant:
	if value == null or not value is RefCounted:
		return null
	var script: Script = value.get_script()
	if script == null:
		return null
	var name: String = _class_name(script)
	if name.is_empty():
		return null
	var fields: Dictionary = {}
	for property: Dictionary in script.get_script_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var field: Variant = value.get(property["name"])
		var kept: Variant = encode(field)
		if kept == null and field != null:
			continue
		fields[str(property["name"])] = kept
	return {TAG: "o", "c": name, "v": fields}


static func _decode_object(record: Dictionary) -> Variant:
	var script: Script = _script_of(str(record["c"]))
	if script == null:
		return null
	var made: Object = script.new()
	var fields: Dictionary = record.get("v", {})
	for name: Variant in fields:
		_put(made, StringName(str(name)), decode(fields[name]))
	return made


static func _take(target: Object, name: StringName, encoded: Variant) -> void:
	var held: Variant = target.get(name)
	if held is Object and held != null and encoded is Dictionary and str((encoded as Dictionary).get(TAG, "")) == "o":
		var fields: Dictionary = (encoded as Dictionary).get("v", {})
		for field: Variant in fields:
			_take(held, StringName(str(field)), fields[field])
		return
	_put(target, name, decode(encoded))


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
	var global: String = str(script.get_global_name())
	if not global.is_empty():
		return global
	for outer: Dictionary in _global_scripts():
		var owner: Script = _script_of(str(outer["class"]))
		if owner == null:
			continue
		var inner: Dictionary = owner.get_script_constant_map()
		for key: String in inner:
			if inner[key] == script:
				return "%s.%s" % [outer["class"], key]
	return ""


static func _script_of(name: String) -> Script:
	_classes_lock.lock()
	if _classes.is_empty():
		for entry: Dictionary in ProjectSettings.get_global_class_list():
			_classes[str(entry["class"])] = str(entry["path"])
	var path: String = str(_classes.get(name.get_slice(".", 0), ""))
	_classes_lock.unlock()
	if path.is_empty():
		return null
	var script: Script = load(path)
	if name.contains(".") and script != null:
		var inner: Variant = script.get_script_constant_map().get(name.get_slice(".", 1))
		return inner as Script
	return script


static func _global_scripts() -> Array[Dictionary]:
	return ProjectSettings.get_global_class_list()


static func baked_room(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.layout.grounds.has(id)
