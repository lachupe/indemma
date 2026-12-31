# tier: map
# world: readonly
extends "res://tests/test_support.gd"


const WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SideFillFixture = preload("res://tests/side_fill_fixture.gd")

const BANK_ROOM: String = "12641"
const CAVE_ROOM: String = "9215"
const TOWN_AREA: String = "Bree"
const HEDGE_ROOM: String = "5055"
const MARQUEE: String = "117693"
const WEST: int = 0
const HEDGE_SIDE: int = 1
const EAST: int = 2
const SOUTH: int = 3
const OUTLINE_SPREAD: float = 0.4
const OUTLINE_RANGE: float = 1.6
const SIDE_REACH_MOST: float = 4.8
const HEDGE_ROOMS: Array[String] = ["5055", "5056", "5071", "2422", "118801", "105945", "11088", "104653"]
const HEDGE_KINDS: Dictionary[String, Array] = {
	"105945:north|106306:south": ["forest_edge"],
	"105945:south|106132:north": ["steep_hillside", "forest_edge"],
	"11088:west|": ["forest_edge", "bramble"],
	"118801:north|118811:south": ["bramble"],
}

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
var buildings := BuildingIndex.new()
var ways: BakedEdges
var sides: SidePieces
var tiles_by_edge: Dictionary[String, Array] = {}
var course: SideDraw = null
var notes: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var path: String = real_map_path()
	if path.is_empty():
		return
	var loaded: BakedMapLoad.Loaded = open_baked_map(path)
	if not loaded.error.is_empty():
		end_test(1)
		return
	catalogue = loaded.catalogue
	overlay = loaded.overlay
	var has_draw_inputs: bool = loaded.layout.has_ground_records() and overlay.looks.is_valid()
	check(has_draw_inputs, "The opened map holds baked ground and room looks")
	if not has_draw_inputs:
		end_test(1)
		return
	buildings.configure(catalogue)
	ways = BakedEdges.of(catalogue)
	sides = SidePieces.of(ways)
	check(sides != null and sides.loaded, "The side drawer has the baked pieces")
	if sides == null or not sides.loaded:
		end_test(1)
		return
	course = SideFillFixture.filled(catalogue, sides)
	check(course != null, "The side fill poses the baked side chunks")
	if course != null:
		course.follow_origin(Vector3i.ZERO)
		index_courses()
	check_same_twice()
	if course != null:
		check_bank()
		check_hedge()
		course.free()
	check_road()
	check_rocks()
	check_roofs()
	for line: String in notes:
		print(line)
	print("Variance smoke: " + ("FAILED" if failed else "ok"))
	if not failed:
		print("PASS: stable variance, varied banks, hedgerows, full-resolution roads, varied roofs clear of the walls")
	end_test(1 if failed else 0)

func build(id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.transform = RectIndex.room_transform(catalogue.layout, id)
	view.build_map_room(catalogue, overlay, id, buildings)
	return view

func signature(view: MapRoomView) -> Array[String]:
	var lines: Array[String] = []
	for child: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		lines.append("%s|%s|%s" % [describe_mesh(mesh_view.mesh), mesh_view.global_transform,
			describe_material(mesh_view.material_override)])
	for child: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := child as MultiMeshInstance3D
		if BatchPoses.has(batch):
			lines.append("%s|%s|%s|%s" % [describe_mesh(batch.multimesh.mesh), batch.global_transform,
				BatchPoses.of(batch), describe_material(batch.material_override)])
	if view.floor_laid:
		lines.append("floor|%s|%s|%s" % [view.floor_undrawn, view.floor_transform, describe_floor(view.floor_inputs)])
	return lines

func describe_floor(inputs: Dictionary) -> String:
	var names: Array = inputs.keys()
	names.sort()
	var words: Array[String] = []
	for name: Variant in names:
		var value: Variant = inputs[name]
		words.append("%s=%s" % [name, value.get_class() if value is Object else str(value)])
	return ",".join(words)

func describe_mesh(mesh: Mesh) -> String:
	if mesh == null:
		return "-"
	return mesh.resource_path if not mesh.resource_path.is_empty() else "%s:%s" % [mesh.get_class(), mesh.get_aabb()]

func describe_material(material: Material) -> String:
	var shaded := material as ShaderMaterial
	if shaded != null:
		var words: Array[String] = [str(shaded.shader.resource_path)]
		for name: String in ["tint", "saturation", "lift", "detail_kind", "ground_color", "map_origin", "road_widths", "road_styles"]:
			words.append(str(shaded.get_shader_parameter(name)))
		return ",".join(words)
	var plain := material as StandardMaterial3D
	return str(plain.albedo_color) if plain != null else "-"

func index_courses() -> void:
	var wanted: Dictionary[int, String] = {}
	for id: String in HEDGE_ROOMS + [BANK_ROOM]:
		for side: int in range(Grid.SIDES.size()):
			var key: String = sides.key_of(ways, id, side)
			if sides.draws(key):
				wanted[sides.edge_index[key]] = key
	for tile: Vector4i in course.fill().posed:
		for edge: int in PackedInt32Array(course.posed_of(tile)["edges"]):
			if wanted.has(edge):
				var tiles: Array = tiles_by_edge.get_or_add(wanted[edge], [])
				if not tiles.has(tile):
					tiles.append(tile)

func pose_course(draw: SideDraw, key: String, from: String) -> Dictionary:
	var edge: int = sides.edge_index.get(key, -1)
	draw.follow_body(from)
	var poses: Dictionary = {}
	if edge < 0 or not draw.shows(edge):
		return poses
	for tile: Vector4i in tiles_by_edge.get(key, []):
		var layers: Dictionary = SideFillFixture.edge_rows(draw.posed_of(tile), edge)
		if not layers.is_empty():
			poses[tile] = layers
	return poses

func course_pieces(draw: SideDraw, posed: Dictionary) -> Array[Dictionary]:
	var pieces: Array[Dictionary] = []
	for tile: Vector4i in posed:
		var layers: Dictionary = posed[tile]
		var place: Vector3 = draw.tile_position(tile)
		for name: String in layers:
			var layer: Dictionary = layers[name]
			var mesh: Mesh = draw.mesh_of(SideDraw.shape_of(name))
			check(mesh != null, "The drawn layer %s has a mesh" % name)
			if mesh == null:
				continue
			var stride: int = 12 + (0 if layer["own"] else 4) + (4 if layer["dialled"] else 0)
			for part: Array in (layer["parts"] as Dictionary).values():
				var rows: PackedFloat32Array = part[0]
				for i: int in range(int(part[1])):
					var at: Transform3D = BatchPoses.from_rows(rows, i * stride)
					at.origin += place
					pieces.append({"mesh": mesh, "at": at, "kind": SideDraw.base_of(name)})
	return pieces

func check_same_twice() -> void:
	var first: MapRoomView = build(CAVE_ROOM)
	var second: MapRoomView = build(CAVE_ROOM)
	var a: Array[String] = signature(first)
	var b: Array[String] = signature(second)
	check(not a.is_empty() and a == b, "Room %s builds identically twice (%d and %d meshes and floors)" % [CAVE_ROOM, a.size(), b.size()])
	first.free()
	second.free()

func check_course_rebuild(id: String, side: int, draw: SideDraw, pieces: Dictionary) -> void:
	var key: String = sides.key_of(ways, id, side)
	var second: SideDraw = SideFillFixture.filled(catalogue, sides)
	second.follow_origin(Vector3i.ZERO)
	var rebuilt: Dictionary = pose_course(second, key, id)
	var first_view: MapRoomView = build(id)
	var second_view: MapRoomView = build(id)
	check(not pieces.is_empty() and pieces == rebuilt and signature(first_view) == signature(second_view),
		"Room %s's meshes, side geometry and material inputs rebuild identically" % id)
	first_view.free()
	second_view.free()
	second.free()
	var edge: int = sides.edge_index.get(key, -1)
	if edge < 0:
		return
	var other: String = sides.room_b[edge] if sides.room_a[edge] == id else sides.room_a[edge]
	check(not other.is_empty(), "Side %s has another face" % key)
	if not other.is_empty():
		var other_key: String = sides.key_of(ways, other, (side + 2) % 4)
		check(other_key == key and pieces == pose_course(draw, other_key, other),
			"Both faces of %s see the same course once, in the same places" % key)

func check_room_stands_down(id: String, side: int, style: String) -> void:
	var view: MapRoomView = build(id)
	check(view.boundary_styles[side] == style and not view.open_sides[side],
		"Room %s has a closed %s side with style %s" % [id, Grid.SIDES[side], style])
	check(SidePieces.drawn_in(catalogue, id, side), "The bake draws %s's %s" % [id, style])
	view.free()

func check_bank() -> void:
	check_room_stands_down(BANK_ROOM, SOUTH, "none")
	check(TypedRead.text(KnownExits.closure_on(catalogue, BANK_ROOM, SOUTH), "open_by") == "bank",
		"Room %s's %s side is closed by the water's cut bank" % [BANK_ROOM, Grid.SIDES[SOUTH]])
	var draw: SideDraw = course
	var key: String = sides.key_of(ways, BANK_ROOM, SOUTH)
	var posed: Dictionary = pose_course(draw, key, BANK_ROOM)
	check_course_rebuild(BANK_ROOM, SOUTH, draw, posed)
	var pieces: Array[Dictionary] = course_pieces(draw, posed)
	check(pieces.size() >= 10, "The bank is a band of rocks (%d pieces)" % pieces.size())
	var kinds: Dictionary[Mesh, bool] = {}
	var tops: Array[float] = []
	var tones: Dictionary[int, bool] = {}
	var rubble: int = 0
	var reach: float = 0.0
	var stone: Mesh
	var edge: float = -catalogue.layout.rect_of(BANK_ROOM).position.y * Grid.SIZE
	for piece: Dictionary in pieces:
		var mesh: Mesh = piece["mesh"]
		var box: AABB = (piece["at"] as Transform3D) * mesh.get_aabb()
		var kind: String = piece["kind"]
		if kind in ["rock", "stone", "rubble"]:
			if not kinds.has(mesh):
				keep_tone(tones, mesh)
			kinds[mesh] = true
			tops.append(box.end.y)
		if kind in ["stone", "rubble"]:
			rubble += 1
			stone = mesh
		reach = maxf(reach, maxf(box.end.z - edge, edge - box.position.z))
	check(kinds.size() >= 3, "The bank draws several rocks (%d kinds)" % kinds.size())
	check(tones.size() >= 2, "The bank's rocks are drawn in several tones")
	check(tops.size() > 1 and tops.max() - tops.min() > 0.6, "The bank has a broken top line")
	check(rubble > 0, "Broken stone lies around the bank")
	check(reach <= SIDE_REACH_MOST + 0.05, "The bank stays near its edge (%.2f)" % reach)
	check_rock_grain(stone)

func keep_tone(found: Dictionary[int, bool], mesh: Mesh) -> void:
	for surface: int in range(mesh.get_surface_count()):
		var material: Material = mesh.surface_get_material(surface)
		if material is StandardMaterial3D:
			var colour: Color = Palette.mean_colour(mesh, surface)
			found[roundi(luminance(colour) * 100.0)] = true
		elif material is ShaderMaterial:
			var tone: float = shaded_albedo(mesh, surface, material as ShaderMaterial)
			found[roundi(tone * 100.0)] = true

func check_rock_grain(stone: Mesh) -> void:
	var rock: ShaderMaterial
	if stone != null:
		for surface: int in range(stone.get_surface_count()):
			var material := stone.surface_get_material(surface) as ShaderMaterial
			if material != null and material.get_shader_parameter("source_texture") is Texture2D:
				rock = material
				break
	check(rock != null, "The bank's drawn fieldstones carry their rock texture")
	if rock != null:
		check(Palette.faded(rock).get_shader_parameter("source_texture") == rock.get_shader_parameter("source_texture"),
			"The fieldstones keep their texture when faded")

func check_hedge() -> void:
	check_room_stands_down(HEDGE_ROOM, HEDGE_SIDE, "hedge")
	var draw: SideDraw = course
	var key: String = sides.key_of(ways, HEDGE_ROOM, HEDGE_SIDE)
	var posed: Dictionary = pose_course(draw, key, HEDGE_ROOM)
	check_course_rebuild(HEDGE_ROOM, HEDGE_SIDE, draw, posed)
	var pieces: Array[Dictionary] = course_pieces(draw, posed)
	check(pieces.size() >= 12, "The hedge is a band of masses (%d pieces)" % pieces.size())
	check_hedge_shape(pieces)
	var checked: Dictionary[String, bool] = {}
	for id: String in HEDGE_ROOMS:
		for side: int in range(Grid.SIDES.size()):
			var hedge: String = sides.key_of(ways, id, side)
			var way: EdgeWay = ways.record(id, Grid.SIDES[side])
			if checked.has(hedge) or way == null or way.kind != EdgeWay.CLOSED or not sides.draws(hedge):
				continue
			checked[hedge] = true
			var layers: Dictionary = posed if hedge == key else pose_course(draw, hedge, id)
			check_dense_hedges(layers, way)
	for edge: String in HEDGE_KINDS:
		check(checked.has(edge), "The hedge %s is among the closed hedges looked at" % edge)

func check_dense_hedges(tiles: Dictionary, way: EdgeWay) -> void:
	var drawn: Dictionary[int, bool] = {}
	for tile: Vector4i in tiles:
		for layer: String in tiles[tile]:
			if SideDraw.base_of(layer) == "thicket":
				drawn[SideDraw.variant_in(layer)] = true
				check(layer.ends_with(SideDraw.CLOSING) and not layer.contains(SideDraw.WAY_FRAME),
					"The closed hedge %s closes its side: %s" % [way.key, layer])
	var named: Dictionary[int, bool] = {}
	for kind: String in HEDGE_KINDS.get(way.key, [""]):
		named[hedge_variant(way, kind)] = true
	var found := drawn.keys()
	var wanted := named.keys()
	found.sort()
	wanted.sort()
	check((drawn.is_empty() and not HEDGE_KINDS.has(way.key)) or found == wanted, "The closed hedge %s draws the models its family names, %s: %s" % [way.key, wanted, found])

func hedge_variant(way: EdgeWay, kind: String) -> int:
	var row := SideDraw.family("thicket")
	var profiles := TypedRead.dict(TypedRead.dict(row, "closed_profiles"), kind)
	if profiles.is_empty():
		return int(row.get("closed", 0))
	var names := TypedRead.arr(profiles, "default")
	for face: Array in [[way.runs_a, way.b], [way.runs_b, way.a]]:
		var runs := face[0] as Dictionary
		var run := TypedRead.dict(runs, face[1]) if runs.has(face[1]) else TypedRead.dict(runs, "*")
		var style: String = str(TypedRead.dict(TypedRead.dict(TypedRead.dict(run, "side"), "style"), "hedge").get("kind", ""))
		if profiles.has(style):
			names = profiles[style]
			break
	if names.is_empty():
		return int(row.get("closed", 0))
	return (row["models"] as Array).find(names[crc32(way.key) % names.size()])

func crc32(text: String) -> int:
	var crc: int = 0xffffffff
	for byte: int in text.to_utf8_buffer():
		crc ^= byte
		for _bit: int in range(8):
			crc = (crc >> 1) ^ (0xedb88320 if crc & 1 else 0)
	return crc ^ 0xffffffff

func check_hedge_shape(pieces: Array[Dictionary]) -> void:
	var rect: Rect2 = catalogue.layout.rect_of(HEDGE_ROOM)
	var edge: float = -rect.end.y * Grid.SIZE
	var middle: float = rect.get_center().x * Grid.SIZE
	var offsets: Array[float] = []
	var tops: Array[float] = []
	var sizes: Dictionary[Vector3, bool] = {}
	var meshes: Dictionary[Mesh, bool] = {}
	var tones: Dictionary[int, bool] = {}
	var spans: Array[Vector2] = []
	var inward: float = 0.0
	var outward: float = 0.0
	var tallest: float = 0.0
	for piece: Dictionary in pieces:
		var at: Transform3D = piece["at"]
		var mesh: Mesh = piece["mesh"]
		var box: AABB = at * mesh.get_aabb()
		if not meshes.has(mesh):
			keep_tone(tones, mesh)
			meshes[mesh] = true
		inward = maxf(inward, box.end.z - edge)
		outward = maxf(outward, edge - box.position.z)
		if piece["kind"] == "thicket":
			offsets.append(at.origin.z - edge)
			tops.append(box.end.y)
			tallest = maxf(tallest, box.size.y)
			sizes[at.basis.get_scale()] = true
			spans.append(Vector2(box.position.x, box.end.x))
	check(not offsets.is_empty(), "The hedge has a body")
	if offsets.is_empty():
		return
	check(offsets.max() - offsets.min() > 1.0, "The hedge's body wanders across the edge")
	check(tops.max() - tops.min() > 0.6, "The hedge rises and falls")
	check(tallest > 2.6, "The hedge has tall masses (%.2f)" % tallest)
	check(sizes.size() >= 3 and tones.size() >= 2, "The hedge varies in shape and tone")
	check(maxf(inward, outward) <= SIDE_REACH_MOST + 0.05, "The hedge stays near its edge")
	check(inward > 1.5 and outward > 1.5, "The hedge extends into both rooms")
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var covered: float = rect.position.x * Grid.SIZE + 0.5
	var hole: float = 0.0
	for span: Vector2 in spans:
		hole = maxf(hole, span.x - covered)
		covered = maxf(covered, span.y)
	hole = maxf(hole, rect.end.x * Grid.SIZE - 0.5 - covered)
	check(hole <= 0.0, "The hedge's masses span the closed side (widest gap %.2f)" % hole)
	var cover: Dictionary = hedge_cover(middle, edge, pieces)
	var wander: Vector4 = outline_wander(cover["plan"])
	check(wander.x > OUTLINE_SPREAD and wander.y > OUTLINE_SPREAD, "The hedge's outline wanders on both sides: %s" % wander)
	check(wander.z > OUTLINE_RANGE and wander.w > OUTLINE_RANGE, "The outline reaches both near and far from the edge: %s" % wander)
	check(not crossed(cover["plan"]), "No strip of bare ground 0.3 wide crosses the hedge")
	check(open_foot(cover["rise"]) < 0.1, "The hedge closes down to the ground")

const PLAN_HALF: float = 5.0
const PLAN_ROWS: int = 100

func hedge_cover(middle: float, edge: float, pieces: Array[Dictionary]) -> Dictionary:
	var ground: GroundHeight = catalogue.layout.ground
	var plan := PackedByteArray()
	plan.resize(170 * PLAN_ROWS)
	var rise := PackedByteArray()
	rise.resize(170 * 7)
	for piece: Dictionary in pieces:
		var mesh: Mesh = piece["mesh"]
		var local: Transform3D = piece["at"]
		for surface: int in range(mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if order.is_empty():
				for i: int in range(vertices.size()):
					order.append(i)
			var placed := PackedVector3Array()
			placed.resize(vertices.size())
			for i: int in range(vertices.size()):
				var p: Vector3 = local * vertices[i]
				placed[i] = Vector3(p.x - middle + 8.5, p.z - edge + PLAN_HALF, p.y - ground.at(p.x, p.z))
			for t: int in range(0, order.size() - 2, 3):
				var a: Vector3 = placed[order[t]]
				var b: Vector3 = placed[order[t + 1]]
				var c: Vector3 = placed[order[t + 2]]
				fill_cells(plan, 170, PLAN_ROWS, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y), Vector2(0.1, 0.1))
				if minf(a.z, minf(b.z, c.z)) < 0.35:
					fill_cells(rise, 170, 7, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(0.1, 0.05))
	return {"plan": plan, "rise": rise}

func fill_cells(grid: PackedByteArray, columns: int, rows: int, a: Vector2, b: Vector2, c: Vector2, cell: Vector2) -> void:
	var area: float = (b - a).cross(c - a)
	if absf(area) < 1e-9:
		return
	var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
	var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
	for y: int in range(maxi(floori(low.y / cell.y), 0), mini(floori(high.y / cell.y), rows - 1) + 1):
		for x: int in range(maxi(floori(low.x / cell.x), 0), mini(floori(high.x / cell.x), columns - 1) + 1):
			var p := Vector2((x + 0.5) * cell.x, (y + 0.5) * cell.y)
			var u: float = (b - p).cross(c - p) / area
			var v: float = (c - p).cross(a - p) / area
			if u >= -0.02 and v >= -0.02 and 1.0 - u - v >= -0.02:
				grid[y * columns + x] = 1

func crossed(plan: PackedByteArray, columns := Vector2i(9, 161)) -> bool:
	var free := PackedByteArray()
	free.resize(170 * PLAN_ROWS)
	for y: int in range(PLAN_ROWS):
		for x: int in range(columns.x, columns.y):
			var clear: bool = true
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var xx: int = x + dx
					if xx < columns.x or xx >= columns.y or plan[clampi(y + dy, 0, PLAN_ROWS - 1) * 170 + xx] != 0:
						clear = false
			free[y * 170 + x] = 1 if clear else 0
	var seen := PackedByteArray()
	seen.resize(170 * PLAN_ROWS)
	var queue: Array[int] = []
	for x: int in range(columns.x, columns.y):
		if free[x] != 0:
			seen[x] = 1
			queue.append(x)
	while not queue.is_empty():
		var at: int = queue.pop_back()
		if at / 170 == PLAN_ROWS - 1:
			return true
		for step: int in [1, -1, 170, -170]:
			var next: int = at + step
			if next < 0 or next >= 170 * PLAN_ROWS or (absi(step) == 1 and next / 170 != at / 170):
				continue
			if free[next] != 0 and seen[next] == 0:
				seen[next] = 1
				queue.append(next)
	return false

func outline_wander(plan: PackedByteArray) -> Vector4:
	var reach: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for x: int in range(10, 160):
		var far := Vector2.ZERO
		for y: int in range(PLAN_ROWS):
			if plan[y * 170 + x] != 0:
				var across: float = (y + 0.5) * 0.1 - PLAN_HALF
				far = Vector2(maxf(far.x, across), maxf(far.y, -across))
		reach[0].append(far.x)
		reach[1].append(far.y)
	var result: Array[float] = []
	var ranges: Array[float] = []
	for values: PackedFloat32Array in reach:
		var mean: float = 0.0
		for v: float in values:
			mean += v
		mean /= values.size()
		var spread: float = 0.0
		var low: float = INF
		var high: float = -INF
		for v: float in values:
			spread += (v - mean) * (v - mean)
			low = minf(low, v)
			high = maxf(high, v)
		result.append(sqrt(spread / values.size()))
		ranges.append(high - low)
	return Vector4(result[0], result[1], ranges[0], ranges[1])

func open_foot(rise: PackedByteArray, columns := Vector2i(9, 161)) -> float:
	var run: int = 0
	var widest: int = 0
	for x: int in range(columns.x, columns.y):
		var closed: bool = false
		for y: int in range(7):
			closed = closed or rise[y * 170 + x] != 0
		run = 0 if closed else run + 1
		widest = maxi(widest, run)
	return widest * 0.1

func check_road() -> void:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(BANK_ROOM)
	var table: GroundTable = GroundTable.of(catalogue, layout)
	var row: int = table.rows.get(BANK_ROOM, -1)
	check(row >= 0 and layout.ground.land_draws(BANK_ROOM) and is_finite(layout.ground.at_cell(cell)),
		"The terrain draws the road room's ground at its baked cell")
	if row >= 0:
		var widths: Color = table.roads[row]
		check(widths[WEST] > 0.0 and widths[EAST] > 0.0, "The terrain's road continues west and east")
	check(cell == catalogue.room_table.coordinate(BANK_ROOM), "The road stays in its map cell")
	var land := WorldTerrain.new()
	land.build_rings()
	var placer: Shader = LandShaders.variant(GraphicsSettings.effective_land_light() == "natural")
	check(not land.materials.is_empty() and land.materials.all(func(each: ShaderMaterial) -> bool: return each.shader == placer),
		"The terrain's rings are built with the land shader of the effective terrain lighting")
	land.free()
	var leaf: Mesh = NatureMeshes.mesh("tree_broadleaf")
	check(leaf != null, "The broadleaf tree has a material to shade")
	if leaf != null:
		var tree: ShaderMaterial = Palette.shade(leaf.surface_get_material(0) as StandardMaterial3D, Color.WHITE)
		check(int(tree.get_shader_parameter("detail_kind")) == Palette.DETAIL_NONE, "A tree takes no rock grain")

const ROCK_TERRAINS: Array[String] = ["MOUNTAINS", "HILLS", "RAPIDS", "SHALLOW", "FOREST", "BRUSH", "FIELD"]
const ROCK_SAMPLE: int = 10
const ROCK_ALBEDO_MAX: float = 0.5

func check_rocks() -> void:
	var pieces: Dictionary[String, bool] = {}
	for pool: String in NatureKit.ROCK_POOLS:
		var present: Array[String] = NatureKit.pool(pool)
		check(present.size() >= 4, "The %s pool has several rocks: %s" % [pool, present])
		for piece: String in NatureKit.ROCK_POOLS[pool]:
			pieces[piece] = true
	for piece: String in NatureKit.BANK_ROCKS + NatureKit.FOOT_STONES:
		pieces[piece] = true
	var loaded: int = 0
	var packs: Dictionary[String, bool] = {}
	var brightest: String = ""
	var brightest_albedo: float = 0.0
	var stone_albedo: float = -1.0
	for piece: String in pieces:
		var entry: Dictionary = NatureKit.entry_of(piece)
		check(not entry.is_empty(), "Rock %s is a piece" % piece)
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if str(entry.get("pack", "")) == "emaceart" and not TownKit.available():
			continue
		check(mesh != null, "Rock %s loads" % piece)
		if mesh == null:
			continue
		loaded += 1
		var source: String = entry.get("kit", entry.get("pack", ""))
		check(not source.is_empty(), "Rock %s names its source" % piece)
		if not source.is_empty():
			packs[source] = true
		var albedo: float = rock_albedo(mesh)
		check(albedo < ROCK_ALBEDO_MAX, "Rock %s is not near white: albedo %.2f" % [piece, albedo])
		if albedo > brightest_albedo:
			brightest_albedo = albedo
			brightest = piece
		if piece == "grey_boulder":
			stone_albedo = albedo
	check(loaded >= 45, "Every rock of the packs is used: %d" % loaded)
	check(packs.size() >= 5, "from every pack: %s" % [packs.keys()])
	check(stone_albedo > 0.0 and stone_albedo < 0.47, "The kit's grey stone_ rock is grey: albedo %.2f" % stone_albedo)
	var kinds: Dictionary[String, bool] = {}
	var tone_pairs: Dictionary[String, bool] = {}
	var by_terrain: Dictionary[String, Dictionary] = {}
	var rooms: Array[String] = []
	var counts: Dictionary[String, int] = {}
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		var kind: String = catalogue.layout.terrain_of(id)
		if kind in ROCK_TERRAINS and int(counts.get(kind, 0)) < ROCK_SAMPLE and catalogue.layout.frame_of(id) == MapLayout.WORLD:
			counts[kind] = int(counts.get(kind, 0)) + 1
			rooms.append(id)
	var uniform: int = 0
	var toned_rooms: int = 0
	for id: String in rooms:
		var view: MapRoomView = build(id)
		var terrain: String = catalogue.layout.terrain_of(id)
		if not by_terrain.has(terrain):
			by_terrain[terrain] = {}
		var room_tones: Array = []
		for node: Node in view.find_children("Terrain_*", "MultiMeshInstance3D", true, false):
			var kind: String = str(node.name).trim_prefix("Terrain_")
			if not NatureKit.is_rock(kind) or not node.has_meta("tones"):
				continue
			kinds[kind] = true
			by_terrain[terrain][kind] = true
			room_tones = node.get_meta("tones")
		if not room_tones.is_empty():
			toned_rooms += 1
			tone_pairs[str(room_tones)] = true
			if room_tones[0] == room_tones[1]:
				uniform += 1
		view.free()
	check(kinds.size() >= 20, "Rooms of %d kinds of country strew %d kinds of rock between them" % [by_terrain.size(), kinds.size()])
	for terrain: String in ["MOUNTAINS", "HILLS", "RAPIDS"]:
		check((by_terrain.get(terrain, {}) as Dictionary).size() >= 3, "%s rooms draw several rocks: %s" % [terrain, by_terrain.get(terrain, {}).keys()])
	check(toned_rooms >= 20 and tone_pairs.size() >= 5, "Rock is drawn in several tones from room to room: %d pairs in %d rooms" % [
		tone_pairs.size(), toned_rooms])
	check(uniform * 5 <= toned_rooms, "and most rooms mix two of them: %d of %d in one" % [uniform, toned_rooms])
	notes.append("rocks: %d pieces from %d packs, the palest %s at albedo %.2f, the grey stone_ at %.2f; %d kinds in %d rooms, %d tone pairs" % [
		loaded, packs.size(), brightest, brightest_albedo, stone_albedo, kinds.size(), rooms.size(), tone_pairs.size()])

func rock_albedo(mesh: Mesh) -> float:
	var surface: int = 0
	for s: int in range(mesh.get_surface_count()):
		var candidate := mesh.surface_get_material(s) as StandardMaterial3D
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			surface = s
			break
	var material: ShaderMaterial = Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, Palette.COUNTRY,
		Palette.SATURATION)
	if mesh == NatureMeshes.mesh("grey_boulder"):
		var texture: Texture2D = material.get_shader_parameter("source_texture")
		check(texture != null and Palette.faded(material).get_shader_parameter("source_texture") == texture,
			"The textured grey boulder keeps its surface when faded")
		var stone := StandardMaterial3D.new()
		stone.resource_name = "stone"
		var plain := Palette.shade(stone, Palette.COUNTRY, Palette.SATURATION)
		check(int(plain.get_shader_parameter("detail_kind")) == Palette.DETAIL_ROCK, "The palette adds procedural grain to kit stone")
		const DETAIL_ATLAS: TextureLayered = preload("res://assets/render/palette_detail.png")
		var detail_setting: Dictionary = ProjectSettings.get_setting("shader_globals/palette_detail", {})
		var detail_bound: bool = DETAIL_ATLAS != null and DETAIL_ATLAS.get_layers() == 9 and DETAIL_ATLAS.get_width() == 256 \
			and str(detail_setting.get("type", "")) == "sampler2DArray" \
			and str(detail_setting.get("value", "")) == "res://assets/render/palette_detail.png"
		check(detail_bound, "The palette binds its 9-layer detail texture array")
		check(int(Palette.faded(plain).get_shader_parameter("detail_kind")) == Palette.DETAIL_ROCK,
			"The palette keeps the kit stone's grain when faded")
		var rock: ShaderMaterial = RockSkin.material(Palette.COUNTRY)
		for twin: ShaderMaterial in [Palette.cut(rock, 4.5), Palette.faded(rock)]:
			check(int(twin.get_shader_parameter("detail_kind")) == Palette.DETAIL_ROCK,
				"A rock keeps its grain when cut or faded: its twin has none of its pictures")
	return shaded_albedo(mesh, surface, material)

func luminance(colour: Color) -> float:
	return colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722

func vertex_light(mesh: Mesh, surface: int) -> float:
	var colours: Variant = GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_COLOR]
	if not colours is PackedColorArray or (colours as PackedColorArray).is_empty():
		return 1.0
	var total: float = 0.0
	for colour: Color in colours as PackedColorArray:
		total += luminance(colour)
	return total / float((colours as PackedColorArray).size())

func shaded_albedo(mesh: Mesh, surface: int, material: ShaderMaterial) -> float:
	var tint: Color = material.get_shader_parameter("tint")
	var light: float = luminance(tint) * vertex_light(mesh, surface)
	if not bool(material.get_shader_parameter("use_texture")):
		return light
	var texture: Texture2D = material.get_shader_parameter("source_texture")
	var image: Image = GpuReadback.image(texture) if texture != null else null
	if image == null or image.is_empty():
		check(false, "The drawn material's texture can be read")
		return 0.0
	if image.is_compressed():
		image.decompress()
	var uvs: PackedVector2Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV]
	var total: float = 0.0
	for uv: Vector2 in uvs:
		var texel: Color = image.get_pixel(clampi(int(fposmod(uv.x, 1.0) * image.get_width()), 0, image.get_width() - 1),
			clampi(int(fposmod(uv.y, 1.0) * image.get_height()), 0, image.get_height() - 1))
		total += luminance(texel)
	return light * total / maxf(float(uvs.size()), 1.0)

func check_roofs() -> void:
	var layout: MapLayout = catalogue.layout
	var town: Array = catalogue.room_table.ids().filter(func(id: String) -> bool: return catalogue.field(id, "area", "") == TOWN_AREA)
	var keys: Dictionary[String, bool] = buildings.keys_among(town)
	var window := MapWindow.new()
	window.catalogue = catalogue
	window.overlay = overlay
	window.buildings = buildings
	root.add_child(window)
	var coverings: Dictionary[String, int] = {}
	var rises: Dictionary[float, bool] = {}
	var chimneys: int = 0
	var lids: int = 0
	for key: String in keys:
		var whole: Dictionary = buildings.building(key)
		var storeys: Dictionary[int, String] = {}
		for id: String in whole["rooms"]:
			storeys[layout.storey_of(id)] = id
		for level: int in storeys:
			var from: String = storeys[level]
			window.active_frame = layout.frame_of(from)
			window.origin = layout.cell_of(from)
			window.current = from
			window.horizon.level = level
			window.lowest_storey = level
			var miniature: LocalSpaceRoot
			if layout.realised(from):
				miniature = LocalSpaceRoot.new()
				miniature.space = window.active_frame
				miniature.window = window
				miniature.catalogue = catalogue
				miniature.overlay = overlay
				miniature.buildings = buildings
				miniature.levels = Vector2i(level, level)
				window.add_child(miniature)
			var roof: MapRoof = build_lid(window, miniature, key)
			check(roof != null and not roof.pieces.is_empty(), "Building %s draws a roof at storey %d" % [key, level])
			if roof != null and not roof.pieces.is_empty():
				for id: String in roof.rooms:
					if window.views.has(id):
						continue
					var view: MapRoomView = window.make_view(id, window.active_frame)
					view.build_map_room(catalogue, overlay, id, buildings)
					window.views[id] = view
				check(roof.base >= MapRoof.eave_height() - 0.001, "A new lid clears the standard wall height before fitting")
				roof.fit(window.views, catalogue)
				lids += 1
				coverings[roof.covering] = int(coverings.get(roof.covering, 0)) + 1
				rises[roof.rise] = true
				chimneys += int(check_lid(key, roof))
				check_lid_rebuild(key, roof, window, miniature)
			for view: MapRoomView in window.views.values():
				view.free()
			window.views.clear()
			if miniature != null:
				miniature.free()
			elif roof != null:
				window.roofing.roofs.erase(key)
				roof.free()
	window.free()
	check(coverings.size() >= 2, "The town's roofs vary in covering: %s" % coverings)
	check(rises.size() >= 3, "The town's roofs vary in pitch (%d pitches)" % rises.size())
	check(chimneys >= 1, "Some houses have chimneys")
	notes.append("roofs: %d lids, %s coverings, %d ridge heights, %d chimneys" % [lids, coverings, rises.size(), chimneys])
	check_plain_roofs()

func build_lid(window: MapWindow, miniature: LocalSpaceRoot, key: String) -> MapRoof:
	if miniature != null:
		miniature.roofs.erase(key)
		miniature.add_lid_for(window.current)
		return miniature.roofs.get(key)
	window.roofing.roofs.erase(key)
	window.roofing.add_roof(key)
	return window.roofing.roofs.get(key)

func check_lid(key: String, roof: MapRoof) -> bool:
	var lid: MeshInstance3D = roof.pieces[0]
	var box: AABB = lid.transform * lid.mesh.get_aabb()
	var wall_top: float = -INF
	for top: float in roof.tops.values():
		wall_top = maxf(wall_top, top)
	check(roof.rooms.all(func(id: String) -> bool: return roof.tops.has(id)), "The lid of %s is fitted against all of its rooms" % key)
	check(absf(box.position.y - wall_top) < 0.01 and absf(box.position.y - roof.base) < 0.01,
		"The lid of %s sits on its walls' top (eave %.2f, wall %.2f)" % [key, box.position.y, wall_top])
	check(absf(box.end.y - (roof.base + roof.rise)) < 0.01, "The lid of %s reaches its own ridge (%.2f)" % [key, box.end.y])
	var cloth: bool = MARQUEE in roof.rooms or roof.rooms.all(func(id: String) -> bool:
		return BakedRooms.word(catalogue, id, "wall_look") in MapRoof.CLOTH_LOOKS)
	if NatureMeshes.mesh("roof_gable") != null:
		var material := lid.material_override as ShaderMaterial
		var grain: int = Palette.DETAIL_NONE if cloth else int(roof.covering_kind()["detail"])
		if roof.covering == "stone" and not cloth:
			check(material != null and material.shader == HouseScans.RELIEF_SHADER,
				"The stone lid of %s is drawn with the scanned stone" % key)
		else:
			check(material != null and int(material.get_shader_parameter("detail_kind")) == grain,
				"The lid is drawn with its covering's grain (%s)" % roof.covering)
		var parts: Array[String] = []
		for piece: MeshInstance3D in roof.pieces:
			parts.append(str(piece.name))
		if cloth:
			check(roof.covering == MapRoof.CLOTH_COVERING and parts.has("Slopes") and not parts.has("Roof"),
				"The lid of %s, a room of cloth, is a %s roof of cloth, not the town kit: %s" % [key, roof.covering, parts])
		elif roof.covering == "stone":
			check(parts.has("StoneRoof") and parts.has("StoneDeck") and not parts.has("Roof"),
				"The stone lid of %s is built as stone parapet and deck, not the town kit: %s" % [key, parts])
		else:
			check(parts.has("Roof") and not parts.has("Slopes") and not parts.has("Gables"),
				"The lid of %s is built from the town kit's pieces: %s" % [key, parts])
	var chimney := lid.get_node_or_null("Chimney") as MeshInstance3D
	if chimney != null:
		var stack: AABB = (lid.transform * chimney.transform) * chimney.mesh.get_aabb()
		check(stack.position.y >= roof.base + 0.25, "A chimney on %s stands on the roof, clear of the walls (%.2f)" % [key, stack.position.y])
		check(stack.end.y > roof.base + 0.5 and stack.end.y < roof.base + roof.rise + 1.6,
			"A chimney on %s rises through its roof (%.2f)" % [key, stack.end.y])
		check(roof.covering != "slate", "Chimneys stand only on a thatched or shingled house")
	return chimney != null

func check_lid_rebuild(key: String, roof: MapRoof, window: MapWindow, miniature: LocalSpaceRoot) -> void:
	var lid: MeshInstance3D = roof.pieces[0]
	var again: MapRoof = build_lid(window, miniature, key)
	check(again != null and not again.pieces.is_empty(), "The roof of %s can be built again" % key)
	if again == null:
		return
	if not again.pieces.is_empty():
		again.fit(window.views, catalogue)
		var other: MeshInstance3D = again.pieces[0]
		check(again.covering == roof.covering and is_equal_approx(again.rise, roof.rise)
			and again.transform == roof.transform and other.material_override == lid.material_override
			and other.transform == lid.transform and other.mesh.get_aabb() == lid.mesh.get_aabb()
			and other.has_node("Chimney") == lid.has_node("Chimney"),
			"Building %s gets the same roof on the same storey every time" % key)
	again.free()
	if miniature == null:
		window.roofing.roofs.erase(key)
	else:
		miniature.roofs.erase(key)

func check_plain_roofs() -> void:
	var look: Dictionary = {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY}
	var plain_tints: Dictionary[String, bool] = {}
	for covering: String in MapRoof.COVERINGS:
		var plain := MapRoof.new()
		root.add_child(plain)
		plain.anchor_id = "plain"
		plain.covering = covering
		var present: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true}
		var reach: Dictionary[Vector3i, Array] = {Vector3i.ZERO: [true, true, true, true]}
		plain.build_plain_roof([Vector3i.ZERO], present, reach, Vector3i.ZERO, true, look)
		var slopes: MeshInstance3D = plain.pieces[0] if not plain.pieces.is_empty() else null
		var shaded := slopes.material_override as ShaderMaterial if slopes != null else null
		check(shaded != null and str(slopes.name) == "Slopes", "The plain %s lid's slopes are drawn through the palette" % covering)
		if shaded != null:
			check(int(shaded.get_shader_parameter("detail_kind")) == int(MapRoof.COVERINGS[covering]["detail"]),
				"with the %s grain" % covering)
			check(shaded.shader == Palette.BOTH_SHADER, "from both faces")
			plain_tints[str(shaded.get_shader_parameter("tint"))] = true
		plain.free()
	check(plain_tints.size() == MapRoof.COVERINGS.size(), "and in each covering's colour: %d" % plain_tints.size())
