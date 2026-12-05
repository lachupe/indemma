class_name QuitClock
extends RefCounted

# How long each step of leaving the game takes (FIX.190: from the close request to the window's teardown took ~13 s
# with the window frozen, and the logs could not tell which step it was). start() at the close request; each step
# then marks itself, and a line goes to the output (logs/godot.log in play):
#
#     quit: +0 ms close request
#     quit: +12 ms io queue closed (11 ms)
#     quit: +9480 ms window teardown begins (its children have left the tree)
#
# Nothing is printed while the game is not quitting: the marks in _exit_tree also run when a map load frees the window.
# Main thread only.

## Where the clock is kept: an Engine meta, [the close request's usec, the last mark's usec, the steps marked] (no
## static state).
const META: StringName = &"quit_clock"

## The close request: the clock starts (again).
static func start(what: String = "close request") -> void:
	var now: int = Time.get_ticks_usec()
	Engine.set_meta(META, [now, now, PackedStringArray()])
	print("quit: +0 ms %s" % what)

static func running() -> bool:
	return Engine.has_meta(META)

## A step reached: its time since the close request and since the step before.
static func mark(what: String) -> void:
	if not running():
		return
	var times: Array = Engine.get_meta(META)
	var now: int = Time.get_ticks_usec()
	var started: int = times[0]
	var last: int = times[1]
	print("quit: +%d ms %s (%d ms since the last mark)" % [(now - started) / 1000, what, (now - last) / 1000])
	var steps: PackedStringArray = times[2]
	steps.append(what)
	Engine.set_meta(META, [times[0], now, steps])

## The steps marked since the clock started, in order (the tests: each store written once at quit).
static func steps() -> PackedStringArray:
	if not running():
		return PackedStringArray()
	var times: Array = Engine.get_meta(META)
	var marked: PackedStringArray = times[2]
	return marked

## Marks `what` when `owner` is done being freed: a token kept in its metadata, which an object lets go of after its
## children and its variables (FIX.190: the user's quit of 2026-10-16 spent 2.5 s freeing, with no mark naming it; the
## probe found a third of it the window's nodes, the rest the map's and the overlay's data). The close request calls it.
static func mark_freed(owner: Object, what: String) -> void:
	if owner == null:
		return
	owner.set_meta(META, FreedToken.new(what))

## Let go of when its owner is freed, it marks the step.
class FreedToken extends RefCounted:
	var what: String
	func _init(step: String) -> void:
		what = step
	func _notification(event: int) -> void:
		if event == NOTIFICATION_PREDELETE:
			QuitClock.mark(what)

## Forgets the clock (the tests).
static func reset() -> void:
	if Engine.has_meta(META):
		Engine.remove_meta(META)
