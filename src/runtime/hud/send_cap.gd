class_name SendCap
extends RefCounted

const A_SECOND: int = 20
const TOLD_AGAIN_S: float = 10.0

var _taken: PackedFloat64Array = []
var _refused_at: float = -INF

func take(now: float) -> bool:
	var kept: PackedFloat64Array = []
	for at: float in _taken:
		if now - at < 1.0:
			kept.append(at)
	_taken = kept
	if _taken.size() >= A_SECOND:
		return false
	_taken.append(now)
	return true

func tell(now: float) -> bool:
	var first: bool = now - _refused_at >= TOLD_AGAIN_S
	_refused_at = now
	return first
