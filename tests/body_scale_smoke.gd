# tier: map
extends "res://tests/test_support.gd"

# The size the character stands at, room by room, and the map camera's way to a room jumped to (the user,
# 2026-09-30: "The scale of the character is not correct when entering miniatures or scaled rooms";
# "Following an arrow-connected exit is instant, no camera delay").
#
# A rider and its mount of the crowd at 0.4: the rider sits as far under the saddle as at full size, times 0.4
# (EntityView.seat_height() in the world's units; it was the figure's own, and the rider sat in its mount).
#
# Then, in the explorer, on a made-up map with no session: a lane of four rooms; a nook of two rooms drawn at
# half size as a miniature in the cell north of it, entered by its door from the lane's second room, walked into
# from the third through the lane's door and the nook's, and jumped into from the fourth; a shed a hand sized to
# half a cell at the lane's east end; a hall west of it drawn apart, an instance.
#
# - A cut -- a jump by a way drawn as an arrow, a relocation -- gives the body the size of the room it lands in
#   (MapWindow.drawn_scale()) at once, as the crowd has it (RoomOccupants.set_room_scale()): it was eased over a
#   third of a second from its old size, among a crowd already small.
# - A walked step keeps the size of the room it leaves until the body passes the door: into the nook at its door,
#   the last of the two; out of it at its door, the first; into the shed straight across the side the two share,
#   where it crosses it. It used to change from the first frame of the step. The player's own mount changes with
#   the player.
# - The map camera glides to a room jumped to in the frame drawn: not on the body the first frame after, on it
#   within 0.05 after a second (OrbitRig.glide()); a jump taken on the move leaves the pace's zoom to come back in
#   at its own rate (MapExplorer.calm_pace()). A relocation still cuts, and so does a step into another frame.
# - In the nook a fight is framed within the camera's size there and eased back to it, never out past it
#   (MapExplorer.player_zoom(), CombatCamera.fit()), and the wheel closes in from under its full-size floor.
# - The follow-ups: the pile on the floor stands at the room's size (GroundItemsView.set_anchor()); Room view and the
#   way back from the eyes -- after a walk into the nook with them, or after pacing there -- stand the camera at the
#   nook's zoom from the first frame (MapExplorer.focus_room(), set_first_person()), where it stood a frame at the
#   full-size base; a ghost's jump into the nook glides (MapExplorer.ghost_step()); a fight fled out of the nook into
#   the lane eases out to the lane's zoom with no jump in a frame and the base kept (CombatCamera.resting()), where it
#   eased back to the nook's and the pace then jumped 10.5 to the lane's.
#
# With --map, on the real map: the walk into the Prancing Pony (117078 to 117079) changes the body's size at the
# Pony's door; a jump into a miniature of the world (jump_into_miniature()) sizes it at once and glides; and in the Pony and
# at the entrance of every miniature nested in another, the body, the crowd and the room's contents stand at one
# size, the drawn scale.
#
#   ./run.sh --headless --script tests/body_scale_smoke.gd [-- --map=/path/to/arda.xml]

const SpaceFixture = preload("res://tests/space_fixture.gd")
const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: Node3D
## Files the test wrote, removed at the end.
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	await rider_checks()
	await made_up_checks()
	var mapped: bool = false
	for argument: String in OS.get_cmdline_user_args():
		mapped = mapped or argument.begins_with("--map=")
	if mapped:
		await map_checks()
	else:
		print("body scale smoke: no --map given, the real map's places were not checked")
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("body scale smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func settle_scene() -> void:
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
		return
	check(false, "The window settled")

func seconds(time: float) -> void:
	await create_timer(time).timeout

static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

## How far along the polyline `path` the point of it nearest `at` is, flat on the floor.
static func along(path: PackedVector3Array, at: Vector3) -> float:
	var best: float = INF
	var arc: float = 0.0
	var walked: float = 0.0
	for index: int in range(path.size() - 1):
		var start: Vector2 = flat(path[index])
		var stretch: Vector2 = flat(path[index + 1]) - start
		var share: float = clampf((flat(at) - start).dot(stretch) / maxf(stretch.length_squared(), 0.000001), 0.0, 1.0)
		var off: float = (start + stretch * share).distance_to(flat(at))
		if off < best:
			best = off
			arc = walked + stretch.length() * share
		walked += stretch.length()
	return arc

## The length of the polyline `path` up to its point `index`, flat.
static func arc_to(path: PackedVector3Array, index: int) -> float:
	var length: float = 0.0
	for k: int in range(index):
		length += flat(path[k]).distance_to(flat(path[k + 1]))
	return length

## Takes the explorer's step to `to` and follows it frame by frame until `mover` stands still: each frame the
## body's size, its mount's where it rides one, and where it is.
## `slow` (Engine.time_scale while it is traced): a step on the real map runs over a handful of frames as long as the
## rooms it builds make them (FIX.601: the walk into the Pony took three frames, five metres each, and none of them stood
## past the door's slack), so it is slowed there to be sampled finely; the size goes by where the body is, not by time.
func trace_step(to: String, mover: EntityView = null, slow: float = 1.0) -> Array[Dictionary]:
	var walker: EntityView = mover if mover != null else app.actor
	var samples: Array[Dictionary] = []
	Engine.time_scale = slow
	app.navigator.request_room(to)
	samples.append(sample())
	for frame: int in range(1200):
		await process_frame
		samples.append(sample())
		if not walker.moving():
			break
	Engine.time_scale = 1.0
	return samples

func sample() -> Dictionary:
	var mount: EntityView = app.actor.saddle.mount
	return {"scale": app.actor.scale.x, "mount": mount.scale.x if mount != null else -1.0, "at": app.actor.global_position}

## Whether a traced step kept the size `before` until the body passed the point `door` along `path`, and had
## `after` beyond it, each frame allowed the distance the body covered in it.
func sized_at_door(samples: Array[Dictionary], path: PackedVector3Array, door: float, before: float, after: float, what: String) -> void:
	var slack: float = 0.3
	for index: int in range(1, samples.size()):
		slack = maxf(slack, flat(samples[index]["at"]).distance_to(flat(samples[index - 1]["at"])) + 0.05)
	var wrong: PackedStringArray = []
	var short: int = 0
	var past: int = 0
	for entry: Dictionary in samples:
		var arc: float = along(path, entry["at"])
		var size: float = entry["scale"]
		if arc < door - slack:
			short += 1
			if not is_equal_approx(size, before):
				wrong.append("%.3f at %.2f" % [size, arc])
		elif arc > door + slack:
			past += 1
			if not is_equal_approx(size, after):
				wrong.append("%.3f at %.2f" % [size, arc])
	check(is_equal_approx(float(samples[0]["scale"]), before), "%s: the body keeps its size as the step begins: %.3f" % [what, samples[0]["scale"]])
	check(short > 0 and past > 0 and wrong.is_empty(),
		"%s: at %.3f short of the door (%.2f along, %d frames) and %.3f past it (%d frames), within %.2f: wrong %s" % [
			what, before, door, short, after, past, slack, wrong])
	check(is_equal_approx(float(samples[-1]["scale"]), after), "%s: and ends at the room's size: %.3f" % [what, samples[-1]["scale"]])

## Where the camera looks, less where it would look on the body: 0 when it is on it.
func camera_off() -> float:
	return app.rig.focus.distance_to(app.actor.global_position + app.rig.follow_offset())

# --- A rider of the crowd at 0.4 ------------------------------------------------------------------

func rider_checks() -> void:
	var link := OfflineLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, -1.0), true, Rect2(-8.0, -8.0, 16.0, 16.0))
	chars.apply_set([{"id": 11, "name": "*Stolb*", "type": "enemy", "position": "riding", "riding": 12},
		{"id": 12, "name": "a hungry warg", "type": "npc", "position": "standing"}])
	for frame: int in range(120):
		if occupants._unbodied.is_empty():
			break
		await process_frame
	await frames(3)
	var rider: EntityView = occupants.views[11]
	var mount: EntityView = occupants.views[12]
	var full: float = mount.saddle.saddle_point().y - rider.global_position.y
	occupants.set_room_scale(0.4)
	await frames(3)
	var small: float = mount.saddle.saddle_point().y - rider.global_position.y
	check(rider.saddle.mount == mount and is_equal_approx(rider.scale.x, 0.4) and is_equal_approx(mount.scale.x, 0.4),
		"A rider and its mount in a room at 0.4 stand at 0.4: %.2f, %.2f" % [rider.scale.x, mount.scale.x])
	check(full > 0.05 and absf(small - full * 0.4) < 0.02,
		"and the rider sits as far under the saddle as at full size, times 0.4: %.3f of %.3f" % [small, full])
	check(Vector2(rider.global_position.x, rider.global_position.z).distance_to(Vector2(mount.saddle.saddle_point().x, mount.saddle.saddle_point().z)) < 0.05,
		"over the saddle")
	root.remove_child(occupants)
	occupants.queue_free()
	await process_frame
	chars.free()
	link.free()

# --- The made-up map ---------------------------------------------------------------------------

## One room of a made-up map as MMapper writes it.
static func room_xml(id: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary) -> String:
	var text: String = '<room id="%s" name="%s"><coord x="%d" y="%d" z="%d"/><terrain>%s</terrain>' % [id, name,
		cell.x, cell.y, cell.z, terrain]
	if terrain == "INDOORS":
		text += "<sundeath>NO_SUNDEATH</sundeath>"
	for direction: String in exits:
		text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(room_xml("1", "Lane", Vector3i(0, 0, 0), "ROAD", {"east": "2", "north": "7", "west": "20"}))
	rooms.append(room_xml("2", "Lane", Vector3i(1, 0, 0), "ROAD", {"west": "1", "east": "3", "north": "10"}))
	rooms.append(room_xml("3", "Lane", Vector3i(2, 0, 0), "ROAD", {"west": "2", "east": "4", "north": "11"}))
	rooms.append(room_xml("4", "Lane", Vector3i(3, 0, 0), "ROAD", {"west": "3", "north": "11", "east": "8"}))
	rooms.append(room_xml("8", "Shed", Vector3i(4, 0, 0), "INDOORS", {"west": "4"}))
	rooms.append(room_xml("5", "Field", Vector3i(1, 2, 0), "FIELD", {"south": "10", "west": "6"}))
	rooms.append(room_xml("6", "Field", Vector3i(0, 2, 0), "FIELD", {"east": "5", "south": "7"}))
	rooms.append(room_xml("7", "Field", Vector3i(0, 1, 0), "FIELD", {"east": "11", "south": "1", "north": "6"}))
	rooms.append(room_xml("10", "Nook", Vector3i(40, 40, 0), "INDOORS", {"south": "2", "east": "11", "north": "5"}))
	rooms.append(room_xml("11", "Back of the Nook", Vector3i(41, 40, 0), "INDOORS", {"west": "10", "south": "3"}))
	rooms.append(room_xml("20", "Hall", Vector3i(80, 80, 0), "INDOORS", {"east": "1"}))
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

## The nook a miniature at half size in the cell north of the lane's second room, the shed half a cell wide
## against the lane's last room, and the hall an instance.
static func made_up_overlay() -> Dictionary:
	return SpaceFixture.file({
		"nook:test": {"rooms": ["10", "11"], "front": "2 north", "origin": "hand", "display": "miniature",
			"portals": {"2 north": {"at": [1, 1], "size": [1, 1]}}},
		"hall:test": {"rooms": ["20"], "front": "1 west", "origin": "hand", "display": "instance"},
	}, {"8": {"position": {"at": [3.75, 0.0, 0.0]}, "size": {"cells": [0.5, 0.5]}}})

func made_up_checks() -> void:
	var xml_path: String = "user://body-scale-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://body-scale-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	var file := FileAccess.open(xml_path, FileAccess.WRITE)
	file.store_string(made_up_map())
	file.close()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(made_up_overlay())) == OK, "The made-up overlay is written")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await frames(2)
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "The explorer loads the made-up map")
		return
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	check(is_equal_approx(window.drawn_scale("10"), 0.5) and is_equal_approx(window.drawn_scale("11"), 0.5) and layout.realised("11"),
		"The nook is drawn at half size in the lane's frame: %.2f" % window.drawn_scale("11"))
	check(is_equal_approx(window.drawn_scale("8"), 0.5) and not layout.realised("8"), "and the shed at half size, a room of the world: %.2f" % window.drawn_scale("8"))
	check(app.walker.step_way("3", "11") == "north" and app.walker.step_way("4", "11").is_empty() and app.walker.step_way("4", "8") == "east"
		and app.walker.step_way("1", "20") == "enter", "Into the nook from the third room is walked, from the fourth a jump; into the shed a step; into the hall a crossing: %s, %s, %s, %s" % [
			app.walker.step_way("3", "11"), app.walker.step_way("4", "11"), app.walker.step_way("4", "8"), app.walker.step_way("1", "20")])
	check(app.navigator.glides("4", "11", false) and not app.navigator.glides("4", "11", true) and not app.navigator.glides("1", "20", false) and not app.navigator.glides("3", "20", false),
		"A jump by a way of the map glides; a relocation, another frame and a room no way leads to cut")

	# Relocated to the lane: at full size, the camera on the body at once.
	app.navigator.request_room("3", true)
	check(camera_off() < 0.001 and is_equal_approx(app.actor.scale.x, 1.0), "A relocation cuts: the camera is on the body at once: %.3f" % camera_off())
	await settle_scene()
	await seconds(0.8)
	app.link.feed([["Room.Chars.Set", [{"id": 31, "name": "a scholar", "type": "npc"}, {"id": 32, "name": "a guard", "type": "npc"}]]])
	await frames(3)

	# Walked into the nook: the size changes at the nook's door, the last on the way.
	var start: Vector3 = app.actor.global_position
	var goal: Vector3 = app.walker.player_spot("11", "south")
	var doors: PackedVector3Array = app.walker.doorways("3", "11", "north", app.actor.position, goal)
	var path := PackedVector3Array([start])
	path.append_array(doors)
	path.append(goal)
	check(doors.size() == 2, "The walk into the nook goes through the lane's door and the nook's: %s" % [doors])
	var samples: Array[Dictionary] = await trace_step("11")
	if doors.size() == 2:
		sized_at_door(samples, path, arc_to(path, 2), 1.0, 0.5, "Into the nook")
	check(is_equal_approx(app.occupants.room_scale, 0.5), "The crowd stands at the nook's size: %.2f" % app.occupants.room_scale)
	await seconds(0.5)

	# Walked out again: the size changes at the nook's door, now the first on the way.
	start = app.actor.global_position
	goal = app.walker.player_spot("3", "north")
	doors = app.walker.doorways("11", "3", "south", app.actor.position, goal)
	path = PackedVector3Array([start])
	path.append_array(doors)
	path.append(goal)
	samples = await trace_step("3")
	if doors.size() >= 1:
		sized_at_door(samples, path, arc_to(path, 1), 0.5, 1.0, "Out of the nook")
	await seconds(0.5)

	# Along the lane and straight into the shed, a room of half a cell: the size changes where the walk crosses the
	# side the two rooms share.
	await trace_step("4")
	await seconds(0.5)
	start = app.actor.global_position
	goal = app.walker.player_spot("8", "west")
	check(app.walker.doorways("4", "8", "east", app.actor.position, goal).is_empty(), "Into the shed the body walks straight")
	var crossed: float = app.walker.side_crossed("4", "east", start, goal)
	samples = await trace_step("8")
	sized_at_door(samples, PackedVector3Array([start, goal]), start.distance_to(goal) * crossed, 1.0, 0.5, "Into the shed")
	await seconds(0.5)
	await trace_step("4")
	await seconds(0.5)

	# Paced along the lane, which takes the camera out, then jumped into the nook from the lane's last room: the body
	# and the crowd at the nook's size at once, the camera gliding there, the pace's zoom coming in at its own rate.
	for step: int in range(4):
		app.navigator.request_room("3" if step % 2 == 0 else "4")
		await seconds(0.18)
	var paced: float = app.travel_zoom.scale
	check(paced > 1.02, "Pacing along the lane takes the camera out: %.3f" % paced)
	app.navigator.request_room("11")
	check(is_equal_approx(app.actor.scale.x, 0.5) and is_equal_approx(app.occupants.room_scale, 0.5),
		"Jumped into the nook, the body stands at its size at once, as the crowd does: %.3f, %.3f" % [app.actor.scale.x, app.occupants.room_scale])
	var crowd_small: bool = not app.occupants.views.is_empty()
	for id: int in app.occupants.views:
		crowd_small = crowd_small and is_equal_approx((app.occupants.views[id] as EntityView).scale.x, 0.5)
	check(crowd_small, "and everyone with it")
	check(is_equal_approx(app.travel_zoom.scale, paced), "The pace's zoom is not dropped at once: %.3f of %.3f" % [app.travel_zoom.scale, paced])
	await process_frame
	check(is_equal_approx(app.actor.scale.x, 0.5), "The first frame after the jump the body is at the nook's size: %.3f" % app.actor.scale.x)
	check(camera_off() > 1.0 and app.rig.gliding(), "and the camera is not yet on it, but gliding there: %.2f off" % camera_off())
	check(app.travel_zoom.scale > 1.0, "and the pace's zoom is coming back in: %.3f" % app.travel_zoom.scale)
	await seconds(1.0)
	check(camera_off() < 0.05, "A second after the jump the camera is on the body: %.3f off" % camera_off())
	check(app.travel_zoom.scale < 1.02, "and the pace's zoom has come back in: %.3f" % app.travel_zoom.scale)

	# A relocation from the lane into the shed: at its size at once, and cut.
	app.navigator.request_room("1", true)
	await settle_scene()
	await seconds(0.8)
	check(is_equal_approx(app.actor.scale.x, 1.0), "Relocated to the lane, the body is at full size: %.3f" % app.actor.scale.x)
	app.navigator.request_room("8", true)
	check(is_equal_approx(app.actor.scale.x, 0.5) and camera_off() < 0.001 and is_equal_approx(app.travel_zoom.scale, 1.0),
		"Relocated into the shed, the body is at its size and the camera on it at once: %.3f, %.3f" % [app.actor.scale.x, camera_off()])
	await settle_scene()
	# Into the hall, another frame: cut.
	app.navigator.request_room("1", true)
	await settle_scene()
	await seconds(0.3)
	app.navigator.request_room("20")
	check(camera_off() < 0.001 and not app.rig.gliding() and is_equal_approx(app.actor.scale.x, window.drawn_scale("20")),
		"A step into another frame cuts: %.3f off" % camera_off())
	await settle_scene()
	app.link.feed([["Room.Chars.Set", []]])

	await own_mount_checks()
	await nook_camera_checks()
	await pile_checks()
	await view_size_checks()
	await ghost_jump_checks()
	await fled_fight_checks()
	root.remove_child(app)
	app.queue_free()
	await process_frame
	app = null

## The player on their own mount walks into the nook: the pair keeps one size, changing at the door, and the
## player sits on the saddle there as far under it as in the lane, times the nook's size.
func own_mount_checks() -> void:
	app.navigator.request_room("2", true)
	await settle_scene()
	await seconds(0.5)
	app.room_chars.apply_set([{"id": 80, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"}])
	for frame: int in range(120):
		if app.occupants._unbodied.is_empty():
			break
		await process_frame
	await frames(5)
	var horse: EntityView = app.occupants.views.get(80)
	check(horse != null and app.actor.saddle.mount == horse, "The player sits on their own mount")
	if horse == null:
		return
	var full: float = horse.saddle.saddle_point().y - app.actor.global_position.y
	var samples: Array[Dictionary] = await trace_step("10", horse)
	var apart: PackedStringArray = []
	for entry: Dictionary in samples:
		if not is_equal_approx(float(entry["scale"]), float(entry["mount"])):
			apart.append("%.3f on %.3f" % [entry["scale"], entry["mount"]])
	check(apart.is_empty(), "Walking into the nook the mount keeps the player's size: %s" % [apart])
	check(is_equal_approx(float(samples[0]["mount"]), 1.0) and is_equal_approx(horse.scale.x, 0.5),
		"full size in the lane and the nook's inside: %.3f, %.3f" % [samples[0]["mount"], horse.scale.x])
	await frames(3)
	var small: float = horse.saddle.saddle_point().y - app.actor.global_position.y
	check(full > 0.05 and absf(small - full * 0.5) < 0.03, "and the player sits as far under the saddle, times 0.5: %.3f of %.3f" % [small, full])
	app.room_chars.apply_set([])
	await frames(3)

## In the nook: the camera's size there is what a fight is framed within and eased back to, and the wheel closes in
## from under its full-size floor.
func nook_camera_checks() -> void:
	app.navigator.request_room("10", true)
	await settle_scene()
	await seconds(1.0)
	var resting: float = app.zoom_base * 0.5
	check(is_equal_approx(app.camera_controller.view_scale(), 0.5) and is_equal_approx(app.camera_controller.player_zoom(), resting) and absf(app.rig.camera.size - resting) < 0.05,
		"In the nook the camera rests at the player's zoom, halved: %.2f, %.2f of %.2f" % [app.camera_controller.player_zoom(), app.rig.camera.size, resting])
	app.combat_camera.delay = 0.0
	app.room_chars.apply_set([{"id": 90, "name": "the one-eyed orc", "type": "enemy", "position": "fighting", "fighting": "you"}])
	app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	var widest: float = 0.0
	var clock: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - clock < int((CombatCamera.EASE_SECONDS + 0.3) * 1000.0):
		await process_frame
		widest = maxf(widest, app.rig.camera.size)
	check(app.combat_camera.framing and widest <= resting + 0.01 and app.rig.camera.size >= CombatCamera.MIN_SIZE * 0.5 - 0.01,
		"A fight in the nook closes in, within the nook's size, never out: widest %.2f, now %.2f, resting %.2f" % [widest, app.rig.camera.size, resting])
	app.vitals.receive("Char.Vitals", {"opponent": null})
	widest = 0.0
	clock = Time.get_ticks_msec()
	# The pace leaves the camera to the combat camera until its ease back is over (MapExplorer.FIGHT_EASE_MS).
	while Time.get_ticks_msec() - clock < int(CombatCamera.EASE_SECONDS * 1000.0) + 650:
		await process_frame
		widest = maxf(widest, app.rig.camera.size)
	check(widest <= resting + 0.05 and absf(app.rig.camera.size - resting) < 0.05,
		"and eases back to the nook's size after it, not out to the full-size zoom: widest %.2f, now %.2f" % [widest, app.rig.camera.size])
	app.room_chars.apply_set([])
	await frames(3)
	app.rig.camera.size = 6.0
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	app.rig._unhandled_input(wheel)
	check(app.rig.camera.size < 6.0 and app.rig.camera.size >= OrbitRig.CLOSEST * 0.5 - 0.01,
		"The wheel closes in from 6 in the nook, under its full-size floor: %.2f" % app.rig.camera.size)
	app.camera_controller.focus_room()

## The pile of what lies on the floor stands at the room's size (GroundItemsView.set_anchor()): in the nook at half size,
## half as far from the middle (at whichever of its radii keeps it off the player); in the lane at full size. It was drawn at full size in a miniature.
func pile_checks() -> void:
	var wrong: PackedStringArray = []
	for entry: Array in [["10", 0.5], ["3", 1.0]]:
		var room: String = entry[0]
		var size: float = entry[1]
		app.navigator.request_room(room, true)
		await settle_scene()
		app.objects_view.show_items(PackedStringArray(["a rusty sword", "a loaf of bread", "a coil of rope"]))
		await frames(2)
		var pile: Node3D = app.objects_view.pile
		var centre: Vector3 = app.window.center(room)
		var off: float = Vector2(pile.position.x - centre.x, pile.position.z - centre.z).length()
		var extent: AABB = pile.get_meta("extent", AABB())
		var wide: float = (pile.global_transform.basis * Vector3(extent.size.x, 0.0, 0.0)).length()
		# Off the middle by one of the markers' radii at the room's size: the first that keeps clear of the player
		# (GroundItemsView.marker_places(), FIX.347), the usual RADIUS where nobody is in the way.
		var radius_ok: bool = false
		for radius: float in GroundItemsView.RADII:
			radius_ok = radius_ok or absf(off - radius * size) <= 0.01
		if not pile.visible or not is_equal_approx(pile.scale.x, size) or not radius_ok \
				or absf(wide - extent.size.x * size) > 0.01:
			wrong.append("%s: at %.2f, %.2f from the middle, %.2f wide" % [room, pile.scale.x, off, wide])
	check(wrong.is_empty(), "The pile on the floor stands at the room's size, in the nook at half and in the lane at full: %s" % [wrong])
	app.objects_view.show_items(PackedStringArray())

## The camera's size one frame to the next, from now: the first `count` frames.
func sizes_after(count: int) -> PackedFloat32Array:
	var sizes := PackedFloat32Array([app.rig.camera.size])
	for frame: int in range(count):
		await process_frame
		sizes.append(app.rig.camera.size)
	return sizes

static func all_near(sizes: PackedFloat32Array, size: float) -> bool:
	for each: float in sizes:
		if absf(each - size) > 0.05:
			return false
	return true

## Room view, and going back to the map from the eyes, give the camera the player's zoom as the room shows it at once
## (MapExplorer.focus_room(), set_first_person()): in the nook half the base. It stood a frame at the full-size base
## before the pace took it in, and after a walk into the nook with the eyes at the lane's zoom.
func view_size_checks() -> void:
	app.navigator.request_room("10", true)
	await settle_scene()
	await seconds(1.0)
	app.rig.camera.size = 16.0
	await frames(3)
	app.camera_controller.focus_room()
	var half: float = 21.0 * 0.5
	var sizes: PackedFloat32Array = await sizes_after(6)
	check(all_near(sizes, half), "Room view in the nook puts the camera at half the base at once, and keeps it there: %s" % [sizes])
	# Into the eyes in the lane, walked into the nook, and back on the map.
	app.navigator.request_room("3", true)
	await settle_scene()
	await seconds(1.0)
	app.camera_controller.set_first_person(true)
	await frames(2)
	await trace_step("11")
	await seconds(1.0)
	check(is_equal_approx(app.camera_controller.view_scale(), 0.5), "Walked into the nook looking out of the eyes, the camera's measure is the nook's: %.3f" % app.camera_controller.view_scale())
	app.camera_controller.set_first_person(false)
	sizes = await sizes_after(6)
	check(all_near(sizes, half), "Back on the map in the nook, walked into with the eyes, the camera is at half the base at once: %s" % [sizes])
	# Paced between the nook's rooms, which takes the map camera out, and into the eyes: the map camera is left at the
	# base as the nook shows it, and comes back there.
	await seconds(0.5)
	for step: int in range(4):
		app.navigator.request_room("10" if step % 2 == 0 else "11")
		await seconds(0.18)
	check(app.travel_zoom.scale > 1.01, "Pacing in the nook takes the camera out: %.3f" % app.travel_zoom.scale)
	app.camera_controller.set_first_person(true)
	check(absf(app.rig.camera.size - half) < 0.05,
		"and into the eyes on the move the map camera is left at half the base, not the full-size base: %.2f" % app.rig.camera.size)
	await frames(3)
	app.camera_controller.set_first_person(false)
	sizes = await sizes_after(6)
	check(all_near(sizes, half), "and back on the map it is there: %s" % [sizes])
	print("body scale smoke: Room view and the way back from the eyes stand the camera at %.2f in the nook from the first frame" % half)
	await seconds(0.5)

## Alt held, as a keyboard holds it, or let go.
func hold_alt(held: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ALT
	key.physical_keycode = KEY_ALT
	key.alt_pressed = held
	key.pressed = held
	Input.parse_input_event(key)
	await frames(2)

## A ghost's jump by a way drawn as an arrow glides the camera there, as the body's does (OrbitRig.glide(),
## MapExplorer.ghost_step()): it followed the ghost at the follow's own ease, fast and far off first and slow at the end.
func ghost_jump_checks() -> void:
	app.navigator.request_room("4", true)
	await settle_scene()
	await seconds(0.8)
	await hold_alt(true)
	app.navigator.ghost_step("north")
	check(app.body_view.peeking and app.body_view.current == "11" and app.body_view.body_room == "4",
		"Alt and north from the lane's last room send a ghost into the nook, a jump: %s, the body in %s" % [app.body_view.current, app.body_view.body_room])
	check(app.rig.gliding() and app.rig.follow_target == app.ghost, "and the camera glides after it")
	await process_frame
	var off: float = app.rig.focus.distance_to(app.ghost.global_position + app.rig.follow_offset())
	check(off > 1.0, "not on it the first frame after: %.2f off" % off)
	await seconds(1.0)
	off = app.rig.focus.distance_to(app.ghost.global_position + app.rig.follow_offset())
	check(app.body_view.peeking and off < 0.05, "and on it a second later: %.3f off" % off)
	print("body scale smoke: a ghost's jump into the nook glides, %.3f off it a second later" % off)
	await hold_alt(false)
	await frames(2)
	check(not app.body_view.peeking and app.body_view.current == "4", "Letting go of Alt brings the ghost back to the body: %s" % app.body_view.current)
	await seconds(0.5)

## A fight fled into a room of another size eases the camera to the player's zoom as that room shows it (CombatCamera.
## resting()): out of the nook into the lane, from the fight's framing out to the full base with no jump. It eased back
## to the nook's size, and the pace then took the lane's at once, 10.5 in one frame.
func fled_fight_checks() -> void:
	app.navigator.request_room("11", true)
	await settle_scene()
	await seconds(1.0)
	app.combat_camera.delay = 0.0
	app.room_chars.apply_set([{"id": 91, "name": "the one-eyed orc", "type": "enemy", "position": "fighting", "fighting": "you"}])
	app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await seconds(CombatCamera.EASE_SECONDS + 0.3)
	var framed: float = app.rig.camera.size
	check(app.combat_camera.framing and framed < 21.0 * 0.5, "A fight in the nook is framed within its size: %.2f" % framed)
	# Fled south out of the nook into the lane, the fight over as the body goes.
	app.navigator.request_room("3")
	app.vitals.receive("Char.Vitals", {"opponent": null})
	app.room_chars.apply_set([])
	var jump: float = 0.0
	var last: float = app.rig.camera.size
	var clock: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - clock < int(CombatCamera.EASE_SECONDS * 1000.0) + 1000:
		await process_frame
		jump = maxf(jump, absf(app.rig.camera.size - last))
		last = app.rig.camera.size
	check(jump < 5.0 and absf(app.rig.camera.size - 21.0) < 0.05 and is_equal_approx(app.zoom_base, 21.0),
		"Fled into the lane, the fight's end eases the camera out to the lane's zoom with no jump: the largest step %.2f, now %.2f, the base %.2f" % [
			jump, app.rig.camera.size, app.zoom_base])
	print("body scale smoke: a fight fled out of the nook eases from %.2f out to %.2f, the largest step in a frame %.2f, the base %.2f" % [
		framed, app.rig.camera.size, jump, app.zoom_base])
	await seconds(0.3)

# --- The real map --------------------------------------------------------------------------------

func map_checks() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		check(false, "The map is there")
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await frames(2)
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout

	# The walk into the Prancing Pony, at two thirds, through its door.
	app.navigator.request_room("117078", true)
	await settle_scene()
	await seconds(0.8)
	var pony: float = window.drawn_scale("117079")
	var start: Vector3 = app.actor.global_position
	var goal: Vector3 = app.walker.player_spot("117079", "south")
	var doors: PackedVector3Array = app.walker.doorways("117078", "117079", "north", app.actor.position, goal)
	# Where the door room stands straight in front of the street's spot (FIX.117 (a): laid under the model's porch),
	# the straight way goes through the stretch the two sides share and the walker adds no door: the size changes
	# there all the same, at the crossing (RectIndex.way_crossing()).
	if doors.is_empty():
		var crossing: Vector2 = RectIndex.way_crossing(layout, "117078", "117079")
		if not is_nan(crossing.x):
			var at := Vector3((crossing.x - window.origin.x) * Grid.SIZE, (start.y + goal.y) * 0.5, -(crossing.y - window.origin.y) * Grid.SIZE)
			var line: Vector3 = RectIndex.flat(goal - start, false)
			var along: float = clampf(RectIndex.flat(at - start, false).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
			if RectIndex.flat(at - (start + line * along), false).length() <= 1.0:
				doors.append(start + line * along)
	check(app.walker.step_way("117078", "117079") == "north" and not doors.is_empty() and pony < 0.99,
		"Into the Pony is a walk through its door, to a smaller room: %s, %s, %.3f" % [app.walker.step_way("117078", "117079"), doors, pony])
	var path := PackedVector3Array([start])
	path.append_array(doors)
	path.append(goal)
	var samples: Array[Dictionary] = await trace_step("117079", null, 0.1)
	if not doors.is_empty():
		sized_at_door(samples, path, arc_to(path, doors.size()), 1.0, pony, "Into the Pony")

	# A jump into a miniature, a way drawn as an arrow: the first room of a miniature in the world (the layout's order) a room
	# of the world outside it reaches by a jump. It was the Abandoned Farmhouse (983 to 929) until FEAT.119 made that house on
	# its own cells rooms of the world.
	var jump: Array[String] = jump_into_miniature(layout)
	check(not jump.is_empty(), "A room of the world jumps into a miniature, a jump that glides: %s" % [jump])
	if not jump.is_empty():
		var outside: String = jump[0]
		var into: String = jump[1]
		print("body scale smoke: the jump into a miniature, %s to %s (%s)" % [outside, into, layout.space_of(into)])
		app.navigator.request_room(outside, true)
		await settle_scene()
		await seconds(0.8)
		check(app.walker.step_way(outside, into).is_empty() and app.navigator.glides(outside, into, false), "Into %s from %s is a jump that glides" % [into, outside])
		app.navigator.request_room(into)
		check(is_equal_approx(app.actor.scale.x, window.drawn_scale(into)) and is_equal_approx(app.occupants.room_scale, window.drawn_scale(into)),
			"Jumped into the miniature, the body is at its size at once: %.3f of %.3f" % [app.actor.scale.x, window.drawn_scale(into)])
		await process_frame
		check(camera_off() > 1.0, "and the camera is not on it the first frame after: %.2f" % camera_off())
		await seconds(1.0)
		check(camera_off() < 0.05, "but is a second after: %.3f" % camera_off())

	# One size for the body, the crowd and the room's contents: in the Pony, a miniature in the Bree instance, and at
	# the entrance of every miniature nested in another.
	var rooms: Array[String] = ["117079"]
	for space: StringName in SpaceNesting.space_ids(layout):
		if layout.miniature_space(space) and layout.miniature_space(layout.parent_of(space)):
			rooms.append(SpaceEntries.front_into(layout.space(space)))
	var wrong: PackedStringArray = []
	for room: String in rooms:
		if not app.catalogue.rooms.has(room) or not app.catalogue.drawn(room):
			continue
		app.navigator.request_room(room, true)
		app.link.feed([["Room.Chars.Set", [{"id": 41, "name": "a scholar", "type": "npc"}]]])
		await frames(2)
		var drawn: float = window.drawn_scale(room)
		var crowd: EntityView = app.occupants.views.get(41)
		if not (is_equal_approx(app.actor.scale.x, drawn) and is_equal_approx(RoomFacts.room_scale(layout, room), drawn)
				and crowd != null and is_equal_approx(crowd.scale.x, drawn)):
			wrong.append("%s: body %.3f, contents %.3f, crowd %.3f, drawn %.3f" % [room, app.actor.scale.x,
				RoomFacts.room_scale(layout, room), crowd.scale.x if crowd != null else -1.0, drawn])
		app.link.feed([["Room.Chars.Set", []]])
	check(rooms.size() > 1 and wrong.is_empty(), "In the Pony and %d nested miniatures, one size for all: %s" % [rooms.size() - 1, wrong])
	root.remove_child(app)
	app.queue_free()
	await process_frame
	app = null

## [a room of the world, the room of a miniature in the world it jumps into]: a way of the map between them, in one frame, that
## the walker does not walk (step_way() empty, a way drawn as an arrow) and the camera glides along; [] where the map has none.
func jump_into_miniature(layout: MapLayout) -> Array[String]:
	for space: StringName in SpaceNesting.space_ids(layout):
		if not layout.miniature_space(space) or layout.parent_of(space) != MapLayout.WORLD:
			continue
		for member: String in SpaceNesting.members_of(layout, space):
			for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
				for target: Variant in ExitRule.of_room(app.catalogue.rooms, member, direction):
					var outside: String = str(target)
					if not app.catalogue.rooms.has(outside) or layout.space_of(outside) != MapLayout.WORLD or not member in ExitRule.of_room(app.catalogue.rooms, outside, MapPresentation.opposite(direction)):
						continue
					if app.walker.step_way(outside, member).is_empty() and app.navigator.glides(outside, member, false):
						return [outside, member]
	return []
