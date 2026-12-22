class_name GroundWayBuilder
extends RefCounted

# The one builder of the ways over the ground between two rooms (the refactor of 2026-10-17, part E; GroundWays plans
# them): a path's stones, steps' treads, a ladder against a face, a rope ladder from a deck's edge. Every piece is laid
# on the way's profile -- the ground between its two edge points, GroundHeight.at() -- in the frame of the room that
# draws it (its Ground), so both its ends stand on the ground and it points from one room at the other.

## The one palette of the ways (WayPalette), shared with RoomWaysBuilder.
const STONE := WayPalette.STONE
const TREAD := WayPalette.TREAD
const WOOD := WayPalette.WOOD
const ROPE := WayPalette.ROPE
## A tread's rise at most, and how deep a piece sinks into the ground under it.
const STEP_RISE: float = 0.32
const SINK: float = 0.25
## A path's stones: how far apart along it, and their size.
const STONE_EVERY: float = 1.1
const STONE_SIZE := Vector3(0.75, 0.12, 0.55)
## A ladder's rails apart and how far it stands out over its top (the rooms' ladder, ladder()); iron rungs' spacing (iron_on()).
const RAIL_APART: float = 0.55
const RUNG_EVERY: float = 0.34
const OVER_TOP: float = 0.6

## The node the way is built into, named, as children of `parent` (the drawing room's Ground): `points` the profile in
## that frame (WayShape.local_profile()), `piece` and `faces` (the faces a ladder climbs, GroundWays.faces_of()) as GroundWays.plan()
## gives them; `course` a ledge's lanes in the same frame (its way record's `course`).
## `rock`: the material of the face the way climbs (MapRoomView.face_material()) where the room is natural, which a ledge's rock and the
## treads of steps are drawn in ("Rock"); null in a built room (a city, a building), whose treads are laid stone. A ledge's rock is
## the land's (E25): given in the tone "cliff" (MapRoomView.face_material(false, true)), its facets take the land's relief light
## (land_lit()), so that the ledge is the rock of the face it is cut in, as a cliff is, and not a grey band laid on it.
## The `rock` build() draws a way of `piece` in for a room `view`: the face's material where the room is natural (a ledge's in the
## tone "cliff", the land's rock), none in a built room. The one choice of every caller. With the grain of the ground it stands in
## (WayMaterial, FIX.272): the mountain's rock where the room's ground is rock, stones in the earth elsewhere.
static func rock_for(view: MapRoomView, piece: String) -> Material:
	return WayMaterial.over(view.face_material(false, piece == "ledge"), WayMaterial.rock_of(view.terrain)) if view.natural_rock() else null

## The look a piece is drawn with (build()): its planned `look`, chosen `by` (GroundWays.look_of()'s look_by). In a built place (not
## `natural` rock: a town, a building, MapRoomView.natural_rock()) the rock's own looks (handholds, a cleft, stacked rocks, boulders)
## are a timber ladder and plain treads; a rope or iron rungs the room's words or a hand chose stay what the words say (ARCH.15, the
## user 2026-10-30: the look of a way comes from the room's words), drawn on the wall without the rock's handholds.
static func drawn_look(piece: String, look: String, natural: bool, by: String = "") -> String:
	if not natural and look in ["holds", "crack", "scramble", "rope", "iron", "boulders"]:
		if look in ["rope", "iron"] and by in ["words", "hand"]:
			return look
		return "ladder" if piece == "ladder" else "cut"
	return look

## Whether room `id` is natural rock for its ways (MapRoomView.natural_rock(), from the catalogue alone): not a town's or a building's
## room, nor a room of a built space.
static func natural_room(catalogue: MapCatalogue, id: String) -> bool:
	if BakedRooms.word(catalogue, id, "floor_terrain") in ["CITY", "INDOORS"]:
		return false
	return not catalogue.layout.family_of(catalogue.layout.space_of(id)) in WayShape.built_spaces()

## The looks of the ways over the ground the map draws (FEAT.103; tools/ways_census.gd --looks, tests/way_looks_smoke.gd): one row
## per pair drawn, {"pair", "area", "mountain" (either end MOUNTAINS or HILLS), "piece", "look" (as drawn: drawn_look()), "look_by",
## "planned" (GroundWays.look_of()'s)}. `cache` as RoomLayout.placed_ways() takes it.
static func looks(catalogue: MapCatalogue) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var placed: Dictionary = RoomAnchors.placed_ways(catalogue, id)
		for direction: String in ["up", "down"]:
			var anchor: Dictionary = placed.get(direction, {})
			if not anchor.has("ground_way") or not bool(anchor.get("drawn_here", false)):
				continue
			var way: Dictionary = anchor["ground_way"]
			var piece: String = str(way.get("piece", "arrow"))
			if piece in ["arrow", "model", "rope"]:
				continue
			var lo: String = str(way.get("lo", id))
			var hi: String = str(way.get("hi", id))
			var mountain: bool = false
			for end: String in [lo, hi]:
				mountain = mountain or (catalogue.rooms.has(end) and BakedRooms.word(catalogue, end, "floor_terrain") in ["MOUNTAINS", "HILLS"])
			rows.append({"pair": "%s|%s" % [lo, hi], "area": catalogue.field(id, "area", ""), "mountain": mountain, "piece": piece,
				"look": drawn_look(piece, str(way.get("look", "")), natural_room(catalogue, id), str(way.get("look_by", ""))), "look_by": str(way.get("look_by", "")),
				"planned": str(way.get("look", ""))})
	return rows

static func build(parent: Node3D, points: PackedVector3Array, piece: String, faces: Array, width: float = WayShape.width(),
		course: PackedVector3Array = PackedVector3Array(), rock: Material = null, stages: Array = [], look: String = "",
		look_by: String = "", tint: Color = Color.WHITE, rope_across: Vector3 = Vector3.RIGHT, legs: Array = []) -> Node3D:
	var node := Node3D.new()
	node.name = "GroundWay"
	node.set_meta("piece", piece)
	look = drawn_look(piece, look, rock != null, look_by)
	node.set_meta("look", look)
	parent.add_child(node)
	if points.size() < 2 or piece == "arrow":
		return node
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var rough := SurfaceTool.new()
	rough.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roughed: bool = false
	match piece:
		"path":
			stones(st, points, 0, points.size() - 1)
		"steps":
			if look == "boulders":
				boulder_steps(rough, points, width)
				roughed = true
			elif rock != null:
				steps(rough, points, width, RoomWaysBuilder.WORN, true)
				roughed = true
			else:
				steps(st, points, width)
		"ladder", "ledge":
			for part: Array in parts(points, faces):
				match str(part[0]):
					"climb":
						if piece == "ledge" and course.size() >= 2:
							ledge(rough, course, legs)
							roughed = true
						elif look in ["holds", "crack", "scramble", "rope", "iron"]:
							var up: Array = stages if not stages.is_empty() else climb_stages(points, int(part[1]), int(part[2]))
							stages = []
							roughed = true
							if look == "scramble":
								scramble_on(rough, up)
							elif rock != null:
								holds_on(rough, up, 0.42 if look in ["holds", "crack"] else 0.85)
							if look == "crack":
								crack_on(rough, st, up)
							elif look == "rope":
								rope_on(wood, up, m)
							elif look == "iron":
								iron_on(wood, up)
						elif not stages.is_empty():
							climb_on(st, stages, m)
							stages = []
						else:
							climb(st, points, int(part[1]), int(part[2]), m)
					_:
						if piece == "ledge":
							scree(rough, points, int(part[1]), int(part[2]))
							roughed = true
						elif str(part[0]) == "steps":
							var flight := PackedVector3Array(points.slice(int(part[1]), int(part[2]) + 1))
							if look == "boulders":
								boulder_steps(rough, flight, width)
								roughed = true
							elif rock != null:
								steps(rough, flight, width, RoomWaysBuilder.WORN, true)
								roughed = true
							else:
								steps(st, flight, width)
						else:
							stones(st, points, int(part[1]), int(part[2]))
		"rope":
			var high: Vector3 = points[0] if points[0].y >= points[points.size() - 1].y else points[points.size() - 1]
			var low: Vector3 = points[points.size() - 1] if high == points[0] else points[0]
			m.rope_ladder(high, Vector3(high.x, low.y, high.z), rope_across)
	var stone: ShaderMaterial = WayMaterial.over(rock as ShaderMaterial, WayMaterial.ROCK) if rock is ShaderMaterial \
		else WayMaterial.plain(Color.WHITE, WayMaterial.STONE)
	if roughed:
		var rock_mesh: ArrayMesh = GpuReadback.made(rough)
		if piece == "ledge" and rock != null and rock_mesh.get_surface_count() > 0:
			var arrays: Array = GpuReadback.arrays(rock_mesh, 0)
			land_lit(arrays)
			rock_mesh = ArrayMesh.new()
			GpuReadback.add_held(rock_mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
		if rock_mesh.get_surface_count() > 0:
			var rock_view := MeshInstance3D.new()
			rock_view.name = "Rock"
			rock_view.mesh = rock_mesh
			rock_view.material_override = stone
			DrawReach.none(rock_view)
			node.add_child(rock_view)
	for part: Array in [[st, "Piece", stone], [wood, "Timber", WayMaterial.plain(tint, WayMaterial.TIMBER)]]:
		var builder: SurfaceTool = part[0]
		builder.generate_normals()
		var mesh: ArrayMesh = GpuReadback.made(builder)
		if builder == wood and m.timber_used:
			GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(GpuReadback.made(m.timber), 0))
		if mesh.get_surface_count() == 0:
			continue
		if builder == st and rock is ShaderMaterial:
			mesh = as_rock(mesh)
		var view := MeshInstance3D.new()
		view.name = str(part[1])
		view.mesh = mesh
		view.material_override = part[2]
		DrawReach.none(view)
		node.add_child(view)
	return node

## The laid stone of `mesh` (its vertex colours shades of STONE and TREAD) as shades of the rock it is drawn in, in natural rock
## (build()): each colour over STONE, no more than 1, so that a stone is the face's rock a shade lighter or darker, not that rock
## darkened by the stone's own grey (the off-screen pictures of FIX.272: dark slabs like holes in the rock).
static func as_rock(mesh: ArrayMesh) -> ArrayMesh:
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for k: int in range(colours.size()):
		var c: Color = colours[k]
		colours[k] = Color(minf(c.r / STONE.r, 1.0), minf(c.g / STONE.g, 1.0), minf(c.b / STONE.b, 1.0), c.a)
	arrays[Mesh.ARRAY_COLOR] = colours
	var rock_mesh := ArrayMesh.new()
	GpuReadback.add_held(rock_mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return rock_mesh

## A way down's mouth in the land: a dark opening about MOUTH_RADIUS round at `centre` (the ground's height there) and the stones of its
## rim, as every way's end looks (WayMouth.land_mouth(), fact way.mouth). Named "Mouth".
const MOUTH_RADIUS: float = 1.1
static func mouth(parent: Node3D, centre: Vector3, dark: bool = true) -> Node3D:
	return WayMouth.land_mouth(parent, centre, MOUTH_RADIUS, dark)

## The height of the profile at `along` units from its first point.
static func height_at(points: PackedVector3Array, along: float) -> float:
	var walked: float = 0.0
	for i: int in range(points.size() - 1):
		var step: float = Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).length()
		if walked + step >= along or i == points.size() - 2:
			var t: float = clampf((along - walked) / maxf(step, 0.0001), 0.0, 1.0)
			return lerpf(points[i].y, points[i + 1].y, t)
		walked += step
	return points[points.size() - 1].y

## Flat stones along the profile from point `first` to `last`, each at the ground under it.
static func stones(st: SurfaceTool, points: PackedVector3Array, first: int, last: int) -> void:
	if last <= first:
		return
	var a: Vector3 = points[first]
	var b: Vector3 = points[last]
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run: float = flat.length()
	if run < 0.3:
		return
	var along := Vector3(flat.x, 0.0, flat.y) / run
	var count: int = maxi(int(run / STONE_EVERY), 1)
	for k: int in range(count):
		var t: float = (k + 0.5) / count
		var at: Vector3 = a.lerp(b, t)
		var sub := PackedVector3Array(points.slice(first, last + 1))
		at.y = height_at(sub, t * run)
		var jitter: float = 0.12 * sin(float(k) * 2.3 + a.x)
		box(st, at + Vector3(along.z, 0.0, -along.x) * jitter + Vector3.UP * (STONE_SIZE.y * 0.5 - 0.05), along, STONE_SIZE, STONE.darkened(0.06 * (k % 3)))

## Treads up the whole profile, each level, its top on the profile at its middle and its body down into the ground.
## `faceted`: into the rock's surface (build()'s "Rock"), in facets lit as the face's rock (facet()).
static func steps(st: SurfaceTool, points: PackedVector3Array, width: float, colour: Color = TREAD, faceted: bool = false) -> void:
	var a: Vector3 = points[0]
	var b: Vector3 = points[points.size() - 1]
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run: float = flat.length()
	if run < 0.3:
		return
	var along := Vector3(flat.x, 0.0, flat.y) / run
	var rise: float = absf(b.y - a.y)
	var count: int = clampi(int(ceilf(rise / STEP_RISE)), 1, 64)
	var depth: float = run / count
	for k: int in range(count):
		var from: float = k * depth
		var to: float = (k + 1) * depth
		var top: float = height_at(points, (from + to) * 0.5)
		var low: float = minf(height_at(points, from), height_at(points, to))
		var bottom: float = minf(low, top) - SINK
		var middle: Vector3 = a + along * ((from + to) * 0.5)
		middle.y = (top + bottom) * 0.5
		box(st, middle, along, Vector3(width, maxf(top - bottom, 0.05), depth + 0.02), colour.darkened(0.04 * (k % 2)), faceted)

## The tallest one ladder climbs; a taller face takes ladders of no more than this with a ledge between each two (climb()).
const LADDER_MOST: float = 6.0
## A ledge between two ladders: its size (across, thick, out from the face past the ladder's foot).
const LEDGE_SIZE := Vector3(1.9, 0.3, 0.6)
## How far a ladder keeps off the face it stands against, at every point of the face between its foot and its top, and how far out
## from the face its foot stands at most (a bulge between asks more: the ladder ends below it, on a ledge, and the next goes on).
const FACE_CLEAR: float = 0.12
const LEAN_MOST: float = 0.6

## A ledge's lanes (its way record's `course`) cut in the rock of the face it climbs, as the R.3 ledge was before 163de5b9c (review
## 2026-10-18 round 4: "The ledges still look greyish and not as rocky as they used to look"): at each point of the course a section of
## thirteen points round it (ledge_cut()) -- from the outer foot of the rock below the lane up its battered outer side to a low lip, across the tread
## worn into the rock, up the inner cheek at the face, on into the land, and back out along an underside that runs up from the rock behind to
## the outer foot, so that the shelf stands on its face and never floats (ADR 0228) -- each broken a
## little off its place and then cut back to the room the walk over the way needs; between two sections the rock in facets cut now one way and now the other, each with a shade of its own and
## lit by a normal that leans up toward the sun (RoomWaysBuilder.lit_normal()), as the face's own rock is; the tread in the worn rock's
## tone (RoomWaysBuilder.WORN). Blocks of rock stand along the lip here and there. The section wanders by the distance along the course and
## its points by the tread's number, never by place, so the shelf is the same in every frame it is drawn in and in Python.
const LEDGE_TREAD := Vector2(0.5, 0.75)
const LEDGE_HALF: float = 1.25
const LEDGE_CHEEK := Vector2(0.12, 0.3)
const LEDGE_NOTCH := Vector2(0.55, 1.1)
const LEDGE_UNDER := Vector3(0.85, 1.25, 2.1)
## How far along the course a block of rock stands on the lip, about.
const LEDGE_BLOCK_EVERY: float = 3.0

## The course's points with what a section is cut from (ledge()): each [inner, point, along, out, room, seat] -- the point LEDGE_INTO into the face
## at the tread's height (where the shelf meets the land, which the census measures against at()), the course's point, the distance
## along the course, the way off the face, what the rock there leaves free for the whole walk, `legs` and lanes (LedgeShelf.room()), and the tread's number. Pure.
static func ledge_sections(course: PackedVector3Array, legs: Array = []) -> Array:
	var sections: Array = []
	if course.size() < 4:
		return sections
	var foot: Vector3 = course[0]
	var top: Vector3 = course[course.size() - 1]
	var out := Vector3(foot.x - top.x, 0.0, foot.z - top.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var along: float = 0.0
	var room: Array[PackedFloat64Array] = LedgeShelf.room(course, legs)
	for i: int in range(1, course.size() - 1):
		var p: Vector3 = course[i]
		if i > 1:
			along += Vector2(p.x - course[i - 1].x, p.z - course[i - 1].z).length()
		sections.append([p - out * (WayShape.ledge_into() + room[i - 1][0]), p, along, out, room[i - 1], i - 1])
	return sections

## A section no walk cuts back (ledge_cut()'s `room`).
const LEDGE_WHOLE: Array[float] = [0.0, LedgeShelf.FREE, LedgeShelf.FREE, LedgeShelf.FREE, LedgeShelf.FREE, LedgeShelf.FREE]
## The points of a section worn down to a ramp where someone steps up onto the shelf over its outer edge (ledge_cut()): each the share of the ramp's
## drop at the tread's edge that it takes, and how far under that it stays, so that the underside keeps under the ramp.
const LEDGE_RAMPED: Dictionary[int, Vector2] = {0: Vector2(1.0, 0.1), 1: Vector2(1.0, 0.0), 2: Vector2(1.0, 0.0), 3: Vector2(1.0, 0.0), 4: Vector2(0.6, 0.0), 12: Vector2(0.8, 0.1)}

## The thirteen points of a ledge's section at course point `p` (ledge()), a closed ring, outer foot first, cut back to `room`: the way it stands
## out, and the most the rock may reach out, down, up at the cheek, up at the lip and up at the tread's outer edge. `seat` is the tread's number.
static func ledge_cut(p: Vector3, out: Vector3, along: float, room := PackedFloat64Array(LEDGE_WHOLE), seat: int = 0) -> Array[Vector3]:
	var tread: float = lerpf(LEDGE_TREAD.x, LEDGE_TREAD.y, smooth(along, 1.0))
	var cheek: float = lerpf(LEDGE_CHEEK.x, LEDGE_CHEEK.y, smooth(along, 2.0))
	var notch: float = lerpf(LEDGE_NOTCH.x, LEDGE_NOTCH.y, smooth(along, 3.0))
	var shape: Array = [
		[LEDGE_HALF, -LEDGE_UNDER.x], [LEDGE_HALF + 0.05, cheek * 0.5 - 0.35], [tread + 0.35, cheek], [tread, 0.0], [tread * 0.5, -0.03],
		[0.0, -0.05], [-tread * 0.5, -0.03], [-tread, 0.0], [-(tread + 0.3), notch], [-WayShape.ledge_into(), notch * 0.85],
		[-(WayShape.ledge_into() + 0.7), -0.9], [-(WayShape.ledge_into() + 0.7), -LEDGE_UNDER.z], [0.2, -LEDGE_UNDER.y]]
	var points: Array[Vector3] = []
	for k: int in range(shape.size()):
		var rough: float = 0.06 if k >= 3 and k <= 7 else (0.28 if k <= 1 else 0.18)
		var x: float = float(shape[k][0]) + (hashed(seat * shape.size() + k, 31.0) - 0.5) * 2.0 * rough
		var y: float = float(shape[k][1]) + (hashed(seat * shape.size() + k, 37.0) - 0.5) * 2.0 * rough
		x = minf(x - (room[0] if k >= 9 and k <= 11 else 0.0), room[1])
		if k in [1, 2]:
			y = minf(y, room[4])
		if k in [8, 9]:
			y = minf(y, room[3])
		elif k in [0, 1, 11, 12]:
			y = maxf(y, -room[2])
		elif k == 10:
			y = maxf(y, -room[2] * 0.5)
		if LEDGE_RAMPED.has(k):
			y = minf(y, room[5] * LEDGE_RAMPED[k].x - LEDGE_RAMPED[k].y)
		points.append(p + out * x + Vector3.UP * y)
	return points

## The two legs of a ledge's way record in the frame of room `id`, as its course (build()'s `legs`); none where it has none.
static func local_legs(layout: MapLayout, id: String, way: Dictionary) -> Array:
	var legs: Array = []
	for leg: PackedVector3Array in way.get("legs", []):
		legs.append(WayShape.local_points(layout, id, leg))
	return legs

static func ledge(st: SurfaceTool, course: PackedVector3Array, legs: Array = []) -> void:
	var sections: Array = ledge_sections(course, legs)
	if sections.size() < 2:
		return
	var cuts: Array = []
	for section: Array in sections:
		cuts.append(ledge_cut(section[1], section[3], float(section[2]), section[4], int(section[5])))
	var out: Vector3 = sections[0][3]
	var lanes: Vector3 = out.cross(Vector3.UP)
	var before: bool = false
	for i: int in range(cuts.size() - 1):
		var a: Array[Vector3] = cuts[i]
		var b: Array[Vector3] = cuts[i + 1]
		var along: float = float(sections[i][2])
		var turn: int = i * a.size()
		var turned: bool = ((sections[i + 1][1] as Vector3) - (sections[i][1] as Vector3)).dot(lanes) > 0.0
		if i == 0 or turned != before:
			ledge_end(st, a, lanes, before if i > 0 else not turned)
		before = turned
		for k: int in range(a.size()):
			var next: int = (k + 1) % a.size()
			var walked: bool = k >= 3 and k <= 6
			# A shade of its own, but in the rock's strata (by the height, slowly along the course) more than by the facet, and only a
			# little warmer or cooler: the facets broke into a checkerboard of brown and blue-grey squares (round 4's captures, E25).
			var strata: float = smooth((a[k].y + b[k].y) * 0.5 * 1.7 + along * 0.15, 50.0)
			var shade: float = lerpf(0.68, 1.0, strata * 0.6 + hashed(turn + k, 41.0) * 0.4)
			var warm: float = (smooth(along * 0.4, 47.0) - 0.5) * 0.05
			var colour: Color = (RoomWaysBuilder.WORN if walked else Color.WHITE) * shade
			colour = Color(colour.r * (1.0 + warm), colour.g, colour.b * (1.0 - warm), 1.0)
			# Cut now one way and now the other, so that the facets do not line up.
			if hashed(turn + k, 43.0) < 0.5:
				wound(st, a[k], a[next], b[next], turned, colour)
				wound(st, a[k], b[next], b[k], turned, colour)
			else:
				wound(st, a[k], a[next], b[k], turned, colour)
				wound(st, a[next], b[next], b[k], turned, colour)
	ledge_end(st, cuts[cuts.size() - 1], lanes, before)
	# Blocks of rock on the lip, here and there, none like the next.
	for block: Dictionary in ledge_blocks(sections, cuts):
		lump(st, block["at"], block["size"], block["yaw"], Color.WHITE * float(block["shade"]))

static func ledge_end(st: SurfaceTool, cut: Array[Vector3], lanes: Vector3, turned: bool) -> void:
	var left: Array[Vector3] = cut.duplicate()
	while left.size() > 2:
		var best: int = 0
		var least: float = INF
		for j: int in range(left.size()):
			var a: Vector3 = left[j - 1]
			var b: Vector3 = left[j]
			var c: Vector3 = left[(j + 1) % left.size()]
			var wide: float = (b - a).cross(c - a).dot(lanes)
			var free: bool = true
			for p: Vector3 in left:
				free = free and not ((b - a).cross(p - a).dot(lanes) > 0.0 and (c - b).cross(p - b).dot(lanes) > 0.0 and (a - c).cross(p - c).dot(lanes) > 0.0)
			var rank: float = -1.0 if absf(wide) < 0.0001 else (INF if wide < 0.0 else (0.0 if free else wide))
			if rank < least:
				least = rank
				best = j
		wound(st, left[best - 1], left[best], left[(best + 1) % left.size()], turned, Color.WHITE * 0.9)
		left.remove_at(best)

## The blocks on a ledge's lip (ledge()), each {"at", "size", "yaw", "shade"}: none where the rock is cut back for the walk, and none so wide that,
## however its corners are pulled (LUMP_PULL), it reaches the body of whoever walks its own lane.
static func ledge_blocks(sections: Array, cuts: Array) -> Array[Dictionary]:
	var blocks: Array[Dictionary] = []
	var next_at: float = LEDGE_BLOCK_EVERY * (0.3 + 0.7 * smooth(0.0, 6.0))
	for i: int in range(cuts.size()):
		var along: float = float(sections[i][2])
		var room: PackedFloat64Array = sections[i][4]
		if along < next_at or minf(room[1], room[4]) < LedgeShelf.FREE:
			continue
		next_at = along + LEDGE_BLOCK_EVERY * (0.6 + 0.8 * smooth(along, 7.0))
		var lip: Vector3 = (cuts[i] as Array[Vector3])[2]
		var size := Vector3(lerpf(0.35, 0.75, smooth(along, 8.0)), lerpf(0.3, 0.6, smooth(along, 9.0)), lerpf(0.4, 0.9, smooth(along, 10.0)))
		var clear: float = (lip - (sections[i][1] as Vector3)).dot(sections[i][3]) - LedgeShelf.BODY
		size *= minf(1.0, clear / (LUMP_PULL.y * 0.5 * Vector2(size.x, size.z).length()))
		blocks.append({"at": lip + Vector3.UP * size.y * 0.2, "size": size, "yaw": smooth(along, 11.0) * TAU, "shade": lerpf(0.82, 0.95, smooth(along, 12.0))})
	return blocks

## A ledge's rock in the land's (build()): each vertex's colour -- a facet's shade, a little warmer or cooler -- times the land's
## relief light on its triangle's own normal, as MapRoomView.cliff_colour() lights a cliff's facet at the full tone "cliff" beside steep land, so that a
## ledge drawn in the face's material at that tone stands in the rock of the land round it. `arrays` a mesh's surface of facets (three
## vertices a triangle, wound as facet() winds them), changed in place.
static func land_lit(arrays: Array) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	if colours.size() != vertices.size():
		return
	for t: int in range(0, vertices.size() - 2, 3):
		var own: Vector3 = -(vertices[t + 1] - vertices[t]).cross(vertices[t + 2] - vertices[t])
		if own.length() < 0.000001:
			continue
		# On its own normal, as a cliff's facet beside steep land is (MapRoomView.lean_of(1.0)): a ledge is cut in a steep face.
		var land: Color = RoomCliffs.cliff_colour(1.0, RoomCliffs.relief_normal(own.normalized(), RoomCliffs.lean_of(1.0)), 1.0, 1.0)
		for k: int in range(3):
			var c: Color = colours[t + k]
			colours[t + k] = Color(c.r * land.r, c.g * land.g, c.b * land.b, c.a)
	arrays[Mesh.ARRAY_COLOR] = colours

## One facet of rock: wound to face `toward`, its normal its own leaned up toward the sun (RoomWaysBuilder.lit_normal()), as the
## face's rock is lit, so that a facet turned from the sun is a shade darker and not black; no UV of its own (the face's rock reads the
## texture's corner); `colour` its shade.
static func facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3, colour: Color) -> void:
	# Godot's front faces wind clockwise: the cross product of the order laid points away from the front.
	wound(st, a, b, c, (b - a).cross(c - a).dot(toward) > 0.0, colour)

static func wound(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, turned: bool, colour: Color) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length() < 0.000001:
		return
	if turned:
		var swap: Vector3 = b
		b = c
		c = swap
		normal = -normal
	st.set_normal(RoomWaysBuilder.lit_normal(-normal.normalized()))
	st.set_color(colour)
	for point: Vector3 in [a, b, c]:
		st.add_vertex(point)

## How far along a course the ledge's wander turns (smooth()).
const LEDGE_WANDER: float = 1.8

## A slow wander in [0, 1] by the distance `along` a course, one turn in about LEDGE_WANDER, its own for each `salt`.
static func smooth(along: float, salt: float) -> float:
	var x: float = along / LEDGE_WANDER
	var whole: float = floorf(x)
	var part: float = x - whole
	part = part * part * (3.0 - 2.0 * part)
	return lerpf(hashed(whole, salt), hashed(whole + 1.0, salt), part)

static func hashed(n: float, salt: float) -> float:
	var h: float = sin(n * 127.1 + salt * 311.7) * 43758.5453
	return h - floorf(h)

## Scree and stones along the profile from point `first` to `last` (a ledge's foot and head): lumps of rock of every size, sunk in
## the ground under them.
static func scree(st: SurfaceTool, points: PackedVector3Array, first: int, last: int) -> void:
	if last <= first:
		return
	for i: int in range(first, last):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var across: Vector3 = along.normalized().cross(Vector3.UP) if along.length() > 0.01 else Vector3.RIGHT
		for k: int in range(2):
			var t: float = (k + noise(a, 10.0 + k)) * 0.5
			var at: Vector3 = a.lerp(b, t) + across * (noise(a, 12.0 + k) - 0.5) * WayShape.width()
			var size := Vector3(lerpf(0.3, 0.8, noise(at, 14.0)), lerpf(0.15, 0.4, noise(at, 15.0)), lerpf(0.3, 0.75, noise(at, 16.0)))
			lump(st, at + Vector3.DOWN * size.y * 0.2, size, noise(at, 17.0) * TAU, Color.WHITE * lerpf(0.8, 0.95, noise(at, 18.0)))

## A number in [0, 1) from a point and a salt: the same for the same point, seeded, no two neighbours alike.
static func noise(p: Vector3, salt: float) -> float:
	var h: float = sin(p.x * 12.9898 + p.z * 78.233 + p.y * 37.719 + salt * 19.19) * 43758.5453
	return h - floorf(h)

## How far a lump's corner is pulled in or out, as a share of its half size.
const LUMP_PULL := Vector2(0.65, 1.1)

## A lump of rock: a box of `size` turned `yaw`, each corner pulled in or out a little, so that no two are alike; in facets (facet()).
static func lump(st: SurfaceTool, centre: Vector3, size: Vector3, yaw: float, colour: Color) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var corners: Array[Vector3] = []
	for k: int in range(8):
		var local := Vector3((1.0 if k & 1 else -1.0) * size.x, (1.0 if k & 2 else -1.0) * size.y, (1.0 if k & 4 else -1.0) * size.z) * 0.5
		var pull: float = lerpf(LUMP_PULL.x, LUMP_PULL.y, noise(centre + local, 20.0 + k))
		corners.append(centre + basis * (local * pull))
	var faces: Array = [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	for f: Array in faces:
		var p0: Vector3 = corners[f[0]]
		var p1: Vector3 = corners[f[1]]
		var p2: Vector3 = corners[f[2]]
		var p3: Vector3 = corners[f[3]]
		var away: Vector3 = (p0 + p1 + p2 + p3) * 0.25 - centre
		var shade: Color = colour * lerpf(0.88, 1.0, noise(p0, 21.0))
		shade.a = 1.0
		facet(st, p0, p1, p2, away, shade)
		facet(st, p0, p2, p3, away, shade)

static func parts(points: PackedVector3Array, faces: Array) -> Array:
	var result: Array = []
	var at: int = 0
	var ordered: Array = faces.duplicate()
	ordered.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for face: Array in ordered:
		var first: int = clampi(int(face[0]), at, points.size() - 1)
		var last: int = clampi(int(face[1]), first, points.size() - 1)
		if last <= first:
			continue
		if first > at:
			result.append([walk_kind(points, at, first), at, first])
		result.append(["climb", first, last])
		at = last
	if at < points.size() - 1:
		result.append([walk_kind(points, at, points.size() - 1), at, points.size() - 1])
	return result

static func walk_kind(points: PackedVector3Array, first: int, last: int) -> String:
	for i: int in range(first, last):
		var run: float = Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).length()
		if absf(points[i + 1].y - points[i].y) > WayShape.path_grade() * maxf(run, 0.05):
			return "steps"
	return "stones"

## The ladders up the face of the profile from point `first` to `last` (review 2026-10-18 point 24 and E13: the whole face, never a
## ladder ending in the air, never bare face between two): [foot, top] of each, from the foot of the face up. A ladder rises no more
## than LADDER_MOST; each joint is a point of the face (a ledge stands there, climb()), so each ladder's top and the next one's foot
## are on the face; each ladder's top stands at its point and its foot leans out from the face as far as it takes to keep FACE_CLEAR
## off every point of the face between, LEAN_MOST at most (a ladder ends below a bulge and the next one goes on from there).
static func climb_stages(points: PackedVector3Array, first: int, last: int) -> Array:
	var order: Array[int] = []
	for i: int in range(first, last + 1):
		order.append(i)
	if points[last].y < points[first].y:
		order.reverse()
	var low: Vector3 = points[order[0]]
	var high: Vector3 = points[order[order.size() - 1]]
	var level := Vector2(high.x - low.x, high.z - low.z)
	# Out from the face: toward the foot, along the way's line (the profile is a straight line seen from above).
	var out: Vector2 = -level.normalized() if level.length() > 0.01 else Vector2(0.0, 1.0)
	# The face's points, foot first; a sheer stretch between two of them rising more than a ladder may is cut at heights between.
	var face := PackedVector3Array()
	for k: int in range(order.size()):
		var p: Vector3 = points[order[k]]
		if k > 0:
			var below: Vector3 = face[face.size() - 1]
			var cuts: int = int(ceilf((p.y - below.y) / LADDER_MOST)) - 1
			for c: int in range(1, cuts + 1):
				face.append(below.lerp(p, float(c) / (cuts + 1)))
		face.append(p)
	var stages: Array = []
	var from: int = 0
	while from < face.size() - 1:
		# As far up the face as one ladder may reach, and no further than its foot may stand off the face (LEAN_MOST): a bulging face
		# takes shorter ladders, each against it.
		var to: int = from + 1
		while to + 1 < face.size() and face[to + 1].y - face[from].y <= LADDER_MOST and lean_for(face, from, to + 1, out) <= LEAN_MOST:
			to += 1
		var lean: float = lean_for(face, from, to, out)
		var foot: Vector3 = face[from]
		stages.append([Vector3(foot.x + out.x * lean, foot.y, foot.z + out.y * lean), face[to]])
		from = to
	return stages

## How far out from the face a ladder from the face's point `from` up to `to` must stand its foot (climb_stages()) for its line to keep
## FACE_CLEAR in front of every point between, `out` the way off the face, level.
static func lean_for(face: PackedVector3Array, from: int, to: int, out: Vector2) -> float:
	var foot: Vector3 = face[from]
	var top: Vector3 = face[to]
	var lean: float = 0.0
	for k: int in range(from + 1, to):
		var p: Vector3 = face[k]
		var f: float = clampf((p.y - foot.y) / maxf(top.y - foot.y, 0.001), 0.0, 0.999)
		# Out-distance of the line foot-top at that point's height, and of the point, from the top (positive: out off the face).
		var line_out: float = Vector2(foot.x - top.x, foot.z - top.z).dot(out) * (1.0 - f)
		var point_out: float = Vector2(p.x - top.x, p.z - top.z).dot(out)
		lean = maxf(lean, (point_out + FACE_CLEAR - line_out) / (1.0 - f))
	return lean

## The climb up the face of the profile from point `first` to `last`: the ladders of climb_stages(), and under the foot of each but
## the lowest a stone ledge on the face, reaching out to the ladder's foot. The ladders into `m`, the rooms' timber (ladder()).
static func climb(st: SurfaceTool, points: PackedVector3Array, first: int, last: int, m: RoomWaysBuilder.Mesher) -> void:
	var stages: Array = climb_stages(points, first, last)
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		ladder(m, foot, top)
		if k > 0:
			# The ledge this ladder stands on: from the face at the joint (the stage below's top) out past its foot.
			var joint: Vector3 = stages[k - 1][1]
			var out := Vector3(foot.x - joint.x, 0.0, foot.z - joint.z)
			var along: Vector3 = out.normalized() if out.length() > 0.01 else Vector3.FORWARD
			var depth: float = out.length() + LEDGE_SIZE.z
			box(st, joint + along * (depth * 0.5 - 0.15) + Vector3.DOWN * (LEDGE_SIZE.y * 0.5), along,
				Vector3(LEDGE_SIZE.x, LEDGE_SIZE.y, depth + 0.3), STONE.darkened(0.08))

## The ladders of stages on the land (GroundWays.land_stages()): each from its foot to its top, a stone ledge on the face under each
## joint, as climb() lays them.
static func climb_on(st: SurfaceTool, stages: Array, m: RoomWaysBuilder.Mesher) -> void:
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		ladder(m, foot, top)
		if k > 0:
			var below: Vector3 = stages[k - 1][0]
			var out := Vector3(below.x - foot.x, 0.0, below.z - foot.z)
			var along: Vector3 = out.normalized() if out.length() > 0.01 else Vector3.FORWARD
			box(st, foot + along * (LEDGE_SIZE.z * 0.5 - 0.15) + Vector3.DOWN * (LEDGE_SIZE.y * 0.5), along,
				Vector3(LEDGE_SIZE.x, LEDGE_SIZE.y, LEDGE_SIZE.z + 0.3), STONE.darkened(0.08))

## The looks of a climb in natural rock (FEAT.103): each of `stages` ([foot, top], as climb_stages() or GroundWays.land_stages() give
## them; the climb's line leans off the face by FACE_CLEAR at the least) climbed by holds, not a timber ladder.
const HOLD_SIZE := Vector3(0.55, 0.26, 0.45)
const HOLD_SPREAD: float = 0.38
const HOLD_INTO: float = 0.05
## A resting ledge every this far up a climb of holds, so its line reads from afar (the first captures: the holds lost on the face).
const HOLD_REST: float = 1.5
const IRON := Color(0.42, 0.3, 0.22)

## Handholds and footholds up each stage: knobs of rock every `every` units up the climb's line, left and right of it in turn and
## pressed into the face; a broad knob, a resting ledge, where two stages meet. Into the rock's own mesh (build()'s "Rock").
static func holds_on(st: SurfaceTool, stages: Array, every: float) -> void:
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		var up: Vector3 = top - foot
		var length: float = up.length()
		if length < 0.2:
			continue
		var axis: Vector3 = up / length
		var level := Vector3(up.x, 0.0, up.z)
		var into: Vector3 = level.normalized() if level.length() > 0.01 else Vector3.FORWARD
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		var yaw: float = atan2(into.x, into.z)
		var count: int = maxi(int(length / every), 1)
		for i: int in range(count):
			var at: Vector3 = foot + axis * ((i + 0.5) * length / count)
			var side: float = (1.0 if i % 2 == 0 else -1.0) * HOLD_SPREAD * lerpf(0.6, 1.3, noise(at, 30.0))
			var size: Vector3 = HOLD_SIZE * lerpf(0.75, 1.35, noise(at, 31.0))
			lump(st, at + across * side + into * HOLD_INTO, size, yaw + (noise(at, 32.0) - 0.5) * 0.8, Color.WHITE * lerpf(0.85, 1.0, noise(at, 33.0)))
		var rests: int = int(length / HOLD_REST)
		for i: int in range(1, rests + 1):
			var at: Vector3 = foot + axis * (i * length / (rests + 1))
			lump(st, at + across * (noise(at, 34.0) - 0.5) * 0.4, Vector3(lerpf(0.9, 1.3, noise(at, 35.0)), 0.22, 0.55), yaw, Color.WHITE * 0.9)
		if k > 0:
			lump(st, foot + into * 0.25 + Vector3.DOWN * 0.12, Vector3(1.1, 0.32, 0.7), yaw, Color.WHITE * 0.85)

## A cleft up each stage (FEAT.103 "crack"): two cheeks of rock standing out of the face either side of the climb's line, and a dark
## slot between them behind the holds (in the plain mesh, its colour its own).
const CRACK_DARK := Color(0.09, 0.08, 0.08)
static func crack_on(rock: SurfaceTool, st: SurfaceTool, stages: Array) -> void:
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		var up: Vector3 = top - foot
		var length: float = up.length()
		if length < 0.4:
			continue
		var level := Vector3(up.x, 0.0, up.z)
		var into: Vector3 = level.normalized() if level.length() > 0.01 else Vector3.FORWARD
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		var yaw: float = atan2(into.x, into.z)
		var pieces: int = maxi(int(length / 1.2), 1)
		for i: int in range(pieces):
			var at: Vector3 = foot.lerp(top, (i + 0.5) / pieces) + into * 0.05
			for sign: float in [-1.0, 1.0]:
				lump(rock, at + across * sign * lerpf(0.55, 0.7, noise(at, 50.0 + sign)), Vector3(0.35, length / pieces * 1.15, 0.6),
					yaw + (noise(at, 52.0 + sign) - 0.5) * 0.3, Color.WHITE * lerpf(0.72, 0.85, noise(at, 54.0 + sign)))
		# The slot: a thin dark slab just behind the line, the height of the stage.
		box(st, foot.lerp(top, 0.5) + into * 0.3, into, Vector3(0.7, length, 0.08), CRACK_DARK)

## Rocks stacked against a low face (FEAT.103 "scramble"): up each stage's line a rock for every rise of about 0.6, each standing out
## of the face as far as the line leans, so a climber's hands and feet find them; into the rock's own mesh.
static func scramble_on(st: SurfaceTool, stages: Array) -> void:
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		var up: Vector3 = top - foot
		var length: float = up.length()
		if length < 0.2:
			continue
		var level := Vector3(up.x, 0.0, up.z)
		var into: Vector3 = level.normalized() if level.length() > 0.01 else Vector3.FORWARD
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		var yaw: float = atan2(into.x, into.z)
		var count: int = maxi(int(ceilf(absf(up.y) / 0.6)), 1)
		for i: int in range(count):
			var at: Vector3 = foot.lerp(top, (i + 0.4) / count)
			var size := Vector3(lerpf(1.2, 1.9, noise(at, 60.0)), lerpf(0.6, 1.0, noise(at, 61.0)), lerpf(0.9, 1.4, noise(at, 62.0)))
			lump(st, at + across * (noise(at, 63.0) - 0.5) * 0.5 + into * 0.15, size, yaw + (noise(at, 64.0) - 0.5) * 1.2,
				Color.WHITE * lerpf(0.78, 0.93, noise(at, 65.0)))

## A rope fixed down the climb: from an iron pin at the top of the whole climb down each stage's line to its foot, a pin at every joint.
## The rope is the rooms' knotted rope (RoomWaysBuilder.Mesher.rope(), into `m`); the iron pins into `st`.
static func rope_on(st: SurfaceTool, stages: Array, m: RoomWaysBuilder.Mesher) -> void:
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		var level := Vector3(top.x - foot.x, 0.0, top.z - foot.z)
		var into: Vector3 = level.normalized() if level.length() > 0.01 else Vector3.FORWARD
		# The rope hangs a hand off the face, sagging a little out between its pins.
		var middle: Vector3 = foot.lerp(top, 0.5) - into * 0.08
		m.rope(top, middle)
		m.rope(middle, foot)
		bar(st, top - into * 0.05, top + into * 0.3, 0.07, IRON)
		bar(st, top + Vector3.UP * 0.08, top + Vector3.DOWN * 0.08, 0.1, IRON)
	if not stages.is_empty():
		var head: Vector3 = stages[stages.size() - 1][1]
		bar(st, head, head + Vector3.UP * 0.55, 0.09, IRON)

## Iron rungs (staples) driven into the rock up each stage's line every RUNG_EVERY * 1.2: a bar across and its two legs into the face.
static func iron_on(st: SurfaceTool, stages: Array) -> void:
	for k: int in range(stages.size()):
		var foot: Vector3 = stages[k][0]
		var top: Vector3 = stages[k][1]
		var up: Vector3 = top - foot
		var length: float = up.length()
		if length < 0.2:
			continue
		var axis: Vector3 = up / length
		var level := Vector3(up.x, 0.0, up.z)
		var into: Vector3 = level.normalized() if level.length() > 0.01 else Vector3.FORWARD
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		var count: int = maxi(int(length / (RUNG_EVERY * 1.2)), 1)
		for i: int in range(1, count + 1):
			var at: Vector3 = foot + axis * (i * length / (count + 1))
			var left: Vector3 = at - across * 0.25
			var right: Vector3 = at + across * 0.25
			bar(st, left, right, 0.06, IRON)
			bar(st, left, left + into * 0.25, 0.06, IRON)
			bar(st, right, right + into * 0.25, 0.06, IRON)

## Rocks laid as steps up the profile (FEAT.103 "boulders"): a lump for each rise of about STEP_RISE * 1.5, its top at the profile's
## height there, wandering left and right of the line and turned a little, sunk into the ground under it. Into the rock's mesh.
static func boulder_steps(st: SurfaceTool, points: PackedVector3Array, width: float) -> void:
	var a: Vector3 = points[0]
	var b: Vector3 = points[points.size() - 1]
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run: float = flat.length()
	if run < 0.3:
		return
	var along := Vector3(flat.x, 0.0, flat.y) / run
	var across: Vector3 = along.cross(Vector3.UP).normalized()
	var yaw: float = atan2(along.x, along.z)
	var count: int = clampi(int(ceilf(absf(b.y - a.y) / (STEP_RISE * 1.25))), 1, 64)
	var depth: float = run / count
	for k: int in range(count):
		var from: float = k * depth
		var to: float = (k + 1) * depth
		var top: float = height_at(points, (from + to) * 0.5)
		var low: float = minf(height_at(points, from), height_at(points, to))
		var body: float = maxf(top - low, 0.1) + SINK
		var middle: Vector3 = a + along * ((from + to) * 0.5)
		var size := Vector3(width * lerpf(0.8, 1.15, noise(middle, 40.0)), body, depth * lerpf(1.3, 1.7, noise(middle, 41.0)))
		middle += across * (noise(middle, 42.0) - 0.5) * width * 0.45
		middle.y = top - body * 0.5
		lump(st, middle, size, yaw + (noise(middle, 43.0) - 0.5) * 0.6, Color.WHITE * lerpf(0.8, 0.95, noise(middle, 44.0)))

## A ladder from `foot` to `top`, standing OVER_TOP past the top: the rooms' one timber ladder (RoomWaysBuilder.Mesher.ladder(),
## WayPalette's wood, ARCH.15), turned across the face it climbs.
static func ladder(m: RoomWaysBuilder.Mesher, foot: Vector3, top: Vector3) -> void:
	var up: Vector3 = top - foot
	if up.length() < 0.2:
		return
	var level := Vector3(up.x, 0.0, up.z)
	var across: Vector3 = (level.normalized().cross(Vector3.UP) if level.length() > 0.01 else Vector3.RIGHT).normalized()
	m.ladder(foot, top, RAIL_APART, OVER_TOP, across)

## A box of `size` (width across, height, depth along) at `centre`, its depth along `along` (level).
static func box(st: SurfaceTool, centre: Vector3, along: Vector3, size: Vector3, colour: Color, faceted: bool = false) -> void:
	var z: Vector3 = along.normalized() * (size.z * 0.5)
	var x: Vector3 = Vector3(z.z, 0.0, -z.x).normalized() * (size.x * 0.5)
	var y: Vector3 = Vector3.UP * (size.y * 0.5)
	quads(st, centre, x, y, z, colour, faceted)

## A square bar from `a` to `b`, `thick` across.
static func bar(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, colour: Color) -> void:
	var axis: Vector3 = b - a
	if axis.length() < 0.001:
		return
	var z: Vector3 = axis * 0.5
	var side: Vector3 = axis.cross(Vector3.UP)
	if side.length() < 0.001:
		side = axis.cross(Vector3.RIGHT)
	var x: Vector3 = side.normalized() * (thick * 0.5)
	var y: Vector3 = x.cross(axis).normalized() * (thick * 0.5)
	quads(st, (a + b) * 0.5, x, y, z, colour)

## The six faces of the box at `c` with half axes x, y, z.
static func quads(st: SurfaceTool, c: Vector3, x: Vector3, y: Vector3, z: Vector3, colour: Color, faceted: bool = false) -> void:
	var corners: Array[Vector3] = []
	for k: int in range(8):
		corners.append(c + x * (1.0 if k & 1 else -1.0) + y * (1.0 if k & 2 else -1.0) + z * (1.0 if k & 4 else -1.0))
	var faces: Array = [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	if faceted:
		for f: Array in faces:
			var away: Vector3 = (corners[f[0]] + corners[f[2]]) * 0.5 - c
			facet(st, corners[f[0]], corners[f[1]], corners[f[2]], away, colour)
			facet(st, corners[f[0]], corners[f[2]], corners[f[3]], away, colour)
		return
	st.set_color(colour)
	for f: Array in faces:
		var p0: Vector3 = corners[f[0]]
		var p1: Vector3 = corners[f[1]]
		var p2: Vector3 = corners[f[2]]
		var p3: Vector3 = corners[f[3]]
		# Outward: wound so the face's normal points away from the centre.
		var normal: Vector3 = (p1 - p0).cross(p2 - p0)
		if normal.dot((p0 + p2) * 0.5 - c) > 0.0:
			for p: Vector3 in [p0, p2, p1, p0, p3, p2]:
				st.add_vertex(p)
		else:
			for p: Vector3 in [p0, p1, p2, p0, p2, p3]:
				st.add_vertex(p)

## How far a laid stair model's foot is sunk into the ground under it, and how wide a hand's model is laid at most (under the
## room's 16, with ground either side: the marble stair's 9 before part E, RoomWaysBuilder.ledge_stair() then).
const MODEL_BED: float = 0.25

## The stair model that draws the way over the ground of `anchor` (the room's way `direction`, GroundWays.anchor_for()), "" for the
## plain pieces: a hand's model (GroundWays' "model" piece, the marble stair of Moria's east gate), else for steps whose way the
## room's words or a hand call stairs, a kit flight as the room's own way would have had (RoomWaysBuilder.pick_model(): the
## flights of its material and terrain that fit the way's grade, those its words name first; none where a hand said "built").
static func stair_model(view: MapRoomView, direction: String, anchor: Dictionary) -> String:
	var way: Dictionary = anchor.get("ground_way", {})
	if str(way.get("piece", "")) == "model":
		return str(way.get("model", ""))
	if str(way.get("piece", "")) != "steps" or str(anchor.get("way_kind", "")) != "stairs" or not NatureKit.available():
		return ""
	if view._catalogue == null or not view._catalogue.rooms.has(view.id):
		return ""
	var said: String = RoomWaysBuilder.hand_model(view, direction)
	if said == "built":
		return ""
	var material: String = str(anchor.get("way_material", ""))   # the record's (RoomWays.material_for(), once, in the bake)
	var pieces: Array[String] = RoomWaysBuilder.model_pieces(view, "stairs", material, said)
	if pieces.is_empty():
		return ""
	var words: String = RoomWords.joined(view._catalogue, view.id)
	return RoomWaysBuilder.pick_model(pieces, "stairs", absf(float(way["rise"])), Vector2(WayShape.width(), float(way["run"])), words,
		"%s|%s" % [view.id, direction])

static func laid_stair(view: MapRoomView, parent: Node3D, points: PackedVector3Array, piece: String, hand: bool) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null or points.size() < 2:
		return null
	var first: Vector3 = points[0]
	var last: Vector3 = points[points.size() - 1]
	var foot: Vector3 = first if first.y <= last.y else last
	var head: Vector3 = last if foot == first else first
	var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	var run: float = along.length()
	if run < 0.5:
		return null
	var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
	var node := Node3D.new()
	node.name = "GroundWay"
	node.set_meta("piece", "model")
	node.set_meta("model", piece)
	parent.add_child(node)
	var holder := Node3D.new()
	holder.name = "GroundStair"
	node.add_child(holder)
	var spot: Placement.Spot = Placement.spot(Placement.under_ground(view, holder), Vector2(foot.x, foot.z), -MODEL_BED)
	Placement.place(holder, spot, Placement.Footing.SLOPE)
	if not holder.has_meta(Placement.META):
		var hung: Placement.Spot = Placement.spot(Callable(), Vector2(foot.x, foot.z), -MODEL_BED)
		hung.level = foot.y
		Placement.place(holder, hung, Placement.Footing.HANG)
	var rise: float = head.y - holder.position.y
	var across: float = float(way.get("across", NatureKit.width_of(piece)))
	var model_run: float = float(way.get("run", 1.0))
	var width: float = minf(run * across / model_run, WayShape.model_widest()) if hand else WayShape.width()
	var along_x: bool = str(way.get("run_axis", "z")) == "x"
	var toward: float = float(way.get("rise_toward", 1.0))
	var turn: float = (-90.0 if toward > 0.0 else 90.0) if along_x else (0.0 if toward > 0.0 else 180.0)
	var basis: Basis = Basis(Vector3.UP, atan2(along.x, along.z)) \
		* Basis.from_scale(Vector3(width / across, maxf(rise, 0.1) / NatureKit.height_of(piece), run / model_run)) \
		* Basis(Vector3.UP, deg_to_rad(turn))
	var box: AABB = Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()
	var middle := Vector3(along.x * 0.5, 0.0, along.z * 0.5)
	var stair := MeshInstance3D.new()
	stair.name = "StairModel"
	stair.mesh = mesh
	stair.transform = Transform3D(basis, Vector3(middle.x - box.get_center().x, -box.position.y, middle.z - box.get_center().z))
	holder.add_child(stair)
	return node
