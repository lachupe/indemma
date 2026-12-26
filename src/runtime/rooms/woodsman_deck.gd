class_name WoodsmanDeck
extends RefCounted

const FOLDER: String = "house_parts/woodsman/"
const OUTLINES: Array[String] = ["deck-a", "deck-b", "deck-c"]
const FAR: String = "-far"
const NEAR_REACH: float = 48.0
const RAIL_LONG: float = 2.0

static func build(view: MapRoomView, holes: Array[PackedVector3Array]) -> void:
	var seed_of: int = absi((view.edge_key(0) + ":deck").hash())
	var outline := OUTLINES[seed_of % OUTLINES.size()]
	var angle: float = (seed_of / OUTLINES.size() % 4) * PI * 0.5
	var turned: Array[PackedVector3Array] = []
	for hole: PackedVector3Array in holes:
		turned.append(TreeDeck.swung(hole, -angle))
	var deck := TreeDeck.piece(outline, TreeDeck.deck_mesh(FOLDER + outline, turned), Vector3.UP * TreeDeck.TOP)
	if deck == null:
		return
	deck.name = "Deck"
	deck.rotation.y = angle
	view.add_child(deck)
	var far := TreeDeck.piece(outline + FAR, TreeDeck.deck_mesh(FOLDER + outline + FAR, turned), Vector3.ZERO)
	if far != null:
		far.name = "Far"
		DrawReach.band(deck, 0.0, NEAR_REACH, DrawReach.MARGIN)
		DrawReach.band(far, NEAR_REACH, 0.0, DrawReach.MARGIN)
		deck.add_child(far)
	var rails := Node3D.new()
	rails.name = "Rails"
	rails.transform = deck.transform.affine_inverse()
	deck.add_child(rails)
	TreeDeck.build_rails(rails, FOLDER + "rail", RAIL_LONG, FOLDER + "rail-post", false, TreeDeck.runs(TreeDeck.open_sides(view), Vector2.ZERO))
