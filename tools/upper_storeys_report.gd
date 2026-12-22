extends SceneTree

# Every room on an upper storey that stands over its town, by town, and whether the window draws the town with it
# (TODO FIX.71): Atop the City Wall (1710) in the Grey Havens, up from Rampart Road (1611), stood alone on bare land,
# since the window drew one storey at a time. Headless, read only, the map and the shipped layers alone:
#
#   ./run.sh --headless --no-header --script tools/upper_storeys_report.gd -- --map=$(tools/store_paths.py map) [--rooms]
#
# A room stands over its town where a street of the storey under it -- CITY or ROAD, under the open sky, not a
# miniature's room -- lies within OVER_CELLS of it, and it is not itself under rock (a cave's level is no wall walk).
# The rule is written out here rather than read from Storeys.over_town(), so that the tool runs on a checkout from
# before FIX.71 as well and counts the same rooms there: "before" and "after" are the same list, asked of two windows.
#
# Whether the town is drawn with it is asked of the window itself: the rooms MapWindow.window_rooms() holds with the
# body there (at the reach it uses, reach_for(), as refresh() asks, the rooms not drawn filtered out the same way)
# and whether any of the streets under it is among them. A room of the world is listed apart: the world's ground floor
# is drawn under a storey of it by the distant map (MapHorizon.show_ground_below()), not by the window, and FIX.71
# leaves the world as it is.
#
# --rooms lists every room, `with` or `WITHOUT` its town, with the streets under it.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const OVER_CELLS: float = 2.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	var rooms_listed: bool = false
	map_path = HeadlessWorld.argument("map", map_path)
	rooms_listed = rooms_listed or HeadlessWorld.flag("rooms")
	if map_path.is_empty():
		printerr("usage: --map=<MMapper export>")
		quit(2)
		return
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, OverlayMerge.stack(MapOverlay.SPACES), options)
	if not result.error.is_empty():
		printerr(result.error)
		quit(2)
		return
	LayoutPipeline.commit(result)
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = result.layout
	var window := MapWindow.new()
	window.catalogue = catalogue
	window.overlay = overlay
	# By town: [rooms, drawn with the town], and the room lines.
	var towns: Dictionary = {}
	var lines: Dictionary = {}
	var ids: Array = catalogue.room_table.ids()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		if layout.realised(id) or layout.deathtrap(id) or not catalogue.drawn(id):
			continue
		if SkyRule.on(catalogue, overlay).sky(id) == SkyRule.UNDERGROUND:
			continue
		var under: Array[String] = streets_under(catalogue, overlay, layout, id)
		if under.is_empty():
			continue
		var frame: StringName = layout.frame_of(id)
		var town: String = "the world" if frame == MapLayout.WORLD else "%s (%s)" % [str(layout.space(frame).get("name", "")), frame]
		var held: Dictionary[String, bool] = {}
		for room: String in window.window_rooms(id, window.reach_for(id) * Grid.SIZE):
			if catalogue.drawn(room) and StoreyRead.drawn_with(layout, room, id):
				held[room] = true
		var with_town: bool = false
		for street: String in under:
			with_town = with_town or held.has(street)
		if not towns.has(town):
			towns[town] = [0, 0]
			lines[town] = []
		towns[town][0] += 1
		towns[town][1] += 1 if with_town else 0
		(lines[town] as Array).append("    %-7s %s z=%d %s, over %s" % ["with" if with_town else "WITHOUT", id, layout.storey_of(id),
			layout.room_name(id), ", ".join(under.slice(0, 4))])
	window.free()
	var names: Array = towns.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int(towns[a][0]) > int(towns[b][0]) or (int(towns[a][0]) == int(towns[b][0]) and str(a) < str(b)))
	var total: int = 0
	var drawn: int = 0
	var world: Array = [0, 0]
	print("Upper-storey rooms over a town, and how many the window draws with the town under them:")
	for town: Variant in names:
		var count: Array = towns[town]
		print("  %-58s %3d rooms, %3d with the town, %3d without" % [town, count[0], count[1], int(count[0]) - int(count[1])])
		if rooms_listed:
			for line: Variant in lines[town]:
				print(line)
		if str(town) == "the world":
			world = count
		else:
			total += int(count[0])
			drawn += int(count[1])
	print("TOTAL in towns of their own (instances): %d rooms, %d drawn with their town, %d without" % [total, drawn, total - drawn])
	print("TOTAL in the world (the distant map draws the ground floor under a storey over it): %d rooms, %d drawn with the town by the window" % [world[0], world[1]])
	quit(0)

## The streets of the storey under a room within OVER_CELLS of it: CITY or ROAD, under the open sky, not a miniature's.
static func streets_under(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	for other: String in RectIndex.near_point(layout, layout.centre_of(id), OVER_CELLS, layout.frame_of(id), layout.storey_of(id) - 1):
		if not layout.realised(other) and Storeys.street(catalogue, layout, other) \
				and SkyRule.on(catalogue, overlay).sky(other) == SkyRule.OPEN:
			found.append(other)
	return found
