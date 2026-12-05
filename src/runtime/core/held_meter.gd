class_name HeldMeter
extends RefCounted

# How long each frame held the main thread, gathered a minute at a time (PERF.50 (c), the user 2026-12-04: "Frame time
# may be high, but blocked frame time must be below 15ms or so"). A frame's held time (FrameBudget.held_usec()) is
# its process step whole (our scripts and every wait inside them: a file, a lock, a build) and what the main thread
# ran of the drawing (the renderer's own CPU, a shader compiled there); the GPU's and the display's waits after the
# work are not ours and left out. Every frame is counted, not only the long ones: the minute's line says the median,
# the 99th percentile, the worst and how many frames held past each of OVER_MS.
#
# FrameBudget owns one and adds each frame it closes (add()); once MINUTE_USEC has passed, take() gives the minute's
# line, which the budget writes to frames.jsonl among the long frames ({"minute": ...}). The perf tour keeps its own
# list per leg from the same held_usec. Main thread only, no Nodes.

## The marks a frame's held time is counted against, in ms (PERF.50: 100, then 33, then 15).
const OVER_MS: PackedInt32Array = [15, 33, 100]
const MINUTE_USEC: int = 60000000

## The minute's held times (usec), and when it began (ticks usec, -1 before the first frame).
var _held: PackedInt64Array = []
var _began: int = -1
## Frames whose held time was not measured (headless, or the drawing not seen): counted, not in the figures.
var _unmeasured: int = 0

## Counts one frame closed at `now` (ticks usec) that held the main thread `held_usec` (-1: not measured).
func add(held_usec: int, now: int) -> void:
	if _began < 0:
		_began = now
	if held_usec < 0:
		_unmeasured += 1
	else:
		_held.append(held_usec)

## Whether a minute has passed since the first frame counted (`now`, ticks usec).
func due(now: int) -> bool:
	return _began >= 0 and now - _began >= MINUTE_USEC

## The minute's line (summary()), and a new minute begun at `now`.
func take(now: int) -> Dictionary:
	var line: Dictionary = summary(_held, _unmeasured, now - _began)
	_held = []
	_unmeasured = 0
	_began = now
	return line

## {"minute": true, "frames", "unmeasured", "span_s", "held_median_ms", "held_p99_ms", "held_worst_ms",
## "held_over_ms": {"15": n, "33": n, "100": n}} of the held times `held` (usec).
static func summary(held: PackedInt64Array, unmeasured: int = 0, span_usec: int = 0) -> Dictionary:
	var sorted: PackedInt64Array = held.duplicate()
	sorted.sort()
	var over: Dictionary = {}
	for mark: int in OVER_MS:
		var count: int = 0
		for value: int in sorted:
			if value > mark * 1000:
				count += 1
		over[str(mark)] = count
	return {"minute": true, "frames": sorted.size(), "unmeasured": unmeasured, "span_s": snappedf(span_usec / 1000000.0, 0.1),
		"held_median_ms": ms_at(sorted, 0.5), "held_p99_ms": ms_at(sorted, 0.99), "held_worst_ms": ms_at(sorted, 1.0),
		"held_over_ms": over}

## The value at `share` (0..1) of `sorted` (usec, ascending), in ms; 0 for none.
static func ms_at(sorted: PackedInt64Array, share: float) -> float:
	if sorted.is_empty():
		return 0.0
	var index: int = clampi(ceili(share * sorted.size()) - 1, 0, sorted.size() - 1)
	return snappedf(sorted[index] / 1000.0, 0.01)
