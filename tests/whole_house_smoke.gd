# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const LogWall = preload("res://tests/log_wall.gd")
const HouseFurniture = preload("res://src/runtime/houses/house_furniture.gd")
const OLD_NODES: Array[String] = ["Side_", "GroundFrame", "HouseFrame", "CornerPost", "Foundation", "HousePanels"]
const GRAIN: float = 0.25
const CORNER_IN: float = 0.35
const FLOOR_UP: float = 0.6
const FRAME_REACH: float = 0.6
const CENTIMETRE: float = 0.01
const TILES: float = SidePieces.TILE
const LOG: String = "vale_log"
const CASING: float = 0.3
const STANDS_IN: float = 0.05
const FAR_OUT: float = 40.0

enum Told { DISCOVERY_OFF, NOTHING, ROOM_VISITED, BEYOND_VISITED, FOUND, WALKED, WALKED_FROM_BEYOND, WALKED_BEFORE }

var failed: bool = false
var kit := SideKitDraw.new()
var map: MapCatalogue
var overlay: MapOverlay
var pieces: SidePieces

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	var ways: BakedEdges = BakedEdges.of(map)
	pieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null:
		skip("the checkout has no side_pieces.bin")
		return
	var plans := HouseKitCrown.wall_plans(map)
	var buildings := BuildingIndex.new()
	buildings.configure(map, plans, SideKitDraw.site_facts)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	var finishes := BuildingIndex.resolved(map, "finishes")
	var rooms := WholeHouse.all_rooms()
	check(rooms.size() > 0, "whole houses are shipped")
	for room: String in rooms:
		if not map.room_table.has(room):
			check(false, "room %s of a whole house is on the map" % room)
			continue
		check(BuildingIndex.resolved(map, "crowns").has(room), "room %s: the game takes its whole house" % room)
		var plan := TypedRead.dict(TypedRead.dict(finishes, room), "plan")
		check(WholeHouse.is_whole(plan), "room %s: its walls come from its own plan" % room)
		if not WholeHouse.is_whole(plan):
			continue
		var walls := PackedVector3Array()
		for side: int in Grid.SIDES.size():
			var own := walls_of(room, side)
			check(not own.is_empty(), "room %s %s: the ground wall stands" % [room, Grid.SIDES[side]])
			walls.append_array(own)
		for side: int in Grid.SIDES.size():
			check_side(room, side, TypedRead.dict(finishes, room), walls)
			check_logs(room, side, TypedRead.dict(finishes, room))
			check_bounds(room, side, plan, walls)
		check_roof(room, plan, buildings.building(buildings.key_held(room)))
		check_poured_once(room)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, room)
		check_things(room, plan, view)
		check_ground_around(room, plan, view)
		check_states(room, view)
		view.free()
		await process_frame
	end_test(1 if failed else 0)

func walls_of(room: String, side: int) -> PackedVector3Array:
	var normal := RectIndex.side_normal(side)
	var centre := SideKitDraw.frame_centre(map.layout, room, side, Vector4i.ZERO) - normal * HouseKitCrown.PROUD
	var sockets := BuildingIndex.resolved(map, "sockets")
	var socket: Vector2 = sockets[room]
	centre.y = socket.x
	var walls := PackedVector3Array()
	var old := PackedStringArray()
	for key: String in pieces.keys_along(BakedEdges.of(map), map.layout, room, side):
		if not pieces.draws(key):
			continue
		var holder := built(key, side)
		for node: Node in holder.find_children("*", "GeometryInstance3D", true, false):
			if OLD_NODES.any(func(start: String) -> bool: return str(node.name).begins_with(start)):
				old.append(str(node.name))
			if node is MeshInstance3D and str(node.name).begins_with("WholeWall"):
				walls.append_array(faces_of(node as MeshInstance3D, holder, centre))
		holder.free()
	check(old.is_empty(), "room %s %s: no panel of the older drawing stands here: %s" % [room, Grid.SIDES[side], ", ".join(old)])
	return walls

func beside(walls: PackedVector3Array, normal: Vector3, from: float) -> PackedVector3Array:
	var near := PackedVector3Array()
	for k: int in range(0, walls.size(), 3):
		if maxf(maxf(walls[k].dot(normal), walls[k + 1].dot(normal)), walls[k + 2].dot(normal)) > from:
			near.append_array(walls.slice(k, k + 3))
	return near

func check_side(room: String, side: int, base: Dictionary, house: PackedVector3Array) -> void:
	var where := "room %s %s" % [room, Grid.SIDES[side]]
	var finish := HouseWays.finish_on(map, base, room, side)
	var plan := TypedRead.dict(finish, "plan")
	var body := TypedRead.arr(plan, "body")
	var normal := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(normal)
	var sockets := BuildingIndex.resolved(map, "sockets")
	var socket: Vector2 = sockets[room]
	var walls := beside(house, normal, WholeHouse.reach_of(body, normal) - WholeHouse.WALL_THICK - 0.2)
	var low := -WholeHouse.reach_of(body, -across)
	var high := WholeHouse.reach_of(body, across)
	var out := WholeHouse.reach_of(body, normal)
	for end: float in [low + CORNER_IN, high - CORNER_IN]:
		check(struck(walls, across * end + Vector3.UP * FLOOR_UP, normal, out), "%s: the corner at %.1f is closed" % [where, end])
	var window := TypedRead.dict(HouseDoor.drawn_face(map, room, Grid.SIDES[side]), "window")
	var clear := Rect2()
	if not window.is_empty():
		var way := TypedRead.arr(HouseKitCrown.frame_of(finish, room, Grid.SIDES[side]), "way")
		var baked := TypedRead.arr(window, "at") + [window["width"], window["height"]]
		var near := way.size() == 4 and range(4).all(func(at: int) -> bool: return absf(TypedRead.num_of(way[at]) - TypedRead.num_of(baked[at])) <= CENTIMETRE)
		check(near, "%s: the doorway of the plan is that of the way, %s against %s" % [where, way, baked])
		var middle := WayObject.window_transform({"window": window, "dir": Grid.SIDES[side]}).origin.dot(across)
		var width := TypedRead.num(window, "width")
		var tall := TypedRead.num(window, "height")
		clear = Rect2(middle - width * 0.5, 0.0, width, tall)
		check(not struck(walls, across * middle + Vector3.UP * tall * 0.5, normal, out), "%s: the doorway is open" % where)
		for hand: float in [-1.0, 1.0]:
			check(struck(walls, across * (middle + hand * (width * 0.5 + 0.1)) + Vector3.UP * tall * 0.5, normal, out), "%s: the door frame stands" % where)
		check(struck(walls, across * middle + Vector3.UP * (tall + 0.12), normal, out), "%s: the lintel lies over the door" % where)
	var glass := HouseWays.glass_of(plan, room, side)
	var gaps := 0
	var along := low + CORNER_IN
	while along < high - CORNER_IN:
		var up := 0.35
		while up < socket.y - 0.2:
			var spot := Vector2(along, up)
			var in_glass := glass.any(func(pane: Rect2) -> bool: return pane.grow(0.1).has_point(spot))
			if not in_glass and not clear.grow(0.1).has_point(spot) and not struck(walls, across * along + Vector3.UP * up, normal, out):
				gaps += 1
			up += GRAIN * 2.0
		along += GRAIN * 2.0
	check_eq(gaps, 0, "%s: the wall has no gap but its door and windows" % where)

func built(key: String, side: int) -> Node3D:
	var stood := Node3D.new()
	var sockets := BuildingIndex.resolved(map, "sockets")
	var line := SideKitDraw.wall_line(pieces, key, sockets, map.layout, Vector4i.ZERO)
	var across := Vector3.UP.cross(RectIndex.side_normal(side))
	var tiles: Array[Vector4i] = []
	for end: float in [-1.0, 0.0, 1.0]:
		var spot := Vector3(line.x, line.y, line.z) + across * line.w * end
		var tile := Vector4i(0, 0, floori(spot.x / TILES), floori(-spot.z / TILES))
		if not tiles.has(tile):
			tiles.append(tile)
	for tile: Vector4i in tiles:
		var holder := Node3D.new()
		holder.position = Vector3(tile.z * TILES, 0.0, -tile.w * TILES)
		stood.add_child(holder)
		kit.build(pieces, holder, {"groups": {key: {}}, "lines": {}, "locals": {}, "tile": tile}, map)
	return stood

func faces_of(node: MeshInstance3D, top: Node3D, centre: Vector3) -> PackedVector3Array:
	var pose := node.transform
	var above := node.get_parent()
	while above != top:
		pose = (above as Node3D).transform * pose
		above = above.get_parent()
	return Transform3D(Basis.IDENTITY, -centre) * (pose * node.mesh.get_faces())

func struck(faces: PackedVector3Array, at: Vector3, normal: Vector3, out: float) -> bool:
	var from := at + normal * (out + FRAME_REACH)
	var to := at + normal * (out - WholeHouse.WALL_THICK - 0.2)
	for k: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[k], faces[k + 1], faces[k + 2]) != null:
			return true
	return false

func check_roof(room: String, plan: Dictionary, cluster: Dictionary) -> void:
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.map_overlay = overlay
	root.add_child(roof)
	roof.build(cluster, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
	check(roof.labels.has("HouseKitCrown"), "room %s: the planned roof stands" % room)
	check(roof.labels.all(func(label: String) -> bool: return label == "HouseKitCrown"), "room %s: no older lid stands beside it: %s" % [room, roof.labels])
	var faces := PackedVector3Array()
	for piece: Node in roof.find_children("*", "MeshInstance3D", true, false):
		if piece.get_parent().name == "HouseKitCrown" and piece in roof.pieces:
			faces.append_array((piece as MeshInstance3D).transform * (piece as MeshInstance3D).mesh.get_faces())
	var body := TypedRead.arr(plan, "body")
	var top := TypedRead.num(plan, "wall_top")
	var bare := 0
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var across := Vector3.UP.cross(normal)
		var reach := WholeHouse.reach_of(body, normal) - 0.1
		var along := -WholeHouse.reach_of(body, -across) + 0.5
		while along < WholeHouse.reach_of(body, across) - 0.4:
			if not covered(faces, normal * reach + across * along, top):
				bare += 1
			along += 1.0
	check_eq(bare, 0, "room %s: every wall runs up to the roof" % room)
	var hearth := TypedRead.dict(plan, WholeHouse.HEARTH)
	var stacks := TypedRead.arr(plan, "placements").filter(func(row: Dictionary) -> bool: return TypedRead.text(row, "part") == "chimney")
	check_eq(stacks.is_empty(), hearth.is_empty(), "room %s: a chimney stands just where a hearth is" % room)
	roof.free()

func covered(faces: PackedVector3Array, at: Vector3, top: float) -> bool:
	for k: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(at + Vector3.UP * (top - 0.3), at + Vector3.UP * (top + 30.0), faces[k], faces[k + 1], faces[k + 2]) != null:
			return true
	return false

func check_logs(room: String, side: int, finish: Dictionary) -> void:
	var facing := Grid.SIDES[side]
	var plan := TypedRead.dict(finish, "plan")
	var window := TypedRead.dict(HouseDoor.drawn_face(map, room, facing), "window")
	var logs: Array = []
	var rest: Array = []
	for row: Dictionary in WholeHouse.rows_of(finish, room, side, window):
		(logs if TypedRead.text(row, "part") == LOG else rest).append(row)
	if logs.is_empty():
		return
	var normal := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(normal)
	var holes: Array = []
	for glass: Rect2 in HouseWays.glass_of(TypedRead.dict(HouseWays.finish_on(map, finish, room, side), "plan"), room, side):
		holes.append(glass.grow(CASING))
	if not window.is_empty():
		var middle := WayObject.window_transform({"window": window, "dir": facing}).origin.dot(across)
		holes.append(Rect2(middle - TypedRead.num(window, "width") * 0.5, 0.0, TypedRead.num(window, "width"), TypedRead.num(window, "height")).grow(CASING))
	var inside := TypedRead.arr(plan, WholeHouse.INSIDE)
	var along := minf(WholeHouse.reach_of(inside, across), WholeHouse.reach_of(inside, -across))
	var half := WholeHouse.reach_of(inside, normal) + LogWall.NEAREST - STANDS_IN
	var heights := Vector2(0.55, TypedRead.num(plan, "wall_top") - 0.2)
	var said := LogWall.faults(poured(plan, logs, across, normal), poured(plan, rest, across, normal), along, half, heights, holes)
	check(said.is_empty(), "room %s %s: %s" % [room, facing, "; ".join(said)])

func poured(plan: Dictionary, rows: Array, across: Vector3, normal: Vector3) -> PackedVector3Array:
	var pour := HouseKitCrown.Pour.new(true)
	HouseKitCrown.append_plan({"placements": rows, "rooms": plan["rooms"], "family": plan.get("family", "")}, Vector3.ZERO, pour, pour, HouseKitCrown.Panes.new("", false))
	var flat := PackedVector3Array()
	for node: MeshInstance3D in pour.nodes():
		for vertex: Vector3 in node.transform * node.mesh.get_faces():
			flat.append(Vector3(vertex.dot(across), vertex.y, vertex.dot(normal)))
		node.free()
	return flat

func check_bounds(room: String, side: int, plan: Dictionary, walls: PackedVector3Array) -> void:
	var where := "room %s %s" % [room, Grid.SIDES[side]]
	var normal := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(normal)
	var line := WholeHouse.reach_of(TypedRead.arr(plan, WholeHouse.INSIDE), normal)
	var ground := WholeHouse.floor_in(map, room, Rect2(-FAR_OUT, -FAR_OUT, FAR_OUT * 2.0, FAR_OUT * 2.0), Transform3D.IDENTITY)
	var edge := ground.end if normal.x + normal.z > 0.0 else -ground.position
	check(absf((edge.x if absf(normal.x) > 0.5 else edge.y) - line) <= CENTIMETRE, "%s: the floor people stand on ends at the wall of the plan" % where)
	check(WholeHouse.entry_reach(map, room, side, FAR_OUT) <= line, "%s: who comes in stands inside" % where)
	check(WholeHouse.kept_inside(map, room, normal * FAR_OUT).dot(normal) < line, "%s: a place given to people lies inside" % where)
	var flat := PackedVector3Array()
	for vertex: Vector3 in walls:
		flat.append(Vector3(vertex.dot(across), vertex.y, vertex.dot(normal)))
	var inside := TypedRead.arr(plan, WholeHouse.INSIDE)
	var low := -WholeHouse.reach_of(inside, -across) + GRAIN
	var count := Vector2i(int((WholeHouse.reach_of(inside, across) - GRAIN - low) / GRAIN) + 1, 4)
	var near := Array(LogWall.depths(flat, Rect2(low, FLOOR_UP, GRAIN, 0.4), count)).min() as float
	check(near >= line - STANDS_IN, "%s: the wall stands %.2f inside the floor of the plan" % [where, line - near])

func check_poured_once(room: String) -> void:
	for side: int in Grid.SIDES.size():
		for key: String in pieces.keys_along(BakedEdges.of(map), map.layout, room, side):
			if not pieces.draws(key):
				continue
			var spent: Array[int] = []
			var seen: Array[Array] = []
			map.derived_drop(WholeHouse.POURED)
			for again: int in 2:
				var began := Time.get_ticks_usec()
				var holder := built(key, side)
				spent.append(Time.get_ticks_usec() - began)
				var meshes: Array[Mesh] = []
				for node: Node in holder.find_children("WholeWall*", "MeshInstance3D", true, false):
					meshes.append((node as MeshInstance3D).mesh)
				seen.append(meshes)
				holder.free()
			if seen[0].is_empty():
				continue
			var corners := 0
			for mesh: Mesh in seen[0]:
				for surface: int in mesh.get_surface_count():
					corners += (mesh as ArrayMesh).surface_get_array_len(surface)
			print("poured: room %s %s, %d vertices, %.1f ms, again %.1f ms" % [room, Grid.SIDES[side], corners, spent[0] / 1000.0, spent[1] / 1000.0])
			var same := seen[0].size() == seen[1].size() and range(seen[0].size()).all(func(at: int) -> bool: return is_same(seen[0][at], seen[1][at]))
			check(same, "room %s %s: a wall built again is poured once" % [room, Grid.SIDES[side]])

func check_things(room: String, plan: Dictionary, view: MapRoomView) -> void:
	var inside := WholeHouse.inside_of(plan).grow(CENTIMETRE)
	for record: Dictionary in MapProps.build(view, map, overlay):
		if TypedRead.flag(record, "exact"):
			continue
		var at: Vector3 = record["position"]
		check(inside.has_point(Vector2(at.x, at.z)), "room %s: %s stands outside the walls, at %s" % [room, record["name"], at])
		check(not WholeHouse.before_glass(view, {"position": at}, 0.0), "room %s: %s stands before a window, at %s" % [room, record["name"], at])
	for layout: Node in view.get_children():
		if not layout is HouseFurniture.Layout:
			continue
		for mesh: MeshInstance3D in layout.find_children("*", "MeshInstance3D", true, false):
			var box := (mesh.get_parent() as Node3D).transform * mesh.transform * mesh.get_aabb()
			check(inside.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)),
				"room %s: house furniture %s reaches outside the walls, at %s" % [room, mesh.get_parent().name, box])

func check_ground_around(room: String, plan: Dictionary, view: MapRoomView) -> void:
	HouseInside.lay_around(view, map)
	var laid := RoomGroundFrame.ground_node(view).get_node_or_null(HouseInside.AROUND) as MeshInstance3D
	check_eq(laid != null, TypedRead.flag(plan, WholeHouse.SMALL), "room %s: land is drawn round a house smaller than its room and no other" % room)
	if laid != null:
		check(laid.position.y > 0.0, "room %s: the land round the house lies over the room's patch" % room)
		check_eq(laid.layers, RenderLayers.OUTSIDE_LAYER, "room %s: the land round the house has the light of the open sky" % room)

func check_states(room: String, view: MapRoomView) -> void:
	var policy := DiscoveryPolicy.of(map)
	for pair: Array in WayRecords.sides_of(map, room):
		var row := TypedRead.dict(WayRecords.sides(map), str(pair[0]))
		var faces := TypedRead.dict(row, "faces")
		var own := TypedRead.dict(faces, str(pair[1]))
		var side: int = Grid.SIDES.find(TypedRead.text(own, "dir"))
		if side < 0 or WayRecords.unseen(own) or not own.has("window"):
			continue
		var beyond := {}
		for f: String in faces:
			if f != str(pair[1]):
				beyond = TypedRead.dict(faces, f)
		for state: Told in Told.values():
			if state in [Told.BEYOND_VISITED, Told.WALKED_FROM_BEYOND] and WayRecords.exit_of(beyond).is_empty():
				continue
			tell(policy, state, room, WayRecords.exit_of(own), beyond)
			var known := not DiscoveryPolicy.row_conceals(row) or state in [Told.DISCOVERY_OFF, Told.FOUND, Told.WALKED, Told.WALKED_FROM_BEYOND, Told.WALKED_BEFORE]
			var where := "room %s %s, %s" % [room, Grid.SIDES[side], str(Told.find_key(state)).to_lower()]
			var open := known or (state == Told.ROOM_VISITED and DiscoveryPolicy.face_shows(own))
			check_doorway(where + ", from inside", room, room, side, own, open, true)
			if not beyond.is_empty():
				var shown := known or (state == Told.BEYOND_VISITED and DiscoveryPolicy.face_shows(beyond))
				check_doorway(where + ", from beyond", room, TypedRead.text(beyond, "room"), side, own, shown, false)
			for way: WayObject in WayObject.of_view(view):
				if way.direction() == Grid.SIDES[side]:
					way.refresh()
					check_way(where, room, way, open, known)
	policy.configure(map, {}, false)

func tell(policy: DiscoveryPolicy, state: Told, room: String, direction: String, beyond: Dictionary) -> void:
	var far := TypedRead.text(beyond, "room")
	var known := {}
	if state == Told.WALKED_BEFORE:
		var key := RoomKey.of(map, room, RoomKey.Purpose.PROFILE)
		known = {"exits": {key: {direction: {"used": true, "fp": DiscoveryPolicy.fingerprint(map, room)}}}}
	policy.configure(map, known, state != Told.DISCOVERY_OFF)
	match state:
		Told.ROOM_VISITED:
			policy.visit(room)
		Told.BEYOND_VISITED:
			policy.visit(far)
		Told.FOUND:
			policy.learn(room, direction)
		Told.WALKED:
			policy.use(room, direction)
		Told.WALKED_FROM_BEYOND:
			policy.use(far, WayRecords.exit_of(beyond))

func check_doorway(where: String, room: String, viewer: String, side: int, face: Dictionary, open: bool, stands: bool) -> void:
	var normal := RectIndex.side_normal(side)
	var centre := SideKitDraw.frame_centre(map.layout, room, side, Vector4i.ZERO) - normal * HouseKitCrown.PROUD
	var sockets := BuildingIndex.resolved(map, "sockets")
	var socket: Vector2 = sockets[room]
	centre.y = socket.x
	var walls := PackedVector3Array()
	for key: String in pieces.keys_along(BakedEdges.of(map), map.layout, room, side):
		if not pieces.draws(key):
			continue
		var holder := built(key, side)
		for tile: Node in holder.get_children():
			for reading: Node in tile.get_children():
				if not InsideOnly.shows(reading, viewer):
					continue
				for node: Node in reading.find_children("WholeWall*", "MeshInstance3D", true, false):
					walls.append_array(faces_of(node as MeshInstance3D, holder, centre))
		holder.free()
	if walls.is_empty():
		check(not stands, "%s: a wall stands" % where)
		return
	var window := TypedRead.dict(face, "window")
	var at := WayObject.window_transform({"window": window, "dir": Grid.SIDES[side]}).origin.dot(Vector3.UP.cross(normal))
	var spot := Vector3.UP.cross(normal) * at + Vector3.UP * TypedRead.num(window, "height") * 0.5
	var plan := WholeHouse.plan_of(map, room)
	check_eq(not struck(walls, spot, normal, WholeHouse.reach_of(TypedRead.arr(plan, "body"), normal)), open, "%s: the doorway is open" % where)

func check_way(where: String, room: String, way: WayObject, open: bool, known: bool) -> void:
	var drawn := way.find_children("*", "VisualInstance3D", true, false).any(func(node: Node) -> bool: return (node as Node3D).is_visible_in_tree())
	var seen := InsideOnly.shows(way, room)
	if not open:
		check(not drawn or not seen, "%s: nothing of the way stands on the closed wall, but %s does" % [where, way.shown])
		return
	check(way.shown not in [WayObject.WALLED, WayObject.COVER], "%s: the open doorway is not filled up: %s" % [where, way.shown])
	if not known or not WayObject.draws_face(way.row, way.face):
		return
	for ajar: bool in [false, true, false]:
		way.draw_state(ajar, true)
		var leaves := way.get_children().filter(func(node: Node) -> bool: return str(node.name).begins_with(WayObject.LEAF_NODE) and not node.is_queued_for_deletion())
		check_eq(leaves.size(), int(WayObject.hangs_leaf(way.row, way.face)), "%s: the doorway holds the leaf of its way and no other" % where)
		if not WayObject.hung_leaves(way).is_empty():
			check_eq(way.stands_open(), ajar, "%s: the leaf turns with its way" % where)
