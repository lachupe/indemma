# ticket: FEAT.141
extends SceneTree

# Through-ways census (FEAT.141 package 3): every side of every room that a way crosses -- the room's own exit by the side or a
# way back from a room across it -- with what MapPresentation.boundary() builds there today and the facts the rule reads.
# One TSV line a side. Read-only; nothing is written but --out.
#
#   ./run.sh --headless --script tools/through_ways_census.gd -- --map=$(tools/store_paths.py map) --out=<file.tsv>
#
# Two runs (before and after a change to the side's owner) diffed by room and side give the rooms whose look changes.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _init() -> void:
	var map_path: String = ""
	var out: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	out = HeadlessWorld.argument("out", out)
	if map_path.is_empty() or out.is_empty():
		push_error("through_ways_census.gd needs --map=<MMapper XML> --out=<file.tsv>")
		quit(1)
		return
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, HeadlessWorld.stack([]), options)
	if not result.error.is_empty():
		push_error(result.error)
		quit(1)
		return
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = catalogue.layout
	var lines: PackedStringArray = ["room\tside\tname\tterrain\tspace\town_exit\tflags\ttargets\tacross\ttarget_across\tback\tkind\topening\tdoor\tmouth\tnamed\tedge_of_space\tportal\trealised\tstray"]
	for id: String in catalogue.rooms:
		if not catalogue.drawn(id):
			continue
		var exits: Dictionary = catalogue.exits_of(id)
		for side: int in range(4):
			var direction: String = MapPresentation.SIDES[side]
			var entry: Dictionary = exits.get(direction, {})
			var own: bool = MapPresentation.visible_exit(entry)
			var across: Array = layout.beside(id, side)
			var targets: Array = entry.get("outgoing", []) if own else []
			var target_across: bool = false
			var back: bool = false
			for neighbour: Variant in across:
				if str(neighbour) in targets:
					target_across = true
				var reverse: Dictionary = catalogue.exits_of(str(neighbour)).get(MapPresentation.SIDES[(side + 2) % 4], {})
				if MapPresentation.visible_exit(reverse) and id in reverse.get("outgoing", []):
					back = true
			if not own and not back:
				continue
			var b: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, null, true, result.layout)
			lines.append("\t".join(PackedStringArray([id, direction, str((catalogue.rooms[id] as Dictionary).get("name", "")),
				str(catalogue.field(id, "terrain", "")), str(layout.space_of(id)), str(own), ",".join(PackedStringArray(entry.get("flags", []))),
				",".join(PackedStringArray(targets.map(func(t: Variant) -> String: return str(t)))),
				",".join(PackedStringArray(across.map(func(t: Variant) -> String: return str(t)))), str(target_across), str(back),
				str(b.get("kind", "")), str(bool(b.get("opening", false))), str(bool(b.get("door", false))), str(bool(b.get("mouth", false))),
				str(bool(b.get("named", false))), str(MapPresentation.edge_of_space(catalogue, id, side, layout)),
				str(not SpaceNesting.inner_footprint(layout, id, side).is_empty() or not SpaceNesting.outer_portal(layout, id, side).is_empty()
					or not layout.side_door(id, side).is_empty() or not str(layout.door_only(id, side)).is_empty()),
				str(layout.realised(id)), str(MapPresentation.stray_way(catalogue, overlay, id, side, across, layout))])))
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("through_ways_census: %d sides -> %s" % [lines.size() - 1, out])
	quit(0)
