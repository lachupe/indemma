# tier: fast
extends "res://tests/test_support.gd"

const FADE: float = 20.0
const DELTA: float = 0.5

func run() -> void:
	check_a_to_b()
	check_back_mid_fade()
	check_no_area()
	check_same_twice()
	check_third_mid_fade()
	check_missing()
	check_equal_power()
	check_fade_setting()
	end_test(0)

func ready_all(fade: MusicFade, orders: Array[MusicFade.Order]) -> void:
	for order: MusicFade.Order in orders:
		if order.verb == MusicFade.LOAD:
			fade.loaded(order.slot, true)

func run_for(fade: MusicFade, seconds: float) -> Array[MusicFade.Order]:
	var all: Array[MusicFade.Order] = []
	var left: float = seconds
	while left > 0.0:
		var orders: Array[MusicFade.Order] = fade.step(DELTA, FADE)
		ready_all(fade, orders)
		all.append_array(orders)
		left -= DELTA
	return all

func levels(fade: MusicFade) -> Array[float]:
	var out: Array[float] = []
	for slot: MusicFade.Slot in fade.slots:
		out.append(slot.level)
	return out

func stopped(orders: Array[MusicFade.Order], key: String) -> bool:
	return orders.any(func(order: MusicFade.Order) -> bool: return order.verb == MusicFade.STOP and order.key == key)

func playing_at(fade: MusicFade, key: String) -> float:
	var index: int = fade.holding(key)
	return fade.slots[index].level if index >= 0 else -1.0

func check_a_to_b() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	check(is_equal_approx(playing_at(fade, "a"), 1.0), "the first area's track rises to full")
	fade.want("b")
	var orders: Array[MusicFade.Order] = run_for(fade, FADE + 1.0)
	check(is_equal_approx(playing_at(fade, "b"), 1.0) and fade.holding("a") < 0 and stopped(orders, "a"),
		"A to B ends with B at full and A stopped: %s" % [levels(fade)])

func check_back_mid_fade() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	fade.want("b")
	run_for(fade, FADE * 0.4)
	fade.want("a")
	var biggest: float = 0.0
	for count: int in int(FADE * 2.0 / DELTA):
		var before: Array[float] = levels(fade)
		ready_all(fade, fade.step(DELTA, FADE))
		var after: Array[float] = levels(fade)
		for index: int in before.size():
			biggest = maxf(biggest, absf(after[index] - before[index]))
	check(biggest <= DELTA / FADE + 0.0001, "back into A mid-fade never moves a level more than a step: %s" % biggest)
	check(is_equal_approx(playing_at(fade, "a"), 1.0) and fade.holding("b") < 0, "back into A ends with A at full, B stopped")

func check_no_area() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	fade.want("b")
	run_for(fade, FADE * 0.5)
	fade.want("")
	var orders: Array[MusicFade.Order] = run_for(fade, FADE + 1.0)
	check(levels(fade).all(func(at: float) -> bool: return at == 0.0) and stopped(orders, "a") and stopped(orders, "b"),
		"no area fades every track out and stops each with its place kept: %s" % [levels(fade)])
	fade.keep("a", 12.5)
	fade.want("a")
	var again: Array[MusicFade.Order] = fade.step(DELTA, FADE)
	check(again.size() == 1 and again[0].verb == MusicFade.LOAD and is_equal_approx(again[0].at, 12.5),
		"a track comes back from the place it stopped at")

func check_same_twice() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	fade.want("a")
	check(fade.step(DELTA, FADE).is_empty() and fade.step(DELTA, FADE).is_empty(), "the same area twice gives no order")

func check_third_mid_fade() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	fade.want("b")
	run_for(fade, FADE * 0.5)
	fade.want("c")
	var biggest: float = 0.0
	for count: int in int(FADE * 2.0 / DELTA):
		var before: Array[float] = levels(fade)
		ready_all(fade, fade.step(DELTA, FADE))
		var after: Array[float] = levels(fade)
		for index: int in before.size():
			if fade.slots[index].key != "c":
				biggest = maxf(biggest, before[index] - after[index])
	check(biggest <= DELTA / MusicFade.QUICK + 0.0001, "a third area mid-fade never drops a level at once: %s" % biggest)
	check(is_equal_approx(playing_at(fade, "c"), 1.0), "the third area's track ends at full")

func check_missing() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	fade.want("gone")
	var orders: Array[MusicFade.Order] = fade.step(DELTA, FADE)
	check(orders.size() == 1 and orders[0].verb == MusicFade.LOAD, "a new area asks for its track")
	fade.loaded(orders[0].slot, false)
	var later: Array[MusicFade.Order] = []
	for count: int in 10:
		later.append_array(fade.step(DELTA, FADE))
	check(later.is_empty() and is_equal_approx(playing_at(fade, "a"), 1.0), "a track not there leaves the music as it is")

func check_equal_power() -> void:
	var fade := MusicFade.new()
	fade.want("a")
	run_for(fade, FADE + 1.0)
	fade.want("b")
	var flat: bool = true
	for count: int in int(FADE / DELTA) - 1:
		ready_all(fade, fade.step(DELTA, FADE))
		var power: float = pow(fade.gain(0), 2.0) + pow(fade.gain(1), 2.0)
		flat = flat and absf(power - 1.0) < 0.001
	check(flat, "a plain fade keeps the summed power at one")

func check_fade_setting() -> void:
	var settings := SoundSettings.new(test_path("music-fade-smoke.cfg"), false)
	check(is_equal_approx(settings.level(SoundSettings.MUSIC_FADE), 25.0), "the fade is 25 s by default")
	settings.set_value(SoundSettings.MUSIC_FADE, 100.0, false)
	var high: float = settings.level(SoundSettings.MUSIC_FADE)
	settings.set_value(SoundSettings.MUSIC_FADE, 1.0, false)
	check(high == 60.0 and settings.level(SoundSettings.MUSIC_FADE) == 10.0, "the fade stays within 10 to 60 s")
