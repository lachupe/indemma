class_name SavedStore
extends RefCounted

# The one debounced-save discipline (ARCH.10). A store that keeps something in memory and writes it to a file a while after the
# first change (a minute for the databases, a few seconds for what the profile holds) has one of these. It keeps the due time,
# the quiet-moment rule, the close/free handling and the entry QuitExit finds it by; the owner keeps what is written and how
# (a write_out of its own, on the writer's thread or in place). Before this, six classes had a copy each and the copies had
# drifted (FIX.190's close fix reached JsonStore, not MobDatabase).
#
#   touch()               a change not yet written: the save is due `delay_ms` after the FIRST such change, not after the last
#                         (in a busy town the changes never stop long enough). touch_now(): due at once (a failed save, tried
#                         again on the next frame).
#   due()                 whether to save now: at the due time, or sooner at a quiet moment (IoQueue.save_due(); `quiet` false:
#                         at the due time only, for the few-seconds saves, which do not wait for a quiet moment).
#   began()               a save starts: nothing is due, and the quiet-moment gap counts from now.
#   clear()               nothing waits (the save was made in place, or the store switched).
#   notify(what)          the owner's _notification(): at the window's close request and at the free it asks the owner to write
#                         what is left, once. Returns whether it wrote (FIX.190: a store the close request saved is not written
#                         again when it is freed, unless it changed in between).
#
# `at_exit` is the owner's save_at_exit() -> bool: what is left to write, written, and whether it wrote. It runs at the close
# request, at the free, and from QuitExit before the process ends without the free (save_all_at_exit(): every live SavedStore
# whose owner is in the tree, not nodes found by has_method). A node that writes as it is freed makes one (a contract test
# scans for it: tests/io_queue_smoke.gd). No static state: the registry is an Engine meta of weak references.
#
# Main thread only.

const REGISTRY_META: StringName = &"saved_stores"

## How long after the first change not yet written a save is due.
var delay_ms: int = IoQueue.DB_SAVE_INTERVAL_MS
## When the save is due (Time.get_ticks_msec()), or -1: nothing waits.
var due_ms: int = -1
## When the last save began, for the quiet moments' gap.
var saved_ms: int = 0

var _owner: WeakRef = null
var _at_exit: Callable = Callable()

## `owner` writes through `at_exit` (-> bool, see above); `delay` is the window. The store registers itself for QuitExit.
func _init(owner: Node, at_exit: Callable, delay: int = IoQueue.DB_SAVE_INTERVAL_MS) -> void:
	_owner = weakref(owner)
	_at_exit = at_exit
	delay_ms = delay
	var all: Array = TypedRead.arr_of(Engine.get_meta(REGISTRY_META, []))
	all = all.filter(func(held: WeakRef) -> bool: return held.get_ref() != null)
	all.append(weakref(self))
	Engine.set_meta(REGISTRY_META, all)

## A change not yet written. Returns whether it opened the window (the first one since the last save).
func touch() -> bool:
	if due_ms >= 0:
		return false
	due_ms = Time.get_ticks_msec() + delay_ms
	return true

## Due at once: a save that failed, tried again on the next frame.
func touch_now() -> void:
	due_ms = Time.get_ticks_msec()

## Nothing waits.
func clear() -> void:
	due_ms = -1

func waiting() -> bool:
	return due_ms >= 0

## Whether to save now (see the top). `quiet`: a quiet moment brings a save due later forward.
func due(quiet: bool = true) -> bool:
	if quiet:
		return IoQueue.save_due(due_ms, saved_ms)
	return due_ms >= 0 and Time.get_ticks_msec() >= due_ms

## A save begins.
func began() -> void:
	due_ms = -1
	saved_ms = Time.get_ticks_msec()

## The owner's _notification(what): writes what is left at the close request and at the free. `label` names the store in the
## quit's log when the close request finds nothing to write (empty: no line). Returns whether it wrote.
func notify(what: int, label: String = "") -> bool:
	if what != Node.NOTIFICATION_WM_CLOSE_REQUEST and what != Node.NOTIFICATION_PREDELETE:
		return false
	var wrote: bool = at_exit()
	if not wrote and what == Node.NOTIFICATION_WM_CLOSE_REQUEST and not label.is_empty():
		QuitClock.mark("%s: nothing to write" % label)
	return wrote

## What is left to write, written. Whether it wrote.
func at_exit() -> bool:
	if not _at_exit.is_valid():
		return false
	var wrote: Variant = _at_exit.call()
	return TypedRead.flag_of(wrote)

## The owner, or null once it is freed.
func owner() -> Node:
	if _owner == null:
		return null
	var node: Node = _owner.get_ref()
	return node

## Every live store whose owner is `root` or below it asked for what is left (QuitExit). Returns how many were asked.
static func save_all_at_exit(root: Node) -> int:
	var asked: int = 0
	var all: Array = TypedRead.arr_of(Engine.get_meta(REGISTRY_META, []))
	for held: WeakRef in all.duplicate():
		var store: SavedStore = held.get_ref()
		var owner_node: Node = store.owner() if store != null else null
		if owner_node == null or not (owner_node == root or root.is_ancestor_of(owner_node)):
			continue
		store.at_exit()
		asked += 1
	return asked

## How many live stores are registered (the tests).
static func registered() -> int:
	var count: int = 0
	for held: WeakRef in TypedRead.arr_of(Engine.get_meta(REGISTRY_META, [])):
		if held.get_ref() != null:
			count += 1
	return count
