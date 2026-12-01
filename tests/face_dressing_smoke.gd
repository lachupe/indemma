# tier: fast
extends "res://tests/test_support.gd"

# A soft face's dressing rules (FEAT.91 package 8, FaceDressing; the user, 2026-10-25: "Hollows, undercuts, hanging roots and
# scree"), read off FaceDressing.plan() for many seeds, no map:
#   families   clay, sandstone, a cut bank and chalk are dressed at their top and their foot; grey rock and ice are not;
#   kinds      sandstone's top has its pines and its foot scree; chalk's foot pale shingle; a cut bank's top grass;
#   off line   every piece stands in from the cell line (FaceDressing.DEPTH's least) and within the side's length;
#   uneven     the pieces along a side are not evenly spaced (no row of single pieces on a line);
#   variant    a higher variant grows more than a lower one (the lip's growth);
#   light      Barrier detail light: no tufts, fewer pieces;
#   the word   heights.json `faces` ("nB2wS0") read side by side (FaceDressing.face_in()).
#
#   ./run.sh --headless --script tests/face_dressing_smoke.gd

var failed: bool = false
const UNEVEN: float = 0.15

func spread(values: Array[float]) -> float:
	values.sort()
	var gaps: Array[float] = []
	for i: int in range(1, values.size()):
		gaps.append(values[i] - values[i - 1])
	if gaps.size() < 2:
		return 1.0
	var mean: float = 0.0
	for g: float in gaps:
		mean += g
	mean /= gaps.size()
	var variance: float = 0.0
	for g: float in gaps:
		variance += (g - mean) * (g - mean)
	return sqrt(variance / gaps.size()) / maxf(mean, 0.001)

func layers(pieces: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for piece: Dictionary in pieces:
		out[str(piece["pool"])] = int(out.get(str(piece["pool"]), 0)) + 1
	return out

func run() -> void:
	for family: String in ["rock", "ice", "nothing"]:
		check(FaceDressing.plan(family, 2, "top", "k", false).is_empty(), "%s: not dressed" % family)
	for family: String in FaceDressing.DRESSED:
		for place: String in ["top", "foot"]:
			for n: int in range(40):
				var key: String = "e%d:%s" % [n, family]
				var pieces: Array[Dictionary] = FaceDressing.plan(family, n % 4, place, key, false)
				check(not pieces.is_empty(), "%s %s %s: nothing" % [key, family, place])
				var along: Array[float] = []
				for piece: Dictionary in pieces:
					check(float(piece["depth"]) >= FaceDressing.DEPTH.x - 0.001, "%s: a piece %.2f from the cell line" % [key, float(piece["depth"])])
					check(absf(float(piece["along"])) <= FaceDressing.ALONG_END + 0.001, "%s: a piece past the side's end" % key)
					along.append(float(piece["along"]))
				check(spread(along) >= UNEVEN, "%s %s %s: evenly spaced (%.2f)" % [key, family, place, spread(along)])
				var light: Array[Dictionary] = FaceDressing.plan(family, n % 4, place, key, true)
				check(light.size() < pieces.size(), "%s %s light: %d pieces against %d" % [key, place, light.size(), pieces.size()])
				check(not light.any(func(p: Dictionary) -> bool: return p["layer"] == "tuft"), "%s light: no tufts" % key)
			check(FaceDressing.plan(family, 3, place, "v", false).size() > FaceDressing.plan(family, 0, place, "v", false).size(),
				"%s %s: variant 3 grows more than 0" % [family, place])
	check(layers(FaceDressing.plan("sandstone", 3, "top", "s", false)).has("pines"), "sandstone's top: pines")
	check(layers(FaceDressing.plan("sandstone", 1, "foot", "s", false)).has("scree"), "sandstone's foot: scree")
	check(layers(FaceDressing.plan("chalk", 1, "foot", "c", false)).has("shingle"), "chalk's foot: shingle")
	check(layers(FaceDressing.plan("bank", 1, "top", "b", false)).has("tufts"), "a cut bank's top: grass")
	var word: String = "nB2eR0wS1"
	check(FaceDressing.face_in({"faces": word}, 1) == {"family": "bank", "variant": 2}, "north: a cut bank of variant 2")
	check(FaceDressing.face_in({"faces": word}, 2) == {"family": "rock", "variant": 0}, "east: rock")
	check(FaceDressing.face_in({"faces": word}, 0) == {"family": "sandstone", "variant": 1}, "west: sandstone")
	check(FaceDressing.face_in({"faces": word}, 3).is_empty(), "south: no face")
	check(FaceDressing.face_in({}, 1).is_empty(), "no word: no face")
	if not failed:
		print("PASS: face dressing: families, off the cell line, uneven, variants, light")
	end_test(1 if failed else 0)
