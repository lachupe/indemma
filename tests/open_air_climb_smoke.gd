# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

const UP_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb", "tree"]

func run() -> void:
	way_checks()
	rim_checks()
	material_checks()
	far_checks()
	end_test(1 if failed else 0)

func built(kind: String, open_air: bool) -> RoomWaysBuilder.Mesher:
	var anchor: Dictionary = {"way": kind, WayMouth.FINISH: WayMouth.NATURAL, WayMouth.SEED: 0,
		WayShape.REACH: WayShape.reach("up"), WayMouth.OPEN_AIR: open_air}
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(m, kind, "up", WayShape.size_of(anchor), RoomWays.material_for(kind, "", ["FIELD"]), "rock", false, anchor)
	return m

func way_checks() -> void:
	check(not WayShape.open_air_faced().is_empty(), "the kinds drawn as a rock face under open sky are named")
	for kind: String in WayShape.open_air_faced():
		var m: RoomWaysBuilder.Mesher = built(kind, true)
		check(m.timber_mesh() == null, "%s up under open sky: no rope, frame or slab" % kind)
		var face: AABB = m.plain_mesh().get_aabb() if m.plain_mesh() != null else AABB()
		check(face.end.y >= WayShape.reach("up") * 0.5, "%s up under open sky: a rock face to climb (%s)" % [kind, face])
		check(WayMouth.rock_faced(kind, "up", {WayMouth.OPEN_AIR: true}), "%s up under open sky is rock-faced" % kind)
		check(not WayMouth.rock_faced(kind, "down", {WayMouth.OPEN_AIR: true}), "%s down is never rock-faced" % kind)
		check(vertices(m.plain_mesh()) > bare_face(), "%s up under open sky: the face carries its holds" % kind)
	for kind: String in UP_KINDS:
		if kind in WayShape.open_air_faced():
			check(not WayMouth.rock_faced(kind, "up", {WayMouth.OPEN_AIR: false}), "%s up under a roof keeps its own look" % kind)
	for kind: String in ["rope", "rope_ladder", "trapdoor"]:
		check(kind not in WayShape.open_air_faced(), "%s always has something overhead and keeps its own look" % kind)
		check(not WayMouth.rock_faced(kind, "up", {WayMouth.OPEN_AIR: true}), "%s up is never rock-faced" % kind)
	var roofed: RoomWaysBuilder.Mesher = built("rope", false)
	check(roofed.timber_mesh() != null, "a rope up under a roof is still a rope")

func rim_checks() -> void:
	for kind: String in UP_KINDS:
		for open_air: bool in [true, false]:
			var icon := PortalIcon.new()
			root.add_child(icon)
			icon.build_shaft_rim({"way": "up", "kind": kind, WayMouth.OPEN_AIR: open_air}, {}, "")
			var rails: int = 0
			var face: MeshInstance3D = null
			for piece: MeshInstance3D in icon.pieces:
				rails += 1 if str(piece.get_meta("label", "")) == "Rail" else 0
				face = piece if str(piece.get_meta("label", "")) == "RockFace" else face
			var rock: bool = kind == "climb" or (open_air and kind in WayShape.open_air_faced())
			var under: String = "open sky" if open_air else "a roof"
			if rock:
				check(rails == 0, "%s up under %s into a local space: no frame or rail in the air (%d)" % [kind, under, rails])
				check(face != null and face.mesh.get_aabb().end.y >= PortalIcon.WAY_UP * 0.8,
					"%s up under %s into a local space: a rock face up to the landing" % [kind, under])
				check(face != null and vertices(face.mesh) > bare_face(), "%s up under %s into a local space: the face carries its holds" % [kind, under])
				for piece: MeshInstance3D in icon.pieces:
					var box: AABB = piece.transform * piece.mesh.get_aabb()
					check(box.position.y <= 0.0, "%s up under %s into a local space: %s stands on the ground, nothing in the air (%s)" % [kind, under, piece.get_meta("label", ""), box])
				if face != null:
					var mass: AABB = face.mesh.get_aabb()
					check(mass.size.x >= 3.0 and mass.size.z >= 3.0, "%s up under %s into a local space: a massive rock under the whole landing, not a column (%s)" % [kind, under, mass])
			else:
				check(rails > 0 and face == null, "%s up under %s keeps its landing rails" % [kind, under])
			icon.queue_free()

func material_checks() -> void:
	WayRules.use_rules(true)
	var map := MapCatalogue.new()
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	for spec: Array in [
		["100", "101", "FIELD", "FIELD", "The walls of the well are made of white stone.", "A stone well stands here.", 0],
		["102", "103", "CAVERN", "CAVERN", "A narrow hole in the rock is the only way on.", "A rocky ledge.", 4],
		["104", "105", "FIELD", "FIELD", "A timber shaft leads up.", "Open grass.", 8],
	]:
		map.index_room({"room_id": spec[0], "server_id": "", "name": "", "attributes": {}, "map_position_enu": [spec[6], 0, 0],
			"fields": {"terrain": [spec[2]], "description": [spec[4]]},
			"exits": {"up": {"outgoing": [spec[1]], "door_name": "", "flags": ["EXIT"], "door_flags": [], "fields": {}, "attributes": {}}}})
		map.index_room({"room_id": spec[1], "server_id": "", "name": "", "attributes": {}, "map_position_enu": [spec[6], 0, 1],
			"fields": {"terrain": [spec[3]], "description": [spec[5]]},
			"exits": {"down": {"outgoing": [spec[0]], "door_name": "", "flags": ["EXIT"], "door_flags": [], "fields": {}, "attributes": {}}}})
	var well_way: Dictionary = RoomWays.way_of(map, overlay, "100", "up")
	check_eq(str(well_way["material"]), "stone", "a way whose words name white stone yields stone material")
	var cave_way: Dictionary = RoomWays.way_of(map, overlay, "102", "up")
	check_eq(str(cave_way["material"]), "rock", "a natural cave hole in the rock keeps rock material")
	var wood_way: Dictionary = RoomWays.way_of(map, overlay, "104", "up")
	check_eq(str(wood_way["material"]), "wood", "a timber shaft yields wood material")

	var well_anchor: Dictionary = {"way": str(well_way["kind"]), WayMouth.FINISH: WayMouth.FINISHED, WayMouth.SEED: 0,
		WayShape.REACH: WayShape.reach("up"), WayMouth.OPEN_AIR: true}
	var well_m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(well_m, str(well_way["kind"]), "up", WayShape.size_of(well_anchor), str(well_way["material"]), "stone", false, well_anchor)
	check(well_m.steps == 0 and well_m.plain_mesh() != null, "a stone hole up under open sky draws a stone climb face, not stairs")
	check(colour_close(first_colour(well_m.plain_mesh()), WayPalette.STONE), "a way whose words name stone draws a stone face")

	var cave_anchor: Dictionary = {"way": str(cave_way["kind"]), WayMouth.FINISH: WayMouth.NATURAL, WayMouth.SEED: 0,
		WayShape.REACH: WayShape.reach("up"), WayMouth.OPEN_AIR: true}
	var cave_m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(cave_m, str(cave_way["kind"]), "up", WayShape.size_of(cave_anchor), str(cave_way["material"]), "rock", false, cave_anchor)
	check(colour_close(first_colour(cave_m.plain_mesh()), RoomWaysBuilder.ROCK), "a natural rock cave keeps a rock face")

	for spec: Array in [
		["stone", WayPalette.STONE, PortalIcon.KERB_STONE, Palette.DETAIL_ROCK],
		["rock", RoomWaysBuilder.ROCK, PortalIcon.KERB_ROCK, Palette.DETAIL_ROCK],
		["wood", WayPalette.WOOD, PortalIcon.LANDING_WOOD, Palette.DETAIL_TIMBER],
	]:
		var icon := PortalIcon.new()
		root.add_child(icon)
		icon.build_shaft_rim({"way": "up", "kind": "hole", "material": spec[0], WayMouth.OPEN_AIR: true}, {"tint": Color.WHITE}, "")
		var face: MeshInstance3D = null
		for piece: MeshInstance3D in icon.pieces:
			if str(piece.get_meta("label", "")) == "RockFace":
				face = piece
		check(face != null, "shaft rim for %s builds a climb face" % spec[0])
		if face != null:
			check(colour_close(first_colour(face.mesh), spec[1]), "shaft rim face for %s takes %s vertex colour" % [spec[0], spec[0]])
			var mat := face.material_override as ShaderMaterial
			check(mat != null and colour_close(mat.get_shader_parameter("tint") as Color, spec[2]),
				"shaft rim for %s takes matching rim tint" % spec[0])
			check(mat != null and int(mat.get_shader_parameter("detail_kind")) == int(spec[3]),
				"shaft rim for %s takes matching detail grain" % spec[0])
		icon.queue_free()

func colour_close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01

func first_colour(mesh: Mesh) -> Color:
	if mesh == null or mesh.get_surface_count() == 0:
		return Color.TRANSPARENT
	var colours: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	return colours[0] if not colours.is_empty() else Color.TRANSPARENT

func far_checks() -> void:
	var rooms: Dictionary = {}
	var rows: Dictionary = {}
	var marked: Array[String] = WayShape.overhead_marks()
	check(not marked.is_empty(), "the marks of something drawn overhead are named")
	var cases: Array = [["open", BakedRooms.OPEN, BakedRooms.OPEN, {}, true], ["roofed here", BakedRooms.ROOFED, BakedRooms.OPEN, {}, false],
		["roofed there", BakedRooms.OPEN, BakedRooms.ROOFED, {}, false]]
	for mark: String in marked:
		cases.append([mark, BakedRooms.OPEN, BakedRooms.OPEN, {mark: "res://x.glb" if mark == "house_model" else ("9" if mark == "deck_over" else true)}, false])
	for at: int in range(cases.size()):
		var near: String = str(10 + at * 2)
		var far: String = str(11 + at * 2)
		rooms[near] = {"cell": Vector3i(at * 3, 0, 0), "exits": {"up": far}}
		rooms[far] = {"cell": Vector3i(at * 3, 0, 1), "exits": {"down": near}}
		rows[near] = {"look_sky": cases[at][1], "exits": {"up": {"far_end": far}}}
		var far_row: Dictionary = (cases[at][3] as Dictionary).duplicate()
		far_row["look_sky"] = cases[at][2]
		rows[far] = far_row
	var map: MapCatalogue = made_up_catalogue(rooms)
	BakedFixture.room_rows(map, rows)
	for at: int in range(cases.size()):
		check_eq(WayMouth.open_air(map, str(10 + at * 2), "up"), cases[at][4], "nothing overhead, from the far room: %s" % cases[at][0])

func vertices(mesh: Mesh) -> int:
	var count: int = 0
	if mesh != null:
		for surface: int in range(mesh.get_surface_count()):
			count += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return count

func bare_face() -> int:
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	m.rock_face(Vector3.ZERO, 1.8, 0.3, "rock")
	return vertices(m.plain_mesh())
