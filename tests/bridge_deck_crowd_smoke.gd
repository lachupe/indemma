# tier: map
extends "res://tests/test_support.gd"

# FEAT.124: a narrower deck still stands everyone in its room on it (the user, 2026-10-27: "narrower bridges must still
# place everyone entering the room on them"). On the real map through the explorer: for each bridge room, the body is put
# there, a full room is sent in -- the group's players, a follower and ten mobs (figures_ground_probe's crowd) -- and
# something is dropped on the floor, and once they stand still, from behind and through the eyes, every figure, the
# player and the pile of items stand inside the deck's rectangle as it was built (ObjectBridges.WIDTH_META), a body's
# half breadth in from its edges: none beside it in the air or the water.
#
#   ./run.sh --headless --script tests/bridge_deck_crowd_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")
const Stage = preload("res://tools/battle_line_capture.gd")
const SHORT_BEHIND: float = 1.0
const FIGHTS: Array[String] = ["3184", "11312", "118738"]
const FLOORS: Array[String] = ["8548", "111754", "116752", "14678", "5925", "17903"]

## Bridge rooms of different builds: the Brandywine Bridge (stone, west-east), Bridge over the Water at Hobbiton (planks,
## north-south, arched), a Rope Bridge of the tree village (rope, between trees), the Covered Bridge over a Confluence
## (planks under a roof), and On the Castle's Drawbridge.
## And Bridge over a Pool of Darkness (118677, MAPEDIT.146), which turns a corner (an L).
const ROOMS: Array[String] = ["3184", "2434", "11312", "117014", "3986", "118677", "118738", "21229", "37894"]
## The group's players and a follower, besides Probe.CROWD's mobs.
const PLAYERS: Array[int] = [61, 62]
const FOLLOWER: int = 63
## How far in from the deck's edge a figure's feet stand at the least: a body's half breadth.
const BODY: float = 0.2
## What lies on the floor.
const ITEMS: Array[String] = ["a long sword", "a loaf of bread", "a coil of rope"]
const SIDE_ROCKS: Array[String] = ["116752", "14678", "5925", "17903"]
## Bridges drawn by a stand-in (ObjectBridges.PLACEHOLDERS) or, since FIX.491, their own model over a room of their own below, and the dwarves' causeway: the
## Last Bridge (piers) over Under the Last Bridge, Bridge over a Small Stream (arch) over Under the Bridge, the Crumbled
## Bridge over Under the Bridge, the Mighty Tree Bridge over the Washed-Out River Crossing, A Fallen Tree Bridges the River,
## the Ruined Bridge on the Causeway and The Great Causeway (viaduct). "do mind that there are rooms below, sometimes ... it
## has to have it's 'feet' on the outside parts of the room" (the user, 2026-10-27).
## And Roin's Scar 104262, an L of the viaduct whose stalagmites stood in the air beside its deck.
const UNDER: Array[String] = ["5549", "12156", "12637", "116166", "21229", "12138", "12139", "104262"]
## A standing figure's clearance: over the middle of a room drawn below a bridge model, nothing of the model comes lower
## than this over that room's floor (decided by Fable, 2026-11-22).
const CLEARANCE: float = 2.5
## The middle of a room below a bridge model that CLEARANCE holds over: a figure standing there, its half breadth and the gap
## bodies keep, round the room's middle. An arched model stands its piers in the room below beside its arches (the Last
## Bridge's three arches over Under the Last Bridge 5774, MAPEDIT.1147, the user, 2026-11-22: "it should be possible to place
## it"); the stand-ins' 11 m middle (ObjectBridges.MIDDLE_HALF) would refuse every such model.
const FIGURE_HALF: float = RoomOccupants.BODY_HALF_WIDTH + EntityView.BODY_GAP


const ASKED_NORTH: Array[String] = ["37894", "37896"]
const KEPT_BARE: String = "11530"
const OUTWARD: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(not PropSlots.on_deck(null, {"yaw": 0.0}, {"position": Vector3.ZERO}, 100.0),
		"a prop wider than the deck does not stand on it")
	check(not PropSlots.on_deck(null, {"yaw": 0.0, "turn": 1}, {"position": Vector3.ZERO}, 100.0),
		"nor on a deck that turns a corner")
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	check(WayShape.deck_width() < 12.0, "The deck is narrower than the 12 it was: %.1f" % WayShape.deck_width())
	var hidden: Array[Vector2i] = check_armed()
	app.occupants.party = func() -> Dictionary: return {"players": PLAYERS, "followers": [FOLLOWER]}
	var measured: int = 0
	await check_kept_bare()
	for id: String in SIDE_ROCKS:
		await check_side_rocks(id)
	for id: String in ROOMS:
		if not app.catalogue.room_table.has(id):
			check(false, "room %s is on the map" % id)
			continue
		measured += await survey(id)
	for id: String in FIGHTS:
		for stage: String in ["lines", "hit"]:
			await survey_fight(id, stage)
	for id: String in FLOORS:
		await survey_floor(id)
	for id: String in UNDER:
		await check_under(id)
	if not hidden.is_empty():
		await check_hidden_arm(str(hidden[0].x), hidden[0].y)
	check(measured >= ROOMS.size() * 2 * (Probe.CROWD.size() + PLAYERS.size() + 2), "Every figure was measured in every room: %d" % measured)
	print("bridge deck crowd smoke: %d placements in %d rooms %s" % [measured, ROOMS.size(), "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func check_armed() -> Array[Vector2i]:
	var armed: Dictionary[String, String] = {}
	var hidden: Array[Vector2i] = []
	var width: float = WayShape.deck_width()
	for id: String in app.catalogue.room_table.ids():
		if not BakedRooms.flag(app.catalogue, id, "bridge"):
			continue
		var facts: RoomWalls = ShellFacts.of(app.catalogue, app.overlay, id, null)
		var known: Array[Dictionary] = KnownWays.side_facts(app.catalogue, id, DiscoveryPolicy.of(app.catalogue))
		var slot: Dictionary = slot_of(id, facts)
		var openings: Array = TypedRead.arr(slot, "openings")
		var rects: Array[Rect2] = DeckSpans.deck_rects(int(slot.get("turn", 0)), openings, width)
		var level: bool = not DeckArms.level_deck(app.catalogue, app.overlay, id).is_empty()
		for side: int in range(4):
			var out: Vector3 = Basis(Vector3.UP, -float(slot["yaw"])) * OUTWARD[side]
			var dry: bool = TypedRead.arr(known[side], "targets").any(
				func(other: Variant) -> bool: return DeckArms.dry(app.catalogue, id, str(other)))
			var has_arm: bool = openings.any(func(row: Vector3) -> bool: return DeckSpans.is_arm(row) and row.z * out.z > 0.5)
			check(not has_arm or (dry and level), "%s: an arm %s leads only to a known dry way off a level deck" % [id, Grid.SIDES[side]])
			if dry and level:
				var far: float = rects.map(func(rect: Rect2) -> float: return reach_toward(rect, out)).max()
				check(far > width / 2.0 + 0.05, "%s: the deck goes out to its dry way %s: %.2f" % [id, Grid.SIDES[side], far])
			if has_arm:
				armed[id] = (armed.get(id, "") + " " + Grid.SIDES[side]).strip_edges()
				if not BakedRooms.side_secrets(app.catalogue, id, side).is_empty():
					hidden.append(Vector2i(int(id), side))
	for id: String in ASKED_NORTH:
		check(armed.get(id, "").contains("north"), "%s has its north way out: '%s'" % [id, armed.get(id, "")])
	check(not armed.has(KEPT_BARE), "%s keeps its deck with nothing on its sides" % KEPT_BARE)
	check(not hidden.is_empty(), "The map has an arm to a hidden door to try")
	print("bridge deck crowd smoke: arms %s" % [armed])
	return hidden

func slot_of(id: String, facts: RoomWalls) -> Dictionary:
	var room := MapRoomView.new()
	room.id = id
	room.shell_facts = facts
	for closed: Dictionary in facts.sides:
		room.open_sides.append(bool(closed[ShellFacts.OPENED if bool(closed[ShellFacts.SEGMENTED]) else ShellFacts.OPENING]))
	var slot: Dictionary = PropSlots.span_slot(room, Grid.SIDES.find(PropNames.side_of(DeckArms.deck_of(app.catalogue, app.overlay, id))))
	room.free()
	return slot

func reach_toward(rect: Rect2, out: Vector3) -> float:
	if absf(out.x) > 0.5:
		return rect.end.x if out.x > 0.0 else -rect.position.x
	return rect.end.y if out.z > 0.0 else -rect.position.y

func openings_of(deck: Node3D) -> Array:
	return (deck as RoomObjectView).openings if deck is RoomObjectView else TypedRead.arr_of(deck.get_meta(BridgeModel.OPENINGS, []))

func check_side_rocks(id: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	var crowd: Array = []
	for k: int in range(Probe.CROWD.size()):
		crowd.append({"id": 41 + k, "name": Probe.CROWD[k], "type": "npc", "position": "standing"})
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
	await Probe.still(self, app)
	var view: MapRoomView = app.window.view_of(id)
	var rocks: Array[Vector3] = []
	var map_reads: int = built_catalogue_reads_of(func() -> void: rocks.assign(FigureFloor.side_obstacles(view)))
	check(map_reads == 0 and not rocks.is_empty(), "%s: the built room asks no map and still knows its side rocks: %d, map reads %d" % [id, rocks.size(), map_reads])
	check(rocks.all(func(rock: Vector3) -> bool: return rock in app.occupants.obstacles), "%s: the crowd is told of every side rock" % id)
	var inside: Array[String] = []
	for who: int in app.occupants.views:
		var at: Vector3 = app.occupants.views[who].global_position
		for rock: Vector3 in rocks:
			if Vector2(at.x - rock.x, at.z - rock.y).length() < rock.z:
				inside.append("%d in the rock at %.1f, %.1f" % [who, rock.x, rock.y])
	check(inside.is_empty(), "%s: nobody stands in a side rock: %s" % [id, inside])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])

func check_kept_bare() -> void:
	check(app.navigator.request_room(KEPT_BARE, true), "%s: the body is put there" % KEPT_BARE)
	await Probe.settle(self, app)
	var view: MapRoomView = app.window.view_of(KEPT_BARE)
	var deck: Node3D = deck_of(KEPT_BARE)
	check(view != null and deck != null, "%s: the room and its deck are drawn" % KEPT_BARE)
	if view == null or deck == null:
		return
	check(openings_of(deck).is_empty(), "%s: its deck opens to no side: %s" % [KEPT_BARE, openings_of(deck)])
	var pieces: Array[Node] = deck.find_children("*", "MeshInstance3D", true, false)
	var wide: float = 0.0
	for piece: MeshInstance3D in pieces:
		var box: AABB = NatureMeshes.relative_transform(piece, deck) * piece.get_aabb()
		wide = maxf(wide, maxf(box.end.z, -box.position.z))
	check(not pieces.is_empty() and wide < WayShape.deck_width() / 2.0 + 1.0, "%s: no platform beside its deck: %.2f across" % [KEPT_BARE, wide])
	check(view.find_children("fence*", "", true, false).is_empty(), "%s: no fence stands there" % KEPT_BARE)
	var arrows: Array[Dictionary] = []
	for feature: Node in app.features:
		if feature is FarWays:
			arrows = (feature as FarWays).ways
	for side: int in [0, 2]:
		var facts: Dictionary = view.shell_facts.sides[side]
		var closed: Dictionary = facts[ShellFacts.SUMMARY] if bool(facts[ShellFacts.SEGMENTED]) else facts
		check(str(closed.get(ShellFacts.KIND, "")) == "none", "%s: no wall or fence %s: %s" % [KEPT_BARE, Grid.SIDES[side], closed.get(ShellFacts.KIND)])
		var shown: bool = false
		for way: Dictionary in arrows:
			shown = shown or (way["room"] == KEPT_BARE and way["direction"] == Grid.SIDES[side] and (way["node"] as Node3D).has_node("Words"))
		check(shown, "%s keeps its arrow %s" % [KEPT_BARE, Grid.SIDES[side]])

func check_hidden_arm(id: String, side: int) -> void:
	var direction: String = Grid.SIDES[side]
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	var visit: Dictionary = {"mume:" + app.catalogue.room_table.server_of(id): {"src": "live", "last": 1}}
	policy.configure(app.catalogue, {"rooms": visit}, true)
	check(app.catalogue.mapped(id) and policy.way_unknown(app.catalogue, id, direction), "%s is known and its door %s is not" % [id, direction])
	check(app.navigator.request_room(id, true), "%s: the body is put there" % id)
	await Probe.settle(self, app)
	await check_arm_count(id, side, 0, "no arm gives away the hidden door")
	policy.learn(id, direction)
	check(not policy.way_unknown(app.catalogue, id, direction), "%s: the door %s is found" % [id, direction])
	await check_arm_count(id, side, 1, "the arm to the found door is there")
	policy.configure(app.catalogue, {}, false)

func check_arm_count(id: String, side: int, count: int, message: String) -> void:
	var ids: Array[String] = [id]
	app.window.rebuild_rooms(ids)
	await Probe.settle(self, app)
	var view: MapRoomView = app.window.view_of(id)
	var deck: Node3D = deck_of(id)
	check(view != null and deck != null, "%s: the room and its deck are drawn" % id)
	if view == null or deck == null:
		return
	var holder: Node3D = deck.get_parent() as Node3D if deck is RoomObjectView else deck
	var out: Vector3 = Basis(Vector3.UP, -holder.rotation.y) * view.normals[side]
	var rows: Array = openings_of(deck).filter(func(row: Vector3) -> bool: return DeckSpans.is_arm(row) and row.z * out.z > 0.5)
	check((view.shell_facts.deck_ways[side].y > 0.0) == (count > 0) and rows.size() == count, "%s %s: %s: %s" % [id, Grid.SIDES[side], message, rows])

## The body put in room `id`, the room filled and laid out, measured from behind and through the eyes: the count of
## figures measured.
func survey(id: String) -> int:
	if app.first_person:
		app.camera_controller.set_first_person(false)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	var crowd: Array = []
	for k: int in range(Probe.CROWD.size()):
		crowd.append({"id": 41 + k, "name": Probe.CROWD[k], "type": "npc", "position": "standing"})
	for player: int in PLAYERS:
		crowd.append({"id": player, "name": "*Player%d*" % player, "type": "ally", "position": "standing"})
	crowd.append({"id": FOLLOWER, "name": "a trained horse", "type": "npc", "position": "standing"})
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
	RoomOccupantsParty.party_changed(app.occupants)
	app.objects_view.show_items(PackedStringArray(ITEMS))
	var count: int = 0
	for mode: String in ["behind", "eyes"]:
		app.camera_controller.set_first_person(mode == "eyes")
		await Probe.still(self, app)
		count += measure(id, mode)
	app.camera_controller.set_first_person(false)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	return count

func survey_fight(id: String, stage: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.objects_view.show_items(PackedStringArray())
	app.link.feed([[Protocol.ROOM_CHARS_SET, Stage.crowd_of(stage)]])
	await Probe.still(self, app)
	var occupants: RoomOccupants = app.occupants
	measure(id, "a fight, %s" % stage, false)
	var where: String = "%s, 13 against 13, %s" % [id, stage]
	var rows: Dictionary[Vector2i, Vector2] = {}
	var people: Dictionary[int, Vector3] = {RoomChars.PLAYER: occupants.viewer}
	for who: int in occupants.views:
		people[who] = occupants.stand_point(who, occupants.mob_of(who))
	for who: int in people:
		var ahead: float = (people[who] - occupants.viewer).dot(occupants.field.axis)
		if who == RoomChars.PLAYER and occupants.line.is_hit(who) and occupants.field.front > 0.001:
			continue
		var row := Vector2i(occupants.line.camp_of(who), int(occupants.line.stands_first(who)))
		var span: Vector2 = rows.get(row, Vector2(INF, -INF))
		rows[row] = Vector2(minf(span.x, ahead), maxf(span.y, ahead))
	var free := Vector2(INF, -INF)
	for place: Vector3 in occupants.legal_places():
		var along: float = (place - occupants.viewer).dot(occupants.field.axis)
		free = Vector2(minf(free.x, along), maxf(free.y, along))
	print("bridge deck crowd smoke: %s: scale %.2f, size %.2f, spacing %.2f, free floor %s, rows %s" % [where, occupants.room_scale, occupants.crowd_scale, occupants.crowd_pitch, free, rows])
	check(occupants.obstacles == occupants.things, "%s: nothing lies there, nothing is kept free for it" % where)
	check(free.y - free.x > maxf(occupants.room_rect.size.x, occupants.room_rect.size.y) * 0.75, "%s: the fight has the deck's length, not the outdoor circle's: %s" % [where, free])
	var our_back: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.OURS, 0)]
	var our_front: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.OURS, 1)]
	var their_front: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.THEIRS, 1)]
	var their_back: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.THEIRS, 0)]
	check(our_back.y < our_front.x and our_front.y < their_front.x and their_front.y < their_back.x,
		"%s: each side keeps its half, whoever is hit in front: %s" % [where, rows])
	check(their_front.x > 0.0, "%s: nobody of the other side stands behind the player: %s" % [where, rows])
	check(not occupants.line.is_hit(RoomChars.PLAYER) or occupants.field.front < 0.001 or free.x > -SHORT_BEHIND,
		"%s: a player who is hit stands in front wherever his side has room behind him: %.2f, floor %s" % [where, occupants.field.front, free])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])

func survey_floor(id: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, Stage.crowd_of("third")]])
	await Probe.still(self, app)
	var occupants: RoomOccupants = app.occupants
	var view: MapRoomView = occupants.ground_view
	var area: ActiveArea = PeopleFloor.measured(view)
	check(view.id == id and area != null, "%s: the built room stands its people on the floor the bake measured" % id)
	if area != null:
		var points: Array[Vector3] = [occupants.viewer]
		for who: int in occupants.views:
			points.append(occupants.stand_point(who, occupants.mob_of(who)))
		var off: Array[Vector3] = points.filter(func(at: Vector3) -> bool: return not PeopleFloor.takes(view, view.to_local(at)))
		print("bridge deck crowd smoke: %s: measured floor, size %.2f, spacing %.2f, %d without a place" % [id, occupants.crowd_scale, occupants.crowd_pitch, occupants.overflow_count()])
		check(off.is_empty(), "%s: nobody stands off the measured floor: %s" % [id, off])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])

func check_under(id: String) -> void:
	if not app.catalogue.room_table.has(id):
		check(false, "room %s is on the map" % id)
		return
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	var name: String = app.catalogue.room_table.name_of(id)
	var deck: Node3D = deck_of(id)
	if deck == null:
		check(false, "%s %s has a deck" % [id, name])
		return
	var look: String = str(deck.get_meta(ObjectBridges.LOOK_META, ""))
	var modelled: bool = BridgeModel.owns(deck)
	check(look in ObjectBridges.PLACEHOLDERS or modelled, "%s %s is drawn by its stand-in or its own model: '%s'" % [id, name, look])
	var to_deck: Transform3D = deck.global_transform.affine_inverse()
	var below: Array[String] = []
	for target: String in app.catalogue.room_table.leads(id, "down"):
		if app.window.view_of(target) != null:
			below.append(target)
	var hanging: Array[String] = []
	var in_room: Array[String] = []
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		for part: AABB in parts_of(piece):
			var local: AABB = (to_deck * piece.global_transform) * part
			var near_middle: float = 0.0 if local.position.x < 0.0 and local.end.x > 0.0 else minf(absf(local.position.x), absf(local.end.x))
			if not modelled and local.position.y < -ObjectBridges.MIDDLE_DEPTH - 0.05 and near_middle < ObjectBridges.MIDDLE_HALF:
				hanging.append("%.2f down, %.2f from the middle" % [local.position.y, near_middle])
			var world: AABB = piece.global_transform * part
			for target: String in below:
				var middle: Vector3 = app.window.center(target)
				if modelled:
					var near_x: float = maxf(0.0, maxf(world.position.x - middle.x, middle.x - world.end.x))
					var near_z: float = maxf(0.0, maxf(world.position.z - middle.z, middle.z - world.end.z))
					if near_x < FIGURE_HALF and near_z < FIGURE_HALF \
							and world.position.y < middle.y + CLEARANCE and world.end.y > middle.y:
						in_room.append("%s: %.2f over its floor, %.2f/%.2f from its middle" % [
							target, world.position.y - middle.y, near_x, near_z])
				elif world.position.x < middle.x and world.end.x > middle.x and world.position.z < middle.z and world.end.z > middle.z \
						and world.position.y < maxf(middle.y + 0.1, deck.global_position.y - ObjectBridges.MIDDLE_DEPTH - 0.05) and world.end.y > middle.y:
					in_room.append("%s over %s at %.2f" % [target, str(middle), world.position.y])
	hanging = unique(hanging)
	in_room = unique(in_room)
	check(hanging.is_empty(), "%s %s: nothing hangs under the middle of its deck: %s" % [id, name, hanging])
	var props: Node = app.window.view_of(id).get_node_or_null("Props")
	var turn: int = (deck as RoomObjectView).turn if deck is RoomObjectView else 0
	var openings: Array = openings_of(deck)
	var off_deck: Array[String] = []
	if props != null:
		for holder: Node in props.get_children():
			if holder.name in ["bridge", "drawbridge"] or not holder is Node3D:
				continue
			var at: Vector3 = to_deck * (holder as Node3D).global_position
			if not PropSlots.on_deck(app.window.view_of(id), {"yaw": 0.0, "turn": turn, "openings": openings}, {"position": at}, 0.0):
				off_deck.append("%s at %.1f, %.1f" % [holder.name, at.x, at.z])
	check(off_deck.is_empty(), "%s %s: its other props stand on the deck: %s" % [id, name, off_deck])
	check(in_room.is_empty(), "%s %s: the middle of the room below is clear: %s" % [id, name, in_room])
	print("bridge deck crowd smoke: %s %s (%s): middle clear, %d room(s) below clear" % [id, name, look, below.size()])

func measure(id: String, mode: String, items: bool = true) -> int:
	var deck: Node3D = deck_of(id)
	if deck == null:
		check(false, "%s %s has a deck" % [id, app.catalogue.room_table.name_of(id)])
		return 0
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	var half := Vector2(rect.size.x, rect.size.y) * 0.5
	var middle: Vector2 = rect.get_center()
	check(half.y > 0.0 and half.y * 2.0 < 12.0, "%s: the deck is built narrower than 12: %.2f" % [id, half.y * 2.0])
	if id == "118677":
		check(deck is RoomObjectView and (deck as RoomObjectView).turn != 0, "%s turns a corner (an L)" % id)
	var to_deck: Transform3D = deck.global_transform.affine_inverse()
	var name: String = app.catalogue.room_table.name_of(id)
	var count: int = 0
	var worst: float = -INF
	var figures: Array = [["the player", app.actor]]
	for who: int in app.occupants.views:
		figures.append([str(app.occupants.mob_of(who).get("name", who)), app.occupants.views[who]])
	for entry: Array in figures:
		var figure: Node3D = entry[1]
		if figure == null or not figure.is_inside_tree() or not figure.is_visible_in_tree():
			check(false, "%s %s (%s): %s is drawn" % [id, name, mode, entry[0]])
			continue
		var local: Vector3 = to_deck * figure.global_position - Vector3(middle.x, 0.0, middle.y)
		var over: float = maxf(absf(local.x) - half.x, absf(local.z) - (half.y - BODY * app.occupants.crowd_scale))
		worst = maxf(worst, over)
		check(over <= 0.001, "%s %s (%s): %s stands on the deck (%.2f along, %.2f across of %.2f)" % [
			id, name, mode, entry[0], local.x, local.z, half.y])
		count += 1
	var pile: Node3D = app.objects_view.pile
	if pile.visible:
		var at: Vector3 = to_deck * pile.global_position - Vector3(middle.x, 0.0, middle.y)
		check(absf(at.x) <= half.x and absf(at.z) <= half.y - 0.3, "%s %s (%s): the items lie on the deck (%.2f across of %.2f)" % [
			id, name, mode, at.z, half.y])
	elif items:
		check(false, "%s %s (%s): the items are drawn" % [id, name, mode])
	print("bridge deck crowd smoke: %s %s (%s): %d on a deck %.1f wide, the nearest to its edge %.2f in" % [
		id, name, mode, count, half.y * 2.0, -worst])
	return count

## The view room `id`'s deck was built in (Props/bridge or Props/drawbridge), or the holder of a model drawn in its place
## (RopeBridgeModel.make(), DECK_WIDTH wide, as Walker.floor_rect() takes it); null where it has none.
func deck_of(id: String) -> Node3D:
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		return null
	for kind: String in ["bridge", "drawbridge"]:
		var holder: Node = view.get_node_or_null("Props/" + kind)
		if holder == null:
			continue
		for child: Node in holder.get_children():
			if child is RoomObjectView:
				return child as Node3D
		return holder as Node3D
	return null

## The boxes of `piece`'s triangles in its own frame (GpuReadback.arrays()), its mesh's box where it keeps no arrays.
func parts_of(piece: MeshInstance3D) -> Array[AABB]:
	var parts: Array[AABB] = []
	var mesh: Mesh = piece.mesh
	if mesh == null:
		return parts
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			return [piece.get_aabb()]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		var count: int = indices.size() if not indices.is_empty() else vertices.size()
		for i: int in range(0, count - 2, 3):
			var a: Vector3 = vertices[indices[i] if not indices.is_empty() else i]
			var box := AABB(a, Vector3.ZERO)
			box = box.expand(vertices[indices[i + 1] if not indices.is_empty() else i + 1])
			box = box.expand(vertices[indices[i + 2] if not indices.is_empty() else i + 2])
			parts.append(box)
	return parts

## `lines` without repeats, at most ten (a model's triangles report one place many times).
func unique(lines: Array[String]) -> Array[String]:
	var kept: Array[String] = []
	for line: String in lines:
		if not line in kept:
			kept.append(line)
	return kept.slice(0, 10)
