extends "res://tools/capture_console.gd"

const OWN: Array[Array] = [
	["edge", "118667", Vector3(-2.7, 1.75, 2.6), Vector3(-6.4, -4.5, -3.0), 70.0],
	["edge-up", "118667", Vector3(1.5, 1.75, 3.0), Vector3(-8.0, 0.4, -3.0), 70.0],
	["north", "118668", Vector3(0.8, 1.75, 6.0), Vector3(0.0, 0.3, -14.0), 65.0],
	["bend", "118675", Vector3(-1.6, 1.75, 5.0), Vector3(5.2, 0.9, -1.6), 70.0],
	["rock", "118675", Vector3(1.6, 1.75, 3.0), Vector3(7.5, 1.6, -0.6), 65.0],
	["rock-tip", "118675", Vector3(0.8, 1.75, 6.4), Vector3(5.4, 1.1, 0.9), 50.0],
	["rock-side", "118675", Vector3(-1.5, 1.75, -1.5), Vector3(6.6, 1.0, 0.8), 60.0],
	["down", "118675", Vector3(2.4, 1.9, 4.0), Vector3(6.6, -5.0, -1.0), 70.0],
	["door", "118668", Vector3(0.6, 1.75, -3.0), Vector3(0.0, 0.6, 8.0), 65.0],
	["join-east", "118667", Vector3(1.0, 1.75, 1.5), Vector3(9.0, -0.4, 0.0), 65.0],
	["join-west", "118675", Vector3(-1.5, 1.75, 1.0), Vector3(-9.0, -0.4, 0.0), 65.0],
	["join-118680", "118668", Vector3(-1.0, 1.75, 1.5), Vector3(-9.0, -0.4, 0.0), 65.0],
	["from-118664", "118664", Vector3(-3.0, 1.75, 1.0), Vector3(-14.0, -1.0, -1.0), 65.0],
	["seam", "118667", Vector3(-1.0, 1.75, -4.0), Vector3(0.0, -0.4, -9.0), 65.0],
]

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, _reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		print(await console.run(line))
	for id: String in ["118667", "118668", "118675"]:
		print(await console.run("#view play-%s:%s:orbit:0:0.8:20" % [id, id]))
		told(id)
	print(await console.run("#view wide:118667:orbit:0:0.8:44"))
	print(await console.run("#view play-turned:118667:orbit:200:0.7:20"))
	print(await console.run("#view bridge-118677:118677:orbit:0:0.8:20"))
	var here: String = ""
	for shot: Array in OWN:
		if here != str(shot[1]):
			here = str(shot[1])
			print(await console.run("#view eyes-%s:%s:eyes:0:0" % [here, here]))
		await own_shot(shot, out)
	print("Capture console: done, pictures in " + out)
	quit(0)

func told(id: String) -> void:
	var view: MapRoomView = app.window.view_of(id)
	print("ROOM ", id, " bridge ", view.bridge, " open ", view.open_sides, " doors ", view.doors, " styles ", view.boundary_styles, " actor ", view.to_local(app.actor.global_position))
	for node: Node in view.find_children("*", "Node3D", true, false):
		var thing := node as Node3D
		if thing.has_meta("pieces") or thing.name in ["ChasmWell", "BridgeModelDeck", "BridgeModel"]:
			print("  ", thing.name, " at ", view.to_local(thing.global_position), " ", thing.get_meta("pieces", ""))
	print("  fates ", view.get_meta(PropFates.META, {}))

func own_shot(shot: Array, out: String) -> void:
	var view: MapRoomView = app.window.view_of(str(shot[1]))
	var camera := Camera3D.new()
	camera.fov = float(shot[4])
	camera.near = 0.05
	view.add_child(camera)
	camera.position = shot[2]
	camera.look_at(view.to_global(shot[3] as Vector3), Vector3.UP)
	var before: Camera3D = root.get_camera_3d()
	camera.current = true
	for _frame: int in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
	print("wrote %s, camera %s" % [shot[0], root.get_camera_3d() == camera])
	before.current = true
	camera.queue_free()
