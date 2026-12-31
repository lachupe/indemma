extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
var app: Node3D
var LAPS: String = ""

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = HeadlessWorld.open_world(self, "land_cost_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	app.initial_reference = "local:117089"
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	for id: String in ["117066", "34357", "38070", "38120"]:
		app.navigator.confirm_room(id, true)
		await HeadlessWorld.settle_quiet(self, app, 3600)
		var surround: InstanceSurround = app.window.surround
		var known: Dictionary = surround._known
		var land: Dictionary = known.get("land", {})
		if land.is_empty():
			print("LANDCOST %s no land" % id)
			continue
		var holes: Array[Dictionary] = known["holes"]
		var file: FrameLandFile = land["file"]
		var e: Dictionary = file.entry(StringName(land["frame"]))
		for round: int in 2:
			FrameLand.Soil._kept = null
			var t0: int = Time.get_ticks_usec()
			var made: Dictionary = FrameLand.make(file, StringName(land["frame"]), land["origin"], land["grounds"], int(land["storey"]), land.get("floors", []), SurroundMesh.voids_of(holes, land))
			var t1: int = Time.get_ticks_usec()
			var reaches: Dictionary[int, Dictionary] = {}
			reaches.assign(TypedRead.dict(land, "reaches"))
			FrameLand.meshes_of(made, reaches)
			var t2: int = Time.get_ticks_usec()
			var kinds := file.kinds_on(StringName(land["frame"]), int(land["storey"]))
			var tally: Dictionary = {}
			for k: int in kinds:
				tally[k] = int(tally.get(k, 0)) + 1
			print("LANDCOST %s frame=%s storey=%s wide=%s deep=%s count=%s floors=%d kinds=%s verts=%d make=%d meshes=%d hash=%s %s" % [id, land["frame"], land["storey"], e["wide"], e["deep"], e["count"],
				(land.get("floors", []) as Array).size(), tally, ((made["ground"] as Array)[0] as PackedVector3Array).size(), (t1 - t0) / 1000, (t2 - t1) / 1000, hash([made["ground"], made["masonry"], made["water"], made["trees"]]), LAPS])
	quit(0)
