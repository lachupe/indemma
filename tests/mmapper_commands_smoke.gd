# tier: fast
extends "res://tests/test_support.gd"

const DOORS: Dictionary[String, String] = {"_open": "open", "_op": "open", "_close": "close", "_clo": "close", "_lock": "lock", "_loc": "lock",
	"_unlock": "unlock", "_unl": "unlock", "_pick": "pick", "_rock": "throw rock", "_bash": "bash", "_break": "cast 'break door'",
	"_block": "cast 'block door'", "_knock": "knock"}
const NAMES: Dictionary[String, String] = {"map.door.n": "gate", "map.door.north": "gate", "map.door.e": "exit", "map.door": "thornyshrubs"}

var failed: bool = false
var sent: Array[String] = []
var said: Array[String] = []
var ran: Array[String] = []

func _initialize() -> void:
	var engine := CommandEngine.new()
	engine.send = func(text: String) -> void: sent.append(text)
	engine.said.connect(func(text: String, _bad: bool) -> void: said.append(text))
	engine.game_var = func(name: String) -> Variant: return NAMES.get(name, "exit")
	for word: String in ["in", "goto", "show"]:
		engine.handlers[word] = func(args: String, _context: Dictionary) -> void: ran.append("%s %s" % [word, args])

	check(not engine.mmapper.on and typed(engine, "_open n") == ["_open n"], "off as shipped: the line goes as typed")
	engine.mmapper.use(true, "_")
	for word: String in DOORS:
		check(typed(engine, word + " n") == ["%s gate n" % DOORS[word]], "%s n: %s" % [word, sent])
	check(typed(engine, "_open north") == ["open gate north"], "a direction may be the word: %s" % [sent])
	check(typed(engine, "_open e") == ["open exit e"], "a door without a known name is exit: %s" % [sent])
	check(typed(engine, "_open") == ["open thornyshrubs"], "without a direction the current door: %s" % [sent])
	engine.run_typed("#alias oe=open ${map.door.$1} $1")
	check(typed(engine, "oe n") == typed(engine, "_open n"), "the line of the client's own alias")
	engine.run_typed("#alias brk=_break $1")
	check(typed(engine, "brk n") == ["cast 'break door' gate n"], "from an alias: %s" % [sent])
	engine.run("_close n;_lock n")
	check(typed(engine, "") == [""], "an empty line is still a line")
	engine.run_typed("#alias _open=smile")
	check(typed(engine, "_open n") == ["smile"], "an alias of the player's wins: %s" % [sent])
	engine.run_typed("#unalias _open")
	for line: String in ["_cl n", "_open sideways", "_open n e", "_frobnicate", "_room door n", "_dirs bree", "_vote", "_timer add simple x"]:
		said.clear()
		check(typed(engine, line).is_empty() and said.size() == 1, "%s is answered, not sent: %s" % [line, said])
	for line: String in ["_", "__", "_1x", "_?", "_ frob", "_ room"]:
		check(typed(engine, line).is_empty(), "%s is not sent either: %s" % [line, sent])
	check(typed(engine, "_ open n") == ["open gate n"], "a space after the prefix is no matter: %s" % [sent])
	engine.run_typed("#alias open=_open $1")
	check(typed(engine, "open n") == ["open gate n"], "MUME's own verb goes past an alias of its name: %s" % [sent])
	engine.run_typed("#unalias open")
	sent.clear()
	engine.run("_open", {"door": "trapdoor"})
	check(sent == ["open trapdoor"], "a click's door is the current one: %s" % [sent])

	ran.clear()
	sent.clear()
	for line: String in ["_timer countdown blinded 90 back to $door", "_timer add cou b 5", "_timer li", "_timer rem b", "_map g 117621"]:
		engine.run_typed(line)
	check(ran == ["in blinded (90000) {#show notice blinded is over: $0;#print blinded is over: $0}",
		"in b (5000) {#show notice b is over;#print b is over}", "in ", "in b=", "goto 117621"],
		"timers and the map: %s" % [ran])
	check(sent.is_empty(), "nothing of it is sent: %s" % [sent])
	timers(engine)

	engine.run_typed("_set prefix #")
	check(engine.mmapper.prefix == "_", "the client's own marks are no prefix")
	engine.run_typed("_set prefix /")
	check(engine.mmapper.prefix == "/" and typed(engine, "/open n") == ["open gate n"] and typed(engine, "_open n") == ["_open n"], "the prefix changes")
	var other := MmapperCommands.new(CommandEngine.valid_name)
	other.restore(engine.mmapper.settings())
	check(other.on and other.prefix == "/", "and is kept")
	other.restore({"mmapper_commands": {"on": true, "prefix": "#"}})
	check(other.prefix == "_", "a bad one in the file is not")
	end_test(1 if failed else 0)

func timers(engine: CommandEngine) -> void:
	var clock: Array[float] = [100.0]
	engine.clock = func() -> float: return clock[0]
	engine.listening = func() -> bool: return true
	var rules := RuleTimers.new()
	rules.engine = engine
	rules.said.connect(func(text: String, _bad: bool) -> void: said.append(text))
	engine.handlers["in"] = rules.run_in
	for words: String in ["x(100)quit", "a\nquit", "a;quit", "$foo", "{quit}"]:
		engine.run("_timer countdown $1 60", {"1": words})
		engine.run("_timer remove $1", {"1": words})
		engine.run("_map goto $1", {"1": words})
		check(rules.timers.is_empty() and sent.is_empty(), "MUME's words as a name start nothing: %s, %s" % [words.c_escape(), sent])
	for words: String in ["x(100)quit", "one\nquit", "a;quit", "owes $foo", "{quit}", "#gd 1"]:
		ran.clear()
		engine.run("_timer countdown spell 1 $1", {"1": words})
		clock[0] += 2.0
		said.clear()
		rules.tick()
		check(sent.is_empty() and ran == ["show notice spell is over: " + words] and said == ["spell is over: " + words], "as a text they are told as they are, on the screen and in the terminal: %s, %s, %s" % [ran, said, sent])
	said.clear()
	engine.run_typed("_timer countdown spell 60")
	engine.run_typed("_timer remove spell")
	engine.run_typed("_timer remove spell")
	check(said.size() == 3, "typed by hand, a timer answers: %s" % [said])
	engine.handlers["in"] = func(args: String, _context: Dictionary) -> void: ran.append("in " + args)
	rules.release()
	rules.free()

func typed(engine: CommandEngine, line: String) -> Array[String]:
	sent.clear()
	engine.run_typed(line)
	return sent.duplicate()
