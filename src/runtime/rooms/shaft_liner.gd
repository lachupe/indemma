class_name ShaftLiner
extends RefCounted

## The rock of a shaft between its levels (the chasm of Unqalome, 2026-10-08; the user: "it does not look like a
## dangerous chasm where each misstep leads to a fall"; wanted: "from the rim the player SEES DOWN the shaft").
##
## In a space that shows what lies below (Storeys.below_shown()) the storeys under the body's are drawn, each room with
## its own face down to the floor of the fall beside it (a deathtrap's rectangle, the void: MapRoomView.build_cliff()),
## which is 9.2 under its storey at the most (OverlaySchema's reach of an elevation). The levels stand further apart
## than that, and the instance's rock (InstanceSurround) is the body's storey's alone: between the foot of one level's
## face and the head of the level under it nothing was drawn, bands 6 to 13 units high where the backdrop showed and
## the turns below hung in the air.
##
## The rule: a room of one cell, in such a space, on a side where a fall stands across, hangs a curtain of rock under
## its face: from the fall's floor down to the head of the room standing under its own cell on a lower storey (that
## room's floor and HEADROOM, so that the turn below keeps its opening onto the void), or with no room under it to the
## floor of the shaft (the first room under the fall's own cells, else the frame's lowest floor). It stands BACK behind
## the cell's line, under the face's foot, and is no ruled plane: its points wander in and out by the map's own
## place, so that two rooms side by side hang one sheet. Darker the deeper it goes.
##
## What it does not do (FEAT.16): a side of the void with no room over it on the upper storey has no curtain (the
## instance's rock ends at the fall's floor there); a frame-wide liner along the void's outline would be the whole
## rule.

## How far behind the cell's line the curtain stands; how much is left open over the room under it (the rule's).
const BACK: float = 0.5
const HEADROOM: float = Storeys.SHAFT_HEADROOM
## Its points: how far apart along the side and down, and how far they wander in and out.
const ALONG: float = 2.0
const DOWN: float = 3.0
const WANDER: float = 0.8
## How light its top and its foot are (vertex shades of the face's rock).
const SHADE_TOP: float = 0.62
const SHADE_FOOT: float = 0.22

## The heights in the frame a room's curtain on `side` hangs between (Storeys.shaft_span(), the rule).
static func span(layout: MapLayout, id: String, side: int) -> Vector2:
	return Storeys.shaft_span(layout, id, side)

## How far a point of the curtain stands in (negative) or out of its plane: by the map's own place (`line` the cell
## line it hangs under, `along` the place along it, `row` the height's step), so that both rooms beside a point give
## it the same. -1 to 1.
static func wander(upright: bool, line: int, along: int, row: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([upright, line, along, row])
	return rng.randf_range(-1.0, 1.0)

## Hangs the curtain of `side` of `view` (a room built with its map), in the side's ground holder, where its face
## stands. Nothing where span() gives none.
static func build(view: MapRoomView, surface: Node3D, side: int) -> void:
	var catalogue: MapCatalogue = view._catalogue
	if catalogue == null or view.miniature or view.id.is_empty() or not catalogue.rooms.has(view.id):
		return
	var layout: MapLayout = catalogue.layout
	var heights: Vector2 = span(layout, view.id, side)
	if heights == Vector2.ZERO:
		return
	var own: float = layout.ground.stand_height(view.id)
	var cell: Vector3i = view.cell()
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var plane: Vector3 = normal * Grid.SIZE / 2.0
	var upright: bool = side % 2 == 0
	# The cell line it hangs under, and where the side's middle lies along it, in the map's units.
	var half: int = int(Grid.SIZE / 2.0)
	var line: int = (cell.x * int(Grid.SIZE) + int(normal.x) * half) if upright else (-cell.y * int(Grid.SIZE) + int(normal.z) * half)
	var middle: int = (-cell.y * int(Grid.SIZE)) if upright else (cell.x * int(Grid.SIZE))
	# The rows: the top, every DOWN of the frame's own heights between, the foot.
	var levels: Array[float] = [heights.x]
	var row: int = floori(heights.x / DOWN)
	while row * DOWN > heights.y + 0.4:
		if row * DOWN < heights.x - 0.4:
			levels.append(row * DOWN)
		row -= 1
	levels.append(heights.y)
	var columns: Array[Array] = []
	var shades: Array[float] = []
	var steps: int = int(Grid.SIZE / ALONG)
	for i: int in range(steps + 1):
		var along: float = -Grid.SIZE / 2.0 + i * ALONG
		var on_map: int = middle + roundi(along * (tangent.x + tangent.z))
		var column: Array[Vector3] = []
		for level: float in levels:
			var out: float = -BACK + WANDER * wander(upright, line, on_map, roundi(level * 10.0))
			column.append(plane + tangent * along + normal * minf(out, -0.05) + Vector3.UP * (level - own))
		columns.append(column)
	for level: float in levels:
		shades.append(lerpf(SHADE_FOOT, SHADE_TOP, clampf((level - heights.y) / maxf(heights.x - heights.y, 0.001), 0.0, 1.0)))
	# A return into the rock at each end, so that no slit opens where two curtains meet at a corner of the void.
	for end: int in [0, columns.size() - 1]:
		var back: Array[Vector3] = []
		for point: Vector3 in columns[end]:
			back.append(point - normal * 2.0)
		if end == 0:
			columns.push_front(back)
		else:
			columns.append(back)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: int = 0
	for c: int in range(columns.size() - 1):
		# The returns look along the side, outward; the sheet looks at the void.
		var outward: Vector3 = normal
		if c == 0:
			outward = -tangent
		elif c == columns.size() - 2:
			outward = tangent
		for r: int in range(levels.size() - 1):
			var a: Vector3 = columns[c][r]
			var b: Vector3 = columns[c + 1][r]
			var d: Vector3 = columns[c][r + 1]
			var e: Vector3 = columns[c + 1][r + 1]
			for triangle: Array in [[a, b, e, shades[r], shades[r], shades[r + 1]], [a, e, d, shades[r], shades[r + 1], shades[r + 1]]]:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				var s0: float = triangle[3]
				var s1: float = triangle[4]
				var s2: float = triangle[5]
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					continue
				if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
					var swap_shade: float = s1
					s1 = s2
					s2 = swap_shade
				var facet: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
				# Facet by facet a little lighter or darker, as a face's rock is.
				var tone: float = 0.88 + 0.12 * wander(upright, line + 7919, c * 31 + r, made)
				tool.set_normal(RoomWaysBuilder.lit_normal(facet))
				for corner: Array in [[p0, s0], [p1, s1], [p2, s2]]:
					var shade: float = float(corner[1]) * tone
					tool.set_color(Color(shade, shade, shade))
					tool.add_vertex(corner[0])
				made += 1
	if made == 0:
		return
	var holder := Node3D.new()
	holder.name = "Liner"
	holder.set_meta("liner_span", heights)
	var node := MeshInstance3D.new()
	node.name = "Rock"
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = view.face_material(false, false)
	holder.add_child(node)
	RoomGroundFrame.ground_side(view, surface, side).add_child(holder)
