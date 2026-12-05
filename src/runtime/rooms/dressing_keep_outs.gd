class_name DressingKeepOuts
extends RefCounted
## Where nothing of a room's dressing may stand, taken off the groups TerrainDressing.lay_groups() is about to draw (moved out
## of it for FEAT.294, whose extra ranks of trees go through the same keep-outs as today's): the room's roads, a miniature's
## buildings beside it, a place whose model is its ground, where a cliff cut the floor. `groups` is edited in place;
## `roads` is the room's road lines (MapRoomView.ground_facts.road_lines), empty for none.

static func apply(room: MapRoomView, catalogue: MapCatalogue, groups: Dictionary[String, Array], roads: Dictionary) -> void:
	# What was planted past the clearance rule -- a dark wood's trunks at the room's edge, beyond where people stand
	# (stand_tall()) -- is taken off a road it would stand on, now that the roads leave their sides off the middle.
	if not roads.is_empty():
		for group: String in groups:
			if group in TerrainDressing.GROUND_PIECES:
				continue
			var tree: bool = group.begins_with("tree") or NatureKit.is_kit_tree(group)
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				return MapTerrain.clear_of_roads(roads, (pose as Transform3D).origin, 0.0, tree))
	# Nor on what the room keeps clear (MapRoomView.kept_clear, RoomExits): a miniature's buildings beside it (E10: Hidden Islet's rocks through the
	# Shanty's wall), a world room's footprints, ways and bake-stood buildings (FIX.539: a tree through 101718's home), each piece by its reach.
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
	# Nor over a place whose model is its ground where the land is cut away under it (GroundEdges.cuts_land(), FIX.308): the pines of
	# Stony Hill and the Forested Valley stood on the edge of Fornost's tile, their crowns over its walls. Each piece by its reach.
	if catalogue.layout.frame_of(room.id) == MapLayout.WORLD:
		var home: Vector3i = catalogue.layout.cell_of(room.id)
		var middle: Vector2 = catalogue.layout.centre_of(room.id)    # (a room set off the grid: its middle, not its cell's)
		var cut: Array[Rect2] = GroundEdges.cut_feet_near(catalogue.layout, home)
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
	# Nor does anything stand where a cliff has cut the room's floor away, or under a cliff's foot on its floor (round
	# 9; GroundKinds.cliff_clear()): a tree by its trunk, a mound whole. Taken off after the draws, as off the roads,
	# so that everything else stands where it stood.
	var cliffs: Array = RoomFaces.cliff_facts(room, catalogue)
	if cliffs[0] != Vector4.ZERO or cliffs[2] != Vector4.ZERO:
		var middle: Vector2 = catalogue.layout.centre_of(room.id)
		for group: String in groups:
			var reach: float = 1.0 if group in TerrainDressing.GROUND_PIECES else 0.3
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Vector3 = (pose as Transform3D).origin
				return GroundKinds.cliff_clear(cliffs[0], cliffs[1], Vector2(at.x, at.z), Vector2(middle.x * Grid.SIZE + at.x, -middle.y * Grid.SIZE + at.z), reach, cliffs[2]))
