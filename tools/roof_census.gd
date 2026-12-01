# ticket: MAPEDIT.33
extends SceneTree

# The roof census (MAPEDIT.33, 2026-10-15): for every room of a place -- an area tag, or an MMapper box -- its sky,
# whether it is a room of a building (MapBuildings.encloses()) and the lid it gets (MapBuildings.key_of()), with the
# reason where it gets none. Headless; writes only --out (JSON, room id -> row).
#
#   ./run.sh --headless --script tools/roof_census.gd -- --map=MAP.xml --out=FILE [--area=NAME] \
#       [--box=X0,Y0,X1,Y1] [--overlay=PATH ...]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = ""
	var area: String = ""
	var box: PackedFloat64Array = []
	out = HeadlessWorld.argument("out", out)
	area = HeadlessWorld.argument("area", area).to_lower()
	for word: String in HeadlessWorld.list("box"):
		box.append(float(word))
	if out.is_empty() or (area.is_empty() and box.size() != 4):
		push_error("roof_census: --out= and --area= or --box=X0,Y0,X1,Y1 are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	var rows: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		var mm: Array = catalogue.rooms[id].get("map_position_enu", [])
		var in_box: bool = box.size() == 4 and mm.size() >= 2 and float(mm[0]) >= box[0] and float(mm[0]) <= box[2] \
			and float(mm[1]) >= box[1] and float(mm[1]) <= box[3]
		if not in_box and (area.is_empty() or str(catalogue.field(id, "area", "")).to_lower() != area):
			continue
		var encloses: bool = MapBuildings.encloses(catalogue, overlay, id)
		var lid: String = buildings.key_of(id)
		var why: String = ""
		if not catalogue.drawn(id):
			why = "not drawn"
		elif not encloses:
			why = "not a building's room"
		elif buildings.lidless(id):
			why = "lidless: drawn smaller than a cell in a group"
		elif RoomFacts.stands_aloft(catalogue, overlay, id):
			why = "aloft"
		elif lid.is_empty() and MapBuildings.open_way(catalogue, id):
			why = "an open way: of a town's streets, or sunk or under rock"
		elif lid.is_empty():
			why = "its group is sunk or under rock, or a stretch of street between two ways"
		var cell: Vector3i = layout.cell_of(id)
		rows[id] = {"name": str(catalogue.rooms[id].get("name", "")), "area": catalogue.field(id, "area", ""),
			"key": SpaceNesting.key_of(layout, id), "terrain": catalogue.field(id, "terrain", ""), "mm": mm,
			"cell": [cell.x, cell.y, cell.z], "frame": str(layout.frame_of(id)), "space": str(layout.space_of(id)),
			"group": str(layout.group_of(id)), "scale": layout.scale_of(id),
			"sky": RoomSky.sky_of(catalogue, overlay, id), "look": RoomSky.look_sky_of(catalogue, overlay, id),
			"encloses": encloses, "stated_building": overlay.resolve(catalogue, id).get("building", null),
			"lid": lid, "why": why, "stable": OverlayKeys.stable_key(catalogue, id), "open_way": MapBuildings.open_way(catalogue, id),
			"lid_rooms": (buildings.building(lid).get("rooms", []) as Array).size() if not lid.is_empty() else 0}
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(rows, "\t", true))
	file.close()
	print("roof_census: %d rooms -> %s" % [rows.size(), out])
	quit(0)
