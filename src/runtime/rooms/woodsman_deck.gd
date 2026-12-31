class_name WoodsmanDeck
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const FOLDER: String = "house_parts/woodsman/"
const OUTLINES: Array[String] = ["deck-a", "deck-b", "deck-c"]
const FAR: String = "-far"
const NEAR_REACH: float = 48.0
const RAIL_LONG: float = 2.0

static func build(view: MapRoomView, holes: Array[PackedVector3Array]) -> void:
	LapSpy.lap("woodsman_deck:11")
	var seed_of: int = absi((view.edge_key(0) + ":deck").hash())
	LapSpy.lap("woodsman_deck:12")
	var outline := OUTLINES[seed_of % OUTLINES.size()]
	LapSpy.lap("woodsman_deck:13")
	var angle: float = (seed_of / OUTLINES.size() % 4) * PI * 0.5
	LapSpy.lap("woodsman_deck:14")
	var turned: Array[PackedVector3Array] = []
	LapSpy.lap("woodsman_deck:15")
	for hole: PackedVector3Array in holes:
		LapSpy.lap("woodsman_deck:16")
		turned.append(TreeDeck.swung(hole, -angle))
	LapSpy.lap("woodsman_deck:17")
	var deck := TreeDeck.piece(outline, TreeDeck.deck_mesh(FOLDER + outline, turned), Vector3.UP * TreeDeck.TOP)
	LapSpy.lap("woodsman_deck:18")
	if deck == null:
		LapSpy.lap("woodsman_deck:19")
		return
	LapSpy.lap("woodsman_deck:20")
	deck.rotation.y = angle
	LapSpy.lap("woodsman_deck:21")
	TreeDeck.mount(view, deck)
	LapSpy.lap("woodsman_deck:22")
	var far := TreeDeck.piece(outline + FAR, TreeDeck.deck_mesh(FOLDER + outline + FAR, turned), Vector3.ZERO)
	LapSpy.lap("woodsman_deck:23")
	if far != null:
		LapSpy.lap("woodsman_deck:24")
		far.name = "Far"
		LapSpy.lap("woodsman_deck:25")
		DrawReach.band(deck, 0.0, NEAR_REACH, DrawReach.MARGIN)
		LapSpy.lap("woodsman_deck:26")
		DrawReach.band(far, NEAR_REACH, 0.0, DrawReach.MARGIN)
		LapSpy.lap("woodsman_deck:27")
		deck.add_child(far)
	LapSpy.lap("woodsman_deck:28")
	var rails := Node3D.new()
	LapSpy.lap("woodsman_deck:29")
	rails.name = "Rails"
	LapSpy.lap("woodsman_deck:30")
	rails.transform = deck.transform.affine_inverse()
	LapSpy.lap("woodsman_deck:31")
	deck.add_child(rails)
	LapSpy.lap("woodsman_deck:32")
	TreeDeck.build_rails(rails, FOLDER + "rail", RAIL_LONG, FOLDER + "rail-post", false, TreeDeck.runs(TreeDeck.open_sides(view), Vector2.ZERO))
