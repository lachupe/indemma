class_name MallornFlet
extends RefCounted
const LapSpy_mallorn_flet = preload("res://tools/lap_spy.gd")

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
	LapSpy_mallorn_flet.lap("mallorn_flet:27")
	var deck := TreeDeck.piece(DECK, TreeDeck.deck_mesh(FOLDER + DECK, holes), Vector3.UP * TreeDeck.TOP)
	LapSpy_mallorn_flet.lap("mallorn_flet:28")
	if deck == null:
		LapSpy_mallorn_flet.lap("mallorn_flet:29")
		return
	LapSpy_mallorn_flet.lap("mallorn_flet:30")
	TreeDeck.mount(view, deck)
	LapSpy_mallorn_flet.lap("mallorn_flet:31")
	var corner := TypedRead.arr(row, "trunk")
	LapSpy_mallorn_flet.lap("mallorn_flet:32")
	if not corner.is_empty():
		LapSpy_mallorn_flet.lap("mallorn_flet:33")
		var toward := MallornFrames.pair(corner)
		LapSpy_mallorn_flet.lap("mallorn_flet:34")
		var arms := TreeDeck.piece("flet-arms", TreeDeck.mesh_of(FOLDER + "flet-arms"), Vector3(toward.x * Grid.SIZE * 0.5, TreeDeck.TOP, toward.y * Grid.SIZE * 0.5))
		LapSpy_mallorn_flet.lap("mallorn_flet:35")
		if arms != null:
			LapSpy_mallorn_flet.lap("mallorn_flet:36")
			arms.name = "Tree"
			LapSpy_mallorn_flet.lap("mallorn_flet:37")
			arms.rotation.y = arms_turn(toward)
			LapSpy_mallorn_flet.lap("mallorn_flet:38")
			view.add_child(arms)
	LapSpy_mallorn_flet.lap("mallorn_flet:39")
	var stands_val: Variant = row.get("stands", "")
	LapSpy_mallorn_flet.lap("mallorn_flet:40")
	var stand_names: Array[String] = []
	LapSpy_mallorn_flet.lap("mallorn_flet:41")
	if stands_val is Array:
		LapSpy_mallorn_flet.lap("mallorn_flet:42")
		for item: Variant in (stands_val as Array):
			LapSpy_mallorn_flet.lap("mallorn_flet:43")
			var piece_name := str(item)
			LapSpy_mallorn_flet.lap("mallorn_flet:44")
			if not piece_name.is_empty():
				LapSpy_mallorn_flet.lap("mallorn_flet:45")
				stand_names.append(piece_name)
	elif stands_val is String and not (stands_val as String).is_empty():
		LapSpy_mallorn_flet.lap("mallorn_flet:47")
		stand_names.append(stands_val as String)
	LapSpy_mallorn_flet.lap("mallorn_flet:48")
	for i: int in stand_names.size():
		LapSpy_mallorn_flet.lap("mallorn_flet:49")
		var piece_name: String = stand_names[i]
		LapSpy_mallorn_flet.lap("mallorn_flet:50")
		var hall := TreeDeck.piece(piece_name, TreeDeck.mesh_of(FOLDER + piece_name), Vector3.UP * TreeDeck.TOP)
		LapSpy_mallorn_flet.lap("mallorn_flet:51")
		if hall != null:
			LapSpy_mallorn_flet.lap("mallorn_flet:52")
			hall.name = "Hall" if i == 0 else "Hall%d" % i
			LapSpy_mallorn_flet.lap("mallorn_flet:53")
			if TypedRead.arr(RoomTrees.ALOFT.data, "passable").has(piece_name):
				LapSpy_mallorn_flet.lap("mallorn_flet:54")
				hall.set_meta(StandClear.WALKABLE, true)
			LapSpy_mallorn_flet.lap("mallorn_flet:55")
			view.add_child(hall)
	LapSpy_mallorn_flet.lap("mallorn_flet:56")
	var open := TreeDeck.open_sides(view)
	LapSpy_mallorn_flet.lap("mallorn_flet:57")
	var rail := TypedRead.text(row, "rail")
	LapSpy_mallorn_flet.lap("mallorn_flet:58")
	if not rail.is_empty():
		LapSpy_mallorn_flet.lap("mallorn_flet:59")
		var gap: float = TypedRead.num(MallornFrames.screen_opening(), "width") * 0.5 if rail == SCREEN else TreeDeck.GAP
		LapSpy_mallorn_flet.lap("mallorn_flet:60")
		var lines := TreeDeck.runs(open, MallornFrames.pair(corner) if not corner.is_empty() else Vector2.ZERO, gap)
		LapSpy_mallorn_flet.lap("mallorn_flet:61")
		if rail == SCREEN and not TypedRead.text(row, "living_wall").is_empty():
			LapSpy_mallorn_flet.lap("mallorn_flet:62")
			lines = build_living_walls(view, lines)
		LapSpy_mallorn_flet.lap("mallorn_flet:63")
		TreeDeck.build_rails(view, FOLDER + PIECES[rail], LONG[rail], FOLDER + "flet-rail-post" if rail == LOW else "", rail == CHAIN, lines)
	LapSpy_mallorn_flet.lap("mallorn_flet:64")
	var chimes_side := TypedRead.text(row, "chimes")
	LapSpy_mallorn_flet.lap("mallorn_flet:65")
	if not chimes_side.is_empty():
		LapSpy_mallorn_flet.lap("mallorn_flet:66")
		build_chimes(view, chimes_side)
	LapSpy_mallorn_flet.lap("mallorn_flet:67")
	if TypedRead.flag(row, "drapes"):
		LapSpy_mallorn_flet.lap("mallorn_flet:68")
		build_drapes(view, open)
	LapSpy_mallorn_flet.lap("mallorn_flet:69")
	if TypedRead.flag(row, "dividers"):
		LapSpy_mallorn_flet.lap("mallorn_flet:70")
		build_dividers(view)


static func build_living_walls(view: MapRoomView, lines: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	LapSpy_mallorn_flet.lap("mallorn_flet:74")
	var screens: Array[PackedVector2Array] = []
	LapSpy_mallorn_flet.lap("mallorn_flet:75")
	var walls: Array[PackedVector2Array] = []
	LapSpy_mallorn_flet.lap("mallorn_flet:76")
	var drapes: Array[Transform3D] = []
	LapSpy_mallorn_flet.lap("mallorn_flet:77")
	for line: PackedVector2Array in lines:
		LapSpy_mallorn_flet.lap("mallorn_flet:78")
		var way := line[1] - line[0]
		LapSpy_mallorn_flet.lap("mallorn_flet:79")
		if not is_equal_approx(way.length(), TreeDeck.RAIL_TURN * 2.0):
			LapSpy_mallorn_flet.lap("mallorn_flet:80")
			screens.append(line)
			LapSpy_mallorn_flet.lap("mallorn_flet:81")
			continue
		LapSpy_mallorn_flet.lap("mallorn_flet:82")
		var along := way.normalized()
		LapSpy_mallorn_flet.lap("mallorn_flet:83")
		var inward := Vector2(-along.y, along.x)
		LapSpy_mallorn_flet.lap("mallorn_flet:84")
		var middle := (line[0] + line[1]) * 0.5
		LapSpy_mallorn_flet.lap("mallorn_flet:85")
		var first := middle - along * (WALL_SPAN * 0.5)
		LapSpy_mallorn_flet.lap("mallorn_flet:86")
		var last := middle + along * (WALL_SPAN * 0.5)
		LapSpy_mallorn_flet.lap("mallorn_flet:87")
		walls.append(PackedVector2Array([first + inward * WALL_INSET, last + inward * WALL_INSET]))
		LapSpy_mallorn_flet.lap("mallorn_flet:88")
		screens.append(PackedVector2Array([line[0], first]))
		LapSpy_mallorn_flet.lap("mallorn_flet:89")
		screens.append(PackedVector2Array([last, line[1]]))
		LapSpy_mallorn_flet.lap("mallorn_flet:90")
		var turn := Basis(Vector3.UP, atan2(-along.y, along.x))
		LapSpy_mallorn_flet.lap("mallorn_flet:91")
		for flank: Vector2 in [(line[0] + first) * 0.5, (line[1] + last) * 0.5]:
			LapSpy_mallorn_flet.lap("mallorn_flet:92")
			var at := flank + inward * DRAPE_INSET
			LapSpy_mallorn_flet.lap("mallorn_flet:93")
			drapes.append(Transform3D(turn, Vector3(at.x, TreeDeck.TOP + DRAPE_Y, at.y)))
	LapSpy_mallorn_flet.lap("mallorn_flet:94")
	TreeDeck.build_rails(view, LIVING_WALL, WALL_SPAN, "", false, walls)
	LapSpy_mallorn_flet.lap("mallorn_flet:95")
	TreeDeck.add_many(view, FOLDER + DRAPE, drapes)
	LapSpy_mallorn_flet.lap("mallorn_flet:96")
	return screens


static func ground_row(key: String) -> Dictionary:
	LapSpy_mallorn_flet.lap("mallorn_flet:100")
	return TypedRead.dict(TypedRead.dict(RoomTrees.ALOFT.data, "ground_stands"), key)


static func build_ground(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_mallorn_flet.lap("mallorn_flet:104")
	var row := ground_row(OverlayKeys.stable_key(catalogue, view.id))
	LapSpy_mallorn_flet.lap("mallorn_flet:105")
	for stand: Variant in TypedRead.arr(row, "stands"):
		LapSpy_mallorn_flet.lap("mallorn_flet:106")
		stand_on_ground(view, str(stand), str(stand).to_pascal_case(), 0.0)
	LapSpy_mallorn_flet.lap("mallorn_flet:107")
	var turned := TypedRead.dict(row, "turned")
	LapSpy_mallorn_flet.lap("mallorn_flet:108")
	for stand: Variant in turned:
		LapSpy_mallorn_flet.lap("mallorn_flet:109")
		var angles := TypedRead.arr(turned, str(stand))
		LapSpy_mallorn_flet.lap("mallorn_flet:110")
		for i: int in angles.size():
			LapSpy_mallorn_flet.lap("mallorn_flet:111")
			stand_on_ground(view, str(stand), "%s%d" % [str(stand).to_pascal_case(), i], -deg_to_rad(float(angles[i])))


static func stand_on_ground(view: MapRoomView, stand: String, node_name: String, yaw: float) -> void:
	LapSpy_mallorn_flet.lap("mallorn_flet:115")
	var piece := TreeDeck.piece(stand, TreeDeck.mesh_of(FOLDER + stand), Vector3.ZERO)
	LapSpy_mallorn_flet.lap("mallorn_flet:116")
	if piece != null:
		LapSpy_mallorn_flet.lap("mallorn_flet:117")
		piece.name = node_name
		LapSpy_mallorn_flet.lap("mallorn_flet:118")
		piece.rotation.y = yaw
		LapSpy_mallorn_flet.lap("mallorn_flet:119")
		view.add_child(piece)


static func undrawn(items: Array[Dictionary], fates: Dictionary, key: String) -> Array[Dictionary]:
	LapSpy_mallorn_flet.lap("mallorn_flet:123")
	var gone := TypedRead.arr(ground_row(key), "replaces")
	LapSpy_mallorn_flet.lap("mallorn_flet:124")
	if gone.is_empty():
		LapSpy_mallorn_flet.lap("mallorn_flet:125")
		return items
	LapSpy_mallorn_flet.lap("mallorn_flet:126")
	return PropFates.lose(items, fates, "the standing parts of the room draw this", func(item: Dictionary) -> bool: return gone.has(PropNames.kind_of(str(item["prop"]))))


static func placed_spec(spec: Dictionary, kind: String, key: String) -> Dictionary:
	LapSpy_mallorn_flet.lap("mallorn_flet:130")
	return spec.merged({"place": "center"}, true) if TypedRead.arr(ground_row(key), "middle").has(kind) else spec


static func build_chimes(view: MapRoomView, side_name: String) -> void:
	LapSpy_mallorn_flet.lap("mallorn_flet:134")
	var side_idx: int = ["west", "north", "east", "south"].find(side_name)
	LapSpy_mallorn_flet.lap("mallorn_flet:135")
	if side_idx < 0:
		LapSpy_mallorn_flet.lap("mallorn_flet:136")
		return
	LapSpy_mallorn_flet.lap("mallorn_flet:137")
	var mesh := TreeDeck.mesh_of(FOLDER + CHIME)
	LapSpy_mallorn_flet.lap("mallorn_flet:138")
	var post_mesh := TreeDeck.mesh_of(FOLDER + CHIME_POST)
	LapSpy_mallorn_flet.lap("mallorn_flet:139")
	if mesh == null:
		LapSpy_mallorn_flet.lap("mallorn_flet:140")
		return
	LapSpy_mallorn_flet.lap("mallorn_flet:141")
	var ahead := TreeDeck.AHEAD[side_idx]
	LapSpy_mallorn_flet.lap("mallorn_flet:142")
	var along := Vector2(-ahead.y, ahead.x)
	LapSpy_mallorn_flet.lap("mallorn_flet:143")
	var yaw: float = atan2(-ahead.x, -ahead.y)
	LapSpy_mallorn_flet.lap("mallorn_flet:144")
	for i: int in CHIME_ALONG.size():
		LapSpy_mallorn_flet.lap("mallorn_flet:145")
		var spot := ahead * TreeDeck.RAIL_AT + along * CHIME_ALONG[i]
		LapSpy_mallorn_flet.lap("mallorn_flet:146")
		if post_mesh != null:
			LapSpy_mallorn_flet.lap("mallorn_flet:147")
			var post := TreeDeck.piece(CHIME_POST, post_mesh, Vector3(spot.x, TreeDeck.TOP, spot.y))
			LapSpy_mallorn_flet.lap("mallorn_flet:148")
			if post != null:
				LapSpy_mallorn_flet.lap("mallorn_flet:149")
				post.name = "ChimePost%d" % i
				LapSpy_mallorn_flet.lap("mallorn_flet:150")
				post.rotation.y = yaw
				LapSpy_mallorn_flet.lap("mallorn_flet:151")
				view.add_child(post)
		LapSpy_mallorn_flet.lap("mallorn_flet:152")
		var hang := spot - ahead * 0.36
		LapSpy_mallorn_flet.lap("mallorn_flet:153")
		var node := TreeDeck.piece(CHIME, mesh, Vector3(hang.x, TreeDeck.TOP + CHIME_Y, hang.y))
		LapSpy_mallorn_flet.lap("mallorn_flet:154")
		if node != null:
			LapSpy_mallorn_flet.lap("mallorn_flet:155")
			node.name = "Chime%d" % i
			LapSpy_mallorn_flet.lap("mallorn_flet:156")
			view.add_child(node)


static func build_drapes(view: MapRoomView, open: Array[bool]) -> void:
	LapSpy_mallorn_flet.lap("mallorn_flet:160")
	var mesh := TreeDeck.mesh_of(FOLDER + DRAPE)
	LapSpy_mallorn_flet.lap("mallorn_flet:161")
	if mesh == null:
		LapSpy_mallorn_flet.lap("mallorn_flet:162")
		return
	LapSpy_mallorn_flet.lap("mallorn_flet:163")
	var idx: int = 0
	LapSpy_mallorn_flet.lap("mallorn_flet:164")
	for side: int in 4:
		LapSpy_mallorn_flet.lap("mallorn_flet:165")
		if open[side]:
			LapSpy_mallorn_flet.lap("mallorn_flet:166")
			continue
		LapSpy_mallorn_flet.lap("mallorn_flet:167")
		var ahead := TreeDeck.AHEAD[side]
		LapSpy_mallorn_flet.lap("mallorn_flet:168")
		var along := Vector2(-ahead.y, ahead.x)
		LapSpy_mallorn_flet.lap("mallorn_flet:169")
		var yaw: float = atan2(-ahead.x, -ahead.y)
		LapSpy_mallorn_flet.lap("mallorn_flet:170")
		for offset: float in DRAPE_ALONG:
			LapSpy_mallorn_flet.lap("mallorn_flet:171")
			var spot := ahead * TreeDeck.RAIL_AT + along * offset
			LapSpy_mallorn_flet.lap("mallorn_flet:172")
			var node := TreeDeck.piece(DRAPE, mesh, Vector3(spot.x, TreeDeck.TOP + DRAPE_Y, spot.y))
			LapSpy_mallorn_flet.lap("mallorn_flet:173")
			if node != null:
				LapSpy_mallorn_flet.lap("mallorn_flet:174")
				node.name = "Drape%d" % idx
				LapSpy_mallorn_flet.lap("mallorn_flet:175")
				node.rotation.y = yaw
				LapSpy_mallorn_flet.lap("mallorn_flet:176")
				view.add_child(node)
				LapSpy_mallorn_flet.lap("mallorn_flet:177")
				idx += 1


static func build_dividers(view: MapRoomView) -> void:
	LapSpy_mallorn_flet.lap("mallorn_flet:181")
	var mesh := TreeDeck.mesh_of(FOLDER + PIECES[SCREEN])
	LapSpy_mallorn_flet.lap("mallorn_flet:182")
	if mesh == null:
		LapSpy_mallorn_flet.lap("mallorn_flet:183")
		return
	LapSpy_mallorn_flet.lap("mallorn_flet:184")
	var reserved: Array[Vector3] = []
	LapSpy_mallorn_flet.lap("mallorn_flet:185")
	for i: int in DIVIDERS.size():
		LapSpy_mallorn_flet.lap("mallorn_flet:186")
		var spec: Array = DIVIDERS[i]
		LapSpy_mallorn_flet.lap("mallorn_flet:187")
		var at: Vector2 = spec[0]
		LapSpy_mallorn_flet.lap("mallorn_flet:188")
		var yaw: float = float(spec[1])
		LapSpy_mallorn_flet.lap("mallorn_flet:189")
		var node := TreeDeck.piece(PIECES[SCREEN], mesh, Vector3(at.x, TreeDeck.TOP, at.y))
		LapSpy_mallorn_flet.lap("mallorn_flet:190")
		if node != null:
			LapSpy_mallorn_flet.lap("mallorn_flet:191")
			node.name = "Divider%d" % i
			LapSpy_mallorn_flet.lap("mallorn_flet:192")
			node.rotation.y = yaw
			LapSpy_mallorn_flet.lap("mallorn_flet:193")
			node.scale = DIVIDER_SCALE
			LapSpy_mallorn_flet.lap("mallorn_flet:194")
			view.add_child(node)
			LapSpy_mallorn_flet.lap("mallorn_flet:195")
			var dir := Vector2(cos(yaw), -sin(yaw))
			LapSpy_mallorn_flet.lap("mallorn_flet:196")
			for step: float in [-1.3, 0.0, 1.3]:
				LapSpy_mallorn_flet.lap("mallorn_flet:197")
				var pt := at + dir * step
				LapSpy_mallorn_flet.lap("mallorn_flet:198")
				reserved.append(Vector3(pt.x, pt.y, 0.85))
	LapSpy_mallorn_flet.lap("mallorn_flet:199")
	view.set_meta(DIVIDER_SOLIDS, reserved)


static func taken(view: MapRoomView) -> Array[Vector3]:
	LapSpy_mallorn_flet.lap("mallorn_flet:203")
	var found: Array[Vector3] = []
	LapSpy_mallorn_flet.lap("mallorn_flet:204")
	if view != null and view.has_meta(DIVIDER_SOLIDS):
		LapSpy_mallorn_flet.lap("mallorn_flet:205")
		for item: Variant in (view.get_meta(DIVIDER_SOLIDS) as Array):
			LapSpy_mallorn_flet.lap("mallorn_flet:206")
			if item is Vector3:
				LapSpy_mallorn_flet.lap("mallorn_flet:207")
				found.append(item as Vector3)
	LapSpy_mallorn_flet.lap("mallorn_flet:208")
	return found


static func arms_turn(toward: Vector2) -> float:
	LapSpy_mallorn_flet.lap("mallorn_flet:212")
	return atan2(-toward.x, -toward.y) - PI / 4.0
