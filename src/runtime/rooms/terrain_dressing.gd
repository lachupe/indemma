class_name TerrainDressing
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
## What stands on a room's ground, moved out of MapTerrain (the architecture plan's phase 3, wave 2b): a cave's pillars and
## rubble (build_cave_details()), the accents a region leaves lying about (accent_draws()), the scatter of trees, rocks,
## scrub and webs a terrain asks for (build_details() and the dress_*() of each terrain), the placing rules every piece goes
## through (fits(), add(), plant(), crag(), strew(), raise_ground()), the shared meshes and settle_on_ground(), which sets
## a piece on the lie of the land. Each function takes the room it dresses as `room`; the ground itself (lay_floor(), the
## relief, the roads) stays MapTerrain's, its rules in GroundEdges and TerrainFacts.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## How many looks each terrain has. A room keeps the same one for as long as its identity
## does, so walking back into a wood finds the same wood.
const VARIANTS: Dictionary = {
	"FOREST": 4, "FIELD": 3, "ROAD": 3, "BRUSH": 3, "HILLS": 3, "MOUNTAINS": 3,
}

## Largest footprint a single scattered object may have. Without it a region that asks for
## big trees and dense planting produces canopies wider than the room.
const MAX_FOOTPRINT: float = 2.6

## Pieces that are the ground rather than something standing on it, and so take the room's
## own colour: the pack's hill tile is grass, which would turn a mountain into a meadow.
const GROUND_PIECES: Array[String] = ["mound", "slab"]

## Tallest a tree may stand. A person is EntityView.HEIGHT, a little over one and a half
## units, and a room is sixteen across; a tree three or four times a person's height reads
## as woodland, while one filling half the room reads as a mistake.
const MAX_TREE_HEIGHT: float = 7.5

static var shared_meshes: Dictionary[String, Mesh] = {}

## Stalagmites and rubble for an underground room, which previously had no interior at all.
## Subject to the same clearance rule as everything else: the middle of the floor belongs
## to whoever is standing in it.
static func build_cave_details(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":cave-v1").hash()
	# The room's wall kit's where it has them (WallKitRule: the dwarven pillar), the family's own otherwise.
	# One of the kit's pillars by the room where it has several (a defiled hall's: whole, or wound with chain and skulls).
	var pillars: Mesh = CaveKit.mesh("pillar", room.masonry, room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
	var rubble: Mesh = CaveKit.mesh("rubble", room.masonry, room.wall_kit)

	# On the floor of a raised cave, which slopes where it meets the rooms beside it (MapElevation).
	var relief: PackedFloat32Array = room.ground_facts.relief
	if pillars != null:
		var placed: Array[Transform3D] = []
		if room.hewn:
			placed = []		# nobody leaves a stalagmite standing in a gallery they cut, and a tunnel has no colonnade
		elif room.masonry == "worked":
			placed = colonnade(room, catalogue)
			# Up to the ceiling over each (RoomCeiling.height_over(); TODO FIX.119): they kept the file's height, 4.2,
			# under a hall risen to 8 and more. In three parts where the kit has its pillar so (CaveKit.pillar_stack()):
			# the foot and the head as cut, the shaft stood on itself; else the one model stretched.
			var parts: Array[Mesh] = CaveKit.pillar_parts(room.wall_kit, OverlayKeys.stable_key(catalogue, room.id)) \
				if WallKitRule.base(room.wall_kit) == room.masonry else ([] as Array[Mesh])
			var tops: PackedFloat32Array = []
			for index: int in range(placed.size()):
				var top: float = pillars.get_aabb().end.y
				if room._overlay != null and room.sky != RoomSky.OPEN:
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
				# The shafts keep the batch's old name (what is placed later keeps out of it, MapProps); the feet and the
				# heads beside it.
				for part: int in range(3):
					if by_part.has(parts[part]):
						batch(room, PILLAR_BATCHES[part], parts[part], by_part[parts[part]])
				placed = []
		elif smooth_floor(catalogue, room.id):
			placed = []		# a floor its words call smooth or polished stands bare (Gabil Felak: "the floor is perfectly smooth", FIX.537)
		else:
			placed = [] as Array[Transform3D] if CaveRoomField.of(room) != null else stalagmites(rng, RoomArea.dressing_of(room))   # a shell room: CaveFormationDraw
		if not relief.is_empty() or room.has_meta(CaveRoomField.META):
			settle_on_ground(placed, relief, "pillar", room.ground_facts.land_edge,
				room.ground_facts.relief_scale, CaveRoomField.ground_of(room))
		batch(room, "CavePillars", CaveFormations.or_pillar(pillars, room), placed)

	# The floor-detail piece is a full four-unit tile. Scattered at random it tiles the room
	# into a patchwork and fights the shader ground for the same plane, so it is used
	# sparsely, shrunk, and lifted clear.
	if rubble == null or room.has_meta(CaveRoomField.META):   # a flat tile reads as a patch on a shell's uneven floor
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

## Columns in worked stone, set out rather than scattered.
##
## Someone cut these, so they stand in matching pairs flanking the way through, at one
## height, square to the room. Scattering them at random sizes is what a cave does to
## stalagmites, and it made a dwarven hall look like a natural cavern with pillars dropped
## into it.
##
## Only a hall gets them. The map says how many ways lead out of a room, and a stretch of
## tunnel with two ends is not somewhere anyone would raise a colonnade.
static func colonnade(room: MapRoomView, catalogue: MapCatalogue) -> Array[Transform3D]:
	var exits: Dictionary = catalogue.exits_of(room.id)
	var ways: int = 0
	for direction: String in Grid.SIDES:
		if MapPresentation.visible_exit(exits.get(direction, {})):
			ways += 1
	var placed: Array[Transform3D] = []
	if ways < 3:
		return placed
	# Off the active area (RoomArea), and symmetric about the middle.
	const OFFSET: float = 4.6
	for x: float in [-OFFSET, OFFSET]:
		for z: float in [-OFFSET, OFFSET]:
			placed.append(Transform3D(Basis().scaled(Vector3(0.85, 1.0, 0.85)), Vector3(x, 0.0, z)))
	return placed

## Whether room `id`'s words call its floor smooth, polished or level (room_words.json "terrain_dressing.SMOOTH_FLOOR"): no
## stalagmite stands on it.
static func smooth_floor(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue != null and catalogue.rooms.has(id) and WordLists.rx("terrain_dressing.SMOOTH_FLOOR").search(RoomWords.joined(catalogue, id)) != null

## What grows in a cave nobody cut: a few, at differing sizes, wherever they happen to be.
static func stalagmites(rng: RandomNumberGenerator, area: ActiveArea) -> Array[Transform3D]:
	var placed: Array[Transform3D] = []
	for i: int in range(20):
		var point := Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0))
		var size: float = rng.randf_range(0.45, 0.95)
		# The pillar mesh is roughly 2.6 across, so its footprint scales with it.
		if not fits(area, point, 1.3 * size):
			continue
		placed.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, rng.randf_range(0.5, 1.0), size)),
			point))
		if placed.size() >= 3:
			break
	return placed

## The batches a colonnade in three parts is drawn in: its feet, its shafts (under the name the one-piece pillars have)
## and its heads.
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
	# Kept beside the batch so that anything placed afterwards can keep out of it: reading
	# the transforms back from the MultiMesh does not work without a renderer.
	BatchPoses.keep(node, placements)
	room.add_child(node)

## Which look a room wears. Authored overlays win; otherwise it is derived from the room's
## stable identity, so it survives a map reimport and is the same on every machine.
static func variant_of(catalogue: MapCatalogue, id: String, terrain: String, patch: Dictionary) -> int:
	var count: int = int(VARIANTS.get(terrain, 1))
	if count <= 1:
		return 0
	if patch.has("variant"):
		return int(patch["variant"]) % count
	return absi((OverlayKeys.stable_key(catalogue, id) + ":variant").hash()) % count

## A little of whatever a region leaves lying about: a campfire in Rohan, a pot in Moria,
## a fence post in the Shire. Returned as draws -- which piece, where, how tall, turned which
## way -- for the ones that fit.
##
## At most two a room, and most rooms get none. They are what tells one place from another
## up close, and the moment there are enough of them to notice in every room they stop
## doing that and become clutter.
##
## They are no longer planted here. Seeded at random, they are props like any other now (see
## RoomSeeding.seeded_items), so that a room says which of its things were scattered and a hand
## can move or remove one. The draws are still taken first from the terrain's own generator,
## the way they always were, so that each accent is the piece it was in the place it stood and
## nothing scattered after it has moved.
##
## `area` is the room's active area and `roads` the roads the accents keep off (fits()); no roads by default, which is what
## every caller but build_details() means. It reads nothing else, so the loader's thread may ask it (RoomSeeding.seeded_items(),
## from the check of the hand's edits) while the main thread dresses a room.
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
		# Sized to stand about knee to waist height, whatever the piece is natively.
		var height: float = rng.randf_range(0.7, 1.2)
		var yaw: float = rng.randf_range(0.0, TAU)
		var radius: float = NatureKit.radius_of(piece) * NatureKit.scale_for(piece, height)
		if radius > MAX_FOOTPRINT or not fits(area, point, radius, -1.0, roads):
			continue
		result.append({"piece": piece, "point": point, "height": height, "yaw": yaw})
	return result

## Ground cover drawn in the room's own ground colour rather than the region's tint, so a
## grass tile sits on grass instead of hovering over it in a different green. Lifted towards
## white first: the tint multiplies the texture, and at full strength it swallows the
## detail.
static func ground_material(room: MapRoomView, mesh: Mesh, tint: Color) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
		tint.lerp(Color.WHITE, 0.35), room.kit_saturation)

static func build_details(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":terrain-v1").hash()
	# Nothing planted here stands on the room's active area, its ways or its roads (fits(), RoomArea, MapTerrain.fits_road()).
	_dressing_room = room
	room.remove_meta(DialRanks.COUNTED)   # (a room dressed again counts its pieces again)
	var groups: Dictionary[String, Array] = {}
	var terrain: String = room.terrain
	var border_open: Array = open_sides_of(catalogue, room.id) if terrain in BORDER_TERRAINS else []
	room.set_meta(BORDER_OPEN, border_open); SideDressing.begin(catalogue, room.id, terrain in BORDER_TERRAINS)
	var density: float = room.vegetation
	var tree_scale: float = float(patch.get("tree_scale", 0.8))
	var ground_tint := Color(str(patch.get("ground_color", MapRoomView.COLORS.get(terrain, "73796c"))))
	# Taken for the draws alone: the accents themselves are props now.
	accent_draws(patch, rng, dressing_area(), dressing_roads())
	# Candidates only: whether one is usable depends on how large the object placed there
	# turns out to be, so the clearance test happens in add().
	FrameBudget.begin(&"dress.plan")
	var positions: Array[Vector3] = []
	for i: int in range(64):
		var point: Vector3 = lean_point(border_open, rng, 6.7)
		if RoomExits.in_stairwell(room, point, 0.0): continue
		positions.append(point)
	# A dark wood's land (a region's `canopy`, Mirkwood's, Dol Guldur's) is close-set tall trees whose crowns meet overhead; so is
	# a room under a closed roof of leaves elsewhere (GroundCanopy, CanopyWood), or open ground under its big trees (LONE).
	var deep: bool = float(patch.get("canopy", 0.0)) > 0.0 and terrain in DEEP_TERRAINS and not room.has_meta("canopy")
	var tier: StringName = GroundCanopy.NONE if deep or room.has_meta("canopy") else GroundCanopy.of(catalogue, overlay, room.id)
	var wood: bool = deep or tier == GroundCanopy.CLOSED or tier == GroundCanopy.SHADED
	if wood or terrain == "FOREST":
		room.tree_mood = NatureKit.room_mood(catalogue, room.id)  # its words' trees, for the kit-trees trial (NatureKit.room_mood())
		room.tree_species = TreeSpecies.room_species(catalogue, room.id)  # the tree its words name, first (TreeSpecies.room_species())
	if deep or (terrain == "FOREST" and not wood): SideDressing.wood_sides(room, border_open)   # (FEAT.320: gaps and bands)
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
			# On a hand's massif the rock is the land's own walls (FEAT.71, the user at 8237: "There is no need to add boulders"):
			# no crags, tors or strewn stones, only the turf's drifts.
			var massif: bool = catalogue.layout != null and catalogue.layout.ground != null \
				and not catalogue.layout.ground.massif_style(room.id).is_empty()
			# a side whose words name a boulder slope (the readings' scree) keeps its rock (FEAT.91 package 19 spares it)
			var slope_sides: Array[int] = []
			for side: int in range(4):
				if overlay != null and str(MapPresentation.side_style(catalogue, overlay, room.id, side, [], "rock").get("kind", "")) == "scree":
					slope_sides.append(side)
			dress_high_country(groups, room, rng, positions, density, massif, slope_sides)
		"SHALLOW":
			# A marsh is reeds and sedge; a stream has its stones.
			var marsh: float = GroundEdges.marshiness(catalogue, room.id)
			var reeds: int = int(round(lerpf(8.0, 22.0, marsh)))
			var stones: int = int(round(lerpf(7.0, 1.0, marsh)))
			# Water-worn stones and pebbles, a few kinds a room (NatureKit.ROCK_POOLS).
			var bed: Array[String] = pool_or(NatureKit.pick("water", rng, 3), ["rock_small"])
			for i: int in range(mini(reeds + stones, positions.size())):
				var size: float = rng.randf_range(0.7, 1.35)
				if i < reeds: plant(groups, "reed", positions[i], 0.45 * size, rng.randf_range(0, TAU))
				else: strew(groups, bed[i % bed.size()], positions[i] + Vector3.UP * 0.02, 0.5 * size, rng.randf_range(0, TAU))
			if marsh > 0.5:
				scatter(groups, room, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.3)
				reed_beds(groups, room, rng, marsh)
		"RAPIDS":
			# The stones the water breaks over, big and small: rounded boulders and pebbles, a few kinds a room.
			var big: Array[String] = pool_or(NatureKit.pick("water_big", rng, 2), ["rock"])
			var small: Array[String] = pool_or(NatureKit.pick("water", rng, 2), ["rock_small"])
			for i: int in range(mini(10, positions.size())):
				strew(groups, big[i % big.size()] if i < 6 else small[i % small.size()], positions[i] + Vector3.UP * 0.05,
					rng.randf_range(0.6, 1.2) if i < 6 else rng.randf_range(0.3, 0.55), rng.randf_range(0, TAU))
		"UNDERWATER":
			for i: int in range(mini(8, positions.size())):
				plant(groups, "reed", positions[i], 0.3 * rng.randf_range(0.7, 1.3), rng.randf_range(0, TAU))
	if tier == GroundCanopy.LONE: CanopyWood.dress(groups, room, rng, catalogue, tier)
	FrameBudget.end(&"dress.plan")
	FrameBudget.begin(&"dress.sides")
	SideDressing.dress(groups, room, catalogue)
	FrameBudget.end(&"dress.sides")
	# The top of a single boulder or rock (clean_top()) carries no stone (the user at 101929: "remove ALL rocks from the top of the boulder"),
	# nor a marsh (RoomGround.is_marsh(), FIX.547: "rocks in the marshes"; a stone its words name is the features', below).
	if clean_top(str(catalogue.rooms.get(room.id, {}).get("name", ""))) or RoomGround.is_marsh(catalogue, room.id): drop_rocks(groups)
	# On the distance dial (DialRanks), a dark wood's and a CanopyWood room's trunks too (FEAT.295; their crowns: WoodCrowns).
	var dial: bool = DialRanks.on_dial(room, catalogue)
	FrameBudget.begin(&"dress.lay")
	lay_groups(room, catalogue, groups, rng, deep or tier != GroundCanopy.NONE, ground_tint, "Terrain_", dial)
	FrameBudget.end(&"dress.lay")
	# What the rooms' words name on the land (the feature catalogue's dressing, FeatureDressing), behind its setting: drawn
	# after the terrain's own draws and from each entry's own seed, so the terrain stays as it was; through the same keep-outs.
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
	if tier != GroundCanopy.NONE: CanopyWood.close(room, rng, catalogue, tier, groups)
	if deep:
		close_canopy(room, rng, patch, catalogue, groups)
		hang_webs(room, rng, groups, int(patch.get("cobwebs", 0)))
		watch_eyes(room, rng, float(patch.get("eyes", 0.0)))
	FrameBudget.end(&"dress.close")
	_dressing_room = null; SideDressing.end()
	room.remove_meta(BORDER_OPEN)

## Takes off what `groups` holds where nothing may stand -- the room's roads, a miniature's buildings beside it, where a cliff
## cut its floor -- stands the rest on the ground and draws each group as one batch named `prefix` + its piece, its colours
## from `rng`. build_details() lays the terrain's draws ("Terrain_") and the feature catalogue's (FeatureDressing) so. `dial`:
## the room is on the distance dial (DialRanks): each piece carries its class, and the terrain's draws their extra ranks,
## drawn after the room's own in each batch, their colours from a draw of their own so the room's own stay as they were.
static func lay_groups(room: MapRoomView, catalogue: MapCatalogue, groups: Dictionary[String, Array], rng: RandomNumberGenerator,
		deep: bool, ground_tint: Color, prefix: String, dial: bool = false) -> void:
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
	for kind: String in kinds:
		var base: int = (groups.get(kind, []) as Array).size()
		var placements: Array = (groups.get(kind, []) as Array) + (extras.get(kind, []) as Array)
		var custom: Array[Color] = []
		if dial: custom = PiecePlacer.customs_of(DistanceDial.numbers(catalogue), kind, placements, base, starts, feature, room.get_meta(DialRanks.FIXED, []), room.get_meta(DialRanks.COUNTED, []))
		if not relief.is_empty() or room.has_meta(Placement.LAND):
			settle_on_ground(placements, relief, kind, room.ground_facts.land_edge,
				room.ground_facts.relief_scale, Placement.view_ground(room) if room.has_meta(Placement.LAND) else Callable())
			# The groups keep their pieces settled: what is hung on them later (webs, a wood's roof) reads them.
			for i: int in range(base):
				groups[kind][i] = placements[i]
		var mesh: Mesh = mesh_for(kind)
		var toned: bool = mesh.get_surface_count() > 1 and not kind in GROUND_PIECES
		var crown: bool = kind.begins_with("tree_")   # a dark wood's roof opens from above; any other wood's in front of the room
		var shown: Mesh = canopy_mesh(room, mesh, deep) if crown else toned_mesh(room, mesh) if toned else mesh
		var material: Material = DressingLook.material_of(room, kind, mesh, toned, crown, deep, ground_tint)
		var on: bool = dial and DialRanks.palette_drawn(shown, material)
		if not on: placements.resize(base)   # (no extras where the shader would not hold them at nothing near)
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		instances.use_custom_data = on
		instances.mesh = shown
		instances.instance_count = placements.size()
		# Rock takes the room's tones (rock_tone()), from a draw of its own so the rest stays as it was.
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
		batch.lod_bias = FarLevels.bias_of(placements)   # its far copy at its drawn size: a tree stood tall, no stick far off (FEAT.319)
		# Only the room's own pieces stand in the way of what is placed later (PropSlots.occupied()).
		batch.set_meta(DialRanks.BASE, base)
		if on: DialRanks.keep(room, batch, custom, ranks)
		if rock:
			batch.set_meta("tones", tones)   # (what the colours were drawn from: a test cannot read them back without a renderer)
		if NatureKit.is_kit_tree(kind) and not crown and not on:
			# Off the dial a room's kit trees end where their size says (DrawReach.decor(): a tree is big, so where the window
			# does); on it, which owns their size far off (FEAT.295), they end where the window does.
			DrawReach.decor(batch, batch.multimesh.mesh.get_aabb().size.y if batch.multimesh.mesh != null else 0.0)
		# Every tree's shadow, kit or classic, by Game > Graphics… > Tree shadows.
		if NatureKit.is_tree(kind):
			DrawReach.tree(batch)
		room.add_child(batch)

## FEAT.67 point 3, made mild by FEAT.303: a room's growth and stones lean a little toward its closed sides (closed_lean()), so
## that a wood reads thicker where no way leads; the middle and the ways out are the active area's (RoomArea, fits()), not a
## thinning of the draw. The open sides of the room build_details() is dressing (west, north, east, south: an exit that way),
## [] where the lean is off (towns, water, underground): kept on the room under BORDER_OPEN while build_details() dresses it.
const BORDER_OPEN: StringName = &"border_open"
const BORDER_TERRAINS: Array[String] = ["FOREST", "FIELD", "BRUSH", "HILLS", "MOUNTAINS", "SHALLOW", "ROAD"]
## How far in from a closed side the lean reaches (units), and the least weight a point far from one keeps.
const CLOSED_BAND: float = 3.5
const LEAN_LEAST: float = 0.6

## Which of a room's sides (west, north, east, south) a way leaves by.
static func open_sides_of(catalogue: MapCatalogue, id: String) -> Array:
	var exits: Dictionary = catalogue.exits_of(id) if catalogue != null else {}
	var out: Array = []
	for name: String in MapPresentation.SIDES:
		var entry: Variant = exits.get(name, {})
		out.append(entry is Dictionary and not (entry as Dictionary).is_empty() and MapPresentation.visible_exit(entry as Dictionary))
	# A way up or down over the ground to a room beside (GroundWays) leaves by the side toward it, as a level exit does: its gap is
	# kept (review 2026-10-18 E17, 8739 Broad Ridge's wall at its way down).
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout != null:
		for direction: String in MapLayout.VERTICAL:
			var entry: Variant = exits.get(direction, {})
			if not (entry is Dictionary) or (entry as Dictionary).is_empty() or not MapPresentation.visible_exit(entry as Dictionary):
				continue
			var far: String = RoomWays.far_end(catalogue, id, direction)
			if GroundWays.applies(layout, id, far):
				out[GroundWays.side_toward(layout, id, far)] = true
	return out

## How much a point of the room (room-local, the room -8..8) is wanted: 1 within CLOSED_BAND of a closed side, LEAN_LEAST far
## from any; 1 everywhere with the lean off.
static func closed_lean(open: Array, point: Vector3) -> float:
	if open.size() != 4:
		return 1.0
	var closed: float = 0.0
	for side: int in range(4):
		if not bool(open[side]):
			var to_side: float = [point.x + 8.0, point.z + 8.0, 8.0 - point.x, 8.0 - point.z][side]
			closed = maxf(closed, 1.0 - clampf((to_side - 0.5) / CLOSED_BAND, 0.0, 1.0))
	return LEAN_LEAST + (1.0 - LEAN_LEAST) * closed

## A point within `reach` of the room's middle, leaning toward its closed sides (closed_lean()): kept by its weight, else drawn
## once more.
static func lean_point(open: Array, rng: RandomNumberGenerator, reach: float) -> Vector3:
	var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
	if open.size() == 4 and rng.randf() >= closed_lean(open, point):
		point = Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
	return point

## The roads (MapTerrain.road_record(), kept on the room by lay_floor()) and the active area (RoomArea) of the room
## build_details() is dressing, which nothing it plants may stand on: its helpers hand them to fits() (add(), stand_tall(),
## hang_webs()). Main thread only, set and read inside build_details(); fits() itself never reads them, so that a fits()
## asked from another thread (accent_draws() on the loader's) does not see the room being dressed meanwhile.
static var _dressing_room: MapRoomView = null

static func dressing_roads() -> Dictionary: return _dressing_room.ground_facts.road_lines if _dressing_room != null else NO_ROADS
static func dressing_area() -> ActiveArea: return RoomArea.dressing_of(_dressing_room) if _dressing_room != null else RoomArea.plain()
## No roads: fits() and accent_draws() by default.
const NO_ROADS: Dictionary = {}

## The two tones a room's rock is drawn in (NatureKit.ROCK_TONES), the first the commoner, by its terrain: most of it one,
## the rest the other, and the next room likely another pair, so no stretch of country is one colour of stone. "I think I
## didn't like full all-white rocks everywhere." Drawn with `rng`, the room's own.
static func rock_tone(terrain: String, rng: RandomNumberGenerator) -> Array[Color]:
	var weights: Dictionary = NatureKit.ROCK_TONE_WEIGHTS.get(terrain, NatureKit.ROCK_TONE_DEFAULT)
	var first: String = NatureKit.draw_tone(weights, rng)
	var second: String = first
	for attempt: int in range(4):
		second = NatureKit.draw_tone(weights, rng)
		if second != first:
			break
	return [NatureKit.ROCK_TONES[first], NatureKit.ROCK_TONES[second]]

## `chosen`, or `otherwise` where it is empty: a pool's pieces, or the old stone where no pack is here.
static func pool_or(chosen: Array[String], otherwise: Array) -> Array[String]:
	if not chosen.is_empty():
		return chosen
	var fallback: Array[String] = []
	fallback.assign(otherwise)
	return fallback

## A little difference from one plant or stone to the next: some darker, some a shade warmer or
## cooler. A wood of identical trees in one flat colour is what a toy set looks like.
static func weathered(rng: RandomNumberGenerator) -> Color:
	var shade: float = 1.0 - rng.randf_range(0.0, 0.16)
	var warmth: float = rng.randf_range(-1.0, 1.0)
	return Color(shade * (1.0 + warmth * 0.03), shade, shade * (1.0 - warmth * 0.06))

## A wood: trees of the variant's kind in a mix of shapes, as many as its forest's kind and zone ask (ForestStand), spread
## over the room off its active area; undergrowth gathered round their feet and in patches along the edges, and the odd
## stone, stump or fallen trunk.
static func dress_forest(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		catalogue: MapCatalogue, density: float, tree_scale: float) -> void:
	var variant: int = room.variant
	# The wood's own trees, or the kit's while the kit-trees trial is on (NatureKit.trial_trees()): every wood's.
	var species: Array = NatureKit.trial_trees(room.id, variant, NatureKit.TREES[NatureKit.FOREST_TREES[variant]], room.tree_mood, room.region, room.tree_species)
	# 0 broadleaf, 1 birchwood, 2 conifer, 3 old dense wood: shrubs under leaves, ferns under
	# needles and in the old woods.
	var under: Array = NatureKit.UNDERGROWTH["ferns"] if variant >= 2 else NatureKit.UNDERGROWTH["shrubs"]
	var taller: float = NatureKit.trial_tall(room.id, room.tree_mood)
	# The trial's default wood holds its kit trees to a share of their crown by how tall the room's trees stand (an old
	# dense wood's a quarter taller).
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

## The terrains of a dark wood's land that are dressed as the wood: its woods, and the roads, glades
## and scrub through it, which are as close under its trees.
const DEEP_TERRAINS: Array[String] = ["FOREST", "ROAD", "FIELD", "BRUSH"]
## How much taller than wide a dark wood's trees are drawn than their pieces are made: they loom.
const DEEP_STRETCH: float = 1.25
## How much of a tree's crown its trunk is across, for the clearance rule in a dark wood: the trunks
## keep the ways through clear, and the crowns meet over them.
const TRUNK_SHARE: float = 0.22

## Mirkwood, and any wood whose region has a `canopy`: tall trees, `tree_height` tall (9.5 to 14 units,
## where an ordinary wood's stop at MAX_TREE_HEIGHT), close-set in the four corners of the room and
## across any side with no way out, their trunks keeping off the active area and its ways and their crowns
## meeting over it -- the lid the wood is dark under in first person, opened from above by
## palette_canopy.gdshader. Dead trees stand among them, ferns and shrubs at their feet, fallen trunks,
## stumps and fungus on the floor.
##
## Asked for: "the trees should be higher, denser at the edges, scarier. They might act as a lid may
## be - be more transparent when looking from the third person top-down view, and again become solid if
## in FPS."
static func dress_deep_forest(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		patch: Dictionary, _catalogue: MapCatalogue, _overlay: MapOverlay = null) -> void:
	var tall: Array = patch.get("tree_height", [9.5, 14.0])
	# Three of the wood's kinds of tree to a room, not all six: each kind is a batch, a draw of its own
	# and a shadow of its own, and a wood of rooms alike in which trees grow is no less a wood.
	var species: Array = (NatureKit.TREES["tree_mirk"] as Array).duplicate()
	for i: int in range(species.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = species[i]
		species[i] = species[j]
		species[j] = swap
	species.resize(3)
	var dead: float = float(patch.get("dead_trees", 0.15))
	# The kit's trees in place of the wood's own while the kit-trees trial is on (NatureKit.trial_deep()).
	var mood: String = room.tree_mood
	var kit: Dictionary = NatureKit.trial_deep(room.id, mood, room.region, room.tree_species)
	var taller: float = NatureKit.trial_tall(room.id, mood)
	var spots: Array[Vector3] = []
	# The corners, close-set: a jittered grid from near the active area to the room's edge,
	# with a gap here and there.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for gx: float in [3.3, 5.2, 7.1]:
				for gz: float in [3.3, 5.2, 7.1]:
					if rng.randf() < 0.14:
						continue
					spots.append(Vector3(sx * (gx + rng.randf_range(-0.45, 0.45)), 0.0, sz * (gz + rng.randf_range(-0.45, 0.45))))
	spots.append_array(SideDressing.closed_spots(rng))   # across a side with no way out the wood closes (FEAT.320)
	for point: Vector3 in spots:
		if RoomExits.in_stairwell(room, point, 0.6) or SideDressing.in_gap("tree", point):
			continue
		var height: float = rng.randf_range(float(tall[0]), float(tall[1]))
		var edge: bool = point.length() > 6.4 and (absf(point.x) < 3.0 or absf(point.z) < 3.0)
		if not kit.is_empty():
			# The kit's trees (the trial): fewer of them, their crowns being several times as wide; the dead ones
			# the kit's bare trees, more of them where the room's description names dead trees.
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
	# What grows at their feet and lies about: ferns and shrubs, fallen trunks, stumps, fungus.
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

## Whether a room of the world is dressed as a dark wood (dress_deep_forest()), as build() and
## build_details() decide it: open ground of a region with a `canopy`, not raised into a tree.
static func dark_wood(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if not str(catalogue.field(id, "terrain", "")) in DEEP_TERRAINS or catalogue.layout.frame_of(id) != MapLayout.WORLD:
		return false
	if float(overlay.resolve(catalogue, id).get("canopy", 0.0)) <= 0.0 or MapPresentation.is_indoor(catalogue, overlay, id):
		return false
	return not (catalogue.layout.ground.raise_of(id) > MapElevation.SAME \
		and str(catalogue.layout.elevation_record(id).get("kind", "")) == "tree")

## One of a dark wood's trees, `height` tall and DEEP_STRETCH narrower than its piece is made, standing
## where its trunk -- not its crown -- keeps off the active area and its ways (fits()). `edge` for a trunk across a side
## with no way out, which stands beyond where people are stood and so is not held to them.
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

## A dead tree, bare and grey-brown, `height` tall: built here (dead_tree_mesh()), since no pack has one.
static func stand_dead(groups: Dictionary[String, Array], point: Vector3, height: float, yaw: float) -> void:
	if not fits(dressing_area(), point, height * 0.03, -1.0, dressing_roads()):
		return
	if not groups.has("tree_dead"):
		groups["tree_dead"] = []
	groups["tree_dead"].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), point))

static var _dead_tree: ArrayMesh
## A bare dead tree a unit tall: a leaning, tapering trunk and five crooked limbs, each with a twig,
## in the Nature Kit's dark bark, so the palette tones it as it does the kit's trees.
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

## A tapering length of wood from `from` to `to`, `wide` across at its foot and `thin` at its tip.
static func limb(surface: SurfaceTool, from: Vector3, to: Vector3, wide: float, thin: float) -> void:
	var piece := ShapeLibrary.make_cylinder(wide, thin, from.distance_to(to), 6, 1)
	piece.cap_top = false
	var up: Vector3 = (to - from).normalized()
	var turn := Basis(Quaternion(Vector3.UP, up)) if absf(up.dot(Vector3.UP)) < 0.9999 else Basis()
	surface.append_from(piece, 0, Transform3D(turn, (from + to) * 0.5))

## The roof of a dark wood over the ways through it: clumps of leaves hung among the crowns, over the
## active area and its ways, where no trunk may stand -- the trees' own crowns reach only partway over it, and in
## first person a bright strip of sky ran along every path. Drawn with the crowns' material, so they
## open with them when the camera looks down; a gap is left here and there for a glimpse of the sky.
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
		# over the ground the trees stand on (Placement.view_ground(): the land in a room it holds; review 2026-10-18 E18)
		grounds.append(float(ground.call(at)))
		placements.append(Transform3D(basis, at + Vector3.UP * (grounds[-1] + high)))
	if not placements.is_empty():
		WoodCrowns.hang(room, catalogue, placements, grounds, rng, true, groups)

static var _crown: ArrayMesh
## A clump of leaves a unit across: a low-poly ball, its points pushed in and out so that no two
## faces lie alike, in the Nature Kit's dark leaves so the palette tones it as it does the kit's crowns.
static func crown_mesh() -> ArrayMesh:
	if _crown != null:
		return _crown
	var ball := ShapeLibrary.make_sphere(1.0, 2.0, 9, 5)
	var arrays: Array = ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(points.size()):
		var p: Vector3 = points[i]
		# The same push for the same point, so the seams of the ball stay closed.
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

## Cobwebs strung between the trunks of a dark wood, `count` of them at most: a web across the gap
## between two trees a few units apart, at a height between a person's knee and well over their head.
static func hang_webs(room: MapRoomView, rng: RandomNumberGenerator, groups: Dictionary[String, Array], count: int) -> void:
	if count <= 0:
		return
	var trunks: Array[Vector3] = []
	var poses: Array[Transform3D] = []
	var kinds: Array[String] = []
	for kind: String in groups:
		# The wood's own trees, and the kit's where the kit-trees trial stands them (their pieces are grove_*).
		if (kind.begins_with("tree_") and kind != "tree_crown") or NatureKit.is_kit_tree(kind):
			for pose: Transform3D in groups[kind]:
				trunks.append(pose.origin)
				poses.append(pose)
				kinds.append(kind)
	var placements: Array[Transform3D] = []
	var tries: int = 0
	# Hung over the ground the trunks stand on (Placement.view_ground(): the land in a room it holds), not the room's own relief: in a
	# room of the land on a slope a web stood its height over a floor that was not there, a light sliver hanging between the trunks
	# (review 2026-10-18 E18, 105936 Old Forest Trail).
	var ground: Callable = Placement.view_ground(room)
	while placements.size() < count and tries < 40 and trunks.size() > 1:
		tries += 1
		var first: int = rng.randi() % trunks.size()
		var second: int = rng.randi() % trunks.size()
		var lift: float = rng.randf_range(0.8, 3.2)
		var tilt: float = rng.randf_range(-0.3, 0.3)
		# Between the two trunks as they are drawn at the web's height (NatureKit.trunk_at(): a kit tree's trunk leans off its foot).
		var a: Vector3 = trunk_point(poses[first], kinds[first], lift)
		var b: Vector3 = trunk_point(poses[second], kinds[second], lift)
		var gap: float = Vector2(a.x - b.x, a.z - b.z).length()
		if first == second or gap < 1.4 or gap > 3.6:
			continue
		var middle: Vector3 = (a + b) * 0.5
		# Not over the ways through, where someone would walk into it.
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
	# Vines while spiders are drawn as ladybirds, and drawn again when that is switched (ProfilesController.switch_spiders()).
	batch.add_to_group(SpiderComfort.GROUP)
	room.add_child(batch)

## Where a tree's trunk stands `lift` over its foot, in the room's frame: its pose's origin carried to the trunk as drawn at that
## height (NatureKit.trunk_at(), in the mesh's units: the pose's scale taken out and put back), the pose's origin where the mesh says
## nothing.
static func trunk_point(pose: Transform3D, kind: String, lift: float) -> Vector3:
	var scale: float = maxf(pose.basis.get_scale().y, 0.001)
	var trunk: Vector2 = NatureKit.trunk_at(kind, lift / scale)
	if trunk == Vector2.INF:
		return pose.origin + Vector3.UP * lift
	return pose * Vector3(trunk.x, lift / scale, trunk.y)

## What a web between trunks is drawn as now: the web, or a vine while spiders are drawn as ladybirds (SpiderComfort).
static func webs_mesh() -> ArrayMesh:
	return vine_mesh() if SpiderComfort.ladybirds else web_mesh()

## A web's stand-in while spiders are drawn as ladybirds (FEAT.10): three strands of ivy sagging between the trunks,
## the web's unit across in its own XY plane, with a leaf now and then along each.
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
	var vine: ArrayMesh = surface.commit()
	vine.surface_set_material(0, MaterialLibrary.standard(SpiderComfort.VINE_COLOUR, 0.9, MaterialLibrary.CULL_OFF))
	_webs[&"vine"] = vine
	return vine

## The web and its vine, each made once (web_mesh(), vine_mesh()).
static var _webs: Dictionary[StringName, ArrayMesh] = {}
## A cobweb a unit across in its own XY plane: eight spokes and four rings of silk, pale and half
## see-through, lit by nothing but catching what light there is.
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
	var web: ArrayMesh = surface.commit()
	_webs[&"web"] = web
	var silk := StandardMaterial3D.new()
	silk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk.albedo_color = Color(0.7, 0.71, 0.68, 0.5)
	web.surface_set_material(0, silk)
	return web

## A thread of silk from `from` to `to` in the web's plane, `wide` across.
static func strand(surface: SurfaceTool, from: Vector3, to: Vector3, wide: float) -> void:
	var along: Vector3 = (to - from).normalized()
	var side := Vector3(-along.y, along.x, 0.0) * wide * 0.5
	for corner: Vector3 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(corner)

const EYES_SHADER: Shader = preload("res://src/runtime/world/shaders/eyes.gdshader")
static var _eye_mesh: SphereMesh
static var _eye_material: ShaderMaterial

## Now and then, in a dark wood, a pair of pale eyes low among the trunks at the room's edge, that
## open for a few seconds, blink, and are gone (eyes.gdshader): the chance a room has a pair is
## `chance`. Small and unlit, they show in the dark under the trees and are hardly there by day.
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
	for pair: int in range(pairs):
		var at: Vector3 = edge_point(rng, room).normalized() * rng.randf_range(6.6, 7.6)
		at.y = float(Placement.view_ground(room).call(at)) + rng.randf_range(0.3, 1.1)
		var facing: Vector3 = -Vector3(at.x, 0.0, at.z).normalized()
		var across := Vector3(-facing.z, 0.0, facing.x) * 0.075
		var phase: float = rng.randf()
		for side: float in [-1.0, 1.0]:
			var index: int = pair * 2 + (0 if side < 0.0 else 1)
			instances.set_instance_transform(index, Transform3D(Basis(), at + across * side))
			instances.set_instance_custom_data(index, Color(phase, 0.0, 0.0, 0.0))
	var batch := MultiMeshInstance3D.new()
	batch.name = "Terrain_eyes"
	batch.multimesh = instances
	batch.material_override = _eye_material
	DrawReach.none(batch)
	DrawReach.camera_end(batch, 60.0)   # an effect: eyes in the dark wood, near the camera only
	batch.set_meta("decorative", true)
	room.add_child(batch)

static var _canopies: Dictionary[String, Mesh] = {}
## A tree's mesh with its materials the crowns' twins (Palette.canopy(); not `from_above`, the leaves', Palette.foliage()), toned
## for the room's palette as toned_mesh() does: see-through from above (leaves: in front of the room), solid in first person.
static func canopy_mesh(room: MapRoomView, mesh: Mesh, from_above: bool = true) -> Mesh:
	var key: String = "%d|%s|%.3f|%s" % [mesh.get_instance_id(), room.kit_tint.to_html(), room.kit_saturation, from_above]
	if _canopies.has(key):
		return _canopies[key]
	var copy: Mesh = GpuReadback.copy(mesh)
	for surface: int in range(copy.get_surface_count()):
		var own: ShaderMaterial = room.kit_surface_material(mesh, surface)
		copy.surface_set_material(surface, Palette.crowned(Palette.canopy(own) if from_above else Palette.foliage(own), mesh, surface))
	_canopies[key] = copy
	return copy

## Open grassland: tufts everywhere, thickest in drifts along the edges, a bush or two where
## the plough never reached, flowers in a meadow and stones in stony ground.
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

## Scrubland: thickets of shrubs along the sides and in the corners, close in a thicket and
## sparse over dry stony ground, with ferns and grass at their fringes.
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

## Hills and mountains. The ground itself rises (relief_of); what stands on it is stone breaking
## through the turf, grass in drifts and a few low bushes on hills, and on a mountain groups of rock.
## Fewer, larger, grouped, never in a row (FEAT.91 package 19, ROCKS.md case H: the crag trios of
## stretched pieces read as obelisks dropped at random): a mountain room has one group of rock (two
## when craggy), each three to five boulders and crags at one even scale overlapping round a big one,
## its stones lying at its foot; a hill one group of two or three, or none; the groups as far apart as
## the room allows, and two points make no row. A side the words call a boulder slope (`slope_sides`,
## the readings' scree: 15161 south, MAPEDIT.9) is spared: its group stands by it and its stones lie
## along it, the slope of rock and stones the border draws (RoomBorders.build_rock_run()).
## `massif`: the room is in a hand's massif (GroundHeight.massif_style()): the land's cut faces are its rock, and no stone is strewn.
static func dress_high_country(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		positions: Array[Vector3], density: float, massif: bool = false, slope_sides: Array[int] = []) -> void:
	var variant: int = room.variant
	var mountain: bool = room.terrain == "MOUNTAINS"
	# 0 rounded, 1 craggy, 2 scree-covered.
	var count: int = 0 if massif else (2 if variant == 1 else 1) if mountain else (1 if variant == 1 or rng.randf() < 0.5 else 0)
	# A few kinds of each rock a room, from every pack (NatureKit.ROCK_POOLS): its tors, its boulders.
	var tors: Array[String] = pool_or(NatureKit.pick("tors", rng, 2), ["outcrop_b", "outcrop_c"])
	var boulders: Array[String] = pool_or(NatureKit.pick("boulders", rng, 3), ["boulder", "rock"])
	# boulders, at one even scale (a mountain's crag pieces stand tall: stretched or not they read as obelisks, ROCKS.md 2.7)
	var big: Array[String] = tors if (variant == 1 and not mountain) else boulders
	var stones: Array[String] = pool_or(NatureKit.pick("scree" if variant == 2 else "stones", rng, 3),
		NatureKit.UNDERGROWTH["stones"] if variant == 2 else ["rock_small", "rock_flat"])
	var spots: Array[Vector3] = group_spots(positions, mini(count, positions.size()), slope_sides)
	for at: Vector3 in spots:
		var width: float = rng.randf_range(2.8, 4.0) if mountain else rng.randf_range(1.8, 2.6)
		var pieces: int = rng.randi_range(3, 5) if mountain else rng.randi_range(2, 3)
		var turn: float = rng.randf_range(0.0, TAU)
		strew(groups, big[rng.randi() % big.size()], at, width, rng.randf_range(0.0, TAU))
		# the lower ones round it, overlapping its flank, spread round it (no two the same way: never a line)
		for k: int in range(1, pieces):
			var way: float = turn + TAU * float(k) / float(pieces) + rng.randf_range(-0.4, 0.4)
			var w: float = width * rng.randf_range(0.45, 0.75)
			var reach: float = width * 0.5 + w * rng.randf_range(0.05, 0.3)
			strew(groups, big[rng.randi() % big.size()], at + Vector3(cos(way), 0.0, sin(way)) * reach, w, rng.randf_range(0.0, TAU))
		# its stones at its foot
		thicket(groups, room, rng, at, width * 1.1, rng.randi_range(3, 6) if mountain else rng.randi_range(2, 4), stones, 0.4, true)
	# a boulder slope's side: its stones along it
	for side: int in slope_sides:
		for k: int in range(2):
			thicket(groups, room, rng, side_point(rng, side), 2.6, rng.randi_range(4, 6), boulders + stones, 0.55, true)
	# a few loose stones over the rest (scree-covered ground more)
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

## Where a room's groups of rock stand (dress_high_country()): `count` of `positions` (the clearance's candidates), the first by a
## boulder slope's side where the room has one (`slope_sides`), the next the candidate farthest from those taken (spread, and two
## points make no row).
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

## The outward normals of a room's sides 0..3 (west, north, east, south: Chamber.normals).
const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

## A point in the band by side `side` (SIDE_NORMALS), off its middle: where a boulder slope's stones lie.
static func side_point(rng: RandomNumberGenerator, side: int) -> Vector3:
	var normal: Vector3 = SIDE_NORMALS[posmod(side, 4)]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	return normal * rng.randf_range(5.2, 6.6) + tangent * rng.randf_range(-5.0, 5.0)

# Words of a room's name that make it the top of a single boulder or rock (planes_faces.py ON_TOP's, the bake's word-rock): its top
# is the rock itself, clean (FEAT.91; the user, 2026-10-25, at 101929 Top of a Huge Boulder: "remove ALL rocks from the top of the
# boulder").
# (the list: data/vocab/room_words.json, "terrain_dressing.CLEAN_TOP")

## Whether a room named `name` is the top of a single boulder or rock (CLEAN_TOP): no stone, crag, slab or border rock stands on it.
static func clean_top(name: String) -> bool:
	return WordLists.rx("terrain_dressing.CLEAN_TOP").search(name) != null

## Whether room `id`'s words' rock is a single boulder or rock: the room is its top (clean_top()), or a way leads from it to the top
## (101918 Sharply Rising Plain climbs up to 101929 Top of a Huge Boulder: "A brutal-looking, jagged boulder tops this location" is
## that rock, drawn by the top's own land, not a second boulder at its foot). Its words' rocks (props, features) are not drawn.
static func words_rock_is_a_top(catalogue: MapCatalogue, id: String) -> bool:
	if clean_top(str(catalogue.rooms.get(id, {}).get("name", ""))):
		return true
	for direction: String in catalogue.exits_of(id):
		for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
			if clean_top(str(catalogue.rooms.get(target, {}).get("name", ""))):
				return true
	return false

## Takes every rock piece (NatureKit.is_rock()) out of `groups`; how many pieces were left.
static func drop_rocks(groups: Dictionary[String, Array]) -> int:
	for kind: String in groups.keys():
		if NatureKit.is_rock(kind):
			groups.erase(kind)
	return count_pieces(groups)

## How many pieces `groups` holds.
static func count_pieces(groups: Dictionary[String, Array]) -> int:
	var n: int = 0
	for kind: String in groups:
		n += (groups[kind] as Array).size()
	return n

## A point in the band along the room's edge, along a side or in a corner: where undergrowth gathers, out of everyone's way
## (add() keeps it off the active area and the ways).
static func edge_point(rng: RandomNumberGenerator, room: Node3D = null) -> Vector3:
	var open: Array = room.get_meta(BORDER_OPEN, []) if room != null else []
	var point: Vector3 = Vector3.ZERO
	# By a closed side where the room has one (FEAT.67): a draw by an open side's gap is drawn again, up to three times.
	for draw: int in range(3):
		var along: float = rng.randf_range(3.4, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var out: float = rng.randf_range(4.6, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		point = Vector3(along, 0.0, out) if rng.randf() < 0.5 else Vector3(out, 0.0, along)
		if closed_lean(open, point) >= 0.8:
			break
	return point

## A patch of `count` plants from `kinds` gathered round `centre`, thickest and tallest in the
## middle and thinning out at the fringe, the way shrubs and ferns grow together rather than
## spaced like planted rows. The first kind is the commonest. `lying` strews the pieces by
## width, for stones.
static func thicket(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator,
		centre: Vector3, spread: float, count: int, kinds: Array, height: float, lying: bool = false) -> void:
	for i: int in range(count):
		var angle: float = rng.randf_range(0.0, TAU)
		var reach: float = spread * sqrt(rng.randf())
		var point := centre + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
		# Inside the room: a patch by the edge would otherwise spill into the next one.
		if absf(point.x) > 7.6 or absf(point.z) > 7.6 or RoomExits.in_stairwell(room, point, 0.3):
			continue
		var kind: String = str(kinds[mini(int(pow(rng.randf(), 1.7) * kinds.size()), kinds.size() - 1)])
		var size: float = height * rng.randf_range(0.7, 1.3) * (1.0 - 0.4 * reach / maxf(spread, 0.01))
		if lying:
			strew(groups, kind, point, size * 2.0, rng.randf_range(0.0, TAU))
		else:
			plant(groups, kind, point, size, rng.randf_range(0.0, TAU))

## `count` pieces from `kinds` dropped anywhere the placing rule allows (fits()).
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

## Stands scattered pieces on shaped ground: each lifted to the ground under it, and sunk a
## little on a slope so that its uphill side does not float. Stone sinks further, because rock
## breaks through turf rather than resting on it. `edge` is the room's land_edge (GroundHeight.room_ground_at()): near
## the land the ground eases down to it. `ground_scale` is how much smaller the room is drawn than its ground, a mild
## miniature's (ReliefScale): its pieces stand where the ground under them is, at the land's scale.
## `land`, where given (Placement.view_ground() of a room the land holds), is the ground instead: GroundHeight.at() under each piece, so
## scatter in a room of the land stands on the land and not on the room's flat relief (review 2026-10-18 point 7, rocks levitating).
static func settle_on_ground(placements: Array, relief: PackedFloat32Array, kind: String,
		edge: PackedFloat32Array = PackedFloat32Array(), ground_scale: float = 1.0, land: Callable = Callable()) -> void:
	var stone: bool = NatureKit.is_rock(kind)
	for i: int in range(placements.size()):
		var pose: Transform3D = placements[i]
		var at := Vector2(pose.origin.x, pose.origin.z)
		var reach: float = maxf(NatureKit.radius_of(kind) * pose.basis.get_scale().x, 0.2) if NatureKit.has(kind) else 0.5
		var ground: float = float(land.call(Vector3(at.x, 0.0, at.y))) if land.is_valid() \
			else GroundHeight.room_ground_at(relief, edge, at * ground_scale)
		var lowest: float = ground
		# Every piece reads its whole footprint (RoomBorders.footprint(), the rock runs' rule, to its box's corners): on four points a stone
		# of 15258 hung 0.97 over 15248's west drop (the trial landing of 2026-10-26), a tuft of 15164's grass 0.42 over its south drop (release h).
		for point: Vector3 in RoomBorders.footprint(Vector3(at.x, 0.0, at.y), reach):
			lowest = minf(lowest, float(land.call(point)) if land.is_valid()
				else GroundHeight.room_ground_at(relief, edge, Vector2(point.x, point.z) * ground_scale))
		var sink: float = (ground - lowest) + (NatureKit.height_of(kind) * pose.basis.get_scale().y * 0.25 if stone else 0.0)
		# SLOPE (Placement): on the ground, let down by the slope under its reach, a stone a little further.
		placements[i] = Placement.lay_pose(pose, ground, pose.origin.y - sink)

## A copy of a multi-coloured pack mesh with each of its surfaces drawn through the room's
## palette, for a batch: a MultiMesh has no per-surface overrides, and one material over a
## whole Nature Kit tree painted its trunk the colour of its leaves. Shared between rooms that
## ask for the same palette, as the materials are.
static var _toned: Dictionary[String, Mesh] = {}
static func toned_mesh(room: MapRoomView, mesh: Mesh) -> Mesh:
	var key: String = "%d|%s|%.3f" % [mesh.get_instance_id(), room.kit_tint.to_html(), room.kit_saturation]
	if _toned.has(key):
		return _toned[key]
	var copy: Mesh = GpuReadback.copy(mesh)
	for surface: int in range(copy.get_surface_count()):
		copy.surface_set_material(surface, room.kit_surface_material(mesh, surface))
	_toned[key] = copy
	return copy

## True when an object of this footprint at this point may stand: off the room's active area and its ways (`area`,
## ActiveArea.allows(): a piece no taller than ActiveArea.LOW, `height`, may stand on them, thinned) and off `roads` (a
## room's MapTerrain.road_record(): build_details() hands the roads of the room it dresses; MapTerrain.fits_road()). A tree
## by its `trunk`, where given: its crown may reach over the area's rim and a way's verge (ActiveArea.keeps_clear_tree()), as
## it does over a woodland track. A function of its arguments alone, so any thread may ask it.
static func fits(area: ActiveArea, point: Vector3, radius: float, trunk: float = -1.0, roads: Dictionary = NO_ROADS,
		height: float = INF) -> bool:
	var clear: bool = area.keeps_clear_tree(point, radius, trunk) if trunk >= 0.0 else area.allows(point, radius, height)
	return clear and (roads.is_empty() or MapTerrain.clear_of_roads(roads, point, radius if trunk < 0.0 else trunk, trunk >= 0.0))

## Places one instance, or nothing where it may not stand (fits(); a tree by its trunk, TRUNK_SHARE of its crown). `area`:
## the room's active area, the room being dressed's by default (the distance dial's far ranks give its core, DialRanks).
##
## `footprint` is how far the finished object actually reaches sideways. For the built-in
## shapes that follows from the scale; for a kit piece it depends on the mesh, so the caller
## passes it. Negative means "work it out from the scale".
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

## A marsh's reed beds (FEAT.91 package 12, ADVICE-DRAWING.md 2.6: "a reed bed 3-5 deep ... dense clumps of 15-40", reeds the
## cheapest piece): REED_BEDS.x to .y beds in the room's quarters, off its active area (clear of a stairwell), each REED_CLUMP.x to .y
## reeds within REED_BED_RADIUS of its middle, denser towards it; drawn with the room's other reeds as one batch. `marsh` (0.5-1,
## GroundEdges.marshiness()) sets how many beds. At most REED_MOST reeds a room.
const REED_BEDS := Vector2i(2, 4)
const REED_CLUMP := Vector2i(15, 32)
const REED_BED_RADIUS: float = 2.6
const REED_MOST: int = 120
## A bed's reeds stand about chest high (a figure is 3.9), not the knee-high single reeds of a stream.
const REED_BED_TALL: float = 1.6
const REED_STALK: float = 0.05

static func reed_beds(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, marsh: float) -> void:
	var beds: int = int(round(lerpf(float(REED_BEDS.x), float(REED_BEDS.y), clampf((marsh - 0.5) * 2.0, 0.0, 1.0))))
	var laid: int = 0
	for bed: int in range(beds):
		# in a quarter of the room, its middle off the active area's disc (add() keeps each reed off the area and the ways), so the
		# bed stands whole; a quarter by the bed's turn round the room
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
			# (a bed's reeds stand close together: their footprint a stalk's, REED_STALK, not the kit reed's whole tuft)
			var before: int = (groups.get("reed", []) as Array).size()
			add(groups, "reed", point, Vector3.ONE * NatureKit.scale_for("reed", REED_BED_TALL * rng.randf_range(0.7, 1.3)),
				rng.randf_range(0, TAU), REED_STALK)
			if (groups.get("reed", []) as Array).size() > before:
				laid += 1

## Places a kit piece standing `height` units tall, if it fits.
##
## Right for anything taller than it is wide -- a tree, a pillar. For a piece that is wide
## and flat, sizing by height inflates the footprint enormously, so use strew() instead.
static func plant(groups: Dictionary[String, Array], piece: String, point: Vector3,
		height: float, yaw: float) -> void:
	var scale: float = NatureKit.scale_for(piece, height)
	add(groups, piece, point, Vector3.ONE * scale, yaw, NatureKit.radius_of(piece) * scale)

## Places a rock mass `width` across and `height` tall, if it fits.
##
## The rock pieces are wide and flat, so scaling one uniformly gives a boulder however
## large it is asked for. A mountain needs rock that stands up, which means stretching the
## piece vertically rather than simply making it bigger.
static func crag(groups: Dictionary[String, Array], piece: String, point: Vector3,
		width: float, height: float, yaw: float) -> void:
	var radius: float = NatureKit.radius_of(piece)
	var spread: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	var rise: float = height / maxf(NatureKit.height_of(piece), 0.001)
	add(groups, piece, point, Vector3(spread, rise, spread), yaw, width * 0.5)

## Places a kit piece `width` units across, if it fits. Right for rocks and rubble, which
## are wider than they are tall.
static func strew(groups: Dictionary[String, Array], piece: String, point: Vector3,
		width: float, yaw: float) -> void:
	var radius: float = NatureKit.radius_of(piece)
	var scale: float = (width * 0.5) / radius if radius > 0.0 else 1.0
	add(groups, piece, point, Vector3.ONE * scale, yaw, width * 0.5)

## Raises the ground itself, without the clearance rule.
##
## `span` is the width and `rise` the height, scaled independently, because these pieces
## are far wider than they are tall and one uniform factor would give one or the other.
##
## Relief is not scenery: a low wide swell is still floor, and someone can stand and fight
## on it. Applying the rule meant to keep tree crowns out of the middle of the room would
## reject every mound wide enough to read as a hill, which is why hills stayed flat.
static func raise_ground(groups: Dictionary[String, Array], piece: String, point: Vector3,
		span: float, rise: float, yaw: float) -> void:
	if not groups.has(piece): groups[piece] = []
	# The piece's own width is its footprint, so span is divided by it to reach a real width.
	var width: float = span / maxf(NatureKit.radius_of(piece) * 2.0, 0.001)
	groups[piece].append(Transform3D(
		Basis(Vector3.UP, yaw).scaled(Vector3(width, rise / NatureKit.height_of(piece), width)), point))

static func mesh_for(kind: String) -> Mesh:
	if shared_meshes.has(kind): return shared_meshes[kind]
	if kind == "tree_dead":
		return dead_tree_mesh()
	# Every kind the scatter places is a semantic name from the pack. The sphere below is
	# the fallback for a checkout without the assets, and for anything a future terrain adds
	# before it has a piece of its own.
	if NatureKit.has(kind):
		var supplied: Mesh = NatureKit.mesh(kind)
		if supplied != null:
			shared_meshes[kind] = supplied
			return supplied
	var sphere := ShapeLibrary.make_sphere(1.0, 1.5, 7, 3)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("787a70")
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	sphere.material = material
	shared_meshes[kind] = sphere
	return sphere
