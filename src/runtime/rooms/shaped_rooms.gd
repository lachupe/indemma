class_name ShapedRooms
extends RefCounted

# The shaped rooms a window has built, and the lookups of the ground over them in world space (ARCH.27 part 3): it was
# MapTerrain's static list and index, one for the process and every window; a MapWindow holds one now (`shaped`), each room it
# makes is handed it (MapRoomView.shaped), and what looks the ground up goes through the window. The main thread alone
# builds rooms and asks (Threads.assert_main in the writers), so nothing is locked. Rooms are held weakly: a freed room is
# let go at the next lookup.


## Every built room of the window whose ground is shaped, for the world-space lookup below.
var rooms: Array[WeakRef] = []

## Where the ground stands under a point in world space, as a height in world space: over the floor
## of the shaped room whose square holds it, or on the deck of a bridge over it (register_deck()), the
## one nearest the point's own height, which tells rooms of different levels apart, and the deck from the
## water under it; `otherwise` where no shaped room is built there. What a figure walks on from one room
## to the next, over a slope where one of them is raised (MapElevation). The last one built used to
## answer, and at the Nen-i-Sul bridge that was the river under the deck, whose view is shaped where the
## bridge's is not: a figure come up out of the river stood in it still, under the deck ("the char is
## somehow under the bridge still"), and one walking onto the bridge dipped to the water in its cell.
func surface_at(point: Vector3, otherwise: float) -> float:
	var found: Dictionary = surface_room(point)
	return float(found["y"]) if found.has("room") else otherwise

## surface_at()'s lookup with what it found: {"y": the height in world space, "room": the shaped room's view, "deck":
## true where it is the deck over that room (register_deck())}; {} where no shaped room is built there. What
## GroundField.surface() stands on (R.3 P1).
func surface_room(point: Vector3) -> Dictionary:
	Threads.assert_main("ShapedRooms is the main thread's")
	# A floor this near the point's own height is the one it is on, and the look goes no further.
	const ON: float = 0.5
	var result: Dictionary = {}
	var nearest: float = INF
	var index: Dictionary = surface_index()
	var complete: bool = bool(index["complete"])
	var candidates: Array = SurfaceIndex.at(index, point) if complete else []
	var slots: int = candidates.size() if complete else rooms.size()
	var last: int = rooms.size() - 1
	for k: int in range(slots):
		var i: int = int(candidates[k]) if complete else last - k
		var room: Node3D = rooms[i].get_ref() as Node3D
		# A room freed since is let go: kept, after 150 steps over hills 703 of 740 entries were
		# dead, and every call walked them all (the review of 2026-09-30, about 6 ms a step after 1,000 steps).
		if room == null:
			rooms.remove_at(i)
			shaped_changed()
			continue
		# A frame kept built but hidden, the one a space was entered from, is not walked on.
		if not room.is_inside_tree() or not room.is_visible_in_tree():
			continue
		var local: Vector3 = room.global_transform.affine_inverse() * point
		if maxf(absf(local.x), absf(local.z)) * RoomGroundFacts.of(room).relief_scale > 8.0:
			continue
		# The deck over a river's room arches where its banks cannot rise (BridgeArch): whoever stands anywhere from
		# its level to the arch over it there is on it, so a figure put in the bridge's room at its floor, and one
		# walking over the crown, both find the deck, at the arch's height.
		var lift: float = DrawnGround.deck_lift(room, point) if room.has_meta(DrawnGround.DECK_ARCH) and room.has_meta("deck") else 0.0
		var level: float = float(room.get_meta("deck", 0.0))
		var beside: float = beside_floor(room, local)
		if lift > 0.0:
			beside = minf(beside, maxf(0.0, maxf(level - local.y, local.y - level - lift)))
		if beside >= Grid.LEVEL_HEIGHT * 0.5 + 0.5:
			continue
		var heights: Array[float] = [room.global_position.y + DrawnGround.in_room(room, local)]
		if room.has_meta("deck"):
			heights.append(room.global_position.y + level + lift)
		for h: int in range(heights.size()):
			var off: float = absf(heights[h] - point.y)
			if h == 1 and lift > 0.0:
				off = maxf(0.0, maxf(heights[h] - lift - point.y, point.y - heights[h]))
			if off < nearest:
				nearest = off
				result = {"y": heights[h], "room": room, "deck": h == 1}
		if nearest <= ON:
			break
	return result

static func beside_floor(room: Node3D, local: Vector3) -> float:
	var off: float = absf(local.y)
	if RoomGroundFacts.of(room).land_edge.size() != ReliefMaths.GRID_SIZE:
		return off
	var catalogue: MapCatalogue = DrawnGround.catalogue_of(room)
	if catalogue == null or not catalogue.layout.ground.on_slope(str(room.get("id"))):
		return off
	return minf(off, absf(local.y - DrawnGround.in_room(room, local)))

## The highest ground of the shaped rooms built at the world's (x, z) of `point`, whatever the point's height
## (surface_room() finds a room only from near its own height): NAN where no shaped room is built there. The decks
## over them aside. What the map camera keeps out of (CameraController.land_under(); MAPEDIT.12): a room up a slope
## stands over the land drawn under it, and is in the camera's way from any height.
func shaped_top(point: Vector3) -> float:
	var top: float = NAN
	var index: Dictionary = surface_index()
	var complete: bool = bool(index["complete"])
	var candidates: Array = SurfaceIndex.at(index, point) if complete else []
	var slots: int = candidates.size() if complete else rooms.size()
	for k: int in range(slots):
		var room: Node3D = rooms[int(candidates[k]) if complete else k].get_ref() as Node3D
		if room == null or not room.is_inside_tree() or not room.is_visible_in_tree():
			continue
		var local: Vector3 = room.global_transform.affine_inverse() * point
		if maxf(absf(local.x), absf(local.z)) * RoomGroundFacts.of(room).relief_scale > 8.0:
			continue
		var y: float = room.global_position.y + DrawnGround.in_room(room, local)
		top = y if is_nan(top) else maxf(top, y)
	return top

## shaped_top() at `point`, and in y whether a shaped room there has the point's own height on it (1.0, else 0.0):
## whether surface_room() answers there, by its own measure, so that whoever wants the higher of the two (the map
## camera's land, CameraController.land_under()) need not ask it: what it would answer is one of these floors or the
## deck over one. One walk of the rooms there and one height of each, where the two calls made two.
func shaped_top_on(point: Vector3) -> Vector2:
	var top: float = NAN
	var on: float = 0.0
	var index: Dictionary = surface_index()
	var complete: bool = bool(index["complete"])
	var candidates: Array = SurfaceIndex.at(index, point) if complete else []
	var slots: int = candidates.size() if complete else rooms.size()
	for k: int in range(slots):
		var room: Node3D = rooms[int(candidates[k]) if complete else k].get_ref() as Node3D
		if room == null or not room.is_inside_tree() or not room.is_visible_in_tree():
			continue
		var local: Vector3 = room.global_transform.affine_inverse() * point
		if maxf(absf(local.x), absf(local.z)) * RoomGroundFacts.of(room).relief_scale > 8.0:
			continue
		var y: float = room.global_position.y + DrawnGround.in_room(room, local)
		top = y if is_nan(top) else maxf(top, y)
		if on == 0.0:
			# surface_room()'s measure of a room the point's height is on.
			var beside: float = beside_floor(room, local)
			if room.has_meta(DrawnGround.DECK_ARCH) and room.has_meta("deck"):
				var lift: float = DrawnGround.deck_lift(room, point)
				var level: float = float(room.get_meta("deck", 0.0))
				if lift > 0.0:
					beside = minf(beside, maxf(0.0, maxf(level - local.y, local.y - level - lift)))
			if beside < Grid.LEVEL_HEIGHT * 0.5 + 0.5:
				on = 1.0
	return Vector2(top, on)

## The index surface_at() looks rooms up in (SurfaceIndex), over rooms: plain data, held here beside the list.
var _surface_index: Dictionary = {"version": 0}

## Lists a built room whose ground is shaped (MapTerrain.build()).
func add(room: Node3D) -> void:
	Threads.assert_main("ShapedRooms is the main thread's")
	rooms.append(weakref(room))
	shaped_changed()

## Says rooms gained, lost or replaced an entry, or a shaped room was re-placed: the index is built again at the
## next lookup. Called by every writer of the list (build(), the dead-entry removals) and by MapWindow.make_room().
func shaped_changed() -> void:
	Threads.assert_main("ShapedRooms is the main thread's")
	_surface_index["version"] = int(_surface_index.get("version", 0)) + 1

func surface_index() -> Dictionary:
	if not SurfaceIndex.current(_surface_index, rooms):
		SurfaceIndex.build(_surface_index, rooms)
	return _surface_index
