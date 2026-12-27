# tier: fast timeout=120
extends "res://tests/test_support.gd"

const HELD_MOST_MS: int = 20000

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if FanOut.may_fan_out():
		check_the_draw_passes_background_groups()
	print("Fan out smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_the_draw_passes_background_groups() -> void:
	var gate := Semaphore.new()
	var began := Semaphore.new()
	var items: int = Workers.pool_threads() * 2
	var group: int = FanOut.start(func(_k: int) -> void:
		began.post()
		gate.wait(), items, "held background group")
	began.wait()
	var passed: Array[bool] = [false]
	var urgent: int = Workers.start(func() -> void: passed[0] = true, null, true, "urgent task")
	var deadline: int = Time.get_ticks_msec() + HELD_MOST_MS
	while not Workers.is_done(urgent) and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
	check(Workers.is_done(urgent), "an urgent task ends while a background group with more items than threads is held")
	check(not FanOut.finished(group), "the background group is still held then")
	for _k: int in items:
		gate.post()
	FanOut.wait(group)
	Workers.wait(urgent)
	check(passed[0], "the urgent task ran")
