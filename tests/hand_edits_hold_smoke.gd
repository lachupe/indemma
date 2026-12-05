# tier: map
extends "res://tests/test_support.gd"

# Every hand entry of the shipped overlay layers holds in the built world. One data-driven test in place of the seven
# that pinned batches of hand edits room by room (havens_block, gulf_tharbad_mapedits, farm_house, mapedit_block,
# buckland_gate, gulf_wreck_seen, falls_hand). The rooms and spaces come from the layers' own entries
# (MapOverlay.data, the shipped layers merged: never the user's live overlay, tests/overlay_source_smoke.gd); nothing
# here names a room, a height or a count. What any correct map satisfies, whatever the geometry becomes:
#
# - a hand `position` puts the room where it says (centre, storey, frame), a hand `size` gives it that size, unless
#   the layout reports the line dead (MapLayout.places.stale: its frame was rejected or the map moved the room);
# - every room key the layers name resolves: the map is of their lineage and no `mm:` key names nothing (FIX.915);
# - a hand space (origin hand) is laid out as it says: a `rejected` one is no space, a `display` one is drawn so, a room it `add`s is a member, a portal's `anchor` is its anchor;
# - no hand position or size leaves two rooms standing in the same place (a Clash, FEAT.78: rough moves leave them
#   only while an Edit pack is open, and it closes with none; OpsClashes.find());
# - no hand position is newly lost: every one the layout does not apply, or applies over a base that moved, is answered
#   before a pack closes (FEAT.79, OpsWhere.lost()); those lost when that was built are in data/lost_places_known.json;
# - a side a hand kinded or opened (`side_kinds`, `boundaries`) resolves to that kind/boundary; a hand `suppress`ed
#   prop is not among the room's props, and a prop a hand placed is in the room's props.
#
#   ./run.sh --headless --script tests/hand_edits_hold_smoke.gd -- --map=$(tools/store_paths.py map)
#
# Without --map it fails: there is nothing to check. Nothing is rendered.

const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.01

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
var layout: MapLayout
var stale: Dictionary = {}
## Rooms of a massif (data/overlays/massifs.json): the height field lifts and shifts them, the hand's line is the massif's to carry.
var massif: Dictionary = {}

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		push_error("FAIL hand_edits_hold_smoke needs --map=")
		failed = true
		end_test(1)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack(MapSource.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error("FAIL " + str(loaded["error"]))
		end_test(1)
		return
	catalogue = loaded["catalogue"]
	overlay = loaded["overlay"]
	layout = catalogue.layout
	for line: Dictionary in layout.places.stale:
		stale[str(line.get("room", ""))] = true
	read_massifs()
	keys_resolve()
	placements()
	spaces()
	sides_and_props()
	no_clashes()
	none_lost()
	print("hand_edits_hold_smoke: %s, %d checks" % ["FAILED" if failed else "passed", checks_run])
	end_test(1 if failed else 0)

## Every room key the shipped layers name resolves to a room of the map (FIX.915, fact `room.key`'s drawn check), read here
## from the files themselves, not from what the load happened to look up: the map is of the keys' lineage
## (MapCatalogue.check_lineage()); every `mm:<MMapper id>` names a room, and one MUME gave no id; no old key form (by a
## room's content or by the map file's hash) stands. A `mume:` key of a room this map lacks is said, not failed (a room the
## game knows that this map has not). The user's own overlay is never read here.
const KEY_DIRS: Array[String] = ["res://data/overlays", "res://data/overlays/drafts/place-readings", "res://data/world/readings/retired"]
const KEY_FILES: Array[String] = ["res://data/props/murals.json", "res://data/special_places.json", "res://data/door_reads.json"]
func keys_resolve() -> void:
	check(catalogue.lineage_state == "same", "the map is of the hand layers' lineage: %s (%s)" % [catalogue.lineage_state, catalogue.lineage_why])
	var paths: Array[String] = KEY_FILES.duplicate()
	for folder: String in KEY_DIRS:
		for name: String in DirAccess.get_files_at(folder):
			if name.ends_with(".json"):
				paths.append(folder.path_join(name))
	var pattern := RegEx.create_from_string("(?<![0-9A-Za-z_])((mume|mm):[0-9]+|[a-z]+:[0-9a-f]{12}(?![0-9A-Za-z])|local:[0-9a-z]+:[0-9]+)")
	var dead: PackedStringArray = []
	var unserved: PackedStringArray = []
	var missing: PackedStringArray = []
	var keys: int = 0
	for path: String in paths:
		var seen: Dictionary = {}
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			var key: String = found.get_string(1)
			if seen.has(key):
				continue
			seen[key] = true
			keys += 1
			var room: String = catalogue.room_of_key(key)
			if key.begins_with(OverlayKeys.SERVER_PREFIX):
				if room.is_empty():
					missing.append("%s %s" % [path.get_file(), key])
			elif room.is_empty():
				dead.append("%s %s (%s)" % [path.get_file(), key, catalogue.unresolved_keys.get(key, "")])
			elif not str(catalogue.rooms[room].get("server_id", "")).is_empty():
				unserved.append("%s %s (now mume:%s)" % [path.get_file(), key, catalogue.rooms[room]["server_id"]])
	check(dead.is_empty(), "every mm: key of the shipped layers names a room of the map, and no old key form stands: %d of %d dead, %s"
		% [dead.size(), keys, ", ".join(dead.slice(0, 10))])
	check(unserved.is_empty(), "every mm: key names a room MUME gave no id (one that has one is rekeyed: tools/map_rekey.py): %s"
		% ", ".join(unserved.slice(0, 10)))
	if not missing.is_empty():
		print("  WARNING: %d mume: keys name a room this map lacks: %s" % [missing.size(), ", ".join(missing.slice(0, 10))])

## No clash on the shipped layers: every one is resolved before a pack closes (OpsClashes, tools/geo.gd clashes).
func no_clashes() -> void:
	var found: Array[Dictionary] = OpsClashes.find(GeometryOps.new(catalogue, overlay, layout))
	var shown: PackedStringArray = []
	for clash: Dictionary in found.slice(0, 10):
		shown.append(OpsClashes.clash_line(GeometryOps.new(catalogue, overlay, layout), clash))
	check(found.is_empty(), "no two rooms stand in the same place by a hand's line (a Clash): %d, %s" % [found.size(), "; ".join(shown)])

## No new lost hand place on the shipped layers (FEAT.79): a hand position the layout does not apply, or applies over a
## base that moved, is answered (mstale) before a pack closes, never left behind silently (OpsWhere.lost(), tools/geo.gd
## lost). Those the layers held when this was built are named in data/lost_places_known.json, which only shrinks: one
## answered since is said, to be taken out of it.
func none_lost() -> void:
	check(not OpsWhere.known_lost().is_empty(), "the known lost places are read from %s" % OpsWhere.KNOWN_LOST_PATH)
	var ops := GeometryOps.new(catalogue, overlay, layout)
	var known: Dictionary[String, String] = OpsWhere.known_lost_rooms(ops)
	var found: Array[Dictionary] = OpsWhere.lost(ops)
	var fresh: PackedStringArray = []
	var still: Dictionary[String, bool] = {}
	for item: Dictionary in found:
		var room: String = str(item["room"])
		still[room] = true
		if not known.has(room):
			fresh.append("%s [%s]" % [OpsWhere.lost_line(ops, item), SpaceNesting.key_of(layout, room)])
	check(fresh.is_empty(), "no hand position of the shipped layers is newly lost: %d, %s" % [fresh.size(), "; ".join(fresh.slice(0, 10))])
	var answered: PackedStringArray = []
	for room: String in known:
		if not still.has(room):
			answered.append(known[room])
	if not answered.is_empty():
		print("hand_edits_hold_smoke: %d lost places of data/lost_places_known.json are answered now; take them out of it: %s"
			% [answered.size(), ", ".join(answered)])

## The map id a stored key names, "" where this map lacks the room (a line kept for a map that has it). A `mume:` key is a
## server id, read as the layout reads it (SpaceNesting.resolve_key()), never the map id of the same digits (FIX.593: the
## castle's mume:104542, The Castle Stables 11449, was read as Abandoned Cottage 104542).
func room_id(key: String) -> String:
	if catalogue.rooms.has(key):
		return key
	if key.begins_with(OverlayKeys.SERVER_PREFIX):
		return SpaceNesting.resolve_key(layout, key)
	return catalogue.room_of_key(key)

## Whether the space `id` holds `room`: its member, or a member of a space nested in it (a legend's home at one of its
## doors), since the smallest space naming a room holds it (MapLayout, R4).
func holds(id: StringName, room: String) -> bool:
	var at: StringName = layout.space_of(room)
	var seen: Dictionary[StringName, bool] = {}
	while at != MapLayout.WORLD and not seen.has(at):
		if at == id:
			return true
		seen[at] = true
		at = StringName(str(layout.space(at).get("parent", MapLayout.WORLD)))
	return false

func label(id: String) -> String:
	return "%s (%s)" % [str(catalogue.rooms[id].get("name", "")), id] if catalogue.rooms.has(id) else id

func is_hand(value: Variant) -> bool:
	return value is Dictionary and str((value as Dictionary).get("origin", "")) == "hand"

func read_massifs() -> void:
	var text: String = FileAccess.get_file_as_string("res://data/overlays/massifs.json")
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var list: Variant = (parsed as Dictionary).get("massifs")
	for item: Variant in (list.values() if list is Dictionary else (list if list is Array else [])):
		if item is Dictionary:
			for id: Variant in (item as Dictionary).get("rooms", []):
				massif[str(id)] = true

func placements() -> void:
	var rooms: Dictionary = overlay.data.get("rooms", {})
	var placed: int = 0
	var sized: int = 0
	for key: Variant in rooms:
		var entry: Variant = rooms[key]
		if not entry is Dictionary:
			continue
		var id: String = room_id(str(key))
		if id.is_empty() or stale.has(id) or massif.has(id):
			continue
		# Its place, in the world or its space (SpaceSchema.place_of()), and its size.
		var place: Array = SpaceSchema.place_of(entry)
		var position: Variant = place[1]
		var size: Variant = (entry as Dictionary).get("size")
		var frame_ok: bool = false
		if is_hand(position):
			placed += 1
			var at: Array = (position as Dictionary).get("at", [])
			# A line holds in the frame it was made in; a room the layout has since nested in another space (a miniature
			# at a scale, a stack) is that space's to place, and its line is no longer a position of this frame.
			var want_frame: String = str(place[0])
			frame_ok = at.size() >= 3 and (str(layout.frame_of(id)) == want_frame or (want_frame.is_empty() and layout.frame_of(id) == MapLayout.WORLD))
			if frame_ok:
				var centre: Vector2 = layout.centre_of(id)
				check(centre.distance_to(Vector2(float(at[0]), float(at[1]))) < TOLERANCE and (layout.frame_of(id) == MapLayout.WORLD or layout.storey_of(id) == int(at[2])),
						"%s: the hand put it at %s in %s, the layout has %s storey %d" % [label(id), at, want_frame, centre, layout.storey_of(id)])
		if is_hand(size) and (size as Dictionary).get("cells") is Array and ((size as Dictionary)["cells"] as Array).size() >= 2 \
				and str(layout.frame_of(id)) == SpaceSchema.size_frame(entry) and layout.space_of(id) == &"":
			sized += 1
			var cells: Array = (size as Dictionary)["cells"]
			var dims: Vector2 = layout.dims_of(id)
			check(absf(dims.x - float(cells[0])) < TOLERANCE and absf(dims.y - float(cells[1])) < TOLERANCE,
					"%s: the hand sized it %s, the layout has %s" % [label(id), cells, dims])
	check(placed > 0 and sized > 0, "the shipped layers hold hand positions and sizes: %d, %d" % [placed, sized])

func spaces() -> void:
	var section: Dictionary = overlay.spaces()
	var hand: int = 0
	for key: Variant in section:
		var entry: Variant = section[key]
		if not is_hand(entry):
			continue
		hand += 1
		var id := StringName(str(key))
		var record: Dictionary = layout.space(id)
		if str((entry as Dictionary).get("state", "")) == "rejected":
			check(record.is_empty(), "%s: a hand rejected it, the layout has no such space: %s" % [id, str(record.get("display", "")) ])
			continue
		if record.is_empty():
			# A space whose rooms this map lacks, or that another space took over, is the layout's to report (superseded).
			continue
		# As the layout says it (overlay schema 4: an instance is a portal, or a legend's home where its front Portal looks door).
		var display: String = SpaceSchema.said_display(entry) if str((entry as Dictionary).get("display", "")) != "auto" else ""
		if not display.is_empty() and (entry as Dictionary).get("display_by") == null:
			check(str(record.get("display", "")) == display, "%s: the hand drew it as %s, the layout has %s" % [id, display, record.get("display", "")])
		var members: Array = record.get("members", [])
		for list_name: String in ["add"]:
			var listed: Variant = (entry as Dictionary).get(list_name)
			if not listed is Array or layout.superseded.has(id):
				continue
			for member: Variant in listed as Array:
				var mid: String = room_id(str(member))
				if mid.is_empty() or stale.has(mid):
					continue
				check(mid in members or holds(id, mid), "%s: the hand's room %s is a member of it (now in %s)" % [id, label(mid), layout.space_of(mid)])
		var front: Variant = (entry as Dictionary).get("front")
		var anchor_key: String = SpaceIds.way_of(str(front))[0] if front is String else ""
		if not anchor_key.is_empty() and not room_id(anchor_key).is_empty() and display == "portal":
			check(SpaceEntries.front_room(record) == room_id(anchor_key), "%s: the hand anchored it at %s, the layout has %s" % [
					id, label(room_id(anchor_key)), SpaceEntries.front_room(record)])
		# A footprint the hand gave its front Portal stands where and as big as it says (MAPEDIT.123, MAPEDIT.125: a cave
		# mouth on 2 by 2 cells, and one across half a room's cell, made small inside their rooms), unless the layout
		# stood it otherwise for a reason of its own (a face, a legend's door: its footprint_by says so).
		var said: Dictionary = SpaceSchema.said_fit(entry)
		var fit: Variant = record.get("front_fit")
		if said.has("cell_at") and said.has("size") and str(record.get("footprint_by", "")) == "hand" and fit is Dictionary:
			var at := Vector2(float(said["cell_at"][0]), float(said["cell_at"][1]))
			var size: Vector2 = Vector2(float(said["size"][0]), float(said["size"][1])) / Grid.SIZE
			check(((fit as Dictionary)["at"] as Vector2).distance_to(at) <= TOLERANCE and ((fit as Dictionary)["size"] as Vector2).distance_to(size) <= TOLERANCE,
				"%s: the hand's front footprint is %s by %s, the layout has %s by %s" % [id, at, size, (fit as Dictionary)["at"], (fit as Dictionary)["size"]])
	check(hand > 0, "the shipped layers hold hand spaces: %d" % hand)

func sides_and_props() -> void:
	var rooms: Dictionary = overlay.data.get("rooms", {})
	var sides: int = 0
	var suppressed: int = 0
	var placed_props: int = 0
	for key: Variant in rooms:
		var entry: Variant = rooms[key]
		var id: String = room_id(str(key))
		if not entry is Dictionary or id.is_empty():
			continue
		var resolved: Dictionary = overlay.resolve(catalogue, id)
		var boundaries: Variant = (entry as Dictionary).get("boundaries")
		if boundaries is Dictionary:
			for side: Variant in boundaries as Dictionary:
				sides += 1
				check(str((resolved.get("boundaries", {}) as Dictionary).get(side, "")) == str((boundaries as Dictionary)[side]),
						"%s: the hand's boundary %s %s resolves to %s" % [label(id), side, (boundaries as Dictionary)[side], (resolved.get("boundaries", {}) as Dictionary).get(side, "")])
		var kinds: Variant = (entry as Dictionary).get("side_kinds")
		if kinds is Dictionary:
			for side: Variant in kinds as Dictionary:
				var want: Variant = (kinds as Dictionary)[side]
				var got: Variant = (resolved.get("side_kinds", {}) as Dictionary).get(side, {})
				var want_kind: String = str((want as Dictionary).get("kind", "")) if want is Dictionary else str(want)
				var got_kind: String = str((got as Dictionary).get("kind", "")) if got is Dictionary else str(got)
				check(want_kind == got_kind, "%s: the hand's %s side is %s, resolved %s" % [label(id), side, want_kind, got_kind])
		var suppress: Variant = (entry as Dictionary).get("suppress")
		if suppress is Array:
			# `suppress` takes the words' items of a kind out; the hand's own of that kind stay (ADR 0210).
			var words: Array[String] = []
			for item: Dictionary in overlay.room_items(catalogue, id):
				if item.get("origin") != "hand":
					words.append(str(item["prop"]))
			for prop: Variant in suppress as Array:
				suppressed += 1
				check(not str(prop) in words, "%s: the hand suppressed %s, the words' props are %s" % [label(id), prop, words])
		var hand_props: Variant = (entry as Dictionary).get("hand")
		if hand_props is Array and not stale.has(id):
			var names: Array[String] = overlay.room_props(catalogue, id)
			for item: Variant in hand_props as Array:
				if item is Dictionary and (item as Dictionary).has("prop"):
					placed_props += 1
					check(str((item as Dictionary)["prop"]) in names,
							"%s: the hand placed %s, the room's props are %s (a hand item always draws, ADR 0210)" % [label(id), (item as Dictionary)["prop"], names])
	check(sides > 0 and suppressed > 0 and placed_props > 0, "the layers hold hand sides, suppressed props and placed props: %d, %d, %d" % [sides, suppressed, placed_props])
