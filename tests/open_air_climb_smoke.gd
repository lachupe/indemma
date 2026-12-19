# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

const UP_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb", "tree"]

func run() -> void:
	way_checks()
	rim_checks()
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
