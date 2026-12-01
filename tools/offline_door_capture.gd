extends SceneTree

# FEAT.218: pictures of an offline door shut and then open, with the lines the game prints in the console. A door of the
# shipped map (--room=LOCAL_ID and its door's direction are found when not given: a plain, unlocked, named door of a
# town room). Off-screen, inside a virtual display:
#
#   xvfb-run -a -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/offline_door_capture.gd -- --map=/path/to/adra.xml --out=/path/out [--room=ID --dir=east] [--size=1280x800]
#
# Saves door-shut.png (after `e` into the shut door is refused), door-open.png (after `open <dir>`) in --out.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func shot(name: String, out: String) -> void:
	await HeadlessWorld.settle_ground(self, app, 60.0)
	for i: int in range(8):
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("Offline door: %s/%s.png" % [out, name])

## A mapped room with a plain door or gate the bake draws, that is neither locked nor secret.
func find_door() -> Array:
	var map: MapCatalogue = app.catalogue
	for id: String in map.rooms:
		if not map.mapped(id):
			continue
		for direction: String in ["north", "east", "south", "west"]:
			var entry: Dictionary = map.exits_of(id).get(direction, {})
			if "DOOR" in entry.get("flags", []) and not MapPresentation.secret_door(entry) and not "NEEDS_KEY" in entry.get("door_flags", []) \
					and MapPresentation.door_name(map, id, direction).to_lower() in ["door", "gate", "woodendoor", "oakdoor"] and map.known_targets(id, direction).size() == 1:
				return [id, direction]
	return []

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "user://offline_door")
	DirAccess.make_dir_recursive_absolute(out)
	var size: PackedStringArray = HeadlessWorld.argument("size", "1280x800").split("x")
	root.size = Vector2i(int(size[0]), int(size[1]))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	create_timer(float(HeadlessWorld.argument("limit", "400"))).timeout.connect(func() -> void: quit(2))
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app = await HeadlessWorld.boot(self, map_path, OverlaySchema.GAME_OVERLAY, link)
	while app.startup.is_active():
		await process_frame
	var where: Array = find_door()
	if HeadlessWorld.argument("room") != "":
		where = [HeadlessWorld.argument("room"), HeadlessWorld.argument("dir", "east")]
	if where.is_empty():
		push_error("no door found")
		quit(1)
		return
	print("Offline door: room %s (%s), door %s" % [where[0], app.catalogue.rooms[where[0]].get("name"), where[1]])
	var direction: String = str(where[1])
	app.navigator.request_room(str(where[0]), true)
	await HeadlessWorld.settle_ground(self, app, 90.0)
	app.session_controller.run_line(direction.substr(0, 1))
	await shot("door-shut", out)
	app.session_controller.run_line("open " + direction.substr(0, 1))
	await shot("door-open", out)
	quit(0)
