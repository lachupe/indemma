extends SceneTree

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const WaterReaches = preload("res://src/runtime/world/water_reaches.gd")

const SCHEMA: int = 2
const ROOMS_DIR: String = "res://src/runtime/rooms"
const PLACED_DATA: Array[String] = ["res://data/props/rules.json", "res://data/props/registry.json"]
const SIDE_NAMES: Array[String] = MapPresentation.SIDES

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.layers())
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var ids: Array[String] = []
	var named: PackedStringArray = HeadlessWorld.values("room")
	if named.is_empty():
		var every: Array = catalogue.room_table.ids()
		every.sort()
		for id: Variant in every:
			ids.append(str(id))
	else:
		ids.assign(named)
	var shard: PackedStringArray = HeadlessWorld.argument("shard", "0/1").split("/")
	var part: int = int(shard[0])
	var parts: int = maxi(int(shard[1]) if shard.size() > 1 else 1, 1)
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var rooms: Dictionary = {}
	var room_ids: Dictionary = {}
	var began: int = Time.get_ticks_msec()
	for index: int in range(ids.size()):
		if index % parts != part:
			continue
		var id: String = ids[index]
		if not catalogue.drawn(id) or not overlay.room_items(catalogue, id, false).size():
			continue
		var key: String = OverlayKeys.stable_key(catalogue, id)
		if rooms.has(key):
			continue
		var view := MapRoomView.new()
		view.miniature = catalogue.layout.realised(id)
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		if not named.is_empty():
			print_log_water(view, catalogue)
		var rows: Array[Dictionary] = rows_of(view, overlay.room_items(catalogue, id, false))
		if not rows.is_empty():
			rooms[key] = rows
			room_ids[key] = id
		view.free()
	var table: Dictionary = {"schema": SCHEMA, "made": {"code": code_hash()}, "room_ids": room_ids, "rooms": rooms}
	var out: String = HeadlessWorld.argument("out", default_out())
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % out)
		quit(1)
		return
	file.store_buffer(JSON.stringify(table, "", true).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	print("props_placed_dump: %d rooms in %d ms -> %s" % [rooms.size(), Time.get_ticks_msec() - began, out])
	quit(0)

static func print_log_water(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var group: Node = view.get_node_or_null("Props")
	if group == null:
		return
	var layout: MapLayout = catalogue.layout
	var surface := layout.ground.land.surface
	if surface == null or layout.frame_of(view.id) != MapLayout.WORLD:
		print("log_water: room %s has no world water sheet" % view.id)
		return
	var joined: PackedInt32Array = WaterSheet.groups(surface.water_levels.size() - 1, surface.water_steps)
	var parted: Dictionary = WaterSheet.apart(surface.water_steps)
	var placed: Transform3D = RectIndex.room_transform(layout, view.id)
	for child: Node in group.get_children():
		var holder := child as Node3D
		if holder == null or str(holder.get_meta("kind", "")) != "log":
			continue
		var reach: float = float(holder.get_meta("footprint", 0.5))
		var depths: PackedStringArray = []
		for rim: Vector2 in PropSlots.FLOAT_RIM:
			var world: Vector3 = placed * (holder.position + Vector3(rim.x, 0.0, rim.y) * reach)
			depths.append("%.2f" % WaterReaches.drawn_depth(layout.ground, world.x, world.z, joined, parted))
		print("log_water: room %s %s at (%.2f, %.2f) surfaced=%s painted_wet=%s drawn depth centre,rim (0 or less dry): %s" % [view.id,
			holder.get_meta("name", "log"), holder.position.x, holder.position.z, view.surfaced,
			PropLand.on_water(view, catalogue, {"position": holder.position}), ", ".join(depths)])

static func default_out() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../storage/props-placed/props_placed.json.gz").simplify_path()

static func code_hash() -> String:
	var names: PackedStringArray = []
	for file: String in DirAccess.get_files_at(ROOMS_DIR):
		if file.ends_with(".gd"):
			names.append(ROOMS_DIR.path_join(file))
	names.sort()
	names.append_array(PLACED_DATA)
	var text: String = ""
	for path: String in names:
		text += "%s %s\n" % [path, FileAccess.get_sha256(path)]
	return text.sha256_text()

static func rows_of(view: MapRoomView, items: Array[Dictionary]) -> Array[Dictionary]:
	var fates: Dictionary = view.get_meta(PropFates.META, {})
	var asked_map: Dictionary = view.get_meta(PropFates.ASKED, {})
	var moved: Dictionary = view.get_meta(PropFates.MOVED, {})
	var group: Node = view.get_node_or_null("Props")
	var laid: Dictionary = {}
	if group != null:
		for holder: Node in group.get_children():
			var base: String = str(holder.get_meta("item", "")).split("~")[0]
			if not base.is_empty():
				(laid.get_or_add(base, []) as Array).append(holder)
	var rows: Array[Dictionary] = []
	for item: Dictionary in items:
		if str(item["origin"]) == "seeded":
			continue
		var id: String = str(item["id"])
		var holders: Array = laid.get(id, [])
		var asked: int = maxi(int(asked_map.get(id, item.get("n", 1))), 1)
		var top: float = 0.0
		var foot: Vector2 = Vector2.ZERO
		var scale: float = 0.0
		for holder: Node3D in holders:
			var extent: AABB = holder.get_meta("extent", AABB())
			var size: float = holder.scale.x
			if extent.end.y * size >= top:
				top = extent.end.y * size
				scale = size
			foot = Vector2(maxf(foot.x, extent.size.x * size), maxf(foot.y, extent.size.z * size))
		var why: String = ""
		if holders.size() < asked or holders.is_empty():
			why = str(item.get("capped", ""))
			if why.is_empty():
				why = str(fates.get(id, ""))
			for copy: int in range(1, asked):
				if why.is_empty():
					why = str(fates.get("%s~%d" % [id, copy], ""))
			if why.is_empty() and holders.is_empty():
				why = "not laid, and build() gave no reason"
			elif why.is_empty():
				why = "fewer than asked: no free place for the others"
		var fate: String = "drawn" if holders.size() >= asked else ("dropped" if holders.is_empty() else "partial")
		rows.append({"id": id, "kind": PropNames.kind_of(str(item["prop"])), "row": str(item.get("evidence", "")), "asked": asked,
			"placed": holders.size(), "fate": fate, "top_m": snappedf(top, 0.01), "foot_m": [snappedf(foot.x, 0.01), snappedf(foot.y, 0.01)],
			"scale": snappedf(scale, 0.001), "slot": slot_of(holders, view), "why_not": why, "moved": moved_of(moved, id),
			"prop": str(item.get("prop", "")), "authored": bool(item.get("authored", false)), "drawn": drawn_of(holders)})
	return rows

static func moved_of(moved: Dictionary, id: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in moved:
		if key.get_slice("~", 0) == id:
			out.append(str(moved[key]))
	return out

static func slot_of(holders: Array, view: MapRoomView) -> String:
	if holders.is_empty():
		return "none"
	if holders.size() > 1:
		return "scatter"
	var at: Vector3 = (holders[0] as Node3D).position
	at.y = 0.0
	if at.length() < 1.0 or view.normals.size() < 4:
		return "centre"
	var near: Array[float] = []
	for side: int in range(4):
		near.append(at.normalized().dot(view.normals[side]))
	var best: int = near.find(near.max())
	var second: float = -2.0
	for side: int in range(4):
		if side != best:
			second = maxf(second, near[side])
	return "corner" if second > 0.6 * near[best] else SIDE_NAMES[best]

static func drawn_of(holders: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for holder: Node3D in holders:
		var extent: AABB = holder.get_meta("extent", AABB())
		var size: float = holder.scale.x
		var at: Vector3 = holder.position
		out.append({"pieces": pieces_of(holder), "at": [snappedf(at.x, 0.01), snappedf(-at.z, 0.01)], "up": snappedf(at.y, 0.01),
			"bearing": snappedf(Compass.bearing_of(holder.rotation.y), 0.1), "height": snappedf(extent.size.y * size, 0.01),
			"hung": bool(holder.get_meta("hung", false)), "wall": wall_of(at)})
	return out

static func wall_of(at: Vector3) -> Dictionary:
	var half: float = Grid.SIZE * 0.5
	var north: float = -at.z
	var reach: Dictionary = {"north": north, "south": -north, "east": at.x, "west": -at.x}
	var side: String = "north"
	for name: String in reach:
		if float(reach[name]) > float(reach[side]):
			side = name
	var along: float = (at.x + half) / Grid.SIZE if side in ["north", "south"] else (half - north) / Grid.SIZE
	return {"side": side, "along": snappedf(clampf(along, 0.0, 1.0), 0.001), "off": snappedf(half - float(reach[side]), 0.01)}

static func pieces_of(holder: Node) -> Array[String]:
	var names: Dictionary = {}
	var nature: Dictionary[String, Mesh] = ModelMeshes.made(NatureKit.MESH_KEY)
	for name: String in nature:
		names[nature[name].get_instance_id()] = name
	var out: Array[String] = []
	for node: Node in holder.find_children("*", "", true, false):
		if node is RoomObjectView:
			out.append("built:%s" % str(node.get_meta("shape", holder.get_meta("kind", ""))))
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh != null and names.has((node as MeshInstance3D).mesh.get_instance_id()):
			var key: String = names[(node as MeshInstance3D).mesh.get_instance_id()]
			if not key in out:
				out.append(key)
	return out
