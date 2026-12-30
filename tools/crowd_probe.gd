# ticket: 8.12
extends SceneTree

# A timing probe of the room's crowd (TODO 8.12, "its cost in a room of 30"): what RoomOccupants costs to lay a
# room out, and what a crowd costs each frame. It prints one `CROWD key=value` line per measure: `*_usec` as
# "median/least" microseconds over several repeats, `*_ms_*` milliseconds; archive: perf/crowd-2026-10-01.md (git tag docs-archive-2026-10-21) has a
# run's numbers.
#
#   timeout -k 30 900 ./run.sh --headless --script tools/crowd_probe.gd
#
# Headless, a made-up room as tests/combat_smoke.gd's crowd checks build it (a RoomChars and a RoomOccupants in the
# tree, a floor of sixteen, the player three in from its south side): for 5, 12, 30 and 60 in the room, of several
# kinds, a fifth of them fighting (RoomOccupants draws at most DRAWN_MOST) --
#   spots_usec            floor_spots() alone;
#   set_viewer_usec       set_viewer(): the spots, the layout afresh, and everyone put in their place;
#   relayout_kept_usec    relayout() with every place kept (what an Update costs when nobody moves);
#   relayout_fresh_usec   relayout() after forget_places() (every group's spot found again);
#   relay_view_usec       relay_view(), the map and the eyes in turn;
#   group_centre_usec, nearest_free_usec   one call of each on the floor as it stands;
# at 30: add_usec and remove_usec (Room.Chars.Add and Remove, the body left to a later frame), add_body_usec (the
# same with the body built in the call), fight_on_usec and fight_off_usec (Room.Chars.Update `fighting`); and the
# frame: frame_usec_* over 300 frames with nobody, 30 standing and 30 with 6 fighting, the crowd's own _process
# (occupants_process_usec) and its figures' (figures_process_usec, every EntityView._process called once more).
# `places_*` and `story_places` are where everyone stands, as numbers to compare between two commits.
#
# Off screen (a virtual display, never the user's screen), the demo studio's indoor stage with 0, 12 and 30 figures,
# on the map and from the eyes, over 300 frames (render_<view>_<n>_*): the frame's wall time (frame_ms), the part of
# it before the renderer takes over (update_ms: the scripts, the animation), the renderer's call (draw_call_ms, which
# under a virtual display is mostly the picture handed over to it), the renderer's measured CPU and GPU time and the
# draw calls:
#
#   env -u WAYLAND_DISPLAY XDG_DATA_HOME=<dir> timeout -k 30 900 tools/xvfb.sh -s "-screen 0 1280x800x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --script tools/crowd_probe.gd
#
# The machine is usually shared: compare medians of several runs, and counts before times.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DemoStudioScript = preload("res://src/runtime/demo/demo_studio.gd")

const KINDS: Array[String] = ["an orc", "a hungry warg", "a soldier", "a dwarf", "a hobbit", "a crebain", "a troll",
	"a mountain goat"]
const NORTH := Vector3(0.0, 0.0, -1.0)
const VIEWER := Vector3(0.0, 0.0, 5.0)
const FLOOR := Rect2(-8.0, -8.0, 16.0, 16.0)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = 0
	var figures: String = ""
	figures = HeadlessWorld.argument("figures", figures)
	_kind = HeadlessWorld.argument("kind", _kind)
	_model = HeadlessWorld.argument("model", _model)
	_warm = HeadlessWorld.argument("warm", _warm)
	_zone = HeadlessWorld.argument("zone", _zone)
	if not figures.is_empty():
		# The figures' own cost (TODO P.5; archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)): see "The figures" below.
		match figures:
			"first": await figures_first()
			"frame": await figures_frame()
			"arrive": await figures_arrive()
			"zone": await figures_zone()
			"draws": await figures_draws()
			"parts": await figures_parts()
			"split": await figures_split()
			"event": await figures_event()
			"steps": await figures_steps()
			"who": await figures_who()
			"burst": await figures_burst()
			"limits": await limits()
			"over": await over()
			"decks": await decks()
		quit(0)
		return
	if DisplayServer.get_name() == "headless":
		for count: int in [5, 12, 30, 60]:
			await layout_costs(count)
		await event_costs()
		await story()
		await frame_costs()
	else:
		await rendered()
	quit(0)

func say(key: String, value: Variant) -> void:
	print("CROWD %s=%s" % [key, str(value)])

static func median(values: Array[float]) -> float:
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0

static func percentile(values: Array[float], share: float) -> float:
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * share))] if not sorted.is_empty() else 0.0

## The median time of `work` over `repeats` calls and the least, in microseconds, as "median/least" (the least is
## the steadier of the two on a machine that is doing other things); `before` runs ahead of each, untimed.
func timed(repeats: int, work: Callable, before: Callable = Callable()) -> String:
	var times: Array[float] = []
	for index: int in range(repeats):
		if before.is_valid():
			before.call()
		var at: int = Time.get_ticks_usec()
		work.call()
		times.append(float(Time.get_ticks_usec() - at))
	return both(times)

static func both(times: Array[float]) -> String:
	return "%d/%d" % [int(median(times)), int(times.min())]

## Room.Chars' entries for `count` in the room, of several kinds in runs, the first `fighting` of them fighting: in
## pairs, but for the last two, who fight the player.
static func entries(count: int, fighting: int) -> Array:
	var list: Array = []
	for index: int in range(count):
		var entry: Dictionary = {"id": index + 10, "name": KINDS[index * KINDS.size() / maxi(count, KINDS.size())],
			"type": "npc", "position": "standing"}
		if index < fighting:
			if index >= fighting - 2 and fighting >= 4:
				entry["fighting"] = "you"
			else:
				entry["fighting"] = (index + 1 if index % 2 == 0 else index - 1) + 10
		list.append(entry)
	return list

## A made-up room of `count`, laid out; its bodies built over the frames it takes.
func room(count: int, fighting: int, most: int = RoomOccupants.DRAWN_MOST) -> RoomOccupants:
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.drawn_most = most
	occupants.set_viewer(VIEWER, NORTH, true, FLOOR, [], NORTH, false)
	chars.apply_set(entries(count, fighting))
	var waited: int = 0
	while not occupants._unbodied.is_empty() and waited < 600:
		await process_frame
		waited += 1
	for frame: int in range(10):
		await process_frame
	return occupants

func close(occupants: RoomOccupants) -> void:
	var chars: RoomChars = occupants.chars
	occupants.queue_free()
	await process_frame
	await process_frame
	chars.free()

const LIMITS: Array[int] = [36, 52]
const ROUNDS: int = 10

func limits() -> void:
	if DisplayServer.get_name() != "headless":
		await rendered([0, 36, 52, 36, 52] as Array[int])
		return
	for turn: int in range(ROUNDS):
		for most: int in LIMITS:
			await layout_costs(most, "r%d_" % turn, most)
			var occupants: RoomOccupants = await room(most, 6, most)
			await create_timer(RoomOccupants.WALK_MOST + 0.5).timeout
			say("r%d_n%d_frame_usec" % [turn, most], await frames_median(300))
			await close(occupants)

const OVER_PAIRS: int = 30

static func mounted(pairs: int) -> Array:
	var list: Array = []
	for index: int in range(pairs):
		list.append({"id": 100 + index, "name": "*an Orc*", "type": "enemy", "position": "riding",
			"desc": "*an Orc* is here, riding a hungry warg."})
	for index: int in range(pairs):
		list.append({"id": 200 + index, "name": "a hungry warg", "type": "npc", "position": "standing",
			"desc": "A hungry warg is standing here, ridden by *an Orc*."})
	return list

func over() -> void:
	var occupants: RoomOccupants = await room(1, 0)
	var chars: RoomChars = occupants.chars
	chars.apply_set(mounted(OVER_PAIRS))
	for frame: int in range(120):
		await process_frame
	var tag: String = "over%d_" % (OVER_PAIRS * 2)
	say(tag + "figures", occupants.views.size())
	say(tag + "pairs", chars.mount_pairs().size())
	say(tag + "mount_pairs_usec", timed(60, func() -> void: chars.mount_pairs()))
	say(tag + "settle_usec", timed(60, func() -> void: RoomOccupantsDrawn.settle(occupants)))
	var hit: Array[float] = []
	var add: Array[float] = []
	var remove: Array[float] = []
	for index: int in range(40):
		var at: int = Time.get_ticks_usec()
		chars.apply_update({"id": 110, "fighting": 111 + index % 2})
		hit.append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		chars.apply_add({"id": 900 + index, "name": "an orc", "type": "npc", "position": "standing"})
		add.append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		chars.apply_remove(900 + index)
		remove.append(float(Time.get_ticks_usec() - at))
		await process_frame
	say(tag + "update_usec", both(hit))
	say(tag + "add_usec", both(add))
	say(tag + "remove_usec", both(remove))
	await close(occupants)

const DECKS: Dictionary[String, Rect2] = {"open": FLOOR, "deck20": Rect2(-1.0, -8.0, 2.0, 16.0), "deck14": Rect2(-0.7, -8.0, 1.4, 16.0)}
const ACTS: Array[String] = ["standing", "pairs", "on_player"]

static func acting(count: int, act: String) -> Array:
	var list := entries(count, count / 2 * 2 if act == "pairs" else 0)
	if act == "on_player":
		for entry: Dictionary in list:
			entry["fighting"] = "you"
	return list

func decks() -> void:
	for count: int in [26, 52]:
		var occupants: RoomOccupants = await room(count, 0)
		occupants.bodies_per_frame = 0
		for act: String in ACTS:
			occupants.chars.apply_set(acting(count, act))
			for deck: String in DECKS:
				deck_costs(occupants, "%s_n%d_%s_" % [deck, count, act], DECKS[deck])
		await close(occupants)

func deck_costs(occupants: RoomOccupants, tag: String, deck: Rect2) -> void:
	var chars: RoomChars = occupants.chars
	for from_eyes: bool in [false, true]:
		var view: String = tag + ("eyes_" if from_eyes else "map_")
		say(view + "set_viewer_usec", timed(7, func() -> void:
			occupants.set_viewer(VIEWER, NORTH, true, deck, [], NORTH, from_eyes)))
		say(view + "relayout_usec", timed(7, func() -> void: occupants.relayout(false)))
		say(view + "stood", stood(occupants, deck))
	var adds: Array[float] = []
	var removes: Array[float] = []
	var last := chars.occupants[chars.order[-1]].duplicate()
	for index: int in range(7):
		var at: int = Time.get_ticks_usec()
		chars.apply_remove(int(last["id"]))
		removes.append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		chars.apply_add(last)
		adds.append(float(Time.get_ticks_usec() - at))
	say(tag + "remove_usec", both(removes))
	say(tag + "add_usec", both(adds))

static func stood(occupants: RoomOccupants, deck: Rect2) -> String:
	var at: Array[Vector3] = [occupants.viewer]
	var off: int = 0
	for id: int in occupants.views:
		var point: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		off += 0 if deck.has_point(Vector2(point.x, point.z)) else 1
		at.append(point)
	var least: float = INF
	var shared: int = 0
	for one: int in range(at.size()):
		var nearest: float = INF
		for other: int in range(at.size()):
			if other != one:
				nearest = minf(nearest, RoomOccupants.flat_distance(at[one], at[other]))
		least = minf(least, nearest)
		shared += 1 if nearest < 0.3 * occupants.crowd_scale else 0
	return "figures:%d size:%.3f pitch:%.2f nearest:%.2f shared:%d off:%d" % [occupants.views.size(), occupants.crowd_scale,
		occupants.crowd_pitch, least, shared, off]

func layout_costs(count: int, before: String = "", most: int = RoomOccupants.DRAWN_MOST) -> void:
	var occupants: RoomOccupants = await room(count, count / 5 / 2 * 2, most)
	var tag: String = "%sn%d_" % [before, count]
	say(tag + "figures", occupants.views.size())
	say(tag + "spots", occupants._spots.size())
	say(tag + "spots_usec", timed(200, func() -> void: RoomOccupantsFloor.floor_spots(occupants)))
	say(tag + "set_viewer_usec", timed(40, func() -> void:
		occupants.set_viewer(VIEWER, NORTH, true, FLOOR, [], NORTH, false)))
	say(tag + "relayout_kept_usec", timed(60, func() -> void: occupants.relayout(false)))
	say(tag + "relayout_fresh_usec", timed(60, func() -> void: occupants.relayout(false),
		func() -> void: occupants.forget_places()))
	var turn: Array[bool] = [false]
	var east := Vector3(1.0, 0.0, -1.0).normalized()
	say(tag + "relay_view_usec", timed(30, func() -> void:
		turn[0] = not turn[0]
		occupants.relay_view(east if turn[0] else NORTH, east if turn[0] else NORTH, turn[0])))
	occupants.relay_view(east, east, true)
	say(tag + "places_eyes", places(occupants))
	occupants.set_viewer(VIEWER, NORTH, true, FLOOR, [], NORTH, false)
	say(tag + "places_map", places(occupants))
	var taken: Array[Vector3] = []
	for id: int in occupants.views:
		if occupants.has_place(id):
			var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
			taken.append(Vector3(at.x, at.z, RoomOccupants.PERSON_ROOM))
	say(tag + "group_centre_usec", timed(60, func() -> void: RoomOccupantsFloor.group_centre(occupants, 4, taken)))
	say(tag + "nearest_free_usec", timed(200, func() -> void: RoomOccupantsFloor.nearest_free(occupants, Vector3(0.0, 0.0, -2.0), taken, 1.0)))
	await close(occupants)

func event_costs() -> void:
	var occupants: RoomOccupants = await room(30, 0)
	var chars: RoomChars = occupants.chars
	# The body left to a later frame, as it is for the third figure and on of one frame: the layout's own cost.
	occupants.bodies_per_frame = 0
	var next: Array[int] = [900]
	var adds: Array[float] = []
	var removes: Array[float] = []
	for index: int in range(20):
		var at: int = Time.get_ticks_usec()
		chars.apply_add({"id": next[0], "name": "an orc", "type": "npc", "position": "standing"})
		adds.append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		chars.apply_remove(next[0])
		removes.append(float(Time.get_ticks_usec() - at))
		next[0] += 1
		await process_frame
	say("n30_add_usec", both(adds))
	say("n30_remove_usec", both(removes))
	occupants.bodies_per_frame = 2
	var bodies: Array[float] = []
	for index: int in range(6):
		await process_frame
		var at: int = Time.get_ticks_usec()
		chars.apply_add({"id": next[0], "name": "an orc", "type": "npc", "position": "standing"})
		bodies.append(float(Time.get_ticks_usec() - at))
		chars.apply_remove(next[0])
		next[0] += 1
	say("n30_add_body_usec", both(bodies))
	var on: Array[float] = []
	var off: Array[float] = []
	for index: int in range(20):
		var at: int = Time.get_ticks_usec()
		chars.apply_update({"id": 12, "fighting": 25})
		on.append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		chars.apply_update({"id": 12, "fighting": null})
		off.append(float(Time.get_ticks_usec() - at))
	say("n30_fight_on_usec", both(on))
	say("n30_fight_off_usec", both(off))
	await close(occupants)

## Where everyone stands, as one number: the same on two commits where the layout is the same to a tenth of a
## millimetre (`places_*`, for a change that is to cost less and place nobody elsewhere).
func places(occupants: RoomOccupants) -> int:
	var text: PackedStringArray = []
	for id: int in occupants.chars.order:
		if occupants.views.has(id):
			var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
			text.append("%d:%.4f,%.4f" % [id, at.x, at.z])
	return ",".join(text).hash()

## A room of 30 through what happens in one: newcomers of a kind in the room and of a new one, some leaving, fights
## begun and ended, the view changed; where everyone stands after each (story_places).
func story() -> void:
	var occupants: RoomOccupants = await room(30, 6)
	var chars: RoomChars = occupants.chars
	occupants.bodies_per_frame = 0
	var seen: Array[int] = [places(occupants)]
	chars.apply_add({"id": 700, "name": "an orc", "type": "npc", "position": "standing"})
	chars.apply_add({"id": 701, "name": "a brown bear", "type": "npc", "position": "standing"})
	chars.apply_add({"id": 702, "name": "a brown bear", "type": "npc", "position": "standing"})
	seen.append(places(occupants))
	for id: int in [12, 21, 30, 701]:
		chars.apply_remove(id)
	seen.append(places(occupants))
	chars.apply_update({"id": 15, "fighting": 33})
	chars.apply_update({"id": 33, "fighting": 15})
	chars.apply_update({"id": 18, "fighting": "you"})
	seen.append(places(occupants))
	occupants.relay_view(Vector3(1.0, 0.0, -1.0).normalized(), Vector3(1.0, 0.0, -1.0).normalized(), true)
	seen.append(places(occupants))
	chars.apply_update({"id": 15, "fighting": null})
	chars.apply_update({"id": 33, "fighting": null})
	chars.apply_add({"id": 703, "name": "a soldier", "type": "npc", "position": "standing"})
	seen.append(places(occupants))
	occupants.set_room_scale(0.35)
	occupants.set_viewer(Vector3(0.0, 0.0, 1.75), NORTH, true, Rect2(-2.8, -2.8, 5.6, 5.6), [Vector3(0.5, -1.0, 0.3)], NORTH, true)
	seen.append(places(occupants))
	say("story_places", str(seen))
	await close(occupants)

## Headless frames: no renderer, so what is left is the scripts' and the animation's work.
func frame_costs() -> void:
	say("frame_usec_empty", await frames_median(300))
	for fighting: int in [0, 6]:
		var occupants: RoomOccupants = await room(30, fighting)
		await create_timer(RoomOccupants.WALK_MOST + 0.5).timeout
		var tag: String = "n30_fight%d_" % fighting
		say(tag + "frame_usec", await frames_median(300))
		say(tag + "occupants_process_usec", timed(200, func() -> void: occupants._process(0.016)))
		say(tag + "figures_process_usec", timed(200, func() -> void:
			for id: int in occupants.views:
				occupants.views[id]._process(0.016)))
		await close(occupants)

func frames_median(count: int) -> String:
	var times: Array[float] = []
	for frame: int in range(count):
		var at: int = Time.get_ticks_usec()
		await process_frame
		times.append(float(Time.get_ticks_usec() - at))
	return both(times)

# -- Off screen: the studio's stage, drawn ---------------------------------------------------------

func rendered(counts: Array[int] = [0, 12, 30]) -> void:
	root.size = Vector2i(1280, 800)
	var app: Node3D = HeadlessWorld.open_world(self, "crowd_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var studio: DemoStudio = DemoStudioScript.new()
	studio.app = app
	app.add_feature(studio)
	await process_frame
	app.startup_watch.finish_load(BakedFixture.loaded(DemoStudioScript.load_result()))
	app.world_clock.set_preview(12.5, 0)
	app.weather.set_preview("clear", "none", "none")
	if studio.panel != null:
		studio.panel.visible = false
	studio.go_to("indoor")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	say("render_method", str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) + " / " + RenderingServer.get_current_rendering_method())
	say("render_adapter", RenderingServer.get_video_adapter_name())
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	process_frame.connect(func() -> void:
		_marks[3] = _marks[0]
		_marks[0] = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _marks[1] = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _marks[2] = Time.get_ticks_usec())
	for frame: int in range(120):
		await process_frame
	app.occupants.drawn_most = maxi(counts.max(), 1)
	for count: int in counts:
		studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, entries(count, 0))], false)
		var waited: int = 0
		while not app.occupants._unbodied.is_empty() and waited < 900:
			await process_frame
			waited += 1
		await create_timer(3.0).timeout
		say("render_%d_figures" % count, app.occupants.views.size())
		await drawn_frames("render_map_%d_" % count)
		app.camera_controller.set_first_person(true)
		await create_timer(3.0).timeout
		await drawn_frames("render_eyes_%d_" % count)
		app.camera_controller.set_first_person(false)
		await create_timer(1.0).timeout

## When this frame started, when the renderer took the last one over and when it had drawn it, and when that one
## started (usec).
var _marks: Array[int] = [0, 0, 0, 0]

func drawn_frames(tag: String) -> void:
	var viewport: RID = root.get_viewport_rid()
	var wall: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var draws: Array[float] = []
	var process: Array[float] = []
	var drawing: Array[float] = []
	# The game's start may have set a frame cap (RendererChoice) and the window's vsync: frames are to be work.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for frame: int in range(20):
		await process_frame
	say(tag + "vsync_mode", DisplayServer.window_get_vsync_mode())
	for frame: int in range(300):
		var at: int = Time.get_ticks_usec()
		await process_frame
		wall.append(float(Time.get_ticks_usec() - at) / 1000.0)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		draws.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		# The frame just drawn: from its start to the renderer taking over (the scripts, the animation), and the
		# renderer's own call, which under a virtual display is mostly handing the picture over.
		if _marks[1] > _marks[3] and _marks[2] > _marks[1]:
			process.append(float(_marks[1] - _marks[3]) / 1000.0)
			drawing.append(float(_marks[2] - _marks[1]) / 1000.0)
	say(tag + "frame_ms_median", "%.2f" % median(wall))
	say(tag + "frame_ms_p95", "%.2f" % percentile(wall, 0.95))
	say(tag + "update_ms_median", "%.2f" % median(process))
	say(tag + "update_ms_p95", "%.2f" % percentile(process, 0.95))
	say(tag + "draw_call_ms_median", "%.2f" % median(drawing))
	say(tag + "render_cpu_ms_median", "%.2f" % median(cpu))
	say(tag + "render_gpu_ms_median", "%.2f" % median(gpu))
	say(tag + "draws_median", int(median(draws)))

# -- The figures (TODO P.5) -------------------------------------------------------------------------
#
# What a figure costs to build and to keep, by the kind of its model (archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)). Each a run
# of its own, `-- --figures=<which>`:
#   first   headless, one fresh process per kind (`--kind="an orc"`, or with `--model=res://...glb` that body on the
#           kind's looks): the model's first use, split (figure_load_usec the scene read, figure_instantiate_* the
#           scene instantiated, figure_configure_* EntityView.configure_creature(), figure_dress_*, figure_arm_* a
#           sword hung, figure_frame_* the two frames after), `_first` against `_later` (median/least of 6 more);
#           figure_pool is RigPool's counts where the room has one;
#   frame   headless: 30 figures of a kind standing, then fighting (on guard, a swing every 40 frames), microseconds
#           a frame over the empty tree's, and the same with the RetargetModifier3D, the hip motion, the breathing
#           and the players switched off in turn (what each of them costs);
#   arrive  off screen: ten figures arriving one every 100 ms in the studio's indoor stage, of ten kinds new to the
#           process and then of the same ten twice again: the worst frame and the worst update (the part before the
#           renderer) of each two seconds;
#   draws   off screen: 30 figures standing, and the draw calls with their plates, their rings and their shadows
#           switched off in turn, and the surfaces the figures are drawn in;
# and, for finding where the time goes: `parts` (a rig built outside the tree, put in, taken out, put in again),
# `split` (configure_creature() step by step; outside a room nothing keeps the ring's shader, so its `mark` is the
# shader made again each time, not the game's cost), `event` (RoomOccupantsBodies.build_view() step by step in the
# studio's stage, where the game's keeping holds), `steps` (the frames after a scene is read, a bare copy enters
# the tree, a figure is built) and `who` (a Room.Chars.Add with each listener taken off in turn; noisy).

const ARRIVALS: Array[String] = ["an orc", "a soldier", "a dwarf", "a hobbit", "a troll", "a grey wolf", "a mountain goat",
	"a crebain", "an elven warrior", "a brown bear"]

var _kind: String = "an orc"
var _model: String = ""
var _warm: String = ""
var _zone: String = "on"
var _own_zone: bool = false

func looks_of(catalogue: CreatureCatalogue, kind: String) -> Dictionary:
	var looks: Dictionary = catalogue.resolve(kind)
	if not _model.is_empty():
		looks = CreatureCatalogue.with_model(looks, _model)
	return looks

static func pool_counts(occupants: RoomOccupants) -> String:
	var pool: RigPool = occupants.rigs
	return "built=%d reused=%d returned=%d dropped=%d held=%d steps=%d worst step %d usec (%s)" % [pool.built, pool.reused,
		pool.returned, pool.dropped, pool.held(), pool.steps, pool.worst_step_usec, pool.worst_step]

func figures_first() -> void:
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	var looks: Dictionary = looks_of(catalogue, _kind)
	var path: String = str(looks.get("model", ""))
	say("figure_kind", _kind)
	say("figure_model", path)
	var at: int = Time.get_ticks_usec()
	if not _warm.is_empty():
		# What the first body of any model pays once in a process (the animation library read and renamed, the
		# poses built, the weapon's model): another kind's figure built and freed first, so that what follows is
		# this model's own first use.
		var other := EntityView.new()
		root.add_child(other)
		other.configure_creature(catalogue.resolve(_warm), "x")
		other.weapons.set_weapon("a broad sword", false, false)
		say("figure_warm_usec", Time.get_ticks_usec() - at)
		await process_frame
		other.queue_free()
		await process_frame
		at = Time.get_ticks_usec()
	var scene: PackedScene = BodyModel.load_scene(path)
	say("figure_load_usec", Time.get_ticks_usec() - at)
	at = Time.get_ticks_usec()
	var bare: Node = scene.instantiate()
	say("figure_instantiate_first_usec", Time.get_ticks_usec() - at)
	say("figure_retargeted", RetargetedBody.wants_library(bare))
	var meshes: int = 0
	var surfaces: int = 0
	for node: Node in bare.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		surfaces += (node as MeshInstance3D).mesh.get_surface_count() if (node as MeshInstance3D).mesh != null else 0
	say("figure_meshes", meshes)
	say("figure_surfaces", surfaces)
	bare.free()
	var again: Array[float] = []
	for index: int in range(6):
		at = Time.get_ticks_usec()
		var copy: Node = scene.instantiate()
		again.append(float(Time.get_ticks_usec() - at))
		copy.free()
	say("figure_instantiate_later_usec", both(again))
	# The room the game builds them in: RoomOccupants, with its pool where it has one.
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(VIEWER, NORTH, true, FLOOR, [], NORTH, false)
	for frame: int in range(5):
		await process_frame
	var empty: float = float((await frames_median(30)).get_slice("/", 0))
	var parts: Dictionary[String, Array] = {"configure": [], "dress": [], "arm": [], "frame": [], "total": []}
	var memory: Array[float] = []
	for index: int in range(7):
		var before: float = Performance.get_monitor(Performance.MEMORY_STATIC)
		var view := EntityView.new()
		occupants.add_child(view)
		view.rigs = occupants.rigs
		var started: int = Time.get_ticks_usec()
		at = started
		view.configure_creature(looks, "x")
		parts["configure"].append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		catalogue.dress(view, looks)
		parts["dress"].append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		view.weapons.set_weapon("a broad sword", false, false)
		parts["arm"].append(float(Time.get_ticks_usec() - at))
		parts["total"].append(float(Time.get_ticks_usec() - started))
		at = Time.get_ticks_usec()
		await process_frame
		await process_frame
		parts["frame"].append(maxf(float(Time.get_ticks_usec() - at) - 2.0 * empty, 0.0))
		memory.append(Performance.get_monitor(Performance.MEMORY_STATIC) - before)
		# As the room takes a figure away: its body back to the pool, for the next.
		view.retire()
		await process_frame
		await process_frame
	for part: String in parts:
		var times: Array[float] = []
		times.assign(parts[part])
		say("figure_%s_first_usec" % part, int(times[0]))
		say("figure_%s_later_usec" % part, both(times.slice(1)))
	say("figure_bytes_first", int(memory[0]))
	say("figure_bytes_later", int(median(memory.slice(1))))
	say("figure_pool", pool_counts(occupants))
	await close(occupants)

## `count` figures of the kind in rows, outside any room: each an EntityView as the room would build it.
func row(looks: Dictionary, catalogue: CreatureCatalogue, count: int) -> Array[EntityView]:
	var views: Array[EntityView] = []
	for index: int in range(count):
		var view := EntityView.new()
		root.add_child(view)
		view.configure_creature(looks, "x")
		catalogue.dress(view, looks)
		view.weapons.set_weapon("a broad sword", false, false)
		view.position = Vector3(float(index % 6) * 1.5, 0.0, float(index / 6) * 1.5)
		views.append(view)
	return views

func figures_frame() -> void:
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	var looks: Dictionary = looks_of(catalogue, _kind)
	say("figure_kind", _kind)
	say("figure_model", str(looks.get("model", "")))
	for frame: int in range(20):
		await process_frame
	var empty: float = float((await frames_median(300)).get_slice("/", 1))
	say("frame_empty_usec", int(empty))
	var views: Array[EntityView] = row(looks, catalogue, 30)
	for frame: int in range(60):
		await process_frame
	for fighting: bool in [false, true]:
		var tag: String = "fighting" if fighting else "idle"
		for view: EntityView in views:
			view.set_engaged(fighting)
		for frame: int in range(30):
			await process_frame
		say("per_figure_%s_usec" % tag, await per_figure(views, empty, fighting))
		for off: String in ["retarget", "hips", "life", "player"]:
			switch(views, off, false)
			say("per_figure_%s_no_%s_usec" % [tag, off], await per_figure(views, empty, fighting))
			switch(views, off, true)
		switch(views, "all", false)
		say("per_figure_%s_no_modifiers_usec" % tag, await per_figure(views, empty, fighting))
		switch(views, "all", true)
	for view: EntityView in views:
		view.queue_free()
	await process_frame
	await process_frame

## Switches a part of every figure off or on: the retarget, the hip motion, the breathing, every modifier, or the
## animation players.
func switch(views: Array[EntityView], what: String, on: bool) -> void:
	for view: EntityView in views:
		for node: Node in view.find_children("*", "SkeletonModifier3D", true, false):
			var modifier := node as SkeletonModifier3D
			var is_wanted: bool = what == "all" or (what == "retarget" and modifier is RetargetModifier3D) \
				or (what == "hips" and modifier is RetargetedBody.HipMotion) or (what == "life" and modifier.name == &"Life")
			if is_wanted:
				modifier.active = on
		if what == "player" and view.animator != null:
			view.animator.active = on

## The frame's time over the empty tree's, a figure, in microseconds: the least of three medians of 120 frames.
func per_figure(views: Array[EntityView], empty: float, fighting: bool) -> String:
	var found: Array[float] = []
	for pass_index: int in range(3):
		var times: Array[float] = []
		for frame: int in range(120):
			if fighting and frame % 40 == 0:
				for view: EntityView in views:
					view.weapons.act_armed("attack")
			var at: int = Time.get_ticks_usec()
			await process_frame
			times.append(float(Time.get_ticks_usec() - at))
		found.append((median(times) - empty) / float(views.size()))
	return "%.1f" % found.min()

## A rig built outside the tree, put in, taken out and put in again: what building costs against what entering the
## tree costs, which is all a rig kept ready still pays (`-- --figures=parts`, headless or off screen).
func figures_parts() -> void:
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	if DisplayServer.get_name() != "headless":
		await stage()
	for kind: String in ["a soldier", "an orc", "a grey wolf"]:
		var path: String = str(catalogue.resolve(kind).get("model", ""))
		var scene: PackedScene = BodyModel.load_scene(path)
		var build: Array[float] = []
		var record: Array[float] = []
		var back: Array[float] = []
		var enter: Array[float] = []
		var leave: Array[float] = []
		var again: Array[float] = []
		var frame: Array[float] = []
		for index: int in range(8):
			var at: int = Time.get_ticks_usec()
			var body: Node3D = scene.instantiate() as Node3D
			if RetargetedBody.wants_library(body):
				body.free()
				var rig := RetargetedBody.new()
				rig.build(path)
				body = rig
			build.append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			var pristine: RigPool.Pristine = RigPool.snapshot(body, path)
			record.append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			RigPool.reset(body, pristine)
			back.append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			root.add_child(body)
			enter.append(float(Time.get_ticks_usec() - at))
			await process_frame
			await process_frame
			at = Time.get_ticks_usec()
			root.remove_child(body)
			leave.append(float(Time.get_ticks_usec() - at))
			await process_frame
			at = Time.get_ticks_usec()
			root.add_child(body)
			again.append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			await process_frame
			frame.append(float(Time.get_ticks_usec() - at))
			body.queue_free()
			await process_frame
		var tag: String = "parts_%s_" % kind.replace(" ", "_")
		say(tag + "build_usec", "%d first, %s later" % [int(build[0]), both(build.slice(1))])
		# The pool's record of a body as built, and a body put back to it (nothing to put back here).
		say(tag + "record_usec", both(record))
		say(tag + "reset_usec", both(back))
		say(tag + "enter_usec", "%d first, %s later" % [int(enter[0]), both(enter.slice(1))])
		say(tag + "leave_usec", both(leave))
		say(tag + "enter_again_usec", both(again))
		say(tag + "frame_after_usec", both(frame))

## EntityView.configure_creature() taken apart, each step timed (`-- --figures=split`): the body, its ring, its plate.
func figures_split() -> void:
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	var looks: Dictionary = looks_of(catalogue, _kind)
	var parts: Dictionary[String, Array] = {"model": [], "measure": [], "clips": [], "plate_in": [], "title": []}
	for index: int in range(8):
		var view := EntityView.new()
		root.add_child(view)
		var at: int = Time.get_ticks_usec()
		BodyModel.build_model(view, str(looks.get("model", "")), float(looks.get("height", 1.7)))
		parts["model"].append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		BodyModel.measure(view.model)
		parts["measure"].append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		BodyModel.bind_clips(view)
		parts["clips"].append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		view.add_child(view.plate)
		parts["plate_in"].append(float(Time.get_ticks_usec() - at))
		at = Time.get_ticks_usec()
		view.plate.set_title("An orc")
		parts["title"].append(float(Time.get_ticks_usec() - at))
		await process_frame
		view.queue_free()
		await process_frame
	for part: String in parts:
		var times: Array[float] = []
		times.assign(parts[part])
		say("split_%s_usec" % part, "%d first, %s later" % [int(times[0]), both(times.slice(1))])

## RoomOccupantsBodies.build_view() taken apart in the studio's stage, where what the game keeps is kept (the scenes
## pinned, a material of each kind held): each step of a figure's making, timed (`-- --figures=event`, off screen).
func figures_event() -> void:
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var occupants: RoomOccupants = app.occupants
	for kind: String in ["an orc", "a grey wolf", "a soldier"]:
		var mob: Dictionary = {"id": 990, "name": kind, "type": "npc", "position": "standing"}
		var parts: Dictionary[String, Array] = {"looks": [], "model": [], "plate": [], "dress": [], "keep": [],
			"arm": [], "frame": []}
		for index: int in range(8):
			var view := EntityView.new()
			occupants.add_child(view)
			view.rigs = occupants.rigs
			var at: int = Time.get_ticks_usec()
			var looks: Dictionary = RoomOccupantsBodies.dressed(occupants, mob)
			parts["looks"].append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			BodyModel.build_model(view, str(looks.get("model", "")), float(looks.get("height", 1.7)))
			parts["model"].append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			view.add_child(view.plate)
			view.plate.set_title("An orc")
			parts["plate"].append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			occupants.catalogue.dress(view, looks)
			parts["dress"].append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			RoomOccupantsBodies.keep_looks(view, looks)
			parts["keep"].append(float(Time.get_ticks_usec() - at))
			at = Time.get_ticks_usec()
			view.weapons.set_weapon("a broad sword", false, false)
			parts["arm"].append(float(Time.get_ticks_usec() - at))
			await process_frame
			parts["frame"].append(float(_marks[1] - _marks[3]))
			await process_frame
			view.retire()
			await process_frame
			await process_frame
		for part: String in parts:
			var times: Array[float] = []
			times.assign(parts[part])
			say("event_%s_%s_usec" % [kind.replace(" ", "_"), part], "%d first, %s later" % [int(times[0]), both(times.slice(1))])
	say("event_pool", pool_counts(occupants))

## Where a model's first frames go (`-- --figures=steps`, off screen): the update of the frames after its scene is
## read, after a bare copy of it enters the tree, and after its figure is built, each new to the process.
func figures_steps() -> void:
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var occupants: RoomOccupants = app.occupants
	for kind: String in ["an orc", "a soldier", "a dwarf", "a grey wolf"]:
		var mob: Dictionary = {"id": 990, "name": kind, "type": "npc", "position": "standing"}
		var looks: Dictionary = RoomOccupantsBodies.dressed(occupants, mob)
		var tag: String = "steps_%s_" % kind.replace(" ", "_")
		var at: int = Time.get_ticks_usec()
		var scene: PackedScene = BodyModel.load_scene(str(looks.get("model", "")))
		say(tag + "load_usec", Time.get_ticks_usec() - at)
		say(tag + "after_load_usec", await updates(3))
		var bare: Node3D = scene.instantiate()
		at = Time.get_ticks_usec()
		occupants.add_child(bare)
		say(tag + "bare_in_usec", Time.get_ticks_usec() - at)
		say(tag + "after_bare_usec", await updates(3))
		bare.queue_free()
		var view := EntityView.new()
		occupants.add_child(view)
		at = Time.get_ticks_usec()
		view.configure_creature(looks, "x")
		occupants.catalogue.dress(view, looks)
		RoomOccupantsBodies.keep_looks(view, looks)
		say(tag + "figure_usec", Time.get_ticks_usec() - at)
		say(tag + "after_figure_usec", await updates(3))
		view.queue_free()
		await process_frame

## Who pays for an arrival (`-- --figures=who`, off screen): with ten in the studio's room, a Room.Chars.Add of a
## kind already there, timed whole and with each listener to RoomChars.occupant_added taken off in turn.
func figures_who() -> void:
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var studio: DemoStudio = made[1]
	var list: Array = []
	for index: int in range(ARRIVALS.size()):
		list.append({"id": 100 + index, "name": ARRIVALS[index], "type": "npc", "position": "standing"})
	studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, list)], false)
	var waited: int = 0
	while (not app.occupants._unbodied.is_empty() or app.occupants.rigs.busy()) and waited < 900:
		await process_frame
		waited += 1
	await create_timer(2.0).timeout
	var chars: RoomChars = app.room_chars
	var whole: float = await add_cost(chars)
	say("who_add_usec", int(whole))
	for connection: Dictionary in chars.occupant_added.get_connections():
		var listener: Callable = connection["callable"]
		var owner: Object = listener.get_object()
		var script: Script = owner.get_script() as Script if owner != null else null
		var name: String = "%s %s" % [script.resource_path.get_file() if script != null else str(owner), listener.get_method()]
		chars.occupant_added.disconnect(listener)
		var without: float = await add_cost(chars)
		chars.occupant_added.connect(listener, int(connection["flags"]))
		say("who_listener", "%s: %d usec" % [name, int(whole - without)])

## A Room.Chars.Add of an orc, the median of eight, microseconds; the orc taken away again each time, and the frames
## after left to pass.
func add_cost(chars: RoomChars) -> float:
	var times: Array[float] = []
	for index: int in range(8):
		var at: int = Time.get_ticks_usec()
		chars.apply_add({"id": 900 + index, "name": "an orc", "type": "npc", "position": "standing"})
		times.append(float(Time.get_ticks_usec() - at))
		await process_frame
		chars.apply_remove(900 + index)
		await process_frame
		await process_frame
	return median(times)

## The next `count` frames' updates (the part before the renderer), microseconds each.
func updates(count: int) -> String:
	var found: PackedStringArray = []
	await process_frame
	for frame: int in range(count):
		await process_frame
		found.append(str(_marks[1] - _marks[3]))
	return " ".join(found)

func stage() -> Array:
	root.size = Vector2i(1280, 800)
	var app: Node3D = HeadlessWorld.open_world(self, "crowd_probe")
	if app == null:
		return []
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	if _own_zone:
		# The zone probe makes up its own zone: the game's preload for the studio's room stays out of it.
		app.occupants.zones.store = null
	var studio: DemoStudio = DemoStudioScript.new()
	studio.app = app
	app.add_feature(studio)
	await process_frame
	app.startup_watch.finish_load(BakedFixture.loaded(DemoStudioScript.load_result()))
	app.world_clock.set_preview(12.5, 0)
	app.weather.set_preview("clear", "none", "none")
	if studio.panel != null:
		studio.panel.visible = false
	studio.go_to("indoor")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	say("render_method", RenderingServer.get_current_rendering_method())
	say("render_adapter", RenderingServer.get_video_adapter_name())
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	process_frame.connect(func() -> void:
		_marks[3] = _marks[0]
		_marks[0] = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _marks[1] = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _marks[2] = Time.get_ticks_usec())
	for frame: int in range(120):
		await process_frame
	return [app, studio]

func figures_arrive() -> void:
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var studio: DemoStudio = made[1]
	studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, [])], false)
	await create_timer(1.0).timeout
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await arrivals(studio, "quiet", false, 0)
	for round_index: int in range(3):
		await arrivals(studio, "round%d" % round_index, true, 100 + round_index * 20)
		say("arrive_round%d_figures" % round_index, app.occupants.views.size())
		say("arrive_round%d_pool" % round_index, pool_counts(app.occupants))
		# They leave again, and the room stands empty a moment (a pool fills, the walkers go).
		for index: int in range(ARRIVALS.size()):
			studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_REMOVE, 100 + round_index * 20 + index)], false)
		await create_timer(4.0).timeout

## Two seconds of frames, ten figures arriving in the first of them where `arriving`: the frames' wall time and the
## part of each before the renderer, milliseconds.
func arrivals(studio: DemoStudio, tag: String, arriving: bool, first_id: int) -> void:
	var wall: Array[float] = []
	var update: Array[float] = []
	var sends: Array[float] = []
	var each: Array[float] = []
	each.resize(ARRIVALS.size())
	each.fill(0.0)
	var started: int = Time.get_ticks_msec()
	var sent: int = 0
	while Time.get_ticks_msec() - started < 2000:
		if arriving and sent < ARRIVALS.size() and Time.get_ticks_msec() - started >= sent * 100:
			var sending: int = Time.get_ticks_usec()
			studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_ADD, {"id": first_id + sent, "name": ARRIVALS[sent],
				"type": "npc", "position": "standing"})], false)
			sends.append(float(Time.get_ticks_usec() - sending) / 1000.0)
			sent += 1
		var at: int = Time.get_ticks_usec()
		await process_frame
		wall.append(float(Time.get_ticks_usec() - at) / 1000.0)
		if _marks[1] > _marks[3]:
			update.append(float(_marks[1] - _marks[3]) / 1000.0)
			if sent > 0:
				each[sent - 1] = maxf(each[sent - 1], update[-1])
	if arriving:
		var listed: PackedStringArray = []
		for index: int in range(ARRIVALS.size()):
			listed.append("%s %.1f" % [ARRIVALS[index], each[index]])
		# The longest update while each was the last to have arrived (its body, its place, its walk in).
		say("arrive_%s_each_ms" % tag, ", ".join(listed))
		# The Add itself, as the game takes it in (the link's frame parsed, the room's list, the layout, the body
		# where it is built in the call, the panels that list the room): median and worst.
		say("arrive_%s_add_ms" % tag, "median %.2f worst %.2f" % [median(sends), sends.max()])
	say("arrive_%s_frames" % tag, wall.size())
	say("arrive_%s_frame_ms" % tag, "median %.2f p95 %.2f worst %.2f" % [median(wall), percentile(wall, 0.95), wall.max()])
	say("arrive_%s_update_ms" % tag, "median %.2f p95 %.2f worst %.2f" % [median(update), percentile(update, 0.95), update.max()])
	var long: int = 0
	for time: float in update:
		if time > 8.0:
			long += 1
	say("arrive_%s_updates_over_8ms" % tag, long)

## A zone entered and its figures arriving (`-- --figures=zone [--zone=off|on|left]`, off screen; a fresh process
## each): the studio's indoor stage, empty; a zone whose set is eight kinds' models (ARRIVALS' first eight) is
## entered (ZonePreload, the body's room and its zone made up here), its models are made ready, and the eight
## arrive one every 100 ms. `off`: no zone is entered, which is the game before the preload. `left`: the zone is
## entered, its models made ready, and left again before they arrive (the warm bodies freed, the models known).
## zone_enter_*: the frames and the time until every model is ready, and those frames' updates; zone_static_mb,
## zone_video_mb: the memory before, with the models warm and (left) with their bodies freed; zone_arrive_*: the
## two seconds of the arrivals, as `arrive` has them, and zone_arrive_body_wait_ms, how long after its Add each
## figure had its body (0: in the call).
func figures_zone() -> void:
	_own_zone = true
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var studio: DemoStudio = made[1]
	var occupants: RoomOccupants = app.occupants
	studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, [])], false)
	await create_timer(1.0).timeout
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var kinds: Array[String] = []
	kinds.assign(ARRIVALS.slice(0, 8))
	var models := ZoneModels.new()
	models.persist = false
	occupants.add_child(models)
	var set_of: Dictionary = {}
	for index: int in range(kinds.size()):
		var looks: Dictionary = RoomOccupantsBodies.appearance_for(occupants, {"name": kinds[index], "type": "npc"})
		set_of[str(looks.get("model", ""))] = 20 - index
	models.seeded["probe"] = set_of
	var room: Array[String] = [""]
	occupants.zones.bind(models, func() -> String: return room[0],
		func(id: String) -> String: return "probe" if id == "in" else "")
	for frame: int in range(10):
		await process_frame
	say("zone_mode", _zone)
	say("zone_models", set_of.size())
	var memory: PackedStringArray = [memory_now()]
	var pool: RigPool = occupants.rigs
	# The zone entered: until its models are ready, and a second at the least.
	var update: Array[float] = []
	var started: int = Time.get_ticks_msec()
	var ready_ms: int = -1
	var frames: int = 0
	room[0] = "in" if _zone != "off" else ""
	while Time.get_ticks_msec() - started < 1000 or (pool.warming() and Time.get_ticks_msec() - started < 20000):
		await process_frame
		frames += 1
		if _marks[1] > _marks[3]:
			update.append(float(_marks[1] - _marks[3]) / 1000.0)
		if ready_ms < 0 and frames > ZonePreload.HOLD_FRAMES + 2 and not pool.warming():
			ready_ms = Time.get_ticks_msec() - started
			say("zone_enter_frames", frames)
	say("zone_enter_ms", ready_ms)
	say("zone_enter_update_ms", "median %.2f p95 %.2f worst %.2f" % [median(update), percentile(update, 0.95), update.max()])
	say("zone_enter_pool", "%s warmed=%d warm_steps=%d ahead=%d" % [pool_counts(occupants), pool.warmed, pool.warm_steps, pool.ahead()])
	memory.append(memory_now())
	if _zone == "left":
		room[0] = ""
		for frame: int in range(30):
			await process_frame
		say("zone_left_pool", "%s let_go=%d ahead=%d" % [pool_counts(occupants), pool.let_go, pool.ahead()])
		memory.append(memory_now())
	say("zone_static_mb_video_mb", "; ".join(memory))
	# The zone's figures arrive.
	var wall: Array[float] = []
	update = []
	var sends: Array[float] = []
	var each: Array[float] = []
	each.resize(kinds.size())
	each.fill(0.0)
	var sent_at: PackedInt64Array = []
	var body_wait: PackedFloat64Array = []
	body_wait.resize(kinds.size())
	body_wait.fill(-1.0)
	started = Time.get_ticks_msec()
	var sent: int = 0
	while Time.get_ticks_msec() - started < 2000:
		if sent < kinds.size() and Time.get_ticks_msec() - started >= sent * 100:
			var sending: int = Time.get_ticks_usec()
			sent_at.append(sending)
			studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_ADD, {"id": 300 + sent, "name": kinds[sent], "type": "npc",
				"position": "standing"})], false)
			sends.append(float(Time.get_ticks_usec() - sending) / 1000.0)
			sent += 1
			# Its body in the call it came with: nothing waited.
			var arrived: EntityView = occupants.views.get(300 + sent - 1)
			if arrived != null and arrived.model != null:
				body_wait[sent - 1] = 0.0
		for index: int in range(sent):
			var view: EntityView = occupants.views.get(300 + index)
			if body_wait[index] < 0.0 and view != null and view.model != null:
				body_wait[index] = float(Time.get_ticks_usec() - sent_at[index]) / 1000.0
		var at: int = Time.get_ticks_usec()
		await process_frame
		wall.append(float(Time.get_ticks_usec() - at) / 1000.0)
		if _marks[1] > _marks[3]:
			update.append(float(_marks[1] - _marks[3]) / 1000.0)
			if sent > 0:
				each[sent - 1] = maxf(each[sent - 1], update[-1])
	var listed: PackedStringArray = []
	var waits: PackedStringArray = []
	for index: int in range(kinds.size()):
		listed.append("%s %.1f" % [kinds[index], each[index]])
		waits.append("%s %.0f" % [kinds[index], body_wait[index]])
	say("zone_arrive_each_ms", ", ".join(listed))
	say("zone_arrive_body_wait_ms", ", ".join(waits))
	say("zone_arrive_add_ms", "median %.2f worst %.2f" % [median(sends), sends.max()])
	say("zone_arrive_frame_ms", "median %.2f p95 %.2f worst %.2f" % [median(wall), percentile(wall, 0.95), wall.max()])
	say("zone_arrive_update_ms", "median %.2f p95 %.2f worst %.2f" % [median(update), percentile(update, 0.95), update.max()])
	var long: int = 0
	for time: float in update:
		if time > 8.0:
			long += 1
	say("zone_arrive_updates_over_8ms", long)
	say("zone_arrive_pool", "%s warmed=%d ahead=%d" % [pool_counts(occupants), pool.warmed, pool.ahead()])
	memory.append(memory_now())
	say("zone_static_mb_video_mb_after", memory[-1])
	say("zone_set_play", JSON.stringify(models.entries).length())

## The static memory and the video memory, megabytes.
static func memory_now() -> String:
	return "%.1f static %.1f video" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]

func figures_draws() -> void:
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var studio: DemoStudio = made[1]
	studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, [])], false)
	await create_timer(1.0).timeout
	say("draws_0", await draws_now())
	studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, entries(30, 0))], false)
	var waited: int = 0
	while not app.occupants._unbodied.is_empty() and waited < 900:
		await process_frame
		waited += 1
	await create_timer(3.0).timeout
	say("draws_30", await draws_now())
	var views: Array = app.occupants.views.values()
	var meshes: int = 0
	var surfaces: int = 0
	var casting: int = 0
	var materials: Dictionary[int, bool] = {}
	var props: int = 0
	for view: EntityView in views:
		for node: Node in view.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			meshes += 1
			surfaces += mesh.mesh.get_surface_count()
			if mesh.skin == null:
				props += 1
			if mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casting += mesh.mesh.get_surface_count()
			for surface: int in range(mesh.mesh.get_surface_count()):
				var material: Material = mesh.get_active_material(surface)
				if material != null:
					materials[material.get_instance_id()] = true
	say("draws_30_figures", views.size())
	say("draws_30_visible_meshes", meshes)
	say("draws_30_visible_surfaces", surfaces)
	say("draws_30_unskinned_meshes", props)
	say("draws_30_shadow_casting_surfaces", casting)
	say("draws_30_materials", materials.size())
	for view: EntityView in views:
		view.plate.visible = false
	say("draws_30_no_plates", await draws_now())
	for view: EntityView in views:
		for node: Node in view.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	say("draws_30_no_plates_shadows", await draws_now())
	for view: EntityView in views:
		view.visible = false
	say("draws_30_hidden", await draws_now())

## The draw calls, the render CPU and GPU time now: medians of 120 frames.
func draws_now() -> String:
	var viewport: RID = root.get_viewport_rid()
	var draws: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	for frame: int in range(20):
		await process_frame
	for frame: int in range(120):
		await process_frame
		draws.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
	return "%d draws, cpu %.2f ms, gpu %.2f ms" % [int(median(draws)), median(cpu), median(gpu)]

var _ui: Variant = null
func burst_cost(chars: RoomChars, count: int) -> Array[float]:
	var add: Array[float] = []
	var change: Array[float] = []
	var remove: Array[float] = []
	for round_index: int in range(8):
		var at: int = Time.get_ticks_usec()
		_ui.hold_present()
		for index: int in range(count):
			chars.apply_add({"id": 900 + index, "name": "an orc", "type": "npc", "position": "standing"})
		_ui.release_present()
		add.append(float(Time.get_ticks_usec() - at))
		for frame: int in range(30):
			await process_frame
		at = Time.get_ticks_usec()
		_ui.hold_present()
		for index: int in range(count):
			chars.apply_update({"id": 900 + index, "position": "resting" if round_index % 2 == 0 else "sitting"})
		_ui.release_present()
		change.append(float(Time.get_ticks_usec() - at))
		await process_frame
		at = Time.get_ticks_usec()
		_ui.hold_present()
		for index: int in range(count):
			chars.apply_remove(900 + index)
		_ui.release_present()
		remove.append(float(Time.get_ticks_usec() - at))
		for frame: int in range(90):
			await process_frame
	return [median(add), median(change), median(remove)] as Array[float]

func figures_burst() -> void:
	var made: Array = await stage()
	if made.is_empty():
		return
	var app: Node3D = made[0]
	var studio: DemoStudio = made[1]
	var list: Array = []
	for index: int in range(ARRIVALS.size()):
		list.append({"id": 100 + index, "name": ARRIVALS[index], "type": "npc", "position": "standing"})
	studio.send([ProtocolFrames.frame(Protocol.ROOM_CHARS_SET, list)], false)
	await create_timer(6.0).timeout
	var chars: RoomChars = app.room_chars
	_ui = app.contexts.ui
	await burst_cost(chars, 10)
	for count: int in [1, 5, 10, 20]:
		say("burst%d_add_update_remove_usec" % count, await burst_cost(chars, count))
	say("known_roles", KeeperRoles.known_roles.size())
	for spots: Dictionary in [{}, {"shopkeeper": Vector3(1.0, 0.0, -1.5), "innkeeper": Vector3(-1.0, 0.0, -1.5), "guildmaster": Vector3(0.0, 0.0, -2.0)}]:
		app.occupants.role_spots = spots
		say("spots%d_add_update_remove_usec" % spots.size(), await burst_cost(chars, 10))
		say("spots_after", app.occupants.role_spots.size())
	var names: Dictionary[String, bool] = {}
	for key: Variant in app.mob_db.imported:
		names[str(key)] = true
	for phrase: Variant in KeeperRoles.known_roles:
		names["a very %s of old" % phrase] = true
		names["%s and %s" % [phrase, KeeperRoles.known_roles.keys()[names.size() % KeeperRoles.known_roles.size()]]] = true
	var differ: int = 0
	var found: int = 0
	for name: String in names:
		var words: PackedStringArray = RoomSpots.name_words(name)
		var now: String = KeeperRoles.known_role(words)
		found += int(not now.is_empty())
		if now != scanned_role(words):
			differ += 1
	say("known_role_names", "%d asked, %d known, %d differ" % [names.size(), found, differ])

static func scanned_role(words: PackedStringArray) -> String:
	var best: String = ""
	var best_start: int = 1 << 30
	var best_length: int = 0
	for phrase: String in KeeperRoles.known_roles:
		var wanted: PackedStringArray = phrase.split(" ", false)
		var start: int = RoomSpots.phrase_at(words, wanted)
		if start < 0:
			continue
		if start < best_start or (start == best_start and wanted.size() > best_length):
			best = str(KeeperRoles.known_roles[phrase])
			best_start = start
			best_length = wanted.size()
	return best
