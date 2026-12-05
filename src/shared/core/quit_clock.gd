class_name QuitClock
extends RefCounted


const META: StringName = &"quit_clock"

static func start(what: String = "close request") -> void:
	var now: int = Time.get_ticks_usec()
	Engine.set_meta(META, [now, now, PackedStringArray()])
	print("quit: +0 ms %s" % what)

static func running() -> bool:
	return Engine.has_meta(META)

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

static func steps() -> PackedStringArray:
	if not running():
		return PackedStringArray()
	var times: Array = Engine.get_meta(META)
	var marked: PackedStringArray = times[2]
	return marked

static func mark_freed(owner: Object, what: String) -> void:
	if owner == null:
		return
	owner.set_meta(META, FreedToken.new(what))

class FreedToken extends RefCounted:
	var what: String
	func _init(step: String) -> void:
		what = step
	func _notification(event: int) -> void:
		if event == NOTIFICATION_PREDELETE:
			QuitClock.mark(what)

static func reset() -> void:
	if Engine.has_meta(META):
		Engine.remove_meta(META)
