# tier: map timeout=900
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const HUNTING_CABIN: String = "707"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	made_up_checks()
	var loaded: Dictionary = MapReportTool.load_map(MapSource.require(), MapSource.stack([MapSource.OVERLAY]))
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var ways: BakedEdges = BakedEdges.of(map)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null:
		skip("the checkout has no side_pieces.bin")
		return
	var rooms: Array[String] = candidates(map)
	if map.rooms.has(HUNTING_CABIN) and not HUNTING_CABIN in rooms:
		rooms.append(HUNTING_CABIN)
	check(rooms.size() > 0, "the map has inhabited rooms with a side onto the open")
	var windowed: int = 0
	var windows: int = 0
	for id: String in rooms:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		var slots: Array[Dictionary] = RoomWindows.slots(view, map)
		windowed += 1 if not slots.is_empty() else 0
		windows += slots.size()
		var floor: float = SpaceRead.floor_in_frame(map.layout, id, map.layout.frame_of(id))
		for slot: Dictionary in slots:
			var side: int = TypedRead.int_of(slot, "side")
			var key: String = pieces.key_of(ways, id, side)
			var wall: Array = pieces.wall_layout(key)
			check(not wall.is_empty(), "%s %s: a window stands where the bake draws no wall" % [id, Grid.SIDES[side]])
			if wall.is_empty():
				continue
			check((pieces.inside_only.get(key, []) as Array).is_empty(),
				"%s %s: a window on a kit wall a model's outside covers" % [id, Grid.SIDES[side]])
			check_inside(id, side, window_box(slot), pieces.wall_spans(wall), pieces.wall_foot(wall, floor), pieces.wall_top(wall, floor))
		view.free()
	print("room_windows_smoke: %d of %d inhabited rooms with a side onto the open keep windows, %d windows" % [windowed, rooms.size(), windows])
	end_test(1 if failed else 0)

func candidates(map: MapCatalogue) -> Array[String]:
	var found: Array[String] = []
	for id: String in map.rooms:
		if not MapLayout.unit_room(map.layout, id) or not RoomWindows.inhabited(map, id):
			continue
		for side: int in range(4):
			if RoomWindows.open_outside(map, id, side):
				found.append(id)
				break
	return found

func window_box(slot: Dictionary) -> Dictionary:
	var at: Vector3 = slot["at"]
	var normal: Vector3 = slot["normal"]
	var tangent: Vector3 = slot["tangent"]
	var along: float = at.dot(tangent)
	var out: float = at.dot(normal)
	var half_w: float = RoomWindows.WINDOW_WIDTH * 0.5 + RoomWindows.WINDOW_WIDTH * 0.4 + RoomWindows.SHUTTER_GAP
	var half_h: float = RoomWindows.WINDOW_HEIGHT * 0.5 + 0.15
	return {"from": along - half_w, "to": along + half_w, "bottom": at.y - half_h, "top": at.y + half_h,
		"inner": out - RoomWindows.FRAME_DEPTH * 0.5, "outer": out + RoomWindows.FRAME_DEPTH * 0.5}

func check_inside(id: String, side: int, box: Dictionary, spans: Array, foot: float, top: float) -> void:
	var where: String = "%s %s" % [id, Grid.SIDES[side]]
	check(float(box["bottom"]) >= foot - 0.01 and float(box["top"]) <= top + 0.01,
		"%s: the window (%.2f..%.2f) stands inside its wall's height (%.2f..%.2f)" % [where, box["bottom"], box["top"], foot, top])
	var half: float = Grid.SIZE * 0.5
	var inner: float = half
	for span: Dictionary in spans:
		inner = minf(inner, TypedRead.num(span, "face", half))
	check(float(box["inner"]) >= inner - 0.01 and float(box["outer"]) <= 2.0 * half - inner + 0.01,
		"%s: the window's depth (%.2f..%.2f) lies in its wall's thickness (%.2f..%.2f)" % [where, box["inner"], box["outer"], inner, 2.0 * half - inner])
	var covered: float = 0.0
	for span: Dictionary in spans:
		if TypedRead.text(span, "kind") == "wall":
			covered += maxf(0.0, minf(TypedRead.num(span, "to"), float(box["to"])) - maxf(TypedRead.num(span, "from"), float(box["from"])))
	check(covered >= float(box["to"]) - float(box["from"]) - 0.01,
		"%s: the window (%.2f..%.2f along) lies on the wall's own stretches, no gate or gap" % [where, box["from"], box["to"]])

func made_up_checks() -> void:
	var kit_wall: Array = []
	for i: int in range(4):
		kit_wall.append({"kind": "wall", "from": -8.0 + i * 4.0, "to": -4.0 + i * 4.0, "face": 7.5, "top": 4.15})
	var walled := {"drawn": true, "walled": true, "foot": 0.0, "top": 4.15, "stretches": kit_wall, "outside_model": false}
	check(RoomWindows.wall_holds(walled, 3.6, 2.05), "a kit wall a storey high holds a window over its floor")
	check(RoomWindows.wall_holds(walled, -3.6, 2.05), "the wall holds the window across its segments' joint")
	var natural: Dictionary = walled.duplicate()
	natural["walled"] = false
	natural["stretches"] = []
	check(not RoomWindows.wall_holds(natural, 3.6, 2.05), "a side the bake lays as the land's course holds no window")
	var undrawn: Dictionary = walled.duplicate()
	undrawn["drawn"] = false
	check(not RoomWindows.wall_holds(undrawn, 3.6, 2.05), "a side the bake does not draw holds no window")
	var low: Dictionary = walled.duplicate()
	low["top"] = 1.6
	check(not RoomWindows.wall_holds(low, 3.6, 2.05), "a wall lower than the window holds none")
	check(not RoomWindows.wall_holds(walled, 3.6, -1.0), "a window below the wall's foot on lower ground is not held")
	check(not RoomWindows.wall_holds(walled, 3.6, 4.0), "a window over the wall's top is not held")
	var modelled: Dictionary = walled.duplicate()
	modelled["outside_model"] = true
	check(not RoomWindows.wall_holds(modelled, 3.6, 2.05), "a kit wall whose outside is a model's holds no window of its own")
	var gated: Dictionary = walled.duplicate()
	gated["stretches"] = [{"kind": "wall", "from": -8.0, "to": -2.0, "face": 7.5}, {"kind": "gate", "from": -2.0, "to": 2.0, "face": 7.5},
		{"kind": "wall", "from": 2.0, "to": 8.0, "face": 7.5}]
	check(RoomWindows.wall_holds(gated, 3.6, 2.05), "a window beside a way through stands on the wall beside it")
	check(not RoomWindows.wall_holds(gated, 0.0, 2.05), "a window never stands over a way through")
	check(is_equal_approx(RoomWindows.outer_face(walled), 8.5), "the window stands at the wall's outer face")
