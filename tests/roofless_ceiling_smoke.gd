# tier: fast own
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const BrokenVault = preload("res://src/runtime/rooms/broken_vault.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func joined(id: String, position: Array, exits: Dictionary) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": ["INDOORS"], "description": ["A quiet room."], "sundeath": ["NO_SUNDEATH"]}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [exits[direction]], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func check_tower_tops(window: MapWindow) -> void:
	for id: String in ["11450", "14035", "20"]:
		var open: bool = id != "20"
		check(window.views[id].ceiled and drawn_over(window, id) != open, "Room %s, a roofed room, has a ceiling unless the tower table opens it: open %s" % [id, open])
		check((window.views[id].get_node_or_null(MapRoomView.SHADE) == null) == open, "Room %s, with no sun flag, has a shade only under a roof: open %s" % [id, open])
		var light: MapLighting.Daylight = MapLighting.own_daylight(BakedRooms.ROOFED, window.catalogue, window.overlay, id, Callable())
		check((light == MapLighting.Daylight.FULL) == open, "Room %s has full daylight only where it is open to the sky: %s" % [id, light])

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
		check(window.views[id].ceiling.get_meta("ceiling_kind") == RoomCeiling.VAULT, "Room %s has a stone ceiling" % id)
	var stone_holed: float = open_share(window.views["15"], middle)
	check(stone_holed > 0.02 and stone_holed < 0.35, "A holed stone ceiling is open where stones fell and still a ceiling: %.3f" % stone_holed)
	var stone_shares: Array[float] = []
	for half: Rect2 in halves:
		stone_shares.append(open_share(window.views["14"], half))
	check(stone_shares.max() > 0.7 and stone_shares.min() < 0.05, "A stone ceiling half gone is open over one half and whole over the other: %s" % [stone_shares])
	for id: String in ["14", "15"]:
		var plan: Dictionary = window.views[id].ceiling.get_meta("ceiling_plan")
		for domed: bool in [false, true]:
			var form: Dictionary = plan.duplicate()
			form["domed"] = domed
			var faces: PackedVector3Array = RoomCeiling.mesh_for(form).get_faces()
			var breaks: int = break_places(faces)
			check(breaks > RoomCeiling.COURSES, "Room %s, domed %s: the break shows the thickness of the stone at more places than rows of the vault have ends: %d" % [id, domed, breaks])
			var hung: Array[Vector2] = hung_points(faces, form)
			check(hung.is_empty(), "Room %s, domed %s: no stone is left hanging or standing alone under the open sky, anywhere in the room: %d, %s" % [id, domed, hung.size(), loose_columns(hung)])
	for id: String in ["14", "15"]:
		var plan: Dictionary = window.views[id].ceiling.get_meta("ceiling_plan")
		var torn: int = torn_points(RoomCeiling.mesh_for(plan).get_faces(), plan)
		check(torn == 0, "Room %s: what did not break is one closed skin at the vault's height, with no row missing and no slit: %d" % [id, torn])
	check_toothed(RoomCeiling.broken_gaps(window.views["14"].ceiling.get_meta("ceiling_plan")))
	var heap: MeshInstance3D = window.views["14"].ceiling.get_node_or_null("FallenStones")
	check(heap != null, "Fallen stones lie under a stone ceiling half gone")
	if heap != null:
		var near: int = 0
		for point: Vector3 in heap.mesh.get_faces():
			near += int(maxf(absf(point.x), absf(point.z)) < 2.0)
		check(near == 0, "The fallen stones lie away from where people stand: %d" % near)
		check(heap.mesh.get_aabb().end.y > 0.4, "The fallen stones are heaped high enough to be seen: %.2f" % heap.mesh.get_aabb().end.y)
	for id: String in ["11", "12", "13"]:
		check(window.views[id].ceiling.get_node_or_null("FallenStones") == null, "Room %s, timber, has no fallen stones" % id)

	var named: Array[String] = ["west", "east", "north", "south"]
	for side: int in range(named.size()):
		var view: MapRoomView = window.views[str(16 + side)]
		var gone: float = open_share(view, halves[side])
		var kept: float = open_share(view, halves[side ^ 1])
		check(gone > 0.7 and kept < 0.05, "A timber roof half gone on its %s side is open there and roofed opposite: %.3f %.3f" % [named[side], gone, kept])

func check_toothed(gone: Array[PackedVector2Array]) -> void:
	var line := PackedVector2Array()
	var tallest: float = 0.0
	for gap: PackedVector2Array in gone:
		var open_end: bool = gap[1].x > Grid.SIZE / 2.0 - 0.01
		line.append(gap[0 if open_end else 1])
		line.append(gap[3 if open_end else 2])
		tallest = maxf(tallest, gap[3].y - gap[0].y)
	var turns: int = 0
	var longest: float = 0.0
	var way: float = 0.0
	for i: int in range(1, line.size()):
		var step: float = line[i].x - line[i - 1].x
		longest = maxf(longest, absf(step))
		if absf(step) > 0.05:
			turns += int(way * step < 0.0)
			way = step
	check(line.size() == 2 * BrokenVault.ROWS, "Every half row of a half fallen stone ceiling ends once: %d of %d" % [line.size() / 2, BrokenVault.ROWS])
	check(tallest <= BrokenVault.STONE.y, "No stone end of the break is taller than a stone: %.2f m" % tallest)
	check(turns > BrokenVault.COURSES / 2, "The break turns back and forth stone by stone, which rows cut along a curve never do: %d turns" % turns)
	check(longest <= 2.0 * BrokenVault.STONE.y, "No step of the break is a slab longer than two stones: %.2f m" % longest)

func break_places(faces: PackedVector3Array) -> int:
	var places: Dictionary[int, bool] = {}
	for t: int in range(0, faces.size(), 3):
		var normal: Vector3 = (faces[t + 1] - faces[t]).cross(faces[t + 2] - faces[t]).normalized()
		var centre: Vector3 = (faces[t] + faces[t + 1] + faces[t + 2]) / 3.0
		var tall: float = maxf(faces[t].y, maxf(faces[t + 1].y, faces[t + 2].y)) - minf(faces[t].y, minf(faces[t + 1].y, faces[t + 2].y))
		if absf(normal.x) > 0.5 and absf(normal.y) < 0.1 and tall > 0.4 and absf(centre.x) < 7.5 and absf(centre.z) < 7.5:
			places[roundi(centre.x * 10.0)] = true
	return places.size()

func hung_points(faces: PackedVector3Array, plan: Dictionary) -> Array[Vector2]:
	var covered: Dictionary[Vector2i, bool] = {}
	var under: Dictionary[Vector2i, bool] = {}
	var start := Vector2(-Grid.SIZE / 2.0 + 0.113, -Grid.SIZE / 2.0 + 0.117)
	var step: float = 0.2
	var count: int = floori((Grid.SIZE - 0.2) / step) + 1
	for t: int in range(0, faces.size(), 3):
		var a := Vector2(faces[t].x, faces[t].z)
		var b := Vector2(faces[t + 1].x, faces[t + 1].z)
		var c := Vector2(faces[t + 2].x, faces[t + 2].z)
		var area: float = (b - a).cross(c - a)
		if absf(area) < 0.000001:
			continue
		var low: Vector2 = (a.min(b).min(c) - start) / step
		var high: Vector2 = (a.max(b).max(c) - start) / step
		for i: int in range(maxi(ceili(low.x), 0), mini(floori(high.x), count - 1) + 1):
			for j: int in range(maxi(ceili(low.y), 0), mini(floori(high.y), count - 1) + 1):
				var at: Vector2 = start + Vector2(i, j) * step
				if not Geometry2D.point_is_inside_triangle(at, a, b, c):
					continue
				var v: float = (at - a).cross(c - a) / area
				var w: float = (b - a).cross(at - a) / area
				var y: float = faces[t].y * (1.0 - v - w) + faces[t + 1].y * v + faces[t + 2].y * w
				var roof: float = RoomCeiling.dome_height(plan, at.x, at.y) if bool(plan["domed"]) else RoomCeiling.course_height(plan, at.y)
				if absf(y - roof) < 0.12:
					covered[Vector2i(i, j)] = true
				if y < roof - 0.15:
					under[Vector2i(i, j)] = true
	var hung: Array[Vector2] = []
	for point: Vector2i in under:
		if not covered.has(point):
			hung.append(start + Vector2(point) * step)
	return hung

func loose_columns(hung: Array[Vector2]) -> Dictionary:
	var columns: Dictionary[int, Vector2] = {}
	for point: Vector2 in hung:
		var key: int = roundi(point.x)
		var span: Vector2 = columns.get(key, Vector2(point.y, point.y))
		columns[key] = Vector2(minf(span.x, point.y), maxf(span.y, point.y))
	return columns

func torn_points(faces: PackedVector3Array, plan: Dictionary) -> int:
	var gone: Array[PackedVector2Array] = RoomCeiling.broken_gaps(plan)
	var shaft: Rect2 = plan["hole"]
	var count: int = 0
	for i: int in range(52):
		for j: int in range(52):
			var at := Vector2(-7.8 + 0.3 * i + 0.013, -7.8 + 0.3 * j + 0.017)
			if shaft.grow(0.05).has_point(at) or not BrokenVault.standing(gone, at, 0.05):
				continue
			var roof: float = RoomCeiling.course_height(plan, at.y)
			var flush: bool = false
			var raised: bool = false
			for t: int in range(0, faces.size(), 3):
				var a := Vector2(faces[t].x, faces[t].z)
				var b := Vector2(faces[t + 1].x, faces[t + 1].z)
				var c := Vector2(faces[t + 2].x, faces[t + 2].z)
				var area: float = (b - a).cross(c - a)
				if absf(area) < 0.000001 or not Geometry2D.point_is_inside_triangle(at, a, b, c):
					continue
				var v: float = (at - a).cross(c - a) / area
				var w: float = (b - a).cross(at - a) / area
				var y: float = faces[t].y * (1.0 - v - w) + faces[t + 1].y * v + faces[t + 2].y * w
				flush = flush or absf(y - roof) < 0.005
				raised = raised or (y > roof + 0.005 and y < roof + 0.2)
			count += int(raised or not flush)
	return count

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
	map.index_room(joined("19", [9, 0, 0], {"west": "18", "east": "11450"}))
	for top: Array in [["11450", 10, {"west": "19", "east": "14035"}], ["14035", 11, {"west": "11450", "east": "20"}], ["20", 12, {"west": "14035"}]]:
		var entry: Dictionary = joined(top[0], [top[1], 0, 0], top[2])
		entry["fields"].erase("sundeath")
		map.index_room(entry)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var overlay := MapOverlay.new()
	overlay.set_room_entry("10", {"roof_state": "gone"})
	overlay.set_room_entry("12", {"roof_state": "holed"})
	overlay.set_room_entry("13", {"roof_state": "half"})
	overlay.set_room_entry("14", {"roof_state": "half", "materials": {"roof": "stone", "how": {"roof": "named"}}})
	overlay.set_room_entry("15", {"roof_state": "holed", "materials": {"roof": "stone", "how": {"roof": "named"}}})
	for id: String in ["11450", "20"]:
		overlay.set_room_entry(id, {"roof_state": "whole"})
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
	for id: String in ["10", "11", "12", "13", "14", "15", "16", "17", "18", "19", "11450", "14035", "20"]:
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
		check_tower_tops(window)
		window.roofing.set_ceilings(false)
		window.roofing.set_ceilings(true)
	check_parts_left_out(window)
	check(RoomCeiling.base_kind(window.catalogue, window.overlay, "10") == "", "A roof that is gone is no ceiling of any kind")
	window.queue_free()
	await process_frame
	if failed:
		end_test(1)
		return
	print("PASS: a roof that is gone is no ceiling, a holed or half timber roof leaves its parts out and a stone one breaks stone by stone")
	end_test(0)
