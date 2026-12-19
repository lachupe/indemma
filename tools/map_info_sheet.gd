extends SceneTree

# The Map info icon sheet (FEAT.495 slice 4, before the button and ticks are built): MapInfoGlyphs' candidates side by
# side for the user to choose from, as a legend at large size and on real stretches of the map at the corner map's and
# the large map's size, plus one 3D floating tag in the place labels' style. Sheet-only: the game never runs this.
# Off screen only (tools/godot_slot.sh + tools/headless_gpu_run.sh --gpu=auto ... -- --script res://tools/map_info_sheet.gd
#   -- --map=$(tools/store_paths.py map) --out=DIR).
#
# The map pictures draw Map info over the real minimap from an overlay of this tool (slice 4 moves the same calls into
# the minimap's own info layer); the catalogue's room fields are read here, never by the minimap.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const WINDOW := Vector2i(1700, 1250)
## The corner map's side and the large map's size and square at a 1920x1080 window (hud.gd layout()).
const CORNER_SIDE: float = 259.0
const LARGE_SIZE := Vector2(1632, 918)
const LARGE_CELL: float = 259.0 / 17.0 * 1.5
## The candidates: [glyph style, exit-wall set, room-mark set] and their names.
const SETS: Array[Array] = [[MapInfoGlyphs.Style.BADGE, MapInfoGlyphs.WallSet.WALL_MMAPPER, MapInfoGlyphs.RoomSet.ROOM_TINT],
	[MapInfoGlyphs.Style.BARE, MapInfoGlyphs.WallSet.WALL_PAPER, MapInfoGlyphs.RoomSet.ROOM_GLYPH],
	[MapInfoGlyphs.Style.SOLID, MapInfoGlyphs.WallSet.WALL_PATTERN, MapInfoGlyphs.RoomSet.ROOM_FRAME]]
const SET_NAMES: Array[String] = ["A", "B", "C"]
const GLYPH_NAMES: Array[String] = ["paper badge, ink lines", "bare lines over a dark rim", "solid shapes over a dark rim"]
const WALL_NAMES: Array[String] = ["dots, MMapper's colours", "dots, muted paper inks", "one dark ink, by pattern"]
const ROOM_NAMES: Array[String] = ["tints and hatch", "small glyphs at the top", "inner frames"]
const LABELS: Dictionary[StringName, String] = {&"note": "Note (pin, top left)", &"herb": "Herb (leaf; large map: its name)",
	&"aggressive": "Mob: aggressive", &"elite": "Mob: elite", &"super": "Mob: super", &"quest": "Mob: quest",
	&"passive": "Mob: passive", &"deathtrap": "Deathtrap (always on)", &"treasure": "Treasure", &"key": "Key",
	&"weapon": "Weapon", &"armour": "Armour", &"food": "Food", &"water": "Water", &"boat": "Boat, ferry",
	&"horse": "Horses (horse, pack horse, mule)", &"stable": "Stable", &"mail": "Mail", &"clock": "Clock",
	&"attention": "Attention", &"climb": "Climb", &"guarded": "Guarded", &"random": "Random",
	&"damage": "Damage / fall", &"special": "Special", &"dark": "Dark room", &"noride": "No riding", &"nosun": "No sundeath"}
const SIDES: Dictionary[String, int] = {"north": 0, "east": 1, "south": 2, "west": 3}

var catalogue: MapCatalogue
var minimap: Minimap
var font: Font
var out: String
var current: int = 0
var grounds: Array[Color] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	if not HeadlessWorld.require_drawing("tools/map_info_sheet.gd"):
		quit(1)
		return
	var map_path: String = HeadlessWorld.require()
	out = HeadlessWorld.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("map_info_sheet: --map= and --out= are needed")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = WINDOW
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	catalogue = loaded["catalogue"]
	var backdrop := ColorRect.new()
	backdrop.size = Vector2(WINDOW)
	root.add_child(backdrop)
	minimap = Minimap.new()
	root.add_child(minimap)
	minimap.show_all = true
	minimap.show_map(catalogue, loaded["overlay"], StartupWatch.place_candidates(catalogue, LandmarkRegistry.read()))
	backdrop.color = minimap.ink(&"map_ground")
	font = minimap.get_theme_default_font()
	# The legend's grounds: a field's, a forest's and a town street's squares as the minimap colours them.
	for id: String in ["118020", "118127", "110720"]:
		grounds.append(minimap.look(id)["colour"] if catalogue.rooms.has(id) else minimap.ink(&"map_ground"))
	var overlay := Node2D.new()
	root.add_child(overlay)
	# The legends.
	minimap.visible = false
	overlay.draw.connect(func() -> void: draw_legend_glyphs(overlay))
	await shot(overlay, Rect2(Vector2.ZERO, Vector2(1640, 1210)), "legend-glyphs.png")
	overlay.draw.disconnect(overlay.draw.get_connections()[0]["callable"])
	overlay.draw.connect(func() -> void: draw_legend_walls(overlay))
	await shot(overlay, Rect2(Vector2.ZERO, Vector2(1640, 600)), "legend-walls-rooms.png")
	overlay.draw.disconnect(overlay.draw.get_connections()[0]["callable"])
	# The map pictures.
	minimap.visible = true
	overlay.draw.connect(func() -> void: draw_info(overlay))
	for place: Array in [["bree", "118000"], ["havens", "110720"]]:
		minimap.place(Rect2(Vector2.ZERO, Vector2.ONE * CORNER_SIDE), false)
		minimap.centre_on(place[1], place[1])
		var sets: Array = [0, 1, 2] if place[0] == "bree" else [0]
		for which: int in sets:
			current = which
			await shot(overlay, Rect2(Vector2.ZERO, Vector2.ONE * CORNER_SIDE), "%s-corner-%s.png" % [place[0], SET_NAMES[which]])
		minimap.place(Rect2(Vector2.ZERO, LARGE_SIZE), true, LARGE_CELL)
		minimap.centre_on(place[1], place[1])
		current = 0
		await shot(overlay, Rect2(Vector2.ZERO, LARGE_SIZE), "%s-large-A.png" % place[0])
	overlay.draw.disconnect(overlay.draw.get_connections()[0]["callable"])
	minimap.visible = false
	await tag_3d(overlay, backdrop)
	print("map_info_sheet: done")
	quit(0)

func shot(overlay: Node2D, region: Rect2, name: String) -> void:
	for frame: int in range(200):
		if frame % 20 == 0:
			overlay.queue_redraw()
		await process_frame
	overlay.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image().get_region(Rect2i(region))
	image.save_png(out.path_join(name))
	print("map_info_sheet: ", name)

func text(canvas: CanvasItem, at: Vector2, words: String, pixels: int, colour: Color = Color.TRANSPARENT) -> void:
	canvas.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 3, minimap.ink(&"map_rim"))
	canvas.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, minimap.ink(&"map_name") if colour.a == 0.0 else colour)

## One legend cell: the glyph at 40 px on a paper square, then in a large map's square (23 px) and a corner's (15 px),
## each on a field's, a forest's and a street's ground.
func legend_cell(canvas: CanvasItem, kind: StringName, at: Vector2, style: MapInfoGlyphs.Style) -> void:
	var big := Rect2(at, Vector2(48, 48))
	canvas.draw_rect(big, grounds[0])
	MapInfoGlyphs.draw(canvas, kind, big.get_center(), 34.0, style, minimap.ink)
	var x: float = at.x + 58.0
	for step: float in [LARGE_CELL, CORNER_SIDE / 17.0]:
		for ground: Color in grounds:
			var box := Rect2(Vector2(x, at.y + 24.0 - step * 0.5), Vector2.ONE * step)
			canvas.draw_rect(box, ground)
			canvas.draw_rect(box, minimap.ink(&"map_wall"), false, 1.0)
			var group: StringName = &"note" if kind == &"note" else (&"mob" if kind in MapInfoGlyphs.MOB_KINDS else &"load")
			var size: float = step * (0.42 if group == &"load" else 0.36)
			MapInfoGlyphs.draw(canvas, kind, box.get_center() + MapInfoGlyphs.slot(group) * step, size, style, minimap.ink)
			x += step + 4.0
		x += 8.0

func draw_legend_glyphs(canvas: CanvasItem) -> void:
	var kinds: Array[StringName] = [&"note", &"herb"]
	kinds.append_array(MapInfoGlyphs.MOB_KINDS)
	kinds.append_array(MapInfoGlyphs.LOAD_KINDS)
	var columns: Array[float] = [300.0, 750.0, 1200.0]
	text(canvas, Vector2(16, 30), "Map info glyphs: candidates A, B, C. Each: 48 px; then a large map's square (23 px) and a corner map's (15 px) on field, forest, street", 17)
	for i: int in range(3):
		text(canvas, Vector2(columns[i], 62), "%s  %s" % [SET_NAMES[i], GLYPH_NAMES[i]], 17)
	var y: float = 76.0
	for kind: StringName in kinds:
		text(canvas, Vector2(16, y + 30), LABELS[kind], 16)
		for i: int in range(3):
			legend_cell(canvas, kind, Vector2(columns[i], y), SETS[i][0])
		y += 56.0

func draw_legend_walls(canvas: CanvasItem) -> void:
	var columns: Array[float] = [300.0, 750.0, 1200.0]
	text(canvas, Vector2(16, 30), "Exit kinds (the wall between two rooms) and room marks: candidates A, B, C at 48, 23 and 15 px", 17)
	for i: int in range(3):
		text(canvas, Vector2(columns[i], 62), "%s  %s" % [SET_NAMES[i], WALL_NAMES[i]], 17)
	var y: float = 76.0
	for kind: StringName in MapInfoGlyphs.EXIT_KINDS:
		text(canvas, Vector2(16, y + 30), LABELS[kind], 16)
		for i: int in range(3):
			var x: float = columns[i]
			for step: float in [48.0, LARGE_CELL, CORNER_SIDE / 17.0]:
				var top: float = y + 24.0 - step * 0.5
				canvas.draw_rect(Rect2(Vector2(x, top), Vector2(step * 2.0, step)), grounds[0])
				canvas.draw_line(Vector2(x + step * 0.5, top + step * 0.5), Vector2(x + step * 1.5, top + step * 0.5), minimap.ink(&"map_road"), maxf(1.0, step * 0.22))
				var pen: float = maxf(1.5, step * 0.13)
				MapInfoGlyphs.draw_exit_wall(canvas, Vector2(x + step, top), Vector2(x + step, top + step), kind, SETS[i][1], pen, minimap.ink)
				canvas.draw_rect(Rect2(Vector2(x, top), Vector2(step * 2.0, step)), minimap.ink(&"map_wall"), false, pen)
				x += step * 2.0 + 14.0
		y += 56.0
	y += 20.0
	for i: int in range(3):
		text(canvas, Vector2(columns[i], y), "%s  %s" % [SET_NAMES[i], ROOM_NAMES[i]], 17)
	y += 14.0
	for kind: StringName in MapInfoGlyphs.ROOM_KINDS:
		text(canvas, Vector2(16, y + 30), LABELS[kind], 16)
		for i: int in range(3):
			var x: float = columns[i]
			for step: float in [48.0, LARGE_CELL, CORNER_SIDE / 17.0]:
				for ground: Color in [grounds[0], grounds[1]]:
					var box := Rect2(Vector2(x, y + 24.0 - step * 0.5), Vector2.ONE * step)
					canvas.draw_rect(box, ground)
					MapInfoGlyphs.draw_room_mark(canvas, box, kind, SETS[i][2], minimap.ink, ground)
					canvas.draw_rect(box, minimap.ink(&"map_wall"), false, maxf(1.0, step * 0.06))
					x += step + 4.0
				x += 10.0
		y += 56.0

## Map info over the minimap in sight, in the candidate `current`: room marks, exit walls, then glyphs; on the large
## map the herbs' names and the notes' first lines too, a word not written where it would cover another.
func draw_info(canvas: CanvasItem) -> void:
	var step: float = minimap.cell_size()
	var view := Rect2(Vector2.ZERO, minimap.size)
	var level: int = catalogue.coordinate(minimap.centre).z
	var style: MapInfoGlyphs.Style = SETS[current][0]
	var words: Array[Dictionary] = []
	var glyphs: Array[Array] = []
	for id: String in catalogue.rooms:
		if catalogue.coordinate(id).z != level:
			continue
		var box: Rect2 = minimap.square(id)
		if not view.intersects(box):
			continue
		var room: Dictionary = catalogue.rooms[id]
		var fields: Dictionary = room.get("fields", {})
		var first: Callable = func(key: String) -> String: return str((fields.get(key, [""]) as Array)[0]) if not (fields.get(key, []) as Array).is_empty() else ""
		var tint: StringName = MapInfoGlyphs.room_tint(first.call("light") == "DARK", first.call("sundeath") == "NO_SUNDEATH")
		if tint != &"":
			MapInfoGlyphs.draw_room_mark(canvas, box, tint, SETS[current][2], minimap.ink, minimap.look(id)["colour"])
		if first.call("ridable") == "NOT_RIDABLE":
			MapInfoGlyphs.draw_room_mark(canvas, box, &"noride", SETS[current][2], minimap.ink, Color.WHITE)
		var exits: Dictionary = room.get("exits", {})
		for side: String in SIDES:
			var kind: StringName = &""
			for flag: String in (exits.get(side, {}) as Dictionary).get("flags", []):
				if MapInfoGlyphs.EXIT_FLAGS.has(flag):
					kind = MapInfoGlyphs.EXIT_FLAGS[flag]
			if kind.is_empty():
				continue
			var corners: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
			MapInfoGlyphs.draw_exit_wall(canvas, corners[SIDES[side]], corners[(SIDES[side] + 1) % 4], kind, SETS[current][1],
				maxf(1.5, step * 0.13), minimap.ink)
		var note: String = first.call("note").strip_edges()
		var loads: Array = fields.get("loadflag", [])
		var mobs: Array = fields.get("mobflag", [])
		var herb: String = ""
		if note.begins_with("Herb:"):
			herb = note.trim_prefix("Herb:").strip_edges().replace("\n", ", ")
			note = ""
		var centre: StringName = &""
		if "DEATHTRAP" in loads:
			centre = &"deathtrap"
		elif "HERB" in loads or not herb.is_empty():
			centre = &"herb"
		else:
			for kind: StringName in MapInfoGlyphs.LOAD_KINDS:
				for flag: String in loads:
					if MapInfoGlyphs.LOAD_FLAGS.get(flag, &"") == kind and centre.is_empty():
						centre = kind
		var lettered: bool = false
		for flag: String in mobs:
			if flag in Minimap.SHOP_FLAGS or flag in Minimap.GUILD_FLAGS:
				lettered = true
		if not centre.is_empty() and (not lettered or centre == &"deathtrap"):
			glyphs.append([centre, box.get_center(), step * 0.46])
		for kind: StringName in MapInfoGlyphs.MOB_KINDS:
			var found: bool = false
			for flag: String in mobs:
				found = found or MapInfoGlyphs.MOB_FLAGS.get(flag, &"") == kind
			if found:
				glyphs.append([kind, box.get_center() + MapInfoGlyphs.slot(&"mob") * step, step * 0.36])
				break
		if not note.is_empty():
			glyphs.append([&"note", box.get_center() + MapInfoGlyphs.slot(&"note") * step, step * 0.36])
		if minimap.large:
			if not herb.is_empty():
				words.append({"at": box, "text": herb, "tone": &"map_mark_herb"})
			elif not note.is_empty():
				words.append({"at": box, "text": note.get_slice("\n", 0).left(28), "tone": &"map_name"})
	for glyph: Array in glyphs:
		MapInfoGlyphs.draw(canvas, glyph[0], glyph[1], glyph[2], style, minimap.ink)
	var taken: Array[Rect2] = []
	var pixels: int = 12
	for word: Dictionary in words:
		var box: Rect2 = word["at"]
		var width: float = font.get_string_size(word["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		var spot := Rect2(Vector2(box.end.x + 2.0, box.get_center().y - pixels * 0.6), Vector2(width, pixels * 1.2))
		var clear: bool = view.encloses(spot)
		for other: Rect2 in taken:
			clear = clear and not other.intersects(spot)
		if not clear:
			continue
		taken.append(spot)
		text(canvas, Vector2(spot.position.x, spot.end.y - pixels * 0.3), word["text"], pixels, Color(minimap.ink(word["tone"]).lightened(0.35), 1.0))

## One 3D floating tag example: a plain ground in 3D seen as the high view sees it, four tags over room centres drawn
## as the place labels are (screen-sized pale words over a dark outline, PlaceLabelView), each with its glyph.
func tag_3d(overlay: Node2D, backdrop: ColorRect) -> void:
	backdrop.visible = false
	var world := Node3D.new()
	root.add_child(world)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = minimap.ink(&"map_ground")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = minimap.ink(&"map_name")
	environment.ambient_light_energy = 0.5
	var env_node := WorldEnvironment.new()
	env_node.environment = environment
	world.add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	world.add_child(sun)
	var tiles: Array = [[Vector3(-4, 0, 0), grounds[0]], [Vector3(0, 0, 0), grounds[0]], [Vector3(4, 0, 0), grounds[1]],
		[Vector3(-4, 0, -4), grounds[1]], [Vector3(0, 0, -4), grounds[0]], [Vector3(4, 0, -4), grounds[0]],
		[Vector3(-4, 0, 4), grounds[0]], [Vector3(0, 0, 4), grounds[2]], [Vector3(4, 0, 4), grounds[1]]]
	for tile: Array in tiles:
		var mesh := MeshInstance3D.new()
		var plane := BoxMesh.new()
		plane.size = Vector3(3.9, 0.2, 3.9)
		plane.material = MaterialLibrary.standard(tile[1])
		mesh.mesh = plane
		mesh.position = tile[0]
		world.add_child(mesh)
	var camera := Camera3D.new()
	camera.fov = 50.0
	world.add_child(camera)
	camera.look_at_from_position(Vector3(0, 9, 9), Vector3(0, 0, -0.5))
	camera.current = true
	var tags: Array = [[Vector3(-4, 1.2, 0), &"herb", "athelas"], [Vector3(0, 1.2, -4), &"note", "In the sarcophagus (here):"],
		[Vector3(4, 1.2, 0), &"deathtrap", ""], [Vector3(0, 1.2, 4), &"treasure", ""]]
	overlay.draw.connect(func() -> void:
		for tag: Array in tags:
			var at: Vector2 = camera.unproject_position(tag[0])
			var words: String = tag[2]
			var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(PlaceLabelView.PIXELS)).x if not words.is_empty() else 0.0
			var left: float = at.x - (18.0 + width) * 0.5
			MapInfoGlyphs.draw(overlay, tag[1], Vector2(left + 8.0, at.y), 16.0, MapInfoGlyphs.Style.BARE, minimap.ink)
			if not words.is_empty():
				var base := Vector2(left + 20.0, at.y + PlaceLabelView.PIXELS * 0.35)
				overlay.draw_string_outline(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(PlaceLabelView.PIXELS), 6, minimap.ink(&"map_rim"))
				overlay.draw_string(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(PlaceLabelView.PIXELS), minimap.ink(&"map_name"))
		text(overlay, Vector2(316, 305), "3D tags over the room and its neighbours, in the place labels' style (14 px words, dark outline): herb, note, deathtrap, treasure", 16))
	await shot(overlay, Rect2(Vector2(300, 275), Vector2(1100, 700)), "tag-3d.png")
