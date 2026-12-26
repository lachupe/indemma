class_name RoomHedges
extends RefCounted

const HEDGE_REACH: float = 2.6
const HEDGE_WANDER: float = 1.2
const HEDGE_STRAIGHT_ENDS: float = 2.0
const HEDGE_LINE: float = 0.8
const HEDGE_SHRUBS: int = 12
const HEDGE_FEET: int = 3
const HEDGE_OVERLAP: float = 0.8
const HEDGE_ACROSS_STEP: float = 0.3
const HEDGE_TALLEST: float = 2.6
const HEDGE_WET: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

static func hedge_run(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3, side_lift: float) -> void:
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var key: String = view.edge_key(side) + ":hedge"
	if view.segment != Transform3D.IDENTITY:
		key += ":%d:%d" % [roundi(view.segment.origin.x * 8.0), roundi(view.segment.origin.z * 8.0)]
	var lean: float = hedge_lean(view, side, across_axis)
	var body: Array[String] = NatureKit.HEDGE_WOOD if hedge_wooded(view, side) else NatureKit.HEDGE_BODY
	var places: Array[float] = hedge_places(key)
	var plans: Array[Dictionary] = []
	var last: String = ""
	for step: int in range(places.size()):
		var along: float = places[step]
		var gap: float = 0.0
		if step > 0:
			gap = along - places[step - 1]
		if step + 1 < places.size():
			gap = maxf(gap, places[step + 1] - along)
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var spot: Vector2 = RoomBands.map_point(view, plane + axis * along)
		var height: float = hedge_height(hedge_noise(spot * 0.1 + Vector2(-41.7, 23.9)), rng)
		var roll: float = rng.randf()
		if roll < 0.15:
			height = minf(height * rng.randf_range(1.25, 1.4), HEDGE_TALLEST)
		elif roll < 0.3:
			height = maxf(height * rng.randf_range(0.68, 0.8), 0.5)
		var pool: Array[String] = NatureKit.HEDGE_SCRUB if height < 1.0 else NatureKit.HEDGE_TALL if height > 1.9 else body
		var piece: String = MapRoomView.pick_varied(rng, pool, last)
		last = piece
		var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
		var native: Vector3 = mesh.get_aabb().size if mesh != null else Vector3.ONE
		var width: float = clampf(maxf(height * native.x / maxf(native.y, 0.01) * rng.randf_range(0.9, 1.12),
			gap + HEDGE_OVERLAP), 1.5, 3.4)
		var depth: float = width * clampf(native.z / maxf(native.x, 0.01) * rng.randf_range(0.9, 1.1), 0.45, 0.8)
		var taper: float = smoothstep(HEDGE_STRAIGHT_ENDS, HEDGE_STRAIGHT_ENDS + 2.0, Grid.SIZE * 0.5 - absf(along))
		var wander: float = clampf((hedge_noise(spot * 0.11) * 0.75 + hedge_noise(spot * 0.29 + Vector2(17.3, 5.1)) * 0.25) * 2.2,
			-1.0, 1.0)
		var line: float = (RoomBands.line_wander(spot) * 2.0 - 1.0) * HEDGE_LINE
		var across: float = line + wander * HEDGE_WANDER * taper + rng.randf_range(-0.08, 0.08)
		if lean != 0.0:
			across = lean * (0.3 + absf(across))
		var shade: int = hedge_shade(spot, rng)
		var turn: Vector3 = hedge_turn(side, rng, 0.03 if height < 1.0 else 0.06)
		var turned: AABB = Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3(width, height, depth) / native), Vector3.ZERO) \
			* (mesh.get_aabb() if mesh != null else AABB())
		var room: float = maxf(HEDGE_REACH - maxf(turned.end.dot(across_axis), -turned.position.dot(across_axis)), 0.0)
		plans.append({"piece": piece, "along": along, "across": clampf(across, -room, room), "room": room,
			"size": Vector3(width, height, depth), "turn": turn, "shade": shade})
	for step: int in range(1, plans.size()):
		var before: Dictionary = plans[step - 1]
		var plan: Dictionary = plans[step]
		var limit: float = HEDGE_ACROSS_STEP * minf((plan["size"] as Vector3).z, (before["size"] as Vector3).z)
		plan["across"] = clampf(clampf(float(plan["across"]), float(before["across"]) - limit, float(before["across"]) + limit),
			-float(plan["room"]), float(plan["room"]))
	var drawn: Array[Dictionary] = []
	var feet: int = 0
	for step: int in range(plans.size()):
		var plan: Dictionary = plans[step]
		var along: float = plan["along"]
		var shrub: Dictionary = place_hedge_piece(view, batch, side, plan["piece"], plan["size"], plan["turn"], along,
			plan["across"], plan["shade"], side_lift)
		if shrub.is_empty():
			continue
		drawn.append(shrub)
		var foot_rng := RandomNumberGenerator.new()
		foot_rng.seed = (key + ":" + str(step) + ":foot").hash()
		if foot_rng.randf() < 0.3 and feet < HEDGE_FEET:
			var towards: float = lean if lean != 0.0 else (1.0 if foot_rng.randf() < 0.5 else -1.0)
			if dress_hedge_foot(view, batch, side, foot_rng, along + foot_rng.randf_range(-0.8, 0.8),
					float(shrub["across"]) + towards * (float(shrub["depth"]) * 0.5 + foot_rng.randf_range(0.2, 0.6)), side_lift):
				feet += 1
	build_hedge_tree(view, batch, side, key, drawn, side_lift)

static func place_hedge_piece(view: MapRoomView, batch: BarrierBatch, side: int, piece: String, size: Vector3, turn: Vector3, along: float, across: float,
		shade: int, side_lift: float) -> Dictionary:
	var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
	if mesh == null:
		return {}
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var on_line: Vector3 = normal * Grid.SIZE * 0.5 + axis * along
	var slope: Vector3 = RoomGroundFrame.ground_slope(view, on_line, tangent, normal)
	if slope.length() > RoomBands.STEEP_BANK:
		return {}
	var sloped: bool = slope.length() > RoomBands.SLOPED_BANK
	var tipped: float = (absf(turn.z) * size.x + absf(turn.x) * size.z) * 0.5
	var tall: float = size.y / 0.8 if sloped else (size.y + tipped) / 0.9
	var bounds: AABB = mesh.get_aabb()
	var shape := Basis.from_euler(turn) * Basis.from_scale(Vector3(size.x / maxf(bounds.size.x, 0.01),
		tall / maxf(bounds.size.y, 0.01), size.z / maxf(bounds.size.z, 0.01)))
	var leaned: Basis = Basis(Quaternion(Vector3.UP, RoomBands.slope_up(slope, RoomBands.MAX_HEDGE_LEAN))) * shape if sloped else shape
	var turned: AABB = Transform3D(leaned, Vector3.ZERO) * bounds
	across = clampf(across, -HEDGE_REACH - turned.position.dot(across_axis), HEDGE_REACH - turned.end.dot(across_axis))
	var at: Vector3 = on_line + across_axis * across
	if not clear_for_hedge(view, Transform3D(leaned, at) * bounds):
		return {}
	var node := Node3D.new()
	node.transform = Transform3D(shape, at)
	if sloped:
		Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, size.x * 0.5, tangent, normal, RoomBands.MAX_HEDGE_LEAN, true),
			-tall * 0.2 - side_lift, view, batch.holder)
	else:
		Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, size.x * 0.5, tangent, normal, true), -tall * 0.1 - tipped - side_lift, view, batch.holder)
	lay(batch, node, mesh, hedge_material(view, mesh, BATCH_SHADE), hedge_colour(shade), HEDGEROW)
	return {"along": along, "across": across, "height": size.y, "depth": size.z}

static func build_hedge_tree(view: MapRoomView, batch: BarrierBatch, side: int, key: String, drawn: Array[Dictionary], side_lift: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":tree").hash()
	var wooded: bool = hedge_wooded(view, side)
	if rng.randf() >= (0.2 if wooded else 0.3):
		return
	var target: float = rng.randf_range(-5.0, 5.0)
	var host: Dictionary = {}
	for shrub: Dictionary in drawn:
		var along: float = shrub["along"]
		if absf(along) <= Grid.SIZE * 0.5 - 3.0 and (host.is_empty() or absf(along - target) < absf(float(host["along"]) - target)):
			host = shrub
	var looks: Dictionary = NatureKit.trial_looks()
	var pool: Array[String] = NatureKit.HEDGE_FIRS if wooded and looks.is_empty() else NatureKit.trial_swap_pool(looks, NatureKit.HEDGE_TREES)
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if host.is_empty() or mesh == null:
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var bounds: AABB = mesh.get_aabb()
	var shape := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * TreeHeights.draw("hedge_tree", rng)
		/ maxf(bounds.size.y, 0.01))
	var turned: AABB = Transform3D(shape, Vector3.ZERO) * bounds
	var across: float = clampf(float(host["across"]), -HEDGE_REACH - turned.position.dot(across_axis),
		HEDGE_REACH - turned.end.dot(across_axis))
	var at: Vector3 = normal * Grid.SIZE * 0.5 + axis * float(host["along"]) + across_axis * across
	if not clear_for_hedge(view, Transform3D(shape, at) * bounds):
		return
	at.y += RoomGroundFrame.lowest_ground(view, at, 0.3, tangent, normal, true) - side_lift - 0.1
	var shade: int = rng.randi_range(0, NatureKit.HEDGE_SHADES.size() - 1)
	add_hedge_tree(view, batch, mesh, Transform3D(shape, at), NatureKit.is_kit_tree(piece), shade)

static func add_hedge_tree(view: MapRoomView, batch: BarrierBatch, mesh: Mesh, pose: Transform3D, kit: bool, shade: int) -> void:
	if mesh.has_meta(Palette.CANOPY_CUTOUT):
		var tree: Mesh = TerrainDressing.canopy_mesh(RoomTone.of_view(view), mesh, false)
		batch.add(tree, pose, null, Color.WHITE, 0.0, HEDGEROW_TREE, false, false, BarrierBatch.SHADOW_TREE)
		return
	batch.add(mesh, pose, view.kit_material(mesh) if kit else hedge_material(view, mesh, BATCH_SHADE),
		Color.WHITE if kit else hedge_colour(shade), 0.0, HEDGEROW_TREE, false, false, BarrierBatch.SHADOW_TREE)

static func dress_hedge_foot(view: MapRoomView, batch: BarrierBatch, side: int, rng: RandomNumberGenerator, along: float, across: float,
		side_lift: float) -> bool:
	var pebble: bool = rng.randf() < 0.3
	var pool: Array[String] = NatureKit.present(NatureKit.FOOT_STONES) if pebble else NatureKit.FOOT_TUFTS
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null or absf(along) < ActiveArea.WAY_HALF + 0.5:
		return false
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var size: Vector3 = Vector3.ONE * (rng.randf_range(0.2, 0.4) / NatureKit.height_of(piece) if pebble
		else rng.randf_range(0.7, 1.1) / NatureKit.width_of(piece))
	var reach: float = NatureKit.width_of(piece) * size.x * 0.5
	var at: Vector3 = normal * Grid.SIZE * 0.5 + axis * along + across_axis * clampf(across, reach - HEDGE_REACH, HEDGE_REACH - reach)
	var slope: Vector3 = RoomGroundFrame.ground_slope(view, at, tangent, normal)
	if slope.length() > RoomBands.STEEP_BANK or not clear_for_hedge(view, AABB(at - Vector3(reach, 0.0, reach), Vector3(reach, 0.25, reach) * 2.0)):
		return false
	var node := Node3D.new()
	node.scale = size
	node.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
	node.position = at
	var bedded: float = size.y * NatureKit.height_of(piece) * 0.3 if pebble else 0.0
	if slope.length() > RoomBands.SLOPED_BANK:
		Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, normal, RoomBands.MAX_BANK_LEAN if pebble else RoomBands.MAX_HEDGE_LEAN, true),
			-side_lift - bedded, view, batch.holder)
	else:
		Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, normal, true), -side_lift - bedded, view, batch.holder)
	if pebble:
		lay(batch, node, mesh, view.shaded_material(mesh, RoomBorders.WHITE_SHADE), view.SHADES[rng.randi() % view.SHADES.size()], FOOT)
	else:
		lay(batch, node, mesh, view.kit_material(mesh), Color.WHITE, FOOT)
	return true

static func clear_for_hedge(view: MapRoomView, box: AABB) -> bool:
	var placed: AABB = view.segment * box
	var flat := Rect2(placed.position.x, placed.position.z, placed.size.x, placed.size.z)
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if not anchor.is_empty() and WayShape.stairwell_rect(direction, anchor).grow(0.1).intersects(flat):
			return false
	for rect: Rect2 in view.kept_clear:
		if rect.grow(0.1).intersects(flat):
			return false
	return true

static func hedge_lean(view: MapRoomView, side: int, across_axis: Vector3) -> float:
	var into: float = -view.normals[side].dot(across_axis)
	if view.terrain in HEDGE_WET:
		return -into
	var water: Variant = view.floor_inputs.get("water_edges")
	if water is Vector4 and (water as Vector4)[side] > 0.5:
		return into
	if view.segment == Transform3D.IDENTITY and view.shell_facts != null and bool(view.shell_facts.sides[side][ShellFacts.NOBODY]):
		return into
	return 0.0

static func hedge_wooded(view: MapRoomView, side: int) -> bool:
	if not view.terrain in ["FOREST", "BRUSH"]:
		return false
	if view.ground_across.size() < 9:
		return true
	var cell: Color = view.ground_across[[3, 1, 5, 7][side]]
	return cell.a < 0.5 or int(cell.a + 0.5) - 1 == int(GroundKinds.TYPES["FOREST"])

static func hedge_places(key: String) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":pitch").hash()
	var gaps: Array[float] = []
	var total: float = 0.0
	while total < Grid.SIZE:
		var gap: float = rng.randf_range(1.4, 2.4)
		gaps.append(gap)
		total += gap
	if gaps.size() > 1 and Grid.SIZE / (total - gaps[gaps.size() - 1]) - 1.0 < 1.0 - Grid.SIZE / total:
		total -= gaps[gaps.size() - 1]
		gaps.resize(gaps.size() - 1)
	while gaps.size() > HEDGE_SHRUBS - 1:
		var shortest: int = 0
		for i: int in range(1, gaps.size() - 1):
			if gaps[i] + gaps[i + 1] < gaps[shortest] + gaps[shortest + 1]:
				shortest = i
		gaps[shortest] += gaps[shortest + 1]
		gaps.remove_at(shortest + 1)
	var places: Array[float] = [-Grid.SIZE * 0.5]
	var at: float = 0.0
	for gap: float in gaps:
		at += gap
		places.append(-Grid.SIZE * 0.5 + at * Grid.SIZE / total)
	places[places.size() - 1] = Grid.SIZE * 0.5
	return places

static func hedge_height(n: float, rng: RandomNumberGenerator) -> float:
	var own: float = rng.randf()
	if n < -0.44:
		return lerpf(0.5, 0.9, clampf(inverse_lerp(-0.85, -0.44, n) * 0.6 + own * 0.4, 0.0, 1.0))
	if n < -0.36:
		return lerpf(0.9, 1.3, inverse_lerp(-0.44, -0.36, n))
	if n <= 0.36:
		return lerpf(1.3, 1.8, inverse_lerp(-0.36, 0.36, n) * 0.5 + own * 0.5)
	if n <= 0.44:
		return lerpf(1.8, 2.0, inverse_lerp(0.36, 0.44, n))
	return lerpf(2.0, 2.6, clampf(inverse_lerp(0.44, 0.85, n) * 0.6 + own * 0.4, 0.0, 1.0))

static func hedge_shade(spot: Vector2, rng: RandomNumberGenerator) -> int:
	var stretch: float = (clampf(hedge_noise(spot * 0.17 + Vector2(9.1, -63.2)) * 1.6, -1.0, 1.0) + 1.0) * 0.5
	var count: int = NatureKit.HEDGE_SHADES.size()
	return clampi(floori(stretch * count + rng.randf_range(-0.8, 0.8)), 0, count - 1)

static func hedge_turn(side: int, rng: RandomNumberGenerator, tip: float) -> Vector3:
	var yaw: float = (0.0 if side % 2 == 1 else PI * 0.5) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.15, 0.15)
	return Vector3(rng.randf_range(-tip, tip), yaw, rng.randf_range(-tip, tip))

static func hedge_noise(p: Vector2) -> float:
	var x: int = floori(p.x)
	var y: int = floori(p.y)
	var f := Vector2(p.x - x, p.y - y)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var near: float = lerpf(ValueHash.lattice24(x, y), ValueHash.lattice24(x + 1, y), f.x)
	var far: float = lerpf(ValueHash.lattice24(x, y + 1), ValueHash.lattice24(x + 1, y + 1), f.x)
	return lerpf(near, far, f.y) * 2.0 - 1.0


static func hedge_material(view: MapRoomView, mesh: Mesh, shade: int) -> ShaderMaterial:
	var step: int = clampi(shade, 0, NatureKit.HEDGE_SHADES.size() - 1)
	if not _hedge_shaded.has(mesh):
		_hedge_shaded[mesh] = {}
	var known: Dictionary = _hedge_shaded[mesh]
	var tint: Color = RegionTint.of(view.region)
	var key := Vector4i(view.kit_tint.to_rgba32(), roundi(view.kit_saturation * 1000.0), step, tint.to_rgba32())
	if not known.has(key):
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(mesh.get_surface_count()):
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name.begins_with("leafs"):
				source = candidate
				break
		known[key] = Palette.shade(source, PlantColours.lean(source, view.kit_tint, tint) * NatureKit.HEDGE_SHADES[step], view.kit_saturation)
	return known[key]

static var _hedge_shaded: Dictionary[Mesh, Dictionary] = {}

const BATCH_SHADE: int = RoomBorders.GROWTH_SHADE
const HEDGEROW: String = "hedgerow"
const HEDGEROW_TREE: String = "hedgerow_tree"
const FOOT: String = "foot"

static func hedge_colour(shade: int) -> Color:
	var own: Color = NatureKit.HEDGE_SHADES[clampi(shade, 0, NatureKit.HEDGE_SHADES.size() - 1)]
	var mid: Color = NatureKit.HEDGE_SHADES[BATCH_SHADE]
	return Color(own.r / mid.r, own.g / mid.g, own.b / mid.b)

static func lay(batch: BarrierBatch, node: Node3D, mesh: Mesh, material: ShaderMaterial, colour: Color, accent: String) -> void:
	var placed: Dictionary = node.get_meta(Placement.META, {})
	batch.add(mesh, node.transform, material, colour, float(placed.get("lift", 0.0)), accent)
	node.free()
