class_name Canopy
extends RefCounted


const NONE: StringName = &""
const CLOSED: StringName = &"closed"
const SHADED: StringName = &"shaded"
const LONE: StringName = &"lone"
const TIERS: Array[StringName] = [CLOSED, SHADED, LONE]
const GLOOM := {CLOSED: Vector2(0.30, 0.55), LONE: Vector2(0.20, 0.45)}

static func gloom_of(tier: StringName, dark: bool) -> float:
	if not GLOOM.has(tier):
		return 0.0
	var pair: Vector2 = GLOOM[tier]
	return pair.y if dark else pair.x
