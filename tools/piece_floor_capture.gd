extends "res://tools/capture_console.gd"

const Stage = preload("res://tools/lib/piece_floor_stage.gd")
const FOES: Array[String] = ["a large troll", "an orc", "an orc", "a goblin", "a dark orc", "an uruk"]
const FRIENDS: Array[String] = ["*Balin*", "*Haldir*"]

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, _reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		await console.run(line)
	for id: String in Stage.stage(app.catalogue):
		var strip: PieceFloor.Strip = PieceFloor.strip_of(app.catalogue, id)
		var far: String = BakedRooms.exit_word(app.catalogue, id, strip.way, "far_end")
		var bare: Array[String] = [id, far]
		app.window.rebuild_rooms(bare)
		await console.run("#goto " + far)
		take_walls_off(bare)
		await from_the_bridge(far, BakedRooms.opposite(strip.way), out)
		await console.run("#goto " + id)
		take_walls_off(bare)
		await on_the_stair(id, strip, out)
	print("Capture console: done, pictures in " + out)
	quit(0)

func take_walls_off(rooms: Array[String]) -> void:
	var draw: SideDraw = app.window.sides
	if draw == null or draw.pieces == null:
		return
	var closed: PackedByteArray = draw.pieces.closed
	for edge: int in range(draw.pieces.edges.size()):
		var near: String = draw.pieces.room_a[edge]
		var other: String = draw.pieces.room_b[edge]
		if (near in rooms and (other.is_empty() or other in rooms)) or (other in rooms and near.is_empty()):
			closed[edge] = 0
	draw.pieces.closed = closed
	draw.remask(draw.built.keys())

func from_the_bridge(id: String, way: String, out: String) -> void:
	for shot: Array in [["bridge-play", "0 0.8 21"], ["bridge-play-north", "180 0.8 21"], ["bridge-steep", "0 1.1 15"]]:
		await console.run("#cam orbit " + str(shot[1]))
		await console.run("#shot " + str(shot[0]))
	var view: MapRoomView = app.window.view_of(id)
	var strip: PieceFloor.Strip = PieceFloor.toward(view.floor_strips, way)
	var top: Vector3 = strip.top()
	await own_shot(view, out, "bridge-eyes-top", Vector3(top.x + 0.6, 1.7, -2.6), strip.door(), 75.0)
	await own_shot(view, out, "bridge-eyes-kerb", Vector3(1.5, 1.7, -2.9), Vector3(1.2, -3.2, -4.6), 75.0)
	await own_shot(view, out, "bridge-eyes-south", Vector3(-1.0, 1.7, 2.9), Vector3(-3.0, -6.0, 6.4), 75.0)

func crowd(fighting: bool) -> Array:
	var all: Array = []
	for k: int in range(FOES.size()):
		var foe: Dictionary = {"id": 41 + k, "name": FOES[k], "type": "npc", "position": "fighting" if fighting else "standing"}
		if fighting:
			foe["fighting"] = "you" if k < 4 else 61 + k - 4
		all.append(foe)
	for k: int in range(FRIENDS.size()):
		var friend: Dictionary = {"id": 61 + k, "name": FRIENDS[k], "type": "ally", "position": "fighting" if fighting else "standing"}
		if fighting:
			friend["fighting"] = 45 + k
		all.append(friend)
	return all

func rested() -> void:
	for n: int in range(90):
		await process_frame

func on_the_stair(id: String, strip: PieceFloor.Strip, out: String) -> void:
	var view: MapRoomView = app.window.view_of(id)
	var stand: Vector3 = strip.stand
	var eyes: Vector3 = stand + Vector3.UP * 1.7
	for shot: Array in [["play", "0 0.8 21"], ["play-near", "0 0.8 14"], ["play-east", "300 0.7 21"], ["play-wide", "0 0.7 46"]]:
		await console.run("#cam orbit " + str(shot[1]))
		await console.run("#shot " + str(shot[0]))
	await own_shot(view, out, "eyes-up", eyes, strip.at(strip.foot * 0.35, 0.0) + Vector3.UP, 75.0)
	await own_shot(view, out, "eyes-break", eyes, strip.at(strip.stand_to, 0.3) + Vector3(-0.4, -0.6, 1.6), 75.0)
	await own_shot(view, out, "eyes-tower", eyes, Vector3(18.0, 0.5, 12.0), 75.0)
	await own_shot(view, out, "side", Vector3(9.5, 1.5, 9.0), Vector3(-1.2, -0.6, 0.4), 62.0)
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd(false)]])
	await rested()
	await console.run("#cam orbit 0 0.8 17")
	await console.run("#shot crowd")
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd(true)]])
	await rested()
	await console.run("#shot fight")
	await console.run("#cam orbit 60 0.7 17")
	await console.run("#shot fight-side")
	await own_shot(view, out, "fight-close", Vector3(3.4, 2.6, 4.2), stand + Vector3(0.4, 0.6, -0.4), 62.0)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	await rested()
	await console.run("#cam orbit 0 0.8 17")
	await patrol(view, out, "in", strip)
	await patrol(view, out, "out", strip)

func patrol(view: MapRoomView, out: String, way: String, strip: PieceFloor.Strip) -> void:
	RoomOccupantsHints.hint_seen(app.occupants, way, RoomOccupants.match_name("an orc"), strip.way)
	if way == "in":
		app.link.feed([[Protocol.ROOM_CHARS_ADD, {"id": 90, "name": "an orc", "type": "npc", "position": "standing"}]])
	else:
		app.link.feed([[Protocol.ROOM_CHARS_REMOVE, 90]])
	var taken: int = 0
	for n: int in range(150):
		await process_frame
		if n % 22 == 12 and taken < 4:
			await kept(out, "patrol-%s-%d" % [way, taken])
			taken += 1
	print("patrol %s: %d pictures over %s" % [way, taken, view.id])

func kept(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func own_shot(view: MapRoomView, out: String, name: String, from: Vector3, to: Vector3, angle: float) -> void:
	var camera := Camera3D.new()
	camera.fov = angle * 0.75
	camera.near = 0.05
	view.add_child(camera)
	camera.position = from
	camera.look_at(view.to_global(to), Vector3.UP)
	var before: Camera3D = root.get_camera_3d()
	var hidden: bool = from.distance_to(view.to_local(app.actor.global_position) + Vector3.UP * 1.7) < 0.6
	app.actor.visible = not hidden
	camera.make_current()
	for n: int in range(12):
		await process_frame
	await kept(out, name)
	app.actor.visible = true
	if before != null:
		before.make_current()
	view.remove_child(camera)
	camera.queue_free()
