extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

const DEAD: PackedStringArray = ["a wild wolf", "an orc", "a magpie", "a cave troll", "a brown bear"]

var app: MapExplorer

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "900"))).timeout.connect(quit.bind(2))
	var out: String = HeadlessWorld.argument("out", "res://build/corpses")
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	app = await HeadlessWorld.boot(self, map_path, HeadlessWorld.OVERLAY, link) as MapExplorer
	if app.catalogue == null:
		quit(1)
		return
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	app.window.tooltip.visible = false
	var why: String = await HeadlessWorld.await_drawn_view(self, app)
	if not why.is_empty():
		push_error(why)
		quit(1)
		return
	var room: String = HeadlessWorld.argument("room", "119414")
	await stand_in(room)
	app.world_clock.set_preview(12.5, 0.0)
	for step: int in range(3):
		app.lighting.advance(30.0)
	var living: Array = []
	for at: int in DEAD.size():
		living.append({"id": 101 + at, "name": DEAD[at], "position": "standing", "type": "npc"})
	link.feed([[Protocol.ROOM_CHARS_SET, living]])
	while app.occupants.views.values().any(func(view: EntityView) -> bool: return not view.has_body() or view.fade > 0.01):
		await process_frame
	await Probe.still(self, app)
	await create_timer(1.5).timeout
	await picture(out + "/1-living")
	for at: int in DEAD.size():
		link.feed([[Protocol.ROOM_CHARS_REMOVE, 101 + at]])
		link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": Protocol.COMBAT_KIND_DEATH, "actor": DEAD[at], "text": "%s is dead! R.I.P." % DEAD[at]}]])
	await create_timer(5.0).timeout
	await picture(out + "/2-killed")
	list(link, room, DEAD)
	await create_timer(4.0).timeout
	await picture(out + "/3-listed")
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	await stand_in(HeadlessWorld.argument("away", "3184"))
	list(link, app.body_view.body_room, [])
	await create_timer(2.0).timeout
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	await stand_in(room)
	list(link, room, DEAD)
	await create_timer(4.0).timeout
	await picture(out + "/4-came-back")
	print("corpse_capture: done")
	quit(0)

func stand_in(room: String) -> void:
	app.body_view.confirm_body(true)
	app.navigator.confirm_room(room, true)
	await Probe.settle(self, app)

func list(link: OfflineLink, room: String, names: PackedStringArray) -> void:
	var objects: Array[Dictionary] = []
	for at: int in names.size():
		objects.append({"index": at, "line": "The corpse of %s is lying here." % names[at], "keyword": "corpse", "container": true, "target": "%d.corpse" % (at + 1)})
	var said: Dictionary = {"seen": true, "entered": true, "objects": objects}
	var server: String = app.catalogue.room_table.server_of(room)
	if server.is_valid_int():
		said["serverId"] = int(server)
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, said]])

func picture(named: String) -> void:
	app.rig.pitch = 0.8
	app.rig.camera.size = float(HeadlessWorld.argument("size", "12"))
	app.rig.settle_keep()
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(named + ".png")
	print("corpse_capture: %s.png" % named.get_file())
