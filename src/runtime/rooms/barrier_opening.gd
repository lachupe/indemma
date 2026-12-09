class_name BarrierOpening
extends RefCounted
## The opening a way makes through a side's barrier (FEAT.91 package 18, docs/tasks/natural-separators/STUDY.md section 5,
## img/openings.svg): one rule, EdgeRules.kind_of(), from what the side is (its accent, RoomBorders.accent_of()), whether the way crosses
## water, and what door it has (door_class()), to the opening's kind; and the pieces of each kind as data (plan()), laid on the land by
## RoomBorders.build_land_border() through BarrierBatch (build()).
##
##   gate     a hedge: two timber posts taller than the hedge, the gate standing open into the room, the hedge thicker either side;
##   gateway  a fence: two stout posts, a stone at the foot of each;
##   stile    a wall: two standing stones and a worn step stone in the gap;
##   cleft    rocks, a lip, cairns: two tall rocks leaning in toward the way, unlike each other, scree at their feet;
##   gap      growth (a wood's edge, brush): GrowthBarrier's own exit gap and taller flanks (package 4), nothing more here;
##   ford     a way into or out of water, or through reeds: stepping stones down to the water, reeds either side;
##   door     a door: its leaf is its WayObject's (FIX.794), the run closing on it as before;
##   hidden   a hidden door of rock or a lichen curtain (the record's `cover`): it reads as its barrier until found, its cover the
##            WayObject's (FIX.794); the run closes on it.
##   arch     a doorway the room's words stand on the side (an archway, a portcullis: doorway_on()): the doorway is the opening, so
##            nothing more is built and the run closes in to it as to a gate's posts; in a barrier of growth the archway itself is
##            grown of the barrier's green (the bake's arch kind "growth", the archway prop's look "growth": the user, 2026-10-25, at 4590);
##   portal   a way into a space (EdgeRules.portal_way(): a Portal's way in, a room of another space or frame): its entrance owns the side;
##            nothing of an opening, the run keeping ACCENT_GAP off it as before.
##
## Every opening keeps the way clear (clear(): GrowthBarrier.exit_gap(), 2.6 to 3.2 wide, the one width for every kind) and the run
## either side closes in to its flanks (run_gap()), so the opening is the only gap in the side, not a hole of eleven units in a low
## row. Natural openings (cleft, ford) are never mirror images and stand nothing upright on a line. Only the land's path
## (a room the land holds); the bands' path keeps its gaps (package 11 draws every edge once).

## The openings built here (plan() lays pieces for them); "gap" is GrowthBarrier's, "door" and "hidden" RoomDoors'.
const BUILT: Array[String] = ["gate", "gateway", "stile", "cleft", "ford"]
## The openings that are natural: never mirror images, nothing upright on a line.
const NATURAL: Array[String] = ["cleft", "ford"]
## How far past the clear way's edge the run's pieces keep their middles (run_gap()): the flanks stand in it.
const FLANK_ROOM: float = 1.7
## How much taller than the run's tallest piece the flanks of a gate, a gateway, a stile and a cleft stand at least.
const FLANK_RISE: float = 0.4
## The least distance of a piece's foot from the cell line (borders_smoke's `off line`).
const OFF_LINE: float = 1.1
## How tall a stepping stone or a step stands at most: it is walked over.
const STEP_HIGH: float = 0.35


## EdgeRules.kind_of() of side `side` of room `id` (of terrain `terrain`, PlaceFloor.terrain_of()) whose barrier is `barrier`, from the map alone:
## the room the way leads to says whether it crosses water, the door its class. What the land's border builds (RoomBorders.opening_of())
## and what the census counts (tools/openings_census.gd).
static func opening_at(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, barrier: String, terrain: String) -> String:
	if catalogue == null or not catalogue.rooms.has(id):
		return EdgeRules.kind_of(barrier, false, "")
	var far: String = RoomWays.far_end(catalogue, id, MapPresentation.SIDES[side])
	var water: bool = not far.is_empty() and catalogue.rooms.has(far) and EdgeRules.crosses_water(terrain, PlaceFloor.terrain_of(catalogue, far))
	return EdgeRules.kind_of(barrier, water, door_class(catalogue, overlay, id, side), EdgeRules.portal_way(catalogue, id, side),
		doorway_on(catalogue, overlay, id, side))

## Whether the room's words stand a doorway (RoomProps.DOORWAY_KINDS: an archway, a portcullis) on side `side` of room `id` as its way
## through (a prop named "kind@side", MapOverlay.opening_on()): the doorway owns the side's opening (EdgeRules.kind_of() "arch").
## Asked of both rooms of the edge (the room the way leads to, its side back), so both rooms' halves of the side agree: the archway
## of 4590's hedge is Old East Road's (3425 south) as well.
static func doorway_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if overlay == null or catalogue == null:
		return false
	var direction: String = MapPresentation.SIDES[side]
	if _doorway_named(catalogue, overlay, id, direction):
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	return not far.is_empty() and far != id and catalogue.rooms.has(far) \
		and _doorway_named(catalogue, overlay, far, str(PathRules.OPPOSITE.get(direction, "")))

static func _doorway_named(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	var opening: Dictionary = overlay.opening_on(catalogue, id, direction)
	return not opening.is_empty() and not bool(opening["dropped"])

## What a door on side `side` of room `id` is for the openings: "" no door, "hidden" a hidden door that is natural cover (the baked door's
## `cover`), else "door". From the baked record, as both rooms read it.
static func door_class(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var door: Dictionary = EdgeWays.door_on(catalogue, overlay, id, side)
	if door.is_empty():
		return ""
	return "hidden" if not str(door.get("cover", "")).is_empty() else "door"

## The clear way of an opening on the edge `key` about the side's middle: the one width (GrowthBarrier.exit_gap()), wider where a
## road or a trail `road` wide (road_on()) goes through, by ROAD_MARGIN either side.
const ROAD_MARGIN: float = 0.3
static func clear(key: String, road: float = 0.0) -> Vector2:
	var gap: Vector2 = GrowthBarrier.exit_gap(key)
	var half: float = maxf(gap.y, road * 0.5 + ROAD_MARGIN)
	return Vector2(-half, half)

## How wide the road or trail through side `side` of room `id` is (GroundModel.room_ground()'s widths), 0 for none.
static func road_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> float:
	if catalogue == null or overlay == null or not catalogue.rooms.has(id):
		return 0.0
	var widths: Color = GroundModel.room_ground(catalogue, overlay.data, id)[2]
	var width: float = widths[side]
	return width if width > 0.0 else 0.0

## How far from the side's middle a run's piece keeps its middle on a side opening as `kind` (the run closes in to the flanks), or
## `fallback` (RoomBorders.ACCENT_GAP) where the opening builds nothing of its own.
## A hidden door's screen stands across the gap, so the run closes on it nearer (SCREEN_ROOM).
const SCREEN_ROOM: float = 0.8
static func run_gap(kind: String, key: String, fallback: float, road: float = 0.0) -> float:
	if kind == "hidden":
		return clear(key, road).y + SCREEN_ROOM
	if not kind in BUILT and kind != "arch":
		return fallback
	return clear(key, road).y + FLANK_ROOM

## The pieces of an opening of `kind` on the edge `key`, the run's tallest piece `run_tall`, as data in the side's frame: "along" the
## side from its middle (the same way in both rooms), "in" from the cell line toward the room, "piece" a kit piece (NatureKit) or a
## made one ("post", "gate"), "tall" its height, "yaw" its turn, "tilt" its lean (radians: the top toward +along, and toward the room), "role"
## (flank, post, leaf, step, scree, reed), "flat" a stone lying (stood on its foot, not tipped). Seeded by the edge, so both rooms lay
## the same. Empty for the kinds built elsewhere.
static func plan(kind: String, key: String, run_tall: float, road: float = 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not kind in BUILT:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":opening:" + kind).hash()
	var way: Vector2 = clear(key, road)
	var flank: float = run_tall + FLANK_RISE
	match kind:
		"gate":
			# timber posts at the clear way's edges, the gate hung on the +along post standing open into the room, the hedge's own
			# bushes either side taller than its run
			var at: float = rng.randf_range(1.8, 2.3)
			for s: float in [-1.0, 1.0]:
				out.append(_piece("post", "post", s * (way.y + 0.13), at, flank + rng.randf_range(0.1, 0.3), 0.0, Vector2.ZERO))
				out.append(_piece("bush_large", "flank", s * (way.y + rng.randf_range(0.9, 1.3)), at + rng.randf_range(-0.3, 0.4),
					flank + rng.randf_range(0.0, 0.4), rng.randf_range(0.0, TAU), Vector2.ZERO))
			out.append(_piece("gate", "leaf", way.y, at, 1.3, rng.randf_range(0.95, 1.35), Vector2.ZERO))
		"gateway":
			var at: float = rng.randf_range(1.6, 2.1)
			for s: float in [-1.0, 1.0]:
				out.append(_piece("post", "post", s * (way.y + 0.15), at, flank + rng.randf_range(0.2, 0.45), 0.0,
					Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))))
				var stone := _piece("rock_flat", "scree", s * (way.y + 0.15 + rng.randf_range(0.05, 0.35)), at + rng.randf_range(0.3, 0.6),
					rng.randf_range(0.2, 0.3), rng.randf_range(0.0, TAU), Vector2.ZERO)
				stone["flat"] = true
				out.append(stone)
		"stile":
			var at: float = rng.randf_range(1.7, 2.2)
			for s: float in [-1.0, 1.0]:
				out.append(_piece("rock_tall", "flank", s * (way.y + 0.35), at + rng.randf_range(-0.15, 0.15), flank + rng.randf_range(0.3, 0.7),
					rng.randf_range(0.0, TAU), Vector2(s * rng.randf_range(0.02, 0.07), rng.randf_range(-0.04, 0.04))))
			var step := _piece("rock_flat", "step", rng.randf_range(-0.4, 0.4), at, rng.randf_range(0.22, 0.3), rng.randf_range(0.0, TAU), Vector2.ZERO)
			step["flat"] = true
			out.append(step)
		"cleft":
			# two tall rocks, one bigger than the other, each leaning in over the way, standing at their own depths, scree at their feet
			var big: float = -1.0 if rng.randf() < 0.5 else 1.0
			for s: float in [-1.0, 1.0]:
				var tall: float = flank + (rng.randf_range(0.9, 1.5) if s == big else rng.randf_range(0.3, 0.7))
				var piece: String = "rock_tall" if s == big else ("outcrop" if rng.randf() < 0.5 else "outcrop_b")
				out.append(_piece(piece, "flank", s * (way.y + rng.randf_range(0.8, 1.3)), rng.randf_range(1.6, 2.8), tall,
					rng.randf_range(0.0, TAU), Vector2(-s * rng.randf_range(0.08, 0.2), rng.randf_range(-0.08, 0.08))))
				for i: int in range(rng.randi_range(2, 3)):
					var stone := _piece("cobble_b" if rng.randf() < 0.5 else "rock", "scree", s * (way.y + rng.randf_range(0.1, 0.9)),
						rng.randf_range(1.2, 3.2), rng.randf_range(0.2, 0.5), rng.randf_range(0.0, TAU), Vector2.ZERO)
					stone["flat"] = true
					out.append(stone)
		"ford":
			# stepping stones wandering from the room's floor to the bank, a little off a line, reeds either side of the way
			var count: int = rng.randi_range(4, 6)
			var along: float = rng.randf_range(-0.4, 0.4)
			for i: int in range(count):
				along = clampf(along + rng.randf_range(-0.45, 0.45), way.x + 0.5, way.y - 0.5)
				var depth: float = lerpf(4.6, OFF_LINE + 0.1, float(i) / float(count - 1)) + rng.randf_range(-0.2, 0.2)
				var stone := _piece("rock_flat", "step", along, maxf(depth, OFF_LINE), rng.randf_range(0.14, 0.26), rng.randf_range(0.0, TAU),
					Vector2.ZERO)
				stone["flat"] = true
				out.append(stone)
			for s: float in [-1.0, 1.0]:
				for i: int in range(rng.randi_range(2, 3)):
					out.append(_piece("reed", "reed", s * (way.y + rng.randf_range(0.3, 1.6)), rng.randf_range(OFF_LINE + 0.2, 3.0),
						rng.randf_range(0.8, 1.3), rng.randf_range(0.0, TAU), Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))))
	return out

static func _piece(piece: String, role: String, along: float, depth: float, tall: float, yaw: float, tilt: Vector2) -> Dictionary:
	return {"piece": piece, "role": role, "along": along, "in": maxf(depth, OFF_LINE), "tall": tall, "yaw": yaw, "tilt": tilt, "flat": false}

## The colour of a gate's and its posts' timber (RoomDoors.GATE_TIMBER).
const TIMBER := RoomDoors.GATE_TIMBER

## A made piece's mesh ("post": one unit tall, 0.26 thick, standing on the origin; "gate": WayObject.gate_mesh(), hinged at its
## origin and reaching along -X, `width` across), made once and shared, in the timber's material, so a batch draws it as a kit piece.
static func made_mesh(piece: String, width: float = 2.8) -> Mesh:
	var key: String = "barrier_opening:%s:%.1f" % [piece, width]
	return MaterialLibrary.shapes().built(key, func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(MaterialLibrary.standard(TIMBER))
		if piece == "post":
			GpuReadback.append(tool, BoxMesh.new(), 0, Transform3D(Basis.from_scale(Vector3(0.26, 1.0, 0.26)), Vector3(0.0, 0.5, 0.0)))
		else:
			GpuReadback.append(tool, WayObject.gate_mesh(width, 1.2), 0, Transform3D.IDENTITY)
		tool.generate_normals()
		return GpuReadback.made(tool))

## The kit pieces an opening's plan may stand (plan()): looked up on the main thread into its site (opening_site()).
const KIT_PIECES: Array[String] = ["bush_large", "rock_tall", "rock_flat", "outcrop", "outcrop_b", "cobble_b", "rock", "reed"]

## What an opening of `kind` on the side of `site` (a natural or a built run's, RoomBorders.build_land_border()) reads of the room,
## taken on the main thread (FEAT.91 package 13's BorderSite): the kind, the road through it (road_on()), the run's tallest piece,
## the run's gap (run_gap(): the run closes in to the flanks), and every mesh and kit size its plan may ask for, the made post and
## gate among them (made_mesh()). plan_site() then reads the site alone, on RoomPlans' worker or on the main thread.
static func opening_site(view: MapRoomView, site: BorderSite, kind: String) -> void:
	site.opened = kind
	site.road = road_on(view._catalogue, view._overlay, view.id, site.side)
	site.run_tall = (site.spec["tall"] as Vector2).y if site.spec.has("tall") else 0.0
	site.gap = run_gap(kind, site.key, site.gap, site.road)
	if not kind in BUILT:
		return
	var way: Vector2 = clear(site.key, site.road)
	site.meshes["opening:post"] = made_mesh("post")
	site.meshes["opening:gate"] = made_mesh("gate", 2.0 * way.y - 0.1)
	for name: String in KIT_PIECES:
		if not site.meshes.has(name):
			site.meshes[name] = NatureKit.mesh(name)
			site.sizes[name] = [NatureKit.height_of(name), NatureKit.radius_of(name)]

## Plans the opening of `site` (opening_site()) into its pieces (BorderSite.add()), in the room's frame (RoomBorders.border_holder()):
## each piece of plan() of the stretch the side's piece covers, through Placement on the slope (only the stones and the reeds lean
## with it; the posts, the gate and the flanks stand as planned), none on what the room keeps clear or on a face, as a border piece
## of accent "opening_<kind>" (rock as land where it is rock). Reads the site alone. How many stood (not counted in the run's).
static func plan_site(site: BorderSite) -> int:
	var kind: String = site.opened
	var plan_of: Array[Dictionary] = plan(kind, site.key, site.run_tall, site.road)
	if plan_of.is_empty():
		return 0
	var normal: Vector3 = site.normal
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along_dir: Vector3 = tangent * (tangent.x + tangent.z)
	var inward: Vector3 = -normal
	var node := Node3D.new()
	var stood: int = 0
	for piece: Dictionary in plan_of:
		var along: float = piece["along"]
		if along < site.cover.x or along > site.cover.y:
			continue
		var name: String = piece["piece"]
		var made: bool = name in ["post", "gate"]
		var mesh: Mesh = site.mesh("opening:" + name if made else name)
		if mesh == null:
			continue
		var tall: float = piece["tall"]
		var tilt: Vector2 = piece["tilt"]
		RoomBorders.scratch(node)
		var basis := Basis.IDENTITY
		if name == "gate":
			# hinged at the +along post, standing open: its far stile swung from across the way (yaw 0) into the room by `yaw`
			var turn: float = float(piece["yaw"])
			var reach: Vector3 = (-along_dir * cos(turn) + inward * sin(turn)).normalized()
			var x_axis: Vector3 = -reach
			basis = Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
		elif made:
			basis = Basis.from_scale(Vector3(1.0, tall, 1.0))
		else:
			var s: float = site.scale_for(name, tall)
			# the top leaning tilt.x toward +along and tilt.y toward the room
			basis = Basis(Vector3.UP.cross(along_dir), tilt.x) * Basis(Vector3.UP.cross(inward), tilt.y) \
				* Basis(Vector3.UP, float(piece["yaw"])) * Basis.from_scale(Vector3.ONE * s)
		node.basis = basis
		node.position = site.line + along_dir * along + inward * float(piece["in"])
		var radius: float = 0.3 if made else site.radius_of(name) * site.scale_for(name, tall)
		if site.in_kept_clear(node.position, radius + RoomBorders.ACCENT_CLEAR) or RoomBorders.on_a_face(site.ground, node.position):
			continue
		var role: String = piece["role"]
		var sink: float = -0.2 if made else (-0.3 * tall if bool(piece["flat"]) else -0.15 * tall)
		var where: Placement.Spot = Placement.spot(site.ground, Vector2.INF, sink)
		where.lean = role in ["scree", "step", "reed"]
		Placement.place(node, where, Placement.Footing.SLOPE)
		var rock: bool = role in ["flank", "scree"] and kind in ["cleft", "stile"]
		var tone: Color = RoomBorders.bank_tone_of(site.wet, site.key, stood) if kind in ["cleft", "stile"] and not made else Color.WHITE
		RoomBorders._lay(site, node, mesh, RoomBorders.WHITE_SHADE if made else int(absi(site.key.hash()) + stood) % site.shades,
			tone, "opening_" + kind, false, rock)
		stood += 1
	node.free()
	return stood
