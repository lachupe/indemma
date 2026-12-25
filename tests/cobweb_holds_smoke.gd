# tier: fast
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const CAVE_IDS: Array[String] = ["5", "6", "7", "8"]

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

func webs_in(map: MapCatalogue, overlay: MapOverlay, id: String, field: CaveRoomField = null) -> Array[Dictionary]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	if field != null:
		if view.has_node("Props"):
			var old: Node = view.get_node("Props")
			view.remove_child(old)
			old.free()
		CaveRoomField.attach(view, field)
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var found: Array[Dictionary] = []
	print("face probe %s: catalogue %s cave %s sides %s field %s kinds %s faces %s" % [id, view.catalogue_of() != null, view.cave, view.cave_sides, CaveRoomField.of(view) != null, [BakedEdges.closure_on(map, id, 0)["kind"], BakedEdges.closure_on(map, id, 2)["kind"]], PropSlots.room_faces(view)])
	if view.has_node("Props"):
		for child: Node3D in view.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == "cobweb":
				var got: Array = extent(child, AABB(), true)
				var box: AABB = got[0]
				var way: Vector3 = Vector3(signf(child.position.x), 0.0, 0.0) if absf(child.position.x) >= absf(child.position.z) else Vector3(0.0, 0.0, signf(child.position.z))
				found.append({"at": child.position, "box": box, "way": way, "face": PropSlots.held_face(view, PropSlots.side_towards(view, way)),
					"ceiling": RoomCeiling.height_over(view, map, overlay, Vector3(child.position.x, 0.0, child.position.z))})
	view.free()
	return found

func loose_count(webs: Array[Dictionary]) -> int:
	var reach: float = Grid.SIZE / 2.0 - 0.9
	var loose: int = 0
	for web: Dictionary in webs:
		var at: Vector3 = web["at"]
		loose += int(maxf(absf(at.x), absf(at.z)) < reach)
	return loose

func is_corner(at: Vector3) -> bool:
	return absf(absf(at.x) - absf(at.z)) < 0.01 and absf(at.x) > 3.0

func cave_field(edge_far: float) -> CaveRoomField:
	var field := CaveRoomField.new()
	field.columns = 21
	field.rows = 21
	field.west = -10.0
	field.north = -10.0
	field.depths.resize(21 * 21)
	field.floors.resize(21 * 21 * 2)
	for row: int in range(21):
		for column: int in range(21):
			var edge: float = 3.0 if row < 10 else edge_far
			field.depths.encode_s8(row * 21 + column, clampi(roundi((edge - (column - 10)) * 8.0), -127, 127))
	return field

func check_cave_rock() -> void:
	var straight := Node3D.new()
	CaveRoomField.attach(straight, cave_field(3.0))
	var slot: Dictionary = {"position": Vector3(2.3, 0.0, -0.5)}
	check(CaveRoomField.rock_at_ends(straight, slot, 1.0), "A web whose two ends stand at straight rock is held")
	var receding := Node3D.new()
	CaveRoomField.attach(receding, cave_field(6.0))
	check(not CaveRoomField.rock_at_ends(receding, slot, 1.0), "A web with one end in the open, the rock drawn further off, is not held")
	var flat := Node3D.new()
	check(CaveRoomField.rock_at_ends(flat, slot, 1.0), "A room with no cave rock keeps its flat walls as the hold")
	flat.free()
	straight.free()
	receding.free()

func ring_field(open_to: float, east_only: bool) -> CaveRoomField:
	var field := CaveRoomField.new()
	field.columns = 21
	field.rows = 21
	field.west = -10.0
	field.north = -10.0
	field.depths.resize(21 * 21)
	field.floors.resize(21 * 21 * 2)
	for row: int in range(21):
		for column: int in range(21):
			var x: float = column - 10.0
			var z: float = row - 10.0
			var depth: float = open_to - x if east_only else minf(open_to - absf(x), open_to - absf(z))
			field.depths.encode_s8(row * 21 + column, clampi(roundi(depth * 8.0), -127, 127))
	return field

func cave_webs(map: MapCatalogue, overlay: MapOverlay, make: Callable) -> Array[Dictionary]:
	var every: Array[Dictionary] = []
	for id: String in CAVE_IDS:
		every.append_array(webs_in(map, overlay, id, make.call()))
	return every

func probe_cave(map: MapCatalogue, overlay: MapOverlay) -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "5")
	CaveRoomField.attach(view, ring_field(6.0, false))
	var spec: Dictionary = PropNames.kind_row("cobweb")
	var taken: Array[Vector3] = []
	var keep: float = float(spec.get("footprint", 0.5)) + 0.05
	for side: int in range(4):
		var normal: Vector3 = view.normals[side]
		var slot: Dictionary = PropSlots.wall_slot(view, normal, 0.0, PropSlots.WALL_INSET, {"side": side}, keep)
		if slot.is_empty():
			print("probe side %d: no wall slot" % side)
			continue
		print("probe side %d: at %s walled %s ends %s held %s usable %s" % [side, slot["position"], MapProps.walled_slot(view, slot),
			CaveRoomField.rock_at_ends(view, slot, MapProps.HELD_ENDS), MapProps.held_at(view, slot), PropSlots.usable(view, slot, spec, taken)])
	view.free()

func check_built_cave(map: MapCatalogue, overlay: MapOverlay) -> void:
	var ringed: Array[Dictionary] = cave_webs(map, overlay, func() -> CaveRoomField: return ring_field(6.0, false))
	var cornered: int = 0
	for corner: Dictionary in ringed:
		cornered += int(is_corner(corner["at"]))
	for dump: Dictionary in ringed:
		print("ring dump: at %s" % [dump["at"]])
	print("built cave rooms, rock ringed round: webs %d, in corners %d" % [ringed.size(), cornered])
	check(ringed.size() > 0, "Built cave rooms ringed by rock stand webs: %d" % ringed.size())
	check(cornered > 0, "Built cave rooms ringed by rock stand webs in their corners: %d" % cornered)
	var one_side: Array[Dictionary] = cave_webs(map, overlay, func() -> CaveRoomField: return ring_field(6.0, true))
	var west_corners: int = 0
	var east_corners: int = 0
	for held: Dictionary in one_side:
		var at: Vector3 = held["at"]
		if is_corner(at):
			west_corners += int(at.x < 0.0)
			east_corners += int(at.x > 0.0)
	print("built cave rooms, rock on the east only: webs %d, east corners %d, west corners %d" % [one_side.size(), east_corners, west_corners])
	check(west_corners == 0, "Built cave rooms draw no corner web where the drawn rock does not stand: %d" % west_corners)
	check(east_corners > 0, "Built cave rooms draw corner webs where the drawn rock stands: %d" % east_corners)
	var far: Array[Dictionary] = cave_webs(map, overlay, func() -> CaveRoomField: return ring_field(40.0, false))
	print("built cave rooms, rock far off: webs %d" % far.size())
	check(far.is_empty(), "Built cave rooms whose rock stands far off draw no web: %d" % far.size())
	var shell := Node3D.new()
	CaveRoomField.attach(shell, null)
	check(not CaveRoomField.rock_at_ends(shell, {"position": Vector3(2.3, 0.0, 0.0)}, 1.0), "A rock shell without a field holds no web")
	check(not CaveRoomField.rock_at_corner(shell, Vector3(7.0, 0.0, 7.0), 1.0), "A rock shell without a field holds no corner web")
	shell.free()

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check(bool(PropNames.kind_row("cobweb").get("holds", false)) and bool(PropNames.kind_row("cocoon").get("holds", false)),
		"The web and the cocoon are props that need a hold")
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
	for dump: Dictionary in plain:
		print("web dump: at %s face %s way %s" % [dump["at"], dump["face"], dump["way"]])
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
	check_cave_rock()
	probe_cave(map, overlay)
	check_built_cave(map, overlay)
	end_test(1 if failed else 0)
