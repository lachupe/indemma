# tier: map
extends "res://tests/test_support.gd"

const RAILED: String = "48"
const PLAIN_TRIED: int = 3
const SECTORS: int = 32
const KERB_AT: float = 0.07
const RAIL_AT: float = 0.91
const NEWEL_AT: float = 1.05
const FIGURE: Array[float] = [0.45, 1.0, 1.7]

var failed: bool = false
var hit_name: String = ""

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	DiscoveryPolicy.of(map).enabled = false
	var railed: Array[String] = []
	var plain: Array[String] = []
	for id: String in map.room_table.ids():
		var anchor: Dictionary = winding_down(map, id)
		if anchor.is_empty():
			continue
		if not WayShape.grand_well_posts(WayShape.size_of(anchor), WayShape.reach_of(anchor, "down")).is_empty():
			railed.append(id)
		elif map.layout.dims_of(id) == Vector2.ONE and not map.layout.ground.surfaced(id) \
				and str(anchor.get(WayShape.FOOT_BY, "")) != WayShape.FOOT_LAND:
			if plain.size() < PLAIN_TRIED:
				plain.append(id)
	check(RAILED in railed, "the stair down from %s has a rail round its well: %s" % [RAILED, railed])
	print("Stair landings: railed %s, single-cell %s" % [railed, plain])
	check(plain.size() >= 2, "single-cell winding stairs are found")
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, loaded.overlay, RAILED)
	window.settle_now()
	for id: String in railed + plain:
		landing(window.ladder.build_now(id, map.layout.frame_of(id)))
	window.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func winding_down(map: MapCatalogue, id: String) -> Dictionary:
	if not map.exits_of(id).has("down") or not BakedRooms.visible(map, id, "down"):
		return {}
	var anchor: Dictionary = RoomAnchors.placed_ways(map, id, ["down"] as Array[String]).get("down", {})
	if str(anchor.get("way", "")) != "winding" or not WayShape.drawn_room_end(anchor) or not WayShape.has_down_opening(anchor) \
			or WayShape.shell_cut(anchor) or not RoomAnchors.spiral(map, id).is_empty():
		return {}
	return anchor

func landing(view: MapRoomView) -> void:
	var anchor: Dictionary = view.anchors["exit:down"]
	var pieces: Node3D = view.stair_frames.get("down")
	check(pieces != null, "%s: its way down is built" % view.id)
	if pieces == null:
		return
	var stair := pieces.get_node("Way") as Node3D
	check(stair.global_transform.is_equal_approx(RoomGroundFrame.ground_node(view).global_transform * WayShape.frame("down", anchor)), "%s: the stair turns round the axis its records name" % view.id)
	var built: Array[Array] = []
	for node: Node in pieces.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh != null:
			built.append(solid(node as MeshInstance3D, stair))
	var whole: Vector2 = WayShape.size_of(anchor)
	var reach: float = WayShape.reach_of(anchor, "down")
	var posts: PackedVector3Array = WayShape.grand_well_posts(whole, reach)
	var rim: float = WayShape.hole(anchor).size.x * 0.5
	centred(view.id, "kerb", built, rim, KERB_AT, false)
	var kerb_open: Array[int] = open_sectors(built, rim, KERB_AT)
	check(one_run(kerb_open), "%s: the kerb opens in one place: %s" % [view.id, kerb_open])
	var route: PackedVector3Array = WayShape.route(anchor, "down")
	check(crossing(route, rim) in kerb_open, "%s: the kerb opens where one steps off: %d of %s" % [view.id, crossing(route, rim), kerb_open])
	if not posts.is_empty():
		var rail_open: Array[int] = open_sectors(built, rim, RAIL_AT)
		check(rail_open == kerb_open, "%s: rail and kerb open in the same place: %s and %s" % [view.id, rail_open, kerb_open])
		centred(view.id, "newel", built, whole.x * 0.5 * 0.21, NEWEL_AT, true)
		var newel: Vector3 = first_hit(built, Vector3(0.03, 3.0, 0.05), Vector3(0.03, -1.0, 0.05))
		check(newel.y > RAIL_AT, "%s: the newel stands as high as the handrail that ends on it: %.2f" % [view.id, newel.y])
		var end: Vector3 = first_hit(built, spoke(0) * (whole.x * 0.5 * 0.21 + 0.05) + Vector3.UP * 2.0, spoke(0) * (whole.x * 0.5 * 0.21 + 0.05))
		check(end.y > RAIL_AT and end.y <= newel.y, "%s: the handrail ends on the newel: %.2f under %.2f" % [view.id, end.y, newel.y])
	for i: int in range(1, route.size()):
		for high: float in FIGURE:
			var hit: Vector3 = first_hit(built, route[i - 1] + Vector3.UP * high, route[i] + Vector3.UP * high)
			check(is_inf(hit.x), "%s: the walk up is clear %.2f over the tread from %s: %s of %s" % [view.id, high, route[i - 1], hit, hit_name])

func centred(id: String, what: String, built: Array[Array], radius: float, high: float, inward: bool) -> void:
	for quarter: int in [1, 2, 3]:
		var out: Vector3 = spoke(quarter * SECTORS / 4 + 0.47)
		var from: Vector3 = out * radius * (1.9 if inward else 0.9)
		var hit: Vector3 = first_hit(built, from + Vector3.UP * high, out * radius * (0.0 if inward else 1.3) + Vector3.UP * high)
		var stands: float = Vector2(hit.x, hit.z).length()
		check(absf(stands - radius) < 0.05, "%s: the %s stands %.2f round the stair's axis: %.2f of %s" % [id, what, radius, stands, hit_name])

func spoke(k: float) -> Vector3:
	return WayShape.grand_spoke(k, false)

func solid(node: MeshInstance3D, stair: Node3D) -> Array:
	return [(stair.global_transform.affine_inverse() * node.global_transform) * node.mesh.get_faces(), str(stair.get_path_to(node))]

func first_hit(solids: Array[Array], from: Vector3, to: Vector3) -> Vector3:
	var found := Vector3.INF
	hit_name = ""
	for one: Array in solids:
		var faces: PackedVector3Array = one[0]
		for i: int in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2])
			if hit != null and (is_inf(found.x) or from.distance_squared_to(hit) < from.distance_squared_to(found)):
				found = hit
				hit_name = one[1]
	return found

func open_sectors(built: Array[Array], rim: float, high: float) -> Array[int]:
	var found: Array[int] = []
	for k: int in SECTORS:
		var out: Vector3 = spoke(k + 0.47)
		if is_inf(first_hit(built, out * (rim * 0.97) + Vector3.UP * high, out * (rim + 0.6) + Vector3.UP * high).x):
			found.append(k)
	return found

func one_run(found: Array[int]) -> bool:
	var starts: int = 0
	for k: int in found:
		starts += int(not posmod(k - 1, SECTORS) in found)
	return starts == 1 and found.size() < SECTORS / 4

func crossing(route: PackedVector3Array, rim: float) -> int:
	for i: int in range(1, route.size()):
		var a := Vector2(route[i - 1].x, route[i - 1].z)
		var b := Vector2(route[i].x, route[i].z)
		if a.length() > rim or b.length() < rim:
			continue
		var at: Vector2 = a.lerp(b, Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, rim)) if b.length() > rim else b
		return floori(fposmod(atan2(at.x, -at.y), TAU) / TAU * SECTORS)
	return -1
