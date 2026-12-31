extends "res://tests/test_support.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	var overlay: MapOverlay = loaded.overlay
	for id: String in map.room_table.ids():
		if CaveRoomField.in_shell(TileStore.of(map), id) == null or overlay.room_props(map, id).is_empty():
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		if not view.has_node("Props"):
			MapProps.build(view, map, overlay)
		var field: CaveRoomField = CaveRoomField.of(view)
		if view.has_node("Props"):
			for holder: Node in view.get_node("Props").get_children():
				var node := holder as Node3D
				print("AT|%s|%s|%s|%s|%.2f" % [id, node.get_meta("item", ""), node.get_meta("origin", ""), node.get_meta("kind", ""),
					field.depth_at(node.position.x, node.position.z) if field != null else 99.0])
		view.free()
	CaveWebSeats.finish_all(map)
	quit()
