class_name SpiralStairSteps
extends RefCounted
const LapSpy_spiral_stair_steps = preload("res://tools/lap_spy.gd")

# What a room of a spiral stair is drawn as (SpiralStair, MAPEDIT.17, round 3 after the user's sketch): its quarter turn
# in its own cell. A few wide wedge steps of the living rock fan round a small newel in one corner, from one wall round to
# the other, their outer edge an arc from the newel's two neighbouring corners; the corner beyond the arc is rock to the
# steps' height and over; the cell's four sides are the shaft's rough rock, seen from inside alone (their faces turn
# inward) so that the camera outside looks in. No dead space: the steps and the rock fill the square.
# Under the steps, solid rock down to BASE; past it the dark of the shaft.

const ROCK := Color(0.36, 0.33, 0.30)
## How far under the foot the steps' stone, the newel and the walls go, how far over the head the corner's rock, the newel
## and the walls rise, how many pieces an arc has a step, and how far the walls wander in and out (units).
const BASE: float = 3.0
const CORNER_OVER: float = 2.2
const NEWEL_OVER: float = 3.0
const WALL_OVER: float = 5.0
const ARC_PIECES: int = 6
const ROUGH: float = 0.35
## The stone's tints in the palette's shader: the treads' dressed grey, the newel's, the shaft's darker rock.
const TREAD_TINT := Color(0.66, 0.63, 0.58)
const NEWEL_TINT := Color(0.60, 0.57, 0.53)
const ROCK_TINT := Color(0.50, 0.46, 0.42)
## A step's block: how deep its stone is under its tread, the joint between two blocks (radians round the newel) and in from
## the newel and the arc (units), how much a block's height and turn jitter, how much its tint, and the stone's texture and how
## many units one repeat of it covers.
const BLOCK_DEEP: float = 1.1
const JOINT_TURN: float = 0.014
const JOINT_IN: float = 0.06
const BLOCK_RISE_JITTER: float = 0.035
const BLOCK_TURN_JITTER: float = 0.006
const BLOCK_TINT_JITTER: float = 0.07
## The blocks' and the drums' tint over the rock's texture, which is dark: lifted to a dressed grey that reads in the dark.
const BLOCK_TINT := Color(1.45, 1.40, 1.30)
const DRUM_TINT := Color(1.30, 1.25, 1.17)
## The mountain pack's rock, loaded where it is used: a release loads that pack after the code (FEAT.418), so a preload
## would not resolve when this script loads.
const STONE_TEXTURE: String = "res://assets/mountain/rock_albedo_height.png"
const TEXTURE_SPAN: float = 3.2
## The newel's drums: how many, the joint between them (units).
const DRUMS: int = 4
const DRUM_JOINT: float = 0.05
## The rounded front of a tread: how far back from its edge the round begins (radians round the newel) and how far it
## falls (units).
const NOSE_TURN: float = 0.025
const NOSE_DROP: float = 0.12

## Builds the room's quarter under `parent` (the room's ground); returns the node holding it.
static func build(parent: Node3D, share: Dictionary) -> Node3D:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:50")
	var holder := Node3D.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:51")
	holder.name = "SpiralStair"
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:52")
	parent.add_child(holder)
	# Textured stone, as the game's other stone and rock is drawn (Palette's detail shader, the way flights and cave walls
	# are: RoomWaysBuilder, RoomCeiling): the treads dressed flagstones with the grain on their risers, the newel dressed
	# stone, the walls and the corner the living rock with its grain (the user, 2026-10-25: "with textures i mean the
	# stairs, the walls etc"). Rough and unlit by any glint.
	# The solid pieces from both faces (a wedge seen past its open ends: Palette.both()); the wall from inside alone.
	# Each step its own block of dressed stone, textured on its own (the user, 2026-10-25: "Each stair step should be it's own one
	# stone block and get textured on its own"): build_steps(); the newel stacked drums (build_newel()); the bed of rock under them.
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:60")
	holder.add_child(build_steps(share))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:61")
	holder.add_child(textured("Bed", bed_mesh(share), ROCK_TINT, Palette.DETAIL_ROCK, true))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:62")
	holder.add_child(textured("Corner", corner_mesh(share), ROCK_TINT, Palette.DETAIL_ROCK, true))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:63")
	holder.add_child(build_newel(share))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:64")
	holder.add_child(textured("Wall", wall_mesh(share), ROCK_TINT, Palette.DETAIL_ROCK, false))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:65")
	holder.set_meta("steps", int(share["steps"]))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:66")
	holder.set_meta("quarter", int(share["quarter"]))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:67")
	return holder

## A piece in the palette's stone (Palette.shade(): `tint`, its detail kind), from both faces where `both`.
static func textured(title: String, mesh: Mesh, tint: Color, detail: int, both: bool) -> MeshInstance3D:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:71")
	var node := MeshInstance3D.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:72")
	node.name = title
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:73")
	node.mesh = mesh
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:74")
	var material: ShaderMaterial = Palette.shade(null, tint, Palette.SATURATION, 0.0, detail)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:75")
	node.material_override = Palette.both(material) if both else material
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:76")
	return node

## A point of the room's frame `radius` from the newel at `angle` (radians from east, counterclockwise from above), `height` up.
static func round_pivot(share: Dictionary, angle: float, radius: float, height: float) -> Vector3:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:80")
	var pivot: Vector2 = share["pivot"]
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:81")
	return flat(pivot + Vector2(cos(angle), sin(angle)) * radius, height)

## A point of the room's frame from east, north and height.
static func flat(at: Vector2, height: float) -> Vector3:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:85")
	return Vector3(at.x, height, -at.y)

static func shade_of(colour: Color, shade: float) -> Color:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:88")
	return Color(colour.r * shade, colour.g * shade, colour.b * shade)

## The steps, each its own block of stone (its own mesh and material, its UVs laid on its own faces): a wedge from the newel to
## the arc between its joints, the n-th tread at the foot plus n+1 risers, its front worn round, BLOCK_DEEP of stone under its
## tread; its height, turn, texture offset and turn and tint varied a little by its own seed (the room's quarter and its
## number), so the blocks read as separate dressed stones.
static func build_steps(share: Dictionary) -> Node3D:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:95")
	var steps := Node3D.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:96")
	steps.name = "Steps"
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:97")
	var count: int = int(share["steps"])
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:98")
	for n: int in range(count):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:99")
		var rng := RandomNumberGenerator.new()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:100")
		rng.seed = hash("%d:%d" % [int(share["quarter"]), n])
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:101")
		var block := MeshInstance3D.new()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:102")
		block.name = "Step%d" % n
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:103")
		block.mesh = block_mesh(share, n, rng)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:104")
		block.material_override = stone_material(BLOCK_TINT, rng)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:105")
		steps.add_child(block)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:106")
	return steps

## One step's block (build_steps()).
static func block_mesh(share: Dictionary, n: int, rng: RandomNumberGenerator) -> Mesh:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:110")
	var count: int = int(share["steps"])
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:111")
	var turn_jitter: float = rng.randf_range(-BLOCK_TURN_JITTER, BLOCK_TURN_JITTER)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:112")
	var a: float = lerpf(float(share["begin"]), float(share["end"]), float(n) / count) + JOINT_TURN * 0.5 + turn_jitter
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:113")
	var b: float = lerpf(float(share["begin"]), float(share["end"]), float(n + 1) / count) - JOINT_TURN * 0.5 + turn_jitter
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:114")
	var tread: float = lerpf(float(share["low"]), float(share["high"]), float(n + 1) / count) + rng.randf_range(-BLOCK_RISE_JITTER, BLOCK_RISE_JITTER)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:115")
	var bottom: float = tread - BLOCK_DEEP
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:116")
	var inner: float = float(share["newel"]) + JOINT_IN
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:117")
	var reach: float = float(share["reach"]) - JOINT_IN
	# The texture's place on this block: an offset and a quarter turn of its own.
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:119")
	var offset := Vector2(rng.randf(), rng.randf())
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:120")
	var spin: float = float(rng.randi_range(0, 3)) * PI * 0.5
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:121")
	var tool := SurfaceTool.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:122")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:123")
	var front: float = a + NOSE_TURN
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:124")
	var rim: Array[Vector3] = []
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:125")
	for k: int in range(ARC_PIECES + 1):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:126")
		rim.append(round_pivot(share, lerpf(front, b, float(k) / ARC_PIECES), reach, tread))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:127")
	var hub_a: Vector3 = round_pivot(share, front, inner, tread)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:128")
	var hub_b: Vector3 = round_pivot(share, b, inner, tread)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:129")
	var mid: float = (a + b) * 0.5
	# The tread, its texture laid flat across the block in the block's own turn (along its radius and across it).
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:131")
	var flat_uv: Callable = func(p: Vector3) -> Vector2:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:132")
		var pivot: Vector2 = share["pivot"]
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:133")
		var local := Vector2(p.x, -p.z) - pivot
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:134")
		var along := Vector2(cos(mid), sin(mid))
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:135")
		var uv := Vector2(local.dot(along), local.dot(Vector2(-along.y, along.x))) / TEXTURE_SPAN
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:136")
		return uv.rotated(spin) + offset
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:137")
	for k: int in range(ARC_PIECES):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:138")
		tri_uv(tool, [hub_a, rim[k + 1], rim[k]], flat_uv)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:139")
	tri_uv(tool, [hub_a, hub_b, rim[ARC_PIECES]], flat_uv)
	# The worn, rounded front: the tread's texture carried down it.
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:141")
	var nose_hub: Vector3 = round_pivot(share, a, inner, tread - NOSE_DROP)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:142")
	var nose_rim: Vector3 = round_pivot(share, a, reach, tread - NOSE_DROP)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:143")
	quad_uv(tool, [nose_hub, hub_a, rim[0], nose_rim], flat_uv)
	# The faces round the block: the riser at its front, the back under the next step, the newel's end and the arc's,
	# each laid along its length and up its height.
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:146")
	var side_uv: Callable = func(p: Vector3, along: float) -> Vector2:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:147")
		return Vector2(along, p.y - bottom) / TEXTURE_SPAN + offset
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:148")
	var down := Vector3(0.0, tread - NOSE_DROP - bottom, 0.0)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:149")
	wall_uv(tool, nose_rim - down, nose_hub - down, nose_hub, nose_rim, side_uv)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:150")
	var under := Vector3(0.0, tread - bottom, 0.0)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:151")
	wall_uv(tool, hub_b - under, rim[ARC_PIECES] - under, rim[ARC_PIECES], hub_b, side_uv)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:152")
	wall_uv(tool, hub_a - under, hub_b - under, hub_b, hub_a, side_uv)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:153")
	for k: int in range(ARC_PIECES):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:154")
		wall_uv(tool, rim[k + 1] - under, rim[k] - under, rim[k], rim[k + 1], side_uv)
	# Its underside.
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:156")
	var bottom_points: Array[Vector3] = [hub_a - under, hub_b - under]
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:157")
	for k: int in range(ARC_PIECES + 1):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:158")
		bottom_points.append(rim[ARC_PIECES - k] - under)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:159")
	for k: int in range(1, bottom_points.size() - 1):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:160")
		tri_uv(tool, [bottom_points[0], bottom_points[k], bottom_points[k + 1]], flat_uv)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:161")
	tool.generate_normals()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:162")
	tool.generate_tangents()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:163")
	return GpuReadback.made(tool)

## A block's own stone: the rock's texture through the palette's shader drawn from both faces (Palette.BOTH_SHADER, its uniforms as
## Palette.shade() sets them for a textured piece), one shared material per tint (MaterialLibrary.shaded_with()); the tint varied by
## the block's seed in TINT_STEPS steps, rough as every palette piece. (Its place on the texture is the block's own UVs.)
const TINT_STEPS: int = 5

static func stone_material(tint: Color, rng: RandomNumberGenerator) -> ShaderMaterial:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:171")
	var step: int = rng.randi_range(0, TINT_STEPS - 1)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:172")
	var shade: float = 1.0 + lerpf(-BLOCK_TINT_JITTER, BLOCK_TINT_JITTER, float(step) / float(TINT_STEPS - 1))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:173")
	var warm: float = 0.02 * float(step % 2 * 2 - 1)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:174")
	var colour := Color(tint.r * shade + warm, tint.g * shade, tint.b * shade - warm)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:175")
	return MaterialLibrary.shaded_with(Palette.BOTH_SHADER, {"use_texture": true, "source_texture": load(STONE_TEXTURE) as Texture2D, "tint": colour,
		"saturation": Palette.SATURATION, "lift": 0.0, "detail_kind": Palette.DETAIL_NONE, "use_normal_map": false})

## A face of a block from its lower edge (p0 to p1) to its upper (p2 over p1, p3 over p0), its texture along its length and up.
static func wall_uv(tool: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv_of: Callable) -> void:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:180")
	var length: float = Vector2(p1.x - p0.x, p1.z - p0.z).length()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:181")
	var points: Array[Vector3] = [p0, p1, p2, p3]
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:182")
	var uvs: Array[Vector2] = [uv_of.call(p0, 0.0), uv_of.call(p1, length), uv_of.call(p2, length), uv_of.call(p3, 0.0)]
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:183")
	for t: int in [0, 1, 2, 0, 2, 3]:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:184")
		tool.set_uv(uvs[t])
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:185")
		tool.add_vertex(points[t])

static func tri_uv(tool: SurfaceTool, points: Array, uv_of: Callable) -> void:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:188")
	for p: Vector3 in points:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:189")
		tool.set_uv(uv_of.call(p))
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:190")
		tool.add_vertex(p)

static func quad_uv(tool: SurfaceTool, points: Array, uv_of: Callable) -> void:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:193")
	for t: int in [0, 1, 2, 0, 2, 3]:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:194")
		tool.set_uv(uv_of.call(points[t]))
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:195")
		tool.add_vertex(points[t])

## The bed of rock the blocks rest on: the quarter's fan from the newel to the arc, from under the blocks down to BASE under the
## foot, a little in from their edges so that the joints between the blocks show dark over it.
static func bed_mesh(share: Dictionary) -> Mesh:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:200")
	var tool := SurfaceTool.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:201")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:202")
	var count: int = int(share["steps"])
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:203")
	var bottom: float = float(share["low"]) - BASE
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:204")
	var inner: float = float(share["newel"]) + JOINT_IN * 3.0
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:205")
	var reach: float = float(share["reach"]) - JOINT_IN * 3.0
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:206")
	var colour: Color = shade_of(ROCK, 0.55)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:207")
	for n: int in range(count):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:208")
		var a: float = lerpf(float(share["begin"]), float(share["end"]), float(n) / count)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:209")
		var b: float = lerpf(float(share["begin"]), float(share["end"]), float(n + 1) / count)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:210")
		var top: float = lerpf(float(share["low"]), float(share["high"]), float(n + 1) / count) - BLOCK_DEEP + 0.05
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:211")
		var rim: Array[Vector3] = []
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:212")
		for k: int in range(ARC_PIECES + 1):
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:213")
			rim.append(round_pivot(share, lerpf(a, b, float(k) / ARC_PIECES), reach, top))
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:214")
		var hub_a: Vector3 = round_pivot(share, a, inner, top)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:215")
		var hub_b: Vector3 = round_pivot(share, b, inner, top)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:216")
		for k: int in range(ARC_PIECES):
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:217")
			tri(tool, hub_a, rim[k + 1], rim[k], colour)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:218")
		tri(tool, hub_a, hub_b, rim[ARC_PIECES], colour)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:219")
		var down := Vector3(0.0, top - bottom, 0.0)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:220")
		quad(tool, [hub_a - down, hub_a, rim[0], rim[0] - down], colour)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:221")
		quad(tool, [hub_b, hub_b - down, rim[ARC_PIECES] - down, rim[ARC_PIECES]], colour)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:222")
		for k: int in range(ARC_PIECES):
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:223")
			quad(tool, [rim[k] - down, rim[k], rim[k + 1], rim[k + 1] - down], colour)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:224")
	tool.generate_normals()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:225")
	return GpuReadback.made(tool)

## The corner beyond the arc: rock from the arc to the cell's far corner, CORNER_OVER over the head, down to BASE.
static func corner_mesh(share: Dictionary) -> Mesh:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:229")
	var tool := SurfaceTool.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:230")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:231")
	var pivot: Vector2 = share["pivot"]
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:232")
	var top: float = float(share["high"]) + CORNER_OVER
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:233")
	var bottom: float = float(share["low"]) - BASE
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:234")
	var far: Vector3 = flat(-pivot, top)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:235")
	var pieces: int = ARC_PIECES * int(share["steps"])
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:236")
	var arc: Array[Vector3] = []
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:237")
	for k: int in range(pieces + 1):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:238")
		arc.append(round_pivot(share, lerpf(float(share["begin"]), float(share["end"]), float(k) / pieces), float(share["reach"]), top))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:239")
	var lit: Color = shade_of(ROCK, 0.9)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:240")
	for k: int in range(pieces):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:241")
		tri(tool, far, arc[k], arc[k + 1], lit)
		# Its face down onto the steps, along the arc.
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:243")
		quad(tool, [arc[k], arc[k] - Vector3(0.0, top - bottom, 0.0), arc[k + 1] - Vector3(0.0, top - bottom, 0.0), arc[k + 1]],
			shade_of(ROCK, 0.7))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:245")
	tool.generate_normals()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:246")
	return GpuReadback.made(tool)

## The newel: DRUMS stacked drums at the corner from BASE under the foot to NEWEL_OVER over the head, a joint between each, each
## its own stone (its own mesh, material and texture place, as the steps' blocks).
static func build_newel(share: Dictionary) -> Node3D:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:251")
	var newel := Node3D.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:252")
	newel.name = "Newel"
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:253")
	var radius: float = float(share["newel"])
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:254")
	var bottom: float = float(share["low"]) - BASE
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:255")
	var top: float = float(share["high"]) + NEWEL_OVER
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:256")
	var round_pieces: int = 12
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:257")
	for d: int in range(DRUMS):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:258")
		var rng := RandomNumberGenerator.new()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:259")
		rng.seed = hash("%d:newel:%d" % [int(share["quarter"]), d])
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:260")
		var from: float = lerpf(bottom, top, float(d) / DRUMS) + (DRUM_JOINT * 0.5 if d > 0 else 0.0)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:261")
		var to: float = lerpf(bottom, top, float(d + 1) / DRUMS) - (DRUM_JOINT * 0.5 if d < DRUMS - 1 else 0.0)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:262")
		var offset := Vector2(rng.randf(), rng.randf())
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:263")
		var turn: float = rng.randf_range(0.0, TAU)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:264")
		var tool := SurfaceTool.new()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:265")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:266")
		var lip: float = radius * rng.randf_range(0.97, 1.03)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:267")
		for k: int in range(round_pieces):
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:268")
			var a: float = turn + TAU * float(k) / round_pieces
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:269")
			var b: float = turn + TAU * float(k + 1) / round_pieces
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:270")
			var u0: float = float(k) / round_pieces * TAU * lip / TEXTURE_SPAN
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:271")
			var u1: float = float(k + 1) / round_pieces * TAU * lip / TEXTURE_SPAN
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:272")
			var points: Array[Vector3] = [round_pivot(share, a, lip, from), round_pivot(share, a, lip, to), round_pivot(share, b, lip, to),
				round_pivot(share, b, lip, from)]
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:274")
			var uvs: Array[Vector2] = [Vector2(u0, 0.0), Vector2(u0, to - from), Vector2(u1, to - from), Vector2(u1, 0.0)]
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:275")
			for t: int in [0, 1, 2, 0, 2, 3]:
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:276")
				tool.set_uv(uvs[t] / Vector2(1.0, TEXTURE_SPAN) + offset)
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:277")
				tool.add_vertex(points[t])
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:278")
			for cap: float in [from, to]:
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:279")
				for p: Vector3 in [round_pivot(share, 0.0, 0.0, cap), round_pivot(share, b, lip, cap), round_pivot(share, a, lip, cap)]:
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:280")
					var local: Vector3 = p - round_pivot(share, 0.0, 0.0, cap)
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:281")
					tool.set_uv(Vector2(local.x, local.z) / TEXTURE_SPAN + offset)
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:282")
					tool.add_vertex(p)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:283")
		tool.generate_normals()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:284")
		var drum := MeshInstance3D.new()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:285")
		drum.name = "Drum%d" % d
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:286")
		drum.mesh = GpuReadback.made(tool)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:287")
		drum.material_override = stone_material(DRUM_TINT, rng)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:288")
		newel.add_child(drum)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:289")
	return newel

## The shaft's rock round the cell: its four sides, from BASE under the foot to WALL_OVER over the head, wandering a little
## by a noise fixed in the frame, faces turned inward.
static func wall_mesh(share: Dictionary) -> Mesh:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:294")
	var noise := FastNoiseLite.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:295")
	noise.seed = 3893
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:296")
	noise.frequency = 0.3
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:297")
	var half: float = float(share["half"])
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:298")
	var bottom: float = float(share["low"]) - BASE
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:299")
	var top: float = float(share["high"]) + WALL_OVER
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:300")
	var corners: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:301")
	var tool := SurfaceTool.new()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:302")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:303")
	var along: int = 8
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:304")
	var rings: int = 4
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:305")
	for side: int in range(4):
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:306")
		var from: Vector2 = corners[side]
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:307")
		var to: Vector2 = corners[(side + 1) % 4]
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:308")
		var inward: Vector2 = -(from + to).normalized()
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:309")
		for k: int in range(along):
			LapSpy_spiral_stair_steps.lap("spiral_stair_steps:310")
			for r: int in range(rings):
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:311")
				var points: Array[Vector3] = []
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:312")
				for pair: Vector2i in [Vector2i(k, r), Vector2i(k + 1, r), Vector2i(k + 1, r + 1), Vector2i(k, r + 1)]:
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:313")
					var at: Vector2 = from.lerp(to, float(pair.x) / along)
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:314")
					var y: float = lerpf(bottom, top, float(pair.y) / rings)
					# The corners stay put, so that the sides meet.
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:316")
					var free: float = sin(PI * float(pair.x) / along)
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:317")
					at += inward * (noise.get_noise_3d(at.x, y, at.y) * 0.5 + 0.5) * ROUGH * 2.0 * free
					LapSpy_spiral_stair_steps.lap("spiral_stair_steps:318")
					points.append(flat(at, y))
				# A rough shade, never a pattern (a checker of alternating pieces showed on the first try).
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:320")
				var mid: Vector3 = (points[0] + points[2]) * 0.5
				LapSpy_spiral_stair_steps.lap("spiral_stair_steps:321")
				quad(tool, points, shade_of(ROCK, 0.86 + 0.14 * noise.get_noise_3d(mid.x * 2.0, mid.y * 2.0, mid.z * 2.0)))
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:322")
	tool.generate_normals()
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:323")
	return GpuReadback.made(tool)

static func tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:326")
	for p: Vector3 in [a, b, c]:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:327")
		tool.set_color(colour)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:328")
		tool.add_vertex(p)

static func quad(tool: SurfaceTool, points: Array, colour: Color) -> void:
	LapSpy_spiral_stair_steps.lap("spiral_stair_steps:331")
	for t: int in [0, 1, 2, 0, 2, 3]:
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:332")
		tool.set_color(colour)
		LapSpy_spiral_stair_steps.lap("spiral_stair_steps:333")
		tool.add_vertex(points[t])
