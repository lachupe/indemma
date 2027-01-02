class_name ChimneyShaft
extends WindowHook


const TOWER_PIECE: String = "moria_durins_chimney_tower"
const SECTION: float = 7.2
const TOWER_UNDER: float = 36.0
const TOWER_OVER: float = 64.0
const TOWER_LIT: float = 18.0
const TOWER_DIM_REACH: float = 50.0
const TOWER_STONE := Color(0.50, 0.48, 0.45)
const CORE_WALL_OUT: float = 0.0
const CORE_WALL_OUT_NOISE: float = 0.4
const WALL_TOP: float = 0.3
const WALL_DEPTH: float = 30.0
const WALL_RING: float = 4.0
const WALL_ALONG: float = 2.0
const WALL_OUT: float = 1.2
const WALL_OUT_NOISE: float = 3.0
const WALL_ROUGH: float = 1.4
const SHADE_TOP: float = 0.5
const LIP_IN: float = 1.0
const LIP_IN_NOISE: float = 3.5
const LIP_RISE: float = 0.6
const LIP_RISE_NOISE: float = 2.2
const LIP_BACK: float = 9.0
const SHADE_FOOT: float = 0.0
const ROCK := Color(0.42, 0.39, 0.35)

class Rim extends RefCounted:
	var points := PackedVector2Array()
	var rises := PackedFloat32Array()

var level: Dictionary = {}
var tower: Node3D
var walls: MeshInstance3D
var depths: Node3D
var _key: String = ""
var _asked: Array = []
var _stands: bool = false

func _init() -> void:
	name = "ChimneyShaft"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"world.chimney_shaft")
	process_frame_work(_delta)
	FrameBudget.end(&"world.chimney_shaft")

func process_frame_work(_delta: float) -> void:
	var window: MapWindow = attached
	if window == null:
		return
	follow(window)

func follow(window: MapWindow) -> void:
	var catalogue: MapCatalogue = window.catalogue
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(window.current):
		visible = false
		return
	var layout: MapLayout = catalogue.layout
	var asked: Array = [catalogue.get_instance_id(), layout.get_instance_id(), layout.version, layout.places.version,
		window.current, window.active_frame, window.origin]
	if asked != _asked:
		_asked = asked
		_stands = ask(window, catalogue, layout)
	visible = _stands and window.details_shown

func ask(window: MapWindow, catalogue: MapCatalogue, layout: MapLayout) -> bool:
	var storey: int = layout.storey_of(window.current)
	var found: Array[Dictionary] = ChimneyLevels.on_storey(catalogue, window.active_frame, storey)
	if found.is_empty() or layout.frame_of(window.current) != window.active_frame or BakedRooms.flag(catalogue, window.current, "spiral"):
		return false
	var key: String = "%s|%d|%s|%d" % [window.active_frame, storey, window.origin, layout.version]
	if key != _key:
		_key = key
		if window.overlay != null:
			tint_cores(found, catalogue, window.overlay)
		build(catalogue, found, window.origin)
	return true

static func tint_cores(found: Array[Dictionary], catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	for entry: Dictionary in found:
		if entry.has("core"):
			var core: Dictionary = entry["core"]
			core["tint"] = Palette.for_room(overlay.resolve(catalogue, TypedRead.text(core, "room")))[0]

static func in_window(at: Vector2, height: float, origin: Vector3i) -> Vector3:
	return Vector3(at.x * Grid.SIZE, height, -at.y * Grid.SIZE) - RectIndex.units(origin)

func see_past(camera: Camera3D, focus: Vector3, see_through: bool) -> void:
	if tower == null:
		return
	var eye: Vector3 = camera.get_camera_transform().origin
	if level.has("core"):
		ChimneyPier.open(tower, see_through and visible and ChimneyPier.hides(tower, eye, focus))
		return
	fade_tower(tower, see_through and visible and SightCone.Model.covers_figure(tower.get_children(), eye, focus))

static func fade_tower(node: Node3D, faded: bool) -> void:
	var worn: bool = node.get_meta("faded", false)
	if worn == faded:
		return
	node.set_meta("faded", faded)
	for child: Node in node.get_children():
		var part: MeshInstance3D = child as MeshInstance3D
		if part.has_meta("dim"):
			var dim: Material = part.get_meta("dim")
			part.material_override = PieceSurfaces.translucent_copy(dim) if faded else dim
			continue
		var looks: Array[Material] = node.get_meta("looks")
		for s: int in range(looks.size()):
			part.set_surface_override_material(s, PieceSurfaces.translucent_copy(looks[s]) if faded else looks[s])

func build(catalogue: MapCatalogue, found: Array[Dictionary], origin: Vector3i) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	level = {}
	tower = null
	walls = null
	depths = null
	for entry: Dictionary in found:
		if bool(entry["tower"]) and tower == null:
			level = entry
			tower = build_tower(entry, origin)
			add_child(tower)
			depths = ChimneyDepths.build(catalogue, entry, origin)
			if depths != null:
				add_child(depths)
		var made: MeshInstance3D = ChimneyChasm.build(catalogue, entry, origin) if entry.has("core") else build_walls(catalogue, entry, origin)
		if made != null:
			if not entry.has("core"):
				made.name = "Walls" if walls == null else "Walls%d" % get_child_count()
			add_child(made)
			if walls == null:
				walls = made
	if level.is_empty() and not found.is_empty():
		level = found[0]

static func build_tower(found: Dictionary, origin: Vector3i) -> Node3D:
	if found.has("core"):
		return ChimneyPier.build(TypedRead.dict(found, "core"), float(found["floor"]), origin)
	var node := Node3D.new()
	node.name = "Tower"
	var floor_y: float = float(found["floor"])
	node.position = in_window(found["middle"], 0.0, origin)
	var mesh: Mesh = NatureMeshes.mesh(TOWER_PIECE)
	if mesh == null:
		return node
	var scale: float = NatureKit.scale_for(TOWER_PIECE, SECTION)
	var looks: Array[Material] = matte_looks(mesh)
	var first: int = floori((floor_y - TOWER_UNDER) / SECTION)
	var last: int = ceili((floor_y + TOWER_OVER) / SECTION)
	for k: int in range(first, last):
		var part := MeshInstance3D.new()
		part.name = "Section%d" % k
		part.mesh = mesh
		DrawReach.none(part)
		var bottom: float = k * SECTION
		part.transform = Transform3D(Basis(Vector3.UP, posmod(k, 4) * PI * 0.5).scaled(Vector3.ONE * scale),
			Vector3(0.0, bottom, 0.0))
		var dim: float = dim_at(bottom + SECTION * 0.5 - floor_y)
		if dim < 1.0:
			part.material_override = MaterialLibrary.standard(Color(TOWER_STONE.r * dim, TOWER_STONE.g * dim, TOWER_STONE.b * dim), 1.0, MaterialLibrary.NO_FOG | MaterialLibrary.MATTE)
			part.set_meta("dim", part.material_override)
		else:
			for s: int in range(looks.size()):
				part.set_surface_override_material(s, looks[s])
		node.add_child(part)
	node.set_meta("sections", last - first)
	node.set_meta("looks", looks)
	return node

static func dim_at(from_floor: float) -> float:
	return clampf(1.0 - maxf(absf(from_floor) - TOWER_LIT, 0.0) / TOWER_DIM_REACH, 0.22, 1.0)

static func matte_looks(mesh: Mesh) -> Array[Material]:
	var looks: Array[Material] = []
	for s: int in range(mesh.get_surface_count()):
		var own: Material = mesh.surface_get_material(s)
		if own is BaseMaterial3D:
			var made: BaseMaterial3D = (own as BaseMaterial3D).duplicate() as BaseMaterial3D
			made.roughness = 1.0
			made.metallic = 0.0
			made.metallic_specular = 0.0
			made.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			made.roughness_texture = null
			made.metallic_texture = null
			looks.append(made)
		else:
			looks.append(MaterialLibrary.standard(TOWER_STONE, 1.0, MaterialLibrary.MATTE))
	return looks

static func rock_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 1399634
	noise.frequency = 0.08
	return noise

static func rims(catalogue: MapCatalogue, found: Dictionary) -> Array[Rim]:
	var made: Array[Rim] = []
	var cells: Array[Vector2i] = ChimneyLevels.outline_cells(catalogue, found)
	var layout: MapLayout = catalogue.layout
	var occupied: Dictionary = {}
	var storeys: Array[int] = ChimneyLevels.storeys_of(found)
	for cell: Vector2i in cells:
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var near := Vector2i(cell.x + dx, cell.y + dy)
				if not near in cells and storeys.any(func(z: int) -> bool: return not layout.rooms_at(found["frame"], Vector3i(near.x, near.y, z)).is_empty()):
					occupied[near] = true
	var set_back := Vector2(CORE_WALL_OUT, CORE_WALL_OUT_NOISE) if found.has("core") else Vector2(WALL_OUT, WALL_OUT_NOISE)
	var noise: FastNoiseLite = rock_noise()
	for loop: PackedVector2Array in outline_loops(cells):
		made.append(wander(loop, noise, occupied, set_back))
	return made

static func build_walls(catalogue: MapCatalogue, found: Dictionary, origin: Vector3i) -> MeshInstance3D:
	var noise: FastNoiseLite = rock_noise()
	var floor_y: float = float(found["floor"])
	var top: float = floor_y - WALL_TOP
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: int = 0
	for rim: Rim in rims(catalogue, found):
		var points: PackedVector2Array = rim.points
		var rises: PackedFloat32Array = rim.rises
		var rings: int = ceili(WALL_DEPTH / WALL_RING)
		var count: int = points.size()
		for r: int in range(rings):
			for i: int in range(count):
				var j: int = (i + 1) % count
				var corners: Array[Vector3] = []
				var shades: Array[float] = []
				for pair: Vector2i in [Vector2i(i, r), Vector2i(j, r), Vector2i(j, r + 1), Vector2i(i, r + 1)]:
					var depth: float = minf(pair.y * WALL_RING, WALL_DEPTH)
					var height: float = floor_y + rises[pair.x] if pair.y == 0 else top - depth
					var p: Vector2 = points[pair.x]
					var push: float = noise.get_noise_3d(p.x * 3.0, depth * 0.35, p.y * 3.0) * WALL_ROUGH
					var normal: Vector2 = outward(points, pair.x)
					var at: Vector2 = p + normal * push / Grid.SIZE
					corners.append(in_window(at, height, origin))
					shades.append(lerpf(SHADE_TOP, SHADE_FOOT, pow(depth / WALL_DEPTH, 0.6)))
				for t: int in [0, 1, 2, 0, 2, 3]:
					tool.set_color(Color(ROCK.r * shades[t], ROCK.g * shades[t], ROCK.b * shades[t]))
					tool.add_vertex(corners[t])
				made += 2
		for i: int in range(count):
			var j: int = (i + 1) % count
			var quad: Array[Vector3] = []
			for k: int in [i, j]:
				quad.append(in_window(points[k], floor_y + rises[k], origin))
			for k: int in [j, i]:
				quad.append(in_window(points[k] + outward(points, k) * LIP_BACK / Grid.SIZE, floor_y + rises[k], origin))
			for t: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(Color(ROCK.r * SHADE_TOP, ROCK.g * SHADE_TOP, ROCK.b * SHADE_TOP))
				tool.add_vertex(quad[t])
			made += 2
		ChimneyChasm.add_bottom(tool, points, top - WALL_DEPTH, origin)
		made += 2
	if made == 0:
		return null
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "Walls"
	node.mesh = GpuReadback.made(tool)
	DrawReach.none(node)
	node.material_override = walls_material()
	return node

static func walls_material() -> Material:
	return MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF | MaterialLibrary.NO_FOG | MaterialLibrary.MATTE)

static func warm_drawn() -> Array[Dictionary]:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.DOWN]:
		tool.set_color(ROCK)
		tool.add_vertex(at)
	tool.generate_normals()
	var walls := MeshInstance3D.new()
	walls.mesh = GpuReadback.made(tool)
	walls.material_override = walls_material()
	return [{"piece": build_tower({"floor": 0.0, "middle": Vector2.ZERO}, Vector3i.ZERO)}, {"piece": walls}]

static func outward(points: PackedVector2Array, i: int) -> Vector2:
	var count: int = points.size()
	var along: Vector2 = points[(i + 1) % count] - points[(i - 1 + count) % count]
	return Vector2(along.y, -along.x).normalized()

static func wander(loop: PackedVector2Array, noise: FastNoiseLite, occupied: Dictionary, set_back: Vector2) -> Rim:
	var step: float = WALL_ALONG / Grid.SIZE
	var dense := PackedVector2Array()
	for i: int in range(loop.size()):
		var a: Vector2 = loop[i]
		var b: Vector2 = loop[(i + 1) % loop.size()]
		var pieces: int = maxi(1, ceili(a.distance_to(b) / step))
		for k: int in range(pieces):
			dense.append(a.lerp(b, float(k) / pieces))
	var pushed := PackedVector2Array()
	var rises := PackedFloat32Array()
	for i: int in range(dense.size()):
		var p: Vector2 = dense[i]
		var normal: Vector2 = outward(dense, i)
		var probe: Vector2 = p + normal * 0.3
		var roomed: bool = occupied.has(Vector2i(roundi(probe.x), roundi(probe.y)))
		var n: float = noise.get_noise_2d(p.x * 9.0, p.y * 9.0) * 0.5 + 0.5
		if roomed:
			pushed.append(p + normal * (set_back.x + n * set_back.y) / Grid.SIZE)
			rises.append(-WALL_TOP)
		else:
			pushed.append(p - normal * (LIP_IN + n * LIP_IN_NOISE) / Grid.SIZE)
			rises.append(LIP_RISE + (noise.get_noise_2d(p.x * 23.0 + 40.0, p.y * 23.0) * 0.5 + 0.5) * LIP_RISE_NOISE)
	for _pass: int in range(2):
		var smooth := PackedVector2Array()
		var lifted := PackedFloat32Array()
		for i: int in range(pushed.size()):
			var j: int = (i + 1) % pushed.size()
			smooth.append(pushed[i].lerp(pushed[j], 0.25))
			smooth.append(pushed[i].lerp(pushed[j], 0.75))
			lifted.append(lerpf(rises[i], rises[j], 0.25))
			lifted.append(lerpf(rises[i], rises[j], 0.75))
		pushed = smooth
		rises = lifted
	var rim := Rim.new()
	rim.points = pushed
	rim.rises = rises
	return rim

static func outline_loops(cells: Array[Vector2i]) -> Array[PackedVector2Array]:
	var inside: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		inside[cell] = true
	var edges: Dictionary[Vector2i, Array] = {}
	for cell: Vector2i in cells:
		var c := cell * 2
		var sides: Array = [[Vector2i(0, -1), c + Vector2i(-1, -1), c + Vector2i(1, -1)],
			[Vector2i(1, 0), c + Vector2i(1, -1), c + Vector2i(1, 1)],
			[Vector2i(0, 1), c + Vector2i(1, 1), c + Vector2i(-1, 1)],
			[Vector2i(-1, 0), c + Vector2i(-1, 1), c + Vector2i(-1, -1)]]
		for side: Array in sides:
			if inside.has(cell + (side[0] as Vector2i)):
				continue
			var start: Vector2i = side[1]
			if not edges.has(start):
				edges[start] = []
			edges[start].append(side[2])
	var loops: Array[PackedVector2Array] = []
	while not edges.is_empty():
		var first: Vector2i = edges.keys()[0]
		var loop := PackedVector2Array()
		var at: Vector2i = first
		var guard: int = 0
		while guard < 10000:
			guard += 1
			loop.append(Vector2(at) * 0.5)
			var ends: Array = edges[at]
			var next: Vector2i = ends.pop_back()
			if ends.is_empty():
				edges.erase(at)
			at = next
			if at == first or not edges.has(at):
				break
		if loop.size() >= 3:
			loops.append(loop)
	return loops
