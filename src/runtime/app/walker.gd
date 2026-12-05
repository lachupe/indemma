class_name Walker
extends RefCounted

# How a figure of the explorer (src/runtime/app/map_explorer.gd) -- the body, the ghost -- walks from one room into the
# next: the way the step goes (step_way()), the doors and the road it walks through, the way up or down it comes out
# of, where it stops and which way it then faces, the water it wades or swims in, and the size it takes at the door
# of a smaller room. Geometry only: which room the body goes to is the navigator's (src/runtime/app/navigator.gd). Moved out
# of the explorer as it was (docs/current/architecture.md, "Split files"), with the state only it keeps (the sizes a figure
# takes at a door, the steps into water).

## The explorer's ports (Contexts, ARCH.17): the map, the body's figures and eyes.
var ports: Contexts
## The peer it calls, set once by ExplorerRoot.wire_controllers().
var camera_controller: CameraController
## How far in the map camera is on the figure it follows -- the body, or the ghost while one is out -- eased
## to that figure's size: 1, but in a smaller room -- a room of a miniature, a rectangle of the world at the
## miniature's scale (MapLayout.realise(), R3) -- where the camera closes in by as much as the room is drawn
## smaller (MapWindow.drawn_scale(), MapLayout.scale_of()), so that the room fills the view as any room does.
## The world round it stays drawn as it is. The figures themselves are not eased: each takes its room's size at
## once where it is put there, and at the door on a walk (size_at_door(), fit_to_room()), as everyone else in
## the room does (RoomOccupants.set_room_scale()). The body used to be eased too, and after a jump or a
## relocation into a miniature it stood at its old size among the crowd, shrinking over about half a second.
var room_scale: float = 1.0

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## How far from the middle of the room, towards the side the player came in by, they stop; and how
## far off the stairwell they walk after coming up or down one. A room is sixteen across: the player
## used to stop four from the middle, half way to the wall, which left them standing off at the
## edge of their own room.
const PLAYER_INSET: float = 3.0
const STAIR_STEP: float = 3.5
## How far apart the door a step leaves by and the one it comes in by may be drawn and still be taken
## for one doorway, walked straight through (doorways()).
const DOORS_IN_LINE: float = 1.0

## How a figure in room `id` is in its water (MapPresentation.water_kind()): a room drawn as a bridge
## is its deck, whatever it spans; in the river run under a bridge (MapLayout.place_under_bridges())
## a swimmer floats, sunk no deeper than in open water (EntityView.SWIM_DEPTH), since the deck is over it as well;
## shallows under a bridge are waded as any. Everyone else in the room is in the same water.
##
## A room of open water alone among the land, drawn as a creek's short run or a pool through a cell of bank
## (WaterRooms.waded(), the one rule the bake carves by too), is waded too: its water is painted in part of the cell over
## a bed the bake carves at wading depth (stood on: GroundHeight.swum_level() leaves it out), and a swimmer lowered into it stood sunk into the floor to the neck wherever it stood, on the bank or in
## the water (A Gravel-bedded Creek, 5939: "sunk in water up to the head", the user's live test 2026-10-03, FIX.45).
func room_water(id: String) -> String:
	if ports.map.window().views.has(id) and (ports.map.window().views[id] as MapRoomView).bridge:
		return ""
	var kind: String = MapPresentation.water_kind(ports.map.catalogue(), id)
	# The rule, or the bake's list (the rule applied on the layout the bake laid, which carved those beds shallow): a room the two lay
	# differently is waded where its bed was carved for wading (tests/water_depth_smoke.gd check_bake_waded()).
	var ground: GroundHeight = ports.map.catalogue().layout.ground if ports.map.catalogue().layout != null else null
	if WaterRooms.waded(ports.map.catalogue(), ports.map.overlay(), id) or (ground != null and ground.waded(id)):
		return ""
	if kind == "swim" and not LayoutLand.under_bridge(ports.map.catalogue().layout, id).is_empty():
		return "float"
	return kind

## How a figure standing at `at` (world space) in room `id` is in the water there: by the drawn ground under its feet
## (GroundField.surface(): R.3 P1, FIX.45's remainder), so that on the painted bank of a river's course it stands, at
## the edge of the channel it wades and in the channel it swims; room_water() where the field finds another room
## there or none, and "dive" at the bottom of the water as before.
func water_at(id: String, at: Vector3) -> String:
	var kind: String = room_water(id)
	# Only where the room is swum in may the feet's ground say otherwise: a lone pool or creek run is waded throughout,
	# dry land and shallows are walked, the bottom of the water is dived.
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

## The figures' ground (FigureWalk): the two fields a walk and the screen read.
var _figures := FigureWalk.new()

## The surface query (GroundField) over the window's views, made once. Its land is the walker's as last worked out
## (land_height()), so that the land a walk was stood on is the land the field answers with.
func ground_field() -> GroundField:
	return _figures.walk_field(ports.map.catalogue(), ports.map.window(), land)

## The surface query over the land as it is drawn now (land_now(), read once a frame), for what reads the screen rather
## than stands on a walk: the click (RoomMenu.ground_hit()) and the map camera. A field of its own, so that ground_field()'s
## land -- the one a walk under way and the figures' ground keep -- is left as it is. The click read ground_field() and so
## the land as of the last walk, null (no land at all) before the first one: over the land it fell back on the cell
## heights, and a land drawn since (the room mask moves with the body) put its point off what was drawn (FIX.92).
func drawn_field() -> GroundField:
	return _figures.drawn(ports.map.catalogue(), ports.map.window(), land_now)

## Puts a figure in the water of room `id`, or takes it out, at once, or halfway through a step of
## `seconds`, which is where it crosses the side into the water or out of it. How it is in the water is read where it
## stops (water_at(), its target_position), not off the room alone.
##
## A walk along a path (walk_path()) leaves how the figure is in the water along its course (path_waters()): it swims,
## floats or walks out of the water where the course crosses into it or out of it, not halfway through the step alone,
## and comes to the water at its stop when the walk ends.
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
		# [[seconds, kind], ...] where the course's water changes, the last being the walk's end.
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

## A room's floor as the crowd stands on it: its rectangle as drawn, of whatever width and depth the room has, in
## its own axes about its middle (RoomOccupants.floor_rect_of() of its placement; place_people() says how far
## those are turned from the world's, which is not at all for any room drawn today, and then this is the rectangle
## its corners span in the world's x and z). It was a room's size round its middle until 2026-09-30, whatever the
## rectangle's, and the corners' box whatever the turn until 2026-10-01.
##
## A bridge's or a drawbridge's room -- one over a river, or a plank bridge between two flets -- is its deck, as wide
## as it was built (ObjectBridges.deck_rect(): DECK_WIDTH wide, a waterfront's WATERFRONT_WIDTH, an L's long arm): over the whole cell a crowd
## of ten stood half off the deck, beyond the parapet in the air, 5 over the Brandywine and 4.5 over the forest floor at a flet (tools/figures_ground_probe.gd). The crowd's
## narrow-floor rows (RoomOccupantsFloor) take it from there. docs/current/props-and-figures.md, "The room's people" has the general walkable record
## this stands in for.
func floor_rect(id: String) -> Rect2:
	var cell: Rect2 = RoomOccupants.floor_rect_of(ports.map.window().placement(id))
	var view: MapRoomView = ports.map.window().view_of(id)
	var deck: Node3D = null
	for kind: String in ["bridge", "drawbridge"]:
		if deck == null and view != null:
			deck = view.get_node_or_null("Props/" + kind) as Node3D
	if deck == null or not deck.is_inside_tree():
		return cell
	# The deck is built in the object's own frame under the holder (ObjectBridges.build_bridge()).
	for child: Node in deck.get_children():
		if child is RoomObjectView:
			deck = child as Node3D
			break
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var at: Vector3 = deck.global_transform * Vector3(corner.x, 0.0, corner.y)
		low = low.min(Vector2(at.x, at.z))
		high = high.max(Vector2(at.x, at.z))
	var on_deck: Rect2 = cell.intersection(Rect2(low, high - low))
	return on_deck if on_deck.has_area() else cell

## Which way the camera the player sees the room by looks, flat: the eyes', or the map camera's over them.
func crowd_look() -> Vector3:
	if ports.body.first_person() and not ports.body_view.peeking:
		return camera_controller.fps_forward()
	return Vector3(-sin(ports.body.rig.yaw), 0.0, -cos(ports.body.rig.yaw))

## Each way into the room, in the world, just inside the wall where the way is drawn: the door the
## room's view built on a side, which on open ground stands off the middle where a way up or down
## takes it (MapRoomView.door_slot()); else the stretch of a long side the way goes out by
## (MapLayout.door_local()), which for a room of one cell is the middle of the side; and the
## stairwell for up and down where the room has one. Until 2026-09-29 every side's was its middle,
## and a mob left through the wall beside a door drawn off it.
func doors_of(id: String) -> Dictionary:
	var result: Dictionary = {}
	var view: MapRoomView = ports.map.window().view_of(id)
	for side: int in range(Grid.SIDES.size()):
		# In the room's own frame, so that a small room -- a miniature's -- has its doors where it draws them.
		result[Grid.SIDES[side]] = ports.map.window().in_room(id, walk_out_local(id, side, view))
	# On the ground there, which slopes towards a side where the room beside is raised (MapElevation).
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

## Where a figure walks out by one side of a room, in the room's own frame, on its floor: along the
## side, the middle of the door the view built there -- its leaf hangs in the doorway's frame, whose
## origin is that middle (MapRoomView.hang_leaf()) -- or where the layout puts the way; across it,
## RoomOccupants.ENTRY_RADIUS out from the middle, just inside the wall.
func walk_out_local(id: String, side: int, view: MapRoomView) -> Vector3:
	var door: Vector3 = RectIndex.door_local(ports.map.catalogue().layout, id, side) if ports.map.catalogue() != null and ports.map.catalogue().rooms.has(id) \
		else RectIndex.side_normal(side) * Grid.SIZE * 0.5
	var middle: Vector3 = WayObject.middle_of(view, side) if view != null else Vector3.INF
	if middle != Vector3.INF:
		door = middle
	var normal: Vector3 = RectIndex.side_normal(side)
	var along: Vector3 = door - normal * door.dot(normal)
	along.y = 0.0
	return along + normal * RoomOccupants.ENTRY_RADIUS

## The way a figure can be seen to go from one room to the next: the compass side the two rooms
## share, "up" or "down" where the map has a stair between them, or "" when there is no walk to
## show -- a portal, a fall, a teleport, a room somewhere else entirely.
func step_way(from: String, to: String) -> String:
	if ports.map.catalogue() == null or from.is_empty() or not ports.map.catalogue().rooms.has(from):
		return ""
	# A step across the boundary of a local space, by an exit that is walked, goes "enter" or
	# "leave" (docs/current/map-layout.md, "Walking in and out"). Phase 1 cuts it: the frame is swapped
	# and the body stands at the door it came in by.
	var crossing: Dictionary = RectIndex.crossing(ports.map.catalogue().layout, from, to) if ports.map.catalogue().rooms.has(to) else {}
	if not crossing.is_empty():
		if TypedRead.flag(crossing, "jump"):
			return ""
		for direction: String in ports.map.catalogue().rooms[from]["exits"]:
			if not to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction):
				continue
			var flags: Array = ports.map.catalogue().rooms[from]["exits"][direction]["flags"]
			if "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags:
				continue
			return "enter" if TypedRead.flag(crossing, "entering") else "leave"
		return ""
	for side: int in range(4):
		var direction: String = Grid.SIDES[side]
		if to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction) and can_animate(from, to):
			return direction
	# Along a trodden path (MapLayout.paths_drawn): walked over its course (walk_path()).
	var along: String = path_way(from, to)
	if not along.is_empty():
		return along
	for direction: String in ["up", "down"]:
		if not to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction):
			continue
		var flags: Array = ports.map.catalogue().rooms[from]["exits"][direction]["flags"]
		if not ("SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags) or paired_special(from, direction, to):
			return direction
	return passage_way(from, to)

## Whether a way up or down flagged SPECIAL is a fixed way all the same: neither RANDOM nor a fall, and the room it
## leads to leads straight back by the opposite way. Its way is built (RoomWays), so it is climbed as any other: the
## Ice Mound's door down to the Crypt Entrance (60221, 60222; FIX.217), the one such pair of adra.xml.
func paired_special(from: String, direction: String, to: String) -> bool:
	var flags: Array = ports.map.catalogue().rooms[from]["exits"][direction]["flags"]
	if not "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags or not ports.map.catalogue().rooms.has(to):
		return false
	var back: String = "down" if direction == "up" else "up"
	var exits_to: Dictionary = ports.map.catalogue().rooms[to]["exits"]
	var entry: Dictionary = TypedRead.dict(exits_to, back)
	return from in ExitRule.of_room(ports.map.catalogue().rooms, to, back) and not "RANDOM" in entry.get("flags", []) \
		and not "FALL" in entry.get("flags", [])

## The compass way from `from` to `to` where the two stand inside one place and do not touch (FarWays): a passage
## climbing to another storey, or a level way to a room drawn apart. Walked in by the far room's door, as a way up or
## down is walked out of at its far end. "" for any other step, and for a fall or a SPECIAL or RANDOM way.
func passage_way(from: String, to: String) -> String:
	if not ports.map.catalogue().rooms.has(to) or not FarWays.inside(ports.map.catalogue().layout, from, to):
		return ""
	for direction: String in Grid.SIDES:
		if not to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction):
			continue
		var flags: Array = ports.map.catalogue().rooms[from]["exits"][direction]["flags"]
		if not ("SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags):
			return direction
	return ""

## Walks a figure into the room it has just gone to, the way it went -- across the doorway the
## rooms share, or up or down the stair and off it -- turning it to face its way, so that it ends
## standing with its back to where it came from. Returns the way it then faces; with no walk to
## show it is put in its place without turning, and keeps facing as it did.
##
## A figure in the saddle -- the player on their own mount (RoomOccupants.seat_player) -- is carried:
## EntityView hands the rider's snap, turn and walk to the mount, which walks at its own gait with the
## rider on its back, so the pair comes through the doorway together and the mount never stands in
## the crowd.
##
## The figure takes the new room's size (MapWindow.drawn_scale()) where it passes into it (size_at_door()):
## at once where it is put there or comes up or down the room's own way, and at the door on a walk across
## the floor. It used to grow or shrink from the first frame of the step, before it reached the door, and
## over about half a second after a jump.
func walk_into(figure: EntityView, from: String, to: String, duration: float) -> Vector3:
	settle_size(figure)
	var way: String = step_way(from, to)
	if way == "enter" or way == "leave":
		# Into or out of a local space: a cut. The figure stands at the door it came in by, facing into
		# the room, and the rooms it left are no longer drawn to walk across.
		var arrive: String = arrival_side(from, to)
		var spot: Vector3 = player_spot(to, arrive)
		figure.snap(spot)
		size_at_door(figure, to, 0.0)
		# Away from the door it came in by, which is into the room.
		var side: int = Grid.SIDES.find(arrive)
		var inward: Vector3 = ports.map.window().center(to) - spot
		if side >= 0:
			var offset: Vector3i = Grid.OFFSETS[side]
			inward = -Vector3(float(offset.x), 0.0, -float(offset.y))
		inward.y = 0.0
		if inward.length() < 0.01:
			inward = facing_of(figure)
		figure.face_towards(inward, 0.0)
		return inward.normalized()
	var back: String = FarWays.way_back(ports.map.catalogue(), from, way, to)
	var goal: Vector3 = player_spot(to, back)
	if way.is_empty():
		figure.snap(goal)
		size_at_door(figure, to, 0.0)
		return facing_of(figure)
	# Along a trodden path (MapLayout.paths_drawn): over its course, not straight; a steep one and a sideways climb (an
	# up or down way, package P8) too, the course climbing as the ground under it does.
	var path: PathRecord = path_record(from, to)
	if path != null:
		return walk_path(figure, path, from, duration)
	if back == "up" or back == "down":
		# First seen on the new room's own way back, it is in the room from the start: climbed out of, or walked off.
		size_at_door(figure, to, 0.0)
		return come_out_of_way(figure, to, back, goal, duration)
	if back != MapPresentation.opposite(way) or FarWays.leaves_storey(ports.map.catalogue().layout, from, to) or FarWays.apart(ports.map.catalogue().layout, from, way, to):
		# A passage that climbed to another storey, or a level way to a room of the place drawn apart: the figure
		# comes in by the far room's door, on the side of its way back, and walks on to its spot. The storey it left
		# is no longer drawn to walk across, and across rooms that do not touch there is no floor to walk.
		var arrive: String = back if back != MapPresentation.opposite(way) else FarWays.arrival(ports.map.catalogue(), from, way, to)
		goal = player_spot(to, arrive)
		var door: Vector3 = doors_of(to).get(arrive, goal)
		figure.snap(door)
		size_at_door(figure, to, 0.0)
		var inward: Vector3 = goal - door
		inward.y = 0.0
		figure.face_towards(inward, 0.0)
		figure.move_path(ground_path(door, goal), duration)
		return inward.normalized() if inward.length() > 0.01 else facing_of(figure)
	# Along a road, on its line (road_stops()); else through the doors on the way, if any.
	var doors: PackedVector3Array = road_stops(from, to, way, figure.position, goal)
	if doors.is_empty():
		doors = doorways(from, to, way, figure.position, goal)
	if not doors.is_empty():
		return walk_through(figure, doors, goal, duration, to)
	var towards: Vector3 = goal - figure.position
	towards.y = 0.0
	figure.face_towards(towards)
	# Straight there: through the side the two rooms share, where it crosses it.
	size_at_door(figure, to, duration * side_crossed(from, way, figure.position, goal))
	figure.move_path(ground_path(figure.position, goal), duration)
	return towards.normalized() if towards.length() > 0.01 else facing_of(figure)

## How far apart the points of a road's line are taken for a walk along it (road_stops()), and how far the walk's
## stretches may cut inside that line before a point of it is kept as a stop.
const ROAD_WALK_STEP: float = 0.5
const ROAD_WALK_CUT: float = 0.06

## The points a figure walks through, in the world, on a step along a road between two rooms of one cell at full size
## beside each other (RoomFacts.unit_room()): the middle lines of the roads as each room's floor draws them before
## their meander, from where `start` stands on them in `from` on to the crossing (road_way_out()), and in `to` from the
## crossing to where `goal` is nearest the road it comes in by (road_path()), a stop only where the line bends
## (simplified()). Empty, so that the step walks as before (straight, or through doorways()), unless both rooms draw the
## road across their side and `start` and `goal` stand on their roads. Walked straight, the body cut inside a road's
## bend by up to 2.13 units (Old East Road 5170, Crossing of the Paths 3448).
func road_stops(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var stops := PackedVector3Array()
	var side: int = Grid.SIDES.find(way)
	if side < 0 or ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(from) or not ports.map.catalogue().rooms.has(to):
		return stops
	var layout: MapLayout = ports.map.catalogue().layout
	if layout.frame_of(from) != layout.frame_of(to) or not to in layout.beside(from, side) \
			or not RoomFacts.unit_room(layout, from) or not RoomFacts.unit_room(layout, to):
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
	# The crossing ends the one line and begins the other.
	for k: int in range(1, there):
		line.append(entering[k])
	line.append(goal)
	line = simplified(line, ROAD_WALK_CUT)
	for k: int in range(1, line.size() - 1):
		var point: Vector3 = line[k]
		# On the ground there, which slopes towards a side where the room beside is raised (MapElevation).
		if layout.has_elevation():
			point.y = ports.map.window().shaped.surface_at(point, point.y)
		stops.append(point)
	return stops

## The middle line of the road a built room has by `side` (MapTerrain.road_line(), before its meander), in the world,
## ROAD_WALK_STEP apart: the part of its roads that side is in (road_parts()), ordered to end at that side's crossing,
## or with `from_side` to begin there. Empty where the room draws no road by that side.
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

## One part of a room's roads (`record`, MapTerrain.road_record()) as its middle line in the world, ROAD_WALK_STEP apart,
## ordered to end at the crossing of its side `side`, or with `from_side` to begin there.
func part_line(id: String, record: Dictionary, part: Dictionary, side: int, from_side: bool) -> PackedVector3Array:
	var points := PackedVector3Array()
	var dims: Vector2 = record["scale"]
	var road_widths: Vector4 = record["widths"]
	var road_styles: Vector4 = record["styles"]
	var road_offsets: Vector4 = record["offsets"]
	var road_reach: Vector2 = record["reach"]
	for at: Vector2 in MapTerrain.road_line(part, road_widths, road_styles, road_offsets, road_reach,
			ROAD_WALK_STEP):
		points.append(ports.map.window().in_room(id, Vector3(at.x / dims.x, 0.0, at.y / dims.y)))
	# road_line() runs from the part's first side -- a road through from the west or the north, a corner from its first
	# side -- and an arm from its side in to the middle.
	var part_sides: Array = part["sides"]
	if (str(part["kind"]) == "arm" or TypedRead.int_val(part_sides[0]) == side) != from_side:
		points.reverse()
	return points

## The points of a built room's roads a figure standing at `start` walks through to leave it by `side`, after `start`
## and up to that side's crossing: along the road it stands on, and where that is not the road leaving by `side` -- a
## step turning at a junction -- to where the two lines meet and on along the other. Empty where the room draws no road
## by `side`, where `start` stands further off every road's line than that road's half-width, or where the two do not
## meet.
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
	# Where the road it stands on meets the one it leaves by: their points nearest each other.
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

## The index of the point of `points` nearest `at`, flat on the floor.
static func nearest_point(points: PackedVector3Array, at: Vector3) -> int:
	var best: int = 0
	var nearest: float = INF
	for k: int in range(points.size()):
		var off: float = Vector2(points[k].x - at.x, points[k].z - at.z).length_squared()
		if off < nearest:
			nearest = off
			best = k
	return best

## `points` without those the line between the points kept on either side passes within `cut` of, flat on the floor
## (Ramer-Douglas-Peucker); the first and the last are kept.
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

## The doors a figure goes through, in the window, on a step between rooms of two frames drawn in one whose
## two doors are not drawn in line: into a miniature, or out of it, by a way other than its own door, or by
## its own door drawn off the anchor's (MapLayout.drawn_across()). Of the door it leaves by and the one it
## comes in by, each that stands between `start` and `goal` along the way, nearer first; the one it comes
## in by only where it faces back along the way. So a small building drawn inside the room it opens into
## is left by its own door alone, not by the door of that room behind it (the Forsaken Inn). Empty for any
## other step, which goes straight to its spot.
func doorways(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var doors := PackedVector3Array()
	var layout: MapLayout = ports.map.catalogue().layout
	var side: int = Grid.SIDES.find(way)
	# Rooms beside each other share their doorway; so do two rooms of one space. A miniature's rooms are rooms
	# of the frame round it (MapLayout.realise()), and a way into one not drawn beside its room -- a small
	# building inside the room it opens into -- goes through its doors.
	if side < 0 or not ports.map.catalogue().rooms.has(from) or layout.frame_of(from) != layout.frame_of(to):
		return doors
	if to in layout.beside(from, side):
		# Through the stretch of the side the two share (RectIndex.way_crossing()), where the opening between them
		# is and the road crosses, when it is off the straight way between their spots: a room of another size than
		# a cell -- a room of a miniature beside the street it opens onto --, or two rooms of one cell whose road
		# crosses off the middle of their side (MapLayout.crossing_shift()), so that the body keeps to the road.
		# Between two rooms of one cell with no road across, whose side is open floor, it goes straight on.
		if RoomFacts.unit_room(layout, from) and RoomFacts.unit_room(layout, to):
			var view: MapRoomView = ports.map.window().views.get(from)
			if view == null or not view.road_data.has(Grid.SIDES[side]):
				return doors
		var crossing: Vector2 = RectIndex.way_crossing(layout, from, to)
		if is_nan(crossing.x):
			return doors
		var point := Vector3((crossing.x - ports.map.window().origin.x) * Grid.SIZE, (start.y + goal.y) * 0.5,
			-(crossing.y - ports.map.window().origin.y) * Grid.SIZE)
		var line: Vector3 = RectIndex.flat(goal - start, false)
		var along: float = clampf(RectIndex.flat(point - start, false).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
		if RectIndex.flat(point - (start + line * along), false).length() > DOORS_IN_LINE:
			if layout.has_elevation():
				point.y = ports.map.window().shaped.surface_at(point, point.y)
			doors.append(point)
		return doors
	if layout.space_of(from) == layout.space_of(to):
		return doors
	var arrive: int = (side + 2) % 4
	var leave: Vector3 = ports.map.window().in_room(from, RectIndex.door_local(layout, from, side))
	var enter: Vector3 = ports.map.window().in_room(to, RectIndex.door_local(layout, to, arrive))
	if RectIndex.flat(enter - leave, false).length() < DOORS_IN_LINE:
		return doors
	var out: Vector3 = RectIndex.flat(ports.map.window().placement(from).basis * RectIndex.side_normal(side))
	var facing: float = RectIndex.flat(ports.map.window().placement(to).basis * RectIndex.side_normal(arrive)).dot(-out)
	if on_the_way(leave, start, goal, out):
		doors.append(leave)
	if on_the_way(enter, start, goal, out) and facing >= MapLayout.WALK_FACING:
		doors.append(enter)
	# Nearer first along the way.
	if doors.size() == 2 and (enter - leave).dot(out) < 0.0:
		doors.reverse()
	# On the ground there, which slopes towards a side where the room beside is raised (MapElevation).
	if layout.has_elevation():
		for k: int in range(doors.size()):
			var door: Vector3 = doors[k]
			door.y = ports.map.window().shaped.surface_at(door, door.y)
			doors[k] = door
	return doors

## Whether a door stands between `start` and `goal` along the way `out` a step goes, a door itself counting:
## no further back than where the figure starts, and no further on than where it stops.
static func on_the_way(door: Vector3, start: Vector3, goal: Vector3, out: Vector3) -> bool:
	return (door - start).dot(out) > -0.05 and (goal - door).dot(out) > -0.05

## Walks a figure through `doors` and on to `goal` in one move, facing each stretch as it comes to it, and
## returns the way it faces at the end: into the room it has come to. The way round through the doors is
## given as much longer than `duration` as it is longer than the way straight there, as a way up or down
## is (come_out_of_way()), up to RoomWays.LONGEST_STEP, so that the figure keeps its pace. Given the room it
## walks `into`, it takes that room's size at a door (size_at_door()): going into a smaller room, at the last
## door on its way, after which it is inside; into a larger one, at the first, after which it has left the
## smaller one -- so that it always fits the smaller room's door.
func walk_through(figure: EntityView, doors: PackedVector3Array, goal: Vector3, duration: float, into: String = "") -> Vector3:
	var stops := PackedVector3Array(doors)
	stops.append(goal)
	var points := PackedVector3Array()
	# The heading of each stretch, and how far along the whole walk its end is.
	var headings: Array[Vector3] = []
	var reached: Array[float] = []
	var walked: float = 0.0
	var at: Vector3 = figure.position
	for stop: Vector3 in stops:
		var previous: Vector3 = at
		for point: Vector3 in ground_path(at, stop):
			walked += previous.distance_to(point)
			points.append(point)
			previous = point
		headings.append(RectIndex.flat(stop - at, false))
		reached.append(walked)
		at = stop
	var seconds: float = clampf(duration * walked / maxf(figure.position.distance_to(goal), 1.0), duration,
		maxf(duration, RoomWays.LONGEST_STEP))
	if not into.is_empty() and ports.map.catalogue() != null and ports.map.catalogue().rooms.has(into):
		var door: int = doors.size() - 1 if PlayScale.figure(ports.map.window(), into) < figure.scale.x else 0
		size_at_door(figure, into, seconds * reached[door] / maxf(walked, 0.001))
	var first: int = 0
	while first < headings.size() - 1 and headings[first].length() < 0.01:
		first += 1
	figure.face_towards(headings[first])
	figure.move_path(points, seconds)
	for k: int in range(first + 1, headings.size()):
		var heading: Vector3 = headings[k]
		if heading.length() < 0.01:
			continue
		Later.after(figure, seconds * reached[k - 1] / maxf(walked, 0.001), func() -> void:
			if figure.target_position == goal:
				figure.face_towards(heading))
	var last: Vector3 = headings[headings.size() - 1]
	return last.normalized() if last.length() > 0.01 else facing_of(figure)

## How far along a straight walk from `start` to `goal`, out of room `from` by its side `way`, the walk
## crosses that side: 0 to 1, a half where it goes nowhere along the way out.
func side_crossed(from: String, way: String, start: Vector3, goal: Vector3) -> float:
	var side: int = Grid.SIDES.find(way)
	if side < 0 or ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(from):
		return 0.5
	var out: Vector3 = RectIndex.flat(ports.map.window().placement(from).basis * RectIndex.side_normal(side))
	var edge: Vector3 = ports.map.window().in_room(from, RectIndex.side_normal(side) * Grid.SIZE * 0.5)
	var length: float = (goal - start).dot(out)
	if length < 0.01:
		return 0.5
	return clampf((edge - start).dot(out) / length, 0.0, 1.0)

## The points a figure walks through from one place to another across the floors of the rooms between:
## straight there, but on the ground, so that a walk from a raised room down the slope to the room
## beside it (MapElevation) goes down the slope rather than through the air or the ground. Just the
## end where the way is level.
func ground_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	if ports.map.catalogue() == null or not ports.map.catalogue().layout.has_elevation() or is_equal_approx(from.y, to.y) \
			and is_zero_approx(ports.map.window().shaped.surface_at(from.lerp(to, 0.5), from.y) - from.y) \
			and is_zero_approx(arch_over(from.lerp(to, 0.5))):
		points.append(to)
		return points
	const STEPS: int = 8
	for i: int in range(1, STEPS):
		var at: Vector3 = on_drawn_ground(from.lerp(to, float(i) / STEPS))
		points.append(at)
	points.append(to)
	return points

## How far an arched deck (BridgeArch) stands over its level at `point`, 0 off one: the hump a walk between two
## points of one height goes over, where the bridge's own view is the floor there and not a shaped room's.
func arch_over(point: Vector3) -> float:
	var field: GroundField = ground_field()
	var room: MapRoomView = field.level_room(point) if field != null else null
	return GroundHeight.deck_lift(room, point) if room != null and room.bridge else 0.0

## The side of `to` a body stepping in from `from` arrives by, across the boundary of a local space:
## `to`'s own way back to `from`, else the side the space's door or footprint faces. "" for a step
## that crosses none.
func arrival_side(from: String, to: String) -> String:
	if ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(from) or not ports.map.catalogue().rooms.has(to):
		return ""
	return str(RectIndex.crossing(ports.map.catalogue().layout, from, to).get("arrive", ""))

## Where the player stands in a room they came into from `came_from`: a little short of the middle,
## on the side they came in by, or a step off the stairwell they came up or down, so that the room
## and everyone in it lie ahead of them. The room's own player spot is used instead where a hand has
## placed one, and where the player did not walk in at all. Coming out of a local space whose model
## stands inside the room against that side, they stand in front of its door instead.
func player_spot(id: String, came_from: String) -> Vector3:
	return on_drawn_ground(StandClear.clear(ports.map.window().view_of(id) if ports.map.window() != null else null, spot_in_room(id, came_from)), id)

## A point put on the ground drawn under it, its own height where none is near: a room's floor plane is not its drawn
## ground on a hill room or beside a raised one (FIX.79: 526 of 3260 arrival spots were off by up to 2.8). With `room`,
## that room's own drawn ground (GroundHeight.in_room()), so a spot near another room's floor at another height stays on
## its own; a level room the land holds (`surfaced`) where GroundField.surface() finds it, its deck if it has one (7721's
## bank, ground audit f); else the ground there (GroundField.stand_y(), R.3).
func on_drawn_ground(point: Vector3, room: String = "") -> Vector3:
	if ports.map.catalogue() == null or ports.map.window() == null:
		return point
	var view: MapRoomView = ports.map.window().views.get(room) if not room.is_empty() else null
	if view != null and view.ground_facts.has_relief():
		point.y = view.global_transform.origin.y + GroundHeight.in_room(view, view.to_local(point))
		return point
	if view != null and view.surfaced and not view.bridge and ground_field() != null:
		var found: Dictionary = ground_field().surface(point.x, point.z, point.y, false)
		if str(found["room"]) == room and not is_nan(TypedRead.num(found, "ground_y")):
			point.y = TypedRead.num(found, "ground_y")
		return point
	# An arched deck (BridgeArch): the arch there, over the deck's level.
	if view != null and view.bridge and view.has_meta(GroundHeight.DECK_ARCH):
		point.y = view.global_transform.origin.y + GroundHeight.deck_lift(view, point)
		return point
	# A level floor, or the room not built yet: its own floor plane, never another room's ground found there.
	if not room.is_empty():
		return point
	var field: GroundField = ground_field()
	if field == null:
		return point
	point.y = field.stand_y(point.x, point.z, point.y, point.y)
	return point

## Where the player stands in a room they came into from `came_from`, on the room's floor plane (player_spot()).
func spot_in_room(id: String, came_from: String) -> Vector3:
	var anchor: Dictionary = ports.map.window().places(id).get("spot:player", {})
	if came_from.is_empty() or TypedRead.flag(anchor, "by_hand"):   # (a play zone's stand point, FEAT.268, over the room's spot)
		return ports.map.window().in_room(id, PlayZone.stand_of(PlayZone.of(id))) if PlayZone.has(id) else ports.map.window().spot(id, "player")
	var from_side: int = Grid.SIDES.find(came_from)
	if from_side >= 0 and ports.map.catalogue() != null:
		var inner: Dictionary = SpaceNesting.inner_footprint(ports.map.catalogue().layout, id, from_side)
		if not inner.is_empty():
			var towards: Vector3i = Grid.OFFSETS[from_side]
			var at: Vector2 = inner["at"]
			var size: Vector2 = inner["size"]
			var reach: float = at.x * towards.x + at.y * towards.y
			var depth: float = size.x if towards.x != 0 else size.y
			var front: float = reach - depth * 0.5 - PLAYER_INSET * 0.6
			return ports.map.window().in_room(id, Vector3(float(towards.x), 0.0, -float(towards.y)) * front)
		# Out of one of a place's other ways in whose model stands inside this room (MapLayout.side_door()): before
		# that model's door, wherever in the room it stands, not at the middle of the side (the cave's mouth in the
		# north-west corner of Forest under the Ridge, 5706: the body stood at the middle of the west side).
		# So too out of a way whose model a hand sized (`sized`): it reaches into the room by its `sized_front`, and the side's
		# spot stood the body inside it (MAPEDIT.1112, Before the Gate 5567: "i end up being drawn inside the castle gate").
		if TypedRead.flag(ports.map.catalogue().layout.side_door(id, from_side), "inside") \
				or ports.map.catalogue().layout.side_portal(id, from_side).has("sized"):
			return ports.map.window().in_room(id, LocalSpaceRoot.side_door_front(ports.map.catalogue(), ports.map.overlay(), id, from_side, PLAYER_INSET * 0.6))
	if came_from == "up" or came_from == "down":
		var stair: Vector3 = stair_point(id, came_from)
		# Toward the stand point, then on the plate, off the ways' floor (RoomArea.walked_in(); MAPEDIT.934: "lands exactly IN the tree").
		var inward: Vector3 = (ports.map.window().spot(id, "player") - stair) * Vector3(1.0, 0.0, 1.0)
		if inward.length() < 0.01: return stair
		var off: Vector3 = ports.map.window().placement(id).affine_inverse() * (stair + inward.normalized() * minf(STAIR_STEP * ports.map.window().drawn_scale(id), inward.length()))
		return ports.map.window().in_room(id, RoomArea.walked_in(ports.map.catalogue().layout, ports.map.window().places(id), id, Vector3(off.x, 0.0, off.z)))
	var side: int = Grid.SIDES.find(came_from)
	if side < 0:
		return ports.map.window().spot(id, "player")
	var offset: Vector3i = Grid.OFFSETS[side]
	# Just inside the door, in the room's own frame: in a small room, at its scale; on the road that comes in by
	# that side, where there is one (road_aside()); on its plate, off its ways (RoomArea.walked_in()); inside its active area (RoomArea.hold_in()).
	return RoomArea.hold_in(ports.map.window().view_of(id), ports.map.window().in_room(id, RoomArea.walked_in(ports.map.catalogue().layout, ports.map.window().places(id), id,
		Vector3(float(offset.x), 0.0, -float(offset.y)) * PLAYER_INSET + road_aside(id, side))))

## How far along its side the spot of a body come in by `side` moves (player_spot()), in the room's own frame (x
## east, z south, as MapWindow.in_room() takes it): onto the middle line of the road that comes in by that side,
## where it runs PLAYER_INSET in from the room's middle, as the floor draws it before its meander (MapTerrain.road_line():
## road_bend() on a road through or ending, road_corner()'s arc round a corner). Nothing where no road comes in by that
## side, and where the road has turned off before that depth. Since the crossings moved off the sides' middles
## (MapLayout.crossing_shift()) the spot on the room's axis stood up to 1.3 units off the road's line: at the edge of an
## earth road, beside a footpath in a room where it turns a corner.
##
## `drawn`, where given, stands for the room's record: the roads its floor will draw once it is built (path_points()).
func road_aside(id: String, side: int, drawn: Dictionary = {}) -> Vector3:
	var record: Dictionary = drawn if not drawn.is_empty() else road_record_of(id)
	var record_widths: Vector4 = record.get("widths", Vector4.ZERO)
	if record.is_empty() or record_widths[side] <= 0.0:
		return Vector3.ZERO
	# Where a hand has arranged the room's people -- its crowd in rings round a spot of its own rather than ahead of the
	# player (RoomOccupants.set_viewer()), or a keeper on a spot of theirs -- the player keeps the spot the hand arranged
	# them round: moved along the side as far as a road turning a tight corner takes it, 3.3 units, it could stand on a
	# place of the crowd's second ring round the room's middle (0.03 off one; 0.6 on the axis).
	var places: Dictionary = ports.map.window().places(id)
	if TypedRead.flag(TypedRead.dict(places, "spot:mobs"), "by_hand"):
		return Vector3.ZERO
	for role: String in RoomLayout.ROLES:
		if places.has("spot:" + role):
			return Vector3.ZERO
	# In the road's own units (MapTerrain.road_record()): the room's frame times its size in cells, x east and y south.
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
			# A road through, or ending in the room: the bend from its crossing towards the middle line, on either half.
			across = MapTerrain.road_bend(record_offsets[side], reach[axis], record_widths[side], depth)
		break
	if is_nan(across):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, across / dims.y) if axis == 0 else Vector3(across / dims.x, 0.0, 0.0)

## Where a road turning a corner (MapTerrain.road_parts(), "corner") runs across the axis of its side `side`, `depth` in
## from the room's middle, in the road's units (road_aside()): on the straight in from the crossing, or round the arc
## (MapTerrain.road_corner(), in whose frame the corner's first side is the west and its second the north); NAN past
## the arc, where the road has turned off along the other axis.
static func corner_across(part: Dictionary, record: Dictionary, side: int, depth: float) -> float:
	var road_styles: Vector4 = record["styles"]
	var road_offsets: Vector4 = record["offsets"]
	var road_reach: Vector2 = record["reach"]
	var frame: Dictionary = MapTerrain.road_corner(part, road_styles, road_offsets, road_reach)
	var turn: Vector2 = frame["turn"]
	var corner: Vector2 = frame["corner"]
	var hub: Vector2 = frame["hub"]
	var radius: float = frame["radius"]
	var part_sides: Array = part["sides"]
	var first: bool = side == TypedRead.int_val(part_sides[0])
	# Along the side's axis in the turned frame the spot is `depth` from the middle towards the side (-x or -y); the
	# straight holds its line across until the arc begins at the hub.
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

## A room's roads as its floor draws them (MapTerrain.road_record(), kept on the room by lay_floor()): {} where it has
## none or is not built.
func road_record_of(id: String) -> Dictionary:
	var view: MapRoomView = ports.map.window().view_of(id)
	return view.ground_facts.road_lines if view != null else {}

## The way a figure faces, flat on the floor. Its model faces +Z unturned.
static func facing_of(figure: Node3D) -> Vector3:
	return Vector3(sin(figure.rotation.y), 0.0, cos(figure.rotation.y))

## How far above the floor a way down still counts as looked at: its rim and railing, not the
## wall behind it seen straight ahead.
const FPS_WELL_RIM: float = 1.0

## The space a room's way up or down fills in the world, for the eyes to be on: the stairwell's
## floor, from the floor to the room above for a way up and from below the floor to its rim for a
## way down. An empty box where the room's layout has no stairwell for it.
func stairwell_box(id: String, way: String) -> AABB:
	var anchor: Dictionary = ports.map.window().places(id).get("exit:" + way, {})
	if anchor.is_empty():
		return AABB()
	var rect: Rect2 = RoomLayout.stairwell_rect(way, anchor)
	var floor_y: float = RoomLayout.point(anchor).y
	# A way on a side reaches only the other floor (RoomWays.reach_of()): up the face to the raised room
	# beside, or down it, where the rim is what the eyes are on.
	var reach: float = RoomWays.reach_of(anchor, way) if anchor.has("border") or anchor.has("reach") else Grid.LEVEL_HEIGHT
	var bottom: float = floor_y if way == "up" else floor_y - reach
	var top: float = floor_y + reach if way == "up" else floor_y + FPS_WELL_RIM
	# In the room's own units, carried to where the room's ground is drawn (MapWindow.ground_placement()): smaller in a
	# small room, at the land's scale in a mild miniature, whose ways stand on its ground.
	return ports.map.window().ground_placement(id) * AABB(Vector3(rect.position.x, bottom, rect.position.y),
		Vector3(rect.size.x, top - bottom, rect.size.y))

## Where a room's way up or down meets the floor -- the mouth a foot leaves it by, in front of the
## ladder, the foot of the flight, the rim of the hole -- or its player spot when it has none.
func stair_point(id: String, direction: String) -> Vector3:
	var anchors: Dictionary = ports.map.window().places(id)
	if anchors.has("exit:" + direction):
		var anchor: Dictionary = anchors["exit:" + direction]
		if anchor.has("way"):
			var mouth: Vector3 = ports.map.window().in_ground(id, RoomWays.in_room(direction, anchor, RoomWays.mouth(anchor)))
			# On the ground there, which slopes near a side where a room beside is raised (MapElevation).
			if anchor.has("border"):
				mouth.y = ports.map.window().shaped.surface_at(mouth, mouth.y)
			return mouth
		return ports.map.window().in_ground(id, RoomLayout.point(anchor))
	return ports.map.window().spot(id, "player")

## Brings a figure out of a room's way up or down and on to `goal`: from where it is first seen on
## the way (RoomWays.route) to the mouth and off into the room, in one move. On a ladder, a rope,
## rock or a trunk it climbs, with the climbing clip, facing the way, then turns and walks; on
## stairs and slopes it walks the whole of it. The walk off takes the step's time as any step
## does, and the way adds its own share at about the walking pace (RoomWays.way_seconds()). Returns the way it then
## faces.
func come_out_of_way(figure: EntityView, id: String, direction: String, goal: Vector3, duration: float) -> Vector3:
	var anchor: Dictionary = ports.map.window().places(id).get("exit:" + direction, {})
	if not anchor.has("way"):
		figure.snap(stair_point(id, direction))
		var ahead: Vector3 = goal - figure.position
		ahead.y = 0.0
		figure.face_towards(ahead)
		figure.move_to(goal, duration)
		return ahead.normalized() if ahead.length() > 0.01 else facing_of(figure)
	var points := PackedVector3Array()
	# The end of a pair that the other room draws (WayRules.one_drawer(): its arrow alone): the figure takes the drawn piece, in the
	# room it leaves, from its mouth to its far end, and only then comes in at this end (review 2026-10-18 E24: "the char goes up,
	# hidden in the mountain and then appears in the room in NW corner").
	var climb_anchor: Dictionary = anchor
	var climb_direction: String = direction
	if RoomWays.arrow_only(anchor) and not anchor.has("ground_route"):
		var far: String = RoomWays.far_end(ports.map.catalogue(), id, direction)
		var back: String = MapPresentation.opposite(direction)
		var drawn: Dictionary = ports.map.window().places(far).get("exit:" + back, {}) if not far.is_empty() else {}
		if drawn.has("way") and not RoomWays.arrow_only(drawn) and not drawn.has("ground_route"):
			var out_of: PackedVector3Array = RoomWays.route(drawn, back)
			for k: int in range(out_of.size() - 1, -1, -1):
				points.append(ports.map.window().in_ground(far, RoomWays.in_room(back, drawn, out_of[k])))
			climb_anchor = drawn
			climb_direction = back
	for local: Vector3 in RoomWays.route(anchor, direction):
		points.append(ports.map.window().in_ground(id, RoomWays.in_room(direction, anchor, local)))
	var on_way: float = 0.0
	for i: int in range(points.size() - 1):
		on_way += points[i].distance_to(points[i + 1])
	var off_way: float = points[points.size() - 1].distance_to(goal)
	points.append(goal)
	var seconds: float = RoomWays.way_seconds(on_way, duration)
	figure.snap(points[0])
	var off: Vector3 = goal - points[points.size() - 2]
	off.y = 0.0
	var climbed: bool = str(climb_anchor["way"]) in RoomWays.CLIMBED
	var facing: Vector3 = Basis(Vector3.UP, RoomLayout.exit_turn(climb_direction, climb_anchor)) \
		* RoomWays.climb_facing(climb_anchor, climb_direction)
	if climbed:
		figure.face_towards(facing, 0.0)
	else:
		var first: Vector3 = points[1] - points[0]
		first.y = 0.0
		figure.face_towards(first if first.length() > 0.01 else off)
	figure.move_path(points, seconds)
	# The climb is the stretch up to the foot of the way, the points before the mouth.
	var climbing: float = 0.0
	for i: int in range(points.size() - 3):
		climbing += points[i].distance_to(points[i + 1])
	if climbed:
		var total: float = on_way + off_way
		# How far the climb rises (or falls: it is played backwards going down), for the clip's pace.
		var rise: float = points[points.size() - 3].y - points[0].y if points.size() >= 3 else 0.0
		RoomWaysBuilder.climb(figure, seconds * climbing / maxf(total, 0.01), facing, total / maxf(seconds, 0.01), rise)
	elif off.length() > 0.01:
		# Off the last step, it turns to the room.
		var turn_at: float = seconds * on_way / maxf(on_way + off_way, 0.01)
		Later.after(figure, turn_at, func() -> void:
			if figure.target_position == goal:
				figure.face_towards(off))
	return off.normalized() if off.length() > 0.01 else facing_of(figure)

func can_animate(from: String, to: String) -> bool:
	for side: int in range(4):
		var direction: String = Grid.SIDES[side]
		if not to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction): continue
		var flags: Array = ports.map.catalogue().rooms[from]["exits"][direction]["flags"]
		if "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags: return false
		if RectIndex.adjacent(ports.map.catalogue().layout, from, to, side):
			return true
	return false

# --- The walk along a trodden path (docs/current/ground-and-ways.md, "Trodden paths"; package P4) ----------------------------------
# Where the layout draws a way as a trodden path (MapLayout.path_of(), PathRules) the figure walks its course rather
# than cutting straight or being put in its place: out of its room by the named side's crossing, along the road line
# through each free cell -- and round the corner of a K's or an X's open room --, as the floor and the land draw it
# (MapTerrain.road_line() on the cell's two crossings), and in by the far room's side the course enters to its spot. On
# the ground: a room's drawn ground in the rooms (ports.map.window().shaped.surface_at()), the land's over the free cells (LandHeight,
# the land's own shader's height on the CPU); a river's channel and the water under a bridge are level.

# A step walks a path's course while the layout draws the paths (MapLayout.paths_drawn, off until the path rules'
# switch turns it on with ExitLines.use_paths): off, every step walks as it did.
## The land's height the walk reads over the free cells. Worked out from the land as it is drawn at each walk
## (land_height()); a test sets it with `land_fixed`.
var land: LandHeight = null
var land_fixed: bool = false

## How fast a path is walked at most, in cells per step's time: a step crosses a cell (Grid.SIZE) in its time, at a jog
## (EntityView.WORLD_PACE); a longer course is given longer, so that it is walked at most this much faster than a
## step, and stays a jog (under the run's threshold, sqrt(jog x run) = 1.3 of the jog's speed, for a body of the
## mannequin's height at the third of a second a live step takes).
const PATH_PACE: float = 1.25
## The longest a step along a path is given, however long the course: three free cells and a bend at PATH_PACE take
## about 1.4 s at a third of a second a step.
const PATH_LONGEST_STEP: float = 1.6
## How far a walk's stretches may cut inside the course before a point of it is a turn the figure faces anew.
const PATH_TURN_CUT: float = 0.35
## The ways a path may be keyed by (MapLayout.path_of()): the compass, and up and down for a sideways climb (package P8).
const PATH_WAYS: Array[String] = ["west", "north", "east", "south", "up", "down"]

## The path (PathRecord) a step from `from` to `to` walks while the layout draws paths (MapLayout.paths_drawn): the
## record of a way between the two, either end of it, steep or not (package P8): a compass way, or an up or down way
## drawn as a sideways climb; null for none, or with paths not drawn.
func path_record(from: String, to: String) -> PathRecord:
	var direction: String = path_way(from, to)
	return ports.map.catalogue().layout.path_of(from, direction) if not direction.is_empty() else null

## The way from `from` to `to` drawn as a path the figure walks (path_record()), or "".
func path_way(from: String, to: String) -> String:
	if ports.map.catalogue() == null or not ports.map.catalogue().layout.paths_drawn or not ports.map.catalogue().rooms.has(from) \
			or not ports.map.catalogue().rooms.has(to):
		return ""
	var layout: MapLayout = ports.map.catalogue().layout
	if layout.frame_of(from) != MapLayout.WORLD or ports.map.window().active_frame != MapLayout.WORLD:
		return ""
	for direction: String in PATH_WAYS:
		if not to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction):
			continue
		var flags: Array = ports.map.catalogue().rooms[from]["exits"][direction]["flags"]
		if "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags:
			continue
		var path: PathRecord = layout.path_of(from, direction)
		if path == null:
			continue
		if (path.from == from and path.to == to) or (path.from == to and path.to == from):
			return direction
	return ""

## The side of `to` a figure stepping from `from` comes in by: the side a path's course enters it by (walk_path()),
## else the way back of the step's way. What the navigator should keep as the side the body came from
## (MapExplorer.body_came_from) once paths are walked, so that the crowd stands round the spot the walk ends on.
func came_in_by(from: String, to: String, way: String) -> String:
	var path: PathRecord = path_record(from, to)
	if path != null:
		var crossings: Array[PathRecord.Crossing] = walk_crossings(path, from)
		return Grid.SIDES[(crossings[crossings.size() - 1].side + 2) % 4]
	return FarWays.way_back(ports.map.catalogue(), from, way, to)

## A path's crossings in the order a figure leaving `from` meets them: the record's own from its `from`, else turned
## round -- each crossing the same line, crossed from the cell on its other side.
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

## Where a course crosses a side of the cell `cell`, as the floor's roads read their offsets (terrain.gdshader's
## road_offsets): in units from the side's middle, east along a north or south side, south along a west or east one.
## MapPresentation.path_offset() for a room of one cell standing in `cell` -- the crossing's -0.5 to 0.5 of the side
## taken from the cell's middle, kept half the trail's width and PATH_CORNER_CLEAR from the corners --, so that the
## walk, the floors' arms (P2) and the land's path over a free cell (P3) cross at one point.
static func cell_offset(cell: Vector2i, side: int, crossing: PathRecord.Crossing) -> float:
	var along: float = (float(crossing.cell.x) + crossing.offset - cell.x) if side % 2 == 1 \
		else -(float(crossing.cell.y) + crossing.offset - cell.y)
	var reach: float = maxf(Grid.SIZE * 0.5 - path_width() * 0.5 - MapPresentation.PATH_CORNER_CLEAR, 0.0)
	return clampf(along * Grid.SIZE, -reach, reach)

## The width a path is drawn at: the eased trail's the floors draw its arms in (RoomWays.TRAIL).
static func path_width() -> float:
	return float(RoomWays.TRAIL["width"])

## A cell's middle in the window, on the storey `storey`.
func cell_middle(cell: Vector2i, storey: int) -> Vector3:
	var origin: Vector3i = ports.map.window().origin
	return Vector3((cell.x - origin.x) * Grid.SIZE, (storey - origin.z) * Grid.LEVEL_HEIGHT, -(cell.y - origin.y) * Grid.SIZE)

## Where a crossing is, in the window, on the storey `storey`: on the side of its cell, cell_offset() off its middle.
func crossing_point(crossing: PathRecord.Crossing, storey: int) -> Vector3:
	var off: float = cell_offset(crossing.cell, crossing.side, crossing)
	var along: Vector3 = Vector3(off, 0.0, 0.0) if crossing.side % 2 == 1 else Vector3(0.0, 0.0, off)
	return cell_middle(crossing.cell, storey) + RectIndex.side_normal(crossing.side) * Grid.SIZE * 0.5 + along

## The middle line of a path through one cell, in by side `in_side` and out by `out_side`, the two crossing at `offsets`
## (as the floor's road_offsets: cell_offset(), or an open room's drawn roads'), as MapTerrain.road_line() draws a trail
## with those two sides: on through to the opposite side, or round the corner to the next. In the cell's own units from
## its middle, x east and y south, ROAD_WALK_STEP apart, from the side it comes in by.
static func cell_line(in_side: int, out_side: int, offsets: Vector4) -> PackedVector2Array:
	var widths := Vector4.ZERO
	widths[in_side] = path_width()
	widths[out_side] = path_width()
	var parts: Array[Dictionary] = MapTerrain.road_parts(widths)
	var line: PackedVector2Array = MapTerrain.road_line(parts[0], widths, Vector4.ZERO, offsets, Vector2.ONE * Grid.SIZE * 0.5,
		ROAD_WALK_STEP)
	var first_sides: Array = parts[0]["sides"]
	if TypedRead.int_val(first_sides[0]) != in_side:
		line.reverse()
	return line

## The middle line of a path's arm in a room of one cell, from its crossing of `side` (`crossing`, where the floors put
## it: MapPresentation.path_offset()) in to the room's middle (MapTerrain.road_line(), an arm), in the window,
## ROAD_WALK_STEP apart: the arm the floor draws where no road of its own was on that side.
func arm_line(id: String, side: int, crossing: PathRecord.Crossing) -> PackedVector3Array:
	var widths := Vector4.ZERO
	var offsets := Vector4.ZERO
	widths[side] = path_width()
	offsets[side] = MapPresentation.path_offset(ports.map.catalogue().layout, id, side, crossing, path_width())
	var points := PackedVector3Array()
	for at: Vector2 in MapTerrain.road_line({"kind": "arm", "sides": [side], "capped": false}, widths, Vector4.ZERO, offsets,
			Vector2.ONE * Grid.SIZE * 0.5, ROAD_WALK_STEP):
		points.append(ports.map.window().in_room(id, Vector3(at.x, 0.0, at.y)))
	return points

## The points a figure at `start` walks through along a path from `from`, to the spot it stops on in the far room
## (the last point), in the window and on the ground; with, in "entry", the index of the point it crosses into the far
## room at. Out of `from` along the road it stands on to the crossing of the course's first side (road_way_out(), where
## the room's floor draws the path's arm; else along the arm's line, arm_line(), from its point nearest `start`; straight
## to the crossing from a room larger than a cell), through each cell between on its road line (cell_line()), and in by
## the last crossing along the far room's arm to where it is nearest the spot, and on to the spot.
func path_points(path: PathRecord, from: String, start: Vector3) -> Dictionary:
	var layout: MapLayout = ports.map.catalogue().layout
	var to: String = path.to if path.from == from else path.from
	var crossings: Array[PathRecord.Crossing] = walk_crossings(path, from)
	var storey: int = layout.storey_of(from)
	var enter: int = (crossings[crossings.size() - 1].side + 2) % 4
	var last: PathRecord.Crossing = crossings[crossings.size() - 1]
	var goal: Vector3 = player_spot(to, Grid.SIDES[enter])
	# A room not built yet (the window builds the rooms round the body's over the frames after a step) has no road
	# record to stand the spot on its road by (road_aside()): the arm its floor will draw stands in for it, so that the
	# walk ends on the arm, where player_spot() puts the body once the room is built.
	if road_record_of(to).is_empty() and RoomFacts.unit_room(layout, to) \
			and not TypedRead.flag(TypedRead.dict(ports.map.window().places(to), "spot:player"), "by_hand") \
			and SpaceNesting.inner_footprint(layout, to, enter).is_empty():
		var widths := Vector4.ZERO
		var offsets := Vector4.ZERO
		widths[enter] = path_width()
		offsets[enter] = MapPresentation.path_offset(layout, to, enter, last, path_width())
		var step: Vector3i = Grid.OFFSETS[enter]
		goal = ports.map.window().in_room(to, Vector3(float(step.x), 0.0, -float(step.y)) * PLAYER_INSET
			+ road_aside(to, enter, MapTerrain.road_record(widths, widths, Vector4.ZERO, offsets, Vector2.ONE)))
	var points := PackedVector3Array()
	# Which room each point is in, "" over a free cell.
	var rooms: Array[String] = []
	# Out of the room it leaves.
	var first: PathRecord.Crossing = crossings[0]
	var leaving: PackedVector3Array = PackedVector3Array()
	var record: Dictionary = road_record_of(from)
	var record_widths: Vector4 = record.get("widths", Vector4.ZERO)
	if not record.is_empty() and record_widths[first.side] > 0.0:
		leaving = road_way_out(from, first.side, start)
	if leaving.is_empty() and RoomFacts.unit_room(layout, from):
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
	# Through each cell between: a free cell, or the open room a K or an X turns in.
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
		# An open room's floor draws its two arms where its roads are: a road already on a side keeps its own offset.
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
	# Into the room it goes to.
	var entry: int = points.size() - 1
	var entering := PackedVector3Array()
	var there: Dictionary = road_record_of(to)
	var there_widths: Vector4 = there.get("widths", Vector4.ZERO)
	if not there.is_empty() and there_widths[enter] > 0.0:
		entering = road_path(to, enter, true)
	if entering.is_empty() and RoomFacts.unit_room(layout, to):
		entering = arm_line(to, enter, last)
	if not entering.is_empty():
		var nearest: int = nearest_point(entering, goal)
		for k: int in range(1, nearest + 1):
			points.append(entering[k])
			rooms.append(to)
	points.append(goal)
	rooms.append(to)
	place_on_ground(points, rooms, path, from, start)
	return {"points": points, "rooms": rooms, "entry": entry, "goal": goal, "to": to, "waters": path_waters(points, rooms)}

## How a figure is in the water at each point of a path's walk (place_on_ground()), by the surface query there: in a
## room, as water_at() says of its feet there (swum in its channel, walked on its painted bank); over a free cell, open
## water swum ("swim"), under a deck floated ("float"), anything else walked ("").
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

## Stands the points of a path's walk on the ground (path_points()), by the one surface query (GroundField.stand_y(),
## R.3 P1): in a room, on its ground as drawn, looked for from its floor (the room's middle); over a free cell of the
## ground floor, on the land as drawn (land_height(), LandHeight.drawn_at()). Over a river's channel and the water under
## a bridge, and over the land where it is not drawn, they run straight from the height before to the height after.
## A room's water is painted on its floor, so a point over it stands at the water's surface; how the figure is in the
## water along the walk is path_waters()'.
func place_on_ground(points: PackedVector3Array, rooms: Array[String], path: PathRecord, from: String, start: Vector3) -> void:
	# The land is the ground floor's: a path on a storey over it or under it does not walk on it.
	var on_land: LandHeight = land_height() if ports.map.catalogue().layout.storey_of(from) == 0 else null
	var field: GroundField = ground_field()
	field.land = on_land
	var level: bool = path.river or path.kind == PathRecord.UNDER
	# The walk's points are the window's (MapWindow.in_room()), the field's the world's.
	var space: Transform3D = ports.map.window().global_transform if ports.map.window().is_inside_tree() else Transform3D.IDENTITY
	var back: Transform3D = space.affine_inverse()
	var to: String = path.to if path.from == from else path.from
	var known: Array[bool] = []
	for k: int in range(points.size()):
		var point: Vector3 = points[k]
		var room: String = rooms[k]
		var found: bool = false
		var global: Vector3 = space * point
		# A room's ground: the two rooms' always, an open room's between only on dry land.
		if not room.is_empty() and (room == from or room == to or not level):
			var hint: Vector3 = space * ports.map.window().center(room)
			var y: float = field.stand_y(global.x, global.z, hint.y, NAN, 0.0)
			if not is_nan(y):
				point.y = (back * Vector3(global.x, y, global.z)).y
				found = true
			else:
				# No room built there yet: its floor, as the walk always stood it there.
				point.y = ports.map.window().center(room).y
				found = true
		elif room.is_empty() and not level and on_land != null:
			var y: float = on_land.drawn_at(Vector2(global.x, global.z))
			if not is_nan(y):
				point.y = (back * Vector3(global.x, y, global.z)).y
				found = true
		points[k] = point
		known.append(found)
	# The rest straight between the heights round them, by the distance walked.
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

## The land's height as it is drawn now (LandHeight), from the land's own material and images; null where the land is
## not drawn (no surface, another frame, under the ground). `land` as it is with `land_fixed`. It is kept as `land`,
## the land a walk stands on (ground_field()): whoever only wants to look asks land_now(), the click drawn_field().
func land_height() -> LandHeight:
	land = land_now()
	return land

## land_height() without keeping it: `land` is left as the last walk worked it out. The map camera reads the land
## every frame (CameraController.land_under()), the click as it is drawn (drawn_field()); through land_height() the
## camera replaced the land under a walk under way with each frame's.
func land_now() -> LandHeight:
	if land_fixed:
		return land
	if ports.map.terrain == null:
		return null
	return ports.map.terrain.land_snapshot(ports.map.catalogue())

## Walks a figure along a path (path_points()) from where it stands to its spot in the far room, and returns the way it
## then faces. The course is given as long as it needs to be walked at PATH_PACE, at least the step's `duration` and at
## most PATH_LONGEST_STEP; the figure faces each stretch where the course turns (PATH_TURN_CUT), and takes the far room's
## size where it crosses into it (size_at_door()).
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
	# How it is in the water along the course (path_waters()), for body_water(): each change where the course crosses
	# from one point to the next, halfway between them, and the walk's end.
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
	# The turns: the points the course keeps cut to PATH_TURN_CUT, and how far along the walk each is.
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
	for k: int in range(first + 1, headings.size()):
		var heading: Vector3 = headings[k]
		if heading.length() < 0.01:
			continue
		Later.after(figure, seconds * starts[k] / maxf(walked, 0.001), func() -> void:
			if figure.target_position == goal:
				figure.face_towards(heading))
	var last: Vector3 = headings[headings.size() - 1] if not headings.is_empty() else Vector3.ZERO
	return last.normalized() if last.length() > 0.01 else facing_of(figure)

## How long a path `walked` units long is walked in, for a step of `duration`: at PATH_PACE cells a step's time at most,
## no quicker than the step, no longer than PATH_LONGEST_STEP (or the step, where that is longer).
static func path_seconds(walked: float, duration: float) -> float:
	var pace: float = PATH_PACE * Grid.SIZE / maxf(duration, 0.001)
	return clampf(walked / pace, duration, maxf(duration, PATH_LONGEST_STEP))

## How long the camera takes to close in, or go out, to the size of the figure it follows: most of the way.
const ROOM_SCALE_SECONDS: float = 0.35
## The size a figure walking into a room takes on where it passes the door (size_at_door()), by the figure's
## instance id: the room's drawn scale, and the tween that gives it at the door. That tween is made with the
## walk's own (EntityView.move_path()), so both are stepped by the same frames: a countdown in _process() did
## not count the frame the step was issued in, which the walk's tween does, and after a long frame (the land's
## mask, 0.4 s) the figure came through the door at its old size.
var _door_sizes: Dictionary[int, float] = {}
var _door_tweens: Dictionary[int, Tween] = {}

## Sizes the body, and the ghost while one is out, to the rooms they are in -- at a door on a walk -- and
## eases the camera to the size of the one it follows. Without a ghost out, the ghost is kept at the body's
## size, which a ghost let out starts from.
func fit_to_room(delta: float) -> void:
	if ports.map.catalogue() == null or ports.map.loading():
		return
	fit_figure(ports.body.actor, ports.body_view.body_room)
	if ports.body_view.peeking:
		fit_figure(ports.body.ghost, ports.body_view.current)
	else:
		drop_door(ports.body.ghost.get_instance_id())
		stand_at_size(ports.body.ghost, ports.body.actor.scale.x)
	var followed: EntityView = ports.body.ghost if ports.body_view.peeking else ports.body.actor
	room_scale = eased(room_scale, followed.scale.x, delta, PlayScale.ease_seconds(self, ports.body_view.current if ports.body_view.peeking else ports.body_view.body_room, ROOM_SCALE_SECONDS))
	ports.body.rig.room_scale = room_scale

## One frame of a figure's size in room `id`: the size of the room it walks from until it passes the door
## (size_at_door()), and from there on, as whenever no step is under way, the room's own, which an edit may
## change.
func fit_figure(figure: EntityView, id: String) -> void:
	if _door_sizes.has(figure.get_instance_id()):
		return
	stand_at_size(figure, PlayScale.figure(ports.map.window(), id) if ports.map.catalogue().rooms.has(id) else 1.0)

## Gives a figure the size room `id` is drawn at (MapWindow.drawn_scale()) where it passes the door into it,
## `seconds` from now, or at once for 0 -- a cut, a way up or down, whose foot is in the room. A tween of the
## figure's own gives it at the door, made in the same frame as the walk's (see _door_sizes).
func size_at_door(figure: EntityView, id: String, seconds: float) -> void:
	var key: int = figure.get_instance_id()
	var size: float = PlayScale.figure(ports.map.window(), id)
	drop_door(key)
	if seconds <= 0.0 or is_equal_approx(size, figure.scale.x):
		stand_at_size(figure, size)
		return
	_door_sizes[key] = size
	var at_door: Tween = figure.create_tween()
	at_door.tween_interval(seconds)
	at_door.tween_callback(func() -> void:
		_door_sizes.erase(key)
		_door_tweens.erase(key)
		stand_at_size(figure, size))
	_door_tweens[key] = at_door

func door_tween(figure: EntityView) -> Tween:
	return _door_tweens.get(figure.get_instance_id())

## Forgets the size a figure was to take at a door, and the tween that would have given it.
func drop_door(key: int) -> void:
	if _door_tweens.has(key):
		_door_tweens[key].kill()
		_door_tweens.erase(key)
	_door_sizes.erase(key)

## Gives a figure still short of the door of the room it was walking into that room's size at once, as it
## sets off again: a step taken before the last one's walk was over starts in that room.
func settle_size(figure: EntityView) -> void:
	var key: int = figure.get_instance_id()
	if _door_sizes.has(key):
		stand_at_size(figure, _door_sizes[key])
		drop_door(key)

## Stands a figure at `size`, and the mount it rides with it: the player's own mount carries the player
## through the door, and the crowd leaves it at the player's size (RoomOccupants.set_room_scale()).
func stand_at_size(figure: EntityView, size: float) -> void:
	if not is_equal_approx(figure.scale.x, size):
		figure.scale = Vector3.ONE * size
	var mount: EntityView = figure.saddle.mount
	if mount != null and is_instance_valid(mount) and not is_equal_approx(mount.scale.x, size):
		mount.scale = Vector3.ONE * size

## A step of an ease from `value` to `target`: most of the way in ROOM_SCALE_SECONDS, and there once near. By
## the time the frame took, so that a long frame -- the window building the rooms round a room jumped to --
## does not snap it there: the share was the frame's time times the rate, all of it in a frame of 0.12 s.
static func eased(value: float, target: float, delta: float, seconds: float = ROOM_SCALE_SECONDS) -> float:
	var next: float = lerpf(value, target, 1.0 - exp(-delta * 3.0 / seconds))
	return target if absf(next - target) < 0.004 else next
