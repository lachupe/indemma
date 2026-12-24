extends "res://tools/capture_console.gd"

const ROOM: String = "37489"
const LANDING := Vector3(-1.8, 0.0, -0.4)
const VIEWS: Dictionary[String, Array] = {
	"bridge": [Vector3(3.6, 6.3, -3.0), Vector3(-2.6, -1.6, 2.2), 68.0],
	"landing-up": [Vector3(-2.1, 1.65, 1.0), Vector3(3.2, 2.9, -4.2), 72.0],
	"edge": [Vector3(-2.7, 0.7, 2.3), Vector3(-4.6, -6.0, 3.5), 84.0],
	"edge-inner": [Vector3(-2.2, 0.7, 2.3), Vector3(-1.3, -6.0, 4.2), 84.0],
	"landing-out": [Vector3(-1.0, 1.7, -1.9), Vector3(-2.9, -0.4, 3.2), 72.0],
	"abyss": [Vector3(-5.6, 5.2, -3.0), Vector3(-2.4, -3.6, 2.6), 72.0],
	"bridge-down": [Vector3(1.6, 1.9, -2.7), Vector3(1.0, -4.6, -5.4), 80.0],
	"bridge-down-west": [Vector3(4.4, 1.9, -2.7), Vector3(-1.5, -4.8, -4.6), 72.0],
	"break": [Vector3(1.5, -0.5, 8.6), Vector3(-3.3, -2.2, 4.0), 62.0],
	"side": [Vector3(9.5, 1.5, 9.0), Vector3(-1.2, -0.6, 0.4), 62.0],
	"tower": [Vector3(-2.6, 2.4, -2.2), Vector3(18.0, 0.5, 12.0), 72.0],
}

var stage: Node3D
var levels: Dictionary[String, Node3D] = {}

func serve(map_path: String, plan: Dictionary, out: String, fixed: bool, booted: int, script_path: String, inbox: String, reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		print(await console.run(line))
	await under_bridge(out)
	await console.run("#goto " + ROOM)
	var view: MapRoomView = app.window.view_of(ROOM)
	hide_room()
	stage = Node3D.new()
	view.add_child(stage)
	for name: String in ["near", "middle", "far"]:
		levels[name] = loaded("res://samples/moria_stair/broken-stair-%s.glb" % name)
		stage.add_child(levels[name])
	show_level("near")
	app.actor.global_position = view.to_global(LANDING)
	app.rig.follow(app.actor, true)
	for shot: Array in [["play", "0 0.8 21"], ["play-near", "0 0.8 14"], ["play-wide", "0 0.7 46"], ["play-east", "300 0.7 21"], ["play-west", "60 0.7 24"]]:
		hide_room()
		await console.run("#cam orbit " + str(shot[1]))
		await console.run("#shot " + str(shot[0]))
	print("actor at ", view.to_local(app.actor.global_position), " chimney ", app.window.chimney_shaft.visible, " surround ", app.window.surround.visible)
	for name: String in VIEWS:
		if name.begins_with("bridge-"):
			continue
		await own_shot(view, name, out)
	for name: String in ["near", "middle", "far"]:
		show_level(name)
		await own_shot(view, "side", out, "-" + name)
	show_level("near")
	app.window.surround.visible = false
	await own_shot(view, "side", out, "-norock")
	await own_shot(view, "tower", out, "-norock")
	print("Capture console: done, pictures in " + out)
	quit(0)

func under_bridge(out: String) -> void:
	await console.run("#goto 37452")
	var view: MapRoomView = app.window.view_of("37452")
	stage = Node3D.new()
	view.add_child(stage)
	stage.position.y = -4.6
	stage.add_child(loaded("res://samples/moria_stair/broken-stair-near.glb"))
	await console.run("#cam orbit 0 0.8 21")
	await console.run("#shot bridge-room-play")
	await console.run("#cam orbit 180 0.8 21")
	await console.run("#shot bridge-room-play-north")
	await own_shot(view, "bridge-down", out)
	await own_shot(view, "bridge-down-west", out)
	view.remove_child(stage)
	stage.queue_free()
	stage = null

func show_level(name: String) -> void:
	for other: String in levels:
		levels[other].visible = other == name

func hide_room() -> void:
	var kept: Array[Node] = [app.window.surround, app.window.chimney_shaft, stage]
	for node: Node in app.window.find_children("*", "GeometryInstance3D", true, false):
		var shown := node as GeometryInstance3D
		if not kept.any(func(keep: Node) -> bool: return keep != null and (keep == node or keep.is_ancestor_of(node))):
			shown.layers = 0

func loaded(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error: Error = document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		push_error("no model %s: %s" % [path, error_string(error)])
		return Node3D.new()
	var made := document.generate_scene(state) as Node3D
	for node: Node in made.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for surface: int in range(part.mesh.get_surface_count()):
			var look := part.mesh.surface_get_material(surface) as BaseMaterial3D
			look.vertex_color_use_as_albedo = true
			look.metallic_specular = 0.25
			look.disable_fog = true
			look.albedo_texture = with_mipmaps(look.albedo_texture)
			look.normal_texture = with_mipmaps(look.normal_texture)
			look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made

func with_mipmaps(picture: Texture2D) -> Texture2D:
	var image: Image = picture.get_image()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func own_shot(view: MapRoomView, name: String, out: String, tag: String = "") -> void:
	var spec: Array = VIEWS[name]
	var camera := Camera3D.new()
	camera.fov = float(spec[2]) * 0.75
	camera.near = 0.05
	view.add_child(camera)
	camera.position = spec[0]
	camera.look_at(view.to_global(spec[1] as Vector3), Vector3.UP)
	var before: Camera3D = root.get_camera_3d()
	camera.current = true
	if view.id == ROOM:
		hide_room()
	app.actor.visible = name == "side" or name == "play" or name == "bridge"
	for _frame: int in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s%s.png" % [out, name, tag])
	print("wrote %s%s, camera %s" % [name, tag, root.get_camera_3d() == camera])
	before.current = true
	camera.queue_free()
	app.actor.visible = true
