class_name BridgeModel
extends RefCounted

## The look a model's deck has: this, then the piece's name (ObjectBridges.build_bridge() builds it as stone where no model stands).
const LOOK: String = "model:"
const SINK: float = 0.03
const WALK: String = "walk"
## Pieces that are the whole of a deck that turns a corner (an L), standing in the deck's own frame: its long arm comes in at the
## -X edge and runs over the middle to the turn's far side, its short arm leaves by the +Z edge (a turn of -1 is the mirror).
## FEAT.120: the Great Causeway's corner, fitted to the cell (tools/blender/fit_corner.py), arms along the cell's middle like
## the span's. Such a piece is not centred (`centre` false in data/props/imported_pieces.json): its origin is the deck's middle.
const CORNER_PIECES: Array[String] = ["ks2_dwarven_causeway_corner"]
## The keys of a room's catalogue record (data/props/bridges.json) that fit its model to the crossing: a uniform scale of its installed
## size, and a turn about the vertical off the crossing in degrees. MapProps carries the record's fit in the slot (FIT_SLOT).
const FIT_SCALE: String = "model_scale"
const FIT_YAW: String = "model_yaw"
## The slot key MapProps.place() reads the fit from (PropLooks.bridge_fit()).
const FIT_SLOT: String = "model_fit"
## The name of the model's deck under the bridge's holder.
const NODE: String = "BridgeModelDeck"

## The piece of a model's look ("model:opening_last_bridge"), "" for any other look.
static func piece_of(look: String) -> String:
	return look.trim_prefix(LOOK) if look.begins_with(LOOK) else ""

## Whether the holder of a bridge prop (a view's "Props/bridge") is drawn by a model, which brings its own arches, piers
## and abutments.
static func owns(holder: Node) -> bool:
	return holder != null and holder.get_node_or_null(NODE) != null

static func stands(appearance: String, slot: Dictionary) -> bool:
	var turn: int = int(slot.get("turn", 0))
	var piece: String = piece_of(appearance)
	if (turn != 0) != (piece in CORNER_PIECES):
		return false
	if not piece.is_empty():
		return NatureMeshes.mesh(piece) != null and not walk_of(piece).is_empty()
	return appearance == "rope" and (slot.get("openings", []) as Array).is_empty() and NatureMeshes.mesh(RopeBridgeModel.PIECE) != null

static func stand(appearance: String, holder: Node3D, turn: int = 0, fit: Dictionary = {}) -> Node3D:
	if piece_of(appearance).is_empty():
		return RopeBridgeModel.make()
	var deck: Node3D = make_corner(piece_of(appearance), turn) if piece_of(appearance) in CORNER_PIECES \
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))))
	holder.set_meta(ObjectBridges.WIDTH_META, deck.get_meta(ObjectBridges.WIDTH_META))
	if deck.has_meta(ObjectBridges.RECT_META):
		holder.set_meta(ObjectBridges.RECT_META, deck.get_meta(ObjectBridges.RECT_META))
	else:
		holder.remove_meta(ObjectBridges.RECT_META)
	return deck

static func walk_of(piece: String) -> Dictionary:
	var walk: Variant = ImportedPieces.row(piece).get(WALK, {})
	return walk if walk is Dictionary else {}

static func make(piece: String, grown: float = 1.0, yaw: float = 0.0) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var walk: Dictionary = walk_of(piece)
	if mesh == null or walk.is_empty():
		return null
	var box: AABB = mesh.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	var along_z: bool = box.size.z > box.size.x
	var along_axis: Vector3 = Vector3.BACK if along_z else Vector3.RIGHT
	var across_axis: Vector3 = Vector3.RIGHT if along_z else Vector3.BACK
	drawn.rotation.y = (PI / 2 if along_z else 0.0) + yaw
	drawn.scale = Vector3.ONE * grown
	var road: Vector3 = drawn.transform.basis * (box.get_center() + across_axis * TypedRead.num(walk, "across"))
	drawn.position = Vector3(-road.x, -(box.position.y + TypedRead.num(walk, "top")) * grown - SINK, -road.z)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	var width: float = TypedRead.num(walk, "width") * grown
	var level: Array = walk.get("level", []) as Array
	deck.set_meta(ObjectBridges.WIDTH_META, width)
	if level.size() == 2:
		var from: float = (drawn.transform.basis * (along_axis * float(level[0]))).x
		var to: float = (drawn.transform.basis * (along_axis * float(level[1]))).x
		deck.set_meta(ObjectBridges.RECT_META, Rect2(minf(from, to), -width / 2.0, absf(to - from), width))
	return deck

## A corner piece (CORNER_PIECES) of `turn` (+1 or -1) stood as a deck: in its own frame, as fitted, mirrored across Z for -1.
static func make_corner(piece: String, turn: int) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	if turn < 0:
		drawn.scale = Vector3(1, 1, -1)
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, WayShape.deck_width())
	return deck
