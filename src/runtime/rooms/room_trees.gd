class_name RoomTrees
extends RefCounted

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
	return (ALOFT.data["kept_areas"] as Array).has(catalogue.field(view.id, "area", ""))

static func kept_stands(view: MapRoomView, catalogue: MapCatalogue) -> Array[String]:
	var stands := TypedRead.dict(ALOFT.data, "kept_stands")
	var key := OverlayKeys.stable_key(catalogue, view.id)
	var entry: Variant = stands.get(key)
	var out: Array[String] = []
	if entry is Array:
		for item: Variant in (entry as Array):
			var name := str(item)
			if not name.is_empty():
				out.append(name)
	elif entry is String and not (entry as String).is_empty():
		out.append(entry as String)
	return out

static func build_deck(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var holes := TreeDeck.stair_holes(view)
	if kept_area(view, catalogue):
		var row: Dictionary = {"rail": ""}
		row.merge(TypedRead.dict(TypedRead.dict(ALOFT.data, "kept_flets"), OverlayKeys.stable_key(catalogue, view.id)), true)
		var stands := kept_stands(view, catalogue)
		if not stands.is_empty():
			row["stands"] = stands
		MallornFlet.build(view, row, holes)
		FletOpenings.keep(catalogue, view, holes)
	else:
		WoodsmanDeck.build(view, holes)

static func tree_foot(view: MapRoomView, catalogue: MapCatalogue, grounds: Array[float]) -> float:
	if raised_by(grounds):
		return tree_ground_height(grounds) - 0.4
	return -maxi(tree_storeys(view, catalogue), 1) * Grid.LEVEL_HEIGHT - 1.2

static func raised_by(grounds: Array[float]) -> bool:
	return grounds.any(func(ground: float) -> bool: return not is_nan(ground))

static func tree_size(mesh: Mesh) -> float:
	var box := mesh.get_aabb().size
	return Grid.SIZE / minf(box.x, box.z)

static func trunk_spot(view: MapRoomView, radius: float, middle: bool = false) -> Vector3:
	if middle and not TreeDeck.open_sides(view).has(true) and not RoomExits.in_stairwell(view, Vector3.ZERO, radius + STAIR_GAP):
		return Vector3.ZERO
	for turn: float in TRUNK_TURNS:
		var way := Vector3(cos(turn * PI), 0.0, sin(turn * PI))
		var at := way * maxf(radius + BESIDE, (radius + WALK_GAP) / maxf(absf(way.x), absf(way.z)))
		if not RoomExits.in_stairwell(view, at, radius + STAIR_GAP):
			return at
	return Vector3(NAN, 0.0, NAN)

static func aloft_at(catalogue: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
	return catalogue.layout.rooms_at(frame, cell).any(func(room: String) -> bool: return BakedRooms.flag(catalogue, room, "aloft"))

static func mark_tree_steps(steps: Array[Dictionary], catalogue: MapCatalogue, aloft: bool) -> void:
	for step: Dictionary in steps:
		if step.is_empty() or not bool(step.get("face", false)):
			continue
		var other: String = str(step.get("room", ""))
		var ours: bool = other.is_empty() or float(step.get("ground", step.get("rise", 0.0))) < 0.0
		step["aloft"] = aloft if ours else BakedRooms.flag(catalogue, other, "aloft")

static func build_tree(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var row: Dictionary = DECK_TREE.data["kept" if kept_area(view, catalogue) else "tree"]
	var mesh := NatureMeshes.mesh(str(row["model"]))
	if mesh == null:
		push_warning("RoomTrees: the tree %s of room %s is not loaded" % [row["model"], view.id])
		return
	var foot := tree_foot(view, catalogue, side_grounds(view))
	var size := tree_size(mesh)
	var said: Array = row["trunk"]
	var radius: float = float(said[2]) * size
	var at := trunk_spot(view, radius, bool(row.get("middle", false)))
	if is_nan(at.x):
		return
	var tree := Node3D.new()
	tree.name = TREE_NODE
	tree.position = at
	tree.set_meta(TreeStand.TRUNK, radius)
	view.add_child(tree)
	var around := TypedRead.text(TypedRead.dict(ALOFT.data, "tree_rings"), OverlayKeys.stable_key(catalogue, view.id))
	if not around.is_empty():
		var ring := TreeDeck.piece(around, TreeDeck.mesh_of(MallornFlet.FOLDER + around), Vector3.UP * (TreeDeck.TOP + 0.04))
		if ring != null:
			ring.name = "Ring"
			tree.add_child(ring)
	var stands: float = maxf(foot, float(row["head"]) - float(row["crown"]) * size)
	var middle := Vector3(float(said[0]), 0.0, float(said[1]))
	var turn := Basis(Vector3.UP, atan2(-at.z, at.x) - atan2(-middle.z, middle.x))
	var box := mesh.get_aabb()
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z) + middle
	var model := MeshInstance3D.new()
	model.name = "Whole"
	model.mesh = mesh
	model.transform = Transform3D(turn.scaled(Vector3.ONE * size), Vector3.UP * stands) * Transform3D(Basis.IDENTITY, -base)
	for surface: int in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		var tint: Color = PlantColours.lean(source, view.kit_tint, RegionTint.of(view.region))
		var shaded := model_shade(mesh, surface, tint, view.kit_saturation, float(row["bright"]))
		model.set_surface_override_material(surface, TreeStand.crown_material(shaded, "above" if bool(row["opens"]) else "", mesh, surface))
	model.set_meta("decorative", true)
	tree.add_child(model)
	var core: float = radius * CORE
	var bark := Palette.loose(Palette.shade(null, view.kit_tint * Color(str(row["bark"])), view.kit_saturation, 0.0, Palette.DETAIL_NONE))
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	TerrainDressing.limb(wood, Vector3.UP * foot, Vector3.UP * (stands + CORE_TIP), radius * 1.2, core)
	add_wood(tree, "Core", GpuReadback.made(wood), bark)
	var trunk := MeshInstance3D.new()
	trunk.name = "Trunk"
	trunk.mesh = trunk_piece(mesh, base, float(said[2]) * TRUNK_WIDE, float(row["crown"]))
	trunk.transform = Transform3D(turn.scaled(Vector3(size * BARK_OUT, size, size * BARK_OUT)), Vector3.UP * stands) * Transform3D(Basis.IDENTITY, -base)
	for surface: int in range(trunk.mesh.get_surface_count()):
		var skin := trunk.mesh.surface_get_material(surface) as StandardMaterial3D
		var lit: Color = PlantColours.lean(skin, view.kit_tint, RegionTint.of(view.region))
		trunk.set_surface_override_material(surface, Palette.loose(model_shade(trunk.mesh, surface, lit, view.kit_saturation, float(row["bright"]))))
	trunk.set_meta("decorative", true)
	tree.add_child(trunk)

static func trunk_piece(model: Mesh, base: Vector3, reach: float, crown: float) -> Mesh:
	if model.has_meta(TRUNK_PIECE):
		return model.get_meta(TRUNK_PIECE)
	var piece := ArrayMesh.new()
	for surface: int in range(model.get_surface_count()):
		if is_leaf(model.surface_get_material(surface)):
			continue
		var arrays: Array = GpuReadback.arrays(model, surface).duplicate()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var corners := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			corners = arrays[Mesh.ARRAY_INDEX]
		else:
			corners = PackedInt32Array(range(points.size()))
		var held: PackedInt32Array = joined_to_trunk(points, corners, base, reach, crown)
		if held.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = held
		var cut := SurfaceTool.new()
		cut.create_from_arrays(arrays)
		cut.deindex()
		cut.index()
		GpuReadback.made(cut, piece)
		piece.surface_set_material(piece.get_surface_count() - 1, model.surface_get_material(surface))
	model.set_meta(TRUNK_PIECE, piece)
	return piece

static func is_leaf(material: Material) -> bool:
	var skin := material as BaseMaterial3D
	return skin != null and skin.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

static func joined_to_trunk(points: PackedVector3Array, corners: PackedInt32Array, base: Vector3, reach: float, crown: float) -> PackedInt32Array:
	var first: Dictionary[Vector3, int] = {}
	var root := PackedInt32Array()
	root.resize(points.size())
	for index: int in range(points.size()):
		root[index] = first.get_or_add(points[index].snapped(Vector3.ONE * WELD), index)
	for face: int in range(0, corners.size() - 2, 3):
		var one: int = root_of(root, corners[face])
		for corner: int in range(1, 3):
			var other: int = root_of(root, corners[face + corner])
			root[other] = one
	var counted: Dictionary[int, int] = {}
	for index: int in range(points.size()):
		var out: Vector3 = points[index] - base
		if out.y <= crown and Vector2(out.x, out.z).length() <= reach:
			var part: int = root_of(root, index)
			counted[part] = int(counted.get(part, 0)) + 1
	var trunk: int = -1
	for part: int in counted:
		if trunk < 0 or counted[part] > counted[trunk]:
			trunk = part
	var held := PackedInt32Array()
	for face: int in range(0, corners.size() - 2, 3):
		if root_of(root, corners[face]) == trunk:
			held.append_array(corners.slice(face, face + 3))
	return held

static func root_of(root: PackedInt32Array, index: int) -> int:
	while root[index] != index:
		root[index] = root[root[index]]
		index = root[index]
	return index

static func add_wood(tree: Node3D, part: String, wood: Mesh, material: ShaderMaterial) -> void:
	var inner := MeshInstance3D.new()
	inner.name = part
	inner.mesh = wood
	inner.material_override = material
	inner.set_meta("decorative", true)
	tree.add_child(inner)

static func trunk_taken(view: MapRoomView) -> Array[Vector3]:
	var tree := view.get_node_or_null(TREE_NODE) as Node3D
	if tree == null or not tree.has_meta(TreeStand.TRUNK):
		return []
	return [Vector3(tree.position.x, tree.position.z, float(tree.get_meta(TreeStand.TRUNK)))]

static func is_the_tree(item: Dictionary, read: Callable) -> bool:
	if PropNames.kind_of(str(item["prop"])) != TreeWords.KIND or item["origin"] == "hand":
		return false
	return not TreeWords.is_one(item) or str((read.call(item) as Dictionary)["state"]) != TreeWords.LYING

static func is_climbed(item: Dictionary, read: Callable) -> bool:
	return is_the_tree(item, read) and NamedTrees.leads(item, read)

static func under_a_deck(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	return RectIndex.above(catalogue.layout, view.id).any(func(room: String) -> bool: return BakedRooms.flag(catalogue, room, "aloft"))

static func side_grounds(view: MapRoomView) -> Array[float]:
	var grounds: Array[float] = [NAN, NAN, NAN, NAN]
	for side: int in range(mini(4, view.side_steps.size())):
		var step: Dictionary = view.side_steps[side]
		if bool(step.get("aloft", false)) and float(step.get("ground", step.get("rise", 0.0))) < -1.0:
			grounds[side] = float(step.get("ground", step.get("rise", 0.0)))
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
	var grounds: Array[float] = side_grounds(view)
	if grounds.any(func(ground: float) -> bool: return not is_nan(ground)):
		return tree_ground_height(grounds)
	return -maxi(tree_storeys(view, catalogue), 1) * Grid.LEVEL_HEIGHT

static func model_mesh(piece: String, platform: float) -> Mesh:
	if piece.is_empty() or platform <= 0.0:
		return null
	var source: Mesh = NatureMeshes.mesh(piece)
	if source == null or NatureMeshes.model_path(piece) != PlatformOak.PATH or ModelMeshes.is_stand_in(source):
		return source
	var crown := platform_mesh(source)
	return crown if crown != null else source

static func platform_mesh(source: Mesh) -> ArrayMesh:
	if GraphicsSettings.room_build()["trees"] == "light":
		return null
	var key := "platform_oak:%s:%s" % [source.get_instance_id(), GraphicsSettings.room_build()["level_pixels"]]
	return ModelMeshes.of(key, PlatformOak.build.bind(source, OAK_LEAVES)) as ArrayMesh

static func platform_shell(path: String, scene: PackedScene, found: Array[Array]) -> void:
	if path != PlatformOak.PATH:
		crown_shell(path, scene, found)
		return
	if found.size() != 1 or KitLoad.is_stand_in(scene):
		return
	var original: Array = found[0]
	var crown := platform_mesh(original[0] as Mesh)
	if crown == null:
		return
	var parts := PlatformOak.parts(crown)
	if parts.size() != 2:
		return
	found.clear()
	for i: int in range(parts.size()):
		found.append([parts[i], original[1], crown.surface_get_material(i), original[3]])

static func crown_shell(path: String, scene: PackedScene, found: Array[Array]) -> void:
	if not path.get_file().get_basename() in TreeFoliage.MODELS or KitLoad.is_stand_in(scene):
		return
	for piece: String in ImportedPieces.rows():
		if NatureMeshes.path_of(piece, false) != path:
			continue
		var crown := NatureMeshes.leaf_crown(piece, GraphicsSettings.room_build()["trees"] == "light")
		if crown == null or not crown.has_meta(Palette.CANOPY_CUTOUT):
			return
		var parts := PlatformOak.parts(crown)
		if parts.size() != 2:
			return
		found.clear()
		for i: int in range(parts.size()):
			found.append([parts[i], Transform3D(Basis(Vector3.UP, PI)), crown.surface_get_material(i), ""])
		return

static func model_placed(mesh: Mesh, ground: float, deck: float, platform: float, turn: float) -> Transform3D:
	var size: float = (deck - ground + MODEL_SINK) / platform
	var box: AABB = mesh.get_aabb()
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(0.0, ground - MODEL_SINK, 0.0)) \
		* Transform3D(Basis.IDENTITY, -base)

static func model_shade(mesh: Mesh, surface: int, tint: Color, saturation: float, bright: float = MODEL_BRIGHTER) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, Color(tint.r * bright, tint.g * bright, tint.b * bright), saturation)

static func model_material(mesh: Mesh, surface: int, tint: Color, saturation: float) -> Material:
	var own := model_shade(mesh, surface, tint, saturation)
	if not Palette.is_leaves(mesh, surface):
		return own
	return TreeStand.crown_material(own, "", mesh, surface)

static func build_tree_model(view: MapRoomView, catalogue: MapCatalogue, piece: String, platform: float) -> bool:
	var mesh: Mesh = model_mesh(piece, platform)
	if mesh == null:
		push_warning("RoomTrees: the tree model %s of room %s is not loaded; the room keeps its own tree" % [piece, view.id])
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(0) + ":tree_model").hash()
	var model := MeshInstance3D.new()
	model.name = MODEL_NODE
	model.mesh = mesh
	model.transform = model_placed(mesh, model_ground(view, catalogue), DECK_TOP, platform, rng.randf_range(0.0, TAU))
	for surface: int in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		model.set_surface_override_material(surface, model_material(mesh, surface, PlantColours.lean(source, view.kit_tint, RegionTint.of(view.region)), view.kit_saturation))
	model.set_meta("decorative", true)
	view.add_child(model)
	show_up(view, false)
	return true

static func show_up(view: MapRoomView, inside: bool) -> void:
	var model := view.get_node_or_null(MODEL_NODE) as Node3D
	if model == null:
		return
	model.visible = not inside
	view.remove_meta(StandClear.META)
	for part: String in ["Deck", TREE_NODE]:
		var node := view.get_node_or_null(part) as Node3D
		if node != null:
			node.visible = inside

static func share(below: MapRoomView, shared: bool) -> void:
	var props := below.get_node_or_null(^"Props")
	if props == null:
		return
	for holder: Node in props.get_children():
		if holder.has_meta(CLIMBED) and (holder as Node3D).visible == shared:
			(holder as Node3D).visible = not shared
			below.remove_meta(StandClear.META)

static func views_below(view: MapRoomView, catalogue: MapCatalogue, views: Dictionary[String, MapRoomView]) -> Array[MapRoomView]:
	var found: Array[MapRoomView] = []
	if not view.has_node(TREE_NODE):
		return found
	for id: String in RectIndex.below(catalogue.layout, view.id):
		if views.has(id):
			found.append(views[id])
	return found

static func tree_storeys(view: MapRoomView, catalogue: MapCatalogue) -> int:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = view.cell()
	var frame: StringName = layout.frame_of(view.id)
	var passed: int = 0
	for down: int in range(1, DEEPEST):
		var under := cell - Vector3i(0, 0, down)
		if aloft_at(catalogue, frame, under):
			passed = down
		elif not layout.rooms_at(frame, under).is_empty():
			return down
		elif down > passed + 1:
			break
	return maxi(clampi(cell.z, 0, 2) if frame == MapLayout.WORLD else 0, passed + 1 if passed > 0 else 0)

static func tree_ground_height(grounds: Array[float]) -> float:
	var known: Array[float] = []
	for ground: float in grounds:
		if not is_nan(ground):
			known.append(ground)
	var mean: float = 0.0
	for ground: float in known:
		mean += ground / known.size()
	var weight_total: float = 0.0
	var height: float = 0.0
	for side: int in range(4):
		var ground: float = mean if is_nan(grounds[side]) else grounds[side]
		var weight: float = 1.0 / pow(8.0 + 0.35, 2.0)
		weight_total += weight
		height += weight * ground
	return height / weight_total - 0.25

static func way_spans(view: MapRoomView, side: int) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	var run: float = tangent.x + tangent.z
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if int(anchor.get("border", -1)) != side:
			continue
		var rect: Rect2 = WayShape.stairwell_rect(direction, anchor)
		var from: float = (rect.position.x if side % 2 == 1 else rect.position.y) * run
		var to: float = (rect.end.x if side % 2 == 1 else rect.end.y) * run
		spans.append(Vector2(minf(from, to) - 1.2, maxf(from, to) + 1.2))
	return spans

static func spans_hold(spans: Array[Vector2], at: float) -> bool:
	for span: Vector2 in spans:
		if at >= span.x and at <= span.y:
			return true
	return false
