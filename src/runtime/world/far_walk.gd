class_name FarWalk
extends RefCounted

const CELLS_PER_LOOK: int = 8

var running: bool = false
var frame: StringName = MapLayout.WORLD
var far_rooms: Dictionary[String, bool] = {}
var far_houses: Dictionary[String, bool] = {}
var near_houses: Dictionary[String, bool] = {}
var walled_rooms: Dictionary[String, bool] = {}
var doorways: Dictionary[String, bool] = {}
var keys: Dictionary[String, bool] = {}
var _stamp: String = ""
var _catalogue: MapCatalogue = null
var _buildings: BuildingIndex = null
var _body: String = ""
var _standing: Dictionary[String, bool] = {}
var _houses: Dictionary
var _levels: Array[int] = []
var _index: Dictionary
var _ways_in: Dictionary
var _homes: Dictionary
var _discovering: bool = false
var _middle: Vector2 = Vector2.ZERO
var _here: Vector2 = Vector2.ZERO
var _walls: float = 0.0
var _box: Rect2 = Rect2()
var _ring: Rect2 = Rect2()
var _near: Rect2 = Rect2()
var _rings: int = 0
var _level: int = 0
var _at_ring: int = 0
var _at_cell: int = 0
var _seen: Dictionary[String, bool] = {}

static func stamp_of(window: MapWindow, cells: int) -> String:
	var layout: MapLayout = window.catalogue.layout
	return "%s %s %s %s %s %s %s %s" % [window.catalogue.get_instance_id(), layout.get_instance_id(), layout.version,
		window.buildings.get_instance_id(), window.active_frame, window.drawn_storey, window.regime, cells]

func fits(window: MapWindow, cells: int) -> bool:
	return _stamp == stamp_of(window, cells)

func outrun(window: MapWindow) -> bool:
	if not window.catalogue.room_table.has(window.current) or not _ring.has_area():
		return false
	return not window.catalogue.layout.rect_of(window.current).intersects(_ring)

func leave() -> void:
	running = false

func begin(window: MapWindow, cells: int, standing: Dictionary[String, bool]) -> void:
	running = true
	far_rooms = {}
	far_houses = {}
	near_houses = {}
	walled_rooms = {}
	doorways = {}
	keys = {}
	frame = MapLayout.WORLD
	_levels = []
	_level = 0
	_at_ring = 0
	_at_cell = 0
	_seen = {}
	_stamp = ""
	_ring = Rect2()
	_catalogue = window.catalogue
	if _catalogue == null:
		return
	_stamp = stamp_of(window, cells)
	_body = window.current
	if not _catalogue.room_table.has(_body):
		return
	var layout: MapLayout = _catalogue.layout
	frame = layout.frame_of(_body)
	_index = layout.index_of(frame)
	if _index.is_empty():
		return
	_buildings = window.buildings
	_standing = standing
	_houses = BuildingIndex.standing(_catalogue)
	var spaces: Dictionary = SpaceRead.spaces_held_by(layout, frame)
	_ways_in = TypedRead.dict(spaces, "by_room")
	_homes = LocalSpaces.homes_over(layout, spaces)
	_discovering = _catalogue.discovering()
	_middle = layout.centre_of(_body)
	_here = _middle * Grid.SIZE
	_walls = DrawReach.far_reach("", window.regime == ViewRegime.EYES)
	var looked: float = maxf(float(cells), SideDraw.cells_looked(_walls))
	_box = square(looked)
	_ring = square(float(cells))
	_near = square(float(window.reach_for(_body)))
	_rings = ceili(looked + 0.5)
	_levels = window.levels_drawn(_body)

func square(reach: float) -> Rect2:
	return Rect2(_middle - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)

func step(until: int = -1) -> bool:
	while _level < _levels.size():
		var centre: Vector3i = RectIndex.cell_at(_middle, _levels[_level])
		while _at_ring <= _rings:
			var around: int = maxi(1, _at_ring * 8)
			while _at_cell < around:
				var cell: Vector3i = centre + edge_cell(_at_ring, _at_cell)
				_at_cell += 1
				if _index.has(cell):
					for room: String in _index[cell]:
						look_at(room)
				if until >= 0 and _at_cell % CELLS_PER_LOOK == 0 and Time.get_ticks_usec() >= until:
					return false
			_at_cell = 0
			_at_ring += 1
		_at_ring = 0
		_seen.clear()
		_level += 1
	running = false
	return true

static func edge_cell(ring: int, number: int) -> Vector3i:
	var row: int = ring * 2 + 1
	if number < row:
		return Vector3i(number - ring, -ring, 0)
	var last: int = ring * 6 - 1
	if number >= last:
		return Vector3i(number - last - ring, ring, 0)
	var down: int = (number - row) >> 1
	return Vector3i(-ring if (number - row) % 2 == 0 else ring, down - ring + 1, 0)

func look_at(room: String) -> void:
	if _seen.has(room):
		return
	_seen[room] = true
	var layout: MapLayout = _catalogue.layout
	var rect: Rect2 = layout.rect_of(room)
	if not rect.intersects(_box):
		return
	var inside: bool = rect.intersects(_ring)
	var walled: bool = SideDraw.walls_reach(rect, _here, _walls, _standing.has(room))
	if not inside and (not walled or _buildings.key_held(room).is_empty()):
		return
	var known: bool = _catalogue.drawn(room)
	if not known and (not _houses.has(room) or layout.undrawn(room)):
		return
	if not StoreyRead.drawn_with(layout, room, _body):
		return
	if walled:
		walled_rooms[room] = true
	if not layout.realised(room):
		var key: String = _buildings.key_of(room) if known else _buildings.key_held(room)
		if not key.is_empty():
			keys[key] = true
	if not inside:
		return
	if known:
		far_rooms[room] = true
		if _ways_in.has(room) or _homes.has(room) or (_discovering and not HouseReach.places_beside(_catalogue, room).is_empty()):
			doorways[room] = true
		return
	far_houses[room] = true
	if rect.intersects(_near):
		near_houses[room] = true
