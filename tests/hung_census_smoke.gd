# tier: map
extends "res://tests/props_smoke.gd"

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	var catalogue: MapCatalogue = loaded.catalogue
	var overlay: MapOverlay = loaded.overlay
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		for name: String in overlay.room_props(catalogue, id):
			if PropNames.kind_of(name) in ["lamp", "torch", "vine", "shackles"]:
				ids.append(id)
				break
	print("CENSUS rooms %d" % ids.size())
	var pieces: int = 0
	var bad: int = 0
	for index: int in range(ids.size()):
		var id: String = ids[index]
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		if id == "9420":
			show_room(view)
		if view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				var holder := child as Node3D
				for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
					var drawn := node as MeshInstance3D
					if not drawn.has_meta("hung"):
						continue
					pieces += 1
					var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
					var middle: Vector3 = box.get_center()
					var side: int = side_near(Vector3(holder.position.x, 0.0, holder.position.z))
					var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
					var gap: float = PropSlots.WIDE_OPENING_HALF if side < view.wide_sides.size() and view.wide_sides[side] else PropSlots.OPENING_HALF
					var reach: float = absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5
					var along: float = middle.dot(tangent)
					if view.open_sides[side] and absf(along) - reach < gap - 0.3:
						bad += 1
						print("CENSUS in-way room %s kind %s pinned %s shell %s side %d along %.2f reach %.2f gap %.1f holder %s middle %s" % [id,
							holder.get_meta("kind", ""), holder.get_meta("pinned", false), CaveRoomField.of(view) != null, side, along, reach, gap,
							str(holder.position), str(middle)])
		view.free()
		if index % 100 == 99:
			print("CENSUS done %d" % (index + 1))
	print("CENSUS total: %d rooms, %d hung pieces, %d reach into a way" % [ids.size(), pieces, bad])
	end_test(0)

func show_room(view: MapRoomView) -> void:
	print("CENSUS 9420 open %s wide %s shell %s cave_sides %s" % [str(view.open_sides), str(view.wide_sides), CaveRoomField.of(view) != null, str(view.cave_sides)])
	for child: Node in view.get_node("Props").get_children():
		print("CENSUS 9420 piece %s pinned %s at %s yaw %.2f" % [child.get_meta("kind", ""), child.get_meta("pinned", false),
			str((child as Node3D).position), (child as Node3D).rotation.y])
	for side: int in range(4):
		for offset: float in PropSlots.WALL_SLOTS:
			var slot: Dictionary = PropSlots.wall_slot(view, view.normals[side], offset, PropSlots.ROUGH_INSET, {"side": side})
			print("CENSUS 9420 slot side %d offset %.1f at %s yaw %.2f off_wall %.2f" % [side, offset, str(slot["position"]), float(slot["yaw"]), float(slot.get("off_wall", 0.0))])
