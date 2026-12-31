# tier: fast timeout=120
extends "res://tests/test_support.gd"

const HELD_MOST_MS: int = 20000
const OTHERS_BEGIN_MS: int = 300
const ROUNDS: int = 10

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if FanOut.may_fan_out():
		for _round: int in ROUNDS:
			if not failed:
				check_the_draw_passes_background_groups()
		check_a_first_group_holds_its_later_items()
		check_a_warm_label_is_not_held()
	print("Fan out smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_the_draw_passes_background_groups() -> void:
	var gate := Semaphore.new()
	var began := Semaphore.new()
	var items: int = Workers.pool_threads() * 2
	var group: int = Workers.start_fan_out(func(_k: int) -> void:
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

func arrives(posted: Semaphore) -> bool:
	var deadline: int = Time.get_ticks_msec() + HELD_MOST_MS
	var arrived: bool = posted.try_wait()
	while not arrived and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		arrived = posted.try_wait()
	return arrived

func check_a_first_group_holds_its_later_items() -> void:
	var gate := Semaphore.new()
	var began := Semaphore.new()
	var later := Semaphore.new()
	var beside := Semaphore.new()
	var group: int = Workers.start_fan_out(func(k: int) -> void:
		if k > 0:
			later.post()
			return
		began.post()
		gate.wait(), 2, "fan out smoke first group")
	began.wait()
	var other: int = Workers.start_fan_out(func(_k: int) -> void: beside.post(), 1, "fan out smoke beside")
	if Workers.low_priority_threads() > 2:
		check(arrives(beside), "a first item holds no group of another label")
	OS.delay_msec(OTHERS_BEGIN_MS)
	check(not later.try_wait(), "no later item of a label's first group begins while its first item runs")
	gate.post()
	FanOut.wait(group)
	FanOut.wait(other)
	check(later.try_wait(), "the later item runs after the first")

func check_a_warm_label_is_not_held() -> void:
	var label: String = "fan out smoke warm label"
	FanOut.wait(Workers.start_fan_out(func(_k: int) -> void: pass, 2, label))
	var gate := Semaphore.new()
	var later := Semaphore.new()
	var group: int = Workers.start_fan_out(func(k: int) -> void:
		if k > 0:
			later.post()
			return
		gate.wait(), 2, label)
	if Workers.low_priority_threads() > 1:
		check(arrives(later), "a later group of a label starts its items at once")
	gate.post()
	FanOut.wait(group)
