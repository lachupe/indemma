# tier: fast
extends "res://tests/test_support.gd"

# The space model's shape (FEAT.83 step 5, docs/tasks/archive/space-model/DESIGN.md 2.1 and 2.6, the contract): no space record,
# overlay space entry or bake answer carries `anchor`, `entrance`, `entrances`, `outsides`, `outside`, `stands` or a
# `footprint` measured from a room; a space's main way is its `front`.
#
#   - the shipped layers of schema 4 (layout_hand.json, found.json, its bake section, its placement answers) say none of
#     the old words; a Portal's `by` is never "anchor";
#   - a layer of schema 3 (`anchor`, `footprint` with `at`, `entrances`, `outside`, `stands`, display "portal") is read into
#     schema 4 once: `front`, `into`, `portals` (the footprint's `at` the front Portal's `offset`), "instance";
#   - a layout record (MapLayout.space()) holds its main way as `front` {room, dir, to} and none of anchor, side, way,
#     entrance; a space whose main way is a way out only keeps it (front_way()) with no Portal there (decision C), which is
#     the way the bake answer names as its `front` (BakeAnswer.of(), the 18 spaces of 2026-10-24);
#   - a layout record keeps its front Portal's fit as `front_fit` in the Portal's terms (FEAT.105: no `footprint` round a
#     room, no `footprint_origin`), the front Portal's `at` and `size` exactly;
#   - room lines are held as the files hold them (FEAT.105): a place in a space is the line's `local`, a size there "in":
#     "local"; no `position` or `size` says a `frame`.
#
#   ./run.sh --headless --script tests/space_shape_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")
const OLD_SPACE_FIELDS: Array[String] = ["anchor", "entrance", "entrances", "outsides", "outside", "stands", "footprint"]
const OLD_RECORD_FIELDS: Array[String] = ["anchor", "side", "way", "entrance", "footprint", "footprint_origin", "hand_entrances"]
const SHIPPED: Array[String] = ["res://data/overlays/layout_hand.json", "res://data/overlays/found.json"]

var failed: bool = false
var scratch: Array[String] = []

func run() -> void:
	shipped_checks()
	old_layer_checks()
	record_checks()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	end_test(1 if failed else 0)

## The old words a space entry `entry` still says, by name.
static func old_words(entry: Dictionary) -> Array[String]:
	var said: Array[String] = []
	for field: String in OLD_SPACE_FIELDS:
		if entry.has(field):
			said.append(field)
	return said

func shipped_checks() -> void:
	for path: String in SHIPPED:
		var file: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		check(file is Dictionary and int((file as Dictionary).get("schema", 0)) == OverlaySchema.SCHEMA, "%s is of schema 4" % path)
		if not file is Dictionary:
			continue
		var wrong: Array[String] = []
		for id: Variant in (file as Dictionary).get("spaces", {}):
			var entry: Dictionary = file["spaces"][id]
			if not old_words(entry).is_empty():
				wrong.append("%s %s" % [id, old_words(entry)])
			var placed: Variant = entry.get("placed")
			if placed is Dictionary and (((placed as Dictionary).get("was", {}) as Dictionary).has("anchor")
					or ((placed as Dictionary).get("seat", {}) as Dictionary).has("anchor_at")):
				wrong.append("%s placed %s" % [id, placed])
		check(wrong.is_empty(), "%s: no space says an old word: %s" % [path, wrong.slice(0, 5)])
		var bake: Dictionary = (file as Dictionary).get("bake", {}) if (file as Dictionary).get("bake") is Dictionary else {}
		var bad: Array[String] = []
		for id: Variant in bake.get("spaces", {}):
			var space: Dictionary = bake["spaces"][id]
			if not old_words(space).filter(func(field: String) -> bool: return field != "footprint").is_empty() or not space.has("front"):
				bad.append("%s %s" % [id, space.keys()])
			for portal: Variant in space.get("portals", []):
				if str((portal as Dictionary).get("by", "")) == "anchor":
					bad.append("%s portal by anchor" % id)
		check(bad.is_empty(), "%s: the bake answer names each space's front, and no anchor, stands or entrances: %s" % [path, bad.slice(0, 5)])

func old_layer_checks() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", "A Field")
	add_room(map, "10", Vector3i(-1, 0, 0), "INDOORS", "A Hut")
	both(map, "1", "west", "10")
	var path: String = "user://space-shape-old-%d.json" % OS.get_process_id()
	scratch.append(path)
	AtomicFile.write_text(path, JSON.stringify({"schema": 3, "world": "mume", "spaces": {
		"space:hut": {"rooms": ["10"], "anchor": {"room": "1", "side": "west", "to": "10"}, "display": "portal", "origin": "hand",
			"footprint": {"at": [-16.0, 0.0], "size": [16.0, 16.0]}, "outside": "none", "stands": "anchor",
			"entrances": [{"room": "1", "side": "north", "display": "plain"}]},
		"space:shed": {"rooms": ["10"], "footprint": {"own": true}, "origin": "hand"}}}))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [path], map), "a layer of schema 3 loads: %s" % overlay.error)
	var hut: Dictionary = overlay.space_entry("space:hut")
	check(old_words(hut).is_empty() and hut.get("front") == "1 west" and hut.get("into") == "10" and hut.get("display") == SpaceSchema.INSTANCE,
		"its space is held in schema 4, its anchor its front and into, portal an instance: %s" % [hut])
	var front: Dictionary = SpaceSchema.front_said(hut)
	check(OverlayIO.same(front.get(SpaceSchema.OFFSET), [-16.0, 0.0]) and OverlayIO.same(front.get("size"), [1.0, 1.0])
		and front.get("look") == SpaceSchema.LOOK_NONE and front.get("stands") == "room",
		"its footprint, outside and stands are its front Portal's, the footprint's `at` as the layer said it: %s" % [front])
	check(SpaceSchema.said_ways(hut).size() == 1 and OverlaySchema.entrance_display(SpaceSchema.said_ways(hut)[0]) == "plain",
		"its other way in is a Portal of its own: %s" % [hut.get("portals")])
	var shed: Dictionary = overlay.space_entry("space:shed")
	check(old_words(shed).is_empty() and not shed.has("front") and bool(SpaceSchema.front_said(shed).get("own", false)),
		"a footprint with no anchor is the main way's Portal, whichever way that is (MAIN_WAY): %s" % [shed])
	check(not OverlaySchema.space_error({"anchor": {"room": "1", "side": "west"}}).is_empty()
		and not OverlaySchema.space_error({"footprint": {"size": [16.0, 16.0]}}).is_empty()
		and OverlaySchema.space_error({"front": "1 west", "portals": {"1 west": {"at": [0.5, 1.0], "size": [1.0, 1.0]}}}).is_empty(),
		"a layer held in memory takes schema 4's words, not the old ones")

func record_checks() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", "A Field")
	add_room(map, "2", Vector3i(5, 0, 0), "FIELD", "A Meadow")
	add_room(map, "10", Vector3i(-1, 0, 0), "INDOORS", "A Hut")
	add_room(map, "20", Vector3i(6, 0, 0), "INDOORS", "A Lean-to")
	both(map, "1", "west", "10")
	# A way out only: the lean-to leads west to the meadow, and nothing leads in.
	map.room_table.set_exit("20", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["2"]})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"space:hut": {"rooms": ["10"], "front": "1 west", "origin": "hand"},
		"space:lean-to": {"rooms": ["20"], "front": "2 east", "into": "20", "origin": "hand"}}))
	var layout: MapLayout = map.layout
	for id: StringName in [&"space:hut", &"space:lean-to"]:
		var record: Dictionary = layout.space(id)
		var said: Array[String] = []
		for field: String in OLD_RECORD_FIELDS:
			if record.has(field):
				said.append(field)
		check(not record.is_empty() and said.is_empty() and record.get("front") is Dictionary, "%s's record holds its main way as front, no %s: %s" % [id, said, record.keys()])
	var fit: Dictionary = layout.space(&"space:hut").get("front_fit", {})
	var hut_front: Dictionary = layout.front_portal(&"space:hut")
	check(not fit.is_empty() and (hut_front["at"] as Vector2) == fit["at"] and (hut_front["size"] as Vector2) == fit["size"],
		"the hut's record keeps its front Portal's fit in the Portal's terms: %s, Portal %s" % [fit, hut_front])
	# Room lines held as written: a file's `local` and a size in it read as they are; a layer of schema 3's framed
	# position and size read into them once.
	var lines: Dictionary = {"rooms": {"10": {"position": {"at": [3, 0, 0], "frame": "space:hut"}, "size": {"cells": [2, 1], "frame": "space:hut"}},
		"1": {"position": {"at": [0, 1, 0], "frame": ""}}}}
	SpaceSchema.rooms_from_v3(lines)
	check(lines["rooms"]["10"] == {"local": {"space": "space:hut", "at": [3, 0, 0]}, "size": {"cells": [2, 1], "in": "local"}}
		and lines["rooms"]["1"] == {"position": {"at": [0, 1, 0]}} and SpaceSchema.place_frame(lines["rooms"]["10"]) == "space:hut"
		and SpaceSchema.size_frame(lines["rooms"]["10"]) == "space:hut",
		"a layer of schema 3's room lines are read into schema 4 once: %s" % [lines])
	check(not OverlaySchema.valid_position({"at": [0, 0], "frame": "space:hut"}) and OverlaySchema.valid_size({"cells": [2, 1], "in": "local"})
		and not OverlaySchema.valid_size({"cells": [2, 1], "frame": "space:hut"}) and OverlaySchema.valid_local({"space": "space:hut"}),
		"and the overlay's checks take only that shape")
	check(SpaceSchema.front_room(layout.space(&"space:hut")) == "1" and SpaceSchema.front_side(layout.space(&"space:hut")) == MapLayout.HORIZONTAL.find("west")
		and SpaceSchema.front_into(layout.space(&"space:hut")) == "10" and layout.front_portal(&"space:hut").get("key") == "1 west",
		"the hut is entered from 1 west into 10, its front Portal there: %s" % [layout.front_way(&"space:hut")])
	var lean: Dictionary = layout.front_way(&"space:lean-to")
	check(str(lean.get("room", "")) == "2" and str(lean.get("dir", "")) == "east" and layout.front_portal(&"space:lean-to").is_empty()
		and layout.portals_of(&"space:lean-to").is_empty(),
		"a main way that is a way out only is kept, with no Portal there (decision C): %s %s" % [lean, layout.portals_of(&"space:lean-to")])

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	map.room_table.set_exit(a, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": ["EXIT"], "door_flags": [], "door_name": "",
		"outgoing": [a]})
