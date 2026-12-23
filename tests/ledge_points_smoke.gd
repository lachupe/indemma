# tier: fast
extends "res://tests/test_support.gd"

# A ledge's course and its two legs, point by point (FIX.1305): GroundLedges.planned() on the made-up lands of
# tests/fixtures/ledge_points.json gives the points the Python planner gave (tests/test_ledge_points.py holds bake/ways/ledge_course.py to
# the same file), nothing where it gave nothing, and refuses the same legs; GroundWayBuilder cuts the sections the Python sweep measured
# (tests/ledge_walk.py), and a figure's body swept here along the whole walk, door to door, meets no more of them. No map is read.
#
#   ./run.sh --headless --script tests/ledge_points_smoke.gd

const FIXTURE: String = "res://tests/fixtures/ledge_points.json"
const NEAR: float = 0.002

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

static func land(heights: Array, low: float, step: float) -> Callable:
	return func(x: float, z: float) -> float:
		var u: float = (x - low) / step
		var w: float = (z - low) / step
		var i: int = clampi(int(floorf(u)), 0, (heights[0] as Array).size() - 2)
		var j: int = clampi(int(floorf(w)), 0, heights.size() - 2)
		var s: float = u - i
		var t: float = w - j
		var near: float = float(heights[j][i]) + (float(heights[j][i + 1]) - float(heights[j][i])) * s
		var far: float = float(heights[j + 1][i]) + (float(heights[j + 1][i + 1]) - float(heights[j + 1][i])) * s
		return near * (1.0 - t) + far * t

static func points(said: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Array in said:
		out.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
	return out

static func off(got: PackedVector3Array, wanted: PackedVector3Array) -> float:
	if got.size() != wanted.size():
		return INF
	var worst: float = 0.0
	for i: int in range(got.size()):
		worst = maxf(worst, (got[i] - wanted[i]).abs()[(got[i] - wanted[i]).abs().max_axis_index()])
	return worst

const PARTS: Array[String] = ["foot leg", "step on", "shelf", "step off", "top leg"]
const EVERY: float = 0.2
const SWEPT_NEAR: float = 0.6
const RAYS_OUT: Array[float] = [-0.3, 0.2, 0.6]
const RAYS_UP: Array[float] = [-0.6, -0.15]
const SHEET: float = 0.01
const SAME: float = 0.001
const ASIDE: float = 0.0137

## The room the walk needs is the fixture's (LedgeShelf.room()), and so are the sections the builder cuts to it, point by point; the blocks on
## the lip keep off the body on their own lane.
func check_sections(name: String, course: PackedVector3Array, legs: Array, shelf: Array, wanted: Array) -> void:
	var room: Array[PackedFloat64Array] = LedgeShelf.room(course, legs)
	var sections: Array = GroundWayBuilder.ledge_sections(course, legs)
	check(room.size() == shelf.size() and sections.size() == wanted.size(), "%s: %d treads with their room and section" % [name, shelf.size()])
	var worst: float = 0.0
	for i: int in range(mini(room.size(), shelf.size())):
		for k: int in range(room[i].size()):
			worst = maxf(worst, absf(room[i][k] - float(shelf[i][k])))
	check(worst < NEAR, "%s: the room at every tread, off by %.4f" % [name, worst])
	worst = 0.0
	var cuts: Array = []
	for i: int in range(mini(sections.size(), wanted.size())):
		var section: Array = sections[i]
		var cut: Array[Vector3] = GroundWayBuilder.ledge_cut(section[1], section[3], section[2], section[4], section[5])
		cuts.append(cut)
		for k: int in range(cut.size()):
			var off_tread: Vector3 = cut[k] - (section[1] as Vector3)
			worst = maxf(worst, absf(off_tread.dot(section[3]) - float(wanted[i][2 * k])))
			worst = maxf(worst, absf(off_tread.y - float(wanted[i][2 * k + 1])))
	check(worst < NEAR, "%s: the sections drawn, off by %.4f" % [name, worst])
	for block: Dictionary in GroundWayBuilder.ledge_blocks(sections, cuts):
		var size: Vector3 = block["size"]
		var near: float = INF
		for section: Array in sections:
			var away: Vector3 = (block["at"] as Vector3) - (section[1] as Vector3)
			if absf(away.y) < 0.6:
				near = minf(near, Vector2(away.x, away.z).length())
		check(near - GroundWayBuilder.LUMP_PULL.y * 0.5 * Vector2(size.x, size.z).length() > EntityView.HEIGHT * RoomOccupants.BODY_SHARE - NEAR,
			"%s: a block on the lip keeps off the body, %.2f from the lane" % [name, near])

func check_winding(name: String, course: PackedVector3Array, legs: Array) -> void:
	var sections: Array = GroundWayBuilder.ledge_sections(course, legs)
	var cuts: Array = []
	var ring_of: Dictionary[Vector3, int] = {}
	for section: Array in sections:
		var cut: Array[Vector3] = GroundWayBuilder.ledge_cut(section[1], section[3], section[2], section[4], section[5])
		for point: Vector3 in cut:
			ring_of[point] = cuts.size()
		cuts.append(cut)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	GroundWayBuilder.ledge(st, course, legs)
	var vertices: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
	var lanes: Vector3 = (sections[0][3] as Vector3).cross(Vector3.UP)
	var edges: Dictionary = {}
	for i: int in range(cuts.size() - 1):
		var apart: float = absf(((sections[i + 1][1] as Vector3) - (sections[i][1] as Vector3)).dot(lanes))
		for ring: Array[Vector3] in [cuts[i], cuts[i + 1]]:
			for k: int in range(ring.size()):
				var to: Vector3 = ring[(k + 1) % ring.size()]
				if apart > SAME and ring[k].distance_to(to) > SAME:
					edges[[i, ring[k], to]] = false
	var judged: int = 0
	var wrong: int = 0
	for t: int in range(0, vertices.size() - 2, 3):
		if not (ring_of.has(vertices[t]) and ring_of.has(vertices[t + 1]) and ring_of.has(vertices[t + 2])):
			continue
		var strip: int = mini(ring_of[vertices[t]], mini(ring_of[vertices[t + 1]], ring_of[vertices[t + 2]]))
		if strip == maxi(ring_of[vertices[t]], maxi(ring_of[vertices[t + 1]], ring_of[vertices[t + 2]])):
			continue
		var front: Vector3 = -(vertices[t + 1] - vertices[t]).cross(vertices[t + 2] - vertices[t])
		var stands: bool = false
		var away: bool = false
		for p: int in range(3):
			for q: int in range(3):
				var edge: Array = [strip, vertices[t + p], vertices[t + q]]
				if edges.has(edge):
					edges[edge] = true
					stands = true
					away = away or front.dot((vertices[t + q] - vertices[t + p]).cross(lanes)) > 0.0
		judged += int(stands)
		wrong += int(stands and not away)
	var bare: int = edges.values().count(false)
	check(not edges.is_empty() and bare == 0, "%s: a facet is judged on every edge of every strip: %d of %d edges have none" % [name, bare, edges.size()])
	check(wrong == 0, "%s: every facet faces away from its rock: %d of %d do not" % [name, wrong, judged])
	check_hollow(name, vertices, sections, lanes)

static func ends_at(sections: Array, i: int, lanes: Vector3) -> bool:
	if i == 0 or i == sections.size() - 1:
		return true
	var p: Vector3 = sections[i][1]
	return (p - (sections[i - 1][1] as Vector3)).dot(lanes) * ((sections[i + 1][1] as Vector3) - p).dot(lanes) < 0.0

## A point sure to be in the rock of a section: the middle of the widest facet that closes it (GroundWayBuilder.ledge_end()).
static func within(section: Array, lanes: Vector3) -> Vector3:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	GroundWayBuilder.ledge_end(st, GroundWayBuilder.ledge_cut(section[1], section[3], section[2], section[4], section[5]), lanes, false)
	var ends: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
	var widest: float = 0.0
	var middle := Vector3.INF
	for t: int in range(0, ends.size() - 2, 3):
		var wide: float = (ends[t + 1] - ends[t]).cross(ends[t + 2] - ends[t]).length()
		if wide > widest:
			widest = wide
			middle = (ends[t] + ends[t + 1] + ends[t + 2]) / 3.0
	return middle

func check_hollow(name: String, vertices: PackedVector3Array, sections: Array, lanes: Vector3) -> void:
	var rays: int = 0
	var back: int = 0
	var unseen: int = 0
	var out: Vector3 = sections[0][3]
	for toward: Vector3 in [lanes, -lanes, Vector3.UP, Vector3.UP + lanes, Vector3.UP - lanes]:
		for i: int in range(sections.size()):
			if not (ends_at(sections, i, lanes) if toward.y == 0.0 else i % 6 == 0):
				continue
			var section: Array = sections[i]
			var beside: Array = sections[i + 1 if i + 1 < sections.size() else i - 1]
			var aside: Vector3 = lanes * signf(((beside[1] as Vector3) - (section[1] as Vector3)).dot(lanes)) * ASIDE
			var aims: Array[Vector3] = [within(section, lanes)]
			for off_face: float in RAYS_OUT:
				for high: float in (RAYS_UP if toward.y == 0.0 else [0.0]):
					aims.append((section[1] as Vector3) + out * off_face + Vector3.UP * high)
			for aim: int in range(aims.size()):
				var from: Vector3 = aims[aim] - toward * 40.0 + aside
				var first: float = INF
				var front: float = INF
				for t: int in range(0, vertices.size() - 2, 3):
					var one: Vector3 = vertices[t + 1] - vertices[t]
					var two: Vector3 = vertices[t + 2] - vertices[t]
					var side: Vector3 = toward.cross(two)
					var flat: float = one.dot(side)
					if absf(flat) < 0.0000001:
						continue
					var gone: Vector3 = from - vertices[t]
					var u: float = gone.dot(side) / flat
					if u < 0.0 or u > 1.0:
						continue
					var over: Vector3 = gone.cross(one)
					var v: float = toward.dot(over) / flat
					if v < 0.0 or u + v > 1.0:
						continue
					var far: float = two.dot(over) / flat
					first = minf(first, far)
					if one.cross(two).dot(toward) > 0.0:
						front = minf(front, far)
				rays += int(first < INF)
				back += int(first < INF and front > first + SHEET)
				unseen += int(aim == 0 and first == INF)
	check(unseen == 0, "%s: a look at the middle of a section meets rock from every side: %d met none" % [name, unseen])
	check(back == 0, "%s: the rock is closed along the lanes and from below: %d of %d looks meet the back of a facet first" % [name, back, rays])

## The rock over a point `out` from the face `across` the lanes: every stretch of height [from, to] a strip's slice there holds.
static func rock_at(rings: Array, treads: Array[Vector3], across: float, out: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i: int in range(treads.size() - 1):
		var wide: float = treads[i + 1].x - treads[i].x
		if absf(wide) < 0.000001:
			continue
		var t: float = (across - treads[i].x) / wide
		if t < 0.0 or t > 1.0:
			continue
		var a: PackedVector2Array = rings[i]
		var b: PackedVector2Array = rings[i + 1]
		var slice := PackedVector2Array()
		for k: int in range(a.size()):
			var next: int = (k + 1) % a.size()
			slice.append(a[k].lerp(b[k], t))
			slice.append(a[k].lerp(b[next], t) if GroundWayBuilder.hashed(i * a.size() + k, 43.0) < 0.5 else a[next].lerp(b[k], t))
		var ups: Array[Vector2] = []
		for k: int in range(slice.size()):
			var from: Vector2 = slice[k]
			var to: Vector2 = slice[(k + 1) % slice.size()]
			if (from.x <= out) != (to.x <= out):
				ups.append(Vector2(from.y + (to.y - from.y) * (out - from.x) / (to.x - from.x), 1.0 if from.x <= out else -1.0))
		ups.sort()
		var turns: float = 0.0
		for k: int in range(ups.size() - 1):
			turns += ups[k].y
			if turns != 0.0:
				found.append(Vector2(ups[k].x, ups[k + 1].x))
	return found

## How far of each part of the walk a figure's body is in the rock drawn: from a step over the feet (STEP_RISE) to its height, at its middle
## line and at four points round it.
static func swept(course: PackedVector3Array, legs: Array, cut_clear: bool = true) -> Dictionary[String, float]:
	var treads: Array[Vector3] = LedgeShelf.plane_of(course, course.slice(1, -1))
	var rings: Array = []
	for section: Array in GroundWayBuilder.ledge_sections(course, legs if cut_clear else []):
		var ring := PackedVector2Array()
		var tread: Vector3 = treads[rings.size()]
		for point: Vector3 in GroundWayBuilder.ledge_cut(section[1], section[3], section[2], section[4], section[5]):
			var off_tread: Vector3 = point - (section[1] as Vector3)
			ring.append(Vector2(tread.y + off_tread.dot(section[3]), tread.z + off_tread.y))
		rings.append(ring)
	var first: PackedVector3Array = legs[0]
	var last: PackedVector3Array = legs[1]
	last = last.duplicate()
	last.reverse()
	var foot: Array[Vector3] = LedgeShelf.plane_of(course, first)
	var top: Array[Vector3] = LedgeShelf.plane_of(course, last)
	var ways: Array = [foot, [foot[-1], treads[0]], treads, [treads[-1], top[0]], top]
	var beside: float = EntityView.HEIGHT * RoomOccupants.BODY_SHARE
	var found: Dictionary[String, float] = {}
	for part: int in range(PARTS.size()):
		var met: float = 0.0
		var way: Array = ways[part]
		for i: int in range(1, way.size()):
			var a: Vector3 = way[i - 1]
			var b: Vector3 = way[i]
			var level: float = Vector2(b.x - a.x, b.y - a.y).length()
			var count: int = maxi(int(ceilf(level / EVERY)), 1)
			for k: int in range(count):
				var feet: Vector3 = a.lerp(b, (k + 0.5) / count)
				var struck: bool = false
				for body: Vector2 in [Vector2.ZERO, Vector2(beside, 0.0), Vector2(-beside, 0.0), Vector2(0.0, beside), Vector2(0.0, -beside)]:
					for rock: Vector2 in rock_at(rings, treads, feet.x + body.x, feet.y + body.y):
						struck = struck or (rock.x < feet.z + EntityView.HEIGHT and rock.y > feet.z + GroundWayBuilder.STEP_RISE + NEAR)
				met += level / count if struck else 0.0
		found[PARTS[part]] = met
	return found

static func swept_uncut(course: PackedVector3Array, legs: Array) -> float:
	var met: Dictionary[String, float] = swept(course, legs, false)
	return met["step off"] + met["top leg"]

func run() -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var refused: int = 0
	for case: Dictionary in doc["cases"]:
		var height_at: Callable = land(case["heights"], float(doc["low"]), float(doc["step"]))
		var face: Array = [int(case["face"][0]), int(case["face"][1])]
		var got: Dictionary = GroundLedges.planned(height_at, {"profile": points(case["profile"]), "face": face, "faces": [face]})
		var course: PackedVector3Array = points(case["course"])
		var legs: Array = got.get("legs", [])
		check(off(got.get("course", PackedVector3Array()), course) < NEAR, "%s: the course's %d points" % [case["name"], course.size()])
		check(legs.size() == (case["legs"] as Array).size(), "%s: %d legs" % [case["name"], (case["legs"] as Array).size()])
		for k: int in range(mini(legs.size(), (case["legs"] as Array).size())):
			check(off(legs[k], points(case["legs"][k])) < NEAR, "%s: leg %d's points" % [case["name"], k])
		if not course.is_empty():
			var walked: Array = [points(case["legs"][0]), points(case["legs"][1])]
			check_sections(str(case["name"]), course, walked, case["shelf"], case["cuts"])
			check_winding(str(case["name"]), course, walked)
			var met: Dictionary[String, float] = swept(course, walked)
			for part: String in PARTS:
				check(met[part] <= float(case["walk"][part]) + (SWEPT_NEAR if float(case["walk"][part]) > 0.0 else 0.0),
					"%s: the body in rock on the %s: %.2f, the fixture %.2f" % [case["name"], part, met[part], float(case["walk"][part])])
			if str(case["name"]) == "a sheer face":
				check(swept_uncut(course, walked) > 0.3, "the sweep finds the curb of a shelf cut without its legs")
		for word: String in case.get("refused", {}):
			var said: Dictionary = case["refused"][word]
			var end: Vector3 = course[1] if str(said["end"]) == "foot" else course[course.size() - 2]
			check(not GroundLedges.leg_walks(height_at, course, points(said["leg"]), end), "%s: refused" % word)
			refused += 1
	check(refused >= 9, "the refused legs were asked: %d" % refused)
	print("ledge_points_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
