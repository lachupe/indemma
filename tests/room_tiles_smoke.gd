# tier: map timeout=900
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WANTED: int = 2
const SCAN_MOST: int = 6000
const NORMAL_NEAR: float = 0.03
const SHADE_NEAR: float = 1.0 / TileStore.UV2_STEPS
const POINT_NEAR: float = 0.5 / TileStore.QUANTUM + 1e-4

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.window.set_process(false)
	var catalogue: MapCatalogue = app.catalogue
	catalogue.set_meta(RoomTiles.META, TileStore.new())
	var chosen: Dictionary = choose(catalogue)
	check(chosen.size() >= 8, "rooms of every kind of ground are found: %s" % [chosen.values()])
	var made: Dictionary = {}
	var folder: String = ProjectSettings.globalize_path(test_path("room_tiles"))
	DirAccess.make_dir_recursive_absolute(folder)
	var lines: PackedStringArray = []
	for id: String in chosen:
		var built: Dictionary = ground_of(id)
		made[id] = built
		lines.append((built["sink"] as RoomSink).dump_line())
	var dumps: String = folder.path_join("rooms.jsonl")
	var handle: FileAccess = FileAccess.open(dumps, FileAccess.WRITE)
	handle.store_string("\n".join(lines) + "\n")
	handle.close()
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/room_tiles_sample.py"), dumps, folder.path_join("room_tiles.bin")], output, true)
	check_eq(code, 0, "bake/tiles/rooms.py packs the producer's rooms: %s" % str(output))
	var store: TileStore = TileStore.read(folder.path_join("room_tiles.bin"))
	catalogue.set_meta(RoomTiles.META, store)
	for id: String in chosen:
		check(RoomTiles.sink_of(catalogue, id) != null, "%s (%s) is read from the room tiles store" % [id, chosen[id]])
		var stored: Dictionary = ground_of(id)
		same_ground(id, chosen[id], made[id], stored)
	catalogue.set_meta(RoomTiles.META, TileStore.new())
	print("room_tiles_smoke: %d rooms: %s" % [chosen.size(), chosen])
	print("room_tiles_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func choose(catalogue: MapCatalogue) -> Dictionary:
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	var counts: Dictionary = {}
	var chosen: Dictionary = {}
	var scanned: int = 0
	for id: Variant in ids:
		if scanned >= SCAN_MOST:
			break
		scanned += 1
		var built: Dictionary = ground_of(str(id))
		var kind: String = kind_of(built)
		if kind.is_empty() or int(counts.get(kind, 0)) >= WANTED:
			continue
		counts[kind] = int(counts.get(kind, 0)) + 1
		chosen[str(id)] = kind
		if counts.size() >= 6 and counts.values().all(func(n: int) -> bool: return n >= WANTED):
			break
	return chosen

static func kind_of(built: Dictionary) -> String:
	var batches: Array[Dictionary] = (built["sink"] as RoomSink).of_part(RoomSink.GROUND)
	if batches.size() != 1:
		return ""
	var batch: Dictionary = batches[0]
	var record: Dictionary = batch["record"]
	var lifted: bool = absf((record["transform"] as Transform3D).origin.y) > 0.001
	return "%s%s%s%s" % [batch["key"], "+relief" if bool(record["relief"]) else "", "+lift" if lifted else "",
		"+hidden" if bool(record["hidden"]) else ""]

func ground_of(id: String) -> Dictionary:
	var window: Variant = app.window
	var view: MapRoomView = window.make_view(id, app.catalogue.layout.frame_of(id))
	view.begin_build(window.catalogue, window.overlay, id, window.buildings)
	view.build_next_piece()
	var out: Dictionary = {"sink": view.room_sink, "nodes": nodes_of(view)}
	window.remove_child(view)
	view.free()
	return out

static func nodes_of(view: MapRoomView) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in RoomGroundFrame.ground_node(view).get_children():
		if child.name != RoomAttach.GROUND_NODE:
			continue
		var node := child as MeshInstance3D
		var material := node.material_override as ShaderMaterial
		found.append({"transform": node.transform, "visible": node.visible, "box": node.mesh.get_aabb(),
			"shader": material.shader if material != null else null, "material": material, "floor": view.get_meta("floor_mesh", null) == node.mesh})
	return found

func same_ground(id: String, kind: String, made: Dictionary, stored: Dictionary) -> void:
	var want: Array[Dictionary] = (made["sink"] as RoomSink).of_part(RoomSink.GROUND)
	var got: Array[Dictionary] = (stored["sink"] as RoomSink).of_part(RoomSink.GROUND)
	check(want.size() == got.size() and want.size() == 1, "%s %s: one ground batch either way" % [id, kind])
	if want.size() != 1 or got.size() != 1:
		return
	check_eq(got[0]["key"], want[0]["key"], "%s: the material key" % id)
	var a: Array = want[0]["arrays"]
	var b: Array = got[0]["arrays"]
	check(close_points(a[Mesh.ARRAY_VERTEX], b[Mesh.ARRAY_VERTEX], POINT_NEAR), "%s %s: points within the 1/64 step" % [id, kind])
	check(close_points(a[Mesh.ARRAY_NORMAL], b[Mesh.ARRAY_NORMAL], NORMAL_NEAR), "%s %s: normals" % [id, kind])
	check((a[Mesh.ARRAY_INDEX] as PackedInt32Array) == (b[Mesh.ARRAY_INDEX] as PackedInt32Array), "%s %s: triangles" % [id, kind])
	check((a[Mesh.ARRAY_TEX_UV2] == null) == (b[Mesh.ARRAY_TEX_UV2] == null) and (a[Mesh.ARRAY_TEX_UV2] == null
		or close_shades(a[Mesh.ARRAY_TEX_UV2], b[Mesh.ARRAY_TEX_UV2])), "%s %s: the ground's shades" % [id, kind])
	var record_a: Dictionary = want[0]["record"]
	var record_b: Dictionary = got[0]["record"]
	check(JSON.stringify(JSON.from_native(record_a)) == JSON.stringify(JSON.from_native(record_b)), "%s %s: the record (parameters, place, hidden)" % [id, kind])
	var nodes_a: Array[Dictionary] = made["nodes"]
	var nodes_b: Array[Dictionary] = stored["nodes"]
	check(nodes_a.size() == 1 and nodes_b.size() == 1, "%s %s: one ground node either way" % [id, kind])
	if nodes_a.size() != 1 or nodes_b.size() != 1:
		return
	var na: Dictionary = nodes_a[0]
	var nb: Dictionary = nodes_b[0]
	check(na["shader"] != null and na["shader"] == nb["shader"], "%s %s: drawn in the same shader" % [id, kind])
	check((na["transform"] as Transform3D).is_equal_approx(nb["transform"]) and na["visible"] == nb["visible"] and na["floor"] == nb["floor"],
		"%s %s: the node stands, shows and serves heights the same" % [id, kind])
	check((na["box"] as AABB).grow(POINT_NEAR * 2.0).encloses(nb["box"]) and (nb["box"] as AABB).grow(POINT_NEAR * 2.0).encloses(na["box"]),
		"%s %s: the mesh spans the same box" % [id, kind])
	var params_same: bool = true
	for name: Variant in record_a.get("params", {}):
		var value_a: Variant = (na["material"] as ShaderMaterial).get_shader_parameter(StringName(str(name)))
		var value_b: Variant = (nb["material"] as ShaderMaterial).get_shader_parameter(StringName(str(name)))
		params_same = params_same and var_to_str(value_a) == var_to_str(value_b)
	check(params_same, "%s %s: the material's parameters" % [id, kind])

static func close_points(a: PackedVector3Array, b: PackedVector3Array, within: float) -> bool:
	if a.size() != b.size():
		return false
	for k: int in range(a.size()):
		if absf(a[k].x - b[k].x) > within or absf(a[k].y - b[k].y) > within or absf(a[k].z - b[k].z) > within:
			return false
	return true

static func close_shades(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in range(a.size()):
		if absf(a[k].x - b[k].x) > SHADE_NEAR or absf(a[k].y - b[k].y) > SHADE_NEAR:
			return false
	return true
