# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HUNTING_CABIN: String = "707"
const HAVENS_GROCERY: String = "1627"

var failed: bool = false
var dressed: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	made_up_checks()
	var loaded: Dictionary = open_baked_parts(MapSource.require())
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
	check_stretches(map.layout, pieces)
	check_house_windows(map, overlay)
	var rooms: Array[String] = candidates(map)
	if map.room_table.has(HUNTING_CABIN) and not HUNTING_CABIN in rooms:
		rooms.append(HUNTING_CABIN)
	check(rooms.size() > 0, "the map has inhabited rooms with a side onto the open")
	var windowed: int = 0
	var windows: int = 0
	var buildings := BuildingIndex.new()
	buildings.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	var owners := BuildingIndex.resolved(map, "owners")
	for room: String in owners:
		var planned := MapRoomView.new()
		planned.id = room
		check(RoomWindows.slots(planned, map).is_empty(), "No second set of window frames on " + room)
		planned.free()
	var modelled: int = 0
	for id: String in rooms:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		var slots: Array[Dictionary] = RoomWindows.slots(view, map)
		windowed += 1 if not slots.is_empty() else 0
		windows += slots.size()
		check_lit(map, overlay, id, slots)
		check_own_glazing(map, id, slots)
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
			check_inside(id, side, window_box(slot), pieces.room_spans(map.layout, key, id, side, pieces.wall_spans(wall)), pieces.wall_foot(wall, floor), pieces.wall_top(wall, floor))
		var under_model: Array[int] = sides_under_model(view)
		for slot: Dictionary in slots:
			check(not TypedRead.int_of(slot, "side") in under_model,
				"%s %s: a RoomWindows window on a kit wall a building model covers" % [id, Grid.SIDES[TypedRead.int_of(slot, "side")]])
		if not under_model.is_empty():
			modelled += 1
			check_model_windows(map, overlay, buildings, id)
		view.free()
	check_hidden_ways(map, overlay)
	check_glazing_ways(map, overlay)
	check_glazing_rooms(map, overlay)
	check_glazing_plans(map, overlay)
	check_mixed_side(map)
	check_sized_rooms(map, overlay)
	print("room_windows_smoke: %d of %d inhabited rooms with a side onto the open keep windows, %d windows; %d under a building model" % [windowed, rooms.size(), windows, modelled])
	print("room_windows_smoke: building models with their own windows: %s" % ", ".join(dressed))
	end_test(1 if failed else 0)

func check_sized_rooms(map: MapCatalogue, overlay: MapOverlay) -> void:
	var owners := BuildingIndex.resolved(map, "owners")
	var windowed: PackedStringArray = []
	var bare: PackedStringArray = []
	var owned: PackedStringArray = []
	var unit: float = Grid.SIZE * 0.5
	for id: String in map.room_table.ids():
		if MapLayout.unit_room(map.layout, id) or not RoomWindows.inhabited(map, id):
			continue
		var sides: Array = range(4).filter(func(side: int) -> bool:
			return RoomWindows.open_outside(map, id, side) and not PropWallArt.kit_glazed(map, id, side))
		if sides.is_empty():
			continue
		if owners.has(id) or HouseKitCrown.owns_room(id):
			owned.append(id)
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		var slots: Array[Dictionary] = RoomWindows.slots(view, map)
		var stretch: Vector2 = map.layout.dims_of(id) * map.layout.ground.relief_scale(id)
		var floor: float = SpaceRead.floor_in_frame(map.layout, id, map.layout.frame_of(id))
		var why: PackedStringArray = []
		for side: int in sides:
			var where := "%s %s" % [id, Grid.SIDES[side]]
			var run: float = stretch.y if side % 2 == 0 else stretch.x
			var deep: float = stretch.x if side % 2 == 0 else stretch.y
			var reach: float = RoomWindows.reach_along() / run
			var facts: Dictionary = RoomBuild.side(view, side)
			var on_side: Array = slots.filter(func(slot: Dictionary) -> bool: return TypedRead.int_of(slot, "side") == side)
			var takes: bool = false
			for along: float in RoomWindows.OFFSETS_TWO:
				var middle_y: float = DrawnGround.in_room(view, view.normals[side] * (unit - 0.8)) + RoomWindows.WINDOW_BASE_Y
				takes = takes or (reach < absf(along) and TypedRead.flag(facts, "drawn") \
					and TypedRead.num(facts, "foot", INF) <= middle_y - 1.0 and TypedRead.num(facts, "top", 0.0) >= middle_y + 1.0 \
					and RoomBuild.wall_run(facts, along - reach, along + reach) and not faces_a_room(map, id, side, along - reach, along + reach))
			why.append("%s %.2fx%.2f drawn=%s walled=%s model=%s top=%.2f windows=%d" % [Grid.SIDES[side], stretch.x, stretch.y,
				TypedRead.flag(facts, "drawn"), TypedRead.flag(facts, "walled"), TypedRead.flag(facts, "outside_model"), TypedRead.num(facts, "top", 0.0), on_side.size()])
			check(not takes or not on_side.is_empty(), "%s: a room %.2f by %.2f cells has a wall that takes a window and none stands there" % [where, stretch.x, stretch.y])
			for slot: Dictionary in on_side:
				var shape: Basis = slot.get("shape", Basis.IDENTITY)
				var shown: Basis = RectIndex.size_basis(map.layout, id) * shape * Basis(Vector3.UP, TypedRead.num(slot, "yaw"))
				check(shown.get_scale().is_equal_approx(Vector3.ONE), "%s: the window keeps its own size in a stretched room, got %s" % [where, shown.get_scale()])
				var box: Dictionary = window_box(slot, run, deep)
				check(not faces_a_room(map, id, side, box["from"], box["to"]), "%s: no window stands in a neighbour's wall" % where)
				var tangent: Vector3 = slot["tangent"]
				check(RoomBuild.wall_run(facts, box["from"], box["to"]), "%s: the window at %.2f lies on the wall's own stretches" % [where, (slot["at"] as Vector3).dot(tangent)])
				check(float(box["bottom"]) >= TypedRead.num(facts, "foot") - 0.01 and float(box["top"]) <= TypedRead.num(facts, "top") + 0.01,
					"%s: the window stands inside its wall's height" % where)
		(windowed if not slots.is_empty() else bare).append(id)
		print("room_windows_smoke: sized %s floor=%.2f %s" % [id, floor, "; ".join(why)])
		view.free()
	print("room_windows_smoke: sized rooms with a side onto the open: %d under a house model or kit (%s); %d with windows (%s); %d without (%s)"
		% [owned.size(), ", ".join(owned), windowed.size(), ", ".join(windowed), bare.size(), ", ".join(bare)])
	check(not windowed.is_empty(), "an inhabited room of another size than one cell gets windows")

func faces_a_room(map: MapCatalogue, id: String, side: int, from: float, to: float) -> bool:
	var span: Vector2 = RectIndex.side_span(map.layout.rect_of(id), side)
	var toward: float = 1.0 if side < 2 else -1.0
	var ends: Array[float] = [from, to]
	var at: Array = ends.map(func(local: float) -> float: return (span.x + span.y) * 0.5 + toward * local / Grid.SIZE * (span.y - span.x))
	var low: float = minf(at[0], at[1])
	var high: float = maxf(at[0], at[1])
	return map.layout.beside(id, side).any(func(other: Variant) -> bool:
		var other_id := str(other)
		if other_id == id or not map.room_table.has(other_id) or BakedRooms.look_sky(map, other_id) == BakedRooms.OPEN:
			return false
		var shared: Vector2 = RectIndex.overlap_along(map.layout.rect_of(id), map.layout.rect_of(other_id), side)
		return minf(high, shared.y) - maxf(low, shared.x) > 0.001)

func check_lit(map: MapCatalogue, overlay: MapOverlay, id: String, slots: Array[Dictionary]) -> void:
	if slots.is_empty():
		return
	var walls: Array[Dictionary] = RoomBuild.new(map, overlay).bake_sides(id)
	if range(walls.size()).any(func(side: int) -> bool: return RoomGlazing.in_house_wall(map, id, side, walls[side])):
		return
	check(not RoomGlazing.seen(map, overlay, id), "%s: a window drawn on the outer face alone lights nothing inside" % id)

func check_own_glazing(map: MapCatalogue, id: String, slots: Array[Dictionary]) -> void:
	for side: int in range(4):
		if not slots.any(func(slot: Dictionary) -> bool: return TypedRead.int_of(slot, "side") == side):
			continue
		check(not PropWallArt.piece_parts(map, id, side).any(func(part: Dictionary) -> bool: return str(part["kind"]) == "window"),
			"%s %s: a shuttered window over the kit wall's own window" % [id, Grid.SIDES[side]])

func check_house_windows(map: MapCatalogue, overlay: MapOverlay) -> void:
	check(map.room_table.has(HAVENS_GROCERY), "the map has the room %s with a kit wall's bay window" % HAVENS_GROCERY)
	if not map.room_table.has(HAVENS_GROCERY):
		return
	var walls: Array[Dictionary] = RoomBuild.new(map, overlay).bake_sides(HAVENS_GROCERY)
	var west: int = Grid.SIDES.find("west")
	check(RoomGlazing.in_house_wall(map, HAVENS_GROCERY, west, walls[west]),
		"%s: a kit wall's bay window from the house parts counts as its wall's window" % HAVENS_GROCERY)
	check_eq(windows_on(map, overlay, HAVENS_GROCERY, west), 0, "%s: its arched bay windows stand alone, no shutters over them" % HAVENS_GROCERY)

func check_hidden_ways(map: MapCatalogue, overlay: MapOverlay) -> void:
	var policy := DiscoveryPolicy.of(map)
	var owners := BuildingIndex.resolved(map, "owners")
	var sides: Array = []
	for id: String in map.room_table.ids():
		if owners.has(id) or HouseKitCrown.owns_room(id) or not MapLayout.unit_room(map.layout, id) or not RoomWindows.inhabited(map, id):
			continue
		for side: int in range(4):
			var faces := TypedRead.dict(WayRecords.side_row(map, id, Grid.SIDES[side]), "faces")
			var covered_here: bool = faces.values().any(func(face: Dictionary) -> bool:
				return str(face.get("room", "")) == id and str(face.get("dir", "")) == Grid.SIDES[side] and WayRecords.conceals(face))
			var onto_open: bool = map.layout.beside(id, side).any(func(other: Variant) -> bool:
				return str(other) != id and map.room_table.has(str(other)) and BakedRooms.look_sky(map, str(other)) == BakedRooms.OPEN)
			if covered_here and onto_open:
				sides.append([id, side])
	check(sides.size() > 0, "the map has covered hidden ways from an inhabited room onto the open")
	var unfound_windows: int = 0
	for entry: Array in sides:
		var id: String = entry[0]
		var side: int = entry[1]
		var where := "%s %s" % [id, Grid.SIDES[side]]
		policy.configure(map, {}, false)
		check(not RoomWindows.open_outside(map, id, side), where + ": Discovery off draws the door, so no window")
		policy.configure(map, {}, true)
		policy.visit(id)
		check(RoomWindows.open_outside(map, id, side), where + ": before the way is found its wall takes windows as any other")
		unfound_windows += windows_on(map, overlay, id, side)
		policy.learn(id, Grid.SIDES[side])
		check(not RoomWindows.open_outside(map, id, side), where + ": the found way's door has no window over it")
		check_eq(windows_on(map, overlay, id, side), 0, where + ": no window is left once the way is found")
	check_far_covered_ways(map, overlay)
	policy.configure(map, {}, false)
	check(unfound_windows > 0, "some of the unfound ways' walls hold a window")
	print("room_windows_smoke: %d covered hidden ways from inhabited rooms onto the open, %d windows on them before they are found" % [sides.size(), unfound_windows])

func check_far_covered_ways(map: MapCatalogue, overlay: MapOverlay) -> void:
	var policy := DiscoveryPolicy.of(map)
	var owners := BuildingIndex.resolved(map, "owners")
	policy.configure(map, {}, true)
	var sides: Array = []
	for id: String in map.room_table.ids():
		if owners.has(id) or HouseKitCrown.owns_room(id) or not MapLayout.unit_room(map.layout, id) or not RoomWindows.inhabited(map, id):
			continue
		for side: int in range(4):
			var row := WayRecords.side_row(map, id, Grid.SIDES[side])
			var faces := TypedRead.dict(row, "faces").values()
			if not faces.any(func(face: Dictionary) -> bool:
					return str(face.get("room", "")) == id and str(face.get("dir", "")) == Grid.SIDES[side] and DiscoveryPolicy.face_shows(face)):
				continue
			for face: Dictionary in faces:
				var other := str(face.get("room", ""))
				if other != id and DiscoveryPolicy.face_conceals(face) and map.room_table.has(other) and BakedRooms.look_sky(map, other) == BakedRooms.OPEN \
						and HouseDoor.in_whole_wall(map, row, other):
					sides.append([id, side, other])
	check(sides.size() > 0, "the map has ways covered only on the side under the open sky")
	var held: int = 0
	for entry: Array in sides:
		var id: String = entry[0]
		var side: int = entry[1]
		var where := "%s %s" % [id, Grid.SIDES[side]]
		policy.configure(map, {}, true)
		var unsighted := windows_on(map, overlay, id, side)
		policy.visit(id)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		var slots: Array = RoomWindows.slots(view, map).filter(func(slot: Dictionary) -> bool: return TypedRead.int_of(slot, "side") == side)
		view.free()
		check_eq(slots.size(), unsighted, where + ": the covered side keeps its windows once the way is seen from here")
		check(slots.all(func(slot: Dictionary) -> bool: return (slot["blind"] as PackedStringArray).has(entry[2]) and not (slot["blind"] as PackedStringArray).has(id)),
			where + ": those windows show from the covered side and not from the door's")
		held += slots.size()
		policy.learn(id, Grid.SIDES[side])
		check_eq(windows_on(map, overlay, id, side), 0, where + ": no window is left once the way is found")
	check(held > 0, "some of those walls hold a window")
	print("room_windows_smoke: %d ways covered only on the side under the open sky, %d windows kept on that side" % [sides.size(), held])

func check_glazing_ways(map: MapCatalogue, overlay: MapOverlay) -> void:
	var policy := DiscoveryPolicy.of(map)
	var lit: int = 0
	var rooms: int = 0
	for id: String in map.room_table.ids():
		if BakedRooms.look_sky(map, id) != BakedRooms.ROOFED:
			continue
		var covered: Array[String] = []
		for direction: String in ["north", "east", "south", "west"]:
			var faces := TypedRead.dict(WayRecords.side_row(map, id, direction), "faces").values()
			if faces.any(func(face: Dictionary) -> bool: return WayRecords.conceals(face)):
				covered.append(direction)
		if covered.is_empty():
			continue
		rooms += 1
		policy.configure(map, {}, true)
		policy.visit(id)
		var unfound: bool = RoomGlazing.seen(map, overlay, id)
		for direction: String in covered:
			policy.learn(id, direction)
		check_eq(RoomGlazing.seen(map, overlay, id), unfound, "%s: finding a way changes nothing about its window" % id)
		lit += 1 if unfound else 0
	policy.configure(map, {}, false)
	check(lit > 0, "some roofed rooms with a hidden way are seen to have a window")
	print("room_windows_smoke: %d roofed rooms with a hidden way, %d of them with a window" % [rooms, lit])

func check_glazing_rooms(map: MapCatalogue, overlay: MapOverlay) -> void:
	var build := RoomBuild.new(map, overlay)
	var inward: int = 0
	var only_inward: int = 0
	for id: String in map.room_table.ids():
		if BakedRooms.look_sky(map, id) != BakedRooms.ROOFED:
			continue
		var walls: Array[Dictionary] = build.bake_sides(id)
		var glazed: Array = range(walls.size()).filter(func(side: int) -> bool: return RoomGlazing.in_house_wall(map, id, side, walls[side]))
		var into: Array = glazed.filter(func(side: int) -> bool: return map.layout.beside(id, side).any(func(other: Variant) -> bool:
			return str(other) != id and map.room_table.has(str(other)) and BakedRooms.look_sky(map, str(other)) == BakedRooms.ROOFED))
		inward += into.size()
		if not glazed.is_empty() and glazed.size() == into.size():
			only_inward += 1
			check(not RoomGlazing.seen(map, overlay, id), "%s: a window into another room is no window onto the open" % id)
	check(only_inward > 0, "some rooms' only windows look into another room")
	print("room_windows_smoke: %d glazed sides into another room, %d rooms with no other" % [inward, only_inward])

func check_glazing_plans(map: MapCatalogue, overlay: MapOverlay) -> void:
	var build := RoomBuild.new(map, overlay)
	var finishes: Dictionary = BuildingIndex.resolved(map, "finishes")
	var sides: Dictionary = {"blank": 0, "inner": 0, "lit": 0}
	for id: String in finishes:
		if not map.room_table.has(id):
			continue
		var walls: Array[Dictionary] = build.bake_sides(id)
		for side: int in range(walls.size()):
			if not PropWallArt.plan_draws(map, id, walls[side]):
				continue
			var glass: bool = not TypedRead.arr(TypedRead.dict(TypedRead.dict(finishes, id), "windows"), side).is_empty()
			var kind: String = "blank" if not glass else ("lit" if PropWallArt.outer_side(map, id, side) else "inner")
			sides[kind] = TypedRead.int_of(sides, kind) + 1
			check_eq(RoomGlazing.in_house_wall(map, id, side, walls[side]), kind == "lit",
				"%s %s: a building plan's %s wall" % [id, Grid.SIDES[side], kind])
	check(TypedRead.int_of(sides, "blank") > 0 and TypedRead.int_of(sides, "lit") > 0, "building plans have glazed and blank walls")
	print("room_windows_smoke: building plan walls: %s" % sides)

func check_mixed_side(map: MapCatalogue) -> void:
	const ROOM: String = "117643"
	var finishes: Dictionary = BuildingIndex.resolved(map, "finishes")
	var side: int = Grid.SIDES.find("north")
	var shared: Array = Array(PropWallArt.pieces_of(map).keys_along(BakedEdges.of(map), map.layout, ROOM, side)).map(func(key: String) -> bool:
		return Array(SidePieces.rooms_of(key)).any(func(other: String) -> bool: return other != ROOM and finishes.has(other)))
	check(shared.has(true) and shared.has(false), "117643 north: one stretch is open and one is shared, got %s" % [shared])
	check(PropWallArt.outer_side(map, ROOM, side), "117643 north: a side with an open stretch is outer")

func windows_on(map: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> int:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	var found: int = RoomWindows.slots(view, map).filter(func(slot: Dictionary) -> bool: return TypedRead.int_of(slot, "side") == side).size()
	view.free()
	return found

func check_stretches(layout: MapLayout, pieces: SidePieces) -> void:
	for key: String in pieces.edge_index:
		var spans := pieces.wall_spans(pieces.wall_layout(key))
		if spans.is_empty() or SidePieces.is_ring(key):
			continue
		var id := str(SidePieces.sides_of(key)[0][0])
		if not layout.room_table.has(id) or layout.frame_of(id) == MapLayout.WORLD:
			continue
		var stretch := pieces.stretch_of(layout, key, id)
		var metres := (stretch.y - stretch.x) * Grid.SIZE
		var laid := float(spans[-1]["to"]) - float(spans[0]["from"])
		var scales: Array = SidePieces.sides_of(key).map(func(face: Array) -> float: return layout.scale_of(str(face[0])) if layout.room_table.has(str(face[0])) else 1.0)
		check(absf(laid * float(scales.min()) - metres) < 0.01, "%s: the baked spans fill the stretch the two rooms share" % key)

func sides_under_model(view: MapRoomView) -> Array[int]:
	var found: Array[int] = []
	for side: int in range(4):
		if TypedRead.flag(RoomBuild.side(view, side), "outside_model"):
			found.append(side)
	return found

func check_model_windows(map: MapCatalogue, overlay: MapOverlay, buildings: BuildingIndex, id: String) -> void:
	var key: String = buildings.key_of(id)
	if key.is_empty():
		return
	var level: int = map.layout.cell_of(id).z
	var cluster: Dictionary = BuildingIndex.on_level(buildings.building(key), level, level, map.layout)
	if cluster.is_empty():
		return
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.map_overlay = overlay
	root.add_child(roof)
	roof.build(cluster, {"tint": Color.WHITE, "saturation": 1.0, "roof": Color.WHITE, "gable": Color.WHITE})
	if roof.has_meta("turf_model") and not ModelWindows.specs_for(roof.named_model).is_empty():
		dressed.append("%s %s" % [id, roof.named_model.get_file()])
		check(roof.window_panes != null, "%s: the building model %s over it carries its own windows (ModelWindows)" % [id, roof.named_model.get_file()])
	roof.free()

func candidates(map: MapCatalogue) -> Array[String]:
	var found: Array[String] = []
	for id: String in map.room_table.ids():
		if not MapLayout.unit_room(map.layout, id) or not RoomWindows.inhabited(map, id):
			continue
		for side: int in range(4):
			if RoomWindows.open_outside(map, id, side):
				found.append(id)
				break
	return found

func window_box(slot: Dictionary, run: float = 1.0, deep: float = 1.0) -> Dictionary:
	var at: Vector3 = slot["at"]
	var normal: Vector3 = slot["normal"]
	var tangent: Vector3 = slot["tangent"]
	var along: float = at.dot(tangent)
	var out: float = at.dot(normal)
	var half_w: float = RoomWindows.WINDOW_WIDTH * 0.5 + RoomWindows.WINDOW_WIDTH * 0.4 + RoomWindows.SHUTTER_GAP
	half_w /= run
	var half_h: float = RoomWindows.WINDOW_HEIGHT * 0.5 + 0.15
	return {"from": along - half_w, "to": along + half_w, "bottom": at.y - half_h, "top": at.y + half_h,
		"inner": out - RoomWindows.FRAME_DEPTH * 0.5 / deep, "outer": out + RoomWindows.FRAME_DEPTH * 0.5 / deep}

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
