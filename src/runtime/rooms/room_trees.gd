class_name RoomTrees
extends RefCounted

const DECK_WOOD := Color(0.48, 0.38, 0.27)
const PLANKS: String = "res://assets/props/ambientcg-planks/weathered_deck_planks_"
const TILE: float = 4.8
const DECK_TINT := Color(0.95, 0.84, 0.7)
const THICK: float = 0.12

static func build_deck(view: MapRoomView) -> void:
	var hole := Rect2()
	if "down" in view.vertical_exits:
		hole = RoomExits.stair_hole(view)
	var deck: MeshInstance3D = deck_node(hole, view.kit_tint, view.kit_saturation)
	deck.set_meta("opaque_material", deck.material_override)
	deck.set_meta("decorative", true)
	view.add_child(deck)

static func deck_node(hole: Rect2, tint: Color, saturation: float) -> MeshInstance3D:
	var half: float = Grid.SIZE * 0.5 - 0.05
	var floor_rect := Rect2(-half, -half, half * 2.0, half * 2.0)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Rect2 in deck_pieces(floor_rect, hole):
		add_slab(surface, piece)
	surface.generate_normals()
	surface.generate_tangents()
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	deck.mesh = GpuReadback.made(surface)
	var source: StandardMaterial3D = planks_source()
	deck.material_override = Palette.shade(source, tint * (DECK_TINT if source != null else DECK_WOOD), saturation, 0.0,
		Palette.DETAIL_NONE)
	return deck

static func warm_drawn() -> Array[Dictionary]:
	return [{"piece": deck_node(Rect2(), Color.WHITE, Palette.SATURATION)}]

static func deck_pieces(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	if not hole.has_area():
		return [whole]
	return RectCut.less(whole, hole).filter(func(r: Rect2) -> bool: return r.size.x >= 0.2 and r.size.y >= 0.2)

static func add_slab(surface: SurfaceTool, rect: Rect2) -> void:
	var top: float = 0.13
	var bottom: float = top - THICK
	var x0: float = rect.position.x
	var x1: float = rect.end.x
	var z0: float = rect.position.y
	var z1: float = rect.end.y
	quad(surface, [Vector3(x0, top, z0), Vector3(x1, top, z0), Vector3(x1, top, z1), Vector3(x0, top, z1)])
	quad(surface, [Vector3(x0, top, z1), Vector3(x1, top, z1), Vector3(x1, bottom, z1), Vector3(x0, bottom, z1)])
	quad(surface, [Vector3(x1, top, z0), Vector3(x0, top, z0), Vector3(x0, bottom, z0), Vector3(x1, bottom, z0)])
	quad(surface, [Vector3(x1, top, z1), Vector3(x1, top, z0), Vector3(x1, bottom, z0), Vector3(x1, bottom, z1)])
	quad(surface, [Vector3(x0, top, z0), Vector3(x0, top, z1), Vector3(x0, bottom, z1), Vector3(x0, bottom, z0)])

static func quad(surface: SurfaceTool, corners: Array[Vector3]) -> void:
	for at: int in [0, 1, 2, 0, 2, 3]:
		var c: Vector3 = corners[at]
		surface.set_uv(Vector2(c.z + c.y, c.x + c.y) / TILE)
		surface.add_vertex(c)

static func planks_source() -> StandardMaterial3D:
	if not ResourceLoader.exists(PLANKS + "albedo.jpg"):
		return null
	var normal: Texture2D = load(PLANKS + "normal.jpg") as Texture2D if ResourceLoader.exists(PLANKS + "normal.jpg") else null
	return MaterialLibrary.textured("deck_planks", load(PLANKS + "albedo.jpg") as Texture2D, normal)

const TREE_BARK := Color(0.42, 0.33, 0.24)

static func mark_tree_steps(steps: Array[Dictionary], catalogue: MapCatalogue, aloft: bool) -> void:
	for step: Dictionary in steps:
		if step.is_empty() or not bool(step.get("face", false)):
			continue
		var other: String = str(step.get("room", ""))
		var ours: bool = other.is_empty() or float(step.get("ground", step.get("rise", 0.0))) < 0.0
		step["aloft"] = aloft if ours else BakedRooms.flag(catalogue, other, "aloft")

static func build_tree(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(0) + ":tree").hash()
	var grounds: Array[float] = side_grounds(view)
	var raised: bool = grounds.any(func(ground: float) -> bool: return not is_nan(ground))
	var foot: float = 0.0
	var storeys: int = tree_storeys(view, catalogue)
	if raised:
		foot = tree_ground_height(grounds) - 0.4
	else:
		foot = -storeys * Grid.LEVEL_HEIGHT - 1.2
	var bark: ShaderMaterial = Palette.shade(null, view.kit_tint * TREE_BARK, view.kit_saturation, 0.0, Palette.DETAIL_NONE)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fork := Vector3(NAN, 0.0, NAN)
	if raised and foot < -2.4:
		for spot: Vector2 in [Vector2.ZERO, Vector2(2.6, 2.6), Vector2(-2.6, 2.6), Vector2(2.6, -2.6), Vector2(-2.6, -2.6)]:
			if not RoomExits.in_stairwell(view, Vector3(spot.x, 0.0, spot.y), 1.5):
				fork = Vector3(spot.x, -1.4, spot.y)
				break
	var central: bool = not is_nan(fork.x)
	if central:
		TerrainDressing.limb(wood, Vector3(fork.x, foot, fork.z), fork, 1.05, 0.8)
		for root: int in range(5):
			var turn: float = root * TAU / 5.0 + rng.randf_range(-0.3, 0.3)
			var out := Vector3(cos(turn), 0.0, sin(turn))
			TerrainDressing.limb(wood, Vector3(fork.x, foot + 0.9, fork.z) + out * 0.5, Vector3(fork.x, foot + 0.1, fork.z) + out * rng.randf_range(1.8, 2.5), 0.42, 0.1)
	var corners: Array[Vector3] = [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	var tops: Array[Vector3] = []
	var trunk := Vector3(NAN, 0.0, NAN)
	if not central:
		for corner: Vector3 in corners:
			var at: Vector3 = corner * 5.7
			if tree_clear(view, [at + Vector3.UP * foot, at + Vector3.UP * (4.4 + 1.6)]) and not RoomExits.in_stairwell(view, at, 1.6):
				trunk = at
				break
		if is_nan(trunk.x):
			return
		TerrainDressing.limb(wood, trunk + Vector3.UP * foot, trunk + Vector3.UP * (4.4 + 1.8), 0.95, 0.5)
		for root: int in range(4):
			var turn: float = root * TAU / 4.0 + rng.randf_range(-0.4, 0.4)
			var out := Vector3(cos(turn), 0.0, sin(turn))
			TerrainDressing.limb(wood, trunk + Vector3.UP * (foot + 0.9) + out * 0.5, trunk + Vector3.UP * (foot + 0.1) + out * rng.randf_range(1.2, 1.7), 0.36, 0.1)
	for corner: Vector3 in corners:
		var under: Vector3 = corner * 6.6 + Vector3.DOWN * 0.3
		var bend: Vector3 = corner * rng.randf_range(7.4, 7.8) + Vector3.UP * rng.randf_range(1.8, 2.4)
		var top: Vector3 = corner * rng.randf_range(8.4, 8.9) + Vector3.UP * (4.4 + rng.randf_range(0.2, 0.8))
		var twig: Vector3 = corner * 9.6 + Vector3.UP * (4.4 + 1.6)
		if central:
			if not tree_clear(view, [fork, under, bend, top]):
				continue
			TerrainDressing.limb(wood, fork, under, 0.62, 0.46)
			TerrainDressing.limb(wood, under, bend, 0.46, 0.36)
			TerrainDressing.limb(wood, bend, top, 0.36, 0.2)
		elif trunk.x * corner.x > 0.0 and trunk.z * corner.z > 0.0:
			top = trunk + Vector3.UP * (4.4 + 1.8)
		else:
			var along: bool = absf(trunk.x - corner.x * 5.7) < 0.1 or absf(trunk.z - corner.z * 5.7) < 0.1
			if foot < -1.5:
				var from: Vector3 = trunk + Vector3.UP * -1.0
				if not tree_clear(view, [from, under, bend, top]):
					continue
				TerrainDressing.limb(wood, from, under, 0.5, 0.36)
				TerrainDressing.limb(wood, under, bend, 0.36, 0.28)
				TerrainDressing.limb(wood, bend, top, 0.28, 0.16)
			elif along:
				var from: Vector3 = trunk + Vector3.UP * 3.4
				if not tree_clear(view, [from, top]):
					continue
				TerrainDressing.limb(wood, from, top, 0.34, 0.16)
			else:
				continue
		tops.append(top)
		if tree_clear(view, [top, twig]):
			TerrainDressing.limb(wood, top, twig, 0.18, 0.07)
	if central:
		for side: int in range(4):
			var mid: Vector3 = view.normals[side] * 7.2 + Vector3.DOWN * 0.35
			if tree_clear(view, [fork, mid]):
				TerrainDressing.limb(wood, fork, mid, 0.38, 0.12)
	if tops.is_empty() and not central:
		return
	var tree := MeshInstance3D.new()
	tree.name = "Tree"
	tree.mesh = GpuReadback.made(wood)
	tree.material_override = bark
	tree.set_meta("opaque_material", bark)
	tree.set_meta("decorative", true)
	view.add_child(tree)

static func side_grounds(view: MapRoomView) -> Array[float]:
	var grounds: Array[float] = [NAN, NAN, NAN, NAN]
	for side: int in range(mini(4, view.side_steps.size())):
		var step: Dictionary = view.side_steps[side]
		if bool(step.get("aloft", false)) and float(step.get("ground", step.get("rise", 0.0))) < -1.0:
			grounds[side] = float(step.get("ground", step.get("rise", 0.0)))
	return grounds

const MODEL_NODE: String = "TreeModel"
const DECK_TOP: float = 0.13
const MODEL_SINK: float = 0.3
const MODEL_BRIGHTER: float = 1.6

static func model_ground(view: MapRoomView, catalogue: MapCatalogue) -> float:
	var grounds: Array[float] = side_grounds(view)
	if grounds.any(func(ground: float) -> bool: return not is_nan(ground)):
		return tree_ground_height(grounds)
	return -maxi(tree_storeys(view, catalogue), 1) * Grid.LEVEL_HEIGHT

static func model_mesh(piece: String, platform: float) -> Mesh:
	return NatureMeshes.mesh(piece) if not piece.is_empty() and platform > 0.0 else null

static func model_placed(mesh: Mesh, ground: float, deck: float, platform: float, turn: float) -> Transform3D:
	var size: float = (deck - ground + MODEL_SINK) / platform
	var box: AABB = mesh.get_aabb()
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(0.0, ground - MODEL_SINK, 0.0)) \
		* Transform3D(Basis.IDENTITY, -base)

static func model_shade(mesh: Mesh, surface: int, tint: Color, saturation: float) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, Color(tint.r * MODEL_BRIGHTER, tint.g * MODEL_BRIGHTER, tint.b * MODEL_BRIGHTER), saturation)

static func model_material(mesh: Mesh, surface: int, tint: Color, saturation: float) -> Material:
	return TreeStand.crown_material(model_shade(mesh, surface, tint, saturation), "", mesh, surface)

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
	var deck := view.get_node_or_null("Deck") as Node3D
	if deck != null:
		deck.visible = inside

static func tree_clear(view: MapRoomView, points: Array) -> bool:
	for i: int in range(points.size()):
		var a: Vector3 = points[i]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			if RoomExits.in_stairwell(view, a.lerp(b, t), 0.7):
				return false
	return true

static func tree_storeys(view: MapRoomView, catalogue: MapCatalogue) -> int:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = view.cell()
	var frame: StringName = layout.frame_of(view.id)
	for down: int in range(1, 3):
		if not layout.rooms_at(frame, cell - Vector3i(0, 0, down)).is_empty():
			return down
	return clampi(cell.z, 0, 2) if frame == MapLayout.WORLD else 0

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
