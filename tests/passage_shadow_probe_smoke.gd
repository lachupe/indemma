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
	var ways: Array[Array] = ways_of(catalogue)
	var ordered: Array[Array] = []
	for first: Array in FIRST:
		ordered.append_array(ways.filter(func(way: Array) -> bool: return way[0] == first[0] and way[1] == first[1]))
	ordered.append_array(ways.filter(func(way: Array) -> bool: return not ordered.has(way)))
	print("WAYS %d" % ordered.size())
	var started: int = Time.get_ticks_msec()
	var done: int = 0
	var window: MapWindow = null
	var at_room: String = ""
	var picked: bool = false
	for way: Array in ordered:
		if Time.get_ticks_msec() - started > 1500000:
			break
		var id: String = way[0]
		var side: int = way[1]
		var far: String = way[2]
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
		var layout: MapLayout = catalogue.layout
		var high: float = float((way[3] as Dictionary).get("height", 0.0))
		var line: String = "WAY %s %s far=%s frame=%s>%s sky=%s>%s open_land=%s beside=%s shuts=%s drawer=%s" % [id, Grid.SIDES[side], far,
			layout.frame_of(id), layout.frame_of(far), BakedRooms.sky(catalogue, id), BakedRooms.sky(catalogue, far),
			OutdoorWays.open_land(catalogue, far), MapRoomView.room_beside(catalogue, id, side, high), way[4], SidePieces.drawer_of(catalogue, id, side)]
		if view == null:
			print(line + " noview")
			continue
		var step: Dictionary = view.side_steps[side]
		var level: Dictionary = MapRoomView.level_step(catalogue, id, side)
		line += " face=%s rise=%.2f blind=%d openings=%d" % [bool(step.get("face", false)), float(step.get("rise", 0.0)),
			(level.get("blind", step.get("blind", [])) as Array).size(), (level.get("openings", step.get("openings", [])) as Array).size()]
		var old_dark: bool = BakedRooms.sky(catalogue, id) == BakedRooms.UNDERGROUND and not MapRoomView.looks_out(catalogue, id, side)
		var seen: Array[Dictionary] = look(window, view, side, way[3], id == FIRST[0][0] or id == FIRST[1][0])
		var before: Dictionary = seen[0] if old_dark else seen[1]
		var clock: int = Time.get_ticks_usec()
		MapRoomView.level_step(catalogue, id, side)
		print(line + " usec=%d before=%s after=%s" % [Time.get_ticks_usec() - clock, str(before), str(seen[0])])
		if not picked and not old_dark and id != FIRST[0][0] and id != FIRST[1][0] and SidePieces.drawer_of(catalogue, id, side) == "bake" \
				and int(before.get("surround", 0)) >= 6 and int(seen[0].get("blind", 0)) >= 6 and layout.frame_of(id) != &"space:rivendell-2":
			picked = true
			print("PICK other %s %d" % [id, side])
	if window != null:
		window.free()
	print("DONE %d of %d" % [done, ordered.size()])
	hidden(catalogue)
	gather(catalogue, overlay)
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

func look(window: MapWindow, view: MapRoomView, side: int, row: Dictionary, loud: bool) -> Array[Dictionary]:
	var normal: Vector3 = view.normals[side]
	var along: Vector3 = Vector3(-normal.z, 0.0, normal.x).abs()
	var catalogue: MapCatalogue = view.catalogue_of()
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var centre: float = MapRoomView.opening_centre(catalogue.layout, SidePieces.of(ways), ways, view.id, view.id, side, row)
	var half: float = float(row["width"]) * 0.5
	var high: float = float(row.get("height", 3.0))
	var nodes: Array[Node] = window.find_children("*", "MeshInstance3D", true, false)
	var tally: Dictionary = {}
	var without: Dictionary = {}
	for across: float in [-0.6, 0.0, 0.6]:
		for up: float in [0.4, 1.4, 2.4]:
			var mid: Vector3 = view.global_position + normal * (Grid.SIZE / 2) + along * (centre + across * half)
			var aim: Vector3 = mid + Vector3.UP * minf(up, high - 0.25)
			var eye: Vector3 = view.global_position + normal * (Grid.SIZE / 2 - 3.0) + along * centre + Vector3.UP * 1.7
			var to: Vector3 = eye + eye.direction_to(aim) * REACH
			var past: float = eye.distance_to(aim) - 0.6
			var hits: Array[Array] = []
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
				if far_off > past:
					var kind: String = "blind" if piece.has_meta(RoomFaces.BLIND) else "surround" if window.surround.is_ancestor_of(piece) else "other"
					hits.append([far_off - eye.distance_to(aim), kind, path])
			hits.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			var first: String = "nothing" if hits.is_empty() else str(hits[0][1])
			tally[first] = int(tally.get(first, 0)) + 1
			var solid: Array = hits.filter(func(hit: Array) -> bool: return str(hit[1]) != "blind")
			var behind: String = "nothing" if solid.is_empty() else str(solid[0][1])
			without[behind] = int(without.get(behind, 0)) + 1
			if loud and across == 0.0:
				print("RAY %s up=%.1f %s" % [view.id, up, str(hits.slice(0, 3))])
	return [tally, without]
