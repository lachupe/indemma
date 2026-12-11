class_name TerrainDressing
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

}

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
					placed.assign(DressingPlan.settle(placed, relief, "pillar", room.ground_facts.land_edge,
						room.ground_facts.relief_scale))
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
			placed.assign(DressingPlan.settle(placed, relief, "pillar", room.ground_facts.land_edge,
				room.ground_facts.relief_scale, LandPoints.each_point(CaveRoomField.ground_of(room))))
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
		scatter.assign(DressingPlan.settle(scatter, relief, "rubble", room.ground_facts.land_edge,
				room.ground_facts.relief_scale))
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

static func ground_material(room: MapRoomView, mesh: Mesh, tint: Color) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
		tint.lerp(Color.WHITE, 0.35), room.kit_saturation)

static func build_details(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> void:
	var job: DressingJob = dressing_job(room, catalogue, patch, overlay)
	if not RoomPlans.plan(room, job):
		FrameBudget.begin(&"dress.lay")
		job.lay(room, 0)
		FrameBudget.end(&"dress.lay")

static func dressing_job(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> DressingJob:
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
	var ground_tint := Color(str(patch.get("ground_color", RoomFloor.COLORS.get(terrain, "73796c"))))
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
	FrameBudget.begin(&"dress.features")
	var features: Dictionary[String, Array] = {}
	if overlay != null and FeatureDressing.wanted():
		if FeatureDressing.dress(features, room, catalogue, overlay) <= 0 \
				or words_rock_is_a_top(catalogue, room.id) and drop_rocks(features) <= 0:
			features = {}
	FrameBudget.end(&"dress.features")
	var job := DressingJob.new()
	job.facts = RoomDressingFacts.of(room, catalogue, dressing_roads(), dressing_area(), DialRanks.on_dial(room, catalogue))
	job.groups = groups
	job.features = features
	job.catalogue = catalogue
	job.patch = patch
	job.rng = rng
	job.tier = tier
	job.deep = deep
	job.wood = deep or tier != Canopy.NONE
	job.ground_tint = ground_tint
	_dressing_room = null; SideDressing.end()
	room.remove_meta(BORDER_OPEN)
	return job

const BORDER_OPEN: StringName = &"border_open"

static var _dressing_room: MapRoomView = null

static func dressing_roads() -> Dictionary: return _dressing_room.ground_facts.road_lines if _dressing_room != null else NO_ROADS
static func dressing_area() -> ActiveArea: return RoomArea.dressing_of(_dressing_room) if _dressing_room != null else RoomArea.plain()

static func dark_wood(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if not str(catalogue.field(id, "terrain", "")) in DEEP_TERRAINS or catalogue.layout.frame_of(id) != MapLayout.WORLD:
		return false
	if float(overlay.resolve(catalogue, id).get("canopy", 0.0)) <= 0.0 or BakedRooms.indoor(catalogue, id):
		return false
	return not (catalogue.layout.ground.raise_of(id) > ElevationRead.SAME \
		and str(catalogue.layout.elevation_record(id).get("kind", "")) == "tree")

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

static func hang_webs(room: MapRoomView, rng: RandomNumberGenerator, groups: Dictionary[String, Array], count: int, area: ActiveArea,
		roads: Dictionary) -> void:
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
		if not fits(area, middle, 0.4, -1.0, roads):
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
	var trunk: Vector2 = NatureMeshes.trunk_at(kind, lift / scale)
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

static func mesh_for(kind: String) -> Mesh:
	if shared_meshes.has(kind): return shared_meshes[kind]
	if kind == "tree_dead":
		return dead_tree_mesh()
	if NatureKit.has(kind):
		var supplied: Mesh = NatureMeshes.mesh(kind)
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
