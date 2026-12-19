extends "res://tools/lib/tool_base.gd"

# FIX.495: what the client builds at a bridge's ends. Boots the game headless at each room of --rooms and, for each deck
# ("Props/bridge", "Props/drawbridge", "Props/bridge_cross") of a view within reach, prints the room's rectangle and scale,
# the deck's drawn length along its crossing against the room's, its walk height, and at each end of it and 1, 2 and 4
# units past: the land (GroundHeight) and the highest mesh of any other view over that point (a face, a crest, a cliff)
# against the walk. A step over WALK_REACH there is a blocked end. --census: over every deck room of the layout, how
# many are drawn off the room's length along their crossing when kept to their shape at the room's scale (the class
# DeckShape.turned() removes), by the crossing its ways give.
#
#   ./run.sh --headless --script tools/bridge_ends_probe.gd -- --map=$(tools/store_paths.py map) --rooms=118738,5549,34275 [--census]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DECKS: Array[String] = ["bridge", "drawbridge", "bridge_cross"]
const WALK_REACH: float = 0.6

var app: MapExplorer

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var rooms: PackedStringArray = HeadlessWorld.list("rooms", PackedStringArray())
	app = HeadlessWorld.open_world(self, "bridge_ends_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + (rooms[0] if not rooms.is_empty() else "1")
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	if HeadlessWorld.flag("census"):
		census()
	for room: String in rooms:
		app.navigator.request_room(room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for frame: int in range(20):
			await process_frame
		report(room)
	end_test(0)

func census() -> void:
	var layout: MapLayout = app.catalogue.layout
	var counts: Dictionary = {"decks": 0, "off_length": 0, "unknown_crossing": 0}
	var examples: Array[String] = []
	for id: Variant in app.catalogue.rooms:
		var room: String = str(id)
		var spans: bool = false
		for prop: String in app.overlay.room_props(app.catalogue, room):
			spans = spans or str(PropNames.kind_of(prop)) in DECKS
		if not spans:
			continue
		counts["decks"] += 1
		var ns: bool = not ExitRule.of_room(app.catalogue.rooms, room, "north").is_empty() or not ExitRule.of_room(app.catalogue.rooms, room, "south").is_empty()
		var ew: bool = not ExitRule.of_room(app.catalogue.rooms, room, "east").is_empty() or not ExitRule.of_room(app.catalogue.rooms, room, "west").is_empty()
		var dims: Vector2 = layout.dims_of(room)
		var scale: float = clampf(layout.scale_of(room), 0.01, 1.0)
		if ns == ew:
			counts["unknown_crossing"] += 1
		var along: float = dims.y if ns and not ew else dims.x if ew and not ns else maxf(dims.x, dims.y)
		# Kept to its shape the deck is drawn `scale` cells long whatever the room's length along its crossing.
		if absf(scale - along) > 0.02:
			counts["off_length"] += 1
			if examples.size() < 25:
				examples.append("%s %s dims %s scale %.2f crossing %s" % [room, app.catalogue.rooms[room].get("name", ""), dims, scale, "NS" if ns and not ew else "EW" if ew and not ns else "?"])
	print("CENSUS deck rooms %d, drawn off the room's length along the crossing when kept to shape %d (crossing unclear %d)" % [counts["decks"], counts["off_length"], counts["unknown_crossing"]])
	for line: String in examples:
		print("  off " + line)

func report(room: String) -> void:
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var middle: Vector3 = RectIndex.room_transform(layout, room, window.active_frame, window.origin).origin
	for near: String in window.views:
		var v: MapRoomView = window.views[near]
		if v == null or not is_instance_valid(v) or Vector2(v.global_position.x - middle.x, v.global_position.z - middle.z).length() > 24.0:
			continue
		for kind: String in DECKS:
			var holder := v.get_node_or_null("Props/" + kind) as Node3D
			if holder != null:
				deck_report(near, kind, holder, v)

func deck_report(room: String, kind: String, holder: Node3D, own: MapRoomView) -> void:
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var box := AABB()
	var first: bool = true
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node
		if mesh.mesh == null:
			continue
		var b: AABB = mesh.global_transform * mesh.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var walk: float = holder.global_position.y
	var along: Vector3 = holder.global_transform.basis.x
	var length: float = along.length() * ObjectBridges.DECK_LENGTH
	along = Vector3(along.x, 0.0, along.z).normalized()
	var dims: Vector2 = layout.dims_of(room)
	print("== %s %s %s dims %s scale %.3f deck drawn %.2f long (room %.2f along it) walk %.2f mesh box y %.2f..%.2f size %s look %s model %s" % [room,
		app.catalogue.rooms[room].get("name", ""), kind, dims, layout.scale_of(room), length,
		(dims.x if absf(along.x) >= absf(along.z) else dims.y) * ObjectBridges.DECK_LENGTH,
		walk, box.position.y, box.end.y, box.size, holder.get_meta("appearance", ""), holder.get_node_or_null("BridgeModelDeck") != null])
	var profile: PackedStringArray = []
	for step: int in range(-10, 11):
		var at: Vector3 = holder.global_position + along * float(step)
		profile.append("%+.1f" % (layout.ground.at_local(Vector2(at.x, at.z), window.origin) - walk))
	print("  land under the deck's line, -10..+10 a unit apart, against the walk: " + " ".join(profile))
	for end: float in [-1.0, 1.0]:
		for past: float in [0.0, 1.0, 2.0, 4.0]:
			var at: Vector3 = holder.global_position + along * end * (length / 2.0 + past)
			var land: float = layout.ground.at_local(Vector2(at.x, at.z), window.origin)
			var top: float = -INF
			var by: String = ""
			for near: String in window.views:
				var v: MapRoomView = window.views[near]
				if v == null or not is_instance_valid(v):
					continue
				for node: Node in v.find_children("*", "MeshInstance3D", true, false):
					var mesh: MeshInstance3D = node
					if mesh.mesh == null or not mesh.is_visible_in_tree() or holder.is_ancestor_of(mesh):
						continue
					var b: AABB = mesh.global_transform * mesh.mesh.get_aabb()
					if at.x >= b.position.x and at.x <= b.end.x and at.z >= b.position.z and at.z <= b.end.z and b.end.y > top and b.position.y < walk + 3.0:
						top = b.end.y
						by = "%s/%s" % [near, str(v.get_path_to(mesh)).right(60)]
			print("  end %+d past %.0f land %.2f (step %+.2f) highest mesh %.2f (step %+.2f) by %s%s" % [int(end), past, land, land - walk, top, top - walk, by,
				"  BLOCKED" if past <= 1.0 and (land - walk > WALK_REACH) else ""])
