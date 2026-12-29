extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const GRANITE: Shader = preload("res://tools/crossroads_stage/granite.gdshader")
const DATA := "res://tools/crossroads_stage/crossroads.json"
const BODIES := "res://assets/creatures/tripo/players/%s_Tripo.glb"
const WELL := 7.0
const LIP := Vector2(60.0, 120.0)
const EYE_OF_WELL := 4.0
const GALLERY := 7.0
const ROAD := 8.0
const GALLERY_END := 24.0
const ROAD_END := 32.0
const ROAD_LIT := 21.0
const WALL := 2.4
const WALL_HIGH := 8.4
const CUT_HIGH := 0.8
const CUT_TONE := 0.12
const STOREY := 4.6
const RISER := 0.2
const WAIST := 0.6
const SLAB := 0.8
const FOOT := -23.0
const COPPER := -13.8
const PIER_TOP := 9.8
const PIER_END := 1.25
const SHAFT_SHARE := 0.82
const FLUTE_AXIS := 0.55
const FLUTE_HALF := 0.0465
const FLUTE_DEEP := 0.053
const CLIP := 0.09
const WALL_CLIP := 0.16
const RAIL_HIGH := 1.0
const RAIL := 0.15
const SMALL_FOOT := -11.6
const SMALL_GOING := 0.3
const SMALL_HALF := 0.9
const SMALL_CHEEK := 0.25
const NICHE := Vector3(0.0, 0.42, 0.6)
const LOFT := Vector3(0.0, 1.5, 1.9)
const FLIGHTS: Array[Array] = [["landing", 60.0, 120.0, 0.0, 0], ["flight", 120.0, 510.0, 0.0, 69], ["landing", 510.0, 570.0, COPPER, 0],
	["flight", 570.0, 739.0, COPPER, 23], ["landing", 739.0, 804.0, -18.4, 0], ["flight", 804.0, 973.0, -18.4, 23]]
const SOLID_FROM := 865.0
const LIGHTS: Array[Vector4] = [
	Vector4(-6.2, 13.8, 3.2, 1.7), Vector4(6.2, 13.8, 3.2, 1.7), Vector4(-6.2, 20.6, 3.2, 1.5), Vector4(6.2, 20.6, 3.2, 1.5),
	Vector4(-6.2, -13.8, 3.2, 1.1), Vector4(6.2, -13.8, 3.2, 1.1), Vector4(-13.2, 7.0, 3.2, 1.4), Vector4(13.2, 7.0, 3.2, 1.4),
	Vector4(-13.2, -7.0, 3.2, 1.4), Vector4(13.2, -7.0, 3.2, 1.4), Vector4(-20.7, 0.0, 4.4, 0.8), Vector4(20.7, 0.0, 4.4, 0.8),
	Vector4(0.0, 8.8, 5.0, 1.0), Vector4(0.0, 0.0, -5.0, 1.0), Vector4(-6.2, 0.0, -11.2, 2.4), Vector4(0.0, 0.0, -20.0, 2.0)]


class Solid extends RefCounted:
	var ring: PackedVector2Array
	var low: float
	var high: float
	var kind: String

	func _init(plan: PackedVector2Array, from: float, to: float, what: String) -> void:
		ring = plan
		low = from
		high = to
		kind = what


class Built extends RefCounted:
	var root := Node3D.new()
	var stone := GreatWay.Sheet.new()
	var gabbro := GreatWay.Sheet.new()
	var paving := GreatWay.Sheet.new()
	var solids: Array[Solid] = []

	func _init() -> void:
		for sheet: GreatWay.Sheet in sheets():
			sheet.gain = GreatWay.BRIGHT_GAIN

	func sheets() -> Array[GreatWay.Sheet]:
		return [stone, gabbro, paving]

	func triangles() -> int:
		var total := 0
		for sheet: GreatWay.Sheet in sheets():
			total += sheet.count()
		return total

	func finish() -> void:
		var looks: Array[Vector4] = [Vector4(0.44, 0.435, 0.43, 0.45), Vector4(0.2, 0.215, 0.21, 0.32), Vector4(0.4, 0.395, 0.39, 0.38)]
		var drawn := sheets()
		for i: int in drawn.size():
			if drawn[i].count() == 0:
				continue
			var material := ShaderMaterial.new()
			material.shader = GRANITE
			material.set_shader_parameter(&"stone", Color(looks[i].x, looks[i].y, looks[i].z))
			material.set_shader_parameter(&"polish", looks[i].w)
			material.set_shader_parameter(&"gain", 1.0 / GreatWay.BRIGHT_GAIN)
			var instance := MeshInstance3D.new()
			instance.mesh = drawn[i].mesh(material)
			root.add_child(instance)


static func read() -> Dictionary:
	return TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(DATA)))


static func at(plan: Vector2, height: float) -> Vector3:
	return Vector3(plan.x, height, -plan.y)


static func spot(entry: Array) -> Vector3:
	return at(plan_of(entry), TypedRead.num_of(entry[2]) if entry.size() > 2 else 0.0)


static func plan_of(entry: Array) -> Vector2:
	return Vector2(TypedRead.num_of(entry[0]), TypedRead.num_of(entry[1]))


static func eye_of(stand: Vector3, look: Vector3) -> Vector3:
	var pose: Vector2 = CameraController.PRESETS[CameraController.HIGH_VIEW]
	var away := pose.y / (2.0 * tan(deg_to_rad(20.0)))
	var ahead := look - stand
	ahead.y = 0.0
	return stand + OrbitRig.FOLLOW_OFFSET - ahead.normalized() * away * cos(pose.x) + Vector3.UP * away * sin(pose.x)


static func polar(radius: float, degrees: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(degrees)) * radius


static func rect(from: Vector2, to: Vector2) -> PackedVector2Array:
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])


static func sector(inner: float, outer: float, from: float, to: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var parts := maxi(1, ceili((to - from) / 5.0))
	for i: int in parts + 1:
		ring.append(polar(outer, lerpf(from, to, float(i) / parts)))
	for i: int in parts + 1:
		ring.append(polar(inner, lerpf(to, from, float(i) / parts)))
	return ring


static func outward(ring: PackedVector2Array, i: int) -> Vector2:
	var area := 0.0
	for j: int in ring.size():
		area += ring[j].cross(ring[(j + 1) % ring.size()])
	var run := ring[(i + 1) % ring.size()] - ring[i]
	return Vector2(run.y, -run.x) * signf(area)


static func prism(built: Built, sheet: GreatWay.Sheet, ring: PackedVector2Array, low: float, high: float, tone: float, cap: float,
		kind: String, tones: PackedFloat32Array = PackedFloat32Array()) -> void:
	taper(sheet, ring, ring, low, high, tone, tones)
	for level: float in [low, high]:
		_cap(sheet, ring, level, Vector3.UP if level == high else Vector3.DOWN, cap if level == high else tone * 0.5)
	built.solids.append(Solid.new(ring, low, high, kind))


static func taper(sheet: GreatWay.Sheet, under: PackedVector2Array, over: PackedVector2Array, low: float, high: float, tone: float,
		tones: PackedFloat32Array = PackedFloat32Array()) -> void:
	for i: int in under.size():
		var j := (i + 1) % under.size()
		var shade := tone * (tones[i] if not tones.is_empty() else 1.0)
		sheet.quad(at(under[i], low), at(under[j], low), at(over[j], high), at(over[i], high), at(outward(under, i), 0.0), shade)


static func _cap(sheet: GreatWay.Sheet, ring: PackedVector2Array, level: float, toward: Vector3, tone: float) -> void:
	var order := Geometry2D.triangulate_polygon(ring)
	for i: int in range(0, order.size(), 3):
		sheet.triangle(at(ring[order[i]], level), at(ring[order[i + 1]], level), at(ring[order[i + 2]], level), toward, Vector3.ONE * tone)


static func pier_ring(pier: Dictionary, half: Vector2, clip: float, flute: float) -> PackedVector2Array:
	var centre := pier_centre(pier)
	var facing := deg_to_rad(TypedRead.num(pier, "bearing") + TypedRead.num(pier, "turn"))
	var ring := PackedVector2Array()
	for i: int in 4:
		var normal := Vector2.from_angle(facing + PI * 0.5 * i)
		var along := normal.orthogonal() * -1.0
		if along.dot(Vector2.from_angle(facing + PI * 0.5 * (i + 1))) < 0.0:
			along = -along
		var out := half.y if i % 2 == 0 else half.x
		var reach := half.x if i % 2 == 0 else half.y
		ring.append(centre + normal * out - along * (reach - clip))
		if flute > 0.0:
			for hand: float in [-1.0, 1.0]:
				var axis := hand * FLUTE_AXIS * reach
				for corner: Vector2 in [Vector2(-1.0, 0.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0)]:
					ring.append(centre + normal * (out - flute * corner.y) + along * (axis + FLUTE_HALF * corner.x))
		ring.append(centre + normal * out + along * (reach - clip))
	return ring


static func pier_centre(pier: Dictionary) -> Vector2:
	return polar(TypedRead.num(pier, "radius"), TypedRead.num(pier, "bearing"))


static func sight_gap(pier: Dictionary, size: Vector2, from: Vector2, to: Vector2) -> float:
	var ring := pier_ring(pier, size * 0.5, 0.0, 0.0)
	var corners := PackedVector2Array([ring[0], ring[2], ring[4], ring[6]])
	if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from, to]), corners).is_empty():
		return -1.0
	var least := INF
	for i: int in 4:
		var near := Geometry2D.get_closest_points_between_segments(from, to, corners[i], corners[(i + 1) % 4])
		least = minf(least, near[0].distance_to(near[1]))
	return least


static func pier_size(data: Dictionary) -> Vector2:
	var size := TypedRead.dict(data, "pier")
	return Vector2(TypedRead.num(size, "width"), TypedRead.num(size, "depth"))


static func build(data: Dictionary) -> Built:
	var built := Built.new()
	_floors(built, data)
	_shaft(built)
	_stair(built)
	_small_stair(built)
	for entry: Variant in TypedRead.arr(data, "piers"):
		_pier(built, TypedRead.dict_of(entry), pier_size(data))
	_guard(built, data)
	built.finish()
	for lamp: Vector4 in LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.76, 0.5)
		light.omni_range = 13.0
		light.light_energy = lamp.w
		light.position = at(Vector2(lamp.x, lamp.y), lamp.z)
		built.root.add_child(light)
	return built


static func _floors(built: Built, data: Dictionary) -> void:
	var turns := PackedFloat32Array()
	for i: int in 120:
		turns.append(i * 3.0)
	var corner := rad_to_deg(atan2(ROAD, GALLERY))
	turns.append_array([corner, 180.0 - corner, 180.0 + corner, 360.0 - corner])
	turns.sort()
	for i: int in turns.size():
		var first := turns[i]
		var second := turns[i + 1] if i + 1 < turns.size() else 360.0
		built.paving.quad(at(polar(WELL, first), 0.0), at(_block_edge(first), 0.0), at(_block_edge(second), 0.0), at(polar(WELL, second), 0.0),
			Vector3.UP, 1.0)
	for hand: float in [-1.0, 1.0]:
		_ground(built, Vector2(-GALLERY, hand * ROAD), Vector2(GALLERY, hand * GALLERY_END), 1.0)
		_ground(built, Vector2(hand * GALLERY, -ROAD), Vector2(hand * ROAD_LIT, ROAD), 1.0)
		built.paving.strip(at(Vector2(hand * ROAD_LIT, -ROAD), 0.0), at(Vector2(hand * ROAD_LIT, ROAD), 0.0),
			at(Vector2(hand * ROAD_END, ROAD), 0.0), at(Vector2(hand * ROAD_END, -ROAD), 0.0), Vector3.UP, 1.0, 0.05)
	var zone := TypedRead.arr(data, "floor")
	var low := Vector2(TypedRead.num_of(zone[0]), TypedRead.num_of(zone[1]))
	var high := Vector2(TypedRead.num_of(zone[2]), TypedRead.num_of(zone[3]))
	var lane := TypedRead.num(data, "approach")
	for x: float in [low.x, -lane, lane, high.x]:
		_inlay(built, Vector2(x - 0.07, low.y), Vector2(x + 0.07, high.y))
	for y: float in [low.y, high.y]:
		for hand: float in [-1.0, 1.0]:
			_inlay(built, Vector2(hand * (lane + 0.07), y - 0.07), Vector2(hand * (high.x + 0.07), y + 0.07))
	for i: int in 120:
		built.gabbro.quad(at(polar(7.5, i * 3.0), 0.01), at(polar(7.7, i * 3.0), 0.01), at(polar(7.7, i * 3.0 + 3.0), 0.01),
			at(polar(7.5, i * 3.0 + 3.0), 0.01), Vector3.UP, 0.8)


static func _block_edge(degrees: float) -> Vector2:
	var way := Vector2.from_angle(deg_to_rad(degrees))
	return way * minf(GALLERY / maxf(absf(way.x), 1e-6), ROAD / maxf(absf(way.y), 1e-6))


static func _ground(built: Built, from: Vector2, to: Vector2, tone: float) -> void:
	built.paving.quad(at(from, 0.0), at(Vector2(to.x, from.y), 0.0), at(to, 0.0), at(Vector2(from.x, to.y), 0.0), Vector3.UP, tone)


static func _inlay(built: Built, from: Vector2, to: Vector2) -> void:
	built.gabbro.quad(at(from, 0.01), at(Vector2(to.x, from.y), 0.01), at(to, 0.01), at(Vector2(from.x, to.y), 0.01), Vector3.UP, 0.8)


static func _pier(built: Built, pier: Dictionary, size: Vector2) -> void:
	var half := size * 0.5
	var tones := PackedFloat32Array()
	for face: int in 4:
		tones.append_array([1.0, 0.3, 0.22, 0.3, 1.0, 0.3, 0.22, 0.3, 1.0, 1.15])
	var foot := FOOT
	var under := pier
	var bearing := half
	if pier.has("support"):
		var support := TypedRead.dict(pier, "support")
		under = pier.duplicate()
		under["radius"] = TypedRead.num(support, "radius")
		bearing = Vector2(size.x, TypedRead.num(support, "depth")) * 0.5
		prism(built, built.stone, pier_ring(under, bearing * SHAFT_SHARE, CLIP, FLUTE_DEEP), FOOT, -0.55, 1.0, 1.0, "pier", tones)
		prism(built, built.stone, pier_ring(under, bearing * 0.9, CLIP, 0.0), -0.55, -0.25, 1.1, 1.3, "pier")
		foot = -0.25
	var shaft := pier_ring(pier, half * SHAFT_SHARE, CLIP, FLUTE_DEEP)
	prism(built, built.stone, shaft, foot, PIER_TOP - PIER_END, 1.0, CUT_TONE, "pier", tones)
	for level: float in [FOOT, 0.0]:
		var block := under if level < 0.0 else pier
		var seat := bearing if level < 0.0 else half
		prism(built, built.gabbro, pier_ring(block, seat, CLIP, 0.0), level, level + PIER_END * 0.62, 1.0, 1.5, "pier")
		prism(built, built.gabbro, pier_ring(block, seat * 0.92, CLIP, 0.0), level + PIER_END * 0.62, level + PIER_END * 0.75, 0.35, 1.0, "pier")
		taper(built.stone, pier_ring(block, seat * 0.98, CLIP, 0.0), pier_ring(block, seat * 0.84, CLIP, 0.0), level + PIER_END * 0.75, level + PIER_END, 1.25)
	var from := PIER_TOP - PIER_END
	for course: Vector2 in [Vector2(0.25, 0.88), Vector2(0.33, 0.94), Vector2(0.42, 1.0)]:
		prism(built, built.stone, pier_ring(pier, half * course.y, CLIP, 0.0), from, from + PIER_END * course.x, 0.95 + course.x, 1.1, "pier")
		from += PIER_END * course.x
	var spring := pier_ring(pier, half * 0.72, CLIP, 0.0)
	var lean := PackedVector2Array()
	for point: Vector2 in spring:
		lean.append(point - pier_centre(pier).normalized() * 0.4)
	taper(built.stone, spring, lean, PIER_TOP, PIER_TOP + 0.9, 0.9)
	_cap(built.stone, lean, PIER_TOP + 0.9, Vector3.UP, CUT_TONE)


static func _guard(built: Built, data: Dictionary) -> void:
	var rim := TypedRead.num(data, "rim")
	var from := LIP.y
	var to := 360.0 + LIP.x
	prism(built, built.gabbro, sector(WELL, rim, from, to), 0.0, 0.2, 1.0, 1.4, "guard")
	prism(built, built.stone, sector(WELL, rim, from, to), RAIL_HIGH - 0.17, RAIL_HIGH, 1.1, 1.3, "guard")
	for turn: float in [LIP.x - 1.2, LIP.y + 1.2]:
		prism(built, built.gabbro, sector(WELL - 0.02, rim + 0.02, turn - 1.2, turn + 1.2), 0.0, RAIL_HIGH + 0.18, 1.0, 1.5, "guard")
	var posts := roundi((to - from) / 7.0)
	for i: int in posts + 1:
		var turn := lerpf(from, to, float(i) / posts)
		prism(built, built.stone, sector(WELL + 0.05, rim - 0.05, turn - 0.8, turn + 0.8), 0.2, RAIL_HIGH - 0.17, 0.9, 1.0, "guard")
	_inner_rail(built, LIP.x, LIP.y, 0.0)
	var edge := polar(EYE_OF_WELL, LIP.x)
	var end := polar(WELL, LIP.x)
	var aside := polar(0.07, LIP.x + 90.0)
	prism(built, built.stone, PackedVector2Array([edge - aside, end - aside, end + aside, edge + aside]), RAIL_HIGH - 0.22, RAIL_HIGH, 1.1, 1.3, "guard")


static func _inner_rail(built: Built, from: float, to: float, level: float) -> void:
	prism(built, built.stone, sector(EYE_OF_WELL, EYE_OF_WELL + RAIL, from, to), level + RAIL_HIGH - 0.22, level + RAIL_HIGH, 1.1, 1.3, "rail")
	var posts := maxi(1, roundi((to - from) / 10.0))
	for i: int in posts:
		var turn := lerpf(from, to, (i + 0.5) / posts)
		prism(built, built.stone, sector(EYE_OF_WELL, EYE_OF_WELL + RAIL, turn - 0.8, turn + 0.8), level, level + RAIL_HIGH - 0.22, 0.9, 1.0, "rail")


static func _stair(built: Built) -> void:
	for flight: Array in FLIGHTS:
		var from := TypedRead.num_of(flight[1])
		var to := TypedRead.num_of(flight[2])
		var level := TypedRead.num_of(flight[3])
		var risers := int(TypedRead.num_of(flight[4]))
		if risers == 0:
			prism(built, built.stone, sector(EYE_OF_WELL, WELL, from, to), level - SLAB, level, 0.9, 1.1, "stair")
			if level < 0.0:
				_inner_rail(built, from, to, level)
			continue
		var going := (to - from) / (risers - 1)
		for i: int in risers - 1:
			var turn := from + going * i
			var top := level - RISER * (i + 1)
			var under := FOOT if risers < 69 and turn >= SOLID_FROM else top - RISER - WAIST
			prism(built, built.stone, sector(EYE_OF_WELL, WELL, turn, turn + going), under, top, 0.62, 0.95, "stair")
			built.stone.quad(at(polar(EYE_OF_WELL + RAIL, turn + going * 0.84), top + 0.008), at(polar(WELL, turn + going * 0.84), top + 0.008),
				at(polar(WELL, turn + going), top + 0.008), at(polar(EYE_OF_WELL + RAIL, turn + going), top + 0.008), Vector3.UP, 1.55)
			prism(built, built.stone, sector(EYE_OF_WELL, EYE_OF_WELL + RAIL, turn, turn + going), top + RAIL_HIGH - 0.22, top + RAIL_HIGH, 1.1, 1.3, "rail")
			if i % 4 == 1:
				prism(built, built.stone, sector(EYE_OF_WELL, EYE_OF_WELL + RAIL, turn, turn + going * 0.6), top, top + RAIL_HIGH - 0.22, 0.9, 1.0, "rail")


static func _small_stair(built: Built) -> void:
	var steps := roundi(STOREY / RISER)
	for i: int in steps:
		var front := SMALL_FOOT - SMALL_GOING * i
		var top := RISER * (i + 1)
		prism(built, built.stone, rect(Vector2(-SMALL_HALF, front - SMALL_GOING), Vector2(SMALL_HALF, front)), 0.0, top, 0.7, 1.0, "small stair")
		built.stone.quad(at(Vector2(-SMALL_HALF, front - 0.05), top + 0.008), at(Vector2(SMALL_HALF, front - 0.05), top + 0.008),
			at(Vector2(SMALL_HALF, front), top + 0.008), at(Vector2(-SMALL_HALF, front), top + 0.008), Vector3.UP, 1.5)
		for hand: float in [-1.0, 1.0]:
			prism(built, built.gabbro, rect(Vector2(hand * SMALL_HALF, front - SMALL_GOING), Vector2(hand * (SMALL_HALF + SMALL_CHEEK), front)),
				0.0, top + 0.45, 1.0, 1.5, "cheek")
	var head := SMALL_FOOT - SMALL_GOING * steps
	prism(built, built.stone, rect(Vector2(-SMALL_HALF, -GALLERY_END), Vector2(SMALL_HALF, head)), 0.0, STOREY, 0.8, 1.0, "small stair")
	for hand: float in [-1.0, 1.0]:
		prism(built, built.gabbro, rect(Vector2(hand * SMALL_HALF, -GALLERY_END), Vector2(hand * (SMALL_HALF + SMALL_CHEEK), head)),
			0.0, STOREY + 0.9, 1.0, 1.5, "cheek")


static func _mouths() -> Array[Dictionary]:
	return [{"turn": 180.0, "floor": COPPER, "steps": [Vector2(3.0, -10.9), Vector2(2.4, -10.1), Vector2(1.7, -9.3)]},
		{"turn": 90.0, "floor": FOOT, "steps": [Vector2(2.0, -20.6), Vector2(1.6, -20.0)]},
		{"turn": 270.0, "floor": FOOT, "steps": [Vector2(2.0, -20.6), Vector2(1.6, -20.0)]}]


static func _shaft(built: Built) -> void:
	var turns := PackedFloat32Array()
	for i: int in 121:
		turns.append(i * 3.0)
	var levels := PackedFloat32Array([0.0, -0.8, -4.45, -4.75, -9.05, -9.3, -10.1, -10.9, COPPER, -14.1, -18.25, -18.55, -20.0, -20.6, FOOT])
	for mouth: Dictionary in _mouths():
		for step: Vector2 in TypedRead.arr(mouth, "steps"):
			var half := rad_to_deg(asin(step.x / WELL))
			turns.append_array([TypedRead.num(mouth, "turn") - half, TypedRead.num(mouth, "turn") + half])
	turns.sort()
	for i: int in turns.size() - 1:
		var middle := (turns[i] + turns[i + 1]) * 0.5
		for j: int in levels.size() - 1:
			var height := (levels[j] + levels[j + 1]) * 0.5
			if _open_at(middle, height):
				continue
			var tone := lerpf(0.95, 0.6, height / FOOT) * (0.4 if levels[j] - levels[j + 1] < 0.35 else 1.0)
			built.stone.quad(at(polar(WELL, turns[i]), levels[j + 1]), at(polar(WELL, turns[i + 1]), levels[j + 1]),
				at(polar(WELL, turns[i + 1]), levels[j]), at(polar(WELL, turns[i]), levels[j]), at(-polar(1.0, middle), 0.0), tone)
	for i: int in 60:
		built.paving.triangle(at(Vector2.ZERO, FOOT), at(polar(WELL, i * 6.0), FOOT), at(polar(WELL, i * 6.0 + 6.0), FOOT), Vector3.UP, Vector3.ONE * 0.8)
	for mouth: Dictionary in _mouths():
		_mouth(built, mouth)


static func _open_at(turn: float, height: float) -> bool:
	for mouth: Dictionary in _mouths():
		var aside := WELL * sin(deg_to_rad(absf(turn - TypedRead.num(mouth, "turn"))))
		if absf(turn - TypedRead.num(mouth, "turn")) > 60.0 or height < TypedRead.num(mouth, "floor"):
			continue
		for step: Vector2 in TypedRead.arr(mouth, "steps"):
			if height < step.y and aside < step.x:
				return true
	return false


static func _mouth(built: Built, mouth: Dictionary) -> void:
	var ahead := polar(1.0, TypedRead.num(mouth, "turn"))
	var side := Vector2(-ahead.y, ahead.x)
	var low := TypedRead.num(mouth, "floor")
	var steps: Array[Vector2] = []
	steps.assign(TypedRead.arr(mouth, "steps"))
	var wide := steps[0].x
	built.paving.strip(at(ahead * 5.5 - side * wide, low), at(ahead * 5.5 + side * wide, low), at(ahead * 14.0 + side * wide, low),
		at(ahead * 14.0 - side * wide, low), Vector3.UP, 0.9, 0.02)
	var foot := low
	for i: int in steps.size():
		var near := sqrt(WELL * WELL - steps[i].x * steps[i].x)
		var inner := steps[i + 1].x if i + 1 < steps.size() else 0.0
		for hand: float in [-1.0, 1.0]:
			var jamb := side * hand * steps[i].x
			built.stone.strip(at(ahead * near + jamb, foot), at(ahead * near + jamb, steps[i].y), at(ahead * 14.0 + jamb, steps[i].y),
				at(ahead * 14.0 + jamb, foot), at(-side * hand, 0.0), 0.95, 0.02)
			var within := side * hand * inner
			built.stone.strip(at(ahead * near + jamb, steps[i].y), at(ahead * near + within, steps[i].y), at(ahead * 14.0 + within, steps[i].y),
				at(ahead * 14.0 + jamb, steps[i].y), Vector3.DOWN, 0.7, 0.02)
		foot = steps[i].y


static func walls(stand: Vector3, eye: Vector3, data: Dictionary) -> Built:
	var built := Built.new()
	var targets := sight_targets(stand, data)
	for east: float in [-1.0, 1.0]:
		for north: float in [-1.0, 1.0]:
			_corner(built, Vector2(east, north), eye, targets)
			_run(built, Vector2(east * GALLERY, north * (ROAD + WALL)), Vector2(east * GALLERY, north * GALLERY_END), Vector2(-east, 0.0), 2, eye, targets)
			_run(built, Vector2(east * (GALLERY + WALL), north * ROAD), Vector2(east * ROAD_END, north * ROAD), Vector2(0.0, -north), 3, eye, targets)
			_fill(built, Vector2(east, north), eye, targets)
	for north: float in [-1.0, 1.0]:
		_run(built, Vector2(-GALLERY, north * GALLERY_END), Vector2(GALLERY, north * GALLERY_END), Vector2(0.0, -north), 3, eye, targets)
	built.finish()
	return built


static func sight_targets(stand: Vector3, data: Dictionary) -> PackedVector3Array:
	var targets := PackedVector3Array()
	var zone := TypedRead.arr(data, "floor")
	for i: int in 13:
		for j: int in 11:
			targets.append(at(Vector2(lerpf(TypedRead.num_of(zone[0]), TypedRead.num_of(zone[2]), i / 12.0),
				lerpf(TypedRead.num_of(zone[1]), TypedRead.num_of(zone[3]), j / 10.0)), 0.1))
	for i: int in 5:
		for j: int in 6:
			targets.append(at(Vector2(i * 2.0 - 4.0, -10.0 - j * 1.6), 0.1))
	for i: int in 72:
		targets.append(at(polar(7.6, i * 5.0), 0.1))
		targets.append(stand + at(polar(1.0 + 2.5 * (i % 2), i * 5.0), 0.1))
	return targets


static func hides(plan: PackedVector2Array, high: float, eye: Vector3, targets: PackedVector3Array) -> bool:
	var from := Vector2(eye.x, -eye.z)
	for target: Vector3 in targets:
		var to := Vector2(target.x, -target.z)
		for i: int in plan.size():
			var met: Variant = Geometry2D.segment_intersects_segment(from, to, plan[i], plan[(i + 1) % plan.size()])
			if met != null:
				var crossing: Vector2 = met
				if lerpf(eye.y, target.y, from.distance_to(crossing) / from.distance_to(to)) < high:
					return true
	return false


static func _fill(built: Built, hand: Vector2, eye: Vector3, targets: PackedVector3Array) -> void:
	var near := Vector2(hand.x * GALLERY, hand.y * GALLERY_END)
	var plan := rect(near, near + hand * WALL)
	prism(built, built.stone, plan, 0.0, CUT_HIGH if hides(plan, WALL_HIGH, eye, targets) else WALL_HIGH, 0.2, CUT_TONE, "wall")


static func _corner(built: Built, hand: Vector2, eye: Vector3, targets: PackedVector3Array) -> void:
	var near := Vector2(hand.x * GALLERY, hand.y * ROAD)
	var plan := rect(near, near + hand * WALL)
	if hides(plan, WALL_HIGH, eye, targets):
		prism(built, built.stone, plan, 0.0, CUT_HIGH, 0.9, CUT_TONE, "wall")
		return
	var centre := near + hand * WALL * 0.5
	var pier := {"bearing": rad_to_deg(centre.angle()), "radius": centre.length(), "turn": -rad_to_deg(centre.angle())}
	var tones := PackedFloat32Array()
	for face: int in 4:
		tones.append_array([1.0, 0.3, 0.22, 0.3, 1.0, 0.3, 0.22, 0.3, 1.0, 1.15])
	var half := Vector2.ONE * WALL * 0.5
	prism(built, built.gabbro, pier_ring(pier, half, WALL_CLIP, 0.0), 0.0, 0.78, 1.0, 1.4, "wall")
	prism(built, built.stone, pier_ring(pier, half * 0.97, WALL_CLIP, 0.09), 0.78, 7.15, 1.0, CUT_TONE, "wall", tones)
	var from := 7.15
	for course: Vector2 in [Vector2(0.31, 1.03), Vector2(0.41, 1.1), Vector2(0.53, 1.18)]:
		prism(built, built.stone, pier_ring(pier, half * course.y, WALL_CLIP, 0.0), from, from + course.x, 1.0 + course.x * 0.4,
			CUT_TONE if course.x > 0.5 else 1.0, "wall")
		from += course.x


static func _run(built: Built, from: Vector2, to: Vector2, inward: Vector2, count: int, eye: Vector3, targets: PackedVector3Array) -> void:
	for i: int in count:
		var a := from.lerp(to, float(i) / count)
		var b := from.lerp(to, float(i + 1) / count)
		var plan := PackedVector2Array([a, b, b - inward * WALL, a - inward * WALL])
		if hides(plan, WALL_HIGH, eye, targets):
			prism(built, built.stone, plan, 0.0, CUT_HIGH, 0.9, CUT_TONE, "wall")
		else:
			_panel(built, a, b, inward, inward.y > 0.5 and absf(a.y) > GALLERY_END - 0.1 and i == 1)


static func _panel(built: Built, a: Vector2, b: Vector2, inward: Vector2, door: bool) -> void:
	var reach := a.distance_to(b) * 0.5
	var flutes: Array[Vector3] = []
	for hand: float in [-1.0, 1.0]:
		for axis: float in [0.42, 0.78]:
			flutes.append(Vector3(hand * (reach - axis), 0.07, 0.09))
	var lamp := flutes.duplicate()
	lamp.append(NICHE)
	var loft := flutes.duplicate()
	var wide := minf(LOFT.y, reach - 1.05)
	loft.append(Vector3(0.0, SMALL_HALF if door else wide, WALL - 0.1 if door else LOFT.z))
	var tone := 0.62 if absf(a.x) > ROAD_LIT and absf(b.x) > ROAD_LIT else 0.92
	_course(built, built.gabbro, a, b, inward, flutes, Vector2(0.0, 0.5), tone)
	if door:
		_course(built, built.stone, a, b, inward, flutes, Vector2(0.5, STOREY), tone)
	else:
		_course(built, built.stone, a, b, inward, flutes, Vector2(0.5, 1.75), tone)
		_course(built, built.stone, a, b, inward, lamp, Vector2(1.75, 2.75), tone)
		_course(built, built.stone, a, b, inward, flutes, Vector2(2.75, STOREY), tone)
		_glow(built, (a + b) * 0.5 - inward * 0.3, 1.78, Vector3(0.3, 0.42, 0.3))
	_course(built, built.stone, a, b, inward, loft, Vector2(STOREY, 7.2), tone)
	_course(built, built.stone, a, b, inward, flutes, Vector2(7.2, WALL_HIGH), tone)
	if door:
		return
	var middle := (a + b) * 0.5
	var along := (b - a).normalized()
	_glow(built, middle - inward * 1.5, STOREY + 0.9, Vector3(0.26, 0.36, 0.26))
	var rail := PackedVector2Array([middle - along * wide - inward * 0.1, middle + along * wide - inward * 0.1,
		middle + along * wide - inward * 0.3, middle - along * wide - inward * 0.3])
	prism(built, built.stone, rail, STOREY + 0.72, STOREY + 0.9, 1.15, 1.3, "wall")
	for i: int in 5:
		var post := middle + along * (wide * (i - 2) * 0.45) - inward * 0.2
		prism(built, built.stone, PackedVector2Array([post - along * 0.09 - inward * 0.07, post + along * 0.09 - inward * 0.07,
			post + along * 0.09 + inward * 0.07, post - along * 0.09 + inward * 0.07]), STOREY, STOREY + 0.72, 1.0, 1.0, "wall")


static func _course(built: Built, sheet: GreatWay.Sheet, a: Vector2, b: Vector2, inward: Vector2, cuts: Array[Vector3], span: Vector2, tone: float) -> void:
	var middle := (a + b) * 0.5
	var along := (b - a).normalized()
	var order := cuts.duplicate()
	order.sort_custom(func(first: Vector3, second: Vector3) -> bool: return first.x < second.x)
	var ring := PackedVector2Array([a])
	var tones := PackedFloat32Array([1.0])
	for cut: Vector3 in order:
		for corner: Vector2 in [Vector2(-1.0, 0.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0)]:
			ring.append(middle + along * (cut.x + cut.y * corner.x) - inward * cut.z * corner.y)
		var inside := 0.3 if cut.y < 0.1 else 0.65
		tones.append_array([inside, inside * 0.7, inside, 1.0])
	ring.append_array([b, b - inward * WALL, a - inward * WALL])
	tones.append_array([0.2, 0.2, 0.2])
	prism(built, sheet, ring, span.x, span.y, tone, tone if span.y < WALL_HIGH else CUT_TONE, "wall", tones)


static func _glow(built: Built, plan: Vector2, level: float, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = MaterialLibrary.standard(Color(1.0, 0.72, 0.38), 1.0, MaterialLibrary.UNSHADED)
	instance.position = at(plan, level + size.y * 0.5)
	built.root.add_child(instance)


static func crowd(root: Node3D, data: Dictionary) -> Array[EntityView]:
	var figures: Array[EntityView] = []
	for entry: Variant in TypedRead.arr(data, "crowd"):
		var person := TypedRead.dict_of(entry)
		var figure := EntityView.new()
		root.add_child(figure)
		figure.configure_creature({"model": BODIES % TypedRead.text(person, "body"), "height": TypedRead.num(person, "height")},
			TypedRead.text(person, "name"))
		var face := at(Vector2.from_angle(PI * 0.5 - deg_to_rad(TypedRead.num(person, "face"))), 0.0)
		figure.position = spot(TypedRead.arr(person, "at"))
		figure.rotation.y = atan2(face.x, face.z)
		figure.set_pose(TypedRead.text(person, "pose"))
		figures.append(figure)
	return figures
