extends SceneTree

# The local spaces of a whole map, headless, one line each, so that what the rules find can be read
# and diffed before anything is accepted (docs/current/map-layout.md, "Where spaces come from"): each space's
# id, its rule and why it exists, its rooms, how it is drawn and at what scale, and what kind of
# place it is.
#
#   ./run.sh --headless --script tools/find_spaces.gd -- --map=$(tools/store_paths.py map)
#   ./run.sh --headless --script tools/find_spaces.gd -- --map=$(tools/store_paths.py map) --rules
#   ./run.sh --headless --script tools/find_spaces.gd -- --map=$(tools/store_paths.py map) --fresh --census
#
# By default it prints what the explorer lays out: the rules' spaces with the shipped layer and the
# overlay the explorer last used (or --overlay=<path>) laid over them. --rules prints what the rules
# find alone, with no hand's entry over them. --fresh runs the rules even where a cached result
# exists. --census adds what the rules counted on the way. The lines are tab-separated and sorted by
# id:
#
#   id  rule  origin  display[ scale]  icon (kind)  rooms own/claimed  anchor side  parent  name  evidence
#
# Lines starting with "#" say where the result came from and what it cost, what the rules left out,
# and which rules' spaces a hand's own space stands in for or a hand turned down.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GeoTool = preload("res://tools/geo_tool.gd")

func _initialize() -> void:
	var map_path: String = ""
	var overlay_path: String = ""
	var rules_only: bool = false
	var fresh: bool = false
	var with_census: bool = false
	map_path = HeadlessWorld.argument("map", map_path)
	overlay_path = HeadlessWorld.argument("overlay", overlay_path)
	rules_only = rules_only or HeadlessWorld.flag("rules")
	fresh = fresh or HeadlessWorld.flag("fresh")
	with_census = with_census or HeadlessWorld.flag("census")
	if map_path.is_empty() or not FileAccess.file_exists(map_path):
		push_error("find_spaces needs --map=<path to the MMapper XML map>")
		quit(1)
		return
	# Laid out as the game lays it out (LayoutPipeline): --fresh is the rules run without their cache, --rules the
	# rules' spaces with no hand's spaces or positions over them.
	var edited: String = overlay_path if not overlay_path.is_empty() else GeoTool.user_overlay()
	var opts := LayoutPipeline.Options.new()
	opts.edited_path = edited if FileAccess.file_exists(edited) else ""
	opts.check_edits = false
	opts.use_rules_cache = not fresh
	opts.hand_spaces = not rules_only
	# The layers the explorer loads, the edited file the last only once it exists.
	var stack: Array[String] = OverlayIO.stack(edited)
	if not FileAccess.file_exists(edited):
		stack.erase(edited)
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, stack, opts)
	if not result.error.is_empty():
		push_error(result.error)
		quit(1)
		return
	LayoutPipeline.commit(result)
	var map: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var rules: SpaceRules = result.rules
	var loaded_ms: int = int(result.timings.get("parse_ms", 0)) + int(result.timings.get("overlay_ms", 0))
	for line: String in lines(map, rules, rules_only, with_census, loaded_ms, overlay):
		print(line)
	quit(0)

## Everything find_spaces prints, in order.
static func lines(map: MapCatalogue, rules: SpaceRules, rules_only: bool, with_census: bool, loaded_ms: int = 0,
		overlay: MapOverlay = null) -> PackedStringArray:
	var layout: MapLayout = map.layout
	var out: PackedStringArray = []
	out.append("# %d spaces on %s (%s); the map read in %d ms, the rules %s in %.0f ms (a run takes %.0f ms), laid out in %.0f ms" % [
		SpaceNesting.space_ids(layout).size(), map.source_path.get_file(), "the rules alone" if rules_only else "the rules under the overlay",
		loaded_ms, rules.source, rules.elapsed_ms, float((rules.census.get("ms", {}) as Dictionary).get("total", rules.elapsed_ms)),
		float(layout.apply_ms.get("total", 0.0))])
	var counts: Dictionary = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var key: String = "%s %s" % [SpaceNesting.record_rule(record), drawn_as(record)]
		counts[key] = int(counts.get(key, 0)) + 1
	var keys: Array = counts.keys()
	keys.sort()
	for key: Variant in keys:
		out.append("# %-36s %d" % [key, counts[key]])
	if with_census:
		for part: String in ["special", "cut", "mazes", "towers", "buildings", "caves", "ms"]:
			out.append("# census %s: %s" % [part, JSON.stringify(rules.census.get(part, {}))])
		for merge: Variant in rules.census.get("merged", []):
			out.append("# census merged: %s" % JSON.stringify(merge))
		out.append("# census kept entrances: %d" % int(rules.census.get("kept_entrances", 0)))
	for dropped: Dictionary in rules.dropped:
		var called: String = str(dropped.get("name", ""))
		out.append("# left out: %s %s (%s): %s" % [dropped.get("rule", ""), called if not called.is_empty() else "(unnamed)",
			SpaceRules.counted(int(dropped.get("rooms", 0)), "room"), dropped.get("reason", "")])
	var instead: Array = layout.superseded.keys()
	instead.sort()
	for id: Variant in instead:
		out.append("# %s gives way to the hand's %s" % [id, layout.superseded[id]])
	for id: StringName in layout.rejected:
		out.append("# %s turned down by hand" % id)
	for warning: String in layout.warnings:
		out.append("# warning: %s" % warning)
	for id: StringName in SpaceNesting.space_ids(layout):
		out.append(line_of(layout, id, map, overlay))
	return out

## One space as a line. With the map and the overlay, the model of a space entered by a way up or
## down is the one drawn at its anchor's stairwell, which follows that room's way
## (LocalSpaceRoot.stairwell_model()).
static func line_of(layout: MapLayout, id: StringName, map: MapCatalogue = null, overlay: MapOverlay = null) -> String:
	var record: Dictionary = layout.space(id)
	var anchor: String = SpaceEntries.front_room(record)
	var found: Dictionary = record.get("found", {})
	var model: String = LocalSpaceRoot.stairwell_model_of(map, overlay, record) if map != null else str(record["icon"])
	var fields: PackedStringArray = [str(id), SpaceNesting.record_rule(record), str(record["origin"]), drawn_as(record),
		"%s (%s)" % [model, record.get("kind", record["icon"])],
		"rooms %d/%d" % [(record["members"] as Array).size(), (record["claimed"] as Array).size()],
		"%s %s" % [SpaceNesting.key_of(layout, anchor) if not anchor.is_empty() else "-", RectIndex.entry_side(layout, id) if not anchor.is_empty() else "-"],
		"in " + ("the world" if record["parent"] == MapLayout.WORLD else str(record["parent"])),
		str(record["name"]), str(record["evidence"])]
	var flags: PackedStringArray = []
	for flag: Dictionary in found.get("flags", []):
		flags.append("%s: %s" % [flag.get("kind", ""), flag.get("reason", "")])
	if not flags.is_empty():
		fields.append("flags: " + " | ".join(flags))
	return "\t".join(fields)

## How a space is drawn from the frame it is entered from.
static func drawn_as(record: Dictionary) -> String:
	match str(record["display"]):
		"miniature":
			return "miniature %.2f" % float(record["scale"])
		"portal":
			return "portal"
	return "hidden"
