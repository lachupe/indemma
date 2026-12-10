# tier: fast
extends "res://tests/test_support.gd"

const TILES: int = 24

class Errors:
	extends Logger
	var lock := Mutex.new()
	var errors: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		lock.lock()
		errors.append(rationale if not rationale.is_empty() else code)
		lock.unlock()

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("tile_mesh_worker"))
	DirAccess.make_dir_recursive_absolute(folder)
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/tile_sample.py"), folder], output, true)
	check_eq(code, 0, "tests/tile_sample.py packed a sample store: %s" % str(output))
	if code != 0:
		end_test(1)
		return
	var store: TileStore = TileStore.read(folder.path_join("sample.bin"))
	var row: Array = store.frames["space:sample"]["storeys"]["0"]["0,0"]
	var errors := Errors.new()
	OS.add_logger(errors)
	var made: Array[ArrayMesh] = []
	made.resize(TILES)
	var group: int = WorkerThreadPool.add_group_task(func(k: int) -> void:
		var mesh := ArrayMesh.new()
		for one: Array in (store.tile_at(row).get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
			CaveShellDraw.add_batch(mesh, one[2])
		made[k] = mesh, TILES)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var camera := Camera3D.new()
	camera.position = Vector3(64.0, 120.0, 64.0)
	camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	camera.far = 1000.0
	root.add_child(camera)
	camera.make_current()
	var drawn: int = 0
	for k: int in range(TILES):
		var part := MeshInstance3D.new()
		part.mesh = made[k]
		part.position = Vector3((k % 6) * 4.0, 0.0, (k / 6) * 4.0)
		root.add_child(part)
		drawn += 1 if made[k] != null and made[k].get_surface_count() == 2 else 0
	await settle(10)
	OS.remove_logger(errors)
	check_eq(drawn, TILES, "every tile's mesh was made on a worker with its two surfaces")
	check(errors.errors.is_empty(), "no engine error making meshes on workers and drawing them: %s" % [errors.errors])
	print("CHECK tile_mesh_worker: %s renderer %s, %d meshes made on workers, %d errors" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(), drawn, errors.errors.size()])
	end_test(0)
