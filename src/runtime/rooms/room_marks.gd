class_name RoomMarks
extends RefCounted
const LapSpy_room_marks = preload("res://tools/lap_spy.gd")
## The low mark along a closed side too steep for its bank or hedgerow (FIX.20), moved out of RoomBands (the
## architecture plan's phase 3): a scree line or low scrub where the slope breaks (lay_steep_mark()). Each function takes
## the room it builds in as `view`, as RoomBands does; the slope constants and slope_up() stay RoomBands's, the
## hedgerow's shades, turns and materials RoomHedges's.

## What marks a closed side too steep for its bank or hedge (FIX.20, past STEEP_BANK): the user kept the rule that
## such a slope is its own boundary, but with the stones and shrubs gone it no longer read as one ("mark the boundary
## on steep sides with something low - a scree line, low shrubs"). Laid every MARK_PITCH (a hedge's every
## MARK_HEDGE_PITCH) along the side, a little either way, up to MARK_ENDS of its middle, wherever the ground where that
## place meets the edge is steeper than STEEP_BANK.
const MARK_PITCH: float = 0.9
const MARK_HEDGE_PITCH: float = 1.4
const MARK_ENDS: float = 7.4
## Where on the slope: not on the face, where a stone or a shrub stood out of ground 2 to 5 units off the floor, hidden
## behind the rim from the upper room and stuck on a wall from the lower one, but where the slope breaks, the first
## place in from the edge whose ground is gentler than MARK_BREAK, no further in than MARK_REACH (within the hedgerow's
## reach, HEDGE_REACH, and short of where a way up or down stands clear of a side): the rim in the upper room, the foot
## in the lower one. Each room lays its own on its own ground, so the pair reads as a bank with a line on its top and at
## its foot. Where the side is only just steep, nearer the edge (steep_mark_in()).
const MARK_BREAK: float = 0.6
const MARK_REACH: float = 3.0
## How far over the ground under it any piece of the mark stands, at most (tests/terrain_smoke.gd): a scree line, and
## scrub.
const MARK_SCREE_TOP: float = 0.4
const MARK_SCRUB_TOP: float = 0.8
## How far a scree line's stones lean with the ground: further than a bank's (MAX_BANK_LEAN), since a flat stone lies
## flush with the slope it rests on, and at the break of a steep one the ground under it still falls by more than 30 degrees.
const MARK_SCREE_LEAN: float = deg_to_rad(40.0)
## The flat stones of a scree line; the gravel between them is NatureKit.FOOT_STONES' smallest.
const MARK_STONES: Array[String] = ["scree", "rock_small_flat", "rock_flat", "rock_c", "rock_small_flat"]
const MARK_GRAVEL: Array[String] = ["rock_small", "rock_small_a", "rock_small_c"]

## Marks a closed rock or hedge side where it is too steep for its bank or hedgerow (FIX.20; MARK_PITCH and the rest):
## on a bank's side a scree line of flat stones with gravel between them, lying on the slope; on a hedge's, low scrub
## (NatureKit.HEDGE_SCRUB, the hedgerow's own low masses, never a leafy bush alone, whose gaps read as ways through),
## leaning with the ground, with a tuft now and then. Gaps only where the bank or the hedge has them: an opening (with
## `door`, round `centre`, and only within `half_span` of it, as build_natural_boundary() lays its run), a way up or down,
## a space's footprint (clear_for_hedge()). Nothing in water: the land's room marks it.
##
## Ground, not wall: the two rooms' marks are not two copies of one thing but one each, in each room's own square on its
## own ground (a piece reaching over the edge would stand on ground that room only guesses at), so both show and neither
## fades: a holder of the room's own, beside its walls, not in the side's wall group. Drawn in batches, one
## MultiMeshInstance3D a mesh (meta "steep_mark" the side's kind, "placements" the transforms in the holder's frame, the
## side's own), of two stones or masses and one gravel or tuft a side,
## casting no shadows. Positions along the side are drawn from the edge (edge_key()), so the two rooms' marks keep step.
static func lay_steep_mark(view: MapRoomView, side: int, plane: Vector3, kind: String, opening: bool = false, door: bool = false,
		centre: float = 0.0, half_span: float = INF) -> void:
	LapSpy_room_marks.lap("room_marks:50")
	if not NatureKit.available() or view.indoor or view.terrain in RoomHedges.HEDGE_WET or not view.ground_facts.has_relief():
		LapSpy_room_marks.lap("room_marks:51")
		return
	# Ground, at the land's scale (MapRoomView.ground, R.3 P2): laid in the piece's place as the ground draws it
	# (land_segment) and read on the ground through it, so that in a mild miniature it lies where the slope breaks.
	LapSpy_room_marks.lap("room_marks:54")
	var keep: Transform3D = view.segment
	LapSpy_room_marks.lap("room_marks:55")
	view.segment = RoomGroundFrame.ground_segment(view)
	LapSpy_room_marks.lap("room_marks:56")
	lay_mark(view, side, plane, kind, opening, door, centre, half_span)
	LapSpy_room_marks.lap("room_marks:57")
	view.segment = keep

## lay_steep_mark()'s body, the view's `segment` the piece's place as the ground draws it.
static func lay_mark(view: MapRoomView, side: int, plane: Vector3, kind: String, opening: bool, door: bool, centre: float,
		half_span: float) -> void:
	LapSpy_room_marks.lap("room_marks:62")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_marks.lap("room_marks:63")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_marks.lap("room_marks:64")
	var run: float = tangent.x + tangent.z
	LapSpy_room_marks.lap("room_marks:65")
	var hedge: bool = kind == "hedge"
	LapSpy_room_marks.lap("room_marks:66")
	var kept: Array[Vector2] = RoomTrees.way_spans(view, side)
	LapSpy_room_marks.lap("room_marks:67")
	var gap: float = 1.2 if door else 4.2 if side < view.wide_sides.size() and view.wide_sides[side] else 2.2
	LapSpy_room_marks.lap("room_marks:68")
	var key: String = view.edge_key(side) + ":" + kind + ":mark"
	LapSpy_room_marks.lap("room_marks:69")
	if view.segment != Transform3D.IDENTITY:
		LapSpy_room_marks.lap("room_marks:70")
		key += ":%d:%d" % [roundi(view.segment.origin.x * 8.0), roundi(view.segment.origin.z * 8.0)]
	# piece -> {"mesh", "material", "placements": Array[Transform3D]} (add_mark())
	LapSpy_room_marks.lap("room_marks:72")
	var batches: Dictionary = {}
	# A side draws on two of the pieces and one gravel or tuft, so that it is three or four batches: drawn from all of them,
	# a side was up to eight, and a ravine's view went from 1,979 draw calls to 3,207.
	LapSpy_room_marks.lap("room_marks:75")
	var pools_rng := RandomNumberGenerator.new()
	LapSpy_room_marks.lap("room_marks:76")
	pools_rng.seed = (key + ":pools").hash()
	LapSpy_room_marks.lap("room_marks:77")
	var main: Array[String] = NatureKit.HEDGE_SCRUB if hedge else MARK_STONES
	LapSpy_room_marks.lap("room_marks:78")
	var first: String = main[pools_rng.randi() % main.size()]
	LapSpy_room_marks.lap("room_marks:79")
	var pool: Array[String] = [first, MapRoomView.pick_varied(pools_rng, main, first)]
	LapSpy_room_marks.lap("room_marks:80")
	var extras: Array[String] = NatureKit.FOOT_TUFTS if hedge else MARK_GRAVEL
	LapSpy_room_marks.lap("room_marks:81")
	var extra: String = extras[pools_rng.randi() % extras.size()]
	LapSpy_room_marks.lap("room_marks:82")
	var last: String = ""
	LapSpy_room_marks.lap("room_marks:83")
	var along: float = -MARK_ENDS
	LapSpy_room_marks.lap("room_marks:84")
	var step: int = 0
	LapSpy_room_marks.lap("room_marks:85")
	while along <= MARK_ENDS:
		LapSpy_room_marks.lap("room_marks:86")
		var rng := RandomNumberGenerator.new()
		LapSpy_room_marks.lap("room_marks:87")
		rng.seed = (key + ":" + str(step)).hash()
		LapSpy_room_marks.lap("room_marks:88")
		var here: float = along
		LapSpy_room_marks.lap("room_marks:89")
		along += (MARK_HEDGE_PITCH if hedge else MARK_PITCH) + rng.randf_range(-0.2, 0.2)
		LapSpy_room_marks.lap("room_marks:90")
		step += 1
		LapSpy_room_marks.lap("room_marks:91")
		if absf(here - centre) > half_span or (opening and absf(here - centre) < gap) or RoomTrees.spans_hold(kept, here):
			LapSpy_room_marks.lap("room_marks:92")
			continue
		LapSpy_room_marks.lap("room_marks:93")
		var edge: Vector3 = plane + tangent * here * run
		LapSpy_room_marks.lap("room_marks:94")
		var steep: float = RoomGroundFrame.ground_slope(view, edge, tangent, normal).length()
		LapSpy_room_marks.lap("room_marks:95")
		if steep <= RoomBands.STEEP_BANK:
			LapSpy_room_marks.lap("room_marks:96")
			continue
		LapSpy_room_marks.lap("room_marks:97")
		var inward: float = steep_mark_in(view, edge, tangent, normal, steep)
		# The foot of the slope, in the lower room, where the ground at the edge stands over the mark; else its rim.
		LapSpy_room_marks.lap("room_marks:99")
		var foot: bool = RoomGroundFrame.ground_here(view, edge) > RoomGroundFrame.ground_here(view, edge - normal * inward)
		LapSpy_room_marks.lap("room_marks:100")
		if hedge:
			LapSpy_room_marks.lap("room_marks:101")
			last = mark_scrub(view, batches, rng, side, edge, inward, foot, last, pool, extra)
		else:
			LapSpy_room_marks.lap("room_marks:103")
			mark_scree(view, batches, rng, edge, tangent, normal, inward, pool, extra)
	LapSpy_room_marks.lap("room_marks:104")
	if batches.is_empty():
		LapSpy_room_marks.lap("room_marks:105")
		return
	LapSpy_room_marks.lap("room_marks:106")
	var holder := Node3D.new()
	LapSpy_room_marks.lap("room_marks:107")
	holder.name = "SteepMark%d" % side
	LapSpy_room_marks.lap("room_marks:108")
	holder.transform = view.land_segment
	LapSpy_room_marks.lap("room_marks:109")
	holder.set_meta("steep_mark", kind)
	LapSpy_room_marks.lap("room_marks:110")
	RoomGroundFrame.ground_node(view).add_child(holder)
	LapSpy_room_marks.lap("room_marks:111")
	for piece: String in batches:
		LapSpy_room_marks.lap("room_marks:112")
		var entry: Dictionary = batches[piece]
		LapSpy_room_marks.lap("room_marks:113")
		var placements: Array[Transform3D] = entry["placements"]
		LapSpy_room_marks.lap("room_marks:114")
		var instances := MultiMesh.new()
		LapSpy_room_marks.lap("room_marks:115")
		instances.transform_format = MultiMesh.TRANSFORM_3D
		LapSpy_room_marks.lap("room_marks:116")
		instances.mesh = entry["mesh"]
		LapSpy_room_marks.lap("room_marks:117")
		instances.instance_count = placements.size()
		LapSpy_room_marks.lap("room_marks:118")
		for i: int in range(placements.size()):
			LapSpy_room_marks.lap("room_marks:119")
			instances.set_instance_transform(i, placements[i])
		LapSpy_room_marks.lap("room_marks:120")
		var batch: MultiMeshInstance3D = DrawReach.batch(instances, FarLevels.bias_of(placements))
		LapSpy_room_marks.lap("room_marks:121")
		batch.name = piece
		LapSpy_room_marks.lap("room_marks:122")
		batch.material_override = entry["material"]
		LapSpy_room_marks.lap("room_marks:123")
		batch.set_meta("steep_mark", kind)
		# Low bedded pieces cast no shadow worth its draws: with the scrub's, the Ettenmoors' view drew 1.8 times the
		# primitives it drew without the mark.
		LapSpy_room_marks.lap("room_marks:126")
		DrawReach.none(batch)
		LapSpy_room_marks.lap("room_marks:127")
		BatchPoses.keep(batch, placements)
		LapSpy_room_marks.lap("room_marks:128")
		holder.add_child(batch)

## A piece of a side's mark (lay_steep_mark()) into its batch, the first of its kind bringing the batch's material.
static func add_mark(batches: Dictionary, piece: String, mesh: Mesh, material: Material, placement: Transform3D) -> void:
	LapSpy_room_marks.lap("room_marks:132")
	if not batches.has(piece):
		LapSpy_room_marks.lap("room_marks:133")
		var placements: Array[Transform3D] = []
		LapSpy_room_marks.lap("room_marks:134")
		batches[piece] = {"mesh": mesh, "material": material, "placements": placements}
	LapSpy_room_marks.lap("room_marks:135")
	(batches[piece]["placements"] as Array[Transform3D]).append(placement)

## How far in from the edge at `edge` a side's mark lies (lay_steep_mark()): where the slope breaks, the first place
## in steps of a quarter whose ground falls or rises by less than MARK_BREAK a unit over the next quarter in, at most
## MARK_REACH; nearer the edge, at half a unit, where the side is only just steeper than STEEP_BANK (`steep`), so that
## the mark runs on from the bank's last stones rather than jogging in.
static func steep_mark_in(view: MapRoomView, edge: Vector3, tangent: Vector3, normal: Vector3, steep: float) -> float:
	LapSpy_room_marks.lap("room_marks:142")
	var depth: float = 0.5
	LapSpy_room_marks.lap("room_marks:143")
	while depth < MARK_REACH:
		LapSpy_room_marks.lap("room_marks:144")
		var at: Vector3 = edge - normal * depth
		LapSpy_room_marks.lap("room_marks:145")
		var across: float = (RoomGroundFrame.ground_here(view, at) - RoomGroundFrame.ground_here(view, at - normal * 0.25)) / 0.25
		LapSpy_room_marks.lap("room_marks:146")
		var along: float = (RoomGroundFrame.ground_here(view, at + tangent * 0.25) - RoomGroundFrame.ground_here(view, at - tangent * 0.25)) / 0.5
		LapSpy_room_marks.lap("room_marks:147")
		if Vector2(across, along).length() < MARK_BREAK:
			LapSpy_room_marks.lap("room_marks:148")
			break
		LapSpy_room_marks.lap("room_marks:149")
		depth += 0.25
	LapSpy_room_marks.lap("room_marks:150")
	return lerpf(0.5, minf(depth, MARK_REACH), smoothstep(RoomBands.STEEP_BANK, 1.2, steep))

## One place of a scree line (lay_steep_mark()): a flat stone lying along the side `inward` from `edge`, with a bit or
## two of gravel either side of it, each leaning with the ground under it as sampled over its own size (the slope bends
## at the break), by at most MARK_SCREE_LEAN, its base off the ground nowhere by more than a few hundredths, and bedded
## in by a sixth of its height. Never taller than MARK_SCREE_TOP.
static func mark_scree(view: MapRoomView, batches: Dictionary, rng: RandomNumberGenerator, edge: Vector3, tangent: Vector3, normal: Vector3,
		inward: float, pool: Array[String], gravel: String) -> void:
	LapSpy_room_marks.lap("room_marks:158")
	var stones: Array = [[pool[rng.randi() % pool.size()], rng.randf_range(0.55, 1.0), rng.randf_range(0.4, 0.7),
		rng.randf_range(0.16, 0.26), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3)]]
	LapSpy_room_marks.lap("room_marks:160")
	for i: int in range(rng.randi_range(1, 2)):
		LapSpy_room_marks.lap("room_marks:161")
		var bit: float = rng.randf_range(0.16, 0.3)
		LapSpy_room_marks.lap("room_marks:162")
		stones.append([gravel, bit, bit * rng.randf_range(0.7, 1.0),
			rng.randf_range(0.1, 0.16), rng.randf_range(-0.7, 0.7), rng.randf_range(-0.4, 0.4)])
	LapSpy_room_marks.lap("room_marks:164")
	for spec: Array in stones:
		LapSpy_room_marks.lap("room_marks:165")
		var piece: String = spec[0]
		LapSpy_room_marks.lap("room_marks:166")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_room_marks.lap("room_marks:167")
		var yaw: float = CaveKit.facing(normal) + rng.randf_range(-0.5, 0.5)
		LapSpy_room_marks.lap("room_marks:168")
		var shade: int = rng.randi() % view.SHADES.size()
		LapSpy_room_marks.lap("room_marks:169")
		if mesh == null:
			LapSpy_room_marks.lap("room_marks:170")
			continue
		LapSpy_room_marks.lap("room_marks:171")
		var bounds: AABB = mesh.get_aabb()
		LapSpy_room_marks.lap("room_marks:172")
		var size := Vector3(float(spec[1]), float(spec[3]), float(spec[2]))
		LapSpy_room_marks.lap("room_marks:173")
		var shape := Basis(Vector3.UP, yaw) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
		LapSpy_room_marks.lap("room_marks:174")
		var reach: float = maxf(size.x, size.z) * 0.5
		# Wholly on this room's ground, clear of the edge.
		LapSpy_room_marks.lap("room_marks:176")
		var depth: float = maxf(inward + float(spec[5]), reach + 0.15)
		LapSpy_room_marks.lap("room_marks:177")
		var at: Vector3 = edge - normal * depth + tangent * float(spec[4])
		LapSpy_room_marks.lap("room_marks:178")
		var up: Vector3 = RoomBands.slope_up(RoomGroundFrame.ground_slope(view, at, tangent, normal, maxf(reach, 0.2)), MARK_SCREE_LEAN)
		LapSpy_room_marks.lap("room_marks:179")
		var basis: Basis = Basis(Quaternion(Vector3.UP, up)) * shape
		# On the lowest ground under it, or a few hundredths over it where the ground bows under a rigid stone at the break,
		# since set wholly under the bow a thin stone was buried whole; bedded in by a sixth of its height.
		LapSpy_room_marks.lap("room_marks:182")
		at.y = minf(RoomGroundFrame.base_ground(view, at, up, reach, reach, tangent, normal) + 0.04, RoomGroundFrame.ground_here(view, at)) - size.y * 0.15 \
			- bounds.position.y * size.y / bounds.size.y
		LapSpy_room_marks.lap("room_marks:184")
		add_mark(batches, piece, mesh, view.shaded_material(mesh, shade), Transform3D(basis, at))

## One place of a steep hedge side's low scrub (lay_steep_mark()): one of the hedgerow's low masses (NatureKit.HEDGE_SCRUB,
## never the one before, `last`), 1.8 to 2.4 along the side so that neighbours run into each other, half a unit deep, 0.5
## to 0.7 high on the rim and 0.4 to 0.5 at the foot (`foot`), turned along the edge as a hedgerow's are, leaning with
## the ground by at most MAX_BANK_LEAN (a low mass leans well; held to MAX_HEDGE_LEAN it was buried uphill), its base
## nowhere off the ground and bedded by a quarter; now and then a tuft beside it. Left out where it would stand on a way
## or a space's footprint. The piece drawn.
static func mark_scrub(view: MapRoomView, batches: Dictionary, rng: RandomNumberGenerator, side: int, edge: Vector3, inward: float, foot: bool,
		last: String, pool: Array[String], tuft_piece: String) -> String:
	LapSpy_room_marks.lap("room_marks:194")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_marks.lap("room_marks:195")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_marks.lap("room_marks:196")
	var piece: String = MapRoomView.pick_varied(rng, pool, last)
	LapSpy_room_marks.lap("room_marks:197")
	var size := Vector3(rng.randf_range(1.8, 2.4), rng.randf_range(0.4, 0.5) if foot else rng.randf_range(0.5, 0.7),
		rng.randf_range(0.5, 0.6))
	LapSpy_room_marks.lap("room_marks:199")
	var turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.03)
	LapSpy_room_marks.lap("room_marks:200")
	var shade: int = RoomHedges.hedge_shade(RoomBands.map_point(view, edge), rng)
	LapSpy_room_marks.lap("room_marks:201")
	var tuft: bool = rng.randf() < 0.25
	LapSpy_room_marks.lap("room_marks:202")
	var tuft_size: float = rng.randf_range(0.2, 0.28)
	LapSpy_room_marks.lap("room_marks:203")
	var tuft_along: float = rng.randf_range(-0.6, 0.6)
	LapSpy_room_marks.lap("room_marks:204")
	var tuft_yaw: float = rng.randf_range(0.0, TAU)
	LapSpy_room_marks.lap("room_marks:205")
	var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
	LapSpy_room_marks.lap("room_marks:206")
	if mesh == null:
		LapSpy_room_marks.lap("room_marks:207")
		return last
	LapSpy_room_marks.lap("room_marks:208")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_room_marks.lap("room_marks:209")
	var shape := Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
	LapSpy_room_marks.lap("room_marks:210")
	var turned: AABB = Transform3D(shape, Vector3.ZERO) * bounds
	LapSpy_room_marks.lap("room_marks:211")
	var half_across: float = maxf(absf(turned.position.dot(normal)), absf(turned.end.dot(normal)))
	LapSpy_room_marks.lap("room_marks:212")
	var at: Vector3 = edge - normal * maxf(inward, half_across + 0.15)
	LapSpy_room_marks.lap("room_marks:213")
	var up: Vector3 = RoomBands.slope_up(RoomGroundFrame.ground_slope(view, at, tangent, normal, 0.3), RoomBands.MAX_BANK_LEAN)
	LapSpy_room_marks.lap("room_marks:214")
	var basis: Basis = Basis(Quaternion(Vector3.UP, up)) * shape
	LapSpy_room_marks.lap("room_marks:215")
	if not RoomHedges.clear_for_hedge(view, Transform3D(basis, at) * bounds):
		LapSpy_room_marks.lap("room_marks:216")
		return piece
	LapSpy_room_marks.lap("room_marks:217")
	at.y = RoomGroundFrame.base_ground(view, at, up, size.x * 0.5, half_across, tangent, normal) - size.y * 0.25
	LapSpy_room_marks.lap("room_marks:218")
	add_mark(batches, piece, mesh, RoomHedges.hedge_material(view, mesh, shade), Transform3D(basis, at))
	LapSpy_room_marks.lap("room_marks:219")
	var grass: Mesh = NatureMeshes.mesh(tuft_piece)
	LapSpy_room_marks.lap("room_marks:220")
	if tuft and grass != null:
		LapSpy_room_marks.lap("room_marks:221")
		var tuft_scale: float = tuft_size / NatureKit.height_of(tuft_piece)
		LapSpy_room_marks.lap("room_marks:222")
		var reach: float = NatureKit.width_of(tuft_piece) * tuft_scale * 0.5
		LapSpy_room_marks.lap("room_marks:223")
		var spot: Vector3 = edge - normal * (maxf(inward, half_across + 0.15) + half_across + reach) + tangent * tuft_along
		LapSpy_room_marks.lap("room_marks:224")
		if RoomHedges.clear_for_hedge(view, AABB(spot - Vector3(reach, 0.0, reach), Vector3(reach, 0.25, reach) * 2.0)):
			LapSpy_room_marks.lap("room_marks:225")
			var tuft_up: Vector3 = RoomBands.slope_up(RoomGroundFrame.ground_slope(view, spot, tangent, normal, 0.3), RoomBands.MAX_HEDGE_LEAN)
			LapSpy_room_marks.lap("room_marks:226")
			spot.y = RoomGroundFrame.base_ground(view, spot, tuft_up, reach, reach, tangent, normal)
			LapSpy_room_marks.lap("room_marks:227")
			add_mark(batches, tuft_piece, grass, view.kit_material(grass), Transform3D(Basis(Quaternion(Vector3.UP, tuft_up))
				* Basis(Vector3.UP, tuft_yaw) * Basis.from_scale(Vector3.ONE * tuft_scale), spot))
	LapSpy_room_marks.lap("room_marks:229")
	return piece
