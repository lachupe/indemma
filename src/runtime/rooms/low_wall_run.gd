class_name LowWallRun
extends RefCounted
const LapSpy_low_wall_run = preload("res://tools/lap_spy.gd")

const PIECES: Dictionary = {
	"parapet": {"file": "../house_parts/old_stone/battlement", "thick": 0.6, "name": "Parapet"},
	"parapet_elven": {"file": "../house_parts/rivendell/battlement", "thick": 0.6, "name": "ParapetElven"},
	"low_wall": {"file": "../house_parts/rivendell/garden-wall", "thick": 0.5, "name": "LowWall"},
	"earth_wall": {"file": "../house_parts/earth_walls/bank-crest", "thick": 1.0, "name": "EarthWall"},
	"parapet_timber": {"built": true, "thick": 0.36, "name": "ParapetTimber"},
	"palisade": {"path": "res://assets/props/meshy-urgent/Palisade_Run_Village.glb", "thick": 0.44, "height": 2.4, "length": 4.0,
		"name": "Palisade"},
}

## A timber rail's height over the floor (timber_rail()): waist to chest high, the land seen over it.
const RAIL_HEIGHT: float = 1.3
## How high its boards reach, under the top rail.
const RAIL_BOARDS: float = 1.08

## Whether `style` (MapPresentation.side_style()'s kind) is built here.
static func applies(style: String) -> bool:
	LapSpy_low_wall_run.lap("low_wall_run:21")
	return PIECES.has(style)

## The piece a side style ({kind, make?}, MapPresentation.side_style()) is built of: its kind and make where such a
## piece exists ("parapet_elven"), else its kind.
static func piece_of(style: Dictionary) -> String:
	LapSpy_low_wall_run.lap("low_wall_run:26")
	var kind: String = str(style.get("kind", ""))
	LapSpy_low_wall_run.lap("low_wall_run:27")
	var make: String = str(style.get("make", ""))
	LapSpy_low_wall_run.lap("low_wall_run:28")
	return kind + "_" + make if not make.is_empty() and PIECES.has(kind + "_" + make) else kind

## The piece of side kind `style`, or null where its file is missing.
static func mesh(style: String) -> Mesh:
	LapSpy_low_wall_run.lap("low_wall_run:32")
	if not PIECES.has(style):
		LapSpy_low_wall_run.lap("low_wall_run:33")
		return null
	LapSpy_low_wall_run.lap("low_wall_run:34")
	if bool((PIECES[style] as Dictionary).get("built", false)):
		LapSpy_low_wall_run.lap("low_wall_run:35")
		return timber_rail()
	LapSpy_low_wall_run.lap("low_wall_run:36")
	var spec: Dictionary = PIECES[style]
	LapSpy_low_wall_run.lap("low_wall_run:37")
	if spec.has("path"):
		LapSpy_low_wall_run.lap("low_wall_run:38")
		return CaveKit.loaded("low_wall_run/" + style, str(spec["path"]))
	LapSpy_low_wall_run.lap("low_wall_run:39")
	return CaveKit.loaded("low_wall_run/" + style, WallKits.kit_path(str(spec["file"])))

## A section of an open watch platform's timber rail (parapet_timber), CaveKit.SEGMENT long along x, centred on the origin
## across z, standing from y 0: the upright boards of a half wall up to RAIL_BOARDS, a post at each end, a rail behind the
## boards and a flat top rail at RAIL_HEIGHT to lean on. Its colours are in its vertex colours, toned as WallPieces' boards
## are, and it is drawn in WallPieces.material(); built once and shared (MaterialLibrary.shapes()).
static func timber_rail() -> Mesh:
	LapSpy_low_wall_run.lap("low_wall_run:46")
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
		var made: ArrayMesh = GpuReadback.made(st)
		made.surface_set_material(0, MaterialLibrary.standard(Color.WHITE))
		made.resource_name = "low_wall_run_timber_rail"
		return made)
