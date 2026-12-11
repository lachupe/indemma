# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const ROOMS: Array[String] = ["117683", "117631", "117074", "117672", "117656", "119192"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.layers())
	check(result.error.is_empty(), "the map loads: %s" % result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var map: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var models: Dictionary[String, int] = {}
	var rows: Dictionary = PropRows.empty()
	var laid: int = 0
	for index: int in range(ROOMS.size()):
		var id: String = ROOMS[index]
		if not map.rooms.has(id):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		MapProps.build(view, map, overlay)
		var keyed: int = 0
		var sheared: int = 0
		var group: Node = view.get_node_or_null("Props")
		for each: Node in (group.find_children("*", "MeshInstance3D", true, false) if group != null else []):
			if each.has_meta(PropRows.MODEL_KEY) and (each as MeshInstance3D).mesh != null:
				keyed += 1
				var pose: Basis = NatureKit.relative_transform(each as Node3D, view).basis
				var kept := Basis(pose.orthonormalized().get_rotation_quaternion()) * Basis.from_scale(pose.get_scale())
				for axis: int in range(3):
					if kept[axis].distance_to(pose[axis]) > 0.01 * maxf(pose[axis].length(), 1.0):
						sheared += 1
						break
		check_eq(sheared, 0, "%s: a turn and a size per axis carry every piece's pose (no shear)" % id)
		var made: int = PropRows.of(view, index, models, rows)
		check_eq(made, keyed, "%s: every model piece of its props is a row" % id)
		laid += made
		view.free()
	check(laid > 0, "the rooms' props make rows: %d" % laid)
	round_trip(models, rows)
	end_test(1 if failed else 0)

func round_trip(models: Dictionary[String, int], rows: Dictionary) -> void:
	var count: int = (rows["room"] as Array).size()
	if count == 0:
		return
	var folder: String = ProjectSettings.globalize_path(test_path("prop_rows"))
	DirAccess.make_dir_recursive_absolute(folder)
	var names: Array = []
	names.resize(models.size())
	for key: String in models:
		names[models[key]] = key
	var rows_path: String = folder.path_join("rows.json")
	var file := FileAccess.open(rows_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"models": names, "instances": rows}))
	file.close()
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/tile_sample.py"), folder, rows_path], output, true)
	check_eq(code, 0, "bake/tiles/pack.py packed the prop rows: %s" % str(output))
	if code != 0:
		return
	var store: TileStore = TileStore.read(folder.path_join("rows.bin"))
	check_eq(store.models, names, "the store's header names the model keys")
	var tile: Dictionary = store.tile_at(store.frames["space:rows"]["storeys"]["0"]["0,0"])
	var back: Dictionary = tile.get(TileStore.INSTANCES, {})
	var placed: Array = back.get("transform", [])
	check_eq(placed.size(), count, "every prop row comes back")
	if placed.size() != count:
		return
	var why: String = ""
	for k: int in range(count):
		var at: Array = rows["position"][k]
		var size: Array = rows["scale"][k]
		var turn: Array = rows["rotation"][k]
		var colour: Array = rows["colour"][k]
		var want := Transform3D(Basis(Quaternion(float(turn[0]), float(turn[1]), float(turn[2]), float(turn[3]))) \
			* Basis.from_scale(Vector3(float(size[0]), float(size[1]), float(size[2]))), Vector3(float(at[0]), float(at[1]), float(at[2])))
		var got: Transform3D = placed[k]
		var ok: bool = got.origin.distance_to(want.origin) <= 1.0 / TileStore.QUANTUM
		for axis: int in range(3):
			ok = ok and got.basis[axis].distance_to(want.basis[axis]) <= 0.02 * maxf(want.basis[axis].length(), 1.0)
		ok = ok and int(back["model"][k]) == int(rows["model"][k]) and int(back["room"][k]) == int(rows["room"][k])
		var tint: Color = back["colour"][k]
		ok = ok and absf(tint.r - clampf(float(colour[0]), 0.0, 1.0)) <= 1.0 / 255.0
		if not ok and why.is_empty():
			why = "row %d (%s): %s / %s" % [k, names[int(rows["model"][k])], got, want]
	check(why.is_empty(), "the prop rows Python packed read back as the rooms laid them %s" % why)
