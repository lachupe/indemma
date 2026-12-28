extends RefCounted

const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const GILT := Color(1.0, 0.82, 0.51)
const CRACK := Color(0.07, 0.07, 0.08)
const SKIRT := 0.4
const LINE_STEP := 0.1
const WEAR_STRIPS := 6
const WEAR_OUT := 1.5


class Section extends RefCounted:
	var centre: Vector3
	var side: Vector3
	var hw: float
	var h: float
	var s: float
	var c: float

	static func of(at: Vector3, across: Vector3, half: float, height: float, spring: float, flat: float) -> Section:
		var made := Section.new()
		made.centre = at
		made.side = across
		made.hw = half
		made.h = height
		made.s = spring
		made.c = flat
		return made

	static func from_row(row: Array) -> Section:
		var values: Array[float] = []
		values.assign(row)
		return of(Vector3(values[0], values[2], -values[1]), Vector3(values[7], 0.0, -values[8]), values[3], values[4], values[5], values[6])

	func mixed(other: Section, weight: float) -> Section:
		return of(centre.lerp(other.centre, weight), side.lerp(other.side, weight), lerpf(hw, other.hw, weight),
			lerpf(h, other.h, weight), lerpf(s, other.s, weight), lerpf(c, other.c, weight))

	static func grown(outline: PackedVector2Array, distance: float) -> PackedVector2Array:
		var starts := PackedVector2Array()
		var runs := PackedVector2Array()
		for i: int in outline.size() - 1:
			var run := (outline[i + 1] - outline[i]).normalized()
			starts.append(outline[i] + Vector2(-run.y, run.x) * distance)
			runs.append(run)
		var found := PackedVector2Array([Vector2(starts[0].x, 0.0)])
		for i: int in starts.size() - 1:
			var met: Variant = Geometry2D.line_intersects_line(starts[i], runs[i], starts[i + 1], runs[i + 1])
			var corner := starts[i + 1]
			if met != null:
				corner = met
			found.append(corner)
		found.append(Vector2(starts[starts.size() - 1].x, 0.0))
		return found

	func outline() -> PackedVector2Array:
		return PackedVector2Array([Vector2(-hw, 0.0), Vector2(-hw, s), Vector2(-c, h), Vector2(c, h), Vector2(hw, s), Vector2(hw, 0.0)])

	func point(across: float, height: float) -> Vector3:
		return centre + side * across + Vector3.UP * height

	func ahead() -> Vector3:
		return side.cross(Vector3.UP).normalized()


class Sheet extends RefCounted:
	var tool := SurfaceTool.new()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()

	func _init() -> void:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	func triangle(a: Vector3, b: Vector3, c: Vector3, toward: Vector3, tones: Vector3, colour: Color = Color.WHITE) -> void:
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 1e-10:
			return
		var second := b
		var third := c
		var shades := tones
		if normal.dot(toward) < 0.0:
			second = c
			third = b
			shades = Vector3(tones.x, tones.z, tones.y)
			normal = -normal
		normal = normal.normalized()
		var corners: Array[Vector3] = [a, second, third]
		for i: int in 3:
			tool.set_color(Color(colour.r * shades[i], colour.g * shades[i], colour.b * shades[i]))
			tool.set_normal(normal)
			tool.set_uv(Vector2.ZERO)
			tool.add_vertex(corners[i])
			points.append(corners[i])
		normals.append(normal)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, tone: float, colour: Color = Color.WHITE) -> void:
		triangle(a, b, c, toward, Vector3.ONE * tone, colour)
		triangle(a, c, d, toward, Vector3.ONE * tone, colour)

	func strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, from: float, to: float, colour: Color = Color.WHITE) -> void:
		triangle(a, b, c, toward, Vector3(from, from, to), colour)
		triangle(a, c, d, toward, Vector3(from, to, to), colour)

	func count() -> int:
		return normals.size()

	func mesh() -> ArrayMesh:
		var made := GpuReadback.made(tool)
		made.surface_set_material(0, DwarvenHall.stone())
		return made


class Style extends RefCounted:
	var minus := "wall"
	var plus := "wall"
	var stepped := false
	var rise := 0.2
	var going := 0.3
	var flight := 14
	var trim := "plain"
	var rough := 0.0
	var wear := 0.05
	var broken := 0.0
	var slab := 0.0
	var apron := 0.0
	var apron_level := 0.0
	var ribs := 0.0
	var rib_from := 2.0
	var fade_start := 0.0
	var fade_end := 0.0
	var cap_end := false
	var skip_edges: Array[int] = []
	var floored := true
	var tone := 1.0
	var least_clear := 2.6

	static func from_data(data: Dictionary) -> Style:
		var made := Style.new()
		made.minus = TypedRead.text(data, "minus", "wall")
		made.plus = TypedRead.text(data, "plus", "wall")
		made.stepped = TypedRead.text(data, "floor", "slope") == "steps"
		made.rise = TypedRead.num(data, "rise", 0.2)
		made.going = TypedRead.num(data, "going", 0.3)
		made.flight = TypedRead.int_of(data, "flight", 14)
		made.trim = TypedRead.text(data, "trim", "plain")
		made.rough = TypedRead.num(data, "rough", 0.12 if made.trim == "mean" else 0.0)
		made.wear = TypedRead.num(data, "wear", 0.05)
		made.broken = TypedRead.num(data, "broken", 0.0)
		made.slab = TypedRead.num(data, "slab", 0.0)
		made.apron = TypedRead.num(data, "apron", 0.0)
		made.apron_level = TypedRead.num(data, "apron_level", 0.0)
		made.ribs = TypedRead.num(data, "ribs", 0.0)
		made.rib_from = TypedRead.num(data, "rib_from", 2.0)
		made.fade_start = TypedRead.num(data, "fade_start", 0.0)
		made.fade_end = TypedRead.num(data, "fade_end", 0.0)
		made.cap_end = TypedRead.flag(data, "cap_end")
		for edge: Variant in TypedRead.arr(data, "skip_edges"):
			made.skip_edges.append(TypedRead.int_of({"edge": edge}, "edge"))
		made.floored = TypedRead.flag(data, "floored", true)
		made.tone = TypedRead.num(data, "tone", 1.0)
		made.least_clear = TypedRead.num(data, "least_clear", 2.6)
		return made

	func closed() -> bool:
		return minus == "wall" and plus == "wall"


class Flight extends RefCounted:
	var from: float
	var going: float
	var count: int
	var low: float
	var high: float

	func top() -> float:
		return from + going * count


class Way extends RefCounted:
	var style: Style
	var sections: Array[Section] = []
	var along := PackedFloat32Array()
	var length := 0.0
	var knots := PackedFloat32Array()
	var levels := PackedFloat32Array()
	var flights: Array[Flight] = []
	var floor_sheet := Sheet.new()
	var shell := Sheet.new()
	var ends := Sheet.new()
	var trim := Sheet.new()
	var props := SurfaceTool.new()
	var prop_count := 0
	var line := PackedVector3Array()
	var line_along := PackedFloat32Array()

	func _init(rows: Array[Section], look: Style) -> void:
		sections = rows
		style = look
		props.begin(Mesh.PRIMITIVE_TRIANGLES)
		along.append(0.0)
		for i: int in range(1, sections.size()):
			var step := sections[i].centre - sections[i - 1].centre
			length += Vector2(step.x, step.z).length()
			along.append(length)

	func at(s: float, ahead: bool = true) -> Section:
		var low := clampi((along.bsearch(s, false) if ahead else along.bsearch(s, true)) - 1, 0, sections.size() - 2)
		while ahead and low < sections.size() - 2 and along[low + 1] - along[low] < 1e-4:
			low += 1
		while not ahead and low > 0 and along[low + 1] - along[low] < 1e-4:
			low -= 1
		var span := along[low + 1] - along[low]
		var weight := 0.0 if span < 1e-4 else clampf((s - along[low]) / span, 0.0, 1.0)
		return sections[low].mixed(sections[low + 1], weight)

	func floor_at(s: float) -> float:
		var low := clampi(knots.bsearch(s, false) - 1, 0, knots.size() - 2)
		var span := knots[low + 1] - knots[low]
		if span < 1e-4:
			return levels[low + 1]
		return lerpf(levels[low], levels[low + 1], clampf((s - knots[low]) / span, 0.0, 1.0))

	func shade_at(s: float) -> float:
		var shade := style.tone
		if style.fade_start > 0.0:
			shade *= smoothstep(0.0, style.fade_start, s)
		if style.fade_end > 0.0:
			shade *= smoothstep(0.0, style.fade_end, length - s)
		return shade

	func wear_at(s: float) -> float:
		return style.wear * clampf(minf(s, length - s) / WEAR_OUT, 0.0, 1.0)

	func noise(at_point: Vector3, seed_: float) -> float:
		return fposmod(sin(at_point.x * 12.9898 + at_point.z * 78.233 + at_point.y * 0.0 + seed_) * 43758.5453, 1.0)

	func floor_point(section: Section, s: float, u: float, level: float) -> Vector3:
		var reach := section.hw + style.rough
		var across := u * reach
		if style.broken > 0.0 and absf(u) > 0.99 and (style.minus if u < 0.0 else style.plus) != "wall":
			across -= signf(u) * style.broken * noise(section.point(across, 0.0), s * 0.37)
		var spot := section.centre + section.side * across
		var dip := wear_at(s) * exp(-u * u * 6.0)
		var bump := 0.0 if style.trim != "mean" else (noise(spot.snappedf(0.01), 3.1) - 0.5) * (0.008 if style.stepped else 0.06)
		return Vector3(spot.x, level - dip + bump, spot.z)

	func build() -> void:
		_profile()
		if style.floored:
			_lay_floor()
		_lay_shell()
		if style.trim == "grand":
			_lay_kerbs()
			_lay_newels()
		if style.ribs > 0.0:
			var station := style.rib_from
			while station < length - 1.0:
				rib(station)
				station += style.ribs
		_trace()

	func _knot(s: float, level: float) -> void:
		knots.append(s)
		levels.append(level)

	func _profile() -> void:
		_knot(0.0, sections[0].centre.y)
		var i := 0
		while i < sections.size() - 1:
			var climb := signf(sections[i + 1].centre.y - sections[i].centre.y)
			if not style.stepped or is_zero_approx(climb) or along[i + 1] - along[i] < 1e-4:
				_knot(along[i + 1], sections[i + 1].centre.y)
				i += 1
				continue
			var last := i + 1
			while last < sections.size() - 1 and signf(sections[last + 1].centre.y - sections[last].centre.y) == climb:
				last += 1
			_stairs(along[i], along[last], sections[i].centre.y, sections[last].centre.y)
			i = last

	func _stairs(from: float, to: float, low: float, high: float) -> void:
		var run := to - from
		var total := high - low
		var risers := maxi(1, ceili(absf(total) / style.rise - 0.001))
		var tread := minf(style.going, run / risers)
		var flat := maxf(0.0, run - tread * risers)
		var count := 1 if flat < 0.01 else ceili(float(risers) / style.flight)
		var slot := flat / count
		var cursor := from + slot * 0.5
		var level := low
		var done := 0
		for f: int in count:
			var here := floori(float(risers) / count) + (1 if f < risers % count else 0)
			var flight := Flight.new()
			flight.from = cursor
			flight.going = tread
			flight.count = here
			flight.low = level
			for k: int in here:
				done += 1
				_knot(cursor, level)
				level = low + total * done / risers
				_knot(cursor, level)
				cursor += tread
			flight.high = level
			flights.append(flight)
			_knot(cursor, level)
			cursor += slot
		_knot(to, high)

	func _lay_floor() -> void:
		for k: int in knots.size() - 1:
			var s0 := knots[k]
			var s1 := knots[k + 1]
			if s1 - s0 < 1e-4:
				var rise := levels[k + 1] - levels[k]
				if absf(rise) > 1e-4:
					var section := at(s0)
					_floor_band(section, section, s0, s0, levels[k], levels[k + 1], -section.ahead() * signf(rise), 0.82)
				continue
			var parts := maxi(1, ceili(s1 - s0))
			for j: int in parts:
				var a := lerpf(s0, s1, float(j) / parts)
				var b := lerpf(s0, s1, float(j + 1) / parts)
				_floor_band(at(a), at(b, false), a, b, lerpf(levels[k], levels[k + 1], float(j) / parts),
					lerpf(levels[k], levels[k + 1], float(j + 1) / parts), Vector3.UP, 1.0)
		if style.slab > 0.0:
			_lay_slab()
		if style.apron > 0.0:
			_lay_apron()

	func _floor_band(first: Section, second: Section, s0: float, s1: float, y0: float, y1: float, toward: Vector3, tone: float) -> void:
		for g: int in WEAR_STRIPS:
			var u := lerpf(-1.0, 1.0, float(g) / WEAR_STRIPS)
			var v := lerpf(-1.0, 1.0, float(g + 1) / WEAR_STRIPS)
			var mid := (u + v) * 0.5
			var path := tone * (1.0 + 0.2 * exp(-mid * mid * 4.0))
			floor_sheet.strip(floor_point(first, s0, u, y0), floor_point(first, s0, v, y0), floor_point(second, s1, v, y1),
				floor_point(second, s1, u, y1), toward, path * shade_at(s0), path * shade_at(s1))
		if style.slab > 0.0 and s1 - s0 > 1e-4:
			for hand: float in [-1.0, 1.0]:
				if (style.minus if hand < 0.0 else style.plus) == "wall":
					continue
				var top0 := floor_point(first, s0, hand, y0)
				var top1 := floor_point(second, s1, hand, y1)
				floor_sheet.quad(top0, top1, Vector3(top1.x, second.centre.y - style.slab, top1.z), Vector3(top0.x, first.centre.y - style.slab, top0.z),
					first.side * hand, 0.7 * shade_at(s0))

	func _lay_slab() -> void:
		var parts := ceili(length / 0.8)
		for j: int in parts:
			var a := length * j / parts
			var b := length * (j + 1) / parts
			var first := at(a)
			var second := at(b, false)
			var y0 := first.centre.y - style.slab
			var y1 := second.centre.y - style.slab
			var low0 := floor_point(first, a, -1.0, y0)
			var low1 := floor_point(second, b, -1.0, y1)
			var far0 := floor_point(first, a, 1.0, y0)
			var far1 := floor_point(second, b, 1.0, y1)
			floor_sheet.quad(Vector3(low0.x, y0, low0.z), Vector3(low1.x, y1, low1.z), Vector3(far1.x, y1, far1.z), Vector3(far0.x, y0, far0.z),
				Vector3.DOWN, 0.45 * shade_at(a))

	func _lay_apron() -> void:
		var parts := ceili(style.apron)
		for j: int in parts:
			var a := style.apron * j / parts
			var b := style.apron * (j + 1) / parts
			for hand: float in [-1.0, 1.0]:
				var top0 := floor_point(at(a), a, hand, floor_at(a))
				var top1 := floor_point(at(b, false), b, hand, floor_at(b))
				for face: float in [-1.0, 1.0]:
					trim.quad(top0, top1, Vector3(top1.x, style.apron_level, top1.z), Vector3(top0.x, style.apron_level, top0.z),
						at(a).side * face, 0.85)

	func _stations() -> PackedFloat32Array:
		var found := PackedFloat32Array()
		var cut := style.apron
		for i: int in sections.size():
			if along[i] >= cut - 1e-4:
				found.append(along[i])
		var extra := knots.duplicate()
		extra.append(cut)
		for s: float in extra:
			if s < cut - 1e-4:
				continue
			var at_index := found.bsearch(s)
			var near_before := at_index > 0 and s - found[at_index - 1] < 1e-3
			var near_after := at_index < found.size() and found[at_index] - s < 1e-3
			if not near_before and not near_after:
				found.insert(at_index, s)
		return found

	func _station_section(s: float, repeat: int) -> Section:
		var first := along.bsearch(s - 1e-4)
		if first + repeat < along.size() and absf(along[first + repeat] - s) <= 1e-4:
			return sections[first + repeat]
		return at(s)

	func _ring(section: Section, s: float) -> PackedVector3Array:
		var outline := section.outline()
		if not style.closed():
			outline = PackedVector2Array([Vector2(-section.hw, 0.0), Vector2(-section.hw, section.h * 0.5), Vector2(-section.hw, section.h),
				Vector2(section.hw, section.h), Vector2(section.hw, section.h * 0.5), Vector2(section.hw, 0.0)])
		var base := minf(section.centre.y, floor_at(s)) - SKIRT
		var ring := PackedVector3Array()
		for i: int in outline.size():
			var across := outline[i].x
			var spot := section.point(across, outline[i].y)
			if i == 0 or i == 5:
				spot.y = base
			if style.rough > 0.0:
				spot += section.side * signf(across) * style.rough * noise(spot.snappedf(0.01), spot.y * 2.3)
			ring.append(spot)
		return ring

	func _edges() -> Array[int]:
		var found: Array[int] = []
		if style.minus == "wall":
			found.append_array([0, 1])
		if style.closed():
			found.append(2)
		if style.plus == "wall":
			found.append_array([3, 4])
		for edge: int in style.skip_edges:
			found.erase(edge)
		return found

	func _inward(section: Section, edge: int) -> Vector3:
		var outline := section.outline()
		var run := outline[edge + 1] - outline[edge]
		if not style.closed():
			run = Vector2.UP * -1.0 if edge < 2 else Vector2.UP
		var normal := Vector2(run.y, -run.x).normalized()
		return section.side.normalized() * normal.x + Vector3.UP * normal.y

	func _lay_shell() -> void:
		var stations := _stations()
		var before: Section = null
		var before_ring := PackedVector3Array()
		var before_s := 0.0
		var repeat := 0
		for s: float in stations:
			repeat = repeat + 1 if before != null and s - before_s <= 1e-4 else 0
			var section := _station_section(s, repeat)
			var ring := _ring(section, s)
			if before != null:
				var jump := s - before_s < 1e-4
				var toward := section.ahead() * signf(section.hw + section.h - before.hw - before.h)
				for edge: int in _edges():
					var sheet := ends if jump else shell
					var facing := toward if jump else _inward(before, edge)
					var tone := (0.85 if edge != 2 else 0.75)
					sheet.strip(before_ring[edge], before_ring[edge + 1], ring[edge + 1], ring[edge], facing, tone * shade_at(before_s), tone * shade_at(s))
			before = section
			before_ring = ring
			before_s = s
		if style.cap_end and before != null:
			var back := -before.ahead()
			for edge: int in [1, 2, 3]:
				ends.triangle(before_ring[0], before_ring[edge], before_ring[edge + 1], back, Vector3.ONE * 0.7 * shade_at(length))
			ends.triangle(before_ring[0], before_ring[4], before_ring[5], back, Vector3.ONE * 0.7 * shade_at(length))

	func _lay_kerbs() -> void:
		for k: int in knots.size() - 1:
			var s0 := knots[k]
			var s1 := knots[k + 1]
			if s0 < style.apron:
				continue
			var first := at(s0)
			var second := at(s1, false) if s1 - s0 > 1e-4 else first
			for hand: float in [-1.0, 1.0]:
				if (style.minus if hand < 0.0 else style.plus) != "wall":
					continue
				var outer0 := Vector3(first.centre.x, levels[k], first.centre.z) + first.side * hand * first.hw
				var outer1 := Vector3(second.centre.x, levels[k + 1], second.centre.z) + second.side * hand * second.hw
				var inner0 := outer0 - first.side * hand * 0.45
				var inner1 := outer1 - second.side * hand * 0.45
				var up := Vector3.UP * 0.2
				var shade := shade_at(s0)
				if s1 - s0 < 1e-4:
					trim.quad(inner0 + up, outer0 + up, outer1 + up, inner1 + up, -first.ahead() * signf(levels[k + 1] - levels[k]), shade)
					continue
				trim.quad(inner0 + up, outer0 + up, outer1 + up, inner1 + up, Vector3.UP, 1.15 * shade)
				trim.quad(inner0, inner0 + up, inner1 + up, inner1, -first.side * hand, 0.95 * shade)
				var lift := up + Vector3.UP * 0.006
				trim.quad(inner0 + lift, inner0 + lift + first.side * hand * 0.07, inner1 + lift + second.side * hand * 0.07, inner1 + lift,
					Vector3.UP, shade, GILT)

	func _lay_newels() -> void:
		for flight: Flight in flights:
			for end: Vector2 in [Vector2(flight.from - 0.2, flight.low), Vector2(flight.top() + 0.2, flight.high)]:
				if end.x < 0.0 or end.x > length:
					continue
				var section := at(end.x)
				for hand: float in [-1.0, 1.0]:
					if (style.minus if hand < 0.0 else style.plus) != "wall":
						continue
					var foot := Vector3(section.centre.x, end.y, section.centre.z) + section.side * hand * (section.hw - 0.24)
					var tool := SurfaceTool.new()
					tool.begin(Mesh.PRIMITIVE_TRIANGLES)
					DwarvenHall.support(tool, foot, 1.25, 0.42, 0.42, false)
					_prop(tool)

	func rib(s: float) -> void:
		var section := at(s)
		var forward := section.ahead()
		for order: Vector2 in [Vector2(0.45, 0.6), Vector2(0.24, 1.15)]:
			var outer := section.outline()
			var inner := Section.grown(outer, -order.x)
			var half := forward * order.y * 0.5
			var shade := shade_at(s) * (1.1 if order.x > 0.3 else 1.0)
			var floor_y := floor_at(s) - section.centre.y
			for end: int in [0, 5]:
				outer[end].y = floor_y
				inner[end].y = floor_y
			for edge: int in 5:
				var a := section.point(outer[edge].x, outer[edge].y)
				var b := section.point(outer[edge + 1].x, outer[edge + 1].y)
				var c := section.point(inner[edge + 1].x, inner[edge + 1].y)
				var d := section.point(inner[edge].x, inner[edge].y)
				trim.quad(a - half, b - half, c - half, d - half, -forward, shade)
				trim.quad(a + half, b + half, c + half, d + half, forward, shade)
				trim.quad(d - half, c - half, c + half, d + half, _inward(section, edge), shade * 1.05)
				if order.x > 0.3:
					var lift := _inward(section, edge) * 0.008
					trim.quad(d - half * 0.12 + lift, c - half * 0.12 + lift, c + half * 0.12 + lift, d + half * 0.12 + lift,
						_inward(section, edge), shade, GILT)
		if style.trim == "grand":
			for hand: float in [-1.0, 1.0]:
				for face: float in [-1.0, 1.0]:
					var tool := SurfaceTool.new()
					tool.begin(Mesh.PRIMITIVE_TRIANGLES)
					var spot := section.point(hand * (section.hw - 0.22), section.s - 0.35) + forward * face * 0.31
					DwarvenHall.lozenge(tool, spot, forward * face, 0.5)
					_prop(tool)

	func _prop(tool: SurfaceTool) -> void:
		var made := GpuReadback.made(tool)
		prop_count += triangles_of(made)
		GpuReadback.append(props, made, 0, Transform3D.IDENTITY)

	static func triangles_of(mesh: ArrayMesh) -> int:
		var indices := mesh.surface_get_array_index_len(0)
		return floori((indices if indices > 0 else mesh.surface_get_array_len(0)) / 3.0)

	func meshes() -> Array[ArrayMesh]:
		var found: Array[ArrayMesh] = []
		for sheet: Sheet in sheets():
			if sheet.count() > 0:
				found.append(sheet.mesh())
		if prop_count > 0:
			var made := GpuReadback.made(props)
			made.surface_set_material(0, DwarvenHall.stone())
			found.append(made)
		return found

	func _trace() -> void:
		var parts := ceili(length / LINE_STEP)
		for j: int in parts + 1:
			var s := minf(length, length * j / parts)
			var section := at(s)
			var dip := wear_at(s) if style.floored else 0.0
			line.append(Vector3(section.centre.x, floor_at(s) - dip, section.centre.z))
			line_along.append(s)

	func sheets() -> Array[Sheet]:
		var found: Array[Sheet] = [floor_sheet, shell, ends, trim]
		return found

	func triangles() -> int:
		var total := prop_count
		for sheet: Sheet in sheets():
			total += sheet.count()
		return total


static func way(rows: Array[Section], style: Style) -> Way:
	var made := Way.new(rows, style)
	made.build()
	return made


static func arch_head(sheet: Sheet, section: Section, facing: Vector3, band: float, sill: float) -> void:
	var outline := section.outline()
	for order: int in 3:
		var inner := Section.grown(outline, order * band)
		var outer := Section.grown(outline, (order + 1) * band)
		var out := facing * (0.55 + 0.6 * order if order < 2 else 0.95)
		for edge: int in 5:
			var run := outline[edge + 1].distance_to(outline[edge])
			var blocks := maxi(1, roundi(run / (1.25 if edge in [0, 4] else 0.95)))
			if edge == 2 and blocks % 2 == 0:
				blocks += 1
			for j: int in blocks:
				var gap := 0.006 / maxf(run, 0.4)
				var t0 := float(j) / blocks + gap
				var t1 := float(j + 1) / blocks - gap
				var flat: Array[Vector2] = [inner[edge].lerp(inner[edge + 1], t0), inner[edge].lerp(inner[edge + 1], t1),
					outer[edge].lerp(outer[edge + 1], t1), outer[edge].lerp(outer[edge + 1], t0)]
				var key := edge == 2 and j * 2 == blocks - 1
				if key and order == 2:
					flat[2].y += 0.55
					flat[3].y += 0.55
				var back: Array[Vector3] = []
				for p: Vector2 in flat:
					var height := p.y if p.y > 0.05 else minf(0.0, sill - section.centre.y)
					back.append(section.centre + section.side * p.x + Vector3.UP * height)
				var reach := out * (1.2 if key else 1.0) + facing * 0.025 * ((j + order) % 2)
				var tone := 0.88 + 0.22 * fposmod(sin(j * 7.3 + edge * 3.1 + order) * 91.7, 1.0) - (0.1 if order == 1 else 0.0)
				sheet.quad(back[0] + reach, back[1] + reach, back[2] + reach, back[3] + reach, facing, tone)
				var middle := (back[0] + back[1] + back[2] + back[3]) * 0.25
				for i: int in 4:
					var a := back[i]
					var b := back[(i + 1) % 4]
					sheet.quad(a, b, b + reach, a + reach, (a + b) * 0.5 - middle, tone * 0.92)


static func end_wall(sheet: Sheet, origin: Vector3, across: Vector3, facing: Vector3, top: PackedVector2Array, base: float,
		openings: Array[Section], shade: float) -> void:
	var breaks: Array[float] = []
	for p: Vector2 in top:
		breaks.append(p.x)
	var holes: Array[PackedVector2Array] = []
	for opening: Section in openings:
		var middle := (opening.centre - origin).dot(across)
		var outline := PackedVector2Array()
		for p: Vector2 in opening.outline():
			outline.append(Vector2(middle + p.x, opening.centre.y - origin.y + p.y))
		holes.append(outline)
		for i: int in [0, 2, 3, 5]:
			breaks.append(outline[i].x)
	breaks.sort()
	for i: int in breaks.size() - 1:
		var a := breaks[i]
		var b := breaks[i + 1]
		if b - a < 1e-4 or a < top[0].x - 1e-4 or b > top[top.size() - 1].x + 1e-4:
			continue
		var low_a := base
		var low_b := base
		for hole: PackedVector2Array in holes:
			var mid := (a + b) * 0.5
			if mid <= hole[0].x or mid >= hole[5].x:
				continue
			var sill := hole[0].y
			if sill > base:
				_slice(sheet, origin, across, facing, Vector4(a, b, base, base), Vector2(sill, sill), shade)
			var head := hole.slice(1, 5)
			low_a = _line_at(head, a)
			low_b = _line_at(head, b)
		var high_a := _line_at(top, a)
		var high_b := _line_at(top, b)
		if high_a - low_a > 1e-4 or high_b - low_b > 1e-4:
			_slice(sheet, origin, across, facing, Vector4(a, b, low_a, low_b), Vector2(high_a, high_b), shade)


static func _slice(sheet: Sheet, origin: Vector3, across: Vector3, facing: Vector3, low: Vector4, high: Vector2, shade: float) -> void:
	sheet.quad(origin + across * low.x + Vector3.UP * low.z, origin + across * low.y + Vector3.UP * low.w,
		origin + across * low.y + Vector3.UP * high.y, origin + across * low.x + Vector3.UP * high.x, facing, shade)


static func _line_at(line: PackedVector2Array, x: float) -> float:
	for i: int in line.size() - 1:
		if x <= line[i + 1].x + 1e-4 and line[i + 1].x - line[i].x > 1e-5:
			return lerpf(line[i].y, line[i + 1].y, clampf((x - line[i].x) / (line[i + 1].x - line[i].x), 0.0, 1.0))
	return line[line.size() - 1].y


static func wall_radius(radius: float, rough: float, turn: int, level: int) -> float:
	return radius + rough * fposmod(sin(turn * 12.9898 + level * 78.233) * 43758.5453, 1.0)


static func shaft(sheet: Sheet, centre: Vector3, radius: float, low: float, high: float, rough: float, fade: float) -> void:
	var turns := 96
	var levels := ceili((high - low) / 1.6)
	for level: int in levels:
		var y0 := low + (high - low) * level / levels
		var y1 := low + (high - low) * (level + 1) / levels
		var s0 := minf(smoothstep(0.0, fade, y0 - low), smoothstep(0.0, fade, high - y0))
		var s1 := minf(smoothstep(0.0, fade, y1 - low), smoothstep(0.0, fade, high - y1))
		var course := 0.78 + 0.14 * fposmod(sin(level * 5.7) * 317.1, 1.0)
		for turn: int in turns:
			var next := (turn + 1) % turns
			var corners: Array[Vector3] = []
			for seat: Vector2i in [Vector2i(turn, level), Vector2i(next, level), Vector2i(next, level + 1), Vector2i(turn, level + 1)]:
				var angle := TAU * seat.x / turns
				var reach := wall_radius(radius, rough, seat.x, seat.y)
				corners.append(centre + Vector3(cos(angle) * reach, y0 if seat.y == level else y1, -sin(angle) * reach))
			var inward := centre + Vector3.UP * (y0 + y1) * 0.5 - (corners[0] + corners[2]) * 0.5
			sheet.strip(corners[0], corners[1], corners[2], corners[3], inward, s0 * course, s1 * course)


static func crack(sheet: Sheet, centre: Vector3, radius: float, angle: float, foot: float, height: float, width: float) -> void:
	var joints := maxi(3, ceili(height / 0.45))
	var spots: Array[Vector3] = []
	var widths: Array[float] = []
	var out := Vector3(cos(angle), 0.0, -sin(angle))
	var tangent := Vector3.UP.cross(out)
	for i: int in joints + 1:
		var share := float(i) / joints
		var wander := (fposmod(sin(i * 19.19 + angle * 7.7) * 4375.85, 1.0) - 0.5) * 0.5
		spots.append(centre + out * (radius - 0.04) + Vector3.UP * (foot + height * share) + tangent * wander)
		widths.append(width * sin(PI * clampf(share, 0.08, 0.92)))
	for i: int in joints:
		sheet.quad(spots[i] - tangent * widths[i], spots[i] + tangent * widths[i], spots[i + 1] + tangent * widths[i + 1],
			spots[i + 1] - tangent * widths[i + 1], -out, 1.0, CRACK)
