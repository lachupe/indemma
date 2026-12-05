# tier: map
extends "res://tests/test_support.gd"

# GroundDiff.changed_level0() (src/shared/ground/ground_diff.gd, docs/current/world-streaming.md, "Level 0 residency"): the rooms of the
# world's level 0 whose ground may differ between two layouts and overlays of one map.
#
#   ./run.sh --headless --script tests/ground_diff_smoke.gd [-- --map=/path/to/arda.xml] [--rounds=6] [--seed=5]
#
# For each change, every room of level 0 in either layout is drawn afresh as the ground draws it (drawn()): on level 0
# or not, its rectangle, its tile's colour, kind, roads and secret road (MapHorizon.room_ground()), and where each of its
# roads leaves its sides (RoomFacts.side_facts(), MapTerrain.road_leaves(), as WorldTerrain.offsets_of()). Every room
# whose drawing differs is among the ids, or the ids ask for the whole level; where the spaces' footprints or tiles on
# level 0 differ, the ids say so (SPACES) or ask for the whole level. The ids are counted against the rooms that did
# differ, to see they stay near them.
#
# Without --map: a made-up map of a road through fields, a house, a deathtrap and a secret door on the road; the
# changes one at a time -- a room moved, one resized, one moved off level 0 and back, a road room's `road_style`, a
# room's `ground_color` and region, a region's colour (the whole level), a layer added (the whole level), nothing.
# With --map: the map laid out by LayoutPipeline, then rounds of random changes to a copy of the overlay (rooms moved
# a cell or two, resized, coloured, their road style changed, an anchor of a space moved), each laid out again
# (relayout(), commit()) and compared with the layout before.

const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

var failed: bool = false
var map: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void:
	call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

func run() -> void:
	synthetic()
	if not argument("map", "").is_empty():
		with_map()
	print("Ground diff smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- The drawing each room of level 0 is given, afresh ------------------------------------------------------------

## Every room of level 0 of `layout` with `with_overlay`, drawn as the ground draws it: by id, a line. The catalogue's
## layout is `layout` while it is drawn (side_facts() reads it), and put back after.
static func drawn(catalogue: MapCatalogue, layout: MapLayout, with_overlay: MapOverlay) -> Dictionary:
	var saved: MapLayout = catalogue.layout
	catalogue.layout = layout
	var lines: Dictionary = {}
	for id: String in catalogue.rooms:
		if not GroundDiff.level0(layout, catalogue, id):
			continue
		var ground: Array = GroundModel.room_ground(catalogue, with_overlay.data, id)
		var widths: Color = ground[2]
		var leaves: PackedStringArray = []
		if widths != Color(0, 0, 0, 0) and RoomFacts.unit_room(layout, id):
			var facts: Array[Dictionary] = RoomFacts.side_facts(catalogue, id)
			for side: int in range(4):
				if widths[side] > 0.0:
					leaves.append("%.4f" % float(MapTerrain.road_leaves(catalogue, id, side, facts[side])["offset"]))
		lines[id] = "%s|%s|%d|%s|%s|%s|%s" % [layout.rect_of(id), (ground[0] as Color).to_html(), int(ground[1]), widths,
			ground[3], layout.scale_of(id), ",".join(leaves)]
	catalogue.layout = saved
	return lines

## The spaces' footprints on level 0 as the tiles and the land's holes draw them: one line per space.
static func footprints(layout: MapLayout) -> String:
	var lines: PackedStringArray = []
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	var cells: Dictionary = {}
	for cell: Vector3i in claims:
		if cell.z == 0:
			var space: String = str(claims[cell])
			if not cells.has(space):
				cells[space] = []
			(cells[space] as Array).append(cell)
	for space: StringName in RectIndex.spaces_in(layout, MapLayout.WORLD):
		var record: Dictionary = layout.space(space)
		lines.append("%s|%s|%s|%s|%s|%s|%s" % [space, SpaceEntries.front_room(record), record.get("footprint_centre"),
			record.get("front_fit", {}), record.get("terrain"), record.get("land"), record.get("cells")])
	for space: String in cells:
		lines.append("claims %s %s %s" % [space, cells[space], GroundEdges.footprint_rect(layout, StringName(space))])
	lines.sort()
	return "\n".join(lines)

## Compares the rooms drawn before and after with the ids: every room drawn otherwise is among them, and the spaces
## too. Returns [rooms that differ, ids named].
func compare(what: String, catalogue: MapCatalogue, old_layout: MapLayout, new_layout: MapLayout, old_overlay: MapOverlay,
		new_overlay: MapOverlay, expect_whole: bool = false) -> Array:
	var started: int = Time.get_ticks_usec()
	var ids: PackedStringArray = GroundDiff.changed_level0(old_layout, new_layout, old_overlay, new_overlay, catalogue)
	var spent: float = (Time.get_ticks_usec() - started) / 1000.0
	var whole: bool = GroundDiff.whole(ids)
	check(whole == expect_whole, "%s: the whole level asked for: %s, expected %s" % [what, whole, expect_whole])
	var before: Dictionary = drawn(catalogue, old_layout, old_overlay)
	var after: Dictionary = drawn(catalogue, new_layout, new_overlay)
	var named: Dictionary = {}
	for id: String in GroundDiff.rooms(ids):
		named[id] = true
	var differ: PackedStringArray = []
	var missed: PackedStringArray = []
	var keys: Dictionary = before.duplicate()
	keys.merge(after)
	for id: Variant in keys:
		if before.get(id, "") != after.get(id, ""):
			differ.append(str(id))
			if not whole and not named.has(str(id)):
				missed.append("%s (%s -> %s)" % [id, before.get(id, "off level 0"), after.get(id, "off level 0")])
	check(missed.is_empty(), "%s: every room drawn otherwise is named: %d missed, %s" % [what, missed.size(),
		", ".join(missed.slice(0, 6))])
	var spaces_differ: bool = footprints(old_layout) != footprints(new_layout)
	check(not spaces_differ or whole or GroundDiff.spaces_changed(ids), "%s: the footprints changed and the ids say so" % what)
	print("Ground diff: %s: %d rooms drawn otherwise, %d named%s%s, in %.1f ms" % [what, differ.size(),
		GroundDiff.rooms(ids).size(), " (the whole level)" if whole else "", ", the spaces too" if GroundDiff.spaces_changed(ids)
		else "", spent])
	return [differ.size(), GroundDiff.rooms(ids).size()]

# --- A made-up map -----------------------------------------------------------------------------------------------

func add_room(id: String, cell: Vector3i, terrain: String, room_name: String, flags: Array = []) -> void:
	var fields: Dictionary = {"terrain": [terrain]}
	if not flags.is_empty():
		fields["loadflag"] = flags
	map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": fields, "exits": {}})

func link(id: String, direction: String, target: String, flags: Array = ["EXIT"], door_flags: Array = []) -> void:
	map.rooms[id]["exits"][direction] = {"flags": flags, "door_flags": door_flags, "door_name": "", "outgoing": [target]}

func both(a: String, direction: String, b: String, flags: Array = ["EXIT"], door_flags: Array = []) -> void:
	link(a, direction, b, flags, door_flags)
	link(b, MapPresentation.opposite(direction), a, flags, door_flags)

## A road east through fields (1-6), fields north and south of it, a house north of the road's west end (40, 41), a
## deathtrap (90), and a secret door on the road into a field (6 to 20).
func make_map() -> void:
	map = MapCatalogue.new()
	for x: int in range(6):
		add_room(str(1 + x), Vector3i(x, 0, 0), "ROAD", "The Road")
		if x > 0:
			both(str(x), "east", str(1 + x), ["EXIT", "ROAD"])
	for x: int in range(6):
		add_room(str(10 + x), Vector3i(x, -1, 0), "FIELD", "A Field")
		both(str(1 + x), "south", str(10 + x))
		if x > 0:
			both(str(9 + x), "east", str(10 + x))
	add_room("20", Vector3i(6, 0, 0), "FIELD", "Behind the Hedge")
	both("6", "east", "20", ["EXIT", "ROAD", "DOOR"], ["HIDDEN"])
	add_room("30", Vector3i(0, 1, 0), "FIELD", "A Garden")
	both("1", "north", "30")
	add_room("40", Vector3i(0, 2, 0), "INDOORS", "Front Room")
	add_room("41", Vector3i(1, 2, 0), "INDOORS", "Back Room")
	both("30", "north", "40")
	both("40", "east", "41")
	add_room("90", Vector3i(3, 1, 0), "FIELD", "A Pit", ["DEATHTRAP"])
	both("4", "north", "90")

## A layout of the made-up map for `with_overlay`, as the explorer's worker lays one out (no land).
func lay_out(with_overlay: MapOverlay) -> MapLayout:
	var layout := MapLayout.new(map)
	layout.share_caches(map.layout)
	LayoutSpaces.apply_spaces(layout, with_overlay.spaces(), SpaceRulesLoad.derive(map, with_overlay, false), with_overlay.room_positions())
	return layout

## A copy of `from` with `change` applied to its data.
static func changed(from: MapOverlay, change: Callable) -> MapOverlay:
	var copy: MapOverlay = from.snapshot()
	change.call(copy.data)
	copy.forget_resolved()
	return copy

static func room_entry(data: Dictionary, id: String) -> Dictionary:
	if not (data["rooms"] as Dictionary).has(id):
		data["rooms"][id] = {}
	return data["rooms"][id]

func synthetic() -> void:
	make_map()
	var user_file: String = "user://ground-diff-%d.json" % OS.get_process_id()
	AtomicFile.write_text(user_file, JSON.stringify({"schema": 3, "world": "mume", "rooms": {}}))
	overlay = MapOverlay.new()
	check(OverlayIO.load_files(overlay, [MapOverlay.REGIONS, user_file], map), overlay.error)
	map.layout = lay_out(overlay)
	var base: MapLayout = map.layout
	check(GroundDiff.level0(base, map, "3") and not GroundDiff.level0(base, map, "90"), "level 0 holds the road, not the deathtrap")
	# Nothing changed: nothing named.
	var same: Array = compare("nothing changed", map, base, lay_out(overlay), overlay, overlay)
	check(same[1] == 0, "nothing changed names nothing: %d" % same[1])
	# A road room that gains a space entered from it, or a model across its side, takes its neighbours' roads off the middle
	# of its sides (RectIndex.crossing_shift()) with no room moved: it and the rooms beside it are named.
	for table: String in ["fronts_from", "side_doors"]:
		var entered: MapLayout = lay_out(overlay)
		if table == "fronts_from":
			entered.frames.fronts_from["3"] = [&"made_up"]
		else:
			entered.doors.side_doors["3"] = {}
		var named: PackedStringArray = GroundDiff.changed_level0(base, entered, overlay, overlay, map)
		check(named.has("3") and named.has("2") and named.has("4") and named.has("12"),
			"a room that gains an entry in %s names it and the rooms beside it: %s" % [table, named])
	var steps: Array = [
		["a field moved a cell east", func(data: Dictionary) -> void: room_entry(data, "13")["position"] = {"at": [3.0, -2.0, 0.0]}],
		["a road room made narrower", func(data: Dictionary) -> void: room_entry(data, "3")["size"] = {"cells": [1.0, 0.5]}],
		["a field moved half a cell", func(data: Dictionary) -> void: room_entry(data, "12")["position"] = {"at": [2.0, -1.5, 0.0]}],
		["a field moved a storey up", func(data: Dictionary) -> void: room_entry(data, "15")["position"] = {"at": [5.0, -1.0, 1.0]}],
		["a road room's road style", func(data: Dictionary) -> void: room_entry(data, "4")["road_style"] = "paved"],
		["a field's colour", func(data: Dictionary) -> void: room_entry(data, "11")["ground_color"] = "a0a040"],
		["a room's region", func(data: Dictionary) -> void: room_entry(data, "14")["region"] = "lorien"],
	]
	var current: MapOverlay = overlay
	var layout: MapLayout = base
	for step: Array in steps:
		var next: MapOverlay = changed(current, step[1])
		var next_layout: MapLayout = lay_out(next)
		var counts: Array = compare(str(step[0]), map, layout, next_layout, current, next)
		check(counts[0] > 0, "%s changes a room's drawing: %d" % [step[0], counts[0]])
		current = next
		layout = next_layout
	# And back: every change undone at once.
	var back: Array = compare("everything undone", map, layout, lay_out(overlay), current, overlay)
	check(back[0] > 0, "undoing changes rooms")
	# A region's colour, and a layer added: the whole level.
	var region: MapOverlay = changed(overlay, func(data: Dictionary) -> void:
		var regions: Dictionary = data["regions"]
		var key: String = str(regions.keys()[0]) if not regions.is_empty() else "shire"
		if not regions.has(key):
			regions[key] = {}
		regions[key]["ground_color"] = "102030")
	compare("a region's colour", map, base, base, overlay, region, true)
	var layered: MapOverlay = overlay.snapshot()
	layered.sources.append("user://another-layer.json") # not written: a name only
	compare("a layer added", map, base, base, overlay, layered, true)
	# The same overlay object twice: the layouts alone.
	var moved: MapOverlay = changed(overlay, func(data: Dictionary) -> void: room_entry(data, "2")["position"] = {"at": [1.0, 1.0, 0.0]})
	var ids: PackedStringArray = GroundDiff.changed_level0(base, lay_out(moved), overlay, overlay, map)
	check(ids.has("2") and ids.has("1") and ids.has("3"), "a road room moved names it and the rooms beside it before and after: %s" % [ids])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(user_file))

# --- The map -------------------------------------------------------------------------------------------------------

func with_map() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		failed = true
		return
	var opts := LayoutPipeline.Options.new()
	opts.check_edits = false
	var started: int = Time.get_ticks_msec()
	var loaded: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), opts)
	check(loaded.error.is_empty(), "the map is laid out: %s" % loaded.error)
	if not loaded.error.is_empty():
		return
	LayoutPipeline.commit(loaded)
	var catalogue: MapCatalogue = loaded.catalogue
	var current: MapOverlay = loaded.overlay
	print("Ground diff: the map laid out in %d ms" % (Time.get_ticks_msec() - started))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(argument("seed", "5"))
	var rounds: int = int(argument("rounds", "6"))
	# The rooms edited: of the world on level 0, in no space; and the anchors of the spaces standing there.
	var plain: Array[String] = []
	var anchors: Array[String] = []
	var layout: MapLayout = catalogue.layout
	for id: String in catalogue.rooms:
		if GroundDiff.level0(layout, catalogue, id) and layout.space_of(id) == MapLayout.WORLD and not layout.realised(id):
			plain.append(id)
			if not SpaceNesting.fronts_from(layout, id).is_empty():
				anchors.append(id)
	var sizes: Array[int] = [1, 10, 100, 1, 10, 100]
	for round: int in range(rounds):
		var count: int = sizes[round % sizes.size()]
		var picked: Array[String] = []
		var change: Callable = func(data: Dictionary) -> void:
			for k: int in range(count):
				var id: String = plain[rng.randi_range(0, plain.size() - 1)]
				if k == 0 and round % 2 == 1 and not anchors.is_empty():
					id = anchors[rng.randi_range(0, anchors.size() - 1)]
				picked.append(id)
				var entry: Dictionary = room_entry(data, id)
				var rect: Rect2 = catalogue.layout.rect_of(id)
				var roll: float = rng.randf()
				if roll < 0.45:
					var at: Vector2 = rect.get_center() + Vector2(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
					entry["position"] = {"at": [at.x, at.y, 0.0]}
				elif roll < 0.65:
					entry["size"] = {"cells": [[1.0, 1.5, 2.0][rng.randi_range(0, 2)], [0.5, 1.0, 1.5][rng.randi_range(0, 2)]]}
				elif roll < 0.8:
					entry["ground_color"] = "%02x%02x%02x" % [rng.randi_range(0, 255), rng.randi_range(0, 255), rng.randi_range(0, 255)]
				elif roll < 0.9:
					entry["road_style"] = ["trail", "dirt", "gravel", "paved"][rng.randi_range(0, 3)]
				else:
					var at: Vector2 = rect.get_center()
					entry["position"] = {"at": [at.x, at.y, 1.0]}
		var next: MapOverlay = changed(current, change)
		var old_layout: MapLayout = catalogue.layout
		var relaid: int = Time.get_ticks_msec()
		var opts_again := LayoutPipeline.Options.new()
		opts_again.check_edits = false
		var result: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, next, opts_again)
		LayoutPipeline.commit(result)
		print("Ground diff: round %d, %d rooms changed (%s...), laid out again in %d ms" % [round + 1, count,
			", ".join(PackedStringArray(picked.slice(0, 4))), Time.get_ticks_msec() - relaid])
		compare("round %d, %d rooms changed" % [round + 1, count], catalogue, old_layout, catalogue.layout, current, next)
		current = next
