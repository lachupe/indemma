class_name CanopyStand
extends RefCounted
const LapSpy_canopy_stand = preload("res://tools/lap_spy.gd")

const TRUNKS := {Canopy.CLOSED: Vector2i(10, 14), Canopy.SHADED: Vector2i(8, 10)}
const GROWTH := {Canopy.CLOSED: "wood", Canopy.SHADED: "shaded_wood"}
const LONE_GROWTH: String = "lone"
const DEAD_SHARE: float = 0.10

static func dress(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, tier: StringName) -> void:
	LapSpy_canopy_stand.lap("canopy_stand:10")
	if tier == Canopy.LONE:
		LapSpy_canopy_stand.lap("canopy_stand:11")
		dress_lone(groups, site, rng)
		LapSpy_canopy_stand.lap("canopy_stand:12")
		return
	LapSpy_canopy_stand.lap("canopy_stand:13")
	var growth: String = GROWTH[tier]
	LapSpy_canopy_stand.lap("canopy_stand:14")
	var count: Vector2i = TRUNKS[tier]
	LapSpy_canopy_stand.lap("canopy_stand:15")
	var variant: int = clampi(site.variant, 0, NatureKit.FOREST_TREES.size() - 1)
	LapSpy_canopy_stand.lap("canopy_stand:16")
	var species: Array = NatureKit.trial_trees(site.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], site.mood, site.region, site.species)
	LapSpy_canopy_stand.lap("canopy_stand:17")
	var dead: float = DEAD_SHARE if tier == Canopy.CLOSED and site.gnarled else 0.0
	LapSpy_canopy_stand.lap("canopy_stand:18")
	var spots: Array[Vector3] = []
	LapSpy_canopy_stand.lap("canopy_stand:19")
	for sx: float in [-1.0, 1.0]:
		LapSpy_canopy_stand.lap("canopy_stand:20")
		for sz: float in [-1.0, 1.0]:
			LapSpy_canopy_stand.lap("canopy_stand:21")
			for gx: float in [3.6, 6.2]:
				LapSpy_canopy_stand.lap("canopy_stand:22")
				for gz: float in [3.6, 6.2]:
					LapSpy_canopy_stand.lap("canopy_stand:23")
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.5, 0.5)), 0.0, sz * (gz + rng.randf_range(-0.5, 0.5))))
	LapSpy_canopy_stand.lap("canopy_stand:24")
	shuffle(spots, rng)
	LapSpy_canopy_stand.lap("canopy_stand:25")
	var edges: Array[Vector3] = []
	LapSpy_canopy_stand.lap("canopy_stand:26")
	for side: int in site.closed:
		LapSpy_canopy_stand.lap("canopy_stand:27")
		var normal: Vector3 = side_normal(side)
		LapSpy_canopy_stand.lap("canopy_stand:28")
		var along := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_canopy_stand.lap("canopy_stand:29")
		for step: float in ([-1.6, 1.6] if tier == Canopy.CLOSED else [0.0]):
			LapSpy_canopy_stand.lap("canopy_stand:30")
			edges.append(normal * rng.randf_range(6.9, 7.4) + along * (step + rng.randf_range(-0.4, 0.4)))
	LapSpy_canopy_stand.lap("canopy_stand:31")
	var wanted: int = rng.randi_range(count.x, count.y)
	LapSpy_canopy_stand.lap("canopy_stand:32")
	var stood: int = 0
	LapSpy_canopy_stand.lap("canopy_stand:33")
	for i: int in range(edges.size() + spots.size()):
		LapSpy_canopy_stand.lap("canopy_stand:34")
		if stood >= wanted:
			LapSpy_canopy_stand.lap("canopy_stand:35")
			break
		LapSpy_canopy_stand.lap("canopy_stand:36")
		var point: Vector3 = edges[i] if i < edges.size() else spots[i - edges.size()]
		LapSpy_canopy_stand.lap("canopy_stand:37")
		if KeptClear.in_wells(site.wells, point, 0.6):
			LapSpy_canopy_stand.lap("canopy_stand:38")
			continue
		LapSpy_canopy_stand.lap("canopy_stand:39")
		var height: float = TreeHeights.draw(growth, rng)
		LapSpy_canopy_stand.lap("canopy_stand:40")
		var stands: bool = false
		LapSpy_canopy_stand.lap("canopy_stand:41")
		if rng.randf() < dead:
			LapSpy_canopy_stand.lap("canopy_stand:42")
			stands = TerrainPlacing.stand_dead(groups, site, point, height * rng.randf_range(0.6, 0.8), rng.randf_range(0.0, TAU))
		else:
			LapSpy_canopy_stand.lap("canopy_stand:44")
			var kind: String = str(species[rng.randi() % species.size()])
			LapSpy_canopy_stand.lap("canopy_stand:45")
			stands = TerrainPlacing.stand_tall(groups, site, kind, point, height * NatureKit.trial_height(kind) * NatureKit.trial_tall(site.id, site.mood),
				rng.randf_range(0.0, TAU))
		LapSpy_canopy_stand.lap("canopy_stand:47")
		if stands:
			LapSpy_canopy_stand.lap("canopy_stand:48")
			stood += 1
	LapSpy_canopy_stand.lap("canopy_stand:49")
	for i: int in range(4 if tier == Canopy.CLOSED else 3):
		LapSpy_canopy_stand.lap("canopy_stand:50")
		TerrainPlacing.thicket(groups, site, rng, TerrainPlacing.edge_point(rng, site.border_open), 2.0, rng.randi_range(3, 6),
			NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"], 0.6)
	LapSpy_canopy_stand.lap("canopy_stand:52")
	TerrainPlacing.scatter(groups, site, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.28)
	LapSpy_canopy_stand.lap("canopy_stand:53")
	if rng.randf() < 0.6:
		LapSpy_canopy_stand.lap("canopy_stand:54")
		TerrainPlacing.strew(groups, site, "log" if rng.randf() < 0.5 else "log_small", TerrainPlacing.edge_point(rng, site.border_open),
			rng.randf_range(1.8, 2.8), rng.randf_range(0.0, TAU))

static func dress_lone(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator) -> void:
	LapSpy_canopy_stand.lap("canopy_stand:58")
	var places: Array[Vector3] = []
	LapSpy_canopy_stand.lap("canopy_stand:59")
	for side: int in site.closed:
		LapSpy_canopy_stand.lap("canopy_stand:60")
		var normal: Vector3 = side_normal(side)
		LapSpy_canopy_stand.lap("canopy_stand:61")
		places.append(normal * rng.randf_range(6.4, 7.0) + Vector3(-normal.z, 0.0, normal.x) * rng.randf_range(-2.5, 2.5))
	LapSpy_canopy_stand.lap("canopy_stand:62")
	if places.is_empty():
		LapSpy_canopy_stand.lap("canopy_stand:63")
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			LapSpy_canopy_stand.lap("canopy_stand:64")
			places.append(corner * rng.randf_range(5.6, 6.4))
	LapSpy_canopy_stand.lap("canopy_stand:65")
	shuffle(places, rng)
	LapSpy_canopy_stand.lap("canopy_stand:66")
	var one: bool = site.one_tree
	LapSpy_canopy_stand.lap("canopy_stand:67")
	var trees: int = 1 if one else mini(places.size(), rng.randi_range(1, 3))
	LapSpy_canopy_stand.lap("canopy_stand:68")
	var species: Array = NatureKit.trial_trees(site.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], site.mood, site.region, site.species)
	LapSpy_canopy_stand.lap("canopy_stand:69")
	if one:
		LapSpy_canopy_stand.lap("canopy_stand:70")
		stand_named(groups, site, places, str(species[rng.randi() % species.size()]), rng.randf_range(0.0, TAU))
		LapSpy_canopy_stand.lap("canopy_stand:71")
		return
	LapSpy_canopy_stand.lap("canopy_stand:72")
	var stood: int = 0
	LapSpy_canopy_stand.lap("canopy_stand:73")
	for place: Vector3 in places:
		LapSpy_canopy_stand.lap("canopy_stand:74")
		if stood >= trees:
			LapSpy_canopy_stand.lap("canopy_stand:75")
			break
		LapSpy_canopy_stand.lap("canopy_stand:76")
		if KeptClear.in_wells(site.wells, place, 0.6):
			LapSpy_canopy_stand.lap("canopy_stand:77")
			continue
		LapSpy_canopy_stand.lap("canopy_stand:78")
		var kind: String = str(species[rng.randi() % species.size()])
		LapSpy_canopy_stand.lap("canopy_stand:79")
		if TerrainPlacing.stand_tall(groups, site, kind, place, TreeHeights.draw(LONE_GROWTH, rng), rng.randf_range(0.0, TAU)):
			LapSpy_canopy_stand.lap("canopy_stand:80")
			stood += 1

const NAMED_DROP: float = 1.0

static func stand_named(groups: Dictionary[String, Array], site: DressingSite, places: Array[Vector3],
		kind: String, yaw: float) -> void:
	LapSpy_canopy_stand.lap("canopy_stand:86")
	var tries: Array[Vector3] = places.duplicate()
	LapSpy_canopy_stand.lap("canopy_stand:87")
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		LapSpy_canopy_stand.lap("canopy_stand:88")
		tries.append(corner * 6.0)
	LapSpy_canopy_stand.lap("canopy_stand:89")
	var ground: Callable = site.ground
	LapSpy_canopy_stand.lap("canopy_stand:90")
	var floor_: float = float(ground.call(Vector3.ZERO))
	LapSpy_canopy_stand.lap("canopy_stand:91")
	var tall: float = TreeHeights.most(LONE_GROWTH)
	LapSpy_canopy_stand.lap("canopy_stand:92")
	var best: Vector3 = Vector3.INF
	LapSpy_canopy_stand.lap("canopy_stand:93")
	var best_drop: float = INF
	LapSpy_canopy_stand.lap("canopy_stand:94")
	for place: Vector3 in tries:
		LapSpy_canopy_stand.lap("canopy_stand:95")
		if KeptClear.in_wells(site.wells, place, 0.6):
			LapSpy_canopy_stand.lap("canopy_stand:96")
			continue
		LapSpy_canopy_stand.lap("canopy_stand:97")
		var trial: Dictionary[String, Array] = {}
		LapSpy_canopy_stand.lap("canopy_stand:98")
		TerrainPlacing.stand_tall(trial, site, kind, place, tall, yaw)
		LapSpy_canopy_stand.lap("canopy_stand:99")
		site.keep_outs.apply(trial, site.light)
		LapSpy_canopy_stand.lap("canopy_stand:100")
		if (trial.get(kind, []) as Array).is_empty():
			LapSpy_canopy_stand.lap("canopy_stand:101")
			continue
		LapSpy_canopy_stand.lap("canopy_stand:102")
		var drop: float = floor_ - float(ground.call(place))
		LapSpy_canopy_stand.lap("canopy_stand:103")
		if drop < best_drop:
			LapSpy_canopy_stand.lap("canopy_stand:104")
			best = place
			LapSpy_canopy_stand.lap("canopy_stand:105")
			best_drop = drop
		LapSpy_canopy_stand.lap("canopy_stand:106")
		if drop <= NAMED_DROP:
			LapSpy_canopy_stand.lap("canopy_stand:107")
			break
	LapSpy_canopy_stand.lap("canopy_stand:108")
	if best == Vector3.INF:
		LapSpy_canopy_stand.lap("canopy_stand:109")
		return
	LapSpy_canopy_stand.lap("canopy_stand:110")
	var before: int = (groups.get(kind, []) as Array).size()
	LapSpy_canopy_stand.lap("canopy_stand:111")
	if TerrainPlacing.stand_tall(groups, site, kind, best, tall, yaw):
		LapSpy_canopy_stand.lap("canopy_stand:112")
		site.counted.append_array((groups[kind] as Array).slice(before))

static func closed_sides(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array[int]:
	LapSpy_canopy_stand.lap("canopy_stand:115")
	var sides: Array[int] = []
	LapSpy_canopy_stand.lap("canopy_stand:116")
	for side: int in range(4):
		LapSpy_canopy_stand.lap("canopy_stand:117")
		if not KnownWays.shown(catalogue, id, BakedRooms.SIDES[side], knowledge):
			LapSpy_canopy_stand.lap("canopy_stand:118")
			sides.append(side)
	LapSpy_canopy_stand.lap("canopy_stand:119")
	return sides

static func side_normal(side: int) -> Vector3:
	LapSpy_canopy_stand.lap("canopy_stand:122")
	return [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]

static func shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	LapSpy_canopy_stand.lap("canopy_stand:125")
	for i: int in range(items.size() - 1, 0, -1):
		LapSpy_canopy_stand.lap("canopy_stand:126")
		var j: int = rng.randi_range(0, i)
		LapSpy_canopy_stand.lap("canopy_stand:127")
		var swap: Variant = items[i]
		LapSpy_canopy_stand.lap("canopy_stand:128")
		items[i] = items[j]
		LapSpy_canopy_stand.lap("canopy_stand:129")
		items[j] = swap
