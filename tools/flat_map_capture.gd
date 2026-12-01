extends SceneTree

# A picture of the large 2D map (Minimap, the class the minimap and the large map share) round one room, with a
# given stack of layers: to show that a layer which moves rooms in the 3D layout leaves the 2D maps on MMapper's
# grid (docs/current/map-knowledge.md, "The Pandora map"). Run inside a virtual display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1100x1500x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/flat_map_capture.gd -- --map=$(tools/store_paths.py map) --room=34321 --out=/tmp/flat.png \
#       [--cell=12] [--size=1000x1400] [--overlay=PATH ...]
#
# --overlay=PATH, repeatable, lays files over the shipped layers (the shipped layers alone with none). It prints
# how many rooms are in sight and a hash of their squares, so two runs can be compared without looking.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var out: String = HeadlessWorld.argument("out")
	var room: String = HeadlessWorld.argument("room")
	if map_path.is_empty() or out.is_empty() or room.is_empty():
		push_error("flat_map_capture: --map=, --room= and --out= are needed")
		quit(2)
		return
	var wanted: PackedStringArray = HeadlessWorld.argument("size", "1000x1400").split("x")
	var pixels := Vector2i(int(wanted[0]), int(wanted[1]))
	root.size = pixels
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error") or not (loaded["catalogue"] as MapCatalogue).rooms.has(room):
		push_error(str(loaded.get("error", "no room %s in the map" % room)))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.08, 0.085, 0.1)
	backdrop.size = Vector2(pixels)
	root.add_child(backdrop)
	var minimap := Minimap.new()
	root.add_child(minimap)
	minimap.place(Rect2(Vector2.ZERO, Vector2(pixels)), true, float(HeadlessWorld.argument("cell", "12")))
	minimap.registry = LandmarkRegistry.read()
	minimap.show_map(catalogue, loaded["overlay"])
	minimap.centre_on(room, room)
	# The tiles are made a few a frame.
	for frame: int in range(240):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	var squares: Array = []
	for id: String in catalogue.rooms:
		var square: Rect2 = minimap.square(id)
		if Rect2(Vector2.ZERO, Vector2(pixels)).intersects(square) and catalogue.coordinate(id).z == catalogue.coordinate(room).z:
			squares.append("%s %s" % [id, square])
	squares.sort()
	print("flat_map_capture: %s, %d rooms in sight, squares %s" % [out, squares.size(), "\n".join(PackedStringArray(squares)).sha1_text().left(12)])
	quit(0)
