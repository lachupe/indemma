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
## that frame (GroundWays.local_profile()), `piece` and `faces` (the faces a ladder climbs, GroundWays.faces_of()) as GroundWays.plan()
## gives them; `course` a ledge's lanes in the same frame (GroundLedges.ledge_course()).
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
	if PlaceFloor.terrain_of(catalogue, id) in ["CITY", "INDOORS"]:
		return false
	return not catalogue.layout.family_of(catalogue.layout.space_of(id)) in RoomWays.BUILT_SPACES

## The looks of the ways over the ground the map draws (FEAT.103; tools/ways_census.gd --looks, tests/way_looks_smoke.gd): one row
## per pair drawn, {"pair", "area", "mountain" (either end MOUNTAINS or HILLS), "piece", "look" (as drawn: drawn_look()), "look_by",
## "planned" (GroundWays.look_of()'s)}. `cache` as RoomLayout.placed_ways() takes it.
static func looks(catalogue: MapCatalogue, overlay: MapOverlay, cache: Dictionary = {}) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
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
				mountain = mountain or (catalogue.rooms.has(end) and PlaceFloor.terrain_of(catalogue, end) in ["MOUNTAINS", "HILLS"])
			rows.append({"pair": "%s|%s" % [lo, hi], "area": catalogue.field(id, "area", ""), "mountain": mountain, "piece": piece,
				"look": drawn_look(piece, str(way.get("look", "")), natural_room(catalogue, id), str(way.get("look_by", ""))), "look_by": str(way.get("look_by", "")),
				"planned": str(way.get("look", ""))})
	return rows

## `stages`: a ladder's stages on the land (GroundWays.land_stages(), in the same frame); where given, the climb is them.
## `look`: how the piece is drawn (GroundWays.look_of(), FEAT.103): a climb's "holds", "rope" or "iron" and the steps' "boulders" in
## natural rock (a `rock` given); anything else, and any look in a built place, as before (a timber ladder, plain treads), but a rope
## or iron rungs `look_by` the words or a hand (drawn_look()).
## `tint`: the region's wash of the room that draws it (MapRoomView.kit_tint), on its timber as on a room's way (WayBuilder.timber()).
## Its timber -- a ladder, a rope ladder, a rope -- is the rooms' own (RoomWaysBuilder.Mesher, WayPalette): one look of each
## whichever planner made the way (ARCH.15).
static func build(parent: Node3D, points: PackedVector3Array, piece: String, faces: Array, width: float = GroundWays.WIDTH,
		course: PackedVector3Array = PackedVector3Array(), rock: Material = null, stages: Array = [], look: String = "",
		look_by: String = "", tint: Color = Color.WHITE) -> Node3D:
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
	# The timber of a ladder, a rope and its iron: a surface of its own, drawn as timber (WayMaterial.TIMBER).
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The ladders, rope ladders and ropes: the rooms' own (WayBuilder), in a timber surface of their own.
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var rough := SurfaceTool.new()
	rough.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roughed: bool = false
	match piece:
		"path":
			stones(st, points, 0, points.size() - 1)
		"steps":
			# In a natural room (a `rock` given) the treads are cut in the face's rock, not laid in timber-toned stone; or rocks laid as steps.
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
							ledge(rough, course)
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
							# A ledge's foot and head are the mountain's own: scree and stones, no laid treads.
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
			# A rope ladder off a deck's edge: the rooms' rope ladder (RoomWaysBuilder.Mesher.rope_ladder()).
			m.rope_ladder(high, Vector3(high.x, low.y, high.z))
	# What the stone of the way is drawn in (WayMaterial, FIX.272): in natural rock the face's rock, so that a path's stones and a
	# ledge's slab are the rock round them and not pale slabs laid on it; in a built place laid stone.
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
			rock_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(rock_view)
	for part: Array in [[st, "Piece", stone], [wood, "Timber", WayMaterial.plain(tint, WayMaterial.TIMBER)]]:
		var builder: SurfaceTool = part[0]
		builder.generate_normals()
		var mesh: ArrayMesh = GpuReadback.made(builder)
		if builder == wood and m.timber_used:
			# The rooms' ladders and ropes as a surface of the same timber (their own normals, not smoothed with the pins').
			GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(GpuReadback.made(m.timber), 0))
		if mesh.get_surface_count() == 0:
			continue
		if builder == st and rock is ShaderMaterial:
			mesh = as_rock(mesh)
		var view := MeshInstance3D.new()
		view.name = str(part[1])
		view.mesh = mesh
		view.material_override = part[2]
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	rock_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return rock_mesh

## A way down's mouth in the land: a flat dark opening of MOUTH_RADIUS at `centre` (the ground's height there) ringed with
## stones standing on it, their feet sunk to meet the slope round (a pit's wall rises many units within a stride). Named "Mouth".
const MOUTH_RADIUS: float = 1.1
static func mouth(parent: Node3D, centre: Vector3, dark: bool = true) -> Node3D:
	var node := Node3D.new()
	node.name = "Mouth"
	parent.add_child(node)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = 10
	for k: int in range(count):
		var angle: float = TAU * k / count
		var at := Vector3(centre.x + cos(angle) * (MOUTH_RADIUS + 0.25), centre.y - 0.35, centre.z + sin(angle) * (MOUTH_RADIUS + 0.25))
		box(st, at, Vector3(-sin(angle), 0.0, cos(angle)), Vector3(0.55, 1.1, 0.7), STONE.darkened(0.08 * (k % 3)))
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The opening's dark (OpeningDark.fan(), FIX.715): the fan's rim in its vertex colour, 0 at the middle, 1 round the edge.
	var middle := Vector3(centre.x, centre.y + 0.12, centre.z)
	for k: int in range(count):
		var a0: float = TAU * k / count
		var a1: float = TAU * (k + 1) / count
		for p: Vector3 in [middle, Vector3(centre.x + cos(a0) * MOUTH_RADIUS, middle.y, centre.z + sin(a0) * MOUTH_RADIUS),
				Vector3(centre.x + cos(a1) * MOUTH_RADIUS, middle.y, centre.z + sin(a1) * MOUTH_RADIUS)]:
			shade.set_color(Color.BLACK if p == middle else Color.WHITE)
			shade.add_vertex(p)
		# And the other way round, so that it shows from above whichever way the winding reads.
		for p: Vector3 in [middle, Vector3(centre.x + cos(a1) * MOUTH_RADIUS, middle.y, centre.z + sin(a1) * MOUTH_RADIUS),
				Vector3(centre.x + cos(a0) * MOUTH_RADIUS, middle.y, centre.z + sin(a0) * MOUTH_RADIUS)]:
			shade.set_color(Color.BLACK if p == middle else Color.WHITE)
			shade.add_vertex(p)
	for builder: SurfaceTool in ([st, shade] if dark else [st]):
		builder.generate_normals()
		var view := MeshInstance3D.new()
		view.name = "Stones" if builder == st else "Dark"
		view.mesh = builder.commit()
		view.material_override = WayMaterial.plain(Color.WHITE, WayMaterial.STONE) if builder == st else OpeningDark.fan(STONE)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(view)
	return node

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

## A ledge's lanes (GroundLedges.ledge_course()) cut in the rock of the face it climbs, as the R.3 ledge was before 163de5b9c (review
## 2026-10-18 round 4: "The ledges still look greyish and not as rocky as they used to look"): at each point of the course a section of
## eleven points (ledge_cut()) -- from the outer foot of the rock below the lane up its battered outer side to a low lip, across the tread
## worn into the rock, up the inner cheek where the face stands back over the lane (the notch), and on into the land -- each broken a
## little off its place; between two sections the rock in facets cut now one way and now the other, each with a shade of its own and
## lit by a normal that leans up toward the sun (RoomWaysBuilder.lit_normal()), as the face's own rock is; the tread in the worn rock's
## tone (RoomWaysBuilder.WORN). Blocks of rock stand along the lip here and there. Everything wanders by the distance along the course,
## never by place, so the ledge is the same in every frame it is drawn in.
const LEDGE_TREAD := Vector2(0.5, 0.75)
const LEDGE_HALF: float = 1.7
const LEDGE_CHEEK := Vector2(0.12, 0.3)
const LEDGE_NOTCH := Vector2(0.55, 1.1)
## How far along the course a block of rock stands on the lip, about.
const LEDGE_BLOCK_EVERY: float = 3.0

## The course's points with what a section is cut from (ledge()): each [inner, point, along, out] -- the point LEDGE_INTO into the face
## at the tread's height (where the shelf meets the land, which the census measures against at()), the course's point, the distance
## along the course, and the way off the face. Pure.
static func ledge_sections(course: PackedVector3Array) -> Array:
	var sections: Array = []
	if course.size() < 4:
		return sections
	var foot: Vector3 = course[0]
	var top: Vector3 = course[course.size() - 1]
	var out := Vector3(foot.x - top.x, 0.0, foot.z - top.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var along: float = 0.0
	for i: int in range(1, course.size() - 1):
		var p: Vector3 = course[i]
		if i > 1:
			along += Vector2(p.x - course[i - 1].x, p.z - course[i - 1].z).length()
		sections.append([p - out * GroundLedges.LEDGE_INTO, p, along, out])
	return sections

## The eleven points of a ledge's section at course point `p` (ledge()), outer foot first.
static func ledge_cut(p: Vector3, out: Vector3, along: float) -> Array[Vector3]:
	var tread: float = lerpf(LEDGE_TREAD.x, LEDGE_TREAD.y, smooth(along, 1.0))
	var cheek: float = lerpf(LEDGE_CHEEK.x, LEDGE_CHEEK.y, smooth(along, 2.0))
	var notch: float = lerpf(LEDGE_NOTCH.x, LEDGE_NOTCH.y, smooth(along, 3.0))
	var shape: Array = [
		[LEDGE_HALF + 0.35, -1.4], [LEDGE_HALF * 0.85, cheek * 0.5 - 0.5], [tread + 0.35, cheek], [tread, 0.0], [tread * 0.5, -0.03],
		[0.0, -0.05], [-tread * 0.5, -0.03], [-tread, 0.0], [-(tread + 0.3), notch], [-GroundLedges.LEDGE_INTO, notch * 0.85],
		[-(GroundLedges.LEDGE_INTO + 0.7), -0.9]]
	var points: Array[Vector3] = []
	for k: int in range(shape.size()):
		# Broken off its place: more on the rock's sides than on the tread, most on the outer face under the lip.
		var rough: float = 0.06 if k >= 3 and k <= 7 else (0.28 if k <= 1 else 0.18)
		var x: float = float(shape[k][0]) + (hashed(along * 7.3 + k, 31.0) - 0.5) * 2.0 * rough
		var y: float = float(shape[k][1]) + (hashed(along * 5.1 + k, 37.0) - 0.5) * 2.0 * rough
		points.append(p + out * x + Vector3.UP * y)
	return points

static func ledge(st: SurfaceTool, course: PackedVector3Array) -> void:
	var sections: Array = ledge_sections(course)
	if sections.size() < 2:
		return
	var cuts: Array = []
	for section: Array in sections:
		cuts.append(ledge_cut(section[1], section[3], float(section[2])))
	var out: Vector3 = sections[0][3]
	# The way each strip of the section faces, outer foot to inner foot: out and down, out, the lip's back, the tread four times, the notch's
	# foot, the cheek's top, the land.
	var towards: Array[Vector3] = [out + Vector3.DOWN * 0.3, out + Vector3.UP * 0.4, Vector3.UP - out * 0.6, Vector3.UP, Vector3.UP,
		Vector3.UP, Vector3.UP, out + Vector3.UP * 0.3, Vector3.UP, Vector3.UP - out * 0.3]
	for i: int in range(cuts.size() - 1):
		var a: Array[Vector3] = cuts[i]
		var b: Array[Vector3] = cuts[i + 1]
		var along: float = float(sections[i][2])
		for k: int in range(10):
			var walked: bool = k >= 3 and k <= 6
			# A shade of its own, but in the rock's strata (by the height, slowly along the course) more than by the facet, and only a
			# little warmer or cooler: the facets broke into a checkerboard of brown and blue-grey squares (round 4's captures, E25).
			var strata: float = smooth((a[k].y + b[k].y) * 0.5 * 1.7 + along * 0.15, 50.0)
			var shade: float = lerpf(0.68, 1.0, strata * 0.6 + hashed(along * 3.7 + k, 41.0) * 0.4)
			var warm: float = (smooth(along * 0.4, 47.0) - 0.5) * 0.05
			var colour: Color = (RoomWaysBuilder.WORN if walked else Color.WHITE) * shade
			colour = Color(colour.r * (1.0 + warm), colour.g, colour.b * (1.0 - warm), 1.0)
			# Cut now one way and now the other, so that the facets do not line up.
			if hashed(along * 2.9 + k, 43.0) < 0.5:
				facet(st, a[k], a[k + 1], b[k + 1], towards[k], colour)
				facet(st, a[k], b[k + 1], b[k], towards[k], colour)
			else:
				facet(st, a[k], a[k + 1], b[k], towards[k], colour)
				facet(st, a[k + 1], b[k + 1], b[k], towards[k], colour)
	# The two ends closed, so that no edge of the rock shows hollow.
	for end: int in [0, cuts.size() - 1]:
		var cap: Array[Vector3] = cuts[end]
		var inward: Vector3 = (sections[1][1] as Vector3) - (sections[0][1] as Vector3) if end == 0 \
			else (sections[end - 1][1] as Vector3) - (sections[end][1] as Vector3)
		var centre := Vector3.ZERO
		for point: Vector3 in cap:
			centre += point / cap.size()
		for k: int in range(cap.size() - 1):
			facet(st, centre, cap[k], cap[k + 1], -inward, Color.WHITE * 0.9)
	# Blocks of rock on the lip, here and there, none like the next.
	var next_at: float = LEDGE_BLOCK_EVERY * (0.3 + 0.7 * smooth(0.0, 6.0))
	for i: int in range(cuts.size()):
		var along: float = float(sections[i][2])
		if along < next_at:
			continue
		next_at = along + LEDGE_BLOCK_EVERY * (0.6 + 0.8 * smooth(along, 7.0))
		var lip: Vector3 = (cuts[i] as Array[Vector3])[2]
		var size := Vector3(lerpf(0.35, 0.75, smooth(along, 8.0)), lerpf(0.3, 0.6, smooth(along, 9.0)), lerpf(0.4, 0.9, smooth(along, 10.0)))
		lump(st, lip + Vector3.UP * size.y * 0.2, size, smooth(along, 11.0) * TAU, Color.WHITE * lerpf(0.82, 0.95, smooth(along, 12.0)))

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
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length() < 0.000001:
		return
	# Godot's front faces wind clockwise: the cross product of the order laid points away from the front.
	if normal.dot(toward) > 0.0:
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
			var at: Vector3 = a.lerp(b, t) + across * (noise(a, 12.0 + k) - 0.5) * GroundWays.WIDTH
			var size := Vector3(lerpf(0.3, 0.8, noise(at, 14.0)), lerpf(0.15, 0.4, noise(at, 15.0)), lerpf(0.3, 0.75, noise(at, 16.0)))
			lump(st, at + Vector3.DOWN * size.y * 0.2, size, noise(at, 17.0) * TAU, Color.WHITE * lerpf(0.8, 0.95, noise(at, 18.0)))

## A number in [0, 1) from a point and a salt: the same for the same point, seeded, no two neighbours alike.
static func noise(p: Vector3, salt: float) -> float:
	var h: float = sin(p.x * 12.9898 + p.z * 78.233 + p.y * 37.719 + salt * 19.19) * 43758.5453
	return h - floorf(h)

## A lump of rock: a box of `size` turned `yaw`, each corner pulled in or out a little, so that no two are alike; in facets (facet()).
static func lump(st: SurfaceTool, centre: Vector3, size: Vector3, yaw: float, colour: Color) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var corners: Array[Vector3] = []
	for k: int in range(8):
		var local := Vector3((1.0 if k & 1 else -1.0) * size.x, (1.0 if k & 2 else -1.0) * size.y, (1.0 if k & 4 else -1.0) * size.z) * 0.5
		var pull: float = lerpf(0.65, 1.1, noise(centre + local, 20.0 + k))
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

## How a ladder way's profile is drawn, foot to top in profile order (review 2026-10-18 E13, 7854 Misty Mountains: "a slab ledge, a
## short ladder piece, another slab, with bare face between"): each face of `faces` climbed ("climb"), and every stretch between
## walked, as treads where any of it is steeper than GroundWays.PATH_GRADE ("steps"), as stones otherwise ("stones"). Each part
## [kind, first, last] (profile indices); the parts meet end to end and cover the whole profile, so no face is left bare.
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

## "steps" where a stretch of the profile from `first` to `last` is steeper anywhere than GroundWays.PATH_GRADE, else "stones".
static func walk_kind(points: PackedVector3Array, first: int, last: int) -> String:
	for i: int in range(first, last):
		var run: float = Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).length()
		if absf(points[i + 1].y - points[i].y) > GroundWays.PATH_GRADE * maxf(run, 0.05):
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
const MODEL_WIDEST: float = GroundWays.MODEL_WIDEST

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
	var material: String = str(anchor.get("way_material", RoomWays.material_for("stairs", "", [view.terrain])))
	var pieces: Array[String] = RoomWaysBuilder.model_pieces(view, "stairs", material, said)
	if pieces.is_empty():
		return ""
	var words: String = RoomWords.joined(view._catalogue, view.id)
	return RoomWaysBuilder.pick_model(pieces, "stairs", absf(float(way["rise"])), Vector2(GroundWays.WIDTH, float(way["run"])), words,
		"%s|%s" % [view.id, direction])

## The stair model `piece` laid on the way's profile `points` (the drawing room's Ground frame, GroundWays.local_profile()) as
## children of `parent`: from the lower end, standing on the ground there (Placement, SLOPE, sunk MODEL_BED), up to the upper
## end's floor; as long as the way, as wide as GroundWays.WIDTH, or for a hand's model (`hand`) as wide as its own
## proportions make it up to MODEL_WIDEST. The node "GroundWay" (meta "piece" "model", "model" the piece) holds
## "GroundStair" (the foot) and its "StairModel"; null where the piece has no mesh or the way no length.
static func laid_stair(view: MapRoomView, parent: Node3D, points: PackedVector3Array, piece: String, hand: bool) -> Node3D:
	var mesh: Mesh = NatureKit.mesh(piece)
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
	var width: float = minf(run * across / model_run, MODEL_WIDEST) if hand else GroundWays.WIDTH
	var along_x: bool = str(way.get("run_axis", "z")) == "x"
	var toward: float = float(way.get("rise_toward", 1.0))
	# Basis(UP, φ) takes +X to (cos φ, 0, -sin φ): -90° brings +X to +Z, 90° brings -X there, 180° turns -Z to +Z: the model rising
	# along +Z, then +Z turned to the way's line, foot to head.
	var turn: float = (-90.0 if toward > 0.0 else 90.0) if along_x else (0.0 if toward > 0.0 else 180.0)
	var basis: Basis = Basis(Vector3.UP, atan2(along.x, along.z)) \
		* Basis.from_scale(Vector3(width / across, maxf(rise, 0.1) / NatureKit.height_of(piece), run / model_run)) \
		* Basis(Vector3.UP, deg_to_rad(turn))
	var box: AABB = Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()
	# Its box's foot side at the foot, its middle on the way's line, its base on the holder.
	var middle := Vector3(along.x * 0.5, 0.0, along.z * 0.5)
	var stair := MeshInstance3D.new()
	stair.name = "StairModel"
	stair.mesh = mesh
	stair.transform = Transform3D(basis, Vector3(middle.x - box.get_center().x, -box.position.y, middle.z - box.get_center().z))
	holder.add_child(stair)
	return node
