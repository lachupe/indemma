# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const BakedSide = preload("res://tests/baked_side.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

## The sea cliffs: room, side.
const SEA_CLIFFS: Array = [["256", "west"], ["110681", "west"]]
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
	end_test(1 if failed else 0)

## The sea cliffs: the side open, the face there from the floor's edge down to the sea.
func sea_cliff_checks() -> void:
	var layout: MapLayout = app.catalogue.layout
	for pair: Array in SEA_CLIFFS:
		var id: String = pair[0]
		var side: int = Grid.SIDES.find(str(pair[1]))
		if not app.catalogue.rooms.has(id) or not app.navigator.request_room(id, true):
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
		# The rocky edge along the top (the user, 2026-10-04: "there are rocks"): rocks on the floor near the edge, in
		# clumps, none out over the face.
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
		# The floor along the edge, its lowest and highest.
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		var floor_y: float = INF
		var floor_top: float = -INF
		for along: float in range(-7, 8):
			var at: float = DrawnGround.in_room(view, view.normals[side] * (Grid.SIZE * 0.5 - 0.3) + tangent * along)
			floor_y = minf(floor_y, at)
			floor_top = maxf(floor_top, at)
		# The sea beside it, read on its own: the rooms of water across in the world, the frame's sea in an instance.
		var sea: float = NAN
		var frame: StringName = layout.frame_of(id)
		if frame != MapLayout.WORLD:
			var level: float = SeaLevel.of_room(app.catalogue, id, app.overlay)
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

## Every border piece of `side` under `node` (RoomBorders.build_land_border(); the band batches are gone where the surface owns the ground).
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
	# A room the surface does not own (a space's, a room off the grid's storey 0) keeps its band (RoomBands.build_band()).
	elif batch != null and batch.has_meta("band") and int(batch.get_meta("band_side", -1)) == side:
		out.append(batch)
