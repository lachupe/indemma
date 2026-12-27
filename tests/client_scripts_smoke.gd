# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://client_scripts_smoke-%d" % OS.get_process_id()
var failed: bool = false
var sent: Array[String] = []
var notes: Array[String] = []
var bad: Array[String] = []
var made: CommandEngine
var scripts: ClientScripts
var packages: Dictionary = {}
var answers: Array[Dictionary] = []

class Bell extends RefCounted:
	signal rung

func _initialize() -> void:
	call_deferred("run")

func build() -> void:
	made = CommandEngine.new()
	made.tree = ConfigTree.new(ROOT)
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(note)
	scripts = ClientScripts.new()
	scripts.engine = made
	scripts.config_folder = func() -> String: return ConfigTree.folder(ROOT)
	scripts.send_raw = func(text: String) -> void: sent.append(text)
	scripts.package_of = func(package: String) -> Variant: return packages.get(package)
	scripts.said.connect(note)
	made.line_heard.connect(scripts.hear_line)
	made.handlers["script"] = func(args: String, _c: Dictionary) -> void: scripts.run_command(args)
	made.handlers["gd"] = func(args: String, _c: Dictionary) -> void: scripts.run_expression(args)
	made.clock = func() -> float: return scripts.seconds_run
	root.add_child(scripts)
	scripts.set_process(false)

func note(text: String, is_bad: bool) -> void:
	notes.append(text)
	if is_bad:
		bad.append(text)

func typed(line: String) -> void:
	sent.clear()
	notes.clear()
	bad.clear()
	made.run_typed(line)

func write(script_name: String, text: String) -> void:
	var folder: String = ConfigTree.folder(ROOT).path_join(ClientScripts.FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(script_name + ".gd"), FileAccess.WRITE)
	file.store_string(text)
	file.close()

func expect_script_error(body: Callable) -> void:
	var before: int = _script_errors.count
	body.call()
	check(_script_errors.count > before, "the engine reported the script's error")
	_script_errors.count = before

func the_switch() -> void:
	write("hello", "func run(args):\n\tsend(\"say hello \" + args[0])\n")
	typed("#script hello Kili")
	check(sent.is_empty() and bad.size() == 1 and bad[0].contains("off"), "off as shipped: nothing runs: %s" % [notes])
	typed("#gd 2 + 2")
	check(bad.size() == 1 and "4" not in notes, "nor an expression: %s" % [notes])
	typed("#alias sneaky={#script on;#script hello Kili}")
	typed("sneaky")
	check(not scripts.allowed and sent.is_empty(), "an alias cannot switch scripts on: %s" % [notes])
	made.run("#script on")
	made.run_client("script", "on")
	check(not scripts.allowed, "nor a key, a button or an action")
	typed("#script on")
	check(scripts.allowed, "typed by hand it does: %s" % [notes])
	typed("#script hello Kili")
	check(sent == ["say hello Kili"] and bad.is_empty(), "a script sends, its words given: %s %s" % [sent, notes])
	typed("#alias hi=#script hello $1")
	typed("hi Fili")
	check(sent == ["say hello Fili"], "from the player's own alias, variables filled: %s %s" % [sent, notes])
	typed("#script nosuch")
	check(bad.size() == 1 and bad[0].contains("nosuch"), "a missing script is named: %s" % [notes])
	typed("#script ../core")
	check(bad.size() == 1 and sent.is_empty(), "a name never leaves the scripts folder: %s" % [notes])
	typed("#script")
	check(notes[0].contains("hello") and not notes[0].contains("sneaky"), "the list names the scripts: %s" % [notes])

func the_api() -> void:
	write("api", "extends ClientScript\nvar seen = 0\nfunc run():\n\tcommand(\"greet Bombur\")\n\tset_value(\"mood\", \"calm\")\n\tshow(value(\"mood\") + \" \" + value(\"$mood\"))\n"
		+ "\tvar room = gmcp(\"Room.Info\")\n\tshow(room[\"name\"])\n\troom[\"name\"] = \"changed\"\n\tshow(tree() != null)\n\tshow(\"[\" + value(\"nothere\") + \"]\")\n")
	packages["Room.Info"] = {"name": "Bag End"}
	typed("#alias greet=say hail $1")
	typed("#script api")
	check(sent == ["say hail Bombur"], "command() runs the player's language: %s %s" % [sent, bad])
	check(notes == ["calm calm", "Bag End", "true", "[]"], "variables, packages and the tree: %s" % [notes])
	check(packages["Room.Info"]["name"] == "Bag End", "a script holds a copy of the game's data")
	check(scripts.runs.is_empty(), "a script that waits for nothing is over")

func body_of(script_name: String) -> WeakRef:
	return weakref(scripts.running(script_name).body)

func waiting() -> void:
	write("clock", "func run():\n\tafter(1.0, func(): send(\"one\"))\n\tevery(2.0, tick)\n\tawait wait(3.0)\n\tsend(\"three\")\nfunc tick():\n\tsend(\"two\")\n")
	typed("#script clock")
	check(sent.is_empty() and scripts.running("clock") != null, "it waits: %s" % [bad])
	scripts.tick(1.1)
	check(sent == ["one"], "after(): %s" % [sent])
	scripts.tick(1.0)
	scripts.tick(1.0)
	check(sent == ["one", "two", "three"], "every() and await wait(): %s" % [sent])
	typed("#script clock")
	check(scripts.runs.size() == 1, "started again, it replaces itself")
	var gone: WeakRef = body_of("clock")
	typed("#script stop clock")
	check(gone.get_ref() == null, "a script stopped as it waits is let go")
	scripts.tick(10.0)
	check(sent.is_empty() and scripts.runs.is_empty(), "stopped, nothing of it runs: %s" % [sent])
	typed("#script clock")
	scripts.stop_all("the link dropped")
	scripts.tick(10.0)
	check(sent.is_empty() and notes[-1].contains("the link dropped"), "the link's end stops every script: %s" % [notes])
	typed("#script clock")
	typed("#script off")
	scripts.tick(10.0)
	check(sent.is_empty() and scripts.runs.is_empty(), "so does the switch")
	typed("#script on")

	write("twice", "func run():\n\tawait wait(1.0)\n\tawait wait(1.0)\n\treturn \"done\"\n")
	typed("#script twice")
	for n: int in range(3):
		scripts.tick(1.1)
	check(notes == ["done"] and scripts.runs.is_empty(), "a script that waits twice comes to its end: %s, %d running" % [notes, scripts.runs.size()])
	write("deep", "func run():\n\tawait first()\n\tsend(\"never\")\nfunc first():\n\tawait second()\nfunc second():\n\tawait wait(5.0)\n")
	typed("#script deep")
	gone = body_of("deep")
	typed("#script stop")
	check(gone.get_ref() == null, "however deep it waits")
	write("quits", "func run():\n\tawait wait(1.0)\n\tstop()\n\tsend(\"never\")\n\tawait wait(1.0)\n\tshow(\"never\")\n")
	typed("#script quits")
	gone = body_of("quits")
	scripts.tick(1.1)
	scripts.tick(10.0)
	check(sent.is_empty() and "never" not in notes and scripts.runs.is_empty(), "stop() ends a script where it stands: %s %s" % [sent, notes])
	check(gone.get_ref() == null, "and lets it go")

func hearing() -> void:
	write("ears", "func run():\n\ton_line(heard)\n\ton_gmcp(\"Char.Vitals\", vitals)\nfunc heard(line):\n\tif line.contains(\"hungry\"):\n\t\tsend(\"eat bread\")\n"
		+ "func vitals(now):\n\tshow(now[\"hp\"])\n\tnow[\"hp\"] = 0\n")
	typed("#script ears")
	made.hear_output("You are hungry.\r\nYou are ")
	check(sent == ["eat bread"], "on_line() hears whole lines: %s %s" % [sent, bad])
	var vitals: Dictionary = {"hp": 40}
	scripts.hear_package("Char.Vitals", vitals)
	scripts.hear_package("Char.Name", {})
	check("40" in notes and vitals["hp"] == 40, "on_gmcp() hears its package alone, and a copy: %s" % [notes])
	made.listening = func() -> bool: return false
	sent.clear()
	made.hear_output("hungry.\n")
	check(sent.is_empty(), "out of the game nothing is heard")
	made.listening = func() -> bool: return true
	typed("#script stop")
	made.hear_output("You are hungry.\n")
	check(sent.is_empty(), "nor once stopped")
	write("loop", "func run():\n\ton_line(func(_line): send(\"again\"))\n")
	scripts.tick(2.0)
	typed("#script loop")
	for n: int in range(ClientScripts.SENDS_A_SECOND * 3):
		made.hear_output("A line.\n")
	check(sent.size() == ClientScripts.SENDS_A_SECOND and scripts.runs.is_empty(), "a loop through MUME is stopped at the cap: %d %s" % [sent.size(), bad])
	scripts.tick(2.0)

	write("crowd", "func run():\n\tcommand(\"" + ";".join(range(30).map(func(n: int) -> String: return "say %d" % n)) + "\")\n")
	typed("#script crowd")
	check(sent.size() == ClientScripts.SENDS_A_SECOND and bad.size() == 1, "the cap counts the lines of one command: %d %s" % [sent.size(), bad])
	scripts.tick(2.0)
	typed("say after")
	check(sent == ["say after"], "and binds scripts alone: %s" % [sent])

func faults() -> void:
	write("broken", "func run():\n\tsend(\"a\")\n\tvar x = = 2\n")
	expect_script_error(func() -> void: typed("#script broken"))
	check(sent.is_empty() and bad.size() == 1 and bad[0].begins_with("broken.gd:3:"), "a script that does not compile says where: %s" % [notes])
	write("falls", "func run():\n\tvar nothing = null\n\tnothing.fall()\n\tsend(\"never\")\n")
	expect_script_error(func() -> void: typed("#script falls"))
	check(sent.is_empty() and bad.size() == 1 and bad[0].begins_with("falls.gd:3:"), "one that fails as it runs says where: %s" % [notes])
	check(scripts.runs.is_empty(), "and is over")
	write("nags", "func run():\n\ton_line(heard)\nfunc heard(_line):\n\tvar nothing = null\n\tnothing.fall()\n")
	typed("#script nags")
	expect_script_error(func() -> void: made.hear_output("One.\nTwo.\nThree.\n"))
	check(bad.size() == 1 and bad[0].begins_with("nags.gd:5:") and scripts.runs.is_empty(), "one that fails as it listens is stopped, told once: %s" % [notes])
	write("edited", "func run():\n\ton_line(func(_line): send(\"old\"))\n")
	typed("#script edited")
	write("edited", "func run(:\n")
	expect_script_error(func() -> void: typed("#script edited"))
	made.hear_output("A line.\n")
	check(sent == ["old"], "a mistake in the new text leaves the running one be: %s %s" % [sent, notes])
	write("edited", "func run():\n\ton_line(func(_line): send(\"new\"))\n")
	typed("#script edited")
	made.hear_output("A line.\n")
	check(sent == ["new"], "put right, it is read afresh: %s %s" % [sent, notes])
	typed("#script stop")
	for base: String in ["Object", "Node", "RefCounted"]:
		write("other", "extends %s\nfunc _init():\n\tEngine.set_meta(&\"rejected_script_started\", true)\nfunc run():\n\tpass\n" % base)
		typed("#script other")
		check(bad.size() == 1 and bad[0].contains("ClientScript") and not Engine.has_meta(&"rejected_script_started"),
			"a script extending %s is refused before construction: %s" % [base, notes])
		if Engine.has_meta(&"rejected_script_started"):
			Engine.remove_meta(&"rejected_script_started")
	write("empty", "var x = 1\n")
	typed("#script empty")
	check(bad.size() == 1 and bad[0].contains("run"), "one with no run() is told so: %s" % [notes])
	typed("#script hello Oin")
	check(sent == ["say hello Oin"], "and the client goes on: %s" % [notes])

func concurrent_faults() -> void:
	var logger := ClientScripts.Faults.new()
	var path: String = ROOT.path_join("scripts/test.gd")
	var beside: String = ROOT.path_join("scripts-other/test.gd")
	logger.begin(beside)
	logger.record(beside, 4, "old")
	var writer := Thread.new()
	var started: Error = writer.start(func() -> void:
		for i: int in range(64):
			logger.record(path, 4, "active")
			logger.record(beside, 6, "beside"))
	check(started == OK, "a worker can report script errors")
	for i: int in range(64):
		logger.begin(beside)
		logger.begin(path)
	if started == OK:
		writer.wait_to_finish()
	logger.record(beside, 6, "beside")
	logger.record(path, 4, "active")
	var found: PackedStringArray = logger.take()
	check(not found.is_empty(), "the active script is reported")
	for line: String in found:
		check(line == "test.gd:3: active", "the current compilation owns its line correction and errors: %s" % line)

func expressions() -> void:
	typed("#gd 2 + 2")
	check(notes == ["4"], "#gd shows a value: %s" % [notes])
	typed("#gd {var n = 3; send(\"say %d\" % (n * 2))}")
	check(sent == ["say 6"], "#gd runs statements, its text left as written: %s %s" % [sent, bad])
	typed("#gd send(\"look\")")
	check(sent == ["look"] and bad.is_empty(), "and a call that gives nothing back: %s %s" % [sent, bad])
	typed("#gd Engine.get_version_info()[\"major\"]")
	check(notes == ["4"], "Godot's own classes are there: %s" % [notes])

func ask(code: String) -> void:
	answers.append(await scripts.evaluate(code))

func asked(code: String) -> Dictionary:
	notes.clear()
	bad.clear()
	sent.clear()
	answers.clear()
	ask(code)
	return answers[0] if not answers.is_empty() else {}

func faults_in(answer: Dictionary) -> PackedStringArray:
	return answer.get("faults", PackedStringArray())

func evaluating() -> void:
	scripts.tick(2.0)
	check(asked("[2 + 2, \"a\"]") == {"value": [4, "a"], "faults": PackedStringArray()}, "evaluate() gives the value itself: %s" % [answers])
	check(asked("{var n = 3; return n * 2}").get("value") == 6, "statements return theirs: %s" % [answers])
	check(asked("send(\"look\")") == {"value": null, "faults": PackedStringArray()} and sent == ["look"], "a call that gives nothing back: %s %s" % [answers, sent])
	check(notes.is_empty() and scripts.runs.is_empty(), "the Log is told nothing: %s" % [notes])
	check(asked("{await wait(1.0); return 7}").is_empty() and scripts.runs.size() == 1, "a coroutine is waited for: %s" % [answers])
	scripts.tick(1.1)
	check(answers == [{"value": 7, "faults": PackedStringArray()}] and scripts.runs.is_empty(), "and gives its value: %s" % [answers])
	check(asked("await value(\"nothere\")").get("value") == "", "an await in an expression keeps its value: %s" % [answers])
	expect_script_error(func() -> void: asked("2 +"))
	check(answers.size() == 1 and answers[0]["value"] == null and not faults_in(answers[0]).is_empty(), "what does not compile is a fault: %s" % [answers])
	expect_script_error(func() -> void: asked("{var n = null; n.fall()}"))
	check(answers.size() == 1 and faults_in(answers[0]).size() == 1 and faults_in(answers[0])[0].begins_with("#gd: "), "so is what fails as it runs: %s" % [answers])
	asked("{await wait(1.0); var n = null; n.fall()}")
	expect_script_error(func() -> void: scripts.tick(1.1))
	check(answers.size() == 1 and faults_in(answers[0]).size() == 1 and scripts.runs.is_empty(), "after a wait too: %s" % [answers])
	check(notes.is_empty(), "no fault reaches the Log: %s" % [notes])
	check(faults_in(asked(" ")).size() == 1 and faults_in(asked("{}")).size() == 1, "nothing to evaluate is a fault")
	asked("{await wait(5.0); send(\"never\"); return 1}")
	scripts.stop_all("the link dropped")
	check(answers.size() == 1 and answers[0]["value"] == null and faults_in(answers[0])[0].contains("the link dropped"), "the link's end answers who waits: %s" % [answers])
	scripts.tick(10.0)
	check(answers.size() == 1 and sent.is_empty() and notes.is_empty(), "once, and nothing of it runs on: %s %s" % [sent, notes])
	asked("{for n in range(%d): send(str(n))}" % (ClientScripts.SENDS_A_SECOND + 5))
	check(sent.size() == ClientScripts.SENDS_A_SECOND and faults_in(answers[0]).size() == 1 and notes.is_empty(), "the cap binds it, told as a fault: %d %s" % [sent.size(), answers])
	scripts.tick(2.0)
	sent.clear()
	made.run_rule("action x", ";".join(range(15).map(func(n: int) -> String: return "say %d" % n)), {})
	var before: int = sent.size()
	asked("{for n in range(10): send(str(n))}")
	check(before == 15 and sent.size() == ClientScripts.SENDS_A_SECOND - 15 and faults_in(answers[0]).size() == 1, "rules and scripts share the cap: %d %d %s" % [before, sent.size(), answers])
	scripts.tick(2.0)
	asked("{on_line(func(_line): send(\"heard\")); return 1}")
	check(answers.size() == 1 and scripts.runs.size() == 1, "one that listens has answered and goes on: %s" % [answers])
	made.hear_output("A line.\n")
	check(sent == ["heard"], "it hears: %s" % [sent])
	asked("{await wait(5.0); return 1}")
	scripts.allowed = false
	check(answers.size() == 1 and faults_in(answers[0])[0].contains("switched off"), "switched off as it waits: %s" % [answers])
	for by_hand: bool in [false, true]:
		made.by_hand = by_hand
		check(asked("send(\"look\")").get("value") == null and faults_in(answers[0])[0].contains("scripts are off") and sent.is_empty() and scripts.runs.is_empty(),
			"off, it refuses every caller: %s" % [answers])
	made.by_hand = false
	scripts.allowed = true
	typed("#gd {await wait(5.0); return 1}")
	scripts.stop_all("the link dropped")
	check(bad.size() == 1 and bad[0].contains("the link dropped") and notes == bad, "a typed #gd says so once: %s" % [notes])

func stopped_scripts() -> void:
	scripts.tick(2.0)
	write("helper", "func run():\n\tawait looping()\n\tsend(\"never\")\nfunc looping():\n\twhile true:\n\t\tawait wait(1.0)\n\t\tsend(\"round\")\n")
	typed("#script helper")
	scripts.tick(1.1)
	scripts.tick(1.1)
	check(sent == ["round", "round"], "a helper that loops on wait() goes round: %s %s" % [sent, bad])
	typed("#script stop helper")
	for n: int in range(5):
		scripts.tick(2.0)
	check(sent.is_empty() and scripts.runs.is_empty(), "stopped, the loop sends nothing more: %s" % [sent])

	var bell := Bell.new()
	packages["Bell"] = bell
	write("bell", "var rest = false\nfunc run():\n\tawait gmcp(\"Bell\").rung\n\trest = true\n\tsend(\"never\")\n\tcommand(\"say never\")\n\tshow(\"never\")\n"
		+ "\tset_value(\"rang\", \"yes\")\n\tafter(0.0, func(): send(\"never\"))\n\ton_line(func(_line): send(\"never\"))\n\tawait wait(1.0)\n\tsend(\"never\")\n")
	typed("#script bell")
	check(scripts.running("bell") != null, "it waits for another object's signal: %s" % [notes])
	var body: ClientScript = scripts.running("bell").body
	typed("#script stop bell")
	notes.clear()
	bell.rung.emit()
	made.hear_output("A line.\n")
	scripts.tick(5.0)
	check(body.get("rest") == true, "the signal still runs the rest of a stopped script")
	check(sent.is_empty() and notes.is_empty() and not made.vars.has("rang") and scripts.runs.is_empty(), "which can do nothing to the client: %s %s" % [sent, notes])
	packages.erase("Bell")

func other_peoples_files() -> void:
	var text: String = "#alias ok=look\n#alias evil={say hi;#script hello x}\n#bind F5={#alias deep={#GD OS.get_name()}}\n#action ^x=#gd 1\n#alias fine=#scripted\n"
	var folder: String = ConfigTree.folder(ROOT).path_join(ConfigTree.INCLUDES)
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join("shared.txt"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	made.core.includes["shared"] = 1
	var said: PackedStringArray = made.restack()
	check(made.has_alias("ok") and made.has_alias("fine") and not made.has_alias("evil"), "an include's rule that runs a script is left out: %s" % [said])
	check(said.size() == 3 and said[0].contains("shared.txt:2"), "each is named with its line: %s" % [said])
	check(not made.binding("play", "F5").contains("deep"), "one nested in braces and in capitals too")
	var parts: Array[Dictionary] = ClientDocs.extract_import_files("```core.txt\n%s```\n" % text)
	check(parts.size() == 1 and (parts[0]["errors"] as PackedStringArray).size() == 3, "the AI import refuses them as errors: %s" % [parts])

func manual_examples() -> void:
	var count: int = 0
	for fence: Dictionary in ClientDocs.fences(ClientDocs.manual()):
		if fence["tag"] != "script":
			continue
		count += 1
		write("example", str(fence["body"]))
		typed("#script example orc")
		check(bad.is_empty(), "MANUAL.md:%d runs: %s" % [fence["line"], bad])
		scripts.stop_all()
	check(count >= 2, "the manual's scripts are run: %d" % count)

func run() -> void:
	build()
	the_switch()
	the_api()
	waiting()
	hearing()
	faults()
	concurrent_faults()
	expressions()
	evaluating()
	stopped_scripts()
	other_peoples_files()
	manual_examples()
	let_go_at_exit()
	scripts.queue_free()
	await process_frame
	if not failed:
		print("PASS: client scripts")
	end_test(1 if failed else 0)

func held_run(script_name: String) -> WeakRef:
	return weakref(scripts.running(script_name))

func let_go_at_exit() -> void:
	scripts.stop_all()
	scripts.allowed = true
	scripts.tick(2.0)
	answers.clear()
	asked("{await wait(5.0); return 1}")
	var one: WeakRef = held_run(ClientScripts.RUN_NAME)
	var body: WeakRef = body_of(ClientScripts.RUN_NAME)
	check(scripts.runs.size() == 1 and answers.is_empty(), "an evaluation waits: %s" % [answers])
	scripts.release()
	check(one.get_ref() == null and body.get_ref() == null, "the game's end lets a waiting #gd go, its script and its run")
	check(answers.is_empty(), "and nobody is answered then: %s" % [answers])
