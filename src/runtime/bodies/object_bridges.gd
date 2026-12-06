class_name ObjectBridges
extends RefCounted
## The bridges, decks and landings RoomObjectView builds (its `bridge`, `bridge_cross` and `archway` kinds): the decks
## of planks, stone, rope, logs and natural rock, their rails, parapets and covers, pilings, wharves, quays, a ferry's
## hull and the elven jetty. Moved out of RoomObjectView (R5 of docs/tasks/optimize/PLAN.md); each builder takes the
## view it builds in as `view`, which keeps the state; callers call it here (no forwarders).

## The deck of a bridge, running through the room it is in: sixteen units along the prop's X, from one way in to the one
## opposite, and DECK_WIDTH across, a strip down the middle of the room's 16 that whoever stands in the room stands on
## (Walker.floor_rect()); 7 since 2026-10-27 ("I'd make it 7"), the width the bake holds the banks at under a deck's end
## (bake/surface_recipe.py BRIDGE_HALF). Its top is the floor's own level, at zero, and what it crosses lies below. It is the
## one walking surface (FIX.525, 1196 "flickering ALL THE TIME": two faces at one height fight): no other face of it, nor the
## land (bake/water_verdict.py), within WALK_CLEAR under it; its other pieces' tops UNDER_WALK under it (deck_one_walk_smoke).
## The words pick the build: planks, stone or marble slabs with a parapet, planks slung between ropes, or felled
## logs lashed side by side. The rail is left open where a way down beside the deck is reached from it (`openings`).
## build_bridge() leaves the width it built on the view (WIDTH_META).
const DECK_LENGTH: float = 16.0
## A waterfront's deck, a pier, a dock, a landing or a jetty into the water (FIX.73): as wide as a bridge's was until
## FEAT.124, 12 of the room's 16, since its people stand on it as on a quay and nothing asked it narrower.
const WATERFRONT_WIDTH: float = 12.0
## The meta on the view a deck was built in: how wide it was built (Walker.floor_rect() stands the room's people on it).
const WIDTH_META: StringName = &"deck_width"
## The meta on the view a bridge was built in: the look it was built as (build_bridge()'s variant).
const LOOK_META: StringName = &"bridge_look"
## The meta on the view of a deck that does not run the room's whole length straight (an L, build_turn()): the rectangle
## its people stand on, Rect2 over the prop's (x, z) (deck_rect()).
const RECT_META: StringName = &"deck_rect"
## The variants whose room's people stand over WATERFRONT_WIDTH (WIDTH_META): the waterfront's decks, built so wide, and a
## vessel's deck and a ferry, whose people kept the 12 they had when FEAT.124 narrowed the bridges.
const WALK_CLEAR: float = 0.02
## What a face kept clear of another keeps over WALK_CLEAR, for the rounding of a model's heights: FloorClear (a prop's piece over the
## floor, FIX.571) and the bodies' own pieces over their parts (a chessboard's squares, a frozen pool's water) read it here.
const CLEAR_MARGIN: float = 0.002
const UNDER_WALK: float = 2.0 * WALK_CLEAR
const WATERFRONT_DECKS: Array[String] = ["pier", "elven_pier", "pier_ruined", "pier_log", "pier_log_ruined", "jetty", "ship_deck", "ferry_hull"]
## A narrow pier (MapPresentation.waterfront_deck() `narrow`, PropLooks.deck_look()): its look with NARROW after it, built
## NARROW_WATERFRONT wide along its way, its people over that width (110713 Narrow Pier, "much narrower than the one to the east",
## was a square raft as wide as a quay, FIX.596).
const NARROW: String = "_narrow"
const NARROW_WATERFRONT: float = 6.0

static func build_bridge(view: RoomObjectView, variant: String) -> void:
	variant = "stone" if variant.begins_with("model:") else variant   # a bridge model's look not stood as a model: stone
	var wide: float = WATERFRONT_WIDTH
	if variant.ends_with(NARROW):
		variant = variant.trim_suffix(NARROW)
		wide = NARROW_WATERFRONT
	view.set_meta(WIDTH_META, wide if variant in WATERFRONT_DECKS else WayShape.DECK_WIDTH)
	view.set_meta(LOOK_META, variant)
	if view.turn != 0 and variant not in ["ship_deck", "ferry_hull"]:   # (a whole cell's deck never turns: its arms would overlap)
		build_turn(view, variant)
		return
	# A covered bridge: the deck the rest of its name says, under a roof on posts (build_bridge_cover()).
	if variant.begins_with(COVERED):
		var deck: String = variant.trim_prefix(COVERED).trim_prefix("_")
		build_bridge(view, "" if deck == "hide" else deck)
		build_bridge_cover(view, deck)
		return
	if variant in PLACEHOLDERS:
		build_placeholder(view, variant)
		return
	match variant:
		"silver", "gilded":
			build_bridge_silver(view)
		"iron":
			# Dark iron with a grain and plates, as the stone bridge's stone is (deck_iron(), FIX.271: Iron Bridge 238, "Bridge is just
			# gray": a flat colour in full sun read as an untextured slab)
			var metal: Material = deck_iron()
			view.box(Vector3(0, -0.15, 0), Vector3(DECK_LENGTH, 0.3, WayShape.DECK_WIDTH), deck_iron(true))
			for z: float in [-WayShape.DECK_WIDTH / 2 + 0.1, WayShape.DECK_WIDTH / 2 - 0.1]:
				for x: float in edge_posts(view, z, [-7.75, -5.0, -2.5, 0.0, 2.5, 5.0, 7.75]):
					view.box(Vector3(x, 0.55, z), Vector3(0.12, 1.1, 0.12), metal)
				for run: Vector2 in rail_runs(view, z):
					view.box(Vector3((run.x + run.y) / 2, 1.05, z), Vector3(run.y - run.x, 0.06, 0.1), metal)
					view.box(Vector3((run.x + run.y) / 2, 0.6, z), Vector3(run.y - run.x, 0.04, 0.06), metal)
		"natural":
			build_bridge_natural(view)
		"natural_turf":
			build_bridge_natural(view, true)
		"stone", "marble":
			build_stone_deck(view, variant == "marble", DECK_LENGTH, WayShape.DECK_WIDTH)
			for z: float in [-WayShape.DECK_WIDTH / 2 + 0.25, WayShape.DECK_WIDTH / 2 - 0.25]:
				for x: float in edge_posts(view, z, [-7.75, -4.0, 0.0, 4.0, 7.75]):
					view.box(Vector3(x, 0.45, z), Vector3(0.5, 0.9, 0.5), deck_stone(variant == "marble"))
		"rope":
			build_plank_deck(view, DECK_LENGTH, WayShape.DECK_WIDTH, 0.1)
			var hemp: StandardMaterial3D = view.material(Color(0.6, 0.52, 0.36))
			for z: float in [-WayShape.DECK_WIDTH / 2 + 0.15, WayShape.DECK_WIDTH / 2 - 0.15]:
				for run: Vector2 in rail_runs(view, z):
					var rope: MeshInstance3D = view.cylinder(Vector3((run.x + run.y) / 2, 1.0, z), 0.04, run.y - run.x, hemp)
					rope.rotation.z = PI / 2
				for x: float in edge_posts(view, z, [-7.7, 7.7]):
					view.box(Vector3(x, 0.6, z), Vector3(0.2, 1.3, 0.2), view.wood)
				for x: float in edge_posts(view, z, [-6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0]):
					view.cylinder(Vector3(x, 0.5, z), 0.02, 1.0, hemp)
		"log", "fallen", "trunk":
			var shades: Array[StandardMaterial3D] = [view.material(Color(0.36, 0.27, 0.17)), view.material(Color(0.31, 0.24, 0.16))]
			# Logs side by side, touching, as many as the deck's width holds (sixteen over the 12 it was).
			var logs: int = maxi(2, roundi(WayShape.DECK_WIDTH / 0.8))
			var pitch: float = WayShape.DECK_WIDTH / logs
			for i: int in range(logs):
				var log: MeshInstance3D = view.cylinder(Vector3(0, -0.45, -WayShape.DECK_WIDTH / 2 + pitch * (i + 0.5)), 0.45, DECK_LENGTH, shades[i % 2])
				log.rotation.z = PI / 2
			for x: float in [-5.0, 5.0]:
				view.box(Vector3(x, 0.05, 0), Vector3(0.25, 0.1, WayShape.DECK_WIDTH), view.material(Color(0.6, 0.52, 0.36)))
		# A waterfront's deck (TODO FIX.73, MapProps.waterfront_item()): a pier, a dock or a landing of planks on pilings
		# standing in the water, with no rail; a jetty of stone, a mole of dressed stone into the water.
		"pier":
			build_plank_deck(view, DECK_LENGTH, wide, LandCodecs.DECK_THICKNESS)
			build_pilings(view, DECK_LENGTH, wide)
		# An elven pier (MapProps.waterfront_item(), TODO FEAT.3): the plank deck on its pilings, edged along both long
		# sides by sections of the elven jetty, their rails outwards.
		"elven_pier":
			build_plank_deck(view, DECK_LENGTH, wide, LandCodecs.DECK_THICKNESS)
			build_pilings(view, DECK_LENGTH, wide)
			view.elven_waterfront = true
			for edge: float in [-1.0, 1.0]:
				elven_sections(view, "Jetty", DECK_LENGTH, edge * (wide / 2 - ELVEN_JETTY_WIDTH / 2), 0.0 if edge > 0 else PI)
		# A waterfront's deck by its words (FIX.73's second step, PropLooks.deck_look()): of logs on pilings ("A huge
		# wooden dock, built from heavy logs"), and either in ruins, with gaps, tilted and sunken boards or logs and
		# pilings gone ("ragged and rotten", "the first pilings of the dock have crumbled so that the dock floor is
		# tilted", "rotten planks").
		"pier_ruined":
			build_ruined_planks(view, DECK_LENGTH, wide, LandCodecs.DECK_THICKNESS)
			build_pilings(view, DECK_LENGTH, wide, true)
		"pier_log", "pier_log_ruined":
			build_log_deck(view, DECK_LENGTH, wide, variant.ends_with("_ruined"))
			build_pilings(view, DECK_LENGTH, wide, variant.ends_with("_ruined"))
		# A vessel's deck (TODO FIX.77, PropLooks.deck_look()): planks over the whole cell, and under its edges the hull's
		# side, dark planking down into the water. Its bulwarks stand along the outboard sides (build_bulwark()).
		"ship_deck":
			build_plank_deck(view, DECK_LENGTH, DECK_LENGTH, LandCodecs.DECK_THICKNESS)
			var hull: StandardMaterial3D = view.material(Color(0.24, 0.19, 0.14))
			for z: float in [-DECK_LENGTH / 2 + 0.1, DECK_LENGTH / 2 - 0.1]:
				view.box(Vector3(0, -LandCodecs.DECK_THICKNESS - HULL_DEPTH / 2, z), Vector3(DECK_LENGTH, HULL_DEPTH, 0.2), hull)
			for x: float in [-DECK_LENGTH / 2 + 0.1, DECK_LENGTH / 2 - 0.1]:
				view.box(Vector3(x, -LandCodecs.DECK_THICKNESS - HULL_DEPTH / 2, 0), Vector3(0.2, HULL_DEPTH, DECK_LENGTH), hull)
		# A ferry (TODO FIX.113, the user's answer of 2026-10-15: "a hull about 4 wide by 10 long in the river channel,
		# short gangplanks to both banks, water showing on both sides"): build_ferry_hull().
		"ferry_hull":
			build_ferry_hull(view)
		"jetty":
			view.box(Vector3(0, -0.2, 0), Vector3(DECK_LENGTH, 0.4, WATERFRONT_WIDTH), deck_stone(false, true))
			view.box(Vector3(0, -0.4 - MOLE_DEPTH / 2, 0), Vector3(DECK_LENGTH, MOLE_DEPTH, WATERFRONT_WIDTH - 0.3), deck_stone(false))
		_:
			build_plank_deck(view, DECK_LENGTH, WayShape.DECK_WIDTH, LandCodecs.DECK_THICKNESS)
			build_rail(view, DECK_LENGTH, WayShape.DECK_WIDTH)

## The rectangle of the prop's (x, z) a deck's people stand on (Walker.floor_rect()): the whole straight deck, its length by
## the width it was built (WIDTH_META), or what the deck left on its view (RECT_META: an L's long arm).
static func deck_rect(view: Node3D) -> Rect2:
	if view.has_meta(RECT_META):
		return view.get_meta(RECT_META)
	var width: float = TypedRead.num_of(view.get_meta(WIDTH_META, WayShape.DECK_WIDTH))
	return Rect2(-DECK_LENGTH / 2.0, -width / 2.0, DECK_LENGTH, width)

## The look an arm of an L is built in: a stand-in whose piers, columns, arches or legs would stand at the turn, in the middle
## of the room ("its 'feet' on the outside parts of the room", the user, 2026-10-27), takes its plain deck there.
const TURN_LOOKS: Dictionary = {"viaduct": "stone", "viaduct_ruined": "stone", "stone_arch": "stone", "stone_piers": "stone",
	"stone_ruined": "stone", "elven": "marble", "trunk": "log"}

## A deck that turns a corner (RoomObjectView.turn; FEAT.124, MAPEDIT.146 "we need L formed bridges", Bridge over a Pool of
## Darkness 118677): one walk in two arms of the same build, each a straight deck of its look stretched along its length.
## The long arm comes in at the prop's -X edge and runs on over the middle to the far side of the turn; the short arm leaves
## from the turn by its +Z or -Z edge (`turn`). The long arm's rail is open where the short one joins it, the short arm's
## rail round the inside of the turn runs on from the long arm's, and a rail across the long arm's far end closes the
## outside of the corner. Its people stand on the long arm (RECT_META).
static func build_turn(view: RoomObjectView, variant: String) -> void:
	var look: String = str(TURN_LOOKS.get(variant, variant))
	var width: float = NARROW_WIDTH if look == "web" else NARROW_WATERFRONT if look.ends_with(NARROW) else WATERFRONT_WIDTH if look in WATERFRONT_DECKS else WayShape.DECK_WIDTH
	var half: float = width / 2.0
	var long: float = DECK_LENGTH / 2.0 + half
	var short: float = DECK_LENGTH / 2.0 - half
	var turn: float = float(view.turn)
	# The long arm: from -8 to the far side of the turn, open over the turn on the side the short arm leaves.
	var middle: float = -DECK_LENGTH / 2.0 + long / 2.0
	var stretch: float = long / DECK_LENGTH
	build_arm(view, look, Vector3(middle, 0, 0), 0.0, stretch,
		[Vector3((-half - middle) / stretch, (half - middle) / stretch, turn)])
	# The short arm: from the turn's edge out to the room's.
	build_arm(view, look, Vector3(0, 0, turn * (half + short / 2.0)), -turn * PI / 2.0, short / DECK_LENGTH, [])
	# The outside of the corner, across the long arm's far end.
	if look in ["stone", "marble", "stone_bare", "iron", "silver", "gilded"] or look.begins_with(COVERED):
		if look != "stone_bare":
			view.box(Vector3(half - 0.15, 0.25, 0), Vector3(0.3, 0.5, width), deck_stone(look == "marble"))
	elif not look in ["natural", "natural_turf", "log", "fallen", "trunk", "web", "plank_ruined"]:
		var rope: bool = look == "rope"
		var rail: StandardMaterial3D = view.material(Color(0.6, 0.52, 0.36)) if rope else view.wood
		for z: float in [-half + 0.1, 0.0, half - 0.1]:
			view.box(Vector3(half - 0.1, 0.55, z), Vector3(0.16, 1.1, 0.16), view.wood)
		view.box(Vector3(half - 0.1, 1.0, 0), Vector3(0.1, 0.08, width), rail)
	view.set_meta(WIDTH_META, width)
	view.set_meta(RECT_META, Rect2(-DECK_LENGTH / 2.0, -half, long, width))

## One straight arm of an L (build_turn()): the deck of `look` built in a view of its own under `view`, at `at`, turned by
## `yaw` and stretched along its X by `stretch`, its rail open where `openings` say (in its own unstretched frame).
static func build_arm(view: RoomObjectView, look: String, at: Vector3, yaw: float, stretch: float, openings: Array[Vector3]) -> void:
	var arm := RoomObjectView.new()
	arm.openings = openings
	arm.position = at
	arm.rotation.y = yaw
	arm.scale = Vector3(stretch, 1.0, 1.0)
	view.add_child(arm)
	arm.build("bridge", look)

## The looks of the bridge kinds no model or build fitted (FEAT.124's catalogue, data/props/bridges.json): procedural
## stand-ins that look alike enough and are known to be stand-ins (the user, 2026-10-27: "a procedural
## something-that-looks-alike for each of the new types (and already reminds me to replace it)"); each kind's
## data/things/prop/bridge-*.json has the decision "placeholder" and the brief for its model (tools/things.py placeholders).
## PropLooks.catalogue_look() picks them by the room's kind in the catalogue.
const PLACEHOLDERS: Array[String] = ["trunk", "two_logs", "web", "stone_bare", "stone_arch", "stone_piers", "viaduct", "viaduct_ruined",
	"stone_ruined", "plank_ruined", "elven"]
## "do mind that there are rooms below, sometimes. Like viaduct may be adding a lot of stuff in the room below. So I guess it
## has to have it's 'feet' on the outside parts of the room" (the user, 2026-10-27). The STAND-INS' build spec (arch() clamps its
## soffit to it): within MIDDLE_HALF of the deck's middle along it nothing hangs lower than MIDDLE_DEPTH under the walk (bridge_placeholders_smoke).
## A bridge MODEL owns its underside, not the room below: a figure at that room's middle has a figure's clearance; a failing model is refit
## or swapped in data/props/bridges.json (FIX.600), or the room set down by hand where the user keeps it (MAPEDIT.1147; bridge_deck_crowd_smoke).
const MIDDLE_HALF: float = 5.5
const MIDDLE_DEPTH: float = 1.6
const NARROW_WIDTH: float = 3.2    # how narrow a deck of one trunk, two logs or web is walked (WIDTH_META): its people in two staggered files
## How far below the walk a pier, a column or a leg at a deck's end goes: down past whatever is under the bridge.
const SUPPORT_DEPTH: float = 9.0

static func build_placeholder(view: RoomObjectView, variant: String) -> void:
	match variant:
		"trunk":
			build_trunk(view)
		"two_logs": TwoLogBridge.build(view)
		"web":
			build_web(view)
		"stone_bare":
			build_stone_deck(view, false, DECK_LENGTH, WayShape.DECK_WIDTH, false)
		"stone_arch":
			build_stone_deck(view, false, DECK_LENGTH, WayShape.DECK_WIDTH)
			build_arch_under(view, deck_stone(false), 3.2)
		"stone_piers":
			build_stone_deck(view, false, DECK_LENGTH, WayShape.DECK_WIDTH)
			build_arch_under(view, deck_stone(false), 3.6)
			build_end_piers(view, deck_stone(false), true)
		"viaduct", "viaduct_ruined":
			ViaductBridge.build(view, variant == "viaduct_ruined")
		"stone_ruined":
			build_stone_ruined(view)
		"plank_ruined":
			build_ruined_planks(view, DECK_LENGTH, WayShape.DECK_WIDTH, LandCodecs.DECK_THICKNESS)
			for z: float in [-WayShape.DECK_WIDTH / 2 + 0.1, WayShape.DECK_WIDTH / 2 - 0.1]:
				# What is left of a rail: a post here and there, leaning, no rail along them.
				for x: float in edge_posts(view, z, [-7.7, -3.1, 2.3, 6.9]):
					var post: MeshInstance3D = view.box(Vector3(x, 0.45, z), Vector3(0.16, 0.9, 0.16), view.material(Color(0.3, 0.26, 0.21)))
					post.rotation.x = 0.18 * (1.0 if ruin_pick(int(x * 10.0), 2) == 0 else -1.0)
		"elven":
			build_elven(view)

## One great fallen trunk from bank to bank (the Mighty Tree Bridge 116166, the oak over the Limlight 21229): its top worn
## flat where feet cross, NARROW_WIDTH wide, bark round the rest, an elliptic section no deeper than MIDDLE_DEPTH; the
## root plate stands up out in one bank past the deck's end and the broken crown's stubs reach into the other.
static func build_trunk(view: RoomObjectView) -> void:
	view.set_meta(WIDTH_META, NARROW_WIDTH)
	var bark: Material = Palette.shade(null, Color(0.33, 0.27, 0.2), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	var worn: Material = view.material(Color(0.47, 0.39, 0.29))
	var half_wide: float = NARROW_WIDTH / 2.0 + 0.45
	var deep: float = 0.9
	var centre: float = -0.55
	var reach: float = DECK_LENGTH / 2.0 + 1.2
	var rings: Array[PackedVector2Array] = []
	var xs := PackedFloat32Array()
	var steps: int = 24
	for i: int in range(steps + 1):
		var x: float = -reach + 2.0 * reach * i / steps
		xs.append(x)
		# Thicker towards the root end (+X), a little uneven.
		var swell: float = 1.0 + 0.12 * (x + reach) / (2.0 * reach) + 0.05 * (rock_noise(x * 0.4, 2.2) - 0.5)
		var ring := PackedVector2Array()
		for j: int in range(16):
			var angle: float = TAU * j / 16.0
			ring.append(Vector2(cos(angle) * half_wide * swell, minf(centre + sin(angle) * deep * swell, -UNDER_WALK)))
		rings.append(ring)
	add_natural_mesh(view, rings, xs, 0, 16, bark, true)
	# The worn walk along its top.
	view.box(Vector3(0, -UNDER_WALK, 0), Vector3(DECK_LENGTH + 1.0, 2.0 * UNDER_WALK, NARROW_WIDTH - 0.2), worn)
	# The root plate, out past the deck's end in the bank, sunk so that its top stays under the walk onto the trunk, roots
	# splaying from it into the ground.
	var plate: MeshInstance3D = view.cylinder(Vector3(reach + 0.4, -1.3, 0), 1.5, 0.7, bark)
	plate.rotation.z = PI / 2
	for k: int in range(6):
		var angle: float = TAU * k / 6.0 + 0.4
		var root: MeshInstance3D = view.cylinder(Vector3(reach + 0.6, -1.3 + minf(sin(angle), 0.2) * 1.2, cos(angle) * 1.4), 0.18, 1.2, bark, 0.06)
		root.rotation.z = PI / 2 + 0.5
	# The broken crown's stubs past the other end.
	for k: int in range(3):
		var stub: MeshInstance3D = view.cylinder(Vector3(-reach - 0.3, -0.9 + 0.2 * k, (k - 1) * 1.1), 0.3 - 0.06 * k, 1.8, bark, 0.12)
		stub.rotation.z = PI / 2 - 0.6 + 0.3 * k

## A bridge of spider web slung between two trees (An Arching Web Bridge 108045, Precarious Passage 106515): a walk of grey
## silk NARROW_WIDTH wide woven of strands along and across it, ragged at its edges, and guy threads running up from its
## edges into the boughs over its ends. No wood, no rope, no posts.
static func build_web(view: RoomObjectView) -> void:
	view.set_meta(WIDTH_META, NARROW_WIDTH)
	var silk: StandardMaterial3D = view.material(Color(0.62, 0.62, 0.6), 0.6)
	var dull: StandardMaterial3D = view.material(Color(0.5, 0.5, 0.48), 0.7)
	view.box(Vector3(0, -0.03 - 2.0 * UNDER_WALK, 0), Vector3(DECK_LENGTH, 0.06, NARROW_WIDTH - 0.4), dull)
	for k: int in range(9):
		var z: float = -NARROW_WIDTH / 2 + 0.2 + (NARROW_WIDTH - 0.4) * k / 8.0
		view.box(Vector3(0, 0.0, z), Vector3(DECK_LENGTH + 0.4, 0.05, 0.06), silk)
	for k: int in range(int(DECK_LENGTH / 0.7)):
		var x: float = -DECK_LENGTH / 2 + 0.35 + 0.7 * k
		var ragged: float = 0.25 * ruin_pick(k, 3)
		view.box(Vector3(x, -UNDER_WALK, 0), Vector3(0.05, 0.05, NARROW_WIDTH + 0.2 - ragged), silk)
	for side: float in [-1.0, 1.0]:
		for x: float in [-6.5, -3.0, 0.5, 4.0, 7.0]:
			var thread: MeshInstance3D = view.box(Vector3(x * 0.92 + 0.6 * signf(x), 2.2, side * (NARROW_WIDTH / 2 + 0.5)),
				Vector3(0.04, 4.6, 0.04), silk)
			thread.rotation.x = side * 0.22
			thread.rotation.z = -signf(x) * 0.18

## Under a stone deck, one arch from bank to bank: a solid of the deck's stone down to its soffit, which is MIDDLE_DEPTH
## under the walk at the most within MIDDLE_HALF of the middle and drops to `spring` under it at the deck's ends, where its
## legs meet the banks; drawn in slices along the deck so that BridgeArch bends it with the rest.
static func build_arch_under(view: RoomObjectView, surface: Material, spring: float) -> void:
	var slices: int = 16
	var crown: float = 0.75
	for i: int in range(slices):
		var x: float = -DECK_LENGTH / 2 + DECK_LENGTH * (i + 0.5) / slices
		var t: float = absf(x) / (DECK_LENGTH / 2)
		# A segmental arch's soffit: shallow over the middle, falling fast towards the ends.
		var soffit: float = crown + (spring - crown) * (1.0 - sqrt(maxf(1.0 - t * t, 0.0)))
		if absf(x) < MIDDLE_HALF:
			soffit = minf(soffit, MIDDLE_DEPTH)
		var top: float = 0.4
		view.box(Vector3(x, -(top + soffit) / 2, 0), Vector3(DECK_LENGTH / slices + 0.02, soffit - top, WayShape.DECK_WIDTH - 0.1), surface)
	# The ring of voussoirs on either face, a shade darker, just proud of it.
	var ring: Material = Palette.shade(null, Color(0.36, 0.36, 0.34), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	for z: float in [-WayShape.DECK_WIDTH / 2 + 0.02, WayShape.DECK_WIDTH / 2 - 0.02]:
		for i: int in range(slices):
			var x: float = -DECK_LENGTH / 2 + DECK_LENGTH * (i + 0.5) / slices
			var t: float = absf(x) / (DECK_LENGTH / 2)
			var soffit: float = crown + (spring - crown) * (1.0 - sqrt(maxf(1.0 - t * t, 0.0)))
			if absf(x) < MIDDLE_HALF:
				soffit = minf(soffit, MIDDLE_DEPTH)
			view.box(Vector3(x, -soffit + 0.25, z), Vector3(DECK_LENGTH / slices + 0.02, 0.5, 0.12), ring)

## A pier at each end of the deck, at the cell's edge and down past what the bridge crosses, with a pointed cutwater up-
## and downstream (`cutwaters`): where a great bridge of several arches has its piers, the next arch beyond in the
## neighbour's cell.
static func build_end_piers(view: RoomObjectView, surface: Material, cutwaters: bool) -> void:
	for x: float in [-DECK_LENGTH / 2 + 0.9, DECK_LENGTH / 2 - 0.9]:
		view.box(Vector3(x, -UNDER_WALK - SUPPORT_DEPTH / 2, 0), Vector3(1.8, SUPPORT_DEPTH, WayShape.DECK_WIDTH + 0.4), surface)
		if cutwaters:
			for side: float in [-1.0, 1.0]:
				var nose: MeshInstance3D = view.box(Vector3(x, -SUPPORT_DEPTH / 2 - 0.5, side * (WayShape.DECK_WIDTH / 2 + 0.55)),
					Vector3(1.3, SUPPORT_DEPTH - 1.0, 1.3), surface)
				nose.rotation.y = PI / 4

## A stone bridge half fallen (the Crumbled Bridge 12637, the stubs over Durin's Chimney): the paving whole where it is
## walked, the parapet gapped and broken down, blocks fallen on the deck by its edges, and under it the arch's legs at the
## ends only, the middle of the arch gone.
static func build_stone_ruined(view: RoomObjectView) -> void:
	view.box(Vector3(0, -0.2, 0), Vector3(DECK_LENGTH, 0.4, WayShape.DECK_WIDTH), deck_stone(false, true))
	var stone: Material = deck_stone(false)
	for z: float in [-WayShape.DECK_WIDTH / 2 + 0.15, WayShape.DECK_WIDTH / 2 - 0.15]:
		for k: int in range(8):
			var pick: int = ruin_pick(k + (0 if z < 0.0 else 30), 3)
			if pick == 0:
				continue
			view.box(Vector3(-7.0 + 2.0 * k, 0.12 * pick, z), Vector3(1.8, 0.24 * pick, 0.3), stone)
	for k: int in range(5):
		var block: MeshInstance3D = view.box(Vector3(-6.0 + 3.0 * k, 0.15, (WayShape.DECK_WIDTH / 2 - 0.6) * (1.0 if k % 2 == 0 else -1.0)),
			Vector3(0.5, 0.3, 0.4), stone)
		block.rotation.y = 0.5 * k
	for x: float in [-DECK_LENGTH / 2 + 1.0, DECK_LENGTH / 2 - 1.0]:
		var leg: MeshInstance3D = view.box(Vector3(x, -2.0, 0), Vector3(2.0, 3.2, WayShape.DECK_WIDTH - 0.2), stone)
		leg.rotation.z = 0.1 * signf(x)

## An Elven bridge of white stone (A Graceful Bridge 21966, the Arched Bridge at Caras Galadhon 21954, the High, White
## Bridge 105228): a pale slab, a low rail of white stone with a thin line of silver along its top, no posts, and a light
## arch under it.
static func build_elven(view: RoomObjectView) -> void:
	var white: Material = deck_stone(true)
	view.box(Vector3(0, -0.2, 0), Vector3(DECK_LENGTH, 0.4, WayShape.DECK_WIDTH), deck_stone(true, true))
	var silver: StandardMaterial3D = view.material(Color(0.78, 0.8, 0.83), 0.4, 0, 0.35)
	for z: float in [-WayShape.DECK_WIDTH / 2 + 0.12, WayShape.DECK_WIDTH / 2 - 0.12]:
		for run: Vector2 in rail_runs(view, z):
			view.box(Vector3((run.x + run.y) / 2, 0.35, z), Vector3(run.y - run.x, 0.7, 0.18), white)
			view.box(Vector3((run.x + run.y) / 2, 0.72, z), Vector3(run.y - run.x, 0.04, 0.22), silver)
	build_arch_under(view, white, 2.4)

## A bridge of silvery metal, the Gleaming Bridge's "slender bridge of silvery metal" (1817) and the Gilded Suspension
## Bridge's "iron slats ... fine silver folded over" (13361, 13367): slats across the way on two beams, and slender
## posts and rails, all pale metal. They were planks and the iron bridge's dark grey (the user's bridge survey,
## 2026-09-30: "names/descriptions saying stone, marble, white, gleaming, iron, gilded ... should pick the matching
## variant"). Only a little metallic: Forward+ has little to reflect over the map, and a mirror-like metal read dark.
static func build_bridge_silver(view: RoomObjectView) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.74, 0.76, 0.79), 0.4, 0, 0.35), view.material(Color(0.66, 0.68, 0.72), 0.4, 0, 0.35)]
	var count: int = int(DECK_LENGTH / 0.5)
	for i: int in range(count):
		view.box(Vector3(-DECK_LENGTH / 2 + 0.25 + i * 0.5, -0.06, 0), Vector3(0.44, 0.12, WayShape.DECK_WIDTH), shades[i % 2])
	for z: float in [-WayShape.DECK_WIDTH / 2 + 0.3, WayShape.DECK_WIDTH / 2 - 0.3]:
		view.box(Vector3(0, -0.24, z), Vector3(DECK_LENGTH, 0.24, 0.3), shades[1])
	for z: float in [-WayShape.DECK_WIDTH / 2 + 0.1, WayShape.DECK_WIDTH / 2 - 0.1]:
		for x: float in edge_posts(view, z, [-7.75, -5.0, -2.5, 0.0, 2.5, 5.0, 7.75]):
			view.box(Vector3(x, 0.55, z), Vector3(0.08, 1.1, 0.08), shades[0])
		for run: Vector2 in rail_runs(view, z):
			view.box(Vector3((run.x + run.y) / 2, 1.08, z), Vector3(run.y - run.x, 0.05, 0.08), shades[0])
			view.box(Vector3((run.x + run.y) / 2, 0.62, z), Vector3(run.y - run.x, 0.03, 0.05), shades[0])

## A natural bridge of rock (MAPEDIT.26, A Natural Bridge over a Fissure, 17898: "Natural rock arch twenty feet wide,
## grass and flowers on top"; it was the stone bridge's paved slab and parapet): one closed mass of rock, turf on its top
## where the words say grass, no paving and no parapet, its outline wandering (nothing natural on a straight line) but never
## inside the deck's width, thin at the crown and thickening into haunches at its ends, its underside rough. Under it the
## bridge's abutments are the arch's rough legs (BridgeAbutment, the "natural" look). Its ends run on past the deck's into
## the banks, sunk under their ground.
## How far its sides wander out past the deck's edge, how much it widens where it meets the banks, how far the ends run on
## past the deck's into the banks and how deep under the deck's level they end there, and the cross-sections along it.
## It was 3.2 a side at its waist, inside the deck's 6: the figures on the deck stood over the air beside it, and the land
## and the water showed through between its edge and the parapet's line ("The bridge is not 'full'. You can see through",
## the user at A Sloping Bridge, 8088).
const NATURAL_WANDER: float = 1.0
const NATURAL_FLARE: float = 0.8
const NATURAL_REACH: float = 1.6
const NATURAL_SINK: float = 0.6
const NATURAL_STEPS: int = 36
## The points of a cross-section's top, edge to edge.
const NATURAL_ACROSS: int = 8

static func build_bridge_natural(view: RoomObjectView, turfed: bool = false) -> void:
	# A rough slab of the land's own rock (D4, the user, 2026-10-17: "a rough granite slab ... uneven top and broken edges, no
	# rails, thicker in the middle, its ends merging into the rock of both banks"): the cliffs' rock look, no turf. Thick at the
	# crown, thinner towards the banks, and at each end it flares down into the bank's rock.
	# Where the words give it grass and flowers on top ("Natural rock arch twenty feet wide, grass and flowers on top", 17898), a
	# crown of turf stays; else bare rock.
	var top_rock: Material = Palette.shade(null, Color("535c43"), Palette.SATURATION, 0.0, Palette.DETAIL_NONE) if turfed \
		else Palette.shade(null, Color(0.50, 0.48, 0.44), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	var rock: Material = Palette.shade(null, Color(0.42, 0.40, 0.36), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	var half_deck: float = WayShape.DECK_WIDTH / 2.0
	var reach: float = DECK_LENGTH / 2.0 + NATURAL_REACH
	# Each cross-section is one closed ring in the prop's (z, y): its top from the near edge to the far one (NATURAL_ACROSS + 1
	# points), then down the far side, back along the underside and up the near side. Neighbouring rings are joined all round
	# and the two end rings are capped, so the slab is a closed solid: from no side does anything show through it.
	var rings: Array[PackedVector2Array] = []
	var xs := PackedFloat32Array()
	for i: int in range(NATURAL_STEPS + 1):
		var x: float = -reach + 2.0 * reach * i / NATURAL_STEPS
		xs.append(x)
		var t: float = clampf(absf(x) / (DECK_LENGTH / 2.0), 0.0, 1.0)
		# How far past the deck's end, into the bank: 0 on the deck, 1 at the slab's end.
		var past: float = clampf((absf(x) - DECK_LENGTH / 2.0) / NATURAL_REACH, 0.0, 1.0)
		# On the deck its top is the floor's level; past the deck's end it goes down into the bank, NATURAL_SINK under it.
		var top: float = -NATURAL_SINK * smoothstep(0.0, 1.0, past)
		# Broken edges: the sides wander and bite, but only outwards of the deck's edge, and widen where they meet the banks.
		var spread: float = smoothstep(0.75, 1.0, t)
		var near: float = half_deck + NATURAL_WANDER * rock_noise(x * 0.31, 1.7) + 0.3 * maxf(rock_noise(x * 0.9, 3.1) - 0.5, 0.0) \
			+ NATURAL_FLARE * spread
		var far: float = half_deck + NATURAL_WANDER * rock_noise(x * 0.31, 8.3) + 0.3 * maxf(rock_noise(x * 0.9, 7.7) - 0.5, 0.0) \
			+ NATURAL_FLARE * spread
		# Thickest at the crown (the middle), thin in between, and flaring down into the banks' rock at both ends.
		var bottom: float = -(0.55 + 1.5 * (1.0 - t * t)) - 3.2 * smoothstep(0.8, 1.0, t) - 0.35 * rock_noise(x * 0.5, 4.2) - 0.8 * past
		var ring := PackedVector2Array()
		for j: int in range(NATURAL_ACROSS + 1):
			var s: float = float(j) / NATURAL_ACROSS
			var z: float = lerpf(-near, far, s)
			var edge: float = absf(s - 0.5) * 2.0
			# An uneven top, the edges chipped down; on the deck's own width it stays within 0.1 of the floor's level.
			var chip: float = 0.12 * smoothstep(0.85, 1.0, edge) * (0.5 + rock_noise(x * 0.6, z * 0.4)) if absf(z) > half_deck else 0.0
			ring.append(Vector2(z, minf(top + 0.16 * (rock_noise(x * 0.9, z * 0.9) - 0.5), 0.08) - chip))
		var height: float = top - bottom
		ring.append(Vector2(far + 0.2 + 0.3 * rock_noise(x * 0.6, 2.9), top - 0.45))
		ring.append(Vector2(far + 0.1 + 0.4 * rock_noise(x * 0.45, 5.1), top - height * 0.45))
		ring.append(Vector2(far * (0.8 + 0.1 * rock_noise(x * 0.5, 6.6)), bottom + 0.2))
		for k: int in range(1, 6):
			var z: float = lerpf(far * 0.7, -near * 0.7, k / 6.0)
			ring.append(Vector2(z, bottom - 0.35 * rock_noise(x * 0.8, z * 0.8 + 11.0)))
		ring.append(Vector2(-near * (0.8 + 0.1 * rock_noise(x * 0.5, 9.4)), bottom + 0.2))
		ring.append(Vector2(-near - 0.1 - 0.4 * rock_noise(x * 0.45, 12.7), top - height * 0.45))
		ring.append(Vector2(-near - 0.2 - 0.3 * rock_noise(x * 0.6, 14.3), top - 0.45))
		rings.append(ring)
	add_natural_mesh(view, rings, xs, 0, NATURAL_ACROSS, top_rock, false)
	add_natural_mesh(view, rings, xs, NATURAL_ACROSS, rings[0].size(), rock, true)

## The band of the closed rings `rings` at `xs` along the prop's X between their points `from` and `to` (each segment from a
## point to the next, the last back to the first), each quad wound to face out of the ring by the ring's own turn (its signed
## area), not towards its middle, which a ring that is not convex sends the wrong way; drawn flat-shaded in `surface`.
## `capped` closes the two end rings too, whole.
static func add_natural_mesh(view: RoomObjectView, rings: Array[PackedVector2Array], xs: PackedFloat32Array, from: int, to: int, surface: Material, capped: bool) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flat-shaded faces, as the land's rock is drawn.
	tool.set_smooth_group(-1)
	var at := func(i: int, j: int) -> Vector3:
		var point: Vector2 = rings[i][j % rings[i].size()]
		return Vector3(xs[i], point.y, point.x)
	for i: int in range(rings.size() - 1):
		var ring: PackedVector2Array = rings[i]
		var count: int = ring.size()
		# Twice the signed area in (z, y): > 0 for a ring that turns counter-clockwise, whose outside is to the right of each edge.
		var area: float = 0.0
		for j: int in range(count):
			var p: Vector2 = ring[j]
			var q: Vector2 = ring[(j + 1) % count]
			area += p.x * q.y - q.x * p.y
		var turn: float = 1.0 if area > 0.0 else -1.0
		for j: int in range(from, to):
			var along: Vector2 = (ring[(j + 1) % count] + rings[i + 1][(j + 1) % count]) - (ring[j % count] + rings[i + 1][j % count])
			var out := Vector2(along.y, -along.x) * turn
			var corner_a: Vector3 = at.call(i, j)
			var corner_b: Vector3 = at.call(i, j + 1)
			var corner_c: Vector3 = at.call(i + 1, j + 1)
			var corner_d: Vector3 = at.call(i + 1, j)
			natural_quad(tool, corner_a, corner_b, corner_c, corner_d, Vector3(0.0, out.y, out.x))
	if capped:
		for end: int in [0, rings.size() - 1]:
			var ring: PackedVector2Array = rings[end]
			var centre := Vector2.ZERO
			for point: Vector2 in ring:
				centre += point
			centre /= ring.size()
			var facing := Vector3(-1.0 if end == 0 else 1.0, 0.0, 0.0)
			for j: int in range(ring.size()):
				var edge_a: Vector3 = at.call(end, j)
				var edge_b: Vector3 = at.call(end, j + 1)
				natural_triangle(tool, Vector3(xs[end], centre.y, centre.x), edge_a, edge_b, facing)
	tool.generate_normals()
	var piece := MeshInstance3D.new()
	piece.mesh = tool.commit()
	piece.material_override = surface
	view.add_child(piece)

static func natural_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3) -> void:
	natural_triangle(tool, a, b, c, facing)
	natural_triangle(tool, a, c, d, facing)

## A triangle wound so that its front is on the side of `facing` (Godot's front faces are clockwise as seen).
static func natural_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	if (b - a).cross(c - a).dot(facing) > 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

## A smooth value noise, 0 to 1, for the rough rock of a natural bridge and its legs (BridgeAbutment): the same on
## every machine and every build.
## The salt of the rock noise's lattice (ValueHash.lattice() offset), so that it is not the land's.
const ROCK_SALT: int = 1013904223

static func rock_noise(x: float, y: float) -> float:
	var i: int = floori(x)
	var j: int = floori(y)
	var fx: float = x - i
	var fy: float = y - j
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(ValueHash.lattice(i, j, ROCK_SALT), ValueHash.lattice(i + 1, j, ROCK_SALT), fx), lerpf(ValueHash.lattice(i, j + 1, ROCK_SALT), ValueHash.lattice(i + 1, j + 1, ROCK_SALT), fx), fy)

## A covered bridge's variant begins so: "covered" alone is the plank deck under a timber roof, "covered_log" the
## log deck under a canopy of hides, "covered_hide" the plank deck under one, "covered_marble" the marble deck under
## an arched roof of white tile (build_bridge_cover()).
const COVERED: String = "covered"
## The roof over a covered bridge: its posts' tops (the eaves) and its ridge over the deck, under the next storey
## (Grid.LEVEL_HEIGHT, 4.6), and how far inside the deck's edges and ends its eaves and ends stop: reaching
## 0.45 past them, the roof stood out over the banks and over the corridor beside On a Graceful Bridge (the user,
## 2026-09-30: keep a roof within the deck). The posts stand at these places along the deck, three bays of about five.
const COVER_EAVE: float = 3.0
const COVER_RIDGE: float = 4.2
const COVER_INSET: float = 0.1
const COVER_POSTS: Array[float] = [-7.7, -2.6, 2.6, 7.7]
## What stands over a covered bridge's deck and comes off while the character is on it (WallFade.update_cover()),
## so that the orbit camera looks down onto whoever is there, as a lid comes off over the room it roofs (MapRoof);
## the posts stay. In first person it stays on, overhead.
const COVER_NODE: String = "CoveredRoof"

## The roof of a covered bridge, over a deck `deck` names (COVERED): the Covered Bridge over a Confluence's roof
## "added overhead" (117014), timber on posts; the hides "strung together above the bridge ... supporting poles"
## (118835) and the "canopy of animal pelts ... supported only by stakes" (118836), sagging between their poles;
## On a Graceful Bridge's "arched roof of white tile" over white marble railings (111186), a shallow vault on
## columns. They were open decks: "Covered" in the name and no roof (the user's bridge survey, 2026-09-30). Posts
## are left out where the rail is open for a way down beside the deck (edge_posts()).
static func build_bridge_cover(view: RoomObjectView, deck: String) -> void:
	var roof := Node3D.new()
	roof.name = COVER_NODE
	view.add_child(roof)
	var edge: float = WayShape.DECK_WIDTH / 2 - 0.25
	match deck:
		"marble":
			var column: Material = deck_stone(true)
			for z: float in [-edge, edge]:
				for x: float in edge_posts(view, z, COVER_POSTS):
					view.cylinder(Vector3(x, COVER_EAVE / 2, z), 0.24, COVER_EAVE, column)
					view.box(Vector3(x, COVER_EAVE - 0.12, z), Vector3(0.62, 0.24, 0.62), column)
			# A shallow vault across the deck, in strips along it: a circle's arc from eave to eave, 1.3 high.
			var tile: Material = Palette.shade(null, Color(0.86, 0.85, 0.82), Palette.SATURATION, 0.0, Palette.DETAIL_SLATE)
			var half: float = WayShape.DECK_WIDTH / 2 - COVER_INSET - 0.1
			var rise: float = 1.3
			var radius: float = (half * half + rise * rise) / (2.0 * rise)
			var reach: float = asin(half / radius)
			var strips: int = 9
			for i: int in range(strips):
				var angle: float = -reach + 2.0 * reach * (i + 0.5) / strips
				var width: float = 2.0 * radius * sin(reach / strips) + 0.06
				var strip: MeshInstance3D = cover_piece(view, roof, view.box(Vector3(0, COVER_EAVE + rise - radius * (1.0 - cos(angle)) + 0.08,
					radius * sin(angle)), Vector3(DECK_LENGTH - 2.0 * COVER_INSET, 0.16, width), tile))
				strip.rotation.x = angle
			for z: float in [-edge, edge]:
				cover_piece(view, roof, view.box(Vector3(0, COVER_EAVE + 0.06, z), Vector3(DECK_LENGTH, 0.14, 0.34), column))
		"log", "hide":
			var hide: StandardMaterial3D = view.material(Color(0.5, 0.4, 0.29), 0.85, MaterialLibrary.CULL_OFF)
			for z: float in [-edge, edge]:
				for x: float in edge_posts(view, z, COVER_POSTS):
					view.cylinder(Vector3(x, (COVER_EAVE - 0.2) / 2, z), 0.07, COVER_EAVE - 0.2, view.wood)
			var canopy := MeshInstance3D.new()
			canopy.mesh = hide_canopy(WayShape.DECK_WIDTH / 2 - COVER_INSET, COVER_EAVE - 0.3, COVER_EAVE + 0.5)
			canopy.material_override = hide
			roof.add_child(canopy)
		_:
			var shingles: Material = Palette.shade(null, Color(0.45, 0.36, 0.27), Palette.SATURATION, 0.0, Palette.DETAIL_SHINGLES)
			for z: float in [-WayShape.DECK_WIDTH / 2 + 0.1, WayShape.DECK_WIDTH / 2 - 0.1]:
				for x: float in edge_posts(view, z, COVER_POSTS):
					view.box(Vector3(x, COVER_EAVE / 2, z), Vector3(0.2, COVER_EAVE, 0.2), view.wood)
			for x: float in COVER_POSTS:
				cover_piece(view, roof, view.box(Vector3(x, COVER_EAVE + 0.09, 0), Vector3(0.18, 0.18, WayShape.DECK_WIDTH), view.wood))
			cover_piece(view, roof, view.box(Vector3(0, COVER_RIDGE, 0), Vector3(DECK_LENGTH - 2.0 * COVER_INSET, 0.2, 0.2), view.wood))
			var run: float = WayShape.DECK_WIDTH / 2 - COVER_INSET
			var rise: float = COVER_RIDGE - COVER_EAVE
			var slope: float = atan2(rise, run)
			for side: float in [-1.0, 1.0]:
				var slab: MeshInstance3D = cover_piece(view, roof, view.box(Vector3(0, COVER_EAVE + rise / 2 + 0.1, side * run / 2),
					Vector3(DECK_LENGTH - 2.0 * COVER_INSET, 0.12, sqrt(run * run + rise * rise)), shingles))
				slab.rotation.x = side * slope

## Moves a piece just built (box(), cylinder()) under a covered bridge's roof node, and hands it back.
static func cover_piece(view: RoomObjectView, roof: Node3D, piece: MeshInstance3D) -> MeshInstance3D:
	view.remove_child(piece)
	roof.add_child(piece)
	return piece

## Hides sewn together and stretched over the deck from pole to pole (build_bridge_cover()): a low ridge along the
## middle, `eave` high at `half` either side and `ridge` over the middle, sagging between the poles (COVER_POSTS)
## and out past the end ones, drawn both ways so that it reads from under it in first person.
static func hide_canopy(half: float, eave: float, ridge: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along: int = 32
	var across: int = 8
	var length: float = DECK_LENGTH - 2.0 * COVER_INSET
	var height := func(x: float, z: float) -> float:
		# Between two poles the hide hangs lowest halfway; past the end poles it droops a little further.
		var sag: float = 0.0
		for k: int in range(COVER_POSTS.size() - 1):
			var from: float = COVER_POSTS[k]
			var to: float = COVER_POSTS[k + 1]
			if x >= from and x <= to:
				sag = sin(PI * (x - from) / (to - from)) * 0.35
		if x < COVER_POSTS[0] or x > COVER_POSTS[COVER_POSTS.size() - 1]:
			sag = minf(absf(x) - COVER_POSTS[COVER_POSTS.size() - 1], 0.6) * 0.5
		return lerpf(ridge, eave, absf(z) / half) - sag * (1.0 - 0.4 * absf(z) / half)
	for i: int in range(along):
		for j: int in range(across):
			var x0: float = -length / 2 + length * i / along
			var x1: float = -length / 2 + length * (i + 1) / along
			var z0: float = -half + 2.0 * half * j / across
			var z1: float = -half + 2.0 * half * (j + 1) / across
			var h00: float = height.call(x0, z0)
			var h10: float = height.call(x1, z0)
			var h11: float = height.call(x1, z1)
			var h01: float = height.call(x0, z1)
			var corners: Array[Vector3] = [Vector3(x0, h00, z0), Vector3(x1, h10, z0),
				Vector3(x1, h11, z1), Vector3(x0, h01, z1)]
			for index: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[index])
	tool.generate_normals()
	return tool.commit()

## The stretches along the prop's X a parapet or a rail on the edge at `z` runs, of the deck's length: all of it
## but where it is left open (`openings`), each Vector2(from, to).
static func rail_runs(view: RoomObjectView, z: float, length: float = DECK_LENGTH) -> Array[Vector2]:
	var runs: Array[Vector2] = [Vector2(-length / 2, length / 2)]
	for opening: Vector3 in view.openings:
		if signf(opening.z) != signf(z):
			continue
		var cut: Array[Vector2] = []
		for run: Vector2 in runs:
			if opening.y <= run.x or opening.x >= run.y:
				cut.append(run)
				continue
			if opening.x - run.x > 0.05:
				cut.append(Vector2(run.x, opening.x))
			if run.y - opening.y > 0.05:
				cut.append(Vector2(opening.y, run.y))
		runs = cut
	return runs

## Of the posts along the edge at `z` at `xs`, those not in an opening (`openings`), and a post at each end of a
## stretch an opening leaves, so the parapet or the rail ends at a post where it is left open.
static func edge_posts(view: RoomObjectView, z: float, xs: Array) -> Array[float]:
	var result: Array[float] = []
	for x: Variant in xs:
		var post: float = TypedRead.num_of(x)
		var open: bool = false
		for opening: Vector3 in view.openings:
			if signf(opening.z) == signf(z) and post > opening.x - 0.2 and post < opening.y + 0.2:
				open = true
		if not open:
			result.append(post)
	for opening: Vector3 in view.openings:
		if signf(opening.z) != signf(z):
			continue
		for end: float in [opening.x - 0.1, opening.y + 0.1]:
			if absf(end) < DECK_LENGTH / 2 - 0.2:
				result.append(end)
	return result

## Where bridges meet: a deck reaching all four ways out, with only the corners open to the
## air, marked by a post and a stub of rail each.
static func build_bridge_cross(view: RoomObjectView, variant: String) -> void:
	var half: float = WayShape.DECK_WIDTH / 2
	var reach: float = DECK_LENGTH / 2
	var stonework: bool = variant in ["stone", "marble"]
	if stonework:
		build_stone_deck(view, variant == "marble", DECK_LENGTH, WayShape.DECK_WIDTH)
		for z: float in [-1.0, 1.0]:
			view.box(Vector3(0, -0.2, z * (half + (reach - half) / 2)), Vector3(WayShape.DECK_WIDTH, 0.4, reach - half), deck_stone(variant == "marble", true))
	else:
		build_plank_deck(view, DECK_LENGTH, WayShape.DECK_WIDTH, LandCodecs.DECK_THICKNESS)
		for z: float in [-1.0, 1.0]:
			view.box(Vector3(0, -LandCodecs.DECK_THICKNESS / 2, z * (half + (reach - half) / 2)), Vector3(WayShape.DECK_WIDTH, LandCodecs.DECK_THICKNESS, reach - half), view.material(Color(0.42, 0.31, 0.19)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var corner := Vector3(x * half, 0, z * half)
			if stonework:
				view.box(corner + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5), deck_stone(variant == "marble"))
			else:
				view.box(corner + Vector3(0, 0.55, 0), Vector3(0.16, 1.1, 0.16), view.wood)
				view.box(corner + Vector3(x * (reach - half) / 2, 1.0, 0), Vector3(reach - half, 0.08, 0.1), view.wood)
				view.box(corner + Vector3(0, 1.0, z * (reach - half) / 2), Vector3(0.1, 0.08, reach - half), view.wood)

## A stone bridge's stone, drawn as the walls and roofs are (Palette): muted, with the rock's grain, and flagstones on
## the deck (`paving`). A flat colour in full sun read as white, "as if lacking texture".
static func deck_stone(marble: bool, paving: bool = false) -> Material:
	return Palette.shade(null, Color(0.66, 0.64, 0.6) if marble else Color(0.43, 0.43, 0.4), Palette.SATURATION, 0.0,
		Palette.DETAIL_PAVING if paving else Palette.DETAIL_ROCK)

## An iron bridge's iron (Iron Bridge 238, the Dwarves' work: "can only have come from their mines in the Blue Mountains"), drawn
## as the stone bridge's stone is (Palette): a dark, slightly warm iron grey with the rock's grain, its deck in plates laid in
## courses (`plates`, the paving's), not a flat grey ("Bridge is just gray", the user, 2026-10-25, FIX.271).
const IRON_TINT := Color(0.3, 0.29, 0.28)
static func deck_iron(plates: bool = false) -> Material:
	return Palette.shade(null, IRON_TINT, Palette.SATURATION, 0.0, Palette.DETAIL_PAVING if plates else Palette.DETAIL_ROCK)

## Planks laid across the way, two shades alternating, on two beams along its edges.
static func build_plank_deck(view: RoomObjectView, length: float, width: float, thickness: float) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.42, 0.31, 0.19)), view.material(Color(0.37, 0.27, 0.17))]
	var count: int = int(length / 0.5)
	# The boards touch: a hairline between each, the dark under the deck through it, shimmered as the camera moved (the
	# user at Bridge over a Pool of Darkness 118677, 2026-10-27: "flickers"). The beams stand just clear of the boards.
	for i: int in range(count):
		view.box(Vector3(-length / 2 + 0.25 + i * 0.5, -thickness / 2, 0), Vector3(0.5, thickness, width), shades[i % 2])
	for z: float in [-width / 2 + 0.3, width / 2 - 0.3]:
		view.box(Vector3(0, -thickness - 0.16, z), Vector3(length, 0.3, 0.5), shades[1])

## A slab with a low parapet along either edge, open where `openings` say; none where `parapet_too` is false (a bare span).
static func build_stone_deck(view: RoomObjectView, marble: bool, length: float, width: float, parapet_too: bool = true) -> void:
	view.box(Vector3(0, -0.2, 0), Vector3(length, 0.4, width), deck_stone(marble, true))
	if not parapet_too:
		return
	var parapet: Material = deck_stone(marble)
	for z: float in [-width / 2 + 0.15, width / 2 - 0.15]:
		for run: Vector2 in rail_runs(view, z, length):
			view.box(Vector3((run.x + run.y) / 2, 0.25, z), Vector3(run.y - run.x, 0.5, 0.3), parapet)

## How far a waterfront's pilings and a jetty's stone reach down under its deck, past the water laid under it
## (MapTerrain.waterfront_drop()) and the sea of an instance round it (InstanceSurround).
const PILING_DEPTH: float = 4.5
const MOLE_DEPTH: float = 4.0

## Round pilings along either edge of a pier's deck, from a little over the planks (a post to moor to) down into the
## water, and a beam across the deck's underside between each pair. In ruins (`ruined`) some are gone and some lean.
static func build_pilings(view: RoomObjectView, length: float, width: float, ruined: bool = false) -> void:
	var timber: StandardMaterial3D = view.material(Color(0.24, 0.19, 0.14) if ruined else Color(0.30, 0.22, 0.14))
	var count: int = maxi(2, int(length / 4.0) + 1)
	for i: int in range(count):
		var x: float = -length / 2 + 0.3 + (length - 0.6) * i / (count - 1)
		for edge: int in range(2):
			var z: float = -width / 2 + 0.2 if edge == 0 else width / 2 - 0.2
			var pick: int = ruin_pick(i * 2 + edge, 5)
			if ruined and pick == 0:
				# A stump left in the water where a piling rotted through.
				view.cylinder(Vector3(x, -PILING_DEPTH * 0.5 - 0.6, z), 0.18, PILING_DEPTH - 1.2, timber, 0.12)
				continue
			var piling: MeshInstance3D = view.cylinder(Vector3(x, (0.3 - PILING_DEPTH) / 2, z), 0.2, 0.3 + PILING_DEPTH, timber)
			if ruined and pick == 1:
				piling.rotation.x = 0.12 if edge == 0 else -0.12
		if not ruined or ruin_pick(i, 3) != 0:
			view.box(Vector3(x, -LandCodecs.DECK_THICKNESS - 0.45, 0), Vector3(0.3, 0.3, width - 0.2), timber)

## A fixed pick out of `among` for the `i`th board, log or piling of a ruined deck: the same ruin on every machine and
## every build, with no run of the same pick along the deck (a hash, not a pattern).
static func ruin_pick(i: int, among: int) -> int:
	return int(("ruin:%d" % i).hash() & 0x7fffffff) % among

## A ruined deck's planks (FIX.73's second step): as build_plank_deck()'s, weathered grey-brown, with about one board
## in seven gone, some tilted on the beams, some sunk and some broken short. The deck is still walked at its top.
static func build_ruined_planks(view: RoomObjectView, length: float, width: float, thickness: float) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.33, 0.28, 0.22)), view.material(Color(0.28, 0.24, 0.19)),
		view.material(Color(0.36, 0.31, 0.24))]
	var count: int = int(length / 0.5)
	for i: int in range(count):
		var pick: int = ruin_pick(i, 7)
		if pick == 0:
			continue
		var x: float = -length / 2 + 0.25 + i * 0.5
		var span: float = width
		var shift: float = 0.0
		if pick == 1:
			# Broken short at one end.
			span = width * (0.55 + 0.1 * ruin_pick(i + 100, 3))
			shift = (width - span) / 2 * (1.0 if ruin_pick(i + 200, 2) == 0 else -1.0)
		# Touching where both are there (build_plank_deck()): the gaps are the missing boards.
		var board: MeshInstance3D = view.box(Vector3(x, -thickness / 2 - (0.12 if pick == 2 else 0.0), shift),
			Vector3(0.5, thickness, span), shades[i % 3])
		if pick == 3:
			board.rotation.z = 0.14 if ruin_pick(i + 300, 2) == 0 else -0.14
		elif pick == 4:
			board.rotation.x = 0.05
	for z: float in [-width / 2 + 0.3, width / 2 - 0.3]:
		view.box(Vector3(0, -thickness - 0.16, z), Vector3(length, 0.3, 0.5), shades[1])

## A deck of logs laid side by side across the way, on the pilings' beams (FIX.73's second step, "a huge wooden dock,
## built from heavy logs"); in ruins (`ruined`, "ragged and rotten", "the dock floor is tilted"), blackened, with logs
## gone, some sunk and tilted, their ends ragged.
static func build_log_deck(view: RoomObjectView, length: float, width: float, ruined: bool) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.36, 0.27, 0.17)), view.material(Color(0.31, 0.24, 0.16))]
	if ruined:
		shades = [view.material(Color(0.24, 0.20, 0.16)), view.material(Color(0.20, 0.17, 0.14))]
	var radius: float = 0.4
	var count: int = int(length / (radius * 2))
	for i: int in range(count):
		var pick: int = ruin_pick(i + 500, 6) if ruined else -1
		if pick == 0:
			continue
		var span: float = width - (0.6 * ruin_pick(i + 600, 3) if ruined else 0.0)
		var piece: MeshInstance3D = view.cylinder(Vector3(-length / 2 + radius * (2 * i + 1), -radius - (0.25 if pick == 1 else 0.0),
			(width - span) / 2 * (1.0 if i % 2 == 0 else -1.0)), radius, span, shades[i % 2])
		piece.rotation.x = PI / 2
		if pick == 2:
			piece.rotation.z = 0.1 if i % 2 == 0 else -0.1

## A timber wharf's floor (FIX.73's second step, the user: "Timber wharf where it says planks"): planks over the whole
## room, `size` square, the boards along X (MapRoomView.build_quay_edges() turns it so that they run along the water's
## edge), their top a little over the street's floor at y 0, three shades of weathered wood. A built thing: straight.
const WHARF_TOP: float = 0.05
static func build_wharf_floor(view: RoomObjectView, size: float) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.40, 0.31, 0.21)), view.material(Color(0.35, 0.27, 0.18)),
		view.material(Color(0.38, 0.30, 0.21))]
	var thickness: float = 0.08
	var count: int = int(size / 0.5)
	for i: int in range(count):
		view.box(Vector3(0, WHARF_TOP - thickness / 2, -size / 2 + 0.25 + i * 0.5), Vector3(size, thickness, 0.48), shades[(i * 2) % 3])

## A timber wharf's edge along one of its water sides (FIX.73's second step: "planks to the water's edge on pilings, no
## stone face"), in the frame build_quay_edge() has (the side along X, `length` long, the water towards +Z past z 0,
## the floor at y 0): a face of timber boards from the floor down into the water, round pilings before it in the water
## every two units, the edge board over them reaching a little out over the water, and every fourth piling standing up
## over the planks as a post to moor to.
static func build_wharf_edge(view: RoomObjectView, length: float) -> void:
	# An elven wharf: sections of the elven jetty along its water side, the deck reaching out over the water.
	if view.elven_waterfront and elven_sections(view, "Jetty", length, ELVEN_JETTY_WIDTH / 2):
		return
	var timber: StandardMaterial3D = view.material(Color(0.30, 0.22, 0.14))
	var wet: Array[StandardMaterial3D] = [view.material(Color(0.25, 0.20, 0.14)), view.material(Color(0.22, 0.18, 0.13))]
	var panels: int = int(length / 2.0)
	for i: int in range(panels):
		view.box(Vector3(-length / 2 + 1.0 + i * 2.0, -QUAY_DEPTH / 2, -0.1), Vector3(1.98, QUAY_DEPTH, 0.16), wet[i % 2])
	for y: float in [-0.55, -1.6]:
		view.box(Vector3(0, y, 0.04), Vector3(length, 0.22, 0.12), timber)
	var count: int = int(length / 2.0) + 1
	for i: int in range(count):
		var x: float = clampf(-length / 2 + i * 2.0, -length / 2 + 0.25, length / 2 - 0.25)
		var top: float = 0.55 if i % 4 == 2 else -0.05
		var bottom: float = -QUAY_DEPTH - 0.5
		view.cylinder(Vector3(x, (top + bottom) / 2, 0.3), 0.18, top - bottom, timber)
	view.box(Vector3(0, WHARF_TOP - 0.05, 0.15), Vector3(length, 0.1, 0.62), wet[0])

## A ferry's hull (the "ferry_hull" bridge, TODO FIX.113): in the bridge's frame, x along its ways (from bank to bank)
## and z along the river, a deck FERRY_BEAM across the river and FERRY_LENGTH along it, of boards laid across, on a
## dark hull reaching FERRY_DRAFT down into the water; bulwarks along its long sides, open in the middle where a
## gangplank FERRY_PLANK long runs out to each bank, a little down to it. The hull's ends are the room's bulwarks along
## its water sides (MapRoomView.build_vessel_rails(), at the hull's ends). The rest of the cell is the river's own
## water and banks (the river room under it, LayoutLand.rivers_under()).
const FERRY_BEAM: float = 4.0
const FERRY_LENGTH: float = 10.0
const FERRY_DRAFT: float = 0.9
const FERRY_PLANK: float = 3.4
const FERRY_PLANK_WIDTH: float = 1.3
static func build_ferry_hull(view: RoomObjectView) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.42, 0.31, 0.19)), view.material(Color(0.37, 0.27, 0.17))]
	var hull: StandardMaterial3D = view.material(Color(0.24, 0.19, 0.14))
	var count: int = int(FERRY_LENGTH / 0.5)
	for i: int in range(count):
		view.box(Vector3(0, -LandCodecs.DECK_THICKNESS / 2, -FERRY_LENGTH / 2 + 0.25 + i * 0.5), Vector3(FERRY_BEAM, LandCodecs.DECK_THICKNESS, 0.48), shades[i % 2])
	for x: float in [-FERRY_BEAM / 2 + 0.1, FERRY_BEAM / 2 - 0.1]:
		view.box(Vector3(x, -LandCodecs.DECK_THICKNESS - FERRY_DRAFT / 2, 0), Vector3(0.2, FERRY_DRAFT, FERRY_LENGTH), hull)
	for z: float in [-FERRY_LENGTH / 2 + 0.1, FERRY_LENGTH / 2 - 0.1]:
		view.box(Vector3(0, -LandCodecs.DECK_THICKNESS - FERRY_DRAFT / 2, z), Vector3(FERRY_BEAM, FERRY_DRAFT, 0.2), hull)
	# The bulwarks along the long sides, either side of the gangplank's gap.
	var gap: float = FERRY_PLANK_WIDTH / 2 + 0.3
	var run: float = FERRY_LENGTH / 2 - gap
	var timber: StandardMaterial3D = view.material(Color(0.27, 0.20, 0.13))
	for x: float in [-FERRY_BEAM / 2 + 0.12, FERRY_BEAM / 2 - 0.12]:
		for sign: float in [-1.0, 1.0]:
			var middle: float = sign * (gap + run / 2)
			view.box(Vector3(x, BULWARK_HEIGHT * 0.45, middle), Vector3(0.1, BULWARK_HEIGHT * 0.9, run), shades[1])
			view.box(Vector3(x, BULWARK_HEIGHT + 0.05, middle), Vector3(0.3, 0.1, run), timber)
	# A gangplank out of each long side to the bank, tilted down a little (FERRY_PLANK_TILT), on two stringers.
	for sign: float in [-1.0, 1.0]:
		var boards: int = int(FERRY_PLANK / 0.4)
		for i: int in range(boards):
			var along: float = 0.2 + i * 0.4
			var board: MeshInstance3D = view.box(Vector3(sign * (FERRY_BEAM / 2 + along), -0.05 - along * tan(FERRY_PLANK_TILT), 0),
				Vector3(0.36, 0.08, FERRY_PLANK_WIDTH), shades[i % 2])
			board.rotation.z = sign * -FERRY_PLANK_TILT
		for z: float in [-FERRY_PLANK_WIDTH / 2 + 0.08, FERRY_PLANK_WIDTH / 2 - 0.08]:
			var half: float = FERRY_PLANK / 2
			var stringer: MeshInstance3D = view.box(Vector3(sign * (FERRY_BEAM / 2 + half), -0.13 - half * tan(FERRY_PLANK_TILT), z),
				Vector3(FERRY_PLANK, 0.1, 0.12), timber)
			stringer.rotation.z = sign * -FERRY_PLANK_TILT
const FERRY_PLANK_TILT: float = 0.12

## How far a vessel's hull reaches down under its deck (the "ship_deck" bridge): past the sea SeaLevel lays SEA_DROP
## under a waterfront's floor.
const HULL_DEPTH: float = 2.4
## How high a vessel's bulwark stands over its deck.
const BULWARK_HEIGHT: float = 0.9

## A vessel's bulwark along one outboard side of its deck (TODO FIX.77: "rails or gunwales instead of walls"), in the
## frame build_quay_edge() has: along x, the deck inboard at -z, standing on the deck's edge. Planking between stout
## timbers with a cap rail, as high as a man's waist, so that the deck reads as a ship's and the sea shows over it.
static func build_bulwark(view: RoomObjectView, length: float) -> void:
	var planking: Array[StandardMaterial3D] = [view.material(Color(0.36, 0.27, 0.18)), view.material(Color(0.31, 0.24, 0.16))]
	var timber: StandardMaterial3D = view.material(Color(0.27, 0.20, 0.13))
	for row: int in range(2):
		view.box(Vector3(0, BULWARK_HEIGHT * (0.25 + 0.5 * row), -0.12), Vector3(length, BULWARK_HEIGHT * 0.48, 0.1), planking[row])
	var posts: int = int(length / 2.0) + 1
	for i: int in range(posts):
		var x: float = clampf(-length / 2 + i * 2.0, -length / 2 + 0.12, length / 2 - 0.12)
		view.box(Vector3(x, BULWARK_HEIGHT / 2, -0.22), Vector3(0.18, BULWARK_HEIGHT, 0.18), timber)
	view.box(Vector3(0, BULWARK_HEIGHT + 0.05, -0.15), Vector3(length, 0.1, 0.34), timber)

## A landing inside a room at its water (FIX.73's second step, the user: "Give them a small landing"), for a waterfront
## indoors or under rock, in the frame build_quay_edge() has but with the water inside the room: a band of still dark
## water INSIDE_WATER deep along the side (z from -INSIDE_WATER to the wall at 0), and at its inner edge a short landing:
## of `stone`, a coping with two bollards ("ripples keep coming in against the stones"); of planks, a landing stage
## along the band's edge and a short pier from its middle out over the water towards the side, where the way into the
## water is, on posts. The walls stand as they are.
const INSIDE_WATER: float = 4.0
static func build_inside_landing(view: RoomObjectView, length: float, stone_edge: bool) -> void:
	var span: float = length - 0.8
	view.box(Vector3(0, 0.04, -INSIDE_WATER / 2 - 0.15), Vector3(span, 0.02, INSIDE_WATER - 0.3),
		view.material(Color(0.12, 0.15, 0.16), 0.12))
	if stone_edge:
		view.box(Vector3(0, 0.08, -INSIDE_WATER - 0.4), Vector3(span, 0.16, 0.8), deck_stone(false, true))
		for x: float in [-length * 0.3, length * 0.3]:
			view.cylinder(Vector3(x, 0.4, -INSIDE_WATER - 0.55), 0.18, 0.5, deck_stone(false), 0.13)
		return
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.36, 0.27, 0.18)), view.material(Color(0.31, 0.24, 0.16))]
	var timber: StandardMaterial3D = view.material(Color(0.27, 0.20, 0.13))
	var top: float = 0.14
	# The stage along the water's edge: boards across it.
	var boards: int = int(span / 0.5)
	for i: int in range(boards):
		view.box(Vector3(-span / 2 + 0.25 + i * 0.5, top - 0.04, -INSIDE_WATER - 0.4), Vector3(0.46, 0.08, 1.4), shades[i % 2])
	# The short pier from its middle out over the water, its boards across the way, on four posts.
	var reach: float = INSIDE_WATER - 0.7
	var steps: int = int(reach / 0.5)
	for i: int in range(steps):
		view.box(Vector3(0, top - 0.04, -INSIDE_WATER + 0.25 + i * 0.5), Vector3(2.6, 0.08, 0.46), shades[i % 2])
	for x: float in [-1.15, 1.15]:
		view.box(Vector3(x, top - 0.14, -INSIDE_WATER / 2 - 0.35), Vector3(0.2, 0.14, reach), timber)
		# The inner posts under the stage's end; the outer two stand up over the boards, posts to moor to.
		view.cylinder(Vector3(x, top / 2, -INSIDE_WATER + 0.6), 0.12, top, timber)
		view.cylinder(Vector3(x, 0.25, -0.95), 0.12, 0.5, timber)

## The elven waterfront (TODO FEAT.3): Meshy pieces of 2026-10-05 as fitted for them (data/asset-provenance.json), in
## the frame build_quay_edge() has. A quay edge 4 long, its coping at y ELVEN_COPING and its face dropping 3.5 into the
## water at +Z, its back at z -1; a bollard 0.8 high on its foot; a jetty section 4 long and ELVEN_JETTY_WIDTH wide, its
## deck at y 0.1 on piles 2.5 down. Each keeps its own colours, as the elven wall kit's pieces do.
const ELVEN_PIECE: String = "res://assets/props/meshy-elven/Elven_%s.glb"
const ELVEN_SECTION: float = 4.0
const ELVEN_COPING: float = 0.12
const ELVEN_JETTY_WIDTH: float = 2.5
## The elven piece `piece` at `at`, turned `turn` about the up axis and stretched along X by `stretch`; false where its
## model is not installed.
static func elven_piece(view: RoomObjectView, piece: String, at: Vector3, turn: float = 0.0, stretch: float = 1.0) -> bool:
	var path: String = ELVEN_PIECE % piece
	if not ResourceLoader.exists(path):
		return false
	var node: Node3D = KitLoad.scene(path).instantiate()
	node.name = "Elven" + piece
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3(stretch, 1.0, 1.0)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for surface: int in range(mesh.mesh.get_surface_count()):
			mesh.set_surface_override_material(surface, Palette.shade(mesh.mesh.surface_get_material(surface) as StandardMaterial3D,
				WallKits.tint_of("elven"), 1.0))
	view.add_child(node)
	return true

## Sections of the elven piece `piece` along X over `length`, whole sections stretched to fit, centred at z `across`.
static func elven_sections(view: RoomObjectView, piece: String, length: float, across: float, turn: float = 0.0) -> bool:
	var count: int = maxi(1, roundi(length / ELVEN_SECTION))
	for i: int in range(count):
		if not elven_piece(view, piece, Vector3(-length / 2 + (i + 0.5) * length / count, 0.0, across), turn, length / count / ELVEN_SECTION):
			return false
	return true

## A quay's edge along one of its water sides (TODO FIX.73: "quays as a stone edge with the water along one side"): a
## face of dressed stone from the quay's floor down into the water, capped with a coping a little proud of the floor,
## and two stone bollards. In its own frame: the side along X, `length` long, the water towards +Z past z 0, the floor
## at y 0 (MapRoomView.build_quay_edges()).
const QUAY_DEPTH: float = 3.5
static func build_quay_edge(view: RoomObjectView, length: float) -> void:
	if view.elven_waterfront and elven_sections(view, "Quay_Edge", length, 0.0):
		for x: float in [-length * 0.3, length * 0.3]:
			elven_piece(view, "Bollard", Vector3(x, ELVEN_COPING, -0.6))
		return
	view.box(Vector3(0, -QUAY_DEPTH / 2, -0.45), Vector3(length, QUAY_DEPTH, 0.9), deck_stone(false))
	view.box(Vector3(0, 0.06, -0.45), Vector3(length, 0.12, 1.0), deck_stone(false, true))
	for x: float in [-length * 0.3, length * 0.3]:
		view.cylinder(Vector3(x, 0.4, -0.6), 0.2, 0.55, deck_stone(false), 0.14)

## Posts and two rails along either edge of a wooden deck, open where `openings` say.
static func build_rail(view: RoomObjectView, length: float, width: float) -> void:
	for z: float in [-width / 2 + 0.1, width / 2 - 0.1]:
		for x: float in edge_posts(view, z, [-7.75, -5.0, -2.5, 0.0, 2.5, 5.0, 7.75]):
			view.box(Vector3(x, 0.5, z), Vector3(0.16, 1.0, 0.16), view.wood)
		for run: Vector2 in rail_runs(view, z, length):
			view.box(Vector3((run.x + run.y) / 2, 1.0, z), Vector3(run.y - run.x, 0.08, 0.12), view.wood)
			view.box(Vector3((run.x + run.y) / 2, 0.55, z), Vector3(run.y - run.x, 0.06, 0.08), view.wood)

## An archway grown of a hedge's green (the archway prop's look "growth": one standing as the way through a barrier of growth,
## the bake's arch kind "growth"; the user, 2026-10-25, at 4590, "a wood-beamed archway in the hedge": "the archway is very
## likely of green growth type"): a frame of timber, two posts and a beam over the way, all but hidden in masses of leaves that
## climb the posts thick either side and close over the beam in an arch, each mass a few overlapping low-poly clumps in the hedge
## greens (GROWTH_ARCH_LEAVES, through the palette). The way under it 2.7 wide and 2.75 high (GROWTH_ARCH_CLEAR, GROWTH_ARCH_HEAD),
## front at +Z as the others; the same every time (no seed: one arch a side).
const GROWTH_ARCH_CLEAR: float = 1.35
const GROWTH_ARCH_HEAD: float = 2.75
## The leaves' greens, darkest to lightest: a field hedge's (NatureKit's hedge shades on the country's green).
const GROWTH_ARCH_LEAVES: Array[Color] = [Color(0.19, 0.25, 0.14), Color(0.23, 0.3, 0.16), Color(0.27, 0.34, 0.18)]
## Each mass: [along x, height of its middle, width, height, depth, which green].
const GROWTH_ARCH_MASSES: Array = [
	[-2.05, 0.75, 1.5, 1.6, 1.6, 0], [2.0, 0.7, 1.6, 1.5, 1.5, 1], [-2.0, 1.95, 1.45, 1.5, 1.45, 1], [2.05, 2.0, 1.4, 1.6, 1.5, 0],
	[-1.75, 3.0, 1.5, 1.2, 1.4, 2], [1.7, 3.05, 1.5, 1.25, 1.35, 2], [-0.85, 3.5, 1.5, 1.1, 1.3, 0], [0.9, 3.45, 1.45, 1.15, 1.3, 1],
	[0.0, 3.7, 1.6, 1.0, 1.25, 2],
]
## The clumps of one mass, as shares of its size: [offset, radius] (all within the mass's box).
const GROWTH_ARCH_CLUMPS: Array = [[Vector3(-0.18, -0.12, 0.08), 0.36], [Vector3(0.2, -0.05, -0.1), 0.33], [Vector3(0.0, 0.16, 0.05), 0.34]]
static func build_growth_arch(view: RoomObjectView) -> void:
	var timber: StandardMaterial3D = view.material(Color(0.33, 0.25, 0.17))
	for x: float in [-1.0, 1.0]:
		view.box(Vector3(x * (GROWTH_ARCH_CLEAR + 0.14), GROWTH_ARCH_HEAD / 2, 0), Vector3(0.28, GROWTH_ARCH_HEAD, 0.28), timber)
	view.box(Vector3(0, GROWTH_ARCH_HEAD + 0.13, 0), Vector3(2.0 * GROWTH_ARCH_CLEAR + 0.9, 0.26, 0.3), timber)
	var greens: Array[Material] = []
	for green: Color in GROWTH_ARCH_LEAVES:
		greens.append(Palette.shade(null, green, Palette.SATURATION))
	var clump: Mesh = view.shapes.sphere(0.5, 1.0, 7, 4)
	for mass: Array in GROWTH_ARCH_MASSES:
		var size := Vector3(TypedRead.num_of(mass[2]), TypedRead.num_of(mass[3]), TypedRead.num_of(mass[4]))
		var middle := Vector3(TypedRead.num_of(mass[0]), TypedRead.num_of(mass[1]), 0.0)
		# never into the way: a mass beside it keeps its inner edge at the posts, one over it its foot over the head
		if absf(middle.x) - size.x * 0.5 < GROWTH_ARCH_CLEAR - 0.05 and middle.y - size.y * 0.5 < GROWTH_ARCH_HEAD - 0.05:
			middle.x = signf(middle.x) * (GROWTH_ARCH_CLEAR + size.x * 0.5)
		var flip: float = -1.0 if middle.x > 0.0 else 1.0
		for k: int in range(GROWTH_ARCH_CLUMPS.size()):
			var part: Array = GROWTH_ARCH_CLUMPS[k]
			var part_offset: Vector3 = part[0]
			var offset: Vector3 = part_offset * size * Vector3(flip, 1.0, 1.0)
			var reach: Vector3 = size * TypedRead.num_of(part[1]) * 2.0
			# the clump kept inside the mass's box
			reach = reach.min((size * 0.5 - offset.abs()) * 2.0)
			var drawn: MeshInstance3D = view.mesh(clump, middle + offset, greens[(TypedRead.int_val(mass[5]) + k) % greens.size()])
			drawn.scale = reach
			drawn.rotation.y = float(k) * PI

## A dressed-stone archway: two piers and a round arch of voussoirs between them, wide
## enough to frame the way through a wall, which is two and a half units.
static func build_archway(view: RoomObjectView) -> void:
	var masonry: StandardMaterial3D = view.material(Color(0.5, 0.5, 0.47))
	var inner: float = 1.4
	var pier: float = 0.5
	var spring: float = 2.2
	for x: float in [-1.0, 1.0]:
		view.box(Vector3(x * (inner + pier / 2), spring / 2, 0), Vector3(pier, spring, 0.7), masonry)
		view.box(Vector3(x * (inner + pier / 2), 0.2, 0), Vector3(pier + 0.2, 0.4, 0.9), masonry)
	var radius: float = inner + pier / 2
	var stones: int = 9
	for i: int in range(stones):
		var angle: float = PI * (i + 0.5) / stones
		var centre := Vector3(cos(angle) * radius, spring + sin(angle) * radius, 0)
		var stone_block: MeshInstance3D = view.box(centre, Vector3(PI * radius / stones + 0.02, pier, 0.7), masonry)
		stone_block.rotation.z = angle - PI / 2
	view.box(Vector3(0, spring + radius + pier / 2 + 0.05, 0), Vector3(0.6, 0.35, 0.75), masonry)

# --- The map-variety plan, package 1 (docs/current/props-and-figures.md, "Where a prop stands") --------------------------------
# What the prose names that no kind drew, the shops' trades and the dressing of guilds, barracks,
# temples and libraries. Each is modelled with its front at +Z, as the others are; the wall pieces
# keep their backs within a few centimetres of Z = -0.15, where the wall is.
