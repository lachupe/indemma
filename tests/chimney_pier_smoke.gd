# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const PILLAR: Dictionary = {"at": [-4.5, 1.25], "radius": 5.0, "sides": 16, "recess": 0.1, "foot": -3.0, "top": 6.0, "course": 0.6,
	"colours": ["6f6c66", "67645f", "75716a"]}
const LOW: String = "1"
const LANDING: String = "2"
const BESIDE: String = "3"
const AXIS: String = "4"
const PLAIN: String = "5"
const CLOSE: float = 0.01

const STAIR: String = "made_stair"
const MODEL: String = "moria_chimney_stair"
const TINT := Color(0.55, 0.54, 0.52)
const STEP: float = 1.0 / 255.0

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for turn: float in [0.0, 37.0, 90.0, 180.0, 270.0]:
		for scale: float in [1.0, 1.5]:
			for sink: float in [0.0, 0.4]:
				check_place({"at": [3.25, -1.5], "turn": turn, "scale": scale, "sink": sink})
	for floor_y: float in [20.0, 24.6]:
		check_column(floor_y)
	for floor_y: float in [20.0, 24.6, 31.4]:
		for scale: float in [1.0, 1.5]:
			check_cut(floor_y, scale)
	check_hides()
	check_stone()
	check_cliffs()
	for floor_y: float in [20.0, 31.4]:
		for scale: float in [1.0, 1.5]:
			check_chasm(floor_y, scale)
	check_levels()
	check_strips()
	check_road()
	check_arch()
	print("Chimney pier smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func core_for(row: Dictionary) -> Dictionary:
	return ChimneyLevels.core_from(row, PILLAR, Vector3i.ZERO, 20.0)

func parts_of(pier: Node3D) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	parts.assign(pier.get_children())
	return parts

func check_place(row: Dictionary) -> void:
	var what: String = "turned %s, scaled %s, sunk %s" % [row["turn"], row["scale"], row["sink"]]
	var model: Transform3D = GemLeaves.floor_spot(row)
	var at: Array = PILLAR["at"]
	var middle := Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))
	var pier: Node3D = ChimneyPier.build(core_for(row), 20.0, Vector3i.ZERO)
	var apart: Vector3 = pier.position - Vector3.UP * 20.0 - model * middle
	check(apart.length() < 0.001, "the pier stands where the model has its own pillar, %s: %s apart" % [what, apart])
	var shape: ArrayMesh = ChimneyPier.mesh(PILLAR, 0, 1, 0.0)
	var wrong: int = 0
	for corner: Vector3 in points_of(shape):
		var in_world: Vector3 = pier.transform * corner - Vector3.UP * 20.0
		var in_model: Vector3 = model.affine_inverse() * in_world - middle
		var angle: float = atan2(in_model.z, in_model.x) / (TAU / 16.0)
		if absf(angle - roundf(angle)) > 0.01 or Vector2(in_model.x, in_model.z).length() > 5.001 or in_model.y > 0.601:
			wrong += 1
	check(wrong == 0, "its corners and size are the model's, %s: %d are not" % [what, wrong])
	pier.free()

func points_of(shape: ArrayMesh) -> PackedVector3Array:
	return shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func check_column(floor_y: float) -> void:
	var pier: Node3D = ChimneyPier.build(core_for({"at": [3.25, -1.5], "turn": 0.0, "scale": 1.0}), floor_y, Vector3i.ZERO)
	var spans: Array[Vector2] = []
	var inward: int = 0
	for part: MeshInstance3D in parts_of(pier):
		var box: AABB = pier.transform * part.transform * part.mesh.get_aabb()
		spans.append(Vector2(box.position.y, box.end.y))
		var worn := part.material_override as ShaderMaterial
		check(worn != null and worn.shader in [Palette.SHADER, Palette.SCAN_SHADER], "every part is drawn in the palette's solid stone")
		inward += inward_faces(part.mesh as ArrayMesh)
	check(inward == 0, "every face of the pier is turned outward: %d are not" % inward)
	spans.sort()
	var gaps: Array[float] = []
	for k: int in range(1, spans.size()):
		if absf(spans[k].x - spans[k - 1].y) > 0.001:
			gaps.append(spans[k].x)
	check(gaps.is_empty(), "no gap and no overlap in the pier: %s" % [gaps])
	check(spans[0].x <= floor_y - ChimneyShaft.TOWER_UNDER and spans[-1].y >= floor_y + ChimneyShaft.TOWER_OVER,
		"from a floor at %.1f the pier runs from the dark to the dark: %s %s" % [floor_y, spans[0], spans[-1]])
	var widest: float = 0.0
	for corner: Vector3 in points_of(ChimneyPier.mesh(PILLAR, 0, 15, ChimneyPier.INSET)):
		widest = maxf(widest, Vector2(corner.x, corner.z).length())
	var lit_ledges: int = 0
	var shape: ArrayMesh = ChimneyPier.mesh(PILLAR, 0, 15, 0.0)
	var normals: PackedVector3Array = shape.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	for normal: Vector3 in normals:
		lit_ledges += 1 if absf(normal.y) > 0.1 else 0
	check(lit_ledges == 0, "the ledges of the courses take the light of the wall, not of a floor: %d do not" % lit_ledges)
	check(widest < 5.0 - 0.1, "beside the model's own pillar the pier stands behind its recessed courses: %.2f" % widest)
	pier.free()

func check_cut(floor_y: float, scale: float) -> void:
	var what: String = "from a floor at %.1f, scaled %s," % [floor_y, scale]
	var pier: Node3D = ChimneyPier.build(core_for({"at": [3.25, -1.5], "turn": 37.0, "scale": scale}), floor_y, Vector3i.ZERO)
	var worn: Array[Material] = []
	for part: MeshInstance3D in parts_of(pier):
		worn.append(part.material_override)
	ChimneyPier.open(pier, true)
	var top: float = -INF
	var lowest_hidden: float = INF
	var highest: MeshInstance3D = null
	for part: MeshInstance3D in parts_of(pier):
		var box: AABB = pier.transform * part.transform * part.mesh.get_aabb()
		if not part.visible:
			lowest_hidden = minf(lowest_hidden, box.position.y)
		elif box.end.y > top:
			top = box.end.y
			highest = part
	var course: float = TypedRead.num(PILLAR, "course") * scale
	var over: float = top - floor_y
	check(over >= ChimneyPier.STUMP - CLOSE and over <= ChimneyPier.STUMP + course + CLOSE, "%s the opened pier is cut at the joint just over the floor: %.2f" % [what, over])
	check(absf(lowest_hidden - top) < CLOSE, "%s all of it above the cut is left out: %.2f of %.2f" % [what, lowest_hidden, top])
	if highest != null:
		check(absf(lid_share(highest.mesh as ArrayMesh) - 1.0) < CLOSE, "%s the cut is closed with stone: %.3f" % [what, lid_share(highest.mesh as ArrayMesh)])
	var same: bool = true
	for k: int in range(worn.size()):
		same = same and parts_of(pier)[k].material_override == worn[k]
	check(same, "%s no part changes its stone to be seen past" % what)
	ChimneyPier.open(pier, false)
	check(parts_of(pier).all(func(part: MeshInstance3D) -> bool: return part.visible), "%s it stands whole again" % what)
	pier.free()

func lid_share(shape: ArrayMesh) -> float:
	var arrays: Array = shape.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var top: float = shape.get_aabb().end.y
	var area: float = 0.0
	var out: float = 0.0
	for i: int in range(0, points.size(), 3):
		if absf(points[i].y - top) < 0.001 and normals[i].y > 0.5:
			area += (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).length() * 0.5
	for point: Vector3 in points:
		if absf(point.y - top) < 0.001:
			out = maxf(out, Vector2(point.x, point.z).length())
	var sides: int = TypedRead.int_of(PILLAR, "sides")
	return area / (0.5 * sides * out * out * sin(TAU / sides))

func check_hides() -> void:
	var pier: Node3D = ChimneyPier.build(core_for({"at": [3.25, -1.5], "turn": 0.0, "scale": 1.0}), 20.0, Vector3i.ZERO)
	root.add_child(pier)
	var axis := Vector3(pier.position.x, 20.0, pier.position.z)
	var eye: Vector3 = axis + Vector3(11.0, 21.0, 0.0)
	var wide: float = TypedRead.num(PILLAR, "radius") + ChimneyPier.BESIDE
	check(ChimneyPier.hides(pier, eye, axis + Vector3(-9.0, 0.7, 0.0)), "a figure behind the pier is hidden")
	check(not ChimneyPier.hides(pier, eye, axis + Vector3(6.5, 0.7, 0.0)), "one before it is not")
	check(not ChimneyPier.hides(pier, eye, axis + Vector3(-9.0, 0.7, 30.0)), "nor one far aside")
	check(ChimneyPier.hides(pier, axis + Vector3(1.0, 9.0, 0.0), axis + Vector3(6.5, 0.7, 0.0)), "a camera inside the pier sees out")
	check(not ChimneyPier.hides(pier, axis + Vector3(6.5, 1.5, 0.0), axis + Vector3(6.5, 0.7, 0.0)), "nothing stands between the eyes and their own body")
	var across := Vector3(0.0, 0.0, wide + ChimneyPier.KEEP * 0.5)
	var near_eye: Vector3 = axis + Vector3(11.0, 21.0, 0.0) + across
	var near_figure: Vector3 = axis + Vector3(-9.0, 0.7, 0.0) + across
	check(not ChimneyPier.hides(pier, near_eye, near_figure), "a figure just past its edge leaves it whole")
	ChimneyPier.open(pier, true)
	check(ChimneyPier.hides(pier, near_eye, near_figure), "but does not close it again at the same place")
	pier.free()

func colours_of(shape: Mesh) -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	var colours: PackedColorArray = shape.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for colour: Color in colours:
		found[colour.to_rgba32()] = true
	return found

func check_stone() -> void:
	var pillar: Dictionary = TypedRead.dict(TypedRead.dict(ImportedPieces.row(MODEL), "gem"), "pillar")
	var model: Dictionary[int, bool] = colours_of(NatureMeshes.geometry_of(TypedRead.text(ImportedPieces.row(MODEL), "path")))
	for colour: int in colours_of(ChimneyPier.mesh(pillar, 0, 6, 0.0)):
		check(model.has(colour), "the pier's stone is stored as the model's own: %s" % Color.hex(colour).to_html(false))
	var core: Dictionary = core_for({"at": [3.25, -1.5], "turn": 0.0, "scale": 1.0})
	core["tint"] = TINT
	var pier: Node3D = ChimneyPier.build(core, 20.0, Vector3i.ZERO)
	var drawn: PackedColorArray = parts_of(pier)[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var wanted: Color = Color(TypedRead.strings(PILLAR, "colours")[0]) * TINT
	var apart: float = maxf(absf(drawn[0].r - wanted.r), maxf(absf(drawn[0].g - wanted.g), absf(drawn[0].b - wanted.b)))
	check(apart <= STEP, "the pier wears its room's tint as the models do: %s of %s" % [drawn[0], wanted])
	pier.free()

func inward_faces(shape: ArrayMesh) -> int:
	var arrays: Array = shape.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var wrong: int = 0
	for i: int in range(0, points.size(), 3):
		var across: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i])
		var out := Vector3(points[i].x, 0.0, points[i].z)
		if across.dot(normals[i]) >= 0.0 or (absf(normals[i].y) < 0.5 and out.dot(normals[i]) <= 0.0):
			wrong += 1
	return wrong

func check_cliffs() -> void:
	for middle: float in [0.0, 118.0, 119.5, 119.75, -3.25]:
		for side: int in [-1, 1]:
			var edge: float = -INF
			for cell: int in range(floori(middle) - 4, ceili(middle) + 5):
				if absf(cell - middle) <= ChimneyLevels.REACH:
					edge = maxf(edge, side * (cell - middle) + 0.5)
			var out: float = ChimneyDepths.face_out(Vector2(middle, 0.0), side)
			check(absf(edge - out - ChimneyDepths.FACE_IN) < CLOSE, "the cliff stands just inside the shaft's wall at %s, side %d: %.2f of %.2f" % [middle, side, out, edge])

func check_chasm(floor_y: float, scale: float) -> void:
	var core: Dictionary = core_for({"at": [3.25, -1.5], "turn": 37.0, "scale": scale})
	var level: Dictionary = {"floor": floor_y, "core": core}
	var cells: Array[Vector2i] = []
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			cells.append(Vector2i(x, y))
	var rims: Array[ChimneyShaft.Rim] = []
	for loop: PackedVector2Array in ChimneyShaft.outline_loops(cells):
		var rim := ChimneyShaft.Rim.new()
		rim.points = loop
		rim.rises.resize(loop.size())
		rim.rises.fill(-ChimneyShaft.WALL_TOP)
		rims.append(rim)
	var begun: int = Time.get_ticks_usec()
	var made: Mesh = ChimneyChasm.mesh(rims, level, Vector3i.ZERO)
	var took: float = (Time.get_ticks_usec() - begun) / 1000.0
	var arrays: Array = made.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var centre: Vector2 = core["middle"]
	print("the chasm's %d corners took %.1f ms" % [points.size(), took])
	var middle: Vector3 = ChimneyShaft.in_window(centre, 0.0, Vector3i.ZERO)
	var pillar: float = TypedRead.num(PILLAR, "radius") * scale + ChimneyChasm.COLLAR_OUT + CLOSE
	var half: float = 2.5 * Grid.SIZE
	var top: float = -INF
	var pier_top: float = -INF
	var bottom: float = INF
	var closest: float = INF
	var deep_light: float = 0.0
	var tints: Dictionary[int, Vector2] = {}
	for i: int in range(points.size()):
		var at: Vector3 = points[i]
		var depth: float = floor_y - at.y
		bottom = minf(bottom, at.y)
		if depth >= ChimneyChasm.SEEN_DEPTH:
			deep_light = maxf(deep_light, colours[i].get_luminance())
		if Vector2(at.x - middle.x, at.z - middle.z).length() <= pillar:
			pier_top = maxf(pier_top, at.y)
			continue
		top = maxf(top, at.y)
		if depth < ChimneyChasm.DEPTH - 1.0:
			closest = minf(closest, maxf(absf(at.x), absf(at.z)))
		var part: int = floori(depth / 20.0)
		var shade: float = colours[i].get_luminance()
		var span: Vector2 = tints.get(part, Vector2(INF, -INF))
		tints[part] = Vector2(minf(span.x, shade), maxf(span.y, shade))
	var what: String = "from a floor at %.1f, scaled %s," % [floor_y, scale]
	check(absf(floor_y - bottom - ChimneyChasm.DEPTH) < CLOSE, "%s the chasm ends at the black: %.1f" % [what, bottom])
	check(absf(top - floor_y + ChimneyShaft.WALL_TOP) < CLOSE, "%s it begins at the rim: %.1f" % [what, top])
	check(absf(pier_top - ChimneyPier.lowest(core, floor_y)) < CLOSE, "%s the pillar goes on where its courses end: %.2f" % [what, pier_top])
	var pier: Node3D = ChimneyPier.build(core, floor_y, Vector3i.ZERO)
	var ends: float = INF
	for part: MeshInstance3D in parts_of(pier):
		ends = minf(ends, (pier.transform * part.transform * part.mesh.get_aabb()).position.y)
	pier.free()
	check(absf(ends - ChimneyPier.lowest(core, floor_y)) < CLOSE, "%s the courses end where they say: %.2f" % [what, ends])
	check(closest > half - ChimneyChasm.ALONG - ChimneyChasm.CHIPPED, "%s the cliff leaves the opening free: %.1f of %.1f" % [what, closest, half])
	check(deep_light < 0.01, "%s nothing is lit at the bottom: %.3f" % [what, deep_light])
	for part: int in [2, 3, 4]:
		var near: Vector2 = tints.get(part, Vector2.ZERO)
		var far: Vector2 = tints.get(part + 1, Vector2.ONE)
		check(far.y < near.y * 0.9, "%s it darkens from %d units down: %.3f then %.3f" % [what, part * 20, near.y, far.y])
	check_broken(ChimneyChasm.spaced(rims[0]).points, what)
	var high: Color = ChimneyChasm.stone(5.0)
	var low: Color = ChimneyChasm.stone(60.0)
	check(high.r > high.b and low.b > low.r, "the stone cools with depth: %s %s" % [high, low])

func check_broken(line: PackedVector2Array, what: String) -> void:
	var rock := ChimneyChasm.Rock.new()
	var before: float = NAN
	var shelves: Array[int] = []
	var flat: Array[int] = []
	for depth: int in range(10, int(ChimneyChasm.SEEN_DEPTH), 2):
		var sum: float = 0.0
		var least: float = INF
		var most: float = -INF
		for point: Vector2 in line:
			var out: float = rock.face(point * Grid.SIZE, depth).x
			sum += out
			least = minf(least, out)
			most = maxf(most, out)
		var mean: float = sum / line.size()
		if most - least < 3.0:
			flat.append(depth)
		if not is_nan(before) and absf(mean - before) > 1.0:
			shelves.append(depth)
		before = mean
	check(shelves.is_empty(), "%s no shelf runs all the way round: %s" % [what, shelves])
	check(flat.is_empty(), "%s the rock stands out and falls back along every height: %s" % [what, flat])

func check_levels() -> void:
	var map := made_up_catalogue({LOW: {}, LANDING: {"cell": Vector3i(0, 0, 1)}, BESIDE: {"cell": Vector3i(2, 0, 0)},
		AXIS: {"cell": Vector3i(30, 3, 0)}, PLAIN: {"cell": Vector3i(31, 0, 5)}})
	map.layout.take_grounds({LOW: {"f": 0.0}, LANDING: {"f": 0.0}, BESIDE: {"f": 0.0}, AXIS: {"f": 0.0}, PLAIN: {"f": 0.0}})
	map.room_table.set_server(AXIS, ChimneyLevels.AXIS_ROOM)
	map.room_table.set_server(LOW, "6868746")
	map.room_table.set_server(LANDING, "9631024")
	map.room_table.set_server(PLAIN, "4419893")
	var levels: Array[Dictionary] = ChimneyLevels.levels(map)
	check_eq(levels.size(), 3, "the made-up Chimney has three levels")
	for level: Dictionary in levels:
		check(not level.has("core") and level["middle"] == Vector2(30.0, 0.0), "without the model %s keeps the tower's one point: %s" % [level["name"], level["middle"]])
		check_eq(ChimneyLevels.storeys_of(level).size(), 1, "and looks at its own storey alone")
	var core: Dictionary = core_for({"at": [3.25, -1.5], "turn": 0.0, "scale": 1.0})
	var above: Dictionary = {"frame": MapLayout.WORLD, "storey": 1, "middle": Vector2.ZERO, "floor": 24.6}
	check(ChimneyDepths.cuts_of(map, above, Vector2.ZERO, 1).is_empty(), "a room a storey below leaves another level's cliff whole")
	above["core"] = core
	check_eq(ChimneyLevels.storeys_of(above), [1, 0] as Array[int], "a level on the pier looks at the pier's storey too")
	check_eq(ChimneyDepths.cuts_of(map, above, Vector2.ZERO, 1).size(), 1, "and its cliff opens where the crossing below meets it")
	check(ChimneyDepths.cuts_of(map, above, Vector2.ZERO, -1).is_empty(), "but not on the side without a room")

func area_of(rects: Array[Rect2]) -> float:
	var sum: float = 0.0
	for rect: Rect2 in rects:
		sum += rect.get_area()
	return sum

func check_strips() -> void:
	var square := Rect2(-0.5, -0.5, 1.0, 1.0)
	var decks: Dictionary[String, Array] = {
		"along its north edge": [[Rect2(-0.5, 0.25, 1.0, 1.0)], 0.75],
		"through its middle": [[Rect2(-2.0, -0.125, 4.0, 0.25)], 0.75],
		"in a corner": [[Rect2(0.25, 0.25, 2.0, 2.0)], 0.9375],
		"by two rooms": [[Rect2(-2.0, 0.25, 2.0, 1.0), Rect2(0.0, 0.25, 2.0, 1.0)], 0.75],
		"wholly": [[Rect2(-1.0, -1.0, 2.0, 2.0)], 0.0],
		"not at all": [[Rect2(0.5, -0.5, 1.0, 1.0)], 1.0],
	}
	for how: String in decks:
		var rooms: Array[Rect2] = []
		rooms.assign(decks[how][0])
		var left: Array[Rect2] = ChimneyLevels.left_of(square, rooms)
		var wanted: float = decks[how][1]
		check(absf(area_of(left) - wanted) < CLOSE, "a cell covered %s is open in the rest: %.3f of %.3f" % [how, area_of(left), wanted])
		for k: int in range(left.size()):
			check(square.encloses(left[k]) and not rooms.any(func(room: Rect2) -> bool: return room.intersection(left[k]).has_area()),
				"and no opening lies under a room, covered %s: %s" % [how, left[k]])
			check(not range(k).any(func(j: int) -> bool: return left[j].intersection(left[k]).has_area()), "nor over another, covered %s" % how)

func road_map(on_models: Array[String], stranger: bool) -> MapCatalogue:
	var rooms: Dictionary = {LOW: {}, LANDING: {"cell": Vector3i(1, 0, 0)}}
	if stranger:
		rooms[BESIDE] = {"cell": Vector3i(0, 1, 0)}
	var map := made_up_catalogue(rooms)
	map.room_table.set_server(LOW, "4419893")
	var grounds: Dictionary = {}
	for id: String in rooms:
		grounds[id] = {"f": 0.0, "mf": id in on_models}
		var layout: MapLayout = map.layout
		layout.rects.sizes[id] = Vector2(0.5, 0.5) if id == BESIDE else Vector2(1.0, 1.5)
		for cell: Vector3i in layout.cells_under(id):
			var here: Array = layout.own_world_cells().get(cell, [])
			if not id in here:
				layout.own_world_cells()[cell] = here + [id]
	map.layout.take_grounds(grounds)
	return map

func check_road() -> void:
	var level: Dictionary = {"frame": MapLayout.WORLD, "storey": 0, "middle": Vector2(0.5, 0.0), "floor": 0.0, "splits": true}
	var map: MapCatalogue = road_map([LOW, LANDING], false)
	var beside: Array[Rect2] = ChimneyLevels.beside_road(map, level)
	check(absf(area_of(beside) - 3.0) < CLOSE, "a road one and a half cells wide leaves three quarters of each cell beside it open: %.3f" % area_of(beside))
	for row: float in [-1.0, 1.0]:
		var seen: float = 0.0
		for rect: Rect2 in beside:
			if signf(rect.get_center().y) == row:
				check(absf(minf(absf(rect.position.y), absf(rect.end.y)) - 0.75) < CLOSE, "the drop begins at the parapet: %s" % rect)
				seen += rect.size.x
		check(absf(seen - 2.0) < CLOSE, "along the whole road, on side %d: %.2f" % [int(row), seen])
	check_eq(ChimneyLevels.openings(map, level).size(), ChimneyLevels.pocket(map, level).size() + beside.size(), "the free cells stay open as they were")
	level["splits"] = false
	check_eq(ChimneyLevels.openings(map, level).size(), ChimneyLevels.pocket(map, level).size(), "a level whose road does not split opens its free cells alone")
	level["splits"] = true
	var apart: Array[Rect2] = ChimneyLevels.beside_road(road_map([LOW, LANDING], true), level)
	check(absf(area_of(apart) - 2.25) < CLOSE, "the cell another room stands in stays closed: %.3f" % area_of(apart))
	check(ChimneyLevels.beside_road(road_map([], false), level).is_empty(), "without the model nothing beside the road opens")

func check_arch() -> void:
	var pieces: Dictionary = ImportedPieces.rows()
	pieces[STAIR] = {"gem": {"pillar": PILLAR}}
	for split: bool in [false, true]:
		var map := made_up_catalogue({LOW: {}, LANDING: {"cell": Vector3i(0, 0, 2)}, AXIS: {"cell": Vector3i(30, 3, 0)}})
		map.room_table.set_server(LOW, "6868746")
		map.room_table.set_server(LANDING, "4419893")
		map.room_table.set_server(AXIS, ChimneyLevels.AXIS_ROOM)
		map.layout.take_grounds({LOW: {"f": 0.0}, LANDING: {"f": 0.0, "mf": split}, AXIS: {"f": 0.0}})
		var surface := WorldSurfaceScript.new()
		surface.read_sockets({"list": [], "floor": [{"id": "gem.made", "piece": STAIR, "drawn": true, "rooms": {LOW: "on"}, "at": [3.25, -1.5], "turn": 0.0, "scale": 1.0}]})
		map.layout.ground.land.surface = surface
		var levels: Array[Dictionary] = ChimneyLevels.levels(map)
		check_eq(levels.size(), 2, "the made-up stair and arch are levels")
		for level: Dictionary in levels:
			var arch: bool = level["name"] == "the arch"
			check_eq(level.has("core"), split or not arch, "%s has the stair's pillar (the arch's road splits: %s)" % [level["name"], split])
			check_eq(TypedRead.flag(level, "splits"), arch and split, "%s opens beside its road (the arch's road splits: %s)" % [level["name"], split])
			var tower: bool = level["middle"] == Vector2(30.0, 0.0)
			check_eq(tower, arch and not split, "%s stands round its own column: %s" % [level["name"], level["middle"]])
	pieces.erase(STAIR)
