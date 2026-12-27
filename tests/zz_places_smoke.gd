# tier: map
# world: readonly
extends "res://tests/props_smoke.gd"

func _initialize() -> void:
	var map_path: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map_path = a.trim_prefix("--map=")
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	var c: MapCatalogue = loaded.catalogue
	var o: MapOverlay = loaded.overlay
	for id: String in c.room_table.ids():
		if CaveRoomField.in_shell(TileStore.of(c), id) == null or o.room_props(c, id).is_empty():
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(c, o, id)
		MapProps.build(view, c, o)
		var field: CaveRoomField = CaveRoomField.of(view)
		if view.has_node("Props") and field != null:
			for h: Node in view.get_node("Props").get_children():
				var holder := h as Node3D
				var e: AABB = holder.transform * MapProps.extent_of(holder)
				var toward: Vector3 = holder.basis.z.normalized()
				var own: AABB = MapProps.extent_of(holder)
				var middle: Vector3 = holder.transform * (own.position + Vector3(own.size.x, own.size.y, 0.0) * 0.5)
				var rays := PackedStringArray()
				for up: float in [-0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45]:
					rays.append("%.2f" % field.proud_of(middle + Vector3.UP * (up * e.size.y), toward))
				print("AT %s|%s|%s|%s|%s|%s|%s|%s|%.2f|%.2f|%s|%s|%s" % [id, h.get_meta("name", h.name), h.get_meta("index", 0), holder.position.snappedf(0.01), str(h.has_meta("hung")), PropSlots.reaches_way(c, view, holder),
					e.position.snappedf(0.01), e.size.snappedf(0.01), field.floor_at(holder.position.x, holder.position.z), field.depth_at(holder.position.x, holder.position.z), " ".join(rays), str(RoomArea.dressing_of(view).keeps_clear(holder.position, float(h.get_meta("footprint", 0.5)))), str(HungSeat.of(holder) != null)])
		view.free()
	CaveWebSeats.finish_all(c)
	quit()
