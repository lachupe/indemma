# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const FILLS: String = "(?i)\\bfill(?:s|ing) the (?:room|hall)\\b"
const FOOT: float = 1.3
const FILLED: Array[String] = ["7", "2482", "97406", "110566", "119143"]
const INNS: Array[String] = ["2482", "110566"]
const FIXED: Array[String] = ["hearth", "counter"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	if not laid.error.is_empty():
		end_test(1)
		return
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var fills: RegEx = RegEx.create_from_string(FILLS)
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var looked: Array[String] = []
	for id: String in laid.catalogue.room_table.ids():
		var told: Array[Dictionary] = laid.overlay.room_items(laid.catalogue, id, false).filter(func(item: Dictionary) -> bool:
			return PropNames.kind_of(TypedRead.text(item, "prop")) == "table" and fills.search(TypedRead.text(item, "where")) != null)
		if not told.is_empty() and look_at(laid, id, index):
			looked.append(id)
	print("rooms filled with tables: ", looked)
	for id: String in FILLED:
		check(looked.has(id), "Tables fill room %s in rows" % id)
	end_test()

func look_at(laid: BakedMapLoad.Loaded, id: String, index: BuildingIndex) -> bool:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(laid.catalogue, laid.overlay, id, index)
	if not view.has_node("Props"):
		MapProps.build(view, laid.catalogue, laid.overlay)
	var props := view.get_node_or_null("Props") as Node3D
	var plan: Dictionary = TypedRead.dict_of(props.get_meta("arranged_table", {})) if props != null else {}
	if TypedRead.text(plan, "kind") != "fill":
		view.free()
		return false
	var dims: Vector2 = laid.catalogue.layout.dims_of(id)
	var foot: float = FOOT / maxf(1.0, minf(dims.x, dims.y))
	var area: ActiveArea = RoomArea.dressing_of(view)
	var tables: Array[Vector3] = []
	var in_way: int = 0
	var fixed: Dictionary[String, int] = {}
	var fronts: Array[Vector3] = []
	for piece: Node in props.get_children():
		var kind: String = str(piece.get_meta("kind", ""))
		if FIXED.has(kind):
			fixed[kind] = fixed.get(kind, 0) + 1
			fronts.append(front_of(piece as Node3D))
		if kind != "table":
			continue
		var at: Vector3 = (piece as Node3D).position
		tables.append(at)
		in_way += int(area.on_way(at, foot) or PropSlots.in_stairwell(view, at, foot))
	for anchor: Dictionary in FigureFloor.anchors(view, "shopkeeper", props):
		fronts.append(RoomSpots.counter_spot(anchor))
	view.free()
	var spent: int = TypedRead.int_of(plan, "usec", -1)
	var nearest: float = INF
	for front: Vector3 in fronts:
		for at: Vector3 in tables:
			nearest = minf(nearest, Vector2(front.x - at.x, front.z - at.z).length())
	print("tables of room ", id, ": ", tables, " beside ", fixed, ", nearest to a front ", nearest, ", laid out in ", spent / 1000.0, " ms")
	check(spent >= 0 and spent <= RoomLadder.PIECE_WARN_USEC, "The rows of room %s are laid out within one piece of work: %.2f ms" % [id, spent / 1000.0])
	check(nearest >= foot + RoomSpots.KEEPER_RADIUS, "No table of room %s stands before the hearth or the counter, or where the keeper stands: %.2f" % [id, nearest])
	if INNS.has(id):
		check_eq(fixed.size(), FIXED.size(), "The hearth and the counter of room %s stand with its tables: %s" % [id, fixed])
	check(tables.size() >= 4 and tables.size() <= PropArrangement.MOST, "Tables fill room %s: %d" % [id, tables.size()])
	check_eq(in_way, 0, "No table of room %s stands in a way" % id)
	for part: int in [0, 2]:
		var rows: Dictionary[float, int] = {}
		for at: Vector3 in tables:
			var line: float = snappedf(at[part], 0.1)
			rows[line] = rows.get(line, 0) + 1
		check(rows.size() >= 2 and not rows.values().has(1), "The tables of room %s stand in rows over the floor: %s" % [id, rows])
	return true

func front_of(piece: Node3D) -> Vector3:
	var extent: AABB = piece.get_meta("extent", AABB())
	return RoomSpots.counter_spot({"at": piece.position, "front": piece.basis.z.normalized(), "reach": maxf(extent.end.z, 0.3) * piece.scale.z + 0.8})
