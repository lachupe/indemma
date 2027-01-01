# tier: fast
extends "res://tests/test_support.gd"

const LANE: String = "3918"
const NORTH_WAY: String = "3918:north|square:south"
const SOUTH_WAY: String = "3918:south|court:north"

class LaneRoom extends MapRoomView:
	func _init(map: MapCatalogue) -> void:
		id = LANE
		_catalogue = map

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var profile := HouseKitCrown.street_widths(LANE)
	for offset: float in [0.0, 0.25, 0.5]:
		var map := town(offset)
		var said := "%.2f of a side" % offset
		var bend := offset * 0.5 * Grid.SIZE
		var view := LaneRoom.new(map)
		meets(map, view, 1, bend, profile.x, "north, " + said)
		meets(map, view, 3, -bend, profile.z, "south, " + said)
		var middle := gap_at(view, 0.0)
		check(is_zero_approx((middle.x + middle.y) * 0.5) and is_equal_approx(middle.y - middle.x, profile.y), "%s: the lane's middle stays: %s" % [said, middle])
		read_once(view)
		view.free()
	bay_clearance()
	bay_footing()
	havens_fronts()
	verge_clearance()
	street_lots()
	upper_floors()
	end_test()

func upper_floors() -> void:
	var ground := town(0.0)
	check(StreetDressing.is_street(ground, LANE) and paves(ground), "A lane on the ground has its pavement")
	for under: String in ["building", "tree"]:
		var raised := town(0.0, {"stands_on": {"on": under, "evidence": "made up"}})
		check(not StreetDressing.is_street(raised, LANE) and not paves(raised), "An open floor on a %s has no street pavement laid on it" % under)

func paves(map: MapCatalogue) -> bool:
	return RoomAttach.paved(map, LANE).any(func(runs: Array) -> bool: return not runs.is_empty())

func read_once(view: MapRoomView) -> void:
	var streets: Dictionary = JsonFile.fixed(HouseKitCrown.STREETS_PATH)
	var street: Dictionary = streets[LANE]
	var at := Vector3(-Grid.SIZE * 0.5, 0.0, 0.0)
	var kerb := StreetDressing.Kerb.new(view)
	var before := kerb.section(at, Vector3.RIGHT, true)
	streets[LANE] = street.merged({"centre": TypedRead.num(street, "centre") * 0.5}, true)
	check(kerb.section(at, Vector3.RIGHT, true) == before, "a street's kerb is laid from one reading of its street")
	check(StreetDressing.section(view, at, Vector3.RIGHT, true) != before, "and the next one reads it again")
	streets[LANE] = street

func street_lots() -> void:
	var profile := Vector4(5.2, 5.0, 4.4, 1.0)
	var units := Vector2(1.0, 0.75)
	var front := RoomTown.alley_plot(profile, 1, Vector2.ZERO, units)
	check(front.has_area() and is_equal_approx(front.position.y * units.y, -6.0), "North house backs onto the narrow street boundary")
	for x: float in [front.position.x, 0.0, front.end.x]:
		var curb := StreetDressing.bent_edge(profile, Vector2.ZERO, 1, x, units) + StreetDressing.CURB_WIDTH
		check(-front.end.y * units.y > curb, "House front clears the full curb on shortened ground")
	check(not RoomTown.alley_plot(profile, 1, Vector2.ZERO, Vector2(1.0, 0.5)).has_area(), "No frontage on a shoulder that cannot take it")
	var turn := Vector4(5.0, 5.0, 5.0, 1.0)
	var bend := Vector2(2.0, 0.0)
	var corner := RoomTown.alley_plot(turn, 3, bend, Vector2.ONE, 0.8)
	check(corner.has_area() and corner.end.is_equal_approx(Vector2(7.2, 7.2)), "The house leaves both edges of a bent street clear")
	for x: float in [corner.position.x, 0.0, corner.end.x]:
		var curb := StreetDressing.bent_edge(turn, bend, 3, x) + StreetDressing.CURB_WIDTH
		check(corner.position.y > curb, "The recessed house clears the bend")
	var shallow := RoomTown.alley_plot(profile, 1, Vector2.ZERO, units, 0.5)
	check(not shallow.has_area(), "A setback cannot leave a shallow sliver")
	for side: int in range(4):
		var street := Rect2(2.375, 5.0, 1.0, 1.0)
		street.size[side % 2] = 0.625
		var lot := RoomTown.adjoining_lot(street, side)
		var inset := RoomTown.adjoining_lot(street, side, 2.0)
		check(inset.get_center() == lot.get_center() and inset.size == Vector2(0.75, 0.75), "An inset shrinks the foundation around its centre")
		var step := Grid.OFFSETS[side]
		var delta := Vector2(step.x, step.y) * 0.8125
		check(lot.size == Vector2.ONE and lot.get_center() == street.get_center() + delta, "A plot keeps its size and touches a narrow street")
		check(not RoomTown.adjoining_lot(street, (side + 1) % 4).has_area(), "A short frontage has no full plot")

	var hall := RoomTown.adjoining_lot(Rect2(1, 0, 1, 0.75), Grid.SIDES.find("north"), 0.0, 24.0)
	var wing := RoomTown.adjoining_lot(Rect2(2.25, 1, 0.75, 1), Grid.SIDES.find("west"), 0.0, 4.0)
	check(hall == Rect2(1, 0.75, 1, 1.5) and wing == Rect2(hall.end.x, 1, 0.25, 1), "Adjacent lots meet along a shared side")

func verge_clearance() -> void:
	for side: int in range(4):
		var axis := side % 2
		var units := Vector2.ONE
		units[axis] = 0.5
		var lane := Vector4(3.3, 3.5, 0.0, float(axis))
		var radius := 2.0
		var points := TreeStand.verge_points(lane, Vector2.ZERO, units, side, radius)
		check(not points.is_empty(), "A half-width street has room for a tree on its open edge")
		for at: Vector3 in points:
			check(at.dot(RectIndex.side_normal(side)) > 0.0, "A verge tree stays on its specified side")
			check(PropSlots.fits_floor(at, radius), "The trunk stays inside its room")
			check(not StreetDressing.in_lane(lane, Vector2.ZERO, at, radius * units[axis], units), "Trunk clears the lane in physical metres")
		check(TreeStand.verge_points(lane, Vector2.ZERO, units, side, 3.0).is_empty(), "A tree too broad for the verge keeps its regular slot")

func ribs_shaded_softly(ribs: Mesh) -> void:
	var least := 1.0
	var most := 0.0
	for normal: Vector3 in GpuReadback.arrays(ribs, 0)[Mesh.ARRAY_NORMAL] as PackedVector3Array:
		least = minf(least, normal.dot(Vector3.FORWARD))
		most = maxf(most, normal.dot(Vector3.FORWARD))
	check(least > 0.85, "No face of a carved line is lit as if it stood away from its wall: %.2f" % least)
	check(least < 0.99, "and its two faces are still told apart: %.2f to %.2f" % [least, most])

func havens_fronts() -> void:
	var map := MapCatalogue.new()
	var layout := map.layout
	var rooms := PackedStringArray(["lane"])
	var boards := {"path": HavensCarving.WOOD + "pale-wood-wall-half.glb"}
	check(HavensCarving.profile(boards, layout, rooms).is_empty(), "Shared boards stay plain away from the Havens")
	var window := {"path": HavensCarving.STONE + "bay-window.glb"}
	check(HavensCarving.profile(window, layout, rooms).is_empty(), "Other towns keep the shared stone without the coastal carving")
	layout.frames.frame_of["lane"] = &"space:the-grey-havens"
	check(HavensCarving.profile(window, layout, rooms) == "bay-window", "The Havens take the carved window surround")
	check(HavensCarving.profile(boards, layout, rooms) == "pale-wood-wall-half", "Havens boards take the matching half-width carving")
	var kit := SideKitDraw.new()
	var stone := StandardMaterial3D.new()
	stone.set_meta("detail", Palette.DETAIL_ROCK)
	var panel := BoxMesh.new()
	panel.material = stone
	var ordinary := kit.material_of(panel, "window", [], 0, window)
	var honed := kit.material_of(panel, "window", [], 0, window, true)
	check(ordinary != honed and ordinary == kit.material_of(panel, "window", [], 0, window), "Shared stone caches separate honed and ordinary finishes")
	window["cut"] = 0.5
	check(HavensCarving.profile(window, layout, rooms).is_empty(), "An altered opening cannot inherit full-width relief")
	var pick := HavensCarving.variant("house", "lane", false)
	check(pick == HavensCarving.variant("house", "quay", false), "A house keeps its ornament round the corner")
	check(pick != HavensCarving.variant("house", "lane", true), "Mirrored bays vary the carving")
	ribs_shaded_softly(HavensCarving.new().well_window())
	for choice: int in range(HavensCarving.PATINA.size()):
		var gate := kit.carving_of("gate", choice, 1.0)
		var lantern := kit.carving_of("bay-lantern", choice, 1.0)
		check(clear_opening(gate, 1.20, 0.0, 4.0), "Gate carvings stay on the jambs")
		check(clear_opening(lantern, 1.675, 0.95, 3.78), "Lantern carvings leave the light open")
		for flat: float in [1.0, 0.25]:
			var leaves := kit.carving_of("bay-window", choice, flat)
			check(leaves == kit.carving_of("bay-window", choice, flat), "Repeated bays share one relief mesh")
			check(clear_opening(leaves, 0.90, 1.10, 2.45), "Raised leaves stay off the glass")
			var face := -0.55 * flat
			var box := leaves.get_aabb()
			check(box.position.z < face and box.end.z > face and box.position.z >= face - 0.06, "Relief meets the stone on standing and lining faces")

func clear_opening(mesh: Mesh, half: float, sill: float, brow: float) -> bool:
	var points: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
	for point: Vector3 in points:
		if absf(point.x) < half and point.y > sill and point.y < brow:
			return false
	return not points.is_empty()

func bay_footing() -> void:
	var view := LaneRoom.new(town(0.0))
	view.set_meta(DrawnGround.WALKED_FLOOR, func(point: Vector3) -> float: return point.z * 0.1)
	var levels := RoomTown.bay_levels(view, Rect2(1.0, -5.0, 1.4, 4.0))
	check(levels.x < -0.5, "The footing reaches below the low end of a slope")
	check(levels.y > -0.1 + StreetDressing.CURB_HEIGHT, "The whole bay sits above the raised kerb")
	view.free()

func bay_clearance() -> void:
	for axis: int in [0, 1]:
		var lane := Vector4(2.5, 1.6, 2.5, float(axis))
		var units := Vector2.ONE
		units[axis] = 5.0 / Grid.SIZE
		var along := 1 - axis
		for end: float in [-1.0, 1.0]:
			var first := RoomTown.bay_plot(lane, units, axis, end)
			var second := RoomTown.bay_plot(lane, units, axis + 2, end)
			var gap := (second.position[axis] - first.end[axis]) * units[axis]
			check(gap >= lane.y and gap < 2.25, "Opposed bays keep a narrow, passable lane")
			check(is_equal_approx(first.end[axis], -second.position[axis]), "The two windows face across the lane centre")
			for plot: Rect2 in [first, second]:
				var inner := absf(plot.get_center()[along]) - plot.size[along] * 0.5
				check(inner >= 0.9 and inner + plot.size[along] <= StreetDressing.HALF - StreetDressing.RUN_MIN, "Bays leave the lamp and both junctions clear")
				var profile := {"bay_kit": "havens_house"}
				for distance: float in [inner, inner + plot.size[along]]:
					var edge := StreetDressing.flank_edge(profile, lane, Vector2.ZERO, axis, end * distance, units)
					check(is_equal_approx(2.0 * edge, lane.y), "The kerb stays parallel to the whole bay")
					check(is_equal_approx(gap * 0.5 - edge, StreetDressing.CURB_WIDTH + 0.01), "The footing meets the kerb")
				var mouth := StreetDressing.flank_edge(profile, lane, Vector2.ZERO, axis, end * StreetDressing.HALF, units)
				check(is_equal_approx(mouth * 2.0, 2.5), "The flare meets the adjoining lane")
		units[axis] = 3.0 / Grid.SIZE
		check(not RoomTown.bay_plot(lane, units, axis, 1.0).has_area(), "An undersized shoulder cannot take a bay")

func meets(map: MapCatalogue, view: MapRoomView, side: int, at: float, width: float, said: String) -> void:
	var gap := gap_at(view, Grid.SIZE * (-0.5 if side == 1 else 0.5))
	check(is_equal_approx((gap.x + gap.y) * 0.5, at), "%s: the kerbs stand on both sides of the opening at %.2f: %s" % [said, at, gap])
	check(is_equal_approx(gap.y - gap.x, width), "%s: the lane keeps its width at its end: %s" % [said, gap])
	var opening := RoomAttach.way_opening(map, LANE, side, HouseKitCrown.street_widths(LANE))
	check(opening.y > 0.0 and is_equal_approx(opening.x, at), "%s: the lane is open where its way is: %s" % [said, opening])

func gap_at(view: MapRoomView, along: float) -> Vector2:
	var west := StreetDressing.section(view, Vector3(-Grid.SIZE * 0.5, 0.0, along), Vector3.RIGHT, true)
	var east := StreetDressing.section(view, Vector3(Grid.SIZE * 0.5, 0.0, along), Vector3.LEFT, true)
	return Vector2(west[5].x, east[5].x)

func face(room: String, far: String, dir: String, at: Array) -> Dictionary:
	return {"room": room, "far": far, "frame": "", "dir": dir, "exit": true, "secret": false, "covered": false,
		"window": {"at": at, "width": 2.6, "height": 3.0, "depth": 0.0}}

func way(key: String, a: Dictionary, b: Dictionary) -> Dictionary:
	return {"key": key, "kind": "open", "states": ["open"], "drawer": WayObject.DRAWER, "frame": {"kind": "none", "file": "", "piece": ""},
		"leaf": {"kind": "none"}, "opening": {}, "faces": {"a": a, "b": b}}

func town(offset: float, look: Dictionary = {}) -> MapCatalogue:
	var map := MapCatalogue.new()
	var exits: Dictionary = {LANE: {"north": "square", "south": "court"}, "square": {"south": LANE}, "court": {"north": LANE}}
	var north := {"square": 1, LANE: 0, "court": -1}
	var skies: Dictionary = {}
	var grounds: Dictionary = {}
	for id: String in exits:
		var ways: Dictionary = {}
		for dir: String in exits[id]:
			ways[dir] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [exits[id][dir]]}
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [1, north[id], 0],
			"fields": {"terrain": ["CITY"]}, "exits": ways})
		skies[id] = {"sky": BakedRooms.OPEN, "look": look if id == LANE else {}}
		grounds[id] = {"f": 0.0}
	BakedFixture.room_rows(map, skies)
	map.layout.take_grounds(grounds)
	map.layout.rects.centres["square"] = Vector2(1.0 + offset, 1.0)
	map.layout.rects.centres["court"] = Vector2(1.0 - offset, -1.0)
	var at := offset * 0.5 * Grid.SIZE
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {
		NORTH_WAY: way(NORTH_WAY, face(LANE, "square", "north", [at, 8.0]), face("square", LANE, "south", [-at, -8.0])),
		SOUTH_WAY: way(SOUTH_WAY, face(LANE, "court", "south", [-at, -8.0]), face("court", LANE, "north", [at, 8.0]))}
	map.set_meta(&"way_records", file)
	return map
