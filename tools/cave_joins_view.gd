extends "res://tools/capture_console.gd"

const OWN: Array[Array] = [
	["a-door", "118668", Vector3(0.6, 1.75, -3.0), Vector3(0.0, 0.6, 8.0), 65.0],
	["a-door-from-cave", "118683", Vector3(0.8, 1.75, 1.0), Vector3(0.0, 1.0, -8.0), 65.0],
	["b-open-side-118667", "118667", Vector3(3.0, 1.75, 1.5), Vector3(-8.0, 1.4, -2.0), 70.0],
	["b-open-side-118668", "118668", Vector3(-3.0, 1.75, 1.0), Vector3(8.0, 1.4, -1.0), 70.0],
	["c-join-118664", "118664", Vector3(1.0, 1.75, 1.0), Vector3(-9.0, 0.8, 0.0), 65.0],
	["c-join-from-118667", "118667", Vector3(-1.5, 1.75, 1.5), Vector3(9.0, 0.8, 0.0), 65.0],
	["c-join-118680", "118668", Vector3(1.0, 1.75, 1.5), Vector3(-9.0, 0.6, 0.0), 65.0],
	["d-closed-9380", "9380", Vector3(3.0, 1.75, 3.5), Vector3(-7.0, 1.4, -6.0), 75.0],
	["d-closed-37413", "37413", Vector3(-3.0, 1.75, 3.5), Vector3(7.0, 1.4, -6.0), 75.0],
	["e-door-113517", "113517", Vector3(0.6, 1.75, -3.0), Vector3(0.0, 0.8, 8.0), 65.0],
	["e-gate-77971", "77971", Vector3(0.6, 1.75, 3.0), Vector3(0.0, 1.0, -8.0), 65.0],
	["f-open-11709", "11709", Vector3(1.0, 1.75, 2.5), Vector3(0.0, 0.8, -8.0), 65.0],
	["h-sky-1508", "1508", Vector3(0.6, 1.75, 3.0), Vector3(0.0, 1.4, -8.0), 70.0],
	["h-sky-111612", "111612", Vector3(0.6, 1.75, 3.0), Vector3(0.0, 1.4, -8.0), 70.0],
	["f-open-120037", "120037", Vector3(1.0, 1.75, -2.5), Vector3(0.0, 0.8, 8.0), 65.0],
]

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, _reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		print(await console.run(line))
	for id: String in ["118667", "118668", "118675", "9380", "38146"]:
		print(await console.run("#view play-%s:%s:orbit:0:0.8:20" % [id, id]))
	print(await console.run("#view wide:118667:orbit:0:0.8:44"))
	var here: String = ""
	for shot: Array in OWN:
		if here != str(shot[1]):
			here = str(shot[1])
			print(await console.run("#view eyes-%s:%s:eyes:0:0" % [here, here]))
		await own_shot(shot, out)
	for mode: String in ["unfound", "found"]:
		print(await console.run("#discovery " + mode))
		for hid: Array in [["796", Vector3(3.0, 1.75, 0.5), Vector3(-8.0, 1.4, -0.5)], ["797", Vector3(-3.0, 1.75, 0.5), Vector3(8.0, 1.4, 0.5)], ["1129", Vector3(0.6, 1.75, 3.0), Vector3(0.0, 1.4, -8.0)]]:
			print(await console.run("#view eyes-hidden-%s-%s:%s:eyes:0:0" % [hid[0], mode, hid[0]]))
			await own_shot(["g-hidden-%s-%s" % [hid[0], mode], hid[0], hid[1], hid[2], 70.0], out)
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
	print("wrote %s, camera %s" % [shot[0], root.get_camera_3d() == camera])
	before.current = true
	camera.queue_free()
