class_name SettlementHouses
extends RefCounted

const SPLIT: StringName = &"settlement_houses"
const SNAP: float = 0.00025
const LOW: float = 0.2
const FACES_UP: float = 0.6
const SLAB_SHARE: float = 0.1
const SKIRT: float = 0.01
const TOUCH: float = 0.03
const OVERLAP: float = 0.3
const THIN: float = 0.005
const HOUSE_HIGH: float = 0.3
const HOUSE_WIDE: float = 0.3
const LOOSE_NEAR: float = 0.15
const WALL_HIGH: float = 0.4
const WALLED: float = 0.5
const LEAST_HOUSES: int = 2
const HIDES: float = 0.9
const LEFT_OUT: int = -1
const SHRINK_STEP: float = 0.1
const SHIFTS: Array[float] = [0.0, -0.5, 0.5, -1.0, 1.0]
const DOOR_OF_HOUSE: float = 0.5
const DOOR_OF_FIGURE: float = 0.5
const GAIN: float = 0.05
const FLAT_HIGH: float = 0.3
const BUILDING_SHARE: float = 0.5
const BODY: StringName = &"settlement_body"
const BODIES: StringName = &"settlement_bodies"
const POSE: StringName = &"settlement_pose"

var judged: Array[AABB] = []
var building_highs := PackedFloat32Array()
var pose: Transform3D
var bounds := AABB()
var corners := PackedVector3Array()
var welded := PackedInt32Array()
var tops := PackedInt32Array()
var group_of := PackedInt32Array()
var boxes: Array[AABB] = []
var houses: int = 0

static func stand(node: Node3D, pieces: Array[MeshInstance3D], ground: Callable, steep: bool, taken: Callable = Callable()) -> float:
	var standing: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in pieces:
		if not Placement.is_foot(piece) and piece.mesh != null:
			standing.append(piece)
	var ids: Array[PackedInt32Array] = []
	var seen: Dictionary[int, bool] = {}
	for piece: MeshInstance3D in standing:
		var found: PackedInt32Array = bodies_in(piece)
		ids.append(found)
		for id: int in found:
			if id >= 0:
				seen[id] = true
	if seen.size() > 1:
		for at: int in range(standing.size() - 1, -1, -1):
			if ids[at].is_empty():
				standing.remove_at(at)
				ids.remove_at(at)
		return stand_composed(node, standing, ids, ground, steep, taken)
	if standing.size() != 1:
		return NAN
	var body: MeshInstance3D = standing[0]
	var built: Mesh = body.get_meta(Placement.DRAPED, body.mesh)
	var split: SettlementHouses = of(built, body.transform)
	if split.houses < LEAST_HOUSES:
		return NAN
	split.judged = split.boxes.slice(0, split.houses)
	split.building_highs.clear()
	for box: AABB in split.judged:
		split.building_highs.append(box.size.y)
	if not steep and split.score(node.transform, ground, Transform3D.IDENTITY, taken).x == 0.0:
		return NAN
	var squeeze: Transform3D = split.fitting(node.transform, ground, taken)
	var lifts: PackedFloat32Array = split.rises(node.transform, ground, squeeze)
	var stood: ArrayMesh = split.moved(built, lifts, node.basis.inverse() * Vector3.UP, squeeze)
	body.set_meta(Placement.DRAPED, built)
	body.mesh = stood
	return most_of(lifts)

static func most_of(lifts: PackedFloat32Array) -> float:
	var most: float = 0.0
	for lift: float in lifts:
		if is_finite(lift):
			most = maxf(most, absf(lift))
	return most

static func bodies_in(piece: MeshInstance3D) -> PackedInt32Array:
	var found := PackedInt32Array()
	if piece.has_meta(BODY):
		var id: int = piece.get_meta(BODY)
		found.append(id)
		return found
	var built: Mesh = piece.get_meta(Placement.DRAPED, piece.mesh)
	if built.has_meta(BODIES):
		found = built.get_meta(BODIES)
	return found

static func unstand(pieces: Array[MeshInstance3D]) -> void:
	for piece: MeshInstance3D in pieces:
		if piece.has_meta(POSE):
			piece.transform = piece.get_meta(POSE)
			piece.remove_meta(POSE)

static func tight(under: Rect2, taken: Callable) -> bool:
	if not taken.is_valid():
		return false
	for at: Vector3 in samples(AABB(Vector3(under.position.x, 0.0, under.position.y), Vector3(under.size.x, 0.0, under.size.y)), Transform3D.IDENTITY):
		if taken.call(at):
			return true
	return false

static func stand_composed(node: Node3D, standing: Array[MeshInstance3D], ids: Array[PackedInt32Array], ground: Callable, steep: bool,
		taken: Callable) -> float:
	var held: Dictionary[int, AABB] = {}
	for at: int in range(standing.size()):
		var piece: MeshInstance3D = standing[at]
		var built: Mesh = piece.get_meta(Placement.DRAPED, piece.mesh)
		var whole: bool = piece.has_meta(BODY)
		for surface: int in range(built.get_surface_count()):
			var vertices: PackedVector3Array = GpuReadback.arrays(built, surface)[Mesh.ARRAY_VERTEX]
			for index: int in range(vertices.size()):
				var id: int = ids[at][0 if whole else index]
				var spot: Vector3 = piece.transform * vertices[index]
				var box: AABB = held.get(id, AABB(spot, Vector3.ZERO))
				held[id] = box.expand(spot)
	var split := SettlementHouses.new()
	var order: Dictionary[int, int] = {}
	var highest_of: float = 0.0
	for id: int in held:
		var box: AABB = held[id]
		order[id] = split.boxes.size()
		split.bounds = box if split.boxes.is_empty() else split.bounds.merge(box)
		split.boxes.append(box)
		if box.size.y >= FLAT_HIGH:
			split.judged.append(box)
			highest_of = maxf(highest_of, box.size.y)
	for box: AABB in split.judged:
		if box.size.y >= BUILDING_SHARE * highest_of:
			split.building_highs.append(box.size.y)
	if split.judged.is_empty() or not steep and split.score(node.transform, ground, Transform3D.IDENTITY, taken).x == 0.0:
		return NAN
	var squeeze: Transform3D = split.fitting(node.transform, ground, taken)
	var lifts: PackedFloat32Array = split.rises(node.transform, ground, squeeze)
	var up: Vector3 = node.basis.inverse() * Vector3.UP
	for at: int in range(standing.size()):
		var piece: MeshInstance3D = standing[at]
		var built: Mesh = piece.get_meta(Placement.DRAPED, piece.mesh)
		piece.set_meta(Placement.DRAPED, built)
		if piece.has_meta(BODY):
			var lift: float = lifts[order[ids[at][0]]]
			piece.set_meta(POSE, piece.transform)
			piece.transform = Transform3D(Basis.IDENTITY, up * (lift if is_finite(lift) else 0.0)) * squeeze * piece.transform
		else:
			piece.mesh = split.laid(built, piece.transform, ids[at], order, lifts, node.transform, ground, squeeze, up)
	return most_of(lifts)

func laid(built: Mesh, to_node: Transform3D, ids: PackedInt32Array, order: Dictionary[int, int], lifts: PackedFloat32Array,
		placed: Transform3D, ground: Callable, squeeze: Transform3D, up: Vector3) -> ArrayMesh:
	var stood := ArrayMesh.new()
	var back: Transform3D = to_node.affine_inverse()
	for surface: int in range(built.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(built, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in range(vertices.size()):
			var body: int = order[ids[index]]
			var spot: Vector3 = squeeze * (to_node * vertices[index])
			var lift: float = lifts[body]
			if boxes[body].size.y < FLAT_HIGH:
				var at: Vector3 = placed * spot
				var land: float = ground.call(Vector3(at.x, 0.0, at.z))
				lift = land - Placement.DRAPE_SINK - (placed * (squeeze * boxes[body]).position).y
			vertices[index] = back * (spot + up * (lift if is_finite(lift) else 0.0))
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var primitive := GpuReadback.surface_primitive(built, surface) as Mesh.PrimitiveType
		var levels: Dictionary = GpuReadback.levels_at(built as ArrayMesh, surface) if built is ArrayMesh else {}
		if levels.is_empty():
			GpuReadback.add_held(stood, primitive, arrays)
		else:
			GpuReadback.add_surface(stood, primitive, arrays, [], levels)
		stood.surface_set_material(surface, built.surface_get_material(surface))
	return stood

static func of(built: Mesh, to_node: Transform3D) -> SettlementHouses:
	var known: SettlementHouses = built.get_meta(SPLIT) if built.has_meta(SPLIT) else null
	if known != null and known.pose.is_equal_approx(to_node):
		return known
	var made := SettlementHouses.new()
	made.pose = to_node
	made.divide(built)
	made.corners = PackedVector3Array()
	made.welded = PackedInt32Array()
	made.tops = PackedInt32Array()
	built.set_meta(SPLIT, made)
	return made

static func corner_indices(arrays: Array) -> PackedInt32Array:
	var indices := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		indices.resize(vertices.size())
		for i: int in range(vertices.size()):
			indices[i] = i
	return indices

func divide(built: Mesh) -> void:
	for surface: int in range(built.get_surface_count()):
		if GpuReadback.surface_primitive(built, surface) != Mesh.PRIMITIVE_TRIANGLES:
			return
		var arrays: Array = GpuReadback.arrays(built, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in corner_indices(arrays):
			corners.append(pose * vertices[index])
	if corners.is_empty():
		return
	bounds = AABB(corners[0], Vector3.ZERO)
	for corner: Vector3 in corners:
		bounds = bounds.expand(corner)
	if bounds.size.y <= 0.0:
		return
	weld()
	var kept: PackedInt32Array = without_slab()
	if not kept.is_empty():
		group(kept)

func weld() -> void:
	var step: float = bounds.size.y * SNAP
	var spots: Dictionary[Vector3i, int] = {}
	welded.resize(corners.size())
	for i: int in range(corners.size()):
		var spot := Vector3i((corners[i] / step).round())
		if not spots.has(spot):
			spots[spot] = spots.size()
		welded[i] = spots[spot]
	tops.resize(spots.size())

func top(corner: int) -> int:
	var at: int = corner
	while tops[at] != at:
		tops[at] = tops[tops[at]]
		at = tops[at]
	return at

func join(triangles: PackedInt32Array) -> void:
	for i: int in range(tops.size()):
		tops[i] = i
	for triangle: int in triangles:
		var first: int = top(welded[triangle * 3])
		tops[top(welded[triangle * 3 + 1])] = first
		tops[top(welded[triangle * 3 + 2])] = first

func normal(triangle: int) -> Vector3:
	var from: Vector3 = corners[triangle * 3]
	return (corners[triangle * 3 + 2] - from).cross(corners[triangle * 3 + 1] - from)

func highest(triangle: int) -> float:
	return maxf(corners[triangle * 3].y, maxf(corners[triangle * 3 + 1].y, corners[triangle * 3 + 2].y))

func without_slab() -> PackedInt32Array:
	var count: int = floori(corners.size() / 3.0)
	var low: float = bounds.position.y + bounds.size.y * LOW
	var flat := PackedInt32Array()
	for triangle: int in range(count):
		var out: Vector3 = normal(triangle)
		if highest(triangle) < low and out.y > FACES_UP * out.length():
			flat.append(triangle)
	join(flat)
	var areas: Dictionary[int, float] = {}
	for triangle: int in flat:
		var patch: int = top(welded[triangle * 3])
		var had: float = areas.get(patch, 0.0)
		areas[patch] = had + normal(triangle).y * 0.5
	var least: float = SLAB_SHARE * bounds.size.x * bounds.size.z
	var slab: Dictionary[int, bool] = {}
	var slab_corners: Dictionary[int, bool] = {}
	var heights: Array[Vector2] = []
	var whole: float = 0.0
	for triangle: int in flat:
		if areas[top(welded[triangle * 3])] < least:
			continue
		slab[triangle] = true
		var middle: float = 0.0
		for corner: int in range(triangle * 3, triangle * 3 + 3):
			slab_corners[welded[corner]] = true
			middle += corners[corner].y / 3.0
		heights.append(Vector2(middle, normal(triangle).y))
		whole += normal(triangle).y
	var kept := PackedInt32Array()
	if slab.is_empty():
		return kept
	var level: float = middle_height(heights, whole) + bounds.size.y * SKIRT
	for triangle: int in range(count):
		if slab.has(triangle):
			continue
		var skirt: bool = highest(triangle) < low
		for corner: int in range(triangle * 3, triangle * 3 + 3):
			skirt = skirt and (corners[corner].y <= level or slab_corners.has(welded[corner]))
		if not skirt:
			kept.append(triangle)
	return kept

static func middle_height(heights: Array[Vector2], whole: float) -> float:
	heights.sort()
	var passed: float = 0.0
	for height: Vector2 in heights:
		passed += height.y
		if passed >= whole * 0.5:
			return height.x
	return heights[-1].x

func group(kept: PackedInt32Array) -> void:
	join(kept)
	var parts: Dictionary[int, AABB] = {}
	for triangle: int in kept:
		var part: int = top(welded[triangle * 3])
		var box: AABB = parts.get(part, AABB(corners[triangle * 3], Vector3.ZERO))
		parts[part] = box.expand(corners[triangle * 3]).expand(corners[triangle * 3 + 1]).expand(corners[triangle * 3 + 2])
	var order: Array[int] = []
	order.assign(parts.keys())
	order.sort_custom(func(a: int, b: int) -> bool: return plan_area(parts[a]) > plan_area(parts[b]))
	var rough: Array[AABB] = []
	var rough_of: Dictionary[int, int] = {}
	for part: int in order:
		var best: int = -1
		var share: float = 0.0
		for i: int in range(rough.size()):
			var inside: float = share_inside(parts[part], rough[i])
			if inside >= OVERLAP and inside > share:
				best = i
				share = inside
		if best < 0:
			best = rough.size()
			rough.append(parts[part])
		else:
			rough[best] = rough[best].merge(parts[part])
		rough_of[part] = best
	var numbered: PackedInt32Array = number(rough)
	group_of.resize(floori(corners.size() / 3.0))
	group_of.fill(LEFT_OUT)
	for triangle: int in kept:
		group_of[triangle] = numbered[rough_of[top(welded[triangle * 3])]]

func number(rough: Array[AABB]) -> PackedInt32Array:
	var tall: float = bounds.size.y
	var numbered := PackedInt32Array()
	numbered.resize(rough.size())
	numbered.fill(LEFT_OUT)
	var bodies: Array[AABB] = []
	for i: int in range(rough.size()):
		if rough[i].size.y >= HOUSE_HIGH * tall and minf(rough[i].size.x, rough[i].size.z) >= HOUSE_WIDE * tall:
			numbered[i] = bodies.size()
			bodies.append(rough[i])
	boxes = bodies.duplicate()
	var walls: float = 0.0
	for i: int in range(rough.size()):
		if numbered[i] != LEFT_OUT:
			continue
		var nearest: int = LEFT_OUT
		var reach: float = LOOSE_NEAR * tall
		for body: int in range(bodies.size()):
			var past: float = stands_past(rough[i], bodies[body])
			if past <= reach:
				nearest = body
				reach = past
		if nearest != LEFT_OUT:
			numbered[i] = nearest
			boxes[nearest] = boxes[nearest].merge(rough[i])
			continue
		numbered[i] = boxes.size()
		boxes.append(rough[i])
		if rough[i].size.y >= WALL_HIGH * tall:
			walls += maxf(rough[i].size.x, rough[i].size.z)
	var walled: bool = walls >= WALLED * maxf(bounds.size.x, bounds.size.z)
	houses = 0 if walled else bodies.size()
	return numbered

func plan_area(box: AABB) -> float:
	var thin: float = THIN * bounds.size.y
	return maxf(box.size.x, thin) * maxf(box.size.z, thin)

func share_inside(part: AABB, body: AABB) -> float:
	var near: float = TOUCH * bounds.size.y
	var thin: float = THIN * bounds.size.y
	var across: float = minf(part.end.x, body.end.x + near) - maxf(part.position.x, body.position.x - near)
	var along: float = minf(part.end.z, body.end.z + near) - maxf(part.position.z, body.position.z - near)
	if across < 0.0 or along < 0.0:
		return 0.0
	return minf(maxf(across, thin) * maxf(along, thin) / plan_area(part), 1.0)

static func stands_past(part: AABB, body: AABB) -> float:
	return maxf(maxf(body.position.x - part.position.x, part.end.x - body.end.x),
		maxf(body.position.z - part.position.z, part.end.z - body.end.z))

static func samples(box: AABB, placed: Transform3D) -> PackedVector3Array:
	var columns: int = maxi(ceili(box.size.x * placed.basis.x.length() / Placement.BEND_CELL), 1)
	var rows: int = maxi(ceili(box.size.z * placed.basis.z.length() / Placement.BEND_CELL), 1)
	var found := PackedVector3Array()
	for row: int in range(rows + 1):
		for column: int in range(columns + 1):
			var at: Vector3 = placed * (box.position + Vector3(box.size.x * column / columns, 0.0, box.size.z * row / rows))
			found.append(Vector3(at.x, 0.0, at.z))
	return found

static func land_across(box: AABB, placed: Transform3D, ground: Callable) -> Vector2:
	var low: float = INF
	var high: float = -INF
	for at: Vector3 in samples(box, placed):
		var land: float = ground.call(at)
		if is_finite(land):
			low = minf(low, land)
			high = maxf(high, land)
	return Vector2(low, high)

func least_size(placed: Transform3D) -> float:
	var heights: PackedFloat32Array = building_highs.duplicate()
	heights.sort()
	var door: float = DOOR_OF_HOUSE * heights[floori(heights.size() / 2.0)] * placed.basis.y.length()
	return minf(DOOR_OF_FIGURE * Grid.FIGURE_HEIGHT / maxf(door, 0.001), 1.0)

func squeezed(size: float, aside: float) -> Transform3D:
	var front := Vector3(bounds.get_center().x, bounds.position.y, bounds.position.z)
	var across := Vector3(aside * (1.0 - size) * bounds.size.x * 0.5, 0.0, 0.0)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), front * (1.0 - size) + across)

func score(placed: Transform3D, ground: Callable, squeeze: Transform3D, taken: Callable) -> Vector2:
	var held: int = 0
	var worst: float = 0.0
	for whole: AABB in judged:
		var box: AABB = squeeze * whole
		var land: Vector2 = land_across(box, placed, ground)
		if is_finite(land.x):
			worst = maxf(worst, (land.y - land.x) / maxf(box.size.y * placed.basis.y.length(), 0.001))
		if taken.is_valid():
			for at: Vector3 in samples(box, placed):
				if taken.call(at):
					held += 1
					break
	return Vector2(held, worst)

func fitting(placed: Transform3D, ground: Callable, taken: Callable) -> Transform3D:
	var least: float = least_size(placed)
	var sizes: Array[float] = []
	var size: float = 1.0
	while size > least:
		sizes.append(size)
		size -= SHRINK_STEP
	sizes.append(least)
	var best := Transform3D.IDENTITY
	var best_score := Vector2(INF, INF)
	for tried: float in sizes:
		for aside: float in SHIFTS:
			var squeeze: Transform3D = squeezed(tried, aside)
			var found: Vector2 = score(placed, ground, squeeze, taken)
			if found.x == 0.0 and found.y <= HIDES:
				return squeeze
			if found.x < best_score.x or found.x == best_score.x and found.y < best_score.y - GAIN:
				best = squeeze
				best_score = found
	push_warning("SettlementHouses: no size down to %.2f stands the village here: %d houses in taken room, %.2f of a house's height under one" % [
		least, int(best_score.x), best_score.y])
	return best

func rises(placed: Transform3D, ground: Callable, squeeze: Transform3D) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for whole: AABB in boxes:
		var box: AABB = squeeze * whole
		var land: Vector2 = land_across(box, placed, ground)
		if not is_finite(land.x):
			found.append(NAN)
			continue
		var foot: float = maxf(land.x, land.y - HIDES * box.size.y * placed.basis.y.length())
		found.append(foot - Placement.DRAPE_SINK - (placed * box.position).y)
	return found

func moved(built: Mesh, lifts: PackedFloat32Array, up: Vector3, squeeze: Transform3D) -> ArrayMesh:
	var stood := ArrayMesh.new()
	var back: Basis = pose.basis.inverse()
	var shrunk: Transform3D = pose.affine_inverse() * squeeze * pose
	var before: int = 0
	for surface: int in range(built.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(built, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = corner_indices(arrays)
		var kept := PackedInt32Array()
		var spots := PackedVector3Array()
		var held_by := PackedInt32Array()
		spots.resize(vertices.size())
		held_by.resize(vertices.size())
		held_by.fill(LEFT_OUT)
		for i: int in range(indices.size()):
			var body: int = group_of[before + floori(i / 3.0)]
			if body == LEFT_OUT or is_nan(lifts[body]):
				continue
			var index: int = indices[i]
			kept.append(index)
			held_by[index] = body
			spots[index] = shrunk * vertices[index] + back * (up * lifts[body])
		before += floori(indices.size() / 3.0)
		if kept.is_empty():
			continue
		for i: int in range(spots.size()):
			if held_by[i] == LEFT_OUT:
				spots[i] = spots[kept[0]]
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_INDEX] = kept
		var levels: Dictionary = levels_of(built, surface, held_by, kept.size())
		if levels.is_empty():
			GpuReadback.add_held(stood, Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			GpuReadback.add_surface(stood, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		stood.surface_set_material(stood.get_surface_count() - 1, built.surface_get_material(surface))
	return stood

static func levels_of(built: Mesh, surface: int, held_by: PackedInt32Array, whole: int) -> Dictionary:
	var found: Dictionary = {}
	if not built is ArrayMesh:
		return found
	var levels: Dictionary = GpuReadback.levels_at(built as ArrayMesh, surface)
	var keys: Array = levels.keys()
	keys.sort()
	var last: int = whole
	for key: float in keys:
		var indices: PackedInt32Array = levels[key]
		var kept := PackedInt32Array()
		for at: int in range(0, indices.size() - 2, 3):
			var body: int = held_by[indices[at]]
			if body != LEFT_OUT and held_by[indices[at + 1]] == body and held_by[indices[at + 2]] == body:
				kept.append_array(indices.slice(at, at + 3))
		if not kept.is_empty() and kept.size() < last:
			found[key] = kept
			last = kept.size()
	return found
