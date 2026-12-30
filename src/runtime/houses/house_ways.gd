class_name HouseWays
extends RefCounted

const RECESS: float = 0.28
const DOORS := "doors"
const PAINTED := "painted"

static func on_rooms(design: Dictionary, rooms: Array) -> Array[Dictionary]:
	var cells := TypedRead.arr(design, "rooms")
	var parts: Array[Dictionary] = []
	for part: Dictionary in TypedRead.arr(design, DOORS):
		parts.append(part_on_rooms(part, cells, rooms))
	return parts

static func part_on_rooms(part: Dictionary, cells: Array, rooms: Array) -> Dictionary:
	var stood := part.duplicate()
	stood["ways"] = TypedRead.arr(part, "ways").map(func(cell: String) -> String: return str(rooms[cells.find(cell)]))
	var frames := {}
	var made := TypedRead.dict(part, "frames")
	for cell: String in made:
		frames[str(rooms[cells.find(cell)])] = {TypedRead.text(part, "side"): made[cell]}
	stood["frames"] = frames
	var front := cells.find(TypedRead.text(part, "front"))
	stood["front"] = str(rooms[front]) if front >= 0 else ""
	return stood

static func house_rooms(plan: Dictionary) -> Array:
	var members := TypedRead.arr(plan, "members")
	return members if not members.is_empty() else TypedRead.arr(plan, "rooms")


static func painted_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	var part := TypedRead.dict(plan, PAINTED)
	return part if TypedRead.text(part, "side") == side and HouseDoor.house_shut(catalogue, house_rooms(plan)) else {}

static func known_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Array[String]:
	var known: Array[String] = []
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		if TypedRead.text(part, "side") != side:
			continue
		for room: String in TypedRead.arr(part, "ways"):
			if not known.has(room) and not HouseDoor.kept_from_outside(catalogue, room, side):
				known.append(room)
	return known

static func part_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	var known := known_on(catalogue, plan, side)
	if known.is_empty():
		return painted_on(catalogue, plan, side)
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		var ways := TypedRead.arr(part, "ways")
		if TypedRead.text(part, "side") == side and ways.size() == known.size() and ways.all(func(room: String) -> bool: return known.has(room)):
			return part
	return {}

static func opened_by(plan: Dictionary, part: Dictionary) -> Dictionary:
	return plan.merged({"miniature_ground": TypedRead.arr(part, "ground"), "frames": TypedRead.dict(part, "frames")}, true)

static func glass_of(plan: Dictionary, room: String, side: int) -> Array:
	var at := TypedRead.arr(plan, "rooms").find(room)
	var offsets := TypedRead.arr(plan, "offsets")
	var offset := TypedRead.arr_of(offsets[at]) if at >= 0 and at < offsets.size() else []
	return TypedRead.arr(BuildingIndex.ground_windows(plan, offset, BuildingIndex.span_in(TypedRead.arr(plan, "spans"), at)), side)

static func windows_ever(finish: Dictionary, room: String, side: int) -> Array:
	var windows := TypedRead.arr(TypedRead.dict(finish, "windows"), side).duplicate()
	var plan := TypedRead.dict(finish, "plan")
	for part: Dictionary in TypedRead.arr(plan, DOORS) + [TypedRead.dict(plan, PAINTED)]:
		if TypedRead.text(part, "side") != Grid.SIDES[side]:
			continue
		for glass: Rect2 in glass_of(opened_by(plan, part), room, side):
			if not windows.has(glass):
				windows.append(glass)
	return windows

static func painted_leaf(plan: Dictionary, room: String, side: int) -> float:
	var part := TypedRead.dict(plan, PAINTED)
	if TypedRead.text(part, "side") != Grid.SIDES[side] or TypedRead.text(part, "front") != room:
		return 0.0
	for piece: Dictionary in TypedRead.arr(part, "hung"):
		if TypedRead.text(piece, "part") == "painted_leaf":
			return TypedRead.num_of(TypedRead.arr(piece, "size")[0])
	return 0.0

static func finish_on(catalogue: MapCatalogue, finish: Dictionary, room: String, side: int) -> Dictionary:
	var plan := TypedRead.dict(finish, "plan")
	if side < 0 or not (plan.has(DOORS) or plan.has(PAINTED)):
		return finish
	var part := part_on(catalogue, plan, Grid.SIDES[side])
	if part.is_empty():
		return finish
	var opened := opened_by(plan, part)
	var windows := {}
	windows.merge(TypedRead.dict(finish, "windows"))
	windows[side] = glass_of(opened, room, side)
	return finish.merged({"plan": opened, "windows": windows, "part": part}, true)

static func inside_unknown(catalogue: MapCatalogue, room: String) -> bool:
	return catalogue.discovering() and not catalogue.drawn(room)

static func hidden_inside(finish: Dictionary) -> Dictionary:
	return finish.merged({"lining": TypedRead.text(finish, "material"), "inside_colour": TypedRead.text(finish, "colour"), "wainscot": 0.0, "faces": {}}, true)

static func finishes_on(catalogue: MapCatalogue, edge: String, finishes: Dictionary) -> Dictionary:
	var told := finishes
	for face: Array in SidePieces.sides_of(edge):
		var room := str(face[0])
		if not finishes.has(room):
			continue
		var kept := TypedRead.dict(finishes, room)
		var finish := finish_on(catalogue, kept, room, TypedRead.int_val(face[1]))
		if inside_unknown(catalogue, room):
			finish = hidden_inside(finish)
		if not is_same(finish, kept):
			told = told.merged({room: finish}, true)
	return told

static func side_state(catalogue: MapCatalogue, edge: String) -> Array:
	var state: Array = []
	var finishes := BuildingIndex.resolved(catalogue, "finishes")
	for face: Array in SidePieces.sides_of(edge):
		var room := str(face[0])
		var side := TypedRead.int_val(face[1])
		if side >= 0 and finishes.has(room):
			var plan := TypedRead.dict(TypedRead.dict(finishes, room), "plan")
			var facing := Grid.SIDES[side]
			state.append([room, inside_unknown(catalogue, room), known_on(catalogue, plan, facing), not painted_on(catalogue, plan, facing).is_empty()])
	return state

static func hang_front(holder: Node3D, finish: Dictionary, room: String, centre: Vector3) -> void:
	FrameBudget.begin(&"h.hang_front")
	x_hang_front(holder, finish, room, centre)
	FrameBudget.end(&"h.hang_front")

static func x_hang_front(holder: Node3D, finish: Dictionary, room: String, centre: Vector3) -> void:
	var part := TypedRead.dict(finish, "part")
	if TypedRead.text(part, "front") == room:
		HouseKitCrown.stand_rows(holder, finish, TypedRead.arr(part, "hung"), centre, "PaintedDoor" if TypedRead.arr(part, "ways").is_empty() else "HouseTrade")

static func lined(pose: Transform3D, framing: Array) -> Transform3D:
	var near := float("recessed" in framing)
	var far := float("behind" in framing)
	if "halved" in framing:
		near = 2.0
		far = 0.0
	if near + far == 0.0:
		return pose
	return pose.translated(pose.basis.z * RECESS * 0.5 * (near - far)).scaled_local(Vector3(1.0, 1.0, 1.0 - RECESS * (near + far)))

static func planned_framing(framing: Array, finish: Dictionary) -> Array:
	return framing + (["planned", "recessed"] if finish.get("recess", false) else ["planned"])
