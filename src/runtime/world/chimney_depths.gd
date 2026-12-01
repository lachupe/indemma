class_name ChimneyDepths
extends RefCounted

# Durin's Chimney not alone in the dark (MAPEDIT.22 round 2; the user, 2026-10-25: "we can use both things I think i
# liked - the mapedit 22 look of durins chimney - distant, vast. The only issue is - its very much alone in the dark",
# with the film's Moria shots for reference: layered silhouettes of stairs, ledges and broken bridges at many levels
# fading into haze, a faint warm glow from far below). Schematic, generated: no models.
#
# The shaft runs north and south and is crossed east-west by the bridges, so its two cliffs are its east and west faces.
# Drawn round the tower's one point (ChimneyLevels.axis_of()), for the level the body is on (ChimneyShaft):
#   - the two faces, FACE cells either side of the tower, from far under the level to far over it, wandering, never a
#     straight line, left out across the level's own band (its rooms and its bridges cross there);
#   - layers on them at fixed heights of the frame (layers()): the crossings at the levels' own floors (the rooms'
#     words: bridges at Hwain's, Durin's, Mahal's, Azaghal's Way, the planks, the arch, the stub "to oblivion") with a
#     stub of a broken bridge on each face, and seeded layers between them with ledges on corbels, tunnel mouths, and
#     here and there a narrow stair run climbing the face to the layer over it;
#   - each the darker the further from the level, into black both ways (silhouettes against the faint light);
#   - one warm light far below, which rims the undersides (37835: warmer air blows up from below).
# The repeats are MultiMeshes; the layers drawn each way follow the graphics setting's prop detail (near: fewer).

## The faces: how far east and west of the tower (cells: inside the walls ChimneyShaft hangs under the level's pocket, so
## that they show below it too; the level's own rooms and bridges cross the band left out, and a camera behind a face
## sees through it), how far north and south they run (cells), how far under and over the level they reach (units), the
## band about the level they leave out (units under, over), and how much they wander.
const FACE: float = 2.2
const FACE_ALONG: float = 3.4
const REACH: float = 80.0
const BAND_UNDER: float = 2.5
## (Over the level the faces begin over the play camera: a face standing up beside the level came between the camera and
## the body, 37217.)
const BAND_OVER: float = 28.0
const FACE_ROUGH: float = 2.4
## How far under and over the level a face stays open where the level's rooms meet it (cuts_of()): its whole height, a
## cleft where the bridge runs into the cliff (a face left over it stood as a sheet beside a body out on the bridge, 37217).
const CUT_HIGH: float = REACH + 1.0
## The layers: their spacing between the crossings (units, jittered by a third), the lowest and highest of the frame.
const SPACING: float = 9.5
const LOWEST: float = -140.0
const HIGHEST: float = 160.0
## How many layers each way of the level are drawn, by the prop detail.
const LAYERS_BY_DETAIL: Dictionary = {"near": 3, "normal": 5, "far": 7}
## How far from the level a thing keeps its own shade, and over how much more it goes to black.
const LIT_NEAR: float = 30.0
const FADE: float = 70.0
const ROCK := Color(0.40, 0.37, 0.34)
const STONE := Color(0.50, 0.47, 0.43)
const GLOW := Color(1.0, 0.58, 0.32)

## The node of the faces and their layers for `level` (ChimneyLevels.levels()), null where the map has no tower point.
static func build(catalogue: MapCatalogue, level: Dictionary, origin: Vector3i) -> Node3D:
	var axis: Variant = ChimneyLevels.axis_of(catalogue)
	if axis == null or level.is_empty():
		return null
	var floor_y: float = float(level["floor"])
	var node := Node3D.new()
	node.name = "Depths"
	var matte: int = MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE
	for side: int in [-1, 1]:
		var face := MeshInstance3D.new()
		face.name = "Face%s" % ("West" if side < 0 else "East")
		face.mesh = face_mesh(axis, side, floor_y, origin, cuts_of(catalogue, level, axis, side))
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# One-sided, seen from the tower's side: a camera behind a face sees through it.
		face.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, matte)
		node.add_child(face)
	var count: int = int(LAYERS_BY_DETAIL.get(GraphicsSettings.live_prop_detail(), 5))
	var chosen: Array[Dictionary] = near_layers(layers(catalogue), floor_y, count)
	var boxes: Array[Transform3D] = []
	var box_shades: Array[float] = []
	var mouths: Array[Transform3D] = []
	for layer: Dictionary in chosen:
		lay(layer, axis, origin, boxes, box_shades, mouths)
	node.add_child(multi("Stonework", BoxMesh.new(), boxes, box_shades, floor_y, origin, MaterialLibrary.standard(Color.WHITE, 1.0, matte)))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var dark: Array[float] = []
	dark.resize(mouths.size())
	dark.fill(0.0)
	node.add_child(multi("Mouths", quad, mouths, dark, floor_y, origin, OpeningDark.flat(STONE)))
	# The warm air from below: one light far down the shaft, its glow on what faces down.
	var glow := OmniLight3D.new()
	glow.name = "GlowBelow"
	glow.light_color = GLOW
	glow.light_energy = 3.0
	glow.omni_range = REACH * 1.8
	glow.omni_attenuation = 0.8
	glow.shadow_enabled = false
	glow.position = ChimneyShaft.in_window(axis, floor_y - REACH * 0.9, origin)
	node.add_child(glow)
	node.set_meta("layers", chosen.size())
	return node

## Every layer of the shaft in the frame, low to high: {"y", "crossing" (a level's floor), "seed"}. The crossings at the
## levels' floors; between them seeded layers about SPACING apart; the same whichever level asks.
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

## The `count` layers nearest under and over the level's floor each way, but none in the level's own band.
static func near_layers(all: Array[Dictionary], floor_y: float, count: int) -> Array[Dictionary]:
	var under: Array[Dictionary] = []
	var over: Array[Dictionary] = []
	for layer: Dictionary in all:
		var y: float = float(layer["y"])
		if y < floor_y - BAND_UNDER:
			under.append(layer)
		elif y > floor_y + BAND_OVER:
			over.append(layer)
	var chosen: Array[Dictionary] = []
	chosen.append_array(under.slice(maxi(0, under.size() - count)))
	chosen.append_array(over.slice(0, count))
	return chosen

## What a layer puts on the two faces: boxes (scaled unit boxes: ledges, corbels, bridge stubs, stair steps) with their
## shades, and the tunnel mouths' quads.
static func lay(layer: Dictionary, axis: Vector2, origin: Vector3i, boxes: Array[Transform3D], shades: Array[float],
		mouths: Array[Transform3D]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(layer["seed"]) * 7919 + 13
	var y: float = float(layer["y"])
	for side: int in [-1, 1]:
		var inward := Vector3(-side, 0.0, 0.0)
		var face_x: float = axis.x + side * FACE
		var north: float = axis.y + rng.randf_range(-FACE_ALONG * 0.6, FACE_ALONG * 0.6)
		var at: Vector3 = ChimneyShaft.in_window(Vector2(face_x, north), y, origin)
		if bool(layer["crossing"]):
			# A broken bridge's stub reaching toward the tower, and a corbel under it.
			var reach: float = rng.randf_range(0.25, 0.7) * FACE * Grid.SIZE
			boxes.append(Transform3D(Basis.from_scale(Vector3(reach, 1.2, 3.4)), at + inward * reach * 0.5 + Vector3(0.0, -0.6, 0.0)))
			shades.append(1.0)
			# Its broken end, a lower chunk hanging on.
			boxes.append(Transform3D(Basis.from_scale(Vector3(3.0, 1.0, 2.2)), at + inward * (reach + 1.2) + Vector3(0.0, -1.4, 0.4)))
			shades.append(0.85)
			boxes.append(Transform3D(Basis.from_scale(Vector3(3.0, 3.0, 3.0)), at + inward * 1.4 + Vector3(0.0, -2.6, 0.0)))
			shades.append(0.8)
		# A ledge along the face on corbels.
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
		# A tunnel's mouth over the ledge, now and then.
		if rng.randf() < 0.55:
			var mouth: Vector3 = ledge + inward * 0.15 + Vector3(0.0, 2.6, rng.randf_range(-length * 0.4, length * 0.4))
			# The quad faces +Z; turned to face the tower.
			var turn := Basis(Vector3.UP, -side * PI * 0.5)
			mouths.append(Transform3D(turn.scaled(Vector3(rng.randf_range(2.4, 3.6), rng.randf_range(3.6, 4.8), 1.0)), mouth))
		# A narrow stair run up the face toward the layer over it, now and then.
		if rng.randf() < 0.3:
			var steps: int = 9
			var run: float = rng.randf_range(1.2, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0)
			for s: int in range(steps):
				var step: Vector3 = ledge + inward * 0.6 + Vector3(0.0, 0.8 * float(s + 1), run * float(s + 1) + length * 0.5 * signf(run))
				boxes.append(Transform3D(Basis.from_scale(Vector3(1.2, 0.35, absf(run) + 0.1)), step))
				shades.append(0.85)

## A MultiMeshInstance3D of `mesh` at `places`, each shaded by `shades` and darker the further from `floor_y`.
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
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = material
	return node

## How light a thing is at height `y` (the frame's) seen from a level at `floor_y`: whole near it, to black far off.
static func fade(y: float, floor_y: float) -> float:
	var apart: float = maxf(absf(y - floor_y) - LIT_NEAR, 0.0)
	return clampf(1.0 - apart / FADE, 0.05, 1.0)

## A face: the side's cliff, a sheet from REACH under to REACH over the level but for its band, wandering east and west
## by a noise fixed in the frame, turned toward the tower, darker away from the level.
## Where the level's rooms meet a face (a bridge's end, a ledge at the cliff): the stretches north and south (cells, min
## and max) the face is left open, CUT_HIGH under and over the level, as the cleft the bridge runs into, so that no face
## stands up beside the body on a bridge out at the shaft's edge.
static func cuts_of(catalogue: MapCatalogue, level: Dictionary, axis: Vector2, side: int) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	var layout: MapLayout = catalogue.layout
	var face_x: float = axis.x + side * FACE
	var storey: int = int(level["storey"])
	for y: int in range(floori(axis.y - FACE_ALONG), ceili(axis.y + FACE_ALONG) + 1):
		for x: int in range(floori(face_x - 1.5), ceili(face_x + 1.5) + 1):
			for other: Variant in layout.rooms_at(level["frame"], Vector3i(x, y, storey)):
				var r: Rect2 = layout.rect_of(str(other))
				if r.position.x - 0.6 <= face_x and r.end.x + 0.6 >= face_x:
					cuts.append(Vector2(r.position.y - 0.4, r.end.y + 0.4))
	return cuts

static func face_mesh(axis: Vector2, side: int, floor_y: float, origin: Vector3i, cuts: Array[Vector2] = []) -> Mesh:
	var noise := FastNoiseLite.new()
	noise.seed = 22
	noise.frequency = 0.05
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along: int = 18
	var spans: Array[Vector2] = [Vector2(floor_y - REACH, floor_y - BAND_UNDER), Vector2(floor_y + BAND_OVER, floor_y + REACH)]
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
					# The face bows back away from the tower toward its north and south ends.
					var bow: float = pow(absf(float(pair.x) / along * 2.0 - 1.0), 2.0) * 0.2
					corners.append(ChimneyShaft.in_window(Vector2(axis.x + side * (FACE + bow) + side * out / Grid.SIZE, north), y, origin))
					var shade: float = fade(y, floor_y) * (0.85 + 0.15 * noise.get_noise_2d(north * 40.0, y * 2.0))
					colours.append(Color(ROCK.r * shade, ROCK.g * shade, ROCK.b * shade))
				# Seen from the tower's side: clockwise as seen from there (Godot's front faces).
				var order: Array = [0, 1, 2, 0, 2, 3] if side > 0 else [0, 3, 2, 0, 2, 1]
				for t: int in order:
					tool.set_color(colours[t])
					tool.add_vertex(corners[t])
	tool.generate_normals()
	return tool.commit()
