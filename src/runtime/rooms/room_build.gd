class_name RoomBuild
extends RefCounted
## What a room is built from, for the length of its build (R4 of docs/tasks/optimize/PLAN.md): the map and the overlay
## MapRoomView.build_map_room() was given and the map's layout. Made once a build, at its start, held as the view's
## `room_build` until the build ends (null otherwise), and read by what builds the room's sides (RoomBands, RoomBorders)
## in place of the view's own private fields.

var catalogue: MapCatalogue
var overlay: MapOverlay
## `catalogue.layout`, as the build starts.
var layout: MapLayout

func _init(from_catalogue: MapCatalogue, from_overlay: MapOverlay) -> void:
	catalogue = from_catalogue
	overlay = from_overlay
	layout = from_catalogue.layout

func edge_at(id: String, side: int) -> EdgeWay:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	return ways.record_at(id, side) if ways != null else null

## Whether SideDraw draws room `id`'s side `side` (SidePieces.drawn_in()): a closed course, or an opening's enclosure and frame.
func drawn_by_bake(id: String, side: int) -> bool:
	return in_shell(id) or SidePieces.shell_drawn(catalogue, id, side) or SidePieces.drawn_in(catalogue, id, side)

## Whether a cave shell (FEAT.212 POC) walls and roofs room `id`: its own builders stand down.
func in_shell(id: String) -> bool:
	return TileStore.of(catalogue).owns(id)

## The rock a door on room `id`'s side is where a cave shell holds it (a boulder in the shell's opening), "" for any other door.
func shell_door(id: String, side: int) -> String:
	return TileStore.of(catalogue).door_leaf(id, Grid.SIDES[side])

## The cave's own rock for a rock door in room `id`, so that the boulder is a piece of its wall.
func shell_rock(id: String) -> Material:
	return RockSkin.shared(Color.html(TileStore.of(catalogue).rock_of[id]))

## The opening a rock door fills in room `id`'s shell: half its width, its top, half its depth.
func shell_door_clear(id: String, side: int) -> Vector3:
	return TileStore.of(catalogue).door_clear(id, Grid.SIDES[side])

## Where the bake framed the entrance on room `id`'s side `side` (SidePieces.entrance_of()): Vector2(along, width), NAN where it framed none.
func entrance_of(id: String, side: int) -> Vector2:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces.entrance_of(ways, id, side) if pieces != null else Vector2(NAN, NAN)

func arch_stands(id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces != null and pieces.arch_stands(ways, id, side)

## The piece in the way through room `id`'s side `side` where the bake walls the side with a kit (SidePieces.kit_way()), "" where it does not.
func kit_way(id: String, side: int) -> String:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces.kit_way(ways, id, side) if pieces != null else ""

## The building's rooms where room `id`'s side `side` is a building model's kit wall seen from inside only (SidePieces.inside_only, MAPEDIT.971),
## [] for any other side.
func inside_only(id: String, side: int) -> PackedStringArray:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	return pieces.covered_rooms(catalogue, key) if not key.is_empty() else PackedStringArray()

func wall_rooms(id: String, side: int) -> PackedStringArray:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	if key.is_empty() or pieces.frame_ways.has(key):
		return PackedStringArray()
	return PackedStringArray(SidePieces.sides_of(key).map(func(face: Array) -> String: return str(face[0])))

func wall_top_by_bake(id: String, side: int) -> float:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null:
		return 0.0
	return pieces.wall_top(pieces.wall_layout(pieces.key_of(ways, id, side)), SpaceRead.floor_in_frame(layout, id, layout.frame_of(id)))

func own_top_by_bake(id: String, side: int) -> float:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces.own_wall_top(id, pieces.key_of(ways, id, side), SpaceRead.floor_in_frame(layout, id, layout.frame_of(id))) if pieces != null else 0.0

static func begin(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> RoomBuild:
	var made: RoomBuild = RoomBuild.new(catalogue, overlay) if catalogue != null else null
	if made != null and made.in_shell(view.id):
		var file: TileStore = TileStore.of(catalogue)
		var field: CaveRoomField = CaveRoomField.of_room(catalogue, view.id)
		CaveRoomField.attach(view, field)
		if field != null:
			var storey: int = catalogue.layout.cell_of(view.id).z
			field.rock = CaveDrawnRock.hit.bind(weakref(file), str(file.frame_of[view.id]), storey)
			field.to_rock = RectIndex.room_transform(catalogue.layout, view.id, catalogue.layout.frame_of(view.id), Vector3i(0, 0, storey))
			CaveStream.attach(view, catalogue, field, file)
			field.openings = CaveSecretFaces.openings(file, catalogue, view.id, storey)
	view.bake_sides = made.bake_sides(view.id) if made != null and overlay != null and catalogue.room_table.has(view.id) else ([] as Array[Dictionary])
	return made

func bake_sides(id: String) -> Array[Dictionary]:
	if not BuildingIndex.resolved(catalogue, "owners").has(id):
		return read_sides(id)
	var kept: Variant = catalogue.derived_get(BuildingIndex.PLANS, id)
	if kept == null:
		var facts := read_sides(id)
		for side_record: Dictionary in facts:
			side_record.make_read_only()
		facts.make_read_only()
		kept = catalogue.derived_keep(BuildingIndex.PLANS, id, facts)
	var sides: Array[Dictionary] = kept
	return sides

static func runs_of(catalogue: MapCatalogue, facts: Dictionary) -> Array:
	var shut: bool = facts.has("shut_runs") and HouseDoor.kept_from(catalogue, TypedRead.dict(facts, "way"), TypedRead.text(facts, "room"))
	return TypedRead.arr(facts, "shut_runs" if shut else "runs")

static func located_spans(spans: Array, face: Dictionary) -> Array:
	if face.is_empty() or spans.size() != 3 or spans[1]["kind"] not in ["gate", "gap"]:
		return spans
	var opening := WayObject.window_transform(face)
	var along := -opening.origin.dot(opening.basis.x)
	var lo := float(spans[1]["from"])
	var hi := float(spans[1]["to"])
	along -= (lo + hi) * 0.5
	if is_zero_approx(along) or lo + along < float(spans[0]["from"]) or hi + along > float(spans[2]["to"]):
		return spans
	var moved := spans.duplicate(true)
	moved[0]["to"] = lo + along
	moved[1]["from"] = lo + along
	moved[1]["to"] = hi + along
	moved[2]["from"] = hi + along
	return moved

func read_sides(id: String) -> Array[Dictionary]:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	var socket: Vector2 = BuildingIndex.resolved(catalogue, "sockets").get(id, Vector2.ZERO)
	var courses := BuildingIndex.resolved(catalogue, "courses")
	var kinds := TypedRead.dict(overlay.resolve(catalogue, id), "side_kinds") if overlay != null else {}
	var floor: float = NAN
	var found: Array[Dictionary] = []
	for side: int in range(4):
		var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
		var wall: Array = pieces.wall_layout(key) if pieces != null else []
		if not wall.is_empty() and is_nan(floor):
			floor = SpaceRead.floor_in_frame(layout, id, layout.frame_of(id))
		found.append({"drawn": drawn_by_bake(id, side), "walled": not wall.is_empty(),
			"heights": pieces.wall_heights(wall, floor) if pieces != null else [] as Array[Vector2],
			"top": pieces.wall_top(wall, floor) if pieces != null else 0.0,
			"own_top": pieces.own_wall_top(id, key, floor) if pieces != null and not wall.is_empty() else 0.0, "foot": pieces.wall_foot(wall, floor) if pieces != null else INF,
			"runs": pieces.own_wall_runs(layout, id, key, floor) if pieces != null and not wall.is_empty() else [],
			"stretches": pieces.room_spans(layout, key, id, side, pieces.wall_spans(wall)) if not wall.is_empty() else [],
			"outside_model": pieces != null and not pieces.covered_rooms(catalogue, key).is_empty()})
		if not kinds.is_empty() and TypedRead.text(TypedRead.dict(kinds, Grid.SIDES[side]), "kind") == "railing":
			found.back()["railing"] = true
		var way := TypedRead.dict(WayRecords.sides(catalogue), key)
		if pieces != null and not wall.is_empty() and DiscoveryPolicy.row_conceals(way) and HouseDoor.in_whole_wall(catalogue, way, id):
			found.back()["way"] = way
			found.back()["room"] = id
			found.back()["shut_runs"] = pieces.own_wall_runs(layout, id, key, floor, true)
		var course := TypedRead.dict(courses, key)
		if not course.is_empty():
			found.back()["walled"] = true
			found.back()["stretches"] = pieces.room_spans(layout, key, id, side, TypedRead.arr(course, "spans"))
		elif found.back()["stretches"].size() == 3:
			found.back()["stretches"] = located_spans(found.back()["stretches"], HouseDoor.entry_face(catalogue, id, Grid.SIDES[side]))
		if found.back()["walled"]:
			var run: Array = found.back()["stretches"]
			for more: String in pieces.keys_along(ways, layout, id, side).slice(1):
				var spans := TypedRead.arr(TypedRead.dict(courses, more), "spans") if courses.has(more) else pieces.wall_spans(pieces.wall_layout(more))
				run = run + pieces.room_spans(layout, more, id, side, spans)
			found.back()["stretches"] = run
		var finish := TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), id)
		if WholeHouse.is_whole(TypedRead.dict(finish, "plan")):
			found.back()["glass"] = HouseWays.windows_ever(finish, id, side)
			found.back()["dims"] = layout.dims_of(id)
			found.back()["half"] = (layout.rect_of(id).size.y if side % 2 == 0 else layout.rect_of(id).size.x) * Grid.SIZE * 0.5
			if TypedRead.flag(TypedRead.dict(finish, "plan"), BuildingIndex.SMALL):
				found.back()["half"] = BuildingIndex.reach_of(TypedRead.arr(TypedRead.dict(finish, "plan"), WholeHouse.INSIDE), RectIndex.side_normal(side))
				found.back()[WholeHouse.SMALL_PLAN] = TypedRead.dict(finish, "plan")
		if socket.y > 0.0 and found.back()["walled"] and not found.back()["outside_model"]:
			found.back()["storey_top"] = socket.y
	return found

## The bake's facts of `view`'s side `side` (bake_sides()), {} where none were read (no map, no bake, or no build yet).
static func wall_run(facts: Dictionary, start: float, end: float, gates: bool = false) -> bool:
	if not TypedRead.flag(facts, "walled") or TypedRead.flag(facts, "outside_model") or end <= start:
		return false
	var spans := TypedRead.arr(facts, "stretches").duplicate()
	if spans.size() > 1:
		spans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
	var reached := start
	for span: Dictionary in spans:
		if float(span["to"]) <= start or float(span["from"]) >= end:
			continue
		if span["kind"] != "wall" and not (gates and span["kind"] == "gate"):
			return false
		if float(span["from"]) > reached + 0.0001:
			return false
		reached = maxf(reached, float(span["to"]))
	return reached >= end

static func side(view: MapRoomView, side_index: int) -> Dictionary:
	if view == null or side_index < 0 or side_index >= view.bake_sides.size():
		return {}
	return view.bake_sides[side_index]

static func wall_top(view: MapRoomView, side_index: int) -> float:
	var normal := view.normals[side_index] if side_index >= 0 and side_index < view.normals.size() else Vector3.ZERO
	return raised_top(side(view, side_index), normal, view.ground_facts.relief)

static func own_top(view: MapRoomView, side_index: int) -> float:
	var facts := side(view, side_index)
	if float(facts.get("own_top", 0.0)) <= 0.0:
		return wall_top(view, side_index)
	var normal := view.normals[side_index] if side_index >= 0 and side_index < view.normals.size() else Vector3.ZERO
	return raised_top(facts, normal, view.ground_facts.relief, "own_top")

static func raised_top(facts: Dictionary, normal: Vector3, relief: PackedFloat32Array, field: String = "top") -> float:
	if facts.has("storey_top"):
		return float(facts["storey_top"])
	var top: float = float(facts.get(field, 0.0))
	if top <= 0.0 or normal == Vector3.ZERO:
		return top
	var middle := normal * Grid.SIZE * 0.5
	return top + GroundHeight.room_lift_at(relief, Vector2(middle.x, middle.z))
