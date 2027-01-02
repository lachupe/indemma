# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const BakedSide = preload("res://tests/baked_side.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

## The sea cliffs: room, side.
const SEA_CLIFFS: Array = [["256", "west"], ["110681", "west"]]
const SEA_CORNERS: Array[Array] = [["255", "west", "north"], ["1831", "north", "west"], ["1831", "west", "south"],
	["1820", "west", "south"]]
const GATE_ROOM: String = "110579"
const GATE_SIDE: String = "south"
const GATE_ACROSS: String = "110582"
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.window.radius = 1
	await gate_checks()
	await sea_cliff_checks()
	await sea_corner_checks()
	end_test(1 if failed else 0)

func sea_cliff_checks() -> void:
	var layout: MapLayout = app.catalogue.layout
	for pair: Array in SEA_CLIFFS:
		var id: String = pair[0]
		var side: int = Grid.SIDES.find(str(pair[1]))
		if not app.catalogue.room_table.has(id) or not app.navigator.request_room(id, true):
			check(false, "sea cliff %s is built" % id)
			continue
		await FiguresProbe.settle(self, app)
		var view: MapRoomView = app.window.views.get(id)
		if view == null:
			check(false, "sea cliff %s has a view" % id)
			continue
		check(view.boundary_styles[side] == "none", "sea cliff %s %s: the side stays open (%s)" % [id, pair[1],
			view.boundary_styles[side]])
		var batches: Array[GeometryInstance3D] = []
		gather(view, side, batches)
		check(batches.is_empty(), "sea cliff %s %s: no border stands up from the top (%d)" % [id, pair[1], batches.size()])
		var holder: Node3D = view.wall_groups[side].find_child("SeaCliff", true, false) as Node3D
		var edge: Array[Node] = []
		if holder != null:
			edge.assign(holder.find_children("EdgeRock*", "MeshInstance3D", false, false))
		var out_over: int = 0
		for node: Node in edge:
			var local: Vector3 = (node as Node3D).position
			if local.dot(view.normals[side]) > Grid.SIZE * 0.5:
				out_over += 1
		check(edge.size() >= 4 and out_over == 0, "sea cliff %s %s: a rocky edge along its top (%d rocks, %d out over the face)" % [
			id, pair[1], edge.size(), out_over])
		var rock: MeshInstance3D = holder.get_node_or_null("Rock") as MeshInstance3D if holder != null else null
		check(rock != null and rock.mesh != null and rock.mesh.get_surface_count() > 0, "sea cliff %s %s: its face stands" % [id, pair[1]])
		if rock == null or rock.mesh == null:
			continue
		var placed: Transform3D = view.global_transform.affine_inverse() * rock.global_transform
		var box: AABB = placed * rock.mesh.get_aabb()
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		var floor_y: float = INF
		var floor_top: float = -INF
		for along: float in range(-7, 8):
			var at: float = DrawnGround.in_room(view, view.normals[side] * (Grid.SIZE * 0.5 - 0.3) + tangent * along)
			floor_y = minf(floor_y, at)
			floor_top = maxf(floor_top, at)
		var sea: float = NAN
		var frame: StringName = layout.frame_of(id)
		if frame != MapLayout.WORLD:
			var level: float = FrameLandFile.of(app.catalogue).sea_level(frame)
			if not is_nan(level):
				sea = level - SpaceRead.floor_in_frame(layout, id, frame)
		else:
			for other: String in layout.beside(id, side):
				if app.catalogue.field(other, "terrain", "") in ["WATER", "SHALLOW", "RAPIDS"]:
					var there: float = layout.ground.room_floor(other) - layout.ground.room_floor(id)
					sea = there if is_nan(sea) else minf(sea, there)
		if is_nan(sea):
			sea = float(holder.get_meta("sea_drop", 0.0))
			print("  sea cliff %s: no sea read beside it on its own; the face's own drop %.2f" % [id, sea])
		print("  sea cliff %s %s: frame %s, top %.2f (floor along the edge %.2f to %.2f), foot %.2f, sea %.2f" % [id, pair[1],
			frame, box.end.y, floor_y, floor_top, box.position.y, sea])
		check(box.end.y >= floor_y - 0.1 and box.end.y <= floor_top + SeaCliffs.LIP + 0.6,
			"sea cliff %s %s: its top at the floor (%.2f, the floor along the edge %.2f to %.2f)" % [id, pair[1], box.end.y,
			floor_y, floor_top])
		check(box.position.y <= sea + 0.01, "sea cliff %s %s: its foot at or under the sea (%.2f <= %.2f)" % [id, pair[1],
			box.position.y, sea])
		end_checks(view, side)

func end_checks(view: MapRoomView, side: int) -> void:
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	var found: Dictionary[Vector3i, bool] = face_points(view, side)
	for end: float in [-1.0, 1.0]:
		var next: int = SeaCliffs.side_towards(view, tangent * end)
		if next >= 0 and BakedRooms.on_side(app.catalogue, view.id, "sea_cliff", next):
			continue
		var held: int = 0
		var loose: int = 0
		for point: Vector3i in found:
			var along: float = Vector3(point).dot(tangent) * end * 0.01
			held += int(absf(along - Grid.SIZE * 0.5) <= 0.011)
			loose += int(along > Grid.SIZE * 0.5 - 0.3 and absf(along - Grid.SIZE * 0.5) > 0.011)
		check(held >= SeaCliffs.ROWS + 2 and loose == 0, "sea cliff %s %s: its end stands on the seam from the top to the foot (%d points on it, %d off it)" % [
			view.id, Grid.SIDES[side], held, loose])

func face_points(view: MapRoomView, side: int) -> Dictionary[Vector3i, bool]:
	var found: Dictionary[Vector3i, bool] = {}
	var rock: MeshInstance3D = view.wall_groups[side].find_child("Rock", true, false) as MeshInstance3D
	if rock == null or rock.mesh == null:
		return found
	var placed: Transform3D = view.global_transform.affine_inverse() * rock.global_transform
	var arrays: Array = GpuReadback.arrays(rock.mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for point: Vector3 in points:
		found[Vector3i((placed * point * 100.0).round())] = true
	return found

func sea_corner_checks() -> void:
	var looked: int = 0
	for corner: Array in SEA_CORNERS:
		var id: String = str(corner[0])
		var first: int = Grid.SIDES.find(str(corner[1]))
		var second: int = Grid.SIDES.find(str(corner[2]))
		if not BakedRooms.on_side(app.catalogue, id, "sea_cliff", first) or not BakedRooms.on_side(app.catalogue, id, "sea_cliff", second):
			print("  NOT LOOKED AT: %s %s and %s are no sea cliffs in this bake" % [id, corner[1], corner[2]])
			continue
		app.navigator.confirm_room(id, true)
		await FiguresProbe.settle(self, app)
		var view: MapRoomView = app.window.views.get(id)
		if view == null:
			check(false, "sea cliff %s has a view" % id)
			continue
		looked += 1
		var layout: MapLayout = app.catalogue.layout
		var frame: StringName = layout.frame_of(id)
		if frame != MapLayout.WORLD:
			var level: float = FrameLandFile.of(app.catalogue).sea_level(frame) - SpaceRead.floor_in_frame(layout, id, frame)
			for side: int in [first, second]:
				end_checks(view, side)
				var lowest: int = 0
				for point: Vector3i in face_points(view, side):
					lowest = mini(lowest, point.y)
				check(lowest * 0.01 <= level, "sea cliff %s %s: its foot is under the drawn sea (%.2f <= %.2f)" % [id, Grid.SIDES[side], lowest * 0.01, level])
		var one: Dictionary[Vector3i, bool] = face_points(view, first)
		var shared: int = 0
		for point: Vector3i in face_points(view, second):
			shared += int(one.has(point))
		check(shared >= SeaCliffs.ROWS + 2, "sea cliff %s: its %s and %s faces meet from the top to the foot (%d points of %d)" % [
			id, corner[1], corner[2], shared, SeaCliffs.ROWS + 2])
	check(looked > 0, "a cliff top with two sides over the sea was looked at (%d)" % looked)

## The hedge-and-gate at Grazing Land.
func gate_checks() -> void:
	var side: int = Grid.SIDES.find(GATE_SIDE)
	check(app.navigator.request_room(GATE_ROOM, true), "Grazing Land (%s) is built" % GATE_ROOM)
	await FiguresProbe.settle(self, app)
	var drawers: int = 0
	for pair: Array in [[GATE_ROOM, side], [GATE_ACROSS, (side + 2) % 4]]:
		var view: MapRoomView = app.window.views.get(str(pair[0]))
		if view == null:
			check(false, "Room %s has a view" % pair[0])
			continue
		# A copy the window does not show is freed (RoomSides.free_side(), ARCH.15): the copy shown is the other pair's.
		if view.freed_sides.has(int(pair[1])):
			continue
		var direction: String = Grid.SIDES[int(pair[1])]
		var ways: Array[WayObject] = WayObject.of_view(view).filter(func(way: WayObject) -> bool: return way.direction() == direction)
		check(ways.size() == 1, "%s %s: one way drawn there, WayObject's (%d)" % [pair[0], direction, ways.size()])
		var arch: bool = false
		for holder: Node in [view.wall_groups[int(pair[1])], view.wall_shells[int(pair[1])]]:
			arch = arch or holder.find_child("DoorArch", true, false) != null
		check(not arch, "%s %s: no stone arch" % [pair[0], direction])
		var batches: Array[GeometryInstance3D] = []
		gather(view, int(pair[1]), batches)
		var fence: bool = false
		for b: GeometryInstance3D in batches:
			fence = fence or BarrierFacts.accent_of(b) == "fence"
		var pieces: int = batches.size()
		# A side SideDraw draws (FEAT.67 P2.2 S2): its fence is the bake's run on the edge (FIX.403), the room builds none.
		if SidePieces.drawer_of(app.catalogue, str(pair[0]), int(pair[1])) == "bake":
			check(batches.is_empty(), "%s %s: the bake draws the side; the room builds no border of its own (%d)" % [pair[0], direction, batches.size()])
			var baked: Array[Dictionary] = BakedSide.pieces_of(app.catalogue, str(pair[0]), int(pair[1]))
			pieces = baked.size()
			fence = baked.any(func(one: Dictionary) -> bool: return str(one["mesh"]) == "fence")
		check(fence, "%s %s: the gate stands in a fence border (%d pieces)" % [pair[0], direction, pieces])
		if ways.size() != 1:
			continue
		# One leaf to the way: the hinge face draws it, the other face's window stays empty behind it.
		var way: WayObject = ways[0]
		if way.shown == WayObject.LEAF:
			drawers += 1
			check(not WayFixture.pieces(way).is_empty(), "%s %s: the gate has its leaf" % [pair[0], direction])
			WayObject.hold_open(view, true)
			check(WayFixture.swung_open(way), "%s %s: open, the gate stands swung open" % [pair[0], direction])
			WayObject.hold_open(view, false)
			check(way.shown == WayObject.LEAF and not WayFixture.pieces(way).is_empty(), "%s %s: and shut again the gate stands" % [pair[0], direction])
	check(drawers <= 1, "the gate has one leaf in all, not one to each room (%d)" % drawers)

## Every border piece of `side` under `node` (RoomBorders.build_land_border()).
## A side's batches: under its room, and those of the edge in the window's edge layer it claimed (EdgeLayer, FEAT.91 package 11:
## built once, by whichever of the two rooms came first).
func gather(node: Node, side: int, out: Array[GeometryInstance3D]) -> void:
	gather_under(node, side, out)
	var layer: EdgeLayer = node.get("edge_layer") as EdgeLayer
	if layer != null and is_instance_valid(layer):
		for claim: Array in layer.claimed_by(node):
			if int(claim[1]) == side:
				for batch: Node in (claim[0] as Node).find_children("*", "GeometryInstance3D", true, false):
					if BarrierFacts.of(batch) != null:
						out.append(batch as GeometryInstance3D)

func gather_under(node: Node, side: int, out: Array[GeometryInstance3D]) -> void:
	for child: Node in node.get_children():
		gather_under(child, side, out)
	var batch := node as GeometryInstance3D
	if batch != null and BarrierFacts.of(batch) != null and BarrierFacts.side_of(batch) == side:
		out.append(batch)
