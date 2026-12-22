# tier: fast
extends "res://tests/test_support.gd"

const GIVE_UP_MS: int = 10000

var engine: CommandEngine
var queue: IoQueue
var said: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

static func on_disk(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

static func held_until(let_go: Semaphore) -> bool:
	var until: int = Time.get_ticks_msec() + GIVE_UP_MS
	while Time.get_ticks_msec() < until:
		if let_go.try_wait():
			return true
		OS.delay_msec(1)
	return false

func mine() -> String:
	return ConfigTree.character_path(engine.tree.root, "Idwar")

func core() -> String:
	return ConfigTree.core_path(engine.tree.root)

func written() -> void:
	queue.flush_and_wait()
	await settle()

func run() -> void:
	queue = IoQueue.install(root)
	await settle()
	queue.flush_and_wait()
	engine = CommandEngine.new()
	engine.tree.root = test_path("rule_save")
	write(core(), "# Mine\n#alias aa=say aa\n#alias bb=say bb\n")
	write(mine(), "#include core\n")
	engine.core = engine.tree.read_core()
	engine.character = engine.tree.read_character("Idwar")
	engine.restack()
	engine.changed.connect(func(_kind: String, layer: InputProfile) -> void: engine.tree.save(layer))
	engine.tree.saved.connect(func(answer: RuleSave.Answer) -> void:
		for line: String in answer.said:
			said.append(line))
	await hundred()
	await outside()
	await outside_twice()
	await clash()
	await refused()
	await by_hand()
	finished()
	closed()
	end_test(0)

func hundred() -> void:
	var let_go := Semaphore.new()
	var before: int = queue.calls_done
	var slow: IoJob = IoQueue.run(held_until.bind(let_go))
	for at: int in range(100):
		engine.run_typed("#var -char v%d=%d" % [at, at])
	check(engine.character.vars.get("v99", "") == "99" and engine.tree.saving() and not on_disk(mine()).contains("v0="),
		"the hundred stand in the client while the writer is held")
	let_go.post()
	var free: bool = slow.wait_to_finish()
	check(free, "none of them waited for the writer")
	await written()
	check(queue.calls_done - before == 2, "a hundred #var -char are one write: %d jobs with the one that held the writer" % (queue.calls_done - before))
	var text: String = on_disk(mine())
	check(text.count("#var ") == 100 and text.contains("#var v0=0\n") and text.contains("#var v99=99\n"), "of the newest state: %s" % text)
	check(not engine.tree.saving() and engine.character.seen == text and said.is_empty(), "and the layer knows the file as it is: %s" % [said])

func outside() -> void:
	engine.run_typed("#alias -core cc=say cc")
	write(core(), "# Mine\n# by hand\n#alias aa=say outside\n#alias dd=say dd\n")
	check(not engine.core.aliases.has("dd"), "the change outside is not known yet")
	await written()
	var text: String = on_disk(core())
	check(text.begins_with("# Mine\n# by hand\n#alias aa=say outside\n#alias dd=say dd\n") and text.contains("#alias cc=say cc\n")
		and not text.contains("#alias bb="), "a change made between asking and writing stands beside the client's: %s" % text)
	check(engine.core.aliases.get("aa", "") == "say outside" and engine.core.aliases.has("dd") and engine.core.aliases.has("cc")
		and not engine.core.aliases.has("bb") and engine.core.seen == text, "and the client holds it: %s" % [engine.core.aliases])
	check(said.is_empty(), "with no clash told: %s" % [said])

func outside_twice() -> void:
	engine.run_typed("#alias -core ee=say 1")
	write(core(), on_disk(core()) + "#alias ff=say ff\n")
	queue.flush_and_wait()
	engine.run_typed("#alias -core ee=say 2")
	await written()
	check(on_disk(core()).contains("#alias ee=say 2\n") and on_disk(core()).contains("#alias ff=say ff\n"),
		"a save asked before the last answer came keeps what that one took in: %s" % on_disk(core()))
	check(engine.core.aliases.has("ff") and engine.core.aliases["ee"] == "say 2" and said.is_empty(), "with no clash with itself: %s" % [said])

func clash() -> void:
	engine.run_typed("#alias -core aa=say client")
	write(core(), "#alias aa=say other\n")
	await written()
	check(said.size() == 1 and said[0].contains("core.txt.bak"), "the same line changed on both sides is told: %s" % [said])
	check(on_disk(core()).contains("#alias aa=say client\n") and on_disk(CharConfigCopy.backup_path(core())) == "#alias aa=say other\n",
		"the client's stands and the other file is kept")
	said.clear()

func refused() -> void:
	var before: String = on_disk(core())
	DirAccess.make_dir_recursive_absolute((core() + ".tmp").path_join("in the way"))
	engine.run_typed("#alias -core gg=say gg")
	await written()
	check(said.size() == 1 and said[0].contains("cannot be written") and on_disk(core()) == before, "a write that fails is told: %s" % [said])
	DirAccess.remove_absolute((core() + ".tmp").path_join("in the way"))
	DirAccess.remove_absolute(core() + ".tmp")
	said.clear()
	engine.run_typed("#alias -core hh=say hh")
	await written()
	check(on_disk(core()).contains("#alias gg=say gg\n") and on_disk(core()).contains("#alias hh=say hh\n"), "and the next one writes both")

func by_hand() -> void:
	var let_go := Semaphore.new()
	var choice := RulesChoice.new()
	root.add_child(choice)
	choice.show_for(engine.tree.root, "Fresh", "Fresh", "", "", {})
	await written()
	check(choice.choose("", "idwar") and not choice.change.disabled, "a character's file can be copied")
	var slow: IoJob = IoQueue.run(held_until.bind(let_go))
	choice.change.pressed.emit()
	check(choice.change.disabled and choice.pick.disabled, "the button is off until the answer comes")
	let_go.post()
	var free: bool = slow.wait_to_finish()
	check(free, "and nothing waited for the writer")
	for _step: int in range(3):
		await written()
	check(on_disk(ConfigTree.character_path(engine.tree.root, "Fresh")).contains("#var v99=99") and not choice.pick.disabled
		and choice.note.text.contains("Fresh now has"), "then the file stands and is told: %s" % choice.note.text)
	choice.queue_free()

func finished() -> void:
	engine.run_typed("#alias -core last=say last")
	engine.tree.finish()
	check(on_disk(core()).contains("#alias last=say last\n") and not engine.tree.saving(), "what waits is written before a profile's rules are read")

func closed() -> void:
	engine.run_typed("#alias -core exit=say exit")
	queue.close()
	check(on_disk(core()).contains("#alias exit=say exit\n"), "and at the game's exit")
