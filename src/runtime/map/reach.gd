class_name Reach
extends RefCounted


const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const STEPS_PER_SECOND: float = 4.0
const CLOCK_EVERY: int = 16

var rooms: Array[String] = []
var depth: Dictionary[String, int] = {}
var steps: int = 0
var from: String = ""
var searching: bool = false
var searches: int = 0
var last_usec: int = 0

var _catalogue: MapCatalogue
var _queue: Array[String] = []
var _head: int = 0
var _found: Dictionary[String, int] = {}
var _from: String = ""
var _steps_most: int = 0
var _steps_least: int = 0
var _rooms_most: int = 0
var _free: Dictionary[String, bool] = {}
var _counted: int = 0
var _spent: int = 0
var _next: Dictionary[String, PackedStringArray] = {}
var _next_for: Array = []

func begin(catalogue: MapCatalogue, body: String, steps_most: int, steps_least: int, rooms_most: int,
		free: Dictionary[String, bool] = {}, shown: int = -1) -> void:
	_catalogue = catalogue
	var read_for: Array = [catalogue.get_instance_id(), shown]
	if read_for != _next_for:
		_next.clear()
		_next_for = read_for
	_from = body
	_steps_most = maxi(steps_most, 0)
	_steps_least = clampi(steps_least, 0, _steps_most)
	_rooms_most = maxi(rooms_most, 0)
	_free = free
	_counted = 0
	_queue = []
	_head = 0
	_found = {}
	if catalogue.room_table.has(body):
		_queue.append(body)
		_found[body] = 0
	_spent = 0
	searching = true

func advance(until_usec: int = -1) -> bool:
	if not searching:
		return true
	var started: int = Time.get_ticks_usec()
	var looked: int = 0
	var cut: bool = false
	while _head < _queue.size():
		var here: String = _queue[_head]
		var at: int = _found[here]
		if at >= _steps_most or (at >= _steps_least and _counted > _rooms_most):
			cut = true
			break
		_head += 1
		for target: String in next_of(here):
			if not _found.has(target):
				_found[target] = at + 1
				_queue.append(target)
				if not _free.has(target):
					_counted += 1
		looked += 1
		if until_usec >= 0 and looked >= CLOCK_EVERY:
			looked = 0
			if Time.get_ticks_usec() >= until_usec:
				_spent += Time.get_ticks_usec() - started
				return false
	var reached: int = 0
	if not _queue.is_empty():
		reached = _found[_queue[_head]] if cut else _steps_most
	rooms = _queue
	depth = _found
	steps = mini(reached, _steps_most)
	from = _from
	_queue = []
	_found = {}
	_free = {}
	_head = 0
	searching = false
	searches += 1
	last_usec = _spent + Time.get_ticks_usec() - started
	return true

func search(catalogue: MapCatalogue, body: String, steps_most: int, steps_least: int, rooms_most: int,
		free: Dictionary[String, bool] = {}) -> Array[String]:
	begin(catalogue, body, steps_most, steps_least, rooms_most, free)
	advance()
	return rooms

func clear() -> void:
	rooms = []
	depth = {}
	steps = 0
	from = ""
	searching = false
	_queue = []
	_found = {}
	_head = 0

func seconds() -> float:
	return steps / STEPS_PER_SECOND

func next_of(id: String) -> PackedStringArray:
	if _next.has(id):
		return _next[id]
	var found: PackedStringArray = []
	var layout: MapLayout = _catalogue.layout
	for direction: String in DIRECTIONS:
		for target: String in _catalogue.known_targets(id, direction):
			if target != id and not target in found and _catalogue.drawn(target) and not layout.deathtrap(target):
				found.append(target)
	_next[id] = found
	return found

func beside(catalogue: MapCatalogue, line: Array[String], width: int) -> Array[String]:
	_catalogue = catalogue
	var found: Dictionary[String, int] = {}
	var order: Array[String] = []
	for id: String in line:
		if catalogue.room_table.has(id) and not found.has(id):
			found[id] = 0
			order.append(id)
	var head: int = 0
	while head < order.size():
		var here: String = order[head]
		head += 1
		if found[here] >= width:
			continue
		for target: String in next_of(here):
			if not found.has(target):
				found[target] = found[here] + 1
				order.append(target)
	return order
