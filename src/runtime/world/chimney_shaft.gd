class_name ChimneyShaft
extends WindowHook

# Durin's Chimney as one open shaft, built in code (MAPEDIT.22; the user's answers of 2026-10-15: the Chimney's rooms
# "laid round ONE vast open shaft at their own heights ... and the tower drawn ONCE in the shaft's middle, seen from
# every level"; "may be schematics, to improve later"). docs/current/map-layout.md, "Named places" has the rooms.
#
# The Chimney's eighteen rooms stand where Pandora's map stands them in Moria's frame (data/overlays/pandora.json; the
# user's rule: Pandora's layout and heights), seven groups on nine storeys in a band a few cells wide, with Moria's
# other rooms crowded round them on every storey. No one straight column of that frame is free on all of them, and
# the window draws an instance's storeys one at a time (Moria shows nothing below: StoreyRead.below_shown()). So the shaft
# is drawn for the storey the body is on, each storey with its own point for the tower (ChimneyLevels, a point chosen from
# that level's words among its free cells; the planks, the stair's remnant and the arch, joined by walking, share
# one): from any level one shaft is seen, its tower once in its middle, rising out of the depth and up into the dark.
# What a storey's point is depends on the storey alone, never on the room the body is in, so that the surround made
# for a storey and kept (InstanceSurround) and this agree.
#
# What is drawn, with the body on a storey of the Chimney (whichever room of Moria it is in):
#   - the pocket: the cells of the storey within REACH of the tower's point that no room stands on, cut out of the
#     instance's rock as holes (ChimneyLevels.holes_for(), InstanceSurround.gather_end()): the void at the body's level;
#   - the walls: the outline of the pocket and of the storey's bridges, made to wander (resampled, pushed out under the
#     rooms round it by noise, smoothed: never a cell's edge) and hung from just under the floors down into the dark,
#     darker the deeper (as ShaftLiner's curtain, for one place: the frame-wide liner its header leaves for later);
#   - the tower: the one model's sections (data/props/rules.json `chimney_tower`'s piece) stood on one another from
#     TOWER_UNDER under the level to TOWER_OVER over it, their joins at fixed heights of the frame so that the tower
#     does not move up or down from level to level, the sections further from the level darker.
# Nothing is drawn over the level but the tower: the dark overhead is the rooms' own (`ceiling_unseen`), and walls
# there would stand between the play camera and the body. The other levels' bridges are not drawn (Discovery hides an
# unentered room; the minimap stays the truth).

## The tower: its piece, a section's height, and how far under and over the level it runs; how far from the level a
## section keeps its own look, and the darkest a section gets.
const TOWER_PIECE: String = "moria_durins_chimney_tower"
const SECTION: float = 7.2
const TOWER_UNDER: float = 36.0
const TOWER_OVER: float = 64.0
const TOWER_LIT: float = 18.0
const TOWER_DIM_REACH: float = 50.0
const TOWER_STONE := Color(0.50, 0.48, 0.45)
## The walls: how far under the floors they begin, how deep they go, the step of their rings, how far apart their
## points are along the outline (units), how far out from the outline they stand at the least and how far more the
## noise takes them, how much a ring wanders, and how light their top and their foot are.
const WALL_TOP: float = 0.3
## (30 deep: the bottom must stand over the world seen from a look-out room of the storey, whose land lies 32 under
## Azaghal's Way: InstanceSurround's LooksOut_37371.)
const WALL_DEPTH: float = 30.0
const WALL_RING: float = 4.0
const WALL_ALONG: float = 2.0
const WALL_OUT: float = 1.2
const WALL_OUT_NOISE: float = 3.0
const WALL_ROUGH: float = 1.4
const SHADE_TOP: float = 0.5
## The lip of rock where the shaft meets rock and no room: how far into the shaft it stands from the cells' edge, how far
## more by noise, and how high over the floor it rises (units).
const LIP_IN: float = 1.0
const LIP_IN_NOISE: float = 3.5
const LIP_RISE: float = 0.6
const LIP_RISE_NOISE: float = 2.2
## How far back from its edge the lip's top runs, under the rock round the shaft (units).
const LIP_BACK: float = 9.0
const SHADE_FOOT: float = 0.0
const ROCK := Color(0.42, 0.39, 0.35)

var level: Dictionary = {}
var tower: Node3D
var walls: MeshInstance3D
var depths: Node3D
var _key: String = ""
var _asked: Array = []
var _stands: bool = false

func _init() -> void:
	name = "ChimneyShaft"

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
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
		build(catalogue, found, window.origin)
	return true

## A point of the frame (x, y in cells, `height` the frame's height) in the window, from its origin.
static func in_window(at: Vector2, height: float, origin: Vector3i) -> Vector3:
	return Vector3(at.x * Grid.SIZE, height, -at.y * Grid.SIZE) - RectIndex.units(origin)

func see_past(camera: Camera3D, focus: Vector3, see_through: bool) -> void:
	if tower == null:
		return
	var eye: Vector3 = camera.get_camera_transform().origin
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

## The storey's shaft: the tower once, at the level that stands it, and the walls of each level's pocket.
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
			# Not alone in the dark: the shaft's two cliffs and their layers above and below (ChimneyDepths, round 2).
			depths = ChimneyDepths.build(catalogue, entry, origin)
			if depths != null:
				add_child(depths)
		var made: MeshInstance3D = build_walls(catalogue, entry, origin)
		if made != null:
			made.name = "Walls" if walls == null else "Walls%d" % get_child_count()
			add_child(made)
			if walls == null:
				walls = made
	if level.is_empty() and not found.is_empty():
		level = found[0]
## The tower: the piece's sections stood on one another round the level's floor, each turned a quarter on the one
## under it, their joins at whole sections of the frame's height.
static func build_tower(found: Dictionary, origin: Vector3i) -> Node3D:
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
		# Further from the level, darker: lit by nothing but the dark round it. Matte throughout: no glint in the dark.
		var apart: float = maxf(absf(bottom + SECTION * 0.5 - floor_y) - TOWER_LIT, 0.0)
		if apart > 0.0:
			var dim: float = clampf(1.0 - apart / TOWER_DIM_REACH, 0.22, 1.0)
			part.material_override = MaterialLibrary.standard(Color(TOWER_STONE.r * dim, TOWER_STONE.g * dim, TOWER_STONE.b * dim), 1.0, MaterialLibrary.NO_FOG | MaterialLibrary.MATTE)
			part.set_meta("dim", part.material_override)
		else:
			for s: int in range(looks.size()):
				part.set_surface_override_material(s, looks[s])
		node.add_child(part)
	node.set_meta("sections", last - first)
	node.set_meta("looks", looks)
	return node

## The model's own materials made matte (roughness 1, no metal, no specular), one per surface: the column and its stair
## kept their look but lost their glint in the dark (the user, 2026-10-25: "At least the stair might be less shiny").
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

## The walls of the shaft under the level: the outline of the pocket and the spans (outline_cells()), wandering, hung
## from WALL_TOP under the floor down WALL_DEPTH, darker the deeper. Null where there is no outline.
static func build_walls(catalogue: MapCatalogue, found: Dictionary, origin: Vector3i) -> MeshInstance3D:
	var cells: Array[Vector2i] = ChimneyLevels.outline_cells(catalogue, found)
	if cells.is_empty():
		return null
	var noise := FastNoiseLite.new()
	noise.seed = 1399634
	noise.frequency = 0.08
	var floor_y: float = float(found["floor"])
	var top: float = floor_y - WALL_TOP
	var layout: MapLayout = catalogue.layout
	var occupied: Dictionary = {}
	for cell: Vector2i in cells:
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var near := Vector2i(cell.x + dx, cell.y + dy)
				if not near in cells and not layout.rooms_at(found["frame"], Vector3i(near.x, near.y, int(found["storey"]))).is_empty():
					occupied[near] = true
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: int = 0
	for loop: PackedVector2Array in outline_loops(cells):
		var made_loop: Array = wander(loop, noise, occupied)
		var points: PackedVector2Array = made_loop[0]
		var rises: PackedFloat32Array = made_loop[1]
		var rings: int = ceili(WALL_DEPTH / WALL_RING)
		var count: int = points.size()
		for r: int in range(rings):
			for i: int in range(count):
				var j: int = (i + 1) % count
				var corners: Array[Vector3] = []
				var shades: Array[float] = []
				for pair: Vector2i in [Vector2i(i, r), Vector2i(j, r), Vector2i(j, r + 1), Vector2i(i, r + 1)]:
					var depth: float = minf(pair.y * WALL_RING, WALL_DEPTH)
					# The first ring stands at the point's own rise (a lip over the floor, or just under a room's).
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
		# The lip's top, flat back from its edge under the rock round it, so that no crack opens between them.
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
		# The depth: black at the walls' foot, so that nothing past it shows down the shaft (the well "dark only").
		# A plate a cell past the outline's bounds: under the rock round the shaft it is never seen.
		var bounds := Rect2(points[0], Vector2.ZERO)
		for p: Vector2 in points:
			bounds = bounds.expand(p)
		bounds = bounds.grow(1.0)
		var plate: Array[Vector2] = [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end,
			Vector2(bounds.position.x, bounds.end.y)]
		for t: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(Color.BLACK)
			tool.add_vertex(in_window(plate[t], top - WALL_DEPTH, origin))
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

## The outward normal of a closed loop (interior on the left) at its point `i`, in cells.
static func outward(points: PackedVector2Array, i: int) -> Vector2:
	var count: int = points.size()
	var along: Vector2 = points[(i + 1) % count] - points[(i - 1 + count) % count]
	return Vector2(along.y, -along.x).normalized()

## A loop of cell edges made natural: resampled every WALL_ALONG units; where a room stands across the edge (a ledge, a
## road, a bridgehead) each point is pushed out under it by WALL_OUT and up to WALL_OUT_NOISE more, so that the face
## falls from the room's lip; where rock stands across, pulled into the shaft by LIP_IN and up to LIP_IN_NOISE more and
## raised into a lip of rock LIP_RISE and up to LIP_RISE_NOISE over the floor, in front of the rock's own edge; then
## smoothed twice, so that no stretch of it lies on a cell's edge. [points, rises over the floor] (`occupied`: the
## cells a room of the storey stands on).
static func wander(loop: PackedVector2Array, noise: FastNoiseLite, occupied: Dictionary) -> Array:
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
			pushed.append(p + normal * (WALL_OUT + n * WALL_OUT_NOISE) / Grid.SIZE)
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
	return [pushed, rises]

## The closed outlines of a set of cells, each a loop of corners with the cells on its left (x east, y north).
static func outline_loops(cells: Array[Vector2i]) -> Array[PackedVector2Array]:
	var inside: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		inside[cell] = true
	# Every edge of a cell with no cell across it, from its start corner (doubled, in half cells) to its end.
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
