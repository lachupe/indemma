class_name LandHoles
extends RefCounted

# The holes the land cuts where a way goes down in a room whose ground it draws (a surfaced room, MapRoomView.surfaced; ADR 0247,
# FIX.879): the land has no floor of the room's own to cut (RoomFloor.lay() returns early), so the way's real well, its lining
# and its stairs or ladder (RoomWaysBuilder) lay hidden under it, and a painting on the land stood in for them (WayBuilder's throat,
# deleted). Now WayBuilder.build_room() marks the way's opening on its view (mark()), and the land (WorldTerrain, the one owner of
# the land's cuts, set_cuts()) gathers the marks of the rooms in the window (of_views()) and discards inside them, as the cave
# shell's floor cuts its holes (CaveShellDraw.cut_holes()). Fact way.land_hole (docs/contracts/facts.json).

## The view's meta key: the opening's four corners in the view's frame (x east, z south), cut OpeningMargin past the way's hole.
const META: StringName = &"land_hole"
const PASSAGE_HALF: float = 2.6
## Bumped whenever a view's mark is set or dropped: the land gathers the marks again only then (or when the window's rooms change).
static var version: int = 0

static func mark(view: MapRoomView, frame: Transform3D, anchor: Dictionary) -> void:
	var cut: Rect2 = WayShape.hole(anchor)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		cut = WayShape.footprint(anchor)
	mark_rect(view, frame, cut.grow(WayShape.opening_margin()))

static func mark_rect(view: MapRoomView, frame: Transform3D, cut: Rect2) -> void:
	var corners := PackedVector3Array()
	for corner: Vector2 in [cut.position, Vector2(cut.end.x, cut.position.y), cut.end, Vector2(cut.position.x, cut.end.y)]:
		corners.append(frame * Vector3(corner.x, 0.0, corner.y))
	view.set_meta(META, corners)
	version += 1

## Drops `view`'s mark (its way down is not covered, or it has none).
static func forget(view: MapRoomView) -> void:
	if view.has_meta(META):
		view.remove_meta(META)
		version += 1

## The opening marked on `view` in its own frame (x, z), boxed; an empty Rect2 for none.
static func opening_of(view: MapRoomView) -> Rect2:
	var corners: PackedVector3Array = view.get_meta(META, PackedVector3Array())
	var box := Rect2()
	for i: int in range(corners.size()):
		var flat := Vector2(corners[i].x, corners[i].z)
		box = Rect2(flat, Vector2.ZERO) if i == 0 else box.expand(flat)
	return box

## The ids of the rooms in `views` (MapWindow.views) whose way down is marked and that stand in the tree: the land gathers its holes
## again whenever this changes (WorldTerrain.follow_way_holes()), so a marked room leaving the window as an unmarked one joins (the
## window's size unchanged) drops its hole, never a cut left with no well under it (FIX.893's flat blue hole).
static func marked_ids(views: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for key: Variant in views:
		var view: MapRoomView = views[key] as MapRoomView
		if view != null and view.is_inside_tree() and view.has_meta(META):
			ids.append(str(key))
	return ids

## The openings of the rooms in `views` (MapWindow.views) the land cuts, in the world (x, z: Godot's global frame), each boxed: a
## room in the tree, its way down marked and shown (a hidden way not found keeps its land whole, as its well is hidden, MapRoomView
## .build_vertical_exit()).
static func of_views(views: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for key: Variant in views:
		var view: MapRoomView = views[key] as MapRoomView
		if view == null or not view.is_inside_tree() or not view.has_meta(META):
			continue
		var well: Node3D = view.stair_frames.get("down", null) as Node3D
		if well != null and not well.is_visible_in_tree():
			continue
		var corners: PackedVector3Array = view.get_meta(META)
		var box := Rect2()
		for i: int in range(corners.size()):
			var at: Vector3 = view.to_global(corners[i])
			box = Rect2(Vector2(at.x, at.z), Vector2.ZERO) if i == 0 else box.expand(Vector2(at.x, at.z))
		found.append(box)
	return found

static func shell_well(anchor: Dictionary, pose: Transform3D) -> Rect2:
	return posed(RoomSpots.hole_rect(anchor).grow(WayShape.opening_margin()), pose)

static func posed(hole: Rect2, pose: Transform3D) -> Rect2:
	var a: Vector3 = pose * Vector3(hole.position.x, 0.0, hole.position.y)
	var b: Vector3 = pose * Vector3(hole.end.x, 0.0, hole.end.y)
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(b.x - a.x), absf(b.z - a.z))

static func room_well(catalogue: MapCatalogue, id: String, storey: int, origin: Vector3i, patch: Dictionary = {}) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var layout: MapLayout = catalogue.layout
	if not catalogue.drawn(id) or FrameLandFile.of(catalogue).water_under(layout.frame_of(id), layout.rect_of(id)):
		return found
	var anchor: Dictionary = RoomAnchors.placed_ways(catalogue, id, ["down"]).get("down", {})
	if anchor.is_empty() or layout.ground.surfaced(id):
		return found
	if anchor.has("ground_way"):
		return ground_wells(catalogue, id, storey, origin, anchor["ground_way"], patch)
	if not way_open(catalogue, id, patch) or not WayShape.has_down_opening(anchor):
		return found
	found.append(shell_well(anchor, GroundTable.pose_of(layout.rect_of(id), storey, origin)))
	return found

static func way_open(catalogue: MapCatalogue, id: String, patch: Dictionary) -> bool:
	return ExitRule.exit_of(catalogue.exits_of(id).get("down", {})) and RoomFloor.cuts_down(catalogue, id, patch) \
		and not DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, "down")

static func ground_wells(catalogue: MapCatalogue, id: String, storey: int, origin: Vector3i, way: Dictionary, patch: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var store: TileStore = TileStore.of(catalogue)
	if bool(way.get("land", false)):
		return found
	if not store.frame_of.has(id):
		var run: Rect2 = StairRun.floor_hole(catalogue, id, way, DiscoveryPolicy.of(catalogue)) if way_open(catalogue, id, patch) else Rect2()
		if run.has_area():
			found.append(posed(run, GroundTable.pose_of(catalogue.layout.rect_of(id), storey, origin)))
		return found
	var hidden: Array[String] = CaveSecretFaces.floor_ways(store, id, storey)
	for key: String in hidden:
		if CaveSecretFaces.opened(catalogue, store, key):
			found.append(CaveSecretFaces.floor_rect(store, id, key))
	if hidden.is_empty() and way_open(catalogue, id, patch) and within_shell(catalogue, store, id):
		found.append(course_rect(way))
	var to_window := Vector2(-origin.x, origin.y) * Grid.SIZE
	for i: int in range(found.size()):
		found[i].position += to_window
	return found

static func within_shell(catalogue: MapCatalogue, store: TileStore, id: String) -> bool:
	for target: String in catalogue.known_outgoing(id, "down"):
		if store.frame_of.get(target) == store.frame_of[id]:
			return true
	return false

static func course_rect(way: Dictionary) -> Rect2:
	var points: PackedVector3Array = way["profile"]
	var box := Rect2(Vector2(points[0].x, points[0].z), Vector2.ZERO)
	for point: Vector3 in points:
		box = box.expand(Vector2(point.x, point.z))
	return box.grow(PASSAGE_HALF)
