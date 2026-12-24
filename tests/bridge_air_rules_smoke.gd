# tier: fast
extends "res://tests/test_support.gd"

const NO_PLACE: String = "edge"
const OFF_DECK: float = 6.0
const FLAT: float = -0.01

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_over_air()
	check_floor_piece_in_air()
	check_seated()
	check_chasm_beds()
	check_chasm_wells()
	print("bridge air rules smoke: %s" % ["FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func make_view(walls: Array[bool], bridge: bool) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = "1"
	view.bridge = bridge
	view.normals = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	view.boundary_styles = ["none", "none", "none", "none"]
	view.open_sides = [false, false, false, false]
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append({"drawn": true, "walled": walls[side]})
	view.bake_sides = sides
	return view

func patterns() -> Array[Array]:
	var found: Array[Array] = []
	for bits: int in range(16):
		found.append([bool(bits & 1), bool(bits & 2), bool(bits & 4), bool(bits & 8)])
	return found

func off_deck(view: MapRoomView, side: int) -> Dictionary:
	return {"position": Vector3(view.normals[side].x * OFF_DECK, 0.0, OFF_DECK), "side": side}

func check_over_air() -> void:
	var deck: Dictionary = {"yaw": 0.0, "openings": []}
	var middle: Dictionary = {"position": Vector3.ZERO, "side": 1}
	for walls: Array in patterns():
		var typed: Array[bool] = []
		typed.assign(walls)
		var view: MapRoomView = make_view(typed, true)
		for side: int in range(4):
			var candidate: Dictionary = off_deck(view, side)
			var walled: bool = bool(walls[side])
			check_eq(MapProps.walled_slot(view, candidate), walled, "the room's wall on side %d is as the fixture says: %s" % [side, walls])
			check_eq(PropSlots.over_air(view, deck, candidate, 0.5, "wall"), not walled, "a wall piece off the deck is over air only where no wall stands: side %d of %s" % [side, walls])
			check(PropSlots.over_air(view, deck, candidate, 0.5, NO_PLACE), "a floor piece off the deck is over air whatever the walls: side %d of %s" % [side, walls])
			check(not PropSlots.over_air(view, deck, middle, 0.5, "wall") and not PropSlots.over_air(view, deck, middle, 0.5, NO_PLACE), "a piece on the deck is never over air")
		view.free()

func check_floor_piece_in_air() -> void:
	var walls: Array[bool] = [true, true, true, true]
	var view: MapRoomView = make_view(walls, true)
	var low := Node3D.new()
	low.set_meta("extent", AABB(Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 1.0, 0.4)))
	var raised := Node3D.new()
	raised.set_meta("extent", AABB(Vector3(-0.2, 1.0, -0.2), Vector3(0.4, 1.0, 0.4)))
	var seated := Node3D.new()
	seated.set_meta("extent", AABB(Vector3(-0.2, -0.5, -0.2), Vector3(0.4, 1.0, 0.4)))
	seated.set_meta("seated", true)
	var beside: Dictionary = off_deck(view, 1)
	var on: Dictionary = {"position": Vector3.ZERO, "side": 1}
	check(MapProps.floor_piece_in_air(view, low, beside, 0.5), "a floor piece beside a deck stands in the air")
	check(not MapProps.floor_piece_in_air(view, low, on, 0.5), "a floor piece on the deck does not")
	check(not MapProps.floor_piece_in_air(view, raised, beside, 0.5), "a piece hung on the wall is not a floor piece")
	check(not MapProps.floor_piece_in_air(view, seated, beside, 0.5), "a piece seated in the wall is not a floor piece")
	view.deck_front = {"look": "pier"}
	check(not MapProps.floor_piece_in_air(view, low, beside, 0.5), "a waterfront deck's room keeps its own rule")
	view.free()
	var land: MapRoomView = make_view(walls, false)
	check(not MapProps.floor_piece_in_air(land, low, beside, 0.5), "a room that is no bridge has no air")
	land.free()
	for holder: Node3D in [low, raised, seated]:
		holder.free()

func check_seated() -> void:
	var low := Node3D.new()
	low.set_meta("extent", AABB(Vector3(-0.2, -0.5, -0.2), Vector3(0.4, 1.0, 0.4)))
	check(not MapProps.mounted(low), "a piece standing from the floor is not mounted")
	low.set_meta("seated", true)
	check(MapProps.mounted(low), "a piece seated in the wall is mounted although its root is under the floor")
	for walls: Array in patterns():
		var typed: Array[bool] = []
		typed.assign(walls)
		var view: MapRoomView = make_view(typed, true)
		for side: int in range(4):
			var slot: Dictionary = off_deck(view, side)
			check_eq(MapProps.mounted(low) and MapProps.walled_slot(view, slot), bool(walls[side]), "a seated piece counts as mounted only on a walled side: side %d of %s" % [side, walls])
		view.free()
	low.free()
	var made := Node3D.new()
	MapProps.dress(made, {"seated": true, "pieces": []}, "", {"position": Vector3.ZERO}, null, false)
	check(made.has_meta("seated"), "a rule that says seated marks what it dresses")
	made.free()
	var plain := Node3D.new()
	MapProps.dress(plain, {"pieces": []}, "", {"position": Vector3.ZERO}, null, false)
	check(not plain.has_meta("seated"), "a rule that does not say it leaves it unmarked")
	plain.free()
	var rules: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/rules.json"))
	var seats: Array[Dictionary] = []
	collect_seated(rules, seats)
	for spec: Dictionary in seats:
		check_eq(str(spec.get("place", "")), "wall", "a seated rule hangs on a wall")

func collect_seated(node: Variant, found: Array[Dictionary]) -> void:
	if node is Dictionary:
		var table: Dictionary = node
		if table.has("seated"):
			found.append(table)
		for value: Variant in table.values():
			collect_seated(value, found)
	elif node is Array:
		for value: Variant in node:
			collect_seated(value, found)

func chasm_servers() -> Array[String]:
	var found: Array[String] = []
	var rooms: Dictionary = TypedRead.dict_of(TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(BridgeCatalogue.PATH))).get("rooms", {}))
	for key: Variant in rooms:
		if TypedRead.text(TypedRead.dict_of(rooms[key]), BridgeCatalogue.UNDER) == BridgeCatalogue.CHASM:
			found.append(str(key).trim_prefix(RoomKey.SERVER_PREFIX))
	return found

func made_map(servers: Array[String], bridge: bool = true) -> MapCatalogue:
	var map := MapCatalogue.new()
	var rows: Dictionary = {}
	var grounds: Dictionary = {}
	for at: int in range(servers.size()):
		var id: String = str(at + 1)
		map.index_room({"room_id": id, "server_id": servers[at], "name": "Room " + id, "map_position_enu": [at, 0, 0],
			"fields": {"terrain": ["FIELD"]}, "exits": {}})
		rows[id] = {"bridge": bridge}
		grounds[id] = {"f": 0.0}
	BakedFixture.room_rows(map, rows)
	map.layout.take_grounds(grounds)
	return map

func check_chasm_beds() -> void:
	var servers: Array[String] = chasm_servers()
	check(not servers.is_empty(), "the bridge catalogue names a room over a chasm")
	for server: String in servers:
		var map: MapCatalogue = made_map([server])
		check(BridgeCatalogue.over_chasm(map, "1"), "a bridge room the catalogue puts over a chasm is over one")
		check_eq(RoomFloor.bridge_bed(map, "1"), RoomFloor.Bed.DRY, "its bed is the dry one")
		var bed: RoomFloor = RoomFloor.of(map, null, "1", WayKnowledge.new())
		check(bed.laid, "its ground is laid")
		check(is_equal_approx(float(bed.input.get("height", 0.0)), -RoomFloor.CHASM_DROP), "its ground is the chasm's drop: %s" % [bed.input.get("height")])
		check_eq((bed.input["params"] as Dictionary).get("ground_color"), Color.BLACK, "and black")
		var land: MapCatalogue = made_map([server], false)
		check(not BridgeCatalogue.over_chasm(land, "1"), "a room that is no bridge is over no chasm whatever the catalogue says")
	var other: MapCatalogue = made_map(["1"])
	check(not BridgeCatalogue.over_chasm(other, "1"), "a bridge room the catalogue does not put over a chasm is over none")
	var plain: RoomFloor = RoomFloor.of(other, null, "1", WayKnowledge.new())
	check(plain.laid and not is_equal_approx(float(plain.input.get("height", 0.0)), -RoomFloor.CHASM_DROP), "its bed is not the chasm's")
	check((plain.input["params"] as Dictionary).get("ground_color") != Color.BLACK, "and not black")

func well_of(map: MapCatalogue, id: String, walls: Array[bool], open: Array[bool]) -> MapRoomView:
	var view: MapRoomView = make_view(walls, true)
	view.id = id
	view.open_sides = open
	ChasmWell.build(view, map)
	return view

func well_vertices(view: MapRoomView) -> PackedVector3Array:
	var node := RoomGroundFrame.ground_node(view).get_node_or_null("ChasmWell") as MeshInstance3D
	if node == null:
		return PackedVector3Array()
	return GpuReadback.arrays(node.mesh, 0)[Mesh.ARRAY_VERTEX]

func side_count(verts: PackedVector3Array, normal: Vector3, flat: bool) -> int:
	var half: float = Grid.SIZE / 2.0
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var count: int = 0
	for at: int in range(0, verts.size() - 2, 3):
		var centre: Vector3 = (verts[at] + verts[at + 1] + verts[at + 2]) / 3.0
		if centre.dot(normal) <= half - 2.5 or absf(centre.dot(tangent)) >= half - 2.6:
			continue
		var level: bool = verts[at].y > FLAT and verts[at + 1].y > FLAT and verts[at + 2].y > FLAT
		count += int(level == flat)
	return count

func sill_box(verts: PackedVector3Array, normal: Vector3) -> Vector2:
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var reach := Vector2(INF, -INF)
	var across := Vector2(INF, -INF)
	for at: int in range(0, verts.size() - 2, 3):
		if verts[at].y > FLAT and verts[at + 1].y > FLAT and verts[at + 2].y > FLAT:
			for point: Vector3 in [verts[at], verts[at + 1], verts[at + 2]]:
				if point.dot(normal) > Grid.SIZE / 2.0 - 0.01:
					reach = Vector2(minf(reach.x, point.dot(normal)), maxf(reach.y, point.dot(normal)))
					across = Vector2(minf(across.x, point.dot(tangent)), maxf(across.y, point.dot(tangent)))
	return Vector2(reach.y - Grid.SIZE / 2.0, across.y - across.x)

func check_chasm_wells() -> void:
	var servers: Array[String] = chasm_servers()
	if servers.is_empty():
		return
	var all_open: Array[bool] = [true, true, true, true]
	var no_walls: Array[bool] = [false, false, false, false]
	var lone: MapCatalogue = made_map([servers[0]])
	var view: MapRoomView = well_of(lone, "1", no_walls, all_open)
	var verts: PackedVector3Array = well_vertices(view)
	check(not verts.is_empty(), "a bridge room over a chasm draws its well")
	var lowest: float = 0.0
	for point: Vector3 in verts:
		lowest = minf(lowest, point.y)
	check(is_equal_approx(lowest, -RoomFloor.CHASM_DROP), "the well reaches the bed's drop and no further: %.2f" % lowest)
	for side: int in range(4):
		var normal: Vector3 = view.normals[side]
		check(side_count(verts, normal, false) > 0, "an open side with no chasm beside it has its rock: side %d" % side)
		check(side_count(verts, normal, true) > 0, "and its sill: side %d" % side)
		var box: Vector2 = sill_box(verts, normal)
		check(is_equal_approx(box.x, ChasmWell.SILL_PAST) and is_equal_approx(box.y, WayShape.deck_width()), "the sill reaches past the line and is the deck's width: %s" % [box])
	view.free()
	var walled: Array[bool] = [true, false, false, false]
	var shut: Array[bool] = [false, true, true, true]
	var closed: MapRoomView = well_of(lone, "1", walled, shut)
	var closed_verts: PackedVector3Array = well_vertices(closed)
	check(side_count(closed_verts, closed.normals[0], false) > 0, "a walled side has its rock")
	check_eq(side_count(closed_verts, closed.normals[0], true), 0, "and no sill")
	closed.free()
	var control: MapCatalogue = made_map(["1"])
	var none: MapRoomView = well_of(control, "1", no_walls, all_open)
	check(well_vertices(none).is_empty(), "a bridge room the catalogue does not put over a chasm draws no well")
	none.free()
	var land: MapRoomView = make_view(no_walls, false)
	land.open_sides = all_open
	ChasmWell.build(land, lone)
	check(well_vertices(land).is_empty(), "a room that is no bridge draws no well")
	land.free()
	var twins: Array[String] = [servers[0], servers[1]] if servers.size() > 1 else []
	if twins.is_empty():
		return
	var pair: MapCatalogue = made_map(twins)
	var joined: int = -1
	for side: int in range(4):
		if "2" in pair.layout.beside("1", side):
			joined = side
	check(joined >= 0, "the fixture's second room stands beside the first")
	if joined < 0:
		return
	var seam: MapRoomView = well_of(pair, "1", no_walls, all_open)
	var seam_verts: PackedVector3Array = well_vertices(seam)
	var seam_normal: Vector3 = seam.normals[joined]
	check_eq(side_count(seam_verts, seam_normal, false), 0, "an open side that joins another chasm room has no rock")
	check_eq(side_count(seam_verts, seam_normal, true), 0, "and no sill")
	for side: int in range(4):
		if side != joined:
			check(side_count(seam_verts, seam.normals[side], false) > 0, "the other sides keep theirs: side %d" % side)
	seam.free()
	var wall_here: Array[bool] = [false, false, false, false]
	wall_here[joined] = true
	var shut_here: Array[bool] = [true, true, true, true]
	shut_here[joined] = false
	var held: MapRoomView = well_of(pair, "1", wall_here, shut_here)
	var held_verts: PackedVector3Array = well_vertices(held)
	check(side_count(held_verts, held.normals[joined], false) > 0, "a walled side that joins another chasm room keeps its rock")
	check_eq(side_count(held_verts, held.normals[joined], true), 0, "and has no sill")
	held.free()
