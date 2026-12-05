class_name WatchPlatform
extends RefCounted

const NODE: String = "WatchPlatform"
const ROOF_NODE: String = "WatchRoof"
const EAVE: float = 3.7
const RIDGE: float = 5.5
const POST_INSET: float = 0.55
const OVERHANG: float = 0.45

static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if not MapLayout.unit_room(catalogue.layout, view.id) or not BakedRooms.flag(catalogue, view.id, "watch_platform"):
		return false
	var platform := RoomObjectView.new()
	platform.name = NODE
	platform.position = Vector3.UP * GroundHeight.in_room(view, Vector3.ZERO)
	view.add_child(platform)
	ObjectBridges.build_wharf_floor(platform, Grid.SIZE)
	build_roof(platform)
	view.set_meta("watch_platform", true)
	return true

static func build_roof(platform: RoomObjectView) -> void:
	var post_wood: StandardMaterial3D = platform.material(Color(0.33, 0.25, 0.17))
	var beam_wood: StandardMaterial3D = platform.material(Color(0.36, 0.28, 0.19))
	var shingles: Material = Palette.shade(null, Color(0.45, 0.36, 0.27), Palette.SATURATION, 0.0, Palette.DETAIL_SHINGLES)
	var reach: float = Grid.SIZE * 0.5 - POST_INSET
	for x: float in [-reach, reach]:
		for z: float in [-reach, reach]:
			platform.box(Vector3(x, EAVE * 0.5, z), Vector3(0.3, EAVE, 0.3), post_wood)
	var roof := Node3D.new()
	roof.name = ROOF_NODE
	platform.add_child(roof)
	for z: float in [-reach, reach]:
		roof_piece(platform, roof, platform.box(Vector3(0.0, EAVE + 0.12, z), Vector3(2.0 * reach + 0.3, 0.24, 0.26), beam_wood))
	for x: float in [-reach, 0.0, reach]:
		roof_piece(platform, roof, platform.box(Vector3(x, EAVE + 0.12, 0.0), Vector3(0.22, 0.22, 2.0 * reach), beam_wood))
		roof_piece(platform, roof, platform.box(Vector3(x, (EAVE + RIDGE) * 0.5, 0.0), Vector3(0.18, RIDGE - EAVE, 0.18), beam_wood))
	var length: float = 2.0 * (reach + OVERHANG)
	roof_piece(platform, roof, platform.box(Vector3(0.0, RIDGE, 0.0), Vector3(length, 0.22, 0.22), beam_wood))
	var run: float = reach + OVERHANG
	var rise: float = (RIDGE - EAVE) * run / reach
	var slope: float = atan2(RIDGE - EAVE, reach)
	for side: float in [-1.0, 1.0]:
		var slab: MeshInstance3D = roof_piece(platform, roof, platform.box(
			Vector3(0.0, RIDGE + 0.12 - rise * 0.5, side * run * 0.5), Vector3(length, 0.14, sqrt(run * run + rise * rise)), shingles))
		slab.rotation.x = side * slope

static func roof_piece(platform: RoomObjectView, roof: Node3D, piece: MeshInstance3D) -> MeshInstance3D:
	platform.remove_child(piece)
	roof.add_child(piece)
	return piece

static func roof_of(view: Node) -> Node3D:
	return view.get_node_or_null(NODE + "/" + ROOF_NODE) as Node3D if view != null else null
