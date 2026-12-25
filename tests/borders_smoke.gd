# tier: map timeout=1200
extends "res://tests/test_support.gd"

# Room borders (FEAT.67): round each of the user's places the window draws, every room view the land holds is checked:
#
#   bordered   every side with no exit is bordered: by the land (surface.json `borders`, a ridge, step, bank, gully or stream bed,
#              or a drop, water, a town, a feature, a place sharing its cell), by a cliff's face (RoomBorders.cliff_side(), standing
#              no piece), by a hand's "none" (MapPresentation.hand_none(), no piece either) or by an accent piece of its own
#              (RoomBorders.build_land_border());
#   gap        every side a way leaves by has its gap: no accent piece within the least clear way of its middle (GAP: half of
#              GrowthBarrier.EXIT_GAP's least, the one width of every opening, BarrierOpening.clear(); a wall's or a fence's with a door
#              in it: within RoomBorders.RUN_DOOR_GAP); a ford's stepping stones and a stile's step lie in the way, walked over
#              (BarrierOpening, FEAT.91 package 18; tests/barrier_openings_smoke.gd holds them low);
#   off line   no accent piece's middle within LINE of a cell line of its room;
#   on ground  every accent piece where its footing says (SLOPE on at() plus its lift, LEVEL on the highest ground under it less the sink).
#
#   ./run.sh --headless --script tests/borders_smoke.gd -- --map=/path/to/adra.xml

const MapSource = preload("res://tests/map_source.gd")

## The user's places: 8209 High Pass, 114495 Road to the Grey Havens, a town (11602 Outside the South Gate of Tharbad), a forest
## (114296 Densely Forested Corner), a swamp (12407 Marshy Ground).
const PLACES: Array[String] = ["8209", "114495", "11602", "114296", "12407", "11597"]
const TOLERANCE: float = 0.05
const GAP: float = GrowthBarrier.EXIT_GAP.x * 0.5 - TOLERANCE
## The openings whose pieces lie in the way, walked over.
const WALKED: Array[String] = ["opening_ford", "opening_stile"]
const LINE: float = 1.0
## The codes of surface.json `borders` that border a side by the land or by what is there (an exit's X is not one).
const BORDERED: String = "RSBGVDWTFP"
const LETTERS: Array[int] = [3, 0, 1, 2]
## The terrains RoomBorders.border_place() dresses; a room across of any other draws the side itself.
const PLACE_TERRAINS: Array[String] = ["MOUNTAINS", "HILLS", "FOREST", "FIELD", "BRUSH", "ROAD", "SHALLOW", "WATER", "RAPIDS"]

var failed: bool = false
var water_checked: bool = false
var app: MapExplorer
var codes: Dictionary = {}
var seen: Dictionary = {}
var counts: Dictionary = {"views": 0, "sides_closed": 0, "by_land": 0, "by_cliff": 0, "by_hand": 0, "by_pieces": 0, "sides_open": 0, "pieces": 0}
## A few cliff sides standing no pieces, printed.
var examples: Array[String] = []
var bad: Array[String] = []
## Each judged view's accent pieces by side, and the closed sides with none of their own (the room across may stand them: a side one
## room holds is built by that room alone, RoomSides.build_side()).
var stood: Dictionary = {}
var waiting: Array[Array] = []

const WATER_WITH_DOCK_ACROSS: String = "11597"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map given")
		end_test(0)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/surface.json"))
	if parsed is Dictionary and (parsed as Dictionary).get("borders") is Dictionary:
		codes = ((parsed as Dictionary)["borders"] as Dictionary).get("rooms", {})
	check(not codes.is_empty(), "surface.json has the borders' codes")
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + PLACES[0]
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for place: String in PLACES:
		await visit(place)
	check(water_checked, "The border rule of the water room beside the dock was judged")
	var layout: MapLayout = app.catalogue.layout
	for entry: Array in waiting:
		var id: String = entry[0]
		var side: int = entry[1]
		var across: bool = false
		for other: Variant in layout.beside(id, side):
			var theirs: Variant = stood.get(str(other))
			if theirs is Array and not ((theirs as Array)[(side + 2) % 4] as Array).is_empty():
				across = true
			# a cave, a hall or a town across: its own rock or walls are the border
			if not str(app.catalogue.field(str(other), "terrain", "")) in PLACE_TERRAINS:
				across = true
		if across:
			counts["by_pieces"] = int(counts["by_pieces"]) + 1
		else:
			bad.append(str(entry[2]))
	print("borders: %s, %d bad" % [counts, bad.size()])
	print("  cliff sides with no pieces: %s" % [examples])
	for line: String in bad.slice(0, 40):
		print("  " + line)
	check(int(counts["views"]) > 50, "Many room views were checked: %d" % counts["views"])
	check(bad.is_empty(), "Every side bordered, every exit open, no piece on a cell line or off the ground: %d bad, %s" % [bad.size(), bad.slice(0, 12)])
	end_test(1 if failed else 0)

func visit(room: String) -> void:
	app.navigator.request_room(room, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole(), 60.0)
	for frame: int in range(4):
		await process_frame
	var window: MapWindow = app.window
	if room == WATER_WITH_DOCK_ACROSS:
		var water_view: MapRoomView = window.views.get(room) as MapRoomView
		var present: bool = water_view != null and is_instance_valid(water_view)
		check(present, "The water room %s is drawn when it is visited" % room)
		if present:
			check(not RoomBorders.land_across(water_view, Grid.SIDES.find("north")), "A water room lays no rock border toward the waterfront dock that faces it")
			water_checked = true
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view == null or not is_instance_valid(view) or not view.surfaced or not view.is_visible_in_tree() or seen.has(id):
			continue
		if view.segment != Transform3D.IDENTITY or view.miniature or RoomBorders.border_place(view, 0, app.catalogue).is_empty():
			continue
		seen[id] = true
		judge_view(view)

func judge_view(view: MapRoomView) -> void:
	counts["views"] = int(counts["views"]) + 1
	var open: Array = TerrainPlacing.open_sides_of(app.catalogue, view.id, DiscoveryPolicy.of(app.catalogue))
	var code: String = str(codes.get(view.id, "----"))
	var pieces: Array[Array] = [[], [], [], []]
	var names: Array[Array] = [[], [], [], []]
	var doors: Array[Array] = [[], [], [], []]
	var growths: Array[Array] = [[], [], [], []]
	var shared: Array[Array] = [[], [], [], []]
	# A side's pieces are batches (BarrierBatch, FEAT.91 package 2): each piece is read from the placements kept beside its batch.
	for piece: Dictionary in BarrierBatch.pieces_under(view):
		counts["pieces"] = int(counts["pieces"]) + 1
		var batch: Node3D = piece["batch"]
		var place: Transform3D = piece["place"]
		var local: Vector3 = view.to_local(batch.global_transform * place.origin)
		var side: int = piece["side"]
		# An edge the room across built (EdgeLayer, FEAT.91 package 11): it borders this side too, and keeps this side's exit gap;
		# its line and its footing are checked from the room that built it.
		if not bool(piece.get("own", true)):
			shared[side].append(local)
			continue
		pieces[side].append(local)
		names[side].append(str(piece["accent"]))
		doors[side].append(bool(piece["door"]))
		growths[side].append(bool(piece["growth"]))
		var to_line: float = 8.0 - maxf(absf(local.x), absf(local.z))
		if to_line < LINE:
			bad.append("%s side %d %s: %.2f from a cell line at %s (in %s)" % [view.id, side, piece["accent"], to_line,
				local.snappedf(0.01), view.get_path_to(batch.get_parent())])
		on_ground(batch, place.origin, float(piece["lift"]), view.id)
	# Nothing of a border stands as a node of its own any more.
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		if BarrierFacts.of(node) != null:
			bad.append("%s %s: a border piece that is a node of its own, not in a batch" % [view.id, view.get_path_to(node)])
	stood[view.id] = pieces
	for side: int in range(4):
		var letter: String = code.substr(LETTERS[side], 1)
		# An exit side: one the room leaves by, or one a way from the room across opens (the side the client builds open).
		if bool(open[side]) or (side < view.open_sides.size() and view.open_sides[side]):
			counts["sides_open"] = int(counts["sides_open"]) + 1
			for k: int in range(pieces[side].size()):
				var local: Vector3 = pieces[side][k]
				var along: float = local.z if side % 2 == 0 else local.x
				# a wall or a fence with a door in it runs to the door's posts (RoomBorders.RUN_DOOR_GAP)
				# every opening keeps its clear way (BarrierOpening.clear(), GrowthBarrier.EXIT_GAP, FEAT.91 packages 4 and 18), but what
				# is walked over (WALKED)
				if str(names[side][k]) in WALKED:
					continue
				if absf(along) < (RoomBorders.RUN_DOOR_GAP if bool(doors[side][k]) else GAP):
					bad.append("%s side %d: %s %.2f from the middle of an exit side (exit %s)" % [view.id, side, names[side][k], along, open[side]])
			continue
		counts["sides_closed"] = int(counts["sides_closed"]) + 1
		# A cliff side is bordered by its face (RoomBorders.cliff_side()), a side a hand switched off by nothing at all
		# (MapPresentation.hand_none()): neither stands a border piece (a cliff side may stand its face's dressing).
		var cliff: bool = RoomBorders.cliff_side(view, side, app.catalogue, app.overlay)
		var switched_off: bool = not cliff and MapPresentation.hand_none(app.catalogue, app.overlay, view.id, side,
			app.catalogue.layout.beside(view.id, side))
		if cliff or switched_off:
			counts["by_land"] = int(counts["by_land"]) + 1
			counts["by_cliff" if cliff else "by_hand"] = int(counts["by_cliff" if cliff else "by_hand"]) + 1
			# a soft face's dressing (FaceDressing, FEAT.91 package 8: its top's bushes and pines, its foot's scree) is no border: it
			# stands on a cliff side only, never on the hand's none
			var border_pieces: int = 0
			for accent: Variant in names[side]:
				if not (cliff and str(accent).begins_with("face_")):
					border_pieces += 1
			if border_pieces > 0:
				bad.append("%s side %d (%s): %d border pieces on it" % [view.id, side, "a cliff" if cliff else "the hand's none", border_pieces])
			elif cliff and examples.size() < 12:
				examples.append("%s %s side %d" % [view.id, view.terrain, side])
		elif BORDERED.contains(letter):
			counts["by_land"] = int(counts["by_land"]) + 1
		elif SidePieces.drawn_in(app.catalogue, view.id, side):
			# the bake placed a closed course on it and SideDraw draws it (FEAT.67 P1.6): the old builders stand down, no accent piece here
			counts["by_land"] = int(counts["by_land"]) + 1
		elif not pieces[side].is_empty() or not shared[side].is_empty():
			counts["by_pieces"] = int(counts["by_pieces"]) + 1
		elif not str(app.catalogue.field(view.id, "terrain", "")) in PLACE_TERRAINS and side < view.boundary_styles.size() \
				and view.boundary_styles[side] == "stone":
			# a hall's own wall on a side of stone, as one across borders it below: 12495 Hollow, INDOORS drawn on the land's
			# ground with its plank walls round it, a room of the world since FEAT.119 (a miniature before, which is not judged)
			counts["by_pieces"] = int(counts["by_pieces"]) + 1
		else:
			waiting.append([view.id, side, "%s %s side %d (bake '%s', side kind %s): no exit and no border" % [view.id, view.terrain, side, letter,
				view.boundary_styles[side] if side < view.boundary_styles.size() else "?"]])

## A piece standing at `at` in `batch`'s frame, `lift` over the ground (all of a border's pieces stand SLOPE, Placement): the land read
## again through the batch's place in the window (placement_contract_smoke's judge()).
func on_ground(batch: Node3D, at: Vector3, lift: float, label: String) -> void:
	var window: MapWindow = app.window
	var to_window: Transform3D = window.global_transform.affine_inverse() * batch.global_transform
	var ground: Callable = LandPoints.ground_through(app.catalogue.layout, window.origin, to_window)
	var expected: float = float(ground.call(at)) + lift
	if absf(at.y - expected) > TOLERANCE:
		bad.append("%s SLOPE: y %.3f, at() + lift %.3f" % [label, at.y, expected])
