class_name DressingPlan
extends RefCounted

const COLOUR_TOP: float = 2.0
const OFF_AREA_DRAWS: int = 8
const CROWN_SHARES: Array[float] = [0.0, 0.5, 0.8, 0.95]

var rows: Array[DressingRows] = []
var settled: Dictionary[String, Array] = {}
var models: Dictionary[int, int] = {}

static func of_rows(stored: Array[DressingRows], counts: Dictionary[int, int]) -> DressingPlan:
	var plan := DressingPlan.new()
	plan.rows = stored
	plan.models = counts
	for out: DressingRows in stored:
		plan.settled[out.kind] = out.poses(out.own)
	return plan

static func of(facts: DressingSite, groups: Dictionary[String, Array], colour_seed: String, feature: bool) -> DressingPlan:
	var plan := DressingPlan.new()
	var dial: Dictionary = facts.dial
	var dialled: bool = facts.on_dial and not feature
	var extras: Dictionary[String, Array] = {}
	var ranked: Dictionary = {}
	if dialled:
		extras = plan.place_extras(groups, facts, ranked)
	var own: Dictionary[String, Array] = groups.duplicate()
	facts.keep_outs.apply_standing(own, facts.light)
	facts.keep_outs.apply_standing(extras, facts.light)
	var tone_rng := RandomNumberGenerator.new()
	tone_rng.seed = (facts.key + ":rock-tone").hash()
	var tones: Array[Color] = TerrainPlacing.rock_tone(facts.terrain, tone_rng)
	var own_rng := RandomNumberGenerator.new()
	own_rng.seed = (facts.key + colour_seed).hash()
	var extra_rng := RandomNumberGenerator.new()
	extra_rng.seed = (facts.key + ":dial-colours").hash()
	var span: Vector2 = DistanceDial.starts(dial)
	var richest: Dictionary[int, int] = {}
	for kind_class: int in plan.models:
		richest[kind_class] = PiecePlacer.wanted(dial, kind_class, plan.models[kind_class], DistanceDial.RICHEST)
	var kinds: Array = own.keys() + extras.keys().filter(func(kind: String) -> bool: return not own.has(kind))
	for kind: String in kinds:
		var base: int = (own.get(kind, []) as Array).size()
		var raw: Array = (own.get(kind, []) as Array) + (extras.get(kind, []) as Array)
		var placements: Array = raw
		var rock: bool = NatureKit.is_rock(kind, facts.light)
		var hidden: Dictionary[int, bool] = {}
		if not facts.relief.is_empty() or facts.land:
			var heights: Callable = facts.heights if facts.land else Callable()
			placements = settle(raw, facts.relief, kind, facts.edge, facts.relief_scale, heights, facts.light)
			if rock:
				hidden = buried(placements, facts.relief, kind, facts.edge, facts.relief_scale, heights, facts.light)
		if kind.contains(DressingKeepOuts.THROUGH_DECKS):
			placements = placements.map(DressingKeepOuts.raised_mallorn)
		var kept: Array[int] = facts.keep_outs.standing_under_roofs(kind, placements, facts.light)
		var seen: Array[int] = kept.filter(func(i: int) -> bool: return not hidden.has(i))
		var own_kept: int = seen.filter(func(i: int) -> bool: return i < base).size()
		plan.settled[kind] = seen.slice(0, own_kept).map(func(i: int) -> Transform3D: return placements[i])
		var out := DressingRows.new(kind)
		out.own = own_kept
		for i: int in kept:
			var pose: Transform3D = placements[i]
			var tint: Color = TerrainPlacing.weathered(own_rng if i < base else extra_rng)
			if rock:
				tint *= tones[0] if (tone_rng if i < base else extra_rng).randf() < 0.7 else tones[1]
			if hidden.has(i):
				continue
			if i < base:
				var own_class: int = DistanceDial.OFF
				if dialled:
					own_class = PiecePlacer.own_class(dial, kind, raw[i], facts.fixed, facts.counted, facts.light)
				out.append(pose, tint, own_class, 0, 0.0)
			else:
				var rank: Vector2i = ranked[(extras[kind] as Array)[i - base]]
				out.append(pose, tint, rank.x, rank.y, lerpf(span.x, span.y, (float(rank.y) + 0.5) / float(maxi(int(richest.get(rank.x, 1)), 1))))
		plan.rows.append(out)
	return plan

func lay_out(dial: Dictionary, dialled: bool) -> void:
	var tier: String = DistanceDial.tier_of(dial)
	var shown: Dictionary[int, int] = {}
	for kind_class: int in models:
		shown[kind_class] = PiecePlacer.wanted(dial, kind_class, models[kind_class], tier)
	for out: DressingRows in rows:
		out.lay_out(dial, shown, dialled)

func keep_laid() -> void:
	for out: DressingRows in rows:
		out.keep_laid()

func place_extras(groups: Dictionary[String, Array], facts: DressingSite, ranked: Dictionary) -> Dictionary[String, Array]:
	var dial: Dictionary = facts.dial
	var placed: Dictionary[String, Array] = {}
	var own_of: Dictionary[int, Array] = {}
	var taken: Dictionary[int, PiecePlacer.Crowd] = {}
	for kind: String in groups:
		for pose: Transform3D in groups[kind]:
			var kind_class: int = PiecePlacer.class_of(dial, kind, pose, false, facts.counted, facts.light)
			if not PiecePlacer.multiplies(dial, kind_class):
				continue
			if not own_of.has(kind_class):
				own_of[kind_class] = []
				taken[kind_class] = PiecePlacer.Crowd.new()
			if not facts.side.spilled(kind):
				own_of[kind_class].append([kind, pose])
			taken[kind_class].add(pose.origin, PiecePlacer.footprint(kind, pose.basis.get_scale().x, facts.light))
	var rng := RandomNumberGenerator.new()
	var jitter: Vector2 = PiecePlacer.size_jitter(dial)
	var area: ActiveArea = facts.area
	for kind_class: int in own_of:
		var own: Array = own_of[kind_class]
		models[kind_class] = own.size()
		if PiecePlacer.wanted(dial, kind_class, own.size(), DistanceDial.RICHEST) <= 0:
			continue
		rng.seed = (facts.key + ":dial-ranks-v3:%d" % kind_class).hash()
		var reach: float = float(DistanceDial.class_numbers(dial, kind_class).get("reach", 7.0))
		var dart: Callable = func(slot: int, _attempt: int, _start: float) -> Array:
			var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			for _draw: int in range(OFF_AREA_DRAWS):
				if not area.on_area(point) and not area.on_way(point):
					break
				point = Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			var model: Array = own[rng.randi() % own.size()]
			var kind: String = model[0]
			var size: Vector3 = (model[1] as Transform3D).basis.get_scale() * rng.randf_range(jitter.x, jitter.y)
			var yaw: float = rng.randf_range(0.0, TAU)
			return [kind, point, PiecePlacer.footprint(kind, size.x, facts.light), size, yaw, slot]
		var take: Callable = func(d: Array, _start: float, foot: float) -> int:
			var kind: String = d[0]
			var point: Vector3 = d[1]
			if KeptClear.in_wells(facts.wells, point, 0.3):
				return PiecePlacer.AGAIN
			if not facts.side.keeps(kind, point):
				return PiecePlacer.DROP
			var size: Vector3 = d[3]
			if not TerrainPlacing.stands(area, facts.roads, facts.side, kind, point, size, foot, facts.light):
				return PiecePlacer.AGAIN
			var pose := Transform3D(Basis(Vector3.UP, float(d[4])).scaled(size), NatureKit.rooted(kind, point, size.y, facts.light))
			if not placed.has(kind):
				placed[kind] = []
			(placed[kind] as Array).append(pose)
			ranked[pose] = Vector2i(kind_class, int(d[5]))
			return PiecePlacer.TAKEN
		PiecePlacer.extra_ranks(dial, kind_class, own.size(), DistanceDial.RICHEST, taken[kind_class], dart, take)
	return placed

static func settle(placements: Array, relief: PackedFloat32Array, kind: String,
		edge: PackedFloat32Array = PackedFloat32Array(), ground_scale: float = 1.0, heights: Callable = Callable(), light: bool = GraphicsWords.light()) -> Array:
	var stone: bool = NatureKit.is_rock(kind, light)
	var known: bool = NatureKit.has(kind)
	var per: int = 0
	var points := PackedVector3Array()
	for pose: Transform3D in placements:
		var at := Vector3(pose.origin.x, 0.0, pose.origin.z)
		var reach: float = maxf(NatureKit.radius_of(kind, light) * pose.basis.get_scale().x, 0.2) if known else 0.5
		var foot: Array[Vector3] = footprint(at, reach)
		per = foot.size() + 1
		points.append(at)
		points.append_array(PackedVector3Array(foot))
	var ground_at: PackedFloat64Array = grounds(points, relief, edge, ground_scale, heights)
	var out: Array = []
	for i: int in range(placements.size()):
		var pose: Transform3D = placements[i]
		var ground: float = ground_at[i * per]
		var lowest: float = ground
		for k: int in range(1, per):
			lowest = minf(lowest, ground_at[i * per + k])
		var sink: float = (ground - lowest) + (NatureKit.height_of(kind, light) * pose.basis.get_scale().y * 0.25 if stone else 0.0)
		out.append(LandPoints.lay_pose(pose, ground, pose.origin.y - sink))
	return out

static func grounds(points: PackedVector3Array, relief: PackedFloat32Array, edge: PackedFloat32Array, ground_scale: float, heights: Callable) -> PackedFloat64Array:
	if heights.is_valid():
		return heights.call(points)
	var out := PackedFloat64Array()
	out.resize(points.size())
	for i: int in range(points.size()):
		out[i] = GroundHeight.room_ground_at(relief, edge, Vector2(points[i].x, points[i].z) * ground_scale)
	return out

# The stones wholly under the drawn ground: land casts no shadow, so one of these throws its own through the rock
# (FIX.1352). A stone is judged by points over its crown, a half ellipsoid of the model's width, height and depth.
static func buried(placements: Array, relief: PackedFloat32Array, kind: String, edge: PackedFloat32Array,
		ground_scale: float, heights: Callable, light: bool) -> Dictionary[int, bool]:
	var half := Vector2(NatureKit.width_of(kind, light), NatureKit.depth_of(kind, light)) * 0.5
	var tall: float = NatureKit.height_of(kind, light)
	var low: float = NatureKit.base_of(kind, light)
	var middles := PackedVector3Array()
	for pose: Transform3D in placements:
		middles.append(Vector3(pose.origin.x, 0.0, pose.origin.z))
	var middle_at: PackedFloat64Array = grounds(middles, relief, edge, ground_scale, heights)
	var under: Array[int] = []
	var crown := PackedVector3Array()
	var points := PackedVector3Array()
	for i: int in range(placements.size()):
		var pose: Transform3D = placements[i]
		if (pose * Vector3(0.0, low + tall, 0.0)).y > middle_at[i]:
			continue
		under.append(i)
		for share: float in CROWN_SHARES:
			var up: float = low + tall * sqrt(1.0 - share * share)
			for way: Vector3 in FOOT_WAYS:
				var at: Vector3 = pose * Vector3(way.x * half.x * share, up, way.z * half.y * share)
				crown.append(at)
				points.append(Vector3(at.x, 0.0, at.z))
	var out: Dictionary[int, bool] = {}
	if under.is_empty():
		return out
	var ground_at: PackedFloat64Array = grounds(points, relief, edge, ground_scale, heights)
	var per: int = CROWN_SHARES.size() * FOOT_WAYS.size()
	for n: int in range(under.size()):
		var shows: bool = false
		for k: int in range(n * per, (n + 1) * per):
			shows = shows or crown[k].y > ground_at[k]
		if not shows:
			out[under[n]] = true
	return out

static func warm() -> float:
	var site: DressingSite = DressingSite.warm()
	var groups: Dictionary[String, Array] = {"tree_oak": [Transform3D(Basis(), Vector3(6.0, 0.0, 6.0))],
		"rock_small": [Transform3D(Basis(), Vector3(-6.0, 0.0, 5.0))], "fern": [Transform3D(Basis(), Vector3(5.0, 0.0, -6.0))]}
	var plan: DressingPlan = of(site, groups, ":warm", false)
	plan.lay_out(site.dial, site.on_dial)
	var sum: float = 0.0
	for out: DressingRows in plan.rows:
		sum += float(out.count)
	return sum

static func footprint(at: Vector3, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for way: Vector3 in FOOT_WAYS:
		for share: float in FOOT_SHARES:
			out.append(at + way * reach * share)
	return out

const FOOT_SHARES: Array[float] = [0.5, 0.8, 1.0, 1.4142]
const FOOT_WAYS: Array[Vector3] = [
	Vector3(1.0, 0.0, 0.0),
	Vector3(0.7071067811865476, 0.0, 0.7071067811865475),
	Vector3(6.123233995736766e-17, 0.0, 1.0),
	Vector3(-0.7071067811865475, 0.0, 0.7071067811865476),
	Vector3(-1.0, 0.0, 1.2246467991473532e-16),
	Vector3(-0.7071067811865477, 0.0, -0.7071067811865475),
	Vector3(-1.8369701987210297e-16, 0.0, -1.0),
	Vector3(0.7071067811865474, 0.0, -0.7071067811865477)]
