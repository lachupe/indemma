# tier: map timeout=600
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const CENTIMETRE: float = 0.01
const STEP_IN: float = 0.6

var failed: bool = false
var map: MapCatalogue
var pieces: SidePieces
var chunks := SideChunks.new()

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	map = loaded["catalogue"]
	var ways: BakedEdges = BakedEdges.of(map)
	pieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null or not chunks.read(MapBake.in_map(map, SideChunks.FILE)):
		skip("the checkout has no baked sides")
		return
	BuildingIndex.new().configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	var rooms := WholeHouse.all_rooms()
	check(rooms.size() > 0, "whole houses are shipped")
	var ceilings := 0
	for room: String in rooms:
		check_walls(room)
		ceilings += int(check_ceiling(room, loaded["overlay"]))
	check(ceilings > 0, "a small house under a ceiling of its own is measured")
	print("whole houses: %d, small ones under a ceiling: %d" % [rooms.size(), ceilings])
	end_test(1 if failed else 0)

## The walls as the game draws them: tile by tile, from the sides each tile is told of.
func check_walls(room: String) -> void:
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.take_pieces(pieces)
	draw.follow_discovery()
	var poured: Dictionary[String, int] = {}
	for tile: Vector4i in pieces.tiles_of_room(room).keys():
		var key := tile
		key.x = chunks.frames.find(pieces.frames[tile.x])
		var decoded := SideChunks.decode(chunks.blob(key))
		if decoded.is_empty():
			continue
		var indices := PackedInt32Array()
		for named: String in decoded["edges"]:
			indices.append(pieces.edge_index.get(named, -1) if SidePieces.rooms_of(named).has(room) else -1)
		decoded.merge({"game_edges": indices, "drawn": PackedStringArray(), "count": 0}, true)
		var posed := SideDraw.pose_chunk(decoded, pieces, {}, {})
		posed["layers"] = {}
		posed["banks"] = []
		posed["kits"] = []
		draw.fill().posed[tile] = posed
		draw.upload(tile)
		for part: Node in draw.built[tile].get_children():
			if part.find_children("WholeWall*", "MeshInstance3D", true, false).is_empty():
				continue
			var edge := str(part.get_meta(SideKitDraw.KEY_META))
			poured[edge] = poured.get(edge, 0) + 1
			check(part.has_meta("plane_center"), "room %s: the wall on %s can be cut away" % [room, edge])
	for side: int in Grid.SIDES.size():
		var edge := SideKitDraw.frame_edge(pieces, map, room, side, true)
		check(poured.get(edge, 0) == 1, "room %s: the game draws the %s wall (%s) once, not %d times" % [room, Grid.SIDES[side], edge, poured.get(edge, 0)])
	draw.free()

func check_ceiling(room: String, overlay: MapOverlay) -> bool:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, room)
	var ceiling: MeshInstance3D = RoomCeiling.build(view, map, overlay)
	var body := WholeHouse.stands_on(map, room)
	var measured := body.has_area() and ceiling.mesh != null and ceiling.mesh.get_surface_count() > 0
	if measured:
		var metres := WholeHouse.metres_per_unit(map, room)
		var box := ceiling.transform * ceiling.mesh.get_aabb()
		var laid := Rect2(Vector2(box.position.x, box.position.z) * metres, Vector2(box.size.x, box.size.z) * metres)
		check(body.grow(CENTIMETRE).encloses(laid), "room %s: the ceiling ends in the walls, %s of %s" % [room, laid, body])
		var plan := WholeHouse.plan_of(map, room)
		var top := TypedRead.num(plan, "wall_top")
		check(flat_height(ceiling) <= top + CENTIMETRE, "room %s: the ceiling hangs at %.2f m, no higher than its walls of %.2f m" % [room, flat_height(ceiling), top])
		for side: int in Grid.SIDES.size():
			var low := lowest_before_door(ceiling, room, side, plan, metres)
			var tall := TypedRead.num(TypedRead.dict(HouseDoor.drawn_face(map, room, Grid.SIDES[side]), "window"), "height", 0.0) * BuildingIndex.drawn_at(plan)
			check(low >= tall, "room %s: no beam hangs before its %s doorway: %.2f m over the floor, the doorway is %.2f m tall" % [room, Grid.SIDES[side], low, tall])
		check(laid.grow(CENTIMETRE).encloses(WholeHouse.inside_of(WholeHouse.plan_of(map, room))), "room %s: the ceiling reaches every wall, %s" % [room, laid])
	elif body.has_area():
		check(WholeHouse.is_open(map, room), "room %s: a small house has no ceiling only where its roof is one" % room)
	ceiling.free()
	view.free()
	return measured

## How high the ceiling meets the walls: the plank floor overhead, or the foot of a vault.
func flat_height(ceiling: MeshInstance3D) -> float:
	return float((ceiling.get_meta("ceiling_plan") as Dictionary)["edge"]) * ceiling.scale.y

## The lowest of the ceiling over the step within a doorway.
func lowest_before_door(ceiling: MeshInstance3D, room: String, side: int, plan: Dictionary, metres: Vector2) -> float:
	var window := TypedRead.dict(HouseDoor.drawn_face(map, room, Grid.SIDES[side]), "window")
	if window.is_empty():
		return INF
	var normal := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(normal)
	var middle := WayObject.window_transform({"window": window, "dir": Grid.SIDES[side]}).origin.dot(across)
	var half := TypedRead.num(window, "width") * BuildingIndex.drawn_at(plan) * 0.5
	var line := BuildingIndex.reach_of(TypedRead.arr(plan, WholeHouse.INSIDE), normal)
	var low := INF
	var faces := ceiling.transform * ceiling.mesh.get_faces()
	for k: int in range(0, faces.size(), 3):
		var box := AABB(Vector3(faces[k].x * metres.x, faces[k].y, faces[k].z * metres.y), Vector3.ZERO)
		for next: int in 2:
			box = box.expand(Vector3(faces[k + next + 1].x * metres.x, faces[k + next + 1].y, faces[k + next + 1].z * metres.y))
		var along := box.get_center().dot(across)
		var wide := box.size.dot(across.abs()) * 0.5
		var out := box.get_center().dot(normal) + box.size.dot(normal.abs()) * 0.5
		if absf(along - middle) < half + wide and out > line - STEP_IN:
			low = minf(low, box.position.y)
	return low
