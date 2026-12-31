class_name DressingPlan
extends RefCounted
const LapSpy_dressing_plan = preload("res://tools/lap_spy.gd")

const COLOUR_TOP: float = 2.0
const OFF_AREA_DRAWS: int = 8
const CROWN_SHARES: Array[float] = [0.0, 0.5, 0.8, 0.95]

var rows: Array[DressingRows] = []
var settled: Dictionary[String, Array] = {}
var models: Dictionary[int, int] = {}

static func of_rows(stored: Array[DressingRows], counts: Dictionary[int, int]) -> DressingPlan:
	LapSpy_dressing_plan.lap("dressing_plan:13")
	var plan := DressingPlan.new()
	LapSpy_dressing_plan.lap("dressing_plan:14")
	plan.rows = stored
	LapSpy_dressing_plan.lap("dressing_plan:15")
	plan.models = counts
	LapSpy_dressing_plan.lap("dressing_plan:16")
	for out: DressingRows in stored:
		LapSpy_dressing_plan.lap("dressing_plan:17")
		plan.settled[out.kind] = out.poses(out.own)
	LapSpy_dressing_plan.lap("dressing_plan:18")
	return plan

static func of(facts: DressingSite, groups: Dictionary[String, Array], colour_seed: String, feature: bool) -> DressingPlan:
	LapSpy_dressing_plan.lap("dressing_plan:21")
	var plan := DressingPlan.new()
	LapSpy_dressing_plan.lap("dressing_plan:22")
	var dial: Dictionary = facts.dial
	LapSpy_dressing_plan.lap("dressing_plan:23")
	var dialled: bool = facts.on_dial and not feature
	LapSpy_dressing_plan.lap("dressing_plan:24")
	var extras: Dictionary[String, Array] = {}
	LapSpy_dressing_plan.lap("dressing_plan:25")
	var ranked: Dictionary = {}
	LapSpy_dressing_plan.lap("dressing_plan:26")
	if dialled:
		LapSpy_dressing_plan.lap("dressing_plan:27")
		extras = plan.place_extras(groups, facts, ranked)
	LapSpy_dressing_plan.lap("dressing_plan:28")
	var own: Dictionary[String, Array] = groups.duplicate()
	LapSpy_dressing_plan.lap("dressing_plan:29")
	facts.keep_outs.apply_standing(own, facts.light)
	LapSpy_dressing_plan.lap("dressing_plan:30")
	facts.keep_outs.apply_standing(extras, facts.light)
	LapSpy_dressing_plan.lap("dressing_plan:31")
	var tone_rng := RandomNumberGenerator.new()
	LapSpy_dressing_plan.lap("dressing_plan:32")
	tone_rng.seed = (facts.key + ":rock-tone").hash()
	LapSpy_dressing_plan.lap("dressing_plan:33")
	var tones: Array[Color] = TerrainPlacing.rock_tone(facts.terrain, tone_rng)
	LapSpy_dressing_plan.lap("dressing_plan:34")
	var own_rng := RandomNumberGenerator.new()
	LapSpy_dressing_plan.lap("dressing_plan:35")
	own_rng.seed = (facts.key + colour_seed).hash()
	LapSpy_dressing_plan.lap("dressing_plan:36")
	var extra_rng := RandomNumberGenerator.new()
	LapSpy_dressing_plan.lap("dressing_plan:37")
	extra_rng.seed = (facts.key + ":dial-colours").hash()
	LapSpy_dressing_plan.lap("dressing_plan:38")
	var span: Vector2 = DistanceDial.starts(dial)
	LapSpy_dressing_plan.lap("dressing_plan:39")
	var richest: Dictionary[int, int] = {}
	LapSpy_dressing_plan.lap("dressing_plan:40")
	for kind_class: int in plan.models:
		LapSpy_dressing_plan.lap("dressing_plan:41")
		richest[kind_class] = PiecePlacer.wanted(dial, kind_class, plan.models[kind_class], DistanceDial.RICHEST)
	LapSpy_dressing_plan.lap("dressing_plan:42")
	var kinds: Array = own.keys() + extras.keys().filter(func(kind: String) -> bool: return not own.has(kind))
	LapSpy_dressing_plan.lap("dressing_plan:43")
	for kind: String in kinds:
		LapSpy_dressing_plan.lap("dressing_plan:44")
		var base: int = (own.get(kind, []) as Array).size()
		LapSpy_dressing_plan.lap("dressing_plan:45")
		var raw: Array = (own.get(kind, []) as Array) + (extras.get(kind, []) as Array)
		LapSpy_dressing_plan.lap("dressing_plan:46")
		var placements: Array = raw
		LapSpy_dressing_plan.lap("dressing_plan:47")
		var rock: bool = NatureKit.is_rock(kind, facts.light)
		LapSpy_dressing_plan.lap("dressing_plan:48")
		var hidden: Dictionary[int, bool] = {}
		LapSpy_dressing_plan.lap("dressing_plan:49")
		if not facts.relief.is_empty() or facts.land:
			LapSpy_dressing_plan.lap("dressing_plan:50")
			var heights: Callable = facts.heights if facts.land else Callable()
			LapSpy_dressing_plan.lap("dressing_plan:51")
			placements = settle(raw, facts.relief, kind, facts.edge, facts.relief_scale, heights, facts.light)
			LapSpy_dressing_plan.lap("dressing_plan:52")
			if rock:
				LapSpy_dressing_plan.lap("dressing_plan:53")
				hidden = buried(placements, facts.relief, kind, facts.edge, facts.relief_scale, heights, facts.light)
		LapSpy_dressing_plan.lap("dressing_plan:54")
		var kept: Array[int] = facts.keep_outs.standing_under_roofs(kind, placements, facts.light)
		LapSpy_dressing_plan.lap("dressing_plan:55")
		var seen: Array[int] = kept.filter(func(i: int) -> bool: return not hidden.has(i))
		LapSpy_dressing_plan.lap("dressing_plan:56")
		var own_kept: int = seen.filter(func(i: int) -> bool: return i < base).size()
		LapSpy_dressing_plan.lap("dressing_plan:57")
		plan.settled[kind] = seen.slice(0, own_kept).map(func(i: int) -> Transform3D: return placements[i])
		LapSpy_dressing_plan.lap("dressing_plan:58")
		var out := DressingRows.new(kind)
		LapSpy_dressing_plan.lap("dressing_plan:59")
		out.own = own_kept
		LapSpy_dressing_plan.lap("dressing_plan:60")
		for i: int in kept:
			LapSpy_dressing_plan.lap("dressing_plan:61")
			var pose: Transform3D = placements[i]
			LapSpy_dressing_plan.lap("dressing_plan:62")
			var tint: Color = TerrainPlacing.weathered(own_rng if i < base else extra_rng)
			LapSpy_dressing_plan.lap("dressing_plan:63")
			if rock:
				LapSpy_dressing_plan.lap("dressing_plan:64")
				tint *= tones[0] if (tone_rng if i < base else extra_rng).randf() < 0.7 else tones[1]
			LapSpy_dressing_plan.lap("dressing_plan:65")
			if hidden.has(i):
				LapSpy_dressing_plan.lap("dressing_plan:66")
				continue
			LapSpy_dressing_plan.lap("dressing_plan:67")
			if i < base:
				LapSpy_dressing_plan.lap("dressing_plan:68")
				var own_class: int = DistanceDial.OFF
				LapSpy_dressing_plan.lap("dressing_plan:69")
				if dialled:
					LapSpy_dressing_plan.lap("dressing_plan:70")
					own_class = PiecePlacer.own_class(dial, kind, raw[i], facts.fixed, facts.counted, facts.light)
				LapSpy_dressing_plan.lap("dressing_plan:71")
				out.append(pose, tint, own_class, 0, 0.0)
			else:
				LapSpy_dressing_plan.lap("dressing_plan:73")
				var rank: Vector2i = ranked[(extras[kind] as Array)[i - base]]
				LapSpy_dressing_plan.lap("dressing_plan:74")
				out.append(pose, tint, rank.x, rank.y, lerpf(span.x, span.y, (float(rank.y) + 0.5) / float(maxi(int(richest.get(rank.x, 1)), 1))))
		LapSpy_dressing_plan.lap("dressing_plan:75")
		plan.rows.append(out)
	LapSpy_dressing_plan.lap("dressing_plan:76")
	return plan

func lay_out(dial: Dictionary, dialled: bool) -> void:
	LapSpy_dressing_plan.lap("dressing_plan:79")
	var tier: String = DistanceDial.tier_of(dial)
	LapSpy_dressing_plan.lap("dressing_plan:80")
	var shown: Dictionary[int, int] = {}
	LapSpy_dressing_plan.lap("dressing_plan:81")
	for kind_class: int in models:
		LapSpy_dressing_plan.lap("dressing_plan:82")
		shown[kind_class] = PiecePlacer.wanted(dial, kind_class, models[kind_class], tier)
	LapSpy_dressing_plan.lap("dressing_plan:83")
	for out: DressingRows in rows:
		LapSpy_dressing_plan.lap("dressing_plan:84")
		out.lay_out(dial, shown, dialled)

func keep_laid() -> void:
	LapSpy_dressing_plan.lap("dressing_plan:87")
	for out: DressingRows in rows:
		LapSpy_dressing_plan.lap("dressing_plan:88")
		out.keep_laid()

func place_extras(groups: Dictionary[String, Array], facts: DressingSite, ranked: Dictionary) -> Dictionary[String, Array]:
	LapSpy_dressing_plan.lap("dressing_plan:91")
	var dial: Dictionary = facts.dial
	LapSpy_dressing_plan.lap("dressing_plan:92")
	var placed: Dictionary[String, Array] = {}
	LapSpy_dressing_plan.lap("dressing_plan:93")
	var own_of: Dictionary[int, Array] = {}
	LapSpy_dressing_plan.lap("dressing_plan:94")
	var taken: Dictionary[int, PiecePlacer.Crowd] = {}
	LapSpy_dressing_plan.lap("dressing_plan:95")
	for kind: String in groups:
		LapSpy_dressing_plan.lap("dressing_plan:96")
		for pose: Transform3D in groups[kind]:
			LapSpy_dressing_plan.lap("dressing_plan:97")
			var kind_class: int = PiecePlacer.class_of(dial, kind, pose, false, facts.counted, facts.light)
			LapSpy_dressing_plan.lap("dressing_plan:98")
			if not PiecePlacer.multiplies(dial, kind_class):
				LapSpy_dressing_plan.lap("dressing_plan:99")
				continue
			LapSpy_dressing_plan.lap("dressing_plan:100")
			if not own_of.has(kind_class):
				LapSpy_dressing_plan.lap("dressing_plan:101")
				own_of[kind_class] = []
				LapSpy_dressing_plan.lap("dressing_plan:102")
				taken[kind_class] = PiecePlacer.Crowd.new()
			LapSpy_dressing_plan.lap("dressing_plan:103")
			if not facts.side.spilled(kind):
				LapSpy_dressing_plan.lap("dressing_plan:104")
				own_of[kind_class].append([kind, pose])
			LapSpy_dressing_plan.lap("dressing_plan:105")
			taken[kind_class].add(pose.origin, PiecePlacer.footprint(kind, pose.basis.get_scale().x, facts.light))
	LapSpy_dressing_plan.lap("dressing_plan:106")
	var rng := RandomNumberGenerator.new()
	LapSpy_dressing_plan.lap("dressing_plan:107")
	var jitter: Vector2 = PiecePlacer.size_jitter(dial)
	LapSpy_dressing_plan.lap("dressing_plan:108")
	var area: ActiveArea = facts.area
	LapSpy_dressing_plan.lap("dressing_plan:109")
	for kind_class: int in own_of:
		LapSpy_dressing_plan.lap("dressing_plan:110")
		var own: Array = own_of[kind_class]
		LapSpy_dressing_plan.lap("dressing_plan:111")
		models[kind_class] = own.size()
		LapSpy_dressing_plan.lap("dressing_plan:112")
		if PiecePlacer.wanted(dial, kind_class, own.size(), DistanceDial.RICHEST) <= 0:
			LapSpy_dressing_plan.lap("dressing_plan:113")
			continue
		LapSpy_dressing_plan.lap("dressing_plan:114")
		rng.seed = (facts.key + ":dial-ranks-v3:%d" % kind_class).hash()
		LapSpy_dressing_plan.lap("dressing_plan:115")
		var reach: float = float(DistanceDial.class_numbers(dial, kind_class).get("reach", 7.0))
		LapSpy_dressing_plan.lap("dressing_plan:116")
		var dart: Callable = func(slot: int, _attempt: int, _start: float) -> Array:
			LapSpy_dressing_plan.lap("dressing_plan:117")
			var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			LapSpy_dressing_plan.lap("dressing_plan:118")
			for _draw: int in range(OFF_AREA_DRAWS):
				LapSpy_dressing_plan.lap("dressing_plan:119")
				if not area.on_area(point) and not area.on_way(point):
					LapSpy_dressing_plan.lap("dressing_plan:120")
					break
				LapSpy_dressing_plan.lap("dressing_plan:121")
				point = Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			LapSpy_dressing_plan.lap("dressing_plan:122")
			var model: Array = own[rng.randi() % own.size()]
			LapSpy_dressing_plan.lap("dressing_plan:123")
			var kind: String = model[0]
			LapSpy_dressing_plan.lap("dressing_plan:124")
			var size: Vector3 = (model[1] as Transform3D).basis.get_scale() * rng.randf_range(jitter.x, jitter.y)
			LapSpy_dressing_plan.lap("dressing_plan:125")
			var yaw: float = rng.randf_range(0.0, TAU)
			LapSpy_dressing_plan.lap("dressing_plan:126")
			return [kind, point, PiecePlacer.footprint(kind, size.x, facts.light), size, yaw, slot]
		LapSpy_dressing_plan.lap("dressing_plan:127")
		var take: Callable = func(d: Array, _start: float, foot: float) -> int:
			LapSpy_dressing_plan.lap("dressing_plan:128")
			var kind: String = d[0]
			LapSpy_dressing_plan.lap("dressing_plan:129")
			var point: Vector3 = d[1]
			LapSpy_dressing_plan.lap("dressing_plan:130")
			if KeptClear.in_wells(facts.wells, point, 0.3):
				LapSpy_dressing_plan.lap("dressing_plan:131")
				return PiecePlacer.AGAIN
			LapSpy_dressing_plan.lap("dressing_plan:132")
			if not facts.side.keeps(kind, point):
				LapSpy_dressing_plan.lap("dressing_plan:133")
				return PiecePlacer.DROP
			LapSpy_dressing_plan.lap("dressing_plan:134")
			var size: Vector3 = d[3]
			LapSpy_dressing_plan.lap("dressing_plan:135")
			if not TerrainPlacing.stands(area, facts.roads, facts.side, kind, point, size, foot, facts.light):
				LapSpy_dressing_plan.lap("dressing_plan:136")
				return PiecePlacer.AGAIN
			LapSpy_dressing_plan.lap("dressing_plan:137")
			var pose := Transform3D(Basis(Vector3.UP, float(d[4])).scaled(size), NatureKit.rooted(kind, point, size.y, facts.light))
			LapSpy_dressing_plan.lap("dressing_plan:138")
			if not placed.has(kind):
				LapSpy_dressing_plan.lap("dressing_plan:139")
				placed[kind] = []
			LapSpy_dressing_plan.lap("dressing_plan:140")
			(placed[kind] as Array).append(pose)
			LapSpy_dressing_plan.lap("dressing_plan:141")
			ranked[pose] = Vector2i(kind_class, int(d[5]))
			LapSpy_dressing_plan.lap("dressing_plan:142")
			return PiecePlacer.TAKEN
		LapSpy_dressing_plan.lap("dressing_plan:143")
		PiecePlacer.extra_ranks(dial, kind_class, own.size(), DistanceDial.RICHEST, taken[kind_class], dart, take)
	LapSpy_dressing_plan.lap("dressing_plan:144")
	return placed

static func settle(placements: Array, relief: PackedFloat32Array, kind: String,
		edge: PackedFloat32Array = PackedFloat32Array(), ground_scale: float = 1.0, heights: Callable = Callable(), light: bool = GraphicsWords.light()) -> Array:
	LapSpy_dressing_plan.lap("dressing_plan:148")
	var stone: bool = NatureKit.is_rock(kind, light)
	LapSpy_dressing_plan.lap("dressing_plan:149")
	var known: bool = NatureKit.has(kind)
	LapSpy_dressing_plan.lap("dressing_plan:150")
	var per: int = 0
	LapSpy_dressing_plan.lap("dressing_plan:151")
	var points := PackedVector3Array()
	LapSpy_dressing_plan.lap("dressing_plan:152")
	for pose: Transform3D in placements:
		LapSpy_dressing_plan.lap("dressing_plan:153")
		var at := Vector3(pose.origin.x, 0.0, pose.origin.z)
		LapSpy_dressing_plan.lap("dressing_plan:154")
		var reach: float = maxf(NatureKit.radius_of(kind, light) * pose.basis.get_scale().x, 0.2) if known else 0.5
		LapSpy_dressing_plan.lap("dressing_plan:155")
		var foot: Array[Vector3] = footprint(at, reach)
		LapSpy_dressing_plan.lap("dressing_plan:156")
		per = foot.size() + 1
		LapSpy_dressing_plan.lap("dressing_plan:157")
		points.append(at)
		LapSpy_dressing_plan.lap("dressing_plan:158")
		points.append_array(PackedVector3Array(foot))
	LapSpy_dressing_plan.lap("dressing_plan:159")
	var ground_at: PackedFloat64Array = grounds(points, relief, edge, ground_scale, heights)
	LapSpy_dressing_plan.lap("dressing_plan:160")
	var out: Array = []
	LapSpy_dressing_plan.lap("dressing_plan:161")
	for i: int in range(placements.size()):
		LapSpy_dressing_plan.lap("dressing_plan:162")
		var pose: Transform3D = placements[i]
		LapSpy_dressing_plan.lap("dressing_plan:163")
		var ground: float = ground_at[i * per]
		LapSpy_dressing_plan.lap("dressing_plan:164")
		var lowest: float = ground
		LapSpy_dressing_plan.lap("dressing_plan:165")
		for k: int in range(1, per):
			LapSpy_dressing_plan.lap("dressing_plan:166")
			lowest = minf(lowest, ground_at[i * per + k])
		LapSpy_dressing_plan.lap("dressing_plan:167")
		var sink: float = (ground - lowest) + (NatureKit.height_of(kind, light) * pose.basis.get_scale().y * 0.25 if stone else 0.0)
		LapSpy_dressing_plan.lap("dressing_plan:168")
		out.append(LandPoints.lay_pose(pose, ground, pose.origin.y - sink))
	LapSpy_dressing_plan.lap("dressing_plan:169")
	return out

static func grounds(points: PackedVector3Array, relief: PackedFloat32Array, edge: PackedFloat32Array, ground_scale: float, heights: Callable) -> PackedFloat64Array:
	LapSpy_dressing_plan.lap("dressing_plan:172")
	if heights.is_valid():
		LapSpy_dressing_plan.lap("dressing_plan:173")
		return heights.call(points)
	LapSpy_dressing_plan.lap("dressing_plan:174")
	var out := PackedFloat64Array()
	LapSpy_dressing_plan.lap("dressing_plan:175")
	out.resize(points.size())
	LapSpy_dressing_plan.lap("dressing_plan:176")
	for i: int in range(points.size()):
		LapSpy_dressing_plan.lap("dressing_plan:177")
		out[i] = GroundHeight.room_ground_at(relief, edge, Vector2(points[i].x, points[i].z) * ground_scale)
	LapSpy_dressing_plan.lap("dressing_plan:178")
	return out

# The stones wholly under the drawn ground: land casts no shadow, so one of these throws its own through the rock
# (FIX.1352). A stone is judged by points over its crown, a half ellipsoid of the model's width, height and depth.
static func buried(placements: Array, relief: PackedFloat32Array, kind: String, edge: PackedFloat32Array,
		ground_scale: float, heights: Callable, light: bool) -> Dictionary[int, bool]:
	LapSpy_dressing_plan.lap("dressing_plan:184")
	var half := Vector2(NatureKit.width_of(kind, light), NatureKit.depth_of(kind, light)) * 0.5
	LapSpy_dressing_plan.lap("dressing_plan:185")
	var tall: float = NatureKit.height_of(kind, light)
	LapSpy_dressing_plan.lap("dressing_plan:186")
	var low: float = NatureKit.base_of(kind, light)
	LapSpy_dressing_plan.lap("dressing_plan:187")
	var middles := PackedVector3Array()
	LapSpy_dressing_plan.lap("dressing_plan:188")
	for pose: Transform3D in placements:
		LapSpy_dressing_plan.lap("dressing_plan:189")
		middles.append(Vector3(pose.origin.x, 0.0, pose.origin.z))
	LapSpy_dressing_plan.lap("dressing_plan:190")
	var middle_at: PackedFloat64Array = grounds(middles, relief, edge, ground_scale, heights)
	LapSpy_dressing_plan.lap("dressing_plan:191")
	var under: Array[int] = []
	LapSpy_dressing_plan.lap("dressing_plan:192")
	var crown := PackedVector3Array()
	LapSpy_dressing_plan.lap("dressing_plan:193")
	var points := PackedVector3Array()
	LapSpy_dressing_plan.lap("dressing_plan:194")
	for i: int in range(placements.size()):
		LapSpy_dressing_plan.lap("dressing_plan:195")
		var pose: Transform3D = placements[i]
		LapSpy_dressing_plan.lap("dressing_plan:196")
		if (pose * Vector3(0.0, low + tall, 0.0)).y > middle_at[i]:
			LapSpy_dressing_plan.lap("dressing_plan:197")
			continue
		LapSpy_dressing_plan.lap("dressing_plan:198")
		under.append(i)
		LapSpy_dressing_plan.lap("dressing_plan:199")
		for share: float in CROWN_SHARES:
			LapSpy_dressing_plan.lap("dressing_plan:200")
			var up: float = low + tall * sqrt(1.0 - share * share)
			LapSpy_dressing_plan.lap("dressing_plan:201")
			for way: Vector3 in FOOT_WAYS:
				LapSpy_dressing_plan.lap("dressing_plan:202")
				var at: Vector3 = pose * Vector3(way.x * half.x * share, up, way.z * half.y * share)
				LapSpy_dressing_plan.lap("dressing_plan:203")
				crown.append(at)
				LapSpy_dressing_plan.lap("dressing_plan:204")
				points.append(Vector3(at.x, 0.0, at.z))
	LapSpy_dressing_plan.lap("dressing_plan:205")
	var out: Dictionary[int, bool] = {}
	LapSpy_dressing_plan.lap("dressing_plan:206")
	if under.is_empty():
		LapSpy_dressing_plan.lap("dressing_plan:207")
		return out
	LapSpy_dressing_plan.lap("dressing_plan:208")
	var ground_at: PackedFloat64Array = grounds(points, relief, edge, ground_scale, heights)
	LapSpy_dressing_plan.lap("dressing_plan:209")
	var per: int = CROWN_SHARES.size() * FOOT_WAYS.size()
	LapSpy_dressing_plan.lap("dressing_plan:210")
	for n: int in range(under.size()):
		LapSpy_dressing_plan.lap("dressing_plan:211")
		var shows: bool = false
		LapSpy_dressing_plan.lap("dressing_plan:212")
		for k: int in range(n * per, (n + 1) * per):
			LapSpy_dressing_plan.lap("dressing_plan:213")
			shows = shows or crown[k].y > ground_at[k]
		LapSpy_dressing_plan.lap("dressing_plan:214")
		if not shows:
			LapSpy_dressing_plan.lap("dressing_plan:215")
			out[under[n]] = true
	LapSpy_dressing_plan.lap("dressing_plan:216")
	return out

static func warm() -> float:
	LapSpy_dressing_plan.lap("dressing_plan:219")
	var site: DressingSite = DressingSite.warm()
	LapSpy_dressing_plan.lap("dressing_plan:220")
	var groups: Dictionary[String, Array] = {"tree_oak": [Transform3D(Basis(), Vector3(6.0, 0.0, 6.0))],
		"rock_small": [Transform3D(Basis(), Vector3(-6.0, 0.0, 5.0))], "fern": [Transform3D(Basis(), Vector3(5.0, 0.0, -6.0))]}
	LapSpy_dressing_plan.lap("dressing_plan:222")
	var plan: DressingPlan = of(site, groups, ":warm", false)
	LapSpy_dressing_plan.lap("dressing_plan:223")
	plan.lay_out(site.dial, site.on_dial)
	LapSpy_dressing_plan.lap("dressing_plan:224")
	var sum: float = 0.0
	LapSpy_dressing_plan.lap("dressing_plan:225")
	for out: DressingRows in plan.rows:
		LapSpy_dressing_plan.lap("dressing_plan:226")
		sum += float(out.count)
	LapSpy_dressing_plan.lap("dressing_plan:227")
	return sum

static func footprint(at: Vector3, reach: float) -> Array[Vector3]:
	LapSpy_dressing_plan.lap("dressing_plan:230")
	var out: Array[Vector3] = []
	LapSpy_dressing_plan.lap("dressing_plan:231")
	for way: Vector3 in FOOT_WAYS:
		LapSpy_dressing_plan.lap("dressing_plan:232")
		for share: float in FOOT_SHARES:
			LapSpy_dressing_plan.lap("dressing_plan:233")
			out.append(at + way * reach * share)
	LapSpy_dressing_plan.lap("dressing_plan:234")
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
