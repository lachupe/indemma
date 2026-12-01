extends SceneTree

# What stands between rooms side by side on the world's land, counted by height (docs/current/map-knowledge.md, "The relief reading"):
# the FACES of rock (MapElevation.across(), "face": two rooms no exit joins, too far apart for a slope; and a room
# against the land of an empty cell, MapRoomView.steps_across()), the faces a LEDGE climbs, and the STEPS along an exit
# of the ground (joined: no face, the ground runs on as a slope from one room's middle to the other's).
#
#   ./run.sh --headless --script tools/face_report.gd -- --map=$(tools/store_paths.py map) [--overlay=PATH]
#       [--box=west,east,south,north] [--out=FILE.json] [--meshes] [--dump=ID,ID]
#
# The shipped layers alone unless --overlay names one file to lay over them. --box counts the cells inside it apart
# (the Misty block: 386,472,-78,-36). --out writes every face and every joined step over 2.56 as a row.
# --meshes builds every room that has a face and measures each face's MESH against the surface drawn either side of
# where it stands (this room's ground, the room's across, the land's as it is drawn; up to 3.2 either side of the face's
# own line): how far a point of it stands OVER the higher of the two and the surface under the point itself (a blade
# standing free), and how far UNDER the lower (a face hanging into the air under the ground). It also counts the sides
# a room's floor gives way to the land along that have no face, by how far floor and land are apart there. A face is counted free or hanging from FREE (2 units). --dump prints, for the named
# rooms, every face a unit at a time along its side: the two grounds at the line and the mesh's lowest and highest point.
# Round 6 (tools/face_measure.gd): the FANS -- a face whose height, from its foot to its rim, changes
# by more than 8 from one of its 17 points to the next a unit along: the mesh running from its full height to nothing
# in one unit (a rib's own triangles left out; no rock stands between the two points of a break) --, and the UNMET ENDS -- a face, a lip or a corner lip with more
# than 1.5 of steep edges its sheet of rock ends at, with air beside them and no other rock (its twin from the room
# across left out) within 1 of them. The corner lips are counted apart. A RIB (MapRoomView.build_rib(), where a face
# breaks) is a body that stands through the ground round it: its own points are left out of the free and the hanging, and a rib is counted FREE where no ground within 2.5 of its axis stands as high as 2.5
# under its top (a rib that leans on nothing).
# Round 8: the SKYLINE of every row of cliffs between rooms over 16 high (the faces along one line, cell after cell):
# how far its rim's height ranges along the row (wanted: at least 2, and 0.08 of the row's height) and its longest
# stretch level within half a unit (wanted: under 12 units). A row whose rim is one level line is a wall from far.
# Round 9, "no straight lines" (docs/relief/cliff-second-route.md): for every row of crags and cliffs between rooms, the
# longest run of its TOP line (the highest point of the mesh at each of a face's 17 points) and of its FOOT line (the
# lowest) that keeps within 0.3 of one line parallel to the cells' (wanted: under 6; a face on the cell's line: 16 a
# cell); for every such face over 16 high, the share of its mesh's area that lies within half a unit of the cell's
# plane (wanted: under a quarter); and what the room's dressing planted where a cliff side's floor is cut away or
# under the cliff's foot (wanted: nothing). The measure reads the meshes, so it holds for a client without cliff sides.
# Run it with a scratch XDG_DATA_HOME: it loads the world as the game does.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const FaceMeasure = preload("res://tools/face_measure.gd")

## The heights the counts are binned by: a small rise, a storey, two, the land's own face (MapElevation.LAND_FACE),
## and the walls.
const BINS: Array[float] = [2.56, 5.0, 10.0, 16.0, 30.0, 50.0]

## From how far over the ground behind its top, or under the ground at its foot, a face's mesh is counted as standing
## free or hanging (--meshes).
const FREE: float = 2.0
## Round 8, the skyline: from what height a face between rooms counts in a row, within what a stretch of rim is level,
## the longest level stretch wanted (under it), and the range wanted (the least, and the share of the row's height).
const SKY_LEAST: float = 16.0
const SKY_LEVEL: float = 0.5
const SKY_STRETCH: float = 12.0
const SKY_RANGE: Vector2 = Vector2(3.0, 0.12)
## Round 9, no straight lines: how far either side of a line parallel to the cells' a run of a row's top or foot may
## wander and still be straight, the longest run wanted (under it), how near the cell's plane a triangle of a tall
## face lies to count as on it, and the share of its area wanted there (under it).
## Round 10: the names of GroundEdges' END_ kinds, and from how much open steep edge a face has a free vertical edge.
const END_NAMES: Array[String] = ["closed (a rib)", "the row runs on", "a hip (a corner mass)", "a hollow (two feet cross)", "into the land (a tail)", "meets a face against the land"]
const TALL_OPEN: float = 8.0
const RUN_WITHIN: float = 0.3
const RUN_MOST: float = 6.0
const PLANE_NEAR: float = 0.5
const PLANE_SHARE: float = 0.25

var app: Node3D
## GroundEdges.land_spans() of the rooms asked about (ground_at()).
var spans_of: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

static func bin_of(height: float) -> String:
	var name: String = "under " + str(BINS[0])
	for limit: float in BINS:
		if height > limit:
			name = "over " + str(limit)
	return name

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var layers: Array[String] = HeadlessWorld.overlays(arguments)
	var box: Array[int] = []
	var out_path: String = ""
	var meshes: bool = HeadlessWorld.flag("meshes")
	var dump: PackedStringArray = HeadlessWorld.list("dump")
	for word: String in HeadlessWorld.list("box"):
		box.append(int(word))
	out_path = HeadlessWorld.argument("out", out_path)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(map_path, layers[0] if layers.size() == 1 else HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	for i: int in range(3):
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var counts: Dictionary = {}
	var rows: Array[Dictionary] = []
	var seen: Dictionary[String, bool] = {}
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0:
			continue
		var cell: Vector3i = layout.cell_of(id)
		var inside: bool = box.size() == 4 and cell.x >= box[0] and cell.x <= box[1] and cell.y >= box[2] and cell.y <= box[3]
		for side: int in range(4):
			var step: Dictionary = MapElevation.across(catalogue, id, side)
			var what: String = ""
			var height: float = 0.0
			var other: String = ""
			if step.is_empty():
				# Nobody across: the land of the empty cell (MapRoomView.steps_across()).
				if not layout.has_land():
					continue
				var beside: Vector3i = cell + Grid.OFFSETS[side]
				if not layout.rooms_at(MapLayout.WORLD, beside).is_empty():
					continue
				var footprint: float = layout.footprint_level(beside)
				var land: float = (footprint if not is_nan(footprint) else layout.ground.at_cell(beside)) - layout.ground.ground_under(id)
				var edge: float = land if not is_nan(footprint) else land * 0.5
				var own: float = layout.ground.raise_of(id)
				if absf(own) > MapElevation.SAME or (not MapElevation.water_level(layout, id) and absf(edge) > MapElevation.CLIFF):
					what = "face against the land"
					height = absf(edge - own)
			else:
				other = str(step["room"])
				var pair: String = (id + "|" + other) if id < other else (other + "|" + id)
				if seen.has(pair):
					continue
				seen[pair] = true
				height = absf(float(step["ground"]))
				if bool(step["ledge"]):
					what = "face a ledge climbs"
				elif bool(step["face"]):
					what = "face a way up or down climbs" if bool(step["climb"]) else "face between rooms"
					if bool(step["plinth"]):
						what = "plinth"
				elif bool(step["joined"]):
					what = "step along a ground exit"
				elif height > 2.0 * MapElevation.CLIFF:
					# Round 10: no exit joins the two and no face stands between them, though they are more than 10
					# apart: each floor is ramped up or down to the other (MapElevation.controls()), a ruled plane as
					# wide as the room. Rock country has a face from 10 (MapElevation.ROCK_FACE); the others from 16.
					what = "ramp no exit joins"
			if what.is_empty():
				continue
			for where: String in (["everywhere", "inside the box"] if inside else ["everywhere"]):
				var by: Dictionary = counts.get_or_add(where, {}).get_or_add(what, {})
				by[bin_of(height)] = int(by.get(bin_of(height), 0)) + 1
			if height > BINS[0]:
				rows.append({"what": what, "height": snappedf(height, 0.01), "room": id, "name": str((catalogue.rooms[id] as Dictionary).get("name", "")),
					"at": [cell.x, cell.y], "side": side, "other": other, "other_name": str(catalogue.field(other, "name", "")) if not other.is_empty() else "",
					"terrain": layout.terrain_of(id), "other_terrain": layout.terrain_of(other) if not other.is_empty() else "", "raised": snappedf(layout.ground.raise_of(id), 0.01), "inside": inside})
	for where: String in counts:
		print(where)
		for what: String in counts[where]:
			var line: String = "  %-30s" % what
			var names: Array[String] = ["under " + str(BINS[0])]
			for limit: float in BINS:
				names.append("over " + str(limit))
			for name: String in names:
				line += "  %s: %d" % [name, int(counts[where][what].get(name, 0))]
			print(line)
	var measured: Dictionary = {}
	if meshes or not dump.is_empty():
		measured = measure_meshes(catalogue, box, dump, meshes)
	if not out_path.is_empty():
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"counts": counts, "rows": rows, "meshes": measured}, "\t"))
		file.close()
		print("wrote %s: %d rows" % [out_path, rows.size()])
	quit(0)

## The surface drawn at `local` (x east, z south, from the middle of `id`'s cell) over `id`'s floor: the room's own ground
## inside its cell -- but the land's where its floor gives way to the land (`cut`: the sides the land lies across,
## MapRoomView.land_spans_of(); nearer one of them than TerrainFacts.edge_reach()) --, else the ground of the room in the
## cell there, else the land's as it is drawn; NAN where a footprint or a covered cell lies there.
func ground_at(catalogue: MapCatalogue, id: String, view: MapRoomView, local: Vector2, reliefs: Dictionary, cut: Array = []) -> float:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(id)
	var land: float = TerrainFacts.land_between(layout, Vector2(cell.x + local.x / Grid.SIZE, cell.y - local.y / Grid.SIZE)) \
		- TerrainFacts.LAND_UNDER - layout.ground.room_floor(id)
	if absf(local.x) <= 8.0 and absf(local.y) <= 8.0:
		if to_land(cut, local) < TerrainFacts.edge_reach(Vector2(cell.x * Grid.SIZE + local.x, -cell.y * Grid.SIZE + local.y)):
			return land
		return GroundHeight.in_room(view, Vector3(local.x, 0.0, local.y))
	var there := Vector3i(cell.x + floori((local.x + 8.0) / Grid.SIZE), cell.y - floori((local.y + 8.0) / Grid.SIZE), 0)
	var rooms: Array = layout.rooms_at(MapLayout.WORLD, there)
	if not rooms.is_empty():
		var other: String = LayoutLand.facing_in(layout, id, rooms)
		if not reliefs.has(other):
			var indoor: bool = MapPresentation.is_indoor(catalogue, app.overlay, other)
			reliefs[other] = [TerrainFacts.relief_of(catalogue, other, not indoor),
				PackedFloat32Array() if indoor or layout.realised(other) else TerrainFacts.land_edge(catalogue, other)]
		var in_other := Vector2(local.x - (there.x - cell.x) * Grid.SIZE, local.y + (there.y - cell.y) * Grid.SIZE)
		# That room's floor gives way to the land too.
		if not spans_of.has(other):
			spans_of[other] = GroundEdges.land_spans(catalogue, other, GroundEdges.ground_type(catalogue, other),
				GroundEdges.lies_open(catalogue, app.overlay, other), app.overlay) if RoomFacts.unit_room(layout, other) else []
		if to_land(spans_of[other], in_other) < TerrainFacts.edge_reach(Vector2(cell.x * Grid.SIZE + local.x, -cell.y * Grid.SIZE + local.y)):
			return land
		return layout.ground.room_floor(other) - layout.ground.room_floor(id) + GroundHeight.room_drawn_at(reliefs[other][0], reliefs[other][1], in_other)
	if not is_nan(layout.footprint_level(there)) or layout.covered(MapLayout.WORLD, there):
		return NAN
	return land

## MapRoomView.face_side_cut() and face_to_land(), here too so that the tool measures a client that has neither (the
## count before round 5): whether the land lies across the whole of `side`, and how far `local` is from the land across
## a room's sides (`spans`, GroundEdges.land_spans()), as terrain.gdshader's to_land reads it.
static func side_cut(spans: Array, side: int) -> bool:
	if spans.size() != 4:
		return false
	for stretch: Vector2 in spans[side]:
		if stretch.x <= -8.0 and stretch.y >= 8.0:
			return true
	return false

static func to_land(spans: Array, local: Vector2) -> float:
	var nearest: float = INF
	if spans.size() != 4:
		return nearest
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	for side: int in range(4):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			nearest = minf(nearest, Vector2(from_side[side], maxf(maxf(stretch.x - along, along - stretch.y), 0.0)).length())
	return nearest

## --meshes and --dump: see the head of the file.
func measure_meshes(catalogue: MapCatalogue, box: Array[int], dump: PackedStringArray, all: bool) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var counts: Dictionary = {}
	var worst: Array[Dictionary] = []
	var lips: Dictionary = {}
	var open_lips: Array[Dictionary] = []
	# Why each lip's room does not ease its edge to the land (TerrainFacts.eases()): the lips' source.
	var lip_causes: Dictionary = {}
	var reliefs: Dictionary = {}
	var built: int = 0
	var triangles: int = 0
	var true_triangles: int = 0
	# Round 6: every rock's mesh in the world's frame, by cell (FaceMeasure.add_cover()), and what each ends at.
	var cover: Dictionary = {}
	var rocks: Array[Dictionary] = []
	var corner_lips: Dictionary = {"lips": 0, "triangles": 0}
	var rib_count: int = 0
	var rib_reasons: Dictionary = {}
	var end_counts: Dictionary = {}
	var end_counts_inside: Dictionary = {}
	var rib_reasons_inside: Dictionary = {}
	var free_ribs: Array[Dictionary] = []
	# Round 8: the rim of every cliff between rooms over SKY_LEAST, by the pair's key (both rooms build the same).
	var skylines: Dictionary = {}
	# Round 9: the top and the foot of every crag and cliff between rooms, by the pair's key; the tall ones' area and
	# how much of it lies on the cell's plane; what stands where a cliff side's floor is cut or under its foot.
	var outlines: Dictionary = {}
	var planes: Dictionary = {}
	var planted: Dictionary = {"placements": 0, "in the cut": 0, "under the foot": 0, "rooms": 0}
	var planted_rows: Array[Dictionary] = []
	var edges_script: Script = load("res://src/shared/ground/ground_edges.gd")
	var has_cliffs: bool = false
	var has_clear: bool = false
	for method: Dictionary in edges_script.get_script_method_list():
		has_cliffs = has_cliffs or str(method["name"]) == "floor_gap"
		has_clear = has_clear or str(method["name"]) == "cliff_clear"
	var keep: float = float(edges_script.get_script_constant_map().get("CLIFF_KEEP", 0.0))
	# --dump alone builds the rooms round the named ones too: what a face's end meets is theirs.
	var wanted: Dictionary = {}
	for named: String in dump:
		if catalogue.rooms.has(named) and layout.frame_of(named) == MapLayout.WORLD:
			for dx: int in [-1, 0, 1]:
				for dy: int in [-1, 0, 1]:
					for near: Variant in layout.rooms_at(MapLayout.WORLD, layout.cell_of(named) + Vector3i(dx, dy, 0)):
						wanted[str(near)] = true
						if str(near) != named:
							print("round %s: %s at %d east, %d north of it, %s, its floor %.2f over it" % [named, near, dx, dy,
								catalogue.field(str(near), "name", ""), layout.ground.room_floor(str(near)) - layout.ground.room_floor(named)])
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0 or not (all or wanted.has(id)):
			continue
		var cell: Vector3i = layout.cell_of(id)
		var faced: bool = false
		for side: int in range(4):
			var step: Dictionary = MapElevation.across(catalogue, id, side)
			if step.is_empty():
				faced = faced or layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side]).is_empty()
			else:
				faced = faced or bool(step["face"])
		if not faced:
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, app.overlay, id)
		built += 1
		var inside: bool = box.size() == 4 and cell.x >= box[0] and cell.x <= box[1] and cell.y >= box[2] and cell.y <= box[3]
		var wheres: PackedStringArray = PackedStringArray(["everywhere", "inside the box"] if inside else ["everywhere"])
		# Where its floor gives way to the land (GroundEdges.land_spans()).
		var cut: Array = []
		if RoomFacts.unit_room(layout, id):
			cut = GroundEdges.land_spans(catalogue, id, GroundEdges.ground_type(catalogue, id), GroundEdges.lies_open(catalogue, app.overlay, id), app.overlay)
		for side: int in range(mini(4, view.wall_groups.size())):
			var normal: Vector3 = view.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var plane: Vector3 = normal * 8.0
			var any_face: bool = false
			for holder: Node in RoomGroundFrame.ground_pieces(view, side):
				if not str(holder.name).begins_with("Face"):
					continue
				any_face = true
				var rock: MeshInstance3D = holder.get_node_or_null("Rock") as MeshInstance3D
				var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
				var kind: String = ("a lip against the land" if bool(step.get("lip", false)) else "against the land") if str(step.get("room", "")).is_empty() \
					else ("a ledge's" if bool(step.get("ledge", false)) else "between rooms")
				var look: String = str(holder.get_meta("face_look", "slab"))
				if bool(step.get("lip", false)) and holder.get_child_count() > 0:
					var cause: String = lip_cause(catalogue, id)
					lip_causes[cause] = int(lip_causes.get(cause, 0)) + 1
				# Where the face stands: its 17 points along the side (RoomFaces.face_grounds()), the cell's line
				# where it does not say.
				var line: PackedVector3Array = holder.get_meta("face_line", PackedVector3Array())
				if line.size() != 17:
					line = PackedVector3Array()
					for i: int in range(17):
						line.append(plane + tangent * (-8.0 + i))
				var uppers: Array[float] = []
				var lowers: Array[float] = []
				for i: int in range(17):
					# At the face's own point; one of the two that stand on a break (round 6) is read half a unit
					# off its partner, on its own side of the break.
					var beside: float = 0.0
					if i > 0 and absf(line[i - 1].dot(tangent) - line[i].dot(tangent)) < 0.2:
						beside = 0.5
					elif i < 16 and absf(line[i + 1].dot(tangent) - line[i].dot(tangent)) < 0.2:
						beside = -0.5
					var read_at: Vector3 = line[i] + tangent * beside
					# A tenth inside the side at its two ends: on the very line a strip of floor a few hundredths wide may be gone.
					var base := Vector2(read_at.x, read_at.z).clamp(Vector2(-7.9, -7.9), Vector2(7.9, 7.9))
					# Just inside the side at its two ends, not in the cell past the corner.
					# 0.6, 1.8 and 3.2 either side: the floor's edge is drawn pixel by pixel and winds up to 3 between two
					# points of a face, so one sample beside the face may fall into an inlet of the land.
					var either: Array[float] = []
					var missing: bool = false
					for off: float in [-3.2, -1.8, -0.6, 0.6, 1.8, 3.2]:
						var ground: float = ground_at(catalogue, id, view, base + Vector2(normal.x, normal.z) * off, reliefs, cut)
						if is_nan(ground):
							missing = missing or absf(off) < 1.0
						else:
							either.append(ground)
					# And 0.6 off it on the diagonals (round 6): where two sides' lines meet, the floor lies only that way.
					for off: Vector2 in [Vector2(0.6, 0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(-0.6, -0.6)]:
						var ground: float = ground_at(catalogue, id, view, base + off, reliefs, cut)
						if not is_nan(ground):
							either.append(ground)
					# A cliff side (round 9) stands back from the cell's line, in the upper room's cell: its foot is on
					# the lower room's floor, across the cell's line from where its top stands.
					if bool(holder.get_meta("face_cliffed", false)) and not either.is_empty():
						var on_line: Vector3 = read_at + normal * (8.0 - read_at.dot(normal))
						var line_base := Vector2(on_line.x, on_line.z).clamp(Vector2(-7.9, -7.9), Vector2(7.9, 7.9))
						for off: float in [-3.2, -1.8, -0.6, 0.6, 1.8, 3.2]:
							var ground: float = ground_at(catalogue, id, view, line_base + Vector2(normal.x, normal.z) * off, reliefs, cut)
							if not is_nan(ground):
								either.append(ground)
					uppers.append(NAN if missing or either.is_empty() else float(either.max()))
					lowers.append(NAN if missing or either.is_empty() else float(either.min()))
				var over: float = 0.0
				var under: float = 0.0
				# Its ribs (round 6), and which of them lean on nothing.
				var rib_points: PackedVector3Array = holder.get_meta("face_ribs", PackedVector3Array())
				for rib: Vector3 in rib_points:
					var leans: bool = false
					for reach: float in [0.0, 1.25, 2.5]:
						for k: int in range(8 if reach > 0.0 else 1):
							var probe: Vector2 = Vector2(rib.x, rib.z) + Vector2.from_angle(k * TAU / 8.0) * reach
							var ground: float = ground_at(catalogue, id, view, probe.clamp(Vector2(-23.99, -23.99), Vector2(23.99, 23.99)), reliefs, cut)
							leans = leans or (not is_nan(ground) and ground >= rib.y - 2.5)
					if not leans:
						free_ribs.append({"room": id, "name": str((catalogue.rooms[id] as Dictionary).get("name", "")), "at": [cell.x, cell.y], "side": side, "top": snappedf(rib.y, 0.01), "inside": inside})
				var lows: Dictionary = {}
				var highs: Dictionary = {}
				var vertices := PackedVector3Array()
				# Its triangles, three points each: a slab's mesh is indexed, a cliff's is not (round 6's measures).
				var threes := PackedVector3Array()
				if rock != null and rock.mesh != null and rock.mesh.get_surface_count() > 0:
					vertices = rock.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					threes = in_threes(rock.mesh)
				var to_view: Transform3D = view.global_transform.affine_inverse() * rock.global_transform if rock != null else Transform3D.IDENTITY
				triangles += vertices.size() / 3
				true_triangles += threes.size() / 3
				# Which triangles are a rib's (the holder says: a cliff's mesh is not indexed).
				var of_rib: Dictionary = {}
				var rib_spans: PackedInt32Array = holder.get_meta("face_rib_triangles", PackedInt32Array())
				for k: int in range(0, rib_spans.size() - 1, 2):
					for triangle: int in range(rib_spans[k], rib_spans[k] + rib_spans[k + 1]):
						of_rib[triangle] = true
				var counted_vertex: int = 0
				# The face's foot and rim at each of its points, on its lower side (round 6: the fans).
				var feet: Dictionary = {}
				var rims: Dictionary = {}
				# Round 9: the lowest point of the mesh in each unit along the side, [height, where along the side, how
				# far across the cell's line]: its foot line in plan. (Its top line is where the holder says it stands.)
				var foot_of: Dictionary = {}
				for vertex: Vector3 in vertices:
					var at: Vector3 = to_view * vertex
					# The nearest of the face's own points along the side.
					var i: int = 0
					for j: int in range(1, 17):
						if absf(line[j].dot(tangent) - at.dot(tangent)) < absf(line[i].dot(tangent) - at.dot(tangent)) - 0.001:
							i = j
					if not of_rib.has(counted_vertex / 3):
						var unit: int = clampi(roundi(at.dot(tangent)), -8, 8)
						if not foot_of.has(unit) or at.y < float(foot_of[unit][0]):
							foot_of[unit] = [at.y, at.dot(tangent), at.dot(normal) - 8.0]
						# On either side of the point: the face stands on its lower side, the shelf or the shoulder
						# behind its rim on the other.
						var which: int = i * 2 + (1 if (at - line[i]).dot(normal) >= 0.0 else 0)
						feet[which] = minf(float(feet.get(which, INF)), at.y)
						rims[which] = maxf(float(rims.get(which, -INF)), at.y)
					if is_nan(uppers[i]):
						counted_vertex += 1
						continue
					if of_rib.has(counted_vertex / 3):
						counted_vertex += 1
						continue
					counted_vertex += 1
					var here: float = ground_at(catalogue, id, view, Vector2(at.x, at.z).clamp(Vector2(-23.99, -23.99), Vector2(23.99, 23.99)), reliefs, cut)
					if is_nan(here):
						continue
					# Over the highest ground drawn beside where it stands, and over the surface under the point itself:
					# a blade. Under the lowest of them: the face goes on down under the ground.
					over = maxf(over, at.y - maxf(uppers[i], here))
					under = maxf(under, minf(lowers[i], here) - at.y)
					lows[i] = minf(float(lows.get(i, INF)), at.y)
					highs[i] = maxf(float(highs.get(i, -INF)), at.y)
				var bad: String = "free" if over > FREE else ""
				if under > FREE:
					bad = "hanging" if bad.is_empty() else "free and hanging"
				# Round 6: its fans, and the steep edges it ends at with air beside them (met or not: after every room).
				var in_view := PackedVector3Array()
				for vertex: Vector3 in threes:
					in_view.append(to_view * vertex)
				# A fan: from one of its points to the next, a unit along, the face's height changes by more than FAN_HIGH.
				var fan_count: int = 0
				for i: int in range(16):
					var apart: float = absf(line[i + 1].dot(tangent) - line[i].dot(tangent))
					# How high the face is at each of the two: the taller of what stands on either side of the point.
					var highs_of: Array[float] = []
					for point: int in [i, i + 1]:
						var tall: float = -1.0
						for which: int in [point * 2, point * 2 + 1]:
							if feet.has(which):
								tall = maxf(tall, float(rims[which]) - float(feet[which]))
						highs_of.append(tall)
					if highs_of[0] >= 0.0 and highs_of[1] >= 0.0 and apart >= 0.5 and absf(highs_of[0] - highs_of[1]) / maxf(apart, 1.0) > FaceMeasure.FAN_HIGH:
						fan_count += 1
						if id in dump:
							print("   a fan between its points %d and %d: %.2f high and %.2f high" % [i, i + 1, highs_of[0], highs_of[1]])
				var twin: String = "%s:%d:%s" % [id, side, holder.name]
				if not str(step.get("room", "")).is_empty():
					twin = "pair:%d:%d:%d" % [roundi((cell.x * 16.0 + plane.x) * 10.0), roundi((-cell.y * 16.0 + plane.z) * 10.0), side % 2]
				rocks.append(rock_row(catalogue, id, view, in_view, twin, reliefs, cut, cover, {"room": id,
					"name": str((catalogue.rooms[id] as Dictionary).get("name", "")), "at": [cell.x, cell.y], "side": side, "kind": kind, "look": look,
					"inside": inside, "fans": fan_count, "hollow": holder.get_meta("face_hollows", Vector2i.ZERO) != Vector2i.ZERO},
					holder.get_meta("face_ribs", PackedVector3Array()) as PackedVector3Array))
				if kind == "between rooms" and look != "slab" and absf(float(holder.get_meta("face_rise", 0.0))) > SKY_LEAST:
					# Its rim at each of its points: the highest of the mesh there, either side of the point, in the world.
					var sky := PackedVector2Array()
					for i: int in range(17):
						var top: float = maxf(float(rims.get(i * 2, -INF)), float(rims.get(i * 2 + 1, -INF)))
						if top > -INF:
							sky.append(Vector2((-cell.y * Grid.SIZE + line[i].z) if side % 2 == 0 else (cell.x * Grid.SIZE + line[i].x), layout.ground.room_floor(id) + top))
					skylines[twin] = {"line": "%s:%d" % ["v" if side % 2 == 0 else "h", roundi(((cell.x * Grid.SIZE + plane.x) if side % 2 == 0 else (-cell.y * Grid.SIZE + plane.z)) * 10.0)],
						"from": (-cell.y if side % 2 == 0 else cell.x) * Grid.SIZE - Grid.SIZE / 2.0, "sky": sky, "gap": absf(float(holder.get_meta("face_rise", 0.0))),
						"inside": inside, "at": [cell.x, cell.y], "side": side}
				if kind == "between rooms" and look != "slab":
					# Round 9. Its top line (where the holder says it stands) and its foot line (the mesh's lowest point
					# in each unit along the side), on the map: x along the row, y across it, the same from both rooms.
					var along_from: float = (-cell.y if side % 2 == 0 else cell.x) * Grid.SIZE
					var across_from: float = (cell.x if side % 2 == 0 else -cell.y) * Grid.SIZE
					var along_axis := Vector3(0.0, 0.0, 1.0) if side % 2 == 0 else Vector3(1.0, 0.0, 0.0)
					var across_axis := Vector3(1.0, 0.0, 0.0) if side % 2 == 0 else Vector3(0.0, 0.0, 1.0)
					var top_line := PackedVector2Array()
					var foot_line := PackedVector2Array()
					for i: int in range(17):
						top_line.append(Vector2(along_from + line[i].dot(along_axis), across_from + line[i].dot(across_axis)))
					for unit: int in foot_of:
						var low_point: Vector3 = tangent * float(foot_of[unit][1]) + normal * (float(foot_of[unit][2]) + 8.0)
						foot_line.append(Vector2(along_from + low_point.dot(along_axis), across_from + low_point.dot(across_axis)))
					outlines[twin] = {"line": "%s:%d" % ["v" if side % 2 == 0 else "h", roundi(((cell.x * Grid.SIZE + plane.x) if side % 2 == 0 else (-cell.y * Grid.SIZE + plane.z)) * 10.0)],
						"from": along_from - Grid.SIZE / 2.0, "top": top_line, "foot": foot_line, "gap": absf(float(holder.get_meta("face_rise", 0.0))),
						"inside": inside, "at": [cell.x, cell.y], "side": side, "cliffed": bool(holder.get_meta("face_cliffed", false))}
					if absf(float(holder.get_meta("face_rise", 0.0))) > SKY_LEAST:
						# How much of a tall face's area lies on the cell's plane.
						var area: float = 0.0
						var on_plane: float = 0.0
						for k: int in range(0, in_view.size() - 2, 3):
							var size_of: float = (in_view[k + 1] - in_view[k]).cross(in_view[k + 2] - in_view[k]).length() * 0.5
							area += size_of
							if absf(in_view[k].dot(normal) - 8.0) <= PLANE_NEAR and absf(in_view[k + 1].dot(normal) - 8.0) <= PLANE_NEAR \
									and absf(in_view[k + 2].dot(normal) - 8.0) <= PLANE_NEAR:
								on_plane += size_of
						planes[twin] = {"area": area, "on_plane": on_plane, "inside": inside, "at": [cell.x, cell.y], "side": side,
							"gap": absf(float(holder.get_meta("face_rise", 0.0)))}
				rib_count += (holder.get_meta("face_ribs", PackedVector3Array()) as PackedVector3Array).size()
				# Round 10: how each cliff side ends (GroundEdges.cliff_end(); each pair is counted from both its rooms).
				if holder.has_meta("face_ends"):
					var kinds: Vector2i = holder.get_meta("face_ends")
					for end: int in range(2):
						var end_name: String = END_NAMES[clampi(kinds[end], 0, END_NAMES.size() - 1)]
						end_counts[end_name] = int(end_counts.get(end_name, 0)) + 1
						if inside:
							end_counts_inside[end_name] = int(end_counts_inside.get(end_name, 0)) + 1
				# Round 10: why each rib stands, by the kind of face (MapRoomView.build_cliff()'s `face_rib_reasons`).
				for reason: String in holder.get_meta("face_rib_reasons", PackedStringArray()) as PackedStringArray:
					var named: String = "%s, %s" % [reason, "between rooms" if kind == "between rooms" else "against the land"]
					rib_reasons[named] = int(rib_reasons.get(named, 0)) + 1
					if inside:
						rib_reasons_inside[named] = int(rib_reasons_inside.get(named, 0)) + 1
				for where: String in wheres:
					var by: Dictionary = counts.get_or_add(where, {}).get_or_add(kind + ", " + look, {"faces": 0, "free": 0, "hanging": 0, "free over 1": 0, "hanging over 1": 0, "fans": 0, "unmet": 0})
					by["faces"] = int(by["faces"]) + 1
					if fan_count > 0:
						by["fans"] = int(by["fans"]) + 1
					if over > FREE:
						by["free"] = int(by["free"]) + 1
					if under > FREE:
						by["hanging"] = int(by["hanging"]) + 1
					if over > 1.0:
						by["free over 1"] = int(by["free over 1"]) + 1
					if under > 1.0:
						by["hanging over 1"] = int(by["hanging over 1"]) + 1
				var size: Vector3 = (to_view * rock.get_aabb()).size if rock != null and rock.mesh != null else Vector3.ZERO
				if not bad.is_empty():
					worst.append({"room": id, "name": str((catalogue.rooms[id] as Dictionary).get("name", "")), "at": [cell.x, cell.y], "side": side, "kind": kind,
						"look": look, "rise": snappedf(float(holder.get_meta("face_rise", 0.0)), 0.01), "over": snappedf(over, 0.01),
						"under": snappedf(under, 0.01), "mesh_height": snappedf(size.y, 0.01), "inside": inside, "what": bad})
				if id in dump:
					print("room %s (%d, %d) %s side %d: %s, %s, rise %.2f, step ground %.2f; mesh %.1f high, %d triangles; over %.2f, under %.2f; fans %d" % [
						id, cell.x, cell.y, (catalogue.rooms[id] as Dictionary).get("name", ""), side, kind, look, float(holder.get_meta("face_rise", 0.0)),
						float(step.get("ground", 0.0)), size.y, vertices.size() / 3, over, under, fan_count])
					print("   where the floor gives way to the land: this room's %s; the room's across %s; as the face was told %s" % [cut, spans_of.get(str(step.get("room", "")), []), step.get("spans", [])])
					# What the face itself reads there (RoomFaces.face_grounds()).
					var read: Array = []
					view._catalogue = catalogue
					read = RoomFaces.face_grounds(view, side, plane, step, float(step.get("ground", step.get("rise", 0.0))))
					view._catalogue = null
					for i: int in range(17):
						print("   along %3d  at %6.2f %6.2f  in from the line %5.2f  higher ground %7.2f  lower %7.2f  mesh %7.2f .. %7.2f%s" % [i - 8,
							line[i].x, line[i].z, 8.0 - line[i].dot(normal), uppers[i], lowers[i], float(lows.get(i, NAN)), float(highs.get(i, NAN)),
							"   the face reads: this room's %7.2f, across %7.2f" % [read[0][i], read[1][i]] if read.size() > 2 else ""])
			# A side the floor gives way to the land along with NO face: how far apart floor and land are along that
			# line (the floor's lip over the land, or the land's over the floor).
			if not any_face and side_cut(cut, side):
				view._catalogue = catalogue
				var grounds: Array = RoomFaces.face_grounds(view, side, plane, {"room": "", "sampled": true, "spans_own": cut}, 0.0)
				view._catalogue = null
				var lip: float = 0.0
				for i: int in range(17):
					lip = maxf(lip, absf(float(grounds[1][i]) - float(grounds[0][i])))
				if lip > 1.0:
					open_lips.append({"room": id, "name": str((catalogue.rooms[id] as Dictionary).get("name", "")), "at": [cell.x, cell.y], "side": side,
						"apart": snappedf(lip, 0.01), "inside": inside})
				for where: String in wheres:
					var by: Dictionary = lips.get_or_add(where, {"sides": 0, "over 1": 0, "over 2": 0, "over 5": 0})
					by["sides"] = int(by["sides"]) + 1
					for limit: int in [1, 2, 5]:
						if lip > limit:
							by["over %d" % limit] = int(by["over %d" % limit]) + 1
				if id in dump:
					print("room %s (%d, %d) side %d: no face; floor and land up to %.2f apart along the floor's edge" % [id, cell.x, cell.y, side, lip])
		# The lips round its corners (MapRoomView.build_corner_lips()): counted apart, and rock like the rest.
		for child: Node in RoomGroundFrame.ground_node(view).get_children():
			var lip_rock: MeshInstance3D = child.get_node_or_null("Rock") as MeshInstance3D if str(child.name).begins_with("CornerLip") or str(child.name).begins_with("CornerMass") else null
			if lip_rock == null or lip_rock.mesh == null or lip_rock.mesh.get_surface_count() == 0:
				continue
			var lip_to_view: Transform3D = view.global_transform.affine_inverse() * lip_rock.global_transform
			var lip_points := PackedVector3Array()
			for vertex: Vector3 in in_threes(lip_rock.mesh):
				lip_points.append(lip_to_view * vertex)
			# Round 10: a cliff's rounded corner (MapRoomView.build_corner_masses()) is counted with them, and apart.
			var mass: bool = str(child.name).begins_with("CornerMass")
			corner_lips["masses" if mass else "lips"] = int(corner_lips.get("masses" if mass else "lips", 0)) + 1
			corner_lips["triangles"] = int(corner_lips["triangles"]) + lip_points.size() / 3
			if mass and inside:
				corner_lips["masses in the box"] = int(corner_lips.get("masses in the box", 0)) + 1
			rocks.append(rock_row(catalogue, id, view, lip_points, "%s:%s" % [id, child.name], reliefs, cut, cover, {"room": id,
				"name": str((catalogue.rooms[id] as Dictionary).get("name", "")), "at": [cell.x, cell.y], "side": -1, "kind": "a corner mass" if mass else "a corner lip", "look": "lip",
				"inside": inside, "fans": 0}))
		# Round 9: what the room's dressing planted where a cliff side's floor is cut away, or under a cliff's foot.
		if has_cliffs:
			var facts: Array = RoomFaces.cliff_facts(view, catalogue)
			var cliff_sides: Vector4 = facts[0]
			if cliff_sides != Vector4.ZERO:
				planted["rooms"] = int(planted["rooms"]) + 1
				var cliff_cut: Array = [[], [], [], []]
				for side: int in range(4):
					cliff_cut.append((facts[1] as Array)[side] if cliff_sides[side] > 0.5 else [])
				# The toes of the cliffs whose foot lies on this room's floor, by side.
				var toes_by_side: Dictionary = {}
				for side: int in range(mini(4, view.wall_groups.size())):
					if cliff_sides[side] > -0.5:
						continue
					for holder: Node in RoomGroundFrame.ground_pieces(view, side):
						if holder.has_meta("face_toes"):
							toes_by_side[side] = holder.get_meta("face_toes")
				for child: Node in view.get_children():
					if not child is MultiMeshInstance3D or not BatchPoses.has(child) or str(child.name).begins_with("Terrain_skirt_"):
						continue
					for pose: Transform3D in BatchPoses.of(child):
						planted["placements"] = int(planted["placements"]) + 1
						var local := Vector2(pose.origin.x, pose.origin.z)
						var bad: String = ""
						if float(edges_script.call("floor_gap", cliff_cut, local, Vector2(cell.x * Grid.SIZE + local.x, -cell.y * Grid.SIZE + local.y))) < 0.0:
							bad = "in the cut"
						for side: int in toes_by_side:
							var side_normal: Vector3 = view.normals[side]
							var side_tangent := Vector3(-side_normal.z, 0.0, side_normal.x)
							var nearest: float = INF
							var toe_out: float = 0.0
							for toe: Vector3 in toes_by_side[side] as PackedVector3Array:
								var apart: float = absf(toe.dot(side_tangent) - pose.origin.dot(side_tangent))
								if apart < nearest:
									nearest = apart
									toe_out = 8.0 - toe.dot(side_normal)
							if nearest < 1.5 and 8.0 - pose.origin.dot(side_normal) < toe_out:
								bad = "under the foot"
						if not bad.is_empty():
							planted[bad] = int(planted[bad]) + 1
							planted_rows.append({"room": id, "at": [cell.x, cell.y], "what": str(child.name), "where": bad, "local": [snappedf(local.x, 0.01), snappedf(local.y, 0.01)], "inside": inside})
				# The room's people: the places of the crowd's lattice clear of what stands on the floor (PropSlots.occupied(),
				# which lists the cliff's bands since S2) that lie where the floor is cut away or under a cliff's foot.
				if has_clear:
					var occupants := RoomOccupants.new()
					root.add_child(occupants)
					var taken: Array[Vector3] = []
					for spot: Vector3 in PropSlots.occupied(view):
						taken.append(spot)
					occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2(-8.0, -8.0, 16.0, 16.0), taken)
					for place: Vector3 in RoomOccupantsFloor.floor_lattice(occupants):
						if not RoomOccupantsFloor.clear_floor(occupants, place):
							continue
						planted["places"] = int(planted.get("places", 0)) + 1
						var at_place := Vector2(place.x, place.z)
						if not bool(edges_script.call("cliff_clear", cliff_sides, facts[1], at_place, Vector2(cell.x * Grid.SIZE + at_place.x, -cell.y * Grid.SIZE + at_place.y), -keep)):
							planted["places in a cut or under a foot"] = int(planted.get("places in a cut or under a foot", 0)) + 1
							if inside:
								planted["of them in the box"] = int(planted.get("of them in the box", 0)) + 1
					root.remove_child(occupants)
					occupants.free()
		root.remove_child(view)
		view.free()
	# Round 6: which rocks end at an edge nothing stands against.
	var unmet_rows: Array[Dictionary] = []
	var fan_rows: Array[Dictionary] = []
	var unmet_lips: Dictionary = {"everywhere": 0, "inside the box": 0}
	var unmet_slabs: int = 0
	for row: Dictionary in rocks:
		var open: float = FaceMeasure.unmet(cover, str(row["group"]), row["edges"], row["ribs"])
		var listed: Dictionary = row["row"]
		listed["open"] = snappedf(open, 0.01)
		if int(listed["fans"]) > 0:
			fan_rows.append(listed)
		if id_dumped(dump, listed):
			print("room %s side %d (%s, %s): %.2f of steep ending edges with air beside them unmet, of %d such edges" % [listed["room"], listed["side"], listed["kind"], listed["look"], open, (row["edges"] as Array).size()])
			# The unmet ones, in the room's own frame.
			var cell_of_row: Vector3i = layout.cell_of(str(listed["room"]))
			var origin_of_row := Vector3(cell_of_row.x * Grid.SIZE, layout.ground.room_floor(str(listed["room"])), -cell_of_row.y * Grid.SIZE)
			var shown: int = 0
			for edge: PackedVector3Array in row["edges"]:
				if shown < 8 and FaceMeasure.unmet(cover, str(row["group"]), [edge], row["ribs"]) > 0.0:
					print("   unmet: %s to %s" % [(edge[0] - origin_of_row).snappedf(0.01), (edge[1] - origin_of_row).snappedf(0.01)])
					shown += 1
		if open <= FaceMeasure.OPEN_LEAST:
			continue
		# A slab stands in a built wall, in a cave's, or under a stair or a ledge, which close its ends: counted apart.
		if str(listed["look"]) == "slab":
			unmet_slabs += 1
			continue
		unmet_rows.append(listed)
		for where: String in (["everywhere", "inside the box"] if bool(listed["inside"]) else ["everywhere"]):
			if str(listed["kind"]).begins_with("a corner"):
				unmet_lips[where] = int(unmet_lips[where]) + 1
			else:
				var by: Dictionary = counts[where][str(listed["kind"]) + ", " + str(listed["look"])]
				by["unmet"] = int(by["unmet"]) + 1
	unmet_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["open"]) > float(b["open"]))
	worst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return maxf(a["over"], a["under"]) > maxf(b["over"], b["under"]))
	if all:
		print("the faces' meshes against the ground (%d rooms built, %d triangles): free = more than %.1f over the ground behind the top; hanging = more than %.1f under the ground at the foot" % [built, triangles, FREE, FREE])
		for where: String in counts:
			print(where)
			var sums: Dictionary = {"faces": 0, "free": 0, "hanging": 0, "free over 1": 0, "hanging over 1": 0, "fans": 0, "unmet": 0}
			for kind: String in counts[where]:
				var by: Dictionary = counts[where][kind]
				print("  %-34s faces: %d  free: %d  hanging: %d  (over 1: %d free, %d hanging)  fans: %d  unmet ends: %d" % [kind, by["faces"], by["free"], by["hanging"], by["free over 1"], by["hanging over 1"], by["fans"], by["unmet"]])
				for key: String in sums:
					sums[key] = int(sums[key]) + int(by[key])
			print("  %-34s faces: %d  free: %d  hanging: %d  (over 1: %d free, %d hanging)  fans: %d  unmet ends: %d" % ["ALL", sums["faces"], sums["free"], sums["hanging"], sums["free over 1"], sums["hanging over 1"], sums["fans"], sums["unmet"]])
			print("  corner lips with an unmet end: %d" % int(unmet_lips[where]))
			if lips.has(where):
				print("  sides the floor gives way to the land along, with no face: %d; floor and land over 1 apart there: %d, over 2: %d, over 5: %d" % [
					lips[where]["sides"], lips[where]["over 1"], lips[where]["over 2"], lips[where]["over 5"]])
		for row: Dictionary in worst.slice(0, 25):
			print("  %s" % JSON.stringify(row))
		print("the lips' rooms, by why they do not ease their edge to the land: %s" % [lip_causes])
		print("triangles, an indexed slab's counted in full (the count above takes its points in threes, as round 5's did): %d" % true_triangles)
		print("corner lips: %d, corner masses: %d (in the box %d), %d triangles (not in the faces' count); ribs where a face breaks: %d, of them leaning on nothing: %d" % [corner_lips["lips"], int(corner_lips.get("masses", 0)), int(corner_lips.get("masses in the box", 0)), corner_lips["triangles"], rib_count, free_ribs.size()])
		for row: Dictionary in free_ribs.slice(0, 10):
			print("  %s" % JSON.stringify(row))
		print("the ribs by why they stand: %s; inside the box: %s" % [rib_reasons, rib_reasons_inside])
		print("the cliff sides' ends by how the rock ends there (each pair from both rooms): %s; inside the box: %s" % [end_counts, end_counts_inside])
		print("faces with a fan (the face's height changes by more than %.0f from one of its points to the next, a unit along): %d" % [FaceMeasure.FAN_HIGH, fan_rows.size()])
		for row: Dictionary in fan_rows.slice(0, 15):
			print("  %s" % JSON.stringify(row))
		print("crags, cliffs and lips with an unmet end (over %.1f of steep ending edges with air beside them and no rock within %.1f): %d; slabs, not counted: %d" % [FaceMeasure.OPEN_LEAST, FaceMeasure.MEET + FaceMeasure.CELL, unmet_rows.size(), unmet_slabs])
		for row: Dictionary in unmet_rows.slice(0, 25):
			print("  %s" % JSON.stringify(row))
		# Round 10: the free plumb edges that read as a pillar's or a wall's end -- more than TALL_OPEN of open edge.
		var tall_open: int = 0
		var tall_open_inside: int = 0
		for row: Dictionary in unmet_rows:
			if float(row["open"]) > TALL_OPEN:
				tall_open += 1
				tall_open_inside += 1 if bool(row["inside"]) else 0
		print("of them with more than %.0f of open edge (a free vertical edge): %d, inside the box %d" % [TALL_OPEN, tall_open, tall_open_inside])
		# Round 10: a face that ends in a HOLLOW (two faces of one lower room cross at its corner, each behind the other;
		# MapRoomView's `face_hollows`) has no rib there: its end is counted here where the other face stands more
		# than the measure's unit from it, though it stands behind that face. Counted apart.
		var in_hollows: int = 0
		var in_hollows_inside: int = 0
		for row: Dictionary in unmet_rows:
			if bool(row.get("hollow", false)):
				in_hollows += 1
				in_hollows_inside += 1 if bool(row["inside"]) else 0
		print("of them faces that end in a hollow, behind the next side's face: %d, inside the box %d; the others: %d, inside the box %d" % [
			in_hollows, in_hollows_inside, unmet_rows.size() - in_hollows, unmet_rows.filter(func(row: Dictionary) -> bool: return bool(row["inside"])).size() - in_hollows_inside])
	var sky_rows: Array[Dictionary] = skyline_rows(skylines)
	if all:
		for where: String in ["everywhere", "inside the box"]:
			var of_where: Array[Dictionary] = sky_rows.filter(func(row: Dictionary) -> bool: return where == "everywhere" or bool(row["inside"]))
			var ranged: int = 0
			var broken: int = 0
			var ranges: Array[float] = []
			var levels: Array[float] = []
			for row: Dictionary in of_where:
				ranged += 1 if float(row["range"]) >= float(row["range_wanted"]) else 0
				broken += 1 if float(row["level"]) < SKY_STRETCH else 0
				ranges.append(float(row["range"]))
				levels.append(float(row["level"]))
			ranges.sort()
			levels.sort()
			print("the skylines of the rows of cliffs between rooms over %.0f, %s: %d rows; the rim ranges as wanted (at least %.0f and %.2f of the height) in %d, median range %.2f; the longest stretch level within %.1f is under %.0f in %d, median %.1f, the longest %.1f" % [
				SKY_LEAST, where, of_where.size(), SKY_RANGE.x, SKY_RANGE.y, ranged, ranges[ranges.size() / 2] if not ranges.is_empty() else 0.0, SKY_LEVEL, SKY_STRETCH, broken,
				levels[levels.size() / 2] if not levels.is_empty() else 0.0, levels[-1] if not levels.is_empty() else 0.0])
		for row: Dictionary in sky_rows:
			if bool(row["inside"]) and int(row["cells"]) >= 3:
				print("  %s" % JSON.stringify(row))
	# Round 9: no straight lines.
	var line_rows: Array[Dictionary] = outline_rows(outlines)
	var plane_rows: Array[Dictionary] = []
	for key: String in planes:
		var of: Dictionary = planes[key]
		plane_rows.append({"at": of["at"], "side": of["side"], "gap": snappedf(float(of["gap"]), 0.1), "inside": of["inside"],
			"area": snappedf(float(of["area"]), 0.1), "on_plane": snappedf(float(of["on_plane"]) / maxf(float(of["area"]), 0.001), 0.001)})
	plane_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["on_plane"]) > float(b["on_plane"]))
	if all:
		for where: String in ["everywhere", "inside the box"]:
			var of_where: Array[Dictionary] = line_rows.filter(func(row: Dictionary) -> bool: return where == "everywhere" or bool(row["inside"]))
			var tops: Array[float] = []
			var feet_runs: Array[float] = []
			var tops_short: int = 0
			var feet_short: int = 0
			var cut_rows: int = 0
			for row: Dictionary in of_where:
				tops.append(float(row["top_run"]))
				feet_runs.append(float(row["foot_run"]))
				tops_short += 1 if float(row["top_run"]) < RUN_MOST else 0
				feet_short += 1 if float(row["foot_run"]) < RUN_MOST else 0
				cut_rows += 1 if int(row["cliffed"]) == int(row["cells"]) else 0
			tops.sort()
			feet_runs.sort()
			print("no straight lines, the rows of crags and cliffs between rooms, %s: %d rows (%d of cliff sides throughout); the TOP line's longest run within %.1f of a line along the cells' is under %.0f in %d, median %.1f, the longest %.1f; the FOOT line's in %d, median %.1f, the longest %.1f" % [
				where, of_where.size(), cut_rows, RUN_WITHIN, RUN_MOST, tops_short, tops[tops.size() / 2] if not tops.is_empty() else 0.0, tops[-1] if not tops.is_empty() else 0.0,
				feet_short, feet_runs[feet_runs.size() / 2] if not feet_runs.is_empty() else 0.0, feet_runs[-1] if not feet_runs.is_empty() else 0.0])
			var tall: Array[Dictionary] = plane_rows.filter(func(row: Dictionary) -> bool: return where == "everywhere" or bool(row["inside"]))
			var area_sum: float = 0.0
			var plane_sum: float = 0.0
			var over_share: int = 0
			for row: Dictionary in tall:
				area_sum += float(row["area"])
				plane_sum += float(row["area"]) * float(row["on_plane"])
				over_share += 1 if float(row["on_plane"]) >= PLANE_SHARE else 0
			print("  the faces between rooms over %.0f, %s: %d; of their meshes' area %.1f %% lies within %.1f of the cell's plane; faces with %.0f %% or more of it there: %d" % [
				SKY_LEAST, where, tall.size(), 100.0 * plane_sum / maxf(area_sum, 0.001), PLANE_NEAR, 100.0 * PLANE_SHARE, over_share])
		for row: Dictionary in line_rows:
			if bool(row["inside"]) and int(row["cells"]) >= 3:
				print("  %s" % JSON.stringify(row))
		print("what the dressing planted in the rooms with a cliff side (%d rooms, %d pieces): in the cut of an upper floor %d, under a cliff's foot %d" % [
			planted["rooms"], planted["placements"], planted["in the cut"], planted["under the foot"]])
		print("the crowd's places in those rooms (the lattice's, clear of what stands on the floor): %d; in a cut or under a foot %d (in the box %d)" % [
			int(planted.get("places", 0)), int(planted.get("places in a cut or under a foot", 0)), int(planted.get("of them in the box", 0))])
		for row: Dictionary in planted_rows.slice(0, 12):
			print("  %s" % JSON.stringify(row))
	return {"counts": counts, "worst": worst, "lips": lips, "open_lips": open_lips, "corner_lips": corner_lips, "fans": fan_rows, "unmet": unmet_rows,
		"ribs": rib_count, "rib_reasons": rib_reasons, "rib_reasons_inside": rib_reasons_inside, "ends": end_counts, "ends_inside": end_counts_inside, "free_ribs": free_ribs, "lip_causes": lip_causes, "skyline": sky_rows, "lines": line_rows, "planes": plane_rows,
		"planted": planted, "planted_rows": planted_rows}

## Round 9: the rows of crags and cliffs between rooms (`outlines`: every face's top and foot line on the map, by the
## pair's key) -- the faces along one line, one cell after the next -- each with the longest run of its top line and of
## its foot line that keeps within RUN_WITHIN of one line parallel to the cells', and how many of its faces are cliff
## sides.
static func outline_rows(outlines: Dictionary) -> Array[Dictionary]:
	var by_line: Dictionary = {}
	for key: String in outlines:
		(by_line.get_or_add(str(outlines[key]["line"]), []) as Array).append(outlines[key])
	var rows: Array[Dictionary] = []
	for line: String in by_line:
		var faces: Array = by_line[line]
		faces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
		var start: int = 0
		for index: int in range(1, faces.size() + 1):
			if index < faces.size() and absf(float(faces[index]["from"]) - float(faces[index - 1]["from"]) - Grid.SIZE) < 0.01:
				continue
			var top: Array[Vector2] = []
			var foot: Array[Vector2] = []
			var gap: float = 0.0
			var inside: bool = false
			var cliffed: int = 0
			for k: int in range(start, index):
				for point: Vector2 in faces[k]["top"] as PackedVector2Array:
					top.append(point)
				for point: Vector2 in faces[k]["foot"] as PackedVector2Array:
					foot.append(point)
				gap = maxf(gap, float(faces[k]["gap"]))
				inside = inside or bool(faces[k]["inside"])
				cliffed += 1 if bool(faces[k]["cliffed"]) else 0
			rows.append({"line": line, "at": faces[start]["at"], "side": faces[start]["side"], "cells": index - start, "cliffed": cliffed,
				"height": snappedf(gap, 0.1), "top_run": snappedf(straight_run(top), 0.1), "foot_run": snappedf(straight_run(foot), 0.1), "inside": inside})
			start = index
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["cells"]) > int(b["cells"]) or (int(a["cells"]) == int(b["cells"]) and str(a["line"]) < str(b["line"])))
	return rows

## The longest run of a line in plan (`points`: x along the row, y across it) that keeps within RUN_WITHIN of one line
## along the row.
static func straight_run(points: Array[Vector2]) -> float:
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var longest: float = 0.0
	var start: int = 0
	for end: int in range(points.size()):
		while start < end:
			var low: float = INF
			var high: float = -INF
			for k: int in range(start, end + 1):
				low = minf(low, points[k].y)
				high = maxf(high, points[k].y)
			if high - low <= 2.0 * RUN_WITHIN + 0.0001:
				break
			start += 1
		longest = maxf(longest, points[end].x - points[start].x)
	return longest

## Round 8: the rows of cliffs (`skylines`: every face's rim by its pair's key, measure_meshes()) -- the faces along
## one line, one cell after the next -- each with how far its rim's height ranges, what was wanted of it, and its
## longest stretch level within SKY_LEVEL.
static func skyline_rows(skylines: Dictionary) -> Array[Dictionary]:
	var by_line: Dictionary = {}
	for key: String in skylines:
		(by_line.get_or_add(str(skylines[key]["line"]), []) as Array).append(skylines[key])
	var rows: Array[Dictionary] = []
	for line: String in by_line:
		var faces: Array = by_line[line]
		faces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
		var start: int = 0
		for index: int in range(1, faces.size() + 1):
			if index < faces.size() and absf(float(faces[index]["from"]) - float(faces[index - 1]["from"]) - Grid.SIZE) < 0.01:
				continue
			# One row: the faces start to index - 1.
			var points: Array[Vector2] = []
			var gap: float = 0.0
			var inside: bool = false
			for k: int in range(start, index):
				for point: Vector2 in faces[k]["sky"] as PackedVector2Array:
					points.append(point)
				gap += float(faces[k]["gap"])
				inside = inside or bool(faces[k]["inside"])
			gap /= float(index - start)
			points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
			var lowest: float = INF
			var highest: float = -INF
			for point: Vector2 in points:
				lowest = minf(lowest, point.y)
				highest = maxf(highest, point.y)
			var level: float = 0.0
			for i: int in range(points.size()):
				var low: float = points[i].y
				var high: float = points[i].y
				for j: int in range(i + 1, points.size()):
					low = minf(low, points[j].y)
					high = maxf(high, points[j].y)
					if high - low > SKY_LEVEL:
						break
					level = maxf(level, points[j].x - points[i].x)
			rows.append({"line": line, "at": faces[start]["at"], "side": faces[start]["side"], "cells": index - start, "height": snappedf(gap, 0.1),
				"range": snappedf(highest - lowest, 0.01), "range_wanted": snappedf(maxf(SKY_RANGE.x, SKY_RANGE.y * gap), 0.01), "level": snappedf(level, 0.1), "inside": inside})
			start = index
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["cells"]) > int(b["cells"]) or (int(a["cells"]) == int(b["cells"]) and str(a["line"]) < str(b["line"])))
	return rows

## A mesh's triangles as points in threes, whether it is indexed or not.
static func in_threes(mesh: Mesh) -> PackedVector3Array:
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX] == null or (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		return points
	var result := PackedVector3Array()
	for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		result.append(points[index])
	return result

## Why a room with a lip does not ease its edge to the land (TerrainFacts.eases(), whose tests these are, in its
## order): "eases" where it does and floor and land stand apart all the same.
static func lip_cause(catalogue: MapCatalogue, id: String) -> String:
	var layout: MapLayout = catalogue.layout
	if TerrainFacts.eases(catalogue, id):
		# With a face on another side it eases alone (TerrainFacts.land_edge()): none of it near that side or a room.
		if not TerrainFacts.eases_whole(catalogue, id):
			return "eases alone (a face against the land on another side): near that side or a room"
		# It eases, and the easing fades out beside a room that does not on every side (TerrainFacts.land_edge()): which, and why.
		var beside: Dictionary = {}
		for dx: int in [-1, 0, 1]:
			for dy: int in [-1, 0, 1]:
				for near: Variant in catalogue.layout.rooms_at(MapLayout.WORLD, catalogue.layout.cell_of(id) + Vector3i(dx, dy, 0)):
					if str(near) != id and not TerrainFacts.eases_whole(catalogue, str(near)):
						# A room that eases alone is beside it for its face.
						beside["a face against the land on another side" if TerrainFacts.eases(catalogue, str(near)) else lip_cause(catalogue, str(near))] = true
		for cause: String in ["a face against the land on another side", "raised or sunk", "its terrain (water, a road in a town, ...)", "not one room of one whole cell", "under a bridge"]:
			if beside.has(cause):
				return "eases, beside a room that does not: " + cause
		return "eases, with no such room beside it"
	if not catalogue.field(id, "terrain", "FIELD") in TerrainFacts.EASE_TERRAINS:
		return "its terrain (water, a road in a town, ...)"
	var cell: Vector3i = layout.cell_of(id)
	if layout.realised(id) or not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(cell)) or layout.rooms_at(MapLayout.WORLD, cell).size() != 1:
		return "not one room of one whole cell"
	if not LayoutLand.under_bridge(layout, id).is_empty():
		return "under a bridge"
	if absf(layout.ground.raise_of(id)) > MapElevation.SAME:
		return "raised or sunk"
	return "a face against the land on another side"

static func id_dumped(dump: PackedStringArray, row: Dictionary) -> bool:
	return str(row["room"]) in dump

## Round 6: a rock's mesh (`points`, in its room's frame) goes into `cover` in the world's frame under `group` (the twin
## a room across builds has the same), and its row for the list of unmet ends: the steep edges it ENDS at
## (FaceMeasure.end_edges()) that have AIR beside them -- the surface drawn 0.4 off the edge's middle, on one side at
## least, lies under it; an edge under the ground on every side is not seen --, but those that lie ON the ground at
## both ends (within 0.7: the foot of the sheet, or its back on the upper ground, where the ground is steep).
func rock_row(catalogue: MapCatalogue, id: String, view: MapRoomView, points: PackedVector3Array, group: String, reliefs: Dictionary,
		cut: Array, cover: Dictionary, row: Dictionary, ribs: PackedVector3Array = PackedVector3Array()) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(id)
	var origin := Vector3(cell.x * Grid.SIZE, layout.ground.room_floor(id), -cell.y * Grid.SIZE)
	var in_world := PackedVector3Array()
	for point: Vector3 in points:
		in_world.append(point + origin)
	FaceMeasure.add_cover(cover, group, in_world)
	var edges: Array = []
	for edge: PackedVector3Array in FaceMeasure.end_edges(points):
		var middle: Vector3 = (edge[0] + edge[1]) * 0.5
		# An edge that lies on the ground at both its ends is the sheet's foot or its back on steep ground, no end.
		var lying: int = 0
		for corner: Vector3 in edge:
			# At the point, or 0.3 off it (on a cell's line the ground is the one side's or the other's).
			var lies: bool = false
			for off: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.0), Vector2(-0.3, 0.0), Vector2(0.0, 0.3), Vector2(0.0, -0.3)]:
				var under_it: float = ground_at(catalogue, id, view, (Vector2(corner.x, corner.z) + off).clamp(Vector2(-23.99, -23.99), Vector2(23.99, 23.99)), reliefs, cut)
				lies = lies or (not is_nan(under_it) and absf(corner.y - under_it) < 0.7)
			if lies:
				lying += 1
		if lying == 2:
			continue
		var aired: bool = false
		for nudge: Vector2 in [Vector2(0.4, 0.0), Vector2(-0.4, 0.0), Vector2(0.0, 0.4), Vector2(0.0, -0.4)]:
			var ground: float = ground_at(catalogue, id, view, (Vector2(middle.x, middle.z) + nudge).clamp(Vector2(-23.99, -23.99), Vector2(23.99, 23.99)), reliefs, cut)
			if not is_nan(ground) and ground < middle.y - 0.3:
				aired = true
		if aired:
			edges.append(PackedVector3Array([edge[0] + origin, edge[1] + origin]))
	var ribs_in_world := PackedVector3Array()
	for rib: Vector3 in ribs:
		ribs_in_world.append(rib + origin)
	return {"group": group, "edges": edges, "row": row, "ribs": ribs_in_world}
