class_name GroundWayBuilder
extends RefCounted
const LapSpy_ground_way_builder = preload("res://tools/lap_spy.gd")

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
## `rock`: the land's own rock where the room is natural (rock_for(), LandRock), which a ledge's rock, the treads of steps and laid
## stones are all drawn in under the land's relief light (land_lit()); null in a built room, whose treads are laid stone.
static func rock_for(view: MapRoomView, points: PackedVector3Array) -> Material:
	LapSpy_ground_way_builder.lap("ground_way_builder:31")
	if not view.natural_rock():
		LapSpy_ground_way_builder.lap("ground_way_builder:32")
		return null
	LapSpy_ground_way_builder.lap("ground_way_builder:33")
	return WayMaterial.over(LandRock.material(view, NatureKit.ROCK_TONES["cliff"], true, LandRock.family_of(view, points)), WayMaterial.rock_of(view.terrain))

static func trod() -> Color:
	LapSpy_ground_way_builder.lap("ground_way_builder:36")
	var worn: float = RoomWaysBuilder.WORN.get_luminance()
	LapSpy_ground_way_builder.lap("ground_way_builder:37")
	return Color(worn, worn, worn)

## The look a piece is drawn with (build()): its planned `look`, chosen `by` (GroundWays.look_of()'s look_by). In a built place (not
## `natural` rock: a town, a building, MapRoomView.natural_rock()) the rock's own looks (handholds, a cleft, stacked rocks, boulders)
## are a timber ladder and plain treads; a rope or iron rungs the room's words or a hand chose stay what the words say (ARCH.15, the
## user 2026-10-30: the look of a way comes from the room's words), drawn on the wall without the rock's handholds.
static func drawn_look(piece: String, look: String, natural: bool, by: String = "") -> String:
	LapSpy_ground_way_builder.lap("ground_way_builder:44")
	if not natural and look in ["holds", "crack", "scramble", "rope", "iron", "boulders"]:
		LapSpy_ground_way_builder.lap("ground_way_builder:45")
		if look in ["rope", "iron"] and by in ["words", "hand"]:
			LapSpy_ground_way_builder.lap("ground_way_builder:46")
			return look
		LapSpy_ground_way_builder.lap("ground_way_builder:47")
		return "ladder" if piece == "ladder" else "cut"
	LapSpy_ground_way_builder.lap("ground_way_builder:48")
	return look

## Whether room `id` is natural rock for its ways (MapRoomView.natural_rock(), from the catalogue alone): not a town's or a building's
## room, nor a room of a built space.
static func natural_room(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_ground_way_builder.lap("ground_way_builder:53")
	if BakedRooms.word(catalogue, id, "floor_terrain") in ["CITY", "INDOORS"]:
		LapSpy_ground_way_builder.lap("ground_way_builder:54")
		return false
	LapSpy_ground_way_builder.lap("ground_way_builder:55")
	return not catalogue.layout.family_of(catalogue.layout.space_of(id)) in WayShape.built_spaces()

static func looks(catalogue: MapCatalogue) -> Array[Dictionary]:
	LapSpy_ground_way_builder.lap("ground_way_builder:58")
	var rows: Array[Dictionary] = []
	LapSpy_ground_way_builder.lap("ground_way_builder:59")
	var ids: Array = catalogue.room_table.ids()
	LapSpy_ground_way_builder.lap("ground_way_builder:60")
	ids.sort()
	LapSpy_ground_way_builder.lap("ground_way_builder:61")
	for id: String in ids:
		LapSpy_ground_way_builder.lap("ground_way_builder:62")
		var placed: Dictionary = RoomAnchors.placed_ways(catalogue, id)
		LapSpy_ground_way_builder.lap("ground_way_builder:63")
		for direction: String in ["up", "down"]:
			LapSpy_ground_way_builder.lap("ground_way_builder:64")
			var anchor: Dictionary = placed.get(direction, {})
			LapSpy_ground_way_builder.lap("ground_way_builder:65")
			if not anchor.has("ground_way") or not bool(anchor.get("drawn_here", false)):
				LapSpy_ground_way_builder.lap("ground_way_builder:66")
				continue
			LapSpy_ground_way_builder.lap("ground_way_builder:67")
			var way: Dictionary = anchor["ground_way"]
			LapSpy_ground_way_builder.lap("ground_way_builder:68")
			var piece: String = str(way.get("piece", "arrow"))
			LapSpy_ground_way_builder.lap("ground_way_builder:69")
			if piece in ["arrow", "model", "rope"]:
				LapSpy_ground_way_builder.lap("ground_way_builder:70")
				continue
			LapSpy_ground_way_builder.lap("ground_way_builder:71")
			var lo: String = str(way.get("lo", id))
			LapSpy_ground_way_builder.lap("ground_way_builder:72")
			var hi: String = str(way.get("hi", id))
			LapSpy_ground_way_builder.lap("ground_way_builder:73")
			var mountain: bool = false
			LapSpy_ground_way_builder.lap("ground_way_builder:74")
			for end: String in [lo, hi]:
				LapSpy_ground_way_builder.lap("ground_way_builder:75")
				mountain = mountain or (catalogue.room_table.has(end) and BakedRooms.word(catalogue, end, "floor_terrain") in ["MOUNTAINS", "HILLS"])
			LapSpy_ground_way_builder.lap("ground_way_builder:76")
			rows.append({"pair": "%s|%s" % [lo, hi], "area": catalogue.field(id, "area", ""), "mountain": mountain, "piece": piece,
				"look": drawn_look(piece, str(way.get("look", "")), natural_room(catalogue, id), str(way.get("look_by", ""))), "look_by": str(way.get("look_by", "")),
				"planned": str(way.get("look", ""))})
	LapSpy_ground_way_builder.lap("ground_way_builder:79")
	return rows

static func build(parent: Node3D, points: PackedVector3Array, piece: String, faces: Array, width: float = WayShape.width(),
		course: PackedVector3Array = PackedVector3Array(), rock: Material = null, stages: Array = [], look: String = "",
		look_by: String = "", tint: Color = Color.WHITE, rope_across: Vector3 = Vector3.RIGHT, legs: Array = []) -> Node3D:
	LapSpy_ground_way_builder.lap("ground_way_builder:84")
	var node := Node3D.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:85")
	node.name = "GroundWay"
	LapSpy_ground_way_builder.lap("ground_way_builder:86")
	node.set_meta("piece", piece)
	LapSpy_ground_way_builder.lap("ground_way_builder:87")
	look = drawn_look(piece, look, rock != null, look_by)
	LapSpy_ground_way_builder.lap("ground_way_builder:88")
	node.set_meta("look", look)
	LapSpy_ground_way_builder.lap("ground_way_builder:89")
	parent.add_child(node)
	LapSpy_ground_way_builder.lap("ground_way_builder:90")
	if points.size() < 2 or piece == "arrow":
		LapSpy_ground_way_builder.lap("ground_way_builder:91")
		return node
	LapSpy_ground_way_builder.lap("ground_way_builder:92")
	var st := SurfaceTool.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:93")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_ground_way_builder.lap("ground_way_builder:94")
	var wood := SurfaceTool.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:95")
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_ground_way_builder.lap("ground_way_builder:96")
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	LapSpy_ground_way_builder.lap("ground_way_builder:97")
	var rough := SurfaceTool.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:98")
	rough.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_ground_way_builder.lap("ground_way_builder:99")
	var roughed: bool = false
	LapSpy_ground_way_builder.lap("ground_way_builder:100")
	match piece:
		"path":
			LapSpy_ground_way_builder.lap("ground_way_builder:102")
			stones(st, points, 0, points.size() - 1)
		"steps":
			LapSpy_ground_way_builder.lap("ground_way_builder:104")
			if look == "boulders":
				LapSpy_ground_way_builder.lap("ground_way_builder:105")
				boulder_steps(rough, points, width)
				LapSpy_ground_way_builder.lap("ground_way_builder:106")
				roughed = true
			elif rock != null:
				LapSpy_ground_way_builder.lap("ground_way_builder:108")
				steps(rough, points, width, trod(), true)
				LapSpy_ground_way_builder.lap("ground_way_builder:109")
				roughed = true
			else:
				LapSpy_ground_way_builder.lap("ground_way_builder:111")
				steps(st, points, width)
		"ladder", "ledge":
			LapSpy_ground_way_builder.lap("ground_way_builder:113")
			var whole: bool = false
			LapSpy_ground_way_builder.lap("ground_way_builder:114")
			for part: Array in parts(points, faces):
				LapSpy_ground_way_builder.lap("ground_way_builder:115")
				match str(part[0]):
					"climb":
						LapSpy_ground_way_builder.lap("ground_way_builder:117")
						if whole:
							LapSpy_ground_way_builder.lap("ground_way_builder:118")
							continue
						LapSpy_ground_way_builder.lap("ground_way_builder:119")
						whole = not stages.is_empty() or piece == "ledge" and course.size() >= 2
						LapSpy_ground_way_builder.lap("ground_way_builder:120")
						var ahead: Vector3 = ahead_of(points, int(part[1]), int(part[2]))
						LapSpy_ground_way_builder.lap("ground_way_builder:121")
						if piece == "ledge" and course.size() >= 2:
							LapSpy_ground_way_builder.lap("ground_way_builder:122")
							ledge(rough, course, legs)
							LapSpy_ground_way_builder.lap("ground_way_builder:123")
							roughed = true
						elif look in ["holds", "crack", "scramble", "rope", "iron"]:
							LapSpy_ground_way_builder.lap("ground_way_builder:125")
							var up: Array = stages if not stages.is_empty() else climb_stages(points, int(part[1]), int(part[2]))
							LapSpy_ground_way_builder.lap("ground_way_builder:126")
							roughed = true
							LapSpy_ground_way_builder.lap("ground_way_builder:127")
							if look == "scramble":
								LapSpy_ground_way_builder.lap("ground_way_builder:128")
								scramble_on(rough, up, ahead)
							elif rock != null:
								LapSpy_ground_way_builder.lap("ground_way_builder:130")
								holds_on(rough, up, 0.42 if look in ["holds", "crack"] else 0.85, ahead)
							LapSpy_ground_way_builder.lap("ground_way_builder:131")
							if look == "crack":
								LapSpy_ground_way_builder.lap("ground_way_builder:132")
								crack_on(rough, st, up, ahead)
							elif look == "rope":
								LapSpy_ground_way_builder.lap("ground_way_builder:134")
								rope_on(wood, up, m, ahead)
							elif look == "iron":
								LapSpy_ground_way_builder.lap("ground_way_builder:136")
								iron_on(wood, up, ahead)
						elif not stages.is_empty():
							LapSpy_ground_way_builder.lap("ground_way_builder:138")
							climb_on(st, stages, m, ahead)
						else:
							LapSpy_ground_way_builder.lap("ground_way_builder:140")
							climb(st, points, int(part[1]), int(part[2]), m)
					_:
						LapSpy_ground_way_builder.lap("ground_way_builder:142")
						if piece == "ledge":
							LapSpy_ground_way_builder.lap("ground_way_builder:143")
							scree(rough, points, int(part[1]), int(part[2]))
							LapSpy_ground_way_builder.lap("ground_way_builder:144")
							roughed = true
						elif str(part[0]) == "steps":
							LapSpy_ground_way_builder.lap("ground_way_builder:146")
							var flight := PackedVector3Array(points.slice(int(part[1]), int(part[2]) + 1))
							LapSpy_ground_way_builder.lap("ground_way_builder:147")
							if look == "boulders":
								LapSpy_ground_way_builder.lap("ground_way_builder:148")
								boulder_steps(rough, flight, width)
								LapSpy_ground_way_builder.lap("ground_way_builder:149")
								roughed = true
							elif rock != null:
								LapSpy_ground_way_builder.lap("ground_way_builder:151")
								steps(rough, flight, width, trod(), true)
								LapSpy_ground_way_builder.lap("ground_way_builder:152")
								roughed = true
							else:
								LapSpy_ground_way_builder.lap("ground_way_builder:154")
								steps(st, flight, width)
						else:
							LapSpy_ground_way_builder.lap("ground_way_builder:156")
							stones(st, points, int(part[1]), int(part[2]))
		"rope":
			LapSpy_ground_way_builder.lap("ground_way_builder:158")
			var high: Vector3 = points[0] if points[0].y >= points[points.size() - 1].y else points[points.size() - 1]
			LapSpy_ground_way_builder.lap("ground_way_builder:159")
			var low: Vector3 = points[points.size() - 1] if high == points[0] else points[0]
			LapSpy_ground_way_builder.lap("ground_way_builder:160")
			m.rope_ladder(high, Vector3(high.x, low.y, high.z), rope_across)
	LapSpy_ground_way_builder.lap("ground_way_builder:161")
	var stone: ShaderMaterial = WayMaterial.over(rock as ShaderMaterial, WayMaterial.ROCK) if rock is ShaderMaterial \
		else WayMaterial.plain(Color.WHITE, WayMaterial.STONE)
	LapSpy_ground_way_builder.lap("ground_way_builder:163")
	if roughed:
		LapSpy_ground_way_builder.lap("ground_way_builder:164")
		var rock_mesh: ArrayMesh = GpuReadback.made(rough)
		LapSpy_ground_way_builder.lap("ground_way_builder:165")
		if rock != null and rock_mesh.get_surface_count() > 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:166")
			var arrays: Array = GpuReadback.arrays(rock_mesh, 0)
			LapSpy_ground_way_builder.lap("ground_way_builder:167")
			land_lit(arrays)
			LapSpy_ground_way_builder.lap("ground_way_builder:168")
			rock_mesh = ArrayMesh.new()
			LapSpy_ground_way_builder.lap("ground_way_builder:169")
			GpuReadback.add_held(rock_mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
		LapSpy_ground_way_builder.lap("ground_way_builder:170")
		if rock_mesh.get_surface_count() > 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:171")
			var rock_view := MeshInstance3D.new()
			LapSpy_ground_way_builder.lap("ground_way_builder:172")
			rock_view.name = "Rock"
			LapSpy_ground_way_builder.lap("ground_way_builder:173")
			rock_view.mesh = rock_mesh
			LapSpy_ground_way_builder.lap("ground_way_builder:174")
			rock_view.material_override = stone
			LapSpy_ground_way_builder.lap("ground_way_builder:175")
			DrawReach.none(rock_view)
			LapSpy_ground_way_builder.lap("ground_way_builder:176")
			node.add_child(rock_view)
	LapSpy_ground_way_builder.lap("ground_way_builder:177")
	for part: Array in [[st, "Piece", stone], [wood, "Timber", WayMaterial.plain(tint, WayMaterial.TIMBER)]]:
		LapSpy_ground_way_builder.lap("ground_way_builder:178")
		var builder: SurfaceTool = part[0]
		LapSpy_ground_way_builder.lap("ground_way_builder:179")
		builder.generate_normals()
		LapSpy_ground_way_builder.lap("ground_way_builder:180")
		var mesh: ArrayMesh = GpuReadback.made(builder)
		LapSpy_ground_way_builder.lap("ground_way_builder:181")
		if builder == wood and m.timber_used:
			LapSpy_ground_way_builder.lap("ground_way_builder:182")
			GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(GpuReadback.made(m.timber), 0))
		LapSpy_ground_way_builder.lap("ground_way_builder:183")
		if mesh.get_surface_count() == 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:184")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:185")
		if builder == st and rock is ShaderMaterial:
			LapSpy_ground_way_builder.lap("ground_way_builder:186")
			mesh = as_rock(mesh)
		LapSpy_ground_way_builder.lap("ground_way_builder:187")
		var view := MeshInstance3D.new()
		LapSpy_ground_way_builder.lap("ground_way_builder:188")
		view.name = str(part[1])
		LapSpy_ground_way_builder.lap("ground_way_builder:189")
		view.mesh = mesh
		LapSpy_ground_way_builder.lap("ground_way_builder:190")
		view.material_override = part[2]
		LapSpy_ground_way_builder.lap("ground_way_builder:191")
		DrawReach.none(view)
		LapSpy_ground_way_builder.lap("ground_way_builder:192")
		node.add_child(view)
	LapSpy_ground_way_builder.lap("ground_way_builder:193")
	return node

## The laid stone of `mesh` (its vertex colours shades of STONE and TREAD) as shades of the rock it is drawn in, in natural rock
## (build()): each colour over STONE, no more than 1, so that a stone is the face's rock a shade lighter or darker, not that rock
## darkened by the stone's own grey (the off-screen pictures of FIX.272: dark slabs like holes in the rock).
static func as_rock(mesh: ArrayMesh) -> ArrayMesh:
	LapSpy_ground_way_builder.lap("ground_way_builder:199")
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	LapSpy_ground_way_builder.lap("ground_way_builder:200")
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	LapSpy_ground_way_builder.lap("ground_way_builder:201")
	for k: int in range(colours.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:202")
		var c: Color = colours[k]
		LapSpy_ground_way_builder.lap("ground_way_builder:203")
		colours[k] = Color(minf(c.r / STONE.r, 1.0), minf(c.g / STONE.g, 1.0), minf(c.b / STONE.b, 1.0), c.a)
	LapSpy_ground_way_builder.lap("ground_way_builder:204")
	arrays[Mesh.ARRAY_COLOR] = colours
	LapSpy_ground_way_builder.lap("ground_way_builder:205")
	land_lit(arrays)
	LapSpy_ground_way_builder.lap("ground_way_builder:206")
	var rock_mesh := ArrayMesh.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:207")
	GpuReadback.add_held(rock_mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_ground_way_builder.lap("ground_way_builder:208")
	return rock_mesh

## A way down's mouth in the land: a dark opening about MOUTH_RADIUS round at `centre` (the ground's height there) and the stones of its
## rim, as every way's end looks (WayMouth.land_mouth(), fact way.mouth). Named "Mouth".
const MOUTH_RADIUS: float = 1.1
static func mouth(parent: Node3D, centre: Vector3, dark: bool = true) -> Node3D:
	LapSpy_ground_way_builder.lap("ground_way_builder:214")
	return WayMouth.land_mouth(parent, centre, MOUTH_RADIUS, dark)

## The height of the profile at `along` units from its first point.
static func height_at(points: PackedVector3Array, along: float) -> float:
	LapSpy_ground_way_builder.lap("ground_way_builder:218")
	var walked: float = 0.0
	LapSpy_ground_way_builder.lap("ground_way_builder:219")
	for i: int in range(points.size() - 1):
		LapSpy_ground_way_builder.lap("ground_way_builder:220")
		var step: float = Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).length()
		LapSpy_ground_way_builder.lap("ground_way_builder:221")
		if walked + step >= along or i == points.size() - 2:
			LapSpy_ground_way_builder.lap("ground_way_builder:222")
			var t: float = clampf((along - walked) / maxf(step, 0.0001), 0.0, 1.0)
			LapSpy_ground_way_builder.lap("ground_way_builder:223")
			return lerpf(points[i].y, points[i + 1].y, t)
		LapSpy_ground_way_builder.lap("ground_way_builder:224")
		walked += step
	LapSpy_ground_way_builder.lap("ground_way_builder:225")
	return points[points.size() - 1].y

## Flat stones along the profile from point `first` to `last`, each at the ground under it.
static func stones(st: SurfaceTool, points: PackedVector3Array, first: int, last: int) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:229")
	if last <= first:
		LapSpy_ground_way_builder.lap("ground_way_builder:230")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:231")
	var a: Vector3 = points[first]
	LapSpy_ground_way_builder.lap("ground_way_builder:232")
	var b: Vector3 = points[last]
	LapSpy_ground_way_builder.lap("ground_way_builder:233")
	var flat := Vector2(b.x - a.x, b.z - a.z)
	LapSpy_ground_way_builder.lap("ground_way_builder:234")
	var run: float = flat.length()
	LapSpy_ground_way_builder.lap("ground_way_builder:235")
	if run < 0.3:
		LapSpy_ground_way_builder.lap("ground_way_builder:236")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:237")
	var along := Vector3(flat.x, 0.0, flat.y) / run
	LapSpy_ground_way_builder.lap("ground_way_builder:238")
	var count: int = maxi(int(run / STONE_EVERY), 1)
	LapSpy_ground_way_builder.lap("ground_way_builder:239")
	for k: int in range(count):
		LapSpy_ground_way_builder.lap("ground_way_builder:240")
		var t: float = (k + 0.5) / count
		LapSpy_ground_way_builder.lap("ground_way_builder:241")
		var at: Vector3 = a.lerp(b, t)
		LapSpy_ground_way_builder.lap("ground_way_builder:242")
		var sub := PackedVector3Array(points.slice(first, last + 1))
		LapSpy_ground_way_builder.lap("ground_way_builder:243")
		at.y = height_at(sub, t * run)
		LapSpy_ground_way_builder.lap("ground_way_builder:244")
		var jitter: float = 0.12 * sin(float(k) * 2.3 + a.x)
		LapSpy_ground_way_builder.lap("ground_way_builder:245")
		box(st, at + Vector3(along.z, 0.0, -along.x) * jitter + Vector3.UP * (STONE_SIZE.y * 0.5 - 0.05), along, STONE_SIZE, STONE.darkened(0.06 * (k % 3)))

static func steps(st: SurfaceTool, points: PackedVector3Array, width: float, colour: Color = TREAD, faceted: bool = false) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:248")
	var a: Vector3 = points[0]
	LapSpy_ground_way_builder.lap("ground_way_builder:249")
	var b: Vector3 = points[points.size() - 1]
	LapSpy_ground_way_builder.lap("ground_way_builder:250")
	var flat := Vector2(b.x - a.x, b.z - a.z)
	LapSpy_ground_way_builder.lap("ground_way_builder:251")
	var run: float = flat.length()
	LapSpy_ground_way_builder.lap("ground_way_builder:252")
	if run < 0.3:
		LapSpy_ground_way_builder.lap("ground_way_builder:253")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:254")
	var along := Vector3(flat.x, 0.0, flat.y) / run
	LapSpy_ground_way_builder.lap("ground_way_builder:255")
	var rise: float = absf(b.y - a.y)
	LapSpy_ground_way_builder.lap("ground_way_builder:256")
	var count: int = clampi(int(ceilf(rise / STEP_RISE)), 1, 64)
	LapSpy_ground_way_builder.lap("ground_way_builder:257")
	var depth: float = run / count
	LapSpy_ground_way_builder.lap("ground_way_builder:258")
	for k: int in range(count):
		LapSpy_ground_way_builder.lap("ground_way_builder:259")
		var from: float = k * depth
		LapSpy_ground_way_builder.lap("ground_way_builder:260")
		var to: float = (k + 1) * depth
		LapSpy_ground_way_builder.lap("ground_way_builder:261")
		var top: float = height_at(points, (from + to) * 0.5) + SurfaceRank.offset(SurfaceRank.Layer.TRACK)
		LapSpy_ground_way_builder.lap("ground_way_builder:262")
		var low: float = minf(height_at(points, from), height_at(points, to))
		LapSpy_ground_way_builder.lap("ground_way_builder:263")
		var bottom: float = minf(low, top) - SINK
		LapSpy_ground_way_builder.lap("ground_way_builder:264")
		var middle: Vector3 = a + along * ((from + to) * 0.5)
		LapSpy_ground_way_builder.lap("ground_way_builder:265")
		middle.y = (top + bottom) * 0.5
		LapSpy_ground_way_builder.lap("ground_way_builder:266")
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
## tone (trod()). Blocks of rock stand along the lip here and there. The section wanders by the distance along the course and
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
	LapSpy_ground_way_builder.lap("ground_way_builder:298")
	var sections: Array = []
	LapSpy_ground_way_builder.lap("ground_way_builder:299")
	if course.size() < 4:
		LapSpy_ground_way_builder.lap("ground_way_builder:300")
		return sections
	LapSpy_ground_way_builder.lap("ground_way_builder:301")
	var foot: Vector3 = course[0]
	LapSpy_ground_way_builder.lap("ground_way_builder:302")
	var top: Vector3 = course[course.size() - 1]
	LapSpy_ground_way_builder.lap("ground_way_builder:303")
	var out := Vector3(foot.x - top.x, 0.0, foot.z - top.z)
	LapSpy_ground_way_builder.lap("ground_way_builder:304")
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	LapSpy_ground_way_builder.lap("ground_way_builder:305")
	var along: float = 0.0
	LapSpy_ground_way_builder.lap("ground_way_builder:306")
	var room: Array[PackedFloat64Array] = LedgeShelf.room(course, legs)
	LapSpy_ground_way_builder.lap("ground_way_builder:307")
	for i: int in range(1, course.size() - 1):
		LapSpy_ground_way_builder.lap("ground_way_builder:308")
		var p: Vector3 = course[i]
		LapSpy_ground_way_builder.lap("ground_way_builder:309")
		if i > 1:
			LapSpy_ground_way_builder.lap("ground_way_builder:310")
			along += Vector2(p.x - course[i - 1].x, p.z - course[i - 1].z).length()
		LapSpy_ground_way_builder.lap("ground_way_builder:311")
		sections.append([p - out * (WayShape.ledge_into() + room[i - 1][0]), p, along, out, room[i - 1], i - 1])
	LapSpy_ground_way_builder.lap("ground_way_builder:312")
	return sections

## A section no walk cuts back (ledge_cut()'s `room`).
const LEDGE_WHOLE: Array[float] = [0.0, LedgeShelf.FREE, LedgeShelf.FREE, LedgeShelf.FREE, LedgeShelf.FREE, LedgeShelf.FREE]
## The points of a section worn down to a ramp where someone steps up onto the shelf over its outer edge (ledge_cut()): each the share of the ramp's
## drop at the tread's edge that it takes, and how far under that it stays, so that the underside keeps under the ramp.
const LEDGE_RAMPED: Dictionary[int, Vector2] = {0: Vector2(1.0, 0.1), 1: Vector2(1.0, 0.0), 2: Vector2(1.0, 0.0), 3: Vector2(1.0, 0.0), 4: Vector2(0.6, 0.0), 12: Vector2(0.8, 0.1)}

## The thirteen points of a ledge's section at course point `p` (ledge()), a closed ring, outer foot first, cut back to `room`: the way it stands
## out, and the most the rock may reach out, down, up at the cheek, up at the lip and up at the tread's outer edge. `seat` is the tread's number.
static func ledge_cut(p: Vector3, out: Vector3, along: float, room := PackedFloat64Array(LEDGE_WHOLE), seat: int = 0) -> Array[Vector3]:
	LapSpy_ground_way_builder.lap("ground_way_builder:323")
	var tread: float = lerpf(LEDGE_TREAD.x, LEDGE_TREAD.y, smooth(along, 1.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:324")
	var cheek: float = lerpf(LEDGE_CHEEK.x, LEDGE_CHEEK.y, smooth(along, 2.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:325")
	var notch: float = lerpf(LEDGE_NOTCH.x, LEDGE_NOTCH.y, smooth(along, 3.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:326")
	var shape: Array = [
		[LEDGE_HALF, -LEDGE_UNDER.x], [LEDGE_HALF + 0.05, cheek * 0.5 - 0.35], [tread + 0.35, cheek], [tread, 0.0], [tread * 0.5, -0.03],
		[0.0, -0.05], [-tread * 0.5, -0.03], [-tread, 0.0], [-(tread + 0.3), notch], [-WayShape.ledge_into(), notch * 0.85],
		[-(WayShape.ledge_into() + 0.7), -0.9], [-(WayShape.ledge_into() + 0.7), -LEDGE_UNDER.z], [0.2, -LEDGE_UNDER.y]]
	LapSpy_ground_way_builder.lap("ground_way_builder:330")
	var points: Array[Vector3] = []
	LapSpy_ground_way_builder.lap("ground_way_builder:331")
	for k: int in range(shape.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:332")
		var rough: float = 0.06 if k >= 3 and k <= 7 else (0.28 if k <= 1 else 0.18)
		LapSpy_ground_way_builder.lap("ground_way_builder:333")
		var x: float = float(shape[k][0]) + (hashed(seat * shape.size() + k, 31.0) - 0.5) * 2.0 * rough
		LapSpy_ground_way_builder.lap("ground_way_builder:334")
		var y: float = float(shape[k][1]) + (hashed(seat * shape.size() + k, 37.0) - 0.5) * 2.0 * rough
		LapSpy_ground_way_builder.lap("ground_way_builder:335")
		x = minf(x - (room[0] if k >= 9 and k <= 11 else 0.0), room[1])
		LapSpy_ground_way_builder.lap("ground_way_builder:336")
		if k in [1, 2]:
			LapSpy_ground_way_builder.lap("ground_way_builder:337")
			y = minf(y, room[4])
		LapSpy_ground_way_builder.lap("ground_way_builder:338")
		if k in [8, 9]:
			LapSpy_ground_way_builder.lap("ground_way_builder:339")
			y = minf(y, room[3])
		elif k in [0, 1, 11, 12]:
			LapSpy_ground_way_builder.lap("ground_way_builder:341")
			y = maxf(y, -room[2])
		elif k == 10:
			LapSpy_ground_way_builder.lap("ground_way_builder:343")
			y = maxf(y, -room[2] * 0.5)
		LapSpy_ground_way_builder.lap("ground_way_builder:344")
		if LEDGE_RAMPED.has(k):
			LapSpy_ground_way_builder.lap("ground_way_builder:345")
			y = minf(y, room[5] * LEDGE_RAMPED[k].x - LEDGE_RAMPED[k].y)
		LapSpy_ground_way_builder.lap("ground_way_builder:346")
		points.append(p + out * x + Vector3.UP * y)
	LapSpy_ground_way_builder.lap("ground_way_builder:347")
	return points

## The two legs of a ledge's way record in the frame of room `id`, as its course (build()'s `legs`); none where it has none.
static func local_legs(layout: MapLayout, id: String, way: Dictionary) -> Array:
	LapSpy_ground_way_builder.lap("ground_way_builder:351")
	var legs: Array = []
	LapSpy_ground_way_builder.lap("ground_way_builder:352")
	for leg: PackedVector3Array in way.get("legs", []):
		LapSpy_ground_way_builder.lap("ground_way_builder:353")
		legs.append(WayShape.local_points(layout, id, leg))
	LapSpy_ground_way_builder.lap("ground_way_builder:354")
	return legs

static func ledge(st: SurfaceTool, course: PackedVector3Array, legs: Array = []) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:357")
	var sections: Array = ledge_sections(course, legs)
	LapSpy_ground_way_builder.lap("ground_way_builder:358")
	if sections.size() < 2:
		LapSpy_ground_way_builder.lap("ground_way_builder:359")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:360")
	var cuts: Array = []
	LapSpy_ground_way_builder.lap("ground_way_builder:361")
	for section: Array in sections:
		LapSpy_ground_way_builder.lap("ground_way_builder:362")
		cuts.append(ledge_cut(section[1], section[3], float(section[2]), section[4], int(section[5])))
	LapSpy_ground_way_builder.lap("ground_way_builder:363")
	var out: Vector3 = sections[0][3]
	LapSpy_ground_way_builder.lap("ground_way_builder:364")
	var lanes: Vector3 = out.cross(Vector3.UP)
	LapSpy_ground_way_builder.lap("ground_way_builder:365")
	var before: bool = false
	LapSpy_ground_way_builder.lap("ground_way_builder:366")
	for i: int in range(cuts.size() - 1):
		LapSpy_ground_way_builder.lap("ground_way_builder:367")
		var a: Array[Vector3] = cuts[i]
		LapSpy_ground_way_builder.lap("ground_way_builder:368")
		var b: Array[Vector3] = cuts[i + 1]
		LapSpy_ground_way_builder.lap("ground_way_builder:369")
		var along: float = float(sections[i][2])
		LapSpy_ground_way_builder.lap("ground_way_builder:370")
		var turn: int = i * a.size()
		LapSpy_ground_way_builder.lap("ground_way_builder:371")
		var turned: bool = ((sections[i + 1][1] as Vector3) - (sections[i][1] as Vector3)).dot(lanes) > 0.0
		LapSpy_ground_way_builder.lap("ground_way_builder:372")
		if i == 0 or turned != before:
			LapSpy_ground_way_builder.lap("ground_way_builder:373")
			ledge_end(st, a, lanes, before if i > 0 else not turned)
		LapSpy_ground_way_builder.lap("ground_way_builder:374")
		before = turned
		LapSpy_ground_way_builder.lap("ground_way_builder:375")
		for k: int in range(a.size()):
			LapSpy_ground_way_builder.lap("ground_way_builder:376")
			var next: int = (k + 1) % a.size()
			LapSpy_ground_way_builder.lap("ground_way_builder:377")
			var walked: bool = k >= 3 and k <= 6
			# A shade of its own, but in the rock's strata (by the height, slowly along the course) more than by the facet, and only a
			# little warmer or cooler: the facets broke into a checkerboard of brown and blue-grey squares (round 4's captures, E25).
			LapSpy_ground_way_builder.lap("ground_way_builder:380")
			var strata: float = smooth((a[k].y + b[k].y) * 0.5 * 1.7 + along * 0.15, 50.0)
			LapSpy_ground_way_builder.lap("ground_way_builder:381")
			var shade: float = lerpf(0.68, 1.0, strata * 0.6 + hashed(turn + k, 41.0) * 0.4)
			LapSpy_ground_way_builder.lap("ground_way_builder:382")
			var warm: float = (smooth(along * 0.4, 47.0) - 0.5) * 0.05
			LapSpy_ground_way_builder.lap("ground_way_builder:383")
			var colour: Color = (trod() if walked else Color.WHITE) * shade
			LapSpy_ground_way_builder.lap("ground_way_builder:384")
			colour = Color(colour.r * (1.0 + warm), colour.g, colour.b * (1.0 - warm), 1.0)
			# Cut now one way and now the other, so that the facets do not line up.
			LapSpy_ground_way_builder.lap("ground_way_builder:386")
			if hashed(turn + k, 43.0) < 0.5:
				LapSpy_ground_way_builder.lap("ground_way_builder:387")
				wound(st, a[k], a[next], b[next], turned, colour)
				LapSpy_ground_way_builder.lap("ground_way_builder:388")
				wound(st, a[k], b[next], b[k], turned, colour)
			else:
				LapSpy_ground_way_builder.lap("ground_way_builder:390")
				wound(st, a[k], a[next], b[k], turned, colour)
				LapSpy_ground_way_builder.lap("ground_way_builder:391")
				wound(st, a[next], b[next], b[k], turned, colour)
	LapSpy_ground_way_builder.lap("ground_way_builder:392")
	ledge_end(st, cuts[cuts.size() - 1], lanes, before)
	# Blocks of rock on the lip, here and there, none like the next.
	LapSpy_ground_way_builder.lap("ground_way_builder:394")
	for block: Dictionary in ledge_blocks(sections, cuts):
		LapSpy_ground_way_builder.lap("ground_way_builder:395")
		lump(st, block["at"], block["size"], block["yaw"], Color.WHITE * float(block["shade"]))

static func ledge_end(st: SurfaceTool, cut: Array[Vector3], lanes: Vector3, turned: bool) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:398")
	var left: Array[Vector3] = cut.duplicate()
	LapSpy_ground_way_builder.lap("ground_way_builder:399")
	while left.size() > 2:
		LapSpy_ground_way_builder.lap("ground_way_builder:400")
		var best: int = 0
		LapSpy_ground_way_builder.lap("ground_way_builder:401")
		var least: float = INF
		LapSpy_ground_way_builder.lap("ground_way_builder:402")
		for j: int in range(left.size()):
			LapSpy_ground_way_builder.lap("ground_way_builder:403")
			var a: Vector3 = left[j - 1]
			LapSpy_ground_way_builder.lap("ground_way_builder:404")
			var b: Vector3 = left[j]
			LapSpy_ground_way_builder.lap("ground_way_builder:405")
			var c: Vector3 = left[(j + 1) % left.size()]
			LapSpy_ground_way_builder.lap("ground_way_builder:406")
			var wide: float = (b - a).cross(c - a).dot(lanes)
			LapSpy_ground_way_builder.lap("ground_way_builder:407")
			var free: bool = true
			LapSpy_ground_way_builder.lap("ground_way_builder:408")
			for p: Vector3 in left:
				LapSpy_ground_way_builder.lap("ground_way_builder:409")
				free = free and not ((b - a).cross(p - a).dot(lanes) > 0.0 and (c - b).cross(p - b).dot(lanes) > 0.0 and (a - c).cross(p - c).dot(lanes) > 0.0)
			LapSpy_ground_way_builder.lap("ground_way_builder:410")
			var rank: float = -1.0 if absf(wide) < 0.0001 else (INF if wide < 0.0 else (0.0 if free else wide))
			LapSpy_ground_way_builder.lap("ground_way_builder:411")
			if rank < least:
				LapSpy_ground_way_builder.lap("ground_way_builder:412")
				least = rank
				LapSpy_ground_way_builder.lap("ground_way_builder:413")
				best = j
		LapSpy_ground_way_builder.lap("ground_way_builder:414")
		wound(st, left[best - 1], left[best], left[(best + 1) % left.size()], turned, Color.WHITE * 0.9)
		LapSpy_ground_way_builder.lap("ground_way_builder:415")
		left.remove_at(best)

## The blocks on a ledge's lip (ledge()), each {"at", "size", "yaw", "shade"}: none where the rock is cut back for the walk, and none so wide that,
## however its corners are pulled (LUMP_PULL), it reaches the body of whoever walks its own lane.
static func ledge_blocks(sections: Array, cuts: Array) -> Array[Dictionary]:
	LapSpy_ground_way_builder.lap("ground_way_builder:420")
	var blocks: Array[Dictionary] = []
	LapSpy_ground_way_builder.lap("ground_way_builder:421")
	var next_at: float = LEDGE_BLOCK_EVERY * (0.3 + 0.7 * smooth(0.0, 6.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:422")
	for i: int in range(cuts.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:423")
		var along: float = float(sections[i][2])
		LapSpy_ground_way_builder.lap("ground_way_builder:424")
		var room: PackedFloat64Array = sections[i][4]
		LapSpy_ground_way_builder.lap("ground_way_builder:425")
		if along < next_at or minf(room[1], room[4]) < LedgeShelf.FREE:
			LapSpy_ground_way_builder.lap("ground_way_builder:426")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:427")
		next_at = along + LEDGE_BLOCK_EVERY * (0.6 + 0.8 * smooth(along, 7.0))
		LapSpy_ground_way_builder.lap("ground_way_builder:428")
		var lip: Vector3 = (cuts[i] as Array[Vector3])[2]
		LapSpy_ground_way_builder.lap("ground_way_builder:429")
		var size := Vector3(lerpf(0.35, 0.75, smooth(along, 8.0)), lerpf(0.3, 0.6, smooth(along, 9.0)), lerpf(0.4, 0.9, smooth(along, 10.0)))
		LapSpy_ground_way_builder.lap("ground_way_builder:430")
		var clear: float = (lip - (sections[i][1] as Vector3)).dot(sections[i][3]) - LedgeShelf.BODY
		LapSpy_ground_way_builder.lap("ground_way_builder:431")
		size *= minf(1.0, clear / (LUMP_PULL.y * 0.5 * Vector2(size.x, size.z).length()))
		LapSpy_ground_way_builder.lap("ground_way_builder:432")
		blocks.append({"at": lip + Vector3.UP * size.y * 0.2, "size": size, "yaw": smooth(along, 11.0) * TAU, "shade": lerpf(0.82, 0.95, smooth(along, 12.0))})
	LapSpy_ground_way_builder.lap("ground_way_builder:433")
	return blocks

## A ledge's rock in the land's (build()): each vertex's colour -- a facet's shade, a little warmer or cooler -- times the land's
## relief light on its triangle's own normal, as MapRoomView.cliff_colour() lights a cliff's facet at the full tone "cliff" beside steep land, so that a
## ledge drawn in the face's material at that tone stands in the rock of the land round it. `arrays` a mesh's surface of facets (three
## vertices a triangle, wound as facet() winds them), changed in place.
static func land_lit(arrays: Array) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:440")
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_ground_way_builder.lap("ground_way_builder:441")
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	LapSpy_ground_way_builder.lap("ground_way_builder:442")
	if colours.size() != vertices.size():
		LapSpy_ground_way_builder.lap("ground_way_builder:443")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:444")
	for t: int in range(0, vertices.size() - 2, 3):
		LapSpy_ground_way_builder.lap("ground_way_builder:445")
		var own: Vector3 = -(vertices[t + 1] - vertices[t]).cross(vertices[t + 2] - vertices[t])
		LapSpy_ground_way_builder.lap("ground_way_builder:446")
		if own.length() < 0.000001:
			LapSpy_ground_way_builder.lap("ground_way_builder:447")
			continue
		# On its own normal, as a cliff's facet beside steep land is (MapRoomView.lean_of(1.0)): a ledge is cut in a steep face.
		LapSpy_ground_way_builder.lap("ground_way_builder:449")
		var land: Color = RoomCliffs.cliff_colour(1.0, RoomCliffs.relief_normal(own.normalized(), RoomCliffs.lean_of(1.0)), 1.0, 1.0)
		LapSpy_ground_way_builder.lap("ground_way_builder:450")
		for k: int in range(3):
			LapSpy_ground_way_builder.lap("ground_way_builder:451")
			var c: Color = colours[t + k]
			LapSpy_ground_way_builder.lap("ground_way_builder:452")
			colours[t + k] = Color(c.r * land.r, c.g * land.g, c.b * land.b, c.a)
	LapSpy_ground_way_builder.lap("ground_way_builder:453")
	arrays[Mesh.ARRAY_COLOR] = colours

## One facet of rock: wound to face `toward`, its normal its own leaned up toward the sun (RoomWaysBuilder.lit_normal()), as the
## face's rock is lit, so that a facet turned from the sun is a shade darker and not black; no UV of its own (the face's rock reads the
## texture's corner); `colour` its shade.
static func facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3, colour: Color) -> void:
	# Godot's front faces wind clockwise: the cross product of the order laid points away from the front.
	LapSpy_ground_way_builder.lap("ground_way_builder:460")
	wound(st, a, b, c, (b - a).cross(c - a).dot(toward) > 0.0, colour)

static func wound(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, turned: bool, colour: Color) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:463")
	var normal: Vector3 = (b - a).cross(c - a)
	LapSpy_ground_way_builder.lap("ground_way_builder:464")
	if normal.length() < 0.000001:
		LapSpy_ground_way_builder.lap("ground_way_builder:465")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:466")
	if turned:
		LapSpy_ground_way_builder.lap("ground_way_builder:467")
		var swap: Vector3 = b
		LapSpy_ground_way_builder.lap("ground_way_builder:468")
		b = c
		LapSpy_ground_way_builder.lap("ground_way_builder:469")
		c = swap
		LapSpy_ground_way_builder.lap("ground_way_builder:470")
		normal = -normal
	LapSpy_ground_way_builder.lap("ground_way_builder:471")
	st.set_normal(RoomWaysBuilder.lit_normal(-normal.normalized()))
	LapSpy_ground_way_builder.lap("ground_way_builder:472")
	st.set_color(colour)
	LapSpy_ground_way_builder.lap("ground_way_builder:473")
	for point: Vector3 in [a, b, c]:
		LapSpy_ground_way_builder.lap("ground_way_builder:474")
		st.add_vertex(point)

## How far along a course the ledge's wander turns (smooth()).
const LEDGE_WANDER: float = 1.8

## A slow wander in [0, 1] by the distance `along` a course, one turn in about LEDGE_WANDER, its own for each `salt`.
static func smooth(along: float, salt: float) -> float:
	LapSpy_ground_way_builder.lap("ground_way_builder:481")
	var x: float = along / LEDGE_WANDER
	LapSpy_ground_way_builder.lap("ground_way_builder:482")
	var whole: float = floorf(x)
	LapSpy_ground_way_builder.lap("ground_way_builder:483")
	var part: float = x - whole
	LapSpy_ground_way_builder.lap("ground_way_builder:484")
	part = part * part * (3.0 - 2.0 * part)
	LapSpy_ground_way_builder.lap("ground_way_builder:485")
	return lerpf(hashed(whole, salt), hashed(whole + 1.0, salt), part)

static func hashed(n: float, salt: float) -> float:
	LapSpy_ground_way_builder.lap("ground_way_builder:488")
	var h: float = sin(n * 127.1 + salt * 311.7) * 43758.5453
	LapSpy_ground_way_builder.lap("ground_way_builder:489")
	return h - floorf(h)

## Scree and stones along the profile from point `first` to `last` (a ledge's foot and head): lumps of rock of every size, sunk in
## the ground under them.
static func scree(st: SurfaceTool, points: PackedVector3Array, first: int, last: int) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:494")
	if last <= first:
		LapSpy_ground_way_builder.lap("ground_way_builder:495")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:496")
	for i: int in range(first, last):
		LapSpy_ground_way_builder.lap("ground_way_builder:497")
		var a: Vector3 = points[i]
		LapSpy_ground_way_builder.lap("ground_way_builder:498")
		var b: Vector3 = points[i + 1]
		LapSpy_ground_way_builder.lap("ground_way_builder:499")
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
		LapSpy_ground_way_builder.lap("ground_way_builder:500")
		var across: Vector3 = along.normalized().cross(Vector3.UP) if along.length() > 0.01 else Vector3.RIGHT
		LapSpy_ground_way_builder.lap("ground_way_builder:501")
		for k: int in range(2):
			LapSpy_ground_way_builder.lap("ground_way_builder:502")
			var t: float = (k + noise(a, 10.0 + k)) * 0.5
			LapSpy_ground_way_builder.lap("ground_way_builder:503")
			var at: Vector3 = a.lerp(b, t) + across * (noise(a, 12.0 + k) - 0.5) * WayShape.width()
			LapSpy_ground_way_builder.lap("ground_way_builder:504")
			var size := Vector3(lerpf(0.3, 0.8, noise(at, 14.0)), lerpf(0.15, 0.4, noise(at, 15.0)), lerpf(0.3, 0.75, noise(at, 16.0)))
			LapSpy_ground_way_builder.lap("ground_way_builder:505")
			lump(st, at + Vector3.DOWN * size.y * 0.2, size, noise(at, 17.0) * TAU, Color.WHITE * lerpf(0.8, 0.95, noise(at, 18.0)))

## A number in [0, 1) from a point and a salt: the same for the same point, seeded, no two neighbours alike.
static func noise(p: Vector3, salt: float) -> float:
	LapSpy_ground_way_builder.lap("ground_way_builder:509")
	var h: float = sin(p.x * 12.9898 + p.z * 78.233 + p.y * 37.719 + salt * 19.19) * 43758.5453
	LapSpy_ground_way_builder.lap("ground_way_builder:510")
	return h - floorf(h)

## How far a lump's corner is pulled in or out, as a share of its half size.
const LUMP_PULL := Vector2(0.65, 1.1)

## A lump of rock: a box of `size` turned `yaw`, each corner pulled in or out a little, so that no two are alike; in facets (facet()).
static func lump(st: SurfaceTool, centre: Vector3, size: Vector3, yaw: float, colour: Color) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:517")
	var basis := Basis(Vector3.UP, yaw)
	LapSpy_ground_way_builder.lap("ground_way_builder:518")
	var corners: Array[Vector3] = []
	LapSpy_ground_way_builder.lap("ground_way_builder:519")
	for k: int in range(8):
		LapSpy_ground_way_builder.lap("ground_way_builder:520")
		var local := Vector3((1.0 if k & 1 else -1.0) * size.x, (1.0 if k & 2 else -1.0) * size.y, (1.0 if k & 4 else -1.0) * size.z) * 0.5
		LapSpy_ground_way_builder.lap("ground_way_builder:521")
		var pull: float = lerpf(LUMP_PULL.x, LUMP_PULL.y, noise(centre + local, 20.0 + k))
		LapSpy_ground_way_builder.lap("ground_way_builder:522")
		corners.append(centre + basis * (local * pull))
	LapSpy_ground_way_builder.lap("ground_way_builder:523")
	var faces: Array = [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	LapSpy_ground_way_builder.lap("ground_way_builder:524")
	for f: Array in faces:
		LapSpy_ground_way_builder.lap("ground_way_builder:525")
		var p0: Vector3 = corners[f[0]]
		LapSpy_ground_way_builder.lap("ground_way_builder:526")
		var p1: Vector3 = corners[f[1]]
		LapSpy_ground_way_builder.lap("ground_way_builder:527")
		var p2: Vector3 = corners[f[2]]
		LapSpy_ground_way_builder.lap("ground_way_builder:528")
		var p3: Vector3 = corners[f[3]]
		LapSpy_ground_way_builder.lap("ground_way_builder:529")
		var away: Vector3 = (p0 + p1 + p2 + p3) * 0.25 - centre
		LapSpy_ground_way_builder.lap("ground_way_builder:530")
		var shade: Color = colour * lerpf(0.88, 1.0, noise(p0, 21.0))
		LapSpy_ground_way_builder.lap("ground_way_builder:531")
		shade.a = 1.0
		LapSpy_ground_way_builder.lap("ground_way_builder:532")
		facet(st, p0, p1, p2, away, shade)
		LapSpy_ground_way_builder.lap("ground_way_builder:533")
		facet(st, p0, p2, p3, away, shade)

static func parts(points: PackedVector3Array, faces: Array) -> Array:
	LapSpy_ground_way_builder.lap("ground_way_builder:536")
	var result: Array = []
	LapSpy_ground_way_builder.lap("ground_way_builder:537")
	var at: int = 0
	LapSpy_ground_way_builder.lap("ground_way_builder:538")
	var ordered: Array = faces.duplicate()
	LapSpy_ground_way_builder.lap("ground_way_builder:539")
	ordered.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	LapSpy_ground_way_builder.lap("ground_way_builder:540")
	for face: Array in ordered:
		LapSpy_ground_way_builder.lap("ground_way_builder:541")
		var first: int = clampi(int(face[0]), at, points.size() - 1)
		LapSpy_ground_way_builder.lap("ground_way_builder:542")
		var last: int = clampi(int(face[1]), first, points.size() - 1)
		LapSpy_ground_way_builder.lap("ground_way_builder:543")
		if last <= first:
			LapSpy_ground_way_builder.lap("ground_way_builder:544")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:545")
		if first > at:
			LapSpy_ground_way_builder.lap("ground_way_builder:546")
			result.append([walk_kind(points, at, first), at, first])
		LapSpy_ground_way_builder.lap("ground_way_builder:547")
		result.append(["climb", first, last])
		LapSpy_ground_way_builder.lap("ground_way_builder:548")
		at = last
	LapSpy_ground_way_builder.lap("ground_way_builder:549")
	if at < points.size() - 1:
		LapSpy_ground_way_builder.lap("ground_way_builder:550")
		result.append([walk_kind(points, at, points.size() - 1), at, points.size() - 1])
	LapSpy_ground_way_builder.lap("ground_way_builder:551")
	return result

static func walk_kind(points: PackedVector3Array, first: int, last: int) -> String:
	LapSpy_ground_way_builder.lap("ground_way_builder:554")
	for i: int in range(first, last):
		LapSpy_ground_way_builder.lap("ground_way_builder:555")
		var run: float = Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).length()
		LapSpy_ground_way_builder.lap("ground_way_builder:556")
		if absf(points[i + 1].y - points[i].y) > WayShape.path_grade() * maxf(run, 0.05):
			LapSpy_ground_way_builder.lap("ground_way_builder:557")
			return "steps"
	LapSpy_ground_way_builder.lap("ground_way_builder:558")
	return "stones"

## The ladders up the face of the profile from point `first` to `last` (review 2026-10-18 point 24 and E13: the whole face, never a
## ladder ending in the air, never bare face between two): [foot, top] of each, from the foot of the face up. A ladder rises no more
## than LADDER_MOST; each joint is a point of the face (a ledge stands there, climb()), so each ladder's top and the next one's foot
## are on the face; each ladder's top stands at its point and its foot leans out from the face as far as it takes to keep FACE_CLEAR
## off every point of the face between, LEAN_MOST at most (a ladder ends below a bulge and the next one goes on from there).
static func climb_stages(points: PackedVector3Array, first: int, last: int) -> Array:
	LapSpy_ground_way_builder.lap("ground_way_builder:566")
	var order: Array[int] = []
	LapSpy_ground_way_builder.lap("ground_way_builder:567")
	for i: int in range(first, last + 1):
		LapSpy_ground_way_builder.lap("ground_way_builder:568")
		order.append(i)
	LapSpy_ground_way_builder.lap("ground_way_builder:569")
	if points[last].y < points[first].y:
		LapSpy_ground_way_builder.lap("ground_way_builder:570")
		order.reverse()
	LapSpy_ground_way_builder.lap("ground_way_builder:571")
	var low: Vector3 = points[order[0]]
	LapSpy_ground_way_builder.lap("ground_way_builder:572")
	var high: Vector3 = points[order[order.size() - 1]]
	LapSpy_ground_way_builder.lap("ground_way_builder:573")
	var level := Vector2(high.x - low.x, high.z - low.z)
	# Out from the face: toward the foot, along the way's line (the profile is a straight line seen from above).
	LapSpy_ground_way_builder.lap("ground_way_builder:575")
	var out: Vector2 = -level.normalized() if level.length() > 0.01 else Vector2(0.0, 1.0)
	# The face's points, foot first; a sheer stretch between two of them rising more than a ladder may is cut at heights between.
	LapSpy_ground_way_builder.lap("ground_way_builder:577")
	var face := PackedVector3Array()
	LapSpy_ground_way_builder.lap("ground_way_builder:578")
	for k: int in range(order.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:579")
		var p: Vector3 = points[order[k]]
		LapSpy_ground_way_builder.lap("ground_way_builder:580")
		if k > 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:581")
			var below: Vector3 = face[face.size() - 1]
			LapSpy_ground_way_builder.lap("ground_way_builder:582")
			var cuts: int = int(ceilf((p.y - below.y) / LADDER_MOST)) - 1
			LapSpy_ground_way_builder.lap("ground_way_builder:583")
			for c: int in range(1, cuts + 1):
				LapSpy_ground_way_builder.lap("ground_way_builder:584")
				face.append(below.lerp(p, float(c) / (cuts + 1)))
		LapSpy_ground_way_builder.lap("ground_way_builder:585")
		face.append(p)
	LapSpy_ground_way_builder.lap("ground_way_builder:586")
	var stages: Array = []
	LapSpy_ground_way_builder.lap("ground_way_builder:587")
	var from: int = 0
	LapSpy_ground_way_builder.lap("ground_way_builder:588")
	while from < face.size() - 1:
		# As far up the face as one ladder may reach, and no further than its foot may stand off the face (LEAN_MOST): a bulging face
		# takes shorter ladders, each against it.
		LapSpy_ground_way_builder.lap("ground_way_builder:591")
		var to: int = from + 1
		LapSpy_ground_way_builder.lap("ground_way_builder:592")
		while to + 1 < face.size() and face[to + 1].y - face[from].y <= LADDER_MOST and lean_for(face, from, to + 1, out) <= LEAN_MOST:
			LapSpy_ground_way_builder.lap("ground_way_builder:593")
			to += 1
		LapSpy_ground_way_builder.lap("ground_way_builder:594")
		var lean: float = lean_for(face, from, to, out)
		LapSpy_ground_way_builder.lap("ground_way_builder:595")
		var foot: Vector3 = face[from]
		LapSpy_ground_way_builder.lap("ground_way_builder:596")
		stages.append([Vector3(foot.x + out.x * lean, foot.y, foot.z + out.y * lean), face[to]])
		LapSpy_ground_way_builder.lap("ground_way_builder:597")
		from = to
	LapSpy_ground_way_builder.lap("ground_way_builder:598")
	return stages

## How far out from the face a ladder from the face's point `from` up to `to` must stand its foot (climb_stages()) for its line to keep
## FACE_CLEAR in front of every point between, `out` the way off the face, level.
static func lean_for(face: PackedVector3Array, from: int, to: int, out: Vector2) -> float:
	LapSpy_ground_way_builder.lap("ground_way_builder:603")
	var foot: Vector3 = face[from]
	LapSpy_ground_way_builder.lap("ground_way_builder:604")
	var top: Vector3 = face[to]
	LapSpy_ground_way_builder.lap("ground_way_builder:605")
	var lean: float = 0.0
	LapSpy_ground_way_builder.lap("ground_way_builder:606")
	for k: int in range(from + 1, to):
		LapSpy_ground_way_builder.lap("ground_way_builder:607")
		var p: Vector3 = face[k]
		LapSpy_ground_way_builder.lap("ground_way_builder:608")
		var f: float = clampf((p.y - foot.y) / maxf(top.y - foot.y, 0.001), 0.0, 0.999)
		# Out-distance of the line foot-top at that point's height, and of the point, from the top (positive: out off the face).
		LapSpy_ground_way_builder.lap("ground_way_builder:610")
		var line_out: float = Vector2(foot.x - top.x, foot.z - top.z).dot(out) * (1.0 - f)
		LapSpy_ground_way_builder.lap("ground_way_builder:611")
		var point_out: float = Vector2(p.x - top.x, p.z - top.z).dot(out)
		LapSpy_ground_way_builder.lap("ground_way_builder:612")
		lean = maxf(lean, (point_out + FACE_CLEAR - line_out) / (1.0 - f))
	LapSpy_ground_way_builder.lap("ground_way_builder:613")
	return lean

static func ahead_of(points: PackedVector3Array, first: int, last: int) -> Vector3:
	LapSpy_ground_way_builder.lap("ground_way_builder:616")
	var level := Vector3(points[last].x - points[first].x, 0.0, points[last].z - points[first].z)
	LapSpy_ground_way_builder.lap("ground_way_builder:617")
	if points[last].y < points[first].y:
		LapSpy_ground_way_builder.lap("ground_way_builder:618")
		level = -level
	LapSpy_ground_way_builder.lap("ground_way_builder:619")
	return level.normalized() if level.length() > 0.01 else Vector3.FORWARD

static func into_cliff(stages: Array, k: int, ahead: Vector3 = Vector3.FORWARD) -> Vector3:
	LapSpy_ground_way_builder.lap("ground_way_builder:622")
	var into: Vector3 = ahead
	LapSpy_ground_way_builder.lap("ground_way_builder:623")
	var best: int = 2 * stages.size()
	LapSpy_ground_way_builder.lap("ground_way_builder:624")
	for j: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:625")
		var up: Vector3 = stages[j][1] - stages[j][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:626")
		var level := Vector3(up.x, 0.0, up.z)
		LapSpy_ground_way_builder.lap("ground_way_builder:627")
		if level.length() <= 0.01:
			LapSpy_ground_way_builder.lap("ground_way_builder:628")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:629")
		var cost: int = absi(j - k)
		LapSpy_ground_way_builder.lap("ground_way_builder:630")
		for i: int in range(mini(j, k), maxi(j, k)):
			LapSpy_ground_way_builder.lap("ground_way_builder:631")
			if not (stages[i][1] as Vector3).is_equal_approx(stages[i + 1][0]):
				LapSpy_ground_way_builder.lap("ground_way_builder:632")
				cost += stages.size()
				LapSpy_ground_way_builder.lap("ground_way_builder:633")
				break
		LapSpy_ground_way_builder.lap("ground_way_builder:634")
		if cost < best:
			LapSpy_ground_way_builder.lap("ground_way_builder:635")
			best = cost
			LapSpy_ground_way_builder.lap("ground_way_builder:636")
			into = level.normalized()
	LapSpy_ground_way_builder.lap("ground_way_builder:637")
	return into

static func climb(st: SurfaceTool, points: PackedVector3Array, first: int, last: int, m: RoomWaysBuilder.Mesher) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:640")
	var stages: Array = climb_stages(points, first, last)
	LapSpy_ground_way_builder.lap("ground_way_builder:641")
	var ahead: Vector3 = ahead_of(points, first, last)
	LapSpy_ground_way_builder.lap("ground_way_builder:642")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:643")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:644")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:645")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:646")
		ladder(m, foot, top, into)
		LapSpy_ground_way_builder.lap("ground_way_builder:647")
		if k > 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:648")
			var joint: Vector3 = stages[k - 1][1]
			LapSpy_ground_way_builder.lap("ground_way_builder:649")
			var out := Vector3(foot.x - joint.x, 0.0, foot.z - joint.z)
			LapSpy_ground_way_builder.lap("ground_way_builder:650")
			var along: Vector3 = -into
			LapSpy_ground_way_builder.lap("ground_way_builder:651")
			var depth: float = out.length() + LEDGE_SIZE.z
			LapSpy_ground_way_builder.lap("ground_way_builder:652")
			box(st, joint + along * (depth * 0.5 - 0.15) + Vector3.DOWN * (LEDGE_SIZE.y * 0.5), along,
				Vector3(LEDGE_SIZE.x, LEDGE_SIZE.y, depth + 0.3), STONE.darkened(0.08))

static func climb_on(st: SurfaceTool, stages: Array, m: RoomWaysBuilder.Mesher, ahead: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:656")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:657")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:658")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:659")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:660")
		ladder(m, foot, top, into)
		LapSpy_ground_way_builder.lap("ground_way_builder:661")
		if k > 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:662")
			var along: Vector3 = -into
			LapSpy_ground_way_builder.lap("ground_way_builder:663")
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

static func holds_on(st: SurfaceTool, stages: Array, every: float, ahead: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:676")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:677")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:678")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:679")
		var up: Vector3 = top - foot
		LapSpy_ground_way_builder.lap("ground_way_builder:680")
		var length: float = up.length()
		LapSpy_ground_way_builder.lap("ground_way_builder:681")
		if length < 0.2:
			LapSpy_ground_way_builder.lap("ground_way_builder:682")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:683")
		var axis: Vector3 = up / length
		LapSpy_ground_way_builder.lap("ground_way_builder:684")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:685")
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		LapSpy_ground_way_builder.lap("ground_way_builder:686")
		var yaw: float = atan2(into.x, into.z)
		LapSpy_ground_way_builder.lap("ground_way_builder:687")
		var count: int = maxi(int(length / every), 1)
		LapSpy_ground_way_builder.lap("ground_way_builder:688")
		for i: int in range(count):
			LapSpy_ground_way_builder.lap("ground_way_builder:689")
			var at: Vector3 = foot + axis * ((i + 0.5) * length / count)
			LapSpy_ground_way_builder.lap("ground_way_builder:690")
			var side: float = (1.0 if i % 2 == 0 else -1.0) * HOLD_SPREAD * lerpf(0.6, 1.3, noise(at, 30.0))
			LapSpy_ground_way_builder.lap("ground_way_builder:691")
			var size: Vector3 = HOLD_SIZE * lerpf(0.75, 1.35, noise(at, 31.0))
			LapSpy_ground_way_builder.lap("ground_way_builder:692")
			lump(st, at + across * side + into * HOLD_INTO, size, yaw + (noise(at, 32.0) - 0.5) * 0.8, Color.WHITE * lerpf(0.85, 1.0, noise(at, 33.0)))
		LapSpy_ground_way_builder.lap("ground_way_builder:693")
		var rests: int = int(length / HOLD_REST)
		LapSpy_ground_way_builder.lap("ground_way_builder:694")
		for i: int in range(1, rests + 1):
			LapSpy_ground_way_builder.lap("ground_way_builder:695")
			var at: Vector3 = foot + axis * (i * length / (rests + 1))
			LapSpy_ground_way_builder.lap("ground_way_builder:696")
			lump(st, at + across * (noise(at, 34.0) - 0.5) * 0.4, Vector3(lerpf(0.9, 1.3, noise(at, 35.0)), 0.22, 0.55), yaw, Color.WHITE * 0.9)
		LapSpy_ground_way_builder.lap("ground_way_builder:697")
		if k > 0:
			LapSpy_ground_way_builder.lap("ground_way_builder:698")
			lump(st, foot + into * 0.25 + Vector3.DOWN * 0.12, Vector3(1.1, 0.32, 0.7), yaw, Color.WHITE * 0.85)

## A cleft up each stage (FEAT.103 "crack"): two cheeks of rock standing out of the face either side of the climb's line, and a dark
## slot between them behind the holds (in the plain mesh, its colour its own).
const CRACK_DARK := Color(0.09, 0.08, 0.08)
static func crack_on(rock: SurfaceTool, st: SurfaceTool, stages: Array, ahead: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:704")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:705")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:706")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:707")
		var up: Vector3 = top - foot
		LapSpy_ground_way_builder.lap("ground_way_builder:708")
		var length: float = up.length()
		LapSpy_ground_way_builder.lap("ground_way_builder:709")
		if length < 0.4:
			LapSpy_ground_way_builder.lap("ground_way_builder:710")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:711")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:712")
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		LapSpy_ground_way_builder.lap("ground_way_builder:713")
		var yaw: float = atan2(into.x, into.z)
		LapSpy_ground_way_builder.lap("ground_way_builder:714")
		var pieces: int = maxi(int(length / 1.2), 1)
		LapSpy_ground_way_builder.lap("ground_way_builder:715")
		for i: int in range(pieces):
			LapSpy_ground_way_builder.lap("ground_way_builder:716")
			var at: Vector3 = foot.lerp(top, (i + 0.5) / pieces) + into * 0.05
			LapSpy_ground_way_builder.lap("ground_way_builder:717")
			for sign: float in [-1.0, 1.0]:
				LapSpy_ground_way_builder.lap("ground_way_builder:718")
				lump(rock, at + across * sign * lerpf(0.55, 0.7, noise(at, 50.0 + sign)), Vector3(0.35, length / pieces * 1.15, 0.6),
					yaw + (noise(at, 52.0 + sign) - 0.5) * 0.3, Color.WHITE * lerpf(0.72, 0.85, noise(at, 54.0 + sign)))
		LapSpy_ground_way_builder.lap("ground_way_builder:720")
		box(st, foot.lerp(top, 0.5) + into * 0.3, into, Vector3(0.7, length, 0.08), CRACK_DARK)

static func scramble_on(st: SurfaceTool, stages: Array, ahead: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:723")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:724")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:725")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:726")
		var up: Vector3 = top - foot
		LapSpy_ground_way_builder.lap("ground_way_builder:727")
		var length: float = up.length()
		LapSpy_ground_way_builder.lap("ground_way_builder:728")
		if length < 0.2:
			LapSpy_ground_way_builder.lap("ground_way_builder:729")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:730")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:731")
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		LapSpy_ground_way_builder.lap("ground_way_builder:732")
		var yaw: float = atan2(into.x, into.z)
		LapSpy_ground_way_builder.lap("ground_way_builder:733")
		var count: int = maxi(int(ceilf(absf(up.y) / 0.6)), 1)
		LapSpy_ground_way_builder.lap("ground_way_builder:734")
		for i: int in range(count):
			LapSpy_ground_way_builder.lap("ground_way_builder:735")
			var at: Vector3 = foot.lerp(top, (i + 0.4) / count)
			LapSpy_ground_way_builder.lap("ground_way_builder:736")
			var size := Vector3(lerpf(1.2, 1.9, noise(at, 60.0)), lerpf(0.6, 1.0, noise(at, 61.0)), lerpf(0.9, 1.4, noise(at, 62.0)))
			LapSpy_ground_way_builder.lap("ground_way_builder:737")
			lump(st, at + across * (noise(at, 63.0) - 0.5) * 0.5 + into * 0.15, size, yaw + (noise(at, 64.0) - 0.5) * 1.2,
				Color.WHITE * lerpf(0.78, 0.93, noise(at, 65.0)))

static func rope_on(st: SurfaceTool, stages: Array, m: RoomWaysBuilder.Mesher, ahead: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:741")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:742")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:743")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:744")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:745")
		var middle: Vector3 = foot.lerp(top, 0.5) - into * 0.08
		LapSpy_ground_way_builder.lap("ground_way_builder:746")
		m.rope(top, middle)
		LapSpy_ground_way_builder.lap("ground_way_builder:747")
		m.rope(middle, foot)
		LapSpy_ground_way_builder.lap("ground_way_builder:748")
		bar(st, top - into * 0.05, top + into * 0.3, 0.07, IRON)
		LapSpy_ground_way_builder.lap("ground_way_builder:749")
		bar(st, top + Vector3.UP * 0.08, top + Vector3.DOWN * 0.08, 0.1, IRON)
	LapSpy_ground_way_builder.lap("ground_way_builder:750")
	if not stages.is_empty():
		LapSpy_ground_way_builder.lap("ground_way_builder:751")
		var head: Vector3 = stages[stages.size() - 1][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:752")
		bar(st, head, head + Vector3.UP * 0.55, 0.09, IRON)

static func iron_on(st: SurfaceTool, stages: Array, ahead: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:755")
	for k: int in range(stages.size()):
		LapSpy_ground_way_builder.lap("ground_way_builder:756")
		var foot: Vector3 = stages[k][0]
		LapSpy_ground_way_builder.lap("ground_way_builder:757")
		var top: Vector3 = stages[k][1]
		LapSpy_ground_way_builder.lap("ground_way_builder:758")
		var up: Vector3 = top - foot
		LapSpy_ground_way_builder.lap("ground_way_builder:759")
		var length: float = up.length()
		LapSpy_ground_way_builder.lap("ground_way_builder:760")
		if length < 0.2:
			LapSpy_ground_way_builder.lap("ground_way_builder:761")
			continue
		LapSpy_ground_way_builder.lap("ground_way_builder:762")
		var axis: Vector3 = up / length
		LapSpy_ground_way_builder.lap("ground_way_builder:763")
		var into: Vector3 = into_cliff(stages, k, ahead)
		LapSpy_ground_way_builder.lap("ground_way_builder:764")
		var across: Vector3 = into.cross(Vector3.UP).normalized()
		LapSpy_ground_way_builder.lap("ground_way_builder:765")
		var count: int = maxi(int(length / (RUNG_EVERY * 1.2)), 1)
		LapSpy_ground_way_builder.lap("ground_way_builder:766")
		for i: int in range(1, count + 1):
			LapSpy_ground_way_builder.lap("ground_way_builder:767")
			var at: Vector3 = foot + axis * (i * length / (count + 1))
			LapSpy_ground_way_builder.lap("ground_way_builder:768")
			var left: Vector3 = at - across * 0.25
			LapSpy_ground_way_builder.lap("ground_way_builder:769")
			var right: Vector3 = at + across * 0.25
			LapSpy_ground_way_builder.lap("ground_way_builder:770")
			bar(st, left, right, 0.06, IRON)
			LapSpy_ground_way_builder.lap("ground_way_builder:771")
			bar(st, left, left + into * 0.25, 0.06, IRON)
			LapSpy_ground_way_builder.lap("ground_way_builder:772")
			bar(st, right, right + into * 0.25, 0.06, IRON)

## Rocks laid as steps up the profile (FEAT.103 "boulders"): a lump for each rise of about STEP_RISE * 1.5, its top at the profile's
## height there, wandering left and right of the line and turned a little, sunk into the ground under it. Into the rock's mesh.
static func boulder_steps(st: SurfaceTool, points: PackedVector3Array, width: float) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:777")
	var a: Vector3 = points[0]
	LapSpy_ground_way_builder.lap("ground_way_builder:778")
	var b: Vector3 = points[points.size() - 1]
	LapSpy_ground_way_builder.lap("ground_way_builder:779")
	var flat := Vector2(b.x - a.x, b.z - a.z)
	LapSpy_ground_way_builder.lap("ground_way_builder:780")
	var run: float = flat.length()
	LapSpy_ground_way_builder.lap("ground_way_builder:781")
	if run < 0.3:
		LapSpy_ground_way_builder.lap("ground_way_builder:782")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:783")
	var along := Vector3(flat.x, 0.0, flat.y) / run
	LapSpy_ground_way_builder.lap("ground_way_builder:784")
	var across: Vector3 = along.cross(Vector3.UP).normalized()
	LapSpy_ground_way_builder.lap("ground_way_builder:785")
	var yaw: float = atan2(along.x, along.z)
	LapSpy_ground_way_builder.lap("ground_way_builder:786")
	var count: int = clampi(int(ceilf(absf(b.y - a.y) / (STEP_RISE * 1.25))), 1, 64)
	LapSpy_ground_way_builder.lap("ground_way_builder:787")
	var depth: float = run / count
	LapSpy_ground_way_builder.lap("ground_way_builder:788")
	for k: int in range(count):
		LapSpy_ground_way_builder.lap("ground_way_builder:789")
		var from: float = k * depth
		LapSpy_ground_way_builder.lap("ground_way_builder:790")
		var to: float = (k + 1) * depth
		LapSpy_ground_way_builder.lap("ground_way_builder:791")
		var top: float = height_at(points, (from + to) * 0.5)
		LapSpy_ground_way_builder.lap("ground_way_builder:792")
		var low: float = minf(height_at(points, from), height_at(points, to))
		LapSpy_ground_way_builder.lap("ground_way_builder:793")
		var body: float = maxf(top - low, 0.1) + SINK
		LapSpy_ground_way_builder.lap("ground_way_builder:794")
		var middle: Vector3 = a + along * ((from + to) * 0.5)
		LapSpy_ground_way_builder.lap("ground_way_builder:795")
		var size := Vector3(width * lerpf(0.8, 1.15, noise(middle, 40.0)), body, depth * lerpf(1.3, 1.7, noise(middle, 41.0)))
		LapSpy_ground_way_builder.lap("ground_way_builder:796")
		middle += across * (noise(middle, 42.0) - 0.5) * width * 0.45
		LapSpy_ground_way_builder.lap("ground_way_builder:797")
		middle.y = top - body * 0.5
		LapSpy_ground_way_builder.lap("ground_way_builder:798")
		lump(st, middle, size, yaw + (noise(middle, 43.0) - 0.5) * 0.6, Color.WHITE * lerpf(0.8, 0.95, noise(middle, 44.0)))

static func ladder(m: RoomWaysBuilder.Mesher, foot: Vector3, top: Vector3, into: Vector3) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:801")
	var up: Vector3 = top - foot
	LapSpy_ground_way_builder.lap("ground_way_builder:802")
	if up.length() < 0.2:
		LapSpy_ground_way_builder.lap("ground_way_builder:803")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:804")
	var across: Vector3 = into.cross(Vector3.UP).normalized()
	LapSpy_ground_way_builder.lap("ground_way_builder:805")
	m.ladder(foot, top, RAIL_APART, OVER_TOP, across)

## A box of `size` (width across, height, depth along) at `centre`, its depth along `along` (level).
static func box(st: SurfaceTool, centre: Vector3, along: Vector3, size: Vector3, colour: Color, faceted: bool = false) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:809")
	var z: Vector3 = along.normalized() * (size.z * 0.5)
	LapSpy_ground_way_builder.lap("ground_way_builder:810")
	var x: Vector3 = Vector3(z.z, 0.0, -z.x).normalized() * (size.x * 0.5)
	LapSpy_ground_way_builder.lap("ground_way_builder:811")
	var y: Vector3 = Vector3.UP * (size.y * 0.5)
	LapSpy_ground_way_builder.lap("ground_way_builder:812")
	quads(st, centre, x, y, z, colour, faceted)

## A square bar from `a` to `b`, `thick` across.
static func bar(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, colour: Color) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:816")
	var axis: Vector3 = b - a
	LapSpy_ground_way_builder.lap("ground_way_builder:817")
	if axis.length() < 0.001:
		LapSpy_ground_way_builder.lap("ground_way_builder:818")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:819")
	var z: Vector3 = axis * 0.5
	LapSpy_ground_way_builder.lap("ground_way_builder:820")
	var side: Vector3 = axis.cross(Vector3.UP)
	LapSpy_ground_way_builder.lap("ground_way_builder:821")
	if side.length() < 0.001:
		LapSpy_ground_way_builder.lap("ground_way_builder:822")
		side = axis.cross(Vector3.RIGHT)
	LapSpy_ground_way_builder.lap("ground_way_builder:823")
	var x: Vector3 = side.normalized() * (thick * 0.5)
	LapSpy_ground_way_builder.lap("ground_way_builder:824")
	var y: Vector3 = x.cross(axis).normalized() * (thick * 0.5)
	LapSpy_ground_way_builder.lap("ground_way_builder:825")
	quads(st, (a + b) * 0.5, x, y, z, colour)

## The six faces of the box at `c` with half axes x, y, z.
static func quads(st: SurfaceTool, c: Vector3, x: Vector3, y: Vector3, z: Vector3, colour: Color, faceted: bool = false) -> void:
	LapSpy_ground_way_builder.lap("ground_way_builder:829")
	var corners: Array[Vector3] = []
	LapSpy_ground_way_builder.lap("ground_way_builder:830")
	for k: int in range(8):
		LapSpy_ground_way_builder.lap("ground_way_builder:831")
		corners.append(c + x * (1.0 if k & 1 else -1.0) + y * (1.0 if k & 2 else -1.0) + z * (1.0 if k & 4 else -1.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:832")
	var faces: Array = [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	LapSpy_ground_way_builder.lap("ground_way_builder:833")
	if faceted:
		LapSpy_ground_way_builder.lap("ground_way_builder:834")
		for f: Array in faces:
			LapSpy_ground_way_builder.lap("ground_way_builder:835")
			var away: Vector3 = (corners[f[0]] + corners[f[2]]) * 0.5 - c
			LapSpy_ground_way_builder.lap("ground_way_builder:836")
			facet(st, corners[f[0]], corners[f[1]], corners[f[2]], away, colour)
			LapSpy_ground_way_builder.lap("ground_way_builder:837")
			facet(st, corners[f[0]], corners[f[2]], corners[f[3]], away, colour)
		LapSpy_ground_way_builder.lap("ground_way_builder:838")
		return
	LapSpy_ground_way_builder.lap("ground_way_builder:839")
	st.set_color(colour)
	LapSpy_ground_way_builder.lap("ground_way_builder:840")
	for f: Array in faces:
		LapSpy_ground_way_builder.lap("ground_way_builder:841")
		var p0: Vector3 = corners[f[0]]
		LapSpy_ground_way_builder.lap("ground_way_builder:842")
		var p1: Vector3 = corners[f[1]]
		LapSpy_ground_way_builder.lap("ground_way_builder:843")
		var p2: Vector3 = corners[f[2]]
		LapSpy_ground_way_builder.lap("ground_way_builder:844")
		var p3: Vector3 = corners[f[3]]
		# Outward: wound so the face's normal points away from the centre.
		LapSpy_ground_way_builder.lap("ground_way_builder:846")
		var normal: Vector3 = (p1 - p0).cross(p2 - p0)
		LapSpy_ground_way_builder.lap("ground_way_builder:847")
		if normal.dot((p0 + p2) * 0.5 - c) > 0.0:
			LapSpy_ground_way_builder.lap("ground_way_builder:848")
			for p: Vector3 in [p0, p2, p1, p0, p3, p2]:
				LapSpy_ground_way_builder.lap("ground_way_builder:849")
				st.add_vertex(p)
		else:
			LapSpy_ground_way_builder.lap("ground_way_builder:851")
			for p: Vector3 in [p0, p1, p2, p0, p2, p3]:
				LapSpy_ground_way_builder.lap("ground_way_builder:852")
				st.add_vertex(p)

## How far a laid stair model's foot is sunk into the ground under it, and how wide a hand's model is laid at most (under the
## room's 16, with ground either side: the marble stair's 9 before part E, RoomWaysBuilder.ledge_stair() then).
const MODEL_BED: float = 0.25

static func stair_model(view: MapRoomView, direction: String, anchor: Dictionary) -> String:
	LapSpy_ground_way_builder.lap("ground_way_builder:859")
	var way: Dictionary = anchor.get("ground_way", {})
	LapSpy_ground_way_builder.lap("ground_way_builder:860")
	if str(way.get("piece", "")) == "model":
		LapSpy_ground_way_builder.lap("ground_way_builder:861")
		return str(way.get("model", ""))
	LapSpy_ground_way_builder.lap("ground_way_builder:862")
	if str(way.get("piece", "")) != "steps" or str(anchor.get("way_kind", "")) != "stairs" or not NatureKit.available():
		LapSpy_ground_way_builder.lap("ground_way_builder:863")
		return ""
	LapSpy_ground_way_builder.lap("ground_way_builder:864")
	if view._catalogue == null or not view._catalogue.room_table.has(view.id):
		LapSpy_ground_way_builder.lap("ground_way_builder:865")
		return ""
	LapSpy_ground_way_builder.lap("ground_way_builder:866")
	var said: String = RoomWaysBuilder.hand_model(view, direction)
	LapSpy_ground_way_builder.lap("ground_way_builder:867")
	if said == "built":
		LapSpy_ground_way_builder.lap("ground_way_builder:868")
		return ""
	LapSpy_ground_way_builder.lap("ground_way_builder:869")
	var material: String = str(anchor.get("way_material", ""))   # the record's (RoomWays.material_for(), once, in the bake)
	LapSpy_ground_way_builder.lap("ground_way_builder:870")
	var pieces: Array[String] = RoomWaysBuilder.model_pieces(view, "stairs", material, said)
	LapSpy_ground_way_builder.lap("ground_way_builder:871")
	if pieces.is_empty():
		LapSpy_ground_way_builder.lap("ground_way_builder:872")
		return ""
	LapSpy_ground_way_builder.lap("ground_way_builder:873")
	var words: String = RoomWords.joined(view._catalogue, view.id)
	LapSpy_ground_way_builder.lap("ground_way_builder:874")
	return RoomWaysBuilder.pick_model(pieces, "stairs", absf(float(way["rise"])), Vector2(WayShape.width(), float(way["run"])), words,
		"%s|%s" % [view.id, direction])

static func laid_stair(view: MapRoomView, parent: Node3D, points: PackedVector3Array, piece: String, hand: bool) -> Node3D:
	LapSpy_ground_way_builder.lap("ground_way_builder:878")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_ground_way_builder.lap("ground_way_builder:879")
	if mesh == null or points.size() < 2:
		LapSpy_ground_way_builder.lap("ground_way_builder:880")
		return null
	LapSpy_ground_way_builder.lap("ground_way_builder:881")
	var first: Vector3 = points[0]
	LapSpy_ground_way_builder.lap("ground_way_builder:882")
	var last: Vector3 = points[points.size() - 1]
	LapSpy_ground_way_builder.lap("ground_way_builder:883")
	var foot: Vector3 = first if first.y <= last.y else last
	LapSpy_ground_way_builder.lap("ground_way_builder:884")
	var head: Vector3 = last if foot == first else first
	LapSpy_ground_way_builder.lap("ground_way_builder:885")
	var along := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	LapSpy_ground_way_builder.lap("ground_way_builder:886")
	var run: float = along.length()
	LapSpy_ground_way_builder.lap("ground_way_builder:887")
	if run < 0.5:
		LapSpy_ground_way_builder.lap("ground_way_builder:888")
		return null
	LapSpy_ground_way_builder.lap("ground_way_builder:889")
	var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
	LapSpy_ground_way_builder.lap("ground_way_builder:890")
	var node := Node3D.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:891")
	node.name = "GroundWay"
	LapSpy_ground_way_builder.lap("ground_way_builder:892")
	node.set_meta("piece", "model")
	LapSpy_ground_way_builder.lap("ground_way_builder:893")
	node.set_meta("model", piece)
	LapSpy_ground_way_builder.lap("ground_way_builder:894")
	parent.add_child(node)
	LapSpy_ground_way_builder.lap("ground_way_builder:895")
	var holder := Node3D.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:896")
	holder.name = "GroundStair"
	LapSpy_ground_way_builder.lap("ground_way_builder:897")
	node.add_child(holder)
	LapSpy_ground_way_builder.lap("ground_way_builder:898")
	var spot: Placement.Spot = Placement.spot(Placement.under_ground(view, holder), Vector2(foot.x, foot.z), -MODEL_BED)
	LapSpy_ground_way_builder.lap("ground_way_builder:899")
	Placement.place(holder, spot, Placement.Footing.SLOPE)
	LapSpy_ground_way_builder.lap("ground_way_builder:900")
	if not holder.has_meta(Placement.META):
		LapSpy_ground_way_builder.lap("ground_way_builder:901")
		var hung: Placement.Spot = Placement.spot(Callable(), Vector2(foot.x, foot.z), -MODEL_BED)
		LapSpy_ground_way_builder.lap("ground_way_builder:902")
		hung.level = foot.y
		LapSpy_ground_way_builder.lap("ground_way_builder:903")
		Placement.place(holder, hung, Placement.Footing.HANG)
	LapSpy_ground_way_builder.lap("ground_way_builder:904")
	var rise: float = head.y - holder.position.y
	LapSpy_ground_way_builder.lap("ground_way_builder:905")
	var across: float = float(way.get("across", NatureKit.width_of(piece)))
	LapSpy_ground_way_builder.lap("ground_way_builder:906")
	var model_run: float = float(way.get("run", 1.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:907")
	var width: float = minf(run * across / model_run, WayShape.model_widest()) if hand else WayShape.width()
	LapSpy_ground_way_builder.lap("ground_way_builder:908")
	var along_x: bool = str(way.get("run_axis", "z")) == "x"
	LapSpy_ground_way_builder.lap("ground_way_builder:909")
	var toward: float = float(way.get("rise_toward", 1.0))
	LapSpy_ground_way_builder.lap("ground_way_builder:910")
	var turn: float = (-90.0 if toward > 0.0 else 90.0) if along_x else (0.0 if toward > 0.0 else 180.0)
	LapSpy_ground_way_builder.lap("ground_way_builder:911")
	var basis: Basis = Basis(Vector3.UP, atan2(along.x, along.z)) \
		* Basis.from_scale(Vector3(width / across, maxf(rise, 0.1) / NatureKit.height_of(piece), run / model_run)) \
		* Basis(Vector3.UP, deg_to_rad(turn))
	LapSpy_ground_way_builder.lap("ground_way_builder:914")
	var box: AABB = Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()
	LapSpy_ground_way_builder.lap("ground_way_builder:915")
	var middle := Vector3(along.x * 0.5, 0.0, along.z * 0.5)
	LapSpy_ground_way_builder.lap("ground_way_builder:916")
	var stair := MeshInstance3D.new()
	LapSpy_ground_way_builder.lap("ground_way_builder:917")
	stair.name = "StairModel"
	LapSpy_ground_way_builder.lap("ground_way_builder:918")
	stair.add_to_group(PieceSurfaces.STAIR_MODELS)
	LapSpy_ground_way_builder.lap("ground_way_builder:919")
	stair.mesh = mesh
	LapSpy_ground_way_builder.lap("ground_way_builder:920")
	stair.transform = Transform3D(basis, Vector3(middle.x - box.get_center().x, -box.position.y, middle.z - box.get_center().z))
	LapSpy_ground_way_builder.lap("ground_way_builder:921")
	holder.add_child(stair)
	LapSpy_ground_way_builder.lap("ground_way_builder:922")
	return node
