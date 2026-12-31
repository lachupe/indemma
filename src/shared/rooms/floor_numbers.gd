class_name FloorNumbers
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const STEP: float = 4096.0

const LEADING: PackedStringArray = ["key", "hidden", "lift"]
const PARAMS: PackedStringArray = [
	"ground_color", "terrain_type", "map_origin", "room_scale", "world_grid", "grid_shift",
	"cell_blend", "cell_grounds", "water_near", "rect_count", "ground_rects", "rect_grounds",
	"road_widths", "edge_widths", "road_styles", "road_partner_styles", "road_offsets",
	"land_sides", "land_spanned", "land_spans", "water_edges", "land_cells",
	"bank_lit", "bank_slopes", "bank_slope_ends", "bank_shades", "bank_shade_ends",
	"course", "pool", "edge_kinds", "marsh", "quay_corners", "weathered", "floor_kind", "culture_floor", "land_round", "smooth_rock"]
const ORDER: PackedStringArray = LEADING + PARAMS

static func numbers_as_drawn(room_floor: RoomFloor, floor_name: String) -> Dictionary:
	LapSpy.lap("floor_numbers:17")
	var out: Dictionary = {}
	LapSpy.lap("floor_numbers:18")
	if not room_floor.laid:
		LapSpy.lap("floor_numbers:19")
		return out
	LapSpy.lap("floor_numbers:20")
	floor_name = RoomFloors.on_ground(room_floor.catalogue, room_floor.id, floor_name)
	LapSpy.lap("floor_numbers:21")
	var inputs: Dictionary = room_floor.input
	LapSpy.lap("floor_numbers:22")
	var params: Dictionary = inputs["params"]
	LapSpy.lap("floor_numbers:23")
	out["key"] = room_floor.key
	LapSpy.lap("floor_numbers:24")
	out["hidden"] = bool(inputs["hidden"])
	LapSpy.lap("floor_numbers:25")
	out["lift"] = inputs["lift"]
	LapSpy.lap("floor_numbers:26")
	for name: String in PARAMS:
		LapSpy.lap("floor_numbers:27")
		if params.has(name):
			LapSpy.lap("floor_numbers:28")
			out[name] = params[name]
	LapSpy.lap("floor_numbers:29")
	var drawn: int = int(params.get("terrain_type", 0))
	LapSpy.lap("floor_numbers:30")
	if params.has("terrain_type"):
		LapSpy.lap("floor_numbers:31")
		drawn = RoomFloors.drawn_kind(drawn, floor_name)
		LapSpy.lap("floor_numbers:32")
		out["terrain_type"] = drawn
	LapSpy.lap("floor_numbers:33")
	out.merge(FloorLook.numbers_of(room_floor, floor_name, drawn), true)
	LapSpy.lap("floor_numbers:34")
	return out

static func canonical(held: Dictionary) -> PackedByteArray:
	LapSpy.lap("floor_numbers:37")
	var parts: Array = []
	LapSpy.lap("floor_numbers:38")
	for name: String in ORDER:
		LapSpy.lap("floor_numbers:39")
		if held.has(name):
			LapSpy.lap("floor_numbers:40")
			var values := PackedInt64Array()
			LapSpy.lap("floor_numbers:41")
			append_ints(values, held[name])
			LapSpy.lap("floor_numbers:42")
			parts.append([name, values])
	LapSpy.lap("floor_numbers:43")
	return var_to_bytes(parts)

static func digest_of_bytes(bytes: PackedByteArray) -> String:
	LapSpy.lap("floor_numbers:46")
	var context := HashingContext.new()
	LapSpy.lap("floor_numbers:47")
	context.start(HashingContext.HASH_SHA256)
	LapSpy.lap("floor_numbers:48")
	context.update(bytes)
	LapSpy.lap("floor_numbers:49")
	return context.finish().hex_encode()

static func digest(held: Dictionary) -> String:
	LapSpy.lap("floor_numbers:52")
	return digest_of_bytes(canonical(held))

static func append_ints(out: PackedInt64Array, value: Variant) -> void:
	LapSpy.lap("floor_numbers:55")
	match typeof(value):
		TYPE_BOOL:
			LapSpy.lap("floor_numbers:57")
			out.append(1 if value else 0)
		TYPE_INT:
			LapSpy.lap("floor_numbers:59")
			var whole: int = value
			LapSpy.lap("floor_numbers:60")
			out.append(whole)
		TYPE_FLOAT:
			LapSpy.lap("floor_numbers:62")
			var real: float = value
			LapSpy.lap("floor_numbers:63")
			out.append(roundi(real * STEP))
		TYPE_STRING:
			LapSpy.lap("floor_numbers:65")
			var text: String = value
			LapSpy.lap("floor_numbers:66")
			out.append_array(PackedInt64Array(Array(text.to_utf8_buffer())))
		TYPE_VECTOR2:
			LapSpy.lap("floor_numbers:68")
			var pair: Vector2 = value
			LapSpy.lap("floor_numbers:69")
			append_floats(out, [pair.x, pair.y])
		TYPE_VECTOR3:
			LapSpy.lap("floor_numbers:71")
			var triple: Vector3 = value
			LapSpy.lap("floor_numbers:72")
			append_floats(out, [triple.x, triple.y, triple.z])
		TYPE_VECTOR4:
			LapSpy.lap("floor_numbers:74")
			var quad: Vector4 = value
			LapSpy.lap("floor_numbers:75")
			append_floats(out, [quad.x, quad.y, quad.z, quad.w])
		TYPE_COLOR:
			LapSpy.lap("floor_numbers:77")
			var colour: Color = value
			LapSpy.lap("floor_numbers:78")
			append_floats(out, [colour.r, colour.g, colour.b, colour.a])
		TYPE_RECT2:
			LapSpy.lap("floor_numbers:80")
			var box: Rect2 = value
			LapSpy.lap("floor_numbers:81")
			append_floats(out, [box.position.x, box.position.y, box.size.x, box.size.y])
		TYPE_PACKED_FLOAT32_ARRAY:
			LapSpy.lap("floor_numbers:83")
			var reals: PackedFloat32Array = value
			LapSpy.lap("floor_numbers:84")
			out.append(reals.size())
			LapSpy.lap("floor_numbers:85")
			for real: float in reals:
				LapSpy.lap("floor_numbers:86")
				out.append(roundi(real * STEP))
		TYPE_PACKED_VECTOR4_ARRAY:
			LapSpy.lap("floor_numbers:88")
			var quads: PackedVector4Array = value
			LapSpy.lap("floor_numbers:89")
			out.append(quads.size())
			LapSpy.lap("floor_numbers:90")
			for quad: Vector4 in quads:
				LapSpy.lap("floor_numbers:91")
				append_floats(out, [quad.x, quad.y, quad.z, quad.w])
		TYPE_PACKED_COLOR_ARRAY:
			LapSpy.lap("floor_numbers:93")
			var colours: PackedColorArray = value
			LapSpy.lap("floor_numbers:94")
			out.append(colours.size())
			LapSpy.lap("floor_numbers:95")
			for colour: Color in colours:
				LapSpy.lap("floor_numbers:96")
				append_floats(out, [colour.r, colour.g, colour.b, colour.a])
		TYPE_ARRAY:
			LapSpy.lap("floor_numbers:98")
			var items: Array = value
			LapSpy.lap("floor_numbers:99")
			out.append(items.size())
			LapSpy.lap("floor_numbers:100")
			for item: Variant in items:
				LapSpy.lap("floor_numbers:101")
				append_ints(out, item)
		_:
			LapSpy.lap("floor_numbers:103")
			push_error("FloorNumbers: no canonical form for type %d" % typeof(value))

static func append_floats(out: PackedInt64Array, reals: Array[float]) -> void:
	LapSpy.lap("floor_numbers:106")
	for real: float in reals:
		LapSpy.lap("floor_numbers:107")
		out.append(roundi(real * STEP))

static func needs_picture(held: Dictionary) -> bool:
	LapSpy.lap("floor_numbers:110")
	if held.is_empty() or bool(held["hidden"]):
		LapSpy.lap("floor_numbers:111")
		return false
	LapSpy.lap("floor_numbers:112")
	return has_road(held) or has_border(held) or has_shore(held) or has_water(held)

static func has_road(held: Dictionary) -> bool:
	LapSpy.lap("floor_numbers:115")
	var widths: Vector4 = held.get("road_widths", Vector4.ZERO)
	LapSpy.lap("floor_numbers:116")
	return widths != Vector4.ZERO

static func has_border(held: Dictionary) -> bool:
	LapSpy.lap("floor_numbers:119")
	var rects: int = held.get("rect_count", 0)
	LapSpy.lap("floor_numbers:120")
	if rects > 0:
		LapSpy.lap("floor_numbers:121")
		return true
	LapSpy.lap("floor_numbers:122")
	var cells: PackedColorArray = held.get("cell_grounds", PackedColorArray())
	LapSpy.lap("floor_numbers:123")
	if cells.size() != 9:
		LapSpy.lap("floor_numbers:124")
		return false
	LapSpy.lap("floor_numbers:125")
	var own: Color = cells[4]
	LapSpy.lap("floor_numbers:126")
	for cell: Color in cells:
		LapSpy.lap("floor_numbers:127")
		if cell.a > 0.0 and (floorf(cell.a) != floorf(own.a) or not Color(cell.r, cell.g, cell.b).is_equal_approx(Color(own.r, own.g, own.b))):
			LapSpy.lap("floor_numbers:128")
			return true
	LapSpy.lap("floor_numbers:129")
	return false

static func has_shore(held: Dictionary) -> bool:
	LapSpy.lap("floor_numbers:132")
	if is_bottom(held):
		LapSpy.lap("floor_numbers:133")
		return false
	LapSpy.lap("floor_numbers:134")
	var edges: Vector4 = held.get("water_edges", Vector4.ZERO)
	LapSpy.lap("floor_numbers:135")
	var sides: Vector4 = held.get("land_sides", Vector4.ZERO)
	LapSpy.lap("floor_numbers:136")
	var cells: int = held.get("land_cells", 0)
	LapSpy.lap("floor_numbers:137")
	return bool(held.get("water_near", false)) or bool(held.get("bank_lit", false)) or edges != Vector4.ZERO \
		or sides != Vector4.ZERO or cells != 0

static func is_bottom(held: Dictionary) -> bool:
	LapSpy.lap("floor_numbers:141")
	return int(held.get("terrain_type", 0)) == GroundKinds.TYPES["UNDERWATER"]

static func has_water(held: Dictionary) -> bool:
	LapSpy.lap("floor_numbers:144")
	return str(held["key"]) != GroundProducer.LAND and not is_bottom(held)

static func stored(held: Dictionary) -> Dictionary:
	LapSpy.lap("floor_numbers:147")
	var out: Dictionary = held.duplicate()
	LapSpy.lap("floor_numbers:148")
	for name: String in out:
		LapSpy.lap("floor_numbers:149")
		if typeof(out[name]) == TYPE_PACKED_VECTOR4_ARRAY:
			LapSpy.lap("floor_numbers:150")
			var quads: PackedVector4Array = out[name]
			LapSpy.lap("floor_numbers:151")
			out[name] = Array(quads)
	LapSpy.lap("floor_numbers:152")
	return out

static func entry(room_floor: RoomFloor, floor_name: String) -> Dictionary:
	LapSpy.lap("floor_numbers:155")
	return entry_of(numbers_as_drawn(room_floor, floor_name))

static func entry_of(held: Dictionary) -> Dictionary:
	LapSpy.lap("floor_numbers:158")
	if not needs_picture(held):
		LapSpy.lap("floor_numbers:159")
		return {}
	LapSpy.lap("floor_numbers:160")
	return {"raw": var_to_bytes(stored(held)), "digest": digest(held)}
