# tier: fast
extends "res://tests/local_spaces_base.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")
const Maps = preload("res://tests/local_spaces_maps.gd")

const WALK: Array[String] = ["3", "30", "5", "40", "8", "83"]

func run() -> void:
	var had_disk := OS.has_environment(GpuReadback.DISK_ENV)
	var disk := OS.get_environment(GpuReadback.DISK_ENV)
	OS.set_environment(GpuReadback.DISK_ENV, "0")
	var xml_path: String = "user://room-build-readback-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://room-build-readback-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, Maps.made_up_map())
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(Maps.made_up_spaces())) == OK, "The made-up overlay is written")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await settle(2)
	var baked_folder: String = BakedFixture.folder_for("room_build_readback")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "The made-up map is baked for the game to load")
	await BakedFixture.within(baked_folder, rooms_walked.bind(xml_path, overlay_path))
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Room build readback smoke: %s (%s)" % ["FAILED" if failed else "ok", str(GpuReadback.count())])
	if had_disk:
		OS.set_environment(GpuReadback.DISK_ENV, disk)
	else:
		OS.unset_environment(GpuReadback.DISK_ENV)
	end_test(1 if failed else 0)

func rooms_walked(xml_path: String, overlay_path: String) -> void:
	var before: Dictionary = GpuReadback.count()
	app.startup_watch.begin_load(xml_path, overlay_path)
	if await await_until(func() -> bool: return not app.loading, 300.0, "the map load") and app.catalogue != null:
		for id: String in WALK:
			app.navigator.request_room(id, true)
			await settle_scene()
			var counted: Dictionary = GpuReadback.count()
			check(counted["meshes"] == before["meshes"] and counted["copy_reads"] == before["copy_reads"],
				"Building the rooms around %s reads no mesh back from the GPU: %d surfaces, %d of copies" % [id,
				counted["meshes"] - before["meshes"], counted["copy_reads"] - before["copy_reads"]])
		check(app.window.views.size() > 0, "The window built rooms")
	else:
		check(false, "The made-up map loads")
