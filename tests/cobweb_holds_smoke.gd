# tier: fast
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const CAVE_IDS: Array[String] = ["5", "6", "7", "8"]
const RIM: float = 4.0
const RIM_OUT: float = 3.0
const CLIMB: float = 0.5
const RECESS: float = 2.0
const SLOT_FROM: float = 1.7
const SLOT_TO: float = 2.3
const DENT: float = 0.8
const DENT_HALF: float = 0.5
const FACE: float = 5.0
const LEDGE: float = 0.6
const UNDERCUT: float = 1.5
const OFF_FACE: float = 0.05

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, words: String = "") -> void:
	var fields: Dictionary = {"terrain": [terrain]}
	if not words.is_empty():
		fields["description"] = [words]
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": fields, "exits": {}})

func extent(node: Node, box: AABB, first: bool) -> Array:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mesh_box: AABB = (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		box = mesh_box if first else box.merge(mesh_box)
		first = false
	for child: Node in node.get_children():
		var got: Array = extent(child, box, first)
		box = got[0]
		first = got[1]
	return [box, first]

func web_past_stone(kind: String, ahead: float, height: float) -> bool:
	var view := MapRoomView.new()
	var field := CaveRoomField.new()
	field.pieces.resize(CaveRoomField.PIECE)
	field.pieces.encode_s16(4, roundi((ahead - 5.0) * CaveRoomField.FLOOR_STEPS))
	field.pieces[8] = int(CaveFormations.SCALE_STEPS)
	field.pieces[9] = int(CaveFormations.SCALE_STEPS)
	CaveRoomField.attach(view, field)
	view.built_facts.formation_kinds = [kind]
	var job := CaveWebSeats.new()
	job.seats.append({"position": Vector3(0.0, 0.0, -5.0), "out": Vector3.BACK, "height": height, "raised": false, "behind": 0.0,
		"span": PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0]), "hung": PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0]),
		"crossed": 0, "top": CaveWebSeats.EYE, "sill": 0.0})
	view.set_meta(CaveWebSeats.META, job)
	var spec: Dictionary = PropNames.kind_row("cobweb")
	var stones: Array[Vector3] = CaveFormations.footprints(view)
	check(stones.size() == 1, "The made-up room has its stone: %s" % [stones])
	var hung: bool = not CaveWebSeats.take(view, spec, stones, -1, "").is_empty()
	check(CaveWebSeats.take(view, spec, [Vector3(0.0, -5.0, 0.4)] as Array[Vector3], -1, "").is_empty(), "A thing in the web's own place still keeps it out")
	view.free()
	return hung

func check_stones() -> void:
	check(not web_past_stone("stalagmite_stout", 0.6, 1.6), "A web does not hang through a stalagmite")
	check(web_past_stone("stalagmite_stout", 0.9, 1.0), "A small web hangs behind the thin tip of a stalagmite")
	check(not web_past_stone("stalagmite_stout", 0.1, 1.0), "but not through the tip")
	check(web_past_stone("stalagmite_nubs", 0.3, 1.6), "A web hangs above stones lower than itself")
	check(not web_past_stone("column_slender", 0.6, 1.0), "A column bars a web at every height")
	check(not web_past_stone("flowstone_wall", 1.75, 1.0), "and so does a wall of flowstone, drawn wider than its cones")

func webs_in(map: MapCatalogue, overlay: MapOverlay, id: String) -> Array[Dictionary]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	if TileStore.of(map).owns(id):
		for side: int in range(view.bake_sides.size()):
			view.bake_sides[side] = view.bake_sides[side].merged({"drawn": true, "walled": true}, true)
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var found: Array[Dictionary] = []
	if view.has_node("Props"):
		for child: Node3D in view.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == "cobweb":
				var got: Array = extent(child, AABB(), true)
				var box: AABB = got[0]
				var way: Vector3 = Vector3(signf(child.position.x), 0.0, 0.0) if absf(child.position.x) >= absf(child.position.z) else Vector3(0.0, 0.0, signf(child.position.z))
				found.append({"at": child.position, "box": box, "way": way, "sheet": sheet_of(child), "face": PropSlots.held_face(view, PropSlots.side_towards(view, way)),
					"ceiling": RoomCeiling.height_over(view, map, overlay, Vector3(child.position.x, 0.0, child.position.z))})
	view.free()
	return found

func sheet_of(holder: Node3D) -> Array[Vector3]:
	var within := AABB()
	var first: bool = true
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var box: AABB = NatureMeshes.relative_transform(drawn, holder) * drawn.get_aabb()
		within = box if first else within.merge(box)
		first = false
	var points: Array[Vector3] = []
	for along: float in [within.position.x, within.end.x]:
		for out: float in [within.position.z, within.end.z]:
			points.append(holder.position + holder.basis * Vector3(along, within.end.y, out))
	return points

func loose_count(webs: Array[Dictionary]) -> int:
	var reach: float = Grid.SIZE / 2.0 - 0.9
	var loose: int = 0
	for web: Dictionary in webs:
		var at: Vector3 = web["at"]
		loose += int(not is_corner(at) and maxf(absf(at.x), absf(at.z)) < reach)
	return loose

func is_corner(at: Vector3) -> bool:
	return absf(absf(at.x) - absf(at.z)) < 0.01 and absf(at.x) > 3.0

func open_depths(open_to: float) -> PackedByteArray:
	var depths := PackedByteArray()
	depths.resize(21 * 21)
	for row: int in range(21):
		for column: int in range(21):
			var depth: float = minf(open_to - absf(column - 10.0), open_to - absf(row - 10.0))
			depths.encode_s8(row * 21 + column, clampi(roundi(depth * CaveRoomField.DEPTH_STEPS), -127, 127))
	return depths

func word(value: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, value & 0xFFFFFFFF)
	return bytes

func climbing_floor() -> PackedByteArray:
	var floors := PackedByteArray()
	floors.resize(21 * 21 * 2)
	for row: int in range(21):
		for column: int in range(21):
			if maxi(absi(column - 10), absi(row - 10)) >= 6:
				floors.encode_s16((row * 21 + column) * 2, roundi(CLIMB * CaveRoomField.FLOOR_STEPS))
	return floors

func field_block(id: String, open_to: float, climbing: bool) -> PackedByteArray:
	var head := PackedByteArray()
	head.resize(16)
	head.encode_u32(0, id.to_int())
	head.encode_u16(4, 21)
	head.encode_u16(6, 21)
	head.encode_float(8, -10.0)
	head.encode_float(12, -10.0)
	var floors := PackedByteArray()
	floors.resize(21 * 21 * 2)
	if climbing:
		floors = climbing_floor()
	var none := PackedByteArray()
	none.resize(2)
	return word(1) + head + open_depths(open_to) + floors + none

func face_to(into: Array[Vector3], quad: Array[Vector3], front: Vector3) -> void:
	for corners: Array in [[0, 1, 2], [0, 2, 3]]:
		var a: Vector3 = quad[corners[0]]
		var b: Vector3 = quad[corners[1]]
		var c: Vector3 = quad[corners[2]]
		var turned: bool = (c - a).cross(b - a).dot(front) < 0.0
		into.append(a)
		into.append(c if turned else b)
		into.append(b if turned else c)

func shell_sides(face: float, high: float, rim_from: float, climbing: bool, dented: bool = false) -> Array:
	var walls: Array[Vector3] = []
	var tops: Array[Vector3] = []
	var up := Vector3(0.0, high, 0.0)
	var bands: Array = [[face, 0.0, high]]
	if climbing:
		bands = [[face, 0.0, SLOT_FROM], [face + RECESS, SLOT_FROM, SLOT_TO], [face, SLOT_TO, high]]
	for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var along := Vector3(out.z, 0.0, out.x).abs()
		for band: Array in bands:
			var out_to: float = band[0]
			var length: float = 2.0 * out_to / ceili(2.0 * out_to)
			for step: int in range(ceili(2.0 * out_to)):
				var from: Vector3 = out * out_to + along * (-out_to + step * length) + Vector3(0.0, band[1], 0.0)
				if dented and absf(-out_to + (step + 0.5) * length) < DENT_HALF:
					from += out * DENT
				var to: Vector3 = from + along * length
				var rise := Vector3(0.0, float(band[2]) - float(band[1]), 0.0)
				face_to(walls, [from, to, to + rise, from + rise] as Array[Vector3], -out)
		for ring: int in range(int(RIM_OUT)):
			var near: Vector3 = out * (rim_from + ring) + up
			for step: int in range(int(2.0 * (rim_from + RIM_OUT))):
				var side: Vector3 = along * (-(rim_from + RIM_OUT) + step)
				face_to(tops, [near + side, near + side + out, near + side + out + along, near + side + along] as Array[Vector3], Vector3.UP)
	return [walls, tops]

func batch_block(material: int, seat: Transform3D, triangles: Array[Vector3]) -> PackedByteArray:
	var count: int = triangles.size()
	var quanta: Array[Vector3i] = []
	var base := Vector3i.MAX
	for vertex: Vector3 in triangles:
		var there: Vector3i = Vector3i((seat * vertex * TileStore.QUANTUM).round())
		quanta.append(there)
		base = base.min(there)
	var head := PackedByteArray()
	head.resize(TileStore.BATCH_HEAD)
	head.encode_u16(2, material)
	head.encode_u32(6, count)
	head.encode_u32(10, count)
	for axis: int in range(3):
		head.encode_s32(14 + 4 * axis, base[axis])
	var points := PackedByteArray()
	points.resize(count * 11)
	var last := Vector3i.ZERO
	for index: int in range(count):
		var offset: Vector3i = quanta[index] - base
		for axis: int in range(3):
			var step: int = (offset[axis] - last[axis]) & 0xFFFF
			points[count * axis * 2 + index] = step & 0xFF
			points[count * (axis * 2 + 1) + index] = step >> 8
		last = offset
	var order := PackedByteArray()
	order.resize(count * 2)
	for index: int in range(1, count):
		order[index] = 1
	return head + points + order

func shell_map(map: MapCatalogue, open_to: float, face: float, high: float, rim_from: float, climbing: bool = false, dented: bool = false) -> void:
	var store := TileStore.new()
	store.materials = ["cave|walls", "cave|top"]
	store.tile = 4096.0
	var file := PackedByteArray()
	var sides: Array = shell_sides(face, high, rim_from, climbing, dented)
	for id: String in CAVE_IDS:
		var seat: Transform3D = RectIndex.room_transform(map.layout, id, map.layout.frame_of(id))
		var batches: PackedByteArray = word(0) + batch_block(0, seat, sides[0]) + batch_block(1, seat, sides[1])
		var geometry := PackedByteArray([TileStore.GEOMETRY]) + word(batches.size()) + batches
		var rows: Array = []
		for block: PackedByteArray in [field_block(id, open_to, climbing), geometry]:
			var packed: PackedByteArray = block.compress(FileAccess.COMPRESSION_ZSTD)
			rows.append([file.size(), packed.size(), block.size()])
			file.append_array(packed)
		var tiles: Dictionary = {}
		for corner: Vector3 in [Vector3(-16, 0, -16), Vector3(16, 0, -16), Vector3(-16, 0, 16), Vector3(16, 0, 16)]:
			var there: Vector3 = seat * corner
			tiles["%d,%d" % [floori(there.x / store.tile), floori(there.z / store.tile)]] = rows[1]
		var frame: String = "cobweb " + id
		store.frames[frame] = {"fields": rows[0], "storeys": {"0": tiles}}
		store.frame_of[id] = frame
		store.owned[id] = true
		store.rock_of[id] = "#555555"
	store.path = test_path("cobweb_shell.bin")
	var written: FileAccess = FileAccess.open(store.path, FileAccess.WRITE)
	written.store_buffer(file)
	written.close()
	store.opened = FileAccess.open(store.path, FileAccess.READ)
	map.set_meta(&"cave_shells", store)

func hidden_way(map: MapCatalogue, storey: int, box: Rect2) -> void:
	var store: TileStore = TileStore.of(map)
	for id: String in CAVE_IDS:
		var seat: Transform3D = RectIndex.room_transform(map.layout, id, map.layout.frame_of(id))
		var one: Vector3 = seat * Vector3(box.position.x, 0.0, box.position.y)
		var two: Vector3 = seat * Vector3(box.end.x, 0.0, box.end.y)
		store.frames["cobweb " + id]["secrets"] = {id + ":east": {"storey": storey, "other": "1",
			"rect": [minf(one.x, two.x), minf(one.z, two.z), maxf(one.x, two.x), maxf(one.z, two.z)]}}

func shell_webs(map: MapCatalogue, overlay: MapOverlay, box: Rect2) -> Array:
	var all: Array[Array] = []
	var met: int = 0
	for id: String in CAVE_IDS:
		for web: Dictionary in webs_in(map, overlay, id):
			var sheet: Array[Vector3] = web["sheet"]
			all.append([id, web["at"]])
			met += int(sheet.any(func(point: Vector3) -> bool: return box.has_point(Vector2(point.x, point.z))))
	return [all, met]

func check_hidden_way(map: MapCatalogue, overlay: MapOverlay) -> void:
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	var first: Vector3 = (shell_webs(map, overlay, Rect2())[0] as Array)[0][1]
	var out: Vector2 = Vector2(signf(first.x), 0.0) if absf(first.x) >= absf(first.z) else Vector2(0.0, signf(first.z))
	var side := Vector2(out.y, out.x).abs()
	var box: Rect2 = Rect2(out * 5.0 - side * 8.0, Vector2.ZERO).expand(out * 9.0 + side * 8.0)
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	var plain: Array = shell_webs(map, overlay, box)
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	hidden_way(map, 0, box)
	var hidden: Array = shell_webs(map, overlay, box)
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	hidden_way(map, 1, box)
	var above: Array = shell_webs(map, overlay, box)
	print("cave shell with a hidden way in the wall of the first web: webs %d, meeting its opening %d; without it %d and %d; with it a storey up %d and %d" % [
		(hidden[0] as Array).size(), hidden[1], (plain[0] as Array).size(), plain[1], (above[0] as Array).size(), above[1]])
	check(int(plain[1]) > 0, "The wall a hidden way opens holds webs when there is no way in it: %d" % plain[1])
	check(int(hidden[1]) == 0, "No web meets a hidden way's opening, where the rock is drawn away once the way is known: %d of %d" % [hidden[1], (hidden[0] as Array).size()])
	check(not (hidden[0] as Array).is_empty(), "The other walls of a room with a hidden way still hold webs: %d" % (hidden[0] as Array).size())
	check(int(above[1]) == 0, "A hidden way a storey up cuts the same column of rock, so no web meets its rect either: %d of %d" % [above[1], (above[0] as Array).size()])
	map.remove_meta(&"cave_shells")

func check_cave_shell(map: MapCatalogue, overlay: MapOverlay) -> void:
	for shell: Array in [["a wall standing inside the walked floor's edge", 8.0, 6.5, RIM, 6.5, 6.5],
			["a wall standing beyond the walked floor's edge", 7.0, 7.6, RIM, 7.6, 7.6],
			["no wall in reach under a high top", 8.0, 14.0, RIM, 6.5, 0.0],
			["a rock lower than a web", 8.0, 6.5, 0.5, 6.5, 0.0],
			["a floor climbing to a wall that stands back beyond reach at the lower eye height", 8.0, 6.5, RIM, 6.5, 6.5, true]]:
		shell_map(map, shell[1], shell[2], shell[3], shell[4], shell.size() > 6)
		var face: float = shell[5]
		var webs: int = 0
		var loose: int = 0
		for id: String in CAVE_IDS:
			for web: Dictionary in webs_in(map, overlay, id):
				var sheet: Array[Vector3] = web["sheet"]
				var ends: Array[float] = [INF, INF]
				var outside: bool = false
				for index: int in range(sheet.size()):
					var gap: float = face - maxf(absf(sheet[index].x), absf(sheet[index].z))
					outside = outside or gap < -0.05
					ends[index >> 1] = minf(ends[index >> 1], gap)
				webs += 1
				loose += int(outside or maxf(ends[0], ends[1]) > 0.3)
		print("cave shell with %s: webs %d, not held by the drawn face %d" % [shell[0], webs, loose])
		if face > 0.0:
			check(webs > 0, "A cave shell with %s stands webs: %d" % [shell[0], webs])
			check(loose == 0, "In a cave shell with %s every web hangs on the drawn face, its ends on it and none of it behind: %d of %d loose" % [shell[0], loose, webs])
		else:
			check(webs == 0, "A cave shell with %s draws no web: %d" % [shell[0], webs])
	map.remove_meta(&"cave_shells")

func into_rock(holder: Node3D, face: float) -> float:
	var deepest: float = -INF
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var seat: Transform3D = NatureMeshes.relative_transform(drawn, holder)
		for surface: int in range(drawn.mesh.get_surface_count()):
			var vertices: PackedVector3Array = drawn.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in vertices:
				var at: Vector3 = holder.position + holder.basis * (seat * vertex)
				var sideways: bool = absf(at.x) >= absf(at.z)
				var out_to: float = absf(at.x) if sideways else absf(at.z)
				var along: float = at.z if sideways else at.x
				deepest = maxf(deepest, out_to - face - (DENT if absf(along) < DENT_HALF else 0.0))
	return deepest

func check_cocoons(map: MapCatalogue, overlay: MapOverlay) -> void:
	var was: Array = []
	for held: Dictionary in [overlay.data, overlay.base]:
		for id: String in CAVE_IDS:
			was.append([held, id, held["rooms"][id]])
			held["rooms"][id] = {"baked_props": [{"prop": "cocoon", "origin": "reading", "builder": "props", "amount": "littered",
				"evidence": "reading: cocoon \"cocoons hang\""}]}
	overlay.forget_resolved()
	shell_map(map, 8.0, 6.5, RIM, 6.5, false, true)
	var cocoons: int = 0
	var off: int = 0
	var buried: int = 0
	for id: String in CAVE_IDS:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		for side: int in range(view.bake_sides.size()):
			view.bake_sides[side] = view.bake_sides[side].merged({"drawn": true, "walled": true}, true)
		if not view.has_node("Props"):
			MapProps.build(view, map, overlay)
		if view.has_node("Props"):
			for child: Node3D in view.get_node("Props").get_children():
				if str(child.get_meta("kind", "")) == "cocoon":
					var deepest: float = into_rock(child, 6.5)
					cocoons += 1
					off += int(deepest < -0.05)
					buried += int(deepest > 0.2)
		view.free()
	print("cave shell with a hollow in every wall: cocoons %d, off the rock %d, sunk in it %d" % [cocoons, off, buried])
	check(cocoons > 0, "A cave shell with hollows in its walls hangs cocoons: %d" % cocoons)
	check(off == 0 and buried == 0, "Every cocoon rests against the drawn rock behind it, neither off it nor sunk in it: %d off and %d sunk of %d" % [off, buried, cocoons])
	for row: Array in was:
		row[0]["rooms"][row[1]] = row[2]
	overlay.forget_resolved()
	map.remove_meta(&"cave_shells")

func hand_line(prop: String, at: Vector2, height: float) -> Dictionary:
	return {"prop": prop, "pieces": ["br1219_cobweb_sheet_thick"], "anchor": "floor", "at": [at.x, -at.y], "facing": 0, "height": height,
		"tint": "none", "evidence": "test: a hand floor item"}

func laid_by_hand(map: MapCatalogue, overlay: MapOverlay, lines: Array) -> MapRoomView:
	overlay.base["rooms"]["5"] = {}
	overlay.data["rooms"]["5"] = {"hand": lines}
	overlay.forget_resolved()
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "5")
	for side: int in range(view.bake_sides.size()):
		view.bake_sides[side] = view.bake_sides[side].merged({"drawn": true, "walled": true}, true)
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	return view

func holders_of(view: MapRoomView, kind: String) -> Array[Node3D]:
	var found: Array[Node3D] = []
	if view.has_node("Props"):
		for child: Node3D in view.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == kind:
				found.append(child)
	return found

func nearest_seat(view: MapRoomView, at: Vector2) -> Dictionary:
	var found: Dictionary = {}
	var least: float = INF
	CaveWebSeats.of(view).wait_done()
	for seat: Dictionary in CaveWebSeats.of(view).seats:
		var position: Vector3 = seat["position"]
		var away: float = at.distance_to(Vector2(position.x, position.z))
		if not bool(seat["raised"]) and float(seat["height"]) >= CaveWebSeats.SEEN_LEAST and away < least:
			found = seat
			least = away
	return found

func children_of(holder: Node3D) -> Array[int]:
	var found: Array[int] = []
	for child: Node in holder.get_children():
		found.append(child.get_instance_id())
	return found

func places_of(holder: Node3D) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for child: Node in holder.get_children():
		found.append((child as Node3D).position)
	return found

func check_swap(map: MapCatalogue, overlay: MapOverlay) -> void:
	var was: Array[Dictionary] = [overlay.base["rooms"]["5"], overlay.data["rooms"]["5"]]
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	var view: MapRoomView = laid_by_hand(map, overlay, [hand_line("cobweb", Vector2(4.5, -4.5), 2.0)])
	var webs: Array[Node3D] = holders_of(view, "cobweb")
	check(webs.size() == 1, "A web to swap is drawn: %d" % webs.size())
	if webs.size() == 1:
		var web: Node3D = webs[0]
		var before: AABB = extent(web, AABB(), true)[0]
		var slot: Dictionary = {"position": web.position, "exact": true, "hang_top": before.end.y, "hang_clear": 0.0}
		var spec: Dictionary = {"place": "floor", "pieces": [{"piece": "br1219_cobweb_sheet_thick"}]}
		check(MapProps.redress(view, web.get_instance_id(), children_of(web), spec, "", slot, MapProps.extent_of(web).size.y),
			"A hung web is drawn again when its model arrives")
		var after: AABB = extent(web, AABB(), true)[0]
		check(before.position.y > 0.1 and after.position.is_equal_approx(before.position) and after.size.is_equal_approx(before.size),
			"A web hung by hand stands where it stood after the swap: %s, was %s" % [after, before])
	var group := view.get_node("Props") as Node3D
	var thing := Node3D.new()
	group.add_child(thing)
	thing.position = Vector3(0.0, 0.0, -5.0)
	var spec: Dictionary = PropLooks.bare_spec()
	var slot: Dictionary = {"position": thing.position, "yaw": 0.0, "item_state": PropLooks.BARE}
	MapProps.dress(thing, spec, "", slot, view, false)
	var laid: Array[Vector3] = places_of(thing)
	HungOnRock.hang(thing, view, map)
	var seated: Array[Vector3] = places_of(thing)
	check(seated != laid, "A hung thing short of the wall is seated on the rock at the first build: %s" % [seated])
	MapProps.redress(view, thing.get_instance_id(), children_of(thing), spec, "", slot, MapProps.extent_of(thing).size.y)
	check(places_of(thing) == seated, "It is seated by the same map after the swap: %s, was %s" % [places_of(thing), seated])
	view.free()
	overlay.base["rooms"]["5"] = was[0]
	overlay.data["rooms"]["5"] = was[1]
	overlay.forget_resolved()
	map.remove_meta(&"cave_shells")

func check_hand_web(map: MapCatalogue, overlay: MapOverlay) -> void:
	var was: Array[Dictionary] = [overlay.base["rooms"]["5"], overlay.data["rooms"]["5"]]
	var taken_places: Array[Vector3] = []
	var seats_taken: Array[Vector2] = []
	for case: Array in [[Vector2(4.5, -4.5), 3.5], [Vector2(-4.5, 4.5), 3.5], [Vector2(4.5, 4.5), 0.8]]:
		shell_map(map, 8.0, 6.5, RIM, 6.5)
		var at: Vector2 = case[0]
		var authored: float = case[1]
		var view: MapRoomView = laid_by_hand(map, overlay, [hand_line("cobweb", at, authored)])
		var webs: Array[Node3D] = holders_of(view, "cobweb")
		check(webs.size() == 1, "A floor web laid by hand in a cave shell is drawn: %d" % webs.size())
		if webs.size() == 1:
			var seat: Dictionary = nearest_seat(view, at)
			var box: AABB = extent(webs[0], AABB(), true)[0]
			var where := Vector2(webs[0].position.x, webs[0].position.z)
			var said: Array = (view.get_meta(PropFates.MOVED, {}) as Dictionary).values()
			var lower: bool = box.size.y < authored - 0.01
			print("hand floor web at %s, %.1f m: drawn at %s, %.2f to %.2f m; nearest seat %s holds %.2f; told %s" % [
				at, authored, where, box.position.y, box.end.y, seat["position"], seat["height"], said])
			check(where.distance_to(Vector2(seat["position"].x, seat["position"].z)) < 0.01, "It takes the clear seat nearest where it was laid: %s" % where)
			check(box.size.y <= float(seat["height"]) + 0.01 and box.end.y <= float(seat["top"]) + 0.01,
				"It is no higher than its seat allows: %.2f m up to %.2f m" % [box.size.y, box.end.y])
			check(lower == (authored > float(seat["height"])), "It keeps its authored height where the seat allows it: %.2f of %.2f" % [box.size.y, authored])
			check(said.any(func(why: String) -> bool: return "authored" in why) == lower, "A web drawn lower than authored is told so, and only then: %s" % [said])
			seats_taken.append(where)
			for held: Dictionary in CaveWebSeats.of(view).seats:
				taken_places.append(held["position"])
		view.free()
	check(seats_taken.size() > 1 and seats_taken[0] != seats_taken[1], "Webs laid in opposite corners take different seats: %s" % [seats_taken])
	var chests: Array = []
	for place: Vector3 in taken_places:
		chests.append(hand_line("chest", Vector2(place.x, place.z), 0.5))
	for case: Array in [["no wall in reach", 14.0, [], "no drawn rock holds a web here"],
			["every seat taken", 6.5, chests, "every seat the drawn rock holds here is taken"]]:
		shell_map(map, 8.0, case[1], RIM, 6.5)
		var view: MapRoomView = laid_by_hand(map, overlay, (case[2] as Array) + [hand_line("cobweb", Vector2(4.5, -4.5), 2.0)])
		var unplaced: Array = view.get_node("Props").get_meta("unplaced", [])
		var said: Array = (view.get_meta(PropFates.META, {}) as Dictionary).values()
		print("hand floor web with %s: webs %d, unplaced %s, told %s" % [case[0], holders_of(view, "cobweb").size(), unplaced, said])
		check(holders_of(view, "cobweb").is_empty() and "cobweb" in unplaced, "A hand floor web with %s is reported unplaced and not drawn: %s" % [case[0], unplaced])
		check(case[3] in said, "A hand floor web with %s is told why: %s" % [case[0], said])
		view.free()
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	var lying: MapRoomView = laid_by_hand(map, overlay, [hand_line("cocoon:ground", Vector2(2.0, 2.0), 1.0)])
	var cocoons: Array[Node3D] = holders_of(lying, "cocoon")
	check(cocoons.size() == 1, "A lying cocoon laid by hand is drawn: %d" % cocoons.size())
	for cocoon: Node3D in cocoons:
		var box: AABB = extent(cocoon, AABB(), true)[0]
		check(Vector2(cocoon.position.x, cocoon.position.z).distance_to(Vector2(2.0, 2.0)) < 0.01 and absf(box.position.y) < 0.05,
			"A lying cocoon stays on the floor where it was laid: %s, %.2f m up" % [cocoon.position, box.position.y])
	lying.free()
	overlay.base["rooms"]["5"] = was[0]
	overlay.data["rooms"]["5"] = was[1]
	overlay.forget_resolved()
	map.remove_meta(&"cave_shells")

func wall_of(faces: Array) -> CaveWebSeats:
	var triangles: Array[Vector3] = []
	for face: Array in faces:
		var out: float = face[0]
		var low: float = face[1]
		var high: float = face[2]
		face_to(triangles, [Vector3(out, low, -3.0), Vector3(out, low, 3.0), Vector3(out, high, 3.0), Vector3(out, high, -3.0)] as Array[Vector3], Vector3.LEFT)
	var rock := CaveWebSeats.new()
	rock.keep_rock(triangles)
	return rock

func check_hangs_free() -> void:
	var flat: CaveWebSeats = wall_of([[FACE, 0.0, RIM]])
	var undercut: CaveWebSeats = wall_of([[FACE, LEDGE, RIM], [FACE + UNDERCUT, 0.0, LEDGE]])
	var normals: Array[Vector3] = [Vector3.RIGHT]
	var at := Vector3(FACE - OFF_FACE, 0.0, 0.0)
	for spans: bool in [true, false]:
		var said: String = "sheet" if spans else "bundle"
		check(not flat.stands_across(normals, at, Vector3.LEFT, RoomObjectView.COBWEB_HEIGHT, spans),
			"A %s flat on a wall takes no room from the way beside it" % said)
		check(undercut.stands_across(normals, at, Vector3.LEFT, RoomObjectView.COBWEB_HEIGHT, spans),
			"A %s with free space behind it over part of its height hangs free in the way, though rock is close above" % said)

const HOLD_MSEC: int = 6000

func hold(lock: Mutex, locked: Semaphore, release: Semaphore, gave_up: Array[bool]) -> void:
	lock.lock()
	locked.post()
	var began: int = Time.get_ticks_msec()
	while not release.try_wait():
		if Time.get_ticks_msec() - began > HOLD_MSEC:
			gave_up[0] = true
			break
		OS.delay_msec(5)
	lock.unlock()

func holding(lock: Mutex) -> Array:
	var locked := Semaphore.new()
	var release := Semaphore.new()
	var gave_up: Array[bool] = [false]
	var thread := Thread.new()
	thread.start(hold.bind(lock, locked, release, gave_up))
	locked.wait()
	return [thread, release, gave_up]

func let_go(held: Array) -> void:
	(held[1] as Semaphore).post()
	(held[0] as Thread).wait_to_finish()

func webs_shown(view: MapRoomView) -> int:
	var shown: int = 0
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			shown += int(str(child.get_meta("kind", "")) == "cobweb")
	return shown

func check_rebuild(map: MapCatalogue, overlay: MapOverlay) -> void:
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	var probe := MapRoomView.new()
	root.add_child(probe)
	probe.build_map_room(map, overlay, "6")
	var desk: Variant = TileStore.of(map).get_meta(&"web_desk")
	for job: Variant in desk.running:
		job.wait_done()
	probe.free()
	var held: Array = holding(desk.lock)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "5")
	if not window.views.has("5"):
		window.create_room("5")
	window.rebuild_rooms(["5"] as Array[String])
	for frame: int in range(5):
		await process_frame
	var waited: bool = (held[2] as Array[bool])[0]
	var early: int = webs_shown(window.views["5"])
	let_go(held)
	print("rebuild while the web job runs: main thread waited %s, webs before the job is done %d" % [waited, early])
	check(not waited, "Rebuilding a room whose web job is not finished waits for nothing")
	check(early == 0, "No web is drawn before its seats are measured: %d" % early)
	var frames: int = 0
	while webs_shown(window.views["5"]) == 0 and frames < 600:
		frames += 1
		await process_frame
	var drawn: int = webs_shown(window.views["5"])
	print("webs once the job is done: %d after %d frames" % [drawn, frames])
	check(drawn > 0, "The ladder draws the webs once their seats are ready: %d" % drawn)
	held = holding(desk.lock)
	window.rebuild_rooms(["5"] as Array[String])
	var again: int = webs_shown(window.views["5"])
	waited = (held[2] as Array[bool])[0]
	let_go(held)
	print("rebuild of the same shell: main thread waited %s, webs at once %d of %d" % [waited, again, drawn])
	check(not waited and again == drawn, "A rebuilt room with the same shell keeps its measured seats and draws them at once: %d of %d, waited %s" % [again, drawn, waited])
	window.free()
	map.remove_meta(&"cave_shells")

func check_unread_rock(map: MapCatalogue, overlay: MapOverlay) -> void:
	shell_map(map, 8.0, 6.5, RIM, 6.5)
	var store: TileStore = TileStore.of(map)
	var tiles: Dictionary = store.frames["cobweb 7"]["storeys"]["0"]
	for key: String in tiles:
		tiles[key] = [100000000, 16, 16]
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "7")
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var said: Array = (view.get_meta(PropFates.META, {}) as Dictionary).values()
	print("fates where the rock cannot be read: %s" % [said])
	check(not said.is_empty() and not "no drawn rock holds a web here" in said, "A rock that could not be read is not told as no drawn rock: %s" % [said])
	view.free()
	map.remove_meta(&"cave_shells")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check(bool(PropNames.kind_row("cobweb").get("holds", false)) and bool(PropNames.kind_row("cocoon").get("holds", false)),
		"The web and the cocoon are props that need a hold")
	check_stones()
	var map := MapCatalogue.new()
	var beams: String = "The ceiling beams are covered with spider webs."
	add_room(map, "1", Vector3i(0, 0, 0), "INDOORS")
	add_room(map, "2", Vector3i(4, 0, 0), "FIELD")
	add_room(map, "3", Vector3i(0, 4, 0), "INDOORS", beams)
	add_room(map, "4", Vector3i(4, 4, 0), "INDOORS", beams)
	add_room(map, "5", Vector3i(8, 0, 0), "INDOORS")
	add_room(map, "6", Vector3i(12, 0, 0), "INDOORS")
	add_room(map, "7", Vector3i(8, 4, 0), "INDOORS")
	add_room(map, "8", Vector3i(12, 4, 0), "INDOORS")
	var overlay := MapOverlay.new()
	var web: Dictionary = {"prop": "cobweb", "origin": "reading", "builder": "props", "amount": "littered",
		"evidence": "reading: cobweb \"covered with spider webs\""}
	for held: Dictionary in [overlay.data, overlay.base]:
		for id: String in ["1", "2", "3", "4", "5", "6", "7", "8"]:
			held["rooms"][id] = {"baked_props": [web.duplicate()]}
	overlay.forget_resolved()
	map.layout = LayoutPipeline.relayout(map, overlay).layout
	map.layout.rects.scales["4"] = 0.5
	bake_made_up(map, overlay)
	var half: float = Grid.SIZE / 2.0
	var kinds: Array[String] = []
	for side: int in range(4):
		kinds.append(str(BakedEdges.closure_on(map, "1", side)["kind"]))
	print("boundary kinds of room 1: %s" % ", ".join(kinds))
	var inside: Array[Dictionary] = webs_in(map, overlay, "1")
	print("cobwebs in the walled room: %d, loose %d" % [inside.size(), loose_count(inside)])
	check(inside.size() > 0, "Webs stood in the walled room: %d" % inside.size())
	check(loose_count(inside) == 0, "No web of a walled room hangs in the open floor: %d of %d" % [loose_count(inside), inside.size()])
	var cornered: int = 0
	var short: int = 0
	for corner: Dictionary in inside:
		var at: Vector3 = corner["at"]
		if is_corner(at):
			var box: AABB = corner["box"]
			cornered += 1
			short += int(maxf(absf(box.position.x), absf(box.end.x)) < float(corner["face"]) - 0.3 or maxf(absf(box.position.z), absf(box.end.z)) < float(corner["face"]) - 0.3)
	var plain: Array[Dictionary] = inside.duplicate()
	for id: String in CAVE_IDS:
		plain.append_array(webs_in(map, overlay, id))
	var seated: int = 0
	var inside_wall: int = 0
	var off_face: int = 0
	for side_web: Dictionary in plain:
		if is_corner(side_web["at"]) or float(side_web["face"]) >= half:
			continue
		var side_box: AABB = side_web["box"]
		var way: Vector3 = side_web["way"]
		var reach: float = maxf(side_box.end.dot(way), side_box.position.dot(way))
		seated += 1
		inside_wall += int(reach > float(side_web["face"]) + 0.02)
		off_face += int(reach < float(side_web["face"]) - 0.3)
	print("webs on a stone side: %d, behind the drawn face %d, off it %d" % [seated, inside_wall, off_face])
	check(seated > 0, "Webs on a stone side were counted: %d" % seated)
	check(inside_wall == 0 and off_face == 0, "A web on a stone side lies against the drawn face, not in the wall or off it: %d, %d" % [inside_wall, off_face])
	print("web corners: %d, not reaching both walls %d" % [cornered, short])
	check(short == 0, "A web across a corner touches both walls with its ends: %d of %d" % [short, cornered])
	var open_room: Array[Dictionary] = webs_in(map, overlay, "2")
	print("cobwebs in the room with no holds: %d" % open_room.size())
	for lone: Dictionary in open_room:
		print("  lone web at %s box %s" % [lone["at"], lone["box"]])
	check(open_room.is_empty(), "A room with no wall, corner or ceiling to hold a web draws none: %d" % open_room.size())
	for pair: Array in [["3", "ceiling room"], ["4", "ceiling room at scale 0.5"]]:
		var roofed: Array[Dictionary] = webs_in(map, overlay, str(pair[0]))
		var low: int = 0
		var high: int = 0
		var walked: int = 0
		var free: int = loose_count(roofed)
		var hung_high: int = 0
		for ceiling_web: Dictionary in roofed:
			var box: AABB = ceiling_web["box"]
			if not is_corner(ceiling_web["at"]) and float(ceiling_web["ceiling"]) - PropSlots.HEAD_HEIGHT >= PropSlots.HUNG_LEAST:
				walked += 1
				low += int(box.position.y < PropSlots.HEAD_HEIGHT - 0.02)
			high += int(box.end.y > float(ceiling_web["ceiling"]) + 0.02)
			hung_high += int(box.end.y > float(ceiling_web["ceiling"]) - 0.3)
		print("%s: webs %d, over walked floor %d, free of the walls %d, below head height %d, above the ceiling %d, at the ceiling joint %d" % [pair[1], roofed.size(), walked, free, low, high, hung_high])
		check(roofed.size() > 0, "%s: webs stood in the room: %d" % [pair[1], roofed.size()])
		if str(pair[0]) == "3":
			check(walked > 0, "%s: webs over walked floor were counted: %d" % [pair[1], walked])
		check(free == 0, "%s: a ceiling alone holds no web, none stands over the open floor: %d" % [pair[1], free])
		check(low == 0, "%s: no web over walked floor reaches lower than head height: %d" % [pair[1], low])
		check(high == 0, "%s: no web stands above the drawn ceiling: %d" % [pair[1], high])
	var joint: Array[Dictionary] = webs_in(map, overlay, "3")
	var joint_high: int = 0
	for joint_web: Dictionary in joint:
		joint_high += int((joint_web["box"] as AABB).end.y > float(joint_web["ceiling"]) - 0.3)
	check(joint_high > 0, "The words name the ceiling beams, so webs hang high at the wall and ceiling joint: %d" % joint_high)
	check_cave_shell(map, overlay)
	check_hidden_way(map, overlay)
	check_cocoons(map, overlay)
	check_unread_rock(map, overlay)
	check_swap(map, overlay)
	check_hand_web(map, overlay)
	check_hangs_free()
	await check_rebuild(map, overlay)
	end_test(1 if failed else 0)
