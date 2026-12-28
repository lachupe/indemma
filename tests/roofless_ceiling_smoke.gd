# tier: fast own
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func joined(id: String, position: Array, exits: Dictionary) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": ["INDOORS"], "description": ["A quiet room."], "sundeath": ["NO_SUNDEATH"]}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [exits[direction]], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func drawn_over(window: MapWindow, id: String) -> bool:
	var view: MapRoomView = window.views[id]
	return view.ceiling != null and view.ceiling.is_visible_in_tree()

func open_share(view: MapRoomView, within: Rect2) -> float:
	var faces: PackedVector3Array = view.ceiling.mesh.get_faces()
	var open: int = 0
	var steps: int = 30
	for i: int in range(steps):
		for j: int in range(steps):
			var at: Vector2 = within.position + within.size * Vector2(i + 0.47, j + 0.53) / float(steps)
			var covered: bool = false
			for t: int in range(0, faces.size(), 3):
				if Geometry2D.point_is_inside_triangle(at, Vector2(faces[t].x, faces[t].z), Vector2(faces[t + 1].x, faces[t + 1].z), Vector2(faces[t + 2].x, faces[t + 2].z)):
					covered = true
					break
			open += int(not covered)
	return float(open) / float(steps * steps)

func check_parts_left_out(window: MapWindow) -> void:
	var middle := Rect2(-7.0, -7.0, 14.0, 14.0)
	var halves: Array[Rect2] = [Rect2(-7.0, -7.0, 5.0, 14.0), Rect2(2.0, -7.0, 5.0, 14.0), Rect2(-7.0, -7.0, 14.0, 5.0), Rect2(-7.0, 2.0, 14.0, 5.0)]
	var whole: float = open_share(window.views["11"], middle)
	check(whole == 0.0, "A whole roof leaves nothing open overhead: %.3f" % whole)
	var holed: float = open_share(window.views["12"], middle)
	check(holed > 0.02 and holed < 0.3, "A holed roof is open in a few places and still a roof: %.3f" % holed)
	var shares: Array[float] = []
	for half: Rect2 in halves:
		shares.append(open_share(window.views["13"], half))
	check(shares.max() > 0.7 and shares.min() < 0.05, "A timber roof half gone is open over one half and roofed over the other: %s" % [shares])
	for id: String in ["14", "15"]:
		var stone: float = open_share(window.views[id], middle)
		check(window.views[id].ceiling.get_meta("ceiling_kind") == RoomCeiling.VAULT and stone == 0.0,
			"Room %s, a stone ceiling under a broken roof, stays whole: %.3f" % [id, stone])

	var named: Array[String] = ["west", "east", "north", "south"]
	for side: int in range(named.size()):
		var view: MapRoomView = window.views[str(16 + side)]
		var gone: float = open_share(view, halves[side])
		var kept: float = open_share(view, halves[side ^ 1])
		check(gone > 0.7 and kept < 0.05, "A timber roof half gone on its %s side is open there and roofed opposite: %.3f %.3f" % [named[side], gone, kept])

func run() -> void:
	var map := MapCatalogue.new()
	map.index_room(joined("10", [0, 0, 0], {"east": "11"}))
	map.index_room(joined("11", [1, 0, 0], {"west": "10", "east": "12"}))
	map.index_room(joined("12", [2, 0, 0], {"west": "11", "east": "13"}))
	map.index_room(joined("13", [3, 0, 0], {"west": "12", "east": "14"}))
	map.index_room(joined("14", [4, 0, 0], {"west": "13", "east": "15"}))
	map.index_room(joined("15", [5, 0, 0], {"west": "14", "east": "16"}))
	map.index_room(joined("16", [6, 0, 0], {"west": "15", "east": "17"}))
	map.index_room(joined("17", [7, 0, 0], {"west": "16", "east": "18"}))
	map.index_room(joined("18", [8, 0, 0], {"west": "17", "east": "19"}))
	map.index_room(joined("19", [9, 0, 0], {"west": "18"}))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var overlay := MapOverlay.new()
	overlay.set_room_entry("10", {"roof_state": "gone"})
	overlay.set_room_entry("12", {"roof_state": "holed"})
	overlay.set_room_entry("13", {"roof_state": "half"})
	overlay.set_room_entry("14", {"roof_state": "half", "materials": {"roof": "stone", "how": {"roof": "named"}}})
	overlay.set_room_entry("15", {"roof_state": "holed", "materials": {"roof": "stone", "how": {"roof": "named"}}})
	for side: int in range(4):
		overlay.set_room_entry(str(16 + side), {"roof_state": "half", "roof_open_side": ["west", "east", "north", "south"][side]})
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.radius = 30
	window.configure(map, overlay, "10")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.build_all_pending()
	window.update_boundaries()
	for id: String in ["10", "11", "12", "13", "14", "15", "16", "17", "18", "19"]:
		check(window.views.has(id), "The window built room %s" % id)
	if failed:
		end_test(1)
		return
	var camera := Camera3D.new()
	window.add_child(camera)
	for stood: String in ["10", "11"]:
		window.roofing.set_ceilings(true)
		window.roofing.update_roofs(camera, window.views[stood].global_position)
		window.roofing.build_waiting_ceilings(-1)
		check(window.views["10"].ceiled and BakedRooms.roof_state(window.catalogue, "10") == "gone", "Room 10 is a roofed room whose roof is baked gone")
		check(not drawn_over(window, "10"), "No ceiling is drawn in the room whose roof is gone, seen from %s" % stood)
		for id: String in ["11", "12", "13", "14", "15"]:
			check(drawn_over(window, id), "Room %s keeps its ceiling, seen from %s" % [id, stood])
		check(window.views["10"].get_node_or_null(MapRoomView.SHADE) != null, "The sun flag's shade stays over the roofless room")
		window.roofing.set_ceilings(false)
		window.roofing.set_ceilings(true)
	check_parts_left_out(window)
	check(RoomCeiling.base_kind(window.catalogue, window.overlay, "10") == "", "A roof that is gone is no ceiling of any kind")
	window.queue_free()
	await process_frame
	if failed:
		end_test(1)
		return
	print("PASS: a roof that is gone is no ceiling, a holed or half timber roof leaves its parts out and a stone one stays whole")
	end_test(0)
