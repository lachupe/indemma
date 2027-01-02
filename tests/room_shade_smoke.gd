# tier: fast own
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const TOWARDS_SUN: Vector3 = Vector3(0.3, 1.0, 0.2)

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func joined(id: String, terrain: String, position: Array, exits: Dictionary, sundeath: String = "NO_SUNDEATH") -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A quiet room."]}, "exits": {}}
	if sundeath != "":
		entry["fields"]["sundeath"] = [sundeath]
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [exits[direction]], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func casters_over(view: MapRoomView, catalogue: MapCatalogue) -> int:
	return casters_from(view, catalogue, view.global_transform * Vector3(0.0, 0.1, 0.0))

func casters_from(view: MapRoomView, catalogue: MapCatalogue, from: Vector3) -> int:
	var way: Vector3 = TOWARDS_SUN.normalized()
	var top: float = RoomCeiling.edge_of(view, catalogue) + view.global_position.y
	var found: int = 0
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.mesh == null or not piece.is_visible_in_tree() or piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var faces: PackedVector3Array = piece.mesh.get_faces()
		var to_world: Transform3D = piece.global_transform
		for at: int in range(0, faces.size() - 2, 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, way, to_world * faces[at], to_world * faces[at + 1], to_world * faces[at + 2])
			if hit != null and (hit as Vector3).y >= top - 0.5:
				found += 1
				break
	return found

func check_rooms(window: MapWindow, when: String) -> void:
	for id: String in ["10", "11"]:
		var view: MapRoomView = window.views[id]
		check(view.sky == BakedRooms.ROOFED, "Room %s is roofed (%s)" % [id, when])
		check(casters_over(view, window.catalogue) > 0, "The sun is kept off the floor of roofed room %s (%s)" % [id, when])
	check(casters_over(window.views["20"], window.catalogue) == 0, "and not off the floor of the room under the open sky (%s)" % when)

func check_under_ceiling(window: MapWindow) -> void:
	var looked: int = 0
	var lit: Array[String] = []
	for id: String in ["10", "11", "12"]:
		var view: MapRoomView = window.views[id]
		var sheet := view.get_node_or_null(MapRoomView.SHADE) as MeshInstance3D
		if sheet == null or view.ceiling == null or view.ceiling.mesh == null:
			continue
		var faces: PackedVector3Array = view.ceiling.global_transform * view.ceiling.mesh.get_faces()
		for x: float in [-3.0, 0.0, 3.0]:
			for z: float in [-3.0, 0.0, 3.0]:
				var foot: Vector3 = view.global_transform * Vector3(x, 0.1, z)
				var under: float = INF
				for at: int in range(0, faces.size() - 2, 3):
					var hit: Variant = Geometry3D.ray_intersects_triangle(foot, Vector3.UP, faces[at], faces[at + 1], faces[at + 2])
					if hit is Vector3:
						under = minf(under, (hit as Vector3).y)
				if under == INF or under < sheet.global_position.y + 0.1:
					continue
				looked += 1
				if casters_from(view, window.catalogue, Vector3(foot.x, (sheet.global_position.y + under) * 0.5, foot.z)) == 0:
					lit.append("%s at %.0f, %.0f" % [id, x, z])
	check(looked > 0, "A ceiling rises over its room's shade somewhere: %d points" % looked)
	check(lit.is_empty(), "No sun falls between the shade and the ceiling over it: %d points, %s" % [lit.size(), lit.slice(0, 6)])

func check_footprint(window: MapWindow) -> void:
	for id: String in ["10", "11"]:
		var view: MapRoomView = window.views[id]
		var sheet := view.get_node_or_null(MapRoomView.SHADE) as MeshInstance3D
		check(sheet != null, "Room %s has its shade" % id)
		if sheet == null:
			continue
		var cell: Rect2 = window.catalogue.layout.rect_of(id)
		var bounds := Rect2(view.position.x - cell.size.x * Grid.SIZE * 0.5, view.position.z - cell.size.y * Grid.SIZE * 0.5,
			cell.size.x * Grid.SIZE, cell.size.y * Grid.SIZE).grow(0.05)
		var drawn: AABB = view.transform * sheet.transform * sheet.mesh.get_aabb()
		check(bounds.encloses(Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)),
			"The shade of room %s lies within its own rectangle: %s in %s" % [id, drawn, bounds])
		check(absf(drawn.size.x - cell.size.x * Grid.SIZE) < 0.1 and absf(drawn.size.z - cell.size.y * Grid.SIZE) < 0.1,
			"and covers it, no more and no less: %s" % drawn.size)
	var first := window.views["10"].get_node_or_null(MapRoomView.SHADE) as MeshInstance3D
	var second := window.views["11"].get_node_or_null(MapRoomView.SHADE) as MeshInstance3D
	check(first != null and second != null and first.mesh == second.mesh, "Two rooms share one shade mesh")
	check(window.views["20"].get_node_or_null(MapRoomView.SHADE) == null, "The room under the open sky has none")
	check(window.views["12"].get_node_or_null(MapRoomView.SHADE) != null, "The roofed room with no sun flag and a whole roof has its shade")
	check(BakedRooms.roof_state(window.catalogue, "12") == BakedRooms.WHOLE, "its roof is baked whole")
	check(BakedRooms.roof_state(window.catalogue, "13") == "half", "The half-roofed room has its roof baked half")
	check(window.views["13"].get_node_or_null(MapRoomView.SHADE) == null, "and, with no sun flag, no shade")
	check(window.views["14"].get_node_or_null(MapRoomView.SHADE) != null, "A half-roofed room with the sun flag keeps its shade")
	check(BakedRooms.roof_state(window.catalogue, "15") == "", "A room whose hand row says its roof is unknown has none baked")
	check(window.views["15"].get_node_or_null(MapRoomView.SHADE) == null, "and, with no sun flag, no shade")

func check_rule() -> void:
	check(MapRoomView.takes_shade("NO_SUNDEATH", ""), "no sun flag needed with the flag: unknown roof")
	check(MapRoomView.takes_shade("NO_SUNDEATH", "half"), "the flag shades a half roof")
	check(MapRoomView.takes_shade("", "whole"), "a whole roof shades without the flag")
	check(not MapRoomView.takes_shade("", "half"), "a half roof without the flag is not shaded")
	check(not MapRoomView.takes_shade("", "holed"), "a holed roof without the flag is not shaded")
	check(not MapRoomView.takes_shade("", "gone"), "a gone roof without the flag is not shaded")
	check(not MapRoomView.takes_shade("", ""), "an unknown roof without the flag is not shaded")
	check(not MapRoomView.takes_shade("SUNDEATH", ""), "the other flag does not shade")

func check_open_roof(map: MapCatalogue) -> void:
	var held: Variant = map.derived_get(BuildingIndex.PLANS, &"current")
	var plan := {"whole": true, "small": true, "clear_ceiling": true, "body": [3.0, 2.0, 2.5, 3.5], "wall_top": 2.0}
	map.derived_set(BuildingIndex.PLANS, &"current", {"finishes": {"10": {"plan": plan}, "11": {"plan": plan}}})
	map.layout.rects.sizes["10"] = Vector2(0.5, 0.5)
	check(WholeHouse.metres_per_unit(map, "10").x < 0.9, "a unit of the half-scale room is less than a metre: %s" % WholeHouse.metres_per_unit(map, "10"))
	for id: String in ["10", "11"]:
		var metres := WholeHouse.metres_per_unit(map, id)
		var shade := WholeHouse.shade_over(map, id)
		var covered := Rect2(Vector2(shade.position.x, shade.position.z) * metres, Vector2(shade.size.x, shade.size.z) * metres)
		check(covered.is_equal_approx(Rect2(-2.5, -2.0, 4.0, 5.0)), "the shade under the open roof of room %s ends at its walls, in metres: %s" % [id, covered])
	map.layout.rects.sizes.erase("10")
	map.derived_set(BuildingIndex.PLANS, &"current", held)

func run() -> void:
	var map := MapCatalogue.new()
	map.index_room(joined("10", "INDOORS", [0, 0, 0], {"east": "11", "north": "13"}))
	map.index_room(joined("11", "INDOORS", [1, 0, 0], {"west": "10", "east": "20", "north": "12"}))
	map.index_room(joined("12", "INDOORS", [1, 1, 0], {"south": "11"}, ""))
	map.index_room(joined("13", "INDOORS", [0, 1, 0], {"south": "10", "north": "14"}, ""))
	map.index_room(joined("14", "INDOORS", [0, 2, 0], {"south": "13", "east": "15"}))
	map.index_room(joined("15", "INDOORS", [1, 2, 0], {"west": "14"}, ""))
	map.index_room(joined("20", "FIELD", [2, 0, 0], {"west": "11"}, "SUNDEATH"))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {"10": {"scale": 0.5}})
	var overlay := MapOverlay.new()
	overlay.set_room_entry("20", {"vegetation": 0.0})
	overlay.set_room_entry("13", {"roof_state": "half"})
	overlay.set_room_entry("14", {"roof_state": "half"})
	overlay.set_room_entry("15", {"roof_state": "unknown"})
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.radius = 30
	window.configure(map, overlay, "10")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.build_all_pending()
	window.update_boundaries()
	check(window.views.has("10") and window.views.has("11") and window.views.has("12") and window.views.has("13") and window.views.has("14") and window.views.has("15") and window.views.has("20"), "The window built the rooms: %s" % [window.views.keys()])
	if not (window.views.has("10") and window.views.has("11") and window.views.has("12") and window.views.has("13") and window.views.has("14") and window.views.has("15") and window.views.has("20")):
		end_test(1)
		return
	check_rule()
	check_footprint(window)
	window.roofing.set_ceilings(false)
	var camera := Camera3D.new()
	window.add_child(camera)
	window.roofing.update_roofs(camera, window.views["10"].global_position)
	check_rooms(window, "map camera, body inside")
	window.roofing.set_ceilings(true)
	window.roofing.update_roofs(camera, window.views["10"].global_position)
	check_rooms(window, "first person, body inside")
	check_under_ceiling(window)
	window.queue_free()
	await process_frame
	check_open_roof(map)
	if failed:
		end_test(1)
		return
	print("PASS: the floor of every roofed room is shaded from the sun, and the open sky's is not")
	end_test(0)
