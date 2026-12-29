class_name WallPieces
extends RefCounted

# Wall pieces built in code for the wall looks the kits do not have (TODO Y.21, MaterialRule.LOOK_OF_WALLS): wooden walls
# of upright boards on posts and rails, rough stone laid dry in uneven courses, and packed earth. The user (2026-10-04):
# "timber walls as new wooden wall pieces" from the installed assets, else built to the same module; rough stone and
# earth "get their own looks", not tinted cave rock.
#
# No installed piece fits the wall module (2026-10-05 search): the kit's wall is a straight segment 4 wide, 4.15 high and
# about 2 deep, flat back on the boundary, with a half piece, a broken variant and a doorway arch whose opening the kit's
# door leaf is sized to (WayOpening, FIX.922). The nearest, the EmacEArt plank fence
# (EA03_Fence_Plank_02a/02d, 4.0 and 1.92 wide), is a fence 3.04 high with no doorway piece, in the gitignored pack;
# Kenney's wall-wood (assets/nature/fantasytown) is a flat panel one unit across. So these are built here to the
# kit's module, piece for piece and size for size (docs/current/assets-and-models.md, "Semantic kits" has the wooden wall for Meshy later):
#
#   wall         x -2..2, y 0..4.15, the body from z 0 (the back, on the boundary) to -z (into the room that builds it)
#   wall_half    the same 2 wide
#   wall_detail  the wall's variant (MapRoomView.vary_wall() takes it a third of the time)
#   gate         a doorway, x -2.2..2.2, y 0..4.4, z -0.7..0.7, faced both ways, its opening the kit arch's
#
# so RoomMaterials swaps them for the kit's in place, each node keeping its transform: the walls' stretch over a drop,
# their mirroring and their place along the side. Each look's colour is in its vertex colours, toned against COUNTRY as
# Palette.toned() tones the Nature Kit's flat materials, and its surface material is MaterialLibrary's plain white, so
# Palette.shade() tints it in the room's palette like any kit piece (material()). Rough stone and earth take the
# palette's rock grain; boards take none.
#
# The meshes are shared, built once each and held with the props' shapes (MaterialLibrary.shapes(), ShapeLibrary.built()),
# main thread only.

const HEIGHT: float = 4.15
const HALF: float = 2.0
const LOG_THICK: float = 0.42
const LOG_SIDES: int = 8
## The kit arch's span and depth (CaveKit's gate piece, measured): a doorway here stands where it stood.
const GATE_HALF: float = 2.2
const GATE_DEPTH: float = 0.7
const PIECES: Array[String] = ["wall", "wall_half", "wall_detail", "gate"]

## The colours, authored in sRGB as the Nature Kit's TONES are: weathered boards and their darker posts, a grey field
## stone, and a brown earth. Muted, close to the palette's own wood, stone and dirt (Palette.TONES).
const WOOD := Color("6c5a47")
const WOOD_DARK := Color("58493b")
const CUT_WOOD := Color("a08a68")
const STONE := Color("74726b")
const EARTH := Color("6e624f")
const ROOT := Color("5a4c3c")
## A tent's cloth (BakedRooms.CANVAS, LEATHER; wire what's read package 5): undyed canvas and tanned leather, muted.
const CANVAS := Color("958a73")
const LEATHER := Color("78624b")
const CLOTH_FOLD: float = 0.08
const LEATHER_FOLD: float = 0.05
const CLOTH_TONE: float = 0.94
const CLOTH_STRIPE: float = 0.05
const CLOTH_SEAM: float = 0.86
const CLOTH_POST: float = 0.11
const LID_ROWS: int = 4
const LID_SWELL: float = 3.0
const LID_SAG: float = 0.35
const LID_RIDGE_SAG: float = 0.2
const LID_DIPS: Array[float] = [0.0, 0.0, 1.0, 0.45, 1.0, 0.0, 0.0]

## Models that stand for the built pieces where they are installed (docs/current/assets-and-models.md, "Semantic kits", made
## 2026-10-08 with Meshy): look -> piece -> file. Each is fitted to the built piece's own module, the doorway's
## opening spread to the kit arch's (tools/blender/fit_box.py, widen_opening.py), so RoomMaterials swaps it in as it
## swaps the built one. A piece with no file, or whose file is not there, is built. The doorway ("gate") is not here: which look's
## doorway is a model is DoorwayOpenings.look_models() alone (FIX.922 review F1), the list its leaf is sized from.
const MODELS: Dictionary = {
	"timber": {"wall": "res://assets/wallkits/timber/wall.glb", "wall_half": "res://assets/wallkits/timber/wall-half.glb",
		"wall_detail": "res://assets/wallkits/timber/wall-braced.glb"},
	# The rough stone set (Meshy image-to-3D meshy-t2.5, 2026-11-15, module:rough-stone-wall-set), each fitted by one uniform scale.
	"rough": {"wall": "res://assets/wallkits/rough/wall.glb", "wall_half": "res://assets/wallkits/rough/wall-half.glb",
		"wall_detail": "res://assets/wallkits/rough/wall-variant.glb"},
	"earth": {"wall": "res://assets/house_parts/earth_walls/wall.glb", "wall_half": "res://assets/house_parts/earth_walls/wall-half.glb",
		"wall_detail": "res://assets/house_parts/earth_walls/wall-roots.glb"},
}
## A look's plain upper course by piece, what a wall raised with its ceiling is carried up in (course()): the timber
## wall without its rails and sill (the Towering Stable's wall repeated them up the wall like storeys).
const COURSES: Dictionary = {
	"timber": {"wall": "res://assets/wallkits/timber/wall-course.glb", "wall_half": "res://assets/wallkits/timber/wall-half-course.glb"},
	"rough": {"wall": "res://assets/wallkits/rough/wall-course.glb"},
	"earth": {"wall": "res://assets/house_parts/earth_walls/wall-course.glb", "wall_half": "res://assets/house_parts/earth_walls/wall-half-course.glb"},
}

## The plain upper course of `piece` ("wall", "wall_half") in `look` (COURSES), or null.
static func course(piece: String, look: String) -> Mesh:
	var path: String = str((COURSES.get(look, {}) as Dictionary).get(piece, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ModelMeshes.of("wall_pieces|%s|%s|course" % [look, piece], func() -> Mesh:
		var node: Node = (KitLoad.scene(path)).instantiate()
		var found: Mesh = GpuReadback.copy((node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
		node.free()
		found.resource_name = "wall_pieces_%s_%s_course" % [look, piece]
		found.set_meta(MODEL_META, true)
		return found)

static func prepare() -> Array[Callable]:
	var out: Array[Callable] = []
	for look: String in BakedRooms.PIECE_LOOKS:
		for piece: String in PIECES:
			out.append(func() -> void: mesh(piece, look))
		for piece: String in (COURSES.get(look, {}) as Dictionary):
			out.append(func() -> void: course(piece, look))
	return out

## The meta a model's mesh carries (is_model()).
const MODEL_META: StringName = &"wall_piece_model"

## The piece `piece` of the look `look` (BakedRooms.TIMBER, ROUGH, EARTH), or null for a piece or look not built here:
## its model where one is installed (MODELS), else the shape built here.
static func mesh(piece: String, look: String) -> Mesh:
	if not piece in PIECES or not look in BakedRooms.PIECE_LOOKS:
		return null
	return ModelMeshes.of("wall_pieces|%s|%s" % [look, piece], func() -> Mesh:
		var modelled: Mesh = model(piece, look)
		if modelled != null:
			modelled.resource_name = "wall_pieces_%s_%s" % [look, piece]
			modelled.set_meta(MODEL_META, true)
			return modelled
		var made: ArrayMesh = build(piece, look)
		made.resource_name = "wall_pieces_%s_%s" % [look, piece]
		return made)

## The installed model of a piece (MODELS), its own copy so that the name it is told by is not the file's, or null.
static func model(piece: String, look: String) -> Mesh:
	var path: String = DoorwayOpenings.look_gate(look) if piece == "gate" else str((MODELS.get(look, {}) as Dictionary).get(piece, ""))
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		if piece == "gate":
			push_error("WallPieces: the doorway model %s of look %s is not installed (DoorwayOpenings.look_models(); tools/store.sh pull)" % [path, look])
		return null
	var node: Node = (KitLoad.scene(path)).instantiate()
	var found: Mesh = null
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		found = (child as MeshInstance3D).mesh
		break
	node.free()
	return GpuReadback.copy(found) if found != null else null

## Whether `mesh` is a piece's model (its texture is its colour: RoomMaterials draws it through the room's palette as
## a kit's piece is drawn, not in the built pieces' plain material).
static func is_model(mesh: Mesh) -> bool:
	return mesh != null and mesh.has_meta(MODEL_META)

## Whether `mesh` is one of these pieces.
static func is_piece(mesh: Mesh) -> bool:
	return mesh != null and mesh.resource_name.begins_with("wall_pieces_")

## The palette material a piece of `look` is drawn in, in the room's colours `tint` (the room's kit tint, a shade and a
## tone multiplied) and `saturation`: rock grain on stone and earth, none on boards.
static func material(look: String, tint: Color, saturation: float) -> ShaderMaterial:
	var detail: int = Palette.DETAIL_NONE if look in [BakedRooms.TIMBER, BakedRooms.LOGS, BakedRooms.CANVAS, BakedRooms.LEATHER] else Palette.DETAIL_ROCK
	return Palette.shade(MaterialLibrary.standard(Color.WHITE), tint, saturation, 0.0, detail)

static func build(piece: String, look: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = (look + ":" + piece).hash()
	var half: float = 1.0 if piece == "wall_half" else HALF
	if piece == "gate":
		build_gate(st, rng, look)
	elif look == BakedRooms.TIMBER:
		build_boards(st, rng, -half, half, 0.0, HEIGHT, -1.0, piece == "wall_detail")
	elif look == BakedRooms.LOGS:
		build_logs(st, rng, -half, half, 0.0, HEIGHT, -1.0)
	elif look == BakedRooms.ROUGH:
		build_courses(st, rng, -half, half, 0.0, HEIGHT, -1.0)
	elif look in [BakedRooms.CANVAS, BakedRooms.LEATHER]:
		build_cloth(st, rng, look, -half, half, 0.0, HEIGHT, -1.0, piece == "wall_detail")
	else:
		build_earth(st, rng, -half, half, HEIGHT, -1.0, piece == "wall_detail")
	var made: ArrayMesh = GpuReadback.made(st)
	made.surface_set_material(0, MaterialLibrary.standard(Color.WHITE))
	return made

## A colour toned against ordinary country (Palette.toned()), a little lighter or darker by `shade`.
static func toned(colour: Color, shade: float) -> Color:
	var base: Color = Palette.toned(colour, Palette.SATURATION)
	return Color(clampf(base.r * shade, 0.0, 1.0), clampf(base.g * shade, 0.0, 1.0), clampf(base.b * shade, 0.0, 1.0))

## Upright boards from `from` to `to` along x, `low` to `high`, on the face towards `facing` z (-1 into the room, +1 the
## other way): the boards against the back, two rails across them and a post at each end, a plate along the top; the
## variant has a brace between the rails.
static func build_boards(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, low: float, high: float,
		facing: float, brace: bool) -> void:
	# `facing` carries the depth too: a doorway's surround is built at the depth the walls are drawn at (fill()).
	var deep: float = absf(facing)
	var count: int = maxi(1, roundi((to - from) / 0.5))
	var width: float = (to - from) / count
	for i: int in range(count):
		var x: float = from + width * (i + 0.5)
		var top: float = high - rng.randf_range(0.0, 0.05)
		var thick: float = rng.randf_range(0.24, 0.3)
		box(st, Vector3(x, (low + top) * 0.5, facing * thick * 0.5), Vector3(width - 0.035, top - low, thick * deep),
			toned(WOOD, rng.randf_range(0.86, 1.02)))
	var post: float = 0.18
	for end: float in [from + post * 0.5, to - post * 0.5]:
		box(st, Vector3(end, (low + high) * 0.5, facing * 0.3), Vector3(post, high - low, 0.6 * deep), toned(WOOD_DARK, rng.randf_range(0.92, 1.0)))
	for rail: float in [low + 0.95, low + (high - low) * 0.72]:
		if rail + 0.11 < high - 0.25:
			box(st, Vector3((from + to) * 0.5, rail, facing * 0.4), Vector3(to - from - post * 2.0, 0.22, 0.2 * deep), toned(WOOD_DARK, 0.95))
	box(st, Vector3((from + to) * 0.5, high - 0.1, facing * 0.32), Vector3(to - from, 0.2, 0.64 * deep), toned(WOOD_DARK, 0.92))
	if brace and to - from > 2.5:
		var rise: float = (high - low) * 0.72 - 0.95
		var run: float = (to - from) - post * 2.0
		var length: float = sqrt(rise * rise + run * run)
		box(st, Vector3((from + to) * 0.5, low + 0.95 + rise * 0.5, facing * 0.4), Vector3(length, 0.18, 0.18 * deep),
			toned(WOOD_DARK, 0.97), atan2(rise, run))

static func build_logs(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	var deep: float = absf(facing)
	var side: float = signf(facing)
	box(st, Vector3((from + to) * 0.5, (low + high) * 0.5, side * 0.12 * deep), Vector3(to - from, high - low, 0.24 * deep),
		toned(WOOD_DARK, 0.55))
	var count: int = maxi(1, roundi((high - low) / LOG_THICK))
	var thick: float = (high - low) / count
	for i: int in range(count):
		var radius: float = thick * 0.5 * rng.randf_range(0.97, 1.07)
		trunk(st, Vector2(low + thick * (i + 0.5), side * 0.27 * deep), Vector2(minf(radius, thick * 0.53), radius * deep),
			Vector2(from, to), toned(WOOD, rng.randf_range(0.82, 1.06)), toned(CUT_WOOD, rng.randf_range(0.9, 1.05)))

static func trunk(st: SurfaceTool, centre: Vector2, radius: Vector2, ends: Vector2, bark: Color, cut: Color) -> void:
	for k: int in range(LOG_SIDES):
		var corners: Array[Vector3] = []
		var normals: Array[Vector3] = []
		for step: int in [k, k + 1]:
			var angle: float = TAU * step / LOG_SIDES
			corners.append(Vector3(ends.x, centre.x + sin(angle) * radius.x, centre.y + cos(angle) * radius.y))
			normals.append(Vector3(0.0, sin(angle) / radius.x, cos(angle) / radius.y).normalized())
		var along := Vector3(ends.y - ends.x, 0.0, 0.0)
		facet(st, [corners[0], corners[1], corners[1] + along, corners[0] + along], [bark, bark, bark, bark],
			[normals[0], normals[1], normals[1], normals[0]])
		for end: Vector2 in [Vector2(ends.x, -1.0), Vector2(ends.y, 1.0)]:
			var a := Vector3(end.x, corners[0].y, corners[0].z)
			var b := Vector3(end.x, corners[1].y, corners[1].z)
			var middle := Vector3(end.x, centre.x, centre.y)
			quad(st, middle, a, b, middle, cut, Vector3(end.y, 0.0, 0.0))

## Stones laid dry in uneven courses from `from` to `to`, `low` to `high`, on the face towards `facing` z: each its own
## width, height, reach and tone, a little askew, the joints open between them, the top course broken off unevenly.
static func build_courses(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	var deep: float = absf(facing)
	var y: float = low
	var row: int = 0
	while y < high - 0.08:
		var tall: float = minf(rng.randf_range(0.38, 0.6), high - y)
		var x: float = from - (rng.randf_range(0.0, 0.35) if row % 2 == 1 else 0.0)
		while x < to - 0.05:
			var wide: float = rng.randf_range(0.45, 1.05)
			var left: float = maxf(x, from)
			var right: float = minf(x + wide, to)
			if right - left > 0.08:
				var reach: float = rng.randf_range(0.62, 0.95) * deep
				var sink: float = rng.randf_range(0.0, 0.06) if y + tall >= high - 0.01 else 0.0
				# The joints open between the stones; the lowest course stands on the floor.
				var bottom: float = y + (0.0 if row == 0 else 0.0175)
				var stone_height: float = tall - sink - 0.035
				# A little askew, and moved out by what that turns its back corner by: nothing reaches past the boundary.
				var askew: float = rng.randf_range(-0.05, 0.05)
				var out: float = absf(sin(askew)) * (right - left) * 0.5
				box(st, Vector3((left + right) * 0.5, bottom + stone_height * 0.5, signf(facing) * (reach * 0.5 + out)),
					Vector3(right - left - 0.04, stone_height, reach), toned(STONE, rng.randf_range(0.86, 1.05)), 0.0, askew)
			x += wide
		y += tall
		row += 1

static func build_earth(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, high: float, facing: float,
		roots: bool) -> void:
	var columns: int = maxi(4, roundi((to - from) * 3.0))
	var rows: int = 12
	var phase: float = rng.randf_range(0.0, TAU)
	var points: Array[PackedVector3Array] = []
	for j: int in range(rows + 1):
		var line := PackedVector3Array()
		var v: float = float(j) / rows
		for i: int in range(columns + 1):
			var u: float = float(i) / columns
			var x: float = lerpf(from, to, u)
			var inside: float = sin(u * PI)
			var depth: float = 0.66 + 0.06 * sin(v * 7.0 + 1.3) \
				+ inside * (0.12 * sin(x * 2.1 + v * 5.0 + phase) + 0.08 * sin(x * 4.7 - v * 9.0 + phase * 2.0))
			var y: float = v * high - (inside * (0.05 + 0.05 * sin(x * 3.3 + phase)) if j == rows else 0.0)
			line.append(Vector3(x, y, facing * depth))
		points.append(line)
	var colours: Array[PackedColorArray] = []
	for line: PackedVector3Array in points:
		var tones := PackedColorArray()
		for i: int in range(columns + 1):
			var at: Vector3 = line[i]
			tones.append(toned(EARTH, 0.94 + sin(float(i) / columns * PI)
				* (0.045 * sin(at.x * 0.8 + at.y * 0.6 + phase) + 0.032 * sin(at.x * 0.35 - at.y * 1.1 + phase * 2.0))))
		colours.append(tones)
	sheet(st, points, colours, sheet_normals(points, facing))
	for i: int in range(columns):
		var a: Vector3 = points[rows][i]
		var b: Vector3 = points[rows][i + 1]
		quad(st, a, b, Vector3(b.x, b.y, 0.0), Vector3(a.x, a.y, 0.0), toned(EARTH, 0.97), Vector3.UP)
	for end: int in [0, columns]:
		var out: Vector3 = Vector3.LEFT if end == 0 else Vector3.RIGHT
		for j: int in range(rows):
			var a: Vector3 = points[j][end]
			var b: Vector3 = points[j + 1][end]
			quad(st, a, b, Vector3(b.x, b.y, 0.0), Vector3(a.x, a.y, 0.0), toned(EARTH, 0.95), out)
	for k: int in range(int((to - from) * 1.2)):
		var x: float = rng.randf_range(from + 0.3, to - 0.3)
		var y: float = rng.randf_range(0.3, high - 0.6)
		var size: float = rng.randf_range(0.14, 0.26)
		box(st, Vector3(x, y, facing * 0.64), Vector3(size * 1.4, size, size * 1.2), toned(STONE, rng.randf_range(0.9, 1.04)),
			rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3))
	if roots:
		for k: int in range(3):
			var x: float = rng.randf_range(from + 0.4, to - 0.4)
			var length: float = rng.randf_range(0.5, 1.1)
			box(st, Vector3(x, high - 0.1 - length * 0.5, facing * 0.72), Vector3(0.05, length, 0.05), toned(ROOT, 1.0),
				0.0, rng.randf_range(-0.25, 0.25))

static func build_cloth(st: SurfaceTool, rng: RandomNumberGenerator, look: String, from: float, to: float, low: float,
		high: float, facing: float, flap: bool) -> void:
	var deep: float = absf(facing)
	var leather: bool = look == BakedRooms.LEATHER
	var base: Color = LEATHER if leather else CANVAS
	var columns: int = maxi(4, roundi((to - from) * 6.0))
	var rows: int = 8
	var fold: float = (LEATHER_FOLD if leather else CLOTH_FOLD) * deep
	var pitch: float = rng.randf_range(0.55, 0.7)
	var phase: float = rng.randf_range(0.0, TAU)
	var points: Array[PackedVector3Array] = []
	for j: int in range(rows + 1):
		var line := PackedVector3Array()
		var v: float = float(j) / rows
		for i: int in range(columns + 1):
			var u: float = float(i) / columns
			var x: float = lerpf(from, to, u)
			var inside: float = sin(u * PI)
			var depth: float = 0.16 * deep + inside * fold * (1.2 - 0.5 * v) * (0.5 + 0.5 * sin(x * TAU / pitch + phase)) \
				+ (0.08 * deep * (1.0 - v * 4.0) if v < 0.25 else 0.0)
			var y: float = lerpf(low, high, v) - (inside * 0.12 if j == rows else 0.0)
			line.append(Vector3(x, y, facing * depth))
		points.append(line)
	var colours: Array[PackedColorArray] = []
	var behind: Array[PackedColorArray] = []
	for line: PackedVector3Array in points:
		var tones := PackedColorArray()
		var backs := PackedColorArray()
		for i: int in range(columns + 1):
			var seam: bool = leather and i % maxi(1, columns / 4) == 0
			tones.append(toned(base, CLOTH_SEAM if seam else CLOTH_TONE + CLOTH_STRIPE * sin(line[i].x * TAU / pitch + phase)))
			backs.append(toned(base, 0.8))
		colours.append(tones)
		behind.append(backs)
	sheet(st, points, colours, sheet_normals(points, facing))
	sheet(st, points, behind, sheet_normals(points, -facing))
	for end: float in [from + 0.06, to - 0.06]:
		box(st, Vector3(end, (low + high) * 0.5, facing * 0.16), Vector3(CLOTH_POST, high - low, CLOTH_POST * deep), toned(WOOD_DARK, 0.95))
	box(st, Vector3((from + to) * 0.5, high - 0.04, facing * 0.16), Vector3(to - from, 0.05, 0.05 * deep), toned(WOOD_DARK, 0.9))
	if flap and to - from > 2.5:
		var at: float = to - 0.55
		box(st, Vector3(at, low + (high - low) * 0.45, facing * 0.32), Vector3(0.5, (high - low) * 0.75, 0.06 * deep),
			toned(base, 0.88), 0.08)
		box(st, Vector3(at + 0.2, low + (high - low) * 0.5, facing * 0.36), Vector3(0.04, 0.12, 0.08 * deep), toned(WOOD_DARK, 0.9))
		box(st, Vector3(from + 1.1, low + 1.6, facing * 0.3), Vector3(0.6, 0.5, 0.03 * deep), toned(base, 1.05), 0.05)

static func build_cloth_lid(slopes: SurfaceTool, gables: SurfaceTool, look: String, at: Vector3, cell: Vector3i,
		ridge_x: bool, rise: float, ends: Array[float]) -> void:
	var leather: bool = look == BakedRooms.LEATHER
	var base: Color = LEATHER if leather else CANVAS
	var swell: float = (LEATHER_FOLD if leather else CLOTH_FOLD) * LID_SWELL
	var half: float = Grid.SIZE / 2.0
	var width: float = HALF * 2.0
	var along := Vector3.RIGHT if ridge_x else Vector3.FORWARD
	var across := Vector3.FORWARD if ridge_x else Vector3.RIGHT
	var seam: float = CLOTH_POST / width
	var places: Array[float] = [0.0, seam, 0.25, 0.5, 0.75, 1.0 - seam, 1.0]
	var panels: int = roundi(Grid.SIZE / width)
	var rng := RandomNumberGenerator.new()
	for side: float in [-1.0, 1.0]:
		rng.seed = ("cloth:%d:%d:%d:%d" % [cell.x, cell.y, cell.z, int(side)]).hash()
		for panel: int in range(panels):
			var deep: Array[float] = [1.0, 1.0, rng.randf_range(0.6, 1.0), 1.0, rng.randf_range(0.6, 1.0), 1.0, 1.0]
			var points: Array[PackedVector3Array] = []
			for j: int in range(LID_ROWS + 1):
				var v: float = float(j) / LID_ROWS
				var line := PackedVector3Array()
				for i: int in range(places.size()):
					var run: float = (panel + places[i]) * width
					var height: float = lid_height(v, rise) - swell * LID_DIPS[i] * deep[i] * sin(v * PI) \
						- LID_RIDGE_SAG * sin(run / Grid.SIZE * PI) * v
					line.append(at + along * (run - half) + across * side * half * (1.0 - v) + Vector3.UP * height)
				points.append(line)
			var normals: Array[PackedVector3Array] = []
			for j: int in range(LID_ROWS + 1):
				var line := PackedVector3Array()
				for i: int in range(places.size()):
					var run: Vector3 = points[j][mini(i + 1, places.size() - 1)] - points[j][maxi(i - 1, 0)]
					var climb: Vector3 = points[mini(j + 1, LID_ROWS)][i] - points[maxi(j - 1, 0)][i]
					var normal: Vector3 = run.cross(climb).normalized()
					line.append(normal if normal.y >= 0.0 else -normal)
				normals.append(line)
			for i: int in range(places.size() - 1):
				var edge: bool = i == 0 or i == places.size() - 2
				var left: Color = toned(base, CLOTH_SEAM if edge else lid_shade(i, deep))
				var right: Color = toned(base, CLOTH_SEAM if edge else lid_shade(i + 1, deep))
				for j: int in range(LID_ROWS):
					facet(slopes, [points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i]],
						[left, right, right, left], [normals[j][i], normals[j][i + 1], normals[j + 1][i + 1], normals[j + 1][i]])
	var marks: Array[float] = []
	for k: int in range(-LID_ROWS, LID_ROWS + 1):
		marks.append(half * k / LID_ROWS)
	for panel: int in range(1, panels):
		marks.append_array([panel * width - half - CLOTH_POST, panel * width - half + CLOTH_POST])
	marks.sort()
	for end: float in ends:
		var face: Vector3 = at + along * end * half
		for i: int in range(marks.size() - 1):
			var middle: float = (marks[i] + marks[i + 1]) * 0.5 + half
			var tone: Color = toned(base, CLOTH_SEAM if absf(middle - snappedf(middle, width)) < CLOTH_POST else CLOTH_TONE)
			var low_left: Vector3 = face + across * marks[i]
			var low_right: Vector3 = face + across * marks[i + 1]
			var out: Vector3 = along * end
			facet(gables, [low_left, low_right, low_right + Vector3.UP * lid_edge(1.0 - absf(marks[i + 1]) / half, rise),
				low_left + Vector3.UP * lid_edge(1.0 - absf(marks[i]) / half, rise)],
				[tone, tone, tone, tone], [out, out, out, out])

static func lid_height(v: float, rise: float) -> float:
	return rise * v - LID_SAG * sin(v * PI)

static func lid_edge(v: float, rise: float) -> float:
	var row: int = mini(floori(v * LID_ROWS), LID_ROWS - 1)
	return lerpf(lid_height(float(row) / LID_ROWS, rise), lid_height(float(row + 1) / LID_ROWS, rise), v * LID_ROWS - row)

static func lid_shade(column: int, deep: Array[float]) -> float:
	if LID_DIPS[column] >= 1.0:
		return CLOTH_TONE - CLOTH_STRIPE * deep[column]
	return CLOTH_TONE + (CLOTH_STRIPE if LID_DIPS[column] > 0.0 else 0.0)

static func build_gate(st: SurfaceTool, rng: RandomNumberGenerator, look: String) -> void:
	var clear: float = DoorwayOpenings.look_clear_half()
	var top: float = DoorwayOpenings.look_clear_top()
	var depth: float = DoorwayOpenings.look_depth()
	var frame: float = 0.24
	for facing: float in [-CaveKit.FACE_DEPTH, CaveKit.FACE_DEPTH]:
		for x: Vector2 in [Vector2(-GATE_HALF, -clear - frame), Vector2(clear + frame, GATE_HALF)]:
			fill(st, rng, look, x.x, x.y, 0.0, HEIGHT, facing)
		fill(st, rng, look, -clear - frame, clear + frame, top + frame, HEIGHT, facing)
	var post: Color = toned(WOOD_DARK, 0.95) if look in [BakedRooms.TIMBER, BakedRooms.LOGS, BakedRooms.CANVAS, BakedRooms.LEATHER] else toned(STONE, 1.0)
	for side: float in [-1.0, 1.0]:
		box(st, Vector3(side * (clear + frame * 0.5), (top + frame) * 0.5, 0.0), Vector3(frame, top + frame, depth), post)
	box(st, Vector3(0.0, top + frame * 0.5, 0.0), Vector3((clear + frame) * 2.0 + 0.1, frame, depth), post)

## The look's wall over a stretch, on one face (the sign of `facing`), at the depth the walls are drawn at (its size,
## CaveKit.FACE_DEPTH: a doorway is drawn at full depth, the walls beside it at that share of theirs): round a doorway.
static func fill(st: SurfaceTool, rng: RandomNumberGenerator, look: String, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	if to - from < 0.05 or high - low < 0.05:
		return
	if look == BakedRooms.TIMBER:
		build_boards(st, rng, from, to, low, high, facing, false)
	elif look == BakedRooms.LOGS:
		build_logs(st, rng, from, to, low, high, facing)
	elif look == BakedRooms.ROUGH:
		build_courses(st, rng, from, to, low, high, facing)
	elif look in [BakedRooms.CANVAS, BakedRooms.LEATHER]:
		build_cloth(st, rng, look, from, to, low, high, facing, false)
	else:
		# Earth round a doorway: a plain slab of it, its face a little uneven.
		box(st, Vector3((from + to) * 0.5, (low + high) * 0.5, facing * 0.33), Vector3(to - from, high - low, 0.66 * absf(facing)),
			toned(EARTH, rng.randf_range(0.94, 1.0)))

## A box `size` across at `centre`, turned by `yaw` about the vertical and then `roll` about z, in one colour.
static func box(st: SurfaceTool, centre: Vector3, size: Vector3, colour: Color, roll: float = 0.0, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
	var h: Vector3 = size * 0.5
	for axis: int in range(3):
		for sign: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = sign
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			v[(axis + 2) % 3] = 1.0
			var middle: Vector3 = normal * h[axis]
			var du: Vector3 = u * h[(axis + 1) % 3]
			var dv: Vector3 = v * h[(axis + 2) % 3]
			quad(st, centre + basis * (middle - du - dv), centre + basis * (middle + du - dv), centre + basis * (middle + du + dv),
				centre + basis * (middle - du + dv), colour, basis * normal)

static func sheet_normals(points: Array[PackedVector3Array], facing: float) -> Array[PackedVector3Array]:
	var normals: Array[PackedVector3Array] = []
	var last: int = points.size() - 1
	for j: int in range(points.size()):
		var line := PackedVector3Array()
		var end: int = points[j].size() - 1
		for i: int in range(end + 1):
			var along: Vector3 = Vector3.RIGHT if i == 0 or i == end else points[j][i + 1] - points[j][i - 1]
			var up: Vector3 = points[mini(j + 1, last)][i] - points[maxi(j - 1, 0)][i]
			var normal: Vector3 = along.cross(up).normalized()
			line.append(normal if normal.z * facing >= 0.0 else -normal)
		normals.append(line)
	return normals

static func sheet(st: SurfaceTool, points: Array[PackedVector3Array], colours: Array[PackedColorArray],
		normals: Array[PackedVector3Array]) -> void:
	for j: int in range(points.size() - 1):
		for i: int in range(points[j].size() - 1):
			facet(st, [points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i]],
				[colours[j][i], colours[j][i + 1], colours[j + 1][i + 1], colours[j + 1][i]],
				[normals[j][i], normals[j][i + 1], normals[j + 1][i + 1], normals[j + 1][i]])

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, normal: Vector3) -> void:
	var n: Vector3 = normal.normalized()
	facet(st, [a, b, c, d], [colour, colour, colour, colour], [n, n, n, n])

static func facet(st: SurfaceTool, corners: Array[Vector3], colours: Array[Color], normals: Array[Vector3]) -> void:
	var turn: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if turn.length_squared() < 1e-12:
		turn = (corners[2] - corners[0]).cross(corners[3] - corners[0])
	var away: bool = turn.dot(normals[0] + normals[1] + normals[2] + normals[3]) > 0.0
	for index: int in ([0, 3, 2, 0, 2, 1] if away else [0, 1, 2, 0, 2, 3]):
		st.set_color(colours[index])
		st.set_normal(normals[index])
		st.set_uv(Vector2(corners[index].x + corners[index].z, corners[index].y))
		st.add_vertex(corners[index])
