extends Node3D

# The animation lab (./animlab.sh, tools/animation_lab.gd; docs/current/animation-lab.md): any model we have, any clip
# of any pack, what it wields, an opponent, and a demo battle, on a bare floor under an orbit camera. Nothing of the
# game runs: no map, no MMapper, no profile. The demo studio (./demo.sh) stays the place to see mobs in rooms.
#
# The panel on the left edits one figure at a time (A, or B the opponent): its model (filtered by use in the game,
# source, rig and name), height, weapon and shield, and its pack, whose clips are listed with their lengths; a click
# plays one. Speed scales both figures and the battle. The camera: drag with the left or right button to turn, the
# wheel to come closer, the middle button to pan.

const LabModels = preload("res://tools/animlab/lab_models.gd")
const LabPacks = preload("res://tools/animlab/lab_packs.gd")
const LabFigure = preload("res://tools/animlab/lab_figure.gd")
const LabBattle = preload("res://tools/animlab/lab_battle.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")

const PANEL_WIDTH: float = 380.0
const FONT_SIZE: int = 13
const FLOOR: Color = Color(0.36, 0.34, 0.29)
const BACKGROUND: Color = Color(0.25, 0.26, 0.25)
## The figure a lab starts with, where it is installed (a Tripo finger body, else the first humanoid).
const FIRST_MODELS: PackedStringArray = ["Elf_Fingers_Tripo", "Man_Fingers_Tripo", "Man_Warrior_Male_Fists_Meshy"]

var models := LabModels.new()
var packs := LabPacks.new()
var battle := LabBattle.new()
var figures: Array[LabFigure] = []
## Per figure: its model entry, height, pack id, weapon, two-handed, shield.
var choices: Array[Dictionary] = [{}, {}]
var editing: int = 0
var speed: float = 1.0
var shown: Array[Dictionary] = []

var camera: Camera3D
var yaw: float = 0.5
var pitch: float = -0.25
var distance: float = 4.5
var focus: Vector3 = Vector3(0.0, 1.0, 0.0)
var dragging: int = 0

var ui: Dictionary[String, Control] = {}
var weapon_names: PackedStringArray = []
var shield_names: PackedStringArray = []
var pack_ids: PackedStringArray = []
var clip_names: PackedStringArray = []

func _ready() -> void:
	build_stage()
	for index: int in range(2):
		var figure := LabFigure.new()
		figure.name = "Figure" + ["A", "B"][index]
		add_child(figure)
		figures.append(figure)
	figures[1].visible = false
	battle.tree = get_tree()
	battle.report = func(line: String) -> void: note(line)
	models.scan()
	packs.load_table()
	build_panel()
	refresh_models()
	var first: Dictionary = {}
	for stem: String in FIRST_MODELS:
		first = model_named(stem)
		if not first.is_empty():
			break
	if first.is_empty():
		for entry: Dictionary in models.models:
			if str(entry["rig"]) == "humanoid":
				first = entry
				break
	for index: int in range(2):
		if not first.is_empty():
			choose_model(index, first)
	note("%d models (%d used in the game), %d packs" % [models.models.size(),
		models.models.filter(func(entry: Dictionary) -> bool: return not (entry["uses"] as Array).is_empty()).size(),
		packs.packs.size()])

func model_named(stem: String) -> Dictionary:
	for entry: Dictionary in models.models:
		if str(entry["stem"]) == stem:
			return entry
	return {}

# -- Stage ------------------------------------------------------------------------------------------------------------

func build_stage() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = BACKGROUND
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.78, 0.76, 0.72)
	world.environment.ambient_light_energy = 0.55
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	ground.mesh = plane
	ground.material_override = MaterialLibrary.standard(FLOOR, 0.95)
	add_child(ground)
	# A faint ring a metre round the centre, to judge distance by.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.99
	torus.outer_radius = 1.01
	ring.mesh = torus
	ring.scale = Vector3(1.0, 0.01, 1.0)
	ring.material_override = MaterialLibrary.standard(FLOOR.lightened(0.15), 1.0, MaterialLibrary.UNSHADED)
	add_child(ring)
	camera = Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	camera.current = true
	place_camera()

func place_camera() -> void:
	var offset := Vector3(0.0, 0.0, distance).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	camera.position = focus + offset
	camera.look_at(focus, Vector3.UP)
	# The figures in the middle of what the panel leaves free.
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x > PANEL_WIDTH:
		var half_height: float = distance * tan(deg_to_rad(camera.fov) * 0.5)
		camera.h_offset = -PANEL_WIDTH / view.x * half_height * view.x / view.y

func _process(delta: float) -> void:
	var wanted := Vector3.ZERO
	var count: int = 0
	for figure: LabFigure in figures:
		if figure.visible and figure.body != null:
			wanted += figure.chest()
			count += 1
	if count > 0:
		focus = focus.lerp(wanted / count, minf(delta * 4.0, 1.0))
		place_camera()
	var figure: LabFigure = figures[editing]
	if ui.has("time") and figure.player != null and not figure.clip.is_empty() and figure.player.has_animation(figure.clip):
		(ui["time"] as Label).text = "%s  %.2f / %.2f s" % [figure.clip.get_slice("/", 1) if "/" in figure.clip
			else figure.clip, figure.player.current_animation_position if figure.player.is_playing() else
			figure.player.get_animation(figure.clip).length, figure.player.get_animation(figure.clip).length]

func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.position.x < PANEL_WIDTH:
			return
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			distance = maxf(distance * 0.9, 0.6)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			distance = minf(distance * 1.1, 30.0)
		elif button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			dragging = button.button_index if button.pressed else 0
		place_camera()
	var motion := event as InputEventMouseMotion
	if motion != null and dragging != 0:
		if dragging == MOUSE_BUTTON_MIDDLE:
			var right: Vector3 = camera.global_basis.x
			var up: Vector3 = camera.global_basis.y
			focus += (-right * motion.relative.x + up * motion.relative.y) * distance * 0.0015
		else:
			yaw -= motion.relative.x * 0.008
			pitch = clampf(pitch - motion.relative.y * 0.006, -1.4, 0.3)
		place_camera()

# -- Panel ------------------------------------------------------------------------------------------------------------

func build_panel() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := PanelContainer.new()
	back.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	back.offset_right = PANEL_WIDTH
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE
	back.theme = theme
	layer.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	back.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var who := option(box, "editing", ["A: the figure", "B: the opponent"], func(index: int) -> void: edit(index))
	who.tooltip_text = "Which figure the panel below sets"
	var show_b := CheckBox.new()
	show_b.text = "Show the opponent"
	show_b.toggled.connect(func(on: bool) -> void:
		battle.stop()
		figures[1].visible = on
		if on:
			stand_apart()
		else:
			figures[0].position = Vector3.ZERO)
	box.add_child(show_b)
	ui["show_b"] = show_b

	heading(box, "Model")
	var search := LineEdit.new()
	search.placeholder_text = "Name or use (orc, player elf, named gandalf)"
	search.text_changed.connect(func(_text: String) -> void: refresh_models())
	box.add_child(search)
	ui["search"] = search
	var filters := HBoxContainer.new()
	box.add_child(filters)
	option(filters, "game", ["All", "In the game", "Not in the game"], func(_i: int) -> void: refresh_models())
	var sources: Array = ["Any source"]
	sources.append_array(Array(models.sources()))
	option(filters, "source", sources, func(_i: int) -> void: refresh_models())
	option(filters, "rig", ["Any rig", "Humanoid", "With fingers", "Own rig"], func(_i: int) -> void: refresh_models())
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(0.0, 190.0)
	list.item_selected.connect(func(index: int) -> void: choose_model(editing, shown[index]))
	box.add_child(list)
	ui["models"] = list
	var size_row := HBoxContainer.new()
	box.add_child(size_row)
	var size_label := Label.new()
	size_label.text = "Height (m)"
	size_row.add_child(size_label)
	var tall := SpinBox.new()
	tall.min_value = 0.2
	tall.max_value = 12.0
	tall.step = 0.05
	tall.value = 1.8
	tall.value_changed.connect(func(value: float) -> void:
		if not choices[editing].is_empty() and absf(float(choices[editing]["height"]) - value) > 0.001:
			choices[editing]["height"] = value
			rebuild(editing))
	size_row.add_child(tall)
	ui["height"] = tall

	heading(box, "Wields")
	var weapons: Array = ["Nothing"]
	weapon_names = [""]
	var examples: Dictionary = WeaponKinds.examples()
	for kind: String in examples:
		if kind in ["shield", "light"]:
			continue
		for name: String in examples[kind]:
			weapons.append("%s: %s" % [kind, name])
			weapon_names.append(name)
	option(box, "weapon", weapons, func(_i: int) -> void: rearm())
	var both := CheckBox.new()
	both.text = "In both hands"
	both.toggled.connect(func(_on: bool) -> void: rearm())
	box.add_child(both)
	ui["both"] = both
	var shields: Array = ["No shield"]
	shield_names = [""]
	for name: String in examples.get("shield", []):
		shields.append(name)
		shield_names.append(name)
	option(box, "shield", shields, func(_i: int) -> void: rearm())

	heading(box, "Animation")
	option(box, "pack", [], func(index: int) -> void: choose_pack(editing, pack_ids[index]))
	var clips := ItemList.new()
	clips.custom_minimum_size = Vector2(0.0, 230.0)
	clips.item_selected.connect(func(index: int) -> void: play_clip(clip_names[index]))
	box.add_child(clips)
	ui["clips"] = clips
	var loop := CheckBox.new()
	loop.text = "Loop"
	loop.button_pressed = true
	box.add_child(loop)
	ui["loop"] = loop
	var time := Label.new()
	box.add_child(time)
	ui["time"] = time
	var speed_row := HBoxContainer.new()
	box.add_child(speed_row)
	var speed_label := Label.new()
	speed_label.text = "Speed 1.00x"
	speed_label.custom_minimum_size = Vector2(90.0, 0.0)
	speed_row.add_child(speed_label)
	var slider := HSlider.new()
	slider.min_value = 0.1
	slider.max_value = 2.5
	slider.step = 0.05
	slider.value = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float) -> void:
		speed = value
		speed_label.text = "Speed %.2fx" % value
		for figure: LabFigure in figures:
			figure.set_speed(value))
	speed_row.add_child(slider)
	ui["speed"] = slider

	heading(box, "Demo battle")
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	var fight := Button.new()
	fight.text = "Fight"
	fight.pressed.connect(start_battle)
	buttons.add_child(fight)
	var reset := Button.new()
	reset.text = "Reset"
	reset.pressed.connect(reset_battle)
	buttons.add_child(reset)
	var lines := RichTextLabel.new()
	lines.custom_minimum_size = Vector2(0.0, 200.0)
	lines.scroll_following = true
	lines.selection_enabled = true
	box.add_child(lines)
	ui["log"] = lines

func heading(box: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.66))
	box.add_child(label)

func option(box: Container, key: String, items: Array, chosen: Callable) -> OptionButton:
	var button := OptionButton.new()
	button.fit_to_longest_item = false
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	for item: Variant in items:
		button.add_item(str(item))
	button.item_selected.connect(chosen)
	box.add_child(button)
	ui[key] = button
	return button

func note(line: String) -> void:
	print("animation_lab: " + line)
	if ui.has("log"):
		(ui["log"] as RichTextLabel).add_text(line + "\n")

func refresh_models() -> void:
	var game: String = ["", "used", "unused"][(ui["game"] as OptionButton).selected]
	var source_button: OptionButton = ui["source"]
	var source: String = "" if source_button.selected <= 0 else source_button.get_item_text(source_button.selected)
	var rig: String = ["", "humanoid", "fingers", "own"][(ui["rig"] as OptionButton).selected]
	shown = models.filtered((ui["search"] as LineEdit).text, game, source, rig)
	var list: ItemList = ui["models"]
	list.clear()
	for entry: Dictionary in shown:
		var index: int = list.add_item(LabModels.label(entry))
		list.set_item_tooltip(index, str(entry["path"]))
		if entry == choices[editing].get("model", {}):
			list.select(index)

## Shows figure `index`'s choices in the panel.
func edit(index: int) -> void:
	editing = index
	if index == 1 and not figures[1].visible:
		(ui["show_b"] as CheckBox).button_pressed = true
	var choice: Dictionary = choices[index]
	(ui["editing"] as OptionButton).select(index)
	(ui["height"] as SpinBox).set_value_no_signal(float(choice.get("height", 1.8)))
	(ui["weapon"] as OptionButton).select(maxi(weapon_names.find(str(choice.get("weapon", ""))), 0))
	(ui["both"] as CheckBox).set_pressed_no_signal(bool(choice.get("both", false)))
	(ui["shield"] as OptionButton).select(maxi(shield_names.find(str(choice.get("shield", ""))), 0))
	refresh_models()
	refresh_packs()

## Puts `entry` on figure `index`, at the game's height for it (else a humanoid's 1.8 m, or the model's own size).
func choose_model(index: int, entry: Dictionary) -> void:
	var choice: Dictionary = choices[index]
	choice["model"] = entry
	var height: float = float(entry.get("height", 0.0))
	choice["height"] = height if height > 0.0 else (1.8 if str(entry["rig"]) == "humanoid" else 1.0)
	var pack: Dictionary = packs.entry(str(choice.get("pack", "")))
	if pack.is_empty() or not packs.fits(pack, entry):
		choice["pack"] = first_pack(entry)
	rebuild(index)
	if index == editing:
		(ui["height"] as SpinBox).set_value_no_signal(float(choice["height"]))
		refresh_packs()

func first_pack(entry: Dictionary) -> String:
	for pack: Dictionary in packs.packs:
		if packs.fits(pack, entry) and (str(pack["kind"]) != "game" or str(pack["id"]) == "game"):
			return str(pack["id"])
	return ""

## Builds figure `index` afresh from its choices: through the retarget for a humanoid pack, as it is otherwise.
func rebuild(index: int) -> void:
	var choice: Dictionary = choices[index]
	if not choice.has("model"):
		return
	battle.stop()
	var figure: LabFigure = figures[index]
	var pack: Dictionary = packs.entry(str(choice.get("pack", "")))
	var at: Transform3D = figure.transform
	if not figure.build(choice["model"], float(choice["height"]), LabPacks.retargeted(pack)):
		note("%s: %s" % [choice["model"]["stem"], figure.failure])
		return
	figure.transform = at
	if index == 0 and not figures[1].visible:
		figure.position = Vector3.ZERO
	figure.set_speed(speed)
	figure.arm(str(choice.get("weapon", "")), bool(choice.get("both", false)), str(choice.get("shield", "")))
	var names: PackedStringArray = packs.prepare(pack, figure.player, figure.skeleton_path())
	var guard: String = LabBattle.pick("guard", names, PackedStringArray(), LabBattle.wielding(figure))
	if not guard.is_empty():
		figure.play(guard, true)
	note("%s: %s, %.2f m, %s%s" % ["AB"[index], choice["model"]["stem"], float(choice["height"]),
		"retargeted" if figure.retarget else "its own rig", ", fingers" if bool(choice["model"]["fingers"]) else ""])
	if index == editing:
		refresh_clips()

func refresh_packs() -> void:
	var button: OptionButton = ui["pack"]
	button.clear()
	pack_ids = []
	var choice: Dictionary = choices[editing]
	var entry: Dictionary = choice.get("model", {})
	for pack: Dictionary in packs.packs:
		if entry.is_empty() or not packs.fits(pack, entry):
			continue
		button.add_item(str(pack.get("title", pack["id"])))
		pack_ids.append(str(pack["id"]))
		if str(pack["id"]) == str(choice.get("pack", "")):
			button.select(pack_ids.size() - 1)
	refresh_clips()

func choose_pack(index: int, id: String) -> void:
	var choice: Dictionary = choices[index]
	var before: Dictionary = packs.entry(str(choice.get("pack", "")))
	choice["pack"] = id
	var pack: Dictionary = packs.entry(id)
	if LabPacks.retargeted(pack) != figures[index].retarget or before.is_empty():
		rebuild(index)
	else:
		packs.prepare(pack, figures[index].player, figures[index].skeleton_path())
		refresh_clips()

func refresh_clips() -> void:
	var list: ItemList = ui["clips"]
	list.clear()
	var figure: LabFigure = figures[editing]
	var pack: Dictionary = packs.entry(str(choices[editing].get("pack", "")))
	clip_names = packs.prepare(pack, figure.player, figure.skeleton_path()) if figure.player != null and not pack.is_empty() \
		else PackedStringArray()
	for name: String in clip_names:
		list.add_item(LabPacks.clip_label(figure.player, name))

func play_clip(name: String) -> void:
	battle.stop()
	var figure: LabFigure = figures[editing]
	var length: float = figure.play(name, (ui["loop"] as CheckBox).button_pressed)
	note("%s plays %s (%.2f s)" % ["AB"[editing], name, length])

func rearm() -> void:
	var choice: Dictionary = choices[editing]
	choice["weapon"] = weapon_names[maxi((ui["weapon"] as OptionButton).selected, 0)]
	choice["both"] = (ui["both"] as CheckBox).button_pressed
	choice["shield"] = shield_names[maxi((ui["shield"] as OptionButton).selected, 0)]
	figures[editing].arm(str(choice["weapon"]), bool(choice["both"]), str(choice["shield"]))

## The names a figure's battle picks from: its pack's, then the game library's (a retargeted figure has it).
func battle_names(index: int) -> Array[PackedStringArray]:
	var figure: LabFigure = figures[index]
	var pack: Dictionary = packs.entry(str(choices[index].get("pack", "")))
	var names: PackedStringArray = packs.prepare(pack, figure.player, figure.skeleton_path()) if figure.player != null \
		else PackedStringArray()
	var fallback: PackedStringArray = []
	if figure.retarget and figure.player != null:
		fallback = figure.player.get_animation_library(&"").get_animation_list()
	return [names, fallback]

func start_battle() -> void:
	if figures[0].body == null:
		return
	if not figures[1].visible or figures[1].body == null:
		(ui["show_b"] as CheckBox).button_pressed = true
	var a: Array[PackedStringArray] = battle_names(0)
	var b: Array[PackedStringArray] = battle_names(1)
	await battle.run(figures[0], figures[1], a[0], b[0], a[1], b[1], speed)

func reset_battle() -> void:
	battle.stop()
	for index: int in range(2):
		if figures[index].body != null:
			rebuild(index)
	if figures[1].visible:
		stand_apart()
	note("-- reset")

## The two figures apart, facing each other, on guard.
func stand_apart() -> void:
	if figures[1].body == null and choices[0].has("model"):
		choose_model(1, choices[0]["model"])
	var a: Array[PackedStringArray] = battle_names(0)
	var b: Array[PackedStringArray] = battle_names(1)
	battle.stand(figures[0], figures[1], a[0], b[0], a[1], b[1])
