class_name MallornFlet
extends RefCounted

const FOLDER: String = "house_parts/lorien/"
const DECK: String = "flet-deck"
const LOW: String = "low"
const CHAIN: String = "chain"
const SCREEN: String = "screen"
const PIECES: Dictionary[String, String] = {LOW: "flet-rail", CHAIN: "flet-chain", SCREEN: "screen-open"}
const LONG: Dictionary[String, float] = {LOW: 2.0, CHAIN: 2.0, SCREEN: 5.0}

static func build(view: MapRoomView, row: Dictionary, holes: Array[PackedVector3Array]) -> void:
	var deck := TreeDeck.piece(DECK, TreeDeck.deck_mesh(FOLDER + DECK, holes), Vector3.UP * TreeDeck.TOP)
	if deck == null:
		return
	deck.name = "Deck"
	view.add_child(deck)
	var corner := TypedRead.arr(row, "trunk")
	if not corner.is_empty():
		var toward := MallornFrames.pair(corner)
		var arms := TreeDeck.piece("flet-arms", TreeDeck.mesh_of(FOLDER + "flet-arms"), Vector3(toward.x * Grid.SIZE * 0.5, TreeDeck.TOP, toward.y * Grid.SIZE * 0.5))
		if arms != null:
			arms.name = "Tree"
			arms.rotation.y = arms_turn(toward)
			view.add_child(arms)
	var standing := TypedRead.text(row, "stands")
	if not standing.is_empty():
		var hall := TreeDeck.piece(standing, TreeDeck.mesh_of(FOLDER + standing), Vector3.UP * TreeDeck.TOP)
		if hall != null:
			hall.name = "Hall"
			view.add_child(hall)
	var rail := TypedRead.text(row, "rail")
	if not rail.is_empty():
		var gap: float = TypedRead.num(MallornFrames.screen_opening(), "width") * 0.5 if rail == SCREEN else TreeDeck.GAP
		var lines := TreeDeck.runs(TreeDeck.open_sides(view), MallornFrames.pair(corner) if not corner.is_empty() else Vector2.ZERO, gap)
		TreeDeck.build_rails(view, FOLDER + PIECES[rail], LONG[rail], FOLDER + "flet-rail-post" if rail == LOW else "", rail == CHAIN, lines)


static func arms_turn(toward: Vector2) -> float:
	return atan2(-toward.x, -toward.y) - PI / 4.0
