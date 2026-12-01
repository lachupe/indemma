class_name RoomFaces
extends RefCounted

## The faces of a room: where it and the room across a side stand at different heights with no way along the ground
## between them, the face from the one floor to the other, its grounds, its seam with the land and its rocks. Moved out of
## MapRoomView as a group (the optimisation plan's R2); each function takes the room it builds in as `view`, which keeps
## the state; callers call it here (no forwarders).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## The face where this room and the one across a side stand at different heights with no way along
## the ground between them (MapElevation): a wall of the rock the banks are made of, from the lower
## floor to the higher along the whole side, broken a little in and out at its foot, looking at the
## lower room. Both rooms work it out from the two floors and build it where it stands, as they build
## the same wall, and the window shows one of the two; it fades with the wall. Under a platform up a
## tree it is leaves; under a room up a tree (aloft, mark_tree_steps()) there is none: the tree stands
## there (build_tree()).
##
## Built in the room's Ground (ground_side(): the holder beside the side's wall group `surface`, which shows with its
## shell), at the land's scale, and read on the ground through the piece's place there (ground_segment()), so that in a
## mild miniature it stands on the cell's line from floor to floor as in a room at full size (R.3 P2).
static func build_face(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary) -> void:
	# The land's own cut is the cliff where the surface owns the ground (R2); a room on the grid has no face as it is.
	if view.surfaced:
		return
	var keep: Transform3D = view.segment
	view.segment = RoomGroundFrame.ground_segment(view)
	lay_face(view, surface, side, plane, step)
	view.segment = keep

## build_face()'s body, `segment` the piece's place as the ground draws it.
static func lay_face(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary) -> void:
	if bool(step.get("aloft", false)):
		return
	# From this floor to the other, the land under both included (the world surface).
	var rise: float = float(step.get("ground", step["rise"]))
	# The two grounds along the side (round 5): the face follows both, at its foot and at its top.
	if bool(step.get("lip", false)) and not face_lip_likely(view, side, plane, step):
		return
	var grounds: Array = face_grounds(view, side, plane, step, rise)
	# A lip (steps_across()): only where floor and land stand apart along the floor's edge.
	if grounds.is_empty() or (bool(step.get("lip", false)) and absf(face_gap(step, rise, grounds)) < float(step.get("least", RoomCliffs.LIP_LEAST))):
		return
	var owns: PackedFloat32Array = grounds[0]
	var theirses: PackedFloat32Array = grounds[1]
	var points: PackedVector3Array = grounds[2]
	# Where a floor is gone near an end of the side, no rock is stretched across the jump (round 6; face_grounds()).
	var breaks: PackedInt32Array = grounds[5]
	# A face no way climbs and no wall stands in, higher than a bank: a cliff (build_cliff()), not this slab.
	# So is every face along the floor's wandering edge, however low: the cliff lays the shelf over the edge's windings.
	if not face_look(step, face_gap(step, rise, grounds)).is_empty() or bool(grounds[4]):
		RoomCliffs.build_cliff(view, surface, side, plane, step, rise, grounds)
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var toward: Vector3 = normal if rise < 0.0 else -normal
	var key: String = view.edge_key(side)
	var columns: Array[Array] = []
	# The face a ledge climbs: more broken, standing out in buttresses at its foot (FACE_BUTTRESS), which swell and
	# sink along it by two waves seeded by the edge.
	# Every other face of a room with a climb, and of the room across from one, is the same rock (round 3): the
	# raised room stood on its ledge's cliff on one side and on three plain slabs.
	var climbed: bool = bool(step.get("ledge", false))
	var ledge: bool = climbed or (bool(step.get("rocky", false)) and str(step.get("kind", "")) != "tree")
	var rows: int = RoomCliffs.LEDGE_FACE_ROWS if ledge else 4
	var waves := RandomNumberGenerator.new()
	waves.seed = (key + ":buttress").hash()
	var phases := Vector2(waves.randf_range(0.0, TAU), waves.randf_range(0.0, TAU))
	var lows: Array[float] = []
	var highs: Array[float] = []
	for step_along: int in range(17):
		var along: float = -8.0 + step_along
		var at: Vector3 = points[step_along]
		# This room's ground and the ground across at this point of the line (face_grounds()).
		var own: float = owns[step_along]
		var theirs: float = theirses[step_along]
		var low: float = minf(own, theirs) - 0.25
		var high: float = maxf(own, theirs)
		lows.append(low + 0.25)
		highs.append(high)
		var map_along: float = along * run
		var buttress: float = RoomCliffs.FACE_BUTTRESS * (0.5 + 0.3 * sin(map_along * 0.55 + phases.x) + 0.2 * sin(map_along * 1.3 + phases.y)) if ledge else 0.0
		var plain: float = 1.0
		var column: Array[Vector3] = []
		for row: int in range(rows + 1):
			var t: float = float(row) / rows
			# Seeded by where the point lies along the edge on the map, so both rooms break it alike;
			# the top stays on the line, where the higher room's ground ends.
			var rng := RandomNumberGenerator.new()
			rng.seed = ("%s:face:%d:%d" % [key, roundi(along * run), row]).hash()
			var out: float = rng.randf_range(-1.0, 1.0) * RoomCliffs.FACE_BREAK * (1.0 - t)
			if ledge:
				# Out towards the lower room at the foot, the more the lower on the face; the rows not level.
				# Not at its two ends, where the face of the next side or of the next room stands: broken apart there,
				# the two left a slit one saw through.
				out = (rng.randf_range(-1.0, 1.0) * RoomCliffs.LEDGE_FACE_BREAK * lerpf(0.35, 1.0, plain) * (1.0 - t) - buttress * pow(1.0 - t, 1.5)) \
					* clampf(minf(step_along, 16 - step_along) / 2.0, 0.0, 1.0)
				var point := Vector3(at.x, lerpf(low, high, clampf(t + (rng.randf_range(-0.35, 0.35) / rows if row > 0 and row < rows else 0.0), 0.0, 1.0)), at.z)
				# Slid along the face too, but for its two ends and its foot and rim, which meet what stands beside them.
				if row > 0 and row < rows and step_along > 0 and step_along < 16:
					point += tangent * rng.randf_range(-RoomCliffs.FACE_SLIDE, RoomCliffs.FACE_SLIDE)
				column.append(point - toward * out)
				continue
			column.append(Vector3(at.x, lerpf(low, high, t), at.z) + toward * out)
		if ledge:
			# The crest: the rock standing over the upper floor along the rim, and its back down to that floor, so
			# that the top edge is broken and not a ruled line.
			var crest_rng := RandomNumberGenerator.new()
			crest_rng.seed = ("%s:crest:%d" % [key, roundi(map_along)]).hash()
			var horn: float = 0.0
			var crest: float = crest_rng.randf_range(0.1, RoomCliffs.FACE_CREST)
			# At its two ends the crest runs down to the corner itself (round 4): standing back from the side there, the
			# crests of two faces meeting at a corner, each seeded by its own edge, left a slit between them at the rim.
			var ended: float = clampf(minf(step_along, 16 - step_along) / 1.0, 0.0, 1.0)
			column.append(Vector3(at.x, high + (crest if ended > 0.0 else 0.0), at.z) - toward * (RoomCliffs.FACE_CREST_BACK.x + crest_rng.randf_range(-0.12, 0.12) + 0.2 * horn) * ended)
			column.append(Vector3(at.x, high - 0.05 * ended, at.z) - toward * RoomCliffs.FACE_CREST_BACK.y * ended)
		columns.append(FaceDressing.held_back(column, plane, toward, side, step["gate_hold"]) if step.has("gate_hold") else column)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var facets := RandomNumberGenerator.new()
	facets.seed = (key + ":facets").hash()
	for c: int in range(columns.size() - 1):
		# Nothing where the two grounds meet along this unit of the side (against the land they may: the face tapers
		# to nothing there); and where the land is the higher for one stretch and the lower for the next, each
		# stretch looks towards its own lower side.
		if (highs[c] - lows[c] < RoomCliffs.FACE_LEAST and highs[c + 1] - lows[c + 1] < RoomCliffs.FACE_LEAST) or c in breaks:
			continue
		if not ledge:
			var higher: float = (theirses[c] - owns[c]) + (theirses[c + 1] - owns[c + 1])
			toward = normal if higher < 0.0 else -normal
		for row: int in range(columns[c].size() - 1):
			var a: Vector3 = columns[c][row]
			var b: Vector3 = columns[c + 1][row]
			var d: Vector3 = columns[c][row + 1]
			var e: Vector3 = columns[c + 1][row + 1]
			# Cut now one way and now the other where it is a cliff, so that the facets do not line up.
			var cuts: Array[Array] = [[a, b, e], [a, e, d]]
			if ledge and facets.randi() % 2 == 0:
				cuts = [[a, b, d], [b, e, d]]
			for triangle: Array in cuts:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				# Godot draws a face whose corners run clockwise as seen: the corners are put in that
				# order as seen from the lower room.
				# The back of a ledge face's crest (its last row) is seen from the upper room.
				var seen_from: Vector3 = toward if row < rows else Vector3.UP + (toward if row == rows else -toward)
				if (p1 - p0).cross(p2 - p0).dot(seen_from) > 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
				if ledge:
					# In facets, as the boulders of the kit are cut, each lit by a leaning normal as the land is
					# (RoomWaysBuilder.lit_normal()): a face turned from the sun is a shade darker, not near black.
					# Leaning normals light every facet nearly alike: each is a shade of its own, as a ledge's are.
					tool.set_normal(RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized()))
					var shade: float = facets.randf_range(0.8, 1.0)
					tool.set_color(Color(shade, shade, shade))
				for point: Vector3 in [p0, p1, p2]:
					tool.add_vertex(point)
	# Normals shared between neighbouring corners, so that the broken face is shaded as rock and not
	# as facets cut at random.
	if not ledge:
		tool.index()
		tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "Rock"
	SightLand.mark(node)
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = view.face_material(str(step.get("kind", "")) == "tree")
	# Never faded with the wall it stands in: the face is ground, drawn only from the lower room's side,
	# where whatever stands on the higher floor is over it anyway, and see-through it would show the
	# empty space under the raised floor. It stands in a holder of its own, which the fading passes over
	# (Chamber.update_wall_visibility fades the meshes standing in the wall itself), and shows and hides
	# with the wall's shell like the rest of it.
	var holder := Node3D.new()
	holder.name = "FaceLip" if bool(step.get("lip", false)) else "Face"
	holder.set_meta("face_rise", face_gap(step, rise, grounds))
	holder.set_meta("face_line", points)
	RoomGroundFrame.ground_side(view, surface, side).add_child(holder)
	# No rock where the two grounds meet all along the side: the holder alone says the side's face.
	if node.mesh.get_surface_count() > 0:
		holder.add_child(node)
	else:
		# Freed, not left: it was in no tree, and every such face left a mesh instance, its mesh and the face's material
		# alive until the game closed (two of the "ObjectDB instances leaked at exit" a face, 2026-10-09).
		node.free()
	if climbed:
		build_face_rocks(view, holder, side, plane, lows, highs, normal if rise < 0.0 else -normal)

## What a room's faces read of the two grounds they stand between, added to its sides' steps (steps_across() calls it
## last; round 5 of the relief reading). For a room of one whole cell on the world's land, not a miniature's (`open`):
##   - `spans_own`, and "face_spans" on the room for the lips round its corners (build_corner_lips()): where this room's
##     floor gives way to the land (GroundEdges.land_spans(), as MapTerrain.lay_floor() gives the floor's shader);
##   - a face against the land: `sampled` where the land is drawn in the cell beside (no footprint), so the face reads
##     its height along the line (face_grounds()) and not the one height `ground`;
##   - a side with nobody across and no face by the cell's height, along which the floor gives way to the land: a
##     `lip` -- where floor and land stand apart along that line (a room that does not ease its edge, on land that
##     falls across it), rock closes it (build_face(); RoomSides.build_side() builds it), from LIP_LEAST and, round
##     water, whose bank takes a small step, from a cliff's height (`least`). It is no face to anything else that
##     reads the side (`face` false, no rise): nothing is lifted, held or stretched for it;
##   - a face between two rooms: `edge`, the other room's ground eased down to the land as it is drawn
##     (MapTerrain.lay_floor() does the same; a miniature's room drawn in the frame round it is level, as
##     RoomBands.band_across() reads it) -- without it a cliff stood up to 16 over the upper room's eased ground from
##     one room and hung as far under it from the other; and `spans`, where that room's floor gives way to the land;
##   - every face: `runs_on` (face_runs_on()).
static func face_facts(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, result: Array[Dictionary], open: bool) -> void:
	var layout: MapLayout = catalogue.layout
	view.side_facts.face_spans = []
	var readable: bool = layout.frame_of(view.id) == MapLayout.WORLD and layout.has_land() and not open and RoomFacts.land_cell(layout, view.id)
	var own_spans: Array = []
	if readable:
		own_spans = GroundEdges.land_spans(catalogue, view.id, GroundEdges.ground_type(catalogue, view.id), GroundEdges.lies_open(catalogue, overlay, view.id), overlay).duplicate()
		# What cuts the floor, as GroundEdges.floor_spans() lists it: the land's stretches, then the cliff's.
		for _side: int in range(4):
			own_spans.append([])
		view.side_facts.face_spans = own_spans
	var watery: bool = MapElevation.water_level(layout, view.id)
	for side: int in range(mini(4, result.size())):
		var step: Dictionary = result[side]
		var other: String = str(step.get("room", ""))
		if other.is_empty():
			# Nobody across, or no step at all: is it the land of an empty cell?
			var beside: Vector3i = view.cell() + Grid.OFFSETS[side]
			var land_there: bool = readable and MapElevation.across(catalogue, view.id, side).is_empty() and is_nan(layout.footprint_level(beside))
			if step.is_empty():
				# Only where the floor merges with the land along the side (TerrainFacts.land_side()): a FACED side has its face.
				if land_there and face_side_cut(own_spans, side) and TerrainFacts.land_side(catalogue, view.id, side) != TerrainFacts.FACED:
					result[side] = {"room": "", "rise": 0.0, "ground": 0.0, "joined": false, "face": false, "climb": false, "kind": "",
						"relief": PackedFloat32Array(), "lip": true, "least": RoomCliffs.CLIFF_LOOK_LEAST if watery else RoomCliffs.LIP_LEAST,
						"sampled": true, "spans_own": own_spans, "runs_on": face_runs_on(catalogue, view.id, side, "", 0.0)}
			elif bool(step.get("face", false)):
				step["sampled"] = land_there
				step["spans_own"] = own_spans
				step["runs_on"] = face_runs_on(catalogue, view.id, side, "", float(step.get("ground", 0.0)))
			# Round 10: an end of a face or a lip against the land where the room next along the line stands at a CLIFF
			# on the same line, the higher ground on the same side: that cliff's rock runs on into this cell (its
			# tail, or its foot up to this face: GroundEdges.END_LAND, END_MEETS), and no rib stands between the two.
			if land_there and readable and not result[side].is_empty():
				result[side]["meets"] = face_meets(view, catalogue, overlay, side, float(result[side].get("ground", 0.0)), bool(result[side].get("lip", false)))
			continue
		if not (bool(step.get("face", false)) or bool(step.get("plinth", false))):
			continue
		step["edge"] = PackedFloat32Array() if open or layout.realised(other) or MapPresentation.is_indoor(catalogue, overlay, other) \
			else TerrainFacts.land_edge(catalogue, other)
		step["runs_on"] = face_runs_on(catalogue, view.id, side, other, float(step.get("ground", step["rise"])))
		step["spans_own"] = own_spans
		if readable and RoomFacts.land_cell(layout, other) and layout.frame_of(other) == MapLayout.WORLD:
			step["spans"] = GroundEdges.floor_spans(catalogue, overlay, other, GroundEdges.lies_open(catalogue, overlay, other))
			# No step is "cliffed" (round 9's cliff between two rooms of one cell, with its "foot" and "ends"): it needed
			# MapElevation.across() on the grid, which answers {} since 2298274c1; CliffSide is the cliff answer.

## This room's cliff sides, the stretches they stand along and the corners of a rounded cliff mass -- [Vector4, Array,
## Vector4] -- for the floor's shader (MapTerrain.lay_floor()) and the faces: none, for every room. Round 9 and 10's cliff
## between two rooms of one cell (GroundEdges.cliff_side() and its stretches, ends and corners) read MapElevation.across(),
## which answers {} for a room of the world's storey 0 (the grid, 2298274c1, 2026-10-17) while it asked for that very
## storey: it answered 0 for all 62820 sides of the map. These zeros are what the callers always got. A side that is a
## cliff is CliffSide's to say, one answer for both rooms of an edge (ARCH.15).
static func cliff_facts(_view: MapRoomView, _catalogue: MapCatalogue) -> Array:
	return [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]

## Whether a face or a lip against the land on `side` meets a cliff at each of its two ends (x, y as face_runs_on()
## orders them): none, since no side is a cliff of the kind round 10 ends there (see cliff_facts()).
static func face_meets(_view: MapRoomView, _catalogue: MapCatalogue, _overlay: MapOverlay, _side: int, _ground: float, _lip: bool) -> Vector2:
	return Vector2.ZERO

## Whether the row of faces a face stands in runs on past each of its two ends (x: the end towards the west or the
## north, y: towards the east or the south, as the cliff's columns run): the room next along the line has a face on the
## same side, looking the same way, against a room too (`other` not "") or against the land too. There the cliff does
## not close to the line (build_cliff()): its rock runs on into the next face's. Both rooms of a pair say the same,
## since each asks the room beside it and the two beside them face each other.
static func face_runs_on(catalogue: MapCatalogue, id: String, side: int, other: String, ground: float) -> Vector2:
	var layout: MapLayout = catalogue.layout
	var found := Vector2.ZERO
	if layout.frame_of(id) != MapLayout.WORLD or not RoomFacts.land_cell(layout, id):
		return found
	# The sides across the two ends of `side`, in the order of the cliff's columns: a west or east side runs from
	# the north (1) to the south (3), a north or south side from the west (0) to the east (2).
	var ends := Vector2i(1, 3) if side % 2 == 0 else Vector2i(0, 2)
	for end: int in range(2):
		var beside: Array = layout.beside(id, ends[end])
		if beside.size() != 1 or not RoomFacts.land_cell(layout, str(beside[0])):
			continue
		var next: Dictionary = MapElevation.across(catalogue, str(beside[0]), side)
		var runs: bool = false
		if other.is_empty():
			# Against the land: the next room faces the land across the same line too.
			runs = next.is_empty() and layout.rooms_at(MapLayout.WORLD, layout.cell_of(str(beside[0])) + Grid.OFFSETS[side]).is_empty()
		elif not next.is_empty():
			var beyond: float = float(next.get("ground", next["rise"]))
			runs = bool(next["face"]) and not bool(next["ledge"]) and not bool(next["climb"]) and not bool(next["plinth"]) \
				and signf(beyond) == signf(ground) and absf(beyond) > RoomCliffs.CLIFF_LOOK_LEAST
		if runs:
			found[end] = 1.0
	return found

## The two grounds a face stands between (build_face(), build_cliff()), at 17 points along `side` from -8 to 8 as the
## side's own tangent runs: [this room's ground, the ground's across, the points themselves, how far the floor's edge
## winds near each (a seam's), whether it stands on a seam, the breaks, how far from each end each floor is gone],
## heights over this room's floor. Round 5 of the relief reading: a face follows the ground along its edge at BOTH its
## foot and its top. It took one height for the land across (halfway to the middle of the empty cell) and the other
## room's ground without its eased edge, and where the ground fell along the side it stood free over it as a blade, 21
## over at one end of "Trail through the Mountains" (8462), and left the real gap open at the other.
##
## Both grounds are read as they are DRAWN: a room's floor gives way to the land along a wandering line inside its own
## cell on the sides the land lies across (`step.spans_own`, `step.spans`: GroundEdges.land_spans()), and past that
## line the land is what is there.
##
## A face on the line between two cells (round 6). A floor is gone only near an END of such a side -- where the land
## lies across the next side, or meets the corner on the diagonal --, from the corner to face_break(): the seventh
## value says how far, for this room's floor (x, y: the side's two ends) and the room's across (z, w). The ground jumps
## there, by the height of the lip that stands along the floor's edge, and a face stretched across the jump was a fan a
## unit wide (the needle of round 5's panel 26). So the two points next to a break stand ON it, a tenth apart, one
## reading each side of it, and the sixth value names the first of each such pair where the grounds' gap changes by
## more than FACE_BREAK_STEP: no rock is built between the two (build_cliff() stands a rib of rock there). The other
## points are a unit apart.
##
## A face against the land on a side the room's floor gives way to the land along (a seam): there the land is drawn on
## both sides of the cell's line, and the place where floor and land do not meet is the wandering line itself
## (face_seam()), so the face stands along that; the fourth value is how far the line winds near each point (it is
## drawn pixel by pixel and winds between two points of the face: the face stands on the side of that band its lower
## ground is, and build_cliff() lays a shelf of rock from its rim over the band, under the edge of the higher ground).
## Round 6: the line is smoothed along the side (it stepped in and out a unit at a time beside a wavy edge), by 0.6
## into the floor at the most where the floor is the higher ground, and only into the room where the land is; and it
## ENDS where what stands at the side's end does (face_seam_end()). [] where such a face has no line to stand on (a
## `lip` whose side keeps its straight edge).
static func face_grounds(view: MapRoomView, side: int, plane: Vector3, step: Dictionary, rise: float) -> Array:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var own := PackedFloat32Array()
	var theirs := PackedFloat32Array()
	var points := PackedVector3Array()
	var spreads := PackedFloat32Array()
	var breaks := PackedInt32Array()
	var spans: Array = step.get("spans_own", [])
	var seam: bool = bool(step.get("sampled", false)) and view._catalogue != null and face_side_cut(spans, side)
	if bool(step.get("lip", false)) and not seam:
		return []
	if seam:
		var ends: Array = [face_seam_end(view, side, -1.0, spans), face_seam_end(view, side, 1.0, spans)]
		# How far in from the side's line each point stands, where the band's other bound lies, and which may move.
		var depths := PackedFloat32Array()
		var bounds := PackedFloat32Array()
		var alongs := PackedFloat32Array()
		var loose: Array[bool] = []
		var land_over: Array[bool] = []
		var marches: Dictionary = {}
		for step_along: int in range(17):
			var found: Array = face_seam(view, side, -8.0 + step_along, spans, ends, false, marches)
			var at: Vector3 = found[0]
			var depth: float = Grid.SIZE / 2.0 - at.dot(normal)
			var bound: float = depth + float(found[1])
			# Where the LAND is the higher there, the face stands on the innermost of the line instead: the land
			# is drawn in to the line itself, and in front of a face on the outermost it hung over the floor as a
			# lobe one looked up through from the room (the land is drawn from above only).
			var over: bool = face_land(view, at) > RoomGroundFrame.ground_here(view, at) + RoomCliffs.FACE_LEAST
			if over:
				bound = depth
				depth += float(found[1])
			depths.append(depth)
			bounds.append(bound)
			alongs.append(at.dot(tangent))
			loose.append(not bool(found[2]))
			land_over.append(over)
		# Smoothed along the side, twice: each point towards the mean of its neighbours.
		for pass_index: int in range(2):
			var before: PackedFloat32Array = depths.duplicate()
			for i: int in range(1, 16):
				if not loose[i]:
					continue
				var mean: float = (before[i - 1] + 2.0 * before[i] + before[i + 1]) * 0.25
				depths[i] = maxf(before[i], mean) if land_over[i] else clampf(mean, before[i] - 1.5, before[i] + 0.3)
		for i: int in range(17):
			var at: Vector3 = tangent * alongs[i] + normal * (Grid.SIZE / 2.0 - depths[i])
			points.append(at)
			spreads.append(absf(bounds[i] - depths[i]))
			# On the seam the floor is this room's ground by the seam's own making.
			own.append(RoomGroundFrame.ground_here(view, at))
			theirs.append(face_land(view, at))
		return [own, theirs, points, spreads, true, breaks, Vector4.ZERO]
	# On the cell's line. How far from each end each floor is gone, and the breaks there.
	var gone := Vector4.ZERO
	var other: String = str(step.get("room", ""))
	var places: Array[float] = []
	for i: int in range(17):
		places.append(-8.0 + i)
	var cuts: Array[float] = []
	if view._catalogue != null:
		for end: int in range(2):
			var corner: Vector3 = plane + tangent * (-8.0 if end == 0 else 8.0)
			var way: Vector3 = tangent * (1.0 if end == 0 else -1.0)
			gone[end] = face_break(view, spans, Vector2(corner.x, corner.z), corner, way, -normal)
			if not other.is_empty():
				var there: Vector3 = corner - normal * Grid.SIZE
				gone[2 + end] = face_break(view, step.get("spans", []), Vector2(there.x, there.z), corner, way, normal)
			var found: Array[float] = []
			# Two that lie within 0.3 of each other are one break.
			if absf(gone[end] - gone[2 + end]) <= 0.3 and gone[end] > 0.0 and gone[2 + end] > 0.0:
				gone[2 + end] = gone[end]
			# A floor gone for less than a twentieth of a unit stands at the corner.
			for which: int in [end, 2 + end]:
				if gone[which] < 0.05:
					gone[which] = 0.0
			for distance: float in [gone[end], gone[2 + end]]:
				if distance > 0.0 and distance < 15.5 and (found.is_empty() or absf(found[0] - distance) > 0.3):
					found.append(distance)
			for distance: float in found:
				cuts.append(-8.0 + distance if end == 0 else 8.0 - distance)
	for cut: float in cuts:
		# The two whole units nearest the break give way to the pair that stands on it.
		for twice: int in range(2):
			var nearest: int = -1
			for i: int in range(places.size()):
				# A whole unit, never one of the side's two ends.
				if is_equal_approx(places[i], roundf(places[i])) and absf(places[i]) < 7.5 \
						and (nearest < 0 or absf(places[i] - cut) < absf(places[nearest] - cut)):
					nearest = i
			if nearest >= 0:
				places.remove_at(nearest)
		places.append(clampf(cut - 0.05, -7.95, 7.9))
		places.append(clampf(cut + 0.05, -7.9, 7.95))
	places.sort()
	# A cliff side (round 9): the face stands on the line the upper room's floor is cut back along.
	var cliffed: int = int(step.get("cliffed", 0)) if view._catalogue != null else 0
	if cliffed != 0:
		return cliff_grounds(view, side, plane, step, rise, cliffed, places, gone)
	for i: int in range(places.size()):
		var along: float = places[i]
		var at: Vector3 = plane + tangent * along
		points.append(at)
		own.append(face_ground_near(view, side, step, rise, at - normal * 0.001, gone))
		theirs.append(face_ground_near(view, side, step, rise, at + normal * 0.001, gone))
	for i: int in range(places.size() - 1):
		if places[i + 1] - places[i] > 0.2:
			continue
		var low_here: float = minf(own[i], theirs[i])
		var low_next: float = minf(own[i + 1], theirs[i + 1])
		var high_here: float = maxf(own[i], theirs[i])
		var high_next: float = maxf(own[i + 1], theirs[i + 1])
		if absf(low_here - low_next) > RoomCliffs.FACE_BREAK_STEP or absf(high_here - high_next) > RoomCliffs.FACE_BREAK_STEP:
			breaks.append(i)
	return [own, theirs, points, spreads, false, breaks, gone]

## face_grounds() for a cliff side (round 9; GroundEdges.cliff_side(), `cliffed` 1: this room is the upper of the two,
## -1: the room across is): the face's 17 points stand on the line the UPPER room's floor is cut back along
## (terrain.gdshader's cut; face_seam() marched into that room's cell from the side, the outermost of the line within a
## unit and a half, smoothed along the side as a seam against the land is), and each column runs from there down to a
## foot on the LOWER room's floor (build_cliff()). So the cliff's top is no ruled line, and it leans. Everything is read
## off the map's position, so the two rooms' copies stand on the same points.
##   - `places` and `gone` are face_grounds()'s for a face on the cell's line: where a floor has given way to the LAND
##     near an end of the side. There the upper ground is the land's, drawn up to the cell's line, and the column stays
##     ON the line, reading the land (and breaks from the next, as it did); the lower ground is read on the line.
##   - At an end where the upper room's floor is cut along the next side too (a cliff there as well), the line ends on
##     the corner's diagonal (face_seam_end()) and the columns within it stand on that one point: with their feet
##     spread along the lower room's side, the two cliffs meet in a hip of rock.
## An eighth value: where each column's FOOT lies along the side (the places), since its top may not stand over it.
static func cliff_grounds(view: MapRoomView, side: int, plane: Vector3, step: Dictionary, rise: float, cliffed: int, places: Array[float], gone: Vector4) -> Array:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE / 2.0
	var across: bool = cliffed < 0
	# Into the upper room; and whose floor is cut: its stretches, and how far it is gone to the land at each end.
	var into: Vector3 = normal if across else -normal
	var cut: Array = step.get("spans", []) if across else step.get("spans_own", [])
	var gone_low: float = gone.z if across else gone.x
	var gone_high: float = gone.w if across else gone.y
	# Round 10: where the upper floor has given way to the LAND near an end of the side (the land lies across its next
	# side), the top still stands on the floor's edge -- on the corner's diagonal, where that edge and the next side's
	# meet (face_seam_end()) -- and no longer comes out to the cell's line with a break and a rib. The land is drawn
	# out to the cell's line in that corner, lower than the floor: each column there passes OVER the land's edge on
	# the line (its `knee`, the ninth value: how high the land stands on the line at its place, NAN where the floor is
	# not gone), so the rock lies on that corner of land and nothing of it hangs over the rock.
	var ends: Array = [face_seam_end(view, side, -1.0, cut, across, true), face_seam_end(view, side, 1.0, cut, across, true)]
	var depths := PackedFloat32Array()
	var bounds := PackedFloat32Array()
	var alongs := PackedFloat32Array()
	var loose: Array[bool] = []
	var marches: Dictionary = {}
	for along: float in places:
		var found: Array = face_seam(view, side, along, cut, ends, across, marches, CLIFF_TOP_WINDOW)
		var at: Vector3 = found[0]
		# The marched distance itself where there is one: the same number from both rooms, to the bit (a point's own
		# coordinates are not: the two work in frames a cell apart).
		var depth: float = float(found[3]) if found.size() > 3 else snappedf((at - plane).dot(into), 0.01)
		depths.append(depth)
		bounds.append(depth + float(found[1]))
		alongs.append(along if found.size() > 3 else snappedf(at.dot(tangent), 0.01))
		loose.append(not bool(found[2]))
	# Smoothed once, and little (round 10; twice and by up to a unit and a half before, which with the wider look made
	# a level stretch of every hollow: the top's longest straight run had a median of 6 to 7 units).
	var before: PackedFloat32Array = depths.duplicate()
	for i: int in range(1, places.size() - 1):
		if loose[i]:
			# (The two neighbours first: the two rooms take them in opposite order.)
			depths[i] = clampf(((before[i - 1] + before[i + 1]) + 2.0 * before[i]) * 0.25, before[i] - 0.5, before[i] + 0.15)
	var own := PackedFloat32Array()
	var theirs := PackedFloat32Array()
	var points := PackedVector3Array()
	var spreads := PackedFloat32Array()
	var breaks := PackedInt32Array()
	var knees := PackedFloat32Array()
	for i: int in range(places.size()):
		# To the hundredth: the two rooms work the same point out in frames a cell apart, and it must be one point.
		var at: Vector3 = plane + tangent * alongs[i] + into * snappedf(maxf(depths[i], 0.0) + 0.0031, 0.01)
		points.append(at)
		spreads.append(absf(bounds[i] - depths[i]))
		# The upper ground at the top: the floor's there, or the land's where it stands higher (at the floor's corner
		# towards the land the two meet, or the floor stands over the land on a face of its own).
		var upper: float = maxf(face_ground_near(view, side, step, rise, at + into * 0.001, gone), face_ground_near(view, side, step, rise, at + into * 0.001, Vector4.ZERO))
		var lower: float = face_ground_near(view, side, step, rise, plane + tangent * places[i] - into * 0.001, gone)
		own.append(lower if across else upper)
		theirs.append(upper if across else lower)
		var on_line: Vector3 = plane + tangent * places[i]
		knees.append(face_land(view, on_line + into * 0.05) + LAND_LIP.y if (gone_low > 0.0 and places[i] + half < gone_low + CLIFF_KNEE)
			or (gone_high > 0.0 and half - places[i] < gone_high + CLIFF_KNEE) else NAN)
	# A break only where the LOWER ground jumps (the lower floor gone to the land near an end): the top is one line.
	for i: int in range(places.size() - 1):
		if places[i + 1] - places[i] > 0.2:
			continue
		if absf(minf(own[i], theirs[i]) - minf(own[i + 1], theirs[i + 1])) > RoomCliffs.FACE_BREAK_STEP:
			breaks.append(i)
	return [own, theirs, points, spreads, true, breaks, gone, PackedFloat32Array(places), knees]

## How far along `way` from a corner of a side (`local` of the room whose floor it is, `point` of the side being built)
## that room's floor is gone behind the side's line (face_gone(), `inward` the way into that room): 0 where it stands
## at the corner itself. A room's floor gives way to the land round the ends of a side its neighbour's face stands on
## -- the land lies across the next side, or meets the corner on the diagonal --, and there the face BREAKS
## (face_grounds()). The lip along that next side ends at the same place (face_seam_end()), and so does the lip
## round the corner (build_corner_lips()): one number for the three, whichever room asks.
static func face_break(view: MapRoomView, spans: Array, local: Vector2, point: Vector3, way: Vector3, inward: Vector3) -> float:
	if spans.size() < 4 or view._catalogue == null or not face_gone(view, spans, local, point, inward):
		return 0.0
	var along := Vector2(way.x, way.z)
	var gone: float = 0.0
	var kept: float = -1.0
	for k: int in range(1, 33):
		var distance: float = k * 0.5
		if face_gone(view, spans, local + along * distance, point + way * distance, inward):
			gone = distance
		else:
			kept = distance
			break
	if kept < 0.0:
		return gone
	for k: int in range(4):
		var middle: float = (gone + kept) * 0.5
		if face_gone(view, spans, local + along * middle, point + way * middle, inward):
			gone = middle
		else:
			kept = middle
	return (gone + kept) * 0.5

## The ground drawn at `point` beside a side a face on the cell's line stands on (face_grounds(), build_cliff(),
## build_rib()), over this room's floor: this room's on its own side of the line and the ground across on the other
## (ground_beyond()), each the LAND's where its floor is gone near that end of the side (`gone`: face_grounds()). A
## point past an end of the side is read at the end.
static func face_ground_near(view: MapRoomView, side: int, step: Dictionary, rise: float, point: Vector3, gone: Vector4) -> float:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along: float = clampf(point.dot(tangent), -Grid.SIZE / 2.0, Grid.SIZE / 2.0)
	var at: Vector3 = point - tangent * (point.dot(tangent) - along)
	var from_low: float = along + Grid.SIZE / 2.0
	var from_high: float = Grid.SIZE / 2.0 - along
	if at.dot(normal) <= Grid.SIZE / 2.0:
		if view._catalogue != null and (from_low < gone.x or from_high < gone.y):
			return face_land(view, at)
		return RoomGroundFrame.ground_here(view, at)
	if str(step.get("room", "")).is_empty():
		return face_land(view, at) if bool(step.get("sampled", false)) and view._catalogue != null else rise
	if view._catalogue != null and (from_low < gone.z or from_high < gone.w):
		return face_land(view, at)
	var there: Vector3 = at - normal * Grid.SIZE
	# As that room's floor is DRAWN (GroundHeight.room_drawn_at(): the triangles of its mesh), which this room's own ground
	# is read as since main's bff460aa (ground_here()): the two rooms' copies of a face must read one ground.
	return rise + GroundHeight.room_drawn_at(step.get("relief", PackedFloat32Array()), step.get("edge", PackedFloat32Array()),
		Vector2(there.x, there.z))

## Whether a lip may stand on `side` (steps_across()): a cheap look before the floor's edge is traced (face_seam()),
## at the room's ground and the land's on the cell's line and two units in from it. A room whose edge eases to the land
## is within a few hundredths of it there and builds nothing.
static func face_lip_likely(view: MapRoomView, side: int, plane: Vector3, step: Dictionary) -> bool:
	if view._catalogue == null:
		return false
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var least: float = float(step.get("least", RoomCliffs.LIP_LEAST)) * 0.6
	for along: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		for inside: float in [0.0, 2.0]:
			var at: Vector3 = plane + tangent * along - normal * inside
			if absf(RoomGroundFrame.ground_here(view, at) - face_land(view, at)) > least:
				return true
	return false

## Whether the land lies across the whole of `side` (GroundEdges.land_spans(): one stretch from end to end), so that
## the floor gives way to the land along the whole side.
static func face_side_cut(spans: Array, side: int) -> bool:
	if spans.size() < 4:
		return false
	for stretch: Vector2 in spans[side]:
		if stretch.x <= -Grid.SIZE / 2.0 and stretch.y >= Grid.SIZE / 2.0:
			return true
	return false

## How far `local` (x east, y south, from a room's middle) is from the land across the room's sides (`spans`,
## GroundEdges.land_spans()), as terrain.gdshader's to_land reads it: from the side, and round the end of a stretch of
## it; INF with no land across any side.
static func face_to_land(spans: Array, local: Vector2) -> float:
	var nearest: float = INF
	if spans.size() < 4:
		return nearest
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	for side: int in range(4):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			nearest = minf(nearest, Vector2(from_side[side], past).length())
	return nearest

## Whether the floor of a room with `spans` has given way to the land at `local` of that room, which is `point` of the
## side being built in THIS room (the wandering line is read off the map's point: TerrainFacts.edge_reach()).
static func face_cut(view: MapRoomView, spans: Array, local: Vector2, point: Vector3) -> bool:
	if spans.size() < 4 or view._catalogue == null:
		return false
	var to_land: float = face_to_land(spans, local)
	if to_land >= TerrainFacts.EDGE_WANDER:
		return false
	var cell: Vector3i = view.cell()
	return to_land < TerrainFacts.edge_reach(Vector2(cell.x * Grid.SIZE + point.x, -cell.y * Grid.SIZE + point.z))

## The land's height at `point` of the side being built, over this room's floor, as the land's shader draws it
## (TerrainFacts.land_between(), LAND_UNDER under the heights). This is the seam the room's side of the code reads
## the land through: it knew one height for a whole cell before (MapLayout.land_at()). Round 10: as the land is DRAWN
## (TerrainFacts.land_drawn(): the triangles of its lattice of 4 units), not the bilinear patch between the texels'
## middles, which lies up to 2 or 3 units off it on a scarp.
static func face_land(view: MapRoomView, point: Vector3) -> float:
	var layout: MapLayout = view._catalogue.layout
	# Only the world has land (land_read()): a frame's cells are its own, and the world's heights read at them are some
	# other place's. A caller that may stand in a frame asks land_read() first; one that does not gets this floor.
	if layout.frame_of(view.id) != MapLayout.WORLD:
		return 0.0
	var cell: Vector3i = view.cell()
	return TerrainFacts.land_drawn(layout, Vector2(cell.x + point.x / Grid.SIZE, cell.y - point.z / Grid.SIZE)) \
		- TerrainFacts.LAND_UNDER - layout.ground.room_floor(view.id)

## Whether the land can be read round this room at all (face_land()): a room of the world, on a map with a baked land.
## In a frame (an instance, a miniature's own cells) nothing lies across a side nobody stands across but the frame's
## own level, which the step gives (steps_across(): `ground`); what is drawn there is the instance's rock
## (InstanceSurround). The chasm of Unqalome, 2026-10-08: build_cliff() laid its shelf "over the land" behind the rim of
## every sunk room's face against nobody, by the WORLD's heights at the frame's cell numbers: slabs of rock a hundred
## units tall over the floor rooms and the trail (the "end ribs" and "slab" of the pictures).
static func land_read(view: MapRoomView) -> bool:
	return view._catalogue != null and view._catalogue.layout.frame_of(view.id) == MapLayout.WORLD and view._catalogue.layout.has_land()

## Whether a room's floor is gone behind `point` of the side being built, which is `local` of that room (`spans` its
## land_spans()), `inward` the way into it: given way to the land (face_cut()) at two of the three FACE_BEHIND depths.
## It is read behind the line, not on it: the floor's edge is drawn pixel by pixel, and on the very line a narrow
## tongue of floor may be left with the land all round behind it, on which a cliff's rim stood 11 over the land.
static func face_gone(view: MapRoomView, spans: Array, local: Vector2, point: Vector3, inward: Vector3) -> bool:
	if spans.size() < 4 or face_to_land(spans, local) >= TerrainFacts.EDGE_WANDER + RoomCliffs.FACE_BEHIND.z:
		return false
	var gone: int = 0
	for k: int in range(3):
		var depth: float = RoomCliffs.FACE_BEHIND[k]
		if face_cut(view, spans, local + Vector2(inward.x, inward.z) * depth, point + inward * depth):
			gone += 1
	return gone >= 2

## The point of the line a room's floor gives way to the land along (terrain.gdshader: where the land across its sides,
## `spans`, is as far off as TerrainFacts.edge_reach() at the point), in from `side` at `along` its tangent from the
## side's middle: [the point, how far further in the line lies near it, whether the point is one of the side's ends].
## The point is the OUTERMOST of the line within a unit and a half either way along the side, so that the face stands
## at the floor's edge or just outside it, never inside it; the second is how far in the innermost lies from there.
## `ends` (face_seam_end(), for the side's two ends) says where the line ends: the last point stands there, and so
## does every point within `within` of that end (where the land lies across the next side too, the two lines meet on
## the corner's diagonal and what is past that point is the next side's).
## `remembered`, where given (a Dictionary the caller keeps for one side), remembers each march along the side by where it started (to the hundredth): the points of a
## face stand half a unit and a unit apart and look a unit and a half either way, so three of four marches are one
## a neighbour made (a cliff room's build took 95 ms more than another's before).
static func face_seam(view: MapRoomView, side: int, along: float, spans: Array, ends: Array = [{}, {}], across: bool = false, remembered: Variant = null, window: float = 1.5) -> Array:
	var marched: Dictionary = remembered if remembered is Dictionary else {}
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var plane: Vector3 = normal * Grid.SIZE / 2.0
	var half: float = Grid.SIZE / 2.0
	# `across` (round 9, a cliff side): the floor is the room's ACROSS the side, cut back from this same line into
	# its own cell; `spans` are that room's, read at the point as that room has it (`shift`).
	var into: Vector3 = normal if across else -normal
	var shift: Vector3 = -normal * Grid.SIZE if across else Vector3.ZERO
	var limits := Vector2(-half, half)
	for end: int in range(2):
		var ended: Dictionary = ends[end]
		if ended.is_empty():
			continue
		var within: float = float(ended["within"])
		if (along <= -half + within + 0.001) if end == 0 else (along >= half - within - 0.001):
			return [ended["point"], 0.0, true]
		limits[end] = (-half + within) if end == 0 else (half - within)
	var least: float = INF
	var most: float = 0.0
	for off: float in [0.0, -1.5, -1.0, -0.5, 0.5, 1.0, 1.5]:
		# `window` (round 10): how far either way along the side the outermost is looked for; a cliff side's top looks
		# half a unit (a unit and a half levelled every hollow of its line into a straight run of three).
		if absf(off) > window + 0.001:
			continue
		var from_along: float = clampf(along + off, limits.x, limits.y)
		var key: int = roundi(from_along * 100.0)
		if not marched.has(key):
			marched[key] = face_march(view, spans, plane + tangent * from_along, into, shift)
		var d: float = marched[key]
		if d < 0.0:
			if off == 0.0:
				least = -1.0
				break
			continue
		least = minf(least, d)
		most = maxf(most, d)
	if least >= 0.0 and least < INF:
		return [plane + tangent * along + into * least, most - least, false, least]
	# Where the land's line of the next side has taken the floor: the corner's diagonal.
	var towards_end: Vector3 = tangent * signf(along)
	var corner: Vector3 = plane + towards_end * half
	var way: Vector3 = into - towards_end
	return [corner + way * maxf(face_march(view, spans, corner, way, shift), 0.0), 0.0, true]

## How far in along `way` from `from` the floor of this room begins (`spans`: the land across its sides): where the
## land is as far off as its line reaches there (TerrainFacts.edge_reach()); -1 where it does not within that reach.
## Round 9: the floor's edge is GroundEdges.floor_gap()'s, the land's line and a cliff's cut alike (the same answer as
## before for a floor only the land cuts); `shift` takes a point of this room's to the room whose floor it is (a cliff
## side marched from the lower room: face_seam()'s `across`), while the map's point stays this room's.
static func face_march(view: MapRoomView, spans: Array, from: Vector3, way: Vector3, shift: Vector3 = Vector3.ZERO) -> float:
	var cell: Vector3i = view.cell()
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var before: float = 0.0
	for k: int in range(FACE_MARCH):
		var d: float = k * 0.3
		var p: Vector3 = from + way * d
		if GroundEdges.floor_gap(spans, Vector2(p.x + shift.x, p.z + shift.z), origin + Vector2(p.x, p.z)) >= -0.001:
			# Round 10: the crossing between the last two steps is halved three times (to 0.04; the middle of the two
			# stood up to 0.15 off the edge, a tread of its own in a line that is to have no straight run).
			var after: float = d
			for halving: int in range(3 if k > 0 else 0):
				var middle: float = (before + after) * 0.5
				var q: Vector3 = from + way * middle
				if GroundEdges.floor_gap(spans, Vector2(q.x + shift.x, q.z + shift.z), origin + Vector2(q.x, q.z)) >= -0.001:
					after = middle
				else:
					before = middle
			return (before + after) * 0.5
		before = d
	return -1.0

## How many steps of 0.3 face_march() looks in for the floor's edge: past the most the land's line and a cliff's cut
## reach (TerrainFacts.EDGE_WANDER, CLIFF_WANDER).
const FACE_MARCH: int = 18

## Round 10. Where the LAND is a face's upper ground (build_cliff()): how far past the band the land's edge winds in
## the rock's shelf goes on over the land, how high the lip at the rim stands, and how far over the land the shelf lies.
const LAND_LIP: Vector3 = Vector3(0.7, 0.25, 0.1)

## The tail of a cliff that ends beside the land (build_cliff(), GroundEdges.END_LAND): how far past the corner it runs,
## in how many columns, and how much of the way to the cell's line its points have come in at its end.
const CLIFF_TAIL: Vector3 = Vector3(6.0, 4.0, 0.45)

## How far a cliff side runs from its top out to its toe at the most, for each unit of its height, and how far out
## from the cell's line its toe stands at the least (build_cliff()).
const CLIFF_STEEP: Vector2 = Vector2(0.6, 0.8)

## How far either way along a cliff side its top looks for the outermost of the cut floor's edge (cliff_grounds()).
const CLIFF_TOP_WINDOW: float = 0.5

## How far past where the upper floor is gone to the land near an end of a cliff side its columns still pass over the
## land's edge on the cell's line (cliff_grounds()'s knee): the land's edge there is drawn pixel by pixel.
const CLIFF_KNEE: float = 1.0

## Where the line a room's floor gives way to the land along on `side` (face_seam()) ENDS towards `toward` (-1: the
## end the side's tangent runs from, 1: the other): {point, within}, or {} where nothing says (round 6: two faces at
## a corner ended 1.95 apart, and the sky showed between them).
##   - The land lies across the next side too: the two lines meet on the corner's diagonal; that point, and `within`
##     how far it lies from the end, so that both sides' faces end on it.
##   - A face stands on the next side, on the cell's line: where that face breaks (face_break()), on its line.
##   - Else, on the line between this room and the next along the land's edge: where the floor begins on that very
##     line, which both rooms read alike.
##
## Round 9. The floor's edge is the land's line and a cliff's cut alike: the floor cut along the next side by a CLIFF
## (the last four of GroundEdges.floor_spans()) ends the line on the corner's diagonal too. `across`: the floor is the
## room's across the side (face_seam()). `cliff`: a cliff side's own line, which the room across builds too and so
## reads nothing of this room's faces: it takes the diagonal or where the floor begins on the line, never the second.
static func face_seam_end(view: MapRoomView, side: int, toward: float, spans: Array, across: bool = false, cliff: bool = false) -> Dictionary:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE / 2.0
	var into: Vector3 = normal if across else -normal
	var shift: Vector3 = -normal * Grid.SIZE if across else Vector3.ZERO
	var corner: Vector3 = normal * half + tangent * toward * half
	var next: int = -1
	for other: int in range(mini(4, view.normals.size())):
		if view.normals[other].dot(tangent * toward) > 0.9:
			next = other
	if next < 0:
		return {}
	# The corner as the floor's room has it, and where it lies along that room's next side.
	var there: Vector3 = corner + shift
	if face_side_cut(spans, next) or (spans.size() >= 8 and GroundEdges.span_covers(spans[4 + next], there.z if next % 2 == 0 else there.x)):
		var way: Vector3 = into - tangent * toward
		var reach: float = maxf(face_march(view, spans, corner, way, shift), 0.0)
		return {"point": corner + way * reach, "within": reach}
	var beside: Dictionary = view.side_steps[next] if next < view.side_steps.size() and not cliff else {}
	if bool(beside.get("face", false)):
		var broken: float = face_break(view, spans, Vector2(corner.x, corner.z), corner, -normal, -tangent * toward)
		return {"point": corner - normal * broken, "within": 0.0}
	var begins: float = face_march(view, spans, corner, into, shift)
	if begins < 0.0:
		return {}
	return {"point": corner + into * begins, "within": 0.0}

## How high a face is for its look (face_look()) and its rows: `rise`, the step between the two floors, but against
## land that is read along the line (`sampled`) the largest gap between the two grounds there, to 0.05, signed as
## `rise` is (over 0: the ground across is the higher).
static func face_gap(step: Dictionary, rise: float, grounds: Array) -> float:
	if not bool(step.get("sampled", false)):
		return rise
	var own: PackedFloat32Array = grounds[0]
	var theirs: PackedFloat32Array = grounds[1]
	var most: float = 0.0
	for i: int in range(own.size()):
		if absf(theirs[i] - own[i]) > absf(most):
			most = theirs[i] - own[i]
	return snappedf(most, 0.05)

## Where a side lies in the row of faces along its line (build_cliff()): a name for the line (every side along it
## gives the same) and how far along it the side's middle lies, in the map's units (east or south positive), so
## that what is seeded by the two runs on from one face of the row into the next.
static func face_row(view: MapRoomView, side: int) -> Array:
	if not view.keyed_by_cell():
		return [view.edge_key(side), 0.0]
	var cell: Vector3i = view.piece_cell()
	if side % 2 == 0:
		return ["v:%d:%d" % [cell.x + (1 if side == 2 else 0), cell.z], -cell.y * Grid.SIZE]
	return ["h:%d:%d" % [cell.y + (1 if side == 1 else 0), cell.z], cell.x * Grid.SIZE]

## The loose rock of the face a ledge climbs (build_face()): boulders along its foot, on the lower floor, and smaller
## ones along its rim, on the upper, so that its top edge is broken and not a ruled line; none where the ledge's
## head comes over the rim. Seeded by the edge, so that both rooms build the same. `lows` and `highs` are the two
## grounds at each unit along the side, `toward` the way the face looks. Nothing without the nature pack.
static func build_face_rocks(view: MapRoomView, holder: Node3D, side: int, plane: Vector3, lows: Array[float], highs: Array[float], toward: Vector3) -> void:
	if not NatureKit.available():
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":face-rocks").hash()
	var rocks: Array[String] = RoomWaysBuilder.LEDGE_ROCKS
	for at_rim: bool in [false, true]:
		var along: float = -7.2 + rng.randf_range(0.0, 1.2)
		var placed: int = 0
		while along < 7.4 and placed < RoomCliffs.FACE_ROCKS:
			var piece: String = rocks[rng.randi() % rocks.size()]
			var height: float = rng.randf_range(0.3, 0.7) if at_rim else rng.randf_range(0.5, 1.1)
			var off: float = rng.randf_range(0.25, 0.6) if at_rim else rng.randf_range(0.5, 1.3)
			var turn: float = rng.randf_range(0.0, TAU)
			var shade: int = 1 + rng.randi() % 3
			var here: float = along
			along += rng.randf_range(1.6, 3.0)
			var map_along: float = here * run * (1.0 if side % 2 == 1 else -1.0)
			var mesh: Mesh = NatureKit.mesh(piece)
			if mesh == null:
				continue
			var column: int = clampi(roundi(here + 8.0), 0, lows.size() - 1)
			var rock := MeshInstance3D.new()
			rock.name = "FaceRock"
			rock.mesh = mesh
			rock.scale = Vector3.ONE * minf(height / maxf(NatureKit.height_of(piece), 0.01), 2.4 / maxf(NatureKit.width_of(piece), 0.01))
			# A rock of the rim stands wholly on the upper ground (round 4): hanging over the face, it showed its dark
			# underside to the lower room.
			if at_rim:
				off = maxf(off, NatureKit.width_of(piece) * rock.scale.x * 0.5 + RoomCliffs.FACE_CREST_BACK.x)
			rock.rotation = Vector3(0.0, turn, 0.0)
			# The rim's stand back from the edge, on the upper ground; the foot's out before the face, on the lower.
			rock.position = plane + tangent * here + toward * (-off if at_rim else off) \
				+ Vector3.UP * ((highs[column] if at_rim else lows[column]) - height * 0.2)
			rock.material_override = view.shaded_material(mesh, shade, NatureKit.ROCK_TONES["neutral"])
			holder.add_child(rock)
			placed += 1

## Which look a face has (build_face()): "" for the slab it was -- under a platform up a tree (leaves), in a built or
## stone wall (`walled`, RoomSides: the wall's pieces stand on the line), where a way climbs it (a ledge has its own
## face; a stair or a ladder stands against it) and up to CLIFF_LOOK_LEAST high --, else "crag", and "cliff" from
## CLIFF_BENCH_EVERY up: a real height difference between two rooms no way joins is a cliff (the user, 2026-10-02).
static func face_look(step: Dictionary, rise: float) -> String:
	if bool(step.get("ledge", false)) or bool(step.get("walled", false)) or bool(step.get("climb", false)) \
			or str(step.get("kind", "")) == "tree":
		return ""
	if absf(rise) <= RoomCliffs.CLIFF_LOOK_LEAST:
		return ""
	return "cliff" if absf(rise) > RoomCliffs.CLIFF_BENCH_EVERY else "crag"
