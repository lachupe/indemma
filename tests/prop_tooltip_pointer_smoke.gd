# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func point_at(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()

func rest(tooltip: PropTooltip, camera: Camera3D, catalogue: MapCatalogue, extras: Array[Node3D]) -> bool:
	for i: int in range(3):
		await process_frame
		tooltip.update(camera, {}, catalogue, null, extras)
	return tooltip.panel.visible

func check_called() -> void:
	var said: Dictionary = {"fornost_oil_pot": "Oil pot", "rivendell_blue_oak_arc": "Workbench"}
	var view := MapRoomView.new()
	root.add_child(view)
	for piece: String in said:
		var holder := Node3D.new()
		view.add_child(holder)
		holder.set_meta("kind", "workbench")
		MapProps.dress(holder, {"place": "floor", "pieces": [{"piece": piece}]}, "", {"position": Vector3.ZERO}, view, false)
		check(PropTooltip.describe(holder, "", null, null) == said[piece], "%s is called %s" % [piece, said[piece]])
	view.free()

func run() -> void:
	check_called()
	root.size = Vector2i(800, 600)
	var world := Node3D.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	var mural := Node3D.new()
	mural.position = Vector3(0.0, 0.0, -5.0)
	mural.set_meta("extent", AABB(Vector3(-20.0, -20.0, -0.5), Vector3(40.0, 40.0, 1.0)))
	mural.set_meta("tooltip", "Mural")
	world.add_child(mural)
	var extras: Array[Node3D] = [mural]
	var catalogue := MapCatalogue.new()
	var tooltip := PropTooltip.new()
	tooltip.wait_seconds = 0.0
	root.add_child(tooltip)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var cover := ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	await process_frame
	var centre: Vector2 = Vector2(root.size) * 0.5
	check(not PropTooltip.pick(camera, {}, centre, extras).is_empty(), "the mural stands under the centre of the view")
	check(not PropTooltip.pick(camera, {}, Vector2.ZERO, extras).is_empty(), "and under the pointer's place at start")
	cover.visible = false
	check(not await rest(tooltip, camera, catalogue, extras), "a pointer never moved names nothing")
	cover.visible = true
	root.update_mouse_cursor_state()
	check(not await rest(tooltip, camera, catalogue, extras), "a cover shown is no move of the pointer, and hides the scene behind it")
	point_at(centre)
	check(not await rest(tooltip, camera, catalogue, extras), "a pointer moved over the cover names nothing behind it")
	cover.visible = false
	root.update_mouse_cursor_state()
	check(await rest(tooltip, camera, catalogue, extras), "the cover taken away from under the moved pointer: the world it rests on is named")
	cover.visible = true
	root.update_mouse_cursor_state()
	check(not await rest(tooltip, camera, catalogue, extras), "a cover shown under the resting pointer puts the label away")
	cover.visible = false
	root.update_mouse_cursor_state()
	await walls(tooltip, camera, world)
	world.queue_free()
	tooltip.queue_free()
	layer.queue_free()
	end_test(1 if failed else 0)

func walls(tooltip: PropTooltip, camera: Camera3D, world: Node3D) -> void:
	var path: String = test_path("tooltip_walls")
	SeedMaps.write(path, SeedMaps.join([
		SeedMaps.room("1", "", "Hall", Vector3i(0, 0, 0), "CITY", {"east": "2"}),
		SeedMaps.room("2", "", "Shop", Vector3i(1, 0, 0), "CITY", {"west": "1"}),
		SeedMaps.room("3", "", "Store", Vector3i(0, 1, 0), "CITY")]))
	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(path), "the three rooms load: %s" % catalogue.error)
	var views: Dictionary = {}
	for spot: Array in [["1", Vector3.ZERO], ["2", Vector3(Grid.SIZE, 0.0, 0.0)], ["3", Vector3(0.0, 0.0, -Grid.SIZE)]]:
		var view := MapRoomView.new()
		view.id = spot[0]
		view.indoor = true
		view.boundary_styles.assign(["wall", "wall", "wall", "wall"])
		view.open_sides.assign([false, false, false, false])
		view.wide_sides.assign([false, false, false, false])
		view.position = spot[1]
		world.add_child(view)
		var props := Node3D.new()
		props.name = "Props"
		view.add_child(props)
		views[spot[0]] = view
	camera.position = Vector3(0.0, 2.0, 0.0)
	for case: Array in [["1", Vector3(0.0, 2.0, -5.0), true, "a thing in front of the wall is named"],
			["3", Vector3(0.0, 2.0, -Grid.SIZE), false, "a thing behind a wall is not named"],
			["2", Vector3(Grid.SIZE, 2.0, 0.0), true, "a thing seen through an open doorway is named"]]:
		var thing := Node3D.new()
		thing.set_meta("extent", AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE))
		thing.set_meta("tooltip", "Barrel")
		(views[case[0]] as Node3D).get_node("Props").add_child(thing)
		thing.global_position = case[1]
		camera.look_at(case[1])
		tooltip.panel.visible = false
		tooltip.last_mouse = Vector2(-1.0, -1.0)
		for i: int in range(3):
			await process_frame
			tooltip.update(camera, views, catalogue, null)
		check(tooltip.panel.visible == case[2], case[3])
		thing.free()
	SeedMaps.remove(path)
