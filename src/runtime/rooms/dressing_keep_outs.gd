class_name DressingKeepOuts
extends RefCounted

var roads: Dictionary = {}
var kept_clear: Array[Rect2] = []
var cut: Array[Rect2] = []
var middle := Vector2.ZERO
var cliffs: Array = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]

static func of(room: MapRoomView, catalogue: MapCatalogue, room_roads: Dictionary) -> DressingKeepOuts:
	var out := DressingKeepOuts.new()
	out.roads = room_roads
	out.kept_clear = room.kept_clear.duplicate()
	out.middle = catalogue.layout.centre_of(room.id)
	if catalogue.layout.frame_of(room.id) == MapLayout.WORLD:
		out.cut = FootRead.cut_feet_near(catalogue.layout, catalogue.layout.cell_of(room.id))
	out.cliffs = RoomFaces.cliff_facts(room, catalogue)
	return out

func apply(groups: Dictionary[String, Array]) -> void:
	if not roads.is_empty():
		for group: String in groups:
			if group in TerrainDressing.GROUND_PIECES:
				continue
			var tree: bool = group.begins_with("tree") or NatureKit.is_kit_tree(group)
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				return MapTerrain.clear_of_roads(roads, (pose as Transform3D).origin, 0.0, tree))
	if not kept_clear.is_empty():
		for group: String in groups:
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainDressing.MAX_FOOTPRINT)
				for rect: Rect2 in kept_clear:
					if rect.grow(reach).has_point(Vector2(at.origin.x, at.origin.z)):
						return false
				return true)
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
	if cliffs[0] != Vector4.ZERO or cliffs[2] != Vector4.ZERO:
		for group: String in groups:
			var reach: float = 1.0 if group in TerrainDressing.GROUND_PIECES else 0.3
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Vector3 = (pose as Transform3D).origin
				return GroundKinds.cliff_clear(cliffs[0], cliffs[1], Vector2(at.x, at.z), Vector2(middle.x * Grid.SIZE + at.x, -middle.y * Grid.SIZE + at.z), reach, cliffs[2]))
