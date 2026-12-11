class_name CanopyWood
extends RefCounted

const TRUNKS := {Canopy.CLOSED: Vector2i(10, 14), Canopy.SHADED: Vector2i(8, 10)}
const TALL := {Canopy.CLOSED: Vector2(9.0, 13.0), Canopy.SHADED: Vector2(8.0, 12.0)}
const LONE_TALL := Vector2(11.0, 14.0)
const CROWN_HIGH := Vector2(8.2, 10.2)
const DEAD_SHARE: float = 0.10

static func dress(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue,
		tier: StringName) -> void:
	if tier == Canopy.LONE:
		dress_lone(groups, room, rng, catalogue)
		return
	var tall: Vector2 = TALL[tier]
	var count: Vector2i = TRUNKS[tier]
	var variant: int = clampi(room.variant, 0, NatureKit.FOREST_TREES.size() - 1)
	var species: Array = NatureKit.trial_trees(room.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], room.tree_mood, room.region, room.tree_species)
	var dead: float = DEAD_SHARE if tier == Canopy.CLOSED and BakedRooms.flag(catalogue, room.id, "gnarled") else 0.0
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for gx: float in [3.6, 6.2]:
				for gz: float in [3.6, 6.2]:
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.5, 0.5)), 0.0, sz * (gz + rng.randf_range(-0.5, 0.5))))
	shuffle(spots, rng)
	var edges: Array[Vector3] = []
	for side: int in closed_sides(room, catalogue):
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
		if RoomExits.in_stairwell(room, point, 0.6):
			continue
		var height: float = rng.randf_range(tall.x, tall.y)
		var stands: bool = false
		if rng.randf() < dead:
			stands = TerrainDressing.stand_dead(groups, point, height * rng.randf_range(0.6, 0.8), rng.randf_range(0.0, TAU))
		else:
			var kind: String = str(species[rng.randi() % species.size()])
			stands = TerrainDressing.stand_tall(groups, kind, point, height * NatureKit.trial_height(kind) * NatureKit.trial_tall(room.id, room.tree_mood),
				rng.randf_range(0.0, TAU))
		if stands:
			stood += 1
	for i: int in range(4 if tier == Canopy.CLOSED else 3):
		TerrainDressing.thicket(groups, room, rng, TerrainDressing.edge_point(rng, room), 2.0, rng.randi_range(3, 6),
			NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"], 0.6)
	TerrainDressing.scatter(groups, room, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.28)
	if rng.randf() < 0.6:
		TerrainDressing.strew(groups, "log" if rng.randf() < 0.5 else "log_small", TerrainDressing.edge_point(rng, room),
			rng.randf_range(1.8, 2.8), rng.randf_range(0.0, TAU))

static func dress_lone(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue) -> void:
	var places: Array[Vector3] = []
	for side: int in closed_sides(room, catalogue):
		var normal: Vector3 = side_normal(side)
		places.append(normal * rng.randf_range(6.4, 7.0) + Vector3(-normal.z, 0.0, normal.x) * rng.randf_range(-2.5, 2.5))
	if places.is_empty():
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			places.append(corner * rng.randf_range(5.6, 6.4))
	shuffle(places, rng)
	var one: bool = BakedRooms.flag(catalogue, room.id, "one_tree")
	var trees: int = 1 if one else mini(places.size(), rng.randi_range(1, 3))
	var species: Array = NatureKit.trial_trees(room.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], room.tree_mood, room.region, room.tree_species)
	if one:
		stand_named(groups, room, catalogue, places, str(species[rng.randi() % species.size()]), rng.randf_range(0.0, TAU))
		return
	var stood: int = 0
	for place: Vector3 in places:
		if stood >= trees:
			break
		if RoomExits.in_stairwell(room, place, 0.6):
			continue
		var kind: String = str(species[rng.randi() % species.size()])
		if TerrainDressing.stand_tall(groups, kind, place, rng.randf_range(LONE_TALL.x, LONE_TALL.y), rng.randf_range(0.0, TAU)):
			stood += 1

const NAMED_DROP: float = 1.0

static func stand_named(groups: Dictionary[String, Array], room: MapRoomView, catalogue: MapCatalogue, places: Array[Vector3],
		kind: String, yaw: float) -> void:
	var tries: Array[Vector3] = places.duplicate()
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		tries.append(corner * 6.0)
	var ground: Callable = Placement.view_ground(room)
	var floor_: float = float(ground.call(Vector3.ZERO))
	var best: Vector3 = Vector3.INF
	var best_drop: float = INF
	for place: Vector3 in tries:
		if RoomExits.in_stairwell(room, place, 0.6):
			continue
		var trial: Dictionary[String, Array] = {}
		TerrainDressing.stand_tall(trial, kind, place, LONE_TALL.y, yaw)
		DressingKeepOuts.of(room, catalogue, TerrainDressing.dressing_roads()).apply(trial)
		if (trial.get(kind, []) as Array).is_empty():
			continue
		var drop: float = floor_ - float(ground.call(place))
		if drop < best_drop:
			best = place
			best_drop = drop
		if drop <= NAMED_DROP:
			break
	if best == Vector3.INF:
		return
	var before: int = (groups.get(kind, []) as Array).size()
	if TerrainDressing.stand_tall(groups, kind, best, LONE_TALL.y, yaw):
		DialRanks.count(room, (groups[kind] as Array).slice(before))

static func close(room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue, tier: StringName,
		groups: Dictionary[String, Array]) -> void:
	var middles: Array[Vector3] = []
	match tier:
		Canopy.CLOSED:
			for spot: Vector2 in [Vector2.ZERO, Vector2(0.0, -5.0), Vector2(0.0, 5.0), Vector2(-5.0, 0.0), Vector2(5.0, 0.0)]:
				middles.append(Vector3(spot.x + rng.randf_range(-1.0, 1.0), rng.randf_range(CROWN_HIGH.x, CROWN_HIGH.y), spot.y + rng.randf_range(-1.0, 1.0)))
		Canopy.SHADED:
			var ring: Array[Vector3] = []
			for side: int in closed_sides(room, catalogue):
				ring.append(side_normal(side) * 6.0)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				ring.append(corner * 5.2)
			for at: Vector3 in ring.slice(0, 3):
				middles.append(at + Vector3.UP * rng.randf_range(CROWN_HIGH.x - 0.6, CROWN_HIGH.y - 0.6))
		Canopy.LONE:
			var trunks: Array[Transform3D] = []
			for kind: String in groups:
				if NatureKit.is_tree(kind):
					for pose: Transform3D in groups[kind]:
						if pose.origin.length() > 5.0:
							trunks.append(pose)
			for i: int in range(mini(3, maxi(2, trunks.size())) if not trunks.is_empty() else 0):
				var pose: Transform3D = trunks[i % trunks.size()]
				var inward: Vector3 = -Vector3(pose.origin.x, 0.0, pose.origin.z).normalized()
				var turn: Vector3 = inward.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
				middles.append(Vector3(pose.origin.x, 0.0, pose.origin.z) + turn * rng.randf_range(3.0, 4.5) + Vector3.UP * rng.randf_range(9.0, 10.5))
	if middles.is_empty():
		return
	var ground: Callable = Placement.view_ground(room)
	var placements: Array[Transform3D] = []
	var grounds := PackedFloat32Array()
	for middle: Vector3 in middles:
		var at := Vector3(middle.x, 0.0, middle.z)
		var reach: float = rng.randf_range(2.8, 3.6)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(reach, reach * rng.randf_range(0.35, 0.45), reach * rng.randf_range(0.8, 1.1)))
		grounds.append(float(ground.call(at)))
		placements.append(Transform3D(basis, at + Vector3.UP * (grounds[-1] + middle.y)))
	WoodCrowns.hang(room, catalogue, placements, grounds, rng, false, groups)

static func closed_sides(room: MapRoomView, catalogue: MapCatalogue) -> Array[int]:
	var sides: Array[int] = []
	for side: int in range(4):
		if not KnownExits.shown(catalogue, room.id, BakedRooms.SIDES[side]):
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
