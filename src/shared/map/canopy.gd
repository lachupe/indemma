class_name Canopy
extends RefCounted
const LapSpy_canopy = preload("res://tools/lap_spy.gd")

const NONE: StringName = &""
const CLOSED: StringName = &"closed"
const SHADED: StringName = &"shaded"
const LONE: StringName = &"lone"
const TIERS: Array[StringName] = [CLOSED, SHADED, LONE]
const GLOOM := {CLOSED: Vector2(0.30, 0.55), LONE: Vector2(0.20, 0.45)}

static func gloom_of(tier: StringName, dark: bool) -> float:
	LapSpy_canopy.lap("canopy:12")
	if not GLOOM.has(tier):
		LapSpy_canopy.lap("canopy:13")
		return 0.0
	LapSpy_canopy.lap("canopy:14")
	var pair: Vector2 = GLOOM[tier]
	LapSpy_canopy.lap("canopy:15")
	return pair.y if dark else pair.x
