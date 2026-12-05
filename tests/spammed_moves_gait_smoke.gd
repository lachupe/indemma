# tier: map
extends "res://tests/test_support.gd"

# A figure's gait lasts as long as its walk, however the walk ends (FIX.867; fact figure.gait, EntityView.stop_moving()).
# The user, live, riding in a city: "If i spam east, east, east the char moves to the last room within some 300ms in the
# city and then stands in the last room "running" on the same spot (on the horsie)".
#
# A one-shot under way when a walk starts (a fidget, say) is cut by it (FIX.889, BodyActions.yield_to_walk()): before,
# the walk's end found the figure still "acting" and the gait looped on the spot until the fidget's own timer ended.
#
# Without a map: a walk cut each way it can be cut -- by the next walk, a snap, a zero-length move, a fall, the figure
# seated on a mount, taken away -- leaves no gait (no gait clip, no gait pace). With a map: moves spammed through the
# explorer's own step (Navigator.confirm_room(), Walker.walk_into()) on the player's own mount, the Room.Chars Set after
# each, before each, all in one frame, or a Set that unpairs and pairs again between, end with the mount standing and
# the player sitting it, no gait on either.
#
#   ./run.sh --headless --script tests/spammed_moves_gait_smoke.gd [-- --map=/path/to/arda.xml]

const MapSource = preload("res://tests/map_source.gd")

## How long the last step is given to end: the longest step and a margin.
const SETTLE_MS: int = 2000

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await cut_walk_checks()
	await fidget_walk_checks()
	var mapped: bool = false
	for argument: String in OS.get_cmdline_user_args():
		mapped = mapped or argument.begins_with("--map=")
	if mapped:
		await spammed_steps_checks()
	else:
		print("spammed moves gait smoke: no --map given, the explorer's own steps were not checked")
	end_test(0)

func wait_ms(ms: int) -> void:
	var until: int = Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await process_frame

## The clips the figure's gaits play.
static func gait_clips(view: EntityView) -> Array[String]:
	var out: Array[String] = []
	for gait: String in ["walk", "jog", "run"]:
		var clip: String = str(view.clips.get(gait, ""))
		if not clip.is_empty():
			out.append(clip)
	return out

## What of a gait is left on a figure that has stopped: "" for none.
static func gait_left(view: EntityView) -> String:
	if view.moving():
		return "still moving"
	if not view.gait().is_empty() or not is_equal_approx(view.gait_scale, 1.0):
		return "gait %s at pace %.2f" % [view.gait(), view.gait_scale]
	if view.animator != null and view.animator.current_animation in gait_clips(view):
		return "playing %s" % view.animator.current_animation
	return ""

func figure(at: Vector3) -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	view.configure(Color.WHITE, "")
	view.snap(at)
	return view

## Each way a walk can end leaves no gait.
func cut_walk_checks() -> void:
	var walker: EntityView = figure(Vector3.ZERO)
	await process_frame
	check(walker.animator != null and not gait_clips(walker).is_empty(), "the figure has a body with gaits")
	var cuts: Dictionary[String, Callable] = {
		"walked to its end": func() -> void: await wait_ms(int(MovementTiming.STEP_SECONDS * 1000.0) + 200),
		"cut by a snap": func() -> void: walker.snap(walker.position + Vector3(0, 0, 1)),
		"cut by a zero-length move": func() -> void: walker.move_to(walker.position, 0.2),
	}
	for how: String in cuts:
		walker.fader.fade_to(0.0, 0.0)
		walker.move_to(walker.position + Vector3(0, 0, -8), MovementTiming.STEP_SECONDS)
		await process_frame
		check(walker.moving() and walker.animator.current_animation in gait_clips(walker), "a walk plays its gait (%s)" % how)
		await cuts[how].call()
		await process_frame
		check(gait_left(walker).is_empty(), "a walk %s leaves no gait: %s" % [how, gait_left(walker)])
	# A fall on the way: down where it is, no gait under the lying pose.
	walker.move_to(walker.position + Vector3(0, 0, -8), MovementTiming.STEP_SECONDS)
	await process_frame
	walker.set_pose("stunned")
	await process_frame
	check(gait_left(walker).is_empty(), "a walk cut by a fall leaves no gait: %s" % gait_left(walker))
	walker.set_pose("standing")
	await wait_ms(1500)
	# Taken away on its way (faded out where it is, RoomOccupantsDeparture.fade_away()), which retires it after.
	var leaving: EntityView = figure(Vector3(4, 0, 0))
	await process_frame
	leaving.move_to(leaving.position + Vector3(0, 0, -8), MovementTiming.STEP_SECONDS)
	await process_frame
	RoomOccupantsDeparture.fade_away(leaving, 1.0)
	await process_frame
	check(gait_left(leaving).is_empty(), "a walk cut by being taken away leaves no gait: %s" % gait_left(leaving))
	# Seated on a mount half way through its own walk: the mount walks for it now, and its own gait is gone.
	var mount: EntityView = figure(walker.position)
	walker.move_to(walker.position + Vector3(0, 0, -8), MovementTiming.STEP_SECONDS)
	await process_frame
	walker.saddle.set_mounted(mount)
	await process_frame
	check(gait_left(walker).is_empty(), "a walk cut by mounting leaves no gait on the rider: %s" % gait_left(walker))
	# The next walk cuts the last, again and again within a few frames: the last one's end stands it.
	for step: int in range(4):
		walker.move_to(mount.position + Vector3(0, 0, -3), 0.12)
		await process_frame
	await wait_ms(600)
	check(gait_left(mount).is_empty() and gait_left(walker).is_empty(),
		"moves in a few frames on a mount end with no gait: mount %s, rider %s" % [gait_left(mount), gait_left(walker)])
	walker.queue_free()
	mount.queue_free()
	await process_frame

## A figure fidgeting, and a mount fidgeting under its rider, walk off: the walk cuts the fidget, and its end leaves
## no gait and the pose back, though the fidget's own time is not over (FIX.889). And while the mount walks, neither it
## nor its rider fidgets.
func fidget_walk_checks() -> void:
	var walker: EntityView = figure(Vector3(12, 0, 0))
	var mount: EntityView = figure(Vector3(16, 0, 0))
	var rider: EntityView = figure(Vector3(16, 0, 0))
	await process_frame
	rider.saddle.set_mounted(mount)
	await process_frame
	# On foot, one walk; on a mount, moves spammed a few frames apart (the user's "east, east, east").
	var cases: Array[Array] = [[walker, walker, 1], [mount, rider, 4]]
	for entry: Array in cases:
		var fidgeter: EntityView = entry[0]
		var mover: EntityView = entry[1]
		var steps: int = entry[2]
		var label: String = "on foot" if steps == 1 else "mounted, %d quick moves" % steps
		check(fidgeter.actions.act("fidget") and fidgeter.actions.acting == "fidget", "%s: a fidget plays" % label)
		var fidget_until: float = fidgeter.actions.acting_until
		await process_frame
		var seconds: float = 0.25
		for step: int in range(steps):
			mover.move_to(fidgeter.position + Vector3(0, 0, -2), seconds)
			await process_frame
		check(fidgeter.moving() and fidgeter.actions.acting.is_empty(), "%s: the walk cuts the fidget: %s" % [label, fidgeter.actions.acting])
		var walk_end: float = Time.get_ticks_msec() / 1000.0 + seconds
		# Else the old code would pass by chance: the fidget would have ended before the walk did.
		check(fidget_until > walk_end + 0.15, "%s: the fidget outlasts the walk (%.2f s after it)" % [label, fidget_until - walk_end])
		await wait_ms(int(seconds * 1000.0) + 150)
		check(gait_left(fidgeter).is_empty(), "%s: the walk's end leaves no gait: %s" % [label, gait_left(fidgeter)])
		check(fidgeter.shown == fidgeter.target() and not fidgeter.animator.current_animation in gait_clips(fidgeter),
			"%s: the rest pose shows: %s, %s" % [label, fidgeter.shown, fidgeter.animator.current_animation])
		check(gait_left(rider).is_empty(), "%s: the rider has no gait: %s" % [label, gait_left(rider)])
	# The reverse: nothing fidgets while the mount walks, though both are due to.
	rider.move_to(mount.position + Vector3(0, 0, -4), 1.0)
	for frame: int in range(10):
		mount.fidget_at = 0.0
		rider.fidget_at = 0.0
		await process_frame
		check(mount.actions.acting != "fidget" and rider.actions.acting != "fidget",
			"no fidget while the mount walks: mount %s, rider %s" % [mount.actions.acting, rider.actions.acting])
	for view: EntityView in [walker, mount, rider]:
		view.queue_free()
	await process_frame

## Four rooms in a line east, each with one way on: the first line whose rooms a street or road names, else any.
static func east_line(catalogue: MapCatalogue) -> Array[String]:
	var any: Array[String] = []
	for id: String in catalogue.rooms:
		var line: Array[String] = [id]
		var street: bool = true
		while line.size() < 4:
			var name: String = str(catalogue.rooms[line[-1]].get("name", ""))
			street = street and ("Street" in name or "Road" in name or "Lane" in name)
			var targets: Array[String] = ExitRule.of_room(catalogue.rooms, line[-1], "east")
			if targets.size() != 1 or targets[0] in line:
				break
			line.append(targets[0])
		if line.size() < 4:
			continue
		if street:
			return line
		if any.is_empty():
			any = line
	return any

var app: Node3D
var next_id: int = 100

func horse_set(riding: bool) -> void:
	var entry: Dictionary = {"id": next_id, "name": "a trained horse", "type": "npc", "position": "standing"}
	if riding:
		entry["riding"] = "you"
	next_id += 1
	app.room_chars.apply_set([entry])

func spammed_steps_checks() -> void:
	var map_path: String = MapSource.require()
	check(not map_path.is_empty(), "the map is there")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.vitals.receive("Char.Vitals", {"position": "standing", "ride": true})
	var line: Array[String] = east_line(app.navigator.ports.map.catalogue())
	check(line.size() == 4, "four rooms in a line east: %s" % str(line))
	if line.size() < 4:
		return
	# "spaced": 100 ms apart, the Set after the room; "set_first": the Set before it; "burst": all three in one frame;
	# "unpaired": a Set without the pairing, then one with it, between the steps.
	for mode: String in ["spaced", "set_first", "burst", "unpaired"]:
		app.navigator.confirm_room(line[0], true)
		horse_set(true)
		await wait_ms(1000)
		check(app.actor.saddle.mount != null, "%s: the player sits their mount" % mode)
		var ms: int = Time.get_ticks_msec()
		for step: int in range(1, 4):
			if mode == "set_first":
				horse_set(true)
			if mode == "unpaired":
				horse_set(false)
			app.navigator.confirm_room(line[step], false, ms + (0 if mode == "burst" else 100 * step))
			if mode == "spaced" or mode == "burst":
				horse_set(true)
			if mode == "unpaired":
				await process_frame
				horse_set(true)
			if mode != "burst":
				await wait_ms(100)
		var horse: EntityView = app.actor.saddle.mount
		check(horse != null, "%s: still on the mount at the last room" % mode)
		if horse == null:
			continue
		await wait_ms(SETTLE_MS)
		check(gait_left(horse).is_empty(), "%s: the mount stands still at the last room: %s" % [mode, gait_left(horse)])
		check(gait_left(app.actor).is_empty() and app.actor.target() == "ride",
			"%s: the player sits it, no gait: %s, %s" % [mode, gait_left(app.actor), app.actor.target()])
	app.queue_free()
	await process_frame
