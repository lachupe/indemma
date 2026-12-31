class_name CaveFormations
extends RefCounted
## The kinds of what grows in a shell room (bake/cave_shell/formations.py): their shapes, and the floor they take. CaveFormationDraw draws them.
## A kind whose model is installed (MODELS) draws it, its picture a cell of the one shared sheet; the others are a plain stand-in of their real size.

const YAW_STEPS: float = 256.0
const SCALE_STEPS: float = 128.0
const SIDES: int = 8
const FOLDER: String = "res://assets/props/meshy-cave-formations/"
const SHEET: String = FOLDER + "sheet.png"
const SHADER: String = "res://src/runtime/world/shaders/cave_formation.gdshader"
## How many units up from its root a piece has turned wholly into itself.
const ROOT: float = 0.75
## A piece no taller than this many ROOTs lies on the floor rather than stands on it, and is this much darker.
const LOW_REACH: float = 1.6
const LOW_SHADE: float = 0.68
const CELLS: int = 4
## Each kind's model (data/props/meshy_kits/cave-formations.json) and its cell of the sheet (tools/meshy_kit/cave_sheet.py). The last cell is white.
const MODELS: Dictionary = {"stalagmite_tall": ["Cave_Stalagmite_Tall", 0], "stalagmite_stout": ["Cave_Stalagmite_Stout", 1], "stalagmite_cluster": ["Cave_Stalagmite_Cluster", 2],
	"stalagmite_broken": ["Cave_Stalagmite_Broken", 3], "stalagmite_nubs": ["Cave_Stalagmite_Nubs", 4], "stalactite_slender": ["Cave_Stalactite_Slender", 5],
	"stalactite_stout": ["Cave_Stalactite_Stout", 6], "stalactite_long": ["Cave_Stalactite_Long", 7], "stalactite_cluster": ["Cave_Stalactite_Cluster", 8],
	"stalactite_curtain": ["Cave_Stalactite_Curtain", 9], "column_slender": ["Cave_Column_Slender", 10], "column_massive": ["Cave_Column_Massive", 11],
	"flowstone_wall": ["Cave_Flowstone_Wall", 12], "flowstone_mound": ["Cave_Flowstone_Mound", 13], "rubble": ["Cave_Rubble_Collapse", 14]}
const BLANK: int = 15
const LUMP_RINGS: int = 2
const LUMP_SIDES: int = 6
## How much of its planned height a stalagmite stands: at the whole of it, one crowds the room.
const GROWN_SIZE: float = 0.7
## How far past its planned radius a model may reach.
const WIDE_SLACK: float = 1.15
## How far inside its cell a picture is drawn, so that the next cell does not bleed in.
const CELL_INSET: float = 0.008
## What a formation's colour runs to at its tip, and how much of the way, from its cave's rock at the foot; how far one piece differs from the next.
const TIP: Color = Color(0.86, 0.79, 0.66)
const TIP_SHARE: float = 0.65
## How far toward white the foot's colour stands: the sheet is painted in stone colours already, and the rock's colour alone would darken it twice.
const FOOT_LIFT: float = 0.3
const VARY: float = 0.1
## The kinds GROWN_SIZE holds.
const RIM_STONES: String = "rim_stones"
const LOOSE: Array[String] = ["stones", RIM_STONES]
const GROWN: Array[String] = ["stalagmite_tall", "stalagmite_stout", "stalagmite_cluster", "stalagmite_broken"]
## Each kind's cones: [x, z, wide radius, narrow radius, height]. Flat kinds lie along x.
const SHAPES: Dictionary = {
	"stalagmite_tall": [[0.0, 0.0, 0.6, 0.06, 3.0]],
	"stalagmite_stout": [[0.0, 0.0, 1.0, 0.3, 2.0]],
	"stalagmite_cluster": [[0.3, 0.0, 0.8, 0.08, 2.0], [-0.7, 0.3, 0.55, 0.06, 1.3], [0.1, -0.8, 0.45, 0.05, 0.9]],
	"stalagmite_broken": [[0.0, 0.0, 1.1, 0.55, 1.7]],
	"stalagmite_nubs": [[0.5, 0.2, 0.3, 0.07, 0.35], [-0.5, 0.4, 0.25, 0.06, 0.28], [0.0, -0.6, 0.28, 0.06, 0.3], [-0.7, -0.4, 0.18, 0.05, 0.2]],
	"flowstone_mound": [[0.0, 0.0, 1.5, 0.5, 0.45], [0.1, 0.1, 0.8, 0.25, 0.7]],
	"rubble": [[0.5, 0.2, 0.7, 0.2, 0.9], [-0.6, 0.3, 0.6, 0.15, 0.7], [0.0, -0.6, 0.55, 0.15, 0.6]],
	"stones": [[0.3, 0.2, 0.2, 0.08, 0.2], [-0.3, 0.3, 0.16, 0.06, 0.16], [0.1, -0.4, 0.22, 0.08, 0.22], [-0.5, -0.2, 0.12, 0.05, 0.12]],
	"rim_stones": [[0.3, 0.2, 0.2, 0.08, 0.2], [-0.3, 0.3, 0.16, 0.06, 0.16], [0.1, -0.4, 0.22, 0.08, 0.22], [-0.5, -0.2, 0.12, 0.05, 0.12]],
	"stalactite_slender": [[0.0, 0.0, 0.35, 0.03, 1.5]],
	"stalactite_stout": [[0.0, 0.0, 0.7, 0.08, 1.4]],
	"stalactite_long": [[0.0, 0.0, 0.4, 0.03, 2.6]],
	"stalactite_cluster": [[0.0, 0.0, 0.5, 0.04, 1.6], [0.7, 0.3, 0.32, 0.03, 0.9], [-0.6, 0.4, 0.3, 0.03, 1.1], [0.1, -0.7, 0.3, 0.03, 0.8]],
	"stalactite_curtain": [[-0.9, 0.0, 0.8, 0.25, 1.1], [0.0, 0.0, 0.9, 0.3, 1.6], [0.9, 0.0, 0.8, 0.25, 1.2]],
	"column_slender": [[0.0, 0.0, 0.7, 0.2, 1.8]],
	"column_massive": [[0.0, 0.0, 1.3, 0.55, 2.0]],
	"flowstone_wall": [[-0.8, 0.0, 0.9, 0.2, 2.1], [0.1, 0.0, 1.1, 0.2, 3.0], [0.9, 0.0, 0.8, 0.2, 1.8]],
}

static func is_hanging(kind: String) -> bool:
	return kind.begins_with("stalactite") or kind.begins_with("column")

## How far a kind reaches from its middle at scale 1.
static func radius_of(kind: String) -> float:
	var most: float = 0.0
	for part: Array in SHAPES.get(kind, []):
		most = maxf(most, Vector2(part[0], part[1]).length() + float(part[2]))
	return most

static func radius_at(kind: String, up: float) -> float:
	if kind.begins_with("column") or kind == "flowstone_wall" or up <= 0.0:
		return radius_of(kind)
	var most: float = 0.0
	for part: Array in SHAPES.get(kind, []):
		var share: float = up / (float(part[4]) * (GROWN_SIZE if kind in GROWN else 1.0))
		if share < 1.0:
			most = maxf(most, Vector2(part[0], part[1]).length() + lerpf(part[2], part[3], share))
	return most

static func footprints(room: MapRoomView, level: float = 0.0) -> Array[Vector3]:
	return footprints_of(CaveRoomField.of(room), room.built_facts.formation_kinds, level)

static func footprints_of(field: CaveRoomField, kinds: Array, level: float = 0.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if field == null or field.pieces.is_empty() or kinds.is_empty():
		return out
	for at: int in range(0, field.pieces.size(), CaveRoomField.PIECE):
		if field.pieces[at] >= kinds.size():
			continue
		var kind: String = str(kinds[field.pieces[at]])
		if not kind in LOOSE and not kind.begins_with("stalactite"):
			var size: float = field.pieces[at + 8] / SCALE_STEPS
			var up: float = level / maxf(size * field.pieces[at + 9] / SCALE_STEPS, 0.001)
			out.append(Vector3(field.pieces.decode_s16(at + 2) / CaveRoomField.FLOOR_STEPS / field.stretch.x, field.pieces.decode_s16(at + 4) / CaveRoomField.FLOOR_STEPS / field.stretch.y,
				radius_at(kind, up) * size))
	return out

## Every kind's shape, by its number in the file: [points, normals, indices, radius, hanging, uvs, ramp, height, stands at a way, lies loose]. Plain values, for a worker.
static func shapes(kinds: Array) -> Array:
	var out: Array = []
	for kind: Variant in kinds:
		out.append(make(str(kind)))
	return out

static func kept(kind: String) -> bool:
	return not (MODELS.has(kind) and ModelMeshes.is_stand_in(kit_mesh(kind)))

static func make(kind: String) -> Array:
	var model: Array = from_model(kind)
	return model if not model.is_empty() else stand_in(kind)

static func stand_in(kind: String) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var down: bool = kind.begins_with("stalactite")
	var flat: float = 0.24 if kind in ["stalactite_curtain", "flowstone_wall"] else 1.0
	for part: Array in SHAPES[kind]:
		var rise: float = -float(part[4]) if down else float(part[4])
		if kind in LOOSE:
			lump(points, normals, indices, Vector3(part[0], 0.0, part[1]), part[2], part[4])
			continue
		cone(points, normals, indices, Vector3(part[0], 0.0, part[1]), part[2], part[3], rise, flat)
		if kind.begins_with("column"):
			cone(points, normals, indices, Vector3(part[0], float(part[4]) * 2.0, part[1]), part[2], part[3], -float(part[4]), flat)
	var uvs := PackedVector2Array()
	uvs.resize(points.size())
	uvs.fill(in_cell(BLANK, Vector2(0.5, 0.5)))
	var along: PackedFloat32Array = ramp(points)
	if kind in LOOSE:
		along.fill(0.0)
	return [points, normals, indices, radius_of(kind), is_hanging(kind), uvs, along, tallest(points), kind == RIM_STONES, kind in LOOSE]

## The installed model of `kind`: its root at y 0 (what hangs, below it), its planned size, its picture in its cell; [] where it is not installed.
static func from_model(kind: String) -> Array:
	var mesh: Mesh = kit_mesh(kind)
	if mesh == null or not ResourceLoader.exists(SHEET):
		return []
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var box: AABB = mesh.get_aabb()
	var size: float = planned_height(kind) / box.size.y * (GROWN_SIZE if kind in GROWN else 1.0)
	if not kind.begins_with("column"):
		size = minf(size, 2.0 * radius_of(kind) * WIDE_SLACK / maxf(box.size.x, box.size.z))
	var root := Vector3(box.get_center().x, box.end.y if kind.begins_with("stalactite") else box.position.y, box.position.z if kind == "rubble" else box.get_center().z)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for at: int in range(points.size()):
		points[at] = (points[at] - root) * size
		uvs[at] = in_cell(int(MODELS[kind][1]), uvs[at])
	if kind == "rubble":   # its back is flat: two, back to back, stand free on a floor
		var count: int = points.size()
		var faces: int = indices.size()
		for at: int in range(count):
			points.append(Vector3(-points[at].x, points[at].y, -points[at].z))
			normals.append(Vector3(-normals[at].x, normals[at].y, -normals[at].z))
			uvs.append(uvs[at])
		for at: int in range(faces):
			indices.append(indices[at] + count)
	return [points, normals, indices, radius_of(kind), is_hanging(kind), uvs, ramp(points), tallest(points)]

## The model of `kind` as installed, loaded once (CaveKit's cache); null where it is not.
static func kit_mesh(kind: String) -> Mesh:
	return CaveKit.loaded("cave_formation/" + kind, FOLDER + str(MODELS[kind][0]) + ".glb") if MODELS.has(kind) else null

## The piece a room outside the shell stands where a natural cave grows one (TerrainDressing): the kit's, else the old `pillar`.
static func or_pillar(pillar: Mesh, room: MapRoomView) -> Mesh:
	var grown: Mesh = kit_mesh("stalagmite_tall") if room.masonry != "worked" else null
	return grown if grown != null else pillar

## The mesh of a vast place's dressing batch: "grown" the kit's stalagmite (else the old pillar), else the pillar of a built hall.
static func or_stand_in(batch: String) -> Mesh:
	var grown: Mesh = kit_mesh("stalagmite_tall") if batch == "grown" else null
	return grown if grown != null else CaveKit.mesh("pillar", WallKits.DEFAULT_FAMILY)

## How tall `kind` is planned (bake/cave_shell/formations.py `size`).
static func planned_height(kind: String) -> float:
	var most: float = 0.0
	for part: Array in SHAPES[kind]:
		most = maxf(most, float(part[4]) * (2.0 if kind.begins_with("column") else 1.0))
	return most

## `uv` of a picture, in cell `cell` of the sheet.
static func in_cell(cell: int, uv: Vector2) -> Vector2:
	var inner: Vector2 = uv.clamp(Vector2.ZERO, Vector2.ONE) * (1.0 - 2.0 * CELL_INSET) + Vector2.ONE * CELL_INSET
	return (Vector2(cell % CELLS, cell / CELLS) + inner) / float(CELLS)

## How far along each point is from the foot (0) to the tip (1).
static func ramp(points: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(points.size())
	var most: float = 0.001
	for point: Vector3 in points:
		most = maxf(most, absf(point.y))
	for at: int in range(points.size()):
		out[at] = absf(points[at].y) / most
	return out

static func tallest(points: PackedVector3Array) -> float:
	var most: float = 0.001
	for point: Vector3 in points:
		most = maxf(most, absf(point.y))
	return most

## The one material of every formation: the shared sheet, by each piece's vertex colours, its root in the cave's own grain.
static func material() -> Material:
	return MaterialLibrary.shaded_with(load(SHADER) as Shader, {"sheet": load(SHEET) as Texture2D if ResourceLoader.exists(SHEET) else null,
		"rock_map": RockSkin.material(Color.GRAY).get_shader_parameter("rock_map")})

## A small rounded stone at `at`, `wide` across its middle and `high` over it.
static func lump(points: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, at: Vector3, wide: float, high: float) -> void:
	var first: int = points.size()
	for ring: int in range(LUMP_RINGS + 1):
		var up: float = PI * 0.5 * ring / LUMP_RINGS
		for side: int in range(LUMP_SIDES):
			var a: float = TAU * side / LUMP_SIDES + ring * 0.4
			var bump: float = 1.0 + 0.16 * sin(a * 3.0 + at.x * 9.0)
			var out := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
			points.append(at + Vector3(out.x * wide * bump, out.y * high, out.z * wide * bump))
			normals.append(Vector3(out.x / wide, out.y / high, out.z / wide).normalized())
	for ring: int in range(LUMP_RINGS):
		for side: int in range(LUMP_SIDES):
			var a: int = first + ring * LUMP_SIDES + side
			var b: int = first + ring * LUMP_SIDES + (side + 1) % LUMP_SIDES
			indices.append_array(PackedInt32Array([a, b, a + LUMP_SIDES, b, b + LUMP_SIDES, a + LUMP_SIDES]))

## A cone from `foot`, `wide` round there and `narrow` at `rise` over (or under) it.
static func cone(points: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, foot: Vector3, wide: float, narrow: float, rise: float, flat: float) -> void:
	var first: int = points.size()
	for side: int in range(SIDES):
		var a: float = TAU * side / SIDES
		var out := Vector3(cos(a), (wide - narrow) / rise, sin(a) / flat).normalized()
		points.append(foot + Vector3(cos(a) * wide, 0.0, sin(a) * wide * flat))
		points.append(foot + Vector3(cos(a) * narrow, rise, sin(a) * narrow * flat))
		normals.append(out)
		normals.append(out)
	for side: int in range(SIDES):
		var low_a: int = first + side * 2
		var low_b: int = first + (side + 1) % SIDES * 2
		indices.append_array(PackedInt32Array([low_a, low_a + 1, low_b, low_b, low_a + 1, low_b + 1]) if rise < 0.0 \
			else PackedInt32Array([low_a, low_b, low_a + 1, low_b, low_b + 1, low_a + 1]))
