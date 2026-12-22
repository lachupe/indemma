# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://client_rules_session_smoke-%d" % OS.get_process_id()
var app: Node3D
var link: OfflineLink
var commands: CommandRunner
var engine: CommandEngine
var bad: Array[String] = []
var seconds: float = 100.0

func _initialize() -> void:
	call_deferred("run")

func play() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	current_scene = app
	await settle(4)
	link.set_state("connected")
	commands = app.commands
	engine = commands.engine
	engine.clock = func() -> float: return seconds
	engine.said.connect(func(text: String, is_bad: bool) -> void:
		if is_bad:
			bad.append(text))
	state("playing")
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	await settle(3)
	check(engine.listening.call(), "playing and driving, rules run")

func state(game: String, role: String = "driving") -> void:
	link.driving = role == "driving"
	link.feed([["MMapper.Session.State", {"role": role, "upstream": "connected", "game": game, "echo": true}]])

func typed(line: String) -> void:
	seconds += 20.0
	bad.clear()
	link.sent.clear()
	commands.run_typed(line)

func rule(line: String) -> void:
	seconds += 20.0
	bad.clear()
	link.sent.clear()
	engine.run_rule("action probe", line, {})

func capped() -> void:
	typed("#slot 2 Look=look")
	typed("#quick Probe=look")
	await settle(3)
	for line: String in ["#slot 2", "#quick 1", "#send look", "look"]:
		rule(";".join(range(40).map(func(_n: int) -> String: return line)))
		check(not link.sent.is_empty() and link.sent.size() <= SendCap.A_SECOND, "%s from a rule is capped: %d" % [line, link.sent.size()])
		check(bad.size() == 1 and bad[0].contains("within a second"), "%s: and said once: %s" % [line, bad])
	typed(";".join(range(40).map(func(_n: int) -> String: return "#send look")))
	check(link.sent.size() == 40, "typed, it is not: %d" % link.sent.size())

func source_and_quiet() -> void:
	var sink: CommandSink = app.session_controller.sink
	var echoed: Array[String] = []
	var stirred: Array[String] = []
	var echo_before: Callable = sink.echo
	var player_before: Callable = sink.player_sent
	sink.echo = func(text: String) -> void: echoed.append(text)
	sink.player_sent = func(text: String) -> void: stirred.append(text)
	rule("look")
	typed("scan")
	check(echoed == ["> look (action probe)", "> scan"] and stirred == ["scan"], "a rule's line is named and stirs no quiet: %s %s" % [echoed, stirred])
	sink.echo = echo_before
	sink.player_sent = player_before
	typed("#event left={#send look}")
	engine.hear_event("left", {})
	check(link.sent.is_empty(), "a rule outside play sends nothing, by #send neither: %s" % [link.sent])
	typed("#send look")
	check(link.sent == ["look"], "and the refusal ends with it")

func observing() -> void:
	typed("#action >go ^Go north=look")
	engine.hear_output("Go north\n")
	check(link.sent == ["look"], "an action runs while driving: %s" % [link.sent])
	typed("#in probe (1000) look")
	state("playing", "observing")
	check(not engine.listening.call(), "observing, no rule runs")
	link.sent.clear()
	engine.hear_output("Go north\n")
	seconds += 2.0
	commands.timers.tick()
	check(link.sent.is_empty() and commands.timers.timers.is_empty(), "no action, and a timer that falls due is dropped: %s" % [link.sent])
	typed("#in probe (1000) look")
	check(commands.timers.timers.is_empty() and bad.size() == 1, "nor is one set: %s" % [bad])
	state("playing")

func trip() -> void:
	for n: int in range(CommandEngine.FIRE_LIMIT + 1):
		engine.hear_output("Go north\n")

func another_character() -> void:
	commands.load_rules("kili")
	typed("#action -core >go ^Go north=#print gone")
	typed("#in probe (60000) look")
	check_eq(engine.switch_state("action", "go"), "on", "the rule is on")
	trip()
	check(engine.switch_state("action", "go") == "off", "an action that fires too often is off: %s" % [bad])
	commands.load_rules("kili")
	check(engine.switch_state("action", "go") == "off" and commands.timers.timers.size() == 1, "the same character's rules read again leave it so, and its timers")
	commands.load_rules("fili")
	check(engine.switch_state("action", "go") == "on" and commands.timers.timers.is_empty(), "another character starts afresh")

func leaving() -> void:
	typed("#in probe (1000) look")
	check(commands.timers.timers.size() == 1, "a timer is set: %s" % [bad])
	check(commands.timers.is_inside_tree() and commands.timers.is_processing(), "and the game's own frames tick it")
	state("rented")
	check(commands.timers.timers.is_empty(), "leaving the game clears it")
	state("playing")
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	check(engine.listening.call(), "in the next game rules run again")
	link.sent.clear()
	seconds += 5.0
	commands.timers.tick()
	check(link.sent.is_empty(), "and it does not run in the next game: %s" % [link.sent])
	typed("#in probe (1000) look")
	check(commands.timers.timers.size() == 1, "one is set again: %s" % [bad])
	link.close()
	check(commands.timers.timers.is_empty(), "the link's end clears it")
	seconds += 5.0
	commands.timers.tick()
	check(link.sent.is_empty(), "and nothing goes out: %s" % [link.sent])

func run() -> void:
	await play()
	await capped()
	source_and_quiet()
	observing()
	another_character()
	leaving()
	app.queue_free()
	await process_frame
	end_test()
