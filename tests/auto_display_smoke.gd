# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const FIXTURE: String = "res://tests/fixtures/parity/auto_display.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Array = (JsonFile.read(FIXTURE) as Dictionary).get("rows", [])
	check(not rows.is_empty(), "The fixture has rows")
	for row: Dictionary in rows:
		check_eq(LayoutPlacement.auto_display(float(row["scale"]), float(row["floor"]), bool(row["vertical"]), int(row["storeys"]), bool(row["in_instance"]),
				bool(row["hand_size"])),
				str(row["display"]), str(row["case"]))
	for row: Dictionary in (JsonFile.read(FIXTURE) as Dictionary).get("ancestors", []):
		check_eq(LayoutPlacement.under_instance(row["displays"] as Array), bool(row["inside"]), str(row["case"]))
	var record: Dictionary = {"box": {"low": Vector3i(3, -4, -2), "high": Vector3i(5, -4, 0)}}
	check_eq(LayoutPlacement.laid_storeys(record), 3, "The storeys of a laid box")
	check_settlement_on_its_way()
	print("Auto display smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_settlement_on_its_way() -> void:
	var map := MapCatalogue.new()
	var cells: Dictionary[String, Vector3i] = {"1": Vector3i(0, 0, 0), "2": Vector3i(1, 0, 0), "3": Vector3i(5, 0, 0),
		"4": Vector3i(5, 1, 0), "5": Vector3i(5, 2, 0), "6": Vector3i(1, 0, 1), "9": Vector3i(5, 3, 0), "7": Vector3i(1, -1, 0),
		"8": Vector3i(1, 2, 0)}
	for id: String in cells:
		map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": "Room " + id,
			"map_position_enu": [cells[id].x, cells[id].y, cells[id].z], "fields": {"terrain": ["ROAD"]}, "exits": {}})
	for way: Array in [["1", "east", "2"], ["2", "east", "3"], ["3", "north", "4"], ["4", "north", "5"], ["5", "north", "9"], ["2", "up", "6"]]:
		for turn: Array in [[way[0], way[1], way[2]], [way[2], MapPresentation.opposite(way[1]), way[0]]]:
			map.room_table.set_exit(turn[0], turn[1], {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [turn[2]]})
	var spaces: Dictionary = {"space:test:village": {"rooms": ["2", "3", "4", "5", "6", "9"], "front": "1 east", "icon": "village",
		"origin": "hand"}}
	var file: String = "user://auto-display-%d.json" % OS.get_process_id()
	AtomicFile.write_text(file, JSON.stringify(SpaceFixture.file(spaces)))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [file], map), "The layer of the made-up village loads: %s" % overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), OverlayPositions.room_positions(overlay))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var village: Dictionary = map.layout.space(&"space:test:village")
	print("DIAG box=%s fit=%s answers=%s at=%s free=%s cells=%s" % [village.get("box"), village.get("fit"), map.layout.fit_answers, LayoutPlacement.fit_in_units(village),
		[-1, 1, 2, 3].map(func(k: int) -> bool: return map.layout.cell_free(MapLayout.WORLD, Vector3i(1, k, 0))),
		["1", "7", "8", "2", "9"].map(func(id: String) -> Array: return [id, map.layout.cell_of(id), map.layout.frame_of(id), map.layout.space_of(id)])])
	check(str(village.get("icon", "")) == "village" and str(village.get("display", "")) == "portal" and str(village.get("footprint_by", "")) == "fit",
		"The made-up village is drawn as its model on a fitted footprint: %s %s by %s" % [village.get("icon"), village.get("display"), village.get("footprint_by")])
	check_eq((LayoutPlacement.fit_in_units(village)["at"] as Vector2).y, 0.0,
		"A village entered from the west, open only to the north of its way, stands centred on the way")
