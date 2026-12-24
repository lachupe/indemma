class_name DressingKeepOuts
extends RefCounted

var roads: Dictionary = {}
var kept_clear: Array[Rect2] = []
var cut: Array[Rect2] = []
var roofed: Array[Rect2] = []
var middle := Vector2.ZERO

static func of(catalogue: MapCatalogue, id: String, kept: Array[Rect2], room_roads: Dictionary) -> DressingKeepOuts:
	var out := DressingKeepOuts.new()
	out.roads = room_roads
	out.kept_clear = kept.duplicate()
	out.middle = catalogue.layout.centre_of(id)
	if catalogue.layout.frame_of(id) == MapLayout.WORLD:
		out.cut = FootRead.cut_feet_near(catalogue.layout, catalogue.layout.cell_of(id))
		out.roofed = roofed_near(catalogue, id)
	return out

const ROOF_SEARCH: int = 2
const MOVE_STEP: float = 0.5
const MOVE_LIMIT: float = 15.0
const ROOM_HALF: float = 7.5

static func roofed_near(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var layout: MapLayout = catalogue.layout
	var out: Array[Rect2] = []
	var cell: Vector3i = layout.cell_of(id)
	var seen: Dictionary[String, bool] = {id: true}
	for dx: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
		for dy: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
			for other: String in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x + dx, cell.y + dy, cell.z)):
				if seen.has(other):
					continue
				seen[other] = true
				if BakedRooms.sky(catalogue, other) == BakedRooms.ROOFED and at_height(layout, id, other):
					out.append(layout.rect_of(other))
	return out

static func at_height(layout: MapLayout, id: String, other: String) -> bool:
	if layout.frame_of(id) != layout.frame_of(other) or layout.storey_of(id) != layout.storey_of(other):
		return false
	var ground: GroundHeight = layout.ground
	if ground == null:
		return true
	return ground.same_band(id, other) and absf(ground.raise_of(id) - ground.raise_of(other)) < Grid.LEVEL_HEIGHT * 0.5 \
		and not up_a_tree(layout, other)

static func up_a_tree(layout: MapLayout, id: String) -> bool:
	return layout.ground.raise_of(id) > ElevationRead.SAME and str(layout.elevation_record(id).get("kind", "")) == "tree"

func apply(groups: Dictionary[String, Array], light: bool) -> void:
	apply_standing(groups, light)
	drop_under_roofs(groups, light)

func apply_keeping(groups: Dictionary[String, Array], light: bool) -> void:
	apply_standing(groups, light)
	var held: int = tree_count(groups, light)
	if held == 0 or roofed.is_empty():
		return
	var gone: Array[Dictionary] = drop_under_roofs(groups, light)
	if tree_count(groups, light) > 0 or gone.is_empty():
		return
	var first: Dictionary = gone[0]
	var moved: Variant = nearest_clear(str(first["group"]), first["pose"] as Transform3D, light)
	if moved != null:
		if not groups.has(str(first["group"])):
			groups[str(first["group"])] = []
		(groups[str(first["group"])] as Array).append(moved)

func tree_count(groups: Dictionary[String, Array], light: bool) -> int:
	var total: int = 0
	for group: String in groups:
		if is_tree(group, light):
			total += (groups[group] as Array).size()
	return total

static func is_tree(group: String, light: bool) -> bool:
	return group.begins_with("tree") or NatureKit.is_kit_tree(group, light)

func nearest_clear(group: String, pose: Transform3D, light: bool) -> Variant:
	for at: Vector3 in near_places(pose.origin):
		var trial: Dictionary[String, Array] = {group: [Transform3D(pose.basis, at)]}
		apply(trial, light)
		if not (trial[group] as Array).is_empty():
			return Transform3D(pose.basis, at)
	return null

static func near_places(from: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for ring: int in range(1, int(MOVE_LIMIT / MOVE_STEP) + 1):
		var radius: float = ring * MOVE_STEP
		var around: int = maxi(8, int(TAU * radius / MOVE_STEP))
		for i: int in range(around):
			var angle: float = TAU * i / around
			var at: Vector3 = from + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if absf(at.x) <= ROOM_HALF and absf(at.z) <= ROOM_HALF:
				out.append(at)
	return out

func drop_under_roofs(groups: Dictionary[String, Array], light: bool) -> Array[Dictionary]:
	var gone: Array[Dictionary] = []
	if roofed.is_empty():
		return gone
	for group: String in groups:
		if not is_tree(group, light):
			continue
		groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
			var at: Transform3D = pose
			if under_a_roof(group, at):
				gone.append({"group": group, "pose": at})
				return false
			return true)
	return gone

func under_a_roof(group: String, at: Transform3D) -> bool:
	var crown: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length())) / Grid.SIZE
	var point := Vector2(middle.x + at.origin.x / Grid.SIZE, middle.y - at.origin.z / Grid.SIZE)
	for rect: Rect2 in roofed:
		var gap := Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
			maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0))
		if gap.length_squared() < crown * crown:
			return true
	return false

func apply_standing(groups: Dictionary[String, Array], light: bool) -> void:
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
