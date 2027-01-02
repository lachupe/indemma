class_name Walker
extends RefCounted


var ports: Contexts
var camera_controller: CameraController
var room_scale: float = 1.0

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

const PLAYER_INSET: float = 3.0
const DOORS_IN_LINE: float = 1.0

func room_water(id: String) -> String:
	if ports.map.window().views.has(id) and (ports.map.window().views[id] as MapRoomView).bridge:
		return ""
	var kind: String = BakedRooms.word(ports.map.catalogue(), id, "water_kind")
	var ground: GroundHeight = ports.map.catalogue().layout.ground if ports.map.catalogue().layout != null else null
	if BakedRooms.flag(ports.map.catalogue(), id, "waded") or (ground != null and ground.waded(id)):
		return ""
	if kind == "swim" and not LandRead.under_bridge(ports.map.catalogue().layout, id).is_empty():
		return "float"
	return kind

func water_at(id: String, at: Vector3) -> String:
	var kind: String = room_water(id)
	if kind != "swim" and kind != "float":
		return kind
	var surface: Dictionary = ground_field().surface(at.x, at.z, at.y)
	if str(surface.get("room", "")) != id:
		return kind
	match str(surface["kind"]):
		GroundField.OPEN:
			return "swim"
		GroundField.UNDER_DECK:
			return "float"
	return ""

var _figures := FigureWalk.new()

func ground_field() -> GroundField:
	var field := _figures.walk_field(ports.map.catalogue(), ports.map.window(), land)
	field.top = top_of(ports.body_view.body_room)
	return field

var _top: ModelTop = null
var _top_asked: Array = []

func top_of(id: String) -> ModelTop:
	var window: MapWindow = ports.map.window()
	if window == null:
		return null
	var asked: Array = [id, window.catalogue, window.active_frame, window.origin]
	if asked != _top_asked:
		_top_asked = asked
		_top = ModelTop.atop(window.catalogue, id, window.active_frame, window.origin)
	return _top

func climbs_of(id: String) -> Array[ModelTop]:
	var window: MapWindow = ports.map.window()
	var none: Array[ModelTop] = []
	return ModelTop.climbs(window.catalogue, id, window.active_frame, window.origin) if window != null else none

static func feet_of(figure: EntityView) -> Vector3:
	return RoomOccupants.mover(figure).position

func climb_held(figure: EntityView, id: String) -> ModelTop:
	var tops: Array[ModelTop] = climbs_of(id)
	for top: ModelTop in climbs_of(id):
		tops.append_array(climbs_of(top.other(id)))
	for top: ModelTop in tops:
		if ModelTop.on_climb(top.route(top.foot, top.room), feet_of(figure)) > 0:
			return top
	return null

func climb_left(figure: EntityView, strides: PackedStringArray, from: String) -> ModelTop:
	var at: int = stride_at(figure, strides, from)
	if at >= 0:
		for k: int in range(strides.size() - 2, at - 1, -1):
			if k % 2 == 1 and not climb_between(strides[k - 1], strides[k + 1]).is_empty():
				return ModelTop.joining(climbs_of(strides[k + 1]), strides[k - 1], strides[k + 1])
	return climb_held(figure, from)

func climb_between(from: String, to: String) -> PackedVector3Array:
	var top := ModelTop.joining(climbs_of(to), from, to)
	return top.route(from, to) if top != null else PackedVector3Array()

func climb_ahead(strides: PackedStringArray, at: int) -> bool:
	for k: int in range(at, strides.size() - 1):
		if k % 2 == 1 and not climb_between(strides[k - 1], strides[k + 1]).is_empty():
			return true
	return false

func crowd_view(id: String) -> MapRoomView:
	return ports.map.window().view_of(id) if top_of(id) == null else null

func seated(id: String, at: Vector3) -> Vector3:
	var top := top_of(id)
	if top == null:
		return at
	return top.on_top(hold_on_floor(id, top.spot() + at - ports.map.window().center(id)))

func drawn_field() -> GroundField:
	return _figures.drawn(ports.map.catalogue(), ports.map.window(), land_now)

var _water_steps: Dictionary[int, int] = {}
var _path_waters: Dictionary[int, Array] = {}
func body_water(figure: EntityView, id: String, seconds: float) -> void:
	var stop: Vector3 = figure.target_position
	if figure.get_parent() is Node3D:
		stop = (figure.get_parent() as Node3D).global_transform * stop
	var kind: String = water_at(id, stop)
	var key: int = figure.get_instance_id()
	_water_steps[key] = TypedRead.int_of(_water_steps, key) + 1
	var step: int = _water_steps[key]
	var along: Array = _path_waters.get(key, [])
	_path_waters.erase(key)
	if seconds > 0.02 and not along.is_empty():
		var changes: Array = along.duplicate()
		var last_change: Array = changes[changes.size() - 1]
		changes[changes.size() - 1] = [TypedRead.num_of(last_change[0]), kind]
		for change: Array in changes:
			var water: String = change[1]
			if TypedRead.num_of(change[0]) <= 0.02:
				figure.set_water(water)
				continue
			Later.after(figure, TypedRead.num_of(change[0]), func() -> void:
				if TypedRead.int_of(_water_steps, key) == step:
					figure.set_water(water))
		return
	if seconds <= 0.02 or kind == figure.water:
		figure.set_water(kind)
		return
	Later.after(figure, seconds * 0.5, func() -> void:
		if TypedRead.int_of(_water_steps, key) == step:
			figure.set_water(kind))

func floor_rect(id: String) -> Rect2:
	var top := top_of(id)
	if top != null:
		return top.rect()
	var placed: Transform3D = ports.map.window().placement(id)
	var cell: Rect2 = WholeHouse.floor_in(ports.map.catalogue(), id, RoomOccupants.floor_rect_of(placed), placed)
	var view: MapRoomView = ports.map.window().view_of(id)
	var deck: Node3D = DeckArms.deck_of(view)
	if deck == null:
		return cell
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var at: Vector3 = deck.global_transform * Vector3(corner.x, 0.0, corner.y)
		low = low.min(Vector2(at.x, at.z))
		high = high.max(Vector2(at.x, at.z))
	var on_deck: Rect2 = cell.intersection(Rect2(low, high - low))
	return on_deck if on_deck.has_area() else cell

const ITEMS_IN: float = 0.4

func hold_on_floor(id: String, at: Vector3) -> Vector3:
	var rect: Rect2 = floor_rect(id)
	if not rect.has_area():
		return at
	var inset: float = ITEMS_IN * PlayScale.figure(ports.map.window(), id)
	var middle: Vector2 = rect.get_center()
	var half: Vector2 = (rect.size * 0.5 - Vector2.ONE * inset).max(Vector2.ZERO)
	return Vector3(clampf(at.x, middle.x - half.x, middle.x + half.x), at.y, clampf(at.z, middle.y - half.y, middle.y + half.y))

func crowd_look() -> Vector3:
	if ports.body.first_person() and not ports.body_view.peeking:
		return camera_controller.fps_forward()
	return Vector3(-sin(ports.body.rig.yaw), 0.0, -cos(ports.body.rig.yaw))

func doors_of(id: String) -> Dictionary:
	var result: Dictionary = {}
	var view: MapRoomView = ports.map.window().view_of(id)
	for side: int in range(Grid.SIDES.size()):
		result[Grid.SIDES[side]] = ports.map.window().in_room(id, walk_out_local(id, side, view))
	if ports.map.catalogue() != null and ports.map.catalogue().layout.has_elevation():
		for direction: String in result.keys():
			var door: Vector3 = result[direction]
			door.y = ports.map.window().shaped.surface_at(door, door.y)
			result[direction] = door
	var anchors: Dictionary = ports.map.window().places(id)
	for direction: String in ["up", "down"]:
		if anchors.has("exit:" + direction):
			result[direction] = stair_point(id, direction)
	return result

func drawn_opening(id: String, side: int) -> Vector3:
	for space: LocalSpaceRoot in ports.map.window().local_spaces.space_roots.values():
		var mouth: Dictionary = space.get_meta(ModelFooting.DRAWN_OPENING, {})
		if not mouth.is_empty() and mouth["room"] == id and mouth["side"] == side:
			var at: Vector3 = mouth["at"]
			return at
	return Vector3.INF

static func footprint_front(layout: MapLayout, id: String, side: int) -> Vector3:
	var near: float = RoomExits.front_reach(layout, id, side)
	return Vector3.INF if near == INF else RectIndex.side_normal(side) * minf(near, RoomOccupants.ENTRY_RADIUS)

func crossing_door(id: String, side: int) -> Vector3:
	var door: Vector3 = SidePieces.opened_door(ports.map.catalogue(), id, side)
	var stood: Vector3 = way_opening(id, side, ports.map.window().view_of(id))
	if stood == Vector3.INF:
		return door
	var normal: Vector3 = RectIndex.side_normal(side)
	return stood + normal * (door - stood).dot(normal)

func way_opening(id: String, side: int, view: MapRoomView) -> Vector3:
	if WayRecords.side_concealed(ports.map.catalogue(), id, Grid.SIDES[side]):
		return Vector3.INF
	return own_opening(id, side, view)

func own_opening(id: String, side: int, view: MapRoomView) -> Vector3:
	var stood: Vector3 = drawn_opening(id, side)
	if ports.map.catalogue() == null:
		return stood
	var front: Vector3 = footprint_front(ports.map.catalogue().layout, id, side)
	var normal: Vector3 = RectIndex.side_normal(side)
	if front == Vector3.INF or (stood != Vector3.INF and stood.dot(normal) <= front.dot(normal)):
		return stood
	if stood == Vector3.INF:
		return front + door_across(id, side, view)
	return stood + normal * (front - stood).dot(normal)

func door_across(id: String, side: int, view: MapRoomView) -> Vector3:
	var door: Vector3 = SidePieces.opened_door(ports.map.catalogue(), id, side) if ports.map.catalogue() != null and ports.map.catalogue().room_table.has(id) \
		else RectIndex.side_normal(side) * Grid.SIZE * 0.5
	var middle: Vector3 = WayObject.middle_of(view, side) if view != null else Vector3.INF
	if middle != Vector3.INF:
		door = middle
	var normal: Vector3 = RectIndex.side_normal(side)
	var along: Vector3 = door - normal * door.dot(normal)
	along.y = 0.0
	return along

func walk_out_local(id: String, side: int, view: MapRoomView) -> Vector3:
	var stood: Vector3 = way_opening(id, side, view)
	if stood != Vector3.INF:
		return stood
	return door_across(id, side, view) + RectIndex.side_normal(side) * WholeHouse.entry_reach(ports.map.catalogue(), id, side, RoomOccupants.ENTRY_RADIUS)

func step_way(from: String, to: String, walked: String = "") -> String:
	if ports.map.catalogue() == null or from.is_empty() or not ports.map.catalogue().room_table.has(from):
		return ""
	var over: String = roof_way(from, to)
	if not over.is_empty():
		return over
	var crossing: Dictionary = RectIndex.crossing(ports.map.catalogue().layout, from, to) if ports.map.catalogue().room_table.has(to) else {}
	if not crossing.is_empty():
		if TypedRead.flag(crossing, "jump"):
			return ""
		for direction: String in ports.map.catalogue().room_table.exits(from):
			if not to in ports.map.catalogue().room_table.leads(from, direction):
				continue
			var flags: Array = ports.map.catalogue().room_table.exit_of(from, direction)["flags"]
			if "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags:
				continue
			return "enter" if TypedRead.flag(crossing, "entering") else "leave"
		return ""
	if walked in PATH_WAYS and ports.map.catalogue().room_table.has(to) and to in ports.map.catalogue().room_table.leads(from, walked):
		return walked_way(from, to, walked)
	var met: String = meeting_side(from, to)
	if not met.is_empty():
		return met
	var along: String = path_way(from, to)
	if not along.is_empty():
		return along
	for direction: String in ["up", "down"]:
		if not to in ports.map.catalogue().room_table.leads(from, direction):
			continue
		var flags: Array = ports.map.catalogue().room_table.exit_of(from, direction)["flags"]
		if not ("SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags) or paired_special(from, direction, to):
			return direction
	return passage_way(from, to)

func walked_way(from: String, to: String, walked: String) -> String:
	if not path_way(from, to, walked).is_empty():
		return walked
	var flags: Array = ports.map.catalogue().room_table.exit_of(from, walked)["flags"]
	if "RANDOM" in flags or "FALL" in flags:
		return ""
	var side: int = Grid.SIDES.find(walked)
	if side >= 0:
		if RectIndex.adjacent(ports.map.catalogue().layout, from, to, side):
			return walked
		var met: String = meeting_side(from, to)
		if not met.is_empty():
			return met
	if "SPECIAL" in flags:
		return walked if side < 0 and paired_special(from, walked, to) else ""
	return walked if side < 0 or FarWays.inside(ports.map.catalogue().layout, from, to) else ""

func paired_special(from: String, direction: String, to: String) -> bool:
	var flags: Array = ports.map.catalogue().room_table.exit_of(from, direction)["flags"]
	if not "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags or not ports.map.catalogue().room_table.has(to):
		return false
	var back: String = "down" if direction == "up" else "up"
	var exits_to: Dictionary = ports.map.catalogue().room_table.exits(to)
	var entry: Dictionary = TypedRead.dict(exits_to, back)
	return from in ports.map.catalogue().room_table.leads(to, back) and not "RANDOM" in entry.get("flags", []) \
		and not "FALL" in entry.get("flags", [])

func passage_way(from: String, to: String) -> String:
	if not ports.map.catalogue().room_table.has(to) or not FarWays.inside(ports.map.catalogue().layout, from, to):
		return ""
	for direction: String in Grid.SIDES:
		if not to in ports.map.catalogue().room_table.leads(from, direction):
			continue
		var flags: Array = ports.map.catalogue().room_table.exit_of(from, direction)["flags"]
		if not ("SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags):
			return direction
	return ""

func roof_way(from: String, to: String) -> String:
	var catalogue := ports.map.catalogue()
	if RoofWalk.of(catalogue, from) == null or RoofWalk.of(catalogue, to) == null:
		return ""
	for direction: String in catalogue.room_table.exits(from):
		if to not in catalogue.room_table.leads(from, direction):
			continue
		var flags: Array = catalogue.room_table.exit_of(from, direction)["flags"]
		if not ("FALL" in flags or "RANDOM" in flags or "SPECIAL" in flags):
			return direction
	return ""

func roof_route(from: String, to: String) -> PackedVector3Array:
	var window := ports.map.window()
	if window == null or roof_way(from, to).is_empty():
		return PackedVector3Array()
	var catalogue := ports.map.catalogue()
	return RoofWalk.route(RoofWalk.of(catalogue, from), RoofWalk.of(catalogue, to), window.center(from), window.center(to))

func path_in_one_room(id: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	return ground_path(start, goal) if open_floor(id).is_empty() else path_on_floor(id, start, goal)

func path_within(id: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	return path_in_one_room(id, start, goal) if top_of(id) == null else PackedVector3Array([goal])

func climb_model(figure: EntityView, strides: PackedStringArray, from: String, to: String, duration: float) -> Vector3:
	var chain: PackedStringArray = strides_over_climb(figure, strides, from, to)
	figure.set_meta(STRIDES, chain)
	return follow_strides(figure, chain, maxi(place_on(feet_of(figure), chain), 0), player_spot(to, ""), duration)

func strides_over_climb(figure: EntityView, strides: PackedStringArray, from: String, to: String) -> PackedStringArray:
	var step := PackedStringArray([from, CLIMBED, to])
	var at: int = stride_at(figure, strides, from)
	if at >= 0:
		if strides.size() < 3 or strides[-3] != to or climb_between(to, from).is_empty():
			return strides.slice(at - at % 2) + PackedStringArray([CLIMBED, to])
		return strides.slice(at - at % 2, strides.size() - 2) if at < strides.size() - 2 else step
	if place_on(feet_of(figure), step) == 0:
		for top: ModelTop in climbs_of(from):
			if on_way_up_or_down(top.route(top.other(from), from), feet_of(figure)) >= 0:
				return PackedStringArray([top.other(from), CLIMBED]) + step
	return step

func follow_strides(figure: EntityView, strides: PackedStringArray, at: int, goal: Vector3, duration: float) -> Vector3:
	var towards: Vector3 = facing_of(figure)
	var climbs: int = 0
	var winding: int = 0
	for k: int in range(at, strides.size() - 1):
		var climb := climb_between(strides[k - 1], strides[k + 1]) if k % 2 == 1 else PackedVector3Array()
		if climb.is_empty():
			continue
		var upper: String = strides[k - 1] if climb[-1].y < climb[0].y else strides[k + 1]
		climbs += 1
		winding += int(top_of(upper) == null or not open_floor(strides[k - 1]).is_empty() or not open_floor(strides[k + 1]).is_empty())
		towards = RectIndex.flat(climb[-1] - climb[0])
	return climb_along(figure, path_of_strides(strides, at, feet_of(figure), goal), towards, strides[-1], duration, climbs == 0 or winding > 0)

func path_of_strides(strides: PackedStringArray, at: int, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var path := PackedVector3Array()
	var room: int = at
	if at % 2 == 1:
		path.append_array(ModelTop.rest_of(climb_between(strides[at - 1], strides[at + 1]), start))
		start = path[-1]
		room = at + 1
	while room < strides.size():
		var last: int = room
		var climb := PackedVector3Array()
		while last + 2 < strides.size() and climb.is_empty():
			climb = climb_between(strides[last], strides[last + 2])
			if climb.is_empty():
				last += 2
		path.append_array(path_over_rooms(strides.slice(room, last + 1), start, goal if climb.is_empty() else climb[0]))
		path.append_array(climb)
		start = path[-1]
		room = last + 2
	return path

func path_over_rooms(chain: PackedStringArray, start: Vector3, goal: Vector3) -> PackedVector3Array:
	if chain.size() == 1:
		return path_within(chain[0], start, goal)
	var floored: FloorWalk = walk_on_floors(chain, start, goal)
	if floored != null:
		floored.stops.append(goal)
		return floored.stops
	var path := PackedVector3Array()
	for stop: Vector3 in walk_over(chain, start, goal).stops + PackedVector3Array([goal]):
		path.append_array(ground_path(start, stop))
		start = stop
	return path

static func on_way_up_or_down(climb: PackedVector3Array, at: Vector3) -> int:
	var joined: int = ModelTop.on_climb(climb, at)
	return joined if joined < climb.size() - 1 else -1

func climb_along(figure: EntityView, path: PackedVector3Array, towards: Vector3, to: String, duration: float, turning: bool) -> Vector3:
	var walked: float = 0.0
	var at := feet_of(figure)
	var headings: Array[Vector3] = []
	var reached: Array[float] = []
	for point: Vector3 in path:
		walked += at.distance_to(point)
		var heading: Vector3 = RectIndex.flat(point - at, false)
		if headings.is_empty() or (heading.length() >= 0.01 and headings[-1].angle_to(heading) > SAME_HEADING):
			headings.append(heading if heading.length() >= 0.01 else towards)
			reached.append(walked)
		else:
			reached[-1] = walked
		at = point
	var seconds := path_seconds(walked, duration)
	size_at_door(figure, to, seconds)
	if turning:
		turn_along(figure, headings, reached, seconds, path[-1])
	else:
		figure.face_towards(towards)
	figure.move_path(path, seconds)
	if turning:
		return walked_facing(figure, headings)
	return walked_facing(figure, [towards])

const TURN_STEP: StringName = &"turn_step"

func turn_along(figure: EntityView, headings: Array[Vector3], reached: Array[float], seconds: float, goal: Vector3) -> void:
	var step: int = TypedRead.int_val(figure.get_meta(TURN_STEP, 0)) + 1
	figure.set_meta(TURN_STEP, step)
	var first: int = 0
	while first < headings.size() - 1 and headings[first].length() < 0.01:
		first += 1
	figure.face_towards(headings[first])
	for k: int in range(first + 1, headings.size()):
		var heading: Vector3 = headings[k]
		if heading.length() < 0.01:
			continue
		# A turn is over by the next one: on a winding stair, whose corners come quicker than TURN_SECONDS, the figure fell behind its way.
		var leg: float = seconds * (reached[k] - reached[k - 1]) / maxf(reached[-1], 0.001)
		Later.after(figure, seconds * reached[k - 1] / maxf(reached[-1], 0.001), func() -> void:
			if RoomOccupants.mover(figure).target_position == goal and TypedRead.int_val(figure.get_meta(TURN_STEP, 0)) == step:
				figure.face_towards(heading, minf(leg, EntityView.TURN_SECONDS)))

func walk_into(figure: EntityView, from: String, to: String, duration: float, walked: String = "") -> Vector3:
	settle_size(figure)
	var strides: PackedStringArray = strides_of(figure)
	figure.remove_meta(STRIDES)
	var ridge := roof_route(from, to)
	if not ridge.is_empty():
		var ahead := RectIndex.flat(ridge[-1] - figure.position)
		figure.face_towards(ahead)
		figure.move_path(ridge, duration)
		return walked_facing(figure, [ahead])
	if not climb_between(from, to).is_empty():
		return climb_model(figure, strides, from, to, duration)
	var left := climb_left(figure, strides, from)
	if left != null:
		figure.snap(left.route(left.foot, left.room)[0] if from == left.foot and not open_floor(from).is_empty() else player_spot(from, ""))
	var way: String = step_way(from, to, walked)
	if way == "enter" or way == "leave":
		var arrive: String = arrival_side(from, to)
		var spot: Vector3 = player_spot(to, arrive)
		figure.snap(spot)
		size_at_door(figure, to, 0.0)
		var side: int = Grid.SIDES.find(arrive)
		var inward: Vector3 = ports.map.window().center(to) - spot
		if side >= 0:
			var offset: Vector3i = Grid.OFFSETS[side]
			inward = -Vector3(float(offset.x), 0.0, -float(offset.y))
		var entered: Vector3 = walked_facing(figure, [inward])
		figure.face_towards(entered, 0.0)
		return entered
	var back: String = FarWays.way_back(ports.map.catalogue(), from, way, to)
	var goal: Vector3 = player_spot(to, back)
	if way.is_empty():
		figure.snap(goal)
		size_at_door(figure, to, 0.0)
		return facing_of(figure)
	var path: PathRecord = path_record(from, to, way)
	if path != null:
		return walk_path(figure, path, from, duration)
	if back == "up" or back == "down":
		size_at_door(figure, to, 0.0)
		return come_out_of_way(figure, to, back, goal, duration)
	var layout: MapLayout = ports.map.catalogue().layout
	if back != BakedRooms.opposite(way) or FarWays.leaves_storey(layout, from, way, to) or FarWays.apart(layout, from, way, to):
		var arrive: String = back if back != BakedRooms.opposite(way) else FarWays.arrival(ports.map.catalogue(), from, way, to)
		goal = player_spot(to, arrive)
		var door: Vector3 = doors_of(to).get(arrive, goal)
		figure.snap(door)
		size_at_door(figure, to, 0.0)
		var inward: Vector3 = goal - door
		inward.y = 0.0
		var inside: FloorWalk = inside_walk(to, door, goal)
		if inside != null:
			if not inside.stops.is_empty():
				figure.face_towards(RectIndex.flat(inside.stops[0] - door), 0.0)
			return walk_through(figure, inside.stops, goal, duration, to, to, inside)
		if not WalkRound.between(ports.map.window(), to, to, door, goal).is_empty():
			return walk_through(figure, PackedVector3Array(), goal, duration, to, to)
		figure.face_towards(inward, 0.0)
		figure.move_path(ground_path(door, goal), duration)
		return walked_facing(figure, [inward])
	var doors: PackedVector3Array = city_stops(from, to)
	if doors.is_empty():
		var chain: PackedStringArray = strides_on(figure, strides, from, way, to)
		figure.set_meta(STRIDES, chain)
		var floored: FloorWalk = walk_on_floors(chain, figure.position, goal)
		if floored != null:
			return walk_through(figure, floored.stops, goal, duration, from, to, floored)
		doors = road_stops(from, to, way, figure.position, goal)
	if doors.is_empty():
		doors = doorways(from, to, way, figure.position, goal)
	if not doors.is_empty():
		return walk_through(figure, doors, goal, duration, from, to)
	if not WalkRound.between(ports.map.window(), from, to, figure.position, goal).is_empty():
		size_at_door(figure, to, duration * side_crossed(from, way, figure.position, goal))
		return walk_through(figure, doors, goal, duration, from, to)
	var towards: Vector3 = goal - figure.position
	towards.y = 0.0
	figure.face_towards(towards)
	size_at_door(figure, to, duration * side_crossed(from, way, figure.position, goal))
	figure.move_path(ground_path(figure.position, goal), duration)
	return walked_facing(figure, [towards])

const SAME_HEADING: float = 0.05
const STRIDES: StringName = &"floor_strides"
const CLIMBED: String = "climb"

class FloorWalk extends RefCounted:
	var stops := PackedVector3Array()
	var rooms := PackedStringArray()
	var gate: int = -1
	var entry: int = -1

	func add(stop: Vector3, room: String) -> void:
		stops.append(stop)
		rooms.append(room)

	func go_on(walk: FloorWalk, count: int) -> void:
		gate = stops.size() + walk.gate
		stops.append_array(walk.stops.slice(0, count))
		rooms.append_array(walk.rooms.slice(0, count))

func walk_on_floors(chain: PackedStringArray, start: Vector3, goal: Vector3) -> FloorWalk:
	var open: bool = false
	for at: int in range(0, chain.size(), 2):
		open = open or not open_floor(chain[at]).is_empty()
	return walk_over(chain, start, goal) if open and chain.size() >= 3 else null

func walk_over(chain: PackedStringArray, start: Vector3, goal: Vector3) -> FloorWalk:
	var found := FloorWalk.new()
	for at: int in range(0, chain.size() - 2, 2):
		var last: bool = at == chain.size() - 3
		var next: FloorWalk = floor_walk(chain[at], chain[at + 2], chain[at + 1], start, goal)
		if next == null:
			next = ordinary_walk(chain[at], chain[at + 2], chain[at + 1], start, goal if last else player_spot(chain[at + 2], BakedRooms.opposite(chain[at + 1])))
		found.go_on(next, next.stops.size() if last else next.entry + 1)
		start = found.stops[-1]
	return found

func ordinary_walk(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> FloorWalk:
	var found := FloorWalk.new()
	var stops: PackedVector3Array = road_stops(from, to, way, start, goal)
	if stops.is_empty():
		stops = doorways(from, to, way, start, goal)
	if stops.is_empty():
		var crossed: Vector2 = flat_at(start.lerp(goal, side_crossed(from, way, start, goal)))
		step_over(found, from, to, crossed, crossed)
		return found
	found.gate = 0
	for k: int in stops.size():
		if in_square(from, stops[k]):
			found.gate = k
	for k: int in stops.size():
		found.add(stops[k], from if k <= found.gate else to)
	found.entry = stops.size() - 1
	return found

func step_over(walk: FloorWalk, from: String, to: String, out: Vector2, into: Vector2) -> void:
	walk.gate = walk.stops.size()
	walk.add(floor_point(from, out), from)
	var landed: Vector3 = floor_point(to, into)
	if landed.distance_to(walk.stops[-1]) > FloorRoute.SAME:
		walk.add(landed, to)
	walk.entry = walk.stops.size() - 1

func floor_point(id: String, at: Vector2) -> Vector3:
	var placed: Transform3D = ports.map.window().placement(id)
	var point := Vector3(at.x, placed.origin.y, at.y)
	point.y += ports.map.catalogue().layout.ground.drawn_floor(id, placed.affine_inverse() * point)
	return on_drawn_ground(point, id)

func stride_at(figure: EntityView, strides: PackedStringArray, into: String) -> int:
	if strides.is_empty() or strides[-1] != into or not RoomOccupants.mover(figure).moving():
		return -1
	return place_on(feet_of(figure), strides)

func place_on(point: Vector3, strides: PackedStringArray) -> int:
	if climb_ahead(strides, 0):
		return place_by_climbs(point, strides)
	for at: int in range(strides.size() - 1, -1, -2):
		if in_square(strides[at], point):
			return at
	return -1

func place_by_climbs(point: Vector3, strides: PackedStringArray) -> int:
	for at: int in range(strides.size() - 2, 0, -2):
		if on_way_up_or_down(climb_between(strides[at - 1], strides[at + 1]), point) >= 0:
			return at
	var found: int = 0
	var least: float = INF
	for at: int in range(strides.size() - 1, -1, -2):
		var away: float = maxf(storey_off(point, strides, at), ModelTop.ON_CLIMB)
		if not in_square(strides[at], point):
			away += ModelTop.ON_CLIMB * 0.5
		if away < least:
			found = at
			least = away
	return found

func storey_off(point: Vector3, strides: PackedStringArray, at: int) -> float:
	var off: float = INF
	if in_square(strides[at], point) and top_of(strides[at]) == null:
		off = absf(point.y - floor_point(strides[at], flat_at(point)).y)
	var ends := PackedVector3Array()
	if at >= 2:
		ends.append_array(climb_between(strides[at - 2], strides[at]).slice(-1))
	if at + 2 < strides.size():
		ends.append_array(climb_between(strides[at], strides[at + 2]).slice(0, 1))
	for end: Vector3 in ends:
		off = minf(off, absf(point.y - end.y))
	return off

func strides_on(figure: EntityView, strides: PackedStringArray, from: String, way: String, to: String) -> PackedStringArray:
	var at: int = stride_at(figure, strides, from)
	var left: PackedStringArray = strides.slice(at) if at >= 0 else PackedStringArray([from])
	left.append_array(PackedStringArray([way, to]))
	return left

func strides_of(figure: EntityView) -> PackedStringArray:
	return figure.get_meta(STRIDES, PackedStringArray())

func in_square(id: String, point: Vector3) -> bool:
	if not ports.map.catalogue().room_table.has(id):
		return false
	var local: Vector3 = ports.map.window().placement(id).affine_inverse() * point
	return maxf(absf(local.x), absf(local.z)) < Grid.SIZE * 0.5

func floor_walk(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> FloorWalk:
	var catalogue: MapCatalogue = ports.map.catalogue()
	var side: int = Grid.SIDES.find(way)
	if side < 0 or not catalogue.room_table.has(from) or not catalogue.room_table.has(to) \
			or catalogue.layout.frame_of(from) != catalogue.layout.frame_of(to):
		return null
	var leaving: FloorRoute.Floor = floor_drawn_of(from, side)
	var entering: FloorRoute.Floor = floor_drawn_of(to, (side + 2) % 4)
	if leaving.zone.is_empty() and entering.zone.is_empty():
		return null
	var doors: PackedVector3Array = doorways(from, to, way, start, goal)
	var crossing: FloorRoute.Crossing
	if to in catalogue.layout.beside(from, side):
		crossing = FloorRoute.cross(leaving, entering, flat_at(start), flat_at(goal), flat_at(doors[0]) if not doors.is_empty() else Vector2.INF)
	else:
		if doors.is_empty():
			doors.append(ports.map.window().in_room(from, crossing_door(from, side)))
		crossing = FloorRoute.joined(leaving, entering, flat_at(start), flat_at(goal), flat_at(doors[0]), flat_at(doors[-1]))
	var found := FloorWalk.new()
	for k: int in crossing.gate:
		found.add(floor_point(from, crossing.stops[k]), from)
	step_over(found, from, to, crossing.stops[crossing.gate], crossing.stops[crossing.entry])
	for k: int in range(crossing.entry + 1, crossing.stops.size()):
		found.add(floor_point(to, crossing.stops[k]), to)
	return found

func inside_walk(id: String, start: Vector3, goal: Vector3) -> FloorWalk:
	if open_floor(id).is_empty():
		return null
	var found := FloorWalk.new()
	found.stops = stops_on_floor(id, start, goal)
	for stop: Vector3 in found.stops:
		found.rooms.append(id)
	return found

func turns_round(from: String, into: String, floored: FloorWalk, leg: int, start: Vector3, stop: Vector3) -> PackedVector3Array:
	if floored == null:
		return WalkRound.between(ports.map.window(), from, into, start, stop)
	var room: String = floored.rooms[leg] if leg < floored.rooms.size() else into
	if not open_floor(room).is_empty():
		return PackedVector3Array()
	var before: String = floored.rooms[leg - 1] if leg > 0 and open_floor(floored.rooms[leg - 1]).is_empty() else room
	return WalkRound.between(ports.map.window(), before, room, start, stop)

func floor_drawn_of(id: String, side: int) -> FloorRoute.Floor:
	var found := FloorRoute.Floor.new()
	var zone: PackedVector2Array = open_floor(id)
	found.zone = levelled(id, zone)
	for gate: PackedVector2Array in FloorRoute.gates(zone, side):
		found.gates.append(levelled(id, gate))
	return found

func open_floor(id: String) -> PackedVector2Array:
	var window: MapWindow = ports.map.window()
	if ports.map.catalogue() == null or window == null:
		return PackedVector2Array()
	return PeopleFloor.opened_in(ports.map.catalogue(), id, window.view_of(id))

func levelled(id: String, points: PackedVector2Array) -> PackedVector2Array:
	var found := PackedVector2Array()
	for point: Vector2 in points:
		found.append(flat_at(ports.map.window().in_room(id, Vector3(point.x, 0.0, point.y))))
	return found

static func flat_at(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func stops_on_floor(id: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var found := PackedVector3Array()
	for stop: Vector2 in FloorRoute.stops(levelled(id, open_floor(id)), flat_at(start), flat_at(goal)):
		found.append(on_drawn_ground(Vector3(stop.x, goal.y, stop.y), id))
	return found

func aim_again(figure: EntityView, id: String, goal: Vector3, duration: float) -> Vector3:
	var strides: PackedStringArray = strides_of(figure)
	var at: int = stride_at(figure, strides, id)
	if at >= 0 and climb_ahead(strides, at):
		return follow_strides(figure, strides, at, goal, duration)
	figure.move_path(path_in(figure, id, goal), duration)
	return Vector3.ZERO

func path_in(figure: EntityView, id: String, goal: Vector3) -> PackedVector3Array:
	var strides: PackedStringArray = strides_of(figure)
	var at: int = stride_at(figure, strides, id)
	var floored: FloorWalk = walk_on_floors(strides.slice(at), figure.position, goal) if at >= 0 else null
	if floored == null:
		return path_on_floor(id, figure.position, goal)
	floored.stops.append(goal)
	return floored.stops

func path_on_floor(id: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var path: PackedVector3Array = stops_on_floor(id, start, goal)
	path.append(goal)
	return path

func held_on_open_floor(id: String, point: Vector3) -> Vector3:
	var zone: PackedVector2Array = open_floor(id)
	if zone.is_empty():
		return point
	var at: Vector2 = flat_at(ports.map.window().placement(id).affine_inverse() * point)
	var held: Vector2 = FloorRoute.nearest(zone, at, RoomArea.HOLD_MARGIN)
	if held.is_equal_approx(at):
		return point
	var moved: Vector3 = ports.map.window().in_room(id, Vector3(held.x, 0.0, held.y))
	return Vector3(moved.x, point.y, moved.z)

func city_stops(from: String, to: String) -> PackedVector3Array:
	var stops := PackedVector3Array()
	if ports.map.catalogue() == null or not ports.map.catalogue().room_table.has(from) or ports.map.window() == null:
		return stops
	var space := StringName(ports.map.catalogue().layout.frame_of(from))
	var row := MallornFrames.row_of(space)
	if row.is_empty():
		return stops
	var middle := MallornFrames.middle_of(row, ports.map.window().origin)
	for spot: Vector3 in MallornFrames.walk_between(from, to):
		stops.append(middle + spot)
	return stops

const ROAD_WALK_STEP: float = 0.5
const ROAD_WALK_CUT: float = 0.06

func road_stops(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var stops := PackedVector3Array()
	var side: int = Grid.SIDES.find(way)
	if side < 0 or ports.map.catalogue() == null or not ports.map.catalogue().room_table.has(from) or not ports.map.catalogue().room_table.has(to):
		return stops
	var layout: MapLayout = ports.map.catalogue().layout
	if layout.frame_of(from) != layout.frame_of(to) or not to in layout.beside(from, side) \
			or not MapLayout.unit_room(layout, from) or not MapLayout.unit_room(layout, to):
		return stops
	var arrive: int = (side + 2) % 4
	var entering: PackedVector3Array = road_path(to, arrive, true)
	if entering.is_empty():
		return stops
	var there: int = nearest_point(entering, goal)
	var to_widths: Vector4 = road_record_of(to)["widths"]
	if RectIndex.flat(entering[there] - goal, false).length() > to_widths[arrive] * 0.5:
		return stops
	var leaving: PackedVector3Array = road_way_out(from, side, start)
	if leaving.is_empty():
		return stops
	var line := PackedVector3Array([start])
	line.append_array(leaving)
	for k: int in range(1, there):
		line.append(entering[k])
	line.append(goal)
	line = simplified(line, ROAD_WALK_CUT)
	for k: int in range(1, line.size() - 1):
		var point: Vector3 = line[k]
		if layout.has_elevation():
			point.y = ports.map.window().shaped.surface_at(point, point.y)
		stops.append(point)
	return stops

func road_path(id: String, side: int, from_side: bool) -> PackedVector3Array:
	var record: Dictionary = road_record_of(id)
	var record_widths: Vector4 = record.get("widths", Vector4.ZERO)
	if record.is_empty() or record_widths[side] <= 0.0:
		return PackedVector3Array()
	for part: Dictionary in record["parts"]:
		var part_sides: Array = part["sides"]
		if side in part_sides:
			return part_line(id, record, part, side, from_side)
	return PackedVector3Array()

func part_line(id: String, record: Dictionary, part: Dictionary, side: int, from_side: bool) -> PackedVector3Array:
	var points := PackedVector3Array()
	var dims: Vector2 = record["scale"]
	var road_widths: Vector4 = record["widths"]
	var road_styles: Vector4 = record["styles"]
	var road_offsets: Vector4 = record["offsets"]
	var road_reach: Vector2 = record["reach"]
	for at: Vector2 in RoadLines.road_line(part, road_widths, road_styles, road_offsets, road_reach,
			ROAD_WALK_STEP):
		points.append(ports.map.window().in_room(id, Vector3(at.x / dims.x, 0.0, at.y / dims.y)))
	var part_sides: Array = part["sides"]
	if (str(part["kind"]) == "arm" or TypedRead.int_val(part_sides[0]) == side) != from_side:
		points.reverse()
	return points

func road_way_out(id: String, side: int, start: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array()
	var record: Dictionary = road_record_of(id)
	var widths: Vector4 = record.get("widths", Vector4.ZERO)
	if record.is_empty() or widths[side] <= 0.0:
		return way
	var out := PackedVector3Array()
	var own := PackedVector3Array()
	var own_index: int = -1
	var own_off: float = INF
	var own_half: float = 0.0
	var own_out: bool = false
	for part: Dictionary in record["parts"]:
		var sides: Array = part["sides"]
		var leaves: bool = side in sides
		var line: PackedVector3Array = part_line(id, record, part, side if leaves else TypedRead.int_val(sides[0]), false)
		if leaves:
			out = line
		var at: int = nearest_point(line, start)
		var off: float = RectIndex.flat(line[at] - start, false).length()
		if off < own_off:
			own = line
			own_index = at
			own_off = off
			own_out = leaves
			own_half = 0.0
			for road: int in sides:
				own_half = maxf(own_half, widths[road] * 0.5)
	if out.is_empty() or own_off > own_half:
		return way
	if own_out:
		for k: int in range(own_index + 1, out.size()):
			way.append(out[k])
		return way
	var meet_out: int = -1
	var meet_own: int = -1
	var apart: float = INF
	for k: int in range(out.size()):
		var near: int = nearest_point(own, out[k])
		var gap: float = RectIndex.flat(own[near] - out[k], false).length()
		if gap < apart:
			apart = gap
			meet_out = k
			meet_own = near
	if apart > ROAD_WALK_STEP * 2.0:
		return way
	var toward: int = 1 if meet_own >= own_index else -1
	var k: int = own_index + toward
	while k != meet_own + toward and k >= 0 and k < own.size():
		way.append(own[k])
		k += toward
	for after: int in range(meet_out + 1, out.size()):
		way.append(out[after])
	return way

static func nearest_point(points: PackedVector3Array, at: Vector3) -> int:
	var best: int = 0
	var nearest: float = INF
	for k: int in range(points.size()):
		var off: float = Vector2(points[k].x - at.x, points[k].z - at.z).length_squared()
		if off < nearest:
			nearest = off
			best = k
	return best

static func simplified(points: PackedVector3Array, cut: float) -> PackedVector3Array:
	if points.size() < 3:
		return points
	var keep: Array[bool] = []
	keep.resize(points.size())
	keep.fill(false)
	keep[0] = true
	keep[points.size() - 1] = true
	var spans: Array[Vector2i] = [Vector2i(0, points.size() - 1)]
	while not spans.is_empty():
		var span: Vector2i = spans.pop_back()
		var a := Vector2(points[span.x].x, points[span.x].z)
		var b := Vector2(points[span.y].x, points[span.y].z)
		var worst: float = cut
		var at: int = -1
		for k: int in range(span.x + 1, span.y):
			var point := Vector2(points[k].x, points[k].z)
			var off: float = Geometry2D.get_closest_point_to_segment(point, a, b).distance_to(point)
			if off > worst:
				worst = off
				at = k
		if at >= 0:
			keep[at] = true
			spans.append(Vector2i(span.x, at))
			spans.append(Vector2i(at, span.y))
	var result := PackedVector3Array()
	for k: int in range(points.size()):
		if keep[k]:
			result.append(points[k])
	return result

func doorways(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var doors := PackedVector3Array()
	var layout: MapLayout = ports.map.catalogue().layout
	var side: int = Grid.SIDES.find(way)
	if side < 0 or not ports.map.catalogue().room_table.has(from) or layout.frame_of(from) != layout.frame_of(to):
		return doors
	if to in layout.beside(from, side):
		if MapLayout.unit_room(layout, from) and MapLayout.unit_room(layout, to):
			var view: MapRoomView = ports.map.window().views.get(from)
			if view == null or not view.road_data.has(Grid.SIDES[side]):
				return doors
		var crossing: Vector2 = RectIndex.way_crossing(layout, from, to)
		if is_nan(crossing.x):
			return doors
		var point := Vector3((crossing.x - ports.map.window().origin.x) * Grid.SIZE, (start.y + goal.y) * 0.5,
			-(crossing.y - ports.map.window().origin.y) * Grid.SIZE)
		var catalogue := ports.map.catalogue()
		if WayRecords.ours(catalogue) and TypedRead.flag(WayRecords.side_row(catalogue, from, way), "on_bank"):
			var bank := ports.map.window().in_room(from, SidePieces.opened_door(catalogue, from, side))
			bank.y = point.y
			doors.append(bank)
			return doors
		var line: Vector3 = RectIndex.flat(goal - start, false)
		var along: float = clampf(RectIndex.flat(point - start, false).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
		if RectIndex.flat(point - (start + line * along), false).length() > DOORS_IN_LINE:
			if layout.storey_of(from) != layout.storey_of(to) and FarWays.inside(layout, from, to) and not FarWays.leaves_storey(layout, from, way, to):
				var placed := ports.map.window().placement(from)
				point.y = placed.origin.y + layout.ground.drawn_floor(from, placed.affine_inverse() * point)
			elif layout.has_elevation():
				point.y = ports.map.window().shaped.surface_at(point, point.y)
			doors.append(point)
		return doors
	if layout.space_of(from) == layout.space_of(to):
		return doors
	var arrive: int = (side + 2) % 4
	var leave: Vector3 = ports.map.window().in_room(from, crossing_door(from, side))
	var enter: Vector3 = ports.map.window().in_room(to, crossing_door(to, arrive))
	if RectIndex.flat(enter - leave, false).length() < DOORS_IN_LINE:
		return doors
	var out: Vector3 = RectIndex.flat(ports.map.window().placement(from).basis * RectIndex.side_normal(side))
	var facing: float = RectIndex.flat(ports.map.window().placement(to).basis * RectIndex.side_normal(arrive)).dot(-out)
	if on_the_way(leave, start, goal, out):
		doors.append(leave)
	if on_the_way(enter, start, goal, out) and facing >= MapLayout.WALK_FACING:
		doors.append(enter)
	if doors.size() == 2 and (enter - leave).dot(out) < 0.0:
		doors.reverse()
	if layout.has_elevation():
		for k: int in range(doors.size()):
			var door: Vector3 = doors[k]
			door.y = ports.map.window().shaped.surface_at(door, door.y)
			doors[k] = door
	return doors

static func on_the_way(door: Vector3, start: Vector3, goal: Vector3, out: Vector3) -> bool:
	return (door - start).dot(out) > -0.05 and (goal - door).dot(out) > -0.05

func walk_through(figure: EntityView, doors: PackedVector3Array, goal: Vector3, duration: float, from: String, into: String,
		floored: FloorWalk = null) -> Vector3:
	var stops := PackedVector3Array()
	var door_stops: Array[int] = []
	var straight: float = 0.0
	var points := PackedVector3Array()
	var headings: Array[Vector3] = []
	var reached: Array[float] = []
	var walked: float = 0.0
	var at: Vector3 = figure.position
	for door: Vector3 in doors + PackedVector3Array([goal]):
		for turn: Vector3 in turns_round(from, into, floored, door_stops.size(), at, door):
			stops.append(on_drawn_ground(turn))
		straight += at.distance_to(door)
		stops.append(door)
		door_stops.append(stops.size() - 1)
		at = door
	at = figure.position
	for stop: Vector3 in stops:
		var previous: Vector3 = at
		for point: Vector3 in ground_path(at, stop):
			walked += previous.distance_to(point)
			points.append(point)
			previous = point
		headings.append(RectIndex.flat(stop - at, false))
		reached.append(walked)
		at = stop
	var paced: float = walked if stops.size() == doors.size() + 1 else straight
	var seconds: float = clampf(duration * paced / maxf(figure.position.distance_to(goal), 1.0), duration,
		maxf(duration, WayShape.longest_step()))
	var crosses: bool = not doors.is_empty() and (floored == null or floored.gate >= 0)
	if crosses and not into.is_empty() and ports.map.catalogue() != null and ports.map.catalogue().room_table.has(into):
		var door: int = floored.gate if floored != null else doors.size() - 1 if PlayScale.figure(ports.map.window(), into) < figure.scale.x else 0
		size_at_door(figure, into, seconds * reached[door_stops[door]] / maxf(walked, 0.001))
	turn_along(figure, headings, reached, seconds, goal)
	figure.move_path(points, seconds)
	return walked_facing(figure, headings)

func side_crossed(from: String, way: String, start: Vector3, goal: Vector3) -> float:
	var side: int = Grid.SIDES.find(way)
	if side < 0 or ports.map.catalogue() == null or not ports.map.catalogue().room_table.has(from):
		return 0.5
	var out: Vector3 = RectIndex.flat(ports.map.window().placement(from).basis * RectIndex.side_normal(side))
	var edge: Vector3 = ports.map.window().in_room(from, RectIndex.side_normal(side) * Grid.SIZE * 0.5)
	var length: float = (goal - start).dot(out)
	if length < 0.01:
		return 0.5
	return clampf((edge - start).dot(out) / length, 0.0, 1.0)

func ground_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	if ports.map.catalogue() == null or not ports.map.catalogue().layout.has_elevation() or is_equal_approx(from.y, to.y) \
			and is_zero_approx(ports.map.window().shaped.surface_at(from.lerp(to, 0.5), from.y) - from.y) \
			and is_zero_approx(arch_over(from.lerp(to, 0.5))):
		points.append(to)
		return points
	const STEPS: int = 8
	var shares: Array[float] = []
	for i: int in range(1, STEPS):
		shares.append(float(i) / STEPS)
	var decks: Dictionary[MapRoomView, Vector2] = decks_walked(from, to, shares)
	for span: Vector2 in decks.values():
		if span.x > 0.0:
			shares.append(span.x)
		if span.y < 1.0:
			shares.append(span.y)
	if not decks.is_empty():
		shares.sort()
	for share: float in shares:
		var at: Vector3 = from.lerp(to, share)
		var deck: MapRoomView = null
		for view: MapRoomView in decks:
			if share >= decks[view].x and share <= decks[view].y:
				deck = view
		if deck != null:
			at.y = deck_height(deck, at)
			points.append(at)
		else:
			points.append(on_drawn_ground(at))
	points.append(to)
	return points

const DECK_INSET: float = 0.05
const ON_DECK: float = 0.25

func decks_walked(from: Vector3, to: Vector3, shares: Array[float]) -> Dictionary[MapRoomView, Vector2]:
	var decks: Dictionary[MapRoomView, Vector2] = {}
	var field: GroundField = ground_field()
	if field == null:
		return decks
	var looked: Array[float] = [0.0, 1.0]
	looked.append_array(shares)
	for share: float in looked:
		for held: Variant in field.level_candidates(from.lerp(to, share)):
			if not is_instance_valid(held) or not held is MapRoomView:
				continue
			var view: MapRoomView = held
			if not view.bridge or decks.has(view) or not view.is_inside_tree() or not view.is_visible_in_tree():
				continue
			var start: Vector3 = view.to_local(from)
			var end: Vector3 = view.to_local(to)
			var span: Vector2 = share_within(Vector2(start.x, start.z), Vector2(end.x, end.z), Grid.SIZE * 0.5 - DECK_INSET)
			if span.x >= span.y or (span.x <= 0.0 and span.y >= 1.0):
				continue
			var on: Vector3 = to
			if span.x <= 0.0:
				on = on_drawn_ground(from)
			elif span.y < 1.0:
				on = on_drawn_ground(from.lerp(to, (span.x + span.y) * 0.5))
			if absf(on.y - deck_height(view, on)) <= ON_DECK:
				decks[view] = span
	return decks

static func deck_height(view: MapRoomView, point: Vector3) -> float:
	return view.global_position.y + DrawnGround.deck_lift(view, point)

static func share_within(start: Vector2, end: Vector2, reach: float) -> Vector2:
	var span := Vector2(0.0, 1.0)
	for axis: int in range(2):
		var run: float = end[axis] - start[axis]
		if is_zero_approx(run):
			if absf(start[axis]) > reach:
				return Vector2.ZERO
			continue
		var low: float = (-reach - start[axis]) / run
		var high: float = (reach - start[axis]) / run
		span = Vector2(maxf(span.x, minf(low, high)), minf(span.y, maxf(low, high)))
	return span

func arch_over(point: Vector3) -> float:
	var field: GroundField = ground_field()
	var room: MapRoomView = field.level_room(point) if field != null else null
	return DrawnGround.deck_lift(room, point) if room != null and room.bridge else 0.0

func arrival_side(from: String, to: String) -> String:
	if ports.map.catalogue() == null or not ports.map.catalogue().room_table.has(from) or not ports.map.catalogue().room_table.has(to):
		return ""
	return str(RectIndex.crossing(ports.map.catalogue().layout, from, to).get("arrive", ""))

func player_spot(id: String, came_from: String) -> Vector3:
	var top := top_of(id)
	if top != null:
		return top.spot()
	if came_from == "up" or came_from == "down":
		if ModelTop.mouth_of(climbs_of(id), ports.map.catalogue(), id, came_from).is_finite():
			came_from = ""
	return on_drawn_ground(held_in(id, cleared_spot(id, came_from, held_in(id, off_ways(id, held_on_open_floor(id, spot_in_room(id, came_from)))))), id)

func held_in(id: String, point: Vector3) -> Vector3:
	var placed: Transform3D = ports.map.window().placement(id)
	var local: Vector3 = placed.affine_inverse() * point
	var kept: Vector3 = WholeHouse.kept_inside(ports.map.catalogue(), id, local)
	return point if kept.is_equal_approx(local) else placed * kept

func off_ways(id: String, point: Vector3) -> Vector3:
	var window: MapWindow = ports.map.window()
	if ports.map.catalogue() == null or window == null:
		return point
	var places: Dictionary = window.places(id)
	var local: Vector3 = window.placement(id).affine_inverse() * point
	if not RoomSpots.in_way_well(local, places):
		return point
	var moved: Vector3 = window.in_room(id, RoomArea.walked_in(ports.map.catalogue().layout, places, id, local, on_play_zone(id)))
	moved.y = point.y
	return moved

func on_play_zone(id: String) -> Callable:
	var outline: PackedVector2Array = PlayZone.outline_of(PlayZone.of(ports.map.catalogue(), id))
	if outline.is_empty():
		outline = open_floor(id)
	if outline.is_empty():
		return Callable()
	var area: ActiveArea = ActiveArea.zoned(outline, Vector3.ZERO, 1.0, [])
	return func(at: Vector2) -> bool: return area.holds(Vector3(at.x, 0.0, -at.y), RoomOccupantsFloor.FEET_RADIUS * FigureFloor.HALF_SHARE)

func cleared_spot(id: String, came_from: String, point: Vector3) -> Vector3:
	var view: MapRoomView = ports.map.window().view_of(id) if ports.map.window() != null else null
	if view == null or (came_from in ["up", "down"] and PeopleFloor.opened_here(view).is_empty()):
		return StandClear.clear(view, point)
	var catalogue: MapCatalogue = ports.map.catalogue()
	return StandClear.clear(view, point, func(local: Vector3) -> bool:
		return FigureFloor.allows(view, local, RoomOccupantsFloor.FEET_RADIUS, [], []) and WholeHouse.kept_inside(catalogue, id, local).is_equal_approx(local))

func on_drawn_ground(point: Vector3, room: String = "") -> Vector3:
	if ports.map.catalogue() == null or ports.map.window() == null:
		return point
	var top := top_of(room) if not room.is_empty() else null
	if top != null:
		return top.on_top(point)
	var view: MapRoomView = ports.map.window().views.get(room) if not room.is_empty() else null
	var roof := (view.roof_walk if view != null else RoofWalk.of(ports.map.catalogue(), room)) if not room.is_empty() else null
	if roof != null:
		var centre := ports.map.window().center(room)
		point.y = centre.y + roof.height(point - centre)
		return point
	var cave: CaveRoomField = CaveRoomField.of(view)
	if cave != null and not cave.open_floors().is_empty() and not view.ground_facts.has_relief():
		var local: Vector3 = view.to_local(point)
		var opened: float = cave.opened_at(local.x, local.z)
		var level: float = view.global_transform.origin.y
		point.y = maxf(point.y, level) if is_nan(opened) else level + opened
		return point
	var steps: float = StairPocket.in_floor(view, point) if cave == null else NAN
	if not is_nan(steps):
		point.y = steps
		return point
	if view != null and view.ground_facts.has_relief():
		point.y = view.global_transform.origin.y + DrawnGround.in_room(view, view.to_local(point))
		return point
	if view != null and view.surfaced and not view.bridge and ground_field() != null:
		var found: Dictionary = ground_field().surface(point.x, point.z, point.y, false)
		if str(found["room"]) == room and not is_nan(TypedRead.num(found, "ground_y")):
			point.y = TypedRead.num(found, "ground_y")
		return point
	if view != null and view.bridge and view.has_meta(DrawnGround.DECK_ARCH):
		point.y = view.global_transform.origin.y + DrawnGround.deck_lift(view, point)
		return point
	if not room.is_empty():
		return point
	var field: GroundField = ground_field()
	if field == null:
		return point
	point.y = field.stand_y(point.x, point.z, point.y, point.y)
	return point

func street_arrival(id: String) -> bool:
	var catalogue := ports.map.catalogue()
	return catalogue != null and catalogue.layout != null and catalogue.room_table.has(id) \
			and StreetDressing.is_street(catalogue, id) and not PlayZone.has(catalogue, id)

static func along_long_room(dims: Vector2, side: int) -> bool:
	var length: float = dims.y if side % 2 == 1 else dims.x
	var width: float = dims.x if side % 2 == 1 else dims.y
	return length >= 2.0 and length >= 2.0 * width

func spot_in_room(id: String, came_from: String) -> Vector3:
	if RoofWalk.of(ports.map.catalogue(), id) != null:
		return ports.map.window().center(id)
	var anchor: Dictionary = ports.map.window().places(id).get("spot:player", {})
	if came_from.is_empty() or TypedRead.flag(anchor, "by_hand"):
		return ports.map.window().in_room(id, PlayZone.stand_of(PlayZone.of(ports.map.catalogue(), id))) if PlayZone.has(ports.map.catalogue(), id) else ports.map.window().spot(id, "player")
	var from_side: int = Grid.SIDES.find(came_from)
	var opening: Vector3 = own_opening(id, from_side, ports.map.window().view_of(id)) if from_side >= 0 else Vector3.INF
	if opening != Vector3.INF:
		return ports.map.window().in_room(id, opening - RectIndex.side_normal(from_side) * PLAYER_INSET * 0.6)
	if from_side >= 0 and ports.map.catalogue() != null:
		if TypedRead.flag(ports.map.catalogue().layout.side_door(id, from_side), "inside") \
				or ports.map.catalogue().layout.side_portal(id, from_side).has("sized"):
			return ports.map.window().in_room(id, LocalSpaceRoot.side_door_front(ports.map.catalogue(), ports.map.overlay(), id, from_side, PLAYER_INSET * 0.6))
	if came_from == "up" or came_from == "down":
		var end: Dictionary = ports.map.window().places(id).get("exit:" + came_from, {})
		if not end.has("way"):
			return stair_point(id, came_from)
		return ports.map.window().in_ground(id, WayShape.walk_in_room(came_from, end, WayShape.arrive(end)))
	var side: int = Grid.SIDES.find(came_from)
	if side < 0:
		return ports.map.window().spot(id, "player")
	var catalogue: MapCatalogue = ports.map.catalogue()
	var arrival := Vector3.ZERO
	if along_long_room(catalogue.layout.dims_of(id), side):
		var zone: Dictionary = PlayZone.of(catalogue, id)
		arrival = PlayZone.stand_of(zone) if not zone.is_empty() else WayShape.point(anchor)
	elif not street_arrival(id):
		var offset: Vector3i = Grid.OFFSETS[side]
		arrival = Vector3(float(offset.x), 0.0, -float(offset.y)) * PLAYER_INSET + road_aside(id, side)
	return RoomArea.hold_in(ports.map.window().view_of(id), ports.map.window().in_room(id, RoomArea.walked_in(ports.map.catalogue().layout, ports.map.window().places(id), id,
		arrival)))

func road_aside(id: String, side: int, drawn: Dictionary = {}) -> Vector3:
	var record: Dictionary = drawn if not drawn.is_empty() else road_record_of(id)
	var record_widths: Vector4 = record.get("widths", Vector4.ZERO)
	if record.is_empty() or record_widths[side] <= 0.0:
		return Vector3.ZERO
	var places: Dictionary = ports.map.window().places(id)
	if TypedRead.flag(TypedRead.dict(places, "spot:mobs"), "by_hand"):
		return Vector3.ZERO
	for role: String in RoomSpots.ROLES:
		if places.has("spot:" + role):
			return Vector3.ZERO
	var dims: Vector2 = record["scale"]
	var reach: Vector2 = record["reach"]
	var record_offsets: Vector4 = record.get("offsets", Vector4.ZERO)
	var axis: int = side % 2
	var depth: float = PLAYER_INSET * dims[axis]
	var across: float = NAN
	for part: Dictionary in record["parts"]:
		var part_sides: Array = part["sides"]
		if not side in part_sides:
			continue
		if str(part["kind"]) == "corner":
			across = corner_across(part, record, side, depth)
		else:
			across = RoadLines.road_bend(record_offsets[side], reach[axis], record_widths[side], depth)
		break
	if is_nan(across):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, across / dims.y) if axis == 0 else Vector3(across / dims.x, 0.0, 0.0)

static func corner_across(part: Dictionary, record: Dictionary, side: int, depth: float) -> float:
	var road_styles: Vector4 = record["styles"]
	var road_offsets: Vector4 = record["offsets"]
	var road_reach: Vector2 = record["reach"]
	var frame: Dictionary = RoadLines.road_corner(part, road_styles, road_offsets, road_reach)
	var turn: Vector2 = frame["turn"]
	var corner: Vector2 = frame["corner"]
	var hub: Vector2 = frame["hub"]
	var radius: float = frame["radius"]
	var part_sides: Array = part["sides"]
	var first: bool = side == TypedRead.int_val(part_sides[0])
	var along: float = -depth
	var begins: float = hub.x if first else hub.y
	var turned: float
	if along <= begins:
		turned = corner.y if first else corner.x
	elif along <= begins + radius:
		var into: float = along - begins
		turned = (hub.y if first else hub.x) + sqrt(maxf(radius * radius - into * into, 0.0))
	else:
		return NAN
	return turned * (turn.y if first else turn.x)

func road_record_of(id: String) -> Dictionary:
	var view: MapRoomView = ports.map.window().view_of(id)
	return view.ground_facts.road_lines if view != null else {}

static func facing_of(figure: Node3D) -> Vector3:
	return Vector3(sin(figure.rotation.y), 0.0, cos(figure.rotation.y))

static func walked_facing(figure: Node3D, stretches: Array[Vector3]) -> Vector3:
	for k: int in range(stretches.size() - 1, -1, -1):
		var stretch: Vector3 = RectIndex.flat(stretches[k], false)
		if stretch.length() >= 0.01:
			return stretch.normalized()
	return facing_of(figure)

const FPS_WELL_RIM: float = 1.0

func stairwell_box(id: String, way: String) -> AABB:
	var anchor: Dictionary = ports.map.window().places(id).get("exit:" + way, {})
	if not WayShape.drawn_room_end(anchor):
		return AABB()
	var rect: Rect2 = WayShape.stairwell_rect(way, anchor)
	var floor_y: float = WayShape.foot_of(anchor)
	var reach: float = WayShape.reach_of(anchor, way)
	var bottom: float = floor_y if way == "up" else floor_y - reach
	var top: float = floor_y + reach if way == "up" else floor_y + FPS_WELL_RIM
	return ports.map.window().ground_placement(id) * AABB(Vector3(rect.position.x, bottom, rect.position.y),
		Vector3(rect.size.x, top - bottom, rect.size.y))

func stair_point(id: String, direction: String) -> Vector3:
	var climb := ModelTop.mouth_of(climbs_of(id), ports.map.catalogue(), id, direction)
	if climb.is_finite():
		return climb
	var anchors: Dictionary = ports.map.window().places(id)
	if anchors.has("exit:" + direction):
		var anchor: Dictionary = anchors["exit:" + direction]
		if anchor.has("way"):
			var mouth: Vector3 = ports.map.window().in_ground(id, WayShape.walk_in_room(direction, anchor, WayShape.mouth(anchor)))
			if anchor.has("border"):
				mouth.y = ports.map.window().shaped.surface_at(mouth, mouth.y)
			return mouth
		return ports.map.window().in_ground(id, WayShape.point(anchor))
	return ports.map.window().spot(id, "player")

static func climb_spans(anchor: Dictionary, id: String, route_count: int) -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	if route_count < 2:
		return spans
	if not anchor.has("ground_route"):
		if route_count >= 3:
			spans.append(Vector2i(0, route_count - 2))
		return spans
	var way: Dictionary = anchor.get("ground_way", {})
	var faces: Array = way.get("faces", [])
	if not faces.is_empty():
		return face_spans(faces, str(way.get("lo", "")) == id, route_count)
	if route_count == 2 or TypedRead.num(way, "run", 1.0) < 0.5:
		spans.append(Vector2i(0, route_count - 1))
	return spans

static func face_spans(faces: Array, reversed: bool, route_count: int) -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	for idx: int in range(faces.size() - 1, -1, -1) if reversed else range(faces.size()):
		var face: Array = faces[idx]
		if face.size() < 2:
			continue
		var first: int = (route_count - 1 - TypedRead.int_val(face[1])) if reversed else TypedRead.int_val(face[0])
		var last: int = (route_count - 1 - TypedRead.int_val(face[0])) if reversed else TypedRead.int_val(face[1])
		if first >= 0 and first < last and last < route_count:
			spans.append(Vector2i(first, last))
	return spans

static func climb_later(figure: EntityView, start_at: float, climb_seconds: float, facing: Vector3, walk_speed: float,
		rise: float, goal: Vector3) -> void:
	if start_at <= 0.01:
		RoomWaysBuilder.climb(figure, climb_seconds, facing, walk_speed, rise)
		return
	Later.after(figure, start_at, func() -> void:
		if figure.moving() and figure.target_position == goal:
			RoomWaysBuilder.climb(figure, climb_seconds, facing, walk_speed, rise))

func come_out_of_way(figure: EntityView, id: String, direction: String, goal: Vector3, duration: float) -> Vector3:
	var anchor: Dictionary = ports.map.window().places(id).get("exit:" + direction, {})
	if not anchor.has("way"):
		figure.snap(stair_point(id, direction))
		var ahead: Vector3 = goal - figure.position
		ahead.y = 0.0
		var inside: FloorWalk = inside_walk(id, figure.position, goal)
		if inside != null:
			return walk_through(figure, inside.stops, goal, duration, id, id, inside)
		figure.face_towards(ahead)
		figure.move_to(goal, duration)
		return walked_facing(figure, [ahead])
	var points := PackedVector3Array()
	var climb_anchor: Dictionary = anchor
	var climb_direction: String = direction
	if WayShape.arrow_only(anchor) and not anchor.has("ground_route"):
		var far: String = KnownWays.far_end(ports.map.catalogue(), id, direction, DiscoveryPolicy.of(ports.map.catalogue()))
		var back: String = BakedRooms.opposite(direction)
		var drawn: Dictionary = ports.map.window().places(far).get("exit:" + back, {}) if not far.is_empty() else {}
		if WayShape.drawn_room_end(drawn) and not drawn.has("ground_route"):
			var out_of: PackedVector3Array = WayShape.route(drawn, back)
			for k: int in range(out_of.size() - 1, -1, -1):
				points.append(ports.map.window().in_ground(far, WayShape.walk_in_room(back, drawn, out_of[k])))
			climb_anchor = drawn
			climb_direction = back
	for local: Vector3 in WayShape.route(anchor, direction):
		points.append(ports.map.window().in_ground(id, WayShape.walk_in_room(direction, anchor, local)))
	var route_count: int = points.size()
	var reached: Array[float] = [0.0]
	for i: int in range(1, route_count):
		reached.append(reached[i - 1] + points[i - 1].distance_to(points[i]))
	var on_way: float = reached[route_count - 1]
	for stop: Vector3 in path_on_floor(id, points[route_count - 1], goal):
		reached.append(reached[-1] + points[-1].distance_to(stop))
		points.append(stop)
	var total: float = reached[-1]
	var seconds: float = WayShape.way_seconds(on_way, duration)
	figure.snap(points[0])
	var off: Vector3 = RectIndex.flat(points[route_count] - points[route_count - 1], false)
	var climbed: bool = str(climb_anchor["way"]) in WayShape.climbed()
	var spans: Array[Vector2i] = climb_spans(climb_anchor, id, route_count) if climbed else ([] as Array[Vector2i])
	var facing: Vector3 = Basis(Vector3.UP, WayShape.exit_turn(climb_direction, climb_anchor)) \
		* WayShape.climb_facing(climb_anchor, climb_direction)
	var starts_climbing: bool = not spans.is_empty() and spans[0].x == 0
	if starts_climbing:
		figure.face_towards(facing, 0.0)
	else:
		var first: Vector3 = points[1] - points[0]
		first.y = 0.0
		figure.face_towards(first if first.length() > 0.01 else off)
	var stretches: Array[Vector3] = []
	for i: int in range(1, points.size()):
		stretches.append(points[i] - points[i - 1])
	var leaving: Vector3 = walked_facing(figure, stretches.slice(0, route_count))
	var ending: Vector3 = walked_facing(figure, stretches)
	figure.move_path(points, seconds)
	var walk_speed: float = total / maxf(seconds, 0.01)
	if not spans.is_empty():
		for span: Vector2i in spans:
			var start_at: float = seconds * reached[span.x] / maxf(total, 0.01)
			var climb_seconds: float = seconds * (reached[span.y] - reached[span.x]) / maxf(total, 0.01)
			var rise: float = points[span.y].y - points[span.x].y
			climb_later(figure, start_at, climb_seconds, facing, walk_speed, rise, goal)
	if spans.is_empty() or spans[spans.size() - 1].y < route_count - 1:
		var turn_at: float = seconds * on_way / maxf(total, 0.01)
		Later.after(figure, turn_at, func() -> void:
			if figure.target_position == goal:
				figure.face_towards(leaving))
	for k: int in range(route_count + 1, points.size()):
		var heading: Vector3 = RectIndex.flat(points[k] - points[k - 1], false)
		if heading.length() < 0.01:
			continue
		Later.after(figure, seconds * reached[k - 1] / maxf(total, 0.01), func() -> void:
			if figure.target_position == goal:
				figure.face_towards(heading))
	return ending

func meeting_side(from: String, to: String) -> String:
	if not ports.map.catalogue().room_table.has(to):
		return ""
	for side: int in range(4):
		var direction: String = Grid.SIDES[side]
		if not to in ports.map.catalogue().room_table.leads(from, direction):
			continue
		var flags: Array = ports.map.catalogue().room_table.exit_of(from, direction)["flags"]
		if not ("RANDOM" in flags or "FALL" in flags) and RectIndex.adjacent(ports.map.catalogue().layout, from, to, side):
			return direction
	return ""


var land: LandHeight = null
var land_fixed: bool = false

const PATH_PACE: float = 1.25
const PATH_LONGEST_STEP: float = 1.6
const PATH_TURN_CUT: float = 0.35
const PATH_WAYS: Array[String] = ["west", "north", "east", "south", "up", "down"]

func path_record(from: String, to: String, walked: String = "") -> PathRecord:
	var direction: String = path_way(from, to, walked)
	return ports.map.catalogue().layout.path_of(from, direction) if not direction.is_empty() else null

func path_way(from: String, to: String, walked: String = "") -> String:
	if ports.map.catalogue() == null or not ports.map.catalogue().layout.paths_drawn or not ports.map.catalogue().room_table.has(from) \
			or not ports.map.catalogue().room_table.has(to):
		return ""
	var layout: MapLayout = ports.map.catalogue().layout
	if layout.frame_of(from) != MapLayout.WORLD or ports.map.window().active_frame != MapLayout.WORLD:
		return ""
	for direction: String in ([walked] if walked in PATH_WAYS else PATH_WAYS):
		if not to in ports.map.catalogue().room_table.leads(from, direction):
			continue
		var flags: Array = ports.map.catalogue().room_table.exit_of(from, direction)["flags"]
		if "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags:
			continue
		var path: PathRecord = layout.path_of(from, direction)
		if path == null:
			continue
		if (path.from == from and path.to == to) or (path.from == to and path.to == from):
			return direction
	return ""

func came_in_by(from: String, to: String, way: String) -> String:
	var path: PathRecord = path_record(from, to, way)
	if path != null:
		var crossings: Array[PathRecord.Crossing] = walk_crossings(path, from)
		return Grid.SIDES[(crossings[crossings.size() - 1].side + 2) % 4]
	return FarWays.way_back(ports.map.catalogue(), from, way, to)

static func walk_crossings(path: PathRecord, from: String) -> Array[PathRecord.Crossing]:
	var order: Array[PathRecord.Crossing] = []
	if path.from == from:
		order.assign(path.crossings)
		return order
	for k: int in range(path.crossings.size() - 1, -1, -1):
		var crossing: PathRecord.Crossing = path.crossings[k]
		var step: Vector3i = Grid.OFFSETS[crossing.side]
		order.append(PathRecord.Crossing.new(crossing.cell + Vector2i(step.x, step.y), (crossing.side + 2) % 4, crossing.offset))
	return order

static func cell_offset(cell: Vector2i, side: int, crossing: PathRecord.Crossing) -> float:
	var along: float = (float(crossing.cell.x) + crossing.offset - cell.x) if side % 2 == 1 \
		else -(float(crossing.cell.y) + crossing.offset - cell.y)
	var reach: float = maxf(Grid.SIZE * 0.5 - path_width() * 0.5 - PathRecord.CORNER_CLEAR, 0.0)
	return clampf(along * Grid.SIZE, -reach, reach)

static func path_width() -> float:
	return WayShape.trail_width()

func cell_middle(cell: Vector2i, storey: int) -> Vector3:
	var origin: Vector3i = ports.map.window().origin
	return Vector3((cell.x - origin.x) * Grid.SIZE, (storey - origin.z) * Grid.LEVEL_HEIGHT, -(cell.y - origin.y) * Grid.SIZE)

func crossing_point(crossing: PathRecord.Crossing, storey: int) -> Vector3:
	var off: float = cell_offset(crossing.cell, crossing.side, crossing)
	var along: Vector3 = Vector3(off, 0.0, 0.0) if crossing.side % 2 == 1 else Vector3(0.0, 0.0, off)
	return cell_middle(crossing.cell, storey) + RectIndex.side_normal(crossing.side) * Grid.SIZE * 0.5 + along

static func cell_line(in_side: int, out_side: int, offsets: Vector4) -> PackedVector2Array:
	var widths := Vector4.ZERO
	widths[in_side] = path_width()
	widths[out_side] = path_width()
	var parts: Array[Dictionary] = RoadLines.road_parts(widths)
	var line: PackedVector2Array = RoadLines.road_line(parts[0], widths, Vector4.ZERO, offsets, Vector2.ONE * Grid.SIZE * 0.5,
		ROAD_WALK_STEP)
	var first_sides: Array = parts[0]["sides"]
	if TypedRead.int_val(first_sides[0]) != in_side:
		line.reverse()
	return line

func arm_line(id: String, side: int, crossing: PathRecord.Crossing) -> PackedVector3Array:
	var widths := Vector4.ZERO
	var offsets := Vector4.ZERO
	widths[side] = path_width()
	offsets[side] = PathRecord.offset_on(ports.map.catalogue().layout, id, side, crossing, path_width())
	var points := PackedVector3Array()
	for at: Vector2 in RoadLines.road_line({"kind": "arm", "sides": [side], "capped": false}, widths, Vector4.ZERO, offsets,
			Vector2.ONE * Grid.SIZE * 0.5, ROAD_WALK_STEP):
		points.append(ports.map.window().in_room(id, Vector3(at.x, 0.0, at.y)))
	return points

func path_points(path: PathRecord, from: String, start: Vector3) -> Dictionary:
	var layout: MapLayout = ports.map.catalogue().layout
	var to: String = path.to if path.from == from else path.from
	var crossings: Array[PathRecord.Crossing] = walk_crossings(path, from)
	var storey: int = layout.storey_of(from)
	var enter: int = (crossings[crossings.size() - 1].side + 2) % 4
	var last: PathRecord.Crossing = crossings[crossings.size() - 1]
	var goal: Vector3 = player_spot(to, Grid.SIDES[enter])
	if road_record_of(to).is_empty() and MapLayout.unit_room(layout, to) and not street_arrival(to) \
			and not TypedRead.flag(TypedRead.dict(ports.map.window().places(to), "spot:player"), "by_hand") \
			and SpaceRead.inner_footprint(layout, to, enter).is_empty():
		var widths := Vector4.ZERO
		var offsets := Vector4.ZERO
		widths[enter] = path_width()
		offsets[enter] = PathRecord.offset_on(layout, to, enter, last, path_width())
		var step: Vector3i = Grid.OFFSETS[enter]
		goal = cleared_spot(to, Grid.SIDES[enter], ports.map.window().in_room(to, Vector3(float(step.x), 0.0, -float(step.y)) * PLAYER_INSET
			+ road_aside(to, enter, RoadLines.road_record(widths, widths, Vector4.ZERO, offsets, Vector2.ONE))))
	var points := PackedVector3Array()
	var rooms: Array[String] = []
	var first: PathRecord.Crossing = crossings[0]
	var leaving: PackedVector3Array = PackedVector3Array()
	var record: Dictionary = road_record_of(from)
	var record_widths: Vector4 = record.get("widths", Vector4.ZERO)
	if not record.is_empty() and record_widths[first.side] > 0.0:
		leaving = road_way_out(from, first.side, start)
	if leaving.is_empty() and MapLayout.unit_room(layout, from):
		var arm: PackedVector3Array = arm_line(from, first.side, first)
		arm.reverse()
		var nearest: int = nearest_point(arm, start)
		for k: int in range(nearest, arm.size()):
			leaving.append(arm[k])
	for point: Vector3 in leaving:
		points.append(point)
		rooms.append(from)
	var out: Vector3 = crossing_point(first, storey)
	if points.is_empty() or RectIndex.flat(points[points.size() - 1] - out, false).length() > 0.05:
		points.append(out)
		rooms.append(from)
	var crossed: Array[int] = [points.size() - 1]
	for k: int in range(1, crossings.size()):
		var before: PathRecord.Crossing = crossings[k - 1]
		var after: PathRecord.Crossing = crossings[k]
		var cell: Vector2i = after.cell
		var room: String = path.pivot if path.pivot != PathRecord.NO_PIVOT \
			and Vector2i(layout.cell_of(path.pivot).x, layout.cell_of(path.pivot).y) == cell else ""
		var middle: Vector3 = cell_middle(cell, storey)
		var in_side: int = (before.side + 2) % 4
		var offsets := Vector4.ZERO
		offsets[in_side] = cell_offset(cell, in_side, before)
		offsets[after.side] = cell_offset(cell, after.side, after)
		var drawn: Dictionary = road_record_of(room) if not room.is_empty() else {}
		var drawn_widths: Vector4 = drawn.get("widths", Vector4.ZERO)
		var drawn_offsets: Vector4 = drawn.get("offsets", Vector4.ZERO)
		for side: int in [in_side, after.side]:
			if not drawn.is_empty() and drawn_widths[side] > 0.0:
				offsets[side] = drawn_offsets[side]
		var line: PackedVector2Array = cell_line(in_side, after.side, offsets)
		for n: int in range(1, line.size()):
			var at := Vector3(line[n].x, 0.0, line[n].y)
			points.append(ports.map.window().in_room(room, at) if not room.is_empty() else middle + at)
			rooms.append(room)
		crossed.append(points.size() - 1)
	var entry: int = points.size() - 1
	var entering := PackedVector3Array()
	var there: Dictionary = road_record_of(to)
	var there_widths: Vector4 = there.get("widths", Vector4.ZERO)
	if not there.is_empty() and there_widths[enter] > 0.0:
		entering = road_path(to, enter, true)
	if entering.is_empty() and MapLayout.unit_room(layout, to):
		entering = arm_line(to, enter, last)
	if not entering.is_empty():
		var nearest: int = nearest_point(entering, goal)
		for k: int in range(1, nearest + 1):
			points.append(entering[k])
			rooms.append(to)
	points.append(goal)
	rooms.append(to)
	var walk: Dictionary = {"points": points, "rooms": rooms, "entry": entry, "goal": goal, "to": to,
		"climbs": [] as Array[Dictionary]}
	if path.climb.is_empty():
		WalkRound.bend_path(ports.map.window(), walk, from, to, start, ROAD_WALK_STEP)
		points = walk["points"]
		rooms = walk["rooms"]
	place_on_ground(points, rooms, path, from, start)
	walk["points"] = points
	walk_climb(walk, path, from, crossings, crossed)
	var placed: PackedVector3Array = walk["points"]
	var placed_rooms: Array[String] = walk["rooms"]
	walk["waters"] = path_waters(placed, placed_rooms)
	return walk

func walk_climb(walk: Dictionary, path: PathRecord, from: String, crossings: Array[PathRecord.Crossing],
		crossed: Array[int]) -> void:
	if path.climb.is_empty():
		return
	var layout: MapLayout = ports.map.catalogue().layout
	var host: String = str(path.climb["room"])
	var side: int = TypedRead.int_of(path.climb, "side")
	var way: Dictionary = {}
	for piece: Dictionary in layout.ground.path_climbs(host):
		if TypedRead.int_of(piece, "side") == side:
			way = piece["way"]
	var piece_kind: String = str(way.get("piece", ""))
	if piece_kind != "ledge" and piece_kind != "ladder":
		return
	var best: int = TypedRead.int_of(path.climb, "crossing")
	var index: int = best if from == path.from else crossings.size() - 1 - best
	var leaving_host: bool = crossings[index].side == side
	var route := PackedVector3Array()
	for local: Vector3 in WayShape.local_points(layout, host, WayShape.walked(way)):
		route.append(ports.map.window().center(host) + local)
	if not leaving_host:
		route.reverse()
	var points: PackedVector3Array = walk["points"]
	var rooms: Array[String] = walk["rooms"]
	var axis: Vector3 = RectIndex.side_normal(crossings[index].side)
	var before: int = crossed[index]
	var lowest: int = crossed[index - 1] if index > 0 else -1
	while before > lowest and (points[before] - route[0]).dot(axis) >= 0.0:
		before -= 1
	var after: int = before + 1
	var highest: int = crossed[index + 1] if index + 1 < crossed.size() else points.size() - 1
	while after < highest and (points[after] - route[route.size() - 1]).dot(axis) <= 0.0:
		after += 1
	var meeting: PackedVector3Array = join_points(points[before], route[0], path, from) if before >= 0 else PackedVector3Array()
	var leaving: PackedVector3Array = PackedVector3Array()
	if after < points.size():
		leaving = join_points(route[route.size() - 1], points[after], path, from)
	var joined: PackedVector3Array = points.slice(0, before + 1)
	var joined_rooms: Array[String] = rooms.slice(0, before + 1)
	joined.append_array(meeting)
	joined.append_array(route)
	joined.append_array(leaving)
	for k: int in range(meeting.size() + route.size() + leaving.size()):
		joined_rooms.append("")
	joined.append_array(points.slice(after))
	joined_rooms.append_array(rooms.slice(after))
	var entry: int = TypedRead.int_of(walk, "entry")
	if entry >= after:
		entry += joined.size() - points.size()
	elif entry > before:
		entry = before + meeting.size() + route.size()
	walk["points"] = joined
	walk["rooms"] = joined_rooms
	walk["entry"] = entry
	if piece_kind != "ladder":
		return
	var climbs: Array[Dictionary] = walk["climbs"]
	for span: Vector2i in face_spans(TypedRead.arr(way, "faces"), not leaving_host, route.size()):
		var up: Vector3 = route[span.y] - route[span.x]
		if up.y < 0.0:
			up = -up
		up.y = 0.0
		climbs.append({"span": span + Vector2i.ONE * (before + 1 + meeting.size()), "facing": up})

func join_points(from_point: Vector3, to_point: Vector3, path: PathRecord, from: String) -> PackedVector3Array:
	var joined := PackedVector3Array()
	var steps: int = ceili(RectIndex.flat(to_point - from_point, false).length() / ROAD_WALK_STEP)
	if steps < 2:
		return joined
	var on_land: LandHeight = land_height() if ports.map.catalogue().layout.storey_of(from) == 0 else null
	var level: bool = path.river or path.kind == PathRecord.UNDER
	var space: Transform3D = ports.map.window().global_transform if ports.map.window().is_inside_tree() else Transform3D.IDENTITY
	for step: int in range(1, steps):
		var point: Vector3 = from_point.lerp(to_point, float(step) / steps)
		if not level and on_land != null:
			var global: Vector3 = space * point
			var y: float = on_land.drawn_at(Vector2(global.x, global.z))
			if not is_nan(y):
				point.y = (space.affine_inverse() * Vector3(global.x, y, global.z)).y
		joined.append(point)
	return joined

func path_waters(points: PackedVector3Array, rooms: Array[String]) -> Array[String]:
	var space: Transform3D = ports.map.window().global_transform if ports.map.window().is_inside_tree() else Transform3D.IDENTITY
	var result: Array[String] = []
	for k: int in range(points.size()):
		var global: Vector3 = space * points[k]
		if not rooms[k].is_empty():
			result.append(water_at(rooms[k], global))
			continue
		match str(ground_field().surface(global.x, global.z, global.y).get("kind", "")):
			GroundField.OPEN:
				result.append("swim")
			GroundField.UNDER_DECK:
				result.append("float")
			_:
				result.append("")
	return result

func place_on_ground(points: PackedVector3Array, rooms: Array[String], path: PathRecord, from: String, start: Vector3) -> void:
	var on_land: LandHeight = land_height() if ports.map.catalogue().layout.storey_of(from) == 0 else null
	var field: GroundField = ground_field()
	field.land = on_land
	var level: bool = path.river or path.kind == PathRecord.UNDER
	var space: Transform3D = ports.map.window().global_transform if ports.map.window().is_inside_tree() else Transform3D.IDENTITY
	var back: Transform3D = space.affine_inverse()
	var to: String = path.to if path.from == from else path.from
	var known: Array[bool] = []
	for k: int in range(points.size()):
		var point: Vector3 = points[k]
		var room: String = rooms[k]
		var found: bool = false
		var global: Vector3 = space * point
		if not room.is_empty() and (room == from or room == to or not level):
			var hint: Vector3 = space * ports.map.window().center(room)
			var y: float = field.stand_y(global.x, global.z, hint.y, NAN, 0.0)
			if not is_nan(y):
				point.y = (back * Vector3(global.x, y, global.z)).y
				found = true
			else:
				point.y = ports.map.window().center(room).y
				found = true
		elif room.is_empty() and not level and on_land != null:
			var y: float = on_land.drawn_at(Vector2(global.x, global.z))
			if not is_nan(y):
				point.y = (back * Vector3(global.x, y, global.z)).y
				found = true
		points[k] = point
		known.append(found)
	var k: int = 0
	while k < points.size():
		if known[k]:
			k += 1
			continue
		var end: int = k
		while end < points.size() and not known[end]:
			end += 1
		var low: Vector3 = points[k - 1] if k > 0 else start
		var high_y: float = points[end].y if end < points.size() else low.y
		var stretch: float = 0.0
		var lengths: Array[float] = []
		var previous: Vector3 = low
		for n: int in range(k, mini(end + 1, points.size())):
			stretch += RectIndex.flat(points[n] - previous, false).length()
			lengths.append(stretch)
			previous = points[n]
		for n: int in range(k, end):
			var point: Vector3 = points[n]
			point.y = lerpf(low.y, high_y, lengths[n - k] / maxf(stretch, 0.001))
			points[n] = point
		k = end

func land_height() -> LandHeight:
	land = land_now()
	return land

func land_now() -> LandHeight:
	if land_fixed:
		return land
	if ports.map.terrain == null:
		return null
	return ports.map.terrain.land_snapshot(ports.map.catalogue())

func walk_path(figure: EntityView, path: PathRecord, from: String, duration: float) -> Vector3:
	var walk: Dictionary = path_points(path, from, figure.position)
	var points: PackedVector3Array = walk["points"]
	var goal: Vector3 = walk["goal"]
	var line := PackedVector3Array([figure.position])
	line.append_array(points)
	var reached: Array[float] = [0.0]
	for k: int in range(1, line.size()):
		reached.append(reached[k - 1] + line[k - 1].distance_to(line[k]))
	var walked: float = reached[reached.size() - 1]
	var seconds: float = path_seconds(walked, duration)
	var waters: Array[String] = walk.get("waters", [] as Array[String])
	var changes: Array = []
	var was: String = figure.water
	for k: int in range(waters.size()):
		if waters[k] != was:
			changes.append([seconds * (reached[k] + reached[k + 1]) * 0.5 / maxf(walked, 0.001), waters[k]])
			was = waters[k]
	changes.append([seconds, was])
	_path_waters[figure.get_instance_id()] = changes
	size_at_door(figure, str(walk["to"]), seconds * reached[TypedRead.int_of(walk, "entry") + 1] / maxf(walked, 0.001))
	var turns: PackedVector3Array = simplified(line, PATH_TURN_CUT)
	var headings: Array[Vector3] = []
	var starts: Array[float] = []
	var index: int = 0
	for k: int in range(turns.size() - 1):
		while index < line.size() - 1 and line[index] != turns[k]:
			index += 1
		headings.append(RectIndex.flat(turns[k + 1] - turns[k], false))
		starts.append(reached[index])
	var first: int = 0
	while first < headings.size() - 1 and headings[first].length() < 0.01:
		first += 1
	if not headings.is_empty():
		figure.face_towards(headings[first])
	figure.move_path(points, seconds)
	var climbing: Array[Vector2] = []
	var climbs: Array[Dictionary] = walk["climbs"]
	for climb: Dictionary in climbs:
		var span: Vector2i = climb["span"]
		var on_face := Vector2(reached[span.x + 1], reached[span.y + 1])
		climbing.append(on_face)
		var facing: Vector3 = climb["facing"]
		climb_later(figure, seconds * on_face.x / maxf(walked, 0.001), seconds * (on_face.y - on_face.x) / maxf(walked, 0.001),
			facing, walked / maxf(seconds, 0.01), points[span.y].y - points[span.x].y, goal)
	for k: int in range(first + 1, headings.size()):
		var heading: Vector3 = headings[k]
		var on_climb: bool = climbing.any(func(face: Vector2) -> bool: return starts[k] >= face.x and starts[k] < face.y)
		if heading.length() < 0.01 or on_climb:
			continue
		Later.after(figure, seconds * starts[k] / maxf(walked, 0.001), func() -> void:
			if figure.target_position == goal:
				figure.face_towards(heading))
	return walked_facing(figure, headings)

static func path_seconds(walked: float, duration: float) -> float:
	var pace: float = PATH_PACE * Grid.SIZE / maxf(duration, 0.001)
	return clampf(walked / pace, duration, maxf(duration, PATH_LONGEST_STEP))

const ROOM_SCALE_SECONDS: float = 0.35
var _door_sizes: Dictionary[int, float] = {}
var _door_tweens: Dictionary[int, Tween] = {}

var _room_sizes: Dictionary[int, float] = {}
var _view_room: float = 1.0
var _view_crowd: float = 1.0
var _crowd_lag: float = 1.0
var _view_peeking: bool = false

func fit_to_room(delta: float) -> void:
	if ports.map.catalogue() == null or ports.map.loading():
		return
	if ports.session.occupants != null:
		ports.session.occupants.ease_crowd(delta)
	var peeking: bool = ports.body_view.peeking
	fit_figure(ports.body.actor, ports.body_view.body_room)
	if peeking:
		fit_figure(ports.body.ghost, ports.body_view.current)
	else:
		drop_door(ports.body.ghost.get_instance_id())
		stand_at_size(ports.body.ghost, ports.body.actor.scale.x)
	var followed: EntityView = ports.body.ghost if peeking else ports.body.actor
	var crowd: float = crowd_of(followed)
	if peeking != _view_peeking:
		_view_peeking = peeking
		_crowd_lag = _view_crowd / crowd
	_crowd_lag = eased(_crowd_lag, 1.0, delta)
	_view_crowd = crowd * _crowd_lag
	_view_room = eased(_view_room, room_size_of(followed), delta, PlayScale.ease_seconds(ports.map.catalogue(), self, ports.body_view.current if peeking else ports.body_view.body_room, ROOM_SCALE_SECONDS))
	room_scale = _view_room * _view_crowd
	ports.body.rig.room_scale = room_scale

func crowd_of(figure: EntityView) -> float:
	return ports.session.occupants.crowd_shown if figure == ports.body.actor and ports.session.occupants != null else 1.0

func room_size_of(figure: EntityView) -> float:
	return _room_sizes.get(figure.get_instance_id(), figure.scale.x)

func stand_in_room(figure: EntityView, size: float) -> void:
	_room_sizes[figure.get_instance_id()] = size
	stand_at_size(figure, size * crowd_of(figure))

func fit_figure(figure: EntityView, id: String) -> void:
	if _door_sizes.has(figure.get_instance_id()):
		stand_in_room(figure, room_size_of(figure))
		return
	stand_in_room(figure, PlayScale.figure(ports.map.window(), id) if ports.map.catalogue().room_table.has(id) else 1.0)

func size_at_door(figure: EntityView, id: String, seconds: float) -> void:
	var key: int = figure.get_instance_id()
	var size: float = PlayScale.figure(ports.map.window(), id)
	drop_door(key)
	if seconds <= 0.0 or is_equal_approx(size, room_size_of(figure)):
		stand_in_room(figure, size)
		return
	_door_sizes[key] = size
	var at_door: Tween = figure.create_tween()
	at_door.tween_interval(seconds)
	at_door.tween_callback(func() -> void:
		_door_sizes.erase(key)
		_door_tweens.erase(key)
		stand_in_room(figure, size))
	_door_tweens[key] = at_door

func door_tween(figure: EntityView) -> Tween:
	return _door_tweens.get(figure.get_instance_id())

func drop_door(key: int) -> void:
	if _door_tweens.has(key):
		_door_tweens[key].kill()
		_door_tweens.erase(key)
	_door_sizes.erase(key)

func settle_size(figure: EntityView) -> void:
	var key: int = figure.get_instance_id()
	if _door_sizes.has(key):
		stand_in_room(figure, _door_sizes[key])
		drop_door(key)

func stand_at_size(figure: EntityView, size: float) -> void:
	if not is_equal_approx(figure.scale.x, size):
		figure.scale = Vector3.ONE * size
	var mount: EntityView = figure.saddle.mount
	if mount != null and is_instance_valid(mount) and not is_equal_approx(mount.scale.x, size):
		mount.scale = Vector3.ONE * size

static func eased(value: float, target: float, delta: float, seconds: float = ROOM_SCALE_SECONDS) -> float:
	var next: float = lerpf(value, target, 1.0 - exp(-delta * 3.0 / seconds))
	return target if absf(next - target) < 0.004 else next
