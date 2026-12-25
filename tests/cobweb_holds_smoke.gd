# tier: fast
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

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

func webs_in(map: MapCatalogue, overlay: MapOverlay, id: String) -> Array[Dictionary]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var found: Array[Dictionary] = []
	if view.has_node("Props"):
		for child: Node3D in view.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == "cobweb":
				var got: Array = extent(child, AABB(), true)
				var box: AABB = got[0]
				found.append({"at": child.position, "box": box,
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
	var overlay := MapOverlay.new()
	var web: Dictionary = {"prop": "cobweb", "origin": "reading", "builder": "props", "amount": "littered",
		"evidence": "reading: cobweb \"covered with spider webs\""}
	for held: Dictionary in [overlay.data, overlay.base]:
		for id: String in ["1", "2", "3", "4"]:
			held["rooms"][id] = {"baked_props": [web.duplicate()]}
	overlay.forget_resolved()
	map.layout = LayoutPipeline.relayout(map, overlay).layout
	map.layout.rects.scales["4"] = 0.5
	bake_made_up(map, overlay)
	var half: float = Grid.SIZE / 2.0
	var inside: Array[Dictionary] = webs_in(map, overlay, "1")
	print("cobwebs in the walled room: %d, loose %d" % [inside.size(), loose_count(inside)])
	check(inside.size() <= 8, "A walled room stands at most the scatter of webs: %d" % inside.size())
	check(loose_count(inside) == 0, "No web of a walled room hangs in the open floor: %d of %d" % [loose_count(inside), inside.size()])
	var cornered: int = 0
	var short: int = 0
	for corner: Dictionary in inside:
		var at: Vector3 = corner["at"]
		if absf(at.x) > 1.0 and absf(at.z) > 1.0:
			var box: AABB = corner["box"]
			cornered += 1
			short += int(maxf(absf(box.position.x), absf(box.end.x)) < half - 0.3 or maxf(absf(box.position.z), absf(box.end.z)) < half - 0.3)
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
		var hung: int = 0
		for ceiling_web: Dictionary in roofed:
			var at: Vector3 = ceiling_web["at"]
			if maxf(absf(at.x), absf(at.z)) >= half - 0.9:
				continue
			hung += 1
			var box: AABB = ceiling_web["box"]
			if hung <= 3:
				print("  %s web at %s y %.2f to %.2f, ceiling %.2f" % [pair[1], at, box.position.y, box.end.y, float(ceiling_web["ceiling"])])
			low += int(box.position.y < PropSlots.HEAD_HEIGHT - 0.02)
			high += int(box.end.y > float(ceiling_web["ceiling"]) + 0.02)
		print("%s: webs %d, over the room %d, below head height %d, above the ceiling %d" % [pair[1], roofed.size(), hung, low, high])
		check(low == 0, "%s: no web over the room reaches lower than head height: %d" % [pair[1], low])
		check(high == 0, "%s: no web over the room stands above the drawn ceiling: %d" % [pair[1], high])
	var tall: Array[Dictionary] = webs_in(map, overlay, "3")
	var tall_hung: int = 0
	for tall_web: Dictionary in tall:
		var tall_at: Vector3 = tall_web["at"]
		tall_hung += int(maxf(absf(tall_at.x), absf(tall_at.z)) < half - 0.9)
	check(tall_hung > 0, "The words name the ceiling beams, so some webs hang from the ceiling over the room: %d" % tall_hung)
	end_test(1 if failed else 0)
