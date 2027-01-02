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
const DRAPE: String = "drape"
const ON_WALL: Array[String] = ["spice_shelf", "shelf_support", DRAPE]
const MILLIMETRE: float = 0.001
const CASING: float = 0.3
const STANDS_IN: float = 0.05
const WALL_ZONE: float = 1.0
const SPLIT_REACH: float = 0.1
const FORMS: String = "res://data/house_kit/whole_forms.json"
const DOOR_PARTS: Array[String] = ["gate", "door"]
const FAR_OUT: float = 40.0
const UNEVEN := Vector2(2.0, 1.25)
const CARRIES: Dictionary[String, Transform3D] = {
	"where it stands": Transform3D.IDENTITY,
	"moved and turned": Transform3D(Vector3(0.8, 0.0, -0.6), Vector3.UP, Vector3(0.6, 0.0, 0.8), Vector3(31.0, 4.0, -17.0)),
	"turned and drawn half as large": Transform3D(Vector3(0.0, 0.0, 0.5), Vector3(0.0, 0.5, 0.0), Vector3(-0.5, 0.0, 0.0), Vector3(-12.0, 0.0, 9.0)),
}
const NEIGHBOURS: Dictionary[String, Array] = {
	"plot house": ["9193", "9190"],
	"Bree crown": ["117613", "117079"],
	"Fornost crown": ["3858", "3860"],
	"elven kit": ["112901", "112971"],
	"tent": ["117947", "117948"],
	"kit house": ["9717", "9716"],
}
const TRIAL_DESIGN: String = "649"
const LOWEST_WALL: float = 2.0
const PANEL_OVER: float = 0.1
const FIRE_OFF: float = 0.8
## A mesh lower than this over the floor is walked over.
const FLAT: float = 0.15
## A mesh whose foot is over this hangs clear of the figure.
const OVERHEAD: float = EntityView.HEIGHT
const DOORWAY_DEEP: float = 1.2
const STEP_WALKED: float = 0.1
const WIDEST: float = 2.0

enum Told { DISCOVERY_OFF, NOTHING, ROOM_VISITED, BEYOND_VISITED, FOUND, WALKED, WALKED_FROM_BEYOND, WALKED_BEFORE }

var failed: bool = false
var kit := SideKitDraw.new()
var map: MapCatalogue
var overlay: MapOverlay
var pieces: SidePieces
var settle_worst: int = 0
var settle_worst_room: String = ""
var wide_rooms: PackedStringArray = []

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
	check_walk_can_fail()
	check_doorway_off_the_middle()
	check_bare_patches()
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
		var structural := wall_faces(room, plan, walls)
		for side: int in Grid.SIDES.size():
			check_side(room, side, TypedRead.dict(finishes, room), walls)
			check_logs(room, side, TypedRead.dict(finishes, room))
			check_bounds(room, side, plan, structural)
		check_views(room, plan)
		if not TypedRead.flag(plan, BuildingIndex.UNDER):
			check_roof(room, plan, buildings.building(buildings.key_held(room)))
		check_poured_once(room)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, room)
		check_things(room, plan, view)
		check_fire_under_chimney(room, plan, view)
		check_ground_around(room, plan, view)
		check_states(room, view)
		stand_as_drawn(room, view)
		check_layout(room, plan, view)
		view.free()
		await process_frame
	check_neighbours()
	check(not wide_rooms.is_empty(), "a house in a room wider than one cell is measured")
	print("wide: %s" % ", ".join(wide_rooms))
	timing_check(settle_worst <= RoomLadder.PIECE_WARN_USEC, "the worst settling of a house, room %s, took %.1f ms of a room piece's %.1f" % [settle_worst_room, settle_worst / 1000.0, RoomLadder.PIECE_WARN_USEC / 1000.0])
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
		for part: Node in whole_holders(holder):
			old.append_array(old_nodes(part))
			for node: Node in part.find_children("WholeWall*", "MeshInstance3D", true, false):
				walls.append_array(faces_of(node as MeshInstance3D, holder, centre))
		holder.free()
	check(old.is_empty(), "room %s %s: no panel of the older drawing stands here: %s" % [room, Grid.SIDES[side], ", ".join(old)])
	return walls

func whole_holders(stood: Node) -> Array[Node]:
	var found: Array[Node] = []
	for tile: Node in stood.get_children():
		for part: Node in tile.get_children():
			if not part.find_children("WholeWall*", "MeshInstance3D", true, false).is_empty():
				found.append(part)
	return found

func old_nodes(part: Node) -> PackedStringArray:
	var old := PackedStringArray()
	for node: Node in part.find_children("*", "GeometryInstance3D", true, false):
		if OLD_NODES.any(func(start: String) -> bool: return str(node.name).begins_with(start)):
			old.append(str(node.name))
	return old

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
	var walls := beside(house, normal, BuildingIndex.reach_of(body, normal) - WholeHouse.WALL_THICK - 0.2)
	var low := -BuildingIndex.reach_of(body, -across)
	var high := BuildingIndex.reach_of(body, across)
	var out := BuildingIndex.reach_of(body, normal)
	for end: float in [low + CORNER_IN, high - CORNER_IN]:
		check(struck(walls, across * end + Vector3.UP * FLOOR_UP, normal, out), "%s: the corner at %.1f is closed" % [where, end])
	var window := TypedRead.dict(HouseDoor.drawn_face(map, room, Grid.SIDES[side]), "window")
	var clear := Rect2()
	if not window.is_empty():
		var way := TypedRead.arr(HouseKitCrown.frame_of(finish, room, Grid.SIDES[side]), "way")
		var baked := TypedRead.arr(window, "at") + [window["width"], window["height"]]
		var near := way.size() == 4 and range(4).all(func(at: int) -> bool: return absf(TypedRead.num_of(way[at]) - TypedRead.num_of(baked[at])) <= CENTIMETRE)
		check(near, "%s: the doorway of the plan is that of the way, %s against %s" % [where, way, baked])
		var middle := WholeHouse.metres_along({"window": window}, side, WholeHouse.metres_per_unit(map, room))
		var width := TypedRead.num(window, "width") * BuildingIndex.drawn_at(plan)
		var tall := TypedRead.num(window, "height") * BuildingIndex.drawn_at(plan)
		clear = Rect2(middle - width * 0.5, 0.0, width, tall)
		check(not struck(walls, across * middle + Vector3.UP * tall * 0.5, normal, out), "%s: the doorway is open" % where)
		for hand: float in [-1.0, 1.0]:
			check(struck(walls, across * (middle + hand * (width * 0.5 + 0.1)) + Vector3.UP * tall * 0.5, normal, out), "%s: the door frame stands" % where)
		for head: String in ["/lintel", "/reveal-head"]:
			check(heads_of(finish, room, side, head) <= 1, "%s: one casing stands on each face of the wall, not two: %s" % [where, head])
		check(struck(walls, across * middle + Vector3.UP * (tall + 0.12), normal, out), "%s: the lintel lies over the door" % where)
	var glass := HouseWays.glass_of(plan, room, side)
	var split := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORMS)), "houses"), room).has("splits")
	var gaps := 0
	var along := low + CORNER_IN
	while along < high - CORNER_IN:
		var up := 0.35
		while up < socket.y - 0.2:
			var spot := Vector2(along, up)
			var in_glass := glass.any(func(pane: Rect2) -> bool: return pane.grow(0.1).has_point(spot))
			if not in_glass and not clear.grow(0.1).has_point(spot) and not struck(walls, across * along + Vector3.UP * up, normal, out):
				var beside_split := split and [-SPLIT_REACH, SPLIT_REACH].any(func(off: float) -> bool: return struck(walls, across * (along + off) + Vector3.UP * up, normal, out))
				gaps += int(not beside_split)
			up += GRAIN * 2.0
		along += GRAIN * 2.0
	check_eq(gaps, 0, "%s: the wall has no gap but its door and windows" % where)

func heads_of(finish: Dictionary, room: String, side: int, head: String) -> int:
	var ground := TypedRead.arr(TypedRead.dict(finish, "plan"), "miniature_ground")
	return TypedRead.arr(HouseKitCrown.frame_of(finish, room, Grid.SIDES[side]), "rows").filter(func(at: Variant) -> bool:
		var row := TypedRead.dict_of(ground[TypedRead.int_val(at)])
		return TypedRead.text(row, "part") in DOOR_PARTS and TypedRead.text(row, "key").ends_with(head)).size()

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
	return Transform3D(Basis.IDENTITY, -centre) * (pose_in(node, top) * node.mesh.get_faces())

func pose_in(node: Node3D, top: Node3D) -> Transform3D:
	var pose := node.transform
	var above := node.get_parent()
	while above != top:
		pose = (above as Node3D).transform * pose
		above = above.get_parent()
	return pose

func box_of(part: Node, top: Node3D, named: String) -> AABB:
	var box := AABB()
	for node: Node in part.find_children(named, "GeometryInstance3D", true, false):
		var batch := node as MultiMeshInstance3D
		var mesh: Mesh = batch.multimesh.mesh if batch != null else ((node as MeshInstance3D).mesh if node is MeshInstance3D else null)
		if mesh == null:
			continue
		for pose: Transform3D in (BatchPoses.of(batch) if batch != null else [Transform3D.IDENTITY]):
			var one := pose_in(node as Node3D, top) * pose * mesh.get_aabb()
			box = box.merge(one) if box.has_volume() else one
	return box

func struck(faces: PackedVector3Array, at: Vector3, normal: Vector3, out: float) -> bool:
	var from := at + normal * (out + FRAME_REACH)
	var to := at + normal * (out - WholeHouse.WALL_THICK - 0.2)
	for k: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[k], faces[k + 1], faces[k + 2]) != null:
			return true
	return false

func check_views(room: String, plan: Dictionary) -> void:
	for row: Dictionary in TypedRead.arr(plan, "miniature_ground"):
		var view := WindowLight.view_of(row)
		check(view.is_empty() or WindowLight.VIEWS.has(view), "room %s: the view %s of a window is one the game draws" % [room, view])

func check_roof(room: String, plan: Dictionary, cluster: Dictionary) -> void:
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.map_overlay = overlay
	root.add_child(roof)
	roof.build(cluster, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
	check(roof.labels.has("HouseKitCrown"), "room %s: the planned roof stands" % room)
	check(roof.labels.all(func(label: String) -> bool: return label == "HouseKitCrown"), "room %s: no older lid stands beside it: %s" % [room, roof.labels])
	check(roof.named_model.is_empty(), "room %s: no model stands inside its whole house: %s" % [room, roof.named_model])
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
		var reach := BuildingIndex.reach_of(body, normal) - 0.1
		var along := -BuildingIndex.reach_of(body, -across) + 0.5
		while along < BuildingIndex.reach_of(body, across) - 0.4:
			if not covered(faces, normal * reach + across * along, top):
				bare += 1
			along += 1.0
	check_eq(bare, 0, "room %s: every wall runs up to the roof" % room)
	check_holes(room, plan, roof, faces)
	var hearth := TypedRead.dict(plan, WholeHouse.HEARTH)
	var stacks := TypedRead.arr(plan, "placements").filter(func(row: Dictionary) -> bool: return TypedRead.text(row, "part") == "chimney")
	check_eq(stacks.is_empty(), hearth.is_empty(), "room %s: a chimney stands just where a hearth is" % room)
	roof.free()

func check_holes(room: String, plan: Dictionary, roof: MapRoof, faces: PackedVector3Array) -> void:
	var form := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORMS)), "houses"), room)
	var open := TypedRead.flag(plan, WholeHouse.OPEN_ROOF)
	check_eq(open, TypedRead.text(TypedRead.dict(form, "ceiling"), "is") == "open", "room %s: the ceiling follows the design" % room)
	check_eq(roof.is_ceiling, open, "room %s: the roof is its ceiling just where the plan says so" % room)
	check_eq(HouseKitRoofs.clear_ceiling(map, room), open, "room %s: a ceiling of its own is laid just where the roof is none" % room)
	if not open:
		return
	var inside := WholeHouse.inside_of(plan).grow(-CORNER_IN)
	var top := TypedRead.num(plan, "wall_top")
	var sky := 0
	var spot := inside.position
	while spot.y <= inside.end.y:
		spot.x = inside.position.x
		while spot.x <= inside.end.x:
			sky += int(not covered(faces, Vector3(spot.x, 0.0, spot.y), top))
			spot.x += GRAIN
		spot.y += GRAIN
	print("open roof: room %s shows the sky through %.1f square metres" % [room, sky * GRAIN * GRAIN])
	if TypedRead.text(TypedRead.dict(form, "roof_broken"), "is").begins_with("holed"):
		check(sky > 0, "room %s: one sees the sky through the holes of its roof" % room)
	else:
		check_eq(sky, 0, "room %s: an intact roof over exposed rafters keeps the sky out" % room)
	for taken: bool in [true, false]:
		roof.take_off(taken)
		check_eq(roof.pieces.any(func(piece: MeshInstance3D) -> bool: return piece.is_visible_in_tree()), not taken, "room %s: the roof %s" % [room, "comes off from above" if taken else "stands again over one who looks up"])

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
	if logs.all(func(row: Dictionary) -> bool: return HouseKitParts.point(row, "size").y > HouseKitParts.point(row, "size").x):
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
	var along := minf(BuildingIndex.reach_of(inside, across), BuildingIndex.reach_of(inside, -across))
	var half := BuildingIndex.reach_of(inside, normal) + LogWall.NEAREST - STANDS_IN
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

func wall_faces(room: String, plan: Dictionary, walls: PackedVector3Array) -> PackedVector3Array:
	var bounds: Array[AABB] = []
	var corners: Array[PackedVector3Array] = []
	var due := 0
	var people := WholeHouse.inside_of(plan).grow((EntityView.BODY_WIDTH * 0.5 - WholeHouse.BODY_IN) * BuildingIndex.drawn_at(plan))
	for row: Dictionary in TypedRead.arr(plan, "miniature_ground"):
		if TypedRead.text(row, "part") not in ON_WALL or TypedRead.text(row, "shape") not in ["box", "hull"]:
			continue
		var piece := piece_corners(row)
		var bound := AABB(piece[0], Vector3.ZERO)
		for corner: Vector3 in piece:
			bound = bound.expand(corner)
		corners.append(piece)
		bounds.append(bound.grow(MILLIMETRE))
		due += piece_triangles(row) * 3
		if TypedRead.text(row, "part") == DRAPE:
			var hangs := Rect2(bound.position.x, bound.position.z, bound.size.x, bound.size.z)
			check(not people.intersects(hangs), "room %s: %s hangs clear of people along the wall, at %s of %s" % [room, row["key"], hangs, people])
	if corners.is_empty():
		return walls
	var kept := PackedVector3Array()
	for start: int in range(0, walls.size(), 3):
		var face := walls.slice(start, start + 3)
		if not lies_on_piece(face, bounds, corners):
			kept.append_array(face)
	check_eq(walls.size() - kept.size(), due, "room %s: the triangles of the shelves and drapes on its walls are present once" % room)
	return kept

func piece_corners(row: Dictionary) -> PackedVector3Array:
	var found := PackedVector3Array()
	if TypedRead.text(row, "shape") == "box":
		var size := HouseKitParts.point(row, "size")
		for at: int in 8:
			found.append(AABB(size * -0.5, size).get_endpoint(at))
	else:
		for at: Array in TypedRead.arr(row, "points"):
			found.append(Vector3(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]), TypedRead.num_of(at[2])))
	return HouseKitCrown.piece_pose(row, Vector3.ZERO) * found

func piece_triangles(row: Dictionary) -> int:
	if TypedRead.text(row, "shape") == "box":
		return 12
	var count := 0
	for face: Array in TypedRead.arr(row, "faces"):
		count += face.size() - 2
	return count

func lies_on_piece(face: PackedVector3Array, bounds: Array[AABB], corners: Array[PackedVector3Array]) -> bool:
	for at: int in bounds.size():
		if bounds[at].has_point(face[0]) and bounds[at].has_point(face[1]) and bounds[at].has_point(face[2]) \
				and Array(face).all(func(point: Vector3) -> bool: return is_corner(point, corners[at])):
			return true
	return false

func is_corner(point: Vector3, corners: PackedVector3Array) -> bool:
	for corner: Vector3 in corners:
		if point.distance_to(corner) <= MILLIMETRE:
			return true
	return false

func check_bounds(room: String, side: int, plan: Dictionary, walls: PackedVector3Array) -> void:
	var where := "room %s %s" % [room, Grid.SIDES[side]]
	var normal := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(normal)
	var line := BuildingIndex.reach_of(TypedRead.arr(plan, WholeHouse.INSIDE), normal)
	check_carried(where, room, side, line)
	var sizes := map.layout.rects.sizes
	var own_size: Variant = sizes.get(room)
	sizes[room] = UNEVEN
	check_carried("%s, room made %s cells" % [where, UNEVEN], room, side, line)
	if own_size == null:
		sizes.erase(room)
	else:
		sizes[room] = own_size
	var flat := PackedVector3Array()
	for vertex: Vector3 in beside(walls, normal, line - WALL_ZONE):
		flat.append(Vector3(vertex.dot(across), vertex.y, vertex.dot(normal)))
	var inside := TypedRead.arr(plan, WholeHouse.INSIDE)
	var bend := maxf(GRAIN, TypedRead.num(plan, "round", 0.0))
	var low := -BuildingIndex.reach_of(inside, -across) + bend
	var count := Vector2i(int((BuildingIndex.reach_of(inside, across) - bend - low) / GRAIN) + 1, 4)
	var near := Array(LogWall.depths(flat, Rect2(low, FLOOR_UP, GRAIN, 0.4), count)).min() as float
	check(near >= line - STANDS_IN, "%s: the wall stands %.2f inside the floor of the plan" % [where, line - near])

func check_carried(where: String, room: String, side: int, line: float) -> void:
	var normal := RectIndex.side_normal(side)
	var own := RectIndex.room_transform(map.layout, room, map.layout.frame_of(room))
	for carry_name: String in CARRIES:
		var carry: Transform3D = CARRIES[carry_name]
		var placed := carry * own
		var into_metres := (carry * Transform3D(Basis.IDENTITY, own.origin)).affine_inverse()
		var told := "%s, %s" % [where, carry_name]
		var ground := WholeHouse.floor_in(map, room, RoomOccupants.floor_rect_of(placed), placed)
		var middle := Vector3(ground.get_center().x, placed.origin.y, ground.get_center().y)
		var edge := middle + (normal * Vector3(ground.size.x, 0.0, ground.size.y) * 0.5).rotated(Vector3.UP, RoomOccupants.floor_turn_of(placed))
		var floor_end := (into_metres * edge).dot(normal)
		check(absf(floor_end - line) <= CENTIMETRE, "%s: the floor people stand on ends at %.2f m, the wall of the plan stands at %.2f" % [told, floor_end, line])
		var kept := (into_metres * (placed * WholeHouse.kept_inside(map, room, normal * FAR_OUT))).dot(normal)
		check(absf(kept - (line - WholeHouse.BODY_IN * BuildingIndex.drawn_at(WholeHouse.plan_of(map, room)))) <= CENTIMETRE, "%s: a place given to people is held at %.2f m, the wall stands at %.2f" % [told, kept, line])
		check(WholeHouse.kept_inside(map, room, normal * CENTIMETRE).is_equal_approx(normal * CENTIMETRE), "%s: a place inside is left where it is" % told)
		var came := (into_metres * (placed * (normal * WholeHouse.entry_reach(map, room, side, RoomOccupants.ENTRY_RADIUS)))).dot(normal)
		check(came <= line - WholeHouse.AT_DOOR + CENTIMETRE, "%s: who comes in stands at %.2f m, the wall stands at %.2f" % [told, came, line])

func check_neighbours() -> void:
	var chunks := SideChunks.new()
	if not chunks.read(MapBake.in_map(map, SideChunks.FILE)):
		check(false, "the baked sides are read")
		return
	for room: String in WholeHouse.all_rooms():
		for pair: Array in roofed_beside(room) if map.room_table.has(room) else []:
			check_own_walls("room %s beside %s" % [room, pair[1]], chunks, str(pair[0]), room, str(pair[1]))
			check_poured_on_one_edge("room %s beside %s" % [room, pair[1]], chunks, str(pair[0]), room)
			if pieces.stands_apart(str(pair[0]), room):
				check_beside_model("room %s beside the model of %s" % [room, pair[1]], chunks, str(pair[0]), room, str(pair[1]))
	var shipped := TypedRead.arr(TypedRead.dict_of(JsonFile.fixed(WholeHouse.HOUSES)), "houses")
	var listed := shipped.size()
	for kind: String in NEIGHBOURS:
		shipped.append({"rooms": [NEIGHBOURS[kind][0]], "design": TRIAL_DESIGN})
	map.derived_drop(OldKit.TOLD)
	BuildingIndex.new().configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var untold := 0
	var hidden := PackedStringArray()
	for kind: String in NEIGHBOURS:
		var room: String = NEIGHBOURS[kind][0]
		var other: String = NEIGHBOURS[kind][1]
		var where := "a whole house in room %s beside the %s %s" % [room, kind, other]
		check(not WholeHouse.plan_of(map, room).is_empty(), "%s: the trial house is taken" % where)
		var edges := roofed_beside(room).filter(func(pair: Array) -> bool: return pair[1] == other)
		check(edges.size() == 1, "%s: they share one side" % where)
		if edges.size() != 1:
			continue
		var edge := str(edges[0][0])
		for told: String in ["", room, other]:
			if not told.is_empty():
				policy.visit(told)
			var unknown := check_told("%s, after %s" % [where, "nothing" if told.is_empty() else told], chunks, edge, room, other)
			untold += unknown
			if unknown > 0 and told == room:
				hidden.append(kind)
		check_own_walls(where, chunks, edge, room, other)
	check(untold > 0, "a house beside one the player does not know is looked at")
	print("beside a known whole house, still unknown and not drawn: %s" % (", ".join(hidden) if not hidden.is_empty() else "none"))
	shipped.resize(listed)
	map.derived_drop(OldKit.TOLD)
	BuildingIndex.new().configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	policy.configure(map, {}, false)

func roofed_beside(room: String) -> Array:
	var found: Array = []
	for side: int in Grid.SIDES.size():
		for key: String in pieces.keys_along(BakedEdges.of(map), map.layout, room, side):
			if not pieces.draws(key):
				continue
			for face: Array in SidePieces.sides_of(key):
				if str(face[0]) != room and TypedRead.int_val(face[1]) >= 0 and BakedRooms.sky(map, str(face[0])) == BakedRooms.ROOFED:
					found.append([key, str(face[0])])
	return found

func side_drawn(chunks: SideChunks, edge: String, room: String) -> SideDraw:
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.take_pieces(pieces)
	draw.follow_discovery()
	for tile: Vector4i in pieces.tiles_of_room(room):
		var key := tile
		key.x = chunks.frames.find(pieces.frames[tile.x])
		var decoded := SideChunks.decode(chunks.blob(key))
		if decoded.is_empty() or not decoded["edges"].has(edge):
			continue
		var indices := PackedInt32Array()
		for named: String in decoded["edges"]:
			indices.append(pieces.edge_index[edge] if named == edge else -1)
		decoded["game_edges"] = indices
		decoded["drawn"] = PackedStringArray()
		decoded["count"] = 0
		var posed := SideDraw.pose_chunk(decoded, pieces, {}, {})
		posed["layers"] = {}
		posed["banks"] = []
		posed["kits"] = (posed["kits"] as Array).filter(func(kit: Array) -> bool: return kit[0] == edge)
		draw.fill().posed[tile] = posed
		draw.upload(tile)
	return draw

func neighbour_holders(draw: SideDraw, whole: Array[Node]) -> Array[Node]:
	var found: Array[Node] = []
	for tile: Node in draw.built.values():
		for part: Node in tile.get_children():
			if part not in whole and not part.find_children("*", "GeometryInstance3D", true, false).is_empty():
				found.append(part)
	return found

func check_own_walls(where: String, chunks: SideChunks, edge: String, room: String, other: String) -> void:
	var draw := side_drawn(chunks, edge, room)
	var whole := whole_holders(draw)
	var sockets := BuildingIndex.resolved(map, "sockets")
	var houses := WholeHouse.faces_on(edge, BuildingIndex.resolved(map, "finishes")).map(func(face: Array) -> String: return str(face[0]))
	check(room in houses, "%s: the whole house is on the shared side" % where)
	check(whole.size() == 1, "%s: the whole house draws its wall once, not %d times" % [where, whole.size()])
	for face: Array in SidePieces.sides_of(edge):
		var normal := RectIndex.side_normal(TypedRead.int_val(face[1]))
		if str(face[0]) not in houses:
			continue
		var own := 0
		for part: Node in whole:
			var line := SideKitDraw.wall_line(pieces, edge, sockets, map.layout, draw.built.find_key(part.get_parent()))
			check(old_nodes(part).is_empty(), "%s: no older panel stands with the whole house: %s" % [where, ", ".join(old_nodes(part))])
			for node: Node in part.find_children("WholeWall*", "MeshInstance3D", true, false):
				var faces := faces_of(node as MeshInstance3D, part.get_parent() as Node3D, Vector3(line.x, 0.0, line.z))
				for k: int in range(0, faces.size(), 3):
					own += 1 if (faces[k] + faces[k + 1] + faces[k + 2]).dot(normal) < 0.0 else 0
		check(own > 0, "%s: the whole house of %s has its own wall" % [where, face[0]])
	var beside_it := neighbour_holders(draw, whole)
	if other in houses:
		check(beside_it.is_empty(), "%s: two whole houses have no third wall" % where)
	else:
		check_kept_wall(where, draw, edge, other, beside_it)
	draw.free()

func side_in(edge: String, room: String) -> int:
	for face: Array in SidePieces.sides_of(edge):
		if str(face[0]) == room:
			return TypedRead.int_val(face[1])
	return -1

func check_poured_on_one_edge(where: String, chunks: SideChunks, edge: String, room: String) -> void:
	var poured := 0
	for key: String in pieces.keys_along(BakedEdges.of(map), map.layout, room, side_in(edge, room)):
		if pieces.draws(key):
			var draw := side_drawn(chunks, key, room)
			poured += whole_holders(draw).size()
			draw.free()
	check(poured == 1, "%s: the whole side is poured on one of its edges, not on %d" % [where, poured])

func check_beside_model(where: String, chunks: SideChunks, edge: String, room: String, other: String) -> void:
	var listed := PackedStringArray(pieces.inside_only[edge] as Array)
	check(other in listed and room not in listed, "%s: the wall is the model's" % where)
	check(pieces.covers(map, edge, other) and not pieces.covers(map, edge, room), "%s: the model covers the side of its own room alone" % where)
	check_seen_from(where, chunks, edge, room, other)
	var side := side_in(edge, room)
	var stretch := pieces.stretch_of(map.layout, edge, room)
	var middle := pieces.way_middle(map.layout, edge, room, side)
	var keys := PackedStringArray()
	for along: int in [side, (side + 1) % 4, (side + 3) % 4]:
		keys.append_array(pieces.keys_along(BakedEdges.of(map), map.layout, room, along))
	for next: int in [(side + 1) % 4, (side + 3) % 4]:
		var joint := middle + RectIndex.side_normal(next) * (stretch.y - stretch.x) * Grid.SIZE * 0.5
		var posts := 0
		for key: String in keys:
			if key != edge and pieces.draws(key):
				var draw := side_drawn(chunks, key, room)
				posts += posts_at(draw, joint)
				draw.free()
				check_seen_from("%s, on %s" % [where, key], chunks, key, room, other)
		check(posts == 1, "%s: the %s corner of the model's room keeps one post, not %d" % [where, Grid.SIDES[next], posts])

func posts_at(draw: SideDraw, joint: Vector3) -> int:
	var found := 0
	for part: Node in neighbour_holders(draw, whole_holders(draw)):
		var tile: Vector4i = draw.built.find_key(part.get_parent())
		var box := box_of(part, part.get_parent() as Node3D, "*corner*")
		if box.has_volume():
			box.position += Vector3(tile.z * TILES, 0.0, -tile.w * TILES)
			found += int(RectIndex.flat(box.get_center() - joint, false).length() <= JoinedWalls.PIER_REACH)
	return found

func check_seen_from(where: String, chunks: SideChunks, edge: String, room: String, other: String) -> void:
	var draw := side_drawn(chunks, edge, room)
	var whole := whole_holders(draw)
	for part: Node in whole:
		check(InsideOnly.shows(part, room) and InsideOnly.shows(part, ""), "%s: the wall of the whole house is seen from inside and from the land" % where)
	for part: Node in neighbour_holders(draw, whole):
		check(InsideOnly.shows(part, other), "%s: %s sees its own wall and posts" % [where, other])
		check(not InsideOnly.shows(part, room) and not InsideOnly.shows(part, ""), "%s: nobody outside the model sees the inside of its wall" % where)
	draw.free()

func check_kept_wall(where: String, draw: SideDraw, edge: String, other: String, holders: Array[Node]) -> void:
	var tiles := holders.map(func(part: Node) -> Node: return part.get_parent())
	check(not holders.is_empty(), "%s: %s keeps its own wall" % [where, other])
	check(tiles.all(func(tile: Node) -> bool: return tiles.count(tile) == 1), "%s: the wall of %s is drawn once" % [where, other])
	var stretch := pieces.stretch_of(map.layout, edge, other)
	var wall := AABB()
	for face: Array in SidePieces.sides_of(edge):
		if str(face[0]) != other:
			continue
		var normal := RectIndex.side_normal(TypedRead.int_val(face[1]))
		for part: Node in holders:
			var tile: Vector4i = draw.built.find_key(part.get_parent())
			var at := Vector3(tile.z * TILES, 0.0, -tile.w * TILES)
			var one := box_of(part, part.get_parent() as Node3D, "*")
			one.position += at
			wall = wall.merge(one) if wall.has_volume() else one
			var panels := box_of(part, part.get_parent() as Node3D, "HousePanels*")
			var line := SideKitDraw.wall_line(pieces, edge, BuildingIndex.resolved(map, "sockets"), map.layout, tile)
			if panels.has_volume():
				var over := (panels.get_center() - Vector3(line.x, 0.0, line.z)).dot(normal) + panels.size.dot(normal.abs()) * 0.5
				check(over < PANEL_OVER, "%s: the wall of %s stands on its own side, %.2f m over the line" % [where, other, over])
		var along := Vector3.UP.cross(normal).abs()
		check(wall.size.dot(along) > (stretch.y - stretch.x) * Grid.SIZE - 1.0 and wall.size.y > LOWEST_WALL,
			"%s: the wall of %s closes the whole side, %s" % [where, other, wall.size])

func check_told(where: String, chunks: SideChunks, edge: String, room: String, other: String) -> int:
	var draw := side_drawn(chunks, edge, room)
	var known := map.drawn(other) or BuildingIndex.outside_stands(map, other)
	var shown := neighbour_holders(draw, whole_holders(draw)).any(func(part: Node) -> bool: return not TypedRead.flag_of(part.get_meta(SideKitDraw.MASKED_META, false)))
	check(shown == known, "%s: the wall of %s is %s" % [where, other, "drawn" if known else "not drawn before the player knows it"])
	draw.free()
	return 0 if known else 1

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
	var dims := map.layout.dims_of(room)
	var began := Time.get_ticks_usec()
	var records := MapProps.build(view, map, overlay)
	var whole := Time.get_ticks_usec() - began
	var timed := view.get_children().filter(func(node: Node) -> bool: return node.has_meta("settled_usec"))
	var settled: int = timed.back().get_meta("settled_usec") if not timed.is_empty() else 0
	check(records.is_empty() or not timed.is_empty(), "room %s: the settling of its things is timed" % room)
	print("settle: room %s, %.1f ms of %.1f ms of props" % [room, settled / 1000.0, whole / 1000.0])
	if settled > settle_worst:
		settle_worst = settled
		settle_worst_room = room
	for record: Dictionary in records:
		if TypedRead.flag(record, "exact"):
			continue
		var at: Vector3 = record["position"]
		check(inside.has_point(Vector2(at.x, at.z) * dims), "room %s: %s stands outside the walls, at %s of %s" % [room, record["name"], Vector2(at.x, at.z) * dims, inside])
		check(not WholeHouse.before_glass(view, {"position": at}, 0.0), "room %s: %s stands before a window, at %s" % [room, record["name"], at])
		if not dims.is_equal_approx(Vector2.ONE):
			check_off_glass(room, view, record, dims)
	if WholeHouse.is_small(map, room):
		check_drawn_to_walls(room, plan, WholeHouse.metres_per_unit(map, room))
	if not dims.is_equal_approx(Vector2.ONE):
		check_glass_kept(room, plan, view, dims)
	for layout: Node in view.get_children():
		if not layout is HouseFurniture.Layout:
			continue
		for mesh: MeshInstance3D in layout.find_children("*", "MeshInstance3D", true, false):
			var box := (mesh.get_parent() as Node3D).transform * mesh.transform * mesh.get_aabb()
			check(inside.encloses(Rect2(Vector2(box.position.x, box.position.z) * dims, Vector2(box.size.x, box.size.z) * dims)),
				"room %s: house furniture %s reaches outside the walls, at %s" % [room, mesh.get_parent().name, box])

func check_off_glass(room: String, view: MapRoomView, record: Dictionary, dims: Vector2) -> void:
	var at: Vector3 = record["position"]
	var radius := float(PropNames.kind_value(str(record["kind"]), "footprint", 0.5))
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var ahead := Vector2(normal.x, normal.z)
		var stands := Vector2(at.x, at.z) * dims
		var wall := TypedRead.num(RoomBuild.side(view, side), "half")
		var across := Vector3.UP.cross(normal)
		var along := stands.dot(Vector2(across.x, across.z))
		for pane: Rect2 in TypedRead.arr(RoomBuild.side(view, side), "glass"):
			var aside := absf(along - pane.get_center().x) - pane.size.x * 0.5
			check(stands.dot(ahead) + radius < wall - WholeHouse.GLASS_NEAR or aside >= radius,
				"room %s: %s stands before the %s window, %.2f m from the middle and %.2f m beside the glass" % [room, record["name"], Grid.SIDES[side], stands.dot(ahead), aside])

func check_drawn_to_walls(room: String, plan: Dictionary, metres: Vector2) -> void:
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var unit := metres.x if absf(normal.x) > 0.5 else metres.y
		var line := minf(BuildingIndex.reach_of(TypedRead.arr(plan, WholeHouse.INSIDE), normal), WholeHouse.INNER * unit)
		var drawn := WholeHouse.drawn_in(plan, normal * WholeHouse.INNER)
		check(absf(drawn.dot(normal) * unit - line) <= CENTIMETRE, "room %s %s: what stands at the wall of the cell is drawn at %.2f m, the wall of the small house stands at %.2f" % [room, Grid.SIDES[side], drawn.dot(normal) * unit, line])
		check(WholeHouse.drawn_from(plan, drawn).is_equal_approx(normal * WholeHouse.INNER), "room %s %s: a place in the small house leads back to its slot" % [room, Grid.SIDES[side]])

func slot_at(plan: Dictionary, metres: Vector3, stretch: Vector3) -> Dictionary:
	var at := metres / stretch
	return {"position": WholeHouse.drawn_from(plan, at) if TypedRead.flag(plan, BuildingIndex.SMALL) else at}

func check_glass_kept(room: String, plan: Dictionary, view: MapRoomView, dims: Vector2) -> void:
	var stretch := Vector3(dims.x, 1.0, dims.y)
	var panes := 0
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var across := Vector3.UP.cross(normal)
		var near := normal * (BuildingIndex.reach_of(TypedRead.arr(plan, WholeHouse.INSIDE), normal) - CORNER_IN)
		for pane: Rect2 in TypedRead.arr(RoomBuild.side(view, side), "glass"):
			panes += 1
			var middle := near + across * pane.get_center().x
			var aside := middle + across * pane.size.x
			check(WholeHouse.before_glass_drawn(view, slot_at(plan, middle, stretch), 0.0), "room %s: a spot under the %s window is kept free" % [room, Grid.SIDES[side]])
			check(not WholeHouse.before_glass_drawn(view, slot_at(plan, aside, stretch), 0.0), "room %s: a spot beside the %s window may be used" % [room, Grid.SIDES[side]])
	print("glass: room %s, %d windows" % [room, panes])

func check_fire_under_chimney(room: String, plan: Dictionary, view: MapRoomView) -> void:
	var chimney := WholeHouse.chimney_box(plan)
	var group := view.get_node_or_null("Props") as Node3D
	if not chimney.has_volume() or group == null:
		return
	var fire: Node3D = null
	for kind: String in [WholeHouse.HEARTH, WholeHouse.STOVE]:
		for holder: Node in group.get_children():
			if fire == null and str(holder.get_meta("kind", "")) == kind:
				fire = holder as Node3D
	if fire == null:
		print("chimney: room %s, no fire in this world" % room)
		return
	var dims := map.layout.dims_of(room)
	var what := str(fire.get_meta("kind"))
	var stands := fire.position * Vector3(dims.x, 1.0, dims.y)
	var middle := chimney.get_center()
	var offset := Vector2(stands.x - middle.x, stands.z - middle.z).length()
	check(offset <= FIRE_OFF, "room %s: the %s stands %.2f from the middle of its chimney" % [room, what, offset])
	if what != WholeHouse.STOVE:
		print("chimney: room %s, %s %.2f off" % [room, what, offset])
		return
	var pipe := AABB()
	for node: Node in fire.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var box := group.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		if box.end.y > pipe.end.y:
			pipe = box
	var gap := chimney.position.y - pipe.end.y
	var centre := pipe.get_center() - fire.position + stands
	var brick := Rect2(chimney.position.x, chimney.position.z, chimney.size.x, chimney.size.z)
	check(gap <= 0.0, "room %s: the pipe of the stove ends %.2f under its chimney" % [room, gap])
	check(brick.encloses(Rect2(centre.x - pipe.size.x * 0.5, centre.z - pipe.size.z * 0.5, pipe.size.x, pipe.size.z)), "room %s: the pipe of the stove rises beside its chimney, at %s of %s" % [room, centre, brick])
	print("chimney: room %s, stove %.2f off, gap %.2f" % [room, offset, gap])

## The walk measure itself: a bar made up across a room, between its middle and a spot by its wall, must shut the way.
## A doorway off the middle of a room that is no square cell: its record is in the room's stretched frame, its house in metres.
func check_doorway_off_the_middle() -> void:
	var cells := Vector2(1.5, 2.0)
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var across := Vector3.UP.cross(normal)
		var spot := normal * Grid.SIZE * 0.5 + across * 2.0
		var face := {"room": "a", "dir": Grid.SIDES[side], "exit": true, "window": {"at": [spot.x, -spot.z], "width": 2.0, "height": 2.7}}
		var stretched := 2.0 * (cells.x if absf(across.x) > 0.5 else cells.y)
		check(is_equal_approx(WholeHouse.metres_along(face, side, cells), stretched), "the %s doorway stands at its place in metres" % Grid.SIDES[side])
		var spans := WholeHouse.spans_on({"faces": {"a": face}}, "a", Grid.SIZE * (cells.x if absf(across.x) > 0.5 else cells.y), Vector2.ZERO, cells)
		var gate: Dictionary = spans[1]
		check(spans.size() == 3 and is_equal_approx((TypedRead.num(gate, "from") + TypedRead.num(gate, "to")) * 0.5, -stretched), "the %s wall opens where its doorway stands" % Grid.SIDES[side])

func check_walk_can_fail() -> void:
	var inside := Rect2(-4.0, -4.0, 8.0, 8.0)
	var spots := PackedVector2Array([Vector2.ZERO, Vector2(3.7, 0.0)])
	var bar := PackedVector2Array([Vector2(1.9, -4.0), Vector2(2.1, -4.0), Vector2(2.1, 4.0), Vector2(1.9, 4.0)])
	var none: Array[Rect2] = []
	var open: Array[PackedVector2Array] = []
	var shut: Array[PackedVector2Array] = [bar]
	check(narrowest(inside, open, spots, none) >= EntityView.BODY_WIDTH, "a bare made-up room is walked")
	check(narrowest(inside, shut, spots, none) == 0.0, "a made-up room with a bar across it is not walked")

func stand_as_drawn(room: String, view: MapRoomView) -> void:
	var dims := map.layout.dims_of(room)
	if dims.is_equal_approx(Vector2.ONE):
		return
	wide_rooms.append(room)
	LocalSpaceRoot.unstretch_by(view, dims, MapLayout.room_scale(map.layout, room))
	view.basis = Basis.from_scale(Vector3(dims.x, 1.0, dims.y))

## The floor each thing really takes, from its drawn meshes: {"name": String, "hull": PackedVector2Array} for every mesh
## that neither lies flat nor hangs over the figure.
func footprints(view: MapRoomView) -> Array[Dictionary]:
	var holders: Array[Node] = []
	for group: Node in view.get_children():
		if group.name == "Props" or group is HouseFurniture.Layout:
			holders.append_array(group.get_children())
	var found: Array[Dictionary] = []
	for holder: Node in holders:
		var meshes := holder.find_children("*", "MeshInstance3D", true, false)
		if holder is MeshInstance3D:
			meshes.append(holder)
		for node: Node in meshes:
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			var pose := Transform3D(Basis.IDENTITY, -view.global_position) * mesh.global_transform
			var spots := PackedVector2Array()
			var low := INF
			var high := -INF
			for corner: Vector3 in pose * mesh.mesh.get_faces():
				spots.append(Vector2(corner.x, corner.z))
				low = minf(low, corner.y)
				high = maxf(high, corner.y)
			if spots.size() < 3:
				continue
			var middle := pose * mesh.get_aabb().get_center()
			var floor_height := DrawnGround.in_room(view, view.basis.inverse() * middle)
			if high - floor_height <= FLAT or low - floor_height >= OVERHEAD:
				continue
			found.append({"name": str(holder.get_meta("name", holder.name)), "hull": Geometry2D.convex_hull(spots), "hung": holder.has_meta("hung")})
	return found

func away(point: Vector2, hull: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(point, hull):
		return 0.0
	var least := INF
	for at: int in hull.size():
		least = minf(least, point.distance_to(Geometry2D.get_closest_point_to_segment(point, hull[at], hull[(at + 1) % hull.size()])))
	return least

## The narrowest place of the best walk from the first of `spots` to all the others and to the side of every stair well,
## 0 where a figure does not get through.
func narrowest(inside: Rect2, hulls: Array[PackedVector2Array], spots: PackedVector2Array, wells: Array[Rect2], scale: float = 1.0) -> float:
	var half := EntityView.BODY_WIDTH * 0.5 * scale
	var wide := int((inside.size.x - 2.0 * half) / STEP_WALKED) + 1
	var deep := int((inside.size.y - 2.0 * half) / STEP_WALKED) + 1
	var first := inside.position + Vector2(half, half)
	var clear := PackedFloat32Array()
	clear.resize(wide * deep)
	for i: int in wide:
		for j: int in deep:
			var at := first + Vector2(i, j) * STEP_WALKED
			clear[j * wide + i] = minf(WIDEST * 0.5, minf(minf(at.x - inside.position.x, inside.end.x - at.x), minf(at.y - inside.position.y, inside.end.y - at.y)))
	var blockers := hulls.duplicate()
	for well: Rect2 in wells:
		blockers.append(PackedVector2Array([well.position, Vector2(well.end.x, well.position.y), well.end, Vector2(well.position.x, well.end.y)]))
	for hull: PackedVector2Array in blockers:
		var box := Rect2(hull[0], Vector2.ZERO)
		for point: Vector2 in hull:
			box = box.expand(point)
		box = box.grow(WIDEST * 0.5)
		for i: int in range(maxi(0, int((box.position.x - first.x) / STEP_WALKED)), mini(wide, int((box.end.x - first.x) / STEP_WALKED) + 2)):
			for j: int in range(maxi(0, int((box.position.y - first.y) / STEP_WALKED)), mini(deep, int((box.end.y - first.y) / STEP_WALKED) + 2)):
				clear[j * wide + i] = minf(clear[j * wide + i], away(first + Vector2(i, j) * STEP_WALKED, hull))
	var cells: Array[int] = []
	for spot: Vector2 in spots:
		var cell := ((spot - first) / STEP_WALKED).round()
		cells.append(clampi(int(cell.y), 0, deep - 1) * wide + clampi(int(cell.x), 0, wide - 1))
	var best := 0.0
	var low := roundi(half * 20.0)
	var high := roundi(WIDEST * 10.0)
	while low <= high:
		var middle := floori((low + high) / 2.0)
		if walks(clear, wide, cells, middle * 0.05 - 0.001, first, wells, half):
			best = middle * 0.1
			low = middle + 1
		else:
			high = middle - 1
	return best

## Every spot is reached with `needed` of room on each side; close by a spot, which lies against its wall, the figure's own half is enough.
func walks(clear: PackedFloat32Array, wide: int, cells: Array[int], needed: float, first: Vector2, wells: Array[Rect2], body: float = EntityView.BODY_WIDTH * 0.5) -> bool:
	var half := body - 0.001
	if cells.any(func(cell: int) -> bool: return clear[cell] < half):
		return false
	var close := PackedByteArray()
	close.resize(clear.size())
	var near := int(WIDEST * 0.5 / STEP_WALKED)
	for cell: int in cells:
		for i: int in range(-near, near + 1):
			for j: int in range(-near, near + 1):
				var at := cell + j * wide + i
				if at >= 0 and at < close.size() and absi(at % wide - cell % wide) <= near and Vector2(i, j).length() <= near:
					close[at] = 1
	var seen := PackedByteArray()
	seen.resize(clear.size())
	seen[cells[0]] = 1
	var queue: Array[int] = [cells[0]]
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for next: int in [at - 1, at + 1, at - wide, at + wide]:
			if next < 0 or next >= clear.size() or seen[next] == 1 or absi(next % wide - at % wide) > 1:
				continue
			if clear[next] < needed and (clear[next] < half or close[next] == 0):
				continue
			seen[next] = 1
			queue.append(next)
	if cells.any(func(cell: int) -> bool: return seen[cell] == 0):
		return false
	return wells.all(func(well: Rect2) -> bool:
		return queue.any(func(at: int) -> bool: return well.grow(half + 0.25).has_point(first + Vector2(at % wide, floori(float(at) / wide)) * STEP_WALKED)))

func check_layout(room: String, plan: Dictionary, view: MapRoomView) -> void:
	var inside := WholeHouse.inside_of(plan)
	var dims := map.layout.dims_of(room)
	var things := footprints(view)
	var spare := INF
	var scale := BuildingIndex.drawn_at(plan)
	var body := WholeHouse.inside_of({WholeHouse.INSIDE: plan["body"]})
	for thing: Dictionary in things:
		var hull: PackedVector2Array = thing["hull"]
		var middle := Vector2.ZERO
		for point: Vector2 in hull:
			middle += point / hull.size()
			spare = minf(spare, minf(minf(point.x - inside.position.x, inside.end.x - point.x), minf(point.y - inside.position.y, inside.end.y - point.y)))
		if TypedRead.flag(thing, "hung"):
			check(inside.grow(STANDS_IN).has_point(middle), "room %s: %s hangs in the room, not in its wall, at %s of %s" % [room, thing["name"], middle, inside])
			check(Array(hull).all(func(point: Vector2) -> bool: return body.has_point(point)), "room %s: %s comes through the wall it hangs on" % [room, thing["name"]])
			continue
		check(Array(hull).all(func(point: Vector2) -> bool: return inside.grow(STANDS_IN).has_point(point)), "room %s: %s reaches outside the walls" % [room, thing["name"]])
	var spots := PackedVector2Array([Vector2.ZERO])
	for pair: Array in WayRecords.sides_of(map, room):
		var own := TypedRead.dict(TypedRead.dict(TypedRead.dict(WayRecords.sides(map), str(pair[0])), "faces"), str(pair[1]))
		var side: int = Grid.SIDES.find(TypedRead.text(own, "dir"))
		if side < 0 or not own.has("window"):
			continue
		var window := TypedRead.dict(own, "window")
		var normal := RectIndex.side_normal(side)
		var across := Vector3.UP.cross(normal)
		var middle := WholeHouse.metres_along(own, side, WholeHouse.metres_per_unit(map, room))
		var out := BuildingIndex.reach_of(TypedRead.arr(plan, WholeHouse.INSIDE), normal)
		var doorway := PackedVector2Array()
		for corner: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(-0.5, 1.0)]:
			var point := across * (middle + corner.x * TypedRead.num(window, "width") * scale) + normal * (out - corner.y * DOORWAY_DEEP * scale)
			doorway.append(Vector2(point.x, point.z))
		for thing: Dictionary in things:
			check(Geometry2D.intersect_polygons(thing["hull"], doorway).is_empty(), "room %s: %s stands in a doorway" % [room, thing["name"]])
		var arrival := across * middle + normal * WholeHouse.entry_reach(map, room, side, RoomOccupants.ENTRY_RADIUS) * (dims.x if absf(normal.x) > 0.5 else dims.y)
		var spot := Vector2(arrival.x, arrival.z)
		for thing: Dictionary in things:
			check(away(spot, thing["hull"]) >= EntityView.BODY_WIDTH * 0.5 * scale, "room %s: %s covers an arrival spot" % [room, thing["name"]])
		spots.append(spot)
	var hulls: Array[PackedVector2Array] = []
	for thing: Dictionary in things:
		hulls.append(thing["hull"])
	var wells: Array[Rect2] = []
	for hole: Rect2 in RoomExits.stairwells(view):
		wells.append(Rect2(hole.position * dims, hole.size * dims))
	var width := narrowest(inside, hulls, spots, wells, scale)
	print("walk: room %s, %d meshes of things, %d ways and wells, narrowest %.1f m, nearest thing %.2f m inside the walls" % [room, hulls.size(), spots.size() - 1 + wells.size(), width, spare])
	if width > 0.0:
		return
	var shutting := PackedStringArray()
	for thing: Dictionary in things:
		var others: Array[PackedVector2Array] = []
		for other: Dictionary in things:
			if other["name"] != thing["name"]:
				others.append(other["hull"])
		if not shutting.has(thing["name"]) and narrowest(inside, others, spots, wells, scale) > 0.0:
			shutting.append(thing["name"])
	check(false, "room %s: no clear walk through it; shut by %s" % [room, ", ".join(shutting) if not shutting.is_empty() else "more than one thing"])

func check_bare_patches() -> void:
	var plan := {"inside": [4.0, 4.0, 3.0, 3.0], "bare_earth": {"thresholds": [[-1.0, -3.0, 2.0, 1.0]], "around": {"bread_oven": 1.0}}}
	var items := [{"kind": "table", "position": Vector3.ZERO}, {"kind": "bread_oven", "position": Vector3(-1.75, 0.0, 2.5)}]
	var patches := HouseInside.bare_patches(plan, Vector2(2.0, 1.0), items)
	check(patches == [Rect2(-0.5, -3.0, 1.0, 1.0), Rect2(-2.0, 1.5, 0.75, 1.5)], "Earth at the threshold and the settled oven stops at both walls")

func check_ground_around(room: String, plan: Dictionary, view: MapRoomView) -> void:
	var small: bool = TypedRead.flag(plan, BuildingIndex.SMALL)
	var ground := RoomGroundFrame.ground_node(view)
	var laid := ground.get_node_or_null(RoomAttach.GROUND_NODE) as MeshInstance3D
	if laid == null:
		check(not small, "room %s: a house smaller than its room has its floor" % room)
		return
	var dims: Vector2 = map.layout.dims_of(room)
	var floored := flat_of(laid, dims)
	if not small:
		check(floored.grow(0.01).encloses(Rect2(dims * -Grid.SIZE / 2.0, dims * Grid.SIZE)), "room %s: a house as big as its room is floored to the room's sides" % room)
		return
	var house := WholeHouse.stands_on(map, room)
	if plan.has("bare_earth"):
		var earth := laid.get_node_or_null(HouseInside.EARTH) as MeshInstance3D
		var mesh: ArrayMesh = (earth.mesh as ArrayMesh) if earth != null else null
		check(mesh != null, "room %s exposes the ground through the boards" % room)
		if mesh != null:
			var soil := TypedRead.dict(plan, "bare_earth")
			var patches := TypedRead.arr(soil, "thresholds").size() + TypedRead.dict(soil, "around").size()
			check(mesh.surface_get_array_len(0) >= 4 * patches, "room %s has bare ground at the way and the named furniture" % room)
			check(WholeHouse.inside_of(plan).grow(CENTIMETRE).encloses(flat_of(earth, dims)), "room %s keeps bare ground inside its walls" % room)
	check(floored.position.distance_to(house.position) < 0.01 and floored.end.distance_to(house.end) < 0.01,
		"room %s: the room's floor ends in the walls, at %s, not %s" % [room, house, floored])
	var frame: StringName = map.layout.drawn_frame(map.layout.frame_of(room))
	check(FrameLandFile.has(map, frame), "room %s: the frame's own land meets the walls" % room)
	var look := laid.material_override as ShaderMaterial
	for child: Node in ground.get_children():
		var other := child as MeshInstance3D
		if other == null or other == laid or not other.material_override is ShaderMaterial:
			continue
		if (other.material_override as ShaderMaterial).shader == look.shader:
			check(house.grow(0.01).encloses(flat_of(other, dims)), "room %s: %s is a second ground outside the walls" % [room, other.name])

func flat_of(piece: MeshInstance3D, dims: Vector2) -> Rect2:
	var box: AABB = piece.transform * piece.mesh.get_aabb()
	return Rect2(Vector2(box.position.x, box.position.z) * dims, Vector2(box.size.x, box.size.z) * dims)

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
	var at := WholeHouse.metres_along(face, side, WholeHouse.metres_per_unit(map, room))
	var plan := WholeHouse.plan_of(map, room)
	var spot := Vector3.UP.cross(normal) * at + Vector3.UP * TypedRead.num(window, "height") * 0.5 * BuildingIndex.drawn_at(plan)
	check_eq(not struck(walls, spot, normal, BuildingIndex.reach_of(TypedRead.arr(plan, "body"), normal)), open, "%s: the doorway is open" % where)

func check_way(where: String, room: String, way: WayObject, open: bool, known: bool) -> void:
	var drawn := way.find_children("*", "VisualInstance3D", true, false).any(func(node: Node) -> bool: return (node as Node3D).is_visible_in_tree())
	var seen := InsideOnly.shows(way, room)
	if not open:
		check(not drawn or not seen, "%s: nothing of the way stands on the closed wall, but %s does" % [where, way.shown])
		return
	check(way.get_node_or_null(NodePath(WayObject.FRAME_NODE)) == null, "%s: the way adds no casing to that of the house" % where)
	check(way.shown not in [WayObject.WALLED, WayObject.COVER], "%s: the open doorway is not filled up: %s" % [where, way.shown])
	if not known or not WayObject.draws_face(way.row, way.face):
		return
	for ajar: bool in [false, true, false]:
		way.draw_state(ajar, true)
		var leaves := way.get_children().filter(func(node: Node) -> bool: return str(node.name).begins_with(WayObject.LEAF_NODE) and not node.is_queued_for_deletion())
		check_eq(leaves.size(), int(WayObject.hangs_leaf(way.row, way.face)), "%s: the doorway holds the leaf of its way and no other" % where)
		if not WayObject.hung_leaves(way).is_empty():
			check_eq(way.stands_open(), ajar, "%s: the leaf turns with its way" % where)
