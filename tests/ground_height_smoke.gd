# tier: map
extends "res://tests/test_support.gd"

# The one ground-height function (GroundHeight, docs/tasks/archive/height-field/SPEC.md sections 1 and 2; step 2a).
#
#   ./run.sh --headless --script tests/ground_height_smoke.gd -- --map=$(tools/store_paths.py map)
#
# No fine grid is baked yet (step 1), so the fine path is tried on made-up grids:
#   a  a small made-up surface, its height_fine.bin written to a temp folder (deflate and zstd) and read back by
#      WorldSurface.read_fine(): GroundHeight.at() against an independent reading of the TRIANGLES the land's mesh has
#      (R1: each quad of four points cut by the parity of its index, a checkerboard), at a point's own place (a texel
#      centre) and between, on both diagonals; the sea's level outside the box; the edge's value continued inside it;
#   b  the shader's formula: the near texture (re-centred only past 24 cells) read by LandHeight.near_height() and
#      weighed by near_weight() through LandHeight, the CPU copy of world_terrain.gdshader's land_height(), against
#      at() at the grid's points, LandHeight.drawn_at() (the mesh's triangles) against at() between them, and eased to
#      the coarse surface over its last two cells;
#   c  lattice() against at() at each of its points;
#   d  a bake without the fine grid: a world folder whose world.json names no height_fine, or whose height.bin is not
#      detail_baked, is refused by WorldSurface.load_file() (`error` set, no ground on it), and a fine-less surface is no land
#      to GroundHeight (BAKE.15: no coarse reading);
#   f  the mesh: LandRings.arrays() of ring 0 (GRID_FINE quads, FINEST apart) with its vertices raised to the grid's
#      points, as the vertex shader raises them, is the very surface at() answers: at() equals the mesh's own triangle at
#      fixed points on both diagonals, the vertices stand on the grid's points, and the parity of a quad is the grid's;
#   e  the real map with a grid made of today's heights, four times finer: floor_of() of a room is at() at its middle and
#      heights.json's floor off storey 0 (a made-up entry); 50 rooms' floor meshes (GroundProducer.relief_arrays() over
#      TerrainFacts.relief_of() and land_edge()) have each vertex at at(); the ways up and down of the block stand
#      within 0.3 of the ground under them (their recorded foot, WayShape.foot_of(), against GroundHeight.drawn_floor()).

const MapSource = preload("res://tests/map_source.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LandRings = preload("res://src/runtime/world/land_rings.gd")

var failed: bool = false
var temp: String = "user://ground_height_smoke_%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

## The made-up grid's height at point (i, j): a smooth hill with a ripple, so that bilinear reads differ from nearest.
static func made_up(i: int, j: int) -> float:
	return 40.0 + 25.0 * sin(i * 0.07) * cos(j * 0.05) + 3.0 * sin(i * 0.9 + j * 0.4)

## A surface of `wide` x `deep` cells from (west, north), with a fine grid of made_up() points, and the coarse image the
## mean of 4 x 4 of them (height.bin derived). Not read from a file: loaded is set by hand.
func made_surface(west: int, north: int, wide: int, deep: int) -> WorldSurfaceScript:
	var surface := WorldSurfaceScript.new()
	surface.west = west
	surface.north = north
	surface.east = west + wide - 1
	surface.south = north - deep + 1
	surface.width = wide
	surface.height = deep
	surface.texels = 2
	var fine := Image.create(wide * 8, deep * 8, false, Image.FORMAT_RH)
	for j: int in range(deep * 8):
		for i: int in range(wide * 8):
			fine.set_pixel(i, j, Color(made_up(i, j), 0.0, 0.0))
	surface.fine = fine
	var coarse := Image.create(wide * 2, deep * 2, false, Image.FORMAT_RH)
	for j: int in range(deep * 2):
		for i: int in range(wide * 2):
			var total: float = 0.0
			for dj: int in range(4):
				for di: int in range(4):
					total += fine.get_pixel(i * 4 + di, j * 4 + dj).r
			coarse.set_pixel(i, j, Color(total / 16.0, 0.0, 0.0))
	surface.baked = coarse
	surface.heights = coarse
	surface.loaded = true
	return surface

## at()'s answer by the book: the four points round (x, z), by SPEC section 1's arithmetic, in plain GDScript.
func by_the_book(fine: Image, west: int, north: int, wide: int, deep: int, x: float, z: float) -> float:
	var east: float = x / 16.0
	var up: float = -z / 16.0
	if east < west - 0.5 or east > west + wide - 0.5 or up > north + 0.5 or up < north - deep + 0.5:
		return 0.0
	var fi: float = (east - (west - 0.5)) * 8.0 - 0.5
	var fj: float = ((north + 0.5) - up) * 8.0 - 0.5
	var i0: int = floori(fi)
	var j0: int = floori(fj)
	var tx: float = fi - i0
	var ty: float = fj - j0
	var last_i: int = wide * 8 - 1
	var last_j: int = deep * 8 - 1
	var v := func(i: int, j: int) -> float: return fine.get_pixel(clampi(i, 0, last_i), clampi(j, 0, last_j)).r
	var h00: float = v.call(i0, j0)
	var h10: float = v.call(i0 + 1, j0)
	var h01: float = v.call(i0, j0 + 1)
	var h11: float = v.call(i0 + 1, j0 + 1)
	# The mesh's triangles, written out again here (the checkerboard: a quad whose indices sum even is cut 00-11).
	if (i0 + j0) % 2 == 0:
		return h00 + tx * (h10 - h00) + ty * (h11 - h10) if tx >= ty else h00 + ty * (h01 - h00) + tx * (h11 - h01)
	return h00 + tx * (h10 - h00) + ty * (h01 - h00) if tx + ty <= 1.0 else h11 + (1.0 - tx) * (h01 - h11) + (1.0 - ty) * (h10 - h11)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(temp)
	part_a()
	part_b()
	part_b_coarse()
	part_c()
	part_d()
	part_f()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	await part_e(map_path)
	print("Ground height smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- a: the file and at() --------------------------------------------------------------------------------------------------

func part_a() -> void:
	var surface: WorldSurfaceScript = made_surface(-5, 7, 20, 15)
	var raw: PackedByteArray = surface.fine.get_data()
	for codec: String in ["deflate", "zstd"]:
		var packed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD if codec == "zstd" else FileAccess.COMPRESSION_DEFLATE)
		var file := FileAccess.open(temp.path_join("height_fine_%s.bin" % codec), FileAccess.WRITE)
		file.store_buffer(packed)
		file.close()
		var spec: Dictionary = {"file": "height_fine_%s.bin" % codec, "width": 160, "height": 120, "points_per_cell": 8, "codec": codec}
		var reader := WorldSurfaceScript.new()
		reader.west = -5
		reader.width = 20
		reader.height = 15
		var image: Image = reader.read_fine(temp, spec)
		check(image != null and image.get_width() == 160 and image.get_height() == 120 and image.get_format() == Image.FORMAT_RH
			and image.get_data() == raw, "height_fine.bin (%s) reads back as the float16 image written" % codec)
	var short := WorldSurfaceScript.new()
	short.width = 20
	short.height = 15
	check(short.read_fine(temp, {"file": "height_fine_deflate.bin", "width": 160, "height": 119, "points_per_cell": 8, "codec": "deflate"}) == null
		and not short.fine_error.is_empty(), "a grid that does not cover the box is refused: %s" % short.fine_error)
	check(short.read_fine(temp, {"file": "missing.bin", "width": 160, "height": 120, "points_per_cell": 8}) == null,
		"a missing height_fine.bin leaves no grid")
	var ground := GroundHeight.new()
	ground.attach(surface)
	check(ground.land.source == GroundHeight.Source.FINE and ground.has_fine(), "a surface with a fine grid is read FINE")
	# A point's own place: texel (i, j) stands at east = west - 0.5 + (i + 0.5) / 8, north = north + 0.5 - (j + 0.5) / 8.
	var worst: float = 0.0
	for pair: Array in [[0, 0], [3, 5], [159, 119], [80, 60], [17, 101], [159, 0], [0, 119]]:
		var x: float = (-5 - 0.5 + (pair[0] + 0.5) / 8.0) * 16.0
		var z: float = -(7 + 0.5 - (pair[1] + 0.5) / 8.0) * 16.0
		worst = maxf(worst, absf(ground.at(x, z) - surface.fine.get_pixel(pair[0], pair[1]).r))
	check(worst < 0.0005, "at() at a point's own place is that point's value (worst %.5f)" % worst)
	worst = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	for k: int in range(400):
		var x: float = rng.randf_range(-5.6, 14.6) * 16.0
		var z: float = -rng.randf_range(-7.6, 7.6) * 16.0
		worst = maxf(worst, absf(ground.at(x, z) - by_the_book(surface.fine, -5, 7, 20, 15, x, z)))
	check(worst < 0.0005, "at() equals the mesh's triangle (checkerboard cut) of the four points round it, 400 points, inside and past the edge (worst %.5f)" % worst)
	# Both diagonals: a point in the middle of an even quad's two triangles, and of an odd quad's, where bilinear is off.
	var even_cut: float = 0.0
	var odd_cut: float = 0.0
	var bilinear_off: float = 0.0
	for pair: Array in [[40, 40], [41, 40], [60, 61], [61, 61], [22, 83], [23, 83]]:
		for corner: Vector2 in [Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.25, 0.25), Vector2(0.75, 0.75)]:
			var x: float = (-5 - 0.5 + (pair[0] + corner.x + 0.5) / 8.0) * 16.0
			var z: float = -(7 + 0.5 - (pair[1] + corner.y + 0.5) / 8.0) * 16.0
			var h00: float = surface.fine.get_pixel(pair[0], pair[1]).r
			var h10: float = surface.fine.get_pixel(pair[0] + 1, pair[1]).r
			var h01: float = surface.fine.get_pixel(pair[0], pair[1] + 1).r
			var h11: float = surface.fine.get_pixel(pair[0] + 1, pair[1] + 1).r
			var cut: float = ground.at(x, z)
			var bilinear: float = lerpf(lerpf(h00, h10, corner.x), lerpf(h01, h11, corner.x), corner.y)
			var along_ne_sw: float = absf(cut - (h00 + corner.x * (h10 - h00) + corner.y * (h01 - h00))) if corner.x + corner.y <= 1.0 \
				else absf(cut - (h11 + (1.0 - corner.x) * (h01 - h11) + (1.0 - corner.y) * (h10 - h11)))
			var along_nw_se: float = absf(cut - (h00 + corner.x * (h10 - h00) + corner.y * (h11 - h10))) if corner.x >= corner.y \
				else absf(cut - (h00 + corner.y * (h01 - h00) + corner.x * (h11 - h01)))
			if (pair[0] + pair[1]) % 2 == 0:
				even_cut = maxf(even_cut, along_nw_se)
			else:
				odd_cut = maxf(odd_cut, along_ne_sw)
			bilinear_off = maxf(bilinear_off, absf(cut - bilinear))
	check(even_cut < 0.0005 and odd_cut < 0.0005, "an even quad is cut north-west to south-east and an odd one north-east to south-west (worst %.5f, %.5f)" % [even_cut, odd_cut])
	check(bilinear_off > 0.001, "and that is not the bilinear patch (it stands off it by up to %.3f)" % bilinear_off)
	check(ground.at(-100.0 * 16.0, 0.0) == 0.0 and ground.at(0.0, 100.0 * 16.0) == 0.0 and ground.at(30.0 * 16.0, 0.0) == 0.0,
		"outside the box it is the sea's level, 0")
	var edge: float = ground.at((-5 - 0.5) * 16.0 + 0.5, 0.0)
	check(absf(edge - lerpf(surface.fine.get_pixel(0, 59).r, surface.fine.get_pixel(0, 60).r, 0.5)) < 0.0005 and edge != 0.0, "inside the box, past the first point, the edge's value goes on to the box's edge")
	check(absf(ground.at_local(Vector2(32.0, -16.0), Vector3i(2, 3, 0)) - ground.at(32.0 + 32.0, -16.0 - 48.0)) < 1e-6,
		"at_local() is at() of the point from the origin cell")
	check(absf(ground.at_cell(Vector3i(4, -2, 0)) - ground.at(64.0, 32.0)) < 1e-6, "at_cell() is at() at the cell's middle")

# --- b: the shader's formula -----------------------------------------------------------------------------------------------

func part_b() -> void:
	var surface: WorldSurfaceScript = made_surface(0, 119, 130, 120)
	var ground := GroundHeight.new()
	ground.attach(surface)
	check(ground.has_fine() and NearWindow.of(ground).texture == null, "no near texture before the camera is followed")
	check(NearWindow.of(ground).follow(Vector2(60.0, 60.0)) and NearWindow.of(ground).texture != null and NearWindow.of(ground).image.get_width() == 768,
		"the near texture is made 768 points square round the camera")
	var middle: Vector2 = NearWindow.of(ground).middle
	check(not NearWindow.of(ground).follow(middle + Vector2(23.0, -23.0)), "the camera 23 cells off the middle leaves the window where it is")
	var rect: Vector4 = NearWindow.of(ground).rect()
	var land := LandHeight.new()
	land.heights = surface.baked
	land.box = Vector4(0.0, 119.0, 130.0, 120.0)
	land.origin = Vector2.ZERO
	land.near = NearWindow.of(ground).image
	land.near_rect = rect
	land.on = false
	var worst: float = 0.0
	var points: int = 0
	var between: float = 0.0
	land.on = true
	land.base = 0.0
	for dx: float in [-30.0, -11.5, -2.3, 0.0, 7.7, 29.9]:
		for dz: float in [-31.0, -9.2, 0.0, 4.4, 28.8]:
			var cell := Vector2(middle.x + dx, middle.y + dz)
			var xz := Vector2(cell.x * 16.0, -cell.y * 16.0)
			# At the grid's own point nearest (a vertex of the mesh) the shader's height is exactly at().
			var point := Vector2(roundf((xz.x - 1.0) / 2.0) * 2.0 + 1.0, roundf((xz.y - 1.0) / 2.0) * 2.0 + 1.0)
			worst = maxf(worst, absf(land.land_height(point) - ground.at(point.x, point.y)))
			# And between the points, the triangles the mesh draws are at() (the texture's bilinear is not).
			between = maxf(between, absf(land.drawn_at(xz) - ground.at(xz.x, xz.y)))
			points += 1
	check(worst < 0.01, "LandHeight (the shader's formula) equals at() at the grid's points near %d fixed places in the window (worst %.4f)" % [points, worst])
	check(between < 0.01, "and LandHeight.drawn_at() (the mesh's triangles) equals at() between the points at the same %d places (worst %.4f)" % [points, between])
	# The shader's base as it is drawn (BUGHUNT 1.3 / 8.2): `base` under a plate, none on a cell the land owns (base * (1 - owned)), and
	# ring 0's land read off the fine ground. With base 0 above, a walker 0.30 under every owned cell went unseen.
	land.base = -SurfaceRank.LAND_UNDER
	land.ground = ground
	var owned_bytes := PackedByteArray()
	owned_bytes.resize(130 * 120)
	for index: int in range(owned_bytes.size()):
		owned_bytes[index] = 255 if (index % 130) % 2 == 0 else 0
	land.owned = Image.create_from_data(130, 120, false, Image.FORMAT_R8, owned_bytes)
	var base_worst: float = 0.0
	var owned_seen: int = 0
	var plated_seen: int = 0
	for dx: float in [-30.0, -11.5, -2.3, 0.0, 1.0, 7.7, 29.9]:
		for dz: float in [-31.0, -9.2, 0.0, 4.4, 28.8]:
			var cell := Vector2(middle.x + dx, middle.y + dz)
			var xz := Vector2(cell.x * 16.0, -cell.y * 16.0)
			var is_owned: bool = floori(cell.x - land.box.x + 0.5) % 2 == 0
			var expected: float = ground.at(xz.x, xz.y) + (0.0 if is_owned else -SurfaceRank.LAND_UNDER)
			if is_owned:
				owned_seen += 1
			else:
				plated_seen += 1
			base_worst = maxf(base_worst, absf(land.drawn_at(xz) - expected))
	check(owned_seen > 0 and plated_seen > 0 and base_worst < 0.01,
		"LandHeight.drawn_at() lays the land %.2f under a plate and not on an owned cell (%d owned, %d plated, worst %.4f)" % [
			SurfaceRank.LAND_UNDER, owned_seen, plated_seen, base_worst])
	land.ground = null
	land.owned = null
	land.base = 0.0
	land.on = false
	# The window's last two cells: eased to the coarse surface; at its very edge the coarse surface alone.
	var edge_cell := Vector2(rect.x + 0.0, middle.y)
	var far_xz := Vector2(edge_cell.x * 16.0, -edge_cell.y * 16.0)
	check(absf(land.land_height(far_xz) - land.land_height_far(far_xz)) < 1e-4, "at the window's edge the land is the coarse surface")
	var one_in := Vector2(rect.x + 1.0, middle.y)
	var one_xz := Vector2(one_in.x * 16.0, -one_in.y * 16.0)
	var weight: float = LandHeight.near_weight(rect, one_in)
	var expect: float = lerpf(land.land_height_far(one_xz), LandHeight.near_height(NearWindow.of(ground).image, rect, one_in), weight)
	check(weight > 0.4 and weight < 0.6 and absf(land.land_height(one_xz) - expect) < 1e-4, "one cell in it is halfway (%.2f) between the two" % weight)
	# Re-centred past 24 cells, the new window answers the same heights.
	check(NearWindow.of(ground).follow(middle + Vector2(40.0, 0.0)) and NearWindow.of(ground).middle.x > middle.x, "past 24 cells the window is put in the middle again")
	land.near_rect = NearWindow.of(ground).rect()
	var cell2 := NearWindow.of(ground).middle + Vector2(3.3, -5.1)
	var xz2 := Vector2(cell2.x * 16.0, -cell2.y * 16.0)
	var point2 := Vector2(roundf((xz2.x - 1.0) / 2.0) * 2.0 + 1.0, roundf((xz2.y - 1.0) / 2.0) * 2.0 + 1.0)
	check(absf(land.land_height(point2) - ground.at(point2.x, point2.y)) < 0.01, "and its heights are still at()'s")

## b, without a fine grid: no land (BAKE.15: Source.COARSE is gone; WorldSurface.load_file() refuses such a bake, part_d), so
## no near texture is cut and the ground is the sea's level.
func part_b_coarse() -> void:
	var surface: WorldSurfaceScript = made_surface(0, 119, 130, 120)
	surface.fine = null
	var ground := GroundHeight.new()
	ground.attach(surface)
	check(ground.land.source == GroundHeight.Source.NONE and not ground.has_grid() and not ground.has_land(),
		"a surface with no fine grid is no land to the ground (no coarse reading)")
	check(not NearWindow.of(ground).follow(Vector2(60.0, 60.0)) and NearWindow.of(ground).texture == null and ground.at_cell(Vector3i(60, 60, 0)) == 0.0,
		"no near texture is cut and the ground is the sea's level")

# --- c: the lattice ---------------------------------------------------------------------------------------------------------

func part_c() -> void:
	var surface: WorldSurfaceScript = made_surface(3, 12, 12, 10)
	var ground := GroundHeight.new()
	ground.attach(surface)
	var origin := Vector2(5.0 * 16.0 - 9.0, -9.0 * 16.0 - 9.0)
	var lattice: PackedFloat32Array = ground.lattice(origin, 1.0, 19)
	var worst: float = 0.0
	for j: int in range(19):
		for i: int in range(19):
			worst = maxf(worst, absf(lattice[j * 19 + i] - ground.at(origin.x + i, origin.y + j)))
	check(lattice.size() == 361 and worst < 0.0005, "lattice() has at() at each of its 19 x 19 points (worst %.5f)" % worst)
	var edge: PackedFloat32Array = ground.lattice(Vector2(1.0 * 16.0, -12.0 * 16.0 - 40.0), 2.0, 40)
	var off: float = 0.0
	for j: int in range(40):
		for i: int in range(40):
			off = maxf(off, absf(edge[j * 40 + i] - ground.at(16.0 + i * 2.0, -12.0 * 16.0 - 40.0 + j * 2.0)))
	check(off < 0.0005, "and past the box's north-west corner (the sea, the clamped edge) as well (worst %.5f)" % off)

# --- f: the mesh -----------------------------------------------------------------------------------------------------------

## The height of a mesh's own triangles at (x, z), from its arrays: the quad the point is in (ring `centre`, `grid` quads of
## `spacing`), the two triangles the index list has for it, and the plane of the one the point is in. NAN where none is.
static func mesh_height(arrays: Array, grid: int, spacing: float, centre: Vector2, x: float, z: float) -> float:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var half: float = grid * spacing * 0.5
	var fi: float = (x - centre.x + half) / spacing
	var fj: float = (z - centre.y + half) / spacing
	var qi: int = clampi(floori(fi), 0, grid - 1)
	var qj: int = clampi(floori(fj), 0, grid - 1)
	var start: int = (qj * grid + qi) * 6
	for t: int in range(2):
		var a: Vector3 = vertices[indices[start + t * 3]]
		var b: Vector3 = vertices[indices[start + t * 3 + 1]]
		var c: Vector3 = vertices[indices[start + t * 3 + 2]]
		var p := Vector2(x - centre.x, z - centre.y)
		var v0 := Vector2(b.x - a.x, b.z - a.z)
		var v1 := Vector2(c.x - a.x, c.z - a.z)
		var v2 := p - Vector2(a.x, a.z)
		var det: float = v0.x * v1.y - v1.x * v0.y
		var u: float = (v2.x * v1.y - v1.x * v2.y) / det
		var w: float = (v0.x * v2.y - v2.x * v0.y) / det
		if u >= -1e-6 and w >= -1e-6 and u + w <= 1.0 + 1e-6:
			return a.y + u * (b.y - a.y) + w * (c.y - a.y)
	return NAN

func part_f() -> void:
	var surface: WorldSurfaceScript = made_surface(0, 119, 130, 120)
	var ground := GroundHeight.new()
	ground.attach(surface)
	var grid: int = LandRings.GRID_FINE
	var spacing: float = LandRings.FINEST
	var arrays: Array = LandRings.arrays(grid, spacing, Rect2i())
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(vertices.size() == (grid + 1) * (grid + 1) + 4 * (grid + 1) and indices.size() == grid * grid * 6 + 4 * grid * 12,
		"ring 0 is %d x %d quads (%d units), with a skirt of four loops: %d vertices, %d triangles" % [grid, grid, int(grid * spacing), vertices.size(), indices.size() / 3])
	var centre := Vector2(LandRings.LATTICE + 4.0 * 150.0, LandRings.LATTICE - 4.0 * 250.0)
	var on_points: bool = true
	var parity_ok: bool = true
	var side: int = grid + 1
	for j: int in range(0, side, 7):
		for i: int in range(0, side, 7):
			var x: float = centre.x + vertices[j * side + i].x
			var z: float = centre.y + vertices[j * side + i].z
			# Texel t stands at x = 16 * west + 2 t - 7 (west 0), z = -16 * north + 2 t - 7 - ... = 2 u - 7 - 16 * north.
			var tx: float = (x + 7.0) / 2.0
			var tz: float = (z + 7.0 + 16.0 * 119.0) / 2.0
			on_points = on_points and is_equal_approx(tx, roundf(tx)) and is_equal_approx(tz, roundf(tz))
			parity_ok = parity_ok and ((int(roundf(tx)) + int(roundf(tz))) & 1) == ((i + j) & 1)
	check(on_points, "ring 0's vertices stand on the grid's points (odd units)")
	check(parity_ok, "and the parity of a vertex's index i + j is its grid point's, so the checkerboard is the grid's")
	# The vertex shader's work: each vertex raised to the near texture's value at it, which at a point is the point's own.
	var raised := PackedVector3Array(vertices)
	var rise: Callable = func(k: int) -> void:
		var x: float = centre.x + vertices[k].x
		var z: float = centre.y + vertices[k].z
		var fi: int = roundi((x + 7.0) / 2.0)
		var fj: int = roundi((z + 7.0 + 16.0 * 119.0) / 2.0)
		raised[k] = Vector3(vertices[k].x, surface.fine.get_pixel(clampi(fi, 0, 1039), clampi(fj, 0, 959)).r, vertices[k].z)
	for k: int in range(side * side):
		rise.call(k)
	arrays[Mesh.ARRAY_VERTEX] = raised
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var worst: float = 0.0
	var even_points: int = 0
	var odd_points: int = 0
	var checked: int = 0
	for k: int in range(600):
		var x: float = centre.x + rng.randf_range(-180.0, 180.0)
		var z: float = centre.y + rng.randf_range(-180.0, 180.0)
		var cut: float = mesh_height(arrays, grid, spacing, centre, x, z)
		if is_nan(cut):
			continue
		var tx: int = floori((x + 7.0) / 2.0)
		var tz: int = floori((z + 7.0 + 16.0 * 119.0) / 2.0)
		if (tx + tz) % 2 == 0:
			even_points += 1
		else:
			odd_points += 1
		worst = maxf(worst, absf(cut - ground.at(x, z)))
		checked += 1
	check(checked == 600 and worst < 0.001, "at() equals the mesh's own triangle at 600 fixed points of ring 0 (worst %.5f)" % worst)
	check(even_points > 100 and odd_points > 100, "on both diagonals (%d even quads, %d odd)" % [even_points, odd_points])
	# lattice() on the triangles: the same points through the lattice read.
	var origin := Vector2(centre.x - 40.0 + 0.37, centre.y - 40.0 + 0.61)
	var lattice: PackedFloat32Array = ground.lattice(origin, 0.9, 80)
	var lworst: float = 0.0
	for j: int in range(80):
		for i: int in range(80):
			lworst = maxf(lworst, absf(lattice[j * 80 + i] - mesh_height(arrays, grid, spacing, centre, origin.x + i * 0.9, origin.y + j * 0.9)))
	check(lworst < 0.001, "and so does lattice(), 80 x 80 points off the grid's points (worst %.5f)" % lworst)
	var outer: Array = LandRings.arrays(LandRings.grid(1), LandRings.spacing(1), LandRings.hole(1))
	var outer_vertices: PackedVector3Array = outer[Mesh.ARRAY_VERTEX]
	var outer_indices: PackedInt32Array = outer[Mesh.ARRAY_INDEX]
	var outer_half: float = LandRings.half(1)
	var step: float = LandRings.spacing(1)
	var odd_cut: bool = false
	var even_cut: bool = false
	for quad: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(5, 6)]:
		var north_west := Vector2(quad.x * step - outer_half, quad.y * step - outer_half)
		var diagonal: Array[Vector2] = quad_diagonal(outer_vertices, outer_indices, north_west, step)
		var even: bool = ((quad.x + quad.y) & 1) == 0
		var wanted: Array[Vector2] = []
		if even:
			wanted.append_array([north_west, north_west + Vector2(step, step)])
		else:
			wanted.append_array([north_west + Vector2(step, 0.0), north_west + Vector2(0.0, step)])
		var cut: bool = diagonal.size() == 2 and wanted.has(diagonal[0]) and wanted.has(diagonal[1])
		if even:
			even_cut = even_cut or cut
		else:
			odd_cut = odd_cut or cut
		check(cut, "ring 1's quad (%d, %d) is cut %s" % [quad.x, quad.y, "north-west to south-east" if even else "north-east to south-west"])
	check(even_cut and odd_cut, "ring 1 has both cuts")
	# Front faces: every triangle of the surface (not the skirt) runs clockwise seen from above (+y).
	var clockwise: bool = true
	for t: int in range(grid * grid * 2):
		var a: Vector3 = vertices[indices[t * 3]]
		var b: Vector3 = vertices[indices[t * 3 + 1]]
		var c: Vector3 = vertices[indices[t * 3 + 2]]
		# Seen from above with east to the right and south down the screen: clockwise is a positive cross of (b - a) x (c - a).
		clockwise = clockwise and ((b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x)) > 0.0
	check(clockwise, "and every face of the surface looks up (clockwise from above)")

static func quad_diagonal(vertices: PackedVector3Array, indices: PackedInt32Array, north_west: Vector2, step: float) -> Array[Vector2]:
	var inside := Rect2(north_west - Vector2.ONE * 0.001, Vector2.ONE * (step + 0.002))
	var seen: Dictionary[Vector2, int] = {}
	var triangles: int = 0
	for t: int in range(indices.size() / 3):
		var corners: Array[Vector2] = []
		for k: int in range(3):
			var v: Vector3 = vertices[indices[t * 3 + k]]
			corners.append(Vector2(v.x, v.z))
		if not (inside.has_point(corners[0]) and inside.has_point(corners[1]) and inside.has_point(corners[2])):
			continue
		if corners[0] == corners[1] or corners[1] == corners[2] or corners[0] == corners[2]:
			continue
		triangles += 1
		for corner: Vector2 in corners:
			seen[corner] = seen.get(corner, 0) + 1
	var shared: Array[Vector2] = []
	if triangles != 2:
		return shared
	for corner: Vector2 in seen:
		if seen[corner] == 2:
			shared.append(corner)
	return shared

# --- d: a bake without the fine grid is refused ---------------------------------------------------------------------------

## A world folder whose world.json names no height_fine (or whose height.bin is not marked detail_baked) does not load: `error`
## says why, `loaded` stays false and no ground is built on it (BAKE.15).
func part_d() -> void:
	var folder: String = temp.path_join("no_fine")
	DirAccess.make_dir_recursive_absolute(folder)
	var heights := PackedByteArray()
	heights.resize(4 * 2 * 3 * 2 * 2)
	var ground_bytes := PackedByteArray()
	ground_bytes.resize(4 * 3 * 3)
	var files: Dictionary = {"height.bin": heights, "ground.bin": ground_bytes}
	for name: String in files:
		var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
		file.store_buffer((files[name] as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE))
		file.close()
	var world: Dictionary = {"schema": WorldSurfaceScript.SCHEMA, "box": {"west": 0, "east": 3, "south": 0, "north": 2},
		"height": {"file": "height.bin", "texels_per_room": 2, "width": 8, "height": 6, "detail_baked": true},
		"ground": {"file": "ground.bin", "width": 4, "height": 3}}
	for case: Array in [["no height_fine", world, "no fine grid"], ["detail_baked unset", undetailed(world), "detail_baked"]]:
		AtomicFile.write_text(folder.path_join("world.json"), JSON.stringify(case[1]))
		BakedFixture.twin(folder.path_join("world.json"))
		var surface := WorldSurfaceScript.new()
		var read: bool = surface.load_file(folder.path_join("world.json"))
		var ground := GroundHeight.new()
		ground.attach(surface)
		check(not read and not surface.loaded and surface.error.contains(str(case[2])) and not ground.has_land(),
			"a world folder with %s is refused (%s) and no ground is built on it" % [case[0], surface.error])
	var surface: WorldSurfaceScript = made_surface(0, 9, 12, 10)
	surface.info = {"schema": 1}
	check(not surface.load_fine(temp), "a world.json without height_fine reads no fine grid")
	var sampled := GroundHeight.new()
	sampled.attach_sampler(func(x: int, y: int) -> float: return x * 10.0 + y)
	check(sampled.land.source == GroundHeight.Source.SAMPLER and sampled.at_cell(Vector3i(3, 4, 0)) == 34.0 and sampled.at(3 * 16.0, -4 * 16.0) == 34.0
		and absf(sampled.at(3 * 16.0 + 2.0, -4 * 16.0 - 3.0) - (10.0 * 3.125 + 4.1875)) < 0.0001,
		"a made-up land is exact at a cell's middle and bilinear between the middles (x * 10 + y is linear: 35.4375 at 2 and 3 off)")
	check(GroundHeight.new().at(5.0, 5.0) == 0.0, "no land is the sea's level")

static func undetailed(world: Dictionary) -> Dictionary:
	var copy: Dictionary = world.duplicate(true)
	(copy["height"] as Dictionary)["detail_baked"] = false
	copy["height_fine"] = {"file": "height_fine.bin", "width": 32, "height": 24, "points_per_cell": 8}
	return copy

# --- e: the real map -----------------------------------------------------------------------------------------------------

## A fine grid of today's heights, four times finer: height.bin's image grown to 8 points a cell (bilinear).
func upsampled(surface: WorldSurfaceScript) -> Image:
	var image: Image = surface.baked.duplicate()
	image.convert(Image.FORMAT_RF)
	image.resize(surface.width * 8, surface.height * 8, Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RH)
	return image

## The folder of a bake to read: --fine=DIR, else step 1's trial in the storage beside the repository; "" where none.
func trial_folder() -> String:
	var candidates: Array[String] = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--fine="):
			candidates.append(argument.trim_prefix("--fine="))
	for name: String in ["step2a/trial2", "trial1"]:
		candidates.append(ProjectSettings.globalize_path("res://").path_join("../storage/height-field").path_join(name).simplify_path())
		var git: Array = []
		OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--path-format=absolute", "--git-common-dir"], git)
		if not git.is_empty():
			candidates.append(str(git[0]).strip_edges().get_base_dir().get_base_dir().path_join("storage/height-field").path_join(name))
	for folder: String in candidates:
		if FileAccess.file_exists(folder.path_join("height_fine.bin")) and FileAccess.file_exists(folder.path_join("heights.json")) \
				and FileAccess.file_exists(folder.path_join("world.json")):
			return folder
	return ""

## A real bake: heights.json's floors against at() at the room's middle, for rooms the layout holds on the world's ground
## storey and the bake stamped alone (not in `overlaps`); the grid's cores flat.
func check_baked(catalogue: MapCatalogue, layout: MapLayout, surface: WorldSurfaceScript) -> void:
	var rooms: Dictionary = surface.room_heights
	var compared: int = 0
	var worst: float = 0.0
	var off: PackedStringArray = []
	var overlapped: Dictionary = {}
	for id: String in rooms:
		if (rooms[id] as Dictionary).has("overlap"):
			overlapped[id] = true
	var step: int = maxi(rooms.size() / 400, 1)
	var index: int = 0
	for id: String in rooms:
		index += 1
		if index % step != 0 or not catalogue.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
			continue
		var middle: Vector2 = layout.rect_of(id).get_center()
		var got: float = layout.ground.at(middle.x * 16.0, -middle.y * 16.0)
		var want: float = float((rooms[id] as Dictionary)["floor"])
		compared += 1
		if absf(got - want) > worst:
			worst = absf(got - want)
		if absf(got - want) > 0.01 and off.size() < 8:
			off.append("%s %.3f vs %.3f" % [id, got, want])
	# The decks the bake fixes (settle_surface()): floor_of() is theirs, off the grid; a room of water stands at its reach level.
	var decks: int = 0
	var deck_off: PackedStringArray = []
	for id: String in surface.room_fixed:
		if not catalogue.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id):
			continue
		decks += 1
		var want: float = float((surface.room_fixed[id] as Dictionary)["floor"]) - layout.storey_of(id) * Grid.LEVEL_HEIGHT
		if absf(layout.ground.room_floor(id) - want) > 0.001 or TerrainFacts.grid_floor(layout, id):
			deck_off.append(id)
	check(decks > 20 and deck_off.is_empty(), "the bake's %d fixed floors (decks) are floor_of() and have no floor from the grid: %s" % [decks, deck_off.slice(0, 8)])
	# a room of water has one level, its reach's: its floor is that level (water_level_of(), baked_floor())
	var wet: PackedStringArray = []
	var waters: int = 0
	for id: String in surface.water_rooms:
		if not catalogue.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0 or (layout.realised(id) and not layout.ground.baked_land_room(id)):
			continue
		waters += 1
		if absf(layout.ground.room_floor(id) - surface.water_level_of(id)) > 0.001:
			wet.append(id)
	check(waters > 20 and wet.is_empty(), "and a water room's floor is its reach's level in %d water rooms: %s" % [waters, wet.slice(0, 8)])
	check(compared > 100 and off.size() < compared / 25, "the bake: at() at a room's middle is its heights.json floor, %d rooms sampled (worst %.3f; off %s)" % [compared, worst, off])

func part_e(map_path: String) -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var surface: WorldSurfaceScript = app.world_surface
	check(surface != null and surface.loaded and layout.has_land(), "the real map is loaded on the real surface")
	if surface == null or not surface.loaded:
		return
	# Today's data first: every cell's middle through at() is what land_at() gave.
	var before: Dictionary = {}
	var sample: Array[String] = []
	var step: int = maxi(catalogue.rooms.size() / 130, 1)
	var index: int = 0
	for id: String in catalogue.rooms:
		index += 1
		if index % step != 0 or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or layout.storey_of(id) != 0 \
				or layout.dims_of(id) != Vector2.ONE or bool((surface.plates.get(id, {}) as Dictionary).get("slab", false)):
			continue
		sample.append(id)
		before[id] = layout.ground.room_floor(id)
		if sample.size() >= 50:
			break
	check(sample.size() >= 40, "%d whole-cell rooms of the world's ground storey sampled" % sample.size())
	var coarse_ok: int = 0
	for id: String in sample:
		var cell: Vector3i = layout.cell_of(id)
		if absf(layout.ground.at_cell(cell) - surface.height_at(cell.x, cell.y)) < 0.001:
			coarse_ok += 1
	# With the baked grid on disk (data/world/height_fine.bin, since height-field step 4) the cell's middle is the grid's, not the coarse
	# cell mean (height.bin is derived from the grid, bands included): this holds only for data without a fine grid. Round 1.
	if surface.fine == null:
		check(coarse_ok == sample.size(), "today's data: land_at() through GroundHeight is height_at() on all %d rooms' cells" % sample.size())
	else:
		# RETIRED PIN (height tests, 2026-10-17; docs/tasks/archive/height-field/tests.md): "the cell's middle within 3 of the coarse
		# cell mean" held while a room was a flat block filling its cell. With the solved surface a plate is a blob in the
		# cell and a cut or a slope may run through the rest, so the cell's mean (height.bin, derived from the grid) is no
		# measure of the middle (one of 50 cells: a cliff room). The middle is held to the room's floor below
		# ("floor_of() is at() at the room's middle") and map-wide by tests/height_invariants_smoke.gd (plates, floors).
		var worst_mean: float = 0.0
		for id: String in sample:
			var cell: Vector3i = layout.cell_of(id)
			worst_mean = maxf(worst_mean, absf(layout.ground.at_cell(cell) - surface.height_at(cell.x, cell.y)))
		print("  the baked grid: the cell's middle against the coarse cell mean, worst %.2f of %d rooms' cells (%d equal); not held" % [worst_mean, sample.size(), coarse_ok])
	# The fine grid: a bake's, where one is at hand (--fine=DIR, else step 1's trial in storage), else today's heights made
	# four times finer.
	var kept: Array = [surface.fine, surface.room_heights, surface.room_fixed]
	var trial: String = trial_folder()
	var baked: bool = false
	if not trial.is_empty():
		var info: Variant = BakeFolder.read_world(BakeFolder.world_path(trial))
		var read: Image = surface.read_fine(trial, (info as Dictionary).get("height_fine", {})) if info is Dictionary else null
		check(read != null, "the bake's height_fine.bin in %s reads: %s" % [trial, surface.fine_error])
		if read != null:
			surface.fine = read
			var heights: Variant = BakeFolder.heights_of(trial)
			surface.room_heights = (heights as Dictionary).get("rooms", {}) if heights is Dictionary else {}
			surface.room_fixed = (heights as Dictionary).get("fixed", {}) if heights is Dictionary else {}
			baked = true
	if not baked and surface.fine != null:
		print("  (no trial bake at hand: the data's own fine grid)")
	elif not baked:
		print("  (no bake at hand: today's heights made four times finer)")
		surface.fine = upsampled(surface)
	layout.ground.attach(surface)
	check(layout.ground.has_fine(), "the layout's ground reads the fine grid")
	if baked:
		check_baked(catalogue, layout, surface)
	var floors_ok: int = 0
	var floors_off: Array[String] = []
	for id: String in sample:
		var middle: Vector2 = layout.rect_of(id).get_center()
		# A room of water stands at its reach's level (GroundHeight.baked_floor(); water.json), not at the bed the grid holds there.
		var level: float = layout.ground.reach_level(id)
		var expected: float = level if not is_nan(level) else layout.ground.at(middle.x * 16.0, -middle.y * 16.0)
		if absf(layout.ground.room_floor(id) - expected) < 0.0005:
			floors_ok += 1
		else:
			floors_off.append("%s %.3f vs %.3f (reach %s, fixed %s)" % [id, layout.ground.room_floor(id), layout.ground.at(middle.x * 16.0, -middle.y * 16.0),
				layout.ground.reach_level(id), layout.ground.is_fixed(id)])
	check(floors_ok == sample.size(), "floor_of() is at() at the room's middle on storey 0, a room of water its reach's level (%d rooms): %s" % [floors_ok, floors_off])
	var upstairs: String = ""
	for id: String in catalogue.rooms:
		if layout.frame_of(id) == MapLayout.WORLD and not layout.realised(id) and layout.storey_of(id) != 0 \
				and is_nan(surface.atop_floor(id)) and not surface.water_decks.has(id) and not surface.room_fixed.has(id):
			upstairs = id
			break
	if not upstairs.is_empty():
		# The bake writes an entry for the layout's stacked rooms too (reason "stacked:<id>", since 961d2ef57), so the real
		# room's entry is taken away here rather than looked for: this is about what a room without one reads.
		var kept_fixed: Dictionary = surface.room_fixed
		surface.room_fixed = {}
		surface.room_heights = {}
		check(is_nan(layout.ground.baked_floor(upstairs)), "a room off storey 0 with no heights.json entry has no floor from the grid (room %s)" % upstairs)
		# An entry names its storey (GroundHeight.baked_floor()): one without is of a room since put on another storey.
		surface.room_heights = {upstairs: {"floor": 91.25, "storey": layout.storey_of(upstairs) + 1}}
		check(is_nan(layout.ground.baked_floor(upstairs)), "nor with an entry naming another storey")
		surface.room_fixed = kept_fixed
		surface.room_heights = {upstairs: {"floor": 91.25, "storey": layout.storey_of(upstairs)}}
		check(is_equal_approx(layout.ground.baked_floor(upstairs), 91.25),
			"and with one naming its storey, its floor is heights.json's (room %s, storey %d)" % [upstairs, layout.storey_of(upstairs)])
	# A plate's floor is a slab where the bake says so (surface.json plates[].slab), never by the river under it alone.
	var dry: String = ""
	for id: String in sample:
		if is_nan(layout.ground.reach_level(id)) and is_nan(surface.atop_floor(id)) and not surface.water_decks.has(id) and not surface.room_fixed.has(id):
			dry = id
			break
	check(not dry.is_empty(), "a dry room on the land is in the sample")
	if not dry.is_empty():
		var kept_plates: Dictionary = surface.plates
		var land_floor: float = layout.ground.baked_floor(dry)
		surface.plates = {dry: {"f": land_floor + 7.5, "slab": true}}
		check(is_equal_approx(layout.ground.baked_floor(dry), land_floor + 7.5), "a room on a slab stands on its plate's floor (room %s)" % dry)
		surface.plates = {dry: {"f": land_floor + 7.5, "built_floor": true}}
		check(is_equal_approx(layout.ground.baked_floor(dry), land_floor), "and without the bake's word on the land (room %s)" % dry)
		surface.plates = kept_plates
	# The floor meshes.
	var vertices: int = 0
	var worst: float = 0.0
	for id: String in sample:
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id)
		var edge: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
		if edge.size() != ReliefMaths.GRID_SIZE:
			check(false, "room %s has a grid edge (size %d)" % [id, edge.size()])
			continue
		if relief.is_empty():
			relief = TerrainFacts.flat_relief(catalogue, id)
		var arrays: Array = GroundProducer.relief_arrays(relief, [] as Array[Rect2], 0.0, PackedFloat32Array(), edge)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var cell: Vector3i = layout.cell_of(id)
		var floor_y: float = layout.ground.room_floor(id)
		for point: Vector3 in points:
			var expected: float = layout.ground.at(cell.x * 16.0 + point.x, -cell.y * 16.0 + point.z)
			worst = maxf(worst, absf(floor_y + point.y - expected))
			vertices += 1
	check(vertices > 0 and worst < 0.005, "the floor meshes of %d rooms: %d vertices, each at at() (worst %.5f)" % [sample.size(), vertices, worst])
	# Cut by an opening, the vertices on the opening's lines are the bilinear of the lattice: within a hundredth.
	var any: String = sample[0]
	var cut: Array[Rect2] = [Rect2(-2.5, -1.5, 3.0, 2.0)]
	var arrays: Array = GroundProducer.relief_arrays(TerrainFacts.flat_relief(catalogue, any), cut, 0.0, PackedFloat32Array(), TerrainFacts.land_edge(catalogue, any))
	var cell: Vector3i = layout.cell_of(any)
	var cut_worst: float = 0.0
	for point: Vector3 in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		cut_worst = maxf(cut_worst, absf(layout.ground.room_floor(any) + point.y - layout.ground.at(cell.x * 16.0 + point.x, -cell.y * 16.0 + point.z)))
	check(cut_worst < 0.05, "a floor cut by an opening stands within %.3f of at() on its added lines" % cut_worst)
	# The ways up and down of the block, in open country, against the ground under their footprints.
	var overlay: MapOverlay = app.overlay
	var cache: Dictionary = {}
	var ways: int = 0
	var other: int = 0
	var out_of: Array[String] = []
	for id: String in catalogue.rooms:
		var cell_id: Vector3i = layout.cell_of(id)
		if cell_id.x < 430 or cell_id.x > 470 or cell_id.y < -75 or cell_id.y > -40 or not TerrainFacts.grid_floor(layout, id) \
				or MapPresentation.is_indoor(catalogue, overlay, id, layout):
			continue
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
		for direction: String in ["up", "down"]:
			var way: Dictionary = placed.get(direction, {})
			if way.is_empty() or WayShape.arrow_only(way) or way.has("border") \
					or str(way.get("way", "")) == "water" or (way.get("at", []) as Array).size() >= 3:
				continue
			var floor_y: float = WayShape.foot_of(way)
			if str(way.get(WayShape.FOOT_BY, "")) != WayShape.FOOT_LAND:
				other += 1
				continue
			var rect: Rect2 = WayShape.hole(way) if direction == "down" else WayShape.footprint(way)
			var low: float = INF
			for i: int in range(5):
				for j: int in range(5):
					var local := Vector3(rect.position.x + rect.size.x * i / 4.0, 0.0, rect.position.y + rect.size.y * j / 4.0)
					var at: Vector3 = WayShape.in_room(direction, way, local)
					low = minf(low, layout.ground.drawn_floor(id, at))
			ways += 1
			if absf(floor_y - low) > 0.3:
				out_of.append("%s %s %.2f" % [id, direction, floor_y - low])
	print("  (%d more ways up or down in the block are of other kinds, built at their anchors' heights)" % other)
	check(ways > 0 and out_of.is_empty(), "%d openings and stairs up or down in the block stand within 0.3 of the lowest ground under their footprint: %s" % [ways, out_of.slice(0, 10)])
	# Put the real surface back.
	surface.fine = kept[0]
	surface.room_heights = kept[1]
	surface.room_fixed = kept[2]
	layout.ground.attach(surface)
