class_name MallornFlet
extends RefCounted

const FOLDER: String = "house_parts/lorien/"
const DECK: String = "flet-deck"
const LOW: String = "low"
const CHAIN: String = "chain"
const SCREEN: String = "screen"
const PIECES: Dictionary[String, String] = {LOW: "flet-rail", CHAIN: "flet-chain", SCREEN: "screen-open"}
const LONG: Dictionary[String, float] = {LOW: 2.0, CHAIN: 2.0, SCREEN: 5.0}

static func mesh_of(file: String) -> Mesh:
	return TreeDeck.mesh_of(FOLDER + file)


static func build(view: MapRoomView, row: Dictionary) -> void:
	var hole := RoomExits.stair_hole(view) if "down" in view.vertical_exits else Rect2()
	var deck := TreeDeck.piece(DECK, TreeDeck.deck_mesh(FOLDER + DECK, hole), Vector3.UP * TreeDeck.TOP)
	if deck == null:
		return
	deck.name = "Deck"
	view.add_child(deck)
	var corner := TypedRead.arr(row, "trunk")
	if not corner.is_empty():
		var toward := MallornFrames.pair(corner)
		var arms := TreeDeck.piece("flet-arms", mesh_of("flet-arms"), Vector3(toward.x * Grid.SIZE * 0.5, TreeDeck.TOP, toward.y * Grid.SIZE * 0.5))
		if arms != null:
			arms.name = "Tree"
			arms.rotation.y = arms_turn(toward)
			view.add_child(arms)
	var standing := TypedRead.text(row, "stands")
	if not standing.is_empty():
		var hall := TreeDeck.piece(standing, mesh_of(standing), Vector3.UP * TreeDeck.TOP)
		if hall != null:
			hall.name = "Hall"
			view.add_child(hall)
	var rail := TypedRead.text(row, "rail")
	if not rail.is_empty():
		var open: Array[bool] = []
		for side: int in 4:
			open.append(TypedRead.flag(view.shell_facts.sides[side], ShellFacts.OPENING))
		build_rails(view, rail, TreeDeck.runs(open, MallornFrames.pair(corner) if not corner.is_empty() else Vector2.ZERO))


static func arms_turn(toward: Vector2) -> float:
	return atan2(-toward.x, -toward.y) - PI / 4.0


static func build_rails(view: MapRoomView, kind: String, lines: Array[PackedVector2Array]) -> void:
	TreeDeck.build_rails(view, FOLDER + PIECES[kind], LONG[kind], FOLDER + "flet-rail-post" if kind == LOW else "", kind == CHAIN, lines)
