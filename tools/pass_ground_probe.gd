extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Audit = preload("res://tools/terrain_faults_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")
const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

const SIDES: Array[String] = ["west", "north", "east", "south"]
const WAY_HALF: float = 1.5

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = HeadlessWorld.open_world(self, "pass_ground_probe")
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
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	if HeadlessWorld.argument("no-map-wide", "", "1") != "1":
		map_wide(app.catalogue)
		mountain_land(app.catalogue)
	for id: String in HeadlessWorld.argument("rooms", "15161,15257", "1").split(",", false):
		if app.catalogue.rooms.has(id):
			await room_report(id)
	quit(0)

static func way_profile(height_at: Callable, side: int) -> Vector2:
	var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
	var across := Vector2(-out.y, out.x)
	var from: float = height_at.call(Vector2.ZERO)
	var to: float = height_at.call(out * 8.0)
	var bump: float = 0.0
	var tilt: float = 0.0
	for k: int in range(1, 16):
		var t: float = k / 16.0
		var at: Vector2 = out * 8.0 * t
		bump = maxf(bump, absf(float(height_at.call(at)) - lerpf(from, to, t)))
		tilt = maxf(tilt, absf(float(height_at.call(at + across * WAY_HALF)) - float(height_at.call(at - across * WAY_HALF))))
	return Vector2(bump, tilt)

static func bucket(counts: Dictionary, value: float, limits: Array) -> void:
	var name: String = "over %s" % str(limits[limits.size() - 1])
	for limit: float in limits:
		if value <= limit:
			name = "to %s" % str(limit)
			break
	counts[name] = int(counts.get(name, 0)) + 1

func map_wide(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var touched: int = 0
	var rooms: int = 0
	var ways: int = 0
	var by_terrain: Dictionary = {}
	var moved: Dictionary = {}
	var counts: Array[Dictionary] = [{"spans": {}, "bumps": {}, "tilts": {}, "hilly": 0, "worst": []}, {"spans": {}, "bumps": {}, "tilts": {}, "hilly": 0, "worst": []}]
	for id: String in catalogue.rooms:
		var sides: int = TerrainFacts.way_sides(catalogue, id)
		if sides == 0:
			continue
		touched += 1
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id)
		var edge: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
		if relief.is_empty() and not edge.is_empty():
			relief = TerrainFacts.flat_relief(catalogue, id)
		if relief.is_empty():
			bucket(moved, 0.0, [0.05, 0.3, 1.0, 2.0, 4.0])
			continue
		var bare: PackedFloat32Array = relief.duplicate()
		bare[ReliefMaths.LAND_AT] = float(int(relief[ReliefMaths.LAND_AT]) & ~(ReliefMaths.WAY_MASK << ReliefMaths.WAY_AT))
		var terrain: String = catalogue.field(id, "terrain", "FIELD")
		by_terrain[terrain] = int(by_terrain.get(terrain, 0)) + 1
		rooms += 1
		var change: float = 0.0
		for i: int in range(17):
			for j: int in range(17):
				var at := Vector2(i - 8.0, j - 8.0)
				change = maxf(change, absf(GroundHeight.room_ground_at(relief, edge, at) - GroundHeight.room_ground_at(bare, edge, at)))
		bucket(moved, change, [0.05, 0.3, 1.0, 2.0, 4.0])
		for round: int in range(2):
			var shape: PackedFloat32Array = bare if round == 0 else relief
			var height_at := func(at: Vector2) -> float: return GroundHeight.room_ground_at(shape, edge, at)
			var count: Dictionary = counts[round]
			var low: float = INF
			var high: float = -INF
			for i: int in range(17):
				for j: int in range(17):
					var h: float = height_at.call(Vector2(i - 8.0, j - 8.0))
					low = minf(low, h)
					high = maxf(high, h)
			bucket(count["spans"], high - low, [2.0, 4.0, 6.0, 8.0, 12.0])
			var room_bump: float = 0.0
			var room_tilt: float = 0.0
			var hilly: bool = false
			for side: int in range(4):
				if sides & (1 << side) == 0:
					continue
				ways += 1 if round == 0 else 0
				var profile: Vector2 = way_profile(height_at, side)
				bucket(count["bumps"], profile.x, [0.1, 0.3, 0.6, 1.0, 2.0])
				bucket(count["tilts"], profile.y, [0.1, 0.3, 0.6, 1.0, 2.0])
				room_bump = maxf(room_bump, profile.x)
				room_tilt = maxf(room_tilt, profile.y)
				var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
				for k: int in range(1, 17):
					hilly = hilly or GroundHeight.room_hills_at(shape, out * 0.5 * k) > 0.05
			count["hilly"] = int(count["hilly"]) + (1 if hilly else 0)
			(count["worst"] as Array).append([maxf(room_bump, room_tilt), "%s %s (%s) span %.1f bump %.2f tilt %.2f" % [id,
				str(catalogue.rooms[id].get("name", "")).left(24), terrain, high - low, room_bump, room_tilt]])
	print("PASS map-wide: %d rooms a road or trail of hill or mountain country leaves by a side (TerrainFacts.way_sides()); %d of them have shaped ground (%s), %d ways" % [
		touched, rooms, by_terrain, ways])
	print("PASS   how far the rule moves a room's ground at the most (a unit's grid over the cell): %s" % moved)
	for round: int in range(2):
		var count: Dictionary = counts[round]
		var worst: Array = count["worst"]
		worst.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
		var name: String = "before" if round == 0 else "after "
		print("PASS %s rooms with hills on a way's line (over 0.05): %d" % [name, count["hilly"]])
		print("PASS %s the ground's span over the room: %s" % [name, count["spans"]])
		print("PASS %s a way's bump off its even grade: %s" % [name, count["bumps"]])
		print("PASS %s a way's tilt across (%.1f either side): %s" % [name, WAY_HALF, count["tilts"]])
		for k: int in range(mini(8, worst.size())):
			print("PASS %s worst: %s" % [name, worst[k][1]])
	doors(catalogue)

func doors(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var by: Dictionary = {}
	var total: int = 0
	var worst: Array = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or not catalogue.field(id, "terrain", "FIELD") in TerrainFacts.RELIEF_TERRAINS \
				or layout.dims_of(id) != Vector2.ONE or not ElevationRead.whole_cells(layout, id):
			continue
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		var relief := PackedFloat32Array()
		var edge := PackedFloat32Array()
		var read: bool = false
		for side: int in range(4):
			var entry: Dictionary = exits.get(SIDES[side], {})
			if not "DOOR" in (entry.get("flags", []) as Array) or (entry.get("outgoing", []) as Array).is_empty():
				continue
			if not read:
				read = true
				relief = TerrainFacts.relief_of(catalogue, id)
				edge = TerrainFacts.land_edge(catalogue, id)
				if relief.is_empty() and not edge.is_empty():
					relief = TerrainFacts.flat_relief(catalogue, id)
			total += 1
			var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
			var off: float = 0.0 if relief.is_empty() else absf(GroundHeight.room_drawn_at(relief, edge, out * 7.99))
			bucket(by, off, [0.1, 0.5, 1.0, 2.0, 4.0])
			worst.append([off, "%s %s %s %.2f" % [id, str(catalogue.rooms[id].get("name", "")).left(24), SIDES[side], off]])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var names: PackedStringArray = []
	for k: int in range(mini(6, worst.size())):
		names.append(str(worst[k][1]))
	print("PASS doors of open country (%d sides with a door, rooms of one cell on ground that may be shaped), by how far the ground at the side's middle stands off the floor: %s; the furthest: %s" % [
		total, by, "; ".join(names)])

func mountain_land(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var surface: Object = app.world_surface
	if surface == null or not bool(surface.get("loaded")):
		print("PASS land round the mountains: no surface loaded")
		return
	var image: Image = app.world_terrain.country
	if image == null:
		print("PASS land round the mountains: no country shown")
		return
	var mountains: int = 0
	for id: String in catalogue.rooms:
		if layout.frame_of(id) == MapLayout.WORLD and layout.cell_of(id).z == 0 and catalogue.field(id, "terrain", "FIELD") == "MOUNTAINS":
			mountains += 1
	var whole: int = 0
	var fading: int = 0
	var by: Dictionary = {}
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			var value: float = image.get_pixel(x, y).r
			var cell := Vector3i(int(surface.get("west")) + x, int(surface.get("north")) - y, 0)
			if value <= 0.0 or not layout.rooms_at(MapLayout.WORLD, cell).is_empty():
				continue
			if value >= 0.5:
				whole += 1
				bucket(by, layout.ground.at_cell(cell), [0.5, 45.0, 70.0, 95.0, 120.0])
			else:
				fading += 1
	print("PASS land round the mountains: %d MOUNTAINS rooms of the world's ground storey; %d cells of open land take the mountains' ground on the whole and %d more in part (fading out); those on the whole by the land's height (grass by height alone under 70, scree in part to 95, rock from there): %s" % [
		mountains, whole, fading, by])

func room_report(id: String) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	app.window.radius = 3
	if not app.navigator.request_room(id, true):
		print("ROOM %s: not entered" % id)
		return
	await FiguresProbe.settle(self, app)
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		print("ROOM %s: no view" % id)
		return
	var cell: Vector3i = layout.cell_of(id)
	var floor_of: float = layout.ground.room_floor(id)
	print("ROOM %s %s (%s) cell %d,%d floor_of %.2f surface %.2f elevation %.2f" % [id, catalogue.rooms[id].get("name", ""),
		catalogue.field(id, "terrain", "FIELD"), cell.x, cell.y, floor_of, layout.ground.ground_under(id), layout.ground.raise_of(id)])
	var relief: PackedFloat32Array = view.ground_facts.relief
	var edge: PackedFloat32Array = view.ground_facts.land_edge
	if relief.size() >= ReliefMaths.LIFT_AT + 9:
		print("ROOM   hills (centre W N E S NW NE SE SW): %s; bits %d" % [relief.slice(2, 11), int(relief[ReliefMaths.LAND_AT])])
		print("ROOM   lift  (centre W N E S NW NE SE SW): %s" % [relief.slice(ReliefMaths.LIFT_AT, ReliefMaths.LIFT_AT + 9)])
	else:
		print("ROOM   relief: %s" % [relief])
	print("ROOM   eased edge: %s, ways %d" % ["none" if edge.is_empty() else "bits %d mask %d" % [int(edge[ReliefMaths.EDGE_BITS]),
		int(edge[ReliefMaths.EDGE_MASK])], TerrainFacts.way_sides(catalogue, id)])
	var base: float = view.global_position.y
	var height_at := func(at: Vector2) -> float: return DrawnGround.in_room(view, Vector3(at.x, 0.0, at.y))
	var low: float = INF
	var high: float = -INF
	var low_at := Vector2.ZERO
	var high_at := Vector2.ZERO
	for i: int in range(33):
		for j: int in range(33):
			var at := Vector2(i * 0.5 - 8.0, j * 0.5 - 8.0)
			var h: float = height_at.call(at)
			if h < low:
				low = h
				low_at = at
			if h > high:
				high = h
				high_at = at
	print("ROOM   the drawn floor: %.2f (at %s) .. %.2f (at %s), a span of %.2f; %.2f under and %.2f over floor_of; within 3 of the middle %s" % [
		floor_of + low, low_at, floor_of + high, high_at, high - low, -low, high, span_within(height_at, 3.0)])
	var rows: PackedStringArray = []
	for j: int in range(9):
		var row: PackedStringArray = []
		for i: int in range(9):
			row.append("%6.1f" % float(height_at.call(Vector2(i * 2.0 - 8.0, j * 2.0 - 8.0))))
		rows.append("ROOM     " + " ".join(row))
	print("ROOM   the floor over its floor_of, every 2 units, north at the top, west at the left:\n" + "\n".join(rows))
	var roads: Dictionary = view.road_data
	for side: int in range(4):
		var beside: Array = layout.beside(id, side)
		var step: Dictionary = view.side_steps[side] if view.side_steps.size() > side else {}
		var text: String = "land %.2f" % layout.ground.at_cell(cell + Grid.OFFSETS[side])
		if not beside.is_empty():
			var other: String = str(beside[0])
			text = "%s %s (%s) floor %.2f" % [other, str(catalogue.rooms[other].get("name", "")).left(22), catalogue.field(other, "terrain", "FIELD"), layout.ground.room_floor(other)]
		var profile: Vector2 = way_profile(height_at, side)
		var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
		print("ROOM   %s: %s; step %s; boundary %s; road %s; to the side %.2f, bump %.2f, tilt %.2f" % [SIDES[side], text,
			{"face": step.get("face", false), "joined": step.get("joined", false), "ground": snappedf(float(step.get("ground", 0.0)), 0.01)},
			view.boundary_styles[side] if view.boundary_styles.size() > side else "?", roads.get(SIDES[side], {}),
			float(height_at.call(out * 8.0)), profile.x, profile.y])
	var all: Array = []
	for other: MapRoomView in app.window.views.values():
		if other != null and other.is_visible_in_tree():
			all.append(other)
	var index: Dictionary = Audit.ground_index(all)
	var land: LandHeight = app.walker.land_height()
	var lines: Array = []
	var seen: Dictionary = {}
	for piece: Array in pieces_in(view, view.find_children("*", "GeometryInstance3D", true, false), null):
		var name: String = piece[0]
		if name.begins_with("Ground/TerrainSurface") or SoilSkirt.NAME in name or "Face" in name or "Lip" in name:
			continue
		var boxes: Array[AABB] = piece[1]
		var worst_over: float = -INF
		var worst_text: String = ""
		for box: AABB in boxes:
			if box.size.y < 0.02:
				continue
			var centre: Vector3 = box.get_center()
			var ground: float = Audit.lowest_at(index, layout, land, view, Vector2(centre.x, centre.z), box.position.y)
			var top_ground: float = NAN
			for k: Vector2 in [Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
				var g: float = Audit.lowest_at(index, layout, land, view, Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y), box.position.y)
				if not is_nan(g):
					ground = g if is_nan(ground) else minf(ground, g)
					top_ground = g if is_nan(top_ground) else maxf(top_ground, g)
			if is_nan(ground):
				continue
			var over: float = box.position.y - ground
			if over > worst_over:
				worst_over = over
				var local: Vector3 = view.to_local(centre)
				worst_text = "foot %+.2f over the lowest ground under it (ground %.2f..%.2f, foot %.2f, %.1f x %.1f x %.1f at %.1f, %.1f)" % [over, ground - base + floor_of,
					top_ground - base + floor_of, box.position.y - base + floor_of, box.size.x, box.size.y, box.size.z, local.x, local.z]
		if worst_over > -INF:
			lines.append([worst_over, "%s (%d): %s" % [name, boxes.size(), worst_text]])
	lines.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var floating: int = 0
	for line: Array in lines:
		floating += 1 if float(line[0]) > Audit.AUDIT_TOLERANCE else 0
	print("ROOM   %d pieces standing in the room, %d with a foot more than %.1f over the drawn ground under it:" % [lines.size(), floating, Audit.AUDIT_TOLERANCE])
	for line: Array in lines:
		if float(line[0]) > -0.5 or lines.size() < 30:
			print("ROOM     " + str(line[1]))
	var solid: Dictionary = solid_index(all)
	var hanging: Array = []
	var pieces: int = 0
	for other: MapRoomView in all:
		var there: Vector3i = layout.cell_of(other.id)
		if layout.frame_of(other.id) != MapLayout.WORLD or absi(there.x - cell.x) > 1 or absi(there.y - cell.y) > 1:
			continue
		var ground_node: Node = RoomGroundFrame.ground_node(other)
		for piece: Array in pieces_in(other, other.find_children("*", "GeometryInstance3D", true, false), ground_node):
			if "Door" in str(piece[0]):
				continue
			for box: AABB in piece[1]:
				if box.size.y < 0.3:
					continue
				pieces += 1
				var centre: Vector3 = box.get_center()
				var least: float = INF
				var most: float = -INF
				for k: Vector2 in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
					var air: float = air_under(solid, land, Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y), box)
					least = minf(least, air)
					most = maxf(most, air)
				if least > HANGING:
					var local: Vector3 = view.to_local(centre)
					hanging.append([least, "%s %s: its foot %.2f to %.2f over everything solid under it (foot %.2f, %.1f x %.1f x %.1f, %.1f east and %.1f south of %s's middle)" % [
						other.id, piece[0], least, most, box.position.y - base + floor_of, box.size.x, box.size.y, box.size.z, local.x, local.z, id]])
	for space: StringName in app.window.local_spaces.space_roots:
		var root: LocalSpaceRoot = app.window.local_spaces.space_roots[space]
		if root == null or not root.is_visible_in_tree() or root.global_position.distance_to(view.global_position) > 2.9 * Grid.SIZE:
			continue
		var own: Dictionary = solid_index([], [root.ground] if root.ground != null else [])
		for key: Vector2i in own:
			var held: PackedVector3Array = solid.get(key, PackedVector3Array())
			held.append_array(own[key])
			solid[key] = held
		for found: Node in root.find_children("*", "GeometryInstance3D", true, false):
			var shape := found as GeometryInstance3D
			if not shape.is_visible_in_tree() or not (shape is MeshInstance3D or shape is MultiMeshInstance3D) \
					or (root.ground != null and (root.ground == shape or root.ground.is_ancestor_of(shape))):
				continue
			for box: AABB in Audit.piece_boxes(shape):
				if box.size.y < 0.3:
					continue
				pieces += 1
				var centre: Vector3 = box.get_center()
				var least: float = INF
				var most: float = -INF
				for k: Vector2 in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
					var air: float = air_under(solid, land, Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y), box)
					least = minf(least, air)
					most = maxf(most, air)
				var local: Vector3 = view.to_local(centre)
				var text: String = "space %s (%s) %s: its foot %.2f to %.2f over everything solid under it (foot %.2f, %.1f x %.1f x %.1f, %.1f east and %.1f south of %s's middle)" % [
					space, root.display, str(root.get_path_to(shape)).left(60), least, most, box.position.y - base + floor_of, box.size.x, box.size.y, box.size.z, local.x, local.z, id]
				if least > HANGING:
					hanging.append([least, text])
				else:
					print("ROOM     seated: " + text)
	hanging.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	print("ROOM   %d pieces of the room, the eight round it and the footprints near; %d hang more than %.1f over everything solid under them:" % [pieces, hanging.size(), HANGING])
	for line: Array in hanging:
		print("ROOM     " + str(line[1]))
	var around: PackedStringArray = []
	for dy: int in [2, 1, 0, -1, -2]:
		var row: PackedStringArray = []
		for dx: int in range(-2, 3):
			var there: Vector3i = cell + Vector3i(dx, dy, 0)
			var here: Array = layout.rooms_at(MapLayout.WORLD, there)
			if here.is_empty():
				row.append("land %5.1f      " % layout.ground.at_cell(there))
			else:
				row.append("%-6s %s %5.1f" % [str(here[0]), catalogue.field(str(here[0]), "terrain", "FIELD").left(3), layout.ground.room_floor(str(here[0]))])
		around.append("ROOM     " + " | ".join(row))
	print("ROOM   the cells round it (north at the top):\n" + "\n".join(around))

const HANGING: float = 0.3

static func solid_index(views: Array, others: Array = []) -> Dictionary:
	var squares: Dictionary = {}
	var grounds: Array = others.duplicate()
	for view: MapRoomView in views:
		grounds.append(RoomGroundFrame.ground_node(view))
	for ground: Node in grounds:
		var nodes: Array[Node] = ground.find_children("*", "GeometryInstance3D", true, false)
		if ground is GeometryInstance3D:
			nodes.append(ground)
		for found: Node in nodes:
			var shape := found as GeometryInstance3D
			if not shape.is_visible_in_tree():
				continue
			var faces := PackedVector3Array()
			var frames: Array[Transform3D] = []
			if shape is MeshInstance3D and (shape as MeshInstance3D).mesh != null:
				faces = (shape as MeshInstance3D).mesh.get_faces()
				frames.append(shape.global_transform)
			elif shape is MultiMeshInstance3D and (shape as MultiMeshInstance3D).multimesh != null \
					and (shape as MultiMeshInstance3D).multimesh.mesh != null:
				faces = (shape as MultiMeshInstance3D).multimesh.mesh.get_faces()
				var multi: MultiMesh = (shape as MultiMeshInstance3D).multimesh
				for k: int in range(multi.instance_count):
					frames.append(shape.global_transform * multi.get_instance_transform(k))
			for frame: Transform3D in frames:
				for i: int in range(0, faces.size() - 2, 3):
					var a: Vector3 = frame * faces[i]
					var b: Vector3 = frame * faces[i + 1]
					var c: Vector3 = frame * faces[i + 2]
					for x: int in range(floori(minf(a.x, minf(b.x, c.x))), floori(maxf(a.x, maxf(b.x, c.x))) + 1):
						for z: int in range(floori(minf(a.z, minf(b.z, c.z))), floori(maxf(a.z, maxf(b.z, c.z))) + 1):
							var key := Vector2i(x, z)
							var held: PackedVector3Array = squares.get(key, PackedVector3Array())
							held.append_array(PackedVector3Array([a, b, c]))
							squares[key] = held
	return squares

static func solid_under(squares: Dictionary, p: Vector2, top: float) -> float:
	var tris: PackedVector3Array = squares.get(Vector2i(floori(p.x), floori(p.y)), PackedVector3Array())
	var best: float = NAN
	for i: int in range(0, tris.size() - 2, 3):
		var h: float = FiguresProbe.height_in(tris[i], tris[i + 1], tris[i + 2], p)
		if not is_nan(h) and h <= top and (is_nan(best) or h > best):
			best = h
	return best

static func air_under(squares: Dictionary, land: LandHeight, p: Vector2, box: AABB) -> float:
	var under: float = solid_under(squares, p, box.end.y)
	if is_nan(under):
		var tris: PackedVector3Array = squares.get(Vector2i(floori(p.x), floori(p.y)), PackedVector3Array())
		for i: int in range(0, tris.size() - 2, 3):
			var h: float = FiguresProbe.height_in(tris[i], tris[i + 1], tris[i + 2], p)
			if not is_nan(h) and (is_nan(under) or h < under):
				under = h
	if is_nan(under) and land != null:
		under = land.drawn_at(p)
	return box.position.y - under if not is_nan(under) else INF

static func span_within(height_at: Callable, radius: float) -> String:
	var low: float = INF
	var high: float = -INF
	for i: int in range(-6, 7):
		for j: int in range(-6, 7):
			var at := Vector2(i, j) * 0.5
			if at.length() <= radius:
				var h: float = height_at.call(at)
				low = minf(low, h)
				high = maxf(high, h)
	return "%.2f..%.2f" % [low, high]

static func pieces_in(view: MapRoomView, shapes: Array[Node], ground: Node) -> Array[Array]:
	var pieces: Array[Array] = []
	for found: Node in shapes:
		var shape := found as GeometryInstance3D
		if shape.is_visible_in_tree() and (shape is MeshInstance3D or shape is MultiMeshInstance3D) and (ground == null or not ground.is_ancestor_of(shape)):
			pieces.append([piece_name(view, shape), Audit.piece_boxes(shape)])
	if view.is_visible_in_tree():
		for batch: DrawnBatch in view.dressing.batches:
			var boxes: Array[AABB] = []
			for pose: Transform3D in batch.poses() if batch.mesh != null else ([] as Array[Transform3D]):
				boxes.append(view.global_transform * pose * batch.mesh.get_aabb())
			pieces.append([batch.label, boxes])
	return pieces

static func piece_name(view: MapRoomView, shape: Node) -> String:
	var parts: PackedStringArray = []
	var node: Node = shape
	while node != null and node != view:
		var name: String = str(node.name)
		if not name.begins_with("@"):
			parts.insert(0, name)
		elif node == shape:
			parts.insert(0, node.get_class())
		node = node.get_parent()
	var text: String = "/".join(parts)
	if shape.has_meta("band"):
		text += " [band %s%s]" % [str(shape.get_meta("band")), "" if str(shape.get_meta("style", "")).is_empty() else ", drawn as " + str(shape.get_meta("style"))]
	if shape.has_meta("kind"):
		text += " [%s]" % str(shape.get_meta("kind"))
	return text
