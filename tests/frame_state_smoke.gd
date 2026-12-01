# tier: fast
extends "res://tests/test_support.gd"

# FrameState (src/runtime/world/frame_state.gd) and the stash/restore of MapWindow and its subsystems, without a map (ARCH.14):
# what MapWindow.hide_frame() hands back and show_frame() takes was an 11-key string bag; it is one typed object now.
#
#   - a new FrameState is empty, with every dictionary of the window's own type and its frame kept;
#   - every field of a FrameState round-trips: a state with each field filled, taken up by the window (restore()) and
#     stashed again, comes back with the same dictionaries -- found by the properties the class declares, so a field added
#     to FrameState and not wired to a subsystem fails here (it comes back empty or another object);
#   - hide_frame() hands back what the window held, in a state of the frame drawn, and leaves the window with every field
#     of its own empty and new; restore() of it puts them back;
#   - the reach preload's `ahead` is set on a frame made for rooms built ahead and read on show (restore()), and no
#     hide_frame() writes it;
#   - the nodes and rooms a state counts are the cache's to count: nodes(), room_count(), holds(), is_empty().
#
#   ./run.sh --headless --script tests/frame_state_smoke.gd

var failed: bool = false
## The properties of FrameState that are the state's own, not a held thing: the frame's name and the ahead flag.
const NOT_HELD: Array[String] = ["frame", "ahead"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_empty()
	check_round_trip()
	check_hide_frame()
	check_ahead()
	print("frame_state_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

## The names of the dictionaries a FrameState holds, from the class's own property list.
func held_fields() -> Array[String]:
	var names: Array[String] = []
	var probe := FrameState.new()
	for property: Dictionary in probe.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name: String = str(property["name"])
		if not name in NOT_HELD:
			names.append(name)
	return names

## A state with every held field filled with one entry.
func filled(frame: StringName) -> FrameState:
	var state := FrameState.new(frame)
	state.views["a"] = MapRoomView.new()
	state.resting["b"] = MapRoomView.new()
	state.roofs["lid"] = MapRoof.new()
	state.space_roots[&"space"] = LocalSpaceRoot.new()
	state.masses[Vector3i(1, 2, 3)] = Node3D.new()
	state.stale["a"] = true
	state.side_stale["a"] = true
	state.stale_roofs["lid"] = true
	state.owners_dirty["a"] = true
	state.roofs_dirty["lid"] = true
	state.faded["a"] = 7
	return state

func free_nodes(state: FrameState) -> void:
	for node: Node in state.nodes():
		node.free()

func check_empty() -> void:
	print("A new state")
	var state := FrameState.new(&"bree")
	check(state.frame == &"bree" and state.is_empty() and state.room_count() == 0 and state.nodes().is_empty(), "empty, named for its frame")
	var fields: Array[String] = held_fields()
	check(fields.size() == 11, "eleven held fields: %s" % ", ".join(fields))
	var all_empty: bool = true
	for name: String in fields:
		all_empty = all_empty and (state.get(name) as Dictionary).is_empty()
	check(all_empty and not state.ahead, "each of them empty, and not made for rooms built ahead")
	var another := FrameState.new()
	check(not is_same(another.views, state.views) and not is_same(another.faded, state.faded), "no two states share a dictionary")
	var full: FrameState = filled(&"moria")
	check(full.room_count() == 2 and full.has_room("a") and full.has_room("b") and not full.has_room("c") and not full.is_empty(), "rooms drawn and at rest are its rooms")
	check(full.nodes().size() == 5 and full.node_groups().size() == 5, "five nodes in five groups")
	free_nodes(full)
	check(full.nodes().is_empty(), "a freed node is no longer counted")

func check_round_trip() -> void:
	print("Every field comes back")
	var window := MapWindow.new()
	var put: FrameState = filled(&"moria")
	window.restore(put)
	var back := FrameState.new(&"moria")
	window.stash(back)
	for name: String in held_fields():
		var sent: Dictionary = put.get(name)
		var got: Dictionary = back.get(name)
		check(not sent.is_empty() and is_same(sent, got), "%s: the window holds it and gives the same back" % name)
	free_nodes(put)
	window.free()

func check_hide_frame() -> void:
	print("hide_frame() and restore()")
	var window := MapWindow.new()
	var put: FrameState = filled(&"moria")
	window.restore(put)
	window.active_frame = &"moria"
	for node: Node in put.nodes():
		window.add_child(node)
	var away: FrameState = window.hide_frame()
	check(away.frame == &"moria", "the state names the frame put away")
	for name: String in held_fields():
		check(is_same(away.get(name), put.get(name)), "%s: what the window held is what it hands back" % name)
	var nothing := FrameState.new()
	window.stash(nothing)
	var left: bool = true
	for name: String in held_fields():
		left = left and (nothing.get(name) as Dictionary).is_empty() and not is_same(nothing.get(name), put.get(name))
	check(left, "the window then holds nothing, in dictionaries of its own")
	var shown: Array[Node] = []
	for group: Dictionary in [away.views, away.roofs, away.space_roots, away.masses]:
		for node: Node3D in group.values():
			if node.visible:
				shown.append(node)
	check(shown.is_empty(), "every node it drew is hidden")
	check(not window.reach_preload.shown_ahead, "no hide_frame() sets `ahead`")
	window.restore(away)
	var again := FrameState.new()
	window.stash(again)
	var same: bool = true
	for name: String in held_fields():
		same = same and is_same(again.get(name), put.get(name))
	check(same, "restore() of it puts every field back")
	for node: Node in put.nodes():
		window.remove_child(node)
	free_nodes(put)
	window.free()

func check_ahead() -> void:
	print("A frame made for rooms built ahead")
	var window := MapWindow.new()
	var made := FrameState.new(&"tower")
	made.ahead = true
	window.reach_preload.restore(made)
	check(window.reach_preload.shown_ahead, "show reads `ahead`")
	window.reach_preload.restore(FrameState.new(&"tower"))
	check(not window.reach_preload.shown_ahead, "and a frame the body was in has it off")
	window.free()
