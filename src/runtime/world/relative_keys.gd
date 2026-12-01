class_name RelativeKeys
extends RefCounted

# The walking letters relative to the view (FEAT.292): the one mapping that first person (FirstPersonView.relative(),
# CameraController.fps_direction()) and third person (ThirdPersonKeys) share. A letter is named by what it means on the
# map -- north for W, west for A, south for S, east for D -- and goes, with the view facing the compass quadrant
# `ahead`, ahead, left, behind or right of it. Up and down are themselves. The keypad never comes here: it keeps its
# compass in every view (InputController.play_action(), `compass`).
#
# Hysteresis (third person; quadrant() with `held`): the quadrant the mapping stands on is kept until the bearing is
# more than 45 + HOLD_DEGREES from its middle, so a camera turned slowly across a diagonal changes the mapping once,
# not back and forth: a dead band HOLD_DEGREES wide each side of every diagonal, 2 x HOLD_DEGREES in all. First person
# asks with no quadrant held (-1): the nearest, as it always was.

## The compass round, clockwise from north: the index a quadrant is.
const COMPASS: Array[String] = ["north", "east", "south", "west"]
## Where each letter goes, in quarter turns clockwise from the way the view faces.
const TURNS: Dictionary[String, int] = {"north": 0, "east": 1, "south": 2, "west": 3}
## How far past a diagonal (degrees) the bearing must go before a held quadrant gives way to the next.
const HOLD_DEGREES: float = 5.0

## The compass quadrant a view facing `bearing` (radians clockwise from north) stands on: the nearest, or `held`
## (0-3) while the bearing is within 45 + HOLD_DEGREES of its middle.
static func quadrant(bearing: float, held: int = -1) -> int:
	var turned: float = fposmod(bearing, TAU)
	if held >= 0:
		var off: float = absf(wrapf(turned - float(held) * PI * 0.5, -PI, PI))
		if off <= deg_to_rad(45.0 + HOLD_DEGREES) + 0.0001:
			return held % 4
	return int(roundf(turned / (PI * 0.5))) % 4

## The compass word `letter` (its meaning on the map, or up/down) sends with the view on quadrant `ahead`, or `way`
## -- the room's way up or down the view has the letter on, as each view decides it (FirstPersonView.vertical(),
## ThirdPersonKeys.stair_for()) -- where there is one. Always a word MUME knows.
static func word(letter: String, ahead: int, way: String = "") -> String:
	if not way.is_empty() and (letter == "north" or letter == "south"):
		return way
	if not TURNS.has(letter):
		return letter
	return COMPASS[(ahead + TURNS[letter]) % 4]

## The letter (by its map meaning) that sends compass word `compass` with the view on quadrant `ahead`; up and down
## are themselves. The inverse of word() without a way.
static func letter_for(compass: String, ahead: int) -> String:
	var index: int = COMPASS.find(compass)
	if index < 0:
		return compass
	for letter: String in TURNS:
		if (ahead + TURNS[letter]) % 4 == index:
			return letter
	return compass
