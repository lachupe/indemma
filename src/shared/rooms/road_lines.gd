class_name RoadLines
extends RefCounted

const STYLE_IDS: Dictionary = {"trail": 0.0, "dirt": 1.0, "gravel": 2.0, "paved": 3.0}
const ROAD_CORNER: float = 4.0
const TRAIL_CORNER: float = 3.0
const ROAD_BREATH: float = 0.12
const ROAD_CLEAR: float = 0.5
const TRUNK_CLEAR: float = 0.25

static func span_vectors(spans: Array) -> Array[Vector4]:
	var result: Array[Vector4] = []
	for side: int in range(4):
		var here: Array = spans[side]
		var first: Vector2 = here[0] if here.size() > 0 else Vector2(1.0, -1.0)
		var second: Vector2 = here[1] if here.size() > 1 else Vector2(1.0, -1.0)
		result.append(Vector4(first.x, first.y, second.x, second.y))
	return result

static func road_leaves(catalogue: MapCatalogue, room_id: String, side: int, facts: Dictionary) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var dims: Vector2 = layout.dims_of(room_id)
	var partner: String
	var toward: Vector3
	var lists: Array = []
	var held: Dictionary = facts
	partner = held["partner"]
	toward = held["toward"]
	lists = held["lists"]
	return {"offset": toward.z * dims.y if side % 2 == 0 else toward.x * dims.x, "partner": partner,
		"room": INF if partner.is_empty() else RectIndex.crossing_width(layout, room_id, partner, lists)}

static func road_end(layout: MapLayout, room_id: String, side: int, offset: float) -> Vector2:
	var rect: Rect2 = layout.rect_of(room_id)
	var centre: Vector2 = rect.get_center()
	match side:
		0:
			return Vector2(rect.position.x, centre.y - offset / Grid.SIZE)
		1:
			return Vector2(centre.x + offset / Grid.SIZE, rect.end.y)
		2:
			return Vector2(rect.end.x, centre.y - offset / Grid.SIZE)
	return Vector2(centre.x + offset / Grid.SIZE, rect.position.y)

static func road_bend(offset: float, reach: float, width: float, along: float) -> float:
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	var t: float = clampf(along / bend, 0.0, 1.0)
	return offset * t * t * (3.0 - 2.0 * t)

static func road_bend_slope(offset: float, reach: float, width: float, along: float) -> float:
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	var t: float = along / bend
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return offset * 6.0 * t * (1.0 - t) / bend

static func road_amplitude(style: float) -> float:
	return 0.0 if style > 2.5 else 0.8 if style > 1.5 else 1.1 if style > 0.5 else 0.6

static func road_parts(widths: Vector4) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var has: Array[bool] = [widths.x > 0.0, widths.y > 0.0, widths.z > 0.0, widths.w > 0.0]
	var west_east: bool = has[0] and has[2]
	var north_south: bool = has[1] and has[3]
	if west_east:
		parts.append({"kind": "through", "sides": [0, 2]})
	if north_south:
		parts.append({"kind": "through", "sides": [1, 3]})
	if has.count(true) == 2 and not west_east and not north_south:
		parts.append({"kind": "corner", "sides": [0 if has[0] else 2, 1 if has[1] else 3]})
		return parts
	for k: int in range(4):
		if not has[k] or (k % 2 == 0 and west_east) or (k % 2 == 1 and north_south):
			continue
		parts.append({"kind": "arm", "sides": [k], "capped": north_south if k % 2 == 0 else west_east})
	return parts

static func road_corner(part: Dictionary, styles: Vector4, offsets: Vector4, reach: Vector2) -> Dictionary:
	var h: int = part["sides"][0]
	var v: int = part["sides"][1]
	var turn := Vector2(1.0 if h == 0 else -1.0, 1.0 if v == 1 else -1.0)
	var corner := Vector2(offsets[v], offsets[h]) * turn
	var radius: float = TRAIL_CORNER if styles[h] < 0.5 and styles[v] < 0.5 else ROAD_CORNER
	radius = clampf(minf(corner.x + reach.x, corner.y + reach.y) - 1.0, 0.0, radius)
	return {"turn": turn, "corner": corner, "radius": radius, "hub": corner - Vector2(radius, radius)}

static func road_line(part: Dictionary, widths: Vector4, styles: Vector4, offsets: Vector4, reach: Vector2,
		step: float = 0.05) -> PackedVector2Array:
	var points := PackedVector2Array()
	var sides: Array = part["sides"]
	match str(part["kind"]):
		"through":
			var low: int = sides[0]
			var high: int = sides[1]
			var span: float = reach.x if low == 0 else reach.y
			var count: int = ceili(span * 2.0 / step)
			for n: int in range(count + 1):
				var u: float = -span + span * 2.0 * n / count
				var across: float = road_bend(offsets[low], span, widths[low], -u) if u < 0.0 \
					else road_bend(offsets[high], span, widths[high], u)
				points.append(Vector2(u, across) if low == 0 else Vector2(across, u))
		"corner":
			var frame: Dictionary = road_corner(part, styles, offsets, reach)
			var turn: Vector2 = frame["turn"]
			var corner: Vector2 = frame["corner"]
			var hub: Vector2 = frame["hub"]
			var radius: float = frame["radius"]
			var turned := PackedVector2Array()
			var x: float = -reach.x
			while x < hub.x - step * 0.5:
				turned.append(Vector2(x, corner.y))
				x += step
			var sweep: int = maxi(1, ceili(radius * PI * 0.5 / step))
			for n: int in range(sweep + 1):
				var angle: float = PI * 0.5 * (1.0 - float(n) / sweep)
				turned.append(hub + Vector2(cos(angle), sin(angle)) * radius)
			var y: float = hub.y - step
			while y > -reach.y + step * 0.5:
				turned.append(Vector2(corner.x, y))
				y -= step
			turned.append(Vector2(corner.x, -reach.y))
			for point: Vector2 in turned:
				points.append(point * turn)
		_:
			var k: int = sides[0]
			var span: float = reach.x if k % 2 == 0 else reach.y
			var toward: float = -1.0 if k < 2 else 1.0
			var count: int = ceili(span / step)
			for n: int in range(count + 1):
				var u: float = span - span * n / count
				var across: float = road_bend(offsets[k], span, widths[k], u)
				points.append(Vector2(u * toward, across) if k % 2 == 0 else Vector2(across, u * toward))
	return points

static func road_distance(part: Dictionary, point: Vector2, widths: Vector4, styles: Vector4, offsets: Vector4,
		reach: Vector2) -> float:
	var sides: Array = part["sides"]
	match str(part["kind"]):
		"through":
			var low: int = sides[0]
			var high: int = sides[1]
			var span: float = reach.x if low == 0 else reach.y
			var u: float = clampf(point.x if low == 0 else point.y, -span, span)
			var v: float = point.y if low == 0 else point.x
			var side: int = low if u < 0.0 else high
			var line: float = road_bend(offsets[side], span, widths[side], absf(u))
			var slope: float = road_bend_slope(offsets[side], span, widths[side], absf(u))
			return absf(v - line) / sqrt(1.0 + slope * slope)
		"corner":
			var frame: Dictionary = road_corner(part, styles, offsets, reach)
			var at: Vector2 = point * (frame["turn"] as Vector2)
			var corner: Vector2 = frame["corner"]
			var hub: Vector2 = frame["hub"]
			if at.x > hub.x and at.y > hub.y:
				return absf(at.distance_to(hub) - float(frame["radius"]))
			if at.x <= hub.x and at.y <= hub.y:
				return minf(absf(at.y - corner.y), absf(at.x - corner.x))
			return absf(at.y - corner.y) if at.x <= hub.x else absf(at.x - corner.x)
	var k: int = sides[0]
	var span: float = reach.x if k % 2 == 0 else reach.y
	var u: float = minf((point.x if k % 2 == 0 else point.y) * (-1.0 if k < 2 else 1.0), span)
	var v: float = point.y if k % 2 == 0 else point.x
	if u < 0.0:
		return Vector2(u, v).length()
	var slope: float = road_bend_slope(offsets[k], span, widths[k], u)
	return absf(v - road_bend(offsets[k], span, widths[k], u)) / sqrt(1.0 + slope * slope)

static func road_record(widths: Vector4, edges: Vector4, styles: Vector4, offsets: Vector4, dims: Vector2) -> Dictionary:
	if widths == Vector4.ZERO:
		return {}
	return {"parts": road_parts(widths), "widths": widths, "edges": edges, "styles": styles, "offsets": offsets,
		"reach": dims * Grid.SIZE * 0.5, "scale": dims}

static func fits_road(room: Node, point: Vector3, radius: float, trunk: bool = false) -> bool:
	return clear_of_roads(RoomGroundFacts.of(room).road_lines, point, radius, trunk)

static func clear_of_roads(record: Dictionary, point: Vector3, radius: float, trunk: bool = false) -> bool:
	if record.is_empty():
		return true
	var scale: Vector2 = record["scale"]
	var at := Vector2(point.x * scale.x, point.z * scale.y)
	var reach: float = radius * maxf(scale.x, scale.y)
	var widths: Vector4 = record["widths"]
	var edges: Vector4 = record["edges"]
	var styles: Vector4 = record["styles"]
	for part: Dictionary in record["parts"]:
		var half: float = 0.0
		var amplitude: float = 0.0
		for side: int in part["sides"]:
			half = maxf(half, maxf(widths[side], edges[side]) * 0.5)
			amplitude = maxf(amplitude, road_amplitude(styles[side]))
		var clear: float = half + TRUNK_CLEAR if trunk else half * (1.0 + ROAD_BREATH) + amplitude + ROAD_CLEAR
		if road_distance(part, at, widths, styles, record["offsets"], record["reach"]) < reach + clear:
			return false
	return true
