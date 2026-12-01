class_name WatchPlatform
extends RefCounted
## An open timber watch platform (MapPresentation.watch_platform(); the user at Up in the Outlook Post, 98356, 2026-10-25:
## "98356 is an outlook, there must be some windows at least. Rather it should be open with roof and some half walls"):
## besides its closed sides, which are a timber rail waist to chest high (the parapet side kind, make "timber": LowWallRun),
## the room gets a floor of wide planks over its own and a roof of shingles on four corner posts, open between the rail
## and the eaves so that the land round it shows, from the orbit camera and from the character's own eyes alike.
##
## The roof (ROOF_NODE) comes off while the character stands on the platform and the orbit camera looks down
## (WallFade.update_cover()), as a covered bridge's roof does; the posts stay. In first person it stays on, overhead.

## The node the whole build stands under, a child of the room's view.
const NODE: String = "WatchPlatform"
## The part of it that comes off over the character (WallFade.update_cover()).
const ROOF_NODE: String = "WatchRoof"
## The eaves' height over the floor, the ridge's, and how far the posts stand in from the cell's edge (inside the rail).
const EAVE: float = 3.7
const RIDGE: float = 5.5
const POST_INSET: float = 0.55
## How far the roof reaches out past the posts.
const OVERHANG: float = 0.45

## Builds the platform's floor and roof in `view` where its room is one (MapPresentation.watch_platform()) and a whole
## cell (RoomFacts.unit_room()), in a miniature as well (the Makeshift Tower, 120688, stands in its cabin's cell): its rail
## is built there too (LowWallRun), and nothing of this reaches down past the floor. Whether it did.
static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if not RoomFacts.unit_room(catalogue.layout, view.id) or not MapPresentation.watch_platform(catalogue, overlay, view.id):
		return false
	var platform := RoomObjectView.new()
	platform.name = NODE
	platform.position = Vector3.UP * CaveRoomField.height_in(view, Vector3.ZERO)
	view.add_child(platform)
	# Wide planks, some gaps between them ("Wide planks make up the floor of the platform, where some gaps and holes
	# offer a glimpse of the bushy ground below"): the timber wharf's floor.
	ObjectBridges.build_wharf_floor(platform, Grid.SIZE)
	build_roof(platform)
	view.set_meta("watch_platform", true)
	return true

## Four corner posts from the floor to the eaves, a beam along each side over them, and a gabled roof of shingles
## running east and west, its gable ends left open: the platform's shelter from sun and rain.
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
		# A king post from the tie beam up to the ridge at each truss.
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

## Moves a piece just built under the roof's node, and hands it back.
static func roof_piece(platform: RoomObjectView, roof: Node3D, piece: MeshInstance3D) -> MeshInstance3D:
	platform.remove_child(piece)
	roof.add_child(piece)
	return piece

## The roof of room view `view`'s watch platform, or null where it has none.
static func roof_of(view: Node) -> Node3D:
	return view.get_node_or_null(NODE + "/" + ROOF_NODE) as Node3D if view != null else null
