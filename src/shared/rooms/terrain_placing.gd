class_name TerrainPlacing
extends RefCounted

const VARIANTS: Dictionary = {
	"FOREST": 4, "FIELD": 3, "ROAD": 3, "BRUSH": 3, "HILLS": 3, "MOUNTAINS": 3,
}
const MAX_FOOTPRINT: float = 2.6
const GROUND_PIECES: Array[String] = ["mound", "slab"]
const TREE_UNEVEN := Vector2(0.85, 1.1)
const DEEP_TERRAINS: Array[String] = ["FOREST", "ROAD", "FIELD", "BRUSH"]
const DEEP_STRETCH: float = 1.25
const TRUNK_SHARE: float = 0.22
const BORDER_TERRAINS: Array[String] = ["FOREST", "FIELD", "BRUSH", "HILLS", "MOUNTAINS", "SHALLOW", "ROAD"]
const CLOSED_BAND: float = 3.5
const LEAN_LEAST: float = 0.6
const NO_ROADS: Dictionary = {}
const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const REED_BEDS := Vector2i(2, 4)
const REED_CLUMP := Vector2i(15, 32)
const REED_BED_RADIUS: float = 2.6
const REED_MOST: int = 120
const REED_BED_TALL: float = 1.6
const REED_STALK: float = 0.05
const FLOOR_REACH: float = 7.2
const FLOOR_LEAST: float = 0.75
const SAPLING_STEP: float = 1.6
const SAPLING_TALL := Vector2(1.2, 2.2)
const BRUSH_KINDS: int = 4
const BRUSH_KEYS: Array = [["thorny", "terrain_placing.BRUSH_THORNY"], ["dry", "terrain_placing.BRUSH_DRY"], ["green", "terrain_placing.BRUSH_GREEN"]]
const AMOUNT_KEYS: Array = [["dense", "terrain_placing.AMOUNT_DENSE"], ["sparse", "terrain_placing.AMOUNT_SPARSE"]]
const BRUSH_PATCHES: Dictionary = {"dense": 5, "some": 3, "sparse": 2}

static func variant_of(catalogue: MapCatalogue, id: String, terrain: String, patch: Dictionary) -> int:
	var count: int = int(VARIANTS.get(terrain, 1))
	if count <= 1:
		return 0
	if patch.has("variant"):
		return int(patch["variant"]) % count
	return absi((OverlayKeys.stable_key(catalogue, id) + ":variant").hash()) % count

static func accent_draws(patch: Dictionary, rng: RandomNumberGenerator, area: ActiveArea, roads: Dictionary = NO_ROADS, light: bool = GraphicsWords.light()) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var accents: Array = patch.get("accents", [])
	if accents.is_empty():
		return result
	var suppressed: Array = patch.get("suppress", [])
	for i: int in range(2):
		if rng.randf() > 0.28:
			continue
		var piece: String = str(accents[rng.randi() % accents.size()])
		if not NatureKit.has(piece) or piece in suppressed:
			continue
		var point := Vector3(rng.randf_range(-6.4, 6.4), 0.0, rng.randf_range(-6.4, 6.4))
		var height: float = rng.randf_range(0.7, 1.2)
		var yaw: float = rng.randf_range(0.0, TAU)
		var radius: float = NatureKit.radius_of(piece, light) * NatureKit.scale_for(piece, height, light)
		if radius > MAX_FOOTPRINT or not fits(area, point, radius, -1.0, roads):
			continue
		result.append({"piece": piece, "point": point, "height": height, "yaw": yaw})
	return result

static func open_sides_of(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array:
	var out: Array = []
	for name: String in BakedRooms.SIDES:
		out.append(catalogue != null and KnownWays.shown(catalogue, id, name, knowledge))
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout != null:
		for direction: String in MapLayout.VERTICAL:
			if not KnownWays.shown(catalogue, id, direction, knowledge):
				continue
			var side: int = layout.ground.ground_way_side(id, direction)
			if side >= 0 and not KnownWays.far_end(catalogue, id, direction, knowledge).is_empty():
				out[side] = true
	return out

static func closed_lean(open: Array, point: Vector3) -> float:
	if open.size() != 4:
		return 1.0
	var closed: float = 0.0
	for side: int in range(4):
		if not bool(open[side]):
			var to_side: float = [point.x + 8.0, point.z + 8.0, 8.0 - point.x, 8.0 - point.z][side]
			closed = maxf(closed, 1.0 - clampf((to_side - 0.5) / CLOSED_BAND, 0.0, 1.0))
	return LEAN_LEAST + (1.0 - LEAN_LEAST) * closed

static func lean_point(open: Array, rng: RandomNumberGenerator, reach: float) -> Vector3:
	var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
	if open.size() == 4 and rng.randf() >= closed_lean(open, point):
		point = Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
	return point

static func rock_tone(terrain: String, rng: RandomNumberGenerator) -> Array[Color]:
	var weights: Dictionary = NatureKit.ROCK_TONE_WEIGHTS.get(terrain, NatureKit.ROCK_TONE_DEFAULT)
	var first: String = NatureKit.draw_tone(weights, rng)
	var second: String = first
	for attempt: int in range(4):
		second = NatureKit.draw_tone(weights, rng)
		if second != first:
			break
	return [NatureKit.ROCK_TONES[first], NatureKit.ROCK_TONES[second]]

static func pool_or(chosen: Array[String], otherwise: Array) -> Array[String]:
	if not chosen.is_empty():
		return chosen
	var fallback: Array[String] = []
	fallback.assign(otherwise)
	return fallback

static func weathered(rng: RandomNumberGenerator) -> Color:
	var shade: float = 1.0 - rng.randf_range(0.0, 0.16)
	var warmth: float = rng.randf_range(-1.0, 1.0)
	return Color(shade * (1.0 + warmth * 0.03), shade, shade * (1.0 - warmth * 0.06))

static func dress_forest(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		density: float, tree_scale: float) -> void:
	var variant: int = site.variant
	var species: Array = NatureKit.trial_trees(site.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], site.mood, site.region, site.species)
	var under: Array = NatureKit.UNDERGROWTH["ferns"] if variant >= 2 else NatureKit.UNDERGROWTH["shrubs"]
	var taller: float = NatureKit.trial_tall(site.id, site.mood)
	var crown: float = NatureKit.trial_crown(site.id, tree_scale * (1.25 if variant == 3 else 1.0))
	var data: Dictionary = ForestStand.numbers()
	var kind: String = site.stand if not site.stand.is_empty() else ForestStand.kind_of(data, site.region, site.name, site.biome_density)
	var high: Callable = func(draws: RandomNumberGenerator) -> float:
		return TreeHeights.draw("room", draws) * tree_scale * (1.0 + site.biome_density * 0.35) * (1.25 if variant == 3 else 1.0)
	var cap: float = TreeHeights.cap("room")
	var reach_of: Callable = func(tree: String, height: float) -> Array:
		var tall: float = minf(height, cap) * rng.randf_range(TREE_UNEVEN.x, TREE_UNEVEN.y) * NatureKit.trial_height(tree)
		var scale: float = NatureKit.scale_for(tree, tall * (taller if NatureKit.is_kit_tree(tree) else 1.0), site.light)
		return [scale, NatureKit.radius_of(tree, site.light) * scale * (crown if NatureKit.is_kit_tree(tree, site.light) else 1.0)]
	var stood: Array[Vector3] = ForestStand.plant(groups, site, rng, 0 if site.tree_raised else ForestStand.asked(data, kind, rng),
		ForestStand.spacing(data, kind), species, high, reach_of)
	if site.terrain != "FOREST":
		return
	for foot: Vector3 in stood:
		if rng.randf() < 0.55 * minf(density, 1.5):
			thicket(groups, site, rng, foot, 1.5, rng.randi_range(2, 4), under, 0.55)
	for i: int in range(int(round(2.0 * minf(density, 2.0)))):
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.2, rng.randi_range(4, 7),
			NatureKit.UNDERGROWTH["shrubs"] + NatureKit.UNDERGROWTH["ferns"], 0.6)
	var close: Callable = func(point: Vector3) -> void:
		var tree: String = str(species[rng.randi() % species.size()])
		var made: Array = reach_of.call(tree, float(high.call(rng)) * 0.9)
		add(groups, site, tree, point, Vector3.ONE * float(made[0]), rng.randf_range(0.0, TAU), float(made[1]) * 0.7)
	if kind != "scattered":
		SideDressing.band(groups, site, rng, Vector2i(2, 3), close, NatureKit.UNDERGROWTH["shrubs"] + NatureKit.UNDERGROWTH["ferns"])
	scatter(groups, site, rng, rng.randi_range(4, 7), NatureKit.UNDERGROWTH["tufts"], 0.28)
	scatter(groups, site, rng, rng.randi_range(1, 3), pool_or(NatureKit.pick("forest", rng, 2), ["rock_small", "rock"]), 0.5, true)
	var fallen: int = 3 if variant == 3 else (1 if rng.randf() < 0.4 else 0)
	for i: int in range(fallen):
		var point: Vector3 = edge_point(rng, site.border_open)
		if rng.randf() < 0.5:
			plant(groups, site, "stump", point, rng.randf_range(0.35, 0.5), rng.randf_range(0, TAU))
		else:
			strew(groups, site, "log" if rng.randf() < 0.5 else "log_small", point, rng.randf_range(1.6, 2.4), rng.randf_range(0, TAU))

static func dress_deep_forest(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		patch: Dictionary) -> void:
	var tall: Array = patch.get("tree_height", TreeHeights.pair("dark_wood"))
	var species: Array = (NatureKit.TREES["tree_mirk"] as Array).duplicate()
	for i: int in range(species.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = species[i]
		species[i] = species[j]
		species[j] = swap
	species.resize(3)
	var dead: float = float(patch.get("dead_trees", 0.15))
	var mood: String = site.mood
	var kit: Dictionary = NatureKit.trial_deep(site.id, mood, site.region, site.species)
	var taller: float = NatureKit.trial_tall(site.id, mood)
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for gx: float in [3.3, 5.2, 7.1]:
				for gz: float in [3.3, 5.2, 7.1]:
					if rng.randf() < 0.14:
						continue
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.45, 0.45)), 0.0, sz * (gz + rng.randf_range(-0.45, 0.45))))
	spots.append_array(SideDressing.closed_spots(site, rng))
	for point: Vector3 in spots:
		if KeptClear.in_wells(site.wells, point, 0.6) or site.side.in_gap("tree", point):
			continue
		var height: float = rng.randf_range(float(tall[0]), float(tall[1]))
		if not kit.is_empty():
			if rng.randf() > float(kit["share"]):
				continue
			var bare: bool = rng.randf() < maxf(dead, float(kit["dead_share"])) and not (kit["dead"] as Array).is_empty()
			var from: Array = kit["dead"] if bare else kit["trees"]
			var model: String = str(from[rng.randi() % from.size()])
			stand_tall(groups, site, model, point, height * (rng.randf_range(0.6, 0.85) if bare else 1.0) * NatureKit.trial_height(model) * taller,
				rng.randf_range(0.0, TAU))
			continue
		if rng.randf() < dead:
			stand_dead(groups, site, point, height * rng.randf_range(0.55, 0.8), rng.randf_range(0.0, TAU))
			continue
		var kind: String = str(species[mini(int(pow(rng.randf(), 1.4) * species.size()), species.size() - 1)])
		stand_tall(groups, site, kind, point, height, rng.randf_range(0.0, TAU))
	for i: int in range(5):
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.0, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["ferns"] + ["plant", "bush_small"], 0.6)
	SideDressing.band(groups, site, rng, Vector2i.ZERO, Callable(), NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"] + ["bush_small"])
	scatter(groups, site, rng, rng.randi_range(3, 5), ["mushrooms_tan", "mushrooms_red"], 0.3)
	for i: int in range(rng.randi_range(2, 4)):
		var point: Vector3 = edge_point(rng, site.border_open)
		if rng.randf() < 0.4:
			plant(groups, site, "stump", point, rng.randf_range(0.45, 0.7), rng.randf_range(0, TAU))
		else:
			strew(groups, site, "log" if rng.randf() < 0.6 else "log_small", point, rng.randf_range(2.0, 3.2), rng.randf_range(0, TAU))

static func stand_tall(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3, height: float, yaw: float) -> bool:
	var rise: float = height / maxf(NatureKit.height_of(piece, site.light), 0.001)
	var spread: float = rise / DEEP_STRETCH
	var trunk: float = NatureKit.radius_of(piece, site.light) * spread * TRUNK_SHARE
	if not fits(site.area, point, trunk, -1.0, site.roads):
		return false
	if not groups.has(piece):
		groups[piece] = []
	groups[piece].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(spread, rise, spread)), point))
	return true

static func stand_dead(groups: Dictionary[String, Array], site: DressingSite, point: Vector3, height: float, yaw: float) -> bool:
	if not fits(site.area, point, height * 0.03, -1.0, site.roads):
		return false
	if not groups.has("tree_dead"):
		groups["tree_dead"] = []
	groups["tree_dead"].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), point))
	return true

static func dress_field(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		density: float, road: bool) -> void:
	var variant: int = site.variant
	var spare: float = 0.6 if road else 1.0
	scatter(groups, site, rng, int((9 if variant == 2 else 14) * density * spare), ["grass", "grass_leafs"], 0.34)
	for i: int in range(int(round((2.5 if variant == 1 else 2.0) * density * spare))):
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.4, rng.randi_range(6, 10), NatureKit.UNDERGROWTH["tufts"], 0.45)
	if rng.randf() < 0.55 * density:
		thicket(groups, site, rng, edge_point(rng, site.border_open), 1.6, rng.randi_range(2, 4), NatureKit.UNDERGROWTH["flowering" if variant == 1 else "shrubs"], 0.75)
	if variant == 1:
		for i: int in range(2):
			thicket(groups, site, rng, edge_point(rng, site.border_open), 1.6, rng.randi_range(3, 5), ["flower_yellow", "flower_purple", "fern"], 0.24)
	elif variant == 2:
		for i: int in range(2):
			thicket(groups, site, rng, edge_point(rng, site.border_open), 1.8, rng.randi_range(3, 5),
				pool_or(NatureKit.pick("stones", rng, 3), NatureKit.UNDERGROWTH["stones"]), 0.35, true)

static func dress_brush(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		density: float) -> void:
	var variant: int = site.variant
	var shrubs: Array[String] = brush_kinds(site)
	var patches: int = int(round(float(BRUSH_PATCHES[brush_amount(site.words)]) * minf(density, 2.0)))
	for i: int in range(patches):
		var centre: Vector3 = edge_point(rng, site.border_open)
		thicket(groups, site, rng, centre, 2.2 if variant == 1 else 1.8, rng.randi_range(5, 9), shrubs,
			1.35 if variant == 1 else 1.05, false, true)
		thicket(groups, site, rng, centre, 2.8, rng.randi_range(2, 4), NatureKit.UNDERGROWTH["ferns"] + ["grass_large"], 0.35)
	scatter(groups, site, rng, int(8 * density), NatureKit.UNDERGROWTH["tufts"], 0.28)
	if variant == 2:
		scatter(groups, site, rng, rng.randi_range(4, 7), pool_or(NatureKit.pick("stones", rng, 3), NatureKit.UNDERGROWTH["stones"]), 0.5, true)

static func first_named(named: Array, words: String, otherwise: String) -> String:
	for entry: Array in named:
		if WordLists.rx(entry[1]).search(words) != null:
			return entry[0]
	return otherwise

static func brush_look(words: String) -> String:
	return first_named(BRUSH_KEYS, words, "mixed")

static func brush_amount(words: String) -> String:
	return first_named(AMOUNT_KEYS, words, "some")

static func brush_kinds(site: DressingSite) -> Array[String]:
	var listed: Array[String] = []
	listed.assign(NatureKit.BRUSH_LOOKS[brush_look(site.words)])
	var present: Array[String] = NatureKit.present(listed).duplicate()
	if present.is_empty():
		return listed.slice(0, BRUSH_KINDS)
	var rng := RandomNumberGenerator.new()
	rng.seed = (site.key + ":brush").hash()
	var chosen: Array[String] = [present.pop_at(0)]
	while chosen.size() < BRUSH_KINDS and not present.is_empty():
		chosen.append(present.pop_at(rng.randi() % present.size()))
	return chosen

static func dress_high_country(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		positions: Array[Vector3], density: float, massif: bool = false, slope_sides: Array[int] = []) -> void:
	var variant: int = site.variant
	var mountain: bool = site.terrain == "MOUNTAINS"
	var count: int = 0 if massif else (2 if variant == 1 else 1) if mountain else (1 if variant == 1 or rng.randf() < 0.5 else 0)
	var tors: Array[String] = pool_or(NatureKit.pick("tors", rng, 2), ["outcrop_b", "outcrop_c"])
	var boulders: Array[String] = pool_or(NatureKit.pick("boulders", rng, 3), ["boulder", "rock"])
	var big: Array[String] = tors if (variant == 1 and not mountain) else boulders
	var stones: Array[String] = pool_or(NatureKit.pick("scree" if variant == 2 else "stones", rng, 3),
		NatureKit.UNDERGROWTH["stones"] if variant == 2 else ["rock_small", "rock_flat"])
	var spots: Array[Vector3] = group_spots(positions, mini(count, positions.size()), slope_sides)
	for at: Vector3 in spots:
		var width: float = rng.randf_range(2.8, 4.0) if mountain else rng.randf_range(1.8, 2.6)
		var pieces: int = rng.randi_range(3, 5) if mountain else rng.randi_range(2, 3)
		var turn: float = rng.randf_range(0.0, TAU)
		strew(groups, site, big[rng.randi() % big.size()], at, width, rng.randf_range(0.0, TAU))
		for k: int in range(1, pieces):
			var way: float = turn + TAU * float(k) / float(pieces) + rng.randf_range(-0.4, 0.4)
			var w: float = width * rng.randf_range(0.45, 0.75)
			var reach: float = width * 0.5 + w * rng.randf_range(0.05, 0.3)
			strew(groups, site, big[rng.randi() % big.size()], at + Vector3(cos(way), 0.0, sin(way)) * reach, w, rng.randf_range(0.0, TAU))
		thicket(groups, site, rng, at, width * 1.1, rng.randi_range(3, 6) if mountain else rng.randi_range(2, 4), stones, 0.4, true)
	for side: int in slope_sides:
		for k: int in range(2):
			thicket(groups, site, rng, side_point(rng, side), 2.6, rng.randi_range(4, 6), boulders + stones, 0.55, true)
	if not massif:
		scatter(groups, site, rng, (6 if variant == 2 else 2) if mountain else (4 if variant == 2 else 2), stones, 0.45, true)
	if density <= 0.0:
		return
	var drifts: int = 1 if mountain else 3
	for i: int in range(drifts):
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.4, rng.randi_range(5, 8), NatureKit.UNDERGROWTH["tufts"], 0.4)
	scatter(groups, site, rng, int((3 if mountain else 8) * density), ["grass", "grass_leafs"], 0.32)
	if not mountain and rng.randf() < 0.6 * density:
		thicket(groups, site, rng, edge_point(rng, site.border_open), 1.4, rng.randi_range(2, 3), ["bush_small", "bush", "fern"], 0.6)

static func group_spots(positions: Array[Vector3], count: int, slope_sides: Array[int] = []) -> Array[Vector3]:
	var taken: Array[Vector3] = []
	if count <= 0 or positions.is_empty():
		return taken
	var first: Vector3 = positions[0]
	if not slope_sides.is_empty():
		var toward: Vector3 = SIDE_NORMALS[slope_sides[0]]
		for point: Vector3 in positions:
			if point.dot(toward) > first.dot(toward):
				first = point
	taken.append(first)
	while taken.size() < count:
		var best: Vector3 = positions[0]
		var best_d: float = -1.0
		for point: Vector3 in positions:
			var near: float = INF
			for t: Vector3 in taken:
				near = minf(near, point.distance_to(t))
			if near > best_d:
				best_d = near
				best = point
		taken.append(best)
	return taken

static func side_point(rng: RandomNumberGenerator, side: int) -> Vector3:
	var normal: Vector3 = SIDE_NORMALS[posmod(side, 4)]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	return normal * rng.randf_range(5.2, 6.6) + tangent * rng.randf_range(-5.0, 5.0)

static func clean_top(name: String) -> bool:
	return WordLists.rx("terrain_dressing.CLEAN_TOP").search(name) != null

static func words_rock_is_a_top(catalogue: MapCatalogue, id: String) -> bool:
	if clean_top(catalogue.room_table.name_of(id)):
		return true
	for direction: String in catalogue.exits_of(id):
		for target: String in catalogue.room_table.leads(id, direction):
			if clean_top(catalogue.room_table.name_of(target)):
				return true
	return false

static func drop_rocks(groups: Dictionary[String, Array], light: bool) -> int:
	for kind: String in groups.keys():
		if NatureKit.is_rock(kind, light):
			groups.erase(kind)
	return count_pieces(groups)

static func count_pieces(groups: Dictionary[String, Array]) -> int:
	var n: int = 0
	for kind: String in groups:
		n += (groups[kind] as Array).size()
	return n

static func edge_point(rng: RandomNumberGenerator, open: Array = []) -> Vector3:
	var point: Vector3 = Vector3.ZERO
	for draw: int in range(3):
		var along: float = rng.randf_range(3.4, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var out: float = rng.randf_range(4.6, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		point = Vector3(along, 0.0, out) if rng.randf() < 0.5 else Vector3(out, 0.0, along)
		if closed_lean(open, point) >= 0.8:
			break
	return point

static func thicket(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		centre: Vector3, spread: float, count: int, kinds: Array, height: float, lying: bool = false, dealt: bool = false) -> void:
	var first: int = rng.randi() % kinds.size() if dealt else 0
	for i: int in range(count):
		var angle: float = rng.randf_range(0.0, TAU)
		var reach: float = spread * sqrt(rng.randf())
		var point := centre + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
		if absf(point.x) > 7.6 or absf(point.z) > 7.6 or KeptClear.in_wells(site.wells, point, 0.3):
			continue
		var kind: String = str(kinds[(first + i) % kinds.size()]) if dealt else str(kinds[mini(int(pow(rng.randf(), 1.7) * kinds.size()), kinds.size() - 1)])
		var drawn: float = 0.0 if lying else NatureKit.drawn_height(kind, site.light)
		var size: float = (drawn if drawn > 0.0 else height) * rng.randf_range(0.7, 1.3) * (1.0 - 0.4 * reach / maxf(spread, 0.01))
		if lying:
			strew(groups, site, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			plant(groups, site, kind, point, size, rng.randf_range(0.0, TAU))

static func scatter(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		count: int, kinds: Array, height: float, lying: bool = false) -> void:
	for i: int in range(count):
		var point: Vector3 = lean_point(site.border_open, rng, 7.2)
		if KeptClear.in_wells(site.wells, point, 0.3):
			continue
		var kind: String = str(kinds[rng.randi() % kinds.size()])
		var size: float = height * rng.randf_range(0.7, 1.3)
		if lying:
			strew(groups, site, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			plant(groups, site, kind, point, size, rng.randf_range(0.0, TAU))

static func fits(area: ActiveArea, point: Vector3, radius: float, trunk: float = -1.0, roads: Dictionary = NO_ROADS,
		height: float = INF) -> bool:
	return area.allows(point, radius, height, trunk) and (roads.is_empty() or RoadLines.clear_of_roads(roads, point, radius if trunk < 0.0 else trunk, trunk >= 0.0))

static func add(groups: Dictionary[String, Array], site: DressingSite, kind: String, point: Vector3, size: Vector3,
		yaw: float, footprint: float = -1.0) -> bool:
	if not stands(site.area, site.roads, site.side, kind, point, size, footprint, site.light):
		return false
	if not groups.has(kind): groups[kind] = []
	groups[kind].append(Transform3D(Basis(Vector3.UP, yaw).scaled(size), NatureKit.rooted(kind, point, size.y, site.light)))
	return true

static func stands(area: ActiveArea, roads: Dictionary, side: SideDressing.Wood, kind: String, point: Vector3, size: Vector3,
		footprint: float = -1.0, light: bool = GraphicsWords.light()) -> bool:
	var radius: float = footprint if footprint >= 0.0 else minf(maxf(size.x, size.z), MAX_FOOTPRINT)
	var tree: bool = kind.begins_with("tree") or NatureKit.is_kit_tree(kind, light)
	var tall: float = NatureKit.height_of(kind, light) * size.y if NatureKit.has(kind) else INF
	return radius <= MAX_FOOTPRINT and fits(area, point, radius, radius * TRUNK_SHARE if tree else -1.0, roads, tall) and side.keeps(kind, point)

static func reed_beds(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, marsh: float) -> void:
	var beds: int = int(round(lerpf(float(REED_BEDS.x), float(REED_BEDS.y), clampf((marsh - 0.5) * 2.0, 0.0, 1.0))))
	var laid: int = 0
	for bed: int in range(beds):
		var quarter: int = (bed + rng.randi_range(0, 3)) % 4
		var lo: float = ActiveArea.RADIUS * 0.75
		var hi: float = maxf(Grid.SIZE * 0.44 - REED_BED_RADIUS * 0.6, lo)
		var middle := Vector3(rng.randf_range(lo, hi) * (1.0 if quarter % 2 == 0 else -1.0), 0.0,
			rng.randf_range(lo, hi) * (1.0 if quarter < 2 else -1.0))
		var count: int = rng.randi_range(REED_CLUMP.x, REED_CLUMP.y)
		for i: int in range(count):
			if laid >= REED_MOST:
				return
			var angle: float = rng.randf_range(0.0, TAU)
			var reach: float = REED_BED_RADIUS * sqrt(rng.randf()) * rng.randf_range(0.6, 1.0)
			var point: Vector3 = middle + Vector3(cos(angle), 0.0, sin(angle)) * reach
			if absf(point.x) > Grid.SIZE * 0.47 or absf(point.z) > Grid.SIZE * 0.47 or KeptClear.in_wells(site.wells, point, 0.2):
				continue
			var tall: float = REED_BED_TALL * rng.randf_range(0.7, 1.3)
			var reed: String = NatureKit.ordinary_reed(tall, site.light)
			var before: int = (groups.get(reed, []) as Array).size()
			add(groups, site, reed, point, Vector3.ONE * NatureKit.scale_for(reed, tall, site.light), rng.randf_range(0, TAU), REED_STALK)
			if (groups.get(reed, []) as Array).size() > before:
				laid += 1

static func floor_growth(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, step: float) -> void:
	var kinds: Array = NatureKit.UNDERGROWTH["shrubs"]
	var across: int = int(FLOOR_REACH * 2.0 / step) + 1
	for x: int in range(across):
		for z: int in range(across):
			var point := Vector3(x * step - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * step, 0.0,
				z * step - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * step)
			if KeptClear.in_wells(site.wells, point, 0.3):
				continue
			plant(groups, site, str(kinds[rng.randi() % kinds.size()]), point, ActiveArea.LOW * rng.randf_range(FLOOR_LEAST, 1.0),
				rng.randf_range(0.0, TAU))

static func sapling_fill(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator) -> void:
	var across: int = int(FLOOR_REACH * 2.0 / SAPLING_STEP) + 1
	var pool: Array[String] = NatureKit.trial_swap_pool(NatureKit.trial_looks(), [NatureKit.SAPLING] as Array[String])
	for x: int in range(across):
		for z: int in range(across):
			var point := Vector3(x * SAPLING_STEP - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * SAPLING_STEP, 0.0,
				z * SAPLING_STEP - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * SAPLING_STEP)
			if KeptClear.in_wells(site.wells, point, 0.3):
				continue
			var piece: String = pool[rng.randi() % pool.size()]
			var before: int = (groups.get(piece, []) as Array).size()
			plant(groups, site, piece, point, rng.randf_range(SAPLING_TALL.x, SAPLING_TALL.y), rng.randf_range(0.0, TAU))
			if (groups.get(piece, []) as Array).size() > before:
				site.counted.append(groups[piece].back())

static func plant(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3,
		height: float, yaw: float) -> void:
	var scale: float = NatureKit.scale_for(piece, height, site.light)
	add(groups, site, piece, point, Vector3.ONE * scale, yaw, NatureKit.radius_of(piece, site.light) * scale)

static func crag(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3,
		width: float, height: float, yaw: float) -> void:
	var radius: float = NatureKit.radius_of(piece, site.light)
	var spread: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	var rise: float = height / maxf(NatureKit.height_of(piece, site.light), 0.001)
	add(groups, site, piece, point, Vector3(spread, rise, spread), yaw, width * 0.5)

static func strew(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3,
		width: float, yaw: float) -> void:
	var radius: float = NatureKit.radius_of(piece, site.light)
	var scale: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	add(groups, site, piece, point, Vector3.ONE * scale, yaw, width * 0.5)
