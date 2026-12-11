class_name RopeBridgeModel
extends RefCounted

## The rope bridge's model in place of the built rope deck (MapProps.place(): a `bridge:rope` with no way down opening beside its
## deck (`openings`, deck_openings()), whose rails it could not open; there the built one stands): the user, 2026-10-16, "Stretch it across". The Meshy rope bridge
## cut and tiled 16 long (data/props/meshy_kits/singles-2026-10-11.json, item 10), widened to the deck
## (ObjectBridges.DECK_LENGTH x DECK_WIDTH: wider planks and posts, the rope rails at the deck's edges), its length
## along the deck's X, its posts HEIGHT tall, its planks SINK under the walking level. In a
## holder of its own, which place() turns and moves as it would the built deck. null where it is not installed.
const PIECE: String = "single_rope_bridge_long"
const HEIGHT: float = 1.6
const SINK: float = 0.06

static func make() -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(PIECE)
	if mesh == null:
		return null
	var box: AABB = mesh.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.name = "RopeBridge"
	drawn.mesh = mesh
	drawn.rotation.y = PI / 2
	drawn.scale = Vector3(ObjectBridges.DECK_WIDTH / box.size.x, HEIGHT / box.size.y, ObjectBridges.DECK_LENGTH / box.size.z)
	var middle: Vector3 = drawn.basis * box.get_center()
	drawn.position = Vector3(-middle.x, -box.position.y * drawn.scale.y - SINK, -middle.z)
	var deck := Node3D.new()
	deck.name = "RopeBridgeDeck"
	deck.add_child(drawn)
	return deck

