class_name ProfilesController
extends RefCounted

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")
const ProfileKnowledgeScript = preload("res://src/runtime/profile/profile_knowledge.gd")
const ProfileXpFloorsScript = preload("res://src/runtime/profile/profile_xp_floors.gd")
const ProfileScreenScript = preload("res://src/runtime/hud/profile_screen.gd")
const AvatarCatalogueScript = preload("res://src/runtime/profile/avatar_catalogue.gd")

var ports: Contexts
var start_controller: StartController
var session_controller: SessionController
var discovery: DiscoveryController
var main_menu: MainMenu
var navigator: Navigator
var camera_controller: CameraController
var commands: CommandRunner
var loading_panel: LoadingPanel
var settings: Settings
var xp_floors: ProfileXpFloorsScript
var avatars := AvatarCatalogueScript.new()

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

func release() -> void:
	start_controller = null
	session_controller = null
	discovery = null
	main_menu = null
	navigator = null
	camera_controller = null
	commands = null
	loading_panel = null
	ports = null

const PLAYER_RING := Color(0.24, 0.8, 0.82)
const GHOST_RING := Color(0.62, 0.9, 1.0)

var _named: String = ""
var loader_view_mode: Variant = null
var new_character_view: StringName = CameraController.HIGH_VIEW
var _no_profile: bool = false

func start_profiles() -> void:
	ports.session.set_profiles(ProfileStoreScript.new(ProfileStoreScript.DEFAULT_ROOT, ports.persist()))
	ports.ui.bind_profile_store(ports.session.profiles())
	ports.session.set_race_table(ProfileRacesScript.new())
	if ports.ui.account_screen() != null:
		ports.ui.account_screen().race_table = ports.session.race_table()
	var learnt: ProfileKnowledgeScript = ProfileKnowledgeScript.new()
	learnt.name = "ProfileKnowledge"
	learnt.persist = false
	ports.session.set_knowledge(learnt)
	ports.session.profiles().live_knowledge = learnt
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
			if ports.body.first_person() and ports.map.catalogue() != null and DiscoveryPolicy.of(ports.map.catalogue()).enabled:
				discovery.queue_discovery_refresh())
	start_controller.setup()
	if ports.persist() and ports.start.auto_load():
		choose_profile_at_start(OS.get_cmdline_user_args())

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
	if ports.session.race_table().sides.is_empty() or ports.session.race_table().races.is_empty():
		var why: String = ports.session.race_table().error if not ports.session.race_table().error.is_empty() else "the race table lists no races"
		ports.ui.tell("No profile: %s." % why)
		ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
		return
	loader_view_mode = ports.start.start_view_mode()
	ports.start.set_start_view_mode(&"")
	start_controller.open_start()

func open_profiles() -> void:
	if ports.session.profiles() == null:
		return
	if ports.ui.profile_screen() == null:
		ports.ui.set_profile_screen(ProfileScreenScript.new())
		ports.ui.profile_screen().ring_tint = PLAYER_RING
		ports.ui.profile_screen().bind(ports.session.profiles(), ports.session.race_table())
		ports.ui.profile_screen().rules_root = commands.root
		ports.ui.profile_screen().chosen.connect(apply_profile)
		ports.ui.profile_screen().edited.connect(on_profile_edited)
		ports.ui.profile_screen().rules_changed.connect(commands.rules_file_changed)
		ports.ui.profile_screen().own_config_asked.connect(commands.open_client_docs.bind(ClientDocsDialog.IMPORT_TAB))
		commands.config_imported.connect(ports.ui.profile_screen().own_config_imported)
		ports.ui.profile_screen().chosen.connect(on_profile_chosen)
		ports.ui.profile_screen().cancelled.connect(on_profile_cancelled)
		ports.ui.hud.add_popup(ports.ui.profile_screen(), true)
		WindowPlace.lift(ports.ui.profile_screen(), MapGate.CHARACTER_LIFT)
		ports.ui.profile_screen().visibility_changed.connect(session_controller.update_account_hold)
	if ports.body.look.looking:
		ports.body.look.set_looking(false)
	navigator.end_peek()
	ports.ui.viewport().gui_release_focus()
	ports.ui.profile_screen().active_slug = str(ports.session.profile().get("slug", ""))
	ports.ui.profile_screen().default_view = new_character_view
	ports.ui.profile_screen().open()

const ROW_RACES: Dictionary = {"man": "Man", "elf": "Elf", "dwa": "Dwarf", "hob": "Hobbit", "h-e": "Half-elf",
	"orc": "Orc", "tro": "Troll", "bn": "Black Númenórean", "zau": "Zaugurz"}
const ROW_CLASSES: Dictionary = {"W": "warrior", "M": "mage", "C": "healer", "T": "scout", "R": "ranger"}

var _pending_play: Dictionary = {}

const SEXES: PackedStringArray = ["male", "female"]
const NEW_SEX: String = "male"
const OUT_OF_GAME: PackedStringArray = ["menu", "rented", "quit"]
const MADE_LINE: String = "Made the profile %s from what MUME says of the character. The Profile button at the bottom right changes its looks and chooses its keys and aliases."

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
		var wanted_sub: String = ProfileRacesScript.plain(subrace_word)
		for sub: Dictionary in table.subraces(race_id):
			if not wanted_sub.is_empty() and (ProfileRacesScript.plain(str(sub.get("mume", ""))) == wanted_sub
					or ProfileRacesScript.plain(str(sub.get("name", ""))) == wanted_sub):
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
	var merged: Dictionary = profile.merged(taken, true)
	var body: String = avatars.body_for(merged)
	if body != str(profile.get("model", "")):
		taken["model"] = body
	var portrait: String = avatars.avatar_for(merged)
	if portrait != str(profile.get("avatar_id", "")):
		taken["avatar_id"] = portrait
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
	fields["model"] = avatars.body_for(fields)
	fields["avatar_id"] = avatars.avatar_for(fields)
	var made: Dictionary = store.create(fields)
	if made.is_empty():
		return {}
	ports.ui.console.write_notice(MADE_LINE % str(made["name"]), "#c4a000")
	return made

func last_played_character() -> String:
	var store: ProfileStore = ports.session.profiles()
	if store == null or store.last_slug().is_empty():
		return ""
	return ProfileStore.plays_of(store.load_profile(store.last_slug()))

func profile_name_for(character: String) -> String:
	if ports.session.profiles() == null:
		return ""
	return str(ports.session.profiles().find_character(character).get("name", ""))

func keep_figures() -> void:
	var store: ProfileStore = ports.session.profiles()
	if store == null:
		return
	for body: String in avatars.figure_bodies(store):
		KitLoad.keep(body, true)

func preview_for(character: String, row: Dictionary) -> Dictionary:
	var table: ProfileRacesScript = ports.session.race_table()
	var store: ProfileStore = ports.session.profiles()
	if table == null or store == null or table.races.is_empty():
		return {}
	var profile: Dictionary = store.find_character(character)
	if profile.is_empty():
		var race_word: String = str(ROW_RACES.get(str(row.get("race", "")), ""))
		var subrace_word: String = str(Contexts.AccountScreenScript.SUBRACES.get(str(row.get("sub", "")), ""))
		profile = mume_facts(race_word, subrace_word, str(ROW_CLASSES.get(str(row.get("class", "")), "")))
		if not profile.has("race"):
			return {}
		profile["sex"] = NEW_SEX
	return {"model": avatars.body_for(profile), "height": table.height(str(profile.get("race", "")))}

func manage_character(character: String) -> void:
	var store: ProfileStore = ports.session.profiles()
	if store == null:
		return
	var found: Dictionary = store.find_character(character)
	if found.is_empty():
		before_account_play(character, ports.ui.account_screen().row_entry(character))
		return
	open_profiles()
	var screen: ProfileScreenScript = ports.ui.profile_screen()
	screen.show_picker()
	var at: int = screen.slugs.find(str(found.get("slug", "")))
	if at >= 0:
		screen.list.select(at)
		screen.update_picker_buttons()
		screen.edit_selected()

func before_account_play(character: String, row: Dictionary) -> bool:
	if ports.session.profiles() == null or ports.session.race_table() == null or ports.session.race_table().races.is_empty():
		return true
	var race_word: String = str(ROW_RACES.get(str(row.get("race", "")), ""))
	var subrace_word: String = str(row.get("subrace", ""))
	if subrace_word.is_empty():
		subrace_word = str(Contexts.AccountScreenScript.SUBRACES.get(str(row.get("sub", "")), ""))
	var class_id: String = str(ROW_CLASSES.get(str(row.get("class", "")), ""))
	var account_facts: Dictionary = {"name": character, "race": race_word, "subrace": subrace_word, "class": class_id, "level": row.get("level")}
	var facts: Dictionary = mume_facts(race_word, subrace_word, class_id)
	var found: Dictionary = ports.session.profiles().find_character(character)
	if not found.is_empty():
		var active: Dictionary = ports.session.profile()
		var switching: bool = found.get("slug", "") != active.get("slug", "")
		if not switching:
			found = active
		record_observed(found, account_facts)
		var changed: bool = take_mume_facts(found, mume_facts(race_word, subrace_word, class_id, str(found.get("race", ""))))
		if switching or changed:
			apply_profile(found)
		return true
	_pending_play = account_facts
	open_profiles()
	var race_id: String = str(facts.get("race", ""))
	var subrace_id: String = str(facts.get("subrace", ""))
	var sex_id: String = str(row.get("sex", "")).to_lower()
	ports.ui.profile_screen().show_creation_for(character, race_id, class_id, subrace_id, sex_id)
	return false

func setup_created_character(created: Dictionary) -> void:
	var character: String = str(created.get("name", "")).strip_edges()
	if character.is_empty() or ports.session.profiles() == null or ports.session.race_table() == null or ports.session.race_table().races.is_empty():
		return
	var race_word: String = str(created.get("race", ""))
	var subrace_word: String = str(created.get("subrace", ""))
	var sex_word: String = str(created.get("sex", "")).to_lower()
	var found: Dictionary = ports.session.profiles().find_character(character)
	if not found.is_empty():
		var active: Dictionary = ports.session.profile()
		var switching: bool = found.get("slug", "") != active.get("slug", "")
		if not switching:
			found = active
		record_observed(found, {"name": character, "race": race_word, "subrace": subrace_word, "class": "", "level": 0})
		var changed: bool = take_mume_facts(found, mume_facts(race_word, subrace_word, "", str(found.get("race", "")), sex_word))
		if switching or changed:
			apply_profile(found)
		if ports.ui.account_screen() != null:
			ports.ui.account_screen().play_now(character)
		return
	var resolved: Dictionary = mume_facts(race_word, subrace_word, "", "", sex_word)
	_pending_play = {"name": character, "race": race_word, "subrace": subrace_word, "class": "", "level": 0}
	open_profiles()
	ports.ui.profile_screen().show_creation_for(character, str(resolved.get("race", "")), "", str(resolved.get("subrace", "")), str(resolved.get("sex", "")))

func on_profile_chosen(chosen: Dictionary) -> void:
	if _pending_play.is_empty():
		if ports.ui.account_screen() != null:
			ports.ui.account_screen().drop_held_play()
		return
	var account_facts: Dictionary = _pending_play
	_pending_play = {}
	var character: String = TypedRead.text(account_facts, "name")
	record_observed(chosen, account_facts)
	if ports.ui.account_screen() != null:
		ports.ui.account_screen().play_now(character)
		ports.ui.account_screen().refresh_profiles()

func on_profile_cancelled() -> void:
	_pending_play = {}

func profile_open() -> bool:
	return (ports.ui.profile_screen() != null and ports.ui.profile_screen().visible) or start_controller.blocking()

func profile_typing() -> bool:
	return ports.ui.profile_screen() != null and ports.ui.profile_screen().typing()

func follow_profiles() -> void:
	var store: ProfileStore = ports.session.profiles()
	if store != null and not store.profile_opened.is_connected(session_controller.open_sides):
		store.profile_opened.connect(session_controller.open_sides)
	ports.ui.hud.bind_profiles(store)

func apply_profile(chosen: Dictionary) -> void:
	if chosen.is_empty() or ports.session.profiles() == null:
		return
	var first_time: bool = chosen.has("created") and chosen.get("created") == chosen.get("last_used")
	ports.session.knowledge().flush()
	ports.session.set_profile(chosen)
	ports.session.profiles().touch(ports.session.profile())
	apply_appearance()
	var knowledge: ProfileKnowledgeScript = ports.session.knowledge()
	knowledge.open(ports.session.profiles().folder(str(ports.session.profile().get("slug", ""))), ports.persist())
	if not knowledge.error.is_empty():
		ports.ui.console.write_notice(knowledge.error, "#c4a000")
	xp_floors.open(ports.session.profiles(), ports.session.profile())
	follow_profiles()
	ports.session.profiles().open_profile(ports.session.profile())
	ports.session.vitals.note_floor()
	discovery.refresh_discovery(true)
	discovery.count_room_stood_in(false)
	var prefs: Dictionary = TypedRead.dict(ports.session.profile(), "prefs")
	settings.restore(Settings.CHARACTER, prefs)
	ports.ui.viewport().get_window().title = "%s · %s" % [str(ProjectSettings.get_setting("application/config/name", "MUME")), ProfileStore.label_of(ports.session.profile())]
	main_menu.keys_for_profile()
	check_observed()
	discovery.announce_mode(DiscoveryController.BY_NEW_PROFILE if first_time else DiscoveryController.BY_PROFILE)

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
	ports.session.profiles().set_discovery(ports.session.profile(), DiscoveryOptions.of(saved))
	apply_appearance(rebody)
	discovery.refresh_discovery(true)
	discovery.announce_mode(DiscoveryController.BY_CLICK)
	main_menu.keys_for_profile()
	ports.ui.tell("Profile updated.")

func apply_appearance(rebody: bool = true) -> void:
	var race_id: String = str(ports.session.profile().get("race", ""))
	ports.ui.lighting.set_dark_sight(race_id)
	ports.ui.hud.frame.set_profile(race_id, str(ports.session.profile().get("name", "")), str(ports.session.profile().get("sex", "")),
		str(ports.session.profile().get("class", "")), ports.session.profile())
	if not rebody:
		return
	var height: float = ports.session.race_table().height(race_id)
	var model: String = avatars.body_for(ports.session.profile())
	if not model.is_empty():
		ports.body.actor.rebody({"model": model, "height": height, "tint": PLAYER_RING}, "")
		ports.body.ghost.rebody({"model": model, "height": height, "tint": GHOST_RING}, "")

func view_prefs() -> Dictionary:
	return {"view_mode": String(ports.body.view_mode()), "camera": camera_controller.saved_view(),
		"ornament": String(ports.ui.hud.palette.ornament_mode)}

func restore_view_prefs(prefs: Dictionary) -> void:
	camera_controller.restore_view(prefs.get("camera"))
	ports.ui.hud.palette.set_ornament_mode(StringName(TypedRead.text(prefs, "ornament", String(ports.ui.hud.palette.ornament_mode))))
	var wants: StringName = CameraController.mode_in(prefs, new_character_view)
	loader_view_mode = null
	if ports.map.catalogue() != null and not ports.map.loading() and not ports.body_view.current.is_empty():
		camera_controller.set_view_mode(wants)
	else:
		ports.start.set_start_view_mode(wants)

func toggle_spiders_as_ladybirds() -> void:
	set_spiders_as_ladybirds(not SpiderComfort.ladybirds)
	ports.ui.remember_settings()

func set_spiders_as_ladybirds(on: bool) -> void:
	var viewport: Viewport = ports.ui.viewport()
	switch_spiders(on, viewport.get_tree() if viewport != null else null, ports.session.occupants)

static func switch_spiders(on: bool, tree: SceneTree, occupants: RoomOccupants) -> void:
	SpiderComfort.ladybirds = on
	WayObject.dress_web()
	if tree != null:
		for node: Node in tree.get_nodes_in_group(SpiderComfort.GROUP):
			if node is MultiMeshInstance3D:
				(node as MultiMeshInstance3D).multimesh.mesh = TerrainDressing.webs_mesh()
			elif node.has_method(&"apply_spider_comfort"):
				node.call(&"apply_spider_comfort")
	if occupants != null:
		RoomOccupantsBodies.refresh_spiders(occupants)

func record_observed(profile: Dictionary, facts: Dictionary) -> void:
	var character: String = TypedRead.text(facts, "name")
	if character.is_empty() or character.nocasecmp_to(ProfileStore.plays_of(profile)) != 0:
		return
	var previous: Dictionary = TypedRead.dict_of(ProfileStore.get_field(profile, "observed"))
	var observed: Dictionary = previous.duplicate() if character.nocasecmp_to(TypedRead.text(previous, "name")) == 0 else {}
	observed["name"] = character
	var race_seen: String = TypedRead.text(facts, "race")
	if not race_seen.is_empty() and race_seen != TypedRead.text(observed, "race"):
		observed.erase("subrace")
	for field: String in ["race", "subrace", "class"]:
		var value: String = TypedRead.text(facts, field)
		if not value.is_empty():
			observed[field] = value
	var level_seen: int = TypedRead.int_val(facts.get("level"))
	if level_seen > 0:
		observed["level"] = level_seen
	if observed != previous:
		ports.session.profiles().set_field_now(profile, "observed", observed)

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
	record_observed(ports.session.profile(), {"name": _named, "race": race_seen, "subrace": subrace_seen, "level": ports.session.vitals.level() if not status.is_empty() else -1})
	if take_mume_facts(ports.session.profile(), mume_facts(race_seen, subrace_seen, "", str(ports.session.profile().get("race", "")), sex_seen)):
		apply_appearance()
