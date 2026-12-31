# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const PER: int = 8
const RISE: float = 2.2
const FLOOR: float = 5.0
const HIGH: String = "t-high"
const LOW: String = "t-low"

class CliffLand extends FrameLandFile:
	var centre := Vector2.ZERO

	func bed_at(_frame: StringName, middle: Vector2) -> float:
		if middle.y < centre.y:
			return 6.0
		return 3.0 if middle.y > centre.y else 0.0

class MoorLand extends FrameLandFile:
	var centre := Vector2.ZERO
	var bed := 0.0

	func bed_at(_frame: StringName, middle: Vector2) -> float:
		return Grid.LEVEL_HEIGHT if middle.x < centre.x - 0.85 else bed

class HillRoom extends Node3D:
	var id: String = HIGH
	var ground_facts := RoomGroundFacts.new()
	var _catalogue: MapCatalogue = null

	func _init(map: MapCatalogue) -> void:
		_catalogue = map

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_statement()
	check_land_beside_the_lane()
	check_land_between_two_floors()
	var map := made_up_map()
	check_cross_storey_floors(made_up_map())
	check_raised_bank(made_up_map())
	check_shelf(made_up_map())
	check_moor_paths(made_up_map())
	check_shown_storey(map)
	check_walked_floor(map)
	check_drawn_floor(map)
	check_rooms_beside(map)
	check_doorways(map)
	check_descent()
	check_seen_together()
	print("town hillside smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func statement(more: Dictionary = {}) -> Dictionary:
	return {"storey": 0, "area": [0.0, 0.0, 2.0, 4.0], "lines": [{"x": 0.0, "points": [[0.0, 0.0], [4.0, 9.2]]}], "rooms": ["mume:1"],
		"ramps": {"mume:2": [[0.0, 4.6], [1.0, 9.2]]}, "over": ["mume:3"], "evidence": "made up"}.merged(more, true)

func check_statement() -> void:
	check(OverlaySchema.valid_hillside(statement()), "a whole statement is read")
	check(OverlaySchema.valid_hillside(statement({"groves": [[0, 1, 2, 1, "pine"]]})), "pine grove on a hillside")
	check(OverlaySchema.valid_hillside(statement({"groves": [[0, 1, 2, 1, "beech"]]})) and InstanceSurround.GROVE_MODELS.has("beech"), "Beech groves have a hillside model")
	var turning: Array = [{"x": 0.0, "points": [[0.0, 4.6], [1.0, 9.2]]}, {"x": 1.0, "points": [[0.0, 4.6], [1.0, 4.6]]}]
	check(OverlaySchema.valid_hillside(statement({"ramps": {"mume:2": turning}})), "a floor that turns is read")
	for lines: Array in [turning.slice(0, 1), [turning[1], turning[0]]]:
		check(not OverlaySchema.valid_hillside(statement({"ramps": {"mume:2": lines}})), "refused: %s" % [lines])
	var wrong: Array[Dictionary] = [{"groves": [[0, 1, 0, 1, "pine"]]}, {"groves": [[0, 1, 1, 1, "unknown"]]},
		{"storey": 0.5}, {"evidence": " "}, {"area": [0.0, 0.0, 0.0, 1.0]}, {"lines": []}, {"rooms": []}, {"over": ["mume:1"]},
		{"slope": 1.0}, {"lines": [{"x": 0.0, "points": [[1.0, 0.0], [0.0, 1.0]]}]}, {"ramps": {"mume:2": [[0.0, 1.0]]}},
		{"lines": [{"x": 1.0, "points": [[0.0, 0.0], [1.0, 1.0]]}, {"x": 0.0, "points": [[0.0, 0.0], [1.0, 1.0]]}]}]
	for more: Dictionary in wrong:
		check(not OverlaySchema.valid_hillside(statement(more)), "refused: %s" % [more])

func slope_edge(rise: float) -> PackedFloat32Array:
	var edge := PackedFloat32Array([0.0, 0.0, FLOOR])
	for row: int in range(ReliefMaths.GRID_COUNT):
		for _column: int in range(ReliefMaths.GRID_COUNT):
			edge.append(-float(row - ReliefMaths.GRID_REACH) / 8.0 * rise)
	return edge

func flat_relief() -> PackedFloat32Array:
	var relief := PackedFloat32Array()
	relief.resize(12)
	return relief

func check_land_beside_the_lane() -> void:
	var frame := {"wide": 3, "deep": 3, "west": -1, "north": 1}
	var side: int = 3 * PER
	var rect := Rect2(-4.0, -8.0, 8.0, 16.0)
	var spacing: float = Grid.SIZE / PER
	var heights := PackedFloat32Array()
	var kinds := PackedByteArray()
	for row: int in range(side):
		for column: int in range(side):
			var at := Vector2(column + 0.5, row + 0.5) * spacing - Vector2.ONE * 24.0
			heights.append(FLOOR - at.y / 8.0 * RISE)
			kinds.append(FrameLand.ROOM if rect.has_point(at) else FrameLand.OPEN)
	var waters := PackedByteArray()
	waters.resize(side * side)
	var corners := PackedFloat32Array()
	corners.resize((side + 1) * (side + 1))
	corners.fill(NAN)
	var plot := {"rect": rect, "floor": FLOOR, "drawn_relief": [flat_relief(), slope_edge(RISE)]}
	FrameLand.under_floors(heights, frame, PER, Vector3i.ZERO, [plot], kinds)
	FrameLand.join_slope(corners, heights, kinds, waters, plot, frame, PER, Vector3i.ZERO)
	var offset: float = SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	for row: int in range(PER, 2 * PER):
		var far: float = row * spacing + spacing - 24.0
		check(heights[row * side + side / 2] <= FLOOR - far / 8.0 * RISE + offset + 0.001, "the land under the lane is under its floor in row %d" % row)
		check(heights[row * side + side / 2] >= FLOOR - far / 8.0 * RISE - 1.0, "and rises with it")
	for row: int in range(PER, 2 * PER + 1):
		for column: int in [side / 2 - 2, side / 2 + 2]:
			var expected: float = FLOOR - (row * spacing - 24.0) / 8.0 * RISE + offset
			check(is_equal_approx(corners[row * (side + 1) + column], expected), "the bank meets the lane's floor in row %d" % row)
	check(is_nan(corners[(side / 2) * (side + 1) + side / 2]), "the ground in the middle of the lane is left under it")
	heights[PER * side + side / 2 - 3] += 9.0
	corners.fill(NAN)
	FrameLand.join_slope(corners, heights, kinds, waters, plot, frame, PER, Vector3i.ZERO)
	check(is_nan(corners[PER * (side + 1) + side / 2 - 2]), "a cliff beside the lane stays a cliff")
	check(not FrameLand.slopes({"rect": rect, "floor": FLOOR}), "a level floor is no slope")

func check_land_between_two_floors() -> void:
	var frame := {"wide": 3, "deep": 3, "west": -1, "north": 1}
	var side: int = 3 * PER
	var spacing: float = Grid.SIZE / PER
	var heights := PackedFloat32Array()
	heights.resize(side * side)
	heights.fill(FLOOR)
	var kinds := PackedByteArray()
	kinds.resize(side * side)
	var waters := PackedByteArray()
	waters.resize(side * side)
	var low: float = FLOOR - 0.15
	var sloped := {"rect": Rect2(0.0, -8.0, 8.0, 16.0), "floor": FLOOR, "drawn_relief": [flat_relief(), slope_edge(0.0)]}
	var level := {"rect": Rect2(-8.0, -8.0, 8.0, 16.0), "floor": low}
	var offset: float = SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	for floors: Array in [[level, sloped], [sloped, level]]:
		var corners := PackedFloat32Array()
		corners.resize((side + 1) * (side + 1))
		corners.fill(NAN)
		FrameLand.join_slope(corners, heights, kinds, waters, sloped, frame, PER, Vector3i.ZERO, floors)
		for row: int in range(PER, 2 * PER + 1):
			var corner: float = corners[row * (side + 1) + side / 2]
			check(corner <= low + offset + 0.001, "the land between two floors stays under the lower one in row %d (%.3f)" % [row, corner])
		check(is_equal_approx(corners[PER * (side + 1) + side / 2 + PER / 2], FLOOR + offset), "the far bank still meets its own floor")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["ROAD"], "description": [""]}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i.ZERO, {"east": LOW})
	add_room(map, LOW, Vector3i(10, 0, 0), {"west": "1", "north": HIGH})
	add_room(map, HIGH, Vector3i(10, 1, 0), {"south": LOW, "up": "t-loft"})
	add_room(map, "t-loft", Vector3i(10, 1, 1), {"down": HIGH, "up": "t-top"})
	add_room(map, "t-top", Vector3i(10, 1, 2), {"down": "t-loft"})
	var positions: Dictionary = {}
	for row: Array in [[LOW, [0, 0, 0]], [HIGH, [0, 1, 0]], ["t-loft", [0, 1, 1]], ["t-top", [0, 1, 2]]]:
		positions[row[0]] = {"local": {"space": "town", "at": row[1], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {"rooms": [LOW, HIGH, "t-loft", "t-top"], "front": "1 east", "origin": "hand",
		"display": "instance", "name": "town"}}), null, positions)
	map.layout.ground = GroundHeight.new(map.layout)
	return map

func check_cross_storey_floors(map: MapCatalogue) -> void:
	BakedFixture.room_rows(map, {"t-loft": {"bridge": false, "indoor": false}})
	var layout := map.layout
	var entry := TypedRead.dict(layout.space(&"town"), "entry")
	var hill := {"storey": 0, "rooms": [HIGH], "ramps": {"t-loft": [[0, 0], [1, 1]]}, "over": ["t-top"]}
	entry["hillside"] = hill
	for id: String in [HIGH, "t-loft", "t-top"]:
		layout.grounds[id] = {"f": FLOOR, "ed": slope_edge(RISE), "rl": flat_relief()}
	var left: Dictionary[String, bool] = {}
	var origin := Vector3i(0, 1, 1)
	var state := {"catalogue": map, "space": &"town", "storey": 0, "land": true, "origin": origin, "left": left}
	var holes: Array[Dictionary] = [{"rect": Rect2(0, 0, 1, 1), "floor": 0.0}]
	var floors := InstanceSurround.job_floors(state, holes)
	check_eq(holes.size(), 1, "The slope adds no opening in the surround")
	check_eq(floors.size(), 2, "Only the upper ramp joins the surface floors")
	if floors.size() == 2:
		var ramp := TypedRead.dict_of(floors[1])
		check(FrameLand.slopes(ramp), "The upper path carries drawn relief")
		var rect: Rect2 = ramp["rect"]
		check_eq(rect.get_center(), Vector2.ZERO, "The ramp follows the same window origin")
		check(is_equal_approx(FrameLand.floor_at(ramp, rect.get_center()), FLOOR + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)), "The ramp follows its own storey")
		check(FrameLand.floor_at(ramp, rect.position) > FrameLand.floor_at(ramp, rect.end), "Slope corners follow the descending path")
	left["t-loft"] = true
	check_eq(InstanceSurround.job_floors(state, holes).size(), 1, "Ground already left to the land is not cut twice")
	left.clear()
	var policy := DiscoveryPolicy.of(map)
	policy.enabled = true
	check_eq(InstanceSurround.job_floors(state, holes).size(), 1, "An undiscovered ramp leaves the slope alone")
	policy.enabled = false
	state["storey"] = -1
	check_eq(InstanceSurround.job_floors(state, holes).size(), 1, "No slope cuts a lower storey")
	state["storey"] = 0
	hill["ramps"] = {}
	hill["rooms"] = ["t-loft"]
	check_eq(InstanceSurround.job_floors(state, holes).size(), 2, "A named slope joins the surface too")
	entry.erase("hillside")
	check_eq(InstanceSurround.job_floors(state, holes).size(), 1, "Other towns keep one storey")

func check_raised_bank(map: MapCatalogue) -> void:
	var land := FrameLandFile.new()
	land.loaded = true
	land.header = {"frames": {"town": {"count": 1, "offset": 0, "wide": 1, "deep": 1, "north": 0, "west": 0}}, "per": 1}
	land.body.resize(6)
	land.body.encode_s16(0, roundi(Grid.LEVEL_HEIGHT * 100.0))
	land.body[5] = 1
	map.set_meta(FrameLandFile.HELD, land)
	var window := MapWindow.new()
	window.catalogue = map
	window.active_frame = &"town"
	window.current = HIGH
	window.regime = ViewRegime.EYES
	var entry := TypedRead.dict(map.layout.space(&"town"), "entry")
	entry["hillside"] = {"storey": 0}
	var cut_key := InstanceSurround.key_of(map, window, &"town", 0)
	window.hillside_top = window.hillside_above(HIGH)
	var full_key := InstanceSurround.key_of(map, window, &"town", 0)
	check(full_key != cut_key, "The view up the hillside must not reuse a cut terrain mesh")
	var state := InstanceSurround.gather_begin(map, null, window, &"town", 0, full_key)
	check_eq(state["storey"], 0, "Room holes still come from the surface storey")
	var values := InstanceSurround.land_of(state, [], [])
	var shown := TypedRead.int_of(values, "storey")
	var raised := FrameLand.drawn_heights(land, &"town", Vector3i.ZERO, shown)
	check(is_equal_approx(raised[0], Grid.LEVEL_HEIGHT), "The raised bank stays under the drawn path")
	check_eq(InstanceSurround.land_level(window, &"another", 0), 0, "Preparing another frame uses its own storey")
	window.hillside_top = Vector3i.MIN.z
	var cut := FrameLand.drawn_heights(land, &"town", Vector3i.ZERO, InstanceSurround.land_level(window, &"town", 0))
	check(is_equal_approx(cut[0], FrameLandFile.CUT_RISE), "Cutaway still cuts the raised bank")
	window.free()

func check_shelf(map: MapCatalogue) -> void:
	var lower := {"floor_terrain": "ROAD", "sky": BakedRooms.OPEN, "bridge": false}
	BakedFixture.room_rows(map, {HIGH: lower})
	var view := MapRoomView.new()
	view.id = "t-loft"
	view.terrain = "ROAD"
	view.vertical_exits.append("down")
	var down := {"column": HIGH, "way": "winding", "way_material": "stone"}
	view.anchors["exit:down"] = down
	check(RoomPlinths.shelf_path(view, map).is_empty(), "A level town has no gorge shelf")
	var entry := TypedRead.dict(map.layout.space(&"town"), "entry")
	entry["hillside"] = {"storey": 0}
	check_eq(RoomPlinths.shelf_path(view, map), HIGH, "A winding stone stair over an open road seats the upper path in rock")
	var land := CliffLand.new()
	land.centre = map.layout.rect_of(view.id).get_center()
	map.set_meta(FrameLandFile.HELD, land)
	check_eq(RoomPlinths.shelf_bank(map, view.id, HIGH, 0.0), Vector2.UP, "The north bank supports the ledge, keeping the taller southern exit clear")
	check_eq(RoomPlinths.shelf_bank(map, view.id, HIGH, 3.0), Vector2.ZERO, "No rock buttress where the only high bank has an exit")
	down["way"] = "stairs"
	check_eq(RoomPlinths.shelf_path(view, map), HIGH, "A straight stone stair also cuts a shelf")
	down["way_material"] = "wood"
	check(RoomPlinths.shelf_path(view, map).is_empty(), "A timber stair does not make a rock ledge")
	down["way_material"] = "stone"
	view.bridge = true
	check(RoomPlinths.shelf_path(view, map).is_empty(), "A bridge keeps its own underside")
	view.bridge = false
	view.terrain = "CITY"
	check(RoomPlinths.shelf_path(view, map).is_empty(), "A gallery keeps its own supports")
	view.terrain = "ROAD"
	DiscoveryPolicy.of(map).enabled = true
	check(RoomPlinths.shelf_path(view, map).is_empty(), "A hidden room below gives no ledge away")
	view.free()
	for hole: Rect2 in [Rect2(4, -8, 4, 4), Rect2(-0.75, -3.5, 3.5, 1.5)]:
		var mesh := RoomPlinths.shelf_mesh(hole, [Vector2.UP], Grid.LEVEL_HEIGHT)
		var bounds := mesh.get_aabb()
		check(bounds.position.y < -Grid.LEVEL_HEIGHT, "The buttress enters the rock at the lower path")
		check(is_equal_approx(bounds.end.y, RoomPlinths.TERRACE_TOP), "The shelf meets the upper floor from below")
		var points := GpuReadback.faces(mesh)
		var cut := hole.grow(-0.001)
		var stair_clear := true
		var seated := false
		var floor_clear := true
		for i: int in range(0, points.size(), 3):
			var a := points[i]
			var b := points[i + 1]
			var c := points[i + 2]
			var mid := (a + b + c) / 3.0
			if cut.has_point(Vector2(mid.x, mid.z)):
				stair_clear = false
			if (b - a).cross(c - a).y > 0.0 and absf(mid.x) < 2.0 and absf(mid.z) < 2.0:
				seated = true
			for corner: Vector3 in [a, b, c]:
				if (corner.z > -5.0 or hole.grow(0.9).has_point(Vector2(corner.x, corner.z))) and Grid.LEVEL_HEIGHT + corner.y < LedgeShelf.HEAD_ROOM:
					floor_clear = false
		check(stair_clear, "No rock crosses the stair opening")
		check(seated, "The walk below sees the underside of the outcrop")
		check(floor_clear, "The buttress leaves the path and its sightline clear")

func check_moor_paths(map: MapCatalogue) -> void:
	var road := {"floor_terrain": "ROAD", "sky": BakedRooms.OPEN, "bridge": false, "encloses": false}
	BakedFixture.room_rows(map, {HIGH: road, "t-loft": road.duplicate()})
	map.layout.grounds[HIGH] = {"f": 0.0}
	map.layout.grounds["t-loft"] = {"f": 0.0}
	var view := MapRoomView.new()
	view.id = "t-loft"
	view.terrain = "ROAD"
	view.vertical_exits.append("down")
	var down := {"column": HIGH, "way": "slope", "way_material": "stone", "at": [3.0, 5.0], "size": [2.4, 5.0], "facing": 270.0}
	view.anchors["exit:down"] = down
	var entry := TypedRead.dict(map.layout.space(&"town"), "entry")
	entry["hillside"] = {"storey": 0}
	var land := MoorLand.new()
	land.centre = map.layout.centre_of(view.id)
	map.set_meta(FrameLandFile.HELD, land)
	check_eq(RoomPlinths.shelf_bank(map, view.id, HIGH, 0.0), Vector2.LEFT, "A flat verge in front of the rising bank still seats the path")
	RoomPlinths.build_terrace(view, map, null)
	var shelf := view.get_node_or_null("Ground/RockShelf") as MeshInstance3D
	check(shelf != null and shelf.mesh != null and shelf.material_override != null, "A linked slope has a textured rock footing")
	if shelf != null and shelf.mesh != null:
		var cut := RoomExits.stair_hole(view).grow(-0.001)
		var clear := cut.has_area()
		var passage := true
		var left := false
		var right := false
		for point: Vector3 in GpuReadback.faces(shelf.mesh):
			clear = clear and not cut.has_point(Vector2(point.x, point.z))
			if absf(point.x) <= 2.0 and point.z >= -2.0:
				passage = passage and point.y + Grid.LEVEL_HEIGHT >= LedgeShelf.HEAD_ROOM
			if point.z >= Grid.SIZE * 0.5 and point.y <= -Grid.LEVEL_HEIGHT:
				left = left or point.x < 0.0
				right = right or point.x > 0.0
		check(clear, "The footing leaves the turning slope clear")
		check(passage, "The open approach retains a full-height lane into the turn")
		check(left and right, "The closed flanks reach the lower ground on both sides of the entrance")
	down.erase("column")
	check(RoomPlinths.shelf_path(view, map).is_empty(), "An unlinked slope cannot borrow a landing")
	down["way"] = "climb"
	map.layout.rects.sizes[HIGH] = Vector2(0.5, 1.5)
	map.layout.rects.centres[HIGH] = land.centre + Vector2.LEFT * 0.25
	check_eq(RoomPlinths.shelf_path(view, map), HIGH, "A climb joins a narrow path under the outer half of the overlook")
	check(not RoomPlinths.shelf_wing(map, view.id, HIGH, Grid.LEVEL_HEIGHT).has_area(), "A low crossing is no support")
	land.bed = Grid.LEVEL_HEIGHT
	var wing := RoomPlinths.shelf_wing(map, view.id, HIGH, Grid.LEVEL_HEIGHT)
	check(wing.has_area() and wing.position.x == 0.0, "The overhang rests on the raised half beside the lower path")
	var crossing := RoomPlinths.shelf_mesh(RoomExits.stair_hole(view), [], Grid.LEVEL_HEIGHT, wing)
	var seated := false
	var open := true
	for point: Vector3 in GpuReadback.faces(crossing):
		if point.x <= 0.0:
			open = open and point.y + Grid.LEVEL_HEIGHT >= LedgeShelf.HEAD_ROOM
		else:
			seated = seated or point.y <= -Grid.LEVEL_HEIGHT
	check(open and seated, "The sloping underside meets the bank while every exit below the projecting half stays clear")
	map.layout.rects.centres[HIGH] = land.centre + Vector2(-0.25, 0.25)
	var keep := DressingKeepOuts.of(map, HIGH, [], {})
	var trees := [Transform3D.IDENTITY, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.2), Vector3(0, 0, -7))]
	check_eq(keep.standing_under_roofs("trees_1119_birch", trees, false), [1], "Only the exposed north end of the forest path has room for a crown")
	var shelves := TreeStand.shelves_over(map, HIGH)
	check(shelves.size() == 1 and shelves[0].has_point(Vector2(0, 7)) and not shelves[0].has_point(Vector2(0, -7)), "Named trees have the same northern opening")
	map.layout.rects.centres[HIGH] = land.centre + Vector2.LEFT
	check(RoomPlinths.shelf_path(view, map).is_empty(), "A climb onto a neighbouring plot needs no shelf")
	check(DressingKeepOuts.roads_above(map, HIGH).is_empty(), "A neighbouring path leaves the forest untouched")
	view.free()

func check_shown_storey(map: MapCatalogue) -> void:
	var window := MapWindow.new()
	window.catalogue = map
	map.layout.grounds[LOW] = {"f": FLOOR}
	check_eq(window.shown_storey(LOW), 0, "a level room draws its own storey, whatever its height")
	for row: Array in [[0.4, 0], [FLOOR, 1], [9.3, 2], [40.0, 2]]:
		map.layout.grounds[HIGH] = {"f": row[0], "ed": slope_edge(RISE)}
		check_eq(window.shown_storey(HIGH), row[1], "%.1f up the slope the storeys under it are drawn" % row[0])
	check_eq(window.shown_storey(LOW), 0, "a room beside the slope draws its own storey")
	(map.layout.frames.spaces[&"town"]["entry"] as Dictionary)["hillside"] = {"storey": 1, "rooms": [LOW], "ramps": {}}
	map.layout.grounds[LOW] = {"f": 1.2}
	check_eq(window.shown_storey(LOW), 1, "a ledge below the storey the slope is measured from draws that storey, whose land it is")
	(map.layout.frames.spaces[&"town"]["entry"] as Dictionary).erase("hillside")
	window.free()

func check_walked_floor(map: MapCatalogue) -> void:
	map.layout.grounds[HIGH] = {"f": FLOOR, "ed": slope_edge(6.0)}
	var room := HillRoom.new(map)
	room.ground_facts.relief = flat_relief()
	room.ground_facts.land_edge = slope_edge(6.0)
	room.ground_facts.on_slope = map.layout.ground.on_slope(HIGH)
	for z: float in [-7.0, 0.0, 7.0]:
		var drawn: float = -z / 8.0 * 6.0
		check(ShapedRooms.beside_floor(room, Vector3(0.0, drawn, z)) < 0.05, "a walker on the slope is on its floor at %.0f" % z)
	check(ShapedRooms.beside_floor(room, Vector3(0.0, 12.0, 0.0)) > Grid.LEVEL_HEIGHT, "one a storey over it is not")
	room.id = LOW
	room.ground_facts.on_slope = map.layout.ground.on_slope(LOW)
	check(ShapedRooms.beside_floor(room, Vector3(0.0, 5.25, -7.0)) > Grid.LEVEL_HEIGHT, "a room of no slope is measured from its own level")
	room.free()

func check_drawn_floor(map: MapCatalogue) -> void:
	map.layout.grounds[HIGH] = {"f": FLOOR, "rl": flat_relief(), "ed": slope_edge(6.0)}
	map.layout.grounds[LOW] = {"f": FLOOR, "rl": flat_relief()}
	map.layout.rects.realised[HIGH] = &"elsewhere"
	map.layout.rects.realised[LOW] = &"elsewhere"
	check(RoomFloor.own_ground(map.layout, HIGH), "a room of the slope draws its sloping floor where a town takes it in from another place too")
	check(not RoomFloor.own_ground(map.layout, LOW), "a room taken in off the slope keeps the town's level")
	map.layout.rects.realised.erase(HIGH)
	map.layout.rects.realised.erase(LOW)
	map.layout.grounds.erase(LOW)

func check_rooms_beside(map: MapCatalogue) -> void:
	map.layout.grounds.erase(LOW)
	check_eq(map.layout.beside(LOW, 1), [HIGH], "off a hillside the rooms of one storey stand beside each other")
	check_eq(map.layout.beside(LOW, 0), [], "and none where there is none")
	map.layout.grounds[LOW] = {"f": 0.0, "hb": [[], ["t-loft"], [], []]}
	check_eq(map.layout.beside(LOW, 1), ["t-loft"], "on it the rooms whose floors meet, whatever their storeys")
	check_eq(RectIndex.side_toward(map.layout, LOW, "t-loft"), 1, "and the way between them crosses that side")
	check(not is_nan(RectIndex.way_crossing(map.layout, LOW, "t-loft").x), "at a point of the line they share")
	map.layout.grounds["t-loft"] = {"hb": [[], [], [], [LOW]]}
	var here := map.layout.centre_of(LOW)
	map.layout.rects.centres["t-loft"] = here + Vector2(0.25, 3.0)
	map.layout.rects.sizes["t-loft"] = Vector2(0.5, 5.0)
	for route: Array in [[LOW, "north", "t-loft"], ["t-loft", "south", LOW]]:
		var leaving := str(route[0])
		var direction := str(route[1])
		var arriving := str(route[2])
		check(not FarWays.leaves_storey(map.layout, leaving, direction, arriving), "walk through the opening at the same height")
		check(not FarWays.apart(map.layout, leaving, direction, arriving), "walk over the shared line without a jump")
		check_eq(RectIndex.way_crossing(map.layout, leaving, arriving), here + Vector2(0.25, 0.5), "the opening is centred on the narrower path")
	check(FarWays.leaves_storey(map.layout, LOW, "up", "t-loft"), "a vertical exit remains a storey change")
	check(FarWays.leaves_storey(map.layout, LOW, "north", "t-top"), "a higher floor is still separate")
	map.layout.rects.centres.erase("t-loft")
	map.layout.rects.sizes.erase("t-loft")
	map.layout.grounds.erase("t-loft")
	map.layout.grounds.erase(LOW)


func check_doorways(map: MapCatalogue) -> void:
	var layout := map.layout
	var edge := PackedFloat32Array([0.0, 0.0, 0.0])
	for row: int in range(ReliefMaths.GRID_COUNT):
		var z := float(row - ReliefMaths.GRID_REACH) * ReliefMaths.RELIEF_STEP
		var climb := clampf((8.0 - z) * 5.0 / 64.0, 0.0, 1.0)
		for _column: int in range(ReliefMaths.GRID_COUNT):
			edge.append(9.2 * (climb - 1.0))
	layout.land.elevation = {LOW: 0.0, "t-top": 9.2}
	layout.grounds[LOW] = {"f": 0.0, "hb": [[], ["t-top"], [], []]}
	layout.grounds["t-top"] = {"f": 0.0, "hb": [[], [], [], [LOW]], "ed": edge, "rl": flat_relief()}
	layout.rects.centres["t-top"] = layout.centre_of(LOW) + Vector2(0.25, 3.0)
	layout.rects.sizes["t-top"] = Vector2(0.5, 5.0)
	map.set_meta(WayRecords.HELD, WayRecords.new())
	var window := MapWindow.new()
	window.catalogue = map
	window.origin = layout.cell_of(LOW)
	window.active_frame = layout.frame_of(LOW)
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return null, func() -> MapWindow: return window)
	var walker := Walker.new(contexts)
	var foot := window.center(LOW)
	var high := window.center("t-top") + Vector3.UP * layout.ground.drawn_floor("t-top", Vector3.ZERO)
	check(high.is_equal_approx(foot + Vector3(4.0, 5.75, -48.0)), "the ramp rises 9.2 m in 64 m and levels for the last cell")
	var north := walker.doorways(LOW, "t-top", "north", foot, high)
	var south := walker.doorways("t-top", LOW, "south", high, foot)
	var threshold := foot + Vector3(4.0, 0.0, -8.0)
	check(north.size() == 1 and north[0].is_equal_approx(threshold), "leave by the low threshold before climbing")
	check(south.size() == 1 and south[0].is_equal_approx(threshold), "descend to the same threshold before entering")
	window.free()

func check_descent() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i.ZERO, {"east": HIGH})
	add_room(map, HIGH, Vector3i(10, 0, -1), {"west": LOW})
	add_room(map, LOW, Vector3i(9, 0, -2), {"east": HIGH})
	add_room(map, "other", Vector3i(8, 0, -2), {})
	var positions: Dictionary[String, Dictionary] = {}
	for row: Array in [[HIGH, [0, 0, -1]], [LOW, [-1, 0, -2]], ["other", [-2, 0, -2]]]:
		positions[row[0]] = {"local": {"space": "hall", "at": row[1], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"hall": {"rooms": [HIGH, LOW, "other"], "front": "1 east",
		"origin": "hand", "display": "instance", "name": "hall"}}), null, positions)
	map.layout.ground = GroundHeight.new(map.layout)
	BakedFixture.room_rows(map, {HIGH: {"indoor": true, "bridge": false}, LOW: {"indoor": true, "bridge": false}})
	map.set_meta(FrameLandFile.HELD, FrameLandFile.new())
	map.layout.grounds[HIGH] = {"f": -RISE, "rl": flat_relief(), "ed": slope_edge(-RISE), "hb": [[LOW], [], [], []]}
	map.layout.grounds[LOW] = {"f": 0.0, "hb": [[], [], [HIGH], []]}
	var window := MapWindow.new()
	window.catalogue = map
	check_eq(RoomFloor.drawn_relief(map, HIGH).size(), 2, "A named slope stays sloped inside a hall")
	check(RoomFloor.land_edge(map, LOW).is_empty(), "A level landing stays flat indoors")
	var down := window.window_rooms(HIGH, Grid.SIZE * 5.0)
	check(LOW in down and "other" not in down, "A slope shows the adjoining lower doorway without revealing the lower storey")
	check(HIGH in window.window_rooms(LOW, Grid.SIZE * 5.0), "The ramp is visible from its lower doorway")
	window.active_frame = &"hall"
	for here: String in [HIGH, LOW]:
		var there := LOW if here == HIGH else HIGH
		window.current = here
		window.surround_level = map.layout.storey_of(here)
		var storey := window.surround_level
		var closed := InstanceSurround.key_of(map, window, &"hall", storey)
		window.grade_doors.assign([there])
		var opened := InstanceSurround.key_of(map, window, &"hall", storey)
		check(opened != closed, "The rock cannot reuse the closed storey beside a slope")
		var state := InstanceSurround.gather_begin(map, null, window, &"hall", storey, opened)
		var rooms: Array[String] = state["rooms"]
		check(there in rooms and here in rooms, "Both floors cut the surround where the slope meets the landing")
		if here == HIGH:
			check("other" not in rooms, "No hole through the rock above an unrelated lower room")
		check(InstanceSurround.grade_rooms(window, &"hall", map.layout.storey_of(there)).is_empty(), "A preloaded floor keeps its own rock")
		window.grade_doors.clear()
	var pieces := SidePieces.new()
	var tile := Vector4i(1, -2, 0, 0)
	pieces.room_a = PackedStringArray([LOW, "other"])
	pieces.room_b = PackedStringArray(["", ""])
	pieces.add_room_tile(LOW, tile)
	var sides := SideDraw.new()
	sides.take_pieces(pieces)
	sides.follow_frame(1, [-1], [LOW])
	check(sides.shown_tile(tile) and sides.grade_edge(tile, 0) and not sides.grade_edge(tile, 1), "Only the far doorway's room shows on a shared tile")
	sides.follow_frame(1, [-1])
	check(not sides.shown_tile(tile), "Leaving the grade hides its extra wall tile")
	sides.free()
	map.layout.grounds.erase(HIGH)
	check(LOW not in window.window_rooms(HIGH, Grid.SIZE * 5.0), "A remote exit alone does not join storeys")
	window.free()

func follow_seen(window: MapWindow, id: String) -> void:
	window.desired = window.window_rooms(id, Grid.SIZE * 5.0)
	window.follow_linked(id, window.routed_rooms(id, Grid.SIZE * 5.0))

func check_seen_together() -> void:
	var map := MapCatalogue.new()
	add_room(map, HIGH, Vector3i(10, 0, -1), {})
	add_room(map, LOW, Vector3i(10, 1, -2), {})
	add_room(map, "far", Vector3i(40, 1, -2), {})
	add_room(map, "other", Vector3i(11, 1, -2), {})
	var positions: Dictionary[String, Dictionary] = {}
	for row: Array in [[HIGH, [0, 0, -1]], [LOW, [0, 1, -2]], ["far", [30, 1, -2]], ["other", [1, 1, -2]]]:
		positions[row[0]] = {"local": {"space": "hall", "at": row[1], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"hall": {"rooms": [HIGH, LOW, "far", "other"], "front": "%s east" % HIGH,
		"origin": "hand", "display": "instance", "name": "hall"}}), null, positions)
	map.layout.ground = GroundHeight.new(map.layout)
	map.set_meta(TileStore.SHELL_META, TileStore.new())
	var window := MapWindow.new()
	window.catalogue = map
	window.seen_places = []
	var apart := window.window_rooms(HIGH, Grid.SIZE * 5.0)
	check(LOW not in apart and "far" not in apart, "Without a named place no other storey is drawn")
	window.seen_places = [{"name": "made up", "rooms": [HIGH, LOW, "far"]}]
	for here: String in [HIGH, LOW]:
		var held := window.window_rooms(here, Grid.SIZE * 5.0)
		check(HIGH in held and LOW in held and "far" in held, "A named place is drawn whole across its storeys: %s" % [held])
		check(held.count(LOW) == 1 and held.count(HIGH) == 1, "No room is drawn twice: %s" % [held])
	check("other" not in window.window_rooms(HIGH, Grid.SIZE * 5.0), "The rest of the lower storey stays undrawn")
	window.current = HIGH
	window.lowest_storey = -1
	window.horizon.level = -1
	follow_seen(window, HIGH)
	check(window.sight_storeys == ([-2] as Array[int]) and not window.storeys_drawn().has(-2), "The shell of the storey below is drawn from the upper room")
	var below := window.side_rooms
	check(LOW in below and "far" in below and "other" not in below, "The walls of the seen rooms below stand with their shell: %s" % [below])
	var pieces := SidePieces.new()
	var tile := Vector4i(1, -2, 0, 0)
	pieces.room_a = PackedStringArray([LOW, "other"])
	pieces.room_b = PackedStringArray(["", ""])
	pieces.add_room_tile(LOW, tile)
	var sides := SideDraw.new()
	sides.take_pieces(pieces)
	sides.follow_frame(1, window.storeys_drawn(), below)
	check(sides.shown_tile(tile) and sides.grade_edge(tile, 0) and not sides.grade_edge(tile, 1), "Of a storey seen across the hall only the seen rooms' walls stand")
	sides.free()
	check(window.grade_doors.is_empty(), "A room seen across the hall is no door on a slope")
	window.seen_places = []
	follow_seen(window, HIGH)
	check(window.side_rooms.is_empty(), "Elsewhere no wall of another storey stands")
	check(window.sight_storeys.is_empty(), "Elsewhere the shell follows the drawn storeys")
	window.free()
	for place: Variant in StoreyRead.seen_places():
		check(not TypedRead.arr_of(TypedRead.dict_of(place).get("rooms", [])).is_empty(), "Every named place lists its rooms")
