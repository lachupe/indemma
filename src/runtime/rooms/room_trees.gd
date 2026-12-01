class_name RoomTrees
extends RefCounted
## A room raised up a tree, moved out of MapRoomView (the architecture plan's phase 3, map_room_view split 2): the
## tree itself with its crown, its deck and its steps, the ground under the tree, and the
## helpers and constants that only they use. Each function takes the room it builds in as `view`.

const DECK_WOOD := Color(0.48, 0.38, 0.27)
## The deck's planks (FIX.398 step 2, ambientCG Planks029L, CC0: data/asset-provenance.json): one tile is TILE metres, its
## boards (about 15 cm) running along the image's x. Where the files are missing the deck is the flat DECK_WOOD.
const PLANKS: String = "res://assets/props/ambientcg-planks/weathered_deck_planks_"
const TILE: float = 4.8
## The planks' tint over their own light grey-brown (DECK_WOOD is the flat deck's colour; over the texture it drew them near black).
const DECK_TINT := Color(0.95, 0.84, 0.7)
const THICK: float = 0.12

## A room up a tree stands on planks laid over the branches, the boards running north-south, clear of a way down through its
## floor: one floor of planks at their real size (the texture's boards and gaps), cut round the hole.
static func build_deck(view: MapRoomView) -> void:
	var hole := Rect2()
	if "down" in view.vertical_exits:
		hole = RoomExits.stair_hole(view)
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
	deck.mesh = surface.commit()
	var source: StandardMaterial3D = planks_source()
	var wood: ShaderMaterial = Palette.shade(source, view.kit_tint * (DECK_TINT if source != null else DECK_WOOD), view.kit_saturation, 0.0,
		Palette.DETAIL_NONE)
	deck.material_override = wood
	deck.set_meta("opaque_material", wood)
	deck.set_meta("decorative", true)
	view.add_child(deck)

## The deck's floor `whole` less `hole` (a way down): up to four rectangles round it, none thinner than 0.2.
static func deck_pieces(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	if not hole.has_area() or not whole.intersects(hole):
		return [whole]
	var cut: Rect2 = whole.intersection(hole)
	var made: Array[Rect2] = [
		Rect2(whole.position.x, whole.position.y, whole.size.x, cut.position.y - whole.position.y),
		Rect2(whole.position.x, cut.end.y, whole.size.x, whole.end.y - cut.end.y),
		Rect2(whole.position.x, cut.position.y, cut.position.x - whole.position.x, cut.size.y),
		Rect2(cut.end.x, cut.position.y, whole.end.x - cut.end.x, cut.size.y),
	]
	return made.filter(func(r: Rect2) -> bool: return r.size.x >= 0.2 and r.size.y >= 0.2)

## A slab of planks over `rect` (x, z), THICK deep under y = 0.13: its top and edges, the texture at its real size (u along
## the boards, north-south; v across them), so the boards run on unbroken from one slab to the next.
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

## One quad of four corners (wound to face out), each at its UV in the plank tile (u = z, v = x, plus y on an edge).
static func quad(surface: SurfaceTool, corners: Array[Vector3]) -> void:
	for at: int in [0, 1, 2, 0, 2, 3]:
		var c: Vector3 = corners[at]
		surface.set_uv(Vector2(c.z + c.y, c.x + c.y) / TILE)
		surface.add_vertex(c)

## The deck's source material: the plank texture and its normal map, or null (the flat DECK_WOOD) where they are not installed.
static func planks_source() -> StandardMaterial3D:
	if not ResourceLoader.exists(PLANKS + "albedo.jpg"):
		return null
	var normal: Texture2D = load(PLANKS + "normal.jpg") as Texture2D if ResourceLoader.exists(PLANKS + "normal.jpg") else null
	return MaterialLibrary.textured("deck_planks", load(PLANKS + "albedo.jpg") as Texture2D, normal)

## The bark of the tree a room up a tree stands in (build_tree()), a shade lighter than its branches' so the
## trunk reads against the forest floor under it.
const TREE_BARK := Color(0.42, 0.33, 0.24)

## Marks each side's step (steps_across()) whose higher floor is a room up a tree (stands_aloft()) as
## `aloft`: no face stands there (build_face()), from either room, since the tree does (build_tree()).
static func mark_tree_steps(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	for step: Dictionary in view.side_steps:
		if step.is_empty() or not bool(step.get("face", false)):
			continue
		var other: String = str(step.get("room", ""))
		var ours: bool = other.is_empty() or float(step.get("ground", step.get("rise", 0.0))) < 0.0
		step["aloft"] = view.aloft if ours else RoomFacts.stands_aloft(catalogue, overlay, other)

## A room up a tree (aloft) drawn as the tree it is in, round the deck (build_deck()) and the leaves at its
## sides (the bake's canopy, bake/side_canopy.py): "it is drawn as a block of earth raised a storey over the ground ... and
## it is meant to be a tree" (TODO 2.15). Under a room raised over the land (MapElevation, a perch over its
## foot) a trunk rises from the forest floor laid under it (build_tree_ground(), in place of the faces) and
## forks under the deck, a bough to each corner that spreads out past it as it rises into the crown. Over a room
## under it (a flet over the ground's room, a storey up) the trunk rises through a corner of the deck, clear of
## the middle where that room's people stand, with boughs out under the deck to the other corners; on the ground
## (a tree house MMapper drew on its level) it rises through a corner with limbs along the rim over the head.
## The crown hangs over the room with a dark wood's crowns' material, so it opens when the camera looks down
## and closes over the head in first person (palette_canopy.gdshader): nobody on the deck is hidden. No bough
## or trunk stands in a way up or down (in_stairwell()).
static func build_tree(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(0) + ":tree").hash()
	# How far the ground lies under the deck: the faces the room would stand on, or the storeys under it.
	var grounds: Array[float] = [NAN, NAN, NAN, NAN]
	var raised: bool = false
	for side: int in range(mini(4, view.side_steps.size())):
		var step: Dictionary = view.side_steps[side]
		if bool(step.get("aloft", false)) and float(step.get("ground", step.get("rise", 0.0))) < -1.0:
			grounds[side] = float(step.get("ground", step.get("rise", 0.0)))
			raised = true
	var foot: float = 0.0
	var storeys: int = tree_storeys(view, catalogue)
	if raised:
		foot = build_tree_ground(view, grounds) - 0.4
	else:
		# Down into the floor of the room under it, however its ground lies there.
		foot = -storeys * Grid.LEVEL_HEIGHT - 1.2
	var bark: ShaderMaterial = Palette.shade(null, view.kit_tint * TREE_BARK, view.kit_saturation, 0.0, Palette.DETAIL_NONE)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One trunk under a room with nothing but the land below it, where it has room to stand.
	var fork := Vector3(NAN, 0.0, NAN)
	if raised and foot < -2.4:
		for spot: Vector2 in [Vector2.ZERO, Vector2(2.6, 2.6), Vector2(-2.6, 2.6), Vector2(2.6, -2.6), Vector2(-2.6, -2.6)]:
			if not RoomExits.in_stairwell(view, Vector3(spot.x, 0.0, spot.y), 1.5):
				fork = Vector3(spot.x, -1.4, spot.y)
				break
	var central: bool = not is_nan(fork.x)
	if central:
		TerrainDressing.limb(wood, Vector3(fork.x, foot, fork.z), fork, 1.05, 0.8)
		# Roots spreading into the ground at its foot.
		for root: int in range(5):
			var turn: float = root * TAU / 5.0 + rng.randf_range(-0.3, 0.3)
			var out := Vector3(cos(turn), 0.0, sin(turn))
			TerrainDressing.limb(wood, Vector3(fork.x, foot + 0.9, fork.z) + out * 0.5, Vector3(fork.x, foot + 0.1, fork.z) + out * rng.randf_range(1.8, 2.5), 0.42, 0.1)
	var corners: Array[Vector3] = [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	var tops: Array[Vector3] = []
	var tips: Array[Vector3] = []
	# Elsewhere one trunk rises through a corner of the deck into the crown, clear of the middle of the room
	# under it: the first corner clear of the ways.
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
		# A bough spreading out past the deck's corner as it rises, as an oak's do, so that from above it
		# crosses nothing of the room.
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
			# The trunk's own corner: a limb up and in from it.
			top = trunk + Vector3.UP * (4.4 + 1.8)
		else:
			# The other corners: a bough out from the trunk under the deck where there is room, rising at the
			# corner; a limb out along the rim over the head, where there is not.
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
		# Its tip, on out and up into the crown, in leaves of its own.
		if tree_clear(view, [top, twig]):
			TerrainDressing.limb(wood, top, twig, 0.18, 0.07)
			tips.append(twig)
	# Branches under the deck out to the middle of each side, where the room is raised.
	if central:
		for side: int in range(4):
			var mid: Vector3 = view.normals[side] * 7.2 + Vector3.DOWN * 0.35
			if tree_clear(view, [fork, mid]):
				TerrainDressing.limb(wood, fork, mid, 0.38, 0.12)
	if tops.is_empty() and not central:
		return
	var tree := MeshInstance3D.new()
	tree.name = "Tree"
	tree.mesh = wood.commit()
	tree.material_override = bark
	tree.set_meta("opaque_material", bark)
	tree.set_meta("decorative", true)
	view.add_child(tree)
	build_tree_crown(view, rng, tips)

## The crown over a room up a tree (build_tree()): clumps of leaves round its rim over the head, and a few
## higher over the middle, in a dark wood's crowns' material (TerrainDressing.canopy_mesh()), casting no shadow on
## the deck: a lid of leaves in first person, open from above.
static func build_tree_crown(view: MapRoomView, rng: RandomNumberGenerator, tips: Array[Vector3]) -> void:
	# The boughs' tips past the deck's corners are in leaves that stay, as the leaves at its sides do: they
	# stand outside the room, over nobody, and say what the boughs are from above, where the crown opens.
	var tip_count: int = 0
	for tip: Vector3 in tips:
		tip_count += 1
		for layer: int in range(2):
			var crown_mesh: Mesh = TreeLeaves.crown(tip_count * 2 + layer)
			var size: float = rng.randf_range(1.5, 2.1) * (1.0 if layer == 0 else 0.8)
			var clump := MeshInstance3D.new()
			clump.name = "TreeLeaves"
			clump.mesh = crown_mesh
			var leaves: ShaderMaterial = Palette.crowned(Palette.foliage(view.shaded_material(crown_mesh, rng.randi() % view.SHADES.size())), crown_mesh, 0)
			clump.material_override = leaves
			clump.set_meta("opaque_material", leaves)
			clump.scale = Vector3(size, size * rng.randf_range(0.6, 0.8), size)
			clump.rotation.y = rng.randf_range(0.0, TAU)
			var out := Vector3(tip.x, 0.0, tip.z).normalized()
			clump.position = tip + out * (layer * 1.2 - 0.3) + Vector3.UP * (layer * -0.9 + rng.randf_range(-0.2, 0.3))
			clump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.add_child(clump)
	var placements: Array[Transform3D] = []
	for i: int in range(10):
		var turn: float = i * TAU / 10.0 + rng.randf_range(-0.2, 0.2)
		var reach: float = rng.randf_range(6.8, 8.6)
		var size: float = rng.randf_range(2.4, 3.2)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, size * rng.randf_range(0.42, 0.58), size))
		placements.append(Transform3D(basis, Vector3(cos(turn) * reach, 4.4 + 1.3 + rng.randf_range(0.0, 0.7), sin(turn) * reach)))
	for i: int in range(3):
		var turn: float = i * TAU / 3.0 + rng.randf_range(0.0, 1.0)
		var reach: float = rng.randf_range(0.5, 3.2)
		var size: float = rng.randf_range(2.6, 3.4)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, size * rng.randf_range(0.45, 0.6), size))
		placements.append(Transform3D(basis, Vector3(cos(turn) * reach, 4.4 + 2.8 + rng.randf_range(0.0, 0.6), sin(turn) * reach)))
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = TerrainDressing.canopy_mesh(view, TreeLeaves.crown(view.edge_key(0).hash()))
	instances.instance_count = placements.size()
	for i: int in range(placements.size()):
		instances.set_instance_transform(i, placements[i])
		instances.set_instance_color(i, TerrainDressing.weathered(rng))
	var crown := MultiMeshInstance3D.new()
	crown.name = "TreeCrown"
	crown.multimesh = instances
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.set_meta("decorative", true)
	crown.set_meta("overhead", true)
	view.add_child(crown)

## Whether a piece of the tree through these points (build_tree()) keeps out of every way up or down,
## sampled along it: a bough under the deck through a ladder down was a bough in the way.
static func tree_clear(view: MapRoomView, points: Array) -> bool:
	for i: int in range(points.size()):
		var a: Vector3 = points[i]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			if RoomExits.in_stairwell(view, a.lerp(b, t), 0.7):
				return false
	return true

## How many storeys under a room up a tree with no face under it the ground lies (build_tree()): down to the
## nearest room under it in its column (the ground's room under a flet), else to the world's level 0, where
## the land is, else none -- a tree house MMapper drew on its level stands on the land already.
static func tree_storeys(view: MapRoomView, catalogue: MapCatalogue) -> int:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = view.cell()
	var frame: StringName = layout.frame_of(view.id)
	for down: int in range(1, 3):
		if not layout.rooms_at(frame, cell - Vector3i(0, 0, down)).is_empty():
			return down
	return clampi(cell.z, 0, 2) if frame == MapLayout.WORLD else 0

## The forest floor under a room raised up a tree (build_tree()), in place of the faces it stood on: the
## ground of the room's cell at the foot of the tree, meeting the floor of each room or the land beside it
## along that side (`grounds`, each side's step down, NAN where none is known), with a skirt down along its
## edges so no gap shows under the rooms beside. How far down its middle lies.
static func build_tree_ground(view: MapRoomView, grounds: Array[float]) -> float:
	var known: Array[float] = []
	for ground: float in grounds:
		if not is_nan(ground):
			known.append(ground)
	var mean: float = 0.0
	for ground: float in known:
		mean += ground / known.size()
	var heights: Array[float] = []
	for ground: float in grounds:
		heights.append(mean if is_nan(ground) else ground)
	const STEPS: int = 8
	var points: Array[PackedVector3Array] = []
	for row: int in range(STEPS + 1):
		var line := PackedVector3Array()
		for column: int in range(STEPS + 1):
			var x: float = -8.0 + 16.0 * column / STEPS
			var z: float = -8.0 + 16.0 * row / STEPS
			# West, north, east, south: nearest side weighs most, and its own edge is its height.
			var weights: Array[float] = [x + 8.0, z + 8.0, 8.0 - x, 8.0 - z]
			var total: float = 0.0
			var height: float = 0.0
			for side: int in range(4):
				var weight: float = 1.0 / pow(weights[side] + 0.35, 2.0)
				total += weight
				height += weight * heights[side]
			line.append(Vector3(x, height / total - 0.25, z))
		points.append(line)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(STEPS):
		for column: int in range(STEPS):
			var a: Vector3 = points[row][column]
			var b: Vector3 = points[row][column + 1]
			var c: Vector3 = points[row + 1][column + 1]
			var d: Vector3 = points[row + 1][column]
			tree_triangle(tool, a, b, c, Vector3.UP)
			tree_triangle(tool, a, c, d, Vector3.UP)
	# The skirt, down from each edge, seen from either side.
	var edges: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for k: int in range(STEPS + 1):
		edges[0].append(points[k][0])
		edges[1].append(points[0][k])
		edges[2].append(points[k][STEPS])
		edges[3].append(points[STEPS][k])
	for side: int in range(4):
		for k: int in range(STEPS):
			var p: Vector3 = edges[side][k]
			var q: Vector3 = edges[side][k + 1]
			var drop := Vector3.DOWN * 2.0
			for facing: Vector3 in [view.normals[side], -view.normals[side]]:
				tree_triangle(tool, p, q, q + drop, facing)
				tree_triangle(tool, p, q + drop, p + drop, facing)
	# Flat-shaded, as the land's low-poly faces are; the skirt's two faces share no corner.
	tool.generate_normals()
	var patch := MeshInstance3D.new()
	patch.name = "TreeGround"
	patch.mesh = tool.commit()
	var tint := Color(str(view.COLORS.get(view.terrain, view.COLORS["FOREST"]))).darkened(0.12)
	var material: ShaderMaterial = Palette.shade(null, tint, view.kit_saturation, 0.0, Palette.DETAIL_NONE)
	patch.material_override = material
	patch.set_meta("opaque_material", material)
	# Ground, at the land's scale (MapRoomView.ground, R.3 P2).
	RoomGroundFrame.ground_node(view).add_child(patch)
	return points[STEPS >> 1][STEPS >> 1].y

## Adds a triangle to `tool` wound to face `facing` (Godot draws the corners that run clockwise as seen).
static func tree_triangle(tool: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, facing: Vector3) -> void:
	if (p1 - p0).cross(p2 - p0).dot(facing) > 0.0:
		var swap: Vector3 = p1
		p1 = p2
		p2 = swap
	tool.add_vertex(p0)
	tool.add_vertex(p1)
	tool.add_vertex(p2)

## The stretches of a side a way up or down standing against it takes, as the coordinate along the
## side that build_natural_boundary() counts its slots by, widened by a stone's reach: a way that
## climbs from this room to the raised one beside it (MapElevation) keeps the bank off its back.
static func way_spans(view: MapRoomView, side: int) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	var run: float = tangent.x + tangent.z
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if int(anchor.get("border", -1)) != side:
			continue
		var rect: Rect2 = RoomLayout.stairwell_rect(direction, anchor)
		var from: float = (rect.position.x if side % 2 == 1 else rect.position.y) * run
		var to: float = (rect.end.x if side % 2 == 1 else rect.end.y) * run
		spans.append(Vector2(minf(from, to) - 1.2, maxf(from, to) + 1.2))
	return spans

static func spans_hold(spans: Array[Vector2], at: float) -> bool:
	for span: Vector2 in spans:
		if at >= span.x and at <= span.y:
			return true
	return false
