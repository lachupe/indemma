class_name MovementTiming
extends RefCounted

# Receive timestamps are milliseconds on a monotonic clock, not animation time.
#
# How long a figure takes to walk to the room it was just confirmed in. A step on its own takes
# long enough to be seen as a walk -- a third of a second across a room -- and steps that come
# quickly one after another share out the time between them, so a figure never falls behind the
# game: at 250 ms apart each walk takes about 130 ms, at 100 ms apart about 55 ms, and a burst
# arriving together about 27 ms each.

## How much quicker every walk is than the pace first chosen -- half a second on its own, 80% of
## the gap between steps. That pace looked slow in play, the first step most of all, so all three
## figures below are divided by this rather than only the one for quick steps.
const PACE: float = 1.5
## A step on its own, after a pause or a relocation.
const STEP_SECONDS: float = 0.5 / PACE
## How much of the time between two confirmations the walk between them takes.
const SHARE: float = 0.8 / PACE
## The shortest a walk is ever given, for confirmations arriving together.
const BURST_SECONDS: float = 0.04 / PACE

const SNEAK_STEP_SECONDS: float = 0.6
const SNEAK_SHARE: float = 0.8

var last_received_ms: int = -1
var duration: float = STEP_SECONDS

func observe(received_ms: int, sneaking: bool = false) -> float:
	var alone: float = SNEAK_STEP_SECONDS if sneaking else STEP_SECONDS
	if last_received_ms >= 0:
		var interval: float = float(maxi(0, received_ms - last_received_ms)) / 1000.0
		duration = clampf(interval * (SNEAK_SHARE if sneaking else SHARE), BURST_SECONDS, alone)
	else:
		duration = alone
	last_received_ms = received_ms
	return duration
