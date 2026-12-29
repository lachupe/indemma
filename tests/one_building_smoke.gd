# tier: fast
extends "res://tests/test_support.gd"

const SPACE: StringName = &"space:one-building"
const MINIATURE: StringName = &"space:small-house"
const FIXTURE: String = "res://tests/fixtures/parity/meet_neighbours.json"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_drawn_scale()
	_rooms_meet()
	_joined_only_by_hand()
	end_test(0)

func layout_of(rooms: Dictionary) -> MapLayout:
	var catalogue := MapCatalogue.new()
	for id: String in rooms:
		var row: Dictionary = rooms[id]
		var cell: Vector3i = row["cell"]
		catalogue.room_table.add(room_record(id, {"name": id, "fields": {"terrain": [str(row.get("terrain", "INDOORS"))]},
			"map_position_enu": [cell.x, cell.y, cell.z], "exits": {}}))
	var layout := MapLayout.new(catalogue)
	for id: String in rooms:
		var row: Dictionary = rooms[id]
		layout.places.local[id] = row["cell"]
		if row.has("size"):
			layout.rects.sizes[id] = row["size"]
		if row.has("centre"):
			layout.rects.centres[id] = row["centre"]
	return layout

func _joined_only_by_hand() -> void:
	var catalogue := MapCatalogue.new()
	var cells: Dictionary = {"cage": Vector3i(0, 0, 0), "hut": Vector3i(0, -1, 0), "quarters": Vector3i(2, -1, 0), "store": Vector3i(2, 0, 0)}
	for id: String in cells:
		var cell: Vector3i = cells[id]
		catalogue.room_table.add(room_record(id, {"name": id, "fields": {"terrain": ["INDOORS"]}, "map_position_enu": [cell.x, cell.y, cell.z], "exits": {}}))
	catalogue.room_table.set_exit("quarters", "north", {"flags": [ExitRule.EXIT], "outgoing": ["store"]})
	catalogue.room_table.set_exit("store", "south", {"flags": [ExitRule.EXIT], "outgoing": ["quarters"]})
	var layout := MapLayout.new(catalogue)
	catalogue.layout = layout
	for id: String in cells:
		layout.places.local[id] = cells[id]
		layout.frames.frame_of[id] = SPACE
	var space_cells: Dictionary = {}
	for id: String in cells:
		space_cells[cells[id]] = [id]
	layout.frames.cells[SPACE] = space_cells
	layout.frames.spaces[SPACE] = {"id": SPACE, "display": "portal", "entry": {}}
	var index := MapBuildings.new()
	index.catalogue = catalogue
	layout.frames.spaces[SPACE] = {"id": SPACE, "display": "portal", "entry": {"one_roof": true}}
	var touching: Array[String] = index.joined("cage")
	layout.frames.spaces[SPACE] = {"id": SPACE, "display": "portal", "entry": {"one_roof": [["cage", "hut"]]}}
	var grouped: Array[String] = index.joined("cage")
	var outside: Array[String] = index.joined("quarters")
	layout.frames.spaces[SPACE] = {"id": SPACE, "display": "portal", "entry": {}}
	check("hut" in grouped and not "store" in outside,
		"a hand's one_roof list joins the rooms of one group only (FEAT.896): %s, %s" % [grouped, outside])
	check(not "hut" in index.joined("cage") and not "cage" in index.joined("hut"),
		"two roofed rooms that only touch inside an instance are two buildings (MAPEDIT.1471: %s)" % [index.joined("cage")])
	check(not "store" in index.joined("quarters"),
		"a way between two huts of an instance is a door between buildings, not one building: %s" % [index.joined("quarters")])
	check("hut" in touching, "a hand's one_roof on the instance keeps its touching rooms one building (MAPEDIT.1427): %s" % [touching])

func _drawn_scale() -> void:
	var layout: MapLayout = layout_of({"1": {"cell": Vector3i(0, 0, 0), "size": Vector2(0.5, 1.0)},
		"2": {"cell": Vector3i(4, 0, 0), "size": Vector2(0.5, 1.0)}, "3": {"cell": Vector3i(8, 0, 0), "size": Vector2(0.5, 1.0)}})
	layout.frames.spaces[SPACE] = {"id": SPACE, "display": "portal"}
	layout.frames.spaces[MINIATURE] = {"id": MINIATURE, "display": "miniature", "front": {"room": "9", "dir": "north"}}
	layout.frames.frame_of["1"] = SPACE
	layout.frames.frame_of["3"] = MINIATURE
	check(is_equal_approx(layout.scale_of("1"), 1.0),
		"a room inside an instance drawn narrower than its cell keeps the instance's height: %.3f" % layout.scale_of("1"))
	check(layout.scale_of("2") < 1.0 - MapLayout.RECT_EPSILON,
		"a world room drawn smaller than its cell is a smaller house: %.3f" % layout.scale_of("2"))
	layout.rects.scales["1"] = 0.6
	check(is_equal_approx(layout.scale_of("1"), 0.6), "a hand's scale is kept inside an instance")

func _rooms_meet() -> void:
	var cases: Array = (JsonFile.read(FIXTURE) as Dictionary).get("cases", [])
	check(not cases.is_empty(), "the meet_neighbours fixture has cases")
	for case: Dictionary in cases:
		var rows: Dictionary = {}
		for id: String in case["rooms"]:
			var row: Dictionary = {}
			var spec: Dictionary = case["rooms"][id]
			var cell: Array = spec["cell"]
			row["cell"] = Vector3i(int(cell[0]), int(cell[1]), int(cell[2]))
			if spec.has("size"):
				row["size"] = Vector2(float(spec["size"][0]), float(spec["size"][1]))
			if spec.has("centre"):
				row["centre"] = Vector2(float(spec["centre"][0]), float(spec["centre"][1]))
			if spec.has("terrain"):
				row["terrain"] = str(spec["terrain"])
			rows[id] = row
		var layout: MapLayout = layout_of(rows)
		var held: Dictionary[String, bool] = {}
		for id: String in case.get("held", []):
			held[id] = true
		var before: Dictionary[String, Rect2] = {}
		for id: String in layout.room_table.ids():
			before[id] = layout.rect_of(id)
		RoomPositions.meet_neighbours(layout, layout.room_table.ids(), held)
		var label: String = str(case["name"])
		for id: String in case.get("unchanged", []):
			check(layout.rect_of(id).is_equal_approx(before[id]), "%s: %s keeps its rectangle" % [label, id])
		var sizes: Dictionary = case.get("sizes", {})
		for id: String in sizes:
			check(is_equal_approx(layout.rect_of(id).size.x, float(sizes[id][0])) and is_equal_approx(layout.rect_of(id).size.y, float(sizes[id][1])),
				"%s: %s keeps its size %s" % [label, id, layout.rect_of(id).size])
		var edges: Dictionary = case.get("edges", {})
		for id: String in edges:
			var edge: Dictionary = edges[id]
			if edge.has("end_x"):
				check(is_equal_approx(layout.rect_of(id).end.x, float(edge["end_x"])), "%s: %s ends at x %s" % [label, id, layout.rect_of(id).end.x])
			if edge.has("position_x"):
				check(is_equal_approx(layout.rect_of(id).position.x, float(edge["position_x"])), "%s: %s starts at x %s" % [label, id, layout.rect_of(id).position.x])
		if not bool(case.get("meets", false)):
			continue
		for id: String in layout.room_table.ids():
			check(layout.cell_of(id) == RectIndex.centre_cell(layout.rect_of(id).get_center(), layout.storey_of(id)),
				"%s: %s stays on its cell" % [label, id])
			check(layout.rect_of(id).encloses(before[id]), "%s: %s only grows: %s from %s" % [label, id, layout.rect_of(id), before[id]])
		for id: String in layout.room_table.ids():
			for side: int in RoomPositions.MEET_SIDES:
				for other: String in layout.room_table.ids():
					if layout.cell_of(other) != layout.cell_of(id) + Grid.OFFSETS[side]:
						continue
					var axis: int = 0 if side == 2 else 1
					check(is_equal_approx(layout.rect_of(id).end[axis], layout.rect_of(other).position[axis]),
						"%s: neighbouring cells meet, no gap: %s %s, %s %s" % [label, id, layout.rect_of(id), other, layout.rect_of(other)])
