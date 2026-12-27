class_name DressingSite
extends RefCounted

const OWN_COLOURS: String = ":own-colours"
const FEATURE_COLOURS: String = ":features-v1"
const CLOSERS: String = ":closers-v1"
const STAMP_LENGTH: int = 24
const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const THICKET_FLOOR_STEP: float = 0.75
const WOOD_FLOOR_STEP: float = 1.1
const MARSH_REEDS := Vector2(8.0, 22.0)
const MARSH_STONES := Vector2(7.0, 1.0)

var id: String = ""
var key: String = ""
var name: String = ""
var words: String = ""
var terrain: String = ""
var patch: Dictionary = {}
var variant: int = 0
var region: String = ""
var density: float = 1.0
var biome_density: float = 0.0
var mood: String = ""
var species: String = ""
var canopy_tier: StringName = Canopy.NONE
var stand: String = ""
var under: String = ""
var bare: bool = false
var deep: bool = false
var wood: bool = false
var tree_raised: bool = false
var border_open: Array = []
var closed: Array[int] = []
var sides: Array[Dictionary] = []
var normals: Array[Vector3] = SIDE_NORMALS
var area: ActiveArea = null
var play_area: ActiveArea = null
var roads: Dictionary = {}
var wells: Array[Rect2] = []
var kept_clear: Array[Rect2] = []
var keep_outs: DressingKeepOuts = null
var side_edge: SideFalloff.Room = null
var side: SideDressing.Wood = SideDressing.Wood.new()
var massif: bool = false
var slope_sides: Array[int] = []
var marsh: float = 0.0
var bare_rock: bool = false
var rock_top: bool = false
var gnarled: bool = false
var one_tree: bool = false
var miniature: bool = false
var features: Array[Dictionary] = []
var face_rises := Vector4.ZERO
var dial: Dictionary = {}
var on_dial: bool = false
var relief := PackedFloat32Array()
var edge := PackedFloat32Array()
var relief_scale: float = 1.0
var land: bool = false
var _land_frozen: GroundHeight = null
var _land_placed: Transform3D = Transform3D.IDENTITY
var ground: Callable = Callable()
var heights: Callable = Callable()
var light: bool = false
var input: Dictionary = {}

var counted: Array = []
var fixed: Array = []
var drawn: Array[Dictionary] = []
var asked: int = -1
var stood: int = -1

static func of(catalogue: MapCatalogue, overlay: MapOverlay, room: String, facts: RoomGroundFacts, kit_light: bool) -> DressingSite:
	var site := DressingSite.new()
	var layout: MapLayout = catalogue.layout
	site.id = room
	site.key = OverlayKeys.stable_key(catalogue, room)
	site.name = catalogue.room_table.name_of(room)
	site.terrain = BakedRooms.word(catalogue, room, "floor_terrain")
	site.patch = overlay.resolve(catalogue, room) if overlay != null else {}
	site.variant = TerrainPlacing.variant_of(catalogue, room, site.terrain, site.patch)
	site.region = overlay.region_of(catalogue, room) if overlay != null else ""
	site.density = clampf(float(site.patch.get("vegetation", 1.0)), 0.0, 4.0)
	site.biome_density = BakedRooms.number(catalogue, room, "biome_density")
	site.miniature = layout.realised(room)
	site.light = kit_light
	site.tree_raised = layout.ground.raise_of(room) > ElevationRead.SAME and str(layout.elevation_record(room).get("kind", "")) == "tree"
	site.set_growth(catalogue)
	if site.wood or site.has_stand():
		site.mood = NatureKit.room_mood(catalogue, room)
		site.species = TreeSpecies.room_species(catalogue, room)
	if site.terrain == "BRUSH":
		site.words = RoomWords.joined(catalogue, room)
	var all_ways := WayKnowledge.new()
	var all_sides: Array[Dictionary] = BakedRooms.all_side_facts(catalogue, room)
	if site.terrain in TerrainPlacing.BORDER_TERRAINS:
		site.border_open = TerrainPlacing.open_sides_of(catalogue, room, all_ways)
		site.side_edge = SideFalloff.room_of(catalogue, room)
	site.closed = CanopyStand.closed_sides(catalogue, room, all_ways)
	site.sides = all_sides
	site.roads = facts.road_lines
	site.relief = facts.relief
	site.edge = facts.land_edge
	site.relief_scale = facts.relief_scale
	var vertical: Array[String] = []
	var anchors: Dictionary = anchors_of(catalogue, overlay, room, vertical)
	site.kept_clear = KeptClear.of(catalogue, room, site.miniature, vertical, anchors)
	site.wells = KeptClear.wells(vertical, anchors, site.kept_clear)
	var zone: Dictionary = PlayZone.of(catalogue, room)
	site.play_area = play_area_of(catalogue, room, zone, anchors, site.roads, site.terrain, all_sides)
	site.area = site.play_area.laid()
	site.keep_outs = DressingKeepOuts.of(catalogue, room, site.kept_clear, site.roads, site.relief_scale)
	if site.terrain == "HILLS" or site.terrain == "MOUNTAINS":
		site.massif = layout.ground != null and not layout.ground.massif_style(room).is_empty()
		for side_index: int in range(4):
			if str(BakedEdges.side_style_of(BakedEdges.side_facts_on(catalogue, room, side_index, []), "rock").get("kind", "")) == "scree":
				site.slope_sides.append(side_index)
	if site.terrain == "SHALLOW":
		site.marsh = layout.ground.marshiness(room)
	site.bare_rock = TerrainPlacing.clean_top(site.name) or RoomGround.is_marsh(catalogue, room)
	site.rock_top = TerrainPlacing.words_rock_is_a_top(catalogue, room)
	site.gnarled = BakedRooms.flag(catalogue, room, "gnarled")
	site.one_tree = BakedRooms.flag(catalogue, room, "one_tree")
	site.dial = DistanceDial.numbers(catalogue)
	site.on_dial = dialled(catalogue, room, site.dial, site.miniature, site.terrain)
	site.land = layout.ground.surfaced(room) and layout.ground.has_land()
	var sample_faces: bool = not site.miniature and layout.ground.has_land() and (site.land or layout.frame_of(room) == MapLayout.WORLD)
	var placed: Transform3D = RectIndex.room_transform(layout, room) if site.land or sample_faces else Transform3D.IDENTITY
	if site.land:
		var frozen: GroundHeight = layout.ground.frozen()
		site.ground = LandPoints.land_through(frozen, Vector3i.ZERO, placed)
		site.heights = LandPoints.land_heights(frozen, Vector3i.ZERO, placed)
		site._land_frozen = frozen
		site._land_placed = placed
	else:
		var relief_now: PackedFloat32Array = site.relief
		var edge_now: PackedFloat32Array = site.edge
		var scale_now: float = site.relief_scale
		site.ground = func(local: Vector3) -> float:
			return GroundHeight.room_ground_at(relief_now, edge_now, Vector2(local.x, local.z) * scale_now) if not relief_now.is_empty() else 0.0
	if sample_faces:
		var face_ground: Callable = site.ground if site.land else LandPoints.land_through(layout.ground.frozen(), Vector3i.ZERO, placed)
		site.face_rises = FeatureDressing.face_rises(face_ground)
	site.features = FeatureDressing.entries_for(catalogue, overlay, room, site.terrain, site.relief.is_empty())
	site.input = {"id": room, "name": site.name, "terrain": site.terrain, "patch": site.patch, "region": site.region,
		"stand": site.stand, "under": site.under, "bare_growth": site.bare, "biome": site.biome_density, "mood": site.mood, "species": site.species, "tier": site.canopy_tier, "raised": site.tree_raised,
		"open": site.border_open, "closed": site.closed, "sides": all_sides, "zone": zone, "player": anchors.get("spot:player", {}),
		"vertical": vertical, "roads": site.roads, "wells": site.wells, "cut": site.keep_outs.cut, "roofed": site.keep_outs.roofed, "roofed_spans": site.keep_outs.roofed_spans, "floor": site.keep_outs.floor_height,
		"middle": site.keep_outs.middle, "massif": site.massif, "slopes": site.slope_sides, "marsh": site.marsh,
		"bare": site.bare_rock, "top": site.rock_top, "gnarled": site.gnarled, "one": site.one_tree, "miniature": site.miniature,
		"features": site.features, "faces": site.face_rises, "dial": site.dial, "on_dial": site.on_dial, "relief": site.relief,
		"edge": site.edge, "scale": site.relief_scale, "land": site.land,
		"falloff": side_facts(site.side_edge), "light": kit_light}
	if site.land or sample_faces:
		site.input["placed"] = placed
	if not site.words.is_empty():
		site.input["brush"] = [TerrainPlacing.brush_look(site.words), TerrainPlacing.brush_amount(site.words)]
	return site

static func anchors_of(catalogue: MapCatalogue, overlay: MapOverlay, room: String, vertical: Array[String]) -> Dictionary:
	for direction: String in ["up", "down"]:
		if BakedRooms.visible(catalogue, room, direction):
			vertical.append(direction)
	var anchors: Dictionary = RoomAnchors.resolve(catalogue, overlay, room, vertical)
	for direction: String in vertical.duplicate():
		if not anchors.has("exit:" + direction):
			vertical.erase(direction)
	return anchors

static func play_area_of(catalogue: MapCatalogue, room: String, zone: Dictionary, anchors: Dictionary, roads: Dictionary,
		floor_terrain: String, all_sides: Array[Dictionary] = []) -> ActiveArea:
	var room_sides: Array[Dictionary] = all_sides if all_sides.size() == 4 else BakedRooms.all_side_facts(catalogue, room)
	return ActiveArea.of_room(zone, anchors, roads, room_sides, BakedRooms.indoor(catalogue, room) and floor_terrain == "INDOORS", catalogue, room)

static func laid_of(catalogue: MapCatalogue, room: String, look: Dictionary, kit_light: bool) -> DressingSite:
	var site := DressingSite.new()
	var layout: MapLayout = catalogue.layout
	site.id = room
	site.key = OverlayKeys.stable_key(catalogue, room)
	site.terrain = BakedRooms.word(catalogue, room, "floor_terrain")
	site.patch = look
	site.light = kit_light
	site.tree_raised = layout.ground.raise_of(room) > ElevationRead.SAME and str(layout.elevation_record(room).get("kind", "")) == "tree"
	site.set_growth(catalogue)
	site.dial = DistanceDial.numbers(catalogue)
	return site

func set_growth(catalogue: MapCatalogue) -> void:
	stand = ""
	under = ""
	bare = false
	var layout: MapLayout = catalogue.layout
	if layout.ground.land.surface != null and terrain in TerrainPlacing.BORDER_TERRAINS and not tree_raised and not BakedRooms.indoor(catalogue, id):
		var cover: Dictionary = layout.ground.land.surface.surface_info.get("cover", {})
		var growth: Dictionary = cover.get("growth", {}).get(id, {})
		stand = str(growth.get("stand", ""))
		under = str(growth.get("under", ""))
		bare = bool(growth.get("bare", false))
	var allow_canopy: bool = not tree_raised and stand in ["", "deep"]
	deep = allow_canopy and float(patch.get("canopy", 0.0)) > 0.0 and terrain in TerrainPlacing.DEEP_TERRAINS
	canopy_tier = BakedRooms.canopy(catalogue, id) if allow_canopy and not deep else Canopy.NONE
	if not stand.is_empty() and canopy_tier == Canopy.LONE:
		canopy_tier = Canopy.NONE
	wood = deep or canopy_tier == Canopy.CLOSED or canopy_tier == Canopy.SHADED

func has_stand() -> bool:
	return terrain == "FOREST" if stand.is_empty() else stand != "none"

static func dialled(catalogue: MapCatalogue, room: String, numbers: Dictionary, small: bool, floor_terrain: String) -> bool:
	return DistanceDial.on(numbers) and not small and catalogue.layout != null and catalogue.layout.frame_of(room) == MapLayout.WORLD \
		and floor_terrain != "INDOORS"

static func max_foot_share() -> float:
	var most: float = 0.0
	for share: float in DressingPlan.FOOT_SHARES:
		most = maxf(most, share)
	return most

static func stand_tall_radius(piece: String, height: float, kit_light: bool) -> float:
	var spread: float = height / maxf(NatureKit.height_of(piece, kit_light), 0.001) / TerrainPlacing.DEEP_STRETCH
	return NatureKit.radius_of(piece, kit_light) * spread

func spot_limit() -> float:
	var limit: float = maxf(Grid.SIZE * 0.5, float(ForestStand.numbers().get("reach", 7.4)))
	if on_dial:
		for kind_class: int in [DistanceDial.TREE, DistanceDial.ROCK, DistanceDial.STONE, DistanceDial.UNDERGROWTH,
				DistanceDial.COUNTED, DistanceDial.PIECE, DistanceDial.LINE]:
			limit = maxf(limit, float(DistanceDial.class_numbers(dial, kind_class).get("reach", 7.0)))
	return limit

func max_crown_radius() -> float:
	var radius: float = TerrainPlacing.MAX_FOOTPRINT
	if deep:
		var tall_pair: Array = patch.get("tree_height", TreeHeights.pair("dark_wood"))
		var max_h: float = maxf(float(tall_pair[0]), float(tall_pair[1]))
		var kit: Dictionary = NatureKit.trial_deep(id, mood, region, species)
		var taller: float = NatureKit.trial_tall(id, mood)
		if not kit.is_empty():
			for model: Variant in kit["trees"]:
				var name_m: String = str(model)
				radius = maxf(radius, stand_tall_radius(name_m, max_h * NatureKit.trial_height(name_m) * taller, light))
			for model: Variant in kit["dead"]:
				var name_m: String = str(model)
				radius = maxf(radius, stand_tall_radius(name_m, max_h * 0.85 * NatureKit.trial_height(name_m) * taller, light))
		else:
			for model: Variant in NatureKit.TREES["tree_mirk"]:
				radius = maxf(radius, stand_tall_radius(str(model), max_h, light))
			radius = maxf(radius, NatureKit.radius_of("tree_dead", light) * max_h * 0.8)
	elif wood:
		var max_h: float = TreeHeights.most(CanopyStand.GROWTH[canopy_tier])
		var v: int = clampi(variant, 0, NatureKit.FOREST_TREES.size() - 1)
		var pool: Array = NatureKit.trial_trees(id, v, NatureKit.TREES[NatureKit.FOREST_TREES[v]], mood, region, species)
		var taller: float = NatureKit.trial_tall(id, mood)
		for model: Variant in pool:
			var name_m: String = str(model)
			radius = maxf(radius, stand_tall_radius(name_m, max_h * NatureKit.trial_height(name_m) * taller, light))
		if canopy_tier == Canopy.CLOSED and gnarled:
			radius = maxf(radius, NatureKit.radius_of("tree_dead", light) * max_h * 0.8)
	elif has_stand():
		var pool: Array = NatureKit.trial_trees(id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], mood, region, species)
		var taller: float = NatureKit.trial_tall(id, mood)
		var cap_h: float = TreeHeights.cap("room") * TerrainPlacing.TREE_UNEVEN.y
		for model: Variant in pool:
			var name_m: String = str(model)
			var h: float = cap_h * NatureKit.trial_height(name_m) * (taller if NatureKit.is_kit_tree(name_m) else 1.0)
			var s: float = NatureKit.scale_for(name_m, h, light)
			radius = maxf(radius, NatureKit.radius_of(name_m, light) * s)
	if canopy_tier == Canopy.LONE:
		var max_h: float = TreeHeights.most(CanopyStand.LONE_GROWTH)
		var pool: Array = NatureKit.trial_trees(id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], mood, region, species)
		for model: Variant in pool:
			radius = maxf(radius, stand_tall_radius(str(model), max_h, light))
	for entry: Dictionary in features:
		var k: String = str(entry.get("kind", ""))
		if k == "ruined_wall":
			var wall_h: float = FeatureDressing.size_of(entry, "h", 1.9, 0.9, 2.8)
			for piece: String in FeatureDressing.present(FeatureDressing.RUINED_WALL_PIECES, "rock_flat"):
				radius = maxf(radius, NatureKit.radius_of(piece, light) * NatureKit.scale_for(piece, wall_h, light))
		elif k == "arch":
			radius = maxf(radius, FeatureDressing.size_of(entry, "w", 3.0, 2.0, 4.0) * 0.5)
	return radius

func land_reach() -> float:
	return spot_limit() + max_crown_radius() * max_foot_share()

static func land_window(frozen: GroundHeight, placed: Transform3D, half_extent: float) -> Rect2i:
	var gl: GroundLand = frozen.land
	if gl.source != GroundHeight.Source.FINE:
		return Rect2i()
	var world := PackedVector3Array([
		placed * Vector3(-half_extent, 0.0, -half_extent),
		placed * Vector3(half_extent, 0.0, -half_extent),
		placed * Vector3(-half_extent, 0.0, half_extent),
		placed * Vector3(half_extent, 0.0, half_extent),
	])
	var min_e: float = INF
	var max_e: float = -INF
	var min_n: float = INF
	var max_n: float = -INF
	for at: Vector3 in world:
		var e: float = at.x / Grid.SIZE
		var n: float = -at.z / Grid.SIZE
		min_e = minf(min_e, e)
		max_e = maxf(max_e, e)
		min_n = minf(min_n, n)
		max_n = maxf(max_n, n)
	var half: float = 0.5
	var west_line: float = gl.west - half
	var east_line: float = gl.west + gl.wide - half
	var north_line: float = gl.north + half
	var south_line: float = gl.north - gl.deep + 1 - half
	var lo_e: float = maxf(min_e, west_line)
	var hi_e: float = minf(max_e, east_line)
	var lo_n: float = maxf(min_n, south_line)
	var hi_n: float = minf(max_n, north_line)
	if lo_e > hi_e or lo_n > hi_n:
		return Rect2i()
	var per: float = float(gl.per)
	var p0 := Vector2((lo_e - west_line) * per - 0.5, (north_line - hi_n) * per - 0.5)
	var p1 := Vector2((hi_e - west_line) * per - 0.5, (north_line - lo_n) * per - 0.5)
	var last := Vector2i(gl.wide * gl.per - 1, gl.deep * gl.per - 1)
	var from: Vector2i = Vector2i(p0.floor()).clamp(Vector2i.ZERO, last)
	var to: Vector2i = (Vector2i(p1.floor()) + Vector2i.ONE).clamp(Vector2i.ZERO, last)
	return Rect2i(from, to - from + Vector2i.ONE)

static func land_digest(frozen: GroundHeight, placed: Transform3D, half_extent: float) -> PackedByteArray:
	var gl: GroundLand = frozen.land
	if gl.source == GroundHeight.Source.NONE:
		return PackedByteArray()
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	if gl.source == GroundHeight.Source.FINE:
		var window: Rect2i = land_window(frozen, placed, half_extent)
		context.update(var_to_bytes([GroundHeight.Source.FINE, window.position, window.size, gl.west, gl.north, gl.wide, gl.deep, gl.per]))
		if window.has_area():
			var piece: Image = gl.image.get_region(window)
			piece.convert(Image.FORMAT_RF)
			context.update(piece.get_data())
			if gl.cuts != null:
				var cut_rect: Rect2i = window.intersection(Rect2i(Vector2i.ZERO, gl.cuts.get_size()))
				context.update(var_to_bytes([gl.cuts.get_size(), cut_rect.position, cut_rect.size]))
				if cut_rect.has_area():
					var cut_piece: Image = gl.cuts.get_region(cut_rect)
					cut_piece.convert(Image.FORMAT_R8)
					context.update(cut_piece.get_data())
		return context.finish()
	var world := PackedVector3Array([
		placed * Vector3(-half_extent, 0.0, -half_extent),
		placed * Vector3(half_extent, 0.0, -half_extent),
		placed * Vector3(-half_extent, 0.0, half_extent),
		placed * Vector3(half_extent, 0.0, half_extent),
	])
	var min_e: float = INF
	var max_e: float = -INF
	var min_n: float = INF
	var max_n: float = -INF
	for at: Vector3 in world:
		var e: float = at.x / Grid.SIZE
		var n: float = -at.z / Grid.SIZE
		min_e = minf(min_e, e)
		max_e = maxf(max_e, e)
		min_n = minf(min_n, n)
		max_n = maxf(max_n, n)
	var i0: int = floori(min_e)
	var i1: int = floori(max_e) + 1
	var j0: int = floori(min_n)
	var j1: int = floori(max_n) + 1
	var vals := PackedFloat32Array()
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			vals.append(float(gl.sampler.call(i, j)))
	context.update(var_to_bytes([GroundHeight.Source.SAMPLER, i0, j0, i1, j1]))
	context.update(vals.to_byte_array())
	return context.finish()

static func side_facts(room_edge: SideFalloff.Room) -> Array:
	if room_edge == null:
		return []
	return [room_edge.middle, room_edge.west, room_edge.north, room_edge.band, room_edge.facing]

func stamp() -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(input))
	if land and _land_frozen != null:
		context.update(land_digest(_land_frozen, _land_placed, land_reach()))
	return context.finish().hex_encode().substr(0, STAMP_LENGTH)

func relight(kit_light: bool) -> void:
	light = kit_light
	input["light"] = kit_light

func kit_word() -> String:
	return "light" if light else "full"

func place() -> Dictionary:
	side = SideDressing.Wood.new()
	side.edge = side_edge
	side.light = light
	counted = []
	fixed = []
	drawn = []
	asked = -1
	stood = -1
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":terrain-v1").hash()
	var groups: Dictionary[String, Array] = {}
	TerrainPlacing.accent_draws(patch, rng, area, roads, light)
	var positions: Array[Vector3] = []
	for i: int in range(64):
		var point: Vector3 = TerrainPlacing.lean_point(border_open, rng, 6.7)
		if KeptClear.in_wells(wells, point, 0.0):
			continue
		positions.append(point)
	var tree_scale: float = float(patch.get("tree_scale", 0.8))
	if deep or (has_stand() and not wood):
		SideDressing.wood_sides(self)
	if deep:
		TerrainPlacing.dress_deep_forest(groups, self, rng, patch)
	elif wood:
		CanopyStand.dress(groups, self, rng, canopy_tier)
	elif has_stand():
		TerrainPlacing.dress_forest(groups, self, rng, density, tree_scale)
	match terrain if not wood else "":
		"FOREST":
			if stand == "none":
				TerrainPlacing.dress_field(groups, self, rng, density, false)
		"FIELD", "ROAD":
			TerrainPlacing.dress_field(groups, self, rng, density, terrain == "ROAD")
		"BRUSH":
			TerrainPlacing.dress_brush(groups, self, rng, density)
		"HILLS", "MOUNTAINS":
			TerrainPlacing.dress_high_country(groups, self, rng, positions, density, massif, slope_sides)
		"SHALLOW":
			dress_shallow(groups, rng, positions)
		"RAPIDS":
			var big: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("water_big", rng, 2), ["rock"])
			var small: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("water", rng, 2), ["rock_small"])
			for i: int in range(mini(10, positions.size())):
				TerrainPlacing.strew(groups, self, big[i % big.size()] if i < 6 else small[i % small.size()], positions[i] + Vector3.UP * 0.05,
					rng.randf_range(0.6, 1.2) if i < 6 else rng.randf_range(0.3, 0.55), rng.randf_range(0, TAU))
		"UNDERWATER":
			for i: int in range(mini(8, positions.size())):
				var tall: float = 0.3 * rng.randf_range(0.7, 1.3)
				TerrainPlacing.plant(groups, self, NatureKit.ordinary_reed(tall, light), positions[i], tall, rng.randf_range(0, TAU))
	if canopy_tier == Canopy.LONE:
		CanopyStand.dress(groups, self, rng, canopy_tier)
	SideDressing.dress(groups, self)
	if not under.is_empty():
		dress_under(groups, rng)
	elif stand == "deep":
		rng.seed = (key + ":floor-v1").hash()
		TerrainPlacing.floor_growth(groups, self, rng, WOOD_FLOOR_STEP)
	if bare_rock:
		TerrainPlacing.drop_rocks(groups, light)
	var feature_groups: Dictionary[String, Array] = {}
	if FeatureDressing.dress(feature_groups, self) <= 0 or rock_top and TerrainPlacing.drop_rocks(feature_groups, light) <= 0:
		feature_groups = {}
	var own: DressingPlan = DressingPlan.of(self, groups, OWN_COLOURS, false)
	var feature_plan: DressingPlan = DressingPlan.of(self, feature_groups, FEATURE_COLOURS, true) if not feature_groups.is_empty() else null
	return {"own": own, "features": feature_plan}

func dress_under(groups: Dictionary[String, Array], rng: RandomNumberGenerator) -> void:
	for piece: String in groups.keys():
		if (bare and NatureKit.is_plant(piece, light)) or piece.begins_with("bush") or piece in ["plant", "fern"]:
			groups.erase(piece)
	if under == "none":
		return
	rng.seed = (key + ":under-v1").hash()
	var shrubs: Array = NatureKit.UNDERGROWTH["shrubs"]
	if under == "whole":
		TerrainPlacing.scatter(groups, self, rng, 36, shrubs, 1.1)
		TerrainPlacing.floor_growth(groups, self, rng, THICKET_FLOOR_STEP)
	else:
		for i: int in range(3 if under == "patches" else 1):
			TerrainPlacing.thicket(groups, self, rng, TerrainPlacing.lean_point(border_open, rng, 5.5), 1.8, 5, shrubs, 0.9)

func dress_shallow(groups: Dictionary[String, Array], rng: RandomNumberGenerator, positions: Array[Vector3]) -> void:
	var reeds: int = int(round(lerpf(MARSH_REEDS.x, MARSH_REEDS.y, marsh)))
	var stones: int = int(round(lerpf(MARSH_STONES.x, MARSH_STONES.y, marsh)))
	var bed: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("water", rng, 3), ["rock_small"])
	for i: int in range(mini(reeds + stones, positions.size())):
		var size: float = rng.randf_range(0.7, 1.35)
		if i < reeds:
			TerrainPlacing.plant(groups, self, NatureKit.ordinary_reed(0.45 * size, light), positions[i], 0.45 * size, rng.randf_range(0, TAU))
		else:
			TerrainPlacing.strew(groups, self, bed[i % bed.size()], positions[i] + Vector3.UP * 0.02, 0.5 * size, rng.randf_range(0, TAU))
	if marsh > 0.5:
		TerrainPlacing.scatter(groups, self, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.3)
		TerrainPlacing.reed_beds(groups, self, rng, marsh)

func closers_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + CLOSERS).hash()
	return rng

static func warm() -> DressingSite:
	var site := DressingSite.new()
	site.id = "warm"
	site.key = "warm:dressing"
	site.terrain = "FOREST"
	site.dial = DistanceDial.numbers()
	site.on_dial = DistanceDial.on(site.dial)
	site.play_area = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	site.area = site.play_area
	site.keep_outs = DressingKeepOuts.new()
	var hills := PackedFloat32Array()
	hills.resize(ReliefMaths.LIFT_AT + 10)
	hills.fill(0.2)
	site.relief = hills
	return site
