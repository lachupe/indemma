# tier: fast
extends "res://tests/test_support.gd"

# The compact Log's mode across a rent and the session transitions around it (FIX.141): the user, live play,
# 2026-10-11: "After renting, the Log became Transcript and all messages appeared. Preserve the Log's filtered
# mode across rent/session transitions; keep the full transcript separate."
#
# Synthetic: the world scene with no map and a link that says it is attached and driving, fed MMapper's packages
# by hand (MMapper's Session.State always says `log: 1` on a connection that has the Log module; the contract is
# the spec's section 37.3, and log_hookup_smoke pins the full-stream fallback for a state that says nothing of
# the Log).
#   - with `log: 1` the compact view is the Log, and the full transcript stays in Main;
#   - the rent (Session.State `game` "rented", then the menu that follows it) keeps the compact view on the Log,
#     and a ranked line that arrives while the character is away still lands in the Log;
#   - back in the game the Log is still the compact view;
#   - the link going away shows the full stream, so nothing is lost, and the Log comes back with the next
#     connection's Session.State.
#
#   ./run.sh --headless --script tests/log_rent_smoke.gd

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func say(game: String, log_version: Variant = 1) -> void:
	var payload: Dictionary = {"role": "driving", "upstream": "connected", "echo": true, "game": game}
	if log_version != null:
		payload["log"] = log_version
	link.feed([["MMapper.Session.State", payload]])

func line(seq: int, plain: String, priority: int = 8, route: String = "log") -> Dictionary:
	return {"seq": seq, "text": plain, "plain": plain, "priority": priority, "route": route,
		"tags": ["text"], "about": "", "rule": "d.test"}

func ranked_in_log(console: ConsolePanel) -> int:
	return console.log_entries.filter(func(entry: Dictionary) -> bool: return "client" not in entry.get("tags", [])).size()

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var console: ConsolePanel = app.console
	var log: ImportantLog = app.session_controller.important_log
	# The client's own "(auto: ...)" lines (the level check's as the character comes in, FIX.213) are
	# quiet_looks_smoke's; here the Log holds MMapper's ranked lines only.
	app.session_controller.auto_commands.write = Callable()
	# The link says it is attached from the start, so that losing it later is a change.
	link.set_state("connected")

	# -- In the game: the compact view is the Log --
	say("playing")
	await settle(2)
	check(log.available() and console.channel == "log" and console.log_wanted, "with log: 1 the compact view is the Log")
	link.feed([ProtocolFrames.terminal_output("A big orc is standing here.\r\n")])
	link.feed([["MMapper.Log.Line", line(1, "Kili tells the group 'heal'", 10, "screen")]])
	await settle(2)
	check(console.lines_of("log").size() == 1 and "\n".join(console.lines_of("main")).contains("big orc"),
		"the Log holds the ranked line and Main the full transcript")

	# -- The rent: the character leaves the game, the session stays up --
	say("rented")
	await settle(3)
	check(app.game_away == "rented", "the explorer knows the character rented: %s" % app.game_away)
	check(console.channel == "log" and console.log_wanted and not console.expanded,
		"the rent keeps the compact view on the filtered Log: %s" % console.channel)
	link.feed([["MMapper.Log.Line", line(2, "You finish building your camp and crawl into your tent to rest.", 4)]])
	await settle(2)
	check(ranked_in_log(console) == 2 and "\n".join(console.lines_of("log")).contains("camp"), "a ranked line that arrives while away still lands in the Log")

	# -- The account menu that follows the rent --
	say("rented")
	await settle(2)
	check(console.channel == "log", "and the menu after the rent keeps it: %s" % console.channel)

	# -- Back in the game --
	say("playing")
	await settle(2)
	check(console.channel == "log" and app.game_away.is_empty(),
		"playing again, the Log is still the compact view: %s" % console.channel)
	link.feed([["MMapper.Log.Line", line(3, "Sam tells you 'welcome back'", 10, "screen")]])
	await settle(2)
	check(ranked_in_log(console) == 3 and console.lines_of("main").size() >= 1,
		"the Log goes on where it left off, with the full transcript kept apart")

	# -- The link lost and back: the full stream in between, then the Log again --
	link.set_state("disconnected")
	await settle(2)
	check(console.channel == "main" and not console.log_wanted,
		"with the link gone there is no Log to rank: the full stream, so nothing is lost")
	say("playing")
	await settle(2)
	check(log.available() and console.channel == "log", "the next connection's Session.State brings the Log back")

	if failed:
		end_test(1)
		return
	print("PASS: the Log's filtered mode survives the rent and the session transitions around it")
	end_test(0)
