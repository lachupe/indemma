extends SceneTree

# The signs side by side on a plain ground under a noon light, for judging their look (the user, 2026-10-29: "the
# 'road signs' look way too modern"): the warning signs (SignKit.warning_sign(), every kind, the deathtrap's post as
# RoomExits.death_post() stands it), three signposts of the prop kind `signpost` and the trade signs of an inn, a
# smith, a general store and a guild as rooms draw them (MapProps.place()). Each is asked for by name, so that an older
# checkout draws what it had then, for a before picture. Off screen only, in a virtual display:
#
#   xvfb-run -a -s "-screen 0 1600x900x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/sign_gallery_capture.gd -- --out=DIR [--width=1600] [--height=900]
#
# Pictures: DIR/warnings-close.png, -play.png and -above.png, the warnings in a row at eye height, from about the play
# camera's distance and from above, and DIR/warning-N-KIND.png each from a couple of metres; DIR/gallery-close.png,
# -play.png, -above.png and DIR/near-N-KIND.png the same of the signposts and trade signs; DIR/emblems-N.png, every
# trade sign's emblem face on.

## The warnings, as SignKit names them (SignKit.WARNINGS where this checkout has it).
const WARNINGS: Array[String] = ["climb", "no_ride", "fall", "damage", "no_flee", "death", "sundeath", "no_portal"]
const WARNING_SPACING: float = 1.2
const WARNING_ROW := Vector3(0.0, 0.0, 40.0)
## The props, each "kind[:appearance]", or where that kind is not in data/props/rules.json (an older checkout, for a
## before picture) the second: three signposts and the trade signs of an inn, a smith, a general store and a guild.
const PROPS: Array[Array] = [["signpost"], ["signpost"], ["signpost"], ["sign_trade:tankard", "sign_inn"],
	["sign_trade:anvil", "sign_arms"], ["sign_trade:sack", "sign_goods"], ["sign_trade:warrior", ""]]
const SPACING: float = 1.8

## Whether `script` has a function `name` (an older SignKit has other ones).
static func has_static(script: GDScript, name: String) -> bool:
	for method: Dictionary in script.get_script_method_list():
		if str(method["name"]) == name:
			return true
	return false

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "")
	if out.is_empty():
		push_error("Give --out=")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(int(HeadlessWorld.argument("width", "1600")), int(HeadlessWorld.argument("height", "900")))
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("a9b3b4")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("c9ccc4")
	environment.environment.ambient_light_energy = 0.55
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-30.0), 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	ground.mesh = plane
	ground.material_override = MaterialLibrary.standard(Color("5d6446"), 0.95)
	stage.add_child(ground)
	# The warnings, in their own row.
	var kit: GDScript = load("res://src/runtime/bodies/sign_kit.gd") as GDScript
	var exits: GDScript = load("res://src/runtime/rooms/room_exits.gd") as GDScript
	var wx: float = -WARNING_SPACING * (WARNINGS.size() - 1) * 0.5
	for kind: String in WARNINGS:
		var sign: Node3D = null
		if kind == "death":
			sign = exits.call("death_post", ("gallery:" + kind).hash()) as Node3D
		elif has_static(kit, "warning_sign"):
			sign = kit.call("warning_sign", kind, ("gallery:" + kind).hash()) as Node3D
		elif has_static(kit, "road_sign") and kind in ["climb", "no_ride"]:
			sign = kit.call("road_sign", kind, ("gallery:" + kind).hash()) as Node3D
		if sign != null:
			sign.position = WARNING_ROW + Vector3(wx, 0.0, 0.0)
			stage.add_child(sign)
		wx += WARNING_SPACING
	var count: int = PROPS.size()
	var x: float = -SPACING * (count - 1) * 0.5
	var index: int = 0
	var names: Array[String] = []
	for choice: Array in PROPS:
		var name: String = str(choice[0])
		# The old trade signs (a kit emblem on the survival kit's post) by their old kinds, for a before picture.
		var old_trade: bool = name.begins_with("sign_trade") and not JSON.stringify(PropNames.kinds().get("sign_trade", {})).contains("trade_sign")
		if not PropNames.kinds().has(name.get_slice(":", 0)) or old_trade:
			name = str(choice[1]) if choice.size() > 1 else ""
		names.append(name.replace(":", "-") if not name.is_empty() else "none")
		if not name.is_empty():
			var group := Node3D.new()
			stage.add_child(group)
			var holder: Node3D = MapProps.place(group, PropNames.kinds()[name.get_slice(":", 0)], name.get_slice(":", 1) if name.contains(":") else "",
				{"position": Vector3(x, 0.0, 0.0), "yaw": 0.0, "index": index}, null)
			# Its front to the camera, as a sign beside a way faces the room.
			holder.rotation.y = 0.0
		x += SPACING
		index += 1
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	camera.fov = 60.0
	var shots: Dictionary = {
		"close": [Vector3(0.0, 1.7, 7.6), Vector3(0.0, 1.2, 0.0)],
		"play": [Vector3(0.0, 9.0, 13.0), Vector3(0.0, 0.8, 0.0)],
		"above": [Vector3(0.0, 30.0, 6.0), Vector3(0.0, 0.0, 0.0)],
	}
	for name: String in shots:
		camera.position = WARNING_ROW + shots[name][0] * Vector3(0.75, 0.85, 0.75)
		camera.look_at(WARNING_ROW + shots[name][1] * Vector3(1.0, 0.9, 1.0))
		for frame: int in range(6):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/warnings-%s.png" % [out, name])
	for i: int in range(WARNINGS.size()):
		var at: Vector3 = WARNING_ROW + Vector3(-WARNING_SPACING * (WARNINGS.size() - 1) * 0.5 + WARNING_SPACING * i, 0.0, 0.0)
		camera.position = at + Vector3(0.5, 1.35, 2.0)
		camera.look_at(at + Vector3(0.0, 1.05, 0.0))
		for frame: int in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/warning-%d-%s.png" % [out, i + 1, WARNINGS[i]])
	for name: String in shots:
		camera.position = shots[name][0]
		camera.look_at(shots[name][1])
		for frame: int in range(6):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/gallery-%s.png" % [out, name])
	# Each one close, from a little to its right, as one walking up to it sees it.
	for i: int in range(count):
		var at: float = -SPACING * (count - 1) * 0.5 + SPACING * i
		camera.position = Vector3(at + 1.1, 1.55, 2.3)
		camera.look_at(Vector3(at + 0.1, 1.25, 0.0))
		for frame: int in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/near-%d-%s.png" % [out, i + 1, names[i]])
	# Every trade sign's emblem (SignKit.EMBLEMS), where this checkout has them: a row at a time, face on, far off the rest.
	if JSON.stringify(PropNames.kinds().get("sign_trade", {})).contains("trade_sign"):
		var emblems: Array = kit.get_script_constant_map().get("EMBLEMS", [])
		var per_row: int = 7
		for row: int in range(ceili(emblems.size() / float(per_row))):
			var group := Node3D.new()
			group.position = Vector3(0.0, 0.0, -60.0 - row * 10.0)
			stage.add_child(group)
			var shown: int = mini(per_row, emblems.size() - row * per_row)
			for k: int in range(shown):
				MapProps.place(group, PropNames.kinds()["sign_trade"], str(emblems[row * per_row + k]),
					{"position": Vector3((k - (shown - 1) * 0.5) * 1.3 - 0.45, 0.0, 0.0), "yaw": 0.0}, null)
			camera.position = group.position + Vector3(0.0, 1.7, 4.6)
			camera.look_at(group.position + Vector3(0.0, 1.65, 0.0))
			for frame: int in range(4):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/emblems-%d.png" % [out, row + 1])
	print("sign_gallery_capture: pictures in %s" % out)
	quit(0)
