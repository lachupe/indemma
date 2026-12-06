extends SceneTree

# Which installed models the map actually draws, counted, not guessed (the user, 2026-10-08: "all the new props
# imported, new kits, the hanging props, new mobs - are they all assigned and in use?").
#
#   ./run.sh --headless --script tools/model_usage.gd -- --map=$(tools/store_paths.py map) --out=/tmp/usage.json \
#       [--rooms=all|props] [--from=N] [--limit=M]
#   tools/model_usage_merge.py /tmp/usage-*.json > /tmp/usage.json     (a whole map in parts of 8,000 rooms: about
#       40 ms a room, and run.sh stops a run after 900 s)
#
# One pass over the map under the shipped layers. Every drawn room is built alone, as MapWindow.make_room() builds it
# (tools/room_fingerprint.gd: build_map_room(), RoomMaterials.dress(), MapProps.build(), BridgeAbutment), and every
# mesh under it is told by which kit handed it out:
#
#   - a prop or scenery piece by NatureKit's own table of loaded meshes (piece name -> Mesh), so an `any` model picked
#     by the room's hash, an appearance's swap and an `indoor` look are counted as drawn, not as written;
#   - a wall, doorway, corner, pillar or way-kit piece by CaveKit's table ("<family or kit>/<piece>");
#   - a stair model by its node (StairModel), named from the way the room's plan chose;
#   - anything else with a file by its resource path.
#
# Then the portals: the entrance model EntranceModels chooses for each (as tests/portal_icons_smoke.gd asks it), and a
# space's own `model`.
#
# The output: {"rooms": N, "pieces": {name: {"rooms": n, "count": n}}, "cave": {key: {...}}, "ways": {...},
# "files": {...}, "wall_kits": {kit: rooms wearing it}, "entrances": {piece: [space ids]}, "space_models": {...}}.
# --rooms=props builds only the rooms that hold an item (faster; the walls' and ways' counts are then partial).

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func bump(table: Dictionary, name: String, seen: Dictionary, by: int = 1) -> void:
	if not table.has(name):
		table[name] = {"rooms": 0, "count": 0}
	table[name]["count"] += by
	if not seen.has(name):
		seen[name] = true
		table[name]["rooms"] += 1

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.argument("map"), HeadlessWorld.layers(""), false)
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var layout: MapLayout = catalogue.layout
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	var only_props: bool = HeadlessWorld.argument("rooms", "all") == "props"
	var limit: int = int(HeadlessWorld.argument("limit", "0"))
	# --from=N --limit=M: the rooms N to N+M of the list, so a whole map goes in parts under run.sh's time limit
	# (tools/model_usage_merge.py adds the parts up).
	var skip_first: int = int(HeadlessWorld.argument("from", "0"))
	var eligible: int = 0
	var pieces: Dictionary = {}
	var cave: Dictionary = {}
	var ways: Dictionary = {}
	var files: Dictionary = {}
	var wall_kits: Dictionary = {}
	var kinds: Dictionary = {}
	var by_mesh: Dictionary = {}
	var known_nature: int = -1
	var known_cave: int = -1
	var built: int = 0
	var began: int = Time.get_ticks_msec()
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	for key: Variant in ids:
		var id: String = str(key)
		if not catalogue.drawn(id):
			continue
		if only_props and overlay.room_items(catalogue, id).is_empty():
			continue
		eligible += 1
		if eligible <= skip_first:
			continue
		if limit > 0 and built >= limit:
			break
		var view := MapRoomView.new()
		view.miniature = layout.realised(id)
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		BridgeAbutment.build(view, catalogue, overlay)
		built += 1
		if NatureKit._cache.size() != known_nature or CaveKit._cache.size() != known_cave:
			known_nature = NatureKit._cache.size()
			known_cave = CaveKit._cache.size()
			by_mesh.clear()
			for name: String in NatureKit._cache:
				by_mesh[NatureKit._cache[name].get_instance_id()] = ["piece", name]
			for name: String in CaveKit._cache:
				if CaveKit._cache[name] != null:
					by_mesh[CaveKit._cache[name].get_instance_id()] = ["cave", name]
		var seen: Dictionary = {}
		if not view.wall_kit.is_empty():
			wall_kits[view.wall_kit] = int(wall_kits.get(view.wall_kit, 0)) + 1
		for kit: String in view.side_kits:
			if not kit.is_empty():
				bump(cave, "side:" + kit, seen)
		if view.has_node("Props"):
			var kinds_seen: Dictionary = {}
			for record: Dictionary in view.get_node("Props").get_meta("records", []):
				bump(kinds, str(record["kind"]), kinds_seen)
		for child: Node in view.find_children("*", "MeshInstance3D", true, false):
			var drawn := child as MeshInstance3D
			if drawn.mesh == null:
				continue
			if str(drawn.name).begins_with("StairModel"):
				# A flight is the piece's own mesh; a spiral a turned copy RoomWaysBuilder keeps ("model|<piece>|<up>").
				var named: Variant = by_mesh.get(drawn.mesh.get_instance_id())
				var stair: String = str(named[1]) if named is Array else "?"
				var kept_meshes: Dictionary = RoomWaysBuilder.meshes_memo().items()
				for kept: Variant in kept_meshes:
					if str(kept).begins_with("model|") and kept_meshes[kept] == drawn.mesh:
						stair = str(kept).get_slice("|", 1)
				bump(ways, stair, seen)
				continue
			tell(drawn.mesh, 1, by_mesh, pieces, cave, files, seen)
		for child: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
			var batch := child as MultiMeshInstance3D
			if batch.multimesh != null and batch.multimesh.mesh != null:
				tell(batch.multimesh.mesh, batch.multimesh.instance_count, by_mesh, pieces, cave, files, seen)
		view.free()
		if built % 2000 == 0:
			print("model_usage: %d rooms built, %d s" % [built, (Time.get_ticks_msec() - began) / 1000])
	print("model_usage: %d rooms built in %d s" % [built, (Time.get_ticks_msec() - began) / 1000])

	# The portals: the entrance model of each, as tests/portal_icons_smoke.gd asks.
	var entrances: Dictionary = {}
	var space_models: Dictionary = {}
	var towns: Array[Dictionary] = []
	var portals: Array[Array] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var own: String = str(record.get("model", ""))
		if not own.is_empty() and own != EntranceModels.BUILT:
			if not space_models.has(own):
				space_models[own] = []
			space_models[own].append(str(id))
		if str(record.get("display", "")) != "portal" or not SpaceEntries.front_stair(record).is_empty():
			continue
		var icon: String = str(record.get("icon", ""))
		var members: Array[String] = SpaceNesting.members_of(layout, id)
		portals.append([str(id), str(record.get("name", "")), icon, Settlements.region_around(catalogue, overlay, members), members.size()])
		# A town or a village seen from outside (TownModel.walled(), village()): which, where, how large, whose.
		if icon in ["town", "village"]:
			var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
			var areas: Dictionary = {}
			for member: String in members:
				var area: String = catalogue.field(member, "area", "")
				areas[area] = int(areas.get(area, 0)) + 1
			towns.append({"id": str(id), "name": str(record.get("name", "")), "icon": icon, "kind": str(record.get("kind", "")),
				"region": Settlements.region_around(catalogue, overlay, members), "rooms": members.size(), "areas": areas,
				"anchor": SpaceEntries.front_room(record), "size": [size.x, size.y], "model": own,
				"by": str(record.get("by", record.get("origin", "")))})
		var smial: bool = icon in ["house", "hut"] and (Settlements.is_smial(catalogue, overlay, members) or Settlements.is_home(catalogue, overlay, members))
		var piece: String = BuildingFront.entrance_of(EntranceModels.way_of(catalogue, record, {}))   # the bake's pick (mouth_seats.json)
		if piece.is_empty():
			continue
		if not entrances.has(piece):
			entrances[piece] = []
		entrances[piece].append("%s \"%s\"" % [id, record.get("name", "")])
	var out: String = HeadlessWorld.argument("out")
	var result: Dictionary = {"rooms": built, "pieces": pieces, "cave": cave, "ways": ways, "files": files,
		"wall_kits": wall_kits, "kinds": kinds, "entrances": entrances, "space_models": space_models, "towns": towns, "portals": portals}
	if out.is_empty():
		print(JSON.stringify(result, "\t", true))
	else:
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(result, "\t", true))
		file.close()
		print("model_usage: wrote %s" % out)
	quit(0)

func tell(mesh: Mesh, count: int, by_mesh: Dictionary, pieces: Dictionary, cave: Dictionary, files: Dictionary, seen: Dictionary) -> void:
	var named: Variant = by_mesh.get(mesh.get_instance_id())
	if named is Array:
		bump(pieces if named[0] == "piece" else cave, ("" if named[0] == "piece" else "cave:") + str(named[1]), seen, count)
	elif not mesh.resource_path.is_empty() and not mesh.resource_path.contains("::") or mesh.resource_path.begins_with("res://assets"):
		bump(files, mesh.resource_path.get_slice("::", 0), seen, count)
