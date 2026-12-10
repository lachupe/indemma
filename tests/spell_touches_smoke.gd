# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("spell-touches-smoke.cfg")

const MADE: Dictionary = {"touches": {
	"duck": {"buses": ["music", "ambience"], "db": -3.0, "seconds": 2.0},
	"dull": {"cutoff_hz": 2000.0, "seconds": 2.0},
	"hush": {"buses": ["world"], "db": -24.0, "seconds": 0.5, "after_s": 0.4},
}}

func run() -> void:
	rule_checks()
	shipped_checks()
	engine_checks()
	end_test(0)

func rule_checks() -> void:
	var touches := SpellTouches.new(MADE)
	check(not touches.touch("nothing", 0.0) and touches.idle(0.0), "a spell with no touch leaves the buses alone")
	check(touches.touch("duck", 10.0), "a spell with a touch takes hold")
	check(is_zero_approx(touches.db_of("music", 10.0)), "it eases in from nothing")
	check(is_equal_approx(touches.db_of("music", 11.0), -3.0) and is_equal_approx(touches.db_of("ambience", 11.0), -3.0),
		"at its middle the named buses are down by its db")
	check(is_zero_approx(touches.db_of("world", 11.0)), "a bus it does not name is untouched")
	check(touches.db_of("music", 11.95) > -3.0 and touches.db_of("music", 11.95) < 0.0, "it eases out")
	check(not touches.idle(11.9) and touches.idle(12.1) and is_zero_approx(touches.db_of("music", 12.1)), "and ends")
	touches.touch("hush", 20.0)
	check(is_zero_approx(touches.db_of("world", 20.3)), "a touch that waits has not begun")
	check(is_equal_approx(touches.db_of("world", 20.65), -24.0), "then it holds")
	touches.touch("dull", 30.0)
	check(is_equal_approx(touches.cutoff(31.0), 2000.0), "a dulling closes the low-pass to its cutoff")
	check(touches.cutoff(30.05) > 2000.0 and touches.cutoff(30.05) < SpellTouches.OPEN_HZ, "gliding there")
	check(is_equal_approx(touches.cutoff(33.0), SpellTouches.OPEN_HZ), "and opens again")
	touches.touch("duck", 40.0)
	touches.touch("duck", 40.5)
	check(is_equal_approx(touches.db_of("music", 41.0), -3.0), "two of the same never add up")
	touches.forget()
	check(touches.idle(41.0), "a new room forgets them")

func shipped_checks() -> void:
	var touches: SpellTouches = SpellTouches.shipped()
	check(not touches.rows.is_empty(), "the shipped table has touches")
	for spell: String in touches.rows:
		var row: Dictionary = TypedRead.dict(touches.rows, spell)
		check(TypedRead.num(row, "seconds") > 0.0 and TypedRead.num(row, "seconds") <= 3.0, "%s lasts a moment, never long" % spell)
		check(TypedRead.num(row, "db") <= 0.0, "%s never makes a bus louder" % spell)
		for bus: String in TypedRead.strings(row, "buses"):
			check(SoundMix.BUS_OF.has(bus) and bus != "notify" and bus != "master", "%s touches a world bus: %s" % [spell, bus])

func engine_checks() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.set_process(false)
	engine.touches = SpellTouches.new(MADE)
	var time: Array[float] = [100.0]
	engine.clock = func() -> float: return time[0]
	engine.apply()
	var music: int = AudioServer.get_bus_index(SoundMix.MUSIC)
	var notify: int = AudioServer.get_bus_index(SoundMix.NOTIFY)
	var plain: float = AudioServer.get_bus_volume_db(music)
	var told: float = AudioServer.get_bus_volume_db(notify)
	engine.touch("duck")
	engine.touch("dull")
	time[0] = 101.0
	engine.tick_touches()
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), plain - 3.0), "the engine lowers the music bus by the touch")
	check(is_equal_approx(AudioServer.get_bus_volume_db(notify), told), "the notifications stay as they were")
	var low: AudioEffectLowPassFilter = SoundEngine.dull()
	check(low != null and is_equal_approx(low.cutoff_hz, 2000.0), "and closes the master low-pass")
	time[0] = 103.0
	engine.tick_touches()
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), plain) and is_equal_approx(low.cutoff_hz, SpellTouches.OPEN_HZ)
		and not engine.touched, "after the touch the mix is as it was")
	engine.queue_free()
