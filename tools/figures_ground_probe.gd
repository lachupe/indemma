extends SceneTree

# Whether the room's people stand on the ground as it is drawn (the user, 2026-10-02, on steep Misty Mountains rooms:
# "The cases when mobs (guard, orc) are either sinking in terrain or standing high above are not good"). On the real
# map with the land loaded, through the explorer as the game runs it: for each room asked, the body is put there, a
# crowd is sent in (Room.Chars.Set), and once it has walked to its places every figure's feet are compared with the
# drawn ground under them -- the highest of the room views' TerrainSurface meshes at that point, read off their
# triangles, so the mesh as drawn, not a function of it. A figure more than THRESHOLD off is a mismatch, printed with
# what the ground is made of where it stands, to tell the causes apart (classify()):
#   room      the surface query (GroundField.surface(), R.3 P1) answered from another room than the one the figure
#             stands in;
#   stale     the figure is not where its own stand point is now (the ground changed under it, and it was not re-placed);
#   mesh      the ground's function and the mesh drawn from it disagree there (the triangles' interpolation);
#   lift      none of those: the height the crowd's code lifted it by is not the ground's (raised room, eased edge, ...).
# Each figure is measured twice: with the camera behind the player and through the player's eyes (the crowd lays out
# ahead of the player then, RoomOccupants.set_viewer()). The player's own body is measured too.
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/figures_ground_probe.gd -- --map=/path/to/adra.xml
#       [--rooms=7829,8248,...] [--relief=LAYER.json] [--threshold=0.15] [--crowd=8]
#
# --relief= merges a relief_scale layer's rooms into the overlay in memory first (TODO R.2 L4-B; tools/relief_capture.gd
# does the same), on a build that reads the field. Exit 0 with no mismatch, 1 with any, 2 when the map does not load.
# tests/figures_ground_smoke.gd runs measure() over the same rooms and fails on any mismatch.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The rooms measured where none are given: steep Misty Mountains rooms the user saw (7829, 8248) and their
## neighbours, a street of Bree, and a field of the Shire's.
## Small Alcove (38018, Moria) has a floor that drops to a lower part and is drawn narrowed to 0.75 of its cell
## (a patch space), its people at that size.
const ROOMS: Array[String] = ["7829", "8248", "8312", "8288", "8264", "117078", "570", "38018"]
## How far off the drawn ground feet may stand, in world units.
const THRESHOLD: float = 0.15
## The crowd sent into each room: enough to fill two rows ahead of the player and the rings round the room.
const CROWD: Array[String] = ["a guard", "an orc", "a scholar", "a dwarf", "an elf", "a troll", "a goblin", "a wolf",
	"a hobbit", "a man"]

var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void:
		push_warning("figures_ground_probe: out of time")
		quit(2))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(2)
		return
	if not HeadlessWorld.argument("relief", "").is_empty():
		await merge_relief(self, app, HeadlessWorld.argument("relief", ""))
	var rooms: Array[String] = []
	for id: String in HeadlessWorld.argument("rooms", ",".join(ROOMS)).split(",", false):
		rooms.append(id)
	var threshold: float = float(HeadlessWorld.argument("threshold", str(THRESHOLD)))
	var count: int = int(HeadlessWorld.argument("crowd", str(CROWD.size())))
	var all: Array[Dictionary] = await survey(self, app, rooms, count)
	quit(1 if report(all, threshold) > 0 else 0)

## Merges a relief_scale layer's rooms into the explorer's overlay (tools/relief_capture.gd's way) and waits for the
## window to be built again.
static func merge_relief(tree: SceneTree, explorer: Node3D, path: String) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("No relief layer read from " + path)
		return
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	if not OverlayIO.load_files(candidate, HeadlessWorld.stack([]), explorer.catalogue, true):
		push_error(candidate.error)
		return
	var rooms: Dictionary = candidate.data.get("rooms", {})
	var given: Dictionary = (parsed as Dictionary).get("rooms", {})
	var bound: int = 0
	for key: String in given:
		var id: String = SpaceIds.bound_key(key, explorer.catalogue)
		if not explorer.catalogue.rooms.has(id) or not given[key] is Dictionary or not (given[key] as Dictionary).has("relief_scale"):
			continue
		if not rooms.has(id):
			rooms[id] = {}
		(rooms[id] as Dictionary)["relief_scale"] = clampf(float(given[key]["relief_scale"]), 0.7, 1.0)
		bound += 1
	candidate.data["rooms"] = rooms
	explorer.document.adopt_overlay(candidate, Callable(), true)
	print("figures_ground_probe: %d relief_scale rooms merged from %s" % [bound, path])
	await settle(tree, explorer)

static func settle(tree: SceneTree, explorer: Node3D) -> void:
	await HeadlessWorld.settle_ground(tree, explorer)

## Waits until nobody of the crowd, nor the player, is moving, for at most `limit` seconds.
static func still(tree: SceneTree, explorer: Node3D, limit: float = 8.0) -> void:
	var waited: float = 0.0
	while waited < limit:
		var moving: bool = explorer.actor.moving()
		for id: int in explorer.occupants.views:
			moving = moving or (explorer.occupants.views[id] as EntityView).moving()
		if not moving and waited > 0.5:
			break
		await tree.create_timer(0.1).timeout
		waited += 0.1
	for i: int in range(2):
		await tree.process_frame

## Follows the crowd frame by frame until it stands still (at most `limit` seconds): for each figure that moved, the
## frame it stood furthest off the drawn ground while it walked, as one of measure()'s rows (view `mode`).
static func walks(tree: SceneTree, explorer: Node3D, mode: String, limit: float = 8.0) -> Array[Dictionary]:
	var worst: Dictionary = {}
	var cache: Dictionary = {}
	var room: MapRoomView = explorer.window.view_of(explorer.body_view.body_room)
	var solids: Dictionary = solid_triangles(room) if room != null else {}
	var started: int = Time.get_ticks_msec()
	var quiet: int = 0
	while Time.get_ticks_msec() - started < int(limit * 1000.0):
		await tree.process_frame
		var moving: bool = false
		for id: int in explorer.occupants.views:
			var figure: EntityView = explorer.occupants.views[id]
			if figure == null or not figure.moving() or not figure.is_visible_in_tree():
				continue
			moving = true
			var feet: Vector3 = figure.global_position
			var drawn: Dictionary = drawn_ground(explorer, feet, cache, solids)
			var off: float = feet.y - float(drawn["height"])
			if not is_nan(off) and (not worst.has(id) or absf(off) > absf(float(worst[id]["off"]))):
				worst[id] = {"room": explorer.body_view.body_room, "view": mode, "who": str(explorer.occupants.mob_of(id).get("name", "")),
					"feet": feet.y, "ground": drawn["height"], "ground_room": drawn["room"], "off": off, "walking": true}
				diagnose(explorer.window.view_of(explorer.body_view.body_room), feet, worst[id])
		quiet = 0 if moving else quiet + 1
		if quiet > 10 and Time.get_ticks_msec() - started > 600:
			break
	var rows: Array[Dictionary] = []
	for id: Variant in worst:
		rows.append(worst[id])
	return rows

## Every room of `rooms`: the body put there, `count` of CROWD sent in, measured from behind and through the eyes.
static func survey(tree: SceneTree, explorer: Node3D, rooms: Array[String], count: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for id: String in rooms:
		if not explorer.catalogue.rooms.has(id):
			push_warning("figures_ground_probe: no room %s on this map" % id)
			continue
		if explorer.first_person:
			explorer.camera_controller.set_first_person(false)
		explorer.link.feed([[Protocol.ROOM_CHARS_SET, []]])
		explorer.navigator.request_room(id, true)
		await settle(tree, explorer)
		var crowd: Array = []
		for k: int in range(mini(count, CROWD.size())):
			crowd.append({"id": 41 + k, "name": CROWD[k], "type": "npc"})
		explorer.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
		all.append_array(await walks(tree, explorer, "walk-in"))
		all.append_array(measure(explorer, "behind"))
		explorer.camera_controller.set_first_person(true)
		all.append_array(await walks(tree, explorer, "walk-eyes"))
		all.append_array(measure(explorer, "eyes"))
		explorer.camera_controller.set_first_person(false)
	explorer.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	return all

## The drawn ground under `point` (x, z in the world): the highest of the visible TerrainSurface meshes' tops there,
## within `reach` of the point's own height; NAN where none is under it. `cache` keeps each mesh's world triangles.
static func drawn_ground(explorer: Node3D, point: Vector3, cache: Dictionary, solids: Dictionary = {}, reach: float = 6.0) -> Dictionary:
	var best: float = NAN
	var owner: String = ""
	for view: MapRoomView in explorer.window.views.values():
		if view == null or not view.is_visible_in_tree():
			continue
		for child: Node in RoomGroundFrame.ground_node(view).get_children():
			var shown := child as MeshInstance3D
			if shown == null or not str(shown.name).begins_with("TerrainSurface") or shown.mesh == null or not shown.visible:
				continue
			var key: int = shown.get_instance_id()
			if not cache.has(key):
				cache[key] = buckets(shown)
			var tris: PackedVector3Array = (cache[key] as Dictionary).get(Vector2i(floori(point.x), floori(point.z)), PackedVector3Array())
			var top: float = NAN
			for i: int in range(0, tris.size() - 2, 3):
				var h: float = height_in(tris[i], tris[i + 1], tris[i + 2], Vector2(point.x, point.z))
				if not is_nan(h) and (is_nan(top) or h > top):
					top = h
			if is_nan(top) or absf(top - point.y) > reach:
				continue
			if is_nan(best) or top > best:
				best = top
				owner = view.id
	# A room the surface owns has no plate (R2): the land is its ground, drawn as GroundHeight.at() (the mesh's own triangles).
	if is_nan(best):
		for view: MapRoomView in explorer.window.views.values():
			if view != null and view.surfaced and view.is_visible_in_tree():
				var ground: GroundHeight = explorer.catalogue.layout.ground
				var land: float = ground.at_local(Vector2(point.x, point.z), explorer.window.origin)
				if absf(land - point.y) <= reach:
					best = land
					owner = view.id
					break
	# A deck, a platform, a stair's tread: what lies face up within DECK_REACH of the feet, where it is nearer them.
	var deck: float = NAN
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			var key := Vector2i(floori(point.x) + dx, floori(point.z) + dz)
			if not solids.has(key):
				continue
			var tris: PackedVector3Array = solids[key][0]
			for i: int in range(0, tris.size() - 2, 3):
				var normal: Vector3 = (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i])
				if normal.length_squared() < 1e-12 or absf(normal.normalized().y) < 0.7:
					continue
				# Round the feet as well as under them: a plank deck's cracks (0.02 between boards 0.5 apart) fall
				# under feet at whole and half units.
				for nudge: Vector2 in [Vector2.ZERO, Vector2(0.12, 0.0), Vector2(-0.12, 0.0), Vector2(0.0, 0.12), Vector2(0.0, -0.12)]:
					var h: float = height_in(tris[i], tris[i + 1], tris[i + 2], Vector2(point.x, point.z) + nudge)
					if not is_nan(h) and absf(h - point.y) < DECK_REACH and (is_nan(deck) or absf(h - point.y) < absf(deck - point.y)):
						deck = h
	if not is_nan(deck) and (is_nan(best) or absf(deck - point.y) < absf(best - point.y)):
		return {"height": deck, "room": "deck"}
	return {"height": best, "room": owner}

## How far off the feet a face-up surface other than the ground (a deck, a platform) is taken as what they stand on.
const DECK_REACH: float = 0.5

## A mesh's triangles in the world, by the unit squares (x, z) their boxes cover.
static func buckets(shown: MeshInstance3D) -> Dictionary:
	var faces: PackedVector3Array = shown.mesh.get_faces()
	var to_world: Transform3D = shown.global_transform
	var by_square: Dictionary = {}
	for i: int in range(0, faces.size() - 2, 3):
		var a: Vector3 = to_world * faces[i]
		var b: Vector3 = to_world * faces[i + 1]
		var c: Vector3 = to_world * faces[i + 2]
		for x: int in range(floori(minf(a.x, minf(b.x, c.x))), floori(maxf(a.x, maxf(b.x, c.x))) + 1):
			for z: int in range(floori(minf(a.z, minf(b.z, c.z))), floori(maxf(a.z, maxf(b.z, c.z))) + 1):
				var key := Vector2i(x, z)
				var held: PackedVector3Array = by_square.get(key, PackedVector3Array())
				held.append_array(PackedVector3Array([a, b, c]))
				by_square[key] = held
	return by_square

## The height of the triangle a, b, c over `at`, or NAN where `at` is outside it (seen from above).
static func height_in(a: Vector3, b: Vector3, c: Vector3, at: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(at.x - a.x, at.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var v: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u < -1e-5 or v < -1e-5 or u + v > 1.0 + 1e-5:
		return NAN
	return a.y + u * (b.y - a.y) + v * (c.y - a.y)

## What the ground is made of at `feet` in the body's room `room`, added to `row`.
static func diagnose(room: MapRoomView, feet: Vector3, row: Dictionary, field: GroundField = null) -> void:
	row["surface"] = (room.ground_facts.shaped as ShapedRooms).surface_at(feet, feet.y)
	# What the one surface query answers there, from the feet's own height (R.3 P1), and from which room.
	var found: Dictionary = (field if field != null else FigureWalk.shaped_only()).surface(feet.x, feet.z, feet.y, false)
	row["ground_at"] = float(found.get("ground_y", NAN))
	row["ground_at_room"] = str(found.get("room", ""))
	if room == null:
		return
	var local: Vector3 = room.global_transform.affine_inverse() * feet
	var s: float = room.ground_facts.relief_scale
	var relief: PackedFloat32Array = room.ground_facts.relief
	var edge: PackedFloat32Array = room.ground_facts.land_edge
	var at := Vector2(local.x, local.z) * s
	row["local"] = Vector2(local.x, local.z)
	row["scale"] = s
	row["fn"] = (room.global_transform * Vector3(local.x, GroundHeight.in_room(room, local), local.z)).y
	row["floor"] = room.global_position.y
	row["hill"] = GroundHeight.room_hills_at(relief, at) if relief.size() >= 11 else 0.0
	row["lift"] = GroundHeight.room_lift_at(relief, at) if relief.size() >= 11 else 0.0
	row["ease"] = TerrainFacts.ease_weight(edge, at) if edge.size() >= TerrainFacts.EDGE_SIZE else 0.0
	row["plinth"] = room.find_child("Plinth", true, false) != null

## Every figure in the body's room, and the player: its feet against the drawn ground, and what the ground is made of
## there.
static func measure(explorer: Node3D, view_mode: String) -> Array[Dictionary]:
	var cache: Dictionary = {}
	var out: Array[Dictionary] = []
	var body: String = explorer.body_view.body_room
	var room: MapRoomView = explorer.window.view_of(body)
	var occupants: RoomOccupants = explorer.occupants
	var figures: Array = []
	for id: int in occupants.views:
		figures.append([id, occupants.views[id], str(occupants.mob_of(id).get("name", ""))])
	figures.append([-1, explorer.actor, "the player"])
	var solids: Dictionary = solid_triangles(room) if room != null else {}
	var taken: Array[Vector3] = obstacles_of(room)
	var floor_rect: Rect2 = explorer.walker.floor_rect(body)
	for entry: Array in figures:
		var figure: EntityView = entry[1]
		if figure == null or not figure.is_inside_tree() or not figure.visible:
			continue
		var feet: Vector3 = figure.global_position
		var drawn: Dictionary = drawn_ground(explorer, feet, cache, solids)
		var row: Dictionary = {"room": body, "view": view_mode, "who": entry[2], "feet": feet.y,
			"ground": drawn["height"], "ground_room": drawn["room"], "off": feet.y - float(drawn["height"])}
		diagnose(room, feet, row, explorer.walker.ground_field())
		row["place"] = placement_faults(explorer, room, figure, feet, figures, solids, taken, floor_rect)
		if int(entry[0]) >= 0:
			var stand: Vector3 = occupants.stand_point(int(entry[0]), occupants.mob_of(int(entry[0])))
			row["stand_y"] = occupants.to_global(stand).y
		out.append(row)
	return out

# -- Where the figures stand, besides how high (the placement survey) ---------------------------------------------------

## How far round its feet a figure's body reaches, and from how high over them to how high, at full size.
const BODY_RADIUS: float = 0.22
const BODY_LOW: float = 0.3
const BODY_HIGH: float = 1.3

## What is wrong with where `figure` stands, as words (the classes of the placement survey):
##   solid     its body crosses a mesh of the room that is not its ground (a prop, furniture, a wall, a tree, a rock);
##   obstacle  it stands inside one of the obstacle circles the crowd is kept off (NotableMobs.taken_in(), placed right);
##   overlap   another figure stands within a body's width of it;
##   outside   its feet are off the room's floor rectangle (walker.floor_rect());
##   stairwell it stands in a way up or down's well or on a space's footprint (RoomExits.in_stairwell());
##   doorway   it stands within a unit of a door or a stair's foot (RoomOccupants.doors);
##   water     the room is water (it swims or floats there);
##   size      it stands at another size than the room draws its people (MapWindow.drawn_scale()).
static func placement_faults(explorer: Node3D, room: MapRoomView, figure: EntityView, feet: Vector3, figures: Array,
		solids: Dictionary, taken: Array[Vector3], floor_rect: Rect2) -> PackedStringArray:
	var faults: PackedStringArray = []
	if room == null:
		return faults
	var s: float = figure.scale.x
	var hit: String = solid_at(solids, feet, BODY_RADIUS * s, BODY_LOW * s, BODY_HIGH * s)
	if not hit.is_empty():
		faults.append("solid:" + hit)
	for circle: Vector3 in taken:
		if Vector2(feet.x, feet.z).distance_to(Vector2(circle.x, circle.y)) < circle.z:
			faults.append("obstacle")
			break
	for other: Array in figures:
		var someone: EntityView = other[1]
		if someone == figure or someone == null or not someone.is_inside_tree() or someone.saddle.mount == figure or figure.saddle.mount == someone:
			continue
		if Vector2(feet.x, feet.z).distance_to(Vector2(someone.global_position.x, someone.global_position.z)) < 0.5 * s:
			faults.append("overlap")
			break
	if floor_rect.has_area() and not floor_rect.grow(-0.2 * s).has_point(Vector2(feet.x, feet.z)):
		faults.append("outside")
	if RoomExits.in_stairwell(room, room.to_local(feet), 0.2 * s):
		faults.append("stairwell")
	for door: Variant in explorer.occupants.doors.values():
		if door is Vector3 and Vector2(feet.x, feet.z).distance_to(Vector2((door as Vector3).x, (door as Vector3).z)) < 1.0 * s:
			faults.append("doorway")
			break
	if not explorer.walker.room_water(room.id).is_empty():
		faults.append("water")
	# The size it stands at against the size the room draws its people (MapWindow.drawn_scale()), but the player's own
	# mount, which keeps the player's.
	if figure.saddle.mount == null and absf(figure.scale.x - explorer.window.drawn_scale(room.id)) > 0.01:
		faults.append("size:%.2f/%.2f" % [figure.scale.x, explorer.window.drawn_scale(room.id)])
	return faults

## The obstacle circles the crowd is kept off (NotableMobs.taken_in()), as (x, z, radius) in the world, but each placed
## through the room's whole transform (taken_in() adds the view's position alone: a room drawn turned, stretched or
## smaller -- a miniature's, a mild miniature's -- has them where they would stand at full size, unturned).
static func obstacles_of(room: MapRoomView) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if room == null:
		return result
	var size: float = room.global_transform.basis.get_scale().x
	for spot: Vector3 in PropSlots.occupied(room):
		var at: Vector3 = room.global_transform * Vector3(spot.x, 0.0, spot.y)
		result.append(Vector3(at.x, at.z, spot.z * size))
	var props: Node = room.get_node_or_null("Props")
	if props != null:
		for holder: Node in props.get_children():
			var placed := holder as Node3D
			if placed == null:
				continue
			var spec: Dictionary = RoomProps.kinds().get(str(placed.get_meta("kind", "")), {})
			if spec.is_empty() or str(spec.get("place", "")) == "span":
				continue
			for spot: Vector3 in PropSlots.footprints(spec, {"position": placed.position, "yaw": placed.rotation.y}):
				var at: Vector3 = (props as Node3D).global_transform * Vector3(spot.x, 0.0, spot.y)
				result.append(Vector3(at.x, at.z, spot.z * size))
	return result

## The triangles of what stands in `room`, in the world, by unit square: every mesh under the room's view but its ground
## (TerrainSurface), its labels and what hangs overhead; a batch by its placements (the meta MapProps keeps, since a
## MultiMesh cannot be read back headless). Each square's entry is [triangles, the node's name for each triangle].
static func solid_triangles(room: MapRoomView) -> Dictionary:
	var by_square: Dictionary = {}
	for found: Node in room.find_children("*", "GeometryInstance3D", true, false):
		var shape := found as GeometryInstance3D
		if not shape.is_visible_in_tree() or str(shape.name).begins_with("TerrainSurface"):
			continue
		var mesh: Mesh = null
		var poses: Array = []
		if shape is MeshInstance3D:
			mesh = (shape as MeshInstance3D).mesh
			poses = [Transform3D.IDENTITY]
		elif shape is MultiMeshInstance3D:
			if bool(shape.get_meta("overhead", false)) or (shape as MultiMeshInstance3D).multimesh == null:
				continue
			var kind: String = str(shape.name).trim_prefix("Terrain_")
			if kind in PropSlots.GROUND_COVER_KINDS:
				continue
			mesh = (shape as MultiMeshInstance3D).multimesh.mesh
			poses = BatchPoses.of(shape)
		if mesh == null or poses.is_empty():
			continue
		var faces: PackedVector3Array = mesh.get_faces()
		if faces.is_empty():
			continue
		var label: String = str(shape.get_parent().name) + "/" + str(shape.name)
		for pose: Transform3D in poses:
			var to_world: Transform3D = shape.global_transform * pose
			for i: int in range(0, faces.size() - 2, 3):
				var a: Vector3 = to_world * faces[i]
				var b: Vector3 = to_world * faces[i + 1]
				var c: Vector3 = to_world * faces[i + 2]
				for x: int in range(floori(minf(a.x, minf(b.x, c.x))), floori(maxf(a.x, maxf(b.x, c.x))) + 1):
					for z: int in range(floori(minf(a.z, minf(b.z, c.z))), floori(maxf(a.z, maxf(b.z, c.z))) + 1):
						var key := Vector2i(x, z)
						if not by_square.has(key):
							by_square[key] = [PackedVector3Array(), PackedStringArray()]
						var entry: Array = by_square[key]
						var tris: PackedVector3Array = entry[0]
						tris.append_array(PackedVector3Array([a, b, c]))
						entry[0] = tris
						var names: PackedStringArray = entry[1]
						names.append(label)
						entry[1] = names
	return by_square

## The name of what a body standing at `feet`, `radius` round, from `low` over them to `high`, runs into among
## `solids` (solid_triangles()); "" for nothing. A triangle lying flat-ish is struck where one of five upright lines of
## the body (its middle and four round it) crosses it in that height; a standing one (a wall, a trunk's side) where it
## passes within the radius of the body's middle and reaches into that height.
static func solid_at(solids: Dictionary, feet: Vector3, radius: float, low: float, high: float) -> String:
	var flat := Vector2(feet.x, feet.z)
	var lines: Array[Vector2] = [flat, flat + Vector2(radius, 0.0), flat - Vector2(radius, 0.0), flat + Vector2(0.0, radius), flat - Vector2(0.0, radius)]
	var seen: Dictionary = {}
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			var key := Vector2i(floori(feet.x) + dx, floori(feet.z) + dz)
			if not solids.has(key):
				continue
			var tris: PackedVector3Array = solids[key][0]
			var names: PackedStringArray = solids[key][1]
			for t: int in range(names.size()):
				var a: Vector3 = tris[t * 3]
				var b: Vector3 = tris[t * 3 + 1]
				var c: Vector3 = tris[t * 3 + 2]
				if maxf(a.y, maxf(b.y, c.y)) < feet.y + low or minf(a.y, minf(b.y, c.y)) > feet.y + high:
					continue
				var normal: Vector3 = (b - a).cross(c - a)
				if normal.length_squared() < 1e-12:
					continue
				if absf(normal.normalized().y) < 0.25:
					var edges: Array = [[a, b], [b, c], [c, a]]
					for edge: Array in edges:
						var p: Vector2 = Vector2((edge[0] as Vector3).x, (edge[0] as Vector3).z)
						var q: Vector2 = Vector2((edge[1] as Vector3).x, (edge[1] as Vector3).z)
						if Geometry2D.get_closest_point_to_segment(flat, p, q).distance_to(flat) < radius:
							return names[t]
					continue
				for line: Vector2 in lines:
					var h: float = height_in(a, b, c, line)
					if not is_nan(h) and h > feet.y + low and h < feet.y + high:
						return names[t]
	return ""

## What made a mismatch (the header).
static func classify(row: Dictionary) -> String:
	if bool(row.get("walking", false)):
		return "walk (a straight line between two grounded places)"
	if not row.has("fn"):
		return "no room"
	if is_nan(float(row["ground"])):
		return "no ground"
	var causes: PackedStringArray = []
	if str(row.get("ground_at_room", "")) != str(row["room"]):
		causes.append("room(%s)" % row.get("ground_at_room", ""))
	if row.has("stand_y") and absf(float(row["stand_y"]) - float(row["feet"])) > 0.05:
		causes.append("stale")
	if absf(float(row["fn"]) - float(row["ground"])) > THRESHOLD:
		causes.append("mesh")
	if causes.is_empty():
		causes.append("lift")
	var ground: PackedStringArray = []
	if absf(float(row.get("hill", 0.0))) > 0.01: ground.append("hills")
	if absf(float(row.get("lift", 0.0))) > 0.01: ground.append("raised")
	if float(row.get("ease", 0.0)) > 0.01: ground.append("eased")
	if float(row.get("scale", 1.0)) < 1.0: ground.append("scaled")
	if bool(row.get("plinth", false)): ground.append("plinth")
	return ",".join(causes) + " on " + ("level" if ground.is_empty() else "+".join(ground))

## Prints every figure's line and the mismatches by room and cause; the number of mismatches.
static func report(rows: Array[Dictionary], threshold: float) -> int:
	var bad: int = 0
	var by_cause: Dictionary = {}
	var by_room: Dictionary = {}
	for row: Dictionary in rows:
		var off: float = float(row["off"])
		var wrong: bool = is_nan(off) or absf(off) > threshold
		var cause: String = classify(row) if wrong else ""
		print("%s %-6s %-6s %-12s feet %8.3f ground %8.3f (%s) off %+7.3f surface %8.3f fn %8.3f at %s s %.2f ground_at %.3f by %s hill %.2f lift %.2f ease %.2f %s" % [
			"BAD " if wrong else "ok  ", row["room"], row["view"], row["who"], row["feet"], row["ground"], row.get("ground_room", ""), off,
			row.get("surface", NAN), row.get("fn", NAN),
			row.get("local", Vector2.ZERO), row.get("scale", 1.0), row.get("ground_at", NAN), row.get("ground_at_room", ""),
			row.get("hill", 0.0), row.get("lift", 0.0), row.get("ease", 0.0), cause])
		if wrong:
			bad += 1
			by_cause[cause] = int(by_cause.get(cause, 0)) + 1
			by_room[row["room"]] = int(by_room.get(row["room"], 0)) + 1
	print("figures_ground_probe: %d figures measured, %d off the drawn ground by more than %.2f" % [rows.size(), bad, threshold])
	# Where they stand: the placement survey, of the crowd at rest (not the player).
	var placed: Dictionary = {}
	var placed_rooms: Dictionary = {}
	var at_rest: int = 0
	for row: Dictionary in rows:
		if not row.has("place") or str(row["who"]) == "the player":
			continue
		at_rest += 1
		var faults: PackedStringArray = row["place"]
		if not faults.is_empty():
			print("PLACE %-6s %-6s %-12s %s" % [row["room"], row["view"], row["who"], ", ".join(faults)])
		for fault: String in faults:
			var kind: String = fault.get_slice(":", 0)
			placed[kind] = int(placed.get(kind, 0)) + 1
			var key: String = "%s %s" % [row["room"], kind]
			placed_rooms[key] = int(placed_rooms.get(key, 0)) + 1
	print("figures_ground_probe: placement of %d figures at rest: %s" % [at_rest, placed])
	var keys: Array = placed_rooms.keys()
	keys.sort()
	for key: Variant in keys:
		print("  place %s: %d" % [key, placed_rooms[key]])
	for room: Variant in by_room:
		print("  room %s: %d" % [room, by_room[room]])
	for cause: Variant in by_cause:
		print("  %s: %d" % [cause, by_cause[cause]])
	return bad

# -- The ground audit's figures (R.3 P0, check f; tests/ground_audit_smoke.gd) --------------------------------------------

## The kinds of room a figure stands, wades or swims in, as the audit asks them: a room of open water alone among the land
## drawn as a pool or a creek's run (WaterRooms.pool_shape()), a river's course with its banks painted (course_sides()),
## other open water, the shallows, a river room under a bridge's deck (LayoutLand.under_bridge()), the deck itself
## (river_under()), a waterfront's deck (MapPresentation.waterfront_deck(), FIX.73), and land. Rooms of the world's frame that can be stood in.
static func figure_kind(explorer: Node3D, id: String) -> String:
	var catalogue: MapCatalogue = explorer.catalogue
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD or not catalogue.drawn(id) or not catalogue.mapped(id) or MapPresentation.is_deathtrap(catalogue, id):
		return ""
	if not LayoutLand.under_bridge(layout, id).is_empty():
		return "under a bridge"
	if not LayoutLand.river_under(layout, id).is_empty():
		return "bridge deck"
	# A pier, jetty, dock or landing (FIX.73): its people stand on its deck over the water, not on the water room's floor
	# (A Ruined Log Dock in the River Anduin, 105885, sampled as a creek's run, its figures 1.20 "over the ground").
	if not MapPresentation.waterfront_deck(catalogue, explorer.overlay, id).is_empty():
		return "waterfront deck"
	var terrain: String = catalogue.field(id, "terrain", "")
	if terrain in Vocab.terrain("water"):
		var pool: Vector4 = WaterRooms.pool_shape(catalogue, explorer.overlay, id)
		if pool.x == 1.0:
			return "lone pool"
		if pool.x == 2.0:
			return "lone creek run"
		if MapTerrain.course_sides(catalogue, explorer.overlay, id) != Vector4.ZERO:
			return "river course (painted banks)"
		return "shallows" if terrain == "SHALLOW" else "open water"
	if terrain in ["FIELD", "FOREST"]:
		return "land (field, forest)"
	if terrain in ["HILLS", "MOUNTAINS"]:
		return "land (hills)"
	return ""

## Up to `per_kind` rooms of each figure_kind(), spread over the map's (every n-th by id), and `extra` (FIX rooms) in
## their kinds: kind -> rooms.
static func figure_rooms(explorer: Node3D, per_kind: int, extra: Array[String] = []) -> Dictionary:
	var by_kind: Dictionary = {}
	var ids: Array = explorer.catalogue.rooms.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for id: String in ids:
		var kind: String = figure_kind(explorer, id)
		if not kind.is_empty():
			if not by_kind.has(kind):
				by_kind[kind] = []
			(by_kind[kind] as Array).append(id)
	var chosen: Dictionary = {}
	for kind: String in by_kind:
		var all: Array = by_kind[kind]
		var picked: Array[String] = []
		var step: int = maxi(1, all.size() / maxi(per_kind, 1))
		for k: int in range(step / 2, all.size(), step):
			if picked.size() >= per_kind:
				break
			picked.append(all[k])
		chosen[kind] = picked
	for id: String in extra:
		var kind: String = figure_kind(explorer, id)
		if kind.is_empty():
			kind = "other"
		if not chosen.has(kind):
			chosen[kind] = [] as Array[String]
		if not (chosen[kind] as Array).has(id):
			(chosen[kind] as Array).append(id)
	return chosen

## How far a wader's or a walker's feet may stand off the drawn ground, and how far over the water a swimmer's head and
## shoulders stand at least (tests/water_depth_smoke.gd's).
const AUDIT_FEET: float = 0.05
const AUDIT_HEAD: float = 0.3
const AUDIT_HEAD_ALONG: float = 0.05
const AUDIT_SHOULDERS: float = 0.2

## f: the rows tools/water_depth_probe.gd's survey() measured (the player's figure put in each room, standing or wading,
## then swimming along where it swims), into the audit's tallies (terrain_faults_probe.gd's Audit) by the rooms' kinds.
static func audit_figure_rows(audit: Variant, rows: Array[Dictionary], kinds: Dictionary) -> void:
	var kind_of: Dictionary = {}
	for kind: String in kinds:
		for id: String in kinds[kind]:
			kind_of[id] = kind
	for row: Dictionary in rows:
		var id: String = row["room"]
		var kind: String = kind_of.get(id, "other")
		var along: bool = str(row["name"]).ends_with("[swimming along]")
		var surface: float = float(row["drawn"])
		# On a deck the figure walks on the bridge's floor (MapTerrain.register_deck()), which is no TerrainSurface: the
		# survey's drawn ground there is the river's under it.
		if kind == "bridge deck" or kind == "waterfront deck":
			surface = float(row["floor"])
		var text: String = "%s %s" % [id, str(row["name"]).trim_suffix(" [swimming along]").left(26)]
		if is_nan(surface):
			audit.seen("f", "%s: no drawn ground under the figure" % kind)
			audit.fault("f", "%s: no drawn ground under the figure" % kind, 1.0, text)
			continue
		var head: float = float(row["head"]) - surface
		var shoulders: float = float(row["shoulders"]) - surface
		var feet: float = float(row["feet"]) - surface
		if str(row["figure_water"]).is_empty():
			var cls: String = "%s: standing, feet off the drawn ground" % kind
			audit.seen("f", cls)
			audit.watch(id, "f", cls, absf(feet), "feet %+.3f, head %+.2f over the drawn ground" % [feet, head])
			if absf(feet) > AUDIT_FEET:
				audit.fault("f", cls, absf(feet), "%s feet %+.2f, head %+.2f (water '%s')" % [text, feet, head, row["water_kind"]])
		elif along:
			var cls: String = "%s: swimming along, head under %.2f over the water" % [kind, AUDIT_HEAD_ALONG]
			audit.seen("f", cls)
			audit.watch(id, "f", cls, AUDIT_HEAD_ALONG - head, "head %+.2f" % head)
			if head < AUDIT_HEAD_ALONG:
				audit.fault("f", cls, AUDIT_HEAD_ALONG - head, "%s head %+.2f" % [text, head])
		else:
			var cls: String = "%s: treading water, head under %.2f or shoulders under %.2f" % [kind, AUDIT_HEAD, AUDIT_SHOULDERS]
			audit.seen("f", cls)
			var short: float = maxf(AUDIT_HEAD - head, AUDIT_SHOULDERS - shoulders)
			audit.watch(id, "f", cls, short, "head %+.2f, shoulders %+.2f, swims %s" % [head, shoulders, row["swims"]])
			if short > 0.0 or not bool(row["swims"]):
				audit.fault("f", cls, maxf(short, 0.0), "%s head %+.2f, shoulders %+.2f, swims %s" % [text, head, shoulders, row["swims"]])
