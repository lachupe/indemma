# tier: fast
extends "res://tests/test_support.gd"

# Window 2 of the start (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the world scene with no map,
# a link that says it is attached and driving and records the lines it would have sent, and a profile store in memory.
#
#   - each row names the profile stored for its character, or "new";
#   - Play on a character with a profile plays that profile and sends `play <name>`;
#   - Play on one without: nothing is sent, the creation view opens for that character (its name, its race and class
#     from the row), and Create makes the profile -- loaded from another where chosen -- plays it, and sends the play;
#   - Cancel there sends nothing, and a later Create of another profile plays nothing;
#   - Info sends `info <name>` and shows MUME's reply up to its prompt, without the prompt; a click puts it away.
#
#   ./run.sh --headless --script tests/account_profiles_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

const CHARS: Dictionary = {"account": "dmitry", "chars": [
	{"name": "Idwar", "race": "man", "sub": "eri", "lvl": "W02", "class": "W", "level": 2, "playing": false},
	{"name": "Gorbag", "race": "orc", "lvl": "W10", "class": "W", "level": 10, "playing": false},
	{"name": "Lindir", "race": "elf", "lvl": "M05", "class": "M", "level": 5, "playing": false},
]}

var failed: bool = false
var app: Node3D
var link: OfflineLink
var screen: Control

func _initialize() -> void:
	call_deferred("run")

func cell(character: String, index: int) -> String:
	var row: Control = (screen.get("row_panels") as Dictionary)[character]
	return (row.get_child(0).get_child(index) as Label).text

func click_row(character: String) -> void:
	var row: Control = (screen.get("row_panels") as Dictionary)[character]
	(row as ListRow).click()
	await settle()

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new("user://account_profiles_smoke_nowhere", false)
	var idwar: Dictionary = app.profiles.create({"name": "Idwar", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	idwar["prefs"] = {"view_mode": "first"}
	app.profiles.save_profile(idwar)
	check(not idwar.is_empty(), "a profile for Idwar")
	screen = app.account_screen
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	check(screen.visible, "the character select shows")
	# FEAT.436: the profile stands on the selection panel.
	check(profile_words("Idwar").contains("Profile: Idwar") and profile_words("Gorbag").contains("Profile: none yet"),
		"the selection names its profile, or none yet: '%s' '%s'" % [profile_words("Idwar"), profile_words("Gorbag")])

	# -- A character with a profile --
	link.sent.clear()
	await click_row("Idwar")
	(screen.get("play_selected") as Button).pressed.emit()
	await settle()
	check(link.sent == ["play Idwar"], "Play sends the play: %s" % [link.sent])
	check(str(app.profile.get("name", "")) == "Idwar", "and plays Idwar's profile")

	# -- One without: the profile first --
	link.sent.clear()
	await click_row("Gorbag")
	(screen.get("play_selected") as Button).pressed.emit()
	await settle()
	var profile_screen: ProfileScreen = app.profile_screen
	check(link.sent.is_empty(), "no profile: nothing is sent yet: %s" % [link.sent])
	check(profile_screen != null and profile_screen.visible and profile_screen.creation.visible, "the creation view opens")
	check(profile_screen.name_field.text == "Gorbag" and profile_screen.for_character == "Gorbag", "for Gorbag, by his name")
	var race_id: String = ProfileScreen.current(profile_screen.race, profile_screen.race_ids)
	check(race_id == app.race_table.race_for_mume("Orc") and not race_id.is_empty(), "with the row's race: %s" % race_id)
	check(ProfileScreen.current(profile_screen.klass, profile_screen.class_ids) == "warrior", "and class")
	check(profile_screen.back_button.visible and profile_screen.back_button.text == "Cancel", "Cancel stands for Back")
	profile_screen.start_from.select(ProfileScreen.STARTS.find(ProfileStore.START_OTHER))
	profile_screen.start_from.item_selected.emit(profile_screen.start_from.selected)
	var idwar_index: int = profile_screen._other_slugs.find(str(app.profiles.find_character("Idwar").get("slug", "")))
	profile_screen.other_profile.select(idwar_index)
	profile_screen.other_profile.item_selected.emit(idwar_index)
	profile_screen.validate()
	var gate: Dictionary = {"words": "Preparing"}
	var real_refusal: Callable = screen.get("entry_refusal")
	screen.set("entry_refusal", func() -> String: return str(gate["words"]))
	profile_screen.create_button.pressed.emit()
	await settle()
	var notice: Label = screen.get("notice")
	check(link.sent.is_empty() and notice.visible and "Gorbag" in notice.text, "a world not ready holds the play and says so: %s '%s'" % [link.sent, notice.text])
	gate["words"] = ""
	await settle()
	screen.set("entry_refusal", real_refusal)
	check(link.sent == ["play Gorbag"] and not notice.visible, "Create makes the profile and the play goes once the world is ready: %s" % [link.sent])
	check(str(app.profile.get("name", "")) == "Gorbag", "Gorbag's new profile is played")
	var gorbag: Dictionary = app.profiles.find_character("Gorbag")
	check(not gorbag.is_empty() and str(gorbag.get("mode", "")) == "explorer" and str((gorbag.get("prefs", {}) as Dictionary).get("view_mode", "")) == "first",
		"its settings were loaded from Idwar's: %s" % [gorbag])
	check(profile_words("Gorbag").contains("Profile: Gorbag"), "and its selection names it now: '%s'" % profile_words("Gorbag"))

	var told: Array[String] = []
	screen.set("tell", func(words: String) -> void: told.append(words))
	screen.set("entry_refusal", func() -> String: return str(gate["words"]))

	link.sent.clear()
	gate["words"] = "Preparing"
	screen.call("play_character", "Idwar")
	screen.call("play_character", "Idwar")
	check(told.is_empty() and notice.visible and "Idwar" in notice.text, "Play again keeps the held play: %s '%s'" % [told, notice.text])
	screen.call("play_character", "Gorbag")
	check(told.size() == 1 and "Idwar" in told[0] and "Gorbag" in notice.text, "Play on another replaces it and says so: %s '%s'" % [told, notice.text])
	gate["words"] = ""
	await settle()
	check(link.sent == ["play Gorbag"], "only the latest chosen enters: %s" % [link.sent])

	for leaving: Callable in [click_row.bind("Lindir"), screen.dismiss,
			link.feed.bind([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "rented", "echo": true}]])]:
		screen.call("reopen")
		await click_row("Idwar")
		link.sent.clear()
		told.clear()
		gate["words"] = "Preparing"
		screen.call("play_character", "Idwar")
		await leaving.call()
		gate["words"] = ""
		await settle()
		check(not "play Idwar" in link.sent and told.size() == 1 and "Idwar" in told[0], "leaving a held play drops it aloud: %s %s" % [link.sent, told])
	screen.set("entry_refusal", real_refusal)
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([["MMapper.Account.Chars", CHARS]])
	screen.call("reopen")
	await settle()

	link.sent.clear()
	var sub_row: Dictionary = {"name": "Dwalin", "race": "dwa", "sub": "fir", "lvl": "W05", "class": "W", "level": 5, "playing": false}
	check(not app.profiles_controller.before_account_play("Dwalin", sub_row), "missing profile with subrace opens setup")
	await settle()
	check(profile_screen.visible and profile_screen.for_character == "Dwalin", "setup opened for Dwalin")
	check(ProfileScreen.current(profile_screen.race, profile_screen.race_ids) == "dwarf", "Dwalin race forwarded")
	check(ProfileScreen.current(profile_screen.subrace, profile_screen.subrace_ids) == "firebeard", "Dwalin subrace forwarded")
	profile_screen.back_button.pressed.emit()
	await settle()

	# -- Cancel --
	link.sent.clear()
	await click_row("Lindir")
	(screen.get("play_selected") as Button).pressed.emit()
	await settle()
	check(profile_screen.visible and profile_screen.for_character == "Lindir", "Lindir has none: the creation view")
	profile_screen.back_button.pressed.emit()
	await settle()
	check(not profile_screen.visible and link.sent.is_empty(), "Cancel: nothing is sent")
	app.profiles_controller.open_profiles()
	await settle()
	profile_screen.show_creation()
	profile_screen.name_field.text = "Other"
	profile_screen.validate()
	profile_screen.create_button.pressed.emit()
	await settle()
	check(link.sent.is_empty(), "a later profile made by hand plays nobody: %s" % [link.sent])

	# -- Info --
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([["MMapper.Account.Chars", CHARS]])
	await settle()
	link.sent.clear()
	await click_row("Idwar")
	(screen.get("info_selected") as Button).pressed.emit()
	await settle()
	check(link.sent == ["info Idwar"], "Info asks MUME: %s" % [link.sent])
	var panel: Control = screen.get("info_panel")
	check(panel.visible, "the panel shows while MUME answers")
	link.terminal_output.emit("\u001b[1mIdwar\u001b[0m the Eriadorian\nLevel: 2   XP: 1477\n", "mud", false)
	link.terminal_output.emit("\nAccount> ", "mud", true)
	await settle()
	check(panel.visible and (screen.get("info_lines") as Label).text == "Asking MUME…",
		"a GO-AHEAD does not end the reply, only the prompt event does: '%s'" % (screen.get("info_lines") as Label).text)
	link.feed([["MMapper.Account.Reply", {"kind": "prompt", "text": "Account>"}]])
	await settle()
	var shown: String = (screen.get("info_lines") as Label).text
	check("Level: 2" in shown and "Idwar the Eriadorian" in shown and not "Account>" in shown and not "\u001b" in shown,
		"MUME's reply, without its prompt or colours: '%s'" % shown)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	panel.gui_input.emit(press)
	await settle()
	check(not panel.visible, "a click puts it away")

	check(not (screen.get("notice") as Label).visible, "the prompt is no notice")
	end_test(0)

## The selection panel's line for `character`, selected for it (FEAT.436).
func profile_words(character: String) -> String:
	screen.call("select", character)
	return str(screen.call("details_text"))
