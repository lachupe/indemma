extends "res://tests/test_support.gd"

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")

const COURSE: PackedStringArray = ["thicket", "rock", "fence", "block", "stone", "tuft", "reed", "scree"]
const TOUCH: float = 0.3

func _initialize() -> void:
	call_deferred("run")

func circles(pieces: SidePieces, ways: BakedEdges, layout: MapLayout, id: String) -> Array:
	var found: Array = []
	var rect: Rect2 = layout.rect_of(id)
	var centre := Vector3(rect.get_center().x, 0.0, -rect.get_center().y) * Grid.SIZE
	for side: int in range(4):
		for key: String in pieces.keys_along(ways, layout, id, side):
			if key.is_empty() or not pieces.draws(key):
				continue
			for row: int in pieces.side_rows(id, pieces.edge_index[key]):
				var offset: int = row * SidePieces.RECORD
				var mesh: String = pieces.meshes[pieces.data.decode_u16(offset + SidePieces.MESH_AT)]
				if pieces.data[offset + 1] & SidePieces.CLOSES_BIT == 0 or not mesh in COURSE:
					continue
				var at: Vector3 = pieces.place_of_row(id, row) - centre
				found.append([at.x / rect.size.x, at.z / rect.size.y, pieces.data.decode_u16(offset + 10) / 200.0 / sqrt(rect.size.x * rect.size.y), mesh])
	return found

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	var overlay: MapOverlay = loaded.overlay
	var ways: BakedEdges = BakedEdges.of(map)
	var pieces: SidePieces = SidePieces.of(ways)
	var began: int = Time.get_ticks_msec()
	var seen: int = 0
	var built: int = 0
	var ids: Array = map.room_table.ids()
	for id: String in ids:
		if Time.get_ticks_msec() - began > 1200000:
			break
		seen += 1
		if overlay.room_props(map, id).is_empty():
			continue
		var course: Array = circles(pieces, ways, map.layout, id)
		if course.is_empty():
			continue
		built += 1
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		if not view.has_node("Props"):
			MapProps.build(view, map, overlay)
		var makes: Dictionary = {}
		for item: Dictionary in overlay.room_items(map, id):
			makes[str(item.get("id", ""))] = str(item.get("make", ""))
		var rect: Rect2 = map.layout.rect_of(id)
		if view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				var node := child as Node3D
				var kind: String = str(node.get_meta("kind", ""))
				if kind == "tree" or node.has_meta("on") or PropPlan.hangs(PropNames.kind_row(kind)):
					continue
				var at := Vector2(node.position.x / rect.size.x, node.position.z / rect.size.y)
				var deepest: float = 0.0
				var into: String = ""
				for piece: Array in course:
					var depth: float = float(piece[2]) - TOUCH - at.distance_to(Vector2(piece[0], piece[1]))
					if depth > deepest:
						deepest = depth
						into = piece[3]
				if deepest > 0.0:
					var item_id: String = str(node.get_meta("item", ""))
					print("IN|%s|%s|%s|%s|%s|%s|%.2f" % [id, item_id, node.get_meta("origin", ""), kind, makes.get(item_id, "?"), into, deepest])
		view.free()
		if built % 500 == 0:
			print("AT rooms %d of %d, built %d" % [seen, ids.size(), built])
	print("DONE rooms %d of %d, built %d" % [seen, ids.size(), built])
	CaveWebSeats.finish_all(map)
	quit()
