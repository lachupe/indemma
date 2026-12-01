# tier: fast
extends "res://tests/test_support.gd"

# The body's owner (ARCH.17, src/runtime/features/body_view.gd): the one writer of the room looked at, the room the body stands in, whether
# MMapper confirmed it and whether a ghost is out. It is the port (Contexts.body_view): the explorer holds the contexts' one and
# has no member of the four names, neither setter nor forwarder, so every reader asks the port.
#
#   ./run.sh --headless --script tests/body_view_smoke.gd

func run() -> void:
	var view := BodyView.new()
	check_eq([view.current, view.body_room, view.body_confirmed, view.peeking], ["", "", false, false], "a new view is nowhere")
	view.stand("a")
	view.view("a")
	view.confirm_body(true)
	check_eq([view.current, view.body_room, view.body_confirmed], ["a", "a", true], "the body stands in a, confirmed, and the eyes are there")
	view.set_peeking(true)
	view.view("b")
	check_eq([view.current, view.body_room, view.peeking], ["b", "a", true], "a ghost looks at b; the body stays in a")
	view.forget()
	check_eq([view.current, view.body_room, view.peeking, view.body_confirmed], ["", "", false, true], "forget() clears the rooms and the ghost; whether MMapper confirmed is the caller's word")
	check(not _declares("res://src/runtime/app/map_explorer.gd"), "the explorer declares none of the four values: no setter, no forwarder")
	var contexts := Contexts.new()
	check(contexts.body_view != null, "the contexts carry the body's port")
	for path: String in ["navigator", "startup_watch", "session_controller", "discovery_controller"]:
		var text: String = FileAccess.get_file_as_string("res://src/runtime/app/%s.gd" % path)
		var re := RegEx.create_from_string("explorer\\.(current|body_room|body_confirmed|peeking)\\s*=[^=]")
		check(re.search(text) == null, "%s writes the body's values through body_view only" % path)
	end_test(0)

## Whether the file declares a member of one of the four names.
func _declares(path: String) -> bool:
	var text: String = FileAccess.get_file_as_string(path)
	var re := RegEx.create_from_string("(?m)^var (current|body_room|body_confirmed|peeking)\\b")
	return re.search(text) != null
