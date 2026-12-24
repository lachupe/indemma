# tier: parked
extends "res://tests/test_support.gd"

# Where each value of a room's overlay entry came from, and why it won (FEAT.26, MapOverlay.field_sources(),
# resolved_sources(), OverlayProvenance). Over the shipped layers only (MapSource.layers()), never the live overlay.
#
#   ./run.sh --headless --script tests/overlay_provenance_smoke.gd -- --map=/path/to/arda.xml
#
# Checks: asking for sources changes nothing merged; the layers each room is noted in, laid over each other as
# merge_patch() does, give exactly the merged entry (a sample of rooms); exactly one winner per field, the value the
# game uses; known rooms name the right layer (a later reading over Pandora, readings.json over the ceiling reading,
# boundaries merged key by key across two layers); an unsaved edit wins; resolve()'s stages and rules. Prints the
# load time, what noting costs and what one room's sources cost.

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func check_hand_materials() -> void:
	var under: Dictionary = {"materials": {"floor": "cobbles", "state": "ruined", "how": {"floor": "stated"}}}
	var merged: Dictionary = under.duplicate(true)
	MapOverlay.merge_patch(merged, {"materials": {"floor": "planks"}}, true)
	check(OverlayIO.same(merged["materials"], {"floor": "planks", "state": "ruined"}), "a hand's materials change only the parts it names: %s" % merged)
	var written: Dictionary = OverlayIO.difference(merged, under)
	check(OverlayIO.same(written, {"materials": {"floor": "planks"}}), "a save writes only the parts the hand changed: %s" % written)
	var replaced: Dictionary = under.duplicate(true)
	MapOverlay.merge_patch(replaced, {"materials": {"floor": "planks"}})
	check(OverlayIO.same(replaced["materials"], {"floor": "planks"}), "a reading's materials replace those below: %s" % replaced)

func run() -> void:
	check_hand_materials()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var map := MapCatalogue.new()
	check(map.load_map(map_path), map.error)
	var overlay := MapOverlay.new()
	var started: int = Time.get_ticks_usec()
	check(OverlayMerge.load_files(overlay, MapSource.layers(), map), overlay.error)
	var load_us: int = Time.get_ticks_usec() - started
	var before: int = hash(var_to_str(overlay.data))

	# What noting costs at load: the note() calls alone over the files as a load binds them.
	var candidates: Array[Dictionary] = []
	for path: String in overlay.sources:
		candidates.append(OverlayProvenance.read_layer(overlay, path))
	started = Time.get_ticks_usec()
	for at: int in range(candidates.size()):
		if not candidates[at].is_empty():
			overlay.note_layer(overlay.sources[at], at, candidates[at])
	var note_us: int = Time.get_ticks_usec() - started
	var noted_rooms: int = (overlay.provenance_index.get("rooms", {}) as Dictionary).size()
	# The same built on first use, as an overlay whose load did not note its layers is.
	started = Time.get_ticks_usec()
	OverlayProvenance.index(overlay)
	var index_us: int = Time.get_ticks_usec() - started
	check((overlay.provenance_index["rooms"] as Dictionary).size() == noted_rooms, "noting at load and on first use agree")
	print("overlay load %.1f ms (%d layers); noting the layers %.1f ms over %d rooms; indexing on first use %.1f ms" % [
		load_us / 1000.0, overlay.sources.size(), note_us / 1000.0, noted_rooms, index_us / 1000.0])

	# The layers each room is noted in, merged as merge_patch() merges them, give exactly the merged entry.
	var files: Dictionary = {}
	var rooms: Array = (overlay.data["rooms"] as Dictionary).keys()
	var compared: int = 0
	var mismatched: Array[String] = []
	for at: int in range(0, rooms.size(), 37):
		var id: String = str(rooms[at])
		var merged: Dictionary = {}
		var whole: Array[Dictionary] = OverlayProvenance._patches(overlay, "rooms", id, files, false)
		for found: Dictionary in whole:
			MapOverlay.merge_patch(merged, found["patch"], OverlayProvenance.hand_source(overlay, found))
		compared += 1
		if not OverlayIO.same(merged, overlay.data["rooms"][id]):
			mismatched.append(id)
		# The entry cut out of each file's text is the entry the whole file gives, where the quick way answers at all.
		if at % 3 == 0:
			var cut: Array[Dictionary] = OverlayProvenance._patches(overlay, "rooms", id, {}, true)
			check(OverlayIO.same(cut, whole), "%s: the quick cut gives what the whole layers give" % id)
	check(compared > 100 and mismatched.is_empty(), "the noted layers rebuild every sampled entry (%d sampled): %s" % [compared, mismatched.slice(0, 5)])

	# One room's sources, as the details window asks: timed, exactly one winner, the winner the game's value.
	var unknown: int = 0
	var slowest_us: int = 0
	var total_us: int = 0
	var asked: int = 0
	for at: int in range(0, rooms.size(), 997):
		var id: String = str(rooms[at])
		started = Time.get_ticks_usec()
		var sources: Dictionary = overlay.field_sources(id)
		var took: int = Time.get_ticks_usec() - started
		total_us += took
		slowest_us = maxi(slowest_us, took)
		asked += 1
		one_winner(sources, id)
		var entry: Dictionary = overlay.room_entry(id)
		for field: String in sources:
			var won: Dictionary = winner(sources[field])
			if str(won.get("layer", "")) == OverlayProvenance.UNSAVED:
				unknown += 1
			check(OverlayIO.same(won.get("value"), value_of(entry, field)), "%s %s: the winner's value is the entry's" % [id, field])
	check(unknown == 0, "a freshly loaded overlay has no unsaved edits (%d)" % unknown)
	print("field_sources for %d rooms: %.1f ms each on average, %.1f ms the slowest" % [asked, total_us / 1000.0 / maxi(asked, 1), slowest_us / 1000.0])
	check(hash(var_to_str(overlay.data)) == before, "asking for sources changes nothing merged")

	# Known rooms, found in two layers each (python scan of data/overlays/*.json).
	var through_ways: String = map.room_of_key("mm:38195")
	if check_room(map, through_ways, "mm:38195"):
		# Its place in Moria, a `local`: the ways reading's, a line of the hand layer since the generated Pandora and ways
		# layers were retired into it (FEAT.109, 2026-10-24), its evidence naming where it came from.
		var position: Array = overlay.field_sources(through_ways).get("local", [])
		var layers: Array = position.map(func(row: Variant) -> String: return str((row as Dictionary)["layer"]))
		var hand: int = layers.find("layout_hand.json")
		check(not layers.has("pandora.json") and not layers.has("readings_ways.json") and hand >= 0
			and "(readings_ways.json, retired 2026-10-24)" in str(overlay.field_sources(through_ways)["local"][hand]["value"]),
			"a ways reading's position is the hand layer's, its origin in its evidence: %s" % [summary(position)])
	var ceiling: String = str(map.server_ids.get("16492833", ""))
	if check_room(map, ceiling, "mume:16492833"):
		var rise: Array = overlay.field_sources(ceiling).get("ceiling_rise", [])
		check(rise.size() == 2 and str(rise[0]["layer"]) == "readings_ceilings.json" and str(rise[1]["layer"]) == "readings.json"
			and bool(rise[1]["won"]) and is_equal_approx(float(rise[1]["value"]), 6.0),
			"readings.json's ceiling_rise 6 over the ceiling reading's 8: %s" % [summary(rise)])
		var note: Array = overlay.field_sources(ceiling).get("note", [])
		check(note.size() >= 2 and bool(note[note.size() - 1]["won"]), "a note set by several layers has one winner, the last: %s" % [summary(note)])
	var sided: String = str(map.server_ids.get("3578932", ""))
	if check_room(map, sided, "mume:3578932"):
		var sources: Dictionary = overlay.field_sources(sided)
		var east: Array = sources.get("boundaries.east", [])
		var west: Array = sources.get("boundaries.west", [])
		check(east.size() == 1 and str(east[0]["layer"]) == "readings_sides.json" and bool(east[0]["won"]) and "only source" in str(east[0]["why"]),
			"boundaries are merged key by key: east from the sides reading: %s" % [summary(east)])
		check(west.size() == 1 and str(west[0]["layer"]) == "layout_hand.json" and bool(west[0]["won"]),
			"and west from layout_hand.json, both kept: %s" % [summary(west)])
		check(not sources.has("boundaries"), "a keyed field is reported per key, not whole")

		# An unsaved edit wins, and says so.
		var edited: Dictionary = overlay.room_entry(sided)
		edited["note"] = "a hand's note, not saved"
		overlay.set_room_entry(sided, edited)
		var note: Array = overlay.field_sources(sided).get("note", [])
		check(note.size() >= 2 and str(note[note.size() - 1]["layer"]) == OverlayProvenance.UNSAVED and bool(note[note.size() - 1]["won"])
			and not bool(note[0]["won"]), "an unsaved edit wins over the files: %s" % [summary(note)])
		one_winner(overlay.field_sources(sided), sided)

		# resolve()'s stages: terrain default < region < derived < room, then its rules; winners are its values.
		var resolved: Dictionary = overlay.resolve(map, sided)
		var stages: Dictionary = OverlayProvenance.resolved_sources(overlay, map, sided)
		one_winner(stages, sided + " resolved")
		var layers: Dictionary = {}
		for field: String in stages:
			var won: Dictionary = winner(stages[field])
			layers[str(won["layer"]).get_slice(" ", 0)] = true
			check(OverlayIO.same(won.get("value"), value_of(resolved, field)), "%s resolved %s: the winner is resolve()'s value" % [sided, field])
		check(layers.has("terrain") or layers.has("region"), "resolve() names a terrain or region stage: %s" % [layers.keys()])
		check(str(winner(stages.get("note", []))["layer"]) == OverlayProvenance.UNSAVED, "the room's own unsaved note wins in resolve() too")
		print("resolved sources of %s (%s): %s" % [sided, map.rooms[sided]["name"], ", ".join(PackedStringArray(stages.keys().slice(0, 12)))])
	end_test(1 if failed else 0)

func check_room(map: MapCatalogue, id: String, key: String) -> bool:
	check(not id.is_empty() and map.rooms.has(id), "room %s is in the map" % key)
	return not id.is_empty() and map.rooms.has(id)

func one_winner(sources: Dictionary, id: String) -> void:
	for field: String in sources:
		var won: int = 0
		for entry: Dictionary in sources[field]:
			won += 1 if bool(entry["won"]) else 0
			check(not str(entry["why"]).is_empty() and entry.has("layer") and entry.has("value"), "%s %s: every source says why" % [id, field])
		check(won == 1, "%s %s: exactly one winner (%d)" % [id, field, won])

func winner(entries: Array) -> Dictionary:
	for entry: Dictionary in entries:
		if bool(entry["won"]):
			return entry
	return {}

## A field's value in an entry, "boundaries.north" read as a keyed field's key.
func value_of(entry: Dictionary, field: String) -> Variant:
	if field.contains(".") and field.get_slice(".", 0) in OverlaySchema.KEYED_FIELDS:
		return (entry.get(field.get_slice(".", 0), {}) as Dictionary).get(field.substr(field.find(".") + 1))
	return entry.get(field)

func summary(entries: Array) -> String:
	var parts: PackedStringArray = []
	for entry: Dictionary in entries:
		parts.append("%s%s" % [entry["layer"], "*" if bool(entry["won"]) else ""])
	return ", ".join(parts)
