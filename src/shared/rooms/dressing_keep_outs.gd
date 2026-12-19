class_name DressingKeepOuts
extends RefCounted

var roads: Dictionary = {}
var kept_clear: Array[Rect2] = []
var cut: Array[Rect2] = []
var middle := Vector2.ZERO

static func of(catalogue: MapCatalogue, id: String, kept: Array[Rect2], room_roads: Dictionary) -> DressingKeepOuts:
	var out := DressingKeepOuts.new()
	out.roads = room_roads
	out.kept_clear = kept.duplicate()
	out.middle = catalogue.layout.centre_of(id)
	if catalogue.layout.frame_of(id) == MapLayout.WORLD:
		out.cut = FootRead.cut_feet_near(catalogue.layout, catalogue.layout.cell_of(id))
	return out

func apply(groups: Dictionary[String, Array], light: bool) -> void:
	if not roads.is_empty():
		for group: String in groups:
			if group in TerrainPlacing.GROUND_PIECES:
				continue
			var tree: bool = group.begins_with("tree") or NatureKit.is_kit_tree(group, light)
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				return RoadLines.clear_of_roads(roads, (pose as Transform3D).origin, 0.0, tree))
	if not kept_clear.is_empty():
		for group: String in groups:
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainPlacing.MAX_FOOTPRINT)
				for rect: Rect2 in kept_clear:
					if rect.grow(reach).has_point(Vector2(at.origin.x, at.origin.z)):
						return false
				return true)
	if not cut.is_empty():
		for group: String in groups:
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainPlacing.MAX_FOOTPRINT) / Grid.SIZE
				var point := Vector2(middle.x + at.origin.x / Grid.SIZE, middle.y - at.origin.z / Grid.SIZE)
				for foot: Rect2 in cut:
					if foot.grow(reach).has_point(point):
						return false
				return true)
