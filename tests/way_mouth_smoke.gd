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
	shell_checks()
	surfaced_down_checks()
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

func surfaced_down_checks() -> void:
	var lift: float = 2.0
	var relief := PackedFloat32Array()
	relief.resize(ReliefMaths.LIFT_AT + 10)
	for i: int in range(9):
		relief[ReliefMaths.LIFT_AT + i] = lift
	for spec: Array in [["slope", "CAVERN", ""], ["climb", "CAVERN", ""], ["stairs", "CITY", "worked"]]:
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
		RoomWaysBuilder.build(view, way, "down", anchor)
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
