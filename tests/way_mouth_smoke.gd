# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

const DOWN_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb", "stairs", "winding", "slope", "tree"]
const CLIMBED: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb"]
const UP_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "hole", "climb"]

func run() -> void:
	for variant: int in range(WayMouth.SEEDS):
		for kind: String in DOWN_KINDS:
			down_checks(kind, variant)
	for kind: String in UP_KINDS:
		up_checks(kind)
	vine_checks()
	shell_checks()
	round_stairwell_checks()
	grand_stair_checks()
	surfaced_down_checks()
	outdoor_free_climb_checks()
	route_checks()
	end_test(1 if failed else 0)

func anchor_of(kind: String, variant: int, finish: String = WayMouth.NATURAL) -> Dictionary:
	return {"way": kind, WayMouth.FINISH: finish, WayMouth.SEED: variant, WayShape.REACH: WayShape.reach("up")}

func built(kind: String, direction: String, anchor: Dictionary) -> RoomWaysBuilder.Mesher:
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var material: String = RoomWays.material_for(kind, "", ["CAVERN"])
	RoomWaysBuilder.shape(m, kind, direction, WayShape.size_of(anchor), material, "rock", false, anchor)
	return m

func points_of(mesh: ArrayMesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh == null:
		return out
	for surface: int in range(mesh.get_surface_count()):
		out.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	return out

func vine_checks() -> void:
	for direction: String in ["up", "down"]:
		var anchor: Dictionary = anchor_of("climb", 0, WayMouth.FINISHED)
		var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(m, "climb", direction, WayShape.size_of(anchor), "vine", "worked", false, anchor)
		var reach: float = WayShape.reach_of(anchor, direction)
		var mesh: ArrayMesh = m.timber_mesh()
		check(mesh != null, "climbing vine %s has a stem" % direction)
		if mesh == null:
			continue
		var green: bool = false
		var colours: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for colour: Color in colours:
			if colour.g > colour.r * 1.6 and colour.g > colour.b:
				green = true
				break
		check(green, "climbing vine %s has green leaves" % direction)
		var bounds: AABB = mesh.get_aabb()
		check(bounds.position.y <= (0.01 if direction == "up" else -reach + 0.01), "vine reaches its foot")
		check(bounds.end.y >= (reach - 0.01 if direction == "up" else 0.65), "vine reaches the top and rises above the rim")

func down_checks(kind: String, variant: int) -> void:
	var anchor: Dictionary = anchor_of(kind, variant)
	var said: String = "%s down (variant %d)" % [kind, variant]
	var cut: Rect2 = WayShape.hole(anchor)
	var ring: PackedVector2Array = WayMouth.ring(cut, variant)
	var straight: String = ""
	for k: int in range(ring.size()):
		var run: float = 0.0
		var j: int = k
		while run < 1.0 and j < k + ring.size():
			run += ring[j % ring.size()].distance_to(ring[(j + 1) % ring.size()])
			j += 1
		var a: Vector2 = ring[k]
		var b: Vector2 = ring[j % ring.size()]
		var off: float = 0.0
		for i: int in range(k + 1, j):
			off = maxf(off, Geometry2D.get_closest_point_to_segment(ring[i % ring.size()], a, b).distance_to(ring[i % ring.size()]))
		if j > k + 1 and off < 0.008:
			straight = "from %s to %s (off %.3f)" % [a, b, off]
			break
	check(straight.is_empty(), "%s: the opening has no straight edge: %s" % [said, straight])
	var inside: int = 0
	for p: Vector2 in ring:
		if cut.grow(0.05).has_point(p):
			inside += 1
	check(inside == 0, "%s: the ring lies round the floor's whole cut (%d points inside it)" % [said, inside])
	var m: RoomWaysBuilder.Mesher = built(kind, "down", anchor)
	check(m.shaft_mesh() != null, "%s: a dark well down" % said)
	var stones: Array[Array] = WayMouth.stones(ring, PackedFloat32Array(), cut.get_center(), variant)
	check(stones.size() >= WayMouth.STONES_LEAST and stones.size() <= WayMouth.STONES_MOST, "%s: %d stones on its rim" % [said, stones.size()])
	for corners: Array in stones:
		var middle := Vector3.ZERO
		for p: Vector3 in corners:
			middle += p / 8.0
		var from: Vector2 = Vector2(middle.x, middle.z) - cut.get_center()
		check(absf(angle_difference(from.angle(), -PI / 2.0)) > WayMouth.GAP * 0.5, "%s: no stone in the gap toward the mouth: %s" % [said, middle])
		check(not cut.has_point(Vector2(middle.x, middle.z)), "%s: a stone stands on the rim, not in the opening: %s" % [said, middle])
	if kind in CLIMBED:
		var piece: AABB = AABB()
		var any: bool = false
		for mesh: ArrayMesh in [m.timber_mesh(), m.plain_mesh()]:
			for p: Vector3 in points_of(mesh):
				if cut.grow(1.3).has_point(Vector2(p.x, p.z)):
					piece = AABB(p, Vector3.ZERO) if not any else piece.expand(p)
					any = true
		check(any and piece.end.y >= 0.35 and piece.position.y <= -2.0,
			"%s: what one goes down by stands over the rim and goes down into the dark: %s" % [said, piece])

func up_checks(kind: String) -> void:
	var anchor: Dictionary = anchor_of(kind, 0)
	var said: String = "%s up" % kind
	var m: RoomWaysBuilder.Mesher = built(kind, "up", anchor)
	var h: float = WayShape.reach_of(anchor, "up")
	for mesh: ArrayMesh in [m.solid_mesh(), m.rough_mesh()]:
		check(mesh == null, "%s: no rock or stone block" % said)
	var plain: PackedVector3Array = points_of(m.plain_mesh())
	for p: Vector3 in plain:
		check(p.y < 0.2, "%s: nothing plain stands up (%s)" % [said, p])
	var piece: AABB = m.timber_mesh().get_aabb() if m.timber_mesh() != null else AABB()
	check(piece.position.y <= 0.35 and piece.end.y >= h - 0.35, "%s: a rope or ladder from the floor to its top (%.2f): %s" % [said, h, piece])
	check(minf(piece.size.x, piece.size.z) < 0.7, "%s: the piece is a rope or a ladder, not a block: %s" % [said, piece])

func shell_checks() -> void:
	for kind: String in ["ladder", "hole", "stairs", "slope"]:
		for finish: String in [WayMouth.NATURAL, WayMouth.FINISHED]:
			var anchor: Dictionary = anchor_of(kind, 3, finish)
			anchor["shell_cut"] = true
			var m: RoomWaysBuilder.Mesher = built(kind, "down", anchor)
			check(m.shaft_mesh() == null and m.dark_mesh() == null and m.edges == 0, "%s down in a %s shell room: no well, kerb or stones" % [kind, finish])
		var natural: Dictionary = anchor_of(kind, 3)
		natural["shell_cut"] = true
		var piece: RoomWaysBuilder.Mesher = built(kind, "down", natural)
		if kind == "slope":
			check(piece.ramps == 0 and piece.bare == 0 and piece.steps == 0, "a natural slope down in a shell: no ramp, no wedge")
	var built_stairs: RoomWaysBuilder.Mesher = built("stairs", "down", anchor_of("stairs", 0, WayMouth.FINISHED))
	check(built_stairs.shaft_mesh() != null and built_stairs.edges > 0, "stairs down in a built room: its straight well and kerb")

func grand_stair_checks() -> void:
	var anchor: Dictionary = anchor_of("winding", 0, WayMouth.FINISHED)
	anchor["size"] = [12.0, 12.0]
	var count: int = WayShape.grand_turn_steps()
	grand_height_checks()
	for side: String in ["up", "down"]:
		var up: bool = side == "up"
		var m := built("winding", side, anchor)
		var route := WayShape.route(anchor, side)
		check(m.steps == count and m.plain_mesh() != null, "full-sized marble flight " + side)
		check(route.size() == (count >> 1) + 2 and route[-1] == WayShape.mouth(anchor), "route reaches rim " + side)
		check(route[-3].x < 0.0 if up else route[-3].x > 0.0, "counterclockwise ascent " + side)
		for i: int in range(count >> 1):
			var at: Vector3 = route[-3 - i]
			check(is_equal_approx(Vector2(at.x, at.z).length(), 4.32), "walk between core and edge " + side)
			check(is_equal_approx(at.y, (i + 1 if up else -i) * WayShape.reach("up") / count), "walk on tread " + side)

func grand_height_checks() -> void:
	var per_turn: int = WayShape.grand_turn_steps()
	var tread: float = Grid.LEVEL_HEIGHT / per_turn
	for reach: float in [2.3, WayShape.reach("up"), Grid.LEVEL_HEIGHT]:
		check(WayShape.grand_steps(reach) == per_turn, "a grand stair no taller than a storey is one turn at %.2f m" % reach)
	var tall: float = Grid.LEVEL_HEIGHT * 2.0
	check(WayShape.grand_steps(tall) == per_turn * 2 and is_equal_approx(tall / WayShape.grand_steps(tall), tread),
		"two storeys are two turns on the same tread height")
	for side: String in ["up", "down"]:
		var anchor: Dictionary = anchor_of("winding", 0, WayMouth.FINISHED)
		anchor.merge({"size": [12.0, 12.0], WayShape.REACH: tall, "column": "below"}, true)
		var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(m, "winding", side, WayShape.size_of(anchor), "stone", "stone", false, anchor)
		var route := WayShape.route(anchor, side)
		check(m.steps == per_turn * 2, "tall flight has a tread for each step " + side)
		check(route.size() == per_turn + 2 and is_equal_approx(route[0].y, tread * (per_turn if side == "up" else 1 - per_turn)),
			"tall route walks one turn to the middle " + side)
		check(route[-1] == WayShape.mouth(anchor), "tall route reaches the same rim " + side)
		if side == "down":
			check(m.dark_mesh() == null, "a tall grand stair's well has no dark bottom")
			for p: Vector3 in points_of(m.shaft_mesh()):
				check(p.y > -WayMouth.COLUMN_COLLAR - 0.01, "a tall grand stair stands free below the well's collar")
			anchor[WayShape.REACH] = Grid.LEVEL_HEIGHT
			var short := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
			RoomWaysBuilder.shape(short, "winding", side, WayShape.size_of(anchor), "stone", "stone", false, anchor)
			check(short.dark_mesh() != null, "a one-storey grand stair keeps its lined well")
	grand_well_rail_checks()

func grand_well_rail_checks() -> void:
	var whole := Vector2(12.0, 12.0)
	var reach: float = Grid.LEVEL_HEIGHT * 2.0
	check(WayShape.grand_well_posts(whole, Grid.LEVEL_HEIGHT).is_empty(), "a one-turn grand stair has no well rail")
	var posts: PackedVector3Array = WayShape.grand_well_posts(whole, reach)
	var edge: float = whole.x / 2.0 + WayShape.opening_margin()
	var step: float = TAU / WayShape.grand_turn_steps()
	var off: float = fposmod(atan2(posts[0].x, -posts[0].z), TAU)
	check(off > step and is_equal_approx(fposmod(atan2(posts[-1].x, -posts[-1].z) + step, TAU), step),
		"the well rail runs from past the step-off round to the top tread")
	for i: int in range(posts.size()):
		check(Vector2(posts[i].x, posts[i].z).length() > edge, "a well rail post stands on the floor past the well's lip")
		if i > 0:
			check(posts[i].distance_to(posts[i - 1]) < edge * step * 1.05, "the well rail has no other gap")
	for p: Vector3 in [WayShape.grand_spoke(0.5, false), Vector3.FORWARD]:
		var at: float = atan2(p.x, -p.z)
		check(at >= 0.0 and at < off, "the walk onto the stair crosses the lip where no rail stands")

func round_stairwell_checks() -> void:
	check(WayShape.round_hole({"way": "winding"}), "winding stairwell down exit has a round hole")
	check(WayMouth.opening_finish(WayMouth.NATURAL, "down", {"way": "winding"}, false) == WayMouth.FINISHED, "a winding stair down in a natural room has a built round opening")
	check(WayMouth.opening_finish(WayMouth.NATURAL, "down", {"way": "winding", "shell_cut": true}, false) == WayMouth.NATURAL, "a winding stair the cave rock is cut for keeps the rock's edge")
	check(WayMouth.opening_finish(WayMouth.NATURAL, "down", {"way": "hole"}, false) == WayMouth.NATURAL, "a natural hole stays natural")
	check(WayMouth.opening_finish(WayMouth.NATURAL, "up", {"way": "winding"}, false) == WayMouth.NATURAL, "a way up keeps the room's finish")
	for straight: String in ["stairs", "ladder", "trapdoor", "slope"]:
		check(not WayShape.round_hole({"way": straight}), "%s down exit stays rectangular" % straight)
	for finish: String in [WayMouth.FINISHED, WayMouth.ROUGH]:
		var anchor: Dictionary = anchor_of("winding", 0, finish)
		var cut: Rect2 = WayShape.hole(anchor)
		var centre: Vector2 = cut.get_center()
		var radius: float = cut.size.x * 0.5
		var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(m, "winding", "down", WayShape.size_of(anchor), "stone", "stone", false, anchor)
		check(m.shaft_mesh() != null and m.dark_mesh() != null and m.edges > 0,
			"winding down in a %s room builds a round well, dark bottom and kerb" % finish)
		for p: Vector3 in points_of(m.shaft_mesh()):
			var d: float = Vector2(p.x, p.z).distance_to(centre)
			check(absf(d - radius) < 0.02, "winding shaft vertex in %s room lies on circle r=%.2f (got %.3f at %s)" % [finish, radius, d, p])
		for p: Vector3 in points_of(m.dark_mesh()):
			var d: float = Vector2(p.x, p.z).distance_to(centre)
			check(d <= radius + 0.02, "winding dark bottom vertex in %s room stays inside circle r=%.2f (got %.3f)" % [finish, radius, d])
	var col_anchor: Dictionary = anchor_of("winding", 0, WayMouth.FINISHED)
	col_anchor["facing_way"] = "arrow"
	col_anchor["column"] = "below"
	var cm := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	cm.height = WayShape.reach("down")
	WayMouth.opening(cm, "winding", "stone", "stone", col_anchor, true)
	check(cm.shaft_mesh() != null and cm.dark_mesh() == null, "open_through winding opening omits dark bottom cap")
	if cm.shaft_mesh() != null:
		var col_aabb: AABB = cm.shaft_mesh().get_aabb()
		check(absf(col_aabb.position.y + WayMouth.COLUMN_COLLAR) < 0.01,
			"open_through winding shaft stops at -COLUMN_COLLAR %.2f (got %.3f)" % [WayMouth.COLUMN_COLLAR, col_aabb.position.y])
	var stairs_anchor: Dictionary = anchor_of("stairs", 0, WayMouth.FINISHED)
	var stairs_cut: Rect2 = WayShape.hole(stairs_anchor)
	var sm := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(sm, "stairs", "down", WayShape.size_of(stairs_anchor), "stone", "stone", false, stairs_anchor)
	var stairs_pts: PackedVector3Array = points_of(sm.shaft_mesh())
	for corner: Vector2 in [stairs_cut.position, Vector2(stairs_cut.end.x, stairs_cut.position.y), stairs_cut.end,
			Vector2(stairs_cut.position.x, stairs_cut.end.y)]:
		var hit: bool = false
		for p: Vector3 in stairs_pts:
			if Vector2(p.x, p.z).distance_to(corner) < 0.01:
				hit = true
				break
		check(hit, "straight stairs shaft keeps rectangular corner %s" % corner)
	var hole := Rect2(1.9, -5.1, 3.2, 3.2)
	var around: Array[Rect2] = RoomFloor.floor_without([hole])
	var round_floor: Array = GroundProducer.flat_arrays(around, 0.0, [hole])
	var rect_floor: Array = GroundProducer.flat_arrays(around, 0.0)
	var c: Vector2 = hole.get_center()
	var r: float = hole.size.x * 0.5
	for sign_x: float in [-1.0, 1.0]:
		for sign_z: float in [-1.0, 1.0]:
			var probe := Vector2(c.x + sign_x * (r - 0.12), c.y + sign_z * (r - 0.18))
			check(flat_covers(round_floor, probe), "round floor cutout fills spandrel corner %s" % probe)
			check(not flat_covers(rect_floor, probe), "rectangular floor cutout leaves corner %s open" % probe)
	check(not flat_covers(round_floor, c), "round floor cutout stays open at stairwell centre")
	check(not flat_covers(round_floor, c + Vector2(r * 0.5, r * 0.5)), "round floor cutout stays open inside circle")

func flat_covers(arrays: Array, point: Vector2) -> bool:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idxs: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i: int in range(0, idxs.size(), 3):
		var a := Vector2(verts[idxs[i]].x, verts[idxs[i]].z)
		var b := Vector2(verts[idxs[i + 1]].x, verts[idxs[i + 1]].z)
		var c := Vector2(verts[idxs[i + 2]].x, verts[idxs[i + 2]].z)
		if Geometry2D.point_is_inside_triangle(point, a, b, c):
			return true
	return false

func surfaced_down_checks() -> void:
	var lift: float = 2.0
	var relief := PackedFloat32Array()
	relief.resize(ReliefMaths.LIFT_AT + 10)
	for i: int in range(9):
		relief[ReliefMaths.LIFT_AT + i] = lift
	for spec: Array in [["slope", "CAVERN", ""], ["climb", "CAVERN", ""], ["stairs", "CITY", "worked"], ["winding", "CITY", "worked"]]:
		var kind: String = str(spec[0])
		var view := MapRoomView.new()
		view.id = "surfaced_" + kind
		view.surfaced = true
		view.terrain = str(spec[1])
		view.masonry = str(spec[2])
		RoomGroundFacts.of(view).relief = relief
		root.add_child(view)
		var way := Node3D.new()
		view.add_child(way)
		var anchor: Dictionary = {
			"way": kind,
			"way_material": "earth" if kind == "slope" else "stone",
			WayShape.FOOT_BY: "plane",
			WayShape.REACH: 4.6,
		}
		RoomWaysBuilder.hang(view, way, RoomWaysBuilder.plan(view, way, "down", anchor), null)
		var well_node: MeshInstance3D = way.get_node_or_null("Well") as MeshInstance3D
		check(well_node != null and well_node.mesh != null, "surfaced %s down builds a well" % kind)
		if well_node != null and well_node.mesh != null:
			var aabb: AABB = well_node.mesh.get_aabb()
			var land_cut: Rect2 = WayShape.hole(anchor).grow(WayShape.opening_margin())
			check(aabb.end.y >= lift - 0.1,
				"surfaced %s down with foot_by=plane rises to drawn terrain %.2f (got %.2f)" % [kind, lift, aabb.end.y])
			check(aabb.position.x <= land_cut.position.x + 0.001 and aabb.end.x >= land_cut.end.x - 0.001
				and aabb.position.z <= land_cut.position.y + 0.001 and aabb.end.z >= land_cut.end.y - 0.001,
				"surfaced %s down well (%s) seals past the land cut (%s)" % [kind, aabb, land_cut])
		view.queue_free()

func route_checks() -> void:
	for kind: String in ["stairs", "slope", "winding", "ladder"]:
		for direction: String in ["up", "down"]:
			for reach: float in [0.75, WayShape.reach(direction), 9.2]:
				var anchor: Dictionary = anchor_of(kind, 0)
				anchor[WayShape.REACH] = reach
				var said: String = "%s %s, %.2f high" % [kind, direction, reach]
				var walk: PackedVector3Array = WayShape.route(anchor, direction)
				walk.resize(walk.size() - 1)
				check(absf(walk[0].y) <= reach + 0.01, "%s: the figure starts no further off than the far floor: %s" % [said, walk[0]])
				if kind == "ladder":
					continue
				var faces := PackedVector3Array()
				var m: RoomWaysBuilder.Mesher = built(kind, direction, anchor)
				for mesh: ArrayMesh in [m.solid_mesh(), m.rough_mesh(), m.timber_mesh(), m.plain_mesh()]:
					if mesh != null:
						faces.append_array(mesh.get_faces())
				for p: Vector3 in walk:
					if absf(p.y) < 0.01:
						continue
					var off: float = INF
					for k: int in range(0, faces.size(), 3):
						var hit: Variant = Geometry3D.segment_intersects_triangle(p + Vector3.UP * 20.0, p + Vector3.DOWN * 20.0,
							faces[k], faces[k + 1], faces[k + 2])
						if hit != null:
							off = minf(off, absf((hit as Vector3).y - p.y))
					check(off <= reach / RoomWaysBuilder.FLIGHT_STEPS + 0.1, "%s: the walk is on the drawn steps at %s (%.2f off)" % [said, p, off])

func outdoor_free_climb_checks() -> void:
	check(WayMouth.free_standing({"branch": "free"}), "branch=free is free-standing")
	check(WayMouth.free_standing({"support": {"kind": "none"}}), "support.kind=none is free-standing")
	check(not WayMouth.free_standing({"branch": "default", "support": {"kind": "tree"}}), "tree-supported climb is not free-standing")
	check(not WayMouth.free_standing({"branch": "default", "support": {"kind": "face"}}), "face-supported climb is not free-standing")
	check(not WayMouth.free_standing({"support": {"kind": "hang"}}), "hanging way is not free-standing")
	check(not WayMouth.free_standing({}), "empty anchor is not free-standing")

	var rooms: Dictionary = {}
	var rows: Dictionary = {}
	var cases: Array = [
		["outdoor_free_to_roofed", BakedRooms.OPEN, BakedRooms.ROOFED, {"indoor": true, "built": true}, {"branch": "free", "support": {"kind": "none"}}, true],
		["outdoor_free_to_underground", BakedRooms.OPEN, BakedRooms.UNDERGROUND, {"indoor": true}, {"branch": "free", "support": {"kind": "none"}}, true],
		["outdoor_free_to_wall_top", BakedRooms.OPEN, BakedRooms.OPEN, {"built": true, "earth_wall_top": true}, {"branch": "free", "support": {"kind": "none"}}, true],
		["outdoor_free_to_open", BakedRooms.OPEN, BakedRooms.OPEN, {}, {"branch": "free", "support": {"kind": "none"}}, true],
		["outdoor_free_support_only", BakedRooms.OPEN, BakedRooms.ROOFED, {"indoor": true}, {"support": {"kind": "none"}}, true],
		["indoor_free_keeps_rope", BakedRooms.ROOFED, BakedRooms.ROOFED, {"indoor": true}, {"branch": "free", "support": {"kind": "none"}}, false],
		["underground_free_keeps_rope", BakedRooms.UNDERGROUND, BakedRooms.UNDERGROUND, {"indoor": true}, {"branch": "free", "support": {"kind": "none"}}, false],
		["outdoor_supported_tree_to_aloft", BakedRooms.OPEN, BakedRooms.OPEN, {"aloft": true}, {"branch": "default", "support": {"kind": "tree"}}, false],
		["outdoor_supported_face_to_roofed", BakedRooms.OPEN, BakedRooms.ROOFED, {"indoor": true}, {"branch": "default", "support": {"kind": "face"}}, false],
	]
	for at: int in range(cases.size()):
		var near: String = str(500 + at * 2)
		var far: String = str(501 + at * 2)
		rooms[near] = {"cell": Vector3i(at * 3, 0, 0), "exits": {"up": far}}
		rooms[far] = {"cell": Vector3i(at * 3, 0, 1), "exits": {"down": near}}
		rows[near] = {"look_sky": cases[at][1], "natural_ground": true, "exits": {"up": {"far_end": far}}}
		var far_row: Dictionary = (cases[at][3] as Dictionary).duplicate()
		far_row["look_sky"] = cases[at][2]
		rows[far] = far_row
	var map: MapCatalogue = made_up_catalogue(rooms)
	BakedFixture.room_rows(map, rows)

	for at: int in range(cases.size()):
		var label: String = str(cases[at][0])
		var near: String = str(500 + at * 2)
		var anchor: Dictionary = (cases[at][4] as Dictionary).duplicate()
		anchor["way"] = "climb"
		anchor[WayShape.REACH] = WayShape.reach("up")
		var expect_rock: bool = bool(cases[at][5])
		var is_open: bool = WayMouth.open_air(map, near, "up", anchor)
		check_eq(is_open, expect_rock, "%s: open_air" % label)
		var sky: String = str(cases[at][1])
		var in_rock: bool = sky == BakedRooms.UNDERGROUND
		var masonry: String = "natural" if sky != BakedRooms.OPEN else "worked"
		var stamped: Dictionary = anchor.duplicate()
		stamped[WayMouth.FINISH] = WayShape.finish(false, masonry, in_rock, true)
		stamped[WayMouth.SEED] = WayMouth.seed_of(near, "up")
		stamped[WayMouth.OPEN_AIR] = is_open
		check_eq(WayMouth.rock_faced("climb", "up", stamped), expect_rock, "%s: rock_faced" % label)
		var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(m, "climb", "up", WayShape.size_of(stamped), "rock", "rock" if in_rock else "earth", false, stamped)
		if expect_rock:
			check(m.timber_mesh() == null, "%s: no hanging rope mesh" % label)
			check(m.plain_mesh() != null, "%s: draws rock face instead of rope" % label)
		else:
			check(m.timber_mesh() != null, "%s: keeps hanging rope mesh" % label)
			check(m.plain_mesh() == null, "%s: does not draw open-air rock face" % label)
