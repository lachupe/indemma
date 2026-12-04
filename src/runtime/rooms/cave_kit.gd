class_name CaveKit
extends RefCounted

# Semantic access to the modular cave meshes.
#
# Room code asks for a "wall" or a "pillar"; nothing outside this file knows which pack the
# mesh came from or what its file is called. Swapping the pack, or replacing it with
# procedural geometry, is then a change here rather than across the renderer.
#
# The pieces are open-topped -- floor and walls, no ceiling -- which is what the map's
# top-down camera needs: a cave reads as enclosed without the roof hiding what is in it.
#
# Source: Kenney Modular Cave Kit, CC0. See assets/cavekit/License.txt and
# data/asset-provenance.json.

## Two families of the same shapes, natural rock and worked stone (CaveRule, src/shared/map/cave_rule.gd, holds the rule
## half: which rooms are caves, which family, whether the pack is there; these names stay for the room code).
const FAMILIES: Dictionary = CaveRule.FAMILIES
const DEFAULT_FAMILY: String = CaveRule.DEFAULT_FAMILY
const ROOT: String = CaveRule.ROOT

## Semantic name -> the file that currently expresses it.
const PIECES: Dictionary = {
	"wall": CaveRule.WALL_FILE,
	"wall_half": "template-wall-half",
	"wall_detail": "template-wall-detail-a",
	"corner": "template-wall-corner",
	"pillar": "template-detail",
	"rubble": "template-floor-detail",
	"shelf": "template-floor-layer-raised",
	"gate": "gate",
	# A doorway standing open, where a wall kit has one beside its doorway with doors (WallKitRule); no family has.
	"gate_open": "gate-open",
	"gate_rock": "gate-rock",
	"stairs": "stairs",
}

## Native size of the pieces the room places by hand rather than on the wall grid.
## How much of a wall piece's depth one room builds. Two rooms share a boundary and each
## builds its own face, so each takes half and they meet at the plane between them.
const FACE_DEPTH: float = 0.5

## How deep a wall piece is, from its flat back to the far side of its rock. A wall sits
## with that back on the boundary and its body reaching into the room that built it, so two
## rooms sharing an edge meet back to back rather than reaching into each other.
const WALL_DEPTH: float = 2.16

const STAIRS_RISE: float = 8.6
const STAIRS_WIDTH: float = 4.0
const STAIRS_DEPTH: float = 8.0

## Width of one wall segment, which is also the kit's grid pitch. A sixteen-unit room is
## exactly four segments a side.
const SEGMENT: float = 4.0

static var _cache: Dictionary[String, Mesh] = {}
## The key prefix (FILE_KEY + the file's path) under which loaded() keeps each file's mesh with its far levels (FarLevels.with_levels(), a
## new mesh), so that one file is one mesh under every key that names it: a kit that borrows a piece shares it (one resource, batched
## alike), and the kit's key tells what it is (FIX.587: from f3617a5c6 each key held its own copy, and the elven house's doorway was no
## longer the elven one). No piece's or owner's name: key_of() passes it by.
const FILE_KEY: String = "file:"

static func path_of(piece: String, family: String) -> String:
	var file: String = str(PIECES.get(piece, ""))
	var pack: String = str(FAMILIES.get(family, FAMILIES[DEFAULT_FAMILY]))
	return "" if file.is_empty() else ROOT % [pack, file]

## The single mesh for a semantic piece, or null when the pack is absent.
##
## Flattened to a Mesh rather than instantiated as a scene: every room needs several of
## each, and sharing one resource keeps them batchable.
##
## `kit` is a wall kit (WallKitRule): where it stands in for `family` and has this piece, its piece; the family's own
## otherwise, piece by piece, and where the kit's file is not installed.
##
## `at` names the piece's place where the kit may draw it with one of several files (WallKitRule.variant()): the wall's
## seed, a doorway's edge, a corner's place. Remembered as "<kit>/<piece>/<file>", so piece_of() and owner_of() still
## say what it is; a wall's variant that stands plain is the kit's wall.
static func mesh(piece: String, family: String = DEFAULT_FAMILY, kit: String = "", at: String = "") -> Mesh:
	if not at.is_empty() and not kit.is_empty() and WallKitRule.base(kit) == family:
		var file: String = WallKitRule.variant(kit, piece, at)
		if file == WallKitRule.PLAIN:
			return mesh(WallKitRule.PLAIN, family, kit)
		if not file.is_empty():
			var varied: Mesh = loaded("%s/%s/%s" % [kit, piece, file], WallKitRule.ROOT % file)
			if varied != null:
				return varied
	if not kit.is_empty() and WallKitRule.base(kit) == family and WallKitRule.has_piece(kit, piece):
		var own: Mesh = loaded(kit + "/" + piece, WallKitRule.path_of(kit, piece))
		if own != null:
			return own
	return loaded(family + "/" + piece, path_of(piece, family))

## The first mesh of the scene at `path`, remembered under `key` ("<family or kit>/<piece>"), or null without the file.
static func loaded(key: String, path: String) -> Mesh:
	if _cache.has(key):
		return _cache[key]
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = KitLoad.scene(path)
	if packed == null:
		return null
	var node: Node3D = packed.instantiate()
	var found: Mesh = null
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		found = (child as MeshInstance3D).mesh
		break
	node.queue_free()
	if found == null:
		return null
	# A kit's doorway standing open may be the very file of its doorway (the elven archway, in which a door hangs the
	# kit's leaves and an open way nothing): its own copy of the mesh, so that piece_of() tells the two apart.
	if key.ends_with("/gate_open") and _cache.has(FILE_KEY + path):
		found = FarLevels.with_levels(GpuReadback.copy(found))   # its far levels (FEAT.314)
	else:
		if not _cache.has(FILE_KEY + path):
			_cache[FILE_KEY + path] = FarLevels.with_levels(found)
		found = _cache[FILE_KEY + path]
	_cache[key] = found
	return found

## The semantic piece a mesh mesh() gave is ("wall", "gate" ...), or "" for any other mesh: what RoomMaterials asks of a
## wall already built, to swap it for the same piece of another look (WallPieces, a wall kit). A family's piece or a
## kit's alike.
static func piece_of(found: Mesh) -> String:
	if found == null:
		return ""
	return key_of(found).get_slice("/", 1)

## What a mesh mesh() gave belongs to: its family ("natural", "worked") or its wall kit, or "" for any other mesh.
## A kit's piece is never a family's: a piece the kit has not is the family's own mesh, and says so here.
static func owner_of(found: Mesh) -> String:
	if found == null:
		return ""
	var key: String = key_of(found)
	return key.get_slice("/", 0) if key.contains("/") else ""

## The key piece_of() and owner_of() read a mesh's names from: a family's piece or a piece its wall kit has, before any other key
## holding the same mesh. Another builder may cache a kit's file under its own key (a low wall run's "low_wall_run/<style>", an arch's
## "dwarven_ruined/gate_ruin"), and in one Godot the cache outlives a test: the first key to hold a mesh named it, and a kit's gate
## loaded after a low wall run was no gate (wall_kits_smoke in the verifier's shared Godot, 2026-11-10).
## A kit's pillar parts ("<kit>/pillar_foot/<file>", parts_loaded()) are its pieces too, though no row of its `files`. "" where no key holds it.
static func key_of(found: Mesh) -> String:
	var other: String = ""
	for key: String in _cache:
		if _cache[key] != found or key.begins_with(DRAWN_KEY) or key.begins_with(FILE_KEY):
			continue
		var owner: String = key.get_slice("/", 0)
		if key.contains("/") and (FAMILIES.has(owner) or (WallKitRule.has(owner) and (WallKitRule.has_piece(owner, key.get_slice("/", 1)) or key.get_slice("/", 1).begins_with("pillar_")))):
			return key
		if other.is_empty():
			other = key
	return other

## The keys SideKitDraw reads the bake's kit modules under ("side_<pack>/<file>"): the same meshes as a family's or a kit's own pieces (one
## file, one mesh), but no piece's or owner's name. Read first (the world draws the bake's sides before rooms build), they named a family's
## wall "template-wall" and a dwarven kit's owner "side_wallkits", and a room's courses, looks and kit faces lost their piece (FEAT.67 S4c).
const DRAWN_KEY: String = "side_"

## The family a mesh mesh() gave is built in: its own, or its wall kit's base.
static func family_of(found: Mesh) -> String:
	var owner: String = owner_of(found)
	return WallKitRule.base(owner) if WallKitRule.has(owner) else owner

## The wall kit a mesh mesh() gave is a piece of, or "" for a family's own piece and any other mesh. Kits may share
## a file (the ruined and the defiled dwarven kits keep the dwarven doorway): the first of them that asked for it is
## named, so this says that a piece is a kit's and what such a kit's pieces are like, not which room's kit it was.
static func kit_of(found: Mesh) -> String:
	var owner: String = owner_of(found)
	return owner if WallKitRule.has(owner) else ""

## A wall kit's pillar in its three parts (WallKitRule.pillar_parts(): foot, shaft, head), or none where the kit has
## none or a file is not installed. Remembered as the kit's pieces "pillar_foot", "pillar_shaft", "pillar_head".
static func pillar_parts(kit: String, key: String = "") -> Array[Mesh]:
	return parts_loaded(kit, WallKitRule.pillar_parts(kit, key))

## The same for a wall look that is no kit's (a timber hall's post), remembered under the look's name.
static func look_pillar_parts(look: String) -> Array[Mesh]:
	return parts_loaded(look, WallKitRule.look_pillar_parts(look))

static func parts_loaded(owner: String, paths: PackedStringArray) -> Array[Mesh]:
	var found: Array[Mesh] = []
	for index: int in range(paths.size()):
		var part: Mesh = loaded("%s/pillar_%s/%s" % [owner, WallKitRule.PILLAR_PARTS[index], paths[index].get_file()], paths[index])
		if part == null:
			return []
		found.append(part)
	return found

## `kit`'s plain upper course for `piece` ("wall", "wall_half"; WallKitRule.course_of()), or null. Remembered as the
## kit's piece "<piece>_course".
static func course(kit: String, piece: String) -> Mesh:
	var path: String = WallKitRule.course_of(kit, piece)
	return null if path.is_empty() else loaded("%s/%s_course/%s" % [kit, piece, path.get_file()], path)

## A pillar of `parts` (pillar_parts()) stood `height` tall: [mesh, the height its foot stands at, its stretch
## upward] for each piece from the floor up. The foot and the head keep their size; between them the shaft is stood
## on itself as often as comes nearest its own height, each copy stretched alike to fill (by a third at the most).
## Under a ceiling lower than foot and head together, the two squeezed to it and no shaft.
static func pillar_stack(parts: Array[Mesh], height: float) -> Array:
	var stack: Array = []
	if parts.size() != 3 or height <= 0.0:
		return stack
	var foot: float = parts[0].get_aabb().end.y
	var shaft: float = parts[1].get_aabb().end.y
	var head: float = parts[2].get_aabb().end.y
	var between: float = height - foot - head
	if between < 0.05 or shaft <= 0.01:
		var squeeze: float = height / (foot + head)
		return [[parts[0], 0.0, squeeze], [parts[2], foot * squeeze, squeeze]]
	stack.append([parts[0], 0.0, 1.0])
	var count: int = maxi(1, roundi(between / shaft))
	for at: int in range(count):
		stack.append([parts[1], foot + between * at / count, between / (count * shaft)])
	stack.append([parts[2], height - head, 1.0])
	return stack

## The yaw that turns a wall piece so its carved side faces into the room.
##
## The pieces are modelled with the flat back at the origin and the rock reaching away
## along local -Z: boulders, an uneven top, rubble at the foot. Local +Z is a plain
## rectangle. So +Z is what points out of the room, and the detail falls inward.
##
## Verified by rendering the piece from both sides rather than read off the geometry: the
## vertex counts do not say which face is which, and getting it the wrong way round gives
## walls that are carved on the outside and blank where anyone can see them.
static func facing(normal: Vector3) -> float:
	return atan2(normal.x, normal.z)

## Where the wall segments of one side go: piece, offset along the side, and how much to
## stretch it sideways.
##
## A closed side is four full segments. An open one keeps the two outer segments, narrows
## the next pair to halves and leaves a gap in the middle, so the opening reads as a cave
## mouth rather than a missing wall.
##
## A doorway is the kit's own arch in the middle of the side, with a half segment either side
## of it. The door used to be a frame of boxes two and a half units tall standing in a gap the
## full height of the rock, which is four: there was open air over every lintel, the leaf was
## half the width of the gap, and neither had anything to do with the rock around them. The
## arch is modelled to sit between the kit's walls, and the kit's door leaf is modelled to sit
## in the arch, so a doorway now closes up to the rock on every side. The arch is carved on
## both faces, so it is built once rather than as a back-to-back pair (`single`).
##
## A cave's mouth onto the open country (MapPresentation.cave_mouth()) is laid out as a doorway is, with
## the kit's rock with a hole in it (`gate_rock`) in the middle in place of the arch, door or no door.
## Carved on both faces too, and deeper than the walls either side, so it reads from the country as a
## hole in the rock and from inside as the way out. Worked stone has no such piece: a mouth in it is
## the arch (KitFace.mouth_piece()).
## `wide` opens half the side rather than a quarter: a way on between two places under the sky, a street carrying on,
## where a gap a doorway wide read as a slot in the wall (MapRoomView.wide_sides).
static func segments(opening: bool, door: bool = false, mouth: bool = false, family: String = DEFAULT_FAMILY,
		wide: bool = false) -> Array[Dictionary]:
	if opening and mouth:
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
			{"piece": KitFace.mouth_piece(family), "offset": 0.0, "scale": 1.0, "single": true},
			{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	if not opening:
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall", "offset": -2.0, "scale": 1.0},
			{"piece": "wall", "offset": 2.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	if door:
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
			{"piece": "gate", "offset": 0.0, "scale": 1.0, "single": true},
			{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	if wide:
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	return [
		{"piece": "wall", "offset": -6.0, "scale": 1.0},
		{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
		{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
		{"piece": "wall", "offset": 6.0, "scale": 1.0},
	]

## The walls of a side with one gap `width` wide about `centre` (along the side, from its middle): where a way climbs
## through the wall to a raised room beside (RoomSides.build_side(), `through`), the gap stands where the way does
## (WayOpenings.plan()) and not at the side's middle, where segments() leaves it (TODO FEAT.12: "the opening, the stair
## and the arrows do not line up"). Each stretch either side is filled from the side's end inward: whole walls, then
## what is left as one wall or one half wall drawn as long as it is; nothing for less than SLIVER at a corner, which
## the wall of the side round the corner covers (its body reaches 1.19 in). A gap of SEGMENT at the middle gives
## segments()'s own four pieces.
const SLIVER: float = 1.0
static func segments_about(centre: float, width: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half: float = SEGMENT * 2.0
	for end: float in [-1.0, 1.0]:
		# From the side's end (`outer`) to the gap's edge (`inner`), walking inward.
		var outer: float = end * half
		var inner: float = clampf(centre + end * width * 0.5, -half, half)
		var left: float = absf(outer - inner)
		var at: float = outer
		while left >= SEGMENT - 0.001:
			result.append({"piece": "wall", "offset": at - end * SEGMENT * 0.5, "scale": 1.0})
			at -= end * SEGMENT
			left -= SEGMENT
		if left >= SEGMENT * 0.75:
			result.append({"piece": "wall", "offset": at - end * left * 0.5, "scale": left / SEGMENT})
		elif left >= SLIVER:
			result.append({"piece": "wall_half", "offset": at - end * left * 0.5, "scale": left / (SEGMENT * 0.5)})
	return result

## The way kit (assets/props/meshy-ways, its README has each piece's box and verdict; data/asset-provenance.json): the
## pieces that stand in the gap a way climbs through (WayOpenings chooses and places them). Each is one slice of wall
## with its opening right through, the same on both faces, so it is built once, not back to back.
const WAY_ROOT: String = "res://assets/props/meshy-ways/%s.glb"
const WAY_PIECES: Dictionary = {
	"way_mouth": "Way_Cave_Mouth_Narrow",
	"way_mouth_wide": "Way_Cave_Mouth_Wide",
	"way_cleft": "Way_Cave_Cleft_Tall",
	"way_lintel": "Way_Rock_Lintel",
	"way_timber": "Way_Mine_Timber_Opening",
	"way_arch": "Way_Stone_Arch_Plain",
}

## A piece of the way kit, or null where it is not installed. Remembered as "ways/<piece>": piece_of() names it, and
## it is no family's and no wall kit's (family_of() says "ways").
static func way_mesh(piece: String) -> Mesh:
	if not WAY_PIECES.has(piece):
		return null
	return loaded("ways/" + piece, WAY_ROOT % str(WAY_PIECES[piece]))

## The clear opening of the kit's arch, measured by casting rays through the piece (the same
## in both families): half its width at the jambs, the height of its crown, and half its depth
## through the wall. A door leaf must pass through this to swing, so it is sized to it.
const GATE_CLEAR_HALF: float = 1.35
const GATE_CLEAR_TOP: float = 3.41
const GATE_HALF_DEPTH: float = 0.7
## The same for the natural kit's rock with a hole in it, measured the same way: 1.95 wide from
## half a unit up to three, closing in above that to a crown at 3.6, and 2.45 deep. A leaf stands to
## ROCK_GATE_LEAF_TOP, its top corners tucked into the rock where the hole rounds over.
const ROCK_GATE_CLEAR_HALF: float = 0.975
const ROCK_GATE_CLEAR_TOP: float = 3.6
const ROCK_GATE_LEAF_TOP: float = 3.35
const ROCK_GATE_HALF_DEPTH: float = 1.227

## Where the room's builders take the piece KitFace.way_piece() names for a way through a kit-walled side (`answer`, its file decided there
## alone, w7a): {"piece", "family", "kit"} for mesh(), {} for none (a bare gap). A wall kit's own piece is the kit's (its base family); a look's
## doorway ("look/<look>/gate") is the family's arch, which RoomMaterials.dress_walls() dresses in the look; a pack's is that pack's family's.
static func way_source(answer: Dictionary, family: String) -> Dictionary:
	var file: String = str(answer.get("file", ""))
	var piece: String = str(answer.get("piece", ""))
	if file.is_empty() or piece.is_empty():
		return {}
	if bool(answer.get("own", false)):
		return {"piece": piece, "family": WallKitRule.base(str(answer["kit"])), "kit": str(answer["kit"])}
	if file.begins_with("look/"):
		return {"piece": piece, "family": family, "kit": ""}
	for pack_family: String in FAMILIES:
		if file.get_slice("/", 0) == str(FAMILIES[pack_family]):
			return {"piece": piece, "family": pack_family, "kit": ""}
	return {}

## The step of the rays opening() casts across a doorway's piece, in its own units.
const OPENING_STEP: float = 0.05

## The opening a doorway's piece leaves, measured on the mesh itself by rays through its depth (FIX.261, the user,
## 2026-10-23: "Door leafs leave open gaps, which are way too big"): {"half": half its widest width, "top": the height
## of its crown, "foot": its lowest}, in the mesh's own units, of its doorway_cells(); {} for a mesh with no doorway. GATE_CLEAR_HALF and GATE_CLEAR_TOP are what a leaf must pass to swing; this is what a shut leaf
## must cover. Once a mesh, kept on it as its meta OPENING_META.
const OPENING_META: StringName = &"doorway_opening"
static func opening(mesh: Mesh) -> Dictionary:
	if mesh == null:
		return {}
	if mesh.has_meta(OPENING_META):
		return mesh.get_meta(OPENING_META)
	var box: AABB = mesh.get_aabb()
	var shape: TriangleMesh = mesh.generate_triangle_mesh()
	var columns: int = maxi(1, ceili(box.size.x / OPENING_STEP))
	var rows: int = maxi(1, ceili(box.size.y / OPENING_STEP))
	var open: Dictionary[Vector2i, bool] = {}
	for row: int in range(rows):
		for column: int in range(columns):
			var at := Vector3(box.position.x + (column + 0.5) * OPENING_STEP, box.position.y + (row + 0.5) * OPENING_STEP, box.position.z - 1.0)
			if shape == null or shape.intersect_ray(at, Vector3.BACK).is_empty():
				open[Vector2i(column, row)] = true
	var found: Dictionary = {}
	var cells: Dictionary[Vector2i, bool] = doorway_cells(open, columns, rows)
	if not cells.is_empty():
		var half: float = 0.0
		var low: int = rows
		var high: int = -1
		for cell: Vector2i in cells:
			half = maxf(half, absf(box.position.x + (cell.x + 0.5) * OPENING_STEP) + OPENING_STEP * 0.5)
			low = mini(low, cell.y)
			high = maxi(high, cell.y)
		found = {"half": half, "top": box.position.y + (high + 1) * OPENING_STEP, "foot": box.position.y + low * OPENING_STEP}
	mesh.set_meta(OPENING_META, found)
	return found

## The doorway among the open cells `open` of a grid `columns` by `rows` over a piece (opening(), tools/door_gaps.gd): up the
## middle column from the lowest open cell near the foot for as long as it stays open, and in each of those rows the open
## run round the middle -- but a row whose run reaches the piece's edge, where the rays went round the piece (a hewn
## kit's rough outline), not through its doorway. A flood from the foot leaked out round the jambs there.
static func doorway_cells(open: Dictionary[Vector2i, bool], columns: int, rows: int) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	var middle: int = columns / 2
	var row: int = 0
	while row < maxi(rows / 4, 1) and not open.has(Vector2i(middle, row)):
		row += 1
	while open.has(Vector2i(middle, row)):
		var left: int = middle
		while open.has(Vector2i(left - 1, row)):
			left -= 1
		var right: int = middle
		while open.has(Vector2i(right + 1, row)):
			right += 1
		if left > 0 and right < columns - 1:
			for column: int in range(left, right + 1):
				cells[Vector2i(column, row)] = true
		row += 1
	return cells

## The clear opening a piece in a doorway leaves, for the leaf hung in it: half its width, the top of
## the leaf, and half its depth through the wall.
## `kit`: the wall kit the doorway is a piece of, whose own opening it is where the kit says one (WallKitRule).
static func clear_of(piece: String, kit: String = "") -> Vector3:
	if piece == "gate_rock":
		return Vector3(ROCK_GATE_CLEAR_HALF, ROCK_GATE_LEAF_TOP, ROCK_GATE_HALF_DEPTH)
	return WallKitRule.gate_clear(kit, Vector3(GATE_CLEAR_HALF, GATE_CLEAR_TOP, GATE_HALF_DEPTH))

## The door leaf that comes with the worked-stone arch, and its native size. It is modelled
## closed, three units wide and hinged at its +X edge, so that it overlaps the jambs by the
## rebate a real door rests against; `door_leaf()` hands back the mesh with its hinge at the
## origin and the leaf reaching along -X.
const LEAF_FILE: String = "res://assets/dungeonkit/gate-door.glb"
const LEAF_WIDTH: float = 3.0
const LEAF_HEIGHT: float = 3.6
const LEAF_THICKNESS: float = 0.8

## A wall kit's own door leaf (WallKitRule.leaf_of()), modelled at its true size, or null where the kit has none or its
## file is not installed: the shared leaf below is hung then. Remembered as the kit's piece "leaf" (kit_of() knows it).
static func kit_leaf(kit: String, name: String = "") -> Mesh:
	var own: WallKitRule.Leaf = WallKitRule.leaf_of(kit, name)
	return loaded("%s/leaf/%s" % [kit, own.path.get_file()], own.path) if own != null else null

## Where and how big the shared leaf (door_leaf()) hangs in an opening `size` across and high (FEAT.108 A, FEAT.141 package 8): the
## one rule every front that hangs it asks. The leaf is stretched to the opening's width and height exactly (never a fixed size, so
## it neither pokes out of the frame nor floats inside it), `thickness` deep, its middle at x = 0, its foot at y = 0 and its back at
## z = 0; the caller moves it to the opening's depth. Identity where the leaf has no extent.
static func leaf_fit(door: Mesh, size: Vector2, thickness: float) -> Transform3D:
	var bounds: AABB = door.get_aabb()
	var stretch := Vector3(size.x / maxf(bounds.size.x, 0.01), size.y / maxf(bounds.size.y, 0.01), thickness / maxf(bounds.size.z, 0.01))
	return Transform3D(Basis.from_scale(stretch), Vector3(-bounds.get_center().x * stretch.x, -bounds.position.y * stretch.y, -bounds.position.z * stretch.z))

## The door leaf mesh, or null without the worked-stone pack. There is one leaf for both
## families: a cave has no door of its own in its kit, and a door in rock is still a thing
## somebody hung there. A wall kit with a leaf of its own hangs that instead (kit_leaf()); this shared leaf, stretched
## to every opening, is the fallback until every kit has one (TODO A.13).
static func door_leaf() -> Mesh:
	if _cache.has("leaf"):
		return _cache["leaf"]
	var packed: PackedScene = KitLoad.scene(LEAF_FILE)
	if packed == null:
		return null
	var node: Node3D = packed.instantiate()
	var found: Mesh = null
	for child: Node in node.find_children("door", "MeshInstance3D", true, false):
		found = (child as MeshInstance3D).mesh
		break
	node.free()
	if found != null:
		_cache["leaf"] = found
	return found
