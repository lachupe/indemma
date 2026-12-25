extends "res://tools/lib/tool_base.gd"

# Flicker (z-fighting): two drawn surfaces at nearly one height over one place. Boots the game headless, goes to each room of --rooms and,
# over EVERY visible mesh of the window within RADIUS of it (rooms, spaces, a frame's land, the surround, water) and the world's land as it is
# drawn, finds the faces turned up lying within CLEAR of another mesh's face over the same point. Prints one JSON line a room: the fights by
# the pair of LAYERS (what each surface is), with faces, area, the smallest gap and whether the two share a material (one colour: unseen).
#
#   ./run.sh --headless --script tools/flicker_census.gd -- --map=$(tools/store_paths.py map) --rooms=1196,116166 [--out=FILE]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const CLEAR: float = SurfaceRank.STEP
const RADIUS: float = 14.0
const BUCKET: float = 2.0
const LAND: String = "land"
## Least area (square units) of a pair worth reporting: a sliver at a seam does not read as a flicker.
const LEAST_AREA: float = 0.05
const EXAMPLES: int = 6
## The land's own meshes are displaced by their shader: their arrays are not what is drawn (the LAND layer stands for them).
const SHADER_DRAWN: Array[String] = ["world_terrain", "horizon"]

var app: MapExplorer

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var rooms: PackedStringArray = HeadlessWorld.list("rooms", PackedStringArray())
	var out_path: String = HeadlessWorld.argument("out", "")
	var out: FileAccess = FileAccess.open(out_path, FileAccess.WRITE) if out_path != "" else null
	app = HeadlessWorld.open_world(self, "flicker_census")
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
		if not app.catalogue.room_table.has(room):
			continue
		app.navigator.request_room(room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for frame: int in range(20):
			await process_frame
		var line: String = JSON.stringify({"room": room, "frame": str(app.window.active_frame), "fights": census(room)})
		print("FLICKER ", line)
		if out != null:
			out.store_line(line)
	if out != null:
		out.close()
	end_test(0)

## What a mesh is, from its place in the window: the room's floor, a prop's kind, a way, a frame's land, the surround.
static func layer_of(path: String) -> String:
	var parts: PackedStringArray = []
	for part: String in path.split("/"):
		if part.begins_with("@") or part.is_valid_int():
			continue
		parts.append(part.rstrip("0123456789_"))
	if parts.is_empty():
		return "other"
	var at: int = parts.find("Props")
	if at >= 0 and at + 1 < parts.size():
		return "prop:" + parts[at + 1]
	if parts.has("TerrainSurface") or parts.has("Ground"):
		return "floor" if not path.contains("space:") else "space_ground"
	return "/".join(parts.slice(maxi(parts.size() - 2, 0)))

static func shader_drawn(mesh: MeshInstance3D, surface: int) -> bool:
	var material: Material = mesh.get_active_material(surface)
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		var path: String = (material as ShaderMaterial).shader.resource_path
		for name: String in SHADER_DRAWN:
			if path.contains(name):
				return true
	return false

func census(room: String) -> Dictionary:
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var middle: Vector3 = RectIndex.room_transform(layout, room, window.active_frame, window.origin).origin
	var tris: Array = []
	var buckets: Dictionary = {}
	var reach := AABB(Vector3(middle.x - RADIUS, -100000.0, middle.z - RADIUS), Vector3(RADIUS * 2.0, 200000.0, RADIUS * 2.0))
	for node: Node in window.find_children("*", "MeshInstance3D", true, false):
		var g: MeshInstance3D = node
		if g.mesh == null or not g.is_visible_in_tree() or not (g.global_transform * g.get_aabb()).intersects(reach):
			continue
		var xform: Transform3D = g.global_transform
		var path: String = str(window.get_path_to(g))
		var layer: String = layer_of(path)
		for s: int in range(g.mesh.get_surface_count()):
			if (g.mesh is ArrayMesh and (g.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES) or shader_drawn(g, s):
				continue
			var material: Material = g.get_active_material(s)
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
				tris.append([a, b, c, "%d#%d" % [g.get_instance_id(), s], layer, material.get_instance_id() if material != null else 0, path])
				var lo := Vector2i(floori(minf(a.x, minf(b.x, c.x)) / BUCKET), floori(minf(a.z, minf(b.z, c.z)) / BUCKET))
				var hi := Vector2i(floori(maxf(a.x, maxf(b.x, c.x)) / BUCKET), floori(maxf(a.z, maxf(b.z, c.z)) / BUCKET))
				for bx: int in range(lo.x, hi.x + 1):
					for bz: int in range(lo.y, hi.y + 1):
						var key := Vector2i(bx, bz)
						if not buckets.has(key):
							buckets[key] = []
						(buckets[key] as Array).append(k)
	var pairs: Dictionary = {}
	var on_land: bool = window.active_frame == MapLayout.WORLD and layout.ground != null and layout.ground.has_land()
	for k: int in range(tris.size()):
		var t: Array = tris[k]
		var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
		var area: float = ((t[1] - t[0]) as Vector3).cross(t[2] - t[0]).length() * 0.5
		var seen: Dictionary = {}
		for other: int in buckets.get(Vector2i(floori(mid.x / BUCKET), floori(mid.z / BUCKET)), []):
			var o: Array = tris[other]
			if other == k or o[3] == t[3] or seen.has(o[3]):
				continue
			var h: float = height_in(o[0], o[1], o[2], Vector2(mid.x, mid.z))
			if is_nan(h) or absf(h - mid.y) >= CLEAR:
				continue
			seen[o[3]] = true
			add(pairs, t[4], o[4], area, absf(h - mid.y), t[5] == o[5], [t[6], o[6]])
		if on_land:
			var cell := Vector2i(roundi(mid.x / Grid.SIZE) + window.origin.x, roundi(-mid.z / Grid.SIZE) + window.origin.y)
			if layout.ground.owns(cell):
				var drawn: float = layout.ground.at_local(Vector2(mid.x, mid.z), window.origin) - SurfaceRank.LAND_UNDER
				if absf(drawn - mid.y) < CLEAR:
					add(pairs, t[4], LAND, area, absf(drawn - mid.y), false)
	var kept: Dictionary = {}
	for key: String in pairs:
		if float(pairs[key]["area"]) >= LEAST_AREA:
			kept[key] = pairs[key]
	return kept

## One face's fight into its pair (the two layers in one order; each face of a pair counts once for each side it lies on).
static func add(pairs: Dictionary, a: String, b: String, area: float, gap: float, same: bool, paths: Array = []) -> void:
	var key: String = "%s | %s" % [a, b] if a <= b else "%s | %s" % [b, a]
	if not pairs.has(key):
		pairs[key] = {"faces": 0, "area": 0.0, "gap": gap, "same_material": 0, "drawn_by": []}
	var entry: Dictionary = pairs[key]
	for path: Variant in paths:
		if (entry["drawn_by"] as Array).size() < EXAMPLES and not (entry["drawn_by"] as Array).has(path):
			(entry["drawn_by"] as Array).append(path)
	entry["faces"] = int(entry["faces"]) + 1
	entry["area"] = snappedf(float(entry["area"]) + area, 0.01)
	entry["gap"] = snappedf(minf(float(entry["gap"]), gap), 0.0001)
	entry["same_material"] = int(entry["same_material"]) + (1 if same else 0)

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
