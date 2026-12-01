# tier: fast
extends "res://tests/test_support.gd"

# FIX.580: while the character is inside an instance the land is hidden, and its bake (LandBake) bakes round the way out
# (LandBake.way_out()), so that the land is drawn from the bake from the first frame after the exit.
#
#   ./run.sh --headless --script tests/land_way_out_smoke.gd
#
# On a small made-up map: the way out is the world's room nearest by steps through the exits, whatever the instance's
# other ways out; a room of the world is its own way out; an instance with no way into the world has none.

const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	# 1 and 4 in the world; 2, 3, 5 and 6 an instance, 3 its middle: 3-2-1 is two steps out, 3-5-6-4 three. 7 and 8 an
	# instance of their own with no way out.
	var map: MapCatalogue = made_up_catalogue({
		"1": {"cell": Vector3i(0, 0, 0), "exits": {"east": "2"}},
		"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1", "east": "3"}},
		"3": {"cell": Vector3i(2, 0, 0), "exits": {"west": "2", "east": "5"}},
		"5": {"cell": Vector3i(3, 0, 0), "exits": {"west": "3", "east": "6"}},
		"6": {"cell": Vector3i(4, 0, 0), "exits": {"west": "5", "east": "4"}},
		"4": {"cell": Vector3i(9, 6, 0), "exits": {"west": "6"}},
		"7": {"cell": Vector3i(20, 0, 0), "exits": {"east": "8"}},
		"8": {"cell": Vector3i(21, 0, 0), "exits": {"west": "7"}},
	})
	for id: String in ["2", "3", "5", "6"]:
		map.layout.frames.frame_of[id] = &"cave"
	for id: String in ["7", "8"]:
		map.layout.frames.frame_of[id] = &"pit"
	check_eq(LandBakeScript.way_out(map, "1"), "1", "a room of the world is its own way out")
	check_eq(LandBakeScript.way_out(map, "3"), "1", "the way out of an instance is the nearest world room by steps (1, not 4)")
	check_eq(LandBakeScript.way_out(map, "6"), "4", "from the instance's other end the nearer way out is the other world room")
	check_eq(LandBakeScript.way_out(map, "7"), "", "an instance with no way into the world has no way out")
	end_test(1 if failed else 0)
