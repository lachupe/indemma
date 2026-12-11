class_name DressingPlan
extends RefCounted

const COLOUR_TOP: float = 2.0
const OFF_AREA_DRAWS: int = 8

var rows: Array[DressingRows] = []
var settled: Dictionary[String, Array] = {}
var models: Dictionary[int, int] = {}

static func of(facts: RoomDressingFacts, groups: Dictionary[String, Array], colour_seed: String, feature: bool) -> DressingPlan:
	var plan := DressingPlan.new()
	var dial: Dictionary = facts.dial
	var dialled: bool = facts.on_dial and not feature
	var extras: Dictionary[String, Array] = {}
	var ranked: Dictionary = {}
	if dialled:
		extras = plan.place_extras(groups, facts, ranked)
	var own: Dictionary[String, Array] = groups.duplicate()
	facts.keep_outs.apply(own)
	facts.keep_outs.apply(extras)
	var tone_rng := RandomNumberGenerator.new()
	tone_rng.seed = (facts.key + ":rock-tone").hash()
	var tones: Array[Color] = TerrainDressing.rock_tone(facts.terrain, tone_rng)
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
		if not facts.relief.is_empty() or facts.land:
			placements = settle(raw, facts.relief, kind, facts.edge, facts.relief_scale, facts.heights if facts.land else Callable())
		plan.settled[kind] = placements.slice(0, base)
		var rock: bool = NatureKit.is_rock(kind)
		var out := DressingRows.new(kind)
		out.own = base
		for i: int in range(placements.size()):
			var pose: Transform3D = placements[i]
			var tint: Color = TerrainDressing.weathered(own_rng if i < base else extra_rng)
			if rock:
				tint *= tones[0] if (tone_rng if i < base else extra_rng).randf() < 0.7 else tones[1]
			if i < base:
				var own_class: int = DistanceDial.OFF
				if dialled:
					own_class = PiecePlacer.own_class(dial, kind, raw[i], facts.fixed, facts.counted)
				out.append(pose, tint, own_class, 0, 0.0)
			else:
				var rank: Vector2i = ranked[(extras[kind] as Array)[i - base]]
				out.append(pose, tint, rank.x, rank.y, lerpf(span.x, span.y, (float(rank.y) + 0.5) / float(maxi(int(richest.get(rank.x, 1)), 1))))
		plan.rows.append(out)
	return plan

func lay_out(facts: RoomDressingFacts, feature: bool) -> void:
	var shown: Dictionary[int, int] = {}
	for kind_class: int in models:
		shown[kind_class] = PiecePlacer.wanted(facts.dial, kind_class, models[kind_class], facts.tier)
	for out: DressingRows in rows:
		out.lay_out(facts.dial, shown, facts.on_dial and not feature)

func place_extras(groups: Dictionary[String, Array], facts: RoomDressingFacts, ranked: Dictionary) -> Dictionary[String, Array]:
	var dial: Dictionary = facts.dial
	var placed: Dictionary[String, Array] = {}
	var own_of: Dictionary[int, Array] = {}
	var taken: Dictionary[int, PiecePlacer.Crowd] = {}
	for kind: String in groups:
		for pose: Transform3D in groups[kind]:
			var kind_class: int = PiecePlacer.class_of(dial, kind, pose, false, facts.counted)
			if not PiecePlacer.multiplies(dial, kind_class):
				continue
			if not own_of.has(kind_class):
				own_of[kind_class] = []
				taken[kind_class] = PiecePlacer.Crowd.new()
			if not facts.side.spilled(kind):
				own_of[kind_class].append([kind, pose])
			taken[kind_class].add(pose.origin, PiecePlacer.footprint(kind, pose.basis.get_scale().x))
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
			return [kind, point, PiecePlacer.footprint(kind, size.x), size, yaw, slot]
		var take: Callable = func(d: Array, _start: float, foot: float) -> int:
			var kind: String = d[0]
			var point: Vector3 = d[1]
			if RoomExits.in_wells(facts.wells, point, 0.3):
				return PiecePlacer.AGAIN
			if not facts.side.keeps(kind, point):
				return PiecePlacer.DROP
			var size: Vector3 = d[3]
			if not TerrainDressing.stands(area, facts.roads, facts.side, kind, point, size, foot):
				return PiecePlacer.AGAIN
			var pose := Transform3D(Basis(Vector3.UP, float(d[4])).scaled(size), point)
			if not placed.has(kind):
				placed[kind] = []
			(placed[kind] as Array).append(pose)
			ranked[pose] = Vector2i(kind_class, int(d[5]))
			return PiecePlacer.TAKEN
		PiecePlacer.extra_ranks(dial, kind_class, own.size(), DistanceDial.RICHEST, taken[kind_class], dart, take)
	return placed

static func settle(placements: Array, relief: PackedFloat32Array, kind: String,
		edge: PackedFloat32Array = PackedFloat32Array(), ground_scale: float = 1.0, heights: Callable = Callable()) -> Array:
	var stone: bool = NatureKit.is_rock(kind)
	var known: bool = NatureKit.has(kind)
	var per: int = 0
	var points := PackedVector3Array()
	for pose: Transform3D in placements:
		var at := Vector3(pose.origin.x, 0.0, pose.origin.z)
		var reach: float = maxf(NatureKit.radius_of(kind) * pose.basis.get_scale().x, 0.2) if known else 0.5
		var foot: Array[Vector3] = RoomBorders.footprint(at, reach)
		per = foot.size() + 1
		points.append(at)
		points.append_array(PackedVector3Array(foot))
	var ground_at := PackedFloat64Array()
	if heights.is_valid():
		ground_at = heights.call(points)
	else:
		ground_at.resize(points.size())
		for i: int in range(points.size()):
			ground_at[i] = GroundHeight.room_ground_at(relief, edge, Vector2(points[i].x, points[i].z) * ground_scale)
	var out: Array = []
	for i: int in range(placements.size()):
		var pose: Transform3D = placements[i]
		var ground: float = ground_at[i * per]
		var lowest: float = ground
		for k: int in range(1, per):
			lowest = minf(lowest, ground_at[i * per + k])
		var sink: float = (ground - lowest) + (NatureKit.height_of(kind) * pose.basis.get_scale().y * 0.25 if stone else 0.0)
		out.append(Placement.lay_pose(pose, ground, pose.origin.y - sink))
	return out

static func warm() -> float:
	var facts := RoomDressingFacts.new()
	facts.key = "warm:dressing"
	facts.terrain = "FOREST"
	facts.dial = DistanceDial.numbers()
	facts.on_dial = DistanceDial.on(facts.dial)
	facts.tier = DistanceDial.RICHEST
	var doors: Array[Vector3] = []
	facts.area = ActiveArea.outdoor(Vector3.ZERO, doors)
	facts.side = SideDressing.Wood.new()
	facts.keep_outs = DressingKeepOuts.new()
	var hills := PackedFloat32Array()
	hills.resize(ReliefMaths.LIFT_AT + 10)
	hills.fill(0.2)
	facts.relief = hills
	var groups: Dictionary[String, Array] = {"tree_oak": [Transform3D(Basis(), Vector3(6.0, 0.0, 6.0))],
		"rock_small": [Transform3D(Basis(), Vector3(-6.0, 0.0, 5.0))], "fern": [Transform3D(Basis(), Vector3(5.0, 0.0, -6.0))]}
	var plan: DressingPlan = of(facts, groups, ":warm", false)
	plan.lay_out(facts, false)
	var sum: float = 0.0
	for out: DressingRows in plan.rows:
		sum += float(out.count)
	return sum
