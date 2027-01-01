# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const FILLS: String = "(?i)\\bfill(?:s|ing) the (?:room|hall)\\b"
const MANY: String = "(?i)\\btables\\b"
const FOOT: float = 1.3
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
	var many: RegEx = RegEx.create_from_string(MANY)
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var looked: Array[String] = []
	for id: String in laid.catalogue.room_table.ids():
		var told: Array[Dictionary] = laid.overlay.room_items(laid.catalogue, id, false).filter(func(item: Dictionary) -> bool:
			return PropNames.kind_of(TypedRead.text(item, "prop")) == "table" and fills.search(TypedRead.text(item, "where")) != null)
		if told.is_empty() or many.search(TypedRead.text(RoomWords.room_texts(laid.catalogue, id), "description")) == null:
			continue
		looked.append(id)
		look_at(laid, id, index)
	print("rooms filled with tables: ", looked)
	check(not looked.is_empty(), "The map has rooms whose tables are said to fill them")
	for inn: String in INNS:
		check(looked.has(inn), "The inn %s is one of them" % inn)
	end_test()

func look_at(laid: BakedMapLoad.Loaded, id: String, index: BuildingIndex) -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(laid.catalogue, laid.overlay, id, index)
	if not view.has_node("Props"):
		MapProps.build(view, laid.catalogue, laid.overlay)
	var dims: Vector2 = laid.catalogue.layout.dims_of(id)
	var foot: float = FOOT / maxf(1.0, minf(dims.x, dims.y))
	var area: ActiveArea = RoomArea.dressing_of(view)
	var tables: Array[Vector3] = []
	var in_way: int = 0
	var fixed: Dictionary[String, int] = {}
	for piece: Node in view.get_node("Props").get_children() if view.has_node("Props") else []:
		var kind: String = str(piece.get_meta("kind", ""))
		if FIXED.has(kind):
			fixed[kind] = fixed.get(kind, 0) + 1
		if kind != "table":
			continue
		var at: Vector3 = (piece as Node3D).position
		tables.append(at)
		in_way += int(area.on_way(at, foot) or PropSlots.in_stairwell(view, at, foot))
	view.free()
	print("tables of room ", id, ": ", tables, " beside ", fixed)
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
