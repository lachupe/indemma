class_name WayCover
extends Node

const BARE: String = "bare"
const LEAF: String = "leaf"
const BARK: String = "bark"
const RUBBLE: String = "rubble"
const SKINS: String = "res://data/model_skins.json"
const OVER_WIDE: float = 1.15
const OVER_HIGH: float = 1.08
const DEEP: float = 0.08
const BOARDS: int = 4
const BOARD_DEPTHS: Array[float] = [1.0, 0.7, 0.9, 0.6]
const BOARD_SHADES: Array[float] = [1.0, 0.86, 0.94, 0.8]
const RUBBLE_ROWS: int = 4
const RUBBLE_STONES: Array[String] = ["rock", "rock_tall", "rock_small_a"]

var parts: Array[MeshInstance3D] = []
var _icon: PortalIcon = null
var _catalogue: MapCatalogue = null
var _from: String = ""
var _direction: String = ""
var _natural: bool = false

static func hang(icon: PortalIcon, catalogue: MapCatalogue, from: String, direction: String) -> WayCover:
	var word: String = BakedEdges.unfound_word(catalogue, from, direction)
	if not word in [BakedEdges.UNFOUND_OPEN, BakedEdges.UNFOUND_CLOSED] or icon.model_path.is_empty():
		return null
	var key: String = icon.model_path.trim_prefix("res://assets/").get_basename()
	var bare: Dictionary = TypedRead.dict(TypedRead.dict(OverlaySchema.plain_designs(), key), BARE)
	if bare.is_empty():
		return null
	var made := WayCover.new()
	made.name = "WayCover"
	icon.add_child(made)
	made.watch(icon, catalogue, PackedStringArray([from, direction]), word, bare)
	return made

func watch(icon: PortalIcon, catalogue: MapCatalogue, face: PackedStringArray, word: String, bare: Dictionary) -> void:
	_icon = icon
	_catalogue = catalogue
	_from = face[0]
	_direction = face[1]
	_natural = TypedRead.text(bare, "cover") == BARK
	var opening: Dictionary = TypedRead.dict(bare, "opening")
	if word == BakedEdges.UNFOUND_CLOSED and not opening.is_empty():
		var had: int = icon.pieces.size()
		if _natural:
			_grow_over()
		else:
			_shut(TypedRead.text(bare, "cover"), opening)
		parts.assign(icon.pieces.slice(had))
	DiscoveryPolicy.of(catalogue).secrets_changed.connect(_on_secrets)
	follow()

func follow() -> void:
	var hidden: bool = DiscoveryPolicy.of(_catalogue).way_unknown(_catalogue, _from, _direction)
	for part: MeshInstance3D in parts:
		part.visible = hidden
	_icon.unlit = _natural and hidden
	_icon.show_glows()

func _on_secrets(_id: String, _way: String) -> void:
	follow()

func _shut(cover: String, opening: Dictionary) -> void:
	var seat: Transform3D = _icon.model_seat * Transform3D(Basis(Vector3.UP, PI))
	var wide: float = TypedRead.num(opening, "width") * OVER_WIDE
	var high: float = TypedRead.num(opening, "height") * OVER_HIGH
	var foot := Vector3(TypedRead.num(opening, "x"), TypedRead.num(opening, "sill"), TypedRead.num(opening, "z"))
	var tint: Color = _icon.model_look.get("tint", Palette.COUNTRY)
	if cover == RUBBLE:
		_heap(seat, foot, wide, high, tint)
	else:
		var wood: Color = tint.lerp(Color.WHITE, 0.3) * PortalIcon.LANDING_WOOD * Color(0.8, 0.76, 0.72)
		var deep: float = maxf(wide, high) * DEEP
		for i: int in BOARDS:
			var board := Vector3(wide / float(BOARDS) * 0.96, high, deep * BOARD_DEPTHS[i])
			var at := Vector3(wide * ((float(i) + 0.5) / float(BOARDS) - 0.5), high * 0.5, -deep + board.z * 0.5)
			_icon.add_piece(ShapeLibrary.make_box(board), seat * Transform3D(Basis(), foot + at),
				PortalIcon.plain_material(wood * Color(BOARD_SHADES[i], BOARD_SHADES[i], BOARD_SHADES[i])), "Cover")

func _grow_over() -> void:
	var key: String = _icon.model_path.trim_prefix("res://assets/").get_basename()
	var record: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(SKINS)), "models"), key)
	var own: Array[MeshInstance3D] = _icon.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.has_meta(HouseDoor.LEAF))
	if record.is_empty() or own.is_empty():
		return
	var trunk: MeshInstance3D = own[0]
	var skin: MeshInstance3D = _icon.add_piece(_skin_mesh(record), _icon.model_seat * Transform3D(Basis(Vector3.UP, PI)),
		trunk.get_meta("opaque_material") as Material, "Cover")
	skin.set_meta("faded_material", trunk.get_meta("faded_material"))

static func _skin_mesh(record: Dictionary) -> ArrayMesh:
	var points: Array = TypedRead.arr(record, "points")
	var normals: Array = TypedRead.arr(record, "normals")
	var uv: Array = TypedRead.arr(record, "uv")
	var faces: Array = TypedRead.arr(record, "faces")
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	@warning_ignore("integer_division")
	for i: int in points.size() / 3:
		made.set_normal(Vector3(float(normals[i * 3]), float(normals[i * 3 + 1]), float(normals[i * 3 + 2])))
		made.set_uv(Vector2(float(uv[i * 2]), float(uv[i * 2 + 1])))
		made.add_vertex(Vector3(float(points[i * 3]), float(points[i * 3 + 1]), float(points[i * 3 + 2])))
	for i: int in range(0, faces.size(), 3):
		for corner: int in [0, 2, 1]:
			made.add_index(int(faces[i + corner]))
	made.generate_tangents()
	return made.commit()

func _heap(seat: Transform3D, foot: Vector3, wide: float, high: float, tint: Color) -> void:
	var fit: float = seat.basis.get_scale().x
	var turn: Basis = seat.basis.orthonormalized()
	var across: int = RUBBLE_STONES.size()
	for row: int in RUBBLE_ROWS:
		for i: int in across:
			var shift: float = 0.5 if row % 2 == 0 else 0.3
			var at := Vector3(wide * ((float(i) + shift) / float(across) - 0.45), high * float(row) / float(RUBBLE_ROWS), -wide * 0.08)
			_icon.add_growth(RUBBLE_STONES[(i + row) % across], seat * (foot + at), wide / float(across) * 1.5 * fit,
				high / float(RUBBLE_ROWS) * 1.4 * fit, turn * Basis(Vector3.UP, float(row * across + i) * 1.3), tint,
				Palette.SATURATION, "Cover")
