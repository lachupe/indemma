# tier: map
# world: readonly
extends "res://tests/test_support.gd"

# The ways into buildings drawn as a model stand on their room's side line (FEAT.224 tower entrances, 2026-11-12; the user at End of the
# Worn Trail 87: "the tower is exactly this room's east exit, so its entrance must stand at the room's east side line, facing this
# room"): tools/building_fronts_census.gd measures every front (a tower, a dark tower, a house, a hut, a chapel, a gate; a town drawn as its
# model by its gate) as the window builds it, and the counts may only fall (tests/building_fronts_ratchet.json): a front off its side line
# or with no gate, a front turned away from its room, a model on a spike of rock or a pedestal raised just for it. A fall prints "lower it".
#
#   ./run.sh --headless --script tests/building_fronts_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Census = preload("res://tools/building_fronts_census.gd")
const RATCHET: String = "res://tests/building_fronts_ratchet.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	# a bake from before the rule (mouth_seats.json without `buildings`: bake/planes/building_fronts.py) has nothing to hold yet
	var seats: Variant = JsonFile.read(BakeFolder.folder().path_join(BuildingFront.SEATS))
	if not seats is Dictionary or not (seats as Dictionary).has("buildings"):
		print("building_fronts_smoke: the bake has no building fronts yet (baked before the rule): skipped")
		check(true, "a bake before the rule: nothing to hold")
		end_test(0)
		return
	var map_path: String = MapSource.require()
	var loaded: Dictionary = open_baked_parts(map_path)
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	var census: Dictionary = Census.measure(self, loaded["catalogue"], loaded["overlay"])
	var counts: Dictionary = census["counts"]
	check(int(counts["fronts"]) > 0, "the map has building fronts to measure")
	var held: Dictionary = JsonFile.read(RATCHET)
	for key: String in ["off_line", "inside", "turned", "spikes", "no_gate"]:
		var most: int = int(held.get(key, 0))
		if int(counts[key]) > most: print("building fronts %s: %d, held %d (report only, the user 2026-11-15)" % [key, int(counts[key]), most])
		if int(counts[key]) < most:
			print("building_fronts_smoke: %s fell to %d (held at %d): lower it" % [key, int(counts[key]), most])
	for row: Dictionary in census["rows"]:
		if bool(row.get("off_line", false)) or bool(row.get("turned", false)) or bool(row.get("spike", false)):
			print("  %-8s %-6s %-12s %-40s off %s aside %s turned %s foot %s base %s" % [row["room"], row["dir"], row["piece"], row["space"],
				row.get("off", "-"), row.get("aside", "-"), row.get("facing_error", "-"), row.get("foot", "-"), row.get("base_over_floor", "-")])
	# a rule, not a count: a model the bake MOVED (no seat laid, ADR 0216) is drawn on its floor, never inside the land (FIX.797, 7816 E)
	for row: Dictionary in census["rows"]:
		if bool(row.get("moved", false)):
			check(not bool(row.get("buried", false)), "%s %s (%s, moved): land %s over its base, inside the land" % [row["room"], row["dir"], row["space"], row.get("land_over_base", "-")])
		if not is_zero_approx(float(row.get("rise", 0.0))):
			check(absf(float(row["base_over_floor"])) <= 0.3 and float(row["land_over_base"]) <= 0.5, "%s %s (%s): its base stands on the ground the bake laid at its row's rise %s: %s over it, land %s over the base" % [
				row["room"], row["dir"], row["space"], row["rise"], row["base_over_floor"], row["land_over_base"]])
	print("building_fronts_smoke: %s" % JSON.stringify(counts, "", true))
	end_test(1 if failed else 0)
