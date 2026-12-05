class_name MazeRule
extends RefCounted

# Whether a room belongs to a maze, where exits out of order are the point: the one rule the exit lines
# (ExitLines.jumps_of()), the far ways' words (FarWays) and the exit warnings, the room panel's "oneway" and the
# minimap's one-way strokes (MapPresentation.maze_room(), says_one_way()) read, so that none of them scribbles over a
# maze. The rule is the map survey's of 2026-09-25, on MMapper's own grid: a maze is where the rooms are, whatever
# frame the layout gives them. It lived in ExitLines, the world layer, where the presentation could not reach it,
# and moved here on 2026-10-02.
#
# A catalogue holds its one rule (MapCatalogue.maze), which holds the catalogue weakly and is told the overlay the
# map is laid out for: by LayoutPipeline.commit(), and by ExitLines.adopt() for a window made without the pipeline
# (the tests, the tools). What it works out is kept: everything until another overlay is adopted (adopt()), and what
# reads a room's sky (RoomSky, over the layout and the overlay's stated skies) until the catalogue's layout is another
# or was laid out again (MapLayout.version). Asked a second time a room costs a look-up. Main thread, as the lines,
# the room views and the HUD are. It reads the map whole, not as the character knows it.
#
# Two other notions of a maze are NOT this rule and answer other questions:
#   - MazeMist.is_maze() (src/runtime/world/maze_mist.gd): any room with a RANDOM side, for the mist drawn over it;
#   - SpaceRulesFrames.find_mazes() (src/shared/map/space_rules_frames.gd): the survey's maze flag per patch of rooms, for
#     the local spaces the rules make.

## How near rooms of one name must stand, in cells, and how many of them, for exits out of order among them to be a
## maze of them rather than a place drawn out of place.
const REACH: int = 5
const COMPANY: int = 3

var _map: WeakRef
## The overlay the skies are read with (adopt()), held weakly: an overlay holds its catalogue.
var _overlay: WeakRef
## The layout what reads a room's sky was worked out on, and its count of changes then. A layout holds no catalogue,
## so holding it closes no ring; one laid out again is let go the next time the rule is asked.
var _layout: MapLayout
var _version: int = -1
## Worked out once: whether a room is a maze's and whether it is the heart of one (which read the sky), and whether
## it says so of itself, how many of its ways are out of order, and the rooms of its name near it (the map alone).
var _maze: Dictionary[String, bool] = {}
var _core: Dictionary[String, bool] = {}
var _seed: Dictionary[String, bool] = {}
var _odd: Dictionary[String, int] = {}
var _namesakes: Dictionary[String, Array] = {}
## The words that name a maze: the map's rules' `maze_name` (RuleSettings.regex()), asked for once.
var _names: RegEx

func _init(map: MapCatalogue) -> void:
	_map = weakref(map)

## Tells the rule which overlay the map is laid out for; everything worked out for another is forgotten.
func adopt(overlay: MapOverlay) -> void:
	var held: MapOverlay = _overlay.get_ref() if _overlay != null else null
	if is_same(held, overlay):
		return
	forget()
	_overlay = weakref(overlay) if overlay != null else null

## Forgets everything worked out: for a map whose rooms changed under the rule (a test's, built room by room).
func forget() -> void:
	_maze.clear()
	_core.clear()
	_seed.clear()
	_odd.clear()
	_namesakes.clear()
	_names = null

## How many rooms' answers are kept (is_maze()), for the tests.
func kept() -> int:
	return _maze.size()

## Whether a room belongs to a maze, where exits out of order are the point and a line or a warning would only
## scribble over it: a room with a way along the ground that loops back to it or leads at random, a room whose name
## says so (the rules' `maze_name`), and a wilderness of rooms of one name joined out of order -- the Old Forest, the
## Barrow-downs, the Midgewater Marshes, Woody End, the Broken Forest. False for a room the map does not hold.
func is_maze(id: String) -> bool:
	var map: MapCatalogue = _map.get_ref()
	if map == null:
		return false
	var layout: MapLayout = map.layout
	if layout.version != _version or layout != _layout:
		# What read a room's sky was read on another layout.
		_maze.clear()
		_core.clear()
		_version = layout.version
		_layout = layout
	if _maze.has(id):
		return _maze[id]
	if not map.rooms.has(id):
		return false
	var found: bool = _seeded(map, id) or _heart(map, id)
	if not found and _odd_ways(map, id) >= 1:
		for other: String in _near(map, id):
			if _heart(map, other):
				found = true
				break
	_maze[id] = found
	return found

## A room that is a maze's on its own: a way along the ground that loops back to it or leads at random, or a name
## that says it is one (RuleSettings.maze_name, whole words, as the map survey read them).
func _seeded(map: MapCatalogue, id: String) -> bool:
	if _seed.has(id):
		return _seed[id]
	var found: bool = false
	var exits: Dictionary = map.rooms[id]["exits"]
	for direction: String in Grid.SIDES:
		var random: bool = "RANDOM" in (exits.get(direction, {}) as Dictionary).get("flags", [])
		for to: String in ExitRule.of_room(map.rooms, id, direction):
			if to == id or random:
				found = true
	if not found:
		if _names == null:
			_names = map.rule_settings.regex("maze_name")
		found = _names.search(str(map.rooms[id].get("name", "")).to_lower()) != null
	_seed[id] = found
	return found

## The heart of a maze of one name: a room with two ways or more out of order among COMPANY rooms of its name or
## more nearby, two of them with a way out of order too, under the open sky or with a maze's own room among them.
## A hall under rock drawn stretched is not a maze.
func _heart(map: MapCatalogue, id: String) -> bool:
	if _core.has(id):
		return _core[id]
	var found: bool = false
	if _odd_ways(map, id) >= 2:
		var near: Array = _near(map, id)
		if near.size() >= COMPANY:
			var out_of_order: int = 0
			var seeded: bool = _seeded(map, id)
			for other: String in near:
				if _odd_ways(map, other) >= 1:
					out_of_order += 1
				if _seeded(map, other):
					seeded = true
			if out_of_order >= 2:
				found = seeded or RoomSky.sky_of(map, _overlay.get_ref() if _overlay != null else null, id) == RoomSky.OPEN
	_core[id] = found
	return found

## How many of a room's ways along the ground do not lead to the room MMapper drew across that side.
func _odd_ways(map: MapCatalogue, id: String) -> int:
	if _odd.has(id):
		return _odd[id]
	var count: int = 0
	var here: Vector3i = map.coordinate(id)
	for side: int in range(4):
		for to: String in ExitRule.of_room(map.rooms, id, Grid.SIDES[side]):
			if map.coordinate(to) - here != Grid.OFFSETS[side]:
				count += 1
	_odd[id] = count
	return count

## The other rooms of a room's name on its level within REACH cells of it, on MMapper's grid.
func _near(map: MapCatalogue, id: String) -> Array:
	if _namesakes.has(id):
		return _namesakes[id]
	var found: Array = []
	var name: String = str(map.rooms[id].get("name", ""))
	if not name.is_empty():
		var here: Vector3i = map.coordinate(id)
		for y: int in range(-REACH, REACH + 1):
			for x: int in range(-REACH, REACH + 1):
				for other: String in map.cells.get(here + Vector3i(x, y, 0), []):
					if other != id and str(map.rooms[other].get("name", "")) == name:
						found.append(other)
	_namesakes[id] = found
	return found
