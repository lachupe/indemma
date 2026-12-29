# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const ACTION: String = "#action ^&1 raises $2 hand=#quick -for 30 Group $1=group $1"

var ROOT: String = "user://quick_buttons_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink
var quick: QuickButtons

func _initialize() -> void:
	call_deferred("run")

func typed(line: String) -> Array[String]:
	link.sent.clear()
	app.console.submit(line)
	return link.sent.duplicate()

func clicked(label: String) -> Array[String]:
	link.sent.clear()
	await click_quick(quick, label)
	return link.sent.duplicate()

func pressed(chord: String) -> Array[String]:
	link.sent.clear()
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)
	return link.sent.duplicate()

func rebind(keys: Dictionary) -> void:
	var layer := InputProfile.new()
	for key: String in keys:
		layer.bindings[key] = str(keys[key])
	app.hud.bindings.lay_one(layer)

func text_of(label: String) -> String:
	return quick.buttons[quick.labels().find(label)].text

func files_under(folder: String) -> Dictionary:
	var found: Dictionary = {}
	for file: String in DirAccess.get_files_at(folder):
		found[folder.path_join(file)] = FileAccess.get_file_as_string(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		found.merge(files_under(folder.path_join(inner)))
	return found

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}], ["Char.Vitals", {"hp": 100, "maxhp": 100}]])
	await settle()
	var hud: Hud = app.hud
	quick = hud.quick
	var engine: CommandEngine = app.commands.engine

	check(not quick.visible and quick.labels().is_empty(), "no quick button stands before one is asked for")
	typed(ACTION)
	await settle()
	var before: Dictionary = files_under(ROOT)
	check(engine.hear("Gandalf raises his hand") == 1, "the example action hears MUME's line")
	await settle()
	check(quick.labels() == ["Group Gandalf"], "the action puts a button named from the line: %s" % [quick.labels()])
	check(await clicked("Group Gandalf") == ["group Gandalf"], "its click sends the command, as typing it does: %s" % [link.sent])
	check(quick.visible and quick.get_parent() == hud.selected_row, "it stands in the band of the fight line and the door row")
	hud.layout()
	await settle()
	check(hud.cell_row.visible and quick.get_global_rect().end.y <= hud.cell_row.get_global_rect().position.y + 0.5,
		"the button is drawn over the cells: %s over %s" % [quick.get_global_rect(), hud.cell_row.get_global_rect()])

	quick.advance(28.0)
	check(quick.labels() == ["Group Gandalf"], "-for 30 still stands after 29 seconds: %s" % [quick.labels()])
	quick.advance(2.0)
	await settle()
	check(quick.labels().is_empty() and not quick.visible, "-for 30 is gone after 31 seconds")
	check((await clicked("Group Gandalf")).is_empty(), "nothing is left to click")

	typed("#quick -for 10 Sip=drink water")
	quick.advance(8.0)
	typed("#quick -for 10 Sip=drink wine")
	check(quick.labels() == ["Sip"], "the same label again is one button: %s" % [quick.labels()])
	quick.advance(8.0)
	check(await clicked("Sip") == ["drink wine"], "the second #quick replaced the command and started its time anew: %s" % [link.sent])
	quick.advance(3.0)
	check(quick.labels().is_empty(), "and it leaves when the new time is over")

	typed("#quick Stay=rest")
	quick.advance(100000.0)
	check(quick.labels() == ["Stay"], "a button with no -for stays: %s" % [quick.labels()])
	typed("#unquick Stay")
	check(quick.labels().is_empty(), "#unquick takes it away")
	typed("#quick Odd")
	typed("#quick =look")
	typed("#quick -pri 12 High=look")
	typed("#quick -for soon Late=look")
	typed("#quick -room 5 Lever=pull lever")
	typed("#quick -char Lever=pull lever")
	check(quick.labels().is_empty(), "a line that is no LABEL=COMMAND, a priority off 0 to 9, a time that is no number, a room of no map and a layer with no place put no button")

	quick.advance(QuickButtons.TAKEOVER_REST + 0.1)
	typed("#quick Aa=look a")
	typed("#quick Bb=look b")
	check(quick.labels() == ["Aa", "Bb"], "they stand in the order of their numbers, not the newer first: %s" % [quick.labels()])
	check(typed("#quick 1") == ["look a"] and typed("#quick 2") == ["look b"], "#quick N presses button number N")
	check(text_of("Aa") == "Alt+1 · Aa" and text_of("Bb") == "Alt+2 · Bb", "each button shows its key: %s / %s" % [text_of("Aa"), text_of("Bb")])
	check(await pressed("Alt+1") == ["look a"] and await pressed("Alt+2") == ["look b"], "Alt with its number presses it")
	rebind({"play|Alt+1": "search quick"})
	await settle()
	check(text_of("Aa") == "Aa" and quick.told(quick.entry_of("Aa")) == "look a · Alt+1 is yours: search quick",
		"a number's key taken by a line of yours is said on the button: %s" % quick.told(quick.entry_of("Aa")))
	rebind({"play|Alt+1": "#quick 1"})
	await settle()
	rebind({"play|F9": "#quick 2", "play|Alt+2": ""})
	await settle()
	check(text_of("Bb") == "F9 · Bb", "a rebound key shows on the button at once: %s" % text_of("Bb"))
	rebind({"play|F9": "", "play|Alt+2": "#quick 2"})
	rebind({"play|F9": "look b"})
	await settle()
	check(text_of("Bb") == "F9 · Bb" and text_of("Aa") == "Alt+1 · Aa", "a key bound to the command itself comes before the number's: %s / %s" % [text_of("Bb"), text_of("Aa")])
	rebind({"play|F9": ""})
	typed("#unquick Aa")
	check(typed("#quick 2") == ["look b"], "a button keeps its number when another leaves")
	typed("#quick Cc=look c")
	check(typed("#quick 1").is_empty() and typed("#quick 3") == ["look c"], "a new button takes a number no other has just left, and answers at once")
	for label: String in ["Dd", "Ee", "Ff", "Gg"]:
		typed("#quick %s=look %s" % [label, label.to_lower()])
	check(quick.entry_of("Gg").number == 1 and typed("#quick 1").is_empty(), "with no other free, a number just taken over sends nothing at first: %d" % quick.entry_of("Gg").number)
	quick.advance(0.2)
	typed("#unquick Gg")
	quick.advance(0.1)
	typed("#quick Gg=look gg")
	check(typed("#quick 1").is_empty(), "leaving and coming back does not cut the rest short")
	quick.advance(QuickButtons.TAKEOVER_REST - 0.4)
	check(typed("#quick 1").is_empty(), "the rest lasts its whole second")
	quick.advance(0.2)
	check(typed("#quick 1") == ["look gg"], "and the number answers for the new one after it")
	typed("#unquick Gg")
	typed("#quick Gg=look gg")
	check(typed("#quick 1") == ["look gg"], "the same button back at once has its number and answers")
	typed("#unquick Gg")
	typed("#quick Hh=look gg")
	check(typed("#quick 1") == ["look gg"], "another name for the same command answers at once")
	check_eq(quick.entry_of("Hh").number, 1, "and has the number the command had")
	typed("#unquick Hh")
	quick.put("Ii", "look gg", QuickButtons.PRIORITY_USUAL, INF, {}, "owner")
	quick.put("Jj", "look jj", QuickButtons.PRIORITY_MOST, INF, {}, "owner")
	check(quick.entry_of("Ii") == null and quick.entry_of("Jj").number == 1 and typed("#quick 1") == ["look jj"],
		"an owner's button keeps its number as its label and command change, and answers at once")
	for label: String in ["Cc", "Dd", "Ee", "Ff", "Jj"]:
		typed("#unquick %s" % label)
	quick.advance(QuickButtons.TAKEOVER_REST + 0.1)
	typed("#quick Aa=look a")
	check(typed("#quick 1").is_empty() and typed("#quick 7").is_empty() and typed("#quick 0").is_empty(),
		"an owner's freed number is taken by no other while another is free, and a number past the sixth sends nothing")
	typed("#unquick Aa")
	typed("#unquick Bb")
	quick.clear()
	typed("#quick -pri 3 -for 60 Low=look low")
	typed("#quick First=look first")
	typed("#quick -for 60 -pri 8 High=look high")
	typed("#quick Second=look second")
	check(quick.labels() == ["Low", "First", "High", "Second"], "drawn in the order of their numbers whatever their priority; the options in either order: %s" % [quick.labels()])
	check_eq(quick.entry_of("First").priority, QuickButtons.PRIORITY_USUAL, "no -pri is the usual priority")
	typed("#quick Third=look third")
	typed("#quick Fourth=look fourth")
	check_eq(quick.labels().size(), QuickButtons.MOST, "as many stand as the limit says")
	typed("#quick Fifth=look fifth")
	check(quick.labels() == ["Fifth", "First", "High", "Second", "Third", "Fourth"], "one more pushes out the lowest priority and takes its place: %s" % [quick.labels()])
	typed("#quick Sixth=look sixth")
	check(quick.labels() == ["Fifth", "Sixth", "High", "Second", "Third", "Fourth"], "among equals the oldest leaves: %s" % [quick.labels()])
	typed("#quick -pri 1 Least=look least")
	check(quick.labels() == ["Fifth", "Sixth", "High", "Second", "Third", "Fourth"], "a newcomer lower than all that stand is not shown, and nothing leaves: %s" % [quick.labels()])
	typed("#quick -pri 9 Top=look top")
	check(quick.labels() == ["Fifth", "Sixth", "High", "Top", "Third", "Fourth"], "a higher newcomer takes the place of the one it pushes out: %s" % [quick.labels()])
	check(hud.target.get_parent() == hud.selected_row and hud.doors.get_parent() != hud.selected_row, "the target row stays in the band; the door actions are a popup outside it")

	hud.fit_fight_row(4000.0)
	check_eq(quick.drawn_labels(), quick.labels(), "a wide band draws them all")
	var whole: float = quick.get_combined_minimum_size().x
	hud.fit_fight_row(whole * 0.5)
	var drawn: Array[String] = quick.drawn_labels()
	var kept: Array = quick.ranked().slice(0, drawn.size()).map(func(entry: QuickButtons.Entry) -> String: return entry.label)
	check(not drawn.is_empty() and drawn.size() < QuickButtons.MOST
			and drawn == quick.labels().filter(func(label: String) -> bool: return label in kept),
		"a narrow band leaves out the lowest priority, not the last drawn, and keeps the order: %s of %s" % [drawn, quick.labels()])
	check(quick.get_combined_minimum_size().x <= whole * 0.5 or drawn.size() == 1, "what is drawn fits the band on one line")
	hud.layout()
	await settle()
	var tops: Dictionary = {}
	for button: Button in quick.buttons:
		if button.visible:
			tops[button.get_global_rect().position.y] = true
	check_eq(tops.size(), 1, "the buttons stand on one line")

	check_eq(files_under(ROOT), before, "no quick button is written to the player's files")
	app.session_controller.on_link_state("disconnected")
	await settle()
	check(quick.labels().is_empty() and not quick.visible, "the link's end clears them")

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: #quick puts, orders, limits, times out and clears the session buttons of the quick action bar")
	end_test(1 if failed else 0)
