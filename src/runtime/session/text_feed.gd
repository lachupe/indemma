class_name TextFeed
extends RefCounted

signal added(entry: Dictionary)
signal cleared
signal unread_changed(count: int)

const DEFAULT_LIMIT: int = 500

var limit: int = DEFAULT_LIMIT
var entries: Array[Dictionary] = []
var unread: int = 0
var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall

func push(entry: Dictionary, count_unread: bool = false) -> Dictionary:
	var item: Dictionary = entry.duplicate(true)
	if not item.has("received"):
		item["received"] = float(clock.call()) if clock.is_valid() else 0.0
	entries.append(item)
	while entries.size() > maxi(limit, 1):
		entries.pop_front()
	var old_unread: int = unread
	if count_unread:
		unread += 1
	added.emit(item)
	if unread != old_unread:
		unread_changed.emit(unread)
	return item

func filtered(predicate: Callable) -> Array[Dictionary]:
	if not predicate.is_valid():
		return entries.duplicate()
	var out: Array[Dictionary] = []
	for item: Dictionary in entries:
		if bool(predicate.call(item)):
			out.append(item)
	return out

func mark_read() -> void:
	if unread == 0:
		return
	unread = 0
	unread_changed.emit(0)

func clear() -> void:
	var had_unread: bool = unread != 0
	entries.clear()
	unread = 0
	cleared.emit()
	if had_unread:
		unread_changed.emit(0)

func count() -> int:
	return entries.size()
