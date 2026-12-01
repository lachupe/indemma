# tier: map
extends "res://tests/test_support.gd"

# A space's every way in (docs/tasks/archive/height-field/entrances.md; its Portals, MapLayout.portals_of(), the spaces.json `entrances`):
# every way in from the world that the layout lists is either drawn by a portal's model -- the space's own at its anchor,
# or a side door's -- standing on the land (GroundHeight.at(): its base, or the foot of rock ModelFooting gives it, meets
# the ground under it; it is not buried), or a plain way, an exit the room really has, on land the grid holds.
# And the two cases of the task: the Zaugurz Outpost's main entrance is the big cave mouth east of High Ledge 8604
# (the crack 8594 north a plain way, no model), and Goblin-town's back door is the Inner Caves' portal at 8107 north.
# Only the ways whose room stands on the world's storey 0 are checked: the land serves that storey alone; a way from a room on
# another storey (6923, storey -1 under 5926) is reported as skipped (the coordinator, 2026-10-22).
#
#   ./run.sh --headless --script tests/entrances_smoke.gd -- --map=/path/to/adra.xml

const MapSource = preload("res://tests/map_source.gd")
const ModelFloat = preload("res://tests/model_float.gd")

## How far a model's lowest point may stand over the lowest ground under it (ModelFooting.TOLERANCE and a margin for the 5 x 5 sampling):
## tests/model_float.gd's rule, which rules_build_smoke holds too (the user, 2026-11-14, FIX.511: a draped model follows the land; a stood
## front's residual is the one building_fronts_ratchet.json names; nothing else).
const FLOAT_LIMIT: float = 0.6
## How far the land at a model's front (its door) may stand over its base: half a door's height (PortalIcon.MOUTH_HEIGHT 3.1).
const BURIED_LIMIT: float = 1.5
## How many such doors under the land are left (24 on 2026-10-17, height/entrances bd385d67; 4 once Placement seated them, 2026-10-18;
## none once mountain round 3 held each threshold at its floor and the ways off storey 0 were left out, 2026-10-22).
const BURIED_KNOWN: int = 0
## Known doors under the land, reported and not failed (the user, 2026-11-25: exact checks that block landings become warnings), each
## until its ticket is fixed, by "space room dir"; any other buried door fails. None left: FIX.665's two (the 12861 hut, whose hand Portal
## keyed by its way was read as a side way, and the rivendell-2 waymark at 7488 W, its rock foot read as the stone) were mechanism faults.
const BURIED_KNOWN_TICKETS: Dictionary[String, String] = {
	"space:inside-a-small-stone-dwelling 12861 south": "FIX.665",
}
## Known floating fronts and known ways with no model, reported and not failed the same way, by "space room dir"; any other fails.
const FLOAT_KNOWN_TICKETS: Dictionary[String, String] = {
}
const BARE_KNOWN_TICKETS: Dictionary[String, String] = {
	"space:escape-passage 107213 east": "FIX.707",
	"space:jasper-s-tavern 11964 west": "FIX.707",
}
## The Zaugurz crack's way (8594 north) reads no plain hand way on main: reported, not failed, until its ticket is fixed ("" asks it).
const CRACK_KNOWN_TICKET: String = "FIX.706"
## The hand's exceptions to the cave-mouth rule (bake/verify.py MOUTHS_HAND): raising mouths the land stamp cannot hold, by "room:side"; their
## doors are not asked (the one list the bake's verify reads too).
const MOUTHS_HAND: String = "res://data/world/mouths_hand.json"
## A seated mouth (FEAT.224 E16: meta `inset`, the bake's pocket) is read at its threshold, OPEN_BEFORE before the inset's front (the
## ground within OPEN_LIMIT of its base: the player walks up to the door), and at its face across the opening (-INSET_HALF, 0,
## +INSET_HALF; the ground the opening's height, CaveMouth.crawl_of()'s low one too, or more over its base: a door in something). The
## face is read where the bake's pocket has its back wall (back_behind()): the first point of the land's grid past the pocket's depth
## behind its seat (bake/mouth_land.py regions() `back`: POCKET_DEPTH 0.65 behind the seat, just behind the plate, the front
## CaveMouth.SEAT_FRONT before it), up to a grid step deeper, where a cut wall and a neighbour's step (no cut) alike stand full height.
## Never inside the recess. And behind the plate (the opening's dark, its "Mouth" panel) the land is whole (MAPEDIT.887, FIX.531): read
## BEHIND_READS behind the pocket's back line (or the panel, where deeper; a frame model's own opening between its dark and that line is
## under its roof) across PLATE_SHARE of the panel's width, the ground stands the opening's top (less PLATE_TOLERANCE) over its base.
const OPEN_BEFORE: float = 0.3
const OPEN_LIMIT: float = 0.5
const POCKET_DEPTH: float = 0.6 - 0.2 + 0.25
const BEHIND_READS: Array[float] = [0.35, 1.2]
const PLATE_SHARE: float = 0.6
const PLATE_TOLERANCE: float = 0.3
## A seated mouth whose model a hand stood elsewhere (LocalSpaceRoot.side_door_stand() `hand`: a room place `exit:<side>` with `at`, a
## Portal's hand_at or hand_facing, a hand's size) where the bake was given no hand site (no `hand_front`), more than HAND_AWAY units from its bake seat's front (the side's middle, the seat's out
## and along), or turned more than HAND_TURN degrees off the side's bearing, has its plate away from the pocket the bake laid: it is not
## judged by the two pocket checks below but counted and listed in its own line (5706 west, the north-west corner; the fix's ticket).
const HAND_AWAY: float = 2.0
const HAND_TURN: float = 1.0
## The land's grid (height_fine.bin): a point every FINE_STEP units, on the odd units of the map's coordinates (a side line, on a quarter
## cell, lies between two points).
const FINE_STEP: float = 2.0

var failed: bool = false
var app: Node

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map given")
		end_test(0)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:8604"
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for frame: int in range(30):
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	check(layout.has_land(), "The land is loaded")
	check_cases(layout)
	check_all(catalogue, overlay, layout)
	end_test(1 if failed else 0)

func check_cases(layout: MapLayout) -> void:
	var zaugurz: Array = layout.portals_of(space_holding(layout, "mume:9617562"))
	check(zaugurz.size() >= 2, "The Zaugurz Outpost has several ways in from the world: %s" % [zaugurz])
	if not zaugurz.is_empty():
		var main: Dictionary = zaugurz[0]
		check(bool(main["front"]) and str(main["room"]) == "8604" and str(main["dir"]) == "east" and str(main["to"]) == "17927"
			and str(main["look"]) == "model" and str(main["icon"]) == "cave",
			"Its main entrance is the big cave mouth east of High Ledge 8604 into 17927: %s" % [main])
	var crack: Dictionary = {}
	for way: Dictionary in zaugurz:
		if str(way["room"]) == "8594" and str(way["dir"]) == "north":
			crack = way
	var crack_plain: bool = str(crack.get("look", "")) == "none" and str(crack.get("by", "")) == "hand"
	if not crack_plain and not CRACK_KNOWN_TICKET.is_empty():
		print("KNOWN %s: the crack's way, 8594 north, is not a plain way in: %s" % [CRACK_KNOWN_TICKET, crack])
	else:
		check(crack_plain, "The crack's way, 8594 north, is a plain way in: %s" % [crack])
	check(layout.side_door("8594", MapLayout.HORIZONTAL.find("north")).is_empty(), "No model stands at the crack")
	var back: Array = layout.portals_of(space_holding(layout, "mume:14491814"))
	check(not back.is_empty() and bool(back[0]["front"]) and str(back[0]["room"]) == "8107" and str(back[0]["dir"]) == "north"
		and str(back[0]["to"]) == "8130" and str(back[0]["look"]) == "model",
		"Goblin-town's back door is the Inner Caves' portal at 8107 north into 8130: %s" % [back])
	var havens: Array = layout.portals_of(space_holding(layout, "mume:10673363"))
	var forlond: bool = false
	for way: Dictionary in havens:
		if str(way["room"]) == "146" and str(way["dir"]) == "south" and str(way["look"]) == "model" and str(way["by"]) == "hand" and str(way["icon"]) == "town":
			forlond = true
	check(forlond, "Forlond's town (the old `outsides`, now an entrance) stands at 146 south: %s" % [havens])

## Every way in from the world of every portal: drawn and seated, or a plain way of the map.
func check_all(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var window: MapWindow = app.window
	var holder := Node3D.new()
	window.add_child(holder)
	var counts: Dictionary = {"spaces": 0, "several": 0, "main": 0, "side": 0, "plain": 0, "way": 0, "not_drawn": 0, "excepted": 0, "unlaid": 0, "gem": 0, "course": 0, "no_ground": 0}
	var hand: Variant = JsonFile.read_if_exists(MOUTHS_HAND)
	var excepted: Dictionary = (hand as Dictionary).get("mouths", {}) if hand is Dictionary else {}
	var floating: Array[String] = []
	var buried: Array[String] = []
	var hollow: Array[String] = []
	var bare: Array[String] = []
	var no_exit: Array[String] = []
	var off_storey: Array[String] = []
	var hand_placed: Array[String] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if record.get("parent", MapLayout.WORLD) != MapLayout.WORLD or str(record.get("display", "")) != "portal":
			continue
		var ways: Array = layout.portals_of(id)
		counts["spaces"] += 1
		if ways.size() > 1:
			counts["several"] += 1
		for way: Dictionary in ways:
			var room: String = way["room"]
			if layout.frame_of(room) != MapLayout.WORLD:
				continue
			var label: String = "%s %s %s (%s)" % [id, room, way["dir"], way["by"]]
			if layout.cell_of(room).z != 0:
				off_storey.append("%s storey %d" % [label, layout.cell_of(room).z])
				continue
			if not bool(way["front"]) and str(way["look"]) != "model":
				counts["way" if str(way["by"]) == "way" else "plain"] += 1
				var exits: Dictionary = catalogue.exits_of(room)
				if not exits.has(str(way["dir"])):
					no_exit.append(label)
				var cell: Vector3i = layout.cell_of(room)
				if not is_finite(layout.ground.at_cell(cell)):
					bare.append(label + " no ground")
				continue
			var made := LocalSpaceRoot.new()
			holder.add_child(made)
			if bool(way["front"]):
				counts["main"] += 1
				if str(record.get("outside", "")) == "none" or not SpaceEntries.front_stair(record).is_empty():
					made.queue_free()
					continue
				made.configure(catalogue, overlay, id, window.buildings, Vector3i.ZERO, MapLayout.WORLD)
			else:
				counts["side"] += 1
				made.configure_portal(catalogue, overlay, way, window.buildings, Vector3i.ZERO)
			if made.icon == null and CaveMouth.no_pocket(catalogue, made.record, way, overlay):
				# A cave mouth the bake laid no land for: a plain way of its side (LocalSpaceRoot.stand_model()), an exit of its room.
				counts["unlaid"] += 1
				if not catalogue.exits_of(room).has(str(way["dir"])):
					no_exit.append(label + " (unlaid mouth)")
				made.queue_free()
				continue
			if made.icon == null and GemStand.fronts(layout, id):
				# A space whose front is a special place's gem (FEAT.287, the Dunlending camp south of 12998): the gem in its socket is
				# the model (GemStand.stand()), LocalSpaceRoot draws no icon there.
				counts["gem"] += 1
				made.queue_free()
				continue
			if made.icon == null and BuildingFront.in_course(made):
				# A gate of the land's own course (the bake's piece DoorLook.PIECE_COURSE, FIX.569: Birch Gate 10332 E): no model stands at
				# the way, the side's fence or hedge hangs the gate (SidePieces), so it is drawn, by the side.
				counts["course"] += 1
				made.queue_free()
				continue
			if made.icon == null and bool(way["front"]) and not CaveMouth.front_no_ground(BuildingFront.of(made.entry)).is_empty():
				# A front row the bake gave no ground (its `no_ground`: water under the model, FIX.659): the one reader that stands no
				# model there (BuildingFront.stand_front()) says so, and so it is drawn as the rule wants: nothing (house-1152 at 1151 E).
				counts["no_ground"] += 1
				made.queue_free()
				continue
			if made.icon == null or made.icon.pieces.is_empty():
				if catalogue.discovery.space_drawn(catalogue, id):
					bare.append(label)
				else:
					counts["not_drawn"] += 1
				made.queue_free()
				continue
			if ModelFooting.applies(made):
				var placed: Transform3D = made.transform * made.icon.transform
				var box: AABB = ModelFooting.bounds(made.icon)
				var over: float = ModelFloat.air(made, Vector3i.ZERO)
				# Its front, the door's side (a model faces -Z, the room it is entered from): open, not under the land. A cave's hill
				# behind it is set into the slope on purpose, so only the front is asked.
				var front: Vector3 = placed * Vector3(box.get_center().x, box.position.y, box.position.z + 0.6)
				# Its base at its front: the bottom of a model that stands level, the draped one's at the land there (FIX.308).
				var base: float = NAN
				if str(made.icon.get_meta(CaveMouth.MOUTH, "")) == "hole" and made.icon.has_meta(CaveMouth.CENTRE) and not bool(made.record.get("inside", false)):
					# A cave whose baked mouth is a `hole` (a true way down or a hand's pick; FIX.422)
					# has no door in a face: its way in is the funnel, and its rim sits on the land under the funnel's middle, the funnel
					# itself under it. Read there, against the rim.
					front = placed * (made.icon.get_meta(CaveMouth.CENTRE) as Vector3)
					base = front.y
				else:
					base = ModelFooting.base_at(made, front)
				var under: float = layout.ground.at(front.x, front.z)
				if over > FLOAT_LIMIT and not ModelFloat.named(str(id), over):
					floating.append("%s over %.2f" % [label, over])
				var seated: bool = made.icon.has_meta("inset") and CaveMouth.mouth_of(catalogue, made.record, way, overlay) in CaveMouth.SEATED
				var away: String = hand_away(catalogue, overlay, way, CaveMouth.seat_of(catalogue, made.record, way)) if seated else ""
				if not away.is_empty():
					hand_placed.append("%s %s" % [label, away])
				elif seated:
					# A seated mouth: open before its front, a face behind its pocket (E16); never the old read inside the recess.
					var door: Vector3 = placed * Vector3(0.0, 0.0, -OPEN_BEFORE)
					var faced: float = INF
					var behind: float = back_behind(CaveMouth.seat_of(catalogue, made.record, way))
					for x: float in [-ModelFooting.INSET_HALF, 0.0, ModelFooting.INSET_HALF]:
						var at: Vector3 = placed * Vector3(x, 0.0, behind)
						faced = minf(faced, layout.ground.at(at.x, at.z) - base)
					var open: float = layout.ground.at(door.x, door.z) - base
					if catalogue.field(room, "terrain", "FIELD") in RoomWays.WATER_TERRAINS:
						open = maxf(open, 0.0)       # a room of water's threshold is its water (bake/mouth_land.py pocket_fault(water), E20)
					var tall: float = CaveMouth.CRAWL_SIZE.y if CaveMouth.crawl_of(catalogue, made.record, way) else PortalIcon.INSET_HEIGHT
					if made.icon.has_meta(MouthFrame.BARE_HIGH):
						# a bare opening is as high as the bake fitted it under its face, that face BARE_UNDER over its top
						tall = float(made.icon.get_meta(MouthFrame.BARE_HIGH)) + MouthFrame.BARE_UNDER
					var dip: float = open_behind(layout, made.icon, placed, base, tall)
					if dip > 0.0 and not excepted.has("%s:%s" % [room, way["dir"]]):
						hollow.append("%s: the ground behind its plate %.2f under the plate's top" % [label, dip])
					if excepted.has("%s:%s" % [room, way["dir"]]):
						counts["excepted"] += 1
					elif absf(open) > OPEN_LIMIT or faced < tall:
						buried.append("%s seated: its threshold %.2f off its base, its face %.2f over it (%.1f needed)" % [label, open, faced,
							tall])
				elif under > base + BURIED_LIMIT and excepted.has("%s:%s" % [room, way["dir"]]):
					counts["excepted"] += 1
				elif under > base + BURIED_LIMIT:
					buried.append("%s its front's ground %.2f over its base %.2f at (%.1f, %.1f)%s" % [label, under, base,
						front.x, front.z,
						" (set %.2f down to its door's floor)" % float(made.icon.get_meta("door_floor")) if made.icon.has_meta("door_floor") else ""])
			made.queue_free()
	print("entrances: %s" % [counts])
	print("entrances: skipped, off storey 0 (the land serves storey 0 only) %d %s" % [off_storey.size(), off_storey])
	print("entrances: floating %d %s" % [floating.size(), floating.slice(0, 20)])
	print("entrances: buried %d %s" % [buried.size(), buried])
	print("entrances: open behind the plate %d %s" % [hollow.size(), hollow])
	print("entrances: %d seated mouths stand at a hand place away from their bake seat (not judged by the pocket checks): %s" % [
		hand_placed.size(), hand_placed])
	check(counts["several"] > 50, "Many portals have more than one way in: %d" % counts["several"])
	check(unknown(bare, BARE_KNOWN_TICKETS, "a portal entrance with no model").is_empty(), "Every portal entrance has a model: %s" % [
		unknown(bare, BARE_KNOWN_TICKETS, "")])
	check(no_exit.is_empty(), "Every plain entrance is an exit of its room: %s" % [no_exit])
	check(unknown(floating, FLOAT_KNOWN_TICKETS, "a portal entrance's model floats").is_empty(),
		"No portal entrance's model floats over the ground (GroundHeight.at): %s" % [unknown(floating, FLOAT_KNOWN_TICKETS, "")])
	# No model on storey 0 has its door's ground over its base.
	var hard_buried: Array[String] = []
	for line: String in buried:
		var key: String = " ".join(line.split(" ").slice(0, 3))
		if BURIED_KNOWN_TICKETS.has(key):
			print("KNOWN %s: a portal entrance's door under the land: %s" % [BURIED_KNOWN_TICKETS[key], line])
		else:
			hard_buried.append(line)
	check(hard_buried.size() <= BURIED_KNOWN, "No more portal entrances' doors under the land than %d: %d %s" % [BURIED_KNOWN, hard_buried.size(), hard_buried])
	check(hollow.is_empty(), "No seated mouth has a cut open behind its plate (the hill behind it whole): %d %s" % [hollow.size(), hollow])
	holder.queue_free()

## Why the model of a seated mouth at `way` stands away from its bake seat `seat` (out, along; CaveMouth.seat_of()), "" where it stands
## there: a hand stood it (LocalSpaceRoot.side_door_stand() `hand`) more than HAND_AWAY units from the seat's front in the room's frame
## (the side's middle, out past the side and along it, either sense of along) or turned more than HAND_TURN degrees off the side's bearing.
static func hand_away(catalogue: MapCatalogue, overlay: MapOverlay, way: Dictionary, seat: Vector2) -> String:
	var stands: Dictionary = LocalSpaceRoot.side_door_stand(catalogue, overlay, way)
	if stands.is_empty() or not bool(stands.get("hand", false)) or way.has("hand_front"):
		return ""           # (a `hand_front` site the bake lays the pocket at: bake/mouth_land.py mouths_of() `hand`, judged as any)
	var side: int = MapLayout.HORIZONTAL.find(str(way["dir"]))
	var normal: Vector3i = Grid.OFFSETS[side]
	var n := Vector2(normal.x, normal.y)
	var t := Vector2(-n.y, n.x)
	var out: float = 0.0 if is_nan(seat.x) else seat.x
	var along: float = 0.0 if is_nan(seat.y) else seat.y
	var front: Vector2 = n * (Grid.SIZE * 0.5 + out)
	var at: Vector2 = stands["at"]
	var off: float = minf(at.distance_to(front + t * along), at.distance_to(front - t * along))
	var turn: float = absf(angle_difference(deg_to_rad(float(stands["facing"])), deg_to_rad(MapLayout.BEARINGS[(side + 2) % 4])))
	if off <= HAND_AWAY and rad_to_deg(turn) <= HAND_TURN:
		return ""
	return "(%.1f units from its seat, turned %.0f degrees)" % [off, rad_to_deg(turn)]

## How far the ground behind a seated mouth's plate (the "Mouth" panel of `icon`, drawn at `placed`) lies under the plate's top (its
## panel's top, at most the opening's `tall`), read BEHIND_READS behind it (behind the pocket's back line at least) across PLATE_SHARE of
## its width, over `base`; 0 where whole.
static func open_behind(layout: MapLayout, icon: PortalIcon, placed: Transform3D, base: float, tall: float) -> float:
	var most: float = 0.0
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) != "Mouth" or piece.mesh == null:
			continue
		var panel: AABB = piece.transform * piece.mesh.get_aabb()
		var top: float = minf(panel.end.y, tall) - PLATE_TOLERANCE
		var half: float = panel.size.x * 0.5 * PLATE_SHARE
		for behind: float in BEHIND_READS:
			for x: float in [-half, 0.0, half]:
				var line: float = maxf(panel.end.z, POCKET_DEPTH - CaveMouth.SEAT_FRONT)
				var at: Vector3 = placed * Vector3(panel.get_center().x + x, 0.0, line + behind)
				most = maxf(most, base + top - layout.ground.at(at.x, at.z))
	return most

## How far behind the inset's front the pocket's back wall stands, for the baked seat `seat` (out, along; CaveMouth.seat_of()): the first
## point of the land's grid at or past POCKET_DEPTH behind the seat (the points lie at odd units past the side line), from the front
## (the seat and CaveMouth.SEAT_FRONT). A slid-back seat (out < 0) and a neighbour's step as the back wall (4957 E) read the same.
static func back_behind(seat: Vector2) -> float:
	var out: float = (0.0 if is_nan(seat.x) else seat.x) + POCKET_DEPTH
	var back: float = ceilf((out - 1.0) / FINE_STEP - 0.001) * FINE_STEP + 1.0
	return back - ((0.0 if is_nan(seat.x) else seat.x) + CaveMouth.SEAT_FRONT)


## The lines of `lines` whose "space room dir" (their first three words) no ticket of `known` names; the known ones are printed as KNOWN
## with `what` (nothing printed where `what` is empty).
func unknown(lines: Array[String], known: Dictionary[String, String], what: String) -> Array[String]:
	var left: Array[String] = []
	for line: String in lines:
		var key: String = " ".join(line.split(" ").slice(0, 3))
		if known.has(key):
			if not what.is_empty():
				print("KNOWN %s: %s: %s" % [known[key], what, line])
		else:
			left.append(line)
	return left
