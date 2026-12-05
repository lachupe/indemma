class_name DiscoveryController
extends RefCounted

# The explorer's (src/runtime/app/map_explorer.gd) Discovery mode and the evidence it is fed: the rooms the profile's
# character has stood in by MUME's word (a GMCP Room.Info paired with MMapper's position), the secret doors found
# open or walked through, the mode switched in the Map menu, and the views brought up to what has been discovered,
# once a frame. Moved out of the explorer as it was (docs/current/architecture.md, "Split files"), with the state only it keeps:
# the last Room.Info and the refresh queued. The profile and its knowledge stay the explorer's.

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")

## The explorer's ports (Contexts, ARCH.17): the map, the profile and its knowledge, the HUD and the body's eyes.
var ports: Contexts
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var walker: Walker
var zones: ZoneController
var editor: OverlayEditor
var navigator: Navigator
var document: OverlayDocument
var mob_panel: MobPanel
var main_menu: MainMenu
var camera_controller: CameraController

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	walker = null
	zones = null
	editor = null
	navigator = null
	document = null
	mob_panel = null
	main_menu = null
	camera_controller = null

## The last Room.Info, whose exits say which doors of the room MUME shows open: the evidence a secret
## door has been found (learn_discovery_exits()).
var _discovery_info: Dictionary = {}
## The MUME id that Room.Info named, "" for none (a room in the dark).
var _discovery_room: String = ""
## Discovery mode's refresh, made once a frame for everything found in it (queue_discovery_refresh()):
## the rooms entered for the first time, the rooms a secret door was found in, and whether everything
## must be drawn again.
var _discovery_refresh_queued: bool = false
var _discovery_full_refresh: bool = false
var _discovery_visited: Array[String] = []
var _discovery_learned: Array[String] = []

## The server id of the last GMCP Room.Info: MUME's own word on where the character stands, which
## nothing in MMapper makes up. "" once the game has gone.
var _room_info_id: String = ""
## A Room.Info naming another room than the one before, which the position MMapper reports next
## is to be paired with to count as a live visit; "" once paired, or once a position came without.
var _room_info_pending: String = ""
## Whether that Room.Info was an arrival, or only the first one heard since the game was attached,
## which may be MMapper's replay of where the character already stood.
var _room_info_arrival: bool = false

## The profile's map progress: the body has come into room `id` from room `from`, by a step when
## `walk`. A visit is "live" only where MUME itself said so: MMapper, attached to the game, reports
## the body in a room a GMCP Room.Info named, which MMapper relays but never makes up. A position
## on its own is what _map goto and MMapper's offline moves produce as well, and counts for
## nothing. The explorer's own step by a known way into the next room, with no session confirming
## the body, is "offline". Nothing else is kept: not a relocation -- search, Go to this room, the
## Exits menu's choice of room, the editor's jump -- nor the map opening in its first room.
## docs/current/hud-and-input.md, "Discovery mode" is where these rules come from.
func note_visit(id: String, from: String, walk: bool = false) -> void:
	if ports.session.knowledge() == null or ports.session.profile().is_empty() or ports.map.catalogue() == null:
		return
	if ports.body_view.body_confirmed:
		note_live_visit(id, from)
	elif walk:
		ports.session.knowledge().record_visit(ports.map.catalogue(), id, "offline")

## A room MMapper has the body in: a live visit when the Room.Info before it named that room, which
## is used up either way, since a Room.Info tells of the one arrival it came with. A room the map
## knows no MUME id for is taken on the step into it by a way the map knows, and keeps the id.
func note_live_visit(id: String, from: String) -> void:
	var said: String = _room_info_pending
	_room_info_pending = ""
	if said.is_empty() or not ports.session.link.is_open() or ports.session.mume_upstream() != "connected":
		return
	# Only the profile's own character discovers anything: another one's Room.Info, or one heard before
	# MUME said who is playing, is no evidence for this profile.
	if not discovery_character_matches():
		return
	var server: String = str(ports.map.catalogue().rooms[id].get("server_id", ""))
	var stepped: bool = server.is_empty() and not from.is_empty() and from != id and not walker.step_way(from, id).is_empty()
	if server != said and not stepped:
		return
	ports.session.knowledge().record_visit(ports.map.catalogue(), id, "live", -1, _room_info_arrival, said if stepped else "")
	# Discovered before the room is drawn (confirm_room() calls this first), so the window builds it.
	if ports.map.catalogue().discovery.visit(id):
		queue_discovery_refresh([id])
	# Its Zone found: said by the Zone found notice the first time, in Discovery mode (FEAT.6, decision 9).
	zones.room_entered(ports.map.catalogue(), ports.session.knowledge(), id, discovery_enabled())
	# A step through a secret door finds it: a crossing only one way of the room left leads by, which a
	# room merely beside it, or reached another way, does not make.
	if ports.map.catalogue().rooms.has(from) and from != id:
		var ways: Array[String] = []
		for direction: String in ports.map.catalogue().rooms[from]["exits"]:
			if id in ExitRule.of_room(ports.map.catalogue().rooms, from, direction): ways.append(direction)
		if ways.size() == 1:
			learn_discovery_secret(from, ways[0], "traversed", id)
			note_exit_used(from, ways[0])
	learn_discovery_exits(_discovery_info.get("exits", {}), id)

## A way walked live, MUME confirming the step (FEAT.11): kept in the profile's knowledge, and in Discovery mode the
## road signs of that way stand from now on (DiscoveryPolicy.signs_shown()): the room left is built again where a sign
## may come of it.
func note_exit_used(id: String, direction: String) -> void:
	ports.session.knowledge().record_exit_used(ports.map.catalogue(), id, direction)
	if ports.map.catalogue().discovery.use(id, direction) and RoomExits.has_signs(ports.map.catalogue(), id, direction) \
			and ports.map.window().view_of(id) != null:
		ports.map.window().rebuild_rooms([id])

## MUME's own word on where the character stands: GMCP Room.Info, as MMapper relays it. One naming
## another room than the last is an arrival, waiting for the position MMapper publishes after it.
func note_room_info(payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	var raw: Variant = fields.get("id")
	var said: String = str(TypedRead.int_val(raw)) if raw is float or raw is int else str(raw) if raw is String else ""
	_discovery_info = fields.duplicate(true)
	_discovery_room = said
	if said.is_empty():
		# A room entered in the dark or in fog comes without an id, and nothing is counted from it
		# yet; the room after it is an arrival all the same.
		_room_info_id = "dark"
		_room_info_pending = ""
		return
	if said == _room_info_id:
		# The same room again -- a look, or a door opened or shut in it: what it shows open is evidence.
		learn_discovery_exits(fields.get("exits", {}))
		# A room the body stands in and the profile has not recorded -- its first Room.Info went unpaired --
		# is paired now, below, as a first word of where the character stands.
		if ports.map.catalogue() == null or ports.map.catalogue().discovery.visited.has(ports.body_view.body_room): return
	_room_info_arrival = not _room_info_id.is_empty() and said != _room_info_id
	_room_info_id = said
	_room_info_pending = said
	# Should the position ever come first, the body already stands in the room this names, and the
	# pair is made now.
	if ports.body_view.body_confirmed and ports.map.catalogue() != null and ports.map.catalogue().rooms.has(ports.body_view.body_room) \
			and str(ports.map.catalogue().rooms[ports.body_view.body_room].get("server_id", "")) == said:
		note_visit(ports.body_view.body_room, ports.body_view.body_room)

## The game has gone, or MMapper has: no Room.Info heard so far is evidence any more.
func forget_room_info() -> void:
	_discovery_info.clear()
	_discovery_room = ""
	_room_info_id = ""
	_room_info_pending = ""
	_room_info_arrival = false

## Whether Discovery mode is on: the profile's own choice (its "mode", "explorer" for on), made when it
## is created and changed at any time by Map > Discovery mode (docs/current/hud-and-input.md, "Discovery mode").
func discovery_enabled() -> bool:
	return str(ports.session.profile().get("mode", "cartographer")) == "explorer"

## Discovery mode's options (FEAT.9; DiscoveryOptions): the profile's own, every one there; the defaults with no
## profile played. Shown and changed in the Settings window's Discovery tab and the create-profile dialog.
func options() -> Dictionary:
	return DiscoveryOptions.of(ports.session.profile())

## Sets option `key` (DiscoveryOptions' names) to `value`, keeps it in the profile, and brings the views up to it.
func set_option(key: String, value: Variant) -> void:
	if ports.session.profile().is_empty():
		ports.ui.flash("Choose a profile (a click on the avatar): Discovery's options are a character's.")
		return
	var values: Dictionary = options()
	values[key] = value
	if ports.session.profiles() != null:
		ports.session.profiles().set_discovery(ports.session.profile(), values)
	else:
		DiscoveryOptions.store_in(ports.session.profile(), values)
	apply_options()
	if ports.map.catalogue() != null:
		ports.ui.update_room_details()
		# The death posts and road signs stand by these two (FEAT.11): the rooms built are built again to them.
		if (key in [DiscoveryOptions.DEATHTRAPS, DiscoveryOptions.SIGNS_EARLY] and ports.map.catalogue().discovery.enabled
				or key == DiscoveryOptions.PORTAL_SIGNS) and ports.map.window().catalogue != null and not ports.map.window().views.is_empty():
			ports.map.window().reload_visuals(true)

## Flips a yes-or-no option.
func toggle_option(key: String) -> void:
	set_option(key, not TypedRead.flag(options(), key))

# -- What the features ask (FEAT.11's signs and death posts read these) ----------------------------------------
# Each answers for what is shown now: with Discovery mode off the whole map is shown, so every one says yes.

## Whether the deadly exits of rooms entered are marked before the deathtrap is known (FEAT.11's death posts).
func show_deathtraps() -> bool:
	return not discovery_enabled() or TypedRead.flag(options(), DiscoveryOptions.DEATHTRAPS)

## Whether an exit's warning sign (climb, fall, no riding...: FEAT.11) stands before that exit was used.
func exit_signs_early() -> bool:
	return not discovery_enabled() or TypedRead.flag(options(), DiscoveryOptions.SIGNS_EARLY)

## Whether the room panel and the exits list name hidden exits and doors before they are found.
func secrets_early() -> bool:
	return not discovery_enabled() or TypedRead.flag(options(), DiscoveryOptions.SECRETS_EARLY)

## What the minimap shows: DiscoveryOptions.MINIMAP_OFF, _DISCOVERED or _EVERYTHING; everything with the mode off.
func minimap_mode() -> String:
	return str(options()[DiscoveryOptions.MINIMAP]) if discovery_enabled() else DiscoveryOptions.MINIMAP_EVERYTHING

## What a door's word in a command is (FEAT.369, DiscoveryOptions.DOOR_NAMES): DOOR_NAMES_FOUND or _NEVER; with the
## mode off MapDoorWord gives the map's name whatever this says.
func door_names() -> String:
	return str(options()[DiscoveryOptions.DOOR_NAMES])

## Whether, in Discovery mode, the room panel and the exits list name a hidden door only once this character has
## found it (DiscoveryPolicy.exit_said()): the profile's "Secrets in room info early" off. With no profile played
## there is nobody whose finds to go by, and the map's word stands.
func found_doors_only() -> bool:
	return not ports.session.profile().is_empty() and not TypedRead.flag(options(), DiscoveryOptions.SECRETS_EARLY)

## The options carried to what follows them: the policy's hidden doors, and the minimap's rooms and whether it stands.
func apply_options() -> void:
	if ports.map.catalogue() != null:
		ports.map.catalogue().discovery.found_doors_only = found_doors_only()
		apply_sign_options(ports.map.catalogue().discovery)
	var minimap: Minimap = ports.ui.hud.minimap
	var mode: String = minimap_mode()
	var everything: bool = mode == DiscoveryOptions.MINIMAP_EVERYTHING
	var shown: bool = mode != DiscoveryOptions.MINIMAP_OFF
	if minimap.show_all != everything:
		minimap.show_all = everything
		minimap.invalidate()
	ports.ui.hud.gate.apply_minimap_option(shown)

## The options the map's warnings follow (FEAT.11), as the policy reads them while the mode is on: death posts before
## the deathtrap is known, and road signs before their exit was used. The policy answers for the mode itself.
func apply_sign_options(policy: DiscoveryPolicy) -> void:
	var values: Dictionary = options()
	policy.deathtraps_anyway = TypedRead.flag(values, DiscoveryOptions.DEATHTRAPS)
	policy.signs_early = TypedRead.flag(values, DiscoveryOptions.SIGNS_EARLY)
	policy.portal_signs = TypedRead.flag(values, DiscoveryOptions.PORTAL_SIGNS)
	policy.troll = is_troll()

## Whether the character playing is a troll, by the race MUME's character sheet gives (CharVitals.status "race"):
## the sun's warning signs are for trolls alone.
func is_troll() -> bool:
	return str(ports.session.vitals.status.get("race", "")).to_lower().contains("troll")

## The character's sheet changed (CharVitals.status_changed): where it says the character is now a troll or no longer
## one, the sun's warning signs come or go, and the rooms built are built again to it.
func follow_race() -> void:
	if ports.map.catalogue() == null or ports.map.catalogue().discovery.troll == is_troll():
		return
	ports.map.catalogue().discovery.troll = is_troll()
	if ports.map.window().catalogue != null and not ports.map.window().views.is_empty():
		ports.map.window().reload_visuals(true)

## Whether the character MUME says is playing is the profile's own: the one it names, or where it names
## none the one called by its own name, as check_observed() reads it.
func discovery_character_matches() -> bool:
	if ports.session.profile().is_empty():
		return false
	var expected: String = str(ports.session.profile().get("character", ""))
	if expected.is_empty():
		expected = str(ports.session.profile().get("name", ""))
	var seen: String = ports.session.vitals.character if not ports.session.vitals.character.is_empty() else str(ports.session.vitals.status.get("name", ""))
	return not seen.is_empty() and seen.to_lower() == expected.to_lower()

## Map > Discovery mode: the map as the character has discovered it, or the whole of it. Either way at
## once, and either way nothing is forgotten or granted: what is found while it is off is kept, and the
## whole map shown then is not taken as found.
func toggle_discovery() -> void:
	if ports.session.profile().is_empty():
		ports.ui.flash("Choose a profile (a click on the avatar) to keep discovery progress.")
		return
	ports.session.profiles().set_field_now(ports.session.profile(), "mode", "cartographer" if discovery_enabled() else "explorer")
	if discovery_enabled():
		# The editor shows the whole map, and a ghost may stand where the character has not been.
		if editor.enabled:
			editor.set_enabled(false)
		navigator.end_peek()
	# The land's base for the other mode is worked out on a worker, the one kept drawn until it comes.
	ports.map.terrain.defer_base()
	refresh_discovery(true)
	ports.ui.tell("Discovery mode on." if discovery_enabled() else "Discovery mode off. Discoveries are still recorded.")
	ports.ui.update_status()

## Whether MUME last said the door this way out of a room is open: known only for the body's room.
func discovery_door_open(id: String, direction: String) -> bool:
	var doors: Object = ports.session.readers.doors
	return doors != null and TypedRead.flag_of(doors.call("is_open", str(ports.map.catalogue().rooms[id].get("server_id", "")), direction))

## Asks for Discovery mode's refresh at the end of the frame, once for everything found in it: the
## rooms `visited` for the first time, the rooms a secret door was found in (`learned`), or, `full`,
## everything drawn again.
func queue_discovery_refresh(visited: Array[String] = [], learned: Array[String] = [], full: bool = false) -> void:
	_discovery_visited.append_array(visited)
	_discovery_learned.append_array(learned)
	_discovery_full_refresh = _discovery_full_refresh or full
	if _discovery_refresh_queued:
		return
	_discovery_refresh_queued = true
	flush_discovery_refresh.call_deferred()

func flush_discovery_refresh() -> void:
	if not _discovery_refresh_queued:
		return
	var full: bool = _discovery_full_refresh
	var visited: Array[String] = _discovery_visited
	var learned: Array[String] = _discovery_learned
	_discovery_visited = []
	_discovery_learned = []
	_discovery_full_refresh = false
	refresh_discovery(full, visited, learned)

## Brings every view up to what the profile has discovered. `full` reads the profile's knowledge again
## and draws everything again: for the mode switched, another profile or another map. Otherwise only
## what the rooms `visited` and the secret doors found in the rooms `learned` touch: their instances on
## the distant map, their squares on the minimap, the rooms built beside a room visited, whose walls,
## doors and warnings may say more now, and the rooms of a door found.
func refresh_discovery(full: bool = false, visited: Array[String] = [], learned: Array[String] = []) -> void:
	FrameBudget.begin(&"discovery") # Named in the long-frame log.
	refresh_discovery_now(full, visited, learned)
	FrameBudget.end()

func refresh_discovery_now(full: bool = false, visited: Array[String] = [], learned: Array[String] = []) -> void:
	_discovery_refresh_queued = false
	# The overlay reload's thread reads this catalogue's Discovery policy while it works the vertical ways out
	# (take_overlay_laid_out(), package 1.12c); configured here meanwhile, the two threads would write its tables at
	# once. The reload is taken up first, waited for if need be: a rare stall, and its ways still hold, since the
	# mode is still as it was when they were worked out.
	if full:
		document.settle()
		# The minimap's rooms and whether it stands follow the mode and the profile's options, map or none.
		apply_options()
	if ports.map.catalogue() == null or ports.session.knowledge() == null:
		return
	var policy: DiscoveryPolicy = ports.map.catalogue().discovery
	# With the mode off before and after (a cartographer's profile chosen over the start's whole map) every room is
	# drawn as it stands: nothing to tear down and build again (perf-quick, 2026-10-09: a frame of 300 ms and the
	# start's whole window built twice).
	var was_enabled: bool = policy.enabled
	policy.found_doors_only = found_doors_only()
	apply_sign_options(policy)
	if full:
		policy.configure(ports.map.catalogue(), ports.session.knowledge().data, discovery_enabled())
		# The Zones of the rooms found before count silently (FEAT.6, decision 8).
		zones.count_found(ports.map.catalogue(), ports.session.knowledge())
		mob_panel.discovery_mode = policy.enabled
		if mob_panel.visible:
			mob_panel.show_selected()
		ports.ui.room_context.hide()
		if ports.ui.results.item_count > 0:
			main_menu.find_rooms()
	var sight_changed: bool = policy.look(ports.map.catalogue(), ports.body_view.body_room, ports.body.first_person() and not ports.body_view.peeking and ports.body_view.body_confirmed, discovery_door_open)
	var changed: Array[String] = visited.duplicate()
	changed.append_array(learned)
	if full:
		ports.ui.hud.minimap.invalidate()
	elif not changed.is_empty():
		ports.ui.hud.minimap.reveal(changed)
	if ports.body_view.current.is_empty() or ports.map.window().catalogue == null:
		ports.ui.update_status()
		return
	if full:
		settle_discovery_view()
		if was_enabled or policy.enabled:
			ports.map.window().reload_visuals(true)
	else:
		ports.map.window().horizon.apply_discovery(ports.map.catalogue())
		# Which rooms make up a building follows the rooms drawn (MapBuildings.key_of()).
		if sight_changed or not changed.is_empty():
			ports.map.window().buildings.forget_buildings()
		# A room drawn now that the window has not built: seen from the eyes, or entered with no step.
		if sight_changed or changed.any(func(id: String) -> bool: return ports.map.catalogue().drawn(id) and ports.map.window().view_of(id) == null):
			ports.map.window().refresh(ports.body_view.current)
		elif not changed.is_empty():
			# A way into a space learned, with no room drawn anew: the spaces' roots follow (LocalSpaces.sync_spaces()).
			ports.map.window().resync_local_spaces()
		var rebuild: Array[String] = []
		var touched: Array[String] = []
		touched.append_array(discovery_neighbours(visited))
		touched.append_array(learned)
		# A secret way learned may make a space's way in known: the rooms walled against its footprint, or the room it
		# stands inside, follow (DiscoveryNeighbours.spaces_beside(), FIX.38, FIX.39).
		touched.append_array(DiscoveryNeighbours.spaces_beside(ports.map.catalogue(), learned))
		# A secret way learned may open a trodden path: its far end's and its pivot's arms (MapPresentation.path_arms()).
		for id: String in learned:
			touched.append_array(MapPresentation.path_rooms(ports.map.catalogue().layout, id))
		for id: String in touched:
			if not rebuild.has(id) and ports.map.window().view_of(id) != null:
				rebuild.append(id)
		if not rebuild.is_empty():
			ports.map.window().rebuild_rooms(rebuild)
	ports.map.terrain.follow(ports.map.catalogue(), ports.map.window(), ports.body_view.current)
	ports.ui.update_room_details()
	ports.ui.update_status()

## The rooms built beside the rooms `visited`, or leading into them, that speak of them now they are
## discovered: a neighbour whose copy of the wall they share is the one shown (the lower id's,
## MapWindow.update_owners()), or on whose side a way in from them opens, and a room whose way into one
## of them turns out to be one way. A room of another frame is given once for its frame (a miniature's
## rooms are the window's own frame's, MapLayout.realise(); what else its root draws is built again when its
## rooms drawn change, LocalSpaces.sync_spaces()).
func discovery_neighbours(visited: Array[String]) -> Array[String]:
	var layout: MapLayout = ports.map.catalogue().layout
	var result: Array[String] = []
	var frames: Dictionary[StringName, bool] = {}
	# Which rooms speak of them is the window's to say: it asks the same of a frame it kept hidden, when it shows it
	# again (DiscoveryNeighbours.touched(), show_frame()).
	for id: String in DiscoveryNeighbours.touched(ports.map.catalogue(), visited):
		var frame: StringName = layout.frame_of(id)
		if frame != ports.map.window().active_frame:
			if frames.has(frame):
				continue
			frames[frame] = true
		result.append(id)
	return result

## What the eyes see of the rooms not discovered: only while looking out of the character's own eyes in
## its body, never from a ghost or the map camera, and drawn or taken away at once.
func refresh_sight() -> void:
	if ports.map.catalogue() == null:
		return
	if not ports.map.catalogue().discovery.look(ports.map.catalogue(), ports.body_view.body_room, ports.body.first_person() and not ports.body_view.peeking and ports.body_view.body_confirmed, discovery_door_open):
		return
	if ports.body_view.current.is_empty() or ports.map.window().catalogue == null:
		return
	ports.map.window().buildings.forget_buildings()
	ports.map.window().refresh(ports.body_view.current)
	ports.map.terrain.follow(ports.map.catalogue(), ports.map.window(), ports.body_view.current)

## With Discovery mode just turned on, the view leaves a room not discovered: for the body, where
## MMapper has placed it, else, with no session, for the room discovered last, where the body goes as
## a relocation, which records nothing. With neither, the land is shown until MUME says where the
## character stands.
func settle_discovery_view() -> void:
	if not ports.map.catalogue().discovery.enabled or ports.map.catalogue().mapped(ports.body_view.current):
		return
	if ports.body_view.body_confirmed and ports.map.catalogue().rooms.has(ports.body_view.body_room):
		ports.body_view.view(ports.body_view.body_room)
		ports.body.rig.follow(ports.body.actor, true)
		return
	var latest: String = latest_discovered()
	if not latest.is_empty() and not ports.session.link.is_open():
		navigator.confirm_room(latest, true)
		# The orbit mode shown, at the tilt and zoom the profile left it at (FEAT.291).
		camera_controller.set_view_mode(camera_controller.orbit_mode())

## The room the profile's character entered last, by MUME's word, that this map has; "" for none.
func latest_discovered() -> String:
	if ports.map.catalogue() == null or ports.session.knowledge() == null or not ports.map.catalogue().discovery.enabled:
		return ""
	var best: String = ""
	var when: int = -1
	var records: Dictionary = ports.session.knowledge().records()
	for key: String in records:
		var record: Dictionary = records[key]
		if str(record.get("src", "")) != "live" or TypedRead.int_of(record, "last") <= when:
			continue
		var id: String = DiscoveryPolicy.resolve_key(ports.map.catalogue(), key, record)
		if not id.is_empty() and ports.map.catalogue().mapped(id):
			best = id
			when = TypedRead.int_of(record, "last")
	return best

## A secret door found, by `evidence`: seen open ("observed-open") or walked through ("traversed"). The
## same door from the room beyond is found with it where the two ways are one another's, one room each
## way. Whether anything was new.
func learn_discovery_secret(id: String, direction: String, evidence: String, crossed_to: String = "") -> bool:
	if ports.session.knowledge() == null:
		return false
	var learned: bool = ports.session.knowledge().record_secret(ports.map.catalogue(), id, direction, evidence)
	var changed: Array[String] = []
	if learned:
		ports.map.catalogue().discovery.learn(id, direction)
		changed.append(id)
	var targets: Array[String] = ExitRule.of_room(ports.map.catalogue().rooms, id, direction)
	var room_exits: Dictionary = ports.map.catalogue().rooms[id]["exits"]
	var door: bool = "DOOR" in TypedRead.arr(TypedRead.dict(room_exits, direction), "flags")
	if (door or evidence == "traversed") and targets.size() == 1 and (crossed_to.is_empty() or targets[0] == crossed_to):
		var target: String = targets[0]
		var back: String = MapPresentation.opposite(direction)
		var reverse: Array[String] = ExitRule.of_room(ports.map.catalogue().rooms, target, back)
		if reverse.size() == 1 and reverse[0] == id and ports.session.knowledge().record_secret(ports.map.catalogue(), target, back, "same-door"):
			ports.map.catalogue().discovery.learn(target, back)
			changed.append(target)
			learned = true
		elif learned:
			changed.append(target)
	if learned and ports.map.catalogue().discovery.enabled:
		ports.ui.console.write_to("info", "Discovered a secret exit %s." % direction, "#a8bc92")
		queue_discovery_refresh([], changed)
	return learned

## A search found the hidden exit `direction` of the room the body stands in: found, though it is still
## shut ("searched"). Called by whoever hears MUME say so; nothing does yet. MUME's line for a search
## that finds an exit is a server line, to be read in MMapper and sent as a package (docs/current/hud-and-input.md,
## "Discovery mode"), and the user's logs hold no successful one to read it from. Under the same conditions
## as a door seen open: MUME attached, the body confirmed in the room, the profile's own character.
## Whether anything was new.
func learn_discovery_search(direction: String) -> bool:
	if ports.map.catalogue() == null or ports.session.knowledge() == null or ports.session.mume_upstream() != "connected" \
			or not ports.session.link.is_open() or not discovery_character_matches():
		return false
	var id: String = ports.body_view.body_room
	if not ports.map.catalogue().rooms.has(id) or not ports.body_view.body_confirmed:
		return false
	var learned: bool = learn_discovery_secret(id, direction, "searched")
	if learned:
		ports.ui.update_room_details()
	return learned

## The exits MUME lists for the body's room, from a Room.Info or a Room.UpdateExits: a secret door among
## them has been found when MUME shows it open ("observed-open"), or lists it shut without its "hidden" flag
## ("listed"): MUME left the Crown of Arnor Inn's hidden south door out of its Room.Info in the live test of
## 2026-10-03, while the Guild of Warriors' massiveoakdoor, hidden on the map, came listed and shut with no flag
## but "closed", and the room panel left it out although the door row offered it (FIX.39). One MUME lists as hidden
## is found only when seen open or searched. Only for the room MUME last named, with the
## body confirmed in it, and only for the profile's own character while MUME is there.
func learn_discovery_exits(raw: Variant, confirmed: String = "") -> void:
	if not raw is Dictionary or ports.map.catalogue() == null or ports.session.knowledge() == null \
			or ports.session.mume_upstream() != "connected" or not ports.session.link.is_open() or not discovery_character_matches():
		return
	var id: String = confirmed if not confirmed.is_empty() else ports.body_view.body_room
	if not ports.map.catalogue().rooms.has(id) or (confirmed.is_empty() and not ports.body_view.body_confirmed):
		return
	var server: String = str(ports.map.catalogue().rooms[id].get("server_id", ""))
	if server.is_empty() or server != _discovery_room:
		return
	for way: String in raw:
		var direction: String = DoorStateScript.direction_of(way)
		var entry: Variant = raw[way]
		# Listed open: found. Listed shut without MUME's "hidden" flag: a door the game shows openly, found too. One MUME
		# still flags hidden waits for being seen open or searched. `false` is an exit gone.
		if direction.is_empty() or not entry is Dictionary:
			continue
		var entry_dict: Dictionary = entry
		if DoorStateScript.exit_open(entry_dict):
			learn_discovery_secret(id, direction, "observed-open")
		elif not "hidden" in TypedRead.arr(entry_dict, "flags"):
			learn_discovery_secret(id, direction, "listed")
