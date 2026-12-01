# tier: nightly idle
extends "res://tests/instance_cache_smoke.gd"

# The step into a kept frame, by the clock (FEAT.37, 2026-10-15: out of tests/instance_cache_smoke.gd, whose `timed`
# case it was, so that the cache's test holds no time and runs beside the others). In the nightly tier, on an idle
# machine (tests/tiers.txt's `idle`: tests/run_all.sh waits for one before it starts it):
#   - the step back into Bree, kept, takes under STEP_MS of the scripts' time (the fastest of TIMED rounds), and the
#     step out to the world under STEP_OUT_MS; on a busy machine (test_support.machine_busy(): the load over
#     INDEMMA_IDLE_LOAD, or another Godot running) the two are SKIPPED and say so, never failed;
#   - the timed rounds build no room (held whatever the load).
# With the reach small (instance_cache_smoke's SMALL_REACH): the step's call is timed, not the reach's fill after it.
#
#   ./run.sh --headless --script tests/instance_step_perf_smoke.gd -- --map=$(tools/store_paths.py map)

const STEP_MS: float = 12.0
## The step out to the world shows 286 rooms where the step in shows 69: 7-9 ms on a quiet machine (18.8 before the
## cache), 12.4 with the machine at a load of 7.5.
const STEP_OUT_MS: float = 16.0
const TIMED: int = 5

func run() -> void:
	if not await open_map():
		return
	bree = space_holding(app.catalogue.layout, BREE_ROOM)
	var gate: String = str(app.catalogue.layout.front_way(bree).get("room", ""))
	var inside: String = str(app.catalogue.layout.front_way(bree).get("to", ""))
	check(app.catalogue.layout.frame_of(gate) == MapLayout.WORLD and app.catalogue.layout.frame_of(inside) == bree,
		"Bree's gate and its way in are where the test takes them to be (%s, %s)" % [gate, inside])
	small_reach()
	go(gate, true)
	await settle_scene()
	lap("the load and the first window")
	await timed(gate, inside)
	lap("timed")
	finish("instance_step_perf_smoke")

## By the clock: the step back into Bree, kept, and the step out.
func timed(gate: String, inside: String) -> void:
	print("The step, by the clock")
	go(inside)
	await settle_scene()
	go(gate)
	await settle_scene()
	var into: Array[float] = []
	var out: Array[float] = []
	var built: int = window.created_count
	for round: int in range(TIMED):
		for step: int in range(30):
			await process_frame
		var started: int = Time.get_ticks_usec()
		app.navigator.request_room(inside)
		into.append((Time.get_ticks_usec() - started) / 1000.0)
		await settle_scene()
		for step: int in range(30):
			await process_frame
		started = Time.get_ticks_usec()
		app.navigator.request_room(gate)
		out.append((Time.get_ticks_usec() - started) / 1000.0)
		await settle_scene()
	into.sort()
	out.sort()
	# The fastest of the rounds is held to the bound, not the median: other sessions' Godots share the machine (the
	# median was 17.4 ms at load 6.7 against 9.1 ms for the fastest, and 5-7 ms on a quiet machine), and what the step
	# costs is what it takes when nothing else has the cores. "No room built" above is the check that cannot be noisy.
	print("  the step into Bree, kept: %s ms; out to the world: %s ms (sorted); load %s" % [into, out, load_average()])
	check(window.created_count == built, "the timed rounds build no room")
	# On an idle machine only (test_support.timing_check()): on 2026-10-08 the step into Bree took 14.0 ms against 12 at
	# a load of 10.7, three workers' gates running, and 9.8 ms on the quiet machine.
	timing_check(into[0] < STEP_MS, "the step back into Bree takes %.1f ms of the scripts' time (the fastest of %d; under %.0f)" % [into[0], TIMED, STEP_MS])
	timing_check(out[0] < STEP_OUT_MS, "and the step out to the world %.1f ms (the fastest of %d; under %.0f)" % [out[0], TIMED, STEP_OUT_MS])

func load_average() -> String:
	var load: float = machine_load()
	return "%.2f" % load if load >= 0.0 else "n/a"
