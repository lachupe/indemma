extends SceneTree

# The animation lab (docs/current/animation-lab.md): any model we have, any clip of any animation pack, a weapon, an
# opponent and a demo battle, on a bare floor. No map, MMapper or profile. ./animlab.sh starts it; the arguments
# choose what it opens with:
#
#   ./animlab.sh [--model=Elf_Fingers_Tripo] [--opponent=Orc_Warrior_Meshy] [--pack=kevin_melee] [--clip="M Attack1H01"]
#                [--weapon="engraved broadsword"] [--both] [--fight]
#
# Off-screen pictures, under xvfb (nothing opens on the screen): --capture=DIR writes lab-<n>.png every --every=0.5
# seconds of a clip or a fight (--fight), then quits.
#
#   tools/xvfb.sh -s "-screen 0 1600x900x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#     --script tools/animation_lab.gd -- --capture=/tmp/lab --model=Elf_Fingers_Tripo --pack=kevin_melee --fight

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Lab = preload("res://tools/animlab/lab.gd")
const LabFigure = preload("res://tools/animlab/lab_figure.gd")

var lab: Lab

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	root.title = "Indemma animation lab"
	lab = Lab.new()
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var opponent: Dictionary = lab.model_named(HeadlessWorld.argument("opponent", "", "yes"))
	var model: Dictionary = lab.model_named(HeadlessWorld.argument("model", "", "yes"))
	if not model.is_empty():
		lab.choose_model(0, model)
	if not opponent.is_empty():
		lab.choose_model(1, opponent)
	var pack: String = HeadlessWorld.argument("pack", "", "yes")
	for index: int in range(2):
		if not pack.is_empty() and lab.packs.fits(lab.packs.entry(pack), lab.choices[index].get("model", {})):
			lab.choose_pack(index, pack)
		var weapon: String = HeadlessWorld.argument("weapon", "", "yes")
		if not weapon.is_empty():
			lab.choices[index]["weapon"] = weapon
			lab.choices[index]["both"] = HeadlessWorld.argument("both", "", "yes") == "yes"
			lab.figures[index].arm(weapon, HeadlessWorld.argument("both", "", "yes") == "yes", "")
	lab.edit(0)
	if not opponent.is_empty() or HeadlessWorld.argument("fight", "", "yes") == "yes":
		(lab.ui["show_b"] as CheckBox).button_pressed = true
	var clip: String = HeadlessWorld.argument("clip", "", "yes")
	if not clip.is_empty():
		var name: String = clip if clip in lab.clip_names else "%s/%s" % [lab.choices[0].get("pack", ""), clip]
		lab.play_clip(name)
	var capture: String = HeadlessWorld.argument("capture", "", "yes")
	if HeadlessWorld.argument("fight", "", "yes") == "yes":
		lab.start_battle()
	if not capture.is_empty():
		await take_pictures(capture, float(HeadlessWorld.argument("every", "0.5", "yes")))
		quit(0)

## Pictures every `every` seconds until the fight is over (or for one run of the clip, at least 2 s).
func take_pictures(folder: String, every: float) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var shot: int = 0
	var figure: LabFigure = lab.figures[0]
	var length: float = 2.0
	if figure.player != null and not figure.clip.is_empty():
		length = maxf(figure.player.get_animation(figure.clip).length / lab.speed, 2.0)
	var ends: float = Time.get_ticks_msec() / 1000.0 + length
	while shot < 120:
		await RenderingServer.frame_post_draw
		var path: String = "%s/lab-%03d.png" % [folder, shot]
		root.get_texture().get_image().save_png(path)
		shot += 1
		var now: float = Time.get_ticks_msec() / 1000.0
		if not lab.battle.running and now > ends:
			break
		await create_timer(every).timeout
	print("animation_lab: %d pictures in %s" % [shot, folder])
