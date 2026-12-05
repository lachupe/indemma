# tier: map
extends "res://tests/test_support.gd"

# Every hand line of the shipped layers still stands where it was made (docs/current/editor-and-map-edits.md,
# "Changes that no longer match"): on the real map, laid out as the game loads it (HeadlessWorld.load(), the map
# report's sequence), with the shipped layers alone (MapSource.layers(): never the user's live overlay),
#
# - no room's position, local place or size is made in a frame the room is no longer in (MapOverlay.dead_positions()):
#   a hand space made later round rooms that carry older lines repoints those lines into it or takes them out;
# - no hand space entry binds no room (SpaceRulesLoad.unbound_entries(), FIX.660): none names a rules' space found.json
#   does not hold, none lists only rooms the map lacks.
#
# A load warns of either at every start (2026-11-12, "a permanent issue"); this holds them at 0 on main.
# When it fails: tools/map_report.gd -- --map=<map> lists the lines with what each was made in and the space
# that holds the room now.
#
#   ./run.sh --headless --script tests/hand_lines_fresh_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var result: LayoutPipeline.LayoutResult = MapSource.HeadlessWorld.load(map_path, MapSource.layers(), "")
	check(result.error.is_empty(), "the map and the shipped layers lay out: " + result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var dead: Array[Dictionary] = OverlayPositions.dead_positions(result.overlay, result.layout)
	var named: PackedStringArray = []
	for line: Dictionary in dead:
		named.append("%s %s (%s): %s" % [line["field"], SpaceNesting.key_of(result.layout, str(line["room"])),
			str((result.catalogue.rooms.get(str(line["room"]), {}) as Dictionary).get("name", "")), line.get("text", line["reason"])])
	check(dead.is_empty(), "every shipped hand line stands in the frame it was made in: %d do not\n  %s" % [dead.size(), "\n  ".join(named)])
	var unbound: Array[String] = SpaceRulesLoad.unbound_entries(result.overlay, SpaceRulesLoad.from_found(result.overlay.found, result.catalogue), result.catalogue)
	check(unbound.is_empty(), "every shipped hand space entry binds rooms of this map: %d do not\n  %s" % [unbound.size(), "\n  ".join(unbound)])
	end_test(0 if not failed else 1)
