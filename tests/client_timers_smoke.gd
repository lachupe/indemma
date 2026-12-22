# tier: fast
extends "res://tests/test_support.gd"

var sent: Array[String] = []
var notes: Array[String] = []
var bad: Array[String] = []
var sources: Array[String] = []
var now: float = 100.0
var today: int = 0
var playing: bool = true
var made: CommandEngine
var timers: RuleTimers

func _initialize() -> void:
	call_deferred("run")

func fresh() -> void:
	if timers != null:
		timers.free()
	made = CommandEngine.new()
	made.send = func(text: String) -> void:
		sent.append(text)
		sources.append(made.rule)
	made.said.connect(func(text: String, is_bad: bool) -> void:
		notes.append(text)
		if is_bad:
			bad.append(text))
	made.clock = func() -> float: return now
	made.listening = func() -> bool: return playing
	timers = RuleTimers.new()
	timers.engine = made
	timers.local_clock = func() -> int: return today
	timers.said.connect(made.said.emit)
	made.handlers["in"] = timers.run_in
	made.handlers["at"] = timers.run_at
	playing = true
	clear()

func clear() -> void:
	sent.clear()
	notes.clear()
	bad.clear()
	sources.clear()

func typed(line: String) -> void:
	clear()
	made.run_typed(line)

func wait(seconds: float) -> void:
	now += seconds
	today += int(seconds)
	timers.tick()

func once() -> void:
	fresh()
	typed("#in heal (1500) {cast heal;say done}")
	check(sent.is_empty() and bad.is_empty() and notes.size() == 1, "setting one says so and sends nothing: %s" % [notes])
	wait(1.0)
	check(sent.is_empty(), "not before its time")
	wait(0.6)
	check(sent == ["cast heal", "say done"] and sources == ["timer heal", "timer heal"], "then it runs, named: %s %s" % [sent, sources])
	wait(10.0)
	check(sent.size() == 2 and timers.timers.is_empty(), "once")
	typed("#in a (1000) say one")
	made.run_typed("#in a (3000) say two")
	wait(2.0)
	check(sent.is_empty(), "the same label replaces")
	wait(2.0)
	check(sent == ["say two"], "with the new command: %s" % [sent])
	typed("#in a (1000) say one")
	typed("#in")
	check(notes.size() == 1 and notes[0].contains("say one"), "#in lists: %s" % [notes])
	typed("#in a=")
	check(timers.timers.is_empty() and bad.is_empty(), "#in LABEL= takes it away")
	typed("#in a=")
	check(bad.size() == 1, "one that is not there is said")
	made.run_typed("#in late (2000) say late;#in soon (1000) say soon")
	sent.clear()
	wait(5.0)
	check(sent == ["say soon", "say late"], "two that are due run in the order of their times: %s" % [sent])

func at_a_time() -> void:
	fresh()
	today = 8 * 3600
	typed("#at boat (08:00:10) say boat")
	typed("#at past (07:59:59) say past")
	check(timers.listing(RuleTimers.AT).contains("\nboat at 08:00:10: say boat"), "#at lists the clock time, one timer a line: %s" % timers.listing(RuleTimers.AT))
	wait(11.0)
	check(sent == ["say boat"], "at its time, and one past today waits for tomorrow: %s" % [sent])
	wait(float(RuleTimers.DAY_S))
	check(sent == ["say boat", "say past"], "tomorrow: %s" % [sent])
	typed("#at boat (12:00:00) say noon")
	today += RuleTimers.DAY_S
	timers.tick()
	check(sent == ["say noon"], "after the computer slept through it, at once: %s" % [sent])
	today = 100 * RuleTimers.DAY_S + 9 * 3600
	typed("#at boat (10:00:00) say ten")
	today -= 1800
	now += 3600.0
	timers.tick()
	check(sent.is_empty(), "a clock set back is waited for")
	today += 5400
	timers.tick()
	check(sent == ["say ten"], "until it says so: %s" % [sent])
	typed("#in boat (1000) say in")
	made.run_typed("#at boat=")
	check(timers.timers.size() == 1, "#at takes no #in timer away")

func refused() -> void:
	fresh()
	for line: String in ["#in a (99) say x", "#in a (86400001) say x", "#in a (soon) say x", "#in a (1000)", "#in a (1000 say x", "#in 1a (1000) say x",
			"#in (1000) say x", "#in a (1000) {say x} y", "#in a say x", "#in a (-5) say x", "#in a ($nobody) say x", "#in a (1000) say $nobody",
			"#at a (8:00) say x", "#at a (24:00:00) say x", "#at a (08:60:00) say x", "#at a (+8:00:00) say x", "#at a (08:00:00)"]:
		typed(line)
		check(bad.size() == 1 and timers.timers.is_empty() and sent.is_empty(), "%s is one notice: %s" % [line, notes])
	for n: int in range(RuleTimers.MOST):
		typed("#in t%d (1000) say x" % n)
	typed("#in more (1000) say x")
	check(bad.size() == 1 and timers.timers.size() == RuleTimers.MOST, "no more than the most fit: %s" % [bad])
	typed("#in t0 (2000) say y")
	check(bad.is_empty(), "one of them may still be replaced")
	fresh()
	playing = false
	typed("#in a (1000) say x")
	check(bad.size() == 1 and timers.timers.is_empty(), "none is set out of the game: %s" % [bad])

func values() -> void:
	fresh()
	made.vars["target"] = "orc"
	made.run_rule("action x", "#in hit (1000) {kill $target;say $1;#if ($1 == \"a\\;say hacked\") say same}", {"1": "a;say hacked"})
	made.vars["target"] = "elf"
	clear()
	wait(1.0)
	check(sent == ["kill orc", "say a;say hacked", "say same"], "it keeps the values it was set with, as data: %s" % [sent])
	made.vars["n"] = "1"
	typed("#in count (1000) {#var n=($n + 1);say $n}")
	made.vars["n"] = "5"
	wait(1.0)
	check(sent == ["say 6"], "a variable its own command sets is read when it runs: %s" % [sent])
	made.vars["wait"] = "2"
	typed("#in sum ($wait * 1000) say sum")
	wait(1.9)
	check(sent.is_empty(), "the wait may be a sum")
	wait(0.2)
	check(sent == ["say sum"], "and is worked out: %s" % [sent])
	typed("#in one (1000) say x\\;y")
	wait(1.1)
	check(sent == ["say x;y"] and bad.is_empty(), "a written semicolon stays one command: %s %s" % [sent, bad])
	made.handlers["slot"] = func(args: String, context: Dictionary) -> void: sent.append("%s [%s]" % [args, context.get("event.word", "")])
	clear()
	made.run_rule("event aimed", "#in t (1000) #in u (1000) #slot 1 K=kill $event.word $later", {"event.word": "orc"})
	wait(1.1)
	wait(1.1)
	check(sent == ["1 K=kill $event.word $later [orc]"] and bad.is_empty(), "what a command keeps for later keeps its values through timers: %s %s" % [sent, bad])

func repeats() -> void:
	fresh()
	made.run_typed("#alias beat={say beat;#in beat (1000) beat}")
	typed("beat")
	for n: int in range(3):
		wait(1.0)
	check(sent == ["say beat", "say beat", "say beat", "say beat"] and bad.is_empty(), "a timer may set itself again: %s %s" % [sent, bad])
	made.run_typed("#in beat=;#alias fast={say fast;#in fast (100) fast}")
	typed("fast")
	wait(1.0)
	wait(1.0)
	check(sent == ["say fast", "say fast"] and bad.size() == 1, "but not faster than a second: %s %s" % [sent, bad])
	fresh()
	made.handlers["target"] = func(_args: String, _context: Dictionary) -> void: made.hear_event("target", {"word": "orc"})
	made.run_typed("#event target={#in again (100) #target orc}")
	typed("#in go (100) #target orc")
	wait(0.2)
	check(bad.size() == 1 and timers.timers.is_empty(), "nor through the events a timer causes: %s" % [bad])
	typed("#target orc")
	check(bad.is_empty() and timers.timers.size() == 1, "an event of the player's own may be quick: %s" % [bad])
	made.handlers.clear()

func cleared() -> void:
	fresh()
	typed("#in a (1000) say x")
	made.run_typed("#at b (12:00:00) say y")
	clear()
	timers.forget()
	check(notes.size() == 1 and timers.timers.is_empty(), "link down and leaving clear them, said once: %s" % [notes])
	wait(float(RuleTimers.DAY_S) * 2.0)
	check(sent.is_empty(), "and none runs after")
	clear()
	timers.forget()
	check(notes.is_empty(), "nothing is said when none was set")
	typed("#in a (1000) say x")
	playing = false
	wait(2.0)
	playing = true
	wait(2.0)
	check(sent.is_empty() and timers.timers.is_empty(), "one due while not playing is dropped: %s" % [sent])

func cap() -> void:
	fresh()
	var many: String = ";".join(range(15).map(func(n: int) -> String: return "say %d" % n))
	made.run_typed("#alias many={%s}" % many)
	made.run_typed("#in t (1000) many")
	made.run_typed("#in u (1000) many")
	clear()
	now += 1.0
	made.run_rule("action a", "many", {})
	check(sent.size() == 15 and bad.is_empty(), "under the cap all is sent")
	timers.tick()
	check(sent.size() == SendCap.A_SECOND, "actions and timers share one cap: %d" % sent.size())
	check(bad.size() == 1, "one notice, not one a line or a rule: %s" % [bad])
	made.run_rule("action a", "#var seen=1;#print still", {})
	check(made.vars.get("seen") == "1", "what sends nothing is not held")
	made.run_typed("many;many")
	check(sent.size() == SendCap.A_SECOND + 30, "what the player types is never capped: %d" % sent.size())
	now += 1.1
	made.run_rule("action a", "say again", {})
	check(sent.back() == "say again" and bad.size() == 1, "a second later rules send again")

func run() -> void:
	once()
	at_a_time()
	refused()
	values()
	repeats()
	cleared()
	cap()
	timers.free()
	end_test()
