# tier: map
extends "res://tests/test_support.gd"

const SightSurface := preload("res://tools/lib/sight_surface.gd")
const HALF_RUN: float = 3.0
const RUN: float = 6.0
const PIECES: int = 12
const EYE_BACK: float = 5.0
const EYE_HIGH: float = 1.65
const BESIDE: Array[float] = [-1.7, -1.2, -0.6, 0.0, 0.6, 1.2, 1.7]
const HEIGHTS: Array[float] = [0.08, 0.3, 0.55, 0.8]
const OPEN_FLIGHTS: Array[Array] = [["95853", "95860"]]
const DUG_FLIGHTS: Array[Array] = [["5425", "5424"], ["5426", "5425"]]
const LONE_SECRET: String = "109560"
const DOORED: Array[Array] = [[LONE_SECRET, "109557"]]
const DOORWAY_HIGH: float = 3.4

class Sight:
	var foot: Vector3
	var head: Vector3
	var out: Vector3
	var across: Vector3
	var pieces: Array[MeshInstance3D] = []

var overlay: MapOverlay
var map: MapCatalogue
var shapes: Dictionary[Mesh, Array] = {}

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	map = loaded.catalogue
	overlay = loaded.overlay
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	for flight: Array in OPEN_FLIGHTS:
		in_front_of_the_line(str(flight[0]), str(flight[1]))
	for flight: Array in DOORED:
		steps_in_sight(str(flight[0]), str(flight[1]))
	for flight: Array in DUG_FLIGHTS:
		steps_in_sight(str(flight[0]), str(flight[1]))
		figures_climb(str(flight[0]), str(flight[1]))
	map.set_meta(RoomTiles.META, TileStore.new())
	WayRecords.forget(map)
	for flight: Array in OPEN_FLIGHTS:
		stand_behind(str(flight[0]), str(flight[1]))
	for flight: Array in OPEN_FLIGHTS:
		var lower: String = flight[0]
		var upper: String = flight[1]
		steps_in_sight(lower, upper)
		closed_round_the_run(lower, upper)
		open_from_above(lower, upper)
		figures_on_the_steps(lower, upper)
		policy.configure(map, {}, true)
		policy.visit(lower)
		policy.seen.erase(upper)
		dark_before_the_steps(lower, upper)
		policy.configure(map, {}, false)
	end_test(0)

func stand_behind(lower: String, upper: String) -> void:
	var file: WayRecords = WayRecords.of(map)
	for pair: Array in [[lower, "up"], [upper, "down"]]:
		var room: String = pair[0]
		var direction: String = pair[1]
		var record: Dictionary = TypedRead.dict(TypedRead.dict(file.rooms, room), direction)
		var place: Dictionary = (JSON.to_native(record["place"]) as Dictionary).duplicate(true)
		var way: Dictionary = place["ground_way"]
		var ends: Array[Vector3] = [way["a"], way["b"]]
		var low: Vector3 = ends[0] if ends[0].y < ends[1].y else ends[1]
		var high: Vector3 = ends[1] if ends[0].y < ends[1].y else ends[0]
		var toward: Vector3 = (Vector3(high.x, 0.0, high.z) - Vector3(low.x, 0.0, low.z)).normalized()
		if absf(StairLine.past(map.layout, lower, low, toward)) < 1.0:
			continue
		way["a"] = ends[0] + toward * HALF_RUN
		way["b"] = ends[1] + toward * HALF_RUN
		var line := PackedVector3Array()
		for k: int in range(PIECES + 1):
			line.append((way["a"] as Vector3).lerp(way["b"] as Vector3, float(k) / PIECES))
		way["profile"] = line
		record["place"] = JSON.from_native(place)

class StairLine:
	static func past(layout: MapLayout, id: String, at: Vector3, toward: Vector3) -> float:
		var rect: Rect2 = layout.rect_of(id)
		var middle := Vector3(rect.get_center().x * Grid.SIZE, at.y, -rect.get_center().y * Grid.SIZE)
		var half: float = (rect.size.x if absf(toward.x) > 0.5 else rect.size.y) * Grid.SIZE * 0.5
		return (at - middle).dot(toward) - half

func window_at(id: String) -> MapWindow:
	var window := MapWindow.new()
	window.radius = 1
	root.add_child(window)
	window.configure(map, overlay, id)
	window.settle_now()
	return window

func sight_of(window: MapWindow, lower: String) -> Sight:
	var up: Array[String] = ["up"]
	var way: Dictionary = TypedRead.dict(TypedRead.dict(RoomAnchors.placed_ways(map, lower, up), "up"), "ground_way")
	var points: PackedVector3Array = (way["profile"] as PackedVector3Array).duplicate()
	if points[0].y > points[-1].y:
		points.reverse()
	var sight := Sight.new()
	var off: Vector3 = RectIndex.units(window.origin)
	sight.foot = points[0] - off
	sight.head = points[-1] - off
	sight.out = Vector3(sight.head.x - sight.foot.x, 0.0, sight.head.z - sight.foot.z).normalized()
	sight.across = Vector3(-sight.out.z, 0.0, sight.out.x)
	var near := AABB(sight.foot, Vector3.ZERO).expand(sight.head).grow(EYE_BACK + 1.0)
	for node: Node in window.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.mesh != null and piece.is_visible_in_tree() and (piece.global_transform * piece.get_aabb()).intersects(near) and not under(piece, "WayLeaf"):
			sight.pieces.append(piece)
	return sight

func under(piece: Node, name: String) -> bool:
	var walk: Node = piece
	while walk != null:
		if str(walk.name).begins_with(name):
			return true
		walk = walk.get_parent()
	return false

func first_hit(sight: Sight, from: Vector3, to: Vector3) -> Dictionary:
	var nearest: Dictionary = {}
	for piece: MeshInstance3D in sight.pieces:
		if not (piece.global_transform * piece.get_aabb()).grow(0.01).intersects_segment(from, to):
			continue
		if not shapes.has(piece.mesh):
			shapes[piece.mesh] = SightSurface.shapes(piece.mesh)
		var culls := PackedInt32Array()
		for surface: int in piece.mesh.get_surface_count():
			culls.append(SightSurface.cull_of(piece.get_active_material(surface)))
		var typed: Array[TriangleMesh] = []
		typed.assign(shapes[piece.mesh])
		for hit: Dictionary in SightSurface.crossed(typed, culls, piece.global_transform, from, to):
			if piece.has_meta(RoomFaces.BLIND) and (to - from).dot(piece.get_meta(RoomFaces.BLIND) as Vector3) <= 0.0:
				continue
			if nearest.is_empty() or float(hit["along"]) < float(nearest["along"]):
				nearest = {"along": hit["along"], "at": hit["at"], "piece": piece}
	return nearest

func named(hit: Dictionary) -> String:
	if hit.is_empty():
		return "nothing"
	var piece: Node = hit["piece"]
	return "%s/%s" % [piece.get_parent().name, piece.name]

func steps_seen(sight: Sight) -> Array[String]:
	var hidden: Array[String] = []
	var eye: Vector3 = sight.foot - sight.out * EYE_BACK + Vector3.UP * EYE_HIGH
	for share: float in [0.1, 0.2, 0.35]:
		var at: Vector3 = sight.foot.lerp(sight.head, share)
		var hit: Dictionary = first_hit(sight, eye, eye + (at - eye) * 1.5)
		if hit.is_empty() or not under(hit["piece"] as Node, "GroundWay"):
			hidden.append("%d%% of the way up: %s" % [roundi(share * 100.0), named(hit)])
	return hidden

func in_front_of_the_line(lower: String, upper: String) -> void:
	var window: MapWindow = window_at(lower)
	var hidden: Array[String] = steps_seen(sight_of(window, lower))
	check(hidden.size() < 3, "today's stair %s to %s, before the line, is seen from below: %s" % [lower, upper, ", ".join(hidden)])
	window.free()

func steps_in_sight(lower: String, upper: String) -> void:
	var window: MapWindow = window_at(lower)
	var sight: Sight = sight_of(window, lower)
	if lower != LONE_SECRET:
		check(is_equal_approx((sight.head - sight.foot).dot(sight.out), RUN), "the stair %s to %s runs %.1f beyond the line" % [lower, upper, RUN])
	var hidden: Array[String] = steps_seen(sight)
	check(hidden.is_empty(), "nothing stands between the eye in %s and the steps to %s: %s" % [lower, upper, ", ".join(hidden)])
	window.free()

func closed_round_the_run(lower: String, upper: String) -> void:
	var window: MapWindow = window_at(lower)
	var sight: Sight = sight_of(window, lower)
	var open: Array[String] = []
	var rise: float = sight.head.y - sight.foot.y
	for back: float in [EYE_BACK, 2.0]:
		for aside: float in [-1.5, 0.0, 1.5]:
			var eye: Vector3 = sight.foot - sight.out * back + sight.across * aside + Vector3.UP * EYE_HIGH
			for beside: float in BESIDE:
				for high: float in HEIGHTS:
					var toward: Vector3 = (sight.foot + sight.across * beside + Vector3.UP * rise * high - eye).normalized()
					var hit: Dictionary = first_hit(sight, eye, eye + toward * 40.0)
					var end: Vector3 = eye + toward * ((RUN + back + 0.2) / toward.dot(sight.out))
					if end.y < sight.head.y - 0.1 and (hit.is_empty() or ((hit["at"] as Vector3) - sight.foot).dot(sight.out) > RUN + 0.1):
						open.append("%.1f beside, %.1f up from %.1f back, %.1f aside: %s" % [beside, rise * high, back, aside, named(hit)])
	check(open.is_empty(), "no hole beside or behind the steps from %s to %s: %d: %s" % [lower, upper, open.size(), "; ".join(open.slice(0, 4))])
	window.free()

func open_from_above(lower: String, upper: String) -> void:
	var window: MapWindow = window_at(upper)
	var sight: Sight = sight_of(window, lower)
	var covered: Array[String] = []
	var open: Array[String] = []
	for away: float in [2.0, EYE_BACK]:
		var eye: Vector3 = sight.head + sight.out * away + Vector3.UP * EYE_HIGH
		for share: float in [0.35, 0.55, 0.75, 0.9]:
			for beside: float in [-0.85, -0.4, 0.0, 0.4, 0.85]:
				var at: Vector3 = sight.foot.lerp(sight.head, share) + sight.across * beside
				at.y = sight.head.y
				var hit: Dictionary = first_hit(sight, eye, eye + (at - eye).normalized() * 40.0)
				var spot: String = "%.1f in, %.1f beside, from %.1f away" % [share * RUN, beside, away]
				if hit.is_empty():
					var toward: Vector3 = (at - eye).normalized()
					var at_line: Vector3 = eye + toward * ((sight.foot - eye).dot(sight.out) / toward.dot(sight.out))
					if at_line.y <= sight.foot.y or at_line.y > sight.foot.y + DOORWAY_HIGH:
						open.append(spot)
				elif under(hit["piece"] as Node, "TerrainSurface"):
					var depth: float = ((hit["at"] as Vector3) - sight.foot).dot(sight.out)
					if depth > 0.0:
						covered.append(spot)
	var layout: MapLayout = map.layout
	var cut: Array[Rect2] = LandHoles.room_well(map, upper, layout.storey_of(upper), window.origin, overlay.resolve(map, upper))
	var bare: Array[float] = []
	for share: float in [0.1, 0.5, 0.95]:
		var at: Vector3 = sight.foot.lerp(sight.head, share)
		if not cut.any(func(well: Rect2) -> bool: return well.has_point(Vector2(at.x, at.z))):
			bare.append(share * RUN)
	check(bare.is_empty(), "the land under the floor of %s is open over the steps too, but not %s in: %s" % [upper, bare, cut])
	check(covered.is_empty(), "the floor of %s is open over the steps down to %s: %d: %s" % [upper, lower, covered.size(), "; ".join(covered.slice(0, 4))])
	check(open.is_empty(), "no hole round the steps seen from %s down to %s: %d: %s" % [upper, lower, open.size(), "; ".join(open.slice(0, 4))])
	window.free()

func figures_climb(lower: String, upper: String) -> void:
	var window: MapWindow = window_at(upper)
	figures_stand(field_of(window), sight_of(window, lower), lower, upper)
	window.free()

func field_of(window: MapWindow) -> GroundField:
	var field := GroundField.new(map, null, window.views, Callable(), window.shaped)
	field.origin = window.origin
	return field

func figures_stand(field: GroundField, sight: Sight, lower: String, upper: String) -> void:
	var off: Array[String] = []
	for share: float in [0.35, 0.55, 0.75, 0.9]:
		for beside: float in [-0.85, 0.0, 0.85]:
			var at: Vector3 = sight.foot.lerp(sight.head, share) + sight.across * beside
			var stood: float = field.stand_y(at.x, at.z, sight.head.y, NAN)
			if not absf(stood - at.y) <= 0.05 or not absf(field.stand_y(at.x, at.z, stood, NAN) - at.y) <= 0.05:
				off.append("%.2f up, %.2f beside: %.2f, the step %.2f" % [share, beside, stood, at.y])
	check(off.is_empty(), "a figure over the opening in %s stands on the steps to %s: %d: %s" % [upper, lower, off.size(), "; ".join(off.slice(0, 4))])

func figures_on_the_steps(lower: String, upper: String) -> void:
	var window: MapWindow = window_at(upper)
	var sight: Sight = sight_of(window, lower)
	var field: GroundField = field_of(window)
	figures_stand(field, sight, lower, upper)
	var by: Vector3 = sight.foot.lerp(sight.head, 0.5) + sight.across * (StairRun.half() + 0.3)
	var kept: float = field.stand_y(by.x, by.z, sight.head.y, NAN)
	check(absf(kept - sight.head.y) <= 0.05, "beside the opening in %s a figure stands on the floor: %.2f, %.2f" % [upper, kept, sight.head.y])
	window.free()

func dark_before_the_steps(lower: String, upper: String) -> void:
	check(not map.drawn(upper), "%s is not found yet" % upper)
	var window: MapWindow = window_at(lower)
	var sight: Sight = sight_of(window, lower)
	var shown: Array[String] = []
	var eye: Vector3 = sight.foot - sight.out * EYE_BACK + Vector3.UP * EYE_HIGH
	for share: float in [0.2, 0.35]:
		var hit: Dictionary = first_hit(sight, eye, eye + (sight.foot.lerp(sight.head, share) - eye) * 1.5)
		if hit.is_empty() or not (hit["piece"] as Node).has_meta(RoomFaces.BLIND):
			shown.append(named(hit))
	check(shown.is_empty(), "while %s is not found the dark stands before the steps from %s: %s" % [upper, lower, ", ".join(shown)])
	check(window.find_children("StairPocket", "MeshInstance3D", true, false).is_empty(), "nothing of the way to %s is built before it is found" % upper)
	window.free()
