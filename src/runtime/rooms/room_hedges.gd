class_name RoomHedges
extends RefCounted
## The hedgerow along a closed side of open country, moved out of RoomBands (the architecture plan's phase 3): its run
## of shrubs (hedge_run()), a piece of it, the tree standing out of it and what lies at its foot, and the helpers
## the band shares with it: the field it wanders by (hedge_noise()), its shades, its turn and its materials. Each
## function takes the room it builds in as `view`, as RoomBands does; the slope constants and slope_up() stay RoomBands's.

## How far a hedgerow reaches from the edge into either of its rooms, at most: short, by a margin, of where a way up or
## down stands clear of a side (RoomWays.WALL_NATURAL).
const HEDGE_REACH: float = 2.6
## How far a hedgerow's line wanders either way of the edge, and how near the ends of a side it keeps to the edge, where
## the runs of the sides meeting at a corner join.
const HEDGE_WANDER: float = 1.2
const HEDGE_STRAIGHT_ENDS: float = 2.0
## How far either way of the edge the line a hedgerow wanders round runs (RoomBands.line_wander()), the same along a run
## of sides, so that it does not keep to the cell's edge.
const HEDGE_LINE: float = 0.8
## The most shrubs a side's hedgerow holds and the most tufts and stones at its foot: each is a draw of its own.
const HEDGE_SHRUBS: int = 12
const HEDGE_FEET: int = 3
## How far neighbouring shrubs of a hedgerow run into each other along the edge, at least, each into the other's bounds;
## and how far apart across it the middles of two neighbours may stand, as a share of the narrower one's depth: the line
## wanders as one band, not as a zigzag of pieces standing clear of each other with the ground between them.
const HEDGE_OVERLAP: float = 0.8
const HEDGE_ACROSS_STEP: float = 0.3
## The tallest a hedgerow stands: from the map's camera a taller hedge hides the ground behind it.
const HEDGE_TALLEST: float = 2.6
## The waters: a hedge along the edge of one stands on the land beside it.
const HEDGE_WET: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

## A hedgerow along a closed side of open country (build_natural_boundary()): masses of growth of several kinds and shades
## (NatureKit.HEDGE_BODY and the rest) in a line that wanders either way of the edge, stretches of low scrub and
## stretches standing tall, a tree standing up out of it now and then, and a tuft or a stone at its foot. "our bushes
## separators need more variety - more structure, less strictly straight line. more height less height etc." It was nine
## leafy bushes two units apart just inside the edge, all about as high and all the field's own colour: a trimmed line
## along every cell. Then its stretches thinned into clumps and tufts with bare ground between them, from above and at
## eye level, where a leafy bush stood alone or neighbours stood clear of each other across the edge, and scrub tipped
## into the ground stood a hand high: a gap in a hedge reads as a way through, so now every piece is a mass that covers the
## ground under it (NatureKit.HEDGE_MASSES), each runs into its neighbours along the edge by HEDGE_OVERLAP and stands
## within HEDGE_ACROSS_STEP of the one before across it, and each stands its stretch's height over the ground.
##
## Laid out on the edge, not in the room. Every draw is seeded from the edge (edge_key()) and a shrub's place along it,
## the line wanders by a field of the map position (hedge_noise()), and a shrub stands off the edge along the map's own x
## or z whichever room builds it: the two rooms sharing the side build one hedge at the same places, so the window may
## show either copy (MapWindow.update_owners()) without the hedge moving. The line keeps to the edge near the side's
## ends, where the runs of the sides meeting at a corner join; it leans onto the land where the other side is water, and
## into the room where nobody is across. Nothing reaches further than HEDGE_REACH either way, and nothing stands on a way
## up or down or on the footprint of a space standing in the room. On a slope the shrubs lean with the ground and are
## bedded in, and a slope past STEEP_BANK grows none, as FIX.20 had the old run: low scrub marks it (lay_steep_mark(), laid by
## RoomBorders.lay_plan()). Its pieces go into `batch` (BarrierBatch, under the side's frame or in the edge's node): one MultiMesh a
## mesh and material, a piece's shade in its instance colour (hedge_colour()), not a node a piece.
static func hedge_run(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3, side_lift: float) -> void:
	# The edge's own frame, the same whichever of its two rooms builds it: along the map's x for a north or south side,
	# its z for a west or east one, and across it the other.
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var key: String = view.edge_key(side) + ":hedge"
	# Each cell's piece of a long side its own (build_segments()): the side's key is the whole side's.
	if view.segment != Transform3D.IDENTITY:
		key += ":%d:%d" % [roundi(view.segment.origin.x * 8.0), roundi(view.segment.origin.z * 8.0)]
	var lean: float = hedge_lean(view, side, across_axis)
	var body: Array[String] = NatureKit.HEDGE_WOOD if hedge_wooded(view, side) else NatureKit.HEDGE_BODY
	var places: Array[float] = hedge_places(key)
	# Each shrub planned first, from the edge alone, so that each can then be held to the one before it: the same in both
	# rooms whether or not either leaves one out (clear_for_hedge()).
	var plans: Array[Dictionary] = []
	var last: String = ""
	for step: int in range(places.size()):
		var along: float = places[step]
		# The wider of the pitches either side of it.
		var gap: float = 0.0
		if step > 0:
			gap = along - places[step - 1]
		if step + 1 < places.size():
			gap = maxf(gap, places[step + 1] - along)
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var spot: Vector2 = RoomBands.map_point(view, plane + axis * along)
		# How high this stretch stands, from a field slow along the map: scrub, hedge or tall. Now and then one stands up out
		# of its stretch and now and then one is low, never lower than scrub nor taller than HEDGE_TALLEST.
		var height: float = hedge_height(hedge_noise(spot * 0.1 + Vector2(-41.7, 23.9)), rng)
		var roll: float = rng.randf()
		if roll < 0.15:
			height = minf(height * rng.randf_range(1.25, 1.4), HEDGE_TALLEST)
		elif roll < 0.3:
			height = maxf(height * rng.randf_range(0.68, 0.8), 0.5)
		var pool: Array[String] = NatureKit.HEDGE_SCRUB if height < 1.0 else NatureKit.HEDGE_TALL if height > 1.9 else body
		var piece: String = MapRoomView.pick_varied(rng, pool, last)
		last = piece
		var mesh: Mesh = NatureKit.hedge_mesh(piece)
		var native: Vector3 = mesh.get_aabb().size if mesh != null else Vector3.ONE
		# About as long as its own shape is at this height, and long enough to run HEDGE_OVERLAP into each neighbour; as
		# deep as its shape, a little either way.
		var width: float = clampf(maxf(height * native.x / maxf(native.y, 0.01) * rng.randf_range(0.9, 1.12),
			gap + HEDGE_OVERLAP), 1.5, 3.4)
		var depth: float = width * clampf(native.z / maxf(native.x, 0.01) * rng.randf_range(0.9, 1.1), 0.45, 0.8)
		# Off the edge by the field, less towards the side's ends, and a very little by the shrub's own draw.
		var taper: float = smoothstep(HEDGE_STRAIGHT_ENDS, HEDGE_STRAIGHT_ENDS + 2.0, Grid.SIZE * 0.5 - absf(along))
		var wander: float = clampf((hedge_noise(spot * 0.11) * 0.75 + hedge_noise(spot * 0.29 + Vector2(17.3, 5.1)) * 0.25) * 2.2,
			-1.0, 1.0)
		# And the line the band of a side follows (RoomBands.band_line()), the same at a cell's corner for the runs either
		# side of it: the hedgerow no longer comes back to the edge at every corner of a cell (TODO Y.2b).
		var line: float = (RoomBands.line_wander(spot) * 2.0 - 1.0) * HEDGE_LINE
		var across: float = line + wander * HEDGE_WANDER * taper + rng.randf_range(-0.08, 0.08)
		if lean != 0.0:
			across = lean * (0.3 + absf(across))
		var shade: int = hedge_shade(spot, rng)
		# Scrub hardly tipped, since a tipped piece is sunk by as much as it is tipped.
		var turn: Vector3 = hedge_turn(side, rng, 0.03 if height < 1.0 else 0.06)
		# How far across either way it may stand and reach no further than HEDGE_REACH, as it is turned.
		var turned: AABB = Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3(width, height, depth) / native), Vector3.ZERO) \
			* (mesh.get_aabb() if mesh != null else AABB())
		var room: float = maxf(HEDGE_REACH - maxf(turned.end.dot(across_axis), -turned.position.dot(across_axis)), 0.0)
		plans.append({"piece": piece, "along": along, "across": clampf(across, -room, room), "room": room,
			"size": Vector3(width, height, depth), "turn": turn, "shade": shade})
	# Neighbours overlap across the edge as well as along it.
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
		# Now and then a tuft of grass, a fern or a stone at its foot.
		var foot_rng := RandomNumberGenerator.new()
		foot_rng.seed = (key + ":" + str(step) + ":foot").hash()
		if foot_rng.randf() < 0.3 and feet < HEDGE_FEET:
			var towards: float = lean if lean != 0.0 else (1.0 if foot_rng.randf() < 0.5 else -1.0)
			if dress_hedge_foot(view, batch, side, foot_rng, along + foot_rng.randf_range(-0.8, 0.8),
					float(shrub["across"]) + towards * (float(shrub["depth"]) * 0.5 + foot_rng.randf_range(0.2, 0.6)), side_lift):
				feet += 1
	build_hedge_tree(view, batch, side, key, drawn, side_lift)

## One piece of a hedgerow (hedge_run()): `size` its width along the edge, the height it stands over the ground and
## its depth across the edge, in room units; turned by `turn` (hedge_turn()); standing on the ground `along` the side and
## `across` the edge, along the map's x or z. Drawn taller by as much as it is sunk into the ground, a little and as much
## again as it is tipped, so that it stands its height. Held within HEDGE_REACH of the edge either way as it is turned and
## leaned; left out on a slope past STEEP_BANK, and where it would stand on a way up or down or on a space's footprint
## (clear_for_hedge()). Into `batch` (hedge_run()). Where it stands ({"along", "across", "height", "depth"}), or nothing where it was
## left out.
static func place_hedge_piece(view: MapRoomView, batch: BarrierBatch, side: int, piece: String, size: Vector3, turn: Vector3, along: float, across: float,
		shade: int, side_lift: float) -> Dictionary:
	var mesh: Mesh = NatureKit.hedge_mesh(piece)
	if mesh == null:
		return {}
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var on_line: Vector3 = normal * Grid.SIZE * 0.5 + axis * along
	# How steep the ground is where it meets the edge, the same point for both rooms (FIX.20).
	var slope: Vector3 = RoomGroundFrame.ground_slope(view, on_line, tangent, normal)
	if slope.length() > RoomBands.STEEP_BANK:
		return {}
	var sloped: bool = slope.length() > RoomBands.SLOPED_BANK
	# Tipped along the edge (turn.z) an end sinks by half the width as far as it is tipped, across it (turn.x) a side by
	# half the depth.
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
		# Leaning with the ground and bedded in, as the old run's plants were (FIX.20).
		Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, size.x * 0.5, tangent, normal, RoomBands.MAX_HEDGE_LEAN, true),
			-tall * 0.2 - side_lift, view, batch.holder)
	else:
		# Its foot a little into the ground, and as much again as it is tipped, so that no round underside stands off it.
		Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, size.x * 0.5, tangent, normal, true), -tall * 0.1 - tipped - side_lift, view, batch.holder)
	lay(batch, node, mesh, hedge_material(view, mesh, BATCH_SHADE), hedge_colour(shade), HEDGEROW)
	return {"along": along, "across": across, "height": size.y, "depth": size.z}

## Now and then a tree standing up out of a hedgerow (hedge_run()), at most one a side and never within 3 of its
## ends: a broadleaf in open country (NatureKit.HEDGE_TREES), a small fir where both rooms are wooded (hedge_wooded()), 3.5
## to 4 tall, out of one of the shrubs `drawn`. Drawn whole in its leaves' colour, one mesh that fades with the side and
## stands on the ground: these trees' leaves start low enough that the hedge hides their trunks (drawn as a trunk and a
## crown of their own, the crown stood off the ground).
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
	# While the kit-trees trial is on, the kit's broadleaves in place of both (the kit has no fir; RoomBands.band_trees()).
	var looks: Dictionary = NatureKit.trial_looks()
	var pool: Array[String] = NatureKit.HEDGE_FIRS if wooded and looks.is_empty() else NatureKit.trial_swap_pool(looks, NatureKit.HEDGE_TREES)
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureKit.mesh(piece)
	if host.is_empty() or mesh == null:
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var bounds: AABB = mesh.get_aabb()
	var shape := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * rng.randf_range(3.5, 4.0)
		/ maxf(bounds.size.y, 0.01))
	var turned: AABB = Transform3D(shape, Vector3.ZERO) * bounds
	var across: float = clampf(float(host["across"]), -HEDGE_REACH - turned.position.dot(across_axis),
		HEDGE_REACH - turned.end.dot(across_axis))
	var at: Vector3 = normal * Grid.SIZE * 0.5 + axis * float(host["along"]) + across_axis * across
	if not clear_for_hedge(view, Transform3D(shape, at) * bounds):
		return
	# Upright on the lowest ground round its trunk, a little into it.
	at.y += RoomGroundFrame.lowest_ground(view, at, 0.3, tangent, normal, true) - side_lift - 0.1
	var shade: int = rng.randi_range(0, NatureKit.HEDGE_SHADES.size() - 1)
	# A kit tree in its own colours through the room's palette: no hedge hides its trunk in its leaves' colour.
	var kit: bool = NatureKit.is_kit_tree(piece)
	batch.add(mesh, Transform3D(shape, at), view.kit_material(mesh) if kit else hedge_material(view, mesh, BATCH_SHADE),
		Color.WHITE if kit else hedge_colour(shade), 0.0, HEDGEROW_TREE, false, false, BarrierBatch.SHADOW_TREE)

## A tuft of grass, a fern or a stone at a hedgerow's foot (hedge_run()), `along` the side and `across` the edge as
## its shrubs stand, so the same in both rooms' copies; never on a way (ActiveArea.WAY_HALF), on a slope past
## STEEP_BANK or on a way; on a slope, lying along it. Whether one was put down.
static func dress_hedge_foot(view: MapRoomView, batch: BarrierBatch, side: int, rng: RandomNumberGenerator, along: float, across: float,
		side_lift: float) -> bool:
	var pebble: bool = rng.randf() < 0.3
	var pool: Array[String] = NatureKit.present(NatureKit.FOOT_STONES) if pebble else NatureKit.FOOT_TUFTS
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureKit.mesh(piece)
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
	# A pebble bedded in the turf rather than set on it.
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

## Whether a piece of a side standing in `box`, in the side's frame, keeps off every way up or down and the footprint of
## every space standing in the room, as the room lays them out: what a way is measured against (tests/stairs_smoke.gd).
## This room's own: the room across builds its copy of the side without them. A way stands RoomWays.WALL_NATURAL in
## from a hedge, past HEDGE_REACH, so only one against the side itself, or a footprint there, could meet that copy; the
## map has none of either on 2026-09-30.
static func clear_for_hedge(view: MapRoomView, box: AABB) -> bool:
	var placed: AABB = view.segment * box
	var flat := Rect2(placed.position.x, placed.position.z, placed.size.x, placed.size.z)
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if not anchor.is_empty() and RoomLayout.stairwell_rect(direction, anchor).grow(0.1).intersects(flat):
			return false
	for rect: Rect2 in view.kept_clear:
		if rect.grow(0.1).intersects(flat):
			return false
	return true

## Which way along the map's `across_axis` a hedgerow's line leans off the edge, as a sign, or 0 for either way: onto the
## land where one of its rooms is water, as the ground's shader was told (MapTerrain.lay_floor(), water_edges), so both
## rooms find the same; and into this room where nobody stands across a whole side.
static func hedge_lean(view: MapRoomView, side: int, across_axis: Vector3) -> float:
	var into: float = -view.normals[side].dot(across_axis)
	if view.terrain in HEDGE_WET:
		return -into
	var ground := view.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	var shader: ShaderMaterial = (ground.material_override as ShaderMaterial) if ground != null else null
	var water: Variant = shader.get_shader_parameter("water_edges") if shader != null else null
	if water is Vector4 and (water as Vector4)[side] > 0.5:
		return into
	if view.segment == Transform3D.IDENTITY and side < view.sides_known.size() and (view.sides_known[side].get("beside", [view.id]) as Array).is_empty():
		return into
	return 0.0

## Whether a hedgerow stands between woods, forest or brush on both of its sides, as the grounds round this room say
## (ground_across, GroundEdges.cell_grounds(): none listed where every ground round is the room's own). Its tree is then
## a fir. Both rooms find the same.
static func hedge_wooded(view: MapRoomView, side: int) -> bool:
	if not view.terrain in ["FOREST", "BRUSH"]:
		return false
	if view.ground_across.size() < 9:
		return true
	var cell: Color = view.ground_across[[3, 1, 5, 7][side]]
	return cell.a < 0.5 or int(cell.a + 0.5) - 1 == int(GroundEdges.TYPES["FOREST"])

## Where a hedgerow's shrubs stand along a side, `key` its edge's: one at each end, and between them pitches of 1.4 to
## 2.4, all drawn in or out a little so that the last lands on the far end, and never more than HEDGE_SHRUBS of them.
static func hedge_places(key: String) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":pitch").hash()
	var gaps: Array[float] = []
	var total: float = 0.0
	while total < Grid.SIZE:
		var gap: float = rng.randf_range(1.4, 2.4)
		gaps.append(gap)
		total += gap
	# The last gap left out, or all of them drawn in, whichever changes them less.
	if gaps.size() > 1 and Grid.SIZE / (total - gaps[gaps.size() - 1]) - 1.0 < 1.0 - Grid.SIZE / total:
		total -= gaps[gaps.size() - 1]
		gaps.resize(gaps.size() - 1)
	# Too many: the shortest two neighbouring pitches become one.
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

## How high a hedgerow's shrub stands where the slow field reads `n` (-1 to 1): low scrub, 0.5 to 0.9, along about a fifth
## of the hedgerows; the hedge itself, 1.3 to 1.8, along three fifths; tall stretches, 2.0 to 2.6, along the last fifth,
## never more, since from the map's camera a taller hedge hides the ground behind it. Short steps between them, and each
## shrub a little over or under its stretch.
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

## Which of NatureKit.HEDGE_SHADES a hedgerow's shrub at `spot` on the map is drawn in: stretches of darker and of warmer
## growth, and a shrub now and then off its stretch's shade.
static func hedge_shade(spot: Vector2, rng: RandomNumberGenerator) -> int:
	var stretch: float = (clampf(hedge_noise(spot * 0.17 + Vector2(9.1, -63.2)) * 1.6, -1.0, 1.0) + 1.0) * 0.5
	var count: int = NatureKit.HEDGE_SHADES.size()
	return clampi(floori(stretch * count + rng.randf_range(-0.8, 0.8)), 0, count - 1)

## How a hedgerow's piece is turned, as Euler angles: its long side along the edge, either way round and a little off
## it, and tipped by up to `tip` either way, so that no two masses stand alike. Not further off the edge: a mass three
## long turned by a third of a radian swung its ends half a unit across, clear of its neighbours.
static func hedge_turn(side: int, rng: RandomNumberGenerator, tip: float) -> Vector3:
	var yaw: float = (0.0 if side % 2 == 1 else PI * 0.5) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.15, 0.15)
	return Vector3(rng.randf_range(-tip, tip), yaw, rng.randf_range(-tip, tip))

## Smooth value noise over the map, -1 to 1, on a hash of whole numbers: the same on every machine and as fine far from
## the origin as near it. What a hedgerow wanders, rises and changes colour by.
static func hedge_noise(p: Vector2) -> float:
	var x: int = floori(p.x)
	var y: int = floori(p.y)
	var f := Vector2(p.x - x, p.y - y)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var near: float = lerpf(ValueHash.lattice24(x, y), ValueHash.lattice24(x + 1, y), f.x)
	var far: float = lerpf(ValueHash.lattice24(x, y + 1), ValueHash.lattice24(x + 1, y + 1), f.x)
	return lerpf(near, far, f.y) * 2.0 - 1.0


## A hedgerow's piece in this room's colours at one of NatureKit.HEDGE_SHADES, in its leaves' material where it has one
## (a tree drawn whole), remembered as shaded_material() remembers its own: Palette shares the material between rooms
## asking for the same.
static func hedge_material(view: MapRoomView, mesh: Mesh, shade: int) -> ShaderMaterial:
	var step: int = clampi(shade, 0, NatureKit.HEDGE_SHADES.size() - 1)
	if not _hedge_shaded.has(mesh):
		_hedge_shaded[mesh] = {}
	var known: Dictionary = _hedge_shaded[mesh]
	var key := Vector3i(view.kit_tint.to_rgba32(), roundi(view.kit_saturation * 1000.0), step)
	if not known.has(key):
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(mesh.get_surface_count()):
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name.begins_with("leafs"):
				source = candidate
				break
		known[key] = Palette.shade(source, view.kit_tint * NatureKit.HEDGE_SHADES[step], view.kit_saturation)
	return known[key]

static var _hedge_shaded: Dictionary[Mesh, Dictionary] = {}

## The shade a batched piece's material is made at (BarrierBatch, hedge_run()); the piece's own shade goes in its colour
## (hedge_colour()), as a growth barrier's (RoomBorders.GROWTH_SHADE).
const BATCH_SHADE: int = RoomBorders.GROWTH_SHADE
## The accents a hedgerow's pieces are batched under (BarrierBatch's "border_accent"): its masses, its tree, what lies at its foot
## (RoomBorders.FOOT, an inline run's too).
const HEDGEROW: String = "hedgerow"
const HEDGEROW_TREE: String = "hedgerow_tree"
const FOOT: String = "foot"

## The instance colour of a piece drawn at HEDGE_SHADES[`shade`] in hedge_material() made at BATCH_SHADE: the one over the other.
static func hedge_colour(shade: int) -> Color:
	var own: Color = NatureKit.HEDGE_SHADES[clampi(shade, 0, NatureKit.HEDGE_SHADES.size() - 1)]
	var mid: Color = NatureKit.HEDGE_SHADES[BATCH_SHADE]
	return Color(own.r / mid.r, own.g / mid.g, own.b / mid.b)

## A piece Placement stood on the scratch `node` (its transform, its lift), into `batch`, then the node freed.
static func lay(batch: BarrierBatch, node: Node3D, mesh: Mesh, material: ShaderMaterial, colour: Color, accent: String) -> void:
	var placed: Dictionary = node.get_meta(Placement.META, {})
	batch.add(mesh, node.transform, material, colour, float(placed.get("lift", 0.0)), accent)
	node.free()

## A wooden gate in a fence or hedge side of open country (TODO Y.10, the user, 2026-10-04: "a door the words call a gate,
## wicket or fence is drawn as a hedge or fence side with a wooden gate, not a stone arch"; MapPresentation.side_style()'s
## `gate`, RoomSides.build_side()): two rough posts either side of the way, set in the ground and leaning a hair, and a
## gate leaf of three rails, two stiles and a brace between them, hung on the post at +X as RoomDoors hangs its leaves
## (RoomDoors.hang_leaf(): "DoorLeaf" in "DoorFrame", so DoorState opens and shuts it, swinging into the room, as any
## door). In the side's frame `turn` (+Z out of the room, X along the side, as the kit's pieces are turned), at `at` on
## the side; the band either side of it leaves the way clear to the posts (RoomBands.BAND_DOOR_GAP). Its label over it
## as a door's. Seated on the ground under each post where the room's ground is read (a room of one cell).
## `baked_frame`: SideDraw draws the side and the bake's posts stand (FEAT.67 P2.2 S2): the leaf alone, as wide as the bake's gap
## `gap` (NAN: its own size).
static func build_gate(view: MapRoomView, shell: Node3D, side: int, at: Vector3, baked_frame: bool = false, gap: float = NAN) -> void:
	var frame := Node3D.new()
	frame.name = "DoorFrame"
	shell.add_child(frame)
	var entry: Dictionary = view.door_entries[side] if side < view.door_entries.size() else {}
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(normal)), at)
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":gate").hash()
	var lift: float = shell.position.y
	var post_material: Material = Palette.shade(null, Color(0.22, 0.17, 0.11), 1.0, 0.0, Palette.DETAIL_NONE)
	var leaf_material: Material = Palette.shade(null, Color(0.33, 0.25, 0.16), 1.0, 0.0, Palette.DETAIL_NONE)
	# The ground under the way: the posts' feet, the leaf's foot over the lower of them.
	var grounds: Array[float] = []
	for sign_value: float in [-1.0, 1.0]:
		var foot: Vector3 = turn * Vector3(sign_value * GATE_POST, 0.0, 0.0)
		grounds.append(RoomGroundFrame.lowest_ground(view, foot, 0.15, tangent, normal, true) - lift if view.segment == Transform3D.IDENTITY else 0.0)
	for i: int in range(0 if baked_frame else 2):
		var sign_value: float = -1.0 if i == 0 else 1.0
		var post: MeshInstance3D = view.box(frame, Vector3.ZERO, Vector3(0.2, GATE_POST_HIGH + 0.35, 0.2), post_material)
		post.transform = turn * Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.2, 0.2),
			rng.randf_range(-0.03, 0.03))), Vector3(sign_value * GATE_POST, grounds[i] + (GATE_POST_HIGH - 0.35) * 0.5, 0.0))
	var half: float = gap * 0.5 - 0.06 if baked_frame and not is_nan(gap) else GATE_POST - 0.13
	var base: float = minf(grounds[0], grounds[1])
	var top: float = base + GATE_HIGH
	var thickness: float = 0.06
	var leaf: MeshInstance3D = view.box(frame, Vector3.ZERO, Vector3(2.0 * half, 0.1, thickness), leaf_material)
	leaf.name = "DoorLeaf"
	# The other rails, the stiles and the brace, on the top rail, in its frame.
	var drop: float = GATE_HIGH - 0.3
	for y: float in [-drop * 0.5, -drop]:
		view.box(leaf, Vector3(0.0, y, 0.0), Vector3(2.0 * half, 0.1, thickness), leaf_material)
	for x: float in [-half + 0.05, half - 0.05]:
		view.box(leaf, Vector3(x, -drop * 0.5, 0.0), Vector3(0.09, drop + 0.1, thickness + 0.01), leaf_material)
	var run: float = 2.0 * half - 0.2
	var brace: MeshInstance3D = view.box(leaf, Vector3(0.0, -drop * 0.5, 0.0), Vector3(sqrt(run * run + drop * drop), 0.08,
		thickness * 0.8), leaf_material)
	brace.rotation.z = atan2(drop, run)
	RoomDoors.hang_leaf(view, leaf, turn, Vector3.DOWN, Vector3(half, 0.0, 0.0), Vector3.ONE,
		Transform3D(Basis(), Vector3(-half, top, thickness * 0.5)), RoomDoors.DOOR_SWING)
	if MapPresentation.delayed_door(entry):
		RoomDoors.slow_leaves([frame])
	var text: String = MapPresentation.door_label(entry) if not entry.is_empty() and int(entry.get("shown_face", 0)) == 0 else ""
	if not text.is_empty():
		RoomExits.marker_label(view, text, at + Vector3.UP * (base + GATE_POST_HIGH + 0.55), Color("d0c9ae"), frame)

## A gate's posts: how far either way of the way's middle, and how high over the ground; its leaf's top over the ground.
const GATE_POST: float = 1.3
const GATE_POST_HIGH: float = 1.55
const GATE_HIGH: float = 1.2
