# tier: fast
extends "res://tests/test_support.gd"

# Discovery mode's options (FEAT.9; src/runtime/profile/discovery_options.gd, DiscoveryController): the defaults (deathtraps
# on, the minimap of the rooms entered, secrets and exit signs only once learned), the old hidden-doors switch read
# into "Secrets in room info early", bad values refused; the minimap's Everything draws rooms not entered and its Off
# hides the minimap; through the explorer with no map, the Settings window's Discovery tab -- Discovery mode and the
# options under it, greyed (check boxes and the minimap's drop-down) while the mode is off -- each row keeping its
# choice in the profile, the answers FEAT.11 asks (show_deathtraps(), exit_signs_early(), secrets_early(),
# minimap_mode()) all yes with the mode off, the Map menu keeping Discovery mode without the old switch, and nothing
# kept with no profile played.
#
#   ./run.sh --headless --script tests/discovery_options_smoke.gd

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	option_checks()
	minimap_checks()
	await explorer_checks()
	if not failed:
		print("PASS: Discovery options: defaults, the old switch read, the minimap's three choices, the Settings tab greyed while the mode is off and kept per profile, the answers for FEAT.11")
	end_test(1 if failed else 0)

func option_checks() -> void:
	var fresh: Dictionary = DiscoveryOptions.of({})
	check(fresh == {"deathtraps": true, "minimap": "discovered", "secrets_early": false, "signs_early": false, "portal_signs": false,
			"door_names": "found"},
		"the defaults: deathtraps shown, the minimap of rooms entered, secrets and signs once learned, no portal's signs, found doors named: %s" % [fresh])
	check(not DiscoveryOptions.enabled_in({}) and DiscoveryOptions.enabled_in({"mode": "explorer"}), "the mode is the profile's own")
	var legacy: Dictionary = {"prefs": {"found_doors_only": false, "first_person": true}}
	check(bool(DiscoveryOptions.of(legacy)["secrets_early"]), "the old switch off (hidden doors named before found) reads as Secrets early on")
	check(not bool(DiscoveryOptions.of({"prefs": {"found_doors_only": true}})["secrets_early"]), "and on as off")
	var values: Dictionary = DiscoveryOptions.of(legacy)
	values["minimap"] = "everything"
	DiscoveryOptions.store_in(legacy, values)
	var prefs: Dictionary = legacy["prefs"]
	check(not prefs.has("found_doors_only") and bool(prefs["first_person"]) and prefs["discovery"]["minimap"] == "everything"
		and bool(prefs["discovery"]["secrets_early"]), "stored, the options stand under prefs.discovery and the old switch goes: %s" % [prefs])
	var odd: Dictionary = DiscoveryOptions.merged(DiscoveryOptions.DEFAULTS, {"minimap": "sideways", "deathtraps": "yes", "signs_early": true})
	check(odd["minimap"] == "discovered" and bool(odd["deathtraps"]) and bool(odd["signs_early"]), "values an option cannot take are refused: %s" % [odd])

## Rooms 1 and 2 side by side, 1 entered.
func two_rooms() -> MapCatalogue:
	var map := MapCatalogue.new()
	for id: String in ["1", "2"]:
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id, "description": "A plain room.",
			"map_position_enu": [int(id), 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": {}})
	map.rooms["1"]["exits"]["east"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["2"]}
	map.rooms["2"]["exits"]["west"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]}
	DiscoveryPolicy.of(map).configure(map, {"rooms": {"mume:101": {"src": "live", "last": 1}}}, true)
	return map

func minimap_checks() -> void:
	var map: MapCatalogue = two_rooms()
	check(map.mapped("1") and not map.mapped("2"), "Discovery mode maps only room 1")
	var mini := Minimap.new()
	mini.show_map(map, MapOverlay.new())
	check(mini.drawn(Vector3i(1, 0, 0)) == "1" and mini.drawn(Vector3i(2, 0, 0)).is_empty(), "the minimap of rooms entered draws 1 alone")
	mini.show_all = true
	mini.invalidate()
	check(mini.drawn(Vector3i(2, 0, 0)) == "2" and mini.shows("2"), "Everything draws the room not entered as well")
	check(mini.source.extents()[0].size.x == 2 and mini.source.extents(mini.source.shown)[0].size.x == 1, "and the level's extent follows it")
	mini.free()

func registry_entry(id: StringName) -> MenuRegistry.Entry:
	return app.hud.menu.registry.find(id)

func explorer_checks() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(4)
	var discovery: DiscoveryController = app.discovery
	var registry: MenuRegistry = app.hud.menu.registry
	var minimap: Minimap = app.hud.minimap
	discovery.set_option(DiscoveryOptions.SIGNS_EARLY, true)
	check(not bool(discovery.options()[DiscoveryOptions.SIGNS_EARLY]), "with no profile played nothing is kept")
	var store: ProfileStore = app.profiles
	var made: Dictionary = store.create({"name": "Optiontest", "race": "elf", "side": "free", "class": "ranger"})
	check(not made.is_empty(), "a profile is made: %s" % store.error)
	app.profiles_controller.apply_profile(made)
	await settle(2)
	check(SettingsWindow.GAMEPLAY in SettingsWindow.TABS, "Settings has its Gameplay & Discovery category")
	var tab: String = SettingsWindow.PATH + "/" + SettingsWindow.GAMEPLAY
	var labels: Array[String] = []
	for entry: MenuRegistry.Entry in registry.entries(tab):
		labels.append(entry.label)
<<<<<<< HEAD
	var words: Dictionary[String, String] = DiscoveryOptions.LABELS
	check(labels == ["Discovery", "Discovery mode", words[DiscoveryOptions.DEATHTRAPS], words[DiscoveryOptions.MINIMAP], words[DiscoveryOptions.SECRETS_EARLY],
			words[DiscoveryOptions.DOOR_NAMES], words[DiscoveryOptions.SIGNS_EARLY], "Signs", words[DiscoveryOptions.PORTAL_SIGNS]],
		"its rows in order: %s" % [labels])
=======
	check(labels.slice(0, 9) == ["Discovery", "Discovery mode", "Show deathtraps anyway", "Minimap", "Secrets in room info early", "Door names in commands", "Exit signs before learning",
			"Signs", "Signs at rooms no portal reaches"],
		"its Discovery rows lead the category, in order, the Comfort group after them: %s" % [labels])
	check(labels.find("Comfort") > labels.find("Signs at rooms no portal reaches"), "the Comfort group follows Discovery's: %s" % [labels])
>>>>>>> aa1119924e (UX Track 5a step 2: Client Settings master-detail, Slots & Quick, SkillPicker retired)
	var minimap_choices: Array[String] = []
	for entry: MenuRegistry.Entry in registry.entries(tab + "/" + DiscoveryOptions.LABELS[DiscoveryOptions.MINIMAP]):
		minimap_choices.append(entry.label)
	check(minimap_choices == Array(DiscoveryOptions.MINIMAP_NAMES), "the minimap's three choices: %s" % [minimap_choices])
	check(registry_entry(&"DiscoveryPolicy.of(map)") != null and registry_entry(&"map.found_doors") == null,
		"the minimap's Map menu keeps Discovery mode, and the hidden doors' switch has moved here")
	check(not discovery.discovery_enabled() and not registry_entry(&"discovery.deathtraps").is_enabled()
		and not registry_entry(&"discovery.minimap.off").is_enabled() and not registry_entry(&"discovery.signs_early").is_enabled(),
		"with Discovery mode off its options are greyed")
	check(discovery.show_deathtraps() and discovery.exit_signs_early() and discovery.secrets_early()
		and discovery.minimap_mode() == DiscoveryOptions.MINIMAP_EVERYTHING, "and every answer is the whole map's")
	var window: SettingsWindow = app.main_menu.settings
	window.open(SettingsWindow.GAMEPLAY)
	await settle(1)
	var deathtraps := window.controls.get(&"discovery.deathtraps") as CheckBox
	var picker := window.controls.get(&"discovery.minimap.discovered") as OptionButton
	var master := window.controls.get(&"discovery.mode") as CheckBox
	check(master != null and deathtraps != null and picker != null, "the tab draws a row for each")
	if master == null or deathtraps == null or picker == null:
		app.queue_free()
		return
	check(not master.disabled and not master.button_pressed and deathtraps.disabled and deathtraps.button_pressed and picker.disabled,
		"the master switch is live and off, the options under it greyed, with their values shown")
	var master_note: Label = window.row_notes.get(&"discovery.mode")
	var deathtraps_note: Label = window.row_notes.get(&"discovery.deathtraps")
	check(master_note != null and master_note.visible and master_note.text.begins_with("Hides every place"),
		"the master switch says what it does under its row")
	check(deathtraps_note != null and deathtraps_note.visible and deathtraps_note.text == "Needs Discovery mode on.",
		"a greyed option says why under its row")
	master.toggled.emit(true)
	await settle(1)
	check(discovery.discovery_enabled() and not deathtraps.disabled and not picker.disabled
		and picker.get_item_text(picker.selected) == DiscoveryOptions.MINIMAP_NAMES[DiscoveryOptions.MINIMAP_MODES.find(DiscoveryOptions.MINIMAP_DISCOVERED)], "on, the options are live: the minimap of rooms entered")
	window.refresh()
	check(deathtraps_note != null and not deathtraps_note.visible, "live, the option has no reason line")
	check(discovery.show_deathtraps() and not discovery.exit_signs_early() and not discovery.secrets_early()
		and discovery.minimap_mode() == DiscoveryOptions.MINIMAP_DISCOVERED and discovery.found_doors_only(),
		"the defaults answer: deathtraps shown, no signs or secrets before learning")
	check(minimap.visible and not minimap.show_all, "the minimap shows the rooms entered")
	picker.item_selected.emit(DiscoveryOptions.MINIMAP_MODES.find(DiscoveryOptions.MINIMAP_OFF))
	await settle(1)
	check(not minimap.visible and discovery.minimap_mode() == DiscoveryOptions.MINIMAP_OFF, "Minimap Off hides the minimap")
	check(registry.run(&"discovery.minimap.everything") and minimap.visible and minimap.show_all, "Everything shows it with every room")
	var signs := window.controls.get(&"discovery.signs_early") as CheckBox
	signs.toggled.emit(true)
	check(registry.run(&"discovery.secrets_early"), "Secrets in room info early can be switched")
	check(registry.run(&"discovery.door_names.never") and discovery.door_names() == DiscoveryOptions.DOOR_NAMES_NEVER,
		"Door names in commands: Never (FEAT.369)")
	await settle(1)
	check(discovery.exit_signs_early() and discovery.secrets_early() and not discovery.found_doors_only() and signs.button_pressed,
		"the signs and the secrets before learning, asked for")
	var policy := DiscoveryPolicy.new()
	discovery.apply_sign_options(policy)
	check(policy.signs_early and policy.deathtraps_anyway, "the map's policy is given the signs before learning and the deathtraps (FEAT.11)")
	deathtraps.toggled.emit(false)
	await settle(1)
	discovery.apply_sign_options(policy)
	check(not policy.deathtraps_anyway and not discovery.show_deathtraps(), "and Show deathtraps anyway off")
	deathtraps.toggled.emit(true)
	await settle(1)
	var kept: Dictionary = store.load_profile(str(made["slug"]))
	check(DiscoveryOptions.enabled_in(kept) and DiscoveryOptions.of(kept) == {"deathtraps": true, "minimap": "everything", "secrets_early": true, "signs_early": true,
			"portal_signs": false, "door_names": "never"}, "each choice is kept in the profile: %s" % [kept.get("prefs", {})])
	check(registry.run(&"DiscoveryPolicy.of(map)") and not discovery.discovery_enabled(), "Map > Discovery mode switches the same mode")
	window.refresh()
	await settle(1)
	check(minimap.visible and minimap.show_all and deathtraps.disabled and DiscoveryOptions.of(app.profile)["minimap"] == "everything",
		"off, the whole map is drawn and the options are greyed, kept as chosen")
	window.close()
	app.queue_free()
	await settle(2)
