extends "res://tools/lib/tool_base.gd"

# FIX.525: two drawn surfaces at one height fight (z-fighting: "why is this bridge flickering ALL THE TIME"). Boots the
# game headless at each room of --rooms and, over every visible mesh of the views within RADIUS of it, finds the faces
# turned up whose middle lies over another face turned up, of any mesh, less than CLEAR above or under it: two surfaces
# fighting. Prints them grouped by the pair of meshes, with their height and the room they belong to; and for each deck
# ("Props/bridge", "Props/drawbridge", "Props/bridge_cross") the land (GroundHeight) along its middle line against its walk.
#
#   ./run.sh --headless --script tools/deck_surfaces_probe.gd -- --map=$(tools/store_paths.py map) --rooms=1196,116166

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DECKS: Array[String] = ["bridge", "drawbridge", "bridge_cross"]
const CLEAR: float = 0.03
const RADIUS: float = 16.0
const BUCKET: float = 2.0

var app: MapExplorer

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var rooms: PackedStringArray = HeadlessWorld.list("rooms", PackedStringArray())
	app = HeadlessWorld.open_world(self, "deck_surfaces_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + (rooms[0] if not rooms.is_empty() else "1")
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for room: String in rooms:
		app.navigator.request_room(room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for frame: int in range(20):
			await process_frame
		report(room)
	end_test(0)

func report(room: String) -> void:
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var middle: Vector3 = RectIndex.room_transform(layout, room, window.active_frame, window.origin).origin
	print("== %s %s" % [room, app.catalogue.rooms[room].get("name", "")])
	# Every face turned up, bucketed by its (x, z).
	var tris: Array = []      # [a, b, c, label]
	var buckets: Dictionary = {}
	for near: String in window.views:
		var v: MapRoomView = window.views[near]
		if v == null or not is_instance_valid(v) or Vector2(v.global_position.x - middle.x, v.global_position.z - middle.z).length() > RADIUS + 16.0:
			continue
		for kind: String in DECKS:
			var holder := v.get_node_or_null("Props/" + kind) as Node3D
			if holder != null:
				var lands: PackedStringArray = []
				for x: float in [-8.0, -7.5, -7.0, -6.0, -4.0, 0.0, 4.0, 6.0, 7.0, 7.5, 8.0]:
					var at: Vector3 = holder.global_transform * Vector3(x, 0, 0)
					lands.append("%+.2f" % (layout.ground.at_local(Vector2(at.x, at.z), window.origin) - holder.global_position.y))
				print("  deck %s/%s walk %.3f look %s props %s; land along its middle line (x -8..8) against the walk: %s" % [near, kind,
					holder.global_position.y, holder.get_meta("appearance", ""), app.overlay.room_props(app.catalogue, near), " ".join(lands)])
		for node: Node in v.find_children("*", "MeshInstance3D", true, false):
			var g: MeshInstance3D = node
			if g.mesh == null or not g.is_visible_in_tree():
				continue
			var xform: Transform3D = g.global_transform
			var label: String = "%s:%s" % [near, str(v.get_path_to(g)).right(70)]
			for s: int in range(g.mesh.get_surface_count()):
				var arrays: Array = g.mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var count: int = index.size() if not index.is_empty() else verts.size()
				for i: int in range(0, count - 2, 3):
					var a: Vector3 = xform * verts[index[i] if not index.is_empty() else i]
					var b: Vector3 = xform * verts[index[i + 1] if not index.is_empty() else i + 1]
					var c: Vector3 = xform * verts[index[i + 2] if not index.is_empty() else i + 2]
					var n: Vector3 = (c - a).cross(b - a)   # Godot winds a front face clockwise
					if n.length() < 1e-6 or n.normalized().y < 0.7:
						continue
					var mid: Vector3 = (a + b + c) / 3.0
					if Vector2(mid.x - middle.x, mid.z - middle.z).length() > RADIUS:
						continue
					var k: int = tris.size()
					tris.append([a, b, c, "%s#%d" % [label, s]])
					var lo := Vector2i(floori(minf(a.x, minf(b.x, c.x)) / BUCKET), floori(minf(a.z, minf(b.z, c.z)) / BUCKET))
					var hi := Vector2i(floori(maxf(a.x, maxf(b.x, c.x)) / BUCKET), floori(maxf(a.z, maxf(b.z, c.z)) / BUCKET))
					for bx: int in range(lo.x, hi.x + 1):
						for bz: int in range(lo.y, hi.y + 1):
							var key := Vector2i(bx, bz)
							if not buckets.has(key):
								buckets[key] = []
							buckets[key].append(k)
	var pairs: Dictionary = {}
	for k: int in range(tris.size()):
		var t: Array = tris[k]
		var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
		for other: int in buckets.get(Vector2i(floori(mid.x / BUCKET), floori(mid.z / BUCKET)), []):
			if other == k or tris[other][3] == t[3]:
				continue
			var o: Array = tris[other]
			var h: float = height_in(o[0], o[1], o[2], Vector2(mid.x, mid.z))
			if is_nan(h) or absf(h - mid.y) >= CLEAR:
				continue
			var key: String = "%s  vs  %s" % [t[3], o[3]]
			if not pairs.has(key):
				pairs[key] = [0, mid.y]
			pairs[key][0] += 1
	for key: String in pairs:
		print("  FIGHT %d faces at %.2f: %s" % [pairs[key][0], pairs[key][1], key])
	print("  %d pairs of meshes fight" % pairs.size())

## The height of triangle (a, b, c) over point p, NAN where p is not strictly inside it.
static func height_in(a: Vector3, b: Vector3, c: Vector3, p: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(p.x - a.x, p.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var w: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u <= 1e-4 or w <= 1e-4 or u + w >= 1.0 - 1e-4:
		return NAN
	return a.y + u * (b.y - a.y) + w * (c.y - a.y)
