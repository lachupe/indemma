class_name RoomTrees
extends RefCounted
const LapSpy_room_trees = preload("res://tools/lap_spy.gd")

const ALOFT: JSON = preload("res://data/props/aloft_tree.json")
const DECK_TREE: JSON = preload("res://data/props/deck_tree.json")
const CLIMBED: StringName = &"climbed_tree"
const CORE: float = 0.85
const CORE_TIP: float = 0.4
const TRUNK_WIDE: float = 1.9
const WELD: float = 0.002
const BARK_OUT: float = 1.01
const TRUNK_PIECE: StringName = &"standing_trunk"
const BESIDE: float = 1.1
const WALK_GAP: float = StandClear.BODY + 0.15
const STAIR_GAP: float = 0.3
const DEEPEST: int = 6
const TRUNK_TURNS: Array[float] = [-0.75, -0.25, 0.75, 0.25, -0.5, 1.0, 0.0, 0.5]

static func kept_area(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_room_trees.lap("room_trees:20")
	return (ALOFT.data["kept_areas"] as Array).has(catalogue.field(view.id, "area", ""))

static func kept_stands(view: MapRoomView, catalogue: MapCatalogue) -> Array[String]:
	LapSpy_room_trees.lap("room_trees:23")
	var stands := TypedRead.dict(ALOFT.data, "kept_stands")
	LapSpy_room_trees.lap("room_trees:24")
	var key := OverlayKeys.stable_key(catalogue, view.id)
	LapSpy_room_trees.lap("room_trees:25")
	var entry: Variant = stands.get(key)
	LapSpy_room_trees.lap("room_trees:26")
	var out: Array[String] = []
	LapSpy_room_trees.lap("room_trees:27")
	if entry is Array:
		LapSpy_room_trees.lap("room_trees:28")
		for item: Variant in (entry as Array):
			LapSpy_room_trees.lap("room_trees:29")
			var name := str(item)
			LapSpy_room_trees.lap("room_trees:30")
			if not name.is_empty():
				LapSpy_room_trees.lap("room_trees:31")
				out.append(name)
	elif entry is String and not (entry as String).is_empty():
		LapSpy_room_trees.lap("room_trees:33")
		out.append(entry as String)
	LapSpy_room_trees.lap("room_trees:34")
	return out

static func build_deck(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_trees.lap("room_trees:37")
	var holes := TreeDeck.stair_holes(view)
	LapSpy_room_trees.lap("room_trees:38")
	if kept_area(view, catalogue):
		LapSpy_room_trees.lap("room_trees:39")
		var row: Dictionary = {"rail": ""}
		LapSpy_room_trees.lap("room_trees:40")
		row.merge(TypedRead.dict(TypedRead.dict(ALOFT.data, "kept_flets"), OverlayKeys.stable_key(catalogue, view.id)), true)
		LapSpy_room_trees.lap("room_trees:41")
		var stands := kept_stands(view, catalogue)
		LapSpy_room_trees.lap("room_trees:42")
		if not stands.is_empty():
			LapSpy_room_trees.lap("room_trees:43")
			row["stands"] = stands
		LapSpy_room_trees.lap("room_trees:44")
		MallornFlet.build(view, row, holes)
	else:
		LapSpy_room_trees.lap("room_trees:46")
		WoodsmanDeck.build(view, holes)

static func tree_foot(view: MapRoomView, catalogue: MapCatalogue, grounds: Array[float]) -> float:
	LapSpy_room_trees.lap("room_trees:49")
	if raised_by(grounds):
		LapSpy_room_trees.lap("room_trees:50")
		return tree_ground_height(grounds) - 0.4
	LapSpy_room_trees.lap("room_trees:51")
	return -maxi(tree_storeys(view, catalogue), 1) * Grid.LEVEL_HEIGHT - 1.2

static func raised_by(grounds: Array[float]) -> bool:
	LapSpy_room_trees.lap("room_trees:54")
	return grounds.any(func(ground: float) -> bool: return not is_nan(ground))

static func tree_size(mesh: Mesh) -> float:
	LapSpy_room_trees.lap("room_trees:57")
	var box := mesh.get_aabb().size
	LapSpy_room_trees.lap("room_trees:58")
	return Grid.SIZE / minf(box.x, box.z)

static func trunk_spot(view: MapRoomView, radius: float, middle: bool = false) -> Vector3:
	LapSpy_room_trees.lap("room_trees:61")
	if middle and not TreeDeck.open_sides(view).has(true) and not RoomExits.in_stairwell(view, Vector3.ZERO, radius + STAIR_GAP):
		LapSpy_room_trees.lap("room_trees:62")
		return Vector3.ZERO
	LapSpy_room_trees.lap("room_trees:63")
	for turn: float in TRUNK_TURNS:
		LapSpy_room_trees.lap("room_trees:64")
		var way := Vector3(cos(turn * PI), 0.0, sin(turn * PI))
		LapSpy_room_trees.lap("room_trees:65")
		var at := way * maxf(radius + BESIDE, (radius + WALK_GAP) / maxf(absf(way.x), absf(way.z)))
		LapSpy_room_trees.lap("room_trees:66")
		if not RoomExits.in_stairwell(view, at, radius + STAIR_GAP):
			LapSpy_room_trees.lap("room_trees:67")
			return at
	LapSpy_room_trees.lap("room_trees:68")
	return Vector3(NAN, 0.0, NAN)

static func aloft_at(catalogue: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
	LapSpy_room_trees.lap("room_trees:71")
	return catalogue.layout.rooms_at(frame, cell).any(func(room: String) -> bool: return BakedRooms.flag(catalogue, room, "aloft"))

static func mark_tree_steps(steps: Array[Dictionary], catalogue: MapCatalogue, aloft: bool) -> void:
	LapSpy_room_trees.lap("room_trees:74")
	for step: Dictionary in steps:
		LapSpy_room_trees.lap("room_trees:75")
		if step.is_empty() or not bool(step.get("face", false)):
			LapSpy_room_trees.lap("room_trees:76")
			continue
		LapSpy_room_trees.lap("room_trees:77")
		var other: String = str(step.get("room", ""))
		LapSpy_room_trees.lap("room_trees:78")
		var ours: bool = other.is_empty() or float(step.get("ground", step.get("rise", 0.0))) < 0.0
		LapSpy_room_trees.lap("room_trees:79")
		step["aloft"] = aloft if ours else BakedRooms.flag(catalogue, other, "aloft")

static func build_tree(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_trees.lap("room_trees:82")
	var row: Dictionary = DECK_TREE.data["kept" if kept_area(view, catalogue) else "tree"]
	LapSpy_room_trees.lap("room_trees:83")
	var mesh := NatureMeshes.mesh(str(row["model"]))
	LapSpy_room_trees.lap("room_trees:84")
	if mesh == null:
		LapSpy_room_trees.lap("room_trees:85")
		push_warning("RoomTrees: the tree %s of room %s is not loaded" % [row["model"], view.id])
		LapSpy_room_trees.lap("room_trees:86")
		return
	LapSpy_room_trees.lap("room_trees:87")
	var foot := tree_foot(view, catalogue, side_grounds(view))
	LapSpy_room_trees.lap("room_trees:88")
	var size := tree_size(mesh)
	LapSpy_room_trees.lap("room_trees:89")
	var said: Array = row["trunk"]
	LapSpy_room_trees.lap("room_trees:90")
	var radius: float = float(said[2]) * size
	LapSpy_room_trees.lap("room_trees:91")
	var at := trunk_spot(view, radius, bool(row.get("middle", false)))
	LapSpy_room_trees.lap("room_trees:92")
	if is_nan(at.x):
		LapSpy_room_trees.lap("room_trees:93")
		return
	LapSpy_room_trees.lap("room_trees:94")
	var tree := Node3D.new()
	LapSpy_room_trees.lap("room_trees:95")
	tree.name = TREE_NODE
	LapSpy_room_trees.lap("room_trees:96")
	tree.position = at
	LapSpy_room_trees.lap("room_trees:97")
	tree.set_meta(TreeStand.TRUNK, radius)
	LapSpy_room_trees.lap("room_trees:98")
	view.add_child(tree)
	LapSpy_room_trees.lap("room_trees:99")
	var around := TypedRead.text(TypedRead.dict(ALOFT.data, "tree_rings"), OverlayKeys.stable_key(catalogue, view.id))
	LapSpy_room_trees.lap("room_trees:100")
	if not around.is_empty():
		LapSpy_room_trees.lap("room_trees:101")
		var ring := TreeDeck.piece(around, TreeDeck.mesh_of(MallornFlet.FOLDER + around), Vector3.UP * (TreeDeck.TOP + 0.04))
		LapSpy_room_trees.lap("room_trees:102")
		if ring != null:
			LapSpy_room_trees.lap("room_trees:103")
			ring.name = "Ring"
			LapSpy_room_trees.lap("room_trees:104")
			tree.add_child(ring)
	LapSpy_room_trees.lap("room_trees:105")
	var stands: float = maxf(foot, float(row["head"]) - float(row["crown"]) * size)
	LapSpy_room_trees.lap("room_trees:106")
	var middle := Vector3(float(said[0]), 0.0, float(said[1]))
	LapSpy_room_trees.lap("room_trees:107")
	var turn := Basis(Vector3.UP, atan2(-at.z, at.x) - atan2(-middle.z, middle.x))
	LapSpy_room_trees.lap("room_trees:108")
	var box := mesh.get_aabb()
	LapSpy_room_trees.lap("room_trees:109")
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z) + middle
	LapSpy_room_trees.lap("room_trees:110")
	var model := MeshInstance3D.new()
	LapSpy_room_trees.lap("room_trees:111")
	model.name = "Whole"
	LapSpy_room_trees.lap("room_trees:112")
	model.mesh = mesh
	LapSpy_room_trees.lap("room_trees:113")
	model.transform = Transform3D(turn.scaled(Vector3.ONE * size), Vector3.UP * stands) * Transform3D(Basis.IDENTITY, -base)
	LapSpy_room_trees.lap("room_trees:114")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_room_trees.lap("room_trees:115")
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		LapSpy_room_trees.lap("room_trees:116")
		var tint: Color = PlantColours.lean(source, view.kit_tint, RegionTint.of(view.region))
		LapSpy_room_trees.lap("room_trees:117")
		var shaded := model_shade(mesh, surface, tint, view.kit_saturation, float(row["bright"]))
		LapSpy_room_trees.lap("room_trees:118")
		model.set_surface_override_material(surface, TreeStand.crown_material(shaded, "above" if bool(row["opens"]) else "", mesh, surface))
	LapSpy_room_trees.lap("room_trees:119")
	model.set_meta("decorative", true)
	LapSpy_room_trees.lap("room_trees:120")
	tree.add_child(model)
	LapSpy_room_trees.lap("room_trees:121")
	var core: float = radius * CORE
	LapSpy_room_trees.lap("room_trees:122")
	var bark := Palette.loose(Palette.shade(null, view.kit_tint * Color(str(row["bark"])), view.kit_saturation, 0.0, Palette.DETAIL_NONE))
	LapSpy_room_trees.lap("room_trees:123")
	var wood := SurfaceTool.new()
	LapSpy_room_trees.lap("room_trees:124")
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_trees.lap("room_trees:125")
	TerrainDressing.limb(wood, Vector3.UP * foot, Vector3.UP * (stands + CORE_TIP), radius * 1.2, core)
	LapSpy_room_trees.lap("room_trees:126")
	add_wood(tree, "Core", GpuReadback.made(wood), bark)
	LapSpy_room_trees.lap("room_trees:127")
	var trunk := MeshInstance3D.new()
	LapSpy_room_trees.lap("room_trees:128")
	trunk.name = "Trunk"
	LapSpy_room_trees.lap("room_trees:129")
	trunk.mesh = trunk_piece(mesh, base, float(said[2]) * TRUNK_WIDE, float(row["crown"]))
	LapSpy_room_trees.lap("room_trees:130")
	trunk.transform = Transform3D(turn.scaled(Vector3(size * BARK_OUT, size, size * BARK_OUT)), Vector3.UP * stands) * Transform3D(Basis.IDENTITY, -base)
	LapSpy_room_trees.lap("room_trees:131")
	for surface: int in range(trunk.mesh.get_surface_count()):
		LapSpy_room_trees.lap("room_trees:132")
		var skin := trunk.mesh.surface_get_material(surface) as StandardMaterial3D
		LapSpy_room_trees.lap("room_trees:133")
		var lit: Color = PlantColours.lean(skin, view.kit_tint, RegionTint.of(view.region))
		LapSpy_room_trees.lap("room_trees:134")
		trunk.set_surface_override_material(surface, Palette.loose(model_shade(trunk.mesh, surface, lit, view.kit_saturation, float(row["bright"]))))
	LapSpy_room_trees.lap("room_trees:135")
	trunk.set_meta("decorative", true)
	LapSpy_room_trees.lap("room_trees:136")
	tree.add_child(trunk)

static func trunk_piece(model: Mesh, base: Vector3, reach: float, crown: float) -> Mesh:
	LapSpy_room_trees.lap("room_trees:139")
	if model.has_meta(TRUNK_PIECE):
		LapSpy_room_trees.lap("room_trees:140")
		return model.get_meta(TRUNK_PIECE)
	LapSpy_room_trees.lap("room_trees:141")
	var piece := ArrayMesh.new()
	LapSpy_room_trees.lap("room_trees:142")
	for surface: int in range(model.get_surface_count()):
		LapSpy_room_trees.lap("room_trees:143")
		if is_leaf(model.surface_get_material(surface)):
			LapSpy_room_trees.lap("room_trees:144")
			continue
		LapSpy_room_trees.lap("room_trees:145")
		var arrays: Array = GpuReadback.arrays(model, surface).duplicate()
		LapSpy_room_trees.lap("room_trees:146")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_room_trees.lap("room_trees:147")
		var corners := PackedInt32Array()
		LapSpy_room_trees.lap("room_trees:148")
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			LapSpy_room_trees.lap("room_trees:149")
			corners = arrays[Mesh.ARRAY_INDEX]
		else:
			LapSpy_room_trees.lap("room_trees:151")
			corners = PackedInt32Array(range(points.size()))
		LapSpy_room_trees.lap("room_trees:152")
		var held: PackedInt32Array = joined_to_trunk(points, corners, base, reach, crown)
		LapSpy_room_trees.lap("room_trees:153")
		if held.is_empty():
			LapSpy_room_trees.lap("room_trees:154")
			continue
		LapSpy_room_trees.lap("room_trees:155")
		arrays[Mesh.ARRAY_INDEX] = held
		LapSpy_room_trees.lap("room_trees:156")
		var cut := SurfaceTool.new()
		LapSpy_room_trees.lap("room_trees:157")
		cut.create_from_arrays(arrays)
		LapSpy_room_trees.lap("room_trees:158")
		cut.deindex()
		LapSpy_room_trees.lap("room_trees:159")
		cut.index()
		LapSpy_room_trees.lap("room_trees:160")
		GpuReadback.made(cut, piece)
		LapSpy_room_trees.lap("room_trees:161")
		piece.surface_set_material(piece.get_surface_count() - 1, model.surface_get_material(surface))
	LapSpy_room_trees.lap("room_trees:162")
	model.set_meta(TRUNK_PIECE, piece)
	LapSpy_room_trees.lap("room_trees:163")
	return piece

static func is_leaf(material: Material) -> bool:
	LapSpy_room_trees.lap("room_trees:166")
	var skin := material as BaseMaterial3D
	LapSpy_room_trees.lap("room_trees:167")
	return skin != null and skin.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

static func joined_to_trunk(points: PackedVector3Array, corners: PackedInt32Array, base: Vector3, reach: float, crown: float) -> PackedInt32Array:
	LapSpy_room_trees.lap("room_trees:170")
	var first: Dictionary[Vector3, int] = {}
	LapSpy_room_trees.lap("room_trees:171")
	var root := PackedInt32Array()
	LapSpy_room_trees.lap("room_trees:172")
	root.resize(points.size())
	LapSpy_room_trees.lap("room_trees:173")
	for index: int in range(points.size()):
		LapSpy_room_trees.lap("room_trees:174")
		root[index] = first.get_or_add(points[index].snapped(Vector3.ONE * WELD), index)
	LapSpy_room_trees.lap("room_trees:175")
	for face: int in range(0, corners.size() - 2, 3):
		LapSpy_room_trees.lap("room_trees:176")
		var one: int = root_of(root, corners[face])
		LapSpy_room_trees.lap("room_trees:177")
		for corner: int in range(1, 3):
			LapSpy_room_trees.lap("room_trees:178")
			var other: int = root_of(root, corners[face + corner])
			LapSpy_room_trees.lap("room_trees:179")
			root[other] = one
	LapSpy_room_trees.lap("room_trees:180")
	var counted: Dictionary[int, int] = {}
	LapSpy_room_trees.lap("room_trees:181")
	for index: int in range(points.size()):
		LapSpy_room_trees.lap("room_trees:182")
		var out: Vector3 = points[index] - base
		LapSpy_room_trees.lap("room_trees:183")
		if out.y <= crown and Vector2(out.x, out.z).length() <= reach:
			LapSpy_room_trees.lap("room_trees:184")
			var part: int = root_of(root, index)
			LapSpy_room_trees.lap("room_trees:185")
			counted[part] = int(counted.get(part, 0)) + 1
	LapSpy_room_trees.lap("room_trees:186")
	var trunk: int = -1
	LapSpy_room_trees.lap("room_trees:187")
	for part: int in counted:
		LapSpy_room_trees.lap("room_trees:188")
		if trunk < 0 or counted[part] > counted[trunk]:
			LapSpy_room_trees.lap("room_trees:189")
			trunk = part
	LapSpy_room_trees.lap("room_trees:190")
	var held := PackedInt32Array()
	LapSpy_room_trees.lap("room_trees:191")
	for face: int in range(0, corners.size() - 2, 3):
		LapSpy_room_trees.lap("room_trees:192")
		if root_of(root, corners[face]) == trunk:
			LapSpy_room_trees.lap("room_trees:193")
			held.append_array(corners.slice(face, face + 3))
	LapSpy_room_trees.lap("room_trees:194")
	return held

static func root_of(root: PackedInt32Array, index: int) -> int:
	LapSpy_room_trees.lap("room_trees:197")
	while root[index] != index:
		LapSpy_room_trees.lap("room_trees:198")
		root[index] = root[root[index]]
		LapSpy_room_trees.lap("room_trees:199")
		index = root[index]
	LapSpy_room_trees.lap("room_trees:200")
	return index

static func add_wood(tree: Node3D, part: String, wood: Mesh, material: ShaderMaterial) -> void:
	LapSpy_room_trees.lap("room_trees:203")
	var inner := MeshInstance3D.new()
	LapSpy_room_trees.lap("room_trees:204")
	inner.name = part
	LapSpy_room_trees.lap("room_trees:205")
	inner.mesh = wood
	LapSpy_room_trees.lap("room_trees:206")
	inner.material_override = material
	LapSpy_room_trees.lap("room_trees:207")
	inner.set_meta("decorative", true)
	LapSpy_room_trees.lap("room_trees:208")
	tree.add_child(inner)

static func trunk_taken(view: MapRoomView) -> Array[Vector3]:
	LapSpy_room_trees.lap("room_trees:211")
	var tree := view.get_node_or_null(TREE_NODE) as Node3D
	LapSpy_room_trees.lap("room_trees:212")
	if tree == null or not tree.has_meta(TreeStand.TRUNK):
		LapSpy_room_trees.lap("room_trees:213")
		return []
	LapSpy_room_trees.lap("room_trees:214")
	return [Vector3(tree.position.x, tree.position.z, float(tree.get_meta(TreeStand.TRUNK)))]

static func is_the_tree(item: Dictionary, read: Callable) -> bool:
	LapSpy_room_trees.lap("room_trees:217")
	if PropNames.kind_of(str(item["prop"])) != TreeWords.KIND or item["origin"] == "hand":
		LapSpy_room_trees.lap("room_trees:218")
		return false
	LapSpy_room_trees.lap("room_trees:219")
	return not TreeWords.is_one(item) or str((read.call(item) as Dictionary)["state"]) != TreeWords.LYING

static func is_climbed(item: Dictionary, read: Callable) -> bool:
	LapSpy_room_trees.lap("room_trees:222")
	return is_the_tree(item, read) and NamedTrees.leads(item, read)

static func under_a_deck(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_room_trees.lap("room_trees:225")
	return RectIndex.above(catalogue.layout, view.id).any(func(room: String) -> bool: return BakedRooms.flag(catalogue, room, "aloft"))

static func side_grounds(view: MapRoomView) -> Array[float]:
	LapSpy_room_trees.lap("room_trees:228")
	var grounds: Array[float] = [NAN, NAN, NAN, NAN]
	LapSpy_room_trees.lap("room_trees:229")
	for side: int in range(mini(4, view.side_steps.size())):
		LapSpy_room_trees.lap("room_trees:230")
		var step: Dictionary = view.side_steps[side]
		LapSpy_room_trees.lap("room_trees:231")
		if bool(step.get("aloft", false)) and float(step.get("ground", step.get("rise", 0.0))) < -1.0:
			LapSpy_room_trees.lap("room_trees:232")
			grounds[side] = float(step.get("ground", step.get("rise", 0.0)))
	LapSpy_room_trees.lap("room_trees:233")
	return grounds

const PlatformOak = preload("res://src/runtime/rooms/platform_oak.gd")
const TreeFoliage = preload("res://src/runtime/rooms/tree_foliage.gd")
const OAK_LEAVES: Texture2D = preload("res://assets/props/leaf-crowns/broadleaf.png")
const MODEL_NODE: String = "TreeModel"
const TREE_NODE: String = "Tree"
const DECK_TOP: float = 0.13
const MODEL_SINK: float = 0.3
const MODEL_BRIGHTER: float = 1.6

static func model_ground(view: MapRoomView, catalogue: MapCatalogue) -> float:
	LapSpy_room_trees.lap("room_trees:245")
	var grounds: Array[float] = side_grounds(view)
	LapSpy_room_trees.lap("room_trees:246")
	if grounds.any(func(ground: float) -> bool: return not is_nan(ground)):
		LapSpy_room_trees.lap("room_trees:247")
		return tree_ground_height(grounds)
	LapSpy_room_trees.lap("room_trees:248")
	return -maxi(tree_storeys(view, catalogue), 1) * Grid.LEVEL_HEIGHT

static func model_mesh(piece: String, platform: float) -> Mesh:
	LapSpy_room_trees.lap("room_trees:251")
	if piece.is_empty() or platform <= 0.0:
		LapSpy_room_trees.lap("room_trees:252")
		return null
	LapSpy_room_trees.lap("room_trees:253")
	var source: Mesh = NatureMeshes.mesh(piece)
	LapSpy_room_trees.lap("room_trees:254")
	if source == null or NatureMeshes.model_path(piece) != PlatformOak.PATH or ModelMeshes.is_stand_in(source):
		LapSpy_room_trees.lap("room_trees:255")
		return source
	LapSpy_room_trees.lap("room_trees:256")
	var crown := platform_mesh(source)
	LapSpy_room_trees.lap("room_trees:257")
	return crown if crown != null else source

static func platform_mesh(source: Mesh) -> ArrayMesh:
	LapSpy_room_trees.lap("room_trees:260")
	if GraphicsSettings.room_build()["trees"] == "light":
		LapSpy_room_trees.lap("room_trees:261")
		return null
	LapSpy_room_trees.lap("room_trees:262")
	var key := "platform_oak:%s:%s" % [source.get_instance_id(), GraphicsSettings.room_build()["level_pixels"]]
	LapSpy_room_trees.lap("room_trees:263")
	return ModelMeshes.of(key, PlatformOak.build.bind(source, OAK_LEAVES)) as ArrayMesh

static func platform_shell(path: String, scene: PackedScene, found: Array[Array]) -> void:
	LapSpy_room_trees.lap("room_trees:266")
	if path != PlatformOak.PATH:
		LapSpy_room_trees.lap("room_trees:267")
		crown_shell(path, scene, found)
		LapSpy_room_trees.lap("room_trees:268")
		return
	LapSpy_room_trees.lap("room_trees:269")
	if found.size() != 1 or KitLoad.is_stand_in(scene):
		LapSpy_room_trees.lap("room_trees:270")
		return
	LapSpy_room_trees.lap("room_trees:271")
	var original: Array = found[0]
	LapSpy_room_trees.lap("room_trees:272")
	var crown := platform_mesh(original[0] as Mesh)
	LapSpy_room_trees.lap("room_trees:273")
	if crown == null:
		LapSpy_room_trees.lap("room_trees:274")
		return
	LapSpy_room_trees.lap("room_trees:275")
	var parts := PlatformOak.parts(crown)
	LapSpy_room_trees.lap("room_trees:276")
	if parts.size() != 2:
		LapSpy_room_trees.lap("room_trees:277")
		return
	LapSpy_room_trees.lap("room_trees:278")
	found.clear()
	LapSpy_room_trees.lap("room_trees:279")
	for i: int in range(parts.size()):
		LapSpy_room_trees.lap("room_trees:280")
		found.append([parts[i], original[1], crown.surface_get_material(i), original[3]])

static func crown_shell(path: String, scene: PackedScene, found: Array[Array]) -> void:
	LapSpy_room_trees.lap("room_trees:283")
	if not path.get_file().get_basename() in TreeFoliage.MODELS or KitLoad.is_stand_in(scene):
		LapSpy_room_trees.lap("room_trees:284")
		return
	LapSpy_room_trees.lap("room_trees:285")
	for piece: String in ImportedPieces.rows():
		LapSpy_room_trees.lap("room_trees:286")
		if NatureMeshes.path_of(piece, false) != path:
			LapSpy_room_trees.lap("room_trees:287")
			continue
		LapSpy_room_trees.lap("room_trees:288")
		var crown := NatureMeshes.leaf_crown(piece, GraphicsSettings.room_build()["trees"] == "light")
		LapSpy_room_trees.lap("room_trees:289")
		if crown == null or not crown.has_meta(Palette.CANOPY_CUTOUT):
			LapSpy_room_trees.lap("room_trees:290")
			return
		LapSpy_room_trees.lap("room_trees:291")
		var parts := PlatformOak.parts(crown)
		LapSpy_room_trees.lap("room_trees:292")
		if parts.size() != 2:
			LapSpy_room_trees.lap("room_trees:293")
			return
		LapSpy_room_trees.lap("room_trees:294")
		found.clear()
		LapSpy_room_trees.lap("room_trees:295")
		for i: int in range(parts.size()):
			LapSpy_room_trees.lap("room_trees:296")
			found.append([parts[i], Transform3D(Basis(Vector3.UP, PI)), crown.surface_get_material(i), ""])
		LapSpy_room_trees.lap("room_trees:297")
		return

static func model_placed(mesh: Mesh, ground: float, deck: float, platform: float, turn: float) -> Transform3D:
	LapSpy_room_trees.lap("room_trees:300")
	var size: float = (deck - ground + MODEL_SINK) / platform
	LapSpy_room_trees.lap("room_trees:301")
	var box: AABB = mesh.get_aabb()
	LapSpy_room_trees.lap("room_trees:302")
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	LapSpy_room_trees.lap("room_trees:303")
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(0.0, ground - MODEL_SINK, 0.0)) \
		* Transform3D(Basis.IDENTITY, -base)

static func model_shade(mesh: Mesh, surface: int, tint: Color, saturation: float, bright: float = MODEL_BRIGHTER) -> ShaderMaterial:
	LapSpy_room_trees.lap("room_trees:307")
	return Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, Color(tint.r * bright, tint.g * bright, tint.b * bright), saturation)

static func model_material(mesh: Mesh, surface: int, tint: Color, saturation: float) -> Material:
	LapSpy_room_trees.lap("room_trees:310")
	var own := model_shade(mesh, surface, tint, saturation)
	LapSpy_room_trees.lap("room_trees:311")
	if not Palette.is_leaves(mesh, surface):
		LapSpy_room_trees.lap("room_trees:312")
		return own
	LapSpy_room_trees.lap("room_trees:313")
	return TreeStand.crown_material(own, "", mesh, surface)

static func build_tree_model(view: MapRoomView, catalogue: MapCatalogue, piece: String, platform: float) -> bool:
	LapSpy_room_trees.lap("room_trees:316")
	var mesh: Mesh = model_mesh(piece, platform)
	LapSpy_room_trees.lap("room_trees:317")
	if mesh == null:
		LapSpy_room_trees.lap("room_trees:318")
		push_warning("RoomTrees: the tree model %s of room %s is not loaded; the room keeps its own tree" % [piece, view.id])
		LapSpy_room_trees.lap("room_trees:319")
		return false
	LapSpy_room_trees.lap("room_trees:320")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_trees.lap("room_trees:321")
	rng.seed = (view.edge_key(0) + ":tree_model").hash()
	LapSpy_room_trees.lap("room_trees:322")
	var model := MeshInstance3D.new()
	LapSpy_room_trees.lap("room_trees:323")
	model.name = MODEL_NODE
	LapSpy_room_trees.lap("room_trees:324")
	model.mesh = mesh
	LapSpy_room_trees.lap("room_trees:325")
	model.transform = model_placed(mesh, model_ground(view, catalogue), DECK_TOP, platform, rng.randf_range(0.0, TAU))
	LapSpy_room_trees.lap("room_trees:326")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_room_trees.lap("room_trees:327")
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		LapSpy_room_trees.lap("room_trees:328")
		model.set_surface_override_material(surface, model_material(mesh, surface, PlantColours.lean(source, view.kit_tint, RegionTint.of(view.region)), view.kit_saturation))
	LapSpy_room_trees.lap("room_trees:329")
	model.set_meta("decorative", true)
	LapSpy_room_trees.lap("room_trees:330")
	view.add_child(model)
	LapSpy_room_trees.lap("room_trees:331")
	show_up(view, false)
	LapSpy_room_trees.lap("room_trees:332")
	return true

static func show_up(view: MapRoomView, inside: bool) -> void:
	LapSpy_room_trees.lap("room_trees:335")
	var model := view.get_node_or_null(MODEL_NODE) as Node3D
	LapSpy_room_trees.lap("room_trees:336")
	if model == null:
		LapSpy_room_trees.lap("room_trees:337")
		return
	LapSpy_room_trees.lap("room_trees:338")
	model.visible = not inside
	LapSpy_room_trees.lap("room_trees:339")
	view.remove_meta(StandClear.META)
	LapSpy_room_trees.lap("room_trees:340")
	for part: String in ["Deck", TREE_NODE]:
		LapSpy_room_trees.lap("room_trees:341")
		var node := view.get_node_or_null(part) as Node3D
		LapSpy_room_trees.lap("room_trees:342")
		if node != null:
			LapSpy_room_trees.lap("room_trees:343")
			node.visible = inside

static func share(below: MapRoomView, shared: bool) -> void:
	LapSpy_room_trees.lap("room_trees:346")
	var props := below.get_node_or_null(^"Props")
	LapSpy_room_trees.lap("room_trees:347")
	if props == null:
		LapSpy_room_trees.lap("room_trees:348")
		return
	LapSpy_room_trees.lap("room_trees:349")
	for holder: Node in props.get_children():
		LapSpy_room_trees.lap("room_trees:350")
		if holder.has_meta(CLIMBED) and (holder as Node3D).visible == shared:
			LapSpy_room_trees.lap("room_trees:351")
			(holder as Node3D).visible = not shared
			LapSpy_room_trees.lap("room_trees:352")
			below.remove_meta(StandClear.META)

static func views_below(view: MapRoomView, catalogue: MapCatalogue, views: Dictionary[String, MapRoomView]) -> Array[MapRoomView]:
	LapSpy_room_trees.lap("room_trees:355")
	var found: Array[MapRoomView] = []
	LapSpy_room_trees.lap("room_trees:356")
	if not view.has_node(TREE_NODE):
		LapSpy_room_trees.lap("room_trees:357")
		return found
	LapSpy_room_trees.lap("room_trees:358")
	for id: String in RectIndex.below(catalogue.layout, view.id):
		LapSpy_room_trees.lap("room_trees:359")
		if views.has(id):
			LapSpy_room_trees.lap("room_trees:360")
			found.append(views[id])
	LapSpy_room_trees.lap("room_trees:361")
	return found

static func tree_storeys(view: MapRoomView, catalogue: MapCatalogue) -> int:
	LapSpy_room_trees.lap("room_trees:364")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_trees.lap("room_trees:365")
	var cell: Vector3i = view.cell()
	LapSpy_room_trees.lap("room_trees:366")
	var frame: StringName = layout.frame_of(view.id)
	LapSpy_room_trees.lap("room_trees:367")
	var passed: int = 0
	LapSpy_room_trees.lap("room_trees:368")
	for down: int in range(1, DEEPEST):
		LapSpy_room_trees.lap("room_trees:369")
		var under := cell - Vector3i(0, 0, down)
		LapSpy_room_trees.lap("room_trees:370")
		if aloft_at(catalogue, frame, under):
			LapSpy_room_trees.lap("room_trees:371")
			passed = down
		elif not layout.rooms_at(frame, under).is_empty():
			LapSpy_room_trees.lap("room_trees:373")
			return down
		elif down > passed + 1:
			LapSpy_room_trees.lap("room_trees:375")
			break
	LapSpy_room_trees.lap("room_trees:376")
	return maxi(clampi(cell.z, 0, 2) if frame == MapLayout.WORLD else 0, passed + 1 if passed > 0 else 0)

static func tree_ground_height(grounds: Array[float]) -> float:
	LapSpy_room_trees.lap("room_trees:379")
	var known: Array[float] = []
	LapSpy_room_trees.lap("room_trees:380")
	for ground: float in grounds:
		LapSpy_room_trees.lap("room_trees:381")
		if not is_nan(ground):
			LapSpy_room_trees.lap("room_trees:382")
			known.append(ground)
	LapSpy_room_trees.lap("room_trees:383")
	var mean: float = 0.0
	LapSpy_room_trees.lap("room_trees:384")
	for ground: float in known:
		LapSpy_room_trees.lap("room_trees:385")
		mean += ground / known.size()
	LapSpy_room_trees.lap("room_trees:386")
	var weight_total: float = 0.0
	LapSpy_room_trees.lap("room_trees:387")
	var height: float = 0.0
	LapSpy_room_trees.lap("room_trees:388")
	for side: int in range(4):
		LapSpy_room_trees.lap("room_trees:389")
		var ground: float = mean if is_nan(grounds[side]) else grounds[side]
		LapSpy_room_trees.lap("room_trees:390")
		var weight: float = 1.0 / pow(8.0 + 0.35, 2.0)
		LapSpy_room_trees.lap("room_trees:391")
		weight_total += weight
		LapSpy_room_trees.lap("room_trees:392")
		height += weight * ground
	LapSpy_room_trees.lap("room_trees:393")
	return height / weight_total - 0.25

static func way_spans(view: MapRoomView, side: int) -> Array[Vector2]:
	LapSpy_room_trees.lap("room_trees:396")
	var spans: Array[Vector2] = []
	LapSpy_room_trees.lap("room_trees:397")
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	LapSpy_room_trees.lap("room_trees:398")
	var run: float = tangent.x + tangent.z
	LapSpy_room_trees.lap("room_trees:399")
	for direction: String in view.vertical_exits:
		LapSpy_room_trees.lap("room_trees:400")
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		LapSpy_room_trees.lap("room_trees:401")
		if int(anchor.get("border", -1)) != side:
			LapSpy_room_trees.lap("room_trees:402")
			continue
		LapSpy_room_trees.lap("room_trees:403")
		var rect: Rect2 = WayShape.stairwell_rect(direction, anchor)
		LapSpy_room_trees.lap("room_trees:404")
		var from: float = (rect.position.x if side % 2 == 1 else rect.position.y) * run
		LapSpy_room_trees.lap("room_trees:405")
		var to: float = (rect.end.x if side % 2 == 1 else rect.end.y) * run
		LapSpy_room_trees.lap("room_trees:406")
		spans.append(Vector2(minf(from, to) - 1.2, maxf(from, to) + 1.2))
	LapSpy_room_trees.lap("room_trees:407")
	return spans

static func spans_hold(spans: Array[Vector2], at: float) -> bool:
	LapSpy_room_trees.lap("room_trees:410")
	for span: Vector2 in spans:
		LapSpy_room_trees.lap("room_trees:411")
		if at >= span.x and at <= span.y:
			LapSpy_room_trees.lap("room_trees:412")
			return true
	LapSpy_room_trees.lap("room_trees:413")
	return false
