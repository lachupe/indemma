# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const STANDING_FRAMES: int = 10
const DELTA: float = 0.05
const TAMPERED := Vector3(7.0, 7.0, 7.0)
const TAMPERED_FACTOR: float = 0.1
const STAND_SCALE: float = 0.9
const FAR_AWAY := Vector3(60.0, 0.0, 0.0)
const DETAIL_SETTING: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY]

class CountingWord extends Node3D:
	var kind: StringName = LabelKinds.PLACES
	var asked: int = 0
	func _ready() -> void:
		add_to_group(LabelKinds.WORDS)
	func word_box(_camera: Camera3D) -> Rect2:
		asked += 1
		return Rect2()

var failed: bool = false
var window: MapWindow
var camera: Camera3D
var follow := DialFollow.new()
var focus := Vector3.ZERO
var third: bool = false
var counting := CountingWord.new()
var figure := Node3D.new()
var plate := Nameplate.new()
var exit_word: SteadyLabel
var holder := Node3D.new()
var landmark := Node3D.new()
var house := LocalSpaceRoot.new()

func run() -> void:
	var detail: Variant = ProjectSettings.get_setting(DETAIL_SETTING, null)
	await build()
	await settle_view()
	await quiet("a settled view")
	await camera_stops()
	await changes("a word's text changes", func() -> void: exit_word.text = "north-east", true, false)
	await changes("a figure moves", func() -> void: figure.global_position += Vector3(2.0, 0.0, 0.0), true, false)
	await changes("the player moves", func() -> void: focus += Vector3(3.0, 0.0, 0.0), true, true)
	figure.process_mode = Node.PROCESS_MODE_DISABLED
	await changes("a figure that no longer processes is hidden", func() -> void: figure.visible = false, true, false)
	figure.process_mode = Node.PROCESS_MODE_INHERIT
	await changes("the figure is shown again", func() -> void: figure.visible = true, true, false)
	await changes("a room arrives", wake_a_room, false, true)
	await changes("a room marks a prop for the dial", mark_another, false, true)
	third = true
	await settle_view()
	ProjectSettings.set_setting(DETAIL_SETTING, "near")
	await changes("the small-prop detail", change_detail, false, true)
	await changes("a kind's size setting", func() -> void: LabelKinds.set_size(LabelKinds.EXITS, &"large"), true, false)
	await changes("the dial's numbers", func() -> void: DistanceDial.use(window.catalogue, DistanceDial.with("saving", false)), false, true)
	ProjectSettings.set_setting(DETAIL_SETTING, detail)
	LabelKinds.load_settings({})
	LabelKinds.end_frame()
	print("Dial settled smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func change_detail() -> void:
	ProjectSettings.set_setting(DETAIL_SETTING, "far")
	await step()
	var dial: Dictionary = DistanceDial.numbers(window.catalogue)
	check_eq(LabelKinds.live.reaches.get(LabelKinds.EXITS), DistanceDial.label_reach(dial, LabelKinds.EXITS, camera.size),
		"the words take their new reach on the next frame")

func build() -> void:
	var map := MapCatalogue.new()
	for i: int in range(3):
		var exits: Dictionary = {}
		if i > 0: exits["west"] = str(i)
		if i < 2: exits["east"] = str(i + 2)
		LayoutOrder.add_room(map, str(i + 1), Vector3i(i, 0, 0), "FIELD", exits)
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	window = MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "2")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	focus = window.global_transform * window.center("2") + Vector3.UP * 0.8
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.0
	root.add_child(camera)
	camera.current = true
	camera.global_position = focus + Vector3(0.0, 30.0, 30.0)
	camera.look_at(focus)
	root.add_child(counting)
	root.add_child(figure)
	figure.global_position = focus
	figure.add_child(plate)
	plate.set_title("Orc")
	exit_word = SteadyLabel.make("north", focus + Vector3(1.5, 0.0, 0.0), Color.WHITE)
	root.add_child(exit_word)
	(window.views["2"] as Node3D).add_child(holder)
	DialRanks.thin(window.views["2"] as Node3D, holder, 1.0)
	var block := MeshInstance3D.new()
	block.mesh = BoxMesh.new()
	landmark.add_child(block)
	(window.views["2"] as Node3D).add_child(landmark)
	landmark.global_position = focus - FAR_AWAY
	DialRanks.mark_landmark(window.views["2"] as Node3D, landmark)
	stand_house()
	window.set_process(false)

func stand_house() -> void:
	house.entry = {"room": "1", "dir": "north"}
	house.space = &"dial-smoke-house"
	root.add_child(house)
	house.icon = PortalIcon.new()
	house.add_child(house.icon)
	var stood := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * STAND_SCALE), focus + FAR_AWAY)
	house.icon.transform = stood
	house.icon.set_meta(BuildingFront.STRUCTURE_META, [stood, Vector3.ZERO, 1.0, AABB(Vector3(-5.0, 0.0, -5.0), Vector3(10.0, 6.0, 10.0))])
	window.space_roots_drawn()[house.space] = house

func tamper() -> void:
	holder.scale = TAMPERED
	landmark.scale = TAMPERED
	var mark: Array = house.icon.get_meta(BuildingFront.STRUCTURE_META)
	mark[2] = TAMPERED_FACTOR
	house.icon.transform = BuildingFront.sized(mark, TAMPERED_FACTOR)

func sized_again() -> Dictionary:
	var mark: Array = house.icon.get_meta(BuildingFront.STRUCTURE_META)
	return {"prop": not holder.scale.is_equal_approx(TAMPERED), "landmark": not landmark.scale.is_equal_approx(TAMPERED),
		"building": not is_equal_approx(float(mark[2]), TAMPERED_FACTOR)}

func sizes() -> Array:
	var mark: Array = house.icon.get_meta(BuildingFront.STRUCTURE_META)
	return [holder.scale, landmark.scale, mark[2], house.icon.transform]

func put_back(stood: Array) -> void:
	var mark: Array = house.icon.get_meta(BuildingFront.STRUCTURE_META)
	holder.scale = stood[0]
	landmark.scale = stood[1]
	mark[2] = stood[2]
	house.icon.transform = stood[3]

func end_state() -> Array:
	var mark: Array = house.icon.get_meta(BuildingFront.STRUCTURE_META)
	return [LabelKinds.room(plate), LabelKinds.room(exit_word), LabelKinds.lift(plate), LabelKinds.lift(exit_word), plate.scale,
		exit_word.scale, plate.visible, holder.scale, landmark.scale, house.icon.transform, mark[2], LabelKinds.live.third,
		LabelKinds.live.reaches.duplicate(), ReadableSize.factor(camera, focus + FAR_AWAY)]

func as_a_full_pass(when: String) -> void:
	var stood: Array = end_state()
	LabelKinds.end_frame()
	follow = DialFollow.new()
	await settle_view()
	check_eq(stood, end_state(), "%s: everything stands where a full pass puts it" % when)

func step() -> void:
	follow.follow(window, focus, camera.size, false, third, camera, DELTA)
	await process_frame

func settle_view() -> void:
	for frame: int in range(30):
		await step()

func watch(frames: int) -> Dictionary:
	counting.asked = 0
	var rule: Callable = LabelKinds.live.held_at
	var counted: Variant = window.get_meta(DialFollow.COUNT_META, [])
	window.remove_meta(DialFollow.COUNT_META)
	var stood: Array = sizes()
	tamper()
	for frame: int in range(frames):
		await step()
	var seen: Dictionary = {"words": counting.asked, "held": sized_again(), "rule": LabelKinds.live.held_at != rule,
		"ranks": window.has_meta(DialFollow.COUNT_META)}
	if not window.has_meta(DialFollow.COUNT_META):
		window.set_meta(DialFollow.COUNT_META, counted)
	put_back(stood)
	return seen

func quiet(when: String) -> void:
	await settle_view()
	var seen: Dictionary = await watch(STANDING_FRAMES)
	check_eq(seen["words"], 0, "%s: words worked out in %d frames" % [when, STANDING_FRAMES])
	for what: String in seen["held"]:
		check(not seen["held"][what], "%s: the %s is not sized again" % [when, what])
	check(not seen["rule"], "%s: the frame and the held rule are not sent again" % when)
	check(not seen["ranks"], "%s: the ranks are not counted again" % when)

func changes(when: String, change: Callable, words: bool, held: bool) -> void:
	await settle_view()
	counting.asked = 0
	if held:
		tamper()
	await change.call()
	for frame: int in range(3):
		await step()
	if words:
		check(counting.asked > 0, "%s: the words are worked out" % when)
	if held:
		var again: Dictionary = sized_again()
		for what: String in again:
			check(again[what], "%s: the %s is sized" % [when, what])
	await settle_view()
	await as_a_full_pass(when)
	await quiet("after " + when)

func camera_stops() -> void:
	check(LabelKinds.room(exit_word) == 1.0, "near, the two words are clear of each other")
	counting.asked = 0
	for size: float in [35.0, 60.0, 90.0]:
		camera.size = size
		await step()
	check(counting.asked > 0, "a moving camera: the words are worked out")
	await settle_view()
	check(LabelKinds.room(exit_word) == 0.0, "the camera stopped: the exit's word under the name gives way (%s)" % str(end_state()))
	await as_a_full_pass("after the camera stopped")
	await quiet("after the camera stopped")

func wake_a_room() -> void:
	var view: MapRoomView = window.views["3"]
	window.resting_pool.rest(view)
	window.erase_view("3")
	window.resting_pool.wake("3")

func mark_another() -> void:
	var prop := Node3D.new()
	(window.views["1"] as Node3D).add_child(prop)
	DialRanks.thin(window.views["1"] as Node3D, prop, 1.0)
