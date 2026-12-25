# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

const OFF: float = 0.5

var app: Node

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map given")
		end_test(0)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:8604"
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for frame: int in range(30):
		await process_frame
	check_all(app.catalogue)
	end_test(0)

func check_all(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var holder := Node3D.new()
	app.window.add_child(holder)
	var asked: Dictionary = {}
	var counts: Dictionary = {"models": 0, "off": 0, "model_is_opening": 0}
	var apart: Array[String] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "portal":
			continue
		for way: Dictionary in layout.portals_of(id):
			if not bool(way["front"]) and str(way["look"]) != "model":
				continue
			if bool(way["front"]) and (str(record.get("outside", "")) == "none" or not SpaceSchema.front_stair(record).is_empty()):
				continue
			var made := LocalSpaceRoot.new()
			holder.add_child(made)
			if bool(way["front"]):
				made.configure(catalogue, app.overlay, id, app.window.buildings, Vector3i.ZERO, layout.frame_of(str(way["room"])))
			else:
				made.configure_portal(catalogue, app.overlay, way, app.window.buildings, Vector3i.ZERO, layout.frame_of(str(way["room"])))
			measure(catalogue, made, asked, counts, apart)
			made.queue_free()
	print("way models: %s" % [counts])
	diag(catalogue, holder)
	check(int(counts["models"]) > 100, "The ways' models were read: %s" % [counts])
	check(apart.is_empty(), "%d openings drawn by a model are walked past, the first: %s" % [apart.size(), apart.slice(0, 40)])

func measure(catalogue: MapCatalogue, made: LocalSpaceRoot, asked: Dictionary, counts: Dictionary, apart: Array[String]) -> void:
	var icon: PortalIcon = made.icon
	if icon == null or icon.pieces.is_empty():
		return
	var layout: MapLayout = catalogue.layout
	var way: Dictionary = EntranceModels.way_of(catalogue, made.record, icon.way_in())
	var room: String = str(way.get("room", ""))
	var side: int = MapLayout.HORIZONTAL.find(str(way.get("dir", "")))
	if side < 0 or not catalogue.room_table.has(room) or asked.has("%s|%d" % [room, side]):
		return
	asked["%s|%d" % [room, side]] = true
	counts["models"] += 1
	var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)
	var box: AABB = ModelFooting.bounds(icon)
	var mouth := Vector3(box.get_center().x, 0.0, box.position.z)
	if icon.has_meta("mouth_front"):
		mouth = Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))
	var model: Vector3 = in_room.affine_inverse() * (made.transform * icon.transform * mouth)
	var door: Vector3 = RectIndex.door_local(layout, room, side)
	var window: Vector3 = SidePieces.opened_door(catalogue, room, side)
	var roots: Dictionary = app.window.local_spaces.space_roots
	var held: Dictionary = roots.duplicate()
	roots.clear()
	roots[&"probe"] = made
	var walk: Vector3 = app.walker.walk_out_local(room, side, null)
	roots.clear()
	roots.merge(held)
	var scale: float = in_room.basis.get_scale().x
	var off: float = along(window - door, side) * scale
	if absf(off) <= OFF:
		return
	counts["off"] += 1
	var drawer: String = drawer_of(catalogue, room, side)
	var stood: String = "front" if icon.has_meta(BuildingFront.META) else "seated" if icon.has_meta("inset") \
		else "side" if icon.has_meta(ModelFooting.AT_SIDE) else "placed"
	var line: String = "%s %s %s drawer=%s kind=%s stood=%s wide=%.1f window=%.2f model=%.2f walk=%.2f" % [made.space, room, way["dir"], drawer, icon.kind,
		stood, along((made.transform * icon.transform).basis * Vector3(box.size.x, 0.0, box.size.z), side), off,
		along(model - door, side) * scale, along(walk - door, side) * scale]
	print("way model off: " + line)
	if drawer == "way_object":
		return
	counts["model_is_opening"] += 1
	if absf(along(walk - model, side)) * scale > OFF:
		apart.append(line)

static func along(vector: Vector3, side: int) -> float:
	return vector.x if side % 2 == 1 else vector.z

func drawer_of(catalogue: MapCatalogue, room: String, side: int) -> String:
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var row: Dictionary = TypedRead.dict(rows, str(pair[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str(pair[1]))
		if str(face.get("dir", "")) == MapLayout.HORIZONTAL[side]:
			return str(row.get("drawer", ""))
	return ""

func diag(catalogue: MapCatalogue, holder: Node3D) -> void:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	for key: String in rows:
		var row: Dictionary = rows[key]
		var drawer: String = str(row.get("drawer", ""))
		if not drawer.begins_with("model"):
			continue
		for name: String in TypedRead.dict(row, "faces"):
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), name)
			var room: String = str(face.get("room", ""))
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			var window: Dictionary = TypedRead.dict(face, "window")
			if side < 0 or not window.has("at") or not catalogue.room_table.has(room):
				continue
			var at: Array = window["at"]
			var size: Vector2 = layout.rect_of(room).size
			var door: Vector3 = RectIndex.door_local(layout, room, side)
			var raw: float = (float(at[0]) if side % 2 == 1 else -float(at[1])) - along(door, side)
			var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)
			var opened: float = along(SidePieces.opened_door(catalogue, room, side) - door, side)
			var space: StringName = StringName(drawer.substr(6))
			var found: String = "none"
			var record: Dictionary = layout.space(space) if drawer.begins_with("model:space:") else {}
			if not record.is_empty():
				for way: Dictionary in layout.portals_of(space):
					if str(way.get("room", "")) != room or str(way.get("dir", "")) != str(face.get("dir", "")):
						continue
					var made := LocalSpaceRoot.new()
					holder.add_child(made)
					if bool(way["front"]):
						made.configure(catalogue, app.overlay, space, app.window.buildings, Vector3i.ZERO, layout.frame_of(room))
					else:
						made.configure_portal(catalogue, app.overlay, way, app.window.buildings, Vector3i.ZERO, layout.frame_of(room))
					var icon: PortalIcon = made.icon
					found = "front=%s look=%s noicon" % [way["front"], way["look"]]
					if icon != null:
						var box: AABB = ModelFooting.bounds(icon)
						var opening: Vector3 = BuildingFront.door_of(icon, box)[0]
						if icon.has_meta("mouth_front"):
							opening = Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))
						var model: Vector3 = in_room.affine_inverse() * (made.transform * icon.transform * opening)
						found = "front=%s kind=%s pieces=%d meta=%s model=%.2f wide=%.1f" % [way["front"], icon.kind, icon.pieces.size(),
							icon.get_meta_list(), along(model - door, side), absf(along((made.transform * icon.transform).basis * Vector3(box.size.x, 0.0, box.size.z), side))]
					made.queue_free()
					break
			print("diag %s %s drawer=%s display=%s size=%s raw=%.2f opened=%.2f secret=%s %s" % [room, face.get("dir"), drawer, record.get("display", ""), size,
				raw, opened, face.get("secret", false), found])
