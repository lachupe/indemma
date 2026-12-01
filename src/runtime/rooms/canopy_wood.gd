class_name CanopyWood
extends RefCounted
## The trees and crowns of a room on the ground under a closed roof of leaves (GroundCanopy, MAPEDIT.686/687: Dark Clump of
## Trees, "a canopy which blocks out all external light"), outside the dark woods' regions. TerrainDressing.build_details()
## calls dress() in place of the terrain's own wood for a closed or shaded wood, after it for open ground under its trees,
## and close() once the groups are laid. Every tree it stands and every crown it hangs is drawn with the crowns' material
## (Palette.canopy(), palette_canopy.gdshader): see-through when the camera looks down on the room, solid in first person,
## so it reads as a wood you look into and never a flat roof over the character (readability rule).
##
## The look, decided by Fable, 2026-11-14: the room's own trees (never Mirkwood's), close-set in the corners and across the
## sides with no way out, their trunks keeping the walkable cross clear; a closed wood 10-14 trunks 9-13 tall and 5 crowns over
## the cross with their undersides 7-9 up, a few dead trees only where its words make them gnarled; a shaded wood 8-10 trunks
## 8-12 tall and 3 crowns over its corners and closed sides, not the middle; open ground 1-3 big trees 11-14 tall at its
## closed sides (one, the tallest, under "a big tree") with 2-3 crowns reaching in over it. No webs, no eyes.

const TRUNKS := {GroundCanopy.CLOSED: Vector2i(10, 14), GroundCanopy.SHADED: Vector2i(8, 10)}
const TALL := {GroundCanopy.CLOSED: Vector2(9.0, 13.0), GroundCanopy.SHADED: Vector2(8.0, 12.0)}
const LONE_TALL := Vector2(11.0, 14.0)
## A closed wood's crowns: their middles this high over the ground (a crown is about 1.2 deep under its middle).
const CROWN_HIGH := Vector2(8.2, 10.2)
## The share of a gnarled closed wood's trees that stand dead.
const DEAD_SHARE: float = 0.10

## Plants `tier`'s trees in `groups` (TerrainDressing's groups, laid by lay_groups() as a wood's crowns).
static func dress(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue,
		tier: StringName) -> void:
	if tier == GroundCanopy.LONE:
		dress_lone(groups, room, rng, catalogue)
		return
	var tall: Vector2 = TALL[tier]
	var count: Vector2i = TRUNKS[tier]
	var variant: int = clampi(room.variant, 0, NatureKit.FOREST_TREES.size() - 1)
	var species: Array = NatureKit.trial_trees(room.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], room.tree_mood, room.region, room.tree_species)
	var dead: float = DEAD_SHARE if tier == GroundCanopy.CLOSED and GroundCanopy.gnarled(catalogue, room.id) else 0.0
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for gx: float in [3.6, 6.2]:
				for gz: float in [3.6, 6.2]:
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.5, 0.5)), 0.0, sz * (gz + rng.randf_range(-0.5, 0.5))))
	shuffle(spots, rng)
	# Across a side with no way out the wood closes first: trunks along its edge, beyond where people stand.
	var edges: Array[Vector3] = []
	for side: int in closed_sides(room, catalogue):
		var normal: Vector3 = side_normal(side)
		var along := Vector3(-normal.z, 0.0, normal.x)
		for step: float in ([-1.6, 1.6] if tier == GroundCanopy.CLOSED else [0.0]):
			edges.append(normal * rng.randf_range(6.9, 7.4) + along * (step + rng.randf_range(-0.4, 0.4)))
	var wanted: int = rng.randi_range(count.x, count.y)
	var stood: int = 0
	for i: int in range(edges.size() + spots.size()):
		if stood >= wanted:
			break
		var edge: bool = i < edges.size()
		var point: Vector3 = edges[i] if edge else spots[i - edges.size()]
		if RoomExits.in_stairwell(room, point, 0.6):
			continue
		var height: float = rng.randf_range(tall.x, tall.y)
		if rng.randf() < dead:
			TerrainDressing.stand_dead(groups, point, height * rng.randf_range(0.6, 0.8), rng.randf_range(0.0, TAU))
		else:
			var kind: String = str(species[rng.randi() % species.size()])
			TerrainDressing.stand_tall(groups, kind, point, height * NatureKit.trial_height(kind) * NatureKit.trial_tall(room.id, room.tree_mood),
				rng.randf_range(0.0, TAU), edge)
		stood += 1
	# What grows at their feet: ferns and shrubs, a fallen trunk or a stump.
	for i: int in range(4 if tier == GroundCanopy.CLOSED else 3):
		TerrainDressing.thicket(groups, room, rng, TerrainDressing.edge_point(rng, room), 2.0, rng.randi_range(3, 6),
			NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"], 0.6)
	TerrainDressing.scatter(groups, room, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.28)
	if rng.randf() < 0.6:
		TerrainDressing.strew(groups, "log" if rng.randf() < 0.5 else "log_small", TerrainDressing.edge_point(rng, room),
			rng.randf_range(1.8, 2.8), rng.randf_range(0.0, TAU))

## Open ground under trees: one to three big trees at its closed sides (its corners where every side has a way), one under
## "a big tree" (GroundCanopy.one_tree()), the tallest. Its roads stay clear (lay_groups() takes a tree off a road).
static func dress_lone(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue) -> void:
	var places: Array[Vector3] = []
	for side: int in closed_sides(room, catalogue):
		var normal: Vector3 = side_normal(side)
		places.append(normal * rng.randf_range(6.4, 7.0) + Vector3(-normal.z, 0.0, normal.x) * rng.randf_range(-2.5, 2.5))
	if places.is_empty():
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			places.append(corner * rng.randf_range(5.6, 6.4))
	shuffle(places, rng)
	var one: bool = GroundCanopy.one_tree(catalogue, room.id)
	var trees: int = 1 if one else mini(places.size(), rng.randi_range(1, 3))
	var species: Array = NatureKit.trial_trees(room.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], room.tree_mood, room.region, room.tree_species)  # broadleaf
	if one:
		stand_named(groups, room, catalogue, places, str(species[rng.randi() % species.size()]), rng.randf_range(0.0, TAU))
		return
	for i: int in range(trees):
		if RoomExits.in_stairwell(room, places[i], 0.6):
			continue
		var kind: String = str(species[rng.randi() % species.size()])
		TerrainDressing.stand_tall(groups, kind, places[i], rng.randf_range(LONE_TALL.x, LONE_TALL.y), rng.randf_range(0.0, TAU), true)

## How far under the room's floor (its ground at the middle) the named tree's foot may stand: past it the spot is a bank or a
## cliff's side, where the trunk stands hidden under the floor and its crowns over the room float (FEAT.319).
const NAMED_DROP: float = 1.0

## The one tree a room is named for, the tallest, at the first of `places` (then the corners) where it stands whole: clear of the
## stairwell and of what lay_groups() takes off (DressingKeepOuts: roads, what the room keeps clear, cut land, cliffs) and its foot at
## most NAMED_DROP under the room's floor; where no spot is, at the clear one nearest the floor. So it is never drawn as crowns with
## no trunk under them. Counted on the distance dial (DialRanks.COUNTED): one at every t, holding its size.
static func stand_named(groups: Dictionary[String, Array], room: MapRoomView, catalogue: MapCatalogue, places: Array[Vector3],
		kind: String, yaw: float) -> void:
	var tries: Array[Vector3] = places.duplicate()
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		tries.append(corner * 6.0)   # (and where every closed side is taken, a corner)
	var ground: Callable = Placement.view_ground(room)
	var floor_: float = float(ground.call(Vector3.ZERO))
	var best: Array = []
	var best_drop: float = INF
	for place: Vector3 in tries:
		if RoomExits.in_stairwell(room, place, 0.6):
			continue
		var trial: Dictionary[String, Array] = {}
		TerrainDressing.stand_tall(trial, kind, place, LONE_TALL.y, yaw, true)
		DressingKeepOuts.apply(room, catalogue, trial, TerrainDressing.dressing_roads())
		if (trial.get(kind, []) as Array).is_empty():
			continue
		var drop: float = floor_ - float(ground.call(place))
		if drop < best_drop:
			best = trial[kind]
			best_drop = drop
		if drop <= NAMED_DROP:
			break
	if best.is_empty():
		return
	if not groups.has(kind):
		groups[kind] = []
	groups[kind].append_array(best)
	DialRanks.count(room, best)

## Hangs the crowns over the room that the trees' own reach only partway over (Terrain_tree_crown, the crowns' material).
static func close(room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue, tier: StringName,
		groups: Dictionary[String, Array]) -> void:
	var middles: Array[Vector3] = []
	match tier:
		GroundCanopy.CLOSED:
			for spot: Vector2 in [Vector2.ZERO, Vector2(0.0, -5.0), Vector2(0.0, 5.0), Vector2(-5.0, 0.0), Vector2(5.0, 0.0)]:
				middles.append(Vector3(spot.x + rng.randf_range(-1.0, 1.0), rng.randf_range(CROWN_HIGH.x, CROWN_HIGH.y), spot.y + rng.randf_range(-1.0, 1.0)))
		GroundCanopy.SHADED:
			var ring: Array[Vector3] = []
			for side: int in closed_sides(room, catalogue):
				ring.append(side_normal(side) * 6.0)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				ring.append(corner * 5.2)
			for at: Vector3 in ring.slice(0, 3):
				middles.append(at + Vector3.UP * rng.randf_range(CROWN_HIGH.x - 0.6, CROWN_HIGH.y - 0.6))
		GroundCanopy.LONE:
			# From each big tree in over the room, at its crown's height.
			var trunks: Array[Transform3D] = []
			for kind: String in groups:
				if NatureKit.is_tree(kind):   # (a kit tree too: its crowns were hung over nothing, FEAT.319)
					for pose: Transform3D in groups[kind]:
						if pose.origin.length() > 5.0:
							trunks.append(pose)
			# Only over a trunk that stands: a crown is one piece with its trunk (FEAT.319), never hung over nothing.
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
	# Only those on a real tree are drawn, in its colour and sized with it on the distance dial (WoodCrowns).
	WoodCrowns.hang(room, catalogue, placements, grounds, rng, false, groups)

## The sides (0 west, 1 north, 2 east, 3 south) with no way out to see.
static func closed_sides(room: MapRoomView, catalogue: MapCatalogue) -> Array[int]:
	var exits: Dictionary = catalogue.exits_of(room.id)
	var sides: Array[int] = []
	for side: int in range(4):
		if not MapPresentation.visible_exit(exits.get(MapPresentation.SIDES[side], {})):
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
