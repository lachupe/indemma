# tier: fast
extends "res://tests/test_support.gd"

# ARCH.28: the one stand-in for the link. A frame fed to OfflineLink reaches every PackageRouter subscriber of its package
# exactly once, in registration order, and arrives with the wire's types (whole numbers as floats, as JSON makes them),
# because feed() goes through MumeLink.receive; a text frame and a [package, payload] pair are the same frame; what the
# link is asked to send is recorded; and attached/driving answer as set. Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/offline_link_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var link := OfflineLink.new()
	var router: PackageRouter = PackageRouter.of(link)
	var first: Array = []
	var second: Array = []
	var every: Array = []
	router.on_each([Protocol.CHAR_VITALS, Protocol.EVENT_MOVED], func(package: String, payload: Variant) -> void: first.append([package, payload]))
	router.on_each([Protocol.CHAR_VITALS, Protocol.EVENT_MOVED, Protocol.GROUP_SET], func(package: String, payload: Variant) -> void: second.append([package, payload]))
	router.on_every(func(package: String, payload: Variant) -> void: every.append([package, payload]))

	link.feed([[Protocol.CHAR_VITALS, {"hp": 94, "maxhp": 120, "hp-string": "hurt", "ratio": 0.5}]])
	check(first.size() == 1 and second.size() == 1 and every.size() == 1, "a frame reaches each subscriber of its package once: %d %d %d" % [first.size(), second.size(), every.size()])
	var payload: Dictionary = first[0][1]
	check(first[0][0] == Protocol.CHAR_VITALS, "the package arrives under its name")
	check(typeof(payload["hp"]) == TYPE_FLOAT and typeof(payload["maxhp"]) == TYPE_FLOAT, "whole numbers arrive as floats, as on the wire")
	check(payload["hp-string"] == "hurt" and is_equal_approx(float(payload["ratio"]), 0.5), "words and fractions arrive as sent")
	check(second[0][1] == payload, "every subscriber is handed the same payload")

	link.feed([Protocol.GROUP_SET + " [{\"id\": 3, \"name\": \"Frodo\"}]", Protocol.EVENT_MOVED])
	check(first.size() == 2 and first[1][1] == null, "a frame without a payload arrives with none")
	check(second.size() == 3 and every.size() == 3, "a package nobody but the wide readers read reaches them: %d %d" % [second.size(), every.size()])
	var members: Array = second[1][1]
	check(members.size() == 1 and typeof((members[0] as Dictionary)["id"]) == TYPE_FLOAT, "a text frame is parsed as the wire's is: ids are floats")

	link.feed([Protocol.CHAR_VITALS])
	check(first.size() == 2 and link.decoder.drops.get(ProtocolDecoder.DROP_BAD_SHAPE, 0) == 1, "a package with a shape and no body reaches nobody")

	link.feed([[Protocol.CHAR_VITALS, {"hp": 1}], [Protocol.CHAR_VITALS, {"hp": 2}]])
	check(first.size() == 4 and int((first[3][1] as Dictionary)["hp"]) == 2, "frames arrive in the order fed")

	check(link.is_open() and link.is_driving(), "a new link is attached and driving")
	link.attached = false
	link.driving = false
	check(not link.is_open() and not link.is_driving(), "attached and driving say what they are set to")
	check(link.send_command("look") and link.sent == ["look"], "an input line is recorded")
	link.send_package("X.Y", {"a": 1})
	check(link.packages == [["X.Y", {"a": 1}]], "a package sent is recorded")

	check(link.frames == [[Protocol.MMAPPER_INPUT_COMMAND, {"text": "look"}], ["X.Y", {"a": 1}]], "frames holds the command and the package in the order sent: %s" % [link.frames])
	check(link.send_command("north") and link.frames[-1] == [Protocol.MMAPPER_INPUT_COMMAND, {"text": "north"}], "a detached link takes input unless told otherwise")
	link.accepts_while_detached = false
	check(not link.send_command("south") and link.sent[-1] == "south", "a link set to refuse input while detached records it and answers false")
	link.attached = true
	check(link.send_command("east"), "attached, it takes input again")

	# The connection seam: counted, never connected.
	var states: Array[String] = []
	link.link_state_changed.connect(func(next: String) -> void: states.append(next))
	link.open("ws://example.invalid:1")
	check(link.opened == 1 and link.url == "ws://example.invalid:1" and link.state == "connecting" and states == ["connecting"], "open() counts, keeps the url and says connecting, with no socket: %s" % [states])
	link.open_state = ""
	link.set_state("connected")
	link.open()
	check(link.opened == 2 and link.state == "connected", "an empty open_state leaves the state alone")
	link.close()
	check(link.closed_count == 1 and not link.is_open() and link.state == "disconnected", "close() counts, detaches and says disconnected")

	var clock: SessionClock = link.clock
	clock.set_to(500.0)
	clock.advance(25.0)
	check(is_equal_approx(clock.seconds(), 525.0), "the link's clock stands still and is moved by advance()")

	link.free()
	end_test(1 if failed else 0)
