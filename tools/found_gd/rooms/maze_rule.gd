class_name MazeRule
extends RefCounted


const REACH: int = 5
const COMPANY: int = 3

var _map: WeakRef
var _overlay: WeakRef
var _layout: MapLayout
var _version: int = -1
var _maze: Dictionary[String, bool] = {}
var _core: Dictionary[String, bool] = {}
var _seed: Dictionary[String, bool] = {}
var _odd: Dictionary[String, int] = {}
var _namesakes: Dictionary[String, Array] = {}
var _names: RegEx

static func of(map: MapCatalogue) -> MazeRule:
	if map.maze == null:
		map.maze = MazeRule.new(map)
	return map.maze as MazeRule

func _init(map: MapCatalogue) -> void:
	_map = weakref(map)

func adopt(overlay: MapOverlay) -> void:
	var held: MapOverlay = _overlay.get_ref() if _overlay != null else null
	if is_same(held, overlay):
		return
	forget()
	_overlay = weakref(overlay) if overlay != null else null

func forget() -> void:
	_maze.clear()
	_core.clear()
	_seed.clear()
	_odd.clear()
	_namesakes.clear()
	_names = null

func kept() -> int:
	return _maze.size()

func is_maze(id: String) -> bool:
	var map: MapCatalogue = _map.get_ref()
	if map == null:
		return false
	var layout: MapLayout = map.layout
	if layout.version != _version or layout != _layout:
		_maze.clear()
		_core.clear()
		_version = layout.version
		_layout = layout
	if _maze.has(id):
		return _maze[id]
	if not map.room_table.has(id):
		return false
	var found: bool = _seeded(map, id) or _heart(map, id)
	if not found and _odd_ways(map, id) >= 1:
		for other: String in _near(map, id):
			if _heart(map, other):
				found = true
				break
	_maze[id] = found
	return found

func _seeded(map: MapCatalogue, id: String) -> bool:
	if _seed.has(id):
		return _seed[id]
	var found: bool = false
	var exits: Dictionary = map.room_table.exits(id)
	for direction: String in Grid.SIDES:
		var random: bool = "RANDOM" in (exits.get(direction, {}) as Dictionary).get("flags", [])
		for to: String in map.room_table.leads(id, direction):
			if to == id or random:
				found = true
	if not found:
		if _names == null:
			_names = RuleSettings.of_map(map).regex("maze_name")
		found = _names.search(map.room_table.name_of(id).to_lower()) != null
	_seed[id] = found
	return found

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
				found = seeded or SkyRule.on(map, _overlay.get_ref() if _overlay != null else null).sky(id) == SkyRule.OPEN
	_core[id] = found
	return found

func _odd_ways(map: MapCatalogue, id: String) -> int:
	if _odd.has(id):
		return _odd[id]
	var count: int = 0
	var here: Vector3i = map.room_table.coordinate(id)
	for side: int in range(4):
		for to: String in map.room_table.leads(id, Grid.SIDES[side]):
			if map.room_table.coordinate(to) - here != Grid.OFFSETS[side]:
				count += 1
	_odd[id] = count
	return count

func _near(map: MapCatalogue, id: String) -> Array:
	if _namesakes.has(id):
		return _namesakes[id]
	var found: Array = []
	var name: String = map.room_table.name_of(id)
	if not name.is_empty():
		var here: Vector3i = map.room_table.coordinate(id)
		for y: int in range(-REACH, REACH + 1):
			for x: int in range(-REACH, REACH + 1):
				for other: String in map.room_table.rooms_at(here + Vector3i(x, y, 0)):
					if other != id and map.room_table.name_of(other) == name:
						found.append(other)
	_namesakes[id] = found
	return found
