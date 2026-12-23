extends SceneTree

# A walk through the game for counting what the engine prints while it runs and as it exits (tests/run_all.sh counts
# the lines in a test's log; tests/console_lines_smoke.gd): "BUG, indexing did not unpair geometries from light" (Godot #121989, at
# instance_set_scenario and at instance_set_base), "N ObjectDB instances were leaked at exit" and "N resources still in
# use at exit". The body is walked room by room, as MUME moves it, along the shortest ways between the rooms named,
# with the eyes' view (the ceilings, the lights set on a vault) switched on and off at each of them, and the game is
# then closed as the user closes it.
#
# The unpair line is printed only where the scene is drawn: under --headless nothing is paired with a light, so run it
# off screen in a virtual display for that line, and headless for the leaks alone:
#
#   tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/console_walk.gd -- --map=$(tools/store_paths.py map) [--route=NAME,...] [--limit=600] [--frames=6] [--orphans]
#   ./run.sh --headless --script tools/console_walk.gd -- --map=...
#
# --route names which of ROUTES are walked (all by default). --rooms=A,B,C walks those instead. Nothing is written to
# the player's settings; the shipped layers alone are loaded. The last line says how many steps were taken.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The walks: up and down a storey of the world (WORLD_STAIR, first: it is what printed the unpair lines); Moria's halls (the Hall of Lore, the Stairwell, the Dining Hall); Bree with the Prancing Pony entered
## and left; an orc cave (Goblin-town: a cavern, the Great Hall, the Warg Kennels).
const ROUTES: Dictionary = {
	"storey": [WORLD_STAIR],
	"moria": ["37246", "37815", "37831", "37246", OPEN_LAND],
	"bree": ["117613", "117078", "117079", "117610", "117079", "117078", "117613", OPEN_LAND],
	"orcs": ["9232", "9242", "9366", "9232", OPEN_LAND],
}
## A way down in the world's own frame from an upper storey to the ground (the first the map has, by room number): the
## body is put on the ground, walks up and comes down again. The distant map's tiles are drawn on the upper storey and
## left undrawn on the ground, which is where a geometry's layers changed under a light (MapHorizon.apply_land_over();
## RenderLayers.UNDRAWN_LAYER).
const WORLD_STAIR: String = "stair"
## Where each walk ends: the nearest room on the world's ground, walked to. Coming out of a place onto the world's
## ground near the height of the distant map is what left a light with geometry it was not unpaired from
## (MapHorizon.apply_land_over() took its batches off every layer there, until 2026-10-08), so every walk goes there last.
const OPEN_LAND: String = "out"
## The longest way walked between two named rooms; further apart, the body is put there.
const LONGEST_WAY: int = 40

var app: MapExplorer
var steps: int = 0
var jumps: int = 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Console walk: out of time after %.0f s" % limit)
		quit(2))
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "console_walk")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("Console walk: the map did not load")
		quit(1)
		return
	var named: Array = []
	if not HeadlessWorld.argument("rooms").is_empty():
		named = [Array(HeadlessWorld.argument("rooms").split(",", false))]
	else:
		for route: String in HeadlessWorld.argument("route", ",".join(PackedStringArray(ROUTES.keys()))).split(",", false):
			if not ROUTES.has(route):
				push_error("Console walk: no route %s (%s)" % [route, ", ".join(PackedStringArray(ROUTES.keys()))])
				quit(1)
				return
			named.append(ROUTES[route])
	for listed: Array in named:
		var rooms: Array = listed
		if rooms == [WORLD_STAIR]:
			rooms = world_stair(app.catalogue)
			print("Console walk: the world's stair %s" % [rooms])
		var at: String = ""
		for room: Variant in rooms:
			var id: String = str(room)
			if id == OPEN_LAND:
				id = nearest_outside(at)
				print("Console walk: out to %s %s" % [id, app.catalogue.rooms.get(id, {}).get("name", "")])
			if not app.catalogue.rooms.has(id):
				push_warning("Console walk: no room %s on this map" % id)
				continue
			var way: Array[String] = []
			if not at.is_empty():
				way = way_between(at, id)
			if way.is_empty():
				jumps += 1
				app.navigator.confirm_room(id, true)
				await settle(true)
			else:
				for next: String in way:
					steps += 1
					app.navigator.confirm_room(next)
					await settle(next == id)
			at = id
			# The eyes' view and back: the ceilings and what is lit under them are built and hidden again.
			app.camera_controller.set_first_person(true)
			await frames(int(HeadlessWorld.argument("frames", "6")) * 3)
			app.camera_controller.set_first_person(false)
			await frames(int(HeadlessWorld.argument("frames", "6")))
	# --orphans: the nodes outside the tree as the walk ends, each with what it is; whatever of them nothing frees is
	# counted by the engine's "ObjectDB instances were leaked at exit".
	if HeadlessWorld.flag("orphans"):
		for found: Variant in Node.get_orphan_node_ids():
			var node := instance_from_id(int(found)) as Node
			if node == null:
				continue
			var mesh := node as MeshInstance3D
			print("Console walk: orphan %s %s%s%s metas %s children %d" % [node.get_class(), node.name,
				"" if node.get_script() == null else " (%s)" % (node.get_script() as Script).resource_path,
				"" if mesh == null or mesh.mesh == null else " mesh %s %s surfaces %d material %s" % [mesh.mesh.resource_path, mesh.mesh.get_aabb(),
					mesh.mesh.get_surface_count(), mesh.material_override],
				node.get_meta_list(), node.get_child_count()])
	print("Console walk: done, %d steps walked, %d rooms the body was put in" % [steps, jumps])
	quit(0)

## The shortest way from one room to another by the map's exits, without the room it starts in; [] when there is none
## within LONGEST_WAY steps.
func way_between(from: String, to: String) -> Array[String]:
	var came: Dictionary = {from: ""}
	var queue: Array[String] = [from]
	var depth: Dictionary = {from: 0}
	while not queue.is_empty():
		var room: String = queue.pop_front()
		if room == to:
			break
		if int(depth[room]) >= LONGEST_WAY:
			continue
		for direction: String in app.catalogue.exits_of(room):
			for target: String in ExitRule.of_room(app.catalogue.rooms, room, direction):
				if not came.has(target) and app.catalogue.rooms.has(target):
					came[target] = room
					depth[target] = int(depth[room]) + 1
					queue.append(target)
	var way: Array[String] = []
	if not came.has(to):
		return way
	var walk: String = to
	while walk != from:
		way.push_front(walk)
		walk = str(came[walk])
	return way

## The nearest room to `from` by the map's exits that stands in the world's own frame on its ground storey; `from`
## itself when none is within LONGEST_WAY steps.
func nearest_outside(from: String) -> String:
	var seen: Dictionary = {from: 0}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var room: String = queue.pop_front()
		var layout: MapLayout = app.catalogue.layout
		if layout.frame_of(room) == MapLayout.WORLD and layout.storey_of(room) == 0 and room != from:
			return room
		if int(seen[room]) >= LONGEST_WAY:
			continue
		for direction: String in app.catalogue.exits_of(room):
			for target: String in ExitRule.of_room(app.catalogue.rooms, room, direction):
				if not seen.has(target) and app.catalogue.rooms.has(target):
					seen[target] = int(seen[room]) + 1
					queue.append(target)
	return from

## [ground, upper, ground]: the lowest-numbered room of the world's own frame on its ground storey whose way up leads
## to a room of that frame one storey up which leads back down to it; [] when the map has none.
static func world_stair(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		if layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0 or not catalogue.exits_of(id).has("up"):
			continue
		for upper: String in ExitRule.of_room(catalogue.rooms, id, "up"):
			if catalogue.rooms.has(upper) and layout.frame_of(upper) == MapLayout.WORLD and layout.storey_of(upper) == 1 \
					and id in ExitRule.of_room(catalogue.rooms, upper, "down"):
				return [id, upper, id]
	return []

func frames(count: int) -> void:
	for i: int in range(maxi(count, 1)):
		await process_frame

## A step's frames; at a room named, until the window has drawn everything round it (twenty seconds at most).
func settle(whole: bool) -> void:
	await frames(int(HeadlessWorld.argument("frames", "6")))
	if not whole:
		return
	await HeadlessWorld.drawn_whole(self, app.window, 20.0)
	await frames(int(HeadlessWorld.argument("frames", "6")))
