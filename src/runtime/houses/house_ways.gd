class_name HouseWays
extends RefCounted
const LapSpy_house_ways = preload("res://tools/lap_spy.gd")

const RECESS: float = 0.28
const DOORS := "doors"
const PAINTED := "painted"

static func on_rooms(design: Dictionary, rooms: Array) -> Array[Dictionary]:
	LapSpy_house_ways.lap("house_ways:9")
	var cells := TypedRead.arr(design, "rooms")
	LapSpy_house_ways.lap("house_ways:10")
	var parts: Array[Dictionary] = []
	LapSpy_house_ways.lap("house_ways:11")
	for part: Dictionary in TypedRead.arr(design, DOORS):
		LapSpy_house_ways.lap("house_ways:12")
		parts.append(part_on_rooms(part, cells, rooms))
	LapSpy_house_ways.lap("house_ways:13")
	return parts

static func part_on_rooms(part: Dictionary, cells: Array, rooms: Array) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:16")
	var stood := part.duplicate()
	LapSpy_house_ways.lap("house_ways:17")
	stood["ways"] = TypedRead.arr(part, "ways").map(func(cell: String) -> String: return str(rooms[cells.find(cell)]))
	LapSpy_house_ways.lap("house_ways:18")
	var frames := {}
	LapSpy_house_ways.lap("house_ways:19")
	var made := TypedRead.dict(part, "frames")
	LapSpy_house_ways.lap("house_ways:20")
	for cell: String in made:
		LapSpy_house_ways.lap("house_ways:21")
		frames[str(rooms[cells.find(cell)])] = {TypedRead.text(part, "side"): made[cell]}
	LapSpy_house_ways.lap("house_ways:22")
	stood["frames"] = frames
	LapSpy_house_ways.lap("house_ways:23")
	var front := cells.find(TypedRead.text(part, "front"))
	LapSpy_house_ways.lap("house_ways:24")
	stood["front"] = str(rooms[front]) if front >= 0 else ""
	LapSpy_house_ways.lap("house_ways:25")
	return stood

static func house_rooms(plan: Dictionary) -> Array:
	LapSpy_house_ways.lap("house_ways:28")
	var members := TypedRead.arr(plan, "members")
	LapSpy_house_ways.lap("house_ways:29")
	return members if not members.is_empty() else TypedRead.arr(plan, "rooms")


static func painted_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:33")
	var part := TypedRead.dict(plan, PAINTED)
	LapSpy_house_ways.lap("house_ways:34")
	return part if TypedRead.text(part, "side") == side and HouseDoor.house_shut(catalogue, house_rooms(plan)) else {}

static func known_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Array[String]:
	LapSpy_house_ways.lap("house_ways:37")
	var known: Array[String] = []
	LapSpy_house_ways.lap("house_ways:38")
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		LapSpy_house_ways.lap("house_ways:39")
		if TypedRead.text(part, "side") != side:
			LapSpy_house_ways.lap("house_ways:40")
			continue
		LapSpy_house_ways.lap("house_ways:41")
		for room: String in TypedRead.arr(part, "ways"):
			LapSpy_house_ways.lap("house_ways:42")
			if not known.has(room) and not HouseDoor.kept_from_outside(catalogue, room, side):
				LapSpy_house_ways.lap("house_ways:43")
				known.append(room)
	LapSpy_house_ways.lap("house_ways:44")
	return known

static func part_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:47")
	var known := known_on(catalogue, plan, side)
	LapSpy_house_ways.lap("house_ways:48")
	if known.is_empty():
		LapSpy_house_ways.lap("house_ways:49")
		return painted_on(catalogue, plan, side)
	LapSpy_house_ways.lap("house_ways:50")
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		LapSpy_house_ways.lap("house_ways:51")
		var ways := TypedRead.arr(part, "ways")
		LapSpy_house_ways.lap("house_ways:52")
		if TypedRead.text(part, "side") == side and ways.size() == known.size() and ways.all(func(room: String) -> bool: return known.has(room)):
			LapSpy_house_ways.lap("house_ways:53")
			return part
	LapSpy_house_ways.lap("house_ways:54")
	return {}

static func opened_by(plan: Dictionary, part: Dictionary) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:57")
	return plan.merged({"miniature_ground": TypedRead.arr(part, "ground"), "frames": TypedRead.dict(part, "frames")}, true)

static func glass_of(plan: Dictionary, room: String, side: int) -> Array:
	LapSpy_house_ways.lap("house_ways:60")
	var at := TypedRead.arr(plan, "rooms").find(room)
	LapSpy_house_ways.lap("house_ways:61")
	var offsets := TypedRead.arr(plan, "offsets")
	LapSpy_house_ways.lap("house_ways:62")
	var offset := TypedRead.arr_of(offsets[at]) if at >= 0 and at < offsets.size() else []
	LapSpy_house_ways.lap("house_ways:63")
	return TypedRead.arr(BuildingIndex.ground_windows(plan, offset, BuildingIndex.span_in(TypedRead.arr(plan, "spans"), at)), side)

static func windows_ever(finish: Dictionary, room: String, side: int) -> Array:
	LapSpy_house_ways.lap("house_ways:66")
	var windows := TypedRead.arr(TypedRead.dict(finish, "windows"), side).duplicate()
	LapSpy_house_ways.lap("house_ways:67")
	var plan := TypedRead.dict(finish, "plan")
	LapSpy_house_ways.lap("house_ways:68")
	for part: Dictionary in TypedRead.arr(plan, DOORS) + [TypedRead.dict(plan, PAINTED)]:
		LapSpy_house_ways.lap("house_ways:69")
		if TypedRead.text(part, "side") != Grid.SIDES[side]:
			LapSpy_house_ways.lap("house_ways:70")
			continue
		LapSpy_house_ways.lap("house_ways:71")
		for glass: Rect2 in glass_of(opened_by(plan, part), room, side):
			LapSpy_house_ways.lap("house_ways:72")
			if not windows.has(glass):
				LapSpy_house_ways.lap("house_ways:73")
				windows.append(glass)
	LapSpy_house_ways.lap("house_ways:74")
	return windows

static func painted_leaf(plan: Dictionary, room: String, side: int) -> float:
	LapSpy_house_ways.lap("house_ways:77")
	var part := TypedRead.dict(plan, PAINTED)
	LapSpy_house_ways.lap("house_ways:78")
	if TypedRead.text(part, "side") != Grid.SIDES[side] or TypedRead.text(part, "front") != room:
		LapSpy_house_ways.lap("house_ways:79")
		return 0.0
	LapSpy_house_ways.lap("house_ways:80")
	for piece: Dictionary in TypedRead.arr(part, "hung"):
		LapSpy_house_ways.lap("house_ways:81")
		if TypedRead.text(piece, "part") == "painted_leaf":
			LapSpy_house_ways.lap("house_ways:82")
			return TypedRead.num_of(TypedRead.arr(piece, "size")[0])
	LapSpy_house_ways.lap("house_ways:83")
	return 0.0

static func finish_on(catalogue: MapCatalogue, finish: Dictionary, room: String, side: int) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:86")
	var plan := TypedRead.dict(finish, "plan")
	LapSpy_house_ways.lap("house_ways:87")
	if side < 0 or not (plan.has(DOORS) or plan.has(PAINTED)):
		LapSpy_house_ways.lap("house_ways:88")
		return finish
	LapSpy_house_ways.lap("house_ways:89")
	var part := part_on(catalogue, plan, Grid.SIDES[side])
	LapSpy_house_ways.lap("house_ways:90")
	if part.is_empty():
		LapSpy_house_ways.lap("house_ways:91")
		return finish
	LapSpy_house_ways.lap("house_ways:92")
	var opened := opened_by(plan, part)
	LapSpy_house_ways.lap("house_ways:93")
	var windows := {}
	LapSpy_house_ways.lap("house_ways:94")
	windows.merge(TypedRead.dict(finish, "windows"))
	LapSpy_house_ways.lap("house_ways:95")
	windows[side] = glass_of(opened, room, side)
	LapSpy_house_ways.lap("house_ways:96")
	return finish.merged({"plan": opened, "windows": windows, "part": part}, true)

static func inside_unknown(catalogue: MapCatalogue, room: String) -> bool:
	LapSpy_house_ways.lap("house_ways:99")
	return catalogue.discovering() and not catalogue.drawn(room)

static func hidden_inside(finish: Dictionary) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:102")
	return finish.merged({"lining": TypedRead.text(finish, "material"), "inside_colour": TypedRead.text(finish, "colour"), "wainscot": 0.0, "faces": {}}, true)

static func finishes_on(catalogue: MapCatalogue, edge: String, finishes: Dictionary) -> Dictionary:
	LapSpy_house_ways.lap("house_ways:105")
	var told := finishes
	LapSpy_house_ways.lap("house_ways:106")
	for face: Array in SidePieces.sides_of(edge):
		LapSpy_house_ways.lap("house_ways:107")
		var room := str(face[0])
		LapSpy_house_ways.lap("house_ways:108")
		if not finishes.has(room):
			LapSpy_house_ways.lap("house_ways:109")
			continue
		LapSpy_house_ways.lap("house_ways:110")
		var kept := TypedRead.dict(finishes, room)
		LapSpy_house_ways.lap("house_ways:111")
		var finish := finish_on(catalogue, kept, room, TypedRead.int_val(face[1]))
		LapSpy_house_ways.lap("house_ways:112")
		if inside_unknown(catalogue, room):
			LapSpy_house_ways.lap("house_ways:113")
			finish = hidden_inside(finish)
		LapSpy_house_ways.lap("house_ways:114")
		if not is_same(finish, kept):
			LapSpy_house_ways.lap("house_ways:115")
			told = told.merged({room: finish}, true)
	LapSpy_house_ways.lap("house_ways:116")
	return told

static func side_state(catalogue: MapCatalogue, edge: String) -> Array:
	LapSpy_house_ways.lap("house_ways:119")
	var state: Array = []
	LapSpy_house_ways.lap("house_ways:120")
	var finishes := BuildingIndex.resolved(catalogue, "finishes")
	LapSpy_house_ways.lap("house_ways:121")
	for face: Array in SidePieces.sides_of(edge):
		LapSpy_house_ways.lap("house_ways:122")
		var room := str(face[0])
		LapSpy_house_ways.lap("house_ways:123")
		var side := TypedRead.int_val(face[1])
		LapSpy_house_ways.lap("house_ways:124")
		if side >= 0 and finishes.has(room):
			LapSpy_house_ways.lap("house_ways:125")
			var plan := TypedRead.dict(TypedRead.dict(finishes, room), "plan")
			LapSpy_house_ways.lap("house_ways:126")
			var facing := Grid.SIDES[side]
			LapSpy_house_ways.lap("house_ways:127")
			state.append([room, inside_unknown(catalogue, room), known_on(catalogue, plan, facing), not painted_on(catalogue, plan, facing).is_empty()])
	LapSpy_house_ways.lap("house_ways:128")
	return state

static func hang_front(holder: Node3D, finish: Dictionary, room: String, centre: Vector3) -> void:
	LapSpy_house_ways.lap("house_ways:131")
	var part := TypedRead.dict(finish, "part")
	LapSpy_house_ways.lap("house_ways:132")
	if TypedRead.text(part, "front") == room:
		LapSpy_house_ways.lap("house_ways:133")
		HouseKitCrown.stand_rows(holder, finish, TypedRead.arr(part, "hung"), centre, "PaintedDoor" if TypedRead.arr(part, "ways").is_empty() else "HouseTrade")

static func lined(pose: Transform3D, framing: Array) -> Transform3D:
	LapSpy_house_ways.lap("house_ways:136")
	var near := float("recessed" in framing)
	LapSpy_house_ways.lap("house_ways:137")
	var far := float("behind" in framing)
	LapSpy_house_ways.lap("house_ways:138")
	if "halved" in framing:
		LapSpy_house_ways.lap("house_ways:139")
		near = 2.0
		LapSpy_house_ways.lap("house_ways:140")
		far = 0.0
	LapSpy_house_ways.lap("house_ways:141")
	if near + far == 0.0:
		LapSpy_house_ways.lap("house_ways:142")
		return pose
	LapSpy_house_ways.lap("house_ways:143")
	return pose.translated(pose.basis.z * RECESS * 0.5 * (near - far)).scaled_local(Vector3(1.0, 1.0, 1.0 - RECESS * (near + far)))

static func planned_framing(framing: Array, finish: Dictionary) -> Array:
	LapSpy_house_ways.lap("house_ways:146")
	return framing + (["planned", "recessed"] if finish.get("recess", false) else ["planned"])
