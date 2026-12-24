class_name CanopyStand
extends RefCounted

const TRUNKS := {Canopy.CLOSED: Vector2i(10, 14), Canopy.SHADED: Vector2i(8, 10)}
const GROWTH := {Canopy.CLOSED: "wood", Canopy.SHADED: "shaded_wood"}
const LONE_GROWTH: String = "lone"
const DEAD_SHARE: float = 0.10

static func dress(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, tier: StringName) -> void:
	if tier == Canopy.LONE:
		dress_lone(groups, site, rng)
		return
	var growth: String = GROWTH[tier]
	var count: Vector2i = TRUNKS[tier]
	var variant: int = clampi(site.variant, 0, NatureKit.FOREST_TREES.size() - 1)
	var species: Array = NatureKit.trial_trees(site.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], site.mood, site.region, site.species)
	var dead: float = DEAD_SHARE if tier == Canopy.CLOSED and site.gnarled else 0.0
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for gx: float in [3.6, 6.2]:
				for gz: float in [3.6, 6.2]:
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.5, 0.5)), 0.0, sz * (gz + rng.randf_range(-0.5, 0.5))))
	shuffle(spots, rng)
	var edges: Array[Vector3] = []
	for side: int in site.closed:
		var normal: Vector3 = side_normal(side)
		var along := Vector3(-normal.z, 0.0, normal.x)
		for step: float in ([-1.6, 1.6] if tier == Canopy.CLOSED else [0.0]):
			edges.append(normal * rng.randf_range(6.9, 7.4) + along * (step + rng.randf_range(-0.4, 0.4)))
	var wanted: int = rng.randi_range(count.x, count.y)
	var stood: int = 0
	for i: int in range(edges.size() + spots.size()):
		if stood >= wanted:
			break
		var point: Vector3 = edges[i] if i < edges.size() else spots[i - edges.size()]
		if KeptClear.in_wells(site.wells, point, 0.6):
			continue
		var height: float = TreeHeights.draw(growth, rng)
		var stands: bool = false
		if rng.randf() < dead:
			stands = TerrainPlacing.stand_dead(groups, site, point, height * rng.randf_range(0.6, 0.8), rng.randf_range(0.0, TAU))
		else:
			var kind: String = str(species[rng.randi() % species.size()])
			stands = TerrainPlacing.stand_tall(groups, site, kind, point, height * NatureKit.trial_height(kind) * NatureKit.trial_tall(site.id, site.mood),
				rng.randf_range(0.0, TAU))
		if stands:
			stood += 1
	for i: int in range(4 if tier == Canopy.CLOSED else 3):
		TerrainPlacing.thicket(groups, site, rng, TerrainPlacing.edge_point(rng, site.border_open), 2.0, rng.randi_range(3, 6),
			NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"], 0.6)
	TerrainPlacing.scatter(groups, site, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.28)
	if rng.randf() < 0.6:
		TerrainPlacing.strew(groups, site, "log" if rng.randf() < 0.5 else "log_small", TerrainPlacing.edge_point(rng, site.border_open),
			rng.randf_range(1.8, 2.8), rng.randf_range(0.0, TAU))

static func dress_lone(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator) -> void:
	var places: Array[Vector3] = []
	for side: int in site.closed:
		var normal: Vector3 = side_normal(side)
		places.append(normal * rng.randf_range(6.4, 7.0) + Vector3(-normal.z, 0.0, normal.x) * rng.randf_range(-2.5, 2.5))
	if places.is_empty():
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			places.append(corner * rng.randf_range(5.6, 6.4))
	shuffle(places, rng)
	var one: bool = site.one_tree
	var trees: int = 1 if one else mini(places.size(), rng.randi_range(1, 3))
	var species: Array = NatureKit.trial_trees(site.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], site.mood, site.region, site.species)
	if one:
		stand_named(groups, site, places, str(species[rng.randi() % species.size()]), rng.randf_range(0.0, TAU))
		return
	var stood: int = 0
	for place: Vector3 in places:
		if stood >= trees:
			break
		if KeptClear.in_wells(site.wells, place, 0.6):
			continue
		var kind: String = str(species[rng.randi() % species.size()])
		if TerrainPlacing.stand_tall(groups, site, kind, place, TreeHeights.draw(LONE_GROWTH, rng), rng.randf_range(0.0, TAU)):
			stood += 1

const NAMED_DROP: float = 1.0
const NEAR_STEP: float = 0.5
const NEAR_LIMIT: float = 15.0
const ROOM_HALF: float = 7.5

static func stand_named(groups: Dictionary[String, Array], site: DressingSite, places: Array[Vector3],
		kind: String, yaw: float) -> void:
	var tries: Array[Vector3] = places.duplicate()
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		tries.append(corner * 6.0)
	var ground: Callable = site.ground
	var floor_: float = float(ground.call(Vector3.ZERO))
	var tall: float = TreeHeights.most(LONE_GROWTH)
	var best: Vector3 = Vector3.INF
	var best_drop: float = INF
	var roof_took: bool = false
	for place: Vector3 in tries:
		if KeptClear.in_wells(site.wells, place, 0.6):
			continue
		var trial: Dictionary[String, Array] = {}
		TerrainPlacing.stand_tall(trial, site, kind, place, tall, yaw)
		var struck: bool = site.keep_outs.roofed_out(trial, site.light)
		site.keep_outs.apply(trial, site.light)
		if (trial.get(kind, []) as Array).is_empty():
			roof_took = roof_took or struck
			continue
		var drop: float = floor_ - float(ground.call(place))
		if drop < best_drop:
			best = place
			best_drop = drop
		if drop <= NAMED_DROP:
			break
	if best == Vector3.INF and roof_took:
		best = nearest_free(site, kind, places[0], tall, yaw)
		if best != Vector3.INF:
			site.keep_outs.fell_back += 1
	if best == Vector3.INF:
		return
	var before: int = (groups.get(kind, []) as Array).size()
	if TerrainPlacing.stand_tall(groups, site, kind, best, tall, yaw):
		site.counted.append_array((groups[kind] as Array).slice(before))

static func nearest_free(site: DressingSite, kind: String, from: Vector3, tall: float, yaw: float) -> Vector3:
	var floor_: float = float(site.ground.call(Vector3.ZERO))
	for place: Vector3 in near_places(from):
		if KeptClear.in_wells(site.wells, place, 0.6) or floor_ - float(site.ground.call(place)) > NAMED_DROP:
			continue
		var trial: Dictionary[String, Array] = {}
		TerrainPlacing.stand_tall(trial, site, kind, place, tall, yaw)
		site.keep_outs.apply(trial, site.light)
		if not (trial.get(kind, []) as Array).is_empty():
			return place
	return Vector3.INF

static func near_places(from: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for ring: int in range(1, int(NEAR_LIMIT / NEAR_STEP) + 1):
		var radius: float = ring * NEAR_STEP
		var around: int = maxi(8, int(TAU * radius / NEAR_STEP))
		for i: int in range(around):
			var angle: float = TAU * i / around
			var at: Vector3 = from + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if absf(at.x) <= ROOM_HALF and absf(at.z) <= ROOM_HALF:
				out.append(at)
	return out

static func closed_sides(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array[int]:
	var sides: Array[int] = []
	for side: int in range(4):
		if not KnownWays.shown(catalogue, id, BakedRooms.SIDES[side], knowledge):
			sides.append(side)
	return sides

static func side_normal(side: int) -> Vector3:
	return [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]

static func shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap
