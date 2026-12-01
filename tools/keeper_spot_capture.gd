# ticket: FIX.347
extends SceneTree

# Pictures and numbers of a keeper's room as the game leaves it (FIX.347, The Crown of Arnor Inn, #3926): the body
# walks in from each neighbour (and once set down there), the room's people and objects are fed as MUME sends them,
# and the map camera's picture is saved with the HUD on. For each arrival it prints one `KEEPER` line per figure and
# for the player and the heap: the world point, the screen point, whether it is on screen and clear of the HUD's
# controls, and what a click there picks (CommandRunner.thing_at()). Run inside a virtual display, so nothing opens on
# the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/keeper_spot_capture.gd -- --map=$(tools/store_paths.py map) --out=DIR [--tag=after] \
#       [--room=3926] [--hour=15.0] [--limit=300] [--names="Faldor's Fine Weapons|Kevlar's Fine Armour"] [--set-only]
#
# Files: <room>-from-<neighbour or set>-<tag>.png. --names= takes rooms by their names instead of --room= (the first of
# each name); --set-only sets the body down in each without the walks in. Each keeper's spot is printed with how far it
# is from the nearest spot in front of the room's own piece for the role (NotableMobs.anchors_for()): 0 at his counter.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

const PEOPLE: Array = [
	{"id": 41, "name": "An old innkeeper", "type": "npc"},
	{"id": 42, "name": "An insolent scholar", "type": "npc"},
]
const OBJECTS: Array = [
	{"index": 0, "line": "A large bulletin board, entitled \"Board of the Free Peoples\", is mounted here.",
		"name": "a bulletin board", "count": 1, "container": false, "keyword": null, "target": null,
		"state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}},
	{"index": 1, "line": "A large stone fireplace with a roaring fire warms the room.",
		"name": "a fireplace", "count": 1, "container": false, "keyword": null, "target": null,
		"state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}},
]

var app: Node3D
var link: OfflineLink

func _initialize() -> void: call_deferred("run")

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "300"))).timeout.connect(func() -> void: quit(2))
	var out: String = HeadlessWorld.argument("out", "res://build/keeper/captures")
	var tag: String = HeadlessWorld.argument("tag", "now")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	link = OfflineLink.new()
	link.attached = false
	link.driving = false
	app.link.free()
	app.link = link
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty(): quit(1); return
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading: await process_frame
	if app.catalogue == null: quit(1); return
	app.window.tooltip.visible = false
	var rooms: Array[String] = []
	for name: String in HeadlessWorld.argument("names").split("|", false):
		for id: String in app.catalogue.rooms:
			if str(app.catalogue.rooms[id]["name"]) == name:
				rooms.append(id)
				break
	if rooms.is_empty():
		rooms.append(HeadlessWorld.argument("room", "3926"))
	for room: String in rooms:
		await visit(room, out, tag)
	quit(0)

func visit(room: String, out: String, tag: String) -> void:
	var arrivals: Array[String] = [""]
	var exits: Dictionary = app.catalogue.exits_of(room)
	for direction: Variant in (exits if not HeadlessWorld.flag("set-only") else {}):
		for to: String in app.catalogue.known_targets(room, str(direction)):
			if app.catalogue.rooms.has(to) and not to in arrivals:
				arrivals.append(to)
	for from: String in arrivals:
		link.feed([[Protocol.ROOM_CHARS_SET, []]])
		if from.is_empty():
			app.navigator.request_room(room, true)
		else:
			app.navigator.request_room(from, true)
			await Probe.settle(self, app)
			app.navigator.request_room(room)
		await Probe.settle(self, app)
		app.world_clock.set_preview(float(HeadlessWorld.argument("hour", "15.0")), 0.0)
		for step: int in range(3):
			app.lighting.advance(30.0)
		link.feed([[Protocol.ROOM_CHARS_SET, PEOPLE.duplicate(true)]])
		var spot: Dictionary = {"seen": true, "entered": true, "objects": OBJECTS.duplicate(true)}
		var server: String = str(app.catalogue.rooms[room].get("server_id", "")) if app.catalogue.rooms.has(room) else ""
		if server.is_valid_int():
			spot["serverId"] = int(server)
		link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, spot]])
		await Probe.still(self, app)
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		var label: String = from if not from.is_empty() else "set"
		var path: String = "%s/%s-from-%s-%s.png" % [out, room, label, tag]
		root.get_texture().get_image().save_png(path)
		print("keeper_spot_capture: %s" % ProjectSettings.globalize_path(path))
		report(label, room)

## One KEEPER line for each figure, the player and the heap: where it stands, where it is on screen, and what a click
## there picks.
func report(label: String, room: String) -> void:
	var camera: Camera3D = root.get_camera_3d()
	for role: Variant in app.occupants.role_spots:
		var spot: Vector3 = app.occupants.role_spots[role]
		var nearest: float = INF
		for anchor: Dictionary in app.keepers.anchors_for(room, str(role)):
			var front: Vector3 = anchor["front"]
			front.y = 0.0
			var at: Vector3 = anchor["at"] + front.normalized() * float(anchor["reach"])
			nearest = minf(nearest, Vector2(at.x - spot.x, at.z - spot.z).length())
		print("KEEPER room=%s from=%s role=%s spot=(%.2f,%.2f) from_counter=%s screen=%s" % [room, label, role, spot.x, spot.z,
			"none" if nearest == INF else "%.2f" % nearest, camera.unproject_position(spot + Vector3.UP * 0.9)])
	var points: Array = [["player", app.actor.global_position]]
	for id: int in app.occupants.views:
		var view: EntityView = app.occupants.views[id]
		points.append(["figure-%d" % id, view.global_position])
	var heap: Node3D = app.objects_view.pile
	points.append(["heap", heap.global_position])
	print("KEEPER from=%s viewer=%s facing=%s look=%s spots=%s" % [label, app.occupants.viewer,
		app.occupants.viewer_facing, app.occupants.look, app.occupants.role_spots])
	for entry: Array in points:
		var at: Vector3 = entry[1]
		var screen: Vector2 = camera.unproject_position(at + Vector3.UP * 0.9)
		var on_screen: bool = not camera.is_position_behind(at) and Rect2(Vector2.ZERO, Vector2(root.size)).has_point(screen)
		var context: Dictionary = {}
		var picked: String = app.commands.thing_at(screen, false, context) if on_screen else "-"
		print("KEEPER from=%s what=%s at=(%.2f,%.2f) screen=(%.0f,%.0f) on_screen=%s clear_of_hud=%s picks=%s figure=%s" % [label, entry[0],
			at.x, at.z, screen.x, screen.y, on_screen, app.hud.free_rect.has_point(screen), picked, context.get("figure", "")])
