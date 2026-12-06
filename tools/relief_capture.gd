extends SceneTree

# Pictures of rooms drawn as mild miniatures (ReliefScale, TODO R.2 L4-B) beside rooms at full size, before and after
# a `relief_scale` layer, on the real map with the shipped layers. The layer is read here and its rooms merged into the
# overlay in memory, so that a draft layer (data/overlays/drafts/, the perf session's) can be pictured before
# OverlaySchema declares the field; once it does, `--overlay=` on tools/capture_console.gd does the same. Run inside a
# virtual display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/relief_capture.gd -- --map=/path/to/adra.xml --relief=/path/to/layer.json --out=/tmp/relief \
#       [--rooms=2] [--limit=300]
#
# It picks the rooms itself: of the layer's rooms at 0.80 or less, those with a room beside them at full size, the
# smallest scale first, `--rooms` of them far apart. For each: from above, low from the side facing the room at full
# size, and at eye level looking at it; `<room>-<view>-before.png` and `-after.png`.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D
var out: String = HeadlessWorld.scratch().path_join("relief")

func _initialize() -> void: call_deferred("run")

func seconds(time: float) -> void:
	await create_timer(time).timeout

func settle() -> void:
	await HeadlessWorld.settle_ground(self, app)

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "300"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Relief capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HeadlessWorld.argument("relief")))
	if not parsed is Dictionary:
		push_error("No relief layer read from --relief=" + HeadlessWorld.argument("relief"))
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty(): quit(1); return
	app.startup_watch.begin_load(map_path, "")
	while app.loading: await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	app.window.tooltip.visible = false
	# The layer's rooms by map id.
	var scales: Dictionary = {}
	var given: Dictionary = (parsed as Dictionary).get("rooms", {})
	for key: String in given:
		var id: String = SpaceIds.bound_key(key, app.catalogue)
		if app.catalogue.rooms.has(id):
			scales[id] = ReliefScale.asked(given[key])
	var views: Array[Dictionary] = pick(scales, int(HeadlessWorld.argument("rooms", "2")))
	print("Relief capture: %d of the layer's %d rooms on the map; pictured %s" % [scales.size(), given.size(), views])
	for view: Dictionary in views:
		await take(view, "before")
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	if not OverlayMerge.load_files(candidate, HeadlessWorld.stack([]), app.catalogue, true):
		push_error(candidate.error)
		quit(1)
		return
	var rooms: Dictionary = candidate.data.get("rooms", {})
	for id: String in scales:
		if not rooms.has(id):
			rooms[id] = {}
		(rooms[id] as Dictionary)["relief_scale"] = scales[id]
	candidate.data["rooms"] = rooms
	app.document.adopt_overlay(candidate, Callable(), true)
	await settle()
	for view: Dictionary in views:
		print("  %s drawn at %.2f, its neighbour %s at %.2f" % [view["room"], app.window.drawn_scale(view["room"]), view["next"],
			app.window.drawn_scale(view["next"])])
		await take(view, "after")
	print("Relief capture: done, pictures in %s" % ProjectSettings.globalize_path(out))
	quit(0)

## Up to `count` rooms at 0.80 or less with a room at full size across a side, smallest first, at least 6 cells apart:
## {"room", "next", "side"}.
func pick(scales: Dictionary, count: int) -> Array[Dictionary]:
	var layout: MapLayout = app.catalogue.layout
	var ids: Array = []
	for id: String in scales:
		if float(scales[id]) <= 0.8 + 0.001 and ReliefScale.eligible(layout, id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return scales[a] < scales[b] or (scales[a] == scales[b] and int(a) < int(b)))
	var found: Array[Dictionary] = []
	for id: String in ids:
		if found.size() >= count:
			break
		var far: bool = true
		for taken: Dictionary in found:
			far = far and Vector2(layout.cell_of(id).x, layout.cell_of(id).y).distance_to(
				Vector2(layout.cell_of(taken["room"]).x, layout.cell_of(taken["room"]).y)) >= 6.0
		if not far:
			continue
		for side: int in range(4):
			var next: String = ""
			for other: Variant in layout.beside(id, side):
				if float(scales.get(str(other), 1.0)) >= 1.0 and app.catalogue.layout.frame_of(str(other)) == MapLayout.WORLD:
					next = str(other)
			if not next.is_empty():
				found.append({"room": id, "next": next, "side": side, "scale": scales[id]})
				break
	return found

## The three pictures of one room, `when` before or after the layer.
func take(view: Dictionary, when: String) -> void:
	if app.first_person: app.camera_controller.set_first_person(false)
	app.navigator.confirm_room(str(view["room"]), true)
	await settle()
	app.world_clock.set_preview(12.5, 0.0)
	for step: int in range(3):
		app.lighting.advance(30.0)
	app.link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 31, "name": "a scholar", "type": "npc"}, {"id": 32, "name": "an orc", "type": "npc"}]]])
	# Bearings 270, 0, 90, 180 for the sides west, north, east, south; the rig's yaw is the bearing's negative.
	var yaw: float = -deg_to_rad([270.0, 0.0, 90.0, 180.0][int(view["side"])])
	for shot: Array in [["above", 0.0, 1.05, 70.0], ["low", yaw, 0.38, 55.0]]:
		app.rig.yaw = float(shot[1])
		app.rig.pitch = float(shot[2])
		app.rig.camera.size = float(shot[3])
		app.rig.update_camera()
		await seconds(1.5)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s-%s.png" % [out, view["room"], shot[0], when])
	app.camera_controller.set_first_person(true)
	app.fps.yaw = yaw
	app.fps.pitch = -0.05
	app.fps.orient()
	await seconds(1.5)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s-eyes-%s.png" % [out, view["room"], when])
	app.camera_controller.set_first_person(false)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
