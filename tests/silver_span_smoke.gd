# tier: fast
extends "res://tests/test_support.gd"

const GRID: float = 0.0001
const BOTTOM: float = -0.24

var failed: bool = false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	look_checks()
	round_checks()
	deck_checks()
	opening_checks()
	chain_checks()
	end_test(1 if failed else 0)


func look_checks() -> void:
	var rooms := TypedRead.dict(TypedRead.dict_of(JsonFile.cached(BridgeCatalogue.PATH)), "rooms")
	var hung := 0
	var plain := 0
	for key: String in rooms:
		if not PropLooks.bridge_model(key).is_empty():
			continue
		var clad := TypedRead.text(BridgeCatalogue.room(key), "material") == "silver-clad iron"
		var look := PropLooks.catalogue_look(key, "silver")
		check(look == (SilverSpan.LOOK if clad else "silver"), "%s: a silver bridge hangs from chains only where it is silver-clad iron: %s" % [key, look])
		check(PropLooks.catalogue_look(key, "iron") == "iron", "%s: an iron bridge stays iron" % key)
		hung += int(clad)
		plain += int(not clad)
	check(hung > 0 and plain > 0, "both kinds are in the catalogue (%d, %d)" % [hung, plain])


func round_checks() -> void:
	var fitting := MetalShape.new()
	fitting.turned(Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(0.2, 0.1), Vector2(0.3, 0.05), Vector2(0.4, 0.05)], [MetalShape.FOLDED, MetalShape.FOLDED, MetalShape.COLD_IRON], 12)
	smooth_checks(fitting.mesh(), Vector3.AXIS_Y, 6 * 12, "a turned fitting")
	var rail := MetalShape.new()
	for tone: Color in [MetalShape.FOLDED, MetalShape.COLD_IRON]:
		rail.rail(tone, Vector3.ZERO, 1.0, Vector2(0.04, 0.03), 10)
	smooth_checks(rail.mesh(), Vector3.AXIS_X, 2 * 2 * 10, "a rail")


func smooth_checks(mesh: Mesh, axis: int, wanted: int, what: String) -> void:
	faces_checks(mesh, what)
	var count := 0
	for surface: int in mesh.get_surface_count():
		var normals: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_NORMAL]
		for normal: Vector3 in normals:
			count += int(absf(normal[axis]) < 0.99)
	check(count == wanted, "%s is smooth round and crisp between its levels: %d corners of %d" % [what, count, wanted])


func deck_of(openings: Array[Vector3] = []) -> RoomObjectView:
	var deck := RoomObjectView.new()
	deck.openings = openings
	deck.build("bridge", SilverSpan.LOOK)
	return deck


func corners(mesh: Mesh) -> PackedVector3Array:
	var found := PackedVector3Array()
	for surface: int in mesh.get_surface_count():
		found.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	return found


func faces_checks(mesh: Mesh, what: String) -> void:
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var wrong := 0
		for i: int in range(0, order.size(), 3):
			var out := (points[order[i + 2]] - points[order[i]]).cross(points[order[i + 1]] - points[order[i]])
			if out.dot(normals[order[i]] + normals[order[i + 1]] + normals[order[i + 2]]) <= 0.0:
				wrong += 1
		check(wrong == 0, "%s, surface %d: %d of its faces look inward" % [what, surface, wrong])
		check(mesh.surface_get_material(surface) != null, "%s, surface %d has its metal" % [what, surface])


func deck_checks() -> void:
	var deck := deck_of()
	var pieces := deck.find_children("*", "MeshInstance3D", true, false)
	check(pieces.size() == 1, "the deck is one mesh before it is folded: %d" % pieces.size())
	var mesh := (pieces[0] as MeshInstance3D).mesh
	check(mesh.get_surface_count() == 2, "silver and iron are its two surfaces")
	faces_checks(mesh, "the deck")
	var half := ObjectBridges.DECK_LENGTH * 0.5
	var top := -INF
	for point: Vector3 in corners(mesh):
		check(absf(point.x) <= half + GRID and point.y >= BOTTOM - GRID, "the deck keeps its length and its depth: %s" % point)
		if point.y < SilverSpan.SLAT_BANDS[-1].y - 0.001:
			check(absf(point.x) <= SilverSpan.SEAT_END + GRID, "nothing under the slats reaches the bank: %s" % point)
		if absf(point.z) < SilverSpan.edge() - 0.2:
			top = maxf(top, point.y)
	check(absf(top) < GRID, "the walk is level with the floor: %f" % top)
	check(deck.find_children("*", "CollisionObject3D", true, false).is_empty(), "the deck adds no body to bump into")
	var folded := RoomObjectView.new()
	PropPrefabs.held().shape(folded, "silver_span_smoke", folded.build.bind("bridge", SilverSpan.LOOK))
	check(folded.get_child_count() == 2, "the deck is drawn in two batches: %d" % folded.get_child_count())
	folded.free()
	deck.free()


func opening_checks() -> void:
	check(SilverSpan.stations([]).size() == 2 * SilverSpan.HANGERS.size(), "a closed deck has a hanger at every station")
	var opening := Vector3(1.0, 4.0, 1.0)
	var feet := SilverSpan.stations([opening])
	check(feet.size() == 2 * SilverSpan.HANGERS.size() - 1, "an open side has no hanger in its way: %d" % feet.size())
	for foot: Vector3 in feet:
		check(foot.z < 0.0 or foot.x < opening.x or foot.x > opening.y, "no hanger stands in the opening: %s" % foot)


func chain_checks() -> void:
	var feet := SilverSpan.stations([])
	var rises := PackedFloat32Array()
	for i: int in feet.size():
		rises.append(3.65 + 0.1 * i)
	var mesh := SilverSpan.upper_mesh(feet, rises)
	faces_checks(mesh, "the chains")
	check(mesh.get_surface_count() == 2, "silver and iron are the chains' two surfaces")
	var points := corners(mesh)
	for i: int in feet.size():
		var low := INF
		var high := -INF
		for point: Vector3 in points:
			if Vector2(point.x - feet[i].x, point.z - feet[i].z).length() < 0.2:
				low = minf(low, point.y)
				high = maxf(high, point.y)
		check(absf(high - rises[i]) < GRID, "hanger %d ends at the ceiling over it: %.3f of %.3f" % [i, high, rises[i]])
		check(absf(low - SilverSpan.JOINT) < GRID, "hanger %d begins inside the collar of the rail: %.3f" % [i, low])
