class_name HouseWays
extends RefCounted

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

static func painted_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	var part := TypedRead.dict(plan, PAINTED)
	return part if TypedRead.text(part, "side") == side and catalogue.house_shut(TypedRead.arr(plan, "rooms")) else {}

static func known_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Array[String]:
	var known: Array[String] = []
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		if TypedRead.text(part, "side") != side:
			continue
		for room: String in TypedRead.arr(part, "ways"):
			if not known.has(room) and not WayRecords.side_concealed(catalogue, room, side):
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

static func finish_on(catalogue: MapCatalogue, finish: Dictionary, room: String, side: int) -> Dictionary:
	var plan := TypedRead.dict(finish, "plan")
	if side < 0 or not (plan.has(DOORS) or plan.has(PAINTED)):
		return finish
	var part := part_on(catalogue, plan, Grid.SIDES[side])
	if part.is_empty():
		return finish
	var opened := plan.merged({"miniature_ground": TypedRead.arr(part, "ground"), "frames": TypedRead.dict(part, "frames")}, true)
	var at := TypedRead.arr(plan, "rooms").find(room)
	var offsets := TypedRead.arr(plan, "offsets")
	var offset := TypedRead.arr_of(offsets[at]) if at >= 0 and at < offsets.size() else []
	var glass := BuildingIndex.ground_windows(opened, offset, BuildingIndex.span_in(TypedRead.arr(plan, "spans"), at))
	var windows := {}
	windows.merge(TypedRead.dict(finish, "windows"))
	windows[side] = TypedRead.arr(glass, side)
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
	var part := TypedRead.dict(finish, "part")
	if TypedRead.text(part, "front") == room:
		HouseKitCrown.stand_rows(holder, finish, TypedRead.arr(part, "hung"), centre, "PaintedDoor" if TypedRead.arr(part, "ways").is_empty() else "HouseTrade")
