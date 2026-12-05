class_name MoveQueue
extends RefCounted

# The moves sent to MUME and not yet answered (TODO P.13, docs/current/world-streaming.md, "The reach preload"): "Imagine spamming on the road
# like 20e s 20e s 20e" (the user). MUME takes every line typed and walks them one after another, about four rooms a
# second; the client knows what was sent, so it knows the rooms the body is about to come through before MUME says so.
# That only raises the priority of the rooms along the line (ReachPreload.hint_moves()): what is built ahead is still
# every room within reach, since the next line typed may go anywhere.
#
# A move is a line that is one direction's word or letter (ActionFacts.direction_word()): what the movement keys, a
# click on an exit and the command line send. It leaves the queue when the body arrives by it (arrived()); a body
# that arrives somewhere else, or nowhere for FORGET_MSEC, empties it: MUME refused a move (a wall, a closed door, a
# fight, no moves left) and what was typed after it goes another way or not at all. No static state, no nodes.

## A move not answered this long after the last one sent or answered is forgotten, and those behind it.
const FORGET_MSEC: int = 3000
## No more moves than this are kept: a line of them is two and a half screens of road.
const MOST: int = 60

## The directions sent and not yet answered, the next first.
var directions: Array[String] = []
var _touched_msec: int = 0

## A line sent to MUME: kept where it is a move. Whether it was.
func sent(line: String, now_msec: int) -> bool:
	var direction: String = ActionFacts.direction_word(line)
	if direction.is_empty():
		return false
	forget_old(now_msec)
	if directions.size() < MOST:
		directions.append(direction)
	_touched_msec = now_msec
	return true

## The body has come from room `from` to room `to`: the move that took it there is answered, where it is the next
## one; any other arrival empties the queue.
func arrived(catalogue: MapCatalogue, from: String, to: String, now_msec: int) -> void:
	if directions.is_empty():
		return
	if catalogue != null and catalogue.rooms.has(from) and to in ExitRule.of_room(catalogue.rooms, from, directions[0]):
		directions.remove_at(0)
		_touched_msec = now_msec
	else:
		directions.clear()

## The rooms the moves waiting lead through from room `from`, in their order: each the room the map's exit that way
## leads to (MapPresentation.step_target(): the one the game's own step takes where there are several), as far as the
## map has such an exit. Empty where nothing waits.
func line(catalogue: MapCatalogue, from: String, now_msec: int) -> Array[String]:
	var rooms: Array[String] = []
	forget_old(now_msec)
	if catalogue == null or not catalogue.rooms.has(from):
		return rooms
	var at: String = from
	for direction: String in directions:
		var targets: Array[String] = catalogue.known_targets(at, direction)
		if targets.is_empty():
			break
		at = targets[0] if targets.size() == 1 else MapPresentation.step_target(catalogue, at, direction)
		if not catalogue.rooms.has(at):
			break
		rooms.append(at)
	return rooms

func forget_old(now_msec: int) -> void:
	if not directions.is_empty() and now_msec - _touched_msec > FORGET_MSEC:
		directions.clear()
