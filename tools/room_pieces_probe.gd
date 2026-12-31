extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = HeadlessWorld.open_world(self, "room_pieces_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	app.initial_reference = "local:728"
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	var places: Array[String] = ["728", "480", "774", "728"]
	var ids: Array = app.catalogue.room_table.ids() if app.catalogue.room_table.has_method("ids") else []
	print("PLACES of %d" % ids.size())
	var random := RandomNumberGenerator.new()
	random.seed = 1231
	for n: int in range(45):
		if not ids.is_empty():
			places.append(str(ids[random.randi_range(0, ids.size() - 1)]))
	for id: String in places:
		var from: int = Time.get_ticks_msec()
		app.navigator.confirm_room(id, true)
		await HeadlessWorld.settle_quiet(self, app, 1800)
		print("PLACE %s ms=%d rooms=%d" % [id, Time.get_ticks_msec() - from, app.window.views.size()])
	print("TABLE %s" % [RoomLadder.piece_table])
	quit(0)
