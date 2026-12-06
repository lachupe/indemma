extends SceneTree

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	var out: String = HeadlessWorld.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("layout_reference_dump: --map= and --out= are needed")
		quit(2)
		return
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var named: Array[String] = HeadlessWorld.overlays(arguments)
	if named.is_empty() and not "--shipped" in arguments:
		named = [OverlaySchema.GAME_OVERLAY]
	var layers: Array[String] = HeadlessWorld.stack(named)
	var loaded: Dictionary = MapReportTool.load_map(map_path, layers)
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var spaces: Dictionary = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var members: Array = (record.get("members", []) as Array).map(func(room: Variant) -> String: return str(room))
		members.sort()
		spaces[str(id)] = {
			"kind": layout.family_of(id), "parent": str(record.get("parent", "")), "display": str(record.get("display", "")),
			"open": bool(record.get("open", false)), "drawn_frame": str(layout.drawn_frame(id)), "members": members,
			"footprint": plain(record.get("front_fit", {})), "footprint_by": str(record.get("footprint_by", "")),
			"fit": plain(record.get("fit", 0)), "fit_answer": plain(layout.fit_answers.get(id, {})),
			"scale": plain(record.get("scale", 1.0)), "box": plain(record.get("box", {})),
			"front_level": plain(record.get("front_level", 0)), "ways_meet": plain(record.get("ways_meet", null)),
			"front": plain(layout.front_way(id)), "transform": plain(record.get("transform", Transform3D.IDENTITY)),
			"world": plain(layout.chain_of(id)),
		}
	var rooms: Dictionary = {}
	var cache: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var space: StringName = layout.space_of(id)
		var record: Dictionary = layout.space(space)
		var display: String = "world" if space == MapLayout.WORLD else str(record.get("display", ""))
		if layout.in_open_space(id):
			display = "open"
		var placed: Transform3D = RectIndex.room_transform(layout, id, MapLayout.WORLD)
		var rect: Rect2 = layout.rect_of(id)
		var ways: Dictionary = {}
		var spots: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
		for direction: Variant in spots:
			var anchor: Dictionary = spots[direction]
			ways[str(direction)] = {"kind": str(anchor.get("kind", "")), "at": plain(anchor.get("at", [])),
				"facing": plain(anchor.get("facing", 0.0)), "placed_by": str(anchor.get("placed_by", ""))}
		rooms[id] = {
			"key": SpaceNesting.key_of(layout, id), "name": str(catalogue.rooms[id].get("name", "")),
			"area": str(catalogue.field(id, "area", "")), "region": overlay.region_of(catalogue, id),
			"frame": str(layout.frame_of(id)), "space": str(space), "display": display, "kind": layout.family_of(space),
			"centre": plain(layout.centre_of(id)), "rect": plain(rect), "storey": layout.storey_of(id),
			"cell": plain(layout.cell_of(id)), "size": plain(layout.dims_of(id)), "scale": layout.scale_of(id),
			"floor": layout.ground.room_floor(id), "world": plain(placed.origin), "realised": layout.realised(id),
			"mm": plain(catalogue.rooms[id]["map_position_enu"]), "ways": ways,
		}
	var counts: Dictionary = {}
	for id: String in rooms:
		var display: String = rooms[id]["display"]
		counts[display] = int(counts.get(display, 0)) + 1
	var dump: Dictionary = {"format": 1, "map": map_path.get_file(), "layers": layers, "counts": counts,
		"rooms": rooms, "spaces": spaces, "warnings": plain(layout.warnings)}
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(dump, "", true))
	file.close()
	print("layout_reference_dump: %d rooms, %d spaces, %s -> %s" % [rooms.size(), spaces.size(), JSON.stringify(counts, "", true), out])
	quit(0)

func plain(value: Variant) -> Variant:
	if value is Dictionary:
		var copy: Dictionary = {}
		for key: Variant in value:
			copy[str(key)] = plain(value[key])
		return copy
	if value is Array or value is PackedStringArray or value is PackedFloat32Array or value is PackedInt32Array:
		return Array(value).map(func(item: Variant) -> Variant: return plain(item))
	if value is Vector2 or value is Vector2i:
		return [value.x, value.y]
	if value is Vector3 or value is Vector3i:
		return [value.x, value.y, value.z]
	if value is Rect2:
		return [value.position.x, value.position.y, value.size.x, value.size.y]
	if value is Transform3D:
		var t: Transform3D = value
		return {"origin": [t.origin.x, t.origin.y, t.origin.z], "scale": [t.basis.get_scale().x, t.basis.get_scale().y, t.basis.get_scale().z],
			"yaw": rad_to_deg(t.basis.get_euler().y)}
	if value is StringName:
		return str(value)
	if value is String or value is bool or value is int or value is float or value == null:
		return value
	return str(value)
