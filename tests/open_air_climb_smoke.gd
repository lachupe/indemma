# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

const UP_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb", "tree"]
const HOLD_LEAST: float = 0.5

func run() -> void:
	way_checks()
	rim_checks()
	material_checks()
	far_checks()
	tree_checks()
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
	var size := Vector2(2.4, 1.8)
	var reach: Vector2 = PortalIcon.landing_reach(size)
	var landing := Rect2(-reach / 2.0, reach)
	for kind: String in UP_KINDS:
		for open_air: bool in [true, false]:
			var icon := PortalIcon.new()
			root.add_child(icon)
			icon.build_shaft_rim({"way": "up", "kind": kind, "size": size, WayMouth.OPEN_AIR: open_air}, {}, "")
			var rails: int = 0
			var face: MeshInstance3D = null
			for piece: MeshInstance3D in icon.pieces:
				rails += 1 if str(piece.get_meta("label", "")) == "Rail" else 0
				face = piece if str(piece.get_meta("label", "")) == "RockFace" else face
			var rock: bool = kind == "climb" or (open_air and kind in WayShape.open_air_faced())
			var under: String = "open sky" if open_air else "a roof"
			if kind == "tree":
				check(rails == 0 and face == null and tree_fault(icon) == "", "a tree up under %s into a local space is a trunk under its landing (%s)" % [under, tree_fault(icon)])
			elif rock:
				check(rails == 0, "%s up under %s into a local space: no frame or rail in the air (%d)" % [kind, under, rails])
				check(icon.pieces.size() == 1 and face != null, "%s up under %s into a local space: one rock, nothing beside it" % [kind, under])
				if face != null:
					var placed: PackedVector3Array = placed_faces(face)
					var fault: String = landing_fault(placed, landing, PortalIcon.LANDING_TOP)
					check(fault == "", "%s up under %s into a local space: one massive rock whose top is the landing (%s)" % [kind, under, fault])
					var bare := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
					bare.rock_mass(landing, PortalIcon.LANDING_TOP, "rock")
					var holds: String = holds_fault(placed, GpuReadback.faces(bare.plain_mesh()), PortalIcon.LANDING_TOP)
					check(holds == "", "%s up under %s into a local space: the rock carries holds up its face (%s)" % [kind, under, holds])
			else:
				check(rails > 0 and face == null, "%s up under %s keeps its landing rails" % [kind, under])
			icon.queue_free()
	wood_rim_checks(size, landing)
	landing_rule_checks(landing)

func wood_rim_checks(size: Vector2, landing: Rect2) -> void:
	for kind: String in ["climb", "hole"]:
		var icon := PortalIcon.new()
		root.add_child(icon)
		icon.build_shaft_rim({"way": "up", "kind": kind, "size": size, "material": "wood", WayMouth.OPEN_AIR: true}, {}, "")
		var deck: MeshInstance3D = null
		var face: MeshInstance3D = null
		var rails: int = 0
		for piece: MeshInstance3D in icon.pieces:
			var label: String = str(piece.get_meta("label", ""))
			deck = piece if label == "Landing" else deck
			face = piece if label == "RockFace" else face
			rails += 1 if label == "Rail" else 0
		check(rails == 0, "a wood-faced %s up under open sky: no rail in the air (%d)" % [kind, rails])
		check(deck != null and face != null, "a wood-faced %s up under open sky keeps its timber landing over a timber face" % kind)
		if deck != null:
			var top: AABB = deck.transform * deck.mesh.get_aabb()
			check(absf(top.end.y - PortalIcon.LANDING_TOP) < 0.01 and absf(top.size.x - landing.size.x) < 0.01 and absf(top.size.z - landing.size.y) < 0.01,
				"a wood-faced %s up under open sky: the landing is the requested one (%s)" % [kind, top])
		if face != null:
			var box: AABB = face.transform * face.mesh.get_aabb()
			check(box.position.y <= 0.0 and box.end.y >= PortalIcon.LANDING_TOP - PortalIcon.LANDING_THICK - 0.01,
				"a wood-faced %s up under open sky: its face climbs from the ground to the landing (%s)" % [kind, box])
		icon.queue_free()

func landing_rule_checks(landing: Rect2) -> void:
	var top: float = PortalIcon.LANDING_TOP
	var whole := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	whole.rock_mass(landing, top, "rock")
	check(landing_fault(GpuReadback.faces(whole.plain_mesh()), landing, top) == "", "a rock mass on the requested landing passes the landing rule")
	var small := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	frustum(small, landing.grow(0.6), landing.grow(-0.5), top)
	check(landing_fault(GpuReadback.faces(small.plain_mesh()), landing, top) != "", "a wide base under an undersized crown fails the landing rule")
	var low := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	low.rock_mass(landing, top - 0.4, "rock")
	check(landing_fault(GpuReadback.faces(low.plain_mesh()), landing, top) != "", "a crown below the landing fails the landing rule")
	var floating := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	floating.box(Vector3(0.0, 0.5, 0.0), Vector3(landing.size.x + 1.0, 1.0, landing.size.y + 1.0), "rock")
	floating.box(Vector3(0.0, top - 0.1, 0.0), Vector3(landing.size.x, 0.2, landing.size.y), "rock")
	check(landing_fault(GpuReadback.faces(floating.plain_mesh()), landing, top) != "", "a wide base under a floating crown fails the landing rule")
	var column := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	column.box(Vector3(0.0, top * 0.5, 0.0), Vector3(0.6, top, 0.6), "rock")
	column.box(Vector3(0.0, top - 0.1, 0.0), Vector3(landing.size.x, 0.2, landing.size.y), "rock")
	check(landing_fault(GpuReadback.faces(column.plain_mesh()), landing, top) != "", "a crown on a thin column fails the landing rule")
	var held := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	held.rock_mass(landing, top, "rock")
	held.mass_holds(landing, top, "rock")
	var bare: PackedVector3Array = GpuReadback.faces(whole.plain_mesh())
	check(holds_fault(GpuReadback.faces(held.plain_mesh()), bare, top) == "", "a rock mass with its holds passes the holds rule")
	check(holds_fault(bare, bare, top) != "", "a rock mass without holds fails the holds rule")

func frustum(m: RoomWaysBuilder.Mesher, base: Rect2, crown: Rect2, top: float) -> void:
	var lower: PackedVector3Array = RoomWaysBuilder.Mesher.mass_ring(base, 0.0, -0.2)
	var upper: PackedVector3Array = RoomWaysBuilder.Mesher.mass_ring(crown, 0.0, top)
	var middle := Vector3(crown.get_center().x, top * 0.5, crown.get_center().y)
	for k: int in range(lower.size()):
		var next: int = (k + 1) % lower.size()
		m.quad(lower[k], lower[next], upper[next], upper[k], ((lower[k] + upper[next]) * 0.5 - middle) * Vector3(1.0, 0.0, 1.0), "rock")
		m.triangle(Vector3(middle.x, top, middle.z), upper[k], upper[next], Vector3.UP, "rock")

func placed_faces(piece: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Vector3 in GpuReadback.faces(piece.mesh):
		out.append(piece.transform * p)
	return out

func landing_fault(faces: PackedVector3Array, landing: Rect2, top: float) -> String:
	var highest: float = -INF
	for p: Vector3 in faces:
		highest = maxf(highest, p.y)
	if absf(highest - top) > 0.01:
		return "the top is at %.3f, the landing at %.3f" % [highest, top]
	for group: PackedVector3Array in joined(faces):
		var crown := PackedVector3Array()
		var ground := AABB()
		var grounded: bool = false
		for i: int in range(0, group.size(), 3):
			var flat: bool = true
			for p: Vector3 in [group[i], group[i + 1], group[i + 2]]:
				flat = flat and absf(p.y - top) < 0.01
				if p.y <= 0.0:
					ground = ground.expand(p) if grounded else AABB(p, Vector3.ZERO)
					grounded = true
			if flat:
				crown.append_array([group[i], group[i + 1], group[i + 2]])
		if crown.is_empty():
			continue
		if not grounded:
			return "the crown is not joined to sides that reach the ground"
		if ground.position.x > landing.position.x or ground.end.x < landing.end.x or ground.position.z > landing.position.y or ground.end.z < landing.end.y:
			return "the sides meet the ground over %s, narrower than the landing %s" % [ground, landing]
		for spot: Vector2 in landing_spots(landing, RoomWaysBuilder.Mesher.MASS_CHAMFER):
			if not under_crown(crown, spot):
				return "the crown leaves the landing open at %s" % spot
		return ""
	return "nothing lies flat at the landing"

func landing_spots(landing: Rect2, chamfer: float) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var inner: Rect2 = landing.grow(-0.02)
	for i: int in range(9):
		for k: int in range(9):
			var spot := Vector2(lerpf(inner.position.x, inner.end.x, i / 8.0), lerpf(inner.position.y, inner.end.y, k / 8.0))
			var corner: float = minf(spot.x - landing.position.x, landing.end.x - spot.x) + minf(spot.y - landing.position.y, landing.end.y - spot.y)
			if corner >= chamfer + 0.03:
				spots.append(spot)
	return spots

func under_crown(crown: PackedVector3Array, spot: Vector2) -> bool:
	for i: int in range(0, crown.size(), 3):
		if inside(spot, Vector2(crown[i].x, crown[i].z), Vector2(crown[i + 1].x, crown[i + 1].z), Vector2(crown[i + 2].x, crown[i + 2].z)):
			return true
	return false

func inside(spot: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var area: float = (b - a).cross(c - a)
	if absf(area) < 0.000001:
		return false
	var u: float = (b - spot).cross(c - spot) / area
	var v: float = (c - spot).cross(a - spot) / area
	return u >= -0.0001 and v >= -0.0001 and 1.0 - u - v >= -0.0001

func holds_fault(faces: PackedVector3Array, bare: PackedVector3Array, top: float) -> String:
	var known: Dictionary = {}
	for p: Vector3 in bare:
		known[spot_key(p)] = true
	var extra := PackedVector3Array()
	for i: int in range(0, faces.size(), 3):
		if not (known.has(spot_key(faces[i])) and known.has(spot_key(faces[i + 1])) and known.has(spot_key(faces[i + 2]))):
			extra.append_array([faces[i], faces[i + 1], faces[i + 2]])
	var holds: Array[PackedVector3Array] = joined(extra)
	if holds.size() < 3:
		return "%d holds" % holds.size()
	for hold: PackedVector3Array in holds:
		var across := AABB(hold[0], Vector3.ZERO)
		for p: Vector3 in hold:
			across = across.expand(p)
		if across.size.x < HOLD_LEAST:
			return "a hold at %s is %.2f across, too small to read at play distance" % [across.get_center(), across.size.x]
	var low: float = INF
	var high: float = -INF
	for hold: PackedVector3Array in holds:
		var box := AABB(hold[0], Vector3.ZERO)
		for p: Vector3 in hold:
			box = box.expand(p)
		var middle: Vector3 = box.get_center()
		var face: float = front_at(bare, middle.x, middle.y)
		if face == INF:
			return "a hold at %s has no rock behind it" % middle
		if box.position.z > face - 0.05:
			return "a hold at %s does not stand out of the face at %.2f" % [middle, face]
		if box.end.z < face - 0.01:
			return "a hold at %s floats in front of the face at %.2f" % [middle, face]
		low = minf(low, middle.y)
		high = maxf(high, middle.y)
	if low > top / 3.0 or high < top * 2.0 / 3.0:
		return "the holds run only from %.2f to %.2f" % [low, high]
	return ""

func front_at(faces: PackedVector3Array, x: float, y: float) -> float:
	var front: float = INF
	var spot := Vector2(x, y)
	for i: int in range(0, faces.size(), 3):
		var a: Vector3 = faces[i]
		var b: Vector3 = faces[i + 1]
		var c: Vector3 = faces[i + 2]
		if not inside(spot, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)):
			continue
		var hit: Variant = Plane(a, b, c).intersects_ray(Vector3(x, y, -100.0), Vector3.BACK)
		if hit != null:
			front = minf(front, (hit as Vector3).z)
	return front

func spot_key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))

func joined(faces: PackedVector3Array) -> Array[PackedVector3Array]:
	var parent: Array[int] = []
	var first: Dictionary = {}
	for t: int in range(int(faces.size() / 3.0)):
		parent.append(t)
		for p: Vector3 in [faces[t * 3], faces[t * 3 + 1], faces[t * 3 + 2]]:
			var key: Vector3i = spot_key(p)
			if first.has(key):
				parent[root_of(parent, t)] = root_of(parent, int(first[key]))
			else:
				first[key] = t
	var groups: Dictionary = {}
	for t: int in range(parent.size()):
		var r: int = root_of(parent, t)
		if not groups.has(r):
			groups[r] = PackedVector3Array()
		var group: PackedVector3Array = groups[r]
		group.append_array([faces[t * 3], faces[t * 3 + 1], faces[t * 3 + 2]])
		groups[r] = group
	var out: Array[PackedVector3Array] = []
	for group: PackedVector3Array in groups.values():
		out.append(group)
	return out

func root_of(parent: Array[int], t: int) -> int:
	while parent[t] != t:
		parent[t] = parent[parent[t]]
		t = parent[t]
	return t

func material_checks() -> void:
	WayRules.use_rules(true)
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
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
		["stone", WayPalette.STONE, WayMaterial.STONE],
		["rock", RoomWaysBuilder.ROCK, WayMaterial.ROCK],
		["wood", WayPalette.WOOD, ""],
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
			check(same_hue(first_colour(face.mesh), spec[1]), "shaft rim face for %s takes %s vertex colour" % [spec[0], spec[0]])
			var mat := face.material_override as ShaderMaterial
			if str(spec[2]).is_empty():
				check(mat != null and colour_close(mat.get_shader_parameter("tint") as Color, PortalIcon.LANDING_WOOD)
					and int(mat.get_shader_parameter("detail_kind")) == Palette.DETAIL_TIMBER, "a wood-faced shaft rim keeps its timber landing's material")
			else:
				check(mat == WayMaterial.plain(Color.WHITE, str(spec[2])),
					"the rock of a %s shaft rim is drawn as the way's own rock pieces, its colour only in its vertex colours" % spec[0])
		icon.queue_free()

func colour_close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01

func same_hue(a: Color, b: Color) -> bool:
	return a.r > 0.0 and b.r > 0.0 and absf(a.g / a.r - b.g / b.r) < 0.01 and absf(a.b / a.r - b.b / b.r) < 0.01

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
	BakedFixture.bake_input(map)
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

func tree_fault(icon: PortalIcon) -> String:
	var trunk: MeshInstance3D = null
	var deck: MeshInstance3D = null
	for piece: MeshInstance3D in icon.pieces:
		var label: String = str(piece.get_meta("label", ""))
		if label == "RockFace" or label == "Rail":
			return "a %s" % label
		trunk = piece if label == "Trunk" else trunk
		deck = piece if label == "Landing" else deck
	if trunk == null or deck == null:
		return "no trunk or no landing"
	var wood: AABB = trunk.transform * trunk.mesh.get_aabb()
	var top: AABB = deck.transform * deck.mesh.get_aabb()
	if wood.position.y > 0.0 or wood.end.y < top.position.y:
		return "the trunk %s does not reach from the ground to the landing %s" % [wood, top]
	if absf(top.end.y - PortalIcon.LANDING_TOP) > 0.01:
		return "the landing is at %.3f" % top.end.y
	return ""

func tree_checks() -> void:
	for name: String in ["On the Branches of the Tree", "Top of a Webbed Tree", "Upon the Branches of Fir Trees", "Up in a Tree"]:
		check(WayMouth.named_up_a_tree(name), "%s is up a tree by its name" % name)
	for name: String in ["Grassy Coppice", "Beneath a Tall Pine Tree", "Upon a Mossy Rock", "Top of the Hill", "Among the Trees"]:
		check(not WayMouth.named_up_a_tree(name), "%s is not up a tree by its name" % name)
	for kind: String in WayShape.open_air_faced():
		var anchor: Dictionary = {WayMouth.OPEN_AIR: true, WayMouth.INTO_TREE: true}
		check(not WayMouth.rock_faced(kind, "up", anchor), "a %s up into a tree is never rock-faced" % kind)
		check(WayMouth.tree_faced(kind, "up", anchor), "a %s up into a tree under open sky is a trunk" % kind)
		var room: RoomWaysBuilder.Mesher = built_into_tree(kind)
		check(room.plain_mesh() == null and room.timber_mesh() != null, "a %s up into a tree draws a trunk in the room, no rock face" % kind)
		for open_air: bool in [true, false]:
			var icon := PortalIcon.new()
			root.add_child(icon)
			icon.build_shaft_rim({"way": "up", "kind": kind, "size": Vector2(2.4, 1.8), WayMouth.OPEN_AIR: open_air, WayMouth.INTO_TREE: true}, {}, "")
			var fault: String = tree_fault(icon)
			check(fault == "", "a %s up into a tree (open sky %s) has a trunk under its landing and no rock rim (%s)" % [kind, open_air, fault])
			icon.queue_free()
	model_rim_checks()
	var rooms: Dictionary = {"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2"}}, "2": {"cell": Vector3i(0, 0, 1), "name": "On the Branches of the Tree", "exits": {"down": "1"}},
		"3": {"cell": Vector3i(3, 0, 0), "exits": {"up": "4"}}, "4": {"cell": Vector3i(3, 0, 1), "name": "Upon a Mossy Rock", "exits": {"down": "3"}}}
	var map: MapCatalogue = made_up_catalogue(rooms)
	var rows: Dictionary = {}
	for id: String in rooms:
		rows[id] = {"look_sky": BakedRooms.OPEN}
	rows["1"]["exits"] = {"up": {"far_end": "2"}}
	rows["3"]["exits"] = {"up": {"far_end": "4"}}
	rows["2"]["exits"] = {"down": {"far_end": "1"}}
	BakedFixture.room_rows(map, rows)
	check(WayMouth.into_tree_of(map, "1", "up"), "a way up whose far room is named up a tree leads into a tree")
	check(not WayMouth.into_tree_of(map, "3", "up"), "a way up onto a rock does not lead into a tree")
	check(not WayMouth.into_tree_of(map, "2", "down"), "a way down never leads into a tree")
	rows["2"]["tree_model"] = TREE_PIECE
	rows["2"]["tree_platform"] = 4.79
	rows["4"]["tree_model"] = TREE_PIECE
	rows["4"]["tree_platform"] = 4.79
	BakedFixture.room_rows(map, rows)
	var into: Dictionary = WayMouth.tree_of(map, "1", "up")
	check(WayMouth.tree_model_of(into) == TREE_PIECE and float(into[WayMouth.TREE_PLATFORM]) == 4.79,
		"a way up into a lone room up a tree carries that room's tree model and platform (%s)" % into)
	check(WayMouth.tree_model_of(WayMouth.tree_of(map, "3", "up")).is_empty(), "a way up onto a rock carries no tree model")

const TREE_PIECE: String = "houses_treehouse"

func model_rim_checks() -> void:
	var mesh: Mesh = RoomTrees.model_mesh(TREE_PIECE, 4.79)
	if mesh == null:
		failed = true
		push_error("the tree model %s is not loaded" % TREE_PIECE)
		return
	var kinds: Array[String] = ["tree"]
	kinds.append_array(WayShape.open_air_faced())
	for kind: String in kinds:
		var icon := PortalIcon.new()
		root.add_child(icon)
		icon.build_shaft_rim({"way": "up", "kind": kind, "size": Vector2(2.4, 1.8), WayMouth.OPEN_AIR: true, WayMouth.INTO_TREE: true,
			WayMouth.TREE_MODEL: TREE_PIECE, WayMouth.TREE_PLATFORM: 4.79}, {}, "")
		var model := icon.get_node_or_null(RoomTrees.MODEL_NODE) as MeshInstance3D
		check(model != null and model.mesh == mesh, "the rim of a %s up into a lone room up a tree stands that room's tree model" % kind)
		check(icon.get_node_or_null("Trunk") == null and icon.get_node_or_null("RockFace") == null, "a %s rim with the tree model draws no bare trunk nor rock" % kind)
		if model != null:
			var box: AABB = mesh.get_aabb()
			var platform: Vector3 = model.transform * Vector3(box.get_center().x, box.position.y + 4.79, box.get_center().z)
			check(absf(platform.y - PortalIcon.LANDING_TOP) < 0.01, "the tree model's platform meets the landing (%.3f)" % platform.y)
			check((model.transform * Vector3(0.0, box.position.y, 0.0)).y < 0.0, "the tree model stands on the ground under the landing")
		icon.queue_free()
	var bare := PortalIcon.new()
	root.add_child(bare)
	bare.build_shaft_rim({"way": "up", "kind": "climb", "size": Vector2(2.4, 1.8), WayMouth.OPEN_AIR: true, WayMouth.INTO_TREE: false,
		WayMouth.TREE_MODEL: TREE_PIECE, WayMouth.TREE_PLATFORM: 4.79}, {}, "")
	check(bare.get_node_or_null(RoomTrees.MODEL_NODE) == null, "a way up that does not lead into a tree never stands a tree model")
	bare.queue_free()

func built_into_tree(kind: String) -> RoomWaysBuilder.Mesher:
	var anchor: Dictionary = {"way": kind, WayMouth.FINISH: WayMouth.NATURAL, WayMouth.SEED: 0,
		WayShape.REACH: WayShape.reach("up"), WayMouth.OPEN_AIR: true, WayMouth.INTO_TREE: true}
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(m, kind, "up", WayShape.size_of(anchor), RoomWays.material_for(kind, "", ["FIELD"]), "rock", false, anchor)
	return m
