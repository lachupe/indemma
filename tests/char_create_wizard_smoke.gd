# tier: fast
extends "res://tests/test_support.gd"

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

const ALLEGIANCE_PART_1: String = "\n\u001b[1mChoose Your Allegiance\u001b[0m\n" \
	+ "MUME takes place in the late Third Age.\n\n (1) Free Peoples of the West\n"
const ALLEGIANCE_PART_2: String = " (2) Minions of Sauron\n (3) Renegade Zaugurz Orcs\n\n" \
	+ "Which side will you fight for?\n\nPick a number, \"back\", \"?\"> "
const RACE_TEXT: String = "\nChoose Your Race\nPick a race.\n\n" \
	+ " (1) Man\n (2) Dwarf\n (3) Elf\n (4) Half-elf\n (5) Hobbit\n\nWhich race will you be?, \"back\", \"?\"> "
const SUBRACE_TEXT: String = "\nChoose Your Subrace\nA tough and sturdy people.\n\n" \
	+ " (1) Longbeard\n (2) Firebeard\n (3) Broadbeam\n\nWhich subrace will you be?, \"back\", \"?\"> "
const SUBRACE_CONFIRM_TEXT: String = "\nFirebeard\nFirebeards are master weaponsmiths.\n\n" \
	+ "You will be a Firebeard.\n\n (1) Continue\n (2) Back\n\nSelect an option> "
const HOMETOWN_TEXT: String = "\nChoose Your Hometown\nChoose where your character was born.\n\n" \
	+ " (1) Bree\n (2) Fornost\n (3) The Blue Mountains\n\nWhere is your hometown?, \"back\", \"?\"> "
const SEX_TEXT: String = "\nChoose Your Sex\nMale or female.\n\n (1) Male\n (2) Female\n\nWhat is your sex?, \"back\", \"?\"> "
const ALIGNMENT_TEXT: String = "\nChoose Your Alignment\nBasic attitude.\n\n" \
	+ " (1) Benevolent\n (2) Well-meaning\n (3) Undecided\n (4) Decadent\n (5) Corrupt\n\nWhat is your alignment?, \"back\", \"?\"> "
const ARCHETYPE_TEXT: String = "\nChoose Your Archetype\nWhat kind of warrior?\n\n" \
	+ " (1) A warrior relying on agility\n (2) A balanced kind of warrior\n (3) A ranger\n (4) A particulary tough warrior\n\n" \
	+ " (5) A master of heavy weapons\n (6) An axe-master\n (7) A sword-wielder\n\nOption, \"back\"> "
const TRAIT_TEXT: String = "\nBeside being particularly tough, what of the following traits suits you most?\n\n" \
	+ " (1) Agile\n (2) Observant\n (3) Strong-willed\n\nOption, \"back\"> "
const STATS_REVIEW_1: String = "\nChoose Your Stats\nReview your statistics.\n\n" \
	+ "Str:19 Int: 9 Wis:10 Dex:12 Con:19 Wil:17 Per:10\n\n (1) Continue\n (2) Edit\n (3) Back\n\n" \
	+ "Will you use these stats?, \"back\", \"?\"> "
const STATS_INVALID: String = "\nInvalid selection.\n\nChoose Your Stats\nReview your statistics.\n\n" \
	+ "Str:19 Int: 9 Wis:10 Dex:12 Con:19 Wil:17 Per:10\n\n (1) Continue\n (2) Edit\n (3) Back\n\n" \
	+ "Will you use these stats?, \"back\", \"?\"> "
const STATS_EDIT_START: String = "\nStr:19 Int: 9 Wis:10 Dex:12 Con:19 Wil:17 Per:10\n1 point left\n\n" \
	+ "Enter ability, \"R\" (reset), \"Q\" (done), \"?\"> "
const STATS_RANGE_STR: String = "\nChoose a value between 9 and 19 for your strength.\n\n" \
	+ "Enter value, \"R\" (reset), \"Q\" (done), \"?\"> "
const STATS_AFTER_STR: String = "\nStr:18* Int: 9* Wis:10* Dex:12* Con:19 Wil:17* Per:10*\n11 points left\n\n" \
	+ "Enter ability, \"R\" (reset), \"Q\" (done), \"?\"> "
const STATS_AFTER_WIL: String = "\nStr:18* Int: 9* Wis:10* Dex:12* Con:19 Wil:16* Per:10*\n19 points left\n\n" \
	+ "Enter ability, \"R\" (reset), \"Q\" (done), \"?\"> "
const STATS_REVIEW_2: String = "\nChoose Your Stats\nReview your statistics.\n\n" \
	+ "Str:18 Int: 9 Wis:10 Dex:12 Con:19 Wil:16 Per:10\n\n (1) Continue\n (2) Edit\n (3) Back\n\n" \
	+ "Will you use these stats?, \"back\", \"?\"> "
const PHYSIQUE_TEXT: String = "\nChoose Your Physique\nStout for your kind.\n\n" \
	+ " (1) Continue\n (2) Reroll\n\nDoes this describe you?, \"back\", \"?\"> "
const ENCODING_TEXT: String = "\nChoose Your Text Encoding\nSelect text encoding:\n\n" \
	+ " (1) Latin-1  Eä\n (2) UTF-8    EÃ¤\n (3) ASCII    Ea\n\nText encoding, \"back\", \"?\"> "
const NAME_TEXT: String = "\nChoose Your Name\nPick a role-play name.\n\nHere are some suggestions:\n\n" \
	+ " (1) Keldórinn\n (2) Branâld\n (3) Dornádír\n\n (4) Generate more suggestions\n\nEnter your name, \"back\", \"?\"> "
const CONFIRM_GROMBALD: String = "\nYour Character\n" \
	+ "--------------------------------------------------------------------------------\n" \
	+ "Name:           Grombald\nSex:            Male\nPhysique:       Stout\nHometown:       The Blue Mountains\n" \
	+ "Alignment:      Benevolent\nAllegiance:     Free Peoples\nRace:           Firebeard Dwarf\nDifficulty:     Normal\n" \
	+ "--------------------------------------------------------------------------------\n\n" \
	+ "Are you happy with your character? Once created, these choices are permanent.\n\n" \
	+ " (1) Create Grombald the Dwarf\n (2) Back\n\nCreate character, \"back\", \"?\"> "
const CONFIRM_ACCENTED: String = "\nYour Character\n" \
	+ "--------------------------------------------------------------------------------\n" \
	+ "Name:           Keldórinn\nSex:            Male\nPhysique:       Stout\nHometown:       The Blue Mountains\n" \
	+ "Alignment:      Benevolent\nAllegiance:     Free Peoples\nRace:           Firebeard Dwarf\nDifficulty:     Normal\n" \
	+ "--------------------------------------------------------------------------------\n\n" \
	+ "Are you happy with your character? Once created, these choices are permanent.\n\n" \
	+ " (1) Create Keldórinn the Dwarf\n (2) Back\n\nCreate character, \"back\", \"?\"> "

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func feed_mud(text: String, go_ahead: bool = true) -> void:
	link.terminal_output.emit(text, "mud", go_ahead)
	await settle(2)

func account_prompt() -> void:
	link.feed([[Protocol.MMAPPER_ACCOUNT_REPLY, {"kind": "prompt", "text": "Account>"}]])
	await settle(2)

func run() -> void:
	root.size = Vector2i(1280, 720)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new("user://char_create_wizard_smoke_nowhere", false)
	var table: ProfileRaces = app.race_table
	check(CharCreateParser.parse_race_line("Firebeard Dwarf", table) == {"race": "Dwarf", "subrace": "Firebeard"}, "parse Firebeard Dwarf")
	check(CharCreateParser.parse_race_line("Eriadorian Man", table) == {"race": "Man", "subrace": "Eriadorian"}, "parse Eriadorian Man")
	check(CharCreateParser.parse_race_line("Half-elf", table) == {"race": "Half-elf", "subrace": ""}, "parse Half-elf")
	check(CharCreateParser.parse_race_line("Black Númenórean", table) == {"race": "Black Númenórean", "subrace": ""}, "parse Black Númenórean")
	check(CharCreateParser.parse_race_line("Black Númenórean Man", table) == {"race": "Black Númenórean", "subrace": ""}, "parse Black Númenórean Man")
	check(CharCreateParser.parse_race_line("Cave Troll", table) == {"race": "Troll", "subrace": "Cave"}, "parse Cave Troll")
	check(CharCreateParser.parse_race_line("Tarkhnarb Orc", table) == {"race": "Orc", "subrace": "Tarkhnarb"}, "parse Tarkhnarb Orc")
	check(CharCreateParser.parse_race_line("Firebeard Dwarf", null) == {"race": "Dwarf", "subrace": "Firebeard"}, "null table splits race")
	check(CharCreateParser.parse_race_line("Black Númenórean", null) == {"race": "Black Númenórean", "subrace": ""}, "null table keeps Black Númenórean")
	check(CharCreateParser.parse_race_line("Black Númenórean Man", null) == {"race": "Black Númenórean", "subrace": ""}, "null table keeps Black Númenórean Man")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
	]}]])
	await settle(3)
	var screen: Control = app.account_screen
	var wizard: CharCreateWizard = screen.get("create_wizard")
	check(screen.get("race_table") == table, "account screen receives race_table after start_profiles")
	await _test_full_creation(screen, wizard)
	await _test_accented_creation(screen, wizard)
	await _test_abort_and_raw(screen, wizard)
	await _test_failure_guards_and_folding(screen, wizard)
	end_test(0)

func _option(wizard: CharCreateWizard, key: String) -> Button:
	return wizard.options_box.find_child("Option_" + key, false, false) as Button

func _test_full_creation(screen: Control, wizard: CharCreateWizard) -> void:
	link.sent.clear()
	(screen.get("create_button") as Button).pressed.emit()
	await settle(2)
	check(link.sent == ["create"], "Create character sends bare create: %s" % [link.sent])
	check(wizard.visible and wizard.mume_pane.visible and wizard.output_view.visible and wizard.raw_input.visible, "wizard and MUME pane are visible")
	check(not (screen.get("list_page") as Control).visible, "roster list hides during creation")
	await feed_mud(ALLEGIANCE_PART_1, false)
	check(wizard.options_box.get_child_count() == 0, "incomplete chunk waits for prompt")
	await feed_mud(ALLEGIANCE_PART_2, false)
	check(wizard.step_title.text == "Choose Your Allegiance" and wizard.options_box.get_child_count() == 3, "prompt parsed without go_ahead")
	check(not wizard.output_view.get_parsed_text().contains("\u001b"), "ANSI stripped in output view")
	wizard.raw_input.text = "4"
	wizard.raw_input.text_submitted.emit("4")
	await feed_mud("\nInvalid input.\n\nPick a number, \"back\", \"?\"> ")
	check(wizard.error_label.visible and wizard.error_label.text == "Invalid input." and wizard.options_box.get_child_count() == 3, "invalid input preserves options")
	_option(wizard, "1").pressed.emit()
	await feed_mud(RACE_TEXT)
	check(wizard.options_box.get_child_count() == 5 and wizard.step_title.text == "Choose Your Race", "race step has 5 options")
	_option(wizard, "2").pressed.emit()
	await feed_mud(SUBRACE_TEXT)
	check(wizard.options_box.get_child_count() == 3, "subrace step has 3 options")
	_option(wizard, "2").pressed.emit()
	await feed_mud(SUBRACE_CONFIRM_TEXT)
	check(wizard.step_title.text == "Firebeard" and not wizard.back_step_button.disabled, "subrace confirm allows back")
	check(_option(wizard, "1").theme_type_variation == UiTheme.PRIMARY_VARIATION, "Continue option is primary")
	_option(wizard, "1").pressed.emit()
	await feed_mud(HOMETOWN_TEXT)
	_option(wizard, "3").pressed.emit()
	await feed_mud(SEX_TEXT)
	_option(wizard, "1").pressed.emit()
	await feed_mud(ALIGNMENT_TEXT)
	_option(wizard, "1").pressed.emit()
	await feed_mud(ARCHETYPE_TEXT)
	check(wizard.options_box.get_child_count() == 7, "archetype step has 7 options")
	_option(wizard, "4").pressed.emit()
	await feed_mud(TRAIT_TEXT)
	check(wizard.options_box.get_child_count() == 3, "trait step has 3 options")
	_option(wizard, "3").pressed.emit()
	await feed_mud(STATS_REVIEW_1)
	wizard.raw_input.text = "str "
	wizard.raw_send.pressed.emit()
	await feed_mud(STATS_INVALID)
	check(wizard.error_label.visible and wizard.error_label.text == "Invalid selection.", "invalid selection displayed")
	_option(wizard, "2").pressed.emit()
	await feed_mud(STATS_EDIT_START)
	check(wizard.stats_box.visible and wizard.points_label.text == "1 point left", "stats edit box visible with points")
	var str_chip: Button = wizard.stats_chips.find_child("Stat_str", false, false) as Button
	check(str_chip != null, "Stat_str chip present")
	str_chip.pressed.emit()
	await settle(1)
	check(wizard.raw_input.text == "str ", "stat chip prefills raw_input: '%s'" % wizard.raw_input.text)
	wizard.raw_input.text_submitted.emit("str")
	await feed_mud(STATS_RANGE_STR)
	check(wizard.range_label.visible and "between 9 and 19" in wizard.range_label.text, "range hint shown")
	check(wizard.stats_chips.get_child_count() == 7, "stat chips remain visible during range prompt")
	wizard.raw_input.text_submitted.emit("str 18")
	await feed_mud(STATS_AFTER_STR)
	str_chip = wizard.stats_chips.find_child("Stat_str", false, false) as Button
	check(str_chip != null and str_chip.text == "Str:18*" and wizard.points_label.text == "11 points left", "updated Str chip and points")
	check(not wizard.range_label.visible, "range hint cleared after value update")
	wizard.raw_input.text_submitted.emit("wil 16")
	await feed_mud(STATS_AFTER_WIL)
	check(wizard.points_label.text == "19 points left", "wil updated points")
	wizard.done_stats_button.pressed.emit()
	check(link.sent.back() == "Q", "Done button sends Q")
	await feed_mud(STATS_REVIEW_2)
	_option(wizard, "1").pressed.emit()
	await feed_mud(PHYSIQUE_TEXT)
	_option(wizard, "1").pressed.emit()
	await feed_mud(ENCODING_TEXT)
	check(StringName(wizard.parser.current_step().get("kind", &"")) == &"encoding" and wizard.options_box.get_child_count() == 3, "encoding step classified")
	_option(wizard, "1").pressed.emit()
	await feed_mud(NAME_TEXT)
	check(wizard.name_box.visible and wizard.options_box.get_child_count() == 4, "name step shows suggestions and custom input")
	wizard.name_input.text = "Grom2"
	wizard.name_input.text_changed.emit("Grom2")
	var sent_before: int = link.sent.size()
	wizard.name_send.pressed.emit()
	check(wizard.name_problem.visible and wizard.name_send.disabled and link.sent.size() == sent_before, "digit name rejected")
	wizard.name_input.text = "Targul"
	wizard.name_input.text_changed.emit("Targul")
	wizard.name_send.pressed.emit()
	check(link.sent.back() == "Targul", "valid custom name sent")
	await feed_mud("\nThat name is taken.\n\nEnter your name, \"back\", \"?\"> ")
	check(wizard.error_label.visible and wizard.error_label.text == "That name is taken." and wizard.options_box.get_child_count() == 4, "taken name error keeps suggestions")
	await feed_mud("\n<tag> [b]literal[/b]\n\nEnter your name, \"back\", \"?\"> ")
	check(wizard.output_view.get_parsed_text().contains("<tag> [b]literal[/b]"), "output view keeps literal angle and square brackets")
	wizard.name_input.text = "Grombald"
	wizard.name_input.text_changed.emit("Grombald")
	wizard.name_send.pressed.emit()
	await feed_mud(CONFIRM_GROMBALD)
	check(wizard.step_title.text == "Confirm Your Character" and wizard.summary_holder.visible
		and _option(wizard, "1").theme_type_variation == UiTheme.PRIMARY_VARIATION, "confirm step shows title, summary and primary Create")
	_option(wizard, "1").pressed.emit()
	check(wizard.parser.creation_submitted, "confirm option 1 marks creation_submitted")
	await feed_mud("\nName Rce Sub Lvl Logon Area Rent Delete Host\nGrombald dwa fir 00 new nowhere unknown 23 hrs host.example\nAccount> ")
	await account_prompt()
	check(not screen.get("creating") and link.sent.back() == "list", "creation completion hides wizard and sends list: %s" % [link.sent])
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
		{"name": "Grombald", "race": "dwa", "sub": "fir", "lvl": "00", "level": 0, "logon": "new", "area": "nowhere", "playing": false},
	]}]])
	await settle(4)
	var profile_screen: ProfileScreen = app.profile_screen
	check(str(screen.get("selected")) == "Grombald", "new character selected in refreshed roster")
	check(profile_screen != null and profile_screen.visible and profile_screen.for_character == "Grombald", "ProfileScreen opened for Grombald")
	check(ProfileScreen.current(profile_screen.race, profile_screen.race_ids) == "dwarf", "ProfileScreen race is dwarf")
	check(ProfileScreen.current(profile_screen.subrace, profile_screen.subrace_ids) == "firebeard", "ProfileScreen subrace is firebeard")
	check(ProfileScreen.current(profile_screen.sex, ProfileScreen.SEXES) == "male" and not profile_screen.first_login_open_sex, "ProfileScreen sex locked to male")
	check(profile_screen.first_login_open_class, "ProfileScreen leaves class open for level 00 character")
	link.sent.clear()
	profile_screen.create_button.pressed.emit()
	await settle(4)
	check(link.sent == ["play Grombald"], "Save & Enter World plays Grombald: %s" % [link.sent])
	check(str(app.profile.get("name", "")) == "Grombald" and str(app.profile.get("race", "")) == "dwarf"
		and str(app.profile.get("subrace", "")) == "firebeard" and str(app.profile.get("sex", "")) == "male", "saved profile holds created facts")

func _test_accented_creation(screen: Control, wizard: CharCreateWizard) -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	await settle(2)
	link.sent.clear()
	(screen.get("create_button") as Button).pressed.emit()
	await feed_mud(NAME_TEXT)
	_option(wizard, "1").pressed.emit()
	await feed_mud(CONFIRM_ACCENTED)
	_option(wizard, "1").pressed.emit()
	await feed_mud("\nAccount> ")
	await account_prompt()
	check(link.sent.back() == "list", "accented creation sends list")
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Keldórinn", "race": "dwa", "sub": "fir", "lvl": "00", "level": 0, "logon": "new", "area": "nowhere", "playing": false},
	]}]])
	await settle(4)
	var profile_screen: ProfileScreen = app.profile_screen
	check(profile_screen != null and profile_screen.visible and profile_screen.for_character == "Keldórinn", "ProfileScreen opened for Keldórinn")
	link.sent.clear()
	profile_screen.create_button.pressed.emit()
	await settle(4)
	check(link.sent == ["play Keldórinn"] and str(app.profile.get("name", "")) == "Keldórinn", "accented character saved and played")

func _test_abort_and_raw(screen: Control, wizard: CharCreateWizard) -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	await settle(2)
	link.sent.clear()
	(screen.get("create_button") as Button).pressed.emit()
	await feed_mud(ALLEGIANCE_PART_1 + ALLEGIANCE_PART_2)
	wizard.raw_input.grab_focus()
	wizard.raw_input.edit()
	await settle(1)
	check(bool(screen.call("typing")), "raw_input editing counts as typing")
	wizard.raw_input.text = ""
	wizard.raw_input.text_submitted.emit("")
	check(link.sent.back() == "", "empty raw_input submit sends empty line")
	await feed_mud("\nPress return again to stop creating a character.\n\nPick a number, \"back\", \"?\"> ")
	check(wizard.stop_button.text == "Confirm stop" and wizard.stop_button.theme_type_variation == UiTheme.DANGER_VARIATION, "stop button asks for confirm in danger style")
	var sent_before: int = link.sent.size()
	wizard.stop_button.pressed.emit()
	check(link.sent.slice(sent_before) == [""], "Confirm stop sends empty line")
	await feed_mud("\nPress return again to stop creating a character.\n\nPick a number, \"back\", \"?\"> ")
	var cancel_before: int = link.sent.size()
	wizard.request_cancel()
	check(link.sent.slice(cancel_before) == [""], "request_cancel after start sends empty line without recursion")
	await feed_mud("\nAccount> ")
	await account_prompt()
	check(screen.visible and not screen.get("creating") and not bool(screen.call("typing")), "abort returns to account screen and releases focus")
	check(not link.sent.slice(sent_before).has("list"), "abort does not trigger list refresh")

func _test_failure_guards_and_folding(screen: Control, wizard: CharCreateWizard) -> void:
	wizard.set_folded(true)
	check(wizard.step_scroll.custom_minimum_size.y == CharCreateWizard.FOLDED_MIN_HEIGHT
		and wizard.output_view.custom_minimum_size.y == CharCreateWizard.FOLDED_MIN_HEIGHT, "folded wizard reduces minimum heights")
	wizard.set_folded(false)
	check(wizard.step_scroll.custom_minimum_size.y == CharCreateWizard.OUTPUT_MIN_HEIGHT
		and wizard.output_view.custom_minimum_size.y == CharCreateWizard.OUTPUT_MIN_HEIGHT, "unfolded wizard restores minimum heights")
	var real_send: Callable = screen.get("send")
	screen.set("send", func(_line: String) -> bool: return false)
	screen.call("show_create")
	check(not bool(screen.get("creating")) and not wizard.visible, "failed create send reverts wizard closed")
	screen.set("send", real_send)
	link.sent.clear()
	screen.call("show_create")
	wizard.stop_button.pressed.emit()
	check(not bool(screen.get("creating")) and link.sent == ["create"], "stop before MUME output cancels locally without sending empty line: %s" % [link.sent])
	link.sent.clear()
	screen.call("show_create")
	wizard.request_cancel()
	check(not bool(screen.get("creating")) and link.sent == ["create"], "request_cancel before MUME output cancels locally: %s" % [link.sent])
	link.sent.clear()
	screen.call("show_create")
	await feed_mud(CONFIRM_GROMBALD)
	screen.set("send", func(_line: String) -> bool: return false)
	_option(wizard, "1").pressed.emit()
	check(not wizard.parser.creation_submitted, "failed confirm send does not mark creation_submitted")
	screen.set("send", real_send)
	await feed_mud("\nAccount> ")
	await account_prompt()
	check(not bool(screen.get("creating")) and link.sent == ["create"], "abort after failed confirm does not refresh list: %s" % [link.sent])
	link.sent.clear()
	screen.call("show_create")
	await feed_mud(CONFIRM_GROMBALD)
	_option(wizard, "1").pressed.emit()
	await feed_mud("\nAccount> ")
	screen.set("send", func(line: String) -> bool: return line != "list")
	await account_prompt()
	check((screen.get("_pending_created") as Dictionary).is_empty() and "Refresh" in (screen.get("notice") as Label).text, "failed list refresh clears pending created and shows notice")
	screen.set("send", real_send)
	link.sent.clear()
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
	], "more": true, "percent": 50}]])
	await settle(2)
	link.sent.clear()
	screen.call("show_create")
	screen.call("show_create")
	check(link.sent.is_empty() and not bool(screen.get("creating")) and bool(screen.get("_awaiting_create")),
		"show_create while auto-pager waits sets _awaiting_create and ignores duplicate click: %s" % [link.sent])
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
	]}]])
	await settle(1)
	check(not bool(screen.get("creating")) and bool(screen.get("_awaiting_create")) and link.sent.is_empty(),
		"paired Account.Chars (more: false) does not start create before Account.Reply.prompt: %s" % [link.sent])
	await account_prompt()
	check(bool(screen.get("creating")) and not bool(screen.get("_awaiting_create")) and link.sent == ["create"],
		"paired Account.Reply.prompt starts create once and keeps wizard open: %s" % [link.sent])
	wizard.request_cancel()
	check(not bool(screen.get("creating")), "cleanup local cancel")
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "traveler", "chars": [
		{"name": "Beric", "race": "man", "sub": "eri", "lvl": "02", "level": 2, "logon": "11 hrs", "area": "Bree", "playing": false},
	], "more": true, "percent": 50}]])
	await settle(2)
	link.sent.clear()
	screen.call("show_create")
	check(link.sent == ["q"] and bool(screen.get("_awaiting_create")) and not bool(screen.get("creating")),
		"show_create while pager idle sends q and awaits prompt: %s" % [link.sent])
	link.sent.clear()
	screen.call("set_held", true)
	await account_prompt()
	check(not bool(screen.get("_awaiting_create")) and not bool(screen.get("creating")) and link.sent.is_empty(),
		"set_held(true) clears _awaiting_create: %s" % [link.sent])
	screen.call("set_held", false)
	var existing: Dictionary = app.profiles.create({"name": "Recreated", "side": "free", "race": "dwarf", "subrace": "longbeard", "class": "warrior"})
	check(not existing.is_empty(), "existing profile created for recreated test")
	link.sent.clear()
	app.profiles_controller.setup_created_character({"name": "Recreated", "race": "Dwarf", "subrace": "Firebeard", "sex": "Male"})
	await settle(2)
	var observed: Dictionary = app.profile.get("observed", {})
	check(not app.profile_screen.visible and str(app.profile.get("name", "")) == "Recreated" and link.sent == ["play Recreated"],
		"existing profile reused and played without duplicate-name lock: %s" % [link.sent])
	check(str(observed.get("race", "")) == "Dwarf" and str(observed.get("subrace", "")) == "Firebeard",
		"existing profile records observed race and subrace: %s" % [observed])
	link.feed([[Protocol.MMAPPER_ACCOUNT_MENU, {"sorts": ["level", "race"]}]])
	await settle(1)
	var refresh_btn: Button = screen.get("refresh_account")
	var order_btn: Control = screen.get("order_menu")
	var close_btn: Button = screen.get("close_button")
	check(refresh_btn.visible and order_btn.visible and close_btn.visible, "header controls visible before creation")
	link.sent.clear()
	screen.call("show_create")
	check(not refresh_btn.visible and not order_btn.visible and not close_btn.visible, "header controls hidden during creation")
	var sent_during: int = link.sent.size()
	screen.call("refresh")
	screen.call("sort_by", "level")
	check(link.sent.size() == sent_during, "refresh and sort_by send nothing during creation: %s" % [link.sent])
	await feed_mud(CONFIRM_GROMBALD)
	_option(wizard, "1").pressed.emit()
	check(wizard.parser.creation_submitted, "confirm 1 sets creation_submitted before error check")
	await feed_mud("\nInvalid input.\n\nCreate character, \"back\", \"?\"> ")
	check(not wizard.parser.creation_submitted, "error re-prompt on confirm clears creation_submitted")
	_option(wizard, "1").pressed.emit()
	check(wizard.parser.creation_submitted, "confirm 1 sets creation_submitted before empty abort check")
	wizard.raw_input.text = ""
	wizard.raw_input.text_submitted.emit("")
	check(not wizard.parser.creation_submitted, "empty line on confirm clears creation_submitted")
	link.sent.clear()
	await feed_mud("\nAccount> ")
	await account_prompt()
	check(not bool(screen.get("creating")) and not link.sent.has("list"), "empty abort on confirm cancels without list refresh: %s" % [link.sent])
	check(refresh_btn.visible and order_btn.visible and close_btn.visible, "header controls restored after creation ends")
