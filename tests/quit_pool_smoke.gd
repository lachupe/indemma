# tier: fast timeout=120
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_markers_left()
	check_owed_task_left()
	print("Quit pool smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_markers_left() -> void:
	var wait := CompileWait.new()
	wait.begin(Time.get_ticks_msec(), 0, Time.get_ticks_msec(), false, false, CompileWait.Proof.STILL)
	check(wait.markers_out() == 2, "a begun wait holds its two markers: %d" % wait.markers_out())
	wait.finish()
	Workers.end_all()
	check(wait.markers_out() == 0, "the quit leaves no marker with the pool: %d" % wait.markers_out())
	var rounds := CompileWait.new()
	rounds.begin_rounds(2, Time.get_ticks_msec(), 0)
	rounds.finish()
	Workers.end_all()
	check(Workers.let_go_out() == 0, "the quit leaves no let-go task with the pool")

func check_owed_task_left() -> void:
	var task: int = Workers.start(func() -> void: OS.delay_msec(20), null, false, "owed task")
	Workers.owe(task)
	Workers.end_all()
	check(Workers.was_waited(task), "the quit collects a task its owner had not")
	Workers.forget(task)
