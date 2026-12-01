# tier: fast
extends "res://tests/test_support.gd"

# The command line's routing (ARCH.1, FEAT.147, FEAT.364), on the world scene with no map, as socials_smoke runs it: the
# client's bare words are only the offline door and step (ClientVerbs.ALLOWED) and never reach MUME; every other line,
# the old m-/s- words and `socials`/`collect`/`scouting` included, goes to MUME (the client's commands are `#` commands).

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
