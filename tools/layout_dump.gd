extends SceneTree

const LayoutRoomsScript = preload("res://bake/steps/layout_rooms.gd")
const EdgeLandScript = preload("res://bake/steps/edge_land.gd")
const FoundToolScript = preload("res://bake/steps/found_tool.gd")
const NO_LAND: String = "noland"
const MODES: Array[String] = ["noland", "6e", "6w", "8s", "8"]
const RUNS_8: Array[String] = ["search", "check", "load"]
const HELD: Array[String] = ["world_surface.gd", "land_cell_facts.gd", "world_rows.gd"]
const MapElevation = preload("res://bake/ground/map_elevation.gd")
const SCHEMA: int = 1

var _file: FileAccess = null
var _objects: Dictionary = {}
var _containers: Dictionary = {}
var _next: int = 0
var _failed: bool = false
var _folder: String = ""
var _result: LayoutPipeline.LayoutResult = null
var _unchecked: int = 0
var _ground: String = ""
var _mode: String = ""
var _runs: int = 0
var _holding: bool = true
var _images: Dictionary = {}
const SAME_CONTENT: int = 8

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ops: String = BakeLoad.argument("ops")
	if not ops.is_empty():
		_write(ops, "ops", [["ops", op_cases()]])
		quit(1 if _failed else 0)
		return
	var map_path: String = BakeLoad.map_argument()
	var folder: String = BakeLoad.argument("dump")
	_mode = BakeLoad.argument("mode")
	_ground = BakeLoad.argument("ground")
	if _mode.is_empty():
		_mode = NO_LAND
	if not _mode in MODES or map_path.is_empty() or (folder.is_empty() and _ground.is_empty()):
		push_error("layout_dump: --map=SEED --dump=FOLDER | --ground=FILE [--mode=%s] [--emit=FILE]; no land: --people=FILE [--overlay=FILE]; 6e: --questions=FILE; 8: --out=DIR" % "|".join(MODES))
		quit(2)
		return
	if not _fits_mode():
		quit(2)
		return
	if not folder.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
	_folder = folder
	if _mode == NO_LAND:
		LandAsk.asking({})
	LayoutPipeline.observer = _observed
	var made: Variant = _laid_out(map_path)
	LayoutPipeline.observer = Callable()
	if made == null:
		quit(1)
		return
	if not _ground.is_empty():
		quit(1 if _failed else 0)
		return
	_write(folder.path_join("B10.json"), "B10", [["emit", made]])
	print("layout_dump: %s, %d runs -> %s" % [_mode, _runs, folder])
	quit(1 if _failed else 0)

func _fits_mode() -> bool:
	var land: bool = FileAccess.file_exists(BakeFolder.world_path())
	if _mode == NO_LAND:
		if BakeFolder.story_on() or land or BakeFolder.trial().is_empty() or not FileAccess.file_exists(BakeLoad.argument("people")):
			push_error("layout_dump: no land runs as 3l runs: MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off, --people=FILE")
			return false
		return true
	if not land:
		push_error("layout_dump: mode %s needs the step's land: MUME_WORLD_FINE=<work>/%s/in holds no %s" % [_mode, _mode, BakeFolder.WORLD])
		return false
	if _mode == "6e" and not FileAccess.file_exists(BakeLoad.argument("questions")):
		push_error("layout_dump: 6e needs --questions=FILE (the face questions edge_land.gd answers)")
		return false
	if _mode in ["6w", "8s", "8"] and BakeLoad.argument("emit").is_empty():
		push_error("layout_dump: %s needs --emit=FILE (the layout as LayoutEmit.write hands it over)" % _mode)
		return false
	if _mode == "8" and BakeLoad.argument("out").is_empty():
		push_error("layout_dump: 8 needs --out=DIR (found_land.json and overlay.var, as the found tool's land verb writes them)")
		return false
	return true

func _laid_out(map_path: String) -> Variant:
	if _mode == "8":
		var tool := FoundToolScript.new()
		var answer: Dictionary = tool.main(["--map=" + map_path, "--emit=" + BakeLoad.argument("emit"), "--out=" + BakeLoad.argument("out"), "land"])
		print(str(answer.get("out", "")))
		if int(answer.get("code", 1)) != 0:
			push_error("layout_dump: found land: %s" % answer.get("err", ""))
			return null
		return _emitted(BakeLoad.argument("emit"))
	var laid: LayoutPipeline.LayoutResult = null
	match _mode:
		NO_LAND:
			laid = BakeLoad.load(map_path, false, false, BakeLoad.argument("overlay"))
		"6e":
			laid = BakeLoad.load(map_path, false, false)
		_:
			var table: Dictionary = BakeLoad.edge_table()
			if table.is_empty():
				return null
			laid = BakeLoad.load(map_path, true, false, "", true, [], table)
	if not laid.error.is_empty():
		push_error(laid.error)
		return null
	if _mode == NO_LAND:
		var rooms: Dictionary = LayoutRoomsScript.emit_of(laid.catalogue, laid.overlay)
		var emit: String = BakeLoad.argument("emit")
		if not emit.is_empty():
			var file := FileAccess.open(emit, FileAccess.WRITE)
			if file == null or not file.store_string(JSON.stringify(rooms)):
				push_error("layout_dump: cannot write " + emit)
				_failed = true
			if file != null:
				file.close()
		return rooms
	if _mode == "6e":
		var questions: Variant = JSON.parse_string(FileAccess.get_file_as_string(BakeLoad.argument("questions")))
		var answers: Dictionary = {}
		for question: Variant in questions:
			answers[str(question)] = EdgeLandScript.answer_of(laid.catalogue, str(question))
		var emit: String = BakeLoad.argument("emit")
		if not emit.is_empty():
			var file := FileAccess.open(emit, FileAccess.WRITE)
			if file != null:
				file.store_string(JSON.stringify(answers, "", true))
				file.close()
		return answers
	var refused: String = LayoutEmit.write(laid.catalogue, BakeLoad.argument("emit"))
	if not refused.is_empty():
		push_error("layout_dump: " + refused)
		return null
	return _emitted(BakeLoad.argument("emit"))

func _emitted(path: String) -> Variant:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE)
	if file == null:
		push_error("layout_dump: cannot read the emit " + path)
		return null
	var state: Variant = file.get_var(false)
	file.close()
	return state

func _observed(boundary: String, result: LayoutPipeline.LayoutResult, extra: Array) -> void:
	if result != null:
		_result = result
	if boundary == "B3":
		_runs += 1
	if not _ground.is_empty():
		if boundary == "B6":
			_write(_ground, "B6g", [["ground", _ground_answers(_result, extra)]])
		return
	var prefix: String = ""
	if _mode == "8":
		prefix = (RUNS_8[_runs - 1] if _runs <= RUNS_8.size() else "run%d" % _runs) + "-"
	if boundary == "B3":
		_write_land(prefix)
	_write(_folder.path_join(prefix + boundary + ".json"), boundary, _state(_result, extra))

func _write_land(prefix: String) -> void:
	var land: GroundLand = _result.layout.ground.land if _result.layout.ground != null else null
	if land == null:
		return
	var holder: Object = land.surface if land.surface != null else land.holder
	if holder == null:
		return
	_holding = false
	_write(_folder.path_join(prefix + "L.json"), "L", [["source", int(land.source)], ["surface", holder], ["land", land]])
	_holding = true

func _state(result: LayoutPipeline.LayoutResult, extra: Array) -> Array:
	return [["layout", result.layout], ["catalogue", result.catalogue], ["overlay", result.overlay], ["rules", result.rules], ["extra", extra]]

func _ground_answers(result: LayoutPipeline.LayoutResult, extra: Array) -> Dictionary:
	var catalogue: MapCatalogue = result.catalogue
	var layout: MapLayout = result.layout
	var solved: Dictionary = {}
	for part: Array in extra:
		if str(part[0]) == "solved":
			solved = part[1]
	var ground: Callable = solved["ground"]
	var asks: Array = []
	for id: StringName in layout.frames.order:
		var record: Dictionary = layout.frames.spaces[id]
		var level: Dictionary = record.get("level", {})
		if level.is_empty() or not bool(level["on_ground"]) or layout.miniature_space(record["parent"]):
			continue
		var front_room: String = str(layout.front_way(id).get("room", ""))
		var at: Vector2 = -((record["front_fit"] as Dictionary)["toward"] as Vector2)
		asks.append([str(id), front_room, at, float(ground.call(front_room, at)), float(record.get("relief", 0.0))])
	var rooms: Dictionary = {}
	for id: String in catalogue.rooms:
		var across: Array = []
		for side: int in range(4):
			across.append(MapElevation.across(catalogue, id, side))
		rooms[id] = [TerrainFacts.relief_of(catalogue, id, true), TerrainFacts.relief_of(catalogue, id, false), MapElevation.controls(catalogue, id), across]
	print("layout_dump: ground answers for %d asks, %d rooms; catalogue.layout is the layout: %s" % [asks.size(), rooms.size(), is_same(catalogue.layout, layout)])
	return {"asks": asks, "rooms": rooms}

func op_cases() -> Array:
	var cases: Array = []
	var angles: Array[float] = [0.0, 90.0, 180.0, 270.0, 33.3, -47.25, 123.456, 1.0e-3]
	var points: Array[Vector3] = [Vector3(1.5, -2.25, 3.0), Vector3(0.1, 0.2, 0.3), Vector3(-123.456, 7.0, 1.0e-4), Vector3(1.0 / 3.0, 2.0 / 3.0, -5.0 / 7.0), Vector3(-0.0, -0.0, -0.0)]
	for degrees: float in angles:
		var radians: float = deg_to_rad(degrees)
		var turn := Basis(Vector3.UP, -radians)
		var scaled: Basis = turn * Basis.from_scale(Vector3(1.25, 0.8, 2.0 / 3.0))
		for point: Vector3 in points:
			var placed := Transform3D(scaled, point)
			var other := Transform3D(turn, point * 0.37 - Vector3(0.5, 0.0, 0.25))
			var tilted := Basis(Vector3(1.0, 2.0, 2.0) / 3.0, radians)
			cases.append({"degrees": degrees, "radians": radians, "point": point, "turn": turn, "scaled": scaled,
				"turn_inverse": turn.inverse(), "tilted": tilted, "tilted_inverse": tilted.inverse(), "scaled_inverse": scaled.inverse(), "xform": scaled * point,
				"compose": placed * other, "affine_inverse": placed.affine_inverse(), "inverse_xform": placed.affine_inverse() * point,
				"normalized": point.normalized(), "length": point.length(), "rect_grow": Rect2(point.x, point.z, 2.5, 1.0 / 3.0).grow(0.37),
				"rect_center": Rect2(point.x, point.z, 2.5, 1.0 / 3.0).get_center(), "rect_end": Rect2(point.x, point.z, 2.5, 1.0 / 3.0).end})
	return cases

func _write(path: String, boundary: String, parts: Array) -> void:
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		push_error("layout_dump: cannot write " + path)
		_failed = true
		return
	_objects = {}
	_containers = {}
	_next = 0
	_unchecked = 0
	var started: int = Time.get_ticks_msec()
	_file.store_string("{\"schema\":%d,\"boundary\":%s,\"godot\":%s,\"parts\":[" % [SCHEMA, JSON.stringify(boundary), JSON.stringify(Engine.get_version_info()["string"])])
	for index: int in range(parts.size()):
		if index > 0:
			_file.store_string(",")
		_file.store_string("[%s," % JSON.stringify(str(parts[index][0])))
		_put(parts[index][1])
		_file.store_string("]")
	_file.store_string("]}\n")
	var error: Error = _file.get_error()
	_file.close()
	if error != OK:
		push_error("layout_dump: writing %s failed (%s)" % [path, error_string(error)])
		_failed = true
		return
	print("layout_dump: %s -> %s (%d ms, %d containers past %d of the same content not checked for sharing)" % [boundary, path, Time.get_ticks_msec() - started, _unchecked, SAME_CONTENT])

func _num(value: float) -> String:
	if is_nan(value):
		return "{\"f\":\"nan\"}"
	if is_inf(value):
		return "{\"f\":\"inf\"}" if value > 0.0 else "{\"f\":\"-inf\"}"
	if value == 0.0 and 1.0 / value < 0.0:
		return "{\"f\":\"-0\"}"
	return JSON.stringify(value, "", false, true)

func _nums(values: Array) -> String:
	var parts: PackedStringArray = []
	for value: Variant in values:
		if typeof(value) == TYPE_FLOAT:
			var number: float = value
			parts.append(_num(number))
		else:
			parts.append(str(value))
	return "[" + ",".join(parts) + "]"

func _tag(name: String, values: Array) -> void:
	_file.store_string("{\"%s\":%s}" % [name, _nums(values)])

func _known(container: Variant, key: int) -> int:
	var bucket: Array = _containers.get(key, [])
	if bucket.size() > SAME_CONTENT:
		return -2
	for entry: Array in bucket:
		if is_same(entry[0], container):
			var id: int = entry[1]
			return id
	return -1

func _take(container: Variant, key: int) -> int:
	if not _containers.has(key):
		_containers[key] = []
	(_containers[key] as Array).append([container, _next])
	_next += 1
	return _next - 1

func _open(container: Variant, tag: String) -> bool:
	var key: int = hash(container)
	var seen: int = _known(container, key)
	if seen >= 0:
		_file.store_string("{\"ref\":%d}" % seen)
		return false
	if seen == -2:
		_unchecked += 1
		_file.store_string("{\"%s\":[" % tag)
	else:
		_file.store_string("{\"id\":%d,\"%s\":[" % [_take(container, key), tag])
	return true

func _put(value: Variant) -> void:
	match typeof(value):
		TYPE_NIL:
			_file.store_string("null")
		TYPE_BOOL:
			_file.store_string("true" if value else "false")
		TYPE_INT:
			_file.store_string(str(value))
		TYPE_FLOAT:
			var number: float = value
			_file.store_string(_num(number))
		TYPE_STRING, TYPE_STRING_NAME:
			_file.store_string(JSON.stringify(str(value)))
		TYPE_NODE_PATH:
			_file.store_string("{\"np\":%s}" % JSON.stringify(str(value)))
		TYPE_VECTOR2:
			_tag("v2", [value.x, value.y])
		TYPE_VECTOR2I:
			_tag("v2i", [value.x, value.y])
		TYPE_VECTOR3:
			_tag("v3", [value.x, value.y, value.z])
		TYPE_VECTOR3I:
			_tag("v3i", [value.x, value.y, value.z])
		TYPE_VECTOR4:
			_tag("v4", [value.x, value.y, value.z, value.w])
		TYPE_VECTOR4I:
			_tag("v4i", [value.x, value.y, value.z, value.w])
		TYPE_RECT2:
			_tag("r2", [value.position.x, value.position.y, value.size.x, value.size.y])
		TYPE_RECT2I:
			_tag("r2i", [value.position.x, value.position.y, value.size.x, value.size.y])
		TYPE_COLOR:
			_tag("c", [value.r, value.g, value.b, value.a])
		TYPE_QUATERNION:
			_tag("q", [value.x, value.y, value.z, value.w])
		TYPE_PLANE:
			_tag("pl", [value.normal.x, value.normal.y, value.normal.z, value.d])
		TYPE_AABB:
			_tag("aabb", [value.position.x, value.position.y, value.position.z, value.size.x, value.size.y, value.size.z])
		TYPE_TRANSFORM2D:
			_tag("t2", [value.x.x, value.x.y, value.y.x, value.y.y, value.origin.x, value.origin.y])
		TYPE_BASIS:
			_tag("b3", [value.x.x, value.x.y, value.x.z, value.y.x, value.y.y, value.y.z, value.z.x, value.z.y, value.z.z])
		TYPE_TRANSFORM3D:
			var b: Basis = value.basis
			_tag("t3", [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, value.origin.x, value.origin.y, value.origin.z])
		TYPE_PACKED_BYTE_ARRAY:
			var raw: PackedByteArray = value
			_file.store_string("{\"pb\":%s}" % JSON.stringify(Marshalls.raw_to_base64(raw)))
		TYPE_PACKED_INT32_ARRAY:
			var ints32: PackedInt32Array = value
			_tag("pi32", Array(ints32))
		TYPE_PACKED_INT64_ARRAY:
			var ints64: PackedInt64Array = value
			_tag("pi64", Array(ints64))
		TYPE_PACKED_FLOAT32_ARRAY:
			var floats32: PackedFloat32Array = value
			_tag("pf32", Array(floats32))
		TYPE_PACKED_FLOAT64_ARRAY:
			var floats64: PackedFloat64Array = value
			_tag("pf64", Array(floats64))
		TYPE_PACKED_STRING_ARRAY:
			var strings: PackedStringArray = value
			_file.store_string("{\"ps\":%s}" % JSON.stringify(Array(strings)))
		TYPE_PACKED_VECTOR2_ARRAY:
			var flat2: Array = []
			for item: Vector2 in value:
				flat2.append_array([item.x, item.y])
			_tag("pv2", flat2)
		TYPE_PACKED_VECTOR3_ARRAY:
			var flat3: Array = []
			for item: Vector3 in value:
				flat3.append_array([item.x, item.y, item.z])
			_tag("pv3", flat3)
		TYPE_PACKED_COLOR_ARRAY:
			var flat4: Array = []
			for item: Color in value:
				flat4.append_array([item.r, item.g, item.b, item.a])
			_tag("pc", flat4)
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value
			_put_dictionary(dictionary)
		TYPE_ARRAY:
			var array: Array = value
			_put_array(array)
		TYPE_OBJECT:
			var object: Object = value
			_put_object(object)
		TYPE_CALLABLE:
			_file.store_string("{\"callable\":%s}" % JSON.stringify(str(value)))
		TYPE_SIGNAL:
			_file.store_string("{\"signal\":%s}" % JSON.stringify(str(value)))
		TYPE_RID:
			var rid: RID = value
			_file.store_string("{\"rid\":%d}" % rid.get_id())
		_:
			_file.store_string("{\"unknown\":%s}" % JSON.stringify(type_string(typeof(value))))

func _put_dictionary(value: Dictionary) -> void:
	if value.is_empty():
		_file.store_string("{\"d\":[]}")
		return
	if not _open(value, "d"):
		return
	var first: bool = true
	for key: Variant in value:
		if not first:
			_file.store_string(",")
		first = false
		_file.store_string("[")
		_put(key)
		_file.store_string(",")
		_put(value[key])
		_file.store_string("]")
	_file.store_string("]}")

func _put_array(value: Array) -> void:
	if value.is_empty():
		_file.store_string("[]")
		return
	if not _open(value, "a"):
		return
	for index: int in range(value.size()):
		if index > 0:
			_file.store_string(",")
		_put(value[index])
	_file.store_string("]}")

func _put_object(value: Object) -> void:
	if value == null:
		_file.store_string("null")
		return
	if not is_instance_valid(value):
		_file.store_string("{\"freed\":true}")
		return
	var key: int = value.get_instance_id()
	if _objects.has(key):
		var known: int = _objects[key]
		_file.store_string("{\"ref\":%d}" % known)
		return
	var script: Script = value.get_script()
	if script == null:
		_file.store_string("{\"native\":%s}" % JSON.stringify(_native_text(value)))
		return
	if _holding and script.resource_path.get_file() in HELD:
		_file.store_string("{\"native\":%s}" % JSON.stringify("held " + script.resource_path.get_file()))
		return
	var id: int = _next
	_next += 1
	_objects[key] = id
	var name: String = str(script.get_global_name())
	if name.is_empty():
		name = script.resource_path
	_file.store_string("{\"id\":%d,\"o\":%s,\"p\":[" % [id, JSON.stringify(name)])
	var first: bool = true
	for property: Dictionary in value.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var field: StringName = property["name"]
		if not first:
			_file.store_string(",")
		first = false
		_file.store_string("[%s," % JSON.stringify(str(field)))
		_put(value.get(field))
		_file.store_string("]")
	_file.store_string("],\"m\":[")
	var meta_first: bool = true
	for meta: StringName in value.get_meta_list():
		if not meta_first:
			_file.store_string(",")
		meta_first = false
		_file.store_string("[%s," % JSON.stringify(str(meta)))
		_put(value.get_meta(meta))
		_file.store_string("]")
	_file.store_string("]}")

func _native_text(value: Object) -> String:
	if not value is Image:
		return value.get_class()
	var key: int = value.get_instance_id()
	if not _images.has(key):
		var image: Image = value
		if image.is_empty():
			return "Image empty"
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		hashing.update(image.get_data())
		_images[key] = "Image %dx%d format %d mipmaps %s sha256 %s" % [image.get_width(), image.get_height(), image.get_format(), image.has_mipmaps(), hashing.finish().hex_encode()]
	return _images[key]
