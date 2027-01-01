class_name ChimneyDepths
extends RefCounted


const FACE_IN: float = 0.3
const FACE_ALONG: float = 3.4
const REACH: float = 80.0
const BAND_UNDER: float = 2.5
const BAND_OVER: float = 28.0
const FACE_ROUGH: float = 2.4
const CUT_HIGH: float = REACH + 1.0
const SPACING: float = 9.5
const LOWEST: float = -140.0
const HIGHEST: float = 160.0
const LAYERS_BY_DETAIL: Dictionary = {"near": 3, "normal": 5, "far": 7}
const LIT_NEAR: float = 30.0
const FADE: float = 70.0
const ROCK := Color(0.40, 0.37, 0.34)
const STONE := Color(0.50, 0.47, 0.43)
const GLOW := Color(1.0, 0.58, 0.32)

static func build(catalogue: MapCatalogue, level: Dictionary, origin: Vector3i) -> Node3D:
	if level.is_empty() or ChimneyLevels.axis_of(catalogue) == null:
		return null
	var axis: Vector2 = level["middle"]
	var floor_y: float = float(level["floor"])
	var core: Dictionary = TypedRead.dict(level, "core")
	var lowest_stone: float = minf(floor_y, TypedRead.num(core, "base", floor_y))
	var node := Node3D.new()
	node.name = "Depths"
	var matte: int = MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE
	var spans: Array[Vector2] = [Vector2(floor_y + BAND_OVER, floor_y + REACH)]
	if core.is_empty():
		spans.push_front(Vector2(floor_y - REACH, lowest_stone - BAND_UNDER))
	for side: int in [-1, 1]:
		var face := MeshInstance3D.new()
		face.name = "Face%s" % ("West" if side < 0 else "East")
		face.mesh = face_mesh(axis, side, spans, floor_y, origin, cuts_of(catalogue, level, axis, side))
		DrawReach.none(face)
		face.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, matte)
		node.add_child(face)
	var count: int = int(LAYERS_BY_DETAIL.get(GraphicsSettings.live_prop_detail(), 5))
	var chosen: Array[Dictionary] = near_layers(layers(catalogue), lowest_stone, floor_y, count)
	if not core.is_empty():
		chosen.assign(chosen.filter(func(layer: Dictionary) -> bool: return float(layer["y"]) > floor_y))
	var boxes: Array[Transform3D] = []
	var box_shades: Array[float] = []
	var mouths: Array[Transform3D] = []
	for layer: Dictionary in chosen:
		if core.is_empty():
			lay(layer, axis, origin, boxes, box_shades, mouths)
		else:
			lay_ledges(layer, axis, origin, boxes, box_shades)
	node.add_child(multi("Stonework", BoxMesh.new(), boxes, box_shades, floor_y, origin, MaterialLibrary.standard(Color.WHITE, 1.0, matte)))
	node.set_meta("layers", chosen.size())
	if not core.is_empty():
		return node
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var dark: Array[float] = []
	dark.resize(mouths.size())
	dark.fill(0.0)
	node.add_child(multi("Mouths", quad, mouths, dark, floor_y, origin, OpeningDark.flat(STONE)))
	var glow := OmniLight3D.new()
	glow.name = "GlowBelow"
	glow.light_color = GLOW
	glow.light_energy = 3.0
	glow.omni_range = REACH * 1.8
	glow.omni_attenuation = 0.8
	glow.shadow_enabled = false
	glow.position = ChimneyShaft.in_window(axis, floor_y - REACH * 0.9, origin)
	node.add_child(glow)
	return node

static func layers(catalogue: MapCatalogue) -> Array[Dictionary]:
	var floors: Array[float] = []
	for level: Dictionary in ChimneyLevels.levels(catalogue):
		var y: float = float(level["floor"])
		if not floors.any(func(f: float) -> bool: return absf(f - y) < 1.0):
			floors.append(y)
	var found: Array[Dictionary] = []
	for y: float in floors:
		found.append({"y": y, "crossing": true, "seed": int(y * 10.0)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 37835
	var y: float = LOWEST
	while y < HIGHEST:
		y += SPACING * rng.randf_range(0.67, 1.33)
		var at: float = y
		if not floors.any(func(f: float) -> bool: return absf(f - at) < SPACING * 0.5):
			found.append({"y": at, "crossing": false, "seed": int(at * 10.0)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	return found

static func near_layers(all: Array[Dictionary], lowest_stone: float, floor_y: float, count: int) -> Array[Dictionary]:
	var under: Array[Dictionary] = []
	var over: Array[Dictionary] = []
	for layer: Dictionary in all:
		var y: float = float(layer["y"])
		if y < lowest_stone - BAND_UNDER:
			under.append(layer)
		elif y > floor_y + BAND_OVER:
			over.append(layer)
	var chosen: Array[Dictionary] = []
	chosen.append_array(under.slice(maxi(0, under.size() - count)))
	chosen.append_array(over.slice(0, count))
	return chosen

static func face_out(axis: Vector2, side: int) -> float:
	var furthest: float = floorf(side * axis.x + ChimneyLevels.REACH)
	return furthest + 0.5 - side * axis.x - FACE_IN

static func lay(layer: Dictionary, axis: Vector2, origin: Vector3i, boxes: Array[Transform3D], shades: Array[float],
		mouths: Array[Transform3D]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(layer["seed"]) * 7919 + 13
	var y: float = float(layer["y"])
	for side: int in [-1, 1]:
		var inward := Vector3(-side, 0.0, 0.0)
		var out: float = face_out(axis, side)
		var face_x: float = axis.x + side * out
		var north: float = axis.y + rng.randf_range(-FACE_ALONG * 0.6, FACE_ALONG * 0.6)
		var at: Vector3 = ChimneyShaft.in_window(Vector2(face_x, north), y, origin)
		if bool(layer["crossing"]):
			var reach: float = rng.randf_range(0.25, 0.7) * out * Grid.SIZE
			boxes.append(Transform3D(Basis.from_scale(Vector3(reach, 1.2, 3.4)), at + inward * reach * 0.5 + Vector3(0.0, -0.6, 0.0)))
			shades.append(1.0)
			boxes.append(Transform3D(Basis.from_scale(Vector3(3.0, 1.0, 2.2)), at + inward * (reach + 1.2) + Vector3(0.0, -1.4, 0.4)))
			shades.append(0.85)
			boxes.append(Transform3D(Basis.from_scale(Vector3(3.0, 3.0, 3.0)), at + inward * 1.4 + Vector3(0.0, -2.6, 0.0)))
			shades.append(0.8)
		var length: float = rng.randf_range(10.0, 30.0)
		var ledge_north: float = axis.y + rng.randf_range(-FACE_ALONG * 0.7, FACE_ALONG * 0.7)
		var ledge: Vector3 = ChimneyShaft.in_window(Vector2(face_x, ledge_north), y + rng.randf_range(-2.0, 2.0), origin)
		var deep: float = rng.randf_range(2.0, 4.0)
		boxes.append(Transform3D(Basis.from_scale(Vector3(deep, 0.7, length)), ledge + inward * deep * 0.5))
		shades.append(0.9)
		for k: int in range(int(length / 8.0)):
			var along: float = (float(k) + 0.5) / maxf(1.0, floorf(length / 8.0)) - 0.5
			boxes.append(Transform3D(Basis.from_scale(Vector3(0.8, 1.4, 0.7)), ledge + inward * 0.4 + Vector3(0.0, -1.0, along * length)))
			shades.append(0.75)
		if rng.randf() < 0.55:
			var mouth: Vector3 = ledge + inward * 0.15 + Vector3(0.0, 2.6, rng.randf_range(-length * 0.4, length * 0.4))
			var turn := Basis(Vector3.UP, -side * PI * 0.5)
			mouths.append(Transform3D(turn.scaled(Vector3(rng.randf_range(2.4, 3.6), rng.randf_range(3.6, 4.8), 1.0)), mouth))
		if rng.randf() < 0.3:
			var steps: int = 9
			var run: float = rng.randf_range(1.2, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0)
			for s: int in range(steps):
				var step: Vector3 = ledge + inward * 0.6 + Vector3(0.0, 0.8 * float(s + 1), run * float(s + 1) + length * 0.5 * signf(run))
				boxes.append(Transform3D(Basis.from_scale(Vector3(1.2, 0.35, absf(run) + 0.1)), step))
				shades.append(0.85)

static func lay_ledges(layer: Dictionary, axis: Vector2, origin: Vector3i, boxes: Array[Transform3D], shades: Array[float]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(layer["seed"]) * 7919 + 13
	for side: int in [-1, 1]:
		var length: float = rng.randf_range(10.0, 30.0)
		var deep: float = rng.randf_range(2.0, 4.0)
		var north: float = axis.y + rng.randf_range(-FACE_ALONG * 0.7, FACE_ALONG * 0.7)
		var at: Vector3 = ChimneyShaft.in_window(Vector2(axis.x + side * face_out(axis, side), north), float(layer["y"]), origin)
		boxes.append(Transform3D(Basis.from_scale(Vector3(deep, 0.7, length)), at + Vector3(-side * deep * 0.5, 0.0, 0.0)))
		shades.append(0.9)

static func multi(title: String, mesh: Mesh, places: Array[Transform3D], shades: Array[float], floor_y: float, origin: Vector3i,
		material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in range(places.size()):
		many.set_instance_transform(i, places[i])
		var shade: float = shades[i] * fade(places[i].origin.y + RectIndex.units(origin).y, floor_y)
		many.set_instance_color(i, Color(STONE.r * shade, STONE.g * shade, STONE.b * shade))
	var node: MultiMeshInstance3D = DrawReach.batch(many, FarLevels.bias_of(places))
	node.name = title
	DrawReach.none(node)
	node.material_override = material
	return node

static func fade(y: float, floor_y: float) -> float:
	var apart: float = maxf(absf(y - floor_y) - LIT_NEAR, 0.0)
	return clampf(1.0 - apart / FADE, 0.05, 1.0)

static func cuts_of(catalogue: MapCatalogue, level: Dictionary, axis: Vector2, side: int) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	var layout: MapLayout = catalogue.layout
	var face_x: float = axis.x + side * face_out(axis, side)
	for y: int in range(floori(axis.y - FACE_ALONG), ceili(axis.y + FACE_ALONG) + 1):
		for x: int in range(floori(face_x - 1.5), ceili(face_x + 1.5) + 1):
			for storey: int in ChimneyLevels.storeys_of(level):
				for other: Variant in layout.rooms_at(level["frame"], Vector3i(x, y, storey)):
					var r: Rect2 = layout.rect_of(str(other))
					if r.position.x - 0.6 <= face_x and r.end.x + 0.6 >= face_x:
						cuts.append(Vector2(r.position.y - 0.4, r.end.y + 0.4))
	return cuts

static func face_mesh(axis: Vector2, side: int, spans: Array[Vector2], floor_y: float, origin: Vector3i, cuts: Array[Vector2] = []) -> Mesh:
	var noise := FastNoiseLite.new()
	noise.seed = 22
	noise.frequency = 0.05
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along: int = 18
	var reach: float = face_out(axis, side)
	for span: Vector2 in spans:
		var rings: int = maxi(2, ceili((span.y - span.x) / 4.0))
		for r: int in range(rings):
			for k: int in range(along):
				var corners: Array[Vector3] = []
				var colours: Array[Color] = []
				var mid_north: float = axis.y + lerpf(-FACE_ALONG, FACE_ALONG, (float(k) + 0.5) / along)
				var mid_y: float = lerpf(span.x, span.y, (float(r) + 0.5) / rings)
				if absf(mid_y - floor_y) < CUT_HIGH and cuts.any(func(cut: Vector2) -> bool: return mid_north >= cut.x and mid_north <= cut.y):
					continue
				for pair: Vector2i in [Vector2i(k, r), Vector2i(k + 1, r), Vector2i(k + 1, r + 1), Vector2i(k, r + 1)]:
					var north: float = axis.y + lerpf(-FACE_ALONG, FACE_ALONG, float(pair.x) / along)
					var y: float = lerpf(span.x, span.y, float(pair.y) / rings)
					var out: float = noise.get_noise_2d(north * Grid.SIZE, y) * FACE_ROUGH + noise.get_noise_2d(north * Grid.SIZE * 3.0, y * 3.0) * 0.8
					var bow: float = pow(absf(float(pair.x) / along * 2.0 - 1.0), 2.0) * 0.2
					corners.append(ChimneyShaft.in_window(Vector2(axis.x + side * (reach + bow) + side * out / Grid.SIZE, north), y, origin))
					var shade: float = fade(y, floor_y) * (0.85 + 0.15 * noise.get_noise_2d(north * 40.0, y * 2.0))
					colours.append(Color(ROCK.r * shade, ROCK.g * shade, ROCK.b * shade))
				var order: Array = [0, 1, 2, 0, 2, 3] if side > 0 else [0, 3, 2, 0, 2, 1]
				for t: int in order:
					tool.set_color(colours[t])
					tool.add_vertex(corners[t])
	tool.generate_normals()
	return GpuReadback.made(tool)
