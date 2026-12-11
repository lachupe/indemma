# tier: map
extends "res://tests/test_support.gd"

# Every way in's piece stands at the side its way leaves the room by (FIX.531, the user, 2026-11-15: "One of the most critical issues is
# the position of instance entrances - they were placed in the middle of the parent room, or even outside of parent room"):
# tools/entrance_position_census.gd measures every horizontal way from a room of the world into an instance (its front and its side
# doors) and every miniature's main way as the window builds them, and the counts of the ways off their side may only fall
# (tests/entrance_position_ratchet.json): `middle` (the front further inside the room than a facade's depth), `outside` (a gap between
# room and piece, or past the side's ends), `wrong_side` (turned away), `undrawn` (no piece at all). A fall prints "lower it". The ways
# that draw nothing are exactly the bake's `none` rows (fact wayin.drawn, mouth_seats.json `drawn`).
#
#   ./run.sh --headless --script tests/entrance_position_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const Census = preload("res://tools/entrance_position_census.gd")
const RATCHET: String = "res://tests/entrance_position_ratchet.json"
const HELD: Array[String] = ["middle", "outside", "wrong_side", "undrawn"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack([MapSource.OVERLAY]))
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	var census: Dictionary = Census.measure(self, loaded["catalogue"], loaded["overlay"])
	var counts: Dictionary = census["counts"]
	check(int(counts["ways"]) > 0, "the map has ways in to measure")
	# fact wayin.drawn's drawn check: what draws nothing is exactly what the bake wrote `none` for (bake/planes/mouth_choice.py drawn_table())
	check((counts["undrawn_not_none"] as Array).is_empty() and (counts["none_drawn"] as Array).is_empty(),
		"the ways that draw nothing are the bake's none rows: undrawn but worded %s; none but drawn %s" % [
			(counts["undrawn_not_none"] as Array).slice(0, 12), (counts["none_drawn"] as Array).slice(0, 12)])
	var held: Dictionary = JsonFile.read(RATCHET)
	for key: String in HELD:
		var most: int = int(held.get(key, 0))
		if int(counts[key]) > most: print("ways in %s: %d, held %d (report only, the user 2026-11-15)" % [key, int(counts[key]), most])
		if int(counts[key]) < most:
			print("entrance_position_smoke: %s fell to %d (held at %d): lower it" % [key, int(counts[key]), most])
	if failed:
		for row: Dictionary in census["rows"]:
			if str(row["bucket"]) in HELD:
				print("  %-10s %-9s %-8s %-6s %-10s by %-6s %-22s off %s aside %s" % [row["bucket"], row["kind"], row["room"], row["dir"], row["piece"],
					row["by"], row["footprint_by"], row.get("off", "-"), row.get("aside", "-")])
	print("entrance_position_smoke: %s" % JSON.stringify(counts, "", true))
	end_test(1 if failed else 0)
