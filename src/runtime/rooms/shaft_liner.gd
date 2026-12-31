class_name ShaftLiner
extends RefCounted
const LapSpy_shaft_liner = preload("res://tools/lap_spy.gd")

## The rock of a shaft between its levels (the chasm of Unqalome, 2026-10-08; the user: "it does not look like a
## dangerous chasm where each misstep leads to a fall"; wanted: "from the rim the player SEES DOWN the shaft").
##
## In a space that shows what lies below (StoreyRead.below_shown()) the storeys under the body's are drawn, each room with
## its own face down to the floor of the fall beside it (an undrawn death trap's rectangle, the void: MapRoomView.build_cliff()),
## which is 9.2 under its storey at the most (OverlaySchema's reach of an elevation). The levels stand further apart
## than that, and the instance's rock (InstanceSurround) is the body's storey's alone: between the foot of one level's
## face and the head of the level under it nothing was drawn, bands 6 to 13 units high where the backdrop showed and
## the turns below hung in the air.
##
## The rule: a room of one cell, in such a space, on a side where a fall stands across, hangs a curtain of rock under
## its face: from the fall's floor down to the head of the room standing under its own cell on a lower storey (that
## room's floor and HEADROOM, so that the turn below keeps its opening onto the void), or with no room under it to the
## floor of the shaft (the first room under the fall's own cells, else the frame's lowest floor). It stands BACK behind
## the shaft's edge (ShaftOutline, the bake's), under the rock's rim, and is no ruled plane: its points wander in and out by the map's own
## place, so that two rooms side by side hang one sheet. Darker the deeper it goes.
##
## What it does not do (FEAT.16): a side of the void with no room over it on the upper storey has no curtain (the
## instance's rock ends at the fall's floor there); a frame-wide liner along the void's outline would be the whole
## rule.

## How far behind the cell's line the curtain stands; how much is left open over the room under it (the rule's).
const BACK: float = 0.5
const HEADROOM: float = StoreyRead.SHAFT_HEADROOM
## Its points: how far apart along the side and down, and how far they wander in and out.
const ALONG: float = 2.0
const DOWN: float = 3.0
const WANDER: float = 0.8
## How light its top and its foot are (vertex shades of the face's rock).
const SHADE_TOP: float = 0.62
const SHADE_FOOT: float = 0.22

## The heights in the frame a room's curtain on `side` hangs between (StoreyRead.shaft_span(), the rule).
static func span(layout: MapLayout, id: String, side: int) -> Vector2:
	LapSpy_shaft_liner.lap("shaft_liner:38")
	return StoreyRead.shaft_span(layout, id, side)

## How far a point of the curtain stands in (negative) or out of its plane: by the map's own place (`line` the cell
## line it hangs under, `along` the place along it, `row` the height's step), so that both rooms beside a point give
## it the same. -1 to 1.
static func wander(upright: bool, line: int, along: int, row: int) -> float:
	LapSpy_shaft_liner.lap("shaft_liner:44")
	var rng := RandomNumberGenerator.new()
	LapSpy_shaft_liner.lap("shaft_liner:45")
	rng.seed = hash([upright, line, along, row])
	LapSpy_shaft_liner.lap("shaft_liner:46")
	return rng.randf_range(-1.0, 1.0)

static func build(view: MapRoomView, surface: Node3D, side: int) -> void:
	LapSpy_shaft_liner.lap("shaft_liner:49")
	var catalogue: MapCatalogue = view._catalogue
	LapSpy_shaft_liner.lap("shaft_liner:50")
	if catalogue == null or view.miniature or view.id.is_empty() or not catalogue.room_table.has(view.id):
		LapSpy_shaft_liner.lap("shaft_liner:51")
		return
	LapSpy_shaft_liner.lap("shaft_liner:52")
	var layout: MapLayout = catalogue.layout
	LapSpy_shaft_liner.lap("shaft_liner:53")
	var heights: Vector2 = span(layout, view.id, side)
	LapSpy_shaft_liner.lap("shaft_liner:54")
	if heights == Vector2.ZERO:
		LapSpy_shaft_liner.lap("shaft_liner:55")
		return
	LapSpy_shaft_liner.lap("shaft_liner:56")
	var own: float = layout.ground.stand_height(view.id)
	LapSpy_shaft_liner.lap("shaft_liner:57")
	var cell: Vector3i = view.cell()
	LapSpy_shaft_liner.lap("shaft_liner:58")
	var normal: Vector3 = view.normals[side]
	LapSpy_shaft_liner.lap("shaft_liner:59")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_shaft_liner.lap("shaft_liner:60")
	var plane: Vector3 = normal * Grid.SIZE / 2.0
	LapSpy_shaft_liner.lap("shaft_liner:61")
	var upright: bool = side % 2 == 0
	LapSpy_shaft_liner.lap("shaft_liner:62")
	var half: int = int(Grid.SIZE / 2.0)
	LapSpy_shaft_liner.lap("shaft_liner:63")
	var line: int = (cell.x * int(Grid.SIZE) + int(normal.x) * half) if upright else (-cell.y * int(Grid.SIZE) + int(normal.z) * half)
	LapSpy_shaft_liner.lap("shaft_liner:64")
	var middle: int = (-cell.y * int(Grid.SIZE)) if upright else (cell.x * int(Grid.SIZE))
	LapSpy_shaft_liner.lap("shaft_liner:65")
	var edge: ShaftOutline = ShaftOutline.beside(catalogue, layout.frame_of(view.id), cell, normal)
	LapSpy_shaft_liner.lap("shaft_liner:66")
	var centre := Vector2(cell.x, -cell.y) * Grid.SIZE
	LapSpy_shaft_liner.lap("shaft_liner:67")
	var levels: Array[float] = [heights.x]
	LapSpy_shaft_liner.lap("shaft_liner:68")
	var row: int = floori(heights.x / DOWN)
	LapSpy_shaft_liner.lap("shaft_liner:69")
	while row * DOWN > heights.y + 0.4:
		LapSpy_shaft_liner.lap("shaft_liner:70")
		if row * DOWN < heights.x - 0.4:
			LapSpy_shaft_liner.lap("shaft_liner:71")
			levels.append(row * DOWN)
		LapSpy_shaft_liner.lap("shaft_liner:72")
		row -= 1
	LapSpy_shaft_liner.lap("shaft_liner:73")
	levels.append(heights.y)
	LapSpy_shaft_liner.lap("shaft_liner:74")
	var columns: Array[Array] = []
	LapSpy_shaft_liner.lap("shaft_liner:75")
	var shades: Array[float] = []
	LapSpy_shaft_liner.lap("shaft_liner:76")
	var steps: int = int(Grid.SIZE / ALONG)
	LapSpy_shaft_liner.lap("shaft_liner:77")
	for i: int in range(steps + 1):
		LapSpy_shaft_liner.lap("shaft_liner:78")
		var along: float = -Grid.SIZE / 2.0 + i * ALONG
		LapSpy_shaft_liner.lap("shaft_liner:79")
		var on_map: int = middle + roundi(along * (tangent.x + tangent.z))
		LapSpy_shaft_liner.lap("shaft_liner:80")
		var column: Array[Vector3] = []
		LapSpy_shaft_liner.lap("shaft_liner:81")
		for level: float in levels:
			LapSpy_shaft_liner.lap("shaft_liner:82")
			var out: float = -BACK + WANDER * wander(upright, line, on_map, roundi(level * 10.0))
			LapSpy_shaft_liner.lap("shaft_liner:83")
			var on_line: Vector3 = plane + tangent * along
			LapSpy_shaft_liner.lap("shaft_liner:84")
			var drawn: Vector2 = edge.onto(centre + Vector2(on_line.x, on_line.z), -Vector2(normal.x, normal.z), -minf(out, -0.05)) - centre
			LapSpy_shaft_liner.lap("shaft_liner:85")
			column.append(Vector3(drawn.x, level - own, drawn.y))
		LapSpy_shaft_liner.lap("shaft_liner:86")
		columns.append(column)
	LapSpy_shaft_liner.lap("shaft_liner:87")
	for level: float in levels:
		LapSpy_shaft_liner.lap("shaft_liner:88")
		shades.append(lerpf(SHADE_FOOT, SHADE_TOP, clampf((level - heights.y) / maxf(heights.x - heights.y, 0.001), 0.0, 1.0)))
	LapSpy_shaft_liner.lap("shaft_liner:89")
	for end: int in [0, columns.size() - 1]:
		LapSpy_shaft_liner.lap("shaft_liner:90")
		var back: Array[Vector3] = []
		LapSpy_shaft_liner.lap("shaft_liner:91")
		for point: Vector3 in columns[end]:
			LapSpy_shaft_liner.lap("shaft_liner:92")
			back.append(point - normal * 2.0)
		LapSpy_shaft_liner.lap("shaft_liner:93")
		if end == 0:
			LapSpy_shaft_liner.lap("shaft_liner:94")
			columns.push_front(back)
		else:
			LapSpy_shaft_liner.lap("shaft_liner:96")
			columns.append(back)
	LapSpy_shaft_liner.lap("shaft_liner:97")
	var tool := SurfaceTool.new()
	LapSpy_shaft_liner.lap("shaft_liner:98")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_shaft_liner.lap("shaft_liner:99")
	var made: int = 0
	LapSpy_shaft_liner.lap("shaft_liner:100")
	for c: int in range(columns.size() - 1):
		LapSpy_shaft_liner.lap("shaft_liner:101")
		var outward: Vector3 = normal
		LapSpy_shaft_liner.lap("shaft_liner:102")
		if c == 0:
			LapSpy_shaft_liner.lap("shaft_liner:103")
			outward = -tangent
		elif c == columns.size() - 2:
			LapSpy_shaft_liner.lap("shaft_liner:105")
			outward = tangent
		LapSpy_shaft_liner.lap("shaft_liner:106")
		for r: int in range(levels.size() - 1):
			LapSpy_shaft_liner.lap("shaft_liner:107")
			var a: Vector3 = columns[c][r]
			LapSpy_shaft_liner.lap("shaft_liner:108")
			var b: Vector3 = columns[c + 1][r]
			LapSpy_shaft_liner.lap("shaft_liner:109")
			var d: Vector3 = columns[c][r + 1]
			LapSpy_shaft_liner.lap("shaft_liner:110")
			var e: Vector3 = columns[c + 1][r + 1]
			LapSpy_shaft_liner.lap("shaft_liner:111")
			for triangle: Array in [[a, b, e, shades[r], shades[r], shades[r + 1]], [a, e, d, shades[r], shades[r + 1], shades[r + 1]]]:
				LapSpy_shaft_liner.lap("shaft_liner:112")
				var p0: Vector3 = triangle[0]
				LapSpy_shaft_liner.lap("shaft_liner:113")
				var p1: Vector3 = triangle[1]
				LapSpy_shaft_liner.lap("shaft_liner:114")
				var p2: Vector3 = triangle[2]
				LapSpy_shaft_liner.lap("shaft_liner:115")
				var s0: float = triangle[3]
				LapSpy_shaft_liner.lap("shaft_liner:116")
				var s1: float = triangle[4]
				LapSpy_shaft_liner.lap("shaft_liner:117")
				var s2: float = triangle[5]
				LapSpy_shaft_liner.lap("shaft_liner:118")
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					LapSpy_shaft_liner.lap("shaft_liner:119")
					continue
				LapSpy_shaft_liner.lap("shaft_liner:120")
				if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
					LapSpy_shaft_liner.lap("shaft_liner:121")
					var swap: Vector3 = p1
					LapSpy_shaft_liner.lap("shaft_liner:122")
					p1 = p2
					LapSpy_shaft_liner.lap("shaft_liner:123")
					p2 = swap
					LapSpy_shaft_liner.lap("shaft_liner:124")
					var swap_shade: float = s1
					LapSpy_shaft_liner.lap("shaft_liner:125")
					s1 = s2
					LapSpy_shaft_liner.lap("shaft_liner:126")
					s2 = swap_shade
				LapSpy_shaft_liner.lap("shaft_liner:127")
				var facet: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
				LapSpy_shaft_liner.lap("shaft_liner:128")
				var tone: float = 0.88 + 0.12 * wander(upright, line + 7919, c * 31 + r, made)
				LapSpy_shaft_liner.lap("shaft_liner:129")
				tool.set_normal(RoomWaysBuilder.lit_normal(facet))
				LapSpy_shaft_liner.lap("shaft_liner:130")
				for corner: Array in [[p0, s0], [p1, s1], [p2, s2]]:
					LapSpy_shaft_liner.lap("shaft_liner:131")
					var shade: float = float(corner[1]) * tone
					LapSpy_shaft_liner.lap("shaft_liner:132")
					tool.set_color(Color(shade, shade, shade))
					LapSpy_shaft_liner.lap("shaft_liner:133")
					tool.add_vertex(corner[0])
				LapSpy_shaft_liner.lap("shaft_liner:134")
				made += 1
	LapSpy_shaft_liner.lap("shaft_liner:135")
	if made == 0:
		LapSpy_shaft_liner.lap("shaft_liner:136")
		return
	LapSpy_shaft_liner.lap("shaft_liner:137")
	var holder := Node3D.new()
	LapSpy_shaft_liner.lap("shaft_liner:138")
	holder.name = "Liner"
	LapSpy_shaft_liner.lap("shaft_liner:139")
	holder.set_meta("liner_span", heights)
	LapSpy_shaft_liner.lap("shaft_liner:140")
	var node := MeshInstance3D.new()
	LapSpy_shaft_liner.lap("shaft_liner:141")
	node.name = "Rock"
	LapSpy_shaft_liner.lap("shaft_liner:142")
	node.mesh = GpuReadback.made(tool)
	LapSpy_shaft_liner.lap("shaft_liner:143")
	DrawReach.none(node)
	LapSpy_shaft_liner.lap("shaft_liner:144")
	node.material_override = view.face_material(false, false)
	LapSpy_shaft_liner.lap("shaft_liner:145")
	holder.add_child(node)
	LapSpy_shaft_liner.lap("shaft_liner:146")
	RoomGroundFrame.ground_side(view, surface, side).add_child(holder)
