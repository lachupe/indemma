extends SceneTree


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
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.argument("map"), HeadlessWorld.layers(""))
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var layout: MapLayout = catalogue.layout
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var only_props: bool = HeadlessWorld.argument("rooms", "all") == "props"
	var limit: int = int(HeadlessWorld.argument("limit", "0"))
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
		BridgeAbutment.build(view, catalogue)
		built += 1
		var nature: Dictionary[String, Mesh] = ModelMeshes.made(NatureKit.MESH_KEY)
		if nature.size() != known_nature or CaveKit._cache.size() != known_cave:
			known_nature = nature.size()
			known_cave = CaveKit._cache.size()
			by_mesh.clear()
			for name: String in nature:
				by_mesh[nature[name].get_instance_id()] = ["piece", name]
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
				var named: Variant = by_mesh.get(drawn.mesh.get_instance_id())
				var stair: String = str(named[1]) if named is Array else "?"
				for kept: Variant in RoomWaysBuilder._meshes:
					if str(kept).begins_with("model|") and RoomWaysBuilder._meshes[kept] == drawn.mesh:
						stair = str(kept).get_slice("|", 1)
				bump(ways, stair, seen)
				continue
			tell(drawn.mesh, 1, by_mesh, pieces, cave, files, seen)
		for child: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
			var batch := child as MultiMeshInstance3D
			if batch.multimesh != null and batch.multimesh.mesh != null:
				tell(batch.multimesh.mesh, batch.multimesh.instance_count, by_mesh, pieces, cave, files, seen)
		for batch: DrawnBatch in view.dressing.batches:
			if batch.mesh != null:
				tell(batch.mesh, batch.count(), by_mesh, pieces, cave, files, seen)
		view.free()
		if built % 2000 == 0:
			print("model_usage: %d rooms built, %d s" % [built, (Time.get_ticks_msec() - began) / 1000])
	print("model_usage: %d rooms built in %d s" % [built, (Time.get_ticks_msec() - began) / 1000])

	var entrances: Dictionary = {}
	var space_models: Dictionary = {}
	var towns: Array[Dictionary] = []
	var portals: Array[Array] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var own: String = str(record.get("model", ""))
		if not own.is_empty() and own != EntranceModels.BUILT:
			if not space_models.has(own):
				space_models[own] = []
			space_models[own].append(str(id))
		if str(record.get("display", "")) != "portal" or not SpaceSchema.front_stair(record).is_empty():
			continue
		var icon: String = str(record.get("icon", ""))
		var members: Array[String] = SpaceRead.members_of(layout, id)
		portals.append([str(id), str(record.get("name", "")), icon, Settlements.region_around(catalogue, overlay, members), members.size()])
		if icon in ["town", "village"]:
			var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
			var areas: Dictionary = {}
			for member: String in members:
				var area: String = catalogue.field(member, "area", "")
				areas[area] = int(areas.get(area, 0)) + 1
			towns.append({"id": str(id), "name": str(record.get("name", "")), "icon": icon, "kind": str(record.get("kind", "")),
				"region": Settlements.region_around(catalogue, overlay, members), "rooms": members.size(), "areas": areas,
				"anchor": SpaceSchema.front_room(record), "size": [size.x, size.y], "model": own,
				"by": str(record.get("by", record.get("origin", "")))})
		var smial: bool = icon in ["house", "hut"] and (Settlements.is_smial(catalogue, overlay, members) or Settlements.is_home(catalogue, overlay, members))
		var piece: String = BuildingFront.entrance_of(catalogue, EntranceModels.way_of(catalogue, record, {}))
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
