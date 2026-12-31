class_name WholeHouse
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const HOUSES := "res://data/house_kit/whole_houses.json"
const OUTSIDES := "res://data/house_kit/whole_outsides.json"
const FOLDER := "res://data/house_kit/whole/"
const WHOLE := "whole"
const HEARTH := "hearth"
const SHELF := "shelf"
const SHELVES := "shelves"
const YARD := "yard"
const HEARTH_ROOM: float = 1.6
const INNER: float = 7.5
const WALL_THICK: float = 1.0
const AT_WALL: float = 1.0
const GLASS_NEAR: float = 1.2
const JAMB: float = 0.3

static func plans() -> Dictionary:
	var found := {}
	for row: Dictionary in TypedRead.arr(TypedRead.dict_of(JsonFile.fixed(HOUSES)), "houses"):
		var rooms := TypedRead.arr(row, "rooms")
		var plan := HouseKitCrown.stood_on(rooms, TypedRead.dict_of(JsonFile.fixed(FOLDER + TypedRead.text(row, "design") + ".json")))
		if not plan.is_empty():
			found[rooms[0]] = plan
	return found

static func drawn_outside(space: String, row: Dictionary) -> Dictionary:
	var drawn := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(OUTSIDES)), "spaces"), space)
	return row if drawn.is_empty() else row.merged({"key": drawn["key"], "placements": drawn["placements"]}, true)

static func is_whole(plan: Dictionary) -> bool:
	return TypedRead.flag(plan, WHOLE)

static func plan_of(catalogue: MapCatalogue, room: String) -> Dictionary:
	var plan := TypedRead.dict(TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), room), "plan")
	return plan if is_whole(plan) else {}

static func all_rooms() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for row: Dictionary in TypedRead.arr(TypedRead.dict_of(JsonFile.fixed(HOUSES)), "houses"):
		for room: String in TypedRead.arr(row, "rooms"):
			found[room] = true
	return found

static func spans_on(way: Dictionary, id: String, length: float, offset: Vector2) -> Array:
	var half := length * 0.5
	var face := Grid.SIZE * 0.5 - 0.5
	for end: Dictionary in TypedRead.dict(way, "faces").values():
		var window := TypedRead.dict(end, "window")
		var at := TypedRead.arr(window, "at")
		if TypedRead.text(end, "room") != id or WayRecords.unseen(end) or at.size() != 2:
			continue
		var spot := Vector3(TypedRead.num_of(at[0]) - offset.x, 0.0, offset.y - TypedRead.num_of(at[1]))
		var along := spot.dot(RectIndex.side_normal(Grid.SIDES.find(TypedRead.text(end, "dir"))).cross(Vector3.UP))
		var gap := TypedRead.num(window, "width") * 0.5 + JAMB
		return [{"from": -half, "to": along - gap, "kind": "wall", "face": face}, {"from": along - gap, "to": along + gap, "kind": "gate", "face": face},
			{"from": along + gap, "to": half, "kind": "wall", "face": face}]
	return [{"from": -half, "to": half, "kind": "wall", "face": face}]

static func faces_on(edge: String, finishes: Dictionary) -> Array[Array]:
	var faces: Array[Array] = []
	for face: Array in SidePieces.sides_of(edge):
		if TypedRead.int_val(face[1]) >= 0 and is_whole(TypedRead.dict(TypedRead.dict(finishes, str(face[0])), "plan")):
			faces.append(face)
	return faces

static func span_of(body: Array, side: int, centre: Vector3) -> Array[Vector3]:
	var normal := RectIndex.side_normal(side)
	var line := centre + normal * (reach_of(body, normal) - HouseKitCrown.PROUD)
	var along := Vector3.UP.cross(normal)
	return [line - along * reach_of(body, -along), line + along * reach_of(body, along)]

static func reach_of(body: Array, normal: Vector3) -> float:
	var at := 0 if normal.x < -0.5 else (1 if normal.x > 0.5 else (2 if normal.z < -0.5 else 3))
	return TypedRead.num_of(body[at])

static func states_on(finish: Dictionary, side: int) -> Array[Dictionary]:
	var states: Array[Dictionary] = [finish]
	var plan := TypedRead.dict(finish, "plan")
	for part: Dictionary in TypedRead.arr(plan, HouseWays.DOORS):
		if TypedRead.text(part, "side") == Grid.SIDES[side]:
			states.append(finish.merged({"plan": HouseWays.opened_by(plan, part)}, true))
	return states

static func rows_of(finish: Dictionary, room: String, side: int, window: Dictionary) -> Array:
	var facing := Grid.SIDES[side]
	var states := states_on(finish, side)
	for state: Dictionary in states:
		var rows := HouseKitCrown.ground_frame(state, room, facing, window)
		if not rows.is_empty():
			return rows
	push_error("the whole house of %s has no doorway where the way %s stands" % [room, facing])
	for state: Dictionary in states:
		if TypedRead.arr(HouseKitCrown.frame_of(state, room, facing), "way").is_empty() == window.is_empty():
			return laid_rows(state, room, facing)
	return laid_rows(finish, room, facing)

static func laid_rows(finish: Dictionary, room: String, facing: String) -> Array:
	var ground := TypedRead.arr(TypedRead.dict(finish, "plan"), "miniature_ground")
	return TypedRead.arr(HouseKitCrown.frame_of(finish, room, facing), "rows").map(func(at: Variant) -> Dictionary: return TypedRead.dict_of(ground[roundi(TypedRead.num_of(at))]))

static func stand(holder: Node3D, pieces: SidePieces, catalogue: MapCatalogue, edge: String, tile: Vector4i, faces: Array[Array], finishes: Dictionary, blind: bool) -> void:
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	var marked := false
	holder.set_meta(SideKitDraw.CLOSED_META, [edge, SideKitDraw.side_state(catalogue, edge), PackedStringArray()])
	for face: Array in faces:
		var room := str(face[0])
		var side := TypedRead.int_val(face[1])
		var normal := RectIndex.side_normal(side)
		var seat: Vector2 = sockets[room]
		var line := SideKitDraw.wall_line(pieces, edge, sockets, catalogue.layout, tile)
		if not SideKitDraw.along_tile(Vector3(line.x, line.y, line.z), normal) or SideKitDraw.frame_edge(pieces, catalogue, room, side, true) != edge:
			continue
		var finish := TypedRead.dict(finishes, room)
		var plan := TypedRead.dict(finish, "plan")
		var middle := SideKitDraw.frame_centre(catalogue.layout, room, side, tile) - normal * HouseKitCrown.PROUD
		var centre := Vector3(middle.x, seat.x - tile.y * Grid.LEVEL_HEIGHT, middle.z)
		var window := {} if blind else TypedRead.dict(HouseDoor.drawn_face(catalogue, room, Grid.SIDES[side]), "window")
		pour(holder, catalogue, plan, rows_of(finish, room, side, window), centre)
		lay_yard(holder, plan, Grid.SIDES[side], centre)
		if not marked:
			marked = true
			var span := span_of(TypedRead.arr(plan, "body"), side, centre)
			holder.set_meta("plane_center", (span[0] + span[1]) * 0.5 + Vector3.UP * seat.y * 0.5)
			holder.set_meta("plane_span", span)
			holder.set_meta("plane_normal", normal)

static func pour(holder: Node3D, catalogue: MapCatalogue, plan: Dictionary, rows: Array, centre: Vector3) -> void:
	var rooms := TypedRead.arr(plan, "rooms")
	var walls := HouseKitCrown.Pour.new(true)
	var panes := HouseKitCrown.Panes.new(str(rooms[0]), false)
	var laid := {"placements": rows, "rooms": rooms, "family": plan.get("family", "")}
	panes.lodge(laid, str(rooms[0]), WindowLight.use_of(catalogue, rooms))
	HouseKitCrown.append_plan(laid, centre, walls, walls, panes)
	for node: MeshInstance3D in walls.nodes():
		node.name = "WholeWall"
		if TypedRead.flag(plan, "old"):
			PieceSurfaces.dress(node, {&"house_age": HouseKitCrown.OLD})
		PieceSurfaces.dress(node, {&"house_shade": HouseKitCrown.shade_of(str(rooms[0]))})
		holder.add_child(node, true)
	if not panes.poses.is_empty():
		var glass := panes.node()
		glass.set_meta(SideKitDraw.GLASS_META, true)
		holder.add_child(glass, true)

static func lay_yard(holder: Node3D, plan: Dictionary, facing: String, centre: Vector3) -> void:
	var rows := TypedRead.arr(plan, YARD).filter(func(row: Dictionary) -> bool: return TypedRead.text(row, "key").ends_with("/" + facing))
	if rows.is_empty():
		return
	var ground := HouseKitCrown.Pour.new(true)
	HouseKitCrown.append_plan({"placements": rows, "family": ""}, centre, ground, ground, HouseKitCrown.Panes.new("", false))
	for node: MeshInstance3D in ground.nodes():
		node.name = "WholeYard"
		node.remove_meta("opaque_material")
		holder.add_child(node, true)

static func set_in(catalogue: MapCatalogue, room: String, facing: String) -> float:
	var plan := plan_of(catalogue, room)
	if not plan.has(YARD) or not Grid.SIDES.has(facing):
		return 0.0
	var normal := RectIndex.side_normal(Grid.SIDES.find(facing))
	var half := BuildingIndex.plot_of(plan) * Grid.SIZE * 0.5
	var gap := (half.x if absf(normal.x) > 0.5 else half.y) + HouseKitCrown.PROUD - reach_of(TypedRead.arr(plan, "body"), normal)
	return gap if gap > WALL_THICK else 0.0

static func seat_of(catalogue: MapCatalogue, room: String, kind: String) -> Dictionary:
	var hearth := TypedRead.dict(plan_of(catalogue, room), HEARTH)
	if kind != HEARTH or hearth.is_empty():
		return {}
	var at := TypedRead.arr(hearth, "at")
	var normal := RectIndex.side_normal(Grid.SIDES.find(TypedRead.text(hearth, "side")))
	return {"position": Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1])), "yaw": PropPlan.facing(-normal), "side": -1, "lane_ok": true}

static func before_glass(room: MapRoomView, slot: Dictionary, radius: float) -> bool:
	var at: Vector3 = slot["position"]
	for side: int in Grid.SIDES.size():
		var glass := TypedRead.arr(RoomBuild.side(room, side), "glass")
		var normal := RectIndex.side_normal(side)
		if glass.is_empty() or at.dot(normal) + radius < TypedRead.num(RoomBuild.side(room, side), "half") - GLASS_NEAR:
			continue
		var along := at.dot(Vector3.UP.cross(normal))
		if glass.any(func(pane: Rect2) -> bool: return absf(along - pane.get_center().x) < radius + pane.size.x * 0.5):
			return true
	return false

static func held_for(catalogue: MapCatalogue, room: String, items: Array[Dictionary]) -> Array[Vector3]:
	var held: Array[Vector3] = []
	var seat := seat_of(catalogue, room, HEARTH)
	if not seat.is_empty() and items.any(func(item: Dictionary) -> bool: return PropNames.kind_of(str(item["prop"])) == HEARTH):
		var at: Vector3 = seat["position"]
		held.append(Vector3(at.x, at.z, HEARTH_ROOM))
	return held

static func toward(catalogue: MapCatalogue, room: String, kind: String, asked: String) -> String:
	var side := TypedRead.text(plan_of(catalogue, room), SHELVES)
	return side if kind == SHELF and not side.is_empty() else asked

static func gather(catalogue: MapCatalogue, room: String, group: Node3D, records: Array) -> void:
	var plan := plan_of(catalogue, room)
	if not plan.has(YARD):
		return
	for piece: Node in group.get_children():
		if piece is Node3D:
			(piece as Node3D).position = drawn_in(plan, (piece as Node3D).position)
	for record: Dictionary in records:
		var at: Vector3 = record["position"]
		record["position"] = drawn_in(plan, at)

static func drawn_in(plan: Dictionary, at: Vector3) -> Vector3:
	var body := TypedRead.arr(plan, "body")
	return Vector3(nearer(at.x, reach_of(body, Vector3(signf(at.x), 0.0, 0.0))), at.y, nearer(at.z, reach_of(body, Vector3(0.0, 0.0, signf(at.z)))))

static func nearer(at: float, reach: float) -> float:
	var inner := minf(reach - WALL_THICK, INNER)
	var far := INNER - absf(at)
	return signf(at) * (inner - far if far < AT_WALL else absf(at) * (inner - AT_WALL) / (INNER - AT_WALL))
