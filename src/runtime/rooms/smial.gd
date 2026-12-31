class_name Smial
extends RefCounted
const LapSpy_smial = preload("res://tools/lap_spy.gd")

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
	LapSpy_smial.lap("smial:84")
	var rng := RandomNumberGenerator.new()
	LapSpy_smial.lap("smial:85")
	rng.seed = ("smial:" + seed).hash()
	LapSpy_smial.lap("smial:86")
	var edges: Array[Dictionary] = exterior_edges(pieces)
	LapSpy_smial.lap("smial:87")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.4)
	LapSpy_smial.lap("smial:88")
	var parts: Array[Array] = []
	LapSpy_smial.lap("smial:89")
	var turf: Color = look.get("turf", TURF)
	LapSpy_smial.lap("smial:90")
	parts.append([hill_mesh(pieces, edges, level), turf_material(turf), "Turf"])
	LapSpy_smial.lap("smial:91")
	var front := front_mesh(pieces, edges, level, false)
	LapSpy_smial.lap("smial:92")
	if front != null:
		LapSpy_smial.lap("smial:93")
		parts.append([front, Palette.shade(null, tint * FIELDSTONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Front"])
	# The front's shoulders across the banks are the hill's: they go with it while the character is inside (MapRoof.take_off(); MAPEDIT.808's
	# shots: "a tall thin black sheet, longer than the room, outside the north wall by the round green door").
	LapSpy_smial.lap("smial:96")
	var shoulders := front_mesh(pieces, edges, level, true)
	LapSpy_smial.lap("smial:97")
	if shoulders != null:
		LapSpy_smial.lap("smial:98")
		parts.append([shoulders, Palette.shade(null, tint * FIELDSTONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Shoulders"])
	LapSpy_smial.lap("smial:99")
	var eaves := eaves_mesh(pieces, edges, level)
	LapSpy_smial.lap("smial:100")
	if eaves != null:
		LapSpy_smial.lap("smial:101")
		parts.append([eaves, Palette.shade(null, tint * FIELDSTONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Eaves"])
	LapSpy_smial.lap("smial:102")
	var turn := Basis.looking_at(-door_out.normalized(), Vector3.UP)
	LapSpy_smial.lap("smial:103")
	var door := Transform3D(turn, door_at + Vector3.UP * level)
	LapSpy_smial.lap("smial:104")
	var stone := SurfaceTool.new()
	LapSpy_smial.lap("smial:105")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:106")
	var ring := ShapeLibrary.make_torus(DOOR_RADIUS - 0.05, RING_OUTER, 20, 6)
	LapSpy_smial.lap("smial:107")
	GpuReadback.append(stone, ring, 0, door * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, DOOR_MIDDLE, 0.02)))
	LapSpy_smial.lap("smial:108")
	var step := ShapeLibrary.make_box(Vector3(2.2, 0.22, 0.9))
	LapSpy_smial.lap("smial:109")
	GpuReadback.append(stone, step, 0, door * Transform3D(Basis(), Vector3(0.0, 0.11, 0.55)))
	LapSpy_smial.lap("smial:110")
	append_chimney(stone, pieces, edges, rng, level)
	LapSpy_smial.lap("smial:111")
	stone.generate_normals()
	LapSpy_smial.lap("smial:112")
	parts.append([GpuReadback.made(stone), Palette.shade(null, tint * RING_STONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Stonework"])
	# The door: a disc of planks, the planks' joints a shade darker, and the knob in its very middle.
	LapSpy_smial.lap("smial:114")
	var paint: Color = DOOR_PAINTS[rng.randi() % DOOR_PAINTS.size()]
	LapSpy_smial.lap("smial:115")
	var leaf := SurfaceTool.new()
	LapSpy_smial.lap("smial:116")
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:117")
	var disc := ShapeLibrary.make_cylinder(DOOR_RADIUS, DOOR_RADIUS, 0.14, 28)
	LapSpy_smial.lap("smial:118")
	GpuReadback.append(leaf, disc, 0, door * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, DOOR_MIDDLE, 0.0)))
	LapSpy_smial.lap("smial:119")
	for x: float in [-0.72, -0.36, 0.0, 0.36, 0.72]:
		LapSpy_smial.lap("smial:120")
		var joint := ShapeLibrary.make_box(Vector3(0.035, 2.0 * sqrt(maxf(DOOR_RADIUS * DOOR_RADIUS - x * x, 0.0)) - 0.08, 0.02))
		LapSpy_smial.lap("smial:121")
		GpuReadback.append(leaf, joint, 0, door * Transform3D(Basis(), Vector3(x, DOOR_MIDDLE, 0.08)))
	LapSpy_smial.lap("smial:122")
	leaf.generate_normals()
	LapSpy_smial.lap("smial:123")
	parts.append([GpuReadback.made(leaf), Palette.shade(null, paint, 1.0, 0.0, Palette.DETAIL_NONE), "Door"])
	LapSpy_smial.lap("smial:124")
	var knob_mesh := ShapeLibrary.make_sphere(0.1, 0.2, 10, 5)
	LapSpy_smial.lap("smial:125")
	var knob := SurfaceTool.new()
	LapSpy_smial.lap("smial:126")
	knob.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:127")
	GpuReadback.append(knob, knob_mesh, 0, door * Transform3D(Basis(), Vector3(0.0, DOOR_MIDDLE, 0.12)))
	LapSpy_smial.lap("smial:128")
	parts.append([GpuReadback.made(knob), Palette.shade(null, BRASS, 1.0, 0.0, Palette.DETAIL_NONE), "Knob"])
	LapSpy_smial.lap("smial:129")
	var windows: Mesh = windows_mesh(door, face_reach(pieces, edges, door_at, door_out))
	LapSpy_smial.lap("smial:130")
	if windows != null:
		LapSpy_smial.lap("smial:131")
		parts.append([windows, Palette.shade(null, tint.lerp(Color.WHITE, 0.3), 1.0, 0.0, Palette.DETAIL_NONE), "Windows"])
	LapSpy_smial.lap("smial:132")
	parts.append([garden_mesh(door, rng), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Garden"])
	LapSpy_smial.lap("smial:133")
	return parts

## Every side of a piece that another piece does not join: its ends, the way out of the hill across it,
## what it is ("bank", "front", or "open" for a way out of the house other than its front) and how far
## its bank runs out.
static func exterior_edges(pieces: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_smial.lap("smial:139")
	var edges: Array[Dictionary] = []
	LapSpy_smial.lap("smial:140")
	for piece: Dictionary in pieces:
		LapSpy_smial.lap("smial:141")
		var rect: Rect2 = piece["rect"]
		LapSpy_smial.lap("smial:142")
		var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		# west: SW->NW, north: NW->NE, east: NE->SE, south: SE->SW, as the sides are numbered.
		LapSpy_smial.lap("smial:144")
		var ends: Array[Array] = [[corners[3], corners[0]], [corners[0], corners[1]], [corners[1], corners[2]], [corners[2], corners[3]]]
		LapSpy_smial.lap("smial:145")
		var outs: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
		LapSpy_smial.lap("smial:146")
		for side: int in range(4):
			LapSpy_smial.lap("smial:147")
			var kind: String = str((piece["sides"] as Array)[side])
			LapSpy_smial.lap("smial:148")
			if kind == "join":
				LapSpy_smial.lap("smial:149")
				continue
			LapSpy_smial.lap("smial:150")
			edges.append({"a": ends[side][0], "b": ends[side][1], "out": outs[side], "kind": kind,
				"bank": float((piece.get("banks", [3.0, 3.0, 3.0, 3.0]) as Array)[side])})
	LapSpy_smial.lap("smial:152")
	return edges

static func segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	LapSpy_smial.lap("smial:155")
	var along: Vector2 = b - a
	LapSpy_smial.lap("smial:156")
	var t: float = clampf((p - a).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
	LapSpy_smial.lap("smial:157")
	return p.distance_to(a + along * t)

static func rect_distance(p: Vector2, rect: Rect2) -> float:
	LapSpy_smial.lap("smial:160")
	var dx: float = maxf(maxf(rect.position.x - p.x, 0.0), p.x - rect.end.x)
	LapSpy_smial.lap("smial:161")
	var dz: float = maxf(maxf(rect.position.y - p.y, 0.0), p.y - rect.end.y)
	LapSpy_smial.lap("smial:162")
	return Vector2(dx, dz).length()

## The nearest exterior edge to `p`, and how far inside the hill `p` is: positive inside the pieces,
## negative outside them. [distance, edge].
static func nearest(p: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary]) -> Array:
	LapSpy_smial.lap("smial:167")
	var inside: bool = false
	LapSpy_smial.lap("smial:168")
	var outside: float = INF
	LapSpy_smial.lap("smial:169")
	for piece: Dictionary in pieces:
		LapSpy_smial.lap("smial:170")
		var rect: Rect2 = piece["rect"]
		LapSpy_smial.lap("smial:171")
		if rect.has_point(p):
			LapSpy_smial.lap("smial:172")
			inside = true
		LapSpy_smial.lap("smial:173")
		outside = minf(outside, rect_distance(p, rect))
	LapSpy_smial.lap("smial:174")
	var best: float = INF
	LapSpy_smial.lap("smial:175")
	var edge: Dictionary = {}
	LapSpy_smial.lap("smial:176")
	for candidate: Dictionary in edges:
		LapSpy_smial.lap("smial:177")
		var d: float = segment_distance(p, candidate["a"], candidate["b"])
		LapSpy_smial.lap("smial:178")
		if d < best:
			LapSpy_smial.lap("smial:179")
			best = d
			LapSpy_smial.lap("smial:180")
			edge = candidate
	LapSpy_smial.lap("smial:181")
	return [best if inside else -outside, edge]

## How high the hill stands at `p`, over the floor: rising from its edge over the walls to its crown
## within RISE, level over the outer faces of the walls, and down its banks to the ground beyond; before
## the face with the door, sloping down from the walls to the face's top. A little unevenness in the
## grass on top.
static func height_at(p: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary]) -> float:
	LapSpy_smial.lap("smial:188")
	var found: Array = nearest(p, pieces, edges)
	LapSpy_smial.lap("smial:189")
	var d: float = float(found[0])
	LapSpy_smial.lap("smial:190")
	var edge: Dictionary = found[1]
	LapSpy_smial.lap("smial:191")
	if d >= 0.0:
		LapSpy_smial.lap("smial:192")
		var crown: float = EDGE_HEIGHT + (TOP_HEIGHT - EDGE_HEIGHT) * sin(minf(d / RISE, 1.0) * PI * 0.5)
		LapSpy_smial.lap("smial:193")
		return crown + 0.35 * (bump(p) - 0.5) * smoothstep(1.0, 4.0, d)
	LapSpy_smial.lap("smial:194")
	if str(edge.get("kind", "")) == "front" and -d <= FACE_OUT:
		LapSpy_smial.lap("smial:195")
		return lerpf(EDGE_HEIGHT, FACE_TOP, smoothstep(APRON_LEVEL, FACE_OUT, -d))
	LapSpy_smial.lap("smial:196")
	var beyond: float = -d - (FACE_OUT if str(edge.get("kind", "")) == "front" else WALL_OUT)
	LapSpy_smial.lap("smial:197")
	if str(edge.get("kind", "")) == "open":
		# Level out to the walls' outer faces along the whole side and round its corners, square: measured
		# from its corner, the turf dipped to the ground there in a spike.
		LapSpy_smial.lap("smial:200")
		beyond = (p - (edge["a"] as Vector2)).dot(edge["out"] as Vector2) - WALL_OUT
	LapSpy_smial.lap("smial:201")
	if beyond <= 0.0:
		LapSpy_smial.lap("smial:202")
		return EDGE_HEIGHT
	LapSpy_smial.lap("smial:203")
	if str(edge.get("kind", "")) in ["front", "open"]:
		# Past the face, round its ends: the shoulders of the banks either side, which the face's
		# stonework runs on across. Past an open side the same: no bank runs down over its way out.
		LapSpy_smial.lap("smial:206")
		var bank_edge: Dictionary = {}
		LapSpy_smial.lap("smial:207")
		var best: float = INF
		LapSpy_smial.lap("smial:208")
		for candidate: Dictionary in edges:
			LapSpy_smial.lap("smial:209")
			if str(candidate["kind"]) != "bank":
				LapSpy_smial.lap("smial:210")
				continue
			LapSpy_smial.lap("smial:211")
			var distance: float = segment_distance(p, candidate["a"], candidate["b"])
			LapSpy_smial.lap("smial:212")
			if distance < best:
				LapSpy_smial.lap("smial:213")
				best = distance
				LapSpy_smial.lap("smial:214")
				bank_edge = candidate
		LapSpy_smial.lap("smial:215")
		if bank_edge.is_empty():
			LapSpy_smial.lap("smial:216")
			return 0.0
		LapSpy_smial.lap("smial:217")
		edge = bank_edge
		LapSpy_smial.lap("smial:218")
		beyond = best - WALL_OUT
		LapSpy_smial.lap("smial:219")
		if beyond <= 0.0:
			LapSpy_smial.lap("smial:220")
			return EDGE_HEIGHT
	LapSpy_smial.lap("smial:221")
	var bank: float = maxf(float(edge.get("bank", 3.0)), 0.3)
	LapSpy_smial.lap("smial:222")
	return EDGE_HEIGHT * pow(maxf(1.0 - beyond / bank, 0.0), 0.8)

static func bump(p: Vector2) -> float:
	LapSpy_smial.lap("smial:225")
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
	LapSpy_smial.lap("smial:245")
	var noise := FastNoiseLite.new()
	LapSpy_smial.lap("smial:246")
	noise.seed = seed.hash()
	LapSpy_smial.lap("smial:247")
	noise.frequency = 0.35
	LapSpy_smial.lap("smial:248")
	var middle := Vector2(model.get_center().x, model.get_center().z)
	LapSpy_smial.lap("smial:249")
	var radii := Vector2(maxf(model.size.x * 0.5, 0.5), maxf(model.size.z * 0.5, 0.5)) * 0.92
	LapSpy_smial.lap("smial:250")
	var out := Vector2(front.x, front.z).normalized()
	LapSpy_smial.lap("smial:251")
	var door: Vector2 = middle + out * (radii.x * absf(out.x) + radii.y * absf(out.y))
	LapSpy_smial.lap("smial:252")
	var grown: Rect2 = area.grow(APRON_OUT)
	LapSpy_smial.lap("smial:253")
	var xs: int = int(ceil(grown.size.x / APRON_STEP)) + 1
	LapSpy_smial.lap("smial:254")
	var zs: int = int(ceil(grown.size.y / APRON_STEP)) + 1
	LapSpy_smial.lap("smial:255")
	var points := PackedVector3Array()
	LapSpy_smial.lap("smial:256")
	for j: int in range(zs):
		LapSpy_smial.lap("smial:257")
		for i: int in range(xs):
			LapSpy_smial.lap("smial:258")
			var p := Vector2(grown.position.x + grown.size.x * i / float(xs - 1), grown.position.y + grown.size.y * j / float(zs - 1))
			LapSpy_smial.lap("smial:259")
			var rel: Vector2 = (p - middle) / radii
			LapSpy_smial.lap("smial:260")
			var reach: float = rel.length()
			LapSpy_smial.lap("smial:261")
			var height: float = 0.5
			LapSpy_smial.lap("smial:262")
			if reach > 1.0:
				LapSpy_smial.lap("smial:263")
				var away: float = (reach - 1.0) * minf(radii.x, radii.y)
				LapSpy_smial.lap("smial:264")
				var back: float = clampf(-rel.normalized().dot(out) * 0.5 + 0.5, 0.0, 1.0)
				LapSpy_smial.lap("smial:265")
				var wander: float = noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
				LapSpy_smial.lap("smial:266")
				var fall: float = lerpf(APRON_FALL.x, APRON_FALL.y, wander)
				LapSpy_smial.lap("smial:267")
				height = lerpf(APRON_BANK.x, APRON_BANK.y, back * back) * (1.0 - smoothstep(0.0, fall, away))
			# past the wandering edge outside the rooms' lines, under the land round them
			LapSpy_smial.lap("smial:269")
			var edge: float = lerpf(APRON_EDGE.x, APRON_EDGE.y, noise.get_noise_2d(p.x * 0.7 + 31.0, p.y * 0.7) * 0.5 + 0.5)
			LapSpy_smial.lap("smial:270")
			var outside: float = maxf(maxf(area.position.x - p.x, p.x - area.end.x), maxf(area.position.y - p.y, p.y - area.end.y))
			LapSpy_smial.lap("smial:271")
			if outside > edge:
				LapSpy_smial.lap("smial:272")
				height = -APRON_DIP
			elif outside > 0.0:
				LapSpy_smial.lap("smial:274")
				height = lerpf(height, -APRON_DIP * 0.3, outside / edge)
			LapSpy_smial.lap("smial:275")
			points.append(Vector3(p.x, level + height, p.y))
	LapSpy_smial.lap("smial:276")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:277")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:278")
	for k: int in range(points.size()):
		# upward normals from the grid's own slopes, whatever the winding
		LapSpy_smial.lap("smial:280")
		var i: int = k % xs
		LapSpy_smial.lap("smial:281")
		var j: int = k / xs
		LapSpy_smial.lap("smial:282")
		var dx: float = points[j * xs + mini(i + 1, xs - 1)].y - points[j * xs + maxi(i - 1, 0)].y
		LapSpy_smial.lap("smial:283")
		var dz: float = points[mini(j + 1, zs - 1) * xs + i].y - points[maxi(j - 1, 0) * xs + i].y
		LapSpy_smial.lap("smial:284")
		surface.set_normal(Vector3(-dx, 2.0 * APRON_STEP, -dz).normalized())
		LapSpy_smial.lap("smial:285")
		surface.add_vertex(points[k])
	LapSpy_smial.lap("smial:286")
	for j: int in range(zs - 1):
		LapSpy_smial.lap("smial:287")
		for i: int in range(xs - 1):
			LapSpy_smial.lap("smial:288")
			var a: int = j * xs + i
			LapSpy_smial.lap("smial:289")
			surface.add_index(a)
			LapSpy_smial.lap("smial:290")
			surface.add_index(a + 1)
			LapSpy_smial.lap("smial:291")
			surface.add_index(a + xs)
			LapSpy_smial.lap("smial:292")
			surface.add_index(a + 1)
			LapSpy_smial.lap("smial:293")
			surface.add_index(a + xs + 1)
			LapSpy_smial.lap("smial:294")
			surface.add_index(a + xs)
	LapSpy_smial.lap("smial:295")
	return GpuReadback.made(surface)

## The worn patch before a hobbit-house model's door (MapRoof.build_turf_model()): bare earth a little over the apron's ground,
## a ragged disc at the door and a strip of it out along the way, in the lid's frame at `level`.
static func worn_mesh(model: AABB, front: Vector3, level: float, seed: String) -> ArrayMesh:
	LapSpy_smial.lap("smial:300")
	var rng := RandomNumberGenerator.new()
	LapSpy_smial.lap("smial:301")
	rng.seed = (seed + ":worn").hash()
	LapSpy_smial.lap("smial:302")
	var middle := Vector2(model.get_center().x, model.get_center().z)
	LapSpy_smial.lap("smial:303")
	var radii := Vector2(maxf(model.size.x * 0.5, 0.5), maxf(model.size.z * 0.5, 0.5)) * 0.92
	LapSpy_smial.lap("smial:304")
	var out := Vector2(front.x, front.z).normalized()
	LapSpy_smial.lap("smial:305")
	var door: Vector2 = middle + out * (radii.x * absf(out.x) + radii.y * absf(out.y))
	LapSpy_smial.lap("smial:306")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:307")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:308")
	surface.set_normal(Vector3.UP)
	# the patch, then the path out, each a fan of ragged points round its middle
	# each a little over the apron's front bank where it lies (apron_mesh(): APRON_BANK.x at the model's foot, falling away)
	LapSpy_smial.lap("smial:311")
	for blob: Array in [[door + out * 0.6, 1.9, 12, 0.3], [door + out * 2.6, 1.0, 10, 0.17], [door + out * 4.2, 0.8, 9, 0.08]]:
		LapSpy_smial.lap("smial:312")
		var at: Vector2 = blob[0]
		LapSpy_smial.lap("smial:313")
		var reach: float = blob[1]
		LapSpy_smial.lap("smial:314")
		var count: int = blob[2]
		LapSpy_smial.lap("smial:315")
		var y: float = level + float(blob[3])
		LapSpy_smial.lap("smial:316")
		var rim: Array[Vector3] = []
		LapSpy_smial.lap("smial:317")
		for k: int in range(count):
			LapSpy_smial.lap("smial:318")
			var angle: float = TAU * float(k) / float(count)
			LapSpy_smial.lap("smial:319")
			var r: float = reach * rng.randf_range(0.7, 1.15)
			LapSpy_smial.lap("smial:320")
			rim.append(Vector3(at.x + cos(angle) * r, y, at.y + sin(angle) * r))
		LapSpy_smial.lap("smial:321")
		for k: int in range(count):
			LapSpy_smial.lap("smial:322")
			surface.add_vertex(Vector3(at.x, y, at.y))
			LapSpy_smial.lap("smial:323")
			surface.add_vertex(rim[(k + 1) % count])
			LapSpy_smial.lap("smial:324")
			surface.add_vertex(rim[k])
	LapSpy_smial.lap("smial:325")
	return GpuReadback.made(surface)

static func hill_mesh(pieces: Array[Dictionary], edges: Array[Dictionary], level: float) -> ArrayMesh:
	# The same hill comes back whenever its house comes into the window again: made once.
	LapSpy_smial.lap("smial:329")
	var key: String = var_to_str([pieces, level])
	LapSpy_smial.lap("smial:330")
	if _hills.has(key):
		LapSpy_smial.lap("smial:331")
		return _hills[key]
	LapSpy_smial.lap("smial:332")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:333")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:334")
	var base: int = 0
	LapSpy_smial.lap("smial:335")
	for piece: Dictionary in pieces:
		LapSpy_smial.lap("smial:336")
		var rect: Rect2 = piece["rect"]
		LapSpy_smial.lap("smial:337")
		var sides: Array = piece["sides"]
		LapSpy_smial.lap("smial:338")
		var banks: Array = piece.get("banks", [3.0, 3.0, 3.0, 3.0])
		LapSpy_smial.lap("smial:339")
		var reach: Array[float] = []
		LapSpy_smial.lap("smial:340")
		for side: int in range(4):
			LapSpy_smial.lap("smial:341")
			var kind: String = str(sides[side])
			LapSpy_smial.lap("smial:342")
			reach.append(0.0 if kind == "join" else FACE_OUT if kind == "front" else WALL_OUT + float(banks[side]))
		# The grid is laid on whole steps from the room's own corner, so two pieces side by side put
		# the points of their shared side in the same places.
		LapSpy_smial.lap("smial:345")
		var x0: float = rect.position.x - reach[0]
		LapSpy_smial.lap("smial:346")
		var x1: float = rect.end.x + reach[2]
		LapSpy_smial.lap("smial:347")
		var z0: float = rect.position.y - reach[1]
		LapSpy_smial.lap("smial:348")
		var z1: float = rect.end.y + reach[3]
		LapSpy_smial.lap("smial:349")
		var xs: PackedFloat32Array = steps_between(x0, x1, rect.position.x)
		LapSpy_smial.lap("smial:350")
		var zs: PackedFloat32Array = steps_between(z0, z1, rect.position.y)
		# Each point's height once, on the grid and a step round it, and its slope from the points either
		# side: a hill of a room asked the height some 27,000 times, five at every corner of every
		# triangle, and Bag End took most of a second to build. The step beyond a shared side is the
		# other piece's own point, so the two agree there.
		LapSpy_smial.lap("smial:355")
		var gx := PackedFloat32Array([xs[0] - STEP])
		LapSpy_smial.lap("smial:356")
		gx.append_array(xs)
		LapSpy_smial.lap("smial:357")
		gx.append(xs[xs.size() - 1] + STEP)
		LapSpy_smial.lap("smial:358")
		var gz := PackedFloat32Array([zs[0] - STEP])
		LapSpy_smial.lap("smial:359")
		gz.append_array(zs)
		LapSpy_smial.lap("smial:360")
		gz.append(zs[zs.size() - 1] + STEP)
		LapSpy_smial.lap("smial:361")
		var heights := PackedFloat32Array()
		LapSpy_smial.lap("smial:362")
		heights.resize(gx.size() * gz.size())
		LapSpy_smial.lap("smial:363")
		for i: int in range(gx.size()):
			LapSpy_smial.lap("smial:364")
			for j: int in range(gz.size()):
				LapSpy_smial.lap("smial:365")
				heights[i * gz.size() + j] = height_at(Vector2(gx[i], gz[j]), pieces, edges)
		LapSpy_smial.lap("smial:366")
		for i: int in range(1, gx.size() - 1):
			LapSpy_smial.lap("smial:367")
			for j: int in range(1, gz.size() - 1):
				LapSpy_smial.lap("smial:368")
				var at := Vector2(gx[i], gz[j])
				LapSpy_smial.lap("smial:369")
				var slope_x: float = (heights[(i + 1) * gz.size() + j] - heights[(i - 1) * gz.size() + j]) / (gx[i + 1] - gx[i - 1])
				LapSpy_smial.lap("smial:370")
				var slope_z: float = (heights[i * gz.size() + j + 1] - heights[i * gz.size() + j - 1]) / (gz[j + 1] - gz[j - 1])
				LapSpy_smial.lap("smial:371")
				var normal: Vector3 = Vector3(-slope_x, 1.0, -slope_z).normalized()
				LapSpy_smial.lap("smial:372")
				var clover := bump(at * 1.8 + Vector2(2.0, 6.0))
				LapSpy_smial.lap("smial:373")
				var patch: float = 0.78 + 0.24 * bump(at * 0.6 + Vector2(7.0, 3.0)) + 0.16 * clover
				LapSpy_smial.lap("smial:374")
				surface.set_color(Color(patch, patch, patch * (0.95 - 0.15 * clover)).lerp(BARE * patch, clampf((1.0 - normal.y) * 1.6 - 0.35, 0.0, 0.7)))
				LapSpy_smial.lap("smial:375")
				surface.set_normal(normal)
				LapSpy_smial.lap("smial:376")
				surface.add_vertex(Vector3(at.x, level + heights[i * gz.size() + j], at.y))
		LapSpy_smial.lap("smial:377")
		var rows: int = zs.size()
		LapSpy_smial.lap("smial:378")
		for i: int in range(xs.size() - 1):
			LapSpy_smial.lap("smial:379")
			for j: int in range(zs.size() - 1):
				LapSpy_smial.lap("smial:380")
				var a: int = base + i * rows + j
				LapSpy_smial.lap("smial:381")
				var b: int = base + (i + 1) * rows + j
				LapSpy_smial.lap("smial:382")
				for index: int in [a, b, b + 1, a, b + 1, a + 1]:
					LapSpy_smial.lap("smial:383")
					surface.add_index(index)
		LapSpy_smial.lap("smial:384")
		base += xs.size() * zs.size()
	LapSpy_smial.lap("smial:385")
	var mesh: ArrayMesh = GpuReadback.made(surface)
	LapSpy_smial.lap("smial:386")
	if _hills.size() >= HILLS_KEPT:
		LapSpy_smial.lap("smial:387")
		_hills.clear()
	LapSpy_smial.lap("smial:388")
	_hills[key] = mesh
	LapSpy_smial.lap("smial:389")
	return mesh

## The hills made (hill_mesh()), by their pieces and level, and how many are kept.
static var _hills: Dictionary[String, ArrayMesh] = {}
const HILLS_KEPT: int = 96

## Points from `from` to `to` at STEP apart, counted from `origin`, the ends included.
static func steps_between(from: float, to: float, origin: float) -> PackedFloat32Array:
	LapSpy_smial.lap("smial:397")
	var points := PackedFloat32Array([from])
	LapSpy_smial.lap("smial:398")
	var k: int = int(ceil((from - origin) / STEP + 0.001))
	LapSpy_smial.lap("smial:399")
	var at: float = origin + k * STEP
	LapSpy_smial.lap("smial:400")
	while at < to - 0.001:
		LapSpy_smial.lap("smial:401")
		if at > from + 0.001:
			LapSpy_smial.lap("smial:402")
			points.append(at)
		LapSpy_smial.lap("smial:403")
		k += 1
		LapSpy_smial.lap("smial:404")
		at = origin + k * STEP
	LapSpy_smial.lap("smial:405")
	points.append(to)
	LapSpy_smial.lap("smial:406")
	return points

static func normal_at(p: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary]) -> Vector3:
	LapSpy_smial.lap("smial:409")
	var e: float = 0.35
	LapSpy_smial.lap("smial:410")
	var dx: float = height_at(p + Vector2(e, 0.0), pieces, edges) - height_at(p - Vector2(e, 0.0), pieces, edges)
	LapSpy_smial.lap("smial:411")
	var dz: float = height_at(p + Vector2(0.0, e), pieces, edges) - height_at(p - Vector2(0.0, e), pieces, edges)
	LapSpy_smial.lap("smial:412")
	return Vector3(-dx, 2.0 * e, -dz).normalized()

## The face with the door: a wall of fieldstone standing where the hill is cut, from the ground to the
## grass along every front edge and on across the shoulders of the banks either side.
## `shoulders`: only the stretches past the front's ends (over the banks), else the front's own span.
static func front_mesh(pieces: Array[Dictionary], edges: Array[Dictionary], level: float, shoulders: bool = false) -> ArrayMesh:
	LapSpy_smial.lap("smial:418")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:419")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:420")
	var any: bool = false
	LapSpy_smial.lap("smial:421")
	for edge: Dictionary in edges:
		LapSpy_smial.lap("smial:422")
		if str(edge["kind"]) != "front":
			LapSpy_smial.lap("smial:423")
			continue
		LapSpy_smial.lap("smial:424")
		any = true
		LapSpy_smial.lap("smial:425")
		var out: Vector2 = edge["out"]
		LapSpy_smial.lap("smial:426")
		var along: Vector2 = ((edge["b"] as Vector2) - (edge["a"] as Vector2)).normalized()
		LapSpy_smial.lap("smial:427")
		var shoulder: float = WALL_OUT + 3.5
		LapSpy_smial.lap("smial:428")
		var a0: Vector2 = (edge["a"] as Vector2) + out * FACE_OUT
		LapSpy_smial.lap("smial:429")
		var b0: Vector2 = (edge["b"] as Vector2) + out * FACE_OUT
		LapSpy_smial.lap("smial:430")
		var spans: Array = [[a0 - along * shoulder, a0], [b0, b0 + along * shoulder]] if shoulders else [[a0, b0]]
		LapSpy_smial.lap("smial:431")
		for span: Array in spans:
			LapSpy_smial.lap("smial:432")
			front_strip(surface, span[0], span[1], out, pieces, edges, level)
	LapSpy_smial.lap("smial:433")
	return GpuReadback.made(surface) if any else null

## The fieldstone face from `a` to `b` (front_mesh()): ground to the hill's height just inside the cut, in half-unit steps.
static func front_strip(surface: SurfaceTool, a: Vector2, b: Vector2, out: Vector2, pieces: Array[Dictionary], edges: Array[Dictionary], level: float) -> void:
	LapSpy_smial.lap("smial:437")
	var length: float = a.distance_to(b)
	LapSpy_smial.lap("smial:438")
	var count: int = maxi(2, int(ceil(length / 0.5)))
	LapSpy_smial.lap("smial:439")
	for i: int in range(count):
		LapSpy_smial.lap("smial:440")
		var p: Vector2 = a.lerp(b, float(i) / count)
		LapSpy_smial.lap("smial:441")
		var q: Vector2 = a.lerp(b, float(i + 1) / count)
		# Just inside the cut, where the hill still stands.
		LapSpy_smial.lap("smial:443")
		var hp: float = height_at(p - out * 0.02, pieces, edges)
		LapSpy_smial.lap("smial:444")
		var hq: float = height_at(q - out * 0.02, pieces, edges)
		LapSpy_smial.lap("smial:445")
		if hp <= 0.01 and hq <= 0.01:
			LapSpy_smial.lap("smial:446")
			continue
		LapSpy_smial.lap("smial:447")
		var normal := Vector3(out.x, 0.0, out.y)
		LapSpy_smial.lap("smial:448")
		for corner: Vector3 in [Vector3(p.x, level, p.y), Vector3(q.x, level, q.y), Vector3(q.x, level + hq, q.y),
				Vector3(p.x, level, p.y), Vector3(q.x, level + hq, q.y), Vector3(p.x, level + hp, p.y)]:
			LapSpy_smial.lap("smial:450")
			surface.set_normal(normal)
			LapSpy_smial.lap("smial:451")
			surface.add_vertex(corner)

## Under the edge of the turf over an open side -- a way out other than the front -- a course of
## fieldstone from just under the tops of the walls up to the grass, so that the hill does not float
## over the wall and its doorway, which are the room's own and show below it.
static func eaves_mesh(pieces: Array[Dictionary], edges: Array[Dictionary], level: float) -> ArrayMesh:
	LapSpy_smial.lap("smial:457")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:458")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:459")
	var any: bool = false
	LapSpy_smial.lap("smial:460")
	for edge: Dictionary in edges:
		LapSpy_smial.lap("smial:461")
		if str(edge["kind"]) != "open":
			LapSpy_smial.lap("smial:462")
			continue
		LapSpy_smial.lap("smial:463")
		any = true
		LapSpy_smial.lap("smial:464")
		var out: Vector2 = edge["out"]
		LapSpy_smial.lap("smial:465")
		var along: Vector2 = ((edge["b"] as Vector2) - (edge["a"] as Vector2)).normalized()
		# Round the corners too, over the wall's thickness either way.
		LapSpy_smial.lap("smial:467")
		var a: Vector2 = (edge["a"] as Vector2) + out * WALL_OUT - along * WALL_OUT
		LapSpy_smial.lap("smial:468")
		var b: Vector2 = (edge["b"] as Vector2) + out * WALL_OUT + along * WALL_OUT
		LapSpy_smial.lap("smial:469")
		var count: int = maxi(2, int(ceil(a.distance_to(b) / 0.5)))
		LapSpy_smial.lap("smial:470")
		for i: int in range(count):
			LapSpy_smial.lap("smial:471")
			var p: Vector2 = a.lerp(b, float(i) / count)
			LapSpy_smial.lap("smial:472")
			var q: Vector2 = a.lerp(b, float(i + 1) / count)
			LapSpy_smial.lap("smial:473")
			var hp: float = height_at(p - out * 0.02, pieces, edges)
			LapSpy_smial.lap("smial:474")
			var hq: float = height_at(q - out * 0.02, pieces, edges)
			LapSpy_smial.lap("smial:475")
			if hp <= EAVES_LOW and hq <= EAVES_LOW:
				LapSpy_smial.lap("smial:476")
				continue
			LapSpy_smial.lap("smial:477")
			var normal := Vector3(out.x, 0.0, out.y)
			LapSpy_smial.lap("smial:478")
			for corner: Vector3 in [Vector3(p.x, level + EAVES_LOW, p.y), Vector3(q.x, level + EAVES_LOW, q.y), Vector3(q.x, level + hq, q.y),
					Vector3(p.x, level + EAVES_LOW, p.y), Vector3(q.x, level + hq, q.y), Vector3(p.x, level + hp, p.y)]:
				LapSpy_smial.lap("smial:480")
				surface.set_normal(normal)
				LapSpy_smial.lap("smial:481")
				surface.add_vertex(corner)
	LapSpy_smial.lap("smial:482")
	return GpuReadback.made(surface) if any else null

## How far along the face the door is in the face runs either way, for the windows to keep inside it.
static func face_reach(pieces: Array[Dictionary], edges: Array[Dictionary], door_at: Vector3, door_out: Vector3) -> float:
	LapSpy_smial.lap("smial:486")
	var along := Vector2(-door_out.z, door_out.x).normalized()
	LapSpy_smial.lap("smial:487")
	var at := Vector2(door_at.x, door_at.z) - Vector2(door_out.x, door_out.z).normalized() * 0.05
	LapSpy_smial.lap("smial:488")
	var reach: float = 0.0
	LapSpy_smial.lap("smial:489")
	for step: int in range(1, 20):
		LapSpy_smial.lap("smial:490")
		var p: Vector2 = at + along * step * 0.5
		LapSpy_smial.lap("smial:491")
		var q: Vector2 = at - along * step * 0.5
		LapSpy_smial.lap("smial:492")
		if height_at(p, pieces, edges) < 2.6 or height_at(q, pieces, edges) < 2.6:
			LapSpy_smial.lap("smial:493")
			break
		LapSpy_smial.lap("smial:494")
		reach = step * 0.5
	LapSpy_smial.lap("smial:495")
	return reach

## A round window either side of the door, where the face is wide enough: Quaternius's window
## (NatureKit "round_window"), its colours baked into its points, or a ring and a cross made here.
static func windows_mesh(door: Transform3D, reach: float) -> ArrayMesh:
	LapSpy_smial.lap("smial:500")
	if reach < 4.1:
		LapSpy_smial.lap("smial:501")
		return null
	LapSpy_smial.lap("smial:502")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:503")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:504")
	var piece: Mesh = NatureMeshes.mesh("round_window")
	LapSpy_smial.lap("smial:505")
	for x: float in [-3.0, 3.0]:
		LapSpy_smial.lap("smial:506")
		var place: Transform3D = door * Transform3D(Basis(), Vector3(x, DOOR_MIDDLE + 0.35, 0.04))
		LapSpy_smial.lap("smial:507")
		if piece != null:
			LapSpy_smial.lap("smial:508")
			var box: AABB = piece.get_aabb()
			LapSpy_smial.lap("smial:509")
			var across: float = 1.05 / maxf(box.size.x, 0.001)
			LapSpy_smial.lap("smial:510")
			var centre: Vector3 = box.get_center()
			LapSpy_smial.lap("smial:511")
			for index: int in range(piece.get_surface_count()):
				LapSpy_smial.lap("smial:512")
				var material := piece.surface_get_material(index) as BaseMaterial3D
				LapSpy_smial.lap("smial:513")
				var colour: Color = Palette.toned(material.albedo_color, 0.4) * Palette.COUNTRY if material != null else Color.WHITE
				LapSpy_smial.lap("smial:514")
				add_part(surface, piece, place * Transform3D(Basis().scaled(Vector3.ONE * across), -centre * across), colour, index)
		else:
			LapSpy_smial.lap("smial:516")
			var frame := ShapeLibrary.make_torus(0.42, 0.55, 16, 5)
			LapSpy_smial.lap("smial:517")
			add_part(surface, frame, place * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Color(0.45, 0.33, 0.22))
			LapSpy_smial.lap("smial:518")
			var pane := ShapeLibrary.make_cylinder(0.43, 0.43, 0.04, 16)
			LapSpy_smial.lap("smial:519")
			add_part(surface, pane, place * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.03)), Color(0.18, 0.2, 0.22))
	LapSpy_smial.lap("smial:520")
	return GpuReadback.made(surface)

## Adds one surface of `mesh` to `surface` at `place`, every point of it `colour`: SurfaceTool's own
## append_from keeps the colours a mesh has, which a shape made here has none of.
static func add_part(surface: SurfaceTool, mesh: Mesh, place: Transform3D, colour: Color, index: int = 0) -> void:
	LapSpy_smial.lap("smial:525")
	var arrays: Array = GpuReadback.arrays(mesh, index)
	LapSpy_smial.lap("smial:526")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_smial.lap("smial:527")
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	LapSpy_smial.lap("smial:528")
	var order: Variant = arrays[Mesh.ARRAY_INDEX]
	LapSpy_smial.lap("smial:529")
	var count: int = (order as PackedInt32Array).size() if order != null else points.size()
	LapSpy_smial.lap("smial:530")
	for k: int in range(count):
		LapSpy_smial.lap("smial:531")
		var i: int = (order as PackedInt32Array)[k] if order != null else k
		LapSpy_smial.lap("smial:532")
		surface.set_color(colour)
		LapSpy_smial.lap("smial:533")
		if normals != null:
			LapSpy_smial.lap("smial:534")
			surface.set_normal((place.basis * (normals as PackedVector3Array)[i]).normalized())
		LapSpy_smial.lap("smial:535")
		surface.add_vertex(place * points[i])

static func unit_box() -> Array:
	LapSpy_smial.lap("smial:538")
	return GpuReadback.arrays(ShapeLibrary.make_box(Vector3.ONE), 0)

static func add_box(surface: SurfaceTool, unit: Array, size: Vector3, place: Transform3D, colour: Color) -> void:
	LapSpy_smial.lap("smial:541")
	var points: PackedVector3Array = unit[Mesh.ARRAY_VERTEX]
	LapSpy_smial.lap("smial:542")
	var normals: PackedVector3Array = unit[Mesh.ARRAY_NORMAL]
	LapSpy_smial.lap("smial:543")
	for i: int in unit[Mesh.ARRAY_INDEX] as PackedInt32Array:
		LapSpy_smial.lap("smial:544")
		surface.set_color(colour)
		LapSpy_smial.lap("smial:545")
		surface.set_normal((place.basis * normals[i]).normalized())
		LapSpy_smial.lap("smial:546")
		surface.add_vertex(place * (points[i] * size))

## A little garden at the foot of the face: two round bushes, and clumps of flowers in muted yellow,
## white, purple and red either side of the step.
static func garden_mesh(door: Transform3D, rng: RandomNumberGenerator) -> ArrayMesh:
	LapSpy_smial.lap("smial:551")
	var surface := SurfaceTool.new()
	LapSpy_smial.lap("smial:552")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:553")
	var leaves := Color(0.3, 0.4, 0.24)
	# All within a step of the face: the garden is part of the lid, and a lid reaching further out would
	# stand in the way of whoever is in the room in front of the door.
	LapSpy_smial.lap("smial:556")
	for x: float in [-1.9 - rng.randf() * 0.5, 1.9 + rng.randf() * 0.5]:
		LapSpy_smial.lap("smial:557")
		var radius: float = rng.randf_range(0.4, 0.5)
		LapSpy_smial.lap("smial:558")
		var bush := ShapeLibrary.make_sphere(radius, radius * 1.6, 8, 4)
		LapSpy_smial.lap("smial:559")
		add_part(surface, bush, door * Transform3D(Basis(), Vector3(x, bush.radius * 0.7, 0.45)), leaves * rng.randf_range(0.85, 1.1))
	LapSpy_smial.lap("smial:560")
	var blooms: Array[Color] = [Color(0.86, 0.76, 0.38), Color(0.88, 0.86, 0.8), Color(0.55, 0.47, 0.66), Color(0.72, 0.32, 0.26)]
	LapSpy_smial.lap("smial:561")
	for i: int in range(10):
		LapSpy_smial.lap("smial:562")
		var side: float = -1.0 if i % 2 == 0 else 1.0
		LapSpy_smial.lap("smial:563")
		var at := Vector3(side * rng.randf_range(1.2, 3.8), 0.0, rng.randf_range(0.3, 0.8))
		LapSpy_smial.lap("smial:564")
		var stem := ShapeLibrary.make_sphere(0.16, 0.22, 6, 3)
		LapSpy_smial.lap("smial:565")
		add_part(surface, stem, door * Transform3D(Basis(), at + Vector3.UP * 0.1), leaves)
		LapSpy_smial.lap("smial:566")
		var bloom := ShapeLibrary.make_sphere(0.09, 0.14, 6, 3)
		LapSpy_smial.lap("smial:567")
		add_part(surface, bloom, door * Transform3D(Basis(), at + Vector3.UP * 0.24), blooms[rng.randi() % blooms.size()])
	LapSpy_smial.lap("smial:568")
	return GpuReadback.made(surface)

## Where the chimney stands: a point on the hill's top well in from every edge, or Vector3.INF where
## the hill has none.
static func chimney_spot(pieces: Array[Dictionary], edges: Array[Dictionary], rng: RandomNumberGenerator) -> Vector3:
	LapSpy_smial.lap("smial:573")
	for attempt: int in range(12):
		LapSpy_smial.lap("smial:574")
		var piece: Dictionary = pieces[rng.randi() % pieces.size()]
		LapSpy_smial.lap("smial:575")
		var rect: Rect2 = piece["rect"]
		LapSpy_smial.lap("smial:576")
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		LapSpy_smial.lap("smial:577")
		if float(nearest(p, pieces, edges)[0]) > 3.0:
			LapSpy_smial.lap("smial:578")
			return Vector3(p.x, 0.0, p.y)
	LapSpy_smial.lap("smial:579")
	return Vector3.INF


static func append_chimney(stone: SurfaceTool, pieces: Array[Dictionary], edges: Array[Dictionary],
		rng: RandomNumberGenerator, level: float) -> bool:
	LapSpy_smial.lap("smial:584")
	var chimney_at: Vector3 = chimney_spot(pieces, edges, rng)
	LapSpy_smial.lap("smial:585")
	if chimney_at == Vector3.INF:
		LapSpy_smial.lap("smial:586")
		return false
	LapSpy_smial.lap("smial:587")
	chimney_at.y = level + height_at(Vector2(chimney_at.x, chimney_at.z), pieces, edges)
	LapSpy_smial.lap("smial:588")
	stack_at(stone, chimney_at)
	LapSpy_smial.lap("smial:589")
	return true

static func chimney_top(pieces: Array[Dictionary], seed_key: String, level: float) -> Vector3:
	LapSpy_smial.lap("smial:592")
	var rng := RandomNumberGenerator.new()
	LapSpy_smial.lap("smial:593")
	rng.seed = ("smial:" + seed_key).hash()
	LapSpy_smial.lap("smial:594")
	var edges: Array[Dictionary] = exterior_edges(pieces)
	LapSpy_smial.lap("smial:595")
	var at := chimney_spot(pieces, edges, rng)
	LapSpy_smial.lap("smial:596")
	return at if at == Vector3.INF else Vector3(at.x, level + height_at(Vector2(at.x, at.z), pieces, edges) + POT_TOP, at.z)

static func stack_at(stone: SurfaceTool, at: Vector3) -> void:
	LapSpy_smial.lap("smial:599")
	var stack := ShapeLibrary.make_cylinder(0.34, 0.26, 1.9, 8)
	LapSpy_smial.lap("smial:600")
	GpuReadback.append(stone, stack, 0, Transform3D(Basis(), at + Vector3.UP * 0.5))
	LapSpy_smial.lap("smial:601")
	var pot := ShapeLibrary.make_cylinder(0.24, 0.2, 0.35, 8)
	LapSpy_smial.lap("smial:602")
	GpuReadback.append(stone, pot, 0, Transform3D(Basis(), at + Vector3.UP * 1.6))

static func hillside_chimney(pieces: Array[Dictionary], edges: Array[Dictionary], seed_key: String, level: float) -> Mesh:
	LapSpy_smial.lap("smial:605")
	var rng := RandomNumberGenerator.new()
	LapSpy_smial.lap("smial:606")
	rng.seed = ("smial:" + seed_key).hash()
	LapSpy_smial.lap("smial:607")
	var stone := SurfaceTool.new()
	LapSpy_smial.lap("smial:608")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:609")
	if not append_chimney(stone, pieces, edges, rng, level):
		LapSpy_smial.lap("smial:610")
		return null
	LapSpy_smial.lap("smial:611")
	stone.generate_normals()
	LapSpy_smial.lap("smial:612")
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
	LapSpy_smial.lap("smial:627")
	var albedo := MaterialLibrary.texture_layers(LandTable.GROUND_MAPS["gs_albedo_map"])
	LapSpy_smial.lap("smial:628")
	var normals := MaterialLibrary.texture_layers(LandTable.GROUND_MAPS["gs_normal_map"])
	LapSpy_smial.lap("smial:629")
	if albedo == null or normals == null:
		LapSpy_smial.lap("smial:630")
		return Palette.shade(null, colour, 1.0, 0.0, Palette.DETAIL_NONE)
	LapSpy_smial.lap("smial:631")
	var mean: Array[float] = []
	LapSpy_smial.lap("smial:632")
	mean.assign(CoverCodecs.LAYER_TABLE[CoverCodecs.LAYER_GRASS_SHORT])
	LapSpy_smial.lap("smial:633")
	var picture := Color(mean[0], mean[1], mean[2]).srgb_to_linear()
	LapSpy_smial.lap("smial:634")
	var wanted := colour.srgb_to_linear()
	LapSpy_smial.lap("smial:635")
	var tint := Color(wanted.r / picture.r, wanted.g / picture.g, wanted.b / picture.b).linear_to_srgb()
	LapSpy_smial.lap("smial:636")
	return MaterialLibrary.shaded_with(HouseScans.RELIEF_SHADER, {"albedo_height": albedo, "normal_rough": normals,
		"layer": float(CoverCodecs.LAYER_GRASS_SHORT), "metres": TURF_METRES, "tint": tint})

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_smial.lap("smial:640")
	var reach := {"front": Vector3.ONE * EAVES_OUT, "back": Vector3.ONE * 1.7, "ends": [1.7, 1.7]}
	LapSpy_smial.lap("smial:641")
	var beds := {"front": Vector3(-0.3, -0.3, -0.3), "back": Vector3(-1.6, -1.6, -1.6), "ends": [0.0, -1.0]}
	LapSpy_smial.lap("smial:642")
	var hill := ridge(2, [0.4, INF], beds, reach, 0.0, "warm")
	LapSpy_smial.lap("smial:643")
	var drawn: Array[Dictionary] = []
	LapSpy_smial.lap("smial:644")
	var skins: Array[Material] = [turf_material(Color("6f8a4a")), HouseScans.material_for("stone"), HouseScans.material_for("stone")]
	LapSpy_smial.lap("smial:645")
	for index: int in hill.size():
		LapSpy_smial.lap("smial:646")
		var view := MeshInstance3D.new()
		LapSpy_smial.lap("smial:647")
		view.mesh = hill[index]
		LapSpy_smial.lap("smial:648")
		view.material_override = skins[index]
		LapSpy_smial.lap("smial:649")
		drawn.append({"piece": view})
	LapSpy_smial.lap("smial:650")
	return drawn

static func banked(end: float, reach: float) -> bool:
	LapSpy_smial.lap("smial:653")
	return not is_finite(end) and reach > WALL_OUT

static func ridge_columns(ends: Array[float], sides: Array) -> Array[Vector4]:
	LapSpy_smial.lap("smial:656")
	var columns: Array[Vector4] = []
	LapSpy_smial.lap("smial:657")
	for i: int in RIDGE_STEPS + 1:
		LapSpy_smial.lap("smial:658")
		columns.append(Vector4(2.0 * float(i) / RIDGE_STEPS - 1.0, 0.0, 0.0, 0.0))
	LapSpy_smial.lap("smial:659")
	for side: int in 2:
		LapSpy_smial.lap("smial:660")
		var u := -1.0 if side == 0 else 1.0
		LapSpy_smial.lap("smial:661")
		var reach := TypedRead.num_of(sides[side])
		LapSpy_smial.lap("smial:662")
		var beyond: Array[Vector4] = []
		LapSpy_smial.lap("smial:663")
		if not is_finite(ends[side]) and reach > 0.0:
			LapSpy_smial.lap("smial:664")
			beyond.append(Vector4(u, minf(reach, WALL_OUT), 0.0, 0.0))
		LapSpy_smial.lap("smial:665")
		if banked(ends[side], reach):
			LapSpy_smial.lap("smial:666")
			beyond.append(Vector4(u, WALL_OUT, 0.0, 1.0))
			LapSpy_smial.lap("smial:667")
			for share: float in BANK_FALLS:
				LapSpy_smial.lap("smial:668")
				beyond.append(Vector4(u, lerpf(WALL_OUT, reach, share), smoothstep(0.0, 1.0, share), 1.0))
		LapSpy_smial.lap("smial:669")
		if side == 0:
			LapSpy_smial.lap("smial:670")
			beyond.reverse()
			LapSpy_smial.lap("smial:671")
			beyond.append_array(columns)
			LapSpy_smial.lap("smial:672")
			columns = beyond
		else:
			LapSpy_smial.lap("smial:674")
			columns.append_array(beyond)
	LapSpy_smial.lap("smial:675")
	return columns

static func _curtain(a: Vector3, b: Vector3, foot_a: float, foot_b: float) -> PackedVector3Array:
	LapSpy_smial.lap("smial:678")
	var low_a := Vector3(a.x, foot_a, a.z)
	LapSpy_smial.lap("smial:679")
	return PackedVector3Array([low_a, a, b, low_a, b, Vector3(b.x, foot_b, b.z)])

static func ridge(front: int, ends: Array[float], beds: Dictionary, reach: Dictionary, level: float, key: String) -> Array[Mesh]:
	LapSpy_smial.lap("smial:682")
	var out := RectIndex.side_normal(front)
	LapSpy_smial.lap("smial:683")
	var across := Vector3.UP.cross(out)
	LapSpy_smial.lap("smial:684")
	var half := Grid.SIZE * 0.5
	LapSpy_smial.lap("smial:685")
	var turf := SurfaceTool.new()
	LapSpy_smial.lap("smial:686")
	var stone := SurfaceTool.new()
	LapSpy_smial.lap("smial:687")
	var stack := SurfaceTool.new()
	LapSpy_smial.lap("smial:688")
	for tool: SurfaceTool in [turf, stone, stack]:
		LapSpy_smial.lap("smial:689")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_smial.lap("smial:690")
	var phase := float(key.hash() % 997) * 0.031
	LapSpy_smial.lap("smial:691")
	var crown := RIDGE_STEPS + 1
	LapSpy_smial.lap("smial:692")
	var rows := crown + 1 + BANK_FALLS.size()
	LapSpy_smial.lap("smial:693")
	var columns := ridge_columns(ends, reach["ends"])
	LapSpy_smial.lap("smial:694")
	var flue := 2.0 * (0.5 + (5.0 if key.hash() % 2 == 0 else -5.0) / RIDGE_STEPS) - 1.0
	LapSpy_smial.lap("smial:695")
	var eaves := level + EAVES_LOW
	LapSpy_smial.lap("smial:696")
	var points := PackedVector3Array()
	LapSpy_smial.lap("smial:697")
	var feet := PackedFloat32Array()
	LapSpy_smial.lap("smial:698")
	var caps := PackedVector3Array()
	LapSpy_smial.lap("smial:699")
	for i: int in columns.size():
		LapSpy_smial.lap("smial:700")
		var u := columns[i].x
		LapSpy_smial.lap("smial:701")
		var fall := columns[i].z
		LapSpy_smial.lap("smial:702")
		var side := 0 if u < 0.0 else 1
		LapSpy_smial.lap("smial:703")
		var joined := is_finite(ends[side])
		LapSpy_smial.lap("smial:704")
		var edge := smoothstep(0.44, 1.0, absf(u))
		LapSpy_smial.lap("smial:705")
		var x := u * half + signf(u) * columns[i].y
		LapSpy_smial.lap("smial:706")
		var rise := maxf(0.0, ends[side]) * edge if joined else 0.0
		LapSpy_smial.lap("smial:707")
		var hems: Array[float] = []
		LapSpy_smial.lap("smial:708")
		for run: Vector3 in [beds["front"], beds["back"]]:
			LapSpy_smial.lap("smial:709")
			hems.append(level + lerpf(run.y, run.x if side == 0 else run.z, edge) - HEM_SUNK)
		LapSpy_smial.lap("smial:710")
		var limits: Array[float] = []
		LapSpy_smial.lap("smial:711")
		for run: Vector3 in [reach["front"], reach["back"]]:
			LapSpy_smial.lap("smial:712")
			limits.append(half + lerpf(run.y, run.x if side == 0 else run.z, edge))
		LapSpy_smial.lap("smial:713")
		if columns[i].w > 0.0:
			LapSpy_smial.lap("smial:714")
			limits[0] = minf(limits[0], half + WALL_FACE)
		LapSpy_smial.lap("smial:715")
		var foot := level + float(beds["ends"][side]) - HEM_SUNK
		LapSpy_smial.lap("smial:716")
		feet.append(minf(foot, hems[0]))
		LapSpy_smial.lap("smial:717")
		var brow := bump(Vector2(x * 0.8, phase)) * (1.0 - edge)
		LapSpy_smial.lap("smial:718")
		var lip := level + EDGE_HEIGHT + rise + BROW_RISE * brow
		LapSpy_smial.lap("smial:719")
		var mouth := half + WALL_OUT
		LapSpy_smial.lap("smial:720")
		for j: int in range(rows):
			LapSpy_smial.lap("smial:721")
			var t := clampf(float(j - 1) / RIDGE_STEPS, 0.0, 1.0)
			LapSpy_smial.lap("smial:722")
			var depth := lerpf(mouth, -mouth, t)
			LapSpy_smial.lap("smial:723")
			var wave := lerpf(bump(Vector2(x * 0.68 + phase, depth * 0.74)), bump(Vector2(0.0, depth * 0.74)), edge)
			LapSpy_smial.lap("smial:724")
			var crest := sin(PI * pow(t, 1.18 + (wave - 0.5) * 0.32))
			LapSpy_smial.lap("smial:725")
			var spread := 1.0 if joined else 1.0 - 0.85 * edge
			LapSpy_smial.lap("smial:726")
			var y := lip + crest * spread * (RIDGE_RISE + (wave - 0.5) * RIDGE_ROLL * (1.0 - edge))
			LapSpy_smial.lap("smial:727")
			if j > crown:
				LapSpy_smial.lap("smial:728")
				var share := BANK_FALLS[j - crown - 1]
				LapSpy_smial.lap("smial:729")
				depth = -lerpf(mouth, maxf(mouth, limits[1]), share)
				LapSpy_smial.lap("smial:730")
				y = lerpf(lip, hems[1], smoothstep(0.0, 1.0, share))
			elif j > 0:
				LapSpy_smial.lap("smial:732")
				depth += (0.23 + 0.42 * brow) * (1.0 - smoothstep(0.0, 0.28, t))
			LapSpy_smial.lap("smial:733")
			y = lerpf(y, foot, fall) if j > 0 else eaves if fall == 0.0 else feet[i]
			LapSpy_smial.lap("smial:734")
			var point := across * x + out * clampf(depth, -limits[1], limits[0]) + Vector3.UP * y
			LapSpy_smial.lap("smial:735")
			points.append(point)
			LapSpy_smial.lap("smial:736")
			if j == FLUE_ROW and is_equal_approx(u, flue):
				LapSpy_smial.lap("smial:737")
				stack_at(stack, point)
			LapSpy_smial.lap("smial:738")
			var fleck := bump(Vector2(absf(x), depth) * 2.7)
			LapSpy_smial.lap("smial:739")
			turf.set_color((Color.WHITE * (0.8 + 0.12 * wave + 0.08 * fleck)).lerp(BARE, fall * 0.6))
			LapSpy_smial.lap("smial:740")
			turf.add_vertex(point)
			LapSpy_smial.lap("smial:741")
			if j == 1 and columns[i].w > 0.0 and fall == 0.0:
				LapSpy_smial.lap("smial:742")
				var inner := point - across * signf(u) * (WALL_OUT - WALL_FACE)
				LapSpy_smial.lap("smial:743")
				caps.append_array(_curtain(point if side == 0 else inner, inner if side == 0 else point, feet[i], feet[i]))
			LapSpy_smial.lap("smial:744")
			if i == 0 or j == 0:
				LapSpy_smial.lap("smial:745")
				continue
			LapSpy_smial.lap("smial:746")
			var k := points.size() - 1
			LapSpy_smial.lap("smial:747")
			var a := k - rows - 1
			LapSpy_smial.lap("smial:748")
			if j > 1:
				LapSpy_smial.lap("smial:749")
				for index: int in [a, a + 1, k, a, k, k - 1]:
					LapSpy_smial.lap("smial:750")
					turf.add_index(index)
			elif fall == 0.0 and columns[i - 1].z == 0.0:
				LapSpy_smial.lap("smial:752")
				for index: int in [a, a + 1, k, a, k, k - 1]:
					LapSpy_smial.lap("smial:753")
					stone.add_vertex(points[index])
			else:
				LapSpy_smial.lap("smial:755")
				caps.append_array(_curtain(points[a + 1], point, feet[i - 1], feet[i]))
	LapSpy_smial.lap("smial:756")
	turf.set_smooth_group(1)
	LapSpy_smial.lap("smial:757")
	for at: int in caps.size():
		LapSpy_smial.lap("smial:758")
		turf.set_color(BARE.lerp(Color.WHITE, 0.5))
		LapSpy_smial.lap("smial:759")
		turf.add_vertex(caps[at])
		LapSpy_smial.lap("smial:760")
		turf.add_index(points.size() + at)
	LapSpy_smial.lap("smial:761")
	for side: int in range(2):
		LapSpy_smial.lap("smial:762")
		if banked(ends[side], TypedRead.num_of(reach["ends"][side])):
			LapSpy_smial.lap("smial:763")
			continue
		LapSpy_smial.lap("smial:764")
		var start := 0 if side == 0 else (columns.size() - 1) * rows
		LapSpy_smial.lap("smial:765")
		for j: int in range(1, crown):
			LapSpy_smial.lap("smial:766")
			var a := points[start + j + side]
			LapSpy_smial.lap("smial:767")
			var b := points[start + j + 1 - side]
			LapSpy_smial.lap("smial:768")
			var inset := across * (0.04 if side == 0 else -0.04)
			LapSpy_smial.lap("smial:769")
			var foot_a := Vector3(a.x, minf(a.y, eaves), a.z) + inset
			LapSpy_smial.lap("smial:770")
			var foot_b := Vector3(b.x, minf(b.y, eaves), b.z) + inset
			LapSpy_smial.lap("smial:771")
			for corner: Vector3 in [a, foot_b, b, a, foot_a, foot_b]:
				LapSpy_smial.lap("smial:772")
				stone.add_vertex(corner)
		LapSpy_smial.lap("smial:773")
		if is_finite(ends[side]):
			LapSpy_smial.lap("smial:774")
			continue
		LapSpy_smial.lap("smial:775")
		var brink := points[start + crown]
		LapSpy_smial.lap("smial:776")
		var heel := Vector3(brink.x, points[start + rows - 1].y, brink.z) + out * (WALL_OUT - WALL_FACE)
		LapSpy_smial.lap("smial:777")
		for j: int in range(crown, rows - 1):
			LapSpy_smial.lap("smial:778")
			for corner: Vector3 in [points[start + j + side], heel, points[start + j + 1 - side]]:
				LapSpy_smial.lap("smial:779")
				stone.add_vertex(corner)
	LapSpy_smial.lap("smial:780")
	for tool: SurfaceTool in [turf, stone, stack]:
		LapSpy_smial.lap("smial:781")
		tool.generate_normals()
	LapSpy_smial.lap("smial:782")
	return [GpuReadback.made(turf), GpuReadback.made(stone), GpuReadback.made(stack)]
