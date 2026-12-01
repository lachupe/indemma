# tier: fast
extends "res://tests/test_support.gd"

# The cliff look (docs/current/map-knowledge.md, "The relief reading"; RoomFaces.face_look(), build_cliff()): a face between two rooms
# side by side that no way joins, or between a room and the land of an empty cell, is a cliff of faceted rock and not
# a flat slab, from a bank's height up.
#
#   ./run.sh --headless --script tests/cliff_face_smoke.gd
#
# STEP 2b (height field): the world's storey 0 is the grid's, so the cliff SIDES, the land/lip/hip/shoulder rounds and the
# low faces and crags of hand-raised rooms are gone from this test (cut where they stood, each with a comment); what is left
# is the rule (check_rule()) and the cliff's faces between two rooms of storey 1 the land puts 30 apart.
#
# On a made-up map, with made-up land under some of it:
#
# - the rule (face_look()): a slab up to 2.56, a "crag" to two storeys, a "cliff" over that; never where a ledge or
#   another way climbs the face, in a built wall, or under a tree's platform;
# - a low face (a room raised 1.5) is the slab it was; a face a way up climbs is too;
# - a crag (a room raised 6) and a cliff (the land 30 apart): one mesh in the face's rock, the same from both rooms
#   point for point and shade for shade, lit by leaning normals, in many shades; its foot out towards the lower room
#   and no further than people stand, its rim on the line, nothing out at the end no face follows, a crest over the
#   rim;
# - the cliff is broken: more of it stands out than a crag's foot, in more rows;
# - a face against the land of an empty cell that stands higher is a cliff without a crest;
# - round 5: a face follows the ground along its edge at foot and top -- against land that rises along the side its
#   rim is the land's own height at every point of the line it stands on, which is the line the room's floor gives way
#   to the land along (inside the room's cell), and its foot the room's ground; a side with no face by the cell's
#   height whose floor stands apart from the land along that line gets a lip of rock ("FaceLip"), a side whose floor
#   meets the land none; face_to_land() and face_side_cut() read the land's stretches as the floor's shader does;
# - round 5: a row of faces along one line is no row of panels -- where the row runs on, the face does not close to the
#   line but stands out to the joint, where both faces end on one straight batter (the next face's last column lies on
#   this one's), capped; where no face follows it closes as before; the rim's crest and the foot's reach vary along
#   the row;
# - round 6: a cliff has a body and a row one outline -- no fan (a triangle over 8 high and under 2.2 wide:
#   where a floor gives way to the land near an end of the side the face breaks and a rib of rock stands there; a
#   rib stands round an end that no face follows, too); the
#   sheet of rock ends nowhere in the air (every steep edge it ends at has other rock, or its own rib, within a unit);
#   rock lies behind the cliff's top on the upper ground, more than a unit deep; the rim stands forward of the line
#   by a wave of the row, so the row is no ruled line in plan; the crest's height is the row's, with no step at the
#   joint between two faces; the shelf behind a face against higher land follows the land up to its edge;
#   (Round 9: between two ROOMS the rim no longer stands on the line, nor forward of it, and no shoulder lies on the
#   upper floor: see the next.)
# - round 9, the cliff along wandering lines (docs/relief/cliff-second-route.md): the crag and the cliff between two
#   rooms are CLIFF SIDES (GroundEdges.cliff_side(): 1 from the upper room, -1 from the lower, the same pair from
#   both; none where a way climbs the face, nor for a face 1.5 high) -- the upper room's floor is cut back along a
#   wandering line (the floor is drawn with the shader's cliff variant and told cliff_sides, cliff_spans; GroundEdges.floor_gap() says where),
#   the face's TOP stands on that line, in the upper room's cell, no further in than TerrainFacts.CLIFF_WANDER, which
#   leaves the middle of the room (PLAY_RADIUS) whole, and nowhere straight for a whole side; its body leans from there
#   out to its foot on the lower room's floor; the shelf behind its top lies under the cut floor's edge; a face
#   against the LAND stands on the floor's wandering edge again, with its shelf (round 7 had put it on the cell's line);
# - the holder is still "Face" with `face_rise`, as elevation_smoke, terrain_smoke and ledge_smoke read it.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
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
	var text: String = '<room id="%s" name="%s"><coord x="%d" y="%d" z="1"/><terrain>%s</terrain><description>A place.</description>' % [
		id, name, cell.x, cell.y, terrain]
	for direction: String in exits:
		text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

## Pairs side by side, west and east, no exit between the two of a pair but 140's way up; each with a room south of
## it so that none stands alone.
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
	# 160: the land west of it 40 over it (a face, so its edge does not ease), east of it 6 over (no face by the cell's
	# height: a lip); 170 on level land: nothing.
	for lone: Array in [[160, 60, "Lip"], [170, 70, "Level"]]:
		rooms.append(room_xml(str(lone[0]), str(lone[2]), Vector2i(int(lone[1]), 0), "FIELD", {"south": str(int(lone[0]) + 2)}))
		rooms.append(room_xml(str(int(lone[0]) + 2), "Before", Vector2i(int(lone[1]), -1), "FIELD", {"north": str(lone[0])}))
	# Round 10, corners and ends (check_ends()). A hip: 201 on land 20 over 200 west of it, 203 north of it and 202 on
	# the diagonal. A hollow: 210 under 211 west of it, 213 north of it and 212 on the diagonal, all 20 over it. An end
	# beside the land: 220 under 221, the cells north of the two empty land (1 and 30 high).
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
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

func run() -> void:
	var xml_path: String = "user://cliff-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://cliff-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path, overlay_path + ".tmp"])
	var file := FileAccess.open(xml_path, FileAccess.WRITE)
	file.store_string(made_up_map())
	file.close()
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
	# --- Round 8, one rock: a cliff's facet is the land's rock, shaded by the land's relief light.
	check(is_equal_approx(RoomCliffs.relief_light(Vector3.UP), 1.0), "Level rock keeps its colour: %.3f" % RoomCliffs.relief_light(Vector3.UP))
	var lit_north_west: Vector3 = RoomWaysBuilder.lit_normal(Vector3(-0.7, 0.1, -0.7).normalized())
	var lit_south_east: Vector3 = RoomWaysBuilder.lit_normal(Vector3(0.7, 0.1, 0.7).normalized())
	check(RoomCliffs.relief_light(lit_north_west) > 1.1 and RoomCliffs.relief_light(lit_north_west) <= 1.16
		and absf(RoomCliffs.relief_light(lit_south_east) - 0.677) < 0.01,
		"A facet towards the north-west is lighter and one turned from it darker, as the land's slopes are: %.3f, %.3f" % [
			RoomCliffs.relief_light(lit_north_west), RoomCliffs.relief_light(lit_south_east)])
	# --- Round 10, the relief light by what stands beside the cliff: the row's 40 degrees with no steep land beside,
	# the facet's own normal beside a scarp, and nothing darker for it than its own normal gives.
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
	# --- Round 9: the cliff's wandering lines.
	var noise_at := Vector2(7003.5, -1108.25)
	check(is_equal_approx(TerrainFacts.cliff_noise(noise_at), TerrainFacts.edge_noise(noise_at * 0.045) * 0.35 + TerrainFacts.edge_noise(noise_at * 0.27 + Vector2(-11.0, 23.0)) * 0.40
		+ TerrainFacts.edge_noise(noise_at * 0.55 + Vector2(5.0, -17.0)) * 0.25) and is_equal_approx(TerrainFacts.cut_reach(noise_at, 0.0), TerrainFacts.edge_reach(noise_at))
		and is_equal_approx(TerrainFacts.cut_reach(noise_at, 100.0), TerrainFacts.cliff_reach(noise_at)) and is_zero_approx(TerrainFacts.toe_reach(noise_at, 0.0)),
		"At an end of its stretch the cut is the land's own reach and the toe is on the line; away from it they are the cliff's")
	# No stretch of a cliff's lines is flat: over a long line the reach is seldom at its least or its most.
	var flat_cut: int = 0
	var flat_toe: int = 0
	var cut_range := Vector2(INF, -INF)
	var toe_range := Vector2(INF, -INF)
	for step: int in range(4000):
		var along := Vector2(6400.0 + step * 0.5, -872.0)
		var cut: float = TerrainFacts.cliff_reach(along)
		var toe: float = TerrainFacts.toe_reach(along, 100.0)
		cut_range = Vector2(minf(cut_range.x, cut), maxf(cut_range.y, cut))
		toe_range = Vector2(minf(toe_range.x, toe), maxf(toe_range.y, toe))
		flat_cut += 1 if cut <= 0.001 or cut >= TerrainFacts.CLIFF_WANDER - 0.001 else 0
		flat_toe += 1 if toe <= TerrainFacts.CLIFF_TOE.x + 0.001 or toe >= TerrainFacts.CLIFF_TOE.y - 0.001 else 0
	check(cut_range.x >= 0.0 and cut_range.y <= TerrainFacts.CLIFF_WANDER and cut_range.y - cut_range.x > 3.0 and flat_cut < 200,
		"Along 2000 units the cut wanders from %.2f to %.2f and lies at its least or most at %d of 4000 points" % [cut_range.x, cut_range.y, flat_cut])
	check(toe_range.x >= TerrainFacts.CLIFF_TOE.x and toe_range.y <= TerrainFacts.CLIFF_TOE.y and toe_range.y - toe_range.x > 2.4 and flat_toe < 200,
		"and the toe from %.2f to %.2f out, at its least or most at %d" % [toe_range.x, toe_range.y, flat_toe])

## Every point of a face's mesh in the world, as text sorted, with its shade: what the two rooms' copies are compared by.
static func points_of(face: MeshInstance3D) -> PackedStringArray:
	var arrays: Array = face.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var found: PackedStringArray = []
	for i: int in range(vertices.size()):
		var at: Vector3 = face.global_transform * vertices[i]
		# (To the hundredth, read a third of a hundredth off: a cliff side's points stand on halves of hundredths, which
		# the two rooms, working in frames a cell apart, would round either way.)
		found.append("%.2f %.2f %.2f %.3f" % [at.x + 0.0031, at.y + 0.0031, at.z + 0.0031, colours[i].r])
	found.sort()
	return found

## A face's points in the frame of the pair: x east of the line between the two rooms, y over the lower floor, z along it.
static func in_pair(face: MeshInstance3D, line_x: float, floor_y: float, middle_z: float) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for vertex: Vector3 in face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		var at: Vector3 = face.global_transform * vertex
		found.append(Vector3(at.x - line_x, at.y - floor_y, at.z - middle_z))
	return found

## A face's triangles in the world, three points each (a cliff's mesh is not indexed).
static func in_world(face: MeshInstance3D) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for vertex: Vector3 in face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		found.append(face.global_transform * vertex)
	return found

## Every rock of a window's rooms -- faces, lips, corner lips -- as [holder, mesh, group]: the two copies of a face
## that the two rooms across it build are one group (they stand on one line).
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
	# The land: the cliff's top 30 over its foot; the empty cell east of 130 at 40, so that the edge stands 20 over it.
	# North of that empty cell the land stands at 80: the land rises along the side from 10 to 30.
	land_by_cell = {Vector2i(21, 0): 30.0, Vector2i(21, -1): 30.0, Vector2i(31, 0): 40.0, Vector2i(31, 1): 80.0,
		Vector2i(59, 0): 40.0, Vector2i(61, 0): 6.0,
		# Round 10 (check_ends()): the hip's top, the hollow's three upper rooms, the end beside the land.
		Vector2i(81, 0): 20.0, Vector2i(81, -1): 20.0, Vector2i(89, 0): 20.0, Vector2i(89, 1): 20.0, Vector2i(90, 1): 20.0,
		Vector2i(101, 0): 30.0, Vector2i(101, -1): 30.0, Vector2i(100, 1): 1.0, Vector2i(101, 1): 30.0}
	# Since step 2b nothing of the world's storey 0 is raised (no hand `elevation`, no solver, no face): the rooms stand at
	# z = 1, off the grid, where faces between rooms the land puts apart are still read (MapElevation.across() from floor_of()).
	var written: Dictionary = OverlaySchema.empty()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(written)) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_xml(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The overlay loads: " + overlay.error)
	map.layout.apply_spaces(overlay.spaces())
	LayoutLand.set_land(map.layout, land_sample)
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	var windows: Array[MapWindow] = []
	var views: Dictionary[String, MapRoomView] = {}
	for first: String in ["100", "110", "120", "130", "140", "160", "170"]:
		var window := MapWindow.new()
		window.radius = 2
		# Both rooms' copies of a face kept, to be compared (MapWindow.free_unowned; the window frees the one it hides, ARCH.15).
		window.free_unowned = false
		root.add_child(window)
		window.configure(map, overlay, first)
		window.build_all_pending()
		window.update_boundaries()
		windows.append(window)
		for id: String in window.views:
			views[first + ":" + id] = window.views[id]
	await process_frame
	# CUT (step 2b): "a face 1.5 high is the slab it was", "a face a way up climbs keeps the slab", "neither is a cliff side" and
	# "the floor over such a face is drawn with the plain floor shader" (rooms 100/101 and 140/141, 101 raised by hand), and the
	# crag below (110/111, raised 6) with its "cliff is built in more rows than the crag". A face between two world rooms now
	# comes of the land alone and only from its natural step, LAND_FACE (16 on fields; MapElevation.face_step()): no hand
	# raising makes a low face or a crag, and a way up joins the two as a slope. The world's storey 0 has none at all (the
	# grid); the low faces and the crag live on in non-world frames (tests/elevation_frames_smoke.gd's golden of raised rooms).
	# --- The cliff.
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
		# In the pair's frame: the line between the two rooms is the lower room's east side.
		var points: PackedVector3Array = in_pair(face, low.global_position.x + 8.0, low.global_position.y, low.global_position.z)
		# The sheet of the face apart from its ribs (round 6: the holder says which triangles are a rib's).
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
			# The north end: nobody stands north of the pair. The south end: the pair south of it has the same face.
			# (Out towards the lower room. Round 9: the shelf behind a cliff side's top goes under the floor's edge there.)
			if point.z < -7.99:
				at_ends = maxf(at_ends, -point.x)
				check(point.x < 0.45, "and behind that end only the shelf under the floor's edge: %.2f" % point.x)
			if point.z > 7.99:
				at_joint = maxf(at_joint, -point.x)
		depth[name] = out
		check(out > 0.8 and out <= TerrainFacts.CLIFF_TOE.y + 0.01, "Its foot stands out towards the lower room, no further than people stand: %.2f" % out)
		# CUT (step 2b), round 9 and 10's cliff SIDES between two rooms: the pair as a cliff side from each room
		# (GroundEdges.cliff_side(), cliff_sides(), cliff_spans(), cut_stretch(), foot_stretch()), the upper floor cut back
		# along a wandering line in the terrain_cliff shader (cliff_sides, cliff_spans told), the face's toes on the map's
		# wandering line (face_toes, toe_reach()), its top line in the upper room's cell (face_line, face_cliffed), nothing
		# planted in the cut or under the foot (cliff_kept(), cliff_taken(), PropSlots.occupied(), the crowd's lattice), the
		# cut leaving the middle whole and the shelf behind the top. A cliff side needs a room of the world's storey 0 and a
		# face there (cliff_room(), MapElevation.across()), and the world's storey 0 is the grid's: no face, no cut, no foot.
		# The wandering line of a cliff in the height field is the bake's (step 3, tools/world_bake.py), and the shader's
		# numbers stay checked above (check_rule()).
		# It leans: little of it lies on the cell's plane.
		var area: float = 0.0
		var on_plane: float = 0.0
		for i: int in range(0, points.size() - 2, 3):
			var size_of: float = (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).length() * 0.5
			area += size_of
			if absf(points[i].x) <= FaceReport.PLANE_NEAR and absf(points[i + 1].x) <= FaceReport.PLANE_NEAR and absf(points[i + 2].x) <= FaceReport.PLANE_NEAR:
				on_plane += size_of
		check(area > 0.0 and on_plane / area < FaceReport.PLANE_SHARE, "It leans from its top out to its foot: %.0f %% of its area lies within %.1f of the cell's plane" % [100.0 * on_plane / maxf(area, 0.001), FaceReport.PLANE_NEAR])
		# No fan, and it ends nowhere in the air.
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
		# (At the pair's north corner the made-up land stands 7 over the lower room's floor with nothing between the
		# two: the rib round the face's end stands there.)
		var open: float = FaceMeasure.unmet(cover, own_group, FaceMeasure.end_edges(in_world(face)), ribs)
		check(not own_group.is_empty() and open <= FaceMeasure.OPEN_LEAST, "Its sheet of rock ends against other rock or its own rib: %.2f of steep edges unmet" % open)
		check(top > height + 0.05 and top <= height + RoomCliffs.CLIFF_CREST.z + 0.01, "and over the rim, %.1f at the most: %.2f" % [RoomCliffs.CLIFF_CREST.z, top - height])
		check(bottom < -0.2 and bottom > -0.6, "Its scree goes a little into the lower ground: %.2f" % bottom)
		check(at_ends < 0.01, "Nothing of its sheet stands out at the end no face follows: %.3f" % at_ends)
		# Round 6: that end still stands as high as the face, and nothing may be across the corner: a rib round it.
		var end_ribs: int = 0
		for rib: Vector3 in face.get_parent().get_meta("face_ribs", PackedVector3Array()) as PackedVector3Array:
			if rib.z < -7.9:
				end_ribs += 1
		check(end_ribs == 1 and past_end > 0.5 and past_end < RoomCliffs.CLIFF_RIB.y * 1.3, "A rib of rock stands round that end: %d, %.2f past the corner" % [end_ribs, past_end])
		# --- Round 5: the row runs on south, into the face of the pair there.
		check(at_joint > 0.5, "Where the row of faces runs on, the face stands out to its end: %.2f" % at_joint)
		var south_low: MapRoomView = views[str(pair[0]) + ":" + str(int(pair[0]) + 2)]
		var next: MeshInstance3D = face_of(south_low, 2)
		check(next != null, "The pair south of the %s has its face" % name)
		if next != null:
			# The outline of each face at the joint, as (out towards the lower room, height): the next face's lies
			# on this one's, whatever rows each has.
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
			# No ruled line along the row: how high the crest stands over the rim and how far the foot stands out,
			# a unit at a time along both faces.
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
			# (Round 8: the crest's waves are squared, so a stretch of a row has next to none; a crag of 6 has 0.6 at
			# the most, and on such a stretch only the short wave's 15 % of it moves: 0.02, where 0.08 was asked.)
			check(crests.size() >= 30 and crest_range.y - crest_range.x > (0.25 if name == "cliff" else 0.02) and reach_range.y - reach_range.x > 0.3 and reach_range.x > 0.3,
				"Along the row the crest and the foot are no ruled lines: the crest %.2f to %.2f over the rim, the foot %.2f to %.2f out, at %d places" % [
					crest_range.x, crest_range.y, reach_range.x, reach_range.y, crests.size()])
			# Round 6: the crest is the row's, not each face's: no step where one face ends and the next begins.
			var step_most: float = 0.0
			var at_joint_step: float = absf(float(crests.get(7, 0.0)) - float(crests.get(9, 0.0)))
			for at: int in crests:
				if at > -6 and at < 22 and crests.has(at + 1):
					step_most = maxf(step_most, absf(float(crests[at]) - float(crests[at + 1])))
			check(at_joint_step < 0.5 and step_most < 0.8, "The crest runs through the joint without a step: %.2f across it, %.2f the largest from one unit to the next" % [at_joint_step, step_most])
	# CUT (step 2b): the face against the land of an empty cell (130, "under the land"), round 5's rim following the land
	# along the line, round 6's break where the floor gives way to the land, the lip of rock (160, 170), the land's stretches
	# read as the floor's shader reads them (face_to_land(), face_side_cut()), check_ends() (a hip, a hollow, an end beside
	# the land: corner masses, ribs, mass_corners(), cliff_end()) and check_shoulders() (the shoulders of a cliff's two
	# rooms in land_edge()/eased_edge()). All read the land of cells with no room (the layout's drawn land, land_at(), deleted)
	# or cliff sides and edges of the world's storey 0, which is the grid's since step 2b; the bake's now (step 3).
	for window: MapWindow in windows:
		window.queue_free()
	await process_frame
