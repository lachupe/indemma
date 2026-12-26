# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const HUNG_KINDS: Array[String] = ["lamp", "torch", "vine", "shackles"]
const WEB_KINDS: Array[String] = ["cobweb", "cocoon"]
const SAMPLES: int = 6
const HEAD_SLACK: float = 0.02
const LEAST_WHERE_HELD: float = 1.0
const ROCK_CELL: float = 1.0
const PRESS_STEP: float = 0.05
const BRUSHED: float = RoomOccupants.PROP_CLEARANCE

var failed: bool = false
var rock: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("no --map= given: the whole-map check was skipped")
		end_test(0)
		return
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if loaded.error.is_empty():
		check_ways(loaded.catalogue, loaded.overlay)
		check_webs(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in HUNG_KINDS):
			ids.append(id)
	var found: Dictionary = {"pieces": 0, "rooms": {}, "reaching": 0, "unplaced": 0}
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		check_room(view, id, found)
		view.free()
	print("hung pieces on the map: %d rooms asked, %d pieces, %d reach into a way in %d rooms, %d of their props found no place" % [
		ids.size(), found["pieces"], found["reaching"], (found["rooms"] as Dictionary).size(), found["unplaced"]])
	check(int(found["pieces"]) > ids.size() / 3, "The rooms hang their pieces: %d in %d rooms" % [found["pieces"], ids.size()])
	check(int(found["reaching"]) == 0, "No hung piece reaches into the way through a side: %d do, in rooms %s" % [
		found["reaching"], str((found["rooms"] as Dictionary).keys())])

func check_room(view: MapRoomView, id: String, found: Dictionary) -> void:
	if not view.has_node("Props"):
		return
	var props: Node = view.get_node("Props")
	for name: Variant in props.get_meta("unplaced", []):
		found["unplaced"] += int(PropNames.kind_of(str(name)) in HUNG_KINDS)
	for child: Node in props.get_children():
		if bool(child.get_meta("pinned", false)):
			continue
		var at: Vector3 = (child as Node3D).position
		var side: int = (0 if at.x < 0.0 else 2) if absf(at.x) >= absf(at.z) else (1 if at.z < 0.0 else 3)
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		var gap: float = PropSlots.WIDE_OPENING_HALF if side < view.wide_sides.size() and view.wide_sides[side] else PropSlots.OPENING_HALF
		for node: Node in child.find_children("*", "MeshInstance3D", true, false):
			var drawn := node as MeshInstance3D
			if not drawn.has_meta("hung"):
				continue
			found["pieces"] += 1
			var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
			var along: float = box.get_center().dot(tangent)
			if view.open_sides[side] and absf(along) - absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5 < gap - 0.3:
				found["reaching"] += 1
				found["rooms"][id] = true
				print("in a way: room %s %s side %d, %.2f along, at %s" % [id, child.get_meta("kind", ""), side, along, str(at)])

func check_webs(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var found: Dictionary = {"rooms": 0, "shell": 0, "pieces": 0, "unplaced": 0, "reaching": 0, "in_rooms": {}, "off_side": {}, "bare": {}, "held_bare": {}, "flat": 0, "across": 0, "free": 0, "small": 0, "small_beside": {}, "pressable": {}, "outgrown": {}, "unhung": {}, "pinned": 0, "sizes": {}}
	for id: String in catalogue.room_table.ids():
		if not overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in WEB_KINDS):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		found["rooms"] += 1
		found["shell"] += int(view.has_meta(CaveRoomField.SHELL))
		rock = rock_of(view, catalogue, id)
		check_web_room(view, id, found)
		check_words(view, catalogue, overlay, id, found)
		view.free()
	print("webs on the map: %d rooms (%d cave shells), %d pieces, %d unplaced, %d in a walked line in %d rooms, %d rooms bare, %d of them with a measured hold, %d off the named side" % [
		found["rooms"], found["shell"], found["pieces"], found["unplaced"], found["reaching"], (found["in_rooms"] as Dictionary).size(),
		(found["bare"] as Dictionary).size(), (found["held_bare"] as Dictionary).size(), (found["off_side"] as Dictionary).size()])
	print("webs in the lane: %d flat on rock, %d across a way, %d hanging free, %d hand-placed pieces" % [found["flat"], found["across"], found["free"], found["pinned"]])
	print("web heights: %s, %d under %.1f m, in rooms with a free taller seat: %s" % [str(found["sizes"]), found["small"], LEAST_WHERE_HELD, str((found["small_beside"] as Dictionary).keys())])
	check((found["pressable"] as Dictionary).is_empty(), "A cocoon is small only where a full one pressed to the rock would still stand in a way: %s" % str((found["pressable"] as Dictionary).keys()))
	check((found["outgrown"] as Dictionary).is_empty(), "A drawn cocoon stays inside the room its seat is judged by: %s" % str(found["outgrown"]))
	check((found["small_beside"] as Dictionary).is_empty(), "A web is at least %.1f m high where a free seat of that size takes it: %s" % [LEAST_WHERE_HELD, str((found["small_beside"] as Dictionary).keys())])
	check(int(found["pieces"]) > 0, "Webs stand on the map: %d" % found["pieces"])
	check(int(found["reaching"]) == 0, "No web hangs a thread into the walked line of a way its words do not put it across: %d do, in rooms %s" % [
		found["reaching"], str((found["in_rooms"] as Dictionary).keys())])
	check((found["unhung"] as Dictionary).is_empty(), "Every web the words name hangs at least once where the rock holds one: %s" % str(found["unhung"]))
	check((found["held_bare"] as Dictionary).is_empty(), "No cave room whose rock holds a web draws none: %s" % str((found["held_bare"] as Dictionary).keys()))
	check((found["off_side"] as Dictionary).is_empty(), "A web the words put on a side hangs in that half of the room: %s" % str((found["off_side"] as Dictionary).keys()))

func check_web_room(view: MapRoomView, id: String, found: Dictionary) -> void:
	var props: Node = view.get_node_or_null("Props")
	var unplaced: int = 0
	var drawn_here: int = 0
	var field: CaveRoomField = CaveRoomField.of(view)
	if props != null:
		for name: Variant in props.get_meta("unplaced", []):
			unplaced += int(PropNames.kind_of(str(name)) in WEB_KINDS)
		var sided: Dictionary = {}
		var small: Array[Node3D] = []
		for child: Node in props.get_children():
			if str(child.get_meta("kind", "")) not in WEB_KINDS:
				continue
			drawn_here += 1
			var high: float = height_of(view, child as Node3D)
			var size: String = "%.1f" % high
			(found["sizes"] as Dictionary)[size] = int((found["sizes"] as Dictionary).get(size, 0)) + 1
			if high < LEAST_WHERE_HELD - HEAD_SLACK:
				small.append(child as Node3D)
			if not bool(PropNames.kind_row(str(child.get_meta("kind", ""))).get("spans", false)) and not bool(child.get_meta("pinned", false)):
				check_reach(view, id, child as Node3D, found)
				if high < RoomObjectView.COBWEB_HEIGHT - 0.2 and pressed_fits(view, child as Node3D, field):
					found["pressable"][id] = true
					print("cocoon small where a full one presses clear: room %s %.2f" % [id, high])
			found["pinned"] += int(bool(child.get_meta("pinned", false)))
			check_web(view, id, child as Node3D, field, found)
			if not bool(child.get_meta("pinned", false)):
				var name: String = str(child.get_meta("name", ""))
				var named: int = Grid.SIDES.find(PropNames.side_of(name))
				if named >= 0:
					sided[name] = bool(sided.get(name, false)) or (child as Node3D).position.dot(view.normals[named]) > 0.0
		check_sides(view, id, sided, found)
		found["small"] += small.size()
		for piece: Node3D in small:
			if taller_seat_free(view, piece):
				found["small_beside"][id] = true
				print("web small beside a free taller seat: room %s %s" % [id, str(piece.get_meta("name", ""))])
	var job: CaveWebSeats = CaveWebSeats.of(view)
	var holds: int = -1
	var worked: int = 0
	if job != null:
		job.wait_done()
		holds = job.seats.size()
		worked = job.work_usec
	found["pieces"] += drawn_here
	found["unplaced"] += unplaced
	if drawn_here == 0:
		found["bare"][id] = true
		if holds > 0:
			found["held_bare"][id] = true
	print("webroom %s shell %d pieces %d unplaced %d holds %d worked %d" % [id, int(view.has_meta(CaveRoomField.SHELL)), drawn_here, unplaced, holds, worked])

func check_words(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, id: String, found: Dictionary) -> void:
	var job: CaveWebSeats = CaveWebSeats.of(view)
	var props: Node = view.get_node_or_null("Props")
	if job == null or job.seats.is_empty() or props == null:
		return
	var drawn: Array = props.get_children().map(func(child: Node) -> String: return str(child.get_meta("name", "")))
	for name: String in overlay.room_props(catalogue, id):
		if PropNames.kind_of(name) in WEB_KINDS and name not in drawn:
			found["unhung"][id] = name
			print("web named and not hung: room %s %s" % [id, name])

func taller_seat_free(view: MapRoomView, piece: Node3D) -> bool:
	var job: CaveWebSeats = CaveWebSeats.of(view)
	if job == null or bool(piece.get_meta("pinned", false)):
		return false
	job.wait_done()
	var name: String = str(piece.get_meta("name", ""))
	var spec: Dictionary = PropNames.kind_row(str(piece.get_meta("kind", "")))
	var way: bool = str(spec.get("place", "edge")) == "span" or bool(spec.get("sided", false))
	var side: int = BakedRooms.SIDES.find(PropNames.side_of(name)) if way else -1
	var others: Array[Vector3] = PropSlots.occupied(view)
	for child: Node in piece.get_parent().get_children():
		if child != piece:
			var other := child as Node3D
			others.append_array(PropSlots.footprints(PropNames.kind_row(str(child.get_meta("kind", ""))), {"position": other.position, "yaw": other.rotation.y}))
	var all: Array[Dictionary] = job.seats
	job.seats = all.filter(func(seat: Dictionary) -> bool: return float(seat["height"]) >= LEAST_WHERE_HELD - HEAD_SLACK)
	var slot: Dictionary = CaveWebSeats.take(view, spec, others, side, "" if way else PropNames.side_of(name))
	job.seats = all
	return not slot.is_empty() and (side < 0 or (slot["position"] as Vector3).dot(view.normals[side]) > 0.0)

func check_reach(view: MapRoomView, id: String, piece: Node3D, found: Dictionary) -> void:
	for point: Vector3 in points_of(view, piece):
		var local: Vector3 = piece.transform.affine_inverse() * point
		if absf(local.x) > ObjectVariety.COCOON_HALF or absf(local.z) > ObjectVariety.COCOON_DEEP:
			found["outgrown"][id] = local
			return

func pressed_fits(view: MapRoomView, piece: Node3D, field: CaveRoomField) -> bool:
	var job: CaveWebSeats = CaveWebSeats.of(view)
	if job == null or not view.has_meta(CaveRoomField.SHELL):
		return false
	var spec: Dictionary = PropNames.kind_row(str(piece.get_meta("kind", "")))
	var radius: float = float(spec.get("footprint", 0.5))
	var others: Array[Vector3] = PropSlots.occupied(view)
	for child: Node in piece.get_parent().get_children():
		if child != piece:
			var other := child as Node3D
			others.append_array(PropSlots.footprints(PropNames.kind_row(str(child.get_meta("kind", ""))), {"position": other.position, "yaw": other.rotation.y}))
	var group := Node3D.new()
	view.add_child(group)
	var full: Node3D = null
	var fits: bool = false
	for seat: Dictionary in job.seats:
		if bool(seat["raised"]) or not is_equal_approx(float(seat["height"]), RoomObjectView.COBWEB_HEIGHT):
			continue
		var out: Vector3 = seat["out"]
		var from: Vector3 = seat["position"] - out * float(seat["behind"])
		if not RoomArea.dressing_of(view).clears_swing(from, radius) or not PropSlots.unoccupied(from, radius, others) \
				or PropSlots.in_stairwell(view, from, radius):
			continue
		if full == null:
			full = MapProps.place(group, spec, str(piece.get_meta("appearance", "")),
				{"position": from, "yaw": atan2(out.x, out.z), "side": -1, "measured": true, "hang_top": CaveWebSeats.EYE}, view)
		full.rotation.y = atan2(out.x, out.z)
		for step: int in range(roundi(BRUSHED / PRESS_STEP) + 1):
			full.position = from - out * (step * PRESS_STEP)
			if not stands_in_way(view, full, field):
				fits = shows(view, full)
				break
		if fits:
			break
	view.remove_child(group)
	group.free()
	return fits

func shows(view: MapRoomView, piece: Node3D) -> bool:
	for point: Vector3 in points_of(view, piece):
		if stand_off(point) > BRUSHED * 0.5:
			return true
	return false

func stands_in_way(view: MapRoomView, piece: Node3D, field: CaveRoomField) -> bool:
	var points: PackedVector3Array = points_of(view, piece)
	for side: int in range(mini(4, view.open_sides.size())):
		if not view.open_sides[side]:
			continue
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		for point: Vector3 in points:
			var height: float = point.y - (field.floor_at(point.x, point.z) if field != null else piece.position.y)
			if point.dot(normal) > 0.0 and height < PropSlots.HEAD_HEIGHT - HEAD_SLACK \
					and absf(point.dot(tangent)) < PropSlots.OPENING_HALF - PropSlots.WAY_SLACK and stand_off(point) > BRUSHED:
				return true
	return false

const CORNERS: Array[Vector3] = [Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)]

func check_sides(view: MapRoomView, id: String, sided: Dictionary, found: Dictionary) -> void:
	var job: CaveWebSeats = CaveWebSeats.of(view)
	if job != null:
		job.wait_done()
	for name: String in sided:
		var normal: Vector3 = view.normals[Grid.SIDES.find(PropNames.side_of(name))]
		if sided[name]:
			continue
		var could: bool = job.seats.any(func(seat: Dictionary) -> bool: return (seat["position"] as Vector3).dot(normal) > 0.0) if job != null \
			else CORNERS.any(func(corner: Vector3) -> bool: return corner.dot(normal) > 0.0 and MapProps.held_at(view, {"position": corner}))
		if could:
			found["off_side"][id] = true
		print("web off its side: room %s %s, could hang there %s" % [id, name, str(could)])

func points_of(view: MapRoomView, child: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for node: Node in child.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		if drawn.mesh == null:
			continue
		var into: Transform3D = NatureMeshes.relative_transform(drawn, view)
		var faces: PackedVector3Array = drawn.mesh.get_faces()
		for first: int in range(0, faces.size(), 3):
			var a: Vector3 = into * faces[first]
			var b: Vector3 = into * faces[first + 1]
			var c: Vector3 = into * faces[first + 2]
			var steps: int = clampi(ceili(maxf(a.distance_to(b), a.distance_to(c)) / 0.2), 1, SAMPLES)
			for i: int in range(steps + 1):
				for j: int in range(steps + 1 - i):
					points.append(a + (b - a) * (float(i) / steps) + (c - a) * (float(j) / steps))
	return points

func height_of(view: MapRoomView, child: Node3D) -> float:
	var points: PackedVector3Array = points_of(view, child)
	if points.is_empty():
		return 0.0
	var box := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	return box.size.y

func check_web(view: MapRoomView, id: String, child: Node3D, field: CaveRoomField, found: Dictionary) -> void:
	var name: String = str(child.get_meta("name", ""))
	var named: int = Grid.SIDES.find(PropNames.side_of(name))
	var points: PackedVector3Array = points_of(view, child)
	for side: int in range(4):
		if side >= view.open_sides.size() or not view.open_sides[side] or side == named:
			continue
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var nearest: float = INF
		var low: float = INF
		var most: float = 0.0
		var least: float = INF
		var seen: Dictionary = {}
		for point: Vector3 in points:
			var height: float = point.y - (field.floor_at(point.x, point.z) if field != null else child.position.y)
			var off: float = absf(point.dot(tangent))
			if point.dot(normal) <= 0.0 or height >= PropSlots.HEAD_HEIGHT - HEAD_SLACK or off >= PropSlots.OPENING_HALF - PropSlots.WAY_SLACK:
				continue
			var key := Vector3i((point * 20.0).round())
			if seen.has(key):
				continue
			seen[key] = true
			var stands: float = stand_off(point)
			most = maxf(most, stands)
			least = minf(least, stands)
			if stands > BRUSHED:
				nearest = minf(nearest, off)
				low = minf(low, height)
		if seen.is_empty():
			continue
		var how: String = "flat" if most <= BRUSHED else ("across" if least <= BRUSHED else "free")
		found[how] += 1
		print("web in the lane: room %s %s side %s %s, stands %.2f to %.2f off the rock, %.2f high, shell %s pinned %s" % [id, name, Grid.SIDES[side], how, least, most,
			height_of(view, child), str(view.has_meta(CaveRoomField.SHELL)), str(child.get_meta("pinned", false))])
		if nearest < INF:
			found["reaching"] += 1
			found["in_rooms"][id] = true
			print("web in a way: room %s %s side %s %.2f from the middle, %.2f high, at %s" % [id, name, Grid.SIDES[side], nearest, low, str(child.position)])

func rock_of(view: MapRoomView, catalogue: MapCatalogue, id: String) -> Dictionary:
	var cells: Dictionary = {}
	var layout: MapLayout = catalogue.layout
	var store: TileStore = TileStore.of(catalogue)
	if not view.has_meta(CaveRoomField.SHELL) or layout == null or not store.frame_of.has(id):
		return cells
	var points: PackedVector3Array = CaveWebSeats.new().drawn_rock(store, layout, id)
	var reach := Vector3.ONE * ROCK_CELL
	for first: int in range(0, points.size(), 3):
		var triangle: Array[Vector3] = [points[first], points[first + 1], points[first + 2]]
		var low: Vector3i = Vector3i(((triangle[0].min(triangle[1]).min(triangle[2]) - reach) / ROCK_CELL).floor())
		var high: Vector3i = Vector3i(((triangle[0].max(triangle[1]).max(triangle[2]) + reach) / ROCK_CELL).floor())
		for x: int in range(low.x, high.x + 1):
			for y: int in range(low.y, high.y + 1):
				for z: int in range(low.z, high.z + 1):
					var cell := Vector3i(x, y, z)
					if not cells.has(cell):
						cells[cell] = []
					(cells[cell] as Array).append(triangle)
	return cells

func stand_off(point: Vector3) -> float:
	var nearest: float = ROCK_CELL
	var behind: bool = false
	for triangle: Array in rock.get(Vector3i((point / ROCK_CELL).floor()), []):
		var a: Vector3 = triangle[0]
		var b: Vector3 = triangle[1]
		var c: Vector3 = triangle[2]
		var front: Vector3 = (c - a).cross(b - a)
		if front.is_zero_approx():
			continue
		var at: Vector3 = closest(point, a, b, c)
		var far: float = point.distance_to(at)
		if far < nearest - 0.001 or far < nearest + 0.001 and (point - at).dot(front) >= 0.0:
			nearest = far
			behind = (point - at).dot(front) < 0.0
	return 0.0 if behind else nearest

func closest(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	var on: Vector3 = p - normal * (p - a).dot(normal)
	if Geometry3D.ray_intersects_triangle(on + normal, -normal, a, b, c) != null:
		return on
	var best: Vector3 = Geometry3D.get_closest_point_to_segment(p, a, b)
	for edge: Array in [[b, c], [c, a]]:
		var other: Vector3 = Geometry3D.get_closest_point_to_segment(p, edge[0], edge[1])
		if p.distance_squared_to(other) < p.distance_squared_to(best):
			best = other
	return best
