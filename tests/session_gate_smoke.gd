# tier: fast
extends "res://tests/test_support.gd"

# ARCH.20: the session's gate. One set of named predicates answers "may a command go out" and "is the player fighting":
# driving, echo, a trade running, the character's own fight and a fight in the room, and why_not(kind) says the first
# reason. The sources are read at each question, so a vitals or collector a test reassigns is the one asked.
# Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/session_gate_smoke.gd

var failed: bool = false
var echo: bool = true
var trade: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var link := OfflineLink.new()
	var ctx := Contexts.new()
	ctx.session.link = link
	var gate: SessionGate = ctx.session.gate
	check(gate.echo() and not gate.trade_running() and ctx.session.remote_echo(), "unwired: echo on, no trade")
	# The contexts wire the sender, the collector and the vitals; the test stands in for the host's echo and trade.
	gate.echo_source = func() -> bool: return echo
	gate.trade_source = func() -> bool: return trade
	check(gate.driving() and gate.echo() and not gate.trade_running(), "driving, echo on, no trade")
	check(gate.why_not(SessionGate.SEND).is_empty() and gate.why_not(SessionGate.ASK).is_empty() and gate.why_not(SessionGate.TRADE).is_empty(), "nothing in the way: every kind may go")

	link.driving = false
	check(not gate.driving() and gate.why_not(SessionGate.SEND) == SessionGate.NOT_DRIVING and gate.why_not(SessionGate.ASK) == SessionGate.NOT_DRIVING, "an observer is not driving")
	check(gate.why_not(SessionGate.TRADE).is_empty(), "a trade window's own question leaves driving to its sink")
	link.driving = true

	echo = false
	check(not gate.echo() and gate.why_not(SessionGate.SEND) == SessionGate.ECHO_OFF and gate.why_not(SessionGate.TRADE) == SessionGate.ECHO_OFF, "a password being typed holds every kind")
	echo = true

	trade = true
	check(gate.trade_running() and gate.why_not(SessionGate.SEND) == SessionGate.TRADE_RUNNING and gate.why_not(SessionGate.ASK) == SessionGate.TRADE_RUNNING, "a trade MMapper runs holds a send and an ask")
	check(gate.why_not(SessionGate.TRADE).is_empty(), "and not the trade window's own question")
	trade = false

	# The character's own fight: Char.Vitals names an opponent.
	var vitals := CharVitals.new()
	check(not gate.in_fight_self() and not gate.fight_in_room(), "no vitals: no fight")
	ctx.session.vitals = vitals
	check(not gate.in_fight_self(), "vitals without an opponent: no fight")
	vitals.vitals["opponent"] = "orc"
	check(gate.in_fight_self() and gate.fight_in_room(), "an opponent: the character's fight, and with no collector the room's too")
	check(gate.why_not(SessionGate.SEND).is_empty(), "a fight does not hold a move the player asked for (inventory decision 4)")
	check(gate.why_not(SessionGate.ASK) == SessionGate.FIGHTING and gate.why_not(SessionGate.TRADE) == SessionGate.FIGHTING, "but it holds a request a window makes by itself, and a trade window's")

	# A collector answers for the room: here one with nobody fighting and no contexts, whose own `fighting()` is false.
	var collector := Collector.new(SessionReaders.new().classifier())
	ctx.session.collector = collector
	check(not gate.fight_in_room() and gate.in_fight_self(), "with a collector the room's answer is the collector's, the character's own stays")
	ctx.session.collector = null
	collector.free()
	vitals.vitals.erase("opponent")
	check(not gate.in_fight_self() and gate.why_not(SessionGate.ASK).is_empty(), "the fight over: asking goes again")

	# A gate over vitals alone (a bar bound without the explorer's contexts).
	var held: CharVitals = vitals
	var alone: SessionGate = SessionGate.over_vitals(func() -> CharVitals: return held)
	check(not alone.in_fight_self() and not alone.driving() and alone.echo() and not alone.trade_running(), "a gate over vitals: no fight, drives nothing, echo on")
	held.vitals["opponent"] = "orc"
	check(alone.in_fight_self() and alone.fight_in_room(), "and reads the vitals as they are")

	link.free()
	if failed:
		print("session gate smoke FAILED")
		end_test(1)
		return
	print("session gate smoke OK")
	end_test(0)
