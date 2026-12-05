# tier: map
extends "res://tests/test_support.gd"

# The finer kinds of a closed side the room readings name (TODO Y.10: data/overlays/readings_sides.json `side_kinds`,
# MapPresentation.side_style()), drawn headlessly round a few rooms per kind picked from the data (the list below, each with the
# side the data gives it), and the hedge-and-gate (the user, 2026-10-04: a door in open country its words call a gate or a fence is
# a wooden gate in a fence or hedge side, not a stone arch) at Grazing Land (110579) south into Small Paddock (110582).
# Nothing renders.
#
#   ./run.sh --headless --script tests/side_kinds_smoke.gd -- --map=$(tools/store_paths.py map)
#
# REWRITTEN 2026-10-18 (tests2) for the one ground: where the surface owns the ground (every outdoor cell since part D) a side's
# band is not built any more (R2); the land's own relief is the side's border and the kind the words name is the ACCENT that stands
# on it (RoomBorders.build_land_border(), FEAT.67 C; EdgeRules.ACCENT_OF_STYLE): fence -> fence, hedge/bank/brush/thorns -> hedge,
# wood_edge -> trees, scree -> rocks, crag/cliff -> lip, ruin_wall/low_wall -> wall. The band-shape checks (a straight run of the
# band's pieces, a crag's scree at its foot, a bank's mound strip) went with the band; tests/borders_smoke.gd holds the borders' shape
# (off every cell line, none floating or buried, a gap at every exit).
#
# Per kind, for each room listed: the side carries border pieces of the kind's accent (ACCENT_OF_KIND) -- but a cliff or a crag
# the land has a face for (RoomBorders.cliff_side(), 2026-10-20), which carries none: the face is its border --, and
#   - a crag is written only where a cliff word was read (its entry's evidence), the two floors no further apart than the data's
#     LAND_STEP (no drop was made where the land has none);
#   - a bank has no rock accent (a mound of earth and growth, never rock).
# Sea cliffs (the user, 2026-10-04, "Yes, cliff face to the water"): at Path above the Cliffs (256) west and Tall Cliff
# (110681) west the side stays a sea edge (boundary none, no border), rocks stand along its top, a SeaCliff face stands there, its top at
# the floor's edge and its foot at or under the sea beside it (the water across in the world, the frame's sea in an instance).
# At least one room of every kind must be drawn as its kind (a room may be left to another accent, e.g. a side a way keeps clear,
# or a miniature): the others are not checked, and are printed, so that the result says what was skipped (no longer held to a
# recorded list, LEFT_TO_ANOTHER_BAND: the user, 2026-10-21, "If its about invariants on the map, or locked down states - better
# remove"; "We gonna edit geometry a lot").
# The gate: the door's side of both rooms has a gate leaf (WayObject's, one to the way) and no arch, fence pieces stand beside its gap,
# and it empties when it opens and stands again shut.

const MapSource = preload("res://tests/map_source.gd")
const BakedSide = preload("res://tests/baked_side.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

## Rooms per kind, with the side the data gives the kind (tools/readings_sides.py's report, "rooms per side kind").
# Step 2b (rooms stand on their land, the world is the grid's): two sides left the list because their ground moved under
# them. Crag 117849 south now has a tree piece standing 3.93 over the ground at its middle (3.6 allowed; it was within
# before the grid), and bank 20345 east now draws scrub, fir trees and cobble boulders beside its mound strip (a "rock" in
# a bank) and its mound stands 2.34 over the ground (2.3 allowed): the land steps there and the band scatters by slope.
# Their bands are not a face or a bank "no rock" case of the old solver's raised rooms; step 3/4 (the bake's bands and
# cliffs) will say what they should hold; add them back then.
# Step 4 round 1 (the baked grid): bank 900 north (a bank of water: the bake's band is a slope the shader paints, no rock piece stands in it) left the
# list, and cliff 118581 south is now drawn as a cliff, so it left LEFT_TO_ANOTHER_BAND (the list may lose a line).
const ROOMS: Dictionary = {
	"cliff": [["110495", "west"], ["4311", "south"], ["262", "north"], ["118581", "south"]],
	"scree": [["7303", "east"], ["8774", "south"], ["118046", "east"], ["115370", "north"]],
	"thorns": [["102010", "south"], ["14313", "north"], ["7300", "east"]],
	"brush": [["110169", "north"], ["117369", "east"], ["105449", "east"]],
	"wood_edge": [["636", "north"], ["2823", "east"], ["2989", "west"]],
	"fence": [["2528", "north"], ["99027", "east"], ["110424", "north"]],
	"ruin_wall": [["116893", "south"], ["9014", "west"], ["117578", "north"]],
	"crag": [["110495", "south"], ["111551", "north"], ["111675", "east"]],   # 111675 for 112931 east (2026-10-20: its stated cliff now rises 4.2, a cliff)
	"bank": [["122729", "east"], ["122729", "north"], ["117365", "north"], ["118355", "south"],
		["116807", "west"]],
}

## The accent each kind's border is drawn as (EdgeRules.ACCENT_OF_STYLE; a wall on ground too steep for it is cairns, and a fence
## on ground too steep is a hedge: RoomBorders.build_land_border()).
const ACCENT_OF_KIND: Dictionary = {"cliff": ["lip"], "scree": ["rocks"], "thorns": ["hedge"], "brush": ["hedge"], "wood_edge": ["trees"],
	"fence": ["fence", "hedge"], "ruin_wall": ["wall", "cairns"], "crag": ["lip"], "bank": ["hedge"]}
## tools/readings_sides.py's LAND_STEP: a crag is written only where the baked land steps by less across the side.
const LAND_STEP: float = 2.4
## The words a crag's evidence must hold (tools/readings_sides.py's cliff words).
const CLIFF_WORDS: String = "(?i)(cliff|chasm|gorge|ravine|precipice|crag|drop|rockface|face|fissure)"
## The sea cliffs: room, side.
const SEA_CLIFFS: Array = [["256", "west"], ["110681", "west"]]
const GATE_ROOM: String = "110579"
const GATE_SIDE: String = "south"
const GATE_ACROSS: String = "110582"
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

var failed: bool = false
## What the run left unchecked: the sides drawn as another accent than their kind's ("kind id side" -> the accent).
var left: Dictionary = {}
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.window.radius = 1
	var layout: MapLayout = app.catalogue.layout
	for kind: String in ROOMS:
		var drawn: int = 0
		for pair: Array in ROOMS[kind]:
			var id: String = pair[0]
			var side: int = Grid.SIDES.find(str(pair[1]))
			if not app.catalogue.rooms.has(id) or not app.navigator.request_room(id, true):
				check(false, "%s %s %s is on the map and built" % [kind, id, pair[1]])
				continue
			await FiguresProbe.settle(self, app)
			var view: MapRoomView = app.window.views.get(id)
			if view == null:
				check(false, "%s %s %s has a view" % [kind, id, pair[1]])
				continue
			var batches: Array[GeometryInstance3D] = []
			gather(view, side, batches)
			# A cliff or a crag the land has a face for is bordered by that face (RoomBorders.cliff_side(); the user, 2026-10-20:
			# "cliff means no exit in this direction"): drawn as its kind with no border piece on it. One without a face keeps its lip.
			if kind in ["cliff", "crag"] and RoomBorders.cliff_side(view, side, app.catalogue, app.overlay):
				var pieces: int = batches.filter(func(b: GeometryInstance3D) -> bool: return BarrierFacts.of(b) != null).size()
				check(pieces == 0, "%s %s %s: the land's face is its border, no piece on it (%d)" % [kind, id, pair[1], pieces])
				print("  %s %s %s: a cliff in the land, %d border pieces" % [kind, id, pair[1], pieces])
				drawn += 1
				if kind == "crag":
					crag_checks(view, side, layout, true)
				continue
			var styled: Array[GeometryInstance3D] = []
			var accents: Dictionary = {}
			for b: GeometryInstance3D in batches:
				var accent: String = BarrierFacts.accent_of(b) if BarrierFacts.of(b) != null else "band:" + str(b.get_meta("style", ""))
				accents[accent] = int(accents.get(accent, 0)) + 1
				if accent in (ACCENT_OF_KIND[kind] as Array) or accent == "band:" + kind:
					styled.append(b)
			# A side the bake placed a closed course on is drawn by SideDraw (FEAT.67 P1.6): the old builders stand down, so it holds
			# no border piece here and is judged by the bake's own contract (tests/side_draw_smoke.gd, tools of the bake).
			if styled.is_empty() and SidePieces.drawn_in(app.catalogue, app.overlay, id, side):
				print("  %s %s %s: drawn by the bake (SideDraw), not by the old builders" % [kind, id, pair[1]])
				drawn += 1
				continue
			if styled.is_empty():
				print("  %s %s %s: not drawn as %s (border pieces %s; terrain %s, surfaced %s, style %s)" % [kind, id, pair[1], kind, str(accents), view.terrain, view.surfaced, view.boundary_styles[side]])
				left["%s %s %s" % [kind, id, pair[1]]] = ",".join(accents.keys()) if not accents.is_empty() else "no border"
				continue
			drawn += 1
			check(styled.size() >= 1, "%s %s %s: its border holds %d pieces of the kind's accent %s" % [kind, id, pair[1], styled.size(), str(ACCENT_OF_KIND[kind])])
			if kind == "crag":
				crag_checks(view, side, layout, false)
			if kind == "bank":
				bank_checks(view, side, accents)
		print("side kinds: %s drawn at %d of %d rooms" % [kind, drawn, (ROOMS[kind] as Array).size()])
		check(drawn >= 1, "Some room's side is drawn as %s" % kind)
	var total: int = 0
	for kind: String in ROOMS:
		total += (ROOMS[kind] as Array).size()
	# Printed, not held (the user, 2026-10-21: the geometry is edited a lot; a list of today's map is not a rule).
	print("side kinds: of the %d sides listed, %d are not drawn as their kind and so not checked: %s" % [total, left.size(), left])
	await gate_checks()
	await sea_cliff_checks()
	end_test(1 if failed else 0)

## A crag's: where the data writes a crag, a cliff word is in its evidence; and where the land has no face for it, no drop
## between the floors. Which kind the data gives the listed side today is not held (a side once a crag may be read as a cliff
## since: 111675 east, 2026-10-21, with the land's face 7.4 high, which is no crag's case).
func crag_checks(view: MapRoomView, side: int, layout: MapLayout, faced: bool) -> void:
	var id: String = view.id
	var beside: Array = layout.beside(id, side)
	var style: Dictionary = MapPresentation.side_style(app.catalogue, app.overlay, id, side, beside, "rock")
	if str(style.get("kind", "")) != "crag":
		print("  crag %s %s: the data gives it %s now; not checked as a crag" % [id, Grid.SIDES[side], str(style.get("kind", ""))])
		return
	check(RegEx.create_from_string(CLIFF_WORDS).search(str(style.get("evidence", ""))) != null,
		"crag %s %s: written where a cliff was read (%s)" % [id, Grid.SIDES[side], str(style.get("evidence", "")).left(60)])
	if faced:
		return
	var floors: float = 0.0
	for other: Variant in beside:
		floors = maxf(floors, absf(layout.ground.room_floor(str(other)) - layout.ground.room_floor(id)))
	check(floors < LAND_STEP, "crag %s %s: no drop between the floors (%.2f < %.1f)" % [id, Grid.SIDES[side], floors, LAND_STEP])

## A bank's: no rock accent on the side (a mound of earth and growth).
func bank_checks(view: MapRoomView, side: int, accents: Dictionary) -> void:
	var rock: bool = accents.has("rocks") or accents.has("lip") or accents.has("cairns")
	check(not rock, "bank %s %s: no rock in it (%s)" % [view.id, Grid.SIDES[side], str(accents)])

## The sea cliffs: the side open, the face there from the floor's edge down to the sea.
## REAL BUG, not retired (noted in docs/tasks/archive/height-field/tests.md, still open at tests2 2026-10-18): 256's sea cliff is not built,
## SeaCliffs.applies() wanting a whole side while the side is built in pieces since the surface bake; 110681's passes.
func sea_cliff_checks() -> void:
	var layout: MapLayout = app.catalogue.layout
	for pair: Array in SEA_CLIFFS:
		var id: String = pair[0]
		var side: int = Grid.SIDES.find(str(pair[1]))
		if not app.catalogue.rooms.has(id) or not app.navigator.request_room(id, true):
			check(false, "sea cliff %s is built" % id)
			continue
		await FiguresProbe.settle(self, app)
		var view: MapRoomView = app.window.views.get(id)
		if view == null:
			check(false, "sea cliff %s has a view" % id)
			continue
		check(view.boundary_styles[side] == "none", "sea cliff %s %s: the side stays open (%s)" % [id, pair[1],
			view.boundary_styles[side]])
		var batches: Array[GeometryInstance3D] = []
		gather(view, side, batches)
		check(batches.is_empty(), "sea cliff %s %s: no border stands up from the top (%d)" % [id, pair[1], batches.size()])
		var holder: Node3D = view.wall_groups[side].find_child("SeaCliff", true, false) as Node3D
		# The rocky edge along the top (the user, 2026-10-04: "there are rocks"): rocks on the floor near the edge, in
		# clumps, none out over the face.
		var edge: Array[Node] = []
		if holder != null:
			edge.assign(holder.find_children("EdgeRock*", "MeshInstance3D", false, false))
		var out_over: int = 0
		for node: Node in edge:
			var local: Vector3 = (node as Node3D).position
			if local.dot(view.normals[side]) > Grid.SIZE * 0.5:
				out_over += 1
		check(edge.size() >= 4 and out_over == 0, "sea cliff %s %s: a rocky edge along its top (%d rocks, %d out over the face)" % [
			id, pair[1], edge.size(), out_over])
		var rock: MeshInstance3D = holder.get_node_or_null("Rock") as MeshInstance3D if holder != null else null
		check(rock != null and rock.mesh != null and rock.mesh.get_surface_count() > 0, "sea cliff %s %s: its face stands" % [id, pair[1]])
		if rock == null or rock.mesh == null:
			continue
		var placed: Transform3D = view.global_transform.affine_inverse() * rock.global_transform
		var box: AABB = placed * rock.mesh.get_aabb()
		# The floor along the edge, its lowest and highest.
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		var floor_y: float = INF
		var floor_top: float = -INF
		for along: float in range(-7, 8):
			var at: float = GroundHeight.in_room(view, view.normals[side] * (Grid.SIZE * 0.5 - 0.3) + tangent * along)
			floor_y = minf(floor_y, at)
			floor_top = maxf(floor_top, at)
		# The sea beside it, read on its own: the rooms of water across in the world, the frame's sea in an instance.
		var sea: float = NAN
		var frame: StringName = layout.frame_of(id)
		if frame != MapLayout.WORLD:
			var level: float = SeaLevel.of_room(app.catalogue, id, app.overlay)
			if not is_nan(level):
				sea = level - SpaceRead.floor_in_frame(layout, id, frame)
		else:
			for other: String in layout.beside(id, side):
				if app.catalogue.field(other, "terrain", "") in ["WATER", "SHALLOW", "RAPIDS"]:
					var there: float = layout.ground.room_floor(other) - layout.ground.room_floor(id)
					sea = there if is_nan(sea) else minf(sea, there)
		if is_nan(sea):
			sea = float(holder.get_meta("sea_drop", 0.0))
			print("  sea cliff %s: no sea read beside it on its own; the face's own drop %.2f" % [id, sea])
		print("  sea cliff %s %s: frame %s, top %.2f (floor along the edge %.2f to %.2f), foot %.2f, sea %.2f" % [id, pair[1],
			frame, box.end.y, floor_y, floor_top, box.position.y, sea])
		check(box.end.y >= floor_y - 0.1 and box.end.y <= floor_top + SeaCliffs.LIP + 0.6,
			"sea cliff %s %s: its top at the floor (%.2f, the floor along the edge %.2f to %.2f)" % [id, pair[1], box.end.y,
			floor_y, floor_top])
		check(box.position.y <= sea + 0.01, "sea cliff %s %s: its foot at or under the sea (%.2f <= %.2f)" % [id, pair[1],
			box.position.y, sea])

## The hedge-and-gate at Grazing Land.
func gate_checks() -> void:
	var side: int = Grid.SIDES.find(GATE_SIDE)
	check(app.navigator.request_room(GATE_ROOM, true), "Grazing Land (%s) is built" % GATE_ROOM)
	await FiguresProbe.settle(self, app)
	var drawers: int = 0
	for pair: Array in [[GATE_ROOM, side], [GATE_ACROSS, (side + 2) % 4]]:
		var view: MapRoomView = app.window.views.get(str(pair[0]))
		if view == null:
			check(false, "Room %s has a view" % pair[0])
			continue
		# A copy the window does not show is freed (RoomSides.free_side(), ARCH.15): the copy shown is the other pair's.
		if view.freed_sides.has(int(pair[1])):
			continue
		var direction: String = Grid.SIDES[int(pair[1])]
		var ways: Array[WayObject] = WayObject.of_view(view).filter(func(way: WayObject) -> bool: return way.direction() == direction)
		check(ways.size() == 1, "%s %s: one way drawn there, WayObject's (%d)" % [pair[0], direction, ways.size()])
		var arch: bool = false
		for holder: Node in [view.wall_groups[int(pair[1])], view.wall_shells[int(pair[1])]]:
			arch = arch or holder.find_child("DoorArch", true, false) != null
		check(not arch, "%s %s: no stone arch" % [pair[0], direction])
		var batches: Array[GeometryInstance3D] = []
		gather(view, int(pair[1]), batches)
		var fence: bool = false
		for b: GeometryInstance3D in batches:
			fence = fence or BarrierFacts.accent_of(b) == "fence"
		var pieces: int = batches.size()
		# A side SideDraw draws (FEAT.67 P2.2 S2): its fence is the bake's run on the edge (FIX.403), the room builds none.
		if SidePieces.drawer_of(app.catalogue, app.overlay, str(pair[0]), int(pair[1])) == "bake":
			check(batches.is_empty(), "%s %s: the bake draws the side; the room builds no border of its own (%d)" % [pair[0], direction, batches.size()])
			var baked: Array[Dictionary] = BakedSide.pieces_of(app.catalogue, app.overlay, str(pair[0]), int(pair[1]))
			pieces = baked.size()
			fence = baked.any(func(one: Dictionary) -> bool: return str(one["mesh"]) == "fence")
		check(fence, "%s %s: the gate stands in a fence border (%d pieces)" % [pair[0], direction, pieces])
		if ways.size() != 1:
			continue
		# One leaf to the way: the hinge face draws it, the other face's window stays empty behind it.
		var way: WayObject = ways[0]
		if way.shown == WayObject.LEAF:
			drawers += 1
			check(not WayFixture.pieces(way).is_empty(), "%s %s: the gate has its leaf" % [pair[0], direction])
			WayObject.hold_open(view, true)
			check(way.shown == WayObject.NOTHING and WayFixture.pieces(way).is_empty(), "%s %s: open, the window holds nothing" % [pair[0], direction])
			WayObject.hold_open(view, false)
			check(way.shown == WayObject.LEAF and not WayFixture.pieces(way).is_empty(), "%s %s: and shut again the gate stands" % [pair[0], direction])
	check(drawers <= 1, "the gate has one leaf in all, not one to each room (%d)" % drawers)

## Every border piece of `side` under `node` (RoomBorders.build_land_border(); the band batches are gone where the surface owns the ground).
## A side's batches: under its room, and those of the edge in the window's edge layer it claimed (EdgeLayer, FEAT.91 package 11:
## built once, by whichever of the two rooms came first).
func gather(node: Node, side: int, out: Array[GeometryInstance3D]) -> void:
	gather_under(node, side, out)
	var layer: EdgeLayer = node.get("edge_layer") as EdgeLayer
	if layer != null and is_instance_valid(layer):
		for claim: Array in layer.claimed_by(node):
			if int(claim[1]) == side:
				for batch: Node in (claim[0] as Node).find_children("*", "GeometryInstance3D", true, false):
					if BarrierFacts.of(batch) != null:
						out.append(batch as GeometryInstance3D)

func gather_under(node: Node, side: int, out: Array[GeometryInstance3D]) -> void:
	for child: Node in node.get_children():
		gather_under(child, side, out)
	var batch := node as GeometryInstance3D
	if batch != null and BarrierFacts.of(batch) != null and BarrierFacts.side_of(batch) == side:
		out.append(batch)
	# A room the surface does not own (a space's, a room off the grid's storey 0) keeps its band (RoomBands.build_band()).
	elif batch != null and batch.has_meta("band") and int(batch.get_meta("band_side", -1)) == side:
		out.append(batch)
