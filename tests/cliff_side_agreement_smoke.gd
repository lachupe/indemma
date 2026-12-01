# tier: map
extends "res://tests/test_support.gd"

# The client draws the bake's letter (BAKE.5 S3 step 3, ARCH.15): whether a side between two rooms is a cliff, and which room is its top,
# is CliffSide.of(), read once for the edge (CliffSide.owner_of()) from the letters of both rooms (heights.json `sides`, `closed`).
# Over every room of the world's ground storey and every side with one room across (or one room whose side holds this one among others):
#   follows  a cliff exactly where a letter of the edge is C (or the water `closed` field) and none is the climb letter L; reason bake_letter or bake_closed;
#   agree    the two rooms get the same classification, mirrored: both NONE, or one UPPER and the other LOWER, for the same reason;
#   owner    both rooms name the same room and side to read the edge from;
#   pure     the answer is the same asked again;
#   seam     the runtime layer (SideRuntime) answers BAKED today, so it changes nothing.
# The land is not consulted for the decision: where the land disagrees with the letter the dev tool tools/side_closure_census.gd warns.
# It reports how many sides are cliffs, by reason. No map numbers are asserted. Needs a world: it holds on any (the letters decide).
#
#   ./run.sh --headless --script tests/cliff_side_agreement_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	check(app.catalogue != null and app.catalogue.layout.has_land(), "The explorer loaded the map with its land")
	if app.catalogue == null or not app.catalogue.layout.has_land():
		end_test(1)
		return
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var started: int = Time.get_ticks_msec()
	var edges: int = 0
	var disagree: Array[String] = []
	var owners: Array[String] = []
	var impure: Array[String] = []
	var unread: Array[String] = []
	var reasons: Dictionary[String, int] = {}
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
			continue
		for side: int in range(4):
			var across: Array = layout.beside(id, side)
			if across.size() != 1:
				continue
			var other: String = str(across[0])
			var back: int = (side + 2) % 4
			var their_across: Array = layout.beside(other, back)
			# Each edge once: of a mutual pair from the lesser id, of a room whose side holds several from the smaller room.
			if their_across.size() == 1 and id > other:
				continue
			if not their_across.has(id):
				continue
			edges += 1
			var mine: CliffSide = CliffSide.of(catalogue, overlay, id, side)
			var theirs: CliffSide = CliffSide.of(catalogue, overlay, other, back)
			var label: String = "%s %s | %s %s" % [id, Grid.SIDES[side], other, Grid.SIDES[back]]
			if mine.kind != theirs.mirrored().kind or mine.reason != theirs.reason:
				disagree.append("%s: %s %s vs %s %s" % [label, CliffSide.Kind.keys()[mine.kind], mine.reason,
					CliffSide.Kind.keys()[theirs.kind], theirs.reason])
			if CliffSide.owner_of(catalogue, overlay, id, side) != CliffSide.owner_of(catalogue, overlay, other, back):
				owners.append(label)
			if mine.cliff() != baked_closed(layout, CliffSide.owner_of(catalogue, overlay, id, side)):
				unread.append("%s: %s %s" % [label, CliffSide.Kind.keys()[mine.kind], mine.reason])
			if SideRuntime.answer(catalogue, id, side) != SideRuntime.Answer.BAKED:
				unread.append("%s: the runtime layer changes the bake's answer" % label)
			var again: CliffSide = CliffSide.of(catalogue, overlay, id, side)
			if again.kind != mine.kind or again.reason != mine.reason:
				impure.append(label)
			var key: String = "%s %s" % [CliffSide.Kind.keys()[mine.kind], mine.reason]
			reasons[key] = reasons.get(key, 0) + 1
	print("cliff_side_agreement: %d edges in %d ms; %s" % [edges, Time.get_ticks_msec() - started, reasons])
	check(edges > 0, "The world has edges between rooms to classify")
	check(disagree.is_empty(), "Both rooms of an edge get the same classification (%d differ: %s)" % [disagree.size(), disagree.slice(0, 8)])
	check(owners.is_empty(), "Both rooms of an edge read it from the same room (%d differ: %s)" % [owners.size(), owners.slice(0, 8)])
	check(unread.is_empty(), "The client draws the bake's letter: a cliff exactly where the bake closes the edge (%d not: %s)" % [unread.size(), unread.slice(0, 8)])
	check(impure.is_empty(), "The classification is the same asked again (%d differ: %s)" % [impure.size(), impure.slice(0, 8)])
	end_test(1 if failed else 0)

## Whether the bake closes the edge read from `owner` ([room, side]): a C letter (or the water `closed` field) on the owner's side or a
## side across it, and no climb letter on any.
func baked_closed(layout: MapLayout, owner: Array) -> bool:
	if owner.is_empty():
		return false
	var pairs: Array = [[str(owner[0]), int(owner[1])]]
	for other: Variant in layout.beside(str(owner[0]), int(owner[1])):
		pairs.append([str(other), (int(owner[1]) + 2) % 4])
	var closed: bool = false
	for pair: Array in pairs:
		var info: Dictionary = layout.story.side(str(pair[0]), int(pair[1]))
		if bool(info["climb"]):
			return false
		closed = closed or bool(info["closed"]) or str(layout.story.baked(str(pair[0])).get("closed", "")).contains(HeightStory.letter_of(int(pair[1])))
	return closed
