class_name SpaceElevation
extends RefCounted


const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

const NEAR = MapElevation.NEAR
const STOREY = MapElevation.STOREY
const RAMP = MapElevation.RAMP
const SAME = MapElevation.SAME
const GRID_WALK = MapElevation.GRID_WALK
const GRID_STEEP = MapElevation.GRID_STEEP
const CLIFF = MapElevation.CLIFF
const HAND_REACH = MapElevation.HAND_REACH
const KINDS = MapElevation.KINDS
const LAND_FACE = MapElevation.LAND_FACE
const ROCK_FACE = MapElevation.ROCK_FACE

## The most rooms of one name raised along the ground with the rooms of one group: a ridge.
const RIDGE_CAP: int = 12
## A name held by more rooms than this is a region's, not one place's, and raises no ridge; with a
## word such as edge or crest in it the place may be larger.
const DISTINCT_NAME: int = 12
const DISTINCT_RIDGE_NAME: int = 40
## FIX.125 package 1: how far apart two rooms on one level may stand, in cells, for a way up or down between them to be
## solved as a pair although they are further apart than NEAR (Solver.far_apart()), and how many steps along the ground
## a route between them may take before the two count as joined only by that way.
const FAR_REACH: int = 16
const FAR_ROUTE: int = 24
## How much an exit along the ground between two rooms of a group weighs against a way up or down.
const LEVEL_WEIGHT: float = 0.05
## A group whose raisings and floors both climb more than this is a stack of storeys for a local space
## (solve_group()); as far as a hand reaches today, but not the same question.
const TOWER_CLIMB: float = HAND_REACH
## How far past HAND_REACH a ledge's upper room may be raised so that it still climbs MIN_DRAWN_STEP where the land falls
## against it (solve_group(), FIX.125 package 1): half a storey.
const LEDGE_OVERREACH: float = RAMP
## The least a way up or down held to HAND_REACH must still rise the way it goes to be given a raising.
const MIN_STEP: float = 0.5
## FIX.125 (the user, 2026-10-09: "Z movements have highest priority"): the least two rooms of a way up or down under
## the open sky are drawn apart, the upper over the lower. A ledge of the map-wide rule (rule_ledge()) asks at least
## this much. As docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures" has it: under it the ground ran on as a slope.
const MIN_DRAWN_STEP: float = 1.5
## Whether the map-wide rule of docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures" draws a ledge (a face and its way up) between two
## outdoor rooms side by side that a way up or down joins and no exit along the ground does (Solver.rule_ledge()). One
## line to turn off; a hand's `climb: null` takes one pair's away.
const RULE_LEDGES: bool = true
## What the words say about how high a step is, strongest first (data/vocab/step_words.json, Vocab.step_rows("elevation"), which the bake's
## story.py reads too): the first to match the names, the sentences about the rise and the door wins, then the first to match the descriptions.
## The words that sort a pair into its kind (the survey's), and the ones that find its sentence.
const PATTERNS: Dictionary = {
	"ridge": "\\b(?:edge|ridge|crest|ledge|plateau|top|summit|cliffs?|scarp|bluffs?|rise|hilltop|heights|tableland|shelf)\\b",
	"ramp": "\\b(?:ramps?|slopes?|sloping|inclines?|stairs?|steps|stairway|staircase|descends?|ascends?|climbs?)\\b",
	"shaft": "\\b(?:shafts?|chimneys?|holes?|pits?|wells?|ladders?|ropes?|crevices?|fissures?|chutes?|trapdoors?)\\b",
	"tree": "\\b(?:trees?|branch(?:es)?|boughs?|canopy|treetops?|trunk|flets?|talans?|oak|beech|pine|fir|mallorn|nest)\\b",
	"tree_top": "\\b(?:crown|crowns|top of a (?:huge|massive|great|tall) \\w+)\\b",
	"built": "\\b(?:stairs?|staircase|stairway|steps|tower|towers|walls?|battlements?|ramparts?|parapets?|wall-walk|walkway|bridge|gatehouse)\\b",
	"built_wall": "\\b(?:tower|towers|battlements?|ramparts?|parapets?|wall-walk|gatehouse|castle wall|city wall|town wall)\\b",
	"rooftop": "\\b(?:roofs?|rooftops?|battlements?|parapets?|balcony|terrace|top|atop|platform|walkway|wall-walk|tower)\\b",
	"crypt": "\\b(?:crypts?|tombs?|cellars?|basement|vaults?|barrows?|catacombs?|dungeons?|graves?|burial)\\b",
	"water": "\\b(?:dive|diving|swim|swimming|surface|underwater|beneath the (?:water|surface)|river bed|riverbed|bottom of the (?:river|lake|pool))\\b",
	"up": "\\b(?:up|upward|upwards|above|climb|climbs|climbing|ascend|ascends|rises?|top|atop|higher)\\b",
	"down": "\\b(?:down|downward|downwards|below|beneath|descend|descends|drop|drops|foot|bottom|lower)\\b",
	"north": "\\bnorth(?:ward|wards|ern)?\\b",
	"south": "\\bsouth(?:ward|wards|ern)?\\b",
	"east": "\\beast(?:ward|wards|ern)?\\b",
	"west": "\\bwest(?:ward|wards|ern)?\\b",
	"spaces": "\\s+",
}
const OPEN: String = SkyRule.OPEN
const ROOFED: String = SkyRule.ROOFED
const UNDERGROUND: String = SkyRule.UNDERGROUND

## Works out every raised room of the map from its words and the overlay's hand, for
## MapLayout.apply_elevation():
##
##   heights  the height of every room off its level, in room units, where it is not 0
##   records  per room the solve touched: "height" as drawn, "derived" as the words and rules gave
##            it, "origin" ("words", "rule", "ridge", "hand", "off"), "evidence", "group", "kind"
##   groups   every group of pairs, raised or left to a space, with its rooms, its pairs and their
##            steps and words, the ridge raised with it, and why anything could not be done
##   ways     "room:direction" -> {"side", "to", "rise", "joined"} for a way up or down between two
##            rooms beside each other on one level whose floors now stand apart: it stands on the
##            side of the room facing the other
##   counts   what was found, for the notes and the tests
##   ground   (room, spot) -> how high the room's ground stands at the spot, east and north of its
##            middle in room units, off its floor, once these heights are applied (Solver.ground_at()):
##            what apply_elevation() stands a space inside its anchor room on. It holds the solve; the
##            layout calls it and lets it go.
##
## `parallel`: the words of the raised pairs are read on the worker pool (Solver.read_all()), with the same result.
static func solve(catalogue: MapCatalogue, overlay: MapOverlay, on: MapLayout = null, parallel: bool = true) -> Dictionary:
	# `on`: the layout to solve over where it is not the catalogue's own yet -- one being laid out again
	# on a worker thread after the editor moved rooms, which the catalogue takes up once it is done.
	var work := Solver.new(catalogue, overlay, on)
	work.parallel = parallel
	# R3 (MapLayout.realise()): solved over each miniature's own layout, as before its rooms were drawn as rectangles
	# of the frame round it; carried out again once solved, and again when the heights are applied.
	var solved_on: MapLayout = on if on != null else catalogue.layout
	var drawn: bool = solved_on != null and solved_on.realised_any()
	if drawn:
		solved_on.unrealise()
	var result: Dictionary = work.run()
	if drawn:
		solved_on.realise()
	# A lambda, which holds the solve for as long as it is kept: a method's Callable would not.
	result["ground"] = func(room: String, at: Vector2) -> float: return work.ground_at(room, at)
	return result


class Solver:
	## The shared vocabularies, read once from data/vocab (terrain_kinds.json, step_words.json: Vocab).
	var water_terrain: Array[String] = Vocab.terrain("water_and_under")
	var natural_terrain: Array[String] = Vocab.terrain("natural")
	var default_step: float = Vocab.step_default("elevation")
	var catalogue: MapCatalogue
	var overlay: MapOverlay
	var layout: MapLayout
	## The step words, as [class, height, RegEx], strongest first, and the other patterns by name.
	var steps: Array[Array] = []
	var words: Dictionary[String, RegEx] = {}
	## How many rooms of the map hold each name.
	var names: Dictionary[String, int] = {}
	## The sky over each room asked about, as the one sky rule gives it over this layout (sky_rule), in an
	## instance of the solve's own: it runs on the loader thread or a worker.
	var skies: Dictionary[String, String] = {}
	var sky_rule: SkyRule.OnLayout
	var texts: Dictionary[String, String] = {}
	## A catalogue of the same rooms holding the layout solved over, for reading the ground of a layout
	## that is not the catalogue's own yet (ground_at()); made when first asked.
	var _ground_map: MapCatalogue = null
	## Each room's description cut into sentences, and its name lower case, worked out once.
	var cut: Dictionary[String, PackedStringArray] = {}
	var lowered: Dictionary[String, String] = {}
	## Any of the step words at all, for scoring a sentence.
	var any_step: RegEx
	## Which group each room of a pair is in, by the group's index.
	var member_of: Dictionary[String, int] = {}
	var counts: Dictionary = {}
	## Whether the words of the raised pairs may be read on the worker pool (read_all()): solve()'s `parallel`.
	var parallel: bool = false
	## The ways up drawn as ledges (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"): the overlay's `climb` of the lower room, by that room, and
	## the pair each is, "lower id|higher id" by number as find_pairs() keys them, with its lower room (read_climbs()).
	var climbs: Dictionary[String, Dictionary] = {}
	var climb_pairs: Dictionary[String, String] = {}

	## `reader`: a solver that only reads words for read_all(), on a pool thread, with no sky of its own.
	func _init(map: MapCatalogue, visuals: MapOverlay, on: MapLayout = null, reader: bool = false) -> void:
		catalogue = map
		overlay = visuals
		layout = on if on != null else map.layout
		var every: PackedStringArray = []
		for row: Array in Vocab.step_rows("elevation"):
			steps.append([str(row[0]), float(row[1]), RegEx.create_from_string(str(row[2]))])
			every.append("(?:%s)" % str(row[2]))
		any_step = RegEx.create_from_string("|".join(every))
		for key: String in PATTERNS:
			words[key] = RegEx.create_from_string(str(PATTERNS[key]))
		if reader:
			return
		# The sky as the light reads it, over this layout, with every exit of the map a deathtrap has: the
		# character's knowledge of the exits is the main thread's.
		sky_rule = SkyRule.OnLayout.new(catalogue, overlay, layout, false)

	func run() -> Dictionary:
		var started: int = Time.get_ticks_msec()
		for id: String in catalogue.rooms:
			var name: String = str(catalogue.rooms[id].get("name", ""))
			names[name] = int(names.get(name, 0)) + 1
		read_climbs()
		var pairs: Array[Dictionary] = find_pairs()
		counts["ms_pairs"] = Time.get_ticks_msec() - started
		var solved_pairs: Array[Dictionary] = pairs.filter(func(pair: Dictionary) -> bool: return not bool(pair.get("grid", false)))
		var groups: Array[Dictionary] = group_pairs(solved_pairs)
		counts["ms_words"] = Time.get_ticks_msec() - started - int(counts["ms_pairs"])
		var heights: Dictionary[String, float] = {}
		var records: Dictionary[String, Dictionary] = {}
		for group: Dictionary in groups:
			solve_group(group, heights, records)
		raise_decks(groups, heights, records)
		apply_hand(heights, records)
		var ways: Dictionary[String, Dictionary] = border_ways(pairs, heights)
		var low: Array[String] = under_drawn_step(pairs, heights)
		counts["under_drawn_step"] = low.size()
		counts["under_drawn_step_pairs"] = low
		counts["groups"] = groups.size()
		var raised: int = 0
		var kinds: Dictionary = {}
		for group: Dictionary in groups:
			kinds[group["kind"]] = int(kinds.get(group["kind"], 0)) + 1
			if bool(group["raised"]):
				raised += 1
		counts["raised_groups"] = raised
		counts["groups_by_kind"] = kinds
		counts["rooms_off_level"] = heights.size()
		counts["border_ways"] = ways.size()
		counts["ms"] = Time.get_ticks_msec() - started
		return {"heights": heights, "records": records, "groups": groups, "ways": ways, "counts": counts}

	## FIX.125's map-wide check: the pairs of rooms of the world side by side under the open sky, "lower|upper", whose
	## upper room's floor does not stand MIN_DRAWN_STEP over the lower's once solved (the land under both included): a
	## pair left flat as a stack, one the land falls against, a hand's height. A watch list, not a rule of the solve.
	func under_drawn_step(pairs: Array[Dictionary], heights: Dictionary[String, float]) -> Array[String]:
		var found: Array[String] = []
		for pair: Dictionary in pairs:
			var lower: String = pair["lower"]
			var upper: String = pair["upper"]
			if not bool(pair["adjacent"]) or layout.frame_of(lower) != MapLayout.WORLD or sky_of(lower) != OPEN or sky_of(upper) != OPEN:
				continue
			var rise: float = layout.ground.ground_under(upper) + float(heights.get(upper, 0.0)) - layout.ground.ground_under(lower) - float(heights.get(lower, 0.0))
			if rise < MIN_DRAWN_STEP - SAME:
				found.append(lower + "|" + upper)
		return found

	# --- Ledges (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures") ---

	## The overlay's ledges: every room whose entry has a `climb` and a way up to a room of the map, as the lower room
	## of its pair. Read as apply_hand() reads the hand's heights: from the rooms' own entries, on this thread.
	func read_climbs() -> void:
		climbs.clear()
		climb_pairs.clear()
		if overlay == null:
			return
		var rooms: Dictionary = overlay.rooms()
		for id: String in rooms:
			var entry: Variant = (rooms[id] as Dictionary).get("climb")
			if not entry is Dictionary or not catalogue.rooms.has(id):
				continue
			var upper: String = ""
			for target: String in ExitRule.of_room(catalogue.rooms, id, "up"):
				if catalogue.rooms.has(target) and target != id:
					upper = target
					break
			if upper.is_empty():
				continue
			climbs[id] = entry
			climb_pairs[(id + "|" + upper) if int(id) < int(upper) else (upper + "|" + id)] = id
		counts["climbs"] = climbs.size()

	## How a pair's climb meets its shared side (part E of 2026-10-17: the piece is GroundWays', from the ground's profile):
	## {"eased": true, "kind": "slope"} -- the ground runs on over the side -- where a hand calls it a slope or a bank, or says
	## nothing and it rises no more than EASE_RISE; else {"ledge": true, "kind"}, a face at the side the way climbs.
	const EASE_RISE: float = 2.4
	func ledge_shape(pair: Dictionary, _side: int, rise: float, _heights: Dictionary[String, float]) -> Dictionary:
		var entry: Dictionary = pair["ledge"]
		var kind: String = str(entry.get("kind", ""))
		if kind in ["slope", "bank"] or (kind.is_empty() and rise <= EASE_RISE):
			return {"eased": true, "kind": "slope" if kind.is_empty() else kind, "by": "hand" if not kind.is_empty() else "rise"}
		return {"ledge": true, "kind": kind if not kind.is_empty() else "path", "by": "hand" if not kind.is_empty() else "rise"}

	## The side of `from` that `to` stands across: the cells' offset where they are side by side, else, where a hand drew
	## both in one cell, the side their rectangles share (RectIndex.stands_across()); -1 where neither.
	func side_between(from: String, to: String) -> int:
		var offset: Vector3i = layout.cell_of(to) - layout.cell_of(from)
		if offset.x != 0 or offset.y != 0:
			return Grid.OFFSETS.find(Vector3i(offset.x, offset.y, 0))
		var rect: Rect2 = layout.rect_of(from)
		var other: Rect2 = layout.rect_of(to)
		for side: int in range(4):
			if RectIndex.stands_across(rect, other, side):
				return side
		return -1

	## Shapes the climb of a pair (ledge_shape()) where its upper room stands over its lower beside it and no exit
	## along the ground joins the two.
	func shape_ledge(pair: Dictionary, heights: Dictionary[String, float]) -> void:
		var lower: String = pair["lower"]
		var upper: String = pair["upper"]
		var rise: float = layout.ground.ground_under(upper) + float(heights.get(upper, 0.0)) - layout.ground.ground_under(lower) - float(heights.get(lower, 0.0))
		var side: int = side_between(lower, upper)
		if rise <= SAME or side < 0 or upper in ExitRule.of_room(catalogue.rooms, lower, Grid.SIDES[side]) or lower in ExitRule.of_room(catalogue.rooms, upper, Grid.SIDES[(side + 2) % 4]):
			return
		pair["ledge_shape"] = ledge_shape(pair, side, snappedf(rise, 0.01), heights)

	# --- Pairs ---

	## Every up or down exit between two rooms of one frame on one level of it, 1 to NEAR cells
	## apart, as one pair for the two rooms with every exit between them.
	func find_pairs() -> Array[Dictionary]:
		var by_key: Dictionary[String, Dictionary] = {}
		var special: int = 0
		var crossings: int = 0
		var storeys: int = 0
		var world: int = 0
		var stated: int = 0
		# The frames whose space says its heights are stated (OverlaySchema.HEIGHTS): no pair is found in them.
		var states: Dictionary[StringName, bool] = {}
		for id: String in catalogue.rooms:
			var exits: Dictionary = catalogue.rooms[id]["exits"]
			for direction: String in ["up", "down"]:
				var entry: Dictionary = exits.get(direction, {})
				if not "EXIT" in entry.get("flags", []):
					continue
				var flags: Array = entry["flags"]
				for target: Variant in entry.get("outgoing", []):
					var to: String = str(target)
					if to == id or not catalogue.rooms.has(to):
						continue
					var frame: StringName = layout.frame_of(id)
					if layout.frame_of(to) != frame:
						crossings += 1
						continue
					# The world's frame is the grid's (docs/tasks/archive/height-field/SPEC.md section 2): no pair of its rooms is raised
					# here; the bake stands its storeys and decks, and a way up or down is the bake's constraint.
					# A way up or down between two rooms side by side on the grid is still a pair, for its drawing only (grid pairs, round 3):
					# its form is chosen by the ground between its ends (grid_ledge()); nothing is raised by it.
					var grid_pair: bool = frame == MapLayout.WORLD
					if grid_pair:
						world += 1
						if layout.storey_of(id) != 0 or layout.storey_of(to) != 0:
							continue
					if not states.has(frame):
						states[frame] = frame != MapLayout.WORLD \
							and str((layout.space(frame).get("entry", {}) as Dictionary).get("heights", "")) == "stated"
					if states[frame]:
						stated += 1
						continue
					var here: Vector3i = layout.cell_of(id)
					var there: Vector3i = layout.cell_of(to)
					if here.z != there.z:
						storeys += 1
						continue
					var apart: int = maxi(absi(there.x - here.x), absi(there.y - here.y))
					# Two rooms a hand drew side by side in one cell (a miniature at full size: the Great Gates' terrace
					# beside the Threshold, docs/current/map-layout.md, "Named places") are a pair across the side their rectangles share.
					var shared_cell: bool = apart == 0 and side_between(id, to) >= 0
					if shared_cell:
						apart = 1
					if apart < 1 or apart > FAR_REACH:
						continue
					if "RANDOM" in flags or "SPECIAL" in flags:
						special += 1
						continue
					var low: String = id if int(id) < int(to) else to
					var high: String = to if low == id else id
					var key: String = low + "|" + high
					# A way the land's bake took is decided below, once the pair is whole (FIX.125): a way drawn as a
					# ledge is a pair whatever the bake took of it -- its raising is what the land does not give of its
					# rise (solve_group()), nothing where the land gives it all, and its way still stands on its side
					# (border_ways()) --, and so is one whose land gives less than MIN_DRAWN_STEP or the wrong way.
					if grid_pair and (apart != 1 or not ("EXIT" in flags)):
						continue
					if not by_key.has(key):
						by_key[key] = {"a": low, "b": high, "ways": [], "distance": apart, "grid": grid_pair,
							"adjacent": absi(there.x - here.x) + absi(there.y - here.y) == 1 or shared_cell}
					(by_key[key]["ways"] as Array).append({"from": id, "dir": direction, "to": to,
						"door": str(entry.get("door_name", "")), "flags": flags.duplicate()})
		counts["crossings"] = crossings
		counts["world_frame"] = world
		counts["other_levels"] = storeys
		counts["stated_heights"] = stated
		counts["special_exits"] = special
		var pairs: Array[Dictionary] = []
		var mazes: int = 0
		var rule_ledges: int = 0
		var far_paired: int = 0
		var far_left: int = 0
		var keys: Array = by_key.keys()
		keys.sort()
		for key: String in keys:
			var pair: Dictionary = by_key[key]
			var along: Array[String] = along_ground(str(pair["a"]), str(pair["b"]))
			pair["along"] = along
			orient(pair)
			if bool(pair.get("grid", false)):
				# Drawn only: a ledge of the overlay's, else the form the grid's own rise between the two gives (grid_ledge()); an exit along the
				# ground between the two leaves the way as it always stood beside it.
				var form: Dictionary = grid_ledge(pair, along)
				if form.is_empty():
					continue
				pair["ledge"] = form
				pairs.append(pair)
				continue
			# FIX.125 package 1: a way up or down between two rooms more than NEAR cells apart is a pair only where
			# nothing else joins them (far_apart()): MMapper drew the upper place away from the lower one, and the
			# way up is the only way between them, so the upper room (and the rest of its edge, raise_ridge()) is
			# raised over the lower. Where a way along the ground joins them as well, or the land already stands the
			# upper the right way, it is left as before: a far pair is never what raises a stretch of the map.
			if int(pair["distance"]) > NEAR:
				if not far_apart(pair, along):
					far_left += 1
					continue
				pair["far"] = true
				far_paired += 1
			# The overlay's ledge, where the pair is one: two rooms side by side, the entry's room the lower. Else the
			# map-wide rule's (FIX.125, docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"), whose rise solve_group() works out.
			if climb_pairs.has(key) and bool(pair["adjacent"]) and str(pair["lower"]) == climb_pairs[key]:
				pair["ledge"] = climbs[climb_pairs[key]]
			elif along.is_empty() and rule_ledge(pair):
				pair["ledge"] = {"origin": "rule"}
				rule_ledges += 1
			if along.size() >= 3:
				# Every side leads to the same room: a maze room, left flat.
				mazes += 1
				continue
			pairs.append(pair)
		counts["far_paired"] = far_paired
		counts["far_left"] = far_left
		counts["rule_ledges"] = rule_ledges
		counts["pairs"] = pairs.size()
		counts["mazes"] = mazes
		return pairs

	## Whether a way up or down between two rooms more than NEAR cells apart is solved as a pair (find_pairs(), FIX.125
	## package 1): no exit along the ground joins them, none of its ways is RANDOM or SPECIAL, no route along the ground
	## of FAR_ROUTE steps or fewer leads from one to the other (MMapper's own ways between the two places are this way
	## up alone), and the land does not already stand the upper room MIN_STEP over the lower.
	func far_apart(pair: Dictionary, along: Array[String]) -> bool:
		if not along.is_empty():
			return false
		for way: Dictionary in pair["ways"]:
			if "RANDOM" in way["flags"] or "SPECIAL" in way["flags"]:
				return false
		var lower: String = pair["lower"]
		var upper: String = pair["upper"]
		if layout.ground.ground_under(upper) - layout.ground.ground_under(lower) >= MIN_STEP:
			return false
		var frame: StringName = layout.frame_of(lower)
		var seen: Dictionary[String, bool] = {lower: true}
		var ring: Array[String] = [lower]
		for step: int in range(FAR_ROUTE):
			var next: Array[String] = []
			for room: String in ring:
				for direction: String in Grid.SIDES:
					for other: String in ExitRule.of_room(catalogue.rooms, room, direction):
						if other == upper:
							return false
						if seen.has(other) or not catalogue.rooms.has(other) or layout.frame_of(other) != frame:
							continue
						seen[other] = true
						next.append(other)
			if next.is_empty():
				break
			ring = next
		return true

	## Whether a pair is drawn as a ledge by the map-wide rule (FIX.125; docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"): two rooms of
	## the world side by side, east, west, north or south, no exit along the ground between them (find_pairs() asks
	## that), both under the open sky, neither water, of the kind "terrain" (classify(): not a tree, not built, so a
	## road and a road outside a town and its walls are), no hand's `climb: null` on either, and no way between them
	## that is climbed (RoomWays.CLIMBED: a ladder, a rope, a hole keep their way; the pair is still raised as any).
	## The face between the two and the way up it are then drawn as an overlay's climb is, from its rise.
	## The form a way up or down between two rooms of the grid is drawn in, chosen by the ground between its ends (round 3, the user at 7648:
	## "this slopes and this way up almost never match"): the rise of the upper floor over the lower's, from GroundHeight. A rise a body walks
	## (under STEP_MAX) is a slope: the trodden path up it, no slab or marker; a steep one (to CLIMB_MAX) is steps cut into the slope; over that a
	## cliff, the zigzag stair or ledge on the face. {} where the exit does not rise (the bake lifts it, a clue of the story) or the rooms are not
	## side by side. The overlay's `climb` entry, where there is one, wins.
	func grid_ledge(pair: Dictionary, along: Array[String]) -> Dictionary:
		if not bool(pair["adjacent"]):
			return {}
		var lower: String = pair["lower"]
		var upper: String = pair["upper"]
		if climb_pairs.has(str(pair["a"]) + "|" + str(pair["b"])) and str(pair["lower"]) == climb_pairs[str(pair["a"]) + "|" + str(pair["b"])]:
			return climbs[climb_pairs[str(pair["a"]) + "|" + str(pair["b"])]]
		if not along.is_empty():
			return {}
		var rise: float = layout.ground.room_floor(upper) - layout.ground.room_floor(lower)
		if rise <= SAME:
			return {}
		if rise <= GRID_WALK:
			return {"kind": "slope", "origin": "grid"}
		if rise <= GRID_STEEP:
			return {"kind": "stairs", "origin": "grid"}
		return {"origin": "rule"}

	func rule_ledge(pair: Dictionary) -> bool:
		if not RULE_LEDGES or not bool(pair["adjacent"]):
			return false
		var lower: String = pair["lower"]
		var upper: String = pair["upper"]
		if layout.frame_of(lower) != MapLayout.WORLD or layout.frame_of(upper) != MapLayout.WORLD:
			return false
		if sky_of(lower) != OPEN or sky_of(upper) != OPEN:
			return false
		if catalogue.field(lower, "terrain", "FIELD") in water_terrain or catalogue.field(upper, "terrain", "FIELD") in water_terrain:
			return false
		if overlay != null:
			var rooms: Dictionary = overlay.rooms()
			for room: String in [lower, upper]:
				var entry: Variant = rooms.get(room)
				if entry is Dictionary and (entry as Dictionary).has("climb") and (entry as Dictionary)["climb"] == null:
					return false
		for way: Dictionary in pair["ways"]:
			if str(RoomWays.way_of(catalogue, overlay, str(way["from"]), str(way["dir"]))["kind"]) in RoomWays.CLIMBED:
				return false
		return classify(pair) == "terrain"

	## The directions of the exits along the ground from either room of a pair to the other.
	func along_ground(a: String, b: String) -> Array[String]:
		var found: Array[String] = []
		for direction: String in Grid.SIDES:
			if b in ExitRule.of_room(catalogue.rooms, a, direction) and not direction in found:
				found.append(direction)
			var back: String = MapPresentation.opposite(direction)
			if a in ExitRule.of_room(catalogue.rooms, b, direction) and not back in found:
				found.append(back)
		return found

	## Which of a pair is the upper room: the one its ways up lead to and its ways down leave from.
	## Where they disagree the more of them win, and the pair says so.
	func orient(pair: Dictionary) -> void:
		var votes: Dictionary[String, int] = {}
		for way: Dictionary in pair["ways"]:
			var higher: String = str(way["to"]) if way["dir"] == "up" else str(way["from"])
			votes[higher] = int(votes.get(higher, 0)) + 1
		var upper: String = ""
		for room: String in votes:
			if upper.is_empty() or votes[room] > votes[upper] or (votes[room] == votes[upper] and int(room) < int(upper)):
				upper = room
		pair["upper"] = upper
		pair["lower"] = str(pair["b"]) if upper == str(pair["a"]) else str(pair["a"])
		pair["contradiction"] = votes.size() > 1

	# --- Groups ---

	## The pairs joined by the rooms they share, each group its rooms, its pairs and its kind.
	func group_pairs(pairs: Array[Dictionary]) -> Array[Dictionary]:
		var links: Dictionary[String, Array] = {}
		for index: int in range(pairs.size()):
			for room: String in [str(pairs[index]["a"]), str(pairs[index]["b"])]:
				if not links.has(room):
					links[room] = []
				(links[room] as Array).append(index)
		var seen: Dictionary[String, bool] = {}
		var groups: Array[Dictionary] = []
		var raised: Array[Dictionary] = []
		var starts: Array = links.keys()
		starts.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
		for start: String in starts:
			if seen.has(start):
				continue
			var rooms: Array[String] = [start]
			seen[start] = true
			var used: Dictionary[int, bool] = {}
			var head: int = 0
			while head < rooms.size():
				var room: String = rooms[head]
				head += 1
				for index: int in links[room]:
					used[index] = true
					for other: String in [str(pairs[index]["a"]), str(pairs[index]["b"])]:
						if not seen.has(other):
							seen[other] = true
							rooms.append(other)
			rooms.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
			var members: Array[Dictionary] = []
			var indices: Array = used.keys()
			indices.sort()
			for index: int in indices:
				members.append(pairs[index])
			var group: Dictionary = {"id": "step:" + rooms[0], "rooms": rooms, "pairs": members,
				"ridge": [], "heights": {}, "why": []}
			for room: String in rooms:
				member_of[room] = groups.size()
			for pair: Dictionary in members:
				describe_pair(pair)
				# Raised once its group is (solve_group()); the ways of any other stand in their rooms.
				pair["raised"] = false
				pair["against_land"] = false
			group["kind"] = kind_of_group(members)
			group["title"] = str((KINDS[group["kind"]] as Dictionary)["title"])
			group["raised"] = bool(KINDS[group["kind"]]["raised"])
			# FIX.125 package 1: a built stair or wall no local space stacked is raised where it stands. Every pair here
			# stands on one storey of one frame (find_pairs()), so the spaces, laid out before the solve, have already
			# left it flat: "left for a local space to stack" waited for a space that never came (11427 At the Castle
			# Wall under 11466 On the Castle Battlements, the quay 102492 under its stair 102491, both drawn flat).
			if group["kind"] == "built":
				group["raised"] = true
				group["in_place"] = true
				group["title"] = "built stair or wall no space stacks, raised in place"
			if not bool(group["raised"]):
				for pair: Dictionary in members:
					if is_rule_ledge(pair):
						pair.erase("ledge")
						counts["rule_ledges_dropped"] = int(counts.get("rule_ledges_dropped", 0)) + 1
						(group["why"] as Array).append("the way up from %s to %s would be a ledge by the map-wide rule, but its group is %s: none" % [
							room_name(str(pair["lower"])), room_name(str(pair["upper"])), group["title"]])
			# The words are read only where they raise something: a group left to a local space
			# keeps its kind and nothing more. Read after every group is made (read_all()): read_words() reads
			# nothing describe_pair() or another group writes, and writes only its own pair.
			for pair: Dictionary in members:
				if bool(group["raised"]):
					raised.append(pair)
				else:
					pair["words"] = ["none", STOREY, "", ""]
					pair["sentence_lower"] = ""
					pair["sentence_upper"] = ""
			groups.append(group)
		read_all(raised)
		return groups

	## How many raised pairs read_all() gives each reader, at the least: below it the pool costs more than it saves.
	const READ_CHUNK: int = 64

	## read_words() for `pairs`, in order here, or with `parallel` on the worker pool in chunks (package 1.11): each
	## chunk read by a reader of its own (Solver with `reader`), whose words, sentence caches and lower-case texts are
	## its own -- the readers start from copies of this solver's texts -- and which writes only its own
	## chunk's pairs. Its caches are taken up here after, in chunk order: memos of pure functions, so this solver
	## finds the same values it would have worked out itself.
	func read_all(pairs: Array[Dictionary]) -> void:
		var pieces: int = mini(OS.get_processor_count() * 2, floori(pairs.size() / float(READ_CHUNK)))
		if not parallel or pieces < 2 or not FanOut.may_fan_out():
			for pair: Dictionary in pairs:
				read_words(pair)
			return
		var chunks: Array[Array] = []
		var readers: Array[Solver] = []
		for k: int in range(pieces):
			chunks.append(pairs.slice(floori(pairs.size() * float(k) / pieces), floori(pairs.size() * float(k + 1) / pieces)))
			var reader := Solver.new(catalogue, overlay, layout, true)
			reader.texts = texts.duplicate()
			readers.append(reader)
		# FanOut reads the first chunk here before the pool starts (godot#124010), as for MapCatalogue.read_chunks().
		FanOut.run(Solver.read_chunk.bind(chunks, readers), pieces, "MapElevation words")
		for reader: Solver in readers:
			for room: String in reader.cut:
				if not cut.has(room):
					cut[room] = reader.cut[room]
			for room: String in reader.texts:
				if not texts.has(room):
					texts[room] = reader.texts[room]

	## One chunk of read_all(), on a pool thread (the first on the calling thread, FanOut.run()): its reader reads its
	## pairs' words.
	static func read_chunk(index: int, chunks: Array[Array], readers: Array[Solver]) -> void:
		var reader: Solver = readers[index]
		for pair: Dictionary in chunks[index]:
			reader.read_words(pair)

	## What one pair is: which side of each room faces the other, its kind and its doors.
	func describe_pair(pair: Dictionary) -> void:
		var low: String = pair["lower"]
		var high: String = pair["upper"]
		pair["side"] = side_toward(low, high)
		pair["back"] = side_toward(high, low)
		pair["kind"] = classify(pair)
		var doors: PackedStringArray = []
		for way: Dictionary in pair["ways"]:
			if not str(way["door"]).is_empty():
				doors.append(str(way["door"]))
		pair["doors"] = doors

	## How high one pair's step is, from the words of its two rooms: the sentence of each that speaks
	## of the rise, their names and the door, then their descriptions.
	func read_words(pair: Dictionary) -> void:
		var low: String = pair["lower"]
		var high: String = pair["upper"]
		pair["sentence_lower"] = best_sentence(low, str(pair["side"]), true)
		pair["sentence_upper"] = best_sentence(high, str(pair["back"]), false)
		var doors: PackedStringArray = pair["doors"]
		var near: String = normalize(" . ".join(PackedStringArray([name_of(low), name_of(high), pair["sentence_lower"],
			pair["sentence_upper"], " ".join(doors)])))
		pair["words"] = ["none", default_step, "", ""]
		for row: Array in steps:
			var found: RegExMatch = (row[2] as RegEx).search(near)
			if found != null:
				pair["words"] = [row[0], row[1], found.get_string(), "the names, the sentences about the rise or the door"]
				return
		var far: String = text_of(low) + " " + text_of(high)
		for row: Array in steps:
			var found: RegExMatch = (row[2] as RegEx).search(far)
			if found != null:
				pair["words"] = [row[0], row[1], found.get_string(), "the descriptions"]
				return

	## The survey's kind of a pair, from the terrain, the sky and the names of its two rooms.
	func classify(pair: Dictionary) -> String:
		var low: String = pair["lower"]
		var high: String = pair["upper"]
		var sky_low: String = sky_of(low)
		var sky_high: String = sky_of(high)
		var terrain_low: String = catalogue.field(low, "terrain", "FIELD")
		var terrain_high: String = catalogue.field(high, "terrain", "FIELD")
		# A way drawn as a ledge is a step of the ground, whatever the two rooms are made of: a road up a
		# mountainside (ROAD and ROAD, "built") is raised as any step is.
		if pair.has("ledge"):
			return "terrain"
		var both_names: String = normalize(name_of(high) + " . " + name_of(low))
		var both_texts: String = text_of(low) + " " + text_of(high)
		if (terrain_low in water_terrain and terrain_high in water_terrain) or "UNDERWATER" in [terrain_low, terrain_high] \
				or said("water", both_names):
			return "water"
		# A pair is a tree only where its upper room is up the tree (the user's rule, docs/current/map-knowledge.md, "The dynamic rules"):
		# a tree word in either name alone made A Circle of Trees, Beech Forest and The Crown of Weathertop trees and
		# lifted them a storey with nothing standing them up the tree (the proofreading's B2, 2026-10-03).
		if (said("tree", low_name(high)) or said("tree", low_name(low)) or said("tree_top", low_name(high))) \
				and up_the_tree(high):
			return "tree"
		var natural: bool = terrain_low in natural_terrain and terrain_high in natural_terrain
		# A road up from a road under the open sky, with no town on either end and no tower or wall in their names, is
		# a step of the ground (FIX.125, the user, 2026-10-09: 6465 A Sloping Trail over 6464 On a Bending Trail was
		# left flat for a local space that nothing outdoors has). A stair the words name is drawn as its ledge's kind.
		var open_road: bool = terrain_low == "ROAD" and terrain_high == "ROAD" and sky_low == OPEN and sky_high == OPEN \
			and not said("built_wall", both_names)
		if ((terrain_low in ["CITY", "ROAD"] and terrain_high in ["CITY", "ROAD"]) or said("built_wall", both_names) \
				or (said("built", both_names) and not natural)) and not open_road:
			if sky_low != UNDERGROUND and sky_high != UNDERGROUND:
				return "built"
		if sky_low == UNDERGROUND and sky_high == UNDERGROUND:
			if said("shaft", both_names) or (said("shaft", both_texts) and not said("ramp", both_texts)):
				return "shaft"
			return "ramp"
		if sky_low == ROOFED and sky_high == ROOFED:
			return "storey"
		if ROOFED in [sky_low, sky_high] and OPEN in [sky_low, sky_high]:
			if sky_low == ROOFED and said("rooftop", low_name(high)):
				return "roof"
			if sky_low == ROOFED and said("crypt", low_name(low)):
				return "cellar"
			return "entrance"
		if UNDERGROUND in [sky_low, sky_high] and OPEN in [sky_low, sky_high]:
			return "cave"
		if UNDERGROUND in [sky_low, sky_high]:
			return "cellar"
		return "terrain"

	## Whether a pair's upper room stands up a tree: RoomFacts.up_a_tree(), what the overlay says (a hand, else the
	## readings' layer), else the climb from the forest floor for a room nobody has said anything of (ARCH.26). The
	## aloft rule's vetoes (indoors, a bridge) are how such a room is drawn, not whether it is up its tree: a tree house
	## stays a storey up.
	func up_the_tree(room: String) -> bool:
		return RoomFacts.up_a_tree(catalogue, overlay, room)

	## The kind of a group: its pairs' commonest, save that a climb reaching a tree is a tree and a
	## built stair among steps of ground is a built stair.
	func kind_of_group(members: Array[Dictionary]) -> String:
		var tally: Dictionary[String, int] = {}
		for pair: Dictionary in members:
			tally[pair["kind"]] = int(tally.get(pair["kind"], 0)) + 1
		var best: String = ""
		for kind: String in KINDS:
			if tally.has(kind) and (best.is_empty() or tally[kind] > tally[best]):
				best = kind
		if tally.has("tree"):
			return "tree"
		# A group with a ledge in it is raised: its other built stairs stand as steps of the ground with it. A ledge of
		# the map-wide rule keeps a group of steps of the ground from being made built by one stair of it, but does
		# not raise a group most of whose pairs are a building's (group_pairs() then takes it away).
		var ledged: bool = false
		var ruled: bool = false
		for pair: Dictionary in members:
			if pair.has("ledge"):
				if is_rule_ledge(pair):
					ruled = true
				else:
					ledged = true
		if tally.has("built") and best == "terrain" and not ledged and not ruled:
			return "built"
		if ledged and not bool(KINDS[best]["raised"]):
			return "terrain"
		return best

	## Whether a pair's ledge is the map-wide rule's (rule_ledge()), not an overlay's climb.
	static func is_rule_ledge(pair: Dictionary) -> bool:
		return pair.has("ledge") and str((pair["ledge"] as Dictionary).get("origin", "")) == "rule"

	## One group's heights: least squares over its ways and the exits along the ground inside it,
	## stood so that its lowest room opening onto the level world is at the level's height, then the
	## ridge raised with it. A group of a kind left to a local space is only described.
	func solve_group(group: Dictionary, heights: Dictionary[String, float], records: Dictionary[String, Dictionary]) -> void:
		var kind: String = group["kind"]
		var rooms: Array[String] = []
		rooms.assign(group["rooms"])
		if not bool(group["raised"]):
			(group["why"] as Array).append("a whole storey of a building (%s): left for a local space to stack" % group["title"])
			return
		var index: Dictionary[String, int] = {}
		for i: int in range(rooms.size()):
			index[rooms[i]] = i
		var n: int = rooms.size()
		var normal: Array[PackedFloat64Array] = []
		for i: int in range(n):
			var row := PackedFloat64Array()
			row.resize(n)
			normal.append(row)
		var right := PackedFloat64Array()
		right.resize(n)
		# One step for the whole group, from the strongest words any of its pairs has: the pairs of a
		# group are one scarp, one lake, one run of rock, and the words of one pair may say less than
		# another's about the same drop.
		var strongest: Dictionary = group["pairs"][0]
		for pair: Dictionary in group["pairs"]:
			if word_rank(pair) < word_rank(strongest):
				strongest = pair
		group["words_from"] = [strongest["lower"], strongest["upper"]]
		var step: float = step_of(kind, strongest)
		# A built stair raised in place (group_pairs()) climbs at least what a way up under the open sky is drawn apart by.
		if bool(group.get("in_place", false)) and step < MIN_DRAWN_STEP:
			strongest["step_by"] = "%s; a built stair raised in place: at least %.2f" % [strongest["step_by"], MIN_DRAWN_STEP]
			step = MIN_DRAWN_STEP
		var ledged: bool = false
		for pair: Dictionary in group["pairs"]:
			pair["step"] = step
			pair["step_by"] = strongest["step_by"]
			# A ledge's step is its own: the rise its entry asks for, not the group's words. A ledge of the map-wide rule
			# (FIX.125) asks the group's step and at least MIN_DRAWN_STEP; where the land's bake took the way and its land
			# gives that much, the land's step, so that nothing is raised and the face stands where the land climbs. It
			# is steps of the ground as far as the tower below goes: a chain of them is a stack as any other.
			if is_rule_ledge(pair):
				var rise: float = maxf(step, MIN_DRAWN_STEP)
				pair["step_by"] = "a ledge by the map-wide rule (FIX.125): %s, at least %.2f" % [pair["step_by"], MIN_DRAWN_STEP]
				pair["ledge"]["rise"] = snappedf(rise, 0.01)
				pair["step"] = float(pair["ledge"]["rise"])
				(group["why"] as Array).append("the way up from %s to %s is a ledge by the map-wide rule, rising %.2f: a face between them" % [
					room_name(str(pair["lower"])), room_name(str(pair["upper"])), float(pair["step"])])
			elif pair.has("ledge"):
				ledged = true
				pair["step"] = float(pair["ledge"]["rise"])
				pair["step_by"] = "a ledge: the rise %.2f its entry in the overlay asks for" % float(pair["step"])
			# The step is between the floors, and a floor is the land under the room and its raising: the
			# raising makes up what the land does not already give, and nothing where it gives more. Where
			# the land falls the other way by more than a raising can reach), the way
			# cannot be given its step: it asks nothing, and stands in its room as a way of a whole storey
			# (border_ways()). (The land-aware fixes of TODO 0.4 -- a raising held to a hand's reach where the land
			# falls against the way -- were parked since 2026-09-30 and are gone; ARCH.13.)
			var land: float = layout.ground.ground_under(str(pair["upper"])) - layout.ground.ground_under(str(pair["lower"]))
			var pair_step: float = float(pair["step"])
			# FIX.125 package 1: a ledge an overlay's entry asks for (a climb, the readings' among them) climbs at least
			# MIN_DRAWN_STEP, past what a hand reaches if it must, by up to LEDGE_OVERREACH: 119221 Atop a Mountain
			# Summit, whose ledge asks 4.60 over 119220 Mountain Pass on land 8.22 lower, was raised the hand's 9.20 and
			# stood 0.98 over the pass. A ledge of the map-wide rule, read from nothing but the two rooms, keeps the
			# hand's reach (TODO 0.4: a summit in a hollow raised as far as a hand reaches).
			var reach: float = HAND_REACH
			if pair.has("ledge") and not is_rule_ledge(pair):
				reach = clampf(MIN_DRAWN_STEP - land, HAND_REACH, HAND_REACH + LEDGE_OVERREACH)
			if pair.has("ledge"):
				pair["wanted"] = snappedf(clampf(pair_step - land, 0.0, reach), 0.01)
				pair["against_land"] = reach + land < MIN_STEP
			else:
				pair["wanted"] = snappedf(maxf(pair_step - land, 0.0), 0.01)
				pair["against_land"] = float(pair["wanted"]) > HAND_REACH
			if pair_step - land > reach and not bool(pair["against_land"]):
				(group["why"] as Array).append("the land under %s stands %.2f over %s, which is up: raised as far as %s, %.2f, and a step of %.2f left" % [
					room_name(str(pair["lower"])), -land, room_name(str(pair["upper"])),
					"a hand reaches" if reach <= HAND_REACH else "a ledge's least step asks", reach, reach + land])
			if bool(pair["against_land"]):
				(group["why"] as Array).append("the land under %s stands %.2f over %s, which is up: no raising reaches it" % [
					room_name(str(pair["lower"])), -land, room_name(str(pair["upper"]))])
				continue
			add_equation(normal, right, index[str(pair["upper"])], index[str(pair["lower"])], float(pair["wanted"]), 1.0)
		# The exits along the ground between rooms of the group, other than the pairs' own, ask for one height.
		var level: Array[Array] = []
		var paired: Dictionary[String, bool] = {}
		for pair: Dictionary in group["pairs"]:
			paired[str(pair["a"]) + "|" + str(pair["b"])] = true
		for room: String in rooms:
			for direction: String in Grid.SIDES:
				for other: String in ExitRule.of_room(catalogue.rooms, room, direction):
					if not index.has(other) or other == room:
						continue
					var low: String = room if int(room) < int(other) else other
					var high: String = other if low == room else room
					var key: String = low + "|" + high
					if paired.has(key):
						continue
					paired[key] = true
					level.append([room, direction, other])
					add_equation(normal, right, index[room], index[other], 0.0, LEVEL_WEIGHT)
		# Anything fixes where the group stands; it is stood where it belongs below.
		normal[0][0] += 0.0001
		var solved: PackedFloat64Array = solve_linear(normal, right)
		# Where it stands: the lowest room opening onto the level world along the ground, or for water
		# its surface, for a cave mouth its open ground, for a tree the ground under it.
		var touching: Array[String] = []
		for room: String in rooms:
			for direction: String in Grid.SIDES:
				for other: String in ExitRule.of_room(catalogue.rooms, room, direction):
					if not index.has(other) and layout.frame_of(other) == layout.frame_of(room) and not room in touching:
						touching.append(room)
		var ground: Array[String] = []
		for room: String in rooms:
			match kind:
				"water":
					if catalogue.field(room, "terrain", "") != "UNDERWATER":
						ground.append(room)
				"cave":
					if sky_of(room) == OPEN:
						ground.append(room)
				"tree":
					if not said("tree", low_name(room)) and not said("tree_top", low_name(room)):
						ground.append(room)
		var standing: Array[String] = ground if not ground.is_empty() else (touching if not touching.is_empty() else rooms)
		var base: float = INF
		for room: String in standing:
			base = minf(base, solved[index[room]])
		var result: Dictionary = {}
		var lowest: float = INF
		var highest: float = -INF
		for room: String in rooms:
			result[room] = snappedf(solved[index[room]] - base, 0.01)
			lowest = minf(lowest, float(result[room]))
			highest = maxf(highest, float(result[room]))
		# A group that climbs more than two storeys -- a tower's stair drawn out along the ground, a
		# shaft of many storeys -- is a stack for a local space to draw, not steps of the ground: its
		# raisings and its floors both climb that far. Raisings that add up only to make up the land
		# falling against the ways (a summit in a hollow of the land up a chain of rooms, 8668-8670) are
		# steps of the ground whose floors climb a few units, and floors the land carries up with raisings
		# small are steps too; left flat, their ways climbed the wrong way.
		# A group with a ledge in it is steps of the ground by its entry, however far its raisings add up.
		if not ledged and highest - lowest > TOWER_CLIMB + SAME:
			group["raised"] = false
			(group["why"] as Array).append("rises %.1f over its %d rooms, more than two storeys: a stack of storeys for a local space, left on its level"
				% [highest - lowest, rooms.size()])
			for pair: Dictionary in group["pairs"]:
				pair["tower"] = true
			return
		# FIX.125 package 1: a group a far pair joined (find_pairs(), far_apart()), or whose ways do not close (a pair got
		# other than it wanted), is raised only where the rooms an exit along the ground joins stay within CLIFF of each
		# other; else it is left on its level. A way up to a platform and on up to the tunnel beside the one it left
		# (752 Platform over the Fiery Pit, between 749 and 748 Forgotten Tunnel), which the storeys' fallback leaves on one
		# level (Storeys.storey_level()), stood a tunnel 8.36 over the next: such a loop is no step of the ground.
		var far: bool = group["pairs"].any(func(pair: Dictionary) -> bool: return bool(pair.get("far", false)))
		var unclosed: bool = false
		for pair: Dictionary in group["pairs"]:
			if not bool(pair["against_land"]) and absf(float(result[str(pair["upper"])]) - float(result[str(pair["lower"])]) - float(pair["wanted"])) > 0.1:
				unclosed = true
		if far or unclosed:
			for link: Array in level:
				var apart: float = absf(float(result[str(link[0])]) - float(result[str(link[2])]))
				if apart > CLIFF:
					group["raised"] = false
					(group["why"] as Array).append("its ways up and down do not close: %s %s to %s would join two heights %.2f apart along the ground; left on its level"
						% [room_name(str(link[0])), link[1], room_name(str(link[2])), apart])
					return
		group["standing"] = standing.duplicate()
		group["standing_by"] = ("its surface" if kind == "water" else "its open ground" if kind == "cave" else "the ground under the tree") \
			if not ground.is_empty() else ("its lowest room opening onto the level world" if not touching.is_empty() else "its lowest room")
		# What could not be done: a way not given its step, an exit along the ground left joining two heights.
		for pair: Dictionary in group["pairs"]:
			pair["raised"] = true
			var got: float = float(result[str(pair["upper"])]) - float(result[str(pair["lower"])])
			pair["got"] = snappedf(got, 0.01)
			if not bool(pair["against_land"]) and absf(got - float(pair["wanted"])) > SAME:
				(group["why"] as Array).append("the way up from %s to %s is raised %.2f, not its %.2f: the ways round the group do not close"
					% [room_name(str(pair["lower"])), room_name(str(pair["upper"])), got, float(pair["wanted"])])
			if bool(pair["contradiction"]):
				(group["why"] as Array).append("%s and %s each say the other is up: the more of their ways won" % [
					room_name(str(pair["a"])), room_name(str(pair["b"]))])
		for link: Array in level:
			var apart: float = absf(float(result[str(link[0])]) - float(result[str(link[2])]))
			if apart > SAME:
				(group["why"] as Array).append("%s %s to %s joins two heights %.2f apart along the ground: a ramp" % [
					room_name(str(link[0])), link[1], room_name(str(link[2])), apart])
		group["heights"] = result
		for room: String in rooms:
			var height: float = result[room]
			if absf(height) > SAME:
				heights[room] = height
			records[room] = {"height": height, "derived": height, "origin": origin_of(group, room),
				"evidence": evidence_of(group, room, height), "group": group["id"], "kind": kind}
		# What FIX.125 decided of a room's ways, in its record, for `geo query room` and `elevation.gd show`.
		for pair: Dictionary in group["pairs"]:
			var notes: PackedStringArray = []
			if is_rule_ledge(pair):
				notes.append("the way up from %s to %s is a ledge by the map-wide rule, rising %.2f" % [
					room_name(str(pair["lower"])), room_name(str(pair["upper"])), float(pair["step"])])
			if notes.is_empty():
				continue
			for room: String in [str(pair["lower"]), str(pair["upper"])]:
				records[room]["evidence"] = "%s; %s" % [records[room]["evidence"], "; ".join(notes)]
		raise_ridge(group, heights, records)

	## Adds one equation, h[upper] - h[lower] = value with weight `weight`, to the normal equations.
	static func add_equation(normal: Array[PackedFloat64Array], right: PackedFloat64Array, upper: int, lower: int,
			value: float, weight: float) -> void:
		normal[upper][upper] += weight
		normal[lower][lower] += weight
		normal[upper][lower] -= weight
		normal[lower][upper] -= weight
		right[upper] += weight * value
		right[lower] -= weight * value

	## Gaussian elimination with the largest pivot, for the few rooms of one group.
	static func solve_linear(matrix: Array[PackedFloat64Array], values: PackedFloat64Array) -> PackedFloat64Array:
		var n: int = values.size()
		var a: Array[PackedFloat64Array] = []
		for row: PackedFloat64Array in matrix:
			a.append(row.duplicate())
		var b: PackedFloat64Array = values.duplicate()
		for column: int in range(n):
			var pivot: int = column
			for row: int in range(column + 1, n):
				if absf(a[row][column]) > absf(a[pivot][column]):
					pivot = row
			if absf(a[pivot][column]) < 1e-12:
				continue
			if pivot != column:
				var swap: PackedFloat64Array = a[pivot]
				a[pivot] = a[column]
				a[column] = swap
				var value: float = b[pivot]
				b[pivot] = b[column]
				b[column] = value
			for row: int in range(column + 1, n):
				var factor: float = a[row][column] / a[column][column]
				if factor == 0.0:
					continue
				for k: int in range(column, n):
					a[row][k] -= factor * a[column][k]
				b[row] -= factor * b[column]
		var x := PackedFloat64Array()
		x.resize(n)
		for row: int in range(n - 1, -1, -1):
			var total: float = b[row]
			for k: int in range(row + 1, n):
				total -= a[row][k] * x[k]
			x[row] = total / a[row][row] if absf(a[row][row]) > 1e-12 else 0.0
		return x

	## Where a pair's words stand among the step words, strongest first: 0 for a cliff, 4 for none.
	func word_rank(pair: Dictionary) -> int:
		for rank: int in range(steps.size()):
			if str(steps[rank][0]) == str(pair["words"][0]):
				return rank
		return steps.size()

	## How high one pair's step is: from its words for the ground, a cave mouth and water, half a
	## storey for a ramp under rock, a whole one for a shaft or a tree.
	func step_of(kind: String, pair: Dictionary) -> float:
		match kind:
			"ramp":
				pair["step_by"] = "a ramp under rock: half a storey"
				return RAMP
			"shaft":
				pair["step_by"] = "a shaft under rock: a whole storey"
				return STOREY
			"tree":
				pair["step_by"] = "a platform up in the tree: a whole storey over the ground"
				return STOREY
		var found: Array = pair["words"]
		if str(found[0]) == "none":
			pair["step_by"] = "the words say nothing of the rise: the default"
		else:
			pair["step_by"] = "%s ('%s', in %s of %s and %s)" % [found[0], found[2], found[3], room_name(str(pair["lower"])),
				room_name(str(pair["upper"]))]
		return float(found[1])

	## Why a room of a group has its height: the words, or a rule. A room left at the level's height
	## is there by the rule that stands the group on its lowest room opening onto the level world.
	func origin_of(group: Dictionary, room: String) -> String:
		if absf(float((group["heights"] as Dictionary).get(room, 0.0))) <= SAME:
			return "rule"
		for pair: Dictionary in group["pairs"]:
			if str(pair["upper"]) == room or str(pair["lower"]) == room:
				if str(pair["words"][0]) != "none" and str(group["kind"]) in ["terrain", "cave", "water"]:
					return "words"
		return "rule"

	## The evidence for a room's height, in a sentence: the pair that raised or sank it, its words and
	## the sentence they are in, or where the group stands.
	func evidence_of(group: Dictionary, room: String, height: float) -> String:
		if absf(height) <= SAME:
			return "%s: stands at the level's height, as %s of a group of %d" % [group["title"],
				group["standing_by"], (group["rooms"] as Array).size()]
		for pair: Dictionary in group["pairs"]:
			if str(pair["upper"]) != room and str(pair["lower"]) != room:
				continue
			var other: String = str(pair["lower"]) if str(pair["upper"]) == room else str(pair["upper"])
			var sentence: String = str(pair["sentence_lower"]) if not str(pair["sentence_lower"]).is_empty() else str(pair["sentence_upper"])
			if sentence.length() > 150:
				sentence = sentence.left(147) + "..."
			return "%s: %s %.2f %s %s; the step %.2f is %s%s" % [group["title"], "raised" if height > 0.0 else "sunk",
				absf(height), "over" if str(pair["upper"]) == room else "under", room_name(other), float(pair["step"]),
				pair["step_by"], (": “%s”" % sentence) if not sentence.is_empty() else ""]
		return "%s: %.2f off the level" % [group["title"], height]

	## Rooms of the very same, distinctive, name as a raised room, joined to it along the ground, raised
	## with it: the rest of a ridge or a ledge.
	func raise_ridge(group: Dictionary, heights: Dictionary[String, float], records: Dictionary[String, Dictionary]) -> void:
		var rooms: Array[String] = []
		rooms.assign(group["rooms"])
		var result: Dictionary = group["heights"]
		rooms.sort_custom(func(a: String, b: String) -> bool:
			return float(result[a]) > float(result[b]) or (is_equal_approx(float(result[a]), float(result[b])) and int(a) < int(b)))
		var ridge: Array = group["ridge"]
		for room: String in rooms:
			var height: float = result[room]
			if height <= SAME:
				continue
			var name: String = name_of(room)
			var many: int = int(names.get(name, 0))
			if name.is_empty() or not (many <= DISTINCT_NAME or (said("ridge", low_name(room)) and many <= DISTINCT_RIDGE_NAME)):
				continue
			var queue: Array[String] = [room]
			while not queue.is_empty() and ridge.size() < RIDGE_CAP:
				var at: String = queue.pop_back()
				for direction: String in Grid.SIDES:
					for other: String in ExitRule.of_room(catalogue.rooms, at, direction):
						if ridge.size() >= RIDGE_CAP:
							break
						if other in rooms or other in ridge or member_of.has(other) or heights.has(other) or name_of(other) != name:
							continue
						if layout.frame_of(other) != layout.frame_of(room) or layout.cell_of(other).z != layout.cell_of(room).z:
							continue
						# The rest of the edge stands no higher than the room it continues: raised by as much, save
						# where its own land stands higher, when its floor comes to that room's. A raising that made
						# up the land falling under that room (Rapid Water, 7431, over its waterfall) is not
						# stacked on land that does not fall (7432 stood 6 over it).
						var lift: float = height
						if lift <= SAME:
							continue
						ridge.append(other)
						queue.append(other)
						heights[other] = lift
						result[other] = lift
						records[other] = {"height": lift, "derived": lift, "origin": "ridge", "group": group["id"],
							"kind": group["kind"], "evidence": "%s: raised %.2f with %s, the same name joined along the ground" % [
								group["title"], lift, room_name(room)]}

	## Bridges joined end to end are one deck at one height, the highest of them, as MapLayout.settle_bridges() stands
	## them on the land: a bridge is drawn as its deck alone (MapTerrain.build() lays no ground under it), so two decks
	## at two heights stood a step apart with nothing between. On adra.xml one chain: the causeway in Dunland,
	## Fragmented Road near Some Brush (14323) on the level beside Crumbling Remains of a Road (14330) raised 3.89
	## (FIX.144; the rope bridge of Mirkwood's canopy, the first case, is a local space's since b782bda3).
	func raise_decks(groups: Array[Dictionary], heights: Dictionary[String, float], records: Dictionary[String, Dictionary]) -> void:
		var bridges: Dictionary[String, bool] = {}
		for id: String in LayoutLand.bridges_among(catalogue, overlay):
			bridges[id] = true
		var seen: Dictionary[String, bool] = {}
		for start: String in bridges:
			if seen.has(start) or absf(float(heights.get(start, 0.0))) <= SAME:
				continue
			var chain: Array[String] = [start]
			seen[start] = true
			var head: int = 0
			while head < chain.size():
				var room: String = chain[head]
				head += 1
				for direction: String in Grid.SIDES:
					var back: String = MapPresentation.opposite(direction)
					for other: String in bridges:
						if seen.has(other) or layout.frame_of(other) != layout.frame_of(room) \
								or layout.cell_of(other).z != layout.cell_of(room).z:
							continue
						if other in ExitRule.of_room(catalogue.rooms, room, direction) or room in ExitRule.of_room(catalogue.rooms, other, back):
							seen[other] = true
							chain.append(other)
			if chain.size() < 2:
				continue
			var top: String = chain[0]
			for room: String in chain:
				if float(heights.get(room, 0.0)) > float(heights.get(top, 0.0)):
					top = room
			var height: float = float(heights.get(top, 0.0))
			if height <= SAME:
				continue
			for room: String in chain:
				var was: float = float(heights.get(room, 0.0))
				if was >= height - SAME:
					continue
				var said: String = "raised %.2f with %s: bridges joined end to end are one deck" % [height, room_name(top)]
				heights[room] = height
				var record: Dictionary = records.get(room, {})
				if record.is_empty():
					var from: Dictionary = records.get(top, {})
					record = {"derived": height, "origin": "deck", "group": from.get("group", ""), "kind": from.get("kind", ""), "evidence": said}
				else:
					record["evidence"] = "%s; %s" % [record.get("evidence", ""), said]
					if member_of.has(room):
						(groups[member_of[room]]["heights"] as Dictionary)[room] = height
				record["height"] = height
				records[room] = record
				counts["deck_raised"] = int(counts.get("deck_raised", 0)) + 1

	# --- The hand ---

	## A room's `elevation` in the overlay wins over what was worked out: a height in room units, or
	## null for none. Read from the rooms' own entries only; a region or a terrain raises nothing.
	func apply_hand(heights: Dictionary[String, float], records: Dictionary[String, Dictionary]) -> void:
		if overlay == null:
			return
		var hands: int = 0
		var rooms: Dictionary = overlay.rooms()
		for id: String in rooms:
			var entry: Dictionary = rooms[id]
			if not entry.has("elevation") or not catalogue.rooms.has(id):
				continue
			# A room of the world's frame stands on the grid (step 3 turns a hand's height there into a clue to the bake).
			if layout.frame_of(id) == MapLayout.WORLD:
				continue
			var value: Variant = entry["elevation"]
			var record: Dictionary = records.get(id, {"derived": 0.0, "group": "", "kind": ""})
			var derived: float = float(record.get("derived", 0.0))
			hands += 1
			if value == null:
				heights.erase(id)
				record["height"] = 0.0
				record["origin"] = "off"
				record["evidence"] = "kept on its level by hand in the overlay (elevation: null)%s" % (
					"; the words and rules gave %.2f" % derived if absf(derived) > SAME else "")
			else:
				var height: float = clampf(float(value), -HAND_REACH, HAND_REACH)
				if absf(height) > 0.0001:
					heights[id] = height
				else:
					heights.erase(id)
				record["height"] = height
				record["origin"] = "hand"
				record["evidence"] = "set to %.2f by hand in the overlay%s" % [height,
					"; the words and rules gave %.2f" % derived if absf(derived) > SAME else ""]
			records[id] = record
		counts["hand"] = hands

	# --- The ways ---

	## Every way up or down between two rooms beside each other on one level, of a group raised here or
	## with a room a hand raised, whose floors now stand apart the way it goes: it stands on the side of the room facing the other,
	## and rises as far as the floors stand apart, the land under them included (GroundHeight.room_floor()), so
	## that what is built is as tall as the drop it is seen to climb. A way whose floors stand apart the
	## other way -- the land falling further than the words' step, a hand's height -- is not one: it is
	## counted as `contradicted` and stands in its room as a way of a whole storey (RoomLayout).
	func border_ways(pairs: Array[Dictionary], heights: Dictionary[String, float]) -> Dictionary[String, Dictionary]:
		var result: Dictionary[String, Dictionary] = {}
		var contradicted: int = 0
		# The ways of a group of steps of the ground left flat as a stack of storeys whose floors go the wrong
		# way: not border ways either, counted apart so that they are not lost (34 were, uncounted, before
		# the tower test looked at the floors).
		var contradicted_flat: int = 0
		var ledges: int = 0
		var eased: int = 0
		# The ledges are shaped first, the lowest first (round 5): a ledge keeps off the heads of those that come up
		# into its lower room, and is not laid as another ledge of its two rooms is where it has the choice, so each
		# is shaped after those under it. Whatever order the pairs come in, the shapes are the same.
		var ledged: Array[Dictionary] = []
		for pair: Dictionary in pairs:
			pair.erase("ledge_shape")
			if pair.has("ledge") and bool(pair["adjacent"]):
				ledged.append(pair)
		ledged.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var low_a: float = layout.ground.ground_under(str(a["lower"])) + float(heights.get(str(a["lower"]), 0.0))
			var low_b: float = layout.ground.ground_under(str(b["lower"])) + float(heights.get(str(b["lower"]), 0.0))
			if not is_equal_approx(low_a, low_b):
				return low_a < low_b
			return str(a["lower"]) + "|" + str(a["upper"]) < str(b["lower"]) + "|" + str(b["upper"]))
		var rule_drawn: int = 0
		for pair: Dictionary in ledged:
			shape_ledge(pair, heights)
			ledges += int((pair.get("ledge_shape", {}) as Dictionary).has("ledge"))
			eased += int((pair.get("ledge_shape", {}) as Dictionary).has("eased"))
			rule_drawn += int(is_rule_ledge(pair) and (pair.get("ledge_shape", {}) as Dictionary).has("ledge"))
		for pair: Dictionary in pairs:
			# A pair of a group left to a local space has a way on a side only where a hand raised a room of it.
			var raised: bool = bool(pair.get("raised", false)) or heights.has(str(pair["a"])) or heights.has(str(pair["b"])) \
				or pair.has("ledge")
			if bool(pair["adjacent"]) and not raised and bool(pair.get("tower", false)):
				for way: Dictionary in pair["ways"]:
					var apart: float = layout.ground.ground_under(str(way["to"])) - layout.ground.ground_under(str(way["from"]))
					if (way["dir"] == "up" and apart < -SAME) or (way["dir"] == "down" and apart > SAME):
						contradicted_flat += 1
			if not bool(pair["adjacent"]) or not raised:
				continue
			for way: Dictionary in pair["ways"]:
				var from: String = way["from"]
				var to: String = way["to"]
				var rise: float = layout.ground.ground_under(to) + float(heights.get(to, 0.0)) - layout.ground.ground_under(from) - float(heights.get(from, 0.0))
				if (way["dir"] == "up" and rise <= SAME) or (way["dir"] == "down" and rise >= -SAME):
					if (way["dir"] == "up" and rise < -SAME) or (way["dir"] == "down" and rise > SAME):
						contradicted += 1
					continue
				var side: int = side_between(from, to)
				if side < 0:
					continue
				var border: Dictionary = {"side": side, "to": to, "rise": snappedf(rise, 0.01),
					"joined": to in ExitRule.of_room(catalogue.rooms, from, Grid.SIDES[side]) \
						or from in ExitRule.of_room(catalogue.rooms, to, Grid.SIDES[(side + 2) % 4])}
				# A ledge (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"): both ends carry where it runs, worked out once for the pair from
				# its lower room, so that the two rooms place it alike. Not where an exit along the ground joins the
				# two as well: the ground runs on there, and the way stands beside it as it always did.
				if pair.has("ledge_shape") and not bool(border["joined"]):
					border.merge(pair["ledge_shape"])
				result[from + ":" + str(way["dir"])] = border
		counts["ledges"] = ledges
		counts["rule_ledges_drawn"] = rule_drawn
		counts["eased"] = eased
		counts["contradicted"] = contradicted
		counts["contradicted_flat"] = contradicted_flat
		return result

	# --- Words and skies ---

	## The compass side of `a` that faces `b`, east or west where they are as far apart both ways.
	func side_toward(a: String, b: String) -> String:
		var offset: Vector3i = layout.cell_of(b) - layout.cell_of(a)
		if absi(offset.x) >= absi(offset.y):
			return "east" if offset.x > 0 else "west"
		return "north" if offset.y > 0 else "south"

	## The sentence of a room's description that best speaks of the rise: one with step words, the side
	## it lies on, and up for the lower room or down for the upper; "" where none has step words.
	func best_sentence(room: String, side: String, up: bool) -> String:
		var best: String = ""
		var score: float = 0.0
		if not cut.has(room):
			cut[room] = sentences(text_of(room, false))
		for sentence: String in cut[room]:
			var points: float = 0.0
			if any_step.search(sentence) != null:
				points += 2.0
			if said(side, sentence):
				points += 1.5
			if said("up" if up else "down", sentence):
				points += 1.0
			if said("shaft", sentence) or said("ramp", sentence):
				points += 1.0
			if points > score:
				score = points
				best = sentence
		return best if score >= 2.0 else ""

	## A text cut into sentences after a full stop, a question or an exclamation mark.
	static func sentences(text: String) -> PackedStringArray:
		var result: PackedStringArray = []
		var start: int = 0
		for i: int in range(text.length()):
			if text[i] in [".", "!", "?"] and (i + 1 >= text.length() or text[i + 1] == " "):
				var piece: String = text.substr(start, i + 1 - start).strip_edges()
				if not piece.is_empty():
					result.append(piece)
				start = i + 1
		var rest: String = text.substr(start).strip_edges()
		if not rest.is_empty():
			result.append(rest)
		return result

	func said(pattern: String, text: String) -> bool:
		return (words[pattern] as RegEx).search(text) != null

	func normalize(text: String) -> String:
		return words["spaces"].sub(text.to_lower(), " ", true).strip_edges()

	func name_of(room: String) -> String:
		return str(catalogue.rooms[room].get("name", ""))

	## A room's name, lower case with its spaces collapsed.
	func low_name(room: String) -> String:
		if not lowered.has(room):
			lowered[room] = normalize(name_of(room))
		return lowered[room]

	func room_name(room: String) -> String:
		return "%s (%s)" % [name_of(room), room]

	## A room's description, lower case with its spaces collapsed; with its name before it when
	## `named`, as MapPresentation.room_text() gives it.
	func text_of(room: String, named: bool = false) -> String:
		if not named:
			if not texts.has(room):
				texts[room] = normalize(catalogue.field(room, "description", ""))
			return texts[room]
		return low_name(room) + " . " + text_of(room)

	## What is over a room: the one sky rule, the light's (SkyRule), over this layout, remembered.
	func sky_of(room: String) -> String:
		if not skies.has(room):
			skies[room] = sky_rule.sky(room)
		return skies[room]

	# --- The ground a space stands on inside its anchor room ---

	## How high a room's ground stands at `at`, east and north of its middle in room units, off its
	## floor: its hills where it is not indoors and the slope of a raised room to its neighbours, as the
	## room's own ground is drawn (TerrainFacts.relief_of(), relief_height()). Asked by
	## MapLayout.apply_elevation() once these heights are applied, for a space standing inside the room.
	## Read over the layout solved, which on a worker thread is not the catalogue's own yet: through a
	## catalogue of the same rooms that holds it, whose exits are every exit of the map.
	func ground_at(room: String, at: Vector2) -> float:
		if not catalogue.rooms.has(room):
			return 0.0
		var map: MapCatalogue = catalogue
		if not is_same(layout, catalogue.layout):
			if _ground_map == null:
				_ground_map = MapCatalogue.new()
				_ground_map.rooms = catalogue.rooms
				_ground_map.cells = catalogue.cells
				_ground_map.server_ids = catalogue.server_ids
				_ground_map.layout = layout
			map = _ground_map
		# A room on the grid (on_grid(): the world's storey 0, a whole cell) has the ground's height at the spot, whatever the
		# hills it had (SPEC section 2: footprint ground is at()); read of the layout solved over.
		if layout.ground.has_land() and TerrainFacts.grid_floor(layout, room):
			var middle: Vector2 = layout.rect_of(room).get_center()
			# (Its floor is the ground at its middle: grid_floor().)
			return layout.ground.at(middle.x * Grid.SIZE + at.x, -middle.y * Grid.SIZE - at.y) - layout.ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
		var relief: PackedFloat32Array = TerrainFacts.relief_of(map, room, not sky_rule.indoor(room))
		return ReliefHeight.relief_height(relief, Vector2(at.x, -at.y))
