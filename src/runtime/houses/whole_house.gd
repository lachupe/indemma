class_name WholeHouse
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const HOUSES := "res://data/house_kit/whole_houses.json"
const OUTSIDE_FOLDER := "res://data/house_kit/whole_outside/"
const OUTSIDES := "outsides"
const LISTS: Array[String] = ["houses", "under"]
const FOLDER := "res://data/house_kit/whole/"
const HEARTH := "hearth"
const STOVE := "stove"
const STOVE_BACK: float = 0.2
const PIPE_IN: float = 0.3
const SHELF := "shelf"
const SHELVES := "shelves"
const SMALL_PLAN := "small_plan"
const OPEN_ROOF := "clear_ceiling"
const INSIDE := "inside"
const STANDING := "stands"
const HEARTH_ROOM: float = 1.6
const INNER: float = 7.5
const WALL_THICK: float = 1.0
const AT_WALL: float = 1.0
const GLASS_NEAR: float = 1.2
const JAMB: float = 0.3
const BODY_IN: float = 0.6
const AT_DOOR: float = 0.06
const FLAT: float = 0.15
const SLACK: float = 0.04
const DOOR_DEEP: float = 1.2
const LANE: float = 0.45
const WALK_STEP: float = 0.2
const SHIFT_STEP: float = 0.4
const WALL_PULL: float = 2.0

const POURED := &"whole_house_poured"

class Poured:
	extends RefCounted

	var walls := HouseKitCrown.Pour.new(true)
	var panes: HouseKitCrown.Panes
	var pouring := Mutex.new()

static func listed() -> Array:
	var doc := TypedRead.dict_of(JsonFile.fixed(HOUSES))
	var rows: Array = []
	for name: String in LISTS:
		rows.append_array(TypedRead.arr(doc, name))
	return rows

static func plans() -> Dictionary:
	var found := {}
	for row: Dictionary in listed():
		var rooms := TypedRead.arr(row, "rooms")
		var plan := HouseKitCrown.stood_on(rooms, TypedRead.dict_of(JsonFile.fixed(FOLDER + TypedRead.text(row, "design") + ".json")))
		if not plan.is_empty():
			found[rooms[0]] = plan
	return found

static func drawn_outside(space: String, row: Dictionary) -> Dictionary:
	var name := TypedRead.text(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HOUSES)), OUTSIDES), space)
	if name.is_empty():
		return row
	var drawn := TypedRead.dict_of(JsonFile.fixed(OUTSIDE_FOLDER + name + ".json"))
	return row.merged({"key": drawn["key"], "placements": drawn["placements"], "shut": TypedRead.arr(drawn, "shut"), "old": drawn["old"]}, true)

static func is_whole(plan: Dictionary) -> bool:
	return TypedRead.flag(plan, BuildingIndex.WHOLE_PLAN)

static func plan_of(catalogue: MapCatalogue, room: String) -> Dictionary:
	var plan := TypedRead.dict(TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), room), "plan")
	return plan if is_whole(plan) else {}

static func is_small(catalogue: MapCatalogue, room: String) -> bool:
	return TypedRead.flag(plan_of(catalogue, room), BuildingIndex.SMALL)

static func is_open(catalogue: MapCatalogue, room: String) -> bool:
	return TypedRead.flag(plan_of(catalogue, room), OPEN_ROOF)

static func shade_over(catalogue: MapCatalogue, room: String) -> AABB:
	if not is_open(catalogue, room):
		return AABB()
	var metres := metres_per_unit(catalogue, room)
	var stood := stands_on(catalogue, room)
	var walls := Rect2(stood.position / metres, stood.size / metres)
	if not walls.has_area():
		walls = Rect2(-Vector2.ONE * Grid.SIZE * 0.5, Vector2.ONE * Grid.SIZE)
	return AABB(Vector3(walls.position.x, TypedRead.num(plan_of(catalogue, room), "wall_top"), walls.position.y), Vector3(walls.size.x, 0.0, walls.size.y))

static func inside_of(plan: Dictionary) -> Rect2:
	var lines := TypedRead.arr(plan, INSIDE)
	if lines.size() != 4:
		return Rect2()
	var low := -Vector2(TypedRead.num_of(lines[0]), TypedRead.num_of(lines[2]))
	return Rect2(low, Vector2(TypedRead.num_of(lines[1]), TypedRead.num_of(lines[3])) - low)

static func stands_within(plan: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for row: Array in TypedRead.arr(plan, STANDING):
		found.append(Rect2(TypedRead.num_of(row[0]), TypedRead.num_of(row[1]), TypedRead.num_of(row[2]), TypedRead.num_of(row[3])))
	return found

static func line_in_room(plan: Dictionary, normal: Vector3) -> float:
	var plot := BuildingIndex.plot_of(plan)
	return BuildingIndex.reach_of(TypedRead.arr(plan, INSIDE), normal) / (plot.x if absf(normal.x) > 0.5 else plot.y)

static func metres_per_unit(catalogue: MapCatalogue, room: String) -> Vector2:
	if catalogue.layout == null:
		return Vector2.ONE
	var size := RectIndex.size_basis(catalogue.layout, room)
	return Vector2(size.x.x, size.z.z)

static func inside_in_room(catalogue: MapCatalogue, room: String, margin: float) -> Rect2:
	var inside := inside_of(plan_of(catalogue, room)).grow(-margin)
	if not inside.has_area():
		return Rect2()
	var metres := metres_per_unit(catalogue, room)
	return Rect2(inside.position / metres, inside.size / metres)

static func floor_in(catalogue: MapCatalogue, room: String, cell: Rect2, placement: Transform3D) -> Rect2:
	var inside := inside_in_room(catalogue, room, 0.0)
	if not inside.has_area():
		return cell
	var middle := placement * Vector3(inside.get_center().x, 0.0, inside.get_center().y)
	var size := inside.size * Vector2(flat(placement.basis.x).length(), flat(placement.basis.z).length())
	return Rect2(flat(middle) - size * 0.5, size)

static func kept_inside(catalogue: MapCatalogue, room: String, at: Vector3) -> Vector3:
	var inside := inside_in_room(catalogue, room, BODY_IN * BuildingIndex.drawn_at(plan_of(catalogue, room)))
	if not inside.has_area():
		return at
	return Vector3(clampf(at.x, inside.position.x, inside.end.x), at.y, clampf(at.z, inside.position.y, inside.end.y))

static func entry_reach(catalogue: MapCatalogue, room: String, side: int, free: float) -> float:
	var lines := TypedRead.arr(plan_of(catalogue, room), INSIDE)
	if lines.size() != 4:
		return free
	var normal := RectIndex.side_normal(side)
	return minf(free, (BuildingIndex.reach_of(lines, normal) - AT_DOOR) / absf(flat(normal).dot(metres_per_unit(catalogue, room))))

static func all_rooms() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for row: Dictionary in listed():
		for room: String in TypedRead.arr(row, "rooms"):
			found[room] = true
	return found

static func takes(room: String) -> bool:
	return listed().any(func(row: Dictionary) -> bool: return room in TypedRead.arr(row, "rooms"))

## How far from the middle of its wall a doorway stands, in metres: its record tells it in the room's own frame, which is stretched over the room.
static func metres_along(face: Dictionary, side: int, metres: Vector2, offset := Vector2.ZERO) -> float:
	var at := TypedRead.arr(TypedRead.dict(face, "window"), "at")
	if at.size() != 2:
		return 0.0
	var spot := Vector3((TypedRead.num_of(at[0]) - offset.x) * metres.x, 0.0, (offset.y - TypedRead.num_of(at[1])) * metres.y)
	return spot.dot(Vector3.UP.cross(RectIndex.side_normal(side)))

static func spans_on(way: Dictionary, id: String, length: float, offset: Vector2, metres := Vector2.ONE) -> Array:
	var half := length * 0.5
	var face := Grid.SIZE * 0.5 - 0.5
	for end: Dictionary in TypedRead.dict(way, "faces").values():
		var window := TypedRead.dict(end, "window")
		if TypedRead.text(end, "room") != id or WayRecords.unseen(end) or TypedRead.arr(window, "at").size() != 2:
			continue
		var along := -metres_along(end, Grid.SIDES.find(TypedRead.text(end, "dir")), metres, offset)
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
	var line := centre + normal * (BuildingIndex.reach_of(body, normal) - HouseKitCrown.PROUD)
	var along := Vector3.UP.cross(normal)
	return [line - along * BuildingIndex.reach_of(body, -along), line + along * BuildingIndex.reach_of(body, along)]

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

static func pour(holder: Node3D, catalogue: MapCatalogue, plan: Dictionary, side: int, window: Dictionary, rows: Array, centre: Vector3) -> void:
	var rooms := TypedRead.arr(plan, "rooms")
	var use := WindowLight.use_of(catalogue, rooms)
	var key := "%s|%s|%s|%s|%s" % [TypedRead.text(plan, "key"), rooms[0], Grid.SIDES[side], window.get("at"), use]
	var poured := poured_side(catalogue, key, plan, rows, use)
	poured.pouring.lock()
	var walls := poured.walls.nodes()
	poured.pouring.unlock()
	for node: MeshInstance3D in walls:
		node.name = "WholeWall"
		node.position = centre
		if TypedRead.flag(plan, "old"):
			PieceSurfaces.dress(node, {&"house_age": HouseKitCrown.OLD})
		PieceSurfaces.dress(node, {&"house_shade": HouseKitCrown.shade_of(str(rooms[0]))})
		holder.add_child(node, true)
	for glass: MultiMeshInstance3D in poured.panes.nodes():
		glass.position = centre
		glass.set_meta(SidePieces.GLASS_META, true)
		holder.add_child(glass, true)

static func poured_side(catalogue: MapCatalogue, key: String, plan: Dictionary, rows: Array, use: WindowLight.Use) -> Poured:
	var kept: Variant = catalogue.derived_get(POURED, key)
	if kept is Poured:
		var known: Poured = kept
		return known
	var rooms := TypedRead.arr(plan, "rooms")
	var made := Poured.new()
	made.panes = HouseKitCrown.Panes.new(str(rooms[0]), false)
	var laid := {"placements": rows, "rooms": rooms, "family": plan.get("family", "")}
	made.panes.lodge(laid, str(rooms[0]), use)
	HouseKitCrown.append_plan(laid, Vector3.ZERO, made.walls, made.walls, made.panes)
	if made.walls.waits.is_empty():
		var first: Poured = catalogue.derived_keep(POURED, key, made)
		return first
	return made

static func stands_on(catalogue: MapCatalogue, room: String) -> Rect2:
	var plan := plan_of(catalogue, room)
	if not TypedRead.flag(plan, BuildingIndex.SMALL):
		return Rect2()
	var body := TypedRead.arr(plan, "body")
	var low := -Vector2(TypedRead.num_of(body[0]), TypedRead.num_of(body[2]))
	return Rect2(low, Vector2(TypedRead.num_of(body[1]), TypedRead.num_of(body[3])) - low).grow(-WALL_THICK * 0.5)

static func set_in(catalogue: MapCatalogue, room: String, facing: String) -> float:
	var plan := plan_of(catalogue, room)
	if not TypedRead.flag(plan, BuildingIndex.SMALL) or not Grid.SIDES.has(facing):
		return 0.0
	var normal := RectIndex.side_normal(Grid.SIDES.find(facing))
	var half := BuildingIndex.plot_of(plan) * Grid.SIZE * 0.5
	var gap := (half.x if absf(normal.x) > 0.5 else half.y) + HouseKitCrown.PROUD * BuildingIndex.drawn_at(plan) - BuildingIndex.reach_of(TypedRead.arr(plan, "body"), normal)
	return maxf(gap, 0.0) / (BuildingIndex.plot_of(plan).x if absf(normal.x) > 0.5 else BuildingIndex.plot_of(plan).y)

static func fire_of(items: Array[Dictionary]) -> String:
	for kind: String in [HEARTH, STOVE]:
		if items.any(func(item: Dictionary) -> bool: return PropNames.kind_of(str(item["prop"])) == kind and item.get("origin") != "seeded"):
			return kind
	return ""

static func seat_of(catalogue: MapCatalogue, room: String, kind: String, items: Array[Dictionary]) -> Dictionary:
	var plan := plan_of(catalogue, room)
	var hearth := TypedRead.dict(plan, HEARTH)
	if hearth.is_empty() or kind.is_empty() or kind != fire_of(items):
		return {}
	var drawn := fire_place(catalogue, room, kind)
	var normal := RectIndex.side_normal(Grid.SIDES.find(TypedRead.text(hearth, "side")))
	var at := drawn_from(plan, drawn) if TypedRead.flag(plan, BuildingIndex.SMALL) else drawn
	return {"position": at, "yaw": PropPlan.facing(-normal), "side": -1, "lane_ok": true}

static func fire_place(catalogue: MapCatalogue, room: String, kind: String) -> Vector3:
	var hearth := TypedRead.dict(plan_of(catalogue, room), HEARTH)
	var at := TypedRead.arr(hearth, "at")
	var place := Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))
	if kind == STOVE and not hearth.has("stove_depth"):
		place += RectIndex.side_normal(Grid.SIDES.find(TypedRead.text(hearth, "side"))) * STOVE_BACK
	var dims := catalogue.layout.dims_of(room) if catalogue.layout != null else Vector2.ONE
	return place / Vector3(dims.x, 1.0, dims.y)

static func chimney_box(plan: Dictionary) -> AABB:
	for row: Dictionary in TypedRead.arr(plan, "placements"):
		if TypedRead.text(row, "part") == "chimney":
			var origin := TypedRead.arr(row, "origin")
			var wide := TypedRead.arr(row, "size")
			var size := Vector3(TypedRead.num_of(wide[0]), TypedRead.num_of(wide[1]), TypedRead.num_of(wide[2]))
			return AABB(Vector3(TypedRead.num_of(origin[0]), TypedRead.num_of(origin[1]), TypedRead.num_of(origin[2])) - size * 0.5, size)
	return AABB()

static func raise_pipe(catalogue: MapCatalogue, room: String, group: Node3D, items: Array[Dictionary]) -> void:
	var plan := plan_of(catalogue, room)
	var chimney := chimney_box(plan)
	var fitted := TypedRead.dict(plan, HEARTH).has("stove_depth")
	if not chimney.has_volume() or (not fitted and fire_of(items) != STOVE):
		return
	for holder: Node in group.get_children():
		if str(holder.get_meta("kind", "")) != STOVE:
			continue
		var stove := holder as Node3D
		if fitted and stove.has_meta("exact"):
			var extent: AABB = stove.get_meta("extent")
			var bottom := extent.end.y - 0.03 / stove.scale.y
			var top := (chimney.position.y + PIPE_IN - stove.position.y) / stove.scale.y
			if top > bottom and not stove.has_node("Flue"):
				var half := 0.26 / stove.scale.x
				var flue := AABB(Vector3(-half, bottom, -half), Vector3(half * 2.0, top - bottom, half * 2.0))
				HouseKitCrown.add_course(stove, "Flue", [flue], MaterialLibrary.standard(Color("593a2e"), 0.9))
			continue
		for view: Node in stove.get_children():
			if view is RoomObjectView:
				ObjectVariety.raise_stove_pipe(view as RoomObjectView, (chimney.position.y + PIPE_IN - stove.position.y) / stove.scale.y)

static func glazed(room: MapRoomView) -> bool:
	return range(Grid.SIDES.size()).any(func(side: int) -> bool: return not TypedRead.arr(RoomBuild.side(room, side), "glass").is_empty())

static func before_glass(room: MapRoomView, slot: Dictionary, radius: float) -> bool:
	if room == null or not glazed(room):
		return false
	var stands: Vector3 = slot["position"]
	var dims: Vector2 = RoomBuild.side(room, 0).get("dims", Vector2.ONE)
	var at := stands * Vector3(dims.x, 1.0, dims.y)
	for side: int in Grid.SIDES.size():
		var glass := TypedRead.arr(RoomBuild.side(room, side), "glass")
		var normal := RectIndex.side_normal(side)
		if glass.is_empty() or at.dot(normal) + radius < TypedRead.num(RoomBuild.side(room, side), "half") - GLASS_NEAR:
			continue
		var along := at.dot(Vector3.UP.cross(normal))
		if glass.any(func(pane: Rect2) -> bool: return absf(along - pane.get_center().x) < radius + pane.size.x * 0.5):
			return true
	return false

static func before_glass_drawn(room: MapRoomView, slot: Dictionary, radius: float) -> bool:
	var plan := TypedRead.dict(RoomBuild.side(room, 0), SMALL_PLAN) if room != null else {}
	if plan.is_empty():
		return before_glass(room, slot, radius)
	var at: Vector3 = slot["position"]
	return before_glass(room, {"position": drawn_in(plan, at)}, radius)

static func held_for(catalogue: MapCatalogue, room: String, items: Array[Dictionary], gathered: bool = false) -> Array[Vector3]:
	var held: Array[Vector3] = []
	var kind := fire_of(items)
	var seat := seat_of(catalogue, room, kind, items)
	if not seat.is_empty():
		var at: Vector3 = fire_place(catalogue, room, kind) if gathered else seat["position"]
		held.append(Vector3(at.x, at.z, HEARTH_ROOM))
	if gathered:
		var plan := plan_of(catalogue, room)
		var plot := BuildingIndex.plot_of(plan)
		for stood: Rect2 in stands_within(plan):
			held.append_array(PropSlots.rect_footprints(Rect2(stood.position / plot, stood.size / plot)))
	return held

static func toward(catalogue: MapCatalogue, room: String, kind: String, asked: String) -> String:
	var side := TypedRead.text(plan_of(catalogue, room), SHELVES)
	return side if kind == SHELF and not side.is_empty() else asked

static func gather(catalogue: MapCatalogue, room: String, group: Node3D, records: Array) -> void:
	var plan := plan_of(catalogue, room)
	if not TypedRead.flag(plan, BuildingIndex.SMALL):
		return
	var fitted := TypedRead.dict(plan, HEARTH).has("stove_depth")
	var seat := fire_place(catalogue, room, STOVE) if fitted else Vector3.ZERO
	for piece: Node in group.get_children():
		if piece is Node3D and not piece.has_meta("art"):
			var at := (piece as Node3D).position
			if fitted and piece.get_meta("kind", "") == STOVE and piece.has_meta("exact"):
				(piece as Node3D).position = Vector3(seat.x, at.y, seat.z)
			else:
				(piece as Node3D).position = drawn_in(plan, at)
	for record: Dictionary in records:
		if record.has("art"):
			continue
		var at: Vector3 = record["position"]
		if fitted and record.get("kind") == STOVE and record.get("exact", false):
			record["position"] = Vector3(seat.x, at.y, seat.z)
		else:
			record["position"] = drawn_in(plan, at)

static func drawn_in(plan: Dictionary, at: Vector3) -> Vector3:
	return Vector3(nearer(at.x, line_in_room(plan, Vector3(signf(at.x), 0.0, 0.0))), at.y, nearer(at.z, line_in_room(plan, Vector3(0.0, 0.0, signf(at.z)))))

static func drawn_from(plan: Dictionary, drawn: Vector3) -> Vector3:
	return Vector3(farther(drawn.x, line_in_room(plan, Vector3(signf(drawn.x), 0.0, 0.0))), drawn.y, farther(drawn.z, line_in_room(plan, Vector3(0.0, 0.0, signf(drawn.z)))))

static func farther(drawn: float, reach: float) -> float:
	var inner := minf(reach, INNER)
	var far := inner - absf(drawn)
	return signf(drawn) * (INNER - far if far < AT_WALL else absf(drawn) * (INNER - AT_WALL) / (inner - AT_WALL))

static func nearer(at: float, reach: float) -> float:
	var inner := minf(reach, INNER)
	var far := INNER - absf(at)
	return signf(at) * (inner - far if far < AT_WALL else absf(at) * (inner - AT_WALL) / (INNER - AT_WALL))

static func settle(catalogue: MapCatalogue, room: MapRoomView, group: Node3D, records: Array, furniture: Array) -> void:
	var began := Time.get_ticks_usec()
	FrameBudget.begin(&"props.settle", room.id)
	settle_things(catalogue, room, group, records, furniture)
	var plan := TypedRead.dict(RoomBuild.side(room, 0), SMALL_PLAN)
	if plan.has("bare_earth"):
		HouseInside.expose_earth(room, catalogue, plan, records)
	FrameBudget.end(&"props.settle")
	group.set_meta("settled_usec", Time.get_ticks_usec() - began)

static func settle_things(catalogue: MapCatalogue, room: MapRoomView, group: Node3D, records: Array, furniture: Array) -> void:
	var plan := plan_of(catalogue, room.id)
	var inside := inside_of(plan)
	var scale := BuildingIndex.drawn_at(plan)
	if inside.size == Vector2.ZERO:
		return
	var dims := catalogue.layout.dims_of(room.id) if catalogue.layout != null else Vector2.ONE
	var things := standing(room, group, dims, false, scale)
	var fixed: Array[Rect2] = []
	for layout: Node in furniture:
		for thing: Dictionary in standing(room, layout as Node3D, dims, true, scale):
			var stood: Array[Rect2] = thing["boxes"]
			fixed.append_array(stood)
	var stood_still := stands_within(plan)
	fixed.append_array(stood_still)
	var wells: Array[Rect2] = []
	for hole: Rect2 in RoomExits.stairwells(room):
		wells.append(Rect2(hole.position * dims, hole.size * dims))
	var spots: Array[Vector2] = []
	var kept: Array[Rect2] = stood_still.duplicate()
	var lane := LANE * scale
	var lanes: Array[Rect2] = [Rect2(Vector2.ZERO, Vector2.ZERO).grow(lane)]
	for pair: Array in WayRecords.sides_of(catalogue, room.id):
		var face := TypedRead.dict(TypedRead.dict(TypedRead.dict(WayRecords.sides(catalogue), str(pair[0])), "faces"), str(pair[1]))
		var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
		if side < 0 or not face.has("window"):
			continue
		var window := TypedRead.dict(face, "window")
		var normal := RectIndex.side_normal(side)
		var across := Vector3.UP.cross(normal)
		var along := across * metres_along(face, side, metres_per_unit(catalogue, room.id))
		var out := BuildingIndex.reach_of(TypedRead.arr(plan, INSIDE), normal)
		var jamb := across * TypedRead.num(window, "width") * 0.5 * scale
		var deep := normal * (out - DOOR_DEEP * scale)
		kept.append(between(flat(along - jamb + normal * out), flat(along + jamb + deep)).grow(-SLACK))
		var spot := flat(along) + flat(normal) * metres_per_unit(catalogue, room.id) * entry_reach(catalogue, room.id, side, Grid.SIZE * 0.5)
		spots.append(spot)
		lanes.append(between(spot, flat(along)).grow(lane))
		lanes.append(between(flat(along), Vector2.ZERO).grow(lane))
	for well: Rect2 in wells:
		kept.append(well)
		lanes.append(between(Vector2(well.get_center().x, 0.0), Vector2.ZERO).grow(lane))
		lanes.append(between(well.get_center(), Vector2(well.get_center().x, 0.0)).grow(lane))
	var moved := clear_away(inside, kept, things, records, dims)
	if not moved and not stands_in(lanes, things):
		return
	var boxes: Array[Rect2] = fixed.duplicate()
	boxes.append_array(wells)
	for thing: Dictionary in things:
		var stood: Array[Rect2] = thing["boxes"]
		boxes.append_array(stood)
	if not walks(inside, boxes, spots, wells, scale):
		kept.append_array(lanes)
		clear_away(inside, kept, things, records, dims)

static func stands_in(lanes: Array[Rect2], things: Array[Dictionary]) -> bool:
	for thing: Dictionary in things:
		var boxes: Array[Rect2] = thing["boxes"]
		for box: Rect2 in boxes:
			for lane: Rect2 in lanes:
				if box.intersects(lane):
					return true
	return false

static func flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)

static func between(one: Vector2, other: Vector2) -> Rect2:
	return Rect2(one, Vector2.ZERO).expand(other)

static func standing(room: MapRoomView, group: Node3D, dims: Vector2, fitted: bool, scale: float = 1.0) -> Array[Dictionary]:
	var stretch := Vector3(dims.x, 1.0, dims.y)
	var found: Array[Dictionary] = []
	var guests_of: Dictionary[String, Array] = {}
	for child: Node in group.get_children():
		var guest := child as Node3D
		if guest != null and guest.has_meta("on"):
			var on := str(guest.get_meta("on"))
			if not guests_of.has(on):
				guests_of[on] = []
			guests_of[on].append(guest)
	for child: Node in group.get_children():
		var holder := child as Node3D
		if holder == null or holder.has_meta("hung") or holder.has_meta("on") or holder.has_meta("art"):
			continue
		var meshes := holder.find_children("*", "MeshInstance3D", true, false)
		if holder is MeshInstance3D:
			meshes.append(holder)
		var pose := group.transform * holder.transform
		pose = Transform3D(pose.basis.scaled(stretch) if fitted else pose.basis * scale, pose.origin * stretch)
		var boxes: Array[Rect2] = []
		for node: Node in meshes:
			var drawn := node as MeshInstance3D
			if drawn.mesh == null or not drawn.visible or PropLights.source_effect(drawn):
				continue
			var box: AABB = pose * NatureMeshes.relative_transform(drawn, holder) * drawn.get_aabb()
			var floor_height := DrawnGround.in_room(room, box.get_center() / stretch)
			if box.end.y - floor_height > FLAT and box.position.y - floor_height < EntityView.HEIGHT * scale:
				boxes.append(Rect2(flat(box.position), flat(box.size)))
		if not boxes.is_empty():
			var guests: Array[Node3D] = []
			if holder.has_meta("name"):
				var theirs: Array = guests_of.get(str(holder.get_meta("name")), [])
				guests.assign(theirs)
			found.append({"holder": holder, "boxes": boxes, "guests": guests})
	return found

static func clear_away(inside: Rect2, kept: Array[Rect2], things: Array[Dictionary], records: Array, dims: Vector2) -> bool:
	var moved := false
	for thing: Dictionary in things:
		var boxes: Array[Rect2] = thing["boxes"]
		var alone: Array[Rect2] = []
		if fits(inside.grow(SLACK), kept, alone, boxes, Vector2.ZERO):
			continue
		var others: Array[Rect2] = []
		for other: Dictionary in things:
			if other["holder"] != thing["holder"]:
				var theirs: Array[Rect2] = other["boxes"]
				others.append_array(theirs)
		var shift := place_for(inside, kept, others, boxes)
		if shift == Vector2.ZERO:
			continue
		moved = true
		var by := Vector3(shift.x / dims.x, 0.0, shift.y / dims.y)
		var host: Node3D = thing["holder"]
		var guests: Array[Node3D] = thing["guests"]
		var movers: Array[Node3D] = guests.duplicate()
		movers.append(host)
		for mover: Node3D in movers:
			for record: Dictionary in records:
				var at: Vector3 = record["position"]
				if str(record.get("item", "")) == str(mover.get_meta("item", "")) and flat(at - mover.position).length() < WALK_STEP:
					record["position"] = at + by
					break
			mover.position += by
		for i: int in boxes.size():
			boxes[i] = Rect2(boxes[i].position + shift, boxes[i].size)
	return moved

static func fits(inside: Rect2, kept: Array[Rect2], others: Array[Rect2], boxes: Array[Rect2], shift: Vector2) -> bool:
	for box: Rect2 in boxes:
		var moved := Rect2(box.position + shift, box.size)
		if not inside.encloses(moved):
			return false
		for taken: Rect2 in kept:
			if moved.intersects(taken):
				return false
		for other: Rect2 in others:
			if moved.intersects(other) and not box.intersects(other):
				return false
	return true

static func wall_gap(inside: Rect2, box: Rect2) -> float:
	var low := box.position - inside.position
	var high := inside.end - box.end
	return minf(minf(low.x, low.y), minf(high.x, high.y))

static func place_for(inside: Rect2, kept: Array[Rect2], others: Array[Rect2], boxes: Array[Rect2]) -> Vector2:
	var whole := boxes[0]
	for box: Rect2 in boxes:
		whole = whole.merge(box)
	var room_for := inside.grow(-0.005)
	var least := room_for.position - whole.position
	var far := room_for.end - whole.end
	var most := Vector2(maxf(far.x, least.x), maxf(far.y, least.y))
	var near := Vector2.ZERO.clamp(least, most)
	if fits(inside, kept, others, boxes, near):
		return near
	var gap := wall_gap(inside, Rect2(whole.position + near, whole.size))
	var tries := PackedVector3Array()
	for i: int in ceili((most.x - least.x) / SHIFT_STEP) + 1:
		for j: int in ceili((most.y - least.y) / SHIFT_STEP) + 1:
			var shift := Vector2(minf(least.x + i * SHIFT_STEP, most.x), minf(least.y + j * SHIFT_STEP, most.y))
			var cost := shift.length() + WALL_PULL * absf(wall_gap(inside, Rect2(whole.position + shift, whole.size)) - gap)
			tries.append(Vector3(cost, shift.x, shift.y))
	tries.append(Vector3(0.0, near.x, near.y))
	tries.sort()
	var alone: Array[Rect2] = []
	for around: Array[Rect2] in [others, alone]:
		for row: Vector3 in tries:
			if fits(inside, kept, around, boxes, Vector2(row.y, row.z)):
				return Vector2(row.y, row.z)
	return near

static func walks(inside: Rect2, boxes: Array[Rect2], spots: Array[Vector2], wells: Array[Rect2], scale: float = 1.0) -> bool:
	var half := EntityView.BODY_WIDTH * 0.5 * scale
	var open := inside.grow(-half)
	var wide := int(open.size.x / WALK_STEP) + 1
	var deep := int(open.size.y / WALK_STEP) + 1
	var seen := PackedByteArray()
	seen.resize(wide * deep)
	for box: Rect2 in boxes:
		var taken := box.grow(half)
		var from := Vector2i(((taken.position - open.position) / WALK_STEP).ceil())
		var to := Vector2i(((taken.end - open.position) / WALK_STEP).floor())
		for i: int in range(maxi(from.x, 0), mini(to.x + 1, wide)):
			for j: int in range(maxi(from.y, 0), mini(to.y + 1, deep)):
				seen[j * wide + i] = 1
	var cell := func(at: Vector2) -> int:
		var found := Vector2i(((at - open.position) / WALK_STEP).round()).clamp(Vector2i.ZERO, Vector2i(wide - 1, deep - 1))
		return found.y * wide + found.x
	var start: int = cell.call(Vector2.ZERO)
	if seen[start] == 1:
		return false
	seen[start] = 2
	var queue := PackedInt32Array([start])
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for next: int in [at - 1, at + 1, at - wide, at + wide]:
			if next >= 0 and next < seen.size() and seen[next] == 0 and absi(next % wide - at % wide) <= 1:
				seen[next] = 2
				queue.append(next)
	for spot: Vector2 in spots:
		var there: int = cell.call(spot)
		if seen[there] != 2:
			return false
	for well: Rect2 in wells:
		var beside := well.grow(half + 0.25)
		if not Array(queue).any(func(at: int) -> bool: return beside.has_point(open.position + Vector2(at % wide, floori(float(at) / wide)) * WALK_STEP)):
			return false
	return true
