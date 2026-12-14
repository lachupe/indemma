# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var result: BakedMapLoad.Loaded = MapSource.HeadlessWorld.load(map_path, MapSource.layers(), "")
	check(result.error.is_empty(), "the map and the shipped layers lay out: " + result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var dead: Array[Dictionary] = OverlayPositions.dead_positions(result.overlay, result.layout)
	var named: PackedStringArray = []
	for line: Dictionary in dead:
		named.append("%s %s (%s): %s" % [line["field"], SpaceRead.key_of(result.layout, str(line["room"])),
			str((result.catalogue.rooms.get(str(line["room"]), {}) as Dictionary).get("name", "")), line.get("text", line["reason"])])
	check(dead.is_empty(), "every shipped hand line stands in the frame it was made in: %d do not\n  %s" % [dead.size(), "\n  ".join(named)])
	var unbound: Array[String] = SpaceRulesLoad.unbound_entries(result.overlay, SpaceRulesLoad.from_found(result.overlay.found, result.catalogue), result.catalogue)
	check(unbound.is_empty(), "every shipped hand space entry binds rooms of this map: %d do not\n  %s" % [unbound.size(), "\n  ".join(unbound)])
	end_test(0 if not failed else 1)
