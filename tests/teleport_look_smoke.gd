# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var asked: Array = []
var seconds: float = 0.0

func run() -> void:
	var reader := QuietRead.new()
	reader.playing = true
	reader.quiet = 1
	reader.clock = func() -> float: return seconds
	reader.send_package = func(_package: String, payload: Dictionary) -> void: asked.append(str(payload["text"]))
	var look := TeleportLook.new()
	look.reader = reader
	look.clock = reader.clock

	look.receive(Protocol.EVENT_MOVED, {"dir": "north"})
	seconds += 5.0
	look.tick()
	check(asked.is_empty(), "a walked move sends nothing: %s" % [asked])

	look.receive(Protocol.EVENT_MOVED, {})
	look.receive(Protocol.ROOM_INFO, {"name": "A Quiet Lane"})
	seconds += 5.0
	look.tick()
	check(asked.is_empty(), "a move followed by its room text sends nothing: %s" % [asked])

	look.receive(Protocol.EVENT_MOVED, {})
	look.tick()
	check(asked.is_empty(), "the room text is waited for: %s" % [asked])
	seconds += TeleportLook.SETTLE_SECONDS
	look.tick()
	look.tick()
	check(asked == ["look"] and look.sent == 1, "a teleport with no room text is followed by one quiet look: %s" % [asked])
	look.free()
	reader.free()
	end_test(1 if failed else 0)
