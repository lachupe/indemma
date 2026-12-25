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
const BAND_FILLET := Vector2(5.5, 7.0)
const BAND_SLOPE_BED: float = 0.15
const BAND_HILL_DROP: float = 1.2
const BAND_SHADOWED: Array[String] = ["body", "boulder", "big", "tree", "hedge_tree", "outlier_tree"]
const BAND_FLAT: Array[String] = ["rock_flat", "grey_slab", "grey_boulder", "scree", "slab", "rock_small_flat", "rock_shelf",
	"slab_grass", "cathead_a", "rock_ledge", "rock_slice", "stones", "pebble_f", "pebble_g", "pebble_j"]

static func style_tall(style: Dictionary) -> float:
	var height: Variant = style.get("height", null)
	if height is float or height is int:
		return clampf(float(height), 0.4, 2.0)
	return 0.65 if str(height) == "low" else 1.4 if str(height) == "high" else 1.0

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

const BEYOND_ALONG := Vector2(10.0, 2.0)
const BEYOND_OUT: Array[float] = [0.0, 1.0, 2.0, 3.2]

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

static func band_curve(ctx: Dictionary, along: float) -> Vector2:
	var fillet: Vector2 = band_fillet(ctx, along)
	if not ctx.has("line"):
		return fillet
	var step: float = 0.25
	return fillet + Vector2(band_line(ctx, along), (band_line(ctx, along + step) - band_line(ctx, along - step)) / (2.0 * step))

const BAND_LINE_MOST: float = 4.8
const BAND_LINE_LAND: float = 0.5
const BAND_LINE_TAPER: float = 3.0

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
