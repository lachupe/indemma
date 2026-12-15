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
	check(not touches.touch("nothing", 1, 0.0) and touches.idle(0.0), "a spell with no touch leaves the buses alone")
	check(touches.touch("duck", 2, 10.0), "a spell with a touch takes hold")
	check(is_zero_approx(touches.db_of("music", 10.0)), "it eases in from nothing")
	check(is_equal_approx(touches.db_of("music", 11.0), -3.0) and is_equal_approx(touches.db_of("ambience", 11.0), -3.0),
		"at its middle the named buses are down by its db")
	check(is_zero_approx(touches.db_of("world", 11.0)), "a bus it does not name is untouched")
	check(touches.db_of("music", 11.95) > -3.0 and touches.db_of("music", 11.95) < 0.0, "it eases out")
	check(not touches.idle(11.9) and touches.idle(12.1) and is_zero_approx(touches.db_of("music", 12.1)), "and ends")
	touches.touch("hush", 3, 20.0)
	check(is_zero_approx(touches.db_of("world", 20.3)), "a touch that waits has not begun")
	check(is_equal_approx(touches.db_of("world", 20.65), -24.0), "then it holds")
	touches.touch("dull", 4, 30.0)
	check(is_equal_approx(touches.cutoff(31.0), 2000.0), "a dulling closes the low-pass to its cutoff")
	check(touches.cutoff(30.05) > 2000.0 and touches.cutoff(30.05) < SpellTouches.OPEN_HZ, "gliding there")
	check(is_equal_approx(touches.cutoff(33.0), SpellTouches.OPEN_HZ), "and opens again")
	touches.touch("duck", 5, 40.0)
	touches.touch("duck", 6, 40.5)
	check(is_equal_approx(touches.db_of("music", 41.0), -3.0), "two of the same never add up")
	touches.forget()
	check(touches.idle(41.0), "a new room forgets them")

func shipped_checks() -> void:
	var touches: SpellTouches = SpellTouches.shipped()
	check(not touches.rows.is_empty(), "the shipped table has touches")
	for spell: String in touches.rows:
		check(not FxPlayer.spell_of(spell).is_empty(), "%s names a spell in the catalogue" % spell)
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
	var game: int = AudioServer.get_bus_index(SoundMix.GAME)
	var master: int = AudioServer.get_bus_index(SoundMix.MASTER)
	var count: int = AudioServer.bus_count
	SoundEngine.make_buses()
	check(game > master and AudioServer.bus_count == count and AudioServer.get_bus_effect_count(game) == 1, "one game filter across repeated setup")
	for bus: StringName in [SoundMix.MUSIC, SoundMix.AMBIENCE, SoundMix.WORLD]:
		var index: int = AudioServer.get_bus_index(bus)
		check(index > game and AudioServer.get_bus_send(index) == SoundMix.GAME, "%s sends through the game filter" % bus)
	check(AudioServer.get_bus_send(notify) == SoundMix.MASTER and AudioServer.get_bus_send(game) == SoundMix.MASTER,
		"notifications bypass game processing and share Master")
	var limited: bool = false
	for slot: int in AudioServer.get_bus_effect_count(master):
		var effect: AudioEffect = AudioServer.get_bus_effect(master, slot)
		check(not effect is AudioEffectLowPassFilter, "Master has no spell filter")
		if effect is AudioEffectHardLimiter and AudioServer.is_bus_effect_enabled(master, slot):
			limited = true
	check(limited, "both routes retain master limiting")
	var plain: float = AudioServer.get_bus_volume_db(music)
	var told: float = AudioServer.get_bus_volume_db(notify)
	engine.touches.touch("duck", 1, engine.now())
	engine.touches.touch("dull", 2, engine.now())
	time[0] = 101.0
	engine.tick_touches()
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), plain - 3.0), "the engine lowers the music bus by the touch")
	check(is_equal_approx(AudioServer.get_bus_volume_db(notify), told), "the notifications stay as they were")
	var low: AudioEffectLowPassFilter = SoundEngine.dull()
	check(low != null and is_equal_approx(low.cutoff_hz, 2000.0), "and closes the game low-pass")
	check(AudioServer.is_bus_effect_enabled(game, 0), "the game filter is active")
	time[0] = 103.0
	engine.tick_touches()
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), plain) and is_equal_approx(low.cutoff_hz, SpellTouches.OPEN_HZ)
		and not engine.touched, "after the touch the mix is as it was")
	engine.touches.touch("duck", 3, engine.now())
	engine.touches.touch("dull", 4, engine.now())
	time[0] = 104.0
	engine.touches.touch("hush", 5, engine.now())
	engine.settings.set_value(SoundSettings.MUSIC, 0.35, false)
	engine.settings.set_value(SoundSettings.MASTER, 0.45, false)
	var new_level: float = SoundMix.db_of(engine.settings.level(SoundSettings.MUSIC))
	check(AudioServer.is_bus_effect_enabled(game, 0) and is_equal_approx(AudioServer.get_bus_volume_db(music), new_level - 3.0),
		"settings continue to apply during overlapping touches")
	engine.forget()
	check(not engine.touched and not AudioServer.is_bus_effect_enabled(game, 0) and is_equal_approx(low.cutoff_hz, SpellTouches.OPEN_HZ),
		"disconnect immediately clears the filter and scheduled touches")
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), new_level) and is_equal_approx(AudioServer.get_bus_volume_db(notify), told),
		"disconnect restores current levels without moving notifications")
	check(is_equal_approx(AudioServer.get_bus_volume_db(master), SoundMix.db_of(0.45)) and AudioServer.is_bus_mute(master),
		"master volume and mute survive reset")
	var world: int = AudioServer.get_bus_index(SoundMix.WORLD)
	time[0] += 0.65
	engine.tick_touches()
	check(is_equal_approx(AudioServer.get_bus_volume_db(world), SoundMix.db_of(engine.settings.level(SoundSettings.EFFECTS))),
		"a pending hush cannot reach the next session")
	engine.queue_free()
