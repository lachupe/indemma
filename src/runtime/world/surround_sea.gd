## The sea of an instance's surround (FIX.69, FEAT.54): its sheet, its level in the window (NAN where the storey
## has none), the field it was made from, which sea_share() asks, and the surface drawn over a wreck's hold. Owned
## by one InstanceSurround (its `waters`), whose node the sheet is drawn under. The rules and levels are SeaLevel's.
## Split out of InstanceSurround (R6).
class_name SurroundSea
extends RefCounted

const Shore = preload("res://src/runtime/world/frame_shore.gd")
const SEA_BED := Color(0.36, 0.38, 0.34)
const SEA_SHADER: Shader = preload("res://src/runtime/world/shaders/sea_surround.gdshader")

var surround: InstanceSurround
## The instance sea (FIX.69): its sheet, its level in the window (NAN where the storey has none), and the field it
## was made from, which sea_share() asks.
var sea: MeshInstance3D
var sea_y: float = NAN
var _sea_field: SurroundField = null
var _treads: Dictionary = {}

func _init(owner: InstanceSurround) -> void:
	surround = owner

func clear() -> void:
	sea = null
	sea_y = NAN
	_sea_field = null
	_treads = {}

## Takes up the sea of a mesh made (or kept): its level, its field, its sheet, and a wreck's surface over its hold.
func take(kept: Dictionary, job: Dictionary) -> void:
	sea_y = float(kept.get("sea_y", NAN))
	_sea_field = kept.get("field", null) as SurroundField
	_treads = TypedRead.dict(TypedRead.dict(kept, "land"), "treads")
	if kept.get("sea", null) != null:
		sea = MeshInstance3D.new()
		sea.name = "Sea"
		sea.mesh = kept["sea"]
		sea.material_override = sea_material()
		DrawReach.none(sea)
		sea.layers = RenderLayers.OUTSIDE_LAYER
		surround.body.add_child(sea)
	if job.has("under_sea"):
		add_under_sea(job["under_sea"])

## The rectangle of sea a room's water side seeds (FIX.69): a room's worth of it, `lip` past the side (SEA_LIP for a
## shore's sea edge, SEA_FRONT_LIP under a waterfront's face), in the window.
static func sea_seed(rect: Rect2, side: String, lip: float = GroundKinds.SEA_LIP) -> Rect2:
	match side:
		"east":
			return Rect2(Vector2(rect.end.x + lip, rect.position.y), Vector2(InstanceSurround.TILE, rect.size.y))
		"west":
			return Rect2(Vector2(rect.position.x - lip - InstanceSurround.TILE, rect.position.y), Vector2(InstanceSurround.TILE, rect.size.y))
		"north":
			return Rect2(Vector2(rect.position.x, rect.position.y - lip - InstanceSurround.TILE), Vector2(rect.size.x, InstanceSurround.TILE))
	return Rect2(Vector2(rect.position.x, rect.end.y + lip), Vector2(rect.size.x, InstanceSurround.TILE))

## How far past the rooms a wreck's sea surface reaches (add_under_sea()), past which the fog has it.
const UNDER_SEA_REACH: float = 160.0

## The sea's surface over a wreck's hold (MAPEDIT.6; the user: "With some underwater and ship internal alike
## surrounding"): one sheet of the water over a room at its bottom (water_surface.gdshader, as MapTerrain's WaterOver
## draws it over each room under water) at `under`'s "y", over the rooms' bounds ("rect") and UNDER_SEA_REACH past them,
## seen from under it as the surface lit from above.
func add_under_sea(under: Dictionary) -> void:
	var rect: Rect2 = (under["rect"] as Rect2).grow(UNDER_SEA_REACH)
	var plane := ShapeLibrary.make_plane(rect.size)
	var sheet := MeshInstance3D.new()
	sheet.name = "UnderSea"
	sheet.mesh = plane
	sheet.position = Vector3(rect.get_center().x, float(under["y"]), rect.get_center().y)
	WaterShaders.bind_surface(sheet,
		MaterialLibrary.shaded_with(WaterShaders.surface_shader(),
			{"map_origin": rect.get_center(), "daylight": 0.6}))
	DrawReach.none(sheet)
	sheet.set_meta("decorative", true)
	surround.body.add_child(sheet)

## The sea's material (FEAT.54): the deep sea where no room stands, as the world's draws it, its colour (SEA_COLOUR, the
## shader's default), mottle, strong waves and caps at the world position, matt (sea_surround.gdshader), so it reads
## apart from the instance's rooms of the sea, which can be entered; MaterialLibrary's shared one. It was a smooth plain
## material of the sea's colour, still.
static func warm_drawn() -> Array[Dictionary]:
	var faces := SurroundFaces.new()
	faces.triangle(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Color.WHITE, Color.WHITE, Color.WHITE, Vector3.UP, Vector3.UP, Vector3.UP)
	var sea := MeshInstance3D.new()
	sea.mesh = faces.mesh()
	sea.material_override = sea_material()
	return [{"piece": sea}]

static func sea_material() -> Material:
	return MaterialLibrary.shaded(SEA_SHADER)

## How far a point of the window stands in the surround's sea, 0 to 1 (0.5 and over is water, at sea_y), from the field
## the standing surround was made of; 0 where it has no sea. Main thread (GroundField.surface()).
func sea_share(at: Vector2) -> float:
	if _sea_field == null or is_nan(sea_y):
		return 0.0
	_sea_field.sample(at)
	return 0.0 if _sea_field.s_inside else _sea_field.s_sea

## The surround's sea at the world's point (x, z) (GroundField's sea query, FIX.69): {ground_y (its bed), water_y (its
## level)} in the world where it stands sea, {} elsewhere or while it stands round nothing.
func sea_at_world(x: float, z: float) -> Dictionary:
	if not surround.is_inside_tree() or not surround.visible:
		return {}
	if is_nan(sea_y):
		return land_water_at(x, z)
	var local: Vector3 = surround.global_transform.affine_inverse() * Vector3(x, 0.0, z)
	if sea_share(Vector2(local.x, local.z)) < 0.5:
		return {}
	var water: float = (surround.global_transform * Vector3(local.x, sea_y, local.z)).y
	return {"ground_y": water - GroundKinds.SEA_FLOOR, "water_y": water}

## A frame with a land (FEAT.231) has no instance sea (InstanceSurround drops it there): its water is the land's bodies (FrameLandFile).
## The body at the world's point (x, z): {ground_y (its level less the file's bed), water_y (its level)} in the world, {} on dry land or
## off the land. The window's point to the frame's lattice is FrameLand.window_x()/window_z() turned round; a body's level is in the frame's
## units, the window's origin storey under it (FIX.596: a hull moored at the Grey Havens read no water under it).
func land_water_at(x: float, z: float) -> Dictionary:
	var window: MapWindow = surround.map_window
	var file: FrameLandFile = FrameLandFile.of(window.catalogue if window != null else null)
	if surround.frame == &"" or window == null or not file.has_frame(surround.frame) or surround.body == null:
		return {}
	var local: Vector3 = surround.body.global_transform.affine_inverse() * Vector3(x, 0.0, z)
	var origin: Vector3i = window.origin
	var lattice := Vector2(local.x / Grid.SIZE + 0.5 + origin.x, 0.5 + origin.y - local.z / Grid.SIZE)
	var found: Dictionary = file.body_at(surround.frame, lattice - Vector2(0.5, 0.5))
	if found.is_empty():
		return {}
	var height: float = float(found.get("level", NAN)) - float(origin.z) * float(file.header.get("level_height", Grid.LEVEL_HEIGHT))
	if is_nan(height):
		return {}
	var water: float = (surround.body.global_transform * Vector3(local.x, height, local.z)).y
	return {"ground_y": water - float(file.header.get("bed", GroundKinds.SEA_FLOOR)), "water_y": water}

func bank_at_world(frame: StringName, x: float, z: float) -> Dictionary:
	if _treads.is_empty() or surround.frame != frame or surround.body == null or not surround.is_inside_tree() or not surround.visible:
		return {}
	var placed: Transform3D = surround.body.global_transform
	var local: Vector3 = placed.affine_inverse() * Vector3(x, 0.0, z)
	var found := Shore.tread_at(_treads, Vector2(local.x, local.z))
	if found.is_empty():
		return {}
	var height: float = found["y"]
	return {"y": (placed * Vector3(local.x, height, local.z)).y, "wet": found["wet"]}
