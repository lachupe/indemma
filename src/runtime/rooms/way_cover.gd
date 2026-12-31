class_name WayCover
extends Node
const LapSpy_way_cover = preload("res://tools/lap_spy.gd")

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
	LapSpy_way_cover.lap("way_cover:26")
	var word: String = BakedEdges.unfound_word(catalogue, from, direction)
	LapSpy_way_cover.lap("way_cover:27")
	if not word in [BakedEdges.UNFOUND_OPEN, BakedEdges.UNFOUND_CLOSED] or icon.model_path.is_empty():
		LapSpy_way_cover.lap("way_cover:28")
		return null
	LapSpy_way_cover.lap("way_cover:29")
	var key: String = icon.model_path.trim_prefix("res://assets/").get_basename()
	LapSpy_way_cover.lap("way_cover:30")
	var bare: Dictionary = TypedRead.dict(TypedRead.dict(OverlaySchema.plain_designs(), key), BARE)
	LapSpy_way_cover.lap("way_cover:31")
	if bare.is_empty():
		LapSpy_way_cover.lap("way_cover:32")
		return null
	LapSpy_way_cover.lap("way_cover:33")
	var made := WayCover.new()
	LapSpy_way_cover.lap("way_cover:34")
	made.name = "WayCover"
	LapSpy_way_cover.lap("way_cover:35")
	icon.add_child(made)
	LapSpy_way_cover.lap("way_cover:36")
	made.watch(icon, catalogue, PackedStringArray([from, direction]), word, bare)
	LapSpy_way_cover.lap("way_cover:37")
	return made

func watch(icon: PortalIcon, catalogue: MapCatalogue, face: PackedStringArray, word: String, bare: Dictionary) -> void:
	LapSpy_way_cover.lap("way_cover:40")
	_icon = icon
	LapSpy_way_cover.lap("way_cover:41")
	_catalogue = catalogue
	LapSpy_way_cover.lap("way_cover:42")
	_from = face[0]
	LapSpy_way_cover.lap("way_cover:43")
	_direction = face[1]
	LapSpy_way_cover.lap("way_cover:44")
	_natural = TypedRead.text(bare, "cover") == BARK
	LapSpy_way_cover.lap("way_cover:45")
	var opening: Dictionary = TypedRead.dict(bare, "opening")
	LapSpy_way_cover.lap("way_cover:46")
	if word == BakedEdges.UNFOUND_CLOSED and not opening.is_empty():
		LapSpy_way_cover.lap("way_cover:47")
		var had: int = icon.pieces.size()
		LapSpy_way_cover.lap("way_cover:48")
		if _natural:
			LapSpy_way_cover.lap("way_cover:49")
			_grow_over()
		else:
			LapSpy_way_cover.lap("way_cover:51")
			_shut(TypedRead.text(bare, "cover"), opening)
		LapSpy_way_cover.lap("way_cover:52")
		parts.assign(icon.pieces.slice(had))
	LapSpy_way_cover.lap("way_cover:53")
	DiscoveryPolicy.of(catalogue).secrets_changed.connect(_on_secrets)
	LapSpy_way_cover.lap("way_cover:54")
	follow()

func follow() -> void:
	LapSpy_way_cover.lap("way_cover:57")
	var hidden: bool = DiscoveryPolicy.of(_catalogue).way_unknown(_catalogue, _from, _direction)
	LapSpy_way_cover.lap("way_cover:58")
	for part: MeshInstance3D in parts:
		LapSpy_way_cover.lap("way_cover:59")
		part.visible = hidden
	LapSpy_way_cover.lap("way_cover:60")
	_icon.unlit = _natural and hidden
	LapSpy_way_cover.lap("way_cover:61")
	_icon.show_glows()

func _on_secrets(_id: String, _way: String) -> void:
	LapSpy_way_cover.lap("way_cover:64")
	follow()

func _shut(cover: String, opening: Dictionary) -> void:
	LapSpy_way_cover.lap("way_cover:67")
	var seat: Transform3D = _icon.model_seat * Transform3D(Basis(Vector3.UP, PI))
	LapSpy_way_cover.lap("way_cover:68")
	var wide: float = TypedRead.num(opening, "width") * OVER_WIDE
	LapSpy_way_cover.lap("way_cover:69")
	var high: float = TypedRead.num(opening, "height") * OVER_HIGH
	LapSpy_way_cover.lap("way_cover:70")
	var foot: Vector3 = WaySeat.sill_point(_icon, opening)
	LapSpy_way_cover.lap("way_cover:71")
	var tint: Color = _icon.model_look.get("tint", Palette.COUNTRY)
	LapSpy_way_cover.lap("way_cover:72")
	if cover == RUBBLE:
		LapSpy_way_cover.lap("way_cover:73")
		_heap(seat, foot, wide, high, tint)
	else:
		LapSpy_way_cover.lap("way_cover:75")
		var wood: Color = tint.lerp(Color.WHITE, 0.3) * PortalIcon.LANDING_WOOD * Color(0.8, 0.76, 0.72)
		LapSpy_way_cover.lap("way_cover:76")
		var deep: float = maxf(wide, high) * DEEP
		LapSpy_way_cover.lap("way_cover:77")
		for i: int in BOARDS:
			LapSpy_way_cover.lap("way_cover:78")
			var board := Vector3(wide / float(BOARDS) * 0.96, high, deep * BOARD_DEPTHS[i])
			LapSpy_way_cover.lap("way_cover:79")
			var at := Vector3(wide * ((float(i) + 0.5) / float(BOARDS) - 0.5), high * 0.5, -deep + board.z * 0.5)
			LapSpy_way_cover.lap("way_cover:80")
			_icon.add_piece(ShapeLibrary.make_box(board), seat * Transform3D(Basis(), foot + at),
				PortalIcon.plain_material(wood * Color(BOARD_SHADES[i], BOARD_SHADES[i], BOARD_SHADES[i])), "Cover")

func _grow_over() -> void:
	LapSpy_way_cover.lap("way_cover:84")
	var key: String = _icon.model_path.trim_prefix("res://assets/").get_basename()
	LapSpy_way_cover.lap("way_cover:85")
	var record: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(SKINS)), "models"), key)
	LapSpy_way_cover.lap("way_cover:86")
	if not record.is_empty():
		LapSpy_way_cover.lap("way_cover:87")
		_icon.add_skin(skin_mesh(record), _icon.model_seat * Transform3D(Basis(Vector3.UP, PI)), "Cover")

static func skin_mesh(record: Dictionary) -> ArrayMesh:
	LapSpy_way_cover.lap("way_cover:90")
	var points: Array = TypedRead.arr(record, "points")
	LapSpy_way_cover.lap("way_cover:91")
	var normals: Array = TypedRead.arr(record, "normals")
	LapSpy_way_cover.lap("way_cover:92")
	var uv: Array = TypedRead.arr(record, "uv")
	LapSpy_way_cover.lap("way_cover:93")
	var faces: Array = TypedRead.arr(record, "faces")
	LapSpy_way_cover.lap("way_cover:94")
	var made := SurfaceTool.new()
	LapSpy_way_cover.lap("way_cover:95")
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	@warning_ignore("integer_division")
	LapSpy_way_cover.lap("way_cover:97")
	for i: int in points.size() / 3:
		LapSpy_way_cover.lap("way_cover:98")
		made.set_normal(Vector3(float(normals[i * 3]), float(normals[i * 3 + 1]), float(normals[i * 3 + 2])))
		LapSpy_way_cover.lap("way_cover:99")
		made.set_uv(Vector2(float(uv[i * 2]), float(uv[i * 2 + 1])))
		LapSpy_way_cover.lap("way_cover:100")
		made.add_vertex(Vector3(float(points[i * 3]), float(points[i * 3 + 1]), float(points[i * 3 + 2])))
	LapSpy_way_cover.lap("way_cover:101")
	for i: int in range(0, faces.size(), 3):
		LapSpy_way_cover.lap("way_cover:102")
		for corner: int in [0, 2, 1]:
			LapSpy_way_cover.lap("way_cover:103")
			made.add_index(int(faces[i + corner]))
	LapSpy_way_cover.lap("way_cover:104")
	made.generate_tangents()
	LapSpy_way_cover.lap("way_cover:105")
	return GpuReadback.made(made)

func _heap(seat: Transform3D, foot: Vector3, wide: float, high: float, tint: Color) -> void:
	LapSpy_way_cover.lap("way_cover:108")
	var fit: float = seat.basis.get_scale().x
	LapSpy_way_cover.lap("way_cover:109")
	var turn: Basis = seat.basis.orthonormalized()
	LapSpy_way_cover.lap("way_cover:110")
	var across: int = RUBBLE_STONES.size()
	LapSpy_way_cover.lap("way_cover:111")
	for row: int in RUBBLE_ROWS:
		LapSpy_way_cover.lap("way_cover:112")
		for i: int in across:
			LapSpy_way_cover.lap("way_cover:113")
			var shift: float = 0.5 if row % 2 == 0 else 0.3
			LapSpy_way_cover.lap("way_cover:114")
			var at := Vector3(wide * ((float(i) + shift) / float(across) - 0.45), high * float(row) / float(RUBBLE_ROWS), -wide * 0.08)
			LapSpy_way_cover.lap("way_cover:115")
			_icon.add_growth(RUBBLE_STONES[(i + row) % across], seat * (foot + at), wide / float(across) * 1.5 * fit,
				high / float(RUBBLE_ROWS) * 1.4 * fit, turn * Basis(Vector3.UP, float(row * across + i) * 1.3), tint,
				Palette.SATURATION, "Cover")
