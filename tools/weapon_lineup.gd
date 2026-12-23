extends SceneTree

# Stands one body holding every kind of weapon in a row, on guard, and under it the same row frozen
# mid-swing, and photographs it: the weapons' look, grip and size are checked by eye here.
#
#     tools/xvfb.sh -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#         --script tools/weapon_lineup.gd -- --body=hunter [--out=/path/to/dir] [--columns=sword,staff] [--close]
#
# --body is one of BODIES' keys, or "all". Each body writes weapon-lineup-<body>.png (in --out, by
# default tests/). A headless run never finishes a frame and cannot photograph.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")

## Name, model and height of each body tried.
const BODIES: Dictionary = {
	"hunter": ["res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb", 1.7],
	"footman": ["res://assets/creatures/meshy/Man_Soldier_Guard_Male_Meshy.glb", 1.75],
	"orc": ["res://assets/creatures/meshy/Orc_Warrior_Meshy.glb", 1.8],
	"hobbit": ["res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb", 1.05],
	"goblin": ["res://assets/creatures/meshy/Goblin_Warrior_Meshy.glb", 1.2],
	"troll": ["res://assets/creatures/meshy/Olog_Hai_Warrior_Meshy.glb", 2.9],
	"woman": ["res://assets/creatures/quaternius/people/Medieval_Woman.gltf", 1.65],
	# The two generated rangers (docs/current/assets-and-models.md, "Tripo"): Meshy's open hands against Tripo's, modelled closed round a grip.
	"ranger_meshy": ["res://assets/creatures/meshy/Ranger_Meshy.glb", 1.83],
	"ranger_tripo": ["res://assets/creatures/tripo/Ranger_Tripo.glb", 1.83],
	# The open hands trial (TODO A.18, 2026-10-09): a Meshy body as made against the same with tools/blender/close_fists.py.
	"meshy_open": ["res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb", 1.8],
	"meshy_fist": ["res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb", 1.8],
	# The finger rig trial (2026-10-22): Tripo's rig v3.0 on the Meshy man as made, and on a Tripo elf made open-handed.
	"man_fingers": ["res://assets/creatures/tripo/Man_Fingers_Tripo.glb", 1.8],
	"elf_fingers": ["res://assets/creatures/tripo/Noldo_Warden_Tripo.glb", 1.85],
}
## The columns: a label and what the figure holds, a MUME name, with a shield or nothing.
const COLUMNS: Array[Array] = [
	["dagger", "a black runed dagger", ""], ["sword", "an engraved broadsword", ""],
	["curved", "a scimitar", ""], ["rapier", "a rapier", ""],
	["greatsword", "a great warsword", ""], ["axe", "a mighty dwarven axe", ""],
	["greataxe", "a two-handed axe", ""], ["hammer", "an ornate steel-shafted warhammer", ""],
	["mace", "a mace", ""], ["flail", "a morningstar", ""], ["club", "a very large wooden club", ""],
	["staff", "a reinforced oak staff", ""], ["spear", "a broad spear", ""], ["polearm", "a halberd", ""],
	["bow", "an embellished longbow", ""], ["crossbow", "a crossbow", ""], ["whip", "a whip", ""],
	["shield", "a longsword", "a tower shield"], ["unarmed", "", ""],
]
## How far into the swing the lower row is frozen, as a share of its clip.
const SWING_AT: float = 0.4

## The columns photographed: all, or those named by --columns=sword,staff (drawn larger, fewer to a row).
var columns: Array[Array] = COLUMNS
## With --close, a second picture, weapon-lineup-<body>-hands.png: each figure close up at its weapon's grip (or its
## right hand, unarmed), as it stands.
var close: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var which: String = "hunter"
	var out: String = HeadlessWorld.scratch()
	which = HeadlessWorld.argument("body", which)
	out = HeadlessWorld.argument("out", out)
	close = close or HeadlessWorld.flag("close")
	if not HeadlessWorld.argument("columns").is_empty():
		var named: PackedStringArray = HeadlessWorld.list("columns")
		columns = []
		columns.assign(COLUMNS.filter(func(entry: Array) -> bool: return str(entry[0]) in named))
	var names: Array = BODIES.keys() if which == "all" else [which]
	for body: Variant in names:
		if not BODIES.has(body):
			printerr("no body " + str(body))
			continue
		await lineup(str(body), out)
	quit(0)

func lineup(body: String, out: String) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.1
	stage.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.46, 0.47, 0.44)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.74, 0.7)
	world.environment.ambient_light_energy = 0.6
	stage.add_child(world)
	var model: String = BODIES[body][0]
	var height: float = float(BODIES[body][1])
	var step: float = maxf(height * 0.75, 1.0)
	var drop: float = height * 1.45
	var views: Array[EntityView] = []
	var swinging: Array[EntityView] = []
	var per_band: int = ceili(columns.size() / 2.0)
	for row: int in range(4):
		var band: int = row / 2
		for column: int in range(per_band):
			var index: int = band * per_band + column
			if index >= columns.size():
				break
			var entry: Array = columns[index]
			var view := EntityView.new()
			stage.add_child(view)
			view.configure_creature({"model": model, "height": height}, "")
			view.position = Vector3(column * step, -row * drop, 0.0)
			view.rotation.y = deg_to_rad(-35.0)
			if str(entry[1]).is_empty():
				view.weapons.set_weapon("", false, true)
			else:
				view.weapons.set_weapon(str(entry[1]), WeaponKinds.two_handed_default(str(entry[1]),
					WeaponKinds.kind_of(str(entry[1]))))
			if not str(entry[2]).is_empty():
				view.weapons.set_shield(str(entry[2]))
			view.set_engaged(true)
			if row % 2 == 1:
				swinging.append(view)
			if row % 2 == 0:
				var label := Label3D.new()
				label.text = str(entry[0])
				label.pixel_size = 0.004 * height
				label.position = Vector3(0.0, height * 1.12, 0.0)
				label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				label.modulate = Color(0.1, 0.1, 0.1)
				label.outline_size = 0
				view.add_child(label)
			views.append(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var width: float = per_band * step
	camera.size = maxf(width * 1080.0 / 1920.0, drop * 4.0 + height * 0.1) * 1.02
	camera.position = Vector3(width * 0.5 - step * 0.5, height * 1.2 - drop * 2.0, 30.0)
	stage.add_child(camera)
	camera.current = true
	# Let the bodies settle into their guard, then freeze the lower row mid-swing.
	for _frame: int in range(40):
		await process_frame
	for view: EntityView in swinging:
		view.weapons.act_armed("swing", "")
	for _frame: int in range(3):
		await process_frame
	for view: EntityView in swinging:
		var player: AnimationPlayer = view.animator
		if player == null or player.current_animation.is_empty():
			continue
		var length: float = player.get_animation(player.current_animation).length
		player.seek(length * SWING_AT, true)
		player.pause()
	for _frame: int in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = "%s/weapon-lineup-%s.png" % [out, body]
	root.get_texture().get_image().save_png(path)
	print("wrote %s (%s)" % [path, ", ".join(swinging.map(func(view: EntityView) -> String:
		return "%s:%s" % [view.weapons.weapon_kind, view.actions.acting]))])
	if close:
		await hands(views, camera, height, "%s/weapon-lineup-%s-hands.png" % [out, body])
	stage.queue_free()
	await process_frame

## Each figure's right hand close up, in a row per row of the lineup, tiled into one picture at `path`.
func hands(views: Array[EntityView], camera: Camera3D, height: float, path: String) -> void:
	var tiles: Array[Image] = []
	camera.size = height * 0.4
	for view: EntityView in views:
		var at: Vector3 = view.global_position + Vector3.UP * height * 0.5
		for skeleton: Node in view.find_children("*", "Skeleton3D", true, false):
			var bone: int = (skeleton as Skeleton3D).find_bone("RightHand")
			if bone >= 0:
				at = (skeleton as Skeleton3D).global_transform * (skeleton as Skeleton3D).get_bone_global_pose(bone).origin
				break
		# Where the weapon is gripped, when one is held: the fist should be round it.
		for mount: Node in view.find_children("Worn_weapon", "BoneAttachment3D", true, false):
			if mount.get_child_count() > 0:
				at = (mount.get_child(0) as Node3D).global_position
		camera.position = Vector3(at.x, at.y, 30.0)
		for _frame: int in range(2):
			await process_frame
		await RenderingServer.frame_post_draw
		var shot: Image = root.get_texture().get_image()
		var side: int = shot.get_height()
		shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, 0, side, side))
		shot.resize(320, 320)
		tiles.append(shot)
	var across: int = ceili(columns.size() / 2.0)
	var sheet: Image = Image.create(320 * across, 320 * ceili(tiles.size() / float(across)), false, tiles[0].get_format())
	for i: int in range(tiles.size()):
		sheet.blit_rect(tiles[i], Rect2i(0, 0, 320, 320), Vector2i((i % across) * 320, (i / across) * 320))
	sheet.save_png(path)
	print("wrote " + path)
