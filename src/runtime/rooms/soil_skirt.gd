class_name SoilSkirt
extends RefCounted

const MapElevation = preload("res://bake/ground/map_elevation.gd")

const NAME: String = "SoilSkirt"
const EPSILON: float = 0.08
const FOOT: float = 0.5
const STEP: float = 0.5
const PROBE: float = 0.05
const MARCH: float = 0.25
const MARCH_MOST: float = 6.5
const EARTH := Color("5e5547")
const ROCK := Color("6c6962")
const TINT_DEPTH: float = 0.35
const ROCK_DEPTH: float = 2.5
const DRAWN: int = 0
const BY_LAND: int = 1
const BY_CLIFF: int = 2

const READ_PAST: float = 0.25

static func read_by(layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	var frame: StringName = layout.frame_of(id)
	var rect: Rect2 = layout.rect_of(id)
	for cell: Vector3i in RectIndex.rect_cells(rect.grow(READ_PAST * 2.0), layout.storey_of(id)):
		for other: Variant in layout.rooms_at(frame, cell):
			var room: String = str(other)
			if room == id or found.has(room):
				continue
			var dims: Vector2 = layout.dims_of(room)
			if layout.rect_of(room).grow(READ_PAST * maxf(dims.x, dims.y)).intersects(rect):
				found.append(room)
	return found

static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not wanted(view, catalogue):
		return
	var ctx: Dictionary = RoomGroundFrame.soil_context(view)
	if ctx.is_empty():
		ctx = context(view, catalogue, overlay)
	var parent: Node3D = RoomGroundFrame.ground_node(view)
	var job := SkirtJob.new(parent, ctx)
	if RoomPlans.plan(view, job):
		return
	attach(parent, ctx, job.samples(), -1)

static func attach(parent: Node3D, ctx: Dictionary, samples: Array[Dictionary], index: int) -> void:
	if samples.is_empty() or not is_instance_valid(parent):
		return
	var mesh: SkirtMesh = skirt_mesh(ctx, samples)
	if mesh == null:
		return
	var node := MeshInstance3D.new()
	node.name = NAME
	node.mesh = mesh
	node.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS)
	DrawReach.none(node)
	parent.add_child(node)
	if index >= 0 and index < parent.get_child_count() - 1:
		parent.move_child(node, index)

static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	if view.surfaced:
		return false
	if view.bridge or view.aloft or view.has_meta("aloft") or view.id.is_empty():
		return false
	var layout: MapLayout = catalogue.layout
	if layout.deathtrap(view.id):
		return false
	var kind: String = str(layout.elevation_record(view.id).get("kind", ""))
	if kind == "tree":
		return false
	if layout.ground.raise_of(view.id) > MapElevation.SAME and not kind in ["terrain", "water"]:
		return false
	if not view.miniature:
		return false
	return RoomGroundFrame.ground_node(view).get_node_or_null("TerrainSurface") != null

static func context(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var id: String = view.id
	var place: Transform3D = RectIndex.room_transform(layout, id, MapLayout.WORLD, Vector3i.ZERO) * RoomGroundFrame.ground_node(view).transform
	var cell: Vector3i = layout.cell_of(id)
	var by_cell: bool = RoomFacts.land_cell(layout, id)
	var spans: Array = view.ground_facts.land_spans if by_cell else [[], [], [], []]
	var cliff: Array = RoomFaces.cliff_facts(view, catalogue) if by_cell and not view.miniature else [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]
	var closed: Array[bool] = [false, false, false, false]
	for side: int in range(4):
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		var downward: bool = float(step.get("ground", step.get("rise", 0.0))) <= 0.0
		closed[side] = (bool(step.get("face", false)) and downward) or bool(step.get("plinth", false))
	var land_any: bool = false
	for side: int in range(4):
		land_any = land_any or not (spans[side] as Array).is_empty()
	var ctx: Dictionary = {
		"catalogue": catalogue, "overlay": overlay, "layout": layout, "id": id, "frame": layout.frame_of(id),
		"place": place, "cell": cell, "map": Vector2(place.origin.x, place.origin.z),
		"relief": view.ground_facts.relief, "edge": view.ground_facts.land_edge,
		"heights": {}, "spans": spans, "land_any": land_any, "cliff": cliff, "closed": closed,
		"roads": view.ground_facts.road_lines if by_cell else {},
		"tint": skirt_tint(view, catalogue, overlay),
		"land": layout.has_land() and layout.frame_of(id) == MapLayout.WORLD and (layout.storey_of(id) == 0 or view.miniature),
		"near": {},
	}
	if view.soil_near is Dictionary:
		var shared: Dictionary = view.soil_near
		if not shared.has(ctx["frame"]):
			shared[ctx["frame"]] = {}
		ctx["near"] = shared[ctx["frame"]]
	var near: Array[String] = []
	for side: int in range(4):
		for other: Variant in layout.beside(id, side):
			if str(other) != id and not near.has(str(other)):
				near.append(str(other))
	if by_cell:
		for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			for other: Variant in layout.rooms_at(ctx["frame"], cell + Vector3i(corner.x, corner.y, 0)):
				if str(other) != id and not near.has(str(other)):
					near.append(str(other))
	ctx["near_ids"] = near
	return ctx

static func skirt_tint(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Color:
	if view.terrain in Vocab.terrain("water_and_under") or view.sky == BakedRooms.UNDERGROUND:
		return EARTH
	return GroundEdges.ground_colour(catalogue, overlay, view.id)


static func outline(ctx: Dictionary) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []
	outline_step({"ctx": ctx, "samples": samples, "at": 0}, -1)
	return samples

const WALK_STARTS: Array[Vector2] = [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]
const WALK_RUNS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const WALKED: Array[int] = [1, 2, 3, 0]

static func outline_step(job: Dictionary, until: int) -> bool:
	var ctx: Dictionary = job["ctx"]
	var samples: Array[Dictionary] = job["samples"]
	var count: int = roundi(Grid.SIZE / STEP)
	var total: int = 4 * count
	while int(job["at"]) < total * 2:
		var at: int = job["at"]
		if at < total:
			@warning_ignore("integer_division")
			var k: int = at / count
			var n: int = at % count
			var side: int = WALKED[k]
			var line: Vector2 = WALK_STARTS[k] + WALK_RUNS[k] * (n * STEP)
			var sides: Array[int] = [side]
			if n == 0:
				sides.append(WALKED[(k + 3) % 4])
			samples.append(edge_sample(ctx, line, sides))
		else:
			var sample: Dictionary = samples[at - total]
			if not bool(sample["skip"]):
				sample["top"] = own_height(ctx, sample["q"])
				sample["across"] = ground_across(ctx, sample)
		job["at"] = at + 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
	return int(job["at"]) >= total * 2

static func edge_sample(ctx: Dictionary, line: Vector2, sides: Array[int]) -> Dictionary:
	var closed: Array[bool] = ctx["closed"]
	var all_closed: bool = true
	for side: int in sides:
		all_closed = all_closed and closed[side]
	var sample: Dictionary = {"q": line, "line": line, "sides": sides, "cut": DRAWN, "skip": all_closed}
	if all_closed:
		return sample
	var cut: int = cut_by(ctx, line)
	if cut == DRAWN:
		return sample
	var normals: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	var cutting: int = cut_mask(ctx, line, true) & 15
	var inward := Vector2.ZERO
	for side: int in range(4):
		if cutting & (1 << side):
			inward -= normals[side]
	inward = inward.normalized() if inward != Vector2.ZERO else -line.normalized()
	var most: float = minf(MARCH_MOST, line.length() - TerrainFacts.PLAY_RADIUS)
	var t: float = 0.0
	var last_cut: int = cut
	while t < most:
		t += MARCH
		var found: int = cut_by(ctx, line + inward * t)
		if found == DRAWN:
			var low: float = t - MARCH
			var high: float = t
			for half: int in range(4):
				var middle: float = (low + high) * 0.5
				var there: int = cut_by(ctx, line + inward * middle)
				if there == DRAWN:
					high = middle
				else:
					low = middle
					last_cut = there
			sample["q"] = line + inward * high
			sample["cut"] = last_cut
			sample["skip"] = last_cut == BY_CLIFF
			return sample
		last_cut = found
	sample["cut"] = last_cut
	sample["skip"] = true
	return sample

static func cut_by(ctx: Dictionary, q: Vector2) -> int:
	return cut_mask(ctx, q, false) >> 4

static func cut_mask(ctx: Dictionary, q: Vector2, all: bool) -> int:
	var mask: int = 0
	var what: int = DRAWN
	var p: Vector2 = (ctx["map"] as Vector2) + q
	var from_side: Array[float] = [q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y]
	if bool(ctx["land_any"]):
		var spans: Array = ctx["spans"]
		var reach: float = TerrainFacts.edge_reach(p)
		for side: int in range(4):
			var stretches: Array = spans[side]
			if stretches.is_empty():
				continue
			var along: float = q.y if side % 2 == 0 else q.x
			var past: float = 1e4
			for k: int in range(mini(2, stretches.size())):
				var span: Vector2 = stretches[k]
				past = minf(past, maxf(maxf(span.x - along, along - span.y), 0.0))
			var to_land: float = Vector2(from_side[side], past).length()
			if to_land < reach and (to_land < reach * ROAD_FRAY or not on_road(ctx, q)):
				mask |= 1 << side
				what = BY_LAND
				if not all:
					return mask | (what << 4)
	var cliff: Array = ctx["cliff"]
	var sides: Vector4 = cliff[0]
	if sides != Vector4.ZERO:
		for side: int in range(4):
			if sides[side] <= 0.5:
				continue
			var stretches: Array = (cliff[1] as Array)[side]
			if stretches.is_empty():
				continue
			var span: Vector2 = stretches[0]
			var along: float = q.y if side % 2 == 0 else q.x
			var away: float = Vector2(from_side[side], maxf(maxf(span.x - along, along - span.y), 0.0)).length()
			var inside: float = minf(along - span.x, span.y - along)
			if away < TerrainFacts.cut_reach(p, inside):
				mask |= 1 << side
				what = BY_CLIFF if what == DRAWN else what
				if not all:
					return mask | (BY_CLIFF << 4)
	return mask | (what << 4)

static func own_height(ctx: Dictionary, q: Vector2) -> float:
	var relief: PackedFloat32Array = ctx["relief"]
	if relief.is_empty():
		return 0.0
	return drawn(relief, ctx["edge"], ctx["heights"], q)

static func drawn(relief: PackedFloat32Array, edge: PackedFloat32Array, cache: Dictionary, at: Vector2) -> float:
	var step: float = TerrainFacts.RELIEF_STEP
	var i0: int = floori((at.x + 8.0) / step)
	var j0: int = floori((at.y + 8.0) / step)
	var fx: float = (at.x + 8.0) / step - i0
	var fz: float = (at.y + 8.0) / step - j0
	var a: float = corner(relief, edge, cache, i0, j0)
	var c: float = corner(relief, edge, cache, i0 + 1, j0 + 1)
	if fx >= fz:
		var b: float = corner(relief, edge, cache, i0 + 1, j0)
		return a + fx * (b - a) + fz * (c - b)
	var d: float = corner(relief, edge, cache, i0, j0 + 1)
	return a + fz * (d - a) + fx * (c - d)

static func corner(relief: PackedFloat32Array, edge: PackedFloat32Array, cache: Dictionary, i: int, j: int) -> float:
	var key := Vector2i(i, j)
	if cache.has(key):
		return cache[key]
	var step: float = TerrainFacts.RELIEF_STEP
	var height: float = GroundHeight.room_ground_at(relief, edge, Vector2(-8.0 + i * step, -8.0 + j * step))
	cache[key] = height
	return height

const ROAD_FRAY: float = 0.35

static func on_road(ctx: Dictionary, q: Vector2) -> bool:
	var record: Dictionary = ctx.get("roads", {})
	if record.is_empty():
		return false
	var widths: Vector4 = record["widths"]
	var edges: Vector4 = record["edges"]
	for part: Dictionary in record["parts"]:
		var half: float = 0.0
		for side: int in part["sides"]:
			half = maxf(half, maxf(widths[side], edges[side]) * 0.5)
		if MapTerrain.road_distance(part, q, widths, record["styles"], record["offsets"], record["reach"]) < half:
			return true
	return false


static func ground_across(ctx: Dictionary, sample: Dictionary) -> float:
	var q: Vector2 = sample["q"]
	var top: float = world_y(ctx, q, float(sample["top"]))
	if int(sample["cut"]) == BY_LAND:
		var out: Vector2 = q + q.normalized() * PROBE
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(out.x, 0.0, out.y)
		return land_at(ctx, Vector2(spot.x, spot.z)) if bool(ctx["land"]) else NAN
	var outs: Array[Vector2] = []
	var sides: Array = sample["sides"]
	var normals: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	var diagonal := Vector2.ZERO
	for side: int in sides:
		outs.append(q + normals[side] * PROBE)
		diagonal += normals[side]
	if sides.size() > 1:
		outs.append(q + diagonal * PROBE)
	var lowest: float = NAN
	for out: Vector2 in outs:
		var there: float = ground_at(ctx, out, top)
		if not is_nan(there) and (is_nan(lowest) or there < lowest):
			lowest = there
	return lowest

static func ground_at(ctx: Dictionary, out: Vector2, near_y: float) -> float:
	var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(out.x, 0.0, out.y)
	var found: float = NAN
	for other: String in ctx["near_ids"]:
		var there: float = room_ground(ctx, other, spot)
		if not is_nan(there) and (is_nan(found) or absf(there - near_y) < absf(found - near_y)):
			found = there
	if not is_nan(found) or not bool(ctx["land"]):
		return found
	var layout: MapLayout = ctx["layout"]
	var cell := Vector3i(roundi(spot.x / Grid.SIZE), roundi(-spot.z / Grid.SIZE), 0)
	var tried: Array = ctx["near_ids"]
	for other: Variant in layout.rooms_at(MapLayout.WORLD, cell):
		if str(other) == str(ctx["id"]) or tried.has(other):
			continue
		var there: float = room_ground(ctx, str(other), spot)
		if not is_nan(there) and (is_nan(found) or absf(there - near_y) < absf(found - near_y)):
			found = there
	if not is_nan(found):
		return found
	var land: float = land_at(ctx, Vector2(spot.x, spot.z))
	var footprint: float = layout.footprint_level(cell)
	return land if is_nan(footprint) else minf(land, footprint)

static func land_at(ctx: Dictionary, spot: Vector2) -> float:
	return TerrainFacts.land_drawn(ctx["layout"], Vector2(spot.x, -spot.y) / Grid.SIZE) - TerrainFacts.LAND_UNDER

static func room_ground(ctx: Dictionary, other: String, spot: Vector3) -> float:
	var known: Dictionary = ctx["near"]
	var layout: MapLayout = ctx["layout"]
	if not known.has(other):
		var placed: Transform3D = RectIndex.room_transform(layout, other, MapLayout.WORLD, Vector3i.ZERO)
		known[other] = {"place": placed * Transform3D(RoomGroundFrame.ground_basis(ReliefScale.of(layout, other)), Vector3.ZERO)}
	var facts: Dictionary = known[other]
	if facts.has("none"):
		return NAN
	var place: Transform3D = facts["place"]
	var local: Vector3 = place.affine_inverse() * spot
	var q := Vector2(local.x, local.z)
	if absf(q.x) > 8.001 or absf(q.y) > 8.001:
		return NAN
	if not facts.has("relief"):
		facts.merge(room_facts(ctx, other, place))
		if facts.has("none"):
			return NAN
	if bool(facts["land_any"]) and cut_by(facts, q) == BY_LAND:
		return NAN
	var relief: PackedFloat32Array = facts["relief"]
	var height: float = 0.0 if relief.is_empty() else drawn(relief, facts["edge"], facts["heights"], q)
	return (place * Vector3(q.x, height, q.y)).y

static func room_facts(ctx: Dictionary, other: String, place: Transform3D) -> Dictionary:
	var catalogue: MapCatalogue = ctx["catalogue"]
	var overlay: MapOverlay = ctx["overlay"]
	var layout: MapLayout = ctx["layout"]
	if not catalogue.drawn(other) or layout.deathtrap(other) or bridge(catalogue, overlay, other):
		return {"none": true}
	if layout.frame_of(other) != ctx["frame"] and layout.storey_of(other) != 0:
		return {"none": true}
	var realised: bool = layout.realised(other)
	var indoors: bool = BakedRooms.indoor(catalogue, other)
	var relief: PackedFloat32Array = PackedFloat32Array() if realised else TerrainFacts.relief_of(catalogue, other, not indoors)
	var edge: PackedFloat32Array = PackedFloat32Array() if realised or indoors else TerrainFacts.land_edge(catalogue, other)
	if relief.is_empty() and not edge.is_empty():
		relief = TerrainFacts.flat_relief(catalogue, other)
	var spans: Array = [[], [], [], []]
	var land_any: bool = false
	if RoomFacts.land_cell(layout, other) and layout.frame_of(other) == MapLayout.WORLD:
		spans = GroundEdges.land_spans(catalogue, other, GroundEdges.ground_type(catalogue, other),
			GroundEdges.lies_open(catalogue, overlay, other), overlay)
		for side: int in range(4):
			land_any = land_any or not (spans[side] as Array).is_empty()
	return {"map": Vector2(place.origin.x, place.origin.z), "relief": relief, "edge": edge, "heights": {},
		"spans": spans, "land_any": land_any, "cliff": [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]}

static func bridge(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	for prop: String in overlay.room_props(catalogue, id):
		if str(RoomProps.kinds().get(RoomProps.kind_of(prop), {}).get("place", "")) == "span":
			return true
	return not BakedRooms.record(catalogue, id, "waterfront_deck").is_empty()

static func world_y(ctx: Dictionary, q: Vector2, height: float) -> float:
	return ((ctx["place"] as Transform3D) * Vector3(q.x, height, q.y)).y

static func local_y(ctx: Dictionary, q: Vector2, y: float) -> float:
	var place: Transform3D = ctx["place"]
	var base: float = (place * Vector3(q.x, 0.0, q.y)).y
	var per: float = (place.basis * Vector3.UP).y
	return (y - base) / per if absf(per) > 0.0001 else 0.0


static func skirt_mesh(ctx: Dictionary, samples: Array[Dictionary]) -> SkirtMesh:
	var total: int = samples.size()
	var over: Array[bool] = []
	var usable: Array[bool] = []
	for sample: Dictionary in samples:
		var ok: bool = not bool(sample["skip"]) and not is_nan(float(sample.get("across", NAN)))
		usable.append(ok)
		over.append(ok and world_y(ctx, sample["q"], float(sample["top"])) - float(sample["across"]) > EPSILON)
	if not over.has(true):
		return null
	var kept: Array[bool] = []
	for k: int in range(total):
		kept.append(usable[k] and (over[k] or over[(k + 1) % total] or over[(k + total - 1) % total]))
	var columns: Dictionary = {}
	for k: int in range(total):
		if not kept[k]:
			continue
		var sample: Dictionary = samples[k]
		var q: Vector2 = sample["q"]
		var top: float = float(sample["top"])
		var lowest: float = minf(world_y(ctx, q, top), float(sample["across"])) - FOOT
		columns[k] = [q, top, minf(local_y(ctx, q, lowest), top - FOOT)]
	simplify(samples, kept, columns, total)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var boxes: Array[AABB] = []
	var tint: Color = ctx["tint"]
	var firsts: Dictionary = {}
	var keys: Array = columns.keys()
	keys.sort()
	for k: int in keys:
		var column: Array = columns[k]
		var q: Vector2 = column[0]
		var top: float = column[1]
		var foot: float = column[2]
		var normal: Vector3 = column_normal(columns, keys, k, total)
		firsts[k] = vertices.size()
		for depth: float in column_depths(top - foot):
			vertices.append(Vector3(q.x, top - depth, q.y))
			normals.append(normal)
			colours.append(depth_colour(tint, depth))
	for n: int in range(keys.size()):
		var k: int = keys[n]
		var next: int = keys[(n + 1) % keys.size()]
		if keys.size() < 2 or (next - k + total) % total != gap_of(samples, kept, k, next, total):
			continue
		if not (over[k] or over[next] or over_between(over, k, next, total)):
			continue
		var a: Array = columns[k]
		var b: Array = columns[next]
		var rows_a: int = column_depths(float(a[1]) - float(a[2])).size()
		var rows_b: int = column_depths(float(b[1]) - float(b[2])).size()
		var rows: int = maxi(rows_a, rows_b)
		for row: int in range(rows - 1):
			var a0: int = firsts[k] + mini(row, rows_a - 1)
			var a1: int = firsts[k] + mini(row + 1, rows_a - 1)
			var b0: int = firsts[next] + mini(row, rows_b - 1)
			var b1: int = firsts[next] + mini(row + 1, rows_b - 1)
			var outward: Vector3 = normals[a0] + normals[b0]
			add_triangle(vertices, indices, a0, b0, b1, outward)
			add_triangle(vertices, indices, a0, b1, a1, outward)
		var box := AABB(vertices[firsts[k]], Vector3.ZERO)
		for index: int in [firsts[k] + rows_a - 1, firsts[next], firsts[next] + rows_b - 1]:
			box = box.expand(vertices[index])
		boxes.append(box)
	if indices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := SkirtMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.boxes.assign(boxes)
	return mesh

static func simplify(samples: Array[Dictionary], kept: Array[bool], columns: Dictionary, total: int) -> void:
	for k: int in range(total):
		if not columns.has(k):
			continue
		var before: int = (k + total - 1) % total
		var after: int = (k + 1) % total
		if not (columns.has(before) and columns.has(after)):
			continue
		var here: Dictionary = samples[k]
		if int(here["cut"]) != DRAWN or (here["sides"] as Array).size() != 1 or int(samples[before]["cut"]) != DRAWN \
				or int(samples[after]["cut"]) != DRAWN:
			continue
		var q: Vector2 = here["q"]
		if absf(q.x - roundf(q.x)) < 0.01 and absf(q.y - roundf(q.y)) < 0.01:
			continue
		var a: Array = columns[before]
		var b: Array = columns[after]
		var c: Array = columns[k]
		if absf(float(c[1]) - (float(a[1]) + float(b[1])) * 0.5) > 0.01 or absf(float(c[2]) - (float(a[2]) + float(b[2])) * 0.5) > 0.05:
			continue
		columns.erase(k)
		kept[k] = false
		samples[k]["dropped"] = true

static func gap_of(samples: Array[Dictionary], kept: Array[bool], k: int, next: int, total: int) -> int:
	var n: int = 1
	var at: int = (k + 1) % total
	while at != next and bool(samples[at].get("dropped", false)):
		n += 1
		at = (at + 1) % total
	return n

static func over_between(over: Array[bool], k: int, next: int, total: int) -> bool:
	var at: int = (k + 1) % total
	while at != next:
		if over[at]:
			return true
		at = (at + 1) % total
	return false

static func column_depths(depth: float) -> Array[float]:
	var depths: Array[float] = [0.0]
	if depth > TINT_DEPTH * 1.6:
		depths.append(TINT_DEPTH)
	if depth > ROCK_DEPTH * 1.3:
		depths.append(ROCK_DEPTH)
	depths.append(depth)
	return depths

static func depth_colour(tint: Color, depth: float) -> Color:
	if depth <= TINT_DEPTH:
		return tint.lerp(EARTH, depth / TINT_DEPTH)
	return EARTH.lerp(ROCK, clampf((depth - TINT_DEPTH) / (ROCK_DEPTH - TINT_DEPTH), 0.0, 1.0))

static func column_normal(columns: Dictionary, keys: Array, k: int, total: int) -> Vector3:
	var at: int = keys.find(k)
	var here: Vector2 = (columns[k] as Array)[0]
	var before: Vector2 = (columns[keys[(at + keys.size() - 1) % keys.size()]] as Array)[0]
	var after: Vector2 = (columns[keys[(at + 1) % keys.size()]] as Array)[0]
	var along: Vector2 = after - before
	if along.length_squared() < 0.0001:
		along = Vector2(-here.y, here.x)
	var out := Vector2(along.y, -along.x).normalized()
	if out.dot(here) < 0.0:
		out = -out
	return Vector3(out.x, 0.0, out.y)

static func add_triangle(vertices: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int, outward: Vector3) -> void:
	var area: Vector3 = (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
	if area.length_squared() < 0.0000001:
		return
	if area.dot(outward) > 0.0:
		indices.append_array(PackedInt32Array([a, c, b]))
	else:
		indices.append_array(PackedInt32Array([a, b, c]))
