extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const VARIANTS: PackedStringArray = ["before", "after", "soft"]
const FIGURE_HEIGHT: float = 1.8
const FIGURE_WIDTH: float = 0.55
const FIGURE_COLOUR: Color = Color(0.45, 0.3, 0.18)
const FOV: float = 70.0

var stage := Node3D.new()
var shell := Node3D.new()
var draw := CaveShellDraw.new()


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if not HeadlessWorld.require_drawing("cave_face_view"):
		quit(2)
		return
	var exports: String = HeadlessWorld.argument("exports", HeadlessWorld.scratch())
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	DirAccess.make_dir_recursive_absolute(out)
	var views: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(exports.path_join("views.json"))))
	if views.is_empty():
		push_error("cave_face_view: no views.json in %s" % exports)
		quit(2)
		return
	KitLoad.mode = KitLoad.Mode.OFFLINE
	root.add_child(stage)
	stage.add_child(draw)
	stage.add_child(shell)
	var lighting := MapLighting.new()
	stage.add_child(lighting)
	var figure := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.height = FIGURE_HEIGHT
	body.radius = FIGURE_WIDTH / 2.0
	figure.mesh = body
	figure.material_override = MaterialLibrary.standard(FIGURE_COLOUR)
	stage.add_child(figure)
	var camera := Camera3D.new()
	camera.fov = FOV
	stage.add_child(camera)
	camera.current = true
	lighting.first_person = true
	lighting.frame(20.0, 1.0, true)
	lighting.snap(BakedRooms.UNDERGROUND)
	for _frame: int in 30:
		await process_frame
	lighting.process_mode = Node.PROCESS_MODE_DISABLED
	RenderingServer.global_shader_parameter_set("shell_low", 0.0)
	var taken: int = 0
	for name: String in views:
		var view: Dictionary = TypedRead.dict(views, name)
		var place: String = name.get_slice("-", 0)
		for variant: String in VARIANTS:
			var file: String = exports.path_join("%s-%s.bin" % [place, variant])
			if not FileAccess.file_exists(file):
				continue
			if not stand_shell(file):
				quit(2)
				return
			figure.position = triple(view, "figure") + Vector3.UP * FIGURE_HEIGHT / 2.0
			camera.position = triple(view, "eye")
			camera.look_at(triple(view, "look"), Vector3.UP)
			lighting.carry(triple(view, "lamp"))
			lighting.apply_lamps(1.0)
			for _frame: int in 24:
				await process_frame
			await RenderingServer.frame_post_draw
			var picture: String = "%s/%s-%s.png" % [out, name, variant]
			root.get_texture().get_image().save_png(picture)
			taken += 1
			print("wrote " + picture)
	print("CHECK cave_face_view done, %d pictures" % taken)
	quit(0 if taken > 0 else 2)


func stand_shell(file: String) -> bool:
	for old: Node in shell.get_children():
		old.free()
	var store: TileStore = TileStore.read(file)
	if store.frames.is_empty() or RockMass.stone_arrays(store.layers).is_empty():
		push_error("cave_face_view: %s gives no shell in the game's cave stone" % file)
		return false
	draw.file = store
	var triangles: int = 0
	for frame: String in store.frames:
		var storeys: Dictionary = TypedRead.dict(TypedRead.dict_of(store.frames[frame]), "storeys")
		for storey: String in storeys:
			var cells: Dictionary = TypedRead.dict(storeys, storey)
			for cell: String in cells:
				var row: Array = cells[cell]
				var meshes: Array = CaveShellMeshes.meshes_of(CaveShellMeshes.batches_of(store, row))
				draw.dress(meshes, store.look_of(frame))
				for part: Array in meshes:
					var mesh: ArrayMesh = part[0]
					if mesh.get_surface_count() == 0:
						continue
					var node := MeshInstance3D.new()
					node.mesh = mesh
					node.layers |= RenderLayers.PAINTED_ROCK_LAYER
					node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
					node.position = Vector3(0.0, storey.to_int() * Grid.LEVEL_HEIGHT, 0.0)
					shell.add_child(node)
					triangles += floori(mesh.get_faces().size() / 3.0)
	print("shell %s, %d triangles" % [file.get_file(), triangles])
	return true


func triple(row: Dictionary, field: String) -> Vector3:
	var said: Array = TypedRead.arr(row, field)
	return Vector3(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2]))
