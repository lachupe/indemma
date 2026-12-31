class_name LandHoles
extends RefCounted
const LapSpy_land_holes = preload("res://tools/lap_spy.gd")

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
	LapSpy_land_holes.lap("land_holes:18")
	var cut: Rect2 = WayShape.hole(anchor)
	LapSpy_land_holes.lap("land_holes:19")
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		LapSpy_land_holes.lap("land_holes:20")
		cut = WayShape.footprint(anchor)
	LapSpy_land_holes.lap("land_holes:21")
	cut = cut.grow(WayShape.opening_margin())
	LapSpy_land_holes.lap("land_holes:22")
	var corners := PackedVector3Array()
	LapSpy_land_holes.lap("land_holes:23")
	for corner: Vector2 in [cut.position, Vector2(cut.end.x, cut.position.y), cut.end, Vector2(cut.position.x, cut.end.y)]:
		LapSpy_land_holes.lap("land_holes:24")
		corners.append(frame * Vector3(corner.x, 0.0, corner.y))
	LapSpy_land_holes.lap("land_holes:25")
	view.set_meta(META, corners)
	LapSpy_land_holes.lap("land_holes:26")
	version += 1

## Drops `view`'s mark (its way down is not covered, or it has none).
static func forget(view: MapRoomView) -> void:
	LapSpy_land_holes.lap("land_holes:30")
	if view.has_meta(META):
		LapSpy_land_holes.lap("land_holes:31")
		view.remove_meta(META)
		LapSpy_land_holes.lap("land_holes:32")
		version += 1

## The opening marked on `view` in its own frame (x, z), boxed; an empty Rect2 for none.
static func opening_of(view: MapRoomView) -> Rect2:
	LapSpy_land_holes.lap("land_holes:36")
	var corners: PackedVector3Array = view.get_meta(META, PackedVector3Array())
	LapSpy_land_holes.lap("land_holes:37")
	var box := Rect2()
	LapSpy_land_holes.lap("land_holes:38")
	for i: int in range(corners.size()):
		LapSpy_land_holes.lap("land_holes:39")
		var flat := Vector2(corners[i].x, corners[i].z)
		LapSpy_land_holes.lap("land_holes:40")
		box = Rect2(flat, Vector2.ZERO) if i == 0 else box.expand(flat)
	LapSpy_land_holes.lap("land_holes:41")
	return box

## The ids of the rooms in `views` (MapWindow.views) whose way down is marked and that stand in the tree: the land gathers its holes
## again whenever this changes (WorldTerrain.follow_way_holes()), so a marked room leaving the window as an unmarked one joins (the
## window's size unchanged) drops its hole, never a cut left with no well under it (FIX.893's flat blue hole).
static func marked_ids(views: Dictionary) -> PackedStringArray:
	LapSpy_land_holes.lap("land_holes:47")
	var ids := PackedStringArray()
	LapSpy_land_holes.lap("land_holes:48")
	for key: Variant in views:
		LapSpy_land_holes.lap("land_holes:49")
		var view: MapRoomView = views[key] as MapRoomView
		LapSpy_land_holes.lap("land_holes:50")
		if view != null and view.is_inside_tree() and view.has_meta(META):
			LapSpy_land_holes.lap("land_holes:51")
			ids.append(str(key))
	LapSpy_land_holes.lap("land_holes:52")
	return ids

## The openings of the rooms in `views` (MapWindow.views) the land cuts, in the world (x, z: Godot's global frame), each boxed: a
## room in the tree, its way down marked and shown (a hidden way not found keeps its land whole, as its well is hidden, MapRoomView
## .build_vertical_exit()).
static func of_views(views: Dictionary) -> Array[Rect2]:
	LapSpy_land_holes.lap("land_holes:58")
	var found: Array[Rect2] = []
	LapSpy_land_holes.lap("land_holes:59")
	for key: Variant in views:
		LapSpy_land_holes.lap("land_holes:60")
		var view: MapRoomView = views[key] as MapRoomView
		LapSpy_land_holes.lap("land_holes:61")
		if view == null or not view.is_inside_tree() or not view.has_meta(META):
			LapSpy_land_holes.lap("land_holes:62")
			continue
		LapSpy_land_holes.lap("land_holes:63")
		var well: Node3D = view.stair_frames.get("down", null) as Node3D
		LapSpy_land_holes.lap("land_holes:64")
		if well != null and not well.is_visible_in_tree():
			LapSpy_land_holes.lap("land_holes:65")
			continue
		LapSpy_land_holes.lap("land_holes:66")
		var corners: PackedVector3Array = view.get_meta(META)
		LapSpy_land_holes.lap("land_holes:67")
		var box := Rect2()
		LapSpy_land_holes.lap("land_holes:68")
		for i: int in range(corners.size()):
			LapSpy_land_holes.lap("land_holes:69")
			var at: Vector3 = view.to_global(corners[i])
			LapSpy_land_holes.lap("land_holes:70")
			box = Rect2(Vector2(at.x, at.z), Vector2.ZERO) if i == 0 else box.expand(Vector2(at.x, at.z))
		LapSpy_land_holes.lap("land_holes:71")
		found.append(box)
	LapSpy_land_holes.lap("land_holes:72")
	return found

static func shell_well(anchor: Dictionary, pose: Transform3D) -> Rect2:
	LapSpy_land_holes.lap("land_holes:75")
	var hole: Rect2 = RoomSpots.hole_rect(anchor).grow(WayShape.opening_margin())
	LapSpy_land_holes.lap("land_holes:76")
	var a: Vector3 = pose * Vector3(hole.position.x, 0.0, hole.position.y)
	LapSpy_land_holes.lap("land_holes:77")
	var b: Vector3 = pose * Vector3(hole.end.x, 0.0, hole.end.y)
	LapSpy_land_holes.lap("land_holes:78")
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(b.x - a.x), absf(b.z - a.z))

static func room_well(catalogue: MapCatalogue, id: String, storey: int, origin: Vector3i, patch: Dictionary = {}) -> Array[Rect2]:
	LapSpy_land_holes.lap("land_holes:81")
	var found: Array[Rect2] = []
	LapSpy_land_holes.lap("land_holes:82")
	var layout: MapLayout = catalogue.layout
	LapSpy_land_holes.lap("land_holes:83")
	if not catalogue.drawn(id) or FrameLandFile.of(catalogue).water_under(layout.frame_of(id), layout.rect_of(id)):
		LapSpy_land_holes.lap("land_holes:84")
		return found
	LapSpy_land_holes.lap("land_holes:85")
	var anchor: Dictionary = RoomAnchors.placed_ways(catalogue, id, ["down"]).get("down", {})
	LapSpy_land_holes.lap("land_holes:86")
	if anchor.is_empty() or layout.ground.surfaced(id):
		LapSpy_land_holes.lap("land_holes:87")
		return found
	LapSpy_land_holes.lap("land_holes:88")
	if anchor.has("ground_way"):
		LapSpy_land_holes.lap("land_holes:89")
		return ground_wells(catalogue, id, storey, origin, anchor["ground_way"], patch)
	LapSpy_land_holes.lap("land_holes:90")
	if not way_open(catalogue, id, patch) or not WayShape.has_down_opening(anchor):
		LapSpy_land_holes.lap("land_holes:91")
		return found
	LapSpy_land_holes.lap("land_holes:92")
	found.append(shell_well(anchor, GroundTable.pose_of(layout.rect_of(id), storey, origin)))
	LapSpy_land_holes.lap("land_holes:93")
	return found

static func way_open(catalogue: MapCatalogue, id: String, patch: Dictionary) -> bool:
	LapSpy_land_holes.lap("land_holes:96")
	return ExitRule.exit_of(catalogue.exits_of(id).get("down", {})) and RoomFloor.cuts_down(catalogue, id, patch) \
		and not DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, "down")

static func ground_wells(catalogue: MapCatalogue, id: String, storey: int, origin: Vector3i, way: Dictionary, patch: Dictionary) -> Array[Rect2]:
	LapSpy_land_holes.lap("land_holes:100")
	var found: Array[Rect2] = []
	LapSpy_land_holes.lap("land_holes:101")
	var store: TileStore = TileStore.of(catalogue)
	LapSpy_land_holes.lap("land_holes:102")
	if not store.frame_of.has(id) or bool(way.get("land", false)):
		LapSpy_land_holes.lap("land_holes:103")
		return found
	LapSpy_land_holes.lap("land_holes:104")
	var hidden: Array[String] = CaveSecretFaces.floor_ways(store, id, storey)
	LapSpy_land_holes.lap("land_holes:105")
	for key: String in hidden:
		LapSpy_land_holes.lap("land_holes:106")
		if CaveSecretFaces.known(catalogue, key):
			LapSpy_land_holes.lap("land_holes:107")
			found.append(CaveSecretFaces.floor_rect(store, id, key))
	LapSpy_land_holes.lap("land_holes:108")
	if hidden.is_empty() and way_open(catalogue, id, patch) and within_shell(catalogue, store, id):
		LapSpy_land_holes.lap("land_holes:109")
		found.append(course_rect(way))
	LapSpy_land_holes.lap("land_holes:110")
	var to_window := Vector2(-origin.x, origin.y) * Grid.SIZE
	LapSpy_land_holes.lap("land_holes:111")
	for i: int in range(found.size()):
		LapSpy_land_holes.lap("land_holes:112")
		found[i].position += to_window
	LapSpy_land_holes.lap("land_holes:113")
	return found

static func within_shell(catalogue: MapCatalogue, store: TileStore, id: String) -> bool:
	LapSpy_land_holes.lap("land_holes:116")
	for target: String in catalogue.known_outgoing(id, "down"):
		LapSpy_land_holes.lap("land_holes:117")
		if store.frame_of.get(target) == store.frame_of[id]:
			LapSpy_land_holes.lap("land_holes:118")
			return true
	LapSpy_land_holes.lap("land_holes:119")
	return false

static func course_rect(way: Dictionary) -> Rect2:
	LapSpy_land_holes.lap("land_holes:122")
	var points: PackedVector3Array = way["profile"]
	LapSpy_land_holes.lap("land_holes:123")
	var box := Rect2(Vector2(points[0].x, points[0].z), Vector2.ZERO)
	LapSpy_land_holes.lap("land_holes:124")
	for point: Vector3 in points:
		LapSpy_land_holes.lap("land_holes:125")
		box = box.expand(Vector2(point.x, point.z))
	LapSpy_land_holes.lap("land_holes:126")
	return box.grow(PASSAGE_HALF)
