class_name DarkWood
extends RefCounted

# The light under a dark wood's roof (Mirkwood, Dol Guldur; a room's `gloom`, MapLighting.gloom_of()): the sun and the
# fill kept out by the crowns, the fill greener and greyer, and a murk the far trunks fade into. MapLighting.target()
# takes the open sky through under_trees(); MapLighting.apply_fog() draws the murk (murk()).
#
# Readability over atmosphere (FIX.300, the user 2026-10-26 at 115360: "It shouldn't be that bad and in the way of users
# seeing his character"): the murk begins past what the camera looks at, so the character and the room round them stand
# clear of it at every hour; the wood reads by its tint, its dimmer light and the murk behind. Decided by Fable,
# 2026-11-12, user asleep: from above the sun and fill cuts stay the user's of 2026-11-05, the murk begins at 1.25 times
# the camera's distance to the body and takes at most 0.35 of the far trees, in a muted green-grey; in first person the
# darker cuts stay and the murk begins past the character's own room. tests/dark_wood_smoke.gd holds the bounds.

## At full gloom: how much of the sun the roof leaves keeps out and of the sky's fill (x, y): from above lighter, one level
## at every zoom (the user, 2026-11-05, twice; after bake 8 at 105933 "Lighter from above"), darker in first person.
const BY_VIEW := {false: Vector2(0.40, 0.14), true: Vector2(0.78, 0.42)}
## The fill's colour under the roof, and the murk's.
const FILL_COLOR := Color(0.36, 0.43, 0.38)
const MURK_COLOR := Color(0.16, 0.20, 0.17)
## The murk at full gloom: the most it takes of what stands far off, from above and in first person.
const MURK_BY_VIEW := {false: 0.35, true: 0.6}
## Where it begins: from above, this many times the camera's distance to what it looks at; in first person, this many
## rooms out (past the character's own room, the eye standing at its middle).
const MURK_PAST: float = 1.25
const MURK_EYE_ROOMS: float = 1.0
## Over how many rooms past where it begins it comes to its most.
const MURK_ROOMS: float = 4.0

## The open sky's light `open_now` under a dark wood's roof, `amount` its gloom, seen in first person (`eye`) or from
## above: the sun and the fill dimmed by BY_VIEW, the fill greener and greyer, and its murk (`murk`, the gloom, eased
## with the rest of the light; murk() places it). The hour and the weather still come through: a night in Mirkwood is
## darker than a day there. Asked for: "Forest should be dark." The trees' shadows alone left the ways through bright
## green, lit by a full sky's fill.
static func under_trees(open_now: Dictionary, amount: float, eye: bool = false) -> Dictionary:
	var light: Dictionary = open_now.duplicate()
	light["murk"] = maxf(amount, 0.0)
	if amount <= 0.0:
		return light
	var kept: Vector2 = BY_VIEW[eye]
	light["sun"] = float(light["sun"]) * (1.0 - kept.x * amount)
	light["ambient"] = float(light["ambient"]) * (1.0 - kept.y * amount)
	light["ambient_color"] = (light["ambient_color"] as Color).lerp(FILL_COLOR, amount * 0.6)
	light["fog_color"] = (light["fog_color"] as Color).lerp(MURK_COLOR, amount)
	return light

## The murk of `amount` gloom as a fog by depth from the camera: (where it begins, where it is at its most, that most).
## `eye_distance` is the camera's distance to what it looks at; `eye` first person.
static func murk(amount: float, eye: bool, eye_distance: float) -> Vector3:
	var begin: float = Grid.SIZE * MURK_EYE_ROOMS if eye else eye_distance * MURK_PAST
	return Vector3(begin, begin + Grid.SIZE * MURK_ROOMS, float(MURK_BY_VIEW[eye]) * clampf(amount, 0.0, 1.0))

## How much of what stands `depth` from the camera the murk `fog` (murk()) takes: a fog by depth with a curve of 1.
static func murk_at(fog: Vector3, depth: float) -> float:
	return fog.z * clampf((depth - fog.x) / maxf(fog.y - fog.x, 0.001), 0.0, 1.0)
