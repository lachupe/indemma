# tier: fast
extends "res://tests/test_support.gd"

# One ceiling over an open space (RoomCeiling.join_open_rooms(), FIX.691; the user in Gabil Felak, 2026-11-28: "Some rooms had higher, some
# rooms had lower ceiling. In the same cavern"), no map. Two rooms of a read hall whose ceiling is out of sight, and round them:
#   - a room open onto the hall, saying no height, of the same walls: one ceiling with it, under its dark;
#   - a shop (the map's SHOP flag) open onto it, and a room behind a door: their own ceilings;
#   - a room of other walls (masonry) open onto it, and one saying its own height: their own;
#   - a room open onto the joined room only: not reached (one step);
#   - a hall with a rise: a room open onto it takes the rise.
#
#   ./run.sh --headless --script tests/ceiling_halls_smoke.gd

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func room(id: String, name: String, position: Array, exits: Dictionary, doors: Array = [], mobflags: Array = []) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": ["CITY"], "description": ["A place."], "sundeath": ["NO_SUNDEATH"], "mobflag": mobflags}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT", "DOOR"] if direction in doors else ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func shell_rooms(map: MapCatalogue) -> void:
	for shelled: PackedStringArray in [["3"], ["1", "2"]]:
		var shells := TileStore.new()
		for id: String in shelled:
			shells.owned[id] = true
			shells.rock_of[id] = "6a6058"
		var kit_room: String = "2" if shelled[0] == "3" else "3"
		var side: int = 2 if kit_room == "2" else 0
		shells.set("seams", {kit_room: {str(side): [4.5, 9.0]}})
		map.set_meta(&"cave_shells", shells)
		var mixed: MapOverlay = MapOverlay.new()
		for id: String in ["1", "2"]:
			mixed.set_room_entry(id, {"ceiling_hall": "h3", "ceiling_rise": 6.0, "masonry": "natural"})
		mixed.set_room_entry("3", {"masonry": "natural"})
		check_eq(BakedFixture.layout(map, mixed), "", "the made-up map's layout is baked under mixed")
		check_eq(BakedFixture.ways(map, mixed), "", "the made-up map's edges are baked")
		check(RoomCeiling.hall_of(map, mixed, "3").is_empty(), "room 3 is not one ceiling with a hall another drawer roofs (the shell has %s)" % [shelled])
		var view := MapRoomView.new()
		view.id = kit_room
		view.bake_sides = [{}, {}, {}, {}] as Array[Dictionary]
		var plan: Dictionary = RoomCeiling.plan_for(view, map, mixed)
		var built: MeshInstance3D = RoomCeiling.build(view, map, mixed)
		shells.set("seams", {kit_room: {str(side): [5.0, 11.0]}})
		var other: MeshInstance3D = RoomCeiling.build(view, map, mixed)
		view.free()
		check(RoomCeiling.mesh_for(other.get_meta("ceiling_plan")) == RoomCeiling.mesh_for(plan),
			"rooms alike but for their seam's heights share one ceiling mesh (the shell has %s)" % [shelled])
		check(not bool(plan["through"][posmod(side + int(plan["turn"]), 4)]), "room %s's ceiling does not run through into the shell's room: %s" % [kit_room, plan["through"]])
		no_open_strip(built, side, Vector2(4.5, 9.0))
		no_open_strip(other, side, Vector2(5.0, 11.0))
		var closing := built.get_node_or_null(RoomCeiling.SEAM_FACE) as MeshInstance3D
		check(closing != null and closing.cast_shadow == built.cast_shadow, "the face towards the shell casts its shadow as the ceiling does")
		seen_seam_looks(built, map, "3" if kit_room == "2" else "2", side)
		built.free()
		other.free()
	map.remove_meta(&"cave_shells")

func seen_seam_looks(built: MeshInstance3D, map: MapCatalogue, cave: String, side: int) -> void:
	var closing := built.get_node_or_null(RoomCeiling.SEAM_FACE) as MeshInstance3D
	if closing == null:
		return
	var plan: Dictionary = built.get_meta("ceiling_plan")
	var toward_cave: Vector3 = (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * RoomCeiling.NORMALS[side]).round()
	var rock: Material = RockMass.shell_face(map, cave)
	var from_cave: int = 0
	var from_hall: int = 0
	var cave_rock: bool = true
	var hall_own: bool = true
	for surface: int in range(closing.mesh.get_surface_count()):
		var look: Material = closing.get_active_material(surface)
		var points: PackedVector3Array = closing.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for i: int in range(0, points.size(), 3):
			var facing: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i])
			if facing.dot(toward_cave) < 0.0:
				from_cave += 1
				cave_rock = cave_rock and look == rock
			elif facing.dot(toward_cave) > 0.0:
				from_hall += 1
				hall_own = hall_own and look == built.material_override
	check(rock != null and from_cave > 0 and cave_rock, "from the shell a seen hall's seam is the shell's own rock (%d faces)" % from_cave)
	check(from_hall > 0 and hall_own, "from the hall the seam keeps the room's own wall stone (%d faces)" % from_hall)

func no_open_strip(built: MeshInstance3D, side: int, seam: Vector2) -> void:
	var plan: Dictionary = built.get_meta("ceiling_plan")
	var back := Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0)
	var normal: Vector3 = (back * RoomCeiling.NORMALS[side]).round()
	var pieces: Array[Node] = [built]
	pieces.append_array(built.get_children().filter(func(child: Node) -> bool: return child.name != RoomCeiling.VEIL))
	var vertices: PackedVector3Array = []
	for piece: MeshInstance3D in pieces:
		for surface: int in range(piece.mesh.get_surface_count()):
			vertices.append_array(piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	var spans: Array[Vector2] = [Vector2(INF, -INF), Vector2(INF, -INF)]
	for i: int in range(0, vertices.size(), 3):
		var corners: Array[Vector3] = [vertices[i], vertices[i + 1], vertices[i + 2]]
		var depth: float = corners[0].dot(normal)
		if depth < Grid.SIZE / 2.0 - 0.35 or corners.any(func(v: Vector3) -> bool: return absf(v.dot(normal) - depth) > 0.005):
			continue
		var facing: int = int((corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0)
		for v: Vector3 in corners:
			spans[facing] = Vector2(minf(spans[facing].x, v.y), maxf(spans[facing].y, v.y))
	var bottom: float = seam.x / float(plan["scale"])
	var roof: float = seam.y / float(plan["scale"])
	check(spans.all(func(span: Vector2) -> bool: return span.x <= bottom), "the side towards the shell is faced both ways down to its jambs: %s" % [spans])
	check(spans.any(func(span: Vector2) -> bool: return span.y >= roof), "and up to the shell's roof, with no open strip: %s" % [spans])
	var ceiling: float = minf(roof, float(plan["edge"]))
	check(spans.all(func(span: Vector2) -> bool: return span.y >= ceiling), "and from its room up to that room's ceiling: %s under %.2f" % [spans, ceiling])

func dark_shell(map: MapCatalogue) -> void:
	var shells := TileStore.new()
	shells.owned["3"] = true
	shells.rock_of["3"] = "6a6058"
	shells.set("seams", {"2": {"2": [4.5, 17.0]}})
	map.set_meta(&"cave_shells", shells)
	var dark := MapOverlay.new()
	for id: String in ["1", "2"]:
		dark.set_room_entry(id, {"ceiling_hall": "h4", "ceiling_unseen": true, "masonry": "natural"})
	dark.set_room_entry("3", {"masonry": "natural"})
	check_eq(BakedFixture.layout(map, dark), "", "the made-up map's layout is baked under dark")
	check_eq(BakedFixture.ways(map, dark), "", "the made-up map's edges are baked")
	var view := MapRoomView.new()
	view.id = "2"
	view.bake_sides = [{}, {}, {}, {}] as Array[Dictionary]
	var built: MeshInstance3D = RoomCeiling.build(view, map, dark)
	view.free()
	var plan: Dictionary = built.get_meta("ceiling_plan")
	check(bool(plan.get("unseen", false)), "the hall beside the shell has its ceiling out of sight")
	no_open_strip(built, 2, Vector2(4.5, 17.0))
	var closing := built.get_node_or_null(RoomCeiling.SEAM_FACE) as MeshInstance3D
	seam_looks(closing, map, "3", Vector2(4.5, 17.0))
	built.free()
	map.remove_meta(&"cave_shells")

func seam_looks(closing: MeshInstance3D, map: MapCatalogue, cave: String, seam: Vector2) -> void:
	check(closing != null, "the seam of the hall out of sight has its face")
	if closing == null:
		return
	var rock: Material = RockMass.shell_face(map, cave)
	var cave_rock: bool = true
	var hall_dark: bool = true
	var hall_low: float = INF
	var cave_low: float = INF
	var hall_reach: float = -INF
	var soffit_back: float = -INF
	var soffit_low: float = INF
	var plan: Dictionary = (closing.get_parent() as Node).get_meta("ceiling_plan")
	var toward_cave: Vector3 = (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * RoomCeiling.NORMALS[2]).round()
	for surface: int in range(closing.mesh.get_surface_count()):
		var look: Material = closing.get_surface_override_material(surface)
		look = closing.material_override if closing.material_override != null else look
		var arrays: Array = closing.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(0, points.size(), 3):
			var low: float = minf(points[i].y, minf(points[i + 1].y, points[i + 2].y))
			var facing: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i])
			var under: bool = facing.normalized().dot(Vector3.UP) > 0.9
			var deepest: float = maxf(points[i].dot(toward_cave), maxf(points[i + 1].dot(toward_cave), points[i + 2].dot(toward_cave)))
			if under:
				soffit_back = maxf(soffit_back, deepest)
				soffit_low = minf(soffit_low, low)
			elif facing.dot(toward_cave) > 0.0:
				hall_reach = maxf(hall_reach, deepest)
			if under or facing.dot(toward_cave) > 0.0:
				var flat := look as BaseMaterial3D
				hall_dark = hall_dark and flat != null and flat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
					and flat.cull_mode == BaseMaterial3D.CULL_BACK and flat.vertex_color_use_as_albedo
				for tone: Color in arrays[Mesh.ARRAY_COLOR] as PackedColorArray:
					hall_dark = hall_dark and tone.get_luminance() <= CaveLight.BACKDROP.get_luminance() + 0.004
				hall_low = minf(hall_low, low)
			else:
				cave_rock = cave_rock and look != null and look == rock
				cave_low = minf(cave_low, low)
	var scale: float = float(plan["scale"])
	check(rock != null and cave_rock and cave_low <= seam.x / scale, "from the shell the face is the shell's own rock, down to the jambs")
	check(hall_dark, "from the hall the face is the dark its other walls vanish into: no lit face, and seen from that side only")
	check(hall_low <= RoomCeiling.standard_edge(), "and that dark starts no higher than the hall's walls end, over the jambs' torn tops: %.2f" % hall_low)
	check(hall_reach <= Grid.SIZE / 2.0 - 0.28, "the dark stands before the shell's rock, which may bulge into the hall: %.2f" % hall_reach)
	check(is_equal_approx(soffit_low, hall_low) and soffit_back >= Grid.SIZE / 2.0 - 0.03,
		"and is closed from below back to the side: %.2f %.2f" % [soffit_low, soffit_back])

func high_cavern() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var frame := StringName(TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")[0])
	var rooms: Dictionary[String, Dictionary] = {}
	for id: String in ["1", "2"]:
		map.index_room(room(id, "Great Cavern", [int(id), 0, 0], {"east": "2"} if id == "1" else {"west": "1"}))
		map.layout.frames.frame_of[id] = frame
		map.layout.places.local[id] = Vector3i(int(id), 0, 0)
		map.layout.grounds[id] = {"f": 0.0}
		map.layout.rects.centres[id] = Vector2(int(id), 0)
		map.layout.rects.sizes[id] = Vector2(1, 2)
		rooms[id] = {"sky": BakedRooms.UNDERGROUND, "look_sky": BakedRooms.UNDERGROUND, "masonry": "natural"}
		rooms[id]["look"] = {"ceiling_hall": "h1", "ceiling_rise": 17.0, "masonry": "natural"}
		overlay.set_room_entry(id, rooms[id]["look"])
	BakedFixture.room_rows(map, rooms)
	overlay.looks = BakedRooms.looks(map)
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	var west := RoomCeiling.outline_of(map, overlay, "1", ["wall", "wall", "none", "wall"])
	var east := RoomCeiling.outline_of(map, overlay, "2", ["none", "wall", "wall", "wall"])
	for part: Dictionary in [west, east]:
		check(TypedRead.num(part, "lift") > RoomCeiling.LIFT_MOST_UNDER, "Tall rock shoulders carry the shared dome")
		check(is_equal_approx(TypedRead.num(part, "rise"), RoomCeiling.ROCK_MOST), "The arch keeps its own rise")
		check(is_equal_approx(TypedRead.num(part, "rise") + TypedRead.num(part, "lift"), 17.0), "Keep the stated height")
		part["crags"] = true
	west["through"] = [false, false, true, false]
	east["through"] = [true, false, false, false]
	west["variant"] = 0
	east["variant"] = 1
	var half := Grid.SIZE * 0.5
	var lip := RoomCeiling.rock_height(west, -half, 0.0)
	var uneven := false
	for z: int in range(-7, 8):
		var a := RoomCeiling.rock_height(west, half, z)
		var b := RoomCeiling.rock_height(east, -half, z)
		check(is_equal_approx(a, b), "The open span has one ceiling across both halves")
		uneven = uneven or not is_equal_approx(lip, RoomCeiling.rock_height(west, -half, z))
	check(uneven, "The natural roof meets the wall at varying heights")

func read_room_under_a_floor() -> void:
	var map := MapCatalogue.new()
	map.index_room(room("1", "Great Cavern", [0, 0, 0], {"east": "2"}))
	map.index_room(room("2", "Great Cavern", [1, 0, 0], {"west": "1", "east": "3"}))
	map.index_room(room("3", "Great Cavern", [2, 0, 0], {"west": "2"}))
	map.index_room(room("4", "Gallery", [2, 0, 1], {}))
	var overlay := MapOverlay.new()
	for id: String in ["1", "2", "3"]:
		overlay.set_room_entry(id, {"ceiling_hall": "h4", "ceiling_rise": 6.0, "masonry": "natural"})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked under a floor")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	check(float(RoomCeiling.hall_of(map, overlay, "1").get("rise", 0.0)) == 6.0, "the rooms with rock over them keep the read hall")
	var under: Dictionary = RoomCeiling.outline_of(map, overlay, "3")
	check(RoomCeiling.lid_of(under) * MapLayout.room_scale(map.layout, "3") <= RoomCeiling.cap_under(1) + 0.001,
		"a room read into a hall stays under the floor built over it: %.2f against %.2f" % [RoomCeiling.lid_of(under), RoomCeiling.cap_under(1)])

func run() -> void:
	read_room_under_a_floor()
	high_cavern()
	var map := MapCatalogue.new()
	map.index_room(room("1", "Great Cavern", [0, 0, 0], {"east": "2", "north": "4", "south": "5"}, ["south"]))
	map.index_room(room("2", "Great Cavern", [1, 0, 0], {"west": "1", "east": "3", "north": "6", "south": "7"}))
	map.index_room(room("3", "Tunnel Pool", [2, 0, 0], {"west": "2", "east": "8"}))
	map.index_room(room("4", "A Shop", [0, 1, 0], {"south": "1"}, [], ["SHOP"]))
	map.index_room(room("5", "Store Room", [0, -1, 0], {"north": "1"}, ["north"]))
	map.index_room(room("6", "Carved Hall", [1, 1, 0], {"south": "2"}))
	map.index_room(room("7", "High Niche", [1, -1, 0], {"north": "2"}))
	map.index_room(room("8", "Beyond the Pool", [3, 0, 0], {"west": "3"}))
	map.index_room(room("9", "Gallery", [1, -1, 1], {}))
	var overlay := MapOverlay.new()
	for id: String in ["1", "2"]:
		overlay.set_room_entry(id, {"ceiling_hall": "h1", "ceiling_unseen": true, "masonry": "natural"})
	for id: String in ["3", "4", "5", "8"]:
		overlay.set_room_entry(id, {"masonry": "natural"})
	overlay.set_room_entry("6", {"masonry": "dressed_stone"})
	overlay.set_room_entry("7", {"masonry": "natural", "ceiling_rise": 2.0})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked under overlay")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	check(RoomCeiling.hall_of(map, overlay, "1").get("id", "") == RoomCeiling.hall_of(map, overlay, "2").get("id", "x"), "rooms 1 and 2 are one read hall")
	var hall: String = str(RoomCeiling.hall_of(map, overlay, "1").get("id", ""))
	check(str(RoomCeiling.hall_of(map, overlay, "3").get("id", "")) == hall and bool(RoomCeiling.hall_of(map, overlay, "3").get("unseen", false)),
		"the pool open onto the hall is one ceiling with it, under its dark: %s" % [RoomCeiling.hall_of(map, overlay, "3")])
	check(bool(RoomCeiling.outline_of(map, overlay, "3").get("unseen", false)), "the pool's ceiling is out of sight, as the hall's")
	for id: String in ["4", "5", "6", "7", "8"]:
		check(RoomCeiling.hall_of(map, overlay, id).is_empty(), "room %s %s keeps its own ceiling" % [id, map.room_table.name_of(id)])
	var risen := MapOverlay.new()
	for id: String in ["1", "2"]:
		risen.set_room_entry(id, {"ceiling_hall": "h2", "ceiling_rise": 6.0, "masonry": "natural"})
	var plain := MapOverlay.new()
	for id: String in ["3", "7"]:
		risen.set_room_entry(id, {"masonry": "natural"})
		plain.set_room_entry(id, {"masonry": "natural"})
	check_eq(BakedFixture.layout(map, plain), "", "the made-up map's layout is baked under plain")
	check_eq(BakedFixture.ways(map, plain), "", "the made-up map's edges are baked")
	check_eq(BakedFixture.layout(map, risen), "", "the made-up map's layout is baked under risen")
	check_eq(BakedFixture.ways(map, risen), "", "the made-up map's edges are baked")
	check(float(RoomCeiling.hall_of(map, risen, "3").get("rise", 0.0)) == 6.0, "the room open onto a risen hall is in it")
	check(RoomCeiling.hall_of(map, risen, "7").is_empty(),
		"a room open onto a hall whose ceiling would reach the floor of the room over it keeps its own")
	var read_box: Rect2 = map.layout.rect_of("1").merge(map.layout.rect_of("2"))
	check((RoomCeiling.hall_of(map, risen, "3")["box"] as Rect2).is_equal_approx(read_box),
		"a room joined to a hall does not widen it: %s against its read rooms' %s" % [RoomCeiling.hall_of(map, risen, "3")["box"], read_box])
	var joined_room: Dictionary = RoomCeiling.outline_of(map, risen, "3")
	var alone: Dictionary = RoomCeiling.outline_of(map, plain, "3")
	check(float(joined_room["lift"]) + float(joined_room["rise"]) > float(alone["lift"]) + float(alone["rise"]),
		"it rises with its hall: %.2f over %.2f alone" % [float(joined_room["lift"]) + float(joined_room["rise"]), float(alone["lift"]) + float(alone["rise"])])
	shell_rooms(map)
	dark_shell(map)
	var dark_high := MapOverlay.new()
	dark_high.set_room_entry("8", {"masonry": "natural", "ceiling_unseen": true, "ceiling_rise": 20.0})
	check_eq(BakedFixture.layout(map, dark_high), "", "the made-up map's layout is baked under dark_high")
	check_eq(BakedFixture.ways(map, dark_high), "", "the made-up map's edges are baked")
	var high: Dictionary = RoomCeiling.outline_of(map, dark_high, "8")
	check(bool(high.get("unseen", false)), "a dark said with a rise is still the dark: %s" % [high])
	check(float(high["lift"]) <= RoomCeiling.LIFT_MOST_UNDER + 0.01, "on the world's land it is capped as under rock: lift %.2f" % float(high["lift"]))
	var worked := MapOverlay.new()
	for id: String in ["1", "2"]:
		worked.set_room_entry(id, {"ceiling_hall": "h3", "masonry": "worked", "materials": {"roof": "stone", "how": {"roof": "implied"}}})
	worked.set_room_entry("3", {"masonry": "worked", "materials": {"roof": "stone", "how": {"roof": "implied"}}})
	check_eq(BakedFixture.layout(map, worked), "", "the made-up map's layout is baked under worked")
	check_eq(BakedFixture.ways(map, worked), "", "the made-up map's edges are baked")
	check(str(RoomCeiling.hall_of(map, worked, "3").get("id", "")) == str(RoomCeiling.hall_of(map, worked, "1").get("id", "x")), "the pool of the same walls is joined to the worked hall")
	var made: Dictionary = {}
	for id: String in ["1", "2", "3"]:
		made[id] = [RoomCeiling.ceiling_kind(map, worked, id), RoomCeiling.ceiling_look(map, worked, id)]
	check(made["1"] == made["2"] and made["2"] == made["3"], "a hall and its joined room keep one ceiling and one look: %s" % [made])
	if failed:
		end_test(1)
		return
	print("PASS: rooms open onto a hall share its ceiling; a shop, a door, other walls or their own height keep theirs")
	end_test(0)
