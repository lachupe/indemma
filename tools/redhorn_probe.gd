# ticket: B.5
extends SceneTree

# The Redhorn Pass's road as the game draws it (TODO B.5, MAPEDIT.8): room by room from The Redhorn Pass (15164, the
# middle of the pass, west of 15166) east over the crest (15266, "the highest point") down to the Mirrormere (16293),
# the floor (the view's own, as GroundField reads it), the drawn ground at the room's middle (GroundField), and on each side of the room
# that no exit leaves by, how far the land drawn just beyond the side stands under the floor (a fall) and whether a
# face (a cliff) is built there (MapRoomView.side_steps).
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/redhorn_probe.gd -- --map=$(tools/store_paths.py map)
#
# Prints one line a room: id, cell, floor, ground, then per side N E S W: "x" an exit, else the fall (floor minus land
# 12 units past the side's line, + under the floor) and "F" where a face stands on that side.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The road, west to east (the pass's own ROAD exits from 15164 to the standing stone by the Mirrormere).
const ROAD: Array[String] = ["15164", "15165", "15166", "15167", "116221", "116223", "15248", "15247", "15251", "15253",
	"15254", "15255", "15256", "15257", "15258", "15259", "15260", "15261", "15262", "15263", "15264", "15265", "15266",
	"15269", "15270", "15271", "15268", "15267", "15275", "15276", "15277", "116314", "16493", "16500", "16501", "16449",
	"16448", "16287", "16288", "16289", "16290", "16291", "16292", "16293"]
## The rooms the window is built round, in turn, so that every room of the road is built once.
const CENTRES: Array[String] = ["15166", "15257", "15270", "15276", "16449"]
const SIDES: Array[String] = ["west", "north", "east", "south"]

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var map: MapCatalogue = app.catalogue
	var layout: MapLayout = map.layout
	var rows: Dictionary = {}
	for centre: String in CENTRES:
		app.navigator.confirm_room(centre, true)
		app.window.reload_visuals(true)
		for frame: int in range(240):
			await process_frame
			var all: bool = true
			for id: String in ROAD:
				if not rows.has(id) and layout.cell_of(id).distance_to(layout.cell_of(centre)) < 6.0 and app.window.view_of(id) == null:
					all = false
			if all and frame > 20:
				break
		for id: String in ROAD:
			if rows.has(id):
				continue
			var view: MapRoomView = app.window.view_of(id)
			if view == null:
				continue
			rows[id] = row(map, layout, view)
	print("REDHORN id cell floor ground | N E S W (x exit, fall under the floor, F a face)")
	for id: String in ROAD:
		print("REDHORN %s" % rows.get(id, "%s not built" % id))
	quit(0)

func row(map: MapCatalogue, layout: MapLayout, view: MapRoomView) -> String:
	var id: String = view.id
	var cell: Vector3i = layout.cell_of(id)
	var base: float = view.global_position.y
	var floor_y: float = base + FigureWalk.offset_of(view)
	# The drawn ground over the room: its middle, and the lowest and highest of a 7 x 7 grid inside it.
	var ground: float = base + GroundHeight.in_room(view, Vector3.ZERO)
	var low: float = INF
	var high: float = -INF
	for i: int in range(7):
		for j: int in range(7):
			var local := Vector3((i - 3) * Grid.SIZE / 7.0, 0.0, (j - 3) * Grid.SIZE / 7.0)
			var h: float = base + GroundHeight.in_room(view, local)
			low = minf(low, h)
			high = maxf(high, h)
	var parts: PackedStringArray = []
	for side_name: String in ["north", "east", "south", "west"]:
		var side: int = SIDES.find(side_name)
		var exit: bool = not ExitRule.of_room(layout.rooms, id, side_name).is_empty()
		var step: Dictionary = view.side_steps[side] if view.side_steps.size() > side else {}
		var across: float = NAN
		var other: String = str(step.get("room", ""))
		var out: Vector3 = view.normals[side]
		var nb: Vector3i = cell + Vector3i(roundi(out.x), -roundi(out.z), 0)
		var there: MapRoomView = app.window.view_of(other) if not other.is_empty() else null
		if there == null:
			for rid: String in layout.rooms_at(MapLayout.WORLD, nb):
				there = app.window.view_of(rid)
				if there != null:
					break
		if there != null:
			across = there.global_position.y + GroundHeight.in_room(there, there.to_local(view.global_position + out * (Grid.SIZE / 2.0 + 1.0)))
		else:
			var past: Vector3 = view.global_position + out * (Grid.SIZE / 2.0 + 1.0)
			app.walker.land_height()
			across = float(app.walker.ground_field().surface(past.x, past.z, view.global_position.y, false).get("ground_y", NAN))
		parts.append("%s%.1f%s" % ["x" if exit else "", ground - across, "F" if bool(step.get("face", false)) else ""])
	return "%s %d,%d floor %.1f ground %.1f in %.1f..%.1f | %s" % [id, cell.x, cell.y, floor_y, ground, low, high, " ".join(parts)]
