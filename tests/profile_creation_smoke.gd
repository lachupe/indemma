# tier: fast
extends "res://tests/test_support.gd"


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

func queued_copy() -> void:
	var profiles: String = base.path_join("queued")
	var store := Store.new(profiles)
	var installed: bool = IoQueue.shared() == null
	var queue: IoQueue = IoQueue.install(root)
	await process_frame
	var gate := Semaphore.new()
	var hold: IoJob = IoQueue.run(func() -> int:
		var deadline: int = Time.get_ticks_msec() + 5000
		while not gate.try_wait():
			if Time.get_ticks_msec() >= deadline:
				return ERR_TIMEOUT
			OS.delay_msec(1)
		return OK)
	store.create({"name": "First"})
	var saved := ProfileKnowledge.new()
	saved.record_zone("queued", true)
	IoQueue.replace(store.folder("first").path_join(ProfileKnowledge.FILE), JSON.stringify(saved.data))
	saved.free()
	var reopened := Store.new(profiles)
	var last: String = reopened.last_slug()
	var copied: Dictionary = reopened.create_offline({"name": "Second"}, "first", [], true)
	gate.post()
	check(hold.wait_to_finish() == OK, "profile reads did not stall behind the writer")
	queue.flush_and_wait()
	if installed:
		queue.close()
		queue.queue_free()
	check(last == "first", "a pending first index keeps the last profile when reopened")
	var read_back := ProfileKnowledge.new()
	read_back.open(reopened.folder(str(copied.get("slug", ""))), false)
	check(not copied.is_empty() and read_back.zone_found("queued"), "the offline copy includes queued knowledge")
	read_back.free()

func run() -> void:
	base = "user://profile-creation-smoke-%d" % OS.get_process_id()
	remove_tree(base)
	var rules: String = base.path_join("rules")
	var store := Store.new(base.path_join("profiles"), true)
	var races := Races.new()
	var core_text: String = "#alias core=say core\n#var pack=backpack\n"
	write(ConfigTree.core_path(rules), core_text)
	write(ConfigTree.character_path(rules, "Idwar"), "#include core\n#alias tt=tell $target $0\n#bind F5=kill $target\n#button Flee=f\n#var own=mine\n#action >hail ^You hail=say hail\n#gag ^Rain falls\n#level tells=7\n#event >enter room=look\n#quick -room 12 Rest=rest\n")
	write(rules.path_join("highlights.txt"), "You are thirsty. => red\n")
	var idwar: Dictionary = store.create({"name": "Idwar", "race": "elf", "side": "free", "class": "ranger", "mode": "explorer",
		"discovery": {"minimap": "everything", "signs_early": true}})
	idwar["prefs"]["view_mode"] = "first"
	idwar["group_view"] = {"core_places": 2}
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

	screen.visible = true
	screen.show_creation()
	await process_frame
	var section: DiscoverySection = screen.discovery
	check(screen.start_choice() == Store.START_TEMPLATES and Screen.STARTS == PackedStringArray([Store.START_TEMPLATES, Store.START_OTHER, Store.START_IMPORT])
		and Screen.START_NAMES.size() == Screen.STARTS.size(),
		"a new profile imports from the built-in templates by default, or from another profile, nothing else")
	check(not section.enabled() and section.deathtraps.disabled and section.minimap.disabled and section.deathtraps.button_pressed
		and section.minimap.get_item_text(section.minimap.selected) == DiscoveryOptions.MINIMAP_NAMES[DiscoveryOptions.MINIMAP_MODES.find(DiscoveryOptions.MINIMAP_DISCOVERED)],
		"the Discovery section shows the defaults, greyed under Discovery mode off")
	section.mode.button_pressed = true
	check(not section.deathtraps.disabled and not section.signs_early.disabled, "Discovery mode on makes its options live")
	section.mode.button_pressed = false
	var names: Array[String] = []
	for group: String in screen.copies:
		names.append(screen.copies[group].text)
	check(names == ["Aliases", "Bindings", "Variables", "Action bar cells", "Discovery options", "Other settings"],
		"the groups copied: %s" % [names])
	check(screen.copies.values().all(func(box: CheckBox) -> bool: return box.button_pressed and not box.disabled),
		"all ticked and live")
	check(not names.any(func(text: String) -> bool: return text.contains("Log") or text.contains("Gag") or text.contains("Highlight")),
		"Log, Gag and Highlight rules are never a group")

	var cards: Array[String] = screen.avatar_picker.card_ids()
	check(not cards.is_empty() and screen.chosen_body() == str(screen.avatar_picker.catalogue.entry(cards[0]).get("body", "")),
		"the first race offers portraits, and the body is the first one's")
	if not cards.is_empty():
		screen.avatar_picker.choose(cards[-1])
		check(screen.chosen_body() == str(screen.avatar_picker.catalogue.entry(cards[-1]).get("body", "")), "choosing a portrait selects its body")
	check(not screen.avatar_picker._filter.visible, "class filtering of portraits is hidden for now")

	screen.name_field.text = "Plain"
	screen.validate()
	screen.create_profile()
	var plain: Dictionary = store.load_profile("plain")
	check(made.size() == 1 and not plain.is_empty() and str(plain["mode"]) == "cartographer" and not plain.has("group_view")
		and DiscoveryOptions.of(plain) == DiscoveryOptions.DEFAULTS and not (plain["prefs"] as Dictionary).has("view_mode"),
		"Built-in templates: the shipped profile, no other profile copied: %s" % [plain])
	var plain_class: String = str(plain["class"])
	check(read(ConfigTree.character_path(rules, "Plain")) == "#include core\n" + read(ConfigTree.template_path(plain_class)),
		"and the character's file is #include core and its class's template, where it has one ('%s')" % plain_class)

	screen.visible = true
	screen.show_creation()
	screen.start_from.select(Screen.STARTS.find(Store.START_OTHER))
	screen.start_from.item_selected.emit(screen.start_from.selected)
	check(screen.other_profile.visible and screen.other_profile.get_item_text(screen.other_profile.selected) in ["Idwar", "Plain"],
		"Another profile lists the profiles kept")
	var index: int = screen._other_slugs.find("idwar")
	screen.other_profile.select(index)
	screen.other_profile.item_selected.emit(index)
	check(section.enabled() and section.minimap.get_item_text(section.minimap.selected) == DiscoveryOptions.MINIMAP_NAMES[DiscoveryOptions.MINIMAP_MODES.find(DiscoveryOptions.MINIMAP_EVERYTHING)] and section.signs_early.button_pressed,
		"its Discovery options fill the section")
	check(screen.copies.values().all(func(box: CheckBox) -> bool: return box.button_pressed and not box.disabled)
		and screen.copy_knowledge.visible and not screen.copy_knowledge.button_pressed, "every group ticked and live; map knowledge offered, off")
	screen.copies[Store.GROUP_VARIABLES].button_pressed = false
	screen.name_field.text = "Gorbag"
	screen.copy_knowledge.button_pressed = true
	screen.validate()
	var knowledge_file: String = store.folder("idwar").path_join(ProfileKnowledge.FILE)
	write(knowledge_file, "broken")
	screen.create_profile()
	check(screen.visible and not screen.problem.text.is_empty() and made.size() == 1
		and store.row("gorbag").is_empty() and store.last_slug() == "plain"
		and not DirAccess.dir_exists_absolute(store.folder("gorbag"))
		and not FileAccess.file_exists(ConfigTree.character_path(rules, "Gorbag")),
		"a failed copy reports the problem without choosing or registering the new character")
	DirAccess.remove_absolute(knowledge_file)
	var live := ProfileKnowledge.new()
	live.open(store.folder("idwar"), true)
	store.live_knowledge = live
	live.record_zone("earlier", true)
	live.save_in_background()
	live.record_zone("latest", true)
	screen.create_profile()
	var copied := ProfileKnowledge.new()
	copied.open(store.folder("gorbag"), false)
	check(copied.zone_found("earlier") and copied.zone_found("latest"), "retry copies changes made during a save")
	copied.free()
	live.flush()
	store.live_knowledge = null
	live.free()
	var gorbag: Dictionary = store.load_profile("gorbag")
	check(made.size() == 2 and DiscoveryOptions.enabled_in(gorbag) and DiscoveryOptions.of(gorbag)["minimap"] == "everything",
		"Discovery options copied: %s" % [gorbag.get("prefs", {})])
	check(str(gorbag["prefs"]["view_mode"]) == "first" and gorbag.get("group_view", {}) == {"core_places": 2}, "other settings copied")
	check(gorbag.get("slots", {}) == {"Gorbag": {"skills": ["track"], "migrated": ["Flee"]}}, "the action bar's cells, for the new character: %s" % [gorbag.get("slots")])
	check(not gorbag.has("xp_floors"), "nothing observed of Idwar goes with it")
	var gorbag_file: String = read(ConfigTree.character_path(rules, "Gorbag"))
	check(gorbag_file.begins_with("#include core\n") and gorbag_file.contains("tt=") and gorbag_file.contains("Flee") and gorbag_file.contains("F5"),
		"Idwar's aliases, keys and buttons are Gorbag's to begin with: %s" % gorbag_file)
	check(not gorbag_file.contains("#var "), "an unticked group is not copied")
	for line: String in ["#action >hail", "#gag ^Rain falls", "#level tells=7", "#event >enter room=look", "#quick -room 12 Rest=rest"]:
		check(gorbag_file.contains(line), "a kind with no box to tick comes too, '%s': %s" % [line, gorbag_file])
	check(read(rules.path_join("highlights.txt")) == "You are thirsty. => red\n" and not gorbag_file.contains("thirsty"),
		"the Highlight list stays the user's, one for all")
	check(read(ConfigTree.core_path(rules)) == core_text, "the Core itself is left as it was")

	screen.visible = true
	screen.show_creation()
	screen.start_from.select(Screen.STARTS.find(Store.START_OTHER))
	screen.start_from.item_selected.emit(screen.start_from.selected)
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

	screen.show_picker()
	screen.list.select(screen.slugs.find("plain"))
	screen.edit_selected()
	check(not screen.start_from.visible and not section.enabled(), "editing shows Plain's Discovery and no start")
	section.mode.button_pressed = true
	section.secrets_early.button_pressed = true
	screen.visible = true
	screen.create_profile()
	plain = store.load_profile("plain")
	check(DiscoveryOptions.enabled_in(plain) and bool(DiscoveryOptions.of(plain)["secrets_early"]), "and saves what is changed there: %s" % [plain.get("prefs")])

	screen.visible = true
	screen.show_creation()
	check(screen.pose_row.get_child_count() == screen.POSES.size(), "a button for each of the preview's poses")
	screen.pose_clicked("Sit")
	check(await await_frames_until(func() -> bool: return not screen.preview_viewport.waiting(), 60.0), "the preview ends its work")
	check(screen.preview_pose == "Sit" and (screen.preview_body == null or screen.preview_body.target() == "sit"),
		"the Sit button seats the preview figure, also one still being made")
	check(screen.preview_body != null or not ResourceLoader.exists(screen.chosen_body()), "an installed body stands in the preview")
	var sit: Button = screen.pose_row.get_node("Sit")
	var stand: Button = screen.pose_row.get_node("Stand")
	check(sit.toggle_mode and sit.button_pressed and not stand.button_pressed, "the pose shown is the pressed one (FIX.776 P4)")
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
	IoQueue.flush_shared()
	await queued_copy()
	remove_tree(base)
	if not failed:
		print("PASS: a profile is created from the built-in templates or another profile, with the groups ticked and uncheckable, Discovery's section greyed under its switch, Log/Gag/Highlight never copied")
	end_test(1 if failed else 0)
