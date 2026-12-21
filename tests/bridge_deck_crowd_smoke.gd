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

## Bridge rooms of different builds: the Brandywine Bridge (stone, west-east), Bridge over the Water at Hobbiton (planks,
## north-south, arched), a Rope Bridge of the tree village (rope, between trees), the Covered Bridge over a Confluence
## (planks under a roof), and On the Castle's Drawbridge.
## And Bridge over a Pool of Darkness (118677, MAPEDIT.146), which turns a corner (an L).
const ROOMS: Array[String] = ["3184", "2434", "11312", "117014", "3986", "118677", "118738", "21229", "37894", "13368", "3474"]
## The group's players and a follower, besides Probe.CROWD's mobs.
const PLAYERS: Array[int] = [61, 62]
const FOLLOWER: int = 63
## How far in from the deck's edge a figure's feet stand at the least: a body's half breadth.
const BODY: float = 0.2
## What lies on the floor.
const ITEMS: Array[String] = ["a long sword", "a loaf of bread", "a coil of rope"]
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


const ARMED: Dictionary[String, String] = {"257": "west", "3474": "north", "11312": "east", "11316": "north", "13368": "north south",
	"20238": "north", "21792": "west", "34325": "west east", "37442": "north", "37894": "north", "37896": "north", "106515": "south",
	"113480": "east", "113484": "east", "118836": "east", "122083": "east"}
const HIDDEN: Dictionary[String, String] = {"11312": "east", "11316": "north"}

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
	check_armed()
	app.occupants.party = func() -> Dictionary: return {"players": PLAYERS, "followers": [FOLLOWER]}
	var measured: int = 0
	for id: String in ROOMS:
		if not app.catalogue.rooms.has(id):
			check(false, "room %s is on the map" % id)
			continue
		measured += await survey(id)
	for id: String in UNDER:
		await check_under(id)
	for id: String in HIDDEN:
		await check_hidden_arm(id, HIDDEN[id])
	check(measured >= ROOMS.size() * 2 * (Probe.CROWD.size() + PLAYERS.size() + 2), "Every figure was measured in every room: %d" % measured)
	print("bridge deck crowd smoke: %d placements in %d rooms %s" % [measured, ROOMS.size(), "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func check_armed() -> void:
	var armed: Dictionary[String, String] = {}
	for id: String in app.catalogue.rooms:
		if not BakedRooms.flag(app.catalogue, id, "bridge"):
			continue
		var facts: ShellFacts = ShellFacts.of(app.catalogue, app.overlay, id, null)
		var open: Array[int] = []
		for side: int in range(4):
			if not TypedRead.arr(facts.known[side], "targets").is_empty():
				open.append(side)
		if open.size() == 2 and absi(open[0] - open[1]) != 2:
			continue
		var pinned: int = Grid.SIDES.find(PropNames.side_of(DeckArms.deck_of(app.catalogue, app.overlay, id)))
		var west_east: int = open.filter(func(side: int) -> bool: return side % 2 == 0).size()
		var span: int = pinned % 2 if pinned >= 0 else 0 if west_east * 2 >= open.size() else 1
		var sides: Array[String] = []
		for side: int in range(4):
			if facts.deck_ways[side].y > 0.0 and side % 2 != span:
				sides.append(Grid.SIDES[side])
		if not sides.is_empty():
			armed[id] = " ".join(sides)
	check_eq(armed.size(), ARMED.size(), "only the rooms with a dry way across their deck have an arm: %s" % [armed])
	for id: String in ARMED:
		check_eq(armed.get(id, ""), ARMED[id], "%s has its arms" % id)
	for id: String in ["5110", "11526", "11530", "11319", "11320", "22031", "37417", "37565", "96669", "96671", "96685", "120132"]:
		check(not armed.has(id), "%s keeps its deck as it was: '%s'" % [id, armed.get(id, "")])

func arm_rows(id: String) -> Array[Vector3]:
	var rows: Array[Vector3] = []
	var holder: Node = app.window.view_of(id).get_node_or_null("Props/bridge")
	if holder == null:
		return rows
	for child: Node in holder.get_children():
		if child is RoomObjectView:
			for row: Vector3 in (child as RoomObjectView).openings:
				if PropSlots.is_arm(row):
					rows.append(row)
	return rows

func check_hidden_arm(id: String, direction: String) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, true)
	app.navigator.request_room(id, true)
	app.window.rebuild_rooms([id] as Array[String])
	await Probe.settle(self, app)
	var side: int = Grid.SIDES.find(direction)
	check(app.window.view_of(id).shell_facts.deck_ways[side] == Vector3.ZERO and arm_rows(id).is_empty(),
		"%s: no arm gives away the hidden door %s" % [id, direction])
	policy.learn(id, direction)
	app.window.rebuild_rooms([id] as Array[String])
	await Probe.settle(self, app)
	var rows: Array[Vector3] = arm_rows(id)
	check(app.window.view_of(id).shell_facts.deck_ways[side].y > 0.0 and rows.size() == 1,
		"%s: the arm to the door %s is there once it is found: %s" % [id, direction, rows])
	policy.configure(app.catalogue, {}, false)
	app.window.rebuild_rooms([id] as Array[String])
	await Probe.settle(self, app)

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

## The deck of room `id`, measured by its triangles. A stand-in keeps its feet at its ends: under the middle of the deck
## nothing hangs lower than ObjectBridges.MIDDLE_DEPTH, and over the middle of the room below (its way down) nothing comes
## down lower than that, nor into its floor. A bridge MODEL owns its underside (the 5.5/1.6 zone is the stand-ins' build
## spec), but not the room below it: over each drawn room below, within FIGURE_HALF of that room's middle, no triangle comes
## lower than CLEARANCE over its floor. No room drawn below: no underside rule for a model. A model that fails is refit in
## data/props/bridges.json (model_scale, model_yaw) or swapped (decided by Fable, 2026-11-22; FIX.600), or the room below is
## set down by a hand statement where the user keeps the model (the Last Bridge, MAPEDIT.1147, HS.697).
func check_under(id: String) -> void:
	if not app.catalogue.rooms.has(id):
		check(false, "room %s is on the map" % id)
		return
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	var name: String = str(app.catalogue.rooms[id].get("name", ""))
	var deck: Node3D = deck_of(id)
	if deck == null:
		check(false, "%s %s has a deck" % [id, name])
		return
	# Its stand-in, or since FIX.491 its own bridge model (BridgeModel, data/props/bridges.json `model`) as the deck's look: either
	# way it is one deck, and the same rules below hold for it.
	var look: String = str(deck.get_meta(ObjectBridges.LOOK_META, ""))
	var modelled: bool = BridgeModel.owns(deck)
	check(look in ObjectBridges.PLACEHOLDERS or modelled, "%s %s is drawn by its stand-in or its own model: '%s'" % [id, name, look])
	var to_deck: Transform3D = deck.global_transform.affine_inverse()
	var below: Array[String] = []
	for target: String in ExitRule.of_room(app.catalogue.rooms, id, "down"):
		if app.window.view_of(target) != null:
			below.append(target)
	var hanging: Array[String] = []
	var in_room: Array[String] = []
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		# Measured by its triangles: one model's box spans its arches and its piers alike (the Last Bridge's, the causeway's).
		for part: AABB in parts_of(piece):
			var local: AABB = (to_deck * piece.global_transform) * part
			var near_middle: float = 0.0 if local.position.x < 0.0 and local.end.x > 0.0 else minf(absf(local.position.x), absf(local.end.x))
			if not modelled and local.position.y < -ObjectBridges.MIDDLE_DEPTH - 0.05 and near_middle < ObjectBridges.MIDDLE_HALF:
				hanging.append("%.2f down, %.2f from the middle" % [local.position.y, near_middle])
			var world: AABB = piece.global_transform * part
			for target: String in below:
				var middle: Vector3 = app.window.center(target)
				if modelled:
					# The zone around the room's middle, a standing figure's clearance over its floor.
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
	# The room's other props stand on the deck, not beside it in the air (PropSlots.on_deck()).
	var props: Node = app.window.view_of(id).get_node_or_null("Props")
	var turn: int = (deck as RoomObjectView).turn if deck is RoomObjectView else 0
	var openings: Array = (deck as RoomObjectView).openings if deck is RoomObjectView else TypedRead.arr_of(deck.get_meta(BridgeModel.OPENINGS, []))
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

## Everyone in room `id` and the pile against the deck: the count of figures measured.
func measure(id: String, mode: String) -> int:
	var deck: Node3D = deck_of(id)
	if deck == null:
		check(false, "%s %s has a deck" % [id, app.catalogue.rooms[id].get("name", "")])
		return 0
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	var half := Vector2(rect.size.x, rect.size.y) * 0.5
	var middle: Vector2 = rect.get_center()
	check(half.y > 0.0 and half.y * 2.0 < 12.0, "%s: the deck is built narrower than 12: %.2f" % [id, half.y * 2.0])
	if id == "118677":
		check(deck is RoomObjectView and (deck as RoomObjectView).turn != 0, "%s turns a corner (an L)" % id)
	var to_deck: Transform3D = deck.global_transform.affine_inverse()
	var name: String = str(app.catalogue.rooms[id].get("name", ""))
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
		var over: float = maxf(absf(local.x) - half.x, absf(local.z) - (half.y - BODY))
		worst = maxf(worst, over)
		check(over <= 0.001, "%s %s (%s): %s stands on the deck (%.2f along, %.2f across of %.2f)" % [
			id, name, mode, entry[0], local.x, local.z, half.y])
		count += 1
	var pile: Node3D = app.objects_view.pile
	if pile.visible:
		var at: Vector3 = to_deck * pile.global_position - Vector3(middle.x, 0.0, middle.y)
		check(absf(at.x) <= half.x and absf(at.z) <= half.y - 0.3, "%s %s (%s): the items lie on the deck (%.2f across of %.2f)" % [
			id, name, mode, at.z, half.y])
	else:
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
