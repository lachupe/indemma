# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const OLD_NODES: Array[String] = ["Side_", "GroundFrame", "HouseFrame", "CornerPost", "Foundation", "HousePanels"]
const GRAIN: float = 0.25
const CORNER_IN: float = 0.35
const FLOOR_UP: float = 0.6
const FRAME_REACH: float = 0.6
const CENTIMETRE: float = 0.01
const TILES: float = SidePieces.TILE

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
		check_roof(room, plan, buildings.building(buildings.key_held(room)))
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
