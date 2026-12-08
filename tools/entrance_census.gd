# ticket: FEAT.76
extends SceneTree

# The entrance census's reader (FEAT.76, the user, 2026-10-23: a list of the instance entrances and how they are formed,
# before the map-edit backlog): for every way into every space of the map as the layout lays it out with the shipped
# layers, its Portal (MapLayout.portals_of(): key, look, by, icon, model, at, size, facing, storey, inside, cell,
# evidence) beside the space's family, display, kind, rule and origin and why it is drawn so (display_by, icon_by,
# footprint_by), the room outside and the room inside (id, key, name, terrain, area, description), the exit the way takes
# (direction, door name, exit and door flags) and the exit back, and the piece the bake picked (mouth_seats.json `entrance`) for a
# way drawn as a model. tools/entrance_census.py reads the dump: clue words of both rooms, flags where the look and the
# words disagree, a review list, and a spec of hand lines from the user's marks. Headless; writes only --out.
#
#   ./run.sh --headless --script tools/entrance_census.gd -- --map=$(tools/store_paths.py map) --out=FILE [--overlay=PATH ...]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

## The fields of a space record the census keeps, as they are.
const SPACE_FIELDS: Array[String] = ["name", "family", "display", "display_by", "icon", "icon_by", "kind", "rule", "origin",
	"model", "stairwell_model", "outside", "footprint_by", "way", "dark", "parent", "evidence"]

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var out: String = ""
	out = HeadlessWorld.argument("out", out)
	if map_path.is_empty() or out.is_empty():
		push_error("entrance_census: --map= and --out= are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var census: Dictionary = make(loaded["catalogue"], loaded["overlay"], map_path)
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(census, " "))
	file.close()
	print("entrance_census: %d spaces, %d ways in -> %s" % [census["spaces"], (census["portals"] as Array).size(), out])
	quit(0)

## The census of a loaded map: {"map", "spaces", "portals": [one entry a Portal, by space then the front first]}.
static func make(catalogue: MapCatalogue, _overlay: MapOverlay, map_path: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var portals: Array = []
	var ids: Array[StringName] = SpaceRead.space_ids(layout)
	for id: StringName in ids:
		var record: Dictionary = layout.space(id)
		var space: Dictionary = {"id": str(id), "members": (record.get("members", []) as Array).size(),
			"drawn_frame": str(layout.drawn_frame(id))}
		for field: String in SPACE_FIELDS:
			if record.has(field):
				space[field] = _plain(record[field])
		if not record.has("evidence") and record.get("hand") is Dictionary:
			space["evidence"] = str((record["hand"] as Dictionary).get("evidence", ""))
		for portal: Dictionary in layout.portals_of(id):
			var outside: String = str(portal["room"])
			var inside: String = str(portal["to"])
			var direction: String = str(portal["dir"])
			var entry: Dictionary = {"space": space, "key": str(portal["key"]), "front": bool(portal["front"]),
				"look": str(portal["look"]), "by": str(portal.get("by", "")), "icon": str(portal.get("icon", "")),
				"model": str(portal.get("model", "")), "at": _plain(portal["at"]), "size": _plain(portal["size"]),
				"facing": float(portal["facing"]), "storey": int(portal["storey"]), "inside": bool(portal.get("inside", false)),
				"cell": _plain(portal.get("cell")), "evidence": str(portal.get("evidence", "")), "dir": direction,
				"outside": room_of(catalogue, layout, outside), "into": room_of(catalogue, layout, inside),
				"exit": exit_of(catalogue, outside, direction), "back": exit_of(catalogue, inside, str(ExitLines.OPPOSITE.get(direction, "")))}
			for said: String in ["sized", "sized_front", "sink", "footprint"]:
				if portal.has(said):
					entry[said] = _plain(portal[said])
			if str(portal["look"]) == "model":
				# The piece the window would stand there (PortalIcon.build()): a side door's icon and model over the space's.
				var drawn: Dictionary = record.duplicate()
				drawn["id"] = id
				if not bool(portal["front"]):
					drawn["icon"] = portal.get("icon", "")
					drawn.erase("model")
					if not str(portal.get("model", "")).is_empty():
						drawn["model"] = portal["model"]
				entry["piece"] = BuildingFront.entrance_of(catalogue, {"room": outside, "dir": direction})   # the bake's pick (mouth_seats.json)
			portals.append(entry)
	return {"map": map_path.get_file(), "spaces": ids.size(), "portals": portals}

## A room as the census tells it: id, overlay key, name, terrain, area, MMapper's cell and its description.
static func room_of(catalogue: MapCatalogue, layout: MapLayout, id: String) -> Dictionary:
	if not catalogue.rooms.has(id):
		return {"id": id}
	return {"id": id, "key": SpaceRead.key_of(layout, id), "name": str(catalogue.rooms[id].get("name", "")),
		"terrain": catalogue.field(id, "terrain", ""), "area": catalogue.field(id, "area", ""),
		"mm": _plain(catalogue.rooms[id].get("map_position_enu", [])), "description": catalogue.field(id, "description", "")}

## The exit of `id` in `direction`: its door name, exit flags and door flags; {} where the room has none.
static func exit_of(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	if not catalogue.rooms.has(id):
		return {}
	var exit: Variant = (catalogue.rooms[id]["exits"] as Dictionary).get(direction)
	if not exit is Dictionary:
		return {}
	return {"door": str((exit as Dictionary).get("door_name", "")), "flags": _plain((exit as Dictionary).get("flags", [])),
		"door_flags": _plain((exit as Dictionary).get("door_flags", [])), "to": _plain((exit as Dictionary).get("outgoing", []))}

## A value as JSON holds it: vectors as lists, names as strings.
static func _plain(value: Variant) -> Variant:
	if value is Vector2:
		return [snappedf((value as Vector2).x, 0.01), snappedf((value as Vector2).y, 0.01)]
	if value is Vector2i:
		return [(value as Vector2i).x, (value as Vector2i).y]
	if value is Vector3:
		return [snappedf((value as Vector3).x, 0.01), snappedf((value as Vector3).y, 0.01), snappedf((value as Vector3).z, 0.01)]
	if value is Vector3i:
		return [(value as Vector3i).x, (value as Vector3i).y, (value as Vector3i).z]
	if value is StringName:
		return str(value)
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return _plain(item))
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in value:
			out[str(key)] = _plain((value as Dictionary)[key])
		return out
	return value
