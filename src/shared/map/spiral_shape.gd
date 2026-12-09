class_name SpiralShape
extends RefCounted

const SWEEP: float = PI * 0.5

const START: float = 0.0

const TURN: float = 1.0

const STEPS: int = 5

const RISE: float = 1.2

const NEWEL: float = 0.7

const REACH: float = 16.0

const HALF: float = 8.0

const WALK: float = 8.0

const SPIRAL_SIZE := Vector2(1.0, 1.0)

static func on_steps(share: Dictionary, turn: float) -> Array:
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	var radius: float = float(share["walk"])
	var count: int = int(share["steps"])
	var step: int = clampi(floori(turn * count), 0, count - 1)
	var height: float = lerpf(float(share["low"]), float(share["high"]), float(step + 1) / count)
	var pivot: Vector2 = share["pivot"]
	return [pivot.x + cos(angle) * radius, pivot.y + sin(angle) * radius, height]

static func facing_at(share: Dictionary, turn: float) -> float:
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	var ahead := Vector2(-sin(angle), cos(angle)) * TURN
	return fposmod(rad_to_deg(atan2(ahead.x, ahead.y)), 360.0)

static func share_at(storey: int) -> Dictionary:
	var quarter: int = posmod(storey, 4)
	var begin: float = START + TURN * SWEEP * float(quarter)
	var into: float = begin + TURN * SWEEP * 0.5
	var pivot := Vector2(-signf(snappedf(cos(into), 0.001)), -signf(snappedf(sin(into), 0.001))) * HALF
	return {"pivot": pivot, "begin": begin, "end": begin + TURN * SWEEP, "low": -RISE * 0.5, "high": RISE * 0.5,
		"steps": STEPS, "newel": NEWEL, "reach": REACH, "half": HALF, "walk": WALK, "quarter": quarter}

static func lay_spots(share: Dictionary, places: Dictionary) -> void:
	if share.is_empty():
		return
	for key: String in places.keys():
		if str(key).begins_with("spot:"):
			places[key] = {"at": on_steps(share, 0.5), "facing": facing_at(share, 0.5)}
