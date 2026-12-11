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
	var rows: Dictionary = PropPieces.empty_rows()
	var batched: int = 0
	for index: int in range(ROOMS.size()):
		var id: String = ROOMS[index]
		if not map.rooms.has(id):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		MapProps.build(view, map, overlay)
		var pieces: PropPieces = PropPieces.of(view)
		if pieces == null:
			view.free()
			continue
		batched += check_laid(view, pieces, id)
		await check_moves(view, pieces, id)
		pieces.rows(index, models, rows)
		view.free()
	check(batched > 0, "the rooms draw plain pieces from batches: %d" % batched)
	round_trip(models, rows)
	end_test(1 if failed else 0)

func check_laid(view: MapRoomView, pieces: PropPieces, id: String) -> int:
	var count: int = 0
	var close: bool = true
	var plain_nodes: int = 0
	for child: Node in view.get_node("Props").get_children():
		var holder := child as PropHolder
		if holder == null:
			continue
		if not holder.behaves:
			for each: Node in holder.get_children():
				if each is MeshInstance3D and each.has_meta(PropPieces.MODEL_KEY) and PropPieces.batched(each as MeshInstance3D) \
						and holder.laid_count() > 0:
					plain_nodes += 1
		for index: int in range(holder.laid_count()):
			var want: Transform3D = NatureKit.relative_transform(holder, view) * holder.locals[index]
			close = close and pieces.pose_of(holder, index).is_equal_approx(want)
			count += 1
	check(close, "%s: every batched piece is drawn where its holder stands it" % id)
	check_eq(plain_nodes, 0, "%s: no plain model piece of a laid holder is left a node" % id)
	return count

func check_moves(view: MapRoomView, pieces: PropPieces, id: String) -> void:
	var moved: PropHolder = null
	for child: Node in view.get_node("Props").get_children():
		if child is PropHolder and (child as PropHolder).laid_count() > 0:
			moved = child as PropHolder
			break
	if moved == null:
		return
	moved.position += Vector3(0.5, 0.0, 0.25)
	await process_frame
	var want: Transform3D = NatureKit.relative_transform(moved, view) * moved.locals[0]
	check(pieces.pose_of(moved, 0).is_equal_approx(want), "%s: a moved holder moves its own pieces" % id)
	moved.visible = false
	await process_frame
	check(is_zero_approx(pieces.pose_of(moved, 0).basis.determinant()), "%s: a hidden holder hides its pieces" % id)
	moved.visible = true
	await process_frame
	check(pieces.pose_of(moved, 0).is_equal_approx(want), "%s: shown again, its pieces come back" % id)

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
