class_name LowWallRun
extends RefCounted

## A low wall along a closed side of dressed stone, in place of the room-high wall (RoomSides.build_side()): the side
## kinds "parapet" (a wall top's battlement, FIX.71: Atop the City Wall 1710 and the others MapPresentation.wall_top()
## finds) and "low_wall" (a town's edge its area states a low wall, FIX.57's rest: the elven towns that name no wall).
## Each is one Meshy piece 4 units long (CaveKit.SEGMENT), its ends cut flat so sections stand end to end, set in a
## straight row from corner to corner on the room's side of the line, nothing wandering: a built thing.
##
## Not a band (RoomBands, native/band_body): the side stays the coarse kind stone, which no band draws.
##
## Corners: a row along a north or south side runs the whole side; one along a west or east side stops a wall's
## thickness short of each corner, so two rows meeting at a corner neither overlap nor leave a gap.

## Side kind, or side kind and make ("parapet_elven"), -> {file under assets/wallkits (WallKitRule.ROOT), thick: its depth
## across the side in units}. The parapet of Men (Fornost) and of the Elves (the Grey Havens, MapPresentation.
## parapet_make(), the user 2026-10-15), the elven low garden wall, and the turf crest of Caras Galadhon's green earth
## wall (earth_wall, MapPresentation.earth_wall_top(), 2026-10-15).
const PIECES: Dictionary = {
	"parapet": {"file": "low_walls/parapet-mannish", "thick": 0.6, "name": "Parapet"},
	"parapet_elven": {"file": "low_walls/parapet-elven", "thick": 0.6, "name": "ParapetElven"},
	"low_wall": {"file": "low_walls/low-wall-elven", "thick": 0.5, "name": "LowWall"},
	"earth_wall": {"file": "low_walls/earth-wall-crest", "thick": 1.0, "name": "EarthWall"},
	# An open timber watch platform's rail (MapPresentation.watch_platform(), the user at 98356, 2026-10-25: "open with
	# roof and some half walls"): built here (timber_rail()), no Meshy piece.
	"parapet_timber": {"built": true, "thick": 0.36, "name": "ParapetTimber"},
	# A palisaded settlement's outer ring (PalisadeRing, FEAT.200): the urgent batch's village palisade run,
	# a Meshy piece of the props pack (`path`), centred on its origin, stood at its own height (`height`).
	"palisade": {"path": "res://assets/props/meshy-urgent/Palisade_Run_Village.glb", "thick": 0.44, "height": 2.4, "length": 4.0,
		"name": "Palisade"},
	# A hedge ring's run (HedgeRing, Bree's "towering hedge"): the laid hedgerow, drawn tall and thick.
	"hedge": {"path": "res://assets/props/meshy-next/Hedgerow_Run_Laid.glb", "thick": 1.4, "height": 2.6, "length": 3.2, "name": "Hedge"},
}

## A timber rail's height over the floor (timber_rail()): waist to chest high, the land seen over it.
const RAIL_HEIGHT: float = 1.3
## How high its boards reach, under the top rail.
const RAIL_BOARDS: float = 1.08

## Whether `style` (MapPresentation.side_style()'s kind) is built here.
static func applies(style: String) -> bool:
	return PIECES.has(style)

## The piece a side style ({kind, make?}, MapPresentation.side_style()) is built of: its kind and make where such a
## piece exists ("parapet_elven"), else its kind.
static func piece_of(style: Dictionary) -> String:
	var kind: String = str(style.get("kind", ""))
	var make: String = str(style.get("make", ""))
	return kind + "_" + make if not make.is_empty() and PIECES.has(kind + "_" + make) else kind

## The piece of side kind `style`, or null where its file is missing.
static func mesh(style: String) -> Mesh:
	if not PIECES.has(style):
		return null
	if bool((PIECES[style] as Dictionary).get("built", false)):
		return timber_rail()
	var spec: Dictionary = PIECES[style]
	if spec.has("path"):
		return CaveKit.loaded("low_wall_run/" + style, str(spec["path"]))
	return CaveKit.loaded("low_wall_run/" + style, WallKitRule.ROOT % str(spec["file"]))

## The row of pieces of side kind `style` along side `side` (`plane` its middle) into `surface`, `lift` the shell's;
## `height` the hand's (side_kinds' numeric `height`: the Roof of Elostirion's, low enough to be seen over), the
## piece's own where not finite. False where the piece is missing (the caller builds the wall as before).
static func build(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, style: String, lift: float = 0.0,
		height: float = NAN) -> bool:
	var piece: Mesh = mesh(style)
	if piece == null:
		return false
	var spec: Dictionary = PIECES[style]
	var thick: float = float(spec["thick"])
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var box: AABB = piece.get_aabb()
	var native: Vector3 = box.size.max(Vector3.ONE * 0.01)
	if not is_finite(height) and spec.has("height"):
		height = float(spec["height"])
	var half: float = Grid.SIZE * 0.5 - (thick if side % 2 == 0 else 0.0)
	# A piece's own length along the side: its `length` where its mesh is not drawn at its size (a Meshy piece).
	var unit: float = float(spec.get("length", native.x))
	var spans: Array[Vector2] = [Vector2(-half, half)]
	var material: ShaderMaterial = WallPieces.material(MaterialRule.TIMBER, view.kit_tint, view.kit_saturation) \
		if bool(spec.get("built", false)) else Palette.shade(piece.surface_get_material(0) as StandardMaterial3D, WallKitRule.OWN_COLOUR, 1.0)
	for span: Vector2 in spans:
		if span.y - span.x < 0.5:
			continue
		var count: int = maxi(1, roundi((span.y - span.x) / unit))
		var length: float = (span.y - span.x) / count
		for i: int in range(count):
			place_piece(view, surface, piece, spec, plane, normal, tangent, span.x + length * (i + 0.5), length, thick, height, native, box, lift, material)
	return true

## One piece of a row (build()) at `along` the side, `length` long.
static func place_piece(view: MapRoomView, surface: Node3D, piece: Mesh, spec: Dictionary, plane: Vector3, normal: Vector3,
		tangent: Vector3, along: float, length: float, thick: float, height: float, native: Vector3, box: AABB, lift: float,
		material: Material) -> void:
	var at: Vector3 = plane - normal * (thick * 0.5) + tangent * along
	at.y += RoomGroundFrame.lowest_ground(view, at, length * 0.5, tangent, normal) - lift
	var node := MeshInstance3D.new()
	node.name = str(spec["name"])
	node.mesh = piece
	node.position = at
	node.rotation = Vector3(0.0, CaveKit.facing(normal), 0.0)
	node.scale = Vector3(length / native.x, height / native.y if is_finite(height) and height > 0.0 else 1.0, thick / native.z)
	# A piece centred on its origin (a `path` piece) is set on its foot and centred on its line.
	if spec.has("path"):
		node.position += Basis.from_euler(node.rotation) * (-Vector3(box.get_center().x, box.position.y, box.get_center().z) * node.scale)
	node.material_override = material
	node.set_meta("opaque_material", material)
	surface.add_child(node, true)

## A section of an open watch platform's timber rail (parapet_timber), CaveKit.SEGMENT long along x, centred on the origin
## across z, standing from y 0: the upright boards of a half wall up to RAIL_BOARDS, a post at each end, a rail behind the
## boards and a flat top rail at RAIL_HEIGHT to lean on. Its colours are in its vertex colours, toned as WallPieces' boards
## are, and it is drawn in WallPieces.material(); built once and shared (MaterialLibrary.shapes()).
static func timber_rail() -> Mesh:
	return MaterialLibrary.shapes().built("low_wall_run|timber_rail", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = "parapet_timber".hash()
		var half: float = CaveKit.SEGMENT * 0.5
		var post: float = 0.2
		var count: int = 8
		var width: float = (2.0 * half - post * 2.0) / count
		for i: int in range(count):
			var x: float = -half + post + width * (i + 0.5)
			var top: float = RAIL_BOARDS - rng.randf_range(0.0, 0.06)
			WallPieces.box(st, Vector3(x, top * 0.5, 0.0), Vector3(width - 0.05, top, rng.randf_range(0.1, 0.14)),
				WallPieces.toned(WallPieces.WOOD, rng.randf_range(0.86, 1.02)))
		for end: float in [-half + post * 0.5, half - post * 0.5]:
			WallPieces.box(st, Vector3(end, RAIL_HEIGHT * 0.5, 0.0), Vector3(post, RAIL_HEIGHT, 0.26),
				WallPieces.toned(WallPieces.WOOD_DARK, 0.95))
		WallPieces.box(st, Vector3(0.0, 0.45, 0.11), Vector3(2.0 * half - post * 2.0, 0.16, 0.1), WallPieces.toned(WallPieces.WOOD_DARK, 0.95))
		WallPieces.box(st, Vector3(0.0, RAIL_HEIGHT - 0.07, 0.0), Vector3(2.0 * half, 0.14, 0.36), WallPieces.toned(WallPieces.WOOD_DARK, 0.92))
		var made: ArrayMesh = st.commit()
		made.surface_set_material(0, MaterialLibrary.standard(Color.WHITE))
		made.resource_name = "low_wall_run_timber_rail"
		return made)
