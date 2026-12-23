# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

const STREET: int = 7
const DOOR: String = "5"
const KITCHEN: String = "40"
const BEDROOM: String = "41"
const HALL: String = "60"
const DEN: String = "70"
const COTTAGE: StringName = &"cottage:test"
const HALL_SPACE: StringName = &"hall:test"
const DEN_SPACE: StringName = &"den:test"
const CABIN: String = "res://assets/props/meshy-houses/Small_Cabin.glb"
const NEAR: float = 0.01
const WALL: float = 3.2

func run() -> void:
	var catalogue := made_up_map()
	var overlay := MapOverlay.new()
	bake_made_up(catalogue, overlay)
	name_the_cottage(catalogue.layout)
	built_ahead(catalogue, overlay)
	half_built_ahead(catalogue, overlay)
	measured_on_arrival()
	end_test(0)

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var ways: Dictionary = {}
	for direction: String in exits:
		ways[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain], "description": ["Plain walls and a floor." if terrain == "INDOORS" else "Grass under the sky."],
			"sundeath": ["NO_SUNDEATH" if terrain == "INDOORS" else "SUNDEATH"]}, "exits": ways})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	for x: int in STREET:
		var exits: Dictionary = {"west": HALL if x == 0 else str(x), "east": DEN if x == STREET - 1 else str(x + 2)}
		if str(x + 1) == DOOR:
			exits["north"] = KITCHEN
		add_room(map, str(x + 1), Vector3i(x, 0, 0), "ROAD", exits)
	add_room(map, "21", Vector3i(3, 1, 0), "FIELD", {})
	add_room(map, "22", Vector3i(5, 1, 0), "FIELD", {})
	add_room(map, "23", Vector3i(4, 2, 0), "FIELD", {})
	add_room(map, KITCHEN, Vector3i(40, 40, 0), "INDOORS", {"south": DOOR, "east": BEDROOM})
	add_room(map, BEDROOM, Vector3i(41, 40, 0), "INDOORS", {"west": KITCHEN})
	add_room(map, HALL, Vector3i(60, 60, 0), "FIELD", {"east": "1", "west": "61"})
	add_room(map, "61", Vector3i(59, 60, 0), "FIELD", {"east": HALL})
	add_room(map, DEN, Vector3i(80, 60, 0), "FIELD", {"west": str(STREET), "east": "71"})
	add_room(map, "71", Vector3i(81, 60, 0), "FIELD", {"west": DEN})
	var positions: Dictionary = {
		HALL: {"local": {"space": str(HALL_SPACE), "at": [0, 0, 0], "origin": "hand"}},
		"61": {"local": {"space": str(HALL_SPACE), "at": [-1, 0, 0], "origin": "hand"}},
		DEN: {"local": {"space": str(DEN_SPACE), "at": [0, 0, 0], "origin": "hand"}},
		"71": {"local": {"space": str(DEN_SPACE), "at": [1, 0, 0], "origin": "hand"}}}
	var spaces: Dictionary = {
		str(COTTAGE): {"rooms": [KITCHEN, BEDROOM], "front": DOOR + " north", "origin": "hand", "display": "miniature"},
		str(HALL_SPACE): {"rooms": [HALL, "61"], "front": "1 west", "origin": "hand", "display": "instance", "name": "A hall"},
		str(DEN_SPACE): {"rooms": [DEN, "71"], "front": "%d east" % STREET, "origin": "hand", "display": "instance", "name": "A den"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section(spaces), null, positions)
	return map

func name_the_cottage(layout: MapLayout) -> void:
	check(layout.miniature_space(COTTAGE) and layout.realised(KITCHEN) and layout.frame_of(KITCHEN) == MapLayout.WORLD, "the cottage is a miniature drawn in the world")
	check(layout.frame_of(HALL) == HALL_SPACE and layout.frame_of(DEN) == DEN_SPACE, "the hall and the den are frames of their own")
	var key: String = TypedRead.text(TypedRead.dict(layout.buildings, "keys"), KITCHEN)
	var cluster: Dictionary = TypedRead.dict(TypedRead.dict(layout.buildings, "clusters"), key)
	check(TypedRead.arr(cluster, "rooms").size() == 2, "the cottage's two rooms are one building: %s" % [cluster])
	cluster["roof"] = TypedRead.dict(cluster, "roof").merged({"house": {"model": CABIN}, "model_over": true}, true)

func window_in(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> MapWindow:
	var window := MapWindow.new()
	window.follow_memory = false
	root.add_child(window)
	window.set_process(false)
	window.reach_preload.reach_enabled = true
	window.configure(catalogue, overlay, room)
	window.settle_now()
	return window

func reach_the_street(window: MapWindow) -> FrameCache.Entry:
	window.reach_preload.follow_reach(-1)
	while window.reach_preload.build_next_ahead():
		pass
	window.ladder.settle()
	var street: FrameCache.Entry = window.cache.peek(MapLayout.WORLD, 0)
	check(window.active_frame == HALL_SPACE and street != null and street.state.has_room(DOOR), "from the hall the street is built ahead, the hall still shown")
	return street

func lid_sits(window: MapWindow, cottage: LocalSpaceRoot, when: String) -> void:
	if cottage == null or cottage.roofs.size() != 1:
		check(false, "%s the cottage has its one lid" % when)
		return
	var layout: MapLayout = window.catalogue.layout
	var stretch: Vector3 = cottage.transform.basis.get_scale()
	check(absf(stretch.x - stretch.z) > 0.1, "%s the cottage's own frame is stretched to its plot, which a house is not: %s" % [when, stretch])
	var lid: MapRoof = cottage.roofs.values()[0]
	var placed: Transform3D = cottage.transform * lid.transform
	var drawn: Vector3 = placed.basis.get_scale()
	check(drawn.is_equal_approx(Vector3.ONE * layout.scale_of(KITCHEN)), "%s its house stands at the size of its rooms, one scale every way: %s" % [when, drawn])
	var plot: Rect2 = layout.rect_of(KITCHEN).merge(layout.rect_of(BEDROOM))
	var middle: Vector2 = (plot.get_center() - Vector2(window.origin.x, window.origin.y)) * Grid.SIZE
	var over: Vector3 = placed * lid.extent.get_center()
	check(Vector2(over.x, -over.z).distance_to(middle) < NEAR, "%s it stands over the middle of its rooms: %s, %s" % [when, over, middle])
	var floor_y: float = RectIndex.room_transform(layout, KITCHEN, MapLayout.WORLD, window.origin).origin.y
	check(absf(placed.origin.y - floor_y) < NEAR, "%s it stands on its rooms' floor: %.3f, %.3f" % [when, placed.origin.y, floor_y])

func built_ahead(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_in(catalogue, overlay, HALL)
	var street: FrameCache.Entry = reach_the_street(window)
	while window.local_spaces.build_space_ahead(true):
		pass
	var cottage: LocalSpaceRoot = street.state.space_roots.get(COTTAGE)
	check(cottage != null and cottage.lids_waiting.is_empty() and window.active_frame == HALL_SPACE, "the cottage and its lid are built ahead, the hall still shown")
	lid_sits(window, cottage, "built ahead,")
	window.refresh(DOOR)
	check(window.active_frame == MapLayout.WORLD and cottage != null and window.space_root(COTTAGE) == cottage and cottage.visible, "in the street the cottage built ahead is the one shown")
	lid_sits(window, window.space_root(COTTAGE), "walked up to,")
	window.settle_now()
	lid_sits(window, window.space_root(COTTAGE), "once the street is whole,")
	window.refresh(HALL)
	window.settle_now()
	window.refresh(DOOR)
	window.settle_now()
	lid_sits(window, window.space_root(COTTAGE), "back from the hall,")
	root.remove_child(window)
	window.free()

func half_built_ahead(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_in(catalogue, overlay, HALL)
	var street: FrameCache.Entry = reach_the_street(window)
	while not street.state.space_roots.has(COTTAGE) and window.local_spaces.build_space_ahead():
		pass
	var cottage: LocalSpaceRoot = street.state.space_roots.get(COTTAGE)
	check(cottage != null and cottage.roofs.is_empty() and cottage.lids_waiting.size() == 1 and window.local_spaces.lids_ahead(), "the cottage is built ahead, its lid still to come")
	window.refresh(DEN)
	window.settle_now()
	check(window.active_frame == DEN_SPACE and not window.local_spaces.lids_ahead() and cottage != null and cottage.lids_waiting.size() == 1,
		"in another frame the half-built cottage is let go of and keeps its lid waiting")
	window.refresh(DOOR)
	check(cottage != null and window.space_root(COTTAGE) == cottage, "in the street the half-built cottage is taken up again")
	window.settle_now()
	cottage = window.space_root(COTTAGE)
	check(cottage != null and cottage.lids_waiting.is_empty(), "and no lid of it waits once the street is whole")
	lid_sits(window, cottage, "finished in the street,")
	root.remove_child(window)
	window.free()

func measured_on_arrival() -> void:
	arrives_over_walls("")
	arrives_over_walls("soft")

func give_walls(view: MapRoomView) -> void:
	var walled: Array[Dictionary] = []
	for side: int in range(4):
		walled.append(RoomBuild.side(view, side).merged({"top": WALL}, true))
	view.bake_sides = walled

func arrives_over_walls(grid: String) -> void:
	var when: String = "on arrival%s" % (" with the grid changed" if not grid.is_empty() else "")
	var catalogue := made_up_map()
	var overlay := MapOverlay.new()
	bake_made_up(catalogue, overlay)
	var window := window_in(catalogue, overlay, HALL)
	var street: FrameCache.Entry = reach_the_street(window)
	while window.local_spaces.build_space_ahead(true):
		pass
	var ahead: LocalSpaceRoot = street.state.space_roots.get(COTTAGE)
	check(ahead != null and ahead.roofs.size() == 1, "%s: the plain cottage has its lid built ahead" % when)
	for room: String in [KITCHEN, BEDROOM]:
		var view: MapRoomView = street.state.resting.get(room)
		check(view != null and view.wall_shells.size() >= 4, "%s: room %s is built ahead with its four sides" % [when, room])
		if view != null:
			give_walls(view)
	if not grid.is_empty():
		window.grid_mode = grid
	window.refresh(DOOR)
	var cottage: LocalSpaceRoot = window.space_root(COTTAGE)
	check(cottage != null and cottage == ahead and cottage.roofs.size() == 1, "%s: the cottage built ahead is the one shown" % when)
	if cottage != null and cottage.roofs.size() == 1:
		eave_on_walls(window, cottage.roofs.values()[0], when)
	root.remove_child(window)
	window.free()

func eave_on_walls(window: MapWindow, lid: MapRoof, when: String) -> void:
	var top: float = 0.0
	for room: String in [KITCHEN, BEDROOM]:
		var view: MapRoomView = window.views.get(room)
		check(view != null and room in lid.rooms, "%s: room %s stands under the lid" % [when, room])
		for side: int in range(4 if view != null else 0):
			top = maxf(top, lid.wall_top(view, side))
	check(top > 0.0 and absf(top - MapRoof.eave_height()) > NEAR, "%s: the walls are measured and not of the default height: %.3f" % [when, top])
	check(absf(lid.base - top) < NEAR, "%s: the lid's eave stands at its walls' tops: %.3f, %.3f" % [when, lid.base, top])
