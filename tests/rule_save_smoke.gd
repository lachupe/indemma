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

func with_writer_held(body: Callable) -> void:
	var let_go := Semaphore.new()
	var slow: IoJob = IoQueue.run(held_until.bind(let_go))
	body.call()
	let_go.post()
	var free: bool = slow.wait_to_finish()
	check(free, "the writer was held until the file was changed outside")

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
	await unreadable()
	await emptied()
	kept_whole()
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
	with_writer_held(func() -> void:
		engine.run_typed("#alias -core cc=say cc")
		write(core(), "# Mine\n# by hand\n#alias aa=say outside\n#alias dd=say dd\n"))
	check(not engine.core.aliases.has("dd"), "the change outside is not known yet")
	var stood: String = engine.core.seen
	await written()
	var text: String = on_disk(core())
	check(text.begins_with("# Mine\n# by hand\n#alias aa=say outside\n#alias dd=say dd\n") and text.contains("#alias cc=say cc\n")
		and not text.contains("#alias bb="), "a change made between asking and writing stands beside the client's: %s" % text)
	check(engine.core.aliases.get("aa", "") == "say outside" and engine.core.aliases.has("dd") and engine.core.aliases.has("cc")
		and not engine.core.aliases.has("bb") and engine.core.seen == text, "and the client holds it: %s" % [engine.core.aliases])
	check(said.size() == 1 and said[0].contains("core.txt.bak") and on_disk(CharConfigCopy.backup_path(core())) == stood,
		"a line taken away outside is told, and the file before is kept: %s" % [said])
	said.clear()

func outside_twice() -> void:
	with_writer_held(func() -> void:
		engine.run_typed("#alias -core ee=say 1")
		write(core(), on_disk(core()) + "#alias ff=say ff\n"))
	queue.flush_and_wait()
	engine.run_typed("#alias -core ee=say 2")
	await written()
	check(on_disk(core()).contains("#alias ee=say 2\n") and on_disk(core()).contains("#alias ff=say ff\n"),
		"a save asked before the last answer came keeps what that one took in: %s" % on_disk(core()))
	check(engine.core.aliases.has("ff") and engine.core.aliases["ee"] == "say 2" and said.is_empty(), "with no clash with itself: %s" % [said])

func clash() -> void:
	with_writer_held(func() -> void:
		engine.run_typed("#alias -core aa=say client")
		write(core(), "#alias aa=say other\n"))
	await written()
	check(said.size() == 2 and said[0].contains("core.txt.bak-") and said[1].contains("core.txt.bak ("),
		"the same line changed on both sides is told, and the lines gone: %s" % [said])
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

static func lock(path: String, shut: bool) -> void:
	FileAccess.set_unix_permissions(path, 0 if shut else FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)

func unreadable() -> void:
	var before: String = on_disk(core())
	var held: Dictionary = engine.core.aliases.duplicate()
	lock(core(), true)
	check(FileAccess.file_exists(core()) and ConfigTree.whole_text(core()) == null, "the file is there and cannot be read")
	engine.run_typed("#alias -core shut=say shut")
	await written()
	lock(core(), false)
	check(on_disk(core()) == before and said.size() == 1 and said[0].contains("cannot be read"), "it is not saved over, and that is told: %s" % [said])
	check(engine.core.aliases.size() == held.size() + 1 and engine.core.aliases.has("shut"), "and the client keeps every rule")
	said.clear()
	engine.run_typed("#alias -core open=say open")
	await written()
	check(on_disk(core()).contains("#alias shut=say shut\n") and on_disk(core()).contains("#alias open=say open\n") and said.is_empty(),
		"the next save writes both: %s" % [said])

func emptied() -> void:
	var before: String = on_disk(core())
	write(core(), "")
	engine.run_typed("#alias -core late=say late")
	await written()
	check(on_disk(CharConfigCopy.backup_path(core())) == before and said.size() == 1 and said[0].contains("core.txt.bak"),
		"a file emptied outside loses nothing, what stood before is kept: %s" % [said])
	check(on_disk(core()).contains("#alias late=say late\n"), "and the change is written")
	said.clear()

func kept_whole() -> void:
	var file: String = engine.tree.root.path_join("kept.txt")
	var kept: String = CharConfigCopy.backup_path(file)
	write(file, "#alias a=say a\n")
	lock(file, true)
	check(CharConfigCopy.keep(file).contains("cannot be read") and not FileAccess.file_exists(kept), "a file that cannot be read has no backup, and why is said")
	var texts: Dictionary[String, String] = {file: "#alias new=say new\n"}
	check(CharConfigCopy.replace_all(texts).why.contains("cannot be read"), "so it is not replaced")
	lock(file, false)
	check(on_disk(file) == "#alias a=say a\n", "and stands whole")
	write(kept, "#alias older=say older\n")
	lock(kept, true)
	check(CharConfigCopy.keep(file).contains("kept.txt.bak cannot be read"), "a backup that cannot be read is not written over")
	lock(kept, false)
	check(on_disk(kept) == "#alias older=say older\n" and CharConfigCopy.keep(file).is_empty()
		and on_disk(kept) == "#alias a=say a\n" and on_disk(kept + "-1") == "#alias older=say older\n", "and moves on once it can be")
	check(CharConfigCopy.keep_lost(file, "#alias a=say a\n").is_empty(), "a file that holds rules has lost none")
	write(file, "")
	check(CharConfigCopy.keep_lost(file, "#alias b=say b\n").contains("kept.txt.bak") and on_disk(kept) == "#alias b=say b\n",
		"one read again without a rule leaves what stood before beside it")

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
