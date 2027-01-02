class_name DialLevel
extends RefCounted

var now: float = -1.0
var low: float = -INF

func moves(t: float, border: float) -> bool:
	if t < now:
		now = floorf(t / DialLevels.STEP) * DialLevels.STEP
	elif t > low + border:
		now = t
	else:
		low = minf(low, t)
		return false
	low = t
	return true
