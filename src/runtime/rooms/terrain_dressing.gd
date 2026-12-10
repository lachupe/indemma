class_name TerrainDressing
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")


const VARIANTS: Dictionary = {
	"FOREST": 4, "FIELD": 3, "ROAD": 3, "BRUSH": 3, "HILLS": 3, "MOUNTAINS": 3,
}

const MAX_FOOTPRINT: float = 2.6

const GROUND_PIECES: Array[String] = ["mound", "slab"]

const MAX_TREE_HEIGHT: float = 7.5

static var shared_meshes: Dictionary[String, Mesh] = {}

static func build_cave_details(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":cave-v1").hash()
	var pillars: Mesh = CaveKit.mesh("pillar", room.masonry, room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
	var rubble: Mesh = CaveKit.mesh("rubble", room.masonry, room.wall_kit)

	var relief: PackedFloat32Array = room.ground_facts.relief
	if pillars != null:
		var placed: Array[Transform3D] = []
		if room.hewn:
			placed = []
		elif room.masonry == "worked":
			placed = colonnade(room, catalogue)
			var parts: Array[Mesh] = CaveKit.pillar_parts(room.wall_kit, OverlayKeys.stable_key(catalogue, room.id)) \
				if WallKits.base(room.wall_kit) == room.masonry else ([] as Array[Mesh])
			var tops: PackedFloat32Array = []
			for index: int in range(placed.size()):
				var top: float = pillars.get_aabb().end.y
				if room._overlay != null and room.sky != BakedRooms.OPEN:
					var over: float = RoomCeiling.height_over(room, catalogue, room._overlay, placed[index].origin) + 0.15
					if over > 1.5:
						top = over
				tops.append(top)
				if parts.is_empty() and pillars.get_aabb().end.y > 0.0:
					placed[index] = Transform3D(placed[index].basis.scaled(Vector3(1.0, top / pillars.get_aabb().end.y, 1.0)),
						placed[index].origin)
			if not parts.is_empty() and not placed.is_empty():
				if not relief.is_empty():
					settle_on_ground(placed, relief, "pillar", room.ground_facts.land_edge,
						room.ground_facts.relief_scale)
				var by_part: Dictionary = {}
				for index: int in range(placed.size()):
					for piece: Array in CaveKit.pillar_stack(parts, tops[index]):
						if not by_part.has(piece[0]):
							by_part[piece[0]] = [] as Array[Transform3D]
						(by_part[piece[0]] as Array[Transform3D]).append(Transform3D(placed[index].basis.scaled(Vector3(1.0, float(piece[2]), 1.0)),
							placed[index].origin + Vector3.UP * float(piece[1])))
				for part: int in range(3):
					if by_part.has(parts[part]):
						batch(room, PILLAR_BATCHES[part], parts[part], by_part[parts[part]])
				placed = []
		elif smooth_floor(catalogue, room.id):
			placed = []
		else:
			placed = [] as Array[Transform3D] if CaveRoomField.of(room) != null else stalagmites(rng, RoomArea.dressing_of(room))
		if not relief.is_empty() or room.has_meta(CaveRoomField.META):
			settle_on_ground(placed, relief, "pillar", room.ground_facts.land_edge,
				room.ground_facts.relief_scale, Placement.each_point(CaveRoomField.ground_of(room)))
		batch(room, "CavePillars", CaveFormations.or_pillar(pillars, room), placed)

	if rubble == null or room.has_meta(CaveRoomField.META):
		return
	var scatter: Array[Transform3D] = []
	for i: int in range(3):
		var point := Vector3(rng.randf_range(-6.0, 6.0), 0.03, rng.randf_range(-6.0, 6.0))
		if not fits(RoomArea.dressing_of(room), point, 1.0):
			continue
		scatter.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(0.5, 1.0, 0.5)), point))
	if not relief.is_empty():
		settle_on_ground(scatter, relief, "rubble", room.ground_facts.land_edge,
				room.ground_facts.relief_scale)
	batch(room, "CaveFloor", rubble, scatter)

static func colonnade(room: MapRoomView, catalogue: MapCatalogue) -> Array[Transform3D]:
	var ways: int = 0
	for direction: String in Grid.SIDES:
		if KnownExits.shown(catalogue, room.id, direction):
			ways += 1
	var placed: Array[Transform3D] = []
	if ways < 3:
		return placed
	const OFFSET: float = 4.6
	for x: float in [-OFFSET, OFFSET]:
		for z: float in [-OFFSET, OFFSET]:
			placed.append(Transform3D(Basis().scaled(Vector3(0.85, 1.0, 0.85)), Vector3(x, 0.0, z)))
	return placed

static func smooth_floor(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue != null and catalogue.rooms.has(id) and WordLists.rx("terrain_dressing.SMOOTH_FLOOR").search(RoomWords.joined(catalogue, id)) != null

static func stalagmites(rng: RandomNumberGenerator, area: ActiveArea) -> Array[Transform3D]:
	var placed: Array[Transform3D] = []
	for i: int in range(20):
		var point := Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0))
		var size: float = rng.randf_range(0.45, 0.95)
		if not fits(area, point, 1.3 * size):
			continue
		placed.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, rng.randf_range(0.5, 1.0), size)),
			point))
		if placed.size() >= 3:
			break
	return placed

const PILLAR_BATCHES: Array[String] = ["CavePillarFeet", "CavePillars", "CavePillarHeads"]

static func batch(room: MapRoomView, label: String, mesh: Mesh, placements: Array[Transform3D]) -> void:
	if placements.is_empty():
		return
	var material: ShaderMaterial = room.kit_material(mesh)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = placements.size()
	for i: int in range(placements.size()):
		instances.set_instance_transform(i, placements[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = instances
	node.material_override = material
	node.set_meta("decorative", true)
	BatchPoses.keep(node, placements)
	room.add_child(node)

static func variant_of(catalogue: MapCatalogue, id: String, terrain: String, patch: Dictionary) -> int:
	var count: int = int(VARIANTS.get(terrain, 1))
	if count <= 1:
		return 0
	if patch.has("variant"):
		return int(patch["variant"]) % count
	return absi((OverlayKeys.stable_key(catalogue, id) + ":variant").hash()) % count

static func accent_draws(patch: Dictionary, rng: RandomNumberGenerator, area: ActiveArea, roads: Dictionary = NO_ROADS) -> Array[Dictionary]:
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
		var radius: float = NatureKit.radius_of(piece) * NatureKit.scale_for(piece, height)
		if radius > MAX_FOOTPRINT or not fits(area, point, radius, -1.0, roads):
			continue
		result.append({"piece": piece, "point": point, "height": height, "yaw": yaw})
	return result

static func ground_material(room: MapRoomView, mesh: Mesh, tint: Color) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
		tint.lerp(Color.WHITE, 0.35), room.kit_saturation)

static func build_details(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":terrain-v1").hash()
	_dressing_room = room
	room.remove_meta(DialRanks.COUNTED)
	var groups: Dictionary[String, Array] = {}
	var terrain: String = room.terrain
	var border_open: Array = open_sides_of(catalogue, room.id) if terrain in BORDER_TERRAINS else []
	room.set_meta(BORDER_OPEN, border_open); SideDressing.begin(catalogue, room.id, terrain in BORDER_TERRAINS)
	var density: float = room.vegetation
	var tree_scale: float = float(patch.get("tree_scale", 0.8))
	var ground_tint := Color(str(patch.get("ground_color", MapRoomView.COLORS.get(terrain, "73796c"))))
	accent_draws(patch, rng, dressing_area(), dressing_roads())
	FrameBudget.begin(&"dress.plan")
	var positions: Array[Vector3] = []
	for i: int in range(64):
		var point: Vector3 = lean_point(border_open, rng, 6.7)
		if RoomExits.in_stairwell(room, point, 0.0): continue
		positions.append(point)
	var deep: bool = float(patch.get("canopy", 0.0)) > 0.0 and terrain in DEEP_TERRAINS and not room.has_meta("canopy")
	var tier: StringName = Canopy.NONE if deep or room.has_meta("canopy") else BakedRooms.canopy(catalogue, room.id)
	var wood: bool = deep or tier == Canopy.CLOSED or tier == Canopy.SHADED
	if wood or terrain == "FOREST":
		room.tree_mood = NatureKit.room_mood(catalogue, room.id)
		room.tree_species = TreeSpecies.room_species(catalogue, room.id)
	if deep or (terrain == "FOREST" and not wood): SideDressing.wood_sides(room, border_open)
	if deep:
		dress_deep_forest(groups, room, rng, patch, catalogue, overlay)
	elif wood:
		CanopyWood.dress(groups, room, rng, catalogue, tier)
	match terrain if not wood else "":
		"FOREST":
			dress_forest(groups, room, rng, catalogue, density, tree_scale)
		"FIELD", "ROAD":
			dress_field(groups, room, rng, density, terrain == "ROAD")
		"BRUSH":
			dress_brush(groups, room, rng, density)
		"HILLS", "MOUNTAINS":
			var massif: bool = catalogue.layout != null and catalogue.layout.ground != null \
				and not catalogue.layout.ground.massif_style(room.id).is_empty()
			var slope_sides: Array[int] = []
			for side: int in range(4):
				if str(BakedEdges.side_style_of(BakedEdges.side_facts_on(catalogue, room.id, side, []), "rock").get("kind", "")) == "scree":
					slope_sides.append(side)
			dress_high_country(groups, room, rng, positions, density, massif, slope_sides)
		"SHALLOW":
			var marsh: float = catalogue.layout.ground.marshiness(room.id)
			var reeds: int = int(round(lerpf(8.0, 22.0, marsh)))
			var stones: int = int(round(lerpf(7.0, 1.0, marsh)))
			var bed: Array[String] = pool_or(NatureKit.pick("water", rng, 3), ["rock_small"])
			for i: int in range(mini(reeds + stones, positions.size())):
				var size: float = rng.randf_range(0.7, 1.35)
				if i < reeds: plant(groups, "reed", positions[i], 0.45 * size, rng.randf_range(0, TAU))
				else: strew(groups, bed[i % bed.size()], positions[i] + Vector3.UP * 0.02, 0.5 * size, rng.randf_range(0, TAU))
			if marsh > 0.5:
				scatter(groups, room, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.3)
				reed_beds(groups, room, rng, marsh)
		"RAPIDS":
			var big: Array[String] = pool_or(NatureKit.pick("water_big", rng, 2), ["rock"])
			var small: Array[String] = pool_or(NatureKit.pick("water", rng, 2), ["rock_small"])
			for i: int in range(mini(10, positions.size())):
				strew(groups, big[i % big.size()] if i < 6 else small[i % small.size()], positions[i] + Vector3.UP * 0.05,
					rng.randf_range(0.6, 1.2) if i < 6 else rng.randf_range(0.3, 0.55), rng.randf_range(0, TAU))
		"UNDERWATER":
			for i: int in range(mini(8, positions.size())):
				plant(groups, "reed", positions[i], 0.3 * rng.randf_range(0.7, 1.3), rng.randf_range(0, TAU))
	if tier == Canopy.LONE: CanopyWood.dress(groups, room, rng, catalogue, tier)
	FrameBudget.end(&"dress.plan")
	FrameBudget.begin(&"dress.sides")
	SideDressing.dress(groups, room, catalogue)
	FrameBudget.end(&"dress.sides")
	if clean_top(str(catalogue.rooms.get(room.id, {}).get("name", ""))) or RoomGround.is_marsh(catalogue, room.id): drop_rocks(groups)
	var dial: bool = DialRanks.on_dial(room, catalogue)
	FrameBudget.begin(&"dress.lay")
	lay_groups(room, catalogue, groups, rng, deep or tier != Canopy.NONE, ground_tint, "Terrain_", dial)
	FrameBudget.end(&"dress.lay")
	FrameBudget.begin(&"dress.features")
	if overlay != null and FeatureDressing.wanted():
		var features: Dictionary[String, Array] = {}
		if FeatureDressing.dress(features, room, catalogue, overlay) > 0 \
				and (not words_rock_is_a_top(catalogue, room.id) or drop_rocks(features) > 0):
			var feature_rng := RandomNumberGenerator.new()
			feature_rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":features-v1").hash()
			lay_groups(room, catalogue, features, feature_rng, false, ground_tint, FeatureDressing.BATCH_PREFIX)
	FrameBudget.end(&"dress.features")
	FrameBudget.begin(&"dress.close")
	if tier != Canopy.NONE: CanopyWood.close(room, rng, catalogue, tier, groups)
	if deep:
		close_canopy(room, rng, patch, catalogue, groups)
		hang_webs(room, rng, groups, int(patch.get("cobwebs", 0)))
		watch_eyes(room, rng, float(patch.get("eyes", 0.0)))
	FrameBudget.end(&"dress.close")
	_dressing_room = null; SideDressing.end()
	room.remove_meta(BORDER_OPEN)

static func lay_groups(room: MapRoomView, catalogue: MapCatalogue, groups: Dictionary[String, Array], rng: RandomNumberGenerator,
		deep: bool, ground_tint: Color, prefix: String, dial: bool = false) -> void:
	FrameBudget.begin(&"dress.lay.keep")
	var feature: bool = prefix != "Terrain_"
	var extras: Dictionary[String, Array] = {}
	var starts: Dictionary = {}
	if dial and not feature:
		var ranked: Array = DialRanks.extras(groups, room, catalogue)
		extras = ranked[0]
		starts = ranked[1]
	DressingKeepOuts.apply(room, catalogue, groups, dressing_roads())
	DressingKeepOuts.apply(room, catalogue, extras, dressing_roads())
	var relief: PackedFloat32Array = room.ground_facts.relief
	var tone_rng := RandomNumberGenerator.new()
	tone_rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":rock-tone").hash()
	var tones: Array[Color] = rock_tone(room.terrain, tone_rng)
	var extra_rng := RandomNumberGenerator.new()
	extra_rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":dial-colours").hash()
	var kinds: Array = groups.keys() + extras.keys().filter(func(kind: String) -> bool: return not groups.has(kind))
	FrameBudget.end(&"dress.lay.keep")
	for kind: String in kinds:
		var base: int = (groups.get(kind, []) as Array).size()
		var placements: Array = (groups.get(kind, []) as Array) + (extras.get(kind, []) as Array)
		var custom: Array[Color] = []
		if dial: custom = PiecePlacer.customs_of(DistanceDial.numbers(catalogue), kind, placements, base, starts, feature, room.get_meta(DialRanks.FIXED, []), room.get_meta(DialRanks.COUNTED, []))
		FrameBudget.begin(&"dress.lay.settle")
		if not relief.is_empty() or room.has_meta(Placement.LAND):
			settle_on_ground(placements, relief, kind, room.ground_facts.land_edge,
				room.ground_facts.relief_scale, Placement.view_heights(room) if room.has_meta(Placement.LAND) else Callable())
			for i: int in range(base):
				groups[kind][i] = placements[i]
		FrameBudget.end(&"dress.lay.settle")
		FrameBudget.begin(&"dress.lay.mesh")
		var mesh: Mesh = mesh_for(kind)
		var toned: bool = mesh.get_surface_count() > 1 and not kind in GROUND_PIECES
		var crown: bool = kind.begins_with("tree_")
		var shown: Mesh = canopy_mesh(room, mesh, deep) if crown else toned_mesh(room, mesh) if toned else mesh
		var material: Material = DressingLook.material_of(room, kind, mesh, toned, crown, deep, ground_tint)
		var on: bool = dial and DialRanks.palette_drawn(shown, material)
		if not on: placements.resize(base)
		FrameBudget.end(&"dress.lay.mesh")
		FrameBudget.begin(&"dress.lay.fill")
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		instances.use_custom_data = on
		instances.mesh = shown
		instances.instance_count = placements.size()
		var rock: bool = NatureKit.is_rock(kind)
		var ranks := PackedFloat32Array()
		for i: int in range(instances.instance_count):
			instances.set_instance_transform(i, placements[i])
			if on:
				instances.set_instance_custom_data(i, custom[i])
				if i >= base: ranks.append(custom[i].r)
			var colour: Color = weathered(rng if i < base else extra_rng)
			if rock:
				colour *= tones[0] if (tone_rng if i < base else extra_rng).randf() < 0.7 else tones[1]
			instances.set_instance_color(i, colour)
		var batch := MultiMeshInstance3D.new()
		batch.name = prefix + kind
		batch.multimesh = instances
		batch.material_override = material
		batch.set_meta("decorative", true)
		BatchPoses.keep(batch, placements)
		DrawReach.levels(batch, FarLevels.bias_of(placements))
		batch.set_meta(DialRanks.BASE, base)
		if on: DialRanks.keep(room, batch, custom, ranks)
		if rock:
			batch.set_meta("tones", tones)
		if NatureKit.is_kit_tree(kind) and not crown and not on:
			DrawReach.decor(batch, batch.multimesh.mesh.get_aabb().size.y if batch.multimesh.mesh != null else 0.0)
		if NatureKit.is_tree(kind):
			DrawReach.tree(batch)
		room.add_child(batch)
		FrameBudget.end(&"dress.lay.fill")

const BORDER_OPEN: StringName = &"border_open"
const BORDER_TERRAINS: Array[String] = ["FOREST", "FIELD", "BRUSH", "HILLS", "MOUNTAINS", "SHALLOW", "ROAD"]
const CLOSED_BAND: float = 3.5
const LEAN_LEAST: float = 0.6

static func open_sides_of(catalogue: MapCatalogue, id: String) -> Array:
	var out: Array = []
	for name: String in BakedRooms.SIDES:
		out.append(catalogue != null and KnownExits.shown(catalogue, id, name))
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout != null:
		for direction: String in MapLayout.VERTICAL:
			if not KnownExits.shown(catalogue, id, direction):
				continue
			var side: int = layout.ground.ground_way_side(id, direction)
			if side >= 0 and not KnownExits.far_end(catalogue, id, direction).is_empty():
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

static var _dressing_room: MapRoomView = null

static func dressing_roads() -> Dictionary: return _dressing_room.ground_facts.road_lines if _dressing_room != null else NO_ROADS
static func dressing_area() -> ActiveArea: return RoomArea.dressing_of(_dressing_room) if _dressing_room != null else RoomArea.plain()
const NO_ROADS: Dictionary = {}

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

static func dress_forest(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		catalogue: MapCatalogue, density: float, tree_scale: float) -> void:
	var variant: int = room.variant
	var species: Array = NatureKit.trial_trees(room.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], room.tree_mood, room.region, room.tree_species)
	var under: Array = NatureKit.UNDERGROWTH["ferns"] if variant >= 2 else NatureKit.UNDERGROWTH["shrubs"]
	var taller: float = NatureKit.trial_tall(room.id, room.tree_mood)
	var crown: float = NatureKit.trial_crown(room.id, tree_scale * (1.25 if variant == 3 else 1.0))
	var data: Dictionary = ForestStand.numbers()
	var kind: String = ForestStand.kind_of(data, room.region, str(catalogue.rooms.get(room.id, {}).get("name", "")), room.biome_density)
	var high: Callable = func(draws: RandomNumberGenerator) -> float:
		return draws.randf_range(3.0, 4.6) * tree_scale * (1.0 + room.biome_density * 0.35) * (1.25 if variant == 3 else 1.0)
	var reach_of: Callable = func(tree: String, height: float) -> Array:
		var tall: float = minf(height, MAX_TREE_HEIGHT) * rng.randf_range(0.85, 1.1) * NatureKit.trial_height(tree)
		var scale: float = NatureKit.scale_for(tree, tall * (taller if NatureKit.is_kit_tree(tree) else 1.0))
		return [scale, NatureKit.radius_of(tree) * scale * (crown if NatureKit.is_kit_tree(tree) else 1.0)]
	var stood: Array[Vector3] = ForestStand.plant(groups, room, rng, 0 if room.has_meta("canopy") else ForestStand.asked(data, kind, rng),
		ForestStand.spacing(data, kind), species, high, reach_of)
	for foot: Vector3 in stood:
		if rng.randf() < 0.55 * minf(density, 1.5):
			thicket(groups, room, rng, foot, 1.5, rng.randi_range(2, 4), under, 0.55)
	for i: int in range(int(round(2.0 * minf(density, 2.0)))):
		thicket(groups, room, rng, edge_point(rng, room), 2.2, rng.randi_range(4, 7),
			NatureKit.UNDERGROWTH["shrubs"] + NatureKit.UNDERGROWTH["ferns"], 0.6)
	var close: Callable = func(point: Vector3) -> void:
		var tree: String = str(species[rng.randi() % species.size()])
		var made: Array = reach_of.call(tree, float(high.call(rng)) * 0.9)
		add(groups, tree, point, Vector3.ONE * float(made[0]), rng.randf_range(0.0, TAU), float(made[1]) * 0.7)
	SideDressing.band(groups, room, rng, Vector2i(2, 3), close, NatureKit.UNDERGROWTH["shrubs"] + NatureKit.UNDERGROWTH["ferns"])
	scatter(groups, room, rng, rng.randi_range(4, 7), NatureKit.UNDERGROWTH["tufts"], 0.28)
	scatter(groups, room, rng, rng.randi_range(1, 3), pool_or(NatureKit.pick("forest", rng, 2), ["rock_small", "rock"]), 0.5, true)
	var fallen: int = 3 if variant == 3 else (1 if rng.randf() < 0.4 else 0)
	for i: int in range(fallen):
		var point: Vector3 = edge_point(rng, room)
		if rng.randf() < 0.5:
			plant(groups, "stump", point, rng.randf_range(0.35, 0.5), rng.randf_range(0, TAU))
		else:
			strew(groups, "log" if rng.randf() < 0.5 else "log_small", point, rng.randf_range(1.6, 2.4), rng.randf_range(0, TAU))

const DEEP_TERRAINS: Array[String] = ["FOREST", "ROAD", "FIELD", "BRUSH"]
const DEEP_STRETCH: float = 1.25
const TRUNK_SHARE: float = 0.22

static func dress_deep_forest(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		patch: Dictionary, _catalogue: MapCatalogue, _overlay: MapOverlay = null) -> void:
	var tall: Array = patch.get("tree_height", [9.5, 14.0])
	var species: Array = (NatureKit.TREES["tree_mirk"] as Array).duplicate()
	for i: int in range(species.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = species[i]
		species[i] = species[j]
		species[j] = swap
	species.resize(3)
	var dead: float = float(patch.get("dead_trees", 0.15))
	var mood: String = room.tree_mood
	var kit: Dictionary = NatureKit.trial_deep(room.id, mood, room.region, room.tree_species)
	var taller: float = NatureKit.trial_tall(room.id, mood)
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for gx: float in [3.3, 5.2, 7.1]:
				for gz: float in [3.3, 5.2, 7.1]:
					if rng.randf() < 0.14:
						continue
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.45, 0.45)), 0.0, sz * (gz + rng.randf_range(-0.45, 0.45))))
	spots.append_array(SideDressing.closed_spots(rng))
	for point: Vector3 in spots:
		if RoomExits.in_stairwell(room, point, 0.6) or SideDressing.in_gap("tree", point):
			continue
		var height: float = rng.randf_range(float(tall[0]), float(tall[1]))
		var edge: bool = point.length() > 6.4 and (absf(point.x) < 3.0 or absf(point.z) < 3.0)
		if not kit.is_empty():
			if rng.randf() > float(kit["share"]):
				continue
			var bare: bool = rng.randf() < maxf(dead, float(kit["dead_share"])) and not (kit["dead"] as Array).is_empty()
			var from: Array = kit["dead"] if bare else kit["trees"]
			var model: String = str(from[rng.randi() % from.size()])
			stand_tall(groups, model, point, height * (rng.randf_range(0.6, 0.85) if bare else 1.0) * NatureKit.trial_height(model) * taller,
				rng.randf_range(0.0, TAU), edge)
			continue
		if rng.randf() < dead:
			stand_dead(groups, point, height * rng.randf_range(0.55, 0.8), rng.randf_range(0.0, TAU))
			continue
		var kind: String = str(species[mini(int(pow(rng.randf(), 1.4) * species.size()), species.size() - 1)])
		stand_tall(groups, kind, point, height, rng.randf_range(0.0, TAU), edge)
	for i: int in range(5):
		thicket(groups, room, rng, edge_point(rng, room), 2.0, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["ferns"] + ["plant", "bush_small"], 0.6)
	SideDressing.band(groups, room, rng, Vector2i.ZERO, Callable(), NatureKit.UNDERGROWTH["ferns"] + NatureKit.UNDERGROWTH["shrubs"] + ["bush_small"])
	scatter(groups, room, rng, rng.randi_range(3, 5), ["mushrooms_tan", "mushrooms_red"], 0.3)
	for i: int in range(rng.randi_range(2, 4)):
		var point: Vector3 = edge_point(rng, room)
		if rng.randf() < 0.4:
			plant(groups, "stump", point, rng.randf_range(0.45, 0.7), rng.randf_range(0, TAU))
		else:
			strew(groups, "log" if rng.randf() < 0.6 else "log_small", point, rng.randf_range(2.0, 3.2), rng.randf_range(0, TAU))

static func dark_wood(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if not str(catalogue.field(id, "terrain", "")) in DEEP_TERRAINS or catalogue.layout.frame_of(id) != MapLayout.WORLD:
		return false
	if float(overlay.resolve(catalogue, id).get("canopy", 0.0)) <= 0.0 or BakedRooms.indoor(catalogue, id):
		return false
	return not (catalogue.layout.ground.raise_of(id) > ElevationRead.SAME \
		and str(catalogue.layout.elevation_record(id).get("kind", "")) == "tree")

static func stand_tall(groups: Dictionary[String, Array], piece: String, point: Vector3, height: float, yaw: float,
		edge: bool = false) -> void:
	var rise: float = height / maxf(NatureKit.height_of(piece), 0.001)
	var spread: float = rise / DEEP_STRETCH
	var trunk: float = NatureKit.radius_of(piece) * spread * TRUNK_SHARE
	if not edge and not fits(dressing_area(), point, trunk, -1.0, dressing_roads()):
		return
	if not groups.has(piece):
		groups[piece] = []
	groups[piece].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(spread, rise, spread)), point))

static func stand_dead(groups: Dictionary[String, Array], point: Vector3, height: float, yaw: float) -> void:
	if not fits(dressing_area(), point, height * 0.03, -1.0, dressing_roads()):
		return
	if not groups.has("tree_dead"):
		groups["tree_dead"] = []
	groups["tree_dead"].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), point))

static var _dead_tree: ArrayMesh
static func dead_tree_mesh() -> ArrayMesh:
	if _dead_tree != null:
		return _dead_tree
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	limb(surface, Vector3.ZERO, Vector3(0.03, 1.0, 0.02), 0.045, 0.012)
	var limbs: Array[Array] = [[0.42, 0.0, 0.26, 0.5], [0.55, 2.1, 0.22, 0.55], [0.68, 4.0, 0.2, 0.45],
		[0.8, 1.2, 0.16, 0.6], [0.9, 3.1, 0.12, 0.5]]
	for entry: Array in limbs:
		var at := Vector3(0.03, 1.0, 0.02) * float(entry[0])
		var turn: float = float(entry[1])
		var reach: float = float(entry[2])
		var tip: Vector3 = at + Vector3(cos(turn) * reach, reach * float(entry[3]) + 0.06, sin(turn) * reach)
		limb(surface, at, tip, 0.016, 0.005)
		var twig: Vector3 = tip + Vector3(cos(turn + 0.8) * reach * 0.45, reach * 0.35, sin(turn + 0.8) * reach * 0.45)
		limb(surface, tip, twig, 0.006, 0.002)
	surface.generate_normals()
	_dead_tree = GpuReadback.commit(surface)
	var bark := StandardMaterial3D.new()
	bark.resource_name = "woodBarkDark"
	bark.albedo_color = Color("463d35")
	_dead_tree.surface_set_material(0, bark)
	return _dead_tree

static func limb(surface: SurfaceTool, from: Vector3, to: Vector3, wide: float, thin: float) -> void:
	var piece := ShapeLibrary.make_cylinder(wide, thin, from.distance_to(to), 6, 1)
	piece.cap_top = false
	var up: Vector3 = (to - from).normalized()
	var turn := Basis(Quaternion(Vector3.UP, up)) if absf(up.dot(Vector3.UP)) < 0.9999 else Basis()
	GpuReadback.append(surface, piece, 0, Transform3D(turn, (from + to) * 0.5))

static func close_canopy(room: MapRoomView, rng: RandomNumberGenerator, patch: Dictionary, catalogue: MapCatalogue, groups: Dictionary[String, Array]) -> void:
	var tall: Array = patch.get("tree_height", [9.5, 14.0])
	var placements: Array[Transform3D] = []
	var grounds := PackedFloat32Array()
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(0.0, -5.2), Vector2(0.0, 5.2), Vector2(-5.2, 0.0), Vector2(5.2, 0.0)]
	var ground: Callable = Placement.view_ground(room)
	for spot: Vector2 in spots:
		if rng.randf() < 0.15:
			continue
		var at := Vector3(spot.x + rng.randf_range(-1.2, 1.2), 0.0, spot.y + rng.randf_range(-1.2, 1.2))
		var reach: float = rng.randf_range(2.6, 3.6)
		var high: float = lerpf(float(tall[0]), float(tall[1]), rng.randf()) * rng.randf_range(0.68, 0.82)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(reach, reach * rng.randf_range(0.35, 0.5), reach * rng.randf_range(0.8, 1.1)))
		grounds.append(float(ground.call(at)))
		placements.append(Transform3D(basis, at + Vector3.UP * (grounds[-1] + high)))
	if not placements.is_empty():
		WoodCrowns.hang(room, catalogue, placements, grounds, rng, true, groups)

static var _crown: ArrayMesh
static func crown_mesh() -> ArrayMesh:
	if _crown != null:
		return _crown
	var ball := ShapeLibrary.make_sphere(1.0, 2.0, 9, 5)
	var arrays: Array = ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(points.size()):
		var p: Vector3 = points[i]
		var push: float = 0.82 + 0.3 * absf(sin(p.x * 5.1 + p.y * 3.7) * cos(p.z * 4.3 - p.y * 2.9))
		points[i] = p * push
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var surface := SurfaceTool.new()
	surface.create_from_arrays(arrays)
	surface.generate_normals()
	_crown = GpuReadback.commit(surface)
	var leaves := StandardMaterial3D.new()
	leaves.resource_name = "leafsDark"
	leaves.albedo_color = Color("3b463b")
	_crown.surface_set_material(0, leaves)
	return _crown

static func hang_webs(room: MapRoomView, rng: RandomNumberGenerator, groups: Dictionary[String, Array], count: int) -> void:
	if count <= 0:
		return
	var trunks: Array[Vector3] = []
	var poses: Array[Transform3D] = []
	var kinds: Array[String] = []
	for kind: String in groups:
		if (kind.begins_with("tree_") and kind != "tree_crown") or NatureKit.is_kit_tree(kind):
			for pose: Transform3D in groups[kind]:
				trunks.append(pose.origin)
				poses.append(pose)
				kinds.append(kind)
	var placements: Array[Transform3D] = []
	var tries: int = 0
	var ground: Callable = Placement.view_ground(room)
	while placements.size() < count and tries < 40 and trunks.size() > 1:
		tries += 1
		var first: int = rng.randi() % trunks.size()
		var second: int = rng.randi() % trunks.size()
		var lift: float = rng.randf_range(0.8, 3.2)
		var tilt: float = rng.randf_range(-0.3, 0.3)
		var a: Vector3 = trunk_point(poses[first], kinds[first], lift)
		var b: Vector3 = trunk_point(poses[second], kinds[second], lift)
		var gap: float = Vector2(a.x - b.x, a.z - b.z).length()
		if first == second or gap < 1.4 or gap > 3.6:
			continue
		var middle: Vector3 = (a + b) * 0.5
		if not fits(dressing_area(), middle, 0.4, -1.0, dressing_roads()):
			continue
		var across: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		var basis := Basis(across, Vector3.UP, across.cross(Vector3.UP)).scaled(Vector3.ONE * gap * 0.5)
		placements.append(Transform3D(basis.rotated(across.cross(Vector3.UP).normalized(), tilt),
			Vector3(middle.x, (a.y + b.y) * 0.5, middle.z)))
	if placements.is_empty():
		return
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = webs_mesh()
	instances.instance_count = placements.size()
	for i: int in range(placements.size()):
		instances.set_instance_transform(i, placements[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = "Terrain_webs"
	batch.multimesh = instances
	BatchPoses.keep(batch, placements)
	DrawReach.none(batch)
	batch.set_meta("decorative", true)
	batch.add_to_group(SpiderComfort.GROUP)
	room.add_child(batch)

static func trunk_point(pose: Transform3D, kind: String, lift: float) -> Vector3:
	var scale: float = maxf(pose.basis.get_scale().y, 0.001)
	var trunk: Vector2 = NatureKit.trunk_at(kind, lift / scale)
	if trunk == Vector2.INF:
		return pose.origin + Vector3.UP * lift
	return pose * Vector3(trunk.x, lift / scale, trunk.y)

static func webs_mesh() -> ArrayMesh:
	return vine_mesh() if SpiderComfort.ladybirds else web_mesh()

static func vine_mesh() -> ArrayMesh:
	if _webs.has(&"vine"):
		return _webs[&"vine"]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: int in range(3):
		var lift: float = 0.35 - line * 0.32
		var sag: float = 0.22 + line * 0.08
		var steps: int = 10
		for i: int in range(steps):
			var a: float = -1.0 + 2.0 * i / steps
			var b: float = -1.0 + 2.0 * (i + 1) / steps
			var from := Vector3(a, lift - sag * (1.0 - a * a), 0.0)
			var to := Vector3(b, lift - sag * (1.0 - b * b), 0.0)
			strand(surface, from, to, 0.03)
			if (i + line) % 2 == 0:
				var leaf: Vector3 = (from + to) * 0.5
				strand(surface, leaf, leaf + Vector3(0.05, -0.11, 0.0), 0.07)
	var vine: ArrayMesh = GpuReadback.made(surface)
	vine.surface_set_material(0, MaterialLibrary.standard(SpiderComfort.VINE_COLOUR, 0.9, MaterialLibrary.CULL_OFF))
	_webs[&"vine"] = vine
	return vine

static var _webs: Dictionary[StringName, ArrayMesh] = {}
static func web_mesh() -> ArrayMesh:
	if _webs.has(&"web"):
		return _webs[&"web"]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spokes: int = 8
	for i: int in range(spokes):
		var angle: float = TAU * i / spokes + 0.2 * sin(i * 1.7)
		strand(surface, Vector3.ZERO, Vector3(cos(angle), sin(angle), 0.0) * (0.85 + 0.15 * sin(i * 2.3)), 0.012)
	for ring: int in range(1, 5):
		var reach: float = ring * 0.21
		for i: int in range(spokes):
			var a: float = TAU * i / spokes + 0.2 * sin(i * 1.7)
			var b: float = TAU * (i + 1) / spokes + 0.2 * sin((i + 1) * 1.7)
			strand(surface, Vector3(cos(a), sin(a), 0.0) * reach * 0.98, Vector3(cos(b), sin(b), 0.0) * reach * 0.98, 0.008)
	var web: ArrayMesh = GpuReadback.made(surface)
	_webs[&"web"] = web
	var silk := StandardMaterial3D.new()
	silk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk.albedo_color = Color(0.7, 0.71, 0.68, 0.5)
	web.surface_set_material(0, silk)
	return web

static func strand(surface: SurfaceTool, from: Vector3, to: Vector3, wide: float) -> void:
	var along: Vector3 = (to - from).normalized()
	var side := Vector3(-along.y, along.x, 0.0) * wide * 0.5
	for corner: Vector3 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(corner)

const EYES_SHADER: Shader = preload("res://src/runtime/world/shaders/eyes.gdshader")
static var _eye_mesh: SphereMesh
static var _eye_material: ShaderMaterial

static func watch_eyes(room: MapRoomView, rng: RandomNumberGenerator, chance: float) -> void:
	if chance <= 0.0 or rng.randf() > chance:
		return
	var pairs: int = 1 if rng.randf() < 0.7 else 2
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_custom_data = true
	if _eye_mesh == null:
		_eye_mesh = ShapeLibrary.make_sphere(0.035, 0.05, 6, 3)
		_eye_material = ShaderMaterial.new()
		_eye_material.shader = EYES_SHADER
	instances.mesh = _eye_mesh
	instances.instance_count = pairs * 2
	var eyes: Array = []
	eyes.resize(pairs * 2)
	for pair: int in range(pairs):
		var at: Vector3 = edge_point(rng, room).normalized() * rng.randf_range(6.6, 7.6)
		at.y = float(Placement.view_ground(room).call(at)) + rng.randf_range(0.3, 1.1)
		var facing: Vector3 = -Vector3(at.x, 0.0, at.z).normalized()
		var across := Vector3(-facing.z, 0.0, facing.x) * 0.075
		var phase: float = rng.randf()
		for side: float in [-1.0, 1.0]:
			var index: int = pair * 2 + (0 if side < 0.0 else 1)
			instances.set_instance_transform(index, Transform3D(Basis(), at + across * side))
			eyes[index] = Transform3D(Basis(), at + across * side)
			instances.set_instance_custom_data(index, Color(phase, 0.0, 0.0, 0.0))
	var batch := MultiMeshInstance3D.new()
	batch.name = "Terrain_eyes"
	batch.multimesh = instances
	BatchPoses.keep(batch, eyes)
	batch.material_override = _eye_material
	DrawReach.none(batch)
	DrawReach.camera_end(batch, 60.0)
	batch.set_meta("decorative", true)
	room.add_child(batch)

static var _canopies: Dictionary[String, Mesh] = {}
static func canopy_mesh(room: MapRoomView, mesh: Mesh, from_above: bool = true) -> Mesh:
	var make: Callable = func() -> Mesh:
		var copy: Mesh = GpuReadback.copy(mesh)
		for surface: int in range(copy.get_surface_count()):
			var own: ShaderMaterial = room.kit_surface_material(mesh, surface)
			copy.surface_set_material(surface, Palette.crowned(Palette.canopy(own) if from_above else Palette.foliage(own), mesh, surface))
		return copy
	if ModelMeshes.is_stand_in(mesh):
		return ModelMeshes.derived(mesh, make)
	var key: String = "%d|%s|%.3f|%s" % [mesh.get_instance_id(), room.kit_tint.to_html(), room.kit_saturation, from_above]
	if not _canopies.has(key):
		_canopies[key] = make.call()
	return _canopies[key]

static func dress_field(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		density: float, road: bool) -> void:
	var variant: int = room.variant
	var spare: float = 0.6 if road else 1.0
	scatter(groups, room, rng, int((9 if variant == 2 else 14) * density * spare), ["grass", "grass_leafs"], 0.34)
	for i: int in range(int(round((2.5 if variant == 1 else 2.0) * density * spare))):
		thicket(groups, room, rng, edge_point(rng, room), 2.4, rng.randi_range(6, 10), NatureKit.UNDERGROWTH["tufts"], 0.45)
	if rng.randf() < 0.55 * density:
		thicket(groups, room, rng, edge_point(rng, room), 1.6, rng.randi_range(2, 4), NatureKit.UNDERGROWTH["flowering" if variant == 1 else "shrubs"], 0.75)
	if variant == 1:
		for i: int in range(2):
			thicket(groups, room, rng, edge_point(rng, room), 1.6, rng.randi_range(3, 5), ["flower_yellow", "flower_purple", "fern"], 0.24)
	elif variant == 2:
		for i: int in range(2):
			thicket(groups, room, rng, edge_point(rng, room), 1.8, rng.randi_range(3, 5),
				pool_or(NatureKit.pick("stones", rng, 3), NatureKit.UNDERGROWTH["stones"]), 0.35, true)

static func dress_brush(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		density: float) -> void:
	var variant: int = room.variant
	var shrubs: Array = NatureKit.UNDERGROWTH["brush"]
	var patches: int = int(round((5.0 if variant == 1 else 3.0 if variant == 0 else 2.0) * minf(density, 2.0)))
	for i: int in range(patches):
		var centre: Vector3 = edge_point(rng, room)
		thicket(groups, room, rng, centre, 2.2 if variant == 1 else 1.8, rng.randi_range(5, 9), shrubs,
			1.35 if variant == 1 else 1.05)
		thicket(groups, room, rng, centre, 2.8, rng.randi_range(2, 4), NatureKit.UNDERGROWTH["ferns"] + ["grass_large"], 0.35)
	scatter(groups, room, rng, int(8 * density), NatureKit.UNDERGROWTH["tufts"], 0.28)
	if variant == 2:
		scatter(groups, room, rng, rng.randi_range(4, 7), pool_or(NatureKit.pick("stones", rng, 3), NatureKit.UNDERGROWTH["stones"]), 0.5, true)

static func dress_high_country(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		positions: Array[Vector3], density: float, massif: bool = false, slope_sides: Array[int] = []) -> void:
	var variant: int = room.variant
	var mountain: bool = room.terrain == "MOUNTAINS"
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
		strew(groups, big[rng.randi() % big.size()], at, width, rng.randf_range(0.0, TAU))
		for k: int in range(1, pieces):
			var way: float = turn + TAU * float(k) / float(pieces) + rng.randf_range(-0.4, 0.4)
			var w: float = width * rng.randf_range(0.45, 0.75)
			var reach: float = width * 0.5 + w * rng.randf_range(0.05, 0.3)
			strew(groups, big[rng.randi() % big.size()], at + Vector3(cos(way), 0.0, sin(way)) * reach, w, rng.randf_range(0.0, TAU))
		thicket(groups, room, rng, at, width * 1.1, rng.randi_range(3, 6) if mountain else rng.randi_range(2, 4), stones, 0.4, true)
	for side: int in slope_sides:
		for k: int in range(2):
			thicket(groups, room, rng, side_point(rng, side), 2.6, rng.randi_range(4, 6), boulders + stones, 0.55, true)
	if not massif:
		scatter(groups, room, rng, (6 if variant == 2 else 2) if mountain else (4 if variant == 2 else 2), stones, 0.45, true)
	if density <= 0.0:
		return
	var drifts: int = 1 if mountain else 3
	for i: int in range(drifts):
		thicket(groups, room, rng, edge_point(rng, room), 2.4, rng.randi_range(5, 8), NatureKit.UNDERGROWTH["tufts"], 0.4)
	scatter(groups, room, rng, int((3 if mountain else 8) * density), ["grass", "grass_leafs"], 0.32)
	if not mountain and rng.randf() < 0.6 * density:
		thicket(groups, room, rng, edge_point(rng, room), 1.4, rng.randi_range(2, 3), ["bush_small", "bush", "fern"], 0.6)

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

const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

static func side_point(rng: RandomNumberGenerator, side: int) -> Vector3:
	var normal: Vector3 = SIDE_NORMALS[posmod(side, 4)]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	return normal * rng.randf_range(5.2, 6.6) + tangent * rng.randf_range(-5.0, 5.0)


static func clean_top(name: String) -> bool:
	return WordLists.rx("terrain_dressing.CLEAN_TOP").search(name) != null

static func words_rock_is_a_top(catalogue: MapCatalogue, id: String) -> bool:
	if clean_top(str(catalogue.rooms.get(id, {}).get("name", ""))):
		return true
	for direction: String in catalogue.exits_of(id):
		for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
			if clean_top(str(catalogue.rooms.get(target, {}).get("name", ""))):
				return true
	return false

static func drop_rocks(groups: Dictionary[String, Array]) -> int:
	for kind: String in groups.keys():
		if NatureKit.is_rock(kind):
			groups.erase(kind)
	return count_pieces(groups)

static func count_pieces(groups: Dictionary[String, Array]) -> int:
	var n: int = 0
	for kind: String in groups:
		n += (groups[kind] as Array).size()
	return n

static func edge_point(rng: RandomNumberGenerator, room: Node3D = null) -> Vector3:
	var open: Array = room.get_meta(BORDER_OPEN, []) if room != null else []
	var point: Vector3 = Vector3.ZERO
	for draw: int in range(3):
		var along: float = rng.randf_range(3.4, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var out: float = rng.randf_range(4.6, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		point = Vector3(along, 0.0, out) if rng.randf() < 0.5 else Vector3(out, 0.0, along)
		if closed_lean(open, point) >= 0.8:
			break
	return point

static func thicket(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		centre: Vector3, spread: float, count: int, kinds: Array, height: float, lying: bool = false) -> void:
	for i: int in range(count):
		var angle: float = rng.randf_range(0.0, TAU)
		var reach: float = spread * sqrt(rng.randf())
		var point := centre + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
		if absf(point.x) > 7.6 or absf(point.z) > 7.6 or RoomExits.in_stairwell(room, point, 0.3):
			continue
		var kind: String = str(kinds[mini(int(pow(rng.randf(), 1.7) * kinds.size()), kinds.size() - 1)])
		var size: float = height * rng.randf_range(0.7, 1.3) * (1.0 - 0.4 * reach / maxf(spread, 0.01))
		if lying:
			strew(groups, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			plant(groups, kind, point, size, rng.randf_range(0.0, TAU))

static func scatter(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		count: int, kinds: Array, height: float, lying: bool = false) -> void:
	for i: int in range(count):
		var point: Vector3 = lean_point(room.get_meta(BORDER_OPEN, []), rng, 7.2)
		if RoomExits.in_stairwell(room, point, 0.3):
			continue
		var kind: String = str(kinds[rng.randi() % kinds.size()])
		var size: float = height * rng.randf_range(0.7, 1.3)
		if lying:
			strew(groups, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			plant(groups, kind, point, size, rng.randf_range(0.0, TAU))

static func settle_on_ground(placements: Array, relief: PackedFloat32Array, kind: String,
		edge: PackedFloat32Array = PackedFloat32Array(), ground_scale: float = 1.0, heights: Callable = Callable()) -> void:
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
	for i: int in range(placements.size()):
		var pose: Transform3D = placements[i]
		var ground: float = ground_at[i * per]
		var lowest: float = ground
		for k: int in range(1, per):
			lowest = minf(lowest, ground_at[i * per + k])
		var sink: float = (ground - lowest) + (NatureKit.height_of(kind) * pose.basis.get_scale().y * 0.25 if stone else 0.0)
		placements[i] = Placement.lay_pose(pose, ground, pose.origin.y - sink)

static var _toned: Dictionary[String, Mesh] = {}
static func toned_mesh(room: MapRoomView, mesh: Mesh) -> Mesh:
	var make: Callable = func() -> Mesh:
		var copy: Mesh = GpuReadback.copy(mesh)
		for surface: int in range(copy.get_surface_count()):
			copy.surface_set_material(surface, room.kit_surface_material(mesh, surface))
		return copy
	if ModelMeshes.is_stand_in(mesh):
		return ModelMeshes.derived(mesh, make)
	var key: String = "%d|%s|%.3f" % [mesh.get_instance_id(), room.kit_tint.to_html(), room.kit_saturation]
	if not _toned.has(key):
		_toned[key] = make.call()
	return _toned[key]

static func fits(area: ActiveArea, point: Vector3, radius: float, trunk: float = -1.0, roads: Dictionary = NO_ROADS,
		height: float = INF) -> bool:
	var clear: bool = area.keeps_clear_tree(point, radius, trunk) if trunk >= 0.0 else area.allows(point, radius, height)
	return clear and (roads.is_empty() or MapTerrain.clear_of_roads(roads, point, radius if trunk < 0.0 else trunk, trunk >= 0.0))

static func add(groups: Dictionary[String, Array], kind: String, point: Vector3, size: Vector3,
		yaw: float, footprint: float = -1.0, area: ActiveArea = null) -> bool:
	var radius: float = footprint if footprint >= 0.0 else minf(maxf(size.x, size.z), MAX_FOOTPRINT)
	var tree: bool = kind.begins_with("tree") or NatureKit.is_kit_tree(kind)
	var tall: float = NatureKit.height_of(kind) * size.y if NatureKit.has(kind) else INF
	if radius > MAX_FOOTPRINT or not fits(area if area != null else dressing_area(), point, radius, radius * TRUNK_SHARE if tree else -1.0, dressing_roads(), tall) or not SideDressing.keeps(kind, point):
		return false
	if not groups.has(kind): groups[kind] = []
	groups[kind].append(Transform3D(Basis(Vector3.UP, yaw).scaled(size), point))
	return true

const REED_BEDS := Vector2i(2, 4)
const REED_CLUMP := Vector2i(15, 32)
const REED_BED_RADIUS: float = 2.6
const REED_MOST: int = 120
const REED_BED_TALL: float = 1.6
const REED_STALK: float = 0.05

static func reed_beds(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, marsh: float) -> void:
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
			if absf(point.x) > Grid.SIZE * 0.47 or absf(point.z) > Grid.SIZE * 0.47 or RoomExits.in_stairwell(room, point, 0.2):
				continue
			var before: int = (groups.get("reed", []) as Array).size()
			add(groups, "reed", point, Vector3.ONE * NatureKit.scale_for("reed", REED_BED_TALL * rng.randf_range(0.7, 1.3)),
				rng.randf_range(0, TAU), REED_STALK)
			if (groups.get("reed", []) as Array).size() > before:
				laid += 1

static func plant(groups: Dictionary[String, Array], piece: String, point: Vector3,
		height: float, yaw: float) -> void:
	var scale: float = NatureKit.scale_for(piece, height)
	add(groups, piece, point, Vector3.ONE * scale, yaw, NatureKit.radius_of(piece) * scale)

static func crag(groups: Dictionary[String, Array], piece: String, point: Vector3,
		width: float, height: float, yaw: float) -> void:
	var radius: float = NatureKit.radius_of(piece)
	var spread: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	var rise: float = height / maxf(NatureKit.height_of(piece), 0.001)
	add(groups, piece, point, Vector3(spread, rise, spread), yaw, width * 0.5)

static func strew(groups: Dictionary[String, Array], piece: String, point: Vector3,
		width: float, yaw: float) -> void:
	var radius: float = NatureKit.radius_of(piece)
	var scale: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	add(groups, piece, point, Vector3.ONE * scale, yaw, width * 0.5)

static func raise_ground(groups: Dictionary[String, Array], piece: String, point: Vector3,
		span: float, rise: float, yaw: float) -> void:
	if not groups.has(piece): groups[piece] = []
	var width: float = span / maxf(NatureKit.radius_of(piece) * 2.0, 0.001)
	groups[piece].append(Transform3D(
		Basis(Vector3.UP, yaw).scaled(Vector3(width, rise / NatureKit.height_of(piece), width)), point))

static func mesh_for(kind: String) -> Mesh:
	if shared_meshes.has(kind): return shared_meshes[kind]
	if kind == "tree_dead":
		return dead_tree_mesh()
	if NatureKit.has(kind):
		var supplied: Mesh = NatureKit.mesh(kind)
		if supplied != null:
			return supplied
	var sphere := ShapeLibrary.make_sphere(1.0, 1.5, 7, 3)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("787a70")
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	sphere.material = material
	shared_meshes[kind] = sphere
	return sphere
