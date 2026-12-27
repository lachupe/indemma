# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")


const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")
const FaceMeasure = preload("res://tools/face_measure.gd")
const FaceReport = preload("res://tools/face_report.gd")

var failed: bool = false
var scratch: Array[String] = []
var land_by_cell: Dictionary[Vector2i, float] = {}
var info: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func land_sample(x: int, y: int) -> float:
	return float(land_by_cell.get(Vector2i(x, y), 0.0))

static func room_xml(id: String, name: String, cell: Vector2i, terrain: String, exits: Dictionary) -> String:
	return SeedMaps.room(id, "", name, Vector3i(cell.x, cell.y, 1), terrain, exits, [["description", "A place."]])

static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	for pair: Array in [[100, 0, "FIELD", "Low Bank"], [110, 10, "FIELD", "Crag"], [120, 20, "FIELD", "Cliff"], [130, 30, "FIELD", "Under the Land"]]:
		var id: int = pair[0]
		var x: int = pair[1]
		rooms.append(room_xml(str(id), str(pair[3]) + " Foot", Vector2i(x, 0), str(pair[2]), {"south": str(id + 2)}))
		if id != 130:
			rooms.append(room_xml(str(id + 1), str(pair[3]) + " Top", Vector2i(x + 1, 0), str(pair[2]), {"south": str(id + 3)}))
			rooms.append(room_xml(str(id + 3), "Behind", Vector2i(x + 1, -1), str(pair[2]), {"north": str(id + 1)}))
		rooms.append(room_xml(str(id + 2), "Before", Vector2i(x, -1), str(pair[2]), {"north": str(id)}))
	for lone: Array in [[160, 60, "Lip"], [170, 70, "Level"]]:
		rooms.append(room_xml(str(lone[0]), str(lone[2]), Vector2i(int(lone[1]), 0), "FIELD", {"south": str(int(lone[0]) + 2)}))
		rooms.append(room_xml(str(int(lone[0]) + 2), "Before", Vector2i(int(lone[1]), -1), "FIELD", {"north": str(lone[0])}))
	rooms.append(room_xml("200", "Hip West", Vector2i(80, 0), "FIELD", {"north": "202"}))
	rooms.append(room_xml("202", "Hip Diagonal", Vector2i(80, 1), "FIELD", {"south": "200", "east": "203"}))
	rooms.append(room_xml("203", "Hip North", Vector2i(81, 1), "FIELD", {"west": "202"}))
	rooms.append(room_xml("201", "Hip Top", Vector2i(81, 0), "FIELD", {"south": "204"}))
	rooms.append(room_xml("204", "Hip Behind", Vector2i(81, -1), "FIELD", {"north": "201"}))
	rooms.append(room_xml("210", "Hollow", Vector2i(90, 0), "FIELD", {"south": "214"}))
	rooms.append(room_xml("214", "Hollow Before", Vector2i(90, -1), "FIELD", {"north": "210"}))
	rooms.append(room_xml("211", "Hollow West", Vector2i(89, 0), "FIELD", {"north": "212"}))
	rooms.append(room_xml("212", "Hollow Diagonal", Vector2i(89, 1), "FIELD", {"south": "211", "east": "213"}))
	rooms.append(room_xml("213", "Hollow North", Vector2i(90, 1), "FIELD", {"west": "212"}))
	rooms.append(room_xml("220", "Land End Foot", Vector2i(100, 0), "FIELD", {"south": "222"}))
	rooms.append(room_xml("222", "Before", Vector2i(100, -1), "FIELD", {"north": "220"}))
	rooms.append(room_xml("221", "Land End Top", Vector2i(101, 0), "FIELD", {"south": "223"}))
	rooms.append(room_xml("223", "Behind", Vector2i(101, -1), "FIELD", {"north": "221"}))
	rooms.append(room_xml("140", "Stair Foot", Vector2i(40, 0), "FIELD", {"up": "141"}))
	rooms.append(room_xml("141", "Stair Top", Vector2i(41, 0), "FIELD", {"down": "140"}))
	return SeedMaps.join(rooms)

func run() -> void:
	var xml_path: String = "user://cliff-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://cliff-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path, overlay_path + ".tmp"])
	SeedMaps.write(xml_path, made_up_map())
	check_rule()
	await check_built(xml_path, overlay_path)
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("cliff face smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_rule() -> void:
	var table: Array = [
		[{}, 1.5, ""], [{}, 2.56, ""], [{}, 2.6, "crag"], [{}, -6.0, "crag"], [{}, 9.2, "crag"], [{}, 9.3, "cliff"], [{}, -30.0, "cliff"],
		[{"ledge": true}, 12.0, ""], [{"climb": true}, 4.6, ""], [{"walled": true}, 12.0, ""], [{"kind": "tree"}, 12.0, ""],
		[{"room": "", "kind": ""}, 20.0, "cliff"],
	]
	for row: Array in table:
		check(RoomFaces.face_look(row[0], row[1]) == row[2], "face_look(%s, %.2f) is '%s': '%s'" % [row[0], row[1], row[2], RoomFaces.face_look(row[0], row[1])])
	check(is_equal_approx(RoomCliffs.relief_light(Vector3.UP), 1.0), "Level rock keeps its colour: %.3f" % RoomCliffs.relief_light(Vector3.UP))
	var lit_north_west: Vector3 = RoomWaysBuilder.lit_normal(Vector3(-0.7, 0.1, -0.7).normalized())
	var lit_south_east: Vector3 = RoomWaysBuilder.lit_normal(Vector3(0.7, 0.1, 0.7).normalized())
	check(RoomCliffs.relief_light(lit_north_west) > 1.1 and RoomCliffs.relief_light(lit_north_west) <= 1.16
		and absf(RoomCliffs.relief_light(lit_south_east) - 0.677) < 0.01,
		"A facet towards the north-west is lighter and one turned from it darker, as the land's slopes are: %.3f, %.3f" % [
			RoomCliffs.relief_light(lit_north_west), RoomCliffs.relief_light(lit_south_east)])
	check(is_equal_approx(RoomCliffs.cliff_steep(RoomCliffs.CLIFF_LEAN_ROW), 0.0) and is_equal_approx(RoomCliffs.cliff_steep(RoomCliffs.CLIFF_LEAN_STEEP), 1.0)
		and RoomCliffs.cliff_steep(0.2) == 0.0 and RoomCliffs.cliff_steep(9.0) == 1.0,
		"Land counts as steep from the row's %.2f, all of it from %.2f" % [RoomCliffs.CLIFF_LEAN_ROW, RoomCliffs.CLIFF_LEAN_STEEP])
	check(absf(RoomCliffs.lean_of(0.0) - RoomCliffs.CLIFF_LEAN_ROW) < 0.001 and RoomCliffs.lean_of(1.0) > 500.0
		and RoomCliffs.lean_of(1.0) <= RoomCliffs.CLIFF_RELIEF_LEAN and RoomCliffs.lean_of(0.5) > RoomCliffs.lean_of(0.25),
		"A facet's lean goes from the row's to its own normal with the steep land beside it: %.3f, %.2f, %.0f" % [
			RoomCliffs.lean_of(0.0), RoomCliffs.lean_of(0.5), RoomCliffs.lean_of(1.0)])
	var plumb_south_east: Vector3 = Vector3(0.7, 0.02, 0.7).normalized()
	var by_row: float = RoomCliffs.relief_light(RoomCliffs.relief_normal(plumb_south_east))
	var by_half: float = RoomCliffs.relief_light(RoomCliffs.relief_normal(plumb_south_east, RoomCliffs.lean_of(0.5)))
	var by_own: float = RoomCliffs.relief_light(RoomCliffs.relief_normal(plumb_south_east, RoomCliffs.lean_of(1.0)))
	check(by_row >= by_half and by_half >= by_own and by_row > by_own + 0.02,
		"A wall turned from the light is lighter along a row than beside a scarp, never darker than on its own normal: %.3f, %.3f, %.3f" % [by_row, by_half, by_own])
	var plain: Color = RoomCliffs.cliff_colour(0.9, lit_north_west, 1.0, -1.0)
	check(plain.is_equal_approx(Color(0.9, 0.9, 0.9)), "A low face's vertex colour is its shade alone, as it was: %s" % plain)
	var neutral: Color = NatureKit.ROCK_TONES["neutral"]
	var tone: Color = NatureKit.ROCK_TONES["cliff"]
	var at_five: Color = RoomCliffs.cliff_colour(0.9, lit_north_west, 1.0, 0.0)
	check(is_equal_approx(at_five.r * tone.r, 0.9 * neutral.r) and is_equal_approx(at_five.b * tone.b, 0.9 * neutral.b),
		"At %s high a column of a higher face is still the bank's rock, in the cliff's material: %s" % [str(RoomCliffs.CLIFF_TONE.x), at_five])
	var most: Color = RoomCliffs.cliff_colour(1.0, lit_north_west, (1.0 + RoomCliffs.CLIFF_WAVE.y) * (1.0 + RoomCliffs.CLIFF_STREAK.y), 1.0)
	check(most.r <= 1.0 and most.r > 0.97, "The lightest facet there can be stays under 1 in the vertex colour: %.3f" % most.r)
	check(tone.r > 1.0 and tone.r > tone.b, "The tone 'cliff' carries that headroom, and is the land's warmer rock: %s" % tone)
	var lights: Array[float] = []
	for along: int in range(0, 240):
		lights.append(RoomCliffs.row_light(float(along), 0.4, "h:3:0:streak"))
	check(float(lights.min()) >= (1.0 - RoomCliffs.CLIFF_WAVE.y) * (1.0 - RoomCliffs.CLIFF_STREAK.y) - 0.001
		and float(lights.max()) <= (1.0 + RoomCliffs.CLIFF_WAVE.y) * (1.0 + RoomCliffs.CLIFF_STREAK.y) + 0.001
		and float(lights.max()) - float(lights.min()) > 0.25,
		"Along a row the rock is lighter and darker on a broad wave and in streaks: %.3f to %.3f" % [lights.min(), lights.max()])
	check(is_equal_approx(RoomCliffs.row_light(37.0, 0.4, "h:3:0:streak"), lights[37]), "the same at the same place, whoever asks")
	var noise_at := Vector2(7003.5, -1108.25)
	check(is_equal_approx(ReliefMaths.cliff_noise(noise_at), ReliefMaths.edge_noise(noise_at * 0.045) * 0.35 + ReliefMaths.edge_noise(noise_at * 0.27 + Vector2(-11.0, 23.0)) * 0.40
		+ ReliefMaths.edge_noise(noise_at * 0.55 + Vector2(5.0, -17.0)) * 0.25) and is_equal_approx(ReliefMaths.cut_reach(noise_at, 0.0), ReliefMaths.edge_reach(noise_at))
		and is_equal_approx(ReliefMaths.cut_reach(noise_at, 100.0), ReliefMaths.cliff_reach(noise_at)) and is_zero_approx(ReliefMaths.toe_reach(noise_at, 0.0)),
		"At an end of its stretch the cut is the land's own reach and the toe is on the line; away from it they are the cliff's")
	var flat_cut: int = 0
	var flat_toe: int = 0
	var cut_range := Vector2(INF, -INF)
	var toe_range := Vector2(INF, -INF)
	for step: int in range(4000):
		var along := Vector2(6400.0 + step * 0.5, -872.0)
		var cut: float = ReliefMaths.cliff_reach(along)
		var toe: float = ReliefMaths.toe_reach(along, 100.0)
		cut_range = Vector2(minf(cut_range.x, cut), maxf(cut_range.y, cut))
		toe_range = Vector2(minf(toe_range.x, toe), maxf(toe_range.y, toe))
		flat_cut += 1 if cut <= 0.001 or cut >= ReliefMaths.CLIFF_WANDER - 0.001 else 0
		flat_toe += 1 if toe <= ReliefMaths.CLIFF_TOE.x + 0.001 or toe >= ReliefMaths.CLIFF_TOE.y - 0.001 else 0
	check(cut_range.x >= 0.0 and cut_range.y <= ReliefMaths.CLIFF_WANDER and cut_range.y - cut_range.x > 3.0 and flat_cut < 200,
		"Along 2000 units the cut wanders from %.2f to %.2f and lies at its least or most at %d of 4000 points" % [cut_range.x, cut_range.y, flat_cut])
	check(toe_range.x >= ReliefMaths.CLIFF_TOE.x and toe_range.y <= ReliefMaths.CLIFF_TOE.y and toe_range.y - toe_range.x > 2.4 and flat_toe < 200,
		"and the toe from %.2f to %.2f out, at its least or most at %d" % [toe_range.x, toe_range.y, flat_toe])

static func points_of(face: MeshInstance3D) -> PackedStringArray:
	var arrays: Array = face.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var found: PackedStringArray = []
	for i: int in range(vertices.size()):
		var at: Vector3 = face.global_transform * vertices[i]
		found.append("%.2f %.2f %.2f %.3f" % [at.x + 0.0031, at.y + 0.0031, at.z + 0.0031, colours[i].r])
	found.sort()
	return found

static func in_pair(face: MeshInstance3D, line_x: float, floor_y: float, middle_z: float) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for vertex: Vector3 in face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		var at: Vector3 = face.global_transform * vertex
		found.append(Vector3(at.x - line_x, at.y - floor_y, at.z - middle_z))
	return found

static func in_world(face: MeshInstance3D) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for vertex: Vector3 in face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		found.append(face.global_transform * vertex)
	return found

static func rocks_of(window: MapWindow) -> Array:
	var found: Array = []
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		var holders: Array[Node] = []
		for side: int in range(mini(4, view.wall_groups.size())):
			for child: Node in RoomGroundFrame.ground_pieces(view, side):
				if str(child.name).begins_with("Face"):
					holders.append(child)
		for child: Node in RoomGroundFrame.ground_node(view).get_children():
			if str(child.name).begins_with("CornerLip"):
				holders.append(child)
		for holder: Node in holders:
			var rock: MeshInstance3D = holder.get_node_or_null("Rock") as MeshInstance3D
			if rock == null or rock.mesh == null or rock.mesh.get_surface_count() == 0 or rock.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null:
				continue
			var line: PackedVector3Array = holder.get_meta("face_line", PackedVector3Array())
			var middle: Vector3 = view.global_transform * line[8] if line.size() == 17 else rock.global_position
			found.append([holder, rock, "%s:%d:%d" % [holder.name, roundi(middle.x * 10.0), roundi(middle.z * 10.0)] if line.size() == 17 else "%s:%s" % [id, holder.name]])
	return found

static func face_of(view: MapRoomView, side: int) -> MeshInstance3D:
	return RoomGroundFrame.side_ground(view, side, "Face/Rock") as MeshInstance3D

static func faces_on(view: MapRoomView, side: int) -> int:
	var found: int = 0
	for child: Node in RoomGroundFrame.ground_pieces(view, side):
		if child.name == "Face":
			found += 1
	return found

func check_built(xml_path: String, overlay_path: String) -> void:
	land_by_cell = {Vector2i(21, 0): 30.0, Vector2i(21, -1): 30.0, Vector2i(31, 0): 40.0, Vector2i(31, 1): 80.0,
		Vector2i(59, 0): 40.0, Vector2i(61, 0): 6.0,
		Vector2i(81, 0): 20.0, Vector2i(81, -1): 20.0, Vector2i(89, 0): 20.0, Vector2i(89, 1): 20.0, Vector2i(90, 1): 20.0,
		Vector2i(101, 0): 30.0, Vector2i(101, -1): 30.0, Vector2i(100, 1): 1.0, Vector2i(101, 1): 30.0}
	var written: Dictionary = OverlaySchema.empty()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(written)) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(overlay_path), map), "The overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	BakedFixture.land(map.layout, land_sample)
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	var windows: Array[MapWindow] = []
	var views: Dictionary[String, MapRoomView] = {}
	for first: String in ["100", "110", "120", "130", "140", "160", "170"]:
		var window := MapWindow.new()
		window.radius = 2
		window.free_unowned = false
		root.add_child(window)
		check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
		window.configure(map, overlay, first)
		window.build_all_pending()
		window.update_boundaries()
		windows.append(window)
		for id: String in window.views:
			views[first + ":" + id] = window.views[id]
	await process_frame
	var depth: Dictionary = {}
	var triangles: Dictionary = {}
	for pair: Array in [["120", "121", 30.0, "cliff"]]:
		var low: MapRoomView = views[str(pair[0]) + ":" + str(pair[0])]
		var high: MapRoomView = views[str(pair[0]) + ":" + str(pair[1])]
		var height: float = pair[2]
		var name: String = pair[3]
		check(faces_on(low, 2) == 1 and faces_on(high, 0) == 1, "The %s: both rooms build one face: %d %d" % [name, faces_on(low, 2), faces_on(high, 0)])
		var face: MeshInstance3D = face_of(low, 2)
		var twin: MeshInstance3D = face_of(high, 0)
		if face == null or twin == null:
			check(false, "The %s has a face from both rooms" % name)
			continue
		check(is_equal_approx(high.global_position.y - low.global_position.y, height), "The %s's top stands %.1f over its foot: %.2f" % [name, height, high.global_position.y - low.global_position.y])
		check(str(face.get_parent().get_meta("face_look", "")) == name and str(twin.get_parent().get_meta("face_look", "")) == name,
			"It is a %s from both rooms: '%s' '%s'" % [name, face.get_parent().get_meta("face_look", ""), twin.get_parent().get_meta("face_look", "")])
		check(is_equal_approx(absf(float(face.get_parent().get_meta("face_rise", 0.0))), height) and face.get_parent().get_child_count() == 1,
			"in a holder called Face that says its rise and holds one mesh: %d" % face.get_parent().get_child_count())
		check(face.material_override == low.face_material(false, true) and face.material_override != low.face_material()
			and face.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"in the face's rock in the land's tone (round 8: it is over %s high), casting no shadow" % str(RoomCliffs.CLIFF_TONE.x))
		var ours: PackedStringArray = points_of(face)
		var theirs: PackedStringArray = points_of(twin)
		check(ours.size() > 0 and ours == theirs, "Both rooms build the same %s, point for point and shade for shade: %d and %d points" % [name, ours.size(), theirs.size()])
		if ours != theirs:
			var only_ours: Array = []
			var only_theirs: Array = []
			for text: String in ours:
				if not text in theirs:
					only_ours.append(text)
			for text: String in theirs:
				if not text in ours:
					only_theirs.append(text)
			print("  the two copies differ in %d and %d points: %s | %s" % [only_ours.size(), only_theirs.size(), only_ours.slice(0, 12), only_theirs.slice(0, 12)])
		triangles[name] = ours.size() / 3
		check(ours.size() / 3 <= 800, "in at most 800 triangles, its ribs with it: %d" % (ours.size() / 3))
		var flattest: float = 1.0
		for normal: Vector3 in face.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array:
			flattest = minf(flattest, normal.y)
		check(flattest > 0.76, "Its facets are lit by normals leaning 40 degrees at the most: %.3f" % flattest)
		var shades: Dictionary = {}
		for colour: Color in face.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
			shades[colour.to_html(false)] = true
		check(shades.size() > 12, "in many shades: %d" % shades.size())
		var points: PackedVector3Array = in_pair(face, low.global_position.x + 8.0, low.global_position.y, low.global_position.z)
		var rib_spans: PackedInt32Array = face.get_parent().get_meta("face_rib_triangles", PackedInt32Array())
		var own_sheet: PackedVector3Array = []
		var past_end: float = 0.0
		for i: int in range(points.size()):
			var of_rib: bool = false
			for k: int in range(0, rib_spans.size() - 1, 2):
				of_rib = of_rib or (i / 3 >= rib_spans[k] and i / 3 < rib_spans[k] + rib_spans[k + 1])
			if of_rib:
				past_end = maxf(past_end, -8.0 - points[i].z)
			else:
				own_sheet.append(points[i])
		points = own_sheet
		var out: float = 0.0
		var behind: float = 0.0
		var top: float = -INF
		var bottom: float = INF
		var at_ends: float = 0.0
		var at_joint: float = 0.0
		for point: Vector3 in points:
			out = maxf(out, -point.x)
			behind = maxf(behind, point.x)
			top = maxf(top, point.y)
			bottom = minf(bottom, point.y)
			if point.z < -7.99:
				at_ends = maxf(at_ends, -point.x)
				check(point.x < 0.45, "and behind that end only the shelf under the floor's edge: %.2f" % point.x)
			if point.z > 7.99:
				at_joint = maxf(at_joint, -point.x)
		depth[name] = out
		check(out > 0.8 and out <= ReliefMaths.CLIFF_TOE.y + 0.01, "Its foot stands out towards the lower room, no further than people stand: %.2f" % out)
		var area: float = 0.0
		var on_plane: float = 0.0
		for i: int in range(0, points.size() - 2, 3):
			var size_of: float = (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).length() * 0.5
			area += size_of
			if absf(points[i].x) <= FaceReport.PLANE_NEAR and absf(points[i + 1].x) <= FaceReport.PLANE_NEAR and absf(points[i + 2].x) <= FaceReport.PLANE_NEAR:
				on_plane += size_of
		check(area > 0.0 and on_plane / area < FaceReport.PLANE_SHARE, "It leans from its top out to its foot: %.0f %% of its area lies within %.1f of the cell's plane" % [100.0 * on_plane / maxf(area, 0.001), FaceReport.PLANE_NEAR])
		check(FaceMeasure.fans(in_world(face)) == 0, "No triangle of it is a fan: %d" % FaceMeasure.fans(in_world(face)))
		var cover: Dictionary = {}
		var own_group: String = ""
		for rock: Array in rocks_of(windows[1 if name == "crag" else 2]):
			FaceMeasure.add_cover(cover, str(rock[2]), in_world(rock[1]))
			if rock[1] == face:
				own_group = str(rock[2])
		var ribs := PackedVector3Array()
		for rib: Vector3 in face.get_parent().get_meta("face_ribs", PackedVector3Array()) as PackedVector3Array:
			ribs.append(low.global_transform * rib)
		var open: float = FaceMeasure.unmet(cover, own_group, FaceMeasure.end_edges(in_world(face)), ribs)
		check(not own_group.is_empty() and open <= FaceMeasure.OPEN_LEAST, "Its sheet of rock ends against other rock or its own rib: %.2f of steep edges unmet" % open)
		check(top > height + 0.05 and top <= height + RoomCliffs.CLIFF_CREST.z + 0.01, "and over the rim, %.1f at the most: %.2f" % [RoomCliffs.CLIFF_CREST.z, top - height])
		check(bottom < -0.2 and bottom > -0.6, "Its scree goes a little into the lower ground: %.2f" % bottom)
		check(at_ends < 0.01, "Nothing of its sheet stands out at the end no face follows: %.3f" % at_ends)
		var end_ribs: int = 0
		for rib: Vector3 in face.get_parent().get_meta("face_ribs", PackedVector3Array()) as PackedVector3Array:
			if rib.z < -7.9:
				end_ribs += 1
		check(end_ribs == 1 and past_end > 0.5 and past_end < RoomCliffs.CLIFF_RIB.y * 1.3, "A rib of rock stands round that end: %d, %.2f past the corner" % [end_ribs, past_end])
		check(at_joint > 0.5, "Where the row of faces runs on, the face stands out to its end: %.2f" % at_joint)
		var south_low: MapRoomView = views[str(pair[0]) + ":" + str(int(pair[0]) + 2)]
		var next: MeshInstance3D = face_of(south_low, 2)
		check(next != null, "The pair south of the %s has its face" % name)
		if next != null:
			var ours_at: PackedVector2Array = []
			var theirs_at: PackedVector2Array = []
			for point: Vector3 in points:
				if point.z > 7.99:
					ours_at.append(Vector2(-point.x, point.y))
			var next_points: PackedVector3Array = in_pair(next, low.global_position.x + 8.0, low.global_position.y, low.global_position.z)
			for point: Vector3 in next_points:
				if absf(point.z - 8.0) < 0.01:
					theirs_at.append(Vector2(-point.x, point.y))
			var apart: float = 0.0
			for theirs_point: Vector2 in theirs_at:
				var nearest: float = INF
				for a: Vector2 in ours_at:
					for b: Vector2 in ours_at:
						nearest = minf(nearest, (theirs_point - Geometry2D.get_closest_point_to_segment(theirs_point, a, b)).length())
				apart = maxf(apart, nearest)
			check(ours_at.size() >= 6 and theirs_at.size() >= 6 and apart < 0.05,
				"At the joint the next face's end lies on this one's: %d and %d points, %.3f apart at the most" % [ours_at.size(), theirs_at.size(), apart])
			var crests: Dictionary = {}
			var reaches: Dictionary = {}
			for sheet: PackedVector3Array in [points, next_points]:
				for point: Vector3 in sheet:
					var at: int = roundi(point.z)
					crests[at] = maxf(float(crests.get(at, -INF)), point.y - height)
					reaches[at] = maxf(float(reaches.get(at, 0.0)), -point.x)
			var crest_range := Vector2(INF, -INF)
			var reach_range := Vector2(INF, -INF)
			for at: int in crests:
				if at > -7 and at < 23:
					crest_range = Vector2(minf(crest_range.x, crests[at]), maxf(crest_range.y, crests[at]))
					reach_range = Vector2(minf(reach_range.x, reaches[at]), maxf(reach_range.y, reaches[at]))
			check(crests.size() >= 30 and crest_range.y - crest_range.x > (0.25 if name == "cliff" else 0.02) and reach_range.y - reach_range.x > 0.3 and reach_range.x > 0.3,
				"Along the row the crest and the foot are no ruled lines: the crest %.2f to %.2f over the rim, the foot %.2f to %.2f out, at %d places" % [
					crest_range.x, crest_range.y, reach_range.x, reach_range.y, crests.size()])
			var step_most: float = 0.0
			var at_joint_step: float = absf(float(crests.get(7, 0.0)) - float(crests.get(9, 0.0)))
			for at: int in crests:
				if at > -6 and at < 22 and crests.has(at + 1):
					step_most = maxf(step_most, absf(float(crests[at]) - float(crests[at + 1])))
			check(at_joint_step < 0.5 and step_most < 0.8, "The crest runs through the joint without a step: %.2f across it, %.2f the largest from one unit to the next" % [at_joint_step, step_most])
	for window: MapWindow in windows:
		window.queue_free()
	await process_frame
