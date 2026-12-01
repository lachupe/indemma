# tier: fast
extends "res://tests/test_support.gd"

# FEAT.287 step 1: a gem stands where the bake's record says, on no ground read (GemStand, WorldSurface.sockets):
#   - only drawn rows reach the game: a row the fit check failed is not drawn, a row with no bed is not either; a failed row that keeps the
#     old drawing (`fallback` "old") stands its model alone, its floor at its room's floor (GemStand.old_spot());
#   - a room ATOP a drawn gem stands on the gem's floor (GroundHeight's baked floor: WorldSurface.atop_floor());
#   - the gem's model stands with its bottom at the bed less its sink, so its floor meets the atop room's floor within 0.05, in that
#     room's own frame (its flagstones at the room's 0);
#   - every installed gem piece's marked floor is its model's: the upward faces between its middle's clutter and its rim lie most at
#     that height over its bottom, within 0.05 (read from the model itself, NatureKit.mesh(); skipped where the model is not installed);
#   - a part stands on the bed, at its place in the gem's frame;
#   - an instance front AWAY from the room it is entered from is drawn by that room (the row's `carrier`) and is its space's outside
#     (WorldSurface.socket_of_space()); its palisade ring is the bake's, its gate on the side the row names, on the bed;
#   - FIX.604: a gate of a gem's ring whose way in has a door hangs the ring gate's leaf in the view of the room it is entered from, a hidden
#     door's too (shut until opened), at the gate, where that room's door state turns it (RoomDoors.door_leaves()); it opens outward,
#     away from the gem, whichever way the body pushes it (Door.fixed); a way in with no door hangs none.
#
#   - a gate's leaf stands in its gate whichever room's view hangs it: for a turned, scaled gem whose carrier is not the entering room, and
#     entering rooms drawn sized and off their cell's middle, each leaf's middle is on its gate's side line within the gate's width
#     (GemStand.spot_in(), the one placement); the room's own side hangs no second leaf where the gate holds the door (PalisadeRing.holds_door()).
#
#   - MAPEDIT.1089: no way-in model (the instance-front hut LocalSpaceRoot.configure_portal() stands for a piece "") at a way into a space
#     whose drawn gem is entered from that way's room, whatever its edge record holds (a live record made again after the overlay moved
#     lost the bake's `gem` mark); a plain space's way keeps its piece, a failed gem's its old one.
#
#   - FIX.603: every run piece of a ring stands within PalisadeRing.RUN_STRETCH of its own length, and the pieces of a span cover it end to
#     end, never into a gate's opening (a short span beside a gate: its one piece reaches into the corner piece);
#   - a gem's part darker than GemStand.LEAST_BRIGHTNESS on the mean is drawn lifted to it (black tents read as holes from above).
#
#   ./run.sh --headless --script tests/gem_stand_smoke.gd

const TOLERANCE: float = 0.05
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var row: Dictionary = {"id": "gem.t", "gem": "room_model", "piece": "p", "laid": true, "drawn": true, "centre": [10.25, -3.0], "turn": 90.0,
		"level": 20.0, "base": "sunk", "sink": 1.9, "floor": 2.36, "rooms": {"7": "atop", "5": "atop"}, "floors": {"7": 20.46, "5": 20.46},
		"parts": [{"piece": "q", "at": [3.0, 1.0], "turn": 0, "scale": 0.5}]}
	var failed_row: Dictionary = row.duplicate(true)
	failed_row["id"] = "gem.failed"
	failed_row["drawn"] = false
	failed_row["rooms"] = {"9": "atop"}
	var unlaid: Dictionary = {"id": "gem.unlaid", "laid": false, "drawn": false, "rooms": {"11": "on"}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [row, failed_row, unlaid]})
	check(surface.sockets.size() == 1, "only the drawn row reaches the game (%d)" % surface.sockets.size())
	check(surface.socket_of("9").is_empty() and surface.socket_of("11").is_empty(), "a failed or unlaid gem is not drawn")
	check(is_equal_approx(surface.atop_floor("7"), 20.46), "a room atop the gem stands on its floor: %s" % surface.atop_floor("7"))
	check(is_nan(surface.atop_floor("12")), "any other room has no gem floor")
	check(GemStand.carrier(row) == "5", "the first room on or atop the gem draws it: %s" % GemStand.carrier(row))
	# the room atop: its frame stands at its floor; the model's bottom at the bed less the sink, its floor at the room's 0
	var spot: Transform3D = GemStand.spot(row, Vector3i(10, -3, 0), surface.atop_floor("5"))
	check(absf(spot.origin.y + float(row["floor"])) <= TOLERANCE, "the gem's floor meets the atop room's floor: bottom at %.3f" % spot.origin.y)
	check(absf(spot.origin.y + surface.atop_floor("5") - (float(row["level"]) - float(row["sink"]))) <= 1e-4, "the bottom is the bed less the sink")
	check(Vector2(spot.origin.x, spot.origin.z).is_equal_approx(Vector2(0.25 * Grid.SIZE, 0.0)), "the gem stands at its socket's centre: %s" % spot.origin)
	check(absf(GemStand.floor_over_bottom(row, "5") - float(row["floor"]) * float(row.get("scale", 1.0))) <= TOLERANCE, "floors over the bottom: %.3f" % GemStand.floor_over_bottom(row, "5"))
	# a part on the bed (the model's bottom + its sink), east of the gem's middle at turn 0
	var flat: Dictionary = row.duplicate(true)
	flat["turn"] = 0.0
	var part: Transform3D = GemStand.spot(flat, Vector3i(10, -3, 0), 20.0) * GemStand.part_spot(flat["parts"][0], float(flat["sink"]))
	check(absf(part.origin.y) <= 1e-4, "a part stands on the bed: %.3f" % part.origin.y)
	check(part.origin.x > spot.origin.x + 2.9 and part.origin.z < -0.9, "a part stands at its place, east and north of the middle: %s" % part.origin)
	check(absf(part.basis.get_scale().x - 0.5) <= 1e-4, "at its scale")
	check(GemStand.terrace(flat["parts"][0], float(flat["sink"]), Color.WHITE) == null, "a part with no rise stands on no terrace")
	# FIX.308: a part with a `rise` stands that much over the bed, on a terrace of stone from the bed up to its foot
	var risen: Dictionary = (flat["parts"][0] as Dictionary).duplicate()
	risen["rise"] = 1.2
	var up: Transform3D = GemStand.part_spot(risen, float(flat["sink"]))
	check(absf(up.origin.y - GemStand.part_spot(flat["parts"][0], float(flat["sink"])).origin.y - 1.2) <= 1e-4, "a risen part stands its rise higher: %.3f" % up.origin.y)
	var step: MeshInstance3D = GemStand.terrace(risen, float(flat["sink"]), Color.WHITE)
	check(step != null, "a risen part stands on a terrace")
	if step != null:
		var box: AABB = step.transform * step.get_aabb()
		check(absf(box.end.y - (float(flat["sink"]) + 1.2)) <= 1e-3, "the terrace's top is the part's foot: %.3f" % box.end.y)
		check(box.position.y < float(flat["sink"]), "the terrace reaches down into the bed: %.3f" % box.position.y)
		check(Vector2(box.get_center().x, box.get_center().z).is_equal_approx(Vector2(up.origin.x, up.origin.z)), "the terrace stands under the part")
		step.free()
	_floor_model(surface)
	_old_drawing(row)
	_front()
	_front_builds_nothing()
	_ways_into_fronted_space()
	_gate_leaves()
	_leaves_in_their_gates()
	_model_floors()
	_run_pieces()
	_hedge_ring()
	_lift()
	end_test(1 if failed else 0)

## FIX.603: run pieces keep their own length (within RUN_STRETCH), cover their span, and stay out of the gates' openings.
func _run_pieces() -> void:
	var own: float = float(LowWallRun.PIECES["palisade"]["length"])
	var posts: Array[float] = [1.0, 4.8, 2.0]
	# spans of a side cut by gates (posts at 1.0, 4.8 and 2.0), long, short, exact, both ends free, between two posts
	for span: Vector2 in [Vector2(-3.0, 1.0), Vector2(4.8, 9.0), Vector2(-3.0, -2.0), Vector2(8.0, 9.0), Vector2(-3.0, 9.0), Vector2(-3.0, 1.6),
			Vector2(1.0, 2.0), Vector2(-3.0, 5.6)]:
		var pieces: Array[Vector2] = PalisadeRing.run_pieces(span, posts, own)
		var length: float = pieces[0].y
		check(absf(length / own - 1.0) <= PalisadeRing.RUN_STRETCH + 1e-4, "a run piece along %s keeps its length: %.2f of %.1f" % [span, length, own])
		var low: float = pieces[0].x - length * 0.5
		var high: float = pieces[-1].x + length * 0.5
		check(low <= span.x + 1e-3 and high >= span.y - 1e-3, "the pieces cover span %s: %.2f..%.2f" % [span, low, high])
		var gated_low: bool = posts.any(func(post: float) -> bool: return absf(span.x - post) < 0.01)
		var gated_high: bool = posts.any(func(post: float) -> bool: return absf(span.y - post) < 0.01)
		if gated_low != gated_high:
			check((not gated_low or low >= span.x - 1e-3) and (not gated_high or high <= span.y + 1e-3), "no piece of %s reaches into a gate's opening: %.2f..%.2f" % [span, low, high])
		for i: int in range(1, pieces.size()):
			check(pieces[i].x - pieces[i - 1].x <= length + 1e-3, "the pieces of %s leave no gap" % span)
	# a small ring: a wing's piece stays inside the side's ends (cut short there, inside the corner piece), still covering the wing
	var small: Array[Vector2] = PalisadeRing.run_pieces(Vector2(-3.2, -1.9), [-1.9] as Array[float], own, Vector2(-5.6, 5.6))
	check(small[0].x - small[0].y * 0.5 >= -5.6 - 1e-3 and small[0].x + small[0].y * 0.5 <= -1.9 + 1e-3, "a wing's piece stays on its side: %s" % small[0])

## Bree's hedge ring (HedgeRing, the user, 2026-11-29): the hedge runs along each side but a gate's gap and an `open` span (the hill closing
## the north-east), the sides stop a thickness short of each corner where they meet; a schema accepts the kind and refuses a bad `open`.
func _hedge_ring() -> void:
	var gates: Array[Dictionary] = PalisadeRing.row_gates({"enclosure": {"gates": [{"side": "west", "offset": 0.0}]}})
	var posts: Array[float] = []
	var west: Array[Vector2] = HedgeRing.side_spans(3, 12.0, 1.4, gates, [], 6.0, posts)
	check(west.size() == 2 and absf(west[0].y - -3.0) < 1e-3 and absf(west[1].x - 3.0) < 1e-3, "a gate leaves a 6 unit gap in the hedge: %s" % [west])
	check(absf(west[0].x - (-6.0 + 1.4)) < 1e-3, "a west or east side stops a thickness short of the corner: %s" % [west[0]])
	var posts_north: Array[float] = []
	var north: Array[Vector2] = HedgeRing.side_spans(0, 12.0, 1.4, [] as Array[Dictionary], [["north", 1.5, 6.0]], 6.0, posts_north)
	# along a north side seen from outside, west is + (the gates' convention, PalisadeRing.row_gates()): offsets 1.5..6 east are -6..-1.5
	check(north.size() == 1 and absf(north[0].x - -1.5) < 1e-3 and absf(north[0].y - 6.0) < 1e-3, "an open span east of 1.5 leaves the north hedge's west part: %s" % [north])
	check(HedgeRing.side_spans(0, 12.0, 1.4, [] as Array[Dictionary], [["south", 0.0, 2.0]], 6.0, posts_north).size() == 1, "an open span of another side leaves this one whole")
	var row: Dictionary = {"size": [15.0, 15.0], "enclosure": {"kind": "hedge", "open": [["north", 1.5, 7.5]]}}
	check(HedgeRing.hedged_row(row) and PalisadeRing.ringed_row(row) and not PalisadeRing.palisaded_row(row), "a hedge row is a ringed row, not a palisaded one")
	check(GemSchema.hedge_open_ok(row["enclosure"]["open"]) and not GemSchema.hedge_open_ok([["up", 0.0, 1.0]]) and not GemSchema.hedge_open_ok([["north", 1.0]]),
		"an open list is [side, from, to]")
	check(GemSchema.ditch_fault({"side": ["west", "south"], "width": 1.2, "depth": 1.4, "gaps": [["west", -3.0, 3.0]]}) == "" and
		GemSchema.ditch_fault({"side": ["west", "up"], "width": 1.2, "depth": 1.4}) != "", "a ditch names one side or several")

## A floor socket's model (`sockets.floor`): read by its room, its bottom on the room's floor, at `at` east and north of the middle.
func _floor_model(surface: WorldSurfaceScript) -> void:
	var row: Dictionary = {"id": "gem.floor", "piece": "p", "laid": true, "drawn": true, "rooms": {"21": "on"}, "at": [3.0, -2.0], "turn": 0.0, "scale": 2.0, "sink": 0.25}
	var refused: Dictionary = {"id": "gem.no", "piece": "p", "laid": false, "drawn": false, "rooms": {"22": "on"}, "at": [0.0, 0.0]}
	surface.read_sockets({"list": [], "floor": [row, refused]})
	check(surface.floor_gems_of("21").size() == 1 and surface.floor_gems_of("22").is_empty(), "only a drawn floor model reaches its room")
	check(surface.socket_of("21").is_empty(), "a floor model is no bed of the land")
	var at: Transform3D = GemStand.floor_spot(row)
	check(at.origin.is_equal_approx(Vector3(3.0, -0.5, 2.0)), "a floor model stands at its place, its sunk base under the floor: %s" % at.origin)
	check(absf(at.basis.get_scale().x - 2.0) <= 1e-4, "at its scale")
	surface.read_sockets({"list": []})
	check(surface.floor_gems_of("21").is_empty(), "a new document clears the floor models")

## A gem piece darker than LEAST_BRIGHTNESS is lifted to it; a brighter one, and a near-black (unread) one, are not.
func _lift() -> void:
	var dark := Color(0.196, 0.178, 0.171)
	var gain: float = GemStand.lift_gain(dark)
	var lit: float = (dark.r * 0.2126 + dark.g * 0.7152 + dark.b * 0.0722) * gain
	check(gain > 1.0 and absf(lit - GemStand.LEAST_BRIGHTNESS) <= 1e-3, "a dark piece is lifted to the least brightness: %.3f" % lit)
	check(GemStand.lift_gain(Color(0.6, 0.55, 0.5)) == 1.0, "a brighter piece is not lifted")
	check(GemStand.lift_gain(Color(0.0, 0.0, 0.0)) == 1.0, "a black (unread) mean is left alone")

## A failed gem whose row keeps the old drawing (`fallback` "old", the bake's switch): no drawn gem, no bed floor, its model alone with its
## floor at the atop room's floor (or its sunk base under an ON room's floor); a row with `fallback` "none" keeps nothing.
func _old_drawing(row: Dictionary) -> void:
	var old: Dictionary = row.duplicate(true)
	old["drawn"] = false
	old["fallback"] = "old"
	old["rooms"] = {"21": "atop"}
	var none: Dictionary = old.duplicate(true)
	none["fallback"] = "none"
	none["rooms"] = {"22": "atop"}
	var on: Dictionary = old.duplicate(true)
	on["laid"] = false
	on["rooms"] = {"23": "on"}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [old, none, on]})
	check(surface.sockets.is_empty() and surface.socket_of("21").is_empty(), "a failed gem is not drawn")
	check(is_nan(surface.atop_floor("21")), "a failed gem gives its room no gem floor: the room keeps its own")
	check(str(surface.failed_socket_of("21").get("id", "")) == str(old["id"]), "a failed gem that keeps the old drawing is known by its room")
	check(surface.failed_socket_of("22").is_empty(), "a failed gem with no old drawing draws nothing")
	var at: Transform3D = GemStand.old_spot(old, Vector3i(10, -3, 0), "21")
	check(absf(at.origin.y + float(old["floor"])) <= 1e-4, "the old model's floor meets the atop room's floor: bottom at %.3f" % at.origin.y)
	check(Vector2(at.origin.x, at.origin.z).is_equal_approx(Vector2(0.25 * Grid.SIZE, 0.0)), "at its socket's centre: %s" % at.origin)
	var under: Transform3D = GemStand.old_spot(on, Vector3i(10, -3, 0), "23")
	check(absf(under.origin.y + float(on["sink"])) <= 1e-4, "an ON room's old model stands on its floor, let down by its sink: %.3f" % under.origin.y)

## An instance front AWAY from its room: drawn by that room, the space's outside, its ring from the row with the gate where the bake put it.
func _front() -> void:
	var front: Dictionary = {"id": "gem.f", "gem": "instance_front", "space": "space:t", "laid": true, "drawn": true, "centre": [4.0, 1.0],
		"turn": 0.0, "level": 9.0, "base": "pad", "sink": 0.0, "rooms": {"12": "away"}, "carrier": "12", "size": [14.4, 14.4],
		"enclosure": {"kind": "palisade", "gates": [{"side": "east", "offset": 0.0}]}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [front]})
	check(GemStand.carrier(front) == "12", "an AWAY front is drawn by the room it is entered from: %s" % GemStand.carrier(front))
	var parsed: Dictionary = JSON.parse_string('{"piece": null}')
	check(GemStand.piece_of(parsed) == "" and GemStand.piece_of(front) == "" and GemStand.piece_of(row_of_piece()) == "p",
		"a row with no model (the bake writes piece null) has none, not a model named \"<null>\"")
	check(str(surface.socket_of_space("space:t").get("id", "")) == "gem.f" and surface.socket_of_space("space:other").is_empty(),
		"the drawn front is its space's outside, no other space's")
	var ring: Node3D = PalisadeRing.of_row(front)
	if ring == null:
		check(true, "the palisade models are not installed here: the ring is not built")
		return
	# the gem's frame is turned PI past the land's (GemStand.FRONT_YAW): the ring's own frame is the land's again
	var land: Transform3D = Transform3D(Basis(Vector3.UP, GemStand.FRONT_YAW), Vector3.ZERO) * ring.transform
	var gates: Array = ring.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with("PalisadeGate"))
	check(gates.size() == 1, "one gate, as the row says (%d)" % gates.size())
	if gates.size() == 1:
		var at: Vector3 = land * (gates[0] as Node3D).position
		check(at.x > 6.0 and absf(at.z) < 0.5, "the gate stands on the east side, at its middle: %s" % at)
	check(absf(ring.transform.origin.y) <= 1e-4, "the ring stands on the bed (a pad: no sink)")
	ring.free()

## FIX.604: a fixture gem entered from three rooms, through a door (31, from the north), a hidden door (32, from the east) and no door (33,
## from the west): its gate rule (PalisadeRing.gate_doors()) and, where the gate models are installed, the leaf hung in a room's view.
func _gate_leaves() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40"})
	LayoutOrder.add_room(map, "32", Vector3i(1, 0, 0), "FIELD", {"west": "40"})
	LayoutOrder.add_room(map, "33", Vector3i(-1, 0, 0), "FIELD", {"east": "40"})
	map.rooms["31"]["exits"]["south"]["flags"] = ["EXIT", "DOOR"]
	map.rooms["32"]["exits"]["west"]["flags"] = ["EXIT", "DOOR"]
	map.rooms["32"]["exits"]["west"]["door_flags"] = ["HIDDEN"]
	map.layout.frames.spaces[&"space:g"] = {"members": ["40"]}
	var row: Dictionary = {"id": "gem.g", "gem": "instance_front", "space": "space:g", "laid": true, "drawn": true, "centre": [0.0, 0.0],
		"turn": 0.0, "level": 0.0, "base": "pad", "sink": 0.0, "rooms": {"31": "away", "32": "away", "33": "away"}, "carrier": "31",
		"size": [14.4, 14.4], "enclosure": {"kind": "palisade", "culture": "dunlending", "gates": [{"side": "north", "offset": 0.0, "room": "31"},
		{"side": "east", "offset": 0.0, "room": "32"}, {"side": "west", "offset": 0.0, "room": "33"}]}}
	var door: Array[Dictionary] = PalisadeRing.gate_doors(map, row, "31")
	var hidden: Array[Dictionary] = PalisadeRing.gate_doors(map, row, "32")
	check(door.size() == 1 and str(door[0]["direction"]) == "south" and not bool(door[0]["hidden"]), "a way in through a door hangs a leaf, on its exit: %s" % [door])
	check(hidden.size() == 1 and str(hidden[0]["direction"]) == "west" and bool(hidden[0]["hidden"]), "a hidden door hangs one too (shut until found and opened): %s" % [hidden])
	check(PalisadeRing.gate_doors(map, row, "33").is_empty(), "a way in with no door hangs none: the gate stands open")
	check(PalisadeRing.gate_doors(map, row, "40").is_empty(), "no gate's way comes from a room inside")
	var no_ring: Dictionary = row.duplicate(true)
	no_ring.erase("enclosure")
	check(PalisadeRing.gate_doors(map, no_ring, "31").is_empty(), "a gem with no ring has no gate to hang a leaf in")
	# the gate's frame: its middle on the ring's north side, its +Z into the ring, so the leaf (opening to its frame's -Z) swings outward
	var frame: Transform3D = Transform3D(Basis(Vector3.UP, GemStand.FRONT_YAW), Vector3.ZERO) * (door[0]["frame"] as Transform3D)
	check(frame.origin.z < -6.0 and absf(frame.origin.x) < 0.1, "the north gate stands on the ring's north side: %s" % frame.origin)
	check((frame.basis * Vector3.BACK).dot(Vector3(0, 0, 1)) > 0.99, "its +Z points into the ring: %s" % (frame.basis * Vector3.BACK))
	map.layout.ground = GroundHeight.new()
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "31")
	if GemStand.hang_gates(view, map, row) != 1:
		check(true, "the gate leaf's model set is not installed here: the leaf is not hung")
		view.queue_free()
		return
	# (the fixture's room hangs its own side's door too: its exit leads to a room off on its own, no gem's way in)
	var leaves: Array[MeshInstance3D] = RoomDoors.door_leaves(view, "south").filter(func(leaf: MeshInstance3D) -> bool:
		return str(leaf.get_parent().name) == Door.GEM_GATE + "south")
	check(leaves.size() == 1 and Door.of(leaves[0]).fixed, "the room's door state finds the gate's leaf on its exit south (%d)" % leaves.size())
	if leaves.size() == 1:
		var gem: Transform3D = GemStand.spot(row, Vector3i(0, 1, 0), map.layout.ground.room_floor("31"))
		var shut: Vector3 = gem.affine_inverse() * view.global_transform.affine_inverse() * leaves[0].global_transform * leaves[0].get_aabb().get_center()
		RoomDoors.set_door_open(view, "south", true, false, true)
		var opened: Vector3 = gem.affine_inverse() * view.global_transform.affine_inverse() * leaves[0].global_transform * leaves[0].get_aabb().get_center()
		check(Vector2(opened.x, opened.z).length() > Vector2(shut.x, shut.z).length() + 0.5,
			"opened as from the room (away), it swings outward, away from the gem: %.2f to %.2f" % [Vector2(shut.x, shut.z).length(), Vector2(opened.x, opened.z).length()])
	view.queue_free()

## A gem turned 90 and scaled 1.4, drawn by room 31 (north, through a door), entered also from 32 (east, a door; drawn 1.5 cells wide and off
## its cell's middle) and 34 (south, a door; off its middle too): each leaf, hung in its own room's view, stands in its gate of the ring the
## carrier's view stands, on the gate's side line within its width. And the room's side hangs none of its own there: the gate holds the door.
func _leaves_in_their_gates() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40"})
	LayoutOrder.add_room(map, "32", Vector3i(1, 0, 0), "FIELD", {"west": "40", "east": "41"})
	LayoutOrder.add_room(map, "34", Vector3i(0, -1, 0), "FIELD", {"north": "40"})
	LayoutOrder.add_room(map, "41", Vector3i(2, 0, 0))
	for each: Array in [["31", "south"], ["32", "west"], ["32", "east"], ["34", "north"]]:
		map.rooms[each[0]]["exits"][each[1]]["flags"] = ["EXIT", "DOOR"]
	map.layout.frames.spaces[&"space:h"] = {"members": ["40"]}
	map.layout.rects.sizes["32"] = Vector2(1.5, 1.0)
	map.layout.rects.centres["32"] = Vector2(1.3, 0.2)
	map.layout.rects.centres["34"] = Vector2(-0.2, -1.1)
	var row: Dictionary = {"id": "gem.h", "gem": "instance_front", "space": "space:h", "laid": true, "drawn": true, "centre": [0.0, 0.0],
		"turn": 90.0, "scale": 1.4, "level": 0.0, "base": "pad", "sink": 0.0, "rooms": {"31": "away", "32": "away", "34": "away"}, "carrier": "31",
		"size": [11.6, 11.6], "parts": [{"piece": "next_hut_hearth_fire_pit", "at": [0.0, 0.0], "turn": 0}],
		"enclosure": {"kind": "palisade", "culture": "dunlending", "gates": [{"side": "west", "offset": 0.0, "room": "31"},
		{"side": "north", "offset": 0.0, "room": "32"}, {"side": "east", "offset": 0.0, "room": "34"}]}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [row]})
	map.layout.ground = GroundHeight.new()
	map.layout.ground.surface = surface
	check(PalisadeRing.holds_door(map, "32", "west") and not PalisadeRing.holds_door(map, "32", "east") and not PalisadeRing.holds_door(map, "41", "west"),
		"the gate holds the door of the way in only: the room's other door and any other room's are their sides'")
	# a gem drawn by its own model (no ring) draws its ways' doors itself: the side of a room whose door leads into its space hangs no
	# second leaf (the Blackened Outpost's 111659 west stood an extra gate outside the camp's, MAPEDIT.1089)
	var model_row: Dictionary = row.duplicate(true)
	model_row.erase("enclosure")
	model_row["piece"] = "p"
	var model_surface: WorldSurfaceScript = WorldSurfaceScript.new()
	model_surface.read_sockets({"list": [model_row]})
	map.layout.ground.surface = model_surface
	check(PalisadeRing.holds_door(map, "32", "west") and PalisadeRing.holds_door(map, "34", "north") and not PalisadeRing.holds_door(map, "32", "east"),
		"a model gem holds the door of each way into its space, and no other door of its rooms")
	map.layout.ground.surface = surface
	var views: Dictionary = {}
	for id: String in ["31", "32", "34"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.transform = RectIndex.room_transform(map.layout, id)
		view.build_map_room(map, overlay, id)
		views[id] = view
	var gem: Node3D = GemStand.stand(views["31"], map)
	for id: String in ["32", "34"]:
		GemStand.hang_gates(views[id], map, row)
	var ring: Node3D = gem.get_node_or_null("PalisadeRing") if gem != null else null
	if ring == null:
		check(true, "the palisade models are not installed here: the ring is not built")
		for view: Node in views.values():
			view.queue_free()
		return
	var width: float = float(Settlements.ring_gate_model("dunlending")["width"])
	var gates: Array[Vector3] = []
	for node: Node in ring.get_children():
		if str(node.name).begins_with("PalisadeGate"):
			gates.append(ring.global_transform.affine_inverse() * (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb().get_center())
	check(gates.size() == 3, "three gates (%d)" % gates.size())
	for each: Array in [["31", "south"], ["32", "west"], ["34", "north"]]:
		var leaves: Array[MeshInstance3D] = RoomDoors.door_leaves(views[each[0]], each[1]).filter(func(leaf: MeshInstance3D) -> bool:
			return str(leaf.get_parent().name) == Door.GEM_GATE + each[1])
		if leaves.size() != 1:
			check(leaves.is_empty(), "the gate leaf's model set is not installed here (%s: %d)" % [each[0], leaves.size()])
			continue
		var at: Vector3 = ring.global_transform.affine_inverse() * leaves[0].global_transform * leaves[0].get_aabb().get_center()
		var near: Vector3 = gates[0]
		for gate: Vector3 in gates:
			if Vector2(gate.x - at.x, gate.z - at.z).length() < Vector2(near.x - at.x, near.z - at.z).length():
				near = gate
		# the gate's side line runs along z where the gate stands east or west of the ring's middle, along x where north or south
		var across: float = absf(near.x - at.x) if absf(near.x) > absf(near.z) else absf(near.z - at.z)
		var along: float = absf(near.z - at.z) if absf(near.x) > absf(near.z) else absf(near.x - at.x)
		check(across <= 0.3 and along <= width * 0.5, "room %s's leaf stands in its gate: %.2f off the side line, %.2f along it (gate %.2f wide)" % [each[0], across, along, width])
	for view: Node in views.values():
		view.queue_free()

## FEAT.348: a space whose outside is a drawn gem builds no icon model and no footing: GemStand.fronts() is what LocalSpaceRoot asks before it stands a
## model, ground or ring at the space's way in (it returns first), true for a drawn row's space only, never for a failed or other space.
func _front_builds_nothing() -> void:
	var drawn: Dictionary = {"id": "gem.d", "gem": "instance_front", "space": "space:drawn", "laid": true, "drawn": true, "rooms": {"3": "away"}, "carrier": "3"}
	var failed: Dictionary = {"id": "gem.x", "gem": "instance_front", "space": "space:failed", "laid": true, "drawn": false, "rooms": {"4": "away"}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [drawn, failed]})
	var layout: MapLayout = MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.surface = surface
	check(GemStand.fronts(layout, "space:drawn"), "a space with a drawn gem is fronted: LocalSpaceRoot stands no icon model and no footing")
	check(not GemStand.fronts(layout, "space:failed") and not GemStand.fronts(layout, "space:other"), "a failed gem or another space is not fronted")
	check(not GemStand.fronts(null, "space:drawn"), "no layout, no gem")

## MAPEDIT.1089: what stands at a way into a space (GemStand.way_piece(), the one answer configure_portal() builds from): FRONTED, no model,
## for a way the drawn gem of the space is entered by, with or without the bake's mark on the portal; a plain space's way its piece (a hut stays
## a hut); a drawn gem's space entered from a room not of the gem its piece; a failed gem's way its old piece.
func _ways_into_fronted_space() -> void:
	var drawn: Dictionary = {"id": "gem.d", "gem": "instance_front", "space": "space:camp", "laid": true, "drawn": true, "rooms": {"3": "away", "6": "away"}}
	var failed: Dictionary = {"id": "gem.x", "gem": "instance_front", "space": "space:failed", "laid": true, "drawn": false, "rooms": {"4": "away"}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [drawn, failed]})
	var layout: MapLayout = MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.surface = surface
	var marked: Dictionary = {"space": "space:camp", "piece": "", "gem": "gem.d", "gem_old_piece": "waymark"}
	var unmarked: Dictionary = {"space": "space:camp", "piece": ""}
	check(GemStand.way_piece(layout, marked, "space:camp", "3") == GemStand.FRONTED, "a marked way into the drawn gem's space stands nothing")
	check(GemStand.way_piece(layout, unmarked, "space:camp", "6") == GemStand.FRONTED,
		"a way into the drawn gem's space from its room stands nothing though its record lost the mark (no hut): %s" % GemStand.way_piece(layout, unmarked, "space:camp", "6"))
	check(GemStand.way_piece(layout, {"space": "space:camp", "piece": "hut"}, "space:camp", "9") == "hut", "a way into it from a room not of the gem keeps its piece")
	check(GemStand.way_piece(layout, {"space": "space:plain", "piece": "hut"}, "space:plain", "3") == "hut", "a plain space's way keeps its hut")
	check(GemStand.way_piece(layout, {"space": "space:failed", "piece": "", "gem": "gem.x", "gem_old_piece": "town"}, "space:failed", "4") == "town",
		"a failed gem's way keeps its old piece")

## Every installed gem piece's `floor` against its model: the area of upward faces by height, between 25% and 70% of its half size from
## its middle (past the cairn or tower in the middle, short of the ring), the height that holds most of it.
func _model_floors() -> void:
	var seen: int = 0
	for piece: String in NatureKit.imported_pieces():
		var gem: Variant = (NatureKit.imported_pieces()[piece] as Dictionary).get("gem")
		if not gem is Dictionary or float((gem as Dictionary).get("floor", 0.0)) <= 0.0:
			continue
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh == null:
			continue
		seen += 1
		var found: float = flagstones(mesh)
		print("gem piece %s: marked floor %.3f, the model's %.3f" % [piece, float(gem["floor"]), found])
		check(absf(found - float(gem["floor"])) <= TOLERANCE, "%s: its marked floor %.3f is its model's %.3f" % [piece, float(gem["floor"]), found])
	if seen == 0:
		check(true, "no gem piece installed here: the model floors are not read")

## The height of most upward faces' area in the ring between 25% and 70% of the model's half size (its bottom at 0: NatureKit centres it).
static func flagstones(mesh: Mesh) -> float:
	var box: AABB = mesh.get_aabb()
	var half: float = minf(box.size.x, box.size.z) * 0.5
	var middle: Vector2 = Vector2(box.get_center().x, box.get_center().z)
	var bins: Dictionary[int, float] = {}
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count: int = index.size() if not index.is_empty() else v.size()
		for t: int in range(0, count - 2, 3):
			var ia: int = index[t] if not index.is_empty() else t
			var ib: int = index[t + 1] if not index.is_empty() else t + 1
			var ic: int = index[t + 2] if not index.is_empty() else t + 2
			var a: Vector3 = v[ia]
			var b: Vector3 = v[ib]
			var c: Vector3 = v[ic]
			var n: Vector3 = (b - a).cross(c - a)
			var area: float = n.length() * 0.5
			# facing up (the vertices' own normals: a face's winding says nothing here), never the drum's underside
			var up: float = (normals[ia] + normals[ib] + normals[ic]).normalized().y if not normals.is_empty() else absf(n.normalized().y)
			if area <= 0.0 or up < 0.95:
				continue
			var centre: Vector3 = (a + b + c) / 3.0
			var r: float = Vector2(centre.x, centre.z).distance_to(middle)
			if r < 0.25 * half or r > 0.7 * half:
				continue
			var key: int = roundi((centre.y - box.position.y) / 0.02)
			bins[key] = bins.get(key, 0.0) + area
	var best: int = 0
	for key: int in bins:
		if not bins.has(best) or bins[key] > bins[best]:
			best = key
	return best * 0.02

static func row_of_piece() -> Dictionary:
	return {"piece": "p"}

var failed: bool = false
