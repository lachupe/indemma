# tier: fast
extends "res://tests/test_support.gd"

# The light under a dark wood (DarkWood: Mirkwood, Dol Guldur; a room's `gloom`) keeps the character readable.
#
#   ./run.sh --headless --script tests/dark_wood_smoke.gd

var failed: bool = false

## Readability over atmosphere (FIX.300; bounds decided by Fable, 2026-11-12, user asleep): at noon, for any gloom up to
## 1, seen from above the wood keeps out at most 0.40 of the sun and 0.15 of the fill, the character keeps 0.60 of their
## open light, the murk takes nothing of them (0.02) and at most 0.10 anywhere in their room, its colour is no darker
## than 0.15; in first person it takes at most 0.15 in the room. The wood still reads: a greener, darker fill.
func run() -> void:
	var noon: Dictionary = MapLighting.SKIES[SkyRule.OPEN]
	var room: float = Grid.SIZE * 0.5 * sqrt(2.0)
	for amount: float in [0.25, 0.5, 0.85, 1.0]:
		var wood: Dictionary = DarkWood.under_trees(noon, amount, false)
		var sun: float = float(wood["sun"]) / float(noon["sun"])
		var fill: float = float(wood["ambient"]) / float(noon["ambient"])
		var lit: float = (float(wood["sun"]) + float(wood["ambient"])) / (float(noon["sun"]) + float(noon["ambient"]))
		check(sun >= 0.60 - 0.0001 and fill >= 0.85 - 0.0001 and lit >= 0.60,
			"Gloom %.2f from above keeps %.2f of the sun, %.2f of the fill, %.2f of the light on the character" % [amount, sun, fill, lit])
		check((wood["fog_color"] as Color).get_luminance() >= 0.15, "Gloom %.2f: the murk's colour is a muted grey-green, not black (%.2f)" % [
			amount, (wood["fog_color"] as Color).get_luminance()])
		var tint: Color = wood["ambient_color"]
		var open_tint: Color = noon["ambient_color"]
		check(tint.g - tint.b > open_tint.g - open_tint.b and tint.g - tint.r > open_tint.g - open_tint.r and tint.get_luminance() < open_tint.get_luminance(),
			"Gloom %.2f: the wood's fill is greener and darker than open land's" % amount)
		for eye: float in [6.0, 12.0, MapLighting.FOG_EYE, 60.0, 400.0]:
			var fog: Vector3 = DarkWood.murk(amount, false, eye)
			check(DarkWood.murk_at(fog, eye) <= 0.02 and DarkWood.murk_at(fog, eye + room) <= 0.10,
				"Gloom %.2f, the camera %.0f from the body: the murk takes %.3f of the character and %.3f at the far side of the room" % [
					amount, eye, DarkWood.murk_at(fog, eye), DarkWood.murk_at(fog, eye + room)])
		var inside: Vector3 = DarkWood.murk(amount, true, 0.0)
		check(DarkWood.murk_at(inside, room) <= 0.15, "Gloom %.2f in first person: the murk takes %.3f in the character's room" % [
			amount, DarkWood.murk_at(inside, room)])
	print("Dark wood smoke: the gloom's bounds held at four strengths")
	end_test(1 if failed else 0)
