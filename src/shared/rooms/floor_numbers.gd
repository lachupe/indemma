class_name FloorNumbers
extends RefCounted

const STEP: float = 4096.0

const LEADING: PackedStringArray = ["key", "hidden", "lift"]
const PARAMS: PackedStringArray = [
	"ground_color", "terrain_type", "map_origin", "room_scale", "world_grid", "grid_shift",
	"cell_blend", "cell_grounds", "water_near", "rect_count", "ground_rects", "rect_grounds",
	"road_widths", "edge_widths", "road_styles", "road_partner_styles", "road_offsets",
	"land_sides", "land_spanned", "land_spans", "water_edges", "land_cells",
	"bank_lit", "bank_slopes", "bank_slope_ends", "bank_shades", "bank_shade_ends",
	"course", "pool", "relief_in_uv2"]
const RELIEF: PackedStringArray = ["relief", "holes", "edge", "raises", "scale"]
const ORDER: PackedStringArray = LEADING + PARAMS + RELIEF

static func numbers(room_floor: RoomFloor) -> Dictionary:
	var out: Dictionary = {}
	if not room_floor.laid:
		return out
	var inputs: Dictionary = room_floor.input
	var params: Dictionary = inputs["params"]
	out["key"] = room_floor.key
	out["hidden"] = bool(inputs["hidden"])
	out["lift"] = inputs["lift"]
	for name: String in PARAMS:
		if params.has(name):
			out[name] = params[name]
	for name: String in RELIEF:
		if inputs.has(name):
			out[name] = inputs[name]
	return out

static func canonical(held: Dictionary) -> PackedByteArray:
	var parts: Array = []
	for name: String in ORDER:
		if held.has(name):
			var values := PackedInt64Array()
			append_ints(values, held[name])
			parts.append([name, values])
	return var_to_bytes(parts)

static func digest_of_bytes(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()

static func digest(held: Dictionary) -> String:
	return digest_of_bytes(canonical(held))

static func append_ints(out: PackedInt64Array, value: Variant) -> void:
	match typeof(value):
		TYPE_BOOL:
			out.append(1 if value else 0)
		TYPE_INT:
			var whole: int = value
			out.append(whole)
		TYPE_FLOAT:
			var real: float = value
			out.append(roundi(real * STEP))
		TYPE_STRING:
			var text: String = value
			out.append_array(PackedInt64Array(Array(text.to_utf8_buffer())))
		TYPE_VECTOR2:
			var pair: Vector2 = value
			append_floats(out, [pair.x, pair.y])
		TYPE_VECTOR3:
			var triple: Vector3 = value
			append_floats(out, [triple.x, triple.y, triple.z])
		TYPE_VECTOR4:
			var quad: Vector4 = value
			append_floats(out, [quad.x, quad.y, quad.z, quad.w])
		TYPE_COLOR:
			var colour: Color = value
			append_floats(out, [colour.r, colour.g, colour.b, colour.a])
		TYPE_RECT2:
			var box: Rect2 = value
			append_floats(out, [box.position.x, box.position.y, box.size.x, box.size.y])
		TYPE_PACKED_FLOAT32_ARRAY:
			var reals: PackedFloat32Array = value
			out.append(reals.size())
			for real: float in reals:
				out.append(roundi(real * STEP))
		TYPE_PACKED_VECTOR4_ARRAY:
			var quads: PackedVector4Array = value
			out.append(quads.size())
			for quad: Vector4 in quads:
				append_floats(out, [quad.x, quad.y, quad.z, quad.w])
		TYPE_PACKED_COLOR_ARRAY:
			var colours: PackedColorArray = value
			out.append(colours.size())
			for colour: Color in colours:
				append_floats(out, [colour.r, colour.g, colour.b, colour.a])
		TYPE_ARRAY:
			var items: Array = value
			out.append(items.size())
			for item: Variant in items:
				append_ints(out, item)
		_:
			push_error("FloorNumbers: no canonical form for type %d" % typeof(value))

static func append_floats(out: PackedInt64Array, reals: Array[float]) -> void:
	for real: float in reals:
		out.append(roundi(real * STEP))

static func needs_picture(held: Dictionary) -> bool:
	if held.is_empty() or bool(held["hidden"]) or str(held["key"]) != GroundProducer.LAND:
		return false
	return has_road(held) or has_border(held) or has_shore(held) or held.has("relief")

static func has_road(held: Dictionary) -> bool:
	var widths: Vector4 = held.get("road_widths", Vector4.ZERO)
	return widths != Vector4.ZERO

static func has_border(held: Dictionary) -> bool:
	var rects: int = held.get("rect_count", 0)
	if rects > 0:
		return true
	var cells: PackedColorArray = held.get("cell_grounds", PackedColorArray())
	if cells.size() != 9:
		return false
	var own: Color = cells[4]
	for cell: Color in cells:
		if cell.a > 0.0 and (floorf(cell.a) != floorf(own.a) or not Color(cell.r, cell.g, cell.b).is_equal_approx(Color(own.r, own.g, own.b))):
			return true
	return false

static func has_shore(held: Dictionary) -> bool:
	var edges: Vector4 = held.get("water_edges", Vector4.ZERO)
	var sides: Vector4 = held.get("land_sides", Vector4.ZERO)
	var cells: int = held.get("land_cells", 0)
	return bool(held.get("water_near", false)) or bool(held.get("bank_lit", false)) or edges != Vector4.ZERO \
		or sides != Vector4.ZERO or cells != 0

static func relief_heights(room_floor: RoomFloor) -> Dictionary:
	var inputs: Dictionary = room_floor.input
	if not room_floor.laid or not inputs.has("relief"):
		return {}
	var relief: PackedFloat32Array = inputs["relief"]
	var holes: Array[Rect2] = []
	holes.assign(inputs.get("holes", []))
	var raises: PackedFloat32Array = inputs.get("raises", PackedFloat32Array())
	var edge: PackedFloat32Array = inputs.get("edge", PackedFloat32Array())
	var arrays: Array = GroundProducer.relief_arrays(relief, holes, 0.0, raises, edge)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var heights := PackedFloat32Array()
	for vertex: Vector3 in vertices:
		heights.append(vertex.y)
	var shades := PackedFloat32Array()
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	for pair: Vector2 in uv:
		shades.append(pair.x)
	var lines: Array = ReliefMaths.relief_lines(holes)
	var xs: PackedFloat32Array = lines[0]
	return {"columns": xs.size(), "heights": heights.to_byte_array(), "shades": shades.to_byte_array()}

static func entry(room_floor: RoomFloor) -> Dictionary:
	var held: Dictionary = numbers(room_floor)
	if not needs_picture(held):
		return {}
	var out: Dictionary = {"raw": var_to_bytes(held), "digest": digest(held)}
	var heights: Dictionary = relief_heights(room_floor)
	if not heights.is_empty():
		out["relief"] = heights
	return out
