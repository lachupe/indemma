class_name DressingKeepOuts
extends RefCounted

const ROOF_SEARCH: int = 2
const MOVE_STEP: float = 0.5
const MOVE_LIMIT: float = 15.0
const ROOM_HALF: float = 7.5
const COVER_WELL: float = 0.6

var room: String = ""
var roads: Dictionary = {}
var kept_clear: Array[Rect2] = []
var cut: Array[Rect2] = []
var roofed: Array[Rect2] = []
var middle := Vector2.ZERO
var drawn := Vector2.ONE
var dropped: int = 0
var moved: int = 0
var lost: int = 0
var fell_back: int = 0

static func of(catalogue: MapCatalogue, id: String, kept: Array[Rect2], room_roads: Dictionary, relief_scale: float = 1.0) -> DressingKeepOuts:
	var out := DressingKeepOuts.new()
	out.room = id
	out.roads = room_roads
	out.kept_clear = kept.duplicate()
	out.middle = catalogue.layout.centre_of(id)
	out.drawn = catalogue.layout.dims_of(id) * relief_scale
	if catalogue.layout.frame_of(id) == MapLayout.WORLD:
		out.cut = FootRead.cut_feet_near(catalogue.layout, catalogue.layout.cell_of(id))
		out.roofed = roofed_near(catalogue, id)
	return out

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
	return absf(ground.stand_height(id) - ground.stand_height(other)) < Grid.LEVEL_HEIGHT * 0.5 \
		and str(layout.elevation_record(other).get("kind", "")) != "tree"

static func is_tree(group: String, light: bool) -> bool:
	return group.begins_with("tree") or NatureKit.is_kit_tree(group, light)

func apply(groups: Dictionary[String, Array], light: bool) -> void:
	apply_standing(groups, light)
	drop_under_roofs(groups, light)

func apply_keeping(groups: Dictionary[String, Array], site: DressingSite) -> void:
	apply_standing(groups, site.light)
	if roofed.is_empty() or tree_count(groups, site.light) == 0:
		return
	var gone: Array[Dictionary] = drop_under_roofs(groups, site.light)
	dropped += gone.size()
	if gone.is_empty() or tree_count(groups, site.light) > 0:
		return
	var last: Dictionary = last_to_go(gone, site)
	var group: String = str(last["group"])
	var before: Transform3D = last["pose"]
	var after: Variant = nearest_clear(site, group, before)
	if after == null:
		lost += 1
		push_warning("Room %s: its last tree (%s) found no place out of the roofs" % [room, group])
		return
	moved += 1
	if not groups.has(group):
		groups[group] = []
	(groups[group] as Array).append(after)
	rewrite(site.counted, before, after)
	rewrite(site.fixed, before, after)

static func last_to_go(gone: Array[Dictionary], site: DressingSite) -> Dictionary:
	for entry: Dictionary in gone:
		if entry["pose"] in site.fixed or entry["pose"] in site.counted:
			return entry
	return gone[0]

static func rewrite(poses: Array, before: Transform3D, after: Transform3D) -> void:
	var at: int = poses.find(before)
	if at >= 0:
		poses[at] = after

func tree_count(groups: Dictionary[String, Array], light: bool) -> int:
	var total: int = 0
	for group: String in groups:
		if is_tree(group, light):
			total += (groups[group] as Array).size()
	return total

func nearest_clear(site: DressingSite, group: String, pose: Transform3D) -> Variant:
	for at: Vector3 in near_places(pose.origin):
		var trial := Transform3D(pose.basis, at)
		if stands_free(site, group, trial):
			return trial
	return null

func stands_free(site: DressingSite, group: String, pose: Transform3D) -> bool:
	var reach: float = maxf(pose.basis.x.length(), pose.basis.z.length())
	var trunk: float = NatureKit.radius_of(group, site.light) * reach * TerrainPlacing.TRUNK_SHARE
	if not TerrainPlacing.fits(site.area, pose.origin, trunk, -1.0, site.roads):
		return false
	if KeptClear.in_wells(site.wells, pose.origin, COVER_WELL):
		return false
	if site.ground.is_valid() and float(site.ground.call(Vector3.ZERO)) - float(site.ground.call(pose.origin)) > CanopyStand.NAMED_DROP:
		return false
	var trial: Dictionary[String, Array] = {group: [pose]}
	apply(trial, site.light)
	return not (trial[group] as Array).is_empty()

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

func roofed_out(groups: Dictionary[String, Array], light: bool) -> bool:
	if roofed.is_empty():
		return false
	var probe: Dictionary[String, Array] = {}
	for group: String in groups:
		probe[group] = (groups[group] as Array).duplicate()
	apply_standing(probe, light)
	return not drop_under_roofs(probe, light).is_empty()

func drop_under_roofs(groups: Dictionary[String, Array], light: bool) -> Array[Dictionary]:
	var gone: Array[Dictionary] = []
	if roofed.is_empty():
		return gone
	for group: String in groups:
		if not is_tree(group, light):
			continue
		groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
			var at: Transform3D = pose
			if under_a_roof(group, at, light):
				gone.append({"group": group, "pose": at})
				return false
			return true)
	return gone

func under_a_roof(group: String, at: Transform3D, light: bool) -> bool:
	var crown: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
	var point := Vector2(middle.x + at.origin.x / Grid.SIZE * drawn.x, middle.y - at.origin.z / Grid.SIZE * drawn.y)
	var per_metre := Vector2(Grid.SIZE / maxf(drawn.x, 0.001), Grid.SIZE / maxf(drawn.y, 0.001))
	for rect: Rect2 in roofed:
		var gap := Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
			maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)) * per_metre
		if gap.length_squared() < crown * crown:
			return true
	return false

func apply_standing(groups: Dictionary[String, Array], light: bool) -> void:
	if not roads.is_empty():
		for group: String in groups:
			if group in TerrainPlacing.GROUND_PIECES:
				continue
			var tree: bool = is_tree(group, light)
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
