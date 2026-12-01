class_name RoomCliffs
extends RefCounted

## The cliffs of a room: the cliff look of a face (build_cliff()), the lips and masses of rock round its corners, the ribs
## where a face breaks, and the relief light the cliff shares with the land. Moved out of MapRoomView as a group (the
## optimisation plan's R2), with the face and cliff constants; each function takes the room it builds in as `view`, which
## keeps the state; callers call it here (no forwarders).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## How far a face is broken in and out of the line between the two rooms, at its foot.
const FACE_BREAK: float = 0.22

## The face a ledge climbs (docs/current/ground-and-ways.md, "Ways up and down") is a cliff, not a wall: broken this far at its foot, where it
## stands out in buttresses up to FACE_BUTTRESS towards the lower room, in this many rows; with boulders along its
## foot and along its rim, FACE_ROCKS of each at the most.
const LEDGE_FACE_BREAK: float = 0.5

const FACE_BUTTRESS: float = 1.5

const LEDGE_FACE_ROWS: int = 7

const FACE_ROCKS: int = 7

## How high the rock of such a face stands over the upper floor along its rim at the most, as a broken crest; how
## far back from the edge the crest's top stands, and how far its back comes down to the floor again.
const FACE_CREST: float = 0.8

const FACE_CREST_BACK: Vector2 = Vector2(0.3, 0.75)

## The cliff look (face_look(), build_cliff(); docs/current/map-knowledge.md, "The relief reading"): a face higher than CLIFF_LOOK_LEAST
## that no way climbs and no wall stands in is a cliff, not a slab. A row of rock every CLIFF_ROW units of its height
## (three at least, CLIFF_ROWS_MOST at the most); its foot stands out towards the lower room by CLIFF_REACH.x and
## CLIFF_REACH.y for every unit of height, CLIFF_REACH.z at the most (people stand 5 from the edge); from
## CLIFF_BENCH_EVERY up it is a "cliff", broken by a bench for every that much of its height (three at the most); scree
## lies against its foot CLIFF_TALUS.x of its height high (CLIFF_TALUS.y to .z); the foot is CLIFF_FOOT_SHADE darker
## than the rim.
const CLIFF_LOOK_LEAST: float = TerrainFacts.CLIFF_LEAST

const CLIFF_ROW: float = 2.3

const CLIFF_ROWS_MOST: int = 12

## (MapElevation keeps it, with FALL_REACH, CLIFF_FORWARD and CLIFF_SHOULDER, for FaceDepth.face_depth(): the ways keep
## clear of the rock drawn here, FIX.217.)
const CLIFF_REACH: Vector3 = MapElevation.CLIFF_REACH

const CLIFF_BENCH_EVERY: float = 2.0 * Grid.LEVEL_HEIGHT

const CLIFF_TALUS: Vector3 = Vector3(0.25, 0.6, 3.5)

const CLIFF_FOOT_SHADE: float = 0.78

## How far a cliff's points are slid along it, so that its facets are no ruled columns.
const CLIFF_SLIDE: float = 0.34

## Round 5. Under FACE_LEAST between the two grounds a face has nothing to show: no triangles there (an eased edge
## lies TerrainFacts.EASE_LIFT, 0.06, over the land). A cliff's crest
## stands CLIFF_CREST of the height over the rim (.x), at least .y and at the most .z, swelling and sinking along the
## row of faces, so that the rim of a row is no ruled line; and its foot stands out by CLIFF_BATTER (from .x to .y of
## what the height gives) as slowly along the row. Round 8, the row's skyline: a tenth of the height and up to 4 (it
## was 0.07 and 1.5, which do not show at 150 units), on three waves of the row squared, so that stretches of a rim
## have next to none and others stand (build_cliff()).
const FACE_LEAST: float = 0.12

## How far behind a side's line a room's floor is looked for (face_gone()): at these three depths.
const FACE_BEHIND: Vector3 = Vector3(0.5, 1.2, 2.0)

## From how far apart floor and land stand along the floor's edge a lip of rock closes it (steps_across()).
const LIP_LEAST: float = 0.75

const CLIFF_CREST: Vector3 = Vector3(0.10, 0.3, 4.0)

const CLIFF_BATTER: Vector2 = Vector2(0.6, 1.15)

## How far the points of such a face are slid along it, so that its facets are no ruled grid of triangles.
const FACE_SLIDE: float = 0.34

## Round 6. A row of cliffs is not ruled in plan: the rim of a cliff stands FORWARD of the cell's line by up to
## CLIFF_FORWARD, towards the lower room, swelling and sinking along the row (two waves whose lengths, 40 and 27, do
## not divide a cell's 16), and the rock goes on back from the rim over the line as a shoulder lying on the upper
## ground, its back CLIFF_SHOULDER (least, most; by the height) behind the line: from above neither the rim nor the
## edge of the rock on the upper ground is a straight line, and from behind or edge-on there is rock behind the face.
## On a stretch of the row a cliff's middle bench is a ledge up to CLIFF_LEDGE deep. Where a floor is gone near an
## end of the side (face_break()) and the grounds' gap changes by more than FACE_BREAK_STEP, the face BREAKS: no rock
## is stretched across, a rib of rock stands there (build_rib()), CLIFF_RIB its radius at the foot (least, most, and
## for every unit of its height over 1.5).
const CLIFF_FORWARD: float = MapElevation.CLIFF_FORWARD

const CLIFF_SHOULDER: Vector2 = MapElevation.CLIFF_SHOULDER

## Round 8: under no crest the shoulder is this share of CLIFF_SHOULDER.y deep at the most (3.2, as it was), the whole
## of it under the highest crest.
const CLIFF_SHOULDER_PLAIN: float = MapElevation.CLIFF_SHOULDER_PLAIN

const CLIFF_LEDGE: float = 2.2

## A face over a fall (Storeys.fall_across(): the void of a space that shows what lies below; FEAT.16, the user,
## 2026-10-15, on the chasm of Unqalome: "steeper faces where the lower side is a fall", option b: no talus and less
## reach): no scree at its foot, the foot out FALL_REACH from the line at the most (CLIFF_REACH.z elsewhere), the rim
## FALL_FORWARD of CLIFF_FORWARD forward of it and the benches' treads FALL_TREAD as deep, so that the void, one cell
## wide, is not filled by the faces leaning into it and the floor below is seen from the rim.
const FALL_REACH: float = MapElevation.FALL_REACH

const FALL_FORWARD: float = 0.3

const FALL_TREAD: float = 0.35

const CLIFF_RIB: Vector3 = Vector3(2.0, 3.5, 0.08)

## One rock for the cliff and the land (round 8). A face up to CLIFF_TONE.x high is the bank's rock as it was
## (NatureKit.ROCK_TONES["neutral"]: the stones at its foot are that); a higher one is drawn in the tone "cliff", the
## land's own rock, each of its columns turning from the one to the other between a height of CLIFF_TONE.x and
## CLIFF_TONE.y by its vertex colour (cliff_colour()). The land's rock is shaded as on a relief map, lit from the
## north-west (slope_light.gdshaderinc: RELIEF_FROM, RELIEF_FILL and RELIEF_GAIN are its SLOPE_LIGHT_FROM, _FILL and
## _GAIN, which tests/cliff_face_smoke.gd holds them to); a cliff took none of it and stood as a dark rectangle on
## lighter land. Its rock is lighter and darker along the row on a broad wave (CLIFF_WAVE: its length, how much
## either way) and in vertical streaks (CLIFF_STREAK: their width, how much), as the land's rock is.
## CLIFF_LIGHT_MOST is the most the three make together, which the tone "cliff" carries so that a vertex colour stays
## under 1; CLIFF_SHADE_MEAN the mean shade of a face's facets (0.82 to 1 each, the foot CLIFF_FOOT_SHADE of the rim).
const CLIFF_TONE: Vector2 = Vector2(5.0, 10.0)

## Round 10: how much of a face's whole height each of its columns counts as high for its tone, where the face tapers.
const CLIFF_TONE_WHOLE: float = 0.8

const RELIEF_FROM: Vector3 = Vector3(-0.55, 0.75, -0.55)

const RELIEF_FILL: float = 0.62

const RELIEF_GAIN: float = 0.5

const CLIFF_WAVE: Vector2 = Vector2(60.0, 0.08)

const CLIFF_STREAK: Vector2 = Vector2(2.6, 0.07)

const CLIFF_LIGHT_MOST: float = 1.16 * 1.08 * 1.07

const CLIFF_SHADE_MEAN: float = 0.81

const FACE_BREAK_STEP: float = 3.0

## From how high the END of a cliff or a lip that no face follows gets a rib too (build_rib()): at such a corner four
## grounds meet, each drawn by its own room, and where they do not meet the face ended in the air.
const FACE_END_RIB: float = 1.5

## The lip of rock round a corner of this room that the land meets only on the diagonal (GroundEdges.land_spans(): a
## stretch of no length at the corner, in the spans of the west or east side, `side`): the floor gives way to the land
## round the corner, a quarter circle as wide as the land's line reaches, and where the room does not ease its edge the
## floor stood over the land there as a torn fringe, two flaps with points sideways into the sky (the floor and the
## copy of it under it; panel 35 of round 4, "At a Glacier"). Rock from the lower of the two to the higher along that
## quarter circle, from LIP_LEAST apart, with a shelf under the floor's edge where the floor is the higher; one mesh, in
## a holder of the room's own ("CornerLip": the wall groups of the two sides are the rooms' across them to show).
static func build_corner_lips(view: MapRoomView, side: int) -> void:
	var spans: Array = view.side_facts.face_spans
	if spans.size() < 4 or view._catalogue == null or side % 2 != 0 or view.miniature or view.aloft or view.bridge or view.surfaced:
		return
	var layout: MapLayout = view._catalogue.layout
	var cell: Vector3i = view.cell()
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var half: float = Grid.SIZE / 2.0
	var least: float = CLIFF_LOOK_LEAST if MapElevation.water_level(layout, view.id) else LIP_LEAST
	for stretch: Vector2 in spans[side]:
		if stretch.y - stretch.x > 0.001 or absf(absf(stretch.x) - half) > 0.001:
			continue
		var corner := Vector3(view.normals[side].x * half, 0.0, stretch.x)
		# Into the room from the corner: from along the side (north or south) round to along the other side.
		var along_side := Vector3(0.0, 0.0, -signf(stretch.x))
		var along_other: Vector3 = -view.normals[side]
		var points: Array[Vector3] = []
		var owns: Array[float] = []
		var lands: Array[float] = []
		var apart: float = 0.0
		for k: int in range(7):
			var angle: float = k * PI / 12.0
			var way: Vector3 = along_side * cos(angle) + along_other * sin(angle)
			var reach: float = 0.0
			for step: int in range(15):
				reach = step * 0.3
				var p: Vector3 = corner + way * reach
				if RoomFaces.face_to_land(spans, Vector2(p.x, p.z)) >= TerrainFacts.edge_reach(origin + Vector2(p.x, p.z)) - 0.001:
					break
			# On the two sides' lines it ends where a face standing on that line breaks (round 6; face_break()).
			if k == 0 or k == 6:
				var broken: float = RoomFaces.face_break(view, spans, Vector2(corner.x, corner.z), corner, way, along_other if k == 0 else along_side)
				if broken > 0.0:
					reach = broken + 0.15
			# A little inside the floor's edge, which is drawn pixel by pixel: the shelf covers the rest.
			var at: Vector3 = corner + way * maxf(reach - 0.15, 0.0)
			points.append(at)
			owns.append(RoomGroundFrame.ground_here(view, at))
			lands.append(RoomFaces.face_land(view, at))
			apart = maxf(apart, absf(owns[k] - lands[k]))
		if apart < least:
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%s:corner-lip:%d:%d" % [view.id, side, roundi(stretch.x)]).hash()
		var columns: Array[Array] = []
		for k: int in range(7):
			var inward: Vector3 = (points[k] - corner).normalized() if points[k].distance_to(corner) > 0.01 else (along_side + along_other).normalized()
			var low: float = minf(owns[k], lands[k])
			var high: float = maxf(owns[k], lands[k])
			var gap: float = high - low
			var floor_over: bool = owns[k] > lands[k]
			# Out over the lower ground at the foot (the land's, out towards the corner, where the floor is the higher).
			var out: Vector3 = -inward if floor_over else inward
			var foot: float = minf(0.25 * gap, 1.2)
			var column: Array[Vector3] = []
			column.append(points[k] + out * (foot + 0.3) + Vector3.UP * (low - 0.3 - 0.4 * foot))
			column.append(points[k] + out * foot * rng.randf_range(0.5, 1.0) + Vector3.UP * lerpf(low, high, 0.35))
			column.append(points[k] + out * foot * rng.randf_range(0.0, 0.4) + Vector3.UP * lerpf(low, high, 0.75))
			column.append(points[k] + Vector3.UP * (high + minf(0.25 * gap, 0.3) * rng.randf_range(0.2, 1.0)))
			# The shelf: under the edge of whichever is the higher there, the floor's or the land's.
			column.append(points[k] - out * 1.1 + Vector3.UP * (high - 0.06))
			columns.append(column)
		var triangles: int = 0
		for k: int in range(6):
			if absf(owns[k] - lands[k]) < FACE_LEAST and absf(owns[k + 1] - lands[k + 1]) < FACE_LEAST:
				continue
			var floor_over: bool = (owns[k] - lands[k]) + (owns[k + 1] - lands[k + 1]) > 0.0
			var middle: Vector3 = (points[k] + points[k + 1]) * 0.5
			var seen_from: Vector3 = (corner - middle).normalized() if floor_over else (middle - corner).normalized()
			for row: int in range(4):
				var a: Vector3 = columns[k][row]
				var b: Vector3 = columns[k + 1][row]
				var d: Vector3 = columns[k][row + 1]
				var e: Vector3 = columns[k + 1][row + 1]
				for triangle: Array in [[a, b, e], [a, e, d]]:
					var p0: Vector3 = triangle[0]
					var p1: Vector3 = triangle[1]
					var p2: Vector3 = triangle[2]
					if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
						continue
					# The front (its corners clockwise as seen) towards the lower ground; the shelf's from above.
					var front: Vector3 = Vector3.UP if row == 3 else seen_from + Vector3.UP * 0.2
					if (p2 - p0).cross(p1 - p0).dot(front) < 0.0:
						var swap: Vector3 = p1
						p1 = p2
						p2 = swap
					var shade: float = rng.randf_range(0.8, 1.0)
					var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
					tool.set_normal(lit)
					# The land's rock from CLIFF_TONE.x apart, as the faces it stands between (cliff_colour()).
					tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), lean_of(cliff_steep(apart / (2.0 * CLIFF_LEAN_ACROSS)))), 1.0, clampf((apart - CLIFF_TONE.x) / (CLIFF_TONE.y - CLIFF_TONE.x), 0.0, 1.0) if apart > CLIFF_TONE.x else -1.0))
					for point: Vector3 in [p0, p1, p2]:
						tool.add_vertex(point)
					triangles += 1
		if triangles == 0:
			continue
		var holder := Node3D.new()
		holder.name = "CornerLip%d%s" % [side, "n" if stretch.x < 0.0 else "s"]
		holder.set_meta("face_rise", apart)
		var node := MeshInstance3D.new()
		node.name = "Rock"
		SightLand.mark(node)
		node.mesh = tool.commit()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = view.face_material(false, apart > CLIFF_TONE.x)
		holder.add_child(node)
		RoomGroundFrame.ground_node(view).add_child(holder)

## Round 10, a cliff turns a corner in ONE rounded mass (docs/relief/cliff-second-route.md, sections 2 and 7: "one
## quarter-round mass on the diagonal"). Where this room is the UPPER room of two cliffs that meet at a corner of its
## cell (GroundEdges.END_HIP on both), each of the two faces ends on a column from the hip -- the point of the corner's
## diagonal its floor is cut back to, where both tops end (face_seam_end()) -- out to its toe on the cell's line, and
## between the two columns lay a wedge of air over the corner of the cell on the diagonal, which two plumb ribs closed.
## Now a fan of CORNER_MASS columns from the hip round the corner, each down to a toe a wandering reach out from the
## corner (the two faces' own reach there, TerrainFacts.toe_reach(), swelling a little between them) on the ground
## drawn there -- the lower rooms' floors, the room's on the diagonal, or the land's --, in the faces' rock, rows and
## lean; its first and last columns stand a little past the two faces' own, inside their rock. Built by the upper room
## alone, in a holder of its own ("CornerMass"), as a corner's lip is: nothing where that room is not drawn. What stands
## on the floors keeps off it (GroundEdges.mass_corners(), cliff_clear(), cliff_taken()).
const CORNER_MASS: int = 9

static func build_corner_masses(view: MapRoomView) -> void:
	if view._catalogue == null or view._overlay == null or view.miniature or view.aloft or view.bridge or view.surfaced or view.side_steps.size() < 4 or view.wall_groups.size() < 4:
		return
	var layout: MapLayout = view._catalogue.layout
	var cell: Vector3i = view.cell()
	for corner: int in range(4):
		var at2: Vector2 = GroundEdges.CORNER_POINTS[corner]
		var side_x: int = 0 if at2.x < 0.0 else 2
		var side_y: int = 1 if at2.y < 0.0 else 3
		if int((view.side_steps[side_x] as Dictionary).get("cliffed", 0)) <= 0 or int((view.side_steps[side_y] as Dictionary).get("cliffed", 0)) <= 0:
			continue
		# The two faces' columns at this corner (build_cliff() kept them): the west or east side's north or south end,
		# the north or south side's west or east end.
		var hip_x: Dictionary = corner_hip(view, side_x, 0 if at2.y < 0.0 else 1)
		var hip_y: Dictionary = corner_hip(view, side_y, 0 if at2.x < 0.0 else 1)
		if hip_x.is_empty() or hip_y.is_empty():
			continue
		# Not where the cell on the diagonal stands as high as this room (a saddle): the two faces end as they stand.
		var diagonal: Vector3i = cell + GroundEdges.CORNER_WAYS[corner]
		var there: Array = layout.rooms_at(MapLayout.WORLD, diagonal)
		if there.size() > 1 or (there.size() == 1 and layout.ground.room_floor(view.id) - layout.ground.room_floor(str(there[0])) <= CLIFF_LOOK_LEAST) \
				or (there.is_empty() and not GroundEdges.open_cell(layout, diagonal)):
			continue
		var corner_at := Vector3(at2.x, 0.0, at2.y)
		var hip: Vector3 = hip_x["top"]
		var top: float = maxf(float(hip_x["rim"]), float(hip_y["rim"]))
		var out_x: Vector3 = view.normals[side_x]
		var out_y: Vector3 = view.normals[side_y]
		var world := Vector2(cell.x * Grid.SIZE + at2.x, -cell.y * Grid.SIZE + at2.y)
		var reach: float = TerrainFacts.toe_reach(world, GroundEdges.LAND_PAST)
		var rng := RandomNumberGenerator.new()
		rng.seed = ("corner-mass:%d:%d" % [roundi(world.x), roundi(world.y)]).hash()
		var swell: float = rng.randf_range(0.05, 0.3)
		# How far in from the cell's two lines the hip stands.
		var hip_in: float = maxf((corner_at - hip).dot(out_x), 0.0)
		var grounds: Dictionary = {}
		var lows: Array[float] = []
		var toes: Array[Vector3] = []
		var highest: float = 0.0
		for k: int in range(CORNER_MASS):
			# From 15 degrees before the one face's own column round to 15 past the other's.
			var angle: float = deg_to_rad(-15.0 + 120.0 * k / float(CORNER_MASS - 1))
			var way: Vector3 = out_x * cos(angle) + out_y * sin(angle)
			var between: float = clampf(sin(2.0 * angle), 0.0, 1.0)
			# As far out as each face's own toe stands at the corner (a low cliff's stands nearer: CLIFF_STEEP).
			var steep: float = lerpf(minf(reach, maxf(RoomFaces.CLIFF_STEEP.x * float(hip_x["gap"]) - hip_in, RoomFaces.CLIFF_STEEP.y)), minf(reach, maxf(RoomFaces.CLIFF_STEEP.x * float(hip_y["gap"]) - hip_in, RoomFaces.CLIFF_STEEP.y)),
				clampf(angle / (PI / 2.0), 0.0, 1.0))
			var out: float = steep * (1.0 + swell * between) * (0.8 if angle < 0.0 or angle > PI / 2.0 else 1.0)
			var toe: Vector3 = corner_at + way * out
			var ground: float = corner_ground(view, toe, grounds)
			toes.append(toe)
			lows.append(ground)
			highest = maxf(highest, top - ground)
		if highest < FACE_END_RIB:
			continue
		var toned: bool = highest > CLIFF_TONE.x
		var tone: float = clampf((highest - CLIFF_TONE.x) / (CLIFF_TONE.y - CLIFF_TONE.x), 0.0, 1.0) if toned else -1.0
		var light: float = (float(hip_x["light"]) + float(hip_y["light"])) * 0.5
		var rows: int = clampi(ceili(highest / CLIFF_ROW), 3, CLIFF_ROWS_MOST)
		var columns: Array[Array] = []
		for k: int in range(CORNER_MASS):
			var column: Array[Vector3] = []
			var low: float = lows[k]
			# The toe, sunk as a face's scree is; then the rows, leaning in to the hip as a face's do.
			column.append(Vector3(toes[k].x, low - 0.25, toes[k].z))
			for row: int in range(1, rows + 1):
				var t: float = clampf((row + (rng.randf_range(-0.3, 0.3) if row < rows else 0.0)) / rows, 0.0, 1.0)
				var lean: float = pow(1.0 - t, 1.3) * (1.0 + rng.randf_range(-0.12, 0.12) * (1.0 - t))
				column.append(Vector3(lerpf(hip.x, toes[k].x, lean), lerpf(low, top, t), lerpf(hip.z, toes[k].z, lean)))
			columns.append(column)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var triangles: int = 0
		for k: int in range(CORNER_MASS - 1):
			for row: int in range(rows):
				var a: Vector3 = columns[k][row]
				var b: Vector3 = columns[k + 1][row]
				var d: Vector3 = columns[k][row + 1]
				var e: Vector3 = columns[k + 1][row + 1]
				for triangle: Array in ([[a, b, e], [a, e, d]] if rng.randi() % 2 == 0 else [[a, b, d], [b, e, d]]):
					var p0: Vector3 = triangle[0]
					var p1: Vector3 = triangle[1]
					var p2: Vector3 = triangle[2]
					if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
						continue
					# Its front away from the hip, and up.
					var centre: Vector3 = (p0 + p1 + p2) / 3.0
					var outward: Vector3 = Vector3(centre.x - hip.x, 0.0, centre.z - hip.z).normalized() + Vector3.UP * 0.3
					if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
						var swap: Vector3 = p1
						p1 = p2
						p2 = swap
					var own: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
					var shade: float = rng.randf_range(0.82, 1.0) * lerpf(CLIFF_FOOT_SHADE, 1.0, minf(1.0, (row + 0.5) / rows))
					tool.set_normal(RoomWaysBuilder.lit_normal(own))
					tool.set_color(cliff_colour(shade, relief_normal(own, maxf(float(hip_x["lean"]), float(hip_y["lean"]))), light, tone))
					for point: Vector3 in [p0, p1, p2]:
						tool.add_vertex(point)
					triangles += 1
		if triangles == 0:
			continue
		var holder := Node3D.new()
		holder.name = "CornerMass%d" % corner
		holder.set_meta("face_rise", highest)
		holder.set_meta("mass_toes", PackedVector3Array(toes))
		var node := MeshInstance3D.new()
		node.name = "Rock"
		SightLand.mark(node)
		node.mesh = tool.commit()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = view.face_material(false, toned)
		holder.add_child(node)
		RoomGroundFrame.ground_node(view).add_child(holder)

## What build_cliff() kept of the end of this room's face on `side` at `end` where two of its cliffs turn a corner
## (the holder's `FaceHolder.hips`): {} where the side has no such face or the end is no hip.
static func corner_hip(view: MapRoomView, side: int, end: int) -> Dictionary:
	for holder: Node in (view.ground_sides[side].get_children() if view.ground_sides[side] != null else []):
		if str(holder.name).begins_with("Face") and holder is FaceHolder and not (holder as FaceHolder).hips.is_empty():
			return (holder as FaceHolder).hips.get(end, {})
	return {}

## The ground drawn at `point` of this room's frame round one of its corners (build_corner_masses()), over this room's
## floor: its own inside its cell, the floor of the room in the cell the point lies in (`known` remembers each room's
## relief and eased edge), or the land's as it is drawn where no room stands.
static func corner_ground(view: MapRoomView, point: Vector3, known: Dictionary) -> float:
	var half: float = Grid.SIZE / 2.0
	var east: int = floori((point.x + half) / Grid.SIZE)
	var south: int = floori((point.z + half) / Grid.SIZE)
	if east == 0 and south == 0:
		return RoomGroundFrame.ground_here(view, point)
	var layout: MapLayout = view._catalogue.layout
	var there: Array = layout.rooms_at(MapLayout.WORLD, view.cell() + Vector3i(east, -south, 0))
	if there.size() != 1 or not RoomFacts.land_cell(layout, str(there[0])):
		return RoomFaces.face_land(view, point)
	var other: String = str(there[0])
	if not known.has(other):
		var indoor: bool = MapPresentation.is_indoor(view._catalogue, view._overlay, other)
		known[other] = [TerrainFacts.relief_of(view._catalogue, other, not indoor),
			PackedFloat32Array() if indoor or layout.realised(other) else TerrainFacts.land_edge(view._catalogue, other)]
	return layout.ground.room_floor(other) - layout.ground.room_floor(view.id) + GroundHeight.room_drawn_at(known[other][0], known[other][1],
		Vector2(point.x - east * Grid.SIZE, point.z - south * Grid.SIZE))

## A face as a cliff (face_look()): ONE mesh of faceted rock in the face's material, each facet lit by the land's
## leaning normal and a shade of its own, as the face a ledge climbs is. From the foot up: scree against the foot,
## lying on the lower ground; the rock, leaning back from a foot that stands out towards the lower room (the higher
## the further, CLIFF_REACH) in buttresses, to the rim; a "cliff" is broken by benches, each a tread that comes and
## goes along the face, so that a wall of thirty units is not one sheet; and a crest standing over the rim -- none
## where the upper side is the land of an empty cell, which rises on behind the face.
##
## Round 5. `grounds` (face_grounds()) are the two grounds along the side, and every column is built between its own
## two: the foot on the lower, the rim on the upper, standing out by what THAT column's height gives, towards whichever
## side is the lower there (against the land the two may change places along a side), and nothing at all where the two
## meet. So no cliff stands free over the ground behind its top or hangs under the ground at its foot.
## A row of faces along one line reads as one cliff: the buttresses, the benches, the batter and the crest's height are
## waves of where a point lies along the LINE (face_row()), not of the one edge, so they run on from a face into the
## next; where the row runs on past an end (`step.runs_on`, face_runs_on()) the face does not close to the line there
## but ends as it stands, with a cap of rock from its last column back to the line, so that nothing shows behind it
## whatever the next face builds. At an end where no face follows, nothing stands out, and the corner closes as a
## slab's does. Everything is seeded by the line or the edge and by where a point lies along it on the map, and the
## columns are taken in the map's order, so both rooms build the same mesh.
##
## Round 6. A cliff has a BODY and a row of cliffs one outline:
##   - the rim of a face between a room and what lies under it stands FORWARD of the cell's line (CLIFF_FORWARD, a
##     wave of the row: in plan the row is no ruled line), and the rock goes on back from the rim over the line as a
##     shoulder lying on the upper ground -- the crest's peak, a shoulder about the line, its back CLIFF_SHOULDER
##     behind it on the ground as it is drawn there --, so that seen from behind or edge-on there is rock behind the
##     face, and from above the edge of the rock on the upper ground wanders too;
##   - the crest's height is the row's (two waves, CLIFF_CREST), with a little of the column's own chance;
##   - on a stretch of the row a cliff's middle bench is a real ledge (up to CLIFF_LEDGE deep), where the rim stands
##     little forward: two steps and not one wall;
##   - at a joint of the row the column has its benches too (no chance: the two faces lie on one line where they are
##     as high as each other, and the cap closes what is left);
##   - where the land is the higher ground along a seam, the shelf behind the rim follows the LAND up to its edge
##     (lying level, it passed under that edge where the land climbs away, and one looked from the room under the
##     land's edge at the sky: round 5's panels 46 and 48);
##   - where a floor is gone near an end of the side the face BREAKS (`grounds[5]`): no rock is stretched from the
##     full height to none (the needle of panel 26), a rib of rock stands on the break (build_rib()).
static func build_cliff(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary, rise: float, grounds: Array = []) -> void:
	if grounds.is_empty():
		grounds = RoomFaces.face_grounds(view, side, plane, step, rise)
	var owns: PackedFloat32Array = grounds[0]
	var theirses: PackedFloat32Array = grounds[1]
	var points: PackedVector3Array = grounds[2]
	var spreads: PackedFloat32Array = grounds[3]
	var breaks: PackedInt32Array = grounds[5]
	var gone: Vector4 = grounds[6]
	# A cliff side (round 9, cliff_grounds()): the points are the cliff's TOP line, on the edge the upper room's floor
	# is cut back to, and `lines` says where each column's foot lies along the side. Its toes, for the measure.
	var cliffed: bool = grounds.size() > 7
	var lines: PackedFloat32Array = grounds[7] if cliffed else PackedFloat32Array()
	var knees: PackedFloat32Array = grounds[8] if grounds.size() > 8 else PackedFloat32Array()
	var toes := PackedVector3Array()
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var key: String = view.edge_key(side)
	# How high it is for its look and its rows: the step between the floors, or the largest gap against the land.
	var height: float = absf(RoomFaces.face_gap(step, rise, grounds))
	var land: bool = str(step.get("room", "")).is_empty()
	# Over a fall the face is steeper (FALL_REACH): where this room is the higher ground.
	var over_fall: bool = not cliffed and not land and view._catalogue != null and not view.id.is_empty() \
		and Storeys.fall_across(view._catalogue.layout, view.id, str(step["room"]))
	var look: String = RoomFaces.face_look(step, height)
	if look.is_empty():
		look = "crag"
	var benches: int = mini(3, floori(height / CLIFF_BENCH_EVERY)) if look == "cliff" else 0
	var per_bench: int = maxi(1, roundi(float(clampi(ceili(height / CLIFF_ROW), 3, CLIFF_ROWS_MOST)) / (benches + 1)))
	var tread: float = clampf(0.3 + 0.02 * height, 0.4, 0.7)
	var runs_on: Vector2 = step.get("runs_on", Vector2.ZERO)
	# A cliff side's row runs on where its FOOT does (GroundEdges.foot_stretch(): the lower room next along the line
	# has a cliff's foot on the same line), which the floor's shader and what is kept off the foot read too.
	var foot: Vector2 = step.get("foot", Vector2(-GroundEdges.LAND_PAST, GroundEdges.LAND_PAST))
	if cliffed:
		runs_on = Vector2(1.0 if foot.x < -Grid.SIZE else 0.0, 1.0 if foot.y > Grid.SIZE else 0.0)
	# Round 10, corners and ends. How a cliff side ends at each end (GroundEdges.cliff_end()): only a closed end has a
	# rib; and where a face or a lip against the land meets a cliff at an end (face_meets()), neither closes there.
	var end_kinds: Vector2i = step.get("ends", Vector2i.ZERO) if cliffed else Vector2i.ZERO
	var meets: Vector2 = step.get("meets", Vector2.ZERO)
	if not cliffed:
		runs_on = Vector2(maxf(runs_on.x, meets.x), maxf(runs_on.y, meets.y))
	# Round 8: from CLIFF_TONE.x high it is the land's rock (cliff_colour()); a lower one is the bank's as it was.
	var toned: bool = height > CLIFF_TONE.x
	# The waves of the row: seeded by the line, read at the point's place along it.
	var row: Array = RoomFaces.face_row(view, side)
	var middle: float = row[1]
	var waves := RandomNumberGenerator.new()
	waves.seed = (str(row[0]) + ":cliff").hash()
	var phases: Array[float] = []
	for i: int in range(16):
		phases.append(waves.randf_range(0.0, TAU))
	var streak_seed: String = str(row[0]) + ":streak"
	# How far each column has turned into the land's rock (-1: the bank's rock, the mesh's material too) and how light
	# the row is there (row_light()).
	var tones: Array[float] = []
	var lights: Array[float] = []
	# As how steep a slope each column takes the land's relief light (round 10, relief_normal()): the row's 40 degrees,
	# and its own normal where steep land stands beside it (cliff_steeps(): past an end, over CLIFF_LEAN_REACH along the
	# row; before the lower room, all along); a face against the land, by how steep the land stands across it.
	var leans: Array[float] = []
	var steeps: Vector3 = cliff_steeps(view, side, int(step.get("cliffed", 0)), plane) if cliffed else Vector3.ZERO
	var ends := RandomNumberGenerator.new()
	ends.seed = (key + ":cliff").hash()
	var end_width: float = ends.randf_range(1.0, 2.5)
	var columns: Array[Array] = []
	var shades: Array[float] = []
	# Which way each column looks (towards its lower side), how much of it there is, and its rim.
	var looks: Array[Vector3] = []
	var gaps: Array[float] = []
	var rims: Array[float] = []
	# Where the side's two ends lie along the map (a seam's stand in from the corners: face_seam_end()).
	var first_at: float = -Grid.SIZE / 2.0 if cliffed else (points[0 if run > 0.0 else 16] - plane).dot(tangent) * run
	var last_at: float = Grid.SIZE / 2.0 if cliffed else (points[16 if run > 0.0 else 0] - plane).dot(tangent) * run
	for step_along: int in range(17):
		# In the map's order, whichever room builds it.
		var index: int = step_along if run > 0.0 else 16 - step_along
		var map_along: int = -8 + step_along
		var at: Vector3 = points[index]
		# Where its foot stands on the side's line: under it, but on a cliff side, whose top stands back from the line.
		var line_at: Vector3 = plane + tangent * lines[index] if cliffed else at
		# Where it stands along the side on the map: a whole unit, but beside a break and at a seam's end.
		var map_at: float = (line_at - plane).dot(tangent) * run
		var on_line: float = middle + map_at
		var own: float = owns[index]
		var theirs: float = theirses[index]
		var low: float = minf(own, theirs)
		var high: float = maxf(own, theirs)
		var gap: float = high - low
		# Along the floor's wandering edge: how far the edge winds near this column, which a shelf of rock behind the
		# rim covers, under the edge of the higher ground (face_grounds()).
		var spread: float = (spreads[index] + 0.4) * clampf(gap / 0.5, 0.0, 1.0) if not spreads.is_empty() else 0.0
		# Towards the lower side: this room's where the ground across is the higher.
		var toward: Vector3 = -normal if theirs > own else normal
		looks.append(toward)
		gaps.append(gap)
		tones.append(clampf((maxf(gap, CLIFF_TONE_WHOLE * height) - CLIFF_TONE.x) / (CLIFF_TONE.y - CLIFF_TONE.x), 0.0, 1.0) if toned else -1.0)
		lights.append(row_light(on_line, phases[13], streak_seed))
		if cliffed:
			var from_first: float = map_at + Grid.SIZE / 2.0
			leans.append(lean_of(maxf(steeps.z, maxf(steeps.x * (1.0 - smoothstep(0.0, CLIFF_LEAN_REACH, from_first)),
				steeps.y * (1.0 - smoothstep(0.0, CLIFF_LEAN_REACH, Grid.SIZE - from_first))))))
		else:
			leans.append(lean_of(cliff_steep(land_lean(view, at, normal))) if land and RoomFaces.land_read(view) else CLIFF_LEAN_ROW)
		# What this column's own height gives: how far the foot stands out, how high the scree lies.
		var falls: bool = over_fall and own > theirs
		var reach: float = clampf(CLIFF_REACH.x + CLIFF_REACH.y * gap, 1.0, CLIFF_REACH.z)
		var scree: float = minf(clampf(CLIFF_TALUS.x * gap, CLIFF_TALUS.y, CLIFF_TALUS.z), gap * 0.45)
		if falls:
			reach = minf(reach, FALL_REACH)
			scree = 0.0
		var scree_run: float = minf(1.1 * scree, reach * 0.5)
		var batter: float = lerpf(CLIFF_BATTER.x, CLIFF_BATTER.y, 0.5 + 0.5 * sin(on_line * 0.21 + phases[6]))
		var end_of: int = 0 if step_along < 8 else 1
		var joint: bool = (step_along == 0 or step_along == 16) and runs_on[end_of] > 0.5
		var lean: float = maxf(0.4, reach - scree_run - benches * tread) * batter
		# Nothing stands out where the two grounds meet, nor at an end of the side no face follows.
		var from_end: float = minf(map_at - first_at, last_at - map_at)
		var closed: float = 1.0 if runs_on[end_of] > 0.5 else smoothstep(0.0, 1.0, from_end / end_width)
		if cliffed:
			# A cliff side closes as its toe comes in (TerrainFacts.toe_reach()), by where the point lies along the side.
			var along_side: float = line_at.z if side % 2 == 0 else line_at.x
			closed = smoothstep(0.0, TerrainFacts.CLIFF_CLOSE, minf(along_side - foot.x, foot.y - along_side))
		var full: float = clampf(gap / CLIFF_LOOK_LEAST, 0.0, 1.0) * closed
		var buttress: float = 0.55 + 0.3 * sin(on_line * 0.55 + phases[0]) + 0.15 * sin(on_line * 1.3 + phases[1])
		# The crest stands over the rim where the upper side is a room's ground; none where it is the land's, which
		# rises on behind the face.
		var crested: bool = not (land and theirs > own)
		# Nor where the upper room's floor is gone at this place (near an end of the side): the land is the upper ground.
		var from_low: float = (line_at - plane).dot(tangent) + Grid.SIZE / 2.0
		if (spreads.is_empty() or cliffed) and ((from_low < gone.z or Grid.SIZE - from_low < gone.w) if theirs > own else (from_low < gone.x or Grid.SIZE - from_low < gone.y)):
			crested = false
			# (A cliff side's column there stands on the cell's line, as a face on the line does: no shelf behind it.)
			if cliffed:
				spread = 0.0
		# How far the rim stands forward of the line (round 6): the row's, never along a seam, which wanders already.
		var forward: float = 0.0
		if crested and spreads.is_empty():
			forward = CLIFF_FORWARD * clampf(0.5 + 0.3 * sin(on_line * 0.157 + phases[8]) + 0.2 * sin(on_line * 0.23 + phases[9]), 0.0, 1.0)
			if falls:
				forward *= FALL_FORWARD
		var treads: Array[float] = []
		for bench: int in range(benches):
			var deep: float = tread * 1.6 * maxf(0.0, sin(on_line * (0.35 + 0.17 * bench) + phases[2 + bench]))
			if bench == benches / 2:
				# The ledge: on a stretch of the row, where the rim stands little forward.
				deep = lerpf(deep, CLIFF_LEDGE, smoothstep(0.55, 0.8, 0.5 + 0.5 * sin(on_line * 0.09 + phases[11])) * (1.0 - forward / CLIFF_FORWARD))
			treads.append(deep * clampf(gap / CLIFF_BENCH_EVERY, 0.0, 1.0) * (FALL_TREAD if falls else 1.0))
		# A cliff side (round 9): the column LEANS, from its top on the cut floor's edge out to a toe on the lower
		# room's floor -- `lean_way` and `lean_run` from the one to the other on the map, which near a corner is not
		# straight across the side --, the scree on the last of it (`lean_scree`), the rock's foot `lean_base` and its
		# benches' treads out from the top.
		var lean_way: Vector3 = toward
		var lean_run: float = 0.0
		var lean_scree: float = 0.0
		var lean_base: float = 0.0
		var tread_share: float = 1.0
		if cliffed:
			var toe_out: float = cliff_toe(view, side, line_at, foot)
			# Towards an end where the lower room next along the line has its own face against the land on this line
			# (END_MEETS), the toe comes in to the land's line, where that face begins: the foot runs into it.
			for end: int in range(2):
				if end_kinds[end] == GroundEdges.END_MEETS:
					var along_here: float = line_at.z if side % 2 == 0 else line_at.x
					var cell_here: Vector3i = view.cell()
					toe_out = lerpf(minf(toe_out, TerrainFacts.edge_reach(Vector2(cell_here.x * Grid.SIZE + line_at.x, -cell_here.y * Grid.SIZE + line_at.z))), toe_out,
						smoothstep(0.0, TerrainFacts.CLIFF_TAPER, (along_here + Grid.SIZE / 2.0) if end == 0 else (Grid.SIZE / 2.0 - along_here)))
			# A low cliff's toe stands nearer (round 10): from its top, cut back as far as a tall cliff's, out to its toe
			# it runs CLIFF_STEEP.x of its height at the most (about 60 degrees on the whole), the toe CLIFF_STEEP.y out
			# at the least. A cliff of 12 lay back at 45 degrees over 9 units, a ramp of facets (the faces from 10 in
			# rock country); where its top stands back little the foot still wanders as far as it did.
			toe_out = minf(toe_out, maxf(RoomFaces.CLIFF_STEEP.x * gap - maxf((line_at - at).dot(toward), 0.0), RoomFaces.CLIFF_STEEP.y))
			var toe_point: Vector3 = line_at + toward * toe_out * clampf(gap / CLIFF_LOOK_LEAST, 0.0, 1.0)
			var to_toe := Vector3(toe_point.x - at.x, 0.0, toe_point.z - at.z)
			lean_run = to_toe.length()
			if lean_run > 0.01:
				lean_way = to_toe / lean_run
			lean_scree = minf(scree_run * full, 0.4 * lean_run)
			var rock_run: float = lean_run - lean_scree * lerpf(0.6, 1.0, clampf(buttress, 0.0, 1.0))
			var all_treads: float = 0.0
			for deep: float in treads:
				all_treads += deep
			tread_share = minf(1.0, 0.5 * rock_run / maxf(all_treads, 0.001))
			lean_base = rock_run - all_treads * tread_share
		var column: Array[Vector3] = []
		var rock_foot: float = low + scree * full
		var first: bool = column.is_empty() and columns.is_empty()
		for segment_index: int in range(benches + 1):
			# The rows of one stretch between two benches; the bench at its top is a tread out to the rows above.
			var above: float = 0.0
			for bench: int in range(segment_index, benches):
				above += treads[bench]
			var from: float = float(segment_index) / (benches + 1) + (0.08 * sin(on_line * 0.4 + phases[5]) if segment_index > 0 else 0.0)
			var to: float = float(segment_index + 1) / (benches + 1) + (0.08 * sin(on_line * 0.4 + phases[5]) if segment_index < benches else 0.0)
			for row_index: int in range(per_bench + 1):
				var rng := RandomNumberGenerator.new()
				rng.seed = ("%s:cliff:%d:%d:%d" % [key, map_along, segment_index, row_index]).hash()
				var inner: bool = row_index > 0 and row_index < per_bench
				var jitter: float = rng.randf_range(-0.3, 0.3) if inner and not joint else 0.0
				var t: float = lerpf(from, to, clampf((row_index + jitter) / per_bench, 0.0, 1.0))
				var broken: float = 0.0 if joint else rng.randf_range(-1.0, 1.0) * LEDGE_FACE_BREAK * (1.0 - t)
				# From the foot, which stands out as far as it did, back to the rim, which stands `forward`.
				var rock: float = maxf(lean * buttress - forward, 0.0) * pow(1.0 - t, 1.3) + above + broken
				var out: float = (forward + clampf(rock, 0.0, (FALL_REACH if falls else CLIFF_REACH.z) - scree_run - forward)) * full
				# The way out from the column's top on the map: towards the lower side; a cliff side's, along its lean.
				var way_out: Vector3 = toward
				if cliffed:
					way_out = lean_way
					out = clampf(lean_base * pow(1.0 - t, 1.3) + above * tread_share + broken * minf(1.0, lean_run * 0.5),
						0.0, maxf(lean_run - 0.5 * lean_scree, 0.0))
					# Over the land's edge on the cell's line, where the upper floor is gone to the land (cliff_grounds()'s
					# knee): no further out than the straight way from the top to the knee while above it, and past the
					# line below it.
					if index < knees.size() and not is_nan(knees[index]) and high > knees[index] + 0.3:
						var to_line: float = maxf((line_at - at).dot(toward), 0.0) / maxf(lean_way.dot(toward), 0.3)
						var height_here: float = lerpf(rock_foot, high, t)
						if height_here >= knees[index]:
							out = minf(out, to_line * (high - height_here) / (high - knees[index]))
						else:
							out = maxf(out, minf(to_line + 0.15, lean_run))
				var slide: float = rng.randf_range(-CLIFF_SLIDE, CLIFF_SLIDE)
				if column.is_empty():
					# The scree: its toe on the lower ground, a lump of it halfway, up to the rock's foot.
					var toe: float = out + scree_run * full * (1.0 if joint else rng.randf_range(0.8, 1.15))
					var lump: float = out + scree_run * full * (0.5 if joint else rng.randf_range(0.3, 0.7))
					if cliffed:
						# The toe stands where the map says (cliff_toe()), whatever the rock above it does.
						lump = out + (lean_run - out) * (lump - out) / maxf(toe - out, 0.001)
						toe = lean_run
					var toe_at: Vector3 = at + way_out * toe
					var toe_ground: float = RoomFaces.face_ground_near(view, side, step, rise, toe_at, gone) if spreads.is_empty() or cliffed \
						else (RoomGroundFrame.ground_here(view, toe_at) if toward.dot(normal) < 0.0 else RoomFaces.face_land(view, toe_at))
					# Never over the foot of the rock: on ground that climbs towards the lower side the scree lies
					# level with it at the most.
					column.append(Vector3(toe_at.x, minf(toe_ground, rock_foot) - 0.25, toe_at.z))
					toes.append(toe_at)
					column.append(Vector3(at.x, lerpf(low, rock_foot, 0.55 if joint else rng.randf_range(0.35, 0.75)), at.z) + way_out * lump)
					if first:
						shades.append_array([CLIFF_FOOT_SHADE * 0.94, CLIFF_FOOT_SHADE * 0.97])
				# Slid a little along the face too, so that its facets are no ruled columns (the map's way, for both
				# rooms); not at the side's two ends, which meet what stands beside them, nor beside a break.
				column.append(Vector3(at.x, lerpf(rock_foot, high, t), at.z) + way_out * out
					+ tangent * run * slide * full * (0.0 if from_end < 0.5 or absf(map_at - roundf(map_at)) > 0.01 else 1.0))
				if first:
					shades.append(lerpf(CLIFF_FOOT_SHADE, 1.0, t))
		# Behind the rim, three points in every column (on the rim itself where there is nothing), so that the sheet
		# has the same rows throughout: the crest's peak, the shoulder, and its back on the upper ground; along a seam
		# the shelf over the band the floor's edge winds in, which follows the higher ground.
		# Round 8, the row's skyline: three waves of the row (19, 52 and 90 long), stretched and squared, so that
		# stretches of a rim have next to no crest and others stand; a little of the shortest wave stays everywhere, so
		# that no long stretch of a high rim is one level line.
		var ripple: float = 0.5 + 0.5 * sin(on_line * 0.33 + phases[7])
		var crest_wave: float = clampf((0.25 * ripple + 0.35 * (0.5 + 0.5 * sin(on_line * 0.12 + phases[12]))
			+ 0.4 * (0.5 + 0.5 * sin(on_line * TAU / 90.0 + phases[14])) - 0.15) / 0.7, 0.0, 1.0)
		crest_wave = 0.85 * crest_wave * crest_wave + 0.15 * ripple
		var crest_most: float = clampf(CLIFF_CREST.x * gap, CLIFF_CREST.y, CLIFF_CREST.z) * crest_wave if crested else 0.0
		crest_most = minf(crest_most, 0.25 * gap)
		var crest_rng := RandomNumberGenerator.new()
		crest_rng.seed = ("%s:crest:%d" % [key, map_along]).hash()
		var crest: float = (0.9 if joint else crest_rng.randf_range(0.8, 1.0)) * crest_most * full
		var peak_back: float = (FACE_CREST_BACK.x + 0.25 * crest + (0.0 if joint else crest_rng.randf_range(-0.12, 0.12))) * full
		rims.append(high + crest)
		if not crested:
			# Round 10: where the LAND is the upper ground the rock goes on over the land's own edge -- a low lip at the rim
			# (LAND_LIP.y), and behind it a shelf lying just OVER the land (LAND_LIP.z) out to LAND_LIP.x past the band the
			# land's edge winds in, by the land as it is drawn there (face_land()) and half a unit either way along it.
			# The shelf lay under the land before and ended at the band's bound: where the land's edge, drawn pixel by pixel,
			# stood further out than the rock's rim, the land's cut edge hung over the rim and one looked between the two
			# at the sky (panels 46 and 48 of round 9).
			# Never in a frame, which has no land (land_read()): there the rim ends at the higher ground's own height.
			var over_land: bool = RoomFaces.land_read(view) and gap >= FACE_LEAST and (cliffed or theirs > own)
			if over_land:
				var lip: float = RoomFaces.LAND_LIP.y * clampf(gap / 1.5, 0.0, 1.0)
				column[column.size() - 1] += Vector3.UP * lip
				rims[rims.size() - 1] = high + lip
				# Over the land across the band and half of LAND_LIP.x past it; its last edge goes under the land.
				var backs: Array[float] = [spread * 0.5, spread + RoomFaces.LAND_LIP.x * 0.5, spread + RoomFaces.LAND_LIP.x]
				for k: int in range(3):
					var behind: Vector3 = at - toward * backs[k]
					var land_there: float = maxf(RoomFaces.face_land(view, behind), maxf(RoomFaces.face_land(view, behind + tangent * 0.5), RoomFaces.face_land(view, behind - tangent * 0.5)))
					column.append(Vector3(behind.x, (maxf(land_there, high) + RoomFaces.LAND_LIP.z) if k < 2 else minf(RoomFaces.face_land(view, behind), land_there) - 0.3, behind.z))
			elif spread > 0.0:
				var half_way: Vector3 = at - toward * spread * 0.5
				var far: Vector3 = at - toward * spread
				column.append(Vector3(half_way.x, maxf(RoomFaces.face_land(view, half_way), high) - 0.08, half_way.z))
				column.append(Vector3(far.x, maxf(RoomFaces.face_land(view, far), high) - 0.08, far.z))
				column.append(Vector3(far.x, maxf(RoomFaces.face_land(view, far), high) - 0.08, far.z))
			else:
				column.append_array([Vector3(at.x, high, at.z), Vector3(at.x, high, at.z), Vector3(at.x, high, at.z)])
		elif not spreads.is_empty():
			# A lip whose floor is the higher ground: the peak, and the shelf under the floor's edge.
			var half_way: Vector3 = at - toward * (peak_back + spread * 0.5)
			var far: Vector3 = at - toward * (peak_back + (FACE_CREST_BACK.y - FACE_CREST_BACK.x) * full + spread)
			column.append(Vector3(at.x, high + crest, at.z) - toward * peak_back)
			# (A cliff side's upper floor may be the room's across: face_ground_near() reads whichever it is.)
			var half_ground: float = high if spread <= 0.0 else RoomFaces.face_ground_near(view, side, step, rise, half_way, gone) if cliffed else RoomGroundFrame.ground_here(view, half_way)
			var far_ground: float = high if spread <= 0.0 else RoomFaces.face_ground_near(view, side, step, rise, far, gone) if cliffed else RoomGroundFrame.ground_here(view, far)
			column.append(Vector3(half_way.x, half_ground - 0.06, half_way.z))
			column.append(Vector3(far.x, far_ground - 0.06, far.z))
		else:
			var depth: float = clampf(0.6 + 0.25 * gap, CLIFF_SHOULDER.x, CLIFF_SHOULDER.y * lerpf(CLIFF_SHOULDER_PLAIN, 1.0, clampf(crest_most / CLIFF_CREST.z, 0.0, 1.0))) \
				* (0.45 + 0.55 * (0.5 + 0.5 * sin(on_line * 0.19 + phases[10]))) * full
			var shoulder_at: Vector3 = at + toward * (forward * full - lerpf(peak_back, forward * full + depth, 0.5))
			var back_at: Vector3 = at - toward * maxf(depth, peak_back - forward * full + 0.3 * full)
			column.append(Vector3(at.x, high + crest, at.z) + toward * (forward * full - peak_back))
			column.append(Vector3(shoulder_at.x, maxf(high + maxf(0.15, 0.45 * crest_most) * full, RoomFaces.face_ground_near(view, side, step, rise, shoulder_at, gone) + 0.1 * full), shoulder_at.z))
			column.append(Vector3(back_at.x, RoomFaces.face_ground_near(view, side, step, rise, back_at, gone) - 0.1 * full if full > 0.0 else high, back_at.z))
		if first:
			shades.append_array([1.0, 1.0, 1.0])
		columns.append(FaceDressing.held_back(column, plane, toward, side, step["gate_hold"]) if step.has("gate_hold") else column)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: int = columns[0].size() - 1
	var counted: Array[int] = [0]
	# One sheet, columns in the map's order and rows from the foot up: every triangle of a stretch is wound the same
	# way, the side towards the lower ground its front, whatever way a facet leans -- a tread, an overhang, the
	# crest's back. (Wound facet by facet against a direction, a facet leaning away was turned inside out and the sky
	# showed through.)
	# `c_left` and `c_right`: the columns the two belong to, for their rock's tone and the row's light there.
	var emit := func(left: Array, right: Array, toward: Vector3, seed_text: String, c_left: int, c_right: int) -> void:
		var turned: bool = (tangent * run).cross(Vector3.UP).dot(toward) > 0.0
		var facets := RandomNumberGenerator.new()
		facets.seed = seed_text.hash()
		for row_index: int in range(last):
			var a: Vector3 = left[row_index]
			var b: Vector3 = right[row_index]
			var d: Vector3 = left[row_index + 1]
			var e: Vector3 = right[row_index + 1]
			for triangle: Array in [[a, b, e, c_left, c_right, c_right], [a, e, d, c_left, c_right, c_left]]:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				var of: Array[int] = [triangle[3], triangle[4], triangle[5]]
				var shade: float = facets.randf_range(0.82, 1.0) * (shades[row_index] + shades[row_index + 1]) * 0.5
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					continue
				if turned:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
					of = [of[0], of[2], of[1]]
				var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
				tool.set_normal(lit)
				var corners: Array[Vector3] = [p0, p1, p2]
				for corner: int in range(3):
					tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), leans[of[corner]]), lights[of[corner]], tones[of[corner]]))
					tool.add_vertex(corners[corner])
				counted[0] += 1
	# The breaks, as the columns are taken: between column c and the next.
	var broken_at: Array[int] = []
	for index: int in breaks:
		broken_at.append(index if run > 0.0 else 15 - index)
	var ribs := PackedVector3Array()
	var rib_triangles := PackedInt32Array()
	# The ends (in the map's order) where this face ends in a hollow of the room, behind the face of the next side.
	var hollows := Vector2i.ZERO
	# Why each rib stands (round 10, for the count): "break" where a floor is gone to the land near an end of a side,
	# "cliff end" at a cliff side's closed end (GroundEdges.END_CLOSED), "seam end" at an end of a face against the
	# land, "lip end" at a lip's.
	var rib_reasons := PackedStringArray()
	for c: int in range(columns.size() - 1):
		# Nothing where the two grounds meet along this unit of the side.
		if gaps[c] < FACE_LEAST and gaps[c + 1] < FACE_LEAST:
			continue
		if c in broken_at:
			# A break: no rock from the one column's height to the other's. A rib stands on it, by the higher of the
			# two, looking the way that one looks.
			var taller: int = c if gaps[c] >= gaps[c + 1] else c + 1
			var here: Vector3 = (points[c if run > 0.0 else 16 - c] + points[c + 1 if run > 0.0 else 15 - c]) * 0.5
			var made: int = build_rib(view, tool, side, step, rise, here, maxf(rims[c], rims[c + 1]), looks[taller], gone, "%s:rib:%d" % [key, c],
				false, false, FACE_BREAK_STEP, tones[taller], lights[taller], leans[taller])
			if made > 0:
				ribs.append(Vector3(here.x, maxf(rims[c], rims[c + 1]), here.z))
				rib_triangles.append_array([counted[0], made])
				rib_reasons.append("break")
			counted[0] += made
			continue
		if gaps[c] >= FACE_LEAST and gaps[c + 1] >= FACE_LEAST and looks[c].dot(looks[c + 1]) < 0.0:
			# The two grounds change places between these two columns (against the land they may): the rock of each
			# runs to nothing at the point where they cross, each looking its own way.
			var where: float = gaps[c] / (gaps[c] + gaps[c + 1])
			var index: int = c if run > 0.0 else 16 - c
			var next_index: int = c + 1 if run > 0.0 else 15 - c
			var met := Vector3(lerpf(points[index].x, points[next_index].x, where), lerpf(owns[index], owns[next_index], where),
				lerpf(points[index].z, points[next_index].z, where))
			var pinch: Array[Vector3] = []
			for row_index: int in range(last + 1):
				pinch.append(met)
			emit.call(columns[c], pinch, looks[c], "%s:facets:%d" % [key, c], c, c)
			emit.call(pinch, columns[c + 1], looks[c + 1], "%s:facets:%d:b" % [key, c], c + 1, c + 1)
			continue
		emit.call(columns[c], columns[c + 1], looks[c] if gaps[c] >= gaps[c + 1] else looks[c + 1], "%s:facets:%d" % [key, c], c, c + 1)
	# An end no face follows, still standing: a rib round the corner (FACE_END_RIB).
	for end: int in range(2):
		var c: int = 0 if end == 0 else columns.size() - 1
		# (A seam's too where the next room's may follow: that room's floor may ease to the land and build none.)
		if (runs_on[end] > 0.5 and (spreads.is_empty() or cliffed)) or gaps[c] < FACE_END_RIB or meets[end] > 0.5:
			continue
		# Nor in a space that shows what lies below, where no land is read past the end (land_read()) and the rock of
		# the shaft stands there (ShaftLiner, the instance's rock): the ribs stood as obelisks 20 tall either side of
		# the climb down to the floor of the chasm of Unqalome (the "cliff end ribs" of its design's known faults).
		if view._catalogue != null and Storeys.below_shown(view._catalogue.layout, view._catalogue.layout.frame_of(view.id)):
			continue
		var here: Vector3 = points[c if run > 0.0 else 16 - c]
		var made: int = build_rib(view, tool, side, step, rise, here, rims[c], looks[c], gone, "%s:end:%d" % [key, end], true, not spreads.is_empty() and not cliffed, FACE_END_RIB,
			tones[c], lights[c], leans[c])
		if made > 0:
			ribs.append(Vector3(here.x, rims[c], here.z))
			rib_triangles.append_array([counted[0], made])
			rib_reasons.append("cliff end" if cliffed else ("lip end" if bool(step.get("lip", false)) else "seam end"))
		counted[0] += made
	# The caps: a column's outline back to the line, looking along the row -- where the row runs on past an end, and
	# either side of a break (the rib stands round them).
	var cap := func(c: int, outward: Vector3, seed_text: String) -> void:
		var line_index: int = c if run > 0.0 else 16 - c
		var on_line: Vector3 = points[line_index]
		var caps := RandomNumberGenerator.new()
		caps.seed = seed_text.hash()
		for row_index: int in range(last):
			var a: Vector3 = columns[c][row_index]
			var d: Vector3 = columns[c][row_index + 1]
			# Back to the line no lower than the rock's own foot there (the scree's toe may lie far under it), and no
			# higher than its rim: the shelf behind a rim climbs with the land.
			var floor_line: float = minf(owns[line_index], theirses[line_index]) - 0.25
			var a_line := Vector3(on_line.x, clampf(a.y, floor_line, rims[c]), on_line.z)
			var d_line := Vector3(on_line.x, clampf(d.y, floor_line, rims[c]), on_line.z)
			for triangle: Array in [[a, d, d_line], [a, d_line, a_line]]:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					continue
				if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
				var shade: float = caps.randf_range(0.82, 0.95) * (shades[row_index] + shades[row_index + 1]) * 0.5
				var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
				tool.set_normal(lit)
				tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), leans[c]), lights[c], tones[c]))
				for point: Vector3 in [p0, p1, p2]:
					tool.add_vertex(point)
				counted[0] += 1
	# Round 10: a cliff side that ends beside the LAND (GroundEdges.END_LAND: past the corner, on the lower side, lies
	# an empty cell) runs on into that cell and dies into the land -- CLIFF_TAIL.y columns over CLIFF_TAIL.x units past
	# the corner, each the end column moved on along the row, its points coming in to the cell's line and down (or up)
	# to the land as it is drawn there (face_land()), the last of them under it. No rib, no cap: nothing ends in the air.
	var hips: Dictionary = {}
	for end: int in range(2):
		var c: int = 0 if end == 0 else columns.size() - 1
		if not cliffed or gaps[c] < FACE_LEAST:
			continue
		if end_kinds[end] == GroundEdges.END_HIP:
			# The corner's mass (build_corner_masses()) stands between this end column and the next side's.
			hips[end] = {"column": columns[c], "rim": rims[c], "gap": gaps[c], "tone": tones[c], "light": lights[c], "lean": leans[c], "top": points[c if run > 0.0 else 16 - c]}
		if end_kinds[end] != GroundEdges.END_LAND:
			continue
		var outward: Vector3 = tangent * run * (-1.0 if end == 0 else 1.0)
		var before_column: Array = columns[c]
		for k: int in range(1, int(RoomFaces.CLIFF_TAIL.y) + 1):
			var share: float = float(k) / RoomFaces.CLIFF_TAIL.y
			var into_land: float = smoothstep(0.0, 1.0, share)
			var tail: Array[Vector3] = []
			for point: Vector3 in columns[c]:
				var across: float = (point - plane).dot(normal)
				var moved: Vector3 = point - normal * across * RoomFaces.CLIFF_TAIL.z * share + outward * RoomFaces.CLIFF_TAIL.x * share
				tail.append(Vector3(moved.x, lerpf(point.y, RoomFaces.face_land(view, moved) - 0.15 - 0.6 * share, into_land), moved.z))
			# No shelf behind a tail's rim: its three last points stand on the rim's own.
			for behind: int in range(tail.size() - 3, tail.size()):
				tail[behind] = tail[tail.size() - 4]
			if end == 0:
				emit.call(tail, before_column, looks[c], "%s:tail:%d:%d" % [key, end, k], c, c)
			else:
				emit.call(before_column, tail, looks[c], "%s:tail:%d:%d" % [key, end, k], c, c)
			# Its back: from the rim straight down into the land, so that the tail is a body seen from the upper side
			# too and its rim is no edge in the air.
			var rim_before: Vector3 = before_column[before_column.size() - 4]
			var rim_here: Vector3 = tail[tail.size() - 4]
			var down_before := Vector3(rim_before.x, minf(rim_before.y, RoomFaces.face_land(view, rim_before) - 0.3), rim_before.z)
			var down_here := Vector3(rim_here.x, minf(rim_here.y, RoomFaces.face_land(view, rim_here) - 0.3), rim_here.z)
			for triangle: Array in [[rim_before, rim_here, down_here], [rim_before, down_here, down_before]]:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					continue
				if (p2 - p0).cross(p1 - p0).dot(-looks[c]) < 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
				var back_normal: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
				tool.set_normal(RoomWaysBuilder.lit_normal(back_normal))
				tool.set_color(cliff_colour(shades[shades.size() - 1] * 0.9, relief_normal(back_normal, leans[c]), lights[c], tones[c]))
				for point: Vector3 in [p0, p1, p2]:
					tool.add_vertex(point)
				counted[0] += 1
			before_column = tail
	for end: int in range(2):
		var c: int = 0 if end == 0 else columns.size() - 1
		if runs_on[end] > 0.5 and gaps[c] >= FACE_LEAST and not (cliffed and end_kinds[end] == GroundEdges.END_LAND):
			cap.call(c, tangent * run * (-1.0 if end == 0 else 1.0), "%s:cap:%d" % [key, end])
	for c: int in broken_at:
		if gaps[c] >= FACE_LEAST:
			cap.call(c, tangent * run, "%s:break:%d" % [key, c])
		if gaps[c + 1] >= FACE_LEAST:
			cap.call(c + 1, -tangent * run, "%s:break:%d:b" % [key, c])
	# In a holder of its own, as a slab is (build_face()): never faded with the wall it stands in. Kept, empty, where
	# the two grounds meet all along the side: the side still says its face and its rise.
	var holder := FaceHolder.new()
	holder.name = "FaceLip" if bool(step.get("lip", false)) else "Face"
	holder.set_meta("face_rise", RoomFaces.face_gap(step, rise, grounds))
	holder.set_meta("face_look", look)
	holder.set_meta("face_line", points)
	# Where its ribs stand, and how high (the report's and the test's measure of what a sheet of rock ends against).
	holder.set_meta("face_ribs", ribs)
	# and which of the mesh's triangles are theirs: [the first, how many] for each.
	holder.set_meta("face_rib_triangles", rib_triangles)
	holder.set_meta("face_rib_reasons", rib_reasons)
	for end: int in range(2):
		if cliffed and end_kinds[end] == GroundEdges.END_HOLLOW:
			hollows[end] = 1
	holder.set_meta("face_hollows", hollows)
	# A cliff side (round 9): its top is `face_line`; where its toes stand on the lower floor, in the map's order.
	if cliffed:
		holder.set_meta("face_cliffed", true)
		holder.set_meta("face_toes", toes)
		holder.set_meta("face_ends", end_kinds)
		holder.hips = hips
	RoomGroundFrame.ground_side(view, surface, side).add_child(holder)
	if counted[0] == 0:
		return
	var node := MeshInstance3D.new()
	node.name = "Rock"
	SightLand.mark(node)
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = view.face_material(false, toned)
	holder.add_child(node)

## How far out from the cell's line, on the lower room's floor, a cliff side's toe stands at `line_at` of `side`
## (round 9, build_cliff()): the wandering line the map gives there (TerrainFacts.toe_reach()), which comes in to the
## cell's line towards an end of the FOOT's stretch (`foot`, GroundEdges.foot_stretch(): where the row of cliffs does
## not run on). The same from both rooms: the map's point is one, and so is the place along the side.
static func cliff_toe(view: MapRoomView, side: int, line_at: Vector3, foot: Vector2) -> float:
	var cell: Vector3i = view.cell()
	var along: float = line_at.z if side % 2 == 0 else line_at.x
	return TerrainFacts.toe_reach(Vector2(cell.x * Grid.SIZE + line_at.x, -cell.y * Grid.SIZE + line_at.z), minf(along - foot.x, foot.y - along))

## Whether a thing `radius` wide may stand at `local` of this room (x east, y south, from its middle) for its cliffs
## (round 9): not where its floor is cut back along a cliff, nor under a cliff's foot on its floor
## (GroundEdges.cliff_clear()). The scatter and the props ask.
static func cliff_clear(view: MapRoomView, local: Vector2, radius: float) -> bool:
	var facts: Array = cliff_kept(view)
	if facts.is_empty():
		return true
	var cell: Vector3i = view.cell()
	return GroundEdges.cliff_clear(facts[0], facts[1], local, Vector2(cell.x * Grid.SIZE + local.x, -cell.y * Grid.SIZE + local.y), radius, facts[2])

## The room's cliff sides and stretches as its build kept them (cliff_facts(), and the cell lay_floor() kept), for
## what asks after the room is built, when it holds no catalogue: [] for a room with no cliff side.
static func cliff_kept(view: MapRoomView) -> Array:
	var kept: Array = view.side_facts.cliff_facts
	if kept.size() != 4 or str(kept[0]) != view.id or (kept[1] == Vector4.ZERO and kept[3] == Vector4.ZERO) or not view.ground_facts.has_cell():
		return []
	return [kept[1], kept[2], kept[3]]

## What of this room's floor its cliffs take (round 9), as PropSlots.occupied() lists what stands on a floor, (x, z,
## radius) in the room's own frame: discs along each cliff side, over the band its floor is cut back by or the band
## the cliff's foot lies on. The props, the containers and the room's people keep off them.
static func cliff_taken(view: MapRoomView) -> Array[Vector3]:
	var taken: Array[Vector3] = []
	var facts: Array = cliff_kept(view)
	if facts.is_empty():
		return taken
	# Worked out once a room: everything that places a thing or a person on the floor asks.
	var kept: Array = view.side_facts.cliff_taken
	if kept.size() == 2 and str(kept[0]) == view.id:
		taken.assign(kept[1])
		return taken
	view.side_facts.cliff_taken = [view.id, taken]
	var sides: Vector4 = facts[0]
	var cell: Vector3i = view.cell()
	# A cliff's rounded corner on a corner of the cell (round 10): two discs along the diagonal, over the quarter round.
	for corner: int in range(4):
		if (facts[2] as Vector4)[corner] > 0.5:
			var at: Vector2 = GroundEdges.CORNER_POINTS[corner]
			var reach: float = TerrainFacts.CLIFF_TOE.y + GroundEdges.CLIFF_KEEP
			for share: float in [0.3, 0.75]:
				var middle: Vector2 = at - at.sign() * reach * share * 0.7
				taken.append(Vector3(middle.x, middle.y, reach * 0.5))
	for side: int in range(mini(4, view.normals.size())):
		if sides[side] == 0.0 or (facts[1][side] as Array).is_empty():
			continue
		var stretch: Vector2 = facts[1][side][0]
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		for step: int in range(-8, 9):
			var on_line: Vector3 = normal * Grid.SIZE / 2.0 + tangent * float(step)
			var along: float = on_line.z if side % 2 == 0 else on_line.x
			var inside: float = minf(along - stretch.x, stretch.y - along)
			var world := Vector2(cell.x * Grid.SIZE + on_line.x, -cell.y * Grid.SIZE + on_line.z)
			# The most the band is deep within a unit either way along the side.
			var deep: float = 0.0
			for off: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var there: Vector2 = world + Vector2(tangent.x, tangent.z) * off
				for back: float in [0.0, 1.5, 3.0, 4.5]:
					var at: Vector2 = there - Vector2(normal.x, normal.z) * back
					deep = maxf(deep, TerrainFacts.cut_reach(at, inside + absf(off)) if sides[side] > 0.0 else TerrainFacts.toe_reach(there, inside + absf(off)))
			if deep < 0.2:
				continue
			deep += GroundEdges.CLIFF_KEEP
			# In two rows where the band is deep: one disc over it would be as wide as a tree's crown, which a prop
			# hanging between trees keeps only the trunk of clear (PropSlots.CROWN).
			var rows: int = 2 if deep > 3.4 else 1
			for row: int in range(rows):
				var middle: Vector3 = on_line - normal * deep * (2.0 * row + 1.0) / (2.0 * rows)
				taken.append(Vector3(middle.x, middle.z, maxf(deep / (2.0 * rows), 0.75)))
	return taken

## How light the land's relief map makes a slope facing `normal` (x east, y up, z south): slope_light() of
## slope_light.gdshaderinc, which the land's rock is shaded by; 1 on level ground.
static func relief_light(normal: Vector3) -> float:
	var from: Vector3 = RELIEF_FROM.normalized()
	return (RELIEF_FILL + RELIEF_GAIN * maxf(normal.dot(from), 0.0)) / (RELIEF_FILL + RELIEF_GAIN * from.y)

## The normal a cliff's facet takes the land's relief light on (cliff_colour()), of the facet's own normal: its own,
## as far as CLIFF_RELIEF_LEAN off the vertical (the tangent of the tilt), and leaning no further beyond it -- an
## overhanging facet, a crest's back, is shaded as a plumb one.
const CLIFF_RELIEF_LEAN: float = 1000.0

## Round 10, the relief light by what stands beside the cliff: "a cliff takes the relief light of a slope no steeper
## than the land beside it". Along a row the land beside a cliff is the hills over and under it, slopes of 30 to 40
## degrees: the facet takes the light as a slope of CLIFF_LEAN_ROW does (the tangent of 40 degrees, the land's own
## SLOPE_SUN_LEAN: round 8's rule), and a wall turned from the north-west is as light as the hills turned that way.
## Where STEEP LAND stands beside it -- a scarp past an end of the row, or in the empty cell before the lower room,
## which the land shades on its own normal -- it takes the light on its OWN normal (round 9's rule), so the cliff and
## the scarp it runs into are one tone: by how steep that land is (cliff_steep(): none of it at CLIFF_LEAN_ROW, all of
## it from CLIFF_LEAN_STEEP, the tangent of 56 degrees), and for an end's land over CLIFF_LEAN_REACH along the row from
## that end. A face against the land is beside that land all along: by how steep the land stands across it. On its
## own normal everywhere (round 9) the walls of a row stood 14 to 19 % darker than the hills beside them (panel 06); on
## the 40 degrees everywhere (round 8) a cliff stood 35 % lighter than the scarp at its end (panel 43).
## CLIFF_LEAN_REACH is 8 since 2026-10-07 (16 before): on the land that shipped with the mountain block the walls of a
## row stood 2 % darker over the hills beside them with 16 and the mass at a scarp's end no lighter with 8
## (docs/current/map-knowledge.md, "The relief reading").
const CLIFF_LEAN_ROW: float = 0.8391

const CLIFF_LEAN_STEEP: float = 1.5

const CLIFF_LEAN_REACH: float = 8.0

static func relief_normal(own: Vector3, lean: float = CLIFF_LEAN_ROW) -> Vector3:
	return RoomWaysBuilder.lit_normal(own, lean)

## The mean shade of a cliff's facets (CLIFF_SHADE_MEAN), for tools/slope_light_probe.gd --cliff.
static func cliff_shade_mean() -> float:
	return CLIFF_SHADE_MEAN

## The lean a facet takes the relief light by (relief_normal()) for `steep` of steep land beside it, 0 to 1: from the
## row's 40 degrees to its own normal, evenly by the angle.
static func lean_of(steep: float) -> float:
	return minf(tan(deg_to_rad(lerpf(rad_to_deg(atan(CLIFF_LEAN_ROW)), 89.9, clampf(steep, 0.0, 1.0)))), CLIFF_RELIEF_LEAN)

## How much of steep land a slope of `slope` (the tangent) is: 0 up to the row's 40 degrees, 1 from CLIFF_LEAN_STEEP.
static func cliff_steep(slope: float) -> float:
	return smoothstep(CLIFF_LEAN_ROW, CLIFF_LEAN_STEEP, slope)

## How steep the land stands across a face's line at `point` (the tangent of its slope): the land's heights
## CLIFF_LEAN_ACROSS either side of the line there, as it is drawn.
const CLIFF_LEAN_ACROSS: float = 4.0

static func land_lean(view: MapRoomView, point: Vector3, normal: Vector3) -> float:
	if view._catalogue == null:
		return 0.0
	return absf(RoomFaces.face_land(view, point + normal * CLIFF_LEAN_ACROSS) - RoomFaces.face_land(view, point - normal * CLIFF_LEAN_ACROSS)) / (2.0 * CLIFF_LEAN_ACROSS)

## How steep the land of the cell `east`, `north` cells from this room's stands (the tangent of its steepest slope: at
## its middle and its four texels' middles, by the heights a texel apart), 0 where that cell is no open land
## (GroundEdges.open_cell()).
static func cell_lean(view: MapRoomView, east: int, north: int) -> float:
	if view._catalogue == null or not GroundEdges.open_cell(view._catalogue.layout, view.cell() + Vector3i(east, north, 0)):
		return 0.0
	var middle := Vector3(east * Grid.SIZE, 0.0, -north * Grid.SIZE)
	var steepest: float = 0.0
	for off: Vector3 in [Vector3.ZERO, Vector3(-4.0, 0.0, -4.0), Vector3(4.0, 0.0, -4.0), Vector3(4.0, 0.0, 4.0), Vector3(-4.0, 0.0, 4.0)]:
		var at: Vector3 = middle + off
		steepest = maxf(steepest, Vector2(RoomFaces.face_land(view, at + Vector3(4.0, 0.0, 0.0)) - RoomFaces.face_land(view, at - Vector3(4.0, 0.0, 0.0)),
			RoomFaces.face_land(view, at + Vector3(0.0, 0.0, 4.0)) - RoomFaces.face_land(view, at - Vector3(0.0, 0.0, 4.0))).length() / 8.0)
	return steepest

## How much steep land stands beside a cliff side of this room (build_cliff()): x and y past its two ends (in the map's
## order: the cells next along the line on the upper and the lower side, and the land across the line just past the
## corner), z in the empty cell before the lower room, each 0 to 1 (cliff_steep()). `cliffed`: 1 this room is the
## upper, -1 the lower. The same from both rooms: the cells are the map's.
static func cliff_steeps(view: MapRoomView, side: int, cliffed: int, plane: Vector3) -> Vector3:
	var found := Vector3.ZERO
	if view._catalogue == null:
		return found
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var across: Vector3i = Grid.OFFSETS[side]
	# The lower room's cell from this room's, and the cell before it.
	var lower: Vector3i = across if cliffed > 0 else Vector3i.ZERO
	var upper: Vector3i = Vector3i.ZERO if cliffed > 0 else across
	var before: Vector3i = across * 2 if cliffed > 0 else -across
	found.z = cliff_steep(cell_lean(view, before.x, before.y))
	for end: int in range(2):
		var along: Vector3i = Grid.OFFSETS[([1, 3] if side % 2 == 0 else [0, 2])[end]]
		var past: Vector3 = plane + tangent * run * (-1.0 if end == 0 else 1.0) * (Grid.SIZE / 2.0 + CLIFF_LEAN_ACROSS)
		var steepest: float = maxf(land_lean(view, past, normal) if GroundEdges.open_cell(view._catalogue.layout, view.cell() + lower + along) \
			or GroundEdges.open_cell(view._catalogue.layout, view.cell() + upper + along) else 0.0,
			maxf(cell_lean(view, lower.x + along.x, lower.y + along.y), cell_lean(view, upper.x + along.x, upper.y + along.y)))
		found[end] = cliff_steep(steepest)
	return found

## How light a row of cliffs is at `on_line` along it (cliff_colour()'s `light`): a broad wave (CLIFF_WAVE, at
## `phase`) and vertical streaks (CLIFF_STREAK: a noise of where the point lies along the row, seeded by the row), as
## the land's rock has. Both rooms and both faces at a joint of the row read the same.
static func row_light(on_line: float, phase: float, row_seed: String) -> float:
	var at: float = on_line / CLIFF_STREAK.x
	var whole: int = floori(at)
	var part: float = at - whole
	part = part * part * (3.0 - 2.0 * part)
	var low: float = float(("%s:%d" % [row_seed, whole]).hash() % 1000) / 999.0
	var high: float = float(("%s:%d" % [row_seed, whole + 1]).hash() % 1000) / 999.0
	return (1.0 + CLIFF_WAVE.y * sin(on_line * TAU / CLIFF_WAVE.x + phase)) * (1.0 + CLIFF_STREAK.y * (lerpf(low, high, part) * 2.0 - 1.0))

## The vertex colour of a facet of a cliff's rock: `shade` its own (the facet's chance, the foot darker), `lit` the
## normal it is lit by, `light` the row's there (row_light()), `blend` how far its column has turned from the bank's
## rock into the land's (CLIFF_TONE). Under 0 the mesh is drawn in the bank's rock (face_material()) and the colour
## is the shade alone, as before round 8. Else the mesh is drawn in the tone "cliff": the bank's rock is that tone
## turned back to "neutral", and the land's rock takes the land's relief light on the facet's lit normal -- the
## normal the renderer lights it by, which leans no further than the land's sun normal does (40 degrees) -- and the
## row's light, under CLIFF_LIGHT_MOST.
##
## Round 9, one relief light for the cliff and the land: `lit` is the normal the RELIEF light is taken on
## (relief_normal() of the facet's own), which is the facet's own normal as the land's slope_light() takes the
## land's own -- not the normal the renderer lights it by, which leans 40 degrees at the most as the land's sun
## normal does. Round 8 took the relief light on that leaning normal too, and a cliff stood 5 to 25 % lighter than
## land of 60 to 80 degrees right beside it.
static func cliff_colour(shade: float, lit: Vector3, light: float, blend: float) -> Color:
	if blend < 0.0:
		return Color(shade, shade, shade)
	var neutral: Color = NatureKit.ROCK_TONES["neutral"]
	var cliff: Color = NatureKit.ROCK_TONES["cliff"]
	var land: float = shade * light * relief_light(lit) / CLIFF_LIGHT_MOST
	return Color(lerpf(shade * neutral.r / cliff.r, land, blend), lerpf(shade * neutral.g / cliff.g, land, blend),
		lerpf(shade * neutral.b / cliff.b, land, blend))

## A rib of rock where a face breaks (build_cliff(); face_grounds()): a floor is gone near an end of the side, the
## ground jumps there by the height of the lip that meets the face, and the face has no rock from its full height to
## none (a fan a unit wide, seen edge-on a needle: round 5's panel 26). The rib is a body: round the break's point on
## the line, six ways in the world's own axes (so both rooms build the same), in level rings from 0.3 under the
## LOWEST ground drawn round it (the lake's floor on one side, the land on another, the upper floor behind: where the
## ground stands higher the rib goes down into it) up to a flat top at `top`, slender above and flared at the foot
## (CLIFF_RIB), no more than CLIFF_REACH.z towards the lower side (`toward`) and a unit over the upper ground, and
## inside the side's two ends. A closed body: no edge of it ends in the air. It covers where the face, the lip that
## meets it and the lip round the corner end within a unit of one another. Into `tool`; how many triangles.
##
## `at_end`: the rib of an END of the face that no face follows (FACE_END_RIB). It stands round the corner, past the
## side's end too; what is drawn in the cells past the end this room does not know, so it goes down as far as the
## land's own height there, no more than 6 under the face's own foot. `on_seam`: the face stands on the line its
## room's floor gives way to the land along. `least`: from what height there is a rib at all. A low one is small.
## `blend` and `light`: the tone of the column it stands by and the row's light there (cliff_colour()).
static func build_rib(view: MapRoomView, tool: SurfaceTool, side: int, step: Dictionary, rise: float, axis: Vector3, top: float, toward: Vector3, gone: Vector4,
		seed_text: String, at_end: bool = false, on_seam: bool = false, least: float = FACE_BREAK_STEP, blend: float = -1.0, light: float = 1.0,
		lean: float = CLIFF_LEAN_ROW) -> int:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	# No further across the line than a face may stand; a break's rib inside the side's ends.
	var held := func(point: Vector3) -> Vector3:
		var along: float = point.dot(tangent) if at_end else clampf(point.dot(tangent), -half + 0.05, half - 0.05)
		var across: float = clampf((point - axis).dot(toward), -1.0, CLIFF_REACH.z)
		return tangent * along + normal * axis.dot(normal) + toward * across
	# The ground drawn at a point, as far as this room knows it.
	var ground := func(point: Vector3) -> float:
		if on_seam:
			var inside := Vector3(clampf(point.x, -half + 0.01, half - 0.01), 0.0, clampf(point.z, -half + 0.01, half - 0.01))
			return minf(RoomGroundFrame.ground_here(view, inside), RoomFaces.face_land(view, point))
		return RoomFaces.face_ground_near(view, side, step, rise, point, gone)
	var ways: Array[Vector3] = []
	var feet: Array[float] = []
	var wide: Array[float] = []
	var lowest: float = top
	for k: int in range(6):
		var angle: float = TAU * k / 6.0 + 0.35
		ways.append(Vector3(cos(angle), 0.0, sin(angle)))
		wide.append(rng.randf_range(0.75, 1.25))
		lowest = minf(lowest, ground.call(held.call(axis + ways[k] * CLIFF_RIB.x)))
	var drop: float = top - lowest
	if drop < least:
		return 0
	var base: float = minf(clampf(1.5 + CLIFF_RIB.z * drop, CLIFF_RIB.x, CLIFF_RIB.y), 0.6 + 0.9 * drop)
	var crown: float = minf(rng.randf_range(0.9, 1.2), 0.3 + 0.25 * drop)
	for k: int in range(6):
		var foot_at: Vector3 = held.call(axis + ways[k] * base * wide[k])
		var foot: float = ground.call(foot_at)
		if at_end and RoomFaces.land_read(view):
			foot = maxf(minf(foot, RoomFaces.face_land(view, foot_at)), lowest - 6.0)
		feet.append(minf(foot - 0.3, top))
	var deepest: float = top
	for foot: float in feet:
		deepest = minf(deepest, foot)
	var rings: int = clampi(ceili((top - deepest) / 6.0), 1, 9)
	var levels: Array[Array] = []
	for ring: int in range(rings + 1):
		var t: float = float(ring) / rings
		var level: Array[Vector3] = []
		for k: int in range(6):
			var radius: float = crown + (base * wide[k] - crown) * pow(1.0 - t, 1.6)
			var at: Vector3 = held.call(axis + ways[k] * radius)
			level.append(Vector3(at.x, lerpf(deepest, top, t), at.z))
		levels.append(level)
	var made: int = 0
	var middle := Vector3(axis.x, top, axis.z)
	for ring: int in range(rings + 1):
		for k: int in range(6):
			var next: int = (k + 1) % 6
			var corners: Array[Array] = []
			if ring < rings:
				corners = [[levels[ring][k], levels[ring][next], levels[ring + 1][next]], [levels[ring][k], levels[ring + 1][next], levels[ring + 1][k]]]
			else:
				corners = [[levels[ring][k], levels[ring][next], middle]]
			for triangle: Array in corners:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				if (p1 - p0).cross(p2 - p0).length_squared() < 0.000001:
					continue
				# Its front outwards from the rib's axis, and up.
				var centre: Vector3 = (p0 + p1 + p2) / 3.0
				var outward: Vector3 = Vector3(centre.x - axis.x, 0.0, centre.z - axis.z).normalized() + Vector3.UP * (0.3 if ring < rings else 3.0)
				if (p2 - p0).cross(p1 - p0).dot(outward) < 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
				var shade: float = rng.randf_range(0.82, 1.0) * lerpf(CLIFF_FOOT_SHADE, 1.0, minf(1.0, (ring + 0.5) / rings))
				var lit: Vector3 = RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized())
				tool.set_normal(lit)
				tool.set_color(cliff_colour(shade, relief_normal((p2 - p0).cross(p1 - p0).normalized(), lean), light, blend))
				for point: Vector3 in [p0, p1, p2]:
					tool.add_vertex(point)
				made += 1
	return made
