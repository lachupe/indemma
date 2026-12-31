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

var pose: Transform3D
var bounds := AABB()
var corners := PackedVector3Array()
var welded := PackedInt32Array()
var tops := PackedInt32Array()
var group_of := PackedInt32Array()
var boxes: Array[AABB] = []
var houses: int = 0

static func stand(node: Node3D, pieces: Array[MeshInstance3D], ground: Callable) -> float:
	var body: MeshInstance3D = null
	for piece: MeshInstance3D in pieces:
		if Placement.is_foot(piece) or piece.mesh == null:
			continue
		if body != null:
			return NAN
		body = piece
	if body == null:
		return NAN
	var built: Mesh = body.get_meta(Placement.DRAPED, body.mesh)
	var split: SettlementHouses = of(built, body.transform)
	if split.houses < LEAST_HOUSES:
		return NAN
	var lifts: PackedFloat32Array = split.rises(node.transform, ground)
	var stood: ArrayMesh = split.moved(built, lifts, node.basis.inverse() * Vector3.UP)
	body.set_meta(Placement.DRAPED, built)
	body.mesh = stood
	var most: float = 0.0
	for lift: float in lifts:
		if is_finite(lift):
			most = maxf(most, absf(lift))
	return most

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

static func land_across(box: AABB, placed: Transform3D, ground: Callable) -> Vector2:
	var columns: int = maxi(ceili(box.size.x * placed.basis.x.length() / Placement.BEND_CELL), 1)
	var rows: int = maxi(ceili(box.size.z * placed.basis.z.length() / Placement.BEND_CELL), 1)
	var low: float = INF
	var high: float = -INF
	for row: int in range(rows + 1):
		for column: int in range(columns + 1):
			var at: Vector3 = placed * (box.position + Vector3(box.size.x * column / columns, 0.0, box.size.z * row / rows))
			var land: float = ground.call(Vector3(at.x, 0.0, at.z))
			if is_finite(land):
				low = minf(low, land)
				high = maxf(high, land)
	return Vector2(low, high)

func rises(placed: Transform3D, ground: Callable) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	var best: int = -1
	var best_share: float = INF
	var best_rise: float = 0.0
	var stands: bool = false
	for i: int in range(boxes.size()):
		var land: Vector2 = land_across(boxes[i], placed, ground)
		if not is_finite(land.x):
			found.append(NAN)
			continue
		var share: float = (land.y - land.x) / maxf(boxes[i].size.y * placed.basis.y.length(), 0.001)
		var rise: float = land.x - Placement.DRAPE_SINK - (placed * boxes[i].position).y
		found.append(rise if share <= HIDES else NAN)
		if i >= houses:
			continue
		stands = stands or share <= HIDES
		if share < best_share:
			best = i
			best_share = share
			best_rise = rise
	if not stands and best >= 0:
		found[best] = best_rise
	return found

func moved(built: Mesh, lifts: PackedFloat32Array, up: Vector3) -> ArrayMesh:
	var stood := ArrayMesh.new()
	var back: Basis = pose.basis.inverse()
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
			spots[index] = vertices[index] + back * (up * lifts[body])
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
