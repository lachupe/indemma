extends SceneTree

# The map report (TODO 1.7, docs/current/testing-and-tools.md, "The map report"): what the laid-out geometry of a map still gets
# wrong, per area and in total -- jumps, storeys a space could not stack, rooms far from all their
# neighbours, places split in pieces, holes and vacated cells, cells claimed twice, stale and dead
# hand positions, and the spaces by how they are drawn and which rule found them -- so that the
# reshaping of the map can be measured and one run diffed against the next. Headless. It loads the
# map and the overlay stack as the game does when it loads (LayoutPipeline), the rules'
# spaces from the same cache (user://cache/spaces/).
#
#   ./run.sh --headless --script tools/map_report.gd -- --map=$(tools/store_paths.py map)
#   ./run.sh --headless --script tools/map_report.gd -- --map=$(tools/store_paths.py map) \
#       --overlay=data/world_overlay.json --area=Shire --json --out=/tmp/shire.json
#
# --overlay=PATH lays a file over the layers that ship with the project (regions, readings,
# spaces), several in the order given, as the game lays the one overlay it edits over them. With
# none it measures the shipped layers alone. data/world_overlay.json is the user's. A path relative
# to the project is read as res://.
# --area=NAME keeps what touches the rooms of that area tag, repeatable; case and a leading "the" do
# not matter ("Shire" is "the Shire"), and "(no area)" names the rooms without one.
# --json writes the report as JSON with its keys sorted; --summary leaves the lists out of the text
# and prints the counts alone; --out=PATH writes the report to a file instead of printing it. Godot
# prints its own first line before anything else, so JSON meant for a program goes through --out.
#
# It exits 0 whatever it counts: the counts are the result. It exits 1 only when it cannot read the
# map or a layer, or is given an argument it does not know. The measures are MapReport's
# (src/runtime/map/map_measures.gd), each defined in docs/current/testing-and-tools.md, "The map report".

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var made: Dictionary = make(OS.get_cmdline_user_args())
	if made.has("error"):
		push_error(str(made["error"]))
		quit(1)
		return
	if str(made["out"]).is_empty():
		printraw(str(made["text"]))
	else:
		print("Map report: %s" % ProjectSettings.globalize_path(str(made["out"])))
	quit(0)

## The report for the command line `arguments`, the words after --: {"report": the measures with
## what they were measured on, "text": what the tool prints or writes, "out": the file it wrote or
## ""}, or {"error": why no report was made}.
static func make(arguments: PackedStringArray) -> Dictionary:
	var map_path: String = ""
	var areas: PackedStringArray = []
	var as_json: bool = false
	var summary: bool = false
	var out: String = ""
	for argument: String in arguments:
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
		elif argument.begins_with("--area="):
			areas.append(argument.trim_prefix("--area="))
		elif argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument == "--json":
			as_json = true
		elif argument == "--summary":
			summary = true
		elif not argument.begins_with("--overlay="):
			return {"error": "map_report does not know %s; see the header of tools/map_report.gd" % argument}
	if map_path.is_empty() or not FileAccess.file_exists(map_path):
		return {"error": "map_report needs --map=<path to the MMapper XML map>%s" % ("" if map_path.is_empty() else "; not found: " + map_path)}
	var overlays: Array[String] = HeadlessWorld.overlays(arguments)
	var layers: Array[String] = HeadlessWorld.stack(overlays)
	for layer: String in layers:
		if not FileAccess.file_exists(layer):
			return {"error": "Overlay not found: " + layer}
	var loaded: Dictionary = load_map(map_path, layers, not overlays.is_empty())
	if loaded.has("error"):
		return loaded
	var catalogue: MapCatalogue = loaded["catalogue"]
	var report: Dictionary = MapMeasures.measure(catalogue, catalogue.layout, loaded["overlay"], areas)
	report.merge({"tool": "tools/map_report.gd", "map": map_path.get_file(), "map_sha256": catalogue.source_hash,
		"map_rooms": catalogue.rooms.size(), "layers": layers, "rules": str((loaded["rules"] as SpaceRules).source),
		"spaces_laid_out": SpaceNesting.space_ids(catalogue.layout).size()})
	var text: String = JSON.stringify(report, "\t", true) + "\n" if as_json else as_text(report, summary)
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		if file == null:
			return {"error": "Cannot write %s" % out}
		file.store_string(text)
		file.close()
	return {"report": report, "text": text, "out": out}

## The map and `layers` laid out as the game lays them out when it loads, by the game's own sequence
## (LayoutPipeline.load() and commit(), MapExplorer.begin_load()'s order): the catalogue, the layers merged
## over it in order, the land, the bridges at their banks, the rules' spaces from their cache with the hand's
## positions, the raised rooms, the water, and the spaces entered by a way up or down seated. The check of the
## hand's changes is left out: the report measures the stale and dead positions itself, and the pipeline's
## notice of them would land in the text the tool prints. Main thread. {"catalogue", "overlay", "rules", "result"},
## or {"error"}. "result" is the pipeline's LayoutResult: it holds the WorldSurface, which the layout's land
## Callable does not keep alive, so the caller keeps the returned dictionary (or "result") as long as it uses the
## catalogue, or MapLayout.has_land() turns false.
static func load_map(map_path: String, layers: Array[String], last_is_edited: bool = true) -> Dictionary:
	# The pipeline takes the last layer as the one being edited when it is told which file that is.
	var result: LayoutPipeline.LayoutResult = HeadlessWorld.load(map_path, layers, HeadlessWorld.LAST if last_is_edited else "")
	if not result.error.is_empty():
		return {"error": result.error}
	return {"catalogue": result.catalogue, "overlay": result.overlay, "rules": result.rules, "result": result}

## load_map() of the same map with other `layers`, on `loaded` (a load_map() result) without reading the map again:
## a sibling of its catalogue, the layers read afresh, laid out by LayoutPipeline.relayout() on its land and caches,
## the same pipeline the editor lays out by (layout_pipeline_smoke holds it to load()). Main thread. The same keys.
static func load_map_again(loaded: Dictionary, layers: Array[String]) -> Dictionary:
	return finish_again(prepare_again(loaded, layers))

## load_map_again()'s part that runs on any thread, several at once: everything but
## the commit. Call LayoutPipeline.warm() on the main thread before the first. {"catalogue", "overlay", "result"} or
## {"error"}.
static func prepare_again(loaded: Dictionary, layers: Array[String]) -> Dictionary:
	var base: MapCatalogue = loaded["catalogue"]
	var catalogue: MapCatalogue = base.sibling()
	var overlay := MapOverlay.new()
	if not OverlayIO.load_files(overlay, layers, catalogue, false):
		return {"error": overlay.error}
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	options.share_from = base.layout
	options.surface = (loaded["result"] as LayoutPipeline.LayoutResult).surface
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, overlay, options)
	if not result.error.is_empty():
		return {"error": result.error}
	return {"catalogue": catalogue, "overlay": overlay, "result": result}

## The main thread's end of prepare_again(): the layout made the catalogue's. load_map()'s keys, or {"error"}.
static func finish_again(prepared: Dictionary) -> Dictionary:
	if prepared.has("error"):
		return prepared
	var result: LayoutPipeline.LayoutResult = prepared["result"]
	LayoutPipeline.commit(result)
	return {"catalogue": prepared["catalogue"], "overlay": prepared["overlay"], "rules": result.rules, "result": result}

# --- The report as text ------------------------------------------------------------------------------

## The report as the tool prints it: what it measured, the totals, a table per area and, unless
## `summary`, every item of every list.
static func as_text(report: Dictionary, summary: bool = false) -> String:
	var lines: PackedStringArray = []
	var totals: Dictionary = report["totals"]
	var areas: Array = report.get("areas", [])
	lines.append("Map report for %s" % report.get("map", "?"))
	lines.append("  %s rooms, sha256 %s" % [report.get("map_rooms", "?"), str(report.get("map_sha256", "")).left(16)])
	lines.append("  layers: %s" % ", ".join(PackedStringArray(report.get("layers", []))))
	lines.append("  areas: %s" % ("all" if areas.is_empty() else ", ".join(PackedStringArray(areas))))
	for name: Variant in report.get("unknown_areas", []):
		lines.append("  no room carries the area %s" % name)
	lines.append("  the rules' spaces from their %s, %s spaces laid out" % [report.get("rules", "?"), report.get("spaces_laid_out", "?")])
	lines.append("")
	lines.append("Totals")
	lines.append_array(total_lines(totals))
	lines.append("")
	lines.append_array(area_table(report["by_area"], bool(report.get("dead_measured", false))))
	if summary:
		return "\n".join(lines) + "\n"
	lines.append("")
	lines.append("Jumps (%d): the two rooms and their cells in their frame, how far apart, the kind, the exits that jump" % (report["jumps"] as Array).size())
	for item: Dictionary in report["jumps"]:
		lines.append("  %s %s %s ~ %s %s %s%s: %d, %s; %s%s%s" % [item["rooms"][0], item["names"][0], cell_text(item["cells"][0]),
			item["rooms"][1], item["names"][1], cell_text(item["cells"][1]), frame_text(str(item["frame"])), int(item["distance"]),
			item["kind"], ", ".join(PackedStringArray(item["exits"])), ", one-way" if item["one_way"] else "",
			", random, special or falling" if item["special"] else ""])
	lines.append("")
	lines.append("Storeys a space could not stack (%d): the space, the rooms kept where MMapper drew them, why" % (report["unstackable"] as Array).size())
	for item: Dictionary in report["unstackable"]:
		lines.append("  %s %s: %s: %s" % [item["space"], item["name"], " ".join(PackedStringArray(item["rooms"])), item["reason"]])
	lines.append("")
	lines.append("Rooms far from all their neighbours (%d): the room, its cell, the rooms it is joined to, the nearest cells away" % (report["far_rooms"] as Array).size())
	for item: Dictionary in report["far_rooms"]:
		lines.append("  %s %s %s%s: joined to %s, the nearest %d away" % [item["room"], item["name"], cell_text(item["cell"]),
			frame_text(str(item["frame"])), " ".join(PackedStringArray(item["joined"])), int(item["nearest"])])
	lines.append("")
	lines.append("Split places (%d): the area and the name, the spaces sharing it, their rooms, the exits between them" % (report["split_places"] as Array).size())
	for item: Dictionary in report["split_places"]:
		lines.append("  %s / %s: %s; %d rooms, %d exits between them%s" % [item["area"], item["name"], " ".join(PackedStringArray(item["spaces"])),
			int(item["rooms"]), int(item["joined"]), ", one nested in another" if item["nested"] else ""])
	lines.append("")
	lines.append("Holes (%d): the level, the cells" % (report["holes"] as Array).size())
	for item: Dictionary in report["holes"]:
		var cells: PackedStringArray = []
		for cell: Variant in item["cells"]:
			cells.append("%d,%d" % [int(cell[0]), int(cell[1])])
		lines.append("  level %d, %d cell%s: %s" % [int(item["level"]), int(item["size"]), "" if int(item["size"]) == 1 else "s", " ".join(cells)])
	lines.append("")
	lines.append("Vacated cells (%d): the cell, the rooms that left it, where they went" % (report["vacated"] as Array).size())
	for item: Dictionary in report["vacated"]:
		lines.append("  %s: %s, %s%s%s%s" % [cell_text(item["cell"]), " ".join(PackedStringArray(item["rooms"])),
			" and ".join(PackedStringArray(item["by"])), (" " + " ".join(PackedStringArray(item["spaces"]))) if not (item["spaces"] as Array).is_empty() else "",
			", in a hole" if item["in_hole"] else "", ", drawn as a building mass" if item["mass"] else ""])
	lines.append("")
	lines.append("Cells claimed twice (%d): the cell of its frame, why, the rooms and the footprints over it" % (report["claimed_twice"] as Array).size())
	for item: Dictionary in report["claimed_twice"]:
		lines.append("  %s%s: %s; rooms %s; footprints %s%s" % [cell_text(item["cell"]), frame_text(str(item["frame"])),
			" and ".join(PackedStringArray(item["reasons"])), " ".join(PackedStringArray(item["rooms"])) if not (item["rooms"] as Array).is_empty() else "none",
			" ".join(PackedStringArray(item["spaces"])) if not (item["spaces"] as Array).is_empty() else "none",
			" (the layout keeps %s)" % item["claimed_by"] if not str(item["claimed_by"]).is_empty() and (item["spaces"] as Array).size() > 1 else ""])
	for warning: Variant in report.get("claimed_twice_warnings", []):
		lines.append("  the layout warned: %s" % warning)
	lines.append("")
	lines.append("Unclaimed town strips (%d): room, side, interval in cells of its frame" % (report.get("unclaimed_strips", []) as Array).size())
	for item: Dictionary in report.get("unclaimed_strips", []):
		lines.append("  %s %s %.3f..%.3f%s, storey %d" % [item["room"], item["side"], item["from"], item["to"],
			frame_text(str(item["frame"])), item["storey"]])
	lines.append("")
	lines.append("Stale positions (%d): the room, why the layout did not apply its position" % (report["stale"] as Array).size())
	for item: Dictionary in report["stale"]:
		lines.append("  %s %s: %s" % [item["room"], item["name"], item["reason"]])
	lines.append("")
	lines.append("Hand positions whose base moved (%d): the room, where the rules or the map put it now; the hand's position still applies" % (
		report.get("base_moved", []) as Array).size())
	for item: Dictionary in report.get("base_moved", []):
		lines.append("  %s %s: %s" % [item["key"], item["name"], item["text"]])
	lines.append("")
	lines.append("Hand spaces not in found.json (%d): entries asking for a rules' space found.json does not hold; run tools/found.gd run" % (
		report.get("unheld", []) as Array).size())
	for id: Variant in report.get("unheld", []):
		lines.append("  %s" % id)
	lines.append("")
	if bool(report.get("dead_measured", false)):
		lines.append("Dead positions (%d): the room, why the position names what no longer exists" % (report["dead"] as Array).size())
		for item: Dictionary in report["dead"]:
			lines.append("  %s %s: %s" % [item["key"], item["name"], item["reason"] if not str(item["reason"]).is_empty() else item["detail"]])
	else:
		lines.append("Dead positions: not measured, this overlay has no MapOverlay.dead_positions()")
	lines.append("")
	lines.append("Instance candidates (%d): miniatures of more than 12 rooms, of more than one space inside, or under the ground with more than 6; sdraw instance makes one an instance" % (
		report.get("instance_candidates", []) as Array).size())
	for item: Dictionary in report.get("instance_candidates", []):
		lines.append("  %s %s: %s" % [item["space"], item["name"], ", ".join(PackedStringArray(item["why"]))])
	lines.append("")
	lines.append("Layout warnings (%d)" % (report.get("warnings", []) as Array).size())
	for warning: Variant in report.get("warnings", []):
		lines.append("  %s" % warning)
	return "\n".join(lines) + "\n"

## The totals as lines of text.
static func total_lines(totals: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	lines.append("  jumps                %d pairs of rooms, %d exits; %d one-way, %d random, special or falling" % [totals["jumps"],
		totals["jump_exits"], totals["jumps_one_way"], totals["jumps_special"]])
	lines.append("  unstackable storeys  %d storeys in %d spaces, %d rooms" % [totals["unstackable_storeys"], totals["unstackable_spaces"],
		totals["unstackable_rooms"]])
	lines.append("  far rooms            %d" % totals["far_rooms"])
	lines.append("  split places         %d names shared by %d spaces" % [totals["split_places"], totals["split_spaces"]])
	lines.append("  holes                %d, %d cells" % [totals["holes"], totals["hole_cells"]])
	lines.append("  vacated cells        %d; %d in holes, %d drawn as building masses" % [totals["vacated"], totals["vacated_in_holes"],
		totals["vacated_masses"]])
	lines.append("  claimed twice        %d cells: %d by two rooms, %d by a room under a footprint, %d by two footprints" % [
		totals["claimed_twice"], totals["claimed_twice_rooms"], totals["claimed_twice_under_footprints"], totals["claimed_twice_footprints"]])
	lines.append("  stale positions      %d" % totals["stale"])
	lines.append("  unclaimed town strips %d" % int(totals.get("unclaimed_strips", 0)))
	lines.append("  base moved           %d hand positions applied over a base that moved since" % int(totals.get("base_moved", 0)))
	lines.append("  hand spaces unheld   %d" % int(totals.get("unheld", 0)))
	lines.append("  dead positions       %s" % (str(totals["dead"]) if int(totals["dead"]) >= 0 else "not measured"))
	lines.append("  layout warnings      %d, %d of them about cells or claims" % [int(totals.get("layout_warnings", 0)), int(totals.get("claimed_twice_warned", 0))])
	var display: Dictionary = totals["spaces_by_display"]
	lines.append("  spaces               %d: %d miniature, %d portal, %d hidden" % [totals["spaces"], int(display.get("miniature", 0)),
		int(display.get("portal", 0)), int(display.get("hidden", 0))])
	lines.append("    by rule            %s" % counted(totals["spaces_by_rule"]))
	lines.append("    by kind            %s" % counted(totals["spaces_by_kind"]))
	lines.append("  instance candidates  %d miniatures the user's rule would make instances (sdraw instance)" % int(totals.get("instance_candidates", 0)))
	return lines

## The counts per area as a table, one line an area.
static func area_table(by_area: Dictionary, dead_measured: bool) -> PackedStringArray:
	var lines: PackedStringArray = []
	lines.append("Per area (what touches two areas counts in both)")
	var columns: Array[Array] = [["rooms", "rooms"], ["jumps", "jumps"], ["storeys", "unstackable_storeys"], ["far", "far_rooms"],
		["split", "split_places"], ["holes", "holes"], ["vacated", "vacated"], ["twice", "claimed_twice"], ["stale", "stale"],
		["strips", "unclaimed_strips"], ["dead", "dead"], ["spaces", "spaces"]]
	var header: String = "  %-26s" % "area"
	for column: Array in columns:
		header += " %7s" % column[0]
	lines.append(header + " %7s %7s %7s" % ["mini", "portal", "hidden"])
	var names: Array = by_area.keys()
	names.sort()
	for name: Variant in names:
		var counts: Dictionary = by_area[name]
		var line: String = "  %-26s" % str(name)
		for column: Array in columns:
			line += " %7s" % ("-" if column[1] == "dead" and not dead_measured else str(counts[column[1]]))
		var display: Dictionary = counts["spaces_by_display"]
		lines.append(line + " %7d %7d %7d" % [int(display.get("miniature", 0)), int(display.get("portal", 0)), int(display.get("hidden", 0))])
	return lines

static func counted(counts: Dictionary) -> String:
	var keys: Array = counts.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for key: Variant in keys:
		parts.append("%s %d" % [key, counts[key]])
	return ", ".join(parts) if not parts.is_empty() else "none"

static func cell_text(cell: Array) -> String:
	return "(%d,%d,%d)" % [int(cell[0]), int(cell[1]), int(cell[2])]

static func frame_text(frame: String) -> String:
	return "" if frame.is_empty() else " in " + frame
