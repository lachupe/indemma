# tier: fast
extends "res://tests/test_support.gd"

# The command line's routing (ARCH.1, FEAT.147, FEAT.364), on the world scene with no map, as socials_smoke runs it: the
# client's bare words are only the offline door and step (ClientVerbs.ALLOWED) and never reach MUME; every other line,
# the old m-/s- words and `socials`/`collect`/`scouting` included, goes to MUME (the client's commands are `#` commands).

const OPENS_OUTSIDE: Array[String] = ["rules", "createticket", "loadmap"]
const COMMAND_ARGS: Dictionary[String, Array] = {
	"stat": [],
	"comms": ["tell", "all", "only group", "nope"], "window": ["map", "inventory", "sheet", "skills", "keys", "keymap", "settings", "group", "grid", "line", "map on", "map off", "news", "guide off", "map maybe", "grid on", "transcript", "nope"],
	"walk": ["forward", "north", "nope"], "ghost": ["forward", "north", "home", "nope"], "aim": ["flee"], "peek": ["reveal", "times", "keys", "stat", "exits", "nope"],
	"camera": ["zoom-in", "zoom-out", "orbit"], "edit": ["earlier", "later", "search", "clear", "word", "backspace", "copy", "paste", "page-up", "page-down", "nope"],
	"cycle": ["view", "mood", "cast", "alert", "nope"], "mode": ["transcript", "log", "transcript", "log", "nope"], "view": ["next", "prev", "first", "third", "high", "oblique", "reset", "nope"],
	"turn": ["left", "right", "nope"], "select": ["orc", "2.orc"], "target": ["next", "prev", "ally", "kind", "label", "a", "clear", "orc"],
	"change": ["mood wimpy", "mood next", "cast fast", "cast next", "alert next", "alert prev", "wimpy 50", "wimpy x", "nope 1"], "rescue": ["worst", "Bob"], "pk": ["on", "status", "off", "nope"], "dev": ["mobs", "collector", "nope"],
	"prompt": ["tell: tell $0", "-pick=tellers tell: tell $0", "-bad x: y", "nolabel"], "send": ["raw text"], "card": ["orc"], "take": ["sword"], "examine": ["sword"], "way": ["toggle n", "menu n", "toggle", "nope"],
	"import": ["nofile.txt"], "export": ["probe-export.txt", "scripts/probe.gd"], "goto": ["1", "nope"], "travel": ["1", "nope"], "socials": ["on", "quiet", "off", "nope"],
	"collect": ["status", "on", "off", "nope"], "scouting": ["status", "missing", "stop"], "slot": ["1", "99", "3 bash", "14 Look=look", "14 -ask what: Say=say $0", "14 =", "x"],
	"unslot": ["3", "14", "99"], "quick": ["Look=look", "-for 5 -pri 2 Hi=say hi", "-mob orc Hi=say hi", "nope"], "unquick": ["Look", "-mob orc Hi", "nope"],
	"print": ["hi", "red bold hi", "-to comms hi", "-to combat hi", "-to group hi", "-to info hi", "-to nope hi"],
	"notice": ["hi", "-for 6 yellow hi", "-for 0 bold hi", "-clear", "-for nope hi"],
	"banner": ["hi", "-for 6 orange hi", "-for 0 bold hi", "-clear", "-for -1 hi"],
	"status": ["hi", "green bold hi", "-clear"],
	"tells": ["hi", "-for 6 cyan hi", "-for 0 bold hi", "-clear", "-for nope hi"],
	"fight": ["hi", "-for 6 orange hi", "-for 0 bold hi", "-clear", "-for -1 hi"],
	"gauge": ["mobs=3", "-for 6 green bold mobs=3", "mobs=", "-clear", "nope"],
	"if": ["(1 > 0) #print yes", "(1 >", "nope"], "else": ["#print no", "nope"], "in": ["probe (60000) #print hi", "probe=", "nope"], "at": ["probe (12:00:00) #print hi", "probe=", "nope"],
	"inspect": ["about", "state", "look readers.vitals", "save ../out", "nope"],
	"audio": ["list", "play nope", "loop nope", "stop all", "volume master 50", "volume master x", "mute all", "unmute all", "reload", "nope"],
	"event": ["room=#print $event.name", "+nope", "nope=look", "nope"], "unevent": ["room", "nope"],
}

var failed: bool = false
var app: Node
var link: OfflineLink

func _initialize() -> void: call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	await process_frame
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	send_checks()
	verb_checks()
	await command_checks()
	app.queue_free()
	await process_frame
	end_test(1 if failed else 0)

## A line typed with the link open goes straight to MUME, in order; a `;` line is its lines in turn (no holding).
func send_checks() -> void:
	app.commands.run_typed("look; scan")
	check(link.sent == ["look", "scan"], "the lines of one Command go on in order: %s" % [link.sent])

## Every registered verb's example line is the client's own: with the link open and driving, none reaches MUME. The
## registry is walked, so a verb added later is checked at once (ClientVerbs.add() requires its example).
func verb_checks() -> void:
	var session: SessionController = app.session_controller
	var names: PackedStringArray = session.verbs.names()
	var allowed: Array[String] = ClientVerbs.ALLOWED.duplicate()
	var registered: Array[String] = []
	registered.assign(names)
	allowed.sort()
	registered.sort()
	check(registered == allowed, "no bare client word is left but the offline step and door: %s" % [names])
	for verb_name: String in names:
		var verb: ClientVerbs.Verb = session.verbs.named(verb_name)
		check(not verb.example.is_empty(), "%s carries an example" % verb_name)
		link.sent.clear()
		# The offline step is taken only where no character is in the game (free travel): set that up for it.
		app.game_away = "gone" if verb_name in ["offline-step", "offline-door"] else ""
		check(session.verbs.find(verb.example) == verb, "%s: its example is taken by it" % verb_name)
		session.run_line(verb.example)
		check(link.sent.is_empty(), "%s: '%s' is not sent to MUME: %s" % [verb_name, verb.example, link.sent])
	app.game_away = ""
	# The bare list is MUME's; a step with a character in the game is MUME's too.
	# Former client words are sent as typed, like any line: they are `#` commands now, or gone with the typed editor.
	for line: String in ["socials", "socials quiet", "collect on", "scouting status", "goto 1", "mgoto 1", "mselect 1", "mincx", "mhelp",
			"mrequest x", "undo", "msave"]:
		link.sent.clear()
		check(session.verbs.find(line) == null, "'%s' is taken by no client verb" % line)
		session.run_line(line)
		check(link.sent == [line], "'%s' goes to MUME as sent: %s" % [line, link.sent])
	link.sent.clear()
	session.run_line("n")
	check(link.sent == ["n"], "a step with a character in the game goes to MUME: %s" % [link.sent])

func command_checks() -> void:
	var engine: CommandEngine = app.commands.engine
	var said: Array[String] = []
	engine.said.connect(func(text: String, bad: bool) -> void: said.append(("! " if bad else "") + text))
	engine.run_typed("#help")
	var page: String = "\n".join(said)
	var manual: String = ClientDocs.manual()
	var names: Array[String] = []
	names.assign(engine.handlers.keys() + CommandEngine.BUILT_INS.keys())
	for command: String in names:
		check(("#" + command) in page, "#%s is on #help's page (group %s)" % [command, engine.groups.get(command, "Rules")])
		check(("`#%s`" % command) in manual, "#%s is in the manual's list" % command)
	for listed: RegExMatch in RegEx.create_from_string("`#([a-z]+)`").search_all(manual.get_slice("## 14.", 1).get_slice("## 15.", 0)):
		check(listed.get_string(1) in names, "the manual's #%s is a command" % listed.get_string(1))
	for command: String in names:
		if command in OPENS_OUTSIDE:
			continue
		for args: String in [""] + Array(COMMAND_ARGS.get(command, ["nope"])):
			var line: String = ("#%s %s" % [command, args]).strip_edges()
			said.clear()
			link.sent.clear()
			var errors: int = _script_errors.count
			engine.run_typed(line)
			await process_frame
			check(_script_errors.count == errors, "%s runs with no script error" % line)
			_script_errors.count = errors
			check(not link.sent.any(func(text: String) -> bool: return text.begins_with("#")), "%s sends no client command to MUME: %s" % [line, link.sent])
			if args == "scripts/probe.gd":
				check(said.size() == 1 and said[0].begins_with("! "), "rules are never written as a script: %s" % [said])
			if args == "nope":
				check(link.sent.is_empty(), "%s, a word it does not know, sends nothing: %s" % [line, link.sent])
				if command in ["way", "edit"]:
					check(said.size() == 1 and said[0].begins_with("! "), "%s says so: %s" % [line, said])
