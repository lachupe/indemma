class_name TerrainDressing
extends RefCounted
const LapSpy_terrain_dressing = preload("res://tools/lap_spy.gd")

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

static var shared_meshes: Dictionary[String, Mesh] = {}

static func build_cave_details(room: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:9")
	var rng := RandomNumberGenerator.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:10")
	rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":cave-v1").hash()
	LapSpy_terrain_dressing.lap("terrain_dressing:11")
	var pillars: Mesh = CaveKit.mesh("pillar", room.masonry, room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
	LapSpy_terrain_dressing.lap("terrain_dressing:12")
	var rubble: Mesh = CaveKit.mesh("rubble", room.masonry, room.wall_kit)

	LapSpy_terrain_dressing.lap("terrain_dressing:14")
	var relief: PackedFloat32Array = room.ground_facts.relief
	LapSpy_terrain_dressing.lap("terrain_dressing:15")
	if pillars != null:
		LapSpy_terrain_dressing.lap("terrain_dressing:16")
		var placed: Array[Transform3D] = []
		LapSpy_terrain_dressing.lap("terrain_dressing:17")
		if room.hewn:
			LapSpy_terrain_dressing.lap("terrain_dressing:18")
			placed = []
		elif room.masonry == "worked":
			LapSpy_terrain_dressing.lap("terrain_dressing:20")
			placed = colonnade(room, catalogue)
			LapSpy_terrain_dressing.lap("terrain_dressing:21")
			var parts: Array[Mesh] = CaveKit.pillar_parts(room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
			LapSpy_terrain_dressing.lap("terrain_dressing:22")
			var tops: PackedFloat32Array = []
			LapSpy_terrain_dressing.lap("terrain_dressing:23")
			for index: int in range(placed.size()):
				LapSpy_terrain_dressing.lap("terrain_dressing:24")
				var top: float = pillars.get_aabb().end.y
				LapSpy_terrain_dressing.lap("terrain_dressing:25")
				if room._overlay != null and room.sky != BakedRooms.OPEN:
					LapSpy_terrain_dressing.lap("terrain_dressing:26")
					var over: float = RoomCeiling.height_over(room, catalogue, room._overlay, placed[index].origin) + 0.15
					LapSpy_terrain_dressing.lap("terrain_dressing:27")
					if over > 1.5:
						LapSpy_terrain_dressing.lap("terrain_dressing:28")
						top = over
				LapSpy_terrain_dressing.lap("terrain_dressing:29")
				tops.append(top)
				LapSpy_terrain_dressing.lap("terrain_dressing:30")
				if parts.is_empty() and pillars.get_aabb().end.y > 0.0:
					LapSpy_terrain_dressing.lap("terrain_dressing:31")
					placed[index] = Transform3D(placed[index].basis.scaled(Vector3(1.0, top / pillars.get_aabb().end.y, 1.0)),
						placed[index].origin)
			LapSpy_terrain_dressing.lap("terrain_dressing:33")
			if not parts.is_empty() and not placed.is_empty():
				LapSpy_terrain_dressing.lap("terrain_dressing:34")
				if not relief.is_empty():
					LapSpy_terrain_dressing.lap("terrain_dressing:35")
					placed.assign(DressingPlan.settle(placed, relief, "pillar", room.ground_facts.land_edge,
						room.ground_facts.relief_scale))
				LapSpy_terrain_dressing.lap("terrain_dressing:37")
				var by_part: Dictionary = {}
				LapSpy_terrain_dressing.lap("terrain_dressing:38")
				for index: int in range(placed.size()):
					LapSpy_terrain_dressing.lap("terrain_dressing:39")
					for piece: Array in CaveKit.pillar_stack(parts, tops[index]):
						LapSpy_terrain_dressing.lap("terrain_dressing:40")
						if not by_part.has(piece[0]):
							LapSpy_terrain_dressing.lap("terrain_dressing:41")
							by_part[piece[0]] = [] as Array[Transform3D]
						LapSpy_terrain_dressing.lap("terrain_dressing:42")
						(by_part[piece[0]] as Array[Transform3D]).append(Transform3D(placed[index].basis.scaled(Vector3(1.0, float(piece[2]), 1.0)),
							placed[index].origin + Vector3.UP * float(piece[1])))
				LapSpy_terrain_dressing.lap("terrain_dressing:44")
				for part: int in range(3):
					LapSpy_terrain_dressing.lap("terrain_dressing:45")
					if by_part.has(parts[part]):
						LapSpy_terrain_dressing.lap("terrain_dressing:46")
						batch(room, PILLAR_BATCHES[part], parts[part], by_part[parts[part]])
				LapSpy_terrain_dressing.lap("terrain_dressing:47")
				placed = []
		elif smooth_floor(catalogue, room.id):
			LapSpy_terrain_dressing.lap("terrain_dressing:49")
			placed = []
		else:
			LapSpy_terrain_dressing.lap("terrain_dressing:51")
			placed = [] as Array[Transform3D] if CaveRoomField.of(room) != null else stalagmites(rng, RoomArea.dressing_of(room))
		LapSpy_terrain_dressing.lap("terrain_dressing:52")
		if not relief.is_empty() or room.has_meta(CaveRoomField.META):
			LapSpy_terrain_dressing.lap("terrain_dressing:53")
			placed.assign(DressingPlan.settle(placed, relief, "pillar", room.ground_facts.land_edge,
				room.ground_facts.relief_scale, LandPoints.each_point(CaveRoomField.ground_of(room))))
		LapSpy_terrain_dressing.lap("terrain_dressing:55")
		batch(room, "CavePillars", CaveFormations.or_pillar(pillars, room), placed)

	LapSpy_terrain_dressing.lap("terrain_dressing:57")
	if rubble == null or room.has_meta(CaveRoomField.META):
		LapSpy_terrain_dressing.lap("terrain_dressing:58")
		return
	LapSpy_terrain_dressing.lap("terrain_dressing:59")
	var scatter: Array[Transform3D] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:60")
	for i: int in range(3):
		LapSpy_terrain_dressing.lap("terrain_dressing:61")
		var point := Vector3(rng.randf_range(-6.0, 6.0), 0.03, rng.randf_range(-6.0, 6.0))
		LapSpy_terrain_dressing.lap("terrain_dressing:62")
		if not TerrainPlacing.fits(RoomArea.dressing_of(room), point, 1.0):
			LapSpy_terrain_dressing.lap("terrain_dressing:63")
			continue
		LapSpy_terrain_dressing.lap("terrain_dressing:64")
		scatter.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(0.5, 1.0, 0.5)), point))
	LapSpy_terrain_dressing.lap("terrain_dressing:66")
	if not relief.is_empty():
		LapSpy_terrain_dressing.lap("terrain_dressing:67")
		scatter.assign(DressingPlan.settle(scatter, relief, "rubble", room.ground_facts.land_edge,
				room.ground_facts.relief_scale))
	LapSpy_terrain_dressing.lap("terrain_dressing:69")
	batch(room, "CaveFloor", rubble, scatter)

static func colonnade(room: MapRoomView, catalogue: MapCatalogue) -> Array[Transform3D]:
	LapSpy_terrain_dressing.lap("terrain_dressing:72")
	var ways: int = 0
	LapSpy_terrain_dressing.lap("terrain_dressing:73")
	for direction: String in Grid.SIDES:
		LapSpy_terrain_dressing.lap("terrain_dressing:74")
		if BakedRooms.visible(catalogue, room.id, direction):
			LapSpy_terrain_dressing.lap("terrain_dressing:75")
			ways += 1
	LapSpy_terrain_dressing.lap("terrain_dressing:76")
	var placed: Array[Transform3D] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:77")
	if ways < 3:
		LapSpy_terrain_dressing.lap("terrain_dressing:78")
		return placed
	LapSpy_terrain_dressing.lap("terrain_dressing:79")
	const OFFSET: float = 4.6
	LapSpy_terrain_dressing.lap("terrain_dressing:80")
	for x: float in [-OFFSET, OFFSET]:
		LapSpy_terrain_dressing.lap("terrain_dressing:81")
		for z: float in [-OFFSET, OFFSET]:
			LapSpy_terrain_dressing.lap("terrain_dressing:82")
			placed.append(Transform3D(Basis().scaled(Vector3(0.85, 1.0, 0.85)), Vector3(x, 0.0, z)))
	LapSpy_terrain_dressing.lap("terrain_dressing:83")
	return placed

static func smooth_floor(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_terrain_dressing.lap("terrain_dressing:86")
	return catalogue != null and catalogue.room_table.has(id) and WordLists.rx("terrain_dressing.SMOOTH_FLOOR").search(RoomWords.joined(catalogue, id)) != null

static func stalagmites(rng: RandomNumberGenerator, area: ActiveArea) -> Array[Transform3D]:
	LapSpy_terrain_dressing.lap("terrain_dressing:89")
	var placed: Array[Transform3D] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:90")
	for i: int in range(20):
		LapSpy_terrain_dressing.lap("terrain_dressing:91")
		var point := Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0))
		LapSpy_terrain_dressing.lap("terrain_dressing:92")
		var size: float = rng.randf_range(0.45, 0.95)
		LapSpy_terrain_dressing.lap("terrain_dressing:93")
		if not TerrainPlacing.fits(area, point, 1.3 * size):
			LapSpy_terrain_dressing.lap("terrain_dressing:94")
			continue
		LapSpy_terrain_dressing.lap("terrain_dressing:95")
		placed.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, rng.randf_range(0.5, 1.0), size)),
			point))
		LapSpy_terrain_dressing.lap("terrain_dressing:98")
		if placed.size() >= 3:
			LapSpy_terrain_dressing.lap("terrain_dressing:99")
			break
	LapSpy_terrain_dressing.lap("terrain_dressing:100")
	return placed

const PILLAR_BATCHES: Array[String] = ["CavePillarFeet", "CavePillars", "CavePillarHeads"]

static func batch(room: MapRoomView, label: String, mesh: Mesh, placements: Array[Transform3D]) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:105")
	if placements.is_empty():
		LapSpy_terrain_dressing.lap("terrain_dressing:106")
		return
	LapSpy_terrain_dressing.lap("terrain_dressing:107")
	var material: ShaderMaterial = Palette.loose(room.kit_material(mesh))
	LapSpy_terrain_dressing.lap("terrain_dressing:108")
	var instances := MultiMesh.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:109")
	instances.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_terrain_dressing.lap("terrain_dressing:110")
	instances.mesh = mesh
	LapSpy_terrain_dressing.lap("terrain_dressing:111")
	instances.instance_count = placements.size()
	LapSpy_terrain_dressing.lap("terrain_dressing:112")
	for i: int in range(placements.size()):
		LapSpy_terrain_dressing.lap("terrain_dressing:113")
		instances.set_instance_transform(i, placements[i])
	LapSpy_terrain_dressing.lap("terrain_dressing:114")
	var node: MultiMeshInstance3D = DrawReach.batch(instances, FarLevels.bias_of(placements))
	LapSpy_terrain_dressing.lap("terrain_dressing:115")
	node.name = label
	LapSpy_terrain_dressing.lap("terrain_dressing:116")
	node.material_override = material
	LapSpy_terrain_dressing.lap("terrain_dressing:117")
	node.set_meta("decorative", true)
	LapSpy_terrain_dressing.lap("terrain_dressing:118")
	BatchPoses.keep(node, placements)
	LapSpy_terrain_dressing.lap("terrain_dressing:119")
	room.add_child(node)

static func ground_material(tone: RoomTone, mesh: Mesh, tint: Color) -> ShaderMaterial:
	LapSpy_terrain_dressing.lap("terrain_dressing:122")
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
		tint.lerp(Color.WHITE, 0.35), tone.saturation)

static func build_details(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:126")
	var job: DressingJob = dressing_job(room, catalogue, patch, overlay)
	LapSpy_terrain_dressing.lap("terrain_dressing:127")
	if not RoomPlans.plan(room, job):
		LapSpy_terrain_dressing.lap("terrain_dressing:128")
		FrameBudget.begin(&"dress.lay")
		LapSpy_terrain_dressing.lap("terrain_dressing:129")
		job.lay(room, 0)
		LapSpy_terrain_dressing.lap("terrain_dressing:130")
		FrameBudget.end(&"dress.lay")

static func dressing_job(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> DressingJob:
	LapSpy_terrain_dressing.lap("terrain_dressing:133")
	FrameBudget.begin(&"dress.gather")
	LapSpy_terrain_dressing.lap("terrain_dressing:134")
	var job := DressingJob.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:135")
	var build: Dictionary = GraphicsSettings.room_build()
	LapSpy_terrain_dressing.lap("terrain_dressing:136")
	var kit_light: bool = str(build["trees"]) == "light"
	LapSpy_terrain_dressing.lap("terrain_dressing:137")
	var fill: RoomFill = RoomFill.of(catalogue)
	LapSpy_terrain_dressing.lap("terrain_dressing:138")
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_terrain_dressing.lap("terrain_dressing:139")
	job.key = RoomFill.dressing_key(catalogue)
	LapSpy_terrain_dressing.lap("terrain_dressing:140")
	job.row = RoomTiles.dressing_row(catalogue, room.id, str(job.key[0]), overlay, knowledge)
	LapSpy_terrain_dressing.lap("terrain_dressing:141")
	if job.row >= 0 and fill.dressing_ready(job.row, job.key):
		LapSpy_terrain_dressing.lap("terrain_dressing:142")
		job.site = DressingSite.laid_of(catalogue, room.id, patch, kit_light)
		LapSpy_terrain_dressing.lap("terrain_dressing:143")
		var vertical: Array[String] = []
		LapSpy_terrain_dressing.lap("terrain_dressing:144")
		job.site.roads = room.ground_facts.road_lines
		LapSpy_terrain_dressing.lap("terrain_dressing:145")
		job.site.play_area = DressingSite.play_area_of(catalogue, room.id, PlayZone.of(catalogue, room.id),
			DressingSite.anchors_of(catalogue, overlay, room.id, vertical), job.site.roads, job.site.terrain)
		LapSpy_terrain_dressing.lap("terrain_dressing:147")
		job.site.area = job.site.play_area.laid()
		LapSpy_terrain_dressing.lap("terrain_dressing:148")
		RoomArea.keep(room, job.site.play_area)
	else:
		LapSpy_terrain_dressing.lap("terrain_dressing:150")
		job.site = DressingSite.of(catalogue, overlay, room.id, room.ground_facts, kit_light)
		LapSpy_terrain_dressing.lap("terrain_dressing:151")
		RoomArea.keep(room, job.site.play_area)
	LapSpy_terrain_dressing.lap("terrain_dressing:152")
	fill.note_dressing(job.row >= 0)
	LapSpy_terrain_dressing.lap("terrain_dressing:153")
	job.catalogue = catalogue
	LapSpy_terrain_dressing.lap("terrain_dressing:154")
	job.overlay = overlay
	LapSpy_terrain_dressing.lap("terrain_dressing:155")
	job.patch = patch
	LapSpy_terrain_dressing.lap("terrain_dressing:156")
	job.features_on = overlay != null and bool(build["features"])
	LapSpy_terrain_dressing.lap("terrain_dressing:157")
	job.ground_tint = Color(str(patch.get("ground_color", Vocab.ground_colour(room.terrain))))
	LapSpy_terrain_dressing.lap("terrain_dressing:158")
	FrameBudget.end(&"dress.gather")
	LapSpy_terrain_dressing.lap("terrain_dressing:159")
	return job

static func dark_wood(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_terrain_dressing.lap("terrain_dressing:162")
	if not str(catalogue.field(id, "terrain", "")) in TerrainPlacing.DEEP_TERRAINS or catalogue.layout.frame_of(id) != MapLayout.WORLD:
		LapSpy_terrain_dressing.lap("terrain_dressing:163")
		return false
	LapSpy_terrain_dressing.lap("terrain_dressing:164")
	if float(overlay.resolve(catalogue, id).get("canopy", 0.0)) <= 0.0 or BakedRooms.indoor(catalogue, id):
		LapSpy_terrain_dressing.lap("terrain_dressing:165")
		return false
	LapSpy_terrain_dressing.lap("terrain_dressing:166")
	return not (catalogue.layout.ground.raise_of(id) > ElevationRead.SAME \
		and str(catalogue.layout.elevation_record(id).get("kind", "")) == "tree")

static var _dead_tree: ArrayMesh
static func dead_tree_mesh() -> ArrayMesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:171")
	if _dead_tree != null:
		LapSpy_terrain_dressing.lap("terrain_dressing:172")
		return _dead_tree
	LapSpy_terrain_dressing.lap("terrain_dressing:173")
	var surface := SurfaceTool.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:174")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_terrain_dressing.lap("terrain_dressing:175")
	limb(surface, Vector3.ZERO, Vector3(0.03, 1.0, 0.02), 0.045, 0.012)
	LapSpy_terrain_dressing.lap("terrain_dressing:176")
	var limbs: Array[Array] = [[0.42, 0.0, 0.26, 0.5], [0.55, 2.1, 0.22, 0.55], [0.68, 4.0, 0.2, 0.45],
		[0.8, 1.2, 0.16, 0.6], [0.9, 3.1, 0.12, 0.5]]
	LapSpy_terrain_dressing.lap("terrain_dressing:178")
	for entry: Array in limbs:
		LapSpy_terrain_dressing.lap("terrain_dressing:179")
		var at := Vector3(0.03, 1.0, 0.02) * float(entry[0])
		LapSpy_terrain_dressing.lap("terrain_dressing:180")
		var turn: float = float(entry[1])
		LapSpy_terrain_dressing.lap("terrain_dressing:181")
		var reach: float = float(entry[2])
		LapSpy_terrain_dressing.lap("terrain_dressing:182")
		var tip: Vector3 = at + Vector3(cos(turn) * reach, reach * float(entry[3]) + 0.06, sin(turn) * reach)
		LapSpy_terrain_dressing.lap("terrain_dressing:183")
		limb(surface, at, tip, 0.016, 0.005)
		LapSpy_terrain_dressing.lap("terrain_dressing:184")
		var twig: Vector3 = tip + Vector3(cos(turn + 0.8) * reach * 0.45, reach * 0.35, sin(turn + 0.8) * reach * 0.45)
		LapSpy_terrain_dressing.lap("terrain_dressing:185")
		limb(surface, tip, twig, 0.006, 0.002)
	LapSpy_terrain_dressing.lap("terrain_dressing:186")
	surface.generate_normals()
	LapSpy_terrain_dressing.lap("terrain_dressing:187")
	_dead_tree = GpuReadback.commit(surface)
	LapSpy_terrain_dressing.lap("terrain_dressing:188")
	var bark := StandardMaterial3D.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:189")
	bark.resource_name = "woodBarkDark"
	LapSpy_terrain_dressing.lap("terrain_dressing:190")
	bark.albedo_color = Color("463d35")
	LapSpy_terrain_dressing.lap("terrain_dressing:191")
	_dead_tree.surface_set_material(0, bark)
	LapSpy_terrain_dressing.lap("terrain_dressing:192")
	return _dead_tree

static func limb(surface: SurfaceTool, from: Vector3, to: Vector3, wide: float, thin: float) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:195")
	var piece := ShapeLibrary.make_cylinder(wide, thin, from.distance_to(to), 6, 1)
	LapSpy_terrain_dressing.lap("terrain_dressing:196")
	piece.cap_top = false
	LapSpy_terrain_dressing.lap("terrain_dressing:197")
	var up: Vector3 = (to - from).normalized()
	LapSpy_terrain_dressing.lap("terrain_dressing:198")
	var turn := Basis(Quaternion(Vector3.UP, up)) if absf(up.dot(Vector3.UP)) < 0.9999 else Basis()
	LapSpy_terrain_dressing.lap("terrain_dressing:199")
	GpuReadback.append(surface, piece, 0, Transform3D(turn, (from + to) * 0.5))

static func close_canopy(room: MapRoomView, rng: RandomNumberGenerator, patch: Dictionary, catalogue: MapCatalogue, groups: Dictionary[String, Array]) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:202")
	var tall: Array = patch.get("tree_height", TreeHeights.pair("dark_wood"))
	LapSpy_terrain_dressing.lap("terrain_dressing:203")
	var placements: Array[Transform3D] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:204")
	var grounds := PackedFloat32Array()
	LapSpy_terrain_dressing.lap("terrain_dressing:205")
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(0.0, -5.2), Vector2(0.0, 5.2), Vector2(-5.2, 0.0), Vector2(5.2, 0.0)]
	LapSpy_terrain_dressing.lap("terrain_dressing:206")
	var ground: Callable = Placement.view_ground(room)
	LapSpy_terrain_dressing.lap("terrain_dressing:207")
	for spot: Vector2 in spots:
		LapSpy_terrain_dressing.lap("terrain_dressing:208")
		if rng.randf() < 0.15:
			LapSpy_terrain_dressing.lap("terrain_dressing:209")
			continue
		LapSpy_terrain_dressing.lap("terrain_dressing:210")
		var at := Vector3(spot.x + rng.randf_range(-1.2, 1.2), 0.0, spot.y + rng.randf_range(-1.2, 1.2))
		LapSpy_terrain_dressing.lap("terrain_dressing:211")
		var reach: float = rng.randf_range(2.6, 3.6)
		LapSpy_terrain_dressing.lap("terrain_dressing:212")
		var high: float = lerpf(float(tall[0]), float(tall[1]), rng.randf()) * rng.randf_range(0.68, 0.82)
		LapSpy_terrain_dressing.lap("terrain_dressing:213")
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(reach, reach * rng.randf_range(0.35, 0.5), reach * rng.randf_range(0.8, 1.1)))
		LapSpy_terrain_dressing.lap("terrain_dressing:214")
		grounds.append(float(ground.call(at)))
		LapSpy_terrain_dressing.lap("terrain_dressing:215")
		placements.append(Transform3D(basis, at + Vector3.UP * (grounds[-1] + high)))
	LapSpy_terrain_dressing.lap("terrain_dressing:216")
	if not placements.is_empty():
		LapSpy_terrain_dressing.lap("terrain_dressing:217")
		WoodCrowns.hang(room, catalogue, placements, grounds, rng, true, groups)

static var _crown: ArrayMesh
static func crown_mesh() -> ArrayMesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:221")
	if _crown != null:
		LapSpy_terrain_dressing.lap("terrain_dressing:222")
		return _crown
	LapSpy_terrain_dressing.lap("terrain_dressing:223")
	var ball := ShapeLibrary.make_sphere(1.0, 2.0, 9, 5)
	LapSpy_terrain_dressing.lap("terrain_dressing:224")
	var arrays: Array = GpuReadback.arrays(ball, 0)
	LapSpy_terrain_dressing.lap("terrain_dressing:225")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_terrain_dressing.lap("terrain_dressing:226")
	for i: int in range(points.size()):
		LapSpy_terrain_dressing.lap("terrain_dressing:227")
		var p: Vector3 = points[i]
		LapSpy_terrain_dressing.lap("terrain_dressing:228")
		var push: float = 0.82 + 0.3 * absf(sin(p.x * 5.1 + p.y * 3.7) * cos(p.z * 4.3 - p.y * 2.9))
		LapSpy_terrain_dressing.lap("terrain_dressing:229")
		points[i] = p * push
	LapSpy_terrain_dressing.lap("terrain_dressing:230")
	arrays[Mesh.ARRAY_VERTEX] = points
	LapSpy_terrain_dressing.lap("terrain_dressing:231")
	arrays[Mesh.ARRAY_NORMAL] = null
	LapSpy_terrain_dressing.lap("terrain_dressing:232")
	arrays[Mesh.ARRAY_TANGENT] = null
	LapSpy_terrain_dressing.lap("terrain_dressing:233")
	var surface := SurfaceTool.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:234")
	surface.create_from_arrays(arrays)
	LapSpy_terrain_dressing.lap("terrain_dressing:235")
	surface.generate_normals()
	LapSpy_terrain_dressing.lap("terrain_dressing:236")
	_crown = GpuReadback.commit(surface)
	LapSpy_terrain_dressing.lap("terrain_dressing:237")
	var leaves := StandardMaterial3D.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:238")
	leaves.resource_name = "leafsDark"
	LapSpy_terrain_dressing.lap("terrain_dressing:239")
	leaves.albedo_color = Color("3b463b")
	LapSpy_terrain_dressing.lap("terrain_dressing:240")
	_crown.surface_set_material(0, leaves)
	LapSpy_terrain_dressing.lap("terrain_dressing:241")
	return _crown

static func hang_webs(room: MapRoomView, rng: RandomNumberGenerator, groups: Dictionary[String, Array], count: int, area: ActiveArea,
		roads: Dictionary) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:245")
	if count <= 0:
		LapSpy_terrain_dressing.lap("terrain_dressing:246")
		return
	LapSpy_terrain_dressing.lap("terrain_dressing:247")
	var trunks: Array[Vector3] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:248")
	var poses: Array[Transform3D] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:249")
	var kinds: Array[String] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:250")
	for kind: String in groups:
		LapSpy_terrain_dressing.lap("terrain_dressing:251")
		if (kind.begins_with("tree_") and kind != "tree_crown") or NatureKit.is_kit_tree(kind):
			LapSpy_terrain_dressing.lap("terrain_dressing:252")
			for pose: Transform3D in groups[kind]:
				LapSpy_terrain_dressing.lap("terrain_dressing:253")
				trunks.append(pose.origin)
				LapSpy_terrain_dressing.lap("terrain_dressing:254")
				poses.append(pose)
				LapSpy_terrain_dressing.lap("terrain_dressing:255")
				kinds.append(kind)
	LapSpy_terrain_dressing.lap("terrain_dressing:256")
	var placements: Array[Transform3D] = []
	LapSpy_terrain_dressing.lap("terrain_dressing:257")
	var tries: int = 0
	LapSpy_terrain_dressing.lap("terrain_dressing:258")
	var ground: Callable = Placement.view_ground(room)
	LapSpy_terrain_dressing.lap("terrain_dressing:259")
	while placements.size() < count and tries < 40 and trunks.size() > 1:
		LapSpy_terrain_dressing.lap("terrain_dressing:260")
		tries += 1
		LapSpy_terrain_dressing.lap("terrain_dressing:261")
		var first: int = rng.randi() % trunks.size()
		LapSpy_terrain_dressing.lap("terrain_dressing:262")
		var second: int = rng.randi() % trunks.size()
		LapSpy_terrain_dressing.lap("terrain_dressing:263")
		var lift: float = rng.randf_range(0.8, 3.2)
		LapSpy_terrain_dressing.lap("terrain_dressing:264")
		var tilt: float = rng.randf_range(-0.3, 0.3)
		LapSpy_terrain_dressing.lap("terrain_dressing:265")
		var a: Vector3 = trunk_point(poses[first], kinds[first], lift)
		LapSpy_terrain_dressing.lap("terrain_dressing:266")
		var b: Vector3 = trunk_point(poses[second], kinds[second], lift)
		LapSpy_terrain_dressing.lap("terrain_dressing:267")
		var gap: float = Vector2(a.x - b.x, a.z - b.z).length()
		LapSpy_terrain_dressing.lap("terrain_dressing:268")
		if first == second or gap < 1.4 or gap > 3.6:
			LapSpy_terrain_dressing.lap("terrain_dressing:269")
			continue
		LapSpy_terrain_dressing.lap("terrain_dressing:270")
		var middle: Vector3 = (a + b) * 0.5
		LapSpy_terrain_dressing.lap("terrain_dressing:271")
		if not TerrainPlacing.fits(area, middle, 0.4, -1.0, roads):
			LapSpy_terrain_dressing.lap("terrain_dressing:272")
			continue
		LapSpy_terrain_dressing.lap("terrain_dressing:273")
		var across: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		LapSpy_terrain_dressing.lap("terrain_dressing:274")
		var basis := Basis(across, Vector3.UP, across.cross(Vector3.UP)).scaled(Vector3.ONE * gap * 0.5)
		LapSpy_terrain_dressing.lap("terrain_dressing:275")
		placements.append(Transform3D(basis.rotated(across.cross(Vector3.UP).normalized(), tilt),
			Vector3(middle.x, (a.y + b.y) * 0.5, middle.z)))
	LapSpy_terrain_dressing.lap("terrain_dressing:277")
	if placements.is_empty():
		LapSpy_terrain_dressing.lap("terrain_dressing:278")
		return
	LapSpy_terrain_dressing.lap("terrain_dressing:279")
	var instances := MultiMesh.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:280")
	instances.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_terrain_dressing.lap("terrain_dressing:281")
	instances.mesh = webs_mesh()
	LapSpy_terrain_dressing.lap("terrain_dressing:282")
	instances.instance_count = placements.size()
	LapSpy_terrain_dressing.lap("terrain_dressing:283")
	for i: int in range(placements.size()):
		LapSpy_terrain_dressing.lap("terrain_dressing:284")
		instances.set_instance_transform(i, placements[i])
	LapSpy_terrain_dressing.lap("terrain_dressing:285")
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, FarLevels.bias_of(placements))
	LapSpy_terrain_dressing.lap("terrain_dressing:286")
	batch.name = "Terrain_webs"
	LapSpy_terrain_dressing.lap("terrain_dressing:287")
	BatchPoses.keep(batch, placements)
	LapSpy_terrain_dressing.lap("terrain_dressing:288")
	DrawReach.none(batch)
	LapSpy_terrain_dressing.lap("terrain_dressing:289")
	batch.set_meta("decorative", true)
	LapSpy_terrain_dressing.lap("terrain_dressing:290")
	batch.add_to_group(SpiderComfort.GROUP)
	LapSpy_terrain_dressing.lap("terrain_dressing:291")
	room.add_child(batch)

static func trunk_point(pose: Transform3D, kind: String, lift: float) -> Vector3:
	LapSpy_terrain_dressing.lap("terrain_dressing:294")
	var scale: float = maxf(pose.basis.get_scale().y, 0.001)
	LapSpy_terrain_dressing.lap("terrain_dressing:295")
	var trunk: Vector2 = NatureMeshes.trunk_at(kind, lift / scale)
	LapSpy_terrain_dressing.lap("terrain_dressing:296")
	if trunk == Vector2.INF:
		LapSpy_terrain_dressing.lap("terrain_dressing:297")
		return pose.origin + Vector3.UP * lift
	LapSpy_terrain_dressing.lap("terrain_dressing:298")
	return pose * Vector3(trunk.x, lift / scale, trunk.y)

static func webs_mesh() -> ArrayMesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:301")
	return vine_mesh() if SpiderComfort.ladybirds else web_mesh()

static func vine_mesh() -> ArrayMesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:304")
	if _webs.has(&"vine"):
		LapSpy_terrain_dressing.lap("terrain_dressing:305")
		return _webs[&"vine"]
	LapSpy_terrain_dressing.lap("terrain_dressing:306")
	var surface := SurfaceTool.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:307")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_terrain_dressing.lap("terrain_dressing:308")
	for line: int in range(3):
		LapSpy_terrain_dressing.lap("terrain_dressing:309")
		var lift: float = 0.35 - line * 0.32
		LapSpy_terrain_dressing.lap("terrain_dressing:310")
		var sag: float = 0.22 + line * 0.08
		LapSpy_terrain_dressing.lap("terrain_dressing:311")
		var steps: int = 10
		LapSpy_terrain_dressing.lap("terrain_dressing:312")
		for i: int in range(steps):
			LapSpy_terrain_dressing.lap("terrain_dressing:313")
			var a: float = -1.0 + 2.0 * i / steps
			LapSpy_terrain_dressing.lap("terrain_dressing:314")
			var b: float = -1.0 + 2.0 * (i + 1) / steps
			LapSpy_terrain_dressing.lap("terrain_dressing:315")
			var from := Vector3(a, lift - sag * (1.0 - a * a), 0.0)
			LapSpy_terrain_dressing.lap("terrain_dressing:316")
			var to := Vector3(b, lift - sag * (1.0 - b * b), 0.0)
			LapSpy_terrain_dressing.lap("terrain_dressing:317")
			strand(surface, from, to, 0.03)
			LapSpy_terrain_dressing.lap("terrain_dressing:318")
			if (i + line) % 2 == 0:
				LapSpy_terrain_dressing.lap("terrain_dressing:319")
				var leaf: Vector3 = (from + to) * 0.5
				LapSpy_terrain_dressing.lap("terrain_dressing:320")
				strand(surface, leaf, leaf + Vector3(0.05, -0.11, 0.0), 0.07)
	LapSpy_terrain_dressing.lap("terrain_dressing:321")
	var vine: ArrayMesh = GpuReadback.made(surface)
	LapSpy_terrain_dressing.lap("terrain_dressing:322")
	vine.surface_set_material(0, MaterialLibrary.standard(SpiderComfort.VINE_COLOUR, 0.9, MaterialLibrary.CULL_OFF))
	LapSpy_terrain_dressing.lap("terrain_dressing:323")
	_webs[&"vine"] = vine
	LapSpy_terrain_dressing.lap("terrain_dressing:324")
	return vine

static var _webs: Dictionary[StringName, ArrayMesh] = {}
static func web_mesh() -> ArrayMesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:328")
	if _webs.has(&"web"):
		LapSpy_terrain_dressing.lap("terrain_dressing:329")
		return _webs[&"web"]
	LapSpy_terrain_dressing.lap("terrain_dressing:330")
	var surface := SurfaceTool.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:331")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_terrain_dressing.lap("terrain_dressing:332")
	var spokes: int = 8
	LapSpy_terrain_dressing.lap("terrain_dressing:333")
	for i: int in range(spokes):
		LapSpy_terrain_dressing.lap("terrain_dressing:334")
		var angle: float = TAU * i / spokes + 0.2 * sin(i * 1.7)
		LapSpy_terrain_dressing.lap("terrain_dressing:335")
		strand(surface, Vector3.ZERO, Vector3(cos(angle), sin(angle), 0.0) * (0.85 + 0.15 * sin(i * 2.3)), 0.012)
	LapSpy_terrain_dressing.lap("terrain_dressing:336")
	for ring: int in range(1, 5):
		LapSpy_terrain_dressing.lap("terrain_dressing:337")
		var reach: float = ring * 0.21
		LapSpy_terrain_dressing.lap("terrain_dressing:338")
		for i: int in range(spokes):
			LapSpy_terrain_dressing.lap("terrain_dressing:339")
			var a: float = TAU * i / spokes + 0.2 * sin(i * 1.7)
			LapSpy_terrain_dressing.lap("terrain_dressing:340")
			var b: float = TAU * (i + 1) / spokes + 0.2 * sin((i + 1) * 1.7)
			LapSpy_terrain_dressing.lap("terrain_dressing:341")
			strand(surface, Vector3(cos(a), sin(a), 0.0) * reach * 0.98, Vector3(cos(b), sin(b), 0.0) * reach * 0.98, 0.008)
	LapSpy_terrain_dressing.lap("terrain_dressing:342")
	var web: ArrayMesh = GpuReadback.made(surface)
	LapSpy_terrain_dressing.lap("terrain_dressing:343")
	_webs[&"web"] = web
	LapSpy_terrain_dressing.lap("terrain_dressing:344")
	var silk := StandardMaterial3D.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:345")
	silk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	LapSpy_terrain_dressing.lap("terrain_dressing:346")
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	LapSpy_terrain_dressing.lap("terrain_dressing:347")
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	LapSpy_terrain_dressing.lap("terrain_dressing:348")
	silk.albedo_color = Color(0.7, 0.71, 0.68, 0.5)
	LapSpy_terrain_dressing.lap("terrain_dressing:349")
	web.surface_set_material(0, silk)
	LapSpy_terrain_dressing.lap("terrain_dressing:350")
	return web

static func strand(surface: SurfaceTool, from: Vector3, to: Vector3, wide: float) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:353")
	var along: Vector3 = (to - from).normalized()
	LapSpy_terrain_dressing.lap("terrain_dressing:354")
	var side := Vector3(-along.y, along.x, 0.0) * wide * 0.5
	LapSpy_terrain_dressing.lap("terrain_dressing:355")
	for corner: Vector3 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		LapSpy_terrain_dressing.lap("terrain_dressing:356")
		surface.set_normal(Vector3.BACK)
		LapSpy_terrain_dressing.lap("terrain_dressing:357")
		surface.add_vertex(corner)

const EYES_SHADER: Shader = preload("res://src/runtime/world/shaders/eyes.gdshader")
static var _eye_mesh: SphereMesh
static var _eye_material: ShaderMaterial

static func watch_eyes(room: MapRoomView, rng: RandomNumberGenerator, chance: float) -> void:
	LapSpy_terrain_dressing.lap("terrain_dressing:364")
	if chance <= 0.0 or rng.randf() > chance:
		LapSpy_terrain_dressing.lap("terrain_dressing:365")
		return
	LapSpy_terrain_dressing.lap("terrain_dressing:366")
	var pairs: int = 1 if rng.randf() < 0.7 else 2
	LapSpy_terrain_dressing.lap("terrain_dressing:367")
	var batch: MultiMeshInstance3D = eye_batch(pairs * 2)
	LapSpy_terrain_dressing.lap("terrain_dressing:368")
	var instances: MultiMesh = batch.multimesh
	LapSpy_terrain_dressing.lap("terrain_dressing:369")
	var eyes: Array = []
	LapSpy_terrain_dressing.lap("terrain_dressing:370")
	eyes.resize(pairs * 2)
	LapSpy_terrain_dressing.lap("terrain_dressing:371")
	for pair: int in range(pairs):
		LapSpy_terrain_dressing.lap("terrain_dressing:372")
		var at: Vector3 = TerrainPlacing.edge_point(rng).normalized() * rng.randf_range(6.6, 7.6)
		LapSpy_terrain_dressing.lap("terrain_dressing:373")
		at.y = float(Placement.view_ground(room).call(at)) + rng.randf_range(0.3, 1.1)
		LapSpy_terrain_dressing.lap("terrain_dressing:374")
		var facing: Vector3 = -Vector3(at.x, 0.0, at.z).normalized()
		LapSpy_terrain_dressing.lap("terrain_dressing:375")
		var across := Vector3(-facing.z, 0.0, facing.x) * 0.075
		LapSpy_terrain_dressing.lap("terrain_dressing:376")
		var phase: float = rng.randf()
		LapSpy_terrain_dressing.lap("terrain_dressing:377")
		for side: float in [-1.0, 1.0]:
			LapSpy_terrain_dressing.lap("terrain_dressing:378")
			var index: int = pair * 2 + (0 if side < 0.0 else 1)
			LapSpy_terrain_dressing.lap("terrain_dressing:379")
			instances.set_instance_transform(index, Transform3D(Basis(), at + across * side))
			LapSpy_terrain_dressing.lap("terrain_dressing:380")
			eyes[index] = Transform3D(Basis(), at + across * side)
			LapSpy_terrain_dressing.lap("terrain_dressing:381")
			instances.set_instance_custom_data(index, Color(phase, 0.0, 0.0, 0.0))
	LapSpy_terrain_dressing.lap("terrain_dressing:382")
	BatchPoses.keep(batch, eyes)
	LapSpy_terrain_dressing.lap("terrain_dressing:383")
	DrawReach.none(batch)
	LapSpy_terrain_dressing.lap("terrain_dressing:384")
	DrawReach.camera_end(batch, 60.0)
	LapSpy_terrain_dressing.lap("terrain_dressing:385")
	batch.set_meta("decorative", true)
	LapSpy_terrain_dressing.lap("terrain_dressing:386")
	room.add_child(batch)

static func eye_batch(count: int) -> MultiMeshInstance3D:
	LapSpy_terrain_dressing.lap("terrain_dressing:389")
	var instances := MultiMesh.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:390")
	instances.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_terrain_dressing.lap("terrain_dressing:391")
	instances.use_custom_data = true
	LapSpy_terrain_dressing.lap("terrain_dressing:392")
	if _eye_mesh == null:
		LapSpy_terrain_dressing.lap("terrain_dressing:393")
		_eye_mesh = ShapeLibrary.make_sphere(0.035, 0.05, 6, 3)
		LapSpy_terrain_dressing.lap("terrain_dressing:394")
		_eye_material = ShaderMaterial.new()
		LapSpy_terrain_dressing.lap("terrain_dressing:395")
		_eye_material.shader = EYES_SHADER
	LapSpy_terrain_dressing.lap("terrain_dressing:396")
	instances.mesh = _eye_mesh
	LapSpy_terrain_dressing.lap("terrain_dressing:397")
	instances.instance_count = count
	LapSpy_terrain_dressing.lap("terrain_dressing:398")
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, 1.0)
	LapSpy_terrain_dressing.lap("terrain_dressing:399")
	batch.name = "Terrain_eyes"
	LapSpy_terrain_dressing.lap("terrain_dressing:400")
	batch.material_override = _eye_material
	LapSpy_terrain_dressing.lap("terrain_dressing:401")
	return batch

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_terrain_dressing.lap("terrain_dressing:404")
	var drawn: Array[Dictionary] = [{"piece": eye_batch(1)}]
	LapSpy_terrain_dressing.lap("terrain_dressing:405")
	for mesh: ArrayMesh in [web_mesh(), vine_mesh()]:
		LapSpy_terrain_dressing.lap("terrain_dressing:406")
		var webs := MeshInstance3D.new()
		LapSpy_terrain_dressing.lap("terrain_dressing:407")
		webs.mesh = mesh
		LapSpy_terrain_dressing.lap("terrain_dressing:408")
		drawn.append({"piece": webs, "bare": true})
	LapSpy_terrain_dressing.lap("terrain_dressing:409")
	return drawn

static func tone_key(tone: RoomTone, mesh: Mesh) -> String:
	LapSpy_terrain_dressing.lap("terrain_dressing:412")
	return "%d|%s|%.3f|%s" % [mesh.get_instance_id(), tone.tint.to_html(), tone.saturation, RegionTint.of(tone.region, tone.id).to_html()]

static var _canopies: Dictionary[String, Mesh] = {}
static func canopy_mesh(tone: RoomTone, mesh: Mesh, from_above: bool = true) -> Mesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:416")
	var make: Callable = func() -> Mesh:
		LapSpy_terrain_dressing.lap("terrain_dressing:417")
		var copy: Mesh = GpuReadback.copy(mesh)
		LapSpy_terrain_dressing.lap("terrain_dressing:418")
		for surface: int in range(copy.get_surface_count()):
			LapSpy_terrain_dressing.lap("terrain_dressing:419")
			var own: ShaderMaterial = tone.surface_material(mesh, surface)
			LapSpy_terrain_dressing.lap("terrain_dressing:420")
			copy.surface_set_material(surface, Palette.crowned(Palette.canopy(own) if from_above else Palette.foliage(own), mesh, surface))
		LapSpy_terrain_dressing.lap("terrain_dressing:421")
		return copy
	LapSpy_terrain_dressing.lap("terrain_dressing:422")
	if ModelMeshes.is_stand_in(mesh):
		LapSpy_terrain_dressing.lap("terrain_dressing:423")
		return ModelMeshes.derived(mesh, make)
	LapSpy_terrain_dressing.lap("terrain_dressing:424")
	var key: String = tone_key(tone, mesh) + "|" + str(from_above)
	LapSpy_terrain_dressing.lap("terrain_dressing:425")
	if not _canopies.has(key):
		LapSpy_terrain_dressing.lap("terrain_dressing:426")
		_canopies[key] = make.call()
	LapSpy_terrain_dressing.lap("terrain_dressing:427")
	return _canopies[key]

static var _toned: Dictionary[String, Mesh] = {}
static func toned_mesh(tone: RoomTone, mesh: Mesh) -> Mesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:431")
	var make: Callable = func() -> Mesh:
		LapSpy_terrain_dressing.lap("terrain_dressing:432")
		var copy: Mesh = GpuReadback.copy(mesh)
		LapSpy_terrain_dressing.lap("terrain_dressing:433")
		for surface: int in range(copy.get_surface_count()):
			LapSpy_terrain_dressing.lap("terrain_dressing:434")
			copy.surface_set_material(surface, tone.surface_material(mesh, surface))
		LapSpy_terrain_dressing.lap("terrain_dressing:435")
		return copy
	LapSpy_terrain_dressing.lap("terrain_dressing:436")
	if ModelMeshes.is_stand_in(mesh):
		LapSpy_terrain_dressing.lap("terrain_dressing:437")
		return ModelMeshes.derived(mesh, make)
	LapSpy_terrain_dressing.lap("terrain_dressing:438")
	var key: String = tone_key(tone, mesh)
	LapSpy_terrain_dressing.lap("terrain_dressing:439")
	if not _toned.has(key):
		LapSpy_terrain_dressing.lap("terrain_dressing:440")
		_toned[key] = make.call()
	LapSpy_terrain_dressing.lap("terrain_dressing:441")
	return _toned[key]

static func mesh_for(kind: String) -> Mesh:
	LapSpy_terrain_dressing.lap("terrain_dressing:444")
	if shared_meshes.has(kind): return shared_meshes[kind]
	LapSpy_terrain_dressing.lap("terrain_dressing:445")
	if kind == "tree_dead":
		LapSpy_terrain_dressing.lap("terrain_dressing:446")
		return dead_tree_mesh()
	LapSpy_terrain_dressing.lap("terrain_dressing:447")
	if NatureKit.has(kind):
		LapSpy_terrain_dressing.lap("terrain_dressing:448")
		var supplied: Mesh = NatureMeshes.mesh(kind)
		LapSpy_terrain_dressing.lap("terrain_dressing:449")
		if supplied != null:
			LapSpy_terrain_dressing.lap("terrain_dressing:450")
			return supplied
	LapSpy_terrain_dressing.lap("terrain_dressing:451")
	var sphere := ShapeLibrary.make_sphere(1.0, 1.5, 7, 3)
	LapSpy_terrain_dressing.lap("terrain_dressing:452")
	var material := StandardMaterial3D.new()
	LapSpy_terrain_dressing.lap("terrain_dressing:453")
	material.albedo_color = Color("787a70")
	LapSpy_terrain_dressing.lap("terrain_dressing:454")
	material.vertex_color_use_as_albedo = true
	LapSpy_terrain_dressing.lap("terrain_dressing:455")
	material.roughness = 0.95
	LapSpy_terrain_dressing.lap("terrain_dressing:456")
	sphere.material = material
	LapSpy_terrain_dressing.lap("terrain_dressing:457")
	shared_meshes[kind] = sphere
	LapSpy_terrain_dressing.lap("terrain_dressing:458")
	return sphere
