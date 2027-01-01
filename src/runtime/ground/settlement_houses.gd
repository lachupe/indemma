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
const FIGURE_HEIGHT: float = 1.7
const DOOR_OF_FIGURE: float = 0.5
const GAIN: float = 0.05
const FLAT_HIGH: float = 0.3
const BUILDING_SHARE: float = 0.5
const BODY: StringName = &"settlement_body"
const BODIES: StringName = &"settlement_bodies"
const BOXES: StringName = &"settlement_boxes"
const POSE: StringName = &"settlement_pose"
const PLACE: StringName = &"settlement_place"

class Footprint:
	extends RefCounted

	var under: Rect2
	var count: Vector2i
	var land: PackedFloat32Array
	var taken := PackedByteArray()
	var sums := PackedInt32Array()

	static func nodes_of(over: Rect2, first_row: int, rows: int) -> PackedVector3Array:
		var wide: int = Placement.bend_columns(over).x
		var nodes := PackedVector3Array()
		nodes.resize(wide * rows)
		for row: int in range(rows):
			for column: int in range(wide):
				nodes[row * wide + column] = Vector3(over.position.x + column * Placement.BEND_CELL, 0.0, over.position.y + (first_row + row) * Placement.BEND_CELL)
		return nodes

	func _init(over: Rect2, heights: PackedFloat32Array, marked: PackedByteArray = PackedByteArray()) -> void:
		under = over
		count = Placement.bend_columns(over)
		land = heights
		if marked.is_empty():
			return
		taken = marked.duplicate()
		sums.resize((count.x + 1) * (count.y + 1))
		var some: bool = false
		for row: int in range(count.y):
			var along: int = 0
			for column: int in range(count.x):
				along += taken[row * count.x + column]
				sums[(row + 1) * (count.x + 1) + column + 1] = sums[row * (count.x + 1) + column + 1] + along
			some = some or along > 0
		if not some:
			taken.clear()

	func land_at(at: Vector3) -> float:
		var spot: Vector2 = ((Vector2(at.x, at.z) - under.position) / Placement.BEND_CELL).clamp(Vector2.ZERO, Vector2(count - Vector2i.ONE))
		var low := Vector2i(spot)
		var high: Vector2i = (low + Vector2i.ONE).min(count - Vector2i.ONE)
		var part: Vector2 = spot - Vector2(low)
		return lerpf(lerpf(land[low.y * count.x + low.x], land[low.y * count.x + high.x], part.x),
			lerpf(land[high.y * count.x + low.x], land[high.y * count.x + high.x], part.x), part.y)

	func taken_at(at: Vector3) -> bool:
		var spot: Vector2 = ((Vector2(at.x, at.z) - under.position) / Placement.BEND_CELL).clamp(Vector2.ZERO, Vector2(count - Vector2i.ONE))
		var low := Vector2i(spot)
		var high: Vector2i = (low + Vector2i.ONE).min(count - Vector2i.ONE)
		var part: Vector2 = spot - Vector2(low)
		return lerpf(lerpf(taken[low.y * count.x + low.x], taken[low.y * count.x + high.x], part.x),
			lerpf(taken[high.y * count.x + low.x], taken[high.y * count.x + high.x], part.x), part.y) > 0.5

	static func feet(box: AABB, placed: Transform3D) -> PackedVector3Array:
		var found := PackedVector3Array()
		for corner: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2.ONE]:
			found.append(placed * (box.position + Vector3(box.size.x * corner.x, 0.0, box.size.z * corner.y)))
		return found

	func nodes_in(at: PackedVector3Array) -> Rect2i:
		var low := Vector2(at[0].x, at[0].z)
		var high: Vector2 = low
		for spot: Vector3 in at:
			low = low.min(Vector2(spot.x, spot.z))
			high = high.max(Vector2(spot.x, spot.z))
		var first := Vector2i(((low - under.position) / Placement.BEND_CELL).ceil()).max(Vector2i.ZERO)
		var past: Vector2i = (Vector2i(((high - under.position) / Placement.BEND_CELL).floor()) + Vector2i.ONE).min(count)
		return Rect2i(first, (past - first).max(Vector2i.ZERO))

	func across(box: AABB, placed: Transform3D) -> Vector2:
		var at: PackedVector3Array = feet(box, placed)
		var low: float = INF
		var high: float = -INF
		for spot: Vector3 in at:
			var height: float = land_at(spot)
			if is_finite(height):
				low = minf(low, height)
				high = maxf(high, height)
		var inside: Rect2i = nodes_in(at)
		for row: int in range(inside.position.y, inside.end.y):
			for node: int in range(row * count.x + inside.position.x, row * count.x + inside.end.x):
				var height: float = land[node]
				if is_finite(height):
					low = minf(low, height)
					high = maxf(high, height)
		return Vector2(low, high)

	func holds(box: AABB, placed: Transform3D) -> bool:
		if taken.is_empty():
			return false
		var at: PackedVector3Array = feet(box, placed)
		for spot: Vector3 in at:
			if taken_at(spot):
				return true
		var inside: Rect2i = nodes_in(at)
		if not inside.has_area():
			return false
		var wide: int = count.x + 1
		return sums[inside.end.y * wide + inside.end.x] - sums[inside.position.y * wide + inside.end.x] \
			- sums[inside.end.y * wide + inside.position.x] + sums[inside.position.y * wide + inside.position.x] > 0

class Part:
	extends RefCounted

	var piece: MeshInstance3D
	var built: Mesh
	var to_node: Transform3D
	var body: int = LEFT_OUT
	var boxes_of: Dictionary = {}
	var ranges := PackedInt32Array()
	var box: AABB
	var surfaces: Array[Dictionary] = []
	var known: SettlementHouses
	var mesh: ArrayMesh
	var turned: bool = false
	var turn: Transform3D

	func _init(of_piece: MeshInstance3D) -> void:
		piece = of_piece
		built = piece.get_meta(Placement.DRAPED, piece.mesh)
		to_node = piece.transform
		box = built.get_aabb()
		if piece.has_meta(SettlementHouses.BODY):
			body = piece.get_meta(SettlementHouses.BODY)
		if built.has_meta(SettlementHouses.BOXES):
			boxes_of = built.get_meta(SettlementHouses.BOXES)
		if built.has_meta(SettlementHouses.BODIES):
			ranges = built.get_meta(SettlementHouses.BODIES)
		if built.has_meta(SettlementHouses.SPLIT):
			known = built.get_meta(SettlementHouses.SPLIT)

	func read_surface() -> bool:
		if surfaces.size() < built.get_surface_count():
			surfaces.append(SettlementHouses.arrays_of(built, surfaces.size()))
		return surfaces.size() >= built.get_surface_count()

	func read_surfaces() -> void:
		while not read_surface():
			pass

var surfaces: Array[Dictionary] = []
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

static func stand(parts: Array[Part], placed: Transform3D, up: Vector3, spot: Footprint, steep: bool, place: String) -> float:
	var seen: Dictionary[int, bool] = {}
	for part: Part in parts:
		for id: int in bodies_in(part):
			seen[id] = true
	if seen.size() > 1:
		return stand_composed(parts, placed, up, spot, steep, place)
	if parts.size() != 1:
		return NAN
	var body: Part = parts[0]
	if body.known == null or not body.known.posed_as(body.to_node):
		body.known = split(body.surfaces, body.to_node)
	var found: SettlementHouses = body.known
	if found.houses < LEAST_HOUSES:
		return NAN
	var here: SettlementHouses = found.seated_at(body.to_node)
	if not steep and here.score(placed, spot, Transform3D.IDENTITY).x == 0.0:
		return NAN
	var squeeze: Transform3D = here.fitting(placed, spot, place)
	var lifts: PackedFloat32Array = here.lifts_over(placed, spot, squeeze)
	body.mesh = found.moved(body.surfaces, body.to_node, lifts, up, squeeze)
	return most_of(lifts)

static func place_of(node: Node3D) -> String:
	var named: String = node.get_meta(PLACE, str(node.name))
	return named

func seated_at(to_node: Transform3D) -> SettlementHouses:
	var map: Transform3D = to_node * pose.affine_inverse()
	var here := SettlementHouses.new()
	here.bounds = map * bounds
	here.houses = houses
	for box: AABB in boxes:
		here.boxes.append(map * box)
	here.judged = here.boxes.slice(0, houses)
	for box: AABB in here.judged:
		here.building_highs.append(box.size.y)
	return here

static func most_of(lifts: PackedFloat32Array) -> float:
	var most: float = 0.0
	for lift: float in lifts:
		if is_finite(lift):
			most = maxf(most, absf(lift))
	return most

static func bodies_in(part: Part) -> PackedInt32Array:
	var found := PackedInt32Array()
	if part.body != LEFT_OUT:
		found.append(part.body)
		return found
	found.append_array(PackedInt32Array(part.boxes_of.keys()))
	return found

static func unstand(pieces: Array[MeshInstance3D]) -> void:
	for piece: MeshInstance3D in pieces:
		if piece.has_meta(POSE):
			piece.transform = piece.get_meta(POSE)
			piece.remove_meta(POSE)

static func parts_of(pieces: Array[MeshInstance3D]) -> Array[Part]:
	var found: Array[Part] = []
	for piece: MeshInstance3D in pieces:
		if not Placement.is_foot(piece) and piece.mesh != null:
			found.append(Part.new(piece))
	return found

static func gathered(standing: Array[Part], order: Dictionary[int, int]) -> SettlementHouses:
	var held: Dictionary[int, AABB] = {}
	for part: Part in standing:
		var found: Dictionary = {}
		if part.body != LEFT_OUT:
			found[part.body] = part.box
		else:
			found = part.boxes_of
		for id: int in found:
			var own: AABB = found[id]
			var box: AABB = part.to_node * own
			var known: AABB = held.get(id, box)
			held[id] = box.merge(known)
	var here := SettlementHouses.new()
	var highest_of: float = 0.0
	for id: int in held:
		var box: AABB = held[id]
		order[id] = here.boxes.size()
		here.bounds = box if here.boxes.is_empty() else here.bounds.merge(box)
		here.boxes.append(box)
		if box.size.y >= FLAT_HIGH:
			here.judged.append(box)
			highest_of = maxf(highest_of, box.size.y)
	for box: AABB in here.judged:
		if box.size.y >= BUILDING_SHARE * highest_of:
			here.building_highs.append(box.size.y)
	return here

static func stand_composed(standing: Array[Part], placed: Transform3D, up: Vector3, spot: Footprint, steep: bool, place: String) -> float:
	var order: Dictionary[int, int] = {}
	var here: SettlementHouses = gathered(standing, order)
	if here.judged.is_empty() or not steep and here.score(placed, spot, Transform3D.IDENTITY).x == 0.0:
		return NAN
	var squeeze: Transform3D = here.fitting(placed, spot, place)
	var lifts: PackedFloat32Array = here.lifts_over(placed, spot, squeeze)
	for part: Part in standing:
		if part.body != LEFT_OUT:
			var lift: float = lifts[order[part.body]]
			part.turned = true
			part.turn = Transform3D(Basis.IDENTITY, up * (lift if is_finite(lift) else 0.0)) * squeeze * part.to_node
		elif not part.ranges.is_empty():
			part.mesh = here.laid(part, order, lifts, placed, spot, squeeze, up)
	return most_of(lifts)

func laid(part: Part, order: Dictionary[int, int], lifts: PackedFloat32Array,
		placed: Transform3D, spot: Footprint, squeeze: Transform3D, up: Vector3) -> ArrayMesh:
	var stood := ArrayMesh.new()
	var to_node: Transform3D = part.to_node
	var back: Transform3D = to_node.affine_inverse()
	var ranges: PackedInt32Array = part.ranges
	var surface: Dictionary = part.surfaces[0]
	var read: Array = surface["arrays"]
	var arrays: Array = read.duplicate()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var moved_to := PackedVector3Array()
	for at: int in range(0, ranges.size(), 3):
		var body: int = order[ranges[at]]
		var run: PackedVector3Array = vertices.slice(ranges[at + 1], ranges[at + 1] + ranges[at + 2])
		var lift: float = lifts[body]
		if boxes[body].size.y >= FLAT_HIGH:
			var rigid := Transform3D(Basis.IDENTITY, up * (lift if is_finite(lift) else 0.0))
			moved_to.append_array((back * rigid * squeeze * to_node) * run)
			continue
		var base: float = (placed * (squeeze * boxes[body]).position).y
		for index: int in range(run.size()):
			var shrunk: Vector3 = squeeze * (to_node * run[index])
			var rise: float = spot.land_at(placed * shrunk) - Placement.DRAPE_SINK - base
			run[index] = back * (shrunk + up * (rise if is_finite(rise) else 0.0))
		moved_to.append_array(run)
	arrays[Mesh.ARRAY_VERTEX] = moved_to
	var levels: Dictionary = surface["levels"]
	if levels.is_empty():
		GpuReadback.add_held(stood, Mesh.PRIMITIVE_TRIANGLES, arrays)
	else:
		GpuReadback.add_surface(stood, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
	var material: Material = surface["material"]
	stood.surface_set_material(0, material)
	return stood

static func read_of(built: Mesh) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for surface: int in range(built.get_surface_count()):
		found.append(arrays_of(built, surface))
	return found

static func arrays_of(built: Mesh, surface: int) -> Dictionary:
	var levels: Dictionary = GpuReadback.levels_at(built as ArrayMesh, surface) if built is ArrayMesh else {}
	return {"primitive": GpuReadback.surface_primitive(built, surface), "arrays": GpuReadback.arrays(built, surface),
		"levels": levels, "material": built.surface_get_material(surface)}

func posed_as(to_node: Transform3D) -> bool:
	return pose.basis.orthonormalized().is_equal_approx(to_node.basis.orthonormalized())

static func of(built: Mesh, to_node: Transform3D) -> SettlementHouses:
	var known: SettlementHouses = built.get_meta(SPLIT) if built.has_meta(SPLIT) else null
	if known != null and known.posed_as(to_node):
		return known
	var made: SettlementHouses = split_of(built, to_node)
	built.set_meta(SPLIT, made)
	return made

static func split_of(built: Mesh, to_node: Transform3D) -> SettlementHouses:
	return split(read_of(built), to_node)

static func split(read: Array[Dictionary], to_node: Transform3D) -> SettlementHouses:
	var made := SettlementHouses.new()
	made.pose = to_node
	made.divide(read)
	if made.houses >= LEAST_HOUSES:
		made.regroup(read)
	made.corners = PackedVector3Array()
	made.welded = PackedInt32Array()
	made.tops = PackedInt32Array()
	made.group_of = PackedInt32Array()
	return made

func regroup(read: Array[Dictionary]) -> void:
	var before: int = 0
	for surface: int in range(read.size()):
		var source: Array = read[surface]["arrays"]
		var arrays: Array = source.duplicate()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = corner_indices(arrays)
		var held_by := PackedInt32Array()
		held_by.resize(vertices.size())
		held_by.fill(LEFT_OUT)
		for i: int in range(indices.size()):
			var body: int = group_of[before + floori(i / 3.0)]
			if body != LEFT_OUT:
				held_by[indices[i]] = body
		var starts := PackedInt32Array()
		starts.resize(boxes.size() + 1)
		for body: int in held_by:
			if body != LEFT_OUT:
				starts[body + 1] += 1
		var ranges := PackedInt32Array()
		for body: int in range(boxes.size()):
			if starts[body + 1] > 0:
				ranges.append_array(PackedInt32Array([body, starts[body], starts[body + 1]]))
			starts[body + 1] += starts[body]
		var olds := PackedInt32Array()
		olds.resize(starts[boxes.size()])
		var new_of := PackedInt32Array()
		new_of.resize(vertices.size())
		for index: int in range(vertices.size()):
			var body: int = held_by[index]
			if body != LEFT_OUT:
				new_of[index] = starts[body]
				olds[starts[body]] = index
				starts[body] += 1
		var kept := PackedInt32Array()
		for i: int in range(indices.size()):
			if group_of[before + floori(i / 3.0)] != LEFT_OUT:
				kept.append(new_of[indices[i]])
		before += floori(indices.size() / 3.0)
		if kept.is_empty():
			continue
		var lighter: Dictionary = read[surface]["levels"]
		var levels: Dictionary = levels_of(lighter, held_by, new_of, kept.size())
		for slot: int in range(arrays.size()):
			if slot != Mesh.ARRAY_INDEX and arrays[slot] != null:
				arrays[slot] = picked(arrays[slot], olds, floori(float(len(arrays[slot])) / vertices.size()))
		arrays[Mesh.ARRAY_INDEX] = kept
		surfaces.append({"surface": surface, "arrays": arrays, "ranges": ranges, "levels": levels})

static func picked(source: Variant, olds: PackedInt32Array, stride: int) -> Variant:
	var read: Array = type_convert(source, TYPE_ARRAY)
	var found: Array = []
	found.resize(olds.size() * stride)
	for at: int in range(olds.size()):
		for part: int in range(stride):
			found[at * stride + part] = read[olds[at] * stride + part]
	return type_convert(found, typeof(source))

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

func divide(read: Array[Dictionary]) -> void:
	for surface: Dictionary in read:
		var primitive: int = surface["primitive"]
		if primitive != Mesh.PRIMITIVE_TRIANGLES:
			return
		var arrays: Array = surface["arrays"]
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

func least_size(placed: Transform3D) -> float:
	var heights: PackedFloat32Array = building_highs.duplicate()
	heights.sort()
	var door: float = DOOR_OF_HOUSE * heights[floori(heights.size() / 2.0)] * placed.basis.y.length()
	return minf(DOOR_OF_FIGURE * FIGURE_HEIGHT / maxf(door, 0.001), 1.0)

func squeezed(size: float, aside: float) -> Transform3D:
	var front := Vector3(bounds.get_center().x, bounds.position.y, bounds.position.z)
	var across := Vector3(aside * (1.0 - size) * bounds.size.x * 0.5, 0.0, 0.0)
	return Transform3D(Basis.from_scale(Vector3.ONE * size), front * (1.0 - size) + across)

func score(placed: Transform3D, spot: Footprint, squeeze: Transform3D, beat: Vector2 = Vector2(INF, INF)) -> Vector2:
	var held: int = 0
	var worst: float = 0.0
	for whole: AABB in judged:
		var box: AABB = squeeze * whole
		var land: Vector2 = spot.across(box, placed)
		if is_finite(land.x):
			worst = maxf(worst, (land.y - land.x) / maxf(box.size.y * placed.basis.y.length(), 0.001))
		if spot.holds(box, placed):
			held += 1
		if held > beat.x or held == beat.x and held > 0 and worst >= beat.y - GAIN or held == beat.x and worst > maxf(beat.y - GAIN, HIDES):
			break
	return Vector2(held, worst)

func fitting(placed: Transform3D, spot: Footprint, place: String = "") -> Transform3D:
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
			if tried == 1.0 and aside != 0.0:
				continue
			var squeeze: Transform3D = squeezed(tried, aside)
			var found: Vector2 = score(placed, spot, squeeze, best_score)
			if found.x == 0.0 and found.y <= HIDES:
				return squeeze
			if found.x < best_score.x or found.x == best_score.x and found.y < best_score.y - GAIN:
				best = squeeze
				best_score = found
	push_warning("SettlementHouses: no size down to %.2f stands %s: %d houses in taken room, %.2f of a house's height under one" % [
		least, place, int(best_score.x), best_score.y])
	return best

func lifts_over(placed: Transform3D, spot: Footprint, squeeze: Transform3D) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for whole: AABB in boxes:
		var box: AABB = squeeze * whole
		var land: Vector2 = spot.across(box, placed)
		if not is_finite(land.x):
			found.append(NAN)
			continue
		var foot: float = maxf(land.x, land.y - HIDES * box.size.y * placed.basis.y.length())
		found.append(foot - Placement.DRAPE_SINK - (placed * box.position).y)
	return found

func moved(read: Array[Dictionary], to_node: Transform3D, lifts: PackedFloat32Array, up: Vector3, squeeze: Transform3D) -> ArrayMesh:
	var stood := ArrayMesh.new()
	var back: Transform3D = to_node.affine_inverse()
	for prepared: Dictionary in surfaces:
		var shared: Array = prepared["arrays"]
		var arrays: Array = shared.duplicate()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ranges: PackedInt32Array = prepared["ranges"]
		var moved_to := PackedVector3Array()
		for at: int in range(0, ranges.size(), 3):
			var lift: float = lifts[ranges[at]]
			var rigid := Transform3D(Basis.IDENTITY, up * (lift if is_finite(lift) else 0.0))
			moved_to.append_array((back * rigid * squeeze * to_node) * vertices.slice(ranges[at + 1], ranges[at + 1] + ranges[at + 2]))
		arrays[Mesh.ARRAY_VERTEX] = moved_to
		var levels: Dictionary = prepared["levels"]
		if levels.is_empty():
			GpuReadback.add_held(stood, Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			GpuReadback.add_surface(stood, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		var surface: int = prepared["surface"]
		var material: Material = read[surface]["material"]
		stood.surface_set_material(stood.get_surface_count() - 1, material)
	return stood

static func levels_of(levels: Dictionary, held_by: PackedInt32Array, new_of: PackedInt32Array, whole: int) -> Dictionary:
	var found: Dictionary = {}
	var keys: Array = levels.keys()
	keys.sort()
	var last: int = whole
	for key: float in keys:
		var indices: PackedInt32Array = levels[key]
		var kept := PackedInt32Array()
		for at: int in range(0, indices.size() - 2, 3):
			var body: int = held_by[indices[at]]
			if body != LEFT_OUT and held_by[indices[at + 1]] == body and held_by[indices[at + 2]] == body:
				for corner: int in range(at, at + 3):
					kept.append(new_of[indices[corner]])
		if not kept.is_empty() and kept.size() < last:
			found[key] = kept
			last = kept.size()
	return found
