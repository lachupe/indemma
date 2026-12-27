# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const HUNG_KINDS: Array[String] = ["lamp", "torch", "vine", "shackles"]
const HAND: float = 0.1
const DRAWN: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.TOP, CaveShellMeshes.HIGH]
const OFF_ROCK: float = 0.02
const ROOMS_OF_ROCK: int = 16
const HOLDER_ROOMS: Array[String] = ["5095", "13422", "13424", "17480", "37854", "37969", "38009", "79973", "79990",
	"102814", "112623", "113024", "113402", "120746", "122411"]

var failed: bool = false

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
		check_rock(loaded.catalogue, loaded.overlay)
		check_holders(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_rock(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var store: TileStore = TileStore.of(catalogue)
	var found: Dictionary = {"rooms": 0, "pieces": 0, "covered": [], "floating": [], "mounts": 0, "mounts floating": [], "bare": [], "held": []}
	var entered: Array[String] = []
	var jobs: Array[WeakRef] = []
	var costs: Array[Vector2i] = []
	for id: String in catalogue.room_table.ids():
		if CaveRoomField.in_shell(store, id) == null \
				or not overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in HUNG_KINDS):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		check_room(view, catalogue, id, found)
		var job: CaveWebSeats = CaveWebSeats.of(view)
		if job != null and job.hung:
			job.wait_done()
			entered.append(id)
			jobs.append(weakref(job))
			costs.append(Vector2i(job.main_usec, job.work_usec))
		job = null
		view.free()
	CaveWebSeats.finish_all(catalogue)
	check_let_go(catalogue, overlay, entered, jobs, costs)
	check_unfound(catalogue, overlay, entered)
	print("hung pieces in shell rooms: %d rooms, %d pieces, %d with no rock behind them, %d mounts" % [
		found["rooms"], found["pieces"], (found["bare"] as Array).size(), found["mounts"]])
	print("no rock behind: %s" % str(found["bare"]))
	print("left off the rock because the way there is a way out: %d, %s" % [(found["held"] as Array).size(), str(found["held"])])
	check(int(found["pieces"]) > 100, "The shell rooms hang their pieces: %d" % found["pieces"])
	for key: String in ["covered", "floating", "mounts floating", "held", "bare"]:
		var cases: Array = found[key]
		var rooms: Dictionary = {}
		for case: String in cases:
			rooms[case.get_slice(" ", 0)] = true
		check(cases.is_empty(), "No hung piece is %s: %d are, in %d rooms, the first %s" % [key, cases.size(), rooms.size(), str(cases.slice(0, 8))])

func check_let_go(catalogue: MapCatalogue, overlay: MapOverlay, entered: Array[String], jobs: Array[WeakRef], costs: Array[Vector2i]) -> void:
	var alive: int = jobs.filter(func(job: WeakRef) -> bool: return job.get_ref() != null).size()
	check(entered.size() > ROOMS_OF_ROCK, "More rooms hang pieces than are kept: %d" % entered.size())
	check(alive <= ROOMS_OF_ROCK, "Rooms left long ago let their rock go: %d of %d are still held" % [alive, jobs.size()])
	var last: Dictionary = enter_again(catalogue, overlay, entered.back(), jobs.back())
	check(bool(last["same"]), "The room just left keeps its rock")
	var first: Dictionary = enter_again(catalogue, overlay, entered[0], jobs[0])
	print("rock kept for %d of %d rooms left; %s entered again: main %d us, worker %d us, first entry %d and %d us" % [
		alive, jobs.size(), entered[0], first["main"], first["worker"], costs[0].x, costs[0].y])

func enter_again(catalogue: MapCatalogue, overlay: MapOverlay, id: String, before: WeakRef) -> Dictionary:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	var job: CaveWebSeats = CaveWebSeats.of(view)
	job.wait_done()
	var seen: Dictionary = {"same": is_same(job, before.get_ref()), "main": job.main_usec, "worker": job.work_usec}
	view.free()
	CaveWebSeats.finish_all(catalogue)
	return seen

func check_unfound(catalogue: MapCatalogue, overlay: MapOverlay, hung_rooms: Array[String]) -> void:
	var knows: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var found: Dictionary = {"rooms": 0, "pieces": 0, "covered": [], "floating": [], "mounts": 0, "mounts floating": [], "bare": [], "held": []}
	var moved: Array[String] = []
	var beside_way: Array[String] = []
	var places: Array[String] = []
	for id: String in hung_rooms:
		var hidden: Array = Grid.SIDES.filter(func(direction: String) -> bool: return KnownWays.secret_of(catalogue, id, direction))
		if hidden.is_empty():
			continue
		beside_way.append("%s %s" % [id, " ".join(hidden)])
		var known: Array[String] = hung_places(catalogue, overlay, id, null)
		knows.enabled = true
		check(hidden.all(func(direction: String) -> bool: return knows.way_unknown(catalogue, id, direction)), "%s's hidden way is unfound" % id)
		var unknown: Array[String] = hung_places(catalogue, overlay, id, found)
		for place: String in unknown:
			if place.get_slice(" ", 1) in hidden:
				places.append("%s %s" % [id, place])
		knows.enabled = false
		if known != unknown:
			moved.append("%s known %s unfound %s" % [id, str(known), str(unknown)])
	CaveWebSeats.finish_all(catalogue)
	print("hung pieces beside a hidden way: %d rooms, %s" % [beside_way.size(), str(beside_way)])
	print("unfound: %d pieces, covered %s, floating %s %s, held %s" % [found["pieces"], str(found["covered"]),
		str(found["floating"]), str(found["mounts floating"]), str(found["held"])])
	print("unfound, no rock behind: %s" % str(found["bare"]))
	print("unfound places: %s" % str(places))
	print("placed otherwise while the way is unfound: %d, %s" % [moved.size(), str(moved)])
	check(not beside_way.is_empty(), "Some room hangs pieces beside a hidden way")
	for key: String in ["covered", "floating", "mounts floating", "held"]:
		check((found[key] as Array).is_empty(), "No hung piece is %s while the way beside it is unfound: %s" % [key, str(found[key])])

func hung_places(catalogue: MapCatalogue, overlay: MapOverlay, id: String, found: Variant) -> Array[String]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	MapProps.build(view, catalogue, overlay)
	if found != null:
		check_room(view, catalogue, id, found)
	var places: Array[String] = []
	var group: Node = view.get_node_or_null("Props")
	for holder: Node3D in (group.get_children() if group != null else []):
		for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
			if node.has_meta("hung"):
				var at: Vector3 = NatureMeshes.relative_transform(node as Node3D, view).origin
				places.append("%s %s %.2f %.2f %.2f" % [holder.get_meta("kind", ""),
					Grid.SIDES[PropSlots.nearest_side(view, holder.position)], at.x, at.y, at.z])
	view.free()
	return places

func check_holders(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var found: Dictionary = {"rooms": 0, "pieces": 0, "covered": [], "floating": [], "mounts": 0, "mounts floating": [], "bare": [], "held": []}
	var nowhere: Array[String] = []
	for id: String in HOLDER_ROOMS:
		var burning: int = holders_drawn(catalogue, overlay, id)
		if burning == 0:
			nowhere.append(id)
		var asked: int = empty_the_holders(catalogue, overlay, id)
		check(asked > 0, "%s has a holder its words name" % id)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		var stood: int = 0
		var group: Node = view.get_node_or_null("Props")
		for holder: Node3D in (group.get_children() if group != null else []):
			if not str(holder.get_meta("kind", "")) in ["torch", "lamp"]:
				continue
			stood += 1
			var other: Array = holder.find_children("*", "MeshInstance3D", true, false).filter(
				func(node: Node) -> bool: return not node.name.begins_with("Mount"))
			check(holder.find_children("MountArm*", "MeshInstance3D", true, false).size() == 1 and other.is_empty(),
				"%s draws the holder alone: %s" % [id, str(holder.get_children().map(func(node: Node) -> String: return node.name))])
			check(holder.find_children("*", "FireView", true, false).is_empty()
				and holder.find_children("*", "Light3D", true, false).is_empty(), "%s burns nothing" % id)
		check(stood > 0 or burning == 0, "%s keeps the holder its words name" % id)
		if CaveRoomField.in_shell(TileStore.of(catalogue), id) != null:
			check_room(view, catalogue, id, found)
		view.free()
	CaveWebSeats.finish_all(catalogue)
	print("no place for a holder, lit or empty: %s" % str(nowhere))
	check(nowhere.size() < HOLDER_ROOMS.size() / 3, "The holder rooms draw holders: none in %s" % str(nowhere))
	print("empty holders: %d in shell rooms, floating %s %s, covered %s" % [
		found["pieces"], str(found["floating"]), str(found["mounts floating"]), str(found["covered"])])
	for key: String in ["covered", "floating", "mounts floating"]:
		check((found[key] as Array).is_empty(), "No empty holder is %s: %s" % [key, str(found[key])])

func holders_drawn(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	MapProps.build(view, catalogue, overlay)
	var group: Node = view.get_node_or_null("Props")
	var drawn: int = 0 if group == null else group.get_children().filter(func(holder: Node) -> bool:
		return str(holder.get_meta("kind", "")) in ["torch", "lamp"]).size()
	view.free()
	return drawn

func empty_the_holders(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	var baked: Callable = overlay.looks
	var look: Dictionary = overlay.resolve(catalogue, id).duplicate(true)
	var named: int = 0
	for list: String in ["baked_props", "props", "add", "hand"]:
		if not look.has(list):
			continue
		var values: Array = []
		for value: Variant in look[list]:
			var one: Dictionary = MapOverlay.entry_of(value)
			if PropNames.kind_of(str(one["prop"])) in ["torch", "lamp"]:
				one["state"] = "empty"
				named += 1
			values.append(one)
		look[list] = values
	if named == 0:
		var added: Array = (look.get("add", []) as Array).duplicate()
		added.append({"prop": "torch", "state": "empty"})
		look["add"] = added
		print("%s bakes no holder: one is added, as its words name it" % id)
	overlay.looks = func(asked: String) -> Variant:
		return look if asked == id else baked.call(asked)
	return overlay.room_items(catalogue, id, false).filter(func(item: Dictionary) -> bool:
		return PropNames.kind_of(str(item["prop"])) in ["torch", "lamp"] and str(item.get("state", "")) == "empty").size()

func check_room(view: MapRoomView, catalogue: MapCatalogue, id: String, found: Dictionary) -> void:
	var group: Node = view.get_node_or_null("Props")
	if group == null:
		return
	var rock := PackedVector3Array()
	var asked: bool = false
	for holder: Node3D in group.get_children():
		var hung: Array = holder.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("hung"))
		if hung.is_empty() or bool(holder.get_meta("exact", false)):
			continue
		if not asked:
			asked = true
			rock = drawn_rock(catalogue, id)
			found["rooms"] += 1
		var out: Vector3 = holder.basis.z.normalized()
		var label: String = "%s %s" % [id, holder.get_meta("kind", "")]
		var seat: HungSeat = HungSeat.of(holder)
		if seat != null:
			var told: Vector3 = seat.record["position"]
			check(Vector2(told.x - holder.position.x, told.z - holder.position.z).length() < 0.01, "%s is recorded where it hangs: %s, drawn at %s" % [label, told, holder.position])
		check((holder.get_meta("extent", AABB()) as AABB).is_equal_approx(MapProps.extent_of(holder)), "%s keeps its extent round what it draws" % label)
		for node: MeshInstance3D in hung:
			found["pieces"] += 1
			var local: AABB = NatureMeshes.relative_transform(node, holder) * node.mesh.get_aabb()
			var flames: Array[Node] = node.find_children("*", "FireView", true, false)
			var head: Vector3 = NatureMeshes.relative_transform(flames[0] as Node3D, view).origin if not flames.is_empty() \
				else NatureMeshes.relative_transform(node, view) * node.mesh.get_aabb().get_center()
			var ways: Array[Vector3] = [out, -view.normals[PropSlots.nearest_side(view, holder.position)]]
			var over: float = INF
			var gap: float = INF
			var needs: Array[float] = []
			for way: Vector3 in ways:
				var back: float = -INF
				for u: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
					for v: float in [0.1, 0.3, 0.5, 0.7, 0.9, 1.0]:
						var at: Vector3 = holder.transform * Vector3(local.position.x + local.size.x * u, local.position.y + local.size.y * v, local.position.z)
						back = maxf(back, proud(rock, at, way))
				needs.append(back)
				over = minf(over, proud(rock, head, way))
				gap = minf(gap, -back)
			if gap == INF:
				found["bare"].append(label)
				continue
			if over <= 0.0 and gap <= HAND:
				continue
			var line: String = "%s %.2f" % [label, over if over > 0.0 else gap]
			if held_by_way(catalogue, view, holder, ways, needs):
				found["held"].append(line)
			else:
				found["covered" if over > 0.0 else "floating"].append(line)
		for plate: Node in holder.find_children("Mount*", "MeshInstance3D", true, false):
			if String(plate.name).begins_with("MountArm"):
				continue
			found["mounts"] += 1
			var at: Vector3 = NatureMeshes.relative_transform(plate as Node3D, view).origin
			var behind: float = -proud(rock, at, out)
			if behind > HAND + OFF_ROCK and behind < INF:
				found["mounts floating"].append("%s %.2f" % [label, behind])

func held_by_way(catalogue: MapCatalogue, view: MapRoomView, holder: Node3D, ways: Array[Vector3], needs: Array[float]) -> bool:
	if PropSlots.reaches_way(catalogue, view, holder):
		return false
	var at: Vector3 = holder.position
	var held: bool = true
	for index: int in range(ways.size()):
		if needs[index] == -INF:
			continue
		holder.position = at + ways[index] * needs[index]
		held = held and PropSlots.reaches_way(catalogue, view, holder)
	holder.position = at
	return held

func drawn_rock(catalogue: MapCatalogue, id: String) -> PackedVector3Array:
	var store: TileStore = TileStore.of(catalogue)
	var job := CaveWebSeats.new()
	job.place(catalogue.layout, id)
	var box := AABB(Vector3(-Grid.SIZE, -4.0, -Grid.SIZE), Vector3(2.0 * Grid.SIZE, 14.0, 2.0 * Grid.SIZE))
	var near := PackedVector3Array()
	for row: Array in tiles_round(store, catalogue.layout, id, job.into_room.affine_inverse() * box):
		var decoded: Dictionary = TileStore.decode_tile(store.section(row), store, [TileStore.GEOMETRY] as Array[int], unpack)
		for one: Array in (decoded.get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
			if not CaveShellMeshes.BATCH_OF.get(store.material_key(int(one[1])), -1) in DRAWN:
				continue
			var points: PackedVector3Array = triangles(one[2])
			for first: int in range(0, points.size(), 3):
				var a: Vector3 = job.into_room * (points[first] + job.lift)
				var b: Vector3 = job.into_room * (points[first + 1] + job.lift)
				var c: Vector3 = job.into_room * (points[first + 2] + job.lift)
				if box.has_point(a) or box.has_point(b) or box.has_point(c):
					near.append_array(PackedVector3Array([a, b, c]))
	return near

func tiles_round(store: TileStore, layout: MapLayout, id: String, box: AABB) -> Array[Array]:
	var storeys: Dictionary = TypedRead.dict(TypedRead.dict_of(store.frames[store.frame_of[id]]), "storeys")
	var tiles: Dictionary = TypedRead.dict(storeys, str(layout.cell_of(id).z))
	var rows: Array[Array] = []
	for tx: int in range(ceili(box.position.x / store.tile) - 1, floori(box.end.x / store.tile) + 1):
		for tz: int in range(ceili(box.position.z / store.tile) - 1, floori(box.end.z / store.tile) + 1):
			var key: String = "%d,%d" % [tx, tz]
			if tiles.has(key):
				rows.append(TypedRead.arr(tiles, key))
	return rows

static func unpack(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, _uv_base: Vector2i, _uv2_base: Vector2i) -> Array:
	return [raw, at, points, count_indices, layer_count, base, flags]

func triangles(packed: Array) -> PackedVector3Array:
	var flags: int = packed[6]
	var stride: int = 11 + int(packed[4]) + (4 if flags & TileStore.HAS_UV != 0 else 0) + (4 if flags & TileStore.HAS_UV2 != 0 else 0)
	var vertices: PackedVector3Array = TileStore.positions(packed[0], packed[1], packed[2], packed[5])
	var out := PackedVector3Array()
	for index: int in TileStore.indices(packed[0], int(packed[1]) + int(packed[2]) * stride, packed[3], packed[2]):
		out.append(vertices[index])
	return out

func proud(points: PackedVector3Array, at: Vector3, out: Vector3) -> float:
	var from: Vector3 = at + out * 2.5
	var to: Vector3 = at - out * 3.0
	var best: float = INF
	for first: int in range(0, points.size(), 3):
		if (points[first + 2] - points[first]).cross(points[first + 1] - points[first]).dot(out) <= 0.0:
			continue
		var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, points[first], points[first + 1], points[first + 2])
		if hit != null:
			best = minf(best, from.distance_to(hit))
	return 2.5 - best if best < INF else -INF
