# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const MapSource = preload("res://tests/map_source.gd")
const FIRST: Array = [["111187", 1], ["111188", 1]]
const REACH: float = 160.0

func run() -> void:
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if result.error.is_empty():
		census(result.catalogue, result.overlay)

func ways_of(catalogue: MapCatalogue) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var found: Array[Array] = []
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			var far: String = str(face.get("far", ""))
			var window: Dictionary = TypedRead.dict(face, "window")
			if side < 0 or not TypedRead.flag(face, "exit") or not window.has("at") or not window.has("width") or not layout.room_table.has(far) \
					or (layout.frame_of(far) == layout.frame_of(id) and catalogue.drawn(far)) \
					or HouseDoor.kept_from(catalogue, row, id) or WayRecords.side_concealed(catalogue, id, Grid.SIDES[side]):
				continue
			found.append([id, side, far, window, WayRecords.shuts(row)])
	return found

func census(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	hidden(catalogue)
	gather(catalogue, overlay)
	var ways: Array[Array] = ways_of(catalogue)
	var ordered: Array[Array] = []
	for first: Array in FIRST:
		ordered.append_array(ways.filter(func(way: Array) -> bool: return way[0] == first[0] and way[1] == first[1]))
	var away := func(way: Array) -> bool: return catalogue.layout.frame_of(way[2]) != catalogue.layout.frame_of(way[0]) \
		and not OutdoorWays.open_land(catalogue, way[2]) and SidePieces.drawer_of(catalogue, way[0], way[1]) == "bake"
	ordered.append_array(ways.filter(func(way: Array) -> bool: return away.call(way) and not ordered.has(way)))
	var claimed: int = ordered.size()
	ordered.append_array(ways.filter(func(way: Array) -> bool: return not ordered.has(way)))
	print("WAYS %d claimed %d" % [ordered.size(), claimed])
	var started: int = Time.get_ticks_msec()
	var done: int = 0
	var window: MapWindow = null
	var at_room: String = ""
	var picked: bool = false
	var sums: Dictionary = {}
	for way: Array in ordered:
		if Time.get_ticks_msec() - started > 600000:
			break
		var id: String = way[0]
		var side: int = way[1]
		if id != at_room:
			if window != null:
				window.free()
			window = MapWindow.new()
			window.radius = 1
			root.add_child(window)
			window.configure(catalogue, overlay, id)
			window.build_all_pending()
			window.update_boundaries()
			at_room = id
		done += 1
		var view: MapRoomView = window.views.get(id)
		if view == null:
			continue
		var seen: Array[Dictionary] = look(window, catalogue, view, side, way[3], id == FIRST[0][0] or id == FIRST[1][0])
		var old_dark: bool = BakedRooms.sky(catalogue, id) == BakedRooms.UNDERGROUND and not MapRoomView.looks_out(catalogue, id, side)
		var before: Dictionary = seen[1] if old_dark else seen[2]
		var was: bool = int(before.get("surround", 0)) + int(before.get("other", 0)) >= 5
		var is_now: bool = int(seen[0].get("surround", 0)) + int(seen[0].get("other", 0)) >= 5
		var group: String = "claimed" if done <= claimed else "rest"
		var sum: Array = sums.get(group, [0, 0, 0, 0, 0])
		sum[0] += 1
		sum[1] += int(was)
		sum[2] += int(is_now)
		sum[3] += int(int(before.get("surround", 0)) >= 5)
		sum[4] += int(int(seen[0].get("surround", 0)) >= 5)
		sums[group] = sum
		var ways_read: BakedEdges = BakedEdges.of(catalogue)
		var depth: float = SidePieces.of(ways_read).wall_face_depths(ways_read, id, side, view.normals[side]).x
		print("WAY %s %s far=%s before=%s after=%s wall=%.2f" % [id, Grid.SIDES[side], way[2], str(before), str(seen[0]), depth])
		if done % 25 == 0 or done == claimed:
			print("SUM at %d [ways, wall before, wall after, land before, land after] %s" % [done, str(sums)])
		if not picked and id != FIRST[0][0] and id != FIRST[1][0] and group == "claimed" \
				and int(before.get("surround", 0)) >= 6 and int(seen[0].get("blind", 0)) >= 6 and catalogue.layout.frame_of(id) != &"space:rivendell-2":
			picked = true
			print("PICK other %s %d" % [id, side])
	if window != null:
		window.free()
	print("SUM end %s" % str(sums))
	print("DONE %d of %d" % [done, ordered.size()])
	check(done > 0, "no way was looked at")

func hidden(catalogue: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	for id: String in catalogue.layout.room_table.ids():
		if not catalogue.drawn(id):
			continue
		for side: int in 4:
			var far: String = ""
			for target: Variant in catalogue.known_targets(id, Grid.SIDES[side]):
				far = str(target)
			if not WayRecords.side_concealed(catalogue, id, Grid.SIDES[side]) or SidePieces.drawer_of(catalogue, id, side) != "bake":
				continue
			policy.learn(id, Grid.SIDES[side])
			var found: bool = not (MapRoomView.level_step(catalogue, id, side).get("blind", []) as Array).is_empty()
			policy.configure(catalogue, {}, true)
			if found:
				print("PICK hidden %s %d" % [id, side])
				policy.configure(catalogue, {}, false)
				return
	policy.configure(catalogue, {}, false)

func gather(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	for way: Array in FIRST:
		var window := MapWindow.new()
		window.radius = 1
		root.add_child(window)
		window.configure(catalogue, overlay, way[0])
		window.build_all_pending()
		var frame: StringName = catalogue.layout.frame_of(way[0])
		var longest: int = 0
		var clock: int = Time.get_ticks_usec()
		var state: Dictionary = InstanceSurround.gather_begin(catalogue, overlay, window, frame, window.surround_storey(way[0]), "probe")
		longest = Time.get_ticks_usec() - clock
		var whole: int = longest
		clock = Time.get_ticks_usec()
		InstanceSurround.gather_some(state, -1)
		whole += Time.get_ticks_usec() - clock
		clock = Time.get_ticks_usec()
		InstanceSurround.gather_end(state)
		whole += Time.get_ticks_usec() - clock
		print("GATHER %s begin_usec=%d whole_usec=%d" % [way[0], longest, whole])
		window.free()

func look(window: MapWindow, catalogue: MapCatalogue, view: MapRoomView, side: int, row: Dictionary, loud: bool) -> Array[Dictionary]:
	var normal: Vector3 = view.normals[side]
	var along: Vector3 = Vector3(-normal.z, 0.0, normal.x).abs()
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var centre: float = MapRoomView.opening_centre(catalogue.layout, SidePieces.of(ways), ways, view.id, view.id, side, row)
	var half: float = float(row["width"]) * 0.5
	var high: float = float(row.get("height", 3.0))
	var nodes: Array[Node] = window.find_children("*", "MeshInstance3D", true, false)
	var tally: Dictionary = {}
	var plain: Dictionary = {}
	var without: Dictionary = {}
	for across: float in [-0.6, 0.0, 0.6]:
		for up: float in [0.4, 1.4, 2.4]:
			var mid: Vector3 = view.global_position + normal * (Grid.SIZE / 2) + along * (centre + across * half)
			var aim: Vector3 = mid + Vector3.UP * minf(up, high - 0.25)
			var eye: Vector3 = view.global_position + normal * (Grid.SIZE / 2 - 3.0) + along * centre + Vector3.UP * 1.7
			var to: Vector3 = eye + eye.direction_to(aim) * REACH
			var past: float = eye.distance_to(aim) - 0.6
			var hits: Array[Array] = []
			var flat: Array[Array] = []
			for node: Node in nodes:
				var piece := node as MeshInstance3D
				var path: String = str(window.get_path_to(piece))
				if piece.mesh == null or not piece.is_visible_in_tree() or path.containsn("door") or path.containsn("leaf"):
					continue
				var into: Transform3D = piece.global_transform.affine_inverse()
				var box: AABB = piece.global_transform * piece.get_aabb()
				if not box.grow(0.01).intersects_segment(eye, to):
					continue
				var hit: Dictionary = GpuReadback.triangles(piece.mesh).intersect_segment(into * eye, into * to)
				if hit.is_empty():
					continue
				var far_off: float = eye.distance_to(piece.global_transform * (hit["position"] as Vector3))
				var lift: float = 0.0
				if piece.has_meta(RoomFaces.BLIND):
					lift = float((piece.material_override as ShaderMaterial).get_shader_parameter("lift"))
				if far_off > past:
					var kind: String = "blind" if piece.has_meta(RoomFaces.BLIND) else "surround" if window.surround.is_ancestor_of(piece) else "other"
					flat.append([far_off - eye.distance_to(aim), kind, path])
					hits.append([far_off - eye.distance_to(aim) - lift / maxf(absf(eye.direction_to(aim).dot(normal)), 0.1), kind, path])
			hits.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			var first: String = "nothing" if hits.is_empty() else str(hits[0][1])
			tally[first] = int(tally.get(first, 0)) + 1
			flat.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			var unlifted: String = "nothing" if flat.is_empty() else str(flat[0][1])
			plain[unlifted] = int(plain.get(unlifted, 0)) + 1
			var solid: Array = hits.filter(func(hit: Array) -> bool: return str(hit[1]) != "blind")
			var behind: String = "nothing" if solid.is_empty() else str(solid[0][1])
			without[behind] = int(without.get(behind, 0)) + 1
			if loud and across == 0.0:
				print("RAY %s up=%.1f %s" % [view.id, up, str(hits.slice(0, 3))])
	return [tally, plain, without]
