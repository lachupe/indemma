# tier: fast
extends "res://tests/test_support.gd"

# FIX.415: a bank is one low earth bank, not a chain of boulders. Rules of BankMesh on synthetic mound pieces (no map): a run of pieces
# is ONE connected mesh; its foot follows the ground (sloped too: no floating end, no sunk middle); it is low; its ends taper; its
# outline and crest wander (no three stations on a straight line); two tiles' meshes of one bank share their border vertices; it lies on
# the land it is given wherever the land runs, a steep step under the run too (FIX.544: no sheet standing off the land); and SideDraw draws
# mound pieces as that one mesh and no stand-in layer of their own.
#
#   ./run.sh --headless --script tests/earth_bank_smoke.gd

var failed: bool = false

const SLOPE: float = 0.12   # ground rise per unit along x

func ground_at(x: float) -> float:
	return 3.0 + SLOPE * x

## The land as BankMesh.build() reads it (x, z of the mesh's frame): the sloped ground.
func land(x: float, _z: float) -> float:
	return ground_at(x)

## How high the step's land stands below the run (south, z over STEP_LINE) and above it (north): a steep step under the bank's line, east
## of STEP_FROM_X; west of it the land is level at STEP_LOW.
const STEP_LOW: float = 3.0
const STEP_HIGH: float = 9.0
const STEP_LINE: float = -10.0
const STEP_WIDTH: float = 1.5
const STEP_FROM_X: float = 12.0

func step_land(x: float, z: float) -> float:
	var step: float = clampf((STEP_LINE + STEP_WIDTH * 0.5 - z) / STEP_WIDTH, 0.0, 1.0) * clampf((x - STEP_FROM_X) / STEP_WIDTH, 0.0, 1.0)
	return lerpf(STEP_LOW, STEP_HIGH, step)

## A run of `count` pieces along x from `from`, spaced `gap`, wobbling a little across, standing on the sloped ground.
func chain(from: float, count: int, gap: float) -> Array:
	var centres := PackedVector3Array()
	var widths := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var tints := PackedColorArray()
	for k: int in range(count):
		var x: float = from + k * gap
		centres.append(Vector3(x, ground_at(x) - 0.2, -10.0 + 0.4 * sin(k * 1.7)))
		widths.append(2.0 + 0.3 * sin(k * 2.3))
		heights.append(0.7)
		tints.append(Color8(0x6b, 0x5a, 0x45))
	return [centres, widths, heights, tints]

func make(parts: Array, window: Rect2, world: Vector2 = Vector2.ZERO) -> ArrayMesh:
	return BankMesh.build(parts[0], parts[1], parts[2], parts[3], window, world, land)

func run() -> void:
	var parts: Array = chain(4.0, 9, 1.5)
	var whole: ArrayMesh = make(parts, Rect2(0, -32, 32, 32))
	check(whole != null and whole.get_surface_count() == 1, "a run of pieces makes one mesh with one surface")
	if whole == null:
		end_test(1)
		return
	var arrays: Array = whole.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(components(vertices.size(), indices) == 1, "the run is one connected mesh, no separate lumps")
	check(faces_up(vertices, indices), "every triangle faces up")
	# Height above the ground, along x.
	var top: float = -INF
	var bottom: float = INF
	var visible := PackedFloat32Array()
	for v: Vector3 in vertices:
		var off: float = v.y - ground_at(v.x)
		top = maxf(top, off)
		bottom = minf(bottom, off)
		if off > 0.02:
			visible.append(v.x)
	check(top <= 0.9 and top >= 0.3, "a low bank: highest %.2f above the ground, between 0.3 and 0.9" % top)
	check(bottom >= -(BankMesh.SINK + BankMesh.SKIRT + 0.5), "nothing sunk: lowest vertex %.2f under the ground (the hidden skirt is SINK + SKIRT deep)" % bottom)
	# No floating end: every vertex on the mesh's open rim is under the ground, so the land closes the bank all round.
	var uses: Dictionary = {}
	for t: int in range(0, indices.size(), 3):
		for k: int in range(3):
			var p: int = indices[t + k]
			var q: int = indices[t + (k + 1) % 3]
			var key := Vector2i(mini(p, q), maxi(p, q))
			uses[key] = int(uses.get(key, 0)) + 1
	var floating: int = 0
	var rim: int = 0
	for key: Vector2i in uses:
		if int(uses[key]) == 1:
			rim += 1
			for end: int in [key.x, key.y]:
				if vertices[end].y - ground_at(vertices[end].x) > 0.0:
					floating += 1
	check(rim > 0 and floating == 0, "no floating end: the rim is under the ground all round (%d rim edges, %d above)" % [rim, floating])
	# Stations along x: the crest height and the lateral extent of what stands above ground.
	var stations: Dictionary = {}
	for v: Vector3 in vertices:
		if v.y - ground_at(v.x) < 0.05:
			continue
		var s: int = roundi(v.x / 1.0)
		var row: Vector3 = stations.get(s, Vector3(INF, -INF, 0.0))
		stations[s] = Vector3(minf(row.x, v.z), maxf(row.y, v.z), maxf(row.z, v.y - ground_at(v.x)))
	var keys: Array = stations.keys()
	keys.sort()
	check(keys.size() >= 8, "the bank stands over its length (%d stations)" % keys.size())
	if keys.size() >= 8:
		var first: float = (stations[keys[0]] as Vector3).z
		var last: float = (stations[keys[keys.size() - 1]] as Vector3).z
		var crest: float = 0.0
		for key: int in keys:
			crest = maxf(crest, (stations[key] as Vector3).z)
		check(first < crest * 0.8 and last < crest * 0.8, "the ends taper (%.2f, %.2f of %.2f)" % [first, last, crest])
		var widths_seen: Array[float] = []
		var edge_a := PackedVector2Array()
		var edge_b := PackedVector2Array()
		var heights_equal: int = 0
		for k: int in range(1, keys.size() - 1):
			var a: Vector3 = stations[keys[k - 1]]
			var b: Vector3 = stations[keys[k]]
			var c: Vector3 = stations[keys[k + 1]]
			edge_a.append(Vector2(keys[k], b.x))
			edge_b.append(Vector2(keys[k], b.y))
			widths_seen.append(b.y - b.x)
			if absf(a.z - b.z) < 0.0001 and absf(b.z - c.z) < 0.0001:
				heights_equal += 1
		# Each edge strays from its own best straight line, and the width changes along the bank.
		check(strays(edge_a) > 0.1 and strays(edge_b) > 0.1, "the outline wanders: both edges stray from a straight line (%.2f, %.2f)" % [strays(edge_a), strays(edge_b)])
		check(widths_seen.max() - widths_seen.min() > 0.4, "the width changes along the bank (%.2f to %.2f)" % [widths_seen.min(), widths_seen.max()])
		check(heights_equal == 0, "the crest wanders: no flat run in height (%d)" % heights_equal)
	# A narrow rounded ridge, not a plateau: the visible footprint is about two units wide and no level top.
	var across: float = 0.0
	for k: int in range(0, 20):
		var lo: float = INF
		var hi: float = -INF
		for v: Vector3 in vertices:
			if absf(v.x - (7.0 + k * 0.5)) < 0.26 and v.y - ground_at(v.x) > 0.05:
				lo = minf(lo, v.z)
				hi = maxf(hi, v.z)
		if hi > lo:
			across = maxf(across, hi - lo)
	check(across <= 3.2, "a narrow ridge: at most %.2f units across above the ground (3.2 allowed)" % across)
	var near_top: int = 0
	for v: Vector3 in vertices:
		if v.y - ground_at(v.x) > top * 0.9:
			near_top += 1
	check(near_top * 4 <= vertices.size() / 8 + 8, "no plateau: only %d vertices within a tenth of the crest" % near_top)
	# Colour from the piece's own tint: an earth bank has grass on top and soil on its steep face; a sand dune has no grass.
	var earth_colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var grassy: int = 0
	for c: Color in earth_colours:
		if absf(c.g - BankMesh.GRASS.g) < 0.1 and c.g > c.r - 0.04 and c.b < c.g - 0.05:
			grassy += 1
	check(grassy > 0, "an earth bank has grass-coloured vertices (%d)" % grassy)
	var sand_parts: Array = chain(4.0, 9, 1.5)
	var sand_tints := PackedColorArray()
	for k: int in range(9):
		sand_tints.append(Color8(0xc8, 0xb8, 0x8a))
	sand_parts[3] = sand_tints
	var dune: ArrayMesh = make(sand_parts, Rect2(0, -32, 32, 32))
	check(dune != null, "a sand-tinted chain makes a mesh")
	if dune != null:
		var sand_green: int = 0
		for c: Color in (dune.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray):
			if c.b < c.g - 0.05 and c.b < c.r - 0.0 and c.g > c.r - 0.04:
				sand_green += 1
			if c.r < 0.6:
				sand_green += 1
		check(sand_green == 0, "a sand-tinted chain has no grass-coloured (or dark) vertex (%d)" % sand_green)
	# A bank crossing a tile border: two windows over the same pieces share the vertices on the border.
	var long: Array = chain(20.0, 14, 1.5)
	var left: ArrayMesh = make(long, Rect2(0, -32, 32, 32))
	var right: ArrayMesh = make(long, Rect2(32, -32, 32, 32))
	check(left != null and right != null, "a bank over a border has both halves")
	if left != null and right != null:
		var meet := {}
		for v: Vector3 in (left.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if is_equal_approx(v.x, 32.0):
				meet[Vector2(snappedf(v.z, 0.001), snappedf(v.y, 0.001))] = true
		var shared: int = 0
		var other: int = 0
		for v: Vector3 in (right.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if is_equal_approx(v.x, 32.0):
				other += 1
				if meet.has(Vector2(snappedf(v.z, 0.001), snappedf(v.y, 0.001))):
					shared += 1
		check(other > 3 and shared == other, "the two meshes meet on the border without a seam (%d of %d shared)" % [shared, other])
	# No pieces, no mesh.
	check(BankMesh.build(PackedVector3Array(), PackedFloat32Array(), PackedFloat32Array(), PackedColorArray(), Rect2(0, -8, 8, 8), Vector2.ZERO, land) == null, "no pieces make no mesh")
	check_step()
	check_runs()
	check_draw()
	end_test(1 if failed else 0)

## FIX.544: a run laid on level land and on along a steep step, its pieces' z on the step now on its top, now at its foot (as the bake seats
## them on a cliff's edge), lies on the land at every vertex: no higher over the land than the bank's CAP, no deeper under it than its hidden
## skirt, and nothing over the steep land (the land is the bank there). Its pieces' own z, blended, stood a sheet over the foot and through the
## top: the light-green "ribbons" along the Scary valley's steps.
func check_step() -> void:
	var centres := PackedVector3Array()
	var widths := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var tints := PackedColorArray()
	for k: int in range(12):
		var x: float = 3.0 + k * 1.6
		centres.append(Vector3(x, STEP_LOW - 0.2 if x < STEP_FROM_X else (STEP_HIGH if k % 3 == 0 else STEP_LOW + 1.0), STEP_LINE + 0.6 * sin(k * 1.3)))
		widths.append(2.2)
		heights.append(0.7)
		tints.append(Color8(0x6b, 0x5a, 0x45))
	var mesh: ArrayMesh = BankMesh.build(centres, widths, heights, tints, Rect2(0, -32, 32, 32), Vector2.ZERO, step_land)
	check(mesh != null, "the run's level part makes a mesh")
	if mesh == null:
		return
	var over: float = -INF
	var under: float = INF
	for v: Vector3 in (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		over = maxf(over, v.y - step_land(v.x, v.z))
		under = minf(under, v.y - step_land(v.x, v.z))
	check(over <= BankMesh.CAP + 0.01, "on a steep step the bank stands at most CAP over the land (highest %.2f)" % over)
	check(under >= -(BankMesh.LAND_SINK + BankMesh.SINK + BankMesh.SKIRT + 0.01), "on a steep step nothing sinks past the hidden skirt (lowest %.2f)" % under)
	# Where the land is steeper than the bank rule allows, the bank shows nothing over it: the land is the bank there.
	var steep_over: float = -INF
	for v: Vector3 in (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		if BankMesh.land_slope(step_land, v.x, v.z, BankMesh.STEEP_REACH) >= BankMesh.STEEP:
			steep_over = maxf(steep_over, v.y - step_land(v.x, v.z))
	check(steep_over <= 0.0, "nothing of the bank stands over land steeper than the bank rule (highest %.2f)" % steep_over)
	# On a plain hillside (rising 0.35 a unit) the land is the bank: nothing of a run laid along it stands over the land.
	var hillside := func(x: float, z: float) -> float: return 3.0 - 0.35 * z
	var hill := PackedVector3Array()
	for k: int in range(10):
		hill.append(Vector3(3.0 + k * 1.6, hillside.call(0.0, -10.0) - 0.2, -10.0))
	var on_hill: ArrayMesh = BankMesh.build(hill, widths.slice(0, 10), heights.slice(0, 10), tints.slice(0, 10), Rect2(0, -32, 32, 32), Vector2.ZERO, hillside)
	var hill_over: float = -INF
	if on_hill != null:
		for v: Vector3 in (on_hill.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			hill_over = maxf(hill_over, v.y - float(hillside.call(v.x, v.z)))
	check(hill_over <= 0.0, "a bank on a hillside shows nothing over the land (highest %.2f)" % hill_over)

## A straight run of `count` pieces from (x, z) by (dx, dz) per piece, on the sloped ground.
func line(x: float, z: float, dx: float, dz: float, count: int) -> Array:
	var centres := PackedVector3Array()
	var widths := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var tints := PackedColorArray()
	for k: int in range(count):
		var px: float = x + dx * k
		centres.append(Vector3(px, ground_at(px) - 0.2, z + dz * k))
		widths.append(2.0)
		heights.append(0.7)
		tints.append(Color8(0x6b, 0x5a, 0x45))
	return [centres, widths, heights, tints]

func joined(a: Array, b: Array) -> Array:
	var sides := PackedInt32Array()
	sides.resize((a[0] as PackedVector3Array).size())
	var more := PackedInt32Array()
	more.resize((b[0] as PackedVector3Array).size())
	more.fill(1)
	sides.append_array(more)
	return [(a[0] as PackedVector3Array) + (b[0] as PackedVector3Array), (a[1] as PackedFloat32Array) + (b[1] as PackedFloat32Array),
		(a[2] as PackedFloat32Array) + (b[2] as PackedFloat32Array), (a[3] as PackedColorArray) + (b[3] as PackedColorArray), sides]

func build_sided(parts: Array) -> ArrayMesh:
	return BankMesh.build(parts[0], parts[1], parts[2], parts[3], Rect2(0, -32, 32, 32), Vector2.ZERO, land, parts[4])

## Highest standing (above ground) among vertices within `radius` of (x, z), or 0 with none.
func stand_near(mesh: ArrayMesh, x: float, z: float, radius: float) -> float:
	var top: float = 0.0
	if mesh == null:
		return top
	for v: Vector3 in (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		if Vector2(v.x - x, v.z - z).length() <= radius:
			top = maxf(top, v.y - ground_at(v.x))
	return top

## Rules of banks of several sides: each a low ridge along its own side.
func check_runs() -> void:
	# Two parallel runs of different sides 3 units apart stay two ridges: a line across them dips to the ground between.
	var parallel: Array = joined(line(4.0, -10.0, 1.5, 0.0, 12), line(4.0, -13.0, 1.5, 0.0, 12))
	var two: ArrayMesh = build_sided(parallel)
	check(two != null, "two parallel runs make a mesh")
	check(stand_near(two, 10.0, -10.0, 0.3) > 0.2 and stand_near(two, 10.0, -13.0, 0.3) > 0.2, "both parallel ridges stand")
	check(stand_near(two, 10.0, -11.5, 0.3) < 0.05, "parallel runs 3 units apart: the line across them dips to the ground between (%.2f)" % stand_near(two, 10.0, -11.5, 0.3))
	# Even the same side id does not link across the ridge: the nearest neighbours are along the run.
	var same: Array = joined(line(4.0, -10.0, 1.5, 0.0, 12), line(4.0, -13.0, 1.5, 0.0, 12))
	same[4] = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	check(stand_near(build_sided(same), 10.0, -11.5, 0.3) < 0.05, "a run beside a run of one side is not linked across")
	# Two runs of different sides meeting at a corner do not fill the corner's inside.
	var corner: Array = joined(line(4.0, -10.0, 1.5, 0.0, 7), line(16.0, -12.0, 0.0, -1.5, 7))
	var meet: ArrayMesh = build_sided(corner)
	check(stand_near(meet, 15.0, -11.0, 0.3) < 0.05, "two sides' runs at a corner leave its inside empty (%.2f)" % stand_near(meet, 15.0, -11.0, 0.3))
	check(stand_near(meet, 10.0, -10.0, 0.3) > 0.2 and stand_near(meet, 16.0, -18.0, 0.3) > 0.2, "both corner runs stand")
	# Height never exceeds the tallest piece's cap, however many runs overlap.
	var crossing: Array = joined(line(4.0, -10.0, 1.5, 0.0, 12), line(4.0, -10.6, 1.5, 0.0, 12))
	var one: ArrayMesh = make(line(4.0, -10.0, 1.5, 0.0, 12), Rect2(0, -32, 32, 32))
	var other: ArrayMesh = make(line(4.0, -10.6, 1.5, 0.0, 12), Rect2(0, -32, 32, 32))
	var both: ArrayMesh = build_sided(crossing)
	var highest: float = 0.0
	for m: ArrayMesh in [one, other]:
		for v: Vector3 in (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			highest = maxf(highest, v.y - ground_at(v.x))
	var stacked: float = 0.0
	for v: Vector3 in (both.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		stacked = maxf(stacked, v.y - ground_at(v.x))
	check(stacked <= highest + 0.01, "overlapping runs never stand higher than one run (%.2f vs %.2f)" % [stacked, highest])

## SideDraw: mound pieces become the one "Side_bank" mesh; no stand-in "mound" layer.
func check_draw() -> void:
	var header := {"schema": SidePieces.SCHEMA, "inside_only": {}, "meshes": ["mound", "rock"], "roles": ["core"], "edges": ["5:north|6:south"],
		"side_index": {"flags": [1], "role_flags": [1], "tile_edges": [[0]], "walls": [-1]}, "count": 7, "tiles": [[0, 0, 0, 7]]}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("SIDP".to_ascii_buffer())
	raw.resize(8)
	raw.encode_u32(4, text.size())
	raw.append_array(text)
	for k: int in range(7):
		var record := PackedByteArray()
		record.resize(SidePieces.RECORD)
		record[0] = 0 if k < 6 else 1
		record.encode_u16(2, 20000 + 2200 * k)
		record.encode_u16(4, 30000)
		record.encode_s16(6, 300)
		record.encode_u16(10, 200)
		record.encode_u16(12, 70)
		record[14] = 0x6b
		record[15] = 0x5a
		record[16] = 0x45
		record.encode_u32(17, 0)
		raw.append_array(record)
	var made := SidePieces.new()
	check(made.from_raw(raw), "synthetic file reads: " + made.reason)
	var draw := SideDraw.new()
	draw.pieces = made
	draw.build_tile(SideDraw.key_of(Vector2i.ZERO))
	var node: Node3D = draw.built[SideDraw.key_of(Vector2i.ZERO)]
	var banks: Array[Node] = node.find_children("Side_bank", "MeshInstance3D", true, false)
	check(banks.size() == 1, "six mound pieces draw as one bank mesh (%d)" % banks.size())
	check(node.find_children("Side_mound", "", true, false).is_empty(), "no stand-in layer of mounds beside it")
	check(draw.mesh_of("mound") == null, "the old mound stand-in path is gone")
	check(draw.instances == 7 and draw.layers == 1, "the pieces count once each (%d in %d layers)" % [draw.instances, draw.layers])

## Connected components of a triangle list over `count` vertices.
func components(count: int, indices: PackedInt32Array) -> int:
	var parent := PackedInt32Array()
	parent.resize(count)
	for i: int in range(count):
		parent[i] = i
	for t: int in range(0, indices.size(), 3):
		for k: int in range(1, 3):
			var a: int = find(parent, indices[t])
			var b: int = find(parent, indices[t + k])
			if a != b:
				parent[a] = b
	var roots: Dictionary = {}
	for i: int in range(count):
		roots[find(parent, i)] = true
	return roots.size()

func find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i

func faces_up(vertices: PackedVector3Array, indices: PackedInt32Array) -> bool:
	for t: int in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[t]]
		var b: Vector3 = vertices[indices[t + 1]]
		var c: Vector3 = vertices[indices[t + 2]]
		if Plane(a, b, c).normal.y <= 0.0:
			return false
	return true

## The largest distance of the points (station, lateral) from their least-squares line.
func strays(points: PackedVector2Array) -> float:
	var n: float = points.size()
	var sx: float = 0.0
	var sy: float = 0.0
	var sxx: float = 0.0
	var sxy: float = 0.0
	for p: Vector2 in points:
		sx += p.x
		sy += p.y
		sxx += p.x * p.x
		sxy += p.x * p.y
	var slope: float = (n * sxy - sx * sy) / maxf(n * sxx - sx * sx, 0.000001)
	var line: float = (sy - slope * sx) / n
	var most: float = 0.0
	for p: Vector2 in points:
		most = maxf(most, absf(p.y - (line + slope * p.x)))
	return most
