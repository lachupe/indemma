class_name RopeBridgeModel
extends RefCounted
const LapSpy_rope_bridge_model = preload("res://tools/lap_spy.gd")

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
	LapSpy_rope_bridge_model.lap("rope_bridge_model:15")
	var mesh: Mesh = NatureMeshes.mesh(PIECE)
	LapSpy_rope_bridge_model.lap("rope_bridge_model:16")
	if mesh == null:
		LapSpy_rope_bridge_model.lap("rope_bridge_model:17")
		return null
	LapSpy_rope_bridge_model.lap("rope_bridge_model:18")
	var box: AABB = mesh.get_aabb()
	LapSpy_rope_bridge_model.lap("rope_bridge_model:19")
	var drawn := MeshInstance3D.new()
	LapSpy_rope_bridge_model.lap("rope_bridge_model:20")
	drawn.name = "RopeBridge"
	LapSpy_rope_bridge_model.lap("rope_bridge_model:21")
	drawn.mesh = mesh
	LapSpy_rope_bridge_model.lap("rope_bridge_model:22")
	drawn.rotation.y = PI / 2
	LapSpy_rope_bridge_model.lap("rope_bridge_model:23")
	drawn.scale = Vector3(WayShape.deck_width() / box.size.x, HEIGHT / box.size.y, ObjectBridges.DECK_LENGTH / box.size.z)
	LapSpy_rope_bridge_model.lap("rope_bridge_model:24")
	var middle: Vector3 = drawn.basis * box.get_center()
	LapSpy_rope_bridge_model.lap("rope_bridge_model:25")
	drawn.position = Vector3(-middle.x, -box.position.y * drawn.scale.y - SINK, -middle.z)
	LapSpy_rope_bridge_model.lap("rope_bridge_model:26")
	var deck := Node3D.new()
	LapSpy_rope_bridge_model.lap("rope_bridge_model:27")
	deck.name = "RopeBridgeDeck"
	LapSpy_rope_bridge_model.lap("rope_bridge_model:28")
	deck.add_child(drawn)
	LapSpy_rope_bridge_model.lap("rope_bridge_model:29")
	return deck

