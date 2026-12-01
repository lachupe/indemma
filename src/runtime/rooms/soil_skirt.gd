class_name SoilSkirt
extends RefCounted

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
## The soil skirt under a floor's edge (R.3 P3, docs/current/ground-and-ways.md, "Plates, edges and skirts").
##
## A floor is a sheet one-sided and open underneath, and the land is cut away under it: wherever its edge stands over
## the ground drawn beside it -- the floor of the room across, the land, a footprint's ground -- the background showed
## through the gap, a dark slit that crawled as the camera moved (the ground audit's check b: 5,304 sides open or short
## over the map on 2026-10-03, most of them 0.3-1 over the land, and 802 at a corner where three or four floors meet).
## Each closer had worked out its own piece of it: the floor's copy laid LAND_DROP under itself along the land's sides,
## the floor of a room not of whole cells pushed FLOOR_SKIRT past its edges, the plinth of a built room, the face, the
## lip. Now one piece closes every such edge: a curtain of soil hung from the floor's edge as it is DRAWN -- its
## wandering line where it gives way to the land (TerrainFacts.edge_reach()), round the ends of those stretches and
## round its corners, the cell's line elsewhere; never the rectangle's straight edge where the floor does not reach it --
## down to the lower of its own ground and the ground across, less FOOT, so that its foot is buried whatever the ground
## across does between two of its points.
##
## Owned by the upper room: the room whose edge stands more than EPSILON over what is across builds it, the room across
## never (its edge is under the other's there). Eased sides meet the land (TerrainFacts.EASE_LIFT over it) and need none.
## Sides a face or a plinth closes (MapRoomView.side_steps: "face", "plinth") have none: the face's rock and the
## plinth's dressed skirt are the closer there (plinths stay the dressed variant for built rooms, RoomPlinths); a lip,
## built only where floor and land are LIP_LEAST apart, stands in front of it. A corner is closed by the sample on it,
## which reads the three floors round it (the two across its sides and the one on the diagonal) and hangs to the lowest.
##
## Drawn in the ground's tint at its top, fading into earth and then rock with depth, by vertex colour (one shared
## material from MaterialLibrary, vertex colours in sRGB); casting no shadow (a casting skirt would throw low-sun shadows
## over the room below, and cost a draw per room per shadow split). It stands in the room's Ground (MapRoomView.ground,
## R.3 P2), so it shows and hides with the room, at the land's scale, and never in a window-level group: FrameCache and
## hide_frame() know nothing of it. The heights are the drawn ones: the floor's own by the function its mesh is laid from
## at its triangles (GroundHeight.room_drawn_at(), the same numbers as the kept grid), the room across by its own, the land
## as the rooms read it (TerrainFacts.land_drawn() less LAND_UNDER). Every room works its skirt out from the map alone,
## whatever is built round it, so the same skirt stands in every build.
##
## The audit reads it through the boxes kept on it (`SkirtMesh.boxes`: one box a stretch between two of its points, in its own
## frame), not its whole box (tools/terrain_faults_probe.gd).

## The node's name, which the audit reads (tools/terrain_faults_probe.gd's named_class()).
const NAME: String = "SoilSkirt"
## How far the floor's edge must stand over the ground across for a skirt there: over an eased edge's EASE_LIFT (0.06),
## under the audit's tolerance (0.1).
const EPSILON: float = 0.08
## How far under the lower of the two grounds the skirt's foot reaches.
const FOOT: float = 0.5
## How far apart its points stand along the floor's edge (where the edge runs straight on the cell's line, every other
## point is dropped again: simplified()).
const STEP: float = 0.5
## How far out from the edge the ground across is read.
const PROBE: float = 0.05
## How finely the floor's wandering edge is looked for from the cell's line inwards, and how far at most.
const MARCH: float = 0.25
const MARCH_MOST: float = 6.5
## The skirt's colours below the ground's own tint at its top: earth from TINT_DEPTH down, rock from ROCK_DEPTH.
const EARTH := Color("5e5547")
const ROCK := Color("6c6962")
const TINT_DEPTH: float = 0.35
const ROCK_DEPTH: float = 2.5
## What cut the floor back at a point of its edge (cut_by()).
const DRAWN: int = 0
const BY_LAND: int = 1
const BY_CLIFF: int = 2

## How far past its own floor's edge a room reads the ground across, as a share of its own size: the skirt PROBE past
## it, a wall's or a hedge's foot its own reach, a band's lattice 3.2 of the cell's 16 out and past the side's ends
## (RoomBands.BEYOND_OUT, BEYOND_ALONG), so round the room's corners too.
const READ_PAST: float = 0.25

## The rooms that read whether room `id` is drawn, of its frame: those whose floor, grown by READ_PAST of their own size,
## reaches its rectangle -- the rooms across its sides and on its diagonals, and for a room of a miniature drawn in the
## world the rooms of its cell that touch it, which no side names (ground_at()'s "any other room the world's cell
## lists"). Their skirts and the feet of what stands on their lines (MapRoomView.foot_at()) hang to the land where the
## room is not drawn and to its floor where it is (room_facts()), so with Discovery mode on they are built again when it
## is found (DiscoveryNeighbours.beside()): a village's room kept a skirt at the corner it shares with a house's room
## found while its frame was hidden, which a window made afresh does not draw (tests/instance_cache_smoke.gd, 118074
## and 118091).
static func read_by(layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	var frame: StringName = layout.frame_of(id)
	var rect: Rect2 = layout.rect_of(id)
	# A reader two cells across reaches half a cell: the cells looked in.
	for cell: Vector3i in RectIndex.rect_cells(rect.grow(READ_PAST * 2.0), layout.storey_of(id)):
		for other: Variant in layout.rooms_at(frame, cell):
			var room: String = str(other)
			if room == id or found.has(room):
				continue
			var dims: Vector2 = layout.dims_of(room)
			if layout.rect_of(room).grow(READ_PAST * maxf(dims.x, dims.y)).intersects(rect):
				found.append(room)
	return found

## Builds the skirt of `view` into its Ground, where its floor's edge stands over the ground across anywhere. Main thread,
## once the room's sides are built (side_steps) and its floor laid (its "relief", "land_edge" and "land_spans" metas).
##
## A room built in steps (its plans deferring, RoomPlans.begin()) leaves its skirt to the frames after (fill-stalls,
## 2026-10-11: 30-48 ms of a wood's room, the dearest part of its build after its sides): the reading of the room is made
## here as ever, and the points of the edge are worked out a slice at a time (outline_step(), RoomPlans.finish_ready())
## and the skirt stood in its place among the Ground's children (attach()) when the room's plan is laid -- the same
## skirt, from the same reading, before the room is shown (RoomPlans.finish(), RestingPool.wake()).
static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not wanted(view, catalogue):
		return
	# The room's own reading while it is built (MapRoomView.soil_context(), shared with its pieces' feet), else made here.
	var ctx: Dictionary = RoomGroundFrame.soil_context(view)
	if ctx.is_empty():
		ctx = context(view, catalogue, overlay)
	var parent: Node3D = RoomGroundFrame.ground_node(view)
	var job := SkirtJob.new(parent, ctx)
	if RoomPlans.plan(view, job):
		return
	attach(parent, ctx, job.samples(), -1)

## The skirt from the edge's points (outline()) stood in `parent` (the room's Ground), at child `index` where it is one
## (a skirt left to the frames after stands where it would have), last otherwise. Nothing where no point stands over.
static func attach(parent: Node3D, ctx: Dictionary, samples: Array[Dictionary], index: int) -> void:
	if samples.is_empty() or not is_instance_valid(parent):
		return
	var mesh: SkirtMesh = skirt_mesh(ctx, samples)
	if mesh == null:
		return
	var node := MeshInstance3D.new()
	node.name = NAME
	node.mesh = mesh
	node.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	if index >= 0 and index < parent.get_child_count() - 1:
		parent.move_child(node, index)

## Whether `view` may hang a skirt at all: a room whose floor is its ground, laid by MapTerrain.lay_floor() -- not a
## bridge's deck (its sheet is the water under it), not a room up a tree or raised off the land for anything but the
## land's own lie (a climb, a tower's top: they stand over the ground below by design, on faces), not a deathtrap.
static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	# The land is the ground of a room the surface owns: no floor edge hangs over anything (R2).
	if view.surfaced:
		return false
	if view.bridge or view.aloft or view.has_meta("aloft") or view.id.is_empty():
		return false
	var layout: MapLayout = catalogue.layout
	if layout.deathtrap(view.id):
		return false
	var kind: String = str(layout.elevation_record(view.id).get("kind", ""))
	if kind == "tree":
		return false
	if layout.ground.raise_of(view.id) > MapElevation.SAME and not kind in ["terrain", "water"]:
		return false
	# Only a miniature drawn in the world hangs one (one ground, 2026-10-17 part D): every open room of the world is the
	# land's own ground, and a built floor's plate meets the land at its sides by the bake's construction; an instance's
	# rooms keep to themselves (R.3).
	if not view.miniature:
		return false
	return RoomGroundFrame.ground_node(view).get_node_or_null("TerrainSurface") != null

## What the outline and the heights read of the room, worked out once: its frame's placing of its Ground in the world
## ("place"), its floor's function ("relief", "edge"), what cuts its floor back ("spans" of the land, "cliff" sides and
## stretches), the sides a face or a plinth closes ("closed"), the rooms round it ("near") and the caches.
static func context(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var id: String = view.id
	var place: Transform3D = RectIndex.room_transform(layout, id, MapLayout.WORLD, Vector3i.ZERO) * RoomGroundFrame.ground_node(view).transform
	var cell: Vector3i = layout.cell_of(id)
	var by_cell: bool = RoomFacts.land_cell(layout, id)
	var spans: Array = view.ground_facts.land_spans if by_cell else [[], [], [], []]
	var cliff: Array = RoomFaces.cliff_facts(view, catalogue) if by_cell and not view.miniature else [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]
	var closed: Array[bool] = [false, false, false, false]
	for side: int in range(4):
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		# A face down from this floor closes the side; a face UP from it (the ground across the higher) closes nothing
		# under its edge where its floor rises over the ground across (a hill room's corners): there the skirt hangs, behind
		# the face only where the face stops short.
		var downward: bool = float(step.get("ground", step.get("rise", 0.0))) <= 0.0
		closed[side] = (bool(step.get("face", false)) and downward) or bool(step.get("plinth", false))
	var land_any: bool = false
	for side: int in range(4):
		land_any = land_any or not (spans[side] as Array).is_empty()
	var ctx: Dictionary = {
		"catalogue": catalogue, "overlay": overlay, "layout": layout, "id": id, "frame": layout.frame_of(id),
		"place": place, "cell": cell, "map": Vector2(place.origin.x, place.origin.z),
		"relief": view.ground_facts.relief, "edge": view.ground_facts.land_edge,
		"heights": {}, "spans": spans, "land_any": land_any, "cliff": cliff, "closed": closed,
		"roads": view.ground_facts.road_lines if by_cell else {},
		"tint": skirt_tint(view, catalogue, overlay),
		# The land is drawn round the world's rooms on its ground storey, and under a miniature drawn in the world. Never
		# in a frame of its own (an instance, FIX.104): its cells are its own, and the world's heights read at them are
		# some other place's. A miniature's house in Fornost's instance read land 3 to 100 units under its floor there,
		# and its walls' feet were carried down to it (MapRoomView.reach_to_ground()), each piece drawn out up to 25
		# times its height with only its top over the ground.
		"land": layout.has_land() and layout.frame_of(id) == MapLayout.WORLD and (layout.storey_of(id) == 0 or view.miniature),
		"near": {},
	}
	# What the rooms built before it read of the rooms round them, by the frame this room is of (room_facts()'s "none"
	# follows it): the window's, for the rooms it builds out of sight (RestingPool.soil_shared()). The dictionary itself,
	# so that what this room reads is there for the next.
	if view.soil_near is Dictionary:
		var shared: Dictionary = view.soil_near
		if not shared.has(ctx["frame"]):
			shared[ctx["frame"]] = {}
		ctx["near"] = shared[ctx["frame"]]
	# The rooms whose floors may lie across its edge: across each side, and for a room of one cell on each diagonal.
	var near: Array[String] = []
	for side: int in range(4):
		for other: Variant in layout.beside(id, side):
			if str(other) != id and not near.has(str(other)):
				near.append(str(other))
	if by_cell:
		for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			for other: Variant in layout.rooms_at(ctx["frame"], cell + Vector3i(corner.x, corner.y, 0)):
				if str(other) != id and not near.has(str(other)):
					near.append(str(other))
	ctx["near_ids"] = near
	return ctx

## The ground's tint at the skirt's top: the room's own ground colour, earth for water and anything dug or under rock.
static func skirt_tint(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Color:
	if view.terrain in Vocab.terrain("water_and_under") or view.sky == RoomSky.UNDERGROUND:
		return EARTH
	return GroundEdges.ground_colour(catalogue, overlay, view.id)

# --- The floor's edge ---------------------------------------------------------------------------------------------------

## The floor's edge as drawn, round the room once (from the north-west corner east along the north side, then down the
## east, west along the south and up the west): a point every STEP of the cell's outline, moved in from it along the
## line to the room's middle to the first point the floor is drawn at (cut_by()). Each {"q": the point in Ground's
## frame (x east, y south), "line": the outline's point it was found from, "sides": the sides of the outline it lies on
## (two at a corner), "cut": what cut the floor back there (DRAWN where the floor reaches the line), "skip": no skirt
## (a face's or a plinth's side, the cliff's cut, no floor along the line)}, then "top", "across" (ground_across()).
static func outline(ctx: Dictionary) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []
	outline_step({"ctx": ctx, "samples": samples, "at": 0}, -1)
	return samples

## The sides in the order walked: north (z -8, x rising), east (x 8, z rising), south (z 8, x falling), west.
const WALK_STARTS: Array[Vector2] = [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]
const WALK_RUNS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const WALKED: Array[int] = [1, 2, 3, 0]

## outline() a point at a time, into `job`'s "samples" from its "at" on, until the clock passes `until` (microseconds;
## -1: to the end), one point at least: every point of the edge first, then each one's "top" and "across", in outline()'s
## order. Whether the outline is whole.
static func outline_step(job: Dictionary, until: int) -> bool:
	var ctx: Dictionary = job["ctx"]
	var samples: Array[Dictionary] = job["samples"]
	var count: int = roundi(Grid.SIZE / STEP)
	var total: int = 4 * count
	while int(job["at"]) < total * 2:
		var at: int = job["at"]
		if at < total:
			@warning_ignore("integer_division")
			var k: int = at / count
			var n: int = at % count
			var side: int = WALKED[k]
			var line: Vector2 = WALK_STARTS[k] + WALK_RUNS[k] * (n * STEP)
			var sides: Array[int] = [side]
			if n == 0:
				sides.append(WALKED[(k + 3) % 4])
			samples.append(edge_sample(ctx, line, sides))
		else:
			var sample: Dictionary = samples[at - total]
			if not bool(sample["skip"]):
				sample["top"] = own_height(ctx, sample["q"])
				sample["across"] = ground_across(ctx, sample)
		job["at"] = at + 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
	return int(job["at"]) >= total * 2

## One point of the floor's edge (outline()), found from the outline's point `line` on `sides`.
static func edge_sample(ctx: Dictionary, line: Vector2, sides: Array[int]) -> Dictionary:
	var closed: Array[bool] = ctx["closed"]
	var all_closed: bool = true
	for side: int in sides:
		all_closed = all_closed and closed[side]
	var sample: Dictionary = {"q": line, "line": line, "sides": sides, "cut": DRAWN, "skip": all_closed}
	if all_closed:
		return sample
	var cut: int = cut_by(ctx, line)
	if cut == DRAWN:
		return sample
	# In from the line, square to the sides that cut it there (across a corner both cut, along their diagonal), to the
	# first point drawn; then halved down to a twentieth. Straight to the middle the march missed the edge running on
	# square to a side near a corner only that side cuts (8349 Trail to the High Pass, 2026-10-05).
	var normals: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	var cutting: int = cut_mask(ctx, line, true) & 15
	var inward := Vector2.ZERO
	for side: int in range(4):
		if cutting & (1 << side):
			inward -= normals[side]
	inward = inward.normalized() if inward != Vector2.ZERO else -line.normalized()
	var most: float = minf(MARCH_MOST, line.length() - TerrainFacts.PLAY_RADIUS)
	var t: float = 0.0
	var last_cut: int = cut
	while t < most:
		t += MARCH
		var found: int = cut_by(ctx, line + inward * t)
		if found == DRAWN:
			var low: float = t - MARCH
			var high: float = t
			for half: int in range(4):
				var middle: float = (low + high) * 0.5
				var there: int = cut_by(ctx, line + inward * middle)
				if there == DRAWN:
					high = middle
				else:
					low = middle
					last_cut = there
			sample["q"] = line + inward * high
			sample["cut"] = last_cut
			# The cliff's cut is the face's line: the face stands there, never a skirt.
			sample["skip"] = last_cut == BY_CLIFF
			return sample
		last_cut = found
	sample["cut"] = last_cut
	sample["skip"] = true
	return sample

## What cuts the floor back at `q` (Ground's frame): BY_LAND where the floor gives way to the land there (terrain.gdshader's
## to_land against edge_reach(), from the stretches of each side the land lies across, round their ends), BY_CLIFF where
## a cliff's upper floor is cut back along the cliff's line (its cut against TerrainFacts.cut_reach()), DRAWN elsewhere.
## For a room of one whole cell, whose stretches these are; the road on the floor, which frays into the land nearer the
## side, is not read.
static func cut_by(ctx: Dictionary, q: Vector2) -> int:
	return cut_mask(ctx, q, false) >> 4

## cut_by() with the sides that cut the floor back at `q`: bits 0-3 (west, north, east, south), what cut it in the bits
## above (cut_by()'s value << 4). With `all` every side that cuts is named, not only the first.
static func cut_mask(ctx: Dictionary, q: Vector2, all: bool) -> int:
	var mask: int = 0
	var what: int = DRAWN
	var p: Vector2 = (ctx["map"] as Vector2) + q
	var from_side: Array[float] = [q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y]
	if bool(ctx["land_any"]):
		var spans: Array = ctx["spans"]
		var reach: float = TerrainFacts.edge_reach(p)
		for side: int in range(4):
			var stretches: Array = spans[side]
			if stretches.is_empty():
				continue
			var along: float = q.y if side % 2 == 0 else q.x
			var past: float = 1e4
			# The shader reads two stretches a side (MapTerrain.span_vectors()).
			for k: int in range(mini(2, stretches.size())):
				var span: Vector2 = stretches[k]
				past = minf(past, maxf(maxf(span.x - along, along - span.y), 0.0))
			var to_land: float = Vector2(from_side[side], past).length()
			# A road on the floor gives way only nearer the side (terrain.gdshader's ROAD_FRAY): its end frays into the
			# land there. Its line without the meander (MapTerrain.road_line()), up to an earth road's sway off it.
			if to_land < reach and (to_land < reach * ROAD_FRAY or not on_road(ctx, q)):
				mask |= 1 << side
				what = BY_LAND
				if not all:
					return mask | (what << 4)
	var cliff: Array = ctx["cliff"]
	var sides: Vector4 = cliff[0]
	if sides != Vector4.ZERO:
		for side: int in range(4):
			if sides[side] <= 0.5:
				continue
			var stretches: Array = (cliff[1] as Array)[side]
			if stretches.is_empty():
				continue
			var span: Vector2 = stretches[0]
			var along: float = q.y if side % 2 == 0 else q.x
			var away: float = Vector2(from_side[side], maxf(maxf(span.x - along, along - span.y), 0.0)).length()
			var inside: float = minf(along - span.x, span.y - along)
			if away < TerrainFacts.cut_reach(p, inside):
				mask |= 1 << side
				what = BY_CLIFF if what == DRAWN else what
				if not all:
					return mask | (BY_CLIFF << 4)
	return mask | (what << 4)

## How high the floor is drawn at `q` (Ground's frame) over the view's origin: its triangles (GroundHeight.room_drawn_at(),
## the corners of each square read once); 0 for a level floor.
static func own_height(ctx: Dictionary, q: Vector2) -> float:
	var relief: PackedFloat32Array = ctx["relief"]
	if relief.is_empty():
		return 0.0
	return drawn(relief, ctx["edge"], ctx["heights"], q)

## GroundHeight.room_drawn_at() with the grid's corners kept in `cache` (a room's edge reads each two or three times).
static func drawn(relief: PackedFloat32Array, edge: PackedFloat32Array, cache: Dictionary, at: Vector2) -> float:
	var step: float = TerrainFacts.RELIEF_STEP
	var i0: int = floori((at.x + 8.0) / step)
	var j0: int = floori((at.y + 8.0) / step)
	var fx: float = (at.x + 8.0) / step - i0
	var fz: float = (at.y + 8.0) / step - j0
	var a: float = corner(relief, edge, cache, i0, j0)
	var c: float = corner(relief, edge, cache, i0 + 1, j0 + 1)
	if fx >= fz:
		var b: float = corner(relief, edge, cache, i0 + 1, j0)
		return a + fx * (b - a) + fz * (c - b)
	var d: float = corner(relief, edge, cache, i0, j0 + 1)
	return a + fz * (d - a) + fx * (c - d)

static func corner(relief: PackedFloat32Array, edge: PackedFloat32Array, cache: Dictionary, i: int, j: int) -> float:
	var key := Vector2i(i, j)
	if cache.has(key):
		return cache[key]
	var step: float = TerrainFacts.RELIEF_STEP
	var height: float = GroundHeight.room_ground_at(relief, edge, Vector2(-8.0 + i * step, -8.0 + j * step))
	cache[key] = height
	return height

## terrain.gdshader's ROAD_FRAY: how near the land's line, as a share of its reach, a road on the floor gives way to it.
const ROAD_FRAY: float = 0.35

## Whether `q` (Ground's frame of a room of one whole cell) lies on one of the room's roads as the floor draws them
## (MapTerrain.road_record(), kept as its "road_lines"): within the road's half width of its line, the meander left out.
static func on_road(ctx: Dictionary, q: Vector2) -> bool:
	var record: Dictionary = ctx.get("roads", {})
	if record.is_empty():
		return false
	var widths: Vector4 = record["widths"]
	var edges: Vector4 = record["edges"]
	for part: Dictionary in record["parts"]:
		var half: float = 0.0
		for side: int in part["sides"]:
			half = maxf(half, maxf(widths[side], edges[side]) * 0.5)
		if MapTerrain.road_distance(part, q, widths, record["styles"], record["offsets"], record["reach"]) < half:
			return true
	return false

# --- The ground across --------------------------------------------------------------------------------------------------

## The height in the world of the ground drawn just outside the sample's point (absolute, as the floors stand): where the
## floor gave way to the land, the land; on the cell's line, the floor of a room across there, the lowest at a corner of
## the two across its sides and the one on the diagonal; with no room there, a footprint's ground or the land (the
## lower, where both are), for a room whose land is drawn (ctx "land"). NAN where nothing is drawn across.
static func ground_across(ctx: Dictionary, sample: Dictionary) -> float:
	var q: Vector2 = sample["q"]
	var top: float = world_y(ctx, q, float(sample["top"]))
	if int(sample["cut"]) == BY_LAND:
		var out: Vector2 = q + q.normalized() * PROBE
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(out.x, 0.0, out.y)
		return land_at(ctx, Vector2(spot.x, spot.z)) if bool(ctx["land"]) else NAN
	var outs: Array[Vector2] = []
	var sides: Array = sample["sides"]
	var normals: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	var diagonal := Vector2.ZERO
	for side: int in sides:
		outs.append(q + normals[side] * PROBE)
		diagonal += normals[side]
	if sides.size() > 1:
		outs.append(q + diagonal * PROBE)
	var lowest: float = NAN
	for out: Vector2 in outs:
		var there: float = ground_at(ctx, out, top)
		if not is_nan(there) and (is_nan(lowest) or there < lowest):
			lowest = there
	return lowest

## The height of the ground drawn at `out` (Ground's frame of the room being skirted, just outside its floor): the floor of
## a room near whose square holds it and draws it there, the one nearest `near_y` where several do; else a footprint's
## ground or the land; NAN where nothing is drawn.
static func ground_at(ctx: Dictionary, out: Vector2, near_y: float) -> float:
	var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(out.x, 0.0, out.y)
	var found: float = NAN
	for other: String in ctx["near_ids"]:
		var there: float = room_ground(ctx, other, spot)
		if not is_nan(there) and (is_nan(found) or absf(there - near_y) < absf(found - near_y)):
			found = there
	if not is_nan(found) or not bool(ctx["land"]):
		return found
	var layout: MapLayout = ctx["layout"]
	var cell := Vector3i(roundi(spot.x / Grid.SIZE), roundi(-spot.z / Grid.SIZE), 0)
	# Any other room the world's cell there lists: a miniature drawn in the world stands beside the world's rooms of its
	# cell (no room "beside" it, its rectangle a fraction of the cell), a room of the world beside a miniature's.
	var tried: Array = ctx["near_ids"]
	for other: Variant in layout.rooms_at(MapLayout.WORLD, cell):
		if str(other) == str(ctx["id"]) or tried.has(other):
			continue
		var there: float = room_ground(ctx, str(other), spot)
		if not is_nan(there) and (is_nan(found) or absf(there - near_y) < absf(found - near_y)):
			found = there
	if not is_nan(found):
		return found
	var land: float = land_at(ctx, Vector2(spot.x, spot.z))
	var footprint: float = layout.footprint_level(cell)
	return land if is_nan(footprint) else minf(land, footprint)

## The land as the rooms read it at the world's point (x, z): TerrainFacts.land_drawn() less LAND_UNDER.
static func land_at(ctx: Dictionary, spot: Vector2) -> float:
	return TerrainFacts.land_drawn(ctx["layout"], Vector2(spot.x, -spot.y) / Grid.SIZE) - TerrainFacts.LAND_UNDER

## The height in the world of room `other`'s floor at the world's point `spot`, where its square holds it and its floor
## is drawn there (not past the line it gives way to the land along); NAN otherwise, and for a room not drawn, a
## bridge (whose sheet lies over or under the river room in its cell, as the audit leaves it out) or a world room on
## another storey than the ground's.
static func room_ground(ctx: Dictionary, other: String, spot: Vector3) -> float:
	var known: Dictionary = ctx["near"]
	var layout: MapLayout = ctx["layout"]
	# Where the room stands first, which is cheap; what its floor is only once a point falls on its square.
	if not known.has(other):
		var placed: Transform3D = RectIndex.room_transform(layout, other, MapLayout.WORLD, Vector3i.ZERO)
		known[other] = {"place": placed * Transform3D(RoomGroundFrame.ground_basis(ReliefScale.of(layout, other)), Vector3.ZERO)}
	var facts: Dictionary = known[other]
	if facts.has("none"):
		return NAN
	var place: Transform3D = facts["place"]
	var local: Vector3 = place.affine_inverse() * spot
	var q := Vector2(local.x, local.z)
	if absf(q.x) > 8.001 or absf(q.y) > 8.001:
		return NAN
	if not facts.has("relief"):
		facts.merge(room_facts(ctx, other, place))
		if facts.has("none"):
			return NAN
	if bool(facts["land_any"]) and cut_by(facts, q) == BY_LAND:
		return NAN
	var relief: PackedFloat32Array = facts["relief"]
	var height: float = 0.0 if relief.is_empty() else drawn(relief, facts["edge"], facts["heights"], q)
	return (place * Vector3(q.x, height, q.y)).y

## What room_ground() reads of a room near standing at `place` (as context() of the room itself, the parts it needs):
## {"none": true} for one not drawn, a bridge, or a world room on a storey other than the ground's when the room skirted
## is a miniature's.
static func room_facts(ctx: Dictionary, other: String, place: Transform3D) -> Dictionary:
	var catalogue: MapCatalogue = ctx["catalogue"]
	var overlay: MapOverlay = ctx["overlay"]
	var layout: MapLayout = ctx["layout"]
	if not catalogue.drawn(other) or layout.deathtrap(other) or bridge(catalogue, overlay, other):
		return {"none": true}
	if layout.frame_of(other) != ctx["frame"] and layout.storey_of(other) != 0:
		return {"none": true}
	var realised: bool = layout.realised(other)
	var indoors: bool = MapPresentation.is_indoor(catalogue, overlay, other)
	var relief: PackedFloat32Array = PackedFloat32Array() if realised else TerrainFacts.relief_of(catalogue, other, not indoors)
	var edge: PackedFloat32Array = PackedFloat32Array() if realised or indoors else TerrainFacts.land_edge(catalogue, other)
	if relief.is_empty() and not edge.is_empty():
		relief = TerrainFacts.flat_relief(catalogue, other)
	var spans: Array = [[], [], [], []]
	var land_any: bool = false
	if RoomFacts.land_cell(layout, other) and layout.frame_of(other) == MapLayout.WORLD:
		spans = GroundEdges.land_spans(catalogue, other, GroundEdges.ground_type(catalogue, other),
			GroundEdges.lies_open(catalogue, overlay, other), overlay)
		for side: int in range(4):
			land_any = land_any or not (spans[side] as Array).is_empty()
	return {"map": Vector2(place.origin.x, place.origin.z), "relief": relief, "edge": edge, "heights": {},
		"spans": spans, "land_any": land_any, "cliff": [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]}

## Whether a room is a bridge's deck or a waterfront's (MapRoomView.bridge, as build_map_room() works it out).
static func bridge(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	for prop: String in overlay.room_props(catalogue, id):
		if str(RoomProps.kinds().get(RoomProps.kind_of(prop), {}).get("place", "")) == "span":
			return true
	return not MapPresentation.waterfront_deck(catalogue, overlay, id).is_empty()

## The world's height of a point `height` over the floor's origin at `q` (Ground's frame).
static func world_y(ctx: Dictionary, q: Vector2, height: float) -> float:
	return ((ctx["place"] as Transform3D) * Vector3(q.x, height, q.y)).y

## The height over the floor's origin at `q` of the world's height `y` (world_y() turned back).
static func local_y(ctx: Dictionary, q: Vector2, y: float) -> float:
	var place: Transform3D = ctx["place"]
	var base: float = (place * Vector3(q.x, 0.0, q.y)).y
	var per: float = (place.basis * Vector3.UP).y
	return (y - base) / per if absf(per) > 0.0001 else 0.0

# --- The mesh ---------------------------------------------------------------------------------------------------------

## The skirt's mesh from the outline's points (outline()): where the floor's edge stands more than EPSILON over the ground
## across, and one point on into each end of such a run, so that the skirt closes down to where the two grounds meet. Each
## point a column from the floor's edge down to the lower ground less FOOT, in rows at TINT_DEPTH and ROCK_DEPTH where it
## reaches them; the quads between two columns face out. Null where no point stands over the ground across. Keeps the
## boxes of its stretches as `SkirtMesh.boxes`.
static func skirt_mesh(ctx: Dictionary, samples: Array[Dictionary]) -> SkirtMesh:
	var total: int = samples.size()
	var over: Array[bool] = []
	var usable: Array[bool] = []
	for sample: Dictionary in samples:
		var ok: bool = not bool(sample["skip"]) and not is_nan(float(sample.get("across", NAN)))
		usable.append(ok)
		over.append(ok and world_y(ctx, sample["q"], float(sample["top"])) - float(sample["across"]) > EPSILON)
	if not over.has(true):
		return null
	# The points kept: a point over the ground across, and its usable neighbours.
	var kept: Array[bool] = []
	for k: int in range(total):
		kept.append(usable[k] and (over[k] or over[(k + 1) % total] or over[(k + total - 1) % total]))
	var columns: Dictionary = {}
	for k: int in range(total):
		if not kept[k]:
			continue
		var sample: Dictionary = samples[k]
		var q: Vector2 = sample["q"]
		var top: float = float(sample["top"])
		var lowest: float = minf(world_y(ctx, q, top), float(sample["across"])) - FOOT
		columns[k] = [q, top, minf(local_y(ctx, q, lowest), top - FOOT)]
	simplify(samples, kept, columns, total)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var boxes: Array[AABB] = []
	var tint: Color = ctx["tint"]
	var firsts: Dictionary = {}
	var keys: Array = columns.keys()
	keys.sort()
	# Each column's vertices once: its top, its rows, its foot.
	for k: int in keys:
		var column: Array = columns[k]
		var q: Vector2 = column[0]
		var top: float = column[1]
		var foot: float = column[2]
		var normal: Vector3 = column_normal(columns, keys, k, total)
		firsts[k] = vertices.size()
		for depth: float in column_depths(top - foot):
			vertices.append(Vector3(q.x, top - depth, q.y))
			normals.append(normal)
			colours.append(depth_colour(tint, depth))
	for n: int in range(keys.size()):
		var k: int = keys[n]
		var next: int = keys[(n + 1) % keys.size()]
		if keys.size() < 2 or (next - k + total) % total != gap_of(samples, kept, k, next, total):
			continue
		if not (over[k] or over[next] or over_between(over, k, next, total)):
			continue
		var a: Array = columns[k]
		var b: Array = columns[next]
		var rows_a: int = column_depths(float(a[1]) - float(a[2])).size()
		var rows_b: int = column_depths(float(b[1]) - float(b[2])).size()
		var rows: int = maxi(rows_a, rows_b)
		for row: int in range(rows - 1):
			var a0: int = firsts[k] + mini(row, rows_a - 1)
			var a1: int = firsts[k] + mini(row + 1, rows_a - 1)
			var b0: int = firsts[next] + mini(row, rows_b - 1)
			var b1: int = firsts[next] + mini(row + 1, rows_b - 1)
			var outward: Vector3 = normals[a0] + normals[b0]
			add_triangle(vertices, indices, a0, b0, b1, outward)
			add_triangle(vertices, indices, a0, b1, a1, outward)
		var box := AABB(vertices[firsts[k]], Vector3.ZERO)
		for index: int in [firsts[k] + rows_a - 1, firsts[next], firsts[next] + rows_b - 1]:
			box = box.expand(vertices[index])
		boxes.append(box)
	if indices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := SkirtMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.boxes.assign(boxes)
	return mesh

## Drops a kept point between two others on the cell's line of the same side, at a whole STEP's, where the skirt runs
## straight and the three tops and feet lie on one line (the floor's edge between two corners of its grid is straight):
## half the columns of a straight stretch, nothing of its shape.
static func simplify(samples: Array[Dictionary], kept: Array[bool], columns: Dictionary, total: int) -> void:
	for k: int in range(total):
		if not columns.has(k):
			continue
		var before: int = (k + total - 1) % total
		var after: int = (k + 1) % total
		if not (columns.has(before) and columns.has(after)):
			continue
		var here: Dictionary = samples[k]
		if int(here["cut"]) != DRAWN or (here["sides"] as Array).size() != 1 or int(samples[before]["cut"]) != DRAWN \
				or int(samples[after]["cut"]) != DRAWN:
			continue
		var q: Vector2 = here["q"]
		# Only a point between two grid corners: the floor's edge bends at the corners.
		if absf(q.x - roundf(q.x)) < 0.01 and absf(q.y - roundf(q.y)) < 0.01:
			continue
		var a: Array = columns[before]
		var b: Array = columns[after]
		var c: Array = columns[k]
		if absf(float(c[1]) - (float(a[1]) + float(b[1])) * 0.5) > 0.01 or absf(float(c[2]) - (float(a[2]) + float(b[2])) * 0.5) > 0.05:
			continue
		columns.erase(k)
		kept[k] = false
		samples[k]["dropped"] = true

## How many points apart two kept columns may be and still be joined: the points dropped between them (simplify()) and one.
static func gap_of(samples: Array[Dictionary], kept: Array[bool], k: int, next: int, total: int) -> int:
	var n: int = 1
	var at: int = (k + 1) % total
	while at != next and bool(samples[at].get("dropped", false)):
		n += 1
		at = (at + 1) % total
	return n

## Whether a point dropped between two kept ones stood over the ground across.
static func over_between(over: Array[bool], k: int, next: int, total: int) -> bool:
	var at: int = (k + 1) % total
	while at != next:
		if over[at]:
			return true
		at = (at + 1) % total
	return false

## The depths a column of `depth` has vertices at: its top, TINT_DEPTH and ROCK_DEPTH where it reaches past them, its foot.
static func column_depths(depth: float) -> Array[float]:
	var depths: Array[float] = [0.0]
	if depth > TINT_DEPTH * 1.6:
		depths.append(TINT_DEPTH)
	if depth > ROCK_DEPTH * 1.3:
		depths.append(ROCK_DEPTH)
	depths.append(depth)
	return depths

## The skirt's colour `depth` under the floor's edge: the ground's tint, earth by TINT_DEPTH, rock by ROCK_DEPTH.
static func depth_colour(tint: Color, depth: float) -> Color:
	if depth <= TINT_DEPTH:
		return tint.lerp(EARTH, depth / TINT_DEPTH)
	return EARTH.lerp(ROCK, clampf((depth - TINT_DEPTH) / (ROCK_DEPTH - TINT_DEPTH), 0.0, 1.0))

## A column's normal: level, out from the floor across the edge between the columns either side of it.
static func column_normal(columns: Dictionary, keys: Array, k: int, total: int) -> Vector3:
	var at: int = keys.find(k)
	var here: Vector2 = (columns[k] as Array)[0]
	var before: Vector2 = (columns[keys[(at + keys.size() - 1) % keys.size()]] as Array)[0]
	var after: Vector2 = (columns[keys[(at + 1) % keys.size()]] as Array)[0]
	var along: Vector2 = after - before
	if along.length_squared() < 0.0001:
		along = Vector2(-here.y, here.x)
	var out := Vector2(along.y, -along.x).normalized()
	if out.dot(here) < 0.0:
		out = -out
	return Vector3(out.x, 0.0, out.y)

## One triangle of the skirt, its corners put so that it faces `outward` (Godot draws a face whose corners run
## clockwise as seen); none where it has no area.
static func add_triangle(vertices: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int, outward: Vector3) -> void:
	var area: Vector3 = (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
	if area.length_squared() < 0.0000001:
		return
	if area.dot(outward) > 0.0:
		indices.append_array(PackedInt32Array([a, c, b]))
	else:
		indices.append_array(PackedInt32Array([a, b, c]))
