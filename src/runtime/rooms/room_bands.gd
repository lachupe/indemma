class_name RoomBands
extends RefCounted

const BAND_REACH: float = 2.6
const BAND_DEPTH := Vector2(0.7, 2.6)
const BAND_WANDER: float = 1.5
const BAND_GAP: float = 2.2
const BAND_WIDE_GAP: float = 4.2
const BAND_DOOR_GAP: float = 1.45
const BAND_THIN: float = 3.5
const BAND_END_OVER: float = 0.2
const BAND_SHORE: float = 1.4
const BAND_SHORE_OUT: float = 0.8
const BAND_FILLET := Vector2(5.5, 7.0)
const BAND_SLOPE_BED: float = 0.15
const BAND_HILL_DROP: float = 1.2
const BAND_SHADOWED: Array[String] = ["body", "boulder", "big", "tree", "hedge_tree", "outlier_tree"]
const BAND_FLAT: Array[String] = ["rock_flat", "grey_slab", "grey_boulder", "scree", "slab", "rock_small_flat", "rock_shelf",
	"slab_grass", "cathead_a", "rock_ledge", "rock_slice", "stones", "pebble_f", "pebble_g", "pebble_j"]

static func build_band(view: MapRoomView, surface: Node3D, side: int, kind: String, side_lift: float, opening: bool = false, door: bool = false,
		centre: float = 0.0, half_span: float = INF, reach: Dictionary = {}) -> bool:
	var clock: int = BuildClock.now()
	if reach.is_empty():
		reach = band_reach(view, side, kind, opening)
	if reach.is_empty():
		return false
	clock = BuildClock.lap(&"band.setup.across", clock)
	var normal: Vector3 = view.normals[side]
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var into: float = -normal.dot(across_axis)
	var across: Dictionary = reach["across"]
	var layout: MapLayout = view.room_build.layout if view.room_build != null else null
	var beside: Array = reach["beside"]
	var near_ok: bool = reach["near_ok"]
	var far_ok: bool = reach["far_ok"]
	var other_unit: bool = reach["other_unit"]
	var shore_only: bool = reach["shore_only"]
	var gaps: Array[Vector2] = []
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if int(anchor.get("border", -1)) == side and view.segment == Transform3D.IDENTITY:
			var rect: Rect2 = WayShape.stairwell_rect(direction, anchor)
			var from: float = rect.position.x if side % 2 == 1 else rect.position.y
			var to: float = rect.end.x if side % 2 == 1 else rect.end.y
			gaps.append(Vector2(from - 0.8, to + 0.8))
	var openings: Array[Vector2] = []
	if opening:
		var half: float = BAND_DOOR_GAP if door else BAND_WIDE_GAP if side < view.wide_sides.size() and view.wide_sides[side] else BAND_GAP
		openings.append(Vector2(centre - half, centre + half))
		gaps.append(openings[0])
	var span := Vector2(-INF, INF) if half_span == INF else Vector2(centre - half_span, centre + half_span)
	var key: String = view.edge_key(side) + ":" + kind + ":band"
	var edge: String = view.edge_key(side) if RoomBorders.shared_edges(view, side) != null else ""
	var cell: Vector3i = view.piece_cell()
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var looks := RandomNumberGenerator.new()
	looks.seed = (key + ":looks").hash()
	var shade: int = RoomHedges.hedge_shade(origin + Vector2(normal.x, normal.z) * Grid.SIZE * 0.5, looks)
	var shades: Array[int] = [shade, clampi(shade + (1 if looks.randf() < 0.5 else -1), 0, NatureKit.HEDGE_SHADES.size() - 1)]
	var stone_shades: Array[int] = [looks.randi() % view.SHADES.size(), looks.randi() % view.SHADES.size()]
	var foreign: Array[Rect2] = []
	if other_unit:
		band_foreign(view, side, str(beside[0]), foreign, gaps)
	var ctx: Dictionary = {"side": side, "kind": kind, "foreign": foreign, "normal": normal, "axis": axis, "across_axis": across_axis,
		"key": key, "edge": edge, "lift": side_lift, "gaps": gaps, "origin": origin, "openings": openings, "span": span,
		"high": ((BAND_SHORE if into > 0.0 else BAND_SHORE_OUT) if shore_only else BAND_REACH) if (near_ok if into > 0.0 else far_ok) else -0.15,
		"low": -((BAND_SHORE_OUT if into > 0.0 else BAND_SHORE) if shore_only else BAND_REACH) if (far_ok if into > 0.0 else near_ok) else 0.15,
		"near_ok": near_ok, "far_ok": far_ok,
		"shades": shades, "stone_shades": stone_shades,
		"across_room": str(beside[0]) if not beside.is_empty() else "",
		"tones": [RoomBorders.bank_tone(view, side, key, -1), RoomBorders.bank_tone(view, side, key + ":other", -1)]}
	ctx["shore"] = near_ok != far_ok or shore_only
	var style: Dictionary = {} if view.room_build == null or shore_only \
		else BakedEdges.side_style_of(BakedEdges.side_facts_on(view.room_build.catalogue, view.id, side, beside), kind)
	ctx["style"] = str(style.get("kind", ""))
	ctx["tall"] = style_tall(style)
	if ctx["style"] == "bank":
		var tone: Color = view.room_build.catalogue.layout.ground.ground_colour(view.id)
		ctx["ground_tone"] = tone if beside.is_empty() \
			else tone.lerp(view.room_build.catalogue.layout.ground.ground_colour(str(beside[0])), 0.5)
	ctx["floors_apart"] = absf(layout.ground.room_floor(str(beside[0])) - layout.ground.room_floor(view.id)) \
		if layout != null and not beside.is_empty() else 0.0
	clock = BuildClock.lap(&"band.setup.facts", clock)
	if layout != null:
		band_joins(view, ctx, layout, cell, beside)
	clock = BuildClock.lap(&"band.setup.joins", clock)
	ctx["part"] = style_part(style, side)
	band_line_setup(view, ctx, into, beside, shore_only)
	clock = BuildClock.lap(&"band.setup.line", clock)
	view.band_ends[side] = ctx.get("ends", Vector2(-INF, INF))
	var lands: Array[String] = [view.terrain]
	lands.append(view.room_build.catalogue.field(str(beside[0]), "terrain", view.terrain) if not beside.is_empty() and view.room_build != null else view.terrain)
	ctx["lands"] = lands
	ctx["wooded"] = ("FOREST" in lands and lands.all(func(land: String) -> bool: return land in ["FOREST", "BRUSH"])) \
		or "MOUNTAINS" in lands
	band_site(view, ctx, across)
	clock = BuildClock.lap(&"band.setup", clock)
	if RoomPlans.plan(view, BandSite.new(surface, ctx)):
		return true
	clock = BuildClock.lap(&"band.body", clock)
	band_done(view, surface, ctx)
	BuildClock.lap(&"band.done_flush", clock)
	return true

static func band_reach(view: MapRoomView, side: int, kind: String, opening: bool) -> Dictionary:
	var drawn_small: bool = view.miniature and not (view.room_build != null and view.room_build.layout.realised(view.id)
		and MapLayout.unit_room(view.room_build.layout, view.id))
	if not kind in ["rock", "hedge"] or (view.segment != Transform3D.IDENTITY and view._piece.is_empty()) or view.indoor or drawn_small \
			or not NatureKit.available():
		return {}
	if opening and side < view.mouth_sides.size() and view.mouth_sides[side]:
		return {}
	var across: Dictionary = band_across(view, side)
	var layout: MapLayout = view.room_build.layout if view.room_build != null else null
	var near_ok: bool = not view.terrain in RoomHedges.HEDGE_WET and (layout == null or MapLayout.unit_room(layout, view.id) or band_clear_room(view, view.id))
	var beside: Array = []
	if not view._piece.is_empty():
		beside.assign(view._piece["rooms"])
	elif layout != null:
		beside = layout.beside(view.id, side)
	var far_ok: bool = not bool(across.get("wet", false)) and not bool(across.get("indoor", false)) and not beside.is_empty()
	var other_unit: bool = not beside.is_empty() and layout != null and MapLayout.unit_room(layout, str(beside[0]))
	if far_ok and not other_unit and layout != null:
		var other: String = str(beside[0])
		far_ok = beside.size() == 1 and band_clear_room(view, other) and not BakedRooms.water_terrain(view.room_build.catalogue, other, "FIELD") in RoomHedges.HEDGE_WET \
			and not BakedRooms.indoor(view.room_build.catalogue, other)
	var shore_only: bool = not near_ok and not far_ok and band_shore(view, view.id, beside, kind)
	near_ok = near_ok or shore_only
	far_ok = far_ok or shore_only
	if not near_ok and not far_ok:
		return {}
	return {"across": across, "beside": beside, "near_ok": near_ok, "far_ok": far_ok, "other_unit": other_unit, "shore_only": shore_only}

static func style_tall(style: Dictionary) -> float:
	var height: Variant = style.get("height", null)
	if height is float or height is int:
		return clampf(float(height), 0.4, 2.0)
	return 0.65 if str(height) == "low" else 1.4 if str(height) == "high" else 1.0

static func style_part(style: Dictionary, side: int) -> Vector2:
	var along: String = str(style.get("along", ""))
	var way: String = along.get_slice(" ", 0)
	if along.is_empty() or not way in (["west", "east"] if side % 2 == 1 else ["north", "south"]):
		return Vector2(-INF, INF)
	var reach: float = 0.0 if along.ends_with("half") else Grid.SIZE * 0.5 * 0.4
	return Vector2(-INF, -reach) if way in ["west", "north"] else Vector2(reach, INF)

static func side_facts(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> Dictionary:
	catalogue = catalogue if catalogue != null else view.room_build.catalogue if view.room_build != null else null
	if catalogue == null:
		return {}
	var beside: Array = view._piece["rooms"] if not view._piece.is_empty() else catalogue.layout.beside(view.id, side)
	return BakedEdges.side_facts_on(catalogue, view.id, side, beside)

static func side_style(view: MapRoomView, side: int, kind: String) -> Dictionary:
	return BakedEdges.side_style_of(side_facts(view, side), kind)

static func open_country(view: MapRoomView, side: int) -> bool:
	return view.sky == BakedRooms.OPEN and not view.indoor and not view.terrain in ["CITY", "INDOORS", "TUNNEL", "CAVERN"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and NatureKit.available()

static func band_site(view: MapRoomView, ctx: Dictionary, across: Dictionary) -> void:
	ctx["has_relief"] = view.ground_facts.has_relief()
	ctx["relief"] = view.ground_facts.relief
	ctx["land_edge"] = view.ground_facts.land_edge
	ctx["segment"] = view.segment
	ctx["across"] = {} if across.is_empty() else {"normal": ctx["normal"], "ground": across["ground"], "relief": across["relief"],
		"edge": across["edge"], "shift": across["shift"], "squash": across["squash"]}
	var own: Array[Rect2] = []
	own.append_array(view.kept_clear)
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if not anchor.is_empty():
			own.append(WayShape.stairwell_rect(direction, anchor))
	ctx["own_rects"] = own
	ctx["beyond"] = beyond_ground(view, ctx["normal"]) if across.is_empty() else PackedFloat32Array()
	ctx["hill_mine"] = view.vertical_exits.is_empty()
	var theirs: bool = true
	var other: String = str(ctx.get("across_room", ""))
	if view.room_build != null and not other.is_empty():
		for direction: String in ["up", "down"]:
			theirs = theirs and not KnownWays.shown(view.room_build.catalogue, other, direction, DiscoveryPolicy.of(view.room_build.catalogue))
	elif other.is_empty():
		theirs = false
	ctx["hill_theirs"] = theirs
	ctx["kit"] = view.plans.kit if view.plans != null else {}
	ctx["frozen"] = false
	ctx["out"] = fresh_out()

const BEYOND_ALONG := Vector2(10.0, 2.0)
const BEYOND_OUT: Array[float] = [0.0, 1.0, 2.0, 3.2]

static func beyond_ground(view: MapRoomView, normal: Vector3) -> PackedFloat32Array:
	var lattice := PackedFloat32Array()
	if view.room_build == null:
		return lattice
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along: float = -BEYOND_ALONG.x
	while along <= BEYOND_ALONG.x + 0.001:
		for out: float in BEYOND_OUT:
			lattice.append(RoomGroundFrame.foot_ground(view, normal * (Grid.SIZE * 0.5 + out) + tangent * along))
		along += BEYOND_ALONG.y
	return lattice

static func beyond_at(ctx: Dictionary, point: Vector3) -> float:
	var lattice: PackedFloat32Array = ctx.get("beyond", PackedFloat32Array())
	if lattice.is_empty():
		return NAN
	var normal: Vector3 = ctx["normal"]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var out: float = point.dot(normal) - Grid.SIZE * 0.5
	var along: float = clampf((point.dot(tangent) + BEYOND_ALONG.x) / BEYOND_ALONG.y, 0.0, BEYOND_ALONG.x * 2.0 / BEYOND_ALONG.y - 0.001)
	var rows: int = BEYOND_OUT.size()
	var o: int = 0
	while o < rows - 2 and out > BEYOND_OUT[o + 1]:
		o += 1
	var fo: float = clampf((out - BEYOND_OUT[o]) / (BEYOND_OUT[o + 1] - BEYOND_OUT[o]), 0.0, 1.0)
	var a: int = floori(along)
	var fa: float = along - a
	var at := func(i: int, j: int) -> float: return lattice[i * rows + j]
	return lerpf(lerpf(at.call(a, o), at.call(a, o + 1), fo), lerpf(at.call(a + 1, o), at.call(a + 1, o + 1), fo), fa)

static func band_body(ctx: Dictionary) -> void:
	var wooded: bool = ctx["wooded"]
	match str(ctx.get("style", "")):
		SideKindBands.STYLE_CLIFF:
			SideKindBands.cliff(ctx)
			return
		SideKindBands.STYLE_RUIN_WALL:
			SideKindBands.ruin(ctx)
			return
		SideKindBands.STYLE_FENCE:
			SideKindBands.fence(ctx)
			return
		SideKindBands.STYLE_SCREE:
			SideKindBands.scree(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_CRAG:
			SideKindBands.crag(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_BANK:
			SideKindBands.bank(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_THORNS:
			SideKindBands.thorns(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_BRUSH:
			SideKindBands.brush(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_WOOD_EDGE:
			SideKindBands.wood_edge(ctx, wooded)
			BandGrowth.band_steep(ctx, wooded)
			return
	if str(ctx["kind"]) == "hedge":
		BandGrowth.band_thicket(ctx, wooded)
	else:
		BandGrowth.band_rocks(ctx)
	BandGrowth.band_steep(ctx, wooded)

static func band_done(view: MapRoomView, surface: Node3D, ctx: Dictionary, at: int = -1) -> void:
	var side: int = ctx["side"]
	view.band_depths[side] = maxf(view.band_depths[side], float((ctx["out"] as Dictionary)["depth"]))
	var before: Dictionary = {}
	for child: Node in surface.get_children():
		before[child.get_instance_id()] = true
	BandKit.band_flush(view, surface, ctx, at)
	var edges: EdgeLayer = EdgeLayer.of(view) if not str(ctx.get("edge", "")).is_empty() else null
	if edges != null:
		var laid: Array[Node] = []
		for child: Node in surface.get_children():
			if not before.has(child.get_instance_id()):
				laid.append(child)
		edges.adopt(str(ctx["edge"]), view, side, surface, laid)

static func band_joins(view: MapRoomView, ctx: Dictionary, layout: MapLayout, cell: Vector3i, beside: Array) -> void:
	var side: int = ctx["side"]
	var frame: StringName = layout.frame_of(view.id)
	var outward: Vector3i = Grid.OFFSETS[side]
	var other: Vector3i = cell + outward
	var run := Vector3i(1, 0, 0) if side % 2 == 1 else Vector3i(0, -1, 0)
	var into: float = -(ctx["normal"] as Vector3).dot(ctx["across_axis"])
	var kind: String = ctx["kind"]
	var fillets: Array[Dictionary] = []
	var free: Array[float] = []
	var ends := Vector2(-INF, INF)
	for e: int in [-1, 1]:
		var step: Vector3i = run * e
		var on: bool = band_closed(view, layout, frame, cell + step, other + step, side, kind)
		var here: bool = band_closed(view, layout, frame, cell, cell + step, band_side_of(step), kind)
		var there: bool = band_closed(view, layout, frame, other, other + step, band_side_of(step), kind)
		if not on and not here and not there:
			free.append(e * Grid.SIZE * 0.5)
		elif not on and here != there and bool(ctx["near_ok"] if here else ctx["far_ok"]):
			var corner: Vector2 = band_map(ctx, (ctx["normal"] as Vector3) * Grid.SIZE * 0.5 + (ctx["axis"] as Vector3) * (e * Grid.SIZE * 0.5))
			var radius: float = lerpf(BAND_FILLET.x, BAND_FILLET.y, clampf(RoomHedges.hedge_noise(corner * 0.37 + Vector2(3.3, 77.1)) * 0.8 + 0.5, 0.0, 1.0))
			fillets.append({"e": float(e), "radius": radius, "inner": into if here else -into})
			var cut: float = Grid.SIZE * 0.5 - radius * (1.0 - sqrt(0.5))
			if e < 0:
				ends.x = -cut
			else:
				ends.y = cut
	ctx["fillets"] = fillets
	ctx["free_ends"] = free
	ctx["ends"] = ends

static func band_shore(view: MapRoomView, room: String, beside: Array, kind: String) -> bool:
	if kind != "rock" or not beside.is_empty() or view.room_build == null:
		return false
	var land: String = BakedRooms.water_terrain(view.room_build.catalogue, room, "FIELD")
	return land in RoomHedges.HEDGE_WET and land != "UNDERWATER"

static func band_side_of(step: Vector3i) -> int:
	return Grid.OFFSETS.find(step)

static func band_closed(view: MapRoomView, layout: MapLayout, frame: StringName, a: Vector3i, b: Vector3i, side: int, kind: String) -> bool:
	var here: Array = layout.rooms_at(frame, a)
	var there: Array = layout.rooms_at(frame, b)
	if here.size() == 1 and there.is_empty() or here.is_empty() and there.size() == 1:
		var room: String = str(here[0]) if not here.is_empty() else str(there[0])
		var facing: int = side if not here.is_empty() else (side + 2) % 4
		if not band_shore(view, room, [], kind) or BakedRooms.indoor(view.room_build.catalogue, room):
			return false
		var bound: Dictionary = KnownExits.run_closure_on(view.room_build.catalogue, room, facing, [], true)
		return str(bound["kind"]) == kind and not bool(bound["opening"]) and not bool(bound["door"])
	if here.size() != 1 or there.size() != 1 or str(here[0]) == str(there[0]):
		return false
	var wet: int = 0
	for pair: Array in [[str(here[0]), side, str(there[0])], [str(there[0]), (side + 2) % 4, str(here[0])]]:
		var room: String = pair[0]
		wet += 1 if BakedRooms.water_terrain(view.room_build.catalogue, room, "FIELD") in RoomHedges.HEDGE_WET else 0
		if wet == 2 or BakedRooms.indoor(view.room_build.catalogue, room):
			return false
		if not MapLayout.unit_room(layout, room) and not band_clear_room(view, room):
			return false
		var bound: Dictionary = KnownExits.run_closure_on(view.room_build.catalogue, room, int(pair[1]), [pair[2]], true)
		if str(bound["kind"]) != kind or bool(bound["opening"]) or bool(bound["door"]):
			return false
	return true

static func band_curve(ctx: Dictionary, along: float) -> Vector2:
	var fillet: Vector2 = band_fillet(ctx, along)
	if not ctx.has("line"):
		return fillet
	var step: float = 0.25
	return fillet + Vector2(band_line(ctx, along), (band_line(ctx, along + step) - band_line(ctx, along - step)) / (2.0 * step))

const BAND_LINE_WANDER: float = 1.6
const BAND_LINE_MOST: float = 4.8
const BAND_LINE_ONE: float = 2.2
const BAND_LINE_BY: float = 1.2
const BAND_LINE_LAND: float = 0.5
const BAND_LINE_SHORE: float = 0.6
const BAND_LINE_STEP := Vector2(0.6, 2.0)
const BAND_LINE_TAPER: float = 3.0

static func band_line_setup(view: MapRoomView, ctx: Dictionary, into: float, beside: Array, shore_only: bool) -> void:
	var near_ok: bool = ctx["near_ok"]
	var far_ok: bool = ctx["far_ok"]
	var mine: bool = not view.vertical_exits.is_empty()
	var theirs: bool = false
	var other: String = str(ctx.get("across_room", ""))
	if view.room_build != null and not other.is_empty():
		for direction: String in ["up", "down"]:
			theirs = theirs or KnownWays.shown(view.room_build.catalogue, other, direction, DiscoveryPolicy.of(view.room_build.catalogue))
	var plus_ok: bool = near_ok if into > 0.0 else far_ok
	var minus_ok: bool = far_ok if into > 0.0 else near_ok
	var plus_ways: bool = mine if into > 0.0 else theirs
	var minus_ways: bool = theirs if into > 0.0 else mine
	var reach_plus: float = (BAND_LINE_MOST if not plus_ways else WayShape.wall_natural()) if plus_ok else float(ctx["high"])
	var reach_minus: float = (BAND_LINE_MOST if not minus_ways else WayShape.wall_natural()) if minus_ok else -float(ctx["low"])
	var line: Dictionary = {"mode": "two", "plus": 0.0, "minus": 0.0, "land": false}
	if shore_only:
		line["plus"] = BAND_LINE_SHORE
		line["minus"] = BAND_LINE_SHORE
		reach_plus = INF
		reach_minus = INF
	elif plus_ok and minus_ok:
		var calm: float = 1.0
		if view.room_build != null and not other.is_empty():
			var layout: MapLayout = view.room_build.layout
			calm = 1.0 - smoothstep(BAND_LINE_STEP.x, BAND_LINE_STEP.y, absf(layout.ground.room_floor(other) - layout.ground.room_floor(view.id)))
		line["plus"] = clampf(reach_plus - float(ctx["high"]), 0.0, BAND_LINE_WANDER) * calm
		line["minus"] = clampf(reach_minus + float(ctx["low"]), 0.0, BAND_LINE_WANDER) * calm
	else:
		line["mode"] = "one"
		var ways: bool = plus_ways if plus_ok else minus_ways
		var most: float = (BAND_LINE_ONE if beside.is_empty() else BAND_LINE_BY) if not ways else WayShape.wall_natural() - BAND_REACH
		line["plus"] = most if plus_ok else 0.0
		line["minus"] = most if minus_ok else 0.0
		line["land"] = beside.is_empty()
	ctx["abs_high"] = reach_plus
	ctx["abs_low"] = -reach_minus
	ctx["line"] = line
	if not shore_only:
		if plus_ok:
			ctx["high"] = reach_plus
		if minus_ok:
			ctx["low"] = -reach_minus

static func band_line(ctx: Dictionary, along: float) -> float:
	var line: Dictionary = ctx.get("line", {})
	if line.is_empty():
		return 0.0
	var spot: Vector2 = band_map(ctx, (ctx["normal"] as Vector3) * Grid.SIZE * 0.5 + (ctx["axis"] as Vector3) * along)
	var wander: float = line_wander(spot)
	var off: float
	if str(line["mode"]) == "two":
		var swing: float = wander * 2.0 - 1.0
		off = swing * (float(line["plus"]) if swing > 0.0 else float(line["minus"]))
	else:
		var share: float = wander
		if bool(line["land"]):
			share = lerpf(wander, ReliefMaths.edge_reach(spot) / ReliefMaths.EDGE_WANDER, BAND_LINE_LAND)
		off = share * (float(line["plus"]) - float(line["minus"]))
	var near: float = INF
	for gap: Vector2 in ctx.get("openings", []):
		near = minf(near, maxf(maxf(gap.x - along, along - gap.y), 0.0))
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	if span.x > -INF:
		near = 0.0
	if near < INF:
		off *= smoothstep(0.0, BAND_THIN + BAND_LINE_TAPER, near)
	for fillet: Dictionary in ctx.get("fillets", []):
		var e: float = fillet["e"]
		var radius: float = fillet["radius"]
		var leaves: float = Grid.SIZE * 0.5 - radius
		var middle: float = Grid.SIZE * 0.5 - radius * (1.0 - sqrt(0.5))
		off *= 1.0 - smoothstep(leaves - BAND_LINE_TAPER, middle, along * e)
	return off

static func line_wander(spot: Vector2) -> float:
	return smoothstep(0.3, 0.7, ReliefMaths.cliff_noise(spot * 0.5 + Vector2(-63.0, 29.0)))

static func band_limits(ctx: Dictionary, along: float) -> Vector2:
	var off: float = band_line(ctx, along)
	return Vector2(maxf(float(ctx["low"]), float(ctx.get("abs_low", -INF)) - off),
		minf(float(ctx["high"]), float(ctx.get("abs_high", INF)) - off))

static func band_fillet(ctx: Dictionary, along: float) -> Vector2:
	for fillet: Dictionary in ctx.get("fillets", []):
		var e: float = fillet["e"]
		var radius: float = fillet["radius"]
		var inner: float = fillet["inner"]
		var past: float = (along - e * (Grid.SIZE * 0.5 - radius)) * e
		if past > 0.0:
			past = minf(past, radius * 0.999)
			var root: float = sqrt(radius * radius - past * past)
			return Vector2(inner * (radius - root), inner * e * past / root)
	return Vector2.ZERO

static func band_at(ctx: Dictionary, along: float, across: float) -> Vector3:
	var curve: Vector2 = band_curve(ctx, along)
	var square: Vector2 = Vector2(-curve.y, 1.0).normalized()
	return (ctx["normal"] as Vector3) * Grid.SIZE * 0.5 + (ctx["axis"] as Vector3) * (along + square.x * across) \
		+ (ctx["across_axis"] as Vector3) * (curve.x + square.y * across)

static func band_clear_room(view: MapRoomView, room: String) -> bool:
	if view.room_build == null:
		return false
	for direction: String in ["up", "down"]:
		if KnownWays.shown(view.room_build.catalogue, room, direction, DiscoveryPolicy.of(view.room_build.catalogue)):
			return false
	for facing: int in range(4):
		if not SpaceRead.inner_footprint(view.room_build.layout, room, facing).is_empty():
			return false
	return true

static func band_map(ctx: Dictionary, point: Vector3) -> Vector2:
	return (ctx["origin"] as Vector2) + Vector2(point.x, point.z)

static func band_open(ctx: Dictionary, along: float, ends: bool = true) -> float:
	var near: float = INF
	for gap: Vector2 in ctx.get("openings", []):
		near = minf(near, maxf(maxf(gap.x - along, along - gap.y), 0.0) / BAND_THIN)
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	if span.x > -INF:
		near = minf(near, maxf(minf(along - span.x, span.y - along), 0.0) / (BAND_THIN * 0.5))
	for end: float in ctx.get("free_ends", []) if ends else []:
		near = minf(near, absf(end - along) / (BAND_THIN * 1.2))
	var part: Vector2 = ctx.get("part", Vector2(-INF, INF))
	if ends and part.x > -Grid.SIZE * 0.5:
		near = minf(near, maxf(along - part.x, 0.0) / BAND_THIN)
	if ends and part.y < Grid.SIZE * 0.5:
		near = minf(near, maxf(part.y - along, 0.0) / BAND_THIN)
	if near == INF:
		return 1.0
	return lerpf(0.35, 1.0, smoothstep(0.0, 1.0, clampf(near, 0.0, 1.0)))

static func band_across(view: MapRoomView, side: int) -> Dictionary:
	if view.room_build == null:
		return {}
	var layout: MapLayout = view.room_build.layout
	var beyond: Array = view._piece["rooms"] if not view._piece.is_empty() else layout.beside(view.id, side)
	if beyond.size() != 1 or not (MapLayout.unit_room(layout, view.id) or not view._piece.is_empty()):
		return {}
	var other: String = str(beyond[0])
	var cell: Vector3i = view.piece_cell()
	if layout.frame_of(other) != layout.frame_of(view.id):
		return {}
	if layout.deathtrap(other):
		return {}
	var there_cell: Vector3i = cell + Grid.OFFSETS[side]
	var shift := Vector2.ZERO
	var squash := Vector2.ONE
	if not MapLayout.unit_room(layout, other):
		var rect: Rect2 = layout.rect_of(other)
		if not is_equal_approx(MapLayout.room_scale(layout, other), 1.0) or not band_clear_room(view, other) \
				or not rect.has_point(Vector2(there_cell.x, there_cell.y)):
			return {}
		var centre: Vector2 = rect.get_center()
		shift = Vector2((there_cell.x - centre.x) * Grid.SIZE, -(there_cell.y - centre.y) * Grid.SIZE)
		squash = Vector2(1.0 / rect.size.x, 1.0 / rect.size.y)
	elif layout.cell_of(other) != there_cell:
		return {}
	for prop: String in view.room_build.overlay.room_props(view.room_build.catalogue, other):
		if MapOverlay.is_span(PropNames.kind_of(prop)):
			return {}
	var indoors: bool = BakedRooms.indoor(view.room_build.catalogue, other)
	var relief: PackedFloat32Array = PackedFloat32Array() if layout.realised(other) \
		else view.room_build.catalogue.layout.ground.relief(other)
	var edge: PackedFloat32Array = PackedFloat32Array() if layout.realised(other) or indoors \
		else view.room_build.catalogue.layout.ground.edge(other)
	if relief.is_empty() and not edge.is_empty():
		relief = view.room_build.catalogue.layout.ground.relief(other)
	return {"room": other, "ground": layout.ground.room_floor(other) - layout.ground.room_floor(view.id), "relief": relief, "edge": edge, "indoor": indoors, "shift": shift, "squash": squash,
		"wet": BakedRooms.water_terrain(view.room_build.catalogue, other, "FIELD") in RoomHedges.HEDGE_WET}

static func band_foreign(view: MapRoomView, side: int, other: String, rects: Array[Rect2], gaps: Array[Vector2]) -> void:
	if view.room_build == null:
		return
	var shift: Vector2 = Vector2(view.normals[side].x, view.normals[side].z) * Grid.SIZE
	var ways: Array[String] = []
	for direction: String in ["up", "down"]:
		if KnownWays.shown(view.room_build.catalogue, other, direction, DiscoveryPolicy.of(view.room_build.catalogue)):
			ways.append(direction)
	if not ways.is_empty():
		var theirs: Dictionary = RoomAnchors.resolve(view.room_build.catalogue, view.room_build.overlay, other, ways)
		for direction: String in ways:
			var anchor: Dictionary = theirs.get("exit:" + direction, {})
			if anchor.is_empty():
				continue
			var rect: Rect2 = WayShape.stairwell_rect(direction, anchor)
			rect.position += shift
			rects.append(rect)
			if int(anchor.get("border", -1)) == (side + 2) % 4:
				var from: float = rect.position.x if side % 2 == 1 else rect.position.y
				var to: float = rect.end.x if side % 2 == 1 else rect.end.y
				gaps.append(Vector2(from - 0.8, to + 0.8))
	for facing: int in range(4):
		var inner: Dictionary = SpaceRead.inner_footprint(view.room_build.layout, other, facing)
		if not inner.is_empty():
			var at: Vector2 = inner["at"]
			var size: Vector2 = inner["size"]
			rects.append(Rect2(Vector2(at.x - size.x * 0.5, -at.y - size.y * 0.5) + shift, size))

static func band_places(key: String, low: float, high: float) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":pitch").hash()
	var places: Array[float] = []
	var at: float = -Grid.SIZE * 0.5 + rng.randf_range(0.0, low * 0.5)
	while at <= Grid.SIZE * 0.5:
		places.append(at)
		at += rng.randf_range(low, high)
	return places

static func band_range(ctx: Dictionary, along: float) -> Vector2:
	var spot: Vector2 = band_map(ctx, band_at(ctx, along, 0.0))
	var open: float = band_open(ctx, along)
	var middle: float = clampf(RoomHedges.hedge_noise(spot * 0.11) * 1.8, -1.0, 1.0) * BAND_WANDER * open
	var ahead: float = band_depth(spot, Vector2(-17.9, 41.3)) * open
	var behind: float = band_depth(spot, Vector2(53.1, -8.7)) * open
	var limits: Vector2 = band_limits(ctx, along)
	var low: float = limits.x
	var high: float = limits.y
	var shore: float = clampf(RoomHedges.hedge_noise(spot * 0.13 + Vector2(5.1, 9.7)) * 1.6 + 0.35, 0.0, 1.3) * open
	if high < 0.0:
		return Vector2(maxf(high - shore - (ahead + behind) * 0.75, low), maxf(high - shore, low + 0.6))
	if low > 0.0:
		return Vector2(minf(low + shore, high - 0.6), minf(low + shore + (ahead + behind) * 0.75, high))
	var least: float = BAND_DEPTH.x * open
	var edge: float = -band_line(ctx, along)
	return Vector2(maxf(-band_soft(-minf(middle - behind, minf(-least, edge - least)), -low), low),
		minf(band_soft(maxf(middle + ahead, maxf(least, edge + least)), high), high))

static func band_soft(depth: float, most: float) -> float:
	var knee: float = most * 0.68
	if depth <= knee or most <= knee:
		return depth
	return knee + (most - knee) * tanh((depth - knee) / (most - knee))

static func band_depth(spot: Vector2, shift: Vector2) -> float:
	var slow: float = RoomHedges.hedge_noise(spot * 0.085 + shift)
	var quick: float = RoomHedges.hedge_noise(spot * 0.29 + shift * 1.7)
	return lerpf(BAND_DEPTH.x, BAND_DEPTH.y, clampf(0.45 + slow * 0.9 + quick * 0.75, 0.0, 1.0))

static func band_steep_at(ctx: Dictionary, along: float) -> bool:
	var edge: Vector3 = band_at(ctx, along, 0.0)
	var across_axis: Vector3 = ctx["across_axis"]
	var limits: Vector2 = band_limits(ctx, along)
	for across: float in [0.0, -1.0, 1.0, -2.0, 2.0]:
		if across != 0.0 and (across < limits.x or across > limits.y):
			continue
		if site_slope(ctx, band_at(ctx, along, across), ctx["axis"], across_axis).length() > STEEP_BANK:
			return true
	for across: float in [-2.4, 2.4]:
		if across >= limits.x and across <= limits.y \
				and absf(site_ground(ctx, band_at(ctx, along, across)) - site_ground(ctx, edge)) / 2.4 > STEEP_BANK * 0.8:
			return true
	return false

static func band_flat_ok(ctx: Dictionary, along: float, across: float, spread: float = 1.2) -> bool:
	for offset: Vector2 in [Vector2.ZERO, Vector2(0.0, -spread), Vector2(0.0, spread), Vector2(-spread * 0.5, 0.0),
			Vector2(spread * 0.5, 0.0), Vector2(0.0, -spread * 0.5), Vector2(0.0, spread * 0.5)]:
		var limits: Vector2 = band_limits(ctx, along + offset.x)
		var at: float = clampf(across + offset.y, limits.x, limits.y)
		if site_slope(ctx, band_at(ctx, along + offset.x, at), ctx["axis"], ctx["across_axis"]).length() > SLOPED_BANK - 0.02:
			return false
	return true

static func band_hill_at(ctx: Dictionary, along: float) -> bool:
	if band_steep_at(ctx, along):
		return true
	return absf(site_ground(ctx, band_at(ctx, along, BAND_REACH)) - site_ground(ctx, band_at(ctx, along, -BAND_REACH))) >= BAND_HILL_DROP

static func band_piece(ctx: Dictionary, piece: String, role: String, mesh: Mesh, material: Variant, size: Vector3, turn: Vector3,
		along: float, across: float, lean: float, bed: float, foot: float = -1.0) -> Dictionary:
	if mesh == null or material == null and not role in ["tree", "outlier_tree"]:
		return {}
	var ends: Vector2 = ctx.get("ends", Vector2(-INF, INF))
	if along < ends.x or along > ends.y:
		return {}
	var part: Vector2 = ctx.get("part", Vector2(-INF, INF))
	if along < part.x or along > part.y:
		return {}
	var normal: Vector3 = ctx["normal"]
	var axis: Vector3 = ctx["axis"]
	var across_axis: Vector3 = ctx["across_axis"]
	var bounds: AABB = mesh.get_aabb()
	var curve: Vector2 = band_curve(ctx, along)
	turn.y += atan(curve.y) * (1.0 if int(ctx["side"]) % 2 == 0 else -1.0)
	var shape := Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
	var at: Vector3 = band_at(ctx, along, across)
	var spread: AABB = Transform3D(shape, Vector3.ZERO) * bounds
	var half := Vector2(maxf(-spread.position.dot(axis), spread.end.dot(axis)),
		maxf(-spread.position.dot(across_axis), spread.end.dot(across_axis)))
	var up := Vector3.UP
	var reach: Vector2 = half * 0.8 if foot < 0.0 else Vector2(foot, foot)
	if lean > 0.0:
		var slope: Vector3 = site_slope(ctx, at, axis, across_axis, clampf(minf(half.x, half.y), 0.3, 1.0))
		up = slope_up(slope, lean)
		if foot < 0.0:
			reach = half * lerpf(0.8, 0.5, smoothstep(SLOPED_BANK, STEEP_BANK, slope.length()))
		var deeper: float = BAND_SLOPE_BED * smoothstep(0.1, STEEP_BANK, slope.length())
		var highest: float = site_ground(ctx, at, true)
		for offset: Vector3 in [axis * reach.x, -axis * reach.x, across_axis * reach.y, -across_axis * reach.y]:
			highest = maxf(highest, site_ground(ctx, at + offset, true))
		var sinks: float = maxf(highest - site_base(ctx, at, up, reach.x, reach.y, axis, across_axis), 0.0)
		var tall: float = (Transform3D(Basis(Quaternion(Vector3.UP, up)) * shape, Vector3.ZERO) * bounds).size.y
		var stretch: float = clampf((tall * (1.0 - bed) + sinks) / maxf(tall * (1.0 - bed - deeper), 0.01), 1.0, 1.6)
		bed += deeper
		size.y *= stretch
		shape = Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
	var basis: Basis = Basis(Quaternion(Vector3.UP, up)) * shape
	var turned: AABB = Transform3D(basis, Vector3.ZERO) * bounds
	var limits: Vector2 = band_limits(ctx, along)
	var room: float = limits.y - limits.x
	var deep: float = turned.size.dot(across_axis) * 1.05
	if deep > room:
		var odd: bool = int(ctx["side"]) % 2 == 1
		var square: float = (0.0 if odd else PI * 0.5) + atan(curve.y) * (-1.0 if odd else 1.0)
		for yaw: float in [square, square + PI * 0.5]:
			var lying: Basis = Basis.from_euler(Vector3(turn.x, yaw, turn.z)) \
				* Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
			var narrower: float = (Transform3D(Basis(Quaternion(Vector3.UP, up)) * lying, Vector3.ZERO) * bounds).size \
				.dot(across_axis) * 1.05
			if narrower < deep:
				deep = narrower
				turn.y = yaw
				shape = lying
		basis = Basis(Quaternion(Vector3.UP, up)) * shape
		turned = Transform3D(basis, Vector3.ZERO) * bounds
	if deep > room:
		if room < deep * 0.6:
			return {}
		size *= room / deep
		shape = Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
		basis = Basis(Quaternion(Vector3.UP, up)) * shape
		turned = Transform3D(basis, Vector3.ZERO) * bounds
	var least: float = limits.x - turned.position.dot(across_axis)
	var most: float = limits.y - turned.end.dot(across_axis)
	if least > most:
		return {}
	across = clampf(across, least, most)
	at = band_at(ctx, along, across)
	var from: float = at.dot(axis) + turned.position.dot(axis)
	var to: float = at.dot(axis) + turned.end.dot(axis)
	for end: float in ctx.get("free_ends", []):
		var over: float = (to - end - BAND_END_OVER) if end > 0.0 else (end - BAND_END_OVER - from) if end < 0.0 else 0.0
		if over > 0.0:
			along -= over * signf(end)
			at = band_at(ctx, along, across)
			from = at.dot(axis) + turned.position.dot(axis)
			to = at.dot(axis) + turned.end.dot(axis)
	for gap: Vector2 in ctx["gaps"]:
		if to > gap.x and from < gap.y:
			return {}
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	if from < span.x - 0.5 or to > span.y + 0.5:
		return {}
	var edge: float = (normal * Grid.SIZE * 0.5).dot(across_axis)
	var blocked: Rect2 = band_blocked(ctx, Transform3D(basis, at) * bounds)
	if blocked.has_area():
		var beyond: bool = blocked.get_center().dot(Vector2(across_axis.x, across_axis.z)) > edge
		across = ((-0.1 - turned.end.dot(across_axis)) if beyond else (0.1 - turned.position.dot(across_axis))) - curve.x
		if across < least - 0.001 or across > most + 0.001:
			return {}
		at = band_at(ctx, along, across)
		if band_blocked(ctx, Transform3D(basis, at) * bounds).has_area():
			return {}
	if piece in BAND_FLAT and site_slope(ctx, at, axis, across_axis).length() > SLOPED_BANK:
		return {}
	var tipped: float = (absf(turn.x) * size.z + absf(turn.z) * size.x) * 0.5
	var height: float = turned.size.y
	at.y = site_base(ctx, at, up, reach.x, reach.y, axis, across_axis) - bed * height - tipped \
		- (basis * Vector3(0.0, bounds.position.y, 0.0)).y - float(ctx["lift"])
	var standing: float = height * (1.0 - bed) - tipped
	var crown: float = at.y + float(ctx["lift"]) + turned.end.y
	var shows: float = crown - site_ground(ctx, Vector3(at.x, 0.0, at.z), true)
	var clear: float = INF
	for offset: Vector3 in [axis * reach.x, -axis * reach.x, across_axis * reach.y, -across_axis * reach.y]:
		clear = minf(clear, crown - site_ground(ctx, Vector3(at.x, 0.0, at.z) + offset, true))
	if shows < maxf(0.2, standing * 0.4) or clear < 0.1:
		return {}
	standing = minf(standing, shows)
	var into: float = -normal.dot(across_axis)
	var off: float = at.dot(across_axis) - edge
	var inward: float = (off + turned.end.dot(across_axis)) if into > 0.0 else -(off + turned.position.dot(across_axis))
	var out: Dictionary = ctx["out"]
	out["depth"] = maxf(float(out["depth"]), inward)
	band_add(ctx, piece, role, mesh, material, Transform3D(basis, at), role in BAND_SHADOWED)
	return {"along": along, "across": across, "height": standing, "half": Vector2(turned.size.dot(axis), turned.size.dot(across_axis)) * 0.5}

static func band_blocked(ctx: Dictionary, box: AABB) -> Rect2:
	var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	var own: Array[Rect2] = ctx["own_rects"]
	var rects: Array[Rect2] = []
	rects.assign(ctx["foreign"])
	var back: Transform3D = (ctx["segment"] as Transform3D).affine_inverse()
	for rect: Rect2 in own:
		var moved: AABB = back * AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, 0.0, rect.size.y))
		rects.append(Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z))
	for rect: Rect2 in rects:
		if rect.grow(0.1).intersects(flat):
			return rect
	return Rect2()

static func band_add(ctx: Dictionary, piece: String, role: String, mesh: Mesh, material: Variant, placement: Transform3D,
		shadow: bool) -> void:
	((ctx["out"] as Dictionary)["adds"] as Array).append([piece, role, mesh, material, placement, shadow])

static func site_ground(ctx: Dictionary, point: Vector3, drawn: bool = false) -> float:
	if drawn and point.dot(ctx["normal"]) > Grid.SIZE * 0.5:
		var beyond: float = beyond_at(ctx, point)
		if not is_nan(beyond):
			return minf(site_ground(ctx, point), beyond)
	var across: Dictionary = ctx["across"]
	if not across.is_empty() and point.dot(across["normal"]) > Grid.SIZE * 0.5:
		var there: Vector3 = point - (across["normal"] as Vector3) * Grid.SIZE
		var squash: Vector2 = across["squash"]
		var local: Vector2 = (Vector2(there.x, there.z) + (across["shift"] as Vector2)) * squash
		var edge: PackedFloat32Array = across.get("edge", PackedFloat32Array())
		if drawn and squash == Vector2.ONE:
			return float(across["ground"]) + GroundHeight.room_drawn_at(across["relief"], edge, local)
		return float(across["ground"]) + GroundHeight.room_ground_at(across["relief"], edge, local)
	if not bool(ctx["has_relief"]):
		return 0.0
	var at: Vector3 = (ctx["segment"] as Transform3D) * point
	if drawn:
		return GroundHeight.room_drawn_at(ctx["relief"], ctx["land_edge"], Vector2(at.x, at.z))
	return GroundHeight.room_ground_at(ctx["relief"], ctx["land_edge"], Vector2(at.x, at.z))

static func site_slope(ctx: Dictionary, point: Vector3, tangent: Vector3, normal: Vector3, reach: float = 1.0) -> Vector3:
	if not bool(ctx["has_relief"]) and (ctx["across"] as Dictionary).is_empty():
		return Vector3.ZERO
	var across: float = (site_ground(ctx, point + normal * reach) - site_ground(ctx, point - normal * reach)) * 0.5 / reach
	var along: float = (site_ground(ctx, point + tangent * reach) - site_ground(ctx, point - tangent * reach)) * 0.5 / reach
	return normal * across + tangent * along

static func site_base(ctx: Dictionary, point: Vector3, up: Vector3, along: float, across: float, tangent: Vector3, normal: Vector3) -> float:
	var lowest: float = INF
	for offset: Vector3 in [Vector3.ZERO, tangent * along, -tangent * along, normal * across, -normal * across,
			(tangent * along + normal * across) * 0.7, (tangent * along - normal * across) * 0.7,
			(normal * across - tangent * along) * 0.7, -(tangent * along + normal * across) * 0.7]:
		var base: float = -(up.x * offset.x + up.z * offset.z) / up.y
		lowest = minf(lowest, site_ground(ctx, point + offset, true) - base)
	return lowest

static func slope_up(slope: Vector3, max_lean: float) -> Vector3:
	var up: Vector3 = (Vector3.UP - slope).normalized()
	var lean: float = Vector3.UP.angle_to(up)
	if lean > max_lean:
		up = Vector3.UP.slerp(up, max_lean / lean)
	return up

static func map_point(view: MapRoomView, point: Vector3) -> Vector2:
	var cell: Vector3i = view.cell()
	var at: Vector3 = view.segment * point
	return Vector2(cell.x * Grid.SIZE + at.x, -cell.y * Grid.SIZE + at.z)

const SLOPED_BANK: float = 0.25
const STEEP_BANK: float = 0.7
const MAX_BANK_LEAN: float = deg_to_rad(30.0)
const MAX_HEDGE_LEAN: float = deg_to_rad(15.0)

static func fresh_out() -> Dictionary:
	var adds: Array = []
	return {"adds": adds, "depth": 0.0, "missed": false}
