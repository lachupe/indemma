class_name DressingKeepOuts
extends RefCounted

static func apply(room: MapRoomView, catalogue: MapCatalogue, groups: Dictionary[String, Array], roads: Dictionary) -> void:
	if not roads.is_empty():
		for group: String in groups:
			if group in TerrainDressing.GROUND_PIECES:
				continue
			var tree: bool = group.begins_with("tree") or NatureKit.is_kit_tree(group)
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				return MapTerrain.clear_of_roads(roads, (pose as Transform3D).origin, 0.0, tree))
	if not room.kept_clear.is_empty():
		var kept: Array[Rect2] = room.kept_clear
		for group: String in groups:
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainDressing.MAX_FOOTPRINT)
				for rect: Rect2 in kept:
					if rect.grow(reach).has_point(Vector2(at.origin.x, at.origin.z)):
						return false
				return true)
	if catalogue.layout.frame_of(room.id) == MapLayout.WORLD:
		var home: Vector3i = catalogue.layout.cell_of(room.id)
		var middle: Vector2 = catalogue.layout.centre_of(room.id)
		var cut: Array[Rect2] = FootRead.cut_feet_near(catalogue.layout, home)
		if not cut.is_empty():
			for group: String in groups:
				groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
					var at: Transform3D = pose
					var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainDressing.MAX_FOOTPRINT) / Grid.SIZE
					var point := Vector2(middle.x + at.origin.x / Grid.SIZE, middle.y - at.origin.z / Grid.SIZE)
					for foot: Rect2 in cut:
						if foot.grow(reach).has_point(point):
							return false
					return true)
	var cliffs: Array = RoomFaces.cliff_facts(room, catalogue)
	if cliffs[0] != Vector4.ZERO or cliffs[2] != Vector4.ZERO:
		var middle: Vector2 = catalogue.layout.centre_of(room.id)
		for group: String in groups:
			var reach: float = 1.0 if group in TerrainDressing.GROUND_PIECES else 0.3
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Vector3 = (pose as Transform3D).origin
				return GroundKinds.cliff_clear(cliffs[0], cliffs[1], Vector2(at.x, at.z), Vector2(middle.x * Grid.SIZE + at.x, -middle.y * Grid.SIZE + at.z), reach, cliffs[2]))
