class_name MallornFlet
extends RefCounted

const FOLDER: String = "house_parts/lorien/"
const DECK: String = "flet-deck"
const LOW: String = "low"
const CHAIN: String = "chain"
const SCREEN: String = "screen"
const LIVING_WALL: String = "house_parts/elven/living-wall"
const WALL_SPAN: float = 4.0
const WALL_INSET: float = 0.4
const DRAPE_INSET: float = 0.27
const CHIME: String = "flet-chime"
const CHIME_POST: String = "flet-chime-post"
const DRAPE: String = "flet-drape"
const PIECES: Dictionary[String, String] = {LOW: "flet-rail", CHAIN: "flet-chain", SCREEN: "screen-open"}
const LONG: Dictionary[String, float] = {LOW: 2.0, CHAIN: 2.0, SCREEN: 5.0}
const CHIME_Y: float = 2.85
const CHIME_ALONG: Array[float] = [-3.2, 0.0, 3.2]
const DRAPE_Y: float = 2.75
const DRAPE_ALONG: Array[float] = [-3.4, 0.0, 3.4]
const DIVIDER_SCALE: Vector3 = Vector3(0.75, 0.75, 1.0)
const DIVIDERS: Array[Array] = [[Vector2(-3.8, -1.8), 0.0], [Vector2(2.6, 2.8), PI * 0.5]]
const DIVIDER_SOLIDS: StringName = &"flet_solids"

static func build(view: MapRoomView, row: Dictionary, holes: Array[PackedVector3Array]) -> void:
	var deck := TreeDeck.piece(DECK, TreeDeck.deck_mesh(FOLDER + DECK, holes), Vector3.UP * TreeDeck.TOP)
	if deck == null:
		return
	TreeDeck.mount(view, deck)
	FletOpenings.keep(view.catalogue_of(), view.id, deck, holes)
	var corner := TypedRead.arr(row, "trunk")
	if not corner.is_empty():
		var toward := MallornFrames.pair(corner)
		var arms := TreeDeck.piece("flet-arms", TreeDeck.mesh_of(FOLDER + "flet-arms"), Vector3(toward.x * Grid.SIZE * 0.5, TreeDeck.TOP, toward.y * Grid.SIZE * 0.5))
		if arms != null:
			arms.name = "Tree"
			arms.rotation.y = arms_turn(toward)
			view.add_child(arms)
	var stands_val: Variant = row.get("stands", "")
	var stand_names: Array[String] = []
	if stands_val is Array:
		for item: Variant in (stands_val as Array):
			var piece_name := str(item)
			if not piece_name.is_empty():
				stand_names.append(piece_name)
	elif stands_val is String and not (stands_val as String).is_empty():
		stand_names.append(stands_val as String)
	for i: int in stand_names.size():
		var piece_name: String = stand_names[i]
		var hall := TreeDeck.piece(piece_name, TreeDeck.mesh_of(FOLDER + piece_name), Vector3.UP * TreeDeck.TOP)
		if hall != null:
			hall.name = "Hall" if i == 0 else "Hall%d" % i
			if TypedRead.arr(RoomTrees.ALOFT.data, "passable").has(piece_name):
				hall.set_meta(StandClear.WALKABLE, true)
			view.add_child(hall)
	var open := TreeDeck.open_sides(view)
	var rail := TypedRead.text(row, "rail")
	if not rail.is_empty():
		var gap: float = TypedRead.num(MallornFrames.screen_opening(), "width") * 0.5 if rail == SCREEN else TreeDeck.GAP
		var lines := TreeDeck.runs(open, MallornFrames.pair(corner) if not corner.is_empty() else Vector2.ZERO, gap)
		if rail == SCREEN and not TypedRead.text(row, "living_wall").is_empty():
			lines = build_living_walls(view, lines)
		TreeDeck.build_rails(view, FOLDER + PIECES[rail], LONG[rail], FOLDER + "flet-rail-post" if rail == LOW else "", rail == CHAIN, lines)
	var chimes_side := TypedRead.text(row, "chimes")
	if not chimes_side.is_empty():
		build_chimes(view, chimes_side)
	if TypedRead.flag(row, "drapes"):
		build_drapes(view, open)
	if TypedRead.flag(row, "dividers"):
		build_dividers(view)


static func build_living_walls(view: MapRoomView, lines: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var screens: Array[PackedVector2Array] = []
	var walls: Array[PackedVector2Array] = []
	var drapes: Array[Transform3D] = []
	for line: PackedVector2Array in lines:
		var way := line[1] - line[0]
		if not is_equal_approx(way.length(), TreeDeck.RAIL_TURN * 2.0):
			screens.append(line)
			continue
		var along := way.normalized()
		var inward := Vector2(-along.y, along.x)
		var middle := (line[0] + line[1]) * 0.5
		var first := middle - along * (WALL_SPAN * 0.5)
		var last := middle + along * (WALL_SPAN * 0.5)
		walls.append(PackedVector2Array([first + inward * WALL_INSET, last + inward * WALL_INSET]))
		screens.append(PackedVector2Array([line[0], first]))
		screens.append(PackedVector2Array([last, line[1]]))
		var turn := Basis(Vector3.UP, atan2(-along.y, along.x))
		for flank: Vector2 in [(line[0] + first) * 0.5, (line[1] + last) * 0.5]:
			var at := flank + inward * DRAPE_INSET
			drapes.append(Transform3D(turn, Vector3(at.x, TreeDeck.TOP + DRAPE_Y, at.y)))
	TreeDeck.build_rails(view, LIVING_WALL, WALL_SPAN, "", false, walls)
	TreeDeck.add_many(view, FOLDER + DRAPE, drapes)
	return screens


static func ground_row(key: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(RoomTrees.ALOFT.data, "ground_stands"), key)


static func build_ground(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var row := ground_row(OverlayKeys.stable_key(catalogue, view.id))
	for stand: Variant in TypedRead.arr(row, "stands"):
		stand_on_ground(view, str(stand), str(stand).to_pascal_case(), 0.0)
	var turned := TypedRead.dict(row, "turned")
	for stand: Variant in turned:
		var angles := TypedRead.arr(turned, str(stand))
		for i: int in angles.size():
			stand_on_ground(view, str(stand), "%s%d" % [str(stand).to_pascal_case(), i], -deg_to_rad(float(angles[i])))


static func stand_on_ground(view: MapRoomView, stand: String, node_name: String, yaw: float) -> void:
	var piece := TreeDeck.piece(stand, TreeDeck.mesh_of(FOLDER + stand), Vector3.ZERO)
	if piece != null:
		piece.name = node_name
		piece.rotation.y = yaw
		view.add_child(piece)


static func undrawn(items: Array[Dictionary], fates: Dictionary, key: String) -> Array[Dictionary]:
	var gone := TypedRead.arr(ground_row(key), "replaces")
	if gone.is_empty():
		return items
	return PropFates.lose(items, fates, "the standing parts of the room draw this", func(item: Dictionary) -> bool: return gone.has(PropNames.kind_of(str(item["prop"]))))


static func placed_spec(spec: Dictionary, kind: String, key: String) -> Dictionary:
	return spec.merged({"place": "center"}, true) if TypedRead.arr(ground_row(key), "middle").has(kind) else spec


static func build_chimes(view: MapRoomView, side_name: String) -> void:
	var side_idx: int = ["west", "north", "east", "south"].find(side_name)
	if side_idx < 0:
		return
	var mesh := TreeDeck.mesh_of(FOLDER + CHIME)
	var post_mesh := TreeDeck.mesh_of(FOLDER + CHIME_POST)
	if mesh == null:
		return
	var ahead := TreeDeck.AHEAD[side_idx]
	var along := Vector2(-ahead.y, ahead.x)
	var yaw: float = atan2(-ahead.x, -ahead.y)
	for i: int in CHIME_ALONG.size():
		var spot := ahead * TreeDeck.RAIL_AT + along * CHIME_ALONG[i]
		if post_mesh != null:
			var post := TreeDeck.piece(CHIME_POST, post_mesh, Vector3(spot.x, TreeDeck.TOP, spot.y))
			if post != null:
				post.name = "ChimePost%d" % i
				post.rotation.y = yaw
				view.add_child(post)
		var hang := spot - ahead * 0.36
		var node := TreeDeck.piece(CHIME, mesh, Vector3(hang.x, TreeDeck.TOP + CHIME_Y, hang.y))
		if node != null:
			node.name = "Chime%d" % i
			view.add_child(node)


static func build_drapes(view: MapRoomView, open: Array[bool]) -> void:
	var mesh := TreeDeck.mesh_of(FOLDER + DRAPE)
	if mesh == null:
		return
	var idx: int = 0
	for side: int in 4:
		if open[side]:
			continue
		var ahead := TreeDeck.AHEAD[side]
		var along := Vector2(-ahead.y, ahead.x)
		var yaw: float = atan2(-ahead.x, -ahead.y)
		for offset: float in DRAPE_ALONG:
			var spot := ahead * TreeDeck.RAIL_AT + along * offset
			var node := TreeDeck.piece(DRAPE, mesh, Vector3(spot.x, TreeDeck.TOP + DRAPE_Y, spot.y))
			if node != null:
				node.name = "Drape%d" % idx
				node.rotation.y = yaw
				view.add_child(node)
				idx += 1


static func build_dividers(view: MapRoomView) -> void:
	var mesh := TreeDeck.mesh_of(FOLDER + PIECES[SCREEN])
	if mesh == null:
		return
	var reserved: Array[Vector3] = []
	for i: int in DIVIDERS.size():
		var spec: Array = DIVIDERS[i]
		var at: Vector2 = spec[0]
		var yaw: float = float(spec[1])
		var node := TreeDeck.piece(PIECES[SCREEN], mesh, Vector3(at.x, TreeDeck.TOP, at.y))
		if node != null:
			node.name = "Divider%d" % i
			node.rotation.y = yaw
			node.scale = DIVIDER_SCALE
			view.add_child(node)
			var dir := Vector2(cos(yaw), -sin(yaw))
			for step: float in [-1.3, 0.0, 1.3]:
				var pt := at + dir * step
				reserved.append(Vector3(pt.x, pt.y, 0.85))
	view.set_meta(DIVIDER_SOLIDS, reserved)


static func taken(view: MapRoomView) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if view != null and view.has_meta(DIVIDER_SOLIDS):
		for item: Variant in (view.get_meta(DIVIDER_SOLIDS) as Array):
			if item is Vector3:
				found.append(item as Vector3)
	return found


static func arms_turn(toward: Vector2) -> float:
	return atan2(-toward.x, -toward.y) - PI / 4.0
