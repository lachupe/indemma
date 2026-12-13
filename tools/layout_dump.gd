extends SceneTree

const LayoutRoomsScript = preload("res://bake/steps/layout_rooms.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SCHEMA: int = 1

var _file: FileAccess = null
var _objects: Dictionary = {}
var _containers: Dictionary = {}
var _next: int = 0
var _failed: bool = false
var _unchecked: int = 0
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
	var people: String = BakeLoad.argument("people")
	if map_path.is_empty() or folder.is_empty() or not FileAccess.file_exists(people):
		push_error("layout_dump: --map=SEED --dump=FOLDER --people=FILE (the people step's record, as 3l reads it) [--overlay=FILE] [--emit=FILE]")
		quit(2)
		return
	if BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.world_path()) or BakeFolder.trial().is_empty():
		push_error("layout_dump: run it as 3l runs: MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	LandAsk.asking({})
	var laid: LayoutPipeline.LayoutResult = laid_out(map_path, folder)
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var made: Dictionary = LayoutRoomsScript.emit_of(laid.catalogue, laid.overlay)
	_write(folder.path_join("B10.json"), "B10", [["emit", made]])
	var emit: String = BakeLoad.argument("emit")
	if not emit.is_empty():
		var file := FileAccess.open(emit, FileAccess.WRITE)
		if file == null or not file.store_string(JSON.stringify(made)):
			push_error("layout_dump: cannot write " + emit)
			_failed = true
		if file != null:
			file.close()
	print("layout_dump: %d rooms -> %s" % [(made["rooms"] as Dictionary).size(), folder])
	quit(1 if _failed else 0)

func laid_out(map_path: String, folder: String) -> LayoutPipeline.LayoutResult:
	WayRules.use_rules(not WayRecords.present(BakeFolder.folder()))
	var opts := LayoutPipeline.Options.new()
	opts.check_edits = false
	opts.apply_story = false
	opts.plan_ledges = false
	var edited: String = BakeLoad.argument("overlay")
	var stack: Array[String] = OverlayMerge.stack(edited) if not edited.is_empty() else MapOverlay.shipped()
	var result := LayoutPipeline.LayoutResult.new()
	result.catalogue = MapCatalogue.new()
	result.overlay = RoomLook.adopt(MapOverlay.new())
	result.overlay.claim()
	result.overlay.seeding = opts.seeding
	result.overlay.space_ids = opts.space_ids
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var parallel: bool = opts.parallel and FanOut.may_fan_out()
	if not catalogue.load_map(map_path, Callable(), parallel):
		result.error = catalogue.error
		return result
	WayRecords.mark_laid(catalogue)
	result.layout = catalogue.layout
	GroundChoice.of(result.layout)
	result.layout.plan_ledges = opts.plan_ledges
	if not OverlayMerge.load_files(overlay, stack, catalogue, false):
		result.error = overlay.error
		return result
	catalogue.open_skies = RoomLook.open_skies(overlay)
	catalogue.house_floors = overlay.house_models(catalogue)
	catalogue.rock_floors = RoomLook.rock_floors(overlay)
	catalogue.laid_floors = RoomLook.laid_floors(overlay)
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	if not surface.load_file():
		push_warning(surface.error)
	result.surface = surface
	LayoutPipeline._set_decks(result, opts)
	if surface.loaded and surface.fits(catalogue):
		result.error = "layout_dump: a world surface fits the map; 3l reads no land"
		return result
	var layout: MapLayout = result.layout
	var rules: SpaceRules = SpaceRulesLoad.for_load(catalogue, overlay, opts.use_rules_cache, opts.live_edits)
	result.rules = rules
	var moves: Dictionary = LayoutSpaces.stored_moves(catalogue, overlay, rules, opts.live_edits)
	layout.found_moves = {"detached": moves["detached"], "under": moves["under"]} if moves["state"] == "stored" else {}
	result.moves = {"state": moves["state"], "why": moves["why"]}
	var placed: Dictionary = FoundLayer.stored_placements(overlay, moves, opts.live_edits)
	layout.found_placed = {"fits": placed["fits"]} if placed["state"] == "stored" else {}
	result.placed = {"state": placed["state"], "why": placed["why"]}
	var section: Dictionary = overlay.spaces()
	var positions: Dictionary = OverlayPositions.room_positions(overlay)
	_write(folder.path_join("B3.json"), "B3", _state(result, [["moves", moves], ["placed", placed], ["spaces", section], ["positions", positions]]))
	apply_spaces(layout, section, rules, positions, func(holder: Dictionary, groups: Array) -> void:
		_write(folder.path_join("B4a.json"), "B4a", _state(result, [["holder", holder], ["groups", groups]])))
	_write(folder.path_join("B4.json"), "B4", _state(result, []))
	ReliefScale.apply(layout, overlay)
	result.base_moved = layout.places.base_moved.duplicate()
	var solved: Dictionary = SpaceElevation.solve(catalogue, overlay, layout, parallel)
	GroundChoice.write_elevation(layout, solved)
	_write(folder.path_join("B6.json"), "B6", _state(result, [["base_moved", result.base_moved], ["solved", solved]]))
	PathRules.find_all(layout, catalogue, overlay, result.surface)
	var paces: Dictionary = WaterFlow.paces(catalogue, overlay)
	WaterFlow.give_paces(layout, paces)
	var flows: Dictionary = WaterFlow.field(catalogue, layout)
	_write(folder.path_join("B8.json"), "B8", _state(result, [["paces", paces], ["flows", flows]]))
	result.overlay.claim()
	result.overlay.forget_resolved()
	var seated: int = LayoutSeat.seat_vertical(result.layout, result.catalogue, result.overlay, result.vertical)
	_write(folder.path_join("B9.json"), "B9", _state(result, [["seated", seated]]))
	MazeRule.of(result.catalogue).adopt(result.overlay)
	LayoutFacts.fill(result.catalogue, result.overlay)
	_write(folder.path_join("B9f.json"), "B9f", _state(result, []))
	return result

func apply_spaces(layout: MapLayout, section: Dictionary, rules: SpaceRules, positions: Dictionary, settled: Callable) -> void:
	var started: int = Time.get_ticks_usec()
	GroundChoice.of(layout)
	LayoutSpaces.mark_falls(layout)
	var reshaped: bool = not layout.frames.spaces.is_empty() or not layout.places.local.is_empty()
	layout.frames.reset()
	layout.rects.reset()
	layout.lifted.reset()
	layout.places.reset(positions)
	layout.claimed.reset()
	layout.doors.reset()
	layout.land.under.clear()
	layout.frames.order.clear()
	GroundChoice.drop_elevation(layout)
	layout.index_world_without({})
	layout.warnings.clear()
	layout.superseded.clear()
	layout.rejected.clear()
	layout.in_world.clear()
	layout.version += 1
	layout.derived = {}
	layout.rules_census = {}
	layout.rules_dropped = []
	layout.rules_source = ""
	if rules != null:
		layout.derived = SpaceEntries.rules_entries(rules.entries)
		layout.rules_census = rules.census
		layout.rules_dropped = rules.dropped
		layout.rules_source = rules.source
	var names: Dictionary[String, bool] = {}
	for id: StringName in layout.derived:
		names[str(id)] = true
	for key: Variant in section:
		if section[key] is Dictionary:
			names[str(key)] = true
	var keys: Array = names.keys()
	keys.sort()
	var candidates: Array[Dictionary] = []
	for key: Variant in keys:
		var id := StringName(str(key))
		var hand: Dictionary = section.get(str(key), {}) if section.get(str(key), {}) is Dictionary else {}
		var record: Dictionary = SpaceEntries.resolve_entry(layout, id, hand, layout.derived.get(id, {}))
		if not record.is_empty():
			candidates.append(record)
	candidates = SpaceEntries.give_way(layout, candidates)
	var groups: Array[Dictionary] = []
	for record: Dictionary in candidates:
		if str((record["entry"] as Dictionary).get("display", "")) == "group":
			groups.append(record)
	for record: Dictionary in groups:
		candidates.erase(record)
	var resolved_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["claimed"] as Array).size()
		var size_b: int = (b["claimed"] as Array).size()
		return size_a < size_b or (size_a == size_b and str(a["id"]) < str(b["id"])))
	var holder: Dictionary[String, StringName] = {}
	for attempt: int in range(candidates.size() + 1):
		holder.clear()
		var by_id: Dictionary[StringName, Dictionary] = {}
		for record: Dictionary in candidates:
			by_id[record["id"]] = record
			var own: Array[String] = []
			for room: String in record["claimed"]:
				if not holder.has(room):
					holder[room] = record["id"]
					own.append(room)
			record["members"] = own
		var dropped: Array[Dictionary] = []
		var unsettled: Dictionary[StringName, bool] = {}
		for record: Dictionary in candidates:
			if not SpaceEntries.settle_front(layout, record, holder):
				dropped.append(record)
				unsettled[record["id"]] = true
		for record: Dictionary in candidates:
			record["parent"] = SpaceEntries.parent_of(layout, record, holder, by_id)
		for record: Dictionary in candidates:
			if unsettled.has(record["id"]):
				continue
			var seen: Dictionary[StringName, bool] = {record["id"]: true}
			var up: StringName = record["parent"]
			var circular: bool = false
			while up != MapLayout.WORLD:
				if seen.has(up):
					circular = true
					break
				seen[up] = true
				up = StringName(str((by_id.get(up, {}) as Dictionary).get("parent", MapLayout.WORLD)))
			if circular:
				layout.warnings.append("Space %s is entered from inside itself" % record["id"])
				dropped.append(record)
		for record: Dictionary in candidates:
			if not unsettled.has(record["id"]) and not record in dropped and LayoutPlacement.stands_in_world(layout, record, holder):
				dropped.append(record)
				layout.in_world.append(record["id"])
		if dropped.is_empty():
			break
		for record: Dictionary in dropped:
			candidates.erase(record)
	for record: Dictionary in candidates:
		layout.frames.spaces[record["id"]] = record
		layout.doors.set_front_way(record["id"], record["front"])
		record["frame"] = LayoutPlacement.frame_numbers(layout, record)
	LayoutSpaces.settle_groups(layout, groups, holder)
	settled.call(holder, groups)
	var settled_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	if layout.frames.spaces.is_empty():
		RoomPositions.place_by_hand(layout)
		if rules != null:
			RoomPositions.place_detached(layout)
		RoomPositions.apply_world_sizes(layout)
		LayoutLand.place_under_bridges(layout)
		SpaceNesting.warn_shared_cells(layout, MapLayout.WORLD, layout.index_of(MapLayout.WORLD))
		layout.surface_version += 1
		if rules != null:
			StoreyRule.settle(layout)
		layout.apply_ms = {"resolve": snappedf(resolved_ms, 0.1), "total": snappedf(settled_ms, 0.1)}
		return
	layout.index_world_without(holder)
	for id: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[id]
		LayoutPlacement.lay_out(layout, record)
		for room: String in record["members"]:
			layout.frames.frame_of[room] = id
	RoomPositions.place_by_hand(layout)
	if rules != null:
		RoomPositions.place_detached(layout)
	RoomPositions.apply_world_sizes(layout)
	LayoutLand.place_under_bridges(layout)
	SpaceNesting.warn_shared_cells(layout, MapLayout.WORLD, layout.index_of(MapLayout.WORLD))
	var laid_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	layout.surface_version += 1
	LayoutPlacement.place_spaces(layout)
	if rules != null:
		StoreyRule.settle(layout)
	var total_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	layout.apply_ms = {"resolve": snappedf(resolved_ms, 0.1), "settle": snappedf(settled_ms - resolved_ms, 0.1),
		"lay_out": snappedf(laid_ms - settled_ms, 0.1), "place": snappedf(total_ms - laid_ms, 0.1), "total": snappedf(total_ms, 0.1)}

func _state(result: LayoutPipeline.LayoutResult, extra: Array) -> Array:
	return [["layout", result.layout], ["catalogue", result.catalogue], ["overlay", result.overlay], ["rules", result.rules], ["extra", extra]]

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
			cases.append({"degrees": degrees, "radians": radians, "point": point, "turn": turn, "scaled": scaled,
				"turn_inverse": turn.inverse(), "scaled_inverse": scaled.inverse(), "xform": scaled * point,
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
		_file.store_string("{\"native\":%s}" % JSON.stringify(value.get_class()))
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
