class_name ShapedRooms
extends RefCounted
const LapSpy_shaped_rooms = preload("res://tools/lap_spy.gd")

# The shaped rooms a window has built, and the lookups of the ground over them in world space (ARCH.27 part 3): it was
# MapTerrain's static list and index, one for the process and every window; a MapWindow holds one now (`shaped`), each room it
# makes is handed it (MapRoomView.shaped), and what looks the ground up goes through the window. The main thread alone
# builds rooms and asks (Threads.assert_main in the writers), so nothing is locked.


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
	LapSpy_shaped_rooms.lap("shaped_rooms:22")
	var found: Dictionary = surface_room(point)
	LapSpy_shaped_rooms.lap("shaped_rooms:23")
	return float(found["y"]) if found.has("room") else otherwise

## surface_at()'s lookup with what it found: {"y": the height in world space, "room": the shaped room's view, "deck":
## true where it is the deck over that room (register_deck())}; {} where no shaped room is built there. What
## GroundField.surface() stands on (R.3 P1).
func surface_room(point: Vector3) -> Dictionary:
	LapSpy_shaped_rooms.lap("shaped_rooms:29")
	Threads.assert_main("ShapedRooms is the main thread's")
	LapSpy_shaped_rooms.lap("shaped_rooms:30")
	const ON: float = 0.5
	LapSpy_shaped_rooms.lap("shaped_rooms:31")
	var result: Dictionary = {}
	LapSpy_shaped_rooms.lap("shaped_rooms:32")
	var nearest: float = INF
	LapSpy_shaped_rooms.lap("shaped_rooms:33")
	var near: Array = _index.at(rooms, point)
	LapSpy_shaped_rooms.lap("shaped_rooms:34")
	for k: int in range(near.size() - 1, -1, -1):
		LapSpy_shaped_rooms.lap("shaped_rooms:35")
		var room: Node3D = (near[k] as WeakRef).get_ref() as Node3D
		LapSpy_shaped_rooms.lap("shaped_rooms:36")
		if room == null or not room.is_inside_tree() or not room.is_visible_in_tree():
			LapSpy_shaped_rooms.lap("shaped_rooms:37")
			continue
		LapSpy_shaped_rooms.lap("shaped_rooms:38")
		var local: Vector3 = room.global_transform.affine_inverse() * point
		LapSpy_shaped_rooms.lap("shaped_rooms:39")
		if maxf(absf(local.x), absf(local.z)) * RoomGroundFacts.of(room).relief_scale > 8.0:
			LapSpy_shaped_rooms.lap("shaped_rooms:40")
			continue
		# The deck over a river's room arches where its banks cannot rise (BridgeArch): whoever stands anywhere from
		# its level to the arch over it there is on it, so a figure put in the bridge's room at its floor, and one
		# walking over the crown, both find the deck, at the arch's height.
		LapSpy_shaped_rooms.lap("shaped_rooms:44")
		var lift: float = DrawnGround.deck_lift(room, point) if room.has_meta(DrawnGround.DECK_ARCH) and room.has_meta("deck") else 0.0
		LapSpy_shaped_rooms.lap("shaped_rooms:45")
		var level: float = float(room.get_meta("deck", 0.0))
		LapSpy_shaped_rooms.lap("shaped_rooms:46")
		var beside: float = beside_floor(room, local)
		LapSpy_shaped_rooms.lap("shaped_rooms:47")
		if lift > 0.0:
			LapSpy_shaped_rooms.lap("shaped_rooms:48")
			beside = minf(beside, maxf(0.0, maxf(level - local.y, local.y - level - lift)))
		LapSpy_shaped_rooms.lap("shaped_rooms:49")
		if beside >= Grid.LEVEL_HEIGHT * 0.5 + 0.5:
			LapSpy_shaped_rooms.lap("shaped_rooms:50")
			continue
		LapSpy_shaped_rooms.lap("shaped_rooms:51")
		var heights: Array[float] = [room.global_position.y + DrawnGround.in_room(room, local)]
		LapSpy_shaped_rooms.lap("shaped_rooms:52")
		if room.has_meta("deck"):
			LapSpy_shaped_rooms.lap("shaped_rooms:53")
			heights.append(room.global_position.y + level + lift)
		LapSpy_shaped_rooms.lap("shaped_rooms:54")
		for h: int in range(heights.size()):
			LapSpy_shaped_rooms.lap("shaped_rooms:55")
			var off: float = absf(heights[h] - point.y)
			LapSpy_shaped_rooms.lap("shaped_rooms:56")
			if h == 1 and lift > 0.0:
				LapSpy_shaped_rooms.lap("shaped_rooms:57")
				off = maxf(0.0, maxf(heights[h] - lift - point.y, point.y - heights[h]))
			LapSpy_shaped_rooms.lap("shaped_rooms:58")
			if off < nearest:
				LapSpy_shaped_rooms.lap("shaped_rooms:59")
				nearest = off
				LapSpy_shaped_rooms.lap("shaped_rooms:60")
				result = {"y": heights[h], "room": room, "deck": h == 1}
		LapSpy_shaped_rooms.lap("shaped_rooms:61")
		if nearest <= ON:
			LapSpy_shaped_rooms.lap("shaped_rooms:62")
			break
	LapSpy_shaped_rooms.lap("shaped_rooms:63")
	return result

static func beside_floor(room: Node3D, local: Vector3) -> float:
	LapSpy_shaped_rooms.lap("shaped_rooms:66")
	var off: float = absf(local.y)
	LapSpy_shaped_rooms.lap("shaped_rooms:67")
	var facts: RoomGroundFacts = RoomGroundFacts.of(room)
	LapSpy_shaped_rooms.lap("shaped_rooms:68")
	if facts.land_edge.size() != ReliefMaths.GRID_SIZE or not facts.on_slope:
		LapSpy_shaped_rooms.lap("shaped_rooms:69")
		return off
	LapSpy_shaped_rooms.lap("shaped_rooms:70")
	return minf(off, absf(local.y - DrawnGround.in_room(room, local)))

## The highest ground of the shaped rooms built at the world's (x, z) of `point`, whatever the point's height
## (surface_room() finds a room only from near its own height): NAN where no shaped room is built there. The decks
## over them aside. What the map camera keeps out of (CameraController.land_under(); MAPEDIT.12): a room up a slope
## stands over the land drawn under it, and is in the camera's way from any height.
func shaped_top(point: Vector3) -> float:
	LapSpy_shaped_rooms.lap("shaped_rooms:77")
	var top: float = NAN
	LapSpy_shaped_rooms.lap("shaped_rooms:78")
	for entry: WeakRef in _index.at(rooms, point):
		LapSpy_shaped_rooms.lap("shaped_rooms:79")
		var room: Node3D = entry.get_ref() as Node3D
		LapSpy_shaped_rooms.lap("shaped_rooms:80")
		if room == null or not room.is_inside_tree() or not room.is_visible_in_tree():
			LapSpy_shaped_rooms.lap("shaped_rooms:81")
			continue
		LapSpy_shaped_rooms.lap("shaped_rooms:82")
		var local: Vector3 = room.global_transform.affine_inverse() * point
		LapSpy_shaped_rooms.lap("shaped_rooms:83")
		if maxf(absf(local.x), absf(local.z)) * RoomGroundFacts.of(room).relief_scale > 8.0:
			LapSpy_shaped_rooms.lap("shaped_rooms:84")
			continue
		LapSpy_shaped_rooms.lap("shaped_rooms:85")
		var y: float = room.global_position.y + DrawnGround.in_room(room, local)
		LapSpy_shaped_rooms.lap("shaped_rooms:86")
		top = y if is_nan(top) else maxf(top, y)
	LapSpy_shaped_rooms.lap("shaped_rooms:87")
	return top

## shaped_top() at `point`, and in y whether a shaped room there has the point's own height on it (1.0, else 0.0):
## whether surface_room() answers there, by its own measure, so that whoever wants the higher of the two (the map
## camera's land, CameraController.land_under()) need not ask it: what it would answer is one of these floors or the
## deck over one. One walk of the rooms there and one height of each, where the two calls made two.
func shaped_top_on(point: Vector3) -> Vector2:
	LapSpy_shaped_rooms.lap("shaped_rooms:94")
	var top: float = NAN
	LapSpy_shaped_rooms.lap("shaped_rooms:95")
	var on: float = 0.0
	LapSpy_shaped_rooms.lap("shaped_rooms:96")
	for entry: WeakRef in _index.at(rooms, point):
		LapSpy_shaped_rooms.lap("shaped_rooms:97")
		var room: Node3D = entry.get_ref() as Node3D
		LapSpy_shaped_rooms.lap("shaped_rooms:98")
		if room == null or not room.is_inside_tree() or not room.is_visible_in_tree():
			LapSpy_shaped_rooms.lap("shaped_rooms:99")
			continue
		LapSpy_shaped_rooms.lap("shaped_rooms:100")
		var local: Vector3 = room.global_transform.affine_inverse() * point
		LapSpy_shaped_rooms.lap("shaped_rooms:101")
		if maxf(absf(local.x), absf(local.z)) * RoomGroundFacts.of(room).relief_scale > 8.0:
			LapSpy_shaped_rooms.lap("shaped_rooms:102")
			continue
		LapSpy_shaped_rooms.lap("shaped_rooms:103")
		var y: float = room.global_position.y + DrawnGround.in_room(room, local)
		LapSpy_shaped_rooms.lap("shaped_rooms:104")
		top = y if is_nan(top) else maxf(top, y)
		LapSpy_shaped_rooms.lap("shaped_rooms:105")
		if on == 0.0:
			# surface_room()'s measure of a room the point's height is on.
			LapSpy_shaped_rooms.lap("shaped_rooms:107")
			var beside: float = beside_floor(room, local)
			LapSpy_shaped_rooms.lap("shaped_rooms:108")
			if room.has_meta(DrawnGround.DECK_ARCH) and room.has_meta("deck"):
				LapSpy_shaped_rooms.lap("shaped_rooms:109")
				var lift: float = DrawnGround.deck_lift(room, point)
				LapSpy_shaped_rooms.lap("shaped_rooms:110")
				var level: float = float(room.get_meta("deck", 0.0))
				LapSpy_shaped_rooms.lap("shaped_rooms:111")
				if lift > 0.0:
					LapSpy_shaped_rooms.lap("shaped_rooms:112")
					beside = minf(beside, maxf(0.0, maxf(level - local.y, local.y - level - lift)))
			LapSpy_shaped_rooms.lap("shaped_rooms:113")
			if beside < Grid.LEVEL_HEIGHT * 0.5 + 0.5:
				LapSpy_shaped_rooms.lap("shaped_rooms:114")
				on = 1.0
	LapSpy_shaped_rooms.lap("shaped_rooms:115")
	return Vector2(top, on)

var _index := SurfaceIndex.new()
var _version: int = 0

func add(room: Node3D) -> void:
	LapSpy_shaped_rooms.lap("shaped_rooms:121")
	Threads.assert_main("ShapedRooms is the main thread's")
	LapSpy_shaped_rooms.lap("shaped_rooms:122")
	_index.add(rooms, room)
	LapSpy_shaped_rooms.lap("shaped_rooms:123")
	shaped_changed()

func shaped_changed() -> void:
	LapSpy_shaped_rooms.lap("shaped_rooms:126")
	Threads.assert_main("ShapedRooms is the main thread's")
	LapSpy_shaped_rooms.lap("shaped_rooms:127")
	_version += 1

func version() -> int:
	LapSpy_shaped_rooms.lap("shaped_rooms:130")
	return _version
