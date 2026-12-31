# tier: fast
extends "res://tests/test_support.gd"

const ID: String = "1"
const ROOMS: int = 8

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var rooms: Dictionary = {}
	for number: int in range(1, ROOMS + 1):
		rooms[str(number)] = {"cell": Vector3i(number * 2, 0, 0), "terrain": "CAVERN"}
	var catalogue: MapCatalogue = made_up_catalogue(rooms)
	bake_made_up(catalogue)
	check_files()
	check_rubble()
	check_floor(catalogue)
	check_columns(catalogue)
	end_test(1 if failed else 0)

func room_of(kit: String, masonry: String) -> MapRoomView:
	var room := MapRoomView.new()
	room.id = ID
	room.wall_kit = kit
	room.masonry = masonry
	return room

func check_files() -> void:
	for path: String in LooseStone.paths():
		check(ResourceLoader.exists(path), "a loose stone piece is installed: %s" % path)
	for mesh: Mesh in LooseStone.meshes():
		check(CaveKit.kit_of(mesh).is_empty(), "a loose stone piece belongs to no wall kit")
	for kit: String in WallKits.kits():
		for piece: String in LooseStone.FILES:
			check(not WallKits.has_piece(kit, piece), "the wall kit %s names no loose %s" % [kit, piece])

func check_rubble() -> void:
	var rock_kits: int = 0
	for kit: String in WallKits.kits():
		for masonry: String in WallKits.packs():
			var room := room_of(kit, masonry)
			var rock: bool = WallKits.stone_of(kit) == LooseStone.ROCK
			var wanted: Mesh = LooseStone.mesh("rubble", WallKits.DEFAULT_FAMILY if rock else masonry)
			check(LooseStone.rubble_of(room) == wanted, "rubble under %s walls (%s) is of the room's own stone" % [kit, masonry])
			var worn: ShaderMaterial = LooseStone.rubble_material(room, wanted)
			check((worn != null) == rock and (worn == null or worn.shader == Palette.ROCK_SHADER),
				"rubble under %s walls wears the rock's skin only beside natural rock" % kit)
			rock_kits += int(rock)
			room.free()
	check(rock_kits > 0, "some walls are natural rock")

func check_floor(catalogue: MapCatalogue) -> void:
	for kit: String in ["dwarven_cavern", "dwarven_hall", ""]:
		var heaps: int = 0
		for number: int in range(1, ROOMS + 1):
			var room := room_of(kit, "worked")
			room.id = str(number)
			TerrainDressing.build_cave_details(room, catalogue)
			for child: Node in room.get_children():
				var batch := child as MultiMeshInstance3D
				check(batch.name == &"CaveFloor" and batch.multimesh.mesh == LooseStone.rubble_of(room),
					"a cave floor under %s walls takes only the rubble of its stone: %s" % [kit, batch.name])
				heaps += BatchPoses.of(batch).size()
			room.free()
		check(heaps > 0, "cave floors under %s walls get rubble" % kit)

func check_columns(catalogue: MapCatalogue) -> void:
	var spots: Array[Transform3D] = []
	for x: float in [-4.6, 4.6]:
		for z: float in [-4.6, 4.6]:
			spots.append(Transform3D(Basis(), Vector3(x, 0.0, z)))
	for kit: String in ["", "dwarven_hall", "bree_stone_blind"]:
		var room := room_of(kit, "worked")
		var placed: Array[Transform3D] = []
		placed.assign(spots)
		TerrainDressing.stand_columns(room, catalogue, placed)
		var parts: Array[Mesh] = CaveKit.pillar_parts(kit, OverlayKeys.stable_key(catalogue, ID))
		check(parts.is_empty() == kit.is_empty(), "%s brings its own columns" % kit)
		var labels: Array[String] = ["CavePillars"]
		var whole: float = LooseStone.mesh("pillar", "worked").get_aabb().end.y
		if not parts.is_empty():
			labels.assign(TerrainDressing.PILLAR_BATCHES)
			whole = 0.0
			for part: Mesh in parts:
				whole += part.get_aabb().end.y
		check(room.get_child_count() == labels.size(), "%s lays each part of its columns once: %d" % [kit, room.get_child_count()])
		var top: float = 0.0
		for child: Node in room.get_children():
			var batch := child as MultiMeshInstance3D
			check(labels.has(String(batch.name)), "%s lays only its columns: %s" % [kit, batch.name])
			var feet: Dictionary[Vector2, bool] = {}
			for pose: Transform3D in BatchPoses.of(batch):
				feet[Vector2(pose.origin.x, pose.origin.z)] = true
				top = maxf(top, pose.origin.y + batch.multimesh.mesh.get_aabb().end.y * pose.basis.get_scale().y)
			check(feet.size() == spots.size(), "%s stands a column on every spot: %s has %d" % [kit, batch.name, feet.size()])
		check(absf(top - whole) < 0.01, "%s columns stand their full height under open sky: %.2f of %.2f" % [kit, top, whole])
		room.free()
