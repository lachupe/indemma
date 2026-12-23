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
	check(typed(engine, "_") == ["_"] and typed(engine, "__") == ["__"], "a line of prefixes alone is no command")

	ran.clear()
	sent.clear()
	engine.run_typed("_timer countdown blinded 90 Orc {x} of $door")
	engine.run_typed("_timer add countdown b 5")
	engine.run_typed("_timer list")
	engine.run_typed("_timer remove b")
	engine.run_typed("_map goto 117621")
	check(ran[0].begins_with("in blinded (90000) #show notice blinded is over: Orc x of"), "a countdown is a timer: %s" % [ran])
	check(ran.slice(1) == ["in b (5000) #show notice b is over", "in ", "in b=", "goto 117621"], "and the others: %s" % [ran])
	check(sent.is_empty(), "nothing of it is sent: %s" % [sent])
	engine.run_typed("#action You feel &1 on you.={_timer countdown spell 30 $1}")
	ran.clear()
	sent.clear()
	engine.hear("You feel a chill;quit on you.")
	check(ran.size() == 1 and ran[0].contains("spell is over: a chill") and sent.is_empty(), "an action's words are text of the timer, never a command: %s, %s" % [ran, sent])

	engine.run_typed("_set prefix #")
	check(engine.mmapper.prefix == "_", "the client's own marks are no prefix")
	engine.run_typed("_set prefix /")
	check(engine.mmapper.prefix == "/" and typed(engine, "/open n") == ["open gate n"] and typed(engine, "_open n") == ["_open n"], "the prefix changes")
	var other := MmapperCommands.new()
	other.restore(engine.mmapper.settings())
	check(other.on and other.prefix == "/", "and is kept")
	other.restore({"mmapper_commands": {"on": true, "prefix": "#"}})
	check(other.prefix == "_", "a bad one in the file is not")
	end_test(1 if failed else 0)

func typed(engine: CommandEngine, line: String) -> Array[String]:
	sent.clear()
	engine.run_typed(line)
	return sent.duplicate()
