# tier: parked
extends "res://tests/test_support.gd"

# The map camera following the character along the edge of a place drawn apart (FIX.218; the user, 2026-10-15: "It
# zooms in well, but when you move it zooms out like out and to the side away from the instance border"). The pace
# (TravelZoom) used to hold the view's middle inside the place's bounds, so that near the edge of a place larger than
# the view it swung the view inwards, sideways off the character and further behind it than MAX_SHIFT_ROOMS. Walked
# here: the Sloping Path to Fornost's Old Castle (3976, in Fornost's miniature at about 1/11) into the castle over its
# Drawbridge (3986, patch:mume:1685212), north along the castle's east edge (3877 to 3882) and west into the corner of
# the Dungeons' storey (4009 to 4011). Per step: the pace's framing with the place's bounds against the same with
# none (the world's) -- the size no larger, the look the same -- and the rig's look against the character, across the
# way walked and along it. The camera's lift out of the land (MAPEDIT.12) is OrbitRig's and untouched here; see
# tests/camera_keep_out_smoke.gd.
#
#   ./run.sh --headless --script tests/camera_edge_smoke.gd -- --map=/path/to/arda.xml
#
# Off screen, with a picture of each step (--shots=DIR, named --tag=NAME): xvfb-run -a -s "-screen 0 1280x800x24"
#   env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 --script tests/camera_edge_smoke.gd -- --map=... --shots=DIR

const MapSource = preload("res://tests/map_source.gd")

## How far the rig's look may stand across the way walked from the character, in rooms (the follow eases; the pace
## moves the look along the way only), and along it past MAX_SHIFT_ROOMS.
const ACROSS_ROOMS: float = 0.15
const ALONG_SPARE_ROOMS: float = 0.3

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var walks: Array = [
		["3976", "4035", "3984", "3985", "3986", "3989"],
		["3877", "3878", "3879", "116913", "3881", "3882"],
		["4009", "4008", "4010", "4011"],
	]
	for rooms: Array in walks:
		await walk(app, rooms)
	root.remove_child(app)
	app.queue_free()
	await process_frame
	end_test(1 if failed else 0)

## The value of the user argument --NAME=VALUE, or `otherwise`.
static func user_argument(name: String, otherwise: String = "") -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % name):
			return argument.trim_prefix("--%s=" % name)
	return otherwise

## Walks `rooms` 0.45 s a step from rest at the first and checks each step taken within one place, where the pace has
## bounds.
func walk(app: Node3D, rooms: Array) -> void:
	var layout: MapLayout = app.catalogue.layout
	for index: int in range(1, rooms.size()):
		var leads: bool = false
		for direction: String in MapLayout.HORIZONTAL:
			leads = leads or str(rooms[index]) in ExitRule.of_room(app.catalogue.rooms, str(rooms[index - 1]), direction)
		check(leads and not app.walker.step_way(str(rooms[index - 1]), str(rooms[index])).is_empty(),
			"%s leads to %s, a step walked" % [rooms[index - 1], rooms[index]])
	app.navigator.request_room(str(rooms[0]), true)
	check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window round %s is drawn whole" % rooms[0])
	for i: int in range(5):
		await process_frame
	app.camera_controller.focus_room()
	for i: int in range(5):
		await process_frame
	print("walk %s" % [rooms])
	var bounded: int = 0
	var before := Vector3.ZERO
	for index: int in range(1, rooms.size()):
		var from: String = str(rooms[index - 1])
		var id: String = str(rooms[index])
		app.navigator.request_room(id)
		var until: int = Time.get_ticks_msec() + 450
		while Time.get_ticks_msec() < until:
			await process_frame
		var zoom: TravelZoom = app.travel_zoom
		var room: float = TravelZoom.ROOM * zoom.room_scale
		var way: Vector3 = app.window.placement(id).origin - app.window.placement(from).origin
		way.y = 0.0
		# Straight on from the step before: on a turn the world's look, between the ground covered, stands across the new way.
		var straight: bool = before.length() > 0.01 and way.length() > 0.01 and way.normalized().dot(before.normalized()) > 0.9
		before = way
		var off: Vector3 = app.rig.look_point() - (app.actor.global_position + app.rig.follow_offset())
		off.y = 0.0
		var along: float = off.dot(way.normalized()) if way.length() > 0.01 else 0.0
		var across: float = (off - way.normalized() * along).length() if way.length() > 0.01 else off.length()
		var shots: String = user_argument("shots")
		if not shots.is_empty():
			# Off screen only (xvfb-run, --display-driver x11): a picture of the step as it ended.
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s-%s-%02d-%s.png" % [shots, user_argument("tag", "shot"), rooms[0], index, id])
		var now: int = Time.get_ticks_msec()
		var framed: Dictionary = zoom.framing(now)
		var kept: Rect2 = zoom.bounds
		zoom.bounds = Rect2()
		var free: Dictionary = zoom.framing(now)
		zoom.bounds = kept
		var same_place: bool = layout.frame_of(from) == layout.frame_of(id) and kept.has_area()
		print("  %s -> %s: size %.3f (base %.3f, framed %s, world's %s) look off the character along %.3f across %.3f (rooms of %.3f) look off the world's %s" % [
			from, id, app.rig.camera.size, app.zoom_base * app.camera_controller.view_scale(), framed.get("size", "-"), free.get("size", "-"),
			along, across, room, (framed["look"] as Vector3) - (free["look"] as Vector3) if not framed.is_empty() and not free.is_empty() else "-"])
		if not same_place or framed.is_empty():
			continue
		bounded += 1
		check(float(framed["size"]) <= float(free["size"]) + 0.01,
			"%s -> %s: the edge takes the camera no further out than the world would: %s, %s" % [from, id, framed["size"], free["size"]])
		check((framed["look"] as Vector3).distance_to(free["look"]) < 0.01,
			"%s -> %s: at the edge the pace looks where the world's would, not inwards: %s, %s" % [from, id, framed["look"], free["look"]])
		check(not straight or across <= ACROSS_ROOMS * room,
			"%s -> %s: the camera stays on the character across the way walked: %.3f of %.3f" % [from, id, across, ACROSS_ROOMS * room])
		check(absf(along) <= (TravelZoom.MAX_SHIFT_ROOMS + ALONG_SPARE_ROOMS) * room,
			"%s -> %s: and along it no further than MAX_SHIFT_ROOMS: %.3f of %.3f" % [from, id, along, (TravelZoom.MAX_SHIFT_ROOMS + ALONG_SPARE_ROOMS) * room])
	check(bounded >= 2, "The walk %s took steps in a place with bounds: %d" % [rooms, bounded])
