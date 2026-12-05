extends SceneTree


const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

func _initialize() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("arrow_census: --map= and --out= are needed")
		quit(2)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, BakeLoad.argument("story") != "off", false)
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var census: Dictionary = make(laid.catalogue, laid.overlay, map_path)
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("arrow_census: cannot write " + out)
		quit(1)
		return
	file.store_string(JSON.stringify(census))
	file.close()
	print("arrow_census: %d rooms, %d arrows, %d spaces -> %s" % [census["rooms"].size(), census["arrows"], census["spaces"].size(), out])
	quit(0)

static func make(catalogue: MapCatalogue, overlay: MapOverlay, map_path: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var lines: Node = ExitLines.new()
	lines.use_map(catalogue, overlay)
	MazeRule.of(catalogue).adopt(overlay)
	var rooms: Dictionary = {}
	var arrows: int = 0
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		var drawn: Dictionary = {}
		for way: Dictionary in lines.jumps_of(id):
			drawn["%s|%s" % [way["direction"], way["to"]]] = true
		var frame: StringName = layout.frame_of(id)
		var ways: Array = []
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			if not ExitLines.OPPOSITE.has(direction):
				continue
			var flags: Array = (exits[direction] as Dictionary).get("flags", [])
			for to: String in (exits[direction] as Dictionary).get("outgoing", []):
				if to == id or not catalogue.rooms.has(to):
					continue
				var how: String = "touch"
				if drawn.has("%s|%s" % [direction, to]):
					how = "arrow"
					arrows += 1
				elif layout.frame_of(to) != frame:
					var side: int = Grid.SIDES.find(direction)
					var walked: bool = side >= 0 and RectIndex.adjacent(layout, id, to, side)
					how = "walked" if walked else "crossing"
				elif "RANDOM" in flags or "SPECIAL" in flags:
					how = "odd"
				elif ExitLines.jump(layout, id, direction, to):
					if MazeRule.of(catalogue).is_maze(id) or MazeRule.of(catalogue).is_maze(to):
						how = "maze"
					elif ExitLines.inside_place(layout, id, to):
						how = "inside"
					else:
						how = "path"
				ways.append([direction, to, how, flags])
		var cell: Vector3i = layout.cell_of(id)
		rooms[id] = {"name": str(catalogue.rooms[id].get("name", "")), "key": SpaceNesting.key_of(layout, id),
			"area": catalogue.field(id, "area", ""), "terrain": catalogue.field(id, "terrain", ""),
			"mm": catalogue.rooms[id].get("map_position_enu", []), "cell": [cell.x, cell.y, cell.z],
			"frame": str(frame), "space": str(layout.space_of(id)), "maze": MazeRule.of(catalogue).is_maze(id), "ways": ways,
			"at": _v(RectIndex.room_transform(layout, id, frame).origin), "rect": [layout.rect_of(id).position.x, layout.rect_of(id).position.y, layout.rect_of(id).size.x, layout.rect_of(id).size.y],
			"scale": layout.scale_of(id), "realised": layout.realised(id), "sis": layout.storey_in_space(id), "lift": layout.ground.band_lift(id),
			"elev": layout.ground.raise_of(id), "erec": str(layout.elevation_record(id).get("evidence", ""))}
	var spaces: Dictionary = {}
	for space_id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(space_id)
		spaces[str(space_id)] = {"display": str(record.get("display", "")), "family": str(record.get("family", "")), "parent": str(record.get("parent", "")),
			"rule": str(record.get("rule", "")), "origin": str(record.get("origin", "")), "name": str(record.get("name", "")), "drawn_frame": str(layout.drawn_frame(space_id)), "miniature": layout.miniature_space(space_id), "placed": record.get("placed", {}), "anchor": SpaceEntries.front_room(record), "at": _v(RectIndex.frame_in(layout, space_id, MapLayout.WORLD).origin)}
	var claims: Array = []
	var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	for cell: Variant in claimed:
		var at: Vector3i = cell
		claims.append([at.x, at.y, at.z, str(claimed[cell])])
	lines.free()
	return {"map": map_path.get_file(), "rooms": rooms, "spaces": spaces, "claims": claims, "arrows": arrows}


static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
