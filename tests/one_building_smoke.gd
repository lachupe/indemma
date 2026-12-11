# tier: fast
extends "res://tests/test_support.gd"

const SPACE: StringName = &"space:one-building"
const MINIATURE: StringName = &"space:small-house"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_drawn_scale()
	_rooms_meet()
	_open_rooms_keep_their_gap()
	_blocked_gap_stays()
	end_test(0)

func layout_of(rooms: Dictionary) -> MapLayout:
	var catalogue := MapCatalogue.new()
	for id: String in rooms:
		var row: Dictionary = rooms[id]
		var cell: Vector3i = row["cell"]
		catalogue.rooms[id] = {"name": id, "fields": {"terrain": [str(row.get("terrain", "INDOORS"))]},
			"map_position_enu": [cell.x, cell.y, cell.z], "exits": {}}
	var layout := MapLayout.new(catalogue)
	for id: String in rooms:
		var row: Dictionary = rooms[id]
		layout.places.local[id] = row["cell"]
		if row.has("size"):
			layout.rects.sizes[id] = row["size"]
		if row.has("centre"):
			layout.rects.centres[id] = row["centre"]
	return layout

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
	var layout: MapLayout = layout_of({
		"hall": {"cell": Vector3i(0, 0, 0), "size": Vector2(0.5, 1.0)},
		"east": {"cell": Vector3i(1, 0, 0)},
		"west": {"cell": Vector3i(-1, 0, 0)},
		"south": {"cell": Vector3i(0, -1, 0), "size": Vector2(0.75, 0.75)},
		"above": {"cell": Vector3i(1, 0, 1)}})
	var before: Dictionary[String, Rect2] = {}
	for id: String in layout.rooms:
		before[id] = layout.rect_of(id)
	RoomPositions.meet_neighbours(layout, layout.rooms.keys())
	for id: String in layout.rooms:
		check(layout.cell_of(id) == RectIndex.centre_cell(layout.rect_of(id).get_center(), layout.storey_of(id)),
			"%s stays on its cell" % id)
		check(layout.rect_of(id).encloses(before[id]), "%s only grows: %s from %s" % [id, layout.rect_of(id), before[id]])
	for id: String in layout.rooms:
		for side: int in RoomPositions.MEET_SIDES:
			for other: String in layout.rooms:
				if layout.cell_of(other) != layout.cell_of(id) + Grid.OFFSETS[side]:
					continue
				var axis: int = 0 if side == 2 else 1
				check(is_equal_approx(layout.rect_of(id).end[axis], layout.rect_of(other).position[axis]),
					"rooms of one building on neighbouring cells meet, no gap: %s %s, %s %s" % [id, layout.rect_of(id), other, layout.rect_of(other)])
	check(is_equal_approx(layout.rect_of("hall").size.x, 0.5), "the narrowed hall keeps its half cell; the room east came to it")
	check(layout.rect_of("above").is_equal_approx(before["above"]), "a room on another storey keeps its rectangle")
	var both: MapLayout = layout_of({"a": {"cell": Vector3i(0, 0, 0), "size": Vector2(0.5, 1.0)},
		"b": {"cell": Vector3i(1, 0, 0), "size": Vector2(0.5, 1.0)}})
	RoomPositions.meet_neighbours(both, both.rooms.keys())
	check(is_equal_approx(both.rect_of("a").end.x, 0.5) and is_equal_approx(both.rect_of("b").position.x, 0.5),
		"two narrowed rooms side by side meet on the line between their cells: %s %s" % [both.rect_of("a"), both.rect_of("b")])

func _open_rooms_keep_their_gap() -> void:
	var layout: MapLayout = layout_of({
		"yard": {"cell": Vector3i(0, 0, 0), "size": Vector2(0.5, 1.0), "terrain": "ROAD"},
		"house": {"cell": Vector3i(1, 0, 0)}})
	var before: Rect2 = layout.rect_of("house")
	RoomPositions.meet_neighbours(layout, layout.rooms.keys())
	check(layout.rect_of("house").is_equal_approx(before), "a room under the open sky is no room of a building: its neighbour keeps its rectangle")

func _blocked_gap_stays() -> void:
	var layout: MapLayout = layout_of({
		"hall": {"cell": Vector3i(0, 0, 0), "size": Vector2(0.5, 1.0)},
		"east": {"cell": Vector3i(1, 0, 0)},
		"niche": {"cell": Vector3i(0, 0, 0), "size": Vector2(0.2, 0.2), "centre": Vector2(0.4, 0.0)}})
	var before: Rect2 = layout.rect_of("east")
	RoomPositions.meet_neighbours(layout, layout.rooms.keys())
	check(layout.rect_of("east").is_equal_approx(before), "a room never grows over a third room standing in the gap")
