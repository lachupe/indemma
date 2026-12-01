extends SceneTree

# Counts for the review of 2026-09-30's terrain faults T3 and T9 (archive: review-2026-09-30/report-part1.md (git tag docs-archive-2026-10-21)), and the
# cost of surface_at() over dead entries.
#
#   ./run.sh --headless --script tools/terrain_faults_probe.gd -- --map=$(tools/store_paths.py map)
#
# T3: every room of the world's frame whose ground has hills and whose side gives way to the land between the rooms
# (MapRoomView.land_spans_of()): along each such stretch, a point a unit apart at the line the floor gives way along
# (edge_reach(), the same line as edge_wander.gdshaderinc), the room's ground there (floor_of + relief_height) against
# the land drawn there (WorldSurface's heights, bilinear, as world_terrain.gdshader reads them near rooms). A side is
# open where the room's ground stands more than 1 over the land anywhere along it.
# T9: every two rooms under water sharing a side, the flow the sheet over each draws along that side.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	for i: int in range(3):
		await process_frame
	# Without the fade first (the land's cells left out of the relief, as before 2026-09-30), then with it.
	probe_t3(false)
	probe_t3(true)
	probe_hill_volume()
	probe_t9()
	probe_weakrefs()
	quit(0)

static func edge_reach(p: Vector2) -> float:
	var n: float = TerrainFacts.edge_noise(p * 0.19) * 0.7 + TerrainFacts.edge_noise(p * 0.71 + Vector2(17.0, 5.0)) * 0.3
	return 3.6 * smoothstep(0.18, 0.82, n)

## The land's height at a point of the world in cells (x east, y north), bilinear over the surface's texels.
static func land_height(surface: Object, cell: Vector2) -> float:
	var texels: int = surface.texels
	var heights: Image = surface.heights
	var sx: float = (cell.x - surface.west + 0.5) * texels - 0.5
	var sy: float = (surface.north - cell.y + 0.5) * texels - 0.5
	var x0: int = int(floorf(sx))
	var y0: int = int(floorf(sy))
	var fx: float = sx - x0
	var fy: float = sy - y0
	var w: int = heights.get_width()
	var h: int = heights.get_height()
	var at := func(x: int, y: int) -> float:
		return heights.get_pixel(clampi(x, 0, w - 1), clampi(y, 0, h - 1)).r
	return lerpf(lerpf(at.call(x0, y0), at.call(x0 + 1, y0), fx), lerpf(at.call(x0, y0 + 1), at.call(x0 + 1, y0 + 1), fx), fy)

func probe_t3(fade: bool) -> void:
	t3(app, fade)

## T3 over the map (the header), printed; its numbers, for the ground audit (tests/ground_audit_smoke.gd): "rooms",
## "sides", "samples", "open" (sides open > 1), "median", "p90", "max", "worst" ([gap, room, side], the worst first).
static func t3(app: Node, fade: bool) -> Dictionary:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var surface: Object = app.world_surface
	var gaps: Array[float] = []
	var hills: Array[float] = []
	var sides: int = 0
	var open_sides: int = 0
	var rooms: int = 0
	var worst: Array = []
	var bare_open: int = 0
	var hill_sides: int = 0
	var hill_open: int = 0
	var hill_gaps: Array[float] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		var view := MapRoomView.new()
		view.id = id
		view.indoor = MapPresentation.is_indoor(catalogue, app.overlay, id)
		view.sky = RoomSky.sky_of(catalogue, app.overlay, id)
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id, not view.indoor)
		var rises: float = 0.0
		for k: int in range(2, mini(relief.size(), 11)):
			rises = maxf(rises, relief[k])
		if relief.size() < 11 or relief[2] < 0.0 or rises <= 0.0:
			view.free()
			continue
		if not fade and relief.size() > TerrainFacts.LAND_AT:
			relief[TerrainFacts.LAND_AT] = 0.0
		var spans: Array = view.land_spans_of(catalogue, GroundEdges.ground_type(catalogue, id))
		view.free()
		var cell: Vector3i = layout.cell_of(id)
		var floor_height: float = layout.ground.room_floor(id)
		var counted: bool = false
		for side: int in range(4):
			if (spans[side] as Array).is_empty():
				continue
			var side_worst: float = -INF
			var bare_worst: float = -INF
			var any: bool = false
			for span: Vector2 in spans[side]:
				for step: int in range(17):
					var along: float = -8.0 + step
					if along < span.x - 0.001 or along > span.y + 0.001:
						continue
					# The point on the side, and the line in from it at that point.
					var on_side: Vector2 = [Vector2(-8.0, along), Vector2(along, -8.0), Vector2(8.0, along), Vector2(along, 8.0)][side]
					var inward: Vector2 = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)][side]
					# The first point in from the side past the line, which terrain.gdshader reads at the point itself.
					var local: Vector2 = on_side
					while (local - on_side).length() < TerrainFacts.edge_reach(Vector2(cell.x, -cell.y) * Grid.SIZE + local):
						local += inward * 0.05
					var ground: float = floor_height + GroundHeight.room_relief_at(relief, local)
					var land: float = land_height(surface, Vector2(cell.x + local.x / 16.0, cell.y - local.y / 16.0))
					gaps.append(ground - land)
					hills.append(GroundHeight.room_hills_at(relief, local))
					side_worst = maxf(side_worst, ground - land)
					bare_worst = maxf(bare_worst, ground - GroundHeight.room_hills_at(relief, local) - land)
					if catalogue.field(id, "terrain", "") in ["HILLS", "MOUNTAINS"]:
						hill_gaps.append(ground - land)
					any = true
			if not any:
				continue
			sides += 1
			counted = true
			if side_worst > 1.0:
				open_sides += 1
			if bare_worst > 1.0:
				bare_open += 1
			if catalogue.field(id, "terrain", "") in ["HILLS", "MOUNTAINS"]:
				hill_sides += 1
				hill_open += 1 if side_worst > 1.0 else 0
			worst.append([side_worst, id, side])
		rooms += 1 if counted else 0
	gaps.sort()
	hills.sort()
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var n: int = gaps.size()
	if n == 0:
		print("T3: nothing measured")
		return {}
	print("T3 %s the fade:" % ("with" if fade else "without"))
	print("T3: %d hill rooms, %d land-facing sides, %d samples" % [rooms, sides, n])
	print("T3: ground over land at the give-way line: median %.2f, p90 %.2f, max %.2f; sides open > 1: %d of %d" % [
		gaps[n / 2], gaps[int(n * 0.9)], gaps[n - 1], open_sides, sides])
	print("T3: hill height there: median %.2f, p90 %.2f, max %.2f; samples with ground under land by > 1: %d" % [
		hills[n / 2], hills[int(n * 0.9)], hills[n - 1], gaps.filter(func(g: float) -> bool: return g < -1.0).size()])
	hill_gaps.sort()
	print("T3: sides open > 1 with the hills left out: %d; of hill and mountain rooms' own sides: %d of %d open, median %.2f, p90 %.2f" % [
		bare_open, hill_open, hill_sides, hill_gaps[hill_gaps.size() / 2], hill_gaps[int(hill_gaps.size() * 0.9)]])
	print("T3: worst sides: %s" % str(worst.slice(0, 8)))
	return {"rooms": rooms, "sides": sides, "samples": n, "open": open_sides, "median": gaps[n / 2], "p90": gaps[int(n * 0.9)],
		"max": gaps[n - 1], "worst": worst.slice(0, 8), "hill_open": hill_open, "hill_sides": hill_sides}

## How much hill the rooms keep, with the fade for the open land round them (TerrainFacts.land_fade()) and without:
## the mean hill height over each hill room's floor, on a grid a unit apart.
func probe_hill_volume() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var faded: float = 0.0
	var whole: float = 0.0
	var rooms: int = 0
	var touched: int = 0
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or not catalogue.field(id, "terrain", "") in ["HILLS", "MOUNTAINS"]:
			continue
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id, true)
		if relief.size() <= TerrainFacts.LAND_AT:
			continue
		var bare: PackedFloat32Array = relief.duplicate()
		bare[TerrainFacts.LAND_AT] = 0.0
		var a: float = 0.0
		var b: float = 0.0
		for step: int in range(289):
			var local := Vector2(-8.0 + step % 17, -8.0 + step / 17)
			a += GroundHeight.room_hills_at(relief, local)
			b += GroundHeight.room_hills_at(bare, local)
		faded += a / 289.0
		whole += b / 289.0
		rooms += 1
		touched += 1 if a < b - 0.001 else 0
	print("Hills: %d hill and mountain rooms, %d with less hill for the land round them; mean hill height %.3f with the fade, %.3f without (%.0f%% kept)" % [
		rooms, touched, faded / maxi(rooms, 1), whole / maxi(rooms, 1), 100.0 * faded / maxf(whole, 0.0001)])

func probe_t9() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var pairs: int = 0
	var own_differ: int = 0
	var own_far: int = 0
	var corner_differ: int = 0
	var corner_far: int = 0
	var sized: int = 0
	# The corners at each end of a side, as corners() orders them: north-west 0, north-east 1, south-west 2, south-east 3.
	var ends: Array = [[0, 2], [0, 1], [1, 3], [2, 3]]
	var facing: Array = [[1, 3], [2, 3], [0, 2], [0, 1]]
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") != "UNDERWATER":
			continue
		if layout.dims_of(id) != Vector2.ONE or RectIndex.size_offset(layout, id) != Vector3.ZERO:
			sized += 1
		for side: int in [2, 3]:
			for other: String in layout.beside(id, side):
				if catalogue.field(other, "terrain", "") != "UNDERWATER":
					continue
				pairs += 1
				var a: Vector2 = WaterFlow.flow(catalogue, id)
				var b: Vector2 = WaterFlow.flow(catalogue, other)
				own_differ += 1 if a.distance_to(b) > 0.001 else 0
				own_far += 1 if a.distance_to(b) > 0.2 else 0
				var mine: Array[Vector2] = corner_flows(catalogue, id)
				var theirs: Array[Vector2] = corner_flows(catalogue, other)
				var worst: float = 0.0
				for k: int in range(2):
					worst = maxf(worst, mine[ends[side][k]].distance_to(theirs[facing[side][k]]))
				corner_differ += 1 if worst > 0.001 else 0
				if worst > 0.001:
					print("T9: corner flows differ between %s and %s by %.2f" % [id, other, worst])
				corner_far += 1 if worst > 0.2 else 0
	print("T9: %d shared sides under water; one flow a room: %d differ, %d by > 0.2; corner flows: %d differ, %d by > 0.2; %d rooms not of one whole cell" % [
		pairs, own_differ, own_far, corner_differ, corner_far, sized])

## The flows at a room's corners, as MapTerrain.set_corner_flows() gives them to the ground's shader.
static func corner_flows(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	return WaterFlow.corners(catalogue, id) if WaterFlow.field(catalogue).has(id) else MapTerrain.water_corners(catalogue, id)

func probe_weakrefs() -> void:
	var made: Array[Node3D] = []
	for k: int in range(700):
		var node := Node3D.new()
		app.window.shaped.rooms.append(weakref(node))
		made.append(node)
	for node: Node3D in made:
		node.free()
	var before: int = app.window.shaped.rooms.size()
	var start: int = Time.get_ticks_usec()
	for k: int in range(100):
		app.window.shaped.surface_at(Vector3(1e6, 0.0, 1e6), 0.0)
	var cost: float = (Time.get_ticks_usec() - start) / 100.0
	print("surface_at: %d entries before, %d after 100 calls; %.1f us a call" % [before, app.window.shaped.rooms.size(), cost])

# -- The ground audit (R.3 P0, docs/current/ground-and-ways.md, "How to verify") ---------------------------------------------------------------
# What tests/ground_audit_smoke.gd measures, room by room as the explorer's window builds them round a room (a "round"):
#   a  the foot of every vertical boundary piece (piece_class()) against the drawn ground at its foot, on both sides of
#      the side it stands on (the room's own floor mesh and the room's or the land's across);
#   b  every floor edge against the floor or the land across it, and what closes the step between them (audit_edges());
#   c  GroundHeight.in_room() (drawn_height()) against the floor mesh's own triangles, on floors cut by holes;
#   d  the land as the rooms read it (TerrainFacts.land_drawn(), land_between(), less LAND_UNDER) against the CPU copy of
#      the land's shader (LandHeight, the walker's, with the window's room mask), on the finest ring and coarser ones;
#   e  in a room drawn at a relief scale under 1, its Ground and every node of its ground in it at the land's scale;
#   g  inside an instance, nothing of another frame visible (instance_frames());
#   h  floor_of() against the drawn floor at the room's middle, and relief_height() (what plinths, ledges, abutments and
#      the Solver read) against ground_height() and the drawn floor at the side bands of an eased room.
# The drawn ground is always the floor mesh as built (its triangles, read back), never a function of it; the land is the
# CPU copy of the shader (no GPU readback in a headless run). f (figures) is figures_ground_probe.gd's audit_figures().

## The audit's tallies: per check and class, how many were measured, how many are faults, the worst, and size buckets.
class Audit extends RefCounted:
	const KEEP: int = 10
	## check -> class -> {"seen", "faults", "max", "worst": [[value, text]], "buckets": {label: n}}
	var data: Dictionary = {}
	## check -> lines said once (where a number comes from, what is left out).
	var notes: Dictionary = {}
	## room id -> lines: what the audit found in the rooms it watches (the FIX rooms).
	var watched: Dictionary = {}
	## room id -> check -> class -> worst value: everything measured in a watched room.
	var watched_values: Dictionary = {}
	var rounds: int = 0
	var rooms: int = 0
	## Milliseconds spent building and settling the rounds, and measuring them.
	var build_msec: int = 0
	var measure_msec: int = 0
	## The spaces whose footprint ground was measured (k).
	var footprints_done: Dictionary = {}
	## What the soil skirts cost (R.3 P3), summed over the rounds' windows as built: triangles of the skirts and of the
	## floors (TerrainSurface), the views drawn and those with a skirt.
	var skirt_triangles: int = 0
	var floor_triangles: int = 0
	var views_drawn: int = 0
	var views_skirted: int = 0

	func entry(check: String, cls: String) -> Dictionary:
		if not data.has(check):
			data[check] = {}
		var by: Dictionary = data[check]
		if not by.has(cls):
			by[cls] = {"seen": 0, "faults": 0, "max": -INF, "worst": [], "buckets": {}}
		return by[cls]

	func seen(check: String, cls: String, n: int = 1) -> void:
		var e: Dictionary = entry(check, cls)
		e["seen"] = int(e["seen"]) + n

	## A fault of `value` (its size; the larger the worse), described by `text`.
	func fault(check: String, cls: String, value: float, text: String) -> void:
		var e: Dictionary = entry(check, cls)
		e["faults"] = int(e["faults"]) + 1
		e["max"] = maxf(float(e["max"]), value)
		var label: String = bucket(value)
		var buckets: Dictionary = e["buckets"]
		buckets[label] = int(buckets.get(label, 0)) + 1
		var worst: Array = e["worst"]
		if worst.size() < KEEP or value > float(worst[worst.size() - 1][0]):
			worst.append([value, text])
			worst.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
			if worst.size() > KEEP:
				worst.resize(KEEP)

	func note(check: String, line: String) -> void:
		if not notes.has(check):
			notes[check] = PackedStringArray()
		var lines: PackedStringArray = notes[check]
		if not lines.has(line):
			lines.append(line)
			notes[check] = lines

	func watch(id: String, check: String, cls: String, value: float, line: String) -> void:
		if not watched.has(id):
			return
		var lines: PackedStringArray = watched[id]
		lines.append("%s %s: %s" % [check, cls, line])
		watched[id] = lines
		if not watched_values.has(id):
			watched_values[id] = {}
		var by: Dictionary = watched_values[id]
		if not by.has(check):
			by[check] = {}
		var values: Dictionary = by[check]
		values[cls] = maxf(float(values.get(cls, -INF)), value)

	func faults(check: String) -> int:
		var total: int = 0
		var by: Dictionary = data.get(check, {})
		for cls: String in by:
			total += int(by[cls]["faults"])
		return total

	static func bucket(value: float) -> String:
		var a: float = absf(value)
		if a < 0.1: return "<0.1"
		if a < 0.3: return "0.1-0.3"
		if a < 1.0: return "0.3-1"
		if a < 3.0: return "1-3"
		if a < 10.0: return "3-10"
		return ">10"

	## The tallies as markdown: one table per check, the classes with the most faults first.
	func markdown(titles: Dictionary) -> String:
		var out := PackedStringArray()
		var keys: Array = data.keys()
		keys.sort()
		for check: String in keys:
			var by: Dictionary = data[check]
			out.append("### %s. %s\n" % [check, titles.get(check, "")])
			out.append("| class | measured | faults | worst | 0.1-0.3 | 0.3-1 | 1-3 | 3-10 | >10 | worst cases |")
			out.append("|---|---:|---:|---:|---:|---:|---:|---:|---:|---|")
			var classes: Array = by.keys()
			classes.sort_custom(func(a: String, b: String) -> bool:
				var fa: int = int(by[a]["faults"])
				var fb: int = int(by[b]["faults"])
				return fa > fb or (fa == fb and a < b))
			for cls: String in classes:
				var e: Dictionary = by[cls]
				var b: Dictionary = e["buckets"]
				var cases := PackedStringArray()
				for w: Array in (e["worst"] as Array).slice(0, 5):
					cases.append(str(w[1]))
				out.append("| %s | %d | %d | %s | %d | %d | %d | %d | %d | %s |" % [cls, e["seen"], e["faults"],
					"" if int(e["faults"]) == 0 else "%.2f" % float(e["max"]), b.get("0.1-0.3", 0), b.get("0.3-1", 0),
					b.get("1-3", 0), b.get("3-10", 0), b.get(">10", 0), "; ".join(cases)])
			for line: String in notes.get(check, PackedStringArray()):
				out.append("\n- " + line)
			out.append("")
		return "\n".join(out)

## How far over the drawn ground a piece's foot, or a floor over what is across, may stand before it counts.
const AUDIT_TOLERANCE: float = 0.1
## The piece classes that close a step between two floors where they cover it (audit_edges()).
const CLOSERS: Array[String] = ["face", "face lip", "corner lip", "corner mass", "plinth", "abutment", "cave wall", "cave seam",
	"cave mouth", "frontage", "soil skirt"]
## The named nodes whose subtree holds nothing of the boundary (piece_class()).
const NOT_PIECES: Array[String] = ["Ascent", "Descent", "TownProps", "Tree", "TreeCrown", "TreeLeaves", "TreeGround", "Deck",
	"Marks", "Arrow", "Head", "RoomLamp", "CavePillars", "Props"]

## The class of a vertical boundary piece, and the side (0 west, 1 north, 2 east, 3 south of its view) whose wall group
## holds it (-1 for none); "" for anything else. By the names the builders give (MapRoomView, RoomSides, RoomBands,
## RoomPlinths, BridgeAbutment, RoomWays, GroundWayBuilder; SteepWays is gone since 2026-10-17, its names kept for old trees): the innermost named node decides, and an unnamed piece of a side's
## wall group is a cave wall where the side is a cave's, else a wall of the side's boundary style.
static func piece_class(view: MapRoomView, shape: Node, groups: Dictionary) -> Array:
	var side: int = -1
	var cls: String = ""
	var holder: Node = shape
	var node: Node = shape
	while node != null and node != view:
		if groups.has(node):
			side = int(groups[node])
		if cls.is_empty():
			cls = named_class(node)
			if cls == "-":
				return ["", -1, null]
			holder = node
		node = node.get_parent()
	if node == null:
		return ["", -1, null]
	if cls.is_empty() and side >= 0:
		holder = shape
		cls = "cave wall" if side < view.cave_sides.size() and not view.cave_sides[side].is_empty() \
			else "%s wall" % (view.boundary_styles[side] if side < view.boundary_styles.size() else "?")
	return [cls, side, holder]

## piece_class()'s reading of one node's name: a class, "" for a generic name (go on up), "-" for no piece.
static func named_class(node: Node) -> String:
	var name: String = str(node.name)
	if name.begins_with("@"):
		return ""
	var parent: Node = node.get_parent()
	if parent != null and str(parent.name) == "Props":
		var kind: String = str(node.get_meta("kind", name.rstrip("0123456789")))
		if "boulder" in kind or kind in ["hedge", "standing_stone", "cairn"]:
			return "prop " + kind
		return "-"
	if name == "Plinth": return "plinth"
	if name == SoilSkirt.NAME: return "soil skirt"
	if name == "FaceLip": return "face lip"
	if name == "Face": return "face"
	if name.begins_with("CornerLip"): return "corner lip"
	if name.begins_with("CornerMass"): return "corner mass"
	if name == "Abutments": return "abutment"
	if name.begins_with("SteepSteps"): return "scramble"
	if name.begins_with("SteepMark"): return "steep mark"
	if name.begins_with("PathClimb"): return "path climb"
	if name in ["DoorArch", "Lintel"]: return "door arch"
	if name == "DoorLeaf": return "door leaf"
	if name == "Mouth": return "cave mouth"
	if name == "Seam": return "cave seam"
	if name == "Frontage": return "frontage"
	if name.begins_with("Band") and node is MultiMeshInstance3D:
		return "band " + str(node.get_meta("band", "?"))
	if name.begins_with("TerrainSurface") or name.begins_with("Terrain_") or name.begins_with("ExitWarning") \
			or name.begins_with("Hatch_") or name.begins_with("Furniture") or name.begins_with("MouthLight") or name in NOT_PIECES:
		return "-"
	return ""

## The world boxes of a piece: a mesh's, or each placement of a batch (the "placements" meta its builder keeps; a
## MultiMesh cannot be read back headless).
static func piece_boxes(shape: GeometryInstance3D) -> Array[AABB]:
	var boxes: Array[AABB] = []
	# A piece that runs round the room (the soil skirt, SoilSkirt) keeps a box for each stretch of it: its whole box
	# would cover every point of every side.
	if shape is MeshInstance3D and (shape as MeshInstance3D).mesh is SkirtMesh:
		for box: AABB in ((shape as MeshInstance3D).mesh as SkirtMesh).boxes:
			boxes.append(shape.global_transform * box)
		return boxes
	if shape is MeshInstance3D:
		var mesh: Mesh = (shape as MeshInstance3D).mesh
		if mesh != null:
			boxes.append(shape.global_transform * mesh.get_aabb())
	elif shape is MultiMeshInstance3D:
		var multi: MultiMesh = (shape as MultiMeshInstance3D).multimesh
		if multi != null and multi.mesh != null:
			for placement: Transform3D in BatchPoses.of(shape):
				boxes.append((shape.global_transform * placement) * multi.mesh.get_aabb())
	return boxes

## Every vertical boundary piece of `view`, visible: [{"class", "side", "box", "name"}]. A named piece (a face, a
## plinth, a lip, a door's arch, a prop) is the box round all of its meshes, as a face is built of rows of rocks and its
## crest; a band's batch is each of its placements; an unnamed piece of a wall group each mesh.
static func boundary_pieces(view: MapRoomView) -> Array:
	var groups: Dictionary = {}
	for side: int in range(mini(4, view.wall_groups.size())):
		if view.wall_groups[side] != null:
			groups[view.wall_groups[side]] = side
		# What the side puts on the ground (faces, lips) stands in the room's Ground (MapRoomView.ground_side(), R.3 P2).
		for holder: Node3D in RoomGroundFrame.ground_holders(view, side):
			groups[holder] = side
	var out: Array = []
	var by_holder: Dictionary = {}
	for found: Node in view.find_children("*", "GeometryInstance3D", true, false):
		if not (found is MeshInstance3D or found is MultiMeshInstance3D):
			continue
		var shape := found as GeometryInstance3D
		if not shape.is_visible_in_tree():
			continue
		var info: Array = piece_class(view, shape, groups)
		if str(info[0]).is_empty():
			continue
		var boxes: Array[AABB] = piece_boxes(shape)
		if shape is MultiMeshInstance3D or info[2] == shape:
			for box: AABB in boxes:
				if box.size.y >= 0.05:
					out.append({"class": info[0], "side": info[1], "box": box, "name": str(shape.name)})
			continue
		for box: AABB in boxes:
			if not by_holder.has(info[2]):
				by_holder[info[2]] = {"class": info[0], "side": info[1], "box": box, "name": str((info[2] as Node).name)}
			else:
				var entry: Dictionary = by_holder[info[2]]
				entry["box"] = (entry["box"] as AABB).merge(box)
	for holder: Variant in by_holder:
		if (by_holder[holder]["box"] as AABB).size.y >= 0.05:
			out.append(by_holder[holder])
	return out

# -- The drawn ground of a round ------------------------------------------------------------------------------------------

## The drawn ground of every visible view of the window: its floor meshes (TerrainSurface*, direct children) as world
## triangles by unit square ("squares": view -> {Vector2i: PackedVector3Array}), the views with triangles in each square
## ("cover"), and each view's floor frame and rectangle ("floors": view -> [MeshInstance3D, Rect2 in its own XZ]).
static func ground_index(views: Array) -> Dictionary:
	var squares: Dictionary = {}
	var cover: Dictionary = {}
	var floors: Dictionary = {}
	for view: MapRoomView in views:
		if view == null or not view.is_visible_in_tree():
			continue
		for child: Node in RoomGroundFrame.ground_node(view).get_children():
			var shown := child as MeshInstance3D
			if shown == null or not str(shown.name).begins_with("TerrainSurface") or shown.mesh == null or not shown.is_visible_in_tree():
				continue
			var by: Dictionary = FiguresProbe.buckets(shown)
			if not squares.has(view):
				squares[view] = {}
			var own: Dictionary = squares[view]
			for key: Vector2i in by:
				var held: PackedVector3Array = own.get(key, PackedVector3Array())
				held.append_array(by[key])
				own[key] = held
				if not cover.has(key):
					cover[key] = []
				var there: Array = cover[key]
				if not there.has(view):
					there.append(view)
			if not floors.has(view):
				var box: AABB = shown.mesh.get_aabb()
				floors[view] = [shown, Rect2(box.position.x, box.position.z, box.size.x, box.size.z)]
	return {"squares": squares, "cover": cover, "floors": floors}

## The height of `view`'s drawn floor over the world point `p` (x, z): the highest of its triangles there; NAN where it
## has none (a hole, past its edge).
static func floor_height(index: Dictionary, view: MapRoomView, p: Vector2) -> float:
	var own: Dictionary = (index["squares"] as Dictionary).get(view, {})
	var tris: PackedVector3Array = own.get(Vector2i(floori(p.x), floori(p.y)), PackedVector3Array())
	var top: float = NAN
	for i: int in range(0, tris.size() - 2, 3):
		var h: float = FiguresProbe.height_in(tris[i], tris[i + 1], tris[i + 2], p)
		if not is_nan(h) and (is_nan(top) or h > top):
			top = h
	return top

## The floors of the other views drawn over `p` that may meet `view`'s: [[view, height]], leaving out a bridge's (whose
## sheet lies over or under a river room in the same cell), a world room on another storey, and anything more than
## `reach` off `near` (NAN: no limit).
static func other_floors(index: Dictionary, layout: MapLayout, view: MapRoomView, p: Vector2, near: float, reach: float = 60.0) -> Array:
	var out: Array = []
	for other: MapRoomView in (index["cover"] as Dictionary).get(Vector2i(floori(p.x), floori(p.y)), []):
		if other == view or other.bridge:
			continue
		if layout.frame_of(other.id) == MapLayout.WORLD and layout.frame_of(view.id) == MapLayout.WORLD \
				and layout.storey_of(other.id) != layout.storey_of(view.id):
			continue
		var h: float = floor_height(index, other, p)
		if is_nan(h) or (not is_nan(near) and absf(h - near) > reach):
			continue
		out.append([other, h])
	return out

## The land drawn at the world point `p` as the land's ring of `spacing` draws it: its vertices `spacing` apart on the
## world's lattice, each quad two triangles cut from its north-east corner to its south-west (a PlaneMesh's cut, as
## TerrainFacts.land_drawn() has it), from the CPU copy of the shader (LandHeight.at()).
static func land_mesh(land: LandHeight, p: Vector2, spacing: float = LandHeight.FINEST) -> float:
	var x: float = p.x / spacing
	var z: float = p.y / spacing
	var x0: float = floorf(x)
	var z0: float = floorf(z)
	var u: float = x - x0
	var v: float = z - z0
	var h00: float = land.at(Vector2(x0, z0) * spacing)
	var h11: float = land.at(Vector2(x0 + 1.0, z0 + 1.0) * spacing)
	var h10: float = land.at(Vector2(x0 + 1.0, z0) * spacing)
	var h01: float = land.at(Vector2(x0, z0 + 1.0) * spacing)
	if u + v <= 1.0:
		return h00 + u * (h10 - h00) + v * (h01 - h00)
	return h11 + (1.0 - u) * (h01 - h11) + (1.0 - v) * (h10 - h11)

## Whether the land is drawn round `view` (the world's frame on the ground storey, or a miniature drawn in it).
static func land_round(layout: MapLayout, view: MapRoomView) -> bool:
	return view.miniature or (layout.frame_of(view.id) == MapLayout.WORLD and layout.storey_of(view.id) == 0)

## The lowest drawn ground at the world point `p` for a piece of `view`: its own floor, the others' (other_floors()),
## and where no room's floor is drawn there the land; NAN where nothing is drawn.
static func lowest_at(index: Dictionary, layout: MapLayout, land: LandHeight, view: MapRoomView, p: Vector2, near: float) -> float:
	var low: float = floor_height(index, view, p)
	var others: Array = other_floors(index, layout, view, p, near)
	for pair: Array in others:
		low = float(pair[1]) if is_nan(low) else minf(low, float(pair[1]))
	if is_nan(low) and land != null and land_round(layout, view):
		low = land_mesh(land, p)
	return low

## The rooms raised off the ground by MapElevation for another reason than the lie of the land -- up a tree
## (RoomFacts.stands_aloft(), or a tree pair), a tower's top, a climb --, whose sides stand over the ground below by
## design: their classes are kept apart (" [up a tree]", " [raised: kind]"); "" for any other room.
static func room_tag(layout: MapLayout, view: MapRoomView) -> String:
	var kind: String = str(layout.elevation_record(view.id).get("kind", ""))
	if view.aloft or view.has_meta("aloft") or kind == "tree":
		return " [up a tree]"
	if layout.ground.raise_of(view.id) > MapElevation.SAME and not kind in ["terrain", "water"]:
		return " [raised: %s]" % ("climb" if kind.is_empty() else kind)
	return ""

## A short name for a room in the report.
static func room_text(catalogue: MapCatalogue, id: String) -> String:
	return "%s %s" % [id, str(catalogue.rooms.get(id, {}).get("name", "")).left(26)]

# -- The checks of one view -----------------------------------------------------------------------------------------------

## a: every boundary piece of `view` against the drawn ground at its foot (the cave smoke's measure, for every class):
## over its footprint (its box's middle and four points round it), and where the piece stands across a side of the floor
## also on both sides of that side's line (0.3 each way, at three points along the piece). At each point the drawn
## ground is the room's own floor where it covers the point, the floors of the rooms across (other_floors()), and the
## land where no floor does. A piece over its own floor is a fault of its class; one only over the ground across is a
## fault of "<class> (over the room/land across)", with ", a face there" where the side is a step with a face, a lip or a
## plinth (side_steps), on top of which a stone or a hedge is no surprise.
static func audit_pieces(audit: Audit, catalogue: MapCatalogue, index: Dictionary, land: LandHeight, view: MapRoomView, pieces: Array) -> void:
	var layout: MapLayout = catalogue.layout
	var floor: Array = (index["floors"] as Dictionary).get(view, [])
	var tag: String = room_tag(layout, view)
	for piece: Dictionary in pieces:
		# A soil skirt hangs from the floor's edge to under the ground across by its own reading (check b measures it).
		if str(piece["class"]) == "soil skirt":
			continue
		var box: AABB = piece["box"]
		var cls: String = str(piece["class"]) + tag
		var bottom: float = box.position.y
		var centre: Vector3 = box.get_center()
		var points: Array[Vector2] = []
		for k: Vector2 in [Vector2.ZERO, Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
			points.append(Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y))
		var side: int = int(piece["side"])
		if not floor.is_empty():
			var frame: Node3D = floor[0]
			var rect: Rect2 = floor[1]
			var local: Vector3 = frame.to_local(centre)
			var lines: Array[float] = [local.x - rect.position.x, local.z - rect.position.y, rect.end.x - local.x, rect.end.y - local.z]
			var nearest: int = side
			if nearest < 0:
				for k: int in range(4):
					if nearest < 0 or absf(lines[k]) < absf(lines[nearest]):
						nearest = k
			var outward: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][nearest]
			var line_world: Vector3 = frame.to_global(local + outward * lines[nearest])
			var across: Vector3 = (frame.global_transform.basis * outward).normalized()
			# Across the line: the box reaches over it.
			var low_end: float = (box.position - line_world).dot(across)
			var high_end: float = (box.end - line_world).dot(across)
			if minf(low_end, high_end) < 0.0 and maxf(low_end, high_end) > 0.0:
				var along := Vector3(absf(across.z), 0.0, absf(across.x))
				var extent: float = absf(box.size.dot(along)) * 0.35
				var at_centre: Vector3 = line_world + along * (centre - line_world).dot(along)
				for k: float in [0.0, -1.0, 1.0]:
					var at: Vector3 = at_centre + along * extent * k
					points.append(Vector2(at.x, at.z) - Vector2(across.x, across.z) * 0.3)
					points.append(Vector2(at.x, at.z) + Vector2(across.x, across.z) * 0.3)
			if side < 0 and absf(lines[nearest]) * frame.global_transform.basis.get_scale().x < 2.0:
				side = nearest
		var own_low: float = NAN
		var across_low: float = NAN
		var across_land: bool = false
		for p: Vector2 in points:
			var own: float = floor_height(index, view, p)
			if not is_nan(own):
				own_low = own if is_nan(own_low) else minf(own_low, own)
			var g: float = NAN
			for pair: Array in other_floors(index, layout, view, p, bottom):
				g = float(pair[1]) if is_nan(g) else minf(g, float(pair[1]))
			if is_nan(g) and is_nan(own) and land != null and land_round(layout, view):
				g = land_mesh(land, p)
				across_land = true
			if not is_nan(g):
				across_low = g if is_nan(across_low) else minf(across_low, g)
		if is_nan(own_low) and is_nan(across_low):
			audit.seen("a", cls + " (no ground under it)")
			continue
		audit.seen("a", cls)
		var over_own: float = bottom - own_low if not is_nan(own_low) else -INF
		var over_across: float = bottom - across_low if not is_nan(across_low) else -INF
		var text: String = "%s s%d" % [room_text(catalogue, view.id), side]
		if over_own > AUDIT_TOLERANCE:
			audit.fault("a", cls, over_own, "%s %+.2f" % [text, over_own])
			audit.watch(view.id, "a", cls, over_own, "%s foot %+.2f over its own floor" % [piece["name"], over_own])
			continue
		if is_nan(across_low):
			audit.watch(view.id, "a", cls, over_own, "%s foot %+.2f over its own floor" % [piece["name"], over_own])
			continue
		var step: Dictionary = view.side_steps[side] if side >= 0 and side < view.side_steps.size() else {}
		var faced: bool = bool(step.get("face", false)) or bool(step.get("plinth", false)) or bool(step.get("lip", false))
		var where: String = "%s (over the %s across%s)" % [cls, "land" if across_land else "room", ", a face there" if faced else ""]
		audit.seen("a", where)
		audit.watch(view.id, "a", where, over_across, "%s foot %+.2f over its own floor, %+.2f over the ground across" % [
			piece["name"], over_own, over_across])
		if over_across > AUDIT_TOLERANCE:
			audit.fault("a", where, over_across, "%s %+.2f" % [text, over_across])

## The kind of the pair a floor edge lies between (b); `other` null for the land.
static func pair_kind(catalogue: MapCatalogue, own: MapRoomView, other: MapRoomView) -> String:
	var layout: MapLayout = catalogue.layout
	var ids: Array = [own.id] if other == null else [own.id, other.id]
	for id: String in ids:
		if not LayoutLand.under_bridge(layout, id).is_empty() or not LayoutLand.river_under(layout, id).is_empty():
			return "bridge/bank"
	if own.bridge or (other != null and other.bridge):
		return "bridge/bank"
	if own.ground_facts.relief_scale < 1.0 or (other != null and other.ground_facts.relief_scale < 1.0):
		return "relief-scaled"
	if other == null:
		if own.miniature:
			return "miniature/land"
		return "town plate/land" if own.terrain in ["CITY", "INDOORS"] else "world/land"
	if own.miniature != other.miniature:
		return "miniature/world"
	if own.miniature:
		return "miniature/miniature"
	return "world/world"

## b: `view`'s floor edge against the floor or the land across, at nine points a side. Each step is the upper floor's
## (a gap counts where this floor stands over what is across), and is closed where it is within AUDIT_TOLERANCE, or where
## a closing piece (CLOSERS) of either room covers the point from the lower ground to the upper -- a soil skirt by the box
## of its stretch there, along a side giving way to the land at the give-way line (R.3 P3; the floor's copy laid LAND_DROP
## under it, 0.32, closed such a side up to that before) --; "short" where such a piece is there but does not reach (its
## size is what it leaves open), "open" where nothing is (its size the whole step). Along a side giving way to the land
## (MapRoomView.land_spans_of()) the floor's edge is the give-way line (T3's point), not the side; along a cliff's top the
## cut line. A side counts once, by its worst point, ", at a corner" where that is one of the two end points.
## How far either side of a side's line its floor and the ground across are read (audit_edges()).
const EDGE_READ: float = 0.01

static func audit_edges(audit: Audit, catalogue: MapCatalogue, index: Dictionary, land: LandHeight, view: MapRoomView,
		pieces_of: Callable) -> void:
	var layout: MapLayout = catalogue.layout
	var floor: Array = (index["floors"] as Dictionary).get(view, [])
	if floor.is_empty():
		return
	var frame: Node3D = floor[0]
	var rect: Rect2 = floor[1]
	var spans: Array = [[], [], [], []]
	if layout.frame_of(view.id) == MapLayout.WORLD and RoomFacts.unit_room(layout, view.id):
		spans = view.ground_facts.land_spans if view.ground_facts.has_land_spans() else view.land_spans_of(catalogue, GroundEdges.ground_type(catalogue, view.id))
	var land_any: bool = false
	for stretches: Array in spans:
		land_any = land_any or not stretches.is_empty()
	var cell: Vector3i = layout.cell_of(view.id)
	var map_origin := Vector2(cell.x, -cell.y) * Grid.SIZE
	var outwards: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var mine: Array = pieces_of.call(view)
	# A cliff's upper room has its floor cut back along the cliff's line (terrain.gdshader's cut, TerrainFacts.cut_reach()):
	# its edge there is that line, and the cliff's crest is broken (tests/road_up_mountain_cliff_smoke.gd's RIM_SHORT).
	var cliff: Array = RoomFaces.cliff_facts(view, catalogue) if not view.miniature else [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]
	# What SoilSkirt.cut_by() reads of the floor (the land's stretches, the cliff's cut, the roads on it).
	var none_closed: Array[bool] = [false, false, false, false]
	var edge_ctx: Dictionary = {"map": map_origin, "spans": spans, "land_any": land_any, "cliff": cliff,
		"roads": view.ground_facts.road_lines, "closed": none_closed}
	for side: int in range(4):
		var outward: Vector3 = outwards[side]
		var cut: bool = float((cliff[0] as Vector4)[side]) > 0.0
		var lo: float = (rect.position.x if side % 2 == 1 else rect.position.y) + 0.5
		var hi: float = (rect.end.x if side % 2 == 1 else rect.end.y) - 0.5
		var line: float = [rect.position.x, rect.position.y, rect.end.x, rect.end.y][side]
		var worst: float = -INF
		var worst_text: String = ""
		var worst_kind: String = ""
		var worst_state: String = ""
		var beside: Array = layout.beside(view.id, side)
		for k: int in range(9):
			var along: float = lerpf(lo, hi, k / 8.0)
			var on_line: Vector3 = Vector3(line, 0.0, along) if side % 2 == 0 else Vector3(along, 0.0, line)
			var given: bool = false
			# A hundredth either side of the line (R.3 P3): five hundredths either side read a step of a quarter between two
			# floors that meet on the line where the ground runs on at 5 in 1 (a river's bluff, 6986 over 6987).
			var inner: Vector3 = on_line - outward * EDGE_READ
			var outer: Vector3 = on_line + outward * EDGE_READ
			if land_any:
				# Where the floor is drawn (R.3 P3): the shader gives it way to the land along the stretches and ROUND their
				# ends and the room's corners (terrain.gdshader's to_land, SoilSkirt.cut_by()); the mesh under the part
				# given way is not drawn. Its edge is found as the skirt finds it, in from the line square to the sides that
				# cut it there; "given" where the land cut it, the land across.
				var found: Dictionary = SoilSkirt.edge_sample(edge_ctx, Vector2(on_line.x, on_line.z), [side] as Array[int])
				if int(found["cut"]) == SoilSkirt.BY_LAND:
					if bool(found["skip"]):
						continue
					given = true
					var q: Vector2 = found["q"]
					var inward: Vector2 = (q - Vector2(on_line.x, on_line.z)).normalized()
					outer = Vector3(q.x, 0.0, q.y)
					inner = outer + Vector3(inward.x, 0.0, inward.y) * 0.05
			if not given and cut:
				for span: Vector2 in (cliff[1] as Array)[side]:
					if along >= span.x - 0.001 and along <= span.y + 0.001:
						var inside: float = minf(along - span.x, span.y - along)
						inner = on_line - outward * (TerrainFacts.cut_reach(map_origin + Vector2(on_line.x, on_line.z), inside) + 0.05)
			var p_in: Vector3 = frame.to_global(inner)
			var p_out: Vector3 = frame.to_global(outer)
			var own_h: float = floor_height(index, view, Vector2(p_in.x, p_in.z))
			if is_nan(own_h):
				continue
			var across_view: MapRoomView = null
			var across_h: float = NAN
			if not given:
				for pair: Array in other_floors(index, layout, view, Vector2(p_out.x, p_out.z), own_h):
					var candidate: MapRoomView = pair[0]
					var better: bool = across_view == null
					if not better and beside.has(candidate.id) != beside.has(across_view.id):
						better = beside.has(candidate.id)
					elif not better:
						better = absf(float(pair[1]) - own_h) < absf(across_h - own_h)
					if better:
						across_view = candidate
						across_h = pair[1]
			if across_view == null:
				if land != null and (given or land_round(layout, view)):
					across_h = land_mesh(land, Vector2(p_out.x, p_out.z))
				if is_nan(across_h):
					audit.seen("b", "points with nothing drawn across")
					continue
			var kind: String = pair_kind(catalogue, view, across_view)
			var gap: float = own_h - across_h
			audit.seen("b", "points " + kind)
			if gap <= AUDIT_TOLERANCE:
				continue
			var state: String = "open"
			var size: float = gap
			# Where the floor's edge is: the give-way line along the land's stretches, the side's line elsewhere.
			var line_world: Vector3 = frame.to_global(outer if given else on_line)
			var pieces: Array = mine.duplicate()
			if across_view != null:
				pieces.append_array(pieces_of.call(across_view))
			for piece: Dictionary in pieces:
				if not CLOSERS.has(str(piece["class"])):
					continue
				var piece_box: AABB = piece["box"]
				var grown: AABB = piece_box.grow(0.35)
				if line_world.x < grown.position.x or line_world.x > grown.end.x or line_world.z < grown.position.z or line_world.z > grown.end.z:
					continue
				if piece_box.position.y <= across_h + AUDIT_TOLERANCE and piece_box.end.y >= own_h - (0.5 if cut else AUDIT_TOLERANCE):
					state = "closed by " + str(piece["class"])
					break
				# Short: what it leaves open, under its foot or over its top, the least of the pieces there.
				var left: float = maxf(own_h - piece_box.end.y, piece_box.position.y - across_h)
				if not state.begins_with("short") or left < size:
					size = left
				state = "short " + str(piece["class"])
			audit.seen("b", "steps > 0.1 " + state)
			if (state.begins_with("open") or state.begins_with("short")) and size > worst:
				worst = size
				worst_kind = kind + (", at a corner" if k == 0 or k == 8 else "")
				worst_state = state
				worst_text = "%s s%d %.2f over %s (%s%s)" % [room_text(catalogue, view.id), side, gap,
					"the land" if across_view == null else across_view.id, state, ", %.2f left open" % size if state.begins_with("short") else ""]
		audit.seen("b", "sides")
		if worst > AUDIT_TOLERANCE:
			var cls: String = "%s, %s%s" % [worst_kind, "short" if worst_state.begins_with("short") else "open", room_tag(layout, view)]
			audit.fault("b", cls, worst, worst_text)
			audit.watch(view.id, "b", cls, worst, "side %d: %s" % [side, worst_text])
		else:
			audit.watch(view.id, "b", "closed or met", 0.0, "side %d" % side)

## c: ground_height() (GroundHeight.room_drawn_at()) against the floor mesh, on a grid half a unit apart over the floor: on
## every floor cut by holes (stairs, inner floors), and on every fourth shaped floor without as the control.
static func audit_holes(audit: Audit, catalogue: MapCatalogue, index: Dictionary, view: MapRoomView, control: bool) -> void:
	if not view.ground_facts.has_relief():
		return
	var floor: Array = (index["floors"] as Dictionary).get(view, [])
	if floor.is_empty():
		return
	var holes: bool = not MapTerrain.inner_floors(catalogue, view.id).is_empty() or "down" in view.vertical_exits
	if not holes and not control:
		return
	var cls: String = "cut by holes" if holes else "no holes (control)"
	var frame: Node3D = floor[0]
	var worst: float = 0.0
	var worst_at := Vector2.ZERO
	var points: int = 0
	var off: int = 0
	for i: int in range(32):
		for j: int in range(32):
			var local := Vector3(-7.75 + 0.5 * i, 0.0, -7.75 + 0.5 * j)
			var p: Vector3 = frame.to_global(local)
			var mesh: float = floor_height(index, view, Vector2(p.x, p.z))
			if is_nan(mesh):
				continue
			var at: Vector3 = view.to_local(p)
			var query: float = view.to_global(Vector3(at.x, GroundHeight.in_room(view, at), at.z)).y
			points += 1
			var diff: float = query - mesh
			if absf(diff) > 0.05:
				off += 1
			if absf(diff) > absf(worst):
				worst = diff
				worst_at = Vector2(local.x, local.z)
	if points == 0:
		return
	audit.seen("c", cls)
	audit.watch(view.id, "c", cls, absf(worst), "worst %+.3f at %s" % [worst, worst_at])
	if absf(worst) > 0.05:
		audit.fault("c", cls, absf(worst), "%s %+.2f at %s (%d of %d points off > 0.05)" % [room_text(catalogue, view.id), worst,
			worst_at, off, points])

## d: the land along `view`'s sides that face the land (no floor drawn across), as the rooms read it against the CPU
## copy of the shader: TerrainFacts.land_drawn() (the finest ring's triangles of land_between()) and land_between(), less
## LAND_UNDER, against land_mesh() at the finest ring and at coarser rings, LandHeight.drawn_at() (bilinear, what the
## walker reads), and the land's own detail there (what the shader adds where the room mask does not calm it).
static func audit_land(audit: Audit, catalogue: MapCatalogue, index: Dictionary, land: LandHeight, view: MapRoomView) -> void:
	var layout: MapLayout = catalogue.layout
	if land == null or layout.frame_of(view.id) != MapLayout.WORLD or layout.storey_of(view.id) != 0:
		return
	var floor: Array = (index["floors"] as Dictionary).get(view, [])
	if floor.is_empty():
		return
	var frame: Node3D = floor[0]
	var rect: Rect2 = floor[1]
	for side: int in range(4):
		var outward: Vector3 = (frame.global_transform.basis * [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]).normalized()
		for k: int in range(5):
			var t: float = lerpf(0.1, 0.9, k / 4.0)
			var local: Vector3 = [Vector3(rect.position.x, 0.0, lerpf(rect.position.y, rect.end.y, t)),
				Vector3(lerpf(rect.position.x, rect.end.x, t), 0.0, rect.position.y),
				Vector3(rect.end.x, 0.0, lerpf(rect.position.y, rect.end.y, t)),
				Vector3(lerpf(rect.position.x, rect.end.x, t), 0.0, rect.end.y)][side]
			var p3: Vector3 = frame.to_global(local)
			var probe: Vector3 = p3 + outward * 0.05
			if not other_floors(index, layout, view, Vector2(probe.x, probe.z), NAN).is_empty():
				continue
			var p := Vector2(p3.x, p3.z)
			var cells := Vector2(p.x / Grid.SIZE + land.origin.x, -p.y / Grid.SIZE + land.origin.y)
			var rooms_drawn: float = TerrainFacts.land_drawn(layout, cells) - TerrainFacts.LAND_UNDER
			var rooms_between: float = TerrainFacts.land_between(layout, cells) - TerrainFacts.LAND_UNDER
			var finest: float = land_mesh(land, p, LandHeight.FINEST)
			var pairs: Array = [["land_drawn vs the finest ring (4)", rooms_drawn - finest],
				["land_between vs the finest ring (4)", rooms_between - finest],
				["land_drawn vs LandHeight.drawn_at (bilinear)", rooms_drawn - land.drawn_at(p)],
				["the shader's own detail at the edge", land.land_height(p) - land.surface_height(land.uv_of(p))]]
			for spacing: float in [8.0, 16.0, 32.0, 64.0]:
				pairs.append(["land_drawn vs a ring %d apart" % int(spacing), rooms_drawn - land_mesh(land, p, spacing)])
			for pair: Array in pairs:
				var diff: float = pair[1]
				audit.seen("d", pair[0])
				if absf(diff) > AUDIT_TOLERANCE:
					audit.fault("d", pair[0], absf(diff), "%s s%d %+.2f" % [room_text(catalogue, view.id), side, diff])

## The ground's nodes of a room (e): what stands in its Ground at the land's scale (MapRoomView.ground, R.3 P2) -- the
## floor, the faces and lips, the plinths, the ways up and down and the walk's route, abutments, a tree's ground, the
## climbs, the steep marks, the corners.
static func ground_holder(name: String) -> bool:
	return name.begins_with("TerrainSurface") or name in ["Plinth", "Face", "FaceLip", "Way", "Abutments", "TreeGround",
		"Ascent", "Descent"] or name.begins_with("PathClimb") or name.begins_with("SteepMark") \
		or name.begins_with("CornerLip") or name.begins_with("CornerMass")

## e: in a room drawn at a relief scale under 1, the room's Ground at the land's scale (world scale 1 east, north and up:
## the window itself is unscaled), and every holder of its ground in it, drawn at the land's scale up (world scale 1)
## and east and north (no scale but its own shape's over Ground's: the chain from Ground to it carries no room's scale).
## A holder outside Ground is a fault of its own class ("..., outside Ground"), by the room's scale.
static func audit_scale(audit: Audit, catalogue: MapCatalogue, view: MapRoomView) -> void:
	var relief: float = view.ground_facts.relief_scale
	if relief >= 1.0:
		return
	audit.seen("e", "(relief-scaled rooms)")
	var ground: Node3D = view.ground
	var whole: Vector3 = ground.global_transform.basis.get_scale() if ground != null else Vector3.ZERO
	for pair: Array in [["Ground, up", absf(whole.y - 1.0)], ["Ground, east and north", maxf(absf(whole.x - 1.0), absf(whole.z - 1.0))]]:
		audit.seen("e", pair[0])
		audit.watch(view.id, "e", pair[0], pair[1], "world scale (%.2f, %.2f, %.2f)" % [whole.x, whole.y, whole.z])
		if float(pair[1]) > 0.01:
			audit.fault("e", pair[0], pair[1], "%s at %.2f: Ground (%.2f, %.2f, %.2f)" % [room_text(catalogue, view.id), relief, whole.x, whole.y, whole.z])
	for found: Node in view.find_children("*", "Node3D", true, false):
		var name: String = str(found.name)
		if not ground_holder(name) or not (found as Node3D).is_visible_in_tree():
			continue
		var cls: String = name.rstrip("0123456789")
		for word: String in ["North", "South", "East", "West", "ns", "s", "n"]:
			if cls.begins_with("PathClimb") or cls.begins_with("CornerLip"):
				cls = cls.trim_suffix(word)
		var scale: Vector3 = (found as Node3D).global_transform.basis.get_scale()
		var under: bool = ground != null and ground.is_ancestor_of(found)
		# Its own shape's scale: the chain from Ground down to it (a piece of a side shorter than the side, a way's turn).
		var own := Vector3.ONE
		if under:
			own = (ground.global_transform.affine_inverse() * (found as Node3D).global_transform).basis.get_scale()
		var text: String = "%s at %.2f: %s (%.2f, %.2f, %.2f)" % [room_text(catalogue, view.id), relief, view.get_path_to(found),
			scale.x, scale.y, scale.z]
		if not under:
			audit.seen("e", cls + ", outside Ground")
			audit.fault("e", cls + ", outside Ground", 1.0 - relief, text)
		var across: float = maxf(absf(scale.x / maxf(own.x, 0.0001) - 1.0), absf(scale.z / maxf(own.z, 0.0001) - 1.0)) if under \
			else maxf(absf(scale.x - 1.0), absf(scale.z - 1.0))
		for pair: Array in [[cls + ", up", absf(scale.y - 1.0)], [cls + ", east and north", across]]:
			audit.seen("e", pair[0])
			audit.watch(view.id, "e", pair[0], pair[1], "world scale (%.2f, %.2f, %.2f)" % [scale.x, scale.y, scale.z])
			if float(pair[1]) > 0.01:
				audit.fault("e", pair[0], pair[1], text)

## h: the sources of a ground's height that should agree. The drawn floor at the room's middle against the view's height
## plus ground_height() there, and in the world's frame against floor_of(); and in an eased room (land_edge)
## relief_height() -- what the plinths' ground_beyond(), the ledges (RoomWays), the abutments, a space's stand
## (LocalSpaceRoot) and the Solver's ground_at() read until R.3 P1 -- against ground_height() and against the drawn
## floor, at bands 0.25 and 2 in from each side; and what those builders read since (GroundHeight.room_drawn_at(), the
## Solver's ground_at() left on relief_height()) against the drawn floor. floor_of() is the floor's height off its storey
## (GroundHeight.room_floor()): the room stands at its storey's height over the window's origin's storey plus that
## (RectIndex.room_transform()), so the storey is added before the two are compared. Without it, every world room drawn
## on another storey than the window's origin's measured exactly a LEVEL_HEIGHT off (77 on 2026-10-03, 80 on 2026-10-05:
## 37 on storey 1, trees, flets, Above a Mine Entrance; 43 on storey -1, ravines, lake bottoms, culverts): the audit's
## fault, not the map's.
static func audit_sources(audit: Audit, catalogue: MapCatalogue, index: Dictionary, view: MapRoomView, origin: Vector3i = Vector3i.ZERO) -> void:
	var layout: MapLayout = catalogue.layout
	var floor: Array = (index["floors"] as Dictionary).get(view, [])
	if floor.is_empty():
		return
	var frame: Node3D = floor[0]
	var middle: Vector3 = frame.to_global(Vector3.ZERO)
	var drawn: float = floor_height(index, view, Vector2(middle.x, middle.z))
	# A bridge's floor mesh is the water laid under its deck (MapTerrain.build()), not where it is walked.
	if view.bridge:
		audit.seen("h", "(bridges left out of the middle's checks)")
	elif not is_nan(drawn):
		var relief: float = GroundHeight.in_room(view, view.to_local(middle))
		var drawn_off: float = drawn - view.global_position.y - relief
		var what: String = "drawn floor at the middle vs view height + ground_height"
		audit.seen("h", what)
		if absf(drawn_off) > AUDIT_TOLERANCE:
			audit.fault("h", what, absf(drawn_off), "%s %+.2f" % [room_text(catalogue, view.id), drawn_off])
		if layout.frame_of(view.id) == MapLayout.WORLD:
			var storey: float = (layout.storey_of(view.id) - origin.z) * Grid.LEVEL_HEIGHT
			var floor_off: float = drawn - storey - layout.ground.room_floor(view.id)
			what = "drawn floor at the middle vs the storey + floor_of (> 0.25)"
			audit.seen("h", what)
			if layout.storey_of(view.id) != origin.z:
				audit.seen("h", "(of them on another storey than the window's origin)")
			audit.watch(view.id, "h", "floor_of", absf(floor_off), "drawn %.2f storey %.2f floor_of %.2f" % [drawn, storey, layout.ground.room_floor(view.id)])
			if absf(floor_off) > 0.25:
				audit.fault("h", what, absf(floor_off), "%s %+.2f (relief there %.2f)" % [room_text(catalogue, view.id), floor_off, relief])
	if not view.ground_facts.has_land_edge() or not view.ground_facts.has_relief():
		return
	var relief_field: PackedFloat32Array = view.ground_facts.relief
	var edge: PackedFloat32Array = view.ground_facts.land_edge
	var worst_rg: float = 0.0
	var worst_rm: float = 0.0
	var worst_bm: float = 0.0
	var at_rg := Vector2.ZERO
	var at_rm := Vector2.ZERO
	var at_bm := Vector2.ZERO
	for side: int in range(4):
		for d: float in [0.25, 2.0]:
			for k: int in range(5):
				var along: float = lerpf(-6.0, 6.0, k / 4.0)
				var local: Vector2 = [Vector2(-8.0 + d, along), Vector2(along, -8.0 + d), Vector2(8.0 - d, along), Vector2(along, 8.0 - d)][side]
				var r: float = GroundHeight.room_relief_at(relief_field, local)
				var g: float = GroundHeight.room_ground_at(relief_field, edge, local)
				if absf(r - g) > absf(worst_rg):
					worst_rg = r - g
					at_rg = local
				var p: Vector3 = frame.to_global(Vector3(local.x, 0.0, local.y))
				var mesh: float = floor_height(index, view, Vector2(p.x, p.z))
				if not is_nan(mesh):
					var builders: float = frame.to_global(Vector3(local.x, r, local.y)).y
					if absf(builders - mesh) > absf(worst_rm):
						worst_rm = builders - mesh
						at_rm = local
					# R.3 P1: what the builders read now (GroundHeight.room_drawn_at(), the plinths, ledges, abutments and a
					# space's side door) against the drawn floor.
					var now: float = frame.to_global(Vector3(local.x, GroundHeight.room_drawn_at(relief_field, edge, local), local.y)).y
					if absf(now - mesh) > absf(worst_bm):
						worst_bm = now - mesh
						at_bm = local
	for pair: Array in [["eased rooms: relief_height vs ground_height", worst_rg, at_rg], ["eased rooms: relief_height vs the drawn floor", worst_rm, at_rm],
			["eased rooms: the builders' ground (drawn_height) vs the drawn floor", worst_bm, at_bm]]:
		audit.seen("h", pair[0])
		if absf(float(pair[1])) > AUDIT_TOLERANCE:
			audit.fault("h", pair[0], absf(float(pair[1])), "%s %+.2f at %s" % [room_text(catalogue, view.id), pair[1], pair[2]])

# -- Rounds ---------------------------------------------------------------------------------------------------------------

## The world's rooms in the order the rounds walk them: bands of `band` rows from the north, each band the other way from
## the last (a serpentine, so the window keeps much of what it built); rooms that can be stood in only.
static func round_order(catalogue: MapCatalogue, band: int = 5) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var ids: Array[String] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or not catalogue.drawn(id) or not catalogue.mapped(id) \
				or MapPresentation.is_deathtrap(catalogue, id):
			continue
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ca: Vector3i = layout.cell_of(a)
		var cb: Vector3i = layout.cell_of(b)
		var ra: int = floori(ca.y / float(band))
		var rb: int = floori(cb.y / float(band))
		if ra != rb:
			return ra > rb
		if ca.x != cb.x:
			return ca.x < cb.x if posmod(ra, 2) == 0 else ca.x > cb.x
		if ca.z != cb.z:
			return ca.z < cb.z
		return int(a) < int(b))
	return ids

## One round: the body put in `centre` and the window settled round it, then every view not measured yet whose sides'
## rooms are all built and which lies within `radius` - 1 cells of the centre measured by the checks named in `checks`
## (letters a, b, c, d, e, h). Returns the rooms measured.
static func audit_round(tree: SceneTree, app: Node3D, audit: Audit, centre: String, radius: int, measured: Dictionary, checks: String) -> int:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var built_from: int = Time.get_ticks_msec()
	if not app.navigator.request_room(centre, true):
		measured[centre] = true
		return 0
	await FiguresProbe.settle(tree, app)
	audit.rounds += 1
	var measure_from: int = Time.get_ticks_msec()
	audit.build_msec += measure_from - built_from
	var window: MapWindow = app.window
	var all: Array = []
	for view: MapRoomView in window.views.values():
		if view != null and view.is_visible_in_tree():
			all.append(view)
	var index: Dictionary = ground_index(all)
	var land: LandHeight = app.walker.land_height()
	if land == null:
		audit.note("d", "round %s: no land drawn (LandHeight null); its land checks left out" % centre)
	if "k" in checks:
		footprint_grounds(audit, catalogue, window, land, audit.footprints_done)
	if checks == "k":
		audit.rounds -= 1
		audit.measure_msec += Time.get_ticks_msec() - measure_from
		return 0
	count_triangles(audit, all)
	var centre_view: MapRoomView = window.view_of(centre)
	var middle: Vector3 = centre_view.global_position if centre_view != null else Vector3.ZERO
	var reach: float = (radius - 1) * Grid.SIZE + 1.0
	var cache: Dictionary = {}
	var pieces_of := func(view: MapRoomView) -> Array:
		if not cache.has(view):
			cache[view] = boundary_pieces(view)
		return cache[view]
	var count: int = 0
	for view: MapRoomView in all:
		if measured.has(view.id):
			continue
		if maxf(absf(view.global_position.x - middle.x), absf(view.global_position.z - middle.z)) > reach:
			continue
		var whole: bool = true
		for side: int in range(4):
			for other: String in layout.beside(view.id, side):
				var there: MapRoomView = window.view_of(other)
				whole = whole and there != null and there.is_visible_in_tree()
		if not whole:
			continue
		measured[view.id] = true
		count += 1
		if "a" in checks:
			audit_pieces(audit, catalogue, index, land, view, pieces_of.call(view))
		if "b" in checks:
			audit_edges(audit, catalogue, index, land, view, pieces_of)
		if "c" in checks:
			audit_holes(audit, catalogue, index, view, (audit.rooms + count) % 4 == 0)
		if "d" in checks:
			audit_land(audit, catalogue, index, land, view)
		if "e" in checks:
			audit_scale(audit, catalogue, view)
		if "h" in checks:
			audit_sources(audit, catalogue, index, view, window.origin)
	audit.rooms += count
	audit.measure_msec += Time.get_ticks_msec() - measure_from
	return count

## Adds what the window's drawn views cost in floor and skirt triangles to the audit's sums (R.3 P3).
static func count_triangles(audit: Audit, views: Array) -> void:
	for view: MapRoomView in views:
		audit.views_drawn += 1
		for child: Node in RoomGroundFrame.ground_node(view).get_children():
			var shown := child as MeshInstance3D
			if shown == null or shown.mesh == null or shown.mesh.get_surface_count() == 0:
				continue
			var name: String = str(shown.name)
			if not (name.begins_with("TerrainSurface") or name == SoilSkirt.NAME):
				continue
			var tris: int = 0
			for surface: int in range(shown.mesh.get_surface_count()):
				var arrays: Array = shown.mesh.surface_get_arrays(surface)
				var indices: Variant = arrays[Mesh.ARRAY_INDEX]
				tris += ((indices as PackedInt32Array).size() if indices != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			if name == SoilSkirt.NAME:
				audit.skirt_triangles += tris
				audit.views_skirted += 1
			else:
				audit.floor_triangles += tris

## g: inside each instance asked (a space drawn as a portal or hidden: its own frame), the body put in its first room:
## every room view and space root of another frame (neither the instance's nor one nested in it, nor one it is nested in)
## visible in the tree, and whether the land and the distant map are. `limit` instances at most, spread over the map's
## (0 for all).
static func instance_frames(tree: SceneTree, app: Node3D, audit: Audit, limit: int) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var spaces: Array[StringName] = []
	for space: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(space)
		if str(record.get("display", "")) in ["portal", "hidden"]:
			spaces.append(space)
	spaces.sort()
	var step: int = maxi(1, spaces.size() / limit) if limit > 0 else 1
	audit.note("g", "%d instances (portal or hidden spaces) on the map; every %d-th asked, %s at most" % [spaces.size(), step,
		"all" if limit <= 0 else str(limit)])
	var asked: int = 0
	var whats: Array[String] = ["room view of the world", "room view of another space", "space root of another frame",
		"the land (WorldTerrain)", "the distant map (MapHorizon) of another frame"]
	for k: int in range(0, spaces.size(), step):
		if limit > 0 and asked >= limit:
			break
		var space: StringName = spaces[k]
		var members: Array[String] = SpaceNesting.members_of(layout, space)
		members.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
		var room: String = ""
		for id: String in members:
			if catalogue.drawn(id) and catalogue.mapped(id) and not MapPresentation.is_deathtrap(catalogue, id) and layout.frame_of(id) == space:
				room = id
				break
		if room.is_empty() or not app.navigator.request_room(room, true):
			continue
		await FiguresProbe.settle(tree, app)
		asked += 1
		var active: StringName = app.window.active_frame
		audit.seen("g", "(instances entered)")
		if active != space:
			audit.seen("g", "the window's frame is the instance's")
			audit.fault("g", "the window's frame is the instance's", 1.0, "%s: in %s, frame '%s'" % [room_text(catalogue, room), space, active])
			continue
		var shown: Dictionary = foreign_frames(app, layout, active, whats)
		# A neighbour's view or root is hidden a few frames after the window changes frame, not within `settle`: wait for it (10 s at most) before it counts as drawn.
		var waited: float = 0.0
		while waited < 10.0 and (shown.has(whats[0]) or shown.has(whats[1]) or shown.has(whats[2])):
			await tree.create_timer(0.1).timeout
			waited += 0.1
			shown = foreign_frames(app, layout, active, whats)
		if waited > 0.0:
			print("class g: " + "%s: another frame's views were still drawn %.1f s after the settle%s" % [room_text(catalogue, room), waited, "" if not shown.has(whats[2]) else ", and are still"])
		if app.world_terrain != null and app.world_terrain.is_visible_in_tree():
			shown[whats[3]] = ["visible"]
		# The distant map draws the level of the frame the body is in (MapHorizon.build_level()): another frame's is the fault.
		var horizon: MapHorizon = app.window.horizon
		if horizon != null and horizon.is_visible_in_tree() and horizon.frame != active:
			shown[whats[4]] = ["visible, of '%s'" % horizon.frame]
		for what: String in whats:
			audit.seen("g", what)
		for what: String in shown:
			var ids: Array = shown[what]
			audit.fault("g", what, float(ids.size()), "%s (%s): %d, %s" % [room_text(catalogue, room), space, ids.size(), str(ids.slice(0, 4))])

## The room views and space roots of another frame than `active` that are visible in the tree, by `whats` (class g).
static func foreign_frames(app: Node3D, layout: MapLayout, active: StringName, whats: Array[String]) -> Dictionary:
	var shown: Dictionary = {}
	for found: Node in app.find_children("*", "Node3D", true, false):
		var node := found as Node3D
		if not node.is_visible_in_tree():
			continue
		if node is MapRoomView:
			var frame: StringName = layout.frame_of((node as MapRoomView).id)
			if frame != active and not SpaceNesting.within(layout, frame, active):
				var what: String = whats[0] if frame == MapLayout.WORLD else whats[1]
				shown[what] = (shown.get(what, []) as Array) + [(node as MapRoomView).id]
		elif node is LocalSpaceRoot:
			var own: StringName = (node as LocalSpaceRoot).space
			if own != &"" and own != active and not SpaceNesting.within(layout, own, active) and not SpaceNesting.within(layout, active, own):
				shown[whats[2]] = (shown.get(whats[2], []) as Array) + [str(own)]
	return shown

# -- FIX.36's classes (the coordinator, 2026-10-03; TODO FIX.36, commit e913c65d) ----------------------------------------

## i: FIX.36 (1), rooms drawn at a relief scale under 1 (ReliefScale), as the user chose (2026-10-03): a group of them (two
## or more beside each other on a storey) takes the cliff look -- a fault where GroundEdges.cliff_room() still refuses one
## that is of the world's ground storey, alone in its cell, no deathtrap and lying open --; a lone one (ReliefScale.lone())
## is squeezed onto the ground round it and stands on no face of its own -- a fault for each side with a face step of
## CLIFF_LEAST or more (MapElevation.across()) that no ledge or way up or down climbs (MapElevation.squeezed() keeps
## those). "beside a face step" as before: a group room's side with such a face, where the cliff look stands.
static func scaled_cliff_rooms(app: Node3D, audit: Audit) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	for id: String in catalogue.rooms:
		if ReliefScale.of(layout, id) >= 1.0:
			continue
		audit.seen("i", "(relief-scaled rooms)")
		var lone: bool = ReliefScale.lone(layout, id)
		var steps := PackedStringArray()
		var tallest: float = 0.0
		var kept := PackedStringArray()
		for side: int in range(4):
			var step: Dictionary = MapElevation.across(catalogue, id, side)
			var rise: float = absf(float(step.get("ground", step.get("rise", 0.0))))
			if bool(step.get("face", false)) and rise >= TerrainFacts.CLIFF_LEAST:
				var text: String = "s%d %.1f to %s" % [side, rise, step.get("room", "")]
				if bool(step.get("ledge", false)) or bool(step.get("climb", false)) or not str(step.get("held", "")).is_empty():
					kept.append(text)
				else:
					steps.append(text)
					tallest = maxf(tallest, rise)
		if lone:
			audit.seen("i", "lone, squeezed onto the ground round it")
			audit.seen("i", "lone, still on a face of its own")
			if not steps.is_empty():
				audit.fault("i", "lone, still on a face of its own", tallest, "%s at %.2f: %s" % [room_text(catalogue, id),
					ReliefScale.of(layout, id), ", ".join(steps)])
			if not kept.is_empty():
				audit.seen("i", "lone, a face a climb keeps (no fault)")
			continue
		audit.seen("i", "in a group")
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0 or layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)).size() != 1 \
				or layout.deathtrap(id) or not GroundEdges.lies_open(catalogue, app.overlay, id):
			audit.seen("i", "in a group, not qualifying otherwise")
			continue
		audit.seen("i", "in a group, kept from the cliff look")
		# (GroundEdges.cliff_room() was the test; it is gone with the cliff between two rooms, 2298274c1: a room that
		# qualified above is a cliff room, so no fault is found here.)
		if not steps.is_empty():
			audit.seen("i", "in a group, beside a face step >= CLIFF_LEAST (the cliff look, no fault)")

## j: the "land curtain": the world's height texels (WorldSurface.heights) just outside a room of the world's ground
## storey with no room across, where the land jumps by more than CURTAIN_JUMP between the room's own texel row and the
## first or second texel out, or between those two; with the land there against the room's floor_of().
const CURTAIN_JUMP: float = 10.0
## world_terrain.gdshader's rock face on steep land (rock_face()), for j.
const FACE_DROP_LOW: float = 8.0
const FACE_DROP_HIGH: float = 12.0
const FACE_REACH_LEAST: float = 0.45
const FACE_REACH_MOST: float = 1.6
static func land_curtain(app: Node3D, audit: Audit) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var surface: Object = app.world_surface
	if surface == null or not bool(surface.get("loaded")):
		audit.note("j", "no world surface loaded")
		return
	var heights: Image = surface.get("heights")
	var texels: int = int(surface.get("texels"))
	var west: int = int(surface.get("west"))
	var north: int = int(surface.get("north"))
	var w: int = heights.get_width()
	var h: int = heights.get_height()
	var at := func(x: int, y: int) -> float:
		return heights.get_pixel(clampi(x, 0, w - 1), clampi(y, 0, h - 1)).r
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0 or not RoomFacts.unit_room(layout, id):
			continue
		var cell: Vector3i = layout.cell_of(id)
		var i0: int = (cell.x - west) * texels
		var j0: int = (north - cell.y) * texels
		var floor: float = layout.ground.room_floor(id)
		for side: int in range(4):
			if not layout.beside(id, side).is_empty() or not layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side]).is_empty():
				continue
			audit.seen("j", "land-facing sides of rooms")
			audit.seen("j", "a jump of more than %d within a texel beside a room" % int(CURTAIN_JUMP))
			var worst: float = 0.0
			var land: float = 0.0
			for k: int in range(texels):
				# The room's own last texel, then the first and second out, along each row (west, north, east, south).
				var cols: Array = []
				match side:
					0: cols = [[i0, j0 + k], [i0 - 1, j0 + k], [i0 - 2, j0 + k]]
					1: cols = [[i0 + k, j0], [i0 + k, j0 - 1], [i0 + k, j0 - 2]]
					2: cols = [[i0 + texels - 1, j0 + k], [i0 + texels, j0 + k], [i0 + texels + 1, j0 + k]]
					3: cols = [[i0 + k, j0 + texels - 1], [i0 + k, j0 + texels], [i0 + k, j0 + texels + 1]]
				var a: float = at.call(cols[0][0], cols[0][1])
				var b: float = at.call(cols[1][0], cols[1][1])
				var c: float = at.call(cols[2][0], cols[2][1])
				var jump: float = maxf(absf(b - a), absf(c - b))
				if jump > worst:
					worst = jump
					land = maxf(absf(b - floor), absf(c - floor)) * (1.0 if maxf(b, c) > floor else -1.0)
			if worst > CURTAIN_JUMP:
				audit.fault("j", "a jump of more than %d within a texel beside a room" % int(CURTAIN_JUMP), worst,
					"%s s%d jump %.1f, land %+.1f off floor_of %.1f" % [room_text(catalogue, id), side, worst, land, floor])
				# FIX.36 (2): the drop stays and is drawn as a rock face (world_terrain.gdshader's rock_face()); a jump the
				# face covers under half at the middle of its wander is drawn as a sheet of the land's own ground.
				audit.seen("j", "... of them without the rock face")
				if smoothstep(FACE_DROP_LOW, FACE_DROP_HIGH, worst * lerpf(FACE_REACH_LEAST, FACE_REACH_MOST, 0.5)) < 0.5:
					audit.fault("j", "... of them without the rock face", worst,
						"%s s%d jump %.1f" % [room_text(catalogue, id), side, worst])

## k: a portal's (or a miniature with a cellar's) footprint ground (LocalSpaceRoot.build_ground(), its "Ground" node)
## against the land under it, in a round: per space once, the most the ground stands over the land and under it, read
## off the ground's triangles on a grid two units apart against land_mesh(). Called by audit_round().
static func footprint_grounds(audit: Audit, catalogue: MapCatalogue, window: MapWindow, land: LandHeight, done: Dictionary) -> void:
	if land == null:
		return
	for space: StringName in window.local_spaces.space_roots:
		var root: LocalSpaceRoot = window.local_spaces.space_roots[space]
		if done.has(space) or root == null or root.ground == null or not root.ground.is_visible_in_tree():
			continue
		done[space] = true
		var over: float = -INF
		var under: float = INF
		for found: Node in root.ground.find_children("*", "MeshInstance3D", true, false):
			var mesh := found as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			var by: Dictionary = FiguresProbe.buckets(mesh)
			for key: Vector2i in by:
				if posmod(key.x, 2) != 0 or posmod(key.y, 2) != 0:
					continue
				var tris: PackedVector3Array = by[key]
				var p := Vector2(key.x + 0.5, key.y + 0.5)
				var top: float = NAN
				for t: int in range(0, tris.size() - 2, 3):
					var y: float = FiguresProbe.height_in(tris[t], tris[t + 1], tris[t + 2], p)
					if not is_nan(y) and (is_nan(top) or y > top):
						top = y
				if is_nan(top):
					continue
				var d: float = top - land_mesh(land, p)
				over = maxf(over, d)
				under = minf(under, d)
		if over == -INF:
			continue
		audit.seen("k", "footprint grounds (%s)" % root.display)
		if under < -AUDIT_TOLERANCE:
			audit.seen("k", "footprint ground partly under the land (%s)" % root.display)
		if over > AUDIT_TOLERANCE:
			audit.fault("k", "footprint ground over the land under it (%s)" % root.display, over, "%s anchor %s: %+.2f" % [space,
				room_text(catalogue, SpaceEntries.front_room(root.record)), over])
