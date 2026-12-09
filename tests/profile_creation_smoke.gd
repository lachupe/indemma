# tier: fast
extends "res://tests/test_support.gd"

# Creating a profile (FEAT.9; ProfileScreen, ProfileStore.copy_groups()): the creation view's Discovery section, greyed
# under its master switch, and its start -- Defaults (the class's template), My profile (the settings of the profile
# played now) or Another profile (picked from a list) -- with the groups copied shown ticked, each uncheckable: aliases,
# bindings, variables, action bar cells, Discovery options, other settings. A new character's file names core; a group
# left unticked is not copied; the Core is never written; nothing
# observed of a character (experience floors) and no Log, Gag or Highlight rule goes with a copy; the edit view shows
# and saves Discovery's options. Everything is written under a throwaway folder in user://, removed again at the end.
#
#   ./run.sh --headless --script tests/profile_creation_smoke.gd

const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Screen = preload("res://src/runtime/hud/profile_screen.gd")

var failed: bool = false
var base: String = ""

func _initialize() -> void:
	call_deferred("run")

static func remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.include_hidden = true
	for child: String in directory.get_directories():
		remove_tree(path.path_join(child))
	for file: String in directory.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

func run() -> void:
	base = "user://profile-creation-smoke-%d" % OS.get_process_id()
	remove_tree(base)
	var rules: String = base.path_join("rules")
	var store := Store.new(base.path_join("profiles"), true)
	var races := Races.new()
	var core_text: String = "#alias core=say core\n#var pack=backpack\n"
	write(ConfigTree.core_path(rules), core_text)
	write(ConfigTree.character_path(rules, "Idwar"), "#include core\n#alias tt=tell $target $0\n#bind F5=kill $target\n#button Flee=f\n#var own=mine\n")
	write(rules.path_join("highlights.txt"), "You are thirsty. => red\n")
	var idwar: Dictionary = store.create({"name": "Idwar", "race": "elf", "side": "free", "class": "ranger", "mode": "explorer",
		"discovery": {"minimap": "everything", "signs_early": true}})
	idwar["prefs"]["view_mode"] = "first"
	idwar["friends"] = ["Lindir"]
	idwar["slots"] = {"Idwar": {"skills": ["track"], "migrated": ["Flee"]}}
	idwar["xp_floors"] = {"10": 1234}
	store.save_profile(idwar)
	var screen := Screen.new()
	root.add_child(screen)
	screen.bind(store, races)
	screen.rules_root = rules
	screen.active_slug = "idwar"
	var made: Array[Dictionary] = []
	screen.chosen.connect(func(profile: Dictionary) -> void: made.append(profile))

	# -- The creation view as it opens --
	screen.visible = true
	screen.show_creation()
	await process_frame
	var section: DiscoverySection = screen.discovery
	check(screen.start_choice() == Store.START_DEFAULTS and Screen.START_NAMES == PackedStringArray(["Defaults", "My profile", "Another profile"]),
		"a new profile starts from Defaults, of Defaults, My profile and Another profile")
	check(not section.enabled() and section.deathtraps.disabled and section.minimap.disabled and section.deathtraps.button_pressed
		and section.minimap.get_item_text(section.minimap.selected) == "Discovered rooms",
		"the Discovery section shows the defaults, greyed under Discovery mode off")
	section.mode.button_pressed = true
	check(not section.deathtraps.disabled and not section.signs_early.disabled, "Discovery mode on makes its options live")
	section.mode.button_pressed = false
	var names: Array[String] = []
	for group: String in screen.copies:
		names.append(screen.copies[group].text)
	check(names == ["Aliases", "Bindings", "Variables", "Action bar cells", "Discovery options", "Other settings"],
		"the groups copied: %s" % [names])
	check(screen.copies.values().all(func(box: CheckBox) -> bool: return box.button_pressed and box.disabled),
		"all ticked, and nothing to copy from Defaults")
	check(not names.any(func(text: String) -> bool: return text.contains("Log") or text.contains("Gag") or text.contains("Highlight")),
		"Log, Gag and Highlight rules are never a group")

	# -- Drawn: the whole creation form stands at 1280x1040 without a scroll (the user, 2026-12-04, FIX.857 point 4:
	# Discovery beside the stage, under Body) --
	root.size = Vector2i(1280, 1040)
	await process_frame
	await process_frame
	var fitted: FittedScroll = null
	for found: Node in screen.find_children("*", "ScrollContainer", true, false):
		if found is FittedScroll and (found as FittedScroll).is_visible_in_tree():
			fitted = found as FittedScroll
	check(fitted != null, "the creation view scrolls in a FittedScroll")
	if fitted != null:
		fitted.fit()
		await process_frame
		var wanted: float = fitted.body.get_combined_minimum_size().y
		check(wanted <= fitted.custom_minimum_size.y + 0.5 and not fitted.get_v_scroll_bar().visible,
			"the creation form needs no scroll at 1280x1040: %s tall, %s of room" % [wanted, fitted.custom_minimum_size.y])
		check(section.get_global_rect().position.x > screen.preview.get_global_rect().end.x
			and section.get_global_rect().position.y < screen.preview.get_global_rect().end.y,
			"the Discovery section stands beside the stage")

	# -- Body and portrait, one choice (FEAT.110 review, 2026-10-25): choosing either one sets the other --
	var linked_bodies: Array[int] = []
	for at: int in screen.bodies.size():
		# Only the bodies whose portrait the character may wear (a man's portrait is offered to a man only).
		var portrait: Dictionary = screen.avatar_picker.catalogue.entry(screen.avatar_picker.catalogue.for_body(screen.bodies[at], screen.values()))
		if not portrait.is_empty() and screen.avatar_picker.catalogue.compatible(portrait, screen.values()):
			linked_bodies.append(at)
	check(not linked_bodies.is_empty(), "the first race offers a body with a portrait")
	if not linked_bodies.is_empty():
		screen.body_index = linked_bodies[-1]
		screen.show_body()
		var own: String = screen.avatar_picker.catalogue.for_body(screen.chosen_body(), screen.values())
		check(screen.avatar_picker.selected_id == own, "choosing a body selects its portrait")
		if linked_bodies.size() > 1:
			var first: String = screen.avatar_picker.catalogue.for_body(screen.bodies[linked_bodies[0]], screen.values())
			screen.avatar_picker.choose(first)
			check(screen.body_index == linked_bodies[0], "choosing a portrait selects its body")
	check(not screen.avatar_picker._filter.visible, "class filtering of portraits is hidden for now")

	# -- Defaults --
	screen.name_field.text = "Plain"
	screen.validate()
	screen.create_profile()
	var plain: Dictionary = store.load_profile("plain")
	check(made.size() == 1 and not plain.is_empty() and str(plain["mode"]) == "cartographer" and not plain.has("friends")
		and DiscoveryOptions.of(plain) == DiscoveryOptions.DEFAULTS and not (plain["prefs"] as Dictionary).has("view_mode"),
		"Defaults: the shipped profile, nothing copied: %s" % [plain])
	var plain_class: String = str(plain["class"])
	check(read(ConfigTree.character_path(rules, "Plain")) == "#include core\n" + read(ConfigTree.template_path(plain_class)),
		"and the character's file is #include core and its class's template, where it has one ('%s')" % plain_class)

	# -- Another profile, one group unticked --
	screen.visible = true
	screen.show_creation()
	screen.start_from.select(Screen.STARTS.find(Store.START_OTHER))
	screen.start_from.item_selected.emit(screen.start_from.selected)
	check(screen.other_profile.visible and screen.other_profile.get_item_text(screen.other_profile.selected) in ["Idwar", "Plain"],
		"Another profile lists the profiles kept")
	var index: int = screen._other_slugs.find("idwar")
	screen.other_profile.select(index)
	screen.other_profile.item_selected.emit(index)
	check(section.enabled() and section.minimap.get_item_text(section.minimap.selected) == "Everything" and section.signs_early.button_pressed,
		"its Discovery options fill the section")
	check(screen.copies.values().all(func(box: CheckBox) -> bool: return box.button_pressed and not box.disabled)
		and screen.copy_knowledge.visible and not screen.copy_knowledge.button_pressed, "every group ticked and live; map knowledge offered, off")
	screen.copies[Store.GROUP_VARIABLES].button_pressed = false
	screen.name_field.text = "Gorbag"
	screen.validate()
	screen.create_profile()
	var gorbag: Dictionary = store.load_profile("gorbag")
	check(made.size() == 2 and DiscoveryOptions.enabled_in(gorbag) and DiscoveryOptions.of(gorbag)["minimap"] == "everything",
		"Discovery options copied: %s" % [gorbag.get("prefs", {})])
	check(str(gorbag["prefs"]["view_mode"]) == "first" and gorbag.get("friends", []) == ["Lindir"], "other settings copied")
	check(gorbag.get("slots", {}) == {"Gorbag": {"skills": ["track"], "migrated": ["Flee"]}}, "the action bar's cells, for the new character: %s" % [gorbag.get("slots")])
	check(not gorbag.has("xp_floors"), "nothing observed of Idwar goes with it")
	var gorbag_file: String = read(ConfigTree.character_path(rules, "Gorbag"))
	check(gorbag_file.begins_with("#include core\n") and gorbag_file.contains("tt=") and gorbag_file.contains("Flee") and gorbag_file.contains("F5"),
		"Idwar's aliases, keys and buttons are Gorbag's to begin with: %s" % gorbag_file)
	check(not gorbag_file.contains("#var "), "an unticked group is not copied")
	check(read(rules.path_join("highlights.txt")) == "You are thirsty. => red\n" and not gorbag_file.contains("thirsty"),
		"the Highlight list stays the user's, one for all")

	# -- My profile --
	screen.visible = true
	screen.show_creation()
	screen.start_from.select(Screen.STARTS.find(Store.START_MINE))
	screen.start_from.item_selected.emit(screen.start_from.selected)
	check(not screen.other_profile.visible and screen.start_note.text.contains("Idwar") and section.enabled(),
		"My profile: the Core's rules and the settings of the profile played now, said in one line: '%s'" % screen.start_note.text)
	screen.copies[Store.GROUP_DISCOVERY].button_pressed = false
	check(not section.enabled() and DiscoveryOptions.merged(DiscoveryOptions.DEFAULTS, section.values()) == DiscoveryOptions.DEFAULTS,
		"Discovery options unticked: the section shows the defaults again")
	screen.name_field.text = "Mine"
	screen.validate()
	screen.create_profile()
	var mine: Dictionary = store.load_profile("mine")
	var tree := ConfigTree.new(rules)
	var played := CommandEngine.new()
	played.tree = tree
	played.core = tree.read_core()
	played.character = tree.read_character("Mine")
	check(read(ConfigTree.character_path(rules, "Mine")).begins_with("#include core\n") and played.has_alias("core"),
		"the Core's aliases and variables are the new character's, by its #include core")
	check(read(ConfigTree.core_path(rules)) == core_text, "the Core itself is left as it was")
	check(not DiscoveryOptions.enabled_in(mine) and str(mine["prefs"]["view_mode"]) == "first", "settings from Idwar, Discovery as shipped")

	# Made through the dialog from an unticked group, the class's file for it is left out.
	screen.visible = true
	screen.show_creation()
	screen.start_from.select(Screen.STARTS.find(Store.START_OTHER))
	screen.start_from.item_selected.emit(screen.start_from.selected)
	# The list is ordered by last played, and the profiles made above changed it: look Idwar up again.
	for row: int in screen.other_profile.item_count:
		if screen.other_profile.get_item_text(row).begins_with("Idwar"):
			index = row
	screen.other_profile.select(index)
	screen.other_profile.item_selected.emit(index)
	screen.copies[Store.GROUP_ACTION_BAR].button_pressed = false
	screen.pick("class", "mage")
	screen.name_field.text = "Gandalf"
	screen.validate()
	screen.create_profile()
	var gandalf_file: String = read(ConfigTree.character_path(rules, "Gandalf"))
	check(not gandalf_file.contains("#button ") and gandalf_file.contains("F5") and not gandalf_file.contains("magic missile"),
		"copying from another profile: its own lines, without the unticked group and without the class template: %s" % gandalf_file)

	# -- The edit view --
	screen.show_picker()
	screen.list.select(screen._slugs.find("plain"))
	screen.edit_selected()
	check(not screen.start_from.visible and not section.enabled(), "editing shows Plain's Discovery and no start")
	section.mode.button_pressed = true
	section.secrets_early.button_pressed = true
	screen.visible = true
	screen.create_profile()
	plain = store.load_profile("plain")
	check(DiscoveryOptions.enabled_in(plain) and bool(DiscoveryOptions.of(plain)["secrets_early"]), "and saves what is changed there: %s" % [plain.get("prefs")])

	# -- The preview's poses and turn (FEAT.436 slice 7b) --
	screen.visible = true
	screen.show_creation()
	check(screen.pose_row.get_child_count() == screen.POSES.size(), "a button for each of the preview's poses")
	screen.pose_clicked("Sit")
	check(screen.preview_pose == "Sit" and (screen.preview_body == null or screen.preview_body.target() == "sit"),
		"the Sit button seats the preview figure")
	var sit: Button = screen.pose_row.get_node("Sit")
	var stand: Button = screen.pose_row.get_node("Stand")
	check(sit.toggle_mode and sit.button_pressed and not stand.button_pressed, "the pose shown is the pressed one (FIX.776 P4)")
	check(screen.body_label.text.begins_with("Body ") or screen.body_label.text == "No body installed",
		"the body row counts bodies, no file name: %s" % screen.body_label.text)
	screen.pose_clicked("Rest")
	check(screen.preview_body == null or screen.preview_body.target() == "rest", "the Rest button rests it")
	screen.pose_clicked("Stand")
	check(screen.preview_body == null or screen.preview_body.target() == "idle", "the Stand button stands it up")
	var turned: float = screen.preview_turn
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(40.0, 0.0)
	screen.preview_input(drag)
	check(not is_equal_approx(screen.preview_turn, turned)
		and (screen.preview_body == null or is_equal_approx(screen.preview_body.rotation.y, screen.preview_turn)),
		"a drag across the stage turns the figure")
	var held: String = screen.preview_pose
	screen.cycle_pose()
	check(screen.preview_pose == held, "the slow cycle waits while the player has just touched the preview")
	screen.touched_at = -1000.0
	screen.cycle_pose()
	check(screen.preview_body == null or screen.preview_pose == screen.CYCLE[screen.cycle_step], "and steps on once left alone")
	check((screen.pose_row.get_node(screen.preview_pose) as Button).button_pressed, "the cycle presses the pose it shows")

	screen.queue_free()
	await process_frame
	IoQueue.settle()
	remove_tree(base)
	if not failed:
		print("PASS: a profile is created from Defaults, My profile or another, with the groups ticked and uncheckable, Discovery's section greyed under its switch, Log/Gag/Highlight never copied")
	end_test(1 if failed else 0)
