class_name ProfilesController
extends RefCounted

# Who plays in the explorer (src/runtime/app/map_explorer.gd): the profiles made and chosen at the start or from Game >
# Profile…, the body and the view a profile brings, the character picked at MUME's account menu, and what the game
# says of the character kept in the profile where it is the profile's own. Moved out of the explorer as it was
# (docs/current/architecture.md, "Split files"), with the state only it keeps. The store, the profile, its knowledge and the
# race table stay the explorer's, which the features and the contexts read.

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")
const ProfileKnowledgeScript = preload("res://src/runtime/profile/profile_knowledge.gd")
const ProfileXpFloorsScript = preload("res://src/runtime/profile/profile_xp_floors.gd")
const ProfileScreenScript = preload("res://src/runtime/hud/profile_screen.gd")

## The explorer's ports (Contexts, ARCH.17): the session's profile and store, the HUD, the map, the body.
var ports: Contexts
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var start_controller: StartController
var session_controller: SessionController
var discovery: DiscoveryController
var main_menu: MainMenu
var navigator: Navigator
var camera_controller: CameraController
var editor: OverlayEditor
var commands: CommandRunner
var loading_panel: LoadingPanel
## The experience floors node, made with the profiles and kept here (nothing else reads it).
var xp_floors: ProfileXpFloorsScript

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	start_controller = null
	session_controller = null
	discovery = null
	main_menu = null
	navigator = null
	camera_controller = null
	editor = null
	commands = null
	loading_panel = null
	ports = null

## The rings at the feet of the player and of the ghost, as _ready first gives them.
const PLAYER_RING := Color(0.24, 0.8, 0.82)
const GHOST_RING := Color(0.62, 0.9, 1.0)

## What was last said in the Info tab about the game and the profile disagreeing, said only once.
var _profile_doubt: String = ""
## The view mode map-loader.json asked for, kept aside while the profile screen holds the start back, so that the file
## keeps it until a profile decides. Null when nothing is held.
var loader_view_mode: Variant = null
## --no-profile: the run plays no profile, and none is played for the character the game names either.
var _no_profile: bool = false

## Makes the store, the race table and the knowledge node, and listens to the session for what
## decides a live visit and for what the game says of the character. When this run keeps state of
## its own and loads a map by itself, it then plays the profile --profile=<name> names, or asks on
## the profile screen; the map goes on loading behind it either way.
func start_profiles() -> void:
	ports.session.set_profiles(ProfileStoreScript.new(ProfileStoreScript.DEFAULT_ROOT, ports.persist()))
	ports.ui.bind_profile_store(ports.session.profiles()) # the one timer of the fields set in play (ProfileStore.set_field())
	ports.session.set_race_table(ProfileRacesScript.new())
	var learnt: ProfileKnowledgeScript = ProfileKnowledgeScript.new()
	learnt.name = "ProfileKnowledge"
	learnt.persist = false
	ports.session.set_knowledge(learnt)
	ports.ui.add_node(learnt)
	xp_floors = ProfileXpFloorsScript.new()
	xp_floors.name = "ProfileXpFloors"
	ports.ui.add_node(xp_floors)
	ports.session.vitals.floors = xp_floors
	ports.session.lifecycle.on_session_state(SessionLifecycle.Stage.WATCHERS, func(payload: Dictionary) -> void:
		ports.session.set_mume_upstream(SessionState.of(payload).upstream)
		if ports.session.mume_upstream() == "connected":
			# What was said of the character before MMapper said the game is there counts now.
			check_observed.call_deferred()
		else:
			discovery.forget_room_info())
	ports.session.lifecycle.on_link_state(SessionLifecycle.Stage.WATCHERS, func(state: String) -> void:
		if state == "disconnected":
			ports.session.set_mume_upstream("")
			discovery.forget_room_info())
	# After CharVitals has taken the message in, which is connected first.
	var observed: Array = [Protocol.CHAR_NAME, Protocol.CHAR_STATUS_VARS, Protocol.ROOM_INFO, Protocol.ROOM_UPDATE_EXITS]
	PackageRouter.of(ports.session.link_now()).on_each(observed, func(package: String, payload: Variant) -> void:
		if package == Protocol.CHAR_NAME or package == Protocol.CHAR_STATUS_VARS:
			check_observed.call_deferred()
		elif package == Protocol.ROOM_INFO:
			discovery.note_room_info(payload)
		elif package == Protocol.ROOM_UPDATE_EXITS and payload is Dictionary:
			discovery.learn_discovery_exits(payload)
			# A door opened or shut in the body's room opens or shuts what the eyes see through it, once
			# DoorState has heard of it too.
			if ports.body.first_person() and ports.map.catalogue() != null and ports.map.catalogue().discovery.enabled:
				discovery.queue_discovery_refresh())
	# The start window (TODO 11.10), made in every run and shown only where the start asks for it.
	start_controller.setup()
	if ports.persist() and ports.start.auto_load():
		choose_profile_at_start(OS.get_cmdline_user_args())

## The profile a run starts with: the one --profile=<name> names; where it names none, or none by that name, the
## start window asks (Log in, then the character's profile; or Play offline and a stored profile). --no-profile keeps
## the start as it was before profiles, with the Kenney figure and no map progress kept.
func choose_profile_at_start(arguments: PackedStringArray) -> void:
	if "--no-profile" in arguments:
		_no_profile = true
		return
	for argument: String in arguments:
		if argument.begins_with("--profile="):
			var wanted: String = argument.trim_prefix("--profile=")
			var found: Dictionary = ports.session.profiles().load_profile(ProfileStoreScript.slug_of(wanted))
			if not found.is_empty():
				apply_profile(found)
				return
			ports.ui.tell("No profile called %s: choose one." % wanted)
			ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
	# Without a race table no profile can be made, and a screen that cannot be left would keep the
	# player out: the run starts as --no-profile would, and says why.
	if ports.session.race_table().sides.is_empty() or ports.session.race_table().races.is_empty():
		var why: String = ports.session.race_table().error if not ports.session.race_table().error.is_empty() else "the race table lists no races"
		ports.ui.tell("No profile: %s." % why)
		ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
		return
	# The profile chosen decides the view, not what the last run happened to leave; the file keeps
	# its own choice until then (see remember_settings()).
	loader_view_mode = ports.start.start_view_mode()
	ports.start.set_start_view_mode(&"")
	# The start window (TODO 11.10): Log in or Play offline; the profile follows from the character chosen, or from
	# the profiles offered offline.
	start_controller.open_start()

## Shows the profile screen: the profiles to pick from, or a new one to make where there are none.
## Game > Profile… in the menu.
func open_profiles() -> void:
	if ports.session.profiles() == null:
		return
	if ports.ui.profile_screen() == null:
		ports.ui.set_profile_screen(ProfileScreenScript.new())
		ports.ui.profile_screen().ring_tint = PLAYER_RING
		ports.ui.profile_screen().bind(ports.session.profiles(), ports.session.race_table())
		# A new profile's copied aliases, bindings, variables and buttons go where the rules are read (FEAT.9).
		ports.ui.profile_screen().rules_root = commands.root
		ports.ui.profile_screen().chosen.connect(apply_profile)
		ports.ui.profile_screen().edited.connect(on_profile_edited)
		# After apply_profile: a character's play that waited for its new profile goes (TODO 11.10).
		ports.ui.profile_screen().chosen.connect(on_profile_chosen)
		ports.ui.profile_screen().cancelled.connect(on_profile_cancelled)
		ports.ui.hud.add_popup(ports.ui.profile_screen(), true)
		WindowPlace.lift(ports.ui.profile_screen(), MapGate.CHARACTER_LIFT)
		# The character select and the login window wait behind it: all stand in the middle of the screen.
		ports.ui.profile_screen().visibility_changed.connect(session_controller.update_account_hold)
		loading_panel.beside_of = ports.ui.profile_screen()
	# Choosing needs the pointer, which looking out of the character's eyes has taken.
	if ports.body.look.looking:
		ports.body.look.set_looking(false)
	# The overlay editor takes its keys -- Delete, the brackets, Ctrl+Z, Ctrl+S -- before the screen
	# or this node hear them, so it is put away as the first-person view puts it away.
	if editor.enabled:
		editor.set_enabled(false)
	navigator.end_peek()
	ports.ui.viewport().gui_release_focus()
	ports.ui.profile_screen().active_slug = str(ports.session.profile().get("slug", ""))
	ports.ui.profile_screen().open()

## MUME's race column (the account list's abbreviations, AccountScreen.RACES) and class letters, as the race table's
## and the profile's ids, for a new profile made from a character's row (TODO 11.10).
const ROW_RACES: Dictionary = {"man": "Man", "elf": "Elf", "dwa": "Dwarf", "hob": "Hobbit", "h-e": "Half-elf",
	"orc": "Orc", "tro": "Troll", "bn": "Black Númenórean", "zau": "Zaugurz"}
const ROW_CLASSES: Dictionary = {"W": "warrior", "M": "mage", "C": "healer", "T": "scout", "R": "ranger"}

## The character whose play waits for its new profile (TODO 11.10), or "".
var _pending_play: String = ""

## The name of the profile stored for MUME character `character` (one profile per character), or "".
## The MUME character of the profile played last, "" for none (the character select preselects it: FIX.772 A1).
func last_played_character() -> String:
	var store: ProfileStore = ports.session.profiles()
	if store == null or store.last_slug().is_empty():
		return ""
	return str(store.load_profile(store.last_slug()).get("character", ""))

func profile_name_for(character: String) -> String:
	if ports.session.profiles() == null:
		return ""
	return str(ports.session.profiles().find_character(character).get("name", ""))

## Asked by the character select before `character` is played (TODO 11.10): its profile is played and the play goes;
## where it has none, the profile is made first -- the creation view with the row's race and class, the game mode
## and the import from another profile -- and the play goes once it is made (on_profile_chosen()). Without profiles at
## all (a test with no race table) the play goes as it did.
func before_account_play(character: String, row: Dictionary) -> bool:
	if ports.session.profiles() == null or ports.session.race_table() == null or ports.session.race_table().races.is_empty():
		return true
	var found: Dictionary = ports.session.profiles().find_character(character)
	if not found.is_empty():
		if str(found.get("slug", "")) != str(ports.session.profile().get("slug", "")):
			apply_profile(found)
		return true
	_pending_play = character
	open_profiles()
	var race_word: String = str(ROW_RACES.get(str(row.get("race", "")), ""))
	var race_id: String = ports.session.race_table().race_for_mume(race_word) if not race_word.is_empty() else ""
	ports.ui.profile_screen().show_creation_for(character, race_id, str(ROW_CLASSES.get(str(row.get("class", "")), "")))
	return false

## A profile was chosen or made on the profile screen: the play that waited for it goes.
func on_profile_chosen(_chosen: Dictionary) -> void:
	if _pending_play.is_empty():
		return
	var character: String = _pending_play
	_pending_play = ""
	if ports.ui.account_screen() != null:
		ports.ui.account_screen().play_now(character)
		ports.ui.account_screen().refresh_profiles()

## The profile screen closed without a profile: the play that waited for one does not go.
func on_profile_cancelled() -> void:
	_pending_play = ""

## A character was chosen at MUME's account menu: the profile that plays it is played, where one
## does (ProfileStore.find_character()). None does: said once, and the one being played stays.
## Since TODO 11.10 before_account_play() has played or made the profile already; this stays for a play that went
## without it.
func on_account_play(character: String) -> void:
	if ports.session.profiles() == null:
		return
	var own: String = str(ports.session.profile().get("character", ""))
	if own.is_empty():
		own = str(ports.session.profile().get("name", ""))
	if not ports.session.profile().is_empty() and own.to_lower() == character.to_lower():
		return
	var found: Dictionary = ports.session.profiles().find_character(character)
	if not found.is_empty():
		apply_profile(found)
		return
	ports.ui.console.write_notice("No profile plays %s: a click on the avatar makes one." % character, "#c4a000")

## Whether a window that chooses who plays stands over the game: the profile screen, or the start window (which
## takes the world's keys as the profile screen does, and holds the login and the character select back).
func profile_open() -> bool:
	return (ports.ui.profile_screen() != null and ports.ui.profile_screen().visible) or start_controller.blocking()

func profile_typing() -> bool:
	return ports.ui.profile_screen() != null and ports.ui.profile_screen().typing()

## Whoever keeps something in a profile takes the store's opening in (the HUD's parts, the friends' list); asked again for
## another store (a test's), it follows that one as well.
func follow_profiles() -> void:
	var store: ProfileStore = ports.session.profiles()
	if store != null and not store.profile_opened.is_connected(session_controller.open_friends):
		store.profile_opened.connect(session_controller.open_friends)
	ports.ui.hud.bind_profiles(store)

## Plays `chosen`: its body on the player and on the ghost, its view, its name in the window's
## title, and its map progress, after writing down the last profile's.
func apply_profile(chosen: Dictionary) -> void:
	if chosen.is_empty() or ports.session.profiles() == null:
		return
	ports.session.knowledge().flush()
	ports.session.set_profile(chosen)
	ports.session.profiles().touch(ports.session.profile())
	apply_appearance()
	ports.session.knowledge().open(ports.session.profiles().folder(str(ports.session.profile().get("slug", ""))), ports.persist())
	xp_floors.open(ports.session.profiles(), ports.session.profile())
	follow_profiles()
	ports.session.profiles().open_profile(ports.session.profile())
	ports.session.vitals.note_floor()
	# Another character: nothing MUME said before counts for it, and what it has discovered is drawn.
	discovery.forget_room_info()
	discovery.refresh_discovery(true)
	var prefs: Variant = ports.session.profile().get("prefs", {})
	# The room's Autoresize (HUD v1 §4: per profile), on unless the profile said off.
	var prefs_dict: Dictionary = prefs if prefs is Dictionary else {}
	ports.ui.hud.info.set_autoresize(TypedRead.flag(prefs_dict, "room_autoresize", true) if prefs is Dictionary else true)
	# Spiders as ladybirds (FEAT.10): the profile's own, off unless it said on.
	set_spiders_as_ladybirds(TypedRead.flag(prefs_dict, SpiderComfort.PREF, false) if prefs is Dictionary else false)
	# The orbit modes' tilts and zooms as the profile left them (FEAT.291), before the mode.
	camera_controller.restore_view(prefs_dict.get("camera") if prefs is Dictionary else null)
	# The view mode, or from a profile saved before FEAT.291 its "first_person" (CameraController.mode_in()).
	var wants: StringName = CameraController.mode_in(prefs)
	# The profile decides the view from now on, and map-loader.json follows it again.
	loader_view_mode = null
	if ports.map.catalogue() != null and not ports.map.loading() and not ports.body_view.current.is_empty():
		camera_controller.set_view_mode(wants)
	else:
		ports.start.set_start_view_mode(wants)
	ports.ui.viewport().get_window().title = "%s · %s" % [str(ProjectSettings.get_setting("application/config/name", "MUME")), str(ports.session.profile().get("name", ""))]
	_profile_doubt = ""
	# The keys of its class and of the character itself, over the client's (MainMenu.load_key_layers()).
	main_menu.keys_for_profile()
	check_observed()
	ports.ui.tell("Playing as %s." % str(ports.session.profile().get("name", "")))
	ports.ui.update_status()

## Saved edits to the active profile refresh presentation without reopening knowledge or switching sessions.
func on_profile_edited(saved: Dictionary) -> void:
	if saved.get("slug", "") != ports.session.profile().get("slug", ""):
		return
	var rebody: bool = false
	for key: String in ["race", "model", "sex", "class"]:
		rebody = rebody or saved.get(key, "") != ports.session.profile().get(key, "")
	for key: String in ProfileStoreScript.EDITABLE_FIELDS:
		if saved.has(key):
			ProfileStore.put_field(ports.session.profile(), key, saved[key])
	ProfileStore.put_field(ports.session.profile(), "observed", saved.get("observed", {}))
	# Discovery's options, edited beside the mode (FEAT.9); the profile is written with them.
	ports.session.profiles().set_discovery(ports.session.profile(), DiscoveryOptions.of(saved))
	apply_appearance(rebody)
	discovery.refresh_discovery(true)
	main_menu.keys_for_profile()
	ports.ui.tell("Profile updated.")
	ports.ui.update_status()

func apply_appearance(rebody: bool = true) -> void:
	var race_id: String = str(ports.session.profile().get("race", ""))
	ports.ui.lighting.set_dark_sight(race_id) # Dark sight STUB (MapLighting.DARK_SIGHT_RACES): set from the race, no effect yet.
	ports.ui.hud.frame.set_profile(race_id, str(ports.session.profile().get("name", "")), str(ports.session.profile().get("sex", "")),
		str(ports.session.profile().get("class", "")), ports.session.profile())
	if not rebody:
		return
	var height: float = ports.session.race_table().height(race_id)
	var model: String = str(ports.session.profile().get("model", ""))
	if model.is_empty() or not ResourceLoader.exists(model):
		# The body chosen is no longer installed: the race's best for the class stands in.
		var bodies: PackedStringArray = ports.session.race_table().bodies(race_id, str(ports.session.profile().get("class", "")), str(ports.session.profile().get("sex", "")))
		model = bodies[0] if not bodies.is_empty() else ""
	if not model.is_empty():
		# The same figures, rebodied, so that where they stand, what they are doing and whether they
		# are drawn as spirits all carry over, and the fight keeps its hold on the player's figure.
		ports.body.actor.rebody({"model": model, "height": height, "tint": PLAYER_RING}, "")
		ports.body.ghost.rebody({"model": model, "height": height, "tint": GHOST_RING}, "")

## Keeps the first-person view as the profile's own choice, whenever it changes.
## The room's Autoresize switched in its Details window: kept in the profile's preferences (HUD v1 §4).
func note_room_autoresize(on: bool) -> void:
	if ports.session.profile().is_empty() or ports.session.profiles() == null:
		return
	var prefs: Dictionary = ports.session.profile().get("prefs", {}) if ports.session.profile().get("prefs") is Dictionary else {}
	prefs["room_autoresize"] = on
	ports.session.profiles().set_field_now(ports.session.profile(), "prefs", prefs)

## Settings > Comfort > Spiders as ladybirds (SpiderComfort, FEAT.10): switched at once, and kept in the profile's
## preferences where one is played; with none it holds for this session.
func toggle_spiders_as_ladybirds() -> void:
	set_spiders_as_ladybirds(not SpiderComfort.ladybirds)
	if ports.session.profile().is_empty() or ports.session.profiles() == null:
		return
	var prefs: Dictionary = ports.session.profile().get("prefs", {}) if ports.session.profile().get("prefs") is Dictionary else {}
	prefs[SpiderComfort.PREF] = SpiderComfort.ladybirds
	ports.session.profiles().set_field_now(ports.session.profile(), "prefs", prefs)

## Turns Spiders as ladybirds to `on` and draws again what stands (switch_spiders()).
func set_spiders_as_ladybirds(on: bool) -> void:
	var viewport: Viewport = ports.ui.viewport()
	switch_spiders(on, viewport.get_tree() if viewport != null else null, ports.session.occupants)

## SpiderComfort's flag to `on`, and what stands drawn again for it: the figures of `occupants`, the webs and cocoons
## (the nodes of SpiderComfort.GROUP in `tree`), and the veils across ways (one shared material).
static func switch_spiders(on: bool, tree: SceneTree, occupants: RoomOccupants) -> void:
	SpiderComfort.ladybirds = on
	RoomDoors.web_material().albedo_color = RoomDoors.web_colour()
	if tree != null:
		for node: Node in tree.get_nodes_in_group(SpiderComfort.GROUP):
			if node is MultiMeshInstance3D:
				(node as MultiMeshInstance3D).multimesh.mesh = TerrainDressing.webs_mesh()
			elif node.has_method(&"apply_spider_comfort"):
				node.call(&"apply_spider_comfort")
	if occupants != null:
		RoomOccupantsBodies.refresh_spiders(occupants)

func note_profile_prefs() -> void:
	if ports.session.profile().is_empty() or ports.session.profiles() == null:
		return
	var prefs: Dictionary = ports.session.profile().get("prefs", {}) if ports.session.profile().get("prefs") is Dictionary else {}
	# The view mode, and the orbit modes' tilts and zooms (FEAT.291; CameraController.saved_view()). The "first_person"
	# of a profile saved before is read once (CameraController.mode_in()) and goes: the mode is the one value.
	var poses: Dictionary = camera_controller.saved_view()
	var shown: String = String(ports.body.view_mode())
	if str(prefs.get("view_mode", "")) == shown and not prefs.has("first_person") and prefs.get("camera") == poses:
		return
	prefs.erase("first_person")
	prefs["view_mode"] = shown
	prefs["camera"] = poses
	ports.session.profiles().set_field_now(ports.session.profile(), "prefs", prefs)

## Logged in straight into the game -- MMapper already playing, or a character entered without the client's character
## select (before_account_play()) -- nobody chose a profile, and the HUD had no portrait, body or name of its own for
## the character (FIX.183): the profile that plays the character MUME names is played, as on_account_play() plays
## it. Not under --no-profile; none stored for the character, and the run stays as it is.
func play_named_character(character: String) -> void:
	if _no_profile or not ports.session.profile().is_empty():
		return
	var found: Dictionary = ports.session.profiles().find_character(character)
	if not found.is_empty():
		apply_profile(found)

## What the session now attached says of the character -- Char.Name, and Char.StatusVars' name,
## race, subrace and level, which CharVitals keeps -- is kept in the profile as observed, but only
## for the character the profile is for: the one it names, or where it names none yet the one
## called by the profile's own name, which is the character's MUME name. Whatever else the session
## says -- a character played before this profile was chosen, which MMapper replays to a client
## that attaches late, or the one CharVitals still remembers after the game has gone -- is never
## written into it.
##
## Stub: where the game and the profile disagree -- another name, another race -- one line says
## so in the transcript's Info tab, and nothing more is done about it yet.
func check_observed() -> void:
	if ports.session.profiles() == null:
		return
	# Only while MMapper is attached to the game: CharVitals keeps the last name after it has gone.
	if not ports.session.link_open() or ports.session.mume_upstream() != "connected":
		return
	var name_seen: String = ports.session.vitals.character if not ports.session.vitals.character.is_empty() else str(ports.session.vitals.status.get("name", ""))
	if name_seen.is_empty():
		# Without a name nothing says whose race and level these are.
		return
	if ports.session.profile().is_empty():
		play_named_character(name_seen)
		return
	main_menu.keys_follow(name_seen)
	var status: Dictionary = ports.session.vitals.status
	var status_name: String = str(status.get("name", ""))
	if not status_name.is_empty() and status_name.to_lower() != name_seen.to_lower():
		# The pools of the character before, not yet followed by the new one's.
		status = {}
	var race_seen: String = str(status.get("race", ""))
	var subrace_seen: String = str(status.get("subrace", ""))
	var profile_name: String = str(ports.session.profile().get("name", ""))
	var character: String = str(ports.session.profile().get("character", ""))
	var own: String = character if not character.is_empty() else profile_name
	var doubts: PackedStringArray = []
	if name_seen.to_lower() == own.to_lower():
		var level_seen: Variant = status.get("level", 0)
		var observed: Dictionary = {"name": name_seen, "race": race_seen, "subrace": subrace_seen,
			"level": TypedRead.int_val(level_seen) if level_seen is float or level_seen is int else 0}
		var changed: bool = observed != ports.session.profile().get("observed", {})
		if character.is_empty():
			ProfileStore.put_field(ports.session.profile(), "character", name_seen)
			changed = true
		if changed:
			ports.session.profiles().set_field_now(ports.session.profile(), "observed", observed)
		var race_id: String = str(ports.session.profile().get("race", ""))
		for word: String in [race_seen, subrace_seen]:
			if not word.is_empty() and not ports.session.race_table().mume_fits(race_id, word):
				doubts.append("MUME says %s, the profile %s" % [word, str(ports.session.race_table().race(race_id).get("name", race_id))])
				break
	elif character.is_empty():
		doubts.append("MUME calls the character %s" % name_seen)
	else:
		doubts.append("MUME calls the character %s, not %s" % [name_seen, character])
	var said: String = "; ".join(doubts)
	if said.is_empty() or said == _profile_doubt:
		return
	_profile_doubt = said
	ports.ui.console.write_to("info", "Profile %s: %s. Not acted on yet." % [profile_name, said], "#c4a000")
