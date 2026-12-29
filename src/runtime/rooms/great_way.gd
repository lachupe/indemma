extends RefCounted

const GILT := Color(1.0, 0.82, 0.51)
const CRACK := Color(0.07, 0.07, 0.08)
const SKIRT := 0.4
const GRIP_HALF := 0.11
const GRIP_HIGH := 0.04
const BRIGHT_GAIN := 0.5
const GLOOM := Vector4(0.0, 7.0, 24.0, 60.0)
const CHASM_DEEP := 6.0
const SLAB_OVER := 0.45
const SLAB_LIFT := 0.018
const CRACK_HALF := 0.17
const BAND_SEAT := 0.95
const BAND_LIFT := 0.02
const SLATE := Color(0.62, 0.7, 0.82)
const RIB_HALF := 0.6
const SQUARE := 0.01
const BEND := 0.17
const EVEN_GRADE := 0.04
const LINE_STEP := 0.1
const WEAR_STRIPS := 6
const WEAR_OUT := 1.5
const TONE_STEP := 2.0
const JOINT_LIFT := 0.01
const JOINT_HALF := 0.02
const JOINT_TONE := 0.6
const FRET: Array[Vector2] = [Vector2(-1.0, -1.0), Vector2(-1.0, 0.1), Vector2(-0.6, 0.1), Vector2(-0.6, 0.55), Vector2(-0.2, 0.55),
	Vector2(-0.2, 1.0), Vector2(0.2, 1.0), Vector2(0.2, 0.55), Vector2(0.6, 0.55), Vector2(0.6, 0.1), Vector2(1.0, 0.1), Vector2(1.0, -1.0)]
const GRAINS: Dictionary[String, int] = {"rock": Palette.DETAIL_ROCK, "blocks": Palette.DETAIL_BLOCKS,
	"hewn": Palette.DETAIL_PLASTER, "paving": Palette.DETAIL_PAVING}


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
		if weight >= 1.0:
			return other.mixed(other, 0.0)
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
	var gain := 1.0
	var tool := SurfaceTool.new()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()

	func _init() -> void:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	func triangle(a: Vector3, b: Vector3, c: Vector3, toward: Vector3, tones: Vector3, colour: Color = Color.WHITE,
			leans: PackedVector3Array = PackedVector3Array(), seats: PackedVector2Array = PackedVector2Array()) -> void:
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 1e-10:
			return
		var second := b
		var third := c
		var shades := tones
		var order := Vector3i(0, 1, 2)
		if normal.dot(toward) < 0.0:
			second = c
			third = b
			shades = Vector3(tones.x, tones.z, tones.y)
			order = Vector3i(0, 2, 1)
			normal = -normal
		normal = normal.normalized()
		var corners: Array[Vector3] = [a, second, third]
		for i: int in 3:
			tool.set_color(Color(colour.r * shades[i] * gain, colour.g * shades[i] * gain, colour.b * shades[i] * gain))
			tool.set_normal(normal if leans.is_empty() else normal.lerp(leans[order[i]], 0.65).normalized())
			tool.set_uv(seat_of(corners[i], normal) if seats.is_empty() else seats[order[i]])
			tool.add_vertex(corners[i])
			points.append(corners[i])
		normals.append(normal)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, tone: float, colour: Color = Color.WHITE) -> void:
		triangle(a, b, c, toward, Vector3.ONE * tone, colour)
		triangle(a, c, d, toward, Vector3.ONE * tone, colour)

	func strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, from: float, to: float, colour: Color = Color.WHITE,
			seats: PackedVector2Array = PackedVector2Array()) -> void:
		var none := PackedVector3Array()
		var first := seats if seats.is_empty() else PackedVector2Array([seats[0], seats[1], seats[2]])
		var second := seats if seats.is_empty() else PackedVector2Array([seats[0], seats[2], seats[3]])
		triangle(a, b, c, toward, Vector3(from, from, to), colour, none, first)
		triangle(a, c, d, toward, Vector3(from, to, to), colour, none, second)

	static func seat_of(point: Vector3, normal: Vector3) -> Vector2:
		var along := Vector3.UP.cross(normal)
		along = Vector3.RIGHT if along.length_squared() < 0.0025 else along.normalized()
		return Vector2(point.dot(along), point.dot(normal.cross(along)))

	static func seated(mesh: ArrayMesh) -> Array:
		var faces := mesh.surface_get_arrays(0)
		var spots: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var facings: PackedVector3Array = faces[Mesh.ARRAY_NORMAL]
		var seats := PackedVector2Array()
		for i: int in spots.size():
			seats.append(seat_of(spots[i], facings[i]))
		faces[Mesh.ARRAY_TEX_UV] = seats
		return faces

	func incise(pose: Transform3D, path: PackedVector2Array, half: float, tone: float, colour: Color = Color.WHITE) -> void:
		for i: int in path.size() - 1:
			var run := (path[i + 1] - path[i]).normalized() * half
			var aside := Vector2(-run.y, run.x)
			var spots: Array[Vector3] = []
			for spot: Vector2 in [path[i] - run - aside, path[i] - run + aside, path[i + 1] + run + aside, path[i + 1] + run - aside]:
				spots.append(pose * Vector3(spot.x, spot.y, 0.012))
			quad(spots[0], spots[1], spots[2], spots[3], pose.basis.z, tone, colour)

	func fret(pose: Transform3D, size: Vector2, tone: float) -> void:
		for order: float in [1.0, 0.5]:
			var path := PackedVector2Array()
			for corner: Vector2 in FRET:
				path.append(Vector2(corner.x * size.x * order, (corner.y + 1.0) * size.y * order - size.y))
			incise(pose, path, minf(size.x, size.y) * 0.07, tone)

	func count() -> int:
		return normals.size()

	func mesh(material: Material) -> ArrayMesh:
		var made := GpuReadback.made(tool)
		made.surface_set_material(0, material)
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
	var shelled := true
	var tone := 1.0
	var least_clear := 2.6
	var wall_grain := "blocks"
	var floor_grain := "paving"
	var colour := Color(0.43, 0.43, 0.43)
	var dim_from := 0.0
	var dim_to := 0.0
	var dim := 1.0
	var courses := 0.0
	var lip := 0.0
	var grips := 0.0
	var nosing := 1.25
	var band := 0.0
	var fissure := Vector2.ZERO
	var bay := Vector4.ZERO
	var flags := 0.0
	var gloom := 1.0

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
		made.shelled = TypedRead.flag(data, "shelled", true)
		made.tone = TypedRead.num(data, "tone", 1.0)
		made.least_clear = TypedRead.num(data, "least_clear", 2.6)
		var mean := made.trim == "mean"
		made.wall_grain = TypedRead.text(data, "wall_grain", "hewn" if mean else "blocks")
		made.floor_grain = TypedRead.text(data, "floor_grain", "hewn" if mean else "paving")
		if mean:
			made.colour = Color(0.32, 0.31, 0.3)
		if data.has("colour"):
			var parts: Array[float] = []
			parts.assign(TypedRead.arr(data, "colour"))
			made.colour = Color(parts[0], parts[1], parts[2])
		made.dim_from = TypedRead.num(data, "dim_from", 0.0)
		made.dim_to = TypedRead.num(data, "dim_to", 0.0)
		made.dim = TypedRead.num(data, "dim", 1.0)
		made.courses = TypedRead.num(data, "courses", 0.0)
		made.lip = TypedRead.num(data, "lip", 0.0)
		made.grips = TypedRead.num(data, "grips", 0.0)
		made.nosing = TypedRead.num(data, "nosing", 1.25)
		made.band = TypedRead.num(data, "band", 0.0)
		made.gloom = TypedRead.num(data, "gloom", 1.0)
		made.flags = TypedRead.num(data, "flags", 0.0)
		var recess := TypedRead.arr(data, "bay")
		if recess.size() == 4:
			made.bay = Vector4(TypedRead.num_of(recess[0]), TypedRead.num_of(recess[1]), TypedRead.num_of(recess[2]), TypedRead.num_of(recess[3]))
		var split := TypedRead.arr(data, "fissure")
		if split.size() == 2:
			made.fissure = Vector2(TypedRead.num_of(split[0]), TypedRead.num_of(split[1]))
		return made

	func wall_material() -> ShaderMaterial:
		return Palette.shade(null, colour, 0.0, 0.0, GRAINS[wall_grain])

	func floor_material() -> ShaderMaterial:
		return Palette.shade(null, colour, 0.0, 0.0, GRAINS[floor_grain])

	func bright_material() -> ShaderMaterial:
		return Palette.shade(null, Color(colour.r / BRIGHT_GAIN, colour.g / BRIGHT_GAIN, colour.b / BRIGHT_GAIN), 0.0, 0.0, GRAINS["hewn"])

	func arch_material() -> ShaderMaterial:
		return Palette.shade(null, colour, 0.0, 0.0, GRAINS["hewn"])

	func closed() -> bool:
		return minus == "wall" and plus == "wall"


class Way extends RefCounted:
	var style: Style
	var sections: Array[Section] = []
	var along := PackedFloat32Array()
	var length := 0.0
	var shown_from := 0.0
	var shown_to := INF
	var knots := PackedFloat32Array()
	var levels := PackedFloat32Array()
	var grip_stations := PackedFloat32Array()
	var rib_stations := PackedFloat32Array()
	var floor_sheet := Sheet.new()
	var shell := Sheet.new()
	var ends := Sheet.new()
	var trim := Sheet.new()
	var line := PackedVector3Array()
	var line_along := PackedFloat32Array()

	func _init(rows: Array[Section], look: Style) -> void:
		sections = rows
		style = look
		trim.gain = BRIGHT_GAIN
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
		if style.dim_to > style.dim_from:
			shade *= lerpf(1.0, style.dim, smoothstep(style.dim_from, style.dim_to, s))
		if style.gloom < 1.0:
			shade *= lerpf(1.0, style.gloom, smoothstep(GLOOM.x, GLOOM.y, s) * (1.0 - smoothstep(GLOOM.z, GLOOM.w, s)))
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
		if style.shelled:
			_lay_shell()
		if style.trim == "grand":
			_lay_kerbs()
		if style.band > 0.0:
			_lay_bands()
		if style.courses > 0.0:
			_lay_courses()
		if style.lip > 0.0:
			_lay_lip()
		if style.grips > 0.0:
			_lay_grips()
		if style.fissure.y > 0.0:
			_lay_fissure()
		if style.flags > 0.0 and style.floored:
			_lay_joints()
		if style.bay.y > 0.0:
			_lay_bay()
		if style.ribs > 0.0:
			var station := style.rib_from
			while station < length - 1.0:
				if square_over(station - RIB_HALF, station + RIB_HALF):
					rib(station)
					station += style.ribs
				else:
					station += 0.25
		_trace()

	func skew_at(s: float) -> float:
		var before := at(maxf(0.0, s - 0.02))
		var after := at(minf(length, s + 0.02))
		var run := after.centre - before.centre
		return absf(at(s).side.dot(Vector3(run.x, 0.0, run.z).normalized()))

	func square_over(from: float, to: float) -> bool:
		if skew_at(from) > SQUARE or skew_at(to) > SQUARE:
			return false
		return at(from).side.normalized().dot(at(to).side.normalized()) > 1.0 - SQUARE * SQUARE

	func shows(from: float, to: float) -> bool:
		return from >= shown_from - 1e-3 and to <= shown_to + 1e-3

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
			for k: int in here:
				done += 1
				_knot(cursor, level)
				level = low + total * done / risers
				_knot(cursor, level)
				cursor += tread
			_knot(cursor, level)
			cursor += slot
		_knot(to, high)

	func _floor_spots() -> PackedVector2Array:
		var spots := PackedVector2Array([Vector2(knots[0], levels[0])])
		for k: int in knots.size() - 1:
			var parts := maxi(1, ceili(knots[k + 1] - knots[k]))
			for j: int in parts:
				var share := float(j + 1) / parts
				spots.append(Vector2(lerpf(knots[k], knots[k + 1], share), lerpf(levels[k], levels[k + 1], share)))
		return spots

	func _lay_joints() -> void:
		var spots := _floor_spots()
		var lanes := floori(WEAR_STRIPS / 2.0)
		for i: int in spots.size() - 1:
			var a := spots[i].x
			var b := spots[i + 1].x
			if b - a < 1e-4 or not shows(a, b) or over_fissure(a, b):
				continue
			for lane: int in range(1, lanes):
				_joint(Vector2(a, b), Vector2.ONE * lerpf(-1.0, 1.0, float(lane) / lanes), JOINT_HALF)
			for lane: int in lanes:
				var start := style.flags * (0.5 + fposmod(lane * 0.382, 1.0))
				var s := start + ceilf((a - start) / style.flags) * style.flags
				if s < a + JOINT_HALF or s > b - JOINT_HALF:
					continue
				for half: int in 2:
					var u := lerpf(-1.0, 1.0, (lane + half * 0.5) / lanes)
					_joint(Vector2(s - JOINT_HALF, s + JOINT_HALF), Vector2(u, u + 1.0 / lanes), 0.0)

	func _joint(ends: Vector2, across: Vector2, half: float) -> void:
		var first := at(ends.x)
		var second := at(ends.y, false)
		var up := Vector3.UP * JOINT_LIFT
		var near := half / first.hw
		var far := half / second.hw
		trim.strip(floor_point(first, ends.x, across.x - near, floor_at(ends.x)) + up, floor_point(first, ends.x, across.y + near, floor_at(ends.x)) + up,
			floor_point(second, ends.y, across.y + far, floor_at(ends.y)) + up, floor_point(second, ends.y, across.x - far, floor_at(ends.y)) + up,
			Vector3.UP, JOINT_TONE * shade_at(ends.x), JOINT_TONE * shade_at(ends.y))

	func _lay_floor() -> void:
		var spots := _floor_spots()
		var i := 0
		while i < spots.size() - 1:
			var a := spots[i]
			var b := spots[i + 1]
			if not shows(a.x, b.x):
				i += 1
				continue
			if b.x - a.x < 1e-4:
				if absf(b.y - a.y) > 1e-4:
					var section := at(a.x)
					_floor_band(section, section, a.x, a.x, a.y, b.y, -section.ahead() * signf(b.y - a.y), 0.82)
			elif i + 2 < spots.size() and shows(b.x, spots[i + 2].x) and _even_bend(a, b, spots[i + 2]):
				_floor_bend(PackedVector2Array([a, b, spots[i + 2]]))
				i += 1
			else:
				_floor_band(at(a.x), at(b.x, false), a.x, b.x, a.y, b.y, Vector3.UP, 1.0)
			i += 1
		if style.slab > 0.0:
			_lay_slab()
		if style.apron > 0.0:
			_lay_apron()

	func _even_bend(a: Vector2, b: Vector2, c: Vector2) -> bool:
		if c.x - b.x < 1e-4 or style.slab > 0.0 or absf(_turn(a.x, b.x, c.x)) <= BEND:
			return false
		return absf((b.y - a.y) / (b.x - a.x) - (c.y - b.y) / (c.x - b.x)) < EVEN_GRADE

	func _floor_seat(spot: Vector3, corner: Vector3, ahead: Vector3, s: float) -> Vector2:
		var off := spot - corner
		var start := sections[0].centre
		return Vector2(start.x + s + off.dot(ahead), -start.z + off.dot(Vector3.UP.cross(ahead)))

	func _turn(before: float, middle: float, after: float) -> float:
		var first := at(middle).centre - at(before).centre
		var second := at(after, false).centre - at(middle).centre
		return Vector2(first.x, -first.z).angle_to(Vector2(second.x, -second.z))

	func _floor_bend(spots: PackedVector2Array) -> void:
		var sections: Array[Section] = [at(spots[0].x), at(spots[1].x), at(spots[2].x, false)]
		var outer := -signf(_turn(spots[0].x, spots[1].x, spots[2].x))
		var corner := sections[1].centre
		var ahead := corner - sections[0].centre
		ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
		for g: int in WEAR_STRIPS:
			var u := lerpf(-outer, outer, float(g) / WEAR_STRIPS)
			var v := lerpf(-outer, outer, float(g + 1) / WEAR_STRIPS)
			var near: Array[Vector3] = []
			var far: Array[Vector3] = []
			var near_tones := Vector3.ZERO
			var far_tones := Vector3.ZERO
			var near_seats := PackedVector2Array()
			var far_seats := PackedVector2Array()
			for i: int in 3:
				near.append(floor_point(sections[i], spots[i].x, u, spots[i].y))
				far.append(floor_point(sections[i], spots[i].x, v, spots[i].y))
				near_tones[i] = _path_tone(spots[i].x, u)
				far_tones[i] = _path_tone(spots[i].x, v)
				near_seats.append(_floor_seat(near[i], corner, ahead, spots[1].x))
				far_seats.append(_floor_seat(far[i], corner, ahead, spots[1].x))
			var none := PackedVector3Array()
			floor_sheet.triangle(far[0], far[1], far[2], Vector3.UP, far_tones, Color.WHITE, none, far_seats)
			floor_sheet.triangle(near[1], far[2], far[0], Vector3.UP, Vector3(near_tones[1], far_tones[2], far_tones[0]), Color.WHITE, none,
				PackedVector2Array([near_seats[1], far_seats[2], far_seats[0]]))
			floor_sheet.triangle(near[1], near[2], far[2], Vector3.UP, Vector3(near_tones[1], near_tones[2], far_tones[2]), Color.WHITE, none,
				PackedVector2Array([near_seats[1], near_seats[2], far_seats[2]]))
			floor_sheet.triangle(near[1], far[0], near[0], Vector3.UP, Vector3(near_tones[1], far_tones[0], near_tones[0]), Color.WHITE, none,
				PackedVector2Array([near_seats[1], far_seats[0], near_seats[0]]))

	func _path_tone(s: float, across: float) -> float:
		return (1.0 + 0.2 * exp(-across * across * 4.0) * clampf(minf(s, length - s) / 6.0, 0.0, 1.0)) * shade_at(s)

	func _floor_band(first: Section, second: Section, s0: float, s1: float, y0: float, y1: float, toward: Vector3, tone: float) -> void:
		var run := second.centre - first.centre
		var ahead := Vector3(run.x, 0.0, run.z).normalized()
		for g: int in WEAR_STRIPS:
			var u := lerpf(-1.0, 1.0, float(g) / WEAR_STRIPS)
			var v := lerpf(-1.0, 1.0, float(g + 1) / WEAR_STRIPS)
			var spots: Array[Vector3] = [floor_point(first, s0, u, y0), floor_point(first, s0, v, y0), floor_point(second, s1, v, y1),
				floor_point(second, s1, u, y1)]
			var seats := PackedVector2Array()
			if s1 - s0 > 1e-4:
				for spot: Vector3 in spots:
					seats.append(_floor_seat(spot, first.centre, ahead, s0))
			if over_fissure(s0, s1) and (g == 0 or g == WEAR_STRIPS - 1):
				_chasm(spots, tone * shade_at(s0))
				continue
			var tones := Vector4(_path_tone(s0, u), _path_tone(s0, v), _path_tone(s1, v), _path_tone(s1, u)) * tone
			var none := PackedVector3Array()
			floor_sheet.triangle(spots[0], spots[1], spots[2], toward, Vector3(tones.x, tones.y, tones.z), Color.WHITE, none,
				seats if seats.is_empty() else PackedVector2Array([seats[0], seats[1], seats[2]]))
			floor_sheet.triangle(spots[0], spots[2], spots[3], toward, Vector3(tones.x, tones.z, tones.w), Color.WHITE, none,
				seats if seats.is_empty() else PackedVector2Array([seats[0], seats[2], seats[3]]))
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
		for j: int in floori(length / TONE_STEP):
			extra.append(TONE_STEP * (j + 1))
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
		var walked := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
		for s: float in stations:
			repeat = repeat + 1 if before != null and s - before_s <= 1e-4 else 0
			var section := _station_section(s, repeat)
			var ring := _ring(section, s)
			if before != null:
				var jump := s - before_s < 1e-4
				var toward := section.ahead() * signf(section.hw + section.h - before.hw - before.h)
				for edge: int in _edges():
					if edge in [0, 4] and not jump and in_bay((before_s + s) * 0.5):
						continue
					var sheet := ends if jump else shell
					var facing := toward if jump else _inward(before, edge)
					var tone := (0.85 if edge != 2 else 0.75)
					var run := 0.0 if jump else _run(before_ring, ring, edge)
					sheet.strip(before_ring[edge], before_ring[edge + 1], ring[edge + 1], ring[edge], facing, tone * shade_at(before_s), tone * shade_at(s),
						Color.WHITE, PackedVector2Array() if jump else _shell_seats(before_ring, ring, edge, walked[edge], walked[edge] + run))
					walked[edge] += run
			before = section
			before_ring = ring
			before_s = s
		if style.cap_end and before != null:
			var back := -before.ahead()
			for edge: int in [1, 2, 3]:
				ends.triangle(before_ring[0], before_ring[edge], before_ring[edge + 1], back, Vector3.ONE * 0.7 * shade_at(length))
			ends.triangle(before_ring[0], before_ring[4], before_ring[5], back, Vector3.ONE * 0.7 * shade_at(length))

	static func _run(before: PackedVector3Array, after: PackedVector3Array, edge: int) -> float:
		var first := after[edge] - before[edge]
		var second := after[edge + 1] - before[edge + 1]
		return (Vector2(first.x, first.z).length() + Vector2(second.x, second.z).length()) * 0.5

	static func _shell_seats(before: PackedVector3Array, after: PackedVector3Array, edge: int, s0: float, s1: float) -> PackedVector2Array:
		if edge == 0 or edge == 4:
			return PackedVector2Array([Vector2(s0, before[edge].y), Vector2(s0, before[edge + 1].y), Vector2(s1, after[edge + 1].y), Vector2(s1, after[edge].y)])
		var run := after[edge] + after[edge + 1] - before[edge] - before[edge + 1]
		var ahead := Vector3(run.x, 0.0, run.z).normalized()
		var first := before[edge + 1] - before[edge]
		var second := after[edge + 1] - after[edge]
		var lean0 := first.dot(ahead)
		var lean1 := second.dot(ahead)
		var wide0 := (first - ahead * lean0).length()
		var wide1 := (second - ahead * lean1).length()
		return PackedVector2Array([Vector2(s0 - lean0 * 0.5, 0.0), Vector2(s0 + lean0 * 0.5, wide0), Vector2(s1 + lean1 * 0.5, wide1),
			Vector2(s1 - lean1 * 0.5, 0.0)])

	func _lay_kerbs() -> void:
		for k: int in knots.size() - 1:
			var s0 := knots[k]
			var s1 := knots[k + 1]
			if s0 < style.apron or not shows(s0, s1):
				continue
			if s1 - s0 < 1e-4:
				_kerb(s0, s1, levels[k], levels[k + 1])
				continue
			var parts := maxi(1, ceili((s1 - s0) / TONE_STEP))
			for j: int in parts:
				_kerb(lerpf(s0, s1, float(j) / parts), lerpf(s0, s1, float(j + 1) / parts),
					lerpf(levels[k], levels[k + 1], float(j) / parts), lerpf(levels[k], levels[k + 1], float(j + 1) / parts))

	func _kerb(s0: float, s1: float, y0: float, y1: float) -> void:
		var first := at(s0)
		var second := at(s1, false) if s1 - s0 > 1e-4 else first
		for hand: float in [-1.0, 1.0]:
			if (style.minus if hand < 0.0 else style.plus) != "wall":
				continue
			var outer0 := Vector3(first.centre.x, y0, first.centre.z) + first.side * hand * first.hw
			var outer1 := Vector3(second.centre.x, y1, second.centre.z) + second.side * hand * second.hw
			var inner0 := outer0 - first.side * hand * 0.45
			var inner1 := outer1 - second.side * hand * 0.45
			var up := Vector3.UP * 0.2
			var shade := shade_at(s0)
			if s1 - s0 < 1e-4:
				trim.quad(inner0 + up, outer0 + up, outer1 + up, inner1 + up, -first.ahead() * signf(y1 - y0), shade)
				continue
			trim.quad(inner0 + up, outer0 + up, outer1 + up, inner1 + up, Vector3.UP, 1.15 * shade)
			trim.quad(inner0, inner0 + up, inner1 + up, inner1, -first.side * hand, 0.95 * shade)
			var lift := up + Vector3.UP * 0.006
			trim.quad(inner0 + lift, inner0 + lift + first.side * hand * 0.07, inner1 + lift + second.side * hand * 0.07, inner1 + lift,
				Vector3.UP, shade, GILT)

	func _lay_courses() -> void:
		var top := sections[0].centre.y + 1.2
		var parts := ceili(length - style.apron)
		for j: int in parts:
			var a := lerpf(style.apron, length, float(j) / parts)
			var b := lerpf(style.apron, length, float(j + 1) / parts)
			var first := at(a)
			var second := at(b, false)
			var floor0 := floor_at(a)
			var floor1 := floor_at(b)
			var y := top
			while y >= minf(floor0, floor1) + 0.3:
				if y >= maxf(floor0, floor1) + 0.3 and y < minf(floor0 + first.s, floor1 + second.s) - 0.2:
					for hand: float in [-1.0, 1.0]:
						if (style.minus if hand < 0.0 else style.plus) == "wall":
							_course(first, second, hand, y, Vector2(shade_at(a), shade_at(b)))
				y -= style.courses

	func _course(first: Section, second: Section, hand: float, y: float, shade: Vector2) -> void:
		var wall0 := Vector3(first.centre.x, y, first.centre.z) + first.side * hand * first.hw
		var wall1 := Vector3(second.centre.x, y, second.centre.z) + second.side * hand * second.hw
		var front0 := wall0 - first.side * hand * 0.12
		var front1 := wall1 - second.side * hand * 0.12
		var up := Vector3.UP * 0.09
		trim.strip(front0 - up, front0 + up, front1 + up, front1 - up, -first.side * hand, 1.3 * shade.x, 1.3 * shade.y)
		trim.strip(front0 + up, wall0 + up, wall1 + up, front1 + up, Vector3.UP, 1.45 * shade.x, 1.45 * shade.y)
		trim.strip(front0 - up, wall0 - up, wall1 - up, front1 - up, Vector3.DOWN, 0.5 * shade.x, 0.5 * shade.y)

	func _lay_lip() -> void:
		var a := style.lip - 0.45
		var b := style.lip
		var first := at(a)
		var second := at(b, false)
		var lift := Vector3.UP * 0.012
		for g: int in WEAR_STRIPS:
			var u := lerpf(-1.0, 1.0, float(g) / WEAR_STRIPS)
			var v := lerpf(-1.0, 1.0, float(g + 1) / WEAR_STRIPS)
			trim.quad(floor_point(first, a, u, floor_at(a)) + lift, floor_point(first, a, v, floor_at(a)) + lift,
				floor_point(second, b, v, floor_at(b)) + lift, floor_point(second, b, u, floor_at(b)) + lift, Vector3.UP, 1.05 * shade_at(b))

	func _lay_grips() -> void:
		var s := style.grips
		while s < length - 1.0:
			var here := floor_at(s)
			var climbs := absf(floor_at(s + GRIP_HALF) - here) > 0.005 and absf(here - floor_at(s - GRIP_HALF)) > 0.005
			if climbs and shows(s - GRIP_HALF, s + GRIP_HALF) and square_over(s - GRIP_HALF, s + GRIP_HALF):
				_grip(s - GRIP_HALF, s + GRIP_HALF)
				grip_stations.append(s)
			s += style.grips

	func _lay_bands() -> void:
		for k: int in knots.size() - 1:
			var a := knots[k]
			var b := knots[k + 1]
			if b - a < 1e-4 or not shows(a, b) or over_fissure(a, b):
				continue
			var first := at(a)
			var second := at(b, false)
			for hand: float in [-1.0, 1.0]:
				_band(first, second, Vector2(a, b), hand, Vector2(BAND_SEAT, BAND_SEAT + style.band), BAND_LIFT, 0.62, SLATE)
				_band(first, second, Vector2(a, b), hand, Vector2(BAND_SEAT - 0.06, BAND_SEAT), BAND_LIFT, 1.0, GILT)

	func _band(first: Section, second: Section, reach: Vector2, hand: float, seat: Vector2, high: float, tone: float, colour: Color) -> void:
		var lift := Vector3.UP * high
		var u0 := Vector2(1.0 - seat.x / first.hw, 1.0 - seat.y / first.hw) * hand
		var u1 := Vector2(1.0 - seat.x / second.hw, 1.0 - seat.y / second.hw) * hand
		trim.strip(floor_point(first, reach.x, u0.x, floor_at(reach.x)) + lift, floor_point(first, reach.x, u0.y, floor_at(reach.x)) + lift,
			floor_point(second, reach.y, u1.y, floor_at(reach.y)) + lift, floor_point(second, reach.y, u1.x, floor_at(reach.y)) + lift,
			Vector3.UP, tone * shade_at(reach.x), tone * shade_at(reach.y), colour)

	func over_fissure(from: float, to: float) -> bool:
		return style.fissure.y > 0.0 and from >= style.fissure.x - 1e-3 and to <= style.fissure.y + 1e-3

	func in_bay(s: float) -> bool:
		return s > style.bay.x and s < style.bay.y

	func _lay_bay() -> void:
		var parts := ceili(style.bay.y - style.bay.x)
		for hand: float in [-1.0, 1.0]:
			for j: int in parts:
				var a := lerpf(style.bay.x, style.bay.y, float(j) / parts)
				var b := lerpf(style.bay.x, style.bay.y, float(j + 1) / parts)
				var first := at(a)
				var second := at(b, false)
				var inner := first.point(first.hw * hand, 0.0)
				var outer := first.point(style.bay.z * hand, 0.0)
				var inner_next := second.point(second.hw * hand, 0.0)
				var outer_next := second.point(style.bay.z * hand, 0.0)
				var up := Vector3.UP * style.bay.w
				var up_next := Vector3.UP * style.bay.w
				ends.quad(inner, outer, outer_next, inner_next, Vector3.UP, 0.7 * shade_at(a))
				if not style.shelled:
					continue
				ends.quad(inner + up, outer + up, outer_next + up_next, inner_next + up_next, Vector3.DOWN, 0.4 * shade_at(a))
				ends.quad(inner + Vector3.UP * first.s, inner + up, inner_next + up_next, inner_next + Vector3.UP * second.s, first.side * hand,
					0.5 * shade_at(a))
				ends.quad(outer, outer_next, outer_next + up_next, outer + up, -first.side * hand, 0.6 * shade_at(a))
				if j == 0:
					ends.quad(inner, outer, outer + up, inner + up, first.ahead(), 0.7 * shade_at(a))
				if j == parts - 1:
					ends.quad(inner_next, outer_next, outer_next + up_next, inner_next + up_next, -first.ahead(), 0.7 * shade_at(b))

	func wall_crack() -> Vector2:
		return Vector2.ONE * (style.fissure.x + style.fissure.y) * 0.5 + Vector2(-CRACK_HALF, CRACK_HALF)

	func _chasm(spots: Array[Vector3], tone: float) -> void:
		var low: Array[Vector3] = []
		for spot: Vector3 in spots:
			low.append(spot + Vector3.DOWN * CHASM_DEEP)
		for i: int in 4:
			var j := (i + 1) % 4
			floor_sheet.strip(spots[i], spots[j], low[j], low[i], spots[(i + 2) % 4] - spots[j], 0.6 * tone, 0.02)
		floor_sheet.quad(low[0], low[1], low[2], low[3], Vector3.UP, 0.02)

	func _lift_quad(ends: Vector2, across: Vector2, high: float, tone: float) -> void:
		var up := Vector3.UP * high
		trim.quad(floor_point(at(ends.x), ends.x, across.x, floor_at(ends.x)) + up, floor_point(at(ends.x), ends.x, across.y, floor_at(ends.x)) + up,
			floor_point(at(ends.y), ends.y, across.y, floor_at(ends.y)) + up, floor_point(at(ends.y), ends.y, across.x, floor_at(ends.y)) + up,
			Vector3.UP, tone)

	func _lay_fissure() -> void:
		var reach := 1.0 - 2.0 / WEAR_STRIPS
		var from := style.fissure.x - SLAB_OVER
		var to := style.fissure.y + SLAB_OVER
		for g: int in WEAR_STRIPS - 2:
			var across := Vector2(lerpf(-reach, reach, float(g) / (WEAR_STRIPS - 2)), lerpf(-reach, reach, float(g + 1) / (WEAR_STRIPS - 2)))
			for j: int in 3:
				_lift_quad(Vector2(lerpf(from, to, j / 3.0), lerpf(from, to, (j + 1) / 3.0)), across, SLAB_LIFT, 1.05)
			_lift_quad(Vector2(from - 0.06, from), across, SLAB_LIFT * 0.5, 0.2)
			_lift_quad(Vector2(to, to + 0.06), across, SLAB_LIFT * 0.5, 0.2)
		_lay_shards()
		if not style.shelled:
			return
		var split := wall_crack()
		var first := at(split.x)
		var second := at(split.y)
		var before := Section.grown(first.outline(), -0.015)
		var after := Section.grown(second.outline(), -0.015)
		for edge: int in 5:
			trim.quad(first.point(before[edge].x, before[edge].y), first.point(before[edge + 1].x, before[edge + 1].y),
				second.point(after[edge + 1].x, after[edge + 1].y), second.point(after[edge].x, after[edge].y), _inward(first, edge), 0.04)

	func _lay_shards() -> void:
		var inner := 1.0 - 2.0 / WEAR_STRIPS
		for hand: float in [-1.0, 1.0]:
			for end: float in [0.0, 1.0]:
				var s := lerpf(style.fissure.x, style.fissure.y, end)
				for i: int in 3:
					var u := lerpf(inner, 1.0, i / 3.0) * hand
					var v := lerpf(inner, 1.0, (i + 1) / 3.0) * hand
					var chance := noise(at(s).centre, i * 3.7 + hand + end * 5.0)
					var tip := s + (1.0 - 2.0 * end) * (0.12 + 0.34 * chance)
					trim.triangle(floor_point(at(s), s, u, floor_at(s)), floor_point(at(s), s, v, floor_at(s)),
						floor_point(at(tip), tip, lerpf(u, v, 0.25 + 0.5 * chance), floor_at(tip)), Vector3.UP, Vector3.ONE * 0.95 * shade_at(s))

	func _grip(a: float, b: float) -> void:
		var first := at(a)
		var second := at(b, false)
		var reach := maxf(0.2, (first.hw - 0.55) / first.hw)
		var up := Vector3.UP * GRIP_HIGH
		var down := Vector3.UP * -0.03
		var shade := shade_at(a)
		for g: int in WEAR_STRIPS:
			var u := lerpf(-reach, reach, float(g) / WEAR_STRIPS)
			var v := lerpf(-reach, reach, float(g + 1) / WEAR_STRIPS)
			var p := floor_point(first, a, u, floor_at(a))
			var q := floor_point(first, a, v, floor_at(a))
			var r := floor_point(second, b, v, floor_at(b))
			var t := floor_point(second, b, u, floor_at(b))
			trim.quad(p + up, q + up, r + up, t + up, Vector3.UP, style.nosing * shade)
			trim.quad(p + down, q + down, q + up, p + up, -first.ahead(), style.nosing * shade)
			trim.quad(t + down, r + down, r + up, t + up, first.ahead(), style.nosing * shade)
			if g == 0:
				trim.quad(p + down, t + down, t + up, p + up, -first.side, 0.8 * shade)
			if g == WEAR_STRIPS - 1:
				trim.quad(q + down, r + down, r + up, q + up, first.side, 0.8 * shade)

	func rib(s: float) -> void:
		rib_stations.append(s)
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
					var spot := section.point(hand * (section.hw - 0.22), section.s - 0.6) + forward * face * 0.31
					trim.fret(Transform3D(Basis(Vector3.UP.cross(forward * face), Vector3.UP, forward * face), spot), Vector2(0.17, 0.42),
						0.3 * shade_at(s))

	static func triangles_of(mesh: ArrayMesh) -> int:
		var indices := mesh.surface_get_array_index_len(0)
		return floori((indices if indices > 0 else mesh.surface_get_array_len(0)) / 3.0)

	func meshes() -> Array[ArrayMesh]:
		var found: Array[ArrayMesh] = []
		for sheet: Sheet in sheets():
			if sheet.count() > 0:
				found.append(sheet.mesh(style.floor_material() if sheet == floor_sheet else style.bright_material() if sheet == trim else style.wall_material()))
		return found

	func _trace() -> void:
		var parts := ceili(length / LINE_STEP)
		for j: int in parts + 1:
			var s := minf(length, length * j / parts)
			var section := at(s)
			var dip := wear_at(s) if style.floored else 0.0
			line.append(Vector3(section.centre.x, floor_at(s) - dip + _grip_over(s), section.centre.z))
			line_along.append(s)

	func _grip_over(s: float) -> float:
		for station: float in grip_stations:
			if absf(s - station) <= GRIP_HALF:
				return GRIP_HIGH
		return 0.0

	func sheets() -> Array[Sheet]:
		var found: Array[Sheet] = [floor_sheet, shell, ends, trim]
		return found

	func triangles() -> int:
		var total := 0
		for sheet: Sheet in sheets():
			total += sheet.count()
		return total


static func way(rows: Array[Section], style: Style) -> Way:
	var made := Way.new(rows, style)
	made.build()
	return made


static func solid(sheet: Sheet, foot: PackedVector3Array, top: PackedVector3Array, tone: float, cap: float, colour: Color = Color.WHITE) -> void:
	var middle := Vector3.ZERO
	for i: int in 4:
		middle += (foot[i] + top[i]) * 0.125
	for i: int in 4:
		var j := (i + 1) % 4
		sheet.quad(foot[i], foot[j], top[j], top[i], (foot[i] + foot[j] + top[i] + top[j]) * 0.25 - middle, tone, colour)
	sheet.quad(top[0], top[1], top[2], top[3], (top[0] + top[1] + top[2] + top[3]) * 0.25 - middle, cap, colour)
	sheet.quad(foot[0], foot[1], foot[2], foot[3], (foot[0] + foot[1] + foot[2] + foot[3]) * 0.25 - middle, tone, colour)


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


static func _mottle(around: float, height: float) -> float:
	var turn := floori(around)
	var level := floori(height)
	var u := smoothstep(0.0, 1.0, around - turn)
	var v := smoothstep(0.0, 1.0, height - level)
	var held: Array[float] = []
	for seat: Vector2i in [Vector2i(turn, level), Vector2i(turn + 1, level), Vector2i(turn, level + 1), Vector2i(turn + 1, level + 1)]:
		held.append(fposmod(sin(posmod(seat.x, 14) * 12.9898 + seat.y * 78.233) * 43758.5453, 1.0))
	return lerpf(lerpf(held[0], held[1], u), lerpf(held[2], held[3], u), v)


static func shaft(sheet: Sheet, centre: Vector3, radius: float, low: float, high: float, rough: float, fade: float) -> void:
	var turns := 96
	var levels := ceili((high - low) / 1.6)
	var tall := (high - low) / levels
	for level: int in levels:
		for turn: int in turns:
			var corners: Array[Vector3] = []
			var tones: Array[float] = []
			var leans: Array[Vector3] = []
			for seat: Vector2i in [Vector2i(turn, level), Vector2i(turn + 1, level), Vector2i(turn + 1, level + 1), Vector2i(turn, level + 1)]:
				var around := posmod(seat.x, turns)
				var angle := TAU * around / turns
				var reach := wall_radius(radius, rough, around, seat.y)
				var y := low + tall * seat.y
				if seat.y > 0 and seat.y < levels:
					y += tall * 0.8 * (fposmod(sin(around * 37.11 + seat.y * 11.73) * 9631.7, 1.0) - 0.5)
				var out := Vector3(cos(angle), 0.0, -sin(angle))
				corners.append(centre + out * reach + Vector3.UP * y)
				leans.append(-out)
				var faded := minf(smoothstep(0.0, fade, y - low), smoothstep(0.0, fade, high - y))
				tones.append(faded * (0.66 + 0.36 * _mottle(seat.x * 14.0 / turns, y / 3.7)))
			var split: Array[Vector3i] = [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]
			if (turn + level) % 2 == 1:
				split = [Vector3i(0, 1, 3), Vector3i(1, 2, 3)]
			for t: Vector3i in split:
				sheet.triangle(corners[t.x], corners[t.y], corners[t.z], (leans[t.x] + leans[t.y] + leans[t.z]),
					Vector3(tones[t.x], tones[t.y], tones[t.z]), Color.WHITE, PackedVector3Array([leans[t.x], leans[t.y], leans[t.z]]))


static func crack(sheet: Sheet, centre: Vector3, radius: float, angle: float, foot: float, height: float, width: float) -> void:
	var joints := maxi(3, ceili(height / 0.3))
	var spots: Array[Vector3] = []
	var widths: Array[float] = []
	var out := Vector3(cos(angle), 0.0, -sin(angle))
	var tangent := Vector3.UP.cross(out)
	var sway := 0.12 + 0.3 * fposmod(sin(angle * 41.3 + foot) * 215.7, 1.0)
	var slant := (fposmod(sin(angle * 17.9 + height) * 533.1, 1.0) - 0.5) * 0.8
	for i: int in joints + 1:
		var share := float(i) / joints
		var wander := (fposmod(sin(i * 19.19 + angle * 7.7) * 4375.85, 1.0) - 0.5) * sway + slant * height * (share - 0.5)
		spots.append(centre + out * (radius - 0.02) + Vector3.UP * (foot + height * share) + tangent * wander)
		widths.append(width * sin(PI * clampf(share, 0.04, 0.96)))
	for i: int in joints:
		sheet.quad(spots[i] - tangent * widths[i], spots[i] + tangent * widths[i], spots[i + 1] + tangent * widths[i + 1],
			spots[i + 1] - tangent * widths[i + 1], -out, 1.0, CRACK)


static func span_top(x: float, half: float, rise: float) -> float:
	var t := x / half
	return rise * maxf(0.0, 1.0 - t * t)


static func span(deck: Sheet, body: Sheet, half: float, rise: float, bite: float, width: Vector2, thick: Vector2, wear: float) -> void:
	var stones := 26
	var spots: Array[float] = [-half - bite]
	for i: int in stones + 1:
		spots.append(lerpf(-half, half, float(i) / stones))
	spots.append(half + bite)
	for i: int in spots.size() - 1:
		var a := spots[i]
		var b := spots[i + 1]
		var first := _span_section(a, half, rise, width, thick)
		var second := _span_section(b, half, rise, width, thick)
		var on_deck := minf(absf(a), absf(b)) < half - 1e-3 and maxf(absf(a), absf(b)) < half + 1e-3
		if on_deck:
			for g: int in WEAR_STRIPS:
				var u := lerpf(-0.5, 0.5, float(g) / WEAR_STRIPS)
				var v := lerpf(-0.5, 0.5, float(g + 1) / WEAR_STRIPS)
				deck.quad(_span_deck(a, u, half, rise, width, wear), _span_deck(a, v, half, rise, width, wear),
					_span_deck(b, v, half, rise, width, wear), _span_deck(b, u, half, rise, width, wear), Vector3.UP, 1.05)
		var stone := 1.0 if i % 2 == 0 else 0.8
		var tones: Array[float] = [1.2, 0.55, stone, stone * 0.85]
		for hand: float in [-1.0, 1.0]:
			for k: int in 4:
				var p := Vector3(a, first[k].y, hand * first[k].x)
				var q := Vector3(a, first[k + 1].y, hand * first[k + 1].x)
				var r := Vector3(b, second[k + 1].y, hand * second[k + 1].x)
				var t := Vector3(b, second[k].y, hand * second[k].x)
				var toward := Vector3.DOWN if k == 1 else Vector3(0.0, -0.4 if k == 3 else 0.0, hand)
				body.quad(p, q, r, t, toward, tones[k])
		body.quad(Vector3(a, first[4].y, -first[4].x), Vector3(a, first[4].y, first[4].x),
			Vector3(b, second[4].y, second[4].x), Vector3(b, second[4].y, -second[4].x), Vector3.DOWN, stone * 0.7)


static func _span_section(x: float, half: float, rise: float, width: Vector2, thick: Vector2) -> Array[Vector2]:
	var t := minf(1.0, absf(x) / half)
	var swell := t * t * t
	var out := lerpf(width.x, width.y, swell) * 0.5
	var top := span_top(x, half, rise) - (0.012 if absf(x) > half + 1e-3 else 0.0)
	var deep := lerpf(thick.x, thick.y, swell)
	return [Vector2(out, top), Vector2(out, top - 0.14), Vector2(out - 0.07, top - 0.14), Vector2(out - 0.07, top - deep * 0.72),
		Vector2(out - 0.2, top - deep)]


static func _span_deck(x: float, u: float, half: float, rise: float, width: Vector2, wear: float) -> Vector3:
	var t := minf(1.0, absf(x) / half)
	var across := u * lerpf(width.x, width.y, t * t * t)
	var dip := wear * exp(-pow(across / 0.25, 2.0)) * (1.0 - pow(t, 6.0))
	return Vector3(x, span_top(x, half, rise) - dip, across)


static func _jag(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


static func rift(rock: Sheet, paving: Sheet, half: float, reach: float, halls: float, low: float, high: float, rough: float,
		floors: Vector2) -> void:
	var ns: Array[float] = []
	for i: int in 13:
		ns.append(-lerpf(reach, halls, float(i) / 12))
	for i: int in range(1, 11):
		ns.append(-lerpf(halls, 0.65, float(i) / 10))
	for i: int in 11:
		ns.append(lerpf(0.65, halls, float(i) / 10))
	for i: int in range(1, 13):
		ns.append(lerpf(halls, reach, float(i) / 12))
	var down: Array[float] = [0.0, -0.7, -1.7, -3.0, -4.6, -6.6, -9.0, -12.0, -16.0, -21.0, -28.0, low]
	var up: Array[float] = [0.0, 1.5, 3.5, 6.0, 9.0, 12.0, high]
	for hand: float in [-1.0, 1.0]:
		var lips: Array[float] = []
		for n: float in ns:
			lips.append(half + (0.0 if absf(n) < 0.7 else (_jag(n, hand) - 0.45) * 1.5))
		for i: int in ns.size() - 1:
			var outer := minf(absf(ns[i]), absf(ns[i + 1])) >= halls - 1e-3
			var levels: Array = [down, up] if outer else [down]
			for rows: Array[float] in levels:
				for j: int in rows.size() - 1:
					var corners: Array[Vector3] = []
					var tones: Array[float] = []
					for seat: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
						var n := ns[seat.x]
						var z := rows[seat.y]
						var push := 0.0 if seat.y == 0 else rough * _jag(n * 3.1 + hand, z * 1.7)
						corners.append(Vector3(hand * (lips[seat.x] + push), z, -n))
						var deep := 1.0 - smoothstep(4.0, 30.0, -z) if z < 0.0 else 1.0 - smoothstep(2.0, 13.0, z)
						tones.append(deep * (1.0 - smoothstep(halls, reach, absf(n))) * (0.7 + 0.4 * _jag(n, z)))
					var toward := Vector3(-hand, 0.0, 0.0)
					var leans := PackedVector3Array([toward, toward, toward])
					rock.triangle(corners[0], corners[1], corners[2], toward, Vector3(tones[0], tones[1], tones[2]), Color.WHITE, leans)
					rock.triangle(corners[0], corners[2], corners[3], toward, Vector3(tones[0], tones[2], tones[3]), Color.WHITE, leans)
		var floor_back := floors.x if hand < 0.0 else floors.y
		var runs := ceili(floor_back)
		for i: int in ns.size() - 1:
			if maxf(absf(ns[i]), absf(ns[i + 1])) > halls + 1e-3:
				continue
			for k: int in runs:
				var corners: Array[Vector3] = []
				var tones: Array[float] = []
				for seat: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
					var x := lerpf(lips[seat.x], half + floor_back, float(seat.y) / runs)
					corners.append(Vector3(hand * x, 0.0, -ns[seat.x]))
					tones.append((1.0 - smoothstep(floor_back * 0.3, floor_back, x - half)) * (1.0 - smoothstep(halls * 0.45, halls, absf(ns[seat.x]))))
				paving.triangle(corners[0], corners[1], corners[2], Vector3.UP, Vector3(tones[0], tones[1], tones[2]))
				paving.triangle(corners[0], corners[2], corners[3], Vector3.UP, Vector3(tones[0], tones[2], tones[3]))
	var side := half + 6.0
	rock.quad(Vector3(-side, low, -reach), Vector3(side, low, -reach), Vector3(side, low, reach), Vector3(-side, low, reach), Vector3.UP, 0.0)
	for hand: float in [-1.0, 1.0]:
		var z := hand * reach
		rock.quad(Vector3(-side, low, z), Vector3(side, low, z), Vector3(side, high, z), Vector3(-side, high, z), Vector3(0.0, 0.0, -hand), 0.0)
