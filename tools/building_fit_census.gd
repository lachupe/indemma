extends SceneTree

# A census of buildings whose roof and walls disagree (worker borders6, 2026-10-18, review point 2 and E21: 104689 Winding Old Forest
# Road's hut under a flat lid with a row of room-high wall panels standing over it, 7623 Base of a Cliff's walls sunk under a flying
# roof). Round each room named by --room=ID (repeatable; the review's places by default) the window is drawn, and for every lid
# (MapRoof) in it, each side of each of its rooms that shows a wall: the top of the wall shown there (whichever room's copy the window
# shows, MapWindow.update_owners()) against the lid's eaves (MapRoof.base). A side disagrees where the wall stands over the eaves by
# more than TOLERANCE (walls through the roof) or the eaves over the wall by more than TOLERANCE past the lid's own clearance (a
# roof flying over its walls). Headless, writes nothing.
#
#   ./run.sh --headless --script tools/building_fit_census.gd -- --map=/path/to/adra.xml [--room=104689 ...] [--list]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const PLACES: Array[String] = ["104689", "104716", "2463", "2422", "7623", "2178", "105930", "11602", "1679", "8739"]
const TOLERANCE: float = 0.3
## How far from a room's side line a wall piece's middle may stand and still be that side's wall.
const NEAR: float = 1.0

var app: MapExplorer
var seen: Dictionary = {}
var counts: Dictionary = {"lids": 0, "sides": 0, "over": 0, "under": 0, "turf models": 0, "on a square floor": 0}
var bad: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var rooms: Array[String] = []
	var listing: bool = false
	for from_command_line: String in HeadlessWorld.values("room"):
		rooms.append(from_command_line)
	listing = listing or HeadlessWorld.flag("list")
	if rooms.is_empty():
		rooms.assign(PLACES)
	app = HeadlessWorld.open_world(self, "building_fit_census")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + rooms[0]
	app.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	for room: String in rooms:
		if not app.catalogue.room_table.has(room):
			continue
		app.navigator.request_room(room, true)
		await HeadlessWorld.drawn_frames(self, app.window, 3000)
		for frame: int in range(6):
			await process_frame
		judge_window(listing)
	print("building fit: %s" % counts)
	for line: String in bad:
		print("  " + line)
	quit(0)

func judge_window(listing: bool) -> void:
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	# Every wall piece the window shows, by its middle and top in the window's frame.
	var walls: Array[Array] = []
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view == null or not is_instance_valid(view):
			continue
		var holders: Array[Node] = []
		holders.append_array(view.wall_shells)
		holders.append_array(view.wall_groups)
		for holder: Node in holders:
			if holder == null or not is_instance_valid(holder) or not (holder as Node3D).is_visible_in_tree():
				continue
			for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				if mesh.mesh == null or not mesh.is_visible_in_tree() or BarrierFacts.of(mesh) != null or mesh.name.begins_with("DoorLeaf"):
					continue
				var box: AABB = (window.global_transform.affine_inverse() * mesh.global_transform) * mesh.mesh.get_aabb()
				walls.append([box.get_center(), box.end.y, id])
	# The window's lids and a miniature's (LocalSpaceRoot.add_lid_for(): a room drawn small in the frame round it, MapLayout.realise()).
	var lids: Dictionary = {}
	for key: Variant in window.roofing.roofs:
		lids[str(key)] = window.roofing.roofs[key]
	for space: Variant in window.local_spaces.space_roots:
		var holder: LocalSpaceRoot = window.local_spaces.space_roots[space] as LocalSpaceRoot
		if holder == null or not is_instance_valid(holder):
			continue
		for key: Variant in holder.roofs:
			lids[str(key)] = holder.roofs[key]
	for key: Variant in lids:
		var lid: MapRoof = lids[key] as MapRoof
		if lid == null or not is_instance_valid(lid) or not lid.is_visible_in_tree() or seen.has(str(key)):
			continue
		seen[str(key)] = true
		counts["lids"] = int(counts["lids"]) + 1
		# A hobbit-house model with the body outside: its rooms' own square floor shown under it is the plate it stood on (round 2).
		if lid.has_meta("turf_model") and not app.window.current in lid.rooms:
			counts["turf models"] = int(counts["turf models"]) + 1
			for room: String in lid.rooms:
				var floor_view: MapRoomView = window.views.get(room) as MapRoomView
				var floor: Node3D = floor_view.get_node_or_null("Ground") as Node3D if floor_view != null else null
				if floor != null and floor.is_visible_in_tree():
					counts["on a square floor"] = int(counts["on a square floor"]) + 1
					bad.append("FLOOR %s %s under %s" % [key, room, lid.get_meta("turf_model")])
					break
		var eave: float = window.to_local(lid.to_global(Vector3(0.0, lid.base, 0.0))).y
		for room: String in lid.rooms:
			var view: MapRoomView = window.views.get(room) as MapRoomView
			if view == null or not is_instance_valid(view):
				continue
			var centre: Vector3 = window.to_local(view.global_position)
			var rect: Rect2 = layout.rect_of(room)
			var half := Vector2(rect.size.x, rect.size.y) * Grid.SIZE * 0.5
			for side: int in range(4):
				var top: float = -INF
				var owner: String = ""
				# the side's own wall: this room's copy or the copy of a room across it (not the wall of a room whose cell the
				# building is drawn small in, against which it stands)
				var sharing: Array = layout.beside(room, side)
				for wall: Array in walls:
					# ... or of the room of the land whose cell the building is drawn small in (104711 round the farmhouse 104743)
					var holder: String = str(wall[2])
					if holder != room and not holder in sharing and not (layout.rect_of(holder).has_point(rect.get_center())
							and not MapPresentation.built_room(app.catalogue, app.overlay, holder, layout)):
						continue
					var at: Vector3 = wall[0]
					var off := Vector2(at.x - centre.x, at.z - centre.z)
					var on_line: bool = false
					match side:
						0: on_line = absf(off.x + half.x) < NEAR and absf(off.y) < half.y
						2: on_line = absf(off.x - half.x) < NEAR and absf(off.y) < half.y
						1: on_line = absf(off.y + half.y) < NEAR and absf(off.x) < half.x
						_: on_line = absf(off.y - half.y) < NEAR and absf(off.x) < half.x
					if on_line and float(wall[1]) > top:
						top = float(wall[1])
						owner = str(wall[2])
				if top == -INF:
					continue
				counts["sides"] = int(counts["sides"]) + 1
				var line: String = "%s %s side %d: wall top %.2f (%s's copy), eaves %.2f, %+.2f" % [key, room, side, top, owner, eave, top - eave]
				if top > eave + TOLERANCE:
					counts["over"] = int(counts["over"]) + 1
					bad.append("OVER " + line)
				elif top < eave - MapRoof.CLEARANCE - TOLERANCE:
					counts["under"] = int(counts["under"]) + 1
					bad.append("UNDER " + line)
				elif listing:
					print("  ok " + line)
