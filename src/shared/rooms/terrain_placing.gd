class_name TerrainPlacing
extends RefCounted
const LapSpy_terrain_placing = preload("res://tools/lap_spy.gd")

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
	LapSpy_terrain_placing.lap("terrain_placing:34")
	var count: int = int(VARIANTS.get(terrain, 1))
	LapSpy_terrain_placing.lap("terrain_placing:35")
	if count <= 1:
		LapSpy_terrain_placing.lap("terrain_placing:36")
		return 0
	LapSpy_terrain_placing.lap("terrain_placing:37")
	if patch.has("variant"):
		LapSpy_terrain_placing.lap("terrain_placing:38")
		return int(patch["variant"]) % count
	LapSpy_terrain_placing.lap("terrain_placing:39")
	return absi((OverlayKeys.stable_key(catalogue, id) + ":variant").hash()) % count

static func accent_draws(patch: Dictionary, rng: RandomNumberGenerator, area: ActiveArea, roads: Dictionary = NO_ROADS, light: bool = GraphicsWords.light()) -> Array[Dictionary]:
	LapSpy_terrain_placing.lap("terrain_placing:42")
	var result: Array[Dictionary] = []
	LapSpy_terrain_placing.lap("terrain_placing:43")
	var accents: Array = patch.get("accents", [])
	LapSpy_terrain_placing.lap("terrain_placing:44")
	if accents.is_empty():
		LapSpy_terrain_placing.lap("terrain_placing:45")
		return result
	LapSpy_terrain_placing.lap("terrain_placing:46")
	var suppressed: Array = patch.get("suppress", [])
	LapSpy_terrain_placing.lap("terrain_placing:47")
	for i: int in range(2):
		LapSpy_terrain_placing.lap("terrain_placing:48")
		if rng.randf() > 0.28:
			LapSpy_terrain_placing.lap("terrain_placing:49")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:50")
		var piece: String = str(accents[rng.randi() % accents.size()])
		LapSpy_terrain_placing.lap("terrain_placing:51")
		if not NatureKit.has(piece) or piece in suppressed:
			LapSpy_terrain_placing.lap("terrain_placing:52")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:53")
		var point := Vector3(rng.randf_range(-6.4, 6.4), 0.0, rng.randf_range(-6.4, 6.4))
		LapSpy_terrain_placing.lap("terrain_placing:54")
		var height: float = rng.randf_range(0.7, 1.2)
		LapSpy_terrain_placing.lap("terrain_placing:55")
		var yaw: float = rng.randf_range(0.0, TAU)
		LapSpy_terrain_placing.lap("terrain_placing:56")
		var radius: float = NatureKit.radius_of(piece, light) * NatureKit.scale_for(piece, height, light)
		LapSpy_terrain_placing.lap("terrain_placing:57")
		if radius > MAX_FOOTPRINT or not fits(area, point, radius, -1.0, roads):
			LapSpy_terrain_placing.lap("terrain_placing:58")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:59")
		result.append({"piece": piece, "point": point, "height": height, "yaw": yaw})
	LapSpy_terrain_placing.lap("terrain_placing:60")
	return result

static func open_sides_of(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array:
	LapSpy_terrain_placing.lap("terrain_placing:63")
	var out: Array = []
	LapSpy_terrain_placing.lap("terrain_placing:64")
	for name: String in BakedRooms.SIDES:
		LapSpy_terrain_placing.lap("terrain_placing:65")
		out.append(catalogue != null and KnownWays.shown(catalogue, id, name, knowledge))
	LapSpy_terrain_placing.lap("terrain_placing:66")
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	LapSpy_terrain_placing.lap("terrain_placing:67")
	if layout != null:
		LapSpy_terrain_placing.lap("terrain_placing:68")
		for direction: String in MapLayout.VERTICAL:
			LapSpy_terrain_placing.lap("terrain_placing:69")
			if not KnownWays.shown(catalogue, id, direction, knowledge):
				LapSpy_terrain_placing.lap("terrain_placing:70")
				continue
			LapSpy_terrain_placing.lap("terrain_placing:71")
			var side: int = layout.ground.ground_way_side(id, direction)
			LapSpy_terrain_placing.lap("terrain_placing:72")
			if side >= 0 and not KnownWays.far_end(catalogue, id, direction, knowledge).is_empty():
				LapSpy_terrain_placing.lap("terrain_placing:73")
				out[side] = true
	LapSpy_terrain_placing.lap("terrain_placing:74")
	return out

static func closed_lean(open: Array, point: Vector3) -> float:
	LapSpy_terrain_placing.lap("terrain_placing:77")
	if open.size() != 4:
		LapSpy_terrain_placing.lap("terrain_placing:78")
		return 1.0
	LapSpy_terrain_placing.lap("terrain_placing:79")
	var closed: float = 0.0
	LapSpy_terrain_placing.lap("terrain_placing:80")
	for side: int in range(4):
		LapSpy_terrain_placing.lap("terrain_placing:81")
		if not bool(open[side]):
			LapSpy_terrain_placing.lap("terrain_placing:82")
			var to_side: float = [point.x + 8.0, point.z + 8.0, 8.0 - point.x, 8.0 - point.z][side]
			LapSpy_terrain_placing.lap("terrain_placing:83")
			closed = maxf(closed, 1.0 - clampf((to_side - 0.5) / CLOSED_BAND, 0.0, 1.0))
	LapSpy_terrain_placing.lap("terrain_placing:84")
	return LEAN_LEAST + (1.0 - LEAN_LEAST) * closed

static func lean_point(open: Array, rng: RandomNumberGenerator, reach: float) -> Vector3:
	LapSpy_terrain_placing.lap("terrain_placing:87")
	var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
	LapSpy_terrain_placing.lap("terrain_placing:88")
	if open.size() == 4 and rng.randf() >= closed_lean(open, point):
		LapSpy_terrain_placing.lap("terrain_placing:89")
		point = Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
	LapSpy_terrain_placing.lap("terrain_placing:90")
	return point

static func rock_tone(terrain: String, rng: RandomNumberGenerator) -> Array[Color]:
	LapSpy_terrain_placing.lap("terrain_placing:93")
	var weights: Dictionary = NatureKit.ROCK_TONE_WEIGHTS.get(terrain, NatureKit.ROCK_TONE_DEFAULT)
	LapSpy_terrain_placing.lap("terrain_placing:94")
	var first: String = NatureKit.draw_tone(weights, rng)
	LapSpy_terrain_placing.lap("terrain_placing:95")
	var second: String = first
	LapSpy_terrain_placing.lap("terrain_placing:96")
	for attempt: int in range(4):
		LapSpy_terrain_placing.lap("terrain_placing:97")
		second = NatureKit.draw_tone(weights, rng)
		LapSpy_terrain_placing.lap("terrain_placing:98")
		if second != first:
			LapSpy_terrain_placing.lap("terrain_placing:99")
			break
	LapSpy_terrain_placing.lap("terrain_placing:100")
	return [NatureKit.ROCK_TONES[first], NatureKit.ROCK_TONES[second]]

static func pool_or(chosen: Array[String], otherwise: Array) -> Array[String]:
	LapSpy_terrain_placing.lap("terrain_placing:103")
	if not chosen.is_empty():
		LapSpy_terrain_placing.lap("terrain_placing:104")
		return chosen
	LapSpy_terrain_placing.lap("terrain_placing:105")
	var fallback: Array[String] = []
	LapSpy_terrain_placing.lap("terrain_placing:106")
	fallback.assign(otherwise)
	LapSpy_terrain_placing.lap("terrain_placing:107")
	return fallback

static func weathered(rng: RandomNumberGenerator) -> Color:
	LapSpy_terrain_placing.lap("terrain_placing:110")
	var shade: float = 1.0 - rng.randf_range(0.0, 0.16)
	LapSpy_terrain_placing.lap("terrain_placing:111")
	var warmth: float = rng.randf_range(-1.0, 1.0)
	LapSpy_terrain_placing.lap("terrain_placing:112")
	return Color(shade * (1.0 + warmth * 0.03), shade, shade * (1.0 - warmth * 0.06))

static func dress_forest(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		density: float, tree_scale: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:116")
	var variant: int = site.variant
	LapSpy_terrain_placing.lap("terrain_placing:117")
	var species: Array = NatureKit.trial_trees(site.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], site.mood, site.region, site.species)
	LapSpy_terrain_placing.lap("terrain_placing:118")
	var under: Array = NatureKit.UNDERGROWTH["ferns"] if variant >= 2 else NatureKit.UNDERGROWTH["shrubs"]
	LapSpy_terrain_placing.lap("terrain_placing:119")
	var taller: float = NatureKit.trial_tall(site.id, site.mood)
	LapSpy_terrain_placing.lap("terrain_placing:120")
	var crown: float = NatureKit.trial_crown(site.id, tree_scale * (1.25 if variant == 3 else 1.0))
	LapSpy_terrain_placing.lap("terrain_placing:121")
	var data: Dictionary = ForestStand.numbers()
	LapSpy_terrain_placing.lap("terrain_placing:122")
	var kind: String = site.stand if not site.stand.is_empty() else ForestStand.kind_of(data, site.region, site.name, site.biome_density)
	LapSpy_terrain_placing.lap("terrain_placing:123")
	var high: Callable = func(draws: RandomNumberGenerator) -> float:
		LapSpy_terrain_placing.lap("terrain_placing:124")
		return TreeHeights.draw("room", draws) * tree_scale * (1.0 + site.biome_density * 0.35) * (1.25 if variant == 3 else 1.0)
	LapSpy_terrain_placing.lap("terrain_placing:125")
	var cap: float = TreeHeights.cap("room")
	LapSpy_terrain_placing.lap("terrain_placing:126")
	var reach_of: Callable = func(tree: String, height: float) -> Array:
		LapSpy_terrain_placing.lap("terrain_placing:127")
		var tall: float = minf(height, cap) * rng.randf_range(TREE_UNEVEN.x, TREE_UNEVEN.y) * NatureKit.trial_height(tree)
		LapSpy_terrain_placing.lap("terrain_placing:128")
		var scale: float = NatureKit.scale_for(tree, tall * (taller if NatureKit.is_kit_tree(tree) else 1.0), site.light)
		LapSpy_terrain_placing.lap("terrain_placing:129")
		return [scale, NatureKit.radius_of(tree, site.light) * scale * (crown if NatureKit.is_kit_tree(tree, site.light) else 1.0)]
	LapSpy_terrain_placing.lap("terrain_placing:130")
	var stood: Array[Vector3] = ForestStand.plant(groups, site, rng, 0 if site.tree_raised else ForestStand.asked(data, kind, rng),
		ForestStand.spacing(data, kind), species, high, reach_of)
	LapSpy_terrain_placing.lap("terrain_placing:132")
	if site.terrain != "FOREST":
		LapSpy_terrain_placing.lap("terrain_placing:133")
		return
	LapSpy_terrain_placing.lap("terrain_placing:134")
	for foot: Vector3 in stood:
		LapSpy_terrain_placing.lap("terrain_placing:135")
		if rng.randf() < 0.55 * minf(density, 1.5):
			LapSpy_terrain_placing.lap("terrain_placing:136")
			thicket(groups, site, rng, foot, 1.5, rng.randi_range(2, 4), under, 0.55)
	LapSpy_terrain_placing.lap("terrain_placing:137")
	for i: int in range(int(round(2.0 * minf(density, 2.0)))):
		LapSpy_terrain_placing.lap("terrain_placing:138")
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.2, rng.randi_range(4, 7),
			NatureKit.UNDERGROWTH["shrubs"] + NatureKit.UNDERGROWTH["ferns"], 0.6)
	LapSpy_terrain_placing.lap("terrain_placing:140")
	var close: Callable = func(point: Vector3) -> void:
		LapSpy_terrain_placing.lap("terrain_placing:141")
		var tree: String = str(species[rng.randi() % species.size()])
		LapSpy_terrain_placing.lap("terrain_placing:142")
		var made: Array = reach_of.call(tree, float(high.call(rng)) * 0.9)
		LapSpy_terrain_placing.lap("terrain_placing:143")
		add(groups, site, tree, point, Vector3.ONE * float(made[0]), rng.randf_range(0.0, TAU), float(made[1]) * 0.7)
	LapSpy_terrain_placing.lap("terrain_placing:144")
	if kind != "scattered":
		LapSpy_terrain_placing.lap("terrain_placing:145")
		SideDressing.band(groups, site, rng, Vector2i(2, 3), close, NatureKit.UNDERGROWTH["shrubs"] + NatureKit.UNDERGROWTH["ferns"])
	LapSpy_terrain_placing.lap("terrain_placing:146")
	scatter(groups, site, rng, rng.randi_range(4, 7), NatureKit.UNDERGROWTH["tufts"], 0.28)
	LapSpy_terrain_placing.lap("terrain_placing:147")
	scatter(groups, site, rng, rng.randi_range(1, 3), pool_or(NatureKit.pick("forest", rng, 2), ["rock_small", "rock"]), 0.5, true)
	LapSpy_terrain_placing.lap("terrain_placing:148")
	var fallen: int = 3 if variant == 3 else (1 if rng.randf() < 0.4 else 0)
	LapSpy_terrain_placing.lap("terrain_placing:149")
	for i: int in range(fallen):
		LapSpy_terrain_placing.lap("terrain_placing:150")
		var point: Vector3 = edge_point(rng, site.border_open)
		LapSpy_terrain_placing.lap("terrain_placing:151")
		if rng.randf() < 0.5:
			LapSpy_terrain_placing.lap("terrain_placing:152")
			plant(groups, site, "stump", point, rng.randf_range(0.35, 0.5), rng.randf_range(0, TAU))
		else:
			LapSpy_terrain_placing.lap("terrain_placing:154")
			strew(groups, site, "log" if rng.randf() < 0.5 else "log_small", point, rng.randf_range(1.6, 2.4), rng.randf_range(0, TAU))

static func dress_deep_forest(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		patch: Dictionary) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:158")
	var tall: Array = patch.get("tree_height", TreeHeights.pair("dark_wood"))
	LapSpy_terrain_placing.lap("terrain_placing:159")
	var species: Array = (NatureKit.TREES["tree_mirk"] as Array).duplicate()
	LapSpy_terrain_placing.lap("terrain_placing:160")
	for i: int in range(species.size() - 1, 0, -1):
		LapSpy_terrain_placing.lap("terrain_placing:161")
		var j: int = rng.randi_range(0, i)
		LapSpy_terrain_placing.lap("terrain_placing:162")
		var swap: Variant = species[i]
		LapSpy_terrain_placing.lap("terrain_placing:163")
		species[i] = species[j]
		LapSpy_terrain_placing.lap("terrain_placing:164")
		species[j] = swap
	LapSpy_terrain_placing.lap("terrain_placing:165")
	species.resize(3)
	LapSpy_terrain_placing.lap("terrain_placing:166")
	var dead: float = float(patch.get("dead_trees", 0.15))
	LapSpy_terrain_placing.lap("terrain_placing:167")
	var mood: String = site.mood
	LapSpy_terrain_placing.lap("terrain_placing:168")
	var kit: Dictionary = NatureKit.trial_deep(site.id, mood, site.region, site.species)
	LapSpy_terrain_placing.lap("terrain_placing:169")
	var taller: float = NatureKit.trial_tall(site.id, mood)
	LapSpy_terrain_placing.lap("terrain_placing:170")
	var spots: Array[Vector3] = []
	LapSpy_terrain_placing.lap("terrain_placing:171")
	for sx: float in [-1.0, 1.0]:
		LapSpy_terrain_placing.lap("terrain_placing:172")
		for sz: float in [-1.0, 1.0]:
			LapSpy_terrain_placing.lap("terrain_placing:173")
			for gx: float in [3.3, 5.2, 7.1]:
				LapSpy_terrain_placing.lap("terrain_placing:174")
				for gz: float in [3.3, 5.2, 7.1]:
					LapSpy_terrain_placing.lap("terrain_placing:175")
					if rng.randf() < 0.14:
						LapSpy_terrain_placing.lap("terrain_placing:176")
						continue
					LapSpy_terrain_placing.lap("terrain_placing:177")
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.45, 0.45)), 0.0, sz * (gz + rng.randf_range(-0.45, 0.45))))
	LapSpy_terrain_placing.lap("terrain_placing:178")
	spots.append_array(SideDressing.closed_spots(site, rng))
	LapSpy_terrain_placing.lap("terrain_placing:179")
	for point: Vector3 in spots:
		LapSpy_terrain_placing.lap("terrain_placing:180")
		if KeptClear.in_wells(site.wells, point, 0.6) or site.side.in_gap("tree", point):
			LapSpy_terrain_placing.lap("terrain_placing:181")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:182")
		var height: float = rng.randf_range(float(tall[0]), float(tall[1]))
		LapSpy_terrain_placing.lap("terrain_placing:183")
		if not kit.is_empty():
			LapSpy_terrain_placing.lap("terrain_placing:184")
			if rng.randf() > float(kit["share"]):
				LapSpy_terrain_placing.lap("terrain_placing:185")
				continue
			LapSpy_terrain_placing.lap("terrain_placing:186")
			var bare: bool = rng.randf() < maxf(dead, float(kit["dead_share"])) and not (kit["dead"] as Array).is_empty()
			LapSpy_terrain_placing.lap("terrain_placing:187")
			var from: Array = kit["dead"] if bare else kit["trees"]
			LapSpy_terrain_placing.lap("terrain_placing:188")
			var model: String = str(from[rng.randi() % from.size()])
			LapSpy_terrain_placing.lap("terrain_placing:189")
			stand_tall(groups, site, model, point, height * (rng.randf_range(0.6, 0.85) if bare else 1.0) * NatureKit.trial_height(model) * taller,
				rng.randf_range(0.0, TAU))
			LapSpy_terrain_placing.lap("terrain_placing:191")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:192")
		if rng.randf() < dead:
			LapSpy_terrain_placing.lap("terrain_placing:193")
			stand_dead(groups, site, point, height * rng.randf_range(0.55, 0.8), rng.randf_range(0.0, TAU))
			LapSpy_terrain_placing.lap("terrain_placing:194")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:195")
		var kind: String = str(species[mini(int(pow(rng.randf(), 1.4) * species.size()), species.size() - 1)])
		LapSpy_terrain_placing.lap("terrain_placing:196")
		stand_tall(groups, site, kind, point, height, rng.randf_range(0.0, TAU))
	LapSpy_terrain_placing.lap("terrain_placing:197")
	for i: int in range(5):
		LapSpy_terrain_placing.lap("terrain_placing:198")
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.0, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["ferns"] + ["plant", "bush_small"], 0.6)
	LapSpy_terrain_placing.lap("terrain_placing:199")
	SideDressing.band(groups, site, rng, Vector2i.ZERO, Callable(), NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"] + ["bush_small"])
	LapSpy_terrain_placing.lap("terrain_placing:200")
	scatter(groups, site, rng, rng.randi_range(3, 5), ["mushrooms_tan", "mushrooms_red"], 0.3)
	LapSpy_terrain_placing.lap("terrain_placing:201")
	for i: int in range(rng.randi_range(2, 4)):
		LapSpy_terrain_placing.lap("terrain_placing:202")
		var point: Vector3 = edge_point(rng, site.border_open)
		LapSpy_terrain_placing.lap("terrain_placing:203")
		if rng.randf() < 0.4:
			LapSpy_terrain_placing.lap("terrain_placing:204")
			plant(groups, site, "stump", point, rng.randf_range(0.45, 0.7), rng.randf_range(0, TAU))
		else:
			LapSpy_terrain_placing.lap("terrain_placing:206")
			strew(groups, site, "log" if rng.randf() < 0.6 else "log_small", point, rng.randf_range(2.0, 3.2), rng.randf_range(0, TAU))

static func stand_tall(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3, height: float, yaw: float) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:209")
	var rise: float = height / maxf(NatureKit.height_of(piece, site.light), 0.001)
	LapSpy_terrain_placing.lap("terrain_placing:210")
	var spread: float = rise / DEEP_STRETCH
	LapSpy_terrain_placing.lap("terrain_placing:211")
	var trunk: float = NatureKit.radius_of(piece, site.light) * spread * TRUNK_SHARE
	LapSpy_terrain_placing.lap("terrain_placing:212")
	if not fits(site.area, point, trunk, -1.0, site.roads):
		LapSpy_terrain_placing.lap("terrain_placing:213")
		return false
	LapSpy_terrain_placing.lap("terrain_placing:214")
	if not groups.has(piece):
		LapSpy_terrain_placing.lap("terrain_placing:215")
		groups[piece] = []
	LapSpy_terrain_placing.lap("terrain_placing:216")
	groups[piece].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(spread, rise, spread)), point))
	LapSpy_terrain_placing.lap("terrain_placing:217")
	return true

static func stand_dead(groups: Dictionary[String, Array], site: DressingSite, point: Vector3, height: float, yaw: float) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:220")
	if not fits(site.area, point, height * 0.03, -1.0, site.roads):
		LapSpy_terrain_placing.lap("terrain_placing:221")
		return false
	LapSpy_terrain_placing.lap("terrain_placing:222")
	if not groups.has("tree_dead"):
		LapSpy_terrain_placing.lap("terrain_placing:223")
		groups["tree_dead"] = []
	LapSpy_terrain_placing.lap("terrain_placing:224")
	groups["tree_dead"].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), point))
	LapSpy_terrain_placing.lap("terrain_placing:225")
	return true

static func dress_field(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		density: float, road: bool) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:229")
	var variant: int = site.variant
	LapSpy_terrain_placing.lap("terrain_placing:230")
	var spare: float = 0.6 if road else 1.0
	LapSpy_terrain_placing.lap("terrain_placing:231")
	scatter(groups, site, rng, int((9 if variant == 2 else 14) * density * spare), ["grass", "grass_leafs"], 0.34)
	LapSpy_terrain_placing.lap("terrain_placing:232")
	for i: int in range(int(round((2.5 if variant == 1 else 2.0) * density * spare))):
		LapSpy_terrain_placing.lap("terrain_placing:233")
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.4, rng.randi_range(6, 10), NatureKit.UNDERGROWTH["tufts"], 0.45)
	LapSpy_terrain_placing.lap("terrain_placing:234")
	if rng.randf() < 0.55 * density:
		LapSpy_terrain_placing.lap("terrain_placing:235")
		thicket(groups, site, rng, edge_point(rng, site.border_open), 1.6, rng.randi_range(2, 4), NatureKit.UNDERGROWTH["flowering" if variant == 1 else "shrubs"], 0.75)
	LapSpy_terrain_placing.lap("terrain_placing:236")
	if variant == 1:
		LapSpy_terrain_placing.lap("terrain_placing:237")
		for i: int in range(2):
			LapSpy_terrain_placing.lap("terrain_placing:238")
			thicket(groups, site, rng, edge_point(rng, site.border_open), 1.6, rng.randi_range(3, 5), ["flower_yellow", "flower_purple", "fern"], 0.24)
	elif variant == 2:
		LapSpy_terrain_placing.lap("terrain_placing:240")
		for i: int in range(2):
			LapSpy_terrain_placing.lap("terrain_placing:241")
			thicket(groups, site, rng, edge_point(rng, site.border_open), 1.8, rng.randi_range(3, 5),
				pool_or(NatureKit.pick("stones", rng, 3), NatureKit.UNDERGROWTH["stones"]), 0.35, true)

static func dress_brush(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		density: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:246")
	var variant: int = site.variant
	LapSpy_terrain_placing.lap("terrain_placing:247")
	var shrubs: Array[String] = brush_kinds(site)
	LapSpy_terrain_placing.lap("terrain_placing:248")
	var patches: int = int(round(float(BRUSH_PATCHES[brush_amount(site.words)]) * minf(density, 2.0)))
	LapSpy_terrain_placing.lap("terrain_placing:249")
	for i: int in range(patches):
		LapSpy_terrain_placing.lap("terrain_placing:250")
		var centre: Vector3 = edge_point(rng, site.border_open)
		LapSpy_terrain_placing.lap("terrain_placing:251")
		thicket(groups, site, rng, centre, 2.2 if variant == 1 else 1.8, rng.randi_range(5, 9), shrubs,
			1.35 if variant == 1 else 1.05, false, true)
		LapSpy_terrain_placing.lap("terrain_placing:253")
		thicket(groups, site, rng, centre, 2.8, rng.randi_range(2, 4), NatureKit.UNDERGROWTH["ferns"] + ["grass_large"], 0.35)
	LapSpy_terrain_placing.lap("terrain_placing:254")
	scatter(groups, site, rng, int(8 * density), NatureKit.UNDERGROWTH["tufts"], 0.28)
	LapSpy_terrain_placing.lap("terrain_placing:255")
	if variant == 2:
		LapSpy_terrain_placing.lap("terrain_placing:256")
		scatter(groups, site, rng, rng.randi_range(4, 7), pool_or(NatureKit.pick("stones", rng, 3), NatureKit.UNDERGROWTH["stones"]), 0.5, true)

static func first_named(named: Array, words: String, otherwise: String) -> String:
	LapSpy_terrain_placing.lap("terrain_placing:259")
	for entry: Array in named:
		LapSpy_terrain_placing.lap("terrain_placing:260")
		if WordLists.rx(entry[1]).search(words) != null:
			LapSpy_terrain_placing.lap("terrain_placing:261")
			return entry[0]
	LapSpy_terrain_placing.lap("terrain_placing:262")
	return otherwise

static func brush_look(words: String) -> String:
	LapSpy_terrain_placing.lap("terrain_placing:265")
	return first_named(BRUSH_KEYS, words, "mixed")

static func brush_amount(words: String) -> String:
	LapSpy_terrain_placing.lap("terrain_placing:268")
	return first_named(AMOUNT_KEYS, words, "some")

static func brush_kinds(site: DressingSite) -> Array[String]:
	LapSpy_terrain_placing.lap("terrain_placing:271")
	var listed: Array[String] = []
	LapSpy_terrain_placing.lap("terrain_placing:272")
	listed.assign(NatureKit.BRUSH_LOOKS[brush_look(site.words)])
	LapSpy_terrain_placing.lap("terrain_placing:273")
	var present: Array[String] = NatureKit.present(listed).duplicate()
	LapSpy_terrain_placing.lap("terrain_placing:274")
	if present.is_empty():
		LapSpy_terrain_placing.lap("terrain_placing:275")
		return listed.slice(0, BRUSH_KINDS)
	LapSpy_terrain_placing.lap("terrain_placing:276")
	var rng := RandomNumberGenerator.new()
	LapSpy_terrain_placing.lap("terrain_placing:277")
	rng.seed = (site.key + ":brush").hash()
	LapSpy_terrain_placing.lap("terrain_placing:278")
	var chosen: Array[String] = [present.pop_at(0)]
	LapSpy_terrain_placing.lap("terrain_placing:279")
	while chosen.size() < BRUSH_KINDS and not present.is_empty():
		LapSpy_terrain_placing.lap("terrain_placing:280")
		chosen.append(present.pop_at(rng.randi() % present.size()))
	LapSpy_terrain_placing.lap("terrain_placing:281")
	return chosen

static func dress_high_country(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		positions: Array[Vector3], density: float, massif: bool = false, slope_sides: Array[int] = []) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:285")
	var variant: int = site.variant
	LapSpy_terrain_placing.lap("terrain_placing:286")
	var mountain: bool = site.terrain == "MOUNTAINS"
	LapSpy_terrain_placing.lap("terrain_placing:287")
	var count: int = 0 if massif else (2 if variant == 1 else 1) if mountain else (1 if variant == 1 or rng.randf() < 0.5 else 0)
	LapSpy_terrain_placing.lap("terrain_placing:288")
	var tors: Array[String] = pool_or(NatureKit.pick("tors", rng, 2), ["outcrop_b", "outcrop_c"])
	LapSpy_terrain_placing.lap("terrain_placing:289")
	var boulders: Array[String] = pool_or(NatureKit.pick("boulders", rng, 3), ["boulder", "rock"])
	LapSpy_terrain_placing.lap("terrain_placing:290")
	var big: Array[String] = tors if (variant == 1 and not mountain) else boulders
	LapSpy_terrain_placing.lap("terrain_placing:291")
	var stones: Array[String] = pool_or(NatureKit.pick("scree" if variant == 2 else "stones", rng, 3),
		NatureKit.UNDERGROWTH["stones"] if variant == 2 else ["rock_small", "rock_flat"])
	LapSpy_terrain_placing.lap("terrain_placing:293")
	var spots: Array[Vector3] = group_spots(positions, mini(count, positions.size()), slope_sides)
	LapSpy_terrain_placing.lap("terrain_placing:294")
	for at: Vector3 in spots:
		LapSpy_terrain_placing.lap("terrain_placing:295")
		var width: float = rng.randf_range(2.8, 4.0) if mountain else rng.randf_range(1.8, 2.6)
		LapSpy_terrain_placing.lap("terrain_placing:296")
		var pieces: int = rng.randi_range(3, 5) if mountain else rng.randi_range(2, 3)
		LapSpy_terrain_placing.lap("terrain_placing:297")
		var turn: float = rng.randf_range(0.0, TAU)
		LapSpy_terrain_placing.lap("terrain_placing:298")
		strew(groups, site, big[rng.randi() % big.size()], at, width, rng.randf_range(0.0, TAU))
		LapSpy_terrain_placing.lap("terrain_placing:299")
		for k: int in range(1, pieces):
			LapSpy_terrain_placing.lap("terrain_placing:300")
			var way: float = turn + TAU * float(k) / float(pieces) + rng.randf_range(-0.4, 0.4)
			LapSpy_terrain_placing.lap("terrain_placing:301")
			var w: float = width * rng.randf_range(0.45, 0.75)
			LapSpy_terrain_placing.lap("terrain_placing:302")
			var reach: float = width * 0.5 + w * rng.randf_range(0.05, 0.3)
			LapSpy_terrain_placing.lap("terrain_placing:303")
			strew(groups, site, big[rng.randi() % big.size()], at + Vector3(cos(way), 0.0, sin(way)) * reach, w, rng.randf_range(0.0, TAU))
		LapSpy_terrain_placing.lap("terrain_placing:304")
		thicket(groups, site, rng, at, width * 1.1, rng.randi_range(3, 6) if mountain else rng.randi_range(2, 4), stones, 0.4, true)
	LapSpy_terrain_placing.lap("terrain_placing:305")
	for side: int in slope_sides:
		LapSpy_terrain_placing.lap("terrain_placing:306")
		for k: int in range(2):
			LapSpy_terrain_placing.lap("terrain_placing:307")
			thicket(groups, site, rng, side_point(rng, side), 2.6, rng.randi_range(4, 6), boulders + stones, 0.55, true)
	LapSpy_terrain_placing.lap("terrain_placing:308")
	if not massif:
		LapSpy_terrain_placing.lap("terrain_placing:309")
		scatter(groups, site, rng, (6 if variant == 2 else 2) if mountain else (4 if variant == 2 else 2), stones, 0.45, true)
	LapSpy_terrain_placing.lap("terrain_placing:310")
	if density <= 0.0:
		LapSpy_terrain_placing.lap("terrain_placing:311")
		return
	LapSpy_terrain_placing.lap("terrain_placing:312")
	var drifts: int = 1 if mountain else 3
	LapSpy_terrain_placing.lap("terrain_placing:313")
	for i: int in range(drifts):
		LapSpy_terrain_placing.lap("terrain_placing:314")
		thicket(groups, site, rng, edge_point(rng, site.border_open), 2.4, rng.randi_range(5, 8), NatureKit.UNDERGROWTH["tufts"], 0.4)
	LapSpy_terrain_placing.lap("terrain_placing:315")
	scatter(groups, site, rng, int((3 if mountain else 8) * density), ["grass", "grass_leafs"], 0.32)
	LapSpy_terrain_placing.lap("terrain_placing:316")
	if not mountain and rng.randf() < 0.6 * density:
		LapSpy_terrain_placing.lap("terrain_placing:317")
		thicket(groups, site, rng, edge_point(rng, site.border_open), 1.4, rng.randi_range(2, 3), ["bush_small", "bush", "fern"], 0.6)

static func group_spots(positions: Array[Vector3], count: int, slope_sides: Array[int] = []) -> Array[Vector3]:
	LapSpy_terrain_placing.lap("terrain_placing:320")
	var taken: Array[Vector3] = []
	LapSpy_terrain_placing.lap("terrain_placing:321")
	if count <= 0 or positions.is_empty():
		LapSpy_terrain_placing.lap("terrain_placing:322")
		return taken
	LapSpy_terrain_placing.lap("terrain_placing:323")
	var first: Vector3 = positions[0]
	LapSpy_terrain_placing.lap("terrain_placing:324")
	if not slope_sides.is_empty():
		LapSpy_terrain_placing.lap("terrain_placing:325")
		var toward: Vector3 = SIDE_NORMALS[slope_sides[0]]
		LapSpy_terrain_placing.lap("terrain_placing:326")
		for point: Vector3 in positions:
			LapSpy_terrain_placing.lap("terrain_placing:327")
			if point.dot(toward) > first.dot(toward):
				LapSpy_terrain_placing.lap("terrain_placing:328")
				first = point
	LapSpy_terrain_placing.lap("terrain_placing:329")
	taken.append(first)
	LapSpy_terrain_placing.lap("terrain_placing:330")
	while taken.size() < count:
		LapSpy_terrain_placing.lap("terrain_placing:331")
		var best: Vector3 = positions[0]
		LapSpy_terrain_placing.lap("terrain_placing:332")
		var best_d: float = -1.0
		LapSpy_terrain_placing.lap("terrain_placing:333")
		for point: Vector3 in positions:
			LapSpy_terrain_placing.lap("terrain_placing:334")
			var near: float = INF
			LapSpy_terrain_placing.lap("terrain_placing:335")
			for t: Vector3 in taken:
				LapSpy_terrain_placing.lap("terrain_placing:336")
				near = minf(near, point.distance_to(t))
			LapSpy_terrain_placing.lap("terrain_placing:337")
			if near > best_d:
				LapSpy_terrain_placing.lap("terrain_placing:338")
				best_d = near
				LapSpy_terrain_placing.lap("terrain_placing:339")
				best = point
		LapSpy_terrain_placing.lap("terrain_placing:340")
		taken.append(best)
	LapSpy_terrain_placing.lap("terrain_placing:341")
	return taken

static func side_point(rng: RandomNumberGenerator, side: int) -> Vector3:
	LapSpy_terrain_placing.lap("terrain_placing:344")
	var normal: Vector3 = SIDE_NORMALS[posmod(side, 4)]
	LapSpy_terrain_placing.lap("terrain_placing:345")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_terrain_placing.lap("terrain_placing:346")
	return normal * rng.randf_range(5.2, 6.6) + tangent * rng.randf_range(-5.0, 5.0)

static func clean_top(name: String) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:349")
	return WordLists.rx("terrain_dressing.CLEAN_TOP").search(name) != null

static func words_rock_is_a_top(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:352")
	if clean_top(catalogue.room_table.name_of(id)):
		LapSpy_terrain_placing.lap("terrain_placing:353")
		return true
	LapSpy_terrain_placing.lap("terrain_placing:354")
	for direction: String in catalogue.exits_of(id):
		LapSpy_terrain_placing.lap("terrain_placing:355")
		for target: String in catalogue.room_table.leads(id, direction):
			LapSpy_terrain_placing.lap("terrain_placing:356")
			if clean_top(catalogue.room_table.name_of(target)):
				LapSpy_terrain_placing.lap("terrain_placing:357")
				return true
	LapSpy_terrain_placing.lap("terrain_placing:358")
	return false

static func drop_rocks(groups: Dictionary[String, Array], light: bool) -> int:
	LapSpy_terrain_placing.lap("terrain_placing:361")
	for kind: String in groups.keys():
		LapSpy_terrain_placing.lap("terrain_placing:362")
		if NatureKit.is_rock(kind, light):
			LapSpy_terrain_placing.lap("terrain_placing:363")
			groups.erase(kind)
	LapSpy_terrain_placing.lap("terrain_placing:364")
	return count_pieces(groups)

static func count_pieces(groups: Dictionary[String, Array]) -> int:
	LapSpy_terrain_placing.lap("terrain_placing:367")
	var n: int = 0
	LapSpy_terrain_placing.lap("terrain_placing:368")
	for kind: String in groups:
		LapSpy_terrain_placing.lap("terrain_placing:369")
		n += (groups[kind] as Array).size()
	LapSpy_terrain_placing.lap("terrain_placing:370")
	return n

static func edge_point(rng: RandomNumberGenerator, open: Array = []) -> Vector3:
	LapSpy_terrain_placing.lap("terrain_placing:373")
	var point: Vector3 = Vector3.ZERO
	LapSpy_terrain_placing.lap("terrain_placing:374")
	for draw: int in range(3):
		LapSpy_terrain_placing.lap("terrain_placing:375")
		var along: float = rng.randf_range(3.4, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		LapSpy_terrain_placing.lap("terrain_placing:376")
		var out: float = rng.randf_range(4.6, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		LapSpy_terrain_placing.lap("terrain_placing:377")
		point = Vector3(along, 0.0, out) if rng.randf() < 0.5 else Vector3(out, 0.0, along)
		LapSpy_terrain_placing.lap("terrain_placing:378")
		if closed_lean(open, point) >= 0.8:
			LapSpy_terrain_placing.lap("terrain_placing:379")
			break
	LapSpy_terrain_placing.lap("terrain_placing:380")
	return point

static func thicket(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		centre: Vector3, spread: float, count: int, kinds: Array, height: float, lying: bool = false, dealt: bool = false) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:384")
	var first: int = rng.randi() % kinds.size() if dealt else 0
	LapSpy_terrain_placing.lap("terrain_placing:385")
	for i: int in range(count):
		LapSpy_terrain_placing.lap("terrain_placing:386")
		var angle: float = rng.randf_range(0.0, TAU)
		LapSpy_terrain_placing.lap("terrain_placing:387")
		var reach: float = spread * sqrt(rng.randf())
		LapSpy_terrain_placing.lap("terrain_placing:388")
		var point := centre + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
		LapSpy_terrain_placing.lap("terrain_placing:389")
		if absf(point.x) > 7.6 or absf(point.z) > 7.6 or KeptClear.in_wells(site.wells, point, 0.3):
			LapSpy_terrain_placing.lap("terrain_placing:390")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:391")
		var kind: String = str(kinds[(first + i) % kinds.size()]) if dealt else str(kinds[mini(int(pow(rng.randf(), 1.7) * kinds.size()), kinds.size() - 1)])
		LapSpy_terrain_placing.lap("terrain_placing:392")
		var drawn: float = 0.0 if lying else NatureKit.drawn_height(kind, site.light)
		LapSpy_terrain_placing.lap("terrain_placing:393")
		var size: float = (drawn if drawn > 0.0 else height) * rng.randf_range(0.7, 1.3) * (1.0 - 0.4 * reach / maxf(spread, 0.01))
		LapSpy_terrain_placing.lap("terrain_placing:394")
		if lying:
			LapSpy_terrain_placing.lap("terrain_placing:395")
			strew(groups, site, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			LapSpy_terrain_placing.lap("terrain_placing:397")
			plant(groups, site, kind, point, size, rng.randf_range(0.0, TAU))

static func scatter(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator,
		count: int, kinds: Array, height: float, lying: bool = false) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:401")
	for i: int in range(count):
		LapSpy_terrain_placing.lap("terrain_placing:402")
		var point: Vector3 = lean_point(site.border_open, rng, 7.2)
		LapSpy_terrain_placing.lap("terrain_placing:403")
		if KeptClear.in_wells(site.wells, point, 0.3):
			LapSpy_terrain_placing.lap("terrain_placing:404")
			continue
		LapSpy_terrain_placing.lap("terrain_placing:405")
		var kind: String = str(kinds[rng.randi() % kinds.size()])
		LapSpy_terrain_placing.lap("terrain_placing:406")
		var size: float = height * rng.randf_range(0.7, 1.3)
		LapSpy_terrain_placing.lap("terrain_placing:407")
		if lying:
			LapSpy_terrain_placing.lap("terrain_placing:408")
			strew(groups, site, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			LapSpy_terrain_placing.lap("terrain_placing:410")
			plant(groups, site, kind, point, size, rng.randf_range(0.0, TAU))

static func fits(area: ActiveArea, point: Vector3, radius: float, trunk: float = -1.0, roads: Dictionary = NO_ROADS,
		height: float = INF) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:414")
	return area.allows(point, radius, height, trunk) and (roads.is_empty() or RoadLines.clear_of_roads(roads, point, radius if trunk < 0.0 else trunk, trunk >= 0.0))

static func add(groups: Dictionary[String, Array], site: DressingSite, kind: String, point: Vector3, size: Vector3,
		yaw: float, footprint: float = -1.0) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:418")
	if not stands(site.area, site.roads, site.side, kind, point, size, footprint, site.light):
		LapSpy_terrain_placing.lap("terrain_placing:419")
		return false
	LapSpy_terrain_placing.lap("terrain_placing:420")
	if not groups.has(kind): groups[kind] = []
	LapSpy_terrain_placing.lap("terrain_placing:421")
	groups[kind].append(Transform3D(Basis(Vector3.UP, yaw).scaled(size), NatureKit.rooted(kind, point, size.y, site.light)))
	LapSpy_terrain_placing.lap("terrain_placing:422")
	return true

static func stands(area: ActiveArea, roads: Dictionary, side: SideDressing.Wood, kind: String, point: Vector3, size: Vector3,
		footprint: float = -1.0, light: bool = GraphicsWords.light()) -> bool:
	LapSpy_terrain_placing.lap("terrain_placing:426")
	var radius: float = footprint if footprint >= 0.0 else minf(maxf(size.x, size.z), MAX_FOOTPRINT)
	LapSpy_terrain_placing.lap("terrain_placing:427")
	var tree: bool = kind.begins_with("tree") or NatureKit.is_kit_tree(kind, light)
	LapSpy_terrain_placing.lap("terrain_placing:428")
	var tall: float = NatureKit.height_of(kind, light) * size.y if NatureKit.has(kind) else INF
	LapSpy_terrain_placing.lap("terrain_placing:429")
	return radius <= MAX_FOOTPRINT and fits(area, point, radius, radius * TRUNK_SHARE if tree else -1.0, roads, tall) and side.keeps(kind, point)

static func reed_beds(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, marsh: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:432")
	var beds: int = int(round(lerpf(float(REED_BEDS.x), float(REED_BEDS.y), clampf((marsh - 0.5) * 2.0, 0.0, 1.0))))
	LapSpy_terrain_placing.lap("terrain_placing:433")
	var laid: int = 0
	LapSpy_terrain_placing.lap("terrain_placing:434")
	for bed: int in range(beds):
		LapSpy_terrain_placing.lap("terrain_placing:435")
		var quarter: int = (bed + rng.randi_range(0, 3)) % 4
		LapSpy_terrain_placing.lap("terrain_placing:436")
		var lo: float = ActiveArea.RADIUS * 0.75
		LapSpy_terrain_placing.lap("terrain_placing:437")
		var hi: float = maxf(Grid.SIZE * 0.44 - REED_BED_RADIUS * 0.6, lo)
		LapSpy_terrain_placing.lap("terrain_placing:438")
		var middle := Vector3(rng.randf_range(lo, hi) * (1.0 if quarter % 2 == 0 else -1.0), 0.0,
			rng.randf_range(lo, hi) * (1.0 if quarter < 2 else -1.0))
		LapSpy_terrain_placing.lap("terrain_placing:440")
		var count: int = rng.randi_range(REED_CLUMP.x, REED_CLUMP.y)
		LapSpy_terrain_placing.lap("terrain_placing:441")
		for i: int in range(count):
			LapSpy_terrain_placing.lap("terrain_placing:442")
			if laid >= REED_MOST:
				LapSpy_terrain_placing.lap("terrain_placing:443")
				return
			LapSpy_terrain_placing.lap("terrain_placing:444")
			var angle: float = rng.randf_range(0.0, TAU)
			LapSpy_terrain_placing.lap("terrain_placing:445")
			var reach: float = REED_BED_RADIUS * sqrt(rng.randf()) * rng.randf_range(0.6, 1.0)
			LapSpy_terrain_placing.lap("terrain_placing:446")
			var point: Vector3 = middle + Vector3(cos(angle), 0.0, sin(angle)) * reach
			LapSpy_terrain_placing.lap("terrain_placing:447")
			if absf(point.x) > Grid.SIZE * 0.47 or absf(point.z) > Grid.SIZE * 0.47 or KeptClear.in_wells(site.wells, point, 0.2):
				LapSpy_terrain_placing.lap("terrain_placing:448")
				continue
			LapSpy_terrain_placing.lap("terrain_placing:449")
			var tall: float = REED_BED_TALL * rng.randf_range(0.7, 1.3)
			LapSpy_terrain_placing.lap("terrain_placing:450")
			var reed: String = NatureKit.ordinary_reed(tall, site.light)
			LapSpy_terrain_placing.lap("terrain_placing:451")
			var before: int = (groups.get(reed, []) as Array).size()
			LapSpy_terrain_placing.lap("terrain_placing:452")
			add(groups, site, reed, point, Vector3.ONE * NatureKit.scale_for(reed, tall, site.light), rng.randf_range(0, TAU), REED_STALK)
			LapSpy_terrain_placing.lap("terrain_placing:453")
			if (groups.get(reed, []) as Array).size() > before:
				LapSpy_terrain_placing.lap("terrain_placing:454")
				laid += 1

static func floor_growth(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, step: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:457")
	var kinds: Array = NatureKit.UNDERGROWTH["shrubs"]
	LapSpy_terrain_placing.lap("terrain_placing:458")
	var across: int = int(FLOOR_REACH * 2.0 / step) + 1
	LapSpy_terrain_placing.lap("terrain_placing:459")
	for x: int in range(across):
		LapSpy_terrain_placing.lap("terrain_placing:460")
		for z: int in range(across):
			LapSpy_terrain_placing.lap("terrain_placing:461")
			var point := Vector3(x * step - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * step, 0.0,
				z * step - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * step)
			LapSpy_terrain_placing.lap("terrain_placing:463")
			if KeptClear.in_wells(site.wells, point, 0.3):
				LapSpy_terrain_placing.lap("terrain_placing:464")
				continue
			LapSpy_terrain_placing.lap("terrain_placing:465")
			plant(groups, site, str(kinds[rng.randi() % kinds.size()]), point, ActiveArea.LOW * rng.randf_range(FLOOR_LEAST, 1.0),
				rng.randf_range(0.0, TAU))

static func sapling_fill(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:469")
	var across: int = int(FLOOR_REACH * 2.0 / SAPLING_STEP) + 1
	LapSpy_terrain_placing.lap("terrain_placing:470")
	var pool: Array[String] = NatureKit.trial_swap_pool(NatureKit.trial_looks(), [NatureKit.SAPLING] as Array[String])
	LapSpy_terrain_placing.lap("terrain_placing:471")
	for x: int in range(across):
		LapSpy_terrain_placing.lap("terrain_placing:472")
		for z: int in range(across):
			LapSpy_terrain_placing.lap("terrain_placing:473")
			var point := Vector3(x * SAPLING_STEP - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * SAPLING_STEP, 0.0,
				z * SAPLING_STEP - FLOOR_REACH + rng.randf_range(-0.4, 0.4) * SAPLING_STEP)
			LapSpy_terrain_placing.lap("terrain_placing:475")
			if KeptClear.in_wells(site.wells, point, 0.3):
				LapSpy_terrain_placing.lap("terrain_placing:476")
				continue
			LapSpy_terrain_placing.lap("terrain_placing:477")
			var piece: String = pool[rng.randi() % pool.size()]
			LapSpy_terrain_placing.lap("terrain_placing:478")
			var before: int = (groups.get(piece, []) as Array).size()
			LapSpy_terrain_placing.lap("terrain_placing:479")
			plant(groups, site, piece, point, rng.randf_range(SAPLING_TALL.x, SAPLING_TALL.y), rng.randf_range(0.0, TAU))
			LapSpy_terrain_placing.lap("terrain_placing:480")
			if (groups.get(piece, []) as Array).size() > before:
				LapSpy_terrain_placing.lap("terrain_placing:481")
				site.counted.append(groups[piece].back())

static func plant(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3,
		height: float, yaw: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:485")
	var scale: float = NatureKit.scale_for(piece, height, site.light)
	LapSpy_terrain_placing.lap("terrain_placing:486")
	add(groups, site, piece, point, Vector3.ONE * scale, yaw, NatureKit.radius_of(piece, site.light) * scale)

static func crag(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3,
		width: float, height: float, yaw: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:490")
	var radius: float = NatureKit.radius_of(piece, site.light)
	LapSpy_terrain_placing.lap("terrain_placing:491")
	var spread: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	LapSpy_terrain_placing.lap("terrain_placing:492")
	var rise: float = height / maxf(NatureKit.height_of(piece, site.light), 0.001)
	LapSpy_terrain_placing.lap("terrain_placing:493")
	add(groups, site, piece, point, Vector3(spread, rise, spread), yaw, width * 0.5)

static func strew(groups: Dictionary[String, Array], site: DressingSite, piece: String, point: Vector3,
		width: float, yaw: float) -> void:
	LapSpy_terrain_placing.lap("terrain_placing:497")
	var radius: float = NatureKit.radius_of(piece, site.light)
	LapSpy_terrain_placing.lap("terrain_placing:498")
	var scale: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	LapSpy_terrain_placing.lap("terrain_placing:499")
	add(groups, site, piece, point, Vector3.ONE * scale, yaw, width * 0.5)
