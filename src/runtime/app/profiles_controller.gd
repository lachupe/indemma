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
## The settings store (Settings): the profile's own settings are its CHARACTER sections.
var settings: Settings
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
var _named: String = ""
## The view mode the user settings asked for, kept aside while the profile screen holds the start back, so that the file
## keeps it until a profile decides. Null when nothing is held.
var loader_view_mode: Variant = null
var new_character_view: StringName = CameraController.HIGH_VIEW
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
		var state: SessionState = SessionState.of(payload)
		ports.session.set_mume_upstream(state.upstream)
		if state.upstream != "connected" or state.game in OUT_OF_GAME:
			_named = ""
		if ports.session.mume_upstream() == "connected":
			check_observed.call_deferred()
		else:
			discovery.forget_room_info())
	ports.session.lifecycle.on_link_state(SessionLifecycle.Stage.WATCHERS, func(state: String) -> void:
		if state == "disconnected":
			_named = ""
			ports.session.set_mume_upstream("")
			discovery.forget_room_info())
	# After CharVitals has taken the message in, which is connected first.
	var observed: Array = [Protocol.CHAR_NAME, Protocol.CHAR_STATUS_VARS, Protocol.ROOM_INFO, Protocol.ROOM_UPDATE_EXITS]
	PackageRouter.of(ports.session.link_now()).on_each(observed, func(package: String, payload: Variant) -> void:
		if package == Protocol.CHAR_NAME or package == Protocol.CHAR_STATUS_VARS:
			var said: String = str(TypedRead.dict_of(payload).get("name", ""))
			if not said.is_empty():
				_named = said
			check_observed.call_deferred()
		elif package == Protocol.ROOM_INFO:
			discovery.note_room_info(payload)
		elif package == Protocol.ROOM_UPDATE_EXITS and payload is Dictionary:
			discovery.learn_discovery_exits(payload)
			# A door opened or shut in the body's room opens or shuts what the eyes see through it, once
			# DoorState has heard of it too.
			if ports.body.first_person() and ports.map.catalogue() != null and DiscoveryPolicy.of(ports.map.catalogue()).enabled:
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

const SEXES: PackedStringArray = ["male", "female"]
const NEW_SEX: String = "male"
const OUT_OF_GAME: PackedStringArray = ["menu", "rented", "quit"]
const MADE_LINE: String = "Made the profile %s from what MUME says of the character. Game › Profile… changes its looks."

func mume_facts(race_word: String, subrace_word: String, class_id: String, kept_race: String = "", sex_word: String = "") -> Dictionary:
	var table: ProfileRacesScript = ports.session.race_table()
	var facts: Dictionary = {}
	var race_id: String = table.race_for_mume(subrace_word)
	if race_id.is_empty():
		race_id = table.race_for_mume(race_word)
	if not kept_race.is_empty() and not (race_word + subrace_word).is_empty() \
			and table.mume_fits(kept_race, race_word) and table.mume_fits(kept_race, subrace_word):
		race_id = kept_race
	if not race_id.is_empty():
		facts["race"] = race_id
		facts["side"] = str(table.race(race_id).get("side", ""))
		facts["subrace"] = ""
		for sub: Dictionary in table.subraces(race_id):
			if str(sub.get("mume", "")).to_lower() == subrace_word.to_lower():
				facts["subrace"] = str(sub.get("id", ""))
	if not class_id.is_empty():
		facts["class"] = class_id
	if sex_word.to_lower() in SEXES:
		facts["sex"] = sex_word.to_lower()
	return facts

func take_mume_facts(profile: Dictionary, facts: Dictionary) -> bool:
	var taken: Dictionary = {}
	for key: String in facts:
		if str(profile.get(key, "")) != str(facts[key]) and not (key == "subrace" and str(facts[key]).is_empty()):
			taken[key] = str(facts[key])
	if taken.is_empty():
		return false
	var table: ProfileRacesScript = ports.session.race_table()
	var race_id: String = str(taken.get("race", profile.get("race", "")))
	if taken.has("sex") or not str(profile.get("model", "")) in table.bodies(race_id):
		var fitting: PackedStringArray = table.bodies(race_id, str(taken.get("class", profile.get("class", ""))), str(taken.get("sex", profile.get("sex", ""))))
		taken["model"] = fitting[0] if not fitting.is_empty() else ""
		taken["avatar_id"] = ""
	ports.session.profiles().set_fields_now(profile, taken)
	return true

func profile_of_character(character: String, race_word: String, subrace_word: String, class_id: String = "", sex_word: String = "") -> Dictionary:
	var store: ProfileStore = ports.session.profiles()
	var found: Dictionary = store.find_character(character)
	if not found.is_empty():
		take_mume_facts(found, mume_facts(race_word, subrace_word, class_id, str(found.get("race", "")), sex_word))
		return found
	var fields: Dictionary = mume_facts(race_word, subrace_word, class_id, "", sex_word)
	if not fields.has("race"):
		return {}
	fields["name"] = character
	if not fields.has("sex"):
		fields["sex"] = NEW_SEX
	var fitting: PackedStringArray = ports.session.race_table().bodies(str(fields["race"]), class_id, str(fields["sex"]))
	fields["model"] = fitting[0] if not fitting.is_empty() else ""
	var made: Dictionary = store.create(fields)
	if made.is_empty():
		return {}
	ports.ui.console.write_notice(MADE_LINE % str(made["name"]), "#c4a000")
	return made

## The name of the profile stored for MUME character `character` (one profile per character), or "".
## The MUME character of the profile played last, "" for none (the character select preselects it: FIX.772 A1).
func last_played_character() -> String:
	var store: ProfileStore = ports.session.profiles()
	if store == null or store.last_slug().is_empty():
		return ""
	return ProfileStore.plays_of(store.load_profile(store.last_slug()))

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
	var race_word: String = str(ROW_RACES.get(str(row.get("race", "")), ""))
	var class_id: String = str(ROW_CLASSES.get(str(row.get("class", "")), ""))
	var found: Dictionary = ports.session.profiles().find_character(character)
	if not found.is_empty():
		var changed: bool = take_mume_facts(found, mume_facts(race_word, "", class_id, str(found.get("race", ""))))
		if str(found.get("slug", "")) != str(ports.session.profile().get("slug", "")) or changed:
			apply_profile(found)
		return true
	_pending_play = character
	open_profiles()
	var race_id: String = ports.session.race_table().race_for_mume(race_word) if not race_word.is_empty() else ""
	ports.ui.profile_screen().show_creation_for(character, race_id, class_id)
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
	# The profile's own settings (Settings, scope character): the room's Autoresize, Spiders as ladybirds, the view.
	var prefs: Dictionary = TypedRead.dict(ports.session.profile(), "prefs")
	settings.restore(Settings.CHARACTER, prefs)
	ports.ui.viewport().get_window().title = "%s · %s" % [str(ProjectSettings.get_setting("application/config/name", "MUME")), str(ports.session.profile().get("name", ""))]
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

## The profile's view (Settings, section "view", scope character): the view mode and the orbit modes' tilts and zooms
## (FEAT.291; CameraController.saved_view()).
func view_prefs() -> Dictionary:
	return {"view_mode": String(ports.body.view_mode()), "camera": camera_controller.saved_view()}

func restore_view_prefs(prefs: Dictionary) -> void:
	camera_controller.restore_view(prefs.get("camera"))
	var wants: StringName = CameraController.mode_in(prefs, new_character_view)
	loader_view_mode = null
	if ports.map.catalogue() != null and not ports.map.loading() and not ports.body_view.current.is_empty():
		camera_controller.set_view_mode(wants)
	else:
		ports.start.set_start_view_mode(wants)

## Settings > Comfort > Spiders as ladybirds (SpiderComfort, FEAT.10): switched at once, and kept in the profile's
## preferences where one is played; with none it holds for this session.
func toggle_spiders_as_ladybirds() -> void:
	set_spiders_as_ladybirds(not SpiderComfort.ladybirds)
	ports.ui.remember_settings()

## Turns Spiders as ladybirds to `on` and draws again what stands (switch_spiders()).
func set_spiders_as_ladybirds(on: bool) -> void:
	var viewport: Viewport = ports.ui.viewport()
	switch_spiders(on, viewport.get_tree() if viewport != null else null, ports.session.occupants)

## SpiderComfort's flag to `on`, and what stands drawn again for it: the figures of `occupants`, the webs and cocoons
## (the nodes of SpiderComfort.GROUP in `tree`), and the veils across ways (one shared material).
static func switch_spiders(on: bool, tree: SceneTree, occupants: RoomOccupants) -> void:
	SpiderComfort.ladybirds = on
	WayObject.web_material().albedo_color = WayObject.web_colour()
	if tree != null:
		for node: Node in tree.get_nodes_in_group(SpiderComfort.GROUP):
			if node is MultiMeshInstance3D:
				(node as MultiMeshInstance3D).multimesh.mesh = TerrainDressing.webs_mesh()
			elif node.has_method(&"apply_spider_comfort"):
				node.call(&"apply_spider_comfort")
	if occupants != null:
		RoomOccupantsBodies.refresh_spiders(occupants)

func check_observed() -> void:
	if ports.session.profiles() == null or ports.session.race_table() == null:
		return
	if _no_profile and ports.session.profile().is_empty():
		return
	if not ports.session.link_open() or ports.session.mume_upstream() != "connected" or _named.is_empty():
		return
	var status: Dictionary = ports.session.vitals.status
	var status_name: String = str(status.get("name", ""))
	if not status_name.is_empty() and status_name.to_lower() != _named.to_lower():
		status = {}
	var race_seen: String = str(status.get("race", ""))
	var subrace_seen: String = str(status.get("subrace", ""))
	var sex_seen: String = str(status.get("sex", ""))
	if _named.to_lower() != str(ports.session.profile().get("name", "")).to_lower():
		var theirs: Dictionary = profile_of_character(_named, race_seen, subrace_seen, "", sex_seen)
		if not theirs.is_empty():
			apply_profile(theirs)
		return
	main_menu.keys_follow(_named)
	var level_seen: Variant = status.get("level", 0)
	var observed: Dictionary = {"name": _named, "race": race_seen, "subrace": subrace_seen,
		"level": TypedRead.int_val(level_seen) if level_seen is float or level_seen is int else 0}
	if observed != ports.session.profile().get("observed", {}):
		ports.session.profiles().set_field_now(ports.session.profile(), "observed", observed)
	if take_mume_facts(ports.session.profile(), mume_facts(race_seen, subrace_seen, "", str(ports.session.profile().get("race", "")), sex_seen)):
		apply_appearance()
		ports.ui.update_status()
