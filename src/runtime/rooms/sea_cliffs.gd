class_name SeaCliffs
extends RefCounted
const LapSpy_sea_cliffs = preload("res://tools/lap_spy.gd")
## A cliff top's side onto the sea (the user, 2026-10-04, on FIX.69(a)'s second question: "Yes, cliff face to the water";
## `side_kinds` sea_edge with `cliff` true, tools/readings_sides.py's sea_cliff(), MapPresentation.sea_cliff()). The side
## stays open: nothing stands up from the top. A face of rock goes down from the floor's edge to the sea beside it and on
## under it, its top the floor's own edge broken into a ragged lip, its face jutting out and falling back by fields of the
## map so that neither its outline seen from above nor its top runs straight, a few boulders fallen at its foot in the
## surf. Built like the faces between two floors (MapRoomView.build_face()): one mesh of rock in the face's material, in
## a holder of its own in the side's wall group ("SeaCliff", not faded with the wall), casting no shadow on the room below.

## The rows of the face from its top to its foot, and its columns along the side.
const ROWS: int = 6
const STEP: float = 0.5
## How far the face reaches under the sea at its foot, and the least it falls from the floor: a cliff, whatever the sea's
## level says (a sea read as only a step under the floor drew a kerb, not a cliff).
const UNDER_SEA: float = 0.8
const LEAST_DROP: float = 3.0
## How far the face juts out past the side at most, and how far its lip stands up over the floor's edge at most.
const JUT: float = 1.6
const LIP: float = 0.35
## How far in from the side the face's top starts, under the floor's edge, so that no seam shows between the two.
const TUCK: float = 0.25
## The boulders fallen at its foot.
## The rocky edge along the top (edge_rocks()): how far in from the floor's edge its rocks stand at the least, and
## below what share of the slow field the edge is left bare between clumps.
const EDGE_IN: float = 0.7
const EDGE_GAP: float = 0.3
const FOOT_ROCKS: Array[String] = ["boulder", "rock", "rocks_large", "boulder_round_a", "boulder_round_b", "cobble_b"]
## A chalk cliff (the bake's face family over the sea, bake/planes/face_kinds.py; FEAT.91 package 8, the user's photo of 2026-10-25:
## white chalk sea cliffs, a green top, a pale shingle foot): the face and its fallen stones in this tone over the cliff's own
## (NatureKit.ROCK_TONES "cliff"), white rather than the land's grey.
const CHALK_TONE := Color(2.3, 2.26, 2.12)
const CHALK_STONE := Color(1.9, 1.87, 1.76)

## Whether the bake calls the face of a room's side over the sea chalk (FaceDressing.face_of()).
static func chalk(view: MapRoomView, side: int) -> bool:
	LapSpy_sea_cliffs.lap("sea_cliffs:37")
	if view._catalogue == null:
		LapSpy_sea_cliffs.lap("sea_cliffs:38")
		return false
	LapSpy_sea_cliffs.lap("sea_cliffs:39")
	return str(FaceDressing.face_of(view._catalogue.layout.story, view.id, side).get("family", "")) == "chalk"

## The tone the cliff's rock is drawn in: the cliff's, or chalk's.
static func tone_of(white: bool, stone: bool = false) -> Color:
	LapSpy_sea_cliffs.lap("sea_cliffs:43")
	return (CHALK_STONE if stone else CHALK_TONE) if white else NatureKit.ROCK_TONES["cliff"]

## Whether a room's side is a cliff top's over the sea, no door in it: a whole side, or a piece of a side built a piece at a time
## (RoomSides.build_segments(); since the surface bake a side is in pieces where the land across it changes), the face then the
## whole side's, built once (build()).
static func applies(view: MapRoomView, side: int, door: bool) -> bool:
	LapSpy_sea_cliffs.lap("sea_cliffs:49")
	return not door and view._catalogue != null and view._overlay != null \
		and BakedRooms.on_side(view._catalogue, view.id, "sea_cliff", side)

## How far under this room's floor the sea beside its side `side` lies (negative), in the room's frame: in an instance's
## frame the frame's sea (SeaLevel.of_room()); in the world the floor of the rooms of water across that side, else of any
## water beside the room (RoomFloor.water_beside()), else the land drawn beyond the side; at least LEAST_DROP.
static func sea_drop(view: MapRoomView, side: int) -> float:
	LapSpy_sea_cliffs.lap("sea_cliffs:56")
	var catalogue: MapCatalogue = view._catalogue
	LapSpy_sea_cliffs.lap("sea_cliffs:57")
	var layout: MapLayout = catalogue.layout
	LapSpy_sea_cliffs.lap("sea_cliffs:58")
	var frame: StringName = layout.frame_of(view.id)
	LapSpy_sea_cliffs.lap("sea_cliffs:59")
	var drop: float = NAN
	LapSpy_sea_cliffs.lap("sea_cliffs:60")
	if frame != MapLayout.WORLD:
		LapSpy_sea_cliffs.lap("sea_cliffs:61")
		var level: float = SeaRead.of_room(catalogue.layout, view.id)
		LapSpy_sea_cliffs.lap("sea_cliffs:62")
		if not is_nan(level):
			LapSpy_sea_cliffs.lap("sea_cliffs:63")
			drop = level - SpaceRead.floor_in_frame(layout, view.id, frame)
	else:
		LapSpy_sea_cliffs.lap("sea_cliffs:65")
		drop = SeaRead.water_drop_across(catalogue, view.id, side)
		LapSpy_sea_cliffs.lap("sea_cliffs:66")
		if is_nan(drop):
			LapSpy_sea_cliffs.lap("sea_cliffs:67")
			var own: float = SpaceRead.world_floor(layout, view.id)
			LapSpy_sea_cliffs.lap("sea_cliffs:68")
			var lowest: float = RoomFloor.water_beside(catalogue, view.id)
			LapSpy_sea_cliffs.lap("sea_cliffs:69")
			if lowest == INF or is_nan(lowest):
				LapSpy_sea_cliffs.lap("sea_cliffs:70")
				var cell: Vector3i = view.cell()
				LapSpy_sea_cliffs.lap("sea_cliffs:71")
				var beyond: Vector3i = cell + Grid.OFFSETS[side]
				LapSpy_sea_cliffs.lap("sea_cliffs:72")
				lowest = GroundHeight.land_drawn(layout, Vector2(beyond.x, beyond.y))
			LapSpy_sea_cliffs.lap("sea_cliffs:73")
			if lowest != INF and not is_nan(lowest):
				LapSpy_sea_cliffs.lap("sea_cliffs:74")
				drop = lowest - own
	LapSpy_sea_cliffs.lap("sea_cliffs:75")
	if is_nan(drop):
		LapSpy_sea_cliffs.lap("sea_cliffs:76")
		drop = -GroundKinds.SEA_DROP
	LapSpy_sea_cliffs.lap("sea_cliffs:77")
	return minf(drop, -LEAST_DROP)

## The face of side `side` into `surface` (RoomSides.build_side()), and the boulders at its foot. On a piece of a side (`segment`, its
## frame scaled to the piece) the face is the whole side's, in the side's own group (the room's frame), built by the first piece only:
## one face from corner to corner, its lip and jut wandering by the map's fields, not one straight-ended slab per piece.
static func build(view: MapRoomView, surface: Node3D, side: int) -> void:
	LapSpy_sea_cliffs.lap("sea_cliffs:83")
	if view.segment != Transform3D.IDENTITY and side < view.wall_groups.size():
		LapSpy_sea_cliffs.lap("sea_cliffs:84")
		surface = view.wall_groups[side]
		LapSpy_sea_cliffs.lap("sea_cliffs:85")
		if surface.has_node("SeaCliff"):
			LapSpy_sea_cliffs.lap("sea_cliffs:86")
			return
	LapSpy_sea_cliffs.lap("sea_cliffs:87")
	var normal: Vector3 = view.normals[side]
	LapSpy_sea_cliffs.lap("sea_cliffs:88")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_sea_cliffs.lap("sea_cliffs:89")
	var drop: float = sea_drop(view, side)
	LapSpy_sea_cliffs.lap("sea_cliffs:90")
	var key: String = view.edge_key(side) + ":seacliff"
	LapSpy_sea_cliffs.lap("sea_cliffs:91")
	var origin: Vector2 = RoomBands.map_point(view, Vector3.ZERO)
	LapSpy_sea_cliffs.lap("sea_cliffs:92")
	var columns: Array[PackedVector3Array] = []
	LapSpy_sea_cliffs.lap("sea_cliffs:93")
	var count: int = int(Grid.SIZE / STEP)
	LapSpy_sea_cliffs.lap("sea_cliffs:94")
	for c: int in range(count + 1):
		LapSpy_sea_cliffs.lap("sea_cliffs:95")
		var along: float = -Grid.SIZE * 0.5 + c * STEP
		LapSpy_sea_cliffs.lap("sea_cliffs:96")
		var edge: Vector3 = normal * (Grid.SIZE * 0.5 - TUCK) + tangent * along
		LapSpy_sea_cliffs.lap("sea_cliffs:97")
		var spot: Vector2 = origin + Vector2(edge.x, edge.z)
		LapSpy_sea_cliffs.lap("sea_cliffs:98")
		var top: float = DrawnGround.in_room(view, edge)
		# A ragged lip: the floor's edge standing up a little here and there, by a quick field.
		LapSpy_sea_cliffs.lap("sea_cliffs:100")
		var lip: float = LIP * clampf(RoomHedges.hedge_noise(spot * 0.7 + Vector2(3.1, -7.7)) * 0.9 + 0.3, 0.0, 1.0)
		# How far the face juts out, by a slow field and a quick one, more lower down.
		LapSpy_sea_cliffs.lap("sea_cliffs:102")
		var slow: float = RoomHedges.hedge_noise(spot * 0.13 + Vector2(-21.3, 4.9)) * 0.5 + 0.5
		LapSpy_sea_cliffs.lap("sea_cliffs:103")
		var column := PackedVector3Array()
		LapSpy_sea_cliffs.lap("sea_cliffs:104")
		column.append(edge + Vector3.UP * (top - 0.05))
		LapSpy_sea_cliffs.lap("sea_cliffs:105")
		column.append(normal * (Grid.SIZE * 0.5) + tangent * along + Vector3.UP * (top + lip))
		LapSpy_sea_cliffs.lap("sea_cliffs:106")
		for row: int in range(1, ROWS + 1):
			LapSpy_sea_cliffs.lap("sea_cliffs:107")
			var share: float = float(row) / ROWS
			LapSpy_sea_cliffs.lap("sea_cliffs:108")
			var quick: float = RoomHedges.hedge_noise(spot * 0.55 + Vector2(row * 1.7, 11.3)) * 0.5 + 0.5
			LapSpy_sea_cliffs.lap("sea_cliffs:109")
			var out: float = JUT * (slow * 0.6 + quick * 0.4) * sin(share * PI * 0.85) + 0.15
			LapSpy_sea_cliffs.lap("sea_cliffs:110")
			var height: float = lerpf(top, drop - UNDER_SEA, share) + RoomHedges.hedge_noise(spot * 0.9 + Vector2(row, 2.0)) * 0.25 * (1.0 - share)
			LapSpy_sea_cliffs.lap("sea_cliffs:111")
			column.append(normal * (Grid.SIZE * 0.5 + out) + tangent * (along + RoomHedges.hedge_noise(spot + Vector2(row, 5.0)) * 0.15) + Vector3.UP * height)
		LapSpy_sea_cliffs.lap("sea_cliffs:112")
		columns.append(column)
	LapSpy_sea_cliffs.lap("sea_cliffs:113")
	var facets := RandomNumberGenerator.new()
	LapSpy_sea_cliffs.lap("sea_cliffs:114")
	facets.seed = key.hash()
	LapSpy_sea_cliffs.lap("sea_cliffs:115")
	var tool := SurfaceTool.new()
	LapSpy_sea_cliffs.lap("sea_cliffs:116")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_sea_cliffs.lap("sea_cliffs:117")
	for c: int in range(count):
		LapSpy_sea_cliffs.lap("sea_cliffs:118")
		for row: int in range(columns[c].size() - 1):
			LapSpy_sea_cliffs.lap("sea_cliffs:119")
			var a: Vector3 = columns[c][row]
			LapSpy_sea_cliffs.lap("sea_cliffs:120")
			var b: Vector3 = columns[c + 1][row]
			LapSpy_sea_cliffs.lap("sea_cliffs:121")
			var d: Vector3 = columns[c][row + 1]
			LapSpy_sea_cliffs.lap("sea_cliffs:122")
			var e: Vector3 = columns[c + 1][row + 1]
			LapSpy_sea_cliffs.lap("sea_cliffs:123")
			var cuts: Array[Array] = [[a, b, e], [a, e, d]]
			LapSpy_sea_cliffs.lap("sea_cliffs:124")
			if facets.randi() % 2 == 0:
				LapSpy_sea_cliffs.lap("sea_cliffs:125")
				cuts = [[a, b, d], [b, e, d]]
			LapSpy_sea_cliffs.lap("sea_cliffs:126")
			for triangle: Array in cuts:
				LapSpy_sea_cliffs.lap("sea_cliffs:127")
				var p0: Vector3 = triangle[0]
				LapSpy_sea_cliffs.lap("sea_cliffs:128")
				var p1: Vector3 = triangle[1]
				LapSpy_sea_cliffs.lap("sea_cliffs:129")
				var p2: Vector3 = triangle[2]
				# Clockwise as seen from the sea (Godot's front face); the lip's top, from above.
				LapSpy_sea_cliffs.lap("sea_cliffs:131")
				var seen: Vector3 = Vector3.UP if row == 0 else normal
				LapSpy_sea_cliffs.lap("sea_cliffs:132")
				if (p1 - p0).cross(p2 - p0).dot(seen) > 0.0:
					LapSpy_sea_cliffs.lap("sea_cliffs:133")
					var swap: Vector3 = p1
					LapSpy_sea_cliffs.lap("sea_cliffs:134")
					p1 = p2
					LapSpy_sea_cliffs.lap("sea_cliffs:135")
					p2 = swap
				LapSpy_sea_cliffs.lap("sea_cliffs:136")
				var shade: float = facets.randf_range(0.8, 1.0)
				LapSpy_sea_cliffs.lap("sea_cliffs:137")
				tool.set_color(Color(shade, shade, shade))
				LapSpy_sea_cliffs.lap("sea_cliffs:138")
				tool.set_normal(RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized()))
				LapSpy_sea_cliffs.lap("sea_cliffs:139")
				for point: Vector3 in [p0, p1, p2]:
					LapSpy_sea_cliffs.lap("sea_cliffs:140")
					tool.add_vertex(point)
	LapSpy_sea_cliffs.lap("sea_cliffs:141")
	var holder := Node3D.new()
	LapSpy_sea_cliffs.lap("sea_cliffs:142")
	holder.name = "SeaCliff"
	LapSpy_sea_cliffs.lap("sea_cliffs:143")
	holder.set_meta("sea_drop", drop)
	LapSpy_sea_cliffs.lap("sea_cliffs:144")
	holder.set_meta("side", side)
	LapSpy_sea_cliffs.lap("sea_cliffs:145")
	surface.add_child(holder)
	LapSpy_sea_cliffs.lap("sea_cliffs:146")
	var rock := MeshInstance3D.new()
	LapSpy_sea_cliffs.lap("sea_cliffs:147")
	rock.name = "Rock"
	LapSpy_sea_cliffs.lap("sea_cliffs:148")
	rock.mesh = GpuReadback.made(tool)
	LapSpy_sea_cliffs.lap("sea_cliffs:149")
	DrawReach.none(rock)
	LapSpy_sea_cliffs.lap("sea_cliffs:150")
	var white: bool = chalk(view, side)
	LapSpy_sea_cliffs.lap("sea_cliffs:151")
	rock.material_override = LandRock.material(view, NatureKit.ROCK_TONES["cliff"], true, "chalk" if white else "")
	LapSpy_sea_cliffs.lap("sea_cliffs:152")
	holder.set_meta("chalk", white)
	LapSpy_sea_cliffs.lap("sea_cliffs:153")
	holder.add_child(rock)
	LapSpy_sea_cliffs.lap("sea_cliffs:154")
	foot_rocks(view, holder, side, drop, key, white)
	LapSpy_sea_cliffs.lap("sea_cliffs:155")
	edge_rocks(view, holder, side, key, white)

## Two to five boulders fallen at the face's foot, half in the sea.
static func foot_rocks(view: MapRoomView, holder: Node3D, side: int, drop: float, key: String, white: bool = false) -> void:
	LapSpy_sea_cliffs.lap("sea_cliffs:159")
	var present: Array[String] = NatureKit.present(FOOT_ROCKS)
	LapSpy_sea_cliffs.lap("sea_cliffs:160")
	if present.is_empty():
		LapSpy_sea_cliffs.lap("sea_cliffs:161")
		return
	LapSpy_sea_cliffs.lap("sea_cliffs:162")
	var normal: Vector3 = view.normals[side]
	LapSpy_sea_cliffs.lap("sea_cliffs:163")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_sea_cliffs.lap("sea_cliffs:164")
	var rng := RandomNumberGenerator.new()
	LapSpy_sea_cliffs.lap("sea_cliffs:165")
	rng.seed = (key + ":foot").hash()
	LapSpy_sea_cliffs.lap("sea_cliffs:166")
	for i: int in range(rng.randi_range(2, 5)):
		LapSpy_sea_cliffs.lap("sea_cliffs:167")
		var piece: String = present[rng.randi() % present.size()]
		LapSpy_sea_cliffs.lap("sea_cliffs:168")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_sea_cliffs.lap("sea_cliffs:169")
		if mesh == null:
			LapSpy_sea_cliffs.lap("sea_cliffs:170")
			continue
		LapSpy_sea_cliffs.lap("sea_cliffs:171")
		var size: float = rng.randf_range(1.2, 2.6)
		LapSpy_sea_cliffs.lap("sea_cliffs:172")
		var node := MeshInstance3D.new()
		LapSpy_sea_cliffs.lap("sea_cliffs:173")
		node.name = "FootRock"
		LapSpy_sea_cliffs.lap("sea_cliffs:174")
		node.mesh = mesh
		LapSpy_sea_cliffs.lap("sea_cliffs:175")
		var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.01)
		LapSpy_sea_cliffs.lap("sea_cliffs:176")
		node.scale = Vector3.ONE * (size / maxf(native.x, native.z))
		LapSpy_sea_cliffs.lap("sea_cliffs:177")
		node.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
		LapSpy_sea_cliffs.lap("sea_cliffs:178")
		node.position = normal * (Grid.SIZE * 0.5 + rng.randf_range(1.2, 2.6)) + tangent * rng.randf_range(-7.0, 7.0) \
			+ Vector3.UP * (drop - size * 0.35)
		LapSpy_sea_cliffs.lap("sea_cliffs:180")
		node.material_override = view.shaded_material(mesh, rng.randi() % view.SHADES.size(), tone_of(white, true), true)
		LapSpy_sea_cliffs.lap("sea_cliffs:181")
		DrawReach.none(node)
		LapSpy_sea_cliffs.lap("sea_cliffs:182")
		holder.add_child(node)

## A rocky edge along the cliff's top (the user, 2026-10-04, at Bend in the Cliff Path: "SHOULD have a wall to the west.
## there are rocks"): natural boulders and broken rock standing on the floor a little in from its edge, in clumps with
## gaps between them, set out by a slow field and a quick one so the line wanders, never a built wall nor a straight row.
## The side stays a sea edge (open water beyond, for the instance's sea and the rooms' boundaries); the rocks only stand
## on its top.
static func edge_rocks(view: MapRoomView, holder: Node3D, side: int, key: String, white: bool = false) -> void:
	LapSpy_sea_cliffs.lap("sea_cliffs:190")
	var present: Array[String] = NatureKit.present(FOOT_ROCKS)
	LapSpy_sea_cliffs.lap("sea_cliffs:191")
	if present.is_empty():
		LapSpy_sea_cliffs.lap("sea_cliffs:192")
		return
	LapSpy_sea_cliffs.lap("sea_cliffs:193")
	var normal: Vector3 = view.normals[side]
	LapSpy_sea_cliffs.lap("sea_cliffs:194")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_sea_cliffs.lap("sea_cliffs:195")
	var origin: Vector2 = RoomBands.map_point(view, Vector3.ZERO)
	LapSpy_sea_cliffs.lap("sea_cliffs:196")
	var rng := RandomNumberGenerator.new()
	LapSpy_sea_cliffs.lap("sea_cliffs:197")
	rng.seed = (key + ":edge").hash()
	LapSpy_sea_cliffs.lap("sea_cliffs:198")
	var along: float = -Grid.SIZE * 0.5 + rng.randf_range(0.3, 1.0)
	LapSpy_sea_cliffs.lap("sea_cliffs:199")
	while along < Grid.SIZE * 0.5 - 0.4:
		LapSpy_sea_cliffs.lap("sea_cliffs:200")
		var spot: Vector2 = origin + Vector2((normal * Grid.SIZE * 0.5 + tangent * along).x, (normal * Grid.SIZE * 0.5 + tangent * along).z)
		# The gaps: where the slow field is low the edge is bare rock plate.
		LapSpy_sea_cliffs.lap("sea_cliffs:202")
		var clump: float = RoomHedges.hedge_noise(spot * 0.21 + Vector2(7.3, -2.9)) * 0.5 + 0.5
		LapSpy_sea_cliffs.lap("sea_cliffs:203")
		if clump < EDGE_GAP:
			LapSpy_sea_cliffs.lap("sea_cliffs:204")
			along += rng.randf_range(1.2, 2.4)
			LapSpy_sea_cliffs.lap("sea_cliffs:205")
			continue
		LapSpy_sea_cliffs.lap("sea_cliffs:206")
		var piece: String = present[rng.randi() % present.size()]
		LapSpy_sea_cliffs.lap("sea_cliffs:207")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_sea_cliffs.lap("sea_cliffs:208")
		if mesh != null:
			LapSpy_sea_cliffs.lap("sea_cliffs:209")
			var size: float = rng.randf_range(0.7, 1.6) * lerpf(0.75, 1.15, clump)
			LapSpy_sea_cliffs.lap("sea_cliffs:210")
			var inward: float = EDGE_IN + RoomHedges.hedge_noise(spot * 0.6 + Vector2(-3.7, 1.1)) * 0.6 + rng.randf_range(0.0, 0.5)
			LapSpy_sea_cliffs.lap("sea_cliffs:211")
			var at: Vector3 = normal * (Grid.SIZE * 0.5 - inward) + tangent * (along + rng.randf_range(-0.25, 0.25))
			LapSpy_sea_cliffs.lap("sea_cliffs:212")
			var node := MeshInstance3D.new()
			LapSpy_sea_cliffs.lap("sea_cliffs:213")
			node.name = "EdgeRock"
			LapSpy_sea_cliffs.lap("sea_cliffs:214")
			node.mesh = mesh
			LapSpy_sea_cliffs.lap("sea_cliffs:215")
			var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.01)
			LapSpy_sea_cliffs.lap("sea_cliffs:216")
			node.scale = Vector3.ONE * (size / maxf(native.x, native.z))
			LapSpy_sea_cliffs.lap("sea_cliffs:217")
			node.rotation = Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))
			LapSpy_sea_cliffs.lap("sea_cliffs:218")
			node.position = at + Vector3.UP * (DrawnGround.in_room(view, at) - size * 0.2)
			LapSpy_sea_cliffs.lap("sea_cliffs:219")
			node.material_override = view.shaded_material(mesh, rng.randi() % view.SHADES.size(), tone_of(white, true), true)
			LapSpy_sea_cliffs.lap("sea_cliffs:220")
			DrawReach.none(node)
			LapSpy_sea_cliffs.lap("sea_cliffs:221")
			holder.add_child(node, true)
		LapSpy_sea_cliffs.lap("sea_cliffs:222")
		along += rng.randf_range(0.8, 1.7)
