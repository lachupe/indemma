class_name SeaCliffs
extends RefCounted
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
	if view._catalogue == null:
		return false
	return str(FaceDressing.face_of(view._catalogue.layout.story, view.id, side).get("family", "")) == "chalk"

## The tone the cliff's rock is drawn in: the cliff's, or chalk's.
static func tone_of(white: bool, stone: bool = false) -> Color:
	return (CHALK_STONE if stone else CHALK_TONE) if white else NatureKit.ROCK_TONES["cliff"]

## Whether a room's side is a cliff top's over the sea, no door in it: a whole side, or a piece of a side built a piece at a time
## (RoomSides.build_segments(); since the surface bake a side is in pieces where the land across it changes), the face then the
## whole side's, built once (build()).
static func applies(view: MapRoomView, side: int, door: bool) -> bool:
	return not door and view._catalogue != null and view._overlay != null \
		and BakedRooms.on_side(view._catalogue, view.id, "sea_cliff", side)

## How far under this room's floor the sea beside its side `side` lies (negative), in the room's frame: in an instance's
## frame the frame's sea (SeaLevel.of_room()); in the world the floor of the rooms of water across that side, else of any
## water beside the room (RoomFloor.water_beside()), else the land drawn beyond the side; at least LEAST_DROP.
static func sea_drop(view: MapRoomView, side: int) -> float:
	var catalogue: MapCatalogue = view._catalogue
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(view.id)
	var drop: float = NAN
	if frame != MapLayout.WORLD:
		var level: float = SeaRead.of_room(catalogue.layout, view.id)
		if not is_nan(level):
			drop = level - SpaceRead.floor_in_frame(layout, view.id, frame)
	else:
		drop = SeaRead.water_drop_across(catalogue, view.id, side)
		if is_nan(drop):
			var own: float = SpaceRead.world_floor(layout, view.id)
			var lowest: float = RoomFloor.water_beside(catalogue, view.id)
			if lowest == INF or is_nan(lowest):
				var cell: Vector3i = view.cell()
				var beyond: Vector3i = cell + Grid.OFFSETS[side]
				lowest = GroundHeight.land_drawn(layout, Vector2(beyond.x, beyond.y))
			if lowest != INF and not is_nan(lowest):
				drop = lowest - own
	if is_nan(drop):
		drop = -GroundKinds.SEA_DROP
	return minf(drop, -LEAST_DROP)

static func column(view: MapRoomView, side: int, along: float, drop: float) -> PackedVector3Array:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var edge: Vector3 = normal * (Grid.SIZE * 0.5 - TUCK) + tangent * along
	var spot: Vector2 = RoomBands.map_point(view, Vector3.ZERO) + Vector2(edge.x, edge.z)
	var top: float = DrawnGround.in_room(view, edge)
	var lip: float = LIP * clampf(RoomHedges.hedge_noise(spot * 0.7 + Vector2(3.1, -7.7)) * 0.9 + 0.3, 0.0, 1.0)
	var slow: float = RoomHedges.hedge_noise(spot * 0.13 + Vector2(-21.3, 4.9)) * 0.5 + 0.5
	var points := PackedVector3Array()
	points.append(edge + Vector3.UP * (top - 0.05))
	points.append(normal * (Grid.SIZE * 0.5) + tangent * along + Vector3.UP * (top + lip))
	for row: int in range(1, ROWS + 1):
		var share: float = float(row) / ROWS
		var quick: float = RoomHedges.hedge_noise(spot * 0.55 + Vector2(row * 1.7, 11.3)) * 0.5 + 0.5
		var out: float = JUT * (slow * 0.6 + quick * 0.4) * sin(share * PI * 0.85) + 0.15
		var height: float = lerpf(top, drop - UNDER_SEA, share) + RoomHedges.hedge_noise(spot * 0.9 + Vector2(row, 2.0)) * 0.25 * (1.0 - share)
		points.append(normal * (Grid.SIZE * 0.5 + out) + tangent * (along + RoomHedges.hedge_noise(spot + Vector2(row, 5.0)) * 0.15) + Vector3.UP * height)
	return points

static func side_towards(view: MapRoomView, direction: Vector3) -> int:
	for side: int in range(view.normals.size()):
		if view.normals[side].dot(direction) > 0.9:
			return side
	return -1

static func corner_column(view: MapRoomView, side: int, along: float, drop: float) -> PackedVector3Array:
	var own: PackedVector3Array = column(view, side, along, drop)
	var normal: Vector3 = view.normals[side]
	var beyond: Vector3 = Vector3(-normal.z, 0.0, normal.x) * signf(along)
	var next: int = side_towards(view, beyond)
	if next < 0 or not applies(view, next, false):
		return own
	var turned := Vector3(-beyond.z, 0.0, beyond.x)
	var other: PackedVector3Array = column(view, next, Grid.SIZE * 0.5 * signf(turned.dot(normal)), sea_drop(view, next))
	var corner: Vector3 = (normal + beyond) * (Grid.SIZE * 0.5)
	for i: int in range(own.size()):
		var both: Vector3 = own[i] + other[i]
		own[i] = Vector3(both.x - corner.x, both.y * 0.5, both.z - corner.z)
	return own

static func build(view: MapRoomView, surface: Node3D, side: int) -> void:
	if view.segment != Transform3D.IDENTITY and side < view.wall_groups.size():
		surface = view.wall_groups[side]
		if surface.has_node("SeaCliff"):
			return
	var normal: Vector3 = view.normals[side]
	var drop: float = sea_drop(view, side)
	var key: String = view.edge_key(side) + ":seacliff"
	var columns: Array[PackedVector3Array] = []
	var count: int = int(Grid.SIZE / STEP)
	for c: int in range(count + 1):
		var along: float = -Grid.SIZE * 0.5 + c * STEP
		columns.append(corner_column(view, side, along, drop) if c == 0 or c == count else column(view, side, along, drop))
	var facets := RandomNumberGenerator.new()
	facets.seed = key.hash()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: int in range(count):
		for row: int in range(columns[c].size() - 1):
			var a: Vector3 = columns[c][row]
			var b: Vector3 = columns[c + 1][row]
			var d: Vector3 = columns[c][row + 1]
			var e: Vector3 = columns[c + 1][row + 1]
			var cuts: Array[Array] = [[a, b, e], [a, e, d]]
			if facets.randi() % 2 == 0:
				cuts = [[a, b, d], [b, e, d]]
			for triangle: Array in cuts:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				var seen: Vector3 = Vector3.UP if row == 0 else normal
				if (p1 - p0).cross(p2 - p0).dot(seen) > 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
				var shade: float = facets.randf_range(0.8, 1.0)
				tool.set_color(Color(shade, shade, shade))
				tool.set_normal(RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized()))
				for point: Vector3 in [p0, p1, p2]:
					tool.add_vertex(point)
	var holder := Node3D.new()
	holder.name = "SeaCliff"
	holder.set_meta("sea_drop", drop)
	holder.set_meta("side", side)
	surface.add_child(holder)
	var rock := MeshInstance3D.new()
	rock.name = "Rock"
	rock.mesh = GpuReadback.made(tool)
	DrawReach.none(rock)
	var white: bool = chalk(view, side)
	rock.material_override = LandRock.material(view, NatureKit.ROCK_TONES["cliff"], true, "chalk" if white else "")
	holder.set_meta("chalk", white)
	holder.add_child(rock)
	foot_rocks(view, holder, side, drop, key, white)
	edge_rocks(view, holder, side, key, white)

## Two to five boulders fallen at the face's foot, half in the sea.
static func foot_rocks(view: MapRoomView, holder: Node3D, side: int, drop: float, key: String, white: bool = false) -> void:
	var present: Array[String] = NatureKit.present(FOOT_ROCKS)
	if present.is_empty():
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":foot").hash()
	for i: int in range(rng.randi_range(2, 5)):
		var piece: String = present[rng.randi() % present.size()]
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			continue
		var size: float = rng.randf_range(1.2, 2.6)
		var node := MeshInstance3D.new()
		node.name = "FootRock"
		node.mesh = mesh
		var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.01)
		node.scale = Vector3.ONE * (size / maxf(native.x, native.z))
		node.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
		node.position = normal * (Grid.SIZE * 0.5 + rng.randf_range(1.2, 2.6)) + tangent * rng.randf_range(-7.0, 7.0) \
			+ Vector3.UP * (drop - size * 0.35)
		node.material_override = view.shaded_material(mesh, rng.randi() % view.SHADES.size(), tone_of(white, true), true)
		DrawReach.none(node)
		holder.add_child(node)

## A rocky edge along the cliff's top (the user, 2026-10-04, at Bend in the Cliff Path: "SHOULD have a wall to the west.
## there are rocks"): natural boulders and broken rock standing on the floor a little in from its edge, in clumps with
## gaps between them, set out by a slow field and a quick one so the line wanders, never a built wall nor a straight row.
## The side stays a sea edge (open water beyond, for the instance's sea and the rooms' boundaries); the rocks only stand
## on its top.
static func edge_rocks(view: MapRoomView, holder: Node3D, side: int, key: String, white: bool = false) -> void:
	var present: Array[String] = NatureKit.present(FOOT_ROCKS)
	if present.is_empty():
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var origin: Vector2 = RoomBands.map_point(view, Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":edge").hash()
	var along: float = -Grid.SIZE * 0.5 + rng.randf_range(0.3, 1.0)
	while along < Grid.SIZE * 0.5 - 0.4:
		var spot: Vector2 = origin + Vector2((normal * Grid.SIZE * 0.5 + tangent * along).x, (normal * Grid.SIZE * 0.5 + tangent * along).z)
		# The gaps: where the slow field is low the edge is bare rock plate.
		var clump: float = RoomHedges.hedge_noise(spot * 0.21 + Vector2(7.3, -2.9)) * 0.5 + 0.5
		if clump < EDGE_GAP:
			along += rng.randf_range(1.2, 2.4)
			continue
		var piece: String = present[rng.randi() % present.size()]
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh != null:
			var size: float = rng.randf_range(0.7, 1.6) * lerpf(0.75, 1.15, clump)
			var inward: float = EDGE_IN + RoomHedges.hedge_noise(spot * 0.6 + Vector2(-3.7, 1.1)) * 0.6 + rng.randf_range(0.0, 0.5)
			var at: Vector3 = normal * (Grid.SIZE * 0.5 - inward) + tangent * (along + rng.randf_range(-0.25, 0.25))
			var node := MeshInstance3D.new()
			node.name = "EdgeRock"
			node.mesh = mesh
			var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.01)
			node.scale = Vector3.ONE * (size / maxf(native.x, native.z))
			node.rotation = Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))
			node.position = at + Vector3.UP * (DrawnGround.in_room(view, at) - size * 0.2)
			node.material_override = view.shaded_material(mesh, rng.randi() % view.SHADES.size(), tone_of(white, true), true)
			DrawReach.none(node)
			holder.add_child(node, true)
		along += rng.randf_range(0.8, 1.7)
