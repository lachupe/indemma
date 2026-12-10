# tier: fast
extends "res://tests/test_support.gd"

# The last teller (FEAT.41, LastTeller) in the explorer, with no map (a link that records what would be sent):
#   - a tell received sets $tell from MUME's own markup of it (its <character>) or from GMCP Comm.Channel.Text on the
#     tells channel (its talker); a keeper's quote, the player's own tell and other channels leave it alone;
#   - R (a shipped binding, pressed as a real key) opens the Prompted field labelled "tell <name>:" and Enter tells them; the Core profile's `te` alias
#     (`tell $tell $0`, the user's own) tells them too.
#
#   ./run.sh --headless --script tests/last_teller_smoke.gd

var ROOT: String = "user://last_teller_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func press(chord: String) -> void:
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func typed(line: String) -> Array[String]:
	link.sent.clear()
	app.console.submit(line)
	return link.sent.duplicate()

## MUME's markup of a tell as MMapper hands it on (MMapper.Xml.Element; the innkeeper's from a live capture of
## 2026-10-11).
static func tell(line: String, named: String) -> Dictionary:
	return {"category": "communication", "tag": "tell", "text": line,
		"children": [{"category": "entity", "tag": "character", "text": named}]}

func run() -> void:
	# What is read, alone.
	check(LastTeller.from_speech(tell("Kili tells you 'meet me at the ford'", "Kili")) == "Kili", "a player's tell names them")
	check(LastTeller.from_speech(tell("\u001b[32mThe \u001b[1minnkeeper\u001b[0;32m tells you 'It will cost you 25 copper pennies per day.'\u001b[0m",
		"\u001b[1minnkeeper\u001b[0;32m")) == "", "a keeper's quote is no teller")
	check(LastTeller.from_speech(tell("You tell Kili 'on my way'", "Kili")) == "", "nor is the player's own tell")
	check(LastTeller.from_speech({"category": "communication", "tag": "say", "text": "Kili says 'hi'",
		"children": [{"tag": "character", "text": "Kili"}]}) == "", "nor a say")
	check(LastTeller.from_channel({"channel": "tells", "talker": "Ellara", "text": "Ellara tells you 'hi'"}) == "Ellara",
		"Comm.Channel.Text on the tells channel names its talker")
	check(LastTeller.from_channel({"channel": "tales", "talker": "Ellara", "text": "Ellara narrates 'hi'"}) == ""
		and LastTeller.from_channel({"channel": "tells", "talker": "You", "text": "You tell Ellara 'hi'"}) == "",
		"another channel, or the player's own, names nobody")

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
	app.main_menu.load_key_layers()
	app.remote_echo = true
	var engine: CommandEngine = app.commands.engine
	var prompt: PromptField = app.commands.prompt

	link.sent.clear()
	await press("R")
	check(prompt.visible and prompt.whom_row.visible and prompt.whom.text == "" and prompt.whom_pick.disabled,
		"R before any tell: the tell field with an empty name box and nobody to pick")
	prompt.field.text = "hello"
	prompt.submit(prompt.field.text)
	await settle()
	check(prompt.visible and link.sent.is_empty(), "with no name nothing is sent and the field stays: %s" % [link.sent])
	prompt.cancel()

	await press("Alt+T")
	check(prompt.visible and prompt.caption.text == "tell:" and prompt.whom_row.visible, "Alt+T: tell, a name box and a words box")
	prompt.whom.text = "Kili"
	prompt.field.text = "wait for me"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell Kili wait for me"] and not prompt.visible, "Enter tells them: %s" % [link.sent])

	# A tell comes: its markup through the link, as MMapper sends it.
	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells you 'meet me at the ford'", "Kili"))
	await settle(1)
	check(engine.vars.get("tell") == "Kili", "a tell received sets $tell: %s" % [engine.vars.get("tell")])
	link.package_received.emit("MMapper.Xml.Element", tell("The innkeeper tells you 'It will cost you 25 copper pennies per day.'", "innkeeper"))
	await settle(1)
	check(engine.vars.get("tell") == "Kili", "a keeper's quote leaves it: %s" % [engine.vars.get("tell")])
	link.channel_text.emit({"channel": "tells", "talker": "Ellara", "text": "Ellara tells you 'are you there?'"})
	await settle(1)
	check(engine.vars.get("tell") == "Ellara", "GMCP Comm.Channel.Text sets it too: %s" % [engine.vars.get("tell")])

	# R: the field labelled with the teller; Enter tells them.
	link.sent.clear()
	await press("R")
	check(prompt.visible and prompt.whom.text == "Ellara", "R fills in the last teller: '%s'" % prompt.whom.text)
	var picks: PopupMenu = prompt.whom_pick.get_popup()
	check(picks.item_count == 2 and picks.get_item_text(0) == "Ellara" and picks.get_item_text(1) == "Kili",
		"the pick lists who told you something, newest first, never the keeper: %d" % picks.item_count)
	await press("Down")
	check(prompt.whom.text == "Kili", "Down in the reply field takes the teller before: '%s'" % prompt.whom.text)
	await press("Down")
	check(prompt.whom.text == "Kili", "Down at the oldest stays: '%s'" % prompt.whom.text)
	await press("Up")
	check(prompt.whom.text == "Ellara", "Up takes the newer one: '%s'" % prompt.whom.text)
	link.sent.clear()
	await press("F")
	await press("R")
	check(link.sent.is_empty() and prompt.visible, "F and R are letters while the field has the focus: %s" % [link.sent])
	prompt.field.text = "yes, at the ford"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell Ellara yes, at the ford"], "Enter tells them: %s" % [link.sent])
	link.sent.clear()
	await press("F")
	check(link.sent == ["flee"], "F flees: %s" % [link.sent])

	# G: group tell, the same field as the gtell button (FEAT.42).
	link.sent.clear()
	await press("G")
	check(prompt.visible and prompt.caption.text == "gtell:", "G opens the group tell's field: '%s'" % prompt.caption.text)
	prompt.field.text = "heal me"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell group heal me"], "Enter tells the group: %s" % [link.sent])

	# The user's `te` (the Core profile's alias) answers the same way.
	typed("#alias te=tell $tell $0")
	check(typed("te on my way") == ["tell Ellara on my way"], "te tells the last teller: %s" % [link.sent])

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: a tell received sets $tell from MUME's markup or Comm.Channel.Text (not a keeper's quote, not the player's own); R opens the tell field with the last teller and a pick of the others, and tells them, as `te` does; Alt+T has a name box and a words box; G opens 'gtell:'")
	end_test(1 if failed else 0)
