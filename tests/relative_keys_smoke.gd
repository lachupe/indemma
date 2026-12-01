# tier: fast
extends "res://tests/test_support.gd"

# The walking letters relative to the view (FEAT.292, RelativeKeys), as a table, no map:
#   - The orbit camera's yaw in steps of 5 degrees, swept round one way and back the other: for each step, each letter
#     W/A/S/D sends the compass word the table says. With the quadrant held (third person), the mapping changes only
#     past 45 + RelativeKeys.HOLD_DEGREES from the quadrant's middle, so the step where it changes differs by the way
#     the camera turns (hysteresis); unheld (first person) it is the nearest quadrant.
#   - letter_for() is word()'s inverse; a way up or down handed in takes W and S, never A and D.
#
#   ./run.sh --headless --script tests/relative_keys_smoke.gd

var failed: bool = false

## W, A, S, D by the way the view faces.
const SENDS: Dictionary = {
	"north": ["north", "west", "south", "east"],
	"east": ["east", "north", "west", "south"],
	"south": ["south", "east", "north", "west"],
	"west": ["west", "south", "east", "north"],
}
const LETTERS: Array[String] = ["north", "west", "south", "east"]

## The facing at each yaw of a sweep, as [first yaw (degrees) at which it holds, facing]: the yaw grows (the camera
## turned left, bearing falling), then falls back (turned right). The rig's bearing is -yaw.
const SWEEP_UP: Array = [[0, "north"], [55, "west"], [145, "south"], [235, "east"], [325, "north"]]
const SWEEP_BACK: Array = [[360, "north"], [305, "east"], [215, "south"], [125, "west"], [35, "north"]]

func run() -> void:
	sweep(range(0, 365, 5), SWEEP_UP, true)
	sweep(range(360, -5, -5), SWEEP_BACK, false)
	# Unheld (first person): the nearest quadrant.
	for pair: Array in [[0.0, "north"], [40.0, "north"], [50.0, "east"], [134.0, "east"], [-44.0, "north"], [-46.0, "west"]]:
		var bearing: float = deg_to_rad(float(pair[0]))
		check(RelativeKeys.COMPASS[RelativeKeys.quadrant(bearing)] == pair[1], "unheld, bearing %s faces %s" % pair)
	# Small moves either side of a diagonal never flip a held mapping.
	var held: int = RelativeKeys.quadrant(0.0)
	var flips: int = 0
	for step: int in range(200):
		var wobble: float = deg_to_rad(45.0 + (float(step % 9) - 4.0))
		var now: int = RelativeKeys.quadrant(wobble, held)
		flips += 1 if now != held else 0
		held = now
	check(flips <= 1, "a camera wobbling 4 degrees about a diagonal changes the mapping at most once: %d" % flips)
	for ahead: int in range(4):
		for compass: String in RelativeKeys.COMPASS:
			check(RelativeKeys.word(RelativeKeys.letter_for(compass, ahead), ahead) == compass, "letter_for is word's inverse: %s, %d" % [compass, ahead])
		for letter: String in ["up", "down"]:
			check(RelativeKeys.word(letter, ahead) == letter, "up and down are themselves")
	check(RelativeKeys.word("north", 1, "up") == "up" and RelativeKeys.word("south", 1, "down") == "down", "a way handed in takes W and S")
	check(RelativeKeys.word("west", 1, "up") == "north" and RelativeKeys.word("east", 1, "up") == "south", "never A or D")
	print("Relative keys smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## Sweeps the yaws `yaws` (degrees) with the quadrant held from step to step, checking each letter against `table`.
func sweep(yaws: Array, table: Array, rising: bool) -> void:
	var held: int = -1
	for yaw: int in yaws:
		var bearing: float = fposmod(-deg_to_rad(float(yaw)), TAU)
		held = RelativeKeys.quadrant(bearing, held)
		var facing: String = expected(table, yaw, rising)
		var sends: Array = []
		for letter: String in LETTERS:
			sends.append(RelativeKeys.word(letter, held))
		check(sends == SENDS[facing], "yaw %d (%s): W A S D send %s, expected %s" % [yaw, "rising" if rising else "falling", sends, SENDS[facing]])

static func expected(table: Array, yaw: int, rising: bool) -> String:
	var facing: String = table[0][1]
	for row: Array in table:
		if (rising and yaw >= int(row[0])) or (not rising and yaw <= int(row[0])):
			facing = row[1]
	return facing
