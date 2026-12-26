# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var asked: Array = []

func run() -> void:
	var reader := QuietRead.new()
	reader.playing = true
	reader.quiet = 1
	reader.send_package = func(_package: String, payload: Dictionary) -> void: asked.append(str(payload["text"]))
	var look := TeleportLook.new()
	look.reader = reader

	look.receive(Protocol.EVENT_MOVED, {"dir": "north"})
	look.tick(5.0)
	check(asked.is_empty(), "a walked move sends nothing: %s" % [asked])

	look.receive(Protocol.EVENT_MOVED, {})
	look.receive(Protocol.ROOM_INFO, {"name": "A Quiet Lane"})
	look.tick(5.0)
	check(asked.is_empty(), "a move followed by its room text sends nothing: %s" % [asked])

	look.receive(Protocol.EVENT_MOVED, {})
	look.tick(TeleportLook.SETTLE_SECONDS * 0.5)
	check(asked.is_empty(), "the room text is waited for: %s" % [asked])
	look.tick(TeleportLook.SETTLE_SECONDS)
	look.tick(TeleportLook.SETTLE_SECONDS)
	check(asked == ["look"], "a teleport with no room text is followed by one quiet look: %s" % [asked])
	look.free()
	reader.free()
	held_back_checks()
	end_test(1 if failed else 0)

func held_back_checks() -> void:
	var reader := QuietRead.new()
	reader.playing = true
	reader.quiet = 1
	reader.send_package = func(_package: String, payload: Dictionary) -> void: asked.append(str(payload["text"]))
	var gate := SessionGate.new()
	gate.sink_source = func() -> CommandSink: return null
	reader.gate = gate
	var look := TeleportLook.new()
	look.reader = reader
	for after: Array in [[Protocol.ROOM_INFO, {"name": "A Quiet Lane"}], [Protocol.EVENT_MOVED, {"dir": "north"}]]:
		look.receive(Protocol.EVENT_MOVED, {})
		look.tick(TeleportLook.SETTLE_SECONDS)
		check(reader.holds(TeleportLook.REQUEST), "the gate holds the look back")
		look.receive(after[0], after[1])
		check(not reader.holds(TeleportLook.REQUEST), "%s withdraws the held look" % [after[0]])
	look.receive(Protocol.EVENT_MOVED, {})
	look.tick(TeleportLook.SETTLE_SECONDS)
	look.receive(Protocol.EVENT_MOVED, {})
	look.tick(TeleportLook.SETTLE_SECONDS)
	check(reader.held.size() == 1, "two teleports in a row owe one look: %d" % reader.held.size())
	look.free()
	reader.free()
