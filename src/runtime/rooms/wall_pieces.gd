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
## The kit arch's span and depth (CaveKit's gate piece, measured): a doorway here stands where it stood.
const GATE_HALF: float = 2.2
const GATE_DEPTH: float = 0.7
const PIECES: Array[String] = ["wall", "wall_half", "wall_detail", "gate"]

## The colours, authored in sRGB as the Nature Kit's TONES are: weathered boards and their darker posts, a grey field
## stone, and a brown earth. Muted, close to the palette's own wood, stone and dirt (Palette.TONES).
const WOOD := Color("6c5a47")
const WOOD_DARK := Color("58493b")
const STONE := Color("74726b")
const EARTH := Color("6e624f")
const ROOT := Color("5a4c3c")
## A tent's cloth (BakedRooms.CANVAS, LEATHER; wire what's read package 5): undyed canvas and tanned leather, muted.
const CANVAS := Color("958a73")
const LEATHER := Color("78624b")

## Models that stand for the built pieces where they are installed (docs/current/assets-and-models.md, "Semantic kits", made
## 2026-10-08 with Meshy): look -> piece -> file. Each is fitted to the built piece's own module, the doorway's
## opening spread to the kit arch's (tools/blender/fit_box.py, widen_opening.py), so RoomMaterials swaps it in as it
## swaps the built one. A piece with no file, or whose file is not there, is built. The doorway ("gate") is not here: which look's
## doorway is a model is DoorwayOpenings.LOOK_MODELS alone (FIX.922 review F1), the list its leaf is sized from.
const MODELS: Dictionary = {
	"timber": {"wall": "res://assets/wallkits/timber/wall.glb", "wall_half": "res://assets/wallkits/timber/wall-half.glb",
		"wall_detail": "res://assets/wallkits/timber/wall-braced.glb"},
	# The rough stone set (Meshy image-to-3D meshy-t2.5, 2026-11-15, module:rough-stone-wall-set), each fitted by one uniform scale.
	"rough": {"wall": "res://assets/wallkits/rough/wall.glb", "wall_half": "res://assets/wallkits/rough/wall-half.glb",
		"wall_detail": "res://assets/wallkits/rough/wall-variant.glb"},
}
## A look's plain upper course by piece, what a wall raised with its ceiling is carried up in (course()): the timber
## wall without its rails and sill (the Towering Stable's wall repeated them up the wall like storeys).
const COURSES: Dictionary = {
	"timber": {"wall": "res://assets/wallkits/timber/wall-course.glb", "wall_half": "res://assets/wallkits/timber/wall-half-course.glb"},
	"rough": {"wall": "res://assets/wallkits/rough/wall-course.glb"},
}

## The plain upper course of `piece` ("wall", "wall_half") in `look` (COURSES), or null.
static func course(piece: String, look: String) -> Mesh:
	var path: String = str((COURSES.get(look, {}) as Dictionary).get(piece, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return MaterialLibrary.shapes().built("wall_pieces|%s|%s|course" % [look, piece], func() -> Mesh:
		var node: Node = (KitLoad.scene(path)).instantiate()
		var found: Mesh = GpuReadback.copy((node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
		node.free()
		found.resource_name = "wall_pieces_%s_%s_course" % [look, piece]
		found.set_meta(MODEL_META, true)
		return found)

## The meta a model's mesh carries (is_model()).
const MODEL_META: StringName = &"wall_piece_model"

## The piece `piece` of the look `look` (BakedRooms.TIMBER, ROUGH, EARTH), or null for a piece or look not built here:
## its model where one is installed (MODELS), else the shape built here.
static func mesh(piece: String, look: String) -> Mesh:
	if not piece in PIECES or not look in BakedRooms.PIECE_LOOKS:
		return null
	return MaterialLibrary.shapes().built("wall_pieces|%s|%s" % [look, piece], func() -> Mesh:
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
		if piece == "gate":       # the leaf is sized from the model's opening (DoorwayOpenings.of()): a built gate in its place would not fit it
			push_error("WallPieces: the doorway model %s of look %s is not installed (DoorwayOpenings.LOOK_MODELS; tools/store.sh pull)" % [path, look])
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
	var detail: int = Palette.DETAIL_NONE if look in [BakedRooms.TIMBER, BakedRooms.CANVAS, BakedRooms.LEATHER] else Palette.DETAIL_ROCK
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
	elif look == BakedRooms.ROUGH:
		build_courses(st, rng, -half, half, 0.0, HEIGHT, -1.0)
	elif look in [BakedRooms.CANVAS, BakedRooms.LEATHER]:
		build_cloth(st, rng, look, -half, half, 0.0, HEIGHT, -1.0, piece == "wall_detail")
	else:
		build_earth(st, rng, -half, half, HEIGHT, -1.0, piece == "wall_detail")
	var made: ArrayMesh = st.commit()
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

## Packed earth from `from` to `to` up to about `high`, on the face towards `facing` z: a face bulging unevenly in and
## out, the same depth at both ends whatever the piece (so pieces side by side meet, mirrored or not), capped over the
## top and at the ends, with a few stones in it and, in the variant, roots hanging from the top.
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
			# The ends' depth follows the height alone; the bulges grow towards the middle.
			var inside: float = sin(u * PI)
			var depth: float = 0.66 + 0.06 * sin(v * 7.0 + 1.3) \
				+ inside * (0.12 * sin(x * 2.1 + v * 5.0 + phase) + 0.08 * sin(x * 4.7 - v * 9.0 + phase * 2.0))
			var y: float = v * high - (inside * (0.05 + 0.05 * sin(x * 3.3 + phase)) if j == rows else 0.0)
			line.append(Vector3(x, y, facing * depth))
		points.append(line)
	for j: int in range(rows):
		for i: int in range(columns):
			# Lighter and darker in patches some quads across, by where the quad is on the wall. By its index, 1.7 and
			# 2.3 radians a quad, every quad was the other shade of its neighbours: a checkerboard of two browns (the
			# Dusty Cellar, 11145, in the off-screen pictures of 2026-10-08).
			var middle: Vector3 = (points[j][i] + points[j + 1][i + 1]) * 0.5
			var shade: float = 0.94 + 0.035 * sin(middle.x * 0.8 + middle.y * 0.6 + phase) + 0.025 * sin(middle.x * 0.35 - middle.y * 1.1 + phase * 2.0)
			var colour: Color = toned(EARTH, shade)
			# Lit as the bulge lies: the quad's own normal, towards the face's side.
			var normal: Vector3 = (points[j][i + 1] - points[j][i]).cross(points[j + 1][i] - points[j][i]).normalized()
			if normal.z * facing < 0.0:
				normal = -normal
			quad(st, points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i], colour, normal)
	# The top, from the face back to the boundary, and the two ends.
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

## A tent's wall from `from` to `to`, `low` to about `high`, on the face towards `facing` z: cloth hung from a ridge
## line between two poles, falling in soft vertical folds, the top sagging a little between the poles and the hem
## flaring out at the foot; leather a little stiffer, its folds shallower and its panels stitched in seams. The
## variant has a flap tied back and a patch. Both sides of the sheet are drawn (the cloth is thin; its back is the
## boundary's side). Nothing natural here: the cloth is a made thing on straight poles.
static func build_cloth(st: SurfaceTool, rng: RandomNumberGenerator, look: String, from: float, to: float, low: float,
		high: float, facing: float, flap: bool) -> void:
	var deep: float = absf(facing)
	var leather: bool = look == BakedRooms.LEATHER
	var base: Color = LEATHER if leather else CANVAS
	var columns: int = maxi(4, roundi((to - from) * 6.0))
	var rows: int = 8
	var fold: float = (0.05 if leather else 0.08) * deep
	var pitch: float = rng.randf_range(0.55, 0.7)
	var phase: float = rng.randf_range(0.0, TAU)
	var points: Array[PackedVector3Array] = []
	for j: int in range(rows + 1):
		var line := PackedVector3Array()
		var v: float = float(j) / rows
		for i: int in range(columns + 1):
			var u: float = float(i) / columns
			var x: float = lerpf(from, to, u)
			# Folds deeper towards the foot, none at the poles so pieces side by side meet; the hem flares out.
			var inside: float = sin(u * PI)
			var depth: float = 0.16 * deep + inside * fold * (1.2 - 0.5 * v) * (0.5 + 0.5 * sin(x * TAU / pitch + phase)) \
				+ (0.08 * deep * (1.0 - v * 4.0) if v < 0.25 else 0.0)
			var y: float = lerpf(low, high, v) - (inside * 0.12 if j == rows else 0.0)
			line.append(Vector3(x, y, facing * depth))
		points.append(line)
	for j: int in range(rows):
		for i: int in range(columns):
			var middle: Vector3 = (points[j][i] + points[j + 1][i + 1]) * 0.5
			# The folds lit as they lie: a little lighter on the crest, darker in the trough.
			var crest: float = sin(middle.x * TAU / pitch + phase)
			var colour: Color = toned(base, 0.94 + 0.05 * crest)
			if leather and i % maxi(1, columns / 4) == 0:
				colour = toned(base, 0.86)
			var normal: Vector3 = (points[j][i + 1] - points[j][i]).cross(points[j + 1][i] - points[j][i]).normalized()
			if normal.z * facing < 0.0:
				normal = -normal
			quad(st, points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i], colour, normal)
			quad(st, points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i], toned(base, 0.8), -normal)
	# The poles at the ends and the ridge line along the top.
	for end: float in [from + 0.06, to - 0.06]:
		box(st, Vector3(end, (low + high) * 0.5, facing * 0.16), Vector3(0.11, high - low, 0.11 * deep), toned(WOOD_DARK, 0.95))
	box(st, Vector3((from + to) * 0.5, high - 0.04, facing * 0.16), Vector3(to - from, 0.05, 0.05 * deep), toned(WOOD_DARK, 0.9))
	if flap and to - from > 2.5:
		# A flap tied back at a pole, and a patch sewn on.
		var at: float = to - 0.55
		box(st, Vector3(at, low + (high - low) * 0.45, facing * 0.32), Vector3(0.5, (high - low) * 0.75, 0.06 * deep),
			toned(base, 0.88), 0.08)
		box(st, Vector3(at + 0.2, low + (high - low) * 0.5, facing * 0.36), Vector3(0.04, 0.12, 0.08 * deep), toned(WOOD_DARK, 0.9))
		box(st, Vector3(from + 1.1, low + 1.6, facing * 0.3), Vector3(0.6, 0.5, 0.03 * deep), toned(base, 1.05), 0.05)

## A doorway in the look's wall: posts and a lintel round its opening (DoorwayOpenings.LOOK_CLEAR_HALF, LOOK_CLEAR_TOP: the one owner of the opening a way's leaf is sized from, FIX.922,
## the way's leaf fills it, WaySides.row()), the look's wall either side of it and over it, faced both ways.
static func build_gate(st: SurfaceTool, rng: RandomNumberGenerator, look: String) -> void:
	var clear: float = DoorwayOpenings.LOOK_CLEAR_HALF
	var top: float = DoorwayOpenings.LOOK_CLEAR_TOP
	var frame: float = 0.24
	for facing: float in [-CaveKit.FACE_DEPTH, CaveKit.FACE_DEPTH]:
		for x: Vector2 in [Vector2(-GATE_HALF, -clear - frame), Vector2(clear + frame, GATE_HALF)]:
			fill(st, rng, look, x.x, x.y, 0.0, HEIGHT, facing)
		fill(st, rng, look, -clear - frame, clear + frame, top + frame, HEIGHT, facing)
	var post: Color = toned(WOOD_DARK, 0.95) if look in [BakedRooms.TIMBER, BakedRooms.CANVAS, BakedRooms.LEATHER] else toned(STONE, 1.0)
	for side: float in [-1.0, 1.0]:
		box(st, Vector3(side * (clear + frame * 0.5), (top + frame) * 0.5, 0.0), Vector3(frame, top + frame, DoorwayOpenings.LOOK_DEPTH), post)
	box(st, Vector3(0.0, top + frame * 0.5, 0.0), Vector3((clear + frame) * 2.0 + 0.1, frame, DoorwayOpenings.LOOK_DEPTH), post)

## The look's wall over a stretch, on one face (the sign of `facing`), at the depth the walls are drawn at (its size,
## CaveKit.FACE_DEPTH: a doorway is drawn at full depth, the walls beside it at that share of theirs): round a doorway.
static func fill(st: SurfaceTool, rng: RandomNumberGenerator, look: String, from: float, to: float, low: float, high: float,
		facing: float) -> void:
	if to - from < 0.05 or high - low < 0.05:
		return
	if look == BakedRooms.TIMBER:
		build_boards(st, rng, from, to, low, high, facing, false)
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

## A flat four-sided face a, b, c, d (in order round it) whose front looks along `normal`, in one colour; wound as Godot
## draws a front face whichever way round the corners were given.
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, normal: Vector3) -> void:
	var facing: Vector3 = (b - a).cross(c - a)
	if facing.length_squared() < 1e-12:
		facing = (c - a).cross(d - a)
	# Godot's front faces are wound clockwise as seen from in front: their cross product points away from the viewer.
	var corners: Array[Vector3] = [a, b, c, d]
	if facing.dot(normal) > 0.0:
		corners = [a, d, c, b]
	var n: Vector3 = normal.normalized()
	for index: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(colour)
		st.set_normal(n)
		st.set_uv(Vector2(corners[index].x + corners[index].z, corners[index].y))
		st.add_vertex(corners[index])
