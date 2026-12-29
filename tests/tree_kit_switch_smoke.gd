# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const ROOM: String = "6321"
const AWAY: String = "117610"

var failed: bool = false
var app: MapExplorer
var counts: Dictionary[String, int] = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	choose("light")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	await go(ROOM)
	judge("light", "started light")
	choose("full")
	await settle_drawn()
	judge("full", "Trees set to full in the room")
	await go(AWAY)
	print("  away in %s, frame %s" % [AWAY, app.catalogue.layout.frame_of(AWAY)])
	choose("light")
	await settle_drawn()
	await go(ROOM)
	judge("light", "Trees set to light while away, then back")
	choose("")
	end_test(1 if failed else 0)

func choose(kit: String) -> void:
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, kit)

func settle_drawn() -> void:
	for i: int in range(4):
		await process_frame
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and app.window.plans.pending() == 0)
	for i: int in range(6):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_drawn()

func judge(kit: String, when: String) -> void:
	check(app.window.views.has(ROOM), "%s: room %s is drawn" % [when, ROOM])
	if not app.window.views.has(ROOM):
		return
	var light_of: Dictionary = PropNames.model_set()["light_of"]
	var judged: int = 0
	for batch: Node in (app.window.views[ROOM] as Node).find_children("Terrain_*", "MultiMeshInstance3D", true, false):
		var kind: String = str(batch.name).trim_prefix("Terrain_")
		var entry: Dictionary = ImportedPieces.rows().get(kind, {})
		if not light_of.has(kind) or not bool(entry.get("tree", false)):
			continue
		var drawn: int = triangles((batch as MultiMeshInstance3D).multimesh.mesh)
		var full: int = model_triangles(path_in(kind, false))
		var light: int = model_triangles(path_in(kind, true))
		check(full > 0 and light > 0 and full != light, "%s: %s has a full and a light model to tell apart (%d, %d)" % [when, kind, full, light])
		var got: String = "light" if absi(drawn - light) < absi(drawn - full) else "full"
		check(got == kit, "%s: %s in %s is drawn with %d triangles, the %s model (full %d, light %d)" % [when, kind, ROOM, drawn, got, full, light])
		judged += 1
	check(judged > 0, "%s: %s draws kit trees to judge (%d)" % [when, ROOM, judged])
	print("  %s: %d kit tree batches judged %s" % [when, judged, kit])

func path_in(kind: String, kit_light: bool) -> String:
	var levels: Array[String] = NatureMeshes.lod_paths_of(NatureKit.entry_of(kind, false))
	var drawn := NatureMeshes.drawn_piece(kind, kit_light)
	if drawn != kind:
		return NatureKit.path_of(drawn, kit_light)
	if kit_light and not levels.is_empty():
		return levels[0]
	return NatureKit.path_of(kind, kit_light)

func triangles(mesh: Mesh) -> int:
	var total: int = 0
	if mesh is ArrayMesh:
		for surface: int in range(mesh.get_surface_count()):
			var indexed: int = (mesh as ArrayMesh).surface_get_array_index_len(surface)
			@warning_ignore("integer_division")
			total += (indexed if indexed > 0 else (mesh as ArrayMesh).surface_get_array_len(surface)) / 3
	return total

func model_triangles(path: String) -> int:
	if counts.has(path):
		return counts[path]
	var total: int = 0
	var scene: PackedScene = load(path) as PackedScene
	if scene != null:
		var node: Node = scene.instantiate()
		for part: Node in node.find_children("*", "MeshInstance3D", true, false):
			total += triangles((part as MeshInstance3D).mesh)
		node.free()
	counts[path] = total
	return total
