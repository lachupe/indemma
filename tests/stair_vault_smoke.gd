# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(30):
		await process_frame

func dump(id: String, when: String) -> void:
	var view: MapRoomView = app.window.views.get(id)
	if view == null:
		print("PROBE %s %s: no view" % [when, id])
		return
	var plan: Dictionary = Ceiling.plan_for(view, app.catalogue, app.overlay)
	print("PROBE %s %s: ceiled %s open_over %s overhead %s walled %s kind %s painted %s unseen %s hole %s room_hole %s edge %.2f rise %.2f anchors_up %s" % [when, id,
		view.ceiled, view.open_over, view.overhead, app.window.turf_walled(id), plan["kind"], plan.get("painted"), plan.get("unseen"), plan["hole"], plan["room_hole"],
		float(plan["edge"]), float(plan["rise"]), view.anchors.get("exit:up", {})])
	var up: Dictionary = view.anchors.get("exit:up", {})
	print("PROBE stair %s drawn_end %s top %.2f openings %s turn %s axis %s" % [id, WayShape.drawn_room_end(up), WayShape.top_of(up, "up"),
		plan.get("dwarven_openings"), plan.get("turn"), plan.get("axis")])
	for side: int in range(4):
		print("PROBE side %s %d %s piers %s" % [id, side, plan["sides"][side], DwarvenHall.piers(plan, side)])

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	for id: String in ["51"]:
		app.navigator.confirm_room(id, true)
		await settle_scene()
		app.camera_controller.set_first_person(true)
		await settle_scene()
		for shown: String in ["51"]:
			dump(shown, "from " + id)
	end_test()
