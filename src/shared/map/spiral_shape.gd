class_name SpiralShape
extends RefCounted
const LapSpy_spiral_shape = preload("res://tools/lap_spy.gd")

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
	LapSpy_spiral_shape.lap("spiral_shape:25")
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	LapSpy_spiral_shape.lap("spiral_shape:26")
	var radius: float = float(share["walk"])
	LapSpy_spiral_shape.lap("spiral_shape:27")
	var count: int = int(share["steps"])
	LapSpy_spiral_shape.lap("spiral_shape:28")
	var step: int = clampi(floori(turn * count), 0, count - 1)
	LapSpy_spiral_shape.lap("spiral_shape:29")
	var height: float = lerpf(float(share["low"]), float(share["high"]), float(step + 1) / count)
	LapSpy_spiral_shape.lap("spiral_shape:30")
	var pivot: Vector2 = share["pivot"]
	LapSpy_spiral_shape.lap("spiral_shape:31")
	return [pivot.x + cos(angle) * radius, pivot.y + sin(angle) * radius, height]

static func facing_at(share: Dictionary, turn: float) -> float:
	LapSpy_spiral_shape.lap("spiral_shape:34")
	var angle: float = lerpf(float(share["begin"]), float(share["end"]), turn)
	LapSpy_spiral_shape.lap("spiral_shape:35")
	var ahead := Vector2(-sin(angle), cos(angle)) * TURN
	LapSpy_spiral_shape.lap("spiral_shape:36")
	return fposmod(rad_to_deg(atan2(ahead.x, ahead.y)), 360.0)

static func share_at(storey: int) -> Dictionary:
	LapSpy_spiral_shape.lap("spiral_shape:39")
	var quarter: int = posmod(storey, 4)
	LapSpy_spiral_shape.lap("spiral_shape:40")
	var begin: float = START + TURN * SWEEP * float(quarter)
	LapSpy_spiral_shape.lap("spiral_shape:41")
	var into: float = begin + TURN * SWEEP * 0.5
	LapSpy_spiral_shape.lap("spiral_shape:42")
	var pivot := Vector2(-signf(snappedf(cos(into), 0.001)), -signf(snappedf(sin(into), 0.001))) * HALF
	LapSpy_spiral_shape.lap("spiral_shape:43")
	return {"pivot": pivot, "begin": begin, "end": begin + TURN * SWEEP, "low": -RISE * 0.5, "high": RISE * 0.5,
		"steps": STEPS, "newel": NEWEL, "reach": REACH, "half": HALF, "walk": WALK, "quarter": quarter}

static func lay_spots(share: Dictionary, places: Dictionary) -> void:
	LapSpy_spiral_shape.lap("spiral_shape:47")
	if share.is_empty():
		LapSpy_spiral_shape.lap("spiral_shape:48")
		return
	LapSpy_spiral_shape.lap("spiral_shape:49")
	for key: String in places.keys():
		LapSpy_spiral_shape.lap("spiral_shape:50")
		if str(key).begins_with("spot:"):
			LapSpy_spiral_shape.lap("spiral_shape:51")
			places[key] = {"at": on_steps(share, 0.5), "facing": facing_at(share, 0.5)}
