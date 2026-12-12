# ticket: FEAT.91
extends SceneTree

# A census of the openings in barriers (FEAT.91 package 18): every side a way leaves by of a room the land holds and the borders dress
# (EdgeRules.border_place_of()), its barrier (EdgeRules.accent_at(), a growth side as "growth") and the opening the rule gives it
# (BarrierOpening.opening_at()), counted by barrier and opening; and every hidden door of the open country (HIDDEN from either room,
# MapPresentation.door_look() of growth, rock, a log or the ground), counted once an edge by its look and its cover
# (EdgeRules.cover_of(): loose rocks, a curtain, or none: a leaf of its own), with the names of the rest. Headless, writes nothing.
# A drop's lip is not read from the land here (the rule gives a lip and rocks the same cleft).
#
#   ./run.sh --headless --script tools/openings_census.gd -- --map=/path/to/adra.xml [--names=N]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var most_names: int = 25
	most_names = int(HeadlessWorld.argument("names", str(most_names)))
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var table: Dictionary = {}
	var openings: Dictionary = {}
	var sides: int = 0
	var hidden: Dictionary = {}
	var hidden_names: Dictionary = {}
	var named: Array[String] = []
	var kinds: Dictionary = {}
	var examples: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		if not catalogue.drawn(id):
			continue
		var terrain: String = PlaceFloor.terrain_of(catalogue, id)
		var outdoor: bool = not MapPresentation.is_indoor(catalogue, overlay, id) or not PlaceFloor.natural_terrain(catalogue, id).is_empty()
		var place: String = EdgeRules.border_place_of(terrain)
		var dressed: bool = outdoor and not place.is_empty() and layout.ground.land_holds(id)
		var open: Array = TerrainPlacing.open_sides_of(catalogue, id, DiscoveryPolicy.of(catalogue))
		for side: int in range(4):
			# the hidden doors of the open country, once an edge
			var entry: Dictionary = MapPresentation.door_entry(catalogue, id, side)
			if not entry.is_empty() and "HIDDEN" in entry.get("flags_both", []):
				var across: String = MapPresentation.outdoor_edge(catalogue, overlay, id, side)
				var look: String = EdgeWays.look_on(catalogue, overlay, id, side)
				if not across.is_empty() and look in ["growth", "rock", "log", "ground"] and id.naturalnocasecmp_to(across) < 0:
					var name: String = DoorLook.door_called(catalogue, overlay, id, side, entry)
					var cover: String = EdgeRules.cover_of(look, name)
					var bucket: String = "%s/%s" % [look, cover if not cover.is_empty() else "leaf"]
					hidden[bucket] = int(hidden.get(bucket, 0)) + 1
					if cover.is_empty():
						var lowered: String = name.to_lower() if not name.is_empty() else "(no name)"
						hidden_names[look + ":" + lowered] = int(hidden_names.get(look + ":" + lowered, 0)) + 1
					if id in ["15279", "15257", "111364", "111367"] or across in ["15279", "15257", "111364", "111367"]:
						named.append("%s %s -> %s: %s \"%s\" -> %s" % [id, MapPresentation.SIDES[side], across, look, name, bucket])
			if not dressed or side >= open.size() or not bool(open[side]):
				continue
			# only a side that stands a barrier (RoomSides.build_side(): a natural side, rock or hedge; "none" is open floor shared)
			var kind: String = str(MapPresentation.boundary(catalogue, overlay, id, side)["kind"])
			if not kind in ["rock", "hedge"]:
				kinds[kind] = int(kinds.get(kind, 0)) + 1
				continue
			var beside: Array = layout.beside(id, side)
			var accent: String = EdgeRules.accent_at(catalogue, overlay, id, side, kind, place, false, edge_key(layout, id, side), beside)
			if accent == "hedge" and (terrain == "BRUSH" or str(MapPresentation.side_style(catalogue, overlay, id, side, beside, kind).get("kind", "")) in EdgeRules.GROWTH_STYLES):
				accent = "growth"
			var opening: String = BorderFacts.opening(catalogue, overlay, id, side, accent, EdgeWays.owner_for(catalogue, overlay).door_class_of(id, side))
			sides += 1
			var row: String = accent if not accent.is_empty() else "(none)"
			if not table.has(row):
				table[row] = {}
			var name_of: String = opening if not opening.is_empty() else "(none)"
			table[row][name_of] = int(table[row].get(name_of, 0)) + 1
			openings[name_of] = int(openings.get(name_of, 0)) + 1
			if not examples.has(name_of):
				examples[name_of] = []
			if (examples[name_of] as Array).size() < 14:
				(examples[name_of] as Array).append("%s %s %s %s" % [id, MapPresentation.SIDES[side], terrain, str(catalogue.rooms[id].get("name", ""))])
	print("openings: %d exit sides through a barrier, of dressed rooms the land holds (each room's side; a shared edge twice)" % sides)
	print("  by opening: %s" % openings)
	print("  exit sides standing no barrier, by their boundary kind: %s" % kinds)
	var rows: Array = table.keys()
	rows.sort()
	for row: Variant in rows:
		print("  %-8s %s" % [row, table[row]])
	print("  examples: %s" % examples)
	print("hidden natural doors (an edge once): %s" % hidden)
	var names: Array = hidden_names.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(hidden_names[a]) > int(hidden_names[b]))
	var shown: PackedStringArray = []
	for i: int in range(mini(most_names, names.size())):
		shown.append("%s %d" % [names[i], hidden_names[names[i]]])
	print("  with a leaf of their own, by name: %s" % ", ".join(shown))
	for line: String in named:
		print("  " + line)
	quit(0)

## MapRoomView.edge_key() from the map: the edge of the room's cell on `side`.
static func edge_key(layout: MapLayout, id: String, side: int) -> String:
	var cell: Vector3i = layout.cell_of(id)
	match side:
		0:
			return "v:%d:%d:%d" % [cell.x, cell.y, cell.z]
		2:
			return "v:%d:%d:%d" % [cell.x + 1, cell.y, cell.z]
		1:
			return "h:%d:%d:%d" % [cell.x, cell.y + 1, cell.z]
	return "h:%d:%d:%d" % [cell.x, cell.y, cell.z]
