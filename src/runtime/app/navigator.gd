class_name Navigator
extends RefCounted

# Where the explorer's (src/runtime/app/map_explorer.gd) body and eye go, room to room: a room asked for (a step with no
# session, the search, the room menu, the Exits menu) or confirmed by MMapper (confirm_room()), the step a movement
# key takes, the ghost sent ahead with Alt and brought back, and the view moved to the room looked at. How a figure
# walks there is the walker's (src/runtime/app/walker.gd). Moved out of the explorer as it was (docs/current/architecture.md,
# "Split files"). The rooms it moves between -- current, body_room and the rest -- stay the explorer's, which the whole game
# reads.

## The explorer's ports (Contexts, ARCH.17): the map, the body's figures and eyes, the HUD.
var ports: Contexts
## The moves sent to MUME and not yet walked (move_sent(), take_room()): the window builds the rooms along their
## line first (ReachPreload.hint_moves(), TODO P.13).
var moves := MoveQueue.new()
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var session_controller: SessionController
var walker: Walker
var discovery: DiscoveryController
var camera_controller: CameraController

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	session_controller = null
	walker = null
	discovery = null
	camera_controller = null

## How far out the camera goes inside a local space: its rooms' extent times the share, held within
## the range. 1.16's surround is drawn in detail 64 units round the rooms and runs to fog past that.
const INSTANCE_ZOOM_SHARE: float = 1.3
const INSTANCE_ZOOM_RANGE: Vector2 = Vector2(40.0, 250.0)

## How long a ghost's step takes: a look ahead, quicker than a walk.
const GHOST_STEP_SECONDS: float = 0.25

func resolve_reference(reference: String) -> String:
	if ports.map.catalogue() == null: return ""
	if RoomKey.kind_of(reference) == RoomKey.Kind.LOCAL:
		return RoomKey.resolve(ports.map.catalogue(), reference, RoomKey.Purpose.PROFILE)
	return ports.map.catalogue().server_ids.get(RoomKey.server_id_of(reference), "")

## A line was sent to MUME (CommandSink.send()): where it is a move, it joins the moves the body has
## yet to walk, and the window is told the rooms they lead through.
func move_sent(line: String) -> void:
	var now: int = Time.get_ticks_msec()
	if moves.sent(line, now) and ports.map.catalogue() != null:
		ports.map.window().hint_line(moves.line(ports.map.catalogue(), ports.body_view.body_room, now))

## The explorer's own move: a step with no session attached, or a room chosen from the search,
## the room menu or the Exits menu. With a session attached it is not where MUME has the player,
## so the body becomes a spirit there until MMapper next reports a position.
func request_room(id: String, relocate: bool = false) -> bool:
	if ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(id): return false
	if not ports.map.catalogue().mapped(id):
		ports.ui.flash("That room has not been discovered. Travel there in MUME to discover it.")
		return false
	if BakedRooms.deathtrap(ports.map.catalogue(), id):
		ports.ui.flash("DEATHTRAP — entry blocked: " + str(ports.map.catalogue().rooms[id]["name"]))
		return false
	if id != ports.body_view.body_room and not ports.body_view.body_how.is_empty():
		ports.body_view.confirm_body(false)
		session_controller.update_body_look()
	return confirm_room(id, relocate)

## The room a word given to #goto names in this map: MMapper's room id, `mume:<server id>`, `mm:<MMapper id>`, or the
## profile's `local:<map id>`; "" where it names none.
func room_of_reference(word: String) -> String:
	var map: MapCatalogue = ports.map.catalogue()
	if map == null or word.is_empty():
		return ""
	if map.rooms.has(word):
		return word
	var kind: RoomKey.Kind = RoomKey.kind_of(word)
	if kind == RoomKey.Kind.SERVER:
		return RoomKey.resolve(map, word)
	if kind == RoomKey.Kind.LINEAGE or kind == RoomKey.Kind.LOCAL:
		var found: String = RoomKey.resolve(map, word)
		return found if not found.is_empty() else resolve_reference(word)
	return ""

## `#goto ID` (was mgoto, 2026-10-04, to walk a list of rooms by id, FIX.48; FEAT.364): the explorer goes to
## that room as the search and the room menu send it (request_room(), a relocation that cuts). ID is MMapper's
## room id as the export has it (`<room id="117621">`), or a key the overlay stores rooms by: `mume:<server id>`,
## `mm:<MMapper id>`. With a character in the game the body goes as a spirit, as from the
## search, and nothing is sent to MUME: the view only, which the line says.
##
## Runs `#goto ID` and says, in one line for the command line, what it did: "#goto 117621: Wide Brick Alleyway
## (Bree)", or why not ("#goto: no room 999999"). A room not discovered (Discovery mode) is not named, and a
## deathtrap is not entered, as request_room() has it. A ghost out comes back first, so that the view goes too.
func goto_command(args: String) -> String:
	var words: PackedStringArray = args.strip_edges().split(" ", false)
	if words.is_empty():
		return "#goto: give a room's id (#goto 117621, #goto mume:5861814, #goto fp:...)."
	var asked: String = words[0]
	var map: MapCatalogue = ports.map.catalogue()
	if map == null or ports.map.loading():
		return "#goto: no map is loaded yet."
	var id: String = room_of_reference(asked)
	if id.is_empty():
		return "#goto: no room " + asked
	if not map.mapped(id):
		return "#goto %s: that room has not been discovered; travel there in MUME to discover it." % asked
	var label: String = str(map.rooms[id].get("name", "the room"))
	var area: String = map.field(id, "area", "")
	if not area.is_empty():
		label += " (%s)" % area
	if BakedRooms.deathtrap(map, id):
		return "#goto %s: %s is a deathtrap, not entered." % [asked, label]
	var live: bool = not free_travel()
	end_peek()
	if not request_room(id, true):
		return "#goto %s: %s could not be gone to." % [asked, label]
	return "#goto %s: %s%s" % [asked, label, ", the view only: the character stays where MUME has it" if live else ""]

## An entry in the Exits menu. While this client drives a session the way is MUME's to take, as
## a movement key's is; otherwise the explorer goes to that very room, which is how one of
## several rooms in the same direction is chosen.
func follow_exit(direction: String, target: String) -> void:
	if ports.sink().driving() and not free_travel():
		ports.sink().send(direction)
	elif not door_shut(direction):
		request_room(target)

## Where the body is, and the room it stands in. Future live events enter here: destination
## identity is authoritative, including portals. The view goes with the body, except while a
## ghost is out, when only the body moves and the ghost keeps looking where it is.
func confirm_room(id: String, relocate: bool = false, received_ms: int = -1) -> bool:
	# The step's work outside the window's own (FrameBudget's scopes): the walk, the crowd placed, the panel.
	FrameBudget.begin(&"step")
	var done: bool = take_room(id, relocate, received_ms)
	FrameBudget.end()
	return done

func take_room(id: String, relocate: bool = false, received_ms: int = -1) -> bool:
	if ports.map.loading() or ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(id):
		return false
	# A room MUME has just named is discovered before it is drawn, so that the window builds it; a
	# position alone discovers nothing (note_live_visit()).
	if ports.body_view.body_confirmed:
		discovery.note_live_visit(id, ports.body_view.body_room)
	ports.ui.room_context.hide()
	if id == ports.body_view.body_room: return true # A repeated look does not restart animation.
	if not BakedLayout.baked_room(ports.map.catalogue(), id):
		ports.ui.flash("This room is new since the last bake: drawn plain, its exits unknown, until the next bake.")
	var way: String = "" if relocate else walker.step_way(ports.body_view.body_room, id)
	var walk: bool = not way.is_empty()
	# Into or out of a local space: a step, but cut rather than walked in phase 1.
	var crossed: bool = way == "enter" or way == "leave"
	var from: String = ports.body_view.body_room
	ports.body_view.stand(id)
	# The move that brought the body here is answered; what was typed after it leads on from here.
	moves.arrived(ports.map.catalogue(), from, id, Time.get_ticks_msec())
	ports.map.window().hint_line(moves.line(ports.map.catalogue(), id, Time.get_ticks_msec()))
	ports.ui.ground_cover.body_room = id
	# Weather MUME reports about now was walked into, even while a ghost is looking elsewhere.
	ports.ui.lighting.stepped()
	ports.body.set_came_from(walker.arrival_side(from, id) if crossed else walker.came_in_by(from, id, way))
	var duration: float = ports.body.timing.observe(Time.get_ticks_msec() if received_ms < 0 else received_ms)
	if not ports.body_view.peeking:
		view_room(id, relocate)
	ports.body.actor.visible = true
	show_observed()
	# The heap lies at the room's stand point, inside its active area (RoomArea, FEAT.303).
	var view: MapRoomView = ports.map.window().view_of(id)
	ports.ui.objects_view.keep_in = (func(at: Vector3) -> Vector3: return RoomArea.hold_in(view, at)) if view != null else Callable()
	# On the drawn ground by the crowd's own query (GroundField.stand_y(): fact lying_thing.height, FIX.829).
	ports.ui.objects_view.set_anchor(ports.map.window().in_room(id, RoomArea.of(view).stand) if view != null else ports.map.window().center(id), PlayScale.figure(ports.map.window(), id),
		func(at: Vector3) -> float: return walker.ground_field().stand_y(at.x, at.z, at.y, at.y),
		func() -> int: return walker.ground_field().shaped_version())
	# What was on the last room's floor says nothing about this one's; a view sent alone (a spirit) takes nothing of it.
	if body_observed():
		ports.session.room_objects.clear()
	ports.session.mob_db.room = room_key(id)
	if walk and crossed:
		ports.body.set_facing(walker.walk_into(ports.body.actor, from, id, duration))
		# The rooms walked outside are not framed from inside, and the camera is where the body is.
		ports.body.travel_zoom.reset()
		if not ports.body_view.peeking:
			ports.body.rig.follow(ports.body.actor, true)
	elif walk:
		ports.body.set_facing(walker.walk_into(ports.body.actor, from, id, duration))
		# Into or out of a smaller room -- a miniature's -- the rooms change size, and the steps taken at the
		# other size say nothing of how far to frame these: the pace starts over (TravelZoom.room_scale), from
		# where it has the camera, which it brings in at its own rate (calm_pace()).
		if ports.map.catalogue().rooms.has(from) and not is_equal_approx(PlayScale.figure(ports.map.window(), from), PlayScale.figure(ports.map.window(), id)):
			calm_pace()
		else:
			ports.body.travel_zoom.stepped(Time.get_ticks_msec())
		if not ports.body_view.peeking:
			ports.body.rig.resume_follow()
	else:
		ports.body.actor.snap(walker.player_spot(id, ""))
		# At the room's size at once, as the crowd is: a jump walks through no door (fit_to_room()).
		walker.size_at_door(ports.body.actor, id, 0.0)
		ports.body.set_facing(Walker.facing_of(ports.body.actor))
		# A way of the map followed but not walked -- drawn as an arrow -- glides the camera there; anything else
		# is a relocation, and cuts (glides()).
		var gliding: bool = glides(from, id, relocate)
		if gliding:
			calm_pace()
		else:
			ports.body.travel_zoom.reset()
		if not ports.body_view.peeking:
			if gliding:
				ports.body.rig.glide(ports.body.actor, JUMP_GLIDE_SECONDS)
			else:
				ports.body.rig.follow(ports.body.actor, true)
		ports.body.timing.last_received_ms = -1
	# Looking out of the character's eyes, ahead is where the camera looks.
	if ports.body.first_person():
		ports.body.set_facing(camera_controller.fps_forward())
	# In deep water the body swims, from the middle of a step walked into it, where it crosses in.
	walker.body_water(ports.body.actor, id, duration if walk else 0.0)
	# Room.Chars and MMapper.Map.Position arrive independently, so the crowd is re-anchored
	# on every move rather than assuming the two land in a particular order.
	FrameBudget.begin(&"step.people")
	place_people(id)
	FrameBudget.end()
	# The fight hears of every move: a step ends the escape run's sprint, and the relocation after
	# the player's death gives the figure its pose from Char.Vitals again (CombatDirector.body_moved).
	ports.ui.combat.body_moved(walk)
	# Offline the game's part is played: DoorState hears the room's doors as MUME's Room.Info gives them.
	if free_travel() and session_controller != null and session_controller.offline_doors != null:
		session_controller.offline_doors.arrive(id)
	ports.ui.tell("Offline step" if walk else "Relocated to destination; previous motion cancelled.")
	ports.ui.hud.minimap.centre_on(ports.body_view.current, ports.body_view.body_room)
	ports.ui.refresh_present()
	ports.ui.update_status()
	# The profile's map progress: the body has stood here. See note_visit().
	discovery.note_visit(id, from, walk)
	# Out of the character's eyes the rooms seen change with every step.
	if ports.body.first_person() and DiscoveryPolicy.of(ports.map.catalogue()).enabled:
		discovery.queue_discovery_refresh()
	return true

## How long the map camera takes to glide to a room jumped to (glides()), whatever the distance.
const JUMP_GLIDE_SECONDS: float = 0.5

## Whether the map camera glides to the room the body has gone to without walking, rather than cutting
## there: where it went by a way of the map -- one drawn as an arrow (ExitLines.jump()), or a fall, a special
## or random way -- to a room of the frame drawn. A relocation still cuts: `relocate` (the search, the room
## menu), the first placement, a room of another frame, and a move no way of the map explains, such as a
## teleport, a portal or MMapper's `_map goto`, which may land anywhere on the map.
func glides(from: String, to: String, relocate: bool) -> bool:
	if relocate or ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(from) or not ports.map.catalogue().rooms.has(to):
		return false
	if ports.map.catalogue().layout.frame_of(from) != ports.map.catalogue().layout.frame_of(to):
		return false
	for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		if to in ExitRule.of_room(ports.map.catalogue().rooms, from, direction):
			return true
	return false

## Forgets the steps the map camera's pace frames, as TravelZoom.reset() does, but leaves the camera as far
## out as the pace has it and looking where it does, to come back in at the pace's own rate: for a move the
## camera does not cut to. Reset at once, a jump taken on the move snapped the camera from 30 to 20 in one
## frame (headless, adra.xml, 983 to 929).
func calm_pace() -> void:
	var out: float = ports.body.travel_zoom.scale
	var weight: float = ports.body.travel_zoom.weight
	ports.body.travel_zoom.reset()
	ports.body.travel_zoom.scale = out
	ports.body.travel_zoom.weight = weight

## Moves what is being looked at: the rooms built in detail, the light, the room panel and the
## minimap. It is the body's business to follow; this only moves the eye.
func view_room(id: String, relocate: bool) -> void:
	ports.body_view.view(id)
	FrameBudget.begin(&"step.light")
	ports.ui.lighting.enter(ports.map.catalogue(), ports.map.overlay(), id, relocate)
	FrameBudget.end()
	ports.body.set_underfoot_rock(ports.ui.lighting.sky == BakedRooms.UNDERGROUND)
	# The frames on the body's way out are kept while the eyes are elsewhere, as those on the way out of the room
	# looked at are (MapWindow.pin_way_out()).
	ports.map.window().body_pin = ports.body_view.body_room
	ports.map.window().refresh(id)
	# On a perch the horizon and the land centre on its foot, whose cell the miniature stands in.
	var ground: String = id
	FrameBudget.begin(&"step.horizon_view")
	ports.map.horizon_view.follow(ports.map.catalogue(), ports.map.overlay(), ports.map.window(), ground) # horizon: what is seen from here
	FrameBudget.end()
	FrameBudget.begin(&"step.land")
	ports.map.terrain.follow(ports.map.catalogue(), ports.map.window(), ground)
	FrameBudget.end()
	# The whole level's, discovered or not: with Discovery mode on the camera still goes out over the
	# land where nothing has been found, which shows the land alone.
	var low := Vector2(ports.map.window().horizon.full_minimum.x, ports.map.window().horizon.full_minimum.z)
	var high := Vector2(ports.map.window().horizon.full_maximum.x, ports.map.window().horizon.full_maximum.z)
	ports.body.rig.pan_bounds = Rect2(low, high - low).grow(128)
	# Inside a local space the distant map is the space's own, and so are the bounds and how far out
	# the camera goes: the rest of the world is not drawn there to be looked at.
	# In a local space the camera goes out a little past the space's rooms and no further (FIX.15):
	# further out the surround round an instance runs to fog and the view gets silly.
	var extent: float = maxf(high.x - low.x, high.y - low.y)
	if ports.map.window().active_frame == MapLayout.WORLD:
		ports.body.rig.max_zoom = maxf(12000.0, extent * 2.5)
	else:
		ports.body.rig.max_zoom = clampf(extent * INSTANCE_ZOOM_SHARE, INSTANCE_ZOOM_RANGE.x, INSTANCE_ZOOM_RANGE.y)
		# The zoom the player chose is what the pace scales each frame, so it is brought in too, and
		# the camera follows it in over the next frames (pace_zoom() holds it under the limit).
		ports.body.set_zoom_base(minf(ports.body.zoom_base(), ports.body.rig.max_zoom / maxf(camera_controller.view_scale(), 0.001)))
	FrameBudget.begin(&"step.panel")
	ports.ui.hud.minimap.centre_on(ports.body_view.current, ports.body_view.body_room)
	ports.ui.update_room_details()
	FrameBudget.end()

## The overlay's name for a room, which is what the mob database records where it met something.
func room_key(id: String) -> String:
	var server: String = str(ports.map.catalogue().rooms[id]["server_id"])
	return RoomKey.memory(server, id)

## Stands the room's crowd where the room's layout says: ahead of the player, facing them, or in
## the ring around the mobs' spot where a hand has placed that; anyone with a role on the role's
## spot where the room has one; the group on its own. Also tells the crowd where the room's ways
## in and out are, so that arrivals come through the right one.
func place_people(id: String) -> void:
	# A corpse is this room's: where one that died in the last room lay is forgotten (TODO FIX.138).
	ports.session.occupants.forget_corpses(id)
	ports.session.occupants.doors = walker.doors_of(id)
	ports.session.occupants.ground_view = ports.map.window().view_of(id)
	# Each by the water under its own feet (R.3 P1): on a river's painted bank they stand, in its channel they swim.
	ports.session.occupants.water_at = func(at: Vector3) -> String: return walker.water_at(id, at)
	# And on the drawn ground under their own feet, by the same surface query (R.3 P1).
	ports.session.occupants.ground = walker.ground_field()
	# In a play zone (FEAT.268) the crowd gathers round the zone's stand point, wherever the room's own spot is.
	ports.session.occupants.set_anchor(ports.map.window().in_room(id, PlayZone.stand_of(PlayZone.of(ports.map.catalogue(), id))) if PlayZone.has(ports.map.catalogue(), id) else ports.map.window().spot(id, "mobs"))
	ports.session.occupants.set_spots(ports.map.window().role_spots(id), ports.map.window().spot(id, "group"), TypedRead.flag(TypedRead.dict(ports.map.window().places(id), "spot:group"), "by_hand"))
	ports.session.occupants.set_water(walker.room_water(id))
	# Everyone in a small room -- a miniature's, or a play zone's (FEAT.268) -- stands at its scale, and so do their rings and rows.
	ports.session.occupants.set_room_scale(PlayScale.figure(ports.map.window(), id))
	# Spread over the floor the player sees, unless a hand has placed the room's crowd somewhere of its own:
	# the room's own floor, its rectangle as drawn, clear of what stands on it (NotableMobs.taken_in()), as the
	# view the player has sees it -- from the eyes, or from the map camera over the player.
	var crowd: Dictionary = ports.map.window().places(id).get("spot:mobs", {})
	var taken: Array[Vector3] = []
	for feature: Node in ports.ui.features:
		if feature.has_method("taken_in"):
			var taken_here: Array = feature.call("taken_in", id)
			taken.assign(taken_here)
			break
	# The ground's heap and herb patch keep off where the player stands, as the camera looks, and the crowd off them
	# (FIX.347: at the Crown of Arnor Inn the heap's pictures stood over the player's head, the scholar on the heap).
	var player_at: Vector3 = walker.player_spot(id, ports.body.came_from())
	ports.ui.objects_view.keep_off(player_at, walker.crowd_look())
	taken.append_array(ports.ui.objects_view.taken())
	ports.session.occupants.set_viewer(player_at, ports.body.facing(), not TypedRead.flag(crowd, "by_hand"),
		walker.floor_rect(id), taken, walker.crowd_look(), ports.body.first_person() and not ports.body_view.peeking, RoomOccupants.floor_turn_of(ports.map.window().placement(id)))

## The explorer's own step: the body goes there, drawn as a spirit while a session is attached unless MMapper
## confirms it.
func request_direction(direction: String) -> void:
	var target: String = step_target(ports.body_view.current, direction)
	if not target.is_empty() and not door_shut(direction):
		request_room(target)

## Whether offline a shut door stops a step (Developer › Offline doors stop steps). Off by default: every offline movement goes
## through doors (the user, 2026-11-09: "Default - ignore doors for movement", FIX.421); `open` and `close` still turn the leaf.
var doors_block: bool = false

## Whether a door in the way offline is shut (OfflineDoors.blocks(): it says so in MUME's words), when doors_block is on. Online it is
## MUME's to say.
func door_shut(direction: String) -> bool:
	return doors_block and free_travel() and session_controller != null and session_controller.offline_doors != null \
		and session_controller.offline_doors.blocks(ports.body_view.current, direction)

## The room one step away, or "" with the reason shown. Where the map gives the exit several rooms,
## the step takes the one with a way back, else the one beside this room (MapPresentation.ranked_targets());
## only where nothing tells them apart does it say that the Exits menu has the others.
func step_target(from: String, direction: String) -> String:
	if ports.map.catalogue() == null or ports.map.loading() or from.is_empty(): return ""
	# A secret door not found is a wall, and says what a wall says.
	var targets: Array[String] = ports.map.catalogue().known_targets(from, direction)
	if targets.is_empty():
		ports.ui.flash("No mapped exit %s." % direction)
		return ""
	if targets.size() == 1:
		return targets[0]
	var taken: String = KnownExits.target(ports.map.catalogue(), from, direction)
	if DiscoveryPolicy.of(ports.map.catalogue()).enabled:
		# Only the rooms discovered are told apart, or counted: request_room() turns down the others.
		var known: Array[String] = targets.filter(func(target: String) -> bool: return ports.map.catalogue().mapped(target))
		if known.size() == 1 or (not known.is_empty() and not taken in known):
			return known[0]
		if known.size() > 1 and TypedRead.flag_of(BakedRooms.exit_value(ports.map.catalogue(), from, direction, "tied")):
			ports.ui.flash("One of %d rooms %s: the Exits menu has the others." % [known.size(), direction])
		return taken
	if TypedRead.flag_of(BakedRooms.exit_value(ports.map.catalogue(), from, direction, "tied")):
		ports.ui.flash("One of %d rooms %s: the Exits menu has the others." % [targets.size(), direction])
	return taken

## Free travel (FIX.34): no character is in the game -- no session attached, or MMapper attached with MUME
## not connected, gone or at its account menu (a rent, a quit, before a character is played; the explorer's
## `game_away`). The explorer goes room to room on its own, by the movement keys, the Exits menu and a room
## chosen, as before connecting; MUME is not asked. A character entering the game ends it
## (SessionController.return_to_game()). The void is no free travel: the character is in the game, and the next
## command, a step too, goes to MUME and brings it back (FEAT.195).
func free_travel() -> bool:
	var away: String = ports.session.game_away()
	return not ports.session.link_open() or not (away.is_empty() or away == "void") or ports.session.mume_upstream() == "disconnected"

## Whether the people and things MUME tells of are of the room the body stands in (FIX.464; decided by Fable, 2026-11-12):
## only while the body stands where MMapper says the character is, or where no character can be in the game (free travel,
## offline, or MMapper not yet saying MUME is connected). A body sent by the view alone in a live game (#goto, the room
## search, an explorer step: a spirit) observes nothing there; what MUME told is kept, hidden, and shows again once
## MMapper confirms a room. The one gate the room panel (MapExplorer.refresh_present()) and the scene (show_observed()) read.
func body_observed() -> bool:
	return not ports.body_view.body_room.is_empty() \
		and (ports.body_view.body_placed() or free_travel() or ports.session.mume_upstream() != "connected")

## The room's people and the ground's pictures drawn where body_observed() holds, and never in an away state (the void,
## a rent: MapExplorer.show_away()); the room panel's lists with them.
func show_observed() -> void:
	var shown: bool = body_observed() and ports.session.game_away().is_empty()
	ports.session.occupants.visible = shown
	ports.ui.objects_view.visible = shown
	ports.ui.refresh_present()

## A movement key, pressed.
##
## With a session attached and this client driving it, the step is MUME's to take: the word is
## sent, and the body moves when MMapper reports where it went. With no character in the game
## (free_travel()) there is no body to move, so the explorer walks on its own. Alt makes it a
## ghost's step: the body stays where it is and a ghost looks ahead, coming back when Alt is let
## go -- except in free travel, where there is nothing to come back to and Alt only walks.
func move_key(direction: String, ghostly: bool) -> void:
	if free_travel():
		request_direction(direction)
	elif ghostly:
		ghost_step(direction)
	elif ports.sink().driving():
		ports.sink().send(direction)
	else:
		ports.ui.flash("Another client drives this session. Hold Alt to look around as a ghost.")

## One step of a ghost sent ahead from the body. The first step lets it out of the body; the
## view goes with it, and the body, the crowd and whatever MMapper reports stay where they are.
func ghost_step(direction: String) -> void:
	var target: String = step_target(ports.body_view.current, direction)
	if target.is_empty():
		return
	if not ports.map.catalogue().mapped(target):
		ports.ui.flash("A ghost goes only where the character has been.")
		return
	if BakedRooms.deathtrap(ports.map.catalogue(), target):
		ports.ui.flash("DEATHTRAP — even a ghost is kept out of " + str(ports.map.catalogue().rooms[target]["name"]))
		return
	var from: String = ports.body_view.current
	var way: String = walker.step_way(from, target)
	var walk: bool = not way.is_empty()
	if not ports.body_view.peeking:
		ports.body_view.set_peeking(true)
		ports.body.ghost.snap(ports.body.actor.position)
		ports.body.ghost.rotation = ports.body.actor.rotation
		ports.body.ghost.visible = true
		ports.body.rig.follow(ports.body.ghost)
		camera_controller.ride_in(ports.body.ghost)
	view_room(target, not walk)
	walker.walk_into(ports.body.ghost, from, target, GHOST_STEP_SECONDS)
	walker.body_water(ports.body.ghost, target, GHOST_STEP_SECONDS if walk else 0.0)
	if way == "enter" or way == "leave":
		# Into or out of a local space the ghost's view is cut, as the body's is.
		ports.body.travel_zoom.reset()
		ports.body.rig.follow(ports.body.ghost, true)
	elif walk:
		ports.body.travel_zoom.stepped(Time.get_ticks_msec())
	elif glides(from, target, false):
		# A jump by a way drawn as an arrow glides the camera there, as the body's does (confirm_room()): the follow's
		# own ease took it there fast and far off at first, and slowly at the end.
		calm_pace()
		ports.body.rig.glide(ports.body.ghost, JUMP_GLIDE_SECONDS)
	else:
		# Into another frame: cut, as the body's.
		ports.body.travel_zoom.reset()
		ports.body.rig.follow(ports.body.ghost, true)
	ports.ui.tell("Ghost at %s. Let go of Alt to return." % str(ports.map.catalogue().rooms[target]["name"]))
	discovery.refresh_sight()
	ports.ui.refresh_present()

## Brings a ghost back into the body, and the view with it.
func end_peek() -> void:
	if not ports.body_view.peeking:
		return
	ports.body_view.set_peeking(false)
	ports.body.ghost.visible = false
	if ports.map.catalogue() != null and not ports.body_view.body_room.is_empty() and ports.body_view.body_room != ports.body_view.current:
		view_room(ports.body_view.body_room, true)
	ports.body.rig.follow(ports.body.actor)
	camera_controller.ride_in(ports.body.actor)
	ports.ui.tell("Back in the body.")
	discovery.refresh_sight()
	ports.ui.refresh_present()
