extends SceneTree

# A census of the doors of the land (worker borders6, 2026-10-18, review E20: 105930 The Entrance to Mirkwood's east door, a fallen
# tree in its words, stood as a low clump of bushes on the path): every door side (a door or a secret, as Discovery leaves it) between
# a room the land holds and a room beside it under the open sky, its door object -- a hung leaf (RoomDoors' Door meta: a clump, a
# boulder, a log, a gate, a timber leaf) in the copy of the side the window shows -- and, where there is one, what it is made of and
# how far its foot stands off the land (Placement's ground, at() at the leaf's foot; a boulder and a clump sink a little by design).
# Visits every such door's room, or those named by --room=ID. Headless, writes nothing.
#
#   ./run.sh --headless --script tools/door_objects_census.gd -- --map=/path/to/adra.xml [--room=105930 ...] [--list] [--most=N] [--any-across]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The land's terrains, as the census counts a door side between two of them.
const LAND: Array[String] = ["FIELD", "FOREST", "HILLS", "MOUNTAINS", "ROAD", "BRUSH"]
## How far a leaf's foot may stand off the land before it floats or sinks.
const OFF: float = 0.35

var app: MapExplorer
var judged: Dictionary = {}
var counts: Dictionary = {"door sides": 0, "with object": 0, "missing": 0, "off ground": 0}
var made: Dictionary = {}
var lines: Array[String] = []
## --any-across: count a door side whatever the room across is (a miniature's, a room the land does not hold), not only between two
## rooms the land holds.
var any_across: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var rooms: Array[String] = []
	var listing: bool = false
	var most: int = 100000
	for from_command_line: String in HeadlessWorld.values("room"):
		rooms.append(from_command_line)
	listing = listing or HeadlessWorld.flag("list")
	any_across = any_across or HeadlessWorld.flag("any-across")
	most = int(HeadlessWorld.argument("most", str(most)))
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + (rooms[0] if not rooms.is_empty() else "105930")
	app.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	if rooms.is_empty():
		rooms = door_rooms()
	var visits: int = 0
	for room: String in rooms:
		if judged.has(room) or visits >= most:
			continue
		visits += 1
		app.navigator.request_room(room, true)
		await HeadlessWorld.drawn_frames(self, app.window, 3000)
		for frame: int in range(4):
			await process_frame
		judge_window(listing)
	print("door objects: %s; made %s; %d visits" % [counts, made, visits])
	for line: String in lines:
		print("  " + line)
	quit(0)

## The rooms of the land with a door on a compass side into another room of the land, on the world's storey.
func door_rooms() -> Array[String]:
	var found: Array[String] = []
	var catalogue: MapCatalogue = app.catalogue
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		if not catalogue.field(id, "terrain", "") in LAND or not catalogue.drawn(id):
			continue
		for side: int in range(4):
			var entry: Dictionary = catalogue.exits_of(id).get(Grid.SIDES[side], {})
			if not "DOOR" in entry.get("flags", []):
				continue
			for target: Variant in entry.get("outgoing", []):
				if catalogue.field(str(target), "terrain", "") in LAND:
					found.append(id)
					break
	found.sort()
	return found

func judge_window(listing: bool) -> void:
	var window: MapWindow = app.window
	var catalogue: MapCatalogue = app.catalogue
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view == null or not is_instance_valid(view) or judged.has(id) or not view.surfaced or not view.terrain in LAND:
			continue
		judged[id] = true
		for side: int in range(4):
			if side >= view.door_entries.size() or (view.door_entries[side] as Dictionary).is_empty():
				continue
			var across: Array = catalogue.layout.beside(id, side)
			var other: MapRoomView = null
			for candidate: Variant in across:
				if window.views.has(str(candidate)):
					other = window.views[str(candidate)]
			if other == null or (not other.surfaced and not any_across) or not other.terrain in LAND or not door_between(id, other.id, side):
				continue
			# each pair once, from its lower id
			if int(other.id) < int(id) and judged.has(other.id):
				continue
			counts["door sides"] = int(counts["door sides"]) + 1
			var leaves: Array[MeshInstance3D] = []
			for holder_view: MapRoomView in [view, other]:
				var at: int = side if holder_view == view else (side + 2) % 4
				for holder: Node3D in [holder_view.wall_shells[at], holder_view.wall_groups[at] if at < holder_view.wall_groups.size() else null]:
					if holder == null or not holder.is_visible_in_tree():
						continue
					for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
						if node.has_meta(Door.META) and (node as MeshInstance3D).is_visible_in_tree() and not node in leaves:
							leaves.append(node as MeshInstance3D)
			var label: String = "%s %s side %d (%s) -> %s, look %s" % [id, catalogue.rooms[id].get("name", ""), side,
				view.terrain, other.id, EdgeWays.look_on(catalogue, app.overlay, id, side)]
			if leaves.is_empty():
				counts["missing"] = int(counts["missing"]) + 1
				lines.append("MISSING " + label)
				continue
			counts["with object"] = int(counts["with object"]) + 1
			var kind: String = str(leaves[0].get_meta("made", leaves[0].name))
			made[kind] = int(made.get(kind, 0)) + 1
			# the leaf's foot against the land: its lowest point over the land under its middle
			var worst: float = 0.0
			for leaf: MeshInstance3D in leaves:
				# the leaf and what hangs on it (a gate's lower rails and stiles are children of its top rail)
				var box: AABB = (view.global_transform.affine_inverse() * leaf.global_transform) * leaf.mesh.get_aabb()
				for part: Node in leaf.find_children("*", "MeshInstance3D", true, false):
					var piece := part as MeshInstance3D
					if piece.mesh != null:
						box = box.merge((view.global_transform.affine_inverse() * piece.global_transform) * piece.mesh.get_aabb())
				var ground: float = float(Placement.view_ground(view).call(Vector3(box.get_center().x, 0.0, box.get_center().z)))
				var off: float = box.position.y - ground
				if absf(off) > absf(worst):
					worst = off
			if absf(worst) > OFF:
				counts["off ground"] = int(counts["off ground"]) + 1
				lines.append("OFF %+.2f %s, %s" % [worst, label, kind])
			elif listing:
				lines.append("ok %s, %s" % [label, kind])

## Whether a door (a DOOR exit, a secret's too) leads between the two rooms across side `side`, either way.
func door_between(id: String, other: String, side: int) -> bool:
	var catalogue: MapCatalogue = app.catalogue
	var mine: Dictionary = catalogue.exits_of(id).get(Grid.SIDES[side], {})
	var theirs: Dictionary = catalogue.exits_of(other).get(Grid.SIDES[(side + 2) % 4], {})
	return ("DOOR" in mine.get("flags", []) and other in mine.get("outgoing", [])) \
		or ("DOOR" in theirs.get("flags", []) and id in theirs.get("outgoing", []))
