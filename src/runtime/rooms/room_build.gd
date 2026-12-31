class_name RoomBuild
extends RefCounted
const LapSpy_room_build = preload("res://tools/lap_spy.gd")
## What a room is built from, for the length of its build (R4 of docs/tasks/optimize/PLAN.md): the map and the overlay
## MapRoomView.build_map_room() was given and the map's layout. Made once a build, at its start, held as the view's
## `room_build` until the build ends (null otherwise), and read by what builds the room's sides (RoomBands, RoomBorders)
## in place of the view's own private fields.

var catalogue: MapCatalogue
var overlay: MapOverlay
## `catalogue.layout`, as the build starts.
var layout: MapLayout

func _init(from_catalogue: MapCatalogue, from_overlay: MapOverlay) -> void:
	LapSpy_room_build.lap("room_build:14")
	catalogue = from_catalogue
	LapSpy_room_build.lap("room_build:15")
	overlay = from_overlay
	LapSpy_room_build.lap("room_build:16")
	layout = from_catalogue.layout

func edge_at(id: String, side: int) -> EdgeWay:
	LapSpy_room_build.lap("room_build:19")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:20")
	return ways.record_at(id, side) if ways != null else null

## Whether SideDraw draws room `id`'s side `side` (SidePieces.drawn_in()): a closed course, or an opening's enclosure and frame.
func drawn_by_bake(id: String, side: int) -> bool:
	LapSpy_room_build.lap("room_build:24")
	return in_shell(id) or SidePieces.shell_drawn(catalogue, id, side) or SidePieces.drawn_in(catalogue, id, side)

## Whether a cave shell (FEAT.212 POC) walls and roofs room `id`: its own builders stand down.
func in_shell(id: String) -> bool:
	LapSpy_room_build.lap("room_build:28")
	return TileStore.of(catalogue).owns(id)

## The rock a door on room `id`'s side is where a cave shell holds it (a boulder in the shell's opening), "" for any other door.
func shell_door(id: String, side: int) -> String:
	LapSpy_room_build.lap("room_build:32")
	return TileStore.of(catalogue).door_leaf(id, Grid.SIDES[side])

## The cave's own rock for a rock door in room `id`, so that the boulder is a piece of its wall.
func shell_rock(id: String) -> Material:
	LapSpy_room_build.lap("room_build:36")
	return RockSkin.shared(Color.html(TileStore.of(catalogue).rock_of[id]))

## The opening a rock door fills in room `id`'s shell: half its width, its top, half its depth.
func shell_door_clear(id: String, side: int) -> Vector3:
	LapSpy_room_build.lap("room_build:40")
	return TileStore.of(catalogue).door_clear(id, Grid.SIDES[side])

## Where the bake framed the entrance on room `id`'s side `side` (SidePieces.entrance_of()): Vector2(along, width), NAN where it framed none.
func entrance_of(id: String, side: int) -> Vector2:
	LapSpy_room_build.lap("room_build:44")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:45")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:46")
	return pieces.entrance_of(ways, id, side) if pieces != null else Vector2(NAN, NAN)

func arch_stands(id: String, side: int) -> bool:
	LapSpy_room_build.lap("room_build:49")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:50")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:51")
	return pieces != null and pieces.arch_stands(ways, id, side)

## The piece in the way through room `id`'s side `side` where the bake walls the side with a kit (SidePieces.kit_way()), "" where it does not.
func kit_way(id: String, side: int) -> String:
	LapSpy_room_build.lap("room_build:55")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:56")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:57")
	return pieces.kit_way(ways, id, side) if pieces != null else ""

## The building's rooms where room `id`'s side `side` is a building model's kit wall seen from inside only (SidePieces.inside_only, MAPEDIT.971),
## [] for any other side.
func inside_only(id: String, side: int) -> PackedStringArray:
	LapSpy_room_build.lap("room_build:62")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:63")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:64")
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	LapSpy_room_build.lap("room_build:65")
	return pieces.covered_rooms(catalogue, key) if not key.is_empty() else PackedStringArray()

func wall_rooms(id: String, side: int) -> PackedStringArray:
	LapSpy_room_build.lap("room_build:68")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:69")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:70")
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	LapSpy_room_build.lap("room_build:71")
	if key.is_empty() or pieces.frame_ways.has(key):
		LapSpy_room_build.lap("room_build:72")
		return PackedStringArray()
	LapSpy_room_build.lap("room_build:73")
	return PackedStringArray(SidePieces.sides_of(key).map(func(face: Array) -> String: return str(face[0])))

func wall_top_by_bake(id: String, side: int) -> float:
	LapSpy_room_build.lap("room_build:76")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:77")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:78")
	if pieces == null:
		LapSpy_room_build.lap("room_build:79")
		return 0.0
	LapSpy_room_build.lap("room_build:80")
	return pieces.wall_top(pieces.wall_layout(pieces.key_of(ways, id, side)), SpaceRead.floor_in_frame(layout, id, layout.frame_of(id)))

func own_top_by_bake(id: String, side: int) -> float:
	LapSpy_room_build.lap("room_build:83")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:84")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:85")
	return pieces.own_wall_top(id, pieces.key_of(ways, id, side), SpaceRead.floor_in_frame(layout, id, layout.frame_of(id))) if pieces != null else 0.0

static func begin(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> RoomBuild:
	LapSpy_room_build.lap("room_build:88")
	var made: RoomBuild = RoomBuild.new(catalogue, overlay) if catalogue != null else null
	LapSpy_room_build.lap("room_build:89")
	if made != null and made.in_shell(view.id):
		LapSpy_room_build.lap("room_build:90")
		var file: TileStore = TileStore.of(catalogue)
		LapSpy_room_build.lap("room_build:91")
		var field: CaveRoomField = CaveRoomField.of_room(catalogue, view.id)
		LapSpy_room_build.lap("room_build:92")
		CaveRoomField.attach(view, field)
		LapSpy_room_build.lap("room_build:93")
		if field != null:
			LapSpy_room_build.lap("room_build:94")
			var storey: int = catalogue.layout.cell_of(view.id).z
			LapSpy_room_build.lap("room_build:95")
			field.rock = CaveDrawnRock.hit.bind(weakref(file), str(file.frame_of[view.id]), storey)
			LapSpy_room_build.lap("room_build:96")
			field.to_rock = RectIndex.room_transform(catalogue.layout, view.id, catalogue.layout.frame_of(view.id), Vector3i(0, 0, storey))
			LapSpy_room_build.lap("room_build:97")
			CaveStream.attach(view, catalogue, field, file)
			LapSpy_room_build.lap("room_build:98")
			field.openings = CaveSecretFaces.openings(file, catalogue, view.id, storey)
	LapSpy_room_build.lap("room_build:99")
	view.bake_sides = made.bake_sides(view.id) if made != null and overlay != null and catalogue.room_table.has(view.id) else ([] as Array[Dictionary])
	LapSpy_room_build.lap("room_build:100")
	return made

func bake_sides(id: String) -> Array[Dictionary]:
	LapSpy_room_build.lap("room_build:103")
	if not BuildingIndex.resolved(catalogue, "owners").has(id):
		LapSpy_room_build.lap("room_build:104")
		return read_sides(id)
	LapSpy_room_build.lap("room_build:105")
	var kept: Variant = catalogue.derived_get(BuildingIndex.PLANS, id)
	LapSpy_room_build.lap("room_build:106")
	if kept == null:
		LapSpy_room_build.lap("room_build:107")
		var facts := read_sides(id)
		LapSpy_room_build.lap("room_build:108")
		for side_record: Dictionary in facts:
			LapSpy_room_build.lap("room_build:109")
			side_record.make_read_only()
		LapSpy_room_build.lap("room_build:110")
		facts.make_read_only()
		LapSpy_room_build.lap("room_build:111")
		kept = catalogue.derived_keep(BuildingIndex.PLANS, id, facts)
	LapSpy_room_build.lap("room_build:112")
	var sides: Array[Dictionary] = kept
	LapSpy_room_build.lap("room_build:113")
	return sides

static func runs_of(catalogue: MapCatalogue, facts: Dictionary) -> Array:
	LapSpy_room_build.lap("room_build:116")
	var shut: bool = facts.has("shut_runs") and HouseDoor.kept_from(catalogue, TypedRead.dict(facts, "way"), TypedRead.text(facts, "room"))
	LapSpy_room_build.lap("room_build:117")
	return TypedRead.arr(facts, "shut_runs" if shut else "runs")

static func located_spans(spans: Array, face: Dictionary) -> Array:
	LapSpy_room_build.lap("room_build:120")
	if face.is_empty() or spans.size() != 3 or spans[1]["kind"] not in ["gate", "gap"]:
		LapSpy_room_build.lap("room_build:121")
		return spans
	LapSpy_room_build.lap("room_build:122")
	var opening := WayObject.window_transform(face)
	LapSpy_room_build.lap("room_build:123")
	var along := -opening.origin.dot(opening.basis.x)
	LapSpy_room_build.lap("room_build:124")
	var lo := float(spans[1]["from"])
	LapSpy_room_build.lap("room_build:125")
	var hi := float(spans[1]["to"])
	LapSpy_room_build.lap("room_build:126")
	along -= (lo + hi) * 0.5
	LapSpy_room_build.lap("room_build:127")
	if is_zero_approx(along) or lo + along < float(spans[0]["from"]) or hi + along > float(spans[2]["to"]):
		LapSpy_room_build.lap("room_build:128")
		return spans
	LapSpy_room_build.lap("room_build:129")
	var moved := spans.duplicate(true)
	LapSpy_room_build.lap("room_build:130")
	moved[0]["to"] = lo + along
	LapSpy_room_build.lap("room_build:131")
	moved[1]["from"] = lo + along
	LapSpy_room_build.lap("room_build:132")
	moved[1]["to"] = hi + along
	LapSpy_room_build.lap("room_build:133")
	moved[2]["from"] = hi + along
	LapSpy_room_build.lap("room_build:134")
	return moved

func read_sides(id: String) -> Array[Dictionary]:
	LapSpy_room_build.lap("room_build:137")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_room_build.lap("room_build:138")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_room_build.lap("room_build:139")
	var socket: Vector2 = BuildingIndex.resolved(catalogue, "sockets").get(id, Vector2.ZERO)
	LapSpy_room_build.lap("room_build:140")
	var courses := BuildingIndex.resolved(catalogue, "courses")
	LapSpy_room_build.lap("room_build:141")
	var kinds := TypedRead.dict(overlay.resolve(catalogue, id), "side_kinds") if overlay != null else {}
	LapSpy_room_build.lap("room_build:142")
	var floor: float = NAN
	LapSpy_room_build.lap("room_build:143")
	var found: Array[Dictionary] = []
	LapSpy_room_build.lap("room_build:144")
	for side: int in range(4):
		LapSpy_room_build.lap("room_build:145")
		var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
		LapSpy_room_build.lap("room_build:146")
		var wall: Array = pieces.wall_layout(key) if pieces != null else []
		LapSpy_room_build.lap("room_build:147")
		if not wall.is_empty() and is_nan(floor):
			LapSpy_room_build.lap("room_build:148")
			floor = SpaceRead.floor_in_frame(layout, id, layout.frame_of(id))
		LapSpy_room_build.lap("room_build:149")
		found.append({"drawn": drawn_by_bake(id, side), "walled": not wall.is_empty(),
			"heights": pieces.wall_heights(wall, floor) if pieces != null else [] as Array[Vector2],
			"top": pieces.wall_top(wall, floor) if pieces != null else 0.0,
			"own_top": pieces.own_wall_top(id, key, floor) if pieces != null and not wall.is_empty() else 0.0, "foot": pieces.wall_foot(wall, floor) if pieces != null else INF,
			"runs": pieces.own_wall_runs(layout, id, key, floor) if pieces != null and not wall.is_empty() else [],
			"stretches": pieces.room_spans(layout, key, id, side, pieces.wall_spans(wall)) if not wall.is_empty() else [],
			"outside_model": pieces != null and not pieces.covered_rooms(catalogue, key).is_empty()})
		LapSpy_room_build.lap("room_build:156")
		if not kinds.is_empty() and TypedRead.text(TypedRead.dict(kinds, Grid.SIDES[side]), "kind") == "railing":
			LapSpy_room_build.lap("room_build:157")
			found.back()["railing"] = true
		LapSpy_room_build.lap("room_build:158")
		var way := TypedRead.dict(WayRecords.sides(catalogue), key)
		LapSpy_room_build.lap("room_build:159")
		if pieces != null and not wall.is_empty() and DiscoveryPolicy.row_conceals(way) and HouseDoor.in_whole_wall(catalogue, way, id):
			LapSpy_room_build.lap("room_build:160")
			found.back()["way"] = way
			LapSpy_room_build.lap("room_build:161")
			found.back()["room"] = id
			LapSpy_room_build.lap("room_build:162")
			found.back()["shut_runs"] = pieces.own_wall_runs(layout, id, key, floor, true)
		LapSpy_room_build.lap("room_build:163")
		var course := TypedRead.dict(courses, key)
		LapSpy_room_build.lap("room_build:164")
		if not course.is_empty():
			LapSpy_room_build.lap("room_build:165")
			found.back()["walled"] = true
			LapSpy_room_build.lap("room_build:166")
			found.back()["stretches"] = pieces.room_spans(layout, key, id, side, TypedRead.arr(course, "spans"))
		elif found.back()["stretches"].size() == 3:
			LapSpy_room_build.lap("room_build:168")
			found.back()["stretches"] = located_spans(found.back()["stretches"], HouseDoor.entry_face(catalogue, id, Grid.SIDES[side]))
		LapSpy_room_build.lap("room_build:169")
		if found.back()["walled"]:
			LapSpy_room_build.lap("room_build:170")
			var run: Array = found.back()["stretches"]
			LapSpy_room_build.lap("room_build:171")
			for more: String in pieces.keys_along(ways, layout, id, side).slice(1):
				LapSpy_room_build.lap("room_build:172")
				var spans := TypedRead.arr(TypedRead.dict(courses, more), "spans") if courses.has(more) else pieces.wall_spans(pieces.wall_layout(more))
				LapSpy_room_build.lap("room_build:173")
				run = run + pieces.room_spans(layout, more, id, side, spans)
			LapSpy_room_build.lap("room_build:174")
			found.back()["stretches"] = run
		LapSpy_room_build.lap("room_build:175")
		if socket.y > 0.0 and found.back()["walled"] and not found.back()["outside_model"]:
			LapSpy_room_build.lap("room_build:176")
			found.back()["storey_top"] = socket.y
	LapSpy_room_build.lap("room_build:177")
	return found

## The bake's facts of `view`'s side `side` (bake_sides()), {} where none were read (no map, no bake, or no build yet).
static func wall_run(facts: Dictionary, start: float, end: float, gates: bool = false) -> bool:
	LapSpy_room_build.lap("room_build:181")
	if not TypedRead.flag(facts, "walled") or TypedRead.flag(facts, "outside_model") or end <= start:
		LapSpy_room_build.lap("room_build:182")
		return false
	LapSpy_room_build.lap("room_build:183")
	var spans := TypedRead.arr(facts, "stretches").duplicate()
	LapSpy_room_build.lap("room_build:184")
	if spans.size() > 1:
		LapSpy_room_build.lap("room_build:185")
		spans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
	LapSpy_room_build.lap("room_build:186")
	var reached := start
	LapSpy_room_build.lap("room_build:187")
	for span: Dictionary in spans:
		LapSpy_room_build.lap("room_build:188")
		if float(span["to"]) <= start or float(span["from"]) >= end:
			LapSpy_room_build.lap("room_build:189")
			continue
		LapSpy_room_build.lap("room_build:190")
		if span["kind"] != "wall" and not (gates and span["kind"] == "gate"):
			LapSpy_room_build.lap("room_build:191")
			return false
		LapSpy_room_build.lap("room_build:192")
		if float(span["from"]) > reached + 0.0001:
			LapSpy_room_build.lap("room_build:193")
			return false
		LapSpy_room_build.lap("room_build:194")
		reached = maxf(reached, float(span["to"]))
	LapSpy_room_build.lap("room_build:195")
	return reached >= end

static func side(view: MapRoomView, side_index: int) -> Dictionary:
	LapSpy_room_build.lap("room_build:198")
	if view == null or side_index < 0 or side_index >= view.bake_sides.size():
		LapSpy_room_build.lap("room_build:199")
		return {}
	LapSpy_room_build.lap("room_build:200")
	return view.bake_sides[side_index]

static func wall_top(view: MapRoomView, side_index: int) -> float:
	LapSpy_room_build.lap("room_build:203")
	var normal := view.normals[side_index] if side_index >= 0 and side_index < view.normals.size() else Vector3.ZERO
	LapSpy_room_build.lap("room_build:204")
	return raised_top(side(view, side_index), normal, view.ground_facts.relief)

static func own_top(view: MapRoomView, side_index: int) -> float:
	LapSpy_room_build.lap("room_build:207")
	var facts := side(view, side_index)
	LapSpy_room_build.lap("room_build:208")
	if float(facts.get("own_top", 0.0)) <= 0.0:
		LapSpy_room_build.lap("room_build:209")
		return wall_top(view, side_index)
	LapSpy_room_build.lap("room_build:210")
	var normal := view.normals[side_index] if side_index >= 0 and side_index < view.normals.size() else Vector3.ZERO
	LapSpy_room_build.lap("room_build:211")
	return raised_top(facts, normal, view.ground_facts.relief, "own_top")

static func raised_top(facts: Dictionary, normal: Vector3, relief: PackedFloat32Array, field: String = "top") -> float:
	LapSpy_room_build.lap("room_build:214")
	if facts.has("storey_top"):
		LapSpy_room_build.lap("room_build:215")
		return float(facts["storey_top"])
	LapSpy_room_build.lap("room_build:216")
	var top: float = float(facts.get(field, 0.0))
	LapSpy_room_build.lap("room_build:217")
	if top <= 0.0 or normal == Vector3.ZERO:
		LapSpy_room_build.lap("room_build:218")
		return top
	LapSpy_room_build.lap("room_build:219")
	var middle := normal * Grid.SIZE * 0.5
	LapSpy_room_build.lap("room_build:220")
	return top + GroundHeight.room_lift_at(relief, Vector2(middle.x, middle.z))
