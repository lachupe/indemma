# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const STANDING_FRAMES: int = 10
const DELTA: float = 0.05
const TAMPERED := Vector3(7.0, 7.0, 7.0)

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

func run() -> void:
	await build()
	await settle_view()
	await quiet("a settled view")
	await camera_stops()
	await changes("a word's text changes", func() -> void: exit_word.text = "north-east", true, false)
	await changes("a figure moves", func() -> void: figure.global_position += Vector3(2.0, 0.0, 0.0), true, false)
	await changes("a word leaves", func() -> void: figure.visible = false, true, false)
	await changes("a room arrives", wake_a_room, false, true)
	await changes("a room marks a prop for the dial", mark_another, false, true)
	third = true
	await settle_view()
	await changes("a kind's size setting", func() -> void: LabelKinds.set_size(LabelKinds.EXITS, &"large"), true, false)
	await changes("the dial's numbers", func() -> void: DistanceDial.use(window.catalogue, DistanceDial.with("saving", false)), false, true)
	LabelKinds.load_settings({})
	LabelKinds.end_frame()
	print("Dial settled smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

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

func step() -> void:
	follow.follow(window, focus, camera.size, false, third, camera, DELTA)
	await process_frame

func settle_view() -> void:
	for frame: int in range(30):
		await step()

func watch(frames: int) -> Dictionary:
	counting.asked = 0
	holder.scale = TAMPERED
	var rule: Callable = LabelKinds.live.held_at
	var counted: Variant = window.get_meta(DialFollow.COUNT_META, [])
	window.remove_meta(DialFollow.COUNT_META)
	for frame: int in range(frames):
		await step()
	var seen: Dictionary = {"words": counting.asked, "held": not holder.scale.is_equal_approx(TAMPERED),
		"rule": LabelKinds.live.held_at != rule, "ranks": window.has_meta(DialFollow.COUNT_META)}
	if not window.has_meta(DialFollow.COUNT_META):
		window.set_meta(DialFollow.COUNT_META, counted)
	holder.scale = Vector3.ONE
	return seen

func quiet(when: String) -> void:
	var seen: Dictionary = await watch(STANDING_FRAMES)
	check_eq(seen["words"], 0, "%s: words worked out in %d frames" % [when, STANDING_FRAMES])
	check(not seen["held"], "%s: the held sizes are not worked out again" % when)
	check(not seen["rule"], "%s: the frame and the held rule are not sent again" % when)
	check(not seen["ranks"], "%s: the ranks are not counted again" % when)

func changes(when: String, change: Callable, words: bool, held: bool) -> void:
	await settle_view()
	counting.asked = 0
	holder.scale = TAMPERED
	change.call()
	for frame: int in range(3):
		await step()
	if words:
		check(counting.asked > 0, "%s: the words are worked out" % when)
	if held:
		check(not holder.scale.is_equal_approx(TAMPERED), "%s: the held sizes are worked out" % when)
	holder.scale = Vector3.ONE
	await settle_view()
	await quiet("after " + when)

func laid_now() -> Array:
	return [LabelKinds.room(plate), LabelKinds.room(exit_word), LabelKinds.lift(plate), LabelKinds.lift(exit_word),
		plate.scale, exit_word.scale, plate.visible]

func camera_stops() -> void:
	check(LabelKinds.room(exit_word) == 1.0, "near, the two words are clear of each other")
	counting.asked = 0
	for size: float in [35.0, 60.0, 90.0]:
		camera.size = size
		await step()
	check(counting.asked > 0, "a moving camera: the words are worked out")
	await settle_view()
	var stood: Array = laid_now()
	check(LabelKinds.room(exit_word) == 0.0, "the camera stopped: the exit's word under the name gives way (%s)" % str(stood))
	var passer: SteadyLabel = SteadyLabel.make("passer", focus + Vector3(0.0, 0.0, 40.0), Color.WHITE)
	root.add_child(passer)
	await step()
	passer.queue_free()
	await settle_view()
	check_eq(laid_now(), stood, "the words stand where a full pass puts them")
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
