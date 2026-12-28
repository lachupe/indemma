class_name Smial
extends RefCounted

# A hobbit-hole: a house dug into a hill, which from outside is the hill -- turf running down to the
# ground on every side but its front -- and a front of fieldstone with a round door in a ring of stone,
# a brass knob in its middle, round windows either side, a doorstep, a little garden at its foot, and a
# chimney pot standing out of the grass above.
#
# Built two ways. MapRoof covers the rooms of a Shire house drawn in place -- in the world or as a
# miniature -- with it instead of a pitched roof: the hill over the building's cells, its banks over the
# outer faces of the walls, its front on the side the house is entered by, and its other ways out left
# open, the turf stopping over their walls with a course of fieldstone under it (MapRoof.build_turf()). And
# PortalIcon builds it whole on a footprint, for a house drawn as its model, where none of the Shire's hobbit-hole
# models fits instead (SmialModel, which says why the rooms drawn in place keep the hill). Either way it is part of
# the lid, so it fades and lifts off with it, and the rooms inside are what is seen from within.
#
# Everything is made here, from the map position and the building's seed, so a hole keeps its door's
# colour and its chimney's place in every build. The one piece fetched is the round window, Quaternius's
# (CC0, from Poly Pizza; data/asset-provenance.json); without it the window is a ring and a cross made
# here too.
#
# Asked for: "Shire needs love. We need models for their round doors and hillside houses."

const EDGE_HEIGHT: float = 4.75
const TOP_HEIGHT: float = 6.4
const RISE: float = 4.5
## How far out from the side of a cell the outer face of its wall stands, which the hill keeps level
## over before its bank runs down; how far out the face with the door stands, and how high it stands:
## lower than the walls, the grass sloping up from it to them, so the turf comes down over the door as a
## hill's does, and from before the door the hill is seen over it.
const WALL_OUT: float = 0.9
const WALL_FACE: float = 0.54
const FACE_OUT: float = 1.9
const FACE_TOP: float = 3.3
const EAVES_LOW: float = 4.05
## How far out the grass before the face stays at the walls' height before it slopes down to the face:
## over the arch of the house's own door, which stands out from its wall.
const APRON_LEVEL: float = 1.0
## How finely the hill is made, in room units between its points.
const STEP: float = 0.8
## The round door: its radius and how high its middle stands; the stone ring round it.
const DOOR_RADIUS: float = 1.15
const DOOR_MIDDLE: float = 1.3
const RING_OUTER: float = 1.55
## What a round door is painted: moss green most of all, as Bag End's was, then blue, ochre and a
## dull red, all muted.
const DOOR_PAINTS: Array[Color] = [Color(0.25, 0.37, 0.22), Color(0.25, 0.37, 0.22), Color(0.21, 0.29, 0.37),
	Color(0.6, 0.49, 0.22), Color(0.46, 0.21, 0.16)]
const BRASS := Color(0.74, 0.61, 0.3)
const FIELDSTONE := Color(0.52, 0.49, 0.44)
const RING_STONE := Color(0.6, 0.58, 0.53)
## The grass of the hill, where nobody says: a field's (Vocab.ground_colour("FIELD")). MapRoof passes the ground
## colour of the room the hole opens onto, so the hill is the same grass as the field before it.
const TURF := Color("666b5a")
## What the grass is multiplied by where the bank is steep and the earth shows through.
const BARE := Color(0.86, 0.78, 0.64)

# Words that put a building in a hill: a hole, a smial, a burrow, a round door or window, dug into a
# bank or the hillside, earthen.
# (the list: data/vocab/room_words.json, "smial.HOLE_WORDS")
# Words that make it a building of timber, stone or brick however it stands in the Shire: a farmhouse,
# a mill or a barn, an inn or a pub (a bar, beer: The Green Dragon never calls itself an inn), a shop,
# a hall, a tower, a smithy; a shed or a store room (17240 Fish Farm, "a small shed has been built on the River itself",
# "some sort of storage shed": a hill was drawn over the river, FIX.596).
# (the list: data/vocab/room_words.json, "smial.HOUSE_WORDS")

# Words in a room's name that make it a hobbit's home wherever it stands (is_home()): a hobbit hole, a smial. Not a
# burrow, which outside the Shire is a troll's or an animal's, nor a hole.
# (the list: data/vocab/room_words.json, "smial.HOME_WORDS")



# -- The hill ---------------------------------------------------------------------------------------

## The parts of a smial over `pieces`, each {"rect": Rect2 in the model's own x and z (north -z),
## "sides": what lies across its sides, west, north, east, south -- "join" another piece, "front" the face
## the door is in, "bank" the hill running down to the ground -- "banks": how far each bank runs out},
## with the door at `door_at` on the ground of the front face, facing `door_out`, and `level` the floor's
## height. Returns [mesh, material, label] for each part, every transform baked in, so the caller adds
## each as one piece that fades with the rest: the turf, the front, the stonework, the door, its knob,
## the windows and the garden.
static func build(pieces: Array[Dictionary], door_at: Vector3, door_out: Vector3, look: Dictionary, seed: String,
		level: float = 0.0) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("smial:" + seed).hash()
	var edges: Array[Dictionary] = exterior_edges(pieces)
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.4)
	var parts: Array[Array] = []
	var turf: Color = look.get("turf", TURF)
	parts.append([hill_mesh(pieces, edges, level), turf_material(turf), "Turf"])
	var front := front_mesh(pieces, edges, level, false)
	if front != null:
		parts.append([front, Palette.shade(null, tint * FIELDSTONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Front"])
	# The front's shoulders across the banks are the hill's: they go with it while the character is inside (MapRoof.take_off(); MAPEDIT.808's
	# shots: "a tall thin black sheet, longer than the room, outside the north wall by the round green door").
	var shoulders := front_mesh(pieces, edges, level, true)
	if shoulders != null:
		parts.append([shoulders, Palette.shade(null, tint * FIELDSTONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Shoulders"])
	var eaves := eaves_mesh(pieces, edges, level)
	if eaves != null:
		parts.append([eaves, Palette.shade(null, tint * FIELDSTONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Eaves"])
	var turn := Basis.looking_at(-door_out.normalized(), Vector3.UP)
	var door := Transform3D(turn, door_at + Vector3.UP * level)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := ShapeLibrary.make_torus(DOOR_RADIUS - 0.05, RING_OUTER, 20, 6)
	GpuReadback.append(stone, ring, 0, door * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, DOOR_MIDDLE, 0.02)))
	var step := ShapeLibrary.make_box(Vector3(2.2, 0.22, 0.9))
	GpuReadback.append(stone, step, 0, door * Transform3D(Basis(), Vector3(0.0, 0.11, 0.55)))
	append_chimney(stone, pieces, edges, rng, level)
	stone.generate_normals()
	parts.append([GpuReadback.made(stone), Palette.shade(null, tint * RING_STONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Stonework"])
	# The door: a disc of planks, the planks' joints a shade darker, and the knob in its very middle.
	var paint: Color = DOOR_PAINTS[rng.randi() % DOOR_PAINTS.size()]
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var disc := ShapeLibrary.make_cylinder(DOOR_RADIUS, DOOR_RADIUS, 0.14, 28)
	GpuReadback.append(leaf, disc, 0, door * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, DOOR_MIDDLE, 0.0)))
	for x: float in [-0.72, -0.36, 0.0, 0.36, 0.72]:
		var joint := ShapeLibrary.make_box(Vector3(0.035, 2.0 * sqrt(maxf(DOOR_RADIUS * DOOR_RADIUS - x * x, 0.0)) - 0.08, 0.02))
		GpuReadback.append(leaf, joint, 0, door * Transform3D(Basis(), Vector3(x, DOOR_MIDDLE, 0.08)))
	leaf.generate_normals()
	parts.append([GpuReadback.made(leaf), Palette.shade(null, paint, 1.0, 0.0, Palette.DETAIL_NONE), "Door"])
	var knob_mesh := ShapeLibrary.make_sphere(0.1, 0.2, 10, 5)
	var knob := SurfaceTool.new()
	knob.begin(Mesh.PRIMITIVE_TRIANGLES)
	GpuReadback.append(knob, knob_mesh, 0, door * Transform3D(Basis(), Vector3(0.0, DOOR_MIDDLE, 0.12)))
	parts.append([GpuReadback.made(knob), Palette.shade(null, BRASS, 1.0, 0.0, Palette.DETAIL_NONE), "Knob"])
	var windows: Mesh = windows_mesh(door, face_reach(pieces, edges, door_at, door_out))
	if windows != null:
		parts.append([windows, Palette.shade(null, tint.lerp(Color.WHITE, 0.3), 1.0, 0.0, Palette.DETAIL_NONE), "Windows"])
	parts.append([garden_mesh(door, rng), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Garden"])
	return parts

## Every side of a piece that another piece does not join: its ends, the way out of the hill across it,
## what it is ("bank", "front", or "open" for a way out of the house other than its front) and how far
## its bank runs out.
static func exterior_edges(pieces: Array[Dictionary]) -> Array[Dictionary]:
	var edges: Array[Dictionary] = []
	for piece: Dictionary in pieces:
		var rect: Rect2 = piece["rect"]
		var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		# west: SW->NW, north: NW->NE, east: NE->SE, south: SE->SW, as the sides are numbered.
		var ends: Array[Array] = [[corners[3], corners[0]], [corners[0], corners[1]], [corners[1], corners[2]], [corners[2], corners[3]]]
		var outs: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
		for side: int in range(4):
			var kind: String = str((piece["sides"] as Array)[side])
			if kind == "join":
				continue
			edges.append({"a": ends[side][0], "b": ends[side][1], "out": outs[side], "kind": kind,
				"bank": float((piece.get("banks", [3.0, 3.0, 3.0, 3.0]) as Array)[side])})
	return edges

static func segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var along: Vector2 = b - a
	var t: float = clampf((p - a).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + along * t)

static func rect_distance(p: Vector2, rect: Rect2) -> float:
	var dx: float = maxf(maxf(rect.position.x - p.x, 0.0), p.x - rect.end.x)
	var dz: float = maxf(maxf(rect.position.y - p.y, 0.0), p.y - rect.end.y)
	return Vector2(dx, dz).length()

## The nearest exterior edge to `p`, and how far inside the hill `p` is: positive inside the pieces,
## negative outside them. [distance, edge].
static func nearest(p: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary]) -> Array:
	var inside: bool = false
	var outside: float = INF
	for piece: Dictionary in pieces:
		var rect: Rect2 = piece["rect"]
		if rect.has_point(p):
			inside = true
		outside = minf(outside, rect_distance(p, rect))
	var best: float = INF
	var edge: Dictionary = {}
	for candidate: Dictionary in edges:
		var d: float = segment_distance(p, candidate["a"], candidate["b"])
		if d < best:
			best = d
			edge = candidate
	return [best if inside else -outside, edge]

## How high the hill stands at `p`, over the floor: rising from its edge over the walls to its crown
## within RISE, level over the outer faces of the walls, and down its banks to the ground beyond; before
## the face with the door, sloping down from the walls to the face's top. A little unevenness in the
## grass on top.
static func height_at(p: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary]) -> float:
	var found: Array = nearest(p, pieces, edges)
	var d: float = float(found[0])
	var edge: Dictionary = found[1]
	if d >= 0.0:
		var crown: float = EDGE_HEIGHT + (TOP_HEIGHT - EDGE_HEIGHT) * sin(minf(d / RISE, 1.0) * PI * 0.5)
		return crown + 0.35 * (bump(p) - 0.5) * smoothstep(1.0, 4.0, d)
	if str(edge.get("kind", "")) == "front" and -d <= FACE_OUT:
		return lerpf(EDGE_HEIGHT, FACE_TOP, smoothstep(APRON_LEVEL, FACE_OUT, -d))
	var beyond: float = -d - (FACE_OUT if str(edge.get("kind", "")) == "front" else WALL_OUT)
	if str(edge.get("kind", "")) == "open":
		# Level out to the walls' outer faces along the whole side and round its corners, square: measured
		# from its corner, the turf dipped to the ground there in a spike.
		beyond = (p - (edge["a"] as Vector2)).dot(edge["out"] as Vector2) - WALL_OUT
	if beyond <= 0.0:
		return EDGE_HEIGHT
	if str(edge.get("kind", "")) in ["front", "open"]:
		# Past the face, round its ends: the shoulders of the banks either side, which the face's
		# stonework runs on across. Past an open side the same: no bank runs down over its way out.
		var bank_edge: Dictionary = {}
		var best: float = INF
		for candidate: Dictionary in edges:
			if str(candidate["kind"]) != "bank":
				continue
			var distance: float = segment_distance(p, candidate["a"], candidate["b"])
			if distance < best:
				best = distance
				bank_edge = candidate
		if bank_edge.is_empty():
			return 0.0
		edge = bank_edge
		beyond = best - WALL_OUT
		if beyond <= 0.0:
			return EDGE_HEIGHT
	var bank: float = maxf(float(edge.get("bank", 3.0)), 0.3)
	return EDGE_HEIGHT * pow(maxf(1.0 - beyond / bank, 0.0), 0.8)

static func bump(p: Vector2) -> float:
	return (sin(p.x * 0.41 + cos(p.y * 0.37) * 2.0) * cos(p.y * 0.33 - p.x * 0.12) + 1.0) * 0.5

## The grass over the pieces and down their banks: a grid over each piece reaching out over its banks
## and to its face, the same heights wherever two pieces meet, the grass a shade lighter and darker in
## patches and bare earth showing where the bank is steep.
## A hobbit-house model's turf apron (MapRoof.build_turf_model()): the hole set into the land, not on a square plate. A grid over the
## rooms' ground `area` and APRON_OUT round it, in the lid's frame, at `level`: under the model's foot (`model`, its box) a little
## raised and hidden by it; round it a bank of turf rising against the model's back and sides (APRON_BANK, lower towards `front`,
## the way its door faces), falling to the ground over APRON_FALL; past an edge wandering APRON_EDGE outside the rooms' lines it dips
## under the land round them, so nothing stands on a cell line. Drawn in the turf the hill would be (Palette.shade() of the grass of
## the room the hole opens onto); the bare patch before its door is worn_mesh().
const APRON_OUT: float = 2.6
const APRON_BANK := Vector2(0.25, 1.5)
const APRON_FALL := Vector2(2.2, 3.6)
const APRON_EDGE := Vector2(0.5, 2.2)
const APRON_STEP: float = 0.7
const APRON_DIP: float = 1.2
const WORN := Color(0.42, 0.37, 0.29)

static func apron_mesh(area: Rect2, model: AABB, front: Vector3, level: float, seed: String) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed.hash()
	noise.frequency = 0.35
	var middle := Vector2(model.get_center().x, model.get_center().z)
	var radii := Vector2(maxf(model.size.x * 0.5, 0.5), maxf(model.size.z * 0.5, 0.5)) * 0.92
	var out := Vector2(front.x, front.z).normalized()
	var door: Vector2 = middle + out * (radii.x * absf(out.x) + radii.y * absf(out.y))
	var grown: Rect2 = area.grow(APRON_OUT)
	var xs: int = int(ceil(grown.size.x / APRON_STEP)) + 1
	var zs: int = int(ceil(grown.size.y / APRON_STEP)) + 1
	var points := PackedVector3Array()
	for j: int in range(zs):
		for i: int in range(xs):
			var p := Vector2(grown.position.x + grown.size.x * i / float(xs - 1), grown.position.y + grown.size.y * j / float(zs - 1))
			var rel: Vector2 = (p - middle) / radii
			var reach: float = rel.length()
			var height: float = 0.5
			if reach > 1.0:
				var away: float = (reach - 1.0) * minf(radii.x, radii.y)
				var back: float = clampf(-rel.normalized().dot(out) * 0.5 + 0.5, 0.0, 1.0)
				var wander: float = noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
				var fall: float = lerpf(APRON_FALL.x, APRON_FALL.y, wander)
				height = lerpf(APRON_BANK.x, APRON_BANK.y, back * back) * (1.0 - smoothstep(0.0, fall, away))
			# past the wandering edge outside the rooms' lines, under the land round them
			var edge: float = lerpf(APRON_EDGE.x, APRON_EDGE.y, noise.get_noise_2d(p.x * 0.7 + 31.0, p.y * 0.7) * 0.5 + 0.5)
			var outside: float = maxf(maxf(area.position.x - p.x, p.x - area.end.x), maxf(area.position.y - p.y, p.y - area.end.y))
			if outside > edge:
				height = -APRON_DIP
			elif outside > 0.0:
				height = lerpf(height, -APRON_DIP * 0.3, outside / edge)
			points.append(Vector3(p.x, level + height, p.y))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in range(points.size()):
		# upward normals from the grid's own slopes, whatever the winding
		var i: int = k % xs
		var j: int = k / xs
		var dx: float = points[j * xs + mini(i + 1, xs - 1)].y - points[j * xs + maxi(i - 1, 0)].y
		var dz: float = points[mini(j + 1, zs - 1) * xs + i].y - points[maxi(j - 1, 0) * xs + i].y
		surface.set_normal(Vector3(-dx, 2.0 * APRON_STEP, -dz).normalized())
		surface.add_vertex(points[k])
	for j: int in range(zs - 1):
		for i: int in range(xs - 1):
			var a: int = j * xs + i
			surface.add_index(a)
			surface.add_index(a + 1)
			surface.add_index(a + xs)
			surface.add_index(a + 1)
			surface.add_index(a + xs + 1)
			surface.add_index(a + xs)
	return GpuReadback.made(surface)

## The worn patch before a hobbit-house model's door (MapRoof.build_turf_model()): bare earth a little over the apron's ground,
## a ragged disc at the door and a strip of it out along the way, in the lid's frame at `level`.
static func worn_mesh(model: AABB, front: Vector3, level: float, seed: String) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = (seed + ":worn").hash()
	var middle := Vector2(model.get_center().x, model.get_center().z)
	var radii := Vector2(maxf(model.size.x * 0.5, 0.5), maxf(model.size.z * 0.5, 0.5)) * 0.92
	var out := Vector2(front.x, front.z).normalized()
	var door: Vector2 = middle + out * (radii.x * absf(out.x) + radii.y * absf(out.y))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	# the patch, then the path out, each a fan of ragged points round its middle
	# each a little over the apron's front bank where it lies (apron_mesh(): APRON_BANK.x at the model's foot, falling away)
	for blob: Array in [[door + out * 0.6, 1.9, 12, 0.3], [door + out * 2.6, 1.0, 10, 0.17], [door + out * 4.2, 0.8, 9, 0.08]]:
		var at: Vector2 = blob[0]
		var reach: float = blob[1]
		var count: int = blob[2]
		var y: float = level + float(blob[3])
		var rim: Array[Vector3] = []
		for k: int in range(count):
			var angle: float = TAU * float(k) / float(count)
			var r: float = reach * rng.randf_range(0.7, 1.15)
			rim.append(Vector3(at.x + cos(angle) * r, y, at.y + sin(angle) * r))
		for k: int in range(count):
			surface.add_vertex(Vector3(at.x, y, at.y))
			surface.add_vertex(rim[(k + 1) % count])
			surface.add_vertex(rim[k])
	return GpuReadback.made(surface)

static func hill_mesh(pieces: Array[Dictionary], edges: Array[Dictionary], level: float) -> ArrayMesh:
	# The same hill comes back whenever its house comes into the window again: made once.
	var key: String = var_to_str([pieces, level])
	if _hills.has(key):
		return _hills[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: int = 0
	for piece: Dictionary in pieces:
		var rect: Rect2 = piece["rect"]
		var sides: Array = piece["sides"]
		var banks: Array = piece.get("banks", [3.0, 3.0, 3.0, 3.0])
		var reach: Array[float] = []
		for side: int in range(4):
			var kind: String = str(sides[side])
			reach.append(0.0 if kind == "join" else FACE_OUT if kind == "front" else WALL_OUT + float(banks[side]))
		# The grid is laid on whole steps from the room's own corner, so two pieces side by side put
		# the points of their shared side in the same places.
		var x0: float = rect.position.x - reach[0]
		var x1: float = rect.end.x + reach[2]
		var z0: float = rect.position.y - reach[1]
		var z1: float = rect.end.y + reach[3]
		var xs: PackedFloat32Array = steps_between(x0, x1, rect.position.x)
		var zs: PackedFloat32Array = steps_between(z0, z1, rect.position.y)
		# Each point's height once, on the grid and a step round it, and its slope from the points either
		# side: a hill of a room asked the height some 27,000 times, five at every corner of every
		# triangle, and Bag End took most of a second to build. The step beyond a shared side is the
		# other piece's own point, so the two agree there.
		var gx := PackedFloat32Array([xs[0] - STEP])
		gx.append_array(xs)
		gx.append(xs[xs.size() - 1] + STEP)
		var gz := PackedFloat32Array([zs[0] - STEP])
		gz.append_array(zs)
		gz.append(zs[zs.size() - 1] + STEP)
		var heights := PackedFloat32Array()
		heights.resize(gx.size() * gz.size())
		for i: int in range(gx.size()):
			for j: int in range(gz.size()):
				heights[i * gz.size() + j] = height_at(Vector2(gx[i], gz[j]), pieces, edges)
		for i: int in range(1, gx.size() - 1):
			for j: int in range(1, gz.size() - 1):
				var at := Vector2(gx[i], gz[j])
				var slope_x: float = (heights[(i + 1) * gz.size() + j] - heights[(i - 1) * gz.size() + j]) / (gx[i + 1] - gx[i - 1])
				var slope_z: float = (heights[i * gz.size() + j + 1] - heights[i * gz.size() + j - 1]) / (gz[j + 1] - gz[j - 1])
				var normal: Vector3 = Vector3(-slope_x, 1.0, -slope_z).normalized()
				var clover := bump(at * 1.8 + Vector2(2.0, 6.0))
				var patch: float = 0.78 + 0.24 * bump(at * 0.6 + Vector2(7.0, 3.0)) + 0.16 * clover
				surface.set_color(Color(patch, patch, patch * (0.95 - 0.15 * clover)).lerp(BARE * patch, clampf((1.0 - normal.y) * 1.6 - 0.35, 0.0, 0.7)))
				surface.set_normal(normal)
				surface.add_vertex(Vector3(at.x, level + heights[i * gz.size() + j], at.y))
		var rows: int = zs.size()
		for i: int in range(xs.size() - 1):
			for j: int in range(zs.size() - 1):
				var a: int = base + i * rows + j
				var b: int = base + (i + 1) * rows + j
				for index: int in [a, b, b + 1, a, b + 1, a + 1]:
					surface.add_index(index)
		base += xs.size() * zs.size()
	var mesh: ArrayMesh = GpuReadback.made(surface)
	if _hills.size() >= HILLS_KEPT:
		_hills.clear()
	_hills[key] = mesh
	return mesh

## The hills made (hill_mesh()), by their pieces and level, and how many are kept.
static var _hills: Dictionary[String, ArrayMesh] = {}
const HILLS_KEPT: int = 96

## Points from `from` to `to` at STEP apart, counted from `origin`, the ends included.
static func steps_between(from: float, to: float, origin: float) -> PackedFloat32Array:
	var points := PackedFloat32Array([from])
	var k: int = int(ceil((from - origin) / STEP + 0.001))
	var at: float = origin + k * STEP
	while at < to - 0.001:
		if at > from + 0.001:
			points.append(at)
		k += 1
		at = origin + k * STEP
	points.append(to)
	return points

static func normal_at(p: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary]) -> Vector3:
	var e: float = 0.35
	var dx: float = height_at(p + Vector2(e, 0.0), pieces, edges) - height_at(p - Vector2(e, 0.0), pieces, edges)
	var dz: float = height_at(p + Vector2(0.0, e), pieces, edges) - height_at(p - Vector2(0.0, e), pieces, edges)
	return Vector3(-dx, 2.0 * e, -dz).normalized()

## The face with the door: a wall of fieldstone standing where the hill is cut, from the ground to the
## grass along every front edge and on across the shoulders of the banks either side.
## `shoulders`: only the stretches past the front's ends (over the banks), else the front's own span.
static func front_mesh(pieces: Array[Dictionary], edges: Array[Dictionary], level: float, shoulders: bool = false) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for edge: Dictionary in edges:
		if str(edge["kind"]) != "front":
			continue
		any = true
		var out: Vector2 = edge["out"]
		var along: Vector2 = ((edge["b"] as Vector2) - (edge["a"] as Vector2)).normalized()
		var shoulder: float = WALL_OUT + 3.5
		var a0: Vector2 = (edge["a"] as Vector2) + out * FACE_OUT
		var b0: Vector2 = (edge["b"] as Vector2) + out * FACE_OUT
		var spans: Array = [[a0 - along * shoulder, a0], [b0, b0 + along * shoulder]] if shoulders else [[a0, b0]]
		for span: Array in spans:
			front_strip(surface, span[0], span[1], out, pieces, edges, level)
	return GpuReadback.made(surface) if any else null

## The fieldstone face from `a` to `b` (front_mesh()): ground to the hill's height just inside the cut, in half-unit steps.
static func front_strip(surface: SurfaceTool, a: Vector2, b: Vector2, out: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary], level: float) -> void:
	var length: float = a.distance_to(b)
	var count: int = maxi(2, int(ceil(length / 0.5)))
	for i: int in range(count):
		var p: Vector2 = a.lerp(b, float(i) / count)
		var q: Vector2 = a.lerp(b, float(i + 1) / count)
		# Just inside the cut, where the hill still stands.
		var hp: float = height_at(p - out * 0.02, pieces, edges)
		var hq: float = height_at(q - out * 0.02, pieces, edges)
		if hp <= 0.01 and hq <= 0.01:
			continue
		var normal := Vector3(out.x, 0.0, out.y)
		for corner: Vector3 in [Vector3(p.x, level, p.y), Vector3(q.x, level, q.y), Vector3(q.x, level + hq, q.y),
				Vector3(p.x, level, p.y), Vector3(q.x, level + hq, q.y), Vector3(p.x, level + hp, p.y)]:
			surface.set_normal(normal)
			surface.add_vertex(corner)

## Under the edge of the turf over an open side -- a way out other than the front -- a course of
## fieldstone from just under the tops of the walls up to the grass, so that the hill does not float
## over the wall and its doorway, which are the room's own and show below it.
static func eaves_mesh(pieces: Array[Dictionary], edges: Array[Dictionary], level: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for edge: Dictionary in edges:
		if str(edge["kind"]) != "open":
			continue
		any = true
		var out: Vector2 = edge["out"]
		var along: Vector2 = ((edge["b"] as Vector2) - (edge["a"] as Vector2)).normalized()
		# Round the corners too, over the wall's thickness either way.
		var a: Vector2 = (edge["a"] as Vector2) + out * WALL_OUT - along * WALL_OUT
		var b: Vector2 = (edge["b"] as Vector2) + out * WALL_OUT + along * WALL_OUT
		var count: int = maxi(2, int(ceil(a.distance_to(b) / 0.5)))
		for i: int in range(count):
			var p: Vector2 = a.lerp(b, float(i) / count)
			var q: Vector2 = a.lerp(b, float(i + 1) / count)
			var hp: float = height_at(p - out * 0.02, pieces, edges)
			var hq: float = height_at(q - out * 0.02, pieces, edges)
			if hp <= EAVES_LOW and hq <= EAVES_LOW:
				continue
			var normal := Vector3(out.x, 0.0, out.y)
			for corner: Vector3 in [Vector3(p.x, level + EAVES_LOW, p.y), Vector3(q.x, level + EAVES_LOW, q.y), Vector3(q.x, level + hq, q.y),
					Vector3(p.x, level + EAVES_LOW, p.y), Vector3(q.x, level + hq, q.y), Vector3(p.x, level + hp, p.y)]:
				surface.set_normal(normal)
				surface.add_vertex(corner)
	return GpuReadback.made(surface) if any else null

## How far along the face the door is in the face runs either way, for the windows to keep inside it.
static func face_reach(pieces: Array[Dictionary], edges: Array[Dictionary], door_at: Vector3, door_out: Vector3) -> float:
	var along := Vector2(-door_out.z, door_out.x).normalized()
	var at := Vector2(door_at.x, door_at.z) - Vector2(door_out.x, door_out.z).normalized() * 0.05
	var reach: float = 0.0
	for step: int in range(1, 20):
		var p: Vector2 = at + along * step * 0.5
		var q: Vector2 = at - along * step * 0.5
		if height_at(p, pieces, edges) < 2.6 or height_at(q, pieces, edges) < 2.6:
			break
		reach = step * 0.5
	return reach

## A round window either side of the door, where the face is wide enough: Quaternius's window
## (NatureKit "round_window"), its colours baked into its points, or a ring and a cross made here.
static func windows_mesh(door: Transform3D, reach: float) -> ArrayMesh:
	if reach < 4.1:
		return null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var piece: Mesh = NatureMeshes.mesh("round_window")
	for x: float in [-3.0, 3.0]:
		var place: Transform3D = door * Transform3D(Basis(), Vector3(x, DOOR_MIDDLE + 0.35, 0.04))
		if piece != null:
			var box: AABB = piece.get_aabb()
			var across: float = 1.05 / maxf(box.size.x, 0.001)
			var centre: Vector3 = box.get_center()
			for index: int in range(piece.get_surface_count()):
				var material := piece.surface_get_material(index) as BaseMaterial3D
				var colour: Color = Palette.toned(material.albedo_color, 0.4) * Palette.COUNTRY if material != null else Color.WHITE
				add_part(surface, piece, place * Transform3D(Basis().scaled(Vector3.ONE * across), -centre * across), colour, index)
		else:
			var frame := ShapeLibrary.make_torus(0.42, 0.55, 16, 5)
			add_part(surface, frame, place * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Color(0.45, 0.33, 0.22))
			var pane := ShapeLibrary.make_cylinder(0.43, 0.43, 0.04, 16)
			add_part(surface, pane, place * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.03)), Color(0.18, 0.2, 0.22))
	return GpuReadback.made(surface)

## Adds one surface of `mesh` to `surface` at `place`, every point of it `colour`: SurfaceTool's own
## append_from keeps the colours a mesh has, which a shape made here has none of.
static func add_part(surface: SurfaceTool, mesh: Mesh, place: Transform3D, colour: Color, index: int = 0) -> void:
	var arrays: Array = GpuReadback.arrays(mesh, index)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	var order: Variant = arrays[Mesh.ARRAY_INDEX]
	var count: int = (order as PackedInt32Array).size() if order != null else points.size()
	for k: int in range(count):
		var i: int = (order as PackedInt32Array)[k] if order != null else k
		surface.set_color(colour)
		if normals != null:
			surface.set_normal((place.basis * (normals as PackedVector3Array)[i]).normalized())
		surface.add_vertex(place * points[i])

static func unit_box() -> Array:
	return GpuReadback.arrays(ShapeLibrary.make_box(Vector3.ONE), 0)

static func add_box(surface: SurfaceTool, unit: Array, size: Vector3, place: Transform3D, colour: Color) -> void:
	var points: PackedVector3Array = unit[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = unit[Mesh.ARRAY_NORMAL]
	for i: int in unit[Mesh.ARRAY_INDEX] as PackedInt32Array:
		surface.set_color(colour)
		surface.set_normal((place.basis * normals[i]).normalized())
		surface.add_vertex(place * (points[i] * size))

## A little garden at the foot of the face: two round bushes, and clumps of flowers in muted yellow,
## white, purple and red either side of the step.
static func garden_mesh(door: Transform3D, rng: RandomNumberGenerator) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := Color(0.3, 0.4, 0.24)
	# All within a step of the face: the garden is part of the lid, and a lid reaching further out would
	# stand in the way of whoever is in the room in front of the door.
	for x: float in [-1.9 - rng.randf() * 0.5, 1.9 + rng.randf() * 0.5]:
		var radius: float = rng.randf_range(0.4, 0.5)
		var bush := ShapeLibrary.make_sphere(radius, radius * 1.6, 8, 4)
		add_part(surface, bush, door * Transform3D(Basis(), Vector3(x, bush.radius * 0.7, 0.45)), leaves * rng.randf_range(0.85, 1.1))
	var blooms: Array[Color] = [Color(0.86, 0.76, 0.38), Color(0.88, 0.86, 0.8), Color(0.55, 0.47, 0.66), Color(0.72, 0.32, 0.26)]
	for i: int in range(10):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(1.2, 3.8), 0.0, rng.randf_range(0.3, 0.8))
		var stem := ShapeLibrary.make_sphere(0.16, 0.22, 6, 3)
		add_part(surface, stem, door * Transform3D(Basis(), at + Vector3.UP * 0.1), leaves)
		var bloom := ShapeLibrary.make_sphere(0.09, 0.14, 6, 3)
		add_part(surface, bloom, door * Transform3D(Basis(), at + Vector3.UP * 0.24), blooms[rng.randi() % blooms.size()])
	return GpuReadback.made(surface)

## Where the chimney stands: a point on the hill's top well in from every edge, or Vector3.INF where
## the hill has none.
static func chimney_spot(pieces: Array[Dictionary], edges: Array[Dictionary], rng: RandomNumberGenerator) -> Vector3:
	for attempt: int in range(12):
		var piece: Dictionary = pieces[rng.randi() % pieces.size()]
		var rect: Rect2 = piece["rect"]
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		if float(nearest(p, pieces, edges)[0]) > 3.0:
			return Vector3(p.x, 0.0, p.y)
	return Vector3.INF


static func append_chimney(stone: SurfaceTool, pieces: Array[Dictionary], edges: Array[Dictionary],
		rng: RandomNumberGenerator, level: float) -> bool:
	var chimney_at: Vector3 = chimney_spot(pieces, edges, rng)
	if chimney_at == Vector3.INF:
		return false
	chimney_at.y = level + height_at(Vector2(chimney_at.x, chimney_at.z), pieces, edges)
	stack_at(stone, chimney_at)
	return true

static func chimney_top(pieces: Array[Dictionary], seed_key: String, level: float) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("smial:" + seed_key).hash()
	var edges: Array[Dictionary] = exterior_edges(pieces)
	var at := chimney_spot(pieces, edges, rng)
	return at if at == Vector3.INF else Vector3(at.x, level + height_at(Vector2(at.x, at.z), pieces, edges) + POT_TOP, at.z)

static func stack_at(stone: SurfaceTool, at: Vector3) -> void:
	var stack := ShapeLibrary.make_cylinder(0.34, 0.26, 1.9, 8)
	GpuReadback.append(stone, stack, 0, Transform3D(Basis(), at + Vector3.UP * 0.5))
	var pot := ShapeLibrary.make_cylinder(0.24, 0.2, 0.35, 8)
	GpuReadback.append(stone, pot, 0, Transform3D(Basis(), at + Vector3.UP * 1.6))

static func hillside_chimney(pieces: Array[Dictionary], edges: Array[Dictionary], seed_key: String, level: float) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("smial:" + seed_key).hash()
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not append_chimney(stone, pieces, edges, rng, level):
		return null
	stone.generate_normals()
	return GpuReadback.made(stone)

const POT_TOP := 1.8
const RIDGE_STEPS := 32
const HEM_SUNK := 0.28
const BROW_OUT := 0.65
const EAVES_OUT := WALL_OUT + BROW_OUT
const BANK_FALLS: Array[float] = [0.3, 0.65, 1.0]
const TURF_METRES := 4.2
const RIDGE_RISE := 2.75
const RIDGE_ROLL := 0.7
const BROW_RISE := 0.48
const FLUE_ROW := 14

static func turf_material(colour: Color) -> ShaderMaterial:
	var albedo := MaterialLibrary.texture_layers(LandTable.GROUND_MAPS["gs_albedo_map"])
	var normals := MaterialLibrary.texture_layers(LandTable.GROUND_MAPS["gs_normal_map"])
	if albedo == null or normals == null:
		return Palette.shade(null, colour, 1.0, 0.0, Palette.DETAIL_NONE)
	var mean: Array[float] = []
	mean.assign(CoverCodecs.LAYER_TABLE[CoverCodecs.LAYER_GRASS_SHORT])
	var picture := Color(mean[0], mean[1], mean[2]).srgb_to_linear()
	var wanted := colour.srgb_to_linear()
	var tint := Color(wanted.r / picture.r, wanted.g / picture.g, wanted.b / picture.b).linear_to_srgb()
	return MaterialLibrary.shaded_with(HouseScans.RELIEF_SHADER, {"albedo_height": albedo, "normal_rough": normals,
		"layer": float(CoverCodecs.LAYER_GRASS_SHORT), "metres": TURF_METRES, "tint": tint})

static func warm_drawn() -> Array[Dictionary]:
	var reach := {"front": Vector3.ONE * EAVES_OUT, "back": Vector3.ONE * 1.7, "ends": [1.7, 1.7]}
	var beds := {"front": Vector3(-0.3, -0.3, -0.3), "back": Vector3(-1.6, -1.6, -1.6), "ends": [0.0, -1.0]}
	var hill := ridge(2, [0.4, INF], beds, reach, 0.0, "warm")
	var drawn: Array[Dictionary] = []
	var skins: Array[Material] = [turf_material(Color("6f8a4a")), HouseScans.material_for("stone"), HouseScans.material_for("stone")]
	for index: int in hill.size():
		var view := MeshInstance3D.new()
		view.mesh = hill[index]
		view.material_override = skins[index]
		drawn.append({"piece": view})
	return drawn

static func banked(end: float, reach: float) -> bool:
	return not is_finite(end) and reach > WALL_OUT

static func ridge_columns(ends: Array[float], sides: Array) -> Array[Vector4]:
	var columns: Array[Vector4] = []
	for i: int in RIDGE_STEPS + 1:
		columns.append(Vector4(2.0 * float(i) / RIDGE_STEPS - 1.0, 0.0, 0.0, 0.0))
	for side: int in 2:
		var u := -1.0 if side == 0 else 1.0
		var reach := TypedRead.num_of(sides[side])
		var beyond: Array[Vector4] = []
		if not is_finite(ends[side]) and reach > 0.0:
			beyond.append(Vector4(u, minf(reach, WALL_OUT), 0.0, 0.0))
		if banked(ends[side], reach):
			beyond.append(Vector4(u, WALL_OUT, 0.0, 1.0))
			for share: float in BANK_FALLS:
				beyond.append(Vector4(u, lerpf(WALL_OUT, reach, share), smoothstep(0.0, 1.0, share), 1.0))
		if side == 0:
			beyond.reverse()
			beyond.append_array(columns)
			columns = beyond
		else:
			columns.append_array(beyond)
	return columns

static func _curtain(a: Vector3, b: Vector3, foot_a: float, foot_b: float) -> PackedVector3Array:
	var low_a := Vector3(a.x, foot_a, a.z)
	return PackedVector3Array([low_a, a, b, low_a, b, Vector3(b.x, foot_b, b.z)])

static func ridge(front: int, ends: Array[float], beds: Dictionary, reach: Dictionary, level: float, key: String) -> Array[Mesh]:
	var out := RectIndex.side_normal(front)
	var across := Vector3.UP.cross(out)
	var half := Grid.SIZE * 0.5
	var turf := SurfaceTool.new()
	var stone := SurfaceTool.new()
	var stack := SurfaceTool.new()
	for tool: SurfaceTool in [turf, stone, stack]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase := float(key.hash() % 997) * 0.031
	var crown := RIDGE_STEPS + 1
	var rows := crown + 1 + BANK_FALLS.size()
	var columns := ridge_columns(ends, reach["ends"])
	var flue := 2.0 * (0.5 + (5.0 if key.hash() % 2 == 0 else -5.0) / RIDGE_STEPS) - 1.0
	var eaves := level + EAVES_LOW
	var points := PackedVector3Array()
	var feet := PackedFloat32Array()
	var caps := PackedVector3Array()
	for i: int in columns.size():
		var u := columns[i].x
		var fall := columns[i].z
		var side := 0 if u < 0.0 else 1
		var joined := is_finite(ends[side])
		var edge := smoothstep(0.44, 1.0, absf(u))
		var x := u * half + signf(u) * columns[i].y
		var rise := maxf(0.0, ends[side]) * edge if joined else 0.0
		var hems: Array[float] = []
		for run: Vector3 in [beds["front"], beds["back"]]:
			hems.append(level + lerpf(run.y, run.x if side == 0 else run.z, edge) - HEM_SUNK)
		var limits: Array[float] = []
		for run: Vector3 in [reach["front"], reach["back"]]:
			limits.append(half + lerpf(run.y, run.x if side == 0 else run.z, edge))
		if columns[i].w > 0.0:
			limits[0] = minf(limits[0], half + WALL_FACE)
		var foot := level + float(beds["ends"][side]) - HEM_SUNK
		feet.append(minf(foot, hems[0]))
		var brow := bump(Vector2(x * 0.8, phase)) * (1.0 - edge)
		var lip := level + EDGE_HEIGHT + rise + BROW_RISE * brow
		var mouth := half + WALL_OUT
		for j: int in range(rows):
			var t := clampf(float(j - 1) / RIDGE_STEPS, 0.0, 1.0)
			var depth := lerpf(mouth, -mouth, t)
			var wave := lerpf(bump(Vector2(x * 0.68 + phase, depth * 0.74)), bump(Vector2(0.0, depth * 0.74)), edge)
			var crest := sin(PI * pow(t, 1.18 + (wave - 0.5) * 0.32))
			var spread := 1.0 if joined else 1.0 - 0.85 * edge
			var y := lip + crest * spread * (RIDGE_RISE + (wave - 0.5) * RIDGE_ROLL * (1.0 - edge))
			if j > crown:
				var share := BANK_FALLS[j - crown - 1]
				depth = -lerpf(mouth, maxf(mouth, limits[1]), share)
				y = lerpf(lip, hems[1], smoothstep(0.0, 1.0, share))
			elif j > 0:
				depth += (0.23 + 0.42 * brow) * (1.0 - smoothstep(0.0, 0.28, t))
			y = lerpf(y, foot, fall) if j > 0 else eaves if fall == 0.0 else feet[i]
			var point := across * x + out * clampf(depth, -limits[1], limits[0]) + Vector3.UP * y
			points.append(point)
			if j == FLUE_ROW and is_equal_approx(u, flue):
				stack_at(stack, point)
			var fleck := bump(Vector2(absf(x), depth) * 2.7)
			turf.set_color((Color.WHITE * (0.8 + 0.12 * wave + 0.08 * fleck)).lerp(BARE, fall * 0.6))
			turf.add_vertex(point)
			if j == 1 and columns[i].w > 0.0 and fall == 0.0:
				var inner := point - across * signf(u) * (WALL_OUT - WALL_FACE)
				caps.append_array(_curtain(point if side == 0 else inner, inner if side == 0 else point, feet[i], feet[i]))
			if i == 0 or j == 0:
				continue
			var k := points.size() - 1
			var a := k - rows - 1
			if j > 1:
				for index: int in [a, a + 1, k, a, k, k - 1]:
					turf.add_index(index)
			elif fall == 0.0 and columns[i - 1].z == 0.0:
				for index: int in [a, a + 1, k, a, k, k - 1]:
					stone.add_vertex(points[index])
			else:
				caps.append_array(_curtain(points[a + 1], point, feet[i - 1], feet[i]))
	turf.set_smooth_group(1)
	for at: int in caps.size():
		turf.set_color(BARE.lerp(Color.WHITE, 0.5))
		turf.add_vertex(caps[at])
		turf.add_index(points.size() + at)
	for side: int in range(2):
		if banked(ends[side], TypedRead.num_of(reach["ends"][side])):
			continue
		var start := 0 if side == 0 else (columns.size() - 1) * rows
		for j: int in range(1, crown):
			var a := points[start + j + side]
			var b := points[start + j + 1 - side]
			var inset := across * (0.04 if side == 0 else -0.04)
			var foot_a := Vector3(a.x, minf(a.y, eaves), a.z) + inset
			var foot_b := Vector3(b.x, minf(b.y, eaves), b.z) + inset
			for corner: Vector3 in [a, foot_b, b, a, foot_a, foot_b]:
				stone.add_vertex(corner)
		if is_finite(ends[side]):
			continue
		var brink := points[start + crown]
		var heel := Vector3(brink.x, points[start + rows - 1].y, brink.z) + out * (WALL_OUT - WALL_FACE)
		for j: int in range(crown, rows - 1):
			for corner: Vector3 in [points[start + j + side], heel, points[start + j + 1 - side]]:
				stone.add_vertex(corner)
	for tool: SurfaceTool in [turf, stone, stack]:
		tool.generate_normals()
	return [GpuReadback.made(turf), GpuReadback.made(stone), GpuReadback.made(stack)]
