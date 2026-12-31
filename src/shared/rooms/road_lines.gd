class_name RoadLines
extends RefCounted
const LapSpy_road_lines = preload("res://tools/lap_spy.gd")

const STYLE_IDS: Dictionary = {"trail": 0.0, "dirt": 1.0, "gravel": 2.0, "paved": 3.0}
const ROAD_CORNER: float = 4.0
const TRAIL_CORNER: float = 3.0
const ROAD_BREATH: float = 0.12
const ROAD_CLEAR: float = 0.5
const TRUNK_CLEAR: float = 0.25

static func span_vectors(spans: Array) -> Array[Vector4]:
	LapSpy_road_lines.lap("road_lines:12")
	var result: Array[Vector4] = []
	LapSpy_road_lines.lap("road_lines:13")
	for side: int in range(4):
		LapSpy_road_lines.lap("road_lines:14")
		var here: Array = spans[side]
		LapSpy_road_lines.lap("road_lines:15")
		var first: Vector2 = here[0] if here.size() > 0 else Vector2(1.0, -1.0)
		LapSpy_road_lines.lap("road_lines:16")
		var second: Vector2 = here[1] if here.size() > 1 else Vector2(1.0, -1.0)
		LapSpy_road_lines.lap("road_lines:17")
		result.append(Vector4(first.x, first.y, second.x, second.y))
	LapSpy_road_lines.lap("road_lines:18")
	return result

static func road_leaves(catalogue: MapCatalogue, room_id: String, side: int, facts: Dictionary) -> Dictionary:
	LapSpy_road_lines.lap("road_lines:21")
	var layout: MapLayout = catalogue.layout
	LapSpy_road_lines.lap("road_lines:22")
	var dims: Vector2 = layout.dims_of(room_id)
	LapSpy_road_lines.lap("road_lines:23")
	var partner: String
	LapSpy_road_lines.lap("road_lines:24")
	var toward: Vector3
	LapSpy_road_lines.lap("road_lines:25")
	var lists: Array = []
	LapSpy_road_lines.lap("road_lines:26")
	var held: Dictionary = facts
	LapSpy_road_lines.lap("road_lines:27")
	partner = held["partner"]
	LapSpy_road_lines.lap("road_lines:28")
	toward = held["toward"]
	LapSpy_road_lines.lap("road_lines:29")
	lists = held["lists"]
	LapSpy_road_lines.lap("road_lines:30")
	return {"offset": toward.z * dims.y if side % 2 == 0 else toward.x * dims.x, "partner": partner,
		"room": INF if partner.is_empty() else RectIndex.crossing_width(layout, room_id, partner, lists)}

static func road_end(layout: MapLayout, room_id: String, side: int, offset: float) -> Vector2:
	LapSpy_road_lines.lap("road_lines:34")
	var rect: Rect2 = layout.rect_of(room_id)
	LapSpy_road_lines.lap("road_lines:35")
	var centre: Vector2 = rect.get_center()
	LapSpy_road_lines.lap("road_lines:36")
	match side:
		0:
			LapSpy_road_lines.lap("road_lines:38")
			return Vector2(rect.position.x, centre.y - offset / Grid.SIZE)
		1:
			LapSpy_road_lines.lap("road_lines:40")
			return Vector2(centre.x + offset / Grid.SIZE, rect.end.y)
		2:
			LapSpy_road_lines.lap("road_lines:42")
			return Vector2(rect.end.x, centre.y - offset / Grid.SIZE)
	LapSpy_road_lines.lap("road_lines:43")
	return Vector2(centre.x + offset / Grid.SIZE, rect.position.y)

static func road_bend(offset: float, reach: float, width: float, along: float) -> float:
	LapSpy_road_lines.lap("road_lines:46")
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	LapSpy_road_lines.lap("road_lines:47")
	var t: float = clampf(along / bend, 0.0, 1.0)
	LapSpy_road_lines.lap("road_lines:48")
	return offset * t * t * (3.0 - 2.0 * t)

static func road_bend_slope(offset: float, reach: float, width: float, along: float) -> float:
	LapSpy_road_lines.lap("road_lines:51")
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	LapSpy_road_lines.lap("road_lines:52")
	var t: float = along / bend
	LapSpy_road_lines.lap("road_lines:53")
	if t <= 0.0 or t >= 1.0:
		LapSpy_road_lines.lap("road_lines:54")
		return 0.0
	LapSpy_road_lines.lap("road_lines:55")
	return offset * 6.0 * t * (1.0 - t) / bend

static func road_amplitude(style: float) -> float:
	LapSpy_road_lines.lap("road_lines:58")
	return 0.0 if style > 2.5 else 0.8 if style > 1.5 else 1.1 if style > 0.5 else 0.6

static func road_parts(widths: Vector4) -> Array[Dictionary]:
	LapSpy_road_lines.lap("road_lines:61")
	var parts: Array[Dictionary] = []
	LapSpy_road_lines.lap("road_lines:62")
	var has: Array[bool] = [widths.x > 0.0, widths.y > 0.0, widths.z > 0.0, widths.w > 0.0]
	LapSpy_road_lines.lap("road_lines:63")
	var west_east: bool = has[0] and has[2]
	LapSpy_road_lines.lap("road_lines:64")
	var north_south: bool = has[1] and has[3]
	LapSpy_road_lines.lap("road_lines:65")
	if west_east:
		LapSpy_road_lines.lap("road_lines:66")
		parts.append({"kind": "through", "sides": [0, 2]})
	LapSpy_road_lines.lap("road_lines:67")
	if north_south:
		LapSpy_road_lines.lap("road_lines:68")
		parts.append({"kind": "through", "sides": [1, 3]})
	LapSpy_road_lines.lap("road_lines:69")
	if has.count(true) == 2 and not west_east and not north_south:
		LapSpy_road_lines.lap("road_lines:70")
		parts.append({"kind": "corner", "sides": [0 if has[0] else 2, 1 if has[1] else 3]})
		LapSpy_road_lines.lap("road_lines:71")
		return parts
	LapSpy_road_lines.lap("road_lines:72")
	for k: int in range(4):
		LapSpy_road_lines.lap("road_lines:73")
		if not has[k] or (k % 2 == 0 and west_east) or (k % 2 == 1 and north_south):
			LapSpy_road_lines.lap("road_lines:74")
			continue
		LapSpy_road_lines.lap("road_lines:75")
		parts.append({"kind": "arm", "sides": [k], "capped": north_south if k % 2 == 0 else west_east})
	LapSpy_road_lines.lap("road_lines:76")
	return parts

static func road_corner(part: Dictionary, styles: Vector4, offsets: Vector4, reach: Vector2) -> Dictionary:
	LapSpy_road_lines.lap("road_lines:79")
	var h: int = part["sides"][0]
	LapSpy_road_lines.lap("road_lines:80")
	var v: int = part["sides"][1]
	LapSpy_road_lines.lap("road_lines:81")
	var turn := Vector2(1.0 if h == 0 else -1.0, 1.0 if v == 1 else -1.0)
	LapSpy_road_lines.lap("road_lines:82")
	var corner := Vector2(offsets[v], offsets[h]) * turn
	LapSpy_road_lines.lap("road_lines:83")
	var radius: float = TRAIL_CORNER if styles[h] < 0.5 and styles[v] < 0.5 else ROAD_CORNER
	LapSpy_road_lines.lap("road_lines:84")
	radius = clampf(minf(corner.x + reach.x, corner.y + reach.y) - 1.0, 0.0, radius)
	LapSpy_road_lines.lap("road_lines:85")
	return {"turn": turn, "corner": corner, "radius": radius, "hub": corner - Vector2(radius, radius)}

static func road_line(part: Dictionary, widths: Vector4, styles: Vector4, offsets: Vector4, reach: Vector2,
		step: float = 0.05) -> PackedVector2Array:
	LapSpy_road_lines.lap("road_lines:89")
	var points := PackedVector2Array()
	LapSpy_road_lines.lap("road_lines:90")
	var sides: Array = part["sides"]
	LapSpy_road_lines.lap("road_lines:91")
	match str(part["kind"]):
		"through":
			LapSpy_road_lines.lap("road_lines:93")
			var low: int = sides[0]
			LapSpy_road_lines.lap("road_lines:94")
			var high: int = sides[1]
			LapSpy_road_lines.lap("road_lines:95")
			var span: float = reach.x if low == 0 else reach.y
			LapSpy_road_lines.lap("road_lines:96")
			var count: int = ceili(span * 2.0 / step)
			LapSpy_road_lines.lap("road_lines:97")
			for n: int in range(count + 1):
				LapSpy_road_lines.lap("road_lines:98")
				var u: float = -span + span * 2.0 * n / count
				LapSpy_road_lines.lap("road_lines:99")
				var across: float = road_bend(offsets[low], span, widths[low], -u) if u < 0.0 \
					else road_bend(offsets[high], span, widths[high], u)
				LapSpy_road_lines.lap("road_lines:101")
				points.append(Vector2(u, across) if low == 0 else Vector2(across, u))
		"corner":
			LapSpy_road_lines.lap("road_lines:103")
			var frame: Dictionary = road_corner(part, styles, offsets, reach)
			LapSpy_road_lines.lap("road_lines:104")
			var turn: Vector2 = frame["turn"]
			LapSpy_road_lines.lap("road_lines:105")
			var corner: Vector2 = frame["corner"]
			LapSpy_road_lines.lap("road_lines:106")
			var hub: Vector2 = frame["hub"]
			LapSpy_road_lines.lap("road_lines:107")
			var radius: float = frame["radius"]
			LapSpy_road_lines.lap("road_lines:108")
			var turned := PackedVector2Array()
			LapSpy_road_lines.lap("road_lines:109")
			var x: float = -reach.x
			LapSpy_road_lines.lap("road_lines:110")
			while x < hub.x - step * 0.5:
				LapSpy_road_lines.lap("road_lines:111")
				turned.append(Vector2(x, corner.y))
				LapSpy_road_lines.lap("road_lines:112")
				x += step
			LapSpy_road_lines.lap("road_lines:113")
			var sweep: int = maxi(1, ceili(radius * PI * 0.5 / step))
			LapSpy_road_lines.lap("road_lines:114")
			for n: int in range(sweep + 1):
				LapSpy_road_lines.lap("road_lines:115")
				var angle: float = PI * 0.5 * (1.0 - float(n) / sweep)
				LapSpy_road_lines.lap("road_lines:116")
				turned.append(hub + Vector2(cos(angle), sin(angle)) * radius)
			LapSpy_road_lines.lap("road_lines:117")
			var y: float = hub.y - step
			LapSpy_road_lines.lap("road_lines:118")
			while y > -reach.y + step * 0.5:
				LapSpy_road_lines.lap("road_lines:119")
				turned.append(Vector2(corner.x, y))
				LapSpy_road_lines.lap("road_lines:120")
				y -= step
			LapSpy_road_lines.lap("road_lines:121")
			turned.append(Vector2(corner.x, -reach.y))
			LapSpy_road_lines.lap("road_lines:122")
			for point: Vector2 in turned:
				LapSpy_road_lines.lap("road_lines:123")
				points.append(point * turn)
		_:
			LapSpy_road_lines.lap("road_lines:125")
			var k: int = sides[0]
			LapSpy_road_lines.lap("road_lines:126")
			var span: float = reach.x if k % 2 == 0 else reach.y
			LapSpy_road_lines.lap("road_lines:127")
			var toward: float = -1.0 if k < 2 else 1.0
			LapSpy_road_lines.lap("road_lines:128")
			var count: int = ceili(span / step)
			LapSpy_road_lines.lap("road_lines:129")
			for n: int in range(count + 1):
				LapSpy_road_lines.lap("road_lines:130")
				var u: float = span - span * n / count
				LapSpy_road_lines.lap("road_lines:131")
				var across: float = road_bend(offsets[k], span, widths[k], u)
				LapSpy_road_lines.lap("road_lines:132")
				points.append(Vector2(u * toward, across) if k % 2 == 0 else Vector2(across, u * toward))
	LapSpy_road_lines.lap("road_lines:133")
	return points

static func road_distance(part: Dictionary, point: Vector2, widths: Vector4, styles: Vector4, offsets: Vector4,
		reach: Vector2) -> float:
	LapSpy_road_lines.lap("road_lines:137")
	var sides: Array = part["sides"]
	LapSpy_road_lines.lap("road_lines:138")
	match str(part["kind"]):
		"through":
			LapSpy_road_lines.lap("road_lines:140")
			var low: int = sides[0]
			LapSpy_road_lines.lap("road_lines:141")
			var high: int = sides[1]
			LapSpy_road_lines.lap("road_lines:142")
			var span: float = reach.x if low == 0 else reach.y
			LapSpy_road_lines.lap("road_lines:143")
			var u: float = clampf(point.x if low == 0 else point.y, -span, span)
			LapSpy_road_lines.lap("road_lines:144")
			var v: float = point.y if low == 0 else point.x
			LapSpy_road_lines.lap("road_lines:145")
			var side: int = low if u < 0.0 else high
			LapSpy_road_lines.lap("road_lines:146")
			var line: float = road_bend(offsets[side], span, widths[side], absf(u))
			LapSpy_road_lines.lap("road_lines:147")
			var slope: float = road_bend_slope(offsets[side], span, widths[side], absf(u))
			LapSpy_road_lines.lap("road_lines:148")
			return absf(v - line) / sqrt(1.0 + slope * slope)
		"corner":
			LapSpy_road_lines.lap("road_lines:150")
			var frame: Dictionary = road_corner(part, styles, offsets, reach)
			LapSpy_road_lines.lap("road_lines:151")
			var at: Vector2 = point * (frame["turn"] as Vector2)
			LapSpy_road_lines.lap("road_lines:152")
			var corner: Vector2 = frame["corner"]
			LapSpy_road_lines.lap("road_lines:153")
			var hub: Vector2 = frame["hub"]
			LapSpy_road_lines.lap("road_lines:154")
			if at.x > hub.x and at.y > hub.y:
				LapSpy_road_lines.lap("road_lines:155")
				return absf(at.distance_to(hub) - float(frame["radius"]))
			LapSpy_road_lines.lap("road_lines:156")
			if at.x <= hub.x and at.y <= hub.y:
				LapSpy_road_lines.lap("road_lines:157")
				return minf(absf(at.y - corner.y), absf(at.x - corner.x))
			LapSpy_road_lines.lap("road_lines:158")
			return absf(at.y - corner.y) if at.x <= hub.x else absf(at.x - corner.x)
	LapSpy_road_lines.lap("road_lines:159")
	var k: int = sides[0]
	LapSpy_road_lines.lap("road_lines:160")
	var span: float = reach.x if k % 2 == 0 else reach.y
	LapSpy_road_lines.lap("road_lines:161")
	var u: float = minf((point.x if k % 2 == 0 else point.y) * (-1.0 if k < 2 else 1.0), span)
	LapSpy_road_lines.lap("road_lines:162")
	var v: float = point.y if k % 2 == 0 else point.x
	LapSpy_road_lines.lap("road_lines:163")
	if u < 0.0:
		LapSpy_road_lines.lap("road_lines:164")
		return Vector2(u, v).length()
	LapSpy_road_lines.lap("road_lines:165")
	var slope: float = road_bend_slope(offsets[k], span, widths[k], u)
	LapSpy_road_lines.lap("road_lines:166")
	return absf(v - road_bend(offsets[k], span, widths[k], u)) / sqrt(1.0 + slope * slope)

static func road_record(widths: Vector4, edges: Vector4, styles: Vector4, offsets: Vector4, dims: Vector2) -> Dictionary:
	LapSpy_road_lines.lap("road_lines:169")
	if widths == Vector4.ZERO:
		LapSpy_road_lines.lap("road_lines:170")
		return {}
	LapSpy_road_lines.lap("road_lines:171")
	return {"parts": road_parts(widths), "widths": widths, "edges": edges, "styles": styles, "offsets": offsets,
		"reach": dims * Grid.SIZE * 0.5, "scale": dims}

static func fits_road(room: Node, point: Vector3, radius: float, trunk: bool = false) -> bool:
	LapSpy_road_lines.lap("road_lines:175")
	return clear_of_roads(RoomGroundFacts.of(room).road_lines, point, radius, trunk)

static func clear_of_roads(record: Dictionary, point: Vector3, radius: float, trunk: bool = false) -> bool:
	LapSpy_road_lines.lap("road_lines:178")
	if record.is_empty():
		LapSpy_road_lines.lap("road_lines:179")
		return true
	LapSpy_road_lines.lap("road_lines:180")
	var scale: Vector2 = record["scale"]
	LapSpy_road_lines.lap("road_lines:181")
	var at := Vector2(point.x * scale.x, point.z * scale.y)
	LapSpy_road_lines.lap("road_lines:182")
	var reach: float = radius * maxf(scale.x, scale.y)
	LapSpy_road_lines.lap("road_lines:183")
	var widths: Vector4 = record["widths"]
	LapSpy_road_lines.lap("road_lines:184")
	var edges: Vector4 = record["edges"]
	LapSpy_road_lines.lap("road_lines:185")
	var styles: Vector4 = record["styles"]
	LapSpy_road_lines.lap("road_lines:186")
	for part: Dictionary in record["parts"]:
		LapSpy_road_lines.lap("road_lines:187")
		var half: float = 0.0
		LapSpy_road_lines.lap("road_lines:188")
		var amplitude: float = 0.0
		LapSpy_road_lines.lap("road_lines:189")
		for side: int in part["sides"]:
			LapSpy_road_lines.lap("road_lines:190")
			half = maxf(half, maxf(widths[side], edges[side]) * 0.5)
			LapSpy_road_lines.lap("road_lines:191")
			amplitude = maxf(amplitude, road_amplitude(styles[side]))
		LapSpy_road_lines.lap("road_lines:192")
		var clear: float = half + TRUNK_CLEAR if trunk else half * (1.0 + ROAD_BREATH) + amplitude + ROAD_CLEAR
		LapSpy_road_lines.lap("road_lines:193")
		if road_distance(part, at, widths, styles, record["offsets"], record["reach"]) < reach + clear:
			LapSpy_road_lines.lap("road_lines:194")
			return false
	LapSpy_road_lines.lap("road_lines:195")
	return true
