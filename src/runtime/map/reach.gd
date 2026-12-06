class_name Reach
extends RefCounted

# The rooms the body can be in within the next few seconds (TODO P.13, docs/current/world-streaming.md, "The reach preload"). The user: "The
# problem is, you do not know in which direction the movement goes. You have to preload a radius of rooms where you
# can land within the next X seconds." Moves spammed take about 250 ms a room, so X seconds are 4 X steps: every room
# within that many steps of the body's by the map's exits -- not by straight distance: a room beside the body behind a
# wall is far, a room up a stair or behind a town's gate is one step.
#
# A search breadth first from the body's room over the exits as the character knows them
# (MapCatalogue.known_targets(): none through a secret not found), each as it goes (a one-way exit leads on and not
# back), doors taken as open, ways up and down and into another frame counted as any step. Rooms not drawn (not
# found yet in Discovery mode) and deathtraps are left out, and nothing is reached through them.
#
# How far it goes follows the memory given (`rooms_most`, from MemoryBudget through the window): the greatest number
# of steps, `steps_most` at most, whose rooms fit; never under `steps_least`, whatever that takes. The rooms the
# window holds anyway (`free`: those it draws) are found and not counted.
#
# The search is run in slices (advance()): 1,300-1,650 rooms within 40 steps of a road room are several milliseconds
# of GDScript, and a step's own frame has none to give. The window starts it at a step and runs it in the frames
# after, the result of the search before standing meanwhile (`rooms`, `depth`, `steps` change only when one ends).
#
# Main thread only: it reads the catalogue and the Discovery policy. No static state. The rooms a room's exits lead to
# are kept (`_next`) while the map and what Discovery mode shows of it stand.

const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
## Moves spammed arrive about this often (the user: "It only takes like 250ms per room").
const STEPS_PER_SECOND: float = 4.0
## How many rooms a slice looks at between two readings of the clock.
const CLOCK_EVERY: int = 16

## The rooms within reach of the body's, nearest first, the body's own first: the last search finished.
var rooms: Array[String] = []
## How many steps each of them is from the body's, by room.
var depth: Dictionary[String, int] = {}
## How many steps the reach goes: every room within that many is in `rooms` (and some a step further, where the
## memory given ran out inside a ring).
var steps: int = 0
## The room it was searched from, "" before the first search has finished.
var from: String = ""
## Whether a search is under way (advance()).
var searching: bool = false
## Searches finished, and the microseconds the last one took over its slices: for the tests and the probe.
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
## The rooms each room's exits lead to, as kept, and what they were read for (the map, the Discovery policy's mode
## and what it had found).
var _next: Dictionary[String, PackedStringArray] = {}
var _next_for: Array = []

## Starts a search from room `body`: at most `steps_most` steps and, past `steps_least` steps, `rooms_most` rooms
## besides those of `free`. The one under way is dropped. Nothing is found until advance() has run it through.
func begin(catalogue: MapCatalogue, body: String, steps_most: int, steps_least: int, rooms_most: int,
		free: Dictionary[String, bool] = {}) -> void:
	_catalogue = catalogue
	var read_for: Array = [catalogue.get_instance_id(), DiscoveryPolicy.of(catalogue).enabled, DiscoveryPolicy.of(catalogue).map_revision]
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
	if catalogue.rooms.has(body):
		_queue.append(body)
		_found[body] = 0
	_spent = 0
	searching = true

## Runs the search under way until it ends or the clock passes `until_usec` (Time.get_ticks_usec(); negative: to its
## end). Whether no search is left under way. `rooms`, `depth` and `steps` are the new search's once it has ended.
func advance(until_usec: int = -1) -> bool:
	if not searching:
		return true
	var started: int = Time.get_ticks_usec()
	var looked: int = 0
	var cut: bool = false
	while _head < _queue.size():
		var here: String = _queue[_head]
		var at: int = _found[here]
		# A ring is taken whole or not at all once past the least: the search ends where the rooms found pass what
		# the memory gives, the ring that passed it kept as far as it was found.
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
	# Every room within `steps` steps was found: where it was cut, the rooms as far as the room it was cut at (all of
	# its ring were found from the ring before); where the rooms ran out first, everything there is to reach.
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

## The whole search at once: for a test, and for whoever has the time.
func search(catalogue: MapCatalogue, body: String, steps_most: int, steps_least: int, rooms_most: int,
		free: Dictionary[String, bool] = {}) -> Array[String]:
	begin(catalogue, body, steps_most, steps_least, rooms_most, free)
	advance()
	return rooms

## Forgets what was found: another map, or nothing to reach from.
func clear() -> void:
	rooms = []
	depth = {}
	steps = 0
	from = ""
	searching = false
	_queue = []
	_found = {}
	_head = 0

## How many seconds of spammed moves the reach found covers.
func seconds() -> float:
	return steps / STEPS_PER_SECOND

## The rooms a step from `id` can land in: where its exits lead as far as the character knows them, drawn and no
## deathtrap. Kept once read.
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

## The rooms within `width` steps of any of `line` (the rooms of moves typed ahead, in their order), nearest the line
## first and the line's own rooms first of all, in its order: what a queue of moves raises. Short: a line of twenty
## rooms and two steps round it are a hundred rooms or so.
func beside(catalogue: MapCatalogue, line: Array[String], width: int) -> Array[String]:
	_catalogue = catalogue
	var found: Dictionary[String, int] = {}
	var order: Array[String] = []
	for id: String in line:
		if catalogue.rooms.has(id) and not found.has(id):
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
