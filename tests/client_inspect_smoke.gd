# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://client_inspect_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: MapExplorer
var link: OfflineLink
var said: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	root.add_child(app)
	await settle(5)
	app.hud.menu.registry.set_developer(false)
	app.commands.engine.said.connect(func(text: String, bad: bool) -> void: said.append(("! " if bad else "") + text))
	for part: Callable in [the_command, the_account, asked_by_a_script, the_flow, who_records, a_listener_ends_at_a_phrase]:
		await part.call()
		if broken():
			return
		app.commands.scripts.allowed = true
	app.queue_free()
	await process_frame
	if not failed:
		print("PASS: #inspect and a script read the client, and the record runs while someone listens")
	end_test(1 if failed else 0)

func broken() -> bool:
	return _script_errors.count > 0 or not is_instance_valid(app)

func typed(line: String) -> void:
	said.clear()
	link.sent.clear()
	app.commands.run_typed(line)
	await settle(3)

func write(script_name: String, text: String) -> void:
	var folder: String = ConfigTree.folder(ROOT).path_join(ClientScripts.FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(script_name + ".gd"), FileAccess.WRITE)
	file.store_string(text)
	file.close()

func hurt(hp: int) -> void:
	link.feed([[Protocol.CHAR_VITALS, {"hp": hp, "maxhp": 100}]])
	await settle(3)

func heard(words: String) -> bool:
	return said.any(func(text: String) -> bool: return text.contains(words))

func the_command() -> void:
	check(app.link.state != "connected" and not app.commands.scripts.allowed, "the link is down and scripts are off")
	await typed("#inspect about")
	check(said.size() == 1 and said[0].contains("version: ") and said[0].contains("link.state: "), "it answers with rows: %s" % [said])
	await typed("#inspect LOOK readers.vitals")
	check(said.size() == 1 and said[0].contains("object: CharVitals"), "a word in capitals, with its path: %s" % [said])
	await typed("#inspect look readers.nothing")
	check(said.size() == 1 and said[0].begins_with("! ") and said[0].contains("nothing"), "a wrong path says so: %s" % [said])
	for line: String in ["#inspect nope", "#inspect set console.visible false", "#inspect call console.hide", "#inspect send look", "#inspect mark x"]:
		await typed(line)
		check(said.size() == 1 and said[0].begins_with("! "), "%s is refused: %s" % [line, said])
		for word: String in app.inspector.words:
			check(heard(word), "%s names %s" % [line, word])
		check(link.sent.is_empty() and app.console.visible, "%s sends and changes nothing: %s" % [line, link.sent])
	await typed("#inspect")
	for word: String in app.inspector.words:
		check(heard(word), "bare, it names %s: %s" % [word, said])
	await typed("#inspect save ../out")
	check(said.size() == 1 and said[0].begins_with("! "), "save takes a bare name: %s" % [said])
	check(not app.inspector.recording, "reading starts no record")
	var many: Array = range(InspectCommand.ROWS_MOST + 5)
	var rows: PackedStringArray = InspectCommand.text_of({"n": many}).split("\n")
	check(rows.size() == InspectCommand.ROWS_MOST + 1 and rows[-1] == "n: %d" % many[-1], "a long answer keeps its latest rows: %s" % [rows.slice(0, 2)])

func the_account() -> void:
	link.feed([ProtocolFrames.account_chars("Quillon", [])])
	await settle(2)
	app.console.write_notice("Characters in account Quillon")
	await settle(3)
	check(not app.inspector.recording, "nothing records while the account is named")
	for word: String in ["state", "look", "dialogs"]:
		var told: Dictionary = await app.inspector.ask(word)
		check(not JSON.stringify(told).contains("Quillon"), "%s gives no account name: %s" % [word, JSON.stringify(told).left(400)])
	check(not JSON.stringify(app.inspector.masked({"text": "account Quillon"})).contains("Quillon"), "the account name is known unrecorded")

func a_listener_ends_at_a_phrase() -> void:
	const PHRASE: String = "plover-seventeen"
	write("once", "func run():\n\ton_flow(heard)\nfunc heard(_entry):\n\tstop()\n")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": false, "trade": 1}]])
	await settle(3)
	app.commands.run_typed("#script once")
	app.console.write_notice("Something new to tell")
	check(app.inspector.recording, "the last listener is still there when the phrase goes out")
	link.package_sent.emit(Protocol.MMAPPER_INPUT_COMMAND, {"text": PHRASE})
	check(not app.inspector.recording, "the listener ended before the phrase was told")
	check(app.inspector.record.entries.is_empty() and app.inspector.phrases_kept() == 0, "and nothing of it is kept: %s" % [app.inspector.record.entries])

func asked_by_a_script() -> void:
	link.attached = true
	link.set_state("connected")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}],
		["Char.Name", {"name": "Tester"}]])
	await hurt(41)
	write("reads", "func run():\n\tvar told = await inspect(\"state\")\n\tshow(told[\"state\"][\"vitals\"][\"hp\"])\n\ttold = await inspect(\"set\", \"console.visible false\")\n\tshow(told[\"error\"])\n")
	await typed("#script reads")
	check(said.size() == 2 and said[0].begins_with("41") and said[1].contains("nothing called 'set'"), "inspect() gives a script the values: %s" % [said])
	write("later", "func run():\n\tafter(0.0, look)\nfunc look():\n\tvar told = await inspect(\"find\", \"ConsolePanel\")\n\tshow(\"found %d\" % told[\"found\"].size())\n")
	await typed("#script later")
	await settle(30)
	check(said.size() == 1 and said[0].begins_with("found ") and said[0] != "found 0", "a handler that waits for an answer gets it: %s" % [said])
	check(app.commands.scripts.runs.is_empty(), "and the script is over")

func the_flow() -> void:
	write("ears", "func run():\n\ton_flow(heard)\nfunc heard(entry):\n\tshow(\"flow \" + JSON.stringify(entry))\n\tentry.clear()\n")
	await typed("#script ears")
	check(app.inspector.recording, "a listener starts the record")
	await hurt(37)
	check(heard("Char.Vitals") and heard("vitals.hp"), "on_flow() hears the package and what it changed: %s" % [said])
	await settle(10)
	check(not said.any(func(text: String) -> bool: return text.count("flow {") > 1), "and not what it shows itself: %s" % [said.slice(-2)])
	check(app.inspector.record.entries.all(func(entry: Dictionary) -> bool: return entry.has("n")), "a script holds a copy of the entry")
	await typed("#inspect about")
	check(heard("renderer: ") and not JSON.stringify(app.inspector.record.entries).contains("renderer: "), "an answer to #inspect is not recorded either")
	await typed("#inspect story 60")
	await await_until(func() -> bool: return said.any(func(text: String) -> bool: return text.contains("story: ")), 10.0, "the story is told")
	check(said.any(func(text: String) -> bool: return text.contains("story: ") and text.contains("vitals.hp")), "the story tells it: %s" % [said])

func who_records() -> void:
	write("more", "func run():\n\ton_flow(func(_entry): pass)\n")
	await typed("#script more")
	await typed("#script stop ears")
	check(app.inspector.recording, "one listener is left")
	await typed("#script stop more")
	check(not app.inspector.recording, "the last one's end stops the record")
	await hurt(33)
	check(said.all(func(text: String) -> bool: return not text.contains("flow ")), "stopped, it hears nothing: %s" % [said])

	var registry: MenuRegistry = app.hud.menu.registry
	registry.set_developer(true)
	await typed("#script more")
	await typed("#script stop more")
	check(app.inspector.recording, "a script's end leaves the developer options their record")
	await typed("#script more")
	registry.set_developer(false)
	check(app.inspector.recording, "and their end leaves the script its own")
	write("falls", "func run():\n\ton_flow(heard)\nfunc heard(_entry):\n\tvar nothing = null\n\tnothing.fall()\n")
	await typed("#script stop more")
	var errors: int = _script_errors.count
	said.clear()
	app.commands.run_typed("#script falls")
	link.feed([[Protocol.CHAR_VITALS, {"hp": 29, "maxhp": 100}]])
	app.inspector.settle()
	check(_script_errors.count > errors and heard("falls.gd:5:"), "a listener that fails says where: %s" % [said])
	_script_errors.count = errors
	check(not app.inspector.recording and app.commands.scripts.runs.is_empty(), "and is over, with its record")
	await typed("#script more")
	app.commands.scripts.stop_all("the link dropped")
	check(not app.inspector.recording, "so is it when the link drops")
