extends SceneTree

# Stands a few Meshy bodies up and runs Quaternius's animations on them.
#
#     ./run.sh --script tools/retarget_demo.gd                 # cycles the poses
#     ./run.sh --script tools/retarget_demo.gd -- --clip=Walk  # holds one
#     ./run.sh --script tools/retarget_demo.gd -- --capture    # one picture per pose
#     ./run.sh --headless --script tools/retarget_demo.gd -- --report
#
# MUME_POSES is the point of the exercise: which of the library's clips answers each thing
# MUME actually tells us about. Char.Vitals reports position as standing, fighting, sitting,
# resting, sleeping, stunned, incapacitated or dying, and the XML stream brackets each blow
# with hit, miss and avoid_damage -- so those are what a body has to be able to show.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
## Pose name, the clip that answers it, and whether it loops. Ordered roughly by how often
## MUME will ask for it.
const MUME_POSES: Array[Array] = [
	["standing", "Idle", true],
	["combat stance", "Sword_Idle", true],
	["walking", "Walk", true],
	["running", "Jog_Fwd", true],
	["fleeing", "Sprint", true],
	# Not Sword_Regular_A: that one is a diving lunge that ends face down, which reads as a
	# collapse rather than a blow.
	["attacking", "Sword_Attack", false],
	["attacking unarmed", "Punch_Cross", false],
	["bashing", "Push", false],
	["knocked back", "Hit_Knockback", false],
	# A stumble is a jolt (the same clip as a blow to the body), never the knockback.
	["stumbling", "Hit_Chest", false],
	["parrying", "Sword_Block", false],
	["dodging", "Roll", false],
	["hit in the head", "Hit_Head", false],
	["hit in the body", "Hit_Chest", false],
	["dying", "Death01", false],
	# The held poses are built from the library's own frames: see src/runtime/bodies/pose_library.gd.
	["sitting", "Pose_Sit", true],
	["resting", "Pose_Rest", true],
	["sleeping, bashed, down", "Pose_Lie", true],
	["kneeling", "Pose_Kneel", true],
	["riding", "Pose_Ride", true],
	["getting up", "LayToIdle", false],
	["sitting on a seat", "Sitting_Idle", true],
	["sneaking", "Crouch_Idle", true],
	["casting", "Spell_Double_Idle", true],
	["releasing a spell", "Spell_Double_Shoot", false],
	["swimming", "Swim_Idle", true],
	["climbing", "ClimbUp_1m", false],
	["carrying a light", "Idle_Torch", true],
	["picking something up", "PickUp_Table", false],
	["drinking", "Consume", false],
]

## Clips shown held on their first frame rather than played. None now: the lying pose that used
## to be LayToIdle's first frame is Pose_Lie, and LayToIdle itself is shown getting up.
const HELD_AT_START: PackedStringArray = []

const BODIES: PackedStringArray = [
	"res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb",
	"res://assets/creatures/meshy/players/Elf_Scout_Male_Meshy.glb",
	"res://assets/creatures/meshy/players/Dwarf_Warrior_Male_Meshy.glb",
	"res://assets/creatures/meshy/Orc_Shaman_Meshy.glb",
	"res://assets/creatures/meshy/Skeleton_Warrior_Meshy.glb",
]

var figures: Array[RetargetedBody] = []
var caption := Label.new()

func _initialize() -> void:
	call_deferred("run")

func capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run() -> void:
	var only: String = ""
	var capturing: bool = false
	var reporting: bool = false
	only = HeadlessWorld.argument("clip", only)
	capturing = capturing or HeadlessWorld.flag("capture")
	reporting = reporting or HeadlessWorld.flag("report")

	var stage := Node3D.new()
	root.add_child(stage)
	setup(stage)
	await process_frame

	if figures.is_empty():
		print("no bodies could be retargeted")
		quit(1)
		return

	print("retargeted %d of %d bodies; %d clips available" % [
		figures.size(), BODIES.size(), figures[0].clips().size()])
	var missing := PackedStringArray()
	for row: Array in MUME_POSES:
		if not figures[0].has_clip(str(row[1])):
			missing.append("%s (%s)" % [row[0], row[1]])
	if missing.is_empty():
		print("every MUME pose has a clip")
	else:
		print("no clip for: " + ", ".join(missing))
	if reporting:
		quit(0)
		return

	if not only.is_empty():
		show_pose(only, only, true)
		if capturing:
			await capture(HeadlessWorld.scratch().path_join("retarget-%s.png" % only.to_lower()))
			quit(0)
		return

	for row: Array in MUME_POSES:
		show_pose(str(row[0]), str(row[1]), bool(row[2]))
		if capturing:
			# Long enough for a looping clip to be somewhere recognisable rather than on its
			# first frame, and for a one-shot to have got to its point.
			for _frame: int in range(28):
				await process_frame
			await capture(HeadlessWorld.scratch().path_join("retarget-%s.png" % str(row[0]).replace(" ", "-")))
		else:
			for _frame: int in range(150):
				await process_frame
	if capturing:
		quit(0)

func setup(stage: Node3D) -> void:
	var lighting := MapLighting.new()
	lighting.warm_materials = func() -> Array[Material]: return WarmMaterials.made(ShaderCatalogue.spatial())
	stage.add_child(lighting)
	lighting.snap(SkyRule.OPEN)

	for index: int in range(BODIES.size()):
		var figure := RetargetedBody.new()
		stage.add_child(figure)
		if not figure.build(BODIES[index]):
			print("%s: %s" % [BODIES[index].get_file(), figure.failure])
			figure.queue_free()
			continue
		figure.position = Vector3((float(index) - float(BODIES.size() - 1) * 0.5) * 2.3, 0.0, 0.0)
		figures.append(figure)

	var camera := Camera3D.new()
	camera.fov = 38.0
	stage.add_child(camera)
	camera.position = Vector3(0.0, 2.1, 9.5)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.current = true

	var layer := CanvasLayer.new()
	caption.position = Vector2(16.0, 12.0)
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color(0.93, 0.92, 0.87))
	caption.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07))
	caption.add_theme_constant_override("outline_size", 6)
	layer.add_child(caption)
	stage.add_child(layer)

func show_pose(label: String, clip: String, loop: bool) -> void:
	caption.text = "%s — %s" % [label, clip]
	for figure: RetargetedBody in figures:
		if not figure.has_clip(clip):
			caption.text = "%s — %s (no clip)" % [label, clip]
			continue
		if clip in HELD_AT_START:
			figure.pose(clip, 0.0)
		else:
			figure.play(clip, loop)
