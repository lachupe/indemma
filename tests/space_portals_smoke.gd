# tier: fast
extends "res://tests/test_support.gd"

# No room defines a space's frame (FEAT.83 step 2, docs/tasks/archive/space-model/DESIGN.md 2.3; the user's decision A: "If this
# member is only used once for initialization - ok. If it becomes reincarnation of the anchor under another name - not
# ok. This room should be possible to delete right after the space with it was created. Delete, remove, move -
# anything."). On a made-up map, a tunnel of three rooms entered from 2 north (into 10, its main way) and from 3 north
# (into 11), with a loft over 11 and a loft stacked over 10 by its way up, made a space with snew; then its former
# entrance room 10:
#   - taken out (sremove) right after: the space stays, with its frame's numbers and its parent stored, its other
#     Portals and every other room's cell; the loft that stood over 10 is pinned where it stood (`local`);
#   - gone from the map, under the stored entry and under one with no frame stored (the adapter's seed): the same;
#   - moved by hand (mset): every other room stays.
#
#   ./run.sh --headless --script tests/space_portals_smoke.gd

var failed: bool = false
var scratch: Array[String] = []

const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "exits": {"east": "2"}},
	"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1", "east": "3", "north": "10"}},
	"3": {"cell": Vector3i(2, 0, 0), "exits": {"west": "2", "east": "4", "north": "11"}},
	"4": {"cell": Vector3i(3, 0, 0), "exits": {"west": "3"}},
	"10": {"cell": Vector3i(1, 1, 0), "terrain": "TUNNEL", "exits": {"south": "2", "east": "11", "up": "21"}},
	"11": {"cell": Vector3i(2, 1, 0), "terrain": "TUNNEL", "exits": {"south": "3", "west": "10", "east": "12", "up": "20"}},
	"12": {"cell": Vector3i(3, 1, 0), "terrain": "TUNNEL", "exits": {"west": "11"}},
	"20": {"cell": Vector3i(2, 1, 1), "terrain": "TUNNEL", "exits": {"down": "11"}},
	"21": {"cell": Vector3i(6, 1, 1), "terrain": "TUNNEL", "exits": {"down": "10"}},
}
const MEMBERS: Array[String] = ["10", "11", "12", "20", "21"]

func run() -> void:
	var made: Dictionary = make_space()
	if made.is_empty():
		end_test(1)
		return
	var id: StringName = made["id"]
	var entry: Dictionary = made["entry"]
	var map: MapCatalogue = made["map"]
	var before: Dictionary = cells_of(map.layout, MEMBERS)
	var portals_before: Array[String] = keys_of(map.layout, id)
	check(map.layout.front_way(id)["room"] == "2" and map.layout.front_way(id)["to"] == "10",
		"snew enters the space from 2 north into 10: %s" % [map.layout.front_way(id)])
	check(portals_before.has("2 north") and portals_before.has("3 north"), "Its Portals are 2 north and 3 north: %s" % [portals_before])
	check(entry.get("frame") == {"base": [1, 1, 0]} and entry.get("parent") == "",
		"snew stores the frame's numbers, seeded once from 10's cell, and the parent: %s" % [entry])
	check(before["21"] == Vector3i(1, 1, 1) and before["20"] == Vector3i(2, 1, 1), "The lofts stand over 10 and 11: %s" % [before])
	removed(made, before, portals_before)
	deleted(entry, before, portals_before, true)
	deleted(entry, before, portals_before, false)
	moved(before)
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Space portals smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## A fresh map and an overlay of a file of its own, the space made of MEMBERS with snew: {"map", "overlay", "ops", "sel",
## "id", "entry"}; {} where snew failed.
func make_space(rooms: Dictionary = ROOMS) -> Dictionary:
	var map: MapCatalogue = made_up_catalogue(rooms)
	var user_file: String = "user://space-portals-%d-%d.json" % [OS.get_process_id(), scratch.size()]
	scratch.append(user_file)
	AtomicFile.write_text(user_file, JSON.stringify({"schema": 3, "world": "mume", "rooms": {}, "spaces": {}}))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [user_file], map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	var sel := EditSelection.new()
	sel.body = "2"
	sel.looked_at = "2"
	sel = ops.run("mselect " + " ".join(PackedStringArray(MEMBERS.map(func(room: String) -> String: return "mume:%d" % (1000 + int(room))))), sel).selection
	var made: GeometryOps.OpResult = ops.run("snew The Tunnel", sel)
	check(made.ok and not GeometryOps.diff_empty(made.diff), "snew makes the space: %s" % made.message)
	if not made.ok:
		return {}
	ops.write(made.diff)
	var id: StringName = made.selection.space
	relayout(map, overlay, ops)
	return {"map": map, "overlay": overlay, "ops": ops, "sel": made.selection, "id": id, "entry": overlay.space_entry(str(id))}

func relayout(map: MapCatalogue, overlay: MapOverlay, ops: GeometryOps) -> void:
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	ops.laid_out_again(map.layout)

## Each room's cell in the frame its space lays it out in (RectIndex.authored_cell(): a miniature's rooms before they are
## drawn in the frame round it).
static func cells_of(layout: MapLayout, rooms: Array) -> Dictionary:
	var cells: Dictionary = {}
	for room: Variant in rooms:
		if layout.room_table.has(str(room)):
			cells[str(room)] = RectIndex.authored_cell(layout, str(room))
	return cells

static func keys_of(layout: MapLayout, id: StringName) -> Array[String]:
	var keys: Array[String] = []
	for portal: Dictionary in layout.portals_of(id):
		keys.append(str(portal["key"]))
	return keys

## Every room of `rooms` stands where `before` has it, in space `id`.
func kept(layout: MapLayout, id: StringName, before: Dictionary, rooms: Array, what: String) -> void:
	var now: Dictionary = cells_of(layout, rooms)
	for room: Variant in rooms:
		check(layout.space_of(str(room)) == id and now.get(str(room)) == before[str(room)],
			"%s: %s stays in %s at %s (now %s in %s)" % [what, room, id, before[str(room)], now.get(str(room)), layout.space_of(str(room))])

## The space's Portals but the way into the room that left: kept.
func portals_kept(layout: MapLayout, id: StringName, portals_before: Array[String], gone: String, what: String) -> void:
	var now: Array[String] = keys_of(layout, id)
	for key: String in portals_before:
		if key != gone:
			check(now.has(key), "%s: its Portal %s stays: %s" % [what, key, now])

## 10 taken out of the space right after it was made.
func removed(made: Dictionary, before: Dictionary, portals_before: Array[String]) -> void:
	var map: MapCatalogue = made["map"]
	var ops: GeometryOps = made["ops"]
	var id: StringName = made["id"]
	var sel: EditSelection = ops.run("mselect mume:1010", made["sel"]).selection
	var out: GeometryOps.OpResult = ops.run("sremove", sel)
	check(out.ok and not GeometryOps.diff_empty(out.diff), "sremove takes 10, the room the space is entered by, out: %s" % out.message)
	if not out.ok:
		return
	var after: Dictionary = (out.diff["spaces"][str(id)] as Dictionary)["after"]
	check(after.get("frame") == {"base": [1, 1, 0]} and after.get("parent") == "" and not "mume:1010" in after.get("rooms", []),
		"and the space keeps its frame's numbers and its parent: %s" % [after])
	var pinned: Dictionary = ((out.diff["rooms"] as Dictionary).get("21", {}) as Dictionary).get("after", {})
	check(pinned.get("local") == {"space": str(id), "at": [1, 1, 1], "was": [6, 1, 1]},
		"21, stacked by 10's way up, is pinned where it stood, as its own `local`: %s" % [out.diff["rooms"]])
	ops.write(out.diff)
	relayout(map, made["overlay"], ops)
	check(not map.layout.space(id).is_empty() and map.layout.space_of("10") == MapLayout.WORLD, "The space stays, 10 back in the world")
	kept(map.layout, id, before, ["11", "12", "20", "21"], "10 taken out")
	portals_kept(map.layout, id, portals_before, "2 north", "10 taken out")
	check(map.layout.front_way(id)["room"] == "3" and map.layout.front_way(id)["to"] == "11",
		"It is entered by its other way now, 3 north: %s" % [map.layout.front_way(id)])

## 10 gone from the map (MMapper's), under the entry snew wrote (`stored`) or under the same entry with no frame and no
## parent stored, which the adapter seeds from the room its way now leads into.
func deleted(entry: Dictionary, before: Dictionary, portals_before: Array[String], stored: bool) -> void:
	var rooms: Dictionary = ROOMS.duplicate(true)
	rooms.erase("10")
	rooms.erase("21")
	for room: String in rooms:
		var exits: Dictionary = rooms[room]["exits"]
		for direction: String in exits.keys():
			if exits[direction] in ["10", "21"]:
				exits.erase(direction)
	var map: MapCatalogue = made_up_catalogue(rooms)
	var said: Dictionary = entry.duplicate(true)
	if not stored:
		said.erase("frame")
		said.erase("parent")
	var id: StringName = &"space:the-tunnel"
	LayoutSpaces.apply_spaces(map.layout, {str(id): said}, null, {})
	var what: String = "10 gone from the map" + ("" if stored else ", no frame stored")
	check(not map.layout.space(id).is_empty(), "%s: the space stays: %s" % [what, map.layout.warnings])
	kept(map.layout, id, before, ["11", "12", "20"], what)
	portals_kept(map.layout, id, portals_before.filter(func(key: String) -> bool: return not key.begins_with("10 ")), "2 north", what)

## 10 moved by hand inside the space (mset), then by another step: every other room stays.
func moved(before: Dictionary) -> void:
	var fresh: Dictionary = make_space()
	if fresh.is_empty():
		return
	var map: MapCatalogue = fresh["map"]
	var ops: GeometryOps = fresh["ops"]
	var id: StringName = fresh["id"]
	var sel: EditSelection = ops.run("mselect mume:1010", fresh["sel"]).selection
	var step: GeometryOps.OpResult = ops.run("mset 1 3 0", sel)
	check(step.ok, "mset moves 10 in the space: %s" % step.message)
	if not step.ok:
		return
	ops.write(step.diff)
	relayout(map, fresh["overlay"], ops)
	check(RectIndex.authored_cell(map.layout, "10") == Vector3i(1, 3, 0), "10 stands where it was put: %s" % RectIndex.authored_cell(map.layout, "10"))
	kept(map.layout, id, before, ["11", "12", "20"], "10 moved")
	# The loft over it goes with it, as mset carries the rooms stacked over a room it moves (written in the step itself).
	check(RectIndex.authored_cell(map.layout, "21") == Vector3i(1, 3, 1) and (step.diff["rooms"] as Dictionary).has("21"),
		"and the loft stacked over it is carried with it by the step: %s" % RectIndex.authored_cell(map.layout, "21"))
