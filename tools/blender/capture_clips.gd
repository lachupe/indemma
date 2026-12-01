extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# Off-screen only (xvfb). Frames of forest_monster.glb in its own clips, 640x800, shadows on.
# Usage: --script tools/blender/capture_clips.gd -- --glb=forest_monster.glb --out=FOLDER/ (the proof folder under assets/downloads beside the checkout).
var GLB := ""
var OUT := ""
const SHOTS := [["Idle", 4.0, false], ["Walk", 1.2, false], ["Attack", 0.5, false], ["Melee_Hold", 1.0, false], ["Dying", 1.4, false], ["Idle", 2.0, true]]
var frames := 0; var shot := 0; var player: AnimationPlayer; var model: Node3D; var cam: Camera3D
func _initialize() -> void:
	GLB = HeadlessWorld.argument("glb", GLB)
	if not HeadlessWorld.argument("out").is_empty():
		OUT = HeadlessWorld.argument("out").path_join("")
	if GLB.is_empty() or OUT.is_empty():
		push_error("capture_clips.gd: --glb=FILE --out=FOLDER"); quit(2); return
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	doc.append_from_file(GLB, state); model = doc.generate_scene(state)
	var world := Node3D.new(); root.add_child(world)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.58, 0.63, 0.68)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.45, 0.45, 0.45)
	world.add_child(env)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-50, 30, 0); light.shadow_enabled = true; light.directional_shadow_max_distance = 30.0; world.add_child(light)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.47, 0.44, 0.38); gm.roughness = 1.0; ground.material_override = gm; ground.position.y = -1.2; world.add_child(ground)
	var aabb := AABB()
	for mi in model.find_children("*", "MeshInstance3D", true, false): aabb = aabb.merge(mi.get_aabb()) if aabb.size != Vector3.ZERO else mi.get_aabb()
	var s := 2.4 / aabb.size.y; model.scale = Vector3(s, s, s); model.position = Vector3(0, -aabb.position.y * s - 1.2, 0)
	world.add_child(model)
	player = model.find_child("AnimationPlayer", true, false)
	cam = Camera3D.new(); world.add_child(cam); cam.current = true
	frame_camera(false)
func frame_camera(front: bool) -> void:
	cam.position = Vector3(0, 0.6, 3.6) if front else Vector3(2.4, 0.9, 2.9)
	cam.look_at(Vector3(0, 0.0, 0))
func _process(_d: float) -> bool:
	frames += 1
	if frames == 1:
		start_shot()
	elif frames % 4 == 0:
		var image: Image = root.get_texture().get_image()
		image.save_png(OUT + "forest_monster_%s%s.png" % [SHOTS[shot][0], "_front" if SHOTS[shot][2] else ""])
		print("CAPTURE ", SHOTS[shot][0], SHOTS[shot][2])
		shot += 1
		if shot >= SHOTS.size(): quit(); return true
		start_shot()
	return false
func start_shot() -> void:
	frame_camera(SHOTS[shot][2])
	player.play(SHOTS[shot][0]); player.seek(SHOTS[shot][1], true); player.pause()
