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

func run() -> void:
	var map := MapCatalogue.new()
	map.index_room(joined("10", [0, 0, 0], {"east": "11"}))
	map.index_room(joined("11", [1, 0, 0], {"west": "10", "east": "12"}))
	map.index_room(joined("12", [2, 0, 0], {"west": "11", "east": "13"}))
	map.index_room(joined("13", [3, 0, 0], {"west": "12"}))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var overlay := MapOverlay.new()
	overlay.set_room_entry("10", {"roof_state": "gone"})
	overlay.set_room_entry("12", {"roof_state": "holed"})
	overlay.set_room_entry("13", {"roof_state": "half"})
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.radius = 30
	window.configure(map, overlay, "10")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.build_all_pending()
	window.update_boundaries()
	for id: String in ["10", "11", "12", "13"]:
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
		for id: String in ["11", "12", "13"]:
			check(drawn_over(window, id), "Room %s keeps its ceiling, seen from %s" % [id, stood])
		check(window.views["10"].get_node_or_null(MapRoomView.SHADE) != null, "The sun flag's shade stays over the roofless room")
		window.roofing.set_ceilings(false)
		window.roofing.set_ceilings(true)
	check(RoomCeiling.base_kind(window.catalogue, window.overlay, "10") == "", "A roof that is gone is no ceiling of any kind")
	var across: Array = RoomCeiling.outline_of(window.catalogue, window.overlay, "11")["sides"]
	check(across[0] == RoomCeiling.MOUTH and across[2] == RoomCeiling.OPEN,
		"The ceiling next to it ends at that side as beside the open sky: %s" % [across])
	window.queue_free()
	await process_frame
	if failed:
		end_test(1)
		return
	print("PASS: a room whose roof is gone has no ceiling, and its neighbours keep theirs")
	end_test(0)
