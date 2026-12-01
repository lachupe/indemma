# tier: fast
extends "res://tests/test_support.gd"

# FIX.556: a speed probe never measures an empty view. While the shader warm-up holds the view (hidden hold, load held,
# a stage not yet closed) or the viewport has no draws, HeadlessWorld.empty_view_reason() names why and the probe waits or
# exits non-zero; with the warm-up done and draws seen it says "" and the probe may measure. Pure rule, no renderer.
#
#   ./run.sh --headless --script tests/probe_empty_view_smoke.gd

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(not HeadlessWorld.empty_view_reason("the shader warm-up holds the view hidden", 500).is_empty(),
		"a probe waits while the warm-up holds the view, even when draws are seen")
	check(not HeadlessWorld.empty_view_reason("the shader warm-up holds the load", 0).is_empty(), "and while it holds the load")
	check(not HeadlessWorld.empty_view_reason("", 0).is_empty(), "with the warm-up over but no draws, it refuses: that is an empty view")
	check(HeadlessWorld.empty_view_reason("", 0, false).is_empty(), "where no window draws (headless) the draw count is not asked")
	check(HeadlessWorld.empty_view_reason("", 12).is_empty(), "warm-up over and draws seen: the probe may measure")
	end_test(1 if failed else 0)
