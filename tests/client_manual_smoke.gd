# tier: fast
extends "res://tests/test_support.gd"

const KNOWN_TAGS: PackedStringArray = ["client", "typed", "sent", "script", "text"]

var sent: Array[String] = []
var bad: Array[String] = []
var now: float = 0.0
var timers: RuleTimers

func _initialize() -> void:
	call_deferred("run")

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(func(text: String, is_bad: bool) -> void:
		if is_bad:
			bad.append(text))
	made.clock = func() -> float: return now
	timers = RuleTimers.new()
	timers.engine = made
	timers.said.connect(made.said.emit)
	made.handlers["in"] = timers.run_in
	made.handlers["at"] = timers.run_at
	return made

func client_examples(fences: Array[Dictionary]) -> int:
	var count: int = 0
	for fence: Dictionary in fences:
		if fence["tag"] != "client":
			continue
		count += 1
		var made := InputProfile.new()
		made.clear()
		var errors: PackedStringArray = made.read_text(str(fence["body"]), "MANUAL.md:%d" % fence["line"])
		check(errors.is_empty(), "MANUAL.md:%d reads with no diagnostic: %s" % [fence["line"], errors])
		check(not made.keys().is_empty(), "MANUAL.md:%d holds at least one rule" % fence["line"])
	return count

func typed_examples(fences: Array[Dictionary]) -> int:
	var count: int = 0
	for at: int in range(fences.size()):
		if fences[at]["tag"] != "typed":
			continue
		count += 1
		sent.clear()
		bad.clear()
		var made: CommandEngine = engine()
		for statement: Dictionary in InputProfile.statements(str(fences[at]["body"])):
			made.run_typed(str(statement["line"]))
		now += 10.0
		timers.tick()
		timers.free()
		check(bad.is_empty(), "MANUAL.md:%d runs with no error notice: %s" % [fences[at]["line"], bad])
		if at + 1 < fences.size() and fences[at + 1]["tag"] == "sent":
			var wanted: PackedStringArray = str(fences[at + 1]["body"]).strip_edges().split("\n")
			check_eq(sent, Array(wanted), "MANUAL.md:%d sends what the next block says" % fences[at]["line"])
		else:
			check(false, "MANUAL.md:%d is followed by a sent block" % fences[at]["line"])
	return count

func manual_checks() -> void:
	var text: String = ClientDocs.manual()
	check(not text.is_empty(), "the manual ships")
	var fences: Array[Dictionary] = ClientDocs.fences(text)
	for fence: Dictionary in fences:
		check(fence["tag"] in KNOWN_TAGS, "MANUAL.md:%d fence tag '%s' is one the test knows" % [fence["line"], fence["tag"]])
	check(client_examples(fences) >= 5, "the manual's file examples are run")
	check(typed_examples(fences) >= 4, "the manual's typed examples are run")
	var sent_count: int = fences.filter(func(f: Dictionary) -> bool: return f["tag"] == "sent").size()
	var typed_count: int = fences.filter(func(f: Dictionary) -> bool: return f["tag"] == "typed").size()
	check_eq(sent_count, typed_count, "every sent block answers one typed block")

func prompt_checks() -> void:
	var text: String = ClientDocs.prompt()
	check(not text.is_empty(), "the conversion prompt ships")
	for client: String in ["Powwow", "TinTin++", "Mudlet", "JMC", "zMUD"]:
		check(text.contains(client), "the prompt covers %s" % client)
	check(text.contains("core.txt") and text.contains("characters/NAME.txt") and text.contains("#include core"), "the prompt names the output files")
	check(ClientDocs.fences(text).all(func(f: Dictionary) -> bool: return f["tag"] != "client"), "the prompt holds no rules of its own: the manual is the one reference")
	var bundle: String = ClientDocs.bundle()
	check(bundle.begins_with(text) and bundle.contains(ClientDocs.manual()), "the bundle is the prompt, then the manual")
	for path: String in ClientDocs.shipped_files():
		check(bundle.contains(FileAccess.get_file_as_string(path)), "the bundle carries %s" % path)
	check(bundle.contains("# Shipped file: templates/core.txt"), "and the starting core.txt")

func mirrored() -> void:
	var root: String = "user://client_manual_smoke-%d" % OS.get_process_id()
	var written: PackedStringArray = ConfigTree.mirror(root)
	for name: String in ClientDocs.NAMES:
		check(FileAccess.get_file_as_string(root.path_join("config").path_join(name)) == FileAccess.get_file_as_string(ClientDocs.source_of(name)),
			"%s is mirrored into the config folder as shipped" % name)
	check(written.size() >= 2 and ConfigTree.mirror(root).is_empty(), "the mirror writes it once")

func run() -> void:
	manual_checks()
	prompt_checks()
	mirrored()
	end_test()
