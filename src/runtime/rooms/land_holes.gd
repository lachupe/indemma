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
const HELD_WAYS: StringName = &"ways_up_by_space"
## Bumped whenever a view's mark is set or dropped: the land gathers the marks again only then (or when the window's rooms change).
static var version: int = 0

static func mark(view: MapRoomView, frame: Transform3D, anchor: Dictionary) -> void:
	var cut: Rect2 = WayShape.hole(anchor)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		cut = WayShape.footprint(anchor)
	cut = cut.grow(WayShape.opening_margin())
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
	var hole: Rect2 = RoomSpots.hole_rect(anchor).grow(WayShape.opening_margin())
	var a: Vector3 = pose * Vector3(hole.position.x, 0.0, hole.position.y)
	var b: Vector3 = pose * Vector3(hole.end.x, 0.0, hole.end.y)
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(b.x - a.x), absf(b.z - a.z))

static func room_well(catalogue: MapCatalogue, id: String, storey: int, origin: Vector3i) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if not catalogue.drawn(id) or not ExitRule.exit_of(catalogue.exits_of(id).get("down", {})):
		return found
	var layout: MapLayout = catalogue.layout
	if FrameLandFile.of(catalogue).water_under(layout.frame_of(id), layout.rect_of(id)):
		return found
	var anchor: Dictionary = RoomAnchors.placed_ways(catalogue, id, ["down"]).get("down", {})
	if anchor.is_empty() or not WayShape.shell_cut(anchor) or not WayShape.has_down_opening(anchor):
		return found
	if DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, "down"):
		return found
	found.append(shell_well(anchor, GroundTable.pose_of(layout.rect_of(id), storey, origin)))
	return found

static func ways_up_cuts(catalogue: MapCatalogue, space: StringName, storeys: Array, origin: Vector3i) -> Array[Dictionary]:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var stamp: Array = [catalogue.layout.version, origin, policy.map_revision if policy.enabled else -1]
	var held: Dictionary = catalogue.get_meta(HELD_WAYS, {})
	var known: Array = held.get(space, [])
	if known.is_empty() or known[0] != stamp:
		known = [stamp, {}]
		held[space] = known
		catalogue.set_meta(HELD_WAYS, held)
	var by_storey: Dictionary = known[1]
	_hold_ways_up(catalogue, space, storeys.filter(func(storey: int) -> bool: return not by_storey.has(storey)), origin, by_storey)
	var found: Array[Dictionary] = []
	for storey: int in storeys:
		found.append_array(by_storey[storey])
	return found

static func _hold_ways_up(catalogue: MapCatalogue, space: StringName, storeys: Array, origin: Vector3i, by_storey: Dictionary) -> void:
	if storeys.is_empty():
		return
	for storey: int in storeys:
		var none: Array[Dictionary] = []
		by_storey[storey] = none
	for id: String in SpaceRead.members_of(catalogue.layout, space):
		var storey: int = catalogue.layout.storey_of(id)
		if storey in storeys:
			(by_storey[storey] as Array[Dictionary]).append_array(way_up_cut(catalogue, id, origin))

static func way_up_cut(catalogue: MapCatalogue, id: String, origin: Vector3i) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not catalogue.drawn(id) or not ExitRule.exit_of(catalogue.exits_of(id).get("up", {})):
		return found
	var anchor: Dictionary = RoomAnchors.placed_ways(catalogue, id, ["up"]).get("up", {})
	if not anchor.has("ground_way") or not bool(anchor.get("drawn_here", false)):
		return found
	if DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, "up"):
		return found
	if str(anchor["ground_way"].get("piece", "")) == "arrow":
		return found
	var layout: MapLayout = catalogue.layout
	var course: PackedVector3Array = WayShape.local_profile(layout, id, anchor["ground_way"])
	var at: Vector3 = RectIndex.room_transform(layout, id, layout.frame_of(id), origin).origin
	var middle := Vector2(at.x, at.z)
	var foot: float = INF
	for point: Vector3 in course:
		foot = minf(foot, at.y + point.y)
	for i: int in range(course.size() - 1):
		var a: Vector2 = middle + Vector2(course[i].x, course[i].z)
		var b: Vector2 = middle + Vector2(course[i + 1].x, course[i + 1].z)
		found.append({"rect": Rect2(a, Vector2.ZERO).expand(b).grow(WayShape.width() * 0.5), "foot": foot})
	return found
