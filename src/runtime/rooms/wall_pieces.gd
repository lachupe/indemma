class_name WallPieces
extends RefCounted
const LapSpy_wall_pieces = preload("res://tools/lap_spy.gd")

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

const MODELS: Dictionary = {
	"timber": {"wall": "res://assets/house_parts/bree/board-wall.glb", "wall_half": "res://assets/house_parts/bree/board-wall-half.glb",
		"wall_detail": "res://assets/house_parts/bree/board-wall.glb"},
	"rough": {"wall": "res://assets/house_parts/old_stone/wall.glb", "wall_half": "res://assets/house_parts/old_stone/wall-half.glb",
		"wall_detail": "res://assets/house_parts/old_stone/wall.glb"},
	"earth": {"wall": "res://assets/house_parts/earth_walls/wall.glb", "wall_half": "res://assets/house_parts/earth_walls/wall-half.glb",
		"wall_detail": "res://assets/house_parts/earth_walls/wall-roots.glb"},
}
const COURSES: Dictionary = {
	"timber": {"wall": "res://assets/house_parts/bree/board-wall.glb", "wall_half": "res://assets/house_parts/bree/board-wall-half.glb"},
	"rough": {"wall": "res://assets/house_parts/old_stone/wall.glb"},
	"earth": {"wall": "res://assets/house_parts/earth_walls/wall-course.glb", "wall_half": "res://assets/house_parts/earth_walls/wall-half-course.glb"},
}

## The plain upper course of `piece` ("wall", "wall_half") in `look` (COURSES), or null.
static func course(piece: String, look: String) -> Mesh:
	LapSpy_wall_pieces.lap("wall_pieces:78")
	var path: String = str((COURSES.get(look, {}) as Dictionary).get(piece, ""))
	LapSpy_wall_pieces.lap("wall_pieces:79")
	if path.is_empty() or not ResourceLoader.exists(path):
		LapSpy_wall_pieces.lap("wall_pieces:80")
		return null
	LapSpy_wall_pieces.lap("wall_pieces:81")
	return ModelMeshes.of("wall_pieces|%s|%s|course" % [look, piece], func() -> Mesh:
		var node: Node = (KitLoad.scene(path)).instantiate()
		var found: Mesh = GpuReadback.copy((node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
		node.free()
		found.resource_name = "wall_pieces_%s_%s_course" % [look, piece]
		found.set_meta(MODEL_META, true)
		return found)

static func prepare() -> Array[Callable]:
	LapSpy_wall_pieces.lap("wall_pieces:90")
	var out: Array[Callable] = []
	LapSpy_wall_pieces.lap("wall_pieces:91")
	for look: String in BakedRooms.PIECE_LOOKS:
		LapSpy_wall_pieces.lap("wall_pieces:92")
		for piece: String in PIECES:
			LapSpy_wall_pieces.lap("wall_pieces:93")
			out.append(func() -> void: mesh(piece, look))
		LapSpy_wall_pieces.lap("wall_pieces:94")
		for piece: String in (COURSES.get(look, {}) as Dictionary):
			LapSpy_wall_pieces.lap("wall_pieces:95")
			out.append(func() -> void: course(piece, look))
	LapSpy_wall_pieces.lap("wall_pieces:96")
	return out

## The meta a model's mesh carries (is_model()).
const MODEL_META: StringName = &"wall_piece_model"

## The piece `piece` of the look `look` (BakedRooms.TIMBER, ROUGH, EARTH), or null for a piece or look not built here:
## its model where one is installed (MODELS), else the shape built here.
static func mesh(piece: String, look: String) -> Mesh:
	LapSpy_wall_pieces.lap("wall_pieces:104")
	if not piece in PIECES or not look in BakedRooms.PIECE_LOOKS:
		LapSpy_wall_pieces.lap("wall_pieces:105")
		return null
	LapSpy_wall_pieces.lap("wall_pieces:106")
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
	LapSpy_wall_pieces.lap("wall_pieces:118")
	var path: String = DoorwayOpenings.look_gate(look) if piece == "gate" else str((MODELS.get(look, {}) as Dictionary).get(piece, ""))
	LapSpy_wall_pieces.lap("wall_pieces:119")
	if path.is_empty():
		LapSpy_wall_pieces.lap("wall_pieces:120")
		return null
	LapSpy_wall_pieces.lap("wall_pieces:121")
	if not ResourceLoader.exists(path):
		LapSpy_wall_pieces.lap("wall_pieces:122")
		if piece == "gate":
			LapSpy_wall_pieces.lap("wall_pieces:123")
			push_error("WallPieces: the doorway model %s of look %s is not installed (DoorwayOpenings.look_models(); tools/store.sh pull)" % [path, look])
		LapSpy_wall_pieces.lap("wall_pieces:124")
		return null
	LapSpy_wall_pieces.lap("wall_pieces:125")
	var node: Node = (KitLoad.scene(path)).instantiate()
	LapSpy_wall_pieces.lap("wall_pieces:126")
	var found: Mesh = null
	LapSpy_wall_pieces.lap("wall_pieces:127")
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		LapSpy_wall_pieces.lap("wall_pieces:128")
		found = (child as MeshInstance3D).mesh
		LapSpy_wall_pieces.lap("wall_pieces:129")
		break
	LapSpy_wall_pieces.lap("wall_pieces:130")
	node.free()
	LapSpy_wall_pieces.lap("wall_pieces:131")
	return GpuReadback.copy(found) if found != null else null

## Whether `mesh` is a piece's model (its texture is its colour: RoomMaterials draws it through the room's palette as
## a kit's piece is drawn, not in the built pieces' plain material).
static func is_model(mesh: Mesh) -> bool:
	LapSpy_wall_pieces.lap("wall_pieces:136")
	return mesh != null and mesh.has_meta(MODEL_META)

## Whether `mesh` is one of these pieces.
static func is_piece(mesh: Mesh) -> bool:
	LapSpy_wall_pieces.lap("wall_pieces:140")
	return mesh != null and mesh.resource_name.begins_with("wall_pieces_")

## The palette material a piece of `look` is drawn in, in the room's colours `tint` (the room's kit tint, a shade and a
## tone multiplied) and `saturation`: rock grain on stone and earth, none on boards.
static func material(look: String, tint: Color, saturation: float) -> ShaderMaterial:
	LapSpy_wall_pieces.lap("wall_pieces:145")
	var detail: int = Palette.DETAIL_NONE if look in [BakedRooms.TIMBER, BakedRooms.LOGS, BakedRooms.CANVAS, BakedRooms.LEATHER] else Palette.DETAIL_ROCK
	LapSpy_wall_pieces.lap("wall_pieces:146")
	return Palette.shade(MaterialLibrary.standard(Color.WHITE), tint, saturation, 0.0, detail)

static func build(piece: String, look: String) -> ArrayMesh:
	LapSpy_wall_pieces.lap("wall_pieces:149")
	var st := SurfaceTool.new()
	LapSpy_wall_pieces.lap("wall_pieces:150")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_wall_pieces.lap("wall_pieces:151")
	var rng := RandomNumberGenerator.new()
	LapSpy_wall_pieces.lap("wall_pieces:152")
	rng.seed = (look + ":" + piece).hash()
	LapSpy_wall_pieces.lap("wall_pieces:153")
	var half: float = 1.0 if piece == "wall_half" else HALF
	LapSpy_wall_pieces.lap("wall_pieces:154")
	if piece == "gate":
		LapSpy_wall_pieces.lap("wall_pieces:155")
		build_gate(st, rng, look)
	elif look == BakedRooms.TIMBER:
		LapSpy_wall_pieces.lap("wall_pieces:157")
		build_boards(st, rng, -half, half, 0.0, HEIGHT, -1.0, piece == "wall_detail")
	elif look == BakedRooms.LOGS:
		LapSpy_wall_pieces.lap("wall_pieces:159")
		build_logs(st, rng, -half, half, 0.0, HEIGHT, -1.0)
	elif look == BakedRooms.ROUGH:
		LapSpy_wall_pieces.lap("wall_pieces:161")
		build_courses(st, rng, -half, half, 0.0, HEIGHT, -1.0)
	elif look in [BakedRooms.CANVAS, BakedRooms.LEATHER]:
		LapSpy_wall_pieces.lap("wall_pieces:163")
		build_cloth(st, rng, look, -half, half, 0.0, HEIGHT, -1.0, piece == "wall_detail")
	else:
		LapSpy_wall_pieces.lap("wall_pieces:165")
		build_earth(st, rng, -half, half, HEIGHT, -1.0, piece == "wall_detail")
	LapSpy_wall_pieces.lap("wall_pieces:166")
	var made: ArrayMesh = GpuReadback.made(st)
	LapSpy_wall_pieces.lap("wall_pieces:167")
	made.surface_set_material(0, MaterialLibrary.standard(Color.WHITE))
	LapSpy_wall_pieces.lap("wall_pieces:168")
	return made

## A colour toned against ordinary country (Palette.toned()), a little lighter or darker by `shade`.
static func toned(colour: Color, shade: float) -> Color:
	LapSpy_wall_pieces.lap("wall_pieces:172")
	var base: Color = Palette.toned(colour, Palette.SATURATION)
	LapSpy_wall_pieces.lap("wall_pieces:173")
	return Color(clampf(base.r * shade, 0.0, 1.0), clampf(base.g * shade, 0.0, 1.0), clampf(base.b * shade, 0.0, 1.0))

## Upright boards from `from` to `to` along x, `low` to `high`, on the face towards `facing` z (-1 into the room, +1 the
## other way): the boards against the back, two rails across them and a post at each end, a plate along the top; the
## variant has a brace between the rails.
static func build_boards(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, low: float, high: float,
		facing: float, brace: bool) -> void:
	# `facing` carries the depth too: a doorway's surround is built at the depth the walls are drawn at (fill()).
	LapSpy_wall_pieces.lap("wall_pieces:181")
	var deep: float = absf(facing)
	LapSpy_wall_pieces.lap("wall_pieces:182")
	var count: int = maxi(1, roundi((to - from) / 0.5))
	LapSpy_wall_pieces.lap("wall_pieces:183")
	var width: float = (to - from) / count
	LapSpy_wall_pieces.lap("wall_pieces:184")
	for i: int in range(count):
		LapSpy_wall_pieces.lap("wall_pieces:185")
		var x: float = from + width * (i + 0.5)
		LapSpy_wall_pieces.lap("wall_pieces:186")
		var top: float = high - rng.randf_range(0.0, 0.05)
		LapSpy_wall_pieces.lap("wall_pieces:187")
		var thick: float = rng.randf_range(0.24, 0.3)
		LapSpy_wall_pieces.lap("wall_pieces:188")
		box(st, Vector3(x, (low + top) * 0.5, facing * thick * 0.5), Vector3(width - 0.035, top - low, thick * deep),
			toned(WOOD, rng.randf_range(0.86, 1.02)))
	LapSpy_wall_pieces.lap("wall_pieces:190")
	var post: float = 0.18
	LapSpy_wall_pieces.lap("wall_pieces:191")
	for end: float in [from + post * 0.5, to - post * 0.5]:
		LapSpy_wall_pieces.lap("wall_pieces:192")
		box(st, Vector3(end, (low + high) * 0.5, facing * 0.3), Vector3(post, high - low, 0.6 * deep), toned(WOOD_DARK, rng.randf_range(0.92, 1.0)))
	LapSpy_wall_pieces.lap("wall_pieces:193")
	for rail: float in [low + 0.95, low + (high - low) * 0.72]:
		LapSpy_wall_pieces.lap("wall_pieces:194")
		if rail + 0.11 < high - 0.25:
			LapSpy_wall_pieces.lap("wall_pieces:195")
			box(st, Vector3((from + to) * 0.5, rail, facing * 0.4), Vector3(to - from - post * 2.0, 0.22, 0.2 * deep), toned(WOOD_DARK, 0.95))
	LapSpy_wall_pieces.lap("wall_pieces:196")
	box(st, Vector3((from + to) * 0.5, high - 0.1, facing * 0.32), Vector3(to - from, 0.2, 0.64 * deep), toned(WOOD_DARK, 0.92))
	LapSpy_wall_pieces.lap("wall_pieces:197")
	if brace and to - from > 2.5:
		LapSpy_wall_pieces.lap("wall_pieces:198")
		var rise: float = (high - low) * 0.72 - 0.95
		LapSpy_wall_pieces.lap("wall_pieces:199")
		var run: float = (to - from) - post * 2.0
		LapSpy_wall_pieces.lap("wall_pieces:200")
		var length: float = sqrt(rise * rise + run * run)
		LapSpy_wall_pieces.lap("wall_pieces:201")
		box(st, Vector3((from + to) * 0.5, low + 0.95 + rise * 0.5, facing * 0.4), Vector3(length, 0.18, 0.18 * deep),
			toned(WOOD_DARK, 0.97), atan2(rise, run))

static func build_logs(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:206")
	var deep: float = absf(facing)
	LapSpy_wall_pieces.lap("wall_pieces:207")
	var side: float = signf(facing)
	LapSpy_wall_pieces.lap("wall_pieces:208")
	box(st, Vector3((from + to) * 0.5, (low + high) * 0.5, side * 0.12 * deep), Vector3(to - from, high - low, 0.24 * deep),
		toned(WOOD_DARK, 0.55))
	LapSpy_wall_pieces.lap("wall_pieces:210")
	var count: int = maxi(1, roundi((high - low) / LOG_THICK))
	LapSpy_wall_pieces.lap("wall_pieces:211")
	var thick: float = (high - low) / count
	LapSpy_wall_pieces.lap("wall_pieces:212")
	for i: int in range(count):
		LapSpy_wall_pieces.lap("wall_pieces:213")
		var radius: float = thick * 0.5 * rng.randf_range(0.97, 1.07)
		LapSpy_wall_pieces.lap("wall_pieces:214")
		trunk(st, Vector2(low + thick * (i + 0.5), side * 0.27 * deep), Vector2(minf(radius, thick * 0.53), radius * deep),
			Vector2(from, to), toned(WOOD, rng.randf_range(0.82, 1.06)), toned(CUT_WOOD, rng.randf_range(0.9, 1.05)))

static func trunk(st: SurfaceTool, centre: Vector2, radius: Vector2, ends: Vector2, bark: Color, cut: Color) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:218")
	for k: int in range(LOG_SIDES):
		LapSpy_wall_pieces.lap("wall_pieces:219")
		var corners: Array[Vector3] = []
		LapSpy_wall_pieces.lap("wall_pieces:220")
		var normals: Array[Vector3] = []
		LapSpy_wall_pieces.lap("wall_pieces:221")
		for step: int in [k, k + 1]:
			LapSpy_wall_pieces.lap("wall_pieces:222")
			var angle: float = TAU * step / LOG_SIDES
			LapSpy_wall_pieces.lap("wall_pieces:223")
			corners.append(Vector3(ends.x, centre.x + sin(angle) * radius.x, centre.y + cos(angle) * radius.y))
			LapSpy_wall_pieces.lap("wall_pieces:224")
			normals.append(Vector3(0.0, sin(angle) / radius.x, cos(angle) / radius.y).normalized())
		LapSpy_wall_pieces.lap("wall_pieces:225")
		var along := Vector3(ends.y - ends.x, 0.0, 0.0)
		LapSpy_wall_pieces.lap("wall_pieces:226")
		facet(st, [corners[0], corners[1], corners[1] + along, corners[0] + along], [bark, bark, bark, bark],
			[normals[0], normals[1], normals[1], normals[0]])
		LapSpy_wall_pieces.lap("wall_pieces:228")
		for end: Vector2 in [Vector2(ends.x, -1.0), Vector2(ends.y, 1.0)]:
			LapSpy_wall_pieces.lap("wall_pieces:229")
			var a := Vector3(end.x, corners[0].y, corners[0].z)
			LapSpy_wall_pieces.lap("wall_pieces:230")
			var b := Vector3(end.x, corners[1].y, corners[1].z)
			LapSpy_wall_pieces.lap("wall_pieces:231")
			var middle := Vector3(end.x, centre.x, centre.y)
			LapSpy_wall_pieces.lap("wall_pieces:232")
			quad(st, middle, a, b, middle, cut, Vector3(end.y, 0.0, 0.0))

## Stones laid dry in uneven courses from `from` to `to`, `low` to `high`, on the face towards `facing` z: each its own
## width, height, reach and tone, a little askew, the joints open between them, the top course broken off unevenly.
static func build_courses(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:238")
	var deep: float = absf(facing)
	LapSpy_wall_pieces.lap("wall_pieces:239")
	var y: float = low
	LapSpy_wall_pieces.lap("wall_pieces:240")
	var row: int = 0
	LapSpy_wall_pieces.lap("wall_pieces:241")
	while y < high - 0.08:
		LapSpy_wall_pieces.lap("wall_pieces:242")
		var tall: float = minf(rng.randf_range(0.38, 0.6), high - y)
		LapSpy_wall_pieces.lap("wall_pieces:243")
		var x: float = from - (rng.randf_range(0.0, 0.35) if row % 2 == 1 else 0.0)
		LapSpy_wall_pieces.lap("wall_pieces:244")
		while x < to - 0.05:
			LapSpy_wall_pieces.lap("wall_pieces:245")
			var wide: float = rng.randf_range(0.45, 1.05)
			LapSpy_wall_pieces.lap("wall_pieces:246")
			var left: float = maxf(x, from)
			LapSpy_wall_pieces.lap("wall_pieces:247")
			var right: float = minf(x + wide, to)
			LapSpy_wall_pieces.lap("wall_pieces:248")
			if right - left > 0.08:
				LapSpy_wall_pieces.lap("wall_pieces:249")
				var reach: float = rng.randf_range(0.62, 0.95) * deep
				LapSpy_wall_pieces.lap("wall_pieces:250")
				var sink: float = rng.randf_range(0.0, 0.06) if y + tall >= high - 0.01 else 0.0
				# The joints open between the stones; the lowest course stands on the floor.
				LapSpy_wall_pieces.lap("wall_pieces:252")
				var bottom: float = y + (0.0 if row == 0 else 0.0175)
				LapSpy_wall_pieces.lap("wall_pieces:253")
				var stone_height: float = tall - sink - 0.035
				# A little askew, and moved out by what that turns its back corner by: nothing reaches past the boundary.
				LapSpy_wall_pieces.lap("wall_pieces:255")
				var askew: float = rng.randf_range(-0.05, 0.05)
				LapSpy_wall_pieces.lap("wall_pieces:256")
				var out: float = absf(sin(askew)) * (right - left) * 0.5
				LapSpy_wall_pieces.lap("wall_pieces:257")
				box(st, Vector3((left + right) * 0.5, bottom + stone_height * 0.5, signf(facing) * (reach * 0.5 + out)),
					Vector3(right - left - 0.04, stone_height, reach), toned(STONE, rng.randf_range(0.86, 1.05)), 0.0, askew)
			LapSpy_wall_pieces.lap("wall_pieces:259")
			x += wide
		LapSpy_wall_pieces.lap("wall_pieces:260")
		y += tall
		LapSpy_wall_pieces.lap("wall_pieces:261")
		row += 1

static func build_earth(st: SurfaceTool, rng: RandomNumberGenerator, from: float, to: float, high: float, facing: float,
		roots: bool) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:265")
	var columns: int = maxi(4, roundi((to - from) * 3.0))
	LapSpy_wall_pieces.lap("wall_pieces:266")
	var rows: int = 12
	LapSpy_wall_pieces.lap("wall_pieces:267")
	var phase: float = rng.randf_range(0.0, TAU)
	LapSpy_wall_pieces.lap("wall_pieces:268")
	var points: Array[PackedVector3Array] = []
	LapSpy_wall_pieces.lap("wall_pieces:269")
	for j: int in range(rows + 1):
		LapSpy_wall_pieces.lap("wall_pieces:270")
		var line := PackedVector3Array()
		LapSpy_wall_pieces.lap("wall_pieces:271")
		var v: float = float(j) / rows
		LapSpy_wall_pieces.lap("wall_pieces:272")
		for i: int in range(columns + 1):
			LapSpy_wall_pieces.lap("wall_pieces:273")
			var u: float = float(i) / columns
			LapSpy_wall_pieces.lap("wall_pieces:274")
			var x: float = lerpf(from, to, u)
			LapSpy_wall_pieces.lap("wall_pieces:275")
			var inside: float = sin(u * PI)
			LapSpy_wall_pieces.lap("wall_pieces:276")
			var depth: float = 0.66 + 0.06 * sin(v * 7.0 + 1.3) \
				+ inside * (0.12 * sin(x * 2.1 + v * 5.0 + phase) + 0.08 * sin(x * 4.7 - v * 9.0 + phase * 2.0))
			LapSpy_wall_pieces.lap("wall_pieces:278")
			var y: float = v * high - (inside * (0.05 + 0.05 * sin(x * 3.3 + phase)) if j == rows else 0.0)
			LapSpy_wall_pieces.lap("wall_pieces:279")
			line.append(Vector3(x, y, facing * depth))
		LapSpy_wall_pieces.lap("wall_pieces:280")
		points.append(line)
	LapSpy_wall_pieces.lap("wall_pieces:281")
	var colours: Array[PackedColorArray] = []
	LapSpy_wall_pieces.lap("wall_pieces:282")
	for line: PackedVector3Array in points:
		LapSpy_wall_pieces.lap("wall_pieces:283")
		var tones := PackedColorArray()
		LapSpy_wall_pieces.lap("wall_pieces:284")
		for i: int in range(columns + 1):
			LapSpy_wall_pieces.lap("wall_pieces:285")
			var at: Vector3 = line[i]
			LapSpy_wall_pieces.lap("wall_pieces:286")
			tones.append(toned(EARTH, 0.94 + sin(float(i) / columns * PI)
				* (0.045 * sin(at.x * 0.8 + at.y * 0.6 + phase) + 0.032 * sin(at.x * 0.35 - at.y * 1.1 + phase * 2.0))))
		LapSpy_wall_pieces.lap("wall_pieces:288")
		colours.append(tones)
	LapSpy_wall_pieces.lap("wall_pieces:289")
	sheet(st, points, colours, sheet_normals(points, facing))
	LapSpy_wall_pieces.lap("wall_pieces:290")
	for i: int in range(columns):
		LapSpy_wall_pieces.lap("wall_pieces:291")
		var a: Vector3 = points[rows][i]
		LapSpy_wall_pieces.lap("wall_pieces:292")
		var b: Vector3 = points[rows][i + 1]
		LapSpy_wall_pieces.lap("wall_pieces:293")
		quad(st, a, b, Vector3(b.x, b.y, 0.0), Vector3(a.x, a.y, 0.0), toned(EARTH, 0.97), Vector3.UP)
	LapSpy_wall_pieces.lap("wall_pieces:294")
	for end: int in [0, columns]:
		LapSpy_wall_pieces.lap("wall_pieces:295")
		var out: Vector3 = Vector3.LEFT if end == 0 else Vector3.RIGHT
		LapSpy_wall_pieces.lap("wall_pieces:296")
		for j: int in range(rows):
			LapSpy_wall_pieces.lap("wall_pieces:297")
			var a: Vector3 = points[j][end]
			LapSpy_wall_pieces.lap("wall_pieces:298")
			var b: Vector3 = points[j + 1][end]
			LapSpy_wall_pieces.lap("wall_pieces:299")
			quad(st, a, b, Vector3(b.x, b.y, 0.0), Vector3(a.x, a.y, 0.0), toned(EARTH, 0.95), out)
	LapSpy_wall_pieces.lap("wall_pieces:300")
	for k: int in range(int((to - from) * 1.2)):
		LapSpy_wall_pieces.lap("wall_pieces:301")
		var x: float = rng.randf_range(from + 0.3, to - 0.3)
		LapSpy_wall_pieces.lap("wall_pieces:302")
		var y: float = rng.randf_range(0.3, high - 0.6)
		LapSpy_wall_pieces.lap("wall_pieces:303")
		var size: float = rng.randf_range(0.14, 0.26)
		LapSpy_wall_pieces.lap("wall_pieces:304")
		box(st, Vector3(x, y, facing * 0.64), Vector3(size * 1.4, size, size * 1.2), toned(STONE, rng.randf_range(0.9, 1.04)),
			rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3))
	LapSpy_wall_pieces.lap("wall_pieces:306")
	if roots:
		LapSpy_wall_pieces.lap("wall_pieces:307")
		for k: int in range(3):
			LapSpy_wall_pieces.lap("wall_pieces:308")
			var x: float = rng.randf_range(from + 0.4, to - 0.4)
			LapSpy_wall_pieces.lap("wall_pieces:309")
			var length: float = rng.randf_range(0.5, 1.1)
			LapSpy_wall_pieces.lap("wall_pieces:310")
			box(st, Vector3(x, high - 0.1 - length * 0.5, facing * 0.72), Vector3(0.05, length, 0.05), toned(ROOT, 1.0),
				0.0, rng.randf_range(-0.25, 0.25))

static func build_cloth(st: SurfaceTool, rng: RandomNumberGenerator, look: String, from: float, to: float, low: float,
		high: float, facing: float, flap: bool) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:315")
	var deep: float = absf(facing)
	LapSpy_wall_pieces.lap("wall_pieces:316")
	var leather: bool = look == BakedRooms.LEATHER
	LapSpy_wall_pieces.lap("wall_pieces:317")
	var base: Color = LEATHER if leather else CANVAS
	LapSpy_wall_pieces.lap("wall_pieces:318")
	var columns: int = maxi(4, roundi((to - from) * 6.0))
	LapSpy_wall_pieces.lap("wall_pieces:319")
	var rows: int = 8
	LapSpy_wall_pieces.lap("wall_pieces:320")
	var fold: float = (LEATHER_FOLD if leather else CLOTH_FOLD) * deep
	LapSpy_wall_pieces.lap("wall_pieces:321")
	var pitch: float = rng.randf_range(0.55, 0.7)
	LapSpy_wall_pieces.lap("wall_pieces:322")
	var phase: float = rng.randf_range(0.0, TAU)
	LapSpy_wall_pieces.lap("wall_pieces:323")
	var points: Array[PackedVector3Array] = []
	LapSpy_wall_pieces.lap("wall_pieces:324")
	for j: int in range(rows + 1):
		LapSpy_wall_pieces.lap("wall_pieces:325")
		var line := PackedVector3Array()
		LapSpy_wall_pieces.lap("wall_pieces:326")
		var v: float = float(j) / rows
		LapSpy_wall_pieces.lap("wall_pieces:327")
		for i: int in range(columns + 1):
			LapSpy_wall_pieces.lap("wall_pieces:328")
			var u: float = float(i) / columns
			LapSpy_wall_pieces.lap("wall_pieces:329")
			var x: float = lerpf(from, to, u)
			LapSpy_wall_pieces.lap("wall_pieces:330")
			var inside: float = sin(u * PI)
			LapSpy_wall_pieces.lap("wall_pieces:331")
			var depth: float = 0.16 * deep + inside * fold * (1.2 - 0.5 * v) * (0.5 + 0.5 * sin(x * TAU / pitch + phase)) \
				+ (0.08 * deep * (1.0 - v * 4.0) if v < 0.25 else 0.0)
			LapSpy_wall_pieces.lap("wall_pieces:333")
			var y: float = lerpf(low, high, v) - (inside * 0.12 if j == rows else 0.0)
			LapSpy_wall_pieces.lap("wall_pieces:334")
			line.append(Vector3(x, y, facing * depth))
		LapSpy_wall_pieces.lap("wall_pieces:335")
		points.append(line)
	LapSpy_wall_pieces.lap("wall_pieces:336")
	var colours: Array[PackedColorArray] = []
	LapSpy_wall_pieces.lap("wall_pieces:337")
	var behind: Array[PackedColorArray] = []
	LapSpy_wall_pieces.lap("wall_pieces:338")
	for line: PackedVector3Array in points:
		LapSpy_wall_pieces.lap("wall_pieces:339")
		var tones := PackedColorArray()
		LapSpy_wall_pieces.lap("wall_pieces:340")
		var backs := PackedColorArray()
		LapSpy_wall_pieces.lap("wall_pieces:341")
		for i: int in range(columns + 1):
			LapSpy_wall_pieces.lap("wall_pieces:342")
			var seam: bool = leather and i % maxi(1, columns / 4) == 0
			LapSpy_wall_pieces.lap("wall_pieces:343")
			tones.append(toned(base, CLOTH_SEAM if seam else CLOTH_TONE + CLOTH_STRIPE * sin(line[i].x * TAU / pitch + phase)))
			LapSpy_wall_pieces.lap("wall_pieces:344")
			backs.append(toned(base, 0.8))
		LapSpy_wall_pieces.lap("wall_pieces:345")
		colours.append(tones)
		LapSpy_wall_pieces.lap("wall_pieces:346")
		behind.append(backs)
	LapSpy_wall_pieces.lap("wall_pieces:347")
	sheet(st, points, colours, sheet_normals(points, facing))
	LapSpy_wall_pieces.lap("wall_pieces:348")
	sheet(st, points, behind, sheet_normals(points, -facing))
	LapSpy_wall_pieces.lap("wall_pieces:349")
	for end: float in [from + 0.06, to - 0.06]:
		LapSpy_wall_pieces.lap("wall_pieces:350")
		box(st, Vector3(end, (low + high) * 0.5, facing * 0.16), Vector3(CLOTH_POST, high - low, CLOTH_POST * deep), toned(WOOD_DARK, 0.95))
	LapSpy_wall_pieces.lap("wall_pieces:351")
	box(st, Vector3((from + to) * 0.5, high - 0.04, facing * 0.16), Vector3(to - from, 0.05, 0.05 * deep), toned(WOOD_DARK, 0.9))
	LapSpy_wall_pieces.lap("wall_pieces:352")
	if flap and to - from > 2.5:
		LapSpy_wall_pieces.lap("wall_pieces:353")
		var at: float = to - 0.55
		LapSpy_wall_pieces.lap("wall_pieces:354")
		box(st, Vector3(at, low + (high - low) * 0.45, facing * 0.32), Vector3(0.5, (high - low) * 0.75, 0.06 * deep),
			toned(base, 0.88), 0.08)
		LapSpy_wall_pieces.lap("wall_pieces:356")
		box(st, Vector3(at + 0.2, low + (high - low) * 0.5, facing * 0.36), Vector3(0.04, 0.12, 0.08 * deep), toned(WOOD_DARK, 0.9))
		LapSpy_wall_pieces.lap("wall_pieces:357")
		box(st, Vector3(from + 1.1, low + 1.6, facing * 0.3), Vector3(0.6, 0.5, 0.03 * deep), toned(base, 1.05), 0.05)

static func build_cloth_lid(slopes: SurfaceTool, gables: SurfaceTool, look: String, at: Vector3, cell: Vector3i,
		ridge_x: bool, rise: float, ends: Array[float]) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:361")
	var leather: bool = look == BakedRooms.LEATHER
	LapSpy_wall_pieces.lap("wall_pieces:362")
	var base: Color = LEATHER if leather else CANVAS
	LapSpy_wall_pieces.lap("wall_pieces:363")
	var swell: float = (LEATHER_FOLD if leather else CLOTH_FOLD) * LID_SWELL
	LapSpy_wall_pieces.lap("wall_pieces:364")
	var half: float = Grid.SIZE / 2.0
	LapSpy_wall_pieces.lap("wall_pieces:365")
	var width: float = HALF * 2.0
	LapSpy_wall_pieces.lap("wall_pieces:366")
	var along := Vector3.RIGHT if ridge_x else Vector3.FORWARD
	LapSpy_wall_pieces.lap("wall_pieces:367")
	var across := Vector3.FORWARD if ridge_x else Vector3.RIGHT
	LapSpy_wall_pieces.lap("wall_pieces:368")
	var seam: float = CLOTH_POST / width
	LapSpy_wall_pieces.lap("wall_pieces:369")
	var places: Array[float] = [0.0, seam, 0.25, 0.5, 0.75, 1.0 - seam, 1.0]
	LapSpy_wall_pieces.lap("wall_pieces:370")
	var panels: int = roundi(Grid.SIZE / width)
	LapSpy_wall_pieces.lap("wall_pieces:371")
	var rng := RandomNumberGenerator.new()
	LapSpy_wall_pieces.lap("wall_pieces:372")
	for side: float in [-1.0, 1.0]:
		LapSpy_wall_pieces.lap("wall_pieces:373")
		rng.seed = ("cloth:%d:%d:%d:%d" % [cell.x, cell.y, cell.z, int(side)]).hash()
		LapSpy_wall_pieces.lap("wall_pieces:374")
		for panel: int in range(panels):
			LapSpy_wall_pieces.lap("wall_pieces:375")
			var deep: Array[float] = [1.0, 1.0, rng.randf_range(0.6, 1.0), 1.0, rng.randf_range(0.6, 1.0), 1.0, 1.0]
			LapSpy_wall_pieces.lap("wall_pieces:376")
			var points: Array[PackedVector3Array] = []
			LapSpy_wall_pieces.lap("wall_pieces:377")
			for j: int in range(LID_ROWS + 1):
				LapSpy_wall_pieces.lap("wall_pieces:378")
				var v: float = float(j) / LID_ROWS
				LapSpy_wall_pieces.lap("wall_pieces:379")
				var line := PackedVector3Array()
				LapSpy_wall_pieces.lap("wall_pieces:380")
				for i: int in range(places.size()):
					LapSpy_wall_pieces.lap("wall_pieces:381")
					var run: float = (panel + places[i]) * width
					LapSpy_wall_pieces.lap("wall_pieces:382")
					var height: float = lid_height(v, rise) - swell * LID_DIPS[i] * deep[i] * sin(v * PI) \
						- LID_RIDGE_SAG * sin(run / Grid.SIZE * PI) * v
					LapSpy_wall_pieces.lap("wall_pieces:384")
					line.append(at + along * (run - half) + across * side * half * (1.0 - v) + Vector3.UP * height)
				LapSpy_wall_pieces.lap("wall_pieces:385")
				points.append(line)
			LapSpy_wall_pieces.lap("wall_pieces:386")
			var normals: Array[PackedVector3Array] = []
			LapSpy_wall_pieces.lap("wall_pieces:387")
			for j: int in range(LID_ROWS + 1):
				LapSpy_wall_pieces.lap("wall_pieces:388")
				var line := PackedVector3Array()
				LapSpy_wall_pieces.lap("wall_pieces:389")
				for i: int in range(places.size()):
					LapSpy_wall_pieces.lap("wall_pieces:390")
					var run: Vector3 = points[j][mini(i + 1, places.size() - 1)] - points[j][maxi(i - 1, 0)]
					LapSpy_wall_pieces.lap("wall_pieces:391")
					var climb: Vector3 = points[mini(j + 1, LID_ROWS)][i] - points[maxi(j - 1, 0)][i]
					LapSpy_wall_pieces.lap("wall_pieces:392")
					var normal: Vector3 = run.cross(climb).normalized()
					LapSpy_wall_pieces.lap("wall_pieces:393")
					line.append(normal if normal.y >= 0.0 else -normal)
				LapSpy_wall_pieces.lap("wall_pieces:394")
				normals.append(line)
			LapSpy_wall_pieces.lap("wall_pieces:395")
			for i: int in range(places.size() - 1):
				LapSpy_wall_pieces.lap("wall_pieces:396")
				var edge: bool = i == 0 or i == places.size() - 2
				LapSpy_wall_pieces.lap("wall_pieces:397")
				var left: Color = toned(base, CLOTH_SEAM if edge else lid_shade(i, deep))
				LapSpy_wall_pieces.lap("wall_pieces:398")
				var right: Color = toned(base, CLOTH_SEAM if edge else lid_shade(i + 1, deep))
				LapSpy_wall_pieces.lap("wall_pieces:399")
				for j: int in range(LID_ROWS):
					LapSpy_wall_pieces.lap("wall_pieces:400")
					facet(slopes, [points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i]],
						[left, right, right, left], [normals[j][i], normals[j][i + 1], normals[j + 1][i + 1], normals[j + 1][i]])
	LapSpy_wall_pieces.lap("wall_pieces:402")
	var marks: Array[float] = []
	LapSpy_wall_pieces.lap("wall_pieces:403")
	for k: int in range(-LID_ROWS, LID_ROWS + 1):
		LapSpy_wall_pieces.lap("wall_pieces:404")
		marks.append(half * k / LID_ROWS)
	LapSpy_wall_pieces.lap("wall_pieces:405")
	for panel: int in range(1, panels):
		LapSpy_wall_pieces.lap("wall_pieces:406")
		marks.append_array([panel * width - half - CLOTH_POST, panel * width - half + CLOTH_POST])
	LapSpy_wall_pieces.lap("wall_pieces:407")
	marks.sort()
	LapSpy_wall_pieces.lap("wall_pieces:408")
	for end: float in ends:
		LapSpy_wall_pieces.lap("wall_pieces:409")
		var face: Vector3 = at + along * end * half
		LapSpy_wall_pieces.lap("wall_pieces:410")
		for i: int in range(marks.size() - 1):
			LapSpy_wall_pieces.lap("wall_pieces:411")
			var middle: float = (marks[i] + marks[i + 1]) * 0.5 + half
			LapSpy_wall_pieces.lap("wall_pieces:412")
			var tone: Color = toned(base, CLOTH_SEAM if absf(middle - snappedf(middle, width)) < CLOTH_POST else CLOTH_TONE)
			LapSpy_wall_pieces.lap("wall_pieces:413")
			var low_left: Vector3 = face + across * marks[i]
			LapSpy_wall_pieces.lap("wall_pieces:414")
			var low_right: Vector3 = face + across * marks[i + 1]
			LapSpy_wall_pieces.lap("wall_pieces:415")
			var out: Vector3 = along * end
			LapSpy_wall_pieces.lap("wall_pieces:416")
			facet(gables, [low_left, low_right, low_right + Vector3.UP * lid_edge(1.0 - absf(marks[i + 1]) / half, rise),
				low_left + Vector3.UP * lid_edge(1.0 - absf(marks[i]) / half, rise)],
				[tone, tone, tone, tone], [out, out, out, out])

static func lid_height(v: float, rise: float) -> float:
	LapSpy_wall_pieces.lap("wall_pieces:421")
	return rise * v - LID_SAG * sin(v * PI)

static func lid_edge(v: float, rise: float) -> float:
	LapSpy_wall_pieces.lap("wall_pieces:424")
	var row: int = mini(floori(v * LID_ROWS), LID_ROWS - 1)
	LapSpy_wall_pieces.lap("wall_pieces:425")
	return lerpf(lid_height(float(row) / LID_ROWS, rise), lid_height(float(row + 1) / LID_ROWS, rise), v * LID_ROWS - row)

static func lid_shade(column: int, deep: Array[float]) -> float:
	LapSpy_wall_pieces.lap("wall_pieces:428")
	if LID_DIPS[column] >= 1.0:
		LapSpy_wall_pieces.lap("wall_pieces:429")
		return CLOTH_TONE - CLOTH_STRIPE * deep[column]
	LapSpy_wall_pieces.lap("wall_pieces:430")
	return CLOTH_TONE + (CLOTH_STRIPE if LID_DIPS[column] > 0.0 else 0.0)

static func build_gate(st: SurfaceTool, rng: RandomNumberGenerator, look: String) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:433")
	var clear: float = DoorwayOpenings.look_clear_half()
	LapSpy_wall_pieces.lap("wall_pieces:434")
	var top: float = DoorwayOpenings.look_clear_top()
	LapSpy_wall_pieces.lap("wall_pieces:435")
	var depth: float = DoorwayOpenings.look_depth()
	LapSpy_wall_pieces.lap("wall_pieces:436")
	var frame: float = 0.24
	LapSpy_wall_pieces.lap("wall_pieces:437")
	for facing: float in [-CaveKit.FACE_DEPTH, CaveKit.FACE_DEPTH]:
		LapSpy_wall_pieces.lap("wall_pieces:438")
		for x: Vector2 in [Vector2(-GATE_HALF, -clear - frame), Vector2(clear + frame, GATE_HALF)]:
			LapSpy_wall_pieces.lap("wall_pieces:439")
			fill(st, rng, look, x.x, x.y, 0.0, HEIGHT, facing)
		LapSpy_wall_pieces.lap("wall_pieces:440")
		fill(st, rng, look, -clear - frame, clear + frame, top + frame, HEIGHT, facing)
	LapSpy_wall_pieces.lap("wall_pieces:441")
	var post: Color = toned(WOOD_DARK, 0.95) if look in [BakedRooms.TIMBER, BakedRooms.LOGS, BakedRooms.CANVAS, BakedRooms.LEATHER] else toned(STONE, 1.0)
	LapSpy_wall_pieces.lap("wall_pieces:442")
	for side: float in [-1.0, 1.0]:
		LapSpy_wall_pieces.lap("wall_pieces:443")
		box(st, Vector3(side * (clear + frame * 0.5), (top + frame) * 0.5, 0.0), Vector3(frame, top + frame, depth), post)
	LapSpy_wall_pieces.lap("wall_pieces:444")
	box(st, Vector3(0.0, top + frame * 0.5, 0.0), Vector3((clear + frame) * 2.0 + 0.1, frame, depth), post)

## The look's wall over a stretch, on one face (the sign of `facing`), at the depth the walls are drawn at (its size,
## CaveKit.FACE_DEPTH: a doorway is drawn at full depth, the walls beside it at that share of theirs): round a doorway.
static func fill(st: SurfaceTool, rng: RandomNumberGenerator, look: String, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:450")
	if to - from < 0.05 or high - low < 0.05:
		LapSpy_wall_pieces.lap("wall_pieces:451")
		return
	LapSpy_wall_pieces.lap("wall_pieces:452")
	if look == BakedRooms.TIMBER:
		LapSpy_wall_pieces.lap("wall_pieces:453")
		build_boards(st, rng, from, to, low, high, facing, false)
	elif look == BakedRooms.LOGS:
		LapSpy_wall_pieces.lap("wall_pieces:455")
		build_logs(st, rng, from, to, low, high, facing)
	elif look == BakedRooms.ROUGH:
		LapSpy_wall_pieces.lap("wall_pieces:457")
		build_courses(st, rng, from, to, low, high, facing)
	elif look in [BakedRooms.CANVAS, BakedRooms.LEATHER]:
		LapSpy_wall_pieces.lap("wall_pieces:459")
		build_cloth(st, rng, look, from, to, low, high, facing, false)
	else:
		# Earth round a doorway: a plain slab of it, its face a little uneven.
		LapSpy_wall_pieces.lap("wall_pieces:462")
		box(st, Vector3((from + to) * 0.5, (low + high) * 0.5, facing * 0.33), Vector3(to - from, high - low, 0.66 * absf(facing)),
			toned(EARTH, rng.randf_range(0.94, 1.0)))

## A box `size` across at `centre`, turned by `yaw` about the vertical and then `roll` about z, in one colour.
static func box(st: SurfaceTool, centre: Vector3, size: Vector3, colour: Color, roll: float = 0.0, yaw: float = 0.0) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:467")
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
	LapSpy_wall_pieces.lap("wall_pieces:468")
	var h: Vector3 = size * 0.5
	LapSpy_wall_pieces.lap("wall_pieces:469")
	for axis: int in range(3):
		LapSpy_wall_pieces.lap("wall_pieces:470")
		for sign: float in [-1.0, 1.0]:
			LapSpy_wall_pieces.lap("wall_pieces:471")
			var normal := Vector3.ZERO
			LapSpy_wall_pieces.lap("wall_pieces:472")
			normal[axis] = sign
			LapSpy_wall_pieces.lap("wall_pieces:473")
			var u := Vector3.ZERO
			LapSpy_wall_pieces.lap("wall_pieces:474")
			var v := Vector3.ZERO
			LapSpy_wall_pieces.lap("wall_pieces:475")
			u[(axis + 1) % 3] = 1.0
			LapSpy_wall_pieces.lap("wall_pieces:476")
			v[(axis + 2) % 3] = 1.0
			LapSpy_wall_pieces.lap("wall_pieces:477")
			var middle: Vector3 = normal * h[axis]
			LapSpy_wall_pieces.lap("wall_pieces:478")
			var du: Vector3 = u * h[(axis + 1) % 3]
			LapSpy_wall_pieces.lap("wall_pieces:479")
			var dv: Vector3 = v * h[(axis + 2) % 3]
			LapSpy_wall_pieces.lap("wall_pieces:480")
			quad(st, centre + basis * (middle - du - dv), centre + basis * (middle + du - dv), centre + basis * (middle + du + dv),
				centre + basis * (middle - du + dv), colour, basis * normal)

static func sheet_normals(points: Array[PackedVector3Array], facing: float) -> Array[PackedVector3Array]:
	LapSpy_wall_pieces.lap("wall_pieces:484")
	var normals: Array[PackedVector3Array] = []
	LapSpy_wall_pieces.lap("wall_pieces:485")
	var last: int = points.size() - 1
	LapSpy_wall_pieces.lap("wall_pieces:486")
	for j: int in range(points.size()):
		LapSpy_wall_pieces.lap("wall_pieces:487")
		var line := PackedVector3Array()
		LapSpy_wall_pieces.lap("wall_pieces:488")
		var end: int = points[j].size() - 1
		LapSpy_wall_pieces.lap("wall_pieces:489")
		for i: int in range(end + 1):
			LapSpy_wall_pieces.lap("wall_pieces:490")
			var along: Vector3 = Vector3.RIGHT if i == 0 or i == end else points[j][i + 1] - points[j][i - 1]
			LapSpy_wall_pieces.lap("wall_pieces:491")
			var up: Vector3 = points[mini(j + 1, last)][i] - points[maxi(j - 1, 0)][i]
			LapSpy_wall_pieces.lap("wall_pieces:492")
			var normal: Vector3 = along.cross(up).normalized()
			LapSpy_wall_pieces.lap("wall_pieces:493")
			line.append(normal if normal.z * facing >= 0.0 else -normal)
		LapSpy_wall_pieces.lap("wall_pieces:494")
		normals.append(line)
	LapSpy_wall_pieces.lap("wall_pieces:495")
	return normals

static func sheet(st: SurfaceTool, points: Array[PackedVector3Array], colours: Array[PackedColorArray],
		normals: Array[PackedVector3Array]) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:499")
	for j: int in range(points.size() - 1):
		LapSpy_wall_pieces.lap("wall_pieces:500")
		for i: int in range(points[j].size() - 1):
			LapSpy_wall_pieces.lap("wall_pieces:501")
			facet(st, [points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i]],
				[colours[j][i], colours[j][i + 1], colours[j + 1][i + 1], colours[j + 1][i]],
				[normals[j][i], normals[j][i + 1], normals[j + 1][i + 1], normals[j + 1][i]])

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, normal: Vector3) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:506")
	var n: Vector3 = normal.normalized()
	LapSpy_wall_pieces.lap("wall_pieces:507")
	facet(st, [a, b, c, d], [colour, colour, colour, colour], [n, n, n, n])

static func facet(st: SurfaceTool, corners: Array[Vector3], colours: Array[Color], normals: Array[Vector3]) -> void:
	LapSpy_wall_pieces.lap("wall_pieces:510")
	var turn: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0])
	LapSpy_wall_pieces.lap("wall_pieces:511")
	if turn.length_squared() < 1e-12:
		LapSpy_wall_pieces.lap("wall_pieces:512")
		turn = (corners[2] - corners[0]).cross(corners[3] - corners[0])
	LapSpy_wall_pieces.lap("wall_pieces:513")
	var away: bool = turn.dot(normals[0] + normals[1] + normals[2] + normals[3]) > 0.0
	LapSpy_wall_pieces.lap("wall_pieces:514")
	for index: int in ([0, 3, 2, 0, 2, 1] if away else [0, 1, 2, 0, 2, 3]):
		LapSpy_wall_pieces.lap("wall_pieces:515")
		st.set_color(colours[index])
		LapSpy_wall_pieces.lap("wall_pieces:516")
		st.set_normal(normals[index])
		LapSpy_wall_pieces.lap("wall_pieces:517")
		st.set_uv(Vector2(corners[index].x + corners[index].z, corners[index].y))
		LapSpy_wall_pieces.lap("wall_pieces:518")
		st.add_vertex(corners[index])
