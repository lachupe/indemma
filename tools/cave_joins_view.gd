extends "res://tools/capture_console.gd"

const OWN: Array[Array] = [
	["a-1508-north", "1508", Vector3(0.6, 1.75, 3.0), Vector3(0.0, 1.4, -8.0), 70.0],
]
const SECRET: Array[Array] = [
	["s-34459-south", "34459", Vector3(0.6, 1.75, -3.0), Vector3(0.0, 1.4, 8.0), 70.0],
	["s-34457-north", "34457", Vector3(0.6, 1.75, 3.0), Vector3(0.0, 1.4, -8.0), 70.0],
]

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, _reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		print(await console.run(line))
	print(await console.run("#discovery unfound"))
	for shot: Array in OWN + SECRET:
		print(await console.run("#view eyes-%s:%s:eyes:0:0" % [shot[0], shot[1]]))
		await own_shot(shot, out)
	print("Capture console: done, pictures in " + out)
	quit(0)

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
	before.current = true
	camera.queue_free()
