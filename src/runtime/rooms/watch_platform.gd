class_name WatchPlatform
extends RefCounted
const LapSpy_watch_platform = preload("res://tools/lap_spy.gd")

const NODE: String = "WatchPlatform"
const ROOF_NODE: String = "WatchRoof"
const EAVE: float = 3.7
const RIDGE: float = 5.5
const POST_INSET: float = 0.55
const OVERHANG: float = 0.45

static func build(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_watch_platform.lap("watch_platform:12")
	if not MapLayout.unit_room(catalogue.layout, view.id) or not BakedRooms.flag(catalogue, view.id, "watch_platform"):
		LapSpy_watch_platform.lap("watch_platform:13")
		return false
	LapSpy_watch_platform.lap("watch_platform:14")
	var platform := RoomObjectView.new()
	LapSpy_watch_platform.lap("watch_platform:15")
	platform.name = NODE
	LapSpy_watch_platform.lap("watch_platform:16")
	platform.position = Vector3.UP * DrawnGround.in_room(view, Vector3.ZERO)
	LapSpy_watch_platform.lap("watch_platform:17")
	view.add_child(platform)
	LapSpy_watch_platform.lap("watch_platform:18")
	ObjectBridges.build_wharf_floor(platform, Vector2(Grid.SIZE, Grid.SIZE))
	LapSpy_watch_platform.lap("watch_platform:19")
	build_roof(platform)
	LapSpy_watch_platform.lap("watch_platform:20")
	view.set_meta("watch_platform", true)
	LapSpy_watch_platform.lap("watch_platform:21")
	return true

static func build_roof(platform: RoomObjectView) -> void:
	LapSpy_watch_platform.lap("watch_platform:24")
	var post_wood: StandardMaterial3D = platform.material(Color(0.33, 0.25, 0.17))
	LapSpy_watch_platform.lap("watch_platform:25")
	var beam_wood: StandardMaterial3D = platform.material(Color(0.36, 0.28, 0.19))
	LapSpy_watch_platform.lap("watch_platform:26")
	var shingles: Material = Palette.shade(null, Color(0.45, 0.36, 0.27), Palette.SATURATION, 0.0, Palette.DETAIL_SHINGLES)
	LapSpy_watch_platform.lap("watch_platform:27")
	var reach: float = Grid.SIZE * 0.5 - POST_INSET
	LapSpy_watch_platform.lap("watch_platform:28")
	for x: float in [-reach, reach]:
		LapSpy_watch_platform.lap("watch_platform:29")
		for z: float in [-reach, reach]:
			LapSpy_watch_platform.lap("watch_platform:30")
			platform.box(Vector3(x, EAVE * 0.5, z), Vector3(0.3, EAVE, 0.3), post_wood)
	LapSpy_watch_platform.lap("watch_platform:31")
	var roof := Node3D.new()
	LapSpy_watch_platform.lap("watch_platform:32")
	roof.name = ROOF_NODE
	LapSpy_watch_platform.lap("watch_platform:33")
	platform.add_child(roof)
	LapSpy_watch_platform.lap("watch_platform:34")
	for z: float in [-reach, reach]:
		LapSpy_watch_platform.lap("watch_platform:35")
		roof_piece(platform, roof, platform.box(Vector3(0.0, EAVE + 0.12, z), Vector3(2.0 * reach + 0.3, 0.24, 0.26), beam_wood))
	LapSpy_watch_platform.lap("watch_platform:36")
	for x: float in [-reach, 0.0, reach]:
		LapSpy_watch_platform.lap("watch_platform:37")
		roof_piece(platform, roof, platform.box(Vector3(x, EAVE + 0.12, 0.0), Vector3(0.22, 0.22, 2.0 * reach), beam_wood))
		LapSpy_watch_platform.lap("watch_platform:38")
		roof_piece(platform, roof, platform.box(Vector3(x, (EAVE + RIDGE) * 0.5, 0.0), Vector3(0.18, RIDGE - EAVE, 0.18), beam_wood))
	LapSpy_watch_platform.lap("watch_platform:39")
	var length: float = 2.0 * (reach + OVERHANG)
	LapSpy_watch_platform.lap("watch_platform:40")
	roof_piece(platform, roof, platform.box(Vector3(0.0, RIDGE, 0.0), Vector3(length, 0.22, 0.22), beam_wood))
	LapSpy_watch_platform.lap("watch_platform:41")
	var run: float = reach + OVERHANG
	LapSpy_watch_platform.lap("watch_platform:42")
	var rise: float = (RIDGE - EAVE) * run / reach
	LapSpy_watch_platform.lap("watch_platform:43")
	var slope: float = atan2(RIDGE - EAVE, reach)
	LapSpy_watch_platform.lap("watch_platform:44")
	for side: float in [-1.0, 1.0]:
		LapSpy_watch_platform.lap("watch_platform:45")
		var slab: MeshInstance3D = roof_piece(platform, roof, platform.box(
			Vector3(0.0, RIDGE + 0.12 - rise * 0.5, side * run * 0.5), Vector3(length, 0.14, sqrt(run * run + rise * rise)), shingles))
		LapSpy_watch_platform.lap("watch_platform:47")
		slab.rotation.x = side * slope

static func roof_piece(platform: RoomObjectView, roof: Node3D, piece: MeshInstance3D) -> MeshInstance3D:
	LapSpy_watch_platform.lap("watch_platform:50")
	platform.remove_child(piece)
	LapSpy_watch_platform.lap("watch_platform:51")
	roof.add_child(piece)
	LapSpy_watch_platform.lap("watch_platform:52")
	return piece

static func roof_of(view: Node) -> Node3D:
	LapSpy_watch_platform.lap("watch_platform:55")
	return view.get_node_or_null(NODE + "/" + ROOF_NODE) as Node3D if view != null else null
